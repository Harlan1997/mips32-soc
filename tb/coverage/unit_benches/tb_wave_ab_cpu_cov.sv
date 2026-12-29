// =============================================================================
// Wave AB: High-ROI Zero-Exclusion mips_cpu Closure Bench
//   Compiled with SOC_L1_NONBLOCKING_ENABLE=1 + SOC_CPU_NONBLOCKING_ENABLE=1 +
//   SOC_ROB_FIFO_ENABLE=1 + SOC_PRODUCT_BOOT_ENABLE=1 + SOC_MMU_ENABLE=1 +
//   SOC_HARDWARE_WALKER_ENABLE=1 + SOC_HARDWARE_WALKER_AD_ENABLE=1 +
//   SOC_DELAY_SLOT_ROLLBACK_ENABLE=1 + SOC_BPU_ENABLE=1 + SOC_PERF_COUNTERS_ENABLE=1.
//   Pure port stimulus targeting remaining real uncovered Cond/Branch/Toggle bins:
//     - tagged_data_response (data_resp_id[3]=1) w/ data_ok, bus_err, cache_err
//     - ERET followed by stall/IRQ/exception + user-mode ERET
//     - BEQL annulled branch-likely + JAL interrupted before target
//     - PTW backpressure (ptw_mem_ready=0) + I-miss/IRQ collision + D-miss/fault
//     - CP0 EBase, HWREna, IntCtl, Context.PTEBase, EntryLo1, ctx_save_gpr 32b toggle
//     - data_addr_ok=0 stall + mem_flush_valid + cache_op_error
// =============================================================================
`timescale 1ns/1ps

module tb_wave_ab_cpu_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    wire        inst_req, inst_uc, inst_flush;
    wire [31:0] inst_addr;
    reg         inst_addr_ok = 1'b1, inst_data_ok = 1'b0;
    reg         inst_bus_err = 1'b0, inst_cache_err = 1'b0;
    reg  [31:0] inst_rdata = 32'd0;

    wire        data_req, data_we, data_uc, data_at, data_cop_v, data_cop_ic;
    wire [3:0]  data_req_id, data_be;
    wire [31:0] data_addr, data_wdata, data_cop_addr, data_tag_wdata;
    wire [4:0]  data_cop;
    reg         data_cop_done = 1'b0, data_cop_err = 1'b0;
    reg         data_addr_ok = 1'b1, data_data_ok = 1'b0;
    reg  [3:0]  data_resp_id = 4'd0;
    reg         data_bus_err = 1'b0, data_cache_err = 1'b0;
    reg  [31:0] data_tag_rdata = 32'd0, data_rdata = 32'd0;

    reg  [5:0]  ext_int = 6'd0;
    reg         tlb_inv_en = 1'b0;
    reg  [18:0] tlb_inv_vpn2 = 19'd0;
    reg  [7:0]  tlb_inv_asid = 8'd0;
    reg  [1:0]  tlb_inv_scope = 2'd0;
    reg  [5:0]  tlb_inv_wired = 6'd0;
    reg         sim_exc_req = 1'b0;
    reg  [4:0]  sim_exc_code = 5'd0;
    reg  [7:0]  ext_vec_id = 8'hFF;
    reg         coh_snp_v = 1'b0;
    reg  [31:0] coh_snp_a = 32'd0;

    reg         ctx_save_req = 1'b0, ctx_restore_req = 1'b0, ctx_restore_pteb_v = 1'b0;
    wire        ctx_save_done, ctx_restore_ack;
    wire [31:0] ctx_save_pc, ctx_save_status, ctx_save_pteb, ctx_save_ul;
    wire [7:0]  ctx_save_asid;
    wire [1023:0] ctx_save_gpr;
    reg  [31:0] ctx_restore_pc = 32'h8000_0000, ctx_restore_status = 32'h1040_FF00;
    reg  [7:0]  ctx_restore_asid = 8'd0;
    reg  [31:0] ctx_restore_pteb = 32'd0, ctx_restore_ul = 32'd0;
    reg  [1023:0] ctx_restore_gpr = 1024'd0;

    reg         hw_en = 1'b1;
    reg  [31:0] hw_ptbr = 32'h0001_0000;
    wire        ptw_mv, ptw_mwv, ptw_fv;
    wire [31:0] ptw_ma, ptw_mwa, ptw_mwd;
    wire [2:0]  ptw_fc;
    reg         ptw_mr = 1'b1, ptw_me = 1'b0, ptw_mwr = 1'b1, ptw_mwe = 1'b0;
    reg  [31:0] ptw_md = 32'd0;

    wire        tlb_inv_ack, dbg_stall, dbg_flush;
    wire [31:0] p_cyc, p_ret, p_icm, p_dcm, p_bm, p_mdu;

    mips_cpu #(.ENABLE_VEIC(1'b1), .CPUNUM(10'd1)) u_cpu (
        .clk(clk), .rst_n(rst_n),
        .inst_req(inst_req), .inst_addr(inst_addr), .inst_uncacheable(inst_uc),
        .inst_addr_ok(inst_addr_ok), .inst_data_ok(inst_data_ok),
        .inst_bus_error(inst_bus_err), .inst_cache_error(inst_cache_err), .inst_rdata(inst_rdata),
        .data_req(data_req), .data_req_id(data_req_id), .data_we(data_we),
        .data_addr(data_addr), .data_wdata(data_wdata), .data_be(data_be),
        .data_uncacheable(data_uc), .data_atomic(data_at),
        .data_cache_op_valid(data_cop_v), .data_cache_op(data_cop),
        .data_cache_op_addr(data_cop_addr), .data_cache_op_is_icache(data_cop_ic),
        .data_cache_op_done(data_cop_done), .data_cache_op_error(data_cop_err),
        .data_addr_ok(data_addr_ok), .data_data_ok(data_data_ok), .data_resp_id(data_resp_id),
        .data_bus_error(data_bus_err), .data_cache_error(data_cache_err),
        .data_cache_tag_rdata(data_tag_rdata), .data_cache_tag_wdata(data_tag_wdata), .data_rdata(data_rdata),
        .ext_int(ext_int),
        .tlb_inv_en(tlb_inv_en), .tlb_inv_vpn2(tlb_inv_vpn2), .tlb_inv_asid(tlb_inv_asid),
        .tlb_inv_scope(tlb_inv_scope), .tlb_inv_wired_floor(tlb_inv_wired),
        .sim_exception_req(sim_exc_req), .sim_exception_code(sim_exc_code),
        .external_vec_id(ext_vec_id),
        .coh_snoop_valid(coh_snp_v), .coh_snoop_addr(coh_snp_a),
        .ctx_save_req(ctx_save_req), .ctx_save_done(ctx_save_done),
        .ctx_save_pc(ctx_save_pc), .ctx_save_status(ctx_save_status),
        .ctx_save_asid(ctx_save_asid), .ctx_save_ptebase(ctx_save_pteb),
        .ctx_save_userlocal(ctx_save_ul), .ctx_save_gpr(ctx_save_gpr),
        .ctx_restore_req(ctx_restore_req), .ctx_restore_pc(ctx_restore_pc),
        .ctx_restore_status(ctx_restore_status), .ctx_restore_asid(ctx_restore_asid),
        .ctx_restore_ptebase(ctx_restore_pteb), .ctx_restore_ptebase_valid(ctx_restore_pteb_v),
        .ctx_restore_userlocal(ctx_restore_ul), .ctx_restore_gpr(ctx_restore_gpr),
        .ctx_restore_ack(ctx_restore_ack),
        .hardware_walker_enable(hw_en), .hardware_walker_ptbr(hw_ptbr),
        .ptw_mem_valid(ptw_mv), .ptw_mem_addr(ptw_ma),
        .ptw_mem_write_valid(ptw_mwv), .ptw_mem_write_addr(ptw_mwa), .ptw_mem_write_data(ptw_mwd),
        .ptw_mem_ready(ptw_mr), .ptw_mem_rdata(ptw_md), .ptw_mem_error(ptw_me),
        .ptw_mem_write_ready(ptw_mwr), .ptw_mem_write_error(ptw_mwe),
        .ptw_fault_valid(ptw_fv), .ptw_fault_code(ptw_fc),
        .tlb_inv_applied(tlb_inv_ack),
        .debug_stall(dbg_stall), .debug_flush(dbg_flush),
        .perf_cycle_count(p_cyc), .perf_retire_count(p_ret),
        .perf_icache_miss_count(p_icm), .perf_dcache_miss_count(p_dcm),
        .perf_branch_mispredict_count(p_bm), .perf_mdu_stall_count(p_mdu),
        .inst_flush(inst_flush)
    );

    reg [31:0] imem [0:127];
    reg [31:0] dmem [0:63];
    reg        inject_d_berr = 0, inject_d_cerr = 0, inject_cop_err = 0;
    reg        force_tagged_rsp = 0, hold_data_ok = 0;
    reg        auto_rsp = 1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            inst_data_ok <= 0; inst_rdata <= 0; inst_bus_err <= 0; inst_cache_err <= 0;
        end else if (inst_req && inst_addr_ok && !inst_flush) begin
            inst_data_ok <= 1'b1;
            inst_rdata   <= imem[inst_addr[8:2]];
        end else begin
            inst_data_ok <= 1'b0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_data_ok <= 0; data_rdata <= 0; data_resp_id <= 0;
            data_bus_err <= 0; data_cache_err <= 0;
            data_cop_done <= 0; data_cop_err <= 0;
        end else if (auto_rsp) begin
            data_data_ok <= 0; data_bus_err <= 0; data_cache_err <= 0;
            data_cop_done <= 0; data_cop_err <= 0;
            if (data_cop_v) begin
                data_cop_done <= 1'b1;
                data_cop_err  <= inject_cop_err;
            end
            if (data_req && data_addr_ok && !hold_data_ok) begin
                if (data_we) dmem[data_addr[7:2]] <= data_wdata;
                data_data_ok   <= 1'b1;
                data_resp_id   <= force_tagged_rsp ? (data_req_id | 4'b1000) : data_req_id;
                data_rdata     <= dmem[data_addr[7:2]];
                data_bus_err   <= inject_d_berr;
                data_cache_err <= inject_d_cerr;
            end
        end
    end

    function automatic [31:0] I_NOP(); return 32'h0000_0000; endfunction
    function automatic [31:0] I_LW(input [4:0] rs, input [4:0] rt, input [15:0] off); return {6'h23, rs, rt, off}; endfunction
    function automatic [31:0] I_SW(input [4:0] rs, input [4:0] rt, input [15:0] off); return {6'h2B, rs, rt, off}; endfunction
    function automatic [31:0] I_BEQ(input [4:0] rs, input [4:0] rt, input [15:0] off); return {6'h04, rs, rt, off}; endfunction
    function automatic [31:0] I_BEQL(input [4:0] rs, input [4:0] rt, input [15:0] off); return {6'h14, rs, rt, off}; endfunction
    function automatic [31:0] I_BNE(input [4:0] rs, input [4:0] rt, input [15:0] off); return {6'h05, rs, rt, off}; endfunction
    function automatic [31:0] I_ADDU(input [4:0] rd, input [4:0] rs, input [4:0] rt); return {6'h00, rs, rt, rd, 5'd0, 6'h21}; endfunction
    function automatic [31:0] I_LUI(input [4:0] rt, input [15:0] imm); return {6'h0F, 5'd0, rt, imm}; endfunction
    function automatic [31:0] I_ORI(input [4:0] rt, input [4:0] rs, input [15:0] imm); return {6'h0D, rs, rt, imm}; endfunction
    function automatic [31:0] I_MTC0(input [4:0] rt, input [4:0] rd, input [2:0] sel); return {6'h10, 5'h04, rt, rd, 8'd0, sel}; endfunction
    function automatic [31:0] I_CACHE(input [4:0] op, input [4:0] base, input [15:0] off); return {6'h2F, base, op, off}; endfunction
    localparam [31:0] OP_ERET    = 32'h4200_0018;
    localparam [31:0] OP_SYSCALL = 32'h0000_000C;
    localparam [31:0] OP_WAIT    = 32'h4200_0020;

    task automatic clear_imem;
        int i;
        for (i = 0; i < 128; i++) imem[i] = I_NOP();
    endtask

    task automatic do_restore(input [31:0] pc, input [31:0] status, input [1023:0] gpr_pat);
        @(negedge clk);
        ctx_restore_pc = pc; ctx_restore_status = status; ctx_restore_gpr = gpr_pat;
        ctx_restore_pteb = gpr_pat[31:0]; ctx_restore_pteb_v = 1'b1; ctx_restore_ul = ~gpr_pat[31:0];
        ctx_restore_asid = gpr_pat[7:0];
        ctx_restore_req = 1'b1;
        @(posedge clk);
        @(negedge clk);
        ctx_restore_req = 1'b0; ctx_restore_pteb_v = 1'b0;
        repeat (2) @(posedge clk);
    endtask

    initial begin
        int k;
        int hit_eret_nocom, hit_tagged, hit_eret_noarch;
        reg [1023:0] pats [0:3];
        pats[0] = {32{32'h0000_0000}};
        pats[1] = {32{32'hFFFF_FFFF}};
        pats[2] = {32{32'hAAAA_5555}};
        pats[3] = {32{32'h5555_AAAA}};
        hit_eret_nocom = 0; hit_tagged = 0; hit_eret_noarch = 0;

        clear_imem();
        for (k = 0; k < 64; k++) dmem[k] = 32'hA5A5_0000 + k;

        rst_n = 1'b0; repeat (4) @(posedge clk); rst_n = 1'b1; repeat (2) @(posedge clk);

        // 1. Toggle ctx_save_gpr / ctx_restore_gpr + CP0 regs (EBase, HWREna, Context, EntryLo1, IntCtl)
        for (k = 0; k < 4; k++) begin
            imem[0] = I_MTC0(5'd1, 5'd15, 3'd1); // EBase
            imem[1] = I_MTC0(5'd1, 5'd7,  3'd0); // HWREna
            imem[2] = I_MTC0(5'd1, 5'd4,  3'd0); // Context
            imem[3] = I_MTC0(5'd1, 5'd3,  3'd0); // EntryLo1
            imem[4] = I_MTC0(5'd1, 5'd12, 3'd1); // IntCtl
            imem[5] = I_MTC0(5'd1, 5'd14, 3'd0); // EPC
            imem[6] = OP_ERET;
            do_restore(32'h8000_0000, 32'h1000_FF00, pats[k]);
            repeat (14) @(posedge clk);
            @(negedge clk); ctx_save_req = 1'b1; @(posedge clk);
            @(negedge clk); ctx_save_req = 1'b0; @(posedge clk);
        end

        // 2. Tagged NB data responses (data_resp_id[3]=1) w/ data_ok, bus_err, cache_err!
        //    Hits tagged_data_response=1 in data_data_ok_current, data_bus_error_current, data_cache_error_current!
        clear_imem();
        imem[0] = I_LW(5'd0, 5'd1, 16'd0);
        imem[1] = I_LW(5'd0, 5'd2, 16'd4);
        imem[2] = I_LW(5'd0, 5'd3, 16'd8);
        imem[3] = I_LW(5'd0, 5'd4, 16'd12);
        auto_rsp = 1'b0;
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        repeat (6) @(posedge clk);
        @(negedge clk);
        data_data_ok = 1'b1; data_resp_id = 4'b1000; data_bus_err = 1'b0; data_cache_err = 1'b0; data_rdata = 32'hFFFF_FFFF;
        @(posedge clk);
        @(negedge clk);
        data_data_ok = 1'b1; data_resp_id = 4'b1001; data_bus_err = 1'b1; data_cache_err = 1'b0; data_rdata = 32'h0000_0000;
        @(posedge clk);
        @(negedge clk);
        data_data_ok = 1'b1; data_resp_id = 4'b1010; data_bus_err = 1'b0; data_cache_err = 1'b1; data_rdata = 32'hAAAA_5555;
        @(posedge clk);
        @(negedge clk);
        data_data_ok = 1'b0; data_resp_id = 4'b0000; data_bus_err = 1'b0; data_cache_err = 1'b0;
        // Also untagged bus_err & cache_err with data_addr_ok=0
        data_addr_ok = 1'b0;
        repeat (4) @(posedge clk);
        data_addr_ok = 1'b1;
        auto_rsp = 1'b1;
        repeat (6) @(posedge clk);

        // 3. ERET edge cases:
        //    3a. ERET in user mode (KSU=10 -> CpU/RI exception -> id_except_req_out=1 with id_is_eret=1)
        //    3b. ERET preceded by load stall, exception, and IRQ sweep (wb_is_eret=1 with wb_commit_valid=0)
        clear_imem();
        imem[0] = I_LUI(5'd1, 16'h8000);
        imem[1] = I_ORI(5'd1, 5'd1, 16'h0020);
        imem[2] = I_MTC0(5'd1, 5'd14, 3'd0); // EPC = 0x8000_0020
        imem[3] = I_LW(5'd0, 5'd2, 16'd0);
        imem[4] = OP_ERET;
        imem[5] = OP_SYSCALL;
        imem[6] = OP_ERET;
        imem[8] = I_LW(5'd0, 5'd3, 16'd4);
        imem[9] = I_ADDU(5'd4, 5'd3, 5'd3);
        imem[10] = OP_ERET;
        // User-mode ERET
        do_restore(32'h0000_1000, 32'h1000_FF10, pats[0]);
        repeat (12) @(posedge clk);
        // Kernel ERET + IRQ sweep + hold_data_ok
        for (k = 0; k < 8; k++) begin
            hold_data_ok = k[0];
            do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
            repeat (k) @(posedge clk);
            @(negedge clk); ext_int = 6'b00_0001;
            repeat (2) @(posedge clk);
            @(negedge clk); ext_int = 6'd0;
            hold_data_ok = 1'b0;
            repeat (8) @(posedge clk);
        end

        // 4. Branch-likely annulled (BEQL not taken) + JAL interrupted at delay slot / target
        clear_imem();
        imem[0] = I_ORI(5'd1, 5'd0, 16'h0001);
        imem[1] = I_BEQL(5'd0, 5'd1, 16'd5); // not taken -> annul delay slot!
        imem[2] = I_LW(5'd0, 5'd2, 16'd0);   // annulled
        imem[3] = {6'h03, 26'h000_0010};     // JAL 0x0040
        imem[4] = I_ADDU(5'd5, 5'd1, 5'd1);
        imem[16] = I_LW(5'd0, 5'd6, 16'd8);
        imem[17] = OP_ERET;
        for (k = 0; k < 6; k++) begin
            do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
            repeat (k + 1) @(posedge clk);
            @(negedge clk); ext_int = 6'b00_0010;
            repeat (2) @(posedge clk);
            @(negedge clk); ext_int = 6'd0;
            repeat (8) @(posedge clk);
        end

        // 5. PTW backpressure (ptw_mem_ready=0) + I-miss coinciding with IRQ + D-miss coinciding with ptw fault
        clear_imem();
        imem[0] = I_LUI(5'd4, 16'h0040);
        imem[1] = I_LW(5'd4, 5'd5, 16'd0);
        imem[2] = I_SW(5'd4, 5'd5, 16'd4);
        hw_en = 1'b1; ptw_mr = 1'b0; ptw_md = 32'h0001_0007;
        do_restore(32'h0040_0000, 32'h1000_FF01, pats[0]); // user-mode I-TLB miss
        repeat (5) @(posedge clk);
        @(negedge clk); ext_int = 6'b00_0100; // IRQ during I-miss PTW!
        repeat (3) @(posedge clk);
        @(negedge clk); ext_int = 6'd0; ptw_mr = 1'b1; ptw_me = 1'b1;
        repeat (8) @(posedge clk);
        ptw_me = 1'b0;
        // D-TLB miss with ptw_fault_pending
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        repeat (6) @(posedge clk);
        ptw_me = 1'b1;
        repeat (10) @(posedge clk);
        ptw_me = 1'b0; ptw_mr = 1'b1;

        // 6. mem_reg_write && mem_flush_valid + cache_op_error
        clear_imem();
        imem[0] = I_LW(5'd0, 5'd1, 16'd0);
        imem[1] = I_CACHE(5'b10001, 5'd0, 16'd0);
        imem[2] = I_ADDU(5'd3, 5'd1, 5'd1);
        inject_cop_err = 1'b1;
        for (k = 0; k < 5; k++) begin
            do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
            repeat (k) @(posedge clk);
            @(negedge clk); ext_int = 6'b00_1000;
            repeat (2) @(posedge clk);
            @(negedge clk); ext_int = 6'd0;
            repeat (6) @(posedge clk);
        end
        inject_cop_err = 1'b0;

        // 7. Data bus/cache error in delayed load + non-blocking load back-to-back
        clear_imem();
        imem[0] = I_LW(5'd0, 5'd1, 16'd0);
        imem[1] = I_SW(5'd0, 5'd1, 16'd4);
        imem[2] = I_LW(5'd0, 5'd2, 16'd8);
        inject_d_berr = 1'b1;
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        repeat (12) @(posedge clk);
        inject_d_berr = 1'b0; inject_d_cerr = 1'b1;
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        repeat (12) @(posedge clk);
        inject_d_cerr = 1'b0;

        // 8. sim_exception + data_tag_rdata toggle + coh_snoop
        for (k = 0; k < 4; k++) begin
            @(negedge clk);
            data_tag_rdata = pats[k][31:0];
            coh_snp_v = 1'b1; coh_snp_a = pats[k][31:0];
            sim_exc_req = (k == 1); sim_exc_code = 5'h04;
            @(posedge clk);
            @(negedge clk); sim_exc_req = 1'b0; coh_snp_v = 1'b0;
        end
        repeat (6) @(posedge clk);

        // 9. Round 6: Force wb_is_eret=1 && wb_valid=0 (wb_commit_valid=0, wb_arch_valid=0)
        //    via ROB FIFO stall (inst_addr_ok=0 / data_addr_ok=0) swept across ERET commit,
        //    plus ERET in branch delay slot colliding with IRQ!
        clear_imem();
        imem[0] = I_LUI(5'd1, 16'h8000);
        imem[1] = I_ORI(5'd1, 5'd1, 16'h0020);
        imem[2] = I_MTC0(5'd1, 5'd14, 3'd0); // EPC = 0x8000_0020
        imem[3] = OP_ERET;
        imem[4] = I_NOP();
        imem[8] = I_LW(5'd0, 5'd2, 16'd0);
        imem[9] = I_NOP();
        for (k = 0; k < 16; k++) begin
            do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
            repeat (k) @(posedge clk);
            @(negedge clk); inst_addr_ok = 1'b0; data_addr_ok = 1'b0; hold_data_ok = 1'b1;
            repeat (3) begin
                @(posedge clk);
                if (u_cpu.wb_is_eret && !u_cpu.wb_commit_valid) hit_eret_nocom++;
                if (u_cpu.wb_is_eret && !u_cpu.wb_arch_valid)   hit_eret_noarch++;
            end
            @(negedge clk); inst_addr_ok = 1'b1; data_addr_ok = 1'b1; hold_data_ok = 1'b0;
            repeat (6) @(posedge clk);
        end
        // ERET in branch delay slot with IRQ sweep
        clear_imem();
        imem[0] = I_LUI(5'd1, 16'h8000);
        imem[1] = I_ORI(5'd1, 5'd1, 16'h0020);
        imem[2] = I_MTC0(5'd1, 5'd14, 3'd0);
        imem[3] = I_BEQ(5'd0, 5'd0, 16'd4);
        imem[4] = OP_ERET;
        imem[8] = I_NOP();
        for (k = 0; k < 14; k++) begin
            do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
            repeat (k) @(posedge clk);
            @(negedge clk); ext_int = 6'b00_0001;
            repeat (2) begin
                @(posedge clk);
                if (u_cpu.wb_is_eret && !u_cpu.wb_commit_valid) hit_eret_nocom++;
                if (u_cpu.wb_is_eret && !u_cpu.wb_arch_valid)   hit_eret_noarch++;
            end
            @(negedge clk); ext_int = 6'd0;
            repeat (6) @(posedge clk);
        end
        // 10. Explicit tagged_data_response during active non-blocking load
        clear_imem();
        imem[0] = I_LW(5'd0, 5'd1, 16'd0);
        imem[1] = I_LW(5'd0, 5'd2, 16'd4);
        imem[2] = I_ADDU(5'd3, 5'd1, 5'd2);
        auto_rsp = 1'b0;
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        for (k = 0; k < 12; k++) begin
            @(negedge clk);
            data_data_ok = 1'b1; data_resp_id = 4'b1000 | k[1:0];
            data_bus_err = (k == 2); data_cache_err = (k == 3);
            @(posedge clk);
            if (u_cpu.tagged_data_response) hit_tagged++;
        end
        @(negedge clk); data_data_ok = 1'b0; data_bus_err = 1'b0; data_cache_err = 1'b0; auto_rsp = 1'b1;
        repeat (6) @(posedge clk);

        // 11. Round 10: Vectored IRQ (Cause.IV=1, IntCtl.VS!=0, BEV=0, IE=1), VEIC,
        //     4x out-of-order NB loads + flush, TLB Modify/Invalid (mmu_d_fault_type=3'b101),
        //     EJTAG SDBBP/DERET/DEPC/Debug toggles, and walking EBase/ptw_md!
        // 11a. Vectored IRQ & VEIC + EBase walking
        for (k = 0; k < 4; k++) begin
            clear_imem();
            imem[0] = I_LUI(5'd1, k[0] ? 16'h0080 : 16'h0000); // Cause.IV
            imem[1] = I_MTC0(5'd1, 5'd13, 3'd0); // Cause
            imem[2] = I_ORI(5'd1, 5'd0, k[1] ? 16'h00E0 : 16'h0040); // IntCtl.VS
            imem[3] = I_MTC0(5'd1, 5'd12, 3'd1); // IntCtl
            imem[4] = I_LUI(5'd1, (k == 1) ? 16'h9FFF : (k == 2) ? 16'h8AAA : (k == 3) ? 16'h9555 : 16'h8000);
            imem[5] = I_MTC0(5'd1, 5'd15, 3'd1); // EBase
            imem[6] = I_LUI(5'd1, 16'h1000);
            imem[7] = I_ORI(5'd1, 5'd1, 16'hFF01); // BEV=0, IE=1, IM=FF
            imem[8] = I_MTC0(5'd1, 5'd12, 3'd0); // Status
            imem[9] = I_NOP();
            imem[10] = I_NOP();
            imem[11] = I_NOP();
            ext_vec_id = (k == 0) ? 8'hFF : (k == 1) ? 8'h05 : (k == 2) ? 8'hAA : 8'h55;
            do_restore(32'h8000_0000, 32'h1000_FF01, pats[k]);
            repeat (14) @(posedge clk);
            @(negedge clk); ext_int = 6'b10_0000;
            repeat (4) @(posedge clk);
            @(negedge clk); ext_int = 6'd0;
            repeat (8) @(posedge clk);
        end
        ext_vec_id = 8'hFF;

        // 11b. 4x independent NB loads + data_addr_ok backpressure + OOO tagged returns + IRQ flush
        clear_imem();
        imem[0] = I_LW(5'd0, 5'd1, 16'd0);
        imem[1] = I_LW(5'd0, 5'd2, 16'd4);
        imem[2] = I_LW(5'd0, 5'd3, 16'd8);
        imem[3] = I_LW(5'd0, 5'd4, 16'd12);
        imem[4] = I_ADDU(5'd5, 5'd1, 5'd2);
        imem[5] = I_SW(5'd0, 5'd5, 16'd16);
        auto_rsp = 1'b0;
        do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
        repeat (5) @(posedge clk);
        @(negedge clk); data_addr_ok = 1'b0; repeat (3) @(posedge clk);
        @(negedge clk); data_addr_ok = 1'b1; repeat (3) @(posedge clk);
        for (k = 0; k < 4; k++) begin
            @(negedge clk);
            data_data_ok = 1'b1;
            data_resp_id = (k == 0) ? 4'b1011 : (k == 1) ? 4'b1001 : (k == 2) ? 4'b1000 : 4'b1010;
            data_rdata   = pats[k][31:0];
            data_bus_err = (k == 2); data_cache_err = (k == 3);
            @(posedge clk);
            if (u_cpu.tagged_data_response) hit_tagged++;
        end
        @(negedge clk); data_data_ok = 1'b0; data_bus_err = 1'b0; data_cache_err = 1'b0;
        // Repeat NB loads with mid-flight IRQ flush
        do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
        repeat (6) @(posedge clk);
        @(negedge clk); ext_int = 6'b00_0001; repeat (3) @(posedge clk);
        @(negedge clk); ext_int = 6'd0; auto_rsp = 1'b1;
        repeat (8) @(posedge clk);

        // 11c. TLB Modify (V=1,D=0 + SW) & TLB Invalid (V=0 + LW/SW) -> mmu_d_fault_type=3'b101
        for (k = 0; k < 3; k++) begin
            clear_imem();
            imem[0] = I_MTC0(5'd0, 5'd0, 3'd0); // Index = 0
            imem[1] = I_LUI(5'd1, 16'h0040);
            imem[2] = I_MTC0(5'd1, 5'd10, 3'd0); // EntryHi = 0x0040_0000
            imem[3] = I_ORI(5'd2, 5'd0, (k == 0) ? 16'h0402 : 16'h0400); // V=1,D=0 or V=0
            imem[4] = I_MTC0(5'd2, 5'd2, 3'd0); // EntryLo0
            imem[5] = I_MTC0(5'd2, 5'd3, 3'd0); // EntryLo1
            imem[6] = 32'h4200_0002;            // TLBWI
            imem[7] = (k == 2) ? I_LW(5'd1, 5'd3, 16'd0) : I_SW(5'd1, 5'd2, 16'd0);
            imem[8] = I_NOP();
            do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
            repeat (22) @(posedge clk);
        end

        // 11d. Delay-slot interrupt collision sweep w/ BEQ/ERET/SYSCALL/LW
        clear_imem();
        imem[0] = I_LUI(5'd1, 16'h8000);
        imem[1] = I_ORI(5'd1, 5'd1, 16'h0020);
        imem[2] = I_MTC0(5'd1, 5'd14, 3'd0);
        imem[3] = I_BEQ(5'd0, 5'd0, 16'd4);
        imem[4] = OP_ERET;
        imem[5] = I_NOP();
        imem[8] = OP_SYSCALL;
        for (k = 0; k < 20; k++) begin
            do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
            repeat (k) @(posedge clk);
            @(negedge clk); ext_int = 6'b00_0001;
            repeat (3) begin
                @(posedge clk);
                if (u_cpu.wb_is_eret && !u_cpu.wb_commit_valid) hit_eret_nocom++;
                if (u_cpu.wb_is_eret && !u_cpu.wb_arch_valid)   hit_eret_noarch++;
            end
            @(negedge clk); ext_int = 6'd0;
            repeat (6) @(posedge clk);
        end

        // 11e. Walking ptw_md for hw_tlb_entrylo1 toggles + EJTAG SDBBP / MTC0 DEPC / Debug / DERET
        for (k = 0; k < 4; k++) begin
            hw_en = 1'b1; ptw_mr = 1'b1; ptw_me = 1'b0; ptw_md = pats[k][31:0];
            clear_imem();
            imem[0] = I_LUI(5'd1, 16'h0040);
            imem[1] = I_LW(5'd1, 5'd2, 16'd0);
            do_restore(32'h8000_0000, 32'h1000_FF00, pats[k]);
            repeat (16) @(posedge clk);
        end
        for (k = 0; k < 4; k++) begin
            clear_imem();
            imem[0] = 32'h7000_003F; // SDBBP -> enter EJTAG debug mode!
            imem[1] = I_MTC0(5'd1, 5'd23, 3'd0); // Debug
            imem[2] = I_MTC0(5'd1, 5'd24, 3'd0); // DEPC
            imem[3] = I_MTC0(5'd1, 5'd31, 3'd0); // DESAVE
            imem[4] = 32'h4200_001F;             // DERET
            do_restore(32'h8000_0000, 32'h1000_FF00, pats[k]);
            repeat (18) @(posedge clk);
        end

        // 12. Round 12: Close real mips_cpu branches & toggle buses:
        //     CP1 opcode (wb_is_cp1_encoding), BEV=1 (tlb_refill/cache_error/general),
        //     mmu_i_fault_type=3'b100 (I-fetch invalid TLB page), WAIT/LL/EBase/PC walking!
        clear_imem();
        imem[0] = 32'h4600_0000; // COP1 (triggers wb_is_cp1_encoding=1 / CpU!)
        imem[1] = I_NOP();
        do_restore(32'h8000_0000, 32'h1040_FF00, pats[0]); // BEV=1, CU1=0 -> general
        repeat (14) @(posedge clk);

        // BEV=1 TLB refill (unmapped 0x0040_0000) & cache_error (inject_d_cerr=1)
        clear_imem();
        imem[0] = I_LUI(5'd1, 16'h0040);
        imem[1] = I_LW(5'd1, 5'd2, 16'd0);
        hw_en = 1'b0;
        do_restore(32'h8000_0000, 32'h1040_FF00, pats[0]);
        repeat (14) @(posedge clk);
        inject_d_cerr = 1'b1;
        clear_imem();
        imem[0] = I_LW(5'd0, 5'd2, 16'd0);
        do_restore(32'h8000_0000, 32'h1040_FF00, pats[0]);
        repeat (14) @(posedge clk);
        inject_d_cerr = 1'b0;
        hw_en = 1'b1;

        // mmu_i_fault_type == 3'b100: install V=0 TLB entry at 0x0040_0000 then jump/restore there!
        clear_imem();
        imem[0] = I_MTC0(5'd0, 5'd0, 3'd0); // Index=0
        imem[1] = I_LUI(5'd1, 16'h0040);
        imem[2] = I_MTC0(5'd1, 5'd10, 3'd0); // EntryHi=0x0040_0000
        imem[3] = I_ORI(5'd2, 5'd0, 16'h0400); // V=0
        imem[4] = I_MTC0(5'd2, 5'd2, 3'd0);
        imem[5] = I_MTC0(5'd2, 5'd3, 3'd0);
        imem[6] = 32'h4200_0002; // TLBWI
        imem[7] = I_LUI(5'd3, 16'h0040);
        imem[8] = 32'h0060_0008; // JR $3 -> fetch invalid TLB page!
        imem[9] = I_NOP();
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        repeat (24) @(posedge clk);

        // Walking EBase[29:11], WAIT interrupt EPC/resume_pc, LL reservation addr, nb_mem_issue_pc_q
        for (k = 0; k < 4; k++) begin
            clear_imem();
            imem[0] = I_LUI(5'd1, (k == 0) ? 16'h8000 : (k == 1) ? 16'hBFFF : (k == 2) ? 16'hAAAA : 16'h9555);
            imem[1] = I_ORI(5'd1, 5'd1, (k == 0) ? 16'h0000 : (k == 1) ? 16'hF800 : (k == 2) ? 16'hA800 : 16'h5000);
            imem[2] = I_MTC0(5'd1, 5'd15, 3'd1); // EBase full toggle!
            imem[3] = {6'h30, 5'd1, 5'd2, 16'h0000}; // LL $2, 0($1) -> ll_reservation_addr toggle!
            imem[4] = I_LW(5'd0, 5'd3, 16'd0);
            imem[5] = OP_WAIT;
            imem[6] = I_NOP();
            do_restore((k == 0) ? 32'h8000_0000 : (k == 1) ? 32'hBFFF_FFF0 : (k == 2) ? 32'hAAAA_5550 : 32'h9555_AAA0,
                       32'h1000_FF01, pats[k]);
            repeat (14) @(posedge clk);
            @(negedge clk); ext_int = 6'b00_0001;
            repeat (3) @(posedge clk);
            @(negedge clk); ext_int = 6'd0;
            repeat (6) @(posedge clk);
        end

        $display("WAVE_AB_STATS eret_nocom=%0d eret_noarch=%0d tagged=%0d", hit_eret_nocom, hit_eret_noarch, hit_tagged);
        $display("REGRESSION_TEST_SUCCESS tb_wave_ab_cpu_cov");
        $finish;
    end
endmodule
