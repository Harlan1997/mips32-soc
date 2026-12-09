`timescale 1ns/1ps

// =============================================================================
// tb_apb_crypto_engine.sv
// NIST Known-Answer Test (KAT) verification for apb_crypto_engine:
//   - Test 1: NIST FIPS-197 Appendix C.1 AES-128 encryption KAT
//   - Test 2: NIST FIPS-197 Appendix B AES-128 encryption KAT
//   - Test 3: NIST FIPS-180-4 SHA-256 KAT ("abc")
//   - Test 4: NIST FIPS-180-4 SHA-256 KAT (empty string "")
//   - Test 5: TRNG non-repeating entropy & reseed + IRQ assertion/W1C clear
// =============================================================================

module tb_apb_crypto_engine;
    reg         pclk;
    reg         presetn;
    reg         psel, penable, pwrite;
    reg  [7:0]  paddr;
    reg  [31:0] pwdata;
    wire [31:0] prdata;
    wire        pready, pslverr, irq;
    integer     err_cnt;

    initial pclk = 1'b0;
    always #5 pclk = ~pclk;

    apb_crypto_engine u_dut (
        .pclk        (pclk),
        .presetn     (presetn),
        .psel        (psel),
        .penable     (penable),
        .pwrite      (pwrite),
        .paddr       (paddr),
        .pwdata      (pwdata),
        .prdata      (prdata),
        .pready      (pready),
        .pslverr     (pslverr),
        .irq         (irq),
        .hw_root_key (128'h00010203_04050607_08090a0b_0c0d0e0f)
    );

    task automatic apb_write(input [7:0] addr, input [31:0] data);
        begin
            @(negedge pclk);
            psel = 1'b1; penable = 1'b0; pwrite = 1'b1; paddr = addr; pwdata = data;
            @(negedge pclk);
            penable = 1'b1;
            @(negedge pclk);
            psel = 1'b0; penable = 1'b0; pwrite = 1'b0;
        end
    endtask

    task automatic apb_read(input [7:0] addr, output [31:0] data);
        begin
            @(negedge pclk);
            psel = 1'b1; penable = 1'b0; pwrite = 1'b0; paddr = addr;
            @(negedge pclk);
            penable = 1'b1;
            #1;
            data = prdata;
            @(negedge pclk);
            psel = 1'b0; penable = 1'b0;
        end
    endtask

    reg [31:0] r0, r1, r2, r3, r4, r5, r6, r7, st, t0, t1;
    integer i;

    initial begin
        err_cnt = 0;
        presetn = 1'b0;
        psel = 1'b0; penable = 1'b0; pwrite = 1'b0; paddr = 8'd0; pwdata = 32'd0;
        repeat (4) @(posedge pclk);
        presetn = 1'b1;
        repeat (2) @(posedge pclk);

        // ---------------------------------------------------------------------
        // Test 1: NIST FIPS-197 Appendix C.1 AES-128 KAT
        // Key = 00010203 04050607 08090a0b 0c0d0e0f
        // PT  = 00112233 44556677 8899aabb ccddeeff
        // CT  = 69c4e0d8 6a7b0430 d8cdb780 70b4c55a
        // ---------------------------------------------------------------------
        $display("[TEST 1] NIST FIPS-197 Appendix C.1 AES-128 KAT...");
        apb_write(8'h10, 32'h00010203); apb_write(8'h14, 32'h04050607);
        apb_write(8'h18, 32'h08090a0b); apb_write(8'h1c, 32'h0c0d0e0f);
        apb_write(8'h20, 32'h00112233); apb_write(8'h24, 32'h44556677);
        apb_write(8'h28, 32'h8899aabb); apb_write(8'h2c, 32'hccddeeff);
        apb_write(8'h00, 32'h00000009); // IRQ_EN | AES_START
        repeat (14) @(posedge pclk);
        apb_read(8'h04, st);
        if (!st[1] || !irq) begin
            $display("FAIL: AES1 done/irq not asserted st=%h irq=%b", st, irq);
            err_cnt = err_cnt + 1;
        end
        apb_read(8'h30, r0); apb_read(8'h34, r1); apb_read(8'h38, r2); apb_read(8'h3c, r3);
        if ({r0, r1, r2, r3} !== 128'h69c4e0d8_6a7b0430_d8cdb780_70b4c55a) begin
            $display("FAIL: AES C.1 mismatch got=%08h_%08h_%08h_%08h", r0, r1, r2, r3);
            err_cnt = err_cnt + 1;
        end
        apb_write(8'h04, 32'h00000002); // W1C AES_DONE
        @(posedge pclk);
        if (irq !== 1'b0) begin
            $display("FAIL: IRQ did not clear after W1C");
            err_cnt = err_cnt + 1;
        end

        // ---------------------------------------------------------------------
        // Test 2: NIST FIPS-197 Appendix B AES-128 KAT
        // Key = 2b7e1516 28aed2a6 abf71588 09cf4f3c
        // PT  = 3243f6a8 885a308d 313198a2 e0370734
        // CT  = 3925841d 02dc09fb dc118597 196a0b32
        // ---------------------------------------------------------------------
        $display("[TEST 2] NIST FIPS-197 Appendix B AES-128 KAT...");
        apb_write(8'h10, 32'h2b7e1516); apb_write(8'h14, 32'h28aed2a6);
        apb_write(8'h18, 32'habf71588); apb_write(8'h1c, 32'h09cf4f3c);
        apb_write(8'h20, 32'h3243f6a8); apb_write(8'h24, 32'h885a308d);
        apb_write(8'h28, 32'h313198a2); apb_write(8'h2c, 32'he0370734);
        apb_write(8'h00, 32'h00000001); // AES_START
        repeat (14) @(posedge pclk);
        apb_read(8'h30, r0); apb_read(8'h34, r1); apb_read(8'h38, r2); apb_read(8'h3c, r3);
        if ({r0, r1, r2, r3} !== 128'h3925841d_02dc09fb_dc118597_196a0b32) begin
            $display("FAIL: AES App.B mismatch got=%08h_%08h_%08h_%08h", r0, r1, r2, r3);
            err_cnt = err_cnt + 1;
        end

        // ---------------------------------------------------------------------
        // Test 3: NIST FIPS-180-4 SHA-256 KAT ("abc")
        // Padded 512-bit block: 61626380 00...00 00000018
        // Expected: ba7816bf 8f01cfea 414140de 5dae2223 b00361a3 96177a9c b410ff61 f20015ad
        // ---------------------------------------------------------------------
        $display("[TEST 3] NIST FIPS-180-4 SHA-256 KAT (\"abc\")...");
        apb_write(8'h40, 32'h61626380);
        for (i = 1; i < 15; i = i + 1) apb_write(8'h40 + (i[7:0] << 2), 32'd0);
        apb_write(8'h7c, 32'h00000018);
        apb_write(8'h00, 32'h00000002); // SHA_START (fresh IV)
        repeat (70) @(posedge pclk);
        apb_read(8'h80, r0); apb_read(8'h84, r1); apb_read(8'h88, r2); apb_read(8'h8c, r3);
        apb_read(8'h90, r4); apb_read(8'h94, r5); apb_read(8'h98, r6); apb_read(8'h9c, r7);
        if ({r0, r1, r2, r3, r4, r5, r6, r7} !==
            256'hba7816bf_8f01cfea_414140de_5dae2223_b00361a3_96177a9c_b410ff61_f20015ad) begin
            $display("FAIL: SHA-256(\"abc\") mismatch got=%08h_%08h_%08h_%08h_%08h_%08h_%08h_%08h",
                     r0, r1, r2, r3, r4, r5, r6, r7);
            err_cnt = err_cnt + 1;
        end

        // ---------------------------------------------------------------------
        // Test 4: NIST FIPS-180-4 SHA-256 KAT (empty string "")
        // Padded 512-bit block: 80000000 00...00 00000000
        // Expected: e3b0c442 98fc1c14 9afbf4c8 996fb924 27ae41e4 649b934c a495991b 7852b855
        // ---------------------------------------------------------------------
        $display("[TEST 4] NIST FIPS-180-4 SHA-256 KAT (empty string)...");
        apb_write(8'h40, 32'h80000000);
        for (i = 1; i < 16; i = i + 1) apb_write(8'h40 + (i[7:0] << 2), 32'd0);
        apb_write(8'h00, 32'h00000002); // SHA_START
        repeat (70) @(posedge pclk);
        apb_read(8'h80, r0); apb_read(8'h84, r1); apb_read(8'h88, r2); apb_read(8'h8c, r3);
        apb_read(8'h90, r4); apb_read(8'h94, r5); apb_read(8'h98, r6); apb_read(8'h9c, r7);
        if ({r0, r1, r2, r3, r4, r5, r6, r7} !==
            256'he3b0c442_98fc1c14_9afbf4c8_996fb924_27ae41e4_649b934c_a495991b_7852b855) begin
            $display("FAIL: SHA-256(\"\") mismatch got=%08h_%08h_%08h_%08h_%08h_%08h_%08h_%08h",
                     r0, r1, r2, r3, r4, r5, r6, r7);
            err_cnt = err_cnt + 1;
        end

        // ---------------------------------------------------------------------
        // Test 5: TRNG Entropy & Reseed
        // ---------------------------------------------------------------------
        $display("[TEST 5] TRNG whitened entropy reads & reseed...");
        apb_read(8'ha0, t0);
        apb_read(8'ha0, t1);
        if (t0 === t1 || t0 === 32'd0 || t1 === 32'd0) begin
            $display("FAIL: TRNG produced identical/zero words t0=%08h t1=%08h", t0, t1);
            err_cnt = err_cnt + 1;
        end
        apb_write(8'ha4, 32'hCAFE_BABE);
        apb_read(8'ha0, r0);
        if (r0 === t1) begin
            $display("FAIL: TRNG reseed did not perturb entropy state");
            err_cnt = err_cnt + 1;
        end

        // ---------------------------------------------------------------------
        // Test 6: NIST FIPS-197 Appendix C.1 AES-128 Decryption KAT (InvCipher)
        // CT  = 69c4e0d8 6a7b0430 d8cdb780 70b4c55a -> PT = 00112233...ff
        // ---------------------------------------------------------------------
        $display("[TEST 6] NIST FIPS-197 Appendix C.1 AES-128 Decryption (InvCipher)...");
        apb_write(8'h10, 32'h00010203); apb_write(8'h14, 32'h04050607);
        apb_write(8'h18, 32'h08090a0b); apb_write(8'h1c, 32'h0c0d0e0f);
        apb_write(8'h20, 32'h69c4e0d8); apb_write(8'h24, 32'h6a7b0430);
        apb_write(8'h28, 32'hd8cdb780); apb_write(8'h2c, 32'h70b4c55a);
        apb_write(8'h00, 32'h00000041); // AES_DEC | AES_START
        repeat (25) @(posedge pclk);
        apb_read(8'h30, r0); apb_read(8'h34, r1); apb_read(8'h38, r2); apb_read(8'h3c, r3);
        if ({r0, r1, r2, r3} !== 128'h00112233_44556677_8899aabb_ccddeeff) begin
            $display("FAIL: AES C.1 Decrypt mismatch got=%08h_%08h_%08h_%08h", r0, r1, r2, r3);
            err_cnt = err_cnt + 1;
        end

        // ---------------------------------------------------------------------
        // Test 7: Hardware Root Key (USE_HW_KEY=1) Encrypt + Decrypt with zero SW key
        // ---------------------------------------------------------------------
        $display("[TEST 7] Hardware Root Key (USE_HW_KEY=1) Encrypt + Decrypt...");
        apb_write(8'h10, 32'h0); apb_write(8'h14, 32'h0); apb_write(8'h18, 32'h0); apb_write(8'h1c, 32'h0);
        apb_write(8'h20, 32'h00112233); apb_write(8'h24, 32'h44556677);
        apb_write(8'h28, 32'h8899aabb); apb_write(8'h2c, 32'hccddeeff);
        apb_write(8'h00, 32'h00000021); // USE_HW_KEY | AES_START (encrypt)
        repeat (14) @(posedge pclk);
        apb_read(8'h30, r0); apb_read(8'h34, r1); apb_read(8'h38, r2); apb_read(8'h3c, r3);
        if ({r0, r1, r2, r3} !== 128'h69c4e0d8_6a7b0430_d8cdb780_70b4c55a) begin
            $display("FAIL: USE_HW_KEY Encrypt mismatch got=%08h_%08h_%08h_%08h", r0, r1, r2, r3);
            err_cnt = err_cnt + 1;
        end
        apb_write(8'h20, r0); apb_write(8'h24, r1); apb_write(8'h28, r2); apb_write(8'h2c, r3);
        apb_write(8'h00, 32'h00000061); // AES_DEC | USE_HW_KEY | AES_START
        repeat (25) @(posedge pclk);
        apb_read(8'h30, r0); apb_read(8'h34, r1); apb_read(8'h38, r2); apb_read(8'h3c, r3);
        if ({r0, r1, r2, r3} !== 128'h00112233_44556677_8899aabb_ccddeeff) begin
            $display("FAIL: USE_HW_KEY Decrypt mismatch got=%08h_%08h_%08h_%08h", r0, r1, r2, r3);
            err_cnt = err_cnt + 1;
        end

        if (err_cnt == 0) begin
            $display("============================================================");
            $display("PASS: tb_apb_crypto_engine ALL 7 NIST KAT TESTS PASSED (0 errors)");
            $display("============================================================");
            $finish;
        end else begin
            $display("FAIL: tb_apb_crypto_engine FAILED (%0d errors)", err_cnt);
            $fatal(1);
        end
    end
endmodule
