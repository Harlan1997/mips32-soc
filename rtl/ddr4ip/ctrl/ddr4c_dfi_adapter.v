`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_dfi_adapter
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : DFI 4.0 (1:4) Command/Data/ODT/Parity Adapter + Read Meta FIFO
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_dfi_adapter #(
    parameter AXI_ADDR_W = 32,
    parameter DQ_WIDTH   = 32,
    parameter ECC_ENABLE = 1,
    parameter PHY_DQ_W   = DQ_WIDTH + ((ECC_ENABLE != 0) ? 8 : 0),
    parameter PHY_DM_W   = PHY_DQ_W / 8,
    parameter NUM_RANKS  = 1,
    parameter BG_WIDTH   = 2,
    parameter BA_WIDTH   = 2,
    parameter ROW_WIDTH  = 16,
    parameter COL_WIDTH  = 10,
    parameter TAG_W      = 4
) (
    input  wire                      clk,
    input  wire                      rst_n,

    // DFI Timing CSRs
    input  wire [7:0]                cfg_tphy_wrlat,
    input  wire [7:0]                cfg_trddata_en,
    input  wire [3:0]                cfg_tphy_wrdata,
    input  wire [3:0]                cfg_odt_wr_dur,
    input  wire [3:0]                cfg_odt_rd_dur,

    // Selected Command Input (muxed maintenance / scheduler)
    input  wire                      cmd_valid,
    input  wire [3:0]                cmd_type,
    input  wire                      cmd_rank,
    input  wire                      cmd_all_ranks,
    input  wire [BG_WIDTH-1:0]       cmd_bg,
    input  wire [BA_WIDTH-1:0]       cmd_bank,
    input  wire [ROW_WIDTH-1:0]      cmd_row,
    input  wire [COL_WIDTH-1:0]      cmd_col,
    input  wire                      cmd_is_bc4,
    input  wire [2:0]                cmd_mr_idx,
    input  wire [13:0]               cmd_mr_addr,
    input  wire                      cmd_is_scrub,
    input  wire                      cmd_is_rmw_rd,
    input  wire [TAG_W-1:0]          cmd_rd_tag,
    input  wire [AXI_ADDR_W-1:0]     cmd_addr,
    input  wire                      maint_cke,
    input  wire                      maint_reset_n,

    // ECC-Encoded Write Data & Byte Strobes
    input  wire [8*PHY_DQ_W-1:0]     wr_code_in,
    input  wire [DQ_WIDTH-1:0]       wr_strb_in,

    // Read Return Interface (to ECC decoder & frontend/scrubber)
    output wire                      rd_ret_valid,
    output wire [8*PHY_DQ_W-1:0]     rd_ret_code,
    output wire [TAG_W-1:0]          rd_ret_tag,
    output wire                      rd_ret_is_rmw,
    output wire                      rd_ret_is_scrub,
    output wire [AXI_ADDR_W-1:0]     rd_ret_addr,

    // DFI 4.0 (1:4) Control/Command Interface
    output reg  [4*17-1:0]           dfi_address,
    output reg  [4*BA_WIDTH-1:0]     dfi_bank,
    output reg  [4*BG_WIDTH-1:0]     dfi_bg,
    output reg  [3:0]                dfi_act_n,
    output reg  [3:0]                dfi_ras_n,
    output reg  [3:0]                dfi_cas_n,
    output reg  [3:0]                dfi_we_n,
    output reg  [4*NUM_RANKS-1:0]    dfi_cs_n,
    output reg  [4*NUM_RANKS-1:0]    dfi_cke,
    output reg  [4*NUM_RANKS-1:0]    dfi_odt,
    output reg  [3:0]                dfi_reset_n,
    output reg  [3:0]                dfi_parity_in,

    // DFI 4.0 (1:4) Write Data Interface
    output reg  [3:0]                dfi_wrdata_en,
    output reg  [8*PHY_DQ_W-1:0]     dfi_wrdata,
    output reg  [8*PHY_DM_W-1:0]     dfi_wrdata_mask,

    // DFI 4.0 (1:4) Read Data Interface
    output reg  [3:0]                dfi_rddata_en,
    input  wire [8*PHY_DQ_W-1:0]     dfi_rddata,
    input  wire [3:0]                dfi_rddata_valid
);

    localparam [3:0] CMD_NOP  = 4'd0;
    localparam [3:0] CMD_ACT  = 4'd1;
    localparam [3:0] CMD_PRE  = 4'd2;
    localparam [3:0] CMD_PREA = 4'd3;
    localparam [3:0] CMD_RD   = 4'd4;
    localparam [3:0] CMD_RDA  = 4'd5;
    localparam [3:0] CMD_WR   = 4'd6;
    localparam [3:0] CMD_WRA  = 4'd7;
    localparam [3:0] CMD_REF  = 4'd8;
    localparam [3:0] CMD_MRS  = 4'd9;
    localparam [3:0] CMD_ZQCL = 4'd10;
    localparam [3:0] CMD_ZQCS = 4'd11;
    localparam [3:0] CMD_SRE  = 4'd12;
    localparam [3:0] CMD_SRX  = 4'd13;
    localparam [3:0] CMD_PDE  = 4'd14;
    localparam [3:0] CMD_PDX  = 4'd15;

    localparam DATA_BYTES_PER_BEAT = DQ_WIDTH / 8;
    localparam WR_PIPE_DEPTH       = 16;
    localparam RD_PIPE_DEPTH       = 16;
    localparam RD_FIFO_DEPTH       = 16;

    //--------------------------------------------------------------------------
    // Phase-0 Command Encoding
    //--------------------------------------------------------------------------
    reg [16:0]          p0_addr;
    reg [BA_WIDTH-1:0]  p0_ba;
    reg [BG_WIDTH-1:0]  p0_bg;
    reg                 p0_act_n;
    reg                 p0_ras_n;
    reg                 p0_cas_n;
    reg                 p0_we_n;
    reg [NUM_RANKS-1:0] p0_cs_n;
    reg [NUM_RANKS-1:0] p_cke;

    wire [16:0] row_ext = {{(17-ROW_WIDTH){1'b0}}, cmd_row};
    wire [9:0]  col_ext = cmd_col[9:0];

    integer rk_i;

    always @(*) begin
        p0_addr  = {3'b111, 14'd0};
        p0_ba    = {BA_WIDTH{1'b0}};
        p0_bg    = {BG_WIDTH{1'b0}};
        p0_act_n = 1'b1;
        p0_ras_n = 1'b1;
        p0_cas_n = 1'b1;
        p0_we_n  = 1'b1;
        p0_cs_n  = {NUM_RANKS{1'b1}};
        p_cke    = {NUM_RANKS{maint_cke}};

        if (cmd_valid && (cmd_type != CMD_NOP)) begin
            // Drive CS_n low for target rank(s) except DES-based CKE transitions
            if ((cmd_type != CMD_SRX) && (cmd_type != CMD_PDE) && (cmd_type != CMD_PDX)) begin
                for (rk_i = 0; rk_i < NUM_RANKS; rk_i = rk_i + 1) begin
                    if ((NUM_RANKS == 1) || cmd_all_ranks || (cmd_rank == rk_i[0])) begin
                        p0_cs_n[rk_i] = 1'b0;
                    end
                end
            end

            case (cmd_type)
                CMD_ACT: begin
                    p0_act_n = 1'b0;
                    p0_addr  = row_ext;
                    p0_ras_n = row_ext[16];
                    p0_cas_n = row_ext[15];
                    p0_we_n  = row_ext[14];
                    p0_bg    = cmd_bg;
                    p0_ba    = cmd_bank;
                end

                CMD_PRE: begin
                    p0_act_n = 1'b1;
                    p0_ras_n = 1'b0;
                    p0_cas_n = 1'b1;
                    p0_we_n  = 1'b0;
                    p0_addr  = {1'b0, 1'b1, 1'b0, 3'd0, 1'b0, 10'd0};
                    p0_bg    = cmd_bg;
                    p0_ba    = cmd_bank;
                end

                CMD_PREA: begin
                    p0_act_n = 1'b1;
                    p0_ras_n = 1'b0;
                    p0_cas_n = 1'b1;
                    p0_we_n  = 1'b0;
                    p0_addr  = {1'b0, 1'b1, 1'b0, 3'd0, 1'b1, 10'd0}; // A10=1
                end

                CMD_RD, CMD_RDA: begin
                    p0_act_n = 1'b1;
                    p0_ras_n = 1'b1;
                    p0_cas_n = 1'b0;
                    p0_we_n  = 1'b1;
                    p0_addr  = {1'b1, 1'b0, 1'b1, 1'b0, ~cmd_is_bc4, 1'b0, (cmd_type == CMD_RDA), col_ext};
                    p0_bg    = cmd_bg;
                    p0_ba    = cmd_bank;
                end

                CMD_WR, CMD_WRA: begin
                    p0_act_n = 1'b1;
                    p0_ras_n = 1'b1;
                    p0_cas_n = 1'b0;
                    p0_we_n  = 1'b0;
                    p0_addr  = {1'b1, 1'b0, 1'b0, 1'b0, ~cmd_is_bc4, 1'b0, (cmd_type == CMD_WRA), col_ext};
                    p0_bg    = cmd_bg;
                    p0_ba    = cmd_bank;
                end

                CMD_REF: begin
                    p0_act_n = 1'b1;
                    p0_ras_n = 1'b0;
                    p0_cas_n = 1'b0;
                    p0_we_n  = 1'b1;
                    p0_addr  = {1'b0, 1'b0, 1'b1, 14'd0};
                end

                CMD_MRS: begin
                    p0_act_n = 1'b1;
                    p0_ras_n = 1'b0;
                    p0_cas_n = 1'b0;
                    p0_we_n  = 1'b0;
                    p0_addr  = {3'b000, cmd_mr_addr[13:0]};
                    p0_ba    = cmd_mr_idx[1:0];
                    p0_bg[0] = cmd_mr_idx[2];
                end

                CMD_ZQCL: begin
                    p0_act_n = 1'b1;
                    p0_ras_n = 1'b1;
                    p0_cas_n = 1'b1;
                    p0_we_n  = 1'b0;
                    p0_addr  = {3'b110, 3'd0, 1'b1, 10'd0}; // A10=1
                end

                CMD_ZQCS: begin
                    p0_act_n = 1'b1;
                    p0_ras_n = 1'b1;
                    p0_cas_n = 1'b1;
                    p0_we_n  = 1'b0;
                    p0_addr  = {3'b110, 3'd0, 1'b0, 10'd0}; // A10=0
                end

                CMD_SRE: begin
                    p0_act_n = 1'b1;
                    p0_ras_n = 1'b0;
                    p0_cas_n = 1'b0;
                    p0_we_n  = 1'b1;
                    p0_addr  = {3'b001, 14'd0};
                    p_cke    = {NUM_RANKS{1'b0}};
                end

                CMD_SRX, CMD_PDX: begin
                    p_cke = {NUM_RANKS{1'b1}};
                end

                default: begin // CMD_PDE
                    p_cke = {NUM_RANKS{1'b0}};
                end
            endcase
        end
    end

    //--------------------------------------------------------------------------
    // Dynamic ODT Tracker (per rank, in DFI cycles)
    //--------------------------------------------------------------------------
    reg [3:0] odt_cnt [0:NUM_RANKS-1];
    reg [NUM_RANKS-1:0] odt_vec;

    wire is_wr_cmd = cmd_valid && ((cmd_type == CMD_WR) || (cmd_type == CMD_WRA));
    wire is_rd_cmd = cmd_valid && ((cmd_type == CMD_RD) || (cmd_type == CMD_RDA));

    wire [3:0] odt_wr_dfi = (cfg_odt_wr_dur != 4'd0) ? ((cfg_odt_wr_dur + 4'd3) >> 2) : 4'd0;
    wire [3:0] odt_rd_dfi = (cfg_odt_rd_dur != 4'd0) ? ((cfg_odt_rd_dur + 4'd3) >> 2) : 4'd0;

    always @(posedge clk) begin
        if (!rst_n) begin
            for (rk_i = 0; rk_i < NUM_RANKS; rk_i = rk_i + 1) begin
                odt_cnt[rk_i] <= 4'd0;
            end
        end else begin
            for (rk_i = 0; rk_i < NUM_RANKS; rk_i = rk_i + 1) begin
                if (is_wr_cmd && ((NUM_RANKS == 1) || (cmd_rank == rk_i[0]))) begin
                    odt_cnt[rk_i] <= odt_wr_dfi;
                end else if (is_rd_cmd && (NUM_RANKS > 1) && (cmd_rank != rk_i[0])) begin
                    odt_cnt[rk_i] <= odt_rd_dfi;
                end else if (odt_cnt[rk_i] != 4'd0) begin
                    odt_cnt[rk_i] <= odt_cnt[rk_i] - 4'd1;
                end
            end
        end
    end

    always @(*) begin
        for (rk_i = 0; rk_i < NUM_RANKS; rk_i = rk_i + 1) begin
            odt_vec[rk_i] = (odt_cnt[rk_i] != 4'd0) ||
                            (is_wr_cmd && ((NUM_RANKS == 1) || (cmd_rank == rk_i[0])) && (odt_wr_dfi != 4'd0));
        end
    end

    // Pack 4-phase DFI control signals (p0 = command, p1..p3 = DES with CA bus hold)
    integer ph;

    always @(*) begin
        dfi_address = {4{p0_addr}};
        dfi_bank    = {4{p0_ba}};
        dfi_bg      = {4{p0_bg}};
        dfi_act_n   = {4{p0_act_n}};
        dfi_ras_n   = {4{p0_ras_n}};
        dfi_cas_n   = {4{p0_cas_n}};
        dfi_we_n    = {4{p0_we_n}};
        dfi_cs_n    = {{(3*NUM_RANKS){1'b1}}, p0_cs_n};
        dfi_cke     = {4{p_cke}};
        dfi_odt     = {4{odt_vec}};
        dfi_reset_n = {4{maint_reset_n}};

        for (ph = 0; ph < 4; ph = ph + 1) begin
            dfi_parity_in[ph] = ^{dfi_act_n[ph], dfi_ras_n[ph], dfi_cas_n[ph], dfi_we_n[ph],
                                  dfi_bg[ph*BG_WIDTH +: BG_WIDTH],
                                  dfi_bank[ph*BA_WIDTH +: BA_WIDTH],
                                  dfi_address[ph*17 +: 14]};
        end
    end

    //--------------------------------------------------------------------------
    // Write Data & Mask Pipeline (tphy_wrlat + tphy_wrdata)
    //--------------------------------------------------------------------------
    wire [8*PHY_DM_W-1:0] cur_wr_mask;
    genvar bt_g;
    generate
        for (bt_g = 0; bt_g < 8; bt_g = bt_g + 1) begin : gen_wmask
            if (ECC_ENABLE != 0) begin : gen_wmask_ecc
                assign cur_wr_mask[bt_g*PHY_DM_W +: PHY_DM_W] =
                    (cmd_is_bc4 && (bt_g >= 4)) ? {PHY_DM_W{1'b1}} :
                    {1'b0, ~wr_strb_in[bt_g*DATA_BYTES_PER_BEAT +: DATA_BYTES_PER_BEAT]};
            end else begin : gen_wmask_noecc
                assign cur_wr_mask[bt_g*PHY_DM_W +: PHY_DM_W] =
                    (cmd_is_bc4 && (bt_g >= 4)) ? {PHY_DM_W{1'b1}} :
                    ~wr_strb_in[bt_g*DATA_BYTES_PER_BEAT +: DATA_BYTES_PER_BEAT];
            end
        end
    endgenerate

    wire [3:0] cur_wren = is_wr_cmd ? (cmd_is_bc4 ? 4'b0011 : 4'b1111) : 4'b0000;

    reg [3:0]            wr_en_pipe   [0:WR_PIPE_DEPTH-1];
    reg [8*PHY_DQ_W-1:0] wr_data_pipe [0:WR_PIPE_DEPTH-1];
    reg [8*PHY_DM_W-1:0] wr_mask_pipe [0:WR_PIPE_DEPTH-1];

    integer wp;
    always @(posedge clk) begin
        if (!rst_n) begin
            for (wp = 0; wp < WR_PIPE_DEPTH; wp = wp + 1) begin
                wr_en_pipe[wp]   <= 4'b0000;
                wr_data_pipe[wp] <= {(8*PHY_DQ_W){1'b0}};
                wr_mask_pipe[wp] <= {(8*PHY_DM_W){1'b0}};
            end
        end else begin
            wr_en_pipe[0]   <= cur_wren;
            wr_data_pipe[0] <= wr_code_in;
            wr_mask_pipe[0] <= cur_wr_mask;
            for (wp = 1; wp < WR_PIPE_DEPTH; wp = wp + 1) begin
                wr_en_pipe[wp]   <= wr_en_pipe[wp-1];
                wr_data_pipe[wp] <= wr_data_pipe[wp-1];
                wr_mask_pipe[wp] <= wr_mask_pipe[wp-1];
            end
        end
    end

    wire [5:0] wrlat_raw  = cfg_tphy_wrlat[7:2] + {5'd0, |cfg_tphy_wrlat[1:0]};
    wire [3:0] wrlat_dfi  = (wrlat_raw > 6'd15) ? 4'd15 : wrlat_raw[3:0];
    wire [4:0] wrdata_tap = {1'b0, wrlat_dfi} + {1'b0, cfg_tphy_wrdata};
    wire [3:0] wrdata_idx = (wrdata_tap > 5'd15) ? 4'd15 : wrdata_tap[3:0];

    always @(*) begin
        if (wrlat_dfi == 4'd0) begin
            dfi_wrdata_en = cur_wren;
        end else begin
            dfi_wrdata_en = wr_en_pipe[wrlat_dfi - 4'd1];
        end

        if (wrdata_idx == 4'd0) begin
            dfi_wrdata      = wr_code_in;
            dfi_wrdata_mask = cur_wr_mask;
        end else begin
            dfi_wrdata      = wr_data_pipe[wrdata_idx - 4'd1];
            dfi_wrdata_mask = wr_mask_pipe[wrdata_idx - 4'd1];
        end
    end

    //--------------------------------------------------------------------------
    // Read Enable Pipeline (trddata_en) & In-Order Read Metadata FIFO
    //--------------------------------------------------------------------------
    wire [3:0] cur_rden = is_rd_cmd ? (cmd_is_bc4 ? 4'b0011 : 4'b1111) : 4'b0000;
    reg  [3:0] rd_en_pipe [0:RD_PIPE_DEPTH-1];

    integer rp;
    always @(posedge clk) begin
        if (!rst_n) begin
            for (rp = 0; rp < RD_PIPE_DEPTH; rp = rp + 1) begin
                rd_en_pipe[rp] <= 4'b0000;
            end
        end else begin
            rd_en_pipe[0] <= cur_rden;
            for (rp = 1; rp < RD_PIPE_DEPTH; rp = rp + 1) begin
                rd_en_pipe[rp] <= rd_en_pipe[rp-1];
            end
        end
    end

    wire [5:0] rdlat_raw = cfg_trddata_en[7:2] + {5'd0, |cfg_trddata_en[1:0]};
    wire [3:0] rdlat_dfi = (rdlat_raw > 6'd15) ? 4'd15 : rdlat_raw[3:0];
    always @(*) begin
        if (rdlat_dfi == 4'd0) begin
            dfi_rddata_en = cur_rden;
        end else begin
            dfi_rddata_en = rd_en_pipe[rdlat_dfi - 4'd1];
        end
    end

    // In-Order Read Pending Metadata FIFO
    reg [TAG_W-1:0]      rd_fifo_tag   [0:RD_FIFO_DEPTH-1];
    reg                  rd_fifo_rmw   [0:RD_FIFO_DEPTH-1];
    reg                  rd_fifo_scrub [0:RD_FIFO_DEPTH-1];
    reg [AXI_ADDR_W-1:0] rd_fifo_addr  [0:RD_FIFO_DEPTH-1];
    reg [3:0]            rd_fifo_wptr;
    reg [3:0]            rd_fifo_rptr;
    reg [4:0]            rd_fifo_cnt;

    wire rd_pop = (|dfi_rddata_valid) && (rd_fifo_cnt != 5'd0);

    integer rf;
    always @(posedge clk) begin
        if (!rst_n) begin
            rd_fifo_wptr <= 4'd0;
            rd_fifo_rptr <= 4'd0;
            rd_fifo_cnt  <= 5'd0;
            for (rf = 0; rf < RD_FIFO_DEPTH; rf = rf + 1) begin
                rd_fifo_tag[rf]   <= {TAG_W{1'b0}};
                rd_fifo_rmw[rf]   <= 1'b0;
                rd_fifo_scrub[rf] <= 1'b0;
                rd_fifo_addr[rf]  <= {AXI_ADDR_W{1'b0}};
            end
        end else begin
            if (is_rd_cmd) begin
                rd_fifo_tag[rd_fifo_wptr]   <= cmd_rd_tag;
                rd_fifo_rmw[rd_fifo_wptr]   <= cmd_is_rmw_rd;
                rd_fifo_scrub[rd_fifo_wptr] <= cmd_is_scrub;
                rd_fifo_addr[rd_fifo_wptr]  <= cmd_addr;
                rd_fifo_wptr                <= rd_fifo_wptr + 4'd1;
            end
            if (rd_pop) begin
                rd_fifo_rptr <= rd_fifo_rptr + 4'd1;
            end
            case ({is_rd_cmd, rd_pop})
                2'b10: rd_fifo_cnt <= rd_fifo_cnt + 5'd1;
                2'b01: rd_fifo_cnt <= rd_fifo_cnt - 5'd1;
                default: begin end
            endcase
        end
    end

    assign rd_ret_valid    = rd_pop;
    assign rd_ret_code     = dfi_rddata;
    assign rd_ret_tag      = rd_fifo_tag[rd_fifo_rptr];
    assign rd_ret_is_rmw   = rd_fifo_rmw[rd_fifo_rptr];
    assign rd_ret_is_scrub = rd_fifo_scrub[rd_fifo_rptr];
    assign rd_ret_addr     = rd_fifo_addr[rd_fifo_rptr];

endmodule
