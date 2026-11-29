`timescale 1ns/1ps
`include "soc_config.vh"

// =============================================================================
// File Name: tb_ddr_subsys_dfi.sv
// Description:
//   End-to-end WP3 verification of ddr_subsys_wrapper (axi_ddr4_dfi_controller
//   + ddr4_phy_wrapper/dfi_phy_stub) connected across external DDR4 x16 pins
//   to off-chip ddr4_dram_behavioral, monitored by ddr4_dfi_jedec_checker.
// =============================================================================

module tb_ddr_subsys_dfi;

    localparam integer T_RCD = 2;
    localparam integer T_RP  = 2;
    localparam integer T_RAS = 4;
    localparam integer T_RFC = 4;
    localparam integer T_WR  = 2;
    localparam integer T_REFI = 96;

    reg clk   = 1'b0;
    reg rst_n = 1'b0;
    always #5 clk = ~clk;

    // AXI4 Master signals
    reg  [3:0]  awid    = 4'd0;
    reg  [31:0] awaddr  = 32'd0;
    reg  [7:0]  awlen   = 8'd0;
    reg  [2:0]  awsize  = 3'd2;
    reg  [1:0]  awburst = 2'b01;
    reg         awvalid = 1'b0;
    wire        awready;
    reg  [31:0] wdata   = 32'd0;
    reg  [3:0]  wstrb   = 4'hF;
    reg         wlast   = 1'b0;
    reg         wvalid  = 1'b0;
    wire        wready;
    wire [3:0]  bid;
    wire [1:0]  bresp;
    wire        bvalid;
    reg         bready  = 1'b1;

    reg  [3:0]  arid    = 4'd0;
    reg  [31:0] araddr  = 32'd0;
    reg  [7:0]  arlen   = 8'd0;
    reg  [2:0]  arsize  = 3'd2;
    reg  [1:0]  arburst = 2'b01;
    reg         arvalid = 1'b0;
    wire        arready;
    wire [3:0]  rid;
    wire [31:0] rdata;
    wire [1:0]  rresp;
    wire        rlast;
    wire        rvalid;
    reg         rready  = 1'b1;

    reg         refresh_req = 1'b0;
    wire        controller_present, init_done, training_done, refresh_busy, fatal_error;
    wire [15:0] error_code;
    wire        last_row_hit, last_row_miss;
    wire        ecc_corr, ecc_uncorr;

    // External DDR4 x16 pins
    wire        ddr_ck_t, ddr_ck_c, ddr_cke, ddr_cs_n, ddr_act_n;
    wire [16:0] ddr_addr;
    wire [1:0]  ddr_ba;
    wire        ddr_bg, ddr_odt, ddr_reset_n;
    wire [15:0] ddr_dq;
    wire [1:0]  ddr_dqs_t, ddr_dqs_c, ddr_dm_n;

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
        .clk                     (clk),
        .rst_n                   (rst_n),
        .s_awid                  (awid),
        .s_awaddr                (awaddr),
        .s_awlen                 (awlen),
        .s_awsize                (awsize),
        .s_awburst               (awburst),
        .s_awvalid               (awvalid),
        .s_awready               (awready),
        .s_wdata                 (wdata),
        .s_wstrb                 (wstrb),
        .s_wlast                 (wlast),
        .s_wvalid                (wvalid),
        .s_wready                (wready),
        .s_bid                   (bid),
        .s_bresp                 (bresp),
        .s_bvalid                (bvalid),
        .s_bready                (bready),
        .s_arid                  (arid),
        .s_araddr                (araddr),
        .s_arlen                 (arlen),
        .s_arsize                (arsize),
        .s_arburst               (arburst),
        .s_arvalid               (arvalid),
        .s_arready               (arready),
        .s_rid                   (rid),
        .s_rdata                 (rdata),
        .s_rresp                 (rresp),
        .s_rlast                 (rlast),
        .s_rvalid                (rvalid),
        .s_rready                (rready),
        .refresh_req             (refresh_req),
        .controller_present      (controller_present),
        .init_done               (init_done),
        .training_done           (training_done),
        .refresh_busy            (refresh_busy),
        .fatal_error             (fatal_error),
        .error_code              (error_code),
        .last_row_hit            (last_row_hit),
        .last_row_miss           (last_row_miss),
        .ecc_correctable_error   (ecc_corr),
        .ecc_uncorrectable_error (ecc_uncorr),
        .ddr_ck_t                (ddr_ck_t),
        .ddr_ck_c                (ddr_ck_c),
        .ddr_cke                 (ddr_cke),
        .ddr_cs_n                (ddr_cs_n),
        .ddr_act_n               (ddr_act_n),
        .ddr_addr                (ddr_addr),
        .ddr_ba                  (ddr_ba),
        .ddr_bg                  (ddr_bg),
        .ddr_odt                 (ddr_odt),
        .ddr_reset_n             (ddr_reset_n),
        .ddr_dq                  (ddr_dq),
        .ddr_dqs_t               (ddr_dqs_t),
        .ddr_dqs_c               (ddr_dqs_c),
        .ddr_dm_n                (ddr_dm_n)
    );

    // Off-chip DDR4 x16 DRAM model connected ONLY via external pins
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

    // DFI 4.0 + JEDEC timing & bank-legality checker
    integer vio_cnt, act_cnt, rd_cnt, wr_cnt, pre_cnt, ref_cnt;
    ddr4_dfi_jedec_checker #(
        .T_RCD (T_RCD),
        .T_RP  (T_RP),
        .T_RAS (T_RAS),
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

    // Watchdog timeout so a protocol stall never hangs CI
    initial begin
        #500000;
        $display("ERROR: tb_ddr_subsys_dfi watchdog timeout (state=%0d init_done=%b refresh_busy=%b)",
                 dut.u_ddr4_ctrl.state, init_done, refresh_busy);
        $fatal(1, "tb_ddr_subsys_dfi timeout");
    end

    task automatic axi_write_word(
        input [3:0]  id,
        input [31:0] addr,
        input [31:0] data,
        input [3:0]  strb,
        input [1:0]  exp_resp
    );
        begin
            @(negedge clk);
            awid    = id;
            awaddr  = addr;
            awlen   = 8'd0;
            awsize  = 3'd2;
            awburst = 2'b01;
            awvalid = 1'b1;
            @(posedge clk);
            while (!awready) @(posedge clk);
            @(negedge clk);
            awvalid = 1'b0;

            wdata   = data;
            wstrb   = strb;
            wlast   = 1'b1;
            wvalid  = 1'b1;
            @(posedge clk);
            while (!wready) @(posedge clk);
            @(negedge clk);
            wvalid  = 1'b0;
            wlast   = 1'b0;

            @(posedge clk);
            while (!bvalid) @(posedge clk);
            if ((bresp !== exp_resp) || (bid !== id)) begin
                $display("ERROR: write B resp mismatch addr=0x%08x bresp=%b exp=%b bid=%0h exp_id=%0h",
                         addr, bresp, exp_resp, bid, id);
                err_count = err_count + 1;
            end
        end
    endtask

    task automatic axi_write_burst4(
        input [3:0]  id,
        input [31:0] base_addr,
        input [31:0] seed_val
    );
        integer b;
        begin
            @(negedge clk);
            awid    = id;
            awaddr  = base_addr;
            awlen   = 8'd3;
            awsize  = 3'd2;
            awburst = 2'b01;
            awvalid = 1'b1;
            @(posedge clk);
            while (!awready) @(posedge clk);
            @(negedge clk);
            awvalid = 1'b0;

            for (b = 0; b < 4; b = b + 1) begin
                wdata  = seed_val + b;
                wstrb  = 4'hF;
                wlast  = (b == 3);
                wvalid = 1'b1;
                @(posedge clk);
                while (!wready) @(posedge clk);
                @(negedge clk);
            end
            wvalid = 1'b0;
            wlast  = 1'b0;

            @(posedge clk);
            while (!bvalid) @(posedge clk);
            if (bresp !== 2'b00) begin
                $display("ERROR: burst4 write failed addr=0x%08x bresp=%b", base_addr, bresp);
                err_count = err_count + 1;
            end
        end
    endtask

    task automatic axi_read_word(
        input [3:0]  id,
        input [31:0] addr,
        input [31:0] exp_data,
        input [1:0]  exp_resp
    );
        begin
            @(negedge clk);
            arid    = id;
            araddr  = addr;
            arlen   = 8'd0;
            arsize  = 3'd2;
            arburst = 2'b01;
            arvalid = 1'b1;
            @(posedge clk);
            while (!arready) @(posedge clk);
            @(negedge clk);
            arvalid = 1'b0;

            @(posedge clk);
            while (!rvalid) @(posedge clk);
            if ((rresp !== exp_resp) || (rid !== id) || !rlast ||
                ((exp_resp == 2'b00) && (rdata !== exp_data))) begin
                $display("ERROR: read mismatch addr=0x%08x got=0x%08x exp=0x%08x rresp=%b exp_resp=%b",
                         addr, rdata, exp_data, rresp, exp_resp);
                err_count = err_count + 1;
            end
        end
    endtask

    task automatic axi_read_burst4(
        input [3:0]  id,
        input [31:0] base_addr,
        input [31:0] seed_val
    );
        integer b;
        begin
            @(negedge clk);
            arid    = id;
            araddr  = base_addr;
            arlen   = 8'd3;
            arsize  = 3'd2;
            arburst = 2'b01;
            arvalid = 1'b1;
            @(posedge clk);
            while (!arready) @(posedge clk);
            @(negedge clk);
            arvalid = 1'b0;

            for (b = 0; b < 4; b = b + 1) begin
                @(posedge clk);
                while (!rvalid) @(posedge clk);
                if ((rdata !== (seed_val + b)) || (rresp !== 2'b00) || (rlast !== (b == 3))) begin
                    $display("ERROR: burst4 read beat=%0d addr=0x%08x got=0x%08x exp=0x%08x rlast=%b",
                             b, base_addr + (b*4), rdata, seed_val + b, rlast);
                    err_count = err_count + 1;
                end
            end
        end
    endtask

    initial begin
        rst_n = 1'b0;
        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // 1. Wait for DFI init handshake completion
        while (!init_done) @(posedge clk);
        if (!controller_present || !training_done || fatal_error) begin
            $display("ERROR: unexpected post-init status");
            err_count = err_count + 1;
        end

        // 2. Single-word write + byte-strobe partial overwrite + readback
        axi_write_word(4'h1, `SOC_DDR_BASE + 32'h0000_0010, 32'h1122_3344, 4'hF, 2'b00);
        axi_write_word(4'h2, `SOC_DDR_BASE + 32'h0000_0010, 32'hAA00_BB00, 4'b1010, 2'b00);
        axi_read_word (4'h3, `SOC_DDR_BASE + 32'h0000_0010, 32'hAA22_BB44, 2'b00);

        // 3. Multi-beat INCR burst4 across different banks & rows (triggers row-hit + PRE+ACT miss)
        axi_write_burst4(4'h4, `SOC_DDR_BASE + 32'h0000_0100, 32'hCAFE_1000); // bank 1, row 0
        axi_write_burst4(4'h5, `SOC_DDR_BASE + 32'h0000_1200, 32'hBEEF_2000); // bank 2, row 1
        axi_write_burst4(4'h6, `SOC_DDR_BASE + 32'h0000_2540, 32'hDEAD_3000); // bank 5, row 2
        axi_read_burst4 (4'h7, `SOC_DDR_BASE + 32'h0000_0100, 32'hCAFE_1000);
        axi_read_burst4 (4'h8, `SOC_DDR_BASE + 32'h0000_1200, 32'hBEEF_2000);
        axi_read_burst4 (4'h9, `SOC_DDR_BASE + 32'h0000_2540, 32'hDEAD_3000);

        // 4. Explicit refresh request while a bank is open (verifies PRE -> tRP -> REF -> tRFC)
        @(negedge clk);
        refresh_req = 1'b1;
        while (!refresh_busy) @(posedge clk);
        @(negedge clk);
        refresh_req = 1'b0;
        while (refresh_busy) @(posedge clk);

        // 5. PHY update handshake (dfi_phyupd_req -> dfi_phyupd_ack)
        @(negedge clk);
        dut.u_ddr4_phy.u_dfi_phy_stub.dfi_phyupd_req = 1'b1;
        while (!dut.dfi_phyupd_ack) @(posedge clk);
        repeat (2) @(posedge clk);
        while (dut.dfi_phyupd_ack) @(posedge clk);

        // 6. Verify data retention after refresh + phyupd
        axi_read_word(4'hA, `SOC_DDR_BASE + 32'h0000_0010, 32'hAA22_BB44, 2'b00);

        // 7. Out-of-range AXI DECERR check
        axi_read_word(4'hB, 32'h0000_0000, 32'd0, 2'b11);
        axi_write_word(4'hC, 32'h0000_0000, 32'h5555_5555, 4'hF, 2'b11);

        repeat (4) @(posedge clk);

        if (vio_cnt != 0) begin
            $display("ERROR: DFI/JEDEC checker reported %0d violations", vio_cnt);
            err_count = err_count + vio_cnt;
        end
        if ((act_cnt == 0) || (rd_cnt == 0) || (wr_cnt == 0) || (pre_cnt == 0) || (ref_cnt == 0)) begin
            $display("ERROR: missing DDR4 command coverage act=%0d rd=%0d wr=%0d pre=%0d ref=%0d",
                     act_cnt, rd_cnt, wr_cnt, pre_cnt, ref_cnt);
            err_count = err_count + 1;
        end

        if (err_count == 0) begin
            $display("REGRESSION_TEST_SUCCESS ddr_dfi_protocol act=%0d rd=%0d wr=%0d pre=%0d ref=%0d vio=0",
                     act_cnt, rd_cnt, wr_cnt, pre_cnt, ref_cnt);
            $finish;
        end else begin
            $display("REGRESSION_TEST_FAILURE ddr_dfi_protocol errors=%0d", err_count);
            $fatal(1, "ddr_dfi_protocol failed");
        end
    end

endmodule
