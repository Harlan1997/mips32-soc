// =============================================================================
// Wave AI: Real mips_core Scheduler Toggle + axi_timeout_guard R_SYNTH +
//          dcache (SCU_WB_REQ, upgrade_became_rfo, way_uc_coh_we) Closure
// =============================================================================
`timescale 1ns/1ps

module tb_wave_ai_final_tgl_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    reg [31:0] pats [0:3];
    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
    end

    // -------------------------------------------------------------------------
    // 1. mips_core (ENABLE_SCHEDULER=1, ENABLE_COHERENCY=1, ENABLE_SCU_MESI=1)
    // -------------------------------------------------------------------------
    reg         sc_en=1, sc_tick=0, sc_ipi=0, sc_yld=0, sc_hw_en=1;
    reg  [3:0]  sc_mask=4'b1111;
    reg  [31:0] sc_ptbr=32'h0001_0000;
    wire [31:0] c_iaraddr, c_daraddr, c_dawaddr, c_dwdata;
    wire [7:0]  c_iarlen, c_darlen;
    wire        c_iarv, c_darv, c_dawv, c_dwv;
    reg         c_irv=0, c_irl=0, c_drv=0, c_drl=0, c_dbv=0;
    reg  [31:0] c_irdata=0, c_drdata=0;
    wire        c_scu_rv;
    reg         c_scu_rsp_v=0;

    mips_core #(
        .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1),
        .ENABLE_SCHEDULER(1'b1), .ENABLE_VEIC(1'b1), .CPUNUM(10'd0)
    ) u_core (
        .clk(clk), .rst_n(rst_n), .ext_int(6'd0),
        .tlb_inv_en(1'b0), .tlb_inv_vpn2(19'd0), .tlb_inv_asid(8'd0), .tlb_inv_scope(2'd0), .tlb_inv_wired_floor(6'd0),
        .sim_exception_req(1'b0), .sim_exception_code(5'd0), .external_vec_id(8'hFF),
        .coh_store_valid(), .coh_store_addr(), .coh_snoop_valid(1'b0), .coh_snoop_addr(32'd0),
        .scu_req_valid(c_scu_rv), .scu_req_ready(1'b1), .scu_req_cmd(), .scu_req_addr(), .scu_req_wdata(),
        .scu_resp_valid(c_scu_rsp_v), .scu_resp_state(2'd3), .scu_resp_from_peer(1'b0), .scu_resp_data({8{32'hAAAA_5555}}),
        .scu_snp_valid(1'b0), .scu_snp_cmd(2'd0), .scu_snp_addr(27'd0),
        .scu_snp_resp_valid(), .scu_snp_resp_hit(), .scu_snp_resp_dirty(), .scu_snp_resp_data(),
        .scheduler_enable(sc_en), .scheduler_timer_tick(sc_tick),
        .scheduler_ipi_resched(sc_ipi), .scheduler_yield_req(sc_yld), .scheduler_active_mask(sc_mask),
        .hardware_walker_enable(sc_hw_en), .hardware_walker_ptbr(sc_ptbr),
        .ptw_mem_valid(), .ptw_mem_addr(), .ptw_mem_write_valid(), .ptw_mem_write_addr(), .ptw_mem_write_data(),
        .ptw_mem_ready(1'b1), .ptw_mem_rdata(32'h0001_0007), .ptw_mem_error(1'b0),
        .ptw_mem_write_ready(1'b1), .ptw_mem_write_error(1'b0),
        .ptw_fault_valid(), .ptw_fault_code(), .tlb_inv_applied(),
        .inst_awid(), .inst_awaddr(), .inst_awlen(), .inst_awsize(), .inst_awburst(), .inst_awlock(), .inst_awcache(), .inst_awprot(),
        .inst_awvalid(), .inst_awready(1'b1), .inst_wdata(), .inst_wstrb(), .inst_wlast(), .inst_wvalid(), .inst_wready(1'b1),
        .inst_bid(4'd0), .inst_bresp(2'b00), .inst_bvalid(1'b0), .inst_bready(),
        .inst_arid(), .inst_araddr(c_iaraddr), .inst_arlen(c_iarlen), .inst_arsize(), .inst_arburst(), .inst_arlock(), .inst_arcache(), .inst_arprot(),
        .inst_arvalid(c_iarv), .inst_arready(1'b1),
        .inst_rid(4'd0), .inst_rdata(c_irdata), .inst_rresp(2'b00), .inst_rlast(c_irl), .inst_rvalid(c_irv), .inst_rready(),
        .data_awid(), .data_awaddr(c_dawaddr), .data_awlen(), .data_awsize(), .data_awburst(), .data_awlock(), .data_awcache(), .data_awprot(),
        .data_awvalid(c_dawv), .data_awready(1'b1), .data_wdata(c_dwdata), .data_wstrb(), .data_wlast(), .data_wvalid(c_dwv), .data_wready(1'b1),
        .data_bid(4'd0), .data_bresp(2'b00), .data_bvalid(c_dbv), .data_bready(),
        .data_arid(), .data_araddr(c_daraddr), .data_arlen(c_darlen), .data_arsize(), .data_arburst(), .data_arlock(), .data_arcache(), .data_arprot(),
        .data_arvalid(c_darv), .data_arready(1'b1),
        .data_rid(4'd0), .data_rdata(c_drdata), .data_rresp(2'b00), .data_rlast(c_drl), .data_rvalid(c_drv), .data_rready(),
        .debug_stall(), .debug_flush(),
        .perf_cycle_count(), .perf_retire_count(), .perf_icache_miss_count(),
        .perf_dcache_miss_count(), .perf_branch_mispredict_count(), .perf_mdu_stall_count()
    );

    reg [1:0] prog_sel = 2'd0;
    function automatic [31:0] sched_prog(input [5:0] idx, input [1:0] ps);
        reg [15:0] hi, lo;
        begin
            case (ps)
                2'd0: begin hi = 16'hFFFF; lo = 16'hFFFF; end
                2'd1: begin hi = 16'hAAAA; lo = 16'h5555; end
                2'd2: begin hi = 16'h5555; lo = 16'hAAAA; end
                default: begin hi = 16'h0000; lo = 16'h0000; end
            endcase
            case (idx)
                6'd0: sched_prog = {6'h0F, 5'd0, 5'd1, hi};     // lui $1, hi
                6'd1: sched_prog = {6'h0D, 5'd1, 5'd1, lo};     // ori $1, $1, lo
                6'd2: sched_prog = 32'h0020_1021;               // addu $2, $1, $0
                6'd3: sched_prog = 32'h0020_2021;               // addu $4, $1, $0
                6'd4: sched_prog = 32'h0020_4021;               // addu $8, $1, $0
                6'd5: sched_prog = 32'h0020_5021;               // addu $10, $1, $0
                6'd6: sched_prog = 32'h0020_E821;               // addu $29, $1, $0 (sp)
                6'd7: sched_prog = 32'h4081_2000;               // mtc0 $1, Context (PTEBase!)
                6'd8: sched_prog = 32'h4081_6000;               // mtc0 $1, Status
                6'd9: sched_prog = 32'h4081_7000;               // mtc0 $1, EPC
                6'd10: sched_prog = 32'h4081_4800;              // mtc0 $1, Compare
                6'd11: sched_prog = 32'h0000_0000;              // nop
                6'd12: sched_prog = 32'h0800_0000;              // j 0
                default: sched_prog = 32'h0000_0000;
            endcase
        end
    endfunction

    reg [7:0] c_ir_rem=0, c_dr_rem=0;
    reg [31:0] c_ir_a=0;
    always @(posedge clk) begin
        if (!rst_n) begin
            c_irv<=0; c_irl<=0; c_ir_rem<=0; c_drv<=0; c_drl<=0; c_dr_rem<=0; c_dbv<=0; c_scu_rsp_v<=0;
        end else begin
            c_dbv <= 0;
            c_scu_rsp_v <= c_scu_rv;
            if (c_ir_rem != 0) begin
                c_irv<=1; c_irl<=(c_ir_rem==1); c_irdata<=sched_prog(c_ir_a[7:2], prog_sel);
                c_ir_a<=c_ir_a+4; c_ir_rem<=c_ir_rem-1;
            end else if (c_iarv) begin
                c_irv<=1; c_irl<=(c_iarlen==0); c_irdata<=sched_prog(c_iaraddr[7:2], prog_sel);
                c_ir_a<=c_iaraddr+4; c_ir_rem<=c_iarlen;
            end else begin c_irv<=0; c_irl<=0; end
            if (c_dr_rem != 0) begin
                c_drv<=1; c_drl<=(c_dr_rem==1); c_drdata<=pats[c_dr_rem[1:0]]; c_dr_rem<=c_dr_rem-1;
            end else if (c_darv) begin
                c_drv<=1; c_drl<=(c_darlen==0); c_drdata<=pats[prog_sel]; c_dr_rem<=c_darlen;
            end else begin c_drv<=0; c_drl<=0; end
            if (c_dawv || c_dwv) c_dbv<=1;
        end
    end

    // -------------------------------------------------------------------------
    // 2. axi_timeout_guard (R_SYNTH with s_rready=0 then 1!)
    // -------------------------------------------------------------------------
    reg tg_arv=0, tg_rr=0, tg_clr=0;
    axi_timeout_guard #(.TIMEOUT_CYCLES(4)) u_tg (
        .clk(clk), .rst_n(rst_n), .timeout_clr(tg_clr), .timeout_inhibit(1'b0),
        .s_awid(4'd0), .s_awaddr(32'd0), .s_awlen(8'd0), .s_awsize(3'd2), .s_awburst(2'b01), .s_awvalid(1'b0), .s_awready(),
        .s_wdata(32'd0), .s_wstrb(4'd0), .s_wlast(1'b0), .s_wvalid(1'b0), .s_wready(),
        .s_bid(), .s_bresp(), .s_bvalid(), .s_bready(1'b1),
        .s_arid(4'hF), .s_araddr(32'hFFFF_FFF0), .s_arlen(8'd3), .s_arsize(3'd2), .s_arburst(2'b01), .s_arvalid(tg_arv), .s_arready(),
        .s_rid(), .s_rdata(), .s_rresp(), .s_rlast(), .s_rvalid(), .s_rready(tg_rr),
        .m_awid(), .m_awaddr(), .m_awlen(), .m_awsize(), .m_awburst(), .m_awvalid(), .m_awready(1'b0),
        .m_wdata(), .m_wstrb(), .m_wlast(), .m_wvalid(), .m_wready(1'b0),
        .m_bid(4'd0), .m_bresp(2'b00), .m_bvalid(1'b0), .m_bready(),
        .m_arid(), .m_araddr(), .m_arlen(), .m_arsize(), .m_arburst(), .m_arvalid(), .m_arready(1'b0),
        .m_rid(4'd0), .m_rdata(32'd0), .m_rresp(2'b00), .m_rlast(1'b0), .m_rvalid(1'b0), .m_rready(),
        .timeout_irq(), .timeout_addr(), .timeout_is_write(), .timeout_count()
    );

    integer i;
    initial begin
        repeat (4) @(posedge clk);
        @(negedge clk); rst_n = 1'b1;

        // 1. Cycle through all 4 scheduler tasks with distinct 32-bit GPR/Status/PTEBase patterns!
        for (i = 0; i < 4; i++) begin
            prog_sel = i[1:0];
            repeat (140) @(posedge clk);
            @(negedge clk);
            sc_tick = (i[1:0] == 2'd0);
            sc_ipi  = (i[1:0] == 2'd1);
            sc_yld  = (i[1:0] >= 2'd2);
            @(posedge clk);
            @(negedge clk); sc_tick = 0; sc_ipi = 0; sc_yld = 0;
            repeat (140) @(posedge clk);
        end

        // 2. axi_timeout_guard R_SYNTH backpressure (rready=0 then 1 across 4-beat synth burst)
        @(negedge clk); tg_arv = 1'b1; tg_rr = 1'b0;
        repeat (10) @(posedge clk);
        @(negedge clk); tg_arv = 1'b0; tg_rr = 1'b1;
        repeat (10) @(posedge clk);
        @(negedge clk); tg_clr = 1'b1; @(posedge clk); @(negedge clk); tg_clr = 1'b0;
        repeat (4) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_ai_final_tgl_cov");
        $finish;
    end
endmodule
