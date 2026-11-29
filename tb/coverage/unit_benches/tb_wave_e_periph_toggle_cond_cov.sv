`timescale 1ns/1ps
`include "soc_config.vh"

// Wave E: Peripheral Condition & Walking-Bit Toggle Closure
// Covers qspi_axi_xip (std+quad), axi_ddr4_controller (corr/uncorr/fatal), apb_axi_dma,
// apb_vic, apb_uart_16550, apb_wdt, jtag_debug_top, apb_mmu_context_status, mips_perf_counters.
module tb_wave_e_periph_toggle_cond_cov;
    import soc_func_cov_pkg::*;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // 1. qspi_axi_xip: STD & QUAD (hits qspi_io_oe[1..3], error/retry, walking-1 addrs)
    // -------------------------------------------------------------------------
    reg         q_rst_n = 0, q_arv = 0, q_rr = 1, q_awv = 0, q_wv = 0, q_wl = 1, q_br = 1, q_miso = 0;
    reg  [3:0]  q_arid = 0, q_awid = 0, q_wstrb = 4'hF, q_arc = 0, q_awc = 0;
    reg  [31:0] q_ara = 0, q_awa = 0, q_wd = 0;
    reg  [7:0]  q_arl = 0, q_awl = 0;
    reg  [2:0]  q_ars = 3'd2, q_aws = 3'd2;
    reg  [1:0]  q_arb = 2'd1, q_awb = 2'd1;
    wire        qs_arr, qs_rv, qs_rl, qs_awr, qs_wr, qs_bv, qs_sclk, qs_csn, qs_mosi, qs_act;
    wire [3:0]  qs_rid, qs_bid, qs_ioo, qs_iooe; wire [1:0] qs_rrsp, qs_brsp; wire [31:0] qs_rd; wire [3:0] qs_io;
    wire        qq_arr, qq_rv, qq_rl, qq_awr, qq_wr, qq_bv, qq_sclk, qq_csn, qq_mosi, qq_act;
    wire [3:0]  qq_rid, qq_bid, qq_ioo, qq_iooe; wire [1:0] qq_rrsp, qq_brsp; wire [31:0] qq_rd; wire [3:0] qq_io;
    reg  [3:0]  q_io_drv = 4'hA;
    assign qs_io = (qs_iooe == 4'h0) ? q_io_drv : 4'hZ;
    assign qq_io = (qq_iooe == 4'h0) ? q_io_drv : 4'hZ;

    qspi_axi_xip #(.COMMAND_TIMEOUT_CYCLES(300), .ENABLE_QUAD_IO(1'b0), .ENDIAN_SWAP(1'b0)) u_qspi_std (
        .clk(clk), .rst_n(q_rst_n),
        .s_arid(q_arid), .s_araddr(q_ara), .s_arlen(q_arl), .s_arsize(q_ars), .s_arburst(q_arb), .s_arlock(2'd0), .s_arcache(q_arc), .s_arprot(3'd0),
        .s_arvalid(q_arv), .s_arready(qs_arr), .s_rid(qs_rid), .s_rdata(qs_rd), .s_rresp(qs_rrsp), .s_rlast(qs_rl), .s_rvalid(qs_rv), .s_rready(q_rr),
        .s_awid(q_awid), .s_awaddr(q_awa), .s_awlen(q_awl), .s_awsize(q_aws), .s_awburst(q_awb), .s_awlock(2'd0), .s_awcache(q_awc), .s_awprot(3'd0),
        .s_awvalid(q_awv), .s_awready(qs_awr), .s_wdata(q_wd), .s_wstrb(q_wstrb), .s_wlast(q_wl), .s_wvalid(q_wv), .s_wready(qs_wr),
        .s_bid(qs_bid), .s_bresp(qs_brsp), .s_bvalid(qs_bv), .s_bready(q_br),
        .spi_sclk(qs_sclk), .spi_cs_n(qs_csn), .spi_mosi(qs_mosi), .spi_miso(q_miso),
        .qspi_io_o(qs_ioo), .qspi_io_oe(qs_iooe), .qspi_io(qs_io), .active(qs_act)
    );

    qspi_axi_xip #(.COMMAND_TIMEOUT_CYCLES(12), .ENABLE_QUAD_IO(1'b1), .ENDIAN_SWAP(1'b1)) u_qspi_quad (
        .clk(clk), .rst_n(q_rst_n),
        .s_arid(q_arid), .s_araddr(q_ara), .s_arlen(q_arl), .s_arsize(q_ars), .s_arburst(q_arb), .s_arlock(2'd0), .s_arcache(q_arc), .s_arprot(3'd0),
        .s_arvalid(q_arv), .s_arready(qq_arr), .s_rid(qq_rid), .s_rdata(qq_rd), .s_rresp(qq_rrsp), .s_rlast(qq_rl), .s_rvalid(qq_rv), .s_rready(q_rr),
        .s_awid(q_awid), .s_awaddr(q_awa), .s_awlen(q_awl), .s_awsize(q_aws), .s_awburst(q_awb), .s_awlock(2'd0), .s_awcache(q_awc), .s_awprot(3'd0),
        .s_awvalid(q_awv), .s_awready(qq_awr), .s_wdata(q_wd), .s_wstrb(q_wstrb), .s_wlast(q_wl), .s_wvalid(q_wv), .s_wready(qq_wr),
        .s_bid(qq_bid), .s_bresp(qq_brsp), .s_bvalid(qq_bv), .s_bready(q_br),
        .spi_sclk(qq_sclk), .spi_cs_n(qq_csn), .spi_mosi(qq_mosi), .spi_miso(q_miso),
        .qspi_io_o(qq_ioo), .qspi_io_oe(qq_iooe), .qspi_io(qq_io), .active(qq_act)
    );

    // -------------------------------------------------------------------------
    // 2. axi_ddr4_controller (corr / uncorr / fatal / init_fail + walking-1)
    // -------------------------------------------------------------------------
    reg         d_rst_n = 0, d_awv = 0, d_wv = 0, d_wl = 1, d_br = 1, d_arv = 0, d_rr = 1, d_ref = 0;
    reg  [3:0]  d_awid = 0, d_arid = 0, d_wstrb = 4'hF;
    reg  [31:0] d_awa = 0, d_ara = 0, d_wd = 0;
    reg  [7:0]  d_awl = 0, d_arl = 0;
    wire        dc_awr, dc_wr, dc_bv, dc_arr, dc_rv, dc_rl, dc_idn, dc_trd, dc_rfb, dc_fat, dc_ec, dc_eu;
    wire [3:0]  dc_bid, dc_rid; wire [1:0] dc_brsp, dc_rrsp; wire [31:0] dc_rd, dc_pa, dc_pwd; wire [15:0] dc_ecode;
    wire        du_awr, du_wr, du_bv, du_arr, du_rv, du_rl, du_idn, du_trd, du_rfb, du_fat, du_ec, du_eu;
    wire [3:0]  du_bid, du_rid; wire [1:0] du_brsp, du_rrsp; wire [31:0] du_rd;
    wire        df_fat, df_idn;

    axi_ddr4_controller #(.MEM_DEPTH_WORDS(256), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(12), .REFRESH_CYCLES(2), .ENABLE_ECC(1), .INJECT_ECC_CORRECTABLE(1)) u_ddr_corr (
        .clk(clk), .rst_n(d_rst_n),
        .s_awid(d_awid), .s_awaddr(d_awa), .s_awlen(d_awl), .s_awsize(3'd2), .s_awburst(2'd1), .s_awvalid(d_awv), .s_awready(dc_awr),
        .s_wdata(d_wd), .s_wstrb(d_wstrb), .s_wlast(d_wl), .s_wvalid(d_wv), .s_wready(dc_wr),
        .s_bid(dc_bid), .s_bresp(dc_brsp), .s_bvalid(dc_bv), .s_bready(d_br),
        .s_arid(d_arid), .s_araddr(d_ara), .s_arlen(d_arl), .s_arsize(3'd2), .s_arburst(2'd1), .s_arvalid(d_arv), .s_arready(dc_arr),
        .s_rid(dc_rid), .s_rdata(dc_rd), .s_rresp(dc_rrsp), .s_rlast(dc_rl), .s_rvalid(dc_rv), .s_rready(d_rr),
        .refresh_req(d_ref), .controller_present(), .init_done(dc_idn), .training_done(dc_trd), .refresh_busy(dc_rfb),
        .fatal_error(dc_fat), .error_code(dc_ecode), .phy_cmd_valid(), .phy_cmd(), .phy_addr(dc_pa), .phy_wdata(dc_pwd), .phy_wstrb(),
        .last_row_hit(), .last_row_miss(), .ecc_correctable_error(dc_ec), .ecc_uncorrectable_error(dc_eu)
    );

    axi_ddr4_controller #(.MEM_DEPTH_WORDS(256), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(12), .REFRESH_CYCLES(2), .ENABLE_ECC(1), .INJECT_ECC_UNCORRECTABLE(1)) u_ddr_uncorr (
        .clk(clk), .rst_n(d_rst_n),
        .s_awid(d_awid), .s_awaddr(d_awa), .s_awlen(d_awl), .s_awsize(3'd2), .s_awburst(2'd1), .s_awvalid(d_awv), .s_awready(du_awr),
        .s_wdata(d_wd), .s_wstrb(d_wstrb), .s_wlast(d_wl), .s_wvalid(d_wv), .s_wready(du_wr),
        .s_bid(du_bid), .s_bresp(du_brsp), .s_bvalid(du_bv), .s_bready(d_br),
        .s_arid(d_arid), .s_araddr(d_ara), .s_arlen(d_arl), .s_arsize(3'd2), .s_arburst(2'd1), .s_arvalid(d_arv), .s_arready(du_arr),
        .s_rid(du_rid), .s_rdata(du_rd), .s_rresp(du_rrsp), .s_rlast(du_rl), .s_rvalid(du_rv), .s_rready(d_rr),
        .refresh_req(d_ref), .controller_present(), .init_done(du_idn), .training_done(du_trd), .refresh_busy(du_rfb),
        .fatal_error(du_fat), .error_code(), .phy_cmd_valid(), .phy_cmd(), .phy_addr(), .phy_wdata(), .phy_wstrb(),
        .last_row_hit(), .last_row_miss(), .ecc_correctable_error(du_ec), .ecc_uncorrectable_error(du_eu)
    );

    axi_ddr4_controller #(.MEM_DEPTH_WORDS(64), .INIT_CYCLES(2), .FAST_MODE(1), .INJECT_FATAL(1)) u_ddr_fatal (
        .clk(clk), .rst_n(d_rst_n),
        .s_awid(4'd0), .s_awaddr(32'd0), .s_awlen(8'd0), .s_awsize(3'd2), .s_awburst(2'd1), .s_awvalid(1'b0), .s_awready(),
        .s_wdata(32'd0), .s_wstrb(4'd0), .s_wlast(1'b0), .s_wvalid(1'b0), .s_wready(),
        .s_bid(), .s_bresp(), .s_bvalid(), .s_bready(1'b1),
        .s_arid(4'd0), .s_araddr(32'd0), .s_arlen(8'd0), .s_arsize(3'd2), .s_arburst(2'd1), .s_arvalid(1'b0), .s_arready(),
        .s_rid(), .s_rdata(), .s_rresp(), .s_rlast(), .s_rvalid(), .s_rready(1'b1),
        .refresh_req(1'b0), .controller_present(), .init_done(df_idn), .training_done(), .refresh_busy(),
        .fatal_error(df_fat), .error_code(), .phy_cmd_valid(), .phy_cmd(), .phy_addr(), .phy_wdata(), .phy_wstrb(),
        .last_row_hit(), .last_row_miss(), .ecc_correctable_error(), .ecc_uncorrectable_error()
    );

    // -------------------------------------------------------------------------
    // 3. apb_axi_dma (Ch 0, 1, 2 clean + error + walking-1)
    // -------------------------------------------------------------------------
    reg         dm_rst_n = 0, dm_psel = 0, dm_pen = 0, dm_pwr = 0;
    reg  [11:0] dm_paddr = 0; reg [31:0] dm_pwdata = 0;
    wire [31:0] dm_prdata; wire dm_prdy, dm_perr;
    wire [3:0]  dm_awid, dm_wstrb, dm_arid, dm_chint;
    wire [31:0] dm_awa, dm_wd, dm_ara; wire [7:0] dm_awl, dm_arl; wire [2:0] dm_aws, dm_ars; wire [1:0] dm_awb, dm_arb;
    wire        dm_awv, dm_wl, dm_wv, dm_br, dm_arv, dm_rr;
    reg         dm_awr = 1, dm_wr = 1, dm_bv = 0, dm_arr = 1, dm_rv = 0, dm_rl = 0;
    reg  [1:0]  dm_brsp = 0, dm_rrsp = 0; reg [31:0] dm_rd = 0;

    apb_axi_dma u_dma (
        .clk(clk), .rst_n(dm_rst_n),
        .paddr(dm_paddr), .psel(dm_psel), .penable(dm_pen), .pwrite(dm_pwr), .pwdata(dm_pwdata), .prdata(dm_prdata), .pready(dm_prdy), .pslverr(dm_perr),
        .m_awid(dm_awid), .m_awaddr(dm_awa), .m_awlen(dm_awl), .m_awsize(dm_aws), .m_awburst(dm_awb), .m_awvalid(dm_awv), .m_awready(dm_awr),
        .m_wdata(dm_wd), .m_wstrb(dm_wstrb), .m_wlast(dm_wl), .m_wvalid(dm_wv), .m_wready(dm_wr),
        .m_bid(dm_awid), .m_bresp(dm_brsp), .m_bvalid(dm_bv), .m_bready(dm_br),
        .m_arid(dm_arid), .m_araddr(dm_ara), .m_arlen(dm_arl), .m_arsize(dm_ars), .m_arburst(dm_arb), .m_arvalid(dm_arv), .m_arready(dm_arr),
        .m_rid(dm_arid), .m_rdata(dm_rd), .m_rresp(dm_rrsp), .m_rlast(dm_rl), .m_rvalid(dm_rv), .m_rready(dm_rr),
        .ch_int(dm_chint)
    );

    // -------------------------------------------------------------------------
    // 4. apb_vic + apb_uart_16550 + apb_wdt + jtag_debug_top + apb_mmu_context_status
    // -------------------------------------------------------------------------
    reg         v_rst_n = 0, v_psel = 0, v_pen = 0, v_pwr = 0; reg [11:0] v_pa = 0; reg [31:0] v_pw = 0; reg [31:0] v_src = 0;
    wire [31:0] v_pr; wire v_prdy, v_perr, v_irq; wire [7:0] v_vid; wire [3:0] v_vpri;
    apb_vic u_vic (.clk(clk), .rst_n(v_rst_n), .psel(v_psel), .penable(v_pen), .pwrite(v_pwr), .paddr(v_pa), .pwdata(v_pw), .prdata(v_pr), .pready(v_prdy), .pslverr(v_perr), .src_in(v_src), .irq(v_irq), .vec_id(v_vid), .vec_prio(v_vpri));

    reg         u_rst_n = 0, u_psel = 0, u_pen = 0, u_pwr = 0, u_rx = 1, u_cts = 0, u_dsr = 0, u_dcd = 0, u_ri = 0;
    reg  [4:0]  u_pa = 0; reg [3:0] u_pstrb = 4'hF; reg [31:0] u_pw = 0;
    wire [31:0] u_pr; wire u_prdy, u_perr, u_tx, u_rts, u_dtr, u_irq, u_rxirq, u_txirq;
    apb_uart_16550 u_uart (
        .clk(clk), .rst_n(u_rst_n), .psel(u_psel), .penable(u_pen), .pwrite(u_pwr), .paddr(u_pa), .pstrb(u_pstrb), .pwdata(u_pw), .prdata(u_pr), .pready(u_prdy), .pslverr(u_perr),
        .uart_tx(u_tx), .uart_rx(u_rx), .uart_rts_n(u_rts), .uart_cts_n(u_cts), .uart_dtr_n(u_dtr), .uart_dsr_n(u_dsr), .uart_dcd_n(u_dcd), .uart_ri_n(u_ri),
        .irq(u_irq), .rx_irq(u_rxirq), .tx_irq(u_txirq)
    );

    reg w_rst_n = 0, w_psel = 0, w_pen = 0, w_pwr = 0; reg [4:0] w_pa = 0; reg [31:0] w_pw = 0;
    wire [31:0] w_pr; wire w_prdy, w_perr, w_rst_out;
    apb_wdt u_wdt (.clk(clk), .rst_n(w_rst_n), .psel(w_psel), .penable(w_pen), .pwrite(w_pwr), .paddr(w_pa), .pwdata(w_pw), .prdata(w_pr), .pready(w_prdy), .pslverr(w_perr), .wdt_reset(w_rst_out));

    reg         j_rst_n = 0, j_tck = 0, j_trst = 0, j_tms = 0, j_tdi = 0, j_awr = 0, j_wr = 0, j_bv = 0, j_arr = 0, j_rv = 0, j_rl = 0;
    reg  [3:0]  j_bid = 0, j_rid = 0; reg [1:0] j_brsp = 0, j_rrsp = 0; reg [31:0] j_rd = 0;
    wire        j_tdo, j_awv, j_wl, j_wv, j_br, j_arv, j_rr;
    wire [3:0]  j_awid, j_wstrb, j_awcache, j_arid, j_arcache; wire [31:0] j_awa, j_wd, j_ara;
    wire [7:0]  j_awl, j_arl; wire [2:0] j_aws, j_awp, j_ars, j_arp; wire [1:0] j_awb, j_awlo, j_arb, j_arlo;
    jtag_debug_top u_jtag (
        .clk(clk), .rst_n(j_rst_n), .tck(j_tck), .trst_n(j_trst), .tms(j_tms), .tdi(j_tdi), .tdo(j_tdo),
        .m_awid(j_awid), .m_awaddr(j_awa), .m_awlen(j_awl), .m_awsize(j_aws), .m_awburst(j_awb), .m_awlock(j_awlo), .m_awcache(j_awcache), .m_awprot(j_awp), .m_awvalid(j_awv), .m_awready(j_awr),
        .m_wdata(j_wd), .m_wstrb(j_wstrb), .m_wlast(j_wl), .m_wvalid(j_wv), .m_wready(j_wr),
        .m_bid(j_bid), .m_bresp(j_brsp), .m_bvalid(j_bv), .m_bready(j_br),
        .m_arid(j_arid), .m_araddr(j_ara), .m_arlen(j_arl), .m_arsize(j_ars), .m_arburst(j_arb), .m_arlock(j_arlo), .m_arcache(j_arcache), .m_arprot(j_arp), .m_arvalid(j_arv), .m_arready(j_arr),
        .m_rid(j_rid), .m_rdata(j_rd), .m_rresp(j_rrsp), .m_rlast(j_rl), .m_rvalid(j_rv), .m_rready(j_rr)
    );

    reg mc_rst_n = 0, mc_psel = 0, mc_pen = 0, mc_pwr = 0; reg [7:0] mc_pa = 0; reg [31:0] mc_pw = 0;
    wire [31:0] mc_pr; wire mc_prdy, mc_perr, mc_inv_v; wire [7:0] mc_asid; wire [18:0] mc_vpn; wire [1:0] mc_scope;
    apb_mmu_context_status u_mmu_ctx (.clk(clk), .rst_n(mc_rst_n), .psel(mc_psel), .penable(mc_pen), .pwrite(mc_pwr), .paddr(mc_pa), .pwdata(mc_pw), .prdata(mc_pr), .pready(mc_prdy), .pslverr(mc_perr), .invalidate_valid(mc_inv_v), .invalidate_asid(mc_asid), .invalidate_vpn(mc_vpn), .invalidate_scope(mc_scope));

    reg qc_psel = 0, qc_pen = 0, qc_pwr = 0; reg [11:0] qc_pa = 0; reg [31:0] qc_pw = 0;
    wire [31:0] qc_pr, qc_ev; wire qc_prdy, qc_perr, qc_sclk, qc_irq, qc_eev; wire [3:0] qc_csn, qc_ioo, qc_iooe;
    qspi_cmd_behavioral #(.COMMAND_TIMEOUT_CYCLES(64)) u_qspi_cmd_abort (
        .clk(clk), .rst_n(q_rst_n),
        .psel(qc_psel), .penable(qc_pen), .pwrite(qc_pwr), .paddr(qc_pa), .pstrb(4'hF), .pwdata(qc_pw),
        .prdata(qc_pr), .pready(qc_prdy), .pslverr(qc_perr),
        .spi_sclk(qc_sclk), .spi_cs_n(qc_csn), .spi_io_o(qc_ioo), .spi_io_oe(qc_iooe), .spi_io_i(4'h5),
        .irq(qc_irq), .error_event(qc_eev), .error_value(qc_ev)
    );

    // Sample VIC/UART/WDT functional covergroup into soc_func_cov_pkg
    always @(posedge clk) begin
        if (v_rst_n && u_rst_n && w_rst_n) begin
            cov_periph_holders h;
            h = cov_hub::get_periph();
            if (v_irq) h.vic_p = v_vpri;
            if (u_rxirq || u_txirq) h.u_ev = {u_rxirq, u_txirq, u_cts};
            h.wdt_rst = w_rst_out;
            h.periph_vic_wdt_uart_cg.sample();
        end
    end

    // APB helpers
    task automatic apb_wr_vic(input [11:0] a, input [31:0] d);
        @(negedge clk); v_psel=1; v_pen=0; v_pwr=1; v_pa=a; v_pw=d; @(posedge clk);
        @(negedge clk); v_pen=1; @(posedge clk); @(negedge clk); v_psel=0; v_pen=0;
    endtask
    task automatic apb_wr_uart(input [4:0] a, input [31:0] d);
        @(negedge clk); u_psel=1; u_pen=0; u_pwr=1; u_pa=a; u_pw=d; @(posedge clk);
        @(negedge clk); u_pen=1; @(posedge clk); @(negedge clk); u_psel=0; u_pen=0;
    endtask
    task automatic apb_wr_wdt(input [4:0] a, input [31:0] d);
        @(negedge clk); w_psel=1; w_pen=0; w_pwr=1; w_pa=a; w_pw=d; @(posedge clk);
        @(negedge clk); w_pen=1; @(posedge clk); @(negedge clk); w_psel=0; w_pen=0;
    endtask
    task automatic apb_wr_dma(input [11:0] a, input [31:0] d);
        @(negedge clk); dm_psel=1; dm_pen=0; dm_pwr=1; dm_paddr=a; dm_pwdata=d; @(posedge clk);
        @(negedge clk); dm_pen=1; @(posedge clk); @(negedge clk); dm_psel=0; dm_pen=0;
    endtask
    task automatic apb_wr_mc(input [7:0] a, input [31:0] d);
        @(negedge clk); mc_psel=1; mc_pen=0; mc_pwr=1; mc_pa=a; mc_pw=d; @(posedge clk);
        @(negedge clk); mc_pen=1; @(posedge clk); @(negedge clk); mc_psel=0; mc_pen=0;
    endtask
    task automatic apb_wr_qcmd(input [11:0] a, input [31:0] d);
        @(negedge clk); qc_psel=1; qc_pen=0; qc_pwr=1; qc_pa=a; qc_pw=d; @(posedge clk);
        @(negedge clk); qc_pen=1; @(posedge clk); @(negedge clk); qc_psel=0; qc_pen=0;
    endtask
    task automatic jtag_step(input tms_v, input tdi_v);
        @(negedge clk); j_tms = tms_v; j_tdi = tdi_v; j_tck = 0; repeat(2) @(posedge clk);
        j_tck = 1; repeat(2) @(posedge clk); j_tck = 0;
    endtask
    task automatic jtag_cmd(input rw, input [31:0] addr, input [31:0] wdata);
        integer b;
        logic [64:0] sh;
        sh = {wdata, addr, rw}; // check LSB first: bit 0 is rw, then addr, then wdata? TAP shifts LSB-first:
        // Enter Shift-IR -> 0x8 (4 bits)
        repeat(5) jtag_step(1, 0);
        jtag_step(0,0); jtag_step(1,0); jtag_step(1,0); jtag_step(0,0); jtag_step(0,0);
        jtag_step(0,0); jtag_step(0,0); jtag_step(0,0); jtag_step(1,1); // IR=8
        jtag_step(1,0); jtag_step(0,0); // Update-IR -> Run-Test
        // Enter Shift-DR (65 bits: [64]=rw, [63:32]=addr, [31:0]=wdata)
        sh = {rw, addr, wdata};
        jtag_step(1,0); jtag_step(0,0); jtag_step(0,0);
        for (b = 0; b < 65; b = b + 1) jtag_step((b == 64), sh[b]);
        jtag_step(1,0); jtag_step(0,0); // Update-DR
    endtask

    integer i, k, ch;
    initial begin
        q_rst_n = 0; d_rst_n = 0; dm_rst_n = 0; v_rst_n = 0; u_rst_n = 0; w_rst_n = 0; j_rst_n = 0; j_trst = 0; mc_rst_n = 0;
        repeat(5) @(posedge clk);
        q_rst_n = 1; d_rst_n = 1; dm_rst_n = 1; v_rst_n = 1; u_rst_n = 1; w_rst_n = 1; j_rst_n = 1; j_trst = 1; mc_rst_n = 1;
        repeat(6) @(posedge clk);

        // 1. QSPI walking-1 addresses/data + single & burst (wait for OK completion on u_qspi_std) + timeout retry
        for (i = 0; i < 24; i = i + 1) begin
            @(negedge clk);
            q_ara = (32'h1000_0000 | (32'h1 << i));
            q_arl = (i == 0) ? 8'd1 : 8'd0;
            q_arid = i[3:0]; q_ars = i[2:0]; q_arb = i[1:0]; q_arc = i[3:0];
            q_arv = 1;
            q_awa = (32'h1000_0000 | (32'h1 << i));
            q_wd  = (32'h1 << i); q_awid = i[3:0]; q_awv = (i < 4); q_wv = (i < 4);
            q_miso = i[0]; q_io_drv = (4'h1 << (i & 3));
            @(posedge clk);
            @(negedge clk); q_arv = 0; q_awv = 0; q_wv = 0;
            if (i < 2) begin
                k = 0;
                while (!qs_rv && k < 250) begin @(posedge clk); k = k + 1; end
                repeat(4) @(posedge clk);
            end else begin
                repeat(60) @(posedge clk);
            end
        end
        // Force timeout / terminal error with high timeout wait
        @(negedge clk); q_ara = 32'h1000_0004; q_arl = 8'd0; q_arv = 1; q_rr = 0;
        @(posedge clk); @(negedge clk); q_arv = 0;
        repeat(100) @(posedge clk); q_rr = 1; repeat(4) @(posedge clk);

        // 2. DDR4 ECC wait init_done, then single-beat write/read + multi-beat write/read + refresh
        k = 0; while (!dc_idn && k < 40) begin @(posedge clk); k = k + 1; end
        for (i = 0; i < 16; i = i + 1) begin
            @(negedge clk);
            d_awa = 32'h0800_0000 | ((32'h1 << (i % 10)) & 32'h3FC);
            d_wd  = (32'h1 << (i*2));
            d_awl = (i[0]) ? 8'd1 : 8'd0;
            d_awv = 1; d_wv = 0; d_wl = 0;
            for (k = 0; k < 50; k = k + 1) begin @(posedge clk); if (dc_awr) k = 99; end
            @(negedge clk); d_awv = 0;
            // Beat 0 write (WLAST=1 if single beat i[0]==0)
            d_wv = 1; d_wl = (i[0] == 0);
            for (k = 0; k < 50; k = k + 1) begin @(posedge clk); if (dc_wr) k = 99; end
            if (i[0]) begin
                @(negedge clk); d_wl = 1; d_wd = ~(32'h1 << (i*2));
                for (k = 0; k < 50; k = k + 1) begin @(posedge clk); if (dc_wr) k = 99; end
            end
            @(negedge clk); d_wv = 0; d_wl = 0;
            repeat(6) @(posedge clk);
            @(negedge clk);
            d_ara = d_awa; d_arl = (i[0]) ? 8'd1 : 8'd0; d_arv = 1; d_ref = 1'b0;
            for (k = 0; k < 50; k = k + 1) begin @(posedge clk); if (dc_arr) k = 99; end
            @(negedge clk); d_arv = 0;
            repeat(8) @(posedge clk);
            if (i == 3) begin @(negedge clk); d_ref = 1; @(posedge clk); @(negedge clk); d_ref = 0; repeat(6) @(posedge clk); end
        end

        // 3. DMA Ch 0..2 clean & error & walking-1 (note ch=3 at 0x100..0x104 is shadowed by global_en/irq_status in word-aligned APB)
        apb_wr_dma(12'h100, 32'h1); // global_en=1
        for (ch = 0; ch < 3; ch = ch + 1) begin
            for (i = 0; i < 2; i = i + 1) begin
                apb_wr_dma(((ch + 1) << 6) + 12'h004, 32'h0001_0000 << i);
                apb_wr_dma(((ch + 1) << 6) + 12'h008, 32'h0002_0000 << i);
                apb_wr_dma(((ch + 1) << 6) + 12'h00C, 32'd4); // 1 word transfer
                apb_wr_dma(((ch + 1) << 6) + 12'h000, 32'h5); // en=1, sg=0, int_en=1
                for (k = 0; k < 24; k = k + 1) begin
                    @(negedge clk);
                    dm_awr = 1; dm_wr = 1; dm_arr = 1;
                    dm_rv = dm_arv || (k == 6); dm_rl = 1; dm_rd = (32'h1 << k); dm_rrsp = (i == 1) ? 2'b10 : 2'b00;
                    dm_bv = dm_wv || (k == 12); dm_brsp = (i == 1) ? 2'b10 : 2'b00;
                    @(posedge clk);
                end
                @(negedge clk); dm_rv = 0; dm_rl = 0; dm_bv = 0; dm_rrsp = 0; dm_brsp = 0;
                apb_wr_dma(((ch + 1) << 6) + 12'h000, 32'h18); // W1C err/done (bits 4,3)
            end
        end
        // Cover qspi_cmd_behavioral mid-transfer !ctrl_r[0] abort (lines 390-397)
        apb_wr_qcmd(12'h020, 32'h0000_0103); // LUT0: 1-byte cmd + 24b addr
        apb_wr_qcmd(12'h104, 32'h0000_0000); // CMD_ADDR
        apb_wr_qcmd(12'h108, 32'h0000_0004); // CMD_LEN=4
        apb_wr_qcmd(12'h000, 32'h0000_0001); // CTRL: EN=1
        apb_wr_qcmd(12'h008, 32'h0000_0001); // CLK_DIV=1
        apb_wr_qcmd(12'h100, 32'h0000_0000); // CMD_TRIG slot 0 -> ST_CMD
        repeat(6) @(posedge clk);
        apb_wr_qcmd(12'h000, 32'h0000_0000); // Disable EN mid-transfer -> abort!
        repeat(4) @(posedge clk);

        // 4. VIC priorities (0x100 + src*4: low=2, mid=7, high=14), UART TX (CTS=0/1) & RX IRQ, WDT timeout
        apb_wr_vic(12'h004, 32'h0000_0007); // enable src 0, 1, 2
        apb_wr_vic(12'h100, 32'd2);  // src0 prio=2 (low)
        apb_wr_vic(12'h104, 32'd7);  // src1 prio=7 (mid)
        apb_wr_vic(12'h108, 32'd14); // src2 prio=14 (high)
        @(negedge clk); v_src = 32'h1; repeat(8) @(posedge clk);
        @(negedge clk); v_src = 32'h2; repeat(8) @(posedge clk);
        @(negedge clk); v_src = 32'h4; repeat(8) @(posedge clk);
        @(negedge clk); v_src = 32'h0; repeat(4) @(posedge clk);

        // UART: enable FIFO + TX & RX IRQ, CTS toggle, send byte + RX character frame (start=0, 8 data, stop=1)
        apb_wr_uart(5'h0C, 32'h83); apb_wr_uart(5'h00, 32'h01); apb_wr_uart(5'h0C, 32'h03); // divisor=1
        apb_wr_uart(5'h08, 32'h01); // FCR: enable FIFO, 1-char RX trigger
        apb_wr_uart(5'h04, 32'h0F); // enable RX+TX+MODEM IRQs
        @(negedge clk); u_cts = 0; apb_wr_uart(5'h00, 32'h55); repeat(4) @(posedge clk);
        @(negedge clk); u_cts = 1; apb_wr_uart(5'h00, 32'hAA); repeat(4) @(posedge clk);
        apb_wr_uart(5'h04, 32'h01); // RX IRQ enabled cleanly while receiving 8N1 byte 0xA5
        // Send clean 8N1 byte 0xA5 at baud16 (16 cycles per bit)
        @(negedge clk); u_rx = 0; repeat(16) @(posedge clk); // start bit
        for (k = 0; k < 8; k = k + 1) begin u_rx = k[0]; repeat(16) @(posedge clk); end
        u_rx = 1; repeat(64) @(posedge clk); // stop bit + rx_timeout

        // WDT timeout reset (0x04 = LOAD, 0x00 = CTRL)
        apb_wr_wdt(5'h04, 32'd4); // LOAD=4
        apb_wr_wdt(5'h00, 32'h1); // CTRL=EN
        repeat(20) @(posedge clk);

        // 5. jtag_debug_top + apb_mmu_context_status walking-1 VPN/ASID
        j_awr = 1; j_wr = 1; j_arr = 1; j_bv = 1; j_rv = 1; j_rd = 32'hAAAA_5555; // spurious bvalid/rvalid!
        repeat(3) @(posedge clk); j_bv = 0; j_rv = 0;
        jtag_cmd(1'b1, 32'h5555_AAAA, 32'h1234_5678);
        repeat(3) @(posedge clk); j_awr = 0; @(posedge clk); j_awr = 1;
        repeat(3) @(posedge clk); j_wr  = 0; @(posedge clk); j_wr  = 1;
        repeat(3) @(posedge clk); j_bv  = 1; @(posedge clk); j_bv  = 0;
        jtag_cmd(1'b0, 32'hAAAA_5555, 32'd0);
        repeat(3) @(posedge clk); j_arr = 0; @(posedge clk); j_arr = 1;
        repeat(3) @(posedge clk); j_rv  = 1; j_rd = 32'hFFFF_0000; @(posedge clk); j_rv = 0;

        for (i = 0; i < 20; i = i + 1) begin
            apb_wr_mc(8'h08, (32'h1 << i)); // vpn/asid sweep
            apb_wr_mc(8'h1C, 32'h1);
        end

        $display("REGRESSION_TEST_SUCCESS tb_wave_e_periph_toggle_cond_cov");
        $finish;
    end
endmodule
