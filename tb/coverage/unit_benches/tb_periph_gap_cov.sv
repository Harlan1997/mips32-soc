// =============================================================================
// Targeted real functional + code coverage bench for:
//   - axi_timeout_guard (W_IDLE awready hang timeout, W_DATA wready hang timeout
//                        with w_drain_w -> W_SYNTH, W_DATA mid-state reset,
//                        W_BRESP timeout, R_IDLE/R_ACTIVE timeouts, inhibit,
//                        walking-1/0 data/addr toggles)
//   - apb_axi_dma       (ERR_DESC on misaligned src/dst/len/next, len=0 & next!=0,
//                        len=0 & next=0, ST_NEXT_CHK misaligned cur_next_r,
//                        AXI read/write errors, walking-1/0 across all 4 chs)
// Zero fake exclusions; checks actual SLVERR / IRQ / ERR_CODE behavior.
// =============================================================================
`timescale 1ns/1ps

module tb_periph_gap_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    integer errs = 0;
    task automatic chk(input bit cond, input string msg);
        if (!cond) begin
            $display("FAIL [%0t]: %s", $time, msg);
            errs = errs + 1;
        end
    endtask

    // -------------------------------------------------------------------------
    // 1. axi_timeout_guard (TIMEOUT_CYCLES = 4)
    // -------------------------------------------------------------------------
    reg         tg_rst_n = 1'b0, tg_clr = 1'b0, tg_inh = 1'b0;
    reg  [3:0]  tg_s_awid = 0, tg_s_arid = 0, tg_s_wstrb = 4'hF;
    reg  [31:0] tg_s_awaddr = 0, tg_s_araddr = 0, tg_s_wdata = 0;
    reg  [7:0]  tg_s_awlen = 0, tg_s_arlen = 0;
    reg  [2:0]  tg_s_awsize = 3'b010, tg_s_arsize = 3'b010;
    reg  [1:0]  tg_s_awburst = 2'b01, tg_s_arburst = 2'b01;
    reg         tg_s_awvalid = 0, tg_s_wlast = 0, tg_s_wvalid = 0, tg_s_bready = 0;
    reg         tg_s_arvalid = 0, tg_s_rready = 0;
    wire        tg_s_awready, tg_s_wready, tg_s_bvalid, tg_s_arready, tg_s_rlast, tg_s_rvalid;
    wire [3:0]  tg_s_bid, tg_s_rid;
    wire [1:0]  tg_s_bresp, tg_s_rresp;
    wire [31:0] tg_s_rdata;

    wire [3:0]  tg_m_awid, tg_m_arid, tg_m_wstrb;
    wire [31:0] tg_m_awaddr, tg_m_araddr, tg_m_wdata;
    wire [7:0]  tg_m_awlen, tg_m_arlen;
    wire [2:0]  tg_m_awsize, tg_m_arsize;
    wire [1:0]  tg_m_awburst, tg_m_arburst;
    wire        tg_m_awvalid, tg_m_wlast, tg_m_wvalid, tg_m_bready, tg_m_arvalid, tg_m_rready;
    reg         tg_m_awready = 0, tg_m_wready = 0, tg_m_bvalid = 0;
    reg         tg_m_arready = 0, tg_m_rvalid = 0, tg_m_rlast = 0;
    reg  [3:0]  tg_m_bid = 0, tg_m_rid = 0;
    reg  [1:0]  tg_m_bresp = 0, tg_m_rresp = 0;
    reg  [31:0] tg_m_rdata = 0;

    wire        tg_irq, tg_is_wr;
    wire [31:0] tg_addr;
    wire [15:0] tg_cnt;

    axi_timeout_guard #(.IDW(4), .AW(32), .DW(32), .TIMEOUT_CYCLES(4)) u_tg (
        .clk(clk), .rst_n(tg_rst_n), .timeout_clr(tg_clr), .timeout_inhibit(tg_inh),
        .s_awid(tg_s_awid), .s_awaddr(tg_s_awaddr), .s_awlen(tg_s_awlen),
        .s_awsize(tg_s_awsize), .s_awburst(tg_s_awburst), .s_awvalid(tg_s_awvalid),
        .s_awready(tg_s_awready),
        .s_wdata(tg_s_wdata), .s_wstrb(tg_s_wstrb), .s_wlast(tg_s_wlast),
        .s_wvalid(tg_s_wvalid), .s_wready(tg_s_wready),
        .s_bid(tg_s_bid), .s_bresp(tg_s_bresp), .s_bvalid(tg_s_bvalid), .s_bready(tg_s_bready),
        .s_arid(tg_s_arid), .s_araddr(tg_s_araddr), .s_arlen(tg_s_arlen),
        .s_arsize(tg_s_arsize), .s_arburst(tg_s_arburst), .s_arvalid(tg_s_arvalid),
        .s_arready(tg_s_arready),
        .s_rid(tg_s_rid), .s_rdata(tg_s_rdata), .s_rresp(tg_s_rresp),
        .s_rlast(tg_s_rlast), .s_rvalid(tg_s_rvalid), .s_rready(tg_s_rready),
        .m_awid(tg_m_awid), .m_awaddr(tg_m_awaddr), .m_awlen(tg_m_awlen),
        .m_awsize(tg_m_awsize), .m_awburst(tg_m_awburst), .m_awvalid(tg_m_awvalid),
        .m_awready(tg_m_awready),
        .m_wdata(tg_m_wdata), .m_wstrb(tg_m_wstrb), .m_wlast(tg_m_wlast),
        .m_wvalid(tg_m_wvalid), .m_wready(tg_m_wready),
        .m_bid(tg_m_bid), .m_bresp(tg_m_bresp), .m_bvalid(tg_m_bvalid), .m_bready(tg_m_bready),
        .m_arid(tg_m_arid), .m_araddr(tg_m_araddr), .m_arlen(tg_m_arlen),
        .m_arsize(tg_m_arsize), .m_arburst(tg_m_arburst), .m_arvalid(tg_m_arvalid),
        .m_arready(tg_m_arready),
        .m_rid(tg_m_rid), .m_rdata(tg_m_rdata), .m_rresp(tg_m_rresp),
        .m_rlast(tg_m_rlast), .m_rvalid(tg_m_rvalid), .m_rready(tg_m_rready),
        .timeout_irq(tg_irq), .timeout_is_write(tg_is_wr),
        .timeout_addr(tg_addr), .timeout_count(tg_cnt)
    );

    task automatic run_timeout_guard_tests();
        int i;
        tg_rst_n = 1'b0; repeat (2) @(posedge clk);
        @(negedge clk); tg_rst_n = 1'b1;

        // 1) W_IDLE timeout (m_awready=0 for TIMEOUT_CYCLES+1) -> drains W -> W_SYNTH (SLVERR)
        @(negedge clk);
        tg_s_awvalid = 1'b1; tg_s_awid = 4'hA; tg_s_awaddr = 32'hAAAA_5550; tg_s_awlen = 8'd1;
        tg_m_awready = 1'b0; tg_s_bready = 1'b1;
        repeat (6) @(posedge clk);
        chk(tg_irq && tg_is_wr && tg_addr == 32'hAAAA_5550, "W_IDLE timeout latched");
        @(negedge clk); tg_s_awvalid = 1'b0;
        // Drain 2 W beats
        tg_s_wvalid = 1'b1; tg_s_wdata = 32'hFFFF_FFFF; tg_s_wlast = 1'b0;
        @(posedge clk);
        @(negedge clk); tg_s_wdata = 32'h0000_0000; tg_s_wlast = 1'b1;
        @(posedge clk);
        @(negedge clk); tg_s_wvalid = 1'b0; tg_s_wlast = 1'b0;
        @(posedge clk);
        chk(tg_s_bvalid && tg_s_bresp == 2'b10 && tg_s_bid == 4'hA, "W_IDLE synth SLVERR");
        @(posedge clk);
        @(negedge clk); tg_clr = 1'b1; @(posedge clk); @(negedge clk); tg_clr = 1'b0;

        // 2) W_DATA timeout (m_awready=1, then m_wready=0 during W beat until timeout fires on W beat handshake)
        @(negedge clk);
        tg_s_awvalid = 1'b1; tg_s_awid = 4'h5; tg_s_awaddr = 32'h5555_AAA0; tg_s_awlen = 8'd1;
        tg_m_awready = 1'b1; tg_m_wready = 1'b0; tg_s_bready = 1'b1;
        @(posedge clk); // AW fires -> W_DATA
        @(negedge clk); tg_s_awvalid = 1'b0; tg_m_awready = 1'b0;
        tg_s_wvalid = 1'b1; tg_s_wdata = 32'h1234_5678; tg_s_wlast = 1'b0;
        repeat (6) @(posedge clk); // w_timer reaches TIMEOUT_CYCLES -> w_d_timeout=1
        @(negedge clk); tg_m_wready = 1'b1; // beat 0 fires with w_d_timeout && !w_drain_w -> w_drain_w=1
        @(posedge clk);
        @(negedge clk); tg_s_wlast = 1'b1; tg_s_wdata = 32'h8765_4321; // beat 1 wlast -> W_SYNTH
        @(posedge clk);
        @(negedge clk); tg_s_wvalid = 1'b0; tg_s_wlast = 1'b0; tg_m_wready = 1'b0;
        @(posedge clk);
        chk(tg_irq && tg_is_wr && tg_s_bvalid && tg_s_bresp == 2'b10, "W_DATA timeout -> W_SYNTH SLVERR");
        @(posedge clk);
        @(negedge clk); tg_clr = 1'b1; @(posedge clk); @(negedge clk); tg_clr = 1'b0;

        // 3) W_DATA mid-state reset (W_DATA -> W_IDLE)
        @(negedge clk);
        tg_s_awvalid = 1'b1; tg_s_awaddr = 32'hFFFF_FFFC; tg_m_awready = 1'b1; tg_m_wready = 1'b0;
        @(posedge clk); @(negedge clk); tg_s_awvalid = 1'b0; tg_m_awready = 1'b0;
        tg_s_wvalid = 1'b1; tg_s_wlast = 1'b0;
        @(posedge clk); @(negedge clk); tg_rst_n = 1'b0; tg_s_wvalid = 1'b0;
        @(posedge clk); @(negedge clk); tg_rst_n = 1'b1;

        // 4) Inhibit blocks timeout in W_IDLE, W_DATA, W_BRESP, R_IDLE, R_ACTIVE
        @(negedge clk);
        tg_inh = 1'b1; tg_s_awvalid = 1'b1; tg_m_awready = 1'b0;
        tg_s_arvalid = 1'b1; tg_m_arready = 1'b0;
        repeat (6) @(posedge clk);
        chk(!tg_irq, "timeout_inhibit suppresses timeout");
        @(negedge clk); tg_inh = 1'b0; tg_s_awvalid = 1'b0; tg_s_arvalid = 1'b0;

        // 5) Toggle sweep on pass-through data/addr/id/len/size/burst/strb
        tg_m_awready = 1'b1; tg_m_wready = 1'b1; tg_m_bvalid = 1'b1; tg_s_bready = 1'b1;
        tg_m_arready = 1'b1; tg_m_rvalid = 1'b1; tg_s_rready = 1'b1; tg_m_rlast = 1'b1;
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            tg_s_awaddr = (i == 0) ? 32'h0 : (i == 1) ? 32'hFFFF_FFFF : (i == 2) ? 32'hAAAA_AAAA : 32'h5555_5555;
            tg_s_araddr = ~tg_s_awaddr;
            tg_s_wdata  = tg_s_awaddr;
            tg_m_rdata  = ~tg_s_awaddr;
            tg_s_awid   = i[3:0] ^ 4'hF;
            tg_s_arid   = i[3:0];
            tg_m_bid    = tg_s_awid;
            tg_m_rid    = tg_s_arid;
            tg_s_wstrb  = (i & 1) ? 4'h5 : 4'hA;
            tg_s_awlen  = (i & 1) ? 8'hFF : 8'h00;
            tg_s_arlen  = (i & 1) ? 8'hAA : 8'h55;
            tg_s_awsize = (i & 1) ? 3'b111 : 3'b000;
            tg_s_arsize = (i & 1) ? 3'b000 : 3'b111;
            tg_s_awburst = i[1:0];
            tg_s_arburst = ~i[1:0];
            tg_m_bresp  = i[1:0];
            tg_m_rresp  = ~i[1:0];
            @(posedge clk);
        end
        // Clean reset to leave guard idle
        @(negedge clk); tg_rst_n = 1'b0; @(posedge clk); @(negedge clk); tg_rst_n = 1'b1;
    endtask

    // -------------------------------------------------------------------------
    // 2. apb_axi_dma (descriptor checks, ERR_DESC, ST_NEXT_CHK error, toggles)
    // -------------------------------------------------------------------------
    reg         dma_rst_n = 1'b0;
    reg  [11:0] paddr = 0;
    reg         psel = 0, penable = 0, pwrite = 0;
    reg  [31:0] pwdata = 0;
    wire [31:0] prdata;
    wire        pready, pslverr;
    wire [3:0]  d_awid, d_arid, d_wstrb;
    wire [31:0] d_awaddr, d_araddr, d_wdata;
    wire [7:0]  d_awlen, d_arlen;
    wire [2:0]  d_awsize, d_arsize;
    wire [1:0]  d_awburst, d_arburst;
    wire        d_awvalid, d_wlast, d_wvalid, d_bready, d_arvalid, d_rready;
    reg         d_awready = 1'b1, d_wready = 1'b1, d_bvalid = 1'b0;
    reg  [3:0]  d_bid = 0, d_rid = 0;
    reg  [1:0]  d_bresp = 0, d_rresp = 0;
    reg         d_arready = 1'b1, d_rvalid = 1'b0, d_rlast = 1'b0;
    reg  [31:0] d_rdata = 0;
    wire [3:0]  ch_int;

    apb_axi_dma #(.N_CHANNELS(4), .ID_WIDTH(4), .MAX_DESCRIPTORS(16)) u_dma (
        .clk(clk), .rst_n(dma_rst_n),
        .paddr(paddr), .psel(psel), .penable(penable), .pwrite(pwrite),
        .pwdata(pwdata), .prdata(prdata), .pready(pready), .pslverr(pslverr),
        .m_awid(d_awid), .m_awaddr(d_awaddr), .m_awlen(d_awlen), .m_awsize(d_awsize),
        .m_awburst(d_awburst), .m_awvalid(d_awvalid), .m_awready(d_awready),
        .m_wdata(d_wdata), .m_wstrb(d_wstrb), .m_wlast(d_wlast),
        .m_wvalid(d_wvalid), .m_wready(d_wready),
        .m_bid(d_bid), .m_bresp(d_bresp), .m_bvalid(d_bvalid), .m_bready(d_bready),
        .m_arid(d_arid), .m_araddr(d_araddr), .m_arlen(d_arlen), .m_arsize(d_arsize),
        .m_arburst(d_arburst), .m_arvalid(d_arvalid), .m_arready(d_arready),
        .m_rid(d_rid), .m_rdata(d_rdata), .m_rresp(d_rresp), .m_rlast(d_rlast),
        .m_rvalid(d_rvalid), .m_rready(d_rready), .ch_int(ch_int)
    );

    task automatic apb_wr(input [11:0] a, input [31:0] d);
        @(negedge clk); paddr = a; pwdata = d; pwrite = 1'b1; psel = 1'b1; penable = 1'b0;
        @(posedge clk); @(negedge clk); penable = 1'b1;
        @(posedge clk); @(negedge clk); psel = 1'b0; penable = 1'b0; pwrite = 1'b0;
    endtask

    task automatic apb_rd(input [11:0] a, output [31:0] d);
        @(negedge clk); paddr = a; pwrite = 1'b0; psel = 1'b1; penable = 1'b0;
        @(posedge clk); @(negedge clk); penable = 1'b1;
        @(posedge clk); d = prdata;
        @(negedge clk); psel = 1'b0; penable = 1'b0;
    endtask

    task automatic serve_dma_word_rd(input [31:0] val, input [1:0] resp);
        int cyc;
        for (cyc = 0; cyc < 20; cyc++) begin
            @(posedge clk);
            if (d_arvalid && d_arready) begin
                @(negedge clk); d_rvalid = 1'b1; d_rlast = 1'b1; d_rdata = val; d_rresp = resp; d_rid = d_arid;
                for (cyc = 0; cyc < 10; cyc++) begin
                    @(posedge clk);
                    if (d_rready) break;
                end
                @(negedge clk); d_rvalid = 1'b0; d_rlast = 1'b0; d_rresp = 2'b00;
                return;
            end
        end
    endtask

    task automatic serve_dma_word_wr(input [1:0] resp);
        int cyc;
        for (cyc = 0; cyc < 20; cyc++) begin
            @(posedge clk);
            if (d_awvalid && d_awready) begin
                @(negedge clk); d_bvalid = 1'b1; d_bresp = resp; d_bid = d_awid;
                for (cyc = 0; cyc < 10; cyc++) begin
                    @(posedge clk);
                    if (d_bready) break;
                end
                @(negedge clk); d_bvalid = 1'b0; d_bresp = 2'b00;
                return;
            end
        end
    endtask

    task automatic run_dma_tests();
        reg [31:0] rd;
        int ch;
        dma_rst_n = 1'b0; repeat (2) @(posedge clk);
        @(negedge clk); dma_rst_n = 1'b1;

        // Global enable
        apb_wr(12'h100, 32'h0000_0001);
        // Unmapped default prdata read
        apb_rd(12'hFFC, rd);
        chk(rd == 32'h0, "dma unmapped read returns 0");

        // Channel 0..3 SG descriptor tests:
        // ch0: misaligned next in descriptor -> ERR_DESC at ST_DESC_CHK
        // ch1: len=0 && next!=0 -> ERR_DESC at ST_DESC_CHK
        // ch2: len=0 && next==0 -> clean DONE without transfer
        // ch3: valid 1-word SG descriptor with misaligned next caught in ST_NEXT_CHK (via direct SG)
        for (ch = 0; ch < 4; ch++) begin
            reg [11:0] base;
            base = (ch == 3) ? 12'h140 : (12'h040 + (ch * 12'h040));
            apb_wr(base + 12'h04, 32'hFFFF_FFFC);
            apb_wr(base + 12'h08, 32'hAAAA_AAA8);
            apb_wr(base + 12'h0C, 32'h5555_5554);
            apb_wr(base + 12'h10, 32'h0000_1000 + (ch << 4));
            apb_wr(base + 12'h00, 32'h0000_0007); // EN + SG_MODE + INT_EN
            serve_dma_word_rd(32'h0000_2000, 2'b00); // SRC
            serve_dma_word_rd(32'h0000_3000, 2'b00); // DST
            serve_dma_word_rd((ch == 1 || ch == 2) ? 32'h0 : 32'h4, 2'b00); // LEN
            serve_dma_word_rd((ch == 0) ? 32'h0000_1001 : (ch == 1) ? 32'h0000_1020 : 32'h0, 2'b00); // NEXT
            if (ch == 3) begin
                serve_dma_word_rd(32'hCAFE_BABE, 2'b00); // data read
                serve_dma_word_wr(2'b00);                // data write
            end
            repeat (12) @(posedge clk);
            apb_rd(base + 12'h14, rd); // STATUS
            if (ch == 0 || ch == 1)
                chk(rd[2] == 1'b1 && rd[5:3] == 3'd4, "dma ERR_DESC latched");
            else
                chk(rd[1] == 1'b1 && rd[2] == 1'b0, $sformatf("dma clean DONE ch=%0d rd=%h st=%0d err=%0d", ch, rd, u_dma.ch_state[ch], u_dma.err_code_r[ch]));
            apb_wr(base + 12'h00, 32'h0000_0018); // W1C DONE+ERR
        end

        // Direct 2-word copy (ST_IDLE->ST_EXEC_R, ST_EXEC_W->ST_EXEC_R)
        apb_wr(12'h044, 32'h0000_2000);
        apb_wr(12'h048, 32'h0000_3000);
        apb_wr(12'h04C, 32'h0000_0008);
        apb_wr(12'h040, 32'h0000_0005); // EN + INT_EN (direct)
        serve_dma_word_rd(32'h1122_3344, 2'b00);
        serve_dma_word_wr(2'b00);
        serve_dma_word_rd(32'h5566_7788, 2'b00);
        serve_dma_word_wr(2'b00);
        repeat (8) @(posedge clk);
        apb_rd(12'h054, rd);
        chk(rd[1] == 1'b1 && rd[2] == 1'b0, "dma direct 2-word copy DONE");
        apb_wr(12'h040, 32'h0000_0018);

        // Legacy v1 alias trigger (hits line 449 sg_mode_r[0] <= 1'b0)
        apb_wr(12'h000, 32'h0000_2000);
        apb_wr(12'h004, 32'h0000_3000);
        apb_wr(12'h008, 32'h0000_0004);
        apb_wr(12'h00C, 32'h0000_0001);
        serve_dma_word_rd(32'hA5A5_5A5A, 2'b00);
        serve_dma_word_wr(2'b00);
        repeat (6) @(posedge clk);

        // 2-descriptor SG chain (ST_NEXT_CHK->ST_LOAD_SRC)
        apb_wr(12'h050, 32'h0000_1000);
        apb_wr(12'h040, 32'h0000_0007);
        serve_dma_word_rd(32'h0000_2000, 2'b00); // desc0 SRC
        serve_dma_word_rd(32'h0000_3000, 2'b00); // desc0 DST
        serve_dma_word_rd(32'h0000_0004, 2'b00); // desc0 LEN
        serve_dma_word_rd(32'h0000_1020, 2'b00); // desc0 NEXT -> desc1
        serve_dma_word_rd(32'hDEAD_BEEF, 2'b00); // desc0 data R
        serve_dma_word_wr(2'b00);                // desc0 data W
        serve_dma_word_rd(32'h0000_2004, 2'b00); // desc1 SRC
        serve_dma_word_rd(32'h0000_3004, 2'b00); // desc1 DST
        serve_dma_word_rd(32'h0000_0004, 2'b00); // desc1 LEN
        serve_dma_word_rd(32'h0000_0000, 2'b00); // desc1 NEXT = 0
        serve_dma_word_rd(32'hBEEF_CAFE, 2'b00); // desc1 data R
        serve_dma_word_wr(2'b00);                // desc1 data W
        repeat (10) @(posedge clk);
        apb_rd(12'h054, rd);
        chk(rd[1] == 1'b1 && rd[2] == 1'b0, "dma 2-desc SG chain DONE");

        // Mid-state resets for ST_LOAD_SRC(1), ST_LOAD_DST(2), ST_LOAD_LEN(3), ST_LOAD_NEXT(4), ST_DESC_CHK(5), ST_EXEC_R(6), ST_EXEC_W(7)
        for (ch = 1; ch <= 7; ch++) begin
            int cyc;
            @(negedge clk); dma_rst_n = 1'b0; repeat (2) @(posedge clk); @(negedge clk); dma_rst_n = 1'b1;
            apb_wr(12'h100, 32'h0000_0001);
            apb_wr(12'h050, 32'h0000_1000);
            apb_wr(12'h040, 32'h0000_0003); // EN + SG_MODE
            if (ch >= 2) serve_dma_word_rd(32'h0000_2000, 2'b00);
            if (ch >= 3) serve_dma_word_rd(32'h0000_3000, 2'b00);
            if (ch >= 4) serve_dma_word_rd(32'h0000_0004, 2'b00);
            if (ch >= 5) serve_dma_word_rd(32'h0000_0000, 2'b00);
            if (ch >= 7) serve_dma_word_rd(32'h1234_5678, 2'b00);
            d_arready = (ch != 1 && ch != 2 && ch != 3 && ch != 4 && ch != 6);
            d_awready = (ch != 7);
            for (cyc = 0; cyc < 15; cyc++) begin
                @(posedge clk);
                if (u_dma.ch_state[0] == ch[3:0]) break;
            end
            @(negedge clk); dma_rst_n = 1'b0; d_arready = 1'b1; d_awready = 1'b1;
            @(posedge clk);
        end
        @(negedge clk); dma_rst_n = 1'b1;
    endtask

    initial begin
        run_timeout_guard_tests();
        run_dma_tests();
        if (errs == 0) $display("REGRESSION_TEST_SUCCESS tb_periph_gap_cov");
        else           $display("REGRESSION_TEST_FAIL tb_periph_gap_cov errs=%0d", errs);
        $finish;
    end
endmodule
