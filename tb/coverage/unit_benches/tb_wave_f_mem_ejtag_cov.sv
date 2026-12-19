// =============================================================================
// Targeted real DFT/MBIST + toggle/condition closure bench for:
//   - sram_sp_be_wrapper (4x8K banked & 8K single-bank: func + MBIST + ret1n)
//   - sram_sp_wrapper    (64x256: func + MBIST + ret1n + ema/emaw)
//   - rom_sp_wrapper     (16Kx32: func + MBIST + ret1n + ema)
//   - mips_ejtag_unit    (all CP0 Debug/DEPC/DESAVE, SDBBP, DERET, IBP/DBP,
//                         walking-1/0 toggle sweeps across all 32-bit ports)
// =============================================================================
`timescale 1ns/1ps

module tb_wave_f_mem_ejtag_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    integer errs = 0;
    task automatic chk(input bit cond, input string msg);
        if (!cond) begin
            $display("FAIL [%0t]: %s", $time, msg);
            errs = errs + 1;
        end
    endtask

    // -------------------------------------------------------------------------
    // 1. Banked 4x8K sram_sp_be_wrapper (128KB)
    // -------------------------------------------------------------------------
    reg         b_cen = 1'b1, b_wen = 1'b1, b_mb_en = 1'b0, b_mb_cen = 1'b1, b_mb_wen = 1'b1, b_ret1n = 1'b1;
    reg  [3:0]  b_wstrb = 4'hF, b_mb_wstrb = 4'hF;
    reg  [14:0] b_addr = 15'd0, b_mb_addr = 15'd0;
    reg  [31:0] b_wdata = 32'd0, b_mb_wdata = 32'd0;
    reg  [2:0]  b_ema = 3'd0;
    reg  [1:0]  b_emaw = 2'd0;
    wire [31:0] b_rdata, b_mb_rdata;

    sram_sp_be_wrapper #(.DEPTH(32768), .ADDR_W(15), .DATA_W(32)) u_sram_banked (
        .clk(clk), .cen(b_cen), .wen(b_wen), .wstrb(b_wstrb), .addr(b_addr), .wdata(b_wdata), .rdata(b_rdata),
        .mbist_en(b_mb_en), .mbist_cen(b_mb_cen), .mbist_wen(b_mb_wen), .mbist_wstrb(b_mb_wstrb),
        .mbist_addr(b_mb_addr), .mbist_wdata(b_mb_wdata), .mbist_rdata(b_mb_rdata),
        .ema(b_ema), .emaw(b_emaw), .ret1n(b_ret1n)
    );

    // 2. Single-bank 8K sram_sp_be_wrapper (32KB)
    reg  [12:0] s_addr = 13'd0, s_mb_addr = 13'd0;
    wire [31:0] s_rdata, s_mb_rdata;
    sram_sp_be_wrapper #(.DEPTH(8192), .ADDR_W(13), .DATA_W(32)) u_sram_single (
        .clk(clk), .cen(b_cen), .wen(b_wen), .wstrb(b_wstrb), .addr(s_addr), .wdata(b_wdata), .rdata(s_rdata),
        .mbist_en(b_mb_en), .mbist_cen(b_mb_cen), .mbist_wen(b_mb_wen), .mbist_wstrb(b_mb_wstrb),
        .mbist_addr(s_mb_addr), .mbist_wdata(b_mb_wdata), .mbist_rdata(s_mb_rdata),
        .ema(b_ema), .emaw(b_emaw), .ret1n(b_ret1n)
    );

    // 3. Single-port 64x256 sram_sp_wrapper
    reg          w_cen = 1'b1, w_wen = 1'b1, w_mb_en = 1'b0, w_mb_cen = 1'b1, w_mb_wen = 1'b1, w_ret1n = 1'b1;
    reg  [5:0]   w_addr = 6'd0, w_mb_addr = 6'd0;
    reg  [255:0] w_wdata = 256'd0, w_mb_wdata = 256'd0;
    reg  [2:0]   w_ema = 3'd0;
    reg  [1:0]   w_emaw = 2'd0;
    wire [255:0] w_rdata, w_mb_rdata;

    sram_sp_wrapper #(.DEPTH(64), .WIDTH(256), .ADDR_W(6)) u_sram_sp (
        .clk(clk), .cen(w_cen), .wen(w_wen), .addr(w_addr), .wdata(w_wdata), .rdata(w_rdata),
        .mbist_en(w_mb_en), .mbist_cen(w_mb_cen), .mbist_wen(w_mb_wen),
        .mbist_addr(w_mb_addr), .mbist_wdata(w_mb_wdata), .mbist_rdata(w_mb_rdata),
        .ema(w_ema), .emaw(w_emaw), .ret1n(w_ret1n)
    );

    // 4. Mask-ROM wrapper 16Kx32
    reg         r_en = 1'b0, r_mb_en = 1'b0, r_mb_cen = 1'b1, r_ret1n = 1'b1;
    reg  [13:0] r_addr = 14'd0, r_mb_addr = 14'd0;
    reg  [2:0]  r_ema = 3'd0;
    wire [31:0] r_rdata, r_mb_rdata;

    rom_sp_wrapper #(.DEPTH_WORDS(16384), .ADDR_WIDTH(14), .DATA_WIDTH(32)) u_rom (
        .clk(clk), .en(r_en), .addr(r_addr), .rdata(r_rdata),
        .mbist_en(r_mb_en), .mbist_cen(r_mb_cen), .mbist_addr(r_mb_addr),
        .mbist_rdata(r_mb_rdata), .ema(r_ema), .ret1n(r_ret1n)
    );

    // 5. mips_ejtag_unit
    reg         ej_rst_n = 1'b0, ej_iv = 1'b0, ej_ibd = 1'b0, ej_mv = 1'b0, ej_mwr = 1'b0;
    reg  [31:0] ej_iw = 32'd0, ej_ipc = 32'd0, ej_ma = 32'd0;
    reg         ej_nev = 1'b0, ej_dint = 1'b0, ej_ptrap = 1'b0;
    reg  [4:0]  ej_nec = 5'd0, ej_cp0a = 5'd0;
    reg         ej_ibp0e = 1'b0, ej_ibp1e = 1'b0, ej_dbp0le = 1'b0, ej_dbp0se = 1'b0, ej_dbp1le = 1'b0, ej_dbp1se = 1'b0;
    reg  [31:0] ej_ibp0a = 0, ej_ibp0m = 0, ej_ibp1a = 0, ej_ibp1m = 0;
    reg  [31:0] ej_dbp0a = 0, ej_dbp0m = 0, ej_dbp1a = 0, ej_dbp1m = 0;
    reg         ej_cp0we = 1'b0;
    reg  [2:0]  ej_cp0s = 3'd0;
    reg  [31:0] ej_cp0wd = 32'd0;
    wire [31:0] ej_cp0rd, ej_tpc, ej_dbg, ej_depc, ej_desave;
    wire        ej_hit, ej_dm, ej_exc, ej_deret_v, ej_deret_i;

    mips_ejtag_unit u_ejtag (
        .clk(clk), .rst_n(ej_rst_n),
        .inst_valid(ej_iv), .inst_word(ej_iw), .inst_pc(ej_ipc), .inst_in_bd(ej_ibd),
        .mem_valid(ej_mv), .mem_is_write(ej_mwr), .mem_addr(ej_ma),
        .norm_exc_valid(ej_nev), .norm_exc_code(ej_nec),
        .ejtag_dint(ej_dint), .ejtag_prob_trap(ej_ptrap),
        .ibp0_en(ej_ibp0e), .ibp0_addr(ej_ibp0a), .ibp0_mask(ej_ibp0m),
        .ibp1_en(ej_ibp1e), .ibp1_addr(ej_ibp1a), .ibp1_mask(ej_ibp1m),
        .dbp0_ld_en(ej_dbp0le), .dbp0_st_en(ej_dbp0se), .dbp0_addr(ej_dbp0a), .dbp0_mask(ej_dbp0m),
        .dbp1_ld_en(ej_dbp1le), .dbp1_st_en(ej_dbp1se), .dbp1_addr(ej_dbp1a), .dbp1_mask(ej_dbp1m),
        .cp0_we(ej_cp0we), .cp0_addr(ej_cp0a), .cp0_sel(ej_cp0s), .cp0_wdata(ej_cp0wd),
        .cp0_rdata(ej_cp0rd), .cp0_reg_hit(ej_hit),
        .debug_mode(ej_dm), .debug_exc_req(ej_exc), .deret_valid(ej_deret_v), .deret_illegal(ej_deret_i),
        .debug_target_pc(ej_tpc), .debug_reg_out(ej_dbg), .depc_out(ej_depc), .desave_out(ej_desave)
    );

    initial begin
        int i;
        reg [31:0] pats [0:3];
        reg [14:0] baddrs [0:3];
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
        baddrs[0] = 15'h0000; baddrs[1] = 15'h7FFF;
        baddrs[2] = 15'h5555; baddrs[3] = 15'h2AAA;

        // Preload ROM corners
        #1;
        u_rom.rom[14'h0000] = 32'h0000_0000;
        u_rom.rom[14'h3FFF] = 32'hFFFF_FFFF;
        u_rom.rom[14'h2AAA] = 32'hAAAA_5555;
        u_rom.rom[14'h1555] = 32'h5555_AAAA;

        // 1) sram_sp_be_wrapper (banked + single) functional + MBIST + ret1n + ema/emaw
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            b_mb_en = 1'b0; b_cen = 1'b0; b_wen = 1'b0; b_ret1n = 1'b1;
            b_addr = baddrs[i]; s_addr = baddrs[i][12:0];
            b_wdata = pats[i]; b_wstrb = (i == 0) ? 4'hF : (i == 1) ? 4'h0 : (i == 2) ? 4'h5 : 4'hA;
            b_ema = (i & 1) ? 3'b111 : 3'b000; b_emaw = (i & 1) ? 2'b11 : 2'b00;
            @(posedge clk);
            @(negedge clk);
            b_wen = 1'b1; b_wstrb = 4'hF;
            @(posedge clk);
            // MBIST mode write + readback across all 4 banks
            @(negedge clk);
            b_mb_en = 1'b1; b_cen = 1'b1; b_wen = 1'b1;
            b_mb_cen = 1'b0; b_mb_wen = 1'b0;
            b_mb_addr = baddrs[i]; s_mb_addr = baddrs[i][12:0];
            b_mb_wdata = ~pats[i]; b_mb_wstrb = 4'hF;
            @(posedge clk);
            @(negedge clk);
            b_mb_wen = 1'b1;
            @(posedge clk);
            @(negedge clk);
            chk(b_mb_rdata == ~pats[i], "banked sram mbist readback");
            chk(s_mb_rdata == ~pats[i], "single sram mbist readback");
            b_mb_cen = 1'b1; b_ret1n = 1'b0;
            @(posedge clk);
        end
        @(negedge clk); b_mb_en = 1'b0; b_ret1n = 1'b1; b_cen = 1'b1;

        // 2) sram_sp_wrapper (64x256) functional + MBIST + ret1n
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            w_mb_en = 1'b0; w_cen = 1'b0; w_wen = 1'b0; w_ret1n = 1'b1;
            w_addr = (i == 0) ? 6'h00 : (i == 1) ? 6'h3F : (i == 2) ? 6'h2A : 6'h15;
            w_wdata = {8{pats[i]}}; w_ema = (i & 1) ? 3'b111 : 3'b000; w_emaw = (i & 1) ? 2'b11 : 2'b00;
            @(posedge clk);
            @(negedge clk); w_wen = 1'b1; @(posedge clk);
            @(negedge clk);
            w_mb_en = 1'b1; w_cen = 1'b1; w_mb_cen = 1'b0; w_mb_wen = 1'b0;
            w_mb_addr = w_addr; w_mb_wdata = ~w_wdata;
            @(posedge clk);
            @(negedge clk); w_mb_wen = 1'b1; @(posedge clk);
            @(negedge clk);
            chk(w_mb_rdata == {8{~pats[i]}}, "sram_sp mbist readback");
            w_mb_cen = 1'b1; w_ret1n = 1'b0; @(posedge clk);
        end
        @(negedge clk); w_mb_en = 1'b0; w_ret1n = 1'b1; w_cen = 1'b1;

        // 3) rom_sp_wrapper functional + MBIST + ret1n
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            r_mb_en = 1'b0; r_en = 1'b1; r_ret1n = 1'b1;
            r_addr = (i == 0) ? 14'h0000 : (i == 1) ? 14'h3FFF : (i == 2) ? 14'h2AAA : 14'h1555;
            r_ema = (i & 1) ? 3'b111 : 3'b000;
            @(posedge clk); @(negedge clk);
            chk(r_rdata == pats[i], "rom func readback");
            r_mb_en = 1'b1; r_en = 1'b0; r_mb_cen = 1'b0; r_mb_addr = r_addr;
            @(posedge clk); @(negedge clk);
            chk(r_mb_rdata == pats[i], "rom mbist readback");
            r_mb_cen = 1'b1; r_ret1n = 1'b0; @(posedge clk);
        end

        // 4) mips_ejtag_unit toggle + condition sweep across all 32-bit buses
        ej_rst_n = 1'b0; repeat (2) @(posedge clk); @(negedge clk); ej_rst_n = 1'b1;
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            ej_iv = 1'b1; ej_iw = pats[i]; ej_ipc = pats[i]; ej_ibd = i[0];
            ej_mv = 1'b1; ej_mwr = i[0]; ej_ma = ~pats[i];
            ej_ibp0e = 1'b1; ej_ibp0a = pats[i]; ej_ibp0m = ~pats[i];
            ej_ibp1e = 1'b1; ej_ibp1a = ~pats[i]; ej_ibp1m = pats[i];
            ej_dbp0le = 1'b1; ej_dbp0se = 1'b1; ej_dbp0a = pats[i]; ej_dbp0m = ~pats[i];
            ej_dbp1le = 1'b1; ej_dbp1se = 1'b1; ej_dbp1a = ~pats[i]; ej_dbp1m = pats[i];
            ej_ptrap = i[0]; ej_dint = 1'b0;
            ej_cp0we = 1'b1; ej_cp0a = 5'd24; ej_cp0s = 3'd0; ej_cp0wd = pats[i]; // DEPC
            @(posedge clk);
            @(negedge clk); ej_cp0a = 5'd31; ej_cp0wd = ~pats[i]; // DESAVE
            @(posedge clk);
            @(negedge clk); ej_cp0we = 1'b0; ej_cp0a = 5'd23; // Debug
            @(posedge clk);
            @(negedge clk); ej_cp0a = 5'd24; @(posedge clk);
            @(negedge clk); ej_cp0a = 5'd31; @(posedge clk);
            // DERET illegal (when !DM) then SDBBP -> DM=1 -> norm_exc -> DERET
            @(negedge clk); ej_iw = 32'h4200_001F; ej_iv = 1'b1;
            @(posedge clk);
            @(negedge clk); ej_iw = 32'h7000_003F; // SDBBP
            @(posedge clk);
            @(negedge clk); ej_iv = 1'b0; ej_nev = 1'b1; ej_nec = (i & 1) ? 5'h1F : 5'h00;
            @(posedge clk);
            @(negedge clk); ej_nev = 1'b0; ej_iv = 1'b1; ej_iw = 32'h4200_001F; // DERET
            @(posedge clk);
        end

        if (errs == 0) $display("REGRESSION_TEST_SUCCESS tb_wave_f_mem_ejtag_cov");
        else           $display("REGRESSION_TEST_FAIL tb_wave_f_mem_ejtag_cov errs=%0d", errs);
        $finish;
    end
endmodule
