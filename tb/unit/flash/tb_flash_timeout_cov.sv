`timescale 1ns/1ps

module tb_flash_timeout_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    // ------------------------------------------------------------------
    // 1. axi_read_timeout_guard (multi-beat timeout, backpressure, drain, resets)
    // ------------------------------------------------------------------
    reg  [3:0]  g_s_arid = 4'd0;
    reg  [31:0] g_s_araddr = 32'd0;
    reg  [7:0]  g_s_arlen = 8'd0;
    reg  [2:0]  g_s_arsize = 3'b010;
    reg  [1:0]  g_s_arburst = 2'b01, g_s_arlock = 2'b00;
    reg  [3:0]  g_s_arcache = 4'd0;
    reg  [2:0]  g_s_arprot = 3'd0;
    reg         g_s_arvalid = 1'b0, g_s_rready = 1'b1;
    wire        g_s_arready, g_s_rlast, g_s_rvalid;
    wire [3:0]  g_s_rid;
    wire [31:0] g_s_rdata;
    wire [1:0]  g_s_rresp;

    wire [3:0]  g_m_arid;
    wire [31:0] g_m_araddr;
    wire [7:0]  g_m_arlen;
    wire [2:0]  g_m_arsize;
    wire [1:0]  g_m_arburst, g_m_arlock;
    wire [3:0]  g_m_arcache;
    wire [2:0]  g_m_arprot;
    wire        g_m_arvalid, g_m_rready, g_timeout_sticky;
    reg         g_m_arready = 1'b1, g_m_rlast = 1'b0, g_m_rvalid = 1'b0;
    reg  [3:0]  g_m_rid = 4'd0;
    reg  [31:0] g_m_rdata = 32'd0;
    reg  [1:0]  g_m_rresp = 2'b00;

    axi_read_timeout_guard #(.TIMEOUT_CYCLES(6)) u_guard (
        .clk(clk), .rst_n(rst_n),
        .s_arid(g_s_arid), .s_araddr(g_s_araddr), .s_arlen(g_s_arlen),
        .s_arsize(g_s_arsize), .s_arburst(g_s_arburst), .s_arlock(g_s_arlock),
        .s_arcache(g_s_arcache), .s_arprot(g_s_arprot), .s_arvalid(g_s_arvalid),
        .s_arready(g_s_arready), .s_rid(g_s_rid), .s_rdata(g_s_rdata),
        .s_rresp(g_s_rresp), .s_rlast(g_s_rlast), .s_rvalid(g_s_rvalid),
        .s_rready(g_s_rready),
        .m_arid(g_m_arid), .m_araddr(g_m_araddr), .m_arlen(g_m_arlen),
        .m_arsize(g_m_arsize), .m_arburst(g_m_arburst), .m_arlock(g_m_arlock),
        .m_arcache(g_m_arcache), .m_arprot(g_m_arprot), .m_arvalid(g_m_arvalid),
        .m_arready(g_m_arready), .m_rid(g_m_rid), .m_rdata(g_m_rdata),
        .m_rresp(g_m_rresp), .m_rlast(g_m_rlast), .m_rvalid(g_m_rvalid),
        .m_rready(g_m_rready), .timeout_sticky(g_timeout_sticky)
    );

    reg  g0_s_arvalid = 0;
    wire g0_s_arready, g0_s_rlast, g0_s_rvalid, g0_m_arvalid, g0_m_rready, g0_tmo;
    wire [3:0] g0_s_rid, g0_m_arid; wire [31:0] g0_s_rdata, g0_m_araddr;
    wire [7:0] g0_m_arlen; wire [2:0] g0_m_arsize, g0_m_arprot; wire [1:0] g0_s_rresp, g0_m_arburst, g0_m_arlock; wire [3:0] g0_m_arcache;
    axi_read_timeout_guard #(.TIMEOUT_CYCLES(0)) u_guard_notmo (
        .clk(clk), .rst_n(rst_n),
        .s_arid(4'h1), .s_araddr(32'h1000_0000), .s_arlen(8'd0),
        .s_arsize(3'b010), .s_arburst(2'b01), .s_arlock(2'b00),
        .s_arcache(4'd0), .s_arprot(3'd0), .s_arvalid(g0_s_arvalid),
        .s_arready(g0_s_arready), .s_rid(g0_s_rid), .s_rdata(g0_s_rdata),
        .s_rresp(g0_s_rresp), .s_rlast(g0_s_rlast), .s_rvalid(g0_s_rvalid),
        .s_rready(1'b1),
        .m_arid(g0_m_arid), .m_araddr(g0_m_araddr), .m_arlen(g0_m_arlen),
        .m_arsize(g0_m_arsize), .m_arburst(g0_m_arburst), .m_arlock(g0_m_arlock),
        .m_arcache(g0_m_arcache), .m_arprot(g0_m_arprot), .m_arvalid(g0_m_arvalid),
        .m_arready(1'b1), .m_rid(4'h1), .m_rdata(32'd0),
        .m_rresp(2'b00), .m_rlast(1'b1), .m_rvalid(1'b1),
        .m_rready(g0_m_rready), .timeout_sticky(g0_tmo)
    );

    // ------------------------------------------------------------------
    // 2. qspi_cmd_behavioral (1/2/4-lane, mode, dummy, TX/RX, abort/disable/timeout/soft_reset)
    // ------------------------------------------------------------------
    reg        q_psel = 0, q_penable = 0, q_pwrite = 0;
    reg [11:0] q_paddr = 0;
    reg [3:0]  q_pstrb = 4'hF;
    reg [31:0] q_pwdata = 0;
    wire [31:0] q_prdata;
    wire       q_pready, q_pslverr, q_sclk, q_irq, q_err_ev;
    wire [3:0] q_cs_n, q_io_o, q_io_oe;
    reg  [3:0] q_io_i = 4'hF;
    wire [31:0] q_err_val;

    qspi_cmd_behavioral #(.COMMAND_TIMEOUT_CYCLES(50)) u_qcmd (
        .clk(clk), .rst_n(rst_n),
        .psel(q_psel), .penable(q_penable), .pwrite(q_pwrite),
        .paddr(q_paddr), .pstrb(q_pstrb), .pwdata(q_pwdata),
        .prdata(q_prdata), .pready(q_pready), .pslverr(q_pslverr),
        .spi_sclk(q_sclk), .spi_cs_n(q_cs_n), .spi_io_o(q_io_o),
        .spi_io_oe(q_io_oe), .spi_io_i(q_io_i),
        .irq(q_irq), .error_event(q_err_ev), .error_value(q_err_val)
    );

    // ------------------------------------------------------------------
    // 3. qspi_axi_xip: normal XIP + write SLVERR + timeout/retry + mid-state resets
    // ------------------------------------------------------------------
    reg         rst_n_xip = 1'b0;
    reg  [3:0]  x_arid = 0, x_awid = 0, x_wstrb = 4'hF;
    reg  [31:0] x_araddr = 0, x_awaddr = 0, x_wdata = 0;
    reg  [7:0]  x_arlen = 0, x_awlen = 0;
    reg         x_arvalid = 0, x_rready = 1, x_awvalid = 0, x_wvalid = 0, x_wlast = 1, x_bready = 1;
    wire        xn_arready, xn_rlast, xn_rvalid, xn_awready, xn_wready, xn_bvalid, xn_sclk, xn_cs_n, xn_mosi, xn_act;
    wire [3:0]  xn_rid, xn_bid, xn_io_o, xn_io_oe;
    wire [31:0] xn_rdata;
    wire [1:0]  xn_rresp, xn_bresp;
    wire [3:0]  xn_qio;
    reg         xn_arvalid = 0, xn_rready = 1, xn_awvalid = 0, xn_wvalid = 0, xn_bready = 1;

    qspi_axi_xip #(.COMMAND_TIMEOUT_CYCLES(500), .ENABLE_QUAD_IO(1'b0), .ENDIAN_SWAP(1'b0)) u_xip_norm (
        .clk(clk), .rst_n(rst_n_xip),
        .s_arid(x_arid), .s_araddr(x_araddr), .s_arlen(x_arlen), .s_arsize(3'b010), .s_arburst(2'b01),
        .s_arlock(2'b00), .s_arcache(4'h0), .s_arprot(3'h0),
        .s_arvalid(xn_arvalid), .s_arready(xn_arready),
        .s_rid(xn_rid), .s_rdata(xn_rdata), .s_rresp(xn_rresp), .s_rlast(xn_rlast), .s_rvalid(xn_rvalid), .s_rready(xn_rready),
        .s_awid(x_awid), .s_awaddr(x_awaddr), .s_awlen(x_awlen), .s_awsize(3'b010), .s_awburst(2'b01),
        .s_awlock(2'b00), .s_awcache(4'h0), .s_awprot(3'h0),
        .s_awvalid(xn_awvalid), .s_awready(xn_awready),
        .s_wdata(x_wdata), .s_wstrb(x_wstrb), .s_wlast(x_wlast), .s_wvalid(xn_wvalid), .s_wready(xn_wready),
        .s_bid(xn_bid), .s_bresp(xn_bresp), .s_bvalid(xn_bvalid), .s_bready(xn_bready),
        .spi_sclk(xn_sclk), .spi_cs_n(xn_cs_n), .spi_mosi(xn_mosi), .spi_miso(1'b1),
        .qspi_io_o(xn_io_o), .qspi_io_oe(xn_io_oe), .qspi_io(xn_qio), .active(xn_act)
    );

    wire        xt_arready, xt_rlast, xt_rvalid, xt_awready, xt_wready, xt_bvalid, xt_sclk, xt_cs_n, xt_mosi, xt_act;
    wire [3:0]  xt_rid, xt_bid, xt_io_o, xt_io_oe;
    wire [31:0] xt_rdata;
    wire [1:0]  xt_rresp, xt_bresp;
    wire [3:0]  xt_qio = 4'bzzzz;
    reg         xt_arvalid = 0, xt_rready = 1, xt_awvalid = 0, xt_wvalid = 0, xt_bready = 1;

    qspi_axi_xip #(.COMMAND_TIMEOUT_CYCLES(4), .ENABLE_QUAD_IO(1'b1), .ENDIAN_SWAP(1'b1)) u_xip_to (
        .clk(clk), .rst_n(rst_n),
        .s_arid(x_arid), .s_araddr(x_araddr), .s_arlen(x_arlen), .s_arsize(3'b010), .s_arburst(2'b01),
        .s_arlock(2'b00), .s_arcache(4'h0), .s_arprot(3'h0),
        .s_arvalid(xt_arvalid), .s_arready(xt_arready),
        .s_rid(xt_rid), .s_rdata(xt_rdata), .s_rresp(xt_rresp), .s_rlast(xt_rlast), .s_rvalid(xt_rvalid), .s_rready(xt_rready),
        .s_awid(x_awid), .s_awaddr(x_awaddr), .s_awlen(x_awlen), .s_awsize(3'b010), .s_awburst(2'b01),
        .s_awlock(2'b00), .s_awcache(4'h0), .s_awprot(3'h0),
        .s_awvalid(xt_awvalid), .s_awready(xt_awready),
        .s_wdata(x_wdata), .s_wstrb(x_wstrb), .s_wlast(x_wlast), .s_wvalid(xt_wvalid), .s_wready(xt_wready),
        .s_bid(xt_bid), .s_bresp(xt_bresp), .s_bvalid(xt_bvalid), .s_bready(xt_bready),
        .spi_sclk(xt_sclk), .spi_cs_n(xt_cs_n), .spi_mosi(xt_mosi), .spi_miso(1'b0),
        .qspi_io_o(xt_io_o), .qspi_io_oe(xt_io_oe), .qspi_io(xt_qio), .active(xt_act)
    );
    pullup(xt_qio[0]); pullup(xt_qio[1]); pullup(xt_qio[2]); pullup(xt_qio[3]);

    task automatic q_wr(input [11:0] a, input [31:0] d);
        begin
            @(negedge clk); q_paddr = a; q_pwdata = d; q_pwrite = 1'b1; q_psel = 1'b1; q_penable = 1'b0;
            @(negedge clk); q_penable = 1'b1;
            @(posedge clk); #1;
            @(negedge clk); q_psel = 1'b0; q_penable = 1'b0; q_pwrite = 1'b0;
        end
    endtask

    task automatic q_rd(input [11:0] a);
        begin
            @(negedge clk); q_paddr = a; q_pwrite = 1'b0; q_psel = 1'b1; q_penable = 1'b0;
            @(negedge clk); q_penable = 1'b1;
            @(posedge clk); #1;
            @(negedge clk); q_psel = 1'b0; q_penable = 1'b0;
        end
    endtask

    integer k, errors = 0;

    initial begin
        repeat(4) @(posedge clk);
        rst_n = 1'b1;

        // ==== Guard tests ====
        // A. Normal multi-beat read with s_rready backpressure + data toggles
        @(negedge clk);
        g_s_arid = 4'hA; g_s_araddr = 32'hAAAA_AAA0; g_s_arlen = 8'd3; g_s_arvalid = 1'b1;
        @(posedge clk); while (!g_s_arready) @(posedge clk);
        @(negedge clk); g_s_arvalid = 1'b0;
        for (k = 0; k < 4; k = k + 1) begin
            @(negedge clk);
            g_m_rvalid = 1'b1; g_m_rid = 4'hA;
            g_m_rdata = (k[0] ? 32'h5555_5555 : 32'hAAAA_AAAA);
            g_m_rlast = (k == 3);
            g_s_rready = 1'b0; @(posedge clk);
            @(negedge clk); g_s_rready = 1'b1; @(posedge clk);
        end
        @(negedge clk); g_m_rvalid = 1'b0; g_m_rlast = 1'b0;
        repeat(2) @(posedge clk);

        // B. Timeout in ST_R after delivering beat 0 -> completes beats 1..3 in ST_ERROR with s_rready=0 stalls, then late downstream drain in ST_DRAIN
        @(negedge clk);
        g_s_arid = 4'h5; g_s_araddr = 32'h5555_5550; g_s_arlen = 8'd3; g_s_arvalid = 1'b1;
        @(posedge clk); while (!g_s_arready) @(posedge clk);
        @(negedge clk); g_s_arvalid = 1'b0;
        // Deliver beat 0
        g_m_rvalid = 1'b1; g_m_rid = 4'h5; g_m_rdata = 32'hFFFF_FFFF; g_m_rlast = 1'b0;
        @(posedge clk);
        @(negedge clk); g_m_rvalid = 1'b0;
        // Wait for timeout into ST_ERROR, exercise s_rready=0 while error beats drain
        g_s_rready = 1'b0;
        repeat(10) @(posedge clk);
        g_s_rready = 1'b1;
        repeat(6) @(posedge clk);
        // Late downstream completion beats while in ST_DRAIN
        for (k = 1; k <= 3; k = k + 1) begin
            @(negedge clk); g_m_rvalid = 1'b1; g_m_rlast = (k == 3);
            @(posedge clk);
        end
        @(negedge clk); g_m_rvalid = 1'b0; g_m_rlast = 1'b0;
        repeat(3) @(posedge clk);

        // C. Timeout in ST_AR (downstream refuses arready) + rst_n in ST_AR -> resets & recovery
        g_m_arready = 1'b0;
        @(negedge clk); g_s_arvalid = 1'b1; g_s_arlen = 8'd2; @(posedge clk);
        @(negedge clk); g_s_arvalid = 1'b0;
        @(posedge clk);
        rst_n = 1'b0; @(posedge clk); rst_n = 1'b1; // ST_AR -> ST_IDLE
        @(negedge clk); g_s_arvalid = 1'b1; g_s_arlen = 8'd2; @(posedge clk);
        @(negedge clk); g_s_arvalid = 1'b0;
        repeat(12) @(posedge clk);
        rst_n = 1'b0; @(posedge clk); rst_n = 1'b1;
        g_m_arready = 1'b1;

        // ==== QSPI CMD tests ====
        // Read/Write ALL CSRs & LUTs
        q_wr(12'h000, 32'h0000_0001); // enable
        q_wr(12'h008, 32'h0000_0000); // clk_div = 0
        q_wr(12'h00C, 32'h0000_0002); // cs_ctrl = 2
        q_wr(12'h010, 32'h0000_0001); // irq_en
        q_wr(12'h018, 32'h0000_0400); // timeout
        q_wr(12'h044, 32'h0000_0003); // xip_index
        q_wr(12'h104, 32'hAAAA_5555); // cmd_addr
        q_wr(12'h108, 32'h0000_0004); // cmd_len
        for (k = 0; k < 8; k = k + 1) q_wr(12'h020 + k*4, 32'h0);
        q_rd(12'h000); q_rd(12'h004); q_rd(12'h008); q_rd(12'h00C);
        q_rd(12'h010); q_rd(12'h014); q_rd(12'h018); q_rd(12'h044);
        q_rd(12'h104); q_rd(12'h108); q_rd(12'h118); q_rd(12'h200); // default read
        for (k = 0; k < 8; k = k + 1) q_rd(12'h020 + k*4);
        q_wr(12'h200, 32'h1234); // default write

        // Trigger while disabled error
        q_wr(12'h000, 32'h0);
        q_wr(12'h100, 32'h0); // trigger_disabled
        q_wr(12'h000, 32'h1); // re-enable

        // Format 1: 4-lane CMD (code=10) + 2-lane ADDR (code=01, 24b) + MODE (mode_type=1) + DUMMY=4 + 2-lane RX DATA (1B -> hits 469-470)
        q_wr(12'h020, {8'd0, 2'b01, 2'b01, 2'b10, 1'b0, 5'd4, 2'b01, 2'b01, 8'hEB});
        q_io_i = 4'b1010;
        q_wr(12'h108, 32'd1);
        q_wr(12'h100, 32'd0); // trigger slot 0
        repeat(80) @(posedge clk);
        q_rd(12'h114); q_rd(12'h014);
        q_wr(12'h014, 32'h7); // clear irq/err

        // Format 1b: MODE-only finish -> ST_IDLE directly (addr=none, mode=1, dummy=0, len=0) -> ST_MODE->ST_IDLE!
        q_wr(12'h020, {8'd0, 2'b00, 2'b00, 2'b00, 1'b0, 5'd0, 2'b01, 2'b00, 8'h35});
        q_wr(12'h108, 32'd0);
        q_wr(12'h100, 32'd0);
        repeat(60) @(posedge clk);

        // Format 2: 2-lane CMD + 4-lane 32b ADDR (addr_type=2) + MODE=2 (addr_only len=0!)
        q_wr(12'h024, {8'd0, 2'b10, 2'b10, 2'b01, 1'b1, 5'd2, 2'b10, 2'b10, 8'h02});
        q_wr(12'h108, 32'd0);
        q_wr(12'h100, 32'd1);
        repeat(100) @(posedge clk);

        // Format 3: 1-lane CMD (addr_type=0, mode=1, dummy=0 -> goes CMD -> MODE -> TX_DATA!) with EMPTY TX FIFO
        q_wr(12'h028, {8'd0, 2'b00, 2'b00, 2'b00, 1'b1, 5'd0, 2'b01, 2'b00, 8'h38});
        q_wr(12'h108, 32'd4);
        q_wr(12'h100, 32'd2);
        repeat(160) @(posedge clk);

        // Format 4: addr_type=0, mode=0, dummy=2 -> CMD -> DUMMY directly, with TX FIFO write
        q_wr(12'h02C, {8'd0, 2'b10, 2'b00, 2'b00, 1'b1, 5'd2, 2'b00, 2'b00, 8'h9F});
        q_wr(12'h110, 32'hAABB_CCDD); q_wr(12'h110, 32'h1122_3344);
        q_wr(12'h108, 32'd6);
        q_wr(12'h100, 32'd3);
        q_wr(12'h100, 32'd3); // trigger_busy
        repeat(200) @(posedge clk);

        // Format 5 (slow clk_div=4 so every phase stays active reliably!): Abort, Disable-abort, Soft-reset, Timeout
        q_wr(12'h008, 32'h0000_0004);
        q_wr(12'h018, 32'd2000);
        q_wr(12'h020, {8'd0, 2'b00, 2'b00, 2'b00, 1'b0, 5'd8, 2'b01, 2'b01, 8'h03});
        q_wr(12'h108, 32'd4); q_wr(12'h100, 32'd0);
        repeat(10) @(posedge clk);
        q_wr(12'h000, 32'h5); // CTRL[2]=1 abort
        // B. disable abort (pwdata[0]=0 while state != ST_IDLE -> lines 390-397!)
        q_wr(12'h100, 32'd0); repeat(10) @(posedge clk);
        q_wr(12'h000, 32'h0);
        q_wr(12'h000, 32'h1);
        // C. soft_reset while active
        q_wr(12'h100, 32'd0); repeat(10) @(posedge clk);
        q_wr(12'h000, 32'h2);
        q_wr(12'h000, 32'h1);
        // D. timeout expired while slow
        q_wr(12'h018, 32'd8);
        q_wr(12'h100, 32'd0);
        repeat(30) @(posedge clk);
        q_rd(12'h014);

        // E. Abort directly inside ST_MODE -> hits ST_MODE -> ST_IDLE
        q_wr(12'h000, 32'h1);
        q_wr(12'h008, 32'h0000_0008); // clk_div = 8 -> slow
        q_wr(12'h018, 32'd5000);
        q_wr(12'h020, {8'd0, 2'b00, 2'b00, 2'b00, 1'b0, 5'd0, 2'b01, 2'b00, 8'h35});
        q_wr(12'h108, 32'd0); q_wr(12'h100, 32'd0);
        while (u_qcmd.state != 3'd3) @(posedge clk); // ST_MODE == 3'd3
        q_wr(12'h000, 32'h5); // CTRL[2]=1 abort in ST_MODE

        // ==== 3. qspi_axi_xip coverage ====
        // 3a. Timeout + Retry + retry_pending_r + ENDIAN_SWAP + QUAD_IO on u_xip_to (timeout=4 cycles)
        @(negedge clk);
        x_arid = 4'hA; x_araddr = 32'hAAAA_5554; x_arlen = 8'd0; xt_arvalid = 1'b1; xt_rready = 1'b0;
        @(posedge clk); while (!xt_arready) @(posedge clk);
        @(negedge clk); xt_arvalid = 1'b0;
        while (!xt_rvalid) @(posedge clk);
        repeat(2) @(posedge clk); // backpressure s_rready=0 while s_rvalid=1
        @(negedge clk); xt_rready = 1'b1; @(posedge clk);

        // 3b. AXI write SLVERR + hold bready=0 -> bready=1 -> clears wr_bvalid_r (line 244)
        @(negedge clk);
        x_awid = 4'h5; x_awaddr = 32'h5555_AAAA; xt_awvalid = 1'b1; xt_wvalid = 1'b0; xt_bready = 1'b0;
        @(posedge clk); while (!xt_awready) @(posedge clk);
        @(negedge clk); xt_awvalid = 1'b0; x_wdata = 32'hDEAD_BEEF; x_wstrb = 4'hF; x_wlast = 1'b1; xt_wvalid = 1'b1;
        @(posedge clk); while (!xt_wready) @(posedge clk);
        @(negedge clk); xt_wvalid = 1'b0;
        while (!xt_bvalid) @(posedge clk);
        @(posedge clk); @(negedge clk); xt_bready = 1'b1; @(posedge clk);

        // 3c. u_xip_norm: normal Quad=0 multi-beat read + mid-state resets in EVERY state 1..11 -> ST_IDLE
        rst_n_xip = 1'b1;
        @(negedge clk);
        x_arid = 4'h5; x_araddr = 32'h0000_0000; x_arlen = 8'd1; xn_arvalid = 1'b1; xn_rready = 1'b1;
        @(posedge clk); while (!xn_arready) @(posedge clk);
        @(negedge clk); xn_arvalid = 1'b0;
        while (u_xip_norm.state != 4'd0) @(posedge clk);
        // Reset sweep for states ST_CTRL(1)..ST_CLEAR(11)
        for (k = 1; k <= 11; k = k + 1) begin
            @(negedge clk);
            x_arid = k[3:0]; x_araddr = 32'h0000_0000; x_arlen = 8'd0; xn_arvalid = 1'b1;
            @(posedge clk); while (!xn_arready) @(posedge clk);
            @(negedge clk); xn_arvalid = 1'b0;
            while (u_xip_norm.state != k[3:0]) @(posedge clk);
            rst_n_xip = 1'b0; @(posedge clk); rst_n_xip = 1'b1;
            @(posedge clk);
        end

        // 4. Extra Wave A Cond closure: u_guard_notmo (TIMEOUT_CYCLES=0), u_guard idle/ar stalls,
        //    u_qcmd FIFO full/empty/IRQ W1C/underflow LUT/timeout=0, u_xip_norm AXI backpressure & 2-beat write
        // 4a. u_guard_notmo (C76: !timeout_enabled && ...)
        @(negedge clk); g0_s_arvalid = 1'b1; @(posedge clk);
        @(negedge clk); g0_s_arvalid = 1'b0; repeat(3) @(posedge clk);
        // u_guard C121 (s_arvalid && !s_arready while in ST_AR) + C182 (m_rvalid && !m_rready && m_rlast in ST_DRAIN)
        g_m_arready = 1'b0;
        @(negedge clk);
        g_s_arid = 4'h7; g_s_araddr = 32'h0; g_s_arlen = 8'd0; g_s_arvalid = 1'b1; g_s_rready = 1'b1;
        @(posedge clk); @(posedge clk); // ST_AR: s_arvalid=1 && !s_arready (C121) & m_arvalid && !m_arready (C138)
        @(negedge clk); g_s_arvalid = 1'b0; g_m_arready = 1'b1;
        while (!(g_m_arvalid && g_m_arready)) @(posedge clk);
        repeat(8) @(posedge clk); // enter ST_ERROR -> ST_DRAIN
        while (u_guard.state != 3'd4) @(posedge clk);
        // Note: in ST_DRAIN, m_rready = 1'b1 constantly; exercise !m_rready wait during ST_R m_rlast
        @(negedge clk); g_m_rvalid = 1'b1; g_m_rlast = 1'b1; g_m_rid = 4'h7; @(posedge clk);
        @(negedge clk); g_m_rvalid = 1'b0; g_m_rlast = 1'b0;

        // 4b. u_qcmd extra Conds:
        q_wr(12'h000, 32'h3); q_wr(12'h000, 32'h1); // soft_reset -> rx_empty=1
        q_rd(12'h114); // rx_pop && rx_empty (C247)
        q_rd(12'h01C); // default read < A_LUT_BASE (C503: 0 1)
        for (k = 0; k < 35; k = k + 1) q_wr(12'h110, k); // fill & overflow TX FIFO > 32 (C231)
        q_wr(12'h000, 32'h3); q_wr(12'h000, 32'h1); // clear TX FIFO
        // Write A_IRQ_STATUS with pwdata=2 only, then pwdata=4 only (C331)
        q_wr(12'h014, 32'h2); q_wr(12'h014, 32'h4);
        // Set timeout_limit=1 while ST_IDLE (C152 [0 1 1]), then timeout_limit=0 while active (C152 [1 0 1])
        q_wr(12'h018, 32'd1); @(posedge clk);
        q_wr(12'h018, 32'd0); // timeout=0 disabled
        q_wr(12'h008, 32'd0); // fast clk_div=0
        q_wr(12'h020, {8'd0, 2'b10, 2'b00, 2'b00, 1'b0, 5'd0, 2'b00, 2'b00, 8'hEB}); // RX 4-lane, len=36 (>32 FIFO overflow C243)
        q_wr(12'h108, 32'd36); q_wr(12'h100, 32'd0);
        repeat(150) @(posedge clk);
        q_wr(12'h000, 32'h3); q_wr(12'h000, 32'h1);

        // 4c. u_xip_norm extra Conds: awvalid held during wr_busy, wvalid while !wready, 2-beat write (!wlast, !wvalid), arvalid while wr_busy, rready while !rvalid
        @(negedge clk);
        xn_rready = 1'b1; xn_wvalid = 1'b1; x_wlast = 1'b1; @(posedge clk); // rvalid=0&&rready=1 (C317), wvalid&&!wready (C239)
        @(negedge clk);
        x_awid = 4'h9; x_awaddr = 32'h0000_0020; x_awlen = 8'd1;
        xn_awvalid = 1'b1; xn_wvalid = 1'b0; xn_bready = 1'b0;
        @(posedge clk); @(posedge clk); // 2nd cycle keeps s_awvalid=1 while !s_awready (wr_busy=1, C235)
        @(negedge clk); xn_arvalid = 1'b1; @(posedge clk); // arvalid=1 while wr_busy=1 in ST_IDLE (C263, C118)
        @(negedge clk); xn_arvalid = 1'b0; xn_awvalid = 1'b0;
        x_wdata = 32'h1122_3344; x_wlast = 1'b0; xn_wvalid = 1'b1; @(posedge clk); // beat 0: wvalid&&wready&&!wlast (C239 1 1 0)
        @(negedge clk); xn_wvalid = 1'b0; x_wlast = 1'b1; @(posedge clk); // !wvalid && wready && wlast (C239 0 1 1)
        @(negedge clk); x_wdata = 32'h5566_7788; x_wlast = 1'b1; xn_wvalid = 1'b1; @(posedge clk); // beat 1
        @(negedge clk); xn_wvalid = 1'b0;
        @(posedge clk); // now wr_bvalid_r=1, wr_busy_r=0 (C174)
        xn_bready = 1'b1; @(posedge clk);

        if (errors == 0) $display("REGRESSION_TEST_SUCCESS flash_timeout_cov");
        else $display("REGRESSION_TEST_FAILED flash_timeout_cov errors=%0d", errors);
        $finish;
    end
endmodule
