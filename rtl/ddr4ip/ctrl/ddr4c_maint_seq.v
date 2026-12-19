`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_maint_seq
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : JEDEC DDR4 Init FSM, Auto-Refresh (FGR/Postpone), ZQCS, Self-Refresh,
//           Power-Down, SW Direct Command, ECC Scrubber, DFI Update/LP Handshake
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_maint_seq #(
    parameter NUM_RANKS  = 1,
    parameter DQ_WIDTH   = 32,
    /* verilator lint_off UNUSEDPARAM */
    parameter AXI_ADDR_W = 32
    /* verilator lint_on UNUSEDPARAM */
) (
    input  wire                     clk,
    input  wire                     rst_n,

    // CSR Config Inputs
    input  wire                     cfg_init_start,
    input  wire                     cfg_fast_init,
    input  wire                     cfg_ecc_en,
    input  wire                     cfg_scrub_en,
    input  wire [1:0]               cfg_fgr_mode,
    input  wire                     cfg_sr_req,
    input  wire                     cfg_pd_req,
    input  wire                     cfg_zqcs_en,
    input  wire [15:0]              cfg_trfc,
    input  wire [15:0]              cfg_trefi,
    input  wire [13:0]              cfg_mr0,
    input  wire [13:0]              cfg_mr1,
    input  wire [13:0]              cfg_mr2,
    input  wire [13:0]              cfg_mr3,
    input  wire [13:0]              cfg_mr4,
    input  wire [13:0]              cfg_mr5,
    input  wire [13:0]              cfg_mr6,
    input  wire                     cfg_sw_cmd_go,
    input  wire [2:0]               cfg_sw_cmd_type,
    input  wire [2:0]               cfg_sw_mr_idx,
    input  wire                     cfg_sw_rank_sel,
    input  wire [13:0]              cfg_sw_addr_val,
    input  wire [15:0]              cfg_scrub_interval,
    input  wire [15:0]              cfg_scrub_max_blks,

    // Timing & Bank Status
    input  wire                     any_bank_open,
    input  wire                     q_empty,
    input  wire                     can_prea,
    input  wire                     can_ref,
    input  wire                     can_mrs,
    input  wire                     can_zq,
    input  wire                     can_sre,
    input  wire                     can_srx,
    input  wire                     can_pde,
    input  wire                     can_pdx,
    input  wire                     all_idle,

    // DFI Update / Init / LP Handshake
    output reg                      dfi_init_start,
    input  wire                     dfi_init_complete,
    output reg                      dfi_ctrlupd_req,
    input  wire                     dfi_ctrlupd_ack,
    input  wire                     dfi_phyupd_req,
    input  wire [1:0]               dfi_phyupd_type,
    output wire                     dfi_phyupd_ack,
    output wire                     dfi_lp_ctrl_req,
    output wire                     dfi_lp_data_req,
    output wire [3:0]               dfi_lp_wakeup,
    input  wire                     dfi_lp_ack,
    output reg  [NUM_RANKS-1:0]     dfi_dram_clk_disable,

    // Maintenance Command Output (preempts normal scheduler)
    output reg                      maint_cmd_valid,
    output reg  [3:0]               maint_cmd_type,
    output reg                      maint_cmd_rank,
    output reg                      maint_cmd_all_ranks,
    output reg  [2:0]               maint_cmd_mr_idx,
    output reg  [13:0]              maint_cmd_addr,
    output reg                      maint_cke,
    output reg                      maint_reset_n,
    output wire                     sched_enable,

    // ECC Scrubber Request & Return Interface
    output wire                     scrub_req_valid,
    input  wire                     scrub_req_ready,
    output wire                     scrub_req_is_write,
    output wire [15:0]              scrub_req_blk_idx,
    output wire [8*DQ_WIDTH-1:0]    scrub_req_wdata,
    input  wire                     scrub_rd_valid,
    input  wire                     scrub_rd_sbe,
    input  wire                     scrub_rd_dbe,
    input  wire [8*DQ_WIDTH-1:0]    scrub_rd_data,

    // Status & Acknowledge Outputs
    output reg                      st_init_done,
    output wire                     st_sr_active,
    output wire                     st_pd_active,
    output wire                     st_ref_busy,
    output wire                     st_zq_busy,
    output wire                     st_scrub_busy,
    output reg                      sw_cmd_ack
);

    localparam [3:0] CMD_NOP  = 4'd0;
    localparam [3:0] CMD_PREA = 4'd3;
    localparam [3:0] CMD_REF  = 4'd8;
    localparam [3:0] CMD_MRS  = 4'd9;
    localparam [3:0] CMD_ZQCL = 4'd10;
    localparam [3:0] CMD_ZQCS = 4'd11;
    localparam [3:0] CMD_SRE  = 4'd12;
    localparam [3:0] CMD_SRX  = 4'd13;
    localparam [3:0] CMD_PDE  = 4'd14;
    localparam [3:0] CMD_PDX  = 4'd15;

    // Main FSM States
    localparam [4:0] ST_INIT_IDLE    = 5'd0;
    localparam [4:0] ST_INIT_PHY     = 5'd1;
    localparam [4:0] ST_INIT_RST_LO  = 5'd2;
    localparam [4:0] ST_INIT_RST_HI  = 5'd3;
    localparam [4:0] ST_INIT_CKE_HI  = 5'd4;
    localparam [4:0] ST_INIT_MRS     = 5'd5;
    localparam [4:0] ST_INIT_ZQCL    = 5'd6;
    localparam [4:0] ST_INIT_ZQ_WAIT = 5'd7;
    localparam [4:0] ST_NORM         = 5'd8;
    localparam [4:0] ST_REF_PRE      = 5'd9;
    localparam [4:0] ST_REF_ISSUE    = 5'd10;
    localparam [4:0] ST_REF_WAIT     = 5'd11;
    localparam [4:0] ST_ZQCS_PRE     = 5'd12;
    localparam [4:0] ST_ZQCS_ISSUE   = 5'd13;
    localparam [4:0] ST_ZQCS_WAIT    = 5'd14;
    localparam [4:0] ST_SR_PRE       = 5'd15;
    localparam [4:0] ST_SR_ENTER     = 5'd16;
    localparam [4:0] ST_SR_ACTIVE    = 5'd17;
    localparam [4:0] ST_SR_EXIT      = 5'd18;
    localparam [4:0] ST_PD_ENTER     = 5'd19;
    localparam [4:0] ST_PD_ACTIVE    = 5'd20;
    localparam [4:0] ST_PD_EXIT      = 5'd21;
    localparam [4:0] ST_SW_CMD       = 5'd22;
    localparam [4:0] ST_PHYUPD       = 5'd23;
    localparam [4:0] ST_CTRLUPD      = 5'd24;

    /* verilator lint_off UNUSEDSIGNAL */

    reg [4:0]  state;
    reg [17:0] init_timer;
    reg [2:0]  mrs_step;
    reg        phyupd_ack_r;
    reg [1:0]  sr_clk_cnt;

    assign dfi_phyupd_ack = phyupd_ack_r & dfi_phyupd_req;

    // Refresh & ZQCS counters
    reg [15:0] trefi_cnt;
    reg [3:0]  ref_credit;
    reg [7:0]  zqcs_ref_cnt;
    reg [4:0]  ctrlupd_cnt;

    wire [15:0] eff_trefi = (cfg_fgr_mode == 2'd2) ? {2'b00, cfg_trefi[15:2]} :
                            (cfg_fgr_mode == 2'd1) ? {1'b0,  cfg_trefi[15:1]} :
                                                     cfg_trefi;

    wire [17:0] txpr_dfi = ({2'd0, cfg_trfc} + 18'd19) >> 2;

    // Mode register lookup for JEDEC init order: MR3->MR6->MR5->MR4->MR2->MR1->MR0
    reg [2:0]  cur_mrs_idx;
    reg [13:0] cur_mrs_val;
    always @(*) begin
        case (mrs_step)
            3'd0: begin cur_mrs_idx = 3'd3; cur_mrs_val = cfg_mr3; end
            3'd1: begin cur_mrs_idx = 3'd6; cur_mrs_val = cfg_mr6; end
            3'd2: begin cur_mrs_idx = 3'd5; cur_mrs_val = cfg_mr5; end
            3'd3: begin cur_mrs_idx = 3'd4; cur_mrs_val = cfg_mr4; end
            3'd4: begin cur_mrs_idx = 3'd2; cur_mrs_val = cfg_mr2; end
            3'd5: begin cur_mrs_idx = 3'd1; cur_mrs_val = cfg_mr1; end
            default: begin cur_mrs_idx = 3'd0; cur_mrs_val = cfg_mr0; end
        endcase
    end

    wire ref_urgent     = (ref_credit >= 4'd6);
    wire ref_want       = (ref_credit != 4'd0) && (ref_urgent || q_empty);
    wire zqcs_want      = cfg_zqcs_en && (zqcs_ref_cnt >= 8'd128);
    wire phyupd_hi_prio = dfi_phyupd_req && (dfi_phyupd_type != 2'b00);
    wire trefi_active   = st_init_done && (state != ST_SR_ACTIVE) &&
                          (state != ST_SR_ENTER) && (state != ST_SR_EXIT) &&
                          (eff_trefi != 16'd0);
    wire trefi_tick     = trefi_active && (trefi_cnt == 16'd0);
    wire ref_issue_fire = (state == ST_REF_ISSUE) && can_ref;

    //--------------------------------------------------------------------------
    // Main Initialization & Maintenance FSM
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n) begin
            state                <= ST_INIT_IDLE;
            init_timer           <= 18'd0;
            mrs_step             <= 3'd0;
            trefi_cnt            <= 16'd0;
            ref_credit           <= 4'd0;
            zqcs_ref_cnt         <= 8'd0;
            ctrlupd_cnt          <= 5'd0;
            dfi_init_start       <= 1'b0;
            dfi_ctrlupd_req      <= 1'b0;
            phyupd_ack_r         <= 1'b0;
            sr_clk_cnt           <= 2'd0;
            dfi_dram_clk_disable <= {NUM_RANKS{1'b0}};
            maint_cke            <= 1'b0;
            maint_reset_n        <= 1'b0;
            st_init_done         <= 1'b0;
            sw_cmd_ack           <= 1'b0;
        end else begin
            sw_cmd_ack <= 1'b0;

            // Single-assignment tREFI interval counter & refresh credit tracker
            if ((state == ST_INIT_ZQ_WAIT) && can_zq) begin
                trefi_cnt <= eff_trefi;
            end else if (trefi_active) begin
                if (trefi_cnt == 16'd0) begin
                    trefi_cnt <= eff_trefi;
                end else begin
                    trefi_cnt <= trefi_cnt - 16'd1;
                end
            end

            if (trefi_tick && !ref_issue_fire) begin
                if (ref_credit < 4'd8) begin
                    ref_credit <= ref_credit + 4'd1;
                end
            end else if (ref_issue_fire && !trefi_tick) begin
                ref_credit <= ref_credit - 4'd1;
            end

            case (state)
                //--- Power-Up Init ---
                default: begin // ST_INIT_IDLE
                    maint_reset_n  <= 1'b0;
                    maint_cke      <= 1'b0;
                    dfi_init_start <= 1'b0;
                    if (cfg_init_start) begin
                        dfi_init_start <= 1'b1;
                        state          <= ST_INIT_PHY;
                    end
                end

                ST_INIT_PHY: begin
                    if (dfi_init_complete) begin
                        dfi_init_start <= 1'b0;
                        init_timer     <= cfg_fast_init ? 18'd8 : 18'd60000;
                        state          <= ST_INIT_RST_LO;
                    end
                end

                ST_INIT_RST_LO: begin
                    maint_reset_n <= 1'b0;
                    maint_cke     <= 1'b0;
                    if (init_timer == 18'd0) begin
                        maint_reset_n <= 1'b1;
                        init_timer    <= cfg_fast_init ? 18'd12 : 18'd150000;
                        state         <= ST_INIT_RST_HI;
                    end else begin
                        init_timer <= init_timer - 18'd1;
                    end
                end

                ST_INIT_RST_HI: begin
                    maint_reset_n <= 1'b1;
                    maint_cke     <= 1'b0;
                    if (init_timer == 18'd0) begin
                        maint_cke  <= 1'b1;
                        init_timer <= txpr_dfi;
                        state      <= ST_INIT_CKE_HI;
                    end else begin
                        init_timer <= init_timer - 18'd1;
                    end
                end

                ST_INIT_CKE_HI: begin
                    maint_reset_n <= 1'b1;
                    maint_cke     <= 1'b1;
                    if (init_timer == 18'd0) begin
                        mrs_step <= 3'd0;
                        state    <= ST_INIT_MRS;
                    end else begin
                        init_timer <= init_timer - 18'd1;
                    end
                end

                ST_INIT_MRS: begin
                    if (can_mrs) begin
                        if (mrs_step == 3'd6) begin
                            state <= ST_INIT_ZQCL;
                        end else begin
                            mrs_step <= mrs_step + 3'd1;
                        end
                    end
                end

                ST_INIT_ZQCL: begin
                    if (can_zq) begin
                        state <= ST_INIT_ZQ_WAIT;
                    end
                end

                ST_INIT_ZQ_WAIT: begin
                    if (can_zq) begin
                        st_init_done <= 1'b1;
                        state        <= ST_NORM;
                    end
                end

                //--- Normal Operation ---
                ST_NORM: begin
                    maint_reset_n <= 1'b1;
                    maint_cke     <= 1'b1;
                    if (phyupd_hi_prio) begin
                        state <= ST_PHYUPD;
                    end else if (ref_want) begin
                        state <= any_bank_open ? ST_REF_PRE : ST_REF_ISSUE;
                    end else if (dfi_phyupd_req) begin
                        state <= ST_PHYUPD;
                    end else if (cfg_sr_req && q_empty) begin
                        state <= any_bank_open ? ST_SR_PRE : ST_SR_ENTER;
                    end else if (cfg_pd_req && q_empty) begin
                        state <= ST_PD_ENTER;
                    end else if (zqcs_want && q_empty) begin
                        state <= any_bank_open ? ST_ZQCS_PRE : ST_ZQCS_ISSUE;
                    end else if (cfg_sw_cmd_go && q_empty) begin
                        state <= ST_SW_CMD;
                    end
                end

                //--- Auto-Refresh ---
                ST_REF_PRE: begin
                    if (can_prea) begin
                        state <= ST_REF_ISSUE;
                    end
                end

                ST_REF_ISSUE: begin
                    if (can_ref) begin
                        if (zqcs_ref_cnt != 8'hFF) begin
                            zqcs_ref_cnt <= zqcs_ref_cnt + 8'd1;
                        end
                        state <= ST_REF_WAIT;
                    end
                end

                ST_REF_WAIT: begin
                    if (can_ref) begin
                        ctrlupd_cnt <= 5'd16;
                        state       <= ST_CTRLUPD;
                    end
                end

                //--- DFI Controller Update Handshake ---
                ST_CTRLUPD: begin
                    dfi_ctrlupd_req <= 1'b1;
                    if (dfi_ctrlupd_ack || (ctrlupd_cnt == 5'd0)) begin
                        dfi_ctrlupd_req <= 1'b0;
                        state           <= ST_NORM;
                    end else begin
                        ctrlupd_cnt <= ctrlupd_cnt - 5'd1;
                    end
                end

                //--- Periodic ZQCS ---
                ST_ZQCS_PRE: begin
                    if (can_prea) begin
                        state <= ST_ZQCS_ISSUE;
                    end
                end

                ST_ZQCS_ISSUE: begin
                    if (can_zq) begin
                        zqcs_ref_cnt <= 8'd0;
                        state        <= ST_ZQCS_WAIT;
                    end
                end

                ST_ZQCS_WAIT: begin
                    if (can_zq) begin
                        state <= ST_NORM;
                    end
                end

                //--- Self-Refresh ---
                ST_SR_PRE: begin
                    if (can_prea) begin
                        state <= ST_SR_ENTER;
                    end
                end

                ST_SR_ENTER: begin
                    if (can_sre) begin
                        maint_cke  <= 1'b0;
                        sr_clk_cnt <= 2'd3;
                        state      <= ST_SR_ACTIVE;
                    end
                end

                ST_SR_ACTIVE: begin
                    if (!cfg_sr_req && can_srx) begin
                        if (dfi_dram_clk_disable != {NUM_RANKS{1'b0}}) begin
                            dfi_dram_clk_disable <= {NUM_RANKS{1'b0}};
                        end else begin
                            maint_cke <= 1'b1;
                            state     <= ST_SR_EXIT;
                        end
                    end else if (sr_clk_cnt != 2'd0) begin
                        sr_clk_cnt <= sr_clk_cnt - 2'd1;
                    end else if (dfi_lp_ack) begin
                        dfi_dram_clk_disable <= {NUM_RANKS{1'b1}};
                    end
                end

                ST_SR_EXIT: begin
                    if (all_idle) begin
                        state <= ST_NORM;
                    end
                end

                //--- Power-Down ---
                ST_PD_ENTER: begin
                    if (can_pde) begin
                        maint_cke <= 1'b0;
                        state     <= ST_PD_ACTIVE;
                    end
                end

                ST_PD_ACTIVE: begin
                    if (!cfg_pd_req && can_pdx) begin
                        maint_cke <= 1'b1;
                        state     <= ST_PD_EXIT;
                    end
                end

                ST_PD_EXIT: begin
                    if (all_idle) begin
                        state <= ST_NORM;
                    end
                end

                //--- Software Direct Command ---
                ST_SW_CMD: begin
                    case (cfg_sw_cmd_type)
                        3'd0: if (can_mrs)  begin sw_cmd_ack <= 1'b1; state <= ST_NORM; end
                        3'd1: if (can_zq)   begin sw_cmd_ack <= 1'b1; state <= ST_NORM; end
                        3'd2: if (can_zq)   begin sw_cmd_ack <= 1'b1; state <= ST_NORM; end
                        3'd3: if (can_ref)  begin sw_cmd_ack <= 1'b1; state <= ST_NORM; end
                        3'd4: if (can_prea) begin sw_cmd_ack <= 1'b1; state <= ST_NORM; end
                        default:            begin sw_cmd_ack <= 1'b1; state <= ST_NORM; end
                    endcase
                end

                //--- DFI PHY Update Handshake ---
                ST_PHYUPD: begin
                    if (!dfi_phyupd_req) begin
                        phyupd_ack_r <= 1'b0;
                        state        <= ST_NORM;
                    end else if (any_bank_open && (dfi_phyupd_type == 2'b01)) begin
                        phyupd_ack_r <= 1'b0;
                    end else if (all_idle) begin
                        phyupd_ack_r <= 1'b1;
                    end
                end
            endcase
        end
    end

    //--------------------------------------------------------------------------
    // Combinational Maintenance Command Output
    //--------------------------------------------------------------------------
    always @(*) begin
        maint_cmd_valid     = 1'b0;
        maint_cmd_type      = CMD_NOP;
        maint_cmd_rank      = 1'b0;
        maint_cmd_all_ranks = 1'b1;
        maint_cmd_mr_idx    = 3'd0;
        maint_cmd_addr      = 14'd0;

        case (state)
            ST_INIT_MRS: begin
                if (can_mrs) begin
                    maint_cmd_valid  = 1'b1;
                    maint_cmd_type   = CMD_MRS;
                    maint_cmd_mr_idx = cur_mrs_idx;
                    maint_cmd_addr   = cur_mrs_val[13:0];
                end
            end
            ST_INIT_ZQCL: begin
                if (can_zq) begin
                    maint_cmd_valid = 1'b1;
                    maint_cmd_type  = CMD_ZQCL;
                end
            end
            ST_REF_PRE, ST_ZQCS_PRE, ST_SR_PRE: begin
                if (can_prea) begin
                    maint_cmd_valid = 1'b1;
                    maint_cmd_type  = CMD_PREA;
                end
            end
            ST_PHYUPD: begin
                if (dfi_phyupd_req && any_bank_open &&
                    (dfi_phyupd_type == 2'b01) && can_prea) begin
                    maint_cmd_valid = 1'b1;
                    maint_cmd_type  = CMD_PREA;
                end
            end
            ST_REF_ISSUE: begin
                if (can_ref) begin
                    maint_cmd_valid = 1'b1;
                    maint_cmd_type  = CMD_REF;
                end
            end
            ST_ZQCS_ISSUE: begin
                if (can_zq) begin
                    maint_cmd_valid = 1'b1;
                    maint_cmd_type  = CMD_ZQCS;
                end
            end
            ST_SR_ENTER: begin
                if (can_sre) begin
                    maint_cmd_valid = 1'b1;
                    maint_cmd_type  = CMD_SRE;
                end
            end
            ST_SR_ACTIVE: begin
                if (!cfg_sr_req && can_srx && (dfi_dram_clk_disable == {NUM_RANKS{1'b0}})) begin
                    maint_cmd_valid = 1'b1;
                    maint_cmd_type  = CMD_SRX;
                end
            end
            ST_PD_ENTER: begin
                if (can_pde) begin
                    maint_cmd_valid = 1'b1;
                    maint_cmd_type  = CMD_PDE;
                end
            end
            ST_PD_ACTIVE: begin
                if (!cfg_pd_req && can_pdx) begin
                    maint_cmd_valid = 1'b1;
                    maint_cmd_type  = CMD_PDX;
                end
            end
            ST_SW_CMD: begin
                maint_cmd_all_ranks = (NUM_RANKS == 1) ? 1'b1 : 1'b0;
                maint_cmd_rank      = cfg_sw_rank_sel;
                maint_cmd_mr_idx    = cfg_sw_mr_idx;
                maint_cmd_addr      = cfg_sw_addr_val;
                case (cfg_sw_cmd_type)
                    3'd0: if (can_mrs)  begin maint_cmd_valid = 1'b1; maint_cmd_type = CMD_MRS;  end
                    3'd1: if (can_zq)   begin maint_cmd_valid = 1'b1; maint_cmd_type = CMD_ZQCL; end
                    3'd2: if (can_zq)   begin maint_cmd_valid = 1'b1; maint_cmd_type = CMD_ZQCS; end
                    3'd3: if (can_ref)  begin maint_cmd_valid = 1'b1; maint_cmd_type = CMD_REF;  end
                    3'd4: if (can_prea) begin maint_cmd_valid = 1'b1; maint_cmd_type = CMD_PREA; end
                    default: begin end
                endcase
            end
            default: begin
                // No maintenance command
            end
        endcase
    end

    assign sched_enable    = (state == ST_NORM) && !dfi_phyupd_req && !ref_urgent;
    assign st_sr_active    = (state == ST_SR_ACTIVE);
    assign st_pd_active    = (state == ST_PD_ACTIVE);
    assign st_ref_busy     = (state == ST_REF_PRE) || (state == ST_REF_ISSUE) || (state == ST_REF_WAIT);
    assign st_zq_busy      = (state == ST_ZQCS_PRE) || (state == ST_ZQCS_ISSUE) || (state == ST_ZQCS_WAIT) ||
                             (state == ST_INIT_ZQCL) || (state == ST_INIT_ZQ_WAIT);
    assign dfi_lp_ctrl_req = st_sr_active;
    assign dfi_lp_data_req = (st_sr_active && (sr_clk_cnt == 2'd0)) || st_pd_active;
    assign dfi_lp_wakeup   = st_sr_active ? ((sr_clk_cnt == 2'd3) ? 4'd0 : (dfi_dram_clk_disable[0] ? 4'd9 : 4'd6)) :
                             (st_pd_active ? 4'd5 : 4'd0);

    //--------------------------------------------------------------------------
    // Background ECC Scrubber FSM
    //--------------------------------------------------------------------------
    localparam [1:0] SCRUB_IDLE    = 2'd0;
    localparam [1:0] SCRUB_RD_REQ  = 2'd1;
    localparam [1:0] SCRUB_RD_WAIT = 2'd2;
    localparam [1:0] SCRUB_WR_REQ  = 2'd3;

    reg [1:0]            scrub_state;
    reg [15:0]           scrub_timer;
    reg [15:0]           scrub_blk_idx;
    reg [8*DQ_WIDTH-1:0] scrub_wb_data;

    always @(posedge clk) begin
        if (!rst_n) begin
            scrub_state   <= SCRUB_IDLE;
            scrub_timer   <= 16'd0;
            scrub_blk_idx <= 16'd0;
            scrub_wb_data <= {(8*DQ_WIDTH){1'b0}};
        end else begin
            case (scrub_state)
                default: begin // SCRUB_IDLE
                    if (st_init_done && cfg_scrub_en && cfg_ecc_en && (cfg_scrub_max_blks != 16'd0)) begin
                        if (scrub_timer == 16'd0) begin
                            scrub_timer <= cfg_scrub_interval;
                            scrub_state <= SCRUB_RD_REQ;
                        end else begin
                            scrub_timer <= scrub_timer - 16'd1;
                        end
                    end else begin
                        scrub_timer <= cfg_scrub_interval;
                    end
                end

                SCRUB_RD_REQ: begin
                    if (scrub_req_ready) begin
                        scrub_state <= SCRUB_RD_WAIT;
                    end
                end

                SCRUB_RD_WAIT: begin
                    if (scrub_rd_valid) begin
                        if (scrub_rd_sbe && !scrub_rd_dbe) begin
                            scrub_wb_data <= scrub_rd_data;
                            scrub_state   <= SCRUB_WR_REQ;
                        end else begin
                            scrub_blk_idx <= (scrub_blk_idx + 16'd1 >= cfg_scrub_max_blks) ? 16'd0 : (scrub_blk_idx + 16'd1);
                            scrub_state   <= SCRUB_IDLE;
                        end
                    end
                end

                SCRUB_WR_REQ: begin
                    if (scrub_req_ready) begin
                        scrub_blk_idx <= (scrub_blk_idx + 16'd1 >= cfg_scrub_max_blks) ? 16'd0 : (scrub_blk_idx + 16'd1);
                        scrub_state   <= SCRUB_IDLE;
                    end
                end
            endcase
        end
    end

    assign scrub_req_valid    = (scrub_state == SCRUB_RD_REQ) || (scrub_state == SCRUB_WR_REQ);
    assign scrub_req_is_write = (scrub_state == SCRUB_WR_REQ);
    assign scrub_req_blk_idx  = scrub_blk_idx;
    assign scrub_req_wdata    = scrub_wb_data;
    assign st_scrub_busy      = (scrub_state != SCRUB_IDLE);

endmodule
