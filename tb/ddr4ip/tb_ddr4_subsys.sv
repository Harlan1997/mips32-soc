// =============================================================================
// Module: tb_ddr4_subsys
// Description:
//   Commercial-grade self-checking SystemVerilog Verification Testbench for
//   ddr4_subsys_top (Controller + Digital PHY + IO Macro + Independent JEDEC
//   DDR4 SDRAM Model + JEDEC SVA + DFI 4.0 SVA + Functional Coverage).
//
//   Tests selectable via +TEST=<name>:
//     - smoke_init_rw
//     - phy_training
//     - ecc_ras_scrub
//     - power_maint_fgr
//     - multiport_qos_hazard
//     - random_stress
// =============================================================================

`timescale 1ns/1ps

module tb_ddr4_subsys;

  // ---------------------------------------------------------------------------
  // Parameterizable Top-Level Configuration (overridable via VCS -pvalue+)
  // ---------------------------------------------------------------------------
  parameter int NUM_PORTS   = 2;
  parameter int AXI_ID_W    = 4;
  parameter int AXI_ADDR_W  = 36;
  parameter int AXI_DATA_W  = 64;
  parameter int DQ_WIDTH    = 32;
  parameter int ECC_ENABLE  = 1;
  parameter int NUM_RANKS   = 1;
  parameter int BG_WIDTH    = 2;
  parameter int BA_WIDTH    = 2;
  parameter int ROW_WIDTH   = 16;
  parameter int COL_WIDTH   = 10;
  parameter int CMD_Q_DEPTH = 8;

  localparam int PHY_DQ_W    = DQ_WIDTH + ((ECC_ENABLE != 0) ? 8 : 0);
  localparam int PHY_DM_W    = PHY_DQ_W / 8;
  localparam int AXI_STRB_W  = AXI_DATA_W / 8;
  localparam int FULL_SIZE   = $clog2(AXI_STRB_W);
  localparam int BYTE_OFF_W  = (DQ_WIDTH == 64) ? 3 : 2;
  localparam int RANK_BITS   = (NUM_RANKS > 1)  ? 1 : 0;
  localparam int USED_BITS   = BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH + ROW_WIDTH + RANK_BITS;

  // CSR Offsets
  localparam logic [11:0] ADDR_CTRL_ID        = 12'h000;
  localparam logic [11:0] ADDR_CTRL_CFG       = 12'h004;
  localparam logic [11:0] ADDR_CTRL_STATUS    = 12'h008;
  localparam logic [11:0] ADDR_CTRL_TIMING0   = 12'h00C;
  localparam logic [11:0] ADDR_CTRL_TIMING1   = 12'h010;
  localparam logic [11:0] ADDR_CTRL_TIMING2   = 12'h014;
  localparam logic [11:0] ADDR_CTRL_TIMING3   = 12'h018;
  localparam logic [11:0] ADDR_CTRL_TIMING4   = 12'h01C;
  localparam logic [11:0] ADDR_CTRL_TIMING5   = 12'h020;
  localparam logic [11:0] ADDR_CTRL_TIMING6   = 12'h024;
  localparam logic [11:0] ADDR_CTRL_DFI_TIM   = 12'h028;
  localparam logic [11:0] ADDR_CTRL_MR01      = 12'h02C;
  localparam logic [11:0] ADDR_CTRL_MR23      = 12'h030;
  localparam logic [11:0] ADDR_CTRL_MR45      = 12'h034;
  localparam logic [11:0] ADDR_CTRL_MR6       = 12'h038;
  localparam logic [11:0] ADDR_CTRL_ADDR_MAP  = 12'h03C;
  localparam logic [11:0] ADDR_CTRL_QOS_CFG   = 12'h040;
  localparam logic [11:0] ADDR_CTRL_SW_CMD    = 12'h044;
  localparam logic [11:0] ADDR_CTRL_ECC_INJ   = 12'h048;
  localparam logic [11:0] ADDR_CTRL_ECC_STAT  = 12'h04C;
  localparam logic [11:0] ADDR_CTRL_ECC_ADDR  = 12'h050;
  localparam logic [11:0] ADDR_CTRL_SCRUB_CFG = 12'h054;
  localparam logic [11:0] ADDR_CTRL_IRQ_EN    = 12'h058;
  localparam logic [11:0] ADDR_CTRL_IRQ_STAT  = 12'h05C;
  localparam logic [11:0] ADDR_CTRL_PERF_RD   = 12'h060;
  localparam logic [11:0] ADDR_CTRL_PERF_WR   = 12'h064;
  localparam logic [11:0] ADDR_CTRL_PERF_HIT  = 12'h068;
  localparam logic [11:0] ADDR_CTRL_PERF_MISS = 12'h06C;

  localparam logic [11:0] ADDR_PHY_ID         = 12'h200;
  localparam logic [11:0] ADDR_PHY_CTRL       = 12'h204;
  localparam logic [11:0] ADDR_PHY_STATUS     = 12'h208;
  localparam logic [11:0] ADDR_PHY_BIST_CFG   = 12'h20C;
  localparam logic [11:0] ADDR_PHY_BIST_ERR   = 12'h210;
  localparam logic [11:0] ADDR_PHY_VREF_CFG   = 12'h214;
  localparam logic [11:0] ADDR_PHY_LANE_SEL   = 12'h218;
  localparam logic [11:0] ADDR_PHY_LANE_DLY   = 12'h21C;
  localparam logic [11:0] ADDR_PHY_EYE_MARGIN = 12'h220;
  localparam logic [11:0] ADDR_PHY_VT_CFG     = 12'h224;

  // ---------------------------------------------------------------------------
  // Clock, Reset & DFT Collar (dfi_clk = 312.5 MHz -> 3.2ns period -> ddr_ck = 800ps)
  // ---------------------------------------------------------------------------
  logic dfi_clk       = 1'b0;
  logic dfi_rst_n     = 1'b0;
  logic dft_scan_mode = 1'b0;
  logic dft_scan_en   = 1'b0;
  logic dft_rst_n     = 1'b1;

  always #1.6 dfi_clk = ~dfi_clk;

  // ---------------------------------------------------------------------------
  // DUT Signals
  // ---------------------------------------------------------------------------
  logic        psel    = 1'b0;
  logic        penable = 1'b0;
  logic        pwrite  = 1'b0;
  logic [11:0] paddr   = 12'd0;
  logic [31:0] pwdata  = 32'd0;
  wire  [31:0] prdata;
  wire         pready;
  wire         pslverr;

  wire         irq;
  wire         irq_ecc_corr;
  wire         irq_ecc_uncorr;

  logic [NUM_PORTS*AXI_ID_W-1:0]       s_axi_awid    = '0;
  logic [NUM_PORTS*AXI_ADDR_W-1:0]     s_axi_awaddr  = '0;
  logic [NUM_PORTS*8-1:0]              s_axi_awlen   = '0;
  logic [NUM_PORTS*3-1:0]              s_axi_awsize  = '0;
  logic [NUM_PORTS*2-1:0]              s_axi_awburst = '0;
  logic [NUM_PORTS*4-1:0]              s_axi_awqos   = '0;
  logic [NUM_PORTS-1:0]                s_axi_awvalid = '0;
  wire  [NUM_PORTS-1:0]                s_axi_awready;

  logic [NUM_PORTS*AXI_DATA_W-1:0]     s_axi_wdata   = '0;
  logic [NUM_PORTS*AXI_STRB_W-1:0]     s_axi_wstrb   = '0;
  logic [NUM_PORTS-1:0]                s_axi_wlast   = '0;
  logic [NUM_PORTS-1:0]                s_axi_wvalid  = '0;
  wire  [NUM_PORTS-1:0]                s_axi_wready;

  wire  [NUM_PORTS*AXI_ID_W-1:0]       s_axi_bid;
  wire  [NUM_PORTS*2-1:0]              s_axi_bresp;
  wire  [NUM_PORTS-1:0]                s_axi_bvalid;
  logic [NUM_PORTS-1:0]                s_axi_bready  = '0;

  logic [NUM_PORTS*AXI_ID_W-1:0]       s_axi_arid    = '0;
  logic [NUM_PORTS*AXI_ADDR_W-1:0]     s_axi_araddr  = '0;
  logic [NUM_PORTS*8-1:0]              s_axi_arlen   = '0;
  logic [NUM_PORTS*3-1:0]              s_axi_arsize  = '0;
  logic [NUM_PORTS*2-1:0]              s_axi_arburst = '0;
  logic [NUM_PORTS*4-1:0]              s_axi_arqos   = '0;
  logic [NUM_PORTS-1:0]                s_axi_arvalid = '0;
  wire  [NUM_PORTS-1:0]                s_axi_arready;

  wire  [NUM_PORTS*AXI_ID_W-1:0]       s_axi_rid;
  wire  [NUM_PORTS*AXI_DATA_W-1:0]     s_axi_rdata;
  wire  [NUM_PORTS*2-1:0]              s_axi_rresp;
  wire  [NUM_PORTS-1:0]                s_axi_rlast;
  wire  [NUM_PORTS-1:0]                s_axi_rvalid;
  logic [NUM_PORTS-1:0]                s_axi_rready  = '0;

  // DDR4 Pins
  wire  [NUM_RANKS-1:0]                ddr_ck_t;
  wire  [NUM_RANKS-1:0]                ddr_ck_c;
  wire  [NUM_RANKS-1:0]                ddr_cke;
  wire  [NUM_RANKS-1:0]                ddr_cs_n;
  wire                                 ddr_act_n;
  wire  [16:0]                         ddr_addr;
  wire  [BA_WIDTH-1:0]                 ddr_ba;
  wire  [BG_WIDTH-1:0]                 ddr_bg;
  wire  [NUM_RANKS-1:0]                ddr_odt;
  wire                                 ddr_reset_n;
  wire                                 ddr_par;
  wire                                 ddr_alert_n;
  wire  [PHY_DM_W-1:0]                 ddr_dm_n;
  wire  [PHY_DQ_W-1:0]                 ddr_dq;
  wire  [PHY_DM_W-1:0]                 ddr_dqs_t;
  wire  [PHY_DM_W-1:0]                 ddr_dqs_c;

  // ---------------------------------------------------------------------------
  // DUT Instantiation
  // ---------------------------------------------------------------------------
  ddr4_subsys_top #(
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
  ) u_dut (
    .dfi_clk        (dfi_clk),
    .dfi_rst_n      (dfi_rst_n),
    .dft_scan_mode  (dft_scan_mode),
    .dft_scan_en    (dft_scan_en),
    .dft_rst_n      (dft_rst_n),
    .psel           (psel),
    .penable        (penable),
    .pwrite         (pwrite),
    .paddr          (paddr),
    .pwdata         (pwdata),
    .prdata         (prdata),
    .pready         (pready),
    .pslverr        (pslverr),
    .irq            (irq),
    .irq_ecc_corr   (irq_ecc_corr),
    .irq_ecc_uncorr (irq_ecc_uncorr),
    .s_axi_awid     (s_axi_awid),
    .s_axi_awaddr   (s_axi_awaddr),
    .s_axi_awlen    (s_axi_awlen),
    .s_axi_awsize   (s_axi_awsize),
    .s_axi_awburst  (s_axi_awburst),
    .s_axi_awqos    (s_axi_awqos),
    .s_axi_awvalid  (s_axi_awvalid),
    .s_axi_awready  (s_axi_awready),
    .s_axi_wdata    (s_axi_wdata),
    .s_axi_wstrb    (s_axi_wstrb),
    .s_axi_wlast    (s_axi_wlast),
    .s_axi_wvalid   (s_axi_wvalid),
    .s_axi_wready   (s_axi_wready),
    .s_axi_bid      (s_axi_bid),
    .s_axi_bresp    (s_axi_bresp),
    .s_axi_bvalid   (s_axi_bvalid),
    .s_axi_bready   (s_axi_bready),
    .s_axi_arid     (s_axi_arid),
    .s_axi_araddr   (s_axi_araddr),
    .s_axi_arlen    (s_axi_arlen),
    .s_axi_arsize   (s_axi_arsize),
    .s_axi_arburst  (s_axi_arburst),
    .s_axi_arqos    (s_axi_arqos),
    .s_axi_arvalid  (s_axi_arvalid),
    .s_axi_arready  (s_axi_arready),
    .s_axi_rid      (s_axi_rid),
    .s_axi_rdata    (s_axi_rdata),
    .s_axi_rresp    (s_axi_rresp),
    .s_axi_rlast    (s_axi_rlast),
    .s_axi_rvalid   (s_axi_rvalid),
    .s_axi_rready   (s_axi_rready),
    .ddr_ck_t       (ddr_ck_t),
    .ddr_ck_c       (ddr_ck_c),
    .ddr_cke        (ddr_cke),
    .ddr_cs_n       (ddr_cs_n),
    .ddr_act_n      (ddr_act_n),
    .ddr_addr       (ddr_addr),
    .ddr_ba         (ddr_ba),
    .ddr_bg         (ddr_bg),
    .ddr_odt        (ddr_odt),
    .ddr_reset_n    (ddr_reset_n),
    .ddr_par        (ddr_par),
    .ddr_alert_n    (ddr_alert_n),
    .ddr_dm_n       (ddr_dm_n),
    .ddr_dq         (ddr_dq),
    .ddr_dqs_t      (ddr_dqs_t),
    .ddr_dqs_c      (ddr_dqs_c)
  );

  // ---------------------------------------------------------------------------
  // Independent JEDEC DDR4 SDRAM Behavioral Model (CHECK_TIMING=1)
  // ---------------------------------------------------------------------------
  ddr4_jedec_dram_model #(
    .DQ_WIDTH     (PHY_DQ_W),
    .DM_WIDTH     (PHY_DM_W),
    .NUM_RANKS    (NUM_RANKS),
    .BG_WIDTH     (BG_WIDTH),
    .BA_WIDTH     (BA_WIDTH),
    .ROW_WIDTH    (ROW_WIDTH),
    .COL_WIDTH    (COL_WIDTH),
    .CHECK_TIMING (1),
    .VERBOSE      (0)
  ) u_dram (
    .ddr_ck_t    (ddr_ck_t[0]),
    .ddr_ck_c    (ddr_ck_c[0]),
    .ddr_cke     (ddr_cke),
    .ddr_cs_n    (ddr_cs_n),
    .ddr_act_n   (ddr_act_n),
    .ddr_addr    (ddr_addr),
    .ddr_ba      (ddr_ba),
    .ddr_bg      (ddr_bg),
    .ddr_odt     (ddr_odt),
    .ddr_reset_n (ddr_reset_n),
    .ddr_par     (ddr_par),
    .ddr_dq      (ddr_dq),
    .ddr_dqs_t   (ddr_dqs_t),
    .ddr_dqs_c   (ddr_dqs_c),
    .ddr_dm_n    (ddr_dm_n),
    .ddr_alert_n (ddr_alert_n)
  );

  // ---------------------------------------------------------------------------
  // JEDEC Pin-Level SVA Monitor
  // ---------------------------------------------------------------------------
  ddr4_jedec_sva #(
    .NUM_RANKS (NUM_RANKS),
    .BG_WIDTH  (BG_WIDTH),
    .BA_WIDTH  (BA_WIDTH),
    .ROW_WIDTH (ROW_WIDTH)
  ) u_jedec_sva (
    .ddr_ck_t    (ddr_ck_t[0]),
    .ddr_ck_c    (ddr_ck_c[0]),
    .ddr_cke     (ddr_cke),
    .ddr_cs_n    (ddr_cs_n),
    .ddr_act_n   (ddr_act_n),
    .ddr_addr    (ddr_addr),
    .ddr_ba      (ddr_ba),
    .ddr_bg      (ddr_bg),
    .ddr_odt     (ddr_odt),
    .ddr_reset_n (ddr_reset_n)
  );

  // ---------------------------------------------------------------------------
  // DFI 4.0 Protocol SVA Monitor
  // ---------------------------------------------------------------------------
  dfi4_protocol_sva #(
    .PHY_DQ_W  (PHY_DQ_W),
    .PHY_DM_W  (PHY_DM_W),
    .NUM_RANKS (NUM_RANKS),
    .BG_WIDTH  (BG_WIDTH),
    .BA_WIDTH  (BA_WIDTH)
  ) u_dfi_sva (
    .dfi_clk              (dfi_clk),
    .dfi_rst_n            (u_dut.sys_rst_n),
    .dfi_address          (u_dut.dfi_address),
    .dfi_bank             (u_dut.dfi_bank),
    .dfi_bg               (u_dut.dfi_bg),
    .dfi_act_n            (u_dut.dfi_act_n),
    .dfi_ras_n            (u_dut.dfi_ras_n),
    .dfi_cas_n            (u_dut.dfi_cas_n),
    .dfi_we_n             (u_dut.dfi_we_n),
    .dfi_cs_n             (u_dut.dfi_cs_n),
    .dfi_cke              (u_dut.dfi_cke),
    .dfi_odt              (u_dut.dfi_odt),
    .dfi_reset_n          (u_dut.dfi_reset_n),
    .dfi_wrdata_en        (u_dut.dfi_wrdata_en),
    .dfi_wrdata           (u_dut.dfi_wrdata),
    .dfi_wrdata_mask      (u_dut.dfi_wrdata_mask),
    .dfi_rddata_en        (u_dut.dfi_rddata_en),
    .dfi_rddata           (u_dut.dfi_rddata),
    .dfi_rddata_valid     (u_dut.dfi_rddata_valid),
    .dfi_init_start       (u_dut.dfi_init_start),
    .dfi_init_complete    (u_dut.dfi_init_complete),
    .dfi_ctrlupd_req      (u_dut.dfi_ctrlupd_req),
    .dfi_ctrlupd_ack      (u_dut.dfi_ctrlupd_ack),
    .dfi_phyupd_req       (u_dut.dfi_phyupd_req),
    .dfi_phyupd_type      (u_dut.dfi_phyupd_type),
    .dfi_phyupd_ack       (u_dut.dfi_phyupd_ack),
    .dfi_lp_ctrl_req      (u_dut.dfi_lp_ctrl_req),
    .dfi_lp_data_req      (u_dut.dfi_lp_data_req),
    .dfi_lp_wakeup        (u_dut.dfi_lp_wakeup),
    .dfi_lp_ack           (u_dut.dfi_lp_ack),
    .dfi_dram_clk_disable (u_dut.dfi_dram_clk_disable),
    .dfi_parity_in        (u_dut.dfi_parity_in),
    .dfi_alert_n          (u_dut.dfi_alert_n)
  );

  // ---------------------------------------------------------------------------
  // Functional Coverage Collector
  // ---------------------------------------------------------------------------
  wire cov_ecc_clean     = u_dut.u_ctrl.rd_ret_valid && !u_dut.u_ctrl.ecc_sbe_detected && !u_dut.u_ctrl.ecc_dbe_detected;
  wire cov_ecc_rmw       = u_dut.u_ctrl.q_push_valid && u_dut.u_ctrl.q_push_ready && u_dut.u_ctrl.q_push_is_rmw_rd;
  wire cov_ecc_scrub_hit = u_dut.u_ctrl.rd_ret_valid && u_dut.u_ctrl.rd_ret_is_scrub && u_dut.u_ctrl.ecc_sbe_detected;

  ddr4_func_cov #(
    .NUM_PORTS  (NUM_PORTS),
    .AXI_ID_W   (AXI_ID_W),
    .AXI_ADDR_W (AXI_ADDR_W),
    .AXI_DATA_W (AXI_DATA_W),
    .NUM_RANKS  (NUM_RANKS),
    .BG_WIDTH   (BG_WIDTH),
    .BA_WIDTH   (BA_WIDTH),
    .ROW_WIDTH  (ROW_WIDTH)
  ) u_cov (
    .dfi_clk             (dfi_clk),
    .dfi_rst_n           (u_dut.sys_rst_n),
    .ddr_ck_t            (ddr_ck_t[0]),
    .ddr_cke             (ddr_cke),
    .ddr_cs_n            (ddr_cs_n),
    .ddr_act_n           (ddr_act_n),
    .ddr_addr            (ddr_addr),
    .ddr_ba              (ddr_ba),
    .ddr_bg              (ddr_bg),
    .ddr_reset_n         (ddr_reset_n),
    .s_axi_awaddr        (s_axi_awaddr),
    .s_axi_awlen         (s_axi_awlen),
    .s_axi_awsize        (s_axi_awsize),
    .s_axi_awburst       (s_axi_awburst),
    .s_axi_awqos         (s_axi_awqos),
    .s_axi_awvalid       (s_axi_awvalid),
    .s_axi_awready       (s_axi_awready),
    .s_axi_bresp         (s_axi_bresp),
    .s_axi_bvalid        (s_axi_bvalid),
    .s_axi_bready        (s_axi_bready),
    .s_axi_araddr        (s_axi_araddr),
    .s_axi_arlen         (s_axi_arlen),
    .s_axi_arsize        (s_axi_arsize),
    .s_axi_arburst       (s_axi_arburst),
    .s_axi_arqos         (s_axi_arqos),
    .s_axi_arvalid       (s_axi_arvalid),
    .s_axi_arready       (s_axi_arready),
    .s_axi_rresp         (s_axi_rresp),
    .s_axi_rlast         (s_axi_rlast),
    .s_axi_rvalid        (s_axi_rvalid),
    .s_axi_rready        (s_axi_rready),
    .dfi_ctrlupd_req     (u_dut.dfi_ctrlupd_req),
    .dfi_ctrlupd_ack     (u_dut.dfi_ctrlupd_ack),
    .dfi_phyupd_req      (u_dut.dfi_phyupd_req),
    .dfi_phyupd_ack      (u_dut.dfi_phyupd_ack),
    .dfi_lp_ctrl_req     (u_dut.dfi_lp_ctrl_req),
    .dfi_lp_data_req     (u_dut.dfi_lp_data_req),
    .dfi_lp_ack          (u_dut.dfi_lp_ack),
    .cfg_fgr_mode        (u_dut.u_ctrl.cfg_fgr_mode),
    .cfg_page_policy     (u_dut.u_ctrl.cfg_page_policy),
    .cfg_map_mode        (u_dut.u_ctrl.cfg_map_mode),
    .cfg_bc4_en          (u_dut.u_ctrl.cfg_bc4_en),
    .st_sr_active        (u_dut.u_ctrl.st_sr_active),
    .st_pd_active        (u_dut.u_ctrl.st_pd_active),
    .perf_hit_inc        (u_dut.u_ctrl.perf_hit_inc),
    .perf_miss_inc       (u_dut.u_ctrl.perf_miss_inc),
    .ecc_rd_clean_pulse  (cov_ecc_clean),
    .ecc_sbe_pulse       (u_dut.u_ctrl.ecc_sbe_detected),
    .ecc_dbe_pulse       (u_dut.u_ctrl.ecc_dbe_detected),
    .ecc_rmw_pulse       (cov_ecc_rmw),
    .ecc_scrub_hit_pulse (cov_ecc_scrub_hit),
    .phy_train_stage     (u_dut.u_phy.sts_train_stage),
    .phy_train_done      (u_dut.u_phy.sts_train_done),
    .phy_vt_track_en     (u_dut.u_phy.cfg_vt_track_en),
    .phy_bist_en         (u_dut.u_phy.cfg_bist_en),
    .phy_bist_loopback   (u_dut.u_phy.cfg_bist_loopback),
    .phy_bist_done       (u_dut.u_phy.sts_bist_done),
    .phy_bist_pass       (u_dut.u_phy.sts_bist_pass)
  );

  // ---------------------------------------------------------------------------
  // Golden Byte-Addressable Reference Memory Scoreboard & Error Counters
  // ---------------------------------------------------------------------------
  byte unsigned golden_mem [longint unsigned];
  int unsigned  err_cnt = 0;
  int unsigned  tx_cnt  = 0;

  // Per-port mutex semaphores for safe concurrent multi-port tasks
  semaphore port_aw_sem [NUM_PORTS];
  semaphore port_ar_sem [NUM_PORTS];

  task automatic fail_msg(input string msg);
    err_cnt++;
    $error("[TB_FAIL][%0t] %s", $time, msg);
  endtask

  function automatic byte unsigned golden_read_byte(input longint unsigned addr);
    if (golden_mem.exists(addr)) return golden_mem[addr];
    else return 8'h00;
  endfunction

  task automatic golden_write_beat(
    input longint unsigned       beat_addr,
    input logic [AXI_DATA_W-1:0] wdata,
    input logic [AXI_STRB_W-1:0] wstrb
  );
    longint unsigned aligned_base;
    aligned_base = beat_addr & ~longint'(AXI_STRB_W - 1);
    for (int b = 0; b < AXI_STRB_W; b++) begin
      if (wstrb[b]) begin
        golden_mem[aligned_base + b] = wdata[b*8 +: 8];
      end
    end
  endtask

  // ---------------------------------------------------------------------------
  // APB3 Master Tasks
  // ---------------------------------------------------------------------------
  task automatic apb_write(
    input  logic [11:0] addr,
    input  logic [31:0] data,
    output logic        slverr
  );
    @(posedge dfi_clk);
    psel    <= 1'b1;
    penable <= 1'b0;
    pwrite  <= 1'b1;
    paddr   <= addr;
    pwdata  <= data;
    @(posedge dfi_clk);
    penable <= 1'b1;
    @(posedge dfi_clk);
    while (!pready) @(posedge dfi_clk);
    slverr   = pslverr;
    psel    <= 1'b0;
    penable <= 1'b0;
    pwrite  <= 1'b0;
  endtask

  task automatic apb_write_ok(input logic [11:0] addr, input logic [31:0] data);
    logic se;
    apb_write(addr, data, se);
    if (se) fail_msg($sformatf("Unexpected APB pslverr on write addr=0x%03h", addr));
  endtask

  task automatic apb_read(
    input  logic [11:0] addr,
    output logic [31:0] data,
    output logic        slverr
  );
    @(posedge dfi_clk);
    psel    <= 1'b1;
    penable <= 1'b0;
    pwrite  <= 1'b0;
    paddr   <= addr;
    @(posedge dfi_clk);
    penable <= 1'b1;
    @(posedge dfi_clk);
    while (!pready) @(posedge dfi_clk);
    data     = prdata;
    slverr   = pslverr;
    psel    <= 1'b0;
    penable <= 1'b0;
  endtask

  task automatic apb_read_ok(input logic [11:0] addr, output logic [31:0] data);
    logic se;
    apb_read(addr, data, se);
    if (se) fail_msg($sformatf("Unexpected APB pslverr on read addr=0x%03h", addr));
  endtask

  // ---------------------------------------------------------------------------
  // AXI4 Master Tasks (Parameterizable Port, Burst, Size, QoS, Unaligned)
  // ---------------------------------------------------------------------------
  task automatic axi_write_burst(
    input  int                    port,
    input  logic [AXI_ID_W-1:0]   id,
    input  logic [AXI_ADDR_W-1:0] addr,
    input  int                    beats,       // 1..256
    input  logic [2:0]            size,
    input  logic [1:0]            burst,
    input  logic [3:0]            qos,
    input  logic [AXI_DATA_W-1:0] data_arr [],
    input  logic [AXI_STRB_W-1:0] strb_arr [],
    output logic [1:0]            bresp_out,
    input  bit                    update_golden = 1'b1
  );
    int beat_idx;
    longint unsigned cur_addr;
    longint unsigned step_bytes;
    logic [1:0] got_bresp;
    logic [AXI_ID_W-1:0] got_bid;
    int timeout;

    port_aw_sem[port].get(1);

    // Issue AW channel
    @(posedge dfi_clk);
    s_axi_awid   [port*AXI_ID_W   +: AXI_ID_W]   <= id;
    s_axi_awaddr [port*AXI_ADDR_W +: AXI_ADDR_W] <= addr;
    s_axi_awlen  [port*8          +: 8]          <= 8'(beats - 1);
    s_axi_awsize [port*3          +: 3]          <= size;
    s_axi_awburst[port*2          +: 2]          <= burst;
    s_axi_awqos  [port*4          +: 4]          <= qos;
    s_axi_awvalid[port]                          <= 1'b1;

    timeout = 0;
    do begin
      @(posedge dfi_clk);
      timeout++;
      if (timeout > 20000) begin
        fail_msg($sformatf("Port %0d AW timeout at addr=0x%0h", port, addr));
        s_axi_awvalid[port] <= 1'b0;
        port_aw_sem[port].put(1);
        return;
      end
    end while (!s_axi_awready[port]);
    s_axi_awvalid[port] <= 1'b0;

    // Issue W beats
    cur_addr   = longint'(addr);
    step_bytes = (64'd1 << size);
    for (beat_idx = 0; beat_idx < beats; beat_idx++) begin
      s_axi_wdata [port*AXI_DATA_W +: AXI_DATA_W] <= data_arr[beat_idx];
      s_axi_wstrb [port*AXI_STRB_W +: AXI_STRB_W] <= strb_arr[beat_idx];
      s_axi_wlast [port]                          <= (beat_idx == beats - 1);
      s_axi_wvalid[port]                          <= 1'b1;
      timeout = 0;
      do begin
        @(posedge dfi_clk);
        timeout++;
        if (timeout > 20000) begin
          fail_msg($sformatf("Port %0d W beat %0d timeout at addr=0x%0h", port, beat_idx, addr));
          s_axi_wvalid[port] <= 1'b0;
          port_aw_sem[port].put(1);
          return;
        end
      end while (!s_axi_wready[port]);
    end
    s_axi_wvalid[port] <= 1'b0;
    s_axi_wlast [port] <= 1'b0;

    // Wait for B response
    s_axi_bready[port] <= 1'b1;
    timeout = 0;
    do begin
      @(posedge dfi_clk);
      timeout++;
      if (timeout > 20000) begin
        fail_msg($sformatf("Port %0d B timeout at addr=0x%0h", port, addr));
        s_axi_bready[port] <= 1'b0;
        port_aw_sem[port].put(1);
        return;
      end
    end while (!s_axi_bvalid[port]);

    got_bid   = s_axi_bid  [port*AXI_ID_W +: AXI_ID_W];
    got_bresp = s_axi_bresp[port*2        +: 2];
    s_axi_bready[port] <= 1'b0;

    if (got_bid !== id) begin
      fail_msg($sformatf("Port %0d BID mismatch: exp=0x%0h got=0x%0h", port, id, got_bid));
    end
    bresp_out = got_bresp;

    // Update golden reference memory only on OKAY writes
    if (update_golden && got_bresp == 2'b00) begin
      cur_addr = longint'(addr);
      for (beat_idx = 0; beat_idx < beats; beat_idx++) begin
        golden_write_beat(cur_addr, data_arr[beat_idx], strb_arr[beat_idx]);
        if (burst == 2'b01) begin
          cur_addr = (cur_addr & ~(step_bytes - 1)) + step_bytes;
        end
      end
    end

    tx_cnt++;
    port_aw_sem[port].put(1);
  endtask

  task automatic axi_read_burst(
    input  int                    port,
    input  logic [AXI_ID_W-1:0]   id,
    input  logic [AXI_ADDR_W-1:0] addr,
    input  int                    beats,
    input  logic [2:0]            size,
    input  logic [1:0]            burst,
    input  logic [3:0]            qos,
    output logic [AXI_DATA_W-1:0] data_arr [],
    output logic [1:0]            rresp_out,
    input  bit                    check_golden = 1'b1
  );
    int beat_idx;
    longint unsigned cur_addr;
    longint unsigned step_bytes;
    longint unsigned aligned_base;
    logic [AXI_ID_W-1:0] got_rid;
    logic [1:0]          got_rresp;
    logic [AXI_DATA_W-1:0] got_rdata;
    logic                got_rlast;
    int timeout;

    data_arr  = new[beats];
    rresp_out = 2'b00;

    port_ar_sem[port].get(1);

    // Issue AR channel
    @(posedge dfi_clk);
    s_axi_arid   [port*AXI_ID_W   +: AXI_ID_W]   <= id;
    s_axi_araddr [port*AXI_ADDR_W +: AXI_ADDR_W] <= addr;
    s_axi_arlen  [port*8          +: 8]          <= 8'(beats - 1);
    s_axi_arsize [port*3          +: 3]          <= size;
    s_axi_arburst[port*2          +: 2]          <= burst;
    s_axi_arqos  [port*4          +: 4]          <= qos;
    s_axi_arvalid[port]                          <= 1'b1;

    timeout = 0;
    do begin
      @(posedge dfi_clk);
      timeout++;
      if (timeout > 20000) begin
        fail_msg($sformatf("Port %0d AR timeout at addr=0x%0h", port, addr));
        s_axi_arvalid[port] <= 1'b0;
        port_ar_sem[port].put(1);
        return;
      end
    end while (!s_axi_arready[port]);
    s_axi_arvalid[port] <= 1'b0;

    // Receive R beats
    cur_addr   = longint'(addr);
    step_bytes = (64'd1 << size);
    s_axi_rready[port] <= 1'b1;

    for (beat_idx = 0; beat_idx < beats; beat_idx++) begin
      timeout = 0;
      do begin
        @(posedge dfi_clk);
        timeout++;
        if (timeout > 20000) begin
          fail_msg($sformatf("Port %0d R beat %0d timeout at addr=0x%0h", port, beat_idx, addr));
          s_axi_rready[port] <= 1'b0;
          port_ar_sem[port].put(1);
          return;
        end
      end while (!s_axi_rvalid[port]);

      got_rid   = s_axi_rid  [port*AXI_ID_W   +: AXI_ID_W];
      got_rdata = s_axi_rdata[port*AXI_DATA_W +: AXI_DATA_W];
      got_rresp = s_axi_rresp[port*2          +: 2];
      got_rlast = s_axi_rlast[port];

      data_arr[beat_idx] = got_rdata;
      if (got_rresp != 2'b00) rresp_out = got_rresp;

      if (got_rid !== id) begin
        fail_msg($sformatf("Port %0d RID mismatch beat %0d: exp=0x%0h got=0x%0h", port, beat_idx, id, got_rid));
      end
      if (got_rlast !== (beat_idx == beats - 1)) begin
        fail_msg($sformatf("Port %0d RLAST mismatch beat %0d/%0d: got=%b", port, beat_idx, beats, got_rlast));
      end

      if (check_golden && got_rresp == 2'b00) begin
        aligned_base = cur_addr & ~longint'(AXI_STRB_W - 1);
        for (int b = 0; b < AXI_STRB_W; b++) begin
          longint unsigned byte_a = aligned_base + b;
          int beat_lo = int'(cur_addr & (AXI_STRB_W - 1));
          int beat_hi = int'(((cur_addr & ~(step_bytes - 1)) + step_bytes - 1) & (AXI_STRB_W - 1));
          if (b >= beat_lo && b <= beat_hi) begin
            byte unsigned exp_b = golden_read_byte(byte_a);
            byte unsigned got_b = got_rdata[b*8 +: 8];
            if (got_b !== exp_b) begin
              fail_msg($sformatf("SCOREBOARD MISMATCH port=%0d addr=0x%0h beat=%0d byte=%0d (byte_addr=0x%0h): exp=0x%02h got=0x%02h",
                                 port, addr, beat_idx, b, byte_a, exp_b, got_b));
            end
          end
        end
      end

      if (burst == 2'b01) begin
        cur_addr = (cur_addr & ~(step_bytes - 1)) + step_bytes;
      end
    end

    s_axi_rready[port] <= 1'b0;
    tx_cnt++;
    port_ar_sem[port].put(1);
  endtask

  // Helper: write a single full-width beat and check OKAY
  task automatic axi_wr_word(input int port, input logic [AXI_ADDR_W-1:0] addr, input logic [AXI_DATA_W-1:0] val);
    logic [AXI_DATA_W-1:0] d[];
    logic [AXI_STRB_W-1:0] s[];
    logic [1:0] resp;
    d = new[1]; s = new[1];
    d[0] = val; s[0] = {AXI_STRB_W{1'b1}};
    axi_write_burst(port, AXI_ID_W'(port + 1), addr, 1, 3'(FULL_SIZE), 2'b01, 4'd4, d, s, resp, 1'b1);
    if (resp != 2'b00) fail_msg($sformatf("axi_wr_word failed addr=0x%0h resp=%b", addr, resp));
  endtask

  // Helper: read a single full-width beat and verify against golden
  task automatic axi_rd_word_chk(input int port, input logic [AXI_ADDR_W-1:0] addr);
    logic [AXI_DATA_W-1:0] d[];
    logic [1:0] resp;
    axi_read_burst(port, AXI_ID_W'(port + 1), addr, 1, 3'(FULL_SIZE), 2'b01, 4'd4, d, resp, 1'b1);
    if (resp != 2'b00) fail_msg($sformatf("axi_rd_word_chk failed addr=0x%0h resp=%b", addr, resp));
  endtask

  // ---------------------------------------------------------------------------
  // Common Reset & Fast Init Task
  // ---------------------------------------------------------------------------
  task automatic do_reset_and_init(input bit enable_ecc = (ECC_ENABLE != 0));
    logic [31:0] rval;
    int timeout;

    dfi_rst_n <= 1'b0;
    repeat (10) @(posedge dfi_clk);
    dfi_rst_n <= 1'b1;
    repeat (5) @(posedge dfi_clk);

    // Enable init_done IRQ + start fast_init
    apb_write_ok(ADDR_CTRL_IRQ_EN, 32'h0000_0007);
    // CTRL_CFG: [0]=init_start, [1]=ecc_en, [7]=fast_init, [12]=zqcs_en
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, enable_ecc, 1'b1});

    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval);
      timeout++;
      if (timeout > 5000) begin
        fail_msg($sformatf("DDR4 init timeout! CTRL_STATUS=0x%08h", rval));
        return;
      end
    end while (!rval[0]);

    $display("[TB][%0t] DDR4 init_done=1 (CTRL_STATUS=0x%08h, cycles=%0d)", $time, rval, timeout);
  endtask

  // ---------------------------------------------------------------------------
  // TEST 1: smoke_init_rw
  // ---------------------------------------------------------------------------
  task automatic test_smoke_init_rw();
    logic [31:0] rval, rd_cnt, wr_cnt, hit_cnt, miss_cnt;
    logic se;
    logic [AXI_DATA_W-1:0] wdata[];
    logic [AXI_STRB_W-1:0] wstrb[];
    logic [AXI_DATA_W-1:0] rdata[];
    logic [1:0] resp;

    $display("=== Running TEST: smoke_init_rw ===");

    // 1. Reset & check CSR IDs and invalid APB address pslverr
    dfi_rst_n <= 1'b0;
    repeat (10) @(posedge dfi_clk);
    dfi_rst_n <= 1'b1;
    repeat (5) @(posedge dfi_clk);

    apb_read_ok(ADDR_CTRL_ID, rval);
    if (rval !== 32'h4434_0100) fail_msg($sformatf("CTRL_ID mismatch: 0x%08h", rval));

    apb_read_ok(ADDR_PHY_ID, rval);
    if (rval !== 32'h5048_0100) fail_msg($sformatf("PHY_ID mismatch: 0x%08h", rval));

    // Invalid APB address (>= 0x400) must assert pslverr
    apb_read(12'h800, rval, se);
    if (!se) fail_msg("Expected APB pslverr on invalid address 0x800");
    apb_write(12'hC00, 32'hDEAD_BEEF, se);
    if (!se) fail_msg("Expected APB pslverr on invalid write address 0xC00");

    // 2. Power-up init (fast_init=1)
    do_reset_and_init(ECC_ENABLE != 0);

    // 3. Full-width burst write & read across multiple banks, bank groups, and rows
    for (int b = 0; b < 8; b++) begin
      logic [AXI_ADDR_W-1:0] base_a;
      // Spread across BG/BA/Row: stride by 0x2000 (hits different banks/BGs) + row offset
      base_a = (AXI_ADDR_W'(b) << 12) + (AXI_ADDR_W'(b & 3) << 18);
      wdata = new[8];
      wstrb = new[8];
      for (int i = 0; i < 8; i++) begin
        wdata[i] = AXI_DATA_W'({32'hA500_0000 + (b << 8) + i, 32'h5A00_0000 + (b << 8) + i});
        wstrb[i] = {AXI_STRB_W{1'b1}};
      end
      axi_write_burst(b % NUM_PORTS, AXI_ID_W'(b + 1), base_a, 8, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
      if (resp != 2'b00) fail_msg($sformatf("Burst write b=%0d resp=%b", b, resp));
    end

    for (int b = 0; b < 8; b++) begin
      logic [AXI_ADDR_W-1:0] base_a;
      base_a = (AXI_ADDR_W'(b) << 12) + (AXI_ADDR_W'(b & 3) << 18);
      axi_read_burst(b % NUM_PORTS, AXI_ID_W'(b + 1), base_a, 8, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b1);
      if (resp != 2'b00) fail_msg($sformatf("Burst read b=%0d resp=%b", b, resp));
    end

    // 4. Narrow & partial-strobe writes + reads
    wdata = new[4]; wstrb = new[4];
    for (int i = 0; i < 4; i++) begin
      wdata[i] = AXI_DATA_W'({32'h1234_5678 + i, 32'h9ABC_DEF0 + i});
      wstrb[i] = AXI_STRB_W'(8'h0F); // lower 4 bytes only
    end
    axi_write_burst(0, 4'h3, AXI_ADDR_W'('h100), 4, 3'(FULL_SIZE), 2'b01, 4'd8, wdata, wstrb, resp, 1'b1);
    if (resp != 2'b00) fail_msg("Partial strobe write failed");
    axi_read_burst(0, 4'h3, AXI_ADDR_W'('h100), 4, 3'(FULL_SIZE), 2'b01, 4'd8, rdata, resp, 1'b1);

    // Narrow 1B, 2B, 4B transfers
    wdata = new[1]; wstrb = new[1];
    wdata[0] = AXI_DATA_W'(64'h0000_0000_0000_00EE); wstrb[0] = AXI_STRB_W'(8'h01);
    axi_write_burst(0, 4'h4, AXI_ADDR_W'('h100), 1, 3'd0, 2'b01, 4'd2, wdata, wstrb, resp, 1'b1);
    axi_read_burst(0, 4'h4, AXI_ADDR_W'('h100), 1, 3'd0, 2'b01, 4'd2, rdata, resp, 1'b1);

    wdata[0] = AXI_DATA_W'(64'h0000_0000_BEEF_0000); wstrb[0] = AXI_STRB_W'(8'h0C);
    axi_write_burst(0, 4'h5, AXI_ADDR_W'('h102), 1, 3'd1, 2'b01, 4'd2, wdata, wstrb, resp, 1'b1);
    axi_read_burst(0, 4'h5, AXI_ADDR_W'('h102), 1, 3'd1, 2'b01, 4'd2, rdata, resp, 1'b1);

    // 5. Check performance counters
    apb_read_ok(ADDR_CTRL_PERF_RD,   rd_cnt);
    apb_read_ok(ADDR_CTRL_PERF_WR,   wr_cnt);
    apb_read_ok(ADDR_CTRL_PERF_HIT,  hit_cnt);
    apb_read_ok(ADDR_CTRL_PERF_MISS, miss_cnt);
    $display("[TB] Perf counters: RD=%0d WR=%0d HIT=%0d MISS=%0d", rd_cnt, wr_cnt, hit_cnt, miss_cnt);
    if (rd_cnt == 0 || wr_cnt == 0) fail_msg("Perf RD/WR counters should be non-zero");
  endtask

  // ---------------------------------------------------------------------------
  // TEST 2: phy_training
  // ---------------------------------------------------------------------------
  task automatic test_phy_training();
    logic [31:0] rval, dly_val, eye_val;
    int timeout;

    $display("=== Running TEST: phy_training ===");
    do_reset_and_init(ECC_ENABLE != 0);

    // Enable all 5 training stages + VT tracking:
    // PHY_CTRL: [0]=train_en, [1]=train_start, [2]=wlvl, [3]=gate, [4]=rdeye, [5]=wreye, [6]=vref, [7]=vt_track
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'd64});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_00FF);

    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 15000) begin
        fail_msg($sformatf("PHY training timeout! PHY_STATUS=0x%08h", rval));
        return;
      end
    end while (!rval[3]); // train_done

    $display("[TB][%0t] PHY training completed: PHY_STATUS=0x%08h (cycles=%0d)", $time, rval, timeout);
    if (rval[4]) fail_msg("PHY training reported train_err=1!");
    if (!rval[0] || !rval[1] || !rval[2]) fail_msg("PHY PLL/ZQ/DLL lock bits not all 1!");

    // Inspect centered delays & eye margins across all byte lanes
    for (int l = 0; l < PHY_DM_W; l++) begin
      apb_write_ok(ADDR_PHY_LANE_SEL, 32'(l));
      apb_read_ok(ADDR_PHY_LANE_DLY,   dly_val);
      apb_read_ok(ADDR_PHY_EYE_MARGIN, eye_val);
      $display("[TB] Lane %0d: DLY(wr=%0d rd=%0d gate=%0d wlvl=%0d) EYE(wr=[%0d,%0d] rd=[%0d,%0d])",
               l, dly_val[31:24], dly_val[23:16], dly_val[15:8], dly_val[7:0],
               eye_val[23:16], eye_val[31:24], eye_val[7:0], eye_val[15:8]);
      if (eye_val[15:8] <= eye_val[7:0]) fail_msg($sformatf("Lane %0d zero/invalid RD eye margin", l));
      if (eye_val[31:24] <= eye_val[23:16]) fail_msg($sformatf("Lane %0d zero/invalid WR eye margin", l));
    end

    // Test csr_delay_override readback & restore
    apb_write_ok(ADDR_PHY_LANE_SEL, 32'd0);
    apb_write_ok(ADDR_PHY_LANE_DLY, {8'd15, 8'd14, 8'd12, 8'd10});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_04FD); // csr_delay_override=1, vt_track=1
    apb_read_ok(ADDR_PHY_LANE_DLY, dly_val);
    if (dly_val !== {8'd15, 8'd14, 8'd12, 8'd10}) begin
      fail_msg($sformatf("CSR delay override readback mismatch: 0x%08h", dly_val));
    end
    // Disable override so trained delays are used
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_00FD);

    // Run PHY BIST (internal loopback: bist_en=1, bist_loopback=0)
    apb_write_ok(ADDR_PHY_BIST_CFG, {16'hBEEF, 16'd32});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0180); // bist_en=1, bist_loopback=0, vt_track=1
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 2000) begin fail_msg("PHY BIST (internal) timeout"); break; end
    end while (!rval[8]);
    if (!rval[9]) fail_msg($sformatf("PHY BIST (internal) failed! STATUS=0x%08h", rval));
    apb_read_ok(ADDR_PHY_BIST_ERR, rval);
    if (rval != 0) fail_msg($sformatf("PHY BIST (internal) err_cnt=%0d", rval));

    // Disable BIST briefly then run IO loopback BIST (bist_en=1, bist_loopback=1)
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080);
    repeat (5) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0380); // bist_en=1, bist_loopback=1, vt_track=1
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 2000) begin fail_msg("PHY BIST (IO loopback) timeout"); break; end
    end while (!rval[8]);
    if (!rval[9]) fail_msg($sformatf("PHY BIST (IO loopback) failed! STATUS=0x%08h", rval));
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080); // leave vt_track enabled, bist off

    // Wait a bit for VT tracking cycles, then run AXI R/W traffic (avoiding row 0 col 0 training scratchpad)
    repeat (100) @(posedge dfi_clk);
    for (int i = 0; i < 8; i++) begin
      axi_wr_word(0, AXI_ADDR_W'('h1000 + i * 32), AXI_DATA_W'({32'hCAFE_0000 + i, 32'hBABE_0000 + i}));
    end
    for (int i = 0; i < 8; i++) begin
      axi_rd_word_chk(0, AXI_ADDR_W'('h1000 + i * 32));
    end
  endtask

  // ---------------------------------------------------------------------------
  // TEST 3: ecc_ras_scrub
  // ---------------------------------------------------------------------------
  task automatic test_ecc_ras_scrub();
    logic [31:0] rval, ecc_stat, ecc_addr;
    logic [AXI_DATA_W-1:0] wdata[], rdata[];
    logic [AXI_STRB_W-1:0] wstrb[];
    logic [1:0] resp;

    $display("=== Running TEST: ecc_ras_scrub ===");
    if (ECC_ENABLE == 0) begin
      $display("[TB] ECC_ENABLE=0 configuration: running basic DM_n partial write check instead");
      do_reset_and_init(1'b0);
      axi_wr_word(0, AXI_ADDR_W'('h40), AXI_DATA_W'(64'h1122_3344_5566_7788));
      wdata = new[1]; wstrb = new[1];
      wdata[0] = AXI_DATA_W'(64'hAABB_CCDD_EEFF_0099);
      wstrb[0] = AXI_STRB_W'(8'hF0);
      axi_write_burst(0, 4'h1, AXI_ADDR_W'('h40), 1, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
      axi_rd_word_chk(0, AXI_ADDR_W'('h40));
      return;
    end

    do_reset_and_init(1'b1);

    // 1. Clean write & read
    axi_wr_word(0, AXI_ADDR_W'('h000), AXI_DATA_W'(64'h0123_4567_89AB_CDEF));
    axi_rd_word_chk(0, AXI_ADDR_W'('h000));

    // 2. SBE injection (inj_en=1, inj_once=1, inj_type=1=SBE, bit0_pos=5)
    apb_write_ok(ADDR_CTRL_ECC_INJ, {12'd0, 8'd0, 8'd5, 2'd1, 1'b1, 1'b1});
    axi_wr_word(0, AXI_ADDR_W'('h080), AXI_DATA_W'(64'hFEDC_BA98_7654_3210));
    // Read back: SBE must be auto-corrected and match golden!
    axi_rd_word_chk(0, AXI_ADDR_W'('h080));

    apb_read_ok(ADDR_CTRL_ECC_STAT, ecc_stat);
    apb_read_ok(ADDR_CTRL_ECC_ADDR, ecc_addr);
    $display("[TB] After SBE: ECC_STAT=0x%08h ECC_ADDR=0x%08h irq_ecc_corr=%b", ecc_stat, ecc_addr, irq_ecc_corr);
    if (!ecc_stat[0] || ecc_stat[23:16] == 0) fail_msg("SBE not logged in CTRL_ECC_STAT");
    if (!irq_ecc_corr) fail_msg("irq_ecc_corr not asserted on SBE");

    // W1C clear SBE sticky & IRQ
    apb_write_ok(ADDR_CTRL_ECC_STAT, 32'h0000_0001);
    apb_write_ok(ADDR_CTRL_IRQ_STAT, 32'h0000_0002);
    apb_read_ok(ADDR_CTRL_ECC_STAT, ecc_stat);
    if (ecc_stat[0]) fail_msg("SBE sticky did not clear on W1C");

    // 3. DBE injection (inj_en=1, inj_once=1, inj_type=2=DBE, bit0=3, bit1=11)
    apb_write_ok(ADDR_CTRL_ECC_INJ, {12'd0, 8'd11, 8'd3, 2'd2, 1'b1, 1'b1});
    axi_wr_word(0, AXI_ADDR_W'('h100), AXI_DATA_W'(64'hAAAA_5555_CCCC_3333));
    axi_read_burst(0, 4'h2, AXI_ADDR_W'('h100), 1, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b0);
    if (resp !== 2'b10) fail_msg($sformatf("Expected AXI SLVERR on DBE read, got %b", resp));

    apb_read_ok(ADDR_CTRL_ECC_STAT, ecc_stat);
    $display("[TB] After DBE: ECC_STAT=0x%08h irq_ecc_uncorr=%b", ecc_stat, irq_ecc_uncorr);
    if (!ecc_stat[1] || ecc_stat[31:24] == 0) fail_msg("DBE not logged in CTRL_ECC_STAT");
    if (!irq_ecc_uncorr) fail_msg("irq_ecc_uncorr not asserted on DBE");
    apb_write_ok(ADDR_CTRL_ECC_STAT, 32'h0000_0002);
    apb_write_ok(ADDR_CTRL_IRQ_STAT, 32'h0000_0004);

    // 4. Atomic RMW partial-strobe write with ECC enabled
    axi_wr_word(0, AXI_ADDR_W'('h200), AXI_DATA_W'(64'h1111_2222_3333_4444));
    wdata = new[1]; wstrb = new[1];
    wdata[0] = AXI_DATA_W'(64'h0000_9988_7766_0000);
    wstrb[0] = AXI_STRB_W'(8'h3C); // middle 4 bytes
    axi_write_burst(0, 4'h3, AXI_ADDR_W'('h200), 1, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
    if (resp !== 2'b00) fail_msg("Atomic RMW partial write failed");
    axi_rd_word_chk(0, AXI_ADDR_W'('h200));

    // 5. Background Scrubber: write block at addr 0x000, wait for write to commit to DRAM,
    //    flip 1 bit via DRAM backdoor, enable scrubber with short interval, verify fix!
    axi_wr_word(0, AXI_ADDR_W'('h000), AXI_DATA_W'(64'hDEAD_BEEF_CAFE_BABE));
    repeat (50) @(posedge dfi_clk);
    // Backdoor flip bit 7 of rk=0, bg=0, ba=0, row=0, col=0
    u_dram.inject_bit_flip(0, 0, 0, 0, 0, 7);

    // Clear SBE status first
    apb_write_ok(ADDR_CTRL_ECC_STAT, 32'h0000_0001);
    apb_write_ok(ADDR_CTRL_IRQ_STAT, 32'h0000_0002);

    // Configure scrubber: interval=32 DFI cycles, max_blks=4
    apb_write_ok(ADDR_CTRL_SCRUB_CFG, {16'd4, 16'd32});
    // Enable scrub_en (bit 2) alongside init_start(0), ecc_en(1), fast_init(7), zqcs_en(12)
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1});

    // Wait for scrubber to detect & fix the injected bit flip
    repeat (600) @(posedge dfi_clk);

    // Disable scrubber
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1});
    apb_read_ok(ADDR_CTRL_ECC_STAT, ecc_stat);
    $display("[TB] After Scrubber: ECC_STAT=0x%08h", ecc_stat);
    if (!ecc_stat[0]) fail_msg("Scrubber did not detect backdoor-injected SBE");

    // Clear SBE sticky, then read addr 0x000 — must now be CLEAN (no new SBE)!
    apb_write_ok(ADDR_CTRL_ECC_STAT, 32'h0000_0001);
    axi_rd_word_chk(0, AXI_ADDR_W'('h000));
    apb_read_ok(ADDR_CTRL_ECC_STAT, ecc_stat);
    if (ecc_stat[0]) fail_msg("Scrubber did not write back corrected data to DRAM!");

    // 6. Queue-full contention on SCRUB_RD_REQ, SCRUB_WR_REQ, WR_RMW_RD_REQ, and rt_has_space==0
    begin
      int tmo;
      int r_cnt;
      // Pre-populate block 0x000 with mixed SBE (col 0) + DBE (col 2) in same BL8 burst,
      // and block 0x040 with SBE so scrubber exercises both (sbe && dbe -> skip WB) and SCRUB_WR_REQ!
      axi_wr_word(0, AXI_ADDR_W'('h000), AXI_DATA_W'(64'hCAFE_F00D_DEAD_BEEF));
      apb_write_ok(ADDR_CTRL_ECC_INJ, {12'd0, 8'd0, 8'd3, 2'd1, 1'b1, 1'b1});
      axi_wr_word(0, AXI_ADDR_W'('h040), AXI_DATA_W'(64'h1357_9BDF_2468_ACE0));
      repeat (40) @(posedge dfi_clk);
      u_dram.inject_bit_flip(0, 0, 0, 0, 0, 5);
      u_dram.inject_bit_flip(0, 0, 0, 0, 2, 1);
      u_dram.inject_bit_flip(0, 0, 0, 0, 2, 9);

      // Slow tRCD so 8 reads to 8 banks fill both RD_SLOTS (8) and CMD_Q (8)
      apb_write_ok(ADDR_CTRL_TIMING0, {8'd200, 8'd180, 8'd60, 8'd160});
      s_axi_rready[0] <= 1'b0;
      for (int i = 0; i < 8; i++) begin
        @(posedge dfi_clk);
        s_axi_arid[0 +: AXI_ID_W]     <= AXI_ID_W'(i);
        s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h1000 + i * 4096);
        s_axi_arlen[0 +: 8]           <= 8'd0;
        s_axi_arsize[0 +: 3]          <= 3'(FULL_SIZE);
        s_axi_arburst[0 +: 2]         <= 2'b01;
        s_axi_arqos[0 +: 4]           <= 4'd4;
        s_axi_arvalid[0]              <= 1'b1;
        do @(posedge dfi_clk); while (!s_axi_arready[0]);
        s_axi_arvalid[0]              <= 1'b0;
      end

      // Assert 9th AR while rt_cnt==8 (covers rt_has_space == 0!), then drop arvalid
      @(posedge dfi_clk);
      s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h9000);
      s_axi_arvalid[0]              <= 1'b1;
      repeat (3) @(posedge dfi_clk);
      s_axi_arvalid[0]              <= 1'b0;

      // Enable scrubber (interval=1, max_blks=4) while q_full==1 -> stalls SCRUB_RD_REQ!
      apb_write_ok(ADDR_CTRL_SCRUB_CFG, {16'd4, 16'd1});
      apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1});

      // Also push 1 partial-strobe write -> enters WR_RMW_RD_REQ while q_full==1 (!wr_req_grant)!
      @(posedge dfi_clk);
      s_axi_awid[0 +: AXI_ID_W]     <= 4'hA;
      s_axi_awaddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h200);
      s_axi_awlen[0 +: 8]           <= 8'd0;
      s_axi_awsize[0 +: 3]          <= 3'(FULL_SIZE);
      s_axi_awburst[0 +: 2]         <= 2'b01;
      s_axi_awqos[0 +: 4]           <= 4'd4;
      s_axi_awvalid[0]              <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_awready[0]);
      s_axi_awvalid[0]              <= 1'b0;

      s_axi_wdata[0 +: AXI_DATA_W]  <= AXI_DATA_W'(64'h5555_6666_7777_8888);
      s_axi_wstrb[0 +: AXI_STRB_W]  <= AXI_STRB_W'(8'h0F);
      s_axi_wlast[0]                <= 1'b1;
      s_axi_wvalid[0]               <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_wready[0]);
      s_axi_wvalid[0]               <= 1'b0;
      s_axi_wlast[0]                <= 1'b0;

      repeat (6) @(posedge dfi_clk);
      // Restore fast timings and drain all 8 reads + RMW write
      apb_write_ok(ADDR_CTRL_TIMING0, {8'd55, 8'd39, 8'd16, 8'd16});
      s_axi_bready[0] <= 1'b1;
      s_axi_rready[0] <= 1'b1;
      r_cnt = 0; tmo = 0;
      while (r_cnt < 8 && tmo < 2000) begin
        @(posedge dfi_clk);
        if (s_axi_rvalid[0] && s_axi_rready[0]) r_cnt++;
        tmo++;
      end
      tmo = 0;
      while (!s_axi_bvalid[0] && tmo < 1000) begin @(posedge dfi_clk); tmo++; end
      @(posedge dfi_clk);
      s_axi_bready[0] <= 1'b0;
      s_axi_rready[0] <= 1'b0;

      // Also stall SCRUB_WR_REQ for 2 cycles when scrubber hits SBE at block 1 (0x040)
      tmo = 0;
      while (u_dut.u_ctrl.u_maint.scrub_state != 2'd2 && tmo < 500) begin @(posedge dfi_clk); tmo++; end
      force u_dut.u_ctrl.u_maint.scrub_req_ready = 1'b0;
      tmo = 0;
      while (u_dut.u_ctrl.u_maint.scrub_state != 2'd3 && tmo < 500) begin @(posedge dfi_clk); tmo++; end
      repeat (3) @(posedge dfi_clk);
      release u_dut.u_ctrl.u_maint.scrub_req_ready;
      repeat (60) @(posedge dfi_clk);
      apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1});
      apb_write_ok(ADDR_CTRL_ECC_STAT, 32'h0000_0003);
      apb_write_ok(ADDR_CTRL_IRQ_STAT, 32'h0000_001F);
    end
  endtask

  // ---------------------------------------------------------------------------
  // TEST 4: power_maint_fgr
  // ---------------------------------------------------------------------------
  task automatic test_power_maint_fgr();
    logic [31:0] rval;
    logic [AXI_DATA_W-1:0] wdata[], rdata[];
    logic [AXI_STRB_W-1:0] wstrb[];
    logic [1:0] resp;
    int timeout;

    $display("=== Running TEST: power_maint_fgr ===");
    do_reset_and_init(ECC_ENABLE != 0);

    // Shorten tREFI so periodic REF and ZQCS happen during simulation
    apb_write_ok(ADDR_CTRL_TIMING4, {16'd160, 16'd160}); // tREFI=160 DFI, tRFC=160 CK

    // Write test data before power states
    for (int i = 0; i < 4; i++) begin
      axi_wr_word(0, AXI_ADDR_W'(i * 64), AXI_DATA_W'({32'h7777_0000 + i, 32'h8888_0000 + i}));
    end

    // 1. Test FGR 1x -> 2x -> 4x
    for (int fgr = 0; fgr <= 2; fgr++) begin
      apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, fgr[1:0], 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
      repeat (220) @(posedge dfi_clk);
    end
    // Restore FGR 1x
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});

    // 2. Self-Refresh entry & exit with data retention
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b1, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1}); // sr_req=1
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval);
      timeout++;
      if (timeout > 2000) begin fail_msg("Self-Refresh entry timeout"); break; end
    end while (!rval[2]); // sr_active
    repeat (40) @(posedge dfi_clk);
    // Exit Self-Refresh
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval);
      timeout++;
      if (timeout > 2000) begin fail_msg("Self-Refresh exit timeout"); break; end
    end while (rval[2]);

    // Verify data retention after Self-Refresh
    for (int i = 0; i < 4; i++) axi_rd_word_chk(0, AXI_ADDR_W'(i * 64));

    // 3. Power-Down entry & exit with data retention
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b1, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1}); // pd_req=1
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval);
      timeout++;
      if (timeout > 2000) begin fail_msg("Power-Down entry timeout"); break; end
    end while (!rval[3]); // pd_active
    repeat (40) @(posedge dfi_clk);
    // Exit Power-Down
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval);
      timeout++;
      if (timeout > 2000) begin fail_msg("Power-Down exit timeout"); break; end
    end while (rval[3]);

    // Verify data retention after Power-Down
    for (int i = 0; i < 4; i++) axi_rd_word_chk(0, AXI_ADDR_W'(i * 64));

    // 4. CTRL_SW_CMD: PREA(4), REF(3), ZQCS(2), ZQCL(1), MRS(0) across all ranks
    begin
      int sw_cmds[5] = '{4, 3, 2, 1, 0};
      for (int rk = 0; rk < NUM_RANKS; rk++) begin
        for (int c = 0; c < 5; c++) begin
          // [0]=go, [3:1]=cmd_type, [6:4]=mr_idx(4), [7]=rank(rk), [24:8]=addr(0)
          apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, rk[0], 3'd4, sw_cmds[c][2:0], 1'b1});
          timeout = 0;
          do begin
            apb_read_ok(ADDR_CTRL_SW_CMD, rval);
            timeout++;
            if (timeout > 2000) begin fail_msg($sformatf("SW_CMD %0d rk=%0d timeout", sw_cmds[c], rk)); break; end
          end while (rval[0]);
        end
      end
    end

    // 5. Page policies: open(0, ap=0), open(0, ap=1), closed(1, ap=0), adaptive(2, ap=0)
    for (int pp = 0; pp <= 2; pp++) begin
      apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, pp[1:0], 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
      for (int rk = 0; rk < NUM_RANKS; rk++) begin
        logic [AXI_ADDR_W-1:0] pp_addr = (AXI_ADDR_W'(rk) << (BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH))
                                       | AXI_ADDR_W'('h300 + pp * 64);
        axi_wr_word(0, pp_addr, AXI_DATA_W'(64'h5500_0000_0000_0000 + (rk << 8) + pp));
        axi_rd_word_chk(0, pp_addr);
      end
    end
    // Also exercise explicit cfg_auto_precharge=1 with open-page policy (pp=0)
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b1, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    axi_wr_word(0, AXI_ADDR_W'('h3C0), 64'h55AA_55AA_55AA_55AA);
    axi_rd_word_chk(0, AXI_ADDR_W'('h3C0));
    // Adaptive page policy (pp=2) with multi-line burst in same row (covers e_other_hit_same_row==1)
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd2, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    wdata = new[16]; wstrb = new[16];
    for (int i = 0; i < 16; i++) begin wdata[i] = 64'hAD00_0000_0000_0000 + i; wstrb[i] = {AXI_STRB_W{1'b1}}; end
    axi_write_burst(0, 4'h2, AXI_ADDR_W'('h400), 16, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
    axi_read_burst (0, 4'h2, AXI_ADDR_W'('h400), 16, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b1);

    // 6. Address map modes 0, 1, 2
    for (int mm = 0; mm <= 2; mm++) begin
      apb_write_ok(ADDR_CTRL_ADDR_MAP, {24'd0, ROW_WIDTH[3:0], 2'd0, mm[1:0]});
      axi_wr_word(0, AXI_ADDR_W'('h1000 + mm * 256), AXI_DATA_W'(64'hAA00_0000_0000_0000 + mm));
      axi_rd_word_chk(0, AXI_ADDR_W'('h1000 + mm * 256));
    end
    apb_write_ok(ADDR_CTRL_ADDR_MAP, {24'd0, ROW_WIDTH[3:0], 2'd0, 2'd0});

    // 7. BC4 mode test: lower-half (BC4), upper-half (BL8 fallback), and BC4+ECC=1 (BL8 fallback)
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1});
    axi_wr_word(0, AXI_ADDR_W'('h500), AXI_DATA_W'(64'hBC04_BC04_1234_5678));
    axi_rd_word_chk(0, AXI_ADDR_W'('h500));
    axi_wr_word(0, AXI_ADDR_W'('h510), AXI_DATA_W'(64'hBC08_BC08_8765_4321)); // upper half x32 -> BL8
    axi_rd_word_chk(0, AXI_ADDR_W'('h510));
    axi_wr_word(0, AXI_ADDR_W'('h520), AXI_DATA_W'(64'hBC10_BC10_8765_4321)); // upper half x64 -> BL8
    axi_rd_word_chk(0, AXI_ADDR_W'('h520));
    if (ECC_ENABLE != 0) begin
      apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1});
      axi_wr_word(0, AXI_ADDR_W'('h540), AXI_DATA_W'(64'hECC4_ECC4_1122_3344));
      axi_rd_word_chk(0, AXI_ADDR_W'('h540));
    end
    // Restore BL8 & ECC
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});

    // 8. Trigger VT tracking to exercise dfi_phyupd handshake
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'd32});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080); // vt_track_en=1
    repeat (250) @(posedge dfi_clk);
  endtask

  // ---------------------------------------------------------------------------
  // TEST 5: multiport_qos_hazard
  // ---------------------------------------------------------------------------
  task automatic test_multiport_qos_hazard();
    logic [AXI_DATA_W-1:0] wdata[], rdata[];
    logic [AXI_STRB_W-1:0] wstrb[];
    logic [1:0] resp;

    $display("=== Running TEST: multiport_qos_hazard ===");
    do_reset_and_init(ECC_ENABLE != 0);

    // Configure QoS weights & aging limit
    apb_write_ok(ADDR_CTRL_QOS_CFG, {8'd4, 8'd8, 8'd2, 8'd6});

    // 1. Same-address RAW / WAR / WAW hazards on port 0
    for (int i = 0; i < 8; i++) begin
      axi_wr_word(0, AXI_ADDR_W'('h400), AXI_DATA_W'({32'hFACE_0000 + i, 32'hFEED_0000 + i}));
      axi_rd_word_chk(0, AXI_ADDR_W'('h400));
    end

    // 2. Concurrent multi-port bursts with different QoS levels & burst lengths (1, 2, 4, 8, 16)
    fork
      begin
        int lens[5] = '{1, 2, 4, 8, 16};
        for (int k = 0; k < 5; k++) begin
          logic [AXI_DATA_W-1:0] wd[];
          logic [AXI_STRB_W-1:0] ws[];
          logic [AXI_DATA_W-1:0] rd[];
          logic [1:0] r;
          logic [AXI_ADDR_W-1:0] a = AXI_ADDR_W'('h2000 + k * 256);
          wd = new[lens[k]]; ws = new[lens[k]];
          for (int b = 0; b < lens[k]; b++) begin
            wd[b] = AXI_DATA_W'({32'hD000_0000 + (k << 8) + b, 32'h0000_BEEF + b});
            ws[b] = {AXI_STRB_W{1'b1}};
          end
          axi_write_burst(0, 4'h1, a, lens[k], 3'(FULL_SIZE), 2'b01, 4'd14, wd, ws, r, 1'b1);
          if (r != 2'b00) fail_msg("Port 0 concurrent write failed");
          axi_read_burst(0, 4'h1, a, lens[k], 3'(FULL_SIZE), 2'b01, 4'd14, rd, r, 1'b1);
        end
      end
      begin
        if (NUM_PORTS > 1) begin
          for (int p = 1; p < NUM_PORTS; p++) begin
            for (int k = 0; k < 4; k++) begin
              logic [AXI_DATA_W-1:0] wd[];
              logic [AXI_STRB_W-1:0] ws[];
              logic [AXI_DATA_W-1:0] rd[];
              logic [1:0] r;
              logic [AXI_ADDR_W-1:0] a = AXI_ADDR_W'('h10000 * p + k * 128);
              wd = new[4]; ws = new[4];
              for (int b = 0; b < 4; b++) begin
                wd[b] = AXI_DATA_W'({32'h1000_0000 * p + (k << 8) + b, 32'h5555_0000 + b});
                ws[b] = {AXI_STRB_W{1'b1}};
              end
              axi_write_burst(p, AXI_ID_W'(p + 2), a, 4, 3'(FULL_SIZE), 2'b01, 4'(p * 3), wd, ws, r, 1'b1);
              if (r != 2'b00) fail_msg($sformatf("Port %0d concurrent write failed", p));
              axi_read_burst(p, AXI_ID_W'(p + 2), a, 4, 3'(FULL_SIZE), 2'b01, 4'(p * 3), rd, r, 1'b1);
            end
          end
        end
      end
    join

    // 3. Unaligned & narrow bursts
    wdata = new[2]; wstrb = new[2];
    wdata[0] = AXI_DATA_W'(64'h1122_3344_5566_7788); wstrb[0] = AXI_STRB_W'(8'hFC); // addr +2
    wdata[1] = AXI_DATA_W'(64'h99AA_BBCC_DDEE_FF00); wstrb[1] = AXI_STRB_W'(8'hFF);
    axi_write_burst(0, 4'h6, AXI_ADDR_W'('h802), 2, 3'(FULL_SIZE), 2'b01, 4'd7, wdata, wstrb, resp, 1'b1);
    if (resp != 2'b00) fail_msg("Unaligned write failed");
    axi_read_burst(0, 4'h6, AXI_ADDR_W'('h802), 2, 3'(FULL_SIZE), 2'b01, 4'd7, rdata, resp, 1'b1);

    // 4. Illegal AXI tests:
    // 4a. 4KB boundary crossing -> SLVERR
    wdata = new[4]; wstrb = new[4];
    for (int i = 0; i < 4; i++) begin wdata[i] = '0; wstrb[i] = {AXI_STRB_W{1'b1}}; end
    axi_write_burst(0, 4'h7, AXI_ADDR_W'('hFF0), 4, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b0);
    if (resp !== 2'b10) fail_msg($sformatf("Expected SLVERR on 4KB-crossing write, got %b", resp));
    axi_read_burst(0, 4'h7, AXI_ADDR_W'('hFF0), 4, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b0);
    if (resp !== 2'b10) fail_msg($sformatf("Expected SLVERR on 4KB-crossing read, got %b", resp));

    // 4b. Multi-beat FIXED burst -> SLVERR (all ports to toggle awburst/arburst)
    for (int p = 0; p < NUM_PORTS; p++) begin
      axi_write_burst(p, 4'h8, AXI_ADDR_W'('h900), 2, 3'(FULL_SIZE), 2'b00, 4'd4, wdata, wstrb, resp, 1'b0);
      if (resp !== 2'b10) fail_msg($sformatf("Expected SLVERR on multi-beat FIXED write p=%0d, got %b", p, resp));
      axi_read_burst(p, 4'h8, AXI_ADDR_W'('h900), 2, 3'(FULL_SIZE), 2'b00, 4'd4, rdata, resp, 1'b0);
      if (resp !== 2'b10) fail_msg($sformatf("Expected SLVERR on multi-beat FIXED read p=%0d, got %b", p, resp));
    end

    // 4c. WRAP burst -> SLVERR (all ports to toggle awburst/arburst), then clean INCR to toggle burst[1] back to 0
    for (int p = 0; p < NUM_PORTS; p++) begin
      axi_write_burst(p, 4'h9, AXI_ADDR_W'('h900), 4, 3'(FULL_SIZE), 2'b10, 4'd4, wdata, wstrb, resp, 1'b0);
      if (resp !== 2'b10) fail_msg($sformatf("Expected SLVERR on WRAP write p=%0d, got %b", p, resp));
      axi_read_burst(p, 4'h9, AXI_ADDR_W'('h900), 4, 3'(FULL_SIZE), 2'b10, 4'd4, rdata, resp, 1'b0);
      if (resp !== 2'b10) fail_msg($sformatf("Expected SLVERR on WRAP read p=%0d, got %b", p, resp));
      // Clean INCR at +0x20 to toggle bit 5 of awaddr/araddr and return awburst/arburst[1] to 0
      axi_wr_word(p, AXI_ADDR_W'('h920 + p * 64), 64'h5A5A_0000_A5A5_0000 + p);
      axi_rd_word_chk(p, AXI_ADDR_W'('h920 + p * 64));
    end

    // 4d. Out-of-Bounds address -> DECERR on ALL ports (toggles MSBs of s_axi_awaddr/araddr)
    if (AXI_ADDR_W > USED_BITS) begin
      logic [AXI_ADDR_W-1:0] oob_addr = {AXI_ADDR_W{1'b1}};
      wdata = new[1]; wstrb = new[1];
      wdata[0] = 64'hDEAD; wstrb[0] = {AXI_STRB_W{1'b1}};
      for (int p = 0; p < NUM_PORTS; p++) begin
        axi_write_burst(p, 4'hA, oob_addr, 1, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b0);
        if (resp !== 2'b11) fail_msg($sformatf("Expected DECERR on OOB write p=%0d, got %b", p, resp));
        axi_read_burst(p, 4'hA, oob_addr, 1, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b0);
        if (resp !== 2'b11) fail_msg($sformatf("Expected DECERR on OOB read p=%0d, got %b", p, resp));
      end
    end

    // 5. Fill Read Txn FIFO (rt_cnt=8), Read Line FIFO (rl_cnt=8), Read Buffer (rb_alloc=8'hFF),
    //    and Command Queue (q_push_ready=0) by issuing 10 pipelined ARs with RREADY=0, then drain!
    begin
      s_axi_rready[0] <= 1'b0;
      for (int i = 0; i < 10; i++) begin
        @(posedge dfi_clk);
        s_axi_arid[0 +: AXI_ID_W] <= AXI_ID_W'(i);
        s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h2000 + i * 64);
        // Make i==8 a 16-beat (2-line) burst so ri_state==RI_ISSUE stalls on rb_has_free==0 && rl_has_space==0
        s_axi_arlen[0 +: 8] <= (i == 8) ? 8'd15 : 8'd0;
        s_axi_arsize[0 +: 3] <= 3'(FULL_SIZE);
        s_axi_arburst[0 +: 2] <= 2'b01; s_axi_arqos[0 +: 4] <= 4'd8;
        s_axi_arvalid[0] <= 1'b1;
        if (i == 8) begin
          repeat (4) @(posedge dfi_clk);
          // Pulse rready=1 just long enough to free 1 slot so i==8 enters RI_ISSUE, then stall!
          s_axi_rready[0] <= 1'b1;
          do @(posedge dfi_clk); while (!s_axi_arready[0]);
          s_axi_arvalid[0] <= 1'b0;
          s_axi_rready[0] <= 1'b0;
          repeat (12) @(posedge dfi_clk);
          s_axi_rready[0] <= 1'b1;
        end else begin
          if (i >= 9) begin
            repeat (4) @(posedge dfi_clk);
            s_axi_rready[0] <= 1'b1;
          end
          do @(posedge dfi_clk); while (!s_axi_arready[0]);
          s_axi_arvalid[0] <= 1'b0;
        end
      end
      s_axi_rready[0] <= 1'b1;
      repeat (300) @(posedge dfi_clk);
      s_axi_rready[0] <= 1'b0;
    end

    // 5b. Issue 8 pipelined row-conflict reads (same bank 0, rows 0..7, age_limit=2) + 1 write
    //     to toggle all 8 slots of ddr4c_cmd_queue (aged_pre, aged_act, pre_rdy, opp_cas, had_miss)
    apb_write_ok(ADDR_CTRL_QOS_CFG, {8'd4, 8'd2, 8'hAA, 8'h55});
    begin
      int row_shift = BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH;
      s_axi_rready[0] <= 1'b0;
      for (int i = 0; i < 8; i++) begin
        @(posedge dfi_clk);
        s_axi_arid[0 +: AXI_ID_W] <= AXI_ID_W'(i);
        s_axi_araddr[0 +: AXI_ADDR_W] <= (AXI_ADDR_W'(i) << row_shift);
        s_axi_arlen[0 +: 8] <= 8'd0; s_axi_arsize[0 +: 3] <= 3'(FULL_SIZE);
        s_axi_arburst[0 +: 2] <= 2'b01; s_axi_arqos[0 +: 4] <= 4'(i);
        s_axi_arvalid[0] <= 1'b1;
        do @(posedge dfi_clk); while (!s_axi_arready[0]);
        s_axi_arvalid[0] <= 1'b0;
      end
      // Also write while reads are pending in CAM
      axi_wr_word(0, AXI_ADDR_W'('h6000), 64'hABCD_1234_5678_EF00);
      s_axi_rready[0] <= 1'b1;
      repeat (300) @(posedge dfi_clk);
      s_axi_rready[0] <= 1'b0;
    end

    // 6. Concurrent BC4+ECC=0 writes across all ports with alternating QoS weights (0xFF/0x55/0xAA)
    //    and 8 pipelined rank-1 BC4 row-conflict writes to fill all 8 CAM slots in ddr4c_cmd_queue!
    apb_write_ok(ADDR_CTRL_QOS_CFG, {8'd4, 8'd2, 8'hFF, 8'hFF});
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1});
    begin
      int row_shift = BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH;
      int rk_shift  = row_shift + ROW_WIDTH;
      // Temporarily raise tRCD/tRAS so all 8 CAM slots fill with BC4 + rank 1 + row-miss writes
      apb_write_ok(ADDR_CTRL_TIMING0, {8'd120, 8'd100, 8'd40, 8'd40});
      for (int k = 0; k < 8; k++) begin
        logic [AXI_ADDR_W-1:0] a = ((NUM_RANKS > 1) ? (AXI_ADDR_W'(1) << rk_shift) : '0)
                                 | (AXI_ADDR_W'(k) << row_shift);
        logic [AXI_DATA_W-1:0] wd[]; logic [AXI_STRB_W-1:0] ws[]; logic [1:0] r;
        wd = new[1]; ws = new[1];
        wd[0] = 64'hBC40_0000_0000_0000 + k; ws[0] = {AXI_STRB_W{1'b1}};
        axi_write_burst(0, AXI_ID_W'(k), a, 1, 3'(FULL_SIZE), 2'b01, 4'd15, wd, ws, r, 1'b1);
      end
      // Also 8 pipelined rank-1 partial-strobe RMW writes with tRCD=120/tRAS=100 to toggle e_is_rmw_rd/e_is_write/e_rank
      apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
      for (int k = 0; k < 8; k++) begin
        logic [AXI_ADDR_W-1:0] a = ((NUM_RANKS > 1) ? (AXI_ADDR_W'(1) << rk_shift) : '0)
                                 | (AXI_ADDR_W'(k) << row_shift);
        logic [AXI_DATA_W-1:0] wd[]; logic [AXI_STRB_W-1:0] ws[]; logic [1:0] r;
        wd = new[1]; ws = new[1];
        wd[0] = 64'hE000_0000_0000_0000 + k; ws[0] = 8'h0F;
        axi_write_burst(0, AXI_ID_W'(k), a, 1, 3'(FULL_SIZE), 2'b01, 4'd15, wd, ws, r, 1'b1);
      end
      // Also 1 urgent QoS=15 read to toggle best_ar_urg & best_ar_score[8]
      begin
        logic [AXI_DATA_W-1:0] rd[]; logic [1:0] r;
        axi_read_burst(0, 4'hF, AXI_ADDR_W'('h2000), 1, 3'(FULL_SIZE), 2'b01, 4'd15, rd, r, 1'b1);
      end
      apb_write_ok(ADDR_CTRL_TIMING0, {8'd55, 8'd39, 8'd16, 8'd16});
    end
    // Concurrent RMW + reads (hits WR_RMW_RD_REQ !wr_req_grant)
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    fork
      begin
        for (int k = 0; k < 6; k++) begin
          logic [AXI_DATA_W-1:0] wd[]; logic [AXI_STRB_W-1:0] ws[]; logic [1:0] r;
          wd = new[1]; ws = new[1]; wd[0] = 64'h1234_5678_9ABC_DEF0 + k; ws[0] = 8'h0F;
          axi_write_burst(0, 4'h5, AXI_ADDR_W'('h6000 + k * 64), 1, 3'(FULL_SIZE), 2'b01, 4'd4, wd, ws, r, 1'b1);
        end
      end
      begin
        if (NUM_PORTS > 1) begin
          for (int k = 0; k < 6; k++)
            axi_rd_word_chk(1, AXI_ADDR_W'('h2000 + k * 64));
        end
      end
    join
    apb_write_ok(ADDR_CTRL_QOS_CFG, {8'd4, 8'd4, 8'h55, 8'hAA});
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1});
    fork
      begin
        for (int k = 0; k < 6; k++)
          axi_wr_word(0, AXI_ADDR_W'('h6000 + k * 4096), 64'hBC40_0000_0000_0000 + k);
      end
      begin
        if (NUM_PORTS > 1) begin
          for (int k = 0; k < 6; k++)
            axi_rd_word_chk(1, AXI_ADDR_W'('h2000 + k * 64));
        end
      end
    join
    apb_write_ok(ADDR_CTRL_QOS_CFG, {8'd4, 8'd4, 8'hAA, 8'h55});
    fork
      begin
        axi_wr_word(0, AXI_ADDR_W'('h7000), 64'hBC41_0000_0000_0001);
        axi_rd_word_chk(0, AXI_ADDR_W'('h7000));
      end
      begin
        if (NUM_PORTS > 1) begin
          axi_wr_word(1, AXI_ADDR_W'('h7040), 64'hBC42_0000_0000_0002);
          axi_rd_word_chk(1, AXI_ADDR_W'('h7040));
        end
      end
    join
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
  endtask

  // ---------------------------------------------------------------------------
  // TEST 6: random_stress (300+ constrained-random mixed R/W bursts)
  // ---------------------------------------------------------------------------
  task automatic test_random_stress();
    int num_ops = 320;
    logic [AXI_ADDR_W-1:0] addr_pool [32];
    int seed = 32'h2025_0618;

    $display("=== Running TEST: random_stress (%0d ops) ===", num_ops);
    do_reset_and_init(ECC_ENABLE != 0);

    // Enable concurrent refresh (moderate tREFI) and VT tracking
    apb_write_ok(ADDR_CTRL_TIMING4, {16'd400, 16'd160});
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'd256});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080);

    // Build address pool spanning multiple banks, BGs, rows, and ranks
    for (int i = 0; i < 32; i++) begin
      int rk_bit = (NUM_RANKS > 1) ? (i & 1) : 0;
      int bg_ba  = i & 15;
      int row_v  = (i >> 4) * 3;
      int col_v  = (i & 7) * 64;
      addr_pool[i] = (AXI_ADDR_W'(row_v) << (BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH + RANK_BITS))
                   | (AXI_ADDR_W'(rk_bit) << (BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH))
                   | (AXI_ADDR_W'(bg_ba) << (BYTE_OFF_W + COL_WIDTH))
                   | AXI_ADDR_W'(col_v);
    end

    // Pre-initialize pool with known writes
    for (int i = 0; i < 32; i++) begin
      axi_wr_word(i % NUM_PORTS, addr_pool[i], AXI_DATA_W'({32'h1117_0000 + i, 32'h1234_0000 + i}));
    end

    // Run constrained-random mixed R/W bursts
    for (int op = 0; op < num_ops; op++) begin
      int port = $urandom(seed) % NUM_PORTS;
      int pool_i = $urandom(seed) % 32;
      int len_sel = $urandom(seed) % 4;
      int beats = (len_sel == 0) ? 1 : (len_sel == 1) ? 2 : (len_sel == 2) ? 4 : 8;
      bit is_wr = ($urandom(seed) % 100) < 55;
      logic [3:0] qos = 4'($urandom(seed) & 15);
      logic [AXI_ID_W-1:0] id = AXI_ID_W'(($urandom(seed) & ((1 << AXI_ID_W) - 1)));
      logic [AXI_ADDR_W-1:0] a = addr_pool[pool_i];
      logic [1:0] resp;

      if (is_wr) begin
        logic [AXI_DATA_W-1:0] wd[];
        logic [AXI_STRB_W-1:0] ws[];
        wd = new[beats]; ws = new[beats];
        for (int b = 0; b < beats; b++) begin
          wd[b] = AXI_DATA_W'({$urandom(seed), $urandom(seed)});
          ws[b] = (($urandom(seed) % 4) == 0) ? AXI_STRB_W'(($urandom(seed) & ((1 << AXI_STRB_W) - 1)) | 1)
                                              : {AXI_STRB_W{1'b1}};
        end
        axi_write_burst(port, id, a, beats, 3'(FULL_SIZE), 2'b01, qos, wd, ws, resp, 1'b1);
        if (resp != 2'b00) fail_msg($sformatf("random_stress op=%0d WR resp=%b", op, resp));
      end else begin
        logic [AXI_DATA_W-1:0] rd[];
        axi_read_burst(port, id, a, beats, 3'(FULL_SIZE), 2'b01, qos, rd, resp, 1'b1);
        if (resp != 2'b00) fail_msg($sformatf("random_stress op=%0d RD resp=%b", op, resp));
      end
    end

    // Final readback sweep of all 32 pool bases
    for (int i = 0; i < 32; i++) begin
      axi_rd_word_chk(i % NUM_PORTS, addr_pool[i]);
    end
  endtask

  // ---------------------------------------------------------------------------
  // TEST 7: csr_walk_and_errors
  // ---------------------------------------------------------------------------
  task automatic test_csr_walk_and_errors();
    logic [31:0] pats[4] = '{32'h0000_0000, 32'hFFFF_FFFF, 32'hAAAA_AAAA, 32'h5555_5555};
    logic [31:0] rval, exp_val;
    logic se;

    $display("=== Running TEST: csr_walk_and_errors ===");
    dfi_rst_n <= 1'b0;
    repeat (10) @(posedge dfi_clk);
    dfi_rst_n <= 1'b1;
    repeat (5) @(posedge dfi_clk);

    // 1. Walk patterns across all writable Controller CSRs before init
    for (int pi = 0; pi < 4; pi++) begin
      logic [31:0] p = pats[pi];
      apb_write_ok(ADDR_CTRL_CFG,       p & 32'h0000_1FFE); // keep init_start=0
      apb_read_ok (ADDR_CTRL_CFG,       rval);
      exp_val = p & ((ECC_ENABLE != 0) ? 32'h0000_1FFE : 32'h0000_1FFC);
      if (rval !== exp_val) fail_msg($sformatf("CTRL_CFG walk mismatch: exp=0x%08h got=0x%08h", exp_val, rval));

      apb_write_ok(ADDR_CTRL_TIMING0,   p); apb_read_ok(ADDR_CTRL_TIMING0, rval); if (rval !== p) fail_msg("TIMING0 walk mismatch");
      apb_write_ok(ADDR_CTRL_TIMING1,   p); apb_read_ok(ADDR_CTRL_TIMING1, rval); if (rval !== p) fail_msg("TIMING1 walk mismatch");
      apb_write_ok(ADDR_CTRL_TIMING2,   p); apb_read_ok(ADDR_CTRL_TIMING2, rval); if (rval !== p) fail_msg("TIMING2 walk mismatch");
      apb_write_ok(ADDR_CTRL_TIMING3,   p); apb_read_ok(ADDR_CTRL_TIMING3, rval); if (rval !== p) fail_msg("TIMING3 walk mismatch");
      // Also exercise CWL > CL+6 corner and low CL/CWL boundary corners briefly
      if (pi == 0) begin
        apb_write_ok(ADDR_CTRL_TIMING3, {8'd20, 8'd10, 8'd18, 8'd9});
        apb_write_ok(ADDR_CTRL_MR01,    {16'h0109, 16'h0935}); // MR1[4:3]=2'b01
        apb_write_ok(ADDR_CTRL_TIMING3, {8'd4,  8'd1,  8'd18, 8'd9});
        apb_write_ok(ADDR_CTRL_MR01,    {16'h0111, 16'h0935}); // MR1[4:3]=2'b10
        apb_write_ok(ADDR_CTRL_TIMING3, {8'd4,  8'd2,  8'd18, 8'd9});
      end
      apb_write_ok(ADDR_CTRL_TIMING4,   p); apb_read_ok(ADDR_CTRL_TIMING4, rval); if (rval !== p) fail_msg("TIMING4 walk mismatch");
      apb_write_ok(ADDR_CTRL_TIMING5,   p); apb_read_ok(ADDR_CTRL_TIMING5, rval); if (rval !== p) fail_msg("TIMING5 walk mismatch");
      apb_write_ok(ADDR_CTRL_TIMING6,   p); apb_read_ok(ADDR_CTRL_TIMING6, rval); if (rval !== p) fail_msg("TIMING6 walk mismatch");
      apb_write_ok(ADDR_CTRL_DFI_TIM,   p); apb_read_ok(ADDR_CTRL_DFI_TIM, rval); if (rval !== (p & 32'h0FFF_FFFF)) fail_msg("DFI_TIM walk mismatch");
      apb_write_ok(ADDR_CTRL_MR01,      p); apb_read_ok(ADDR_CTRL_MR01,    rval); if (rval !== p) fail_msg("MR01 walk mismatch");
      apb_write_ok(ADDR_CTRL_MR23,      p); apb_read_ok(ADDR_CTRL_MR23,    rval); if (rval !== p) fail_msg("MR23 walk mismatch");
      apb_write_ok(ADDR_CTRL_MR45,      p); apb_read_ok(ADDR_CTRL_MR45,    rval); if (rval !== p) fail_msg("MR45 walk mismatch");
      apb_write_ok(ADDR_CTRL_MR6,       p); apb_read_ok(ADDR_CTRL_MR6,     rval); if (rval !== (p & 32'h0000_FFFF)) fail_msg("MR6 walk mismatch");
      apb_write_ok(ADDR_CTRL_ADDR_MAP,  p); apb_read_ok(ADDR_CTRL_ADDR_MAP,rval); if (rval !== (p & 32'h0000_00FF)) fail_msg("ADDR_MAP walk mismatch");
      apb_write_ok(ADDR_CTRL_QOS_CFG,   p); apb_read_ok(ADDR_CTRL_QOS_CFG, rval); if (rval !== p) fail_msg("QOS_CFG walk mismatch");
      apb_write_ok(ADDR_CTRL_SW_CMD,    p & 32'h01FF_FFFE); apb_read_ok(ADDR_CTRL_SW_CMD, rval);
      if (rval !== (p & 32'h01FF_FFFE)) fail_msg("SW_CMD walk mismatch");
      apb_write_ok(ADDR_CTRL_ECC_INJ,   p); apb_read_ok(ADDR_CTRL_ECC_INJ, rval); if (rval !== (p & 32'h000F_FFFF)) fail_msg("ECC_INJ walk mismatch");
      apb_write_ok(ADDR_CTRL_SCRUB_CFG, p); apb_read_ok(ADDR_CTRL_SCRUB_CFG,rval); if (rval !== p) fail_msg("SCRUB_CFG walk mismatch");
      apb_write_ok(ADDR_CTRL_IRQ_EN,    p); apb_read_ok(ADDR_CTRL_IRQ_EN,  rval); if (rval !== (p & 32'h0000_001F)) fail_msg("IRQ_EN walk mismatch");
      apb_write_ok(ADDR_CTRL_PERF_RD,   p); apb_read_ok(ADDR_CTRL_PERF_RD, rval); if (rval !== p) fail_msg("PERF_RD walk mismatch");
      apb_write_ok(ADDR_CTRL_PERF_WR,   p); apb_read_ok(ADDR_CTRL_PERF_WR, rval); if (rval !== p) fail_msg("PERF_WR walk mismatch");
      apb_write_ok(ADDR_CTRL_PERF_HIT,  p); apb_read_ok(ADDR_CTRL_PERF_HIT,rval); if (rval !== p) fail_msg("PERF_HIT walk mismatch");
      apb_write_ok(ADDR_CTRL_PERF_MISS, p); apb_read_ok(ADDR_CTRL_PERF_MISS,rval);if (rval !== p) fail_msg("PERF_MISS walk mismatch");
    end

    // Read all Controller RO registers
    apb_read_ok(ADDR_CTRL_ID,        rval);
    apb_read_ok(ADDR_CTRL_STATUS,    rval);
    apb_read_ok(ADDR_CTRL_ECC_STAT,  rval);
    apb_read_ok(ADDR_CTRL_ECC_ADDR,  rval);
    apb_read_ok(ADDR_CTRL_IRQ_STAT,  rval);
    apb_read_ok(ADDR_CTRL_PERF_RD,   rval);
    apb_read_ok(ADDR_CTRL_PERF_WR,   rval);
    apb_read_ok(ADDR_CTRL_PERF_HIT,  rval);
    apb_read_ok(ADDR_CTRL_PERF_MISS, rval);

    // 2. Walk patterns across all writable PHY CSRs including all indirect lanes
    for (int pi = 0; pi < 4; pi++) begin
      logic [31:0] p = pats[pi];
      // Keep train_start=0 (bit 1), bist_en=0 (bit 8), csr_delay_override=1 (bit 10)
      apb_write_ok(ADDR_PHY_CTRL,     (p & 32'h0000_06FD) | 32'h0000_0400);
      apb_read_ok (ADDR_PHY_CTRL,     rval);
      apb_write_ok(ADDR_PHY_BIST_CFG, p); apb_read_ok(ADDR_PHY_BIST_CFG, rval); if (rval !== p) fail_msg("PHY_BIST_CFG walk mismatch");
      apb_write_ok(ADDR_PHY_VREF_CFG, p); apb_read_ok(ADDR_PHY_VREF_CFG, rval);
      apb_write_ok(ADDR_PHY_VT_CFG,   p); apb_read_ok(ADDR_PHY_VT_CFG,   rval);
      for (int l = 0; l < PHY_DM_W; l++) begin
        apb_write_ok(ADDR_PHY_LANE_SEL, 32'(l));
        apb_read_ok (ADDR_PHY_LANE_SEL, rval);
        apb_write_ok(ADDR_PHY_LANE_DLY, p);
        apb_read_ok (ADDR_PHY_LANE_DLY, rval);
        if (rval !== p) fail_msg($sformatf("PHY_LANE_DLY lane %0d walk mismatch: exp=0x%08h got=0x%08h", l, p, rval));
      end
    end
    // Out-of-range lane_sel clamp check
    apb_write_ok(ADDR_PHY_LANE_SEL, 32'h0000_000F);
    apb_read_ok (ADDR_PHY_LANE_DLY, rval);
    apb_read_ok (ADDR_PHY_EYE_MARGIN, rval);
    apb_read_ok (ADDR_PHY_ID, rval);
    apb_read_ok (ADDR_PHY_STATUS, rval);
    apb_read_ok (ADDR_PHY_BIST_ERR, rval);

    // 3. Strict APB3 unmapped & unaligned decode error checks (pslverr == 1)
    begin
      logic [11:0] bad_addrs[13] = '{
        12'h070, 12'h1FC, 12'h001, 12'h002, 12'h003,
        12'h228, 12'h3FC, 12'h201, 12'h202, 12'h203,
        12'h400, 12'h800, 12'hC00
      };
      for (int i = 0; i < 13; i++) begin
        apb_read(bad_addrs[i], rval, se);
        if (!se) fail_msg($sformatf("Expected pslverr on APB read 0x%03h", bad_addrs[i]));
        apb_write(bad_addrs[i], 32'h1234_5678, se);
        if (!se) fail_msg($sformatf("Expected pslverr on APB write 0x%03h", bad_addrs[i]));
      end
      // Shared-bus unselected APB cycle (psel=0 while penable=1 & pwrite=1) must be ignored cleanly
      @(posedge dfi_clk);
      psel <= 1'b0; penable <= 1'b1; pwrite <= 1'b1; paddr <= ADDR_CTRL_CFG; pwdata <= 32'hDEAD_BEEF;
      @(posedge dfi_clk);
      paddr <= ADDR_PHY_CTRL;
      @(posedge dfi_clk);
      paddr <= 12'h400;
      @(posedge dfi_clk);
      penable <= 1'b0; pwrite <= 1'b0; paddr <= 12'd0; pwdata <= 32'd0;
      @(posedge dfi_clk);
    end

    // 3b. DFT Collar test: scan reset mux bypass & scan_en observability
    begin
      // Toggle dft_scan_en while dft_scan_mode==0 -> dft_scan_obs must stay 0
      dft_scan_en <= 1'b1;
      @(posedge dfi_clk);
      dft_scan_en <= 1'b0;
      @(posedge dfi_clk);
      apb_write_ok(ADDR_CTRL_QOS_CFG, 32'h1234_5678);
      dft_scan_mode <= 1'b1;
      dft_rst_n     <= 1'b1;
      @(posedge dfi_clk);
      // Pulse functional dfi_rst_n low while dft_scan_mode=1 -> must be bypassed!
      dfi_rst_n <= 1'b0;
      repeat (4) @(posedge dfi_clk);
      dfi_rst_n <= 1'b1;
      @(posedge dfi_clk);
      apb_read_ok(ADDR_CTRL_QOS_CFG, rval);
      if (rval !== 32'h1234_5678) fail_msg($sformatf("DFT scan_mode failed to bypass dfi_rst_n: got 0x%08h", rval));

      // Toggle dft_scan_en 0->1->0 and check scan observability on unmapped prdata[0]
      dft_scan_en <= 1'b1;
      apb_read(12'h400, rval, se);
      if (rval[0] !== 1'b1) fail_msg("Expected dft_scan_obs=1 on prdata[0] when dft_scan_mode=1 & dft_scan_en=1");
      dft_scan_en <= 1'b0;
      apb_read(12'h400, rval, se);
      if (rval[0] !== 1'b0) fail_msg("Expected dft_scan_obs=0 on prdata[0] when dft_scan_en=0");

      // Pulse dft_rst_n low while dft_scan_mode=1 -> must reset controller CSRs!
      dft_rst_n <= 1'b0;
      repeat (4) @(posedge dfi_clk);
      dft_rst_n <= 1'b1;
      dft_scan_mode <= 1'b0;
      repeat (2) @(posedge dfi_clk);
      apb_read_ok(ADDR_CTRL_QOS_CFG, rval);
      if (rval !== 32'h0820_0404) fail_msg($sformatf("DFT dft_rst_n failed to reset CSRs: got 0x%08h", rval));
    end

    // 4. Clean reset + init, verify IRQ & ddr_alert_n propagation and W1C
    do_reset_and_init(ECC_ENABLE != 0);
    apb_write_ok(ADDR_CTRL_IRQ_EN, 32'h0000_001F);
    apb_read_ok(ADDR_CTRL_IRQ_STAT, rval);
    if (!rval[0] || !irq) fail_msg($sformatf("Expected init_done IRQ, stat=0x%08h irq=%b", rval, irq));
    apb_write_ok(ADDR_CTRL_IRQ_STAT, 32'h0000_001F);
    repeat (2) @(posedge dfi_clk);
    if (irq) fail_msg("Expected irq=0 after W1C clear");

    // Pulse ddr_alert_n low from DRAM model
    u_dram.ddr_alert_n = 1'b0;
    repeat (4) @(posedge dfi_clk);
    u_dram.ddr_alert_n = 1'b1;
    repeat (2) @(posedge dfi_clk);
    apb_read_ok(ADDR_CTRL_IRQ_STAT, rval);
    if (!rval[4] || !irq) fail_msg($sformatf("Expected alert_n IRQ, stat=0x%08h irq=%b", rval, irq));
    apb_write_ok(ADDR_CTRL_IRQ_STAT, 32'h0000_0010);
    repeat (2) @(posedge dfi_clk);
    if (irq) fail_msg("Expected irq=0 after alert_n W1C clear");

    // 5. Malformed AXI WLAST protocol error check (awlen=1 2-beat burst with early wlast on beat 0 -> SLVERR)
    begin
      int tmo;
      @(posedge dfi_clk);
      s_axi_awid[0 +: AXI_ID_W]     <= 4'hE;
      s_axi_awaddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h400);
      s_axi_awlen[0 +: 8]           <= 8'd1;
      s_axi_awsize[0 +: 3]          <= 3'(FULL_SIZE);
      s_axi_awburst[0 +: 2]         <= 2'b01;
      s_axi_awqos[0 +: 4]           <= 4'd2;
      s_axi_awvalid[0]              <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_awready[0]);
      s_axi_awvalid[0]              <= 1'b0;

      // Beat 0: early wlast=1 (mismatch with wr_last_beat=0)
      s_axi_wdata[0 +: AXI_DATA_W]  <= AXI_DATA_W'(64'h1111_1111_1111_1111);
      s_axi_wstrb[0 +: AXI_STRB_W]  <= {AXI_STRB_W{1'b1}};
      s_axi_wlast[0]                <= 1'b1;
      s_axi_wvalid[0]               <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_wready[0]);
      // Beat 1: missing wlast=0 (mismatch with wr_last_beat=1)
      s_axi_wdata[0 +: AXI_DATA_W]  <= AXI_DATA_W'(64'h2222_2222_2222_2222);
      s_axi_wlast[0]                <= 1'b0;
      do @(posedge dfi_clk); while (!s_axi_wready[0]);
      s_axi_wvalid[0]               <= 1'b0;

      s_axi_bready[0]               <= 1'b1;
      tmo = 0;
      while (!s_axi_bvalid[0] && tmo < 1000) begin @(posedge dfi_clk); tmo++; end
      if (s_axi_bresp[0 +: 2] !== 2'b10) begin
        fail_msg($sformatf("Expected SLVERR (2'b10) on malformed WLAST, got %b", s_axi_bresp[0 +: 2]));
      end
      @(posedge dfi_clk);
      s_axi_bready[0]               <= 1'b0;
    end
  endtask

  // ---------------------------------------------------------------------------
  // TEST 8: addr_bank_toggle_stress
  // ---------------------------------------------------------------------------
  task automatic test_addr_bank_toggle_stress();
    logic [15:0] row_pats[4] = '{16'h0000, 16'hFFFF, 16'hAAAA, 16'h5555};
    logic [9:0]  col_pats[4] = '{10'h000, 10'h3F8, 10'h2A8, 10'h150};
    logic [63:0] dat_pats[4] = '{64'h0000_0000_0000_0000, 64'hFFFF_FFFF_FFFF_FFFF,
                                 64'hAAAA_AAAA_AAAA_AAAA, 64'h5555_5555_5555_5555};
    logic [AXI_DATA_W-1:0] wdata[], rdata[];
    logic [AXI_STRB_W-1:0] wstrb[];
    logic [1:0] resp;

    $display("=== Running TEST: addr_bank_toggle_stress ===");
    // Exercise AWVALID/ARVALID before st_init_done == 1 (must stall ready=0)
    dfi_rst_n <= 1'b0;
    repeat (10) @(posedge dfi_clk);
    dfi_rst_n <= 1'b1;
    repeat (2) @(posedge dfi_clk);
    s_axi_awvalid[0] <= 1'b1; s_axi_arvalid[0] <= 1'b1;
    repeat (2) @(posedge dfi_clk);
    if (s_axi_awready[0] || s_axi_arready[0]) fail_msg("AXI ready asserted before init_done");
    s_axi_awvalid[0] <= 1'b0; s_axi_arvalid[0] <= 1'b0;

    do_reset_and_init(ECC_ENABLE != 0);

    // 1. Open ALL banks across ALL ranks simultaneously (32 banks on 2-rank -> toggles active_banks_cnt[5])
    if (NUM_RANKS > 1) begin
      apb_write_ok(ADDR_CTRL_TIMING4, {16'd65000, 16'd420});
      for (int rk = 0; rk < NUM_RANKS; rk++) begin
        for (int bk = 0; bk < 16; bk++) begin
          logic [AXI_ADDR_W-1:0] a = (AXI_ADDR_W'(rk) << (BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH))
                                   | (AXI_ADDR_W'(bk) << (BYTE_OFF_W + COL_WIDTH));
          axi_wr_word(0, a, 64'h32B0_0000_0000_0000 + rk * 16 + bk);
        end
      end
      apb_write_ok(ADDR_CTRL_TIMING4, {16'd2340, 16'd420});
    end

    // 1b. All 16 banks x all ranks x 4 row/col/data toggle patterns x all ports/IDs/QoS
    for (int rk = 0; rk < NUM_RANKS; rk++) begin
      for (int bk = 0; bk < 16; bk++) begin
        for (int pi = 0; pi < 4; pi++) begin
          logic [AXI_ADDR_W-1:0] a;
          int port = (bk + pi) % NUM_PORTS;
          logic [AXI_ID_W-1:0] id = AXI_ID_W'(bk);
          logic [3:0] qos = 4'(bk);
          a = (AXI_ADDR_W'(row_pats[pi]) << (BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH + RANK_BITS))
            | (AXI_ADDR_W'(rk)           << (BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH))
            | (AXI_ADDR_W'(bk)           << (BYTE_OFF_W + COL_WIDTH))
            | (AXI_ADDR_W'(col_pats[pi]) << BYTE_OFF_W);
          wdata = new[1]; wstrb = new[1];
          wdata[0] = AXI_DATA_W'(dat_pats[pi] ^ {32'(bk), 32'(rk)});
          wstrb[0] = {AXI_STRB_W{1'b1}};
          axi_write_burst(port, id, a, 1, 3'(FULL_SIZE), 2'b01, qos, wdata, wstrb, resp, 1'b1);
          if (resp != 2'b00) fail_msg($sformatf("bank_toggle WR failed rk=%0d bk=%0d pi=%0d", rk, bk, pi));
          axi_read_burst(port, id, a, 1, 3'(FULL_SIZE), 2'b01, qos, rdata, resp, 1'b1);
          if (resp != 2'b00) fail_msg($sformatf("bank_toggle RD failed rk=%0d bk=%0d pi=%0d", rk, bk, pi));
        end
      end
    end

    // 2. Exercise all 3 map_mode values with high & low address bits
    for (int mm = 0; mm <= 2; mm++) begin
      apb_write_ok(ADDR_CTRL_ADDR_MAP, {24'd0, ROW_WIDTH[3:0], 2'd0, mm[1:0]});
      for (int pi = 0; pi < 4; pi++) begin
        logic [AXI_ADDR_W-1:0] a;
        a = (AXI_ADDR_W'(row_pats[pi]) << (BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH + RANK_BITS))
          | (AXI_ADDR_W'(pi)           << (BYTE_OFF_W + COL_WIDTH))
          | (AXI_ADDR_W'(col_pats[pi]) << BYTE_OFF_W);
        axi_wr_word(0, a, AXI_DATA_W'(dat_pats[pi]));
        axi_rd_word_chk(0, a);
      end
    end
    apb_write_ok(ADDR_CTRL_ADDR_MAP, {24'd0, ROW_WIDTH[3:0], 2'd0, 2'd0});

    // 3. Full 8-beat (64B) data toggle sweep across all 8 DRAM beats (0x00, 0xFF, 0xAA, 0x55) + all ports
    for (int pi = 0; pi < 4; pi++) begin
      wdata = new[8]; wstrb = new[8];
      for (int b = 0; b < 8; b++) begin
        wdata[b] = AXI_DATA_W'(dat_pats[pi]);
        wstrb[b] = {AXI_STRB_W{1'b1}};
      end
      axi_write_burst(0, AXI_ID_W'(pi), AXI_ADDR_W'('h2C00 + pi * 64), 8, 3'(FULL_SIZE), 2'b01, 4'd8, wdata, wstrb, resp, 1'b1);
      axi_read_burst (0, AXI_ID_W'(pi), AXI_ADDR_W'('h2C00 + pi * 64), 8, 3'(FULL_SIZE), 2'b01, 4'd8, rdata, resp, 1'b1);
    end
    for (int p = 0; p < NUM_PORTS; p++) begin
      for (int pi = 0; pi < 4; pi++) begin
        wdata = new[1]; wstrb = new[1];
        wdata[0] = AXI_DATA_W'(dat_pats[pi]); wstrb[0] = {AXI_STRB_W{1'b1}};
        axi_write_burst(p, AXI_ID_W'(pi * 5), AXI_ADDR_W'('h2E00 + p * 64 + pi * 8), 1, 3'(FULL_SIZE), 2'b01, 4'(pi * 5), wdata, wstrb, resp, 1'b1);
        axi_read_burst (p, AXI_ID_W'(pi * 5), AXI_ADDR_W'('h2E00 + p * 64 + pi * 8), 1, 3'(FULL_SIZE), 2'b01, 4'(pi * 5), rdata, resp, 1'b1);
      end
      // Toggle high OOB address bits [35:32] and ID/QoS on every port
      if (AXI_ADDR_W > USED_BITS) begin
        logic [AXI_ADDR_W-1:0] oob_pats[3] = '{AXI_ADDR_W'('hF_0000_0000), AXI_ADDR_W'('hA_AAAA_AA00), AXI_ADDR_W'('h5_5555_5500)};
        for (int oi = 0; oi < 3; oi++) begin
          wdata = new[1]; wstrb = new[1]; wdata[0] = '0; wstrb[0] = {AXI_STRB_W{1'b1}};
          axi_write_burst(p, 4'hF, oob_pats[oi], 1, 3'(FULL_SIZE), 2'b01, 4'hF, wdata, wstrb, resp, 1'b0);
          if (resp !== 2'b11) fail_msg("Expected DECERR on high OOB WR");
          axi_read_burst (p, 4'hF, oob_pats[oi], 1, 3'(FULL_SIZE), 2'b01, 4'hF, rdata, resp, 1'b0);
          if (resp !== 2'b11) fail_msg("Expected DECERR on high OOB RD");
        end
      end
    end

    // 3b. Toggle upper awlen/arlen bits [7:4], wstrb, and awsize/arsize on ALL ports
    begin
      int big_lens[2] = '{171, 86}; // awlen = 0xAA, 0x55
      for (int p = 0; p < NUM_PORTS; p++) begin
        for (int k = 0; k < 2; k++) begin
          wdata = new[big_lens[k]]; wstrb = new[big_lens[k]];
          for (int b = 0; b < big_lens[k]; b++) begin
            wdata[b] = {8{b[7:0]}};
            wstrb[b] = (AXI_STRB_W'(1) << (b & (AXI_STRB_W - 1)));
          end
          axi_write_burst(p, 4'hE, AXI_ADDR_W'('h2000 + p * 512 + k * 256), big_lens[k], 3'd0, 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
          axi_read_burst (p, 4'hE, AXI_ADDR_W'('h2000 + p * 512 + k * 256), big_lens[k], 3'd0, 2'b01, 4'd4, rdata, resp, 1'b1);
        end
        // Toggle wstrb=0xAA/0x55/0x00 and awsize/arsize=0..4 on every port
        wdata = new[1]; wstrb = new[1];
        wdata[0] = 64'hAAAA_AAAA_AAAA_AAAA; wstrb[0] = 8'hAA;
        axi_write_burst(p, 4'h1, AXI_ADDR_W'('h2800 + p * 64), 1, 3'd2, 2'b01, 4'd2, wdata, wstrb, resp, 1'b1);
        wdata[0] = 64'h5555_5555_5555_5555; wstrb[0] = 8'h55;
        axi_write_burst(p, 4'h2, AXI_ADDR_W'('h2800 + p * 64), 1, 3'd1, 2'b01, 4'd5, wdata, wstrb, resp, 1'b1);
        axi_read_burst (p, 4'h2, AXI_ADDR_W'('h2800 + p * 64), 1, 3'd2, 2'b01, 4'd5, rdata, resp, 1'b1);
        axi_read_burst (p, 4'h2, AXI_ADDR_W'('h2800 + p * 64), 1, 3'd1, 2'b01, 4'd5, rdata, resp, 1'b1);
        axi_write_burst(p, 4'h3, AXI_ADDR_W'('h2840 + p * 64), 1, 3'd4, 2'b01, 4'd9, wdata, wstrb, resp, 1'b0);
        axi_read_burst (p, 4'h3, AXI_ADDR_W'('h2840 + p * 64), 1, 3'd4, 2'b01, 4'd9, rdata, resp, 1'b0);
        // Toggle low address bits [2:0] and burst types (00, 10, 11) + bad_size&4KB on every port
        axi_write_burst(p, 4'h4, AXI_ADDR_W'('h2807 + p * 64), 1, 3'd0, 2'b00, 4'd1, wdata, wstrb, resp, 1'b0);
        axi_read_burst (p, 4'h4, AXI_ADDR_W'('h2807 + p * 64), 1, 3'd0, 2'b00, 4'd1, rdata, resp, 1'b0);
        axi_write_burst(p, 4'h5, AXI_ADDR_W'('h2805 + p * 64), 1, 3'd0, 2'b10, 4'd2, wdata, wstrb, resp, 1'b0);
        axi_read_burst (p, 4'h5, AXI_ADDR_W'('h2805 + p * 64), 1, 3'd0, 2'b10, 4'd2, rdata, resp, 1'b0);
        axi_write_burst(p, 4'h6, AXI_ADDR_W'('h2FF8),          2, 3'd4, 2'b11, 4'd3, wdata, wstrb, resp, 1'b0);
        axi_read_burst (p, 4'h6, AXI_ADDR_W'('h2FF8),          2, 3'd4, 2'b11, 4'd3, rdata, resp, 1'b0);
      end
    end

    // 4. Cover all AXI burst lengths (1, 2, 4, 8, 16), sizes (1B, 2B, 4B, full), unaligned, FIXED/WRAP/OOB
    begin
      int lens[5] = '{1, 2, 4, 8, 16};
      for (int k = 0; k < 5; k++) begin
        wdata = new[lens[k]]; wstrb = new[lens[k]];
        for (int b = 0; b < lens[k]; b++) begin
          wdata[b] = AXI_DATA_W'(dat_pats[b & 3] ^ 64'(k * 17 + b));
          wstrb[b] = {AXI_STRB_W{1'b1}};
        end
        axi_write_burst(0, AXI_ID_W'(k), AXI_ADDR_W'('h3000 + k * 256), lens[k], 3'(FULL_SIZE), 2'b01, 4'(k * 3), wdata, wstrb, resp, 1'b1);
        axi_read_burst (0, AXI_ID_W'(k), AXI_ADDR_W'('h3000 + k * 256), lens[k], 3'(FULL_SIZE), 2'b01, 4'(k * 3), rdata, resp, 1'b1);
      end
    end

    // Narrow 1B, 2B, 4B
    wdata = new[1]; wstrb = new[1];
    wdata[0] = 64'h0000_0000_0000_00A5; wstrb[0] = 8'h01;
    axi_write_burst(0, 4'h1, AXI_ADDR_W'('h3800), 1, 3'd0, 2'b01, 4'd1, wdata, wstrb, resp, 1'b1);
    axi_read_burst (0, 4'h1, AXI_ADDR_W'('h3800), 1, 3'd0, 2'b01, 4'd1, rdata, resp, 1'b1);
    wdata[0] = 64'h0000_0000_5A5A_0000; wstrb[0] = 8'h0C;
    axi_write_burst(0, 4'h2, AXI_ADDR_W'('h3802), 1, 3'd1, 2'b01, 4'd6, wdata, wstrb, resp, 1'b1);
    axi_read_burst (0, 4'h2, AXI_ADDR_W'('h3802), 1, 3'd1, 2'b01, 4'd6, rdata, resp, 1'b1);
    wdata[0] = 64'hDEADBEEF_00000000; wstrb[0] = 8'hF0;
    axi_write_burst(0, 4'h3, AXI_ADDR_W'('h3804), 1, 3'd2, 2'b01, 4'd14, wdata, wstrb, resp, 1'b1);
    axi_read_burst (0, 4'h3, AXI_ADDR_W'('h3804), 1, 3'd2, 2'b01, 4'd14, rdata, resp, 1'b1);

    // Unaligned 2-beat burst
    wdata = new[2]; wstrb = new[2];
    wdata[0] = 64'hAABB_CCDD_EEFF_0000; wstrb[0] = 8'hFC;
    wdata[1] = 64'h1122_3344_5566_7788; wstrb[1] = 8'hFF;
    axi_write_burst(0, 4'h4, AXI_ADDR_W'('h3902), 2, 3'(FULL_SIZE), 2'b01, 4'd8, wdata, wstrb, resp, 1'b1);
    axi_read_burst (0, 4'h4, AXI_ADDR_W'('h3902), 2, 3'(FULL_SIZE), 2'b01, 4'd8, rdata, resp, 1'b1);

    // Illegal FIXED (len=2), WRAP (len=4), RESERVED burst (2'b11), oversized size (3'd4), OOB
    axi_write_burst(0, 4'h5, AXI_ADDR_W'('h3A00), 2, 3'(FULL_SIZE), 2'b00, 4'd4, wdata, wstrb, resp, 1'b0);
    if (resp !== 2'b10) fail_msg("Expected SLVERR on FIXED len=2");
    axi_read_burst (0, 4'h6, AXI_ADDR_W'('h3A00), 4, 3'(FULL_SIZE), 2'b10, 4'd4, rdata, resp, 1'b0);
    if (resp !== 2'b10) fail_msg("Expected SLVERR on WRAP");
    axi_read_burst (0, 4'h6, AXI_ADDR_W'('h3A00), 1, 3'(FULL_SIZE), 2'b11, 4'd4, rdata, resp, 1'b0);
    if (resp !== 2'b10) fail_msg("Expected SLVERR on RESERVED burst 2'b11");
    axi_read_burst (0, 4'h6, AXI_ADDR_W'('h3FF0), 1, 3'd4, 2'b01, 4'd4, rdata, resp, 1'b0);
    if (resp !== 2'b10) fail_msg("Expected SLVERR on oversized size=4");
    if (AXI_ADDR_W > USED_BITS) begin
      logic [AXI_ADDR_W-1:0] oob_a = (AXI_ADDR_W'(1) << USED_BITS);
      wdata = new[1]; wstrb = new[1]; wdata[0] = '0; wstrb[0] = {AXI_STRB_W{1'b1}};
      axi_write_burst(0, 4'h7, oob_a, 1, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b0);
      if (resp !== 2'b11) fail_msg("Expected DECERR on OOB WR");
      axi_read_burst (0, 4'h7, oob_a, 1, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b0);
      if (resp !== 2'b11) fail_msg("Expected DECERR on OOB RD");
    end

    // 5. AXI WVALID bubble, BREADY backpressure, and RREADY backpressure (normal + error)
    begin
      // Normal write with WVALID bubble and delayed BREADY
      @(posedge dfi_clk);
      s_axi_awid[0 +: AXI_ID_W] <= 4'hB; s_axi_awaddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h3B00);
      s_axi_awlen[0 +: 8] <= 8'd1; s_axi_awsize[0 +: 3] <= 3'(FULL_SIZE); s_axi_awburst[0 +: 2] <= 2'b01;
      s_axi_awqos[0 +: 4] <= 4'd4; s_axi_awvalid[0] <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_awready[0]);
      s_axi_awvalid[0] <= 1'b0;
      repeat (2) @(posedge dfi_clk); // WVALID bubble in WR_DATA
      s_axi_wdata[0 +: AXI_DATA_W] <= 64'h1111_2222_3333_4444; s_axi_wstrb[0 +: AXI_STRB_W] <= {AXI_STRB_W{1'b1}};
      s_axi_wlast[0] <= 1'b0; s_axi_wvalid[0] <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_wready[0]);
      s_axi_wvalid[0] <= 1'b0;
      repeat (2) @(posedge dfi_clk); // second WVALID bubble
      s_axi_wdata[0 +: AXI_DATA_W] <= 64'h5555_6666_7777_8888; s_axi_wlast[0] <= 1'b1; s_axi_wvalid[0] <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_wready[0]);
      s_axi_wvalid[0] <= 1'b0; s_axi_wlast[0] <= 1'b0;
      do @(posedge dfi_clk); while (!s_axi_bvalid[0]);
      repeat (2) @(posedge dfi_clk); // BREADY backpressure in WR_RESP
      s_axi_bready[0] <= 1'b1; @(posedge dfi_clk); s_axi_bready[0] <= 1'b0;

      // Error write (WRAP) with WVALID bubble in WR_ERR_DRAIN
      s_axi_awid[0 +: AXI_ID_W] <= 4'hC; s_axi_awaddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h3B40);
      s_axi_awlen[0 +: 8] <= 8'd1; s_axi_awsize[0 +: 3] <= 3'(FULL_SIZE); s_axi_awburst[0 +: 2] <= 2'b10;
      s_axi_awvalid[0] <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_awready[0]);
      s_axi_awvalid[0] <= 1'b0;
      repeat (2) @(posedge dfi_clk); // WVALID bubble in WR_ERR_DRAIN
      s_axi_wlast[0] <= 1'b0; s_axi_wvalid[0] <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_wready[0]);
      s_axi_wlast[0] <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_wready[0]);
      s_axi_wvalid[0] <= 1'b0; s_axi_wlast[0] <= 1'b0;
      s_axi_bready[0] <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_bvalid[0]);
      s_axi_bready[0] <= 1'b0;

      // Normal read with RREADY backpressure in RR_DATA
      s_axi_arid[0 +: AXI_ID_W] <= 4'hD; s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h3B00);
      s_axi_arlen[0 +: 8] <= 8'd0; s_axi_arsize[0 +: 3] <= 3'(FULL_SIZE); s_axi_arburst[0 +: 2] <= 2'b01;
      s_axi_arvalid[0] <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_arready[0]);
      s_axi_arvalid[0] <= 1'b0;
      do @(posedge dfi_clk); while (!s_axi_rvalid[0]);
      repeat (2) @(posedge dfi_clk); // RREADY backpressure
      s_axi_rready[0] <= 1'b1; @(posedge dfi_clk); s_axi_rready[0] <= 1'b0;

      // Error read (WRAP) with RREADY backpressure in RR_ERR
      s_axi_arid[0 +: AXI_ID_W] <= 4'hE; s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h3B00);
      s_axi_arlen[0 +: 8] <= 8'd0; s_axi_arsize[0 +: 3] <= 3'(FULL_SIZE); s_axi_arburst[0 +: 2] <= 2'b10;
      s_axi_arvalid[0] <= 1'b1;
      do @(posedge dfi_clk); while (!s_axi_arready[0]);
      s_axi_arvalid[0] <= 1'b0;
      do @(posedge dfi_clk); while (!s_axi_rvalid[0]);
      repeat (2) @(posedge dfi_clk); // RREADY backpressure in RR_ERR
      s_axi_rready[0] <= 1'b1; @(posedge dfi_clk); s_axi_rready[0] <= 1'b0;
    end
  endtask

  // ---------------------------------------------------------------------------
  // TEST 9: ecc_all_bits_and_scrub
  // ---------------------------------------------------------------------------
  task automatic test_ecc_all_bits_and_scrub();
    logic [31:0] ecc_stat;
    logic [AXI_DATA_W-1:0] wdata[], rdata[];
    logic [AXI_STRB_W-1:0] wstrb[];
    logic [1:0] resp;

    $display("=== Running TEST: ecc_all_bits_and_scrub ===");
    if (ECC_ENABLE == 0) begin
      do_reset_and_init(1'b0);
      axi_wr_word(0, AXI_ADDR_W'('h100), 64'hFFFF_FFFF_FFFF_FFFF);
      for (int b = 0; b < AXI_STRB_W; b++) begin
        wdata = new[1]; wstrb = new[1];
        wdata[0] = 64'h55AA_55AA_55AA_55AA;
        wstrb[0] = (AXI_STRB_W'(1) << b);
        axi_write_burst(0, 4'h1, AXI_ADDR_W'('h100), 1, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
        axi_rd_word_chk(0, AXI_ADDR_W'('h100));
      end
      return;
    end

    do_reset_and_init(1'b1);

    // 1. SBE across EVERY bit position 0..PHY_DQ_W-1 (all data bits + all ECC check bits)
    begin
      for (int bpos = 0; bpos < PHY_DQ_W; bpos++) begin
        logic [AXI_ADDR_W-1:0] a = AXI_ADDR_W'('h400 + (bpos & 7) * 64);
        apb_write_ok(ADDR_CTRL_ECC_INJ, {12'd0, 8'd0, bpos[7:0], 2'd1, 1'b1, 1'b1});
        axi_wr_word(0, a, AXI_DATA_W'({32'hA5A5_0000 + bpos, 32'h5A5A_0000 + bpos}));
        axi_rd_word_chk(0, a);
      end
    end

    // 1b. High-address SBE to toggle all bits of r_ecc_addr / ecc_err_addr
    begin
      logic [AXI_ADDR_W-1:0] mask_used = (AXI_ADDR_W'(1) << USED_BITS) - 1;
      logic [AXI_ADDR_W-1:0] hi_addrs[3] = '{
        AXI_ADDR_W'('hFFFF_FFC0) & mask_used,
        AXI_ADDR_W'('hAAAA_AAC0) & mask_used,
        AXI_ADDR_W'('h5555_5540) & mask_used
      };
      for (int i = 0; i < 3; i++) begin
        apb_write_ok(ADDR_CTRL_ECC_INJ, {12'd0, 8'd0, 8'd4, 2'd1, 1'b1, 1'b1});
        axi_wr_word(0, hi_addrs[i], 64'hCAFE_BABE_1234_5678 ^ 64'(i));
        axi_rd_word_chk(0, hi_addrs[i]);
      end
    end

    // 2. Continuous SBE injection (inj_once=0) across 2 writes then disable
    apb_write_ok(ADDR_CTRL_ECC_INJ, {12'd0, 8'd0, 8'd9, 2'd1, 1'b0, 1'b1});
    axi_wr_word(0, AXI_ADDR_W'('hC00), 64'h1234_5678_9ABC_DEF0);
    axi_wr_word(0, AXI_ADDR_W'('hC40), 64'h0FED_CBA9_8765_4321);
    apb_write_ok(ADDR_CTRL_ECC_INJ, 32'd0);
    axi_rd_word_chk(0, AXI_ADDR_W'('hC00));
    axi_rd_word_chk(0, AXI_ADDR_W'('hC40));

    // 2b. Saturate r_sbe_cnt (255) by pipelining 220 quick reads to SBE line 0xC00
    begin
      s_axi_rready[0] <= 1'b1;
      for (int i = 0; i < 220; i++) begin
        @(posedge dfi_clk);
        s_axi_arid[0 +: AXI_ID_W] <= AXI_ID_W'(i & 15);
        s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('hC00);
        s_axi_arlen[0 +: 8] <= 8'd0; s_axi_arsize[0 +: 3] <= 3'(FULL_SIZE);
        s_axi_arburst[0 +: 2] <= 2'b01; s_axi_arqos[0 +: 4] <= 4'd4;
        s_axi_arvalid[0] <= 1'b1;
        do @(posedge dfi_clk); while (!s_axi_arready[0]);
        s_axi_arvalid[0] <= 1'b0;
      end
      repeat (80) @(posedge dfi_clk);
      s_axi_rready[0] <= 1'b0;
    end

    // 3. DBE across diverse pairs (including p1_raw==p0, p0==38/71, and out-of-range >=72)
    begin
      int dbe_p0[8] = '{0, 8, 20, 32, 5, 38, 71, 75};
      int dbe_p1[8] = '{1, 15, 31, 39, 5, 38, 71, 75};
      for (int i = 0; i < 8; i++) begin
        logic [AXI_ADDR_W-1:0] a = AXI_ADDR_W'('hE00 + i * 64);
        apb_write_ok(ADDR_CTRL_ECC_INJ, {12'd0, dbe_p1[i][7:0], dbe_p0[i][7:0], 2'd2, 1'b1, 1'b1});
        axi_wr_word(0, a, 64'hDEAD_BEEF_CAFE_0000 + i);
        axi_read_burst(0, 4'h2, a, 1, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b0);
        if (resp !== 2'b10) fail_msg($sformatf("Expected SLVERR on DBE pair %0d", i));
      end
    end

    // 3b. All 8 DRAM beats SBE, all 8 DRAM beats DBE, and mixed (beat 0 SBE + beat 1 DBE)
    begin
      int bl8_bytes = DQ_WIDTH;
      int beats_per_blk = bl8_bytes / (AXI_DATA_W / 8);
      int c_sbe = ('h1400 >> BYTE_OFF_W) & ((1 << COL_WIDTH) - 1);
      int ba_sbe = ('h1400 >> (BYTE_OFF_W + COL_WIDTH)) & ((1 << BA_WIDTH) - 1);
      int bg_sbe = ('h1400 >> (BYTE_OFF_W + COL_WIDTH + BA_WIDTH)) & ((1 << BG_WIDTH) - 1);
      int c_dbe = ('h1440 >> BYTE_OFF_W) & ((1 << COL_WIDTH) - 1);
      int ba_dbe = ('h1440 >> (BYTE_OFF_W + COL_WIDTH)) & ((1 << BA_WIDTH) - 1);
      int bg_dbe = ('h1440 >> (BYTE_OFF_W + COL_WIDTH + BA_WIDTH)) & ((1 << BG_WIDTH) - 1);
      int c_mix = ('h1480 >> BYTE_OFF_W) & ((1 << COL_WIDTH) - 1);
      int ba_mix = ('h1480 >> (BYTE_OFF_W + COL_WIDTH)) & ((1 << BA_WIDTH) - 1);
      int bg_mix = ('h1480 >> (BYTE_OFF_W + COL_WIDTH + BA_WIDTH)) & ((1 << BG_WIDTH) - 1);
      wdata = new[beats_per_blk]; wstrb = new[beats_per_blk];
      for (int b = 0; b < beats_per_blk; b++) begin wdata[b] = 64'h0123_4567_89AB_CDEF ^ 64'(b); wstrb[b] = {AXI_STRB_W{1'b1}}; end
      axi_write_burst(0, 4'h2, AXI_ADDR_W'('h1400), beats_per_blk, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
      axi_write_burst(0, 4'h2, AXI_ADDR_W'('h1440), beats_per_blk, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
      axi_write_burst(0, 4'h2, AXI_ADDR_W'('h1480), beats_per_blk, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
      repeat (60) @(posedge dfi_clk);
      for (int bt = 0; bt < 8; bt++) begin
        // 1-bit flip on every beat 0..7 (half on data, half on check bit)
        u_dram.inject_bit_flip(0, bg_sbe, ba_sbe, 0, c_sbe + bt, (bt < 4) ? bt : (DQ_WIDTH + bt - 4));
        // 2-bit flip on every beat 0..7
        u_dram.inject_bit_flip(0, bg_dbe, ba_dbe, 0, c_dbe + bt, 0);
        u_dram.inject_bit_flip(0, bg_dbe, ba_dbe, 0, c_dbe + bt, 1);
      end
      // Mixed: beat 0 SBE + beat 1 2-bit DBE (guaranteed (|beat_sbe) && (|beat_dbe))
      u_dram.inject_bit_flip(0, bg_mix, ba_mix, 0, c_mix + 0, 2);
      u_dram.inject_bit_flip(0, bg_mix, ba_mix, 0, c_mix + 1, 0);
      u_dram.inject_bit_flip(0, bg_mix, ba_mix, 0, c_mix + 1, 1);
      axi_read_burst(0, 4'h2, AXI_ADDR_W'('h1400), beats_per_blk, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b1);
      if (resp !== 2'b00) fail_msg("Expected OKAY on 8-beat SBE read");
      axi_read_burst(0, 4'h2, AXI_ADDR_W'('h1440), beats_per_blk, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b0);
      if (resp !== 2'b10) fail_msg("Expected SLVERR on 8-beat DBE read");
      axi_read_burst(0, 4'h2, AXI_ADDR_W'('h1480), beats_per_blk, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b0);
      if (resp !== 2'b10) fail_msg("Expected SLVERR on mixed SBE+DBE read");
    end

    // 3c. 8 pipelined reads to DBE-corrupted line 0xE00 with RREADY=0 to toggle all 8 bits of rb_dbe[7:0],
    //     followed by 250 pipelined reads to saturate r_dbe_cnt (255)
    begin
      s_axi_rready[0] <= 1'b0;
      for (int i = 0; i < 8; i++) begin
        @(posedge dfi_clk);
        s_axi_arid[0 +: AXI_ID_W] <= AXI_ID_W'(i);
        s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('hE00);
        s_axi_arlen[0 +: 8] <= 8'd0; s_axi_arsize[0 +: 3] <= 3'(FULL_SIZE);
        s_axi_arburst[0 +: 2] <= 2'b01; s_axi_arqos[0 +: 4] <= 4'd4;
        s_axi_arvalid[0] <= 1'b1;
        do @(posedge dfi_clk); while (!s_axi_arready[0]);
        s_axi_arvalid[0] <= 1'b0;
      end
      repeat (80) @(posedge dfi_clk);
      s_axi_rready[0] <= 1'b1;
      for (int i = 0; i < 250; i++) begin
        @(posedge dfi_clk);
        s_axi_arid[0 +: AXI_ID_W] <= AXI_ID_W'(i & 15);
        s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('hE00);
        s_axi_arlen[0 +: 8] <= 8'd0; s_axi_arsize[0 +: 3] <= 3'(FULL_SIZE);
        s_axi_arburst[0 +: 2] <= 2'b01; s_axi_arqos[0 +: 4] <= 4'd4;
        s_axi_arvalid[0] <= 1'b1;
        do @(posedge dfi_clk); while (!s_axi_arready[0]);
        s_axi_arvalid[0] <= 1'b0;
      end
      repeat (100) @(posedge dfi_clk);
      // Now issue 8 pipelined CLEAN reads with RREADY=0 to toggle rb_dbe[7:0] back 1->0!
      s_axi_rready[0] <= 1'b0;
      for (int i = 0; i < 8; i++) begin
        @(posedge dfi_clk);
        s_axi_arid[0 +: AXI_ID_W] <= AXI_ID_W'(i);
        s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h400);
        s_axi_arlen[0 +: 8] <= 8'd0; s_axi_arsize[0 +: 3] <= 3'(FULL_SIZE);
        s_axi_arburst[0 +: 2] <= 2'b01; s_axi_arqos[0 +: 4] <= 4'd4;
        s_axi_arvalid[0] <= 1'b1;
        do @(posedge dfi_clk); while (!s_axi_arready[0]);
        s_axi_arvalid[0] <= 1'b0;
      end
      repeat (80) @(posedge dfi_clk);
      s_axi_rready[0] <= 1'b1;
      repeat (80) @(posedge dfi_clk);
      s_axi_rready[0] <= 1'b0;
    end

    // 4. Partial-strobe RMW on every byte lane + RMW hitting a DBE line -> SLVERR
    axi_wr_word(0, AXI_ADDR_W'('h1000), 64'h0102_0304_0506_0708);
    for (int b = 0; b < AXI_STRB_W; b++) begin
      wdata = new[1]; wstrb = new[1];
      wdata[0] = 64'hF0E1_D2C3_B4A5_9687;
      wstrb[0] = (AXI_STRB_W'(1) << b);
      axi_write_burst(0, 4'h3, AXI_ADDR_W'('h1000), 1, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
      if (resp !== 2'b00) fail_msg($sformatf("RMW byte %0d failed", b));
    end
    axi_rd_word_chk(0, AXI_ADDR_W'('h1000));

    // RMW on DBE-corrupted line (addr 0xE00 already has DBE)
    wdata = new[1]; wstrb = new[1];
    wdata[0] = 64'h1122_3344_5566_7788; wstrb[0] = 8'h0F;
    axi_write_burst(0, 4'h4, AXI_ADDR_W'('hE00), 1, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b0);
    if (resp !== 2'b10) fail_msg($sformatf("Expected SLVERR on RMW hitting DBE, got %b", resp));

    // 5. Background scrubber hitting full 64B blocks (0xFFFF, 0x0000, 0xAAAA, 0x5555) with SBE + DBE
    begin
      logic [63:0] spats[4] = '{64'hFFFF_FFFF_FFFF_FFFF, 64'h0000_0000_0000_0000,
                                64'hAAAA_AAAA_AAAA_AAAA, 64'h5555_5555_5555_5555};
      int bl8_bytes = DQ_WIDTH; // 32 for x32, 64 for x64
      int beats_per_blk = bl8_bytes / (AXI_DATA_W / 8);
      for (int blk = 0; blk < 4; blk++) begin
        wdata = new[beats_per_blk]; wstrb = new[beats_per_blk];
        for (int b = 0; b < beats_per_blk; b++) begin
          wdata[b] = spats[blk];
          wstrb[b] = {AXI_STRB_W{1'b1}};
        end
        axi_write_burst(0, 4'h5, AXI_ADDR_W'(blk * bl8_bytes), beats_per_blk, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
      end
      // Block 4 for DBE
      axi_wr_word(0, AXI_ADDR_W'(4 * bl8_bytes), 64'h9999_AAAA_BBBB_CCCC);
      repeat (60) @(posedge dfi_clk);
      // Inject 1-bit flip on blocks 0..3 (cols 0, 8, 16, 24) and 2-bit flip on block 4 (col 32)
      u_dram.inject_bit_flip(0, 0, 0, 0, 0,  3);
      u_dram.inject_bit_flip(0, 0, 0, 0, 8,  5);
      u_dram.inject_bit_flip(0, 0, 0, 0, 16, 7);
      u_dram.inject_bit_flip(0, 0, 0, 0, 24, 9);
      u_dram.inject_bit_flip(0, 0, 0, 0, 32, 2);
      u_dram.inject_bit_flip(0, 0, 0, 0, 32, 10);
    end

    // Also briefly test CTRL_IRQ_EN=0 while SBE/DBE sticky bits are set (covers irq_stat & irq_en = 1 & 0)
    apb_write_ok(ADDR_CTRL_IRQ_EN, 32'h0000_0000);
    repeat (2) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_IRQ_EN, 32'h0000_001F);

    // Briefly test scrub_en=1 with max_blks=0 and with ecc_en=0
    apb_write_ok(ADDR_CTRL_SCRUB_CFG, {16'd0, 16'd8});
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1});
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_SCRUB_CFG, {16'd5, 16'd8});
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1});
    repeat (4) @(posedge dfi_clk);

    // Now enable scrubber with ecc_en=1 and sweep all 5 blocks (+ wraparound) with concurrent AXI traffic
    // so SCRUB_RD_REQ and SCRUB_WR_REQ hit scrub_req_ready==0!
    apb_write_ok(ADDR_CTRL_ECC_STAT, 32'h0000_0003);
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1});
    for (int k = 0; k < 24; k++) begin
      axi_wr_word(0, AXI_ADDR_W'('h1200 + (k & 3) * 64), 64'h5C0B_0000_0000_0000 + k);
    end
    repeat (1800) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1});
    apb_read_ok(ADDR_CTRL_ECC_STAT, ecc_stat);
    $display("[TB] Scrubber sweep ECC_STAT=0x%08h", ecc_stat);

    // 5b. 256-block scrubber sweep (interval=1) to toggle scrub_blk_idx[7:0] & scrub_req_blk_idx[7:0],
    //     plus 1-block scrubber wraparound on SCRUB_WR_REQ (max_blks=1 with SBE on block 0)
    apb_write_ok(ADDR_CTRL_SCRUB_CFG, {16'd256, 16'd1});
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1});
    repeat (6000) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1});
    u_dram.inject_bit_flip(0, 0, 0, 0, 0, 4);
    apb_write_ok(ADDR_CTRL_SCRUB_CFG, {16'd1, 16'd4});
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1});
    repeat (250) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1});

    // 6. Exercise ecc_en=0 with inj_en=1 (SBE/DBE), partial strobes (toggles ddr_dm_n), & 8-beat non-zero write+read
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1});
    apb_write_ok(ADDR_CTRL_ECC_INJ, {12'd0, 8'd1, 8'd0, 2'd1, 1'b0, 1'b1});
    wdata = new[8]; wstrb = new[8];
    for (int b = 0; b < 8; b++) begin
      wdata[b] = 64'h0000_0000_0000_0001; // bit 0=1 -> odd-weight Hsiao col -> ^dec_syn==1 on every beat 0..7
      wstrb[b] = {AXI_STRB_W{1'b1}};
    end
    axi_write_burst(0, 4'h6, AXI_ADDR_W'('h1800), 8, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
    repeat (40) @(posedge dfi_clk); // allow CMD_WR (enc_valid) to fire while ecc_en=0 & inj_type=1
    apb_write_ok(ADDR_CTRL_ECC_INJ, {12'd0, 8'd1, 8'd0, 2'd2, 1'b0, 1'b1});
    axi_write_burst(0, 4'h6, AXI_ADDR_W'('h1840), 8, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
    repeat (40) @(posedge dfi_clk); // allow CMD_WR (enc_valid) to fire while ecc_en=0 & inj_type=2
    apb_write_ok(ADDR_CTRL_ECC_INJ, 32'd0);
    // Partial strobes with ecc_en=0 to toggle all ddr_dm_n lanes
    wdata = new[1]; wstrb = new[1];
    wdata[0] = 64'hAAAA_AAAA_AAAA_AAAA; wstrb[0] = 8'hAA;
    axi_write_burst(0, 4'h6, AXI_ADDR_W'('h1880), 1, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
    wdata[0] = 64'h5555_5555_5555_5555; wstrb[0] = 8'h55;
    axi_write_burst(0, 4'h6, AXI_ADDR_W'('h1880), 1, 3'(FULL_SIZE), 2'b01, 4'd4, wdata, wstrb, resp, 1'b1);
    axi_read_burst (0, 4'h6, AXI_ADDR_W'('h1800), 8, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b1);
    axi_read_burst (0, 4'h6, AXI_ADDR_W'('h1840), 8, 3'(FULL_SIZE), 2'b01, 4'd4, rdata, resp, 1'b1);
    // Single-beat read with ecc_en=0, bc4_en=0 (covers !cfg_bc4_en && !cfg_ecc_en && ri_fits_bc4)
    axi_rd_word_chk(0, AXI_ADDR_W'('h1880));
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1});
  endtask

  // ---------------------------------------------------------------------------
  // TEST 10: phy_train_corners
  // ---------------------------------------------------------------------------
  task automatic test_phy_train_corners();
    logic [31:0] rval;
    int timeout;

    $display("=== Running TEST: phy_train_corners ===");
    // 0. Boot-time training via dfi_init_start (PHY_CTRL.train_en=1 before CTRL_CFG.init_start=1)
    dfi_rst_n <= 1'b0;
    repeat (10) @(posedge dfi_clk);
    dfi_rst_n <= 1'b1;
    repeat (2) @(posedge dfi_clk);
    // Enable train_en=1, all stages off (00000) so dfi_init_start triggers ST_IDLE->ST_WAIT_LOCK(!analog_ready)->ST_DONE
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0001);
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval); timeout++;
      if (timeout > 5000) begin fail_msg("Boot-time PHY train init timeout"); return; end
    end while (!rval[0]);

    // 1. Exercise all training stage enable combinations to cover every FSM branch
    begin
      // Bits [6:2] = {vref, wreye, rdeye, gate, wlvl}
      logic [4:0] combos[9] = '{5'b00000, 5'b00001, 5'b00010, 5'b00100,
                                5'b01000, 5'b00101, 5'b01001, 5'b01010, 5'b11111};
      for (int c = 0; c < 9; c++) begin
        apb_write_ok(ADDR_PHY_CTRL, {25'd0, combos[c], 1'b1, 1'b1}); // train_en=1, train_start=1
        timeout = 0;
        do begin
          apb_read_ok(ADDR_PHY_STATUS, rval);
          timeout++;
          if (timeout > 15000) begin
            fail_msg($sformatf("PHY train combo %b timeout! STATUS=0x%08h", combos[c], rval));
            return;
          end
        end while (!rval[3]);
        if (rval[4]) fail_msg($sformatf("Unexpected train_err on combo %b", combos[c]));
        // Clear train_start before next combo
        apb_write_ok(ADDR_PHY_CTRL, {25'd0, combos[c], 1'b0, 1'b1});
        repeat (4) @(posedge dfi_clk);
      end
    end

    // 1b. Post-init APB re-training while DRAM banks are OPEN & tRAS active (verifies ST_PHYUPD CMD_PREA quiesce!)
    apb_write_ok(ADDR_CTRL_TIMING0, {8'd120, 8'd100, 8'd16, 8'd16});
    axi_wr_word(0, AXI_ADDR_W'('h2000), AXI_DATA_W'(64'hCAFE_BABE_1234_5678));
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b00001, 1'b1, 1'b1}); // wlvl re-train with open bank!
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval); timeout++;
      if (timeout > 15000) begin fail_msg("Open-bank PHY re-train timeout"); return; end
    end while (!rval[3]);
    if (rval[4]) fail_msg("Unexpected train_err on open-bank re-train");
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0001);
    apb_write_ok(ADDR_CTRL_TIMING0, {8'd55, 8'd39, 8'd16, 8'd16});
    axi_rd_word_chk(0, AXI_ADDR_W'('h2000));

    // 1c. Read-Eye training when MR3[2]=1 (MPR already enabled via SW_CMD -> ST_RDEYE_MR3_ON -> ST_RDEYE_RD_CMD!)
    for (int rk = 0; rk < NUM_RANKS; rk++) begin
      apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 3'd0, 14'h0004, rk[0], 3'd3, 3'd0, 1'b1});
      timeout = 0; do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);
    end
    apb_write_ok(ADDR_CTRL_MR23, {16'h0004, 16'h0218});
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b00100, 1'b1, 1'b1}); // rdeye with mpr_is_enabled=1
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval); timeout++;
      if (timeout > 15000) begin fail_msg("Pre-enabled MPR rdeye timeout"); return; end
    end while (!rval[3]);
    if (rval[4]) fail_msg("Unexpected train_err on pre-enabled MPR rdeye");
    apb_write_ok(ADDR_CTRL_MR23, {16'h0000, 16'h0218});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0001);
    repeat (4) @(posedge dfi_clk);

    // 1d. Write-leveling no-edge error corner (wlvl_found == 0 -> sts_train_err = 1, with MR1[7]=1)
    apb_write_ok(ADDR_CTRL_MR01, {16'h0181, 16'h0935});
    force u_dut.u_phy.u_io_macro.io_wlvl_dq_fb = '0;
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b00001, 1'b1, 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval); timeout++;
      if (timeout > 15000) begin fail_msg("PHY wlvl err corner timeout"); return; end
    end while (!rval[3]);
    release u_dut.u_phy.u_io_macro.io_wlvl_dq_fb;
    apb_write_ok(ADDR_CTRL_MR01, {16'h0101, 16'h0935});
    if (!rval[4]) fail_msg("Expected sts_train_err=1 when io_wlvl_dq_fb stuck at 0");
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0001);
    repeat (4) @(posedge dfi_clk);

    // 1e. Multi-rank asymmetric window intersection & disjoint-rank error check (when NUM_RANKS > 1)
    if (NUM_RANKS > 1) begin
      // Rank 1 narrower window [12..15] on lane 0 -> acc_win_left < win_best_left & acc_win_right > win_best_right
      apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b01110, 1'b1, 1'b1}); // gate + rdeye + wreye
      fork
        begin
          repeat (3) @(posedge dfi_clk);
          while (!u_dut.u_phy.u_train_engine.sts_train_done) begin
            @(posedge dfi_clk);
            if (u_dut.u_phy.u_train_engine.train_rank_idx == 1'b1 &&
                (u_dut.u_phy.u_train_engine.tap_cnt <= 6'd11 || u_dut.u_phy.u_train_engine.tap_cnt >= 6'd16)) begin
              force u_dut.u_phy.u_io_macro.io_rx_valid[3:0] = 4'b0000;
            end else begin
              release u_dut.u_phy.u_io_macro.io_rx_valid[3:0];
            end
          end
          release u_dut.u_phy.u_io_macro.io_rx_valid[3:0];
        end
        begin
          timeout = 0;
          do begin
            apb_read_ok(ADDR_PHY_STATUS, rval); timeout++;
            if (timeout > 20000) begin fail_msg("2-rank asymmetric window train timeout"); break; end
          end while (!rval[3]);
        end
      join
      release u_dut.u_phy.u_io_macro.io_rx_valid[3:0];
      if (rval[4]) fail_msg("Unexpected train_err on 2-rank overlapping asymmetric window");
      apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0001);
      repeat (4) @(posedge dfi_clk);

      // Rank 1 completely blocked on lane 0 -> disjoint rank window error
      apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b01110, 1'b1, 1'b1});
      fork
        begin
          repeat (3) @(posedge dfi_clk);
          while (!u_dut.u_phy.u_train_engine.sts_train_done) begin
            @(posedge dfi_clk);
            if (u_dut.u_phy.u_train_engine.train_rank_idx == 1'b1)
              force u_dut.u_phy.u_io_macro.io_rx_valid[3:0] = 4'b0000;
            else
              release u_dut.u_phy.u_io_macro.io_rx_valid[3:0];
          end
          release u_dut.u_phy.u_io_macro.io_rx_valid[3:0];
        end
        begin
          timeout = 0;
          do begin
            apb_read_ok(ADDR_PHY_STATUS, rval); timeout++;
            if (timeout > 20000) begin fail_msg("2-rank disjoint window train timeout"); break; end
          end while (!rval[3]);
        end
      join
      release u_dut.u_phy.u_io_macro.io_rx_valid[3:0];
      if (!rval[4]) fail_msg("Expected sts_train_err=1 on 2-rank disjoint window");
      apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0001);
      repeat (4) @(posedge dfi_clk);
    end

    // 2. train_err corner: force impossible Vref (0, outside [20..52]) with vref_en=0 (both RDEYE and WREYE)
    apb_write_ok(ADDR_PHY_VREF_CFG, 32'h0000_0000);
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b00100, 1'b1, 1'b1}); // rdeye only, vref=0
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 15000) begin fail_msg("PHY train_err rdeye corner timeout"); return; end
    end while (!rval[3]);
    if (!rval[4]) fail_msg("Expected sts_train_err=1 with out-of-window Vref=0 (rdeye)");
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b01000, 1'b0, 1'b1});
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b01000, 1'b1, 1'b1}); // wreye only, vref=0
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 15000) begin fail_msg("PHY train_err wreye corner timeout"); return; end
    end while (!rval[3]);
    if (!rval[4]) fail_msg("Expected sts_train_err=1 with out-of-window Vref=0 (wreye)");
    // 2b. Toggle train_rx_vref_val & train_dram_vref_val across 0x00, 0x7F, 0x55, 0x2A via 0-stage train_start
    begin
      logic [6:0] vpats[4] = '{7'h00, 7'h7F, 7'h55, 7'h2A};
      for (int vi = 0; vi < 4; vi++) begin
        apb_write_ok(ADDR_PHY_VREF_CFG, {17'd0, vpats[vi], 1'b0, vpats[vi]});
        apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0003); // train_start=1, train_en=1, 0 stages
        repeat (6) @(posedge dfi_clk);
        apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0001);
        repeat (2) @(posedge dfi_clk);
      end
    end
    // Restore nominal Vref (36) and re-run full training -> must PASS
    apb_write_ok(ADDR_PHY_VREF_CFG, {17'd0, 7'd36, 1'b0, 7'd36});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_00FF);
    repeat (4) @(posedge dfi_clk); // train_active is now 1
    // Assert bist_en=1 while train_active=1 (covers BIST_IDLE !train_active == 0)
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_03FF);
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_00FF);
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 15000) begin fail_msg("PHY re-train timeout"); return; end
    end while (!rval[3]);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000);
    if (rval[4]) fail_msg("Expected sts_train_err=0 after restoring Vref");

    // 2c. Split-window Vref training (inject 1-tap dip at tap_cnt==8 during RXVREF & TXVREF)
    //     Covers vref_best_w!=0 when !vref_in_pass AND (cur_w <= vref_best_w) on second window!
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b11100, 1'b1, 1'b1}); // rdeye+wreye+vref
    fork
      begin
        int dips = 0;
        timeout = 0;
        while (dips < 2 && timeout < 20000) begin
          @(posedge dfi_clk); timeout++;
          if ((u_dut.u_phy.u_train_engine.state == 6'd21 || u_dut.u_phy.u_train_engine.state == 6'd41) &&
              u_dut.u_phy.u_train_engine.tap_cnt == 6'd8) begin
            force u_dut.u_phy.u_io_macro.io_rx_valid = '0;
            repeat (14) @(posedge dfi_clk);
            release u_dut.u_phy.u_io_macro.io_rx_valid;
            dips++;
            repeat (40) @(posedge dfi_clk);
          end
        end
      end
      begin
        timeout = 0;
        do begin
          apb_read_ok(ADDR_PHY_STATUS, rval); timeout++;
          if (timeout > 15000) begin fail_msg("PHY split-vref timeout"); break; end
        end while (!rval[3]);
      end
    join
    release u_dut.u_phy.u_io_macro.io_rx_valid;
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000);

    // 3. VT tracking with drift up (+1) and drift down (-1), both with override=0 and override=1
    //    Also toggle vt_timer[15:0] with 0xFFFF/0xAAAA/0x5555 and cover cfg_vt_interval==0
    apb_write_ok(ADDR_PHY_VT_CFG, 32'd0);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080); // vt_track_en=1, interval=0
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'hFFFF});
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'hAAAA});
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'h5555});
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'd4});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080); // vt_track_en=1, override=0
    // Drift UP to +16 then DOWN to -16 to toggle ALL 8 bits of vt_net_offset & sts_vt_drift_status!
    u_dut.u_phy.u_io_macro.io_vt_drift_dir = 2'b01; // drift up
    repeat (260) @(posedge dfi_clk);
    u_dut.u_phy.u_io_macro.io_vt_drift_dir = 2'b10; // drift down
    repeat (520) @(posedge dfi_clk);
    // Also count vt_timer up to 4096 to toggle vt_timer[11:0]
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'd4096});
    repeat (4120) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'd24});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0480); // vt_track_en=1, csr_delay_override=1
    u_dut.u_phy.u_io_macro.io_vt_drift_dir = 2'b01;
    repeat (120) @(posedge dfi_clk);
    u_dut.u_phy.u_io_macro.io_vt_drift_dir = 2'b10;
    repeat (120) @(posedge dfi_clk);
    u_dut.u_phy.u_io_macro.io_vt_drift_dir = 2'b00; // neutral
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080);
    repeat (40) @(posedge dfi_clk);

    // 4. BIST error detection path (inject mismatch during IO loopback BIST: bist_loopback=0)
    //    Use 8192 beats with all RX DQ forced to 0 to toggle sts_bist_err_cnt[15:0] & bist_tx/rx_cnt[13:0]
    apb_write_ok(ADDR_PHY_BIST_CFG, {16'hCAFE, 16'd8192});
    force u_dut.u_phy.u_io_macro.io_rx_dq_beats = '0;
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0180); // bist_en=1, bist_loopback=0 (IO loopback)
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 15000) begin fail_msg("PHY BIST err timeout"); break; end
    end while (!rval[8]);
    release u_dut.u_phy.u_io_macro.io_rx_dq_beats;
    if (rval[9]) fail_msg("Expected BIST fail (pass=0) when RX DQ forced");
    apb_read_ok(ADDR_PHY_BIST_ERR, rval);
    if (rval == 0) fail_msg("Expected non-zero PHY_BIST_ERR");
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080);
    repeat (4) @(posedge dfi_clk);

    // 5. BIST with default seed=0 & len=0 (internal loopback PASS) + BIST timeout path
    apb_write_ok(ADDR_PHY_BIST_CFG, 32'h0000_0000);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0380); // bist_en=1, bist_loopback=1 (internal)
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 2000) begin fail_msg("PHY BIST default timeout"); break; end
    end while (!rval[8]);
    if (!rval[9]) fail_msg("Expected BIST pass with default seed/len");
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080);
    repeat (4) @(posedge dfi_clk);

    // 5b. Run rdeye+vref with csr_delay_override=1 and centered delays (covers train_vref_upd && !cfg_csr_delay_override)
    for (int l = 0; l < PHY_DM_W; l++) begin
      apb_write_ok(ADDR_PHY_LANE_SEL, 32'(l));
      apb_write_ok(ADDR_PHY_LANE_DLY, {8'(15 + l), 8'(14 + l), 8'(12 + l), 8'(10 + l)});
    end
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0453); // override=1, vref=1, rdeye=1, train_start=1, train_en=1
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval); timeout++;
      if (timeout > 15000) begin fail_msg("PHY override train timeout"); return; end
    end while (!rval[3]);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000);

    // 5c. Abort VT_REQ -> VT_IDLE deterministically by putting controller in Self-Refresh
    //     so dfi_phyupd_ack stays 0 while dfi_phyupd_req=1 (also covers lp_req && dfi_phyupd_req & lp_req && bist_active!)
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b1, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1}); // sr_req=1
    timeout = 0;
    do begin apb_read_ok(ADDR_CTRL_STATUS, rval); timeout++; end while (!rval[2] && timeout < 2000);
    // Run brief internal BIST and 0-stage train_active during SR (covers lp_req && bist_active & lp_req && train_active)
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0003); // 0 stages -> train_active=1 briefly without AC override
    repeat (6) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000);
    apb_write_ok(ADDR_PHY_BIST_CFG, {16'h1111, 16'd4});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0300);
    repeat (10) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000);
    // Trigger VT_REQ during SR -> dfi_phyupd_ack stays 0 -> disable vt_track_en -> VT_REQ -> VT_IDLE!
    apb_write_ok(ADDR_PHY_VT_CFG, {8'd0, 8'd4, 16'd4});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080); // vt_track_en=1
    timeout = 0;
    while (!u_dut.dfi_phyupd_req && timeout < 500) begin @(posedge dfi_clk); timeout++; end
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000); // vt_track_en=0 -> VT_REQ -> VT_IDLE
    // Exit Self-Refresh
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    timeout = 0;
    do begin apb_read_ok(ADDR_CTRL_STATUS, rval); timeout++; end while (rval[2] && timeout < 2000);

    // 5c2. Training RX timeout paths (GATE, RDEYE+VREF, WREYE+VREF) with io_rx_valid suppressed
    force u_dut.u_phy.u_io_macro.io_rx_valid = '0;
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b00010, 1'b1, 1'b1}); // gate only -> timeout -> train_err=1
    timeout = 0;
    do begin apb_read_ok(ADDR_PHY_STATUS, rval); timeout++; end while (!rval[3] && timeout < 15000);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0001);
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b10100, 1'b1, 1'b1}); // rdeye+vref -> timeout -> train_err=1
    timeout = 0;
    do begin apb_read_ok(ADDR_PHY_STATUS, rval); timeout++; end while (!rval[3] && timeout < 15000);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0001);
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_CTRL, {25'd0, 5'b11000, 1'b1, 1'b1}); // wreye+vref -> timeout -> train_err=1
    timeout = 0;
    do begin apb_read_ok(ADDR_PHY_STATUS, rval); timeout++; end while (!rval[3] && timeout < 15000);
    release u_dut.u_phy.u_io_macro.io_rx_valid;
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000);

    // 5d. Abort BIST mid-run (BIST_RUN -> BIST_IDLE with 0xFFFF/0xAAAA/0x5555 len toggle, and BIST_WAIT -> BIST_IDLE)
    begin
      logic [15:0] blens[3] = '{16'hFFFF, 16'hAAAA, 16'h5555};
      for (int i = 0; i < 3; i++) begin
        apb_write_ok(ADDR_PHY_BIST_CFG, {16'h5A5A, blens[i]});
        apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0300); // bist_en=1, internal
        repeat (4) @(posedge dfi_clk); // in BIST_RUN
        apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000); // bist_en=0 -> BIST_RUN -> BIST_IDLE
        repeat (4) @(posedge dfi_clk);
      end
    end
    apb_write_ok(ADDR_PHY_BIST_CFG, {16'hA5A5, 16'd2});
    force u_dut.u_phy.u_io_macro.io_rx_valid = '0;
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0100); // bist_en=1, IO lb -> enters BIST_WAIT after 2 cycles
    repeat (8) @(posedge dfi_clk); // in BIST_WAIT
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000); // bist_en=0 -> BIST_WAIT -> BIST_IDLE
    repeat (4) @(posedge dfi_clk);
    release u_dut.u_phy.u_io_macro.io_rx_valid;
    repeat (4) @(posedge dfi_clk);

    // BIST timeout path (suppress io_rx_valid during IO loopback)
    apb_write_ok(ADDR_PHY_BIST_CFG, {16'h1234, 16'd4});
    force u_dut.u_phy.u_io_macro.io_rx_valid = '0;
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0180);
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 2000) begin fail_msg("PHY BIST timeout-check hung"); break; end
    end while (!rval[8]);
    release u_dut.u_phy.u_io_macro.io_rx_valid;
    if (rval[9]) fail_msg("Expected BIST fail on timeout");
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0080);
  endtask

  // ---------------------------------------------------------------------------
  // TEST 11: maint_fsm_corners
  // ---------------------------------------------------------------------------
  task automatic test_maint_fsm_corners();
    logic [31:0] rval;
    int timeout;

    $display("=== Running TEST: maint_fsm_corners ===");
    do_reset_and_init(ECC_ENABLE != 0);

    // 1. Self-Refresh & Power-Down with large timing values briefly to toggle timing engine countdown registers!
    apb_write_ok(ADDR_CTRL_TIMING0, {8'd200, 8'd200, 8'd80, 8'd80}); // tRC=200, tRAS=200, tRP=80, tRCD=80
    apb_write_ok(ADDR_CTRL_TIMING1, {8'd255, 8'd255, 8'd40, 8'd40}); // tCCD_S=255, tFAW=255, tRRD_L=40, tRRD_S=40
    apb_write_ok(ADDR_CTRL_TIMING2, {8'd255, 8'd40,  8'd40, 8'd40}); // tRTW=255, tWTR_L=40, tWTR_S=40, tCCD_L=40
    apb_write_ok(ADDR_CTRL_TIMING3, {8'd12,  8'd16,  8'd80, 8'd80}); // CWL=12, CL=16, tWR=80, tRTP=80
    apb_write_ok(ADDR_CTRL_TIMING5, {8'd255, 8'd255, 8'd255, 8'd255}); // tCKE=255, tXP=255, tMOD=255, tMRD=255
    apb_write_ok(ADDR_CTRL_TIMING6, {8'd255, 8'd200, 16'd1024});       // tXS=255, tZQCS=200
    // Issue 1 WR + 1 RD to toggle bank/rank/bus timing countdowns up to 200 CK
    axi_wr_word(0, AXI_ADDR_W'('h100), 64'h55AA_1234_5678_AA55);
    axi_rd_word_chk(0, AXI_ADDR_W'('h100));
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b1, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    // Wait until ST_SR_ACTIVE is entered, then immediately clear sr_req while dfi_dram_clk_disable==0 && can_srx==0
    timeout = 0;
    while (!u_dut.u_ctrl.st_sr_active && timeout < 2000) begin @(posedge dfi_clk); timeout++; end
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval); timeout++;
      if (timeout > 2000) begin fail_msg("SR closed exit timeout"); break; end
    end while (rval[2]);

    // 1b. Power-Down entry while ZQCS busy (!can_pde -> waits in ST_PD_ENTER), then immediate exit (!can_pdx)
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, 1'b0, 3'd0, 3'd2, 1'b1}); // ZQCS loads g_tzq=200 CK
    timeout = 0; do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b1, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval); timeout++;
      if (timeout > 2000) begin fail_msg("PD entry timeout"); break; end
    end while (!rval[3]);
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval); timeout++;
      if (timeout > 2000) begin fail_msg("PD exit timeout"); break; end
    end while (rval[3]);

    // 1b2. Self-Refresh entry while PHY BIST active (sr_clk_cnt reaches 0 while !dfi_lp_ack), then release BIST & exit SR
    apb_write_ok(ADDR_PHY_BIST_CFG, {16'h1234, 16'd64});
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0300); // internal BIST holds dfi_lp_ack=0
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b1, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    repeat (30) @(posedge dfi_clk);
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_0000);
    repeat (10) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    timeout = 0; do begin apb_read_ok(ADDR_CTRL_STATUS, rval); timeout++; end while (rval[2] && timeout < 2000);

    // 1b3. Open bank with tRAS=200 then immediately issue SW_CMD PREA (waits in ST_SW_CMD 3'd4 while !can_prea),
    //      and auto-precharge WRA followed immediately by SW_CMD PREA (hits max_8(b_trp, cfg_trp) a >= b!)
    axi_wr_word(0, AXI_ADDR_W'('h300), 64'h1122_3344_5566_7788);
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, 1'b0, 3'd0, 3'd4, 1'b1}); // PREA waits for tRAS
    timeout = 0; do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);
    // Enable auto_precharge (bit 4) so write issues CMD_WRA (loads b_trp = CWL+4+tWR+tRP = 176 CK),
    // then lower cfg_trp to 16 so when PREA fires after b_twr==0, b_trp[0] (~76 CK) > cfg_trp (16 CK) -> hits max_8 a >= b!
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b1, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    axi_wr_word(0, AXI_ADDR_W'('h300), 64'h99AA_BBCC_DDEE_FF00);
    apb_write_ok(ADDR_CTRL_TIMING0, {8'd200, 8'd200, 8'd16, 8'd80}); // cfg_trp=16 while b_trp[0] still ~76
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, 1'b0, 3'd0, 3'd4, 1'b1}); // PREA waits for b_twr==0 then hits max_8 a>=b!
    timeout = 0; do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);
    apb_write_ok(ADDR_CTRL_TIMING0, {8'd200, 8'd200, 8'd80, 8'd80});
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});

    // Issue MRS (MR5 with 0x2AAA / 0x1555 / 0x0400 to toggle all 14 bits of maint_cmd_addr & cmd_mr_addr) & ZQCS
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 3'd0, 14'h2AAA, 1'b0, 3'd5, 3'd0, 1'b1}); // MRS MR5=0x2AAA
    timeout = 0; do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 3'd0, 14'h1555, 1'b0, 3'd5, 3'd0, 1'b1}); // MRS MR5=0x1555
    timeout = 0; do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 3'd0, 14'h0400, 1'b0, 3'd5, 3'd0, 1'b1}); // MRS MR5=0x0400 (restore DM_ON)
    timeout = 0; do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, 1'b0, 3'd0, 3'd2, 1'b1}); // ZQCS
    timeout = 0; do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);
    // Also issue 1 ZQCL with tZQinit=4096 to toggle g_tzq[12:11]
    apb_write_ok(ADDR_CTRL_TIMING6, {8'd255, 8'd200, 16'd4096});
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, 1'b0, 3'd0, 3'd1, 1'b1}); // ZQCL
    timeout = 0; do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 2000);
    repeat (1050) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_TIMING0, {8'd55,  8'd39,  8'd16, 8'd16});
    apb_write_ok(ADDR_CTRL_TIMING1, {8'd4,   8'd26,  8'd6,  8'd4});
    apb_write_ok(ADDR_CTRL_TIMING2, {8'd10,  8'd9,   8'd4,  8'd6});
    apb_write_ok(ADDR_CTRL_TIMING3, {8'd12,  8'd16,  8'd18, 8'd9});
    apb_write_ok(ADDR_CTRL_TIMING5, {8'd6,   8'd8,   8'd24, 8'd8});
    apb_write_ok(ADDR_CTRL_TIMING6, {8'd108, 8'd128, 16'd1024});

    // 1c. Request SR, PD, and SW_CMD while queue is non-empty (hits q_empty==0 in ST_NORM)
    //     Raise tRCD/tRAS briefly so 8 row-conflict reads stay queued in ddr4c_cmd_queue!
    begin
      apb_write_ok(ADDR_CTRL_TIMING0, {8'd160, 8'd140, 8'd60, 8'd60});
      s_axi_rready[0] <= 1'b0;
      for (int i = 0; i < 8; i++) begin
        @(posedge dfi_clk);
        s_axi_arid[0 +: AXI_ID_W] <= AXI_ID_W'(i);
        s_axi_araddr[0 +: AXI_ADDR_W] <= AXI_ADDR_W'('h600 + i * 4096);
        s_axi_arlen[0 +: 8] <= 8'd0; s_axi_arsize[0 +: 3] <= 3'(FULL_SIZE);
        s_axi_arburst[0 +: 2] <= 2'b01; s_axi_arqos[0 +: 4] <= 4'd4;
        s_axi_arvalid[0] <= 1'b1;
        do @(posedge dfi_clk); while (!s_axi_arready[0]);
        s_axi_arvalid[0] <= 1'b0;
      end
      // Now command queue definitely has pending row-conflict reads (q_empty == 0)!
      apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b1, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1}); // sr_req while busy
      apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b1, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1}); // pd_req while busy
      apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
      apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, 1'b0, 3'd0, 3'd5, 1'b1}); // sw_cmd while busy
      apb_write_ok(ADDR_CTRL_TIMING0, {8'd55, 8'd39, 8'd16, 8'd16});
      begin
        int r_drained = 0;
        s_axi_rready[0] <= 1'b1;
        timeout = 0;
        while (r_drained < 8 && timeout < 2000) begin
          @(posedge dfi_clk);
          if (s_axi_rvalid[0] && s_axi_rready[0]) r_drained++;
          timeout++;
        end
        s_axi_rready[0] <= 1'b0;
        if (r_drained < 8) fail_msg($sformatf("step 1c drained only %0d/8 (rt_cnt=%0d q_empty=%b mstate=%0d)", r_drained, u_dut.u_ctrl.u_axi_fe.rt_cnt, u_dut.u_ctrl.q_empty, u_dut.u_ctrl.u_maint.state));
      end
    end

    // 2. CTRL_SW_CMD invalid/default cmd_type (3'd5)
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, 1'b0, 3'd0, 3'd5, 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++;
      if (timeout > 2000) begin fail_msg("SW_CMD default timeout"); break; end
    end while (rval[0]);

    // 3. Postponed refreshes reaching urgent threshold & saturating ref_credit == 8
    apb_write_ok(ADDR_CTRL_TIMING4, {16'd4, 16'd420}); // tREFI=4 DFI while tRFC=420 CK -> saturates ref_credit to 8!
    repeat (80) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_TIMING4, {16'd8, 16'd128}); // very short tREFI=8 DFI, tRFC=128 CK
    for (int i = 0; i < 16; i++) begin
      axi_wr_word(0, AXI_ADDR_W'('h400 + i * 64), 64'h1234_0000_5678_0000 + i);
    end
    for (int i = 0; i < 16; i++) begin
      axi_rd_word_chk(0, AXI_ADDR_W'('h400 + i * 64));
    end

    // 3b. Briefly set tREFI=0 to cover eff_trefi==0 branch, then PREA so all banks are closed
    apb_write_ok(ADDR_CTRL_TIMING4, {16'd0, 16'd128});
    repeat (10) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, 1'b0, 3'd0, 3'd4, 1'b1}); // PREA
    timeout = 0;
    do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);

    // 4. Periodic ZQCS (zqcs_ref_cnt >= 128) with banks CLOSED (ST_NORM -> ST_ZQCS_ISSUE -> ST_ZQCS_WAIT -> ST_NORM)
    // Use tREFI=48 (> tRFC=32 DFI) and wait 10000 cycles so accumulated ref_credit drains AND 128 refreshes complete!
    apb_write_ok(ADDR_CTRL_TIMING4, {16'd48, 16'd128});
    repeat (10000) @(posedge dfi_clk);

    // 5. Periodic ZQCS with a bank OPEN (ST_NORM -> ST_ZQCS_PRE -> ST_ZQCS_ISSUE -> ST_ZQCS_WAIT -> ST_NORM)
    // Disable zqcs_en while ref_cnt saturates to 255 (8'hFF), then open a bank, then enable zqcs_en
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b0, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    repeat (13500) @(posedge dfi_clk);
    // Toggle trefi_cnt[15:0] by draining trefi_cnt to 0 (tREFI=1), then reloading 0xAAAA and 0x5555!
    apb_write_ok(ADDR_CTRL_TIMING4, {16'd1, 16'd160});
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_TIMING4, {16'hAAAA, 16'd160});
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_TIMING4, {16'd1, 16'd160});
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_TIMING4, {16'h5555, 16'd160});
    repeat (4) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_TIMING4, {16'd2340, 16'd160});
    axi_wr_word(0, AXI_ADDR_W'('h800), 64'hAAAA_BBBB_CCCC_DDDD);
    // Now enable zqcs_en while bank is open -> triggers ST_ZQCS_PRE!
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    repeat (200) @(posedge dfi_clk);
    axi_rd_word_chk(0, AXI_ADDR_W'('h800));

    // 6. Exercise non-fast init timers (cfg_fast_init=0): let ST_INIT_PHY->ST_INIT_RST_LO(60000)->ST_INIT_RST_HI(150000)
    dfi_rst_n <= 1'b0;
    repeat (10) @(posedge dfi_clk);
    dfi_rst_n <= 1'b1;
    repeat (5) @(posedge dfi_clk);
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b0, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    // Wait until ST_INIT_RST_HI loads 150000 (just over 60100 DFI cycles)
    repeat (60150) @(posedge dfi_clk);
  endtask

  // ---------------------------------------------------------------------------
  // TEST 12: speed_bins_parity (DFT Collar + DDR4-1600/2133/2400 + Sequential
  //          Per-Rank PHY Training + CA Parity & ALERT_n IRQ End-to-End)
  // ---------------------------------------------------------------------------
  task automatic run_single_speed_bin(
    input string       bin_name,
    input logic [7:0]  cl_ck,
    input logic [7:0]  cwl_ck,
    input logic [7:0]  trcd_ck,
    input logic [7:0]  trp_ck,
    input logic [7:0]  tras_ck,
    input logic [7:0]  trc_ck,
    input logic [7:0]  tccd_l_ck,
    input logic [7:0]  twtr_l_ck,
    input logic [7:0]  trtw_ck,
    input logic [7:0]  trtp_ck,
    input logic [7:0]  twr_ck,
    input logic [7:0]  trddata_en_ck,
    input logic [15:0] mr0_val,
    input logic [15:0] mr1_val,
    input logic [15:0] mr2_val,
    input logic [15:0] mr3_val,
    input logic [15:0] mr5_val,
    input logic [15:0] mr6_val
  );
    logic [31:0] rval, eye_val;
    int timeout;
    int rk_shift;
    rk_shift = BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH;

    $display("[TB] --- Speed Bin: %s (CL=%0d, CWL=%0d, MR5=0x%04h) ---", bin_name, cl_ck, cwl_ck, mr5_val);

    golden_mem.delete();
    u_dram.mem_clear();

    dfi_rst_n <= 1'b0;
    repeat (10) @(posedge dfi_clk);
    dfi_rst_n <= 1'b1;
    repeat (5) @(posedge dfi_clk);

    // Program speed-bin timings & mode registers (with CA Parity enabled in MR5!)
    apb_write_ok(ADDR_CTRL_TIMING0, {trc_ck, tras_ck, trp_ck, trcd_ck});
    apb_write_ok(ADDR_CTRL_TIMING2, {trtw_ck, twtr_l_ck, 8'd4, tccd_l_ck});
    apb_write_ok(ADDR_CTRL_TIMING3, {cwl_ck, cl_ck, twr_ck, trtp_ck});
    apb_write_ok(ADDR_CTRL_DFI_TIM, {4'd0, 4'd6, 4'd6, 4'd0, trddata_en_ck, cwl_ck});
    apb_write_ok(ADDR_CTRL_MR01,    {mr1_val, mr0_val});
    apb_write_ok(ADDR_CTRL_MR23,    {mr3_val, mr2_val});
    apb_write_ok(ADDR_CTRL_MR45,    {mr5_val, 16'h0000});
    apb_write_ok(ADDR_CTRL_MR6,     {16'd0, mr6_val});
    apb_write_ok(ADDR_CTRL_IRQ_EN,  32'h0000_001F);

    // Start fast init
    apb_write_ok(ADDR_CTRL_CFG, {19'd0, 1'b1, 1'b0, 1'b0, 2'd0, 1'b1, 2'd0, 1'b0, 1'b0, 1'b0, (ECC_ENABLE != 0), 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_STATUS, rval);
      timeout++;
      if (timeout > 5000) begin
        fail_msg($sformatf("%s init timeout! STATUS=0x%08h", bin_name, rval));
        return;
      end
    end while (!rval[0]);

    // Run full 5-stage PHY Hardware Training (sequential per-rank + dynamic CL/CWL + CA parity active!)
    apb_write_ok(ADDR_PHY_CTRL, 32'h0000_007F);
    timeout = 0;
    do begin
      apb_read_ok(ADDR_PHY_STATUS, rval);
      timeout++;
      if (timeout > 15000) begin
        fail_msg($sformatf("%s PHY training timeout! PHY_STATUS=0x%08h", bin_name, rval));
        return;
      end
    end while (!rval[3]);
    if (rval[4]) fail_msg($sformatf("%s PHY training reported sts_train_err=1!", bin_name));

    for (int l = 0; l < PHY_DM_W; l++) begin
      apb_write_ok(ADDR_PHY_LANE_SEL, 32'(l));
      apb_read_ok(ADDR_PHY_EYE_MARGIN, eye_val);
      if (eye_val[15:8] <= eye_val[7:0]) fail_msg($sformatf("%s lane %0d bad RD eye", bin_name, l));
      if (eye_val[31:24] <= eye_val[23:16]) fail_msg($sformatf("%s lane %0d bad WR eye", bin_name, l));
    end

    // Verify MR1/MR3/MR6 fields were preserved across all ranks after training
    for (int rk = 0; rk < NUM_RANKS; rk++) begin
      if (u_dram.mr1[rk][6:0] !== mr1_val[6:0] || u_dram.mr1[rk][7] !== 1'b0)
        fail_msg($sformatf("%s rk=%0d MR1 not preserved/restored: 0x%04h", bin_name, rk, u_dram.mr1[rk]));
      if (u_dram.mr3[rk][13:3] !== mr3_val[13:3] || u_dram.mr3[rk][2] !== 1'b0)
        fail_msg($sformatf("%s rk=%0d MR3 not preserved/restored: 0x%04h", bin_name, rk, u_dram.mr3[rk]));
      if (u_dram.mr6[rk][13:10] !== mr6_val[13:10] || u_dram.mr6[rk][7] !== 1'b0)
        fail_msg($sformatf("%s rk=%0d MR6 not preserved/restored: 0x%04h", bin_name, rk, u_dram.mr6[rk]));
    end

    // Run AXI4 burst & partial-strobe R/W across all ranks & bank groups (tests tRTRS on 2-rank!)
    for (int rk = 0; rk < NUM_RANKS; rk++) begin
      for (int b = 0; b < 4; b++) begin
        logic [AXI_ADDR_W-1:0] a;
        logic [AXI_DATA_W-1:0] wd[], rd[];
        logic [AXI_STRB_W-1:0] ws[];
        logic [1:0] resp;
        a = (AXI_ADDR_W'(rk) << rk_shift) | AXI_ADDR_W'('h1000 + b * 1024);
        wd = new[4]; ws = new[4];
        for (int i = 0; i < 4; i++) begin
          wd[i] = AXI_DATA_W'({32'hB100_0000 + (cl_ck << 16) + (rk << 8) + (b << 4) + i,
                               32'hC0DE_0000 + (cwl_ck << 16) + (b << 4) + i});
          ws[i] = {AXI_STRB_W{1'b1}};
        end
        axi_write_burst(b % NUM_PORTS, AXI_ID_W'(b + 1), a, 4, 3'(FULL_SIZE), 2'b01, 4'd6, wd, ws, resp, 1'b1);
        if (resp != 2'b00) fail_msg($sformatf("%s rk=%0d burst WR failed", bin_name, rk));
      end
    end
    // Interleaved cross-rank reads & writes to exercise tRTRS turnaround
    for (int b = 0; b < 4; b++) begin
      for (int rk = 0; rk < NUM_RANKS; rk++) begin
        logic [AXI_ADDR_W-1:0] a;
        logic [AXI_DATA_W-1:0] rd[];
        logic [1:0] resp;
        a = (AXI_ADDR_W'(rk) << rk_shift) | AXI_ADDR_W'('h1000 + b * 1024);
        axi_read_burst(b % NUM_PORTS, AXI_ID_W'(b + 1), a, 4, 3'(FULL_SIZE), 2'b01, 4'd6, rd, resp, 1'b1);
        if (resp != 2'b00) fail_msg($sformatf("%s rk=%0d burst RD failed", bin_name, rk));
      end
    end

    // Explicit concurrent back-to-back cross-rank CAS turnaround stress (RD->RD, WR->RD, WR->WR, RD->WR)
    if (NUM_RANKS > 1 && NUM_PORTS >= 2) begin
      logic [AXI_ADDR_W-1:0] a_rk0, a_rk1;
      a_rk0 = AXI_ADDR_W'('h1000);
      a_rk1 = (AXI_ADDR_W'(1) << rk_shift) | AXI_ADDR_W'('h1400);
      // 1) RD(rk0) <-> RD(rk1) simultaneous multi-port back-to-back
      fork
        axi_rd_word_chk(0, a_rk0);
        axi_rd_word_chk(1, a_rk1);
      join
      // 2) WR(rk0) <-> WR(rk1) simultaneous multi-port back-to-back
      fork
        axi_wr_word(0, a_rk0, AXI_DATA_W'(64'hA0A0_0001_5A5A_0001));
        axi_wr_word(1, a_rk1, AXI_DATA_W'(64'hB1B1_0002_A5A5_0002));
      join
      // 3) WR(rk0) <-> RD(rk1) simultaneous multi-port back-to-back
      fork
        axi_wr_word(0, a_rk0, AXI_DATA_W'(64'hC2C2_0003_1234_5678));
        axi_rd_word_chk(1, a_rk1);
      join
      // 4) RD(rk0) <-> WR(rk1) simultaneous multi-port back-to-back
      fork
        axi_rd_word_chk(0, a_rk0);
        axi_wr_word(1, a_rk1, AXI_DATA_W'(64'hD3D3_0004_8765_4321));
      join
      axi_rd_word_chk(0, a_rk0);
      axi_rd_word_chk(1, a_rk1);
    end
  endtask

  task automatic test_speed_bins_parity();
    logic [31:0] rval;
    logic se;
    int timeout;

    $display("=== Running TEST: speed_bins_parity ===");

    // 1. Dedicated DFT Collar Verification (scan reset bypass + scan_en toggle + dft_rst_n reset)
    dfi_rst_n <= 1'b0;
    repeat (8) @(posedge dfi_clk);
    dfi_rst_n <= 1'b1;
    repeat (4) @(posedge dfi_clk);

    apb_write_ok(ADDR_CTRL_QOS_CFG, 32'hA5A5_5A5A);
    dft_scan_mode <= 1'b1;
    dft_rst_n     <= 1'b1;
    @(posedge dfi_clk);
    dfi_rst_n     <= 1'b0; // Functional reset asserted while in scan mode -> bypassed!
    repeat (4) @(posedge dfi_clk);
    dfi_rst_n     <= 1'b1;
    @(posedge dfi_clk);
    apb_read_ok(ADDR_CTRL_QOS_CFG, rval);
    if (rval !== 32'hA5A5_5A5A) fail_msg("DFT scan_mode=1 did not bypass dfi_rst_n=0");

    dft_scan_en <= 1'b1;
    apb_read(12'h400, rval, se);
    if (!se || rval[0] !== 1'b1) fail_msg("DFT scan_en=1 observability check failed");
    dft_scan_en <= 1'b0;
    apb_read(12'h400, rval, se);
    if (!se || rval[0] !== 1'b0) fail_msg("DFT scan_en=0 observability check failed");

    dft_rst_n <= 1'b0; // Scan reset asserted -> resets DUT!
    repeat (4) @(posedge dfi_clk);
    dft_rst_n     <= 1'b1;
    dft_scan_mode <= 1'b0;
    repeat (2) @(posedge dfi_clk);
    apb_read_ok(ADDR_CTRL_QOS_CFG, rval);
    if (rval !== 32'h0820_0404) fail_msg("DFT dft_rst_n=0 did not reset DUT");

    // 2. DDR4-1600 (CL=12, CWL=9 [tx_ck_phase=1], CA Parity=4 CK)
    run_single_speed_bin(
      "DDR4-1600",
      8'd12, 8'd9,                   // CL=12, CWL=9
      8'd12, 8'd12, 8'd28, 8'd39,    // tRCD=12, tRP=12, tRAS=28, tRC=39
      8'd5,  8'd6,  8'd9,            // tCCD_L=5, tWTR_L=6, tRTW=9
      8'd6,  8'd12, 8'd8,            // tRTP=6, tWR=12, trddata_en=8
      16'h0315, 16'h0101,            // MR0(CL12/WR12/OTF), MR1(DLL_EN)
      16'h0200, 16'h0000,            // MR2(CWL9), MR3(serial MPR)
      16'h0401, 16'h0418             // MR5(DM_ON + CA_PAR_4CK), MR6
    );

    // 2b. DDR4-1866 (CL=12, CWL=10 [tx_ck_phase=2], CA Parity=4 CK)
    run_single_speed_bin(
      "DDR4-1866",
      8'd12, 8'd10,                  // CL=12, CWL=10 (mod-4 = 2!)
      8'd13, 8'd13, 8'd32, 8'd45,    // tRCD=13, tRP=13, tRAS=32, tRC=45
      8'd5,  8'd7,  8'd9,            // tCCD_L=5, tWTR_L=7, tRTW=9
      8'd7,  8'd14, 8'd8,            // tRTP=7, tWR=14, trddata_en=8
      16'h0515, 16'h0101,            // MR0(CL12/WR14/OTF), MR1(DLL_EN)
      16'h0208, 16'h0000,            // MR2(CWL10), MR3(serial MPR)
      16'h0401, 16'h0418             // MR5(DM_ON + CA_PAR_4CK), MR6
    );

    // 3. DDR4-2133 (CL=16, CWL=11, Parallel MPR MR3=0x0800, CA Parity=4 CK)
    run_single_speed_bin(
      "DDR4-2133",
      8'd16, 8'd11,                  // CL=16, CWL=11
      8'd15, 8'd15, 8'd35, 8'd50,    // tRCD=15, tRP=15, tRAS=35, tRC=50
      8'd6,  8'd8,  8'd11,           // tCCD_L=6, tWTR_L=8, tRTW=11
      8'd8,  8'd16, 8'd12,           // tRTP=8, tWR=16, trddata_en=12
      16'h0735, 16'h0101,            // MR0(CL16/WR16/OTF), MR1(DLL_EN)
      16'h0210, 16'h0800,            // MR2(CWL11), MR3(parallel MPR fmt!)
      16'h0401, 16'h0418             // MR5(DM_ON + CA_PAR_4CK), MR6
    );

    // 4. DDR4-2400 (CL=16, CWL=12, CA Parity=4 CK)
    run_single_speed_bin(
      "DDR4-2400",
      8'd16, 8'd12,                  // CL=16, CWL=12
      8'd16, 8'd16, 8'd39, 8'd55,    // tRCD=16, tRP=16, tRAS=39, tRC=55
      8'd6,  8'd9,  8'd10,           // tCCD_L=6, tWTR_L=9, tRTW=10
      8'd9,  8'd18, 8'd12,           // tRTP=9, tWR=18, trddata_en=12
      16'h0935, 16'h0101,            // MR0(CL16/WR18/OTF), MR1(DLL_EN)
      16'h0218, 16'h0000,            // MR2(CWL12), MR3
      16'h0401, 16'h0418             // MR5(DM_ON + CA_PAR_4CK), MR6
    );

    if (u_dram.ca_parity_err_cnt != 0) begin
      fail_msg($sformatf("Unexpected CA parity errors before injection: %0d", u_dram.ca_parity_err_cnt));
    end

    // 5. End-to-End CA Parity Error Injection -> DRAM ALERT_n -> PHY Sync -> Controller IRQ!
    apb_write_ok(ADDR_CTRL_IRQ_EN,   32'h0000_001F);
    apb_write_ok(ADDR_CTRL_IRQ_STAT, 32'h0000_001F); // W1C clear all pending IRQs
    repeat (2) @(posedge dfi_clk);
    if (irq) fail_msg("Expected irq=0 after W1C clear before parity injection");

    u_dram.arm_ca_parity_err_injection();
    // Issue SW_CMD PREA on rank 0 -> triggers single-bit CA parity error at DRAM pin!
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 17'd0, 1'b0, 3'd0, 3'd4, 1'b1});
    timeout = 0;
    do begin
      apb_read_ok(ADDR_CTRL_SW_CMD, rval);
      timeout++;
    end while (rval[0] && timeout < 1000);

    // Wait for 4 CK parity latency + 16 CK alert_n pulse + 2-FF PHY sync
    repeat (12) @(posedge dfi_clk);
    if (u_dram.ca_parity_err_cnt != 1) begin
      fail_msg($sformatf("Expected ca_parity_err_cnt==1 after injection, got %0d", u_dram.ca_parity_err_cnt));
    end
    if (u_dram.mr5[0][4] !== 1'b1) begin
      fail_msg("Expected DRAM MR5[4] CA Parity Error Status bit == 1");
    end

    apb_read_ok(ADDR_CTRL_IRQ_STAT, rval);
    $display("[TB] After CA Parity Error Injection: CTRL_IRQ_STAT=0x%08h irq=%b MR5=0x%04h",
             rval, irq, u_dram.mr5[0]);
    if (!rval[4] || !irq) begin
      fail_msg($sformatf("Expected alert_n IRQ (bit 4) on CA parity error, got stat=0x%08h irq=%b", rval, irq));
    end

    // Clear DRAM MR5[4] parity status via SW_CMD MRS and W1C clear controller alert IRQ
    apb_write_ok(ADDR_CTRL_SW_CMD, {7'd0, 3'd0, 14'h0401, 1'b0, 3'd5, 3'd0, 1'b1});
    timeout = 0;
    do begin apb_read_ok(ADDR_CTRL_SW_CMD, rval); timeout++; end while (rval[0] && timeout < 1000);
    apb_write_ok(ADDR_CTRL_IRQ_STAT, 32'h0000_0010);
    repeat (2) @(posedge dfi_clk);
    if (irq) fail_msg("Expected irq=0 after clearing CA parity alert_n IRQ");

    // Verify clean post-recovery AXI write & readback
    axi_wr_word(0, AXI_ADDR_W'('h3000), 64'hCA00_9A21_7788_99AA);
    axi_rd_word_chk(0, AXI_ADDR_W'('h3000));
  endtask

  // ---------------------------------------------------------------------------
  // Main Test Dispatcher & Final Self-Checking Verdict
  // ---------------------------------------------------------------------------
  initial begin
    string test_name;

    for (int p = 0; p < NUM_PORTS; p++) begin
      port_aw_sem[p] = new(1);
      port_ar_sem[p] = new(1);
    end

    if (!$value$plusargs("TEST=%s", test_name)) begin
      test_name = "smoke_init_rw";
    end

    $display("=====================================================================");
    $display(" DDR4 IP Verification TB | TEST=%s", test_name);
    $display(" Config: PORTS=%0d AXI_W=%0d DQ=%0d ECC=%0d RANKS=%0d BG=%0d BA=%0d ROW=%0d",
             NUM_PORTS, AXI_DATA_W, DQ_WIDTH, ECC_ENABLE, NUM_RANKS, BG_WIDTH, BA_WIDTH, ROW_WIDTH);
    $display("=====================================================================");

    case (test_name)
      "smoke_init_rw":          test_smoke_init_rw();
      "phy_training":           test_phy_training();
      "ecc_ras_scrub":          test_ecc_ras_scrub();
      "power_maint_fgr":        test_power_maint_fgr();
      "multiport_qos_hazard":   test_multiport_qos_hazard();
      "random_stress":          test_random_stress();
      "csr_walk_and_errors":    test_csr_walk_and_errors();
      "addr_bank_toggle_stress":test_addr_bank_toggle_stress();
      "ecc_all_bits_and_scrub": test_ecc_all_bits_and_scrub();
      "phy_train_corners":      test_phy_train_corners();
      "maint_fsm_corners":      test_maint_fsm_corners();
      "speed_bins_parity":      test_speed_bins_parity();
      default: begin
        fail_msg($sformatf("Unknown +TEST=%s", test_name));
      end
    endcase

    repeat (20) @(posedge dfi_clk);

    $display("=====================================================================");
    $display(" TEST SUMMARY: %s", test_name);
    $display("   AXI Transactions : %0d", tx_cnt);
    $display("   DRAM Commands    : ACT=%0d RD=%0d WR=%0d REF=%0d",
             u_dram.act_cmd_cnt, u_dram.rd_cmd_cnt, u_dram.wr_cmd_cnt, u_dram.ref_cmd_cnt);
    $display("   DRAM Timing Errs : %0d", u_dram.timing_err_cnt);
    $display("   TB/Scoreboard Err: %0d", err_cnt);
    $display("=====================================================================");

    if (err_cnt == 0 && u_dram.timing_err_cnt == 0) begin
      $display("RESULT: PASS");
    end else begin
      $display("RESULT: FAIL");
      $fatal(1, "Simulation failed with err_cnt=%0d timing_err_cnt=%0d", err_cnt, u_dram.timing_err_cnt);
    end
    $finish;
  end

endmodule
