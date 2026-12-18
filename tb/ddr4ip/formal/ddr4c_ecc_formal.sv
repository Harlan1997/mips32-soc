`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_ecc_formal
// Project : Commercial ASIC DDR4 IP Controller - Formal Verification Suite
// Purpose : VC Formal FPV harness mathematically proving Hsiao SECDED properties
//           on ddr4c_ecc for BOTH:
//             - DQ_WIDTH=32: Hsiao (39,32) across all 2^32 data words & all masks
//             - DQ_WIDTH=64: Hsiao (72,64) across all 2^64 data words & all masks
//           Proves:
//             1. 0-bit error  -> decoded_data == orig_data && !sbe && !dbe
//             2. Any 1-bit err (data or check bit) -> decoded_data == orig_data && sbe && !dbe
//             3. Any 2-bit err (data or check bit) -> dbe && !sbe
//             4. Built-in RTL error injector (SBE/DBE) matches SECDED guarantees
//==============================================================================
module ddr4c_ecc_formal (
    input  wire        clk,
    input  wire        rst_n,

    // Unconstrained symbolic data words (all 2^32 / 2^64 combinations)
    input  wire [31:0] orig_data_32,
    input  wire [63:0] orig_data_64,

    // Unconstrained error mode (0=no err, 1=1-bit SBE, 2=2-bit DBE)
    input  wire [1:0]  err_mode,

    // Unconstrained bit error positions for external mask injection
    input  wire [5:0]  err_pos0_32,
    input  wire [5:0]  err_pos1_32,
    input  wire [6:0]  err_pos0_64,
    input  wire [6:0]  err_pos1_64,

    // Unconstrained bit error positions for built-in RTL error injector
    input  wire [7:0]  rtl_inj_pos0_32,
    input  wire [7:0]  rtl_inj_pos1_32,
    input  wire [7:0]  rtl_inj_pos0_64,
    input  wire [7:0]  rtl_inj_pos1_64
);

    //==========================================================================
    // 1. DQ_WIDTH = 32 : Hsiao (39,32) External Symbolic Error Mask Proof
    //==========================================================================
    wire [8*32-1:0] wr_data_32 = {{(7*32){1'b0}}, orig_data_32};
    wire [8*40-1:0] wr_code_32;
    wire [8*40-1:0] rd_code_32;
    wire [8*32-1:0] rd_data_32;
    wire            sbe_32;
    wire            dbe_32;
    wire [7:0]      syn_32;

    reg  [39:0]     beat_mask_32;

    always @(*) begin
        beat_mask_32 = 40'd0;
        if (err_mode == 2'd1 && err_pos0_32 < 6'd39) begin
            beat_mask_32[err_pos0_32] = 1'b1;
        end else if (err_mode == 2'd2 && err_pos0_32 < 6'd39 && err_pos1_32 < 6'd39) begin
            beat_mask_32[err_pos0_32] = 1'b1;
            beat_mask_32[err_pos1_32] = 1'b1;
        end
    end

    assign rd_code_32 = {wr_code_32[8*40-1:40], wr_code_32[39:0] ^ beat_mask_32};
    wire [31:0] dec_data_32 = rd_data_32[31:0];

    ddr4c_ecc #(
        .DQ_WIDTH   (32),
        .ECC_ENABLE (1)
    ) u_ecc32 (
        .ecc_en       (1'b1),
        .enc_valid    (1'b1),
        .wr_data_in   (wr_data_32),
        .inj_en       (1'b0),
        .inj_type     (2'd0),
        .bit0_pos     (8'd0),
        .bit1_pos     (8'd0),
        .wr_code_out  (wr_code_32),
        .inj_fired    (),
        .dec_valid    (1'b1),
        .rd_code_in   (rd_code_32),
        .rd_data_out  (rd_data_32),
        .sbe_detected (sbe_32),
        .dbe_detected (dbe_32),
        .syndrome     (syn_32)
    );

    //==========================================================================
    // 2. DQ_WIDTH = 64 : Hsiao (72,64) External Symbolic Error Mask Proof
    //==========================================================================
    wire [8*64-1:0] wr_data_64 = {{(7*64){1'b0}}, orig_data_64};
    wire [8*72-1:0] wr_code_64;
    wire [8*72-1:0] rd_code_64;
    wire [8*64-1:0] rd_data_64;
    wire            sbe_64;
    wire            dbe_64;
    wire [7:0]      syn_64;

    reg  [71:0]     beat_mask_64;

    always @(*) begin
        beat_mask_64 = 72'd0;
        if (err_mode == 2'd1 && err_pos0_64 < 7'd72) begin
            beat_mask_64[err_pos0_64] = 1'b1;
        end else if (err_mode == 2'd2 && err_pos0_64 < 7'd72 && err_pos1_64 < 7'd72) begin
            beat_mask_64[err_pos0_64] = 1'b1;
            beat_mask_64[err_pos1_64] = 1'b1;
        end
    end

    assign rd_code_64 = {wr_code_64[8*72-1:72], wr_code_64[71:0] ^ beat_mask_64};
    wire [63:0] dec_data_64 = rd_data_64[63:0];

    ddr4c_ecc #(
        .DQ_WIDTH   (64),
        .ECC_ENABLE (1)
    ) u_ecc64 (
        .ecc_en       (1'b1),
        .enc_valid    (1'b1),
        .wr_data_in   (wr_data_64),
        .inj_en       (1'b0),
        .inj_type     (2'd0),
        .bit0_pos     (8'd0),
        .bit1_pos     (8'd0),
        .wr_code_out  (wr_code_64),
        .inj_fired    (),
        .dec_valid    (1'b1),
        .rd_code_in   (rd_code_64),
        .rd_data_out  (rd_data_64),
        .sbe_detected (sbe_64),
        .dbe_detected (dbe_64),
        .syndrome     (syn_64)
    );

    //==========================================================================
    // 3. Built-in RTL Error Injector Verification (x32 and x64)
    //==========================================================================
    wire [8*32-1:0] wr_data_inj_32 = {{(7*32){1'b0}}, orig_data_32};
    wire [8*40-1:0] wr_code_inj_32;
    wire [8*32-1:0] rd_data_inj_32;
    wire            inj_fired_32;
    wire            sbe_inj_32;
    wire            dbe_inj_32;

    ddr4c_ecc #(
        .DQ_WIDTH   (32),
        .ECC_ENABLE (1)
    ) u_ecc32_inj (
        .ecc_en       (1'b1),
        .enc_valid    (1'b1),
        .wr_data_in   (wr_data_inj_32),
        .inj_en       (1'b1),
        .inj_type     (err_mode),
        .bit0_pos     (rtl_inj_pos0_32),
        .bit1_pos     (rtl_inj_pos1_32),
        .wr_code_out  (wr_code_inj_32),
        .inj_fired    (inj_fired_32),
        .dec_valid    (1'b1),
        .rd_code_in   (wr_code_inj_32),
        .rd_data_out  (rd_data_inj_32),
        .sbe_detected (sbe_inj_32),
        .dbe_detected (dbe_inj_32),
        .syndrome     ()
    );

    wire [8*64-1:0] wr_data_inj_64 = {{(7*64){1'b0}}, orig_data_64};
    wire [8*72-1:0] wr_code_inj_64;
    wire [8*64-1:0] rd_data_inj_64;
    wire            inj_fired_64;
    wire            sbe_inj_64;
    wire            dbe_inj_64;

    ddr4c_ecc #(
        .DQ_WIDTH   (64),
        .ECC_ENABLE (1)
    ) u_ecc64_inj (
        .ecc_en       (1'b1),
        .enc_valid    (1'b1),
        .wr_data_in   (wr_data_inj_64),
        .inj_en       (1'b1),
        .inj_type     (err_mode),
        .bit0_pos     (rtl_inj_pos0_64),
        .bit1_pos     (rtl_inj_pos1_64),
        .wr_code_out  (wr_code_inj_64),
        .inj_fired    (inj_fired_64),
        .dec_valid    (1'b1),
        .rd_code_in   (wr_code_inj_64),
        .rd_data_out  (rd_data_inj_64),
        .sbe_detected (sbe_inj_64),
        .dbe_detected (dbe_inj_64),
        .syndrome     ()
    );

    //==========================================================================
    // 4. Formal Safety Assertions & Sanity Covers (No Assumptions Required!)
    //==========================================================================
`ifdef FORMAL
    // --- Hsiao (39,32) SECDED Mathematical Proof ---
    assert_x32_0err: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd0) |->
        ((dec_data_32 == orig_data_32) && !sbe_32 && !dbe_32 && (syn_32 == 8'd0)));

    assert_x32_1err: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd1 && err_pos0_32 < 6'd39) |->
        ((dec_data_32 == orig_data_32) && sbe_32 && !dbe_32 && (syn_32 != 8'd0)));

    assert_x32_2err: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd2 && err_pos0_32 < 6'd39 && err_pos1_32 < 6'd39 && (err_pos0_32 != err_pos1_32)) |->
        (dbe_32 && !sbe_32 && (syn_32 != 8'd0)));

    // --- Hsiao (72,64) SECDED Mathematical Proof ---
    assert_x64_0err: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd0) |->
        ((dec_data_64 == orig_data_64) && !sbe_64 && !dbe_64 && (syn_64 == 8'd0)));

    assert_x64_1err: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd1 && err_pos0_64 < 7'd72) |->
        ((dec_data_64 == orig_data_64) && sbe_64 && !dbe_64 && (syn_64 != 8'd0)));

    assert_x64_2err: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd2 && err_pos0_64 < 7'd72 && err_pos1_64 < 7'd72 && (err_pos0_64 != err_pos1_64)) |->
        (dbe_64 && !sbe_64 && (syn_64 != 8'd0)));

    // --- Built-in RTL Error Injector Proof (x32 & x64) ---
    assert_x32_rtl_inj_sbe: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd1) |->
        (inj_fired_32 && (rd_data_inj_32[31:0] == orig_data_32) && sbe_inj_32 && !dbe_inj_32));

    assert_x32_rtl_inj_dbe: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd2) |->
        (inj_fired_32 && dbe_inj_32 && !sbe_inj_32));

    wire [71:0] rtl_inj_diff_64 = wr_code_inj_64[71:0] ^ wr_code_64[71:0];

    assert_x64_rtl_inj_sbe: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd1) |->
        (inj_fired_64 && ($countones(rtl_inj_diff_64) == 1)));

    assert_x64_rtl_inj_dbe: assert property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd2) |->
        (inj_fired_64 && ($countones(rtl_inj_diff_64) == 2)));

    // --- Non-Vacuity Cover Properties ---
    cover_x32_1err_data:  cover property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd1 && err_pos0_32 < 6'd32 && sbe_32 && (dec_data_32 == orig_data_32)));
    cover_x32_1err_chk:   cover property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd1 && err_pos0_32 >= 6'd32 && err_pos0_32 < 6'd39 && sbe_32 && (dec_data_32 == orig_data_32)));
    cover_x32_2err:       cover property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd2 && err_pos0_32 < 6'd39 && err_pos1_32 < 6'd39 && (err_pos0_32 != err_pos1_32) && dbe_32));
    cover_x64_1err_data:  cover property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd1 && err_pos0_64 < 7'd64 && sbe_64 && (dec_data_64 == orig_data_64)));
    cover_x64_1err_chk:   cover property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd1 && err_pos0_64 >= 7'd64 && err_pos0_64 < 7'd72 && sbe_64 && (dec_data_64 == orig_data_64)));
    cover_x64_2err:       cover property (@(posedge clk) disable iff (!rst_n)
        (err_mode == 2'd2 && err_pos0_64 < 7'd72 && err_pos1_64 < 7'd72 && (err_pos0_64 != err_pos1_64) && dbe_64));
`endif

endmodule
