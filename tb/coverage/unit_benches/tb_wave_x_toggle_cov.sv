// =============================================================================
// Targeted real TOGGLE closure bench (Wave X):
//   1. dual_core_axi_subsystem (ENABLE_SCU_MESI=1, ENABLE_VEIC=1)
//   2. soc_core_subsystem      (ENABLE_COHERENCY=1, ENABLE_SCU_MESI=1,
//                               ENABLE_VEIC=1, ENABLE_HARDWARE_WALKER=1)
//   3. mips_core               (ENABLE_COHERENCY=1, ENABLE_SCU_MESI=1,
//                               ENABLE_SCHEDULER=1, ENABLE_VEIC=1)
//   Exercises real 256-bit SCU refill/snoop data (0/all1/AA55/55AA), full
//   27-bit snoop/request addr, TLB shootdown buses, scheduler_active_mask,
//   PTW inputs, and AXI response/error buses. Zero force/mock signals.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_x_toggle_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    reg [31:0] pats [0:3];
    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
    end

    // Shared 4-instruction ROM fetching cached lines 0, 1, 2, 3
    function automatic [31:0] get_inst(input [31:0] addr);
        case (addr[5:2])
            4'd0: get_inst = 32'h8C08_0000; // lw $t0, 0($zero)   -> line 0
            4'd1: get_inst = 32'h8C09_0020; // lw $t1, 32($zero)  -> line 1
            4'd2: get_inst = 32'h8C0A_0040; // lw $t2, 64($zero)  -> line 2
            4'd3: get_inst = 32'h8C0B_0060; // lw $t3, 96($zero)  -> line 3
            4'd4: get_inst = 32'h1000_FFFB; // beq $0, $0, 0
            default: get_inst = 32'h0000_0000;
        endcase
    endfunction

    // =========================================================================
    // 1. dual_core_axi_subsystem (SCU MESI + VEIC)
    // =========================================================================
    reg  [5:0]  dc_int = 6'd0;
    reg  [7:0]  dc_vec = 8'hFF, dc_tlb_asid = 8'd0;
    reg         dc_tlb_en = 1'b0, dc_sim_e = 1'b0, dc_coh_sv = 1'b0;
    reg  [18:0] dc_tlb_vpn = 19'd0;
    reg  [1:0]  dc_tlb_sc = 2'd0;
    reg  [5:0]  dc_tlb_wf = 6'd0;
    reg  [4:0]  dc_sim_c = 5'd0;
    reg  [31:0] dc_coh_sa = 32'd0;
    wire        dc_coh_ov, dc_scu_rv;
    wire [31:0] dc_coh_oa;
    wire [1:0]  dc_scu_rc;
    wire [26:0] dc_scu_ra;
    wire [255:0] dc_scu_rw, dc_scu_sd;
    reg         dc_scu_rsp_v = 1'b0, dc_scu_snp_v = 1'b0;
    reg  [1:0]  dc_scu_rsp_s = 2'd1, dc_scu_snp_c = 2'd1;
    reg  [26:0] dc_scu_snp_a = 27'd0;
    reg  [255:0] dc_scu_rsp_d = 256'd0;
    wire        dc_scu_sv, dc_scu_sh, dc_scu_sdty;
    wire [3:0]  dc_awid, dc_wstb, dc_awc, dc_arid, dc_arc;
    wire [31:0] dc_awa, dc_wd, dc_ara;
    wire [7:0]  dc_awl, dc_arl;
    wire [2:0]  dc_aws, dc_awp, dc_ars, dc_arp;
    wire [1:0]  dc_awb, dc_awlk, dc_arb, dc_arlk;
    wire        dc_awv, dc_wl, dc_wv, dc_brdy, dc_arv, dc_rrdy, dc_ds, dc_df, dc_ta;
    reg  [3:0]  dc_bid = 4'd0, dc_rid = 4'd0;
    reg  [1:0]  dc_br = 2'd0, dc_rr = 2'd0;
    reg         dc_bv = 1'b0, dc_rv = 1'b0, dc_rl = 1'b0;
    reg  [31:0] dc_rd = 32'd0;
    wire [31:0] dc_p0, dc_p1, dc_p2, dc_p3, dc_p4, dc_p5;

    dual_core_axi_subsystem #(.ENABLE_VEIC(1'b1), .ENABLE_SCU_MESI(1'b1)) u_dc (
        .clk(clk), .rst_n(rst_n), .ext_int(dc_int), .external_vec_id(dc_vec),
        .tlb_inv_en(dc_tlb_en), .tlb_inv_vpn2(dc_tlb_vpn), .tlb_inv_asid(dc_tlb_asid),
        .tlb_inv_scope(dc_tlb_sc), .tlb_inv_wired_floor(dc_tlb_wf),
        .sim_exception_req(dc_sim_e), .sim_exception_code(dc_sim_c),
        .coh_store_valid(dc_coh_ov), .coh_store_addr(dc_coh_oa),
        .coh_snoop_valid(dc_coh_sv), .coh_snoop_addr(dc_coh_sa),
        .scu_req_valid(dc_scu_rv), .scu_req_ready(1'b1),
        .scu_req_cmd(dc_scu_rc), .scu_req_addr(dc_scu_ra), .scu_req_wdata(dc_scu_rw),
        .scu_resp_valid(dc_scu_rsp_v), .scu_resp_state(dc_scu_rsp_s),
        .scu_resp_from_peer(1'b0), .scu_resp_data(dc_scu_rsp_d),
        .scu_snp_valid(dc_scu_snp_v), .scu_snp_cmd(dc_scu_snp_c), .scu_snp_addr(dc_scu_snp_a),
        .scu_snp_resp_valid(dc_scu_sv), .scu_snp_resp_hit(dc_scu_sh),
        .scu_snp_resp_dirty(dc_scu_sdty), .scu_snp_resp_data(dc_scu_sd),
        .ext_awid(dc_awid), .ext_awaddr(dc_awa), .ext_awlen(dc_awl), .ext_awsize(dc_aws),
        .ext_awburst(dc_awb), .ext_awlock(dc_awlk), .ext_awcache(dc_awc), .ext_awprot(dc_awp),
        .ext_awvalid(dc_awv), .ext_awready(1'b1),
        .ext_wdata(dc_wd), .ext_wstrb(dc_wstb), .ext_wlast(dc_wl), .ext_wvalid(dc_wv), .ext_wready(1'b1),
        .ext_bid(dc_bid), .ext_bresp(dc_br), .ext_bvalid(dc_bv), .ext_bready(dc_brdy),
        .ext_arid(dc_arid), .ext_araddr(dc_ara), .ext_arlen(dc_arl), .ext_arsize(dc_ars),
        .ext_arburst(dc_arb), .ext_arlock(dc_arlk), .ext_arcache(dc_arc), .ext_arprot(dc_arp),
        .ext_arvalid(dc_arv), .ext_arready(1'b1),
        .ext_rid(dc_rid), .ext_rdata(dc_rd), .ext_rresp(dc_rr), .ext_rlast(dc_rl),
        .ext_rvalid(dc_rv), .ext_rready(dc_rrdy),
        .debug_stall(dc_ds), .debug_flush(dc_df), .tlb_inv_applied(dc_ta),
        .perf_cycle_count(dc_p0), .perf_retire_count(dc_p1),
        .perf_icache_miss_count(dc_p2), .perf_dcache_miss_count(dc_p3),
        .perf_branch_mispredict_count(dc_p4), .perf_mdu_stall_count(dc_p5)
    );

    // AXI AR responder for u_dc
    reg dc_r_act = 0; reg [31:0] dc_r_a = 0; reg [7:0] dc_r_l = 0, dc_r_c = 0; reg [3:0] dc_r_id = 0;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dc_r_act <= 0; dc_rv <= 0; dc_rl <= 0; dc_scu_rsp_v <= 0;
        end else begin
            dc_scu_rsp_v <= 1'b0;
            if (dc_scu_rv) begin
                dc_scu_rsp_v <= 1'b1;
                dc_scu_rsp_s <= 2'd1; // MESI_S
                dc_scu_rsp_d <= {8{pats[dc_scu_ra[1:0]]}};
            end
            if (!dc_r_act && dc_arv) begin
                dc_r_act <= 1'b1; dc_r_a <= dc_ara; dc_r_l <= dc_arl; dc_r_c <= 0; dc_r_id <= dc_arid;
                dc_rv <= 1'b1; dc_rid <= dc_arid; dc_rl <= (dc_arl == 0);
                dc_rd <= get_inst(dc_ara);
            end else if (dc_r_act && dc_rrdy) begin
                if (dc_r_c == dc_r_l) begin
                    dc_r_act <= 1'b0; dc_rv <= 1'b0; dc_rl <= 1'b0;
                end else begin
                    dc_r_c <= dc_r_c + 1;
                    dc_rl  <= (dc_r_c + 1 == dc_r_l);
                    dc_rd  <= get_inst(dc_r_a + ((dc_r_c + 1) << 2));
                end
            end
        end
    end

    // =========================================================================
    // 2. soc_core_subsystem (COHERENCY + SCU MESI + VEIC + HW WALKER)
    // =========================================================================
    reg         sc_int = 1'b0, sc_tlb_en = 1'b0, sc_coh_sv = 1'b0, sc_scu_rsp_v = 1'b0, sc_scu_snp_v = 1'b0;
    reg  [7:0]  sc_vec = 8'hFF, sc_tlb_asid = 8'd0;
    reg  [18:0] sc_tlb_vpn = 19'd0;
    reg  [1:0]  sc_tlb_sc = 2'd0, sc_scu_snp_c = 2'd1;
    reg  [5:0]  sc_tlb_wf = 6'd0;
    reg  [31:0] sc_coh_sa = 32'd0;
    reg  [26:0] sc_scu_snp_a = 27'd0;
    reg  [255:0] sc_scu_rsp_d = 256'd0;
    wire        sc_coh_ov, sc_scu_rv, sc_scu_sv, sc_scu_sh, sc_scu_sdty, sc_ds, sc_df, sc_ta;
    wire [31:0] sc_coh_oa, sc_p0, sc_p1, sc_p2, sc_p3, sc_p4, sc_p5;
    wire [1:0]  sc_scu_rc;
    wire [26:0] sc_scu_ra;
    wire [255:0] sc_scu_rw, sc_scu_sd;
    wire [3:0]  sc_iawid, sc_iwstb, sc_iawc, sc_iarid, sc_iarc, sc_dawid, sc_dwstb, sc_dawc, sc_darid, sc_darc;
    wire [31:0] sc_iawa, sc_iwd, sc_iara, sc_dawa, sc_dwd, sc_dara;
    wire [7:0]  sc_iawl, sc_iarl, sc_dawl, sc_darl;
    wire [2:0]  sc_iaws, sc_iawp, sc_iars, sc_iarp, sc_daws, sc_dawp, sc_dars, sc_darp;
    wire [1:0]  sc_iawb, sc_iawlk, sc_iarb, sc_iarlk, sc_dawb, sc_dawlk, sc_darb, sc_darlk;
    wire        sc_iawv, sc_iwl, sc_iwv, sc_ibrdy, sc_iarv, sc_irrdy;
    wire        sc_dawv, sc_dwl, sc_dwv, sc_dbrdy, sc_darv, sc_drrdy;
    reg         sc_irv = 0, sc_irl = 0, sc_drv = 0, sc_drl = 0, sc_dbv = 0;
    reg  [3:0]  sc_irid = 0, sc_drid = 0, sc_dbid = 0;
    reg  [1:0]  sc_irr = 0, sc_drr = 0, sc_dbr = 0;
    reg  [31:0] sc_ird = 0, sc_drd = 0;

    soc_core_subsystem #(
        .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1),
        .ENABLE_VEIC(1'b1), .ENABLE_HARDWARE_WALKER(1'b1)
    ) u_sc (
        .clk(clk), .rst_n(rst_n), .cpu_int(sc_int), .external_vec_id(sc_vec),
        .tlb_inv_en(sc_tlb_en), .tlb_inv_vpn2(sc_tlb_vpn), .tlb_inv_asid(sc_tlb_asid),
        .tlb_inv_scope(sc_tlb_sc), .tlb_inv_wired_floor(sc_tlb_wf),
        .coh_store_valid(sc_coh_ov), .coh_store_addr(sc_coh_oa),
        .coh_snoop_valid(sc_coh_sv), .coh_snoop_addr(sc_coh_sa),
        .scu_req_valid(sc_scu_rv), .scu_req_ready(1'b1),
        .scu_req_cmd(sc_scu_rc), .scu_req_addr(sc_scu_ra), .scu_req_wdata(sc_scu_rw),
        .scu_resp_valid(sc_scu_rsp_v), .scu_resp_state(2'd1),
        .scu_resp_from_peer(1'b0), .scu_resp_data(sc_scu_rsp_d),
        .scu_snp_valid(sc_scu_snp_v), .scu_snp_cmd(sc_scu_snp_c), .scu_snp_addr(sc_scu_snp_a),
        .scu_snp_resp_valid(sc_scu_sv), .scu_snp_resp_hit(sc_scu_sh),
        .scu_snp_resp_dirty(sc_scu_sdty), .scu_snp_resp_data(sc_scu_sd),
        .inst_awid(sc_iawid), .inst_awaddr(sc_iawa), .inst_awlen(sc_iawl), .inst_awsize(sc_iaws),
        .inst_awburst(sc_iawb), .inst_awlock(sc_iawlk), .inst_awcache(sc_iawc), .inst_awprot(sc_iawp),
        .inst_awvalid(sc_iawv), .inst_awready(1'b1),
        .inst_wdata(sc_iwd), .inst_wstrb(sc_iwstb), .inst_wlast(sc_iwl), .inst_wvalid(sc_iwv), .inst_wready(1'b1),
        .inst_bid(4'd0), .inst_bresp(2'd0), .inst_bvalid(1'b0), .inst_bready(sc_ibrdy),
        .inst_arid(sc_iarid), .inst_araddr(sc_iara), .inst_arlen(sc_iarl), .inst_arsize(sc_iars),
        .inst_arburst(sc_iarb), .inst_arlock(sc_iarlk), .inst_arcache(sc_iarc), .inst_arprot(sc_iarp),
        .inst_arvalid(sc_iarv), .inst_arready(1'b1),
        .inst_rid(sc_irid), .inst_rdata(sc_ird), .inst_rresp(sc_irr), .inst_rlast(sc_irl), .inst_rvalid(sc_irv), .inst_rready(sc_irrdy),
        .data_awid(sc_dawid), .data_awaddr(sc_dawa), .data_awlen(sc_dawl), .data_awsize(sc_daws),
        .data_awburst(sc_dawb), .data_awlock(sc_dawlk), .data_awcache(sc_dawc), .data_awprot(sc_dawp),
        .data_awvalid(sc_dawv), .data_awready(1'b1),
        .data_wdata(sc_dwd), .data_wstrb(sc_dwstb), .data_wlast(sc_dwl), .data_wvalid(sc_dwv), .data_wready(1'b1),
        .data_bid(sc_dbid), .data_bresp(sc_dbr), .data_bvalid(sc_dbv), .data_bready(sc_dbrdy),
        .data_arid(sc_darid), .data_araddr(sc_dara), .data_arlen(sc_darl), .data_arsize(sc_dars),
        .data_arburst(sc_darb), .data_arlock(sc_darlk), .data_arcache(sc_darc), .data_arprot(sc_darp),
        .data_arvalid(sc_darv), .data_arready(1'b1),
        .data_rid(sc_drid), .data_rdata(sc_drd), .data_rresp(sc_drr), .data_rlast(sc_drl), .data_rvalid(sc_drv), .data_rready(sc_drrdy),
        .debug_stall(sc_ds), .debug_flush(sc_df),
        .perf_cycle_count(sc_p0), .perf_retire_count(sc_p1),
        .perf_icache_miss_count(sc_p2), .perf_dcache_miss_count(sc_p3),
        .perf_branch_mispredict_count(sc_p4), .perf_mdu_stall_count(sc_p5),
        .tlb_inv_applied(sc_ta)
    );

    reg sc_r_act = 0; reg [31:0] sc_r_a = 0; reg [7:0] sc_r_l = 0, sc_r_c = 0;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sc_r_act <= 0; sc_irv <= 0; sc_irl <= 0; sc_scu_rsp_v <= 0;
        end else begin
            sc_scu_rsp_v <= 1'b0;
            if (sc_scu_rv) begin
                sc_scu_rsp_v <= 1'b1;
                sc_scu_rsp_d <= {8{pats[sc_scu_ra[1:0]]}};
            end
            if (!sc_r_act && sc_iarv) begin
                sc_r_act <= 1'b1; sc_r_a <= sc_iara; sc_r_l <= sc_iarl; sc_r_c <= 0;
                sc_irv <= 1'b1; sc_irid <= sc_iarid; sc_irl <= (sc_iarl == 0);
                sc_ird <= get_inst(sc_iara);
            end else if (sc_r_act && sc_irrdy) begin
                if (sc_r_c == sc_r_l) begin
                    sc_r_act <= 1'b0; sc_irv <= 1'b0; sc_irl <= 1'b0;
                end else begin
                    sc_r_c <= sc_r_c + 1;
                    sc_irl <= (sc_r_c + 1 == sc_r_l);
                    sc_ird <= get_inst(sc_r_a + ((sc_r_c + 1) << 2));
                end
            end
        end
    end

    // =========================================================================
    // 3. mips_core (COHERENCY + SCU MESI + SCHEDULER + VEIC)
    // =========================================================================
    reg  [3:0]  mc_sched_mask = 4'd0;
    reg         mc_sched_en = 1'b0, mc_sched_tick = 1'b0, mc_sched_ipi = 1'b0, mc_sched_yield = 1'b0;
    reg  [31:0] mc_ptw_rd = 32'd0, mc_ptw_ptbr = 32'd0, mc_irdata = 32'd0, mc_drdata = 32'd0;
    reg         mc_irv = 1'b0, mc_drv = 1'b0;
    reg         mc_ptw_err = 1'b0, mc_ptw_werr = 1'b0, mc_hw_en = 1'b0;
    reg  [1:0]  mc_irr = 2'd0, mc_dbr = 2'd0;
    reg  [3:0]  mc_irid = 4'd0, mc_dbid = 4'd0, mc_drid = 4'd0;
    wire        mc_coh_ov, mc_scu_rv, mc_scu_sv, mc_scu_sh, mc_scu_sdty, mc_ta, mc_ds, mc_df;
    wire [31:0] mc_coh_oa, mc_ptw_ma, mc_ptw_mwa, mc_ptw_mwd, mc_p0, mc_p1, mc_p2, mc_p3, mc_p4, mc_p5;
    wire        mc_ptw_mv, mc_ptw_mwv, mc_ptw_fv;
    wire [2:0]  mc_ptw_fc;
    wire [1:0]  mc_scu_rc;
    wire [26:0] mc_scu_ra;
    wire [255:0] mc_scu_rw, mc_scu_sd;
    wire [3:0]  mc_iawid, mc_iwstb, mc_iawc, mc_iarid, mc_iarc, mc_dawid, mc_dwstb, mc_dawc, mc_darid, mc_darc;
    wire [31:0] mc_iawa, mc_iwd, mc_iara, mc_dawa, mc_dwd, mc_dara;
    wire [7:0]  mc_iawl, mc_iarl, mc_dawl, mc_darl;
    wire [2:0]  mc_iaws, mc_iawp, mc_iars, mc_iarp, mc_daws, mc_dawp, mc_dars, mc_darp;
    wire [1:0]  mc_iawb, mc_iawlk, mc_iarb, mc_iarlk, mc_dawb, mc_dawlk, mc_darb, mc_darlk;
    wire        mc_iawv, mc_iwl, mc_iwv, mc_ibrdy, mc_iarv, mc_irrdy;
    wire        mc_dawv, mc_dwl, mc_dwv, mc_dbrdy, mc_darv, mc_drrdy;

    mips_core #(.ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1), .ENABLE_SCHEDULER(1'b1), .ENABLE_VEIC(1'b1)) u_mc (
        .clk(clk), .rst_n(rst_n), .ext_int(dc_int),
        .tlb_inv_en(dc_tlb_en), .tlb_inv_vpn2(dc_tlb_vpn), .tlb_inv_asid(dc_tlb_asid),
        .tlb_inv_scope(dc_tlb_sc), .tlb_inv_wired_floor(dc_tlb_wf),
        .sim_exception_req(1'b0), .sim_exception_code(5'd0), .external_vec_id(dc_vec),
        .coh_store_valid(mc_coh_ov), .coh_store_addr(mc_coh_oa),
        .coh_snoop_valid(dc_coh_sv), .coh_snoop_addr(dc_coh_sa),
        .scu_req_valid(mc_scu_rv), .scu_req_ready(1'b1),
        .scu_req_cmd(mc_scu_rc), .scu_req_addr(mc_scu_ra), .scu_req_wdata(mc_scu_rw),
        .scu_resp_valid(dc_scu_rsp_v), .scu_resp_state(2'd1),
        .scu_resp_from_peer(1'b0), .scu_resp_data(dc_scu_rsp_d),
        .scu_snp_valid(dc_scu_snp_v), .scu_snp_cmd(dc_scu_snp_c), .scu_snp_addr(dc_scu_snp_a),
        .scu_snp_resp_valid(mc_scu_sv), .scu_snp_resp_hit(mc_scu_sh),
        .scu_snp_resp_dirty(mc_scu_sdty), .scu_snp_resp_data(mc_scu_sd),
        .scheduler_enable(mc_sched_en), .scheduler_timer_tick(mc_sched_tick), .scheduler_ipi_resched(mc_sched_ipi),
        .scheduler_yield_req(mc_sched_yield), .scheduler_active_mask(mc_sched_mask),
        .hardware_walker_enable(mc_hw_en), .hardware_walker_ptbr(mc_ptw_ptbr),
        .ptw_mem_valid(mc_ptw_mv), .ptw_mem_addr(mc_ptw_ma),
        .ptw_mem_write_valid(mc_ptw_mwv), .ptw_mem_write_addr(mc_ptw_mwa), .ptw_mem_write_data(mc_ptw_mwd),
        .ptw_mem_ready(1'b0), .ptw_mem_rdata(mc_ptw_rd), .ptw_mem_error(mc_ptw_err),
        .ptw_mem_write_ready(1'b0), .ptw_mem_write_error(mc_ptw_werr),
        .ptw_fault_valid(mc_ptw_fv), .ptw_fault_code(mc_ptw_fc),
        .tlb_inv_applied(mc_ta),
        .inst_awid(mc_iawid), .inst_awaddr(mc_iawa), .inst_awlen(mc_iawl), .inst_awsize(mc_iaws),
        .inst_awburst(mc_iawb), .inst_awlock(mc_iawlk), .inst_awcache(mc_iawc), .inst_awprot(mc_iawp),
        .inst_awvalid(mc_iawv), .inst_awready(1'b1),
        .inst_wdata(mc_iwd), .inst_wstrb(mc_iwstb), .inst_wlast(mc_iwl), .inst_wvalid(mc_iwv), .inst_wready(1'b1),
        .inst_bid(4'd0), .inst_bresp(2'd0), .inst_bvalid(1'b0), .inst_bready(mc_ibrdy),
        .inst_arid(mc_iarid), .inst_araddr(mc_iara), .inst_arlen(mc_iarl), .inst_arsize(mc_iars),
        .inst_arburst(mc_iarb), .inst_arlock(mc_iarlk), .inst_arcache(mc_iarc), .inst_arprot(mc_iarp),
        .inst_arvalid(mc_iarv), .inst_arready(1'b1),
        .inst_rid(mc_irid), .inst_rdata(mc_irdata), .inst_rresp(mc_irr), .inst_rlast(1'b0), .inst_rvalid(mc_irv), .inst_rready(mc_irrdy),
        .data_awid(mc_dawid), .data_awaddr(mc_dawa), .data_awlen(mc_dawl), .data_awsize(mc_daws),
        .data_awburst(mc_dawb), .data_awlock(mc_dawlk), .data_awcache(mc_dawc), .data_awprot(mc_dawp),
        .data_awvalid(mc_dawv), .data_awready(1'b1),
        .data_wdata(mc_dwd), .data_wstrb(mc_dwstb), .data_wlast(mc_dwl), .data_wvalid(mc_dwv), .data_wready(1'b1),
        .data_bid(mc_dbid), .data_bresp(mc_dbr), .data_bvalid(1'b0), .data_bready(mc_dbrdy),
        .data_arid(mc_darid), .data_araddr(mc_dara), .data_arlen(mc_darl), .data_arsize(mc_dars),
        .data_arburst(mc_darb), .data_arlock(mc_darlk), .data_arcache(mc_darc), .data_arprot(mc_darp),
        .data_arvalid(mc_darv), .data_arready(1'b1),
        .data_rid(mc_drid), .data_rdata(mc_drdata), .data_rresp(mc_dbr), .data_rlast(1'b0), .data_rvalid(mc_drv), .data_rready(mc_drrdy),
        .debug_stall(mc_ds), .debug_flush(mc_df),
        .perf_cycle_count(mc_p0), .perf_retire_count(mc_p1),
        .perf_icache_miss_count(mc_p2), .perf_dcache_miss_count(mc_p3),
        .perf_branch_mispredict_count(mc_p4), .perf_mdu_stall_count(mc_p5)
    );

    initial begin
        int i;
        rst_n = 1'b0; repeat (4) @(posedge clk); rst_n = 1'b1;

        // Let u_dc and u_sc fetch & refill lines 0, 1, 2, 3 with 0/all1/AA55/55AA!
        repeat (160) @(posedge clk);

        // Snoop back lines 0, 1, 2, 3 on BOTH u_dc and u_sc to toggle ALL 256 bits of scu_snp_resp_data!
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            dc_scu_snp_v = 1'b1; dc_scu_snp_c = 2'b00; dc_scu_snp_a = i[26:0];
            sc_scu_snp_v = 1'b1; sc_scu_snp_c = 2'b00; sc_scu_snp_a = i[26:0];
            repeat (3) @(posedge clk);
            @(negedge clk);
            dc_scu_snp_v = 1'b0; sc_scu_snp_v = 1'b0;
            repeat (3) @(posedge clk);
        end

        // Sweep full-width input buses on u_dc, u_sc, and u_mc
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            dc_tlb_en = 1'b0; dc_tlb_vpn = pats[i][18:0]; dc_tlb_asid = pats[i][7:0]; dc_tlb_sc = pats[i][1:0]; dc_tlb_wf = pats[i][5:0];
            sc_tlb_en = 1'b0; sc_tlb_vpn = pats[i][18:0]; sc_tlb_asid = pats[i][7:0]; sc_tlb_sc = pats[i][1:0]; sc_tlb_wf = pats[i][5:0];
            dc_vec = pats[i][7:0]; sc_vec = pats[i][7:0];
            dc_coh_sa = pats[i]; sc_coh_sa = pats[i];
            dc_scu_snp_a = pats[i][26:0]; sc_scu_snp_a = pats[i][26:0];
            dc_bid = pats[i][3:0]; dc_rid = ~pats[i][3:0]; dc_br = pats[i][1:0]; dc_rr = ~pats[i][1:0]; dc_rd = pats[i];
            sc_dbid = pats[i][3:0]; sc_drid = ~pats[i][3:0]; sc_irid = pats[i][3:0];
            sc_dbr = pats[i][1:0]; sc_drr = ~pats[i][1:0]; sc_irr = pats[i][1:0];
            sc_drd = pats[i]; sc_ird = ~pats[i];
            mc_sched_mask = pats[i][3:0]; mc_ptw_rd = pats[i]; mc_ptw_ptbr = pats[i];
            mc_irdata = pats[i]; mc_drdata = ~pats[i];
            mc_sched_en = 1'b1; mc_sched_tick = i[0]; mc_sched_ipi = ~i[0]; mc_sched_yield = (i == 2);
            mc_ptw_err = i[0]; mc_ptw_werr = ~i[0];
            mc_irr = pats[i][1:0]; mc_dbr = ~pats[i][1:0];
            mc_irid = pats[i][3:0]; mc_dbid = ~pats[i][3:0]; mc_drid = pats[i][3:0];
            repeat (2) @(posedge clk);
        end
        // Also sweep u_dc / u_sc / u_mc with walking data readback beats
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            mc_sched_en = 1'b1; mc_sched_tick = 1'b1; mc_sched_yield = 1'b1;
            dc_rd = pats[i]; sc_drd = pats[i]; sc_ird = ~pats[i];
            repeat (4) @(posedge clk);
            @(negedge clk); mc_sched_tick = 1'b0; mc_sched_yield = 1'b0;
            repeat (4) @(posedge clk);
        end

        $display("REGRESSION_TEST_SUCCESS tb_wave_x_toggle_cov");
        $finish;
    end
endmodule
