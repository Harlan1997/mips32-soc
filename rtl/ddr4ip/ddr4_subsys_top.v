//==============================================================================
// Module  : ddr4_subsys_top
// Project : Commercial ASIC DDR4 IP (TSMC N28)
// Purpose : Top-Level DDR4 Controller + Digital PHY Subsystem IP
//           - Multi-port AXI4 Slave (1..4 ports, QoS, RMW ECC, FR-FCFS)
//           - APB3 CSR Slave (0x000-0x1FF Controller, 0x200-0x3FF PHY)
//           - Internal DFI 4.0 (1:4) interface between Controller and PHY
//           - External DDR4 x32/x40/x64/x72, 1..2 Rank Pin Interface
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
`timescale 1ns/1ps

module ddr4_subsys_top #(
    parameter NUM_PORTS        = 2,
    parameter AXI_ID_W         = 4,
    parameter AXI_ADDR_W       = 32,
    parameter AXI_DATA_W       = 64,
    parameter DQ_WIDTH         = 32,
    parameter ECC_ENABLE       = 1,
    parameter PHY_DQ_W         = DQ_WIDTH + ((ECC_ENABLE != 0) ? 8 : 0),
    parameter PHY_DM_W         = PHY_DQ_W / 8,
    parameter NUM_RANKS        = 1,
    parameter BG_WIDTH         = 2,
    parameter BA_WIDTH         = 2,
    parameter ROW_WIDTH        = 16,
    parameter COL_WIDTH        = 10,
    parameter CMD_Q_DEPTH      = 8,
    // Simulation/IO Macro calibration targets (ignored in synthesis)
    parameter SIM_PLL_LOCK_CYC = 16,
    parameter SIM_ZQ_CAL_CYC   = 12,
    parameter SIM_DLL_LOCK_CYC = 8,
    parameter SIM_WLVL_TARGET  = 8'd10,
    parameter SIM_GATE_TARGET  = 8'd12,
    parameter SIM_RDEYE_CENTER = 8'd14,
    parameter SIM_WREYE_CENTER = 8'd15,
    parameter SIM_EYE_HALF_W   = 8'd5,
    parameter SIM_VREF_CENTER  = 7'd36,
    parameter SIM_VREF_HALF_W  = 7'd16
) (
    input  wire                                  dfi_clk,
    input  wire                                  dfi_rst_n,

    // Commercial ASIC DFT Scan / Reset Collar
    input  wire                                  dft_scan_mode,
    input  wire                                  dft_scan_en,
    input  wire                                  dft_rst_n,

    // Unified APB3 CSR Slave Interface (0x000-0x1FF Ctrl, 0x200-0x3FF PHY)
    input  wire                                  psel,
    input  wire                                  penable,
    input  wire                                  pwrite,
    input  wire [11:0]                           paddr,
    input  wire [31:0]                           pwdata,
    output wire [31:0]                           prdata,
    output wire                                  pready,
    output wire                                  pslverr,

    // Interrupt Outputs
    output wire                                  irq,
    output wire                                  irq_ecc_corr,
    output wire                                  irq_ecc_uncorr,

    // Multi-Port AXI4 Slave Interface (packed buses)
    input  wire [NUM_PORTS*AXI_ID_W-1:0]         s_axi_awid,
    input  wire [NUM_PORTS*AXI_ADDR_W-1:0]       s_axi_awaddr,
    input  wire [NUM_PORTS*8-1:0]                s_axi_awlen,
    input  wire [NUM_PORTS*3-1:0]                s_axi_awsize,
    input  wire [NUM_PORTS*2-1:0]                s_axi_awburst,
    input  wire [NUM_PORTS*4-1:0]                s_axi_awqos,
    input  wire [NUM_PORTS-1:0]                  s_axi_awvalid,
    output wire [NUM_PORTS-1:0]                  s_axi_awready,

    input  wire [NUM_PORTS*AXI_DATA_W-1:0]       s_axi_wdata,
    input  wire [NUM_PORTS*(AXI_DATA_W/8)-1:0]   s_axi_wstrb,
    input  wire [NUM_PORTS-1:0]                  s_axi_wlast,
    input  wire [NUM_PORTS-1:0]                  s_axi_wvalid,
    output wire [NUM_PORTS-1:0]                  s_axi_wready,

    output wire [NUM_PORTS*AXI_ID_W-1:0]         s_axi_bid,
    output wire [NUM_PORTS*2-1:0]                s_axi_bresp,
    output wire [NUM_PORTS-1:0]                  s_axi_bvalid,
    input  wire [NUM_PORTS-1:0]                  s_axi_bready,

    input  wire [NUM_PORTS*AXI_ID_W-1:0]         s_axi_arid,
    input  wire [NUM_PORTS*AXI_ADDR_W-1:0]       s_axi_araddr,
    input  wire [NUM_PORTS*8-1:0]                s_axi_arlen,
    input  wire [NUM_PORTS*3-1:0]                s_axi_arsize,
    input  wire [NUM_PORTS*2-1:0]                s_axi_arburst,
    input  wire [NUM_PORTS*4-1:0]                s_axi_arqos,
    input  wire [NUM_PORTS-1:0]                  s_axi_arvalid,
    output wire [NUM_PORTS-1:0]                  s_axi_arready,

    output wire [NUM_PORTS*AXI_ID_W-1:0]         s_axi_rid,
    output wire [NUM_PORTS*AXI_DATA_W-1:0]       s_axi_rdata,
    output wire [NUM_PORTS*2-1:0]                s_axi_rresp,
    output wire [NUM_PORTS-1:0]                  s_axi_rlast,
    output wire [NUM_PORTS-1:0]                  s_axi_rvalid,
    input  wire [NUM_PORTS-1:0]                  s_axi_rready,

    // DDR4 DRAM Pin Interface
    output wire [NUM_RANKS-1:0]                  ddr_ck_t,
    output wire [NUM_RANKS-1:0]                  ddr_ck_c,
    output wire [NUM_RANKS-1:0]                  ddr_cke,
    output wire [NUM_RANKS-1:0]                  ddr_cs_n,
    output wire                                  ddr_act_n,
    output wire [16:0]                           ddr_addr,
    output wire [BA_WIDTH-1:0]                   ddr_ba,
    output wire [BG_WIDTH-1:0]                   ddr_bg,
    output wire [NUM_RANKS-1:0]                  ddr_odt,
    output wire                                  ddr_reset_n,
    output wire                                  ddr_par,
    input  wire                                  ddr_alert_n,
    inout  wire [PHY_DM_W-1:0]                   ddr_dm_n,
    inout  wire [PHY_DQ_W-1:0]                   ddr_dq,
    inout  wire [PHY_DM_W-1:0]                   ddr_dqs_t,
    inout  wire [PHY_DM_W-1:0]                   ddr_dqs_c
);

    //--------------------------------------------------------------------------
    // DFT Scan / Reset Collar
    //--------------------------------------------------------------------------
    wire        sys_rst_n    = dft_scan_mode ? dft_rst_n : dfi_rst_n;
    wire        dft_scan_obs = dft_scan_mode & dft_scan_en;

    //--------------------------------------------------------------------------
    // APB3 Address Decoder: 0x000-0x1FF -> Controller, 0x200-0x3FF -> PHY
    //--------------------------------------------------------------------------
    wire        sel_ctrl = psel && (paddr[11:9] == 3'b000);
    wire        sel_phy  = psel && (paddr[11:9] == 3'b001);

    wire [31:0] ctrl_prdata,  phy_prdata;
    wire        ctrl_pready,  phy_pready;
    wire        ctrl_pslverr, phy_pslverr;

    assign prdata  = sel_ctrl ? ctrl_prdata  :
                     sel_phy  ? phy_prdata   : {31'd0, dft_scan_obs};
    assign pready  = sel_ctrl ? ctrl_pready  :
                     sel_phy  ? phy_pready   : 1'b1;
    assign pslverr = sel_ctrl ? ctrl_pslverr :
                     sel_phy  ? phy_pslverr  : (psel & penable);

    //--------------------------------------------------------------------------
    // Internal DFI 4.0 (1:4) Bus
    //--------------------------------------------------------------------------
    wire [4*17-1:0]        dfi_address;
    wire [4*BA_WIDTH-1:0]  dfi_bank;
    wire [4*BG_WIDTH-1:0]  dfi_bg;
    wire [3:0]             dfi_act_n;
    wire [3:0]             dfi_ras_n;
    wire [3:0]             dfi_cas_n;
    wire [3:0]             dfi_we_n;
    wire [4*NUM_RANKS-1:0] dfi_cs_n;
    wire [4*NUM_RANKS-1:0] dfi_cke;
    wire [4*NUM_RANKS-1:0] dfi_odt;
    wire [3:0]             dfi_reset_n;

    wire [3:0]             dfi_wrdata_en;
    wire [8*PHY_DQ_W-1:0]  dfi_wrdata;
    wire [8*PHY_DM_W-1:0]  dfi_wrdata_mask;

    wire [3:0]             dfi_rddata_en;
    wire [8*PHY_DQ_W-1:0]  dfi_rddata;
    wire [3:0]             dfi_rddata_valid;

    wire                   dfi_init_start;
    wire                   dfi_init_complete;
    wire                   dfi_ctrlupd_req;
    wire                   dfi_ctrlupd_ack;
    wire                   dfi_phyupd_req;
    wire [1:0]             dfi_phyupd_type;
    wire                   dfi_phyupd_ack;
    wire                   dfi_lp_ctrl_req;
    wire                   dfi_lp_data_req;
    wire [3:0]             dfi_lp_wakeup;
    wire                   dfi_lp_ack;
    wire [NUM_RANKS-1:0]   dfi_dram_clk_disable;
    wire [3:0]             dfi_parity_in;
    wire                   dfi_alert_n;

    // Controller -> PHY Speed-Bin & Mode Register Mirror
    wire [7:0]             ctrl_cfg_cl;
    wire [7:0]             ctrl_cfg_cwl;
    wire [13:0]            ctrl_cfg_mr1;
    wire [13:0]            ctrl_cfg_mr3;
    wire [13:0]            ctrl_cfg_mr6;

    //--------------------------------------------------------------------------
    // DDR4 Controller Instance
    //--------------------------------------------------------------------------
    ddr4c_top #(
        .NUM_PORTS   (NUM_PORTS),
        .AXI_ID_W    (AXI_ID_W),
        .AXI_ADDR_W  (AXI_ADDR_W),
        .AXI_DATA_W  (AXI_DATA_W),
        .DQ_WIDTH    (DQ_WIDTH),
        .ECC_ENABLE  (ECC_ENABLE),
        .PHY_DQ_W    (PHY_DQ_W),
        .PHY_DM_W    (PHY_DM_W),
        .NUM_RANKS   (NUM_RANKS),
        .BG_WIDTH    (BG_WIDTH),
        .BA_WIDTH    (BA_WIDTH),
        .ROW_WIDTH   (ROW_WIDTH),
        .COL_WIDTH   (COL_WIDTH),
        .CMD_Q_DEPTH (CMD_Q_DEPTH)
    ) u_ctrl (
        .dfi_clk              (dfi_clk),
        .dfi_rst_n            (sys_rst_n),
        .psel                 (sel_ctrl),
        .penable              (penable),
        .pwrite               (pwrite),
        .paddr                (paddr),
        .pwdata               (pwdata),
        .prdata               (ctrl_prdata),
        .pready               (ctrl_pready),
        .pslverr              (ctrl_pslverr),
        .irq                  (irq),
        .irq_ecc_corr         (irq_ecc_corr),
        .irq_ecc_uncorr       (irq_ecc_uncorr),
        .s_axi_awid           (s_axi_awid),
        .s_axi_awaddr         (s_axi_awaddr),
        .s_axi_awlen          (s_axi_awlen),
        .s_axi_awsize         (s_axi_awsize),
        .s_axi_awburst        (s_axi_awburst),
        .s_axi_awqos          (s_axi_awqos),
        .s_axi_awvalid        (s_axi_awvalid),
        .s_axi_awready        (s_axi_awready),
        .s_axi_wdata          (s_axi_wdata),
        .s_axi_wstrb          (s_axi_wstrb),
        .s_axi_wlast          (s_axi_wlast),
        .s_axi_wvalid         (s_axi_wvalid),
        .s_axi_wready         (s_axi_wready),
        .s_axi_bid            (s_axi_bid),
        .s_axi_bresp          (s_axi_bresp),
        .s_axi_bvalid         (s_axi_bvalid),
        .s_axi_bready         (s_axi_bready),
        .s_axi_arid           (s_axi_arid),
        .s_axi_araddr         (s_axi_araddr),
        .s_axi_arlen          (s_axi_arlen),
        .s_axi_arsize         (s_axi_arsize),
        .s_axi_arburst        (s_axi_arburst),
        .s_axi_arqos          (s_axi_arqos),
        .s_axi_arvalid        (s_axi_arvalid),
        .s_axi_arready        (s_axi_arready),
        .s_axi_rid            (s_axi_rid),
        .s_axi_rdata          (s_axi_rdata),
        .s_axi_rresp          (s_axi_rresp),
        .s_axi_rlast          (s_axi_rlast),
        .s_axi_rvalid         (s_axi_rvalid),
        .s_axi_rready         (s_axi_rready),
        .dfi_address          (dfi_address),
        .dfi_bank             (dfi_bank),
        .dfi_bg               (dfi_bg),
        .dfi_act_n            (dfi_act_n),
        .dfi_ras_n            (dfi_ras_n),
        .dfi_cas_n            (dfi_cas_n),
        .dfi_we_n             (dfi_we_n),
        .dfi_cs_n             (dfi_cs_n),
        .dfi_cke              (dfi_cke),
        .dfi_odt              (dfi_odt),
        .dfi_reset_n          (dfi_reset_n),
        .dfi_wrdata_en        (dfi_wrdata_en),
        .dfi_wrdata           (dfi_wrdata),
        .dfi_wrdata_mask      (dfi_wrdata_mask),
        .dfi_rddata_en        (dfi_rddata_en),
        .dfi_rddata           (dfi_rddata),
        .dfi_rddata_valid     (dfi_rddata_valid),
        .dfi_init_start       (dfi_init_start),
        .dfi_init_complete    (dfi_init_complete),
        .dfi_ctrlupd_req      (dfi_ctrlupd_req),
        .dfi_ctrlupd_ack      (dfi_ctrlupd_ack),
        .dfi_phyupd_req       (dfi_phyupd_req),
        .dfi_phyupd_type      (dfi_phyupd_type),
        .dfi_phyupd_ack       (dfi_phyupd_ack),
        .dfi_lp_ctrl_req      (dfi_lp_ctrl_req),
        .dfi_lp_data_req      (dfi_lp_data_req),
        .dfi_lp_wakeup        (dfi_lp_wakeup),
        .dfi_lp_ack           (dfi_lp_ack),
        .dfi_dram_clk_disable (dfi_dram_clk_disable),
        .dfi_parity_in        (dfi_parity_in),
        .dfi_alert_n          (dfi_alert_n),
        .ctrl_cfg_cl          (ctrl_cfg_cl),
        .ctrl_cfg_cwl         (ctrl_cfg_cwl),
        .ctrl_cfg_mr1         (ctrl_cfg_mr1),
        .ctrl_cfg_mr3         (ctrl_cfg_mr3),
        .ctrl_cfg_mr6         (ctrl_cfg_mr6)
    );

    //--------------------------------------------------------------------------
    // DDR4 Digital PHY + Analog/IO Macro Instance
    //--------------------------------------------------------------------------
    ddr4phy_top #(
        .DQ_WIDTH         (DQ_WIDTH),
        .ECC_ENABLE       (ECC_ENABLE),
        .PHY_DQ_W         (PHY_DQ_W),
        .PHY_DM_W         (PHY_DM_W),
        .NUM_RANKS        (NUM_RANKS),
        .BG_WIDTH         (BG_WIDTH),
        .BA_WIDTH         (BA_WIDTH),
        .ROW_WIDTH        (ROW_WIDTH),
        .COL_WIDTH        (COL_WIDTH),
        .SIM_PLL_LOCK_CYC (SIM_PLL_LOCK_CYC),
        .SIM_ZQ_CAL_CYC   (SIM_ZQ_CAL_CYC),
        .SIM_DLL_LOCK_CYC (SIM_DLL_LOCK_CYC),
        .SIM_WLVL_TARGET  (SIM_WLVL_TARGET),
        .SIM_GATE_TARGET  (SIM_GATE_TARGET),
        .SIM_RDEYE_CENTER (SIM_RDEYE_CENTER),
        .SIM_WREYE_CENTER (SIM_WREYE_CENTER),
        .SIM_EYE_HALF_W   (SIM_EYE_HALF_W),
        .SIM_VREF_CENTER  (SIM_VREF_CENTER),
        .SIM_VREF_HALF_W  (SIM_VREF_HALF_W)
    ) u_phy (
        .dfi_clk              (dfi_clk),
        .dfi_rst_n            (sys_rst_n),
        .psel                 (sel_phy),
        .penable              (penable),
        .pwrite               (pwrite),
        .paddr                (paddr),
        .pwdata               (pwdata),
        .prdata               (phy_prdata),
        .pready               (phy_pready),
        .pslverr              (phy_pslverr),
        .dfi_address          (dfi_address),
        .dfi_bank             (dfi_bank),
        .dfi_bg               (dfi_bg),
        .dfi_act_n            (dfi_act_n),
        .dfi_ras_n            (dfi_ras_n),
        .dfi_cas_n            (dfi_cas_n),
        .dfi_we_n             (dfi_we_n),
        .dfi_cs_n             (dfi_cs_n),
        .dfi_cke              (dfi_cke),
        .dfi_odt              (dfi_odt),
        .dfi_reset_n          (dfi_reset_n),
        .dfi_wrdata_en        (dfi_wrdata_en),
        .dfi_wrdata           (dfi_wrdata),
        .dfi_wrdata_mask      (dfi_wrdata_mask),
        .dfi_rddata_en        (dfi_rddata_en),
        .dfi_rddata           (dfi_rddata),
        .dfi_rddata_valid     (dfi_rddata_valid),
        .dfi_init_start       (dfi_init_start),
        .dfi_init_complete    (dfi_init_complete),
        .dfi_ctrlupd_req      (dfi_ctrlupd_req),
        .dfi_ctrlupd_ack      (dfi_ctrlupd_ack),
        .dfi_phyupd_req       (dfi_phyupd_req),
        .dfi_phyupd_type      (dfi_phyupd_type),
        .dfi_phyupd_ack       (dfi_phyupd_ack),
        .dfi_lp_ctrl_req      (dfi_lp_ctrl_req),
        .dfi_lp_data_req      (dfi_lp_data_req),
        .dfi_lp_wakeup        (dfi_lp_wakeup),
        .dfi_lp_ack           (dfi_lp_ack),
        .dfi_dram_clk_disable (dfi_dram_clk_disable),
        .dfi_parity_in        (dfi_parity_in),
        .dfi_alert_n          (dfi_alert_n),
        .ctrl_cfg_cl          (ctrl_cfg_cl),
        .ctrl_cfg_cwl         (ctrl_cfg_cwl),
        .ctrl_cfg_mr1         (ctrl_cfg_mr1),
        .ctrl_cfg_mr3         (ctrl_cfg_mr3),
        .ctrl_cfg_mr6         (ctrl_cfg_mr6),
        .ddr_ck_t             (ddr_ck_t),
        .ddr_ck_c             (ddr_ck_c),
        .ddr_cke              (ddr_cke),
        .ddr_cs_n             (ddr_cs_n),
        .ddr_act_n            (ddr_act_n),
        .ddr_addr             (ddr_addr),
        .ddr_ba               (ddr_ba),
        .ddr_bg               (ddr_bg),
        .ddr_odt              (ddr_odt),
        .ddr_reset_n          (ddr_reset_n),
        .ddr_par              (ddr_par),
        .ddr_alert_n          (ddr_alert_n),
        .ddr_dm_n             (ddr_dm_n),
        .ddr_dq               (ddr_dq),
        .ddr_dqs_t            (ddr_dqs_t),
        .ddr_dqs_c            (ddr_dqs_c)
    );

endmodule
