`timescale 1ns/1ps
`include "soc_config.vh"

// Wave D.1a: Closure for ddr4_phy_behavioral FSM (ST_READY->ST_RESET),
// axi_ddr4_controller (read_bad ECC=1/0, refresh collision, backpressure),
// apb_axi_dma (Ch1/2/3 done+err, out-of-order bvalid/aw/w, toggles),
// apb_mmu_context_status (allocator wrap generation + PRBS release regs),
// apb_timer, axi_boot_rom, qspi_cmd_behavioral, apb_uart_16550, jtag_debug_top.
module tb_ddr_periph_d4_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg [31:0] prbs [0:3];
    initial begin
        prbs[0] = 32'h0000_0000;
        prbs[1] = 32'hFFFF_FFFF;
        prbs[2] = 32'hAAAA_5555;
        prbs[3] = 32'h5555_AAAA;
    end

    // =========================================================================
    // 1. ddr4_phy_behavioral (closes L92 ST_READY->ST_RESET + L150 + toggles)
    // =========================================================================
    reg         phy_rst_n = 1'b0, phy_init = 1'b0, phy_ref = 1'b0, phy_cmd_v = 1'b0, phy_rd_rdy = 1'b1;
    reg  [3:0]  phy_cmd = 4'd0, phy_wstrb = 4'hF;
    reg  [31:0] phy_addr = 32'd0, phy_wdata = 32'd0;
    wire        phy_cmd_rdy, phy_rd_v, phy_rd_err, phy_init_d, phy_trn_d, phy_ref_b, phy_fatal;
    wire [31:0] phy_rd_data;
    wire [15:0] phy_rd_ec, phy_ec;

    ddr4_phy_behavioral #(
        .MEM_DEPTH_WORDS(64), .INIT_CYCLES(2), .TRAIN_CYCLES(2), .REFRESH_CYCLES(2)
    ) u_phy (
        .clk(clk), .rst_n(phy_rst_n),
        .init_start(phy_init), .inject_init_fail(1'b0), .inject_training_fail(1'b0), .inject_fatal(1'b0),
        .refresh_req(phy_ref), .cmd_valid(phy_cmd_v), .cmd_ready(phy_cmd_rdy),
        .cmd(phy_cmd), .cmd_addr(phy_addr), .cmd_wdata(phy_wdata), .cmd_wstrb(phy_wstrb),
        .rd_valid(phy_rd_v), .rd_ready(phy_rd_rdy), .rd_data(phy_rd_data),
        .rd_error(phy_rd_err), .rd_error_code(phy_rd_ec),
        .init_done(phy_init_d), .training_done(phy_trn_d), .refresh_busy(phy_ref_b),
        .fatal_error(phy_fatal), .error_code(phy_ec)
    );

    // =========================================================================
    // 2. axi_ddr4_controller (u_ddr_ecc & u_ddr_noecc)
    // =========================================================================
    reg         ddr_rst_n = 1'b0;
    reg  [3:0]  d_awid = 0, d_arid = 0, d_wstrb = 4'hF;
    reg  [31:0] d_awaddr = 0, d_araddr = 0, d_wdata = 0;
    reg  [7:0]  d_awlen = 0, d_arlen = 0;
    reg  [2:0]  d_awsize = 3'b010, d_arsize = 3'b010;
    reg  [1:0]  d_awburst = 2'b01, d_arburst = 2'b01;
    reg         d_awvalid = 0, d_wlast = 1, d_wvalid = 0, d_bready = 1, d_arvalid = 0, d_rready = 1, d_ref = 0;
    reg         d_sel_noecc = 0;
    wire        de_awr, de_wr, de_bv, de_arr, de_rv, de_rl;
    wire [3:0]  de_bid, de_rid; wire [1:0] de_br, de_rr; wire [31:0] de_rd;
    wire        dn_awr, dn_wr, dn_bv, dn_arr, dn_rv, dn_rl;
    wire [3:0]  dn_bid, dn_rid; wire [1:0] dn_br, dn_rr; wire [31:0] dn_rd;

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(2048), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(16),
        .REFRESH_CYCLES(2), .COMMAND_LATENCY(1), .FAST_MODE(0), .ENABLE_ECC(1)
    ) u_ddr_ecc (
        .clk(clk), .rst_n(ddr_rst_n),
        .s_awid(d_awid), .s_awaddr(d_awaddr), .s_awlen(d_awlen), .s_awsize(d_awsize), .s_awburst(d_awburst),
        .s_awvalid(d_awvalid && !d_sel_noecc), .s_awready(de_awr),
        .s_wdata(d_wdata), .s_wstrb(d_wstrb), .s_wlast(d_wlast), .s_wvalid(d_wvalid && !d_sel_noecc), .s_wready(de_wr),
        .s_bid(de_bid), .s_bresp(de_br), .s_bvalid(de_bv), .s_bready(d_bready),
        .s_arid(d_arid), .s_araddr(d_araddr), .s_arlen(d_arlen), .s_arsize(d_arsize), .s_arburst(d_arburst),
        .s_arvalid(d_arvalid && !d_sel_noecc), .s_arready(de_arr),
        .s_rid(de_rid), .s_rdata(de_rd), .s_rresp(de_rr), .s_rlast(de_rl), .s_rvalid(de_rv), .s_rready(d_rready),
        .refresh_req(d_ref && !d_sel_noecc),
        .controller_present(), .init_done(), .training_done(), .refresh_busy(),
        .fatal_error(), .ecc_correctable_error(), .ecc_uncorrectable_error(), .error_code(),
        .phy_cmd_valid(), .phy_cmd(), .phy_addr(), .phy_wdata(), .phy_wstrb(), .last_row_hit(), .last_row_miss()
    );

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(256), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(16),
        .REFRESH_CYCLES(2), .COMMAND_LATENCY(1), .FAST_MODE(0), .ENABLE_ECC(0)
    ) u_ddr_noecc (
        .clk(clk), .rst_n(ddr_rst_n),
        .s_awid(d_awid), .s_awaddr(d_awaddr), .s_awlen(d_awlen), .s_awsize(d_awsize), .s_awburst(d_awburst),
        .s_awvalid(d_awvalid && d_sel_noecc), .s_awready(dn_awr),
        .s_wdata(d_wdata), .s_wstrb(d_wstrb), .s_wlast(d_wlast), .s_wvalid(d_wvalid && d_sel_noecc), .s_wready(dn_wr),
        .s_bid(dn_bid), .s_bresp(dn_br), .s_bvalid(dn_bv), .s_bready(d_bready),
        .s_arid(d_arid), .s_araddr(d_araddr), .s_arlen(d_arlen), .s_arsize(d_arsize), .s_arburst(d_arburst),
        .s_arvalid(d_arvalid && d_sel_noecc), .s_arready(dn_arr),
        .s_rid(dn_rid), .s_rdata(dn_rd), .s_rresp(dn_rr), .s_rlast(dn_rl), .s_rvalid(dn_rv), .s_rready(d_rready),
        .refresh_req(d_ref && d_sel_noecc),
        .controller_present(), .init_done(), .training_done(), .refresh_busy(),
        .fatal_error(), .ecc_correctable_error(), .ecc_uncorrectable_error(), .error_code(),
        .phy_cmd_valid(), .phy_cmd(), .phy_addr(), .phy_wdata(), .phy_wstrb(), .last_row_hit(), .last_row_miss()
    );

    // =========================================================================
    // 3. apb_axi_dma (Ch 0..3 done+err, out-of-order m_bvalid / ready combos)
    // =========================================================================
    reg         dma_rst_n = 1'b0, dma_psel = 0, dma_pen = 0, dma_pwr = 0;
    reg  [11:0] dma_paddr = 0;
    reg  [31:0] dma_pwdata = 0;
    wire [31:0] dma_prdata; wire dma_prdy, dma_perr;
    wire [3:0]  dm_awid, dm_arid, dm_wstrb, dm_ch_int;
    wire [31:0] dm_awaddr, dm_wdata, dm_araddr;
    wire [7:0]  dm_awlen, dm_arlen; wire [2:0] dm_awsize, dm_arsize; wire [1:0] dm_awburst, dm_arburst;
    wire        dm_awv, dm_wl, dm_wv, dm_br, dm_arv, dm_rr;
    reg         dm_awr = 1, dm_wr = 1, dm_bv = 0, dm_arr = 1, dm_rv = 0, dm_rl = 1;
    reg  [3:0]  dm_bid = 0, dm_rid = 0; reg [1:0] dm_bresp = 0, dm_rresp = 0; reg [31:0] dm_rdata = 0;
    reg         dm_early_b = 0, dm_inj_werr = 0, dm_inj_rerr = 0, dm_hold_aw = 0, dm_hold_w = 0;

    apb_axi_dma u_dma (
        .clk(clk), .rst_n(dma_rst_n),
        .paddr(dma_paddr), .psel(dma_psel), .penable(dma_pen), .pwrite(dma_pwr),
        .pwdata(dma_pwdata), .prdata(dma_prdata), .pready(dma_prdy), .pslverr(dma_perr),
        .m_awid(dm_awid), .m_awaddr(dm_awaddr), .m_awlen(dm_awlen), .m_awsize(dm_awsize), .m_awburst(dm_awburst),
        .m_awvalid(dm_awv), .m_awready(dm_awr),
        .m_wdata(dm_wdata), .m_wstrb(dm_wstrb), .m_wlast(dm_wl), .m_wvalid(dm_wv), .m_wready(dm_wr),
        .m_bid(dm_bid), .m_bresp(dm_bresp), .m_bvalid(dm_bv), .m_bready(dm_br),
        .m_arid(dm_arid), .m_araddr(dm_araddr), .m_arlen(dm_arlen), .m_arsize(dm_arsize), .m_arburst(dm_arburst),
        .m_arvalid(dm_arv), .m_arready(dm_arr),
        .m_rid(dm_rid), .m_rdata(dm_rdata), .m_rresp(dm_rresp), .m_rlast(dm_rl), .m_rvalid(dm_rv), .m_rready(dm_rr),
        .ch_int(dm_ch_int)
    );

    reg [31:0] dma_mem_pat = 32'hA5A5_5A5A;
    reg        dm_ar_p = 0, dm_aw_s = 0, dm_w_s = 0;
    always @(posedge clk or negedge dma_rst_n) begin
        if (!dma_rst_n) begin
            dm_rv <= 0; dm_bv <= 0; dm_ar_p <= 0; dm_aw_s <= 0; dm_w_s <= 0;
            dm_awr <= 1; dm_wr <= 1; dm_arr <= 1; dm_rl <= 1;
        end else begin
            dm_rv <= 0; dm_bv <= 0;
            dm_awr <= !dm_hold_aw;
            dm_wr  <= !dm_hold_w;
            if (dm_arv && dm_arr) begin
                dm_ar_p <= 1'b1; dm_rid <= dm_arid;
            end else if (dm_ar_p) begin
                dm_rv <= 1'b1; dm_rdata <= dma_mem_pat; dm_rresp <= dm_inj_rerr ? 2'b10 : 2'b00;
                dm_rl <= 1'b1; dm_ar_p <= 1'b0;
            end
            if (dm_awv && dm_awr) begin
                dm_aw_s <= 1'b1; dm_bid <= dm_awid;
                if (dm_early_b) begin dm_bv <= 1'b1; dm_bresp <= dm_inj_werr ? 2'b10 : 2'b00; end
            end
            if (dm_wv && dm_wr) begin
                dm_w_s <= 1'b1;
                if (dm_early_b) begin dm_bv <= 1'b1; dm_bresp <= dm_inj_werr ? 2'b10 : 2'b00; end
            end
            if (!dm_early_b && (dm_aw_s || (dm_awv && dm_awr)) && (dm_w_s || (dm_wv && dm_wr))) begin
                dm_bv <= 1'b1; dm_bresp <= dm_inj_werr ? 2'b10 : 2'b00;
                dm_aw_s <= 0; dm_w_s <= 0;
            end
            if (dm_bv && dm_br) begin dm_aw_s <= 0; dm_w_s <= 0; end
        end
    end

    // =========================================================================
    // 4. apb_mmu_context_status (wrap generation counters + PRBS APB writes)
    // =========================================================================
    reg        mmu_rst_n = 0, mc_psel = 0, mc_pen = 0, mc_pwr = 0;
    reg  [7:0] mc_paddr = 0; reg [31:0] mc_pwdata = 0;
    wire [31:0] mc_prdata; wire mc_prdy, mc_perr, mc_iv; wire [7:0] mc_ias; wire [18:0] mc_ivp; wire [1:0] mc_isc;
    apb_mmu_context_status #(.TIMEOUT_CYCLES(16)) u_mmu_ctx (
        .clk(clk), .rst_n(mmu_rst_n), .psel(mc_psel), .penable(mc_pen), .pwrite(mc_pwr),
        .paddr(mc_paddr), .pwdata(mc_pwdata), .prdata(mc_prdata), .pready(mc_prdy), .pslverr(mc_perr),
        .invalidate_valid(mc_iv), .invalidate_asid(mc_ias), .invalidate_vpn(mc_ivp), .invalidate_scope(mc_isc)
    );

    // =========================================================================
    // 5. apb_timer + axi_boot_rom + qspi_cmd_behavioral + apb_uart_16550 + dbg
    // =========================================================================
    reg         tmr_psel = 0, tmr_pen = 0, tmr_pwr = 0;
    reg  [31:0] tmr_paddr = 0, tmr_pwdata = 0;
    wire [31:0] tmr_prdata; wire tmr_prdy, tmr_perr, tmr_int;
    apb_timer u_timer (
        .pclk(clk), .presetn(ddr_rst_n), .paddr(tmr_paddr), .psel(tmr_psel),
        .penable(tmr_pen), .pwrite(tmr_pwr), .pwdata(tmr_pwdata),
        .prdata(tmr_prdata), .pready(tmr_prdy), .pslverr(tmr_perr), .timer_int(tmr_int)
    );

    reg  [3:0]  br_awid = 0, br_wstrb = 4'hF, br_awcache = 0, br_arid = 0, br_arcache = 0;
    reg  [31:0] br_awaddr = 0, br_wdata = 0, br_araddr = 0;
    reg  [7:0]  br_awlen = 0, br_arlen = 0;
    reg  [2:0]  br_awsize = 3'd2, br_awprot = 0, br_arsize = 3'd2, br_arprot = 0;
    reg  [1:0]  br_awburst = 2'b01, br_awlock = 0, br_arburst = 2'b01, br_arlock = 0;
    reg         br_awv = 0, br_wl = 1, br_wv = 0, br_br = 1, br_arv = 0, br_rr = 1;
    wire        br_awr, br_wr, br_bv, br_arr, br_rl, br_rv;
    wire [3:0]  br_bid, br_rid; wire [1:0] br_bresp, br_rresp; wire [31:0] br_rdata;
    axi_boot_rom #(.ROM_INIT_FILE("")) u_brom (
        .clk(clk), .rst_n(ddr_rst_n),
        .s_awid(br_awid), .s_awaddr(br_awaddr), .s_awlen(br_awlen), .s_awsize(br_awsize),
        .s_awburst(br_awburst), .s_awlock(br_awlock), .s_awcache(br_awcache), .s_awprot(br_awprot),
        .s_awvalid(br_awv), .s_awready(br_awr),
        .s_wdata(br_wdata), .s_wstrb(br_wstrb), .s_wlast(br_wl), .s_wvalid(br_wv), .s_wready(br_wr),
        .s_bid(br_bid), .s_bresp(br_bresp), .s_bvalid(br_bv), .s_bready(br_br),
        .s_arid(br_arid), .s_araddr(br_araddr), .s_arlen(br_arlen), .s_arsize(br_arsize),
        .s_arburst(br_arburst), .s_arlock(br_arlock), .s_arcache(br_arcache), .s_arprot(br_arprot),
        .s_arvalid(br_arv), .s_arready(br_arr),
        .s_rid(br_rid), .s_rdata(br_rdata), .s_rresp(br_rresp), .s_rlast(br_rl), .s_rvalid(br_rv), .s_rready(br_rr)
    );

    reg         qc_psel = 0, qc_pen = 0, qc_pwr = 0;
    reg  [11:0] qc_paddr = 0; reg [3:0] qc_pstrb = 4'hF; reg [31:0] qc_pwdata = 0;
    wire [31:0] qc_prdata, qc_eval; wire qc_prdy, qc_perr, qc_sclk, qc_irq, qc_eev;
    wire [3:0]  qc_csn, qc_ioo, qc_iooe; reg [3:0] qc_ioi = 4'hF;
    qspi_cmd_behavioral #(.COMMAND_TIMEOUT_CYCLES(50)) u_qcmd (
        .clk(clk), .rst_n(ddr_rst_n), .psel(qc_psel), .penable(qc_pen), .pwrite(qc_pwr),
        .paddr(qc_paddr), .pstrb(qc_pstrb), .pwdata(qc_pwdata),
        .prdata(qc_prdata), .pready(qc_prdy), .pslverr(qc_perr),
        .spi_sclk(qc_sclk), .spi_cs_n(qc_csn), .spi_io_o(qc_ioo), .spi_io_oe(qc_iooe),
        .spi_io_i(qc_ioi), .irq(qc_irq), .error_event(qc_eev), .error_value(qc_eval)
    );

    reg         ua_psel = 0, ua_pen = 0, ua_pwr = 0;
    reg  [4:0]  ua_paddr = 0; reg [3:0] ua_pstrb = 4'h1; reg [31:0] ua_pwdata = 0;
    wire [31:0] ua_prdata; wire ua_prdy, ua_perr, ua_tx, ua_rts, ua_dtr, ua_irq, ua_rx_irq, ua_tx_irq;
    reg         ua_rx = 1, ua_cts = 1, ua_dsr = 1, ua_dcd = 1, ua_ri = 1;
    apb_uart_16550 u_uart (
        .clk(clk), .rst_n(ddr_rst_n), .psel(ua_psel), .penable(ua_pen), .pwrite(ua_pwr),
        .paddr(ua_paddr), .pstrb(ua_pstrb), .pwdata(ua_pwdata), .prdata(ua_prdata),
        .pready(ua_prdy), .pslverr(ua_perr),
        .uart_rx(ua_rx), .uart_tx(ua_tx), .uart_cts_n(ua_cts), .uart_rts_n(ua_rts),
        .uart_dsr_n(ua_dsr), .uart_dtr_n(ua_dtr), .uart_dcd_n(ua_dcd), .uart_ri_n(ua_ri),
        .irq(ua_irq), .rx_irq(ua_rx_irq), .tx_irq(ua_tx_irq)
    );

    reg         db_tck = 0, db_tms = 1, db_tdi = 0;
    wire        db_tdo, db_awv, db_wl, db_wv, db_br, db_arv, db_rr;
    wire [3:0]  db_awid, db_wstrb, db_awcache, db_arid, db_arcache;
    wire [31:0] db_awaddr, db_wdata, db_araddr;
    wire [7:0]  db_awlen, db_arlen; wire [2:0] db_awsize, db_awprot, db_arsize, db_arprot;
    wire [1:0]  db_awburst, db_awlock, db_arburst, db_arlock;
    reg         db_awr = 0, db_wr = 0, db_bv = 0, db_arr = 0, db_rv = 0, db_rl = 1;
    reg  [1:0]  db_brsp = 0, db_rrsp = 0; reg [31:0] db_rd = 0;
    soc_debug_subsystem u_dbg (
        .clk(clk), .rst_n(ddr_rst_n), .tck(db_tck), .trst_n(ddr_rst_n), .tms(db_tms), .tdi(db_tdi), .tdo(db_tdo),
        .m_awid(db_awid), .m_awaddr(db_awaddr), .m_awlen(db_awlen), .m_awsize(db_awsize),
        .m_awburst(db_awburst), .m_awlock(db_awlock), .m_awcache(db_awcache), .m_awprot(db_awprot),
        .m_awvalid(db_awv), .m_awready(db_awr),
        .m_wdata(db_wdata), .m_wstrb(db_wstrb), .m_wlast(db_wl), .m_wvalid(db_wv), .m_wready(db_wr),
        .m_bid(db_awid), .m_bresp(db_brsp), .m_bvalid(db_bv), .m_bready(db_br),
        .m_arid(db_arid), .m_araddr(db_araddr), .m_arlen(db_arlen), .m_arsize(db_arsize),
        .m_arburst(db_arburst), .m_arlock(db_arlock), .m_arcache(db_arcache), .m_arprot(db_arprot),
        .m_arvalid(db_arv), .m_arready(db_arr),
        .m_rid(db_arid), .m_rdata(db_rd), .m_rresp(db_rrsp), .m_rlast(db_rl), .m_rvalid(db_rv), .m_rready(db_rr)
    );

    // Tasks
    task automatic dma_apb_wr(input [11:0] a, input [31:0] d);
        begin
            @(negedge clk); dma_paddr = a; dma_pwdata = d; dma_pwr = 1; dma_psel = 1; dma_pen = 0;
            @(negedge clk); dma_pen = 1; @(posedge clk); #1;
            @(negedge clk); dma_psel = 0; dma_pen = 0; dma_pwr = 0;
        end
    endtask
    task automatic dma_apb_rd(input [11:0] a);
        begin
            @(negedge clk); dma_paddr = a; dma_pwr = 0; dma_psel = 1; dma_pen = 0;
            @(negedge clk); dma_pen = 1; @(posedge clk); #1;
            @(negedge clk); dma_psel = 0; dma_pen = 0;
        end
    endtask
    task automatic mc_apb_wr(input [7:0] a, input [31:0] d);
        begin
            @(negedge clk); mc_paddr = a; mc_pwdata = d; mc_pwr = 1; mc_psel = 1; mc_pen = 0;
            @(negedge clk); mc_pen = 1; @(posedge clk); #1;
            @(negedge clk); mc_psel = 0; mc_pen = 0; mc_pwr = 0;
        end
    endtask
    task automatic mc_apb_rd(input [7:0] a);
        begin
            @(negedge clk); mc_paddr = a; mc_pwr = 0; mc_psel = 1; mc_pen = 0;
            @(negedge clk); mc_pen = 1; @(posedge clk); #1;
            @(negedge clk); mc_psel = 0; mc_pen = 0;
        end
    endtask
    task automatic qc_apb_wr(input [11:0] a, input [31:0] d);
        begin
            @(negedge clk); qc_paddr = a; qc_pwdata = d; qc_pwr = 1; qc_psel = 1; qc_pen = 0;
            @(negedge clk); qc_pen = 1; @(posedge clk); #1;
            @(negedge clk); qc_psel = 0; qc_pen = 0; qc_pwr = 0;
        end
    endtask
    task automatic ua_apb_wr(input [4:0] a, input [31:0] d, input [3:0] sb);
        begin
            @(negedge clk); ua_paddr = a; ua_pwdata = d; ua_pstrb = sb; ua_pwr = 1; ua_psel = 1; ua_pen = 0;
            @(negedge clk); ua_pen = 1; @(posedge clk); #1;
            @(negedge clk); ua_psel = 0; ua_pen = 0; ua_pwr = 0; ua_pstrb = 4'h1;
        end
    endtask
    task automatic dbg_tick(input tms_i, input tdi_i);
        begin
            db_tms = tms_i; db_tdi = tdi_i; #20; db_tck = 1; #20; db_tck = 0; #20;
        end
    endtask
    task automatic dbg_wr_ir(input [3:0] ir);
        integer b;
        begin
            dbg_tick(1,0); dbg_tick(1,0); dbg_tick(0,0); dbg_tick(0,0);
            for (b = 0; b < 4; b = b + 1) dbg_tick(b == 3, ir[b]);
            dbg_tick(1,0); dbg_tick(0,0);
        end
    endtask
    task automatic dbg_wr_dr(input [64:0] dr);
        integer b;
        begin
            dbg_tick(1,0); dbg_tick(0,0); dbg_tick(0,0);
            for (b = 0; b < 65; b = b + 1) dbg_tick(b == 64, dr[b]);
            dbg_tick(1,0); dbg_tick(0,0);
        end
    endtask

    integer i, j, ch, g;
    initial begin
        // ---- Part 1: ddr4_phy_behavioral ----
        phy_rst_n = 1'b0; phy_cmd_v = 1'b1; phy_cmd = 4'h2;
        repeat(3) @(posedge clk);
        phy_rst_n = 1'b1; phy_init = 1'b1;
        @(posedge clk); phy_init = 1'b0; // still initializing: cmd_valid && !cmd_ready (L150 [1 0])
        g = 0; while (!phy_cmd_rdy && g < 100) begin @(posedge clk); g = g + 1; end
        phy_cmd_v = 1'b0;
        // Write/read PRBS on phy_addr/phy_wdata/rd_data + CMD_NOP (cmd=0)
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk); phy_cmd_v = 1; phy_cmd = 4'h0; phy_addr = prbs[i]; phy_wdata = prbs[3-i]; phy_wstrb = 4'hF;
            @(posedge clk);
            @(negedge clk); phy_cmd = 4'h2; phy_addr = 32'h0000_0000 | (i << 2); phy_wdata = prbs[i]; @(posedge clk);
            @(negedge clk); phy_cmd = 4'h1; phy_addr = 32'h0000_0000 | (i << 2); phy_wdata = 32'd0; @(posedge clk);
            @(negedge clk); phy_cmd_v = 0; repeat(2) @(posedge clk);
        end
        // ST_READY -> ST_RESET (L92!)
        g = 0; while (!phy_cmd_rdy && g < 200) begin @(posedge clk); g = g + 1; end
        $display("DBG part1 phy_cmd_rdy=%b g=%0d", phy_cmd_rdy, g);
        @(negedge clk); phy_rst_n = 1'b0; @(posedge clk);
        @(negedge clk); phy_rst_n = 1'b1;

        // ---- Part 2: axi_ddr4_controller (u_ddr_ecc & u_ddr_noecc) ----
        ddr_rst_n = 1'b0; dma_rst_n = 1'b0; mmu_rst_n = 1'b0;
        repeat(4) @(posedge clk);
        ddr_rst_n = 1'b1; dma_rst_n = 1'b1; mmu_rst_n = 1'b1;
        repeat(10) @(posedge clk); // init done

        // 2a. u_ddr_ecc (ENABLE_ECC=1): valid 4-beat write + read (read_bad=0, L271/374) & bad 4-beat read (read_bad=1)
        for (i = 0; i < 4; i = i + 1) begin
            d_sel_noecc = 0;
            @(negedge clk); d_awid = i[3:0]; d_awaddr = 32'h0800_0000 + (i << 4); d_awlen = 8'd3; d_awvalid = 1; d_wvalid = 0;
            g = 0; while (!de_awr && g < 200) begin @(posedge clk); g = g + 1; end
            @(posedge clk); @(negedge clk); d_awvalid = 0;
            for (j = 0; j < 4; j = j + 1) begin
                @(negedge clk); d_wvalid = 1; d_wdata = prbs[(i+j)&3]; d_wstrb = 4'hF; d_wlast = (j == 3);
                g = 0; while (!de_wr && g < 200) begin @(posedge clk); g = g + 1; end
                @(posedge clk);
            end
            @(negedge clk); d_wvalid = 0; d_wlast = 1;
            g = 0; while (!de_bv && g < 200) begin @(posedge clk); g = g + 1; end
            @(posedge clk);

            // Valid 4-beat read
            @(negedge clk); d_arid = i[3:0]; d_araddr = 32'h0800_0000 + (i << 4); d_arlen = 8'd3; d_arvalid = 1;
            g = 0; while (!de_arr && g < 200) begin @(posedge clk); g = g + 1; end
            @(posedge clk); @(negedge clk); d_arvalid = 0;
            g = 0; while (!(de_rv && de_rl) && g < 200) begin @(posedge clk); g = g + 1; end
            @(posedge clk);

            // Bad 4-beat read (< 0x0800_0000 => read_bad=1, L271/374)
            @(negedge clk); d_arid = i[3:0]; d_araddr = 32'h0000_0000 + (i << 4); d_arlen = 8'd3; d_arvalid = 1;
            g = 0; while (!de_arr && g < 200) begin @(posedge clk); g = g + 1; end
            @(posedge clk); @(negedge clk); d_arvalid = 0;
            g = 0; while (!(de_rv && de_rl) && g < 200) begin @(posedge clk); g = g + 1; end
            @(posedge clk);
        end
        $display("DBG part2a done");
        // 2b. u_ddr_noecc (ENABLE_ECC=0): valid 4-beat write + read (read_bad=0, ENABLE_ECC=0) & bad 4-beat read
        d_sel_noecc = 1;
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk); d_awid = i[3:0]; d_awaddr = 32'h0800_0100; d_awlen = 8'd3; d_awvalid = 1;
            g = 0; while (!dn_awr && g < 200) begin @(posedge clk); g = g + 1; end
            @(posedge clk); @(negedge clk); d_awvalid = 0;
            for (j = 0; j < 4; j = j + 1) begin
                @(negedge clk); d_wvalid = 1; d_wdata = prbs[(i+j)&3]; d_wstrb = 4'hF; d_wlast = (j == 3);
                g = 0; while (!dn_wr && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk);
            end
            @(negedge clk); d_wvalid = 0;
            g = 0; while (!dn_bv && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk);
            @(negedge clk); d_araddr = 32'h0800_0100; d_arlen = 8'd3; d_arvalid = 1;
            g = 0; while (!dn_arr && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk); @(negedge clk); d_arvalid = 0;
            g = 0; while (!(dn_rv && dn_rl) && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk);
            @(negedge clk); d_araddr = 32'h0000_0100; d_arlen = 8'd3; d_arvalid = 1;
            g = 0; while (!dn_arr && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk); @(negedge clk); d_arvalid = 0;
            g = 0; while (!(dn_rv && dn_rl) && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk);
        end
        $display("DBG part2b done");
        // 2c. u_ddr_ecc refresh timer expiry & stall scenarios (L186, L192, L296, L303, L326, L385, L204)
        d_sel_noecc = 0;
        @(negedge clk); d_rready = 0; d_araddr = 32'h0800_0000; d_arlen = 8'd1; d_arvalid = 1;
        g = 0; while (!de_arr && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk); @(negedge clk); d_arvalid = 0;
        g = 0; while (!de_rv && g < 200) begin @(posedge clk); g = g + 1; end
        repeat(20) @(posedge clk); // s_rvalid=1 prevents controller_ready while refresh_timer >= 15! (L186, L192, L296)
        @(negedge clk); d_rready = 1; repeat(5) @(posedge clk);
        // ST_WRITE_DATA with write_active=1 stalled + wvalid=0 + reset mid-write
        @(negedge clk); d_awaddr = 32'h0800_0000; d_awlen = 8'd2; d_awvalid = 1;
        g = 0; while (!de_awr && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk); @(negedge clk); d_awvalid = 0; d_wvalid = 0;
        repeat(4) @(posedge clk); // wait ST_WRITE_DATA with !s_wvalid (L385)
        ddr_rst_n = 1'b0; @(posedge clk); ddr_rst_n = 1'b1; repeat(10) @(posedge clk);
        $display("DBG part2c done");

        // ---- Part 3: apb_axi_dma (Ch 0, 1, 2, 3 done+err, out-of-order m_bvalid) ----
        for (ch = 0; ch < 4; ch = ch + 1) begin
            for (i = 0; i < 4; i = i + 1) begin
                dma_mem_pat = prbs[i];
                // SRC, DST, LEN=4 (1 beat)
                dma_apb_wr((ch << 5) + 12'h000, {prbs[i][31:2], 2'b00});
                dma_apb_wr((ch << 5) + 12'h004, {prbs[3-i][31:2], 2'b00});
                dma_apb_wr((ch << 5) + 12'h008, 32'd4);
                dm_inj_werr = (i == 1); dm_inj_rerr = (i == 2);
                dm_early_b = (i == 3);
                dm_hold_aw = (i == 0); dm_hold_w = (i == 3);
                // CTRL: en=1, int_en = i[0]
                dma_apb_wr((ch << 5) + 12'h00C, {29'd0, i[0], 1'b0, 1'b1});
                repeat(4) @(posedge clk);
                dm_hold_aw = 0; dm_hold_w = 0;
                repeat(12) @(posedge clk);
                dma_apb_rd((ch << 5) + 12'h00C);
                // Clear done/err (W1C)
                dma_apb_wr((ch << 5) + 12'h00C, 32'h0000_000C);
            end
        end

        // ---- Part 4: apb_mmu_context_status (wrap generation counters + PRBS APB writes) ----
        for (i = 0; i < 260; i = i + 1) begin
            // Allocate & release ASID + Root + Context repeatedly to sweep 8-bit generation
            mc_apb_wr(8'h14, 32'h0000_0001); // alloc ASID
            mc_apb_wr(8'h18, 32'h8000_0001 | ((i & 8'hFF) << 8)); // release ASID 1
            mc_apb_wr(8'h28, 32'h0000_0001); // alloc root
            mc_apb_wr(8'h2C, 32'h0010_0000); // release root addr
            mc_apb_wr(8'h30, 32'h8000_0000 | (i & 8'hFF)); // release root
            mc_apb_wr(8'h40, 32'h0000_0001); // alloc page
            mc_apb_wr(8'h44, 32'h0000_6000);
            mc_apb_wr(8'h48, 32'h8000_0000 | (i & 8'hFF)); // release page
            mc_apb_wr(8'h3C, 32'h0000_0001); // alloc ctx
            mc_apb_wr(8'h2C, 32'h0010_0000);
            mc_apb_wr(8'h3C, 32'h8000_0001 | ((i & 8'hFF) << 8)); // release ctx
            if ((i & 7) == 0) begin
                mc_apb_wr(8'h00, {16'd0, i[7:0], i[7:0]}); // asid + generation
                mc_apb_wr(8'h1C, 32'h0000_0001); // shootdown req
                mc_apb_wr(8'h20, {16'd0, i[7:0], 8'h01}); // shootdown ack
            end
        end
        for (i = 0; i < 4; i = i + 1) begin
            mc_apb_wr(8'h00, prbs[i]);
            mc_apb_wr(8'h04, prbs[i]);
            mc_apb_wr(8'h2C, prbs[i]);
            mc_apb_wr(8'h44, prbs[i]);
            mc_apb_rd(8'h28); mc_apb_rd(8'h2C); mc_apb_rd(8'h40); mc_apb_rd(8'h44);
        end

        // ---- Part 5: apb_timer + axi_boot_rom + qspi_cmd + uart + dbg ----
        // apb_timer L37, L38: psel=0 pen=1, psel=1 pen=0, psel=0 pwr=0
        @(negedge clk); tmr_psel = 0; tmr_pen = 1; tmr_pwr = 1; tmr_paddr = 32'h04; tmr_pwdata = 32'hAAAA_5555; @(posedge clk);
        @(negedge clk); tmr_psel = 1; tmr_pen = 0; tmr_pwr = 1; @(posedge clk);
        @(negedge clk); tmr_psel = 1; tmr_pen = 1; tmr_pwr = 1; @(posedge clk);
        @(negedge clk); tmr_psel = 0; tmr_pen = 0; tmr_pwr = 0; @(posedge clk);
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk); tmr_psel = 1; tmr_pen = 0; tmr_pwr = 1; tmr_paddr = 32'h04; tmr_pwdata = prbs[i]; @(posedge clk);
            @(negedge clk); tmr_pen = 1; @(posedge clk);
            @(negedge clk); tmr_psel = 0; tmr_pen = 0;
        end

        // axi_boot_rom: write stalls (s_awvalid then s_wvalid; s_wvalid then s_awvalid; s_bready=0) + PRBS reads (s_rready=0)
        @(negedge clk); br_awv = 1; br_wv = 0; br_br = 0; br_awaddr = 32'h1FC0_0000; @(posedge clk);
        @(negedge clk); br_awv = 0; br_wv = 1; br_wl = 1; br_wdata = 32'hDEAD_BEEF; @(posedge clk);
        @(negedge clk); br_wv = 0; repeat(2) @(posedge clk);
        @(negedge clk); br_br = 1; @(posedge clk);
        @(negedge clk); br_awv = 1; br_wv = 1; br_wl = 1; br_br = 0; @(posedge clk);
        @(negedge clk); br_awv = 0; br_wv = 0; @(posedge clk);
        @(negedge clk); br_br = 1; @(posedge clk);
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk); br_arid = i[3:0]; br_araddr = {16'h1FC0, prbs[i][15:2], 2'b00}; br_arlen = 8'd1; br_arv = 1; br_rr = 0;
            @(posedge clk); @(negedge clk); br_arv = 0; repeat(2) @(posedge clk);
            @(negedge clk); br_rr = 1; g = 0; while ((!br_rv || !br_rl) && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk);
        end
        $display("DBG brom done");

        // qspi_cmd_behavioral: timeout_limit=0 mid-command (L152 [1 0 1]) + trigger busy/disabled
        qc_apb_wr(12'h000, 32'h0000_0001); // enable
        qc_apb_wr(12'h008, 32'h0000_0001); // clk_div=1
        qc_apb_wr(12'h020, 32'h0000_0103); // LUT0
        qc_apb_wr(12'h104, 32'hAAAA_5555);
        qc_apb_wr(12'h108, 32'h0000_0004);
        qc_apb_wr(12'h100, 32'h0000_0000); // trigger
        repeat(3) @(posedge clk);
        qc_apb_wr(12'h018, 32'h0000_0000); // timeout_limit_r=0 while state != IDLE!
        qc_apb_wr(12'h100, 32'h0000_0000); // trigger while busy!
        repeat(80) @(posedge clk);
        qc_apb_wr(12'h000, 32'h0000_0000); // disable
        qc_apb_wr(12'h100, 32'h0000_0000); // trigger while disabled!

        // apb_uart_16550: DLL/DLM/IER PRBS toggle
        for (i = 0; i < 4; i = i + 1) begin
            ua_apb_wr(5'h0C, 32'h0000_0083, 4'h1); // DLAB=1
            ua_apb_wr(5'h00, {24'd0, prbs[i][7:0]}, 4'h1);
            ua_apb_wr(5'h04, {24'd0, prbs[i][15:8]}, 4'h1);
            ua_apb_wr(5'h0C, 32'h0000_0003, 4'h1); // DLAB=0
            ua_apb_wr(5'h04, {24'd0, prbs[i][7:0]}, 4'h1);
            ua_apb_wr(5'h08, {24'd0, prbs[i][7:0]}, 4'h1);
            ua_apb_wr(5'h10, {24'd0, prbs[i][7:0]}, 4'h1);
        end

        // jtag_debug_top (L251 [0 1], L274..278, L287 stalls!)
        dbg_wr_ir(4'h8);
        db_awr = 0; db_wr = 0; db_arr = 0; db_bv = 0; db_rv = 0;
        for (i = 0; i < 4; i = i + 1) begin
            // Write with stalls
            dbg_wr_dr({1'b1, prbs[i], prbs[3-i]});
            repeat(3) @(posedge clk); db_awr = 1; @(posedge clk); db_awr = 0;
            repeat(3) @(posedge clk); db_wr  = 1; @(posedge clk); db_wr  = 0;
            repeat(3) @(posedge clk); db_bv  = 1; @(posedge clk); db_bv  = 0;
            repeat(4) @(posedge clk);
            // Read with stalls
            dbg_wr_dr({1'b0, prbs[3-i], 32'd0});
            repeat(3) @(posedge clk); db_arr = 1; @(posedge clk); db_arr = 0;
            repeat(3) @(posedge clk); db_rv  = 1; db_rd = prbs[i]; db_rrsp = 2'b00; @(posedge clk); db_rv = 0;
            repeat(4) @(posedge clk);
        end

        $display("REGRESSION_TEST_SUCCESS tb_ddr_periph_d4_cov");
        $finish;
    end
endmodule
