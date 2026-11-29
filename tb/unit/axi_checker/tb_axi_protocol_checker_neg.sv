// =============================================================================
// File Name: tb_axi_protocol_checker_neg.sv
// Design:    AXI4 Protocol Checker Positive & Negative Self-Test (Gap #12)
// Description:
//   Proves that axi_protocol_checker passes clean legal traffic (including
//   multi-outstanding, WRAP, INCR, and exclusive EXOKAY) AND actively catches
//   every injected AXI4 protocol violation (12 negative scenarios).
// =============================================================================
`timescale 1ns/1ps

module tb_axi_protocol_checker_neg;
    logic        clk = 1'b0;
    logic        rst_n = 1'b0;
    always #5 clk = ~clk;

    logic [3:0]  awid, arid, bid, rid, wstrb, awcache, arcache;
    logic [31:0] awaddr, araddr, wdata, rdata;
    logic [7:0]  awlen, arlen;
    logic [2:0]  awsize, arsize, awprot, arprot;
    logic [1:0]  awburst, arburst, awlock, arlock, bresp, rresp;
    logic        awvalid, awready, wlast, wvalid, wready, bvalid, bready;
    logic        arvalid, arready, rlast, rvalid, rready;

    axi_protocol_checker #(
        .CHECKER_NAME("selftest_axi"),
        .REQUIRE_SINGLE_OUTSTANDING(1'b0),
        .REQUIRE_W_AFTER_AW(1'b1),
        .CHECK_BURST_SPEC(1'b1),
        .CHECK_EXOKAY(1'b1),
        .MAX_OUTSTANDING(2),
        .SILENT_ERROR_COUNT(1'b1)
    ) dut (.*);

    int unsigned fail_cnt = 0;

    task automatic idle_bus();
        awid = 0; awaddr = 0; awlen = 0; awsize = 3'd2; awburst = 2'b01; awlock = 0; awcache = 0; awprot = 0;
        awvalid = 0; awready = 0;
        wdata = 0; wstrb = 4'hF; wlast = 0; wvalid = 0; wready = 0;
        bid = 0; bresp = 0; bvalid = 0; bready = 0;
        arid = 0; araddr = 0; arlen = 0; arsize = 3'd2; arburst = 2'b01; arlock = 0; arcache = 0; arprot = 0;
        arvalid = 0; arready = 0;
        rid = 0; rdata = 0; rresp = 0; rlast = 0; rvalid = 0; rready = 0;
    endtask

    task automatic do_reset();
        idle_bus();
        rst_n = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        @(posedge clk);
    endtask

    task automatic expect_delta(string tag, int unsigned before_cnt, int unsigned min_delta);
        if (dut.err_count < before_cnt + min_delta) begin
            $display("FAIL [%s]: expected err_count delta >= %0d, before=%0d after=%0d",
                     tag, min_delta, before_cnt, dut.err_count);
            fail_cnt++;
        end else begin
            $display("PASS [%s]: caught violation (delta=%0d)", tag, dut.err_count - before_cnt);
        end
    endtask

    int unsigned c0;

    initial begin
        // ---------------------------------------------------------------------
        // Case 0: Legal multi-outstanding INCR + WRAP + Exclusive EXOKAY
        // ---------------------------------------------------------------------
        do_reset();
        @(negedge clk);
        // Issue 2 outstanding reads: ID=1 exclusive 1-beat, ID=2 legal 4-beat WRAP
        arid = 4'h1; araddr = 32'h0000_0100; arlen = 8'd0; arsize = 3'd2; arburst = 2'b01; arlock = 2'b01;
        arvalid = 1'b1; arready = 1'b1;
        @(posedge clk); @(negedge clk);
        arid = 4'h2; araddr = 32'h0000_0200; arlen = 8'd3; arsize = 3'd2; arburst = 2'b10; arlock = 2'b00;
        @(posedge clk); @(negedge clk);
        arvalid = 1'b0; arready = 1'b0;
        // Return EXOKAY for exclusive ID=1
        rid = 4'h1; rresp = 2'b01; rlast = 1'b1; rvalid = 1'b1; rready = 1'b1;
        @(posedge clk); @(negedge clk);
        // Return 4 OKAY beats for WRAP ID=2
        rid = 4'h2; rresp = 2'b00;
        for (int b = 0; b < 4; b++) begin
            rlast = (b == 3);
            @(posedge clk); @(negedge clk);
        end
        rvalid = 1'b0; rready = 1'b0;
        // Exclusive write with EXOKAY BRESP
        awid = 4'h3; awaddr = 32'h0000_0300; awlen = 8'd0; awsize = 3'd2; awburst = 2'b01; awlock = 2'b01;
        awvalid = 1'b1; awready = 1'b1;
        @(posedge clk); @(negedge clk);
        awvalid = 1'b0; awready = 1'b0;
        wdata = 32'h1234_5678; wstrb = 4'hF; wlast = 1'b1; wvalid = 1'b1; wready = 1'b1;
        @(posedge clk); @(negedge clk);
        wvalid = 1'b0; wready = 1'b0;
        bid = 4'h3; bresp = 2'b01; bvalid = 1'b1; bready = 1'b1;
        @(posedge clk); @(negedge clk);
        bvalid = 1'b0; bready = 1'b0;
        @(posedge clk);
        if (dut.err_count != 0) begin
            $display("FAIL [Case0_legal]: unexpected err_count=%0d", dut.err_count);
            fail_cnt++;
        end else begin
            $display("PASS [Case0_legal]: 0 errors on legal multi-OT WRAP+INCR+EXOKAY");
        end

        // Case 1: Reserved AWBURST=2'b11
        do_reset(); c0 = dut.err_count;
        @(negedge clk); awburst = 2'b11; awvalid = 1'b1; awready = 1'b1;
        @(posedge clk); #1; expect_delta("Case1_AWBURST_resv", c0, 1);

        // Case 2: AWSIZE > 4B
        do_reset(); c0 = dut.err_count;
        @(negedge clk); awsize = 3'd3; awvalid = 1'b1; awready = 1'b1;
        @(posedge clk); #1; expect_delta("Case2_AWSIZE_oob", c0, 1);

        // Case 3: Illegal WRAP AWLEN=2
        do_reset(); c0 = dut.err_count;
        @(negedge clk); awburst = 2'b10; awlen = 8'd2; awvalid = 1'b1; awready = 1'b1;
        @(posedge clk); #1; expect_delta("Case3_WRAP_AWLEN", c0, 1);

        // Case 4: Unaligned WRAP AWADDR
        do_reset(); c0 = dut.err_count;
        @(negedge clk); awburst = 2'b10; awlen = 8'd3; awaddr = 32'h0000_0102; awsize = 3'd2; awvalid = 1'b1; awready = 1'b1;
        @(posedge clk); #1; expect_delta("Case4_WRAP_AWADDR_unaligned", c0, 1);

        // Case 5: AW INCR 4KB boundary crossing
        do_reset(); c0 = dut.err_count;
        @(negedge clk); awburst = 2'b01; awaddr = 32'h0000_0FFC; awlen = 8'd1; awsize = 3'd2; awvalid = 1'b1; awready = 1'b1;
        @(posedge clk); #1; expect_delta("Case5_AW_4KB_cross", c0, 1);

        // Case 6: Reserved ARBURST=2'b11
        do_reset(); c0 = dut.err_count;
        @(negedge clk); arburst = 2'b11; arvalid = 1'b1; arready = 1'b1;
        @(posedge clk); #1; expect_delta("Case6_ARBURST_resv", c0, 1);

        // Case 7: ARSIZE > 4B
        do_reset(); c0 = dut.err_count;
        @(negedge clk); arsize = 3'd3; arvalid = 1'b1; arready = 1'b1;
        @(posedge clk); #1; expect_delta("Case7_ARSIZE_oob", c0, 1);

        // Case 8: Illegal WRAP ARLEN & unaligned ARADDR
        do_reset(); c0 = dut.err_count;
        @(negedge clk); arburst = 2'b10; arlen = 8'd4; araddr = 32'h0000_0202; arsize = 3'd2; arvalid = 1'b1; arready = 1'b1;
        @(posedge clk); #1; expect_delta("Case8_WRAP_AR_illegal", c0, 2);

        // Case 9: AR INCR 4KB crossing
        do_reset(); c0 = dut.err_count;
        @(negedge clk); arburst = 2'b01; araddr = 32'h0000_1FFC; arlen = 8'd1; arsize = 3'd2; arvalid = 1'b1; arready = 1'b1;
        @(posedge clk); #1; expect_delta("Case9_AR_4KB_cross", c0, 1);

        // Case 10: EXOKAY on non-exclusive read AND write
        do_reset(); c0 = dut.err_count;
        @(negedge clk); arid = 4'h4; arlock = 2'b00; arvalid = 1'b1; arready = 1'b1;
        @(posedge clk); @(negedge clk); arvalid = 1'b0; arready = 1'b0;
        rid = 4'h4; rresp = 2'b01; rlast = 1'b1; rvalid = 1'b1; rready = 1'b1;
        @(posedge clk); #1; expect_delta("Case10a_non_excl_R_EXOKAY", c0, 1);
        @(negedge clk); rvalid = 1'b0; rready = 1'b0;
        c0 = dut.err_count;
        awid = 4'h5; awlock = 2'b00; awvalid = 1'b1; awready = 1'b1;
        @(posedge clk); @(negedge clk); awvalid = 1'b0; awready = 1'b0;
        wlast = 1'b1; wvalid = 1'b1; wready = 1'b1;
        @(posedge clk); @(negedge clk); wvalid = 1'b0; wready = 1'b0;
        bid = 4'h5; bresp = 2'b01; bvalid = 1'b1; bready = 1'b1;
        @(posedge clk); #1; expect_delta("Case10b_non_excl_B_EXOKAY", c0, 1);

        // Case 11: Multi-outstanding overflow (MAX_OUTSTANDING=2 -> 3rd AR triggers)
        do_reset(); c0 = dut.err_count;
        @(negedge clk); arid = 4'h1; arvalid = 1'b1; arready = 1'b1; @(posedge clk);
        @(negedge clk); arid = 4'h2; @(posedge clk);
        @(negedge clk); arid = 4'h3; @(posedge clk); #1;
        expect_delta("Case11_multi_OT_overflow", c0, 1);

        // Case 12: AR payload change under stall
        do_reset(); c0 = dut.err_count;
        @(negedge clk); araddr = 32'h0000_0400; arvalid = 1'b1; arready = 1'b0;
        @(posedge clk);
        @(negedge clk); araddr = 32'h0000_0404; // illegal change before ARREADY!
        @(posedge clk); #1; expect_delta("Case12_AR_payload_change", c0, 1);

        if (fail_cnt == 0) begin
            $display("REGRESSION_TEST_SUCCESS axi_protocol_checker_selftest (13/13 positive+negative cases passed)");
        end else begin
            $display("REGRESSION_TEST_FAIL axi_protocol_checker_selftest fail_cnt=%0d", fail_cnt);
            $fatal(1, "axi_protocol_checker_selftest failed");
        end
        $finish;
    end
endmodule
