`timescale 1ns/1ps
`include "soc_config.vh"

// Direct unit harness for dual_core_axi_subsystem covering 0x4000A040 (C[68] '1 0'),
// ext_ar/ext_r idle & backpressure (C[155, 158]), and VEIC/tlb_inv/snoop toggles.
module tb_dual_core_axi_c5_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst_n = 1'b0;
    reg [5:0] ext_int = 6'd0; reg [7:0] external_vec_id = 8'hFF;
    reg tlb_inv_en = 0; reg [18:0] tlb_inv_vpn2 = 0; reg [7:0] tlb_inv_asid = 0;
    reg [1:0] tlb_inv_scope = 0; reg [5:0] tlb_inv_wired_floor = 0;
    reg sim_exc_req = 0; reg [4:0] sim_exc_code = 0;
    reg coh_snp_v = 0; reg [31:0] coh_snp_addr = 0;
    reg ext_awr = 1, ext_wr = 1, ext_bv = 0, ext_arr = 1, ext_rv = 0, ext_rl = 0;
    reg [3:0] ext_bid = 0, ext_rid = 0; reg [1:0] ext_br = 0, ext_rr = 0; reg [31:0] ext_rd = 0;

    wire coh_stv, ext_awv, ext_wl, ext_wv, ext_brdy, ext_arv, ext_rrdy, dbg_st, dbg_fl, tlb_app;
    wire [31:0] coh_sta, ext_awa, ext_wd, ext_ara;
    wire [3:0] ext_awid, ext_wstb, ext_awc, ext_arid, ext_arc;
    wire [7:0] ext_awl, ext_arl; wire [2:0] ext_aws, ext_awp, ext_ars, ext_arp;
    wire [1:0] ext_awb, ext_awlk, ext_arb, ext_arlk;

    dual_core_axi_subsystem #(.ENABLE_VEIC(1'b1)) u_dc (
        .clk(clk), .rst_n(rst_n),
        .ext_int(ext_int), .external_vec_id(external_vec_id),
        .tlb_inv_en(tlb_inv_en), .tlb_inv_vpn2(tlb_inv_vpn2), .tlb_inv_asid(tlb_inv_asid),
        .tlb_inv_scope(tlb_inv_scope), .tlb_inv_wired_floor(tlb_inv_wired_floor),
        .sim_exception_req(sim_exc_req), .sim_exception_code(sim_exc_code),
        .coh_store_valid(coh_stv), .coh_store_addr(coh_sta),
        .coh_snoop_valid(coh_snp_v), .coh_snoop_addr(coh_snp_addr),
        .ext_awid(ext_awid), .ext_awaddr(ext_awa), .ext_awlen(ext_awl), .ext_awsize(ext_aws),
        .ext_awburst(ext_awb), .ext_awlock(ext_awlk), .ext_awcache(ext_awc), .ext_awprot(ext_awp),
        .ext_awvalid(ext_awv), .ext_awready(ext_awr),
        .ext_wdata(ext_wd), .ext_wstrb(ext_wstb), .ext_wlast(ext_wl), .ext_wvalid(ext_wv), .ext_wready(ext_wr),
        .ext_bid(ext_bid), .ext_bresp(ext_br), .ext_bvalid(ext_bv), .ext_bready(ext_brdy),
        .ext_arid(ext_arid), .ext_araddr(ext_ara), .ext_arlen(ext_arl), .ext_arsize(ext_ars),
        .ext_arburst(ext_arb), .ext_arlock(ext_arlk), .ext_arcache(ext_arc), .ext_arprot(ext_arp),
        .ext_arvalid(ext_arv), .ext_arready(ext_arr),
        .ext_rid(ext_rid), .ext_rdata(ext_rd), .ext_rresp(ext_rr), .ext_rlast(ext_rl), .ext_rvalid(ext_rv), .ext_rready(ext_rrdy),
        .debug_stall(dbg_st), .debug_flush(dbg_fl), .tlb_inv_applied(tlb_app)
    );

    reg [31:0] rom [0:63];
    integer k;
    initial begin
        for (k = 0; k < 64; k = k + 1) rom[k] = 32'd0;
        // Core 1 starts at 0x0000_0000:
        // Read 0x4000_A040 (hits 20'h4000a && addr[11:6]!=0 -> C[68] '1 0'!)
        rom[0] = 32'h3C08_4000; // lui $t0, 0x4000
        rom[1] = 32'h3508_A040; // ori $t0, $t0, 0xA040
        rom[2] = 32'h8D09_0000; // lw  $t1, 0($t0)
        // Also read 0x4000_A000 (hits 20'h4000a && addr[11:6]==0)
        rom[3] = 32'h3C08_4000; // lui $t0, 0x4000
        rom[4] = 32'h3508_A000; // ori $t0, $t0, 0xA000
        rom[5] = 32'h8D09_0000; // lw  $t1, 0($t0)
        // Wave S1: full 32-bit walking 0xFFFF_FFFF / 0x0000_0000 / 0xAAAA_5555 / 0x5555_AAAA
        // across dwdata, drdata, idata_rdata, icpu_rdata, daddr
        rom[6]  = 32'h3C0A_A000; // lui $t2, 0xA000
        rom[7]  = 32'h354A_8000; // ori $t2, $t2, 0x8000
        rom[8]  = 32'h240B_FFFF; // addiu $t3, $0, -1 (0xFFFF_FFFF)
        rom[9]  = 32'hAD4B_0000; // sw $t3, 0($t2)
        rom[10] = 32'h8D4C_0000; // lw $t4, 0($t2)
        rom[11] = 32'hAD40_0004; // sw $0, 4($t2)
        rom[12] = 32'h8D4C_0004; // lw $t4, 4($t2)
        rom[13] = 32'h3C0B_AAAA; // lui $t3, 0xAAAA
        rom[14] = 32'h356B_5555; // ori $t3, $t3, 0x5555
        rom[15] = 32'hAD4B_0008; // sw $t3, 8($t2)
        rom[16] = 32'h8D4C_0008; // lw $t4, 8($t2)
        rom[17] = 32'h000B_5827; // nor $t3, $0, $t3 (0x5555_AAAA)
        rom[18] = 32'hAD4B_000C; // sw $t3, 12($t2)
        rom[19] = 32'h8D4C_000C; // lw $t4, 12($t2)
        // Signal done write to 0xA000_FFFC = 0xDEAD_BEEF
        rom[20] = 32'h3C0A_A000; // lui $t2, 0xA000
        rom[21] = 32'h354A_FFFC; // ori $t2, $t2, 0xFFFC
        rom[22] = 32'h3C0B_DEAD; // lui $t3, 0xDEAD
        rom[23] = 32'h356B_BEEF; // ori $t3, $t3, 0xBEEF
        rom[24] = 32'hAD4B_0000; // sw  $t3, 0($t2)
        rom[25] = 32'h1000_FFFF; // beq $0,$0, .
        rom[26] = 32'h0000_0000; // nop
    end

    reg r_act = 0; reg [31:0] ra = 0; reg [7:0] rl = 0, rc = 0; reg [3:0] rid_q = 0;
    reg aw_seen = 0, w_seen = 0; reg [31:0] wa = 0; reg [3:0] wbid_q = 0;
    reg [15:0] cyc = 0; reg done_seen = 0;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cyc <= 0; done_seen <= 0; r_act <= 0; aw_seen <= 0; w_seen <= 0;
            ext_rv <= 0; ext_rl <= 0; ext_bv <= 0; ext_arr <= 1; ext_awr <= 1; ext_wr <= 1;
            ext_int <= 0; external_vec_id <= 8'hFF; tlb_inv_en <= 0; tlb_inv_vpn2 <= 0;
            tlb_inv_asid <= 0; tlb_inv_scope <= 0; tlb_inv_wired_floor <= 0;
            sim_exc_req <= 0; sim_exc_code <= 0; coh_snp_v <= 0; coh_snp_addr <= 0;
        end else begin
            cyc <= cyc + 1'b1;
            // Toggle sideband input patterns safely
            ext_int <= cyc[5:0];
            external_vec_id <= cyc[7:0];
            tlb_inv_vpn2 <= {cyc[10:0], cyc[7:0]};
            tlb_inv_asid <= cyc[7:0];
            tlb_inv_scope <= cyc[1:0];
            tlb_inv_wired_floor <= cyc[5:0];
            tlb_inv_en <= (cyc == 16'd20 || cyc == 16'd21);
            sim_exc_code <= cyc[4:0];
            sim_exc_req <= 1'b0;
            coh_snp_addr <= (cyc[0]) ? 32'hAAAA_5555 : 32'h5555_AAAA;
            coh_snp_v <= cyc[2];
            ext_arr <= (cyc[1:0] != 2'b01); // both 1 (when idle) & 0 (when busy)!

            if (ext_bv && ext_brdy) ext_bv <= 1'b0;
            if (ext_awv && ext_awr) begin wa <= ext_awa; wbid_q <= ext_awid; aw_seen <= 1'b1; end
            if (ext_wv && ext_wr) begin
                if ((ext_awv && ext_awr ? ext_awa : wa) == 32'hA000_FFFC && ext_wd == 32'hDEAD_BEEF)
                    done_seen <= 1'b1;
                if (ext_wl) w_seen <= 1'b1;
            end
            if (aw_seen && w_seen && !ext_bv) begin ext_bv <= 1'b1; ext_bid <= wbid_q; aw_seen <= 0; w_seen <= 0; end

            if (ext_arv && ext_arr && !r_act) begin
                r_act <= 1'b1; ra <= ext_ara; rl <= ext_arl; rc <= 0; rid_q <= ext_arid;
                ext_rv <= 1'b1; ext_rid <= ext_arid;
                ext_rd <= (ext_ara[31:16] == 16'h0000) ? rom[ext_ara[7:2]] :
                          (ext_ara[3:2] == 2'b00) ? 32'hFFFF_FFFF :
                          (ext_ara[3:2] == 2'b01) ? 32'h0000_0000 :
                          (ext_ara[3:2] == 2'b10) ? 32'hAAAA_5555 : 32'h5555_AAAA;
                ext_rl <= (ext_arl == 0);
            end else if (ext_rv && ext_rrdy) begin
                if (rc == rl) begin ext_rv <= 0; ext_rl <= 0; r_act <= 0; end
                else begin
                    rc <= rc + 1'b1;
                    ext_rd <= (ra[31:16] == 16'h0000) ? rom[ra[7:2] + rc + 1'b1] : 32'h0000_0000;
                    ext_rl <= ((rc + 1'b1) == rl);
                end
            end else if (!r_act) begin
                // Exercise (!rd_busy && ext_rvalid && ext_rlast) -> C[158 '0 1 1 1'] cleanly while rd_busy==0!
                ext_rv <= (cyc >= 16'd120 && cyc <= 16'd124);
                ext_rl <= (cyc >= 16'd120 && cyc <= 16'd135) || cyc[0];
            end
        end
    end

    integer g;
    initial begin
        repeat(4) @(posedge clk); rst_n = 1'b1;
        for (g = 0; g < 1500 && !done_seen; g = g + 1) @(posedge clk);
        if (done_seen) $display("REGRESSION_TEST_SUCCESS tb_dual_core_axi_c5_cov cyc=%0d", g);
        else $display("TIMEOUT cyc=%0d", g);
        $finish;
    end
endmodule
