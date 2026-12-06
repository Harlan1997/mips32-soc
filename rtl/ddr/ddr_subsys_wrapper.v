// =============================================================================
// File Name: ddr_subsys_wrapper.v
// Design:    Product DDR4 Subsystem Wrapper (AXI4 + Status <-> DDR4 x16 Pins)
// Description:
//   Integrates the synthesizable AXI4-to-DFI 4.0 DDR4 controller with the
//   vendor-replaceable DDR4 PHY wrapper. Contains ZERO behavioral DRAM arrays.
// =============================================================================

`include "soc_config.vh"

module ddr_subsys_wrapper #(
    parameter integer T_RCD       = 2,
    parameter integer T_RP        = 2,
    parameter integer T_RAS       = 4,
    parameter integer T_RFC       = 4,
    parameter integer T_REFI      = 128,
    parameter integer T_WR        = 2,
    parameter integer INIT_CYCLES = 4,
    parameter integer RD_LATENCY  = 2,
    parameter [0:0]   FAST_MODE   = 1'b0,
    parameter [0:0]   INJECT_FATAL = 1'b0
) (
    input  wire        clk,
    input  wire        rst_n,

    // AXI4 Slave Interface (SoC Fabric side)
    input  wire [3:0]  s_awid,
    input  wire [31:0] s_awaddr,
    input  wire [7:0]  s_awlen,
    input  wire [2:0]  s_awsize,
    input  wire [1:0]  s_awburst,
    input  wire        s_awvalid,
    output wire        s_awready,
    input  wire [31:0] s_wdata,
    input  wire [3:0]  s_wstrb,
    input  wire        s_wlast,
    input  wire        s_wvalid,
    output wire        s_wready,
    output wire [3:0]  s_bid,
    output wire [1:0]  s_bresp,
    output wire        s_bvalid,
    input  wire        s_bready,

    input  wire [3:0]  s_arid,
    input  wire [31:0] s_araddr,
    input  wire [7:0]  s_arlen,
    input  wire [2:0]  s_arsize,
    input  wire [1:0]  s_arburst,
    input  wire        s_arvalid,
    output wire        s_arready,
    output wire [3:0]  s_rid,
    output wire [31:0] s_rdata,
    output wire [1:0]  s_rresp,
    output wire        s_rlast,
    output wire        s_rvalid,
    input  wire        s_rready,

    // Status / Control (0x4000_6000 APB status contract)
    input  wire        refresh_req,
    output wire        controller_present,
    output wire        init_done,
    output wire        training_done,
    output wire        refresh_busy,
    output wire        fatal_error,
    output wire [15:0] error_code,
    output wire        last_row_hit,
    output wire        last_row_miss,
    output wire        ecc_correctable_error,
    output wire        ecc_uncorrectable_error,

    // Programmable Timing & Self-Refresh APB CSR Interface (ddr4_cmd_scheduler)
    input  wire        cfg_psel,
    input  wire        cfg_penable,
    input  wire        cfg_pwrite,
    input  wire [7:0]  cfg_paddr,
    input  wire [31:0] cfg_pwdata,
    output wire [31:0] cfg_prdata,
    output wire        cfg_pready,
    output wire        cfg_pslverr,
    output wire        self_refresh_active,

    // External DDR4 x16 Single-Rank Pins
    output wire        ddr_ck_t,
    output wire        ddr_ck_c,
    output wire        ddr_cke,
    output wire        ddr_cs_n,
    output wire        ddr_act_n,
    output wire [16:0] ddr_addr,
    output wire [1:0]  ddr_ba,
    output wire        ddr_bg,
    output wire        ddr_odt,
    output wire        ddr_reset_n,
    inout  wire [15:0] ddr_dq,
    inout  wire [1:0]  ddr_dqs_t,
    inout  wire [1:0]  ddr_dqs_c,
    output wire [1:0]  ddr_dm_n
);

    // Internal DFI 4.0 bus between Controller and PHY
    wire [16:0] dfi_address;
    wire [1:0]  dfi_bank;
    wire        dfi_bg;
    wire        dfi_act_n;
    wire        dfi_ras_n;
    wire        dfi_cas_n;
    wire        dfi_we_n;
    wire        dfi_cs_n;
    wire        dfi_cke;
    wire        dfi_odt;
    wire        dfi_reset_n;
    wire        dfi_wrdata_en;
    wire [31:0] dfi_wrdata;
    wire [3:0]  dfi_wrdata_mask;
    wire        dfi_rddata_en;
    wire [31:0] dfi_rddata;
    wire        dfi_rddata_valid;
    wire        dfi_init_start;
    wire        dfi_init_complete;
    wire        dfi_ctrlupd_req;
    wire        dfi_ctrlupd_ack;
    wire        dfi_phyupd_req;
    wire        dfi_phyupd_ack;

    // Runtime programmable JEDEC timing & Self-Refresh CSR block (ddr4_cmd_scheduler)
    wire [7:0]  sched_t_rcd, sched_t_rp, sched_t_ras, sched_t_rfc, sched_t_wr, sched_t_faw;
    wire [15:0] sched_t_refi;
    wire        sched_dfi_cke_out;
    wire        sched_in_self_refresh;
    wire        ctrl_self_refresh_active;
    reg         sched_csr_written;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sched_csr_written <= 1'b0;
        end else if (cfg_psel && cfg_penable && cfg_pwrite &&
                     ((cfg_paddr[5:2] == 4'h0) || (cfg_paddr[5:2] == 4'h1))) begin
            sched_csr_written <= 1'b1;
        end
    end

    ddr4_cmd_scheduler u_ddr4_sched (
        .clk                   (clk),
        .rst_n                 (rst_n),
        .psel                  (cfg_psel),
        .penable               (cfg_penable),
        .pwrite                (cfg_pwrite),
        .paddr                 (cfg_paddr),
        .pwdata                (cfg_pwdata),
        .prdata                (cfg_prdata),
        .pready                (cfg_pready),
        .pslverr               (cfg_pslverr),
        .cfg_t_rcd             (sched_t_rcd),
        .cfg_t_rp              (sched_t_rp),
        .cfg_t_ras             (sched_t_ras),
        .cfg_t_rfc             (sched_t_rfc),
        .cfg_t_wr              (sched_t_wr),
        .cfg_t_faw             (sched_t_faw),
        .cfg_t_refi            (sched_t_refi),
        .dfi_cke_out           (sched_dfi_cke_out),
        .in_self_refresh       (sched_in_self_refresh),
        .in_valid              (1'b0),
        .in_ready              (),
        .in_is_write           (1'b0),
        .in_id                 (4'd0),
        .in_bank               (3'd0),
        .in_row                (17'd0),
        .in_col                (10'd0),
        .out_valid             (),
        .out_ready             (1'b1),
        .out_is_write          (),
        .out_id                (),
        .out_bank              (),
        .out_row               (),
        .out_col               (),
        .out_row_hit           (),
        .stat_row_hit_reorders ()
    );

    assign self_refresh_active = ctrl_self_refresh_active;
    wire _unused_ddr4_sched = &{1'b0, sched_t_faw, sched_dfi_cke_out};

    axi_ddr4_dfi_controller #(
        .T_RCD        (T_RCD),
        .T_RP         (T_RP),
        .T_RAS        (T_RAS),
        .T_RFC        (T_RFC),
        .T_REFI       (T_REFI),
        .T_WR         (T_WR),
        .FAST_MODE    (FAST_MODE),
        .INJECT_FATAL (INJECT_FATAL)
    ) u_ddr4_ctrl (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .s_awid                  (s_awid),
        .s_awaddr                (s_awaddr),
        .s_awlen                 (s_awlen),
        .s_awsize                (s_awsize),
        .s_awburst               (s_awburst),
        .s_awvalid               (s_awvalid),
        .s_awready               (s_awready),
        .s_wdata                 (s_wdata),
        .s_wstrb                 (s_wstrb),
        .s_wlast                 (s_wlast),
        .s_wvalid                (s_wvalid),
        .s_wready                (s_wready),
        .s_bid                   (s_bid),
        .s_bresp                 (s_bresp),
        .s_bvalid                (s_bvalid),
        .s_bready                (s_bready),
        .s_arid                  (s_arid),
        .s_araddr                (s_araddr),
        .s_arlen                 (s_arlen),
        .s_arsize                (s_arsize),
        .s_arburst               (s_arburst),
        .s_arvalid               (s_arvalid),
        .s_arready               (s_arready),
        .s_rid                   (s_rid),
        .s_rdata                 (s_rdata),
        .s_rresp                 (s_rresp),
        .s_rlast                 (s_rlast),
        .s_rvalid                (s_rvalid),
        .s_rready                (s_rready),
        .refresh_req             (refresh_req),
        .controller_present      (controller_present),
        .init_done               (init_done),
        .training_done           (training_done),
        .refresh_busy            (refresh_busy),
        .fatal_error             (fatal_error),
        .error_code              (error_code),
        .last_row_hit            (last_row_hit),
        .last_row_miss           (last_row_miss),
        .ecc_correctable_error   (ecc_correctable_error),
        .ecc_uncorrectable_error (ecc_uncorrectable_error),
        .cfg_timing_en           (sched_csr_written),
        .cfg_t_rcd               (sched_t_rcd),
        .cfg_t_rp                (sched_t_rp),
        .cfg_t_ras               (sched_t_ras),
        .cfg_t_rfc               (sched_t_rfc),
        .cfg_t_wr                (sched_t_wr),
        .cfg_t_refi              (sched_t_refi),
        .self_refresh_req        (sched_in_self_refresh),
        .self_refresh_active     (ctrl_self_refresh_active),
        .ecc_enable              (1'b0),
        .dfi_wrdata_ecc          (),
        .dfi_rddata_ecc          (7'd0),
        .dfi_address             (dfi_address),
        .dfi_bank                (dfi_bank),
        .dfi_bg                  (dfi_bg),
        .dfi_act_n               (dfi_act_n),
        .dfi_ras_n               (dfi_ras_n),
        .dfi_cas_n               (dfi_cas_n),
        .dfi_we_n                (dfi_we_n),
        .dfi_cs_n                (dfi_cs_n),
        .dfi_cke                 (dfi_cke),
        .dfi_odt                 (dfi_odt),
        .dfi_reset_n             (dfi_reset_n),
        .dfi_wrdata_en           (dfi_wrdata_en),
        .dfi_wrdata              (dfi_wrdata),
        .dfi_wrdata_mask         (dfi_wrdata_mask),
        .dfi_rddata_en           (dfi_rddata_en),
        .dfi_rddata              (dfi_rddata),
        .dfi_rddata_valid        (dfi_rddata_valid),
        .dfi_init_start          (dfi_init_start),
        .dfi_init_complete       (dfi_init_complete),
        .dfi_ctrlupd_req         (dfi_ctrlupd_req),
        .dfi_ctrlupd_ack         (dfi_ctrlupd_ack),
        .dfi_phyupd_req          (dfi_phyupd_req),
        .dfi_phyupd_ack          (dfi_phyupd_ack)
    );

    ddr4_phy_wrapper #(
        .INIT_CYCLES (INIT_CYCLES),
        .RD_LATENCY  (RD_LATENCY)
    ) u_ddr4_phy (
        .clk               (clk),
        .rst_n             (rst_n),
        .dfi_address       (dfi_address),
        .dfi_bank          (dfi_bank),
        .dfi_bg            (dfi_bg),
        .dfi_act_n         (dfi_act_n),
        .dfi_ras_n         (dfi_ras_n),
        .dfi_cas_n         (dfi_cas_n),
        .dfi_we_n          (dfi_we_n),
        .dfi_cs_n          (dfi_cs_n),
        .dfi_cke           (dfi_cke),
        .dfi_odt           (dfi_odt),
        .dfi_reset_n       (dfi_reset_n),
        .dfi_wrdata_en     (dfi_wrdata_en),
        .dfi_wrdata        (dfi_wrdata),
        .dfi_wrdata_mask   (dfi_wrdata_mask),
        .dfi_rddata_en     (dfi_rddata_en),
        .dfi_rddata        (dfi_rddata),
        .dfi_rddata_valid  (dfi_rddata_valid),
        .dfi_init_start    (dfi_init_start),
        .dfi_init_complete (dfi_init_complete),
        .dfi_ctrlupd_req   (dfi_ctrlupd_req),
        .dfi_ctrlupd_ack   (dfi_ctrlupd_ack),
        .dfi_phyupd_req    (dfi_phyupd_req),
        .dfi_phyupd_ack    (dfi_phyupd_ack),
        .ddr_ck_t          (ddr_ck_t),
        .ddr_ck_c          (ddr_ck_c),
        .ddr_cke           (ddr_cke),
        .ddr_cs_n          (ddr_cs_n),
        .ddr_act_n         (ddr_act_n),
        .ddr_addr          (ddr_addr),
        .ddr_ba            (ddr_ba),
        .ddr_bg            (ddr_bg),
        .ddr_odt           (ddr_odt),
        .ddr_reset_n       (ddr_reset_n),
        .ddr_dq            (ddr_dq),
        .ddr_dqs_t         (ddr_dqs_t),
        .ddr_dqs_c         (ddr_dqs_c),
        .ddr_dm_n          (ddr_dm_n)
    );

endmodule
