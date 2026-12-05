// =============================================================================
// File Name: tb_reset_combinations.sv
// Design:    Cold/Warm Reset Combination & Hardware Cache Init FSM Verification
// Covers:    P0-#4 (No RTL initial, Hardware Cache Invalidation FSM, X-prop)
//            Checklist F.8 (Cold/Warm/In-Flight/Mid-Init Reset Combinations)
// =============================================================================
`timescale 1ns/1ps

module tb_reset_combinations;
    localparam integer SIZE_BYTES = 2048; // 8 sets x 8 ways x 32B = 2048B
    localparam integer LINE_BYTES = 32;
    localparam integer WAYS       = 8;
    localparam integer NUM_SETS   = SIZE_BYTES / (WAYS * LINE_BYTES); // 8

    reg clk = 1'b0;
    always #5 clk = ~clk;

    integer errs = 0;

    // =========================================================================
    // DUT 1: l2_cache_caching (blocking write-back with por_n hardware init FSM)
    // =========================================================================
    reg         wb_por_n, wb_rst_n;
    reg  [3:0]  wb_s_awid, wb_s_arid;
    reg  [31:0] wb_s_awaddr, wb_s_araddr, wb_s_wdata;
    reg  [7:0]  wb_s_awlen, wb_s_arlen;
    reg  [2:0]  wb_s_awsize, wb_s_arsize;
    reg  [1:0]  wb_s_awburst, wb_s_arburst;
    reg  [3:0]  wb_s_wstrb;
    reg         wb_s_awvalid, wb_s_wlast, wb_s_wvalid, wb_s_bready;
    reg         wb_s_arvalid, wb_s_rready;
    wire        wb_s_awready, wb_s_wready, wb_s_bvalid, wb_s_arready, wb_s_rlast, wb_s_rvalid;
    wire [3:0]  wb_s_bid, wb_s_rid;
    wire [1:0]  wb_s_bresp, wb_s_rresp;
    wire [31:0] wb_s_rdata;

    wire [3:0]  wb_m_awid, wb_m_arid;
    wire [31:0] wb_m_awaddr, wb_m_araddr, wb_m_wdata;
    wire [7:0]  wb_m_awlen, wb_m_arlen;
    wire [2:0]  wb_m_awsize, wb_m_arsize;
    wire [1:0]  wb_m_awburst, wb_m_arburst;
    wire [3:0]  wb_m_wstrb;
    wire        wb_m_awvalid, wb_m_wlast, wb_m_wvalid, wb_m_bready;
    wire        wb_m_arvalid, wb_m_rready;
    reg         wb_m_awready, wb_m_wready, wb_m_bvalid, wb_m_arready, wb_m_rlast, wb_m_rvalid;
    reg  [3:0]  wb_m_bid, wb_m_rid;
    reg  [1:0]  wb_m_bresp, wb_m_rresp;
    reg  [31:0] wb_m_rdata;
    wire        wb_snoop_ack, wb_snoop_hit;

    l2_cache_caching #(
        .SIZE_BYTES(SIZE_BYTES), .LINE_BYTES(LINE_BYTES), .WAYS(WAYS)
    ) u_l2_wb (
        .clk(clk), .por_n(wb_por_n), .rst_n(wb_rst_n),
        .s_awid(wb_s_awid), .s_awaddr(wb_s_awaddr), .s_awlen(wb_s_awlen),
        .s_awsize(wb_s_awsize), .s_awburst(wb_s_awburst),
        .s_awvalid(wb_s_awvalid), .s_awready(wb_s_awready),
        .s_wdata(wb_s_wdata), .s_wstrb(wb_s_wstrb), .s_wlast(wb_s_wlast),
        .s_wvalid(wb_s_wvalid), .s_wready(wb_s_wready),
        .s_bid(wb_s_bid), .s_bresp(wb_s_bresp), .s_bvalid(wb_s_bvalid), .s_bready(wb_s_bready),
        .s_arid(wb_s_arid), .s_araddr(wb_s_araddr), .s_arlen(wb_s_arlen),
        .s_arsize(wb_s_arsize), .s_arburst(wb_s_arburst),
        .s_arvalid(wb_s_arvalid), .s_arready(wb_s_arready),
        .s_rid(wb_s_rid), .s_rdata(wb_s_rdata), .s_rresp(wb_s_rresp),
        .s_rlast(wb_s_rlast), .s_rvalid(wb_s_rvalid), .s_rready(wb_s_rready),
        .m_awid(wb_m_awid), .m_awaddr(wb_m_awaddr), .m_awlen(wb_m_awlen),
        .m_awsize(wb_m_awsize), .m_awburst(wb_m_awburst),
        .m_awvalid(wb_m_awvalid), .m_awready(wb_m_awready),
        .m_wdata(wb_m_wdata), .m_wstrb(wb_m_wstrb), .m_wlast(wb_m_wlast),
        .m_wvalid(wb_m_wvalid), .m_wready(wb_m_wready),
        .m_bid(wb_m_bid), .m_bresp(wb_m_bresp), .m_bvalid(wb_m_bvalid), .m_bready(wb_m_bready),
        .m_arid(wb_m_arid), .m_araddr(wb_m_araddr), .m_arlen(wb_m_arlen),
        .m_arsize(wb_m_arsize), .m_arburst(wb_m_arburst),
        .m_arvalid(wb_m_arvalid), .m_arready(wb_m_arready),
        .m_rid(wb_m_rid), .m_rdata(wb_m_rdata), .m_rresp(wb_m_rresp),
        .m_rlast(wb_m_rlast), .m_rvalid(wb_m_rvalid), .m_rready(wb_m_rready),
        .snoop_addr(32'd0), .snoop_valid(1'b0),
        .snoop_ack(wb_snoop_ack), .snoop_hit(wb_snoop_hit)
    );

    // Simple backing store for u_l2_wb (256 words = 1024B)
    reg [31:0] wb_mem [0:255];
    reg        wb_rd_act;
    reg [31:0] wb_rd_addr;
    reg [7:0]  wb_rd_rem;
    reg [3:0]  wb_rd_id;
    reg        wb_wr_act;
    reg [31:0] wb_wr_addr;
    reg [3:0]  wb_wr_id;
    reg        wb_stall_ds;
    integer    wb_ds_ar_cnt;

    always @(posedge clk or negedge wb_rst_n) begin
        if (!wb_rst_n) begin
            wb_rd_act    <= 1'b0;
            wb_wr_act    <= 1'b0;
            wb_m_arready <= 1'b0;
            wb_m_rvalid  <= 1'b0;
            wb_m_rlast   <= 1'b0;
            wb_m_rdata   <= 32'd0;
            wb_m_rid     <= 4'd0;
            wb_m_rresp   <= 2'b00;
            wb_m_awready <= 1'b0;
            wb_m_wready  <= 1'b0;
            wb_m_bvalid  <= 1'b0;
            wb_m_bid     <= 4'd0;
            wb_m_bresp   <= 2'b00;
        end else begin
            wb_m_arready <= (!wb_rd_act && !wb_stall_ds);
            if (!wb_rd_act && wb_m_arvalid && wb_m_arready) begin
                wb_rd_act  <= 1'b1;
                wb_rd_addr <= wb_m_araddr;
                wb_rd_rem  <= wb_m_arlen;
                wb_rd_id   <= wb_m_arid;
                wb_ds_ar_cnt <= wb_ds_ar_cnt + 1;
            end
            if (wb_rd_act) begin
                wb_m_rvalid <= 1'b1;
                wb_m_rid    <= wb_rd_id;
                wb_m_rresp  <= 2'b00;
                wb_m_rdata  <= wb_mem[wb_rd_addr[9:2]];
                wb_m_rlast  <= (wb_rd_rem == 8'd0);
                if (wb_m_rvalid && wb_m_rready) begin
                    if (wb_rd_rem == 8'd0) begin
                        wb_rd_act   <= 1'b0;
                        wb_m_rvalid <= 1'b0;
                        wb_m_rlast  <= 1'b0;
                    end else begin
                        wb_rd_rem  <= wb_rd_rem - 8'd1;
                        wb_rd_addr <= wb_rd_addr + 32'd4;
                    end
                end
            end
            wb_m_awready <= !wb_wr_act && !wb_m_bvalid;
            if (!wb_wr_act && wb_m_awvalid && wb_m_awready) begin
                wb_wr_act  <= 1'b1;
                wb_wr_addr <= wb_m_awaddr;
                wb_wr_id   <= wb_m_awid;
                wb_m_wready <= 1'b1;
            end
            if (wb_wr_act && wb_m_wvalid && wb_m_wready) begin
                wb_mem[wb_wr_addr[9:2]] <= wb_m_wdata;
                wb_wr_addr <= wb_wr_addr + 32'd4;
                if (wb_m_wlast) begin
                    wb_wr_act   <= 1'b0;
                    wb_m_wready <= 1'b0;
                    wb_m_bvalid <= 1'b1;
                    wb_m_bid    <= wb_wr_id;
                    wb_m_bresp  <= 2'b00;
                end
            end
            if (wb_m_bvalid && wb_m_bready) wb_m_bvalid <= 1'b0;
        end
    end

    // =========================================================================
    // DUT 2: l2_cache_nb (non-blocking write-back with por_n hardware init FSM)
    // =========================================================================
    reg         nb_por_n, nb_rst_n;
    reg  [3:0]  nb_s_awid, nb_s_arid;
    reg  [31:0] nb_s_awaddr, nb_s_araddr, nb_s_wdata;
    reg  [7:0]  nb_s_awlen, nb_s_arlen;
    reg  [2:0]  nb_s_awsize, nb_s_arsize;
    reg  [1:0]  nb_s_awburst, nb_s_arburst;
    reg  [3:0]  nb_s_wstrb;
    reg         nb_s_awvalid, nb_s_wlast, nb_s_wvalid, nb_s_bready;
    reg         nb_s_arvalid, nb_s_rready;
    wire        nb_s_awready, nb_s_wready, nb_s_bvalid, nb_s_arready, nb_s_rlast, nb_s_rvalid;
    wire [3:0]  nb_s_bid, nb_s_rid;
    wire [1:0]  nb_s_bresp, nb_s_rresp;
    wire [31:0] nb_s_rdata;

    wire [3:0]  nb_m_awid, nb_m_arid;
    wire [31:0] nb_m_awaddr, nb_m_araddr, nb_m_wdata;
    wire [7:0]  nb_m_awlen, nb_m_arlen;
    wire [2:0]  nb_m_awsize, nb_m_arsize;
    wire [1:0]  nb_m_awburst, nb_m_arburst;
    wire [3:0]  nb_m_wstrb;
    wire        nb_m_awvalid, nb_m_wlast, nb_m_wvalid, nb_m_bready;
    wire        nb_m_arvalid, nb_m_rready;
    reg         nb_m_awready, nb_m_wready, nb_m_bvalid, nb_m_arready, nb_m_rlast, nb_m_rvalid;
    reg  [3:0]  nb_m_bid, nb_m_rid;
    reg  [1:0]  nb_m_bresp, nb_m_rresp;
    reg  [31:0] nb_m_rdata;
    reg         nb_snoop_valid;
    wire        nb_snoop_ack, nb_snoop_hit;

    l2_cache_nb #(
        .SIZE_BYTES(SIZE_BYTES), .LINE_BYTES(LINE_BYTES), .WAYS(WAYS),
        .N_MSHR(4), .ORD_DEPTH(4), .WB_DEPTH(2)
    ) u_l2_nb (
        .clk(clk), .por_n(nb_por_n), .rst_n(nb_rst_n),
        .s_awid(nb_s_awid), .s_awaddr(nb_s_awaddr), .s_awlen(nb_s_awlen),
        .s_awsize(nb_s_awsize), .s_awburst(nb_s_awburst),
        .s_awvalid(nb_s_awvalid), .s_awready(nb_s_awready),
        .s_wdata(nb_s_wdata), .s_wstrb(nb_s_wstrb), .s_wlast(nb_s_wlast),
        .s_wvalid(nb_s_wvalid), .s_wready(nb_s_wready),
        .s_bid(nb_s_bid), .s_bresp(nb_s_bresp), .s_bvalid(nb_s_bvalid), .s_bready(nb_s_bready),
        .s_arid(nb_s_arid), .s_araddr(nb_s_araddr), .s_arlen(nb_s_arlen),
        .s_arsize(nb_s_arsize), .s_arburst(nb_s_arburst),
        .s_arvalid(nb_s_arvalid), .s_arready(nb_s_arready),
        .s_rid(nb_s_rid), .s_rdata(nb_s_rdata), .s_rresp(nb_s_rresp),
        .s_rlast(nb_s_rlast), .s_rvalid(nb_s_rvalid), .s_rready(nb_s_rready),
        .m_awid(nb_m_awid), .m_awaddr(nb_m_awaddr), .m_awlen(nb_m_awlen),
        .m_awsize(nb_m_awsize), .m_awburst(nb_m_awburst),
        .m_awvalid(nb_m_awvalid), .m_awready(nb_m_awready),
        .m_wdata(nb_m_wdata), .m_wstrb(nb_m_wstrb), .m_wlast(nb_m_wlast),
        .m_wvalid(nb_m_wvalid), .m_wready(nb_m_wready),
        .m_bid(nb_m_bid), .m_bresp(nb_m_bresp), .m_bvalid(nb_m_bvalid), .m_bready(nb_m_bready),
        .m_arid(nb_m_arid), .m_araddr(nb_m_araddr), .m_arlen(nb_m_arlen),
        .m_arsize(nb_m_arsize), .m_arburst(nb_m_arburst),
        .m_arvalid(nb_m_arvalid), .m_arready(nb_m_arready),
        .m_rid(nb_m_rid), .m_rdata(nb_m_rdata), .m_rresp(nb_m_rresp),
        .m_rlast(nb_m_rlast), .m_rvalid(nb_m_rvalid), .m_rready(nb_m_rready),
        .snoop_addr(32'h0000_0040), .snoop_valid(nb_snoop_valid),
        .snoop_ack(nb_snoop_ack), .snoop_hit(nb_snoop_hit)
    );

    reg [31:0] nb_mem [0:255];
    reg        nb_rd_act;
    reg [31:0] nb_rd_addr;
    reg [7:0]  nb_rd_rem;
    reg [3:0]  nb_rd_id;
    integer    nb_ds_ar_cnt;

    always @(posedge clk or negedge nb_rst_n) begin
        if (!nb_rst_n) begin
            nb_rd_act    <= 1'b0;
            nb_m_arready <= 1'b0;
            nb_m_rvalid  <= 1'b0;
            nb_m_rlast   <= 1'b0;
            nb_m_rdata   <= 32'd0;
            nb_m_rid     <= 4'd0;
            nb_m_rresp   <= 2'b00;
            nb_m_awready <= 1'b1;
            nb_m_wready  <= 1'b1;
            nb_m_bvalid  <= 1'b0;
            nb_m_bid     <= 4'd0;
            nb_m_bresp   <= 2'b00;
        end else begin
            nb_m_arready <= !nb_rd_act;
            if (!nb_rd_act && nb_m_arvalid && nb_m_arready) begin
                nb_rd_act  <= 1'b1;
                nb_rd_addr <= nb_m_araddr;
                nb_rd_rem  <= nb_m_arlen;
                nb_rd_id   <= nb_m_arid;
                nb_ds_ar_cnt <= nb_ds_ar_cnt + 1;
            end
            if (nb_rd_act) begin
                nb_m_rvalid <= 1'b1;
                nb_m_rid    <= nb_rd_id;
                nb_m_rresp  <= 2'b00;
                nb_m_rdata  <= nb_mem[nb_rd_addr[9:2]];
                nb_m_rlast  <= (nb_rd_rem == 8'd0);
                if (nb_m_rvalid && nb_m_rready) begin
                    if (nb_rd_rem == 8'd0) begin
                        nb_rd_act   <= 1'b0;
                        nb_m_rvalid <= 1'b0;
                        nb_m_rlast  <= 1'b0;
                    end else begin
                        nb_rd_rem  <= nb_rd_rem - 8'd1;
                        nb_rd_addr <= nb_rd_addr + 32'd4;
                    end
                end
            end
        end
    end

    // =========================================================================
    // DUT 3: axi_sram (no initial clear; write-before-read under X-prop)
    // =========================================================================
    reg         sram_rst_n;
    reg  [3:0]  sr_awid, sr_arid;
    reg  [31:0] sr_awaddr, sr_araddr, sr_wdata;
    reg  [7:0]  sr_awlen, sr_arlen;
    reg  [2:0]  sr_awsize, sr_arsize;
    reg  [1:0]  sr_awburst, sr_arburst;
    reg  [3:0]  sr_wstrb;
    reg         sr_awvalid, sr_wlast, sr_wvalid, sr_bready;
    reg         sr_arvalid, sr_rready;
    wire        sr_awready, sr_wready, sr_bvalid, sr_arready, sr_rlast, sr_rvalid;
    wire [3:0]  sr_bid, sr_rid;
    wire [1:0]  sr_bresp, sr_rresp;
    wire [31:0] sr_rdata;

    axi_sram #(.MEM_DEPTH_WORDS(64)) u_axi_sram (
        .clk(clk), .rst_n(sram_rst_n), .mbist_mode(1'b0),
        .s_awid(sr_awid), .s_awaddr(sr_awaddr), .s_awlen(sr_awlen),
        .s_awsize(sr_awsize), .s_awburst(sr_awburst),
        .s_awvalid(sr_awvalid), .s_awready(sr_awready),
        .s_wdata(sr_wdata), .s_wstrb(sr_wstrb), .s_wlast(sr_wlast),
        .s_wvalid(sr_wvalid), .s_wready(sr_wready),
        .s_bid(sr_bid), .s_bresp(sr_bresp), .s_bvalid(sr_bvalid), .s_bready(sr_bready),
        .s_arid(sr_arid), .s_araddr(sr_araddr), .s_arlen(sr_arlen),
        .s_arsize(sr_arsize), .s_arburst(sr_arburst),
        .s_arvalid(sr_arvalid), .s_arready(sr_arready),
        .s_rid(sr_rid), .s_rdata(sr_rdata), .s_rresp(sr_rresp),
        .s_rlast(sr_rlast), .s_rvalid(sr_rvalid), .s_rready(sr_rready)
    );

    // Helpers
    task automatic wb_read_word(input [31:0] addr, output [31:0] data);
        integer guard;
        begin
            @(negedge clk);
            wb_s_arid = 4'h1; wb_s_araddr = addr; wb_s_arlen = 8'd0;
            wb_s_arsize = 3'd2; wb_s_arburst = 2'b01; wb_s_arvalid = 1'b1;
            wb_s_rready = 1'b1;
            guard = 0;
            while (!wb_s_arready && guard < 200) begin @(posedge clk); guard = guard + 1; end
            if (!wb_s_arready) begin $display("FAIL: wb_read_word AR timeout"); errs = errs + 1; end
            @(posedge clk);
            @(negedge clk); wb_s_arvalid = 1'b0;
            guard = 0;
            while (!wb_s_rvalid && guard < 200) begin @(posedge clk); guard = guard + 1; end
            if (!wb_s_rvalid) begin $display("FAIL: wb_read_word R timeout"); errs = errs + 1; end
            data = wb_s_rdata;
            @(posedge clk);
        end
    endtask

    task automatic wb_write_word(input [31:0] addr, input [31:0] data);
        integer guard;
        begin
            @(negedge clk);
            wb_s_awid = 4'h2; wb_s_awaddr = addr; wb_s_awlen = 8'd0;
            wb_s_awsize = 3'd2; wb_s_awburst = 2'b01; wb_s_awvalid = 1'b1;
            wb_s_wdata = data; wb_s_wstrb = 4'hF; wb_s_wlast = 1'b1; wb_s_wvalid = 1'b1;
            wb_s_bready = 1'b1;
            guard = 0;
            while (!wb_s_awready && guard < 200) begin @(posedge clk); guard = guard + 1; end
            @(posedge clk);
            @(negedge clk); wb_s_awvalid = 1'b0;
            guard = 0;
            while (!wb_s_wready && guard < 200) begin @(posedge clk); guard = guard + 1; end
            @(posedge clk);
            @(negedge clk); wb_s_wvalid = 1'b0;
            guard = 0;
            while (!wb_s_bvalid && guard < 200) begin @(posedge clk); guard = guard + 1; end
            if (!wb_s_bvalid) begin $display("FAIL: wb_write_word B timeout"); errs = errs + 1; end
            @(posedge clk);
        end
    endtask

    task automatic nb_read_word(input [31:0] addr, output [31:0] data);
        integer guard;
        begin
            @(negedge clk);
            nb_s_arid = 4'h3; nb_s_araddr = addr; nb_s_arlen = 8'd0;
            nb_s_arsize = 3'd2; nb_s_arburst = 2'b01; nb_s_arvalid = 1'b1;
            nb_s_rready = 1'b1;
            guard = 0;
            while (!nb_s_arready && guard < 200) begin @(posedge clk); guard = guard + 1; end
            if (!nb_s_arready) begin $display("FAIL: nb_read_word AR timeout"); errs = errs + 1; end
            @(posedge clk);
            @(negedge clk); nb_s_arvalid = 1'b0;
            guard = 0;
            while (!nb_s_rvalid && guard < 200) begin @(posedge clk); guard = guard + 1; end
            if (!nb_s_rvalid) begin $display("FAIL: nb_read_word R timeout"); errs = errs + 1; end
            data = nb_s_rdata;
            @(posedge clk);
        end
    endtask

    task automatic nb_write_word(input [31:0] addr, input [31:0] data);
        integer guard;
        reg aw_done, w_done;
        begin
            @(negedge clk);
            nb_s_awid = 4'h4; nb_s_awaddr = addr; nb_s_awlen = 8'd0;
            nb_s_awsize = 3'd2; nb_s_awburst = 2'b01; nb_s_awvalid = 1'b1;
            nb_s_wdata = data; nb_s_wstrb = 4'hF; nb_s_wlast = 1'b1; nb_s_wvalid = 1'b1;
            nb_s_bready = 1'b1;
            aw_done = 1'b0; w_done = 1'b0;
            guard = 0;
            while ((!aw_done || !w_done) && guard < 200) begin
                @(posedge clk);
                if (!aw_done && nb_s_awready) aw_done = 1'b1;
                if (!w_done && nb_s_wready) w_done = 1'b1;
                @(negedge clk);
                if (aw_done) nb_s_awvalid = 1'b0;
                if (w_done) nb_s_wvalid = 1'b0;
                guard = guard + 1;
            end
            guard = 0;
            while (!nb_s_bvalid && guard < 200) begin @(posedge clk); guard = guard + 1; end
            if (!nb_s_bvalid) begin $display("FAIL: nb_write_word B timeout"); errs = errs + 1; end
            @(posedge clk);
        end
    endtask

    integer idx, cyc;
    reg [31:0] rd_val;

    initial begin
        for (idx = 0; idx < 256; idx = idx + 1) begin
            wb_mem[idx] = 32'hA000_0000 + idx;
            nb_mem[idx] = 32'hB000_0000 + idx;
        end
        wb_por_n = 1'b0; wb_rst_n = 1'b0; wb_stall_ds = 1'b0; wb_ds_ar_cnt = 0;
        wb_s_awid = 0; wb_s_awaddr = 0; wb_s_awlen = 0; wb_s_awsize = 3'd2; wb_s_awburst = 2'b01; wb_s_awvalid = 0;
        wb_s_wdata = 0; wb_s_wstrb = 4'hF; wb_s_wlast = 0; wb_s_wvalid = 0; wb_s_bready = 1;
        wb_s_arid = 0; wb_s_araddr = 0; wb_s_arlen = 0; wb_s_arsize = 3'd2; wb_s_arburst = 2'b01; wb_s_arvalid = 0; wb_s_rready = 1;

        nb_por_n = 1'b0; nb_rst_n = 1'b0; nb_ds_ar_cnt = 0; nb_snoop_valid = 1'b1;
        nb_s_awid = 0; nb_s_awaddr = 0; nb_s_awlen = 0; nb_s_awsize = 3'd2; nb_s_awburst = 2'b01; nb_s_awvalid = 0;
        nb_s_wdata = 0; nb_s_wstrb = 4'hF; nb_s_wlast = 0; nb_s_wvalid = 0; nb_s_bready = 1;
        nb_s_arid = 0; nb_s_araddr = 0; nb_s_arlen = 0; nb_s_arsize = 3'd2; nb_s_arburst = 2'b01; nb_s_arvalid = 0; nb_s_rready = 1;

        sram_rst_n = 1'b0;
        sr_awid = 0; sr_awaddr = 0; sr_awlen = 0; sr_awsize = 3'd2; sr_awburst = 2'b01; sr_awvalid = 0;
        sr_wdata = 0; sr_wstrb = 4'hF; sr_wlast = 0; sr_wvalid = 0; sr_bready = 1;
        sr_arid = 0; sr_araddr = 0; sr_arlen = 0; sr_arsize = 3'd2; sr_arburst = 2'b01; sr_arvalid = 0; sr_rready = 1;

        repeat (4) @(posedge clk);

        // ---------------------------------------------------------------------
        // Case 1: Cold Reset (POR) hardware invalidation FSM sweep & backpressure
        // ---------------------------------------------------------------------
        @(negedge clk);
        wb_por_n = 1'b1; wb_rst_n = 1'b1;
        nb_por_n = 1'b1; nb_rst_n = 1'b1;
        sram_rst_n = 1'b1;

        // During NUM_SETS cycles, ready must stay 0 (no X!) and snoop_hit must be 0
        for (cyc = 0; cyc < NUM_SETS - 1; cyc = cyc + 1) begin
            @(posedge clk);
            if (wb_s_arready !== 1'b0 || wb_s_awready !== 1'b0) begin
                $display("FAIL [Case1]: wb ready asserted early during POR sweep cyc=%0d ar=%b aw=%b",
                         cyc, wb_s_arready, wb_s_awready);
                errs = errs + 1;
            end
            if (nb_snoop_hit !== 1'b0) begin
                $display("FAIL [Case1]: nb snoop_hit not 0 during POR sweep cyc=%0d hit=%b", cyc, nb_snoop_hit);
                errs = errs + 1;
            end
        end
        repeat (3) @(posedge clk);
        nb_snoop_valid = 1'b0;
        if (wb_s_arready !== 1'b1 || wb_s_awready !== 1'b1) begin
            $display("FAIL [Case1]: wb did not become ready after POR sweep");
            errs = errs + 1;
        end

        // Read after cold boot: must miss cleanly and fetch from backing store (zero X)
        wb_read_word(32'h0000_0040, rd_val);
        if (rd_val !== 32'hA000_0010) begin
            $display("FAIL [Case1]: wb cold read mismatch got=%h exp=A0000010", rd_val);
            errs = errs + 1;
        end
        nb_read_word(32'h0000_0040, rd_val);
        if (rd_val !== 32'hB000_0010) begin
            $display("FAIL [Case1]: nb cold read mismatch got=%h exp=B0000010", rd_val);
            errs = errs + 1;
        end

        // ---------------------------------------------------------------------
        // Case 2: Warm Reset (rst_n=0, por_n=1) retains dirty L2 lines
        // ---------------------------------------------------------------------
        wb_write_word(32'h0000_0040, 32'hDEAD_BEEF);
        nb_write_word(32'h0000_0040, 32'hCAFE_BABE);

        // Pulse warm reset ONLY (por_n stays 1)
        @(negedge clk); wb_rst_n = 1'b0; nb_rst_n = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk); wb_rst_n = 1'b1; nb_rst_n = 1'b1;
        @(posedge clk);
        // Must be immediately ready (no POR sweep)
        if (wb_s_awready !== 1'b1) begin
            $display("FAIL [Case2]: wb not immediately ready after warm reset");
            errs = errs + 1;
        end
        wb_read_word(32'h0000_0040, rd_val);
        if (rd_val !== 32'hDEAD_BEEF) begin
            $display("FAIL [Case2]: wb warm reset dropped dirty line got=%h exp=DEADBEEF", rd_val);
            errs = errs + 1;
        end
        nb_read_word(32'h0000_0040, rd_val);
        if (rd_val !== 32'hCAFE_BABE) begin
            $display("FAIL [Case2]: nb warm reset dropped dirty line got=%h exp=CAFEBABE", rd_val);
            errs = errs + 1;
        end

        // ---------------------------------------------------------------------
        // Case 3: Warm Reset during in-flight AXI refill + clean recovery
        // ---------------------------------------------------------------------
        wb_stall_ds = 1'b1;
        @(negedge clk);
        wb_s_arid = 4'h7; wb_s_araddr = 32'h0000_0080; wb_s_arlen = 8'd0;
        wb_s_arsize = 3'd2; wb_s_arburst = 2'b01; wb_s_arvalid = 1'b1;
        @(posedge clk);
        @(negedge clk); wb_s_arvalid = 1'b0;
        repeat (3) @(posedge clk); // Stuck in refill waiting for downstream
        @(negedge clk); wb_rst_n = 1'b0; wb_stall_ds = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk); wb_rst_n = 1'b1;
        repeat (2) @(posedge clk);
        wb_read_word(32'h0000_0080, rd_val);
        if (rd_val !== 32'hA000_0020) begin
            $display("FAIL [Case3]: wb post-inflight-reset read mismatch got=%h exp=A0000020", rd_val);
            errs = errs + 1;
        end

        // ---------------------------------------------------------------------
        // Case 4: Second Cold Reset (POR) invalidates dirty lines & re-sweeps
        // ---------------------------------------------------------------------
        @(negedge clk);
        wb_por_n = 1'b0; wb_rst_n = 1'b0;
        nb_por_n = 1'b0; nb_rst_n = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk);
        wb_por_n = 1'b1; wb_rst_n = 1'b1;
        nb_por_n = 1'b1; nb_rst_n = 1'b1;

        // Case 5: Warm reset pulse midway through POR sweep -> must resume & finish
        repeat (3) @(posedge clk);
        @(negedge clk); wb_rst_n = 1'b0; nb_rst_n = 1'b0;
        repeat (2) @(posedge clk);
        @(negedge clk); wb_rst_n = 1'b1; nb_rst_n = 1'b1;
        repeat (NUM_SETS + 2) @(posedge clk);

        // Now dirty lines from Case 2 must be invalidated -> reads fetch backing store
        wb_read_word(32'h0000_0040, rd_val);
        if (rd_val !== 32'hA000_0010) begin
            $display("FAIL [Case4/5]: wb second POR did not invalidate dirty line got=%h exp=A0000010", rd_val);
            errs = errs + 1;
        end
        nb_read_word(32'h0000_0040, rd_val);
        if (rd_val !== 32'hB000_0010) begin
            $display("FAIL [Case4/5]: nb second POR did not invalidate dirty line got=%h exp=B0000010", rd_val);
            errs = errs + 1;
        end

        // ---------------------------------------------------------------------
        // Case 6: axi_sram write-before-read under X-prop (no initial clear)
        // ---------------------------------------------------------------------
        @(negedge clk);
        sr_awid = 4'h1; sr_awaddr = 32'h0000_0010; sr_awlen = 8'd0; sr_awsize = 3'd2; sr_awburst = 2'b01; sr_awvalid = 1'b1;
        sr_wdata = 32'h1357_2468; sr_wstrb = 4'hF; sr_wlast = 1'b1; sr_wvalid = 1'b1;
        while (!sr_awready) @(posedge clk);
        @(posedge clk); @(negedge clk); sr_awvalid = 1'b0;
        while (!sr_wready) @(posedge clk);
        @(posedge clk); @(negedge clk); sr_wvalid = 1'b0;
        while (!sr_bvalid) @(posedge clk);
        @(posedge clk);

        @(negedge clk);
        sr_arid = 4'h2; sr_araddr = 32'h0000_0010; sr_arlen = 8'd0; sr_arsize = 3'd2; sr_arburst = 2'b01; sr_arvalid = 1'b1;
        while (!sr_arready) @(posedge clk);
        @(posedge clk); @(negedge clk); sr_arvalid = 1'b0;
        while (!sr_rvalid) @(posedge clk);
        if (sr_rdata !== 32'h1357_2468) begin
            $display("FAIL [Case6]: axi_sram read mismatch got=%h exp=13572468", sr_rdata);
            errs = errs + 1;
        end
        @(posedge clk);

        if (errs == 0) begin
            $display("REGRESSION_TEST_SUCCESS reset_combinations (6/6 cold/warm/inflight/mid-init/xprop cases passed)");
        end else begin
            $display("REGRESSION_TEST_FAIL reset_combinations errs=%0d", errs);
            $fatal(1, "reset_combinations failed");
        end
        $finish;
    end
endmodule
