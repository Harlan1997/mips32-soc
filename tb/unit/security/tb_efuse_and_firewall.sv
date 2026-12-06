`timescale 1ns/1ps

// =============================================================================
// tb_efuse_and_firewall.sv
// Verifies:
//   1. apb_efuse_ctrl sticky OTP 0->1 programming (1->0 forbidden)
//   2. SEC_KEY_LOCK masks APB reads while preserving hw_root_key[127:0]
//   3. LCS=PROD / JTAG_LOCK_FUSE asserts jtag_lock_active; PROG_LOCK triggers PSLVERR
//   4. axi_security_firewall allows Secure+Privileged writes/reads, blocks
//      Non-Secure / Unprivileged with SLVERR + logs violation + raises IRQ
// =============================================================================

module tb_efuse_and_firewall;
    reg clk, rst_n;
    integer err_cnt;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    // ---- DUT 1: apb_efuse_ctrl ----
    reg         psel, penable, pwrite;
    reg  [7:0]  paddr;
    reg  [31:0] pwdata;
    wire [31:0] prdata, analog_trim;
    wire        pready, pslverr, jtag_lock_active, sec_boot_en;
    wire [1:0]  lcs_state;
    wire [127:0] hw_root_key;

    apb_efuse_ctrl u_efuse (
        .pclk(clk), .presetn(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .prdata(prdata), .pready(pready), .pslverr(pslverr),
        .lcs_state(lcs_state), .jtag_lock_active(jtag_lock_active),
        .sec_boot_en(sec_boot_en), .hw_root_key(hw_root_key), .analog_trim(analog_trim)
    );

    // ---- DUT 2: axi_security_firewall -> axi_sram ----
    reg         reg_en, req_priv, req_sec, deny_wr, viol_clr;
    reg  [31:0] reg_base, reg_limit;
    wire        sec_viol_irq, viol_is_write;
    wire [31:0] viol_addr;
    wire [3:0]  viol_id;

    reg  [3:0]  s_awid, s_arid, s_wstrb;
    reg  [31:0] s_awaddr, s_wdata, s_araddr;
    reg  [7:0]  s_awlen, s_arlen;
    reg  [2:0]  s_awsize, s_arsize, s_awprot, s_arprot;
    reg  [1:0]  s_awburst, s_arburst;
    reg         s_awvalid, s_wlast, s_wvalid, s_bready, s_arvalid, s_rready;
    wire        s_awready, s_wready, s_bvalid, s_arready, s_rlast, s_rvalid;
    wire [3:0]  s_bid, s_rid;
    wire [31:0] s_rdata;
    wire [1:0]  s_bresp, s_rresp;

    wire [3:0]  m_awid, m_bid, m_arid, m_rid, m_wstrb;
    wire [31:0] m_awaddr, m_wdata, m_araddr, m_rdata;
    wire [7:0]  m_awlen, m_arlen;
    wire [2:0]  m_awsize, m_arsize, m_awprot, m_arprot;
    wire [1:0]  m_awburst, m_arburst, m_bresp, m_rresp;
    wire        m_awvalid, m_awready, m_wlast, m_wvalid, m_wready;
    wire        m_bvalid, m_bready, m_arvalid, m_arready, m_rlast, m_rvalid, m_rready;

    axi_security_firewall #(.IDW(4), .AW(32), .DW(32)) u_fw (
        .clk(clk), .rst_n(rst_n),
        .region_en(reg_en), .region_base(reg_base), .region_limit(reg_limit),
        .require_priv(req_priv), .require_secure(req_sec), .deny_write(deny_wr), .viol_clr(viol_clr),
        .sec_viol_irq(sec_viol_irq), .viol_addr(viol_addr), .viol_id(viol_id), .viol_is_write(viol_is_write),
        .s_awid(s_awid), .s_awaddr(s_awaddr), .s_awlen(s_awlen), .s_awsize(s_awsize), .s_awburst(s_awburst), .s_awprot(s_awprot),
        .s_awvalid(s_awvalid), .s_awready(s_awready), .s_wdata(s_wdata), .s_wstrb(s_wstrb), .s_wlast(s_wlast), .s_wvalid(s_wvalid), .s_wready(s_wready),
        .s_bid(s_bid), .s_bresp(s_bresp), .s_bvalid(s_bvalid), .s_bready(s_bready),
        .s_arid(s_arid), .s_araddr(s_araddr), .s_arlen(s_arlen), .s_arsize(s_arsize), .s_arburst(s_arburst), .s_arprot(s_arprot),
        .s_arvalid(s_arvalid), .s_arready(s_arready), .s_rid(s_rid), .s_rdata(s_rdata), .s_rresp(s_rresp), .s_rlast(s_rlast), .s_rvalid(s_rvalid), .s_rready(s_rready),
        .m_awid(m_awid), .m_awaddr(m_awaddr), .m_awlen(m_awlen), .m_awsize(m_awsize), .m_awburst(m_awburst), .m_awprot(m_awprot),
        .m_awvalid(m_awvalid), .m_awready(m_awready), .m_wdata(m_wdata), .m_wstrb(m_wstrb), .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(m_wready),
        .m_bid(m_bid), .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(m_bready),
        .m_arid(m_arid), .m_araddr(m_araddr), .m_arlen(m_arlen), .m_arsize(m_arsize), .m_arburst(m_arburst), .m_arprot(m_arprot),
        .m_arvalid(m_arvalid), .m_arready(m_arready), .m_rid(m_rid), .m_rdata(m_rdata), .m_rresp(m_rresp), .m_rlast(m_rlast), .m_rvalid(m_rvalid), .m_rready(m_rready)
    );

    axi_sram #(.MEM_DEPTH_WORDS(256), .DATA_WIDTH(32)) u_sram (
        .clk(clk), .rst_n(rst_n), .mbist_mode(1'b0),
        .s_awid(m_awid), .s_awaddr(m_awaddr), .s_awlen(m_awlen), .s_awsize(m_awsize), .s_awburst(m_awburst), .s_awvalid(m_awvalid), .s_awready(m_awready),
        .s_wdata(m_wdata), .s_wstrb(m_wstrb), .s_wlast(m_wlast), .s_wvalid(m_wvalid), .s_wready(m_wready),
        .s_bid(m_bid), .s_bresp(m_bresp), .s_bvalid(m_bvalid), .s_bready(m_bready),
        .s_arid(m_arid), .s_araddr(m_araddr), .s_arlen(m_arlen), .s_arsize(m_arsize), .s_arburst(m_arburst), .s_arvalid(m_arvalid), .s_arready(m_arready),
        .s_rid(m_rid), .s_rdata(m_rdata), .s_rresp(m_rresp), .s_rlast(m_rlast), .s_rvalid(m_rvalid), .s_rready(m_rready)
    );

    task automatic apb_wr_t(input [7:0] a, input [31:0] d, output bit slverr);
        begin
            @(negedge clk); psel=1; penable=0; pwrite=1; paddr=a; pwdata=d;
            @(negedge clk); penable=1; #1; slverr = pslverr;
            @(negedge clk); psel=0; penable=0; pwrite=0;
        end
    endtask

    task automatic apb_rd_t(input [7:0] a, output [31:0] d);
        begin
            @(negedge clk); psel=1; penable=0; pwrite=0; paddr=a;
            @(negedge clk); penable=1; #1; d = prdata;
            @(negedge clk); psel=0; penable=0;
        end
    endtask

    task automatic axi_wr(input [31:0] a, input [31:0] d, input [2:0] prot, output [1:0] resp);
        begin
            @(negedge clk);
            s_awid=4'h3; s_awaddr=a; s_awlen=0; s_awsize=3'b010; s_awburst=2'b01; s_awprot=prot; s_awvalid=1;
            while (!s_awready) @(negedge clk);
            @(negedge clk); s_awvalid=0;
            s_wdata=d; s_wstrb=4'hF; s_wlast=1; s_wvalid=1;
            while (!s_wready) @(negedge clk);
            @(negedge clk); s_wvalid=0; s_wlast=0;
            s_bready=1;
            while (!s_bvalid) @(negedge clk);
            resp = s_bresp;
            @(negedge clk); s_bready=0;
        end
    endtask

    task automatic axi_rd(input [31:0] a, input [2:0] prot, output [31:0] d, output [1:0] resp);
        begin
            @(negedge clk);
            s_arid=4'h5; s_araddr=a; s_arlen=0; s_arsize=3'b010; s_arburst=2'b01; s_arprot=prot; s_arvalid=1;
            while (!s_arready) @(negedge clk);
            @(negedge clk); s_arvalid=0;
            s_rready=1;
            while (!s_rvalid) @(negedge clk);
            d = s_rdata; resp = s_rresp;
            @(negedge clk); s_rready=0;
        end
    endtask

    bit se;
    reg [31:0] rd;
    reg [1:0] resp;

    initial begin
        err_cnt=0; rst_n=0; psel=0; penable=0; pwrite=0; paddr=0; pwdata=0;
        reg_en=1; reg_base=32'h0000_0100; reg_limit=32'h0000_01FF;
        req_priv=1; req_sec=1; deny_wr=0; viol_clr=0;
        s_awid=0; s_awaddr=0; s_awlen=0; s_awsize=2; s_awburst=1; s_awprot=0; s_awvalid=0;
        s_wdata=0; s_wstrb=4'hF; s_wlast=0; s_wvalid=0; s_bready=0;
        s_arid=0; s_araddr=0; s_arlen=0; s_arsize=2; s_arburst=1; s_arprot=0; s_arvalid=0; s_rready=0;
        repeat(4) @(posedge clk); rst_n=1; repeat(2) @(posedge clk);

        // Test 1: eFuse sticky OTP + SEC_KEY_LOCK + PROG_LOCK
        $display("[TEST 1] eFuse OTP sticky bits, SEC_KEY_LOCK & JTAG lock...");
        apb_wr_t(8'h04, 32'hA500_1234, se);
        apb_wr_t(8'h04, 32'h00FF_0000, se); // sticky OR -> A5FF_1234
        apb_rd_t(8'h04, rd);
        if (rd !== 32'hA5FF_1234) begin $display("FAIL: OTP sticky rd=%08h", rd); err_cnt=err_cnt+1; end

        apb_wr_t(8'h10, 32'hDEADBEEF, se);
        apb_wr_t(8'h14, 32'hCAFEBABE, se);
        apb_wr_t(8'h18, 32'h01234567, se);
        apb_wr_t(8'h1C, 32'h89ABCDEF, se);
        apb_wr_t(8'h00, 32'h8000_001E, se); // PROG_LOCK | SEC_KEY_LOCK | SEC_BOOT_EN | JTAG_LOCK | LCS=PROD(10)
        apb_rd_t(8'h10, rd);
        if (rd !== 32'd0 || hw_root_key !== 128'hDEADBEEF_CAFEBABE_01234567_89ABCDEF || !jtag_lock_active) begin
            $display("FAIL: SEC_KEY_LOCK/JTAG lock rd=%08h hw_key=%h jtag=%b", rd, hw_root_key, jtag_lock_active);
            err_cnt = err_cnt + 1;
        end
        apb_wr_t(8'h0C, 32'h1111_2222, se);
        if (!se) begin $display("FAIL: PROG_LOCK did not raise PSLVERR"); err_cnt = err_cnt + 1; end

        // Test 2: AXI Security Firewall allows Secure+Privileged (prot=3'b001)
        $display("[TEST 2] AXI Firewall allows Secure+Privileged access...");
        axi_wr(32'h0000_0120, 32'h55AA_33CC, 3'b001, resp);
        if (resp !== 2'b00 || sec_viol_irq) begin $display("FAIL: Allowed write failed resp=%b irq=%b", resp, sec_viol_irq); err_cnt=err_cnt+1; end
        axi_rd(32'h0000_0120, 3'b001, rd, resp);
        if (resp !== 2'b00 || rd !== 32'h55AA_33CC) begin $display("FAIL: Allowed read mismatch rd=%08h resp=%b", rd, resp); err_cnt=err_cnt+1; end

        // Test 3: AXI Security Firewall blocks Non-Secure write (prot=3'b011) with SLVERR + IRQ
        $display("[TEST 3] AXI Firewall blocks Non-Secure write with SLVERR + IRQ...");
        axi_wr(32'h0000_0120, 32'hBAD0_BAD0, 3'b011, resp);
        if (resp !== 2'b10 || !sec_viol_irq || !viol_is_write || viol_addr !== 32'h0000_0120) begin
            $display("FAIL: NS write not blocked resp=%b irq=%b addr=%08h", resp, sec_viol_irq, viol_addr);
            err_cnt = err_cnt + 1;
        end
        // Verify original data untouched!
        axi_rd(32'h0000_0120, 3'b001, rd, resp);
        if (rd !== 32'h55AA_33CC) begin $display("FAIL: Protected SRAM overwritten! rd=%08h", rd); err_cnt=err_cnt+1; end

        // Test 4: AXI Security Firewall blocks Unprivileged read (prot=3'b000)
        $display("[TEST 4] AXI Firewall blocks Unprivileged read with SLVERR...");
        @(negedge clk); viol_clr = 1; @(negedge clk); viol_clr = 0;
        axi_rd(32'h0000_0120, 3'b000, rd, resp);
        if (resp !== 2'b10 || !sec_viol_irq || viol_is_write || rd !== 32'd0) begin
            $display("FAIL: Unpriv read not blocked resp=%b irq=%b rd=%08h", resp, sec_viol_irq, rd);
            err_cnt = err_cnt + 1;
        end

        if (err_cnt == 0) begin
            $display("================================================================");
            $display("PASS: tb_efuse_and_firewall ALL 4 TESTS PASSED (0 errors)");
            $display("================================================================");
            $finish;
        end else begin
            $display("FAIL: tb_efuse_and_firewall FAILED (%0d errors)", err_cnt);
            $fatal(1);
        end
    end
endmodule
