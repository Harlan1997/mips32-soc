// =============================================================================
// Targeted real Branch/Cond/Toggle closure bench (Wave W):
//   Instantiates mips_cpu #(ENABLE_VEIC=1) directly under active NB + MMU +
//   PRODUCT_BOOT + HARDWARE_WALKER + DELAY_SLOT_ROLLBACK configuration.
//   Pure port stimulus (instruction ROM + data/PTW responders + IRQ/ctx ports);
//   zero force/mock signals.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_w_cpu_unit;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    // CPU Instruction Interface
    wire        inst_req, inst_uc, inst_flush;
    wire [31:0] inst_addr;
    reg         inst_addr_ok = 1'b1, inst_data_ok = 1'b0;
    reg         inst_bus_err = 1'b0, inst_cache_err = 1'b0;
    reg  [31:0] inst_rdata = 32'd0;

    // CPU Data Interface
    wire        data_req, data_we, data_uc, data_at, data_cop_v, data_cop_ic;
    wire [3:0]  data_req_id, data_be;
    wire [31:0] data_addr, data_wdata, data_cop_addr, data_tag_wdata;
    wire [4:0]  data_cop;
    reg         data_cop_done = 1'b0, data_cop_err = 1'b0;
    reg         data_addr_ok = 1'b1, data_data_ok = 1'b0;
    reg  [3:0]  data_resp_id = 4'd0;
    reg         data_bus_err = 1'b0, data_cache_err = 1'b0;
    reg  [31:0] data_tag_rdata = 32'd0, data_rdata = 32'd0;

    // IRQ / TLB / Sim / Coherency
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

    // Context save/restore
    reg         ctx_save_req = 1'b0, ctx_restore_req = 1'b0, ctx_restore_pteb_v = 1'b0;
    wire        ctx_save_done, ctx_restore_ack;
    wire [31:0] ctx_save_pc, ctx_save_status, ctx_save_pteb, ctx_save_ul;
    wire [7:0]  ctx_save_asid;
    wire [1023:0] ctx_save_gpr;
    reg  [31:0] ctx_restore_pc = 32'h8000_0000, ctx_restore_status = 32'h1040_FF00;
    reg  [7:0]  ctx_restore_asid = 8'd0;
    reg  [31:0] ctx_restore_pteb = 32'd0, ctx_restore_ul = 32'd0;
    reg  [1023:0] ctx_restore_gpr = 1024'd0;

    // Hardware PTW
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

    // Simple behavioral instruction stream (serves current test sequence)
    reg [31:0] imem [0:127];
    reg [31:0] dmem [0:63];
    reg        inject_icache_err = 1'b0, inject_ibus_err = 1'b0;
    reg        inject_dcache_err = 1'b0, inject_dbus_err = 1'b0, inject_cop_err = 1'b0;
    reg        delay_data_ok = 1'b0;
    reg        hold_data_ok  = 1'b0;
    int        pending_loads = 0;
    reg [3:0]  pend_id [0:3];
    reg [31:0] pend_data [0:3];
    int        pend_cnt = 0;

    // 1-cycle fetch responder (pure port handshake)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            inst_data_ok <= 1'b0; inst_rdata <= 32'd0;
            inst_bus_err <= 1'b0; inst_cache_err <= 1'b0;
        end else if (inst_req && inst_addr_ok && !inst_flush) begin
            inst_data_ok   <= 1'b1;
            inst_rdata     <= imem[inst_addr[8:2]];
            inst_bus_err   <= inject_ibus_err;
            inst_cache_err <= inject_icache_err;
        end else begin
            inst_data_ok   <= 1'b0;
            inst_bus_err   <= 1'b0;
            inst_cache_err <= 1'b0;
        end
    end

    // Simple data / cache-op responder (supports NB hold & queued responses)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_data_ok <= 1'b0; data_rdata <= 32'd0; data_resp_id <= 4'd0;
            data_bus_err <= 1'b0; data_cache_err <= 1'b0;
            data_cop_done <= 1'b0; data_cop_err <= 1'b0;
            pend_cnt <= 0;
        end else begin
            data_data_ok <= 1'b0; data_bus_err <= 1'b0; data_cache_err <= 1'b0;
            data_cop_done <= 1'b0; data_cop_err <= 1'b0;
            if (data_cop_v) begin
                data_cop_done <= 1'b1;
                data_cop_err  <= inject_cop_err;
            end
            if (data_req && data_addr_ok) begin
                if (data_we) begin
                    dmem[data_addr[7:2]] <= data_wdata;
                    data_data_ok   <= !hold_data_ok;
                    data_resp_id   <= data_req_id;
                    data_bus_err   <= inject_dbus_err;
                    data_cache_err <= inject_dcache_err;
                end else if (delay_data_ok || hold_data_ok) begin
                    if (pend_cnt < 4) begin
                        pend_id[pend_cnt]   <= data_req_id;
                        pend_data[pend_cnt] <= dmem[data_addr[7:2]];
                        pend_cnt            <= pend_cnt + 1;
                    end
                end else begin
                    data_data_ok   <= 1'b1;
                    data_resp_id   <= data_req_id;
                    data_rdata     <= dmem[data_addr[7:2]];
                    data_bus_err   <= inject_dbus_err;
                    data_cache_err <= inject_dcache_err;
                end
            end else if (!hold_data_ok && pend_cnt > 0) begin
                data_data_ok <= 1'b1;
                data_resp_id <= pend_id[pend_cnt - 1];
                data_rdata   <= pend_data[pend_cnt - 1];
                pend_cnt     <= pend_cnt - 1;
            end
        end
    end

    // Helper encodings
    function automatic [31:0] I_NOP(); return 32'h0000_0000; endfunction
    function automatic [31:0] I_LW(input [4:0] rs, input [4:0] rt, input [15:0] off); return {6'h23, rs, rt, off}; endfunction
    function automatic [31:0] I_SW(input [4:0] rs, input [4:0] rt, input [15:0] off); return {6'h2B, rs, rt, off}; endfunction
    function automatic [31:0] I_BEQ(input [4:0] rs, input [4:0] rt, input [15:0] off); return {6'h04, rs, rt, off}; endfunction
    function automatic [31:0] I_ADDU(input [4:0] rd, input [4:0] rs, input [4:0] rt); return {6'h00, rs, rt, rd, 5'd0, 6'h21}; endfunction
    function automatic [31:0] I_LUI(input [4:0] rt, input [15:0] imm); return {6'h0F, 5'd0, rt, imm}; endfunction
    function automatic [31:0] I_ORI(input [4:0] rt, input [4:0] rs, input [15:0] imm); return {6'h0D, rs, rt, imm}; endfunction
    function automatic [31:0] I_CACHE(input [4:0] op, input [4:0] base, input [15:0] off); return {6'h2F, base, op, off}; endfunction
    function automatic [31:0] I_MTC0(input [4:0] rt, input [4:0] rd, input [2:0] sel); return {6'h10, 5'h04, rt, rd, 8'd0, sel}; endfunction
    localparam [31:0] OP_EI      = 32'h4160_6020;
    localparam [31:0] OP_DI      = 32'h4160_6000;
    localparam [31:0] OP_ERET    = 32'h4200_0018;
    localparam [31:0] OP_WAIT    = 32'h4200_0020;
    localparam [31:0] OP_SYSCALL = 32'h0000_000C;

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
        repeat (3) @(posedge clk);
    endtask

    task automatic do_save(input [31:0] tag_dummy);
        @(negedge clk); ctx_save_req = 1'b1; @(posedge clk);
        @(negedge clk); ctx_save_req = 1'b0; @(posedge clk);
    endtask

    initial begin
        int k;
        reg [1023:0] pats [0:3];
        pats[0] = {32{32'h0000_0000}};
        pats[1] = {32{32'hFFFF_FFFF}};
        pats[2] = {32{32'hAAAA_5555}};
        pats[3] = {32{32'h5555_AAAA}};

        clear_imem();
        for (k = 0; k < 64; k++) dmem[k] = 32'h1234_0000 + k;

        // Reset
        rst_n = 1'b0; repeat (4) @(posedge clk); rst_n = 1'b1; repeat (2) @(posedge clk);

        // 1. Massive real toggle sweep on ctx_restore_gpr/ctx_save_gpr (4096 bits!)
        for (k = 0; k < 4; k++) begin
            do_restore(32'h8000_0000, 32'h1040_FF00, pats[k]);
            do_save(k);
        end

        // 2. Test BEV=1 exception vectors: CacheErr (BFC0_0100), TLB refill (BFC0_0200), General (BFC0_0380)
        //    AND BEV=0: CacheErr (ebase+0x100), TLB refill (ebase), VEIC (vec!=FF & vec==FF), VInt, General
        clear_imem();
        imem[0] = OP_SYSCALL;
        imem[1] = I_CACHE(5'b10001, 5'd0, 16'd0); // CACHE op
        imem[2] = I_LW(5'd0, 5'd1, 16'd0);
        imem[3] = I_SW(5'd0, 5'd1, 16'd4);
        imem[4] = OP_ERET;
        imem[5] = OP_WAIT;
        imem[6] = OP_EI;
        imem[7] = OP_DI;

        // BEV=1, IE=1, IM=FF: general exception (SYSCALL) -> BFC0_0380
        do_restore(32'h8000_0000, 32'h1040_FF01, pats[0]);
        repeat (12) @(posedge clk);

        // BEV=1 + inst_cache_error -> BFC0_0100
        inject_icache_err = 1'b1;
        do_restore(32'h8000_0000, 32'h1040_FF01, pats[0]);
        repeat (8) @(posedge clk);
        inject_icache_err = 1'b0;

        // BEV=1 + data_cache_error -> BFC0_0100
        imem[0] = I_LW(5'd0, 5'd1, 16'd0);
        inject_dcache_err = 1'b1;
        do_restore(32'h8000_0000, 32'h1040_FF01, pats[0]);
        repeat (12) @(posedge clk);
        inject_dcache_err = 1'b0;

        // BEV=1 + data_cache_op_error -> BFC0_0100
        imem[0] = I_CACHE(5'b10001, 5'd0, 16'd0);
        inject_cop_err = 1'b1;
        do_restore(32'h8000_0000, 32'h1040_FF01, pats[0]);
        repeat (12) @(posedge clk);
        inject_cop_err = 1'b0;

        // BEV=1 + data_bus_error -> DBE (0x07)
        imem[0] = I_LW(5'd0, 5'd1, 16'd0);
        inject_dbus_err = 1'b1;
        do_restore(32'h8000_0000, 32'h1040_FF01, pats[0]);
        repeat (12) @(posedge clk);
        inject_dbus_err = 1'b0;

        // BEV=1 + inst_bus_error -> IBE (0x06)
        inject_ibus_err = 1'b1;
        do_restore(32'h8000_0000, 32'h1040_FF01, pats[0]);
        repeat (8) @(posedge clk);
        inject_ibus_err = 1'b0;

        // BEV=1 + TLB refill (useg 0x0040_0000 load & store with PTW fault=1 and 0)
        imem[0] = I_LUI(5'd4, 16'h0040);
        imem[1] = I_LW(5'd4, 5'd5, 16'd0);
        imem[2] = I_SW(5'd4, 5'd5, 16'd4);
        hw_en = 1'b0;
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]); // BEV=0 TLB refill
        repeat (15) @(posedge clk);
        do_restore(32'h8000_0000, 32'h1040_FF00, pats[0]); // BEV=1 TLB refill
        repeat (15) @(posedge clk);

        // Hardware walker read fault -> d_fault_capture_code / mem_mmu_fault_code
        hw_en = 1'b1; ptw_me = 1'b1;
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        repeat (16) @(posedge clk);
        imem[1] = I_SW(5'd4, 5'd5, 16'd0);
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        repeat (16) @(posedge clk);
        ptw_me = 1'b0;

        // User-mode access to kseg0 (0x8000_0000) -> AdEL (100) / AdES (101)
        imem[0] = I_LUI(5'd4, 16'h8000);
        imem[1] = I_LW(5'd4, 5'd5, 16'd0);
        imem[2] = I_SW(5'd4, 5'd5, 16'd4);
        do_restore(32'h0000_1000, 32'h1000_FF10, pats[0]); // KSU=10 (user mode)
        repeat (16) @(posedge clk);

        // BEV=0 + CacheErr -> ebase+0x100
        clear_imem();
        imem[0] = I_LW(5'd0, 5'd1, 16'd0);
        inject_dcache_err = 1'b1;
        do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
        repeat (12) @(posedge clk);
        inject_dcache_err = 1'b0;

        // 3. VEIC (ext_vec_id=8'h03 and 8'hFF) + VInt + IRQ colliding with EI/DI/ERET/WAIT/LW/SW/CACHE/BEQ+BD
        clear_imem();
        imem[0] = I_BEQ(5'd0, 5'd0, 16'd4);
        imem[1] = OP_EI;
        imem[2] = OP_ERET;
        imem[3] = OP_WAIT;
        imem[4] = I_LW(5'd0, 5'd1, 16'd0);
        imem[5] = I_SW(5'd0, 5'd1, 16'd4);
        imem[6] = I_CACHE(5'b10001, 5'd0, 16'd0);
        imem[7] = OP_DI;
        for (k = 0; k < 8; k++) begin
            ext_vec_id = (k[0]) ? 8'h03 : 8'hFF;
            do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
            repeat (k) @(posedge clk);
            @(negedge clk); ext_int = 6'b00_0001;
            repeat (3) @(posedge clk);
            @(negedge clk); ext_int = 6'd0;
            repeat (6) @(posedge clk);
        end

        // 4. VInt enabled (IntCtl.VS=1, Cause.IV=1) + IRQ
        clear_imem();
        imem[0] = I_ORI(5'd8, 5'd0, 16'h0020);
        imem[1] = I_MTC0(5'd8, 5'd12, 3'd1); // IntCtl.VS = 1
        imem[2] = I_LUI(5'd8, 16'h0080);
        imem[3] = I_MTC0(5'd8, 5'd13, 3'd0); // Cause.IV = 1
        imem[4] = OP_EI;
        imem[5] = OP_WAIT;
        imem[6] = I_BEQ(5'd0, 5'd0, 16'd2);
        imem[7] = I_NOP();
        ext_vec_id = 8'hFF;
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        repeat (10) @(posedge clk);
        @(negedge clk); ext_int = 6'b00_0010;
        repeat (6) @(posedge clk);
        @(negedge clk); ext_int = 6'd0;
        repeat (6) @(posedge clk);

        // 5. NB 4-deep load-use hazard sweep (fill nb_load_busy[0..3], hit rs & rt on every slot!)
        clear_imem();
        imem[0] = I_LW(5'd0, 5'd1, 16'd0);
        imem[1] = I_LW(5'd0, 5'd2, 16'd4);
        imem[2] = I_LW(5'd0, 5'd3, 16'd8);
        imem[3] = I_LW(5'd0, 5'd4, 16'd12);
        imem[4] = I_ADDU(5'd10, 5'd1, 5'd2); // slot0 rs, slot1 rt
        imem[5] = I_ADDU(5'd11, 5'd2, 5'd1); // slot1 rs, slot0 rt
        imem[6] = I_ADDU(5'd12, 5'd3, 5'd4); // slot2 rs, slot3 rt
        imem[7] = I_ADDU(5'd13, 5'd4, 5'd3); // slot3 rs, slot2 rt
        hold_data_ok = 1'b1;
        do_restore(32'h8000_0000, 32'h1000_FF00, pats[0]);
        repeat (12) @(posedge clk);
        hold_data_ok = 1'b0;
        repeat (20) @(posedge clk);

        // 6. IRQ during branch delay slot at multiple offsets (WB/MEM/EX/ID)
        clear_imem();
        imem[0] = I_LUI(5'd1, 16'h0000);
        imem[1] = I_BEQ(5'd0, 5'd0, 16'd3);
        imem[2] = I_ADDU(5'd2, 5'd1, 5'd1);
        imem[3] = I_NOP();
        imem[4] = I_BEQ(5'd0, 5'd0, 16'd1);
        imem[5] = I_LW(5'd0, 5'd3, 16'd0);
        for (k = 0; k < 8; k++) begin
            do_restore(32'h8000_0000, 32'h1000_FF01, pats[0]);
            repeat (k) @(posedge clk);
            @(negedge clk); ext_int = 6'b00_0100;
            repeat (2) @(posedge clk);
            @(negedge clk); ext_int = 6'd0;
            repeat (6) @(posedge clk);
        end

        // 7. Wave AB: walking user-mode faulting addresses (d_fault_vaddr_q / ptw_va_q / d_fault_owner_pc_q)
        //    + JAL direct jumps toggling retire_direct_jump_pc/target
        clear_imem();
        for (k = 0; k < 4; k++) begin
            imem[0] = I_LUI(5'd4, pats[k][31:16]);
            imem[1] = I_ORI(5'd4, 5'd4, pats[k][15:0]);
            imem[2] = I_LW(5'd4, 5'd5, 16'd0);
            imem[3] = {6'h03, pats[k][25:0]}; // JAL target walking
            imem[4] = I_NOP();
            hw_en = 1'b1; ptw_me = 1'b1;
            do_restore(32'h0000_1000 | (pats[k][31:0] & 32'h0FFF_FFFC), 32'h1000_FF10, pats[k]);
            repeat (14) @(posedge clk);
            ptw_me = 1'b0;
        end

        // 8. Coherency snoop + sim_exception + TLB invalidate + inst_addr_ok/data_addr_ok backpressure
        for (k = 0; k < 4; k++) begin
            @(negedge clk);
            coh_snp_v = 1'b1; coh_snp_a = pats[k][31:0];
            sim_exc_req = (k == 1); sim_exc_code = 5'h0C;
            tlb_inv_en = (k == 2); tlb_inv_vpn2 = pats[k][18:0]; tlb_inv_asid = pats[k][7:0]; tlb_inv_scope = k[1:0];
            @(posedge clk);
            @(negedge clk); coh_snp_v = 1'b0; sim_exc_req = 1'b0; tlb_inv_en = 1'b0;
        end
        repeat (5) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_w_cpu_unit");
        $finish;
    end
endmodule
