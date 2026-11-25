`timescale 1ns/1ps

module tb_axi_ddr4_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    // ------------------------------------------------------------------
    // Shared AXI request signals driven sequentially to each active DUT
    // ------------------------------------------------------------------
    // Modes: 0=u_norm (ECC=1, REFRESH_INTERVAL=16), 1=u_init_fail, 2=u_fatal,
    //        3=u_ecc_corr, 4=u_ecc_uncorr
    integer active_dut = 0;

    reg  [3:0]  awid = 0, arid = 0, wstrb = 4'hF;
    reg  [31:0] awaddr = 0, araddr = 0, wdata = 0;
    reg  [7:0]  awlen = 0, arlen = 0;
    reg  [2:0]  awsize = 3'b010, arsize = 3'b010;
    reg  [1:0]  awburst = 2'b01, arburst = 2'b01;
    reg         awvalid = 0, wlast = 1, wvalid = 0, bready = 1;
    reg         arvalid = 0, rready = 1, refresh_req = 0;

    wire        awready[0:5], wready[0:5], bvalid[0:5], arready[0:5], rvalid[0:5], rlast[0:5];
    wire [3:0]  bid[0:5], rid[0:5];
    wire [1:0]  bresp[0:5], rresp[0:5];
    wire [31:0] rdata[0:5];
    wire        pres[0:5], init_d[0:5], trn_d[0:5], ref_b[0:5], fatal_e[0:5], ecc_c[0:5], ecc_u[0:5];
    wire [15:0] err_code[0:5];
    wire        phy_v[0:5], row_hit[0:5], row_miss[0:5];
    wire [3:0]  phy_c[0:5], phy_ws[0:5];
    wire [31:0] phy_a[0:5], phy_wd[0:5];

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(2048), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(16),
        .REFRESH_CYCLES(2), .COMMAND_LATENCY(1), .FAST_MODE(0),
        .INJECT_INIT_FAIL(0), .INJECT_FATAL(0), .ENABLE_ECC(1),
        .INJECT_ECC_CORRECTABLE(0), .INJECT_ECC_UNCORRECTABLE(0)
    ) u_norm (
        .clk(clk), .rst_n(rst_n),
        .s_awid(awid), .s_awaddr(awaddr), .s_awlen(awlen), .s_awsize(awsize), .s_awburst(awburst),
        .s_awvalid(awvalid && active_dut==0), .s_awready(awready[0]),
        .s_wdata(wdata), .s_wstrb(wstrb), .s_wlast(wlast), .s_wvalid(wvalid && active_dut==0), .s_wready(wready[0]),
        .s_bid(bid[0]), .s_bresp(bresp[0]), .s_bvalid(bvalid[0]), .s_bready(bready),
        .s_arid(arid), .s_araddr(araddr), .s_arlen(arlen), .s_arsize(arsize), .s_arburst(arburst),
        .s_arvalid(arvalid && active_dut==0), .s_arready(arready[0]),
        .s_rid(rid[0]), .s_rdata(rdata[0]), .s_rresp(rresp[0]), .s_rlast(rlast[0]),
        .s_rvalid(rvalid[0]), .s_rready(rready),
        .refresh_req(refresh_req && active_dut==0),
        .controller_present(pres[0]), .init_done(init_d[0]), .training_done(trn_d[0]),
        .refresh_busy(ref_b[0]), .fatal_error(fatal_e[0]),
        .ecc_correctable_error(ecc_c[0]), .ecc_uncorrectable_error(ecc_u[0]), .error_code(err_code[0]),
        .phy_cmd_valid(phy_v[0]), .phy_cmd(phy_c[0]), .phy_addr(phy_a[0]),
        .phy_wdata(phy_wd[0]), .phy_wstrb(phy_ws[0]), .last_row_hit(row_hit[0]), .last_row_miss(row_miss[0])
    );

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(64), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(0),
        .INJECT_INIT_FAIL(1), .INJECT_FATAL(0), .ENABLE_ECC(0)
    ) u_init_fail (
        .clk(clk), .rst_n(rst_n),
        .s_awid(awid), .s_awaddr(awaddr), .s_awlen(awlen), .s_awsize(awsize), .s_awburst(awburst),
        .s_awvalid(awvalid && active_dut==1), .s_awready(awready[1]),
        .s_wdata(wdata), .s_wstrb(wstrb), .s_wlast(wlast), .s_wvalid(wvalid && active_dut==1), .s_wready(wready[1]),
        .s_bid(bid[1]), .s_bresp(bresp[1]), .s_bvalid(bvalid[1]), .s_bready(bready),
        .s_arid(arid), .s_araddr(araddr), .s_arlen(arlen), .s_arsize(arsize), .s_arburst(arburst),
        .s_arvalid(arvalid && active_dut==1), .s_arready(arready[1]),
        .s_rid(rid[1]), .s_rdata(rdata[1]), .s_rresp(rresp[1]), .s_rlast(rlast[1]),
        .s_rvalid(rvalid[1]), .s_rready(rready),
        .refresh_req(1'b0),
        .controller_present(pres[1]), .init_done(init_d[1]), .training_done(trn_d[1]),
        .refresh_busy(ref_b[1]), .fatal_error(fatal_e[1]),
        .ecc_correctable_error(ecc_c[1]), .ecc_uncorrectable_error(ecc_u[1]), .error_code(err_code[1]),
        .phy_cmd_valid(phy_v[1]), .phy_cmd(phy_c[1]), .phy_addr(phy_a[1]),
        .phy_wdata(phy_wd[1]), .phy_wstrb(phy_ws[1]), .last_row_hit(row_hit[1]), .last_row_miss(row_miss[1])
    );

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(64), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(0),
        .INJECT_INIT_FAIL(0), .INJECT_FATAL(1), .ENABLE_ECC(1)
    ) u_fatal (
        .clk(clk), .rst_n(rst_n),
        .s_awid(awid), .s_awaddr(awaddr), .s_awlen(awlen), .s_awsize(awsize), .s_awburst(awburst),
        .s_awvalid(awvalid && active_dut==2), .s_awready(awready[2]),
        .s_wdata(wdata), .s_wstrb(wstrb), .s_wlast(wlast), .s_wvalid(wvalid && active_dut==2), .s_wready(wready[2]),
        .s_bid(bid[2]), .s_bresp(bresp[2]), .s_bvalid(bvalid[2]), .s_bready(bready),
        .s_arid(arid), .s_araddr(araddr), .s_arlen(arlen), .s_arsize(arsize), .s_arburst(arburst),
        .s_arvalid(arvalid && active_dut==2), .s_arready(arready[2]),
        .s_rid(rid[2]), .s_rdata(rdata[2]), .s_rresp(rresp[2]), .s_rlast(rlast[2]),
        .s_rvalid(rvalid[2]), .s_rready(rready),
        .refresh_req(1'b0),
        .controller_present(pres[2]), .init_done(init_d[2]), .training_done(trn_d[2]),
        .refresh_busy(ref_b[2]), .fatal_error(fatal_e[2]),
        .ecc_correctable_error(ecc_c[2]), .ecc_uncorrectable_error(ecc_u[2]), .error_code(err_code[2]),
        .phy_cmd_valid(phy_v[2]), .phy_cmd(phy_c[2]), .phy_addr(phy_a[2]),
        .phy_wdata(phy_wd[2]), .phy_wstrb(phy_ws[2]), .last_row_hit(row_hit[2]), .last_row_miss(row_miss[2])
    );

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(64), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(0),
        .INJECT_INIT_FAIL(0), .INJECT_FATAL(0), .ENABLE_ECC(1), .INJECT_ECC_CORRECTABLE(1)
    ) u_ecc_corr (
        .clk(clk), .rst_n(rst_n),
        .s_awid(awid), .s_awaddr(awaddr), .s_awlen(awlen), .s_awsize(awsize), .s_awburst(awburst),
        .s_awvalid(awvalid && active_dut==3), .s_awready(awready[3]),
        .s_wdata(wdata), .s_wstrb(wstrb), .s_wlast(wlast), .s_wvalid(wvalid && active_dut==3), .s_wready(wready[3]),
        .s_bid(bid[3]), .s_bresp(bresp[3]), .s_bvalid(bvalid[3]), .s_bready(bready),
        .s_arid(arid), .s_araddr(araddr), .s_arlen(arlen), .s_arsize(arsize), .s_arburst(arburst),
        .s_arvalid(arvalid && active_dut==3), .s_arready(arready[3]),
        .s_rid(rid[3]), .s_rdata(rdata[3]), .s_rresp(rresp[3]), .s_rlast(rlast[3]),
        .s_rvalid(rvalid[3]), .s_rready(rready),
        .refresh_req(1'b0),
        .controller_present(pres[3]), .init_done(init_d[3]), .training_done(trn_d[3]),
        .refresh_busy(ref_b[3]), .fatal_error(fatal_e[3]),
        .ecc_correctable_error(ecc_c[3]), .ecc_uncorrectable_error(ecc_u[3]), .error_code(err_code[3]),
        .phy_cmd_valid(phy_v[3]), .phy_cmd(phy_c[3]), .phy_addr(phy_a[3]),
        .phy_wdata(phy_wd[3]), .phy_wstrb(phy_ws[3]), .last_row_hit(row_hit[3]), .last_row_miss(row_miss[3])
    );

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(64), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(0),
        .INJECT_INIT_FAIL(0), .INJECT_FATAL(0), .ENABLE_ECC(1), .INJECT_ECC_UNCORRECTABLE(1)
    ) u_ecc_uncorr (
        .clk(clk), .rst_n(rst_n),
        .s_awid(awid), .s_awaddr(awaddr), .s_awlen(awlen), .s_awsize(awsize), .s_awburst(awburst),
        .s_awvalid(awvalid && active_dut==4), .s_awready(awready[4]),
        .s_wdata(wdata), .s_wstrb(wstrb), .s_wlast(wlast), .s_wvalid(wvalid && active_dut==4), .s_wready(wready[4]),
        .s_bid(bid[4]), .s_bresp(bresp[4]), .s_bvalid(bvalid[4]), .s_bready(bready),
        .s_arid(arid), .s_araddr(araddr), .s_arlen(arlen), .s_arsize(arsize), .s_arburst(arburst),
        .s_arvalid(arvalid && active_dut==4), .s_arready(arready[4]),
        .s_rid(rid[4]), .s_rdata(rdata[4]), .s_rresp(rresp[4]), .s_rlast(rlast[4]),
        .s_rvalid(rvalid[4]), .s_rready(rready),
        .refresh_req(1'b0),
        .controller_present(pres[4]), .init_done(init_d[4]), .training_done(trn_d[4]),
        .refresh_busy(ref_b[4]), .fatal_error(fatal_e[4]),
        .ecc_correctable_error(ecc_c[4]), .ecc_uncorrectable_error(ecc_u[4]), .error_code(err_code[4]),
        .phy_cmd_valid(phy_v[4]), .phy_cmd(phy_c[4]), .phy_addr(phy_a[4]),
        .phy_wdata(phy_wd[4]), .phy_wstrb(phy_ws[4]), .last_row_hit(row_hit[4]), .last_row_miss(row_miss[4])
    );

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(256), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(12),
        .REFRESH_CYCLES(3), .COMMAND_LATENCY(2), .FAST_MODE(0),
        .INJECT_INIT_FAIL(0), .INJECT_FATAL(0), .ENABLE_ECC(0)
    ) u_lat2 (
        .clk(clk), .rst_n(rst_n),
        .s_awid(awid), .s_awaddr(awaddr), .s_awlen(awlen), .s_awsize(awsize), .s_awburst(awburst),
        .s_awvalid(awvalid && active_dut==5), .s_awready(awready[5]),
        .s_wdata(wdata), .s_wstrb(wstrb), .s_wlast(wlast), .s_wvalid(wvalid && active_dut==5), .s_wready(wready[5]),
        .s_bid(bid[5]), .s_bresp(bresp[5]), .s_bvalid(bvalid[5]), .s_bready(bready),
        .s_arid(arid), .s_araddr(araddr), .s_arlen(arlen), .s_arsize(arsize), .s_arburst(arburst),
        .s_arvalid(arvalid && active_dut==5), .s_arready(arready[5]),
        .s_rid(rid[5]), .s_rdata(rdata[5]), .s_rresp(rresp[5]), .s_rlast(rlast[5]),
        .s_rvalid(rvalid[5]), .s_rready(rready),
        .refresh_req(refresh_req && active_dut==5),
        .controller_present(pres[5]), .init_done(init_d[5]), .training_done(trn_d[5]),
        .refresh_busy(ref_b[5]), .fatal_error(fatal_e[5]),
        .ecc_correctable_error(ecc_c[5]), .ecc_uncorrectable_error(ecc_u[5]), .error_code(err_code[5]),
        .phy_cmd_valid(phy_v[5]), .phy_cmd(phy_c[5]), .phy_addr(phy_a[5]),
        .phy_wdata(phy_wd[5]), .phy_wstrb(phy_ws[5]), .last_row_hit(row_hit[5]), .last_row_miss(row_miss[5])
    );

    task automatic axi_wr(input integer d, input [3:0] id, input [31:0] addr, input [7:0] len,
                          input [2:0] size, input [1:0] burst, input [3:0] strb, input [31:0] val, input integer bdelay);
        integer beat, g;
        begin
            active_dut = d;
            @(negedge clk);
            awid = id; awaddr = addr; awlen = len; awsize = size; awburst = burst;
            awvalid = 1'b1; bready = (bdelay == 0);
            g = 0; @(posedge clk);
            while (!awready[d] && g < 200) begin @(posedge clk); g = g + 1; end
            @(negedge clk); awvalid = 1'b0;
            for (beat = 0; beat <= len; beat = beat + 1) begin
                wdata = val ^ (beat * 32'h0101_0101);
                wstrb = strb; wlast = (beat == len); wvalid = 1'b1;
                g = 0; @(posedge clk);
                while (!wready[d] && g < 200) begin @(posedge clk); g = g + 1; end
                @(negedge clk); wvalid = 1'b0;
            end
            g = 0; while (!bvalid[d] && g < 200) begin @(posedge clk); g = g + 1; end
            if (bdelay > 0) begin
                repeat(bdelay) @(posedge clk);
                @(negedge clk); bready = 1'b1; @(posedge clk);
            end else @(posedge clk);
            @(negedge clk); bready = 1'b1;
        end
    endtask

    task automatic axi_rd(input integer d, input [3:0] id, input [31:0] addr, input [7:0] len,
                          input [2:0] size, input [1:0] burst, input integer rdelay);
        integer beat, g;
        begin
            active_dut = d;
            @(negedge clk);
            arid = id; araddr = addr; arlen = len; arsize = size; arburst = burst;
            arvalid = 1'b1; rready = (rdelay == 0);
            g = 0; @(posedge clk);
            while (!arready[d] && g < 200) begin @(posedge clk); g = g + 1; end
            @(negedge clk); arvalid = 1'b0;
            for (beat = 0; beat <= len; beat = beat + 1) begin
                g = 0; while (!rvalid[d] && g < 200) begin @(posedge clk); g = g + 1; end
                if (rdelay > 0) begin
                    repeat(rdelay) @(posedge clk);
                    @(negedge clk); rready = 1'b1; @(posedge clk);
                    @(negedge clk); if (beat < len) rready = 1'b0;
                end else @(posedge clk);
            end
            @(negedge clk); rready = 1'b1;
        end
    endtask

    integer k, errors = 0;

    initial begin
        repeat(4) @(posedge clk); rst_n = 1'b1;
        @(posedge clk); rst_n = 1'b0; @(posedge clk); rst_n = 1'b1; // ST_INIT -> ST_INIT reset
        repeat(8) @(posedge clk); // wait init + training done
        repeat(20) @(posedge clk); // trigger auto-refresh in ST_READY (refresh_timer >= REFRESH_INTERVAL_CYCLES-1)

        // 1. u_init_fail (1) & u_fatal (2)
        axi_wr(1, 4'h1, 32'h0, 8'd0, 3'b010, 2'b01, 4'hF, 32'hAAAA_5555, 0);
        axi_rd(1, 4'h1, 32'h0, 8'd0, 3'b010, 2'b01, 0);
        axi_wr(2, 4'h2, 32'h0, 8'd0, 3'b010, 2'b01, 4'hF, 32'h1234_5678, 0);
        axi_rd(2, 4'h2, 32'h0, 8'd0, 3'b010, 2'b01, 0);

        // 2. u_ecc_corr (3) & u_ecc_uncorr (4)
        axi_wr(3, 4'h3, 32'h0, 8'd0, 3'b010, 2'b01, 4'hF, 32'hAAAA_AAAA, 0);
        axi_rd(3, 4'h3, 32'h0, 8'd0, 3'b010, 2'b01, 0);
        axi_wr(4, 4'h4, 32'h0, 8'd0, 3'b010, 2'b01, 4'hF, 32'h5555_5555, 0);
        axi_rd(4, 4'h4, 32'h0, 8'd0, 3'b010, 2'b01, 0);

        // 3. u_norm (0): Row hit vs Row miss -> ST_PRE -> ST_ACT! Narrow wstrb, backpressure, external refresh_req, patterns
        axi_wr(0, 4'h5, 32'h0000_0000, 8'd3, 3'b010, 2'b01, 4'hF, 32'hFFFF_FFFF, 2); // INCR write row 0
        axi_wr(0, 4'hA, 32'h0000_0010, 8'd0, 3'b010, 2'b01, 4'b0101, 32'hAAAA_5555, 0); // partial wstrb -> ECC RMW path if enabled
        axi_wr(0, 4'hF, 32'h0000_1000, 8'd1, 3'b010, 2'b10, 4'b1010, 32'h5555_AAAA, 0); // different row -> ST_PRE! WRAP burst!
        axi_rd(0, 4'h5, 32'h0000_0000, 8'd3, 3'b010, 2'b01, 1); // row miss back to row 0 + rready stall
        axi_rd(0, 4'hA, 32'h0000_0008, 8'd1, 3'b010, 2'b00, 0); // row hit + FIXED burst

        // External refresh_req
        active_dut = 0;
        @(negedge clk); refresh_req = 1'b1; @(posedge clk); @(negedge clk); refresh_req = 1'b0;
        repeat(6) @(posedge clk);

        // Protocol error / invalid inputs: unaligned, bad size, OOB, unsupported burst=3
        axi_wr(0, 4'h1, 32'h0000_0002, 8'd0, 3'b010, 2'b01, 4'hF, 32'h0, 0); // unaligned AW
        axi_wr(0, 4'h2, 32'h0000_0000, 8'd0, 3'b011, 2'b01, 4'hF, 32'h0, 0); // bad size
        axi_wr(0, 4'h3, 32'h0000_0000, 8'd0, 3'b010, 2'b11, 4'hF, 32'h0, 0); // bad burst=2'b11
        axi_wr(0, 4'h4, 32'h0010_0000, 8'd0, 3'b010, 2'b01, 4'hF, 32'h0, 0); // OOB AW
        axi_rd(0, 4'h1, 32'h0000_0002, 8'd0, 3'b010, 2'b01, 0); // unaligned AR
        axi_rd(0, 4'h2, 32'h0000_0000, 8'd0, 3'b011, 2'b01, 0); // bad size AR
        axi_rd(0, 4'h3, 32'h0000_0000, 8'd0, 3'b010, 2'b11, 0); // bad burst AR
        axi_rd(0, 4'h4, 32'h0010_0000, 8'd0, 3'b010, 2'b01, 0); // OOB AR
        axi_wr(0, 4'h7, 32'h0000_0000, 8'd0, 3'b000, 2'b01, 4'h1, 32'h1122_3344, 0); // bad size=0
        axi_wr(0, 4'h8, 32'h0000_0000, 8'd16, 3'b010, 2'b01, 4'hF, 32'h0, 0); // len > 15 invalid
        axi_wr(0, 4'h9, 32'h0000_0FF0, 8'd7, 3'b010, 2'b01, 4'hF, 32'h0, 0); // 4KB boundary crossing

        // s_wlast mismatch #1 (early wlast on len=2) and #2 (missing wlast on last beat: s_wlast=0 && write_left=0) -> ERR_WLAST
        active_dut = 0;
        @(negedge clk);
        awid = 4'hC; awaddr = 32'h0000_0040; awlen = 8'd2; awsize = 3'b010; awburst = 2'b01;
        awvalid = 1'b1; bready = 1'b1;
        @(posedge clk); while (!awready[0]) @(posedge clk);
        @(negedge clk); awvalid = 1'b0;
        wdata = 32'hDEAD_BEEF; wstrb = 4'hF; wlast = 1'b1; wvalid = 1'b1; // early wlast on len=2
        @(posedge clk); while (!wready[0]) @(posedge clk);
        @(negedge clk); wvalid = 1'b0;
        while (!bvalid[0]) @(posedge clk);
        @(posedge clk);

        @(negedge clk);
        awid = 4'hD; awaddr = 32'h0000_0044; awlen = 8'd0; awsize = 3'b010; awburst = 2'b01;
        awvalid = 1'b1; bready = 1'b1;
        @(posedge clk); while (!awready[0]) @(posedge clk);
        @(negedge clk); awvalid = 1'b0;
        wdata = 32'hCAFE_1234; wstrb = 4'hF; wlast = 1'b0; wvalid = 1'b1; // missing wlast when write_left==0
        @(posedge clk); while (!wready[0]) @(posedge clk);
        @(negedge clk); wvalid = 1'b0;
        while (!bvalid[0]) @(posedge clk);
        @(posedge clk);

        // 3b. u_lat2 (5): COMMAND_LATENCY=2 exercises timer > 1 branches across ACT/READ_CMD/WRITE_CMD/PRE/REFRESH
        axi_wr(5, 4'h1, 32'h0000_0000, 8'd1, 3'b010, 2'b01, 4'hF, 32'h1122_3344, 0);
        axi_rd(5, 4'h1, 32'h0000_0000, 8'd1, 3'b010, 2'b01, 0);
        axi_wr(5, 4'h2, 32'h0000_1000, 8'd0, 3'b010, 2'b01, 4'hF, 32'h5566_7788, 0);
        axi_rd(5, 4'h2, 32'h0000_0000, 8'd0, 3'b010, 2'b01, 0);
        active_dut = 5;
        @(negedge clk); refresh_req = 1'b1; @(posedge clk); @(negedge clk); refresh_req = 1'b0;
        repeat(10) @(posedge clk);

        // Explicit ST_PRE -> ST_INIT reset: open bank on row 0 first, then miss to row 1 (enters ST_PRE)
        axi_wr(0, 4'h1, 32'h0000_0000, 8'd0, 3'b010, 2'b01, 4'hF, 32'hCAFE_BABE, 0);
        active_dut = 0;
        @(negedge clk);
        awid = 4'h2; awaddr = 32'h0000_1000; awlen = 8'd0; awsize = 3'b010; awburst = 2'b01;
        awvalid = 1'b1;
        @(posedge clk); // accepted in ST_READY -> enters ST_PRE on next edge
        @(negedge clk); awvalid = 1'b0;
        @(posedge clk); // now in ST_PRE
        rst_n = 1'b0; @(posedge clk); rst_n = 1'b1;
        repeat(8) @(posedge clk);

        // Explicit ST_REFRESH -> ST_INIT reset
        active_dut = 0;
        @(negedge clk); refresh_req = 1'b1; @(posedge clk);
        @(negedge clk); refresh_req = 1'b0;
        @(posedge clk); // in ST_REFRESH
        rst_n = 1'b0; @(posedge clk); rst_n = 1'b1;
        repeat(8) @(posedge clk);

        // State-polled resets for ST_FATAL(9) on u_fatal & ST_READY(1)..ST_REFRESH(8) on u_norm
        while (u_fatal.state !== 4'd9) @(negedge clk);
        rst_n = 1'b0; @(posedge clk); @(negedge clk); rst_n = 1'b1;
        repeat(8) @(posedge clk);
        while (u_norm.state !== 4'd1) @(negedge clk);
        rst_n = 1'b0; @(posedge clk); @(negedge clk); rst_n = 1'b1;
        repeat(8) @(posedge clk);

        // 4. Mid-state synchronous resets across ACT, WR_CMD, WR_DATA, RD_CMD, RD_DATA, PRE, REF
        for (k = 1; k <= 10; k = k + 1) begin
            active_dut = 0;
            @(negedge clk);
            awid = 4'h1; awaddr = k[0] ? 32'h0000_0800 : 32'h0000_1800; awlen = 8'd3; awsize = 3'b010; awburst = 2'b01;
            awvalid = 1'b1; wvalid = 1'b1; wdata = 32'hAAAA_5555; wstrb = 4'hF; wlast = 1'b0;
            repeat(k) @(posedge clk);
            rst_n = 1'b0; @(posedge clk); rst_n = 1'b1; awvalid = 0; wvalid = 0; wlast = 1;
            repeat(8) @(posedge clk);
        end
        for (k = 1; k <= 6; k = k + 1) begin
            active_dut = 0;
            @(negedge clk); araddr = 32'h0000_0400; arlen = 8'd3; arvalid = 1'b1;
            repeat(k) @(posedge clk);
            rst_n = 1'b0; @(posedge clk); rst_n = 1'b1; arvalid = 0;
            repeat(8) @(posedge clk);
        end

        // 5. Extra AXI handshake backpressure: awvalid/arvalid while busy, wvalid=0 pause mid-write, wvalid=1 in idle, bready=0
        active_dut = 0;
        @(negedge clk); wvalid = 1'b1; wdata = 32'h1234_5678; @(posedge clk); // wvalid=1 while !wready (not in ST_WRITE_DATA)
        @(negedge clk); wvalid = 1'b0;
        // Read row miss via different row on same bank (s_araddr bank=0 row=2 after row=0)
        axi_rd(0, 4'h1, 32'h0000_0000, 8'd0, 3'b010, 2'b01, 0);
        // Backpressure AW+W+B+AR
        @(negedge clk); awid = 4'h2; awaddr = 32'h0000_2000; awlen = 8'd1; awsize = 3'b010; awburst = 2'b01; awvalid = 1'b1; bready = 1'b0;
        @(posedge clk); @(posedge clk); // awvalid=1 while !awready
        @(negedge clk); awvalid = 1'b0; wvalid = 1'b0;
        while (u_norm.state !== 4'd6) @(posedge clk); // wait ST_WRITE_DATA (6)
        repeat(2) @(posedge clk); // wready=1 while !wvalid (385: 0 1)
        @(negedge clk); wvalid = 1'b1; wlast = 1'b0; wdata = 32'hAAAA_1111; @(posedge clk);
        @(negedge clk); wvalid = 1'b1; wlast = 1'b1; wdata = 32'h5555_2222; @(posedge clk);
        @(negedge clk); wvalid = 1'b0;
        while (!bvalid[0]) @(posedge clk);
        repeat(2) @(posedge clk); // hold bvalid with bready=0
        @(negedge clk); bready = 1'b1; @(posedge clk);
        // Backpressure AR: keep arvalid=1 while state != ST_READY
        @(negedge clk); arid = 4'h3; araddr = 32'h0000_3000; arlen = 8'd0; arsize = 3'b010; arburst = 2'b01; arvalid = 1'b1;
        @(posedge clk); @(posedge clk); // arvalid=1 while !arready
        @(negedge clk); arvalid = 1'b0;
        while (!rvalid[0]) @(posedge clk); @(posedge clk);
        // Same-bank different-row read hit/miss & different-bank read miss
        axi_rd(0, 4'h4, 32'h0000_3100, 8'd0, 3'b010, 2'b01, 0); // different bank, same row

        // 6. Valid SOC_DDR_BASE (0x0800_0000) closure: write_bad=0, read_bad=0, partial wstrb, multi-beat read,
        //    single-clause valid_burst (L177) failures, simultaneous awvalid+arvalid, refresh_due while busy
        axi_wr(0, 4'h1, 32'h0800_0000, 8'd3, 3'b010, 2'b01, 4'hF,    32'hFFFF_FFFF, 2); // valid 4-beat INCR write
        axi_wr(0, 4'h2, 32'h0800_0010, 8'd0, 3'b010, 2'b01, 4'b0101, 32'hAAAA_5555, 0); // !wstrb[1], !wstrb[3]
        axi_wr(0, 4'h3, 32'h0800_0014, 8'd0, 3'b010, 2'b01, 4'b1010, 32'h5555_AAAA, 0); // !wstrb[0], !wstrb[2]
        axi_wr(0, 4'h4, 32'h0800_0018, 8'd0, 3'b010, 2'b01, 4'b0000, 32'h1234_5678, 0); // all wstrb=0
        axi_rd(0, 4'h1, 32'h0800_0000, 8'd3, 3'b010, 2'b01, 1); // valid 4-beat read (hits read_bad=0 on L271/374)
        axi_wr(0, 4'h5, 32'h0800_1000, 8'd0, 3'b010, 2'b01, 4'hF,    32'hCAFE_BABE, 0); // row miss valid write
        axi_rd(0, 4'h5, 32'h0800_0000, 8'd0, 3'b010, 2'b01, 0); // row miss valid read
        axi_rd(0, 4'h6, 32'h0800_0004, 8'd0, 3'b010, 2'b01, 0); // row hit valid read
        // Single-clause valid_burst (L177) failures within >= 0x0800_0000 & same 4KB
        axi_wr(0, 4'h7, 32'h0800_0002, 8'd0,  3'b010, 2'b01, 4'hF, 32'h0, 0); // addr[1:0] != 0
        axi_wr(0, 4'h8, 32'h0800_0000, 8'd0,  3'b001, 2'b01, 4'hF, 32'h0, 0); // size != 2
        axi_wr(0, 4'h9, 32'h0800_0000, 8'd0,  3'b010, 2'b10, 4'hF, 32'h0, 0); // burst != 1
        axi_wr(0, 4'hA, 32'h0800_0000, 8'd16, 3'b010, 2'b01, 4'hF, 32'h0, 0); // len > 15
        // u_lat2 (5) valid 0x0800_xxxx
        axi_wr(5, 4'h1, 32'h0800_0000, 8'd1, 3'b010, 2'b01, 4'hF, 32'h1122_3344, 0);
        axi_rd(5, 4'h1, 32'h0800_0000, 8'd1, 3'b010, 2'b01, 0);
        // Simultaneous awvalid + arvalid in ST_READY -> hits s_arvalid && !s_arready (C326) & let refresh_timer expire during active write
        active_dut = 0;
        @(negedge clk);
        awid = 4'hB; awaddr = 32'h0800_2000; awlen = 8'd1; awsize = 3'b010; awburst = 2'b01;
        arid = 4'hB; araddr = 32'h0800_2000; arlen = 8'd0; arsize = 3'b010; arburst = 2'b01;
        awvalid = 1'b1; arvalid = 1'b1; wvalid = 1'b0; bready = 1'b1;
        @(posedge clk);
        @(negedge clk); awvalid = 1'b0; arvalid = 1'b0;
        // Wait long enough in ST_WRITE_DATA so refresh_timer >= REFRESH_INTERVAL_CYCLES-1 while !controller_ready (C296)
        repeat(20) @(posedge clk);
        @(negedge clk); wvalid = 1'b1; wdata = 32'h1234_5678; wstrb = 4'hF; wlast = 1'b0; @(posedge clk);
        @(negedge clk); wdata = 32'h9ABC_DEF0; wlast = 1'b1; @(posedge clk);
        @(negedge clk); wvalid = 1'b0;
        while (!bvalid[0]) @(posedge clk); @(posedge clk);

        if (errors == 0) $display("REGRESSION_TEST_SUCCESS axi_ddr4_cov");
        else $display("REGRESSION_TEST_FAILED axi_ddr4_cov errors=%0d", errors);
        $finish;
    end
endmodule
