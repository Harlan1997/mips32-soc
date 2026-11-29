`timescale 1ns/1ps
`include "soc_config.vh"

// Companion coverage closure for soc_core_subsystem AXI/PTW arbitration/stalls +
// mips_core WAIT/CP0 toggles + mips_id_stage RDHWR.
module tb_core_subsys_c5_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst_n = 1'b0;
    reg cpu_int = 1'b0;
    reg [7:0] ext_vec_id = 8'h12;
    reg tlb_inv_en = 1'b0; reg [18:0] tlb_inv_vpn2 = 0; reg [7:0] tlb_inv_asid = 0;
    reg [1:0] tlb_inv_scope = 0; reg [5:0] tlb_inv_wf = 0;
    reg coh_snp_v = 1'b0; reg [31:0] coh_snp_addr = 0;

    wire [3:0]  i_awid, i_wstrb, i_awcache, i_arid, i_arcache;
    wire [31:0] i_awaddr, i_wdata, i_araddr;
    wire [7:0]  i_awlen, i_arlen; wire [2:0] i_awsize, i_awprot, i_arsize, i_arprot;
    wire [1:0]  i_awburst, i_awlock, i_arburst, i_arlock;
    wire        i_awvalid, i_wlast, i_wvalid, i_bready, i_arvalid, i_rready;

    wire [3:0]  d_awid, d_wstrb, d_awcache, d_arid, d_arcache;
    wire [31:0] d_awaddr, d_wdata, d_araddr;
    wire [7:0]  d_awlen, d_arlen; wire [2:0] d_awsize, d_awprot, d_arsize, d_arprot;
    wire [1:0]  d_awburst, d_awlock, d_arburst, d_arlock;
    wire        d_awvalid, d_wlast, d_wvalid, d_bready, d_arvalid, d_rready;

    reg         d_awr = 1'b1, d_wr = 1'b1, d_bv = 1'b0, d_arr = 1'b1, d_rv = 1'b0, d_rl = 1'b0;
    reg [3:0]   d_bid = 0, d_rid = 0; reg [1:0] d_br = 0, d_rr = 0; reg [31:0] d_rd = 0;
    reg         i_arr = 1'b1, i_rv = 1'b0, i_rl = 1'b0;
    reg [3:0]   i_rid = 0; reg [1:0] i_rr = 0; reg [31:0] i_rd = 0;

    soc_core_subsystem #(
        .ENABLE_COHERENCY(1'b1),
        .ENABLE_VEIC(1'b1),
        .ENABLE_HARDWARE_WALKER(1'b1),
        .HARDWARE_WALKER_PTBR(32'h0000_4000)
    ) u_sub (
        .clk(clk), .rst_n(rst_n),
        .cpu_int(cpu_int), .external_vec_id(ext_vec_id),
        .tlb_inv_en(tlb_inv_en), .tlb_inv_vpn2(tlb_inv_vpn2), .tlb_inv_asid(tlb_inv_asid),
        .tlb_inv_scope(tlb_inv_scope), .tlb_inv_wired_floor(tlb_inv_wf),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(coh_snp_v), .coh_snoop_addr(coh_snp_addr),
        .inst_awid(i_awid), .inst_awaddr(i_awaddr), .inst_awlen(i_awlen), .inst_awsize(i_awsize),
        .inst_awburst(i_awburst), .inst_awlock(i_awlock), .inst_awcache(i_awcache), .inst_awprot(i_awprot),
        .inst_awvalid(i_awvalid), .inst_awready(1'b1),
        .inst_wdata(i_wdata), .inst_wstrb(i_wstrb), .inst_wlast(i_wlast), .inst_wvalid(i_wvalid), .inst_wready(1'b1),
        .inst_bid(4'd0), .inst_bresp(2'b00), .inst_bvalid(1'b0), .inst_bready(i_bready),
        .inst_arid(i_arid), .inst_araddr(i_araddr), .inst_arlen(i_arlen), .inst_arsize(i_arsize),
        .inst_arburst(i_arburst), .inst_arlock(i_arlock), .inst_arcache(i_arcache), .inst_arprot(i_arprot),
        .inst_arvalid(i_arvalid), .inst_arready(i_arr),
        .inst_rid(i_rid), .inst_rdata(i_rd), .inst_rresp(i_rr), .inst_rlast(i_rl), .inst_rvalid(i_rv), .inst_rready(i_rready),
        .data_awid(d_awid), .data_awaddr(d_awaddr), .data_awlen(d_awlen), .data_awsize(d_awsize),
        .data_awburst(d_awburst), .data_awlock(d_awlock), .data_awcache(d_awcache), .data_awprot(d_awprot),
        .data_awvalid(d_awvalid), .data_awready(d_awr),
        .data_wdata(d_wdata), .data_wstrb(d_wstrb), .data_wlast(d_wlast), .data_wvalid(d_wvalid), .data_wready(d_wr),
        .data_bid(d_bid), .data_bresp(d_br), .data_bvalid(d_bv), .data_bready(d_bready),
        .data_arid(d_arid), .data_araddr(d_araddr), .data_arlen(d_arlen), .data_arsize(d_arsize),
        .data_arburst(d_arburst), .data_arlock(d_arlock), .data_arcache(d_arcache), .data_arprot(d_arprot),
        .data_arvalid(d_arvalid), .data_arready(d_arr),
        .data_rid(d_rid), .data_rdata(d_rd), .data_rresp(d_rr), .data_rlast(d_rl), .data_rvalid(d_rv), .data_rready(d_rready),
        .debug_stall(), .debug_flush(),
        .perf_cycle_count(), .perf_retire_count(), .perf_icache_miss_count(), .perf_dcache_miss_count(),
        .perf_branch_mispredict_count(), .perf_mdu_stall_count(),
        .tlb_inv_applied()
    );

    reg [31:0] mem [0:32767];
    task automatic install_exc_handler(input [31:0] base);
        begin
            // 0: 401a6800 mfc0 $k0, $13, 0   (Cause)
            // 1: 335b007c andi $k1, $k0, 0x7c (ExcCode)
            // 2: 13600007 beq  $k1, $zero, +7 (to eret at index 10)
            // 3: 00000000 nop
            // 4: 401a7000 mfc0 $k0, $14, 0   (EPC)
            // 5: 275a0004 addiu $k0, $k0, 4
            // 6: 409a7000 mtc0 $k0, $14, 0   (EPC = EPC + 4)
            // 7: 00000000 nop
            // 8: 00000000 nop
            // 9: 00000000 nop
            // 10: 42000018 eret
            // 11: 00000000 nop
            mem[(base >> 2) + 0]  = 32'h401a6800;
            mem[(base >> 2) + 1]  = 32'h335b007c;
            mem[(base >> 2) + 2]  = 32'h13600007;
            mem[(base >> 2) + 3]  = 32'h00000000;
            mem[(base >> 2) + 4]  = 32'h401a7000;
            mem[(base >> 2) + 5]  = 32'h275a0004;
            mem[(base >> 2) + 6]  = 32'h409a7000;
            mem[(base >> 2) + 7]  = 32'h00000000;
            mem[(base >> 2) + 8]  = 32'h00000000;
            mem[(base >> 2) + 9]  = 32'h00000000;
            mem[(base >> 2) + 10] = 32'h42000018;
            mem[(base >> 2) + 11] = 32'h00000000;
        end
    endtask

    integer mi;
    initial begin
        for (mi = 0; mi < 32768; mi = mi + 1) mem[mi] = 32'd0;
        $readmemh("firmware.hex", mem);
        // Safe exception handlers above _start (0x0000) and below main (0x0400) & at EBase=0x8000_2000:
        install_exc_handler(32'h0180);
        install_exc_handler(32'h0380);
        install_exc_handler(32'h2000);
        install_exc_handler(32'h2180);
        // ERET; NOP at CacheErr & interrupt vector slots
        mem[(32'h0100 >> 2) + 0] = 32'h42000018; mem[(32'h0100 >> 2) + 1] = 32'd0;
        mem[(32'h0200 >> 2) + 0] = 32'h42000018; mem[(32'h0200 >> 2) + 1] = 32'd0;
        mem[(32'h2100 >> 2) + 0] = 32'h42000018; mem[(32'h2100 >> 2) + 1] = 32'd0;
        mem[(32'h2200 >> 2) + 0] = 32'h42000018; mem[(32'h2200 >> 2) + 1] = 32'd0;
        // PTW page tables:
        // 1) Identity map page 0 (VA 0x0000_0xxx -> PA 0x0000_0xxx, A=1,D=1) for lin reset PC=_start/main
        mem[32'h4000 >> 2] = 32'h0000_5003;
        mem[32'h5000 >> 2] = 32'h0000_003F;
        // 2) VA 0x1001_0000: L1 index = 0x40 (PA 0x4100), L2 index = 0x10 (PA 0x5040, A=0,D=0 -> A/D update)
        mem[32'h4100 >> 2] = 32'h0000_5003;
        mem[32'h5040 >> 2] = 32'h0001_200F;
    end

    function [14:0] map_idx(input [31:0] a);
        begin
            if (a[31:16] == 16'h1FC0) map_idx = {3'd0, a[13:2]};
            else map_idx = a[16:2];
        end
    endfunction

    // Inst AXI responder
    reg i_act = 0; reg [31:0] i_lat = 0; reg [7:0] i_len = 0, i_cnt = 0; reg [3:0] i_lid = 0;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin i_act <= 0; i_rv <= 0; i_rl <= 0; end
        else begin
            if (i_arvalid && i_arr && !i_act) begin
                i_act <= 1'b1; i_lat <= i_araddr; i_len <= i_arlen; i_cnt <= 0; i_lid <= i_arid;
                i_rv <= 1'b1; i_rid <= i_arid; i_rd <= mem[map_idx(i_araddr)]; i_rl <= (i_arlen == 0);
            end else if (i_rv && i_rready) begin
                if (i_cnt == i_len) begin i_rv <= 0; i_rl <= 0; i_act <= 0; end
                else begin
                    i_cnt <= i_cnt + 1'b1;
                    i_rd <= mem[map_idx(i_lat) + i_cnt + 1'b1];
                    i_rl <= ((i_cnt + 1'b1) == i_len);
                end
            end
        end
    end

    // Data AXI responder with deliberate staggered aw/w stalls & PTW rlast toggling
    reg d_w_aw_seen = 0, d_w_w_seen = 0, d_w_early_pend = 0;
    reg [31:0] d_wa = 0, d_w_early_d = 0; reg [3:0] d_wbid = 0, d_w_early_s = 0;
    reg d_r_act = 0; reg [31:0] d_ra = 0; reg [7:0] d_rlen = 0, d_rcnt = 0; reg [3:0] d_rlid = 0;
    reg done_seen = 0;
    reg [15:0] cyc = 0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cyc <= 0; done_seen <= 0;
            d_awr <= 1'b1; d_wr <= 1'b1; d_bv <= 1'b0; d_arr <= 1'b1; d_rv <= 1'b0; d_rl <= 1'b0;
            d_w_aw_seen <= 0; d_w_w_seen <= 0; d_w_early_pend <= 0; d_r_act <= 0;
            cpu_int <= 1'b0; ext_vec_id <= 8'h12;
        end else begin
            cyc <= cyc + 1'b1;
            d_awr <= (cyc[2:0] != 3'd2); // briefly drop awready while wready=1
            d_wr  <= (cyc[2:0] != 3'd5); // briefly drop wready while awready=1
            d_arr <= (cyc[2:0] != 3'd3);

            // Pulse WAIT wakeup periodic interrupt ONLY after CP0/RDHWR/cache section completes (~cyc>=400), keeping ext_vec_id=0 during IRQ!
            cpu_int    <= (cyc >= 16'd400) && (cyc[6:0] < 7'd3);
            ext_vec_id <= ((cyc >= 16'd400) && (cyc[6:0] < 7'd10)) ? 8'h00 : (cyc[0] ? 8'hAA : 8'h55);
            coh_snp_v  <= (cyc == 16'd150);
            coh_snp_addr <= 32'h0001_0000;

            if (d_bv && d_bready) d_bv <= 1'b0;

            if (d_awvalid && d_awr) begin
                d_wbid <= d_awid;
                d_w_aw_seen <= 1'b1;
                if (d_w_early_pend) begin
                    if (d_w_early_s[0]) mem[map_idx(d_awaddr)][7:0]   <= d_w_early_d[7:0];
                    if (d_w_early_s[1]) mem[map_idx(d_awaddr)][15:8]  <= d_w_early_d[15:8];
                    if (d_w_early_s[2]) mem[map_idx(d_awaddr)][23:16] <= d_w_early_d[23:16];
                    if (d_w_early_s[3]) mem[map_idx(d_awaddr)][31:24] <= d_w_early_d[31:24];
                    if ((d_awaddr == 32'h0000_FFFC || d_awaddr == 32'hA000_FFFC) && d_w_early_d == 32'hDEAD_BEEF) done_seen <= 1'b1;
                    d_wa <= d_awaddr + 32'd4;
                    d_w_early_pend <= 1'b0;
                end else begin
                    d_wa <= d_awaddr;
                end
            end

            if (d_wvalid && d_wr) begin
                if (d_awvalid && d_awr) begin
                    if (d_wstrb[0]) mem[map_idx(d_awaddr)][7:0]   <= d_wdata[7:0];
                    if (d_wstrb[1]) mem[map_idx(d_awaddr)][15:8]  <= d_wdata[15:8];
                    if (d_wstrb[2]) mem[map_idx(d_awaddr)][23:16] <= d_wdata[23:16];
                    if (d_wstrb[3]) mem[map_idx(d_awaddr)][31:24] <= d_wdata[31:24];
                    if ((d_awaddr == 32'h0000_FFFC || d_awaddr == 32'hA000_FFFC) && d_wdata == 32'hDEAD_BEEF) done_seen <= 1'b1;
                    d_wa <= d_awaddr + 32'd4;
                end else if (d_w_aw_seen) begin
                    if (d_wstrb[0]) mem[map_idx(d_wa)][7:0]   <= d_wdata[7:0];
                    if (d_wstrb[1]) mem[map_idx(d_wa)][15:8]  <= d_wdata[15:8];
                    if (d_wstrb[2]) mem[map_idx(d_wa)][23:16] <= d_wdata[23:16];
                    if (d_wstrb[3]) mem[map_idx(d_wa)][31:24] <= d_wdata[31:24];
                    if ((d_wa == 32'h0000_FFFC || d_wa == 32'hA000_FFFC) && d_wdata == 32'hDEAD_BEEF) done_seen <= 1'b1;
                    d_wa <= d_wa + 32'd4;
                end else begin
                    d_w_early_pend <= 1'b1; d_w_early_d <= d_wdata; d_w_early_s <= d_wstrb;
                end
                if (d_wlast) d_w_w_seen <= 1'b1;
            end

            if (d_w_aw_seen && d_w_w_seen && !d_bv &&
                !(d_awvalid && d_awr && d_wlast && d_wvalid && d_wr)) begin
                d_bv <= 1'b1; d_bid <= d_wbid; d_w_aw_seen <= 1'b0; d_w_w_seen <= 1'b0;
            end else if (d_awvalid && d_awr && d_wvalid && d_wr && d_wlast && !d_bv) begin
                d_bv <= 1'b1; d_bid <= d_awid; d_w_aw_seen <= 1'b0; d_w_w_seen <= 1'b0;
            end

            if (d_arvalid && d_arr && !d_r_act) begin
                d_r_act <= 1'b1; d_ra <= d_araddr; d_rlen <= d_arlen; d_rcnt <= 0; d_rlid <= d_arid;
                d_rv <= 1'b1; d_rid <= d_arid; d_rd <= mem[map_idx(d_araddr)]; d_rl <= (d_arlen == 0);
            end else if (d_rv && d_rready) begin
                if (d_rcnt == d_rlen) begin d_rv <= 0; d_rl <= 0; d_r_act <= 0; end
                else begin
                    d_rcnt <= d_rcnt + 1'b1;
                    d_rd <= mem[map_idx(d_ra) + d_rcnt + 1'b1];
                    d_rl <= ((d_rcnt + 1'b1) == d_rlen);
                end
            end else if (!d_r_act) begin
                // Toggle d_rl when !d_rv to hit (ptw_axi_busy && !data_rvalid && data_rlast)
                d_rl <= cyc[0];
            end
        end
    end

    integer g;
    initial begin
        repeat(4) @(negedge clk); rst_n = 1'b1;
        for (g = 0; g < 8000 && !done_seen; g = g + 1) @(posedge clk);
        if (done_seen) $display("REGRESSION_TEST_SUCCESS tb_core_subsys_c5_cov cyc=%0d", g);
        else $display("DONE_TIMEOUT cyc=%0d pc=%h", g, u_sub.u_core.u_cpu.u_mips_if_stage.pc);
        $finish;
    end
endmodule
