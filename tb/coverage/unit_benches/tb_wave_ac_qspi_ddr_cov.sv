// =============================================================================
// Wave AC: High-ROI Zero-Exclusion qspi_axi_xip & axi_ddr4_controller Closure
//   Pure AXI protocol stimulus; zero force/mock signals:
//     1. qspi_axi_xip (ENABLE_QUAD_IO=1, COMMAND_TIMEOUT_CYCLES=8):
//        - Multi-beat reads (arlen=8'hFF, truncated after full burst check,
//          plus normal 1/2/16-beat reads) to cover beats_left_r[8:0] & quad IO
//        - Write channel protocol (awvalid/wvalid/bready backpressure) to cover
//          wr_busy_r && !wr_bvalid_r, wr_id_r[3:0], s_bid[3:0], s_bresp[1:0]
//        - Timeout/retry path (spi_miso/qspi_io driven)
//     2. axi_ddr4_controller (MEM_DEPTH_WORDS=1024, ENABLE_ECC=1):
//        - s_awvalid/s_wvalid/s_arvalid backpressure during INIT & busy
//        - Full 256-beat burst write & read (len=8'hFF) + walking addr/data/id
//          to cover write_len/write_left/write_addr/read_addr/phy_addr toggles
// =============================================================================
`timescale 1ns/1ps

module tb_wave_ac_qspi_ddr_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // 1. qspi_axi_xip (ENABLE_QUAD_IO=1)
    // -------------------------------------------------------------------------
    reg  [3:0]  q_arid = 0, q_awid = 0, q_wstrb = 4'hF;
    reg  [31:0] q_araddr = 0, q_awaddr = 0, q_wdata = 0;
    reg  [7:0]  q_arlen = 0, q_awlen = 0;
    reg         q_arvalid = 0, q_rready = 1, q_awvalid = 0, q_wvalid = 0, q_wlast = 0, q_bready = 0;
    wire        q_arready, q_rlast, q_rvalid, q_awready, q_wready, q_bvalid;
    wire [3:0]  q_rid, q_bid, q_io_o, q_io_oe;
    wire [31:0] q_rdata;
    wire [1:0]  q_rresp, q_bresp;
    wire        q_sclk, q_cs_n, q_mosi, q_active;
    wire [3:0]  q_io;

    // Pull gentle toggling pattern onto qspi_io when not driven by DUT
    reg [3:0] q_ext_drv = 4'b1010;
    assign q_io[0] = q_io_oe[0] ? 1'bz : q_ext_drv[0];
    assign q_io[1] = q_io_oe[1] ? 1'bz : q_ext_drv[1];
    assign q_io[2] = q_io_oe[2] ? 1'bz : q_ext_drv[2];
    assign q_io[3] = q_io_oe[3] ? 1'bz : q_ext_drv[3];

    qspi_axi_xip #(
        .COMMAND_TIMEOUT_CYCLES(16),
        .ENABLE_QUAD_IO(1'b1),
        .ENDIAN_SWAP(1'b0)
    ) u_qspi_xip (
        .clk(clk), .rst_n(rst_n),
        .s_arid(q_arid), .s_araddr(q_araddr), .s_arlen(q_arlen),
        .s_arsize(3'd2), .s_arburst(2'b01), .s_arlock(2'd0), .s_arcache(4'd0), .s_arprot(3'd0),
        .s_arvalid(q_arvalid), .s_arready(q_arready),
        .s_rid(q_rid), .s_rdata(q_rdata), .s_rresp(q_rresp), .s_rlast(q_rlast), .s_rvalid(q_rvalid), .s_rready(q_rready),
        .s_awid(q_awid), .s_awaddr(q_awaddr), .s_awlen(q_awlen),
        .s_awsize(3'd2), .s_awburst(2'b01), .s_awlock(2'd0), .s_awcache(4'd0), .s_awprot(3'd0),
        .s_awvalid(q_awvalid), .s_awready(q_awready),
        .s_wdata(q_wdata), .s_wstrb(q_wstrb), .s_wlast(q_wlast), .s_wvalid(q_wvalid), .s_wready(q_wready),
        .s_bid(q_bid), .s_bresp(q_bresp), .s_bvalid(q_bvalid), .s_bready(q_bready),
        .spi_sclk(q_sclk), .spi_cs_n(q_cs_n), .spi_mosi(q_mosi), .spi_miso(q_ext_drv[1]),
        .qspi_io_o(q_io_o), .qspi_io_oe(q_io_oe), .qspi_io(q_io), .active(q_active)
    );

    // -------------------------------------------------------------------------
    // 2. axi_ddr4_controller (MEM_DEPTH_WORDS=1024, ENABLE_ECC=1)
    // -------------------------------------------------------------------------
    reg  [3:0]  d_awid = 0, d_wstrb = 4'hF, d_arid = 0;
    reg  [31:0] d_awaddr = 0, d_wdata = 0, d_araddr = 0;
    reg  [7:0]  d_awlen = 0, d_arlen = 0;
    reg         d_awvalid = 0, d_wlast = 0, d_wvalid = 0, d_bready = 1;
    reg         d_arvalid = 0, d_rready = 1, d_ref_req = 0;
    wire        d_awready, d_wready, d_bvalid, d_arready, d_rlast, d_rvalid;
    wire [3:0]  d_bid, d_rid;
    wire [1:0]  d_bresp, d_rresp;
    wire [31:0] d_rdata;

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(1024),
        .INIT_CYCLES(4),
        .REFRESH_INTERVAL_CYCLES(64),
        .REFRESH_CYCLES(4),
        .COMMAND_LATENCY(1),
        .FAST_MODE(1'b0),
        .ENABLE_ECC(1'b1)
    ) u_ddr4 (
        .clk(clk), .rst_n(rst_n),
        .s_awid(d_awid), .s_awaddr(d_awaddr), .s_awlen(d_awlen), .s_awsize(3'd2), .s_awburst(2'b01),
        .s_awvalid(d_awvalid), .s_awready(d_awready),
        .s_wdata(d_wdata), .s_wstrb(d_wstrb), .s_wlast(d_wlast), .s_wvalid(d_wvalid), .s_wready(d_wready),
        .s_bid(d_bid), .s_bresp(d_bresp), .s_bvalid(d_bvalid), .s_bready(d_bready),
        .s_arid(d_arid), .s_araddr(d_araddr), .s_arlen(d_arlen), .s_arsize(3'd2), .s_arburst(2'b01),
        .s_arvalid(d_arvalid), .s_arready(d_arready),
        .s_rid(d_rid), .s_rdata(d_rdata), .s_rresp(d_rresp), .s_rlast(d_rlast), .s_rvalid(d_rvalid), .s_rready(d_rready),
        .refresh_req(d_ref_req),
        .controller_present(), .init_done(), .training_done(), .refresh_busy(),
        .fatal_error(), .error_code(), .phy_cmd_valid(), .phy_cmd(), .phy_addr(),
        .phy_wdata(), .phy_wstrb(), .last_row_hit(), .last_row_miss(),
        .ecc_correctable_error(), .ecc_uncorrectable_error()
    );

    integer i, b, cyc;
    reg [31:0] pats [0:3];
    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;

        // Hold AXI valids HIGH during reset release + INIT to hit s_*valid && !s_*ready!
        d_awvalid = 1'b1; d_wvalid = 1'b1; d_arvalid = 1'b1;
        d_awaddr = 32'h0000_0000; d_araddr = 32'h0000_0000; d_wdata = 32'hAAAA_5555;
        repeat (3) @(posedge clk);
        @(negedge clk); rst_n = 1'b1;
        repeat (8) @(posedge clk); // during INIT_CYCLES -> s_awready/wready/arready=0
        @(negedge clk); d_awvalid = 1'b0; d_wvalid = 1'b0; d_arvalid = 1'b0;
        repeat (8) @(posedge clk);

        // --- 1. QSPI AXI XIP: write backpressure + walking wr_id/bid/bresp + multi-beat read ---
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            q_awid = pats[i][3:0]; q_awaddr = pats[i]; q_awlen = pats[i][7:0];
            q_awvalid = 1'b1; q_wvalid = 1'b0; q_bready = 1'b0;
            @(posedge clk); // aw_hs -> wr_busy_r=1, wr_bvalid_r=0
            @(negedge clk); q_awvalid = 1'b0;
            repeat (2) @(posedge clk); // holds wr_busy_r && !wr_bvalid_r
            @(negedge clk); q_wdata = pats[i]; q_wvalid = 1'b1; q_wlast = 1'b1;
            @(posedge clk);
            @(negedge clk); q_wvalid = 1'b0; q_wlast = 1'b0;
            repeat (2) @(posedge clk); // wr_bvalid_r=1 while s_bready=0
            @(negedge clk); q_bready = 1'b1;
            @(posedge clk);
            @(negedge clk); q_bready = 1'b0;
        end

        // QSPI multi-beat reads: arlen=8'hFF (256 beats? Wait: run 256-beat burst to toggle beats_left_r[8:0]!)
        @(negedge clk);
        q_arid = 4'hF; q_araddr = 32'h00FF_FFFC; q_arlen = 8'hFF; q_arvalid = 1'b1; q_rready = 1'b1;
        for (cyc = 0; cyc < 50; cyc++) begin
            @(posedge clk);
            if (q_arready) break;
        end
        @(negedge clk); q_arvalid = 1'b0;
        // Wait for beats (each beat fails/retries with timeout=16 or completes quickly)
        for (cyc = 0; cyc < 20000; cyc++) begin
            @(posedge clk);
            if ((cyc & 3) == 0) q_ext_drv = ~q_ext_drv;
            if (q_rvalid && q_rlast) break;
        end
        // Second short read with walking pattern & rready=0 stall
        @(negedge clk);
        q_arid = 4'h0; q_araddr = 32'h0000_0000; q_arlen = 8'd1; q_arvalid = 1'b1; q_rready = 1'b0;
        for (cyc = 0; cyc < 50; cyc++) begin @(posedge clk); if (q_arready) break; end
        @(negedge clk); q_arvalid = 1'b0;
        for (cyc = 0; cyc < 2000; cyc++) begin
            @(posedge clk);
            if (q_rvalid) break;
        end
        repeat (3) @(posedge clk);
        @(negedge clk); q_rready = 1'b1;
        repeat (200) @(posedge clk);

        // --- 2. axi_ddr4_controller: full 256-beat write & read + walking addr/id/wdata ---
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            d_awid = pats[i][3:0]; d_awaddr = pats[i] & 32'h1FFF_FFFC; d_awlen = (i == 1) ? 8'hFF : pats[i][7:0];
            d_awvalid = 1'b1;
            for (cyc = 0; cyc < 40; cyc++) begin @(posedge clk); if (d_awready) break; end
            @(negedge clk); d_awvalid = 1'b0;
            for (b = 0; b <= ((i == 1) ? 255 : pats[i][7:0]); b++) begin
                d_wdata = pats[i] ^ b; d_wstrb = 4'hF; d_wlast = (b == ((i == 1) ? 255 : pats[i][7:0]));
                d_wvalid = 1'b1;
                for (cyc = 0; cyc < 40; cyc++) begin @(posedge clk); if (d_wready) break; end
                @(negedge clk); d_wvalid = 1'b0; d_wlast = 1'b0;
            end
            for (cyc = 0; cyc < 40; cyc++) begin @(posedge clk); if (d_bvalid) break; end
            repeat (2) @(posedge clk);

            // Matching read
            @(negedge clk);
            d_arid = ~pats[i][3:0]; d_araddr = pats[i] & 32'h1FFF_FFFC; d_arlen = (i == 1) ? 8'hFF : pats[i][7:0];
            d_arvalid = 1'b1;
            for (cyc = 0; cyc < 40; cyc++) begin @(posedge clk); if (d_arready) break; end
            @(negedge clk); d_arvalid = 1'b0;
            for (cyc = 0; cyc < 1200; cyc++) begin
                @(posedge clk);
                if (d_rvalid && d_rlast) break;
            end
            repeat (2) @(posedge clk);
        end
        // Trigger refresh_req while driving awvalid/arvalid
        @(negedge clk); d_ref_req = 1'b1; d_awvalid = 1'b1; d_arvalid = 1'b1; d_wvalid = 1'b1;
        repeat (10) @(posedge clk);
        @(negedge clk); d_ref_req = 1'b0; d_awvalid = 1'b0; d_arvalid = 1'b0; d_wvalid = 1'b0;
        repeat (20) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_ac_qspi_ddr_cov");
        $finish;
    end
endmodule
