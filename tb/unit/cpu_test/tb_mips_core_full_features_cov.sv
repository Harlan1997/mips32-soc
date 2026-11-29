`timescale 1ns/1ps
`include "soc_config.vh"

module tb_mips_core_full_features_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst_n = 1'b0;
    integer i, p, g;
    reg [31:0] pats [0:3];

    // =========================================================================
    // 1. mips_regfile: Full 16-bank x r1..r31 genuine 32-bit toggle + bypass + save/restore
    // =========================================================================
    reg         rf_we = 0, rf_swe = 0, rf_csave = 0, rf_crest = 0;
    reg  [4:0]  rf_ra1 = 0, rf_ra2 = 0, rf_wa = 0, rf_sra = 0, rf_swa = 0;
    reg  [3:0]  rf_cset = 0, rf_pset = 0, rf_sws = 0, rf_crset = 0;
    reg  [31:0] rf_wd = 0, rf_swd = 0;
    reg  [1023:0]  rf_crd = 0;
    reg  [16383:0] rf_crsd = 0;
    wire [31:0] rf_rd1, rf_rd2, rf_srd;
    wire        rf_csd, rf_crdone;
    wire [1023:0]  rf_csd_out;
    wire [16383:0] rf_cssd_out;

    mips_regfile u_rf (
        .clk(clk), .rst_n(rst_n),
        .raddr1(rf_ra1), .rdata1(rf_rd1), .raddr2(rf_ra2), .rdata2(rf_rd2),
        .waddr(rf_wa), .wdata(rf_wd), .we(rf_we),
        .current_set(rf_cset), .previous_set(rf_pset),
        .shadow_raddr(rf_sra), .shadow_rdata(rf_srd),
        .shadow_we(rf_swe), .shadow_wset(rf_sws), .shadow_waddr(rf_swa), .shadow_wdata(rf_swd),
        .ctx_save_req(rf_csave), .ctx_save_done(rf_csd), .ctx_save_data(rf_csd_out), .ctx_save_srs_data(rf_cssd_out),
        .ctx_restore_req(rf_crest), .ctx_restore_data(rf_crd), .ctx_restore_srs_data(rf_crsd),
        .ctx_restore_set(rf_crset), .ctx_restore_done(rf_crdone)
    );

    // =========================================================================
    // 2. mips_perf_counters
    // =========================================================================
    reg  pf_en = 0, pf_clr = 0, pf_ret = 0, pf_icm = 0, pf_dcm = 0, pf_bm = 0, pf_ms = 0;
    wire [31:0] pf_cyc, pf_retc, pf_icmc, pf_dcmc, pf_bmc, pf_msc;
    mips_perf_counters u_perf (
        .clk(clk), .rst_n(rst_n), .enable(pf_en), .clear(pf_clr),
        .retire_event(pf_ret), .icache_miss_event(pf_icm), .dcache_miss_event(pf_dcm),
        .branch_mispredict_event(pf_bm), .mdu_stall_event(pf_ms),
        .cycle_count(pf_cyc), .retire_count(pf_retc), .icache_miss_count(pf_icmc),
        .dcache_miss_count(pf_dcmc), .branch_mispredict_count(pf_bmc), .mdu_stall_count(pf_msc)
    );

    // =========================================================================
    // 3. soc_debug_subsystem (wraps jtag_debug_top)
    // =========================================================================
    reg  dbg_tck = 0, dbg_tms = 1, dbg_tdi = 0;
    wire dbg_tdo;
    wire [3:0]  dbg_awid, dbg_wstrb, dbg_awcache, dbg_arid, dbg_arcache;
    wire [31:0] dbg_awaddr, dbg_wdata, dbg_araddr;
    wire [7:0]  dbg_awlen, dbg_arlen;
    wire [2:0]  dbg_awsize, dbg_awprot, dbg_arsize, dbg_arprot;
    wire [1:0]  dbg_awburst, dbg_awlock, dbg_arburst, dbg_arlock;
    wire        dbg_awvalid, dbg_wlast, dbg_wvalid, dbg_bready, dbg_arvalid, dbg_rready;
    reg         dbg_awready = 1, dbg_wready = 1, dbg_bvalid = 0, dbg_arready = 1, dbg_rvalid = 0, dbg_rlast = 0;
    reg  [1:0]  dbg_bresp = 0, dbg_rresp = 0;
    reg  [31:0] dbg_rdata = 0, dbg_rdata_pat = 32'h0;
    reg         dbg_inj_err = 0;

    soc_debug_subsystem u_dbg (
        .clk(clk), .rst_n(rst_n),
        .tck(dbg_tck), .trst_n(rst_n), .tms(dbg_tms), .tdi(dbg_tdi), .tdo(dbg_tdo),
        .m_awid(dbg_awid), .m_awaddr(dbg_awaddr), .m_awlen(dbg_awlen), .m_awsize(dbg_awsize),
        .m_awburst(dbg_awburst), .m_awlock(dbg_awlock), .m_awcache(dbg_awcache), .m_awprot(dbg_awprot),
        .m_awvalid(dbg_awvalid), .m_awready(dbg_awready),
        .m_wdata(dbg_wdata), .m_wstrb(dbg_wstrb), .m_wlast(dbg_wlast), .m_wvalid(dbg_wvalid), .m_wready(dbg_wready),
        .m_bid(dbg_awid), .m_bresp(dbg_bresp), .m_bvalid(dbg_bvalid), .m_bready(dbg_bready),
        .m_arid(dbg_arid), .m_araddr(dbg_araddr), .m_arlen(dbg_arlen), .m_arsize(dbg_arsize),
        .m_arburst(dbg_arburst), .m_arlock(dbg_arlock), .m_arcache(dbg_arcache), .m_arprot(dbg_arprot),
        .m_arvalid(dbg_arvalid), .m_arready(dbg_arready),
        .m_rid(dbg_arid), .m_rdata(dbg_rdata), .m_rresp(dbg_rresp), .m_rlast(dbg_rlast), .m_rvalid(dbg_rvalid), .m_rready(dbg_rready)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dbg_bvalid <= 0; dbg_rvalid <= 0; dbg_rlast <= 0; dbg_rdata <= 0; dbg_bresp <= 0; dbg_rresp <= 0;
        end else begin
            if (dbg_bvalid && dbg_bready) dbg_bvalid <= 0;
            if (dbg_rvalid && dbg_rready) begin dbg_rvalid <= 0; dbg_rlast <= 0; end
            if (dbg_wvalid && dbg_wready && dbg_wlast) begin
                dbg_bvalid <= 1'b1; dbg_bresp <= dbg_inj_err ? 2'b10 : 2'b00;
            end
            if (dbg_arvalid && dbg_arready) begin
                dbg_rvalid <= 1'b1; dbg_rlast <= 1'b1; dbg_rdata <= dbg_rdata_pat; dbg_rresp <= dbg_inj_err ? 2'b10 : 2'b00;
            end
        end
    end

    task automatic dbg_tick(input tms_i, input tdi_i);
        begin
            dbg_tms = tms_i; dbg_tdi = tdi_i; #20; dbg_tck = 1'b1; #20; dbg_tck = 1'b0; #20;
        end
    endtask

    task automatic dbg_wr_ir(input [3:0] ir_i);
        integer k;
        begin
            dbg_tick(1, 0); dbg_tick(1, 0); dbg_tick(0, 0); dbg_tick(0, 0);
            for (k = 0; k < 4; k = k + 1) dbg_tick((k == 3), ir_i[k]);
            dbg_tick(1, 0); dbg_tick(0, 0);
        end
    endtask

    task automatic dbg_wr_dr65(input [64:0] dr_i);
        integer k;
        begin
            dbg_tick(1, 0); dbg_tick(0, 0); dbg_tick(0, 0);
            for (k = 0; k < 65; k = k + 1) dbg_tick((k == 64), dr_i[k]);
            dbg_tick(1, 0); dbg_tick(0, 0);
        end
    endtask

    // =========================================================================
    // 4. mips_core (COHERENCY=1, SCHEDULER=1, VEIC=1, PERF_COUNTERS=1)
    // =========================================================================
    reg         c_rst_n = 0;
    reg  [5:0]  c_ext_int = 0;
    reg         c_tlb_ie = 0, c_sim_ex = 0, c_coh_sv = 0;
    reg  [18:0] c_tlb_vpn2 = 0;
    reg  [7:0]  c_tlb_asid = 0, c_vec_id = 0;
    reg  [1:0]  c_tlb_sc = 0;
    reg  [5:0]  c_tlb_fl = 0;
    reg  [4:0]  c_sim_code = 0;
    reg  [31:0] c_coh_sa = 0, c_ptbr = 32'h0001_0000;
    reg         c_sch_en = 0, c_sch_tmr = 0, c_sch_ipi = 0, c_sch_yld = 0, c_hw_en = 0;
    reg  [3:0]  c_sch_mask = 4'b0001;
    reg         c_ptw_rr = 1, c_ptw_err = 0, c_ptw_wr = 1, c_ptw_werr = 0;
    reg  [31:0] c_ptw_rd = 0;
    wire        c_coh_v, c_ptw_mv, c_ptw_wv, c_ptw_fv, c_tlb_app;
    wire [31:0] c_coh_a, c_ptw_ma, c_ptw_wa, c_ptw_wd;
    wire [2:0]  c_ptw_fc;

    wire [3:0]  ci_awid, ci_wstrb, ci_awcache, ci_arid, ci_arcache;
    wire [31:0] ci_awaddr, ci_wdata, ci_araddr;
    wire [7:0]  ci_awlen, ci_arlen;
    wire [2:0]  ci_awsize, ci_awprot, ci_arsize, ci_arprot;
    wire [1:0]  ci_awburst, ci_awlock, ci_arburst, ci_arlock;
    wire        ci_awvalid, ci_wlast, ci_wvalid, ci_bready, ci_arvalid, ci_rready;
    reg         ci_rvalid = 0, ci_rlast = 0;
    reg  [31:0] ci_rdata = 0;

    wire [3:0]  cd_awid, cd_wstrb, cd_awcache, cd_arid, cd_arcache;
    wire [31:0] cd_awaddr, cd_wdata, cd_araddr;
    wire [7:0]  cd_awlen, cd_arlen;
    wire [2:0]  cd_awsize, cd_awprot, cd_arsize, cd_arprot;
    wire [1:0]  cd_awburst, cd_awlock, cd_arburst, cd_arlock;
    wire        cd_awvalid, cd_wlast, cd_wvalid, cd_bready, cd_arvalid, cd_rready;
    reg         cd_bvalid = 0, cd_rvalid = 0, cd_rlast = 0;
    reg  [31:0] cd_rdata = 0;
    wire        c_dst, c_dfl;
    wire [31:0] c_pc0, c_pc1, c_pc2, c_pc3, c_pc4, c_pc5;

    mips_core #(
        .ENABLE_COHERENCY(1'b1), .ENABLE_SCHEDULER(1'b1),
        .ENABLE_VEIC(1'b1), .CPUNUM(10'd1), .ENABLE_PERF_COUNTERS(1'b1)
    ) u_core (
        .clk(clk), .rst_n(c_rst_n), .ext_int(c_ext_int),
        .tlb_inv_en(c_tlb_ie), .tlb_inv_vpn2(c_tlb_vpn2), .tlb_inv_asid(c_tlb_asid),
        .tlb_inv_scope(c_tlb_sc), .tlb_inv_wired_floor(c_tlb_fl),
        .sim_exception_req(c_sim_ex), .sim_exception_code(c_sim_code),
        .external_vec_id(c_vec_id),
        .coh_store_valid(c_coh_v), .coh_store_addr(c_coh_a),
        .coh_snoop_valid(c_coh_sv), .coh_snoop_addr(c_coh_sa),
        .scheduler_enable(c_sch_en), .scheduler_timer_tick(c_sch_tmr),
        .scheduler_ipi_resched(c_sch_ipi), .scheduler_yield_req(c_sch_yld),
        .scheduler_active_mask(c_sch_mask),
        .hardware_walker_enable(c_hw_en), .hardware_walker_ptbr(c_ptbr),
        .ptw_mem_valid(c_ptw_mv), .ptw_mem_addr(c_ptw_ma),
        .ptw_mem_write_valid(c_ptw_wv), .ptw_mem_write_addr(c_ptw_wa), .ptw_mem_write_data(c_ptw_wd),
        .ptw_mem_ready(c_ptw_rr), .ptw_mem_rdata(c_ptw_rd), .ptw_mem_error(c_ptw_err),
        .ptw_mem_write_ready(c_ptw_wr), .ptw_mem_write_error(c_ptw_werr),
        .ptw_fault_valid(c_ptw_fv), .ptw_fault_code(c_ptw_fc), .tlb_inv_applied(c_tlb_app),
        .inst_awid(ci_awid), .inst_awaddr(ci_awaddr), .inst_awlen(ci_awlen), .inst_awsize(ci_awsize),
        .inst_awburst(ci_awburst), .inst_awlock(ci_awlock), .inst_awcache(ci_awcache), .inst_awprot(ci_awprot),
        .inst_awvalid(ci_awvalid), .inst_awready(1'b1),
        .inst_wdata(ci_wdata), .inst_wstrb(ci_wstrb), .inst_wlast(ci_wlast), .inst_wvalid(ci_wvalid), .inst_wready(1'b1),
        .inst_bid(4'd0), .inst_bresp(2'b00), .inst_bvalid(1'b0), .inst_bready(ci_bready),
        .inst_arid(ci_arid), .inst_araddr(ci_araddr), .inst_arlen(ci_arlen), .inst_arsize(ci_arsize),
        .inst_arburst(ci_arburst), .inst_arlock(ci_arlock), .inst_arcache(ci_arcache), .inst_arprot(ci_arprot),
        .inst_arvalid(ci_arvalid), .inst_arready(1'b1),
        .inst_rid(ci_arid), .inst_rdata(ci_rdata), .inst_rresp(2'b00), .inst_rlast(ci_rlast), .inst_rvalid(ci_rvalid), .inst_rready(ci_rready),
        .data_awid(cd_awid), .data_awaddr(cd_awaddr), .data_awlen(cd_awlen), .data_awsize(cd_awsize),
        .data_awburst(cd_awburst), .data_awlock(cd_awlock), .data_awcache(cd_awcache), .data_awprot(cd_awprot),
        .data_awvalid(cd_awvalid), .data_awready(1'b1),
        .data_wdata(cd_wdata), .data_wstrb(cd_wstrb), .data_wlast(cd_wlast), .data_wvalid(cd_wvalid), .data_wready(1'b1),
        .data_bid(cd_awid), .data_bresp(2'b00), .data_bvalid(cd_bvalid), .data_bready(cd_bready),
        .data_arid(cd_arid), .data_araddr(cd_araddr), .data_arlen(cd_arlen), .data_arsize(cd_arsize),
        .data_arburst(cd_arburst), .data_arlock(cd_arlock), .data_arcache(cd_arcache), .data_arprot(cd_arprot),
        .data_arvalid(cd_arvalid), .data_arready(1'b1),
        .data_rid(cd_arid), .data_rdata(cd_rdata), .data_rresp(2'b00), .data_rlast(cd_rlast), .data_rvalid(cd_rvalid), .data_rready(cd_rready),
        .debug_stall(c_dst), .debug_flush(c_dfl),
        .perf_cycle_count(c_pc0), .perf_retire_count(c_pc1), .perf_icache_miss_count(c_pc2),
        .perf_dcache_miss_count(c_pc3), .perf_branch_mispredict_count(c_pc4), .perf_mdu_stall_count(c_pc5)
    );

    reg [31:0] prog [0:1023];
    reg [7:0]  ci_rcnt = 0, cd_rcnt = 0;
    reg [7:0]  ci_rlen = 0, cd_rlen = 0;
    reg [31:0] ci_rbase = 0, cd_rbase = 0;
    reg [31:0] cd_mem [0:255];

    always @(posedge clk or negedge c_rst_n) begin
        if (!c_rst_n) begin
            ci_rvalid <= 0; ci_rlast <= 0; cd_bvalid <= 0; cd_rvalid <= 0; cd_rlast <= 0;
        end else begin
            if (ci_arvalid) begin
                ci_rvalid <= 1'b1; ci_rcnt <= 0; ci_rlen <= ci_arlen; ci_rbase <= ci_araddr;
                ci_rdata <= prog[ci_araddr[11:2]]; ci_rlast <= (ci_arlen == 0);
            end else if (ci_rvalid && ci_rready) begin
                if (ci_rcnt == ci_rlen) begin ci_rvalid <= 0; ci_rlast <= 0; end
                else begin
                    ci_rcnt <= ci_rcnt + 1'b1;
                    ci_rdata <= prog[(ci_rbase[11:2] + ci_rcnt + 1) & 10'h3FF];
                    ci_rlast <= ((ci_rcnt + 1'b1) == ci_rlen);
                end
            end
            if (cd_bvalid && cd_bready) cd_bvalid <= 0;
            if (cd_wvalid && cd_wlast) begin
                cd_bvalid <= 1'b1; cd_mem[cd_awaddr[9:2]] <= cd_wdata;
            end
            if (cd_arvalid) begin
                cd_rvalid <= 1'b1; cd_rcnt <= 0; cd_rlen <= cd_arlen; cd_rbase <= cd_araddr;
                cd_rdata <= cd_mem[(cd_araddr[9:2]) & 8'hFF]; cd_rlast <= (cd_arlen == 0);
            end else if (cd_rvalid && cd_rready) begin
                if (cd_rcnt == cd_rlen) begin cd_rvalid <= 0; cd_rlast <= 0; end
                else begin
                    cd_rcnt <= cd_rcnt + 1'b1;
                    cd_rdata <= cd_mem[(cd_rbase[9:2] + cd_rcnt + 1) & 8'hFF];
                    cd_rlast <= ((cd_rcnt + 1'b1) == cd_rlen);
                end
            end
        end
    end

    // =========================================================================
    // 5. soc_core_subsystem (exercises PTW <-> D$ AXI arbitration & backpressure)
    // =========================================================================
    reg         s_cpu_int = 0, s_tlb_ie = 0, s_coh_sv = 0;
    reg  [7:0]  s_vec_id = 0, s_tlb_asid = 0;
    reg  [18:0] s_tlb_vpn2 = 0;
    reg  [1:0]  s_tlb_sc = 0;
    reg  [5:0]  s_tlb_fl = 0;
    reg  [31:0] s_coh_sa = 0;
    wire        s_coh_v, s_tlb_app, s_dst, s_dfl;
    wire [31:0] s_coh_a, s_pc0, s_pc1, s_pc2, s_pc3, s_pc4, s_pc5;

    wire [3:0]  si_awid, si_wstrb, si_awcache, si_arid, si_arcache;
    wire [31:0] si_awaddr, si_wdata, si_araddr;
    wire [7:0]  si_awlen, si_arlen;
    wire [2:0]  si_awsize, si_awprot, si_arsize, si_arprot;
    wire [1:0]  si_awburst, si_awlock, si_arburst, si_arlock;
    wire        si_awvalid, si_wlast, si_wvalid, si_bready, si_arvalid, si_rready;
    reg         si_rvalid = 0, si_rlast = 0;
    reg  [31:0] si_rdata = 0;

    wire [3:0]  sd_awid, sd_wstrb, sd_awcache, sd_arid, sd_arcache;
    wire [31:0] sd_awaddr, sd_wdata, sd_araddr;
    wire [7:0]  sd_awlen, sd_arlen;
    wire [2:0]  sd_awsize, sd_awprot, sd_arsize, sd_arprot;
    wire [1:0]  sd_awburst, sd_awlock, sd_arburst, sd_arlock;
    wire        sd_awvalid, sd_wlast, sd_wvalid, sd_bready, sd_arvalid, sd_rready;
    reg         sd_awr = 1, sd_wr = 1, sd_arr = 1;
    reg         sd_bvalid = 0, sd_rvalid = 0, sd_rlast = 0;
    reg  [1:0]  sd_bresp = 0, sd_rresp = 0;
    reg  [31:0] sd_rdata = 0;
    reg         sd_inj_berr = 0, sd_inj_rerr = 0;

    soc_core_subsystem #(
        .ENABLE_COHERENCY(1'b1), .ENABLE_VEIC(1'b1),
        .ENABLE_HARDWARE_WALKER(1'b1), .HARDWARE_WALKER_PTBR(32'h0001_0000)
    ) u_sub (
        .clk(clk), .rst_n(c_rst_n),
        .cpu_int(s_cpu_int), .external_vec_id(s_vec_id),
        .tlb_inv_en(s_tlb_ie), .tlb_inv_vpn2(s_tlb_vpn2), .tlb_inv_asid(s_tlb_asid),
        .tlb_inv_scope(s_tlb_sc), .tlb_inv_wired_floor(s_tlb_fl),
        .coh_store_valid(s_coh_v), .coh_store_addr(s_coh_a),
        .coh_snoop_valid(s_coh_sv), .coh_snoop_addr(s_coh_sa),
        .inst_awid(si_awid), .inst_awaddr(si_awaddr), .inst_awlen(si_awlen), .inst_awsize(si_awsize),
        .inst_awburst(si_awburst), .inst_awlock(si_awlock), .inst_awcache(si_awcache), .inst_awprot(si_awprot),
        .inst_awvalid(si_awvalid), .inst_awready(1'b1),
        .inst_wdata(si_wdata), .inst_wstrb(si_wstrb), .inst_wlast(si_wlast), .inst_wvalid(si_wvalid), .inst_wready(1'b1),
        .inst_bid(4'd0), .inst_bresp(2'b00), .inst_bvalid(1'b0), .inst_bready(si_bready),
        .inst_arid(si_arid), .inst_araddr(si_araddr), .inst_arlen(si_arlen), .inst_arsize(si_arsize),
        .inst_arburst(si_arburst), .inst_arlock(si_arlock), .inst_arcache(si_arcache), .inst_arprot(si_arprot),
        .inst_arvalid(si_arvalid), .inst_arready(1'b1),
        .inst_rid(si_arid), .inst_rdata(si_rdata), .inst_rresp(2'b00), .inst_rlast(si_rlast), .inst_rvalid(si_rvalid), .inst_rready(si_rready),
        .data_awid(sd_awid), .data_awaddr(sd_awaddr), .data_awlen(sd_awlen), .data_awsize(sd_awsize),
        .data_awburst(sd_awburst), .data_awlock(sd_awlock), .data_awcache(sd_awcache), .data_awprot(sd_awprot),
        .data_awvalid(sd_awvalid), .data_awready(sd_awr),
        .data_wdata(sd_wdata), .data_wstrb(sd_wstrb), .data_wlast(sd_wlast), .data_wvalid(sd_wvalid), .data_wready(sd_wr),
        .data_bid(sd_awid), .data_bresp(sd_bresp), .data_bvalid(sd_bvalid), .data_bready(sd_bready),
        .data_arid(sd_arid), .data_araddr(sd_araddr), .data_arlen(sd_arlen), .data_arsize(sd_arsize),
        .data_arburst(sd_arburst), .data_arlock(sd_arlock), .data_arcache(sd_arcache), .data_arprot(sd_arprot),
        .data_arvalid(sd_arvalid), .data_arready(sd_arr),
        .data_rid(sd_arid), .data_rdata(sd_rdata), .data_rresp(sd_rresp), .data_rlast(sd_rlast), .data_rvalid(sd_rvalid), .data_rready(sd_rready),
        .debug_stall(s_dst), .debug_flush(s_dfl),
        .perf_cycle_count(s_pc0), .perf_retire_count(s_pc1), .perf_icache_miss_count(s_pc2),
        .perf_dcache_miss_count(s_pc3), .perf_branch_mispredict_count(s_pc4), .perf_mdu_stall_count(s_pc5),
        .tlb_inv_applied(s_tlb_app)
    );

    reg [31:0] sub_prog [0:7];
    reg [7:0] si_rcnt = 0, si_rlen = 0, sd_rcnt = 0, sd_rlen = 0;
    reg [31:0] si_rbase = 0;
    always @(posedge clk or negedge c_rst_n) begin
        if (!c_rst_n) begin
            si_rvalid <= 0; si_rlast <= 0; sd_bvalid <= 0; sd_rvalid <= 0; sd_rlast <= 0;
        end else begin
            if (si_arvalid) begin
                si_rvalid <= 1'b1; si_rcnt <= 0; si_rlen <= si_arlen; si_rbase <= si_araddr;
                si_rdata <= sub_prog[si_araddr[4:2]];
                si_rlast <= (si_arlen == 0);
            end else if (si_rvalid && si_rready) begin
                if (si_rcnt == si_rlen) begin si_rvalid <= 0; si_rlast <= 0; end
                else begin
                    si_rcnt <= si_rcnt + 1'b1;
                    si_rdata <= sub_prog[(si_rbase[4:2] + si_rcnt + 1) & 3'h7];
                    si_rlast <= ((si_rcnt + 1'b1) == si_rlen);
                end
            end
            if (sd_bvalid && sd_bready) sd_bvalid <= 0;
            if (sd_wvalid && sd_wr && sd_wlast) begin
                sd_bvalid <= 1'b1; sd_bresp <= sd_inj_berr ? 2'b10 : 2'b00;
            end
            if (sd_arvalid && sd_arr) begin
                sd_rvalid <= 1'b1; sd_rcnt <= 0; sd_rlen <= sd_arlen;
                sd_rresp <= sd_inj_rerr ? 2'b10 : 2'b00;
                // Return valid L1 table at PTBR (0x0001_0000..), then valid leaf with A=0,D=0 at L2!
                sd_rdata <= (sd_araddr[19:12] == 8'h10) ? 32'h0020_0003 : 32'h1000_000F;
                sd_rlast <= (sd_arlen == 0);
            end else if (sd_rvalid && sd_rready) begin
                if (sd_rcnt == sd_rlen) begin sd_rvalid <= 0; sd_rlast <= 0; end
                else begin sd_rcnt <= sd_rcnt + 1'b1; sd_rlast <= ((sd_rcnt + 1'b1) == sd_rlen); end
            end
        end
    end

    // =========================================================================
    // 6. Standalone mips_cpu (for 16-bank ctx_restore_srs_gpr / ctx_save_srs_gpr full toggle)
    // =========================================================================
    reg         uc_creq = 0, uc_cres = 0, uc_ptv = 0;
    reg [31:0]  uc_cpc = 0, uc_cst = 0, uc_cpt = 0, uc_csr = 0, uc_cul = 0, uc_cfcsr = 0;
    reg [7:0]   uc_cas = 0;
    reg [3:0]   uc_cset = 0;
    reg [1023:0]  uc_cgpr = 0, uc_cfpr = 0, uc_cfprhi = 0;
    reg [16383:0] uc_csrs = 0;
    wire [1023:0]  uc_sgpr, uc_sfpr, uc_sfprhi;
    wire [16383:0] uc_ssrs;
    wire        uc_ir, uc_iu, uc_dr, uc_dw, uc_du, uc_da, uc_dcv, uc_dci, uc_pmv, uc_pwv, uc_pfv, uc_tia, uc_csdone, uc_crdone, uc_ds, uc_df, uc_if;
    wire [31:0] uc_ia, uc_da2, uc_dw2, uc_dca, uc_dctw, uc_pma, uc_pwa, uc_pwd, uc_sp, uc_ss, uc_spt, uc_ssr, uc_sul, uc_sf, uc_p0, uc_p1, uc_p2, uc_p3, uc_p4, uc_p5;
    wire [3:0]  uc_did, uc_dbe;
    wire [4:0]  uc_dco;
    wire [2:0]  uc_pfc;
    wire [7:0]  uc_sa;

    reg         uc_inst_dok_r = 1'b1, uc_data_dok_r = 1'b0, uc_data_cerr_r = 1'b0;
    reg [31:0]  uc_inst_rdata_r;
    always @(*) begin
        case (uc_ia[4:2])
            3'd0:    uc_inst_rdata_r = 32'h3C08_8000; // lui t0, 0x8000
            3'd1:    uc_inst_rdata_r = 32'h8D09_0000; // lw  t1, 0(t0)
            3'd2:    uc_inst_rdata_r = 32'h8D0A_0004; // lw  t2, 4(t0)
            3'd3:    uc_inst_rdata_r = 32'h1000_FFFF; // b   -4
            default: uc_inst_rdata_r = 32'h0000_0000;
        endcase
    end

    mips_cpu #(.ENABLE_VEIC(1'b1), .CPUNUM(10'd2), .ENABLE_PERF_COUNTERS(1'b1)) u_cpu (
        .clk(clk), .rst_n(c_rst_n),
        .inst_req(uc_ir), .inst_addr(uc_ia), .inst_uncacheable(uc_iu),
        .inst_addr_ok(1'b1), .inst_data_ok(uc_inst_dok_r), .inst_bus_error(1'b0), .inst_cache_error(1'b0), .inst_rdata(uc_inst_rdata_r),
        .data_req(uc_dr), .data_req_id(uc_did), .data_we(uc_dw), .data_addr(uc_da2), .data_wdata(uc_dw2), .data_be(uc_dbe),
        .data_uncacheable(uc_du), .data_atomic(uc_da), .data_cache_op_valid(uc_dcv), .data_cache_op(uc_dco),
        .data_cache_op_addr(uc_dca), .data_cache_op_is_icache(uc_dci), .data_cache_op_done(1'b0), .data_cache_op_error(1'b0),
        .data_addr_ok(1'b1), .data_data_ok(uc_data_dok_r), .data_resp_id(4'd0), .data_bus_error(1'b0), .data_cache_error(uc_data_cerr_r),
        .data_cache_tag_rdata(32'd0), .data_cache_tag_wdata(uc_dctw), .data_rdata(32'd0),
        .ext_int(6'd0), .tlb_inv_en(1'b0), .tlb_inv_vpn2(19'd0), .tlb_inv_asid(8'd0), .tlb_inv_scope(2'd0), .tlb_inv_wired_floor(6'd0),
        .sim_exception_req(1'b0), .sim_exception_code(5'd0), .external_vec_id(8'd0), .coh_snoop_valid(1'b0), .coh_snoop_addr(32'd0),
        .ctx_save_req(uc_creq), .ctx_save_done(uc_csdone), .ctx_save_pc(uc_sp), .ctx_save_status(uc_ss), .ctx_save_asid(uc_sa),
        .ctx_save_ptebase(uc_spt), .ctx_save_srsctl(uc_ssr), .ctx_save_userlocal(uc_sul),
        .ctx_save_gpr(uc_sgpr), .ctx_save_srs_gpr(uc_ssrs), .ctx_save_fpr(uc_sfpr), .ctx_save_fpr_hi(uc_sfprhi), .ctx_save_fcsr(uc_sf),
        .ctx_restore_req(uc_cres), .ctx_restore_pc(uc_cpc), .ctx_restore_status(uc_cst), .ctx_restore_asid(uc_cas),
        .ctx_restore_ptebase(uc_cpt), .ctx_restore_ptebase_valid(uc_ptv), .ctx_restore_srsctl(uc_csr), .ctx_restore_userlocal(uc_cul),
        .ctx_restore_gpr(uc_cgpr), .ctx_restore_srs_gpr(uc_csrs), .ctx_restore_set(uc_cset),
        .ctx_restore_fpr(uc_cfpr), .ctx_restore_fpr_hi(uc_cfprhi), .ctx_restore_fcsr(uc_cfcsr), .ctx_restore_ack(uc_crdone),
        .hardware_walker_enable(1'b0), .hardware_walker_ptbr(32'd0), .ptw_mem_valid(uc_pmv), .ptw_mem_addr(uc_pma),
        .ptw_mem_write_valid(uc_pwv), .ptw_mem_write_addr(uc_pwa), .ptw_mem_write_data(uc_pwd),
        .ptw_mem_ready(1'b0), .ptw_mem_rdata(32'd0), .ptw_mem_error(1'b0), .ptw_mem_write_ready(1'b0), .ptw_mem_write_error(1'b0),
        .ptw_fault_valid(uc_pfv), .ptw_fault_code(uc_pfc), .tlb_inv_applied(uc_tia),
        .debug_stall(uc_ds), .debug_flush(uc_df),
        .perf_cycle_count(uc_p0), .perf_retire_count(uc_p1), .perf_icache_miss_count(uc_p2),
        .perf_dcache_miss_count(uc_p3), .perf_branch_mispredict_count(uc_p4), .perf_mdu_stall_count(uc_p5), .inst_flush(uc_if)
    );

    integer bank, r, pc_idx, loop_pc, tramp_pc;
    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF; pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
        for (i = 0; i < 1024; i = i + 1) prog[i] = 32'h0;
        for (i = 0; i < 256; i = i + 1) cd_mem[i] = pats[i & 3];
        cd_mem[0] = 32'hAAAA_5555; cd_mem[1] = 32'h5555_AAAA;

        sub_prog[0] = 32'h3C08_0010; // lui t0, 0x0010 (KUSEG mapped when MMU active)
        sub_prog[1] = 32'h3C09_ABCD; // lui t1, 0xABCD
        sub_prog[2] = 32'hAD09_0000; // sw  t1, 0(t0) -> triggers PTW A/D update write
        sub_prog[3] = 32'h1000_FFFF; // b   -4
        for (i = 4; i < 8; i = i + 1) sub_prog[i] = 32'h0;

        // Build full 16-bank SRS + 31 GPR + 32 64-bit FPR + FR=1 MOVF.D + 0x8402_0000 canonical map kernel on u_core
        pc_idx = 0;
        prog[pc_idx] = 32'h3C08_3400; pc_idx = pc_idx + 1; // lui t0, 0x3400 (CU1=1, CU0=1, FR=1)
        prog[pc_idx] = 32'h4088_6000; pc_idx = pc_idx + 1; // mtc0 t0, Status
        repeat(4) begin prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; end
        // Trampoline jump through 0x8402_0FF0 -> exercises canonical_linux_phys_addr (mips_cpu:3684)
        prog[pc_idx] = 32'h3C0B_8402; pc_idx = pc_idx + 1; // lui t3, 0x8402
        prog[pc_idx] = 32'h356B_0FF0; pc_idx = pc_idx + 1; // ori t3, t3, 0x0FF0 (word idx 1020 -> JR $ra)
        prog[pc_idx] = 32'h0160_F809; pc_idx = pc_idx + 1; // jalr t3
        prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; // nop
        prog[1020]   = 32'h03E0_0008; // jr ra
        prog[1021]   = 32'h0000_0000; // nop
        loop_pc = pc_idx;
        // Re-load current pattern words from uncached 0xA000_0000/4 (`cd_mem[0..1]`)
        prog[pc_idx] = 32'h3C0A_A000; pc_idx = pc_idx + 1; // lui t2, 0xA000
        prog[pc_idx] = 32'h8D48_0000; pc_idx = pc_idx + 1; // lw  t0, 0(t2)
        prog[pc_idx] = 32'h8D49_0004; pc_idx = pc_idx + 1; // lw  t1, 4(t2)
        repeat(4) begin prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; end
        // Write all 32 64-bit FPRs (MTC1 + MTHC1 with FR=1) + MOVF.D with FR=1 (mips_cpu:1407)
        for (r = 0; r < 32; r = r + 1) begin
            prog[pc_idx] = {6'h11, 5'b00100, 5'd8, r[4:0], 11'd0}; pc_idx = pc_idx + 1; // mtc1 t0, f[r]
            prog[pc_idx] = {6'h11, 5'b00111, 5'd9, r[4:0], 11'd0}; pc_idx = pc_idx + 1; // mthc1 t1, f[r]
        end
        prog[pc_idx] = 32'h4620_0091; pc_idx = pc_idx + 1; // movf.d f2, f0, fcc0 (FR=1 -> fpr_hi write)
        // Remaining 64-bit integer FPU conversions (ROUND/TRUNC/CEIL/FLOOR.L.S and .L.D) -> mips_cpu:1224
        prog[pc_idx] = 32'h4600_0108; pc_idx = pc_idx + 1; // round.l.s f4, f0
        prog[pc_idx] = 32'h4600_0109; pc_idx = pc_idx + 1; // trunc.l.s f4, f0
        prog[pc_idx] = 32'h4600_010a; pc_idx = pc_idx + 1; // ceil.l.s  f4, f0
        prog[pc_idx] = 32'h4600_010b; pc_idx = pc_idx + 1; // floor.l.s f4, f0
        prog[pc_idx] = 32'h4620_1188; pc_idx = pc_idx + 1; // round.l.d f6, f2
        prog[pc_idx] = 32'h4620_1189; pc_idx = pc_idx + 1; // trunc.l.d f6, f2
        prog[pc_idx] = 32'h4620_118a; pc_idx = pc_idx + 1; // ceil.l.d  f6, f2
        prog[pc_idx] = 32'h4620_118b; pc_idx = pc_idx + 1; // floor.l.d f6, f2
        // Duplicate TLBWI + TLBP -> triggers tlb_probe_multi_hit & cp0_status[21] (TS) at mips_cp0:769
        prog[pc_idx] = 32'h3c0b_0020; pc_idx = pc_idx + 1; // lui t3, 0x0020
        prog[pc_idx] = 32'h408b_5000; pc_idx = pc_idx + 1; // mtc0 t3, EntryHi
        prog[pc_idx] = 32'h240b_0007; pc_idx = pc_idx + 1; // addiu t3, zero, 7
        prog[pc_idx] = 32'h408b_1000; pc_idx = pc_idx + 1; // mtc0 t3, EntryLo0
        prog[pc_idx] = 32'h408b_1800; pc_idx = pc_idx + 1; // mtc0 t3, EntryLo1
        prog[pc_idx] = 32'h4080_2800; pc_idx = pc_idx + 1; // mtc0 zero, PageMask
        prog[pc_idx] = 32'h4080_0000; pc_idx = pc_idx + 1; // mtc0 zero, Index (0)
        repeat(4) begin prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; end
        prog[pc_idx] = 32'h4200_0002; pc_idx = pc_idx + 1; // tlbwi slot 0
        prog[pc_idx] = 32'h240b_0001; pc_idx = pc_idx + 1; // addiu t3, zero, 1
        prog[pc_idx] = 32'h408b_0000; pc_idx = pc_idx + 1; // mtc0 t3, Index (1)
        repeat(4) begin prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; end
        prog[pc_idx] = 32'h4200_0002; pc_idx = pc_idx + 1; // tlbwi slot 1 (duplicate VPN2)
        repeat(4) begin prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; end
        prog[pc_idx] = 32'h4200_0008; pc_idx = pc_idx + 1; // tlbp -> multi-hit TS
        prog[pc_idx] = 32'h3c0b_0030; pc_idx = pc_idx + 1; // restore slot 1 distinct VPN2 0x0030
        prog[pc_idx] = 32'h408b_5000; pc_idx = pc_idx + 1; // mtc0 t3, EntryHi
        repeat(4) begin prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; end
        prog[pc_idx] = 32'h4200_0002; pc_idx = pc_idx + 1; // tlbwi slot 1
        // Write all 16 SRS banks x r1..r31 via SRSCtl.PSS + WRPGPR (banks 15 down to 0 so active bank 0 stays intact)
        for (bank = 15; bank >= 0; bank = bank - 1) begin
            prog[pc_idx] = {6'h09, 5'd0, 5'd11, 6'd0, bank[3:0], 6'd0}; pc_idx = pc_idx + 1; // addiu t3, zero, bank<<6
            prog[pc_idx] = 32'h408B_6002; pc_idx = pc_idx + 1; // mtc0 t3, SRSCtl (12,2)
            repeat(4) begin prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; end
            for (r = 1; r < 32; r = r + 1) begin
                prog[pc_idx] = {6'b010000, 5'b01110, ((r == 8) ? 5'd8 : ((r == 9) ? 5'd9 : (r[0] ? 5'd8 : 5'd9))), r[4:0], 11'd0};
                pc_idx = pc_idx + 1;
            end
        end
        // Also populate current-bank GPRs r1..r31 (excluding t0/t1/t2=$8/$9/$10)
        for (r = 1; r < 32; r = r + 1) begin
            if (r != 8 && r != 9 && r != 10) begin
                prog[pc_idx] = {6'h00, 5'd0, (r[0] ? 5'd8 : 5'd9), r[4:0], 5'd0, 6'h21}; // addu r, zero, t0/t1
                pc_idx = pc_idx + 1;
            end
        end
        // Short conditional branch loop (4 iterations: predict taken then fall through -> closes BPU paths when enabled)
        prog[pc_idx] = 32'h240b_0004; pc_idx = pc_idx + 1; // addiu t3, zero, 4
        prog[pc_idx] = 32'h256b_ffff; pc_idx = pc_idx + 1; // addiu t3, t3, -1
        prog[pc_idx] = 32'h1560_fffe; pc_idx = pc_idx + 1; // bne   t3, zero, -2
        prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; // nop
        // Jump back to loop_pc in kseg0
        prog[pc_idx] = 32'h3C0C_8000; pc_idx = pc_idx + 1; // lui t4, 0x8000
        prog[pc_idx] = {6'h0D, 5'd12, 5'd12, loop_pc[13:0], 2'b00}; pc_idx = pc_idx + 1; // ori t4, t4, loop_pc*4
        prog[pc_idx] = 32'h0180_0008; pc_idx = pc_idx + 1; // jr t4
        prog[pc_idx] = 32'h0000_0000; pc_idx = pc_idx + 1; // nop

        repeat(4) @(posedge clk); rst_n = 1'b1; c_rst_n = 1'b1;

        // 1. mips_regfile: toggle ALL 16 SRS banks x r1..r31 + bypass + shadow_we + ctx_save/restore
        for (p = 0; p < 4; p = p + 1) begin
            for (bank = 0; bank < 16; bank = bank + 1) begin
                rf_cset = bank[3:0]; rf_pset = bank[3:0]; rf_sws = bank[3:0];
                for (r = 1; r < 32; r = r + 1) begin
                    @(negedge clk);
                    rf_we = 1; rf_wa = r[4:0]; rf_wd = pats[p];
                    rf_swe = 1; rf_swa = r[4:0]; rf_swd = pats[(p + 2) & 3];
                    rf_ra1 = r[4:0]; rf_ra2 = r[4:0]; rf_sra = r[4:0];
                    @(posedge clk);
                end
            end
            @(negedge clk); rf_we = 0; rf_swe = 0;
            // Also ctx_restore across all 16 banks simultaneously via ctx_restore_srs_data!
            rf_crest = 1'b1; rf_crd = {32{pats[p]}}; rf_crsd = {512{pats[p]}}; rf_crset = 4'd3;
            rf_csave = 1'b1;
            @(posedge clk); @(negedge clk); rf_crest = 1'b0; rf_csave = 1'b0;
        end
        // Read r0 and bypass when we!=0
        @(negedge clk); rf_ra1 = 0; rf_ra2 = 0; rf_sra = 0; rf_wa = 5'd0; rf_we = 1; @(posedge clk); @(negedge clk); rf_we = 0;

        // 2. mips_perf_counters
        pf_en = 1; pf_ret = 1; pf_icm = 1; pf_dcm = 1; pf_bm = 1; pf_ms = 1;
        repeat(60) @(posedge clk);
        pf_clr = 1; @(posedge clk); pf_clr = 0;
        pf_en = 0; pf_ret = 0; pf_icm = 0; pf_dcm = 0; pf_bm = 0; pf_ms = 0;
        repeat(4) @(posedge clk);

        // 3. soc_debug_subsystem JTAG full bit toggle + AXI reads/writes + errors
        dbg_wr_ir(4'h8);
        for (p = 0; p < 4; p = p + 1) begin
            dbg_rdata_pat = pats[p]; dbg_inj_err = p[0];
            dbg_wr_dr65({1'b1, pats[p], pats[(p+1)&3]});
            repeat(12) @(posedge clk);
            dbg_wr_dr65({1'b0, pats[(p+2)&3], 32'd0});
            repeat(12) @(posedge clk);
        end
        dbg_inj_err = 0;

        // 4. mips_core full features + 16-bank SRS/FPR/GPR scheduler context toggle + soc_core_subsystem PTW overlap!
        c_rst_n = 0; sd_awr = 0; sd_wr = 1; sd_arr = 1;
        c_sch_en = (`SOC_LINUX_BOOT_ENABLE == 0);
        c_sch_mask = 4'b1111;
        repeat(2) @(posedge clk); c_rst_n = 1'b1;
        for (p = 0; p < 4; p = p + 1) begin
            cd_mem[0] = pats[p]; cd_mem[1] = pats[(p + 1) & 3];
            c_ext_int = p[0] ? 6'h3F : 6'h00;
            c_vec_id = {pats[p][7:0]};
            s_vec_id = {pats[p][7:0]};
            s_cpu_int = p[0];
            c_coh_sv = 1'b1; c_coh_sa = pats[p];
            s_coh_sv = 1'b1; s_coh_sa = pats[p];
            c_tlb_ie = 1'b1; c_tlb_vpn2 = pats[p][18:0]; c_tlb_asid = pats[p][7:0]; c_tlb_sc = p[1:0]; c_tlb_fl = pats[p][5:0];
            s_tlb_ie = 1'b1; s_tlb_vpn2 = pats[p][18:0]; s_tlb_asid = pats[p][7:0]; s_tlb_sc = p[1:0]; s_tlb_fl = pats[p][5:0];
            c_hw_en = p[0]; c_ptbr = pats[p]; c_ptw_rd = pats[p];
            c_ptw_err = p[1]; c_ptw_werr = p[0];
            c_sim_ex = 1'b0; c_sim_code = {p[0], 3'b101, p[1]};
            if (`SOC_LINUX_BOOT_ENABLE != 0) repeat(60) @(posedge clk);
            else repeat(3000) @(posedge clk);
            if (p == 3) begin
                c_sim_ex = 1'b1; @(posedge clk); c_sim_ex = 1'b0;
            end
            c_coh_sv = 0; s_coh_sv = 0; c_tlb_ie = 0; s_tlb_ie = 0; c_sim_ex = 0;
            if (`SOC_LINUX_BOOT_ENABLE == 0) begin
                // Context-switch thread to save full 16-bank SRS/FPR/GPR into cpu_scheduler
                @(negedge clk); c_sch_tmr = 1'b1; repeat(2) @(posedge clk); @(negedge clk); c_sch_tmr = 1'b0;
                repeat(40) @(posedge clk);
            end
        end
        if (`SOC_LINUX_BOOT_ENABLE == 0) begin
            // Rotate through all 4 saved threads so ctx_restore_* inside u_core toggles across every saved pattern
            for (p = 0; p < 5; p = p + 1) begin
                @(negedge clk); c_sch_tmr = 1'b1; c_sch_ipi = 1'b1; repeat(2) @(posedge clk);
                @(negedge clk); c_sch_tmr = 1'b0; c_sch_ipi = 1'b0;
                repeat(40) @(posedge clk);
            end
        end
        c_sch_yld = 1'b1; repeat(2) @(posedge clk); c_sch_yld = 1'b0;
        c_sch_mask = 4'b0001; repeat(4) @(posedge clk);
        c_sch_en = 1'b0; c_hw_en = 1'b0; c_ptw_err = 0; c_ptw_werr = 0;
        repeat(10) @(posedge clk);

        // 5. u_sub PTW dirty write AW-after-W stall -> covers soc_core_subsystem:334 (ptw_write_aw_fire)
        c_rst_n = 0; sd_awr = 0; sd_wr = 1; sd_arr = 1;
        repeat(2) @(posedge clk); c_rst_n = 1'b1;
        g = 0;
        while ((!u_sub.ptw_axi_write_busy || !u_sub.ptw_axi_write_w_done) && g < 300) begin
            @(posedge clk); g = g + 1;
        end
        @(negedge clk); sd_awr = 1'b1; sd_wr = 1'b0;
        @(posedge clk); @(negedge clk); sd_wr = 1'b1;
        repeat(20) @(posedge clk);

        // 5b. u_sub PTW dirty write W-after-AW stall -> covers soc_core_subsystem:335 (ptw_write_w_fire)
        c_rst_n = 0; sd_awr = 1; sd_wr = 0; sd_arr = 1;
        repeat(2) @(posedge clk); c_rst_n = 1'b1;
        g = 0;
        while ((!u_sub.ptw_axi_write_busy || !u_sub.ptw_axi_write_aw_done) && g < 300) begin
            @(posedge clk); g = g + 1;
        end
        @(negedge clk); sd_awr = 1'b0; sd_wr = 1'b1;
        @(posedge clk); @(negedge clk); sd_awr = 1'b1;
        repeat(20) @(posedge clk);

        // 6. u_cpu MEM cache error during IF stall -> covers mips_cpu:2596 (completed_mem_cache_fault_q)
        c_rst_n = 0; uc_inst_dok_r = 1'b1; uc_data_dok_r = 1'b0; uc_data_cerr_r = 1'b0;
        repeat(2) @(posedge clk); c_rst_n = 1'b1;
        g = 0;
        while (!uc_dr && g < 120) begin @(posedge clk); g = g + 1; end
        @(negedge clk); uc_inst_dok_r = 1'b0; uc_data_dok_r = 1'b1; uc_data_cerr_r = 1'b1;
        repeat(2) @(posedge clk);
        @(negedge clk); uc_inst_dok_r = 1'b1; uc_data_dok_r = 1'b0; uc_data_cerr_r = 1'b0;
        repeat(10) @(posedge clk);

        // Standalone u_cpu 16-bank ctx_restore / ctx_save pattern sweep
        for (p = 0; p < 4; p = p + 1) begin
            @(negedge clk);
            uc_cres = 1'b1; uc_ptv = 1'b1; uc_creq = 1'b1;
            uc_cpc = pats[p]; uc_cst = pats[p]; uc_cas = pats[p][7:0];
            uc_cpt = pats[p]; uc_csr = {24'd0, pats[p][7:0]}; uc_cul = pats[p]; uc_cfcsr = pats[p];
            uc_cset = pats[p][3:0];
            uc_cgpr = {32{pats[p]}}; uc_csrs = {512{pats[p]}};
            uc_cfpr = {32{pats[p]}}; uc_cfprhi = {32{pats[(p+1)&3]}};
            @(posedge clk); @(negedge clk); uc_cres = 1'b0; uc_ptv = 1'b0; uc_creq = 1'b0;
            @(posedge clk);
        end

        $display("REGRESSION_TEST_SUCCESS mips_core_full_features_cov");
        $finish;
    end
endmodule
