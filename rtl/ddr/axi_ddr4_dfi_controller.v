// =============================================================================
// File Name: axi_ddr4_dfi_controller.v
// Design:    Synthesizable AXI4-to-DFI 4.0 DDR4 Controller (v3.0 Commercial)
// Description:
//   Pure synthesizable protocol-level DDR4 controller speaking a standard
//   DFI 4.0 subset to an external/vendor DDR4 PHY wrapper. Contains zero
//   internal behavioral storage arrays and zero `initial` blocks.
//   v3.0 Commercial Features:
//     - 8-bank concurrent open-page table (2 bank groups x 4 banks, {bg,ba})
//       with per-bank tRAS/tWR/tRP, BG-aware tRRD_S/tRRD_L, 4-ACT tFAW window,
//       tWTR_L, tRTP, single-bank PRE on conflict, and PREA on REF/SRE.
//     - JEDEC MR3->MR6->MR5->MR4->MR2->MR1->MR0 + ZQCL power-up sequence and
//       periodic ZQCS calibration after every ZQCS_REFS auto-refreshes.
//     - Inline SEC-DED ECC (ecc_secded_32) on DFI data path (dfi_wrdata_ecc /
//       dfi_rddata_ecc) with 1-bit auto-correction and 2-bit SLVERR reporting.
// =============================================================================

`include "soc_config.vh"

module axi_ddr4_dfi_controller #(
    parameter integer T_RCD         = 2,   // ACT -> RD/WR cycles
    parameter integer T_RP          = 2,   // PRE -> ACT/REF cycles
    parameter integer T_RAS         = 4,   // ACT -> PRE minimum cycles
    parameter integer T_RFC         = 4,   // REF -> next command cycles
    parameter integer T_REFI        = 128, // Auto-refresh interval cycles
    parameter integer T_WR          = 2,   // Write recovery (last WR -> PRE)
    parameter integer T_RTP         = 1,   // Read to Precharge
    parameter integer T_RRD_S       = 2,   // ACT -> ACT different bank group
    parameter integer T_RRD_L       = 3,   // ACT -> ACT same bank group
    parameter integer T_WTR_L       = 3,   // WR -> RD turnaround
    parameter integer T_FAW         = 8,   // 4-Activate Window
    parameter integer T_MRD         = 2,   // MRS -> MRS/ZQCL gap
    parameter integer T_ZQINIT      = 4,   // ZQCL calibration wait
    parameter integer T_ZQCS        = 2,   // ZQCS calibration wait
    parameter integer ZQCS_REFS     = 8,   // Auto-refreshes between ZQCS
    parameter [0:0]   FAST_MODE     = 1'b0,
    parameter [0:0]   INJECT_FATAL  = 1'b0
) (
    input  wire        clk,
    input  wire        rst_n,

    // AXI4 Slave Interface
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
    output reg  [3:0]  s_bid,
    output reg  [1:0]  s_bresp,
    output reg         s_bvalid,
    input  wire        s_bready,

    input  wire [3:0]  s_arid,
    input  wire [31:0] s_araddr,
    input  wire [7:0]  s_arlen,
    input  wire [2:0]  s_arsize,
    input  wire [1:0]  s_arburst,
    input  wire        s_arvalid,
    output wire        s_arready,
    output reg  [3:0]  s_rid,
    output reg  [31:0] s_rdata,
    output reg  [1:0]  s_rresp,
    output reg         s_rlast,
    output reg         s_rvalid,
    input  wire        s_rready,

    // Status / Control (compatible with 0x4000_6000 APB status contract)
    input  wire        refresh_req,
    output wire        controller_present,
    output wire        init_done,
    output wire        training_done,
    output wire        refresh_busy,
    output wire        fatal_error,
    output wire [15:0] error_code,
    output reg         last_row_hit,
    output reg         last_row_miss,
    output wire        ecc_correctable_error,
    output wire        ecc_uncorrectable_error,

    // Runtime programmable JEDEC timing override & Self-Refresh control (from ddr4_cmd_scheduler)
    input  wire        cfg_timing_en,
    input  wire [7:0]  cfg_t_rcd,
    input  wire [7:0]  cfg_t_rp,
    input  wire [7:0]  cfg_t_ras,
    input  wire [7:0]  cfg_t_rfc,
    input  wire [7:0]  cfg_t_wr,
    input  wire [15:0] cfg_t_refi,
    input  wire        self_refresh_req,
    output wire        self_refresh_active,

    // Optional inline SEC-DED ECC sideband (7 check bits per 32-bit word)
    input  wire        ecc_enable,
    output reg  [6:0]  dfi_wrdata_ecc,
    input  wire [6:0]  dfi_rddata_ecc,

    // DFI 4.0 Subset Interface
    output reg  [16:0] dfi_address,
    output reg  [1:0]  dfi_bank,
    output reg         dfi_bg,
    output reg         dfi_act_n,
    output reg         dfi_ras_n,
    output reg         dfi_cas_n,
    output reg         dfi_we_n,
    output reg         dfi_cs_n,
    output wire        dfi_cke,
    output reg         dfi_odt,
    output wire        dfi_reset_n,
    output reg         dfi_wrdata_en,
    output reg  [31:0] dfi_wrdata,
    output reg  [3:0]  dfi_wrdata_mask,
    output reg         dfi_rddata_en,
    input  wire [31:0] dfi_rddata,
    input  wire        dfi_rddata_valid,
    output reg         dfi_init_start,
    input  wire        dfi_init_complete,
    output wire        dfi_ctrlupd_req,
    input  wire        dfi_ctrlupd_ack,
    input  wire        dfi_phyupd_req,
    output reg         dfi_phyupd_ack
);

    localparam [3:0] ERR_FATAL = 4'h4;
    localparam [3:0] ERR_WLAST = 4'h5;

    localparam [4:0] ST_INIT         = 5'd0;
    localparam [4:0] ST_READY        = 5'd1;
    localparam [4:0] ST_PRE          = 5'd2;
    localparam [4:0] ST_PRE_WAIT     = 5'd3;
    localparam [4:0] ST_ACT          = 5'd4;
    localparam [4:0] ST_ACT_WAIT     = 5'd5;
    localparam [4:0] ST_READ_ISSUE   = 5'd6;
    localparam [4:0] ST_READ_WAIT    = 5'd7;
    localparam [4:0] ST_READ_RESP    = 5'd8;
    localparam [4:0] ST_WRITE_DATA   = 5'd9;
    localparam [4:0] ST_REFRESH      = 5'd10;
    localparam [4:0] ST_REF_WAIT     = 5'd11;
    localparam [4:0] ST_PHYUPD       = 5'd12;
    localparam [4:0] ST_FATAL        = 5'd13;
    localparam [4:0] ST_SELF_REFRESH = 5'd14;
    localparam [4:0] ST_SR_EXIT      = 5'd15;
    localparam [4:0] ST_MRS          = 5'd16;
    localparam [4:0] ST_MRS_WAIT     = 5'd17;
    localparam [4:0] ST_ZQCL         = 5'd18;
    localparam [4:0] ST_ZQ_WAIT      = 5'd19;
    localparam [4:0] ST_ZQCS         = 5'd20;

    localparam [15:0] T_XS_CYCLES    = 16'd8;

    wire [15:0] eff_t_rcd  = cfg_timing_en ? {8'd0, cfg_t_rcd} : T_RCD[15:0];
    wire [15:0] eff_t_rp   = cfg_timing_en ? {8'd0, cfg_t_rp}  : T_RP[15:0];
    wire [15:0] eff_t_ras  = cfg_timing_en ? {8'd0, cfg_t_ras} : T_RAS[15:0];
    wire [15:0] eff_t_rfc  = cfg_timing_en ? {8'd0, cfg_t_rfc} : T_RFC[15:0];
    wire [15:0] eff_t_wr   = cfg_timing_en ? {8'd0, cfg_t_wr}  : T_WR[15:0];
    wire [15:0] eff_t_refi = cfg_timing_en ? cfg_t_refi        : T_REFI[15:0];

    reg [4:0]  state;
    reg [15:0] timer;
    reg [15:0] refresh_timer;
    reg [2:0]  mrs_step;
    reg [7:0]  ref_since_zqcs;

    // 8-bank concurrent open-page table (2 bank groups x 4 banks)
    reg [7:0]  bank_open;
    reg [15:0] bank_row       [0:7];
    reg [15:0] bank_ras_timer [0:7];
    reg [15:0] bank_wr_timer  [0:7];
    reg [15:0] bank_rp_timer  [0:7];
    reg [15:0] rrd_s_timer;
    reg [15:0] rrd_l_timer;
    reg        last_act_bg;
    reg [15:0] wtr_timer;
    reg [15:0] rtp_timer;
    reg [7:0]  faw_timer0, faw_timer1, faw_timer2, faw_timer3;

    reg        pending_is_write;
    reg        pre_for_refresh;
    reg        pre_for_sr;

    reg        write_active;
    reg [3:0]  write_id;
    reg [31:0] write_addr;
    reg [7:0]  write_left;
    reg        write_bad;

    reg        read_active;
    reg [3:0]  read_id;
    reg [31:0] read_addr;
    reg [7:0]  read_left;
    reg        read_bad;

    reg [31:0] command_addr;
    reg [15:0] error_code_r;
    reg        ecc_corr_r;
    reg        ecc_uncorr_r;

    // -------------------------------------------------------------------------
    // Inline SEC-DED ECC encoder/decoder (ecc_secded_32)
    //   Check bits sit at Hamming positions {32, 16, 8, 4, 2, 1, 0}
    // -------------------------------------------------------------------------
    function [38:0] pack_ecc_codeword;
        input [31:0] d;
        input [6:0]  pbits;
        reg   [38:0] cw;
        integer      p, di;
        begin
            cw = 39'd0;
            di = 0;
            for (p = 1; p <= 38; p = p + 1) begin
                if ((p != 1) && (p != 2) && (p != 4) &&
                    (p != 8) && (p != 16) && (p != 32)) begin
                    cw[p] = d[di];
                    di = di + 1;
                end
            end
            cw[0]  = pbits[0];
            cw[1]  = pbits[1];
            cw[2]  = pbits[2];
            cw[4]  = pbits[3];
            cw[8]  = pbits[4];
            cw[16] = pbits[5];
            cw[32] = pbits[6];
            pack_ecc_codeword = cw;
        end
    endfunction

    wire [38:0] ecc_enc_cw;
    wire [38:0] ecc_dec_in = pack_ecc_codeword(dfi_rddata, dfi_rddata_ecc);
    wire [31:0] ecc_dec_data;
    wire        ecc_corr_w;
    wire        ecc_uncorr_w;

    ecc_secded_32 u_dfi_ecc (
        .data_in            (s_wdata),
        .code_in            (ecc_dec_in),
        .code_out           (ecc_enc_cw),
        .data_out           (ecc_dec_data),
        .correctable_error  (ecc_corr_w),
        .uncorrectable_error(ecc_uncorr_w)
    );

    wire [6:0] ecc_enc_pbits = {ecc_enc_cw[32], ecc_enc_cw[16], ecc_enc_cw[8],
                                ecc_enc_cw[4],  ecc_enc_cw[2],  ecc_enc_cw[1],
                                ecc_enc_cw[0]};

    wire [32:0] aw_last_addr = {1'b0, s_awaddr} + ({25'd0, s_awlen} << s_awsize);
    wire        aw_valid_burst = (s_awaddr[1:0] == 2'b00) &&
                                 (s_awsize == 3'd2) && (s_awburst == 2'b01) &&
                                 (s_awlen <= 8'd15) &&
                                 (s_awaddr >= `SOC_DDR_BASE) &&
                                 (aw_last_addr[31:0] < (`SOC_DDR_BASE + `SOC_DDR_SIZE)) &&
                                 (aw_last_addr[31:12] == s_awaddr[31:12]);

    wire [32:0] ar_last_addr = {1'b0, s_araddr} + ({25'd0, s_arlen} << s_arsize);
    wire        ar_valid_burst = (s_araddr[1:0] == 2'b00) &&
                                 (s_arsize == 3'd2) && (s_arburst == 2'b01) &&
                                 (s_arlen <= 8'd15) &&
                                 (s_araddr >= `SOC_DDR_BASE) &&
                                 (ar_last_addr[31:0] < (`SOC_DDR_BASE + `SOC_DDR_SIZE)) &&
                                 (ar_last_addr[31:12] == s_araddr[31:12]);

    // Lossless DDR4 address slicing matching SOC_DDR_SIZE = 128 MB:
    //   row  = addr[27:12] (16 bits)
    //   bank = addr[10:8]  (bg=addr[10], ba=addr[9:8])
    //   col  = {addr[11], addr[7:2]} (7 bits -> 128 words per bank-row slice)
    wire [15:0] cmd_row  = command_addr[27:12];
    wire [2:0]  cmd_bank = command_addr[10:8];
    wire [2:0]  rd_bank  = read_addr[10:8];
    wire [2:0]  wr_bank  = write_addr[10:8];
    wire [6:0]  rd_col   = {read_addr[11], read_addr[7:2]};
    wire [6:0]  wr_col   = {write_addr[11], write_addr[7:2]};

    wire any_bank_open = |bank_open;
    wire all_banks_pre_ready =
        (rtp_timer == 16'd0) &&
        (!bank_open[0] || ((bank_ras_timer[0] == 16'd0) && (bank_wr_timer[0] == 16'd0))) &&
        (!bank_open[1] || ((bank_ras_timer[1] == 16'd0) && (bank_wr_timer[1] == 16'd0))) &&
        (!bank_open[2] || ((bank_ras_timer[2] == 16'd0) && (bank_wr_timer[2] == 16'd0))) &&
        (!bank_open[3] || ((bank_ras_timer[3] == 16'd0) && (bank_wr_timer[3] == 16'd0))) &&
        (!bank_open[4] || ((bank_ras_timer[4] == 16'd0) && (bank_wr_timer[4] == 16'd0))) &&
        (!bank_open[5] || ((bank_ras_timer[5] == 16'd0) && (bank_wr_timer[5] == 16'd0))) &&
        (!bank_open[6] || ((bank_ras_timer[6] == 16'd0) && (bank_wr_timer[6] == 16'd0))) &&
        (!bank_open[7] || ((bank_ras_timer[7] == 16'd0) && (bank_wr_timer[7] == 16'd0)));

    wire cmd_bank_pre_ready = (rtp_timer == 16'd0) &&
                              (bank_ras_timer[cmd_bank] == 16'd0) &&
                              (bank_wr_timer[cmd_bank]  == 16'd0);

    wire act_rrd_ok = (rrd_s_timer == 16'd0) &&
                      ((last_act_bg != cmd_bank[2]) || (rrd_l_timer == 16'd0));
    wire act_faw_ok = (faw_timer3 == 8'd0);
    wire act_rp_ok  = (bank_rp_timer[cmd_bank] == 16'd0);
    wire act_ready  = act_rrd_ok && act_faw_ok && act_rp_ok;

    reg init_done_r;
    wire init_seq_active = (state == ST_INIT) || (state == ST_MRS) ||
                           (state == ST_MRS_WAIT) || (state == ST_ZQCL) ||
                           ((state == ST_ZQ_WAIT) && (ref_since_zqcs == 8'd0) && !init_done_r);

    wire controller_ready = (state == ST_READY) && !write_active &&
                            !read_active && !s_bvalid && !s_rvalid;
    wire refresh_due = refresh_req ||
                       ((!FAST_MODE) && (eff_t_refi > 16'd0) &&
                        (refresh_timer >= (eff_t_refi - 16'd1)) && controller_ready);

    assign controller_present      = 1'b1;
    assign init_done               = init_done_r && (state != ST_FATAL);
    assign training_done           = init_done;
    assign refresh_busy            = (state == ST_REFRESH) || (state == ST_REF_WAIT) ||
                                     (state == ST_ZQCS) || (state == ST_ZQ_WAIT) ||
                                     (state == ST_SELF_REFRESH) || (state == ST_SR_EXIT) ||
                                     ((state == ST_PRE || state == ST_PRE_WAIT) && (pre_for_refresh || pre_for_sr));
    assign self_refresh_active     = (state == ST_SELF_REFRESH) || (state == ST_SR_EXIT);
    assign fatal_error             = (state == ST_FATAL);
    assign error_code              = error_code_r;
    assign ecc_correctable_error   = ecc_corr_r;
    assign ecc_uncorrectable_error = ecc_uncorr_r;

    assign dfi_cke         = rst_n && (state != ST_SELF_REFRESH);
    assign dfi_reset_n     = rst_n;
    assign dfi_ctrlupd_req = 1'b0;

    assign s_awready = controller_ready && !refresh_due && !self_refresh_req && !dfi_phyupd_req;
    assign s_arready = controller_ready && !refresh_due && !self_refresh_req && !dfi_phyupd_req && !s_awvalid;
    assign s_wready  = (state == ST_WRITE_DATA) && write_active;

    wire _unused_dfi_ctrl = &{1'b0, dfi_ctrlupd_ack, init_seq_active};

    // Row-hit/miss telemetry against 8-bank open-page table
    wire aw_accept_ok = (state == ST_READY) && controller_ready && !refresh_due &&
                        !dfi_phyupd_req && s_awvalid && s_awready && aw_valid_burst;
    wire ar_accept_ok = (state == ST_READY) && controller_ready && !refresh_due &&
                        !dfi_phyupd_req && !(s_awvalid && s_awready) &&
                        s_arvalid && s_arready && ar_valid_burst;
    wire aw_is_hit    = bank_open[s_awaddr[10:8]] &&
                        (bank_row[s_awaddr[10:8]] == s_awaddr[27:12]);
    wire ar_is_hit    = bank_open[s_araddr[10:8]] &&
                        (bank_row[s_araddr[10:8]] == s_araddr[27:12]);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            last_row_hit  <= 1'b0;
            last_row_miss <= 1'b0;
        end else if (aw_accept_ok) begin
            last_row_hit  <= aw_is_hit;
            last_row_miss <= ~aw_is_hit;
        end else if (ar_accept_ok) begin
            last_row_hit  <= ar_is_hit;
            last_row_miss <= ~ar_is_hit;
        end
    end

    // JEDEC DDR4 MR3->MR6->MR5->MR4->MR2->MR1->MR0 encoding helper
    reg [2:0]  mrs_bank_sel;
    reg [16:0] mrs_addr_val;
    always @(*) begin
        case (mrs_step)
            3'd0: begin mrs_bank_sel = 3'd3; mrs_addr_val = 17'h0_0000; end // MR3: Normal op
            3'd1: begin mrs_bank_sel = 3'd6; mrs_addr_val = 17'h0_0800; end // MR6: tCCD_L=5
            3'd2: begin mrs_bank_sel = 3'd5; mrs_addr_val = 17'h0_0400; end // MR5: DM enabled
            3'd3: begin mrs_bank_sel = 3'd4; mrs_addr_val = 17'h0_0000; end // MR4: Normal temp
            3'd4: begin mrs_bank_sel = 3'd2; mrs_addr_val = 17'h0_0008; end // MR2: CWL=10
            3'd5: begin mrs_bank_sel = 3'd1; mrs_addr_val = 17'h0_0001; end // MR1: DLL enable
            default: begin mrs_bank_sel = 3'd0; mrs_addr_val = 17'h0_0110; end // MR0: DLL reset, BL8
        endcase
    end

    integer bi;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state            <= ST_INIT;
            init_done_r      <= 1'b0;
            timer            <= 16'd0;
            refresh_timer    <= 16'd0;
            mrs_step         <= 3'd0;
            ref_since_zqcs   <= 8'd0;
            pending_is_write <= 1'b0;
            pre_for_refresh  <= 1'b0;
            pre_for_sr       <= 1'b0;

            bank_open        <= 8'd0;
            for (bi = 0; bi < 8; bi = bi + 1) begin
                bank_row[bi]       <= 16'd0;
                bank_ras_timer[bi] <= 16'd0;
                bank_wr_timer[bi]  <= 16'd0;
                bank_rp_timer[bi]  <= 16'd0;
            end
            rrd_s_timer      <= 16'd0;
            rrd_l_timer      <= 16'd0;
            last_act_bg      <= 1'b0;
            wtr_timer        <= 16'd0;
            rtp_timer        <= 16'd0;
            faw_timer0       <= 8'd0;
            faw_timer1       <= 8'd0;
            faw_timer2       <= 8'd0;
            faw_timer3       <= 8'd0;

            write_active     <= 1'b0;
            write_id         <= 4'd0;
            write_addr       <= `SOC_DDR_BASE;
            write_left       <= 8'd0;
            write_bad        <= 1'b0;

            read_active      <= 1'b0;
            read_id          <= 4'd0;
            read_addr        <= `SOC_DDR_BASE;
            read_left        <= 8'd0;
            read_bad         <= 1'b0;

            command_addr     <= `SOC_DDR_BASE;
            error_code_r     <= 16'd0;
            ecc_corr_r       <= 1'b0;
            ecc_uncorr_r     <= 1'b0;

            s_bid            <= 4'd0;
            s_bresp          <= 2'b00;
            s_bvalid         <= 1'b0;
            s_rid            <= 4'd0;
            s_rdata          <= 32'd0;
            s_rresp          <= 2'b00;
            s_rlast          <= 1'b0;
            s_rvalid         <= 1'b0;

            dfi_address      <= 17'd0;
            dfi_bank         <= 2'd0;
            dfi_bg           <= 1'b0;
            dfi_act_n        <= 1'b1;
            dfi_ras_n        <= 1'b1;
            dfi_cas_n        <= 1'b1;
            dfi_we_n         <= 1'b1;
            dfi_cs_n         <= 1'b1;
            dfi_odt          <= 1'b0;
            dfi_wrdata_en    <= 1'b0;
            dfi_wrdata       <= 32'd0;
            dfi_wrdata_ecc   <= 7'd0;
            dfi_wrdata_mask  <= 4'hF;
            dfi_rddata_en    <= 1'b0;
            dfi_init_start   <= 1'b0;
            dfi_phyupd_ack   <= 1'b0;
        end else begin
            // Default DFI NOP/idle each cycle
            dfi_cs_n        <= 1'b1;
            dfi_act_n       <= 1'b1;
            dfi_ras_n       <= 1'b1;
            dfi_cas_n       <= 1'b1;
            dfi_we_n        <= 1'b1;
            dfi_odt         <= 1'b0;
            dfi_wrdata_en   <= 1'b0;
            dfi_wrdata_mask <= 4'hF;
            dfi_rddata_en   <= 1'b0;

            // Per-bank and global JEDEC countdown timers
            for (bi = 0; bi < 8; bi = bi + 1) begin
                if (bank_ras_timer[bi] > 16'd0)
                    bank_ras_timer[bi] <= bank_ras_timer[bi] - 16'd1;
                if (bank_wr_timer[bi] > 16'd0)
                    bank_wr_timer[bi] <= bank_wr_timer[bi] - 16'd1;
                if (bank_rp_timer[bi] > 16'd0)
                    bank_rp_timer[bi] <= bank_rp_timer[bi] - 16'd1;
            end
            if (rrd_s_timer > 16'd0) rrd_s_timer <= rrd_s_timer - 16'd1;
            if (rrd_l_timer > 16'd0) rrd_l_timer <= rrd_l_timer - 16'd1;
            if (wtr_timer   > 16'd0) wtr_timer   <= wtr_timer   - 16'd1;
            if (rtp_timer   > 16'd0) rtp_timer   <= rtp_timer   - 16'd1;
            if (faw_timer0  > 8'd0)  faw_timer0  <= faw_timer0  - 8'd1;
            if (faw_timer1  > 8'd0)  faw_timer1  <= faw_timer1  - 8'd1;
            if (faw_timer2  > 8'd0)  faw_timer2  <= faw_timer2  - 8'd1;
            if (faw_timer3  > 8'd0)  faw_timer3  <= faw_timer3  - 8'd1;

            if (s_bvalid && s_bready)
                s_bvalid <= 1'b0;

            if (INJECT_FATAL && (state != ST_FATAL)) begin
                state          <= ST_FATAL;
                error_code_r   <= {12'd0, ERR_FATAL};
                write_active   <= 1'b0;
                read_active    <= 1'b0;
                s_bvalid       <= 1'b0;
                s_rvalid       <= 1'b0;
                dfi_init_start <= 1'b0;
                dfi_phyupd_ack <= 1'b0;
            end else begin
                case (state)
                    ST_INIT: begin
                        dfi_init_start <= 1'b1;
                        if (dfi_init_complete) begin
                            dfi_init_start <= 1'b0;
                            refresh_timer  <= 16'd0;
                            mrs_step       <= 3'd0;
                            if (FAST_MODE) begin
                                init_done_r <= 1'b1;
                                state       <= ST_READY;
                            end else begin
                                state <= ST_MRS;
                            end
                        end
                    end

                    // JEDEC DDR4 Power-up Mode Register Sequence (MR3,6,5,4,2,1,0)
                    ST_MRS: begin
                        dfi_cs_n    <= 1'b0;
                        dfi_act_n   <= 1'b1;
                        dfi_ras_n   <= 1'b0;
                        dfi_cas_n   <= 1'b0;
                        dfi_we_n    <= 1'b0;
                        dfi_bg      <= mrs_bank_sel[2];
                        dfi_bank    <= mrs_bank_sel[1:0];
                        dfi_address <= mrs_addr_val;
                        timer       <= (T_MRD > 1) ? (T_MRD[15:0] - 16'd1) : 16'd0;
                        state       <= ST_MRS_WAIT;
                    end

                    ST_MRS_WAIT: begin
                        if (timer > 16'd0) begin
                            timer <= timer - 16'd1;
                        end else if (mrs_step == 3'd6) begin
                            state <= ST_ZQCL;
                        end else begin
                            mrs_step <= mrs_step + 3'd1;
                            state    <= ST_MRS;
                        end
                    end

                    // JEDEC ZQCL (A10=1) at end of initialization
                    ST_ZQCL: begin
                        dfi_cs_n    <= 1'b0;
                        dfi_act_n   <= 1'b1;
                        dfi_ras_n   <= 1'b1;
                        dfi_cas_n   <= 1'b1;
                        dfi_we_n    <= 1'b0;
                        dfi_address <= 17'h0_0400; // A10=1 -> ZQCL
                        timer       <= (T_ZQINIT > 1) ? (T_ZQINIT[15:0] - 16'd1) : 16'd0;
                        state       <= ST_ZQ_WAIT;
                    end

                    // Periodic JEDEC ZQCS (A10=0) after ZQCS_REFS auto-refreshes
                    ST_ZQCS: begin
                        dfi_cs_n    <= 1'b0;
                        dfi_act_n   <= 1'b1;
                        dfi_ras_n   <= 1'b1;
                        dfi_cas_n   <= 1'b1;
                        dfi_we_n    <= 1'b0;
                        dfi_address <= 17'h0_0000; // A10=0 -> ZQCS
                        timer       <= (T_ZQCS > 1) ? (T_ZQCS[15:0] - 16'd1) : 16'd0;
                        state       <= ST_ZQ_WAIT;
                    end

                    ST_ZQ_WAIT: begin
                        if (timer > 16'd0) begin
                            timer <= timer - 16'd1;
                        end else begin
                            init_done_r <= 1'b1;
                            state       <= ST_READY;
                        end
                    end

                    ST_READY: begin
                        if (controller_ready && dfi_phyupd_req) begin
                            dfi_phyupd_ack <= 1'b1;
                            state          <= ST_PHYUPD;
                        end else if (controller_ready && self_refresh_req) begin
                            if (any_bank_open) begin
                                pre_for_sr      <= 1'b1;
                                pre_for_refresh <= 1'b0;
                                state           <= ST_PRE;
                            end else begin
                                pre_for_sr  <= 1'b0;
                                // Issue JEDEC SRE (Self-Refresh Enter) command on entry
                                dfi_cs_n    <= 1'b0;
                                dfi_act_n   <= 1'b1;
                                dfi_ras_n   <= 1'b0;
                                dfi_cas_n   <= 1'b0;
                                dfi_we_n    <= 1'b1;
                                state       <= ST_SELF_REFRESH;
                            end
                        end else if (refresh_due) begin
                            refresh_timer <= 16'd0;
                            if (any_bank_open) begin
                                pre_for_refresh <= 1'b1;
                                pre_for_sr      <= 1'b0;
                                state           <= ST_PRE;
                            end else begin
                                pre_for_refresh <= 1'b0;
                                state           <= ST_REFRESH;
                            end
                        end else if (controller_ready) begin
                            if (!FAST_MODE && (eff_t_refi > 16'd0))
                                refresh_timer <= refresh_timer + 16'd1;

                            if (s_awvalid && s_awready) begin
                                write_active     <= 1'b1;
                                write_id         <= s_awid;
                                write_addr       <= s_awaddr;
                                write_left       <= s_awlen;
                                write_bad        <= !aw_valid_burst;
                                command_addr     <= s_awaddr;
                                pending_is_write <= 1'b1;
                                pre_for_refresh  <= 1'b0;
                                pre_for_sr       <= 1'b0;
                                if (!aw_valid_burst) begin
                                    state <= ST_WRITE_DATA;
                                end else if (aw_is_hit) begin
                                    state <= ST_WRITE_DATA;
                                end else if (bank_open[s_awaddr[10:8]]) begin
                                    state <= ST_PRE;
                                end else begin
                                    state <= ST_ACT;
                                end
                            end else if (s_arvalid && s_arready) begin
                                read_active      <= 1'b1;
                                read_id          <= s_arid;
                                read_addr        <= s_araddr;
                                read_left        <= s_arlen;
                                read_bad         <= !ar_valid_burst;
                                command_addr     <= s_araddr;
                                pending_is_write <= 1'b0;
                                pre_for_refresh  <= 1'b0;
                                pre_for_sr       <= 1'b0;
                                if (!ar_valid_burst) begin
                                    s_rid    <= s_arid;
                                    s_rdata  <= 32'd0;
                                    s_rresp  <= 2'b11;
                                    s_rlast  <= (s_arlen == 8'd0);
                                    s_rvalid <= 1'b1;
                                    state    <= ST_READ_RESP;
                                end else if (ar_is_hit) begin
                                    state <= ST_READ_ISSUE;
                                end else if (bank_open[s_araddr[10:8]]) begin
                                    state <= ST_PRE;
                                end else begin
                                    state <= ST_ACT;
                                end
                            end
                        end
                    end

                    ST_PRE: begin
                        if (pre_for_refresh || pre_for_sr) begin
                            // Precharge All (PREA, A10=1) once every open bank satisfies tRAS/tWR/tRTP
                            if (all_banks_pre_ready) begin
                                dfi_cs_n    <= 1'b0;
                                dfi_act_n   <= 1'b1;
                                dfi_ras_n   <= 1'b0;
                                dfi_cas_n   <= 1'b1;
                                dfi_we_n    <= 1'b0;
                                dfi_bg      <= 1'b0;
                                dfi_bank    <= 2'd0;
                                dfi_address <= 17'h0_0400; // A10=1 -> PREA
                                bank_open   <= 8'd0;
                                for (bi = 0; bi < 8; bi = bi + 1)
                                    bank_rp_timer[bi] <= (eff_t_rp > 16'd0) ? eff_t_rp : 16'd1;
                                timer       <= (eff_t_rp > 16'd1) ? (eff_t_rp - 16'd1) : 16'd0;
                                state       <= ST_PRE_WAIT;
                            end
                        end else if (cmd_bank_pre_ready) begin
                            // Single-bank Precharge (A10=0) on conflicting bank only
                            dfi_cs_n               <= 1'b0;
                            dfi_act_n              <= 1'b1;
                            dfi_ras_n              <= 1'b0;
                            dfi_cas_n              <= 1'b1;
                            dfi_we_n               <= 1'b0;
                            dfi_bg                 <= cmd_bank[2];
                            dfi_bank               <= cmd_bank[1:0];
                            dfi_address            <= 17'd0;
                            bank_open[cmd_bank]    <= 1'b0;
                            bank_rp_timer[cmd_bank]<= (eff_t_rp > 16'd0) ? eff_t_rp : 16'd1;
                            timer                  <= (eff_t_rp > 16'd1) ? (eff_t_rp - 16'd1) : 16'd0;
                            state                  <= ST_PRE_WAIT;
                        end
                    end

                    ST_PRE_WAIT: begin
                        if (timer > 16'd0) begin
                            timer <= timer - 16'd1;
                        end else if (pre_for_sr) begin
                            pre_for_sr <= 1'b0;
                            dfi_cs_n   <= 1'b0;
                            dfi_act_n  <= 1'b1;
                            dfi_ras_n  <= 1'b0;
                            dfi_cas_n  <= 1'b0;
                            dfi_we_n   <= 1'b1;
                            state      <= ST_SELF_REFRESH;
                        end else if (pre_for_refresh) begin
                            pre_for_refresh <= 1'b0;
                            state           <= ST_REFRESH;
                        end else begin
                            state <= ST_ACT;
                        end
                    end

                    ST_ACT: begin
                        if (act_ready) begin
                            dfi_cs_n                 <= 1'b0;
                            dfi_act_n                <= 1'b0;
                            dfi_ras_n                <= 1'b0;
                            dfi_cas_n                <= 1'b1;
                            dfi_we_n                 <= 1'b1;
                            dfi_bg                   <= cmd_bank[2];
                            dfi_bank                 <= cmd_bank[1:0];
                            dfi_address              <= {1'b0, cmd_row};
                            bank_open[cmd_bank]      <= 1'b1;
                            bank_row[cmd_bank]       <= cmd_row;
                            bank_ras_timer[cmd_bank] <= (eff_t_ras > 16'd0) ? eff_t_ras : 16'd1;
                            last_act_bg              <= cmd_bank[2];
                            rrd_s_timer              <= (T_RRD_S > 0) ? T_RRD_S[15:0] : 16'd1;
                            rrd_l_timer              <= (T_RRD_L > 0) ? T_RRD_L[15:0] : 16'd1;
                            faw_timer3               <= faw_timer2;
                            faw_timer2               <= faw_timer1;
                            faw_timer1               <= faw_timer0;
                            faw_timer0               <= (T_FAW > 0) ? T_FAW[7:0] : 8'd1;
                            timer                    <= (eff_t_rcd > 16'd1) ? (eff_t_rcd - 16'd1) : 16'd0;
                            state                    <= ST_ACT_WAIT;
                        end
                    end

                    ST_ACT_WAIT: begin
                        if (timer > 16'd0) begin
                            timer <= timer - 16'd1;
                        end else begin
                            state <= pending_is_write ? ST_WRITE_DATA : ST_READ_ISSUE;
                        end
                    end

                    ST_READ_ISSUE: begin
                        // Respect tWTR_L before issuing READ after a prior WRITE
                        if (wtr_timer == 16'd0) begin
                            dfi_cs_n      <= 1'b0;
                            dfi_act_n     <= 1'b1;
                            dfi_ras_n     <= 1'b1;
                            dfi_cas_n     <= 1'b0;
                            dfi_we_n      <= 1'b1;
                            dfi_bg        <= rd_bank[2];
                            dfi_bank      <= rd_bank[1:0];
                            dfi_address   <= {10'd0, rd_col};
                            dfi_rddata_en <= 1'b1;
                            rtp_timer     <= (T_RTP > 0) ? T_RTP[15:0] : 16'd1;
                            state         <= ST_READ_WAIT;
                        end
                    end

                    ST_READ_WAIT: begin
                        if (dfi_rddata_valid) begin
                            s_rid    <= read_id;
                            if (ecc_enable) begin
                                s_rdata      <= ecc_dec_data;
                                s_rresp      <= ecc_uncorr_w ? 2'b10 : 2'b00;
                                ecc_corr_r   <= ecc_corr_w;
                                ecc_uncorr_r <= ecc_uncorr_w;
                            end else begin
                                s_rdata      <= dfi_rddata;
                                s_rresp      <= 2'b00;
                                ecc_corr_r   <= 1'b0;
                                ecc_uncorr_r <= 1'b0;
                            end
                            s_rlast  <= (read_left == 8'd0);
                            s_rvalid <= 1'b1;
                            state    <= ST_READ_RESP;
                        end
                    end

                    ST_READ_RESP: begin
                        if (s_rvalid && s_rready) begin
                            if (read_left == 8'd0) begin
                                s_rvalid    <= 1'b0;
                                s_rlast     <= 1'b0;
                                read_active <= 1'b0;
                                state       <= ST_READY;
                            end else begin
                                read_left <= read_left - 8'd1;
                                read_addr <= read_addr + 32'd4;
                                if (read_bad) begin
                                    s_rdata  <= 32'd0;
                                    s_rresp  <= 2'b11;
                                    s_rlast  <= (read_left == 8'd1);
                                    s_rvalid <= 1'b1;
                                end else begin
                                    s_rvalid <= 1'b0;
                                    s_rlast  <= 1'b0;
                                    state    <= ST_READ_ISSUE;
                                end
                            end
                        end
                    end

                    ST_WRITE_DATA: begin
                        if (s_wvalid && s_wready) begin
                            if (!write_bad && (s_wlast == (write_left == 8'd0))) begin
                                dfi_cs_n               <= 1'b0;
                                dfi_act_n              <= 1'b1;
                                dfi_ras_n              <= 1'b1;
                                dfi_cas_n              <= 1'b0;
                                dfi_we_n               <= 1'b0;
                                dfi_odt                <= 1'b1;
                                dfi_bg                 <= wr_bank[2];
                                dfi_bank               <= wr_bank[1:0];
                                dfi_address            <= {10'd0, wr_col};
                                dfi_wrdata_en          <= 1'b1;
                                dfi_wrdata             <= s_wdata;
                                dfi_wrdata_ecc         <= ecc_enable ? ecc_enc_pbits : 7'd0;
                                dfi_wrdata_mask        <= ~s_wstrb;
                                bank_wr_timer[wr_bank] <= (eff_t_wr > 16'd0) ? eff_t_wr : 16'd1;
                                wtr_timer              <= (T_WTR_L > 0) ? T_WTR_L[15:0] : 16'd1;
                            end

                            if (s_wlast || (write_left == 8'd0)) begin
                                if (!write_bad && (s_wlast != (write_left == 8'd0)))
                                    error_code_r <= {12'd0, ERR_WLAST};
                                s_bid        <= write_id;
                                s_bresp      <= write_bad ? 2'b11 :
                                                ((s_wlast == (write_left == 8'd0)) ? 2'b00 : 2'b10);
                                s_bvalid     <= 1'b1;
                                write_active <= 1'b0;
                                state        <= ST_READY;
                            end else begin
                                write_left <= write_left - 8'd1;
                                write_addr <= write_addr + 32'd4;
                            end
                        end
                    end

                    ST_REFRESH: begin
                        dfi_cs_n    <= 1'b0;
                        dfi_act_n   <= 1'b1;
                        dfi_ras_n   <= 1'b0;
                        dfi_cas_n   <= 1'b0;
                        dfi_we_n    <= 1'b1;
                        dfi_address <= 17'd0;
                        timer       <= (eff_t_rfc > 16'd1) ? (eff_t_rfc - 16'd1) : 16'd0;
                        state       <= ST_REF_WAIT;
                    end

                    ST_REF_WAIT: begin
                        if (timer > 16'd0) begin
                            timer <= timer - 16'd1;
                        end else if (!FAST_MODE && (ZQCS_REFS > 0) &&
                                     (ref_since_zqcs >= (ZQCS_REFS[7:0] - 8'd1))) begin
                            ref_since_zqcs <= 8'd0;
                            state          <= ST_ZQCS;
                        end else begin
                            ref_since_zqcs <= ref_since_zqcs + 8'd1;
                            state          <= ST_READY;
                        end
                    end

                    ST_SELF_REFRESH: begin
                        if (!self_refresh_req) begin
                            timer         <= (T_XS_CYCLES > 16'd1) ? (T_XS_CYCLES - 16'd1) : 16'd0;
                            refresh_timer <= 16'd0;
                            state         <= ST_SR_EXIT;
                        end
                    end

                    ST_SR_EXIT: begin
                        if (timer > 16'd0)
                            timer <= timer - 16'd1;
                        else
                            state <= ST_READY;
                    end

                    ST_PHYUPD: begin
                        if (!dfi_phyupd_req) begin
                            dfi_phyupd_ack <= 1'b0;
                            state          <= ST_READY;
                        end
                    end

                    ST_FATAL: begin
                        state <= ST_FATAL;
                    end

                    default: begin
                        state        <= ST_FATAL;
                        error_code_r <= {12'd0, ERR_FATAL};
                    end
                endcase
            end
        end
    end

endmodule
