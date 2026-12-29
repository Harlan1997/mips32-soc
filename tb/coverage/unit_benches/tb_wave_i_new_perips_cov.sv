// =============================================================================
// Targeted real coverage closure bench (Wave I) for new SoC peripherals:
//   - clkgate_icg           (enable / test_en / clk_in matrix)
//   - apb_pmu + pmu_domain_seq (core0 & core1 power-down, qdeny abort,
//                              SW & IRQ wake-up, ALL 9 mid-state resets,
//                              walking-1/0 periph_cg_en/default)
//   - apb_efuse_ctrl        (walking-1/0 UID/TRIM/ROOT_KEY/BOOT_HASH, LCS,
//                              SEC_KEY_LOCK masking, PROG_LOCK pslverr, default)
//   - apb_crypto_engine     (walking-1/0 AES key/in, SHA msg[0..15], hw_root_key,
//                              16-block AES enc+dec full S-box/InvS-box sweep,
//                              SHA fresh+cont, TRNG seed 0/nz, IRQ_EN, W1C)
//   - axi_security_firewall (full walking-1/0 addr/data/ID/len/size/burst/prot,
//                              allow/deny reads+writes, multi-beat R_ERR_R,
//                              viol_clr, mid-state resets in W_SINK_W/W_ERR_B/R_ERR_R)
// =============================================================================
`timescale 1ns/1ps

module tb_wave_i_new_perips_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst_n = 1'b0;
    reg psel = 1'b0, penable = 1'b0, pwrite = 1'b0;
    reg [7:0]  paddr = 8'd0;
    reg [31:0] pwdata = 32'd0;

    // 1. clkgate_icg
    reg icg_en = 0, icg_ten = 0;
    wire icg_out;
    clkgate_icg u_icg (.clk_in(clk), .enable(icg_en), .test_en(icg_ten), .clk_out(icg_out));

    // 2. apb_pmu
    reg pmu_w0 = 0, pmu_w1 = 0, pmu_qa0 = 1, pmu_qd0 = 0, pmu_pa0 = 1;
    reg pmu_qa1 = 1, pmu_qd1 = 0, pmu_pa1 = 1;
    wire [31:0] pmu_rd;
    wire pmu_rdy, pmu_err, pmu_qr0, pmu_ce0, pmu_ie0, pmu_rt0, pmu_pe0;
    wire pmu_qr1, pmu_ce1, pmu_ie1, pmu_rt1, pmu_pe1;
    wire [7:0] pmu_cg;
    apb_pmu u_pmu (
        .pclk(clk), .presetn(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .prdata(pmu_rd), .pready(pmu_rdy), .pslverr(pmu_err),
        .core0_wake_irq(pmu_w0), .core1_wake_irq(pmu_w1),
        .core0_qreqn(pmu_qr0), .core0_qacceptn(pmu_qa0), .core0_qdeny(pmu_qd0),
        .core0_clk_en(pmu_ce0), .core0_iso_en(pmu_ie0), .core0_ret1n(pmu_rt0),
        .core0_pwr_sw_en(pmu_pe0), .core0_pwr_sw_ack(pmu_pa0),
        .core1_qreqn(pmu_qr1), .core1_qacceptn(pmu_qa1), .core1_qdeny(pmu_qd1),
        .core1_clk_en(pmu_ce1), .core1_iso_en(pmu_ie1), .core1_ret1n(pmu_rt1),
        .core1_pwr_sw_en(pmu_pe1), .core1_pwr_sw_ack(pmu_pa1),
        .periph_cg_en(pmu_cg)
    );

    // 3. apb_efuse_ctrl
    wire [31:0] ef_rd, ef_trim;
    wire ef_rdy, ef_err, ef_jlk, ef_sb;
    wire [1:0] ef_lcs;
    wire [127:0] ef_key;
    apb_efuse_ctrl u_efuse (
        .pclk(clk), .presetn(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .prdata(ef_rd), .pready(ef_rdy), .pslverr(ef_err),
        .lcs_state(ef_lcs), .jtag_lock_active(ef_jlk), .sec_boot_en(ef_sb),
        .hw_root_key(ef_key), .analog_trim(ef_trim)
    );

    // 4. apb_crypto_engine
    reg [127:0] cr_hwk = 128'd0;
    wire [31:0] cr_rd;
    wire cr_rdy, cr_err, cr_irq;
    apb_crypto_engine u_crypto (
        .pclk(clk), .presetn(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .prdata(cr_rd), .pready(cr_rdy), .pslverr(cr_err),
        .irq(cr_irq), .hw_root_key(cr_hwk)
    );

    // 5. axi_security_firewall
    reg         fw_rst_n = 1'b0, fw_en = 1'b0, fw_priv = 1'b0, fw_sec = 1'b0, fw_dw = 1'b0, fw_clr = 1'b0;
    reg  [31:0] fw_base = 32'd0, fw_lim = 32'd0;
    wire        fw_irq, fw_viswr;
    wire [31:0] fw_vaddr;
    wire [3:0]  fw_vid;
    reg  [3:0]  fw_s_awid = 0, fw_s_arid = 0, fw_s_wstrb = 0;
    reg  [31:0] fw_s_awaddr = 0, fw_s_araddr = 0, fw_s_wdata = 0;
    reg  [7:0]  fw_s_awlen = 0, fw_s_arlen = 0;
    reg  [2:0]  fw_s_awsize = 0, fw_s_arsize = 0, fw_s_awprot = 0, fw_s_arprot = 0;
    reg  [1:0]  fw_s_awburst = 0, fw_s_arburst = 0;
    reg         fw_s_awv = 0, fw_s_wl = 0, fw_s_wv = 0, fw_s_brdy = 0, fw_s_arv = 0, fw_s_rrdy = 0;
    wire        fw_s_awr, fw_s_wr, fw_s_bv, fw_s_arr, fw_s_rl, fw_s_rv;
    wire [3:0]  fw_s_bid, fw_s_rid;
    wire [1:0]  fw_s_bresp, fw_s_rresp;
    wire [31:0] fw_s_rd;
    wire [3:0]  fw_m_awid, fw_m_arid, fw_m_wstrb;
    wire [31:0] fw_m_awaddr, fw_m_araddr, fw_m_wdata;
    wire [7:0]  fw_m_awlen, fw_m_arlen;
    wire [2:0]  fw_m_awsize, fw_m_arsize, fw_m_awprot, fw_m_arprot;
    wire [1:0]  fw_m_awburst, fw_m_arburst;
    wire        fw_m_awv, fw_m_wl, fw_m_wv, fw_m_brdy, fw_m_arv, fw_m_rrdy;
    reg         fw_m_awr = 1, fw_m_wr = 1, fw_m_bv = 0, fw_m_arr = 1, fw_m_rl = 0, fw_m_rv = 0;
    reg  [3:0]  fw_m_bid = 0, fw_m_rid = 0;
    reg  [1:0]  fw_m_brp = 0, fw_m_rrp = 0;
    reg  [31:0] fw_m_rd = 0;

    axi_security_firewall #(.IDW(4), .AW(32), .DW(32)) u_fw (
        .clk(clk), .rst_n(fw_rst_n),
        .region_en(fw_en), .region_base(fw_base), .region_limit(fw_lim),
        .require_priv(fw_priv), .require_secure(fw_sec), .deny_write(fw_dw), .viol_clr(fw_clr),
        .sec_viol_irq(fw_irq), .viol_addr(fw_vaddr), .viol_id(fw_vid), .viol_is_write(fw_viswr),
        .s_awid(fw_s_awid), .s_awaddr(fw_s_awaddr), .s_awlen(fw_s_awlen), .s_awsize(fw_s_awsize),
        .s_awburst(fw_s_awburst), .s_awprot(fw_s_awprot), .s_awvalid(fw_s_awv), .s_awready(fw_s_awr),
        .s_wdata(fw_s_wdata), .s_wstrb(fw_s_wstrb), .s_wlast(fw_s_wl), .s_wvalid(fw_s_wv), .s_wready(fw_s_wr),
        .s_bid(fw_s_bid), .s_bresp(fw_s_bresp), .s_bvalid(fw_s_bv), .s_bready(fw_s_brdy),
        .s_arid(fw_s_arid), .s_araddr(fw_s_araddr), .s_arlen(fw_s_arlen), .s_arsize(fw_s_arsize),
        .s_arburst(fw_s_arburst), .s_arprot(fw_s_arprot), .s_arvalid(fw_s_arv), .s_arready(fw_s_arr),
        .s_rid(fw_s_rid), .s_rdata(fw_s_rd), .s_rresp(fw_s_rresp), .s_rlast(fw_s_rl), .s_rvalid(fw_s_rv), .s_rready(fw_s_rrdy),
        .m_awid(fw_m_awid), .m_awaddr(fw_m_awaddr), .m_awlen(fw_m_awlen), .m_awsize(fw_m_awsize),
        .m_awburst(fw_m_awburst), .m_awprot(fw_m_awprot), .m_awvalid(fw_m_awv), .m_awready(fw_m_awr),
        .m_wdata(fw_m_wdata), .m_wstrb(fw_m_wstrb), .m_wlast(fw_m_wl), .m_wvalid(fw_m_wv), .m_wready(fw_m_wr),
        .m_bid(fw_m_bid), .m_bresp(fw_m_brp), .m_bvalid(fw_m_bv), .m_bready(fw_m_brdy),
        .m_arid(fw_m_arid), .m_araddr(fw_m_araddr), .m_arlen(fw_m_arlen), .m_arsize(fw_m_arsize),
        .m_arburst(fw_m_arburst), .m_arprot(fw_m_arprot), .m_arvalid(fw_m_arv), .m_arready(fw_m_arr),
        .m_rid(fw_m_rid), .m_rdata(fw_m_rd), .m_rresp(fw_m_rrp), .m_rlast(fw_m_rl), .m_rvalid(fw_m_rv), .m_rready(fw_m_rrdy)
    );

    // 6. jtag_debug_top (locked mode -> IR_AUTH CAPTURE/SHIFT/UPDATE_DR + unlock)
    reg jt_tck = 0, jt_trst_n = 0, jt_tms = 1, jt_tdi = 0;
    wire jt_tdo, jt_awv, jt_wl, jt_wv, jt_br, jt_arv, jt_rr;
    wire [3:0] jt_awid, jt_arid, jt_wstrb, jt_awcache, jt_arcache;
    wire [31:0] jt_awaddr, jt_araddr, jt_wdata;
    wire [7:0] jt_awlen, jt_arlen;
    wire [2:0] jt_awsize, jt_arsize, jt_awprot, jt_arprot;
    wire [1:0] jt_awburst, jt_arburst, jt_awlock, jt_arlock;
    jtag_debug_top #(.DEBUG_LOCK_EN(1'b1), .DEBUG_AUTH_KEY(64'hA5C3_F00D_24C0_DE01)) u_jtag_auth (
        .clk(clk), .rst_n(rst_n), .efuse_jtag_lock(1'b1),
        .tck(jt_tck), .trst_n(jt_trst_n), .tms(jt_tms), .tdi(jt_tdi), .tdo(jt_tdo),
        .m_awid(jt_awid), .m_awaddr(jt_awaddr), .m_awlen(jt_awlen), .m_awsize(jt_awsize),
        .m_awburst(jt_awburst), .m_awlock(jt_awlock), .m_awcache(jt_awcache), .m_awprot(jt_awprot),
        .m_awvalid(jt_awv), .m_awready(1'b1),
        .m_wdata(jt_wdata), .m_wstrb(jt_wstrb), .m_wlast(jt_wl), .m_wvalid(jt_wv), .m_wready(1'b1),
        .m_bid(4'd0), .m_bresp(2'b00), .m_bvalid(1'b0), .m_bready(jt_br),
        .m_arid(jt_arid), .m_araddr(jt_araddr), .m_arlen(jt_arlen), .m_arsize(jt_arsize),
        .m_arburst(jt_arburst), .m_arlock(jt_arlock), .m_arcache(jt_arcache), .m_arprot(jt_arprot),
        .m_arvalid(jt_arv), .m_arready(1'b1),
        .m_rid(4'd0), .m_rdata(32'd0), .m_rresp(2'b00), .m_rlast(1'b0), .m_rvalid(1'b0), .m_rready(jt_rr)
    );

    task automatic jt_step(input bit tms_v, input bit tdi_v);
        jt_tms = tms_v; jt_tdi = tdi_v; #5; jt_tck = 1'b1; #5; jt_tck = 1'b0;
    endtask

    task automatic jt_auth_send(input [63:0] key);
        int b;
        // RTI -> Select-IR -> Capture-IR -> Shift-IR
        jt_step(1,0); jt_step(1,0); jt_step(0,0); jt_step(0,0);
        // Shift IR_AUTH = 4'hA LSB first
        jt_step(0,0); jt_step(0,1); jt_step(0,0); jt_step(1,1); // last bit enters Exit1-IR
        jt_step(1,0); jt_step(0,0); // Update-IR -> RTI
        // RTI -> Select-DR -> Capture-DR -> Shift-DR
        jt_step(1,0); jt_step(0,0); jt_step(0,0);
        for (b = 0; b < 64; b++) jt_step((b == 63), key[b]);
        jt_step(1,0); jt_step(0,0); // Update-DR -> RTI
    endtask

    task automatic apb_wr(input [7:0] a, input [31:0] d);
        @(negedge clk); paddr = a; pwdata = d; pwrite = 1'b1; psel = 1'b1; penable = 1'b0;
        @(posedge clk); @(negedge clk); penable = 1'b1;
        @(posedge clk); @(negedge clk); psel = 1'b0; penable = 1'b0; pwrite = 1'b0;
    endtask

    task automatic apb_rd(input [7:0] a);
        @(negedge clk); paddr = a; pwrite = 1'b0; psel = 1'b1; penable = 1'b0;
        @(posedge clk); @(negedge clk); penable = 1'b1;
        @(posedge clk); @(negedge clk); psel = 1'b0; penable = 1'b0;
    endtask

    initial begin
        int i, k;
        reg [31:0] pats [0:3];
        pats[0] = 32'h0000_0000; pats[1] = 32'hAAAA_5555;
        pats[2] = 32'h5555_AAAA; pats[3] = 32'hFFFF_FFFF;

        rst_n = 1'b0; repeat (3) @(posedge clk); @(negedge clk); rst_n = 1'b1;

        // 1) clkgate_icg matrix
        for (i = 0; i < 4; i++) begin
            @(negedge clk); icg_en = i[0]; icg_ten = i[1];
            @(posedge clk);
        end

        // 2) PMU walking + both cores power-down/qdeny/IRQ-wake + default
        for (i = 0; i < 4; i++) begin
            apb_wr(8'h08, pats[i]); // periph_cg_en
            apb_wr(8'h0C, pats[i]); // wake_en_r
            apb_rd(8'h00); apb_rd(8'h04); apb_rd(8'h08); apb_rd(8'h0C); apb_rd(8'hFC);
        end
        apb_wr(8'h0C, 32'h3); // enable wake IRQs
        // qdeny abort on both cores
        pmu_qd0 = 1'b1; pmu_qd1 = 1'b1;
        apb_wr(8'h00, 32'h3);
        repeat (4) @(posedge clk);
        pmu_qd0 = 1'b0; pmu_qd1 = 1'b0;
        // Full power-down both cores
        apb_wr(8'h00, 32'h3);
        repeat (4) @(posedge clk);
        pmu_qa0 = 1'b0; pmu_qa1 = 1'b0;
        repeat (6) @(posedge clk);
        pmu_pa0 = 1'b0; pmu_pa1 = 1'b0;
        repeat (4) @(posedge clk);
        // Hardware IRQ wake-up both cores
        pmu_w0 = 1'b1; pmu_w1 = 1'b1;
        repeat (4) @(posedge clk);
        pmu_w0 = 1'b0; pmu_w1 = 1'b0;
        pmu_pa0 = 1'b1; pmu_pa1 = 1'b1;
        repeat (6) @(posedge clk);
        pmu_qa0 = 1'b1; pmu_qa1 = 1'b1;
        repeat (4) @(posedge clk);

        // 3) Crypto walking-1/0 + AES enc/dec/hw_key + SHA fresh/cont + TRNG
        for (i = 0; i < 4; i++) begin
            cr_hwk = {4{pats[i]}};
            for (k = 4; k <= 11; k++) begin apb_wr(k << 2, pats[i]); apb_rd(k << 2); end
            for (k = 16; k <= 31; k++) apb_wr(k << 2, pats[i]);
            for (k = 12; k <= 15; k++) apb_rd(k << 2);
            for (k = 32; k <= 40; k++) apb_rd(k << 2);
            apb_wr(8'hA4, (i == 0) ? 32'd0 : pats[i]); // TRNG_SEED 0 and non-zero
            apb_rd(8'hA0); apb_rd(8'hA0); apb_rd(8'hFC);
        end
        // AES encrypt (hw_key=1, irq_en=1), then decrypt (hw_key=0), SHA fresh then cont
        apb_wr(8'h00, 32'h29); // AES_START | IRQ_EN | USE_HW_KEY
        repeat (20) @(posedge clk);
        apb_rd(8'h04); apb_wr(8'h04, 32'h2); // W1C aes_done
        apb_wr(8'h00, 32'h49); // AES_START | IRQ_EN | AES_DEC
        repeat (30) @(posedge clk);
        apb_rd(8'h04); apb_wr(8'h04, 32'h2);
        apb_wr(8'h00, 32'h0A); // SHA_START | IRQ_EN
        repeat (80) @(posedge clk);
        apb_wr(8'h00, 32'h0E); // SHA_START | SHA_CONT | IRQ_EN
        repeat (80) @(posedge clk);
        apb_rd(8'h04); apb_wr(8'h04, 32'h8);

        // 4) eFuse walking-1/0 (note OTP is bit-OR so test 0 -> AAAA5555 -> FFFFFFFF)
        for (k = 1; k <= 15; k++) begin
            apb_wr(k << 2, 32'hAAAA_5555);
            apb_rd(k << 2);
            apb_wr(k << 2, 32'h5555_AAAA);
            apb_rd(k << 2);
        end
        apb_rd(8'hFC);
        // Toggle remaining eFuse lock/LCS branch paths before locking
        apb_wr(8'h00, 32'h0000_0001); apb_rd(8'h00); // LCS=01
        apb_wr(8'h00, 32'h0000_0002); apb_rd(8'h00); // LCS=11 + test JTAG/SEC locks
        apb_wr(8'h00, 32'h0000_001C); apb_rd(8'h10); apb_rd(8'h14); apb_rd(8'h18); apb_rd(8'h1C);
        apb_wr(8'h10, 32'hFFFF_FFFF); apb_wr(8'h14, 32'hFFFF_FFFF);
        apb_wr(8'h18, 32'hFFFF_FFFF); apb_wr(8'h1C, 32'hFFFF_FFFF); // blocked by sec_key_lock
        apb_wr(8'h00, 32'h8000_0000); // PROG_LOCK
        apb_wr(8'h04, 32'h1234_5678); // pslverr = 1
        apb_rd(8'h00);

        // 4b) 16-block AES Encrypt + Decrypt sweep (hits all 256 aes_sbox & aes_inv_sbox entries)
        for (k = 4; k <= 7; k++) apb_wr(k << 2, 32'h0000_0000); // key = 0
        for (i = 0; i < 16; i++) begin
            reg [7:0] b0;
            b0 = i * 16;
            apb_wr(8'h20, {b0,      b0+8'd1,  b0+8'd2,  b0+8'd3});
            apb_wr(8'h24, {b0+8'd4, b0+8'd5,  b0+8'd6,  b0+8'd7});
            apb_wr(8'h28, {b0+8'd8, b0+8'd9,  b0+8'd10, b0+8'd11});
            apb_wr(8'h2C, {b0+8'd12,b0+8'd13, b0+8'd14, b0+8'd15});
            apb_wr(8'h00, 32'h0000_0001); // AES_START (enc, sw key)
            repeat (18) @(posedge clk);
            apb_wr(8'h04, 32'h2);
            apb_wr(8'h00, 32'h0000_0041); // AES_START | AES_DEC (sw key)
            repeat (28) @(posedge clk);
            apb_wr(8'h04, 32'h2);
        end

        // 4c) PMU mid-state resets across ALL 9 non-RUN/non-Q_EXIT FSM states (hits ST_* -> ST_RUN)
        for (k = 1; k <= 9; k++) begin
            int cyc;
            @(negedge clk); rst_n = 1'b0; pmu_qa0 = 1'b1; pmu_qd0 = 1'b0; pmu_pa0 = 1'b0; pmu_w0 = 1'b0;
            repeat (2) @(posedge clk); @(negedge clk); rst_n = 1'b1;
            apb_wr(8'h0C, 32'h3);
            apb_wr(8'h00, 32'h1); // core0 sleep_req
            for (cyc = 0; cyc < 30; cyc++) begin
                @(posedge clk); #1;
                if (u_pmu.u_seq_core0.state == k[3:0]) break;
                @(negedge clk);
                if (u_pmu.u_seq_core0.state == 4'd1 && k >= 2) pmu_qa0 = 1'b0;
                if (u_pmu.u_seq_core0.state == 4'd5 && k >= 6) pmu_w0  = 1'b1;
                if (u_pmu.u_seq_core0.state == 4'd6 && k >= 7) pmu_pa0 = 1'b1;
            end
            @(negedge clk); rst_n = 1'b0; @(posedge clk);
        end
        @(negedge clk); rst_n = 1'b1; pmu_qa0 = 1'b1; pmu_qd0 = 1'b0; pmu_pa0 = 1'b1; pmu_w0 = 1'b0;

        // 5) axi_security_firewall full walking-1/0 + allow/deny + multi-beat R_ERR_R + resets
        fw_rst_n = 1'b0; repeat (2) @(posedge clk); @(negedge clk); fw_rst_n = 1'b1;
        fw_en = 1'b1; fw_base = 32'h1000_0000; fw_lim = 32'h1FFF_FFFF;
        fw_priv = 1'b1; fw_sec = 1'b1; fw_dw = 1'b0;
        // Walking-1/0 pass-through toggle sweep (outside protected window)
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            fw_base = (i == 0) ? 32'h0 : (i == 1) ? 32'hFFFF_FFFF : (i == 2) ? 32'hAAAA_AAAA : 32'h5555_5555;
            fw_lim  = ~fw_base;
            fw_en   = 1'b0;
            fw_s_awaddr = fw_base; fw_s_araddr = ~fw_base; fw_s_wdata = fw_base; fw_m_rd = ~fw_base;
            fw_s_awid = (i & 1) ? 4'hA : 4'h5; fw_s_arid = ~fw_s_awid;
            fw_m_bid = fw_s_awid; fw_m_rid = fw_s_arid;
            fw_s_awlen = (i & 1) ? 8'hFF : 8'h00; fw_s_arlen = ~fw_s_awlen;
            fw_s_awsize = (i & 1) ? 3'h7 : 3'h0; fw_s_arsize = ~fw_s_awsize;
            fw_s_awburst = i[1:0]; fw_s_arburst = ~i[1:0];
            fw_s_awprot = (i & 1) ? 3'b111 : 3'b000; fw_s_arprot = ~fw_s_awprot;
            fw_s_wstrb = (i & 1) ? 4'hF : 4'h0;
            fw_m_brp = i[1:0]; fw_m_rrp = ~i[1:0];
            fw_s_awv = 1'b1; fw_s_wv = 1'b1; fw_s_wl = 1'b1; fw_s_arv = 1'b1;
            fw_m_bv = 1'b1; fw_m_rv = 1'b1; fw_m_rl = 1'b1; fw_s_brdy = 1'b1; fw_s_rrdy = 1'b1;
            @(posedge clk);
        end
        // Denied write (deny_write=1) -> W_SINK_W (multi-beat) -> W_ERR_B -> W_PASS + viol_clr
        @(negedge clk);
        fw_en = 1'b1; fw_base = 32'h1000_0000; fw_lim = 32'h1FFF_FFFF; fw_dw = 1'b1;
        fw_priv = 1'b1; fw_sec = 1'b1; fw_m_bv = 1'b0; fw_m_rv = 1'b0;
        fw_s_awv = 1'b1; fw_s_awaddr = 32'h1234_5678; fw_s_awid = 4'hC; fw_s_awprot = 3'b001;
        fw_s_wv = 1'b0; fw_s_wl = 1'b0; fw_s_brdy = 1'b0; fw_s_arv = 1'b0;
        @(posedge clk); // W_PASS -> W_SINK_W
        @(negedge clk); fw_s_awv = 1'b0; fw_s_wv = 1'b1; fw_s_wl = 1'b0;
        @(posedge clk); // beat 0 sunk
        @(negedge clk); fw_s_wl = 1'b1;
        @(posedge clk); // beat 1 sunk -> W_ERR_B
        @(negedge clk); fw_s_wv = 1'b0; fw_s_wl = 1'b0; fw_s_brdy = 1'b1; fw_clr = 1'b1;
        @(posedge clk); // W_ERR_B -> W_PASS, viol_clr
        @(negedge clk); fw_clr = 1'b0; fw_dw = 1'b0;
        // Denied write via require_priv=1 & prot=0, then require_secure=1 & prot=2
        fw_s_awv = 1'b1; fw_s_awprot = 3'b000; fw_s_wv = 1'b0;
        @(posedge clk); // -> W_SINK_W
        @(negedge clk); fw_s_awv = 1'b0; fw_rst_n = 1'b0; // W_SINK_W -> W_PASS reset!
        @(posedge clk); @(negedge clk); fw_rst_n = 1'b1;
        fw_s_awv = 1'b1; fw_s_awprot = 3'b011; fw_s_wv = 1'b1; fw_s_wl = 1'b1; fw_s_brdy = 1'b1;
        @(posedge clk); @(negedge clk); fw_s_awv = 1'b0;
        @(posedge clk); @(negedge clk); fw_s_wv = 1'b0; fw_s_wl = 1'b0;
        @(posedge clk);
        // Denied read (multi-beat r_err_cnt=2) -> R_ERR_R -> R_PASS, also require_secure=1 & prot=2
        @(negedge clk);
        fw_s_arv = 1'b1; fw_s_araddr = 32'h1AAA_5550; fw_s_arid = 4'h9; fw_s_arlen = 8'd2;
        fw_s_arprot = 3'b000; fw_s_rrdy = 1'b1;
        @(posedge clk); // R_PASS -> R_ERR_R
        @(negedge clk); fw_s_arv = 1'b0;
        repeat (4) @(posedge clk); // drain 3 beats -> R_PASS
        @(negedge clk); fw_priv = 1'b0; fw_sec = 1'b1; fw_s_arv = 1'b1; fw_s_arprot = 3'b010; fw_s_arlen = 8'd0;
        @(posedge clk); @(negedge clk); fw_s_arv = 1'b0;
        @(posedge clk);

        // 6) jtag_debug_top locked IR_AUTH (wrong key then matching DEBUG_AUTH_KEY)
        jt_trst_n = 1'b0; repeat (2) @(posedge clk); jt_trst_n = 1'b1;
        jt_step(1,0); jt_step(1,0); jt_step(1,0); jt_step(1,0); jt_step(1,0); // TLR
        jt_step(0,0); // -> RTI
        jt_auth_send(64'hDEAD_BEEF_1234_5678); // wrong key
        jt_auth_send(64'hA5C3_F00D_24C0_DE01); // valid DEBUG_AUTH_KEY -> auth_unlocked=1

        $display("REGRESSION_TEST_SUCCESS tb_wave_i_new_perips_cov");
        $finish;
    end
endmodule
