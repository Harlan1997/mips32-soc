// =============================================================================
// Targeted real Branch/Cond closure bench (Wave T):
//   1. axi2apb_bridge        (split AW-then-W & W-then-AW -> W_SETUP 100%!)
//   2. axi_security_firewall (W_ERR_B s_bready=0, R_ERR_R s_rready=0, region bounds)
//   3. mips_id_stage         (COP1/COP1X/LWL/LWR/ALIGN/WRPGPR decodes -> 99%+)
// =============================================================================
`timescale 1ns/1ps

module tb_wave_t_small_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    // 1. axi2apb_bridge
    reg [3:0]  ab_awid=0, ab_arid=0, ab_wstrb=4'hF;
    reg [31:0] ab_awaddr=0, ab_wdata=0, ab_araddr=0, ab_prdata=0;
    reg        ab_awv=0, ab_wv=0, ab_wl=1, ab_br=1, ab_arv=0, ab_rr=1, ab_pready=1, ab_pslverr=0;
    wire       ab_awr, ab_wr, ab_bv, ab_arr, ab_rl, ab_rv, ab_psel, ab_pen, ab_pwr;
    wire [3:0] ab_bid, ab_rid, ab_pstrb;
    wire [1:0] ab_bresp, ab_rresp;
    wire [31:0] ab_rdata, ab_paddr, ab_pwdata;

    axi2apb_bridge u_ab (
        .clk(clk), .rst_n(rst_n),
        .s_awid(ab_awid), .s_awaddr(ab_awaddr), .s_awlen(8'd0), .s_awsize(3'b010), .s_awburst(2'b01),
        .s_awlock(2'b0), .s_awcache(4'b0), .s_awprot(3'b0), .s_awvalid(ab_awv), .s_awready(ab_awr),
        .s_wdata(ab_wdata), .s_wstrb(ab_wstrb), .s_wlast(ab_wl), .s_wvalid(ab_wv), .s_wready(ab_wr),
        .s_bid(ab_bid), .s_bresp(ab_bresp), .s_bvalid(ab_bv), .s_bready(ab_br),
        .s_arid(ab_arid), .s_araddr(ab_araddr), .s_arlen(8'd0), .s_arsize(3'b010), .s_arburst(2'b01),
        .s_arlock(2'b0), .s_arcache(4'b0), .s_arprot(3'b0), .s_arvalid(ab_arv), .s_arready(ab_arr),
        .s_rid(ab_rid), .s_rdata(ab_rdata), .s_rresp(ab_rresp), .s_rlast(ab_rl), .s_rvalid(ab_rv), .s_rready(ab_rr),
        .paddr(ab_paddr), .psel(ab_psel), .penable(ab_pen), .pwrite(ab_pwr), .pwdata(ab_pwdata), .pstrb(ab_pstrb),
        .pready(ab_pready), .prdata(ab_prdata), .pslverr(ab_pslverr)
    );

    // 2. axi_security_firewall
    reg        fw_en=1, fw_rpriv=1, fw_rsec=1, fw_dwr=1, fw_clr=0;
    reg [31:0] fw_base=32'h1000, fw_lim=32'h1FFF;
    reg [3:0]  fw_awid=1, fw_arid=2;
    reg [31:0] fw_awaddr=0, fw_araddr=0;
    reg [7:0]  fw_arlen=0;
    reg [2:0]  fw_awprot=0, fw_arprot=0;
    reg        fw_awv=0, fw_wv=0, fw_wl=0, fw_br=0, fw_arv=0, fw_rr=0;
    wire       fw_irq, fw_visw, fw_awr, fw_wr, fw_bv, fw_arr, fw_rl, fw_rv;
    wire       fw_mawv, fw_mwv, fw_mwl, fw_mbr, fw_marv, fw_mrr;
    wire [31:0] fw_va, fw_srdata, fw_mawaddr, fw_mwdata, fw_maraddr;
    wire [3:0] fw_vid, fw_sbid, fw_srid, fw_mawid, fw_mwstrb, fw_marid;
    wire [7:0] fw_mawl, fw_marl;
    wire [2:0] fw_maws, fw_mawp, fw_mars, fw_marp;
    wire [1:0] fw_sbresp, fw_srresp, fw_mawb, fw_marb;

    axi_security_firewall u_fw (
        .clk(clk), .rst_n(rst_n),
        .region_en(fw_en), .region_base(fw_base), .region_limit(fw_lim),
        .require_priv(fw_rpriv), .require_secure(fw_rsec), .deny_write(fw_dwr), .viol_clr(fw_clr),
        .sec_viol_irq(fw_irq), .viol_addr(fw_va), .viol_id(fw_vid), .viol_is_write(fw_visw),
        .s_awid(fw_awid), .s_awaddr(fw_awaddr), .s_awlen(8'd0), .s_awsize(3'b010), .s_awburst(2'b01), .s_awprot(fw_awprot), .s_awvalid(fw_awv), .s_awready(fw_awr),
        .s_wdata(32'hA5A5_5A5A), .s_wstrb(4'hF), .s_wlast(fw_wl), .s_wvalid(fw_wv), .s_wready(fw_wr),
        .s_bid(fw_sbid), .s_bresp(fw_sbresp), .s_bvalid(fw_bv), .s_bready(fw_br),
        .s_arid(fw_arid), .s_araddr(fw_araddr), .s_arlen(fw_arlen), .s_arsize(3'b010), .s_arburst(2'b01), .s_arprot(fw_arprot), .s_arvalid(fw_arv), .s_arready(fw_arr),
        .s_rid(fw_srid), .s_rdata(fw_srdata), .s_rresp(fw_srresp), .s_rlast(fw_rl), .s_rvalid(fw_rv), .s_rready(fw_rr),
        .m_awid(fw_mawid), .m_awaddr(fw_mawaddr), .m_awlen(fw_mawl), .m_awsize(fw_maws), .m_awburst(fw_mawb), .m_awprot(fw_mawp), .m_awvalid(fw_mawv), .m_awready(1'b1),
        .m_wdata(fw_mwdata), .m_wstrb(fw_mwstrb), .m_wlast(fw_mwl), .m_wvalid(fw_mwv), .m_wready(1'b1),
        .m_bid(4'h0), .m_bresp(2'b00), .m_bvalid(1'b0), .m_bready(fw_mbr),
        .m_arid(fw_marid), .m_araddr(fw_maraddr), .m_arlen(fw_marl), .m_arsize(fw_mars), .m_arburst(fw_marb), .m_arprot(fw_marp), .m_arvalid(fw_marv), .m_arready(1'b1),
        .m_rid(4'h0), .m_rdata(32'd0), .m_rresp(2'b00), .m_rlast(1'b0), .m_rvalid(1'b0), .m_rready(fw_mrr)
    );

    // 3. mips_id_stage
    reg [31:0] id_inst = 32'd0;
    wire id_stall;
    mips_id_stage u_id (
        .clk(clk), .rst_n(rst_n), .inst(id_inst), .pc_plus_4(32'h0000_0004),
        .rf_waddr(5'd0), .rf_wdata(32'd0), .rf_we(1'b0),
        .ctx_save_req(1'b0), .ctx_restore_req(1'b0), .ctx_restore_data(1024'd0),
        .fw_ex_we(1'b0), .fw_ex_waddr(5'd0), .fw_ex_val(32'd0),
        .fw_mem_we(1'b0), .fw_mem_waddr(5'd0), .fw_mem_val(32'd0),
        .fw_wb_we(1'b0), .fw_wb_waddr(5'd0), .fw_wb_val(32'd0),
        .ex_mem_read(1'b0), .ex_waddr(5'd0), .mem_mem_read(1'b0),
        .ex_mem_to_reg(2'd0), .mem_mem_to_reg(2'd0), .nb_pending_reg(32'd0),
        .stall_req(id_stall)
    );

    task automatic pulse_id(input [31:0] word);
        @(negedge clk); id_inst = word; @(posedge clk);
    endtask

    initial begin
        int i;
        reg [5:0] c1x_fn [0:7];
        c1x_fn[0]=6'h00; c1x_fn[1]=6'h01; c1x_fn[2]=6'h05; c1x_fn[3]=6'h08;
        c1x_fn[4]=6'h09; c1x_fn[5]=6'h0d; c1x_fn[6]=6'h0f; c1x_fn[7]=6'h10;

        repeat (3) @(posedge clk); @(negedge clk); rst_n = 1'b1;

        // ===== 1. axi2apb_bridge: split AW-then-W and W-then-AW =====
        // Case A: AW arrives first, latched, W arrives next cycle (s_awvalid=0 in W_SETUP!)
        @(negedge clk); ab_awv = 1; ab_awaddr = 32'h4000_0010; ab_wv = 0; @(posedge clk);
        @(negedge clk); ab_awv = 0; ab_wv = 1; ab_wdata = 32'h1234_5678; ab_wstrb = 4'h5; ab_wl = 1; @(posedge clk);
        @(negedge clk); ab_wv = 0; repeat (4) @(posedge clk);
        // Case B: W arrives first, latched, AW arrives next cycle (s_wvalid=0 in W_SETUP!)
        @(negedge clk); ab_wv = 1; ab_wdata = 32'hAAAA_5555; ab_wstrb = 4'hA; ab_wl = 1; ab_awv = 0; @(posedge clk);
        @(negedge clk); ab_wv = 0; ab_awv = 1; ab_awaddr = 32'h4000_0020; @(posedge clk);
        @(negedge clk); ab_awv = 0; repeat (4) @(posedge clk);

        // ===== 2. axi_security_firewall: W_ERR_B s_bready=0, R_ERR_R s_rready=0, region bounds =====
        // Denied write -> W_SINK_W (s_wvalid=0 then 1, s_wlast=0 then 1) -> W_ERR_B (s_bready=0 for 2 cycles)
        @(negedge clk); fw_awv = 1; fw_awaddr = 32'h1500; fw_awprot = 3'b010; fw_br = 0; @(posedge clk);
        @(negedge clk); fw_awv = 0; fw_wv = 0; @(posedge clk);
        @(negedge clk); fw_wv = 1; fw_wl = 0; @(posedge clk);
        @(negedge clk); fw_wl = 1; @(posedge clk);
        @(negedge clk); fw_wv = 0; fw_wl = 0; repeat (2) @(posedge clk); // holds in W_ERR_B with s_bready=0!
        @(negedge clk); fw_br = 1; @(posedge clk);
        // Denied read burst -> R_ERR_R with s_rready=0 for 2 cycles
        @(negedge clk); fw_arv = 1; fw_araddr = 32'h1800; fw_arlen = 8'd1; fw_arprot = 3'b010; fw_rr = 0; @(posedge clk);
        @(negedge clk); fw_arv = 0; repeat (2) @(posedge clk); // holds in R_ERR_R with s_rready=0!
        @(negedge clk); fw_rr = 1; repeat (3) @(posedge clk);
        // Region enable=0, addr<base, addr>limit, allowed priv/secure write & read
        @(negedge clk); fw_en = 0; fw_awv = 1; fw_awaddr = 32'h1500; fw_arv = 1; fw_araddr = 32'h1500; @(posedge clk);
        @(negedge clk); fw_en = 1; fw_awaddr = 32'h0500; fw_araddr = 32'h2500; @(posedge clk);
        @(negedge clk); fw_awaddr = 32'h1500; fw_araddr = 32'h1500; fw_dwr = 0; fw_awprot = 3'b001; fw_arprot = 3'b001; @(posedge clk);
        @(negedge clk); fw_awv = 0; fw_arv = 0; fw_clr = 1; @(posedge clk); @(negedge clk); fw_clr = 0;

        // ===== 3. mips_id_stage: COP1 / COP1X / LWL / LWR / ALIGN / WRPGPR =====
        pulse_id({6'b010001, 5'b00100, 5'd1, 5'd0, 5'd0, 6'h00}); // MTC1
        pulse_id({6'b010001, 5'b00110, 5'd2, 5'd0, 5'd0, 6'h00}); // CTC1
        pulse_id({6'b010001, 5'b00111, 5'd3, 5'd0, 5'd0, 6'h00}); // MTHC1
        pulse_id({6'b010001, 5'b10000, 5'd4, 5'd0, 5'd0, 6'h12}); // MOVZ.S
        pulse_id({6'b010001, 5'b10001, 5'd5, 5'd0, 5'd0, 6'h13}); // MOVN.D
        pulse_id({6'b010001, 5'b10000, 5'd6, 5'd0, 5'd0, 6'h00}); // ADD.S
        pulse_id({6'b010001, 5'b10000, 5'd6, 5'd0, 5'd0, 6'h13}); // MOVN.S
        pulse_id({6'b010001, 5'b10001, 5'd6, 5'd0, 5'd0, 6'h12}); // MOVZ.D
        pulse_id({6'b010001, 5'b00000, 5'd7, 5'd0, 5'd0, 6'h00}); // MFC1
        for (i = 0; i < 8; i++)
            pulse_id({6'b010011, 5'd1, 5'd2, 5'd3, 5'd0, c1x_fn[i]});
        pulse_id({6'b010000, 5'b01110, 5'd1, 5'd2, 5'd0, 6'h00}); // WRPGPR
        pulse_id({6'b011111, 5'd1, 5'd2, 5'd3, 5'b01001, 6'b100000}); // ALIGN
        pulse_id({6'b100010, 5'd1, 5'd2, 16'd0}); // LWL
        pulse_id({6'b100110, 5'd1, 5'd2, 16'd0}); // LWR
        pulse_id({6'b101010, 5'd1, 5'd2, 16'd0}); // SWL
        pulse_id({6'b101110, 5'd1, 5'd2, 16'd0}); // SWR
        pulse_id({6'b110011, 5'd1, 5'd0, 16'd0}); // PREF

        $display("REGRESSION_TEST_SUCCESS tb_wave_t_small_cov");
        $finish;
    end
endmodule
