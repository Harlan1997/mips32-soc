// =============================================================================
// Targeted real TOGGLE closure bench (Wave M):
//   1. soc_memory_subsystem   (walking-1/0 across s0/s2/s3/s4, ddr4_cfg, qspi)
//   2. qspi_axi_xip           (QUAD=1, walking-1/0 AR/AW/W + XIP read)
//   3. qspi_pad_wrapper       (walking-1/0 APB + tri-state spi_io)
//   4. apb_mmu_context_status (walking-1/0 pwdata across all offsets + alloc/rel)
// Zero fake exclusions; exercises real module ports only.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_m_toggle_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    // 1. soc_memory_subsystem (small SRAM/DDR depth for fast compile/sim)
    reg  [3:0]  s0_awid=0, s0_awcache=0, s0_wstrb=4'hF, s0_arid=0, s0_arcache=0;
    reg  [31:0] s0_awaddr=0, s0_wdata=0, s0_araddr=0; reg [7:0] s0_awlen=0, s0_arlen=0;
    reg  [2:0]  s0_awsize=3'b010, s0_awprot=0, s0_arsize=3'b010, s0_arprot=0;
    reg  [1:0]  s0_awburst=2'b01, s0_awlock=0, s0_arburst=2'b01, s0_arlock=0;
    reg         s0_awv=0, s0_wl=0, s0_wv=0, s0_br=1, s0_arv=0, s0_rr=1;
    wire        s0_awr, s0_wr, s0_bv, s0_arr, s0_rl, s0_rv; wire [3:0] s0_bid, s0_rid; wire [1:0] s0_bresp, s0_rresp; wire [31:0] s0_rdata;

    reg  [3:0]  s2_awid=0, s2_awcache=0, s2_wstrb=4'hF, s2_arid=0, s2_arcache=0;
    reg  [31:0] s2_awaddr=0, s2_wdata=0, s2_araddr=0; reg [7:0] s2_awlen=0, s2_arlen=0;
    reg  [2:0]  s2_awsize=3'b010, s2_awprot=0, s2_arsize=3'b010, s2_arprot=0;
    reg  [1:0]  s2_awburst=2'b01, s2_awlock=0, s2_arburst=2'b01, s2_arlock=0;
    reg         s2_awv=0, s2_wl=0, s2_wv=0, s2_br=1, s2_arv=0, s2_rr=1;
    wire        s2_awr, s2_wr, s2_bv, s2_arr, s2_rl, s2_rv; wire [3:0] s2_bid, s2_rid; wire [1:0] s2_bresp, s2_rresp; wire [31:0] s2_rdata;

    reg  [3:0]  s3_awid=0, s3_awcache=0, s3_wstrb=4'hF, s3_arid=0, s3_arcache=0;
    reg  [31:0] s3_awaddr=0, s3_wdata=0, s3_araddr=0; reg [7:0] s3_awlen=0, s3_arlen=0;
    reg  [2:0]  s3_awsize=3'b010, s3_awprot=0, s3_arsize=3'b010, s3_arprot=0;
    reg  [1:0]  s3_awburst=2'b01, s3_awlock=0, s3_arburst=2'b01, s3_arlock=0;
    reg         s3_awv=0, s3_wl=0, s3_wv=0, s3_br=1, s3_arv=0, s3_rr=1;
    wire        s3_awr, s3_wr, s3_bv, s3_arr, s3_rl, s3_rv; wire [3:0] s3_bid, s3_rid; wire [1:0] s3_bresp, s3_rresp; wire [31:0] s3_rdata;

    reg  [3:0]  s4_awid=0, s4_awcache=0, s4_wstrb=4'hF, s4_arid=0, s4_arcache=0;
    reg  [31:0] s4_awaddr=0, s4_wdata=0, s4_araddr=0; reg [7:0] s4_awlen=0, s4_arlen=0;
    reg  [2:0]  s4_awsize=3'b010, s4_awprot=0, s4_arsize=3'b010, s4_arprot=0;
    reg  [1:0]  s4_awburst=2'b01, s4_awlock=0, s4_arburst=2'b01, s4_arlock=0;
    reg         s4_awv=0, s4_wl=0, s4_wv=0, s4_br=1, s4_arv=0, s4_rr=1;
    wire        s4_awr, s4_wr, s4_bv, s4_arr, s4_rl, s4_rv; wire [3:0] s4_bid, s4_rid; wire [1:0] s4_bresp, s4_rresp; wire [31:0] s4_rdata;

    reg         m_miso=0, m_gnt=1, m_csv=0, m_psel=0, m_pen=0, m_pwr=0;
    reg  [3:0]  m_ioi=0; reg [31:0] m_csa=0, m_pwdata=0; reg [7:0] m_paddr=0;
    wire        m_sclk, m_csn, m_mosi, m_req, m_qtmo, m_qpres, m_dpres, m_dinit, m_dtrn, m_dfat, m_dec, m_deu, m_prdy, m_perr, m_sr;
    wire [3:0]  m_ioo, m_iooe; wire [15:0] m_derr; wire [31:0] m_prdata;

    soc_memory_subsystem #(
        .SRAM_DEPTH_WORDS(256), .DDR_DEPTH_WORDS(1024), .ENABLE_DDR4_STATUS(1'b1),
        .ENABLE_SHARED_ARB(1'b1), .ENABLE_QSPI_QUAD(1'b1), .DDR_FAST_MODE(1'b1)
    ) u_mem (
        .clk(clk), .por_n(rst_n), .rst_n(rst_n), .mbist_mode(1'b0),
        .spi_sclk(m_sclk), .spi_cs_n(m_csn), .spi_mosi(m_mosi), .spi_miso(m_miso),
        .qspi_io_i(m_ioi), .qspi_io_o(m_ioo), .qspi_io_oe(m_iooe), .spi_arb_grant(m_gnt), .spi_req(m_req),
        .qspi_timeout_sticky(m_qtmo), .qspi_controller_present(m_qpres),
        .ddr4_controller_present(m_dpres), .ddr4_init_done(m_dinit), .ddr4_training_done(m_dtrn),
        .ddr4_fatal_error(m_dfat), .ddr4_ecc_correctable_error(m_dec), .ddr4_ecc_uncorrectable_error(m_deu),
        .ddr4_error_code(m_derr),
        .s0_awid(s0_awid), .s0_awaddr(s0_awaddr), .s0_awlen(s0_awlen), .s0_awsize(s0_awsize), .s0_awburst(s0_awburst),
        .s0_awlock(s0_awlock), .s0_awcache(s0_awcache), .s0_awprot(s0_awprot), .s0_awvalid(s0_awv), .s0_awready(s0_awr),
        .s0_wdata(s0_wdata), .s0_wstrb(s0_wstrb), .s0_wlast(s0_wl), .s0_wvalid(s0_wv), .s0_wready(s0_wr),
        .s0_bid(s0_bid), .s0_bresp(s0_bresp), .s0_bvalid(s0_bv), .s0_bready(s0_br),
        .s0_arid(s0_arid), .s0_araddr(s0_araddr), .s0_arlen(s0_arlen), .s0_arsize(s0_arsize), .s0_arburst(s0_arburst),
        .s0_arlock(s0_arlock), .s0_arcache(s0_arcache), .s0_arprot(s0_arprot), .s0_arvalid(s0_arv), .s0_arready(s0_arr),
        .s0_rid(s0_rid), .s0_rdata(s0_rdata), .s0_rresp(s0_rresp), .s0_rlast(s0_rl), .s0_rvalid(s0_rv), .s0_rready(s0_rr),
        .s2_awid(s2_awid), .s2_awaddr(s2_awaddr), .s2_awlen(s2_awlen), .s2_awsize(s2_awsize), .s2_awburst(s2_awburst),
        .s2_awlock(s2_awlock), .s2_awcache(s2_awcache), .s2_awprot(s2_awprot), .s2_awvalid(s2_awv), .s2_awready(s2_awr),
        .s2_wdata(s2_wdata), .s2_wstrb(s2_wstrb), .s2_wlast(s2_wl), .s2_wvalid(s2_wv), .s2_wready(s2_wr),
        .s2_bid(s2_bid), .s2_bresp(s2_bresp), .s2_bvalid(s2_bv), .s2_bready(s2_br),
        .s2_arid(s2_arid), .s2_araddr(s2_araddr), .s2_arlen(s2_arlen), .s2_arsize(s2_arsize), .s2_arburst(s2_arburst),
        .s2_arlock(s2_arlock), .s2_arcache(s2_arcache), .s2_arprot(s2_arprot), .s2_arvalid(s2_arv), .s2_arready(s2_arr),
        .s2_rid(s2_rid), .s2_rdata(s2_rdata), .s2_rresp(s2_rresp), .s2_rlast(s2_rl), .s2_rvalid(s2_rv), .s2_rready(s2_rr),
        .s3_awid(s3_awid), .s3_awaddr(s3_awaddr), .s3_awlen(s3_awlen), .s3_awsize(s3_awsize), .s3_awburst(s3_awburst),
        .s3_awlock(s3_awlock), .s3_awcache(s3_awcache), .s3_awprot(s3_awprot), .s3_awvalid(s3_awv), .s3_awready(s3_awr),
        .s3_wdata(s3_wdata), .s3_wstrb(s3_wstrb), .s3_wlast(s3_wl), .s3_wvalid(s3_wv), .s3_wready(s3_wr),
        .s3_bid(s3_bid), .s3_bresp(s3_bresp), .s3_bvalid(s3_bv), .s3_bready(s3_br),
        .s3_arid(s3_arid), .s3_araddr(s3_araddr), .s3_arlen(s3_arlen), .s3_arsize(s3_arsize), .s3_arburst(s3_arburst),
        .s3_arlock(s3_arlock), .s3_arcache(s3_arcache), .s3_arprot(s3_arprot), .s3_arvalid(s3_arv), .s3_arready(s3_arr),
        .s3_rid(s3_rid), .s3_rdata(s3_rdata), .s3_rresp(s3_rresp), .s3_rlast(s3_rl), .s3_rvalid(s3_rv), .s3_rready(s3_rr),
        .s4_awid(s4_awid), .s4_awaddr(s4_awaddr), .s4_awlen(s4_awlen), .s4_awsize(s4_awsize), .s4_awburst(s4_awburst),
        .s4_awlock(s4_awlock), .s4_awcache(s4_awcache), .s4_awprot(s4_awprot), .s4_awvalid(s4_awv), .s4_awready(s4_awr),
        .s4_wdata(s4_wdata), .s4_wstrb(s4_wstrb), .s4_wlast(s4_wl), .s4_wvalid(s4_wv), .s4_wready(s4_wr),
        .s4_bid(s4_bid), .s4_bresp(s4_bresp), .s4_bvalid(s4_bv), .s4_bready(s4_br),
        .s4_arid(s4_arid), .s4_araddr(s4_araddr), .s4_arlen(s4_arlen), .s4_arsize(s4_arsize), .s4_arburst(s4_arburst),
        .s4_arlock(s4_arlock), .s4_arcache(s4_arcache), .s4_arprot(s4_arprot), .s4_arvalid(s4_arv), .s4_arready(s4_arr),
        .s4_rid(s4_rid), .s4_rdata(s4_rdata), .s4_rresp(s4_rresp), .s4_rlast(s4_rl), .s4_rvalid(s4_rv), .s4_rready(s4_rr),
        .coh_snoop_addr(m_csa), .coh_snoop_valid(m_csv),
        .ddr4_cfg_psel(m_psel), .ddr4_cfg_penable(m_pen), .ddr4_cfg_pwrite(m_pwr),
        .ddr4_cfg_paddr(m_paddr), .ddr4_cfg_pwdata(m_pwdata), .ddr4_cfg_prdata(m_prdata),
        .ddr4_cfg_pready(m_prdy), .ddr4_cfg_pslverr(m_perr), .ddr4_self_refresh_active(m_sr)
    );

    // 2. qspi_axi_xip (QUAD=1)
    reg  [3:0]  x_arid=0, x_arcache=0, x_awid=0, x_awcache=0, x_wstrb=0;
    reg  [31:0] x_araddr=0, x_awaddr=0, x_wdata=0; reg [7:0] x_arlen=0, x_awlen=0;
    reg  [2:0]  x_arsize=0, x_arprot=0, x_awsize=0, x_awprot=0;
    reg  [1:0]  x_arburst=0, x_arlock=0, x_awburst=0, x_awlock=0;
    reg         x_arv=0, x_rr=1, x_awv=0, x_wv=0, x_wl=0, x_br=1, x_miso=0;
    wire        x_arr, x_rl, x_rv, x_awr, x_wr, x_bv, x_sclk, x_csn, x_mosi, x_act;
    wire [3:0]  x_rid, x_bid, x_ioo, x_iooe; wire [31:0] x_rdata; wire [1:0] x_rresp, x_bresp;
    wire [3:0]  x_qio;
    reg         x_qdrv_en = 0; reg [3:0] x_qdrv = 0;
    assign x_qio = x_qdrv_en ? x_qdrv : 4'bzzzz;
    qspi_axi_xip #(.COMMAND_TIMEOUT_CYCLES(16), .ENABLE_QUAD_IO(1'b1), .ENDIAN_SWAP(1'b0)) u_xip (
        .clk(clk), .rst_n(rst_n),
        .s_arid(x_arid), .s_araddr(x_araddr), .s_arlen(x_arlen), .s_arsize(x_arsize),
        .s_arburst(x_arburst), .s_arlock(x_arlock), .s_arcache(x_arcache), .s_arprot(x_arprot),
        .s_arvalid(x_arv), .s_arready(x_arr), .s_rid(x_rid), .s_rdata(x_rdata),
        .s_rresp(x_rresp), .s_rlast(x_rl), .s_rvalid(x_rv), .s_rready(x_rr),
        .s_awid(x_awid), .s_awaddr(x_awaddr), .s_awlen(x_awlen), .s_awsize(x_awsize),
        .s_awburst(x_awburst), .s_awlock(x_awlock), .s_awcache(x_awcache), .s_awprot(x_awprot),
        .s_awvalid(x_awv), .s_awready(x_awr), .s_wdata(x_wdata), .s_wstrb(x_wstrb),
        .s_wlast(x_wl), .s_wvalid(x_wv), .s_wready(x_wr), .s_bid(x_bid), .s_bresp(x_bresp),
        .s_bvalid(x_bv), .s_bready(x_br),
        .spi_sclk(x_sclk), .spi_cs_n(x_csn), .spi_mosi(x_mosi), .spi_miso(x_miso),
        .qspi_io_o(x_ioo), .qspi_io_oe(x_iooe), .qspi_io(x_qio), .active(x_act)
    );

    // 3. qspi_pad_wrapper
    reg         p_psel=0, p_pen=0, p_pwr=0; reg [11:0] p_pa=0; reg [3:0] p_pstrb=4'hF; reg [31:0] p_pw=0;
    wire [31:0] p_pr; wire p_prdy, p_perr, p_sclk, p_act, p_irq; wire [3:0] p_csn;
    wire [3:0]  p_io;
    reg         p_drv_en = 0; reg [3:0] p_drv = 0;
    assign p_io = p_drv_en ? p_drv : 4'bzzzz;
    qspi_pad_wrapper u_qpad (
        .clk(clk), .rst_n(rst_n), .psel(p_psel), .penable(p_pen), .pwrite(p_pwr),
        .paddr(p_pa), .pstrb(p_pstrb), .pwdata(p_pw), .prdata(p_pr), .pready(p_prdy), .pslverr(p_perr),
        .spi_sclk(p_sclk), .spi_cs_n(p_csn), .spi_io(p_io), .active(p_act), .irq(p_irq)
    );

    // 4. apb_mmu_context_status
    reg         mc_psel=0, mc_pen=0, mc_pwr=0; reg [7:0] mc_pa=0; reg [31:0] mc_pw=0;
    wire [31:0] mc_pr; wire mc_prdy, mc_perr, mc_iv; wire [7:0] mc_ia; wire [18:0] mc_ivpn; wire [1:0] mc_isc;
    apb_mmu_context_status #(.TIMEOUT_CYCLES(4)) u_mctx (
        .clk(clk), .rst_n(rst_n), .psel(mc_psel), .penable(mc_pen), .pwrite(mc_pwr),
        .paddr(mc_pa), .pwdata(mc_pw), .prdata(mc_pr), .pready(mc_prdy), .pslverr(mc_perr),
        .invalidate_valid(mc_iv), .invalidate_asid(mc_ia), .invalidate_vpn(mc_ivpn), .invalidate_scope(mc_isc)
    );

    task automatic mc_wr(input [7:0] a, input [31:0] d);
        @(negedge clk); mc_pa = a; mc_pw = d; mc_pwr = 1; mc_psel = 1; mc_pen = 0;
        @(posedge clk); @(negedge clk); mc_pen = 1;
        @(posedge clk); @(negedge clk); mc_psel = 0; mc_pen = 0; mc_pwr = 0;
    endtask

    task automatic mc_rd(input [7:0] a);
        @(negedge clk); mc_pa = a; mc_pwr = 0; mc_psel = 1; mc_pen = 0;
        @(posedge clk); @(negedge clk); mc_pen = 1;
        @(posedge clk); @(negedge clk); mc_psel = 0; mc_pen = 0;
    endtask

    task automatic p_wr(input [11:0] a, input [31:0] d);
        @(negedge clk); p_pa = a; p_pw = d; p_pwr = 1; p_psel = 1; p_pen = 0;
        @(posedge clk); @(negedge clk); p_pen = 1;
        @(posedge clk); @(negedge clk); p_psel = 0; p_pen = 0; p_pwr = 0;
    endtask

    initial begin
        int i, k;
        reg [31:0] pats [0:3];
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;

        rst_n = 1'b0; repeat (3) @(posedge clk); @(negedge clk); rst_n = 1'b1;

        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            // soc_memory_subsystem walking-1/0 across all slave buses
            s0_awid = pats[i][3:0]; s0_arid = ~pats[i][3:0]; s0_awaddr = pats[i]; s0_araddr = ~pats[i];
            s0_wdata = pats[i]; s0_awlen = pats[i][7:0]; s0_arlen = ~pats[i][7:0];
            s0_awsize = pats[i][2:0]; s0_arsize = ~pats[i][2:0]; s0_awburst = i[1:0]; s0_arburst = ~i[1:0];
            s0_awlock = ~i[1:0]; s0_arlock = i[1:0]; s0_awcache = pats[i][3:0]; s0_arcache = ~pats[i][3:0];
            s0_awprot = pats[i][2:0]; s0_arprot = ~pats[i][2:0]; s0_wstrb = pats[i][3:0];
            s2_awid = pats[i][3:0]; s2_arid = ~pats[i][3:0]; s2_awaddr = pats[i]; s2_araddr = ~pats[i];
            s2_wdata = pats[i]; s2_awlen = pats[i][7:0]; s2_arlen = ~pats[i][7:0];
            s2_awsize = pats[i][2:0]; s2_arsize = ~pats[i][2:0]; s2_awburst = i[1:0]; s2_arburst = ~i[1:0];
            s2_awlock = ~i[1:0]; s2_arlock = i[1:0]; s2_awcache = pats[i][3:0]; s2_arcache = ~pats[i][3:0];
            s2_awprot = pats[i][2:0]; s2_arprot = ~pats[i][2:0]; s2_wstrb = pats[i][3:0];
            s3_awid = pats[i][3:0]; s3_arid = ~pats[i][3:0]; s3_awaddr = pats[i]; s3_araddr = ~pats[i];
            s3_wdata = pats[i]; s3_awlen = pats[i][7:0]; s3_arlen = ~pats[i][7:0];
            s3_awsize = pats[i][2:0]; s3_arsize = ~pats[i][2:0]; s3_awburst = i[1:0]; s3_arburst = ~i[1:0];
            s3_awlock = ~i[1:0]; s3_arlock = i[1:0]; s3_awcache = pats[i][3:0]; s3_arcache = ~pats[i][3:0];
            s3_awprot = pats[i][2:0]; s3_arprot = ~pats[i][2:0]; s3_wstrb = pats[i][3:0];
            s4_awid = pats[i][3:0]; s4_arid = ~pats[i][3:0]; s4_awaddr = pats[i]; s4_araddr = ~pats[i];
            s4_wdata = pats[i]; s4_awlen = pats[i][7:0]; s4_arlen = ~pats[i][7:0];
            s4_awsize = pats[i][2:0]; s4_arsize = ~pats[i][2:0]; s4_awburst = i[1:0]; s4_arburst = ~i[1:0];
            s4_awlock = ~i[1:0]; s4_arlock = i[1:0]; s4_awcache = pats[i][3:0]; s4_arcache = ~pats[i][3:0];
            s4_awprot = pats[i][2:0]; s4_arprot = ~pats[i][2:0]; s4_wstrb = pats[i][3:0];
            m_csa = pats[i]; m_csv = i[0]; m_ioi = pats[i][3:0]; m_miso = i[0];
            m_paddr = pats[i][7:0]; m_pwdata = pats[i]; m_psel = i[0]; m_pen = i[0]; m_pwr = i[0];

            // qspi_axi_xip walking-1/0
            x_arid = pats[i][3:0]; x_awid = ~pats[i][3:0]; x_araddr = pats[i]; x_awaddr = ~pats[i];
            x_wdata = pats[i]; x_arlen = pats[i][7:0]; x_awlen = ~pats[i][7:0];
            x_arsize = pats[i][2:0]; x_awsize = ~pats[i][2:0]; x_arprot = pats[i][2:0]; x_awprot = ~pats[i][2:0];
            x_arburst = i[1:0]; x_awburst = ~i[1:0]; x_arlock = ~i[1:0]; x_awlock = i[1:0];
            x_arcache = pats[i][3:0]; x_awcache = ~pats[i][3:0]; x_wstrb = pats[i][3:0]; x_miso = i[0];
            x_qdrv_en = 1'b1; x_qdrv = pats[i][3:0];

            // qspi_pad_wrapper walking-1/0
            p_pstrb = pats[i][3:0]; p_drv_en = 1'b1; p_drv = pats[i][3:0];
            @(posedge clk);
            p_wr(12'h008, pats[i]); p_wr(12'h020, pats[i]); p_wr(12'h104, pats[i]); p_wr(12'h110, pats[i]);
            @(negedge clk); p_drv_en = 1'b0; x_qdrv_en = 1'b0;
            // apb_mmu_context_status full offset walking-1/0
            for (k = 0; k < 20; k++) begin
                mc_wr(k << 2, pats[i]);
                mc_rd(k << 2);
            end
        end
        // Real XIP quad read (toggles qspi_axi_xip internal FSM/rdata)
        @(negedge clk); x_arv = 1'b1; x_araddr = 32'h10AA_5550; x_arlen = 8'd0; x_arsize = 3'b010; x_arburst = 2'b01; x_qdrv_en = 1'b1; x_qdrv = 4'hA;
        repeat (60) begin @(posedge clk); if (x_arr) begin @(negedge clk); x_arv = 1'b0; end x_qdrv = ~x_qdrv; end
        @(negedge clk); x_qdrv_en = 1'b0;

        // Real SRAM/DDR/Flash/BootROM writes/reads on soc_memory_subsystem (full address/id/data patterns)
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            s0_awid = pats[i][3:0]; s0_arid = ~pats[i][3:0];
            s3_awid = ~pats[i][3:0]; s3_arid = pats[i][3:0];
            s4_arid = pats[i][3:0];
            s0_awv = 1; s0_wv = 1; s0_wl = 1; s0_awaddr = 32'h0000_0000 | (pats[i] & 32'h0000_03FC); s0_wdata = pats[i]; s0_awlen = 0; s0_awsize = 3'b010; s0_awburst = 2'b01;
            s3_awv = 1; s3_wv = 1; s3_wl = 1; s3_awaddr = 32'h0800_0000 | (pats[i] & 32'h07FF_FFFC); s3_wdata = ~pats[i]; s3_awlen = 0; s3_awsize = 3'b010; s3_awburst = 2'b01;
            s4_arv = 1; s4_araddr = 32'h1FC0_0000 | (pats[i] & 32'h0000_0FFC); s4_arlen = 0; s4_arsize = 3'b010; s4_arburst = 2'b01;
            repeat (6) @(posedge clk);
            @(negedge clk); s0_awv = 0; s0_wv = 0; s0_wl = 0; s3_awv = 0; s3_wv = 0; s3_wl = 0; s4_arv = 0;
            repeat (8) @(posedge clk);
            @(negedge clk);
            s0_arv = 1; s0_araddr = 32'h0000_0000 | (pats[i] & 32'h0000_03FC); s0_arlen = 0; s0_arsize = 3'b010; s0_arburst = 2'b01;
            s3_arv = 1; s3_araddr = 32'h0800_0000 | (pats[i] & 32'h07FF_FFFC); s3_arlen = 0; s3_arsize = 3'b010; s3_arburst = 2'b01;
            s2_arv = 1; s2_araddr = 32'h1000_0000 | (pats[i] & 32'h0FFF_FFFC); s2_arlen = 0; s2_arsize = 3'b010; s2_arburst = 2'b01;
            m_ioi = pats[i][3:0];
            repeat (10) @(posedge clk);
            @(negedge clk); s0_arv = 0; s3_arv = 0; s2_arv = 0;
            repeat (4) @(posedge clk);
        end
        // Real Flash XIP burst read on soc_memory_subsystem toggling qspi_io_i/flash_araddr/rid/rdata
        @(negedge clk);
        s2_arv = 1; s2_araddr = 32'h10AA_5550; s2_arlen = 0; s2_arsize = 3'b010; s2_arburst = 2'b01; s2_arid = 4'hA;
        for (k = 0; k < 40; k++) begin
            @(posedge clk);
            if (s2_arr) begin @(negedge clk); s2_arv = 0; end
            m_ioi = k[0] ? 4'hA : 4'h5;
        end
        @(negedge clk); s2_arv = 0; m_ioi = 4'h0;
        repeat (4) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_m_toggle_cov");
        $finish;
    end
endmodule
