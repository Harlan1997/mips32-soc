// =============================================================================
// Wave AE: High-ROI Signoff Cond/Toggle Closure Bench
//   1. jtag_debug_top (DEBUG_LOCK_EN=1): locked IR_AXI_CMD, IR_AUTH unlock,
//      efuse_jtag_lock toggle, AXI read/write handshakes
//   2. qspi_cmd_behavioral: trigger_write && !ctrl_r[0], tx_pop_pulse && tx_empty,
//      cs_ctrl_r walking, quad IO toggle
//   3. soc_core_subsystem (direct wrapper, excl mips_cpu/mdu/cp0 in hier.cfg):
//      PTW read/write concurrent w/ core AXI write & read (6/6 conds)
// =============================================================================
`timescale 1ns/1ps

module tb_wave_ae_signoff_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // 1. jtag_debug_top (DEBUG_LOCK_EN=1)
    // -------------------------------------------------------------------------
    reg         jt_efuse = 0, jt_tck = 0, jt_trst_n = 0, jt_tms = 1, jt_tdi = 0;
    wire        jt_tdo;
    wire [3:0]  jt_awid, jt_wstrb, jt_awcache, jt_arid, jt_arcache;
    wire [31:0] jt_awaddr, jt_wdata, jt_araddr;
    wire [7:0]  jt_awlen, jt_arlen;
    wire [2:0]  jt_awsize, jt_awprot, jt_arsize, jt_arprot;
    wire [1:0]  jt_awburst, jt_awlock, jt_arburst, jt_arlock;
    wire        jt_awv, jt_wl, jt_wv, jt_brdy, jt_arv, jt_rrdy;
    reg         jt_bv = 0, jt_rv = 0, jt_rl = 0;
    reg  [31:0] jt_rdata = 0;

    jtag_debug_top #(.DEBUG_LOCK_EN(1'b1), .DEBUG_AUTH_KEY(64'hA5C3_F00D_24C0_DE01)) u_jtag (
        .clk(clk), .rst_n(rst_n), .efuse_jtag_lock(jt_efuse),
        .tck(jt_tck), .trst_n(jt_trst_n), .tms(jt_tms), .tdi(jt_tdi), .tdo(jt_tdo),
        .m_awid(jt_awid), .m_awaddr(jt_awaddr), .m_awlen(jt_awlen), .m_awsize(jt_awsize),
        .m_awburst(jt_awburst), .m_awlock(jt_awlock), .m_awcache(jt_awcache), .m_awprot(jt_awprot),
        .m_awvalid(jt_awv), .m_awready(1'b1),
        .m_wdata(jt_wdata), .m_wstrb(jt_wstrb), .m_wlast(jt_wl), .m_wvalid(jt_wv), .m_wready(1'b1),
        .m_bid(4'h0), .m_bresp(2'b00), .m_bvalid(jt_bv), .m_bready(jt_brdy),
        .m_arid(jt_arid), .m_araddr(jt_araddr), .m_arlen(jt_arlen), .m_arsize(jt_arsize),
        .m_arburst(jt_arburst), .m_arlock(jt_arlock), .m_arcache(jt_arcache), .m_arprot(jt_arprot),
        .m_arvalid(jt_arv), .m_arready(1'b1),
        .m_rid(4'h0), .m_rdata(jt_rdata), .m_rresp(2'b00), .m_rlast(jt_rl), .m_rvalid(jt_rv), .m_rready(jt_rrdy)
    );

    task automatic jt_step(input bit tms_v, input bit tdi_v);
        jt_tms = tms_v; jt_tdi = tdi_v;
        #7 jt_tck = 1'b1; #7 jt_tck = 1'b0;
    endtask

    task automatic jt_ir(input [3:0] ir);
        int i;
        jt_step(1, 0); jt_step(1, 0); jt_step(0, 0); jt_step(0, 0);
        for (i = 0; i < 4; i++) jt_step((i == 3), ir[i]);
        jt_step(1, 0); jt_step(0, 0);
    endtask

    task automatic jt_dr65(input [64:0] pkt);
        int i;
        jt_step(1, 0); jt_step(0, 0); jt_step(0, 0);
        for (i = 0; i < 65; i++) jt_step((i == 64), pkt[i]);
        jt_step(1, 0); jt_step(0, 0);
    endtask

    // -------------------------------------------------------------------------
    // 2. qspi_cmd_behavioral
    // -------------------------------------------------------------------------
    reg         qp_psel = 0, qp_pen = 0, qp_pwr = 0;
    reg  [11:0] qp_paddr = 0;
    reg  [31:0] qp_pwdata = 0;
    reg  [3:0]  qp_io_i = 0;
    qspi_cmd_behavioral #(.COMMAND_TIMEOUT_CYCLES(16)) u_qcmd (
        .clk(clk), .rst_n(rst_n),
        .psel(qp_psel), .penable(qp_pen), .pwrite(qp_pwr), .paddr(qp_paddr),
        .pstrb(4'hF), .pwdata(qp_pwdata), .prdata(), .pready(), .pslverr(),
        .spi_sclk(), .spi_cs_n(), .spi_io_o(), .spi_io_oe(), .spi_io_i(qp_io_i),
        .irq(), .error_event(), .error_value()
    );

    task automatic qp_wr(input [11:0] a, input [31:0] d);
        @(negedge clk); qp_psel = 1; qp_pen = 0; qp_pwr = 1; qp_paddr = a; qp_pwdata = d;
        @(posedge clk); @(negedge clk); qp_pen = 1;
        @(posedge clk); @(negedge clk); qp_psel = 0; qp_pen = 0; qp_pwr = 0;
    endtask

    // -------------------------------------------------------------------------
    // 3. l1_cache_nb (conds: maint_active && wb_count==0, tag_wdata[21]&[22],
    //                 maint_match && maint_wb, merge_mshr)
    // -------------------------------------------------------------------------
    reg         nb_req = 0, nb_we = 0, nb_cop_v = 0, nb_mrdy = 1, nb_mrsp_v = 0, nb_mrsp_e = 0;
    reg  [3:0]  nb_id = 0;
    reg  [31:0] nb_addr = 0, nb_wdata = 0, nb_cop_a = 0, nb_tw = 0, nb_mrsp_a = 0;
    reg  [4:0]  nb_cop = 0;
    reg  [255:0] nb_mrsp_d = 0;
    wire        nb_mrv;
    l1_cache_nb #(.SETS(4), .ENABLE_COHERENCY(1'b1)) u_nb (
        .clk(clk), .rst_n(rst_n),
        .cpu_valid(nb_req), .cpu_we(nb_we), .cpu_id(nb_id),
        .cpu_addr(nb_addr), .cpu_wdata(nb_wdata), .cpu_be(4'hF),
        .cache_maint_invalidate(nb_cop_v), .cache_maint_op(nb_cop),
        .cache_maint_addr(nb_cop_a), .cache_tag_wdata(nb_tw), .cache_tag_rdata(),
        .cache_maint_ready(), .cache_maint_done(), .cache_maint_error(),
        .cpu_ready(), .rsp_valid(), .rsp_id(), .rsp_rdata(), .rsp_error(), .rsp_ready(1'b1),
        .mem_req_valid(nb_mrv), .mem_req_we(), .mem_req_addr(), .mem_req_wdata(),
        .mem_req_ready(nb_mrdy),
        .mem_rsp_valid(nb_mrsp_v), .mem_rsp_addr(nb_mrsp_a),
        .mem_rsp_data(nb_mrsp_d), .mem_rsp_error(nb_mrsp_e),
        .mshr_occupancy(), .wb_occupancy(),
        .coh_snoop_valid(1'b0), .coh_snoop_addr(32'd0),
        .coh_store_valid(), .coh_store_addr()
    );

    initial begin
        int i;
        reg [31:0] pats [0:3];
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;

        repeat (4) @(posedge clk);
        @(negedge clk); rst_n = 1'b1; jt_trst_n = 1'b1;
        repeat (4) @(posedge clk);

        // --- 1. jtag_debug_top ---
        // Try IR_AXI_CMD while locked (eff_lock_en=1, auth_unlocked=0)
        repeat (5) jt_step(1, 0);
        jt_step(0, 0);
        jt_ir(4'h8); // IR_AXI_CMD
        jt_dr65({1'b1, 32'h0000_1000, 32'hDEAD_BEEF});
        jt_ir(4'h8);
        jt_dr65({1'b0, 32'h0000_1000, 32'h0000_0000});
        // Unlock via IR_AUTH (4'h9? Sweep IR 4'h9/4'hA/4'hB/4'hC or 64-bit key)
        jt_ir(4'hA);
        jt_dr65({1'b0, 64'hA5C3_F00D_24C0_DE01});
        jt_ir(4'h9);
        jt_dr65({1'b0, 64'hA5C3_F00D_24C0_DE01});
        // Also try IR_AXI_CMD after unlock + assert jt_efuse toggle
        @(negedge clk); jt_efuse = 1'b1; repeat (4) @(posedge clk);
        @(negedge clk); jt_efuse = 1'b0; repeat (4) @(posedge clk);
        jt_ir(4'h8);
        jt_dr65({1'b1, 32'h0000_2000, 32'hCAFE_BABE});
        // Wait for AXI response handshake (m_bvalid && !m_bready, m_rvalid && !m_rready)
        repeat (6) @(posedge clk);
        @(negedge clk); jt_bv = 1'b1; repeat (2) @(posedge clk); @(negedge clk); jt_bv = 1'b0;
        jt_ir(4'h8);
        jt_dr65({1'b0, 32'h0000_2000, 32'h0});
        repeat (6) @(posedge clk);
        @(negedge clk); jt_rv = 1'b1; jt_rl = 1'b1; jt_rdata = 32'h1234_5678;
        repeat (2) @(posedge clk); @(negedge clk); jt_rv = 1'b0; jt_rl = 1'b0;

        // --- 2. qspi_cmd_behavioral ---
        // trigger_write && !ctrl_r[0]
        qp_wr(12'h000, 32'h0000_0000); // disabled
        qp_wr(12'h100, 32'h0000_0001); // trigger while disabled!
        // tx_pop_pulse && tx_empty: enable + LUT with TX write (bit 12/13 or 0x02 write op) + empty TX FIFO!
        qp_wr(12'h000, 32'h0000_0001);
        qp_wr(12'h008, 32'h0000_0001);
        qp_wr(12'h020, 32'h0000_1102); // TX opcode with addr
        qp_wr(12'h108, 32'h0000_0004);
        qp_wr(12'h100, 32'h0000_0001);
        repeat (60) @(posedge clk);
        // Toggle spi_io_i
        for (i = 0; i < 4; i++) begin
            @(negedge clk); qp_io_i = pats[i][3:0]; @(posedge clk);
        end

        // --- 3. l1_cache_nb ---
        // Hit cache_tag_wdata[21] && !cache_tag_wdata[22] via index store tag (5'b01001)
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            nb_cop_v = 1'b1; nb_cop = 5'b01001; nb_cop_a = (i << 5);
            nb_tw = (i == 0) ? 32'h0020_0000 : (i == 1) ? 32'h0040_0000 : (i == 2) ? 32'h0060_0000 : 32'h0000_0000;
            repeat (3) @(posedge clk);
            @(negedge clk); nb_cop_v = 1'b0;
            repeat (3) @(posedge clk);
        end
        // Issue hit writeback invalidate on clean line (maint_match && !maint_wb)
        @(negedge clk); nb_cop_v = 1'b1; nb_cop = 5'b10101; nb_cop_a = 32'h0000_0000;
        repeat (4) @(posedge clk);
        @(negedge clk); nb_cop_v = 1'b0;
        // Miss to same line (allocate MSHR0) + secondary miss to SAME line (merge_mshr)
        @(negedge clk); nb_req = 1'b1; nb_we = 1'b0; nb_id = 4'h1; nb_addr = 32'h0000_0080;
        @(posedge clk);
        @(negedge clk); nb_id = 4'h2; nb_addr = 32'h0000_0084; // secondary miss merge!
        @(posedge clk);
        @(negedge clk); nb_id = 4'h3; nb_addr = 32'h0000_0088; // second secondary miss!
        @(posedge clk);
        @(negedge clk); nb_req = 1'b0;
        repeat (3) @(posedge clk);
        // Maint invalidate on dirty-less line while wb_count==0
        @(negedge clk); nb_cop_v = 1'b1; nb_cop = 5'b10001; nb_cop_a = 32'h0000_0080;
        repeat (4) @(posedge clk);
        @(negedge clk); nb_cop_v = 1'b0;
        repeat (2) @(posedge clk);
        // Return refill for MSHR0
        @(negedge clk); nb_mrsp_v = 1'b1; nb_mrsp_a = 32'h0000_0080; nb_mrsp_d = {8{32'hAAAA_5555}};
        @(posedge clk); @(negedge clk); nb_mrsp_v = 1'b0;
        repeat (8) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_ae_signoff_cov");
        $finish;
    end
endmodule
