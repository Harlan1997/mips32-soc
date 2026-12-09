`timescale 1ns/1ps

// =============================================================================
// tb_l2_cache_wb_4way.sv
// Verifies 4-way set-associative Write-Back 1RW L2 Cache (64-bit mode):
//   1. Write-allocate + Write-hit absorption: writing 4 distinct tags into the
//      SAME set causes 0 downstream writebacks (all 4 fit in 4 ways!).
//   2. Dirty PLRU eviction writeback: accessing a 5th tag in the same set
//      automatically writes back the dirty victim line to backing axi_sram(64).
//   3. Evicted line data integrity: re-reading the evicted tag refills the
//      exact modified dirty data from backing axi_sram(64).
//   4. Partial byte-strobe write hit & uncached bypass.
// =============================================================================

module tb_l2_cache_wb_4way;
    reg clk;
    reg rst_n;
    integer err_cnt;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    // 4KB 4-way L2 -> 4 ways x 32 sets x 32B (set index = addr[9:5], tag = addr[31:10])
    reg  [3:0]  s_awid, s_arid, s_awcache, s_arcache;
    reg  [31:0] s_awaddr, s_araddr;
    reg  [7:0]  s_awlen, s_arlen, s_wstrb;
    reg  [2:0]  s_awsize, s_arsize;
    reg  [1:0]  s_awburst, s_arburst;
    reg  [63:0] s_wdata;
    reg         s_awvalid, s_wlast, s_wvalid, s_bready, s_arvalid, s_rready;
    wire        s_awready, s_wready, s_bvalid, s_arready, s_rlast, s_rvalid;
    wire [3:0]  s_bid, s_rid;
    wire [63:0] s_rdata;
    wire [1:0]  s_bresp, s_rresp;

    wire [3:0]  m_awid, m_bid, m_arid, m_rid;
    wire [31:0] m_awaddr, m_araddr;
    wire [63:0] m_wdata, m_rdata;
    wire [7:0]  m_awlen, m_arlen, m_wstrb;
    wire [2:0]  m_awsize, m_arsize;
    wire [1:0]  m_awburst, m_arburst, m_bresp, m_rresp;
    wire        m_awvalid, m_awready, m_wlast, m_wvalid, m_wready;
    wire        m_bvalid, m_bready, m_arvalid, m_arready, m_rlast, m_rvalid, m_rready;

    integer ds_aw_cnt, ds_ar_cnt;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ds_aw_cnt <= 0;
            ds_ar_cnt <= 0;
        end else begin
            if (m_awvalid && m_awready) ds_aw_cnt <= ds_aw_cnt + 1;
            if (m_arvalid && m_arready) ds_ar_cnt <= ds_ar_cnt + 1;
        end
    end

    l2_cache_wb_4way #(
        .SIZE_BYTES (4096),
        .LINE_BYTES (32),
        .ID_WIDTH   (4),
        .ADDR_WIDTH (32),
        .DATA_WIDTH (64)
    ) u_l2_wb (
        .clk(clk), .rst_n(rst_n), .mbist_mode(1'b0),
        .s_awid(s_awid), .s_awaddr(s_awaddr), .s_awlen(s_awlen), .s_awsize(s_awsize),
        .s_awburst(s_awburst), .s_awcache(s_awcache), .s_awvalid(s_awvalid), .s_awready(s_awready),
        .s_wdata(s_wdata), .s_wstrb(s_wstrb), .s_wlast(s_wlast), .s_wvalid(s_wvalid), .s_wready(s_wready),
        .s_bid(s_bid), .s_bresp(s_bresp), .s_bvalid(s_bvalid), .s_bready(s_bready),
        .s_arid(s_arid), .s_araddr(s_araddr), .s_arlen(s_arlen), .s_arsize(s_arsize),
        .s_arburst(s_arburst), .s_arcache(s_arcache), .s_arvalid(s_arvalid), .s_arready(s_arready),
        .s_rid(s_rid), .s_rdata(s_rdata), .s_rresp(s_rresp), .s_rlast(s_rlast), .s_rvalid(s_rvalid), .s_rready(s_rready),
        .m_awid(m_awid), .m_awaddr(m_awaddr), .m_awlen(m_awlen), .m_awsize(m_awsize),
        .m_awburst(m_awburst), .m_awvalid(m_awvalid), .m_awready(m_awready),
        .m_wdata(m_wdata), .m_wstrb(m_wstrb), .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(m_wready),
        .m_bid(m_bid), .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(m_bready),
        .m_arid(m_arid), .m_araddr(m_araddr), .m_arlen(m_arlen), .m_arsize(m_arsize),
        .m_arburst(m_arburst), .m_arvalid(m_arvalid), .m_arready(m_arready),
        .m_rid(m_rid), .m_rdata(m_rdata), .m_rresp(m_rresp), .m_rlast(m_rlast), .m_rvalid(m_rvalid), .m_rready(m_rready),
        .snoop_addr(32'd0), .snoop_valid(1'b0), .snoop_ack(), .snoop_hit()
    );

    axi_sram #(
        .MEM_DEPTH_WORDS (4096),
        .DATA_WIDTH      (64)
    ) u_sram (
        .clk(clk), .rst_n(rst_n), .mbist_mode(1'b0),
        .s_awid(m_awid), .s_awaddr(m_awaddr), .s_awlen(m_awlen), .s_awsize(m_awsize),
        .s_awburst(m_awburst), .s_awvalid(m_awvalid), .s_awready(m_awready),
        .s_wdata(m_wdata), .s_wstrb(m_wstrb), .s_wlast(m_wlast), .s_wvalid(m_wvalid), .s_wready(m_wready),
        .s_bid(m_bid), .s_bresp(m_bresp), .s_bvalid(m_bvalid), .s_bready(m_bready),
        .s_arid(m_arid), .s_araddr(m_araddr), .s_arlen(m_arlen), .s_arsize(m_arsize),
        .s_arburst(m_arburst), .s_arvalid(m_arvalid), .s_arready(m_arready),
        .s_rid(m_rid), .s_rdata(m_rdata), .s_rresp(m_rresp), .s_rlast(m_rlast), .s_rvalid(m_rvalid), .s_rready(m_rready)
    );

    task automatic wr64(input [31:0] addr, input [63:0] data, input [7:0] strb, input [3:0] cache);
        begin
            @(negedge clk);
            s_awid = 4'd1; s_awaddr = addr; s_awlen = 8'd0; s_awsize = 3'b011;
            s_awburst = 2'b01; s_awcache = cache; s_awvalid = 1'b1;
            while (!s_awready) @(negedge clk);
            @(negedge clk);
            s_awvalid = 1'b0;
            s_wdata = data; s_wstrb = strb; s_wlast = 1'b1; s_wvalid = 1'b1;
            while (!s_wready) @(negedge clk);
            @(negedge clk);
            s_wvalid = 1'b0; s_wlast = 1'b0;
            s_bready = 1'b1;
            while (!s_bvalid) @(negedge clk);
            @(negedge clk);
            s_bready = 1'b0;
        end
    endtask

    task automatic rd64(input [31:0] addr, input [3:0] cache, output [63:0] data);
        begin
            @(negedge clk);
            s_arid = 4'd2; s_araddr = addr; s_arlen = 8'd0; s_arsize = 3'b011;
            s_arburst = 2'b01; s_arcache = cache; s_arvalid = 1'b1;
            while (!s_arready) @(negedge clk);
            @(negedge clk);
            s_arvalid = 1'b0;
            s_rready = 1'b1;
            while (!s_rvalid) @(negedge clk);
            data = s_rdata;
            @(negedge clk);
            s_rready = 1'b0;
        end
    endtask

    reg [63:0] rd;
    integer aw_before, ar_before;

    initial begin
        err_cnt = 0; rst_n = 1'b0;
        s_awid=0; s_awaddr=0; s_awlen=0; s_awsize=3; s_awburst=1; s_awcache=4'b0010; s_awvalid=0;
        s_wdata=0; s_wstrb=8'hFF; s_wlast=0; s_wvalid=0; s_bready=0;
        s_arid=0; s_araddr=0; s_arlen=0; s_arsize=3; s_arburst=1; s_arcache=4'b0010; s_arvalid=0; s_rready=0;
        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        // ---- Test 1: 4 distinct tags in Set 1 (0x0020, 0x0420, 0x0820, 0x0C20) -> 0 downstream writes! ----
        $display("[TEST 1] 4-way write-allocate in same set (0 downstream writebacks)...");
        wr64(32'h0000_0020, 64'h1111_2222_3333_4444, 8'hFF, 4'b0010);
        wr64(32'h0000_0420, 64'h5555_6666_7777_8888, 8'hFF, 4'b0010);
        wr64(32'h0000_0820, 64'h9999_AAAA_BBBB_CCCC, 8'hFF, 4'b0010);
        wr64(32'h0000_0C20, 64'hDDDD_EEEE_FFFF_0001, 8'hFF, 4'b0010);
        if (ds_aw_cnt != 0) begin
            $display("FAIL: Expected 0 downstream writes for 4-way fit, got %0d", ds_aw_cnt);
            err_cnt = err_cnt + 1;
        end

        // ---- Test 2: Read all 4 ways -> 100% L2 hit (0 downstream reads!) ----
        $display("[TEST 2] 4-way read hits in same set (0 downstream reads)...");
        ar_before = ds_ar_cnt;
        rd64(32'h0000_0020, 4'b0010, rd); if (rd !== 64'h1111_2222_3333_4444) err_cnt = err_cnt + 1;
        rd64(32'h0000_0420, 4'b0010, rd); if (rd !== 64'h5555_6666_7777_8888) err_cnt = err_cnt + 1;
        rd64(32'h0000_0820, 4'b0010, rd); if (rd !== 64'h9999_AAAA_BBBB_CCCC) err_cnt = err_cnt + 1;
        rd64(32'h0000_0C20, 4'b0010, rd); if (rd !== 64'hDDDD_EEEE_FFFF_0001) err_cnt = err_cnt + 1;
        if (ds_ar_cnt != ar_before) begin
            $display("FAIL: Expected 0 downstream reads on 4-way hits, got %0d", ds_ar_cnt - ar_before);
            err_cnt = err_cnt + 1;
        end

        // ---- Test 3: Partial byte-strobe write hit on way 0 ----
        $display("[TEST 3] Partial byte-strobe write hit (0 downstream writes)...");
        aw_before = ds_aw_cnt;
        wr64(32'h0000_0020, 64'hAA00_00BB_CC00_00DD, 8'b1001_1001, 4'b0010);
        rd64(32'h0000_0020, 4'b0010, rd);
        if (rd !== 64'hAA11_22BB_CC33_44DD || ds_aw_cnt != aw_before) begin
            $display("FAIL: Partial write hit rd=%h ds_aw=%0d", rd, ds_aw_cnt);
            err_cnt = err_cnt + 1;
        end

        // ---- Test 4: 5th tag in Set 1 forces dirty PLRU eviction writeback ----
        $display("[TEST 4] 5th tag triggers dirty PLRU eviction writeback & backing store check...");
        aw_before = ds_aw_cnt;
        wr64(32'h0000_1020, 64'hCAFE_BABE_DEAD_BEEF, 8'hFF, 4'b0010);
        if (ds_aw_cnt != aw_before + 1) begin
            $display("FAIL: Expected exactly 1 dirty eviction writeback, got %0d", ds_aw_cnt - aw_before);
            err_cnt = err_cnt + 1;
        end
        // Re-read ALL 5 tags to prove evicted dirty line was preserved in backing SRAM!
        rd64(32'h0000_0020, 4'b0010, rd); if (rd !== 64'hAA11_22BB_CC33_44DD) begin $display("FAIL tag0=%h", rd); err_cnt=err_cnt+1; end
        rd64(32'h0000_0420, 4'b0010, rd); if (rd !== 64'h5555_6666_7777_8888) begin $display("FAIL tag1=%h", rd); err_cnt=err_cnt+1; end
        rd64(32'h0000_0820, 4'b0010, rd); if (rd !== 64'h9999_AAAA_BBBB_CCCC) begin $display("FAIL tag2=%h", rd); err_cnt=err_cnt+1; end
        rd64(32'h0000_0C20, 4'b0010, rd); if (rd !== 64'hDDDD_EEEE_FFFF_0001) begin $display("FAIL tag3=%h", rd); err_cnt=err_cnt+1; end
        rd64(32'h0000_1020, 4'b0010, rd); if (rd !== 64'hCAFE_BABE_DEAD_BEEF) begin $display("FAIL tag4=%h", rd); err_cnt=err_cnt+1; end

        // ---- Test 5: Uncached bypass ----
        $display("[TEST 5] Uncached bypass (awcache/arcache == 4'b0000)...");
        wr64(32'h0000_2000, 64'h0123_4567_89AB_CDEF, 8'hFF, 4'b0000);
        rd64(32'h0000_2000, 4'b0000, rd);
        if (rd !== 64'h0123_4567_89AB_CDEF) begin
            $display("FAIL: Uncached bypass rd=%h", rd);
            err_cnt = err_cnt + 1;
        end

        if (err_cnt == 0) begin
            $display("================================================================");
            $display("PASS: tb_l2_cache_wb_4way ALL 5 TESTS PASSED (0 errors)");
            $display("================================================================");
            $finish;
        end else begin
            $display("FAIL: tb_l2_cache_wb_4way FAILED (%0d errors)", err_cnt);
            $fatal(1);
        end
    end
endmodule
