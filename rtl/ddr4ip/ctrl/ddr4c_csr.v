`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_csr
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : APB3 Slave Control & Status Registers (0x000 - 0x06C)
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_csr #(
    parameter ECC_ENABLE = 1,
    parameter ROW_WIDTH  = 16
) (
    input  wire        clk,
    input  wire        rst_n,

    // APB3 Slave Interface
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [11:0] paddr,
    input  wire [31:0] pwdata,
    output reg  [31:0] prdata,
    output wire        pready,
    output wire        pslverr,

    // Status Inputs from Controller
    input  wire        st_init_done,
    input  wire        st_dfi_init_complete,
    input  wire        st_sr_active,
    input  wire        st_pd_active,
    input  wire        st_ref_busy,
    input  wire        st_zq_busy,
    input  wire        st_scrub_busy,
    input  wire        st_fatal_err,
    input  wire [7:0]  st_active_banks_cnt,
    input  wire        st_alert_n,

    // Event Pulses from Controller
    input  wire        sw_cmd_ack,
    input  wire        ecc_inj_fired,
    input  wire        ecc_sbe_pulse,
    input  wire        ecc_dbe_pulse,
    input  wire [7:0]  ecc_err_syndrome,
    input  wire [31:0] ecc_err_addr,
    input  wire        perf_rd_inc,
    input  wire        perf_wr_inc,
    input  wire        perf_hit_inc,
    input  wire        perf_miss_inc,

    // Configuration Outputs
    output wire        cfg_init_start,
    output wire        cfg_ecc_en,
    output wire        cfg_scrub_en,
    output wire        cfg_bc4_en,
    output wire        cfg_auto_precharge,
    output wire [1:0]  cfg_fgr_mode,
    output wire        cfg_fast_init,
    output wire [1:0]  cfg_page_policy,
    output wire        cfg_sr_req,
    output wire        cfg_pd_req,
    output wire        cfg_zqcs_en,

    // Timing Configuration Outputs
    output wire [7:0]  cfg_trcd,
    output wire [7:0]  cfg_trp,
    output wire [7:0]  cfg_tras,
    output wire [7:0]  cfg_trc,
    output wire [7:0]  cfg_trrd_s,
    output wire [7:0]  cfg_trrd_l,
    output wire [7:0]  cfg_tfaw,
    output wire [7:0]  cfg_tccd_s,
    output wire [7:0]  cfg_tccd_l,
    output wire [7:0]  cfg_twtr_s,
    output wire [7:0]  cfg_twtr_l,
    output wire [7:0]  cfg_trtw,
    output wire [7:0]  cfg_trtp,
    output wire [7:0]  cfg_twr,
    output wire [7:0]  cfg_cl,
    output wire [7:0]  cfg_cwl,
    output wire [15:0] cfg_trfc,
    output wire [15:0] cfg_trefi,
    output wire [7:0]  cfg_tmrd,
    output wire [7:0]  cfg_tmod,
    output wire [7:0]  cfg_txp,
    output wire [7:0]  cfg_tcke,
    output wire [15:0] cfg_tzqinit,
    output wire [7:0]  cfg_tzqcs,
    output wire [7:0]  cfg_txs,

    // DFI Timing Configuration Outputs
    output wire [5:0]  cfg_tphy_wrlat_dfi,
    output wire [5:0]  cfg_trddata_en_dfi,
    output wire [3:0]  cfg_tphy_wrdata,
    output wire [3:0]  cfg_odt_wr_dur,
    output wire [3:0]  cfg_odt_rd_dur,

    // Mode Register Outputs
    output wire [13:0] cfg_mr0,
    output wire [13:0] cfg_mr1,
    output wire [13:0] cfg_mr2,
    output wire [13:0] cfg_mr3,
    output wire [13:0] cfg_mr4,
    output wire [13:0] cfg_mr5,
    output wire [13:0] cfg_mr6,

    // Address Map & QoS Outputs
    output wire [1:0]  cfg_map_mode,
    output wire [7:0]  cfg_p0_weight,
    output wire [7:0]  cfg_p1_weight,
    output wire [7:0]  cfg_age_limit,
    output wire [7:0]  cfg_rw_batch_limit,

    // Software Direct Command Outputs
    output wire        cfg_sw_cmd_go,
    output wire [2:0]  cfg_sw_cmd_type,
    output wire [2:0]  cfg_sw_mr_idx,
    output wire        cfg_sw_rank_sel,
    output wire [13:0] cfg_sw_addr_val,

    // ECC Injection & Scrubber Outputs
    output wire        cfg_ecc_inj_en,
    output wire [1:0]  cfg_ecc_inj_type,
    output wire [7:0]  cfg_ecc_bit0_pos,
    output wire [7:0]  cfg_ecc_bit1_pos,
    output wire [15:0] cfg_scrub_interval,
    output wire [15:0] cfg_scrub_max_blks,

    // Interrupt Outputs
    output wire        irq,
    output wire        irq_ecc_corr,
    output wire        irq_ecc_uncorr
);

    //--------------------------------------------------------------------------
    // Register Offsets (spec §4.1)
    //--------------------------------------------------------------------------
    localparam [11:0] ADDR_CTRL_ID        = 12'h000;
    localparam [11:0] ADDR_CTRL_CFG       = 12'h004;
    localparam [11:0] ADDR_CTRL_STATUS    = 12'h008;
    localparam [11:0] ADDR_CTRL_TIMING0   = 12'h00C;
    localparam [11:0] ADDR_CTRL_TIMING1   = 12'h010;
    localparam [11:0] ADDR_CTRL_TIMING2   = 12'h014;
    localparam [11:0] ADDR_CTRL_TIMING3   = 12'h018;
    localparam [11:0] ADDR_CTRL_TIMING4   = 12'h01C;
    localparam [11:0] ADDR_CTRL_TIMING5   = 12'h020;
    localparam [11:0] ADDR_CTRL_TIMING6   = 12'h024;
    localparam [11:0] ADDR_CTRL_DFI_TIM   = 12'h028;
    localparam [11:0] ADDR_CTRL_MR01      = 12'h02C;
    localparam [11:0] ADDR_CTRL_MR23      = 12'h030;
    localparam [11:0] ADDR_CTRL_MR45      = 12'h034;
    localparam [11:0] ADDR_CTRL_MR6       = 12'h038;
    localparam [11:0] ADDR_CTRL_ADDR_MAP  = 12'h03C;
    localparam [11:0] ADDR_CTRL_QOS_CFG   = 12'h040;
    localparam [11:0] ADDR_CTRL_SW_CMD    = 12'h044;
    localparam [11:0] ADDR_CTRL_ECC_INJ   = 12'h048;
    localparam [11:0] ADDR_CTRL_ECC_STAT  = 12'h04C;
    localparam [11:0] ADDR_CTRL_ECC_ADDR  = 12'h050;
    localparam [11:0] ADDR_CTRL_SCRUB_CFG = 12'h054;
    localparam [11:0] ADDR_CTRL_IRQ_EN    = 12'h058;
    localparam [11:0] ADDR_CTRL_IRQ_STAT  = 12'h05C;
    localparam [11:0] ADDR_CTRL_PERF_RD   = 12'h060;
    localparam [11:0] ADDR_CTRL_PERF_WR   = 12'h064;
    localparam [11:0] ADDR_CTRL_PERF_HIT  = 12'h068;
    localparam [11:0] ADDR_CTRL_PERF_MISS = 12'h06C;

    localparam [31:0] CTRL_ID_VAL         = 32'h4434_0100;
    localparam        ECC_DEF_BIT         = (ECC_ENABLE != 0) ? 1'b1 : 1'b0;
    localparam [3:0]  ROW_SEL_DEF         = ROW_WIDTH[3:0];

    //--------------------------------------------------------------------------
    // APB3 Handshake & Strict Offset/Alignment Decode
    //--------------------------------------------------------------------------
    wire valid_ctrl_offset = (paddr[1:0] == 2'b00) && (paddr < 12'h070);

    assign pready  = 1'b1;
    assign pslverr = psel && penable && !valid_ctrl_offset;

    wire apb_wr = psel & penable & pwrite & valid_ctrl_offset;

    //--------------------------------------------------------------------------
    // Register Storage
    //--------------------------------------------------------------------------
    reg [12:0] r_ctrl_cfg;
    reg [31:0] r_timing0;
    reg [31:0] r_timing1;
    reg [31:0] r_timing2;
    reg [31:0] r_timing3;
    reg [31:0] r_timing4;
    reg [31:0] r_timing5;
    reg [31:0] r_timing6;
    reg [27:0] r_dfi_tim;
    reg [31:0] r_mr01;
    reg [31:0] r_mr23;
    reg [31:0] r_mr45;
    reg [15:0] r_mr6;
    reg [7:0]  r_addr_map;
    reg [31:0] r_qos_cfg;
    reg [24:0] r_sw_cmd;
    reg [19:0] r_ecc_inj;

    reg        r_sbe_sticky;
    reg        r_dbe_sticky;
    reg [7:0]  r_last_syndrome;
    reg [7:0]  r_sbe_cnt;
    reg [7:0]  r_dbe_cnt;
    reg [31:0] r_ecc_addr;

    reg [31:0] r_scrub_cfg;
    reg [4:0]  r_irq_en;
    reg [4:0]  r_irq_stat;
    reg        r_init_done_d;

    reg [31:0] r_perf_rd;
    reg [31:0] r_perf_wr;
    reg [31:0] r_perf_hit;
    reg [31:0] r_perf_miss;

    //--------------------------------------------------------------------------
    // Sequential Write & Status Update Logic
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n) begin
            // Default: ecc_en=ECC_ENABLE, zqcs_en=1, others 0
            r_ctrl_cfg      <= {1'b1, 1'b0, 1'b0, 2'd0, 1'b0, 2'd0, 1'b0, 1'b0, 1'b0, ECC_DEF_BIT, 1'b0};
            // DDR4-2400 defaults
            r_timing0       <= {8'd55,  8'd39,  8'd16, 8'd16};  // tRC=55, tRAS=39, tRP=16, tRCD=16
            r_timing1       <= {8'd4,   8'd26,  8'd6,  8'd4};   // tCCD_S=4, tFAW=26, tRRD_L=6, tRRD_S=4
            r_timing2       <= {8'd10,  8'd9,   8'd4,  8'd6};   // tRTW=10, tWTR_L=9, tWTR_S=4, tCCD_L=6
            r_timing3       <= {8'd12,  8'd16,  8'd18, 8'd9};   // CWL=12, CL=16, tWR=18, tRTP=9
            r_timing4       <= {16'd2340, 16'd420};             // tREFI=2340 DFI, tRFC=420 CK
            r_timing5       <= {8'd6,   8'd8,   8'd24, 8'd8};   // tCKE=6, tXP=8, tMOD=24, tMRD=8
            r_timing6       <= {8'd108, 8'd128, 16'd1024};      // tXS=108 DFI (432 CK), tZQCS=128 CK, tZQinit=1024 CK
            r_dfi_tim       <= {4'd6, 4'd6, 4'd0, 8'd12, 8'd12}; // odt_rd=6, odt_wr=6, tphy_wrdata=0, trddata_en=12, tphy_wrlat=12
            r_mr01          <= {16'h0101, 16'h0935};            // MR1=DLL_EN+RZQ/4, MR0=CL16/WR18/DLL_RST/BL8-OTF
            r_mr23          <= {16'h0000, 16'h0218};            // MR3=0, MR2=CWL12+RTT_WR
            r_mr45          <= {16'h0400, 16'h0000};            // MR5=DM_ON, MR4=0
            r_mr6           <= 16'h0418;                        // MR6=tCCD_L6+Vref70%
            r_addr_map      <= {ROW_SEL_DEF, 2'd0, 2'd0};
            r_qos_cfg       <= {8'd8, 8'd32, 8'd4, 8'd4};       // rw_batch=8, age_limit=32, p1_w=4, p0_w=4
            r_sw_cmd        <= 25'd0;
            r_ecc_inj       <= 20'd0;

            r_sbe_sticky    <= 1'b0;
            r_dbe_sticky    <= 1'b0;
            r_last_syndrome <= 8'd0;
            r_sbe_cnt       <= 8'd0;
            r_dbe_cnt       <= 8'd0;
            r_ecc_addr      <= 32'd0;

            r_scrub_cfg     <= {16'd256, 16'd1024};
            r_irq_en        <= 5'd0;
            r_irq_stat      <= 5'd0;
            r_init_done_d   <= 1'b0;

            r_perf_rd       <= 32'd0;
            r_perf_wr       <= 32'd0;
            r_perf_hit      <= 32'd0;
            r_perf_miss     <= 32'd0;
        end else begin
            r_init_done_d <= st_init_done;

            // SW_CMD register (APB write or self-clear go on acknowledge)
            if (apb_wr && (paddr == ADDR_CTRL_SW_CMD)) begin
                r_sw_cmd <= pwdata[24:0];
            end else if (sw_cmd_ack) begin
                r_sw_cmd[0] <= 1'b0;
            end

            // ECC_INJ register (APB write or self-clear inj_en when inj_once fired)
            if (apb_wr && (paddr == ADDR_CTRL_ECC_INJ)) begin
                r_ecc_inj <= pwdata[19:0];
            end else if (ecc_inj_fired && r_ecc_inj[1]) begin
                r_ecc_inj[0] <= 1'b0;
            end

            // ECC error logging & counters
            if (ecc_sbe_pulse) begin
                r_sbe_sticky <= 1'b1;
                if (r_sbe_cnt != 8'hFF) begin
                    r_sbe_cnt <= r_sbe_cnt + 8'd1;
                end
            end else if (apb_wr && (paddr == ADDR_CTRL_ECC_STAT) && pwdata[0]) begin
                r_sbe_sticky <= 1'b0;
            end

            if (ecc_dbe_pulse) begin
                r_dbe_sticky <= 1'b1;
                if (r_dbe_cnt != 8'hFF) begin
                    r_dbe_cnt <= r_dbe_cnt + 8'd1;
                end
            end else if (apb_wr && (paddr == ADDR_CTRL_ECC_STAT) && pwdata[1]) begin
                r_dbe_sticky <= 1'b0;
            end

            if (ecc_dbe_pulse || ecc_sbe_pulse) begin
                r_last_syndrome <= ecc_err_syndrome;
                r_ecc_addr      <= ecc_err_addr;
            end

            // Interrupt status latching & W1C clear
            if (apb_wr && (paddr == ADDR_CTRL_IRQ_STAT)) begin
                r_irq_stat <= (r_irq_stat & ~pwdata[4:0]) |
                              {!st_alert_n, st_fatal_err, ecc_dbe_pulse,
                               ecc_sbe_pulse, (st_init_done && !r_init_done_d)};
            end else begin
                r_irq_stat <= r_irq_stat |
                              {!st_alert_n, st_fatal_err, ecc_dbe_pulse,
                               ecc_sbe_pulse, (st_init_done && !r_init_done_d)};
            end

            // Performance counters (APB write overrides increment)
            if (apb_wr && (paddr == ADDR_CTRL_PERF_RD)) begin
                r_perf_rd <= pwdata;
            end else if (perf_rd_inc) begin
                r_perf_rd <= r_perf_rd + 32'd1;
            end

            if (apb_wr && (paddr == ADDR_CTRL_PERF_WR)) begin
                r_perf_wr <= pwdata;
            end else if (perf_wr_inc) begin
                r_perf_wr <= r_perf_wr + 32'd1;
            end

            if (apb_wr && (paddr == ADDR_CTRL_PERF_HIT)) begin
                r_perf_hit <= pwdata;
            end else if (perf_hit_inc) begin
                r_perf_hit <= r_perf_hit + 32'd1;
            end

            if (apb_wr && (paddr == ADDR_CTRL_PERF_MISS)) begin
                r_perf_miss <= pwdata;
            end else if (perf_miss_inc) begin
                r_perf_miss <= r_perf_miss + 32'd1;
            end

            // Standard RW configuration registers
            if (apb_wr) begin
                case (paddr)
                    ADDR_CTRL_CFG:       r_ctrl_cfg  <= pwdata[12:0];
                    ADDR_CTRL_TIMING0:   r_timing0   <= pwdata;
                    ADDR_CTRL_TIMING1:   r_timing1   <= pwdata;
                    ADDR_CTRL_TIMING2:   r_timing2   <= pwdata;
                    ADDR_CTRL_TIMING3:   r_timing3   <= pwdata;
                    ADDR_CTRL_TIMING4:   r_timing4   <= pwdata;
                    ADDR_CTRL_TIMING5:   r_timing5   <= pwdata;
                    ADDR_CTRL_TIMING6:   r_timing6   <= pwdata;
                    ADDR_CTRL_DFI_TIM:   r_dfi_tim   <= pwdata[27:0];
                    ADDR_CTRL_MR01:      r_mr01      <= pwdata;
                    ADDR_CTRL_MR23:      r_mr23      <= pwdata;
                    ADDR_CTRL_MR45:      r_mr45      <= pwdata;
                    ADDR_CTRL_MR6:       r_mr6       <= pwdata[15:0];
                    ADDR_CTRL_ADDR_MAP:  r_addr_map  <= pwdata[7:0];
                    ADDR_CTRL_QOS_CFG:   r_qos_cfg   <= pwdata;
                    ADDR_CTRL_SCRUB_CFG: r_scrub_cfg <= pwdata;
                    ADDR_CTRL_IRQ_EN:    r_irq_en    <= pwdata[4:0];
                    default: begin
                        // Handled above or read-only
                    end
                endcase
            end
        end
    end

    //--------------------------------------------------------------------------
    // Read Mux
    //--------------------------------------------------------------------------
    always @(*) begin
        case (paddr)
            ADDR_CTRL_ID:        prdata = CTRL_ID_VAL;
            ADDR_CTRL_CFG:       prdata = {19'd0, r_ctrl_cfg};
            ADDR_CTRL_STATUS:    prdata = {16'd0, st_active_banks_cnt,
                                           st_fatal_err, st_scrub_busy, st_zq_busy,
                                           st_ref_busy, st_pd_active, st_sr_active,
                                           st_dfi_init_complete, st_init_done};
            ADDR_CTRL_TIMING0:   prdata = r_timing0;
            ADDR_CTRL_TIMING1:   prdata = r_timing1;
            ADDR_CTRL_TIMING2:   prdata = r_timing2;
            ADDR_CTRL_TIMING3:   prdata = r_timing3;
            ADDR_CTRL_TIMING4:   prdata = r_timing4;
            ADDR_CTRL_TIMING5:   prdata = r_timing5;
            ADDR_CTRL_TIMING6:   prdata = r_timing6;
            ADDR_CTRL_DFI_TIM:   prdata = {4'd0, r_dfi_tim};
            ADDR_CTRL_MR01:      prdata = r_mr01;
            ADDR_CTRL_MR23:      prdata = r_mr23;
            ADDR_CTRL_MR45:      prdata = r_mr45;
            ADDR_CTRL_MR6:       prdata = {16'd0, r_mr6};
            ADDR_CTRL_ADDR_MAP:  prdata = {24'd0, r_addr_map};
            ADDR_CTRL_QOS_CFG:   prdata = r_qos_cfg;
            ADDR_CTRL_SW_CMD:    prdata = {7'd0, r_sw_cmd};
            ADDR_CTRL_ECC_INJ:   prdata = {12'd0, r_ecc_inj};
            ADDR_CTRL_ECC_STAT:  prdata = {r_dbe_cnt, r_sbe_cnt, r_last_syndrome,
                                           6'd0, r_dbe_sticky, r_sbe_sticky};
            ADDR_CTRL_ECC_ADDR:  prdata = r_ecc_addr;
            ADDR_CTRL_SCRUB_CFG: prdata = r_scrub_cfg;
            ADDR_CTRL_IRQ_EN:    prdata = {27'd0, r_irq_en};
            ADDR_CTRL_IRQ_STAT:  prdata = {27'd0, r_irq_stat};
            ADDR_CTRL_PERF_RD:   prdata = r_perf_rd;
            ADDR_CTRL_PERF_WR:   prdata = r_perf_wr;
            ADDR_CTRL_PERF_HIT:  prdata = r_perf_hit;
            ADDR_CTRL_PERF_MISS: prdata = r_perf_miss;
            default:             prdata = 32'd0;
        endcase
    end

    //--------------------------------------------------------------------------
    // Output Assignments
    //--------------------------------------------------------------------------
    assign cfg_init_start     = r_ctrl_cfg[0];
    assign cfg_ecc_en         = (ECC_ENABLE != 0) ? r_ctrl_cfg[1] : 1'b0;
    assign cfg_scrub_en       = r_ctrl_cfg[2];
    assign cfg_bc4_en         = r_ctrl_cfg[3];
    assign cfg_auto_precharge = r_ctrl_cfg[4];
    assign cfg_fgr_mode       = r_ctrl_cfg[6:5];
    assign cfg_fast_init      = r_ctrl_cfg[7];
    assign cfg_page_policy    = r_ctrl_cfg[9:8];
    assign cfg_sr_req         = r_ctrl_cfg[10];
    assign cfg_pd_req         = r_ctrl_cfg[11];
    assign cfg_zqcs_en        = r_ctrl_cfg[12];

    assign cfg_trcd           = r_timing0[7:0];
    assign cfg_trp            = r_timing0[15:8];
    assign cfg_tras           = r_timing0[23:16];
    assign cfg_trc            = r_timing0[31:24];
    assign cfg_trrd_s         = r_timing1[7:0];
    assign cfg_trrd_l         = r_timing1[15:8];
    assign cfg_tfaw           = r_timing1[23:16];
    assign cfg_tccd_s         = r_timing1[31:24];
    assign cfg_tccd_l         = r_timing2[7:0];
    assign cfg_twtr_s         = r_timing2[15:8];
    assign cfg_twtr_l         = r_timing2[23:16];
    assign cfg_trtw           = r_timing2[31:24];
    assign cfg_trtp           = r_timing3[7:0];
    assign cfg_twr            = r_timing3[15:8];
    assign cfg_cl             = r_timing3[23:16];
    assign cfg_cwl            = r_timing3[31:24];
    assign cfg_trfc           = r_timing4[15:0];
    assign cfg_trefi          = r_timing4[31:16];
    assign cfg_tmrd           = r_timing5[7:0];
    assign cfg_tmod           = r_timing5[15:8];
    assign cfg_txp            = r_timing5[23:16];
    assign cfg_tcke           = r_timing5[31:24];
    assign cfg_tzqinit        = r_timing6[15:0];
    assign cfg_tzqcs          = r_timing6[23:16];
    assign cfg_txs            = r_timing6[31:24];

    assign cfg_tphy_wrlat_dfi = r_dfi_tim[7:2];
    assign cfg_trddata_en_dfi = r_dfi_tim[15:10];
    assign cfg_tphy_wrdata    = r_dfi_tim[19:16];
    assign cfg_odt_wr_dur     = r_dfi_tim[23:20];
    assign cfg_odt_rd_dur     = r_dfi_tim[27:24];

    assign cfg_mr0            = r_mr01[13:0];
    assign cfg_mr1            = r_mr01[29:16];
    assign cfg_mr2            = r_mr23[13:0];
    assign cfg_mr3            = r_mr23[29:16];
    assign cfg_mr4            = r_mr45[13:0];
    assign cfg_mr5            = r_mr45[29:16];
    assign cfg_mr6            = r_mr6[13:0];

    assign cfg_map_mode       = r_addr_map[1:0];

    assign cfg_p0_weight      = r_qos_cfg[7:0];
    assign cfg_p1_weight      = r_qos_cfg[15:8];
    assign cfg_age_limit      = r_qos_cfg[23:16];
    assign cfg_rw_batch_limit = r_qos_cfg[31:24];

    assign cfg_sw_cmd_go      = r_sw_cmd[0];
    assign cfg_sw_cmd_type    = r_sw_cmd[3:1];
    assign cfg_sw_mr_idx      = r_sw_cmd[6:4];
    assign cfg_sw_rank_sel    = r_sw_cmd[7];
    assign cfg_sw_addr_val    = r_sw_cmd[21:8];

    assign cfg_ecc_inj_en     = r_ecc_inj[0];
    assign cfg_ecc_inj_type   = r_ecc_inj[3:2];
    assign cfg_ecc_bit0_pos   = r_ecc_inj[11:4];
    assign cfg_ecc_bit1_pos   = r_ecc_inj[19:12];

    assign cfg_scrub_interval = r_scrub_cfg[15:0];
    assign cfg_scrub_max_blks = r_scrub_cfg[31:16];

    assign irq                = |(r_irq_stat & r_irq_en);
    assign irq_ecc_corr       = r_irq_stat[1] & r_irq_en[1];
    assign irq_ecc_uncorr     = r_irq_stat[2] & r_irq_en[2];

endmodule
