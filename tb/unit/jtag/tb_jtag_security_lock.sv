`timescale 1ns/1ps

// Unit test for v3.0 JTAG Production Security Lock & 64-bit Auth Key Gate
module tb_jtag_security_lock;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg tck = 1'b0;
    always #17 tck = ~tck;

    reg rst_n = 1'b0, trst_n = 1'b0, tms = 1'b1, tdi = 1'b0;
    wire tdo;

    wire [3:0]  awid, awcache, wstrb, arid, arcache;
    wire [31:0] awaddr, wdata, araddr;
    wire [7:0]  awlen, arlen;
    wire [2:0]  awsize, awprot, arsize, arprot;
    wire [1:0]  awburst, awlock, arburst, arlock;
    wire        awvalid, wlast, wvalid, bready, arvalid, rready;
    reg         bvalid = 1'b0, rvalid = 1'b0;
    reg  [31:0] rdata = 32'hCAFE_BABE;

    localparam [63:0] KEY = 64'hA5C3_F00D_24C0_DE01;

    jtag_debug_top #(
        .DEBUG_LOCK_EN  (1'b1),
        .DEBUG_AUTH_KEY (KEY)
    ) dut (
        .clk(clk), .rst_n(rst_n), .efuse_jtag_lock(1'b0),
        .tck(tck), .trst_n(trst_n), .tms(tms), .tdi(tdi), .tdo(tdo),
        .m_awid(awid), .m_awaddr(awaddr), .m_awlen(awlen), .m_awsize(awsize),
        .m_awburst(awburst), .m_awlock(awlock), .m_awcache(awcache), .m_awprot(awprot),
        .m_awvalid(awvalid), .m_awready(1'b1),
        .m_wdata(wdata), .m_wstrb(wstrb), .m_wlast(wlast), .m_wvalid(wvalid), .m_wready(1'b1),
        .m_bid(4'd0), .m_bresp(2'b00), .m_bvalid(bvalid), .m_bready(bready),
        .m_arid(arid), .m_araddr(araddr), .m_arlen(arlen), .m_arsize(arsize),
        .m_arburst(arburst), .m_arlock(arlock), .m_arcache(arcache), .m_arprot(arprot),
        .m_arvalid(arvalid), .m_arready(1'b1),
        .m_rid(4'd0), .m_rdata(rdata), .m_rresp(2'b00), .m_rlast(1'b1),
        .m_rvalid(rvalid), .m_rready(rready)
    );

    integer axi_wr_cnt = 0, axi_rd_cnt = 0;
    reg [31:0] last_wr_addr = 0, last_wr_data = 0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bvalid <= 1'b0; rvalid <= 1'b0;
        end else begin
            if (awvalid) begin axi_wr_cnt <= axi_wr_cnt + 1; last_wr_addr <= awaddr; end
            if (wvalid)  begin last_wr_data <= wdata; bvalid <= 1'b1; end
            else if (bvalid && bready) bvalid <= 1'b0;
            if (arvalid) begin axi_rd_cnt <= axi_rd_cnt + 1; rvalid <= 1'b1; end
            else if (rvalid && rready) rvalid <= 1'b0;
        end
    end

    task automatic tck_step(input reg tms_v, input reg tdi_v);
        begin
            @(negedge tck); tms = tms_v; tdi = tdi_v;
            @(posedge tck);
        end
    endtask

    task automatic tap_reset();
        integer i;
        begin
            for (i = 0; i < 6; i = i + 1) tck_step(1'b1, 1'b0);
            tck_step(1'b0, 1'b0); // RUN_TEST_IDLE
        end
    endtask

    task automatic shift_ir(input [3:0] ir);
        integer i;
        begin
            tck_step(1, 0); // SELECT_DR
            tck_step(1, 0); // SELECT_IR
            tck_step(0, 0); // CAPTURE_IR
            tck_step(0, 0); // SHIFT_IR
            for (i = 0; i < 4; i = i + 1)
                tck_step(i == 3 ? 1'b1 : 1'b0, ir[i]); // EXIT1_IR on last bit
            tck_step(1, 0); // UPDATE_IR
            tck_step(0, 0); // RUN_TEST_IDLE
        end
    endtask

    task automatic shift_dr_n(input integer nbits, input [64:0] din, output [64:0] dout);
        integer i;
        begin
            dout = 65'd0;
            tck_step(1, 0); // SELECT_DR
            tck_step(0, 0); // CAPTURE_DR
            tck_step(0, 0); // SHIFT_DR
            for (i = 0; i < nbits; i = i + 1) begin
                @(negedge tck); tms = (i == nbits - 1) ? 1'b1 : 1'b0; tdi = din[i];
                #1; dout[i] = tdo;
                @(posedge tck);
            end
            tck_step(1, 0); // UPDATE_DR
            tck_step(0, 0); // RUN_TEST_IDLE
        end
    endtask

    reg [64:0] cap;
    integer errors = 0;

    initial begin
        repeat(4) @(posedge clk);
        rst_n = 1'b1; trst_n = 1'b1;
        tap_reset();

        // T1: IDCODE readable even while locked
        shift_ir(4'h1);
        shift_dr_n(32, 65'd0, cap);
        if (cap[31:0] !== 32'h1000_A001) begin
            $display("[FAIL] T1 IDCODE got=0x%08x", cap[31:0]); errors = errors + 1;
        end else $display("[PASS] T1: IDCODE readable while locked (0x%08x)", cap[31:0]);

        // T2: Unauthorized AXI write blocked while locked
        shift_ir(4'h8);
        shift_dr_n(65, {1'b1, 32'h0000_1000, 32'hDEAD_BEEF}, cap);
        repeat(20) @(posedge clk);
        if (axi_wr_cnt !== 0) begin
            $display("[FAIL] T2 Unauthorized AXI write was NOT blocked (cnt=%0d)", axi_wr_cnt); errors = errors + 1;
        end else $display("[PASS] T2: Unauthorized AXI write strictly blocked while locked");

        // T3: Wrong 64-bit key via IR_AUTH keeps locked
        shift_ir(4'hA);
        shift_dr_n(64, {1'b0, 64'h1111_2222_3333_4444}, cap);
        shift_ir(4'h8);
        shift_dr_n(65, {1'b1, 32'h0000_1004, 32'hBAD0_0000}, cap);
        repeat(20) @(posedge clk);
        if (axi_wr_cnt !== 0) begin
            $display("[FAIL] T3 Wrong auth key unlocked JTAG!"); errors = errors + 1;
        end else $display("[PASS] T3: Wrong 64-bit auth key rejected (0 AXI ops)");

        // T4: Correct 64-bit key via IR_AUTH unlocks JTAG -> AXI write succeeds
        shift_ir(4'hA);
        shift_dr_n(64, {1'b0, KEY}, cap);
        shift_ir(4'hA);
        shift_dr_n(64, 65'd0, cap);
        if (cap[0] !== 1'b1) begin
            $display("[FAIL] T4 Auth status bit did not read 1 after unlock"); errors = errors + 1;
        end
        shift_ir(4'h8);
        shift_dr_n(65, {1'b1, 32'h0000_2000, 32'h1234_5678}, cap);
        repeat(30) @(posedge clk);
        if (axi_wr_cnt !== 1 || last_wr_addr !== 32'h0000_2000 || last_wr_data !== 32'h1234_5678) begin
            $display("[FAIL] T4 Authorized AXI write failed (cnt=%0d addr=0x%08x data=0x%08x)", axi_wr_cnt, last_wr_addr, last_wr_data);
            errors = errors + 1;
        end else $display("[PASS] T4: Valid 64-bit key unlocked JTAG & authorized AXI write succeeded");

        // T5: TEST_LOGIC_RESET automatically re-locks JTAG
        tap_reset();
        shift_ir(4'h8);
        shift_dr_n(65, {1'b1, 32'h0000_3000, 32'h9999_9999}, cap);
        repeat(20) @(posedge clk);
        if (axi_wr_cnt !== 1) begin
            $display("[FAIL] T5 TEST_LOGIC_RESET did not re-lock JTAG (cnt=%0d)", axi_wr_cnt); errors = errors + 1;
        end else $display("[PASS] T5: TEST_LOGIC_RESET automatically re-locked JTAG (0 new AXI ops)");

        if (errors == 0) $display("REGRESSION_TEST_SUCCESS jtag_security_lock");
        else $fatal(1, "jtag_security_lock failed errors=%0d", errors);
        $finish;
    end
endmodule
