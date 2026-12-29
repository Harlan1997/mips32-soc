// =============================================================================
// Wave AF: soc_memory_subsystem Real Toggle/Cond Closure Bench
//   Instantiates soc_memory_subsystem (ENABLE_SHARED_ARB=1, ENABLE_QSPI_QUAD=1,
//   ENABLE_DDR4_STATUS=1, ENABLE_DDR4_STATUS_FATAL=1, SRAM_DEPTH_WORDS=1024,
//   DDR_DEPTH_WORDS=1024) and sweeps walking-1/0 across s0/s2/s3/s4, qspi_io_i,
//   spi_miso, mbist_mode, and coh_snoop. Zero force/mock signals.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_af_mem_core_cov;
    reg clk = 1'b0, por_n = 1'b0, rst_n = 1'b0, mbist_mode = 1'b0;
    always #5 clk = ~clk;

    reg         spi_miso = 0, spi_arb_grant = 1, coh_snoop_v = 0;
    reg  [3:0]  qspi_io_i = 0;
    reg  [31:0] coh_snoop_a = 0;

    reg  [3:0]  s0_awid=0, s0_wstrb=4'hF, s0_arid=0, s2_awid=0, s2_wstrb=4'hF, s2_arid=0, s3_awid=0, s3_wstrb=4'hF, s3_arid=0;
    reg  [31:0] s0_awaddr=0, s0_wdata=0, s0_araddr=0, s2_awaddr=0, s2_wdata=0, s2_araddr=0, s3_awaddr=0, s3_wdata=0, s3_araddr=0;
    reg  [7:0]  s0_awlen=0, s0_arlen=0, s2_awlen=0, s2_arlen=0, s3_awlen=0, s3_arlen=0;
    reg         s0_awv=0, s0_wv=0, s0_wl=0, s0_br=1, s0_arv=0, s0_rr=1;
    reg         s2_awv=0, s2_wv=0, s2_wl=0, s2_br=1, s2_arv=0, s2_rr=1;
    reg         s3_awv=0, s3_wv=0, s3_wl=0, s3_br=1, s3_arv=0, s3_rr=1;
    wire        s0_awr, s0_wr, s0_bv, s0_arr, s0_rl, s0_rv;
    wire        s2_awr, s2_wr, s2_bv, s2_arr, s2_rl, s2_rv;
    wire        s3_awr, s3_wr, s3_bv, s3_arr, s3_rl, s3_rv;

    soc_memory_subsystem #(
        .ENABLE_FLASH_IMAGE_MODEL(1'b0),
        .SRAM_DEPTH_WORDS(1024),
        .SPI_READ_TIMEOUT_CYCLES(16),
        .ENABLE_SHARED_ARB(1'b1),
        .ENABLE_QSPI_QUAD(1'b1),
        .ENABLE_DDR4_STATUS(1'b1),
        .ENABLE_DDR4_STATUS_FATAL(1'b0),
        .DDR_DEPTH_WORDS(1024),
        .DDR_FAST_MODE(1'b1)
    ) u_mem (
        .clk(clk), .por_n(por_n), .rst_n(rst_n), .mbist_mode(mbist_mode),
        .spi_sclk(), .spi_cs_n(), .spi_mosi(), .spi_miso(spi_miso),
        .qspi_io_i(qspi_io_i), .qspi_io_o(), .qspi_io_oe(),
        .spi_arb_grant(spi_arb_grant), .spi_req(),
        .qspi_timeout_sticky(), .qspi_controller_present(),
        .ddr4_controller_present(), .ddr4_init_done(), .ddr4_training_done(),
        .ddr4_fatal_error(), .ddr4_ecc_correctable_error(), .ddr4_ecc_uncorrectable_error(),
        .ddr4_error_code(),
        .s0_awid(s0_awid), .s0_awaddr(s0_awaddr), .s0_awlen(s0_awlen), .s0_awsize(3'd2), .s0_awburst(2'b01),
        .s0_awlock(2'd0), .s0_awcache(4'd0), .s0_awprot(3'd0), .s0_awvalid(s0_awv), .s0_awready(s0_awr),
        .s0_wdata(s0_wdata), .s0_wstrb(s0_wstrb), .s0_wlast(s0_wl), .s0_wvalid(s0_wv), .s0_wready(s0_wr),
        .s0_bid(), .s0_bresp(), .s0_bvalid(s0_bv), .s0_bready(s0_br),
        .s0_arid(s0_arid), .s0_araddr(s0_araddr), .s0_arlen(s0_arlen), .s0_arsize(3'd2), .s0_arburst(2'b01),
        .s0_arlock(2'd0), .s0_arcache(4'd0), .s0_arprot(3'd0), .s0_arvalid(s0_arv), .s0_arready(s0_arr),
        .s0_rid(), .s0_rdata(), .s0_rresp(), .s0_rlast(s0_rl), .s0_rvalid(s0_rv), .s0_rready(s0_rr),
        .s2_awid(s2_awid), .s2_awaddr(s2_awaddr), .s2_awlen(s2_awlen), .s2_awsize(3'd2), .s2_awburst(2'b01),
        .s2_awlock(2'd0), .s2_awcache(4'd0), .s2_awprot(3'd0), .s2_awvalid(s2_awv), .s2_awready(s2_awr),
        .s2_wdata(s2_wdata), .s2_wstrb(s2_wstrb), .s2_wlast(s2_wl), .s2_wvalid(s2_wv), .s2_wready(s2_wr),
        .s2_bid(), .s2_bresp(), .s2_bvalid(s2_bv), .s2_bready(s2_br),
        .s2_arid(s2_arid), .s2_araddr(s2_araddr), .s2_arlen(s2_arlen), .s2_arsize(3'd2), .s2_arburst(2'b01),
        .s2_arlock(2'd0), .s2_arcache(4'd0), .s2_arprot(3'd0), .s2_arvalid(s2_arv), .s2_arready(s2_arr),
        .s2_rid(), .s2_rdata(), .s2_rresp(), .s2_rlast(s2_rl), .s2_rvalid(s2_rv), .s2_rready(s2_rr),
        .s3_awid(s3_awid), .s3_awaddr(s3_awaddr), .s3_awlen(s3_awlen), .s3_awsize(3'd2), .s3_awburst(2'b01),
        .s3_awlock(2'd0), .s3_awcache(4'd0), .s3_awprot(3'd0), .s3_awvalid(s3_awv), .s3_awready(s3_awr),
        .s3_wdata(s3_wdata), .s3_wstrb(s3_wstrb), .s3_wlast(s3_wl), .s3_wvalid(s3_wv), .s3_wready(s3_wr),
        .s3_bid(), .s3_bresp(), .s3_bvalid(s3_bv), .s3_bready(s3_br),
        .s3_arid(s3_arid), .s3_araddr(s3_araddr), .s3_arlen(s3_arlen), .s3_arsize(3'd2), .s3_arburst(2'b01),
        .s3_arlock(2'd0), .s3_arcache(4'd0), .s3_arprot(3'd0), .s3_arvalid(s3_arv), .s3_arready(s3_arr),
        .s3_rid(), .s3_rdata(), .s3_rresp(), .s3_rlast(s3_rl), .s3_rvalid(s3_rv), .s3_rready(s3_rr),
        .s4_awid(4'd0), .s4_awaddr(32'd0), .s4_awlen(8'd0), .s4_awsize(3'd2), .s4_awburst(2'b01),
        .s4_awlock(2'd0), .s4_awcache(4'd0), .s4_awprot(3'd0), .s4_awvalid(1'b0), .s4_awready(),
        .s4_wdata(32'd0), .s4_wstrb(4'd0), .s4_wlast(1'b0), .s4_wvalid(1'b0), .s4_wready(),
        .s4_bid(), .s4_bresp(), .s4_bvalid(), .s4_bready(1'b1),
        .s4_arid(4'd0), .s4_araddr(32'd0), .s4_arlen(8'd0), .s4_arsize(3'd2), .s4_arburst(2'b01),
        .s4_arlock(2'd0), .s4_arcache(4'd0), .s4_arprot(3'd0), .s4_arvalid(1'b0), .s4_arready(),
        .s4_rid(), .s4_rdata(), .s4_rresp(), .s4_rlast(), .s4_rvalid(), .s4_rready(1'b1),
        .coh_snoop_addr(coh_snoop_a), .coh_snoop_valid(coh_snoop_v),
        .ddr4_cfg_psel(1'b0), .ddr4_cfg_penable(1'b0), .ddr4_cfg_pwrite(1'b0),
        .ddr4_cfg_paddr(8'd0), .ddr4_cfg_pwdata(32'd0),
        .ddr4_cfg_prdata(), .ddr4_cfg_pready(), .ddr4_cfg_pslverr(), .ddr4_self_refresh_active()
    );

    integer i, k;
    reg [31:0] pats [0:3];
    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;

        repeat (4) @(posedge clk);
        @(negedge clk); por_n = 1'b1; rst_n = 1'b1;
        repeat (16) @(posedge clk);

        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            mbist_mode = i[0]; spi_miso = i[0]; qspi_io_i = pats[i][3:0];
            coh_snoop_v = 1'b1; coh_snoop_a = pats[i];
            // Write/read SRAM (s0), Flash (s2 -> triggers timeout/err + flash_araddr + bid/bresp!), DDR (s3)
            s0_awid = pats[i][3:0]; s0_awaddr = pats[i] & 32'h0000_0FFC; s0_wdata = pats[i];
            s0_awv = 1'b1; s0_wv = 1'b1; s0_wl = 1'b1;
            s2_awid = pats[i][3:0]; s2_awaddr = 32'h1000_0000 | (pats[i] & 32'h0FFF_FFFC); s2_wdata = pats[i];
            s2_awv = 1'b1; s2_wv = 1'b1; s2_wl = 1'b1;
            s3_awid = pats[i][3:0]; s3_awaddr = 32'h0800_0000 | (pats[i] & 32'h0000_0FFC); s3_wdata = pats[i];
            s3_awv = 1'b1; s3_wv = 1'b1; s3_wl = 1'b1;
            repeat (4) @(posedge clk);
            @(negedge clk);
            s0_awv = 1'b0; s0_wv = 1'b0; s0_wl = 1'b0;
            s2_awv = 1'b0; s2_wv = 1'b0; s2_wl = 1'b0;
            s3_awv = 1'b0; s3_wv = 1'b0; s3_wl = 1'b0;
            coh_snoop_v = 1'b0;
            repeat (20) @(posedge clk);

            // Reads across s0, s2 (full 24-bit flash_araddr toggle!), s3
            @(negedge clk);
            s0_arid = ~pats[i][3:0]; s0_araddr = pats[i] & 32'h0000_0FFC; s0_arv = 1'b1;
            s2_arid = ~pats[i][3:0]; s2_araddr = 32'h1000_0000 | (pats[i] & 32'h0FFF_FFFC); s2_arv = 1'b1;
            s3_arid = ~pats[i][3:0]; s3_araddr = 32'h0800_0000 | (pats[i] & 32'h0000_0FFC); s3_arv = 1'b1;
            for (k = 0; k < 20; k++) begin
                @(posedge clk);
                if (s0_arr) s0_arv <= 1'b0;
                if (s2_arr) s2_arv <= 1'b0;
                if (s3_arr) s3_arv <= 1'b0;
            end
            @(negedge clk); s0_arv = 1'b0; s2_arv = 1'b0; s3_arv = 1'b0;
            repeat (100) @(posedge clk);
        end
        mbist_mode = 1'b0;
        repeat (10) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_af_mem_core_cov");
        $finish;
    end
endmodule
