`timescale 1ns/1ps
`include "soc_config.vh"

// =============================================================================
// File Name: tb_ddr4_ecc_inject.sv
// Description:
//   WP6 DDR4 ECC / RAS verification gate:
//     1. Single-bit error (SBE) injection across data & parity bit positions:
//        verifies automatic correction, ecc_correctable_error=1,
//        ecc_uncorrectable_error=0, and AXI RRESP=OKAY.
//     2. Double-bit error (DBE) injection:
//        verifies ecc_uncorrectable_error=1 and AXI RRESP=SLVERR (2'b10).
//     3. Product ddr_subsys_wrapper fatal fault containment (INJECT_FATAL=1):
//        verifies fatal_error=1, init_done=0, error_code != 0.
// =============================================================================

module tb_ddr4_ecc_inject;

    reg clk   = 1'b0;
    reg rst_n = 1'b0;
    always #5 clk = ~clk;

    // 1. ECC-enabled controller instance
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
    wire        init_done, ecc_corr, ecc_uncorr, fatal_err;
    wire [15:0] err_code;

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS         (256),
        .INIT_CYCLES             (2),
        .COMMAND_LATENCY         (2),
        .REFRESH_INTERVAL_CYCLES (0),
        .ENABLE_ECC              (1'b1),
        .FAST_MODE               (1'b1)
    ) u_ecc_dut (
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
        .s_bready                (1'b1),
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
        .s_rready                (1'b1),
        .refresh_req             (1'b0),
        .init_done               (init_done),
        .fatal_error             (fatal_err),
        .ecc_correctable_error   (ecc_corr),
        .ecc_uncorrectable_error (ecc_uncorr),
        .error_code              (err_code)
    );

    // 2. Product ddr_subsys_wrapper fatal RAS containment check
    wire        sub_init_done, sub_fatal;
    wire [15:0] sub_err_code;
    wire        sub_ck_t, sub_ck_c, sub_cke, sub_cs_n, sub_act_n;
    wire [16:0] sub_addr;
    wire [1:0]  sub_ba, sub_dm_n;
    wire        sub_bg, sub_odt, sub_reset_n;
    wire [15:0] sub_dq;
    wire [1:0]  sub_dqs_t, sub_dqs_c;

    ddr_subsys_wrapper #(
        .INJECT_FATAL (1'b1),
        .INIT_CYCLES  (2)
    ) u_fatal_subsys (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .s_awid                  (4'd0),
        .s_awaddr                (32'd0),
        .s_awlen                 (8'd0),
        .s_awsize                (3'd2),
        .s_awburst               (2'b01),
        .s_awvalid               (1'b0),
        .s_wdata                 (32'd0),
        .s_wstrb                 (4'hF),
        .s_wlast                 (1'b0),
        .s_wvalid                (1'b0),
        .s_bready                (1'b1),
        .s_arid                  (4'd0),
        .s_araddr                (32'd0),
        .s_arlen                 (8'd0),
        .s_arsize                (3'd2),
        .s_arburst               (2'b01),
        .s_arvalid               (1'b0),
        .s_rready                (1'b1),
        .refresh_req             (1'b0),
        .init_done               (sub_init_done),
        .fatal_error             (sub_fatal),
        .error_code              (sub_err_code),
        .ddr_ck_t                (sub_ck_t),
        .ddr_ck_c                (sub_ck_c),
        .ddr_cke                 (sub_cke),
        .ddr_cs_n                (sub_cs_n),
        .ddr_act_n               (sub_act_n),
        .ddr_addr                (sub_addr),
        .ddr_ba                  (sub_ba),
        .ddr_bg                  (sub_bg),
        .ddr_odt                 (sub_odt),
        .ddr_reset_n             (sub_reset_n),
        .ddr_dq                  (sub_dq),
        .ddr_dqs_t               (sub_dqs_t),
        .ddr_dqs_c               (sub_dqs_c),
        .ddr_dm_n                (sub_dm_n)
    );

    integer err_count = 0;
    integer sbe_pass  = 0;
    integer dbe_pass  = 0;

    initial begin
        #500000;
        $fatal(1, "tb_ddr4_ecc_inject watchdog timeout");
    end

    task automatic axi_write(input [31:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            awaddr = addr; awvalid = 1'b1;
            @(posedge clk); while (!awready) @(posedge clk);
            @(negedge clk); awvalid = 1'b0;
            wdata = data; wstrb = 4'hF; wlast = 1'b1; wvalid = 1'b1;
            @(posedge clk); while (!wready) @(posedge clk);
            @(negedge clk); wvalid = 1'b0; wlast = 1'b0;
            @(posedge clk); while (!bvalid) @(posedge clk);
        end
    endtask

    task automatic axi_read_check(
        input [31:0] addr,
        input [31:0] exp_data,
        input [1:0]  exp_resp,
        input        exp_corr,
        input        exp_uncorr
    );
        begin
            @(negedge clk);
            araddr = addr; arvalid = 1'b1;
            @(posedge clk); while (!arready) @(posedge clk);
            @(negedge clk); arvalid = 1'b0;
            @(posedge clk); while (!rvalid) @(posedge clk);
            if ((rresp !== exp_resp) ||
                ((exp_resp == 2'b00) && (rdata !== exp_data)) ||
                (ecc_corr !== exp_corr) ||
                (ecc_uncorr !== exp_uncorr)) begin
                $display("ERROR: ECC check failed addr=0x%08x rdata=0x%08x(exp=0x%08x) rresp=%b(exp=%b) corr=%b(exp=%b) uncorr=%b(exp=%b)",
                         addr, rdata, exp_data, rresp, exp_resp, ecc_corr, exp_corr, ecc_uncorr, exp_uncorr);
                err_count = err_count + 1;
            end
        end
    endtask

    integer bit_pos;
    reg [31:0] pattern;
    initial begin
        rst_n = 1'b0;
        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        while (!init_done) @(posedge clk);

        // 1. Single-bit error injection across overall-parity, Hamming-parity, and data bits
        pattern = 32'hCAFE_BABE;
        for (bit_pos = 0; bit_pos < 39; bit_pos = bit_pos + 7) begin
            axi_write(`SOC_DDR_BASE + 32'h0000_0020, pattern);
            u_ecc_dut.u_backing_mem.ecc_ram[8] = u_ecc_dut.u_backing_mem.ecc_ram[8] ^ (39'd1 << bit_pos);
            axi_read_check(`SOC_DDR_BASE + 32'h0000_0020, pattern, 2'b00, 1'b1, 1'b0);
            sbe_pass = sbe_pass + 1;
        end

        // 2. Double-bit error injection -> must assert uncorrectable & propagate AXI SLVERR (2'b10)
        axi_write(`SOC_DDR_BASE + 32'h0000_0024, 32'h1234_5678);
        u_ecc_dut.u_backing_mem.ecc_ram[9] = u_ecc_dut.u_backing_mem.ecc_ram[9] ^ 39'h00_0000_0005;
        axi_read_check(`SOC_DDR_BASE + 32'h0000_0024, 32'd0, 2'b10, 1'b0, 1'b1);
        dbe_pass = dbe_pass + 1;

        // 3. Verify ddr_subsys_wrapper fatal fault containment
        if (!sub_fatal || sub_init_done || (sub_err_code == 16'd0)) begin
            $display("ERROR: ddr_subsys_wrapper INJECT_FATAL failed fatal=%b init_done=%b err_code=0x%04x",
                     sub_fatal, sub_init_done, sub_err_code);
            err_count = err_count + 1;
        end

        if (err_count == 0) begin
            $display("REGRESSION_TEST_SUCCESS ddr4_ecc_inject sbe=%0d dbe=%0d fatal_ok=1", sbe_pass, dbe_pass);
            $finish;
        end else begin
            $fatal(1, "ddr4_ecc_inject failed errors=%0d", err_count);
        end
    end

endmodule
