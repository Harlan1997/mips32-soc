`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_top
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : Top-Level Commercial DDR4 Controller (Multi-Port AXI4 + APB3 CSR +
//           SECDED ECC + FR-FCFS CAM Scheduler + CK Timing + DFI 4.0 1:4)
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_top #(
    parameter NUM_PORTS   = 2,
    parameter AXI_ID_W    = 4,
    parameter AXI_ADDR_W  = 32,
    parameter AXI_DATA_W  = 64,
    parameter DQ_WIDTH    = 32,
    parameter ECC_ENABLE  = 1,
    parameter PHY_DQ_W    = DQ_WIDTH + ((ECC_ENABLE != 0) ? 8 : 0),
    parameter PHY_DM_W    = PHY_DQ_W / 8,
    parameter NUM_RANKS   = 1,
    parameter BG_WIDTH    = 2,
    parameter BA_WIDTH    = 2,
    parameter ROW_WIDTH   = 16,
    parameter COL_WIDTH   = 10,
    parameter CMD_Q_DEPTH = 8
) (
    input  wire                                  dfi_clk,
    input  wire                                  dfi_rst_n,

    // APB3 CSR Slave Interface (0x000 - 0x1FF)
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

    // DFI 4.0 (1:4) Control/Command Interface
    output wire [4*17-1:0]                       dfi_address,
    output wire [4*BA_WIDTH-1:0]                 dfi_bank,
    output wire [4*BG_WIDTH-1:0]                 dfi_bg,
    output wire [3:0]                            dfi_act_n,
    output wire [3:0]                            dfi_ras_n,
    output wire [3:0]                            dfi_cas_n,
    output wire [3:0]                            dfi_we_n,
    output wire [4*NUM_RANKS-1:0]                dfi_cs_n,
    output wire [4*NUM_RANKS-1:0]                dfi_cke,
    output wire [4*NUM_RANKS-1:0]                dfi_odt,
    output wire [3:0]                            dfi_reset_n,

    // DFI 4.0 (1:4) Write Data Interface
    output wire [3:0]                            dfi_wrdata_en,
    output wire [8*PHY_DQ_W-1:0]                 dfi_wrdata,
    output wire [8*PHY_DM_W-1:0]                 dfi_wrdata_mask,

    // DFI 4.0 (1:4) Read Data Interface
    output wire [3:0]                            dfi_rddata_en,
    input  wire [8*PHY_DQ_W-1:0]                 dfi_rddata,
    input  wire [3:0]                            dfi_rddata_valid,

    // DFI 4.0 Update, Status, Low-Power & Parity Interface
    output wire                                  dfi_init_start,
    input  wire                                  dfi_init_complete,
    output wire                                  dfi_ctrlupd_req,
    input  wire                                  dfi_ctrlupd_ack,
    input  wire                                  dfi_phyupd_req,
    input  wire [1:0]                            dfi_phyupd_type,
    output wire                                  dfi_phyupd_ack,
    output wire                                  dfi_lp_ctrl_req,
    output wire                                  dfi_lp_data_req,
    output wire [3:0]                            dfi_lp_wakeup,
    input  wire                                  dfi_lp_ack,
    output wire [NUM_RANKS-1:0]                  dfi_dram_clk_disable,
    output wire [3:0]                            dfi_parity_in,
    input  wire                                  dfi_alert_n
);

    localparam TOT_BANKS = NUM_RANKS * (1 << BG_WIDTH) * (1 << BA_WIDTH);
    localparam TAG_W     = (CMD_Q_DEPTH <= 4) ? 2 : ((CMD_Q_DEPTH <= 8) ? 3 : 4);
    localparam BL8_SHIFT   = (DQ_WIDTH == 64) ? 6 : 5;
    localparam LINE_ADDR_W = AXI_ADDR_W - BL8_SHIFT;
    localparam [3:0] CMD_WR  = 4'd6;
    localparam [3:0] CMD_WRA = 4'd7;

    //--------------------------------------------------------------------------
    // CSR Wires
    //--------------------------------------------------------------------------
    wire        cfg_init_start;
    wire        cfg_ecc_en;
    wire        cfg_scrub_en;
    wire        cfg_bc4_en;
    wire        cfg_auto_precharge;
    wire [1:0]  cfg_fgr_mode;
    wire        cfg_fast_init;
    wire [1:0]  cfg_page_policy;
    wire        cfg_sr_req;
    wire        cfg_pd_req;
    wire        cfg_zqcs_en;

    wire [7:0]  cfg_trcd, cfg_trp, cfg_tras, cfg_trc;
    wire [7:0]  cfg_trrd_s, cfg_trrd_l, cfg_tfaw, cfg_tccd_s;
    wire [7:0]  cfg_tccd_l, cfg_twtr_s, cfg_twtr_l, cfg_trtw;
    wire [7:0]  cfg_trtp, cfg_twr, cfg_cl, cfg_cwl;
    wire [15:0] cfg_trfc, cfg_trefi;
    wire [7:0]  cfg_tmrd, cfg_tmod, cfg_txp, cfg_tcke;
    wire [15:0] cfg_tzqinit;
    wire [7:0]  cfg_tzqcs, cfg_txs;

    wire [7:0]  cfg_tphy_wrlat, cfg_trddata_en;
    wire [3:0]  cfg_tphy_wrdata, cfg_odt_wr_dur, cfg_odt_rd_dur;

    wire [13:0] cfg_mr0, cfg_mr1, cfg_mr2, cfg_mr3, cfg_mr4, cfg_mr5, cfg_mr6;
    wire [1:0]  cfg_map_mode;
    wire [7:0]  cfg_p0_weight, cfg_p1_weight, cfg_age_limit, cfg_rw_batch_limit;

    wire        cfg_sw_cmd_go;
    wire [2:0]  cfg_sw_cmd_type, cfg_sw_mr_idx;
    wire        cfg_sw_rank_sel;
    wire [13:0] cfg_sw_addr_val;

    wire        cfg_ecc_inj_en;
    wire [1:0]  cfg_ecc_inj_type;
    wire [7:0]  cfg_ecc_bit0_pos, cfg_ecc_bit1_pos;
    wire [15:0] cfg_scrub_interval, cfg_scrub_max_blks;

    // Status & Event Wires
    wire        st_init_done;
    wire        st_sr_active;
    wire        st_pd_active;
    wire        st_ref_busy;
    wire        st_zq_busy;
    wire        st_scrub_busy;
    wire [7:0]  st_active_banks_cnt;
    wire        sw_cmd_ack;
    wire        ecc_inj_fired;
    wire        ecc_sbe_detected;
    wire        ecc_dbe_detected;
    wire [7:0]  ecc_syndrome;
    wire        perf_rd_inc, perf_wr_inc, perf_hit_inc, perf_miss_inc;

    // Bank & Timing Wires
    wire [TOT_BANKS-1:0]           bank_open;
    wire [TOT_BANKS*ROW_WIDTH-1:0] open_row;
    wire                           any_bank_open;
    wire [TOT_BANKS-1:0]           can_act, can_pre, can_rd, can_wr, can_auto_pre;
    wire                           can_prea, can_ref, can_mrs, can_zq;
    wire                           can_sre, can_srx, can_pde, can_pdx, all_idle;
    wire                           q_empty;

    // AXI Frontend <-> Cmd Queue & Scrubber Mux Wires
    wire [AXI_ADDR_W-1:0]          aw_check_addr, ar_check_addr;
    wire                           aw_addr_oob, ar_addr_oob;

    wire                           axi_req_valid, axi_req_ready;
    wire                           axi_req_is_write, axi_req_is_bc4, axi_req_is_rmw_rd;
    wire [LINE_ADDR_W-1:0]         axi_req_addr;
    wire [1:0]                     axi_req_port_id;
    wire [AXI_ID_W-1:0]            axi_req_axi_id;
    wire [TAG_W-1:0]               axi_req_rd_tag;
    wire [8*DQ_WIDTH-1:0]          axi_req_wdata;
    wire [DQ_WIDTH-1:0]            axi_req_wstrb;

    wire                           scrub_req_valid, scrub_req_ready, scrub_req_is_write;
    wire [15:0]                    scrub_req_blk_idx;
    wire [8*DQ_WIDTH-1:0]          scrub_req_wdata;

    wire                           q_push_valid, q_push_ready;
    wire                           q_push_is_write, q_push_is_bc4, q_push_is_scrub, q_push_is_rmw_rd;
    wire [LINE_ADDR_W-1:0]         q_push_addr;
    wire [1:0]                     q_push_port_id;
    wire [AXI_ID_W-1:0]            q_push_axi_id;
    wire [TAG_W-1:0]               q_push_rd_tag;
    wire [8*DQ_WIDTH-1:0]          q_push_wdata;
    wire [DQ_WIDTH-1:0]            q_push_wstrb;

    wire                           q_push_rank;
    wire [BG_WIDTH-1:0]            q_push_bg;
    wire [BA_WIDTH-1:0]            q_push_bank;
    wire [ROW_WIDTH-1:0]           q_push_row;
    wire [COL_WIDTH-1:0]           q_push_col;

    // Priority: AXI frontend over background scrubber when pushing to cmd queue
    assign q_push_valid     = axi_req_valid || scrub_req_valid;
    assign axi_req_ready    = q_push_ready;
    assign scrub_req_ready  = q_push_ready && !axi_req_valid;

    assign q_push_is_write  = axi_req_valid ? axi_req_is_write  : scrub_req_is_write;
    assign q_push_is_bc4    = axi_req_valid ? axi_req_is_bc4    : 1'b0;
    assign q_push_is_scrub  = axi_req_valid ? 1'b0              : 1'b1;
    assign q_push_is_rmw_rd = axi_req_valid ? axi_req_is_rmw_rd : 1'b0;
    assign q_push_addr      = axi_req_valid ? axi_req_addr      : {{(LINE_ADDR_W-16){1'b0}}, scrub_req_blk_idx};
    assign q_push_port_id   = axi_req_valid ? axi_req_port_id   : 2'd0;
    assign q_push_axi_id    = axi_req_valid ? axi_req_axi_id    : {AXI_ID_W{1'b0}};
    assign q_push_rd_tag    = axi_req_valid ? axi_req_rd_tag    : {TAG_W{1'b0}};
    assign q_push_wdata     = axi_req_valid ? axi_req_wdata     : scrub_req_wdata;
    assign q_push_wstrb     = axi_req_valid ? axi_req_wstrb     : {DQ_WIDTH{1'b1}};

    // Scheduler & Maintenance Command Wires
    wire                           sched_enable;
    wire                           sched_cmd_valid;
    wire [3:0]                     sched_cmd_type;
    wire                           sched_cmd_rank;
    wire [BG_WIDTH-1:0]            sched_cmd_bg;
    wire [BA_WIDTH-1:0]            sched_cmd_bank;
    wire [ROW_WIDTH-1:0]           sched_cmd_row;
    wire [COL_WIDTH-1:0]           sched_cmd_col;
    wire                           sched_cmd_is_bc4;
    wire                           sched_cmd_is_scrub;
    wire                           sched_cmd_is_rmw_rd;
    wire [TAG_W-1:0]               sched_cmd_rd_tag;
    wire [LINE_ADDR_W-1:0]         sched_cmd_addr;
    wire [8*DQ_WIDTH-1:0]          sched_cmd_wdata;
    wire [DQ_WIDTH-1:0]            sched_cmd_wstrb;

    wire                           maint_cmd_valid;
    wire [3:0]                     maint_cmd_type;
    wire                           maint_cmd_rank;
    wire                           maint_cmd_all_ranks;
    wire [2:0]                     maint_cmd_mr_idx;
    wire [13:0]                    maint_cmd_addr;
    wire                           maint_cke;
    wire                           maint_reset_n;

    // Final Issued Command Mux (Maintenance has priority over normal scheduler)
    wire                           iss_cmd_valid     = maint_cmd_valid || sched_cmd_valid;
    wire [3:0]                     iss_cmd_type      = maint_cmd_valid ? maint_cmd_type      : sched_cmd_type;
    wire                           iss_cmd_rank      = maint_cmd_valid ? maint_cmd_rank      : sched_cmd_rank;
    wire                           iss_cmd_all_ranks = maint_cmd_valid ? maint_cmd_all_ranks : 1'b0;
    wire [BG_WIDTH-1:0]            iss_cmd_bg        = maint_cmd_valid ? {BG_WIDTH{1'b0}}    : sched_cmd_bg;
    wire [BA_WIDTH-1:0]            iss_cmd_bank      = maint_cmd_valid ? {BA_WIDTH{1'b0}}    : sched_cmd_bank;
    wire [ROW_WIDTH-1:0]           iss_cmd_row       = maint_cmd_valid ? {ROW_WIDTH{1'b0}}   : sched_cmd_row;
    wire [COL_WIDTH-1:0]           iss_cmd_col       = maint_cmd_valid ? {COL_WIDTH{1'b0}}   : sched_cmd_col;
    wire                           iss_cmd_is_bc4    = maint_cmd_valid ? 1'b0                : sched_cmd_is_bc4;

    // ECC & Read Return Wires
    wire                           ecc_enc_valid = (!maint_cmd_valid) && sched_cmd_valid &&
                                                   ((sched_cmd_type == CMD_WR) || (sched_cmd_type == CMD_WRA));
    wire [8*PHY_DQ_W-1:0]          ecc_wr_code;
    wire                           rd_ret_valid;
    wire [8*PHY_DQ_W-1:0]          rd_ret_code;
    wire [TAG_W-1:0]               rd_ret_tag;
    wire                           rd_ret_is_rmw;
    wire                           rd_ret_is_scrub;
    /* verilator lint_off UNUSEDSIGNAL */
    wire [LINE_ADDR_W-1:0]         rd_ret_addr;
    /* verilator lint_on UNUSEDSIGNAL */
    wire [8*DQ_WIDTH-1:0]          ecc_rd_data;

    wire [31:0] ecc_err_addr_32;
    generate
        if (AXI_ADDR_W >= 32) begin : gen_ecc_addr_ge32
            assign ecc_err_addr_32 = {rd_ret_addr[31-BL8_SHIFT:0], {BL8_SHIFT{1'b0}}};
        end else begin : gen_ecc_addr_lt32
            assign ecc_err_addr_32 = {{(32-AXI_ADDR_W){1'b0}}, rd_ret_addr, {BL8_SHIFT{1'b0}}};
        end
    endgenerate

    //--------------------------------------------------------------------------
    // 1. APB3 CSR Block
    //--------------------------------------------------------------------------
    ddr4c_csr #(
        .ECC_ENABLE (ECC_ENABLE),
        .ROW_WIDTH  (ROW_WIDTH)
    ) u_csr (
        .clk                  (dfi_clk),
        .rst_n                (dfi_rst_n),
        .psel                 (psel),
        .penable              (penable),
        .pwrite               (pwrite),
        .paddr                (paddr),
        .pwdata               (pwdata),
        .prdata               (prdata),
        .pready               (pready),
        .pslverr              (pslverr),
        .st_init_done         (st_init_done),
        .st_dfi_init_complete (dfi_init_complete),
        .st_sr_active         (st_sr_active),
        .st_pd_active         (st_pd_active),
        .st_ref_busy          (st_ref_busy),
        .st_zq_busy           (st_zq_busy),
        .st_scrub_busy        (st_scrub_busy),
        .st_fatal_err         (1'b0),
        .st_active_banks_cnt  (st_active_banks_cnt),
        .st_alert_n           (dfi_alert_n),
        .sw_cmd_ack           (sw_cmd_ack),
        .ecc_inj_fired        (ecc_inj_fired),
        .ecc_sbe_pulse        (ecc_sbe_detected),
        .ecc_dbe_pulse        (ecc_dbe_detected),
        .ecc_err_syndrome     (ecc_syndrome),
        .ecc_err_addr         (ecc_err_addr_32),
        .perf_rd_inc          (perf_rd_inc),
        .perf_wr_inc          (perf_wr_inc),
        .perf_hit_inc         (perf_hit_inc),
        .perf_miss_inc        (perf_miss_inc),
        .cfg_init_start       (cfg_init_start),
        .cfg_ecc_en           (cfg_ecc_en),
        .cfg_scrub_en         (cfg_scrub_en),
        .cfg_bc4_en           (cfg_bc4_en),
        .cfg_auto_precharge   (cfg_auto_precharge),
        .cfg_fgr_mode         (cfg_fgr_mode),
        .cfg_fast_init        (cfg_fast_init),
        .cfg_page_policy      (cfg_page_policy),
        .cfg_sr_req           (cfg_sr_req),
        .cfg_pd_req           (cfg_pd_req),
        .cfg_zqcs_en          (cfg_zqcs_en),
        .cfg_trcd             (cfg_trcd),
        .cfg_trp              (cfg_trp),
        .cfg_tras             (cfg_tras),
        .cfg_trc              (cfg_trc),
        .cfg_trrd_s           (cfg_trrd_s),
        .cfg_trrd_l           (cfg_trrd_l),
        .cfg_tfaw             (cfg_tfaw),
        .cfg_tccd_s           (cfg_tccd_s),
        .cfg_tccd_l           (cfg_tccd_l),
        .cfg_twtr_s           (cfg_twtr_s),
        .cfg_twtr_l           (cfg_twtr_l),
        .cfg_trtw             (cfg_trtw),
        .cfg_trtp             (cfg_trtp),
        .cfg_twr              (cfg_twr),
        .cfg_cl               (cfg_cl),
        .cfg_cwl              (cfg_cwl),
        .cfg_trfc             (cfg_trfc),
        .cfg_trefi            (cfg_trefi),
        .cfg_tmrd             (cfg_tmrd),
        .cfg_tmod             (cfg_tmod),
        .cfg_txp              (cfg_txp),
        .cfg_tcke             (cfg_tcke),
        .cfg_tzqinit          (cfg_tzqinit),
        .cfg_tzqcs            (cfg_tzqcs),
        .cfg_txs              (cfg_txs),
        .cfg_tphy_wrlat       (cfg_tphy_wrlat),
        .cfg_trddata_en       (cfg_trddata_en),
        .cfg_tphy_wrdata      (cfg_tphy_wrdata),
        .cfg_odt_wr_dur       (cfg_odt_wr_dur),
        .cfg_odt_rd_dur       (cfg_odt_rd_dur),
        .cfg_mr0              (cfg_mr0),
        .cfg_mr1              (cfg_mr1),
        .cfg_mr2              (cfg_mr2),
        .cfg_mr3              (cfg_mr3),
        .cfg_mr4              (cfg_mr4),
        .cfg_mr5              (cfg_mr5),
        .cfg_mr6              (cfg_mr6),
        .cfg_map_mode         (cfg_map_mode),
        .cfg_p0_weight        (cfg_p0_weight),
        .cfg_p1_weight        (cfg_p1_weight),
        .cfg_age_limit        (cfg_age_limit),
        .cfg_rw_batch_limit   (cfg_rw_batch_limit),
        .cfg_sw_cmd_go        (cfg_sw_cmd_go),
        .cfg_sw_cmd_type      (cfg_sw_cmd_type),
        .cfg_sw_mr_idx        (cfg_sw_mr_idx),
        .cfg_sw_rank_sel      (cfg_sw_rank_sel),
        .cfg_sw_addr_val      (cfg_sw_addr_val),
        .cfg_ecc_inj_en       (cfg_ecc_inj_en),
        .cfg_ecc_inj_type     (cfg_ecc_inj_type),
        .cfg_ecc_bit0_pos     (cfg_ecc_bit0_pos),
        .cfg_ecc_bit1_pos     (cfg_ecc_bit1_pos),
        .cfg_scrub_interval   (cfg_scrub_interval),
        .cfg_scrub_max_blks   (cfg_scrub_max_blks),
        .irq                  (irq),
        .irq_ecc_corr         (irq_ecc_corr),
        .irq_ecc_uncorr       (irq_ecc_uncorr)
    );

    //--------------------------------------------------------------------------
    // 2. SECDED ECC Encoder / Decoder
    //--------------------------------------------------------------------------
    ddr4c_ecc #(
        .DQ_WIDTH   (DQ_WIDTH),
        .ECC_ENABLE (ECC_ENABLE),
        .PHY_DQ_W   (PHY_DQ_W)
    ) u_ecc (
        .ecc_en       (cfg_ecc_en),
        .enc_valid    (ecc_enc_valid),
        .wr_data_in   (sched_cmd_wdata),
        .inj_en       (cfg_ecc_inj_en),
        .inj_type     (cfg_ecc_inj_type),
        .bit0_pos     (cfg_ecc_bit0_pos),
        .bit1_pos     (cfg_ecc_bit1_pos),
        .wr_code_out  (ecc_wr_code),
        .inj_fired    (ecc_inj_fired),
        .dec_valid    (rd_ret_valid),
        .rd_code_in   (rd_ret_code),
        .rd_data_out  (ecc_rd_data),
        .sbe_detected (ecc_sbe_detected),
        .dbe_detected (ecc_dbe_detected),
        .syndrome     (ecc_syndrome)
    );

    //--------------------------------------------------------------------------
    // 3. Address Mappers (Request Path + AW/AR OOB Check)
    //--------------------------------------------------------------------------
    wire unused_req_oob;
    ddr4c_addr_map #(
        .AXI_ADDR_W (AXI_ADDR_W),
        .DQ_WIDTH   (DQ_WIDTH),
        .NUM_RANKS  (NUM_RANKS),
        .BG_WIDTH   (BG_WIDTH),
        .BA_WIDTH   (BA_WIDTH),
        .ROW_WIDTH  (ROW_WIDTH),
        .COL_WIDTH  (COL_WIDTH)
    ) u_map_req (
        .addr     ({q_push_addr, {BL8_SHIFT{1'b0}}}),
        .map_mode (cfg_map_mode),
        .rank     (q_push_rank),
        .bg       (q_push_bg),
        .bank     (q_push_bank),
        .row      (q_push_row),
        .col      (q_push_col),
        .addr_oob (unused_req_oob)
    );

    wire                unused_aw_rk, unused_ar_rk;
    wire [BG_WIDTH-1:0] unused_aw_bg, unused_ar_bg;
    wire [BA_WIDTH-1:0] unused_aw_ba, unused_ar_ba;
    wire [ROW_WIDTH-1:0] unused_aw_row, unused_ar_row;
    wire [COL_WIDTH-1:0] unused_aw_col, unused_ar_col;

    ddr4c_addr_map #(
        .AXI_ADDR_W (AXI_ADDR_W),
        .DQ_WIDTH   (DQ_WIDTH),
        .NUM_RANKS  (NUM_RANKS),
        .BG_WIDTH   (BG_WIDTH),
        .BA_WIDTH   (BA_WIDTH),
        .ROW_WIDTH  (ROW_WIDTH),
        .COL_WIDTH  (COL_WIDTH)
    ) u_map_aw (
        .addr     (aw_check_addr),
        .map_mode (cfg_map_mode),
        .rank     (unused_aw_rk),
        .bg       (unused_aw_bg),
        .bank     (unused_aw_ba),
        .row      (unused_aw_row),
        .col      (unused_aw_col),
        .addr_oob (aw_addr_oob)
    );

    ddr4c_addr_map #(
        .AXI_ADDR_W (AXI_ADDR_W),
        .DQ_WIDTH   (DQ_WIDTH),
        .NUM_RANKS  (NUM_RANKS),
        .BG_WIDTH   (BG_WIDTH),
        .BA_WIDTH   (BA_WIDTH),
        .ROW_WIDTH  (ROW_WIDTH),
        .COL_WIDTH  (COL_WIDTH)
    ) u_map_ar (
        .addr     (ar_check_addr),
        .map_mode (cfg_map_mode),
        .rank     (unused_ar_rk),
        .bg       (unused_ar_bg),
        .bank     (unused_ar_ba),
        .row      (unused_ar_row),
        .col      (unused_ar_col),
        .addr_oob (ar_addr_oob)
    );

    //--------------------------------------------------------------------------
    // 4. Multi-Port AXI4 Frontend
    //--------------------------------------------------------------------------
    ddr4c_axi_frontend #(
        .NUM_PORTS   (NUM_PORTS),
        .AXI_ID_W    (AXI_ID_W),
        .AXI_ADDR_W  (AXI_ADDR_W),
        .AXI_DATA_W  (AXI_DATA_W),
        .DQ_WIDTH    (DQ_WIDTH),
        .CMD_Q_DEPTH (CMD_Q_DEPTH),
        .TAG_W       (TAG_W)
    ) u_axi_fe (
        .clk             (dfi_clk),
        .rst_n           (dfi_rst_n),
        .st_init_done    (st_init_done),
        .cfg_ecc_en      (cfg_ecc_en),
        .cfg_bc4_en      (cfg_bc4_en),
        .cfg_p0_weight   (cfg_p0_weight),
        .cfg_p1_weight   (cfg_p1_weight),
        .cfg_age_limit   (cfg_age_limit),
        .aw_addr_oob     (aw_addr_oob),
        .ar_addr_oob     (ar_addr_oob),
        .aw_check_addr   (aw_check_addr),
        .ar_check_addr   (ar_check_addr),
        .s_axi_awid      (s_axi_awid),
        .s_axi_awaddr    (s_axi_awaddr),
        .s_axi_awlen     (s_axi_awlen),
        .s_axi_awsize    (s_axi_awsize),
        .s_axi_awburst   (s_axi_awburst),
        .s_axi_awqos     (s_axi_awqos),
        .s_axi_awvalid   (s_axi_awvalid),
        .s_axi_awready   (s_axi_awready),
        .s_axi_wdata     (s_axi_wdata),
        .s_axi_wstrb     (s_axi_wstrb),
        .s_axi_wlast     (s_axi_wlast),
        .s_axi_wvalid    (s_axi_wvalid),
        .s_axi_wready    (s_axi_wready),
        .s_axi_bid       (s_axi_bid),
        .s_axi_bresp     (s_axi_bresp),
        .s_axi_bvalid    (s_axi_bvalid),
        .s_axi_bready    (s_axi_bready),
        .s_axi_arid      (s_axi_arid),
        .s_axi_araddr    (s_axi_araddr),
        .s_axi_arlen     (s_axi_arlen),
        .s_axi_arsize    (s_axi_arsize),
        .s_axi_arburst   (s_axi_arburst),
        .s_axi_arqos     (s_axi_arqos),
        .s_axi_arvalid   (s_axi_arvalid),
        .s_axi_arready   (s_axi_arready),
        .s_axi_rid       (s_axi_rid),
        .s_axi_rdata     (s_axi_rdata),
        .s_axi_rresp     (s_axi_rresp),
        .s_axi_rlast     (s_axi_rlast),
        .s_axi_rvalid    (s_axi_rvalid),
        .s_axi_rready    (s_axi_rready),
        .req_valid       (axi_req_valid),
        .req_ready       (axi_req_ready),
        .req_is_write    (axi_req_is_write),
        .req_is_bc4      (axi_req_is_bc4),
        .req_is_rmw_rd   (axi_req_is_rmw_rd),
        .req_addr        (axi_req_addr),
        .req_port_id     (axi_req_port_id),
        .req_axi_id      (axi_req_axi_id),
        .req_rd_tag      (axi_req_rd_tag),
        .req_wdata       (axi_req_wdata),
        .req_wstrb       (axi_req_wstrb),
        .rd_ret_valid    (rd_ret_valid),
        .rd_ret_is_rmw   (rd_ret_is_rmw),
        .rd_ret_is_scrub (rd_ret_is_scrub),
        .rd_ret_tag      (rd_ret_tag),
        .rd_ret_data     (ecc_rd_data),
        .rd_ret_dbe      (ecc_dbe_detected)
    );

    //--------------------------------------------------------------------------
    // 5. CAM Command Queue & FR-FCFS Scheduler
    //--------------------------------------------------------------------------
    ddr4c_cmd_queue #(
        .CMD_Q_DEPTH (CMD_Q_DEPTH),
        .AXI_ID_W    (AXI_ID_W),
        .AXI_ADDR_W  (LINE_ADDR_W),
        .DQ_WIDTH    (DQ_WIDTH),
        .NUM_RANKS   (NUM_RANKS),
        .BG_WIDTH    (BG_WIDTH),
        .BA_WIDTH    (BA_WIDTH),
        .ROW_WIDTH   (ROW_WIDTH),
        .COL_WIDTH   (COL_WIDTH),
        .TAG_W       (TAG_W),
        .TOT_BANKS   (TOT_BANKS)
    ) u_cmd_q (
        .clk                (dfi_clk),
        .rst_n              (dfi_rst_n),
        .push_valid         (q_push_valid),
        .push_ready         (q_push_ready),
        .push_is_write      (q_push_is_write),
        .push_is_bc4        (q_push_is_bc4),
        .push_is_scrub      (q_push_is_scrub),
        .push_is_rmw_rd     (q_push_is_rmw_rd),
        .push_rank          (q_push_rank),
        .push_bg            (q_push_bg),
        .push_bank          (q_push_bank),
        .push_row           (q_push_row),
        .push_col           (q_push_col),
        .push_addr          (q_push_addr),
        .push_port_id       (q_push_port_id),
        .push_axi_id        (q_push_axi_id),
        .push_rd_tag        (q_push_rd_tag),
        .push_wdata         (q_push_wdata),
        .push_wstrb         (q_push_wstrb),
        .sched_enable       (sched_enable),
        .cfg_auto_precharge (cfg_auto_precharge),
        .cfg_page_policy    (cfg_page_policy),
        .cfg_age_limit      (cfg_age_limit),
        .cfg_rw_batch_limit (cfg_rw_batch_limit),
        .bank_open          (bank_open),
        .open_row           (open_row),
        .can_act            (can_act),
        .can_pre            (can_pre),
        .can_rd             (can_rd),
        .can_wr             (can_wr),
        .can_auto_pre       (can_auto_pre),
        .cmd_valid          (sched_cmd_valid),
        .cmd_type           (sched_cmd_type),
        .cmd_rank           (sched_cmd_rank),
        .cmd_bg             (sched_cmd_bg),
        .cmd_bank           (sched_cmd_bank),
        .cmd_row            (sched_cmd_row),
        .cmd_col            (sched_cmd_col),
        .cmd_is_bc4         (sched_cmd_is_bc4),
        .cmd_is_scrub       (sched_cmd_is_scrub),
        .cmd_is_rmw_rd      (sched_cmd_is_rmw_rd),
        .cmd_rd_tag         (sched_cmd_rd_tag),
        .cmd_addr           (sched_cmd_addr),
        .cmd_wdata          (sched_cmd_wdata),
        .cmd_wstrb          (sched_cmd_wstrb),
        .q_empty            (q_empty),
        .perf_hit_pulse     (perf_hit_inc),
        .perf_miss_pulse    (perf_miss_inc),
        .perf_rd_pulse      (perf_rd_inc),
        .perf_wr_pulse      (perf_wr_inc)
    );

    //--------------------------------------------------------------------------
    // 6. CK-Accurate JEDEC Timing Engine
    //--------------------------------------------------------------------------
    ddr4c_timing_engine #(
        .NUM_RANKS (NUM_RANKS),
        .BG_WIDTH  (BG_WIDTH),
        .BA_WIDTH  (BA_WIDTH),
        .TOT_BANKS (TOT_BANKS)
    ) u_timing (
        .clk           (dfi_clk),
        .rst_n         (dfi_rst_n),
        .cfg_trcd      (cfg_trcd),
        .cfg_trp       (cfg_trp),
        .cfg_tras      (cfg_tras),
        .cfg_trc       (cfg_trc),
        .cfg_trrd_s    (cfg_trrd_s),
        .cfg_trrd_l    (cfg_trrd_l),
        .cfg_tfaw      (cfg_tfaw),
        .cfg_tccd_s    (cfg_tccd_s),
        .cfg_tccd_l    (cfg_tccd_l),
        .cfg_twtr_s    (cfg_twtr_s),
        .cfg_twtr_l    (cfg_twtr_l),
        .cfg_trtw      (cfg_trtw),
        .cfg_trtp      (cfg_trtp),
        .cfg_twr       (cfg_twr),
        .cfg_cl        (cfg_cl),
        .cfg_cwl       (cfg_cwl),
        .cfg_trfc      (cfg_trfc),
        .cfg_tmrd      (cfg_tmrd),
        .cfg_tmod      (cfg_tmod),
        .cfg_txp       (cfg_txp),
        .cfg_tcke      (cfg_tcke),
        .cfg_tzqinit   (cfg_tzqinit),
        .cfg_tzqcs     (cfg_tzqcs),
        .cfg_txs       (cfg_txs),
        .cmd_type      (iss_cmd_valid ? iss_cmd_type : 4'd0),
        .cmd_rank      (iss_cmd_rank),
        .cmd_all_ranks (iss_cmd_all_ranks),
        .cmd_bg        (iss_cmd_bg),
        .cmd_bank      (iss_cmd_bank),
        .can_act       (can_act),
        .can_pre       (can_pre),
        .can_rd        (can_rd),
        .can_wr        (can_wr),
        .can_auto_pre  (can_auto_pre),
        .can_prea      (can_prea),
        .can_ref       (can_ref),
        .can_mrs       (can_mrs),
        .can_zq        (can_zq),
        .can_sre       (can_sre),
        .can_srx       (can_srx),
        .can_pde       (can_pde),
        .can_pdx       (can_pdx),
        .all_idle      (all_idle)
    );

    //--------------------------------------------------------------------------
    // 7. Open-Page Bank State FSM
    //--------------------------------------------------------------------------
    ddr4c_bank_fsm #(
        .NUM_RANKS (NUM_RANKS),
        .BG_WIDTH  (BG_WIDTH),
        .BA_WIDTH  (BA_WIDTH),
        .ROW_WIDTH (ROW_WIDTH),
        .TOT_BANKS (TOT_BANKS)
    ) u_bank_fsm (
        .clk              (dfi_clk),
        .rst_n            (dfi_rst_n),
        .cmd_type         (iss_cmd_valid ? iss_cmd_type : 4'd0),
        .cmd_rank         (iss_cmd_rank),
        .cmd_all_ranks    (iss_cmd_all_ranks),
        .cmd_bg           (iss_cmd_bg),
        .cmd_bank         (iss_cmd_bank),
        .cmd_row          (iss_cmd_row),
        .bank_open        (bank_open),
        .open_row         (open_row),
        .any_bank_open    (any_bank_open),
        .active_banks_cnt (st_active_banks_cnt)
    );

    //--------------------------------------------------------------------------
    // 8. Maintenance, Init, Refresh, ZQCS, SR/PD, Scrubber & DFI Update FSM
    //--------------------------------------------------------------------------
    ddr4c_maint_seq #(
        .NUM_RANKS  (NUM_RANKS),
        .DQ_WIDTH   (DQ_WIDTH),
        .AXI_ADDR_W (AXI_ADDR_W)
    ) u_maint (
        .clk                  (dfi_clk),
        .rst_n                (dfi_rst_n),
        .cfg_init_start       (cfg_init_start),
        .cfg_fast_init        (cfg_fast_init),
        .cfg_ecc_en           (cfg_ecc_en),
        .cfg_scrub_en         (cfg_scrub_en),
        .cfg_fgr_mode         (cfg_fgr_mode),
        .cfg_sr_req           (cfg_sr_req),
        .cfg_pd_req           (cfg_pd_req),
        .cfg_zqcs_en          (cfg_zqcs_en),
        .cfg_trfc             (cfg_trfc),
        .cfg_trefi            (cfg_trefi),
        .cfg_mr0              (cfg_mr0[13:0]),
        .cfg_mr1              (cfg_mr1[13:0]),
        .cfg_mr2              (cfg_mr2[13:0]),
        .cfg_mr3              (cfg_mr3[13:0]),
        .cfg_mr4              (cfg_mr4[13:0]),
        .cfg_mr5              (cfg_mr5[13:0]),
        .cfg_mr6              (cfg_mr6[13:0]),
        .cfg_sw_cmd_go        (cfg_sw_cmd_go),
        .cfg_sw_cmd_type      (cfg_sw_cmd_type),
        .cfg_sw_mr_idx        (cfg_sw_mr_idx),
        .cfg_sw_rank_sel      (cfg_sw_rank_sel),
        .cfg_sw_addr_val      (cfg_sw_addr_val),
        .cfg_scrub_interval   (cfg_scrub_interval),
        .cfg_scrub_max_blks   (cfg_scrub_max_blks),
        .any_bank_open        (any_bank_open),
        .q_empty              (q_empty),
        .can_prea             (can_prea),
        .can_ref              (can_ref),
        .can_mrs              (can_mrs),
        .can_zq               (can_zq),
        .can_sre              (can_sre),
        .can_srx              (can_srx),
        .can_pde              (can_pde),
        .can_pdx              (can_pdx),
        .all_idle             (all_idle),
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
        .maint_cmd_valid      (maint_cmd_valid),
        .maint_cmd_type       (maint_cmd_type),
        .maint_cmd_rank       (maint_cmd_rank),
        .maint_cmd_all_ranks  (maint_cmd_all_ranks),
        .maint_cmd_mr_idx     (maint_cmd_mr_idx),
        .maint_cmd_addr       (maint_cmd_addr),
        .maint_cke            (maint_cke),
        .maint_reset_n        (maint_reset_n),
        .sched_enable         (sched_enable),
        .scrub_req_valid      (scrub_req_valid),
        .scrub_req_ready      (scrub_req_ready),
        .scrub_req_is_write   (scrub_req_is_write),
        .scrub_req_blk_idx    (scrub_req_blk_idx),
        .scrub_req_wdata      (scrub_req_wdata),
        .scrub_rd_valid       (rd_ret_valid && rd_ret_is_scrub),
        .scrub_rd_sbe         (ecc_sbe_detected),
        .scrub_rd_dbe         (ecc_dbe_detected),
        .scrub_rd_data        (ecc_rd_data),
        .st_init_done         (st_init_done),
        .st_sr_active         (st_sr_active),
        .st_pd_active         (st_pd_active),
        .st_ref_busy          (st_ref_busy),
        .st_zq_busy           (st_zq_busy),
        .st_scrub_busy        (st_scrub_busy),
        .sw_cmd_ack           (sw_cmd_ack)
    );

    //--------------------------------------------------------------------------
    // 9. DFI 4.0 (1:4) Adapter
    //--------------------------------------------------------------------------
    ddr4c_dfi_adapter #(
        .AXI_ADDR_W (LINE_ADDR_W),
        .DQ_WIDTH   (DQ_WIDTH),
        .ECC_ENABLE (ECC_ENABLE),
        .PHY_DQ_W   (PHY_DQ_W),
        .PHY_DM_W   (PHY_DM_W),
        .NUM_RANKS  (NUM_RANKS),
        .BG_WIDTH   (BG_WIDTH),
        .BA_WIDTH   (BA_WIDTH),
        .ROW_WIDTH  (ROW_WIDTH),
        .COL_WIDTH  (COL_WIDTH),
        .TAG_W      (TAG_W)
    ) u_dfi (
        .clk              (dfi_clk),
        .rst_n            (dfi_rst_n),
        .cfg_tphy_wrlat   (cfg_tphy_wrlat),
        .cfg_trddata_en   (cfg_trddata_en),
        .cfg_tphy_wrdata  (cfg_tphy_wrdata),
        .cfg_odt_wr_dur   (cfg_odt_wr_dur),
        .cfg_odt_rd_dur   (cfg_odt_rd_dur),
        .cmd_valid        (iss_cmd_valid),
        .cmd_type         (iss_cmd_type),
        .cmd_rank         (iss_cmd_rank),
        .cmd_all_ranks    (iss_cmd_all_ranks),
        .cmd_bg           (iss_cmd_bg),
        .cmd_bank         (iss_cmd_bank),
        .cmd_row          (iss_cmd_row),
        .cmd_col          (iss_cmd_col),
        .cmd_is_bc4       (iss_cmd_is_bc4),
        .cmd_mr_idx       (maint_cmd_mr_idx),
        .cmd_mr_addr      (maint_cmd_addr),
        .cmd_is_scrub     (sched_cmd_is_scrub),
        .cmd_is_rmw_rd    (sched_cmd_is_rmw_rd),
        .cmd_rd_tag       (sched_cmd_rd_tag),
        .cmd_addr         (sched_cmd_addr),
        .maint_cke        (maint_cke),
        .maint_reset_n    (maint_reset_n),
        .wr_code_in       (ecc_wr_code),
        .wr_strb_in       (sched_cmd_wstrb),
        .rd_ret_valid     (rd_ret_valid),
        .rd_ret_code      (rd_ret_code),
        .rd_ret_tag       (rd_ret_tag),
        .rd_ret_is_rmw    (rd_ret_is_rmw),
        .rd_ret_is_scrub  (rd_ret_is_scrub),
        .rd_ret_addr      (rd_ret_addr),
        .dfi_address      (dfi_address),
        .dfi_bank         (dfi_bank),
        .dfi_bg           (dfi_bg),
        .dfi_act_n        (dfi_act_n),
        .dfi_ras_n        (dfi_ras_n),
        .dfi_cas_n        (dfi_cas_n),
        .dfi_we_n         (dfi_we_n),
        .dfi_cs_n         (dfi_cs_n),
        .dfi_cke          (dfi_cke),
        .dfi_odt          (dfi_odt),
        .dfi_reset_n      (dfi_reset_n),
        .dfi_parity_in    (dfi_parity_in),
        .dfi_wrdata_en    (dfi_wrdata_en),
        .dfi_wrdata       (dfi_wrdata),
        .dfi_wrdata_mask  (dfi_wrdata_mask),
        .dfi_rddata_en    (dfi_rddata_en),
        .dfi_rddata       (dfi_rddata),
        .dfi_rddata_valid (dfi_rddata_valid)
    );

endmodule
