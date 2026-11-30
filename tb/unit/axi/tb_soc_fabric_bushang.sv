`timescale 1ns/1ps

// =============================================================================
// File Name: tb_soc_fabric_bushang.sv
// Description:
//   SoC-level bus-hang injection test on real soc_fabric (axi_crossbar +
//   u_s1_apb_guard + u_s2_flash_guard + u_s3_ddr_guard):
//     1. Inject APB slave read hang (s1_arready=0) -> verify m1 receives SLVERR
//        and u_s1_apb_guard.timeout_irq asserts.
//     2. Inject DDR4 slave write B-channel hang (s3_bvalid=0) -> verify m1
//        receives BRESP=SLVERR and u_s3_ddr_guard.timeout_irq asserts.
//     3. Verify normal SRAM (s0) transaction immediately after recovers with OKAY.
// =============================================================================

module tb_soc_fabric_bushang;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    // Master 1 (Core 0 D-side) signals
    reg  [3:0]  m1_awid = 0, m1_arid = 0;
    reg  [31:0] m1_awaddr = 0, m1_araddr = 0, m1_wdata = 0;
    reg  [7:0]  m1_awlen = 0, m1_arlen = 0;
    reg  [2:0]  m1_awsize = 3'd2, m1_arsize = 3'd2;
    reg  [1:0]  m1_awburst = 2'b01, m1_arburst = 2'b01;
    reg         m1_awvalid = 0, m1_wvalid = 0, m1_wlast = 0, m1_bready = 1;
    reg         m1_arvalid = 0, m1_rready = 1;
    reg  [3:0]  m1_wstrb = 4'hF;
    wire        m1_awready, m1_wready, m1_bvalid, m1_arready, m1_rvalid, m1_rlast;
    wire [3:0]  m1_bid, m1_rid;
    wire [1:0]  m1_bresp, m1_rresp;
    wire [31:0] m1_rdata;

    // Slave 0 (SRAM) normal responder
    wire        s0_arvalid, s0_rready;
    wire [3:0]  s0_arid;
    reg         s0_rvalid = 0;
    reg  [3:0]  s0_rid = 0;
    reg  [31:0] s0_rdata = 32'hCAFE_BABE;

    // Slave 1 (APB) hung responder (arready=0)
    // Slave 3 (DDR4) hung write B-channel responder (awready=1, wready=1, bvalid=0)
    wire s3_awvalid, s3_wvalid;

    soc_fabric #(
        .ENABLE_EXT_AXI_MASTER   (1'b0),
        .ENABLE_CORE1_AXI_MASTER (1'b0),
        .ENABLE_SOC_W_SERIALIZE  (1'b1)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        // m0 (I-cache idle)
        .m0_arid(4'd0), .m0_araddr(32'd0), .m0_arlen(8'd0), .m0_arsize(3'd2),
        .m0_arburst(2'b01), .m0_arlock(2'd0), .m0_arcache(4'd0), .m0_arprot(3'd0),
        .m0_arvalid(1'b0), .m0_rready(1'b1),
        .m0_arready(), .m0_rid(), .m0_rdata(), .m0_rresp(), .m0_rlast(), .m0_rvalid(),
        // m1 (Core 0 D-side active)
        .m1_awid(m1_awid), .m1_awaddr(m1_awaddr), .m1_awlen(m1_awlen), .m1_awsize(m1_awsize),
        .m1_awburst(m1_awburst), .m1_awlock(2'd0), .m1_awcache(4'd0), .m1_awprot(3'd0),
        .m1_awvalid(m1_awvalid), .m1_awready(m1_awready),
        .m1_wdata(m1_wdata), .m1_wstrb(m1_wstrb), .m1_wlast(m1_wlast),
        .m1_wvalid(m1_wvalid), .m1_wready(m1_wready),
        .m1_bid(m1_bid), .m1_bresp(m1_bresp), .m1_bvalid(m1_bvalid), .m1_bready(m1_bready),
        .m1_arid(m1_arid), .m1_araddr(m1_araddr), .m1_arlen(m1_arlen), .m1_arsize(m1_arsize),
        .m1_arburst(m1_arburst), .m1_arlock(2'd0), .m1_arcache(4'd0), .m1_arprot(3'd0),
        .m1_arvalid(m1_arvalid), .m1_arready(m1_arready),
        .m1_rid(m1_rid), .m1_rdata(m1_rdata), .m1_rresp(m1_rresp), .m1_rlast(m1_rlast),
        .m1_rvalid(m1_rvalid), .m1_rready(m1_rready),
        // m2 (DMA idle)
        .m2_awid(4'd0), .m2_awaddr(32'd0), .m2_awlen(8'd0), .m2_awsize(3'd2),
        .m2_awburst(2'b01), .m2_awlock(2'd0), .m2_awcache(4'd0), .m2_awprot(3'd0),
        .m2_awvalid(1'b0), .m2_wdata(32'd0), .m2_wstrb(4'd0), .m2_wlast(1'b0),
        .m2_wvalid(1'b0), .m2_bready(1'b1),
        .m2_arid(4'd0), .m2_araddr(32'd0), .m2_arlen(8'd0), .m2_arsize(3'd2),
        .m2_arburst(2'b01), .m2_arlock(2'd0), .m2_arcache(4'd0), .m2_arprot(3'd0),
        .m2_arvalid(1'b0), .m2_rready(1'b1),
        .m2_awready(), .m2_wready(), .m2_bid(), .m2_bresp(), .m2_bvalid(),
        .m2_arready(), .m2_rid(), .m2_rdata(), .m2_rresp(), .m2_rlast(), .m2_rvalid(),
        // jtag idle
        .jtag_awid(4'd0), .jtag_awaddr(32'd0), .jtag_awlen(8'd0), .jtag_awsize(3'd2),
        .jtag_awburst(2'b01), .jtag_awlock(2'd0), .jtag_awcache(4'd0), .jtag_awprot(3'd0),
        .jtag_awvalid(1'b0), .jtag_wdata(32'd0), .jtag_wstrb(4'd0), .jtag_wlast(1'b0),
        .jtag_wvalid(1'b0), .jtag_bready(1'b1),
        .jtag_arid(4'd0), .jtag_araddr(32'd0), .jtag_arlen(8'd0), .jtag_arsize(3'd2),
        .jtag_arburst(2'b01), .jtag_arlock(2'd0), .jtag_arcache(4'd0), .jtag_arprot(3'd0),
        .jtag_arvalid(1'b0), .jtag_rready(1'b1),
        .jtag_awready(), .jtag_wready(), .jtag_bid(), .jtag_bresp(), .jtag_bvalid(),
        .jtag_arready(), .jtag_rid(), .jtag_rdata(), .jtag_rresp(), .jtag_rlast(), .jtag_rvalid(),
        // ext idle
        .ext_awid(4'd0), .ext_awaddr(32'd0), .ext_awlen(8'd0), .ext_awsize(3'd2),
        .ext_awburst(2'b01), .ext_awlock(2'd0), .ext_awcache(4'd0), .ext_awprot(3'd0),
        .ext_awvalid(1'b0), .ext_wdata(32'd0), .ext_wstrb(4'd0), .ext_wlast(1'b0),
        .ext_wvalid(1'b0), .ext_bready(1'b1),
        .ext_arid(4'd0), .ext_araddr(32'd0), .ext_arlen(8'd0), .ext_arsize(3'd2),
        .ext_arburst(2'b01), .ext_arlock(2'd0), .ext_arcache(4'd0), .ext_arprot(3'd0),
        .ext_arvalid(1'b0), .ext_rready(1'b1),
        .ext_awready(), .ext_wready(), .ext_bid(), .ext_bresp(), .ext_bvalid(),
        .ext_arready(), .ext_rid(), .ext_rdata(), .ext_rresp(), .ext_rlast(), .ext_rvalid(),
        // m5 idle
        .m5_awid(4'd0), .m5_awaddr(32'd0), .m5_awlen(8'd0), .m5_awsize(3'd2),
        .m5_awburst(2'b01), .m5_awlock(2'd0), .m5_awcache(4'd0), .m5_awprot(3'd0),
        .m5_awvalid(1'b0), .m5_wdata(32'd0), .m5_wstrb(4'd0), .m5_wlast(1'b0),
        .m5_wvalid(1'b0), .m5_bready(1'b1),
        .m5_arid(4'd0), .m5_araddr(32'd0), .m5_arlen(8'd0), .m5_arsize(3'd2),
        .m5_arburst(2'b01), .m5_arlock(2'd0), .m5_arcache(4'd0), .m5_arprot(3'd0),
        .m5_arvalid(1'b0), .m5_rready(1'b1),
        .m5_awready(), .m5_wready(), .m5_bid(), .m5_bresp(), .m5_bvalid(),
        .m5_arready(), .m5_rid(), .m5_rdata(), .m5_rresp(), .m5_rlast(), .m5_rvalid(),

        // Slave 0: SRAM (healthy)
        .s0_awid(), .s0_awaddr(), .s0_awlen(), .s0_awsize(), .s0_awburst(), .s0_awlock(), .s0_awcache(), .s0_awprot(),
        .s0_awvalid(), .s0_awready(1'b1), .s0_wdata(), .s0_wstrb(), .s0_wlast(), .s0_wvalid(), .s0_wready(1'b1),
        .s0_bid(4'd0), .s0_bresp(2'b00), .s0_bvalid(1'b0), .s0_bready(),
        .s0_arid(s0_arid), .s0_araddr(), .s0_arlen(), .s0_arsize(), .s0_arburst(), .s0_arlock(), .s0_arcache(), .s0_arprot(),
        .s0_arvalid(s0_arvalid), .s0_arready(1'b1),
        .s0_rid(s0_rid), .s0_rdata(s0_rdata), .s0_rresp(2'b00), .s0_rlast(1'b1), .s0_rvalid(s0_rvalid), .s0_rready(s0_rready),

        // Slave 1: APB (HUNG! arready=0, awready=0)
        .s1_awid(), .s1_awaddr(), .s1_awlen(), .s1_awsize(), .s1_awburst(), .s1_awlock(), .s1_awcache(), .s1_awprot(),
        .s1_awvalid(), .s1_awready(1'b0), .s1_wdata(), .s1_wstrb(), .s1_wlast(), .s1_wvalid(), .s1_wready(1'b0),
        .s1_bid(4'd0), .s1_bresp(2'b00), .s1_bvalid(1'b0), .s1_bready(),
        .s1_arid(), .s1_araddr(), .s1_arlen(), .s1_arsize(), .s1_arburst(), .s1_arlock(), .s1_arcache(), .s1_arprot(),
        .s1_arvalid(), .s1_arready(1'b0),
        .s1_rid(4'd0), .s1_rdata(32'd0), .s1_rresp(2'b00), .s1_rlast(1'b0), .s1_rvalid(1'b0), .s1_rready(),

        // Slave 2: Flash (idle)
        .s2_awid(), .s2_awaddr(), .s2_awlen(), .s2_awsize(), .s2_awburst(), .s2_awlock(), .s2_awcache(), .s2_awprot(),
        .s2_awvalid(), .s2_awready(1'b0), .s2_wdata(), .s2_wstrb(), .s2_wlast(), .s2_wvalid(), .s2_wready(1'b0),
        .s2_bid(4'd0), .s2_bresp(2'b00), .s2_bvalid(1'b0), .s2_bready(),
        .s2_arid(), .s2_araddr(), .s2_arlen(), .s2_arsize(), .s2_arburst(), .s2_arlock(), .s2_arcache(), .s2_arprot(),
        .s2_arvalid(), .s2_arready(1'b0),
        .s2_rid(4'd0), .s2_rdata(32'd0), .s2_rresp(2'b00), .s2_rlast(1'b0), .s2_rvalid(1'b0), .s2_rready(),

        // Slave 3: DDR4 (HUNG B-channel! awready=1, wready=1, bvalid=0 forever)
        .s3_awid(), .s3_awaddr(), .s3_awlen(), .s3_awsize(), .s3_awburst(), .s3_awlock(), .s3_awcache(), .s3_awprot(),
        .s3_awvalid(s3_awvalid), .s3_awready(1'b1), .s3_wdata(), .s3_wstrb(), .s3_wlast(), .s3_wvalid(s3_wvalid), .s3_wready(1'b1),
        .s3_bid(4'd0), .s3_bresp(2'b00), .s3_bvalid(1'b0), .s3_bready(),
        .s3_arid(), .s3_araddr(), .s3_arlen(), .s3_arsize(), .s3_arburst(), .s3_arlock(), .s3_arcache(), .s3_arprot(),
        .s3_arvalid(), .s3_arready(1'b0),
        .s3_rid(4'd0), .s3_rdata(32'd0), .s3_rresp(2'b00), .s3_rlast(1'b0), .s3_rvalid(1'b0), .s3_rready(),

        // Slave 4: Boot ROM (idle)
        .s4_awid(), .s4_awaddr(), .s4_awlen(), .s4_awsize(), .s4_awburst(), .s4_awlock(), .s4_awcache(), .s4_awprot(),
        .s4_awvalid(), .s4_awready(1'b0), .s4_wdata(), .s4_wstrb(), .s4_wlast(), .s4_wvalid(), .s4_wready(1'b0),
        .s4_bid(4'd0), .s4_bresp(2'b00), .s4_bvalid(1'b0), .s4_bready(),
        .s4_arid(), .s4_araddr(), .s4_arlen(), .s4_arsize(), .s4_arburst(), .s4_arlock(), .s4_arcache(), .s4_arprot(),
        .s4_arvalid(), .s4_arready(1'b0),
        .s4_rid(4'd0), .s4_rdata(32'd0), .s4_rresp(2'b00), .s4_rlast(1'b0), .s4_rvalid(1'b0), .s4_rready(),
        .s3_timeout_inhibit(1'b0),
        .fabric_timeout_irq()
    );

    // Simple 1-cycle SRAM read responder
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s0_rvalid <= 1'b0;
            s0_rid    <= 4'd0;
        end else begin
            if (s0_rvalid && s0_rready) s0_rvalid <= 1'b0;
            if (s0_arvalid) begin
                s0_rvalid <= 1'b1;
                s0_rid    <= s0_arid;
            end
        end
    end

    integer errs = 0;

    initial begin
        #5000000;
        $fatal(1, "tb_soc_fabric_bushang watchdog timeout");
    end

    initial begin
        rst_n = 1'b0;
        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        // 1. APB slave read hang (0x4000_0000) -> must return RRESP=SLVERR (2'b10)
        @(negedge clk);
        m1_arid = 4'h3; m1_araddr = 32'h4000_0000; m1_arlen = 8'd0; m1_arvalid = 1'b1;
        @(posedge clk); while (!m1_arready) @(posedge clk);
        @(negedge clk); m1_arvalid = 1'b0;
        @(posedge clk); while (!m1_rvalid) @(posedge clk);
        if (m1_rresp !== 2'b10 || m1_rid !== 4'h3 || !dut.u_s1_apb_guard.timeout_irq) begin
            $display("FAIL T1 APB hang rresp=%b rid=%h irq=%b", m1_rresp, m1_rid, dut.u_s1_apb_guard.timeout_irq);
            errs++;
        end else begin
            $display("[PASS] T1: soc_fabric APB slave hang -> SLVERR + timeout_irq");
        end

        // 2. DDR4 slave write B-channel hang (SOC_DDR_BASE = 0x0800_0000) -> must return BRESP=SLVERR (2'b10)
        @(negedge clk);
        m1_awid = 4'h5; m1_awaddr = 32'h0800_0000; m1_awlen = 8'd0; m1_awvalid = 1'b1;
        @(posedge clk); while (!m1_awready) @(posedge clk);
        @(negedge clk); m1_awvalid = 1'b0;
        m1_wdata = 32'h1234_5678; m1_wlast = 1'b1; m1_wvalid = 1'b1;
        @(posedge clk); while (!m1_wready) @(posedge clk);
        @(negedge clk); m1_wvalid = 1'b0; m1_wlast = 1'b0;
        @(posedge clk); while (!m1_bvalid) @(posedge clk);
        if (m1_bresp !== 2'b10 || m1_bid !== 4'h5 || !dut.u_s3_ddr_guard.timeout_irq) begin
            $display("FAIL T2 DDR4 hang bresp=%b bid=%h irq=%b", m1_bresp, m1_bid, dut.u_s3_ddr_guard.timeout_irq);
            errs++;
        end else begin
            $display("[PASS] T2: soc_fabric DDR4 slave hang -> SLVERR + timeout_irq");
        end

        // 3. Recovery: normal SRAM read (0x0000_1000) must return OKAY + 0xCAFE_BABE
        @(negedge clk);
        m1_arid = 4'h7; m1_araddr = 32'h0000_1000; m1_arlen = 8'd0; m1_arvalid = 1'b1;
        @(posedge clk); while (!m1_arready) @(posedge clk);
        @(negedge clk); m1_arvalid = 1'b0;
        @(posedge clk); while (!m1_rvalid) @(posedge clk);
        if (m1_rresp !== 2'b00 || m1_rdata !== 32'hCAFE_BABE) begin
            $display("FAIL T3 SRAM recovery rresp=%b rdata=%h", m1_rresp, m1_rdata);
            errs++;
        end else begin
            $display("[PASS] T3: soc_fabric post-hang SRAM recovery OKAY");
        end

        if (errs == 0) $display("SOC_FABRIC_BUSHANG_PASS");
        else $fatal(1, "SOC_FABRIC_BUSHANG_FAIL errs=%0d", errs);
        $finish;
    end
endmodule
