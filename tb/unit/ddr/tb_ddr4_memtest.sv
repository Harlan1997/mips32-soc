`timescale 1ns/1ps
`include "soc_config.vh"

// =============================================================================
// File Name: tb_ddr4_memtest.sv
// Description:
//   WP6 DDR4 memory stress gate on ddr_subsys_wrapper + dfi_phy_stub +
//   off-chip ddr4_dram_behavioral monitored by ddr4_dfi_jedec_checker:
//     1. March-C- across multiple banks & rows
//     2. Walking-1 / Walking-0 on 32-bit data bus & address lines (col/bank/bg/row)
//     3. 256-op pseudo-random LFSR read/write + partial byte-strobe stress
//        concurrent with auto-refresh (T_REFI=64) & PHY update handshakes
// =============================================================================

module tb_ddr4_memtest;

    localparam integer T_RCD  = 2;
    localparam integer T_RP   = 2;
    localparam integer T_RAS  = 4;
    localparam integer T_RFC  = 4;
    localparam integer T_WR   = 2;
    localparam integer T_REFI = 64;

    reg clk   = 1'b0;
    reg rst_n = 1'b0;
    always #5 clk = ~clk;

    reg  [3:0]  awid = 0, arid = 0;
    reg  [31:0] awaddr = 0, araddr = 0, wdata = 0;
    reg  [7:0]  awlen = 0, arlen = 0;
    reg  [2:0]  awsize = 3'd2, arsize = 3'd2;
    reg  [1:0]  awburst = 2'b01, arburst = 2'b01;
    reg         awvalid = 0, wvalid = 0, wlast = 0, arvalid = 0;
    reg  [3:0]  wstrb = 4'hF;
    wire        awready, wready, bvalid, arready, rlast, rvalid;
    wire [3:0]  bid, rid;
    wire [1:0]  bresp, rresp;
    wire [31:0] rdata;
    wire        init_done, refresh_busy, fatal_error;

    wire        ddr_ck_t, ddr_ck_c, ddr_cke, ddr_cs_n, ddr_act_n;
    wire [16:0] ddr_addr;
    wire [1:0]  ddr_ba, ddr_dm_n;
    wire        ddr_bg, ddr_odt, ddr_reset_n;
    wire [15:0] ddr_dq;
    wire [1:0]  ddr_dqs_t, ddr_dqs_c;

    ddr_subsys_wrapper #(
        .T_RCD       (T_RCD),
        .T_RP        (T_RP),
        .T_RAS       (T_RAS),
        .T_RFC       (T_RFC),
        .T_REFI      (T_REFI),
        .T_WR        (T_WR),
        .INIT_CYCLES (4),
        .RD_LATENCY  (2),
        .FAST_MODE   (1'b0)
    ) dut (
        .clk         (clk),
        .rst_n       (rst_n),
        .s_awid      (awid),
        .s_awaddr    (awaddr),
        .s_awlen     (awlen),
        .s_awsize    (awsize),
        .s_awburst   (awburst),
        .s_awvalid   (awvalid),
        .s_awready   (awready),
        .s_wdata     (wdata),
        .s_wstrb     (wstrb),
        .s_wlast     (wlast),
        .s_wvalid    (wvalid),
        .s_wready    (wready),
        .s_bid       (bid),
        .s_bresp     (bresp),
        .s_bvalid    (bvalid),
        .s_bready    (1'b1),
        .s_arid      (arid),
        .s_araddr    (araddr),
        .s_arlen     (arlen),
        .s_arsize    (arsize),
        .s_arburst   (arburst),
        .s_arvalid   (arvalid),
        .s_arready   (arready),
        .s_rid       (rid),
        .s_rdata     (rdata),
        .s_rresp     (rresp),
        .s_rlast     (rlast),
        .s_rvalid    (rvalid),
        .s_rready    (1'b1),
        .refresh_req (1'b0),
        .init_done   (init_done),
        .refresh_busy(refresh_busy),
        .fatal_error (fatal_error),
        .ddr_ck_t    (ddr_ck_t),
        .ddr_ck_c    (ddr_ck_c),
        .ddr_cke     (ddr_cke),
        .ddr_cs_n    (ddr_cs_n),
        .ddr_act_n   (ddr_act_n),
        .ddr_addr    (ddr_addr),
        .ddr_ba      (ddr_ba),
        .ddr_bg      (ddr_bg),
        .ddr_odt     (ddr_odt),
        .ddr_reset_n (ddr_reset_n),
        .ddr_dq      (ddr_dq),
        .ddr_dqs_t   (ddr_dqs_t),
        .ddr_dqs_c   (ddr_dqs_c),
        .ddr_dm_n    (ddr_dm_n)
    );

    ddr4_dram_behavioral #(
        .MEM_DEPTH_WORDS (65536),
        .RD_LATENCY      (2)
    ) u_ext_dram (
        .ddr_ck_t    (ddr_ck_t),
        .ddr_ck_c    (ddr_ck_c),
        .ddr_cke     (ddr_cke),
        .ddr_cs_n    (ddr_cs_n),
        .ddr_act_n   (ddr_act_n),
        .ddr_addr    (ddr_addr),
        .ddr_ba      (ddr_ba),
        .ddr_bg      (ddr_bg),
        .ddr_odt     (ddr_odt),
        .ddr_reset_n (ddr_reset_n),
        .ddr_dq      (ddr_dq),
        .ddr_dqs_t   (ddr_dqs_t),
        .ddr_dqs_c   (ddr_dqs_c),
        .ddr_dm_n    (ddr_dm_n)
    );

    integer vio_cnt, act_cnt, rd_cnt, wr_cnt, pre_cnt, ref_cnt;
    ddr4_dfi_jedec_checker #(
        .T_RCD (T_RCD),
        .T_RP  (T_RP),
        .T_RAS (T_RAS),
        .T_RC  (T_RAS + T_RP),
        .T_RFC (T_RFC),
        .T_WR  (T_WR)
    ) u_checker (
        .clk               (clk),
        .rst_n             (rst_n),
        .dfi_address       (dut.dfi_address),
        .dfi_bank          (dut.dfi_bank),
        .dfi_bg            (dut.dfi_bg),
        .dfi_act_n         (dut.dfi_act_n),
        .dfi_ras_n         (dut.dfi_ras_n),
        .dfi_cas_n         (dut.dfi_cas_n),
        .dfi_we_n          (dut.dfi_we_n),
        .dfi_cs_n          (dut.dfi_cs_n),
        .dfi_wrdata_en     (dut.dfi_wrdata_en),
        .dfi_rddata_en     (dut.dfi_rddata_en),
        .dfi_init_start    (dut.dfi_init_start),
        .dfi_init_complete (dut.dfi_init_complete),
        .dfi_ctrlupd_req   (dut.dfi_ctrlupd_req),
        .dfi_phyupd_req    (dut.dfi_phyupd_req),
        .dfi_phyupd_ack    (dut.dfi_phyupd_ack),
        .violation_count   (vio_cnt),
        .cmd_act_count     (act_cnt),
        .cmd_rd_count      (rd_cnt),
        .cmd_wr_count      (wr_cnt),
        .cmd_pre_count     (pre_cnt),
        .cmd_ref_count     (ref_cnt)
    );

    integer err_count = 0;

    initial begin
        #5000000;
        $fatal(1, "tb_ddr4_memtest watchdog timeout");
    end

    task automatic axi_write(input [31:0] addr, input [31:0] data, input [3:0] strb);
        begin
            @(negedge clk);
            awid = 4'h1; awaddr = addr; awlen = 8'd0; awsize = 3'd2; awburst = 2'b01; awvalid = 1'b1;
            @(posedge clk); while (!awready) @(posedge clk);
            @(negedge clk); awvalid = 1'b0;
            wdata = data; wstrb = strb; wlast = 1'b1; wvalid = 1'b1;
            @(posedge clk); while (!wready) @(posedge clk);
            @(negedge clk); wvalid = 1'b0; wlast = 1'b0;
            @(posedge clk); while (!bvalid) @(posedge clk);
            if (bresp !== 2'b00) err_count = err_count + 1;
        end
    endtask

    task automatic axi_read_expect(input [31:0] addr, input [31:0] exp_data);
        begin
            @(negedge clk);
            arid = 4'h2; araddr = addr; arlen = 8'd0; arsize = 3'd2; arburst = 2'b01; arvalid = 1'b1;
            @(posedge clk); while (!arready) @(posedge clk);
            @(negedge clk); arvalid = 1'b0;
            @(posedge clk); while (!rvalid) @(posedge clk);
            if ((rresp !== 2'b00) || (rdata !== exp_data)) begin
                $display("ERROR: memtest mismatch addr=0x%08x got=0x%08x exp=0x%08x", addr, rdata, exp_data);
                err_count = err_count + 1;
            end
        end
    endtask

    // Golden scoreboard for 64-entry random test window across 8 banks x 8 rows
    reg [31:0] golden [0:63];
    reg [31:0] lfsr;
    integer    i, idx;
    reg [31:0] addr, val;
    reg [3:0]  st;

    function automatic [31:0] idx_to_addr(input integer k);
        // Spread across 8 banks (bits 10:8) and 8 rows (bits 14:12)
        idx_to_addr = `SOC_DDR_BASE + 32'h0002_0000 + ((k & 7) << 8) + (((k >> 3) & 7) << 12) + ((k & 3) << 2);
    endfunction

    initial begin
        rst_n = 1'b0;
        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        while (!init_done) @(posedge clk);

        // 1. March-C- over 32 addresses spanning banks & rows
        for (i = 0; i < 32; i = i + 1) axi_write(idx_to_addr(i), 32'h0000_0000, 4'hF);
        for (i = 0; i < 32; i = i + 1) begin
            axi_read_expect(idx_to_addr(i), 32'h0000_0000);
            axi_write(idx_to_addr(i), 32'hFFFF_FFFF, 4'hF);
        end
        for (i = 0; i < 32; i = i + 1) begin
            axi_read_expect(idx_to_addr(i), 32'hFFFF_FFFF);
            axi_write(idx_to_addr(i), 32'h0000_0000, 4'hF);
        end
        for (i = 31; i >= 0; i = i - 1) begin
            axi_read_expect(idx_to_addr(i), 32'h0000_0000);
            axi_write(idx_to_addr(i), 32'hFFFF_FFFF, 4'hF);
        end
        for (i = 31; i >= 0; i = i - 1) begin
            axi_read_expect(idx_to_addr(i), 32'hFFFF_FFFF);
            axi_write(idx_to_addr(i), 32'h0000_0000, 4'hF);
        end
        for (i = 0; i < 32; i = i + 1) axi_read_expect(idx_to_addr(i), 32'h0000_0000);

        // 2. Walking-1 / Walking-0 on 32-bit data bus
        for (i = 0; i < 32; i = i + 1) begin
            axi_write(`SOC_DDR_BASE + 32'h0000_0040, (32'd1 << i), 4'hF);
            axi_read_expect(`SOC_DDR_BASE + 32'h0000_0040, (32'd1 << i));
            axi_write(`SOC_DDR_BASE + 32'h0000_0040, ~(32'd1 << i), 4'hF);
            axi_read_expect(`SOC_DDR_BASE + 32'h0000_0040, ~(32'd1 << i));
        end

        // 3. Walking-1 on address lines (word, col, bank, bank-group, row bits 2..17)
        for (i = 2; i <= 17; i = i + 1) begin
            addr = `SOC_DDR_BASE + (32'd1 << i);
            axi_write(addr, 32'hA000_0000 | i, 4'hF);
        end
        for (i = 2; i <= 17; i = i + 1) begin
            addr = `SOC_DDR_BASE + (32'd1 << i);
            axi_read_expect(addr, 32'hA000_0000 | i);
        end

        // 4. 256-op pseudo-random LFSR R/W + byte-strobe stress concurrent with auto-refresh & phyupd
        for (i = 0; i < 64; i = i + 1) begin
            golden[i] = 32'h1357_0000 + i;
            axi_write(idx_to_addr(i), golden[i], 4'hF);
        end
        lfsr = 32'hACE1_BEEF;
        for (i = 0; i < 256; i = i + 1) begin
            lfsr = {lfsr[30:0], lfsr[31] ^ lfsr[21] ^ lfsr[1] ^ lfsr[0]};
            idx  = lfsr[5:0];
            addr = idx_to_addr(idx);
            if (lfsr[6]) begin
                val = lfsr ^ (i * 32'h0101_0101);
                st  = (lfsr[10:7] == 4'd0) ? 4'hF : lfsr[10:7];
                axi_write(addr, val, st);
                if (st[0]) golden[idx][7:0]   = val[7:0];
                if (st[1]) golden[idx][15:8]  = val[15:8];
                if (st[2]) golden[idx][23:16] = val[23:16];
                if (st[3]) golden[idx][31:24] = val[31:24];
            end else begin
                axi_read_expect(addr, golden[idx]);
            end
            // Periodically inject a DFI PHY update handshake mid-traffic
            if ((i & 63) == 31) begin
                @(negedge clk);
                dut.u_ddr4_phy.u_dfi_phy_stub.dfi_phyupd_req = 1'b1;
                while (!dut.dfi_phyupd_ack) @(posedge clk);
                while (dut.dfi_phyupd_ack) @(posedge clk);
            end
        end
        // Final full scoreboard sweep
        for (i = 0; i < 64; i = i + 1) axi_read_expect(idx_to_addr(i), golden[i]);

        if (vio_cnt != 0) begin
            $display("ERROR: memtest DFI/JEDEC checker reported %0d violations", vio_cnt);
            err_count = err_count + vio_cnt;
        end
        if (ref_cnt == 0) begin
            $display("ERROR: memtest observed 0 auto-refreshes");
            err_count = err_count + 1;
        end

        if (err_count == 0) begin
            $display("REGRESSION_TEST_SUCCESS ddr4_memtest ops=256 act=%0d rd=%0d wr=%0d pre=%0d ref=%0d vio=0",
                     act_cnt, rd_cnt, wr_cnt, pre_cnt, ref_cnt);
            $finish;
        end else begin
            $fatal(1, "ddr4_memtest failed errors=%0d", err_count);
        end
    end

endmodule
