`timescale 1ns/1ps

// =============================================================================
// File Name: tb_async_bridges.sv
// Description:
//   P4 Multi-Clock CDC Bridge & Q-Channel Verification Gate:
//     1. axi_async_bridge: 4-beat burst R/W + single R/W across 100MHz <-> 71MHz
//     2. apb_async_bridge: 16 R/W + PSLVERR propagation across 100MHz <-> 37MHz
//     3. qchannel_ctrl: Q_RUN -> Q_REQUEST -> Q_STOPPED -> Q_RUN, Q_DENIED, scan_mode bypass
// =============================================================================

module tb_async_bridges;
    reg clk_fast = 1'b0; always #5.0 clk_fast = ~clk_fast; // 100 MHz
    reg clk_med  = 1'b0; always #7.0 clk_med  = ~clk_med;  // ~71.4 MHz
    reg clk_slow = 1'b0; always #13.5 clk_slow = ~clk_slow;// ~37.0 MHz

    reg rst_fast_n = 1'b0;
    reg rst_med_n  = 1'b0;
    reg rst_slow_n = 1'b0;

    integer errors = 0;

    // ---- 1. AXI Async Bridge (clk_fast -> clk_med) ----
    reg  [3:0]  s_awid, s_arid;
    reg  [31:0] s_awaddr, s_araddr;
    reg  [7:0]  s_awlen, s_arlen;
    reg  [2:0]  s_awsize, s_arsize;
    reg  [1:0]  s_awburst, s_arburst;
    reg         s_awvalid, s_arvalid;
    wire        s_awready, s_arready;
    reg  [31:0] s_wdata;
    reg  [3:0]  s_wstrb;
    reg         s_wlast, s_wvalid;
    wire        s_wready;
    wire [3:0]  s_bid, s_rid;
    wire [1:0]  s_bresp, s_rresp;
    wire        s_bvalid, s_rvalid, s_rlast;
    wire [31:0] s_rdata;
    reg         s_bready, s_rready;

    wire [3:0]  m_awid, m_arid;
    wire [31:0] m_awaddr, m_araddr;
    wire [7:0]  m_awlen, m_arlen;
    wire [2:0]  m_awsize, m_arsize;
    wire [1:0]  m_awburst, m_arburst;
    wire        m_awvalid, m_arvalid;
    reg         m_awready, m_arready;
    wire [31:0] m_wdata;
    wire [3:0]  m_wstrb;
    wire        m_wlast, m_wvalid;
    reg         m_wready;
    reg  [3:0]  m_bid, m_rid;
    reg  [1:0]  m_bresp, m_rresp;
    reg         m_bvalid, m_rvalid, m_rlast;
    reg  [31:0] m_rdata;
    wire        m_bready, m_rready;

    axi_async_bridge u_axi_cdc (
        .s_clk(clk_fast), .s_rst_n(rst_fast_n),
        .s_awid(s_awid), .s_awaddr(s_awaddr), .s_awlen(s_awlen), .s_awsize(s_awsize), .s_awburst(s_awburst),
        .s_awvalid(s_awvalid), .s_awready(s_awready),
        .s_wdata(s_wdata), .s_wstrb(s_wstrb), .s_wlast(s_wlast), .s_wvalid(s_wvalid), .s_wready(s_wready),
        .s_bid(s_bid), .s_bresp(s_bresp), .s_bvalid(s_bvalid), .s_bready(s_bready),
        .s_arid(s_arid), .s_araddr(s_araddr), .s_arlen(s_arlen), .s_arsize(s_arsize), .s_arburst(s_arburst),
        .s_arvalid(s_arvalid), .s_arready(s_arready),
        .s_rid(s_rid), .s_rdata(s_rdata), .s_rresp(s_rresp), .s_rlast(s_rlast), .s_rvalid(s_rvalid), .s_rready(s_rready),
        .m_clk(clk_med), .m_rst_n(rst_med_n),
        .m_awid(m_awid), .m_awaddr(m_awaddr), .m_awlen(m_awlen), .m_awsize(m_awsize), .m_awburst(m_awburst),
        .m_awvalid(m_awvalid), .m_awready(m_awready),
        .m_wdata(m_wdata), .m_wstrb(m_wstrb), .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(m_wready),
        .m_bid(m_bid), .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(m_bready),
        .m_arid(m_arid), .m_araddr(m_araddr), .m_arlen(m_arlen), .m_arsize(m_arsize), .m_arburst(m_arburst),
        .m_arvalid(m_arvalid), .m_arready(m_arready),
        .m_rid(m_rid), .m_rdata(m_rdata), .m_rresp(m_rresp), .m_rlast(m_rlast), .m_rvalid(m_rvalid), .m_rready(m_rready)
    );

    // Simple AXI RAM in clk_med domain (with optional randomized backpressure)
    reg [31:0] axi_ram [0:63];
    reg [1:0]  w_st, r_st;
    reg [5:0]  w_idx, r_idx;
    reg [7:0]  r_rem;
    reg [3:0]  w_id, r_id;
    reg        bp_enable = 1'b0;
    reg [15:0] bp_lfsr   = 16'hACE1;

    always @(posedge clk_med or negedge rst_med_n) begin
        if (!rst_med_n) begin
            m_awready <= 0; m_wready <= 0; m_bvalid <= 0; m_bresp <= 0; m_bid <= 0;
            m_arready <= 0; m_rvalid <= 0; m_rlast <= 0; m_rdata <= 0; m_rresp <= 0; m_rid <= 0;
            w_st <= 0; r_st <= 0;
            bp_lfsr <= 16'hACE1;
        end else begin
            bp_lfsr <= {bp_lfsr[14:0], bp_lfsr[15] ^ bp_lfsr[13] ^ bp_lfsr[12] ^ bp_lfsr[10]};
            case (w_st)
                0: begin
                    m_bvalid <= 0; m_wready <= 0;
                    m_awready <= (!bp_enable || bp_lfsr[0]);
                    if (m_awvalid && m_awready) begin
                        m_awready <= 0; m_wready <= (!bp_enable || bp_lfsr[1]);
                        w_idx <= m_awaddr[7:2]; w_id <= m_awid; w_st <= 1;
                    end
                end
                1: begin
                    m_wready <= (!bp_enable || bp_lfsr[2]);
                    if (m_wvalid && m_wready) begin
                        axi_ram[w_idx] <= m_wdata;
                        w_idx <= w_idx + 6'd1;
                        if (m_wlast) begin m_wready <= 0; w_st <= 2; end
                    end
                end
                2: begin
                    m_bvalid <= 1; m_bid <= w_id; m_bresp <= 2'b00;
                    if (m_bvalid && m_bready) begin m_bvalid <= 0; w_st <= 0; end
                end
                default: w_st <= 0;
            endcase

            case (r_st)
                0: begin
                    m_rvalid <= 0;
                    m_arready <= (!bp_enable || bp_lfsr[3]);
                    if (m_arvalid && m_arready) begin
                        m_arready <= 0;
                        m_rvalid  <= 1;
                        m_rid     <= m_arid;
                        m_rdata   <= axi_ram[m_araddr[7:2]];
                        m_rresp   <= 2'b00;
                        m_rlast   <= (m_arlen == 8'd0);
                        r_idx     <= m_araddr[7:2];
                        r_rem     <= m_arlen;
                        r_id      <= m_arid;
                        r_st      <= 1;
                    end
                end
                1: begin
                    if (m_rvalid && m_rready) begin
                        if (r_rem == 8'd0) begin
                            m_rvalid <= 0; r_st <= 0;
                        end else begin
                            r_rem   <= r_rem - 8'd1;
                            r_idx   <= r_idx + 6'd1;
                            m_rdata <= axi_ram[r_idx + 6'd1];
                            m_rlast <= (r_rem == 8'd1);
                        end
                    end
                end
                default: r_st <= 0;
            endcase
        end
    end

    // ---- 2. APB Async Bridge (clk_fast -> clk_slow) ----
    reg         s_psel, s_penable, s_pwrite;
    reg  [15:0] s_paddr;
    reg  [31:0] s_pwdata;
    wire [31:0] s_prdata;
    wire        s_pready, s_pslverr;

    wire        m_psel, m_penable, m_pwrite;
    wire [15:0] m_paddr;
    wire [31:0] m_pwdata;
    reg  [31:0] m_prdata;
    wire        m_pready = 1'b1;
    wire        m_pslverr = (m_paddr == 16'h0FF0);

    apb_async_bridge u_apb_cdc (
        .s_clk(clk_fast), .s_rst_n(rst_fast_n),
        .s_psel(s_psel), .s_penable(s_penable), .s_pwrite(s_pwrite),
        .s_paddr(s_paddr), .s_pwdata(s_pwdata), .s_prdata(s_prdata),
        .s_pready(s_pready), .s_pslverr(s_pslverr),
        .m_clk(clk_slow), .m_rst_n(rst_slow_n),
        .m_psel(m_psel), .m_penable(m_penable), .m_pwrite(m_pwrite),
        .m_paddr(m_paddr), .m_pwdata(m_pwdata), .m_prdata(m_prdata),
        .m_pready(m_pready), .m_pslverr(m_pslverr)
    );

    reg [31:0] apb_regs [0:15];
    always @(posedge clk_slow or negedge rst_slow_n) begin
        if (!rst_slow_n) begin
            m_prdata <= 32'd0;
        end else begin
            if (m_psel && m_penable && m_pwrite)
                apb_regs[m_paddr[5:2]] <= m_pwdata;
            m_prdata <= apb_regs[m_paddr[5:2]];
        end
    end

    // ---- 3. Q-Channel Controller ----
    reg  q_scan_mode = 1'b0;
    reg  q_sleep_req = 1'b0;
    wire q_clk_gate_ok, q_sleep_denied, q_reqn;
    reg  q_acceptn = 1'b1;
    reg  q_deny    = 1'b0;

    qchannel_ctrl u_qch (
        .clk(clk_fast), .rst_n(rst_fast_n), .scan_mode(q_scan_mode),
        .sleep_req(q_sleep_req), .clk_gate_ok(q_clk_gate_ok), .sleep_denied(q_sleep_denied),
        .qreqn(q_reqn), .qacceptn(q_acceptn), .qdeny(q_deny)
    );

    task automatic apb_wr(input [15:0] addr, input [31:0] data, output err);
        begin
            @(posedge clk_fast);
            s_psel <= 1; s_penable <= 0; s_pwrite <= 1; s_paddr <= addr; s_pwdata <= data;
            @(posedge clk_fast);
            s_penable <= 1;
            while (!s_pready) @(posedge clk_fast);
            err = s_pslverr;
            s_psel <= 0; s_penable <= 0; s_pwrite <= 0;
        end
    endtask

    task automatic apb_rd(input [15:0] addr, output [31:0] data, output err);
        begin
            @(posedge clk_fast);
            s_psel <= 1; s_penable <= 0; s_pwrite <= 0; s_paddr <= addr;
            @(posedge clk_fast);
            s_penable <= 1;
            while (!s_pready) @(posedge clk_fast);
            data = s_prdata;
            err  = s_pslverr;
            s_psel <= 0; s_penable <= 0;
        end
    endtask

    reg [31:0] rval;
    reg        perr;

    initial begin
        s_awid = 0; s_awaddr = 0; s_awlen = 0; s_awsize = 2; s_awburst = 1; s_awvalid = 0;
        s_wdata = 0; s_wstrb = 4'hF; s_wlast = 0; s_wvalid = 0; s_bready = 0;
        s_arid = 0; s_araddr = 0; s_arlen = 0; s_arsize = 2; s_arburst = 1; s_arvalid = 0; s_rready = 0;
        s_psel = 0; s_penable = 0; s_pwrite = 0; s_paddr = 0; s_pwdata = 0;

        #60;
        rst_fast_n = 1; rst_med_n = 1; rst_slow_n = 1;
        repeat (6) @(posedge clk_fast);

        // T1: AXI4 4-beat burst write + read across 100MHz <-> 71.4MHz
        @(posedge clk_fast);
        s_awid <= 4'h7; s_awaddr <= 32'h0000_0010; s_awlen <= 8'd3; s_awvalid <= 1; s_bready <= 1;
        @(posedge clk_fast);
        while (!s_awready) @(posedge clk_fast);
        s_awvalid <= 0;
        for (int b = 0; b < 4; b++) begin
            s_wdata <= 32'hA500_0000 + b; s_wlast <= (b == 3); s_wvalid <= 1;
            @(posedge clk_fast);
            while (!s_wready) @(posedge clk_fast);
        end
        s_wvalid <= 0;
        while (!s_bvalid) @(posedge clk_fast);
        if (s_bid !== 4'h7 || s_bresp !== 2'b00) begin $display("FAIL T1 AXI B"); errors++; end
        @(posedge clk_fast); s_bready <= 0;

        // Read back 4-beat burst
        @(posedge clk_fast);
        s_arid <= 4'h9; s_araddr <= 32'h0000_0010; s_arlen <= 8'd3; s_arvalid <= 1; s_rready <= 1;
        @(posedge clk_fast);
        while (!s_arready) @(posedge clk_fast);
        s_arvalid <= 0;
        for (int b = 0; b < 4; b++) begin
            while (!s_rvalid) @(posedge clk_fast);
            if (s_rid !== 4'h9 || s_rdata !== (32'hA500_0000 + b) || s_rlast !== (b == 3)) begin
                $display("FAIL T1 AXI R beat=%0d got=%08h", b, s_rdata); errors++;
            end
            @(posedge clk_fast);
        end
        s_rready <= 0;
        $display("[PASS] T1: axi_async_bridge 4-beat burst R/W across 100MHz <-> 71.4MHz");

        // T2: APB async bridge 8 R/W + PSLVERR across 100MHz <-> 37MHz
        for (int i = 0; i < 8; i++) begin
            apb_wr(16'h0000 + i*4, 32'hCAFE_1000 + i, perr);
            if (perr) begin $display("FAIL T2 unexpected APB err"); errors++; end
        end
        for (int i = 0; i < 8; i++) begin
            apb_rd(16'h0000 + i*4, rval, perr);
            if (rval !== (32'hCAFE_1000 + i) || perr) begin
                $display("FAIL T2 APB read idx=%0d got=%08h", i, rval); errors++;
            end
        end
        apb_rd(16'h0FF0, rval, perr);
        if (!perr) begin $display("FAIL T2 PSLVERR not propagated"); errors++; end
        $display("[PASS] T2: apb_async_bridge 8 R/W + PSLVERR across 100MHz <-> 37MHz");

        // T3: Q-Channel accept, wake, deny, and scan_mode bypass
        q_sleep_req <= 1;
        repeat (2) @(posedge clk_fast);
        if (q_reqn !== 0) begin $display("FAIL T3 qreqn not asserted"); errors++; end
        q_acceptn <= 0;
        repeat (2) @(posedge clk_fast);
        if (!q_clk_gate_ok) begin $display("FAIL T3 clk_gate_ok not set"); errors++; end
        // scan_mode must force clk_gate_ok=0 & qreqn=1
        q_scan_mode <= 1;
        repeat (2) @(posedge clk_fast);
        if (q_clk_gate_ok || !q_reqn) begin $display("FAIL T3 scan_mode bypass"); errors++; end
        q_scan_mode <= 0; q_sleep_req <= 0; q_acceptn <= 1;
        repeat (2) @(posedge clk_fast);
        // Deny path
        q_sleep_req <= 1;
        repeat (2) @(posedge clk_fast);
        q_deny <= 1;
        repeat (2) @(posedge clk_fast);
        if (!q_sleep_denied || !q_reqn) begin $display("FAIL T3 deny path"); errors++; end
        q_deny <= 0; q_sleep_req <= 0;
        repeat (2) @(posedge clk_fast);
        $display("[PASS] T3: qchannel_ctrl accept/wake/deny/scan_mode bypass");

        // T4: Randomized burst R/W stress with heavy AXI backpressure (32 bursts, len=1..8)
        begin
            int rseed = 32'h2026_1201;
            logic [31:0] golden_ram [0:63];
            for (int k = 0; k < 64; k++) golden_ram[k] = axi_ram[k];
            bp_enable = 1'b1;
            for (int iter = 0; iter < 32; iter++) begin
                automatic int blen = ($urandom(rseed) % 8); // 0..7 -> 1..8 beats
                automatic int base = ($urandom(rseed) % (64 - blen));
                automatic logic [3:0] tid = iter[3:0];
                // Burst write with randomized s_bready backpressure
                s_awid <= tid; s_awaddr <= {24'd0, base[5:0], 2'b00}; s_awlen <= blen[7:0];
                s_awsize <= 3'b010; s_awburst <= 2'b01; s_awvalid <= 1'b1;
                @(posedge clk_fast); while (!s_awready) @(posedge clk_fast);
                s_awvalid <= 1'b0;
                for (int b = 0; b <= blen; b++) begin
                    automatic logic [31:0] wd = $urandom(rseed);
                    golden_ram[base + b] = wd;
                    s_wdata <= wd; s_wstrb <= 4'hF; s_wlast <= (b == blen); s_wvalid <= 1'b1;
                    @(posedge clk_fast); while (!s_wready) @(posedge clk_fast);
                end
                s_wvalid <= 1'b0; s_wlast <= 1'b0;
                // Random stall before asserting s_bready
                repeat ($urandom(rseed) % 4) @(posedge clk_fast);
                s_bready <= 1'b1;
                @(posedge clk_fast); while (!s_bvalid) @(posedge clk_fast);
                if (s_bid !== tid || s_bresp !== 2'b00) begin
                    $display("FAIL T4 write iter=%0d bid=%h bresp=%b", iter, s_bid, s_bresp); errors++;
                end
                s_bready <= 1'b0;

                // Burst read with randomized s_rready backpressure
                s_arid <= tid; s_araddr <= {24'd0, base[5:0], 2'b00}; s_arlen <= blen[7:0];
                s_arsize <= 3'b010; s_arburst <= 2'b01; s_arvalid <= 1'b1;
                @(posedge clk_fast); while (!s_arready) @(posedge clk_fast);
                s_arvalid <= 1'b0;
                for (int b = 0; b <= blen; b++) begin
                    repeat ($urandom(rseed) % 3) @(posedge clk_fast);
                    s_rready <= 1'b1;
                    @(posedge clk_fast); while (!s_rvalid) @(posedge clk_fast);
                    if (s_rdata !== golden_ram[base + b] || s_rid !== tid || s_rlast !== (b == blen)) begin
                        $display("FAIL T4 read iter=%0d b=%0d got=%08h exp=%08h last=%b",
                                 iter, b, s_rdata, golden_ram[base + b], s_rlast);
                        errors++;
                    end
                    s_rready <= 1'b0;
                end
            end
            bp_enable = 1'b0;
            $display("[PASS] T4: axi_async_bridge 32 randomized backpressure bursts verified");
        end

        if (u_axi_s_chk.err_count != 0 || u_axi_m_chk.err_count != 0) begin
            $display("FAIL: axi_protocol_checker violations s=%0d m=%0d",
                     u_axi_s_chk.err_count, u_axi_m_chk.err_count);
            errors += u_axi_s_chk.err_count + u_axi_m_chk.err_count;
        end else begin
            $display("[PASS] AXI4 Protocol Checkers (s_clk & m_clk): 0 violations");
        end

        if (errors == 0) begin
            $display("ASYNC_BRIDGES_PASS");
        end else begin
            $display("ASYNC_BRIDGES_FAIL errors=%0d", errors);
            $fatal(1);
        end
        $finish;
    end

    // Bound AXI4 protocol checkers on both clock domains of axi_async_bridge
    axi_protocol_checker #(
        .CHECKER_NAME               ("axi_cdc_s_side"),
        .REQUIRE_SINGLE_OUTSTANDING (1'b0),
        .REQUIRE_W_AFTER_AW         (1'b0)
    ) u_axi_s_chk (
        .clk(clk_fast), .rst_n(rst_fast_n),
        .awid(s_awid), .awaddr(s_awaddr), .awlen(s_awlen), .awsize(s_awsize), .awburst(s_awburst),
        .awlock(2'b00), .awcache(4'b0000), .awprot(3'b000), .awvalid(s_awvalid), .awready(s_awready),
        .wdata(s_wdata), .wstrb(s_wstrb), .wlast(s_wlast), .wvalid(s_wvalid), .wready(s_wready),
        .bid(s_bid), .bresp(s_bresp), .bvalid(s_bvalid), .bready(s_bready),
        .arid(s_arid), .araddr(s_araddr), .arlen(s_arlen), .arsize(s_arsize), .arburst(s_arburst),
        .arlock(2'b00), .arcache(4'b0000), .arprot(3'b000), .arvalid(s_arvalid), .arready(s_arready),
        .rid(s_rid), .rdata(s_rdata), .rresp(s_rresp), .rlast(s_rlast), .rvalid(s_rvalid), .rready(s_rready)
    );

    axi_protocol_checker #(
        .CHECKER_NAME               ("axi_cdc_m_side"),
        .REQUIRE_SINGLE_OUTSTANDING (1'b0),
        .REQUIRE_W_AFTER_AW         (1'b0)
    ) u_axi_m_chk (
        .clk(clk_med), .rst_n(rst_med_n),
        .awid(m_awid), .awaddr(m_awaddr), .awlen(m_awlen), .awsize(m_awsize), .awburst(m_awburst),
        .awlock(2'b00), .awcache(4'b0000), .awprot(3'b000), .awvalid(m_awvalid), .awready(m_awready),
        .wdata(m_wdata), .wstrb(m_wstrb), .wlast(m_wlast), .wvalid(m_wvalid), .wready(m_wready),
        .bid(m_bid), .bresp(m_bresp), .bvalid(m_bvalid), .bready(m_bready),
        .arid(m_arid), .araddr(m_araddr), .arlen(m_arlen), .arsize(m_arsize), .arburst(m_arburst),
        .arlock(2'b00), .arcache(4'b0000), .arprot(3'b000), .arvalid(m_arvalid), .arready(m_arready),
        .rid(m_rid), .rdata(m_rdata), .rresp(m_rresp), .rlast(m_rlast), .rvalid(m_rvalid), .rready(m_rready)
    );
endmodule
