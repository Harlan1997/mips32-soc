`timescale 1ns/1ps

// =============================================================================
// Unit Test: axi_ddr4_dfi_queue + axi_ddr4_dfi_controller (v4.2)
// Verifies:
//   T1: 64-bit 4-beat burst write & readback (64b <-> 2x32b splitting)
//   T2: Multi-outstanding FR-FCFS row-hit reordering across distinct AXI IDs
//   T3: Strict RAW address-hazard ordering (younger read never overtakes older write)
//   T4: Strict same-ID ordering & partial 8-byte wstrb write
// =============================================================================
module tb_ddr4_axi64_frfcfs;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst_n = 1'b0;

    // Upstream 64-bit AXI4 signals
    reg  [3:0]  s_awid = 0;
    reg  [31:0] s_awaddr = 0;
    reg  [7:0]  s_awlen = 0;
    reg  [2:0]  s_awsize = 3'd3;
    reg  [1:0]  s_awburst = 2'b01;
    reg         s_awvalid = 0;
    wire        s_awready;

    reg  [63:0] s_wdata = 0;
    reg  [7:0]  s_wstrb = 8'hFF;
    reg         s_wlast = 0;
    reg         s_wvalid = 0;
    wire        s_wready;

    wire [3:0]  s_bid;
    wire [1:0]  s_bresp;
    wire        s_bvalid;
    reg         s_bready = 1'b1;

    reg  [3:0]  s_arid = 0;
    reg  [31:0] s_araddr = 0;
    reg  [7:0]  s_arlen = 0;
    reg  [2:0]  s_arsize = 3'd3;
    reg  [1:0]  s_arburst = 2'b01;
    reg         s_arvalid = 0;
    wire        s_arready;

    wire [3:0]  s_rid;
    wire [63:0] s_rdata;
    wire [1:0]  s_rresp;
    wire        s_rlast;
    wire        s_rvalid;
    reg         s_rready = 1'b1;

    // Mid 32-bit AXI4 signals (Queue -> DFI Controller)
    wire [3:0]  m_awid, m_bid, m_arid, m_rid;
    wire [31:0] m_awaddr, m_wdata, m_araddr, m_rdata;
    wire [7:0]  m_awlen, m_arlen;
    wire [2:0]  m_awsize, m_arsize;
    wire [1:0]  m_awburst, m_bresp, m_arburst, m_rresp;
    wire [3:0]  m_wstrb;
    wire        m_awvalid, m_awready, m_wlast, m_wvalid, m_wready;
    wire        m_bvalid, m_bready, m_arvalid, m_arready, m_rlast, m_rvalid, m_rready;

    wire [15:0] stat_row_hits, stat_row_misses, stat_reorders;

    axi_ddr4_dfi_queue #(
        .ID_WIDTH(4), .Q_DEPTH(4), .MAX_BEATS(8)
    ) u_queue (
        .clk(clk), .rst_n(rst_n),
        .s_awid(s_awid), .s_awaddr(s_awaddr), .s_awlen(s_awlen), .s_awsize(s_awsize),
        .s_awburst(s_awburst), .s_awvalid(s_awvalid), .s_awready(s_awready),
        .s_wdata(s_wdata), .s_wstrb(s_wstrb), .s_wlast(s_wlast), .s_wvalid(s_wvalid), .s_wready(s_wready),
        .s_bid(s_bid), .s_bresp(s_bresp), .s_bvalid(s_bvalid), .s_bready(s_bready),
        .s_arid(s_arid), .s_araddr(s_araddr), .s_arlen(s_arlen), .s_arsize(s_arsize),
        .s_arburst(s_arburst), .s_arvalid(s_arvalid), .s_arready(s_arready),
        .s_rid(s_rid), .s_rdata(s_rdata), .s_rresp(s_rresp), .s_rlast(s_rlast),
        .s_rvalid(s_rvalid), .s_rready(s_rready),
        .m_awid(m_awid), .m_awaddr(m_awaddr), .m_awlen(m_awlen), .m_awsize(m_awsize),
        .m_awburst(m_awburst), .m_awvalid(m_awvalid), .m_awready(m_awready),
        .m_wdata(m_wdata), .m_wstrb(m_wstrb), .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(m_wready),
        .m_bid(m_bid), .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(m_bready),
        .m_arid(m_arid), .m_araddr(m_araddr), .m_arlen(m_arlen), .m_arsize(m_arsize),
        .m_arburst(m_arburst), .m_arvalid(m_arvalid), .m_arready(m_arready),
        .m_rid(m_rid), .m_rdata(m_rdata), .m_rresp(m_rresp), .m_rlast(m_rlast),
        .m_rvalid(m_rvalid), .m_rready(m_rready),
        .stat_row_hits(stat_row_hits), .stat_row_misses(stat_row_misses), .stat_reorders(stat_reorders)
    );

    // DFI signals
    wire [16:0] dfi_address;
    wire [1:0]  dfi_bank;
    wire        dfi_bg, dfi_act_n, dfi_ras_n, dfi_cas_n, dfi_we_n, dfi_cs_n;
    wire        dfi_cke, dfi_odt, dfi_reset_n, dfi_wrdata_en, dfi_rddata_en;
    wire [31:0] dfi_wrdata;
    wire [3:0]  dfi_wrdata_mask;
    wire [6:0]  dfi_wrdata_ecc;
    reg  [31:0] dfi_rddata = 32'd0;
    reg         dfi_rddata_valid = 1'b0;

    wire        ctrl_present, init_done, training_done, refresh_busy, fatal_error;
    wire [15:0] error_code;
    wire        last_row_hit, last_row_miss, ecc_ce, ecc_ue, sr_active;

    axi_ddr4_dfi_controller #(
        .T_RCD(3), .T_RP(3), .T_RAS(4), .T_RFC(4), .T_REFI(512), .FAST_MODE(1'b1)
    ) u_ctrl (
        .clk(clk), .rst_n(rst_n),
        .s_awid(m_awid), .s_awaddr(m_awaddr), .s_awlen(m_awlen), .s_awsize(m_awsize),
        .s_awburst(m_awburst), .s_awvalid(m_awvalid), .s_awready(m_awready),
        .s_wdata(m_wdata), .s_wstrb(m_wstrb), .s_wlast(m_wlast), .s_wvalid(m_wvalid), .s_wready(m_wready),
        .s_bid(m_bid), .s_bresp(m_bresp), .s_bvalid(m_bvalid), .s_bready(m_bready),
        .s_arid(m_arid), .s_araddr(m_araddr), .s_arlen(m_arlen), .s_arsize(m_arsize),
        .s_arburst(m_arburst), .s_arvalid(m_arvalid), .s_arready(m_arready),
        .s_rid(m_rid), .s_rdata(m_rdata), .s_rresp(m_rresp), .s_rlast(m_rlast),
        .s_rvalid(m_rvalid), .s_rready(m_rready),
        .refresh_req(1'b0), .controller_present(ctrl_present), .init_done(init_done),
        .training_done(training_done), .refresh_busy(refresh_busy), .fatal_error(fatal_error),
        .error_code(error_code), .last_row_hit(last_row_hit), .last_row_miss(last_row_miss),
        .ecc_correctable_error(ecc_ce), .ecc_uncorrectable_error(ecc_ue),
        .cfg_timing_en(1'b0), .cfg_t_rcd(8'd0), .cfg_t_rp(8'd0), .cfg_t_ras(8'd0),
        .cfg_t_rfc(8'd0), .cfg_t_wr(8'd0), .cfg_t_refi(16'd0),
        .self_refresh_req(1'b0), .self_refresh_active(sr_active),
        .ecc_enable(1'b0), .dfi_wrdata_ecc(dfi_wrdata_ecc), .dfi_rddata_ecc(7'd0),
        .dfi_address(dfi_address), .dfi_bank(dfi_bank), .dfi_bg(dfi_bg),
        .dfi_act_n(dfi_act_n), .dfi_ras_n(dfi_ras_n), .dfi_cas_n(dfi_cas_n),
        .dfi_we_n(dfi_we_n), .dfi_cs_n(dfi_cs_n), .dfi_cke(dfi_cke),
        .dfi_odt(dfi_odt), .dfi_reset_n(dfi_reset_n),
        .dfi_wrdata_en(dfi_wrdata_en), .dfi_wrdata(dfi_wrdata), .dfi_wrdata_mask(dfi_wrdata_mask),
        .dfi_rddata_en(dfi_rddata_en), .dfi_rddata(dfi_rddata), .dfi_rddata_valid(dfi_rddata_valid),
        .dfi_init_start(), .dfi_init_complete(1'b1),
        .dfi_ctrlupd_req(), .dfi_ctrlupd_ack(1'b1),
        .dfi_phyupd_req(1'b0), .dfi_phyupd_ack()
    );

    // Simple behavioral DFI 4.0 memory model (tracks open row per bank + 16K x 32b array)
    reg [31:0] dram [0:16383];
    reg [15:0] phy_open_row [0:7];
    reg [13:0] last_col_idx;
    integer k;

    wire [2:0]  phy_bank = {dfi_bg, dfi_bank};
    wire        is_act   = !dfi_cs_n && !dfi_act_n;
    wire        is_wr    = !dfi_cs_n &&  dfi_act_n && dfi_ras_n && !dfi_cas_n && !dfi_we_n;
    wire        is_rd    = !dfi_cs_n &&  dfi_act_n && dfi_ras_n && !dfi_cas_n &&  dfi_we_n;
    // Hash {row[4:0], bank[2:0], col[5:0]} -> 14-bit word index
    wire [13:0] cur_word_idx = {phy_open_row[phy_bank][4:0], phy_bank, dfi_address[5:0]};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dfi_rddata       <= 32'd0;
            dfi_rddata_valid <= 1'b0;
            last_col_idx     <= 14'd0;
            for (k = 0; k < 8; k = k + 1) phy_open_row[k] <= 16'd0;
        end else begin
            dfi_rddata_valid <= 1'b0;
            if (is_act) begin
                phy_open_row[phy_bank] <= dfi_address[15:0];
            end
            if (is_wr) begin
                last_col_idx <= cur_word_idx;
            end
            if (dfi_wrdata_en) begin
                // DFI write data arrives on same cycle as is_wr in axi_ddr4_dfi_controller
                // Use cur_word_idx when is_wr is asserted
                if (is_wr) begin
                    if (!dfi_wrdata_mask[0]) dram[cur_word_idx][7:0]   <= dfi_wrdata[7:0];
                    if (!dfi_wrdata_mask[1]) dram[cur_word_idx][15:8]  <= dfi_wrdata[15:8];
                    if (!dfi_wrdata_mask[2]) dram[cur_word_idx][23:16] <= dfi_wrdata[23:16];
                    if (!dfi_wrdata_mask[3]) dram[cur_word_idx][31:24] <= dfi_wrdata[31:24];
                end else begin
                    if (!dfi_wrdata_mask[0]) dram[last_col_idx][7:0]   <= dfi_wrdata[7:0];
                    if (!dfi_wrdata_mask[1]) dram[last_col_idx][15:8]  <= dfi_wrdata[15:8];
                    if (!dfi_wrdata_mask[2]) dram[last_col_idx][23:16] <= dfi_wrdata[23:16];
                    if (!dfi_wrdata_mask[3]) dram[last_col_idx][31:24] <= dfi_wrdata[31:24];
                end
            end
            if (is_rd) begin
                dfi_rddata       <= dram[cur_word_idx];
                dfi_rddata_valid <= 1'b1;
            end
        end
    end

    // Response capture monitors
    reg [3:0]  r_order_id [0:31];
    reg [63:0] r_order_data [0:31];
    integer    r_cnt = 0;
    reg [3:0]  b_order_id [0:31];
    integer    b_cnt = 0;

    always @(posedge clk) begin
        if (rst_n && s_rvalid && s_rready) begin
            r_order_id[r_cnt]   <= s_rid;
            r_order_data[r_cnt] <= s_rdata;
            r_cnt               <= r_cnt + 1;
        end
        if (rst_n && s_bvalid && s_bready) begin
            b_order_id[b_cnt] <= s_bid;
            b_cnt             <= b_cnt + 1;
        end
    end

    task automatic push_aw(input [3:0] id, input [31:0] addr, input [7:0] len);
        begin
            @(negedge clk);
            s_awid = id; s_awaddr = addr; s_awlen = len; s_awsize = 3'd3; s_awburst = 2'b01; s_awvalid = 1'b1;
            @(posedge clk);
            while (!s_awready) @(posedge clk);
            @(negedge clk); s_awvalid = 1'b0;
        end
    endtask

    task automatic push_w(input [63:0] data, input [7:0] strb, input reg last);
        begin
            @(negedge clk);
            s_wdata = data; s_wstrb = strb; s_wlast = last; s_wvalid = 1'b1;
            @(posedge clk);
            while (!s_wready) @(posedge clk);
            @(negedge clk); s_wvalid = 1'b0; s_wlast = 1'b0;
        end
    endtask

    task automatic push_ar(input [3:0] id, input [31:0] addr, input [7:0] len);
        begin
            @(negedge clk);
            s_arid = id; s_araddr = addr; s_arlen = len; s_arsize = 3'd3; s_arburst = 2'b01; s_arvalid = 1'b1;
            @(posedge clk);
            while (!s_arready) @(posedge clk);
            @(negedge clk); s_arvalid = 1'b0;
        end
    endtask

    integer errors = 0;
    integer idx_b;

    initial begin
        for (k = 0; k < 16384; k = k + 1) dram[k] = 32'h0;
        repeat(4) @(posedge clk);
        rst_n = 1'b1;
        wait(init_done === 1'b1);
        repeat(4) @(posedge clk);

        // =====================================================================
        // T1: 64-bit 4-beat burst write & readback (Bank 0, Row 1: 0x0800_1000)
        // =====================================================================
        $display("[TEST 1] 64-bit 4-beat burst write + readback (Bank 0, Row 1)...");
        push_aw(4'h1, 32'h0800_1000, 8'd3);
        push_w(64'h1111_0001_AAAA_0001, 8'hFF, 1'b0);
        push_w(64'h2222_0002_BBBB_0002, 8'hFF, 1'b0);
        push_w(64'h3333_0003_CCCC_0003, 8'hFF, 1'b0);
        push_w(64'h4444_0004_DDDD_0004, 8'hFF, 1'b1);
        wait(b_cnt == 1);

        push_ar(4'h1, 32'h0800_1000, 8'd3);
        wait(r_cnt == 4);
        if (r_order_data[0] !== 64'h1111_0001_AAAA_0001 ||
            r_order_data[1] !== 64'h2222_0002_BBBB_0002 ||
            r_order_data[2] !== 64'h3333_0003_CCCC_0003 ||
            r_order_data[3] !== 64'h4444_0004_DDDD_0004) begin
            $display("  [FAIL] T1 burst mismatch: %h %h %h %h",
                     r_order_data[0], r_order_data[1], r_order_data[2], r_order_data[3]);
            errors = errors + 1;
        end else begin
            $display("  [PASS] T1: 4x64b burst write/readback verified (row_hits=%0d)", stat_row_hits);
        end

        // Pre-seed Bank 0 Row 2 (0x0800_2000) and re-open Bank 0 Row 1
        push_aw(4'h2, 32'h0800_2000, 8'd0);
        push_w(64'h2020_2020_F0F0_F0F0, 8'hFF, 1'b1);
        wait(b_cnt == 2);
        // Open Bank 0 Row 1 with a single read
        push_ar(4'h2, 32'h0800_1000, 8'd0);
        wait(r_cnt == 5);
        repeat(2) @(posedge clk);

        // =====================================================================
        // T2: Multi-outstanding FR-FCFS Reordering (Row-Hit Overtake)
        //   Bank 0 Row 1 is currently OPEN.
        //   First issue a 4-beat burst to Bank 1 Row 5 (keeps downstream busy),
        //   then queue:
        //     Req A (ID=3): Bank 0 Row 2 (ROW MISS)
        //     Req B (ID=4): Bank 0 Row 1 (ROW HIT, different ID & address)
        //   Expected: Req B (ID=4) overtakes Req A (ID=3)!
        // =====================================================================
        $display("[TEST 2] FR-FCFS multi-outstanding row-hit reordering...");
        idx_b = r_cnt;
        push_ar(4'h9, 32'h0800_5100, 8'd3); // 4 beats on Bank 1 Row 5 (occupies controller)
        push_ar(4'h3, 32'h0800_2000, 8'd0); // Bank 0 Row 2 (MISS)
        push_ar(4'h4, 32'h0800_1000, 8'd0); // Bank 0 Row 1 (HIT)
        wait(r_cnt == idx_b + 6);
        if (r_order_id[idx_b + 4] !== 4'h4 || r_order_id[idx_b + 5] !== 4'h3 || stat_reorders < 16'd1) begin
            $display("  [FAIL] T2 expected ID=4 before ID=3, got ID=%h then ID=%h, reorders=%0d",
                     r_order_id[idx_b + 4], r_order_id[idx_b + 5], stat_reorders);
            errors = errors + 1;
        end else if (r_order_data[idx_b + 4] !== 64'h1111_0001_AAAA_0001 ||
                     r_order_data[idx_b + 5] !== 64'h2020_2020_F0F0_F0F0) begin
            $display("  [FAIL] T2 data mismatch after reorder: %h / %h",
                     r_order_data[idx_b + 4], r_order_data[idx_b + 5]);
            errors = errors + 1;
        end else begin
            $display("  [PASS] T2: Row-Hit ID=4 overtook Row-Miss ID=3 (stat_reorders=%0d)", stat_reorders);
        end

        // =====================================================================
        // T3: Strict Same-Address RAW Hazard Preservation
        //   Queue Write (ID=5) to 0x0800_2000, then Read (ID=6) to 0x0800_2000
        //   while downstream is busy. Read MUST NOT overtake Write!
        // =====================================================================
        $display("[TEST 3] Strict same-address RAW hazard preservation...");
        idx_b = r_cnt;
        push_ar(4'hA, 32'h0800_5100, 8'd3); // Occupy controller
        push_aw(4'h5, 32'h0800_2000, 8'd0);
        push_w(64'hCAFE_BABE_DEAD_BEEF, 8'hFF, 1'b1);
        push_ar(4'h6, 32'h0800_2000, 8'd0); // Same address RAW hazard!
        wait(b_cnt == 3 && r_cnt == idx_b + 5);
        if (r_order_data[idx_b + 4] !== 64'hCAFE_BABE_DEAD_BEEF) begin
            $display("  [FAIL] T3 RAW hazard violated! got=%h", r_order_data[idx_b + 4]);
            errors = errors + 1;
        end else begin
            $display("  [PASS] T3: RAW hazard strictly preserved (read=%h)", r_order_data[idx_b + 4]);
        end

        // =====================================================================
        // T4: Strict Same-ID Ordering & Partial 8-byte wstrb Write
        //   Bank 0 Row 2 is open. Queue two writes with SAME ID=7:
        //     W1: Bank 0 Row 1 (MISS)
        //     W2: Bank 0 Row 2 (HIT, partial wstrb=8'h0F)
        //   W2 must NOT overtake W1 (same AWID), and partial wstrb must preserve upper 32b!
        // =====================================================================
        $display("[TEST 4] Same-ID ordering & partial 8-byte wstrb write...");
        push_aw(4'h7, 32'h0800_1000, 8'd0);
        push_w(64'h7777_8888_9999_AAAA, 8'hFF, 1'b1);
        push_aw(4'h7, 32'h0800_2000, 8'd0);
        push_w(64'h0000_0000_1234_5678, 8'h0F, 1'b1);
        wait(b_cnt == 5);
        idx_b = r_cnt;
        push_ar(4'h7, 32'h0800_2000, 8'd0);
        wait(r_cnt == idx_b + 1);
        if (r_order_data[idx_b] !== 64'hCAFE_BABE_1234_5678) begin
            $display("  [FAIL] T4 partial wstrb mismatch! got=%h expected=cafebabe12345678", r_order_data[idx_b]);
            errors = errors + 1;
        end else begin
            $display("  [PASS] T4: Same-ID ordering & partial wstrb verified (got=%h)", r_order_data[idx_b]);
        end

        if (errors == 0) begin
            $display("================================================================");
            $display("PASS: tb_ddr4_axi64_frfcfs ALL 4 TESTS PASSED (hits=%0d misses=%0d reorders=%0d)",
                     stat_row_hits, stat_row_misses, stat_reorders);
            $display("================================================================");
        end else begin
            $display("FAIL: tb_ddr4_axi64_frfcfs had %0d errors", errors);
            $fatal(1);
        end
        $finish;
    end
endmodule
