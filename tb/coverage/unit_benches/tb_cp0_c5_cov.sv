`timescale 1ns/1ps
`include "soc_config.vh"

// Wave C companion testbench closing remaining mips_cp0 Branch & Condition gaps
// in both blk (SOC_LINUX_BOOT_ENABLE=0) and lin (SOC_LINUX_BOOT_ENABLE=1 + SRS + FPU + RETIRE_COUNT) modes.
module tb_cp0_c5_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst_n = 1'b0;
    reg [5:0] hw_int = 6'd0;
    reg we = 1'b0; reg [4:0] waddr = 5'd0, raddr = 5'd0; reg [2:0] wsel = 3'd0, rsel = 3'd0;
    reg [31:0] wdata = 32'd0; wire [31:0] rdata;
    reg [2:0] tlb_op = 3'd0;
    reg cache_op_done = 1'b0; reg [4:0] cache_op = 5'd0; reg [31:0] cache_tag_rdata = 32'd0;
    reg except_req = 1'b0; reg [4:0] except_code = 5'd0; reg [1:0] except_ce = 2'd0;
    reg [31:0] except_pc = 32'd0, bad_vaddr = 32'd0, lladdr_in = 32'd0;
    reg except_bd = 1'b0, eret = 1'b0, di = 1'b0, ei = 1'b0, retire_event = 1'b0;
    reg [31:0] mmu_i_va = 0, mmu_d_va = 0;
    reg tlb_inv_en = 0; reg [18:0] tlb_inv_vpn2 = 0; reg [7:0] tlb_inv_asid = 0;
    reg [1:0] tlb_inv_scope = 0; reg [5:0] tlb_inv_wf = 0;
    reg ctx_save_req = 0, ctx_restore_req = 0, ctx_restore_ptebase_valid = 0;
    reg [31:0] ctx_restore_status = 0, ctx_restore_ptebase = 0, ctx_restore_srsctl = 0, ctx_restore_userlocal = 0;
    reg [7:0] ctx_restore_asid = 0;
    reg [3:0] interrupt_srs_set = 4'd0; reg interrupt_accept_in = 1'b0;
    reg hw_tlb_wr_en = 1'b0; reg [5:0] hw_tlb_wr_index = 6'd0; reg [18:0] hw_tlb_wr_vpn2 = 0;
    reg [7:0] hw_tlb_wr_asid = 0; reg [15:0] hw_tlb_wr_mask = 0;
    reg [31:0] hw_tlb_wr_entrylo0 = 0, hw_tlb_wr_entrylo1 = 0;

    wire [31:0] epc_out, ebase_out, vint_offset_out, cp0_ptebase_out, hwrena_out, taglo_out, taghi_out;
    wire [31:0] ctx_save_status, ctx_save_ptebase, ctx_save_srsctl, ctx_save_userlocal;
    wire [7:0] cp0_asid_out, ctx_save_asid;
    wire [2:0] cp0_config_k0_out, mmu_ic, mmu_dc;
    wire [3:0] srs_cur, srs_prev, vint_srs;
    wire [19:0] mmu_ipfn, mmu_dpfn;
    wire bev_out, intr_req, vint_en, km, sm, cu0, cu1, fr, re, exl, mmu_ihit, mmu_imh, mmu_iv, mmu_id;
    wire mmu_dhit, mmu_dmh, mmu_dv, mmu_dd, ctx_save_done, ctx_restore_done, hw_tlb_wr_ready, tlb_inv_applied;

    mips_cp0 #(.ENABLE_VEIC(1'b0), .CPUNUM(10'd1)) dut (
        .clk(clk), .rst_n(rst_n), .hw_int(hw_int),
        .we(we), .waddr(waddr), .wsel(wsel), .wdata(wdata), .raddr(raddr), .rsel(rsel), .rdata(rdata),
        .tlb_op(tlb_op), .cache_op_done(cache_op_done), .cache_op(cache_op), .cache_tag_rdata(cache_tag_rdata),
        .except_req(except_req), .except_code(except_code), .except_ce(except_ce),
        .except_pc(except_pc), .except_bd(except_bd), .eret(eret), .di(di), .ei(ei),
        .retire_event(retire_event), .bad_vaddr(bad_vaddr), .lladdr_in(lladdr_in),
        .epc_out(epc_out), .ebase_out(ebase_out), .bev_out(bev_out), .intr_req(intr_req),
        .vint_enabled_out(vint_en), .vint_offset_out(vint_offset_out),
        .kernel_mode(km), .supervisor_mode(sm), .cu0_enable(cu0), .cu1_enable(cu1),
        .fpu_fr_enable(fr), .reverse_endian_out(re), .exl_out(exl),
        .cp0_asid_out(cp0_asid_out), .cp0_ptebase_out(cp0_ptebase_out), .cp0_config_k0_out(cp0_config_k0_out),
        .hwrena_out(hwrena_out), .taglo_out(taglo_out), .taghi_out(taghi_out),
        .srs_current_set_out(srs_cur), .srs_previous_set_out(srs_prev), .vint_srs_set_out(vint_srs),
        .mmu_ilookup_va(mmu_i_va), .mmu_ilookup_hit(mmu_ihit), .mmu_ilookup_multi_hit(mmu_imh),
        .mmu_ilookup_v(mmu_iv), .mmu_ilookup_d(mmu_id), .mmu_ilookup_c(mmu_ic), .mmu_ilookup_pfn(mmu_ipfn),
        .mmu_dlookup_va(mmu_d_va), .mmu_dlookup_hit(mmu_dhit), .mmu_dlookup_multi_hit(mmu_dmh),
        .mmu_dlookup_v(mmu_dv), .mmu_dlookup_d(mmu_dd), .mmu_dlookup_c(mmu_dc), .mmu_dlookup_pfn(mmu_dpfn),
        .tlb_inv_en(tlb_inv_en), .tlb_inv_vpn2(tlb_inv_vpn2), .tlb_inv_asid(tlb_inv_asid),
        .tlb_inv_scope(tlb_inv_scope), .tlb_inv_wired_floor(tlb_inv_wf),
        .ctx_save_req(ctx_save_req), .ctx_save_done(ctx_save_done),
        .ctx_save_status(ctx_save_status), .ctx_save_asid(ctx_save_asid),
        .ctx_save_ptebase(ctx_save_ptebase), .ctx_save_srsctl(ctx_save_srsctl),
        .ctx_save_userlocal(ctx_save_userlocal),
        .ctx_restore_req(ctx_restore_req), .ctx_restore_status(ctx_restore_status),
        .ctx_restore_asid(ctx_restore_asid), .ctx_restore_ptebase(ctx_restore_ptebase),
        .ctx_restore_ptebase_valid(ctx_restore_ptebase_valid),
        .ctx_restore_srsctl(ctx_restore_srsctl), .ctx_restore_userlocal(ctx_restore_userlocal),
        .ctx_restore_done(ctx_restore_done),
        .interrupt_srs_set(interrupt_srs_set), .interrupt_accept_in(interrupt_accept_in),
        .hw_tlb_wr_en(hw_tlb_wr_en), .hw_tlb_wr_index(hw_tlb_wr_index),
        .hw_tlb_wr_vpn2(hw_tlb_wr_vpn2), .hw_tlb_wr_asid(hw_tlb_wr_asid),
        .hw_tlb_wr_mask(hw_tlb_wr_mask), .hw_tlb_wr_entrylo0(hw_tlb_wr_entrylo0),
        .hw_tlb_wr_entrylo1(hw_tlb_wr_entrylo1),
        .hw_tlb_wr_ready(hw_tlb_wr_ready), .tlb_inv_applied(tlb_inv_applied)
    );

    task automatic cp0_wr(input [4:0] a, input [2:0] s, input [31:0] d);
        begin
            @(negedge clk); we = 1; waddr = a; wsel = s; wdata = d; @(posedge clk); #1;
            @(negedge clk); we = 0;
        end
    endtask

    initial begin
        repeat(3) @(negedge clk); rst_n = 1'b1;

        // 1. L643 cache_op_done: cache_op = 5'b00100 (I), 5'b00101 (D), and other (5'b00000 -> !15)
        // Combine concurrently with ctx_restore_req & we/tlb_op checks below too!
        @(negedge clk); cache_op_done = 1; cache_op = 5'b00100; cache_tag_rdata = 32'hAAAA_5555; @(posedge clk);
        @(negedge clk); cache_op = 5'b00101; cache_tag_rdata = 32'h5555_AAAA; @(posedge clk);
        @(negedge clk); cache_op = 5'b00000; @(posedge clk);
        @(negedge clk); cache_op_done = 0;

        // 2. L647 ctx_restore_req: ptebase_valid=0 and 1, with SRS enabled/disabled
        @(negedge clk);
        ctx_restore_req = 1; ctx_restore_ptebase_valid = 0;
        ctx_restore_status = 32'hFFFFFFFF; ctx_restore_asid = 8'h5A;
        ctx_restore_srsctl = 32'h0000_3210; ctx_restore_userlocal = 32'h1234_5678;
        @(posedge clk);
        @(negedge clk);
        ctx_restore_ptebase_valid = 1; ctx_restore_ptebase = 32'hFF80_0000;
        @(posedge clk);
        @(negedge clk); ctx_restore_req = 0;

        // 3. L302/L303 taglo/taghi bypass with wrong wsel != 0
        cp0_wr(5'd28, 3'd1, 32'hDEAD_BEEF);
        cp0_wr(5'd29, 3'd1, 32'hCAFE_BABE);

        // 4. L667-738 CacheErr (5'h1E): non-bd, bd=1, repeat when errorepc_valid=1 (bd=0 and bd=1), ERET clearing ERL
        cp0_wr(5'd12, 3'd0, 32'h0000_0000); // EXL=0, ERL=0
        @(negedge clk); except_req = 1; except_code = 5'h1E; except_pc = 32'h8000_0100; except_bd = 0; @(posedge clk);
        // Second CacheErr while errorepc_valid==1 & EXL==0 (L685 !27 and L716 !33)
        @(negedge clk); except_bd = 1; except_pc = 32'h8000_0200; @(posedge clk);
        @(negedge clk); except_req = 0; eret = 1; @(posedge clk); // clears ERL & errorepc_valid
        // CacheErr with bd=1 directly (errorepc_valid=0)
        @(negedge clk); eret = 0; except_req = 1; except_code = 5'h1E; except_pc = 32'h8000_0300; except_bd = 1; @(posedge clk);
        @(negedge clk); except_req = 0; eret = 1; @(posedge clk);
        @(negedge clk); eret = 0;

        // 5. Normal exception + nested exception while EXL=1 & bd=1
        @(negedge clk); except_req = 1; except_code = 5'h08; except_pc = 32'h8000_0400; except_bd = 1; @(posedge clk);
        @(negedge clk); except_req = 1; except_code = 5'h02; except_pc = 32'h8000_0404; bad_vaddr = 32'h1234_5678; @(posedge clk);
        @(negedge clk); except_req = 0; eret = 1; @(posedge clk);
        @(negedge clk); eret = 0;

        // 6. L422 (ERL=1, EXL=0, KSU=Supervisor=01) & L450 (IE=1, EXL=0, ERL=1, pending IRQ) & L440 (TI=1, DC=1) & L622 (DC=1, retire_event=1)
        // First trigger TI=1 while DC=0
        cp0_wr(5'd9, 3'd0, 32'd10);
        cp0_wr(5'd11, 3'd0, 32'd10);
        @(posedge clk); // Count == Compare -> TI=1
        cp0_wr(5'd13, 3'd0, 32'h0800_0300); // DC=1 while TI=1 (L440 [1 0]) & SW IP[1:0]=11
        @(negedge clk); retire_event = 1; @(posedge clk); // L622 DC=1 && retire_event=1
        @(negedge clk); retire_event = 0;
        cp0_wr(5'd12, 3'd0, 32'h1000_FF0D); // ERL=1, EXL=0, KSU=2'b01, IM=FF, IE=1 (L422 & L450!)
        @(negedge clk); hw_int = 6'h3F; @(posedge clk);

        // 7. L869 EBase write matrix (EXL=0/1 x BEV=0/1) + ALL other MTC0 regs + TLB op default + L911 hw_tlb_wr collision
        cp0_wr(5'd15, 3'd1, 32'hAAAA_AA00); // EXL=0, BEV=0
        cp0_wr(5'd12, 3'd0, 32'h0040_0000); // EXL=0, BEV=1
        cp0_wr(5'd15, 3'd1, 32'h5555_5D00); // EXL=0, BEV=1
        cp0_wr(5'd12, 3'd0, 32'h0040_0002); // EXL=1, BEV=1
        cp0_wr(5'd15, 3'd1, 32'h8000_0000); // EXL=1, BEV=1
        cp0_wr(5'd12, 3'd0, 32'h0000_0002); // EXL=1, BEV=0
        cp0_wr(5'd15, 3'd1, 32'h8000_1000); // EXL=1, BEV=0

        // Sweep remaining MTC0 targets (5/7/12s0/12s1/12s2/12s3/16/28/29/30/default)
        cp0_wr(5'd5, 3'd0, 32'hFFFF_FFFF);
        cp0_wr(5'd7, 3'd0, 32'hFFFF_FFFF);
        cp0_wr(5'd12, 3'd1, 32'hE000_03E0);
        cp0_wr(5'd12, 3'd2, 32'h0000_F3C0);
        cp0_wr(5'd12, 3'd3, 32'h1234_5678);
        cp0_wr(5'd16, 3'd0, 32'h0000_0003);
        cp0_wr(5'd28, 3'd0, 32'h55AA_55AA);
        cp0_wr(5'd29, 3'd0, 32'hAA55_AA55);
        cp0_wr(5'd30, 3'd0, 32'h8000_1234);
        cp0_wr(5'd31, 3'd7, 32'h0); // default

        // TLBWR (011) & TLBWI (010) + L911 hw_tlb_wr collision (!hw_tlb_wr_ready)
        @(negedge clk); tlb_op = 3'b011; hw_tlb_wr_en = 1; @(posedge clk);
        @(negedge clk); tlb_op = 3'b010; @(posedge clk);
        @(negedge clk); tlb_op = 3'b000; @(posedge clk);
        @(negedge clk); hw_tlb_wr_en = 0;

        $display("REGRESSION_TEST_SUCCESS tb_cp0_c5_cov");
        $finish;
    end
endmodule
