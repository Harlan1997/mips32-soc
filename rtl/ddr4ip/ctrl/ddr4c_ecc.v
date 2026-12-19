`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_ecc
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : Parameterizable 8-Beat Vectorized Hsiao SECDED Encoder & Decoder
//           - DQ_WIDTH=32, ECC_ENABLE=1 -> PHY_DQ_W=40 (32b data + 7b ECC + 1'b0)
//           - DQ_WIDTH=64, ECC_ENABLE=1 -> PHY_DQ_W=72 (64b data + 8b ECC)
//           - ECC_ENABLE=0              -> Pass-through
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_ecc #(
    parameter DQ_WIDTH   = 32,
    parameter ECC_ENABLE = 1,
    parameter PHY_DQ_W   = DQ_WIDTH + ((ECC_ENABLE != 0) ? 8 : 0)
) (
    /* verilator lint_off UNUSEDSIGNAL */
    input  wire                      ecc_en,

    // Write Encode Path (8 DDR beats)
    input  wire                      enc_valid,
    input  wire [8*DQ_WIDTH-1:0]     wr_data_in,
    input  wire                      inj_en,
    input  wire [1:0]                inj_type,   // 1=SBE, 2=DBE
    input  wire [7:0]                bit0_pos,
    input  wire [7:0]                bit1_pos,
    output wire [8*PHY_DQ_W-1:0]     wr_code_out,
    output wire                      inj_fired,

    // Read Decode Path (8 DDR beats)
    input  wire                      dec_valid,
    /* verilator lint_on UNUSEDSIGNAL */
    input  wire [8*PHY_DQ_W-1:0]     rd_code_in,
    output wire [8*DQ_WIDTH-1:0]     rd_data_out,
    output wire                      sbe_detected,
    output wire                      dbe_detected,
    output wire [7:0]                syndrome
);

    //--------------------------------------------------------------------------
    // Hsiao (39,32) H-matrix columns: 32 distinct weight-3 7-bit vectors
    //--------------------------------------------------------------------------
    function [6:0] hsiao39_col;
        input [31:0] idx;
        begin
            case (idx)
                32'd0:  hsiao39_col = 7'h07;
                32'd1:  hsiao39_col = 7'h0B;
                32'd2:  hsiao39_col = 7'h13;
                32'd3:  hsiao39_col = 7'h23;
                32'd4:  hsiao39_col = 7'h43;
                32'd5:  hsiao39_col = 7'h0D;
                32'd6:  hsiao39_col = 7'h15;
                32'd7:  hsiao39_col = 7'h25;
                32'd8:  hsiao39_col = 7'h45;
                32'd9:  hsiao39_col = 7'h19;
                32'd10: hsiao39_col = 7'h29;
                32'd11: hsiao39_col = 7'h49;
                32'd12: hsiao39_col = 7'h31;
                32'd13: hsiao39_col = 7'h51;
                32'd14: hsiao39_col = 7'h61;
                32'd15: hsiao39_col = 7'h0E;
                32'd16: hsiao39_col = 7'h16;
                32'd17: hsiao39_col = 7'h26;
                32'd18: hsiao39_col = 7'h46;
                32'd19: hsiao39_col = 7'h1A;
                32'd20: hsiao39_col = 7'h2A;
                32'd21: hsiao39_col = 7'h4A;
                32'd22: hsiao39_col = 7'h32;
                32'd23: hsiao39_col = 7'h52;
                32'd24: hsiao39_col = 7'h62;
                32'd25: hsiao39_col = 7'h1C;
                32'd26: hsiao39_col = 7'h2C;
                32'd27: hsiao39_col = 7'h4C;
                32'd28: hsiao39_col = 7'h34;
                32'd29: hsiao39_col = 7'h54;
                32'd30: hsiao39_col = 7'h64;
                default: hsiao39_col = 7'h38;
            endcase
        end
    endfunction

    //--------------------------------------------------------------------------
    // Hsiao (72,64) H-matrix columns: 56 weight-3 + 8 weight-5 8-bit vectors
    //--------------------------------------------------------------------------
    function [7:0] hsiao72_col;
        input [31:0] idx;
        begin
            case (idx)
                32'd0:  hsiao72_col = 8'h07;
                32'd1:  hsiao72_col = 8'h0B;
                32'd2:  hsiao72_col = 8'h13;
                32'd3:  hsiao72_col = 8'h23;
                32'd4:  hsiao72_col = 8'h43;
                32'd5:  hsiao72_col = 8'h83;
                32'd6:  hsiao72_col = 8'h0D;
                32'd7:  hsiao72_col = 8'h15;
                32'd8:  hsiao72_col = 8'h25;
                32'd9:  hsiao72_col = 8'h45;
                32'd10: hsiao72_col = 8'h85;
                32'd11: hsiao72_col = 8'h19;
                32'd12: hsiao72_col = 8'h29;
                32'd13: hsiao72_col = 8'h49;
                32'd14: hsiao72_col = 8'h89;
                32'd15: hsiao72_col = 8'h31;
                32'd16: hsiao72_col = 8'h51;
                32'd17: hsiao72_col = 8'h91;
                32'd18: hsiao72_col = 8'h61;
                32'd19: hsiao72_col = 8'hA1;
                32'd20: hsiao72_col = 8'hC1;
                32'd21: hsiao72_col = 8'h0E;
                32'd22: hsiao72_col = 8'h16;
                32'd23: hsiao72_col = 8'h26;
                32'd24: hsiao72_col = 8'h46;
                32'd25: hsiao72_col = 8'h86;
                32'd26: hsiao72_col = 8'h1A;
                32'd27: hsiao72_col = 8'h2A;
                32'd28: hsiao72_col = 8'h4A;
                32'd29: hsiao72_col = 8'h8A;
                32'd30: hsiao72_col = 8'h32;
                32'd31: hsiao72_col = 8'h52;
                32'd32: hsiao72_col = 8'h92;
                32'd33: hsiao72_col = 8'h62;
                32'd34: hsiao72_col = 8'hA2;
                32'd35: hsiao72_col = 8'hC2;
                32'd36: hsiao72_col = 8'h1C;
                32'd37: hsiao72_col = 8'h2C;
                32'd38: hsiao72_col = 8'h4C;
                32'd39: hsiao72_col = 8'h8C;
                32'd40: hsiao72_col = 8'h34;
                32'd41: hsiao72_col = 8'h54;
                32'd42: hsiao72_col = 8'h94;
                32'd43: hsiao72_col = 8'h64;
                32'd44: hsiao72_col = 8'hA4;
                32'd45: hsiao72_col = 8'hC4;
                32'd46: hsiao72_col = 8'h38;
                32'd47: hsiao72_col = 8'h58;
                32'd48: hsiao72_col = 8'h98;
                32'd49: hsiao72_col = 8'h68;
                32'd50: hsiao72_col = 8'hA8;
                32'd51: hsiao72_col = 8'hC8;
                32'd52: hsiao72_col = 8'h70;
                32'd53: hsiao72_col = 8'hB0;
                32'd54: hsiao72_col = 8'hD0;
                32'd55: hsiao72_col = 8'hE0;
                32'd56: hsiao72_col = 8'h1F;
                32'd57: hsiao72_col = 8'h3E;
                32'd58: hsiao72_col = 8'h7C;
                32'd59: hsiao72_col = 8'hF8;
                32'd60: hsiao72_col = 8'hF1;
                32'd61: hsiao72_col = 8'hE3;
                32'd62: hsiao72_col = 8'hC7;
                default: hsiao72_col = 8'h8F;
            endcase
        end
    endfunction

    //--------------------------------------------------------------------------
    // Generate ECC or Pass-through
    //--------------------------------------------------------------------------
    generate
        if (ECC_ENABLE == 0) begin : gen_no_ecc
            assign wr_code_out  = wr_data_in;
            assign inj_fired    = 1'b0;
            assign rd_data_out  = rd_code_in;
            assign sbe_detected = 1'b0;
            assign dbe_detected = 1'b0;
            assign syndrome     = 8'd0;
        end else begin : gen_ecc
            wire [7:0]  beat_sbe;
            wire [7:0]  beat_dbe;
            wire [63:0] beat_syn;

            wire do_inj_sbe = enc_valid && ecc_en && inj_en && (inj_type == 2'd1);
            wire do_inj_dbe = enc_valid && ecc_en && inj_en && (inj_type == 2'd2);
            assign inj_fired = do_inj_sbe || do_inj_dbe;

            genvar b;
            for (b = 0; b < 8; b = b + 1) begin : gen_beat
                wire [DQ_WIDTH-1:0] w_din  = wr_data_in[b*DQ_WIDTH +: DQ_WIDTH];
                wire [PHY_DQ_W-1:0] r_cin  = rd_code_in[b*PHY_DQ_W +: PHY_DQ_W];

                if (DQ_WIDTH == 32) begin : gen_x32
                    //--- Encode (32 -> 40: [31:0]=data, [38:32]=7b ECC, [39]=0) ---
                    reg [6:0] enc_chk;
                    integer i_enc;
                    always @(*) begin
                        enc_chk = 7'd0;
                        for (i_enc = 0; i_enc < 32; i_enc = i_enc + 1) begin
                            if (w_din[i_enc]) begin
                                enc_chk = enc_chk ^ hsiao39_col(i_enc & 32'h1F);
                            end
                        end
                    end

                    wire [39:0] base_code = {1'b0, (ecc_en ? enc_chk : 7'd0), w_din};
                    if (b == 0) begin : gen_inj32
                        reg  [39:0] inj_mask;
                        wire [5:0]  p0 = (bit0_pos < 8'd39) ? bit0_pos[5:0] : 6'd0;
                        wire [5:0]  p1_raw = (bit1_pos < 8'd39) ? bit1_pos[5:0] : 6'd1;
                        wire [5:0]  p1 = (p1_raw == p0) ? ((p0 == 6'd38) ? 6'd0 : (p0 + 6'd1)) : p1_raw;

                        always @(*) begin
                            inj_mask = 40'd0;
                            if (do_inj_sbe || do_inj_dbe) begin
                                inj_mask[p0] = 1'b1;
                            end
                            if (do_inj_dbe) begin
                                inj_mask[p1] = 1'b1;
                            end
                        end

                        assign wr_code_out[b*40 +: 40] = base_code ^ inj_mask;
                    end else begin : gen_noinj32
                        assign wr_code_out[b*40 +: 40] = base_code;
                    end

                    //--- Decode (40 -> 32) ---
                    reg [6:0]  dec_syn;
                    reg [31:0] dec_corr;
                    reg        dec_matched;
                    integer i_dec;
                    always @(*) begin
                        dec_syn = r_cin[38:32];
                        for (i_dec = 0; i_dec < 32; i_dec = i_dec + 1) begin
                            if (r_cin[i_dec]) begin
                                dec_syn = dec_syn ^ hsiao39_col(i_dec & 32'h1F);
                            end
                        end

                        dec_corr    = r_cin[31:0];
                        dec_matched = 1'b0;
                        if (ecc_en && (^dec_syn)) begin
                            // Check if syndrome matches a check bit (weight 1)
                            if ((dec_syn & (dec_syn - 7'd1)) == 7'd0) begin
                                dec_matched = 1'b1;
                            end else begin
                                for (i_dec = 0; i_dec < 32; i_dec = i_dec + 1) begin
                                    if (dec_syn == hsiao39_col(i_dec & 32'h1F)) begin
                                        dec_corr[i_dec] = ~r_cin[i_dec];
                                        dec_matched     = 1'b1;
                                    end
                                end
                            end
                        end
                    end

                    assign rd_data_out[b*32 +: 32] = dec_corr;
                    assign beat_sbe[b] = dec_valid && dec_matched;
                    assign beat_dbe[b] = dec_valid && ecc_en && (dec_syn != 7'd0) && !dec_matched;
                    assign beat_syn[b*8 +: 8] = {1'b0, dec_syn};
                end else begin : gen_x64
                    //--- Encode (64 -> 72: [63:0]=data, [71:64]=8b ECC) ---
                    reg [7:0] enc_chk;
                    integer i_enc;
                    always @(*) begin
                        enc_chk = 8'd0;
                        for (i_enc = 0; i_enc < 64; i_enc = i_enc + 1) begin
                            if (w_din[i_enc]) begin
                                enc_chk = enc_chk ^ hsiao72_col(i_enc & 32'h3F);
                            end
                        end
                    end

                    wire [71:0] base_code = {(ecc_en ? enc_chk : 8'd0), w_din};
                    if (b == 0) begin : gen_inj64
                        reg  [71:0] inj_mask;
                        wire [6:0]  p0 = (bit0_pos < 8'd72) ? bit0_pos[6:0] : 7'd0;
                        wire [6:0]  p1_raw = (bit1_pos < 8'd72) ? bit1_pos[6:0] : 7'd1;
                        wire [6:0]  p1 = (p1_raw == p0) ? ((p0 == 7'd71) ? 7'd0 : (p0 + 7'd1)) : p1_raw;

                        always @(*) begin
                            inj_mask = 72'd0;
                            if (do_inj_sbe || do_inj_dbe) begin
                                inj_mask[p0] = 1'b1;
                            end
                            if (do_inj_dbe) begin
                                inj_mask[p1] = 1'b1;
                            end
                        end

                        assign wr_code_out[b*72 +: 72] = base_code ^ inj_mask;
                    end else begin : gen_noinj64
                        assign wr_code_out[b*72 +: 72] = base_code;
                    end

                    //--- Decode (72 -> 64) ---
                    reg [7:0]  dec_syn;
                    reg [63:0] dec_corr;
                    reg        dec_matched;
                    integer i_dec;
                    always @(*) begin
                        dec_syn = r_cin[71:64];
                        for (i_dec = 0; i_dec < 64; i_dec = i_dec + 1) begin
                            if (r_cin[i_dec]) begin
                                dec_syn = dec_syn ^ hsiao72_col(i_dec & 32'h3F);
                            end
                        end

                        dec_corr    = r_cin[63:0];
                        dec_matched = 1'b0;
                        if (ecc_en && (^dec_syn)) begin
                            if ((dec_syn & (dec_syn - 8'd1)) == 8'd0) begin
                                dec_matched = 1'b1;
                            end else begin
                                for (i_dec = 0; i_dec < 64; i_dec = i_dec + 1) begin
                                    if (dec_syn == hsiao72_col(i_dec & 32'h3F)) begin
                                        dec_corr[i_dec] = ~r_cin[i_dec];
                                        dec_matched     = 1'b1;
                                    end
                                end
                            end
                        end
                    end

                    assign rd_data_out[b*64 +: 64] = dec_corr;
                    assign beat_sbe[b] = dec_valid && dec_matched;
                    assign beat_dbe[b] = dec_valid && ecc_en && (dec_syn != 8'd0) && !dec_matched;
                    assign beat_syn[b*8 +: 8] = dec_syn;
                end
            end

            // Aggregate beat flags & first-error syndrome
            assign dbe_detected = |beat_dbe;
            assign sbe_detected = (|beat_sbe) && !(|beat_dbe);

            reg [7:0] agg_syn;
            integer k;
            always @(*) begin
                agg_syn = 8'd0;
                for (k = 7; k >= 0; k = k - 1) begin
                    if (beat_sbe[k]) begin
                        agg_syn = beat_syn[k*8 +: 8];
                    end
                end
                for (k = 7; k >= 0; k = k - 1) begin
                    if (beat_dbe[k]) begin
                        agg_syn = beat_syn[k*8 +: 8];
                    end
                end
            end
            assign syndrome = agg_syn;
        end
    endgenerate

endmodule
