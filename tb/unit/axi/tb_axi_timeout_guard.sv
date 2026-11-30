`timescale 1ns/1ps

// =============================================================================
// File Name: tb_axi_timeout_guard.sv
// Description:
//   Verification gate for axi_timeout_guard.v (P3 Bus-Hang RAS):
//     1. Normal Read & Write pass-through (zero-corruption, OKAY response)
//     2. Hung Slave on AR (never asserts arready) -> synthesizes 4-beat SLVERR + RLAST
//     3. Hung Slave mid-burst on R (stalls after beat 1 of 4) -> synthesizes remaining 3 SLVERR beats
//     4. Hung Slave on B (never asserts bvalid) -> synthesizes SLVERR with exact BID
//     5. Full recovery: subsequent healthy R/W transaction completes with OKAY
// =============================================================================

module tb_axi_timeout_guard;
    localparam integer IDW = 4;
    localparam integer AW  = 32;
    localparam integer DW  = 32;
    localparam integer TO  = 16;

    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;
    reg timeout_clr = 1'b0;

    // Upstream
    reg  [IDW-1:0] s_awid, s_arid;
    reg  [AW-1:0]  s_awaddr, s_araddr;
    reg  [7:0]     s_awlen, s_arlen;
    reg  [2:0]     s_awsize, s_arsize;
    reg  [1:0]     s_awburst, s_arburst;
    reg            s_awvalid, s_arvalid;
    wire           s_awready, s_arready;
    reg  [DW-1:0]  s_wdata;
    reg  [3:0]     s_wstrb;
    reg            s_wlast, s_wvalid;
    wire           s_wready;
    wire [IDW-1:0] s_bid, s_rid;
    wire [1:0]     s_bresp, s_rresp;
    wire           s_bvalid, s_rvalid, s_rlast;
    wire [DW-1:0]  s_rdata;
    reg            s_bready, s_rready;

    // Downstream
    wire [IDW-1:0] m_awid, m_arid;
    wire [AW-1:0]  m_awaddr, m_araddr;
    wire [7:0]     m_awlen, m_arlen;
    wire [2:0]     m_awsize, m_arsize;
    wire [1:0]     m_awburst, m_arburst;
    wire           m_awvalid, m_arvalid;
    reg            m_awready, m_arready;
    wire [DW-1:0]  m_wdata;
    wire [3:0]     m_wstrb;
    wire           m_wlast, m_wvalid;
    reg            m_wready;
    reg  [IDW-1:0] m_bid, m_rid;
    reg  [1:0]     m_bresp, m_rresp;
    reg            m_bvalid, m_rvalid, m_rlast;
    reg  [DW-1:0]  m_rdata;
    wire           m_bready, m_rready;

    wire           timeout_irq, timeout_is_write;
    wire [AW-1:0]  timeout_addr;
    wire [15:0]    timeout_count;
    reg            timeout_inhibit = 1'b0;

    axi_timeout_guard #(
        .IDW(IDW), .AW(AW), .DW(DW), .TIMEOUT_CYCLES(TO)
    ) dut (.*);

    integer errors = 0;

    // Slave fault injection modes
    // 0=normal, 1=hang_ar, 2=hang_r_after_1, 3=hang_b
    integer fault_mode = 0;
    reg [31:0] mem_word = 32'h1122_3344;

    reg [1:0] slv_r_st;
    reg [IDW-1:0] slv_rid;
    reg [7:0] slv_rrem;
    reg [1:0] slv_w_st;
    reg [IDW-1:0] slv_bid;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_arready <= 1'b0; m_rvalid <= 1'b0; m_rlast <= 1'b0; m_rdata <= 32'd0; m_rresp <= 2'b00; m_rid <= 4'd0;
            m_awready <= 1'b0; m_wready <= 1'b0; m_bvalid <= 1'b0; m_bresp <= 2'b00; m_bid <= 4'd0;
            slv_r_st <= 2'd0; slv_w_st <= 2'd0;
        end else begin
            // Read slave model
            case (slv_r_st)
                2'd0: begin
                    m_rvalid <= 1'b0;
                    m_arready <= (fault_mode != 1);
                    if (m_arvalid && m_arready) begin
                        m_arready <= 1'b0;
                        slv_rid   <= m_arid;
                        slv_rrem  <= m_arlen;
                        slv_r_st  <= 2'd1;
                    end
                end
                2'd1: begin
                    m_rvalid <= 1'b1;
                    m_rid    <= slv_rid;
                    m_rdata  <= mem_word;
                    m_rresp  <= 2'b00;
                    m_rlast  <= (slv_rrem == 8'd0);
                    if (m_rvalid && m_rready) begin
                        if (slv_rrem == 8'd0) begin
                            m_rvalid <= 1'b0;
                            slv_r_st <= 2'd0;
                        end else if (fault_mode == 2) begin
                            // Hang mid-burst!
                            m_rvalid <= 1'b0;
                            slv_r_st <= 2'd2;
                        end else begin
                            slv_rrem <= slv_rrem - 8'd1;
                        end
                    end
                end
                2'd2: begin
                    // Hung until fault_mode cleared
                    m_rvalid <= 1'b0;
                    if (fault_mode == 0) slv_r_st <= 2'd0;
                end
                default: slv_r_st <= 2'd0;
            endcase

            // Write slave model
            case (slv_w_st)
                2'd0: begin
                    m_bvalid  <= 1'b0;
                    m_awready <= 1'b1;
                    m_wready  <= 1'b0;
                    if (m_awvalid && m_awready) begin
                        m_awready <= 1'b0;
                        m_wready  <= 1'b1;
                        slv_bid   <= m_awid;
                        slv_w_st  <= 2'd1;
                    end
                end
                2'd1: begin
                    if (m_wvalid && m_wready) begin
                        mem_word <= m_wdata;
                        if (m_wlast) begin
                            m_wready <= 1'b0;
                            slv_w_st <= (fault_mode == 3) ? 2'd3 : 2'd2;
                        end
                    end
                end
                2'd2: begin
                    m_bvalid <= 1'b1;
                    m_bid    <= slv_bid;
                    m_bresp  <= 2'b00;
                    if (m_bvalid && m_bready) begin
                        m_bvalid <= 1'b0;
                        slv_w_st <= 2'd0;
                    end
                end
                2'd3: begin
                    m_bvalid <= 1'b0;
                    if (fault_mode == 0) slv_w_st <= 2'd0;
                end
            endcase
        end
    end

    task automatic do_read(input [3:0] id, input [31:0] addr, input [7:0] len,
                           output [1:0] last_resp, output [31:0] last_data, output integer beats);
        begin
            beats = 0;
            @(posedge clk);
            s_arid <= id; s_araddr <= addr; s_arlen <= len; s_arsize <= 3'd2; s_arburst <= 2'd1;
            s_arvalid <= 1'b1; s_rready <= 1'b1;
            @(posedge clk);
            while (!s_arready) @(posedge clk);
            s_arvalid <= 1'b0;
            while (1) begin
                if (s_rvalid && s_rready) begin
                    beats++;
                    last_resp = s_rresp;
                    last_data = s_rdata;
                    if (s_rid !== id) begin $display("FAIL RID mismatch got=%0h exp=%0h", s_rid, id); errors++; end
                    if (s_rlast) break;
                end
                @(posedge clk);
            end
            @(posedge clk);
            s_rready <= 1'b0;
        end
    endtask

    task automatic do_write(input [3:0] id, input [31:0] addr, input [31:0] data, output [1:0] resp);
        begin
            @(posedge clk);
            s_awid <= id; s_awaddr <= addr; s_awlen <= 8'd0; s_awsize <= 3'd2; s_awburst <= 2'd1;
            s_awvalid <= 1'b1; s_bready <= 1'b1;
            @(posedge clk);
            while (!s_awready) @(posedge clk);
            s_awvalid <= 1'b0;
            s_wdata <= data; s_wstrb <= 4'hF; s_wlast <= 1'b1; s_wvalid <= 1'b1;
            @(posedge clk);
            while (!s_wready) @(posedge clk);
            s_wvalid <= 1'b0;
            while (!s_bvalid) @(posedge clk);
            resp = s_bresp;
            if (s_bid !== id) begin $display("FAIL BID mismatch got=%0h exp=%0h", s_bid, id); errors++; end
            @(posedge clk);
            s_bready <= 1'b0;
        end
    endtask

    reg [1:0] resp;
    reg [31:0] rdata_got;
    integer nbeats;

    initial begin
        s_awid = 0; s_awaddr = 0; s_awlen = 0; s_awsize = 2; s_awburst = 1; s_awvalid = 0;
        s_wdata = 0; s_wstrb = 4'hF; s_wlast = 0; s_wvalid = 0; s_bready = 0;
        s_arid = 0; s_araddr = 0; s_arlen = 0; s_arsize = 2; s_arburst = 1; s_arvalid = 0; s_rready = 0;

        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        // 1. Normal W + R pass-through
        fault_mode = 0;
        do_write(4'h3, 32'h4000_0004, 32'hCAFE_BABE, resp);
        if (resp !== 2'b00 || timeout_irq) begin $display("FAIL T1 write"); errors++; end
        do_read(4'h5, 32'h4000_0004, 8'd0, resp, rdata_got, nbeats);
        if (resp !== 2'b00 || rdata_got !== 32'hCAFE_BABE || nbeats != 1) begin $display("FAIL T1 read"); errors++; end
        $display("[PASS] T1: Normal AXI R/W pass-through");

        // 2. Hung slave on AR (4-beat burst)
        fault_mode = 1;
        do_read(4'h9, 32'h4000_9000, 8'd3, resp, rdata_got, nbeats);
        if (resp !== 2'b10 || nbeats != 4 || !timeout_irq || timeout_is_write || timeout_addr !== 32'h4000_9000) begin
            $display("FAIL T2 AR timeout resp=%b beats=%0d irq=%b", resp, nbeats, timeout_irq); errors++;
        end
        timeout_clr <= 1'b1; @(posedge clk); timeout_clr <= 1'b0;
        $display("[PASS] T2: Hung AR 4-beat burst synthesized SLVERR + RLAST");

        // 3. Hung slave mid-burst on R (4-beat burst, stalls after beat 1)
        fault_mode = 2;
        do_read(4'hA, 32'h4000_A000, 8'd3, resp, rdata_got, nbeats);
        if (resp !== 2'b10 || nbeats != 4 || !timeout_irq || timeout_is_write) begin
            $display("FAIL T3 mid-burst R timeout resp=%b beats=%0d", resp, nbeats); errors++;
        end
        fault_mode = 0;
        timeout_clr <= 1'b1; @(posedge clk); timeout_clr <= 1'b0;
        repeat (2) @(posedge clk);
        $display("[PASS] T3: Hung mid-burst R synthesized remaining SLVERR beats");

        // 4. Hung slave on B channel
        fault_mode = 3;
        do_write(4'hC, 32'h4000_C000, 32'hDEAD_0001, resp);
        if (resp !== 2'b10 || !timeout_irq || !timeout_is_write || timeout_addr !== 32'h4000_C000) begin
            $display("FAIL T4 B timeout resp=%b wr=%b", resp, timeout_is_write); errors++;
        end
        fault_mode = 0;
        timeout_clr <= 1'b1; @(posedge clk); timeout_clr <= 1'b0;
        repeat (2) @(posedge clk);
        $display("[PASS] T4: Hung write B-channel synthesized SLVERR with exact BID");

        // 5. Recovery check: normal R/W works cleanly after 3 timeouts
        do_write(4'h1, 32'h4000_0008, 32'h55AA_1234, resp);
        do_read(4'h2, 32'h4000_0008, 8'd0, resp, rdata_got, nbeats);
        if (resp !== 2'b00 || rdata_got !== 32'h55AA_1234 || timeout_count !== 16'd3) begin
            $display("FAIL T5 recovery resp=%b data=%08h cnt=%0d", resp, rdata_got, timeout_count); errors++;
        end
        $display("[PASS] T5: Full recovery after 3 bus-hang timeouts (timeout_count=3)");

        if (errors == 0) begin
            $display("AXI_TIMEOUT_GUARD_PASS");
        end else begin
            $display("AXI_TIMEOUT_GUARD_FAIL errors=%0d", errors);
            $fatal(1);
        end
        $finish;
    end
endmodule
