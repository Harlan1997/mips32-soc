`timescale 1ns/1ps
`include "soc_config.vh"

// Helper AXI4 responder for exercising axi_crossbar & soc_fabric
module axi_cov_slv #(
    parameter integer IDW = 4,
    parameter integer AW  = 32,
    parameter integer DW  = 32
) (
    input  wire           clk,
    input  wire           rst_n,
    input  wire           hold_awready,
    input  wire           hold_wready,
    input  wire           hold_bvalid,
    input  wire           hold_arready,
    input  wire           hold_rvalid,
    input  wire [1:0]     inject_bresp,
    input  wire [1:0]     inject_rresp,
    input  wire           use_pat_rdata,
    input  wire [DW-1:0]  pat_rdata,

    input  wire [IDW-1:0] awid,
    input  wire [AW-1:0]  awaddr,
    input  wire [7:0]     awlen,
    input  wire [2:0]     awsize,
    input  wire [1:0]     awburst,
    input  wire           awvalid,
    output wire           awready,

    input  wire [DW-1:0]  wdata,
    input  wire [3:0]     wstrb,
    input  wire           wlast,
    input  wire           wvalid,
    output wire           wready,

    output reg  [IDW-1:0] bid,
    output reg  [1:0]     bresp,
    output reg            bvalid,
    input  wire           bready,

    input  wire [IDW-1:0] arid,
    input  wire [AW-1:0]  araddr,
    input  wire [7:0]     arlen,
    input  wire [2:0]     arsize,
    input  wire [1:0]     arburst,
    input  wire           arvalid,
    output wire           arready,

    output reg  [IDW-1:0] rid,
    output reg  [DW-1:0]  rdata,
    output reg  [1:0]     rresp,
    output reg            rlast,
    output reg            rvalid,
    input  wire           rready
);
    reg [31:0] mem [0:255];

    // Write queues (depth 8)
    reg [IDW-1:0] wq_id [0:7];
    reg [AW-1:0]  wq_addr [0:7];
    reg [7:0]     wq_len [0:7];
    reg [2:0]     w_head, w_wptr, w_cnt, w_bcnt;
    reg [7:0]     w_beat;
    reg           w_have_aw;

    reg [IDW-1:0] bq_id [0:7];
    reg [1:0]     bq_resp [0:7];
    reg [2:0]     b_head, b_tail, b_cnt;

    // Read queues (depth 8)
    reg [IDW-1:0] rq_id [0:7];
    reg [AW-1:0]  rq_addr [0:7];
    reg [7:0]     rq_len [0:7];
    reg [1:0]     rq_resp [0:7];
    reg [2:0]     r_head, r_tail, r_cnt;
    reg [7:0]     r_beat;

    wire [IDW-1:0] sink_unused = awsize[0] ^ awburst[0] ^ arsize[0] ^ arburst[0] ^ (|wstrb);

    assign awready = !hold_awready && (w_cnt < 3'd6);
    assign wready  = !hold_wready && w_have_aw && (b_cnt < 3'd6);
    assign arready = !hold_arready && (r_cnt < 3'd6);

    integer idx;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (idx = 0; idx < 256; idx = idx + 1) mem[idx] <= 32'hA5A5_0000 ^ idx;
            w_head <= 0; w_wptr <= 0; w_cnt <= 0; w_bcnt <= 0; w_beat <= 0; w_have_aw <= 0;
            b_head <= 0; b_tail <= 0; b_cnt <= 0;
            r_head <= 0; r_tail <= 0; r_cnt <= 0; r_beat <= 0;
            bvalid <= 0; bid <= 0; bresp <= 0;
            rvalid <= 0; rid <= 0; rdata <= 0; rresp <= 0; rlast <= 0;
        end else begin
            // Capture AW
            if (awvalid && awready) begin
                wq_id[w_wptr]   <= awid;
                wq_addr[w_wptr] <= awaddr;
                wq_len[w_wptr]  <= awlen;
                w_wptr <= w_wptr + 3'd1;
                w_cnt  <= w_cnt + 3'd1;
                if (!w_have_aw) begin
                    w_have_aw <= 1'b1;
                    w_beat    <= 8'd0;
                end
            end

            // Capture W beats & Drive B (conflict-free b_cnt update)
            begin : blk_wb
                reg w_fin, b_pop;
                w_fin = (wvalid && wready && (wlast || (w_beat == wq_len[w_head])));
                b_pop = (bvalid && bready);

                if (wvalid && wready) begin
                    mem[(wq_addr[w_head][9:2] + w_beat) & 8'hFF] <= wdata;
                    if (w_fin) begin
                        bq_id[b_tail]   <= wq_id[w_head];
                        bq_resp[b_tail] <= inject_bresp;
                        b_tail <= b_tail + 3'd1;
                        w_head <= w_head + 3'd1;
                        w_beat <= 8'd0;
                        if (!(awvalid && awready)) begin
                            w_cnt <= w_cnt - 3'd1;
                            w_have_aw <= (w_cnt > 3'd1);
                        end else begin
                            w_have_aw <= 1'b1;
                        end
                    end else begin
                        w_beat <= w_beat + 8'd1;
                    end
                end else if (!w_have_aw && (w_cnt != 0)) begin
                    w_have_aw <= 1'b1;
                    w_beat <= 8'd0;
                end

                if (b_pop) begin
                    bvalid <= 1'b0;
                    b_head <= b_head + 3'd1;
                end else if (!bvalid && (b_cnt > 0) && !hold_bvalid) begin
                    bvalid <= 1'b1;
                    bid    <= bq_id[b_head];
                    bresp  <= bq_resp[b_head];
                end

                b_cnt <= b_cnt + (w_fin ? 3'd1 : 3'd0) - (b_pop ? 3'd1 : 3'd0);
            end

            // Capture AR
            if (arvalid && arready) begin
                rq_id[r_tail]   <= arid;
                rq_addr[r_tail] <= araddr;
                rq_len[r_tail]  <= arlen;
                rq_resp[r_tail] <= inject_rresp;
                r_tail <= r_tail + 3'd1;
                r_cnt  <= r_cnt + 3'd1;
            end

            // Drive R
            if (rvalid && rready) begin
                if (rlast) begin
                    rvalid <= 1'b0;
                    rlast  <= 1'b0;
                    r_head <= r_head + 3'd1;
                    r_cnt  <= (arvalid && arready) ? r_cnt : (r_cnt - 3'd1);
                    r_beat <= 8'd0;
                end else begin
                    r_beat <= r_beat + 8'd1;
                    rlast  <= ((r_beat + 8'd1) == rq_len[r_head]);
                    rdata  <= use_pat_rdata ? pat_rdata : mem[(rq_addr[r_head][9:2] + r_beat + 1) & 8'hFF];
                end
            end else if (!rvalid && (r_cnt > 0) && !hold_rvalid) begin
                rvalid <= 1'b1;
                rid    <= rq_id[r_head];
                rresp  <= rq_resp[r_head];
                rlast  <= (rq_len[r_head] == 8'd0);
                r_beat <= 8'd0;
                rdata  <= use_pat_rdata ? pat_rdata : mem[rq_addr[r_head][9:2]];
            end
        end
    end
endmodule

module tb_xbar_sched_brom_cov;
    localparam integer N_M = 5;
    localparam integer N_S = 5;
    localparam integer N_OT = 4;
    localparam integer IDW = 4;
    localparam integer AW  = 32;
    localparam integer DW  = 32;
    localparam integer QW  = 4;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst_n = 1'b0;
    reg [31:0] pats [0:3];
    integer p, i, j, m, s, cyc;
    integer errs = 0;

    // =========================================================================
    // 1. Standalone axi_crossbar (SERIALIZE=0 and SERIALIZE=1)
    // =========================================================================
    reg  [N_M-1:0]     xb_en;
    reg  [IDW-1:0]     xb_awid [0:N_M-1], xb_arid [0:N_M-1];
    reg  [AW-1:0]      xb_awaddr [0:N_M-1], xb_araddr [0:N_M-1];
    reg  [7:0]         xb_awlen [0:N_M-1], xb_arlen [0:N_M-1];
    reg  [2:0]         xb_awsize [0:N_M-1], xb_arsize [0:N_M-1];
    reg  [1:0]         xb_awburst [0:N_M-1], xb_arburst [0:N_M-1];
    reg  [1:0]         xb_awlock [0:N_M-1], xb_arlock [0:N_M-1];
    reg  [3:0]         xb_awcache [0:N_M-1], xb_arcache [0:N_M-1];
    reg  [2:0]         xb_awprot [0:N_M-1], xb_arprot [0:N_M-1];
    reg  [QW-1:0]      xb_awqos [0:N_M-1], xb_arqos [0:N_M-1];
    reg  [N_M-1:0]     xb_awvalid, xb_wlast, xb_wvalid, xb_bready, xb_arvalid, xb_rready;
    reg  [DW-1:0]      xb_wdata [0:N_M-1];
    reg  [3:0]         xb_wstrb [0:N_M-1];

    wire [N_M*IDW-1:0] xbm_awid, xbm_arid;
    wire [N_M*AW-1:0]  xbm_awaddr, xbm_araddr;
    wire [N_M*8-1:0]   xbm_awlen, xbm_arlen;
    wire [N_M*3-1:0]   xbm_awsize, xbm_arsize, xbm_awprot, xbm_arprot;
    wire [N_M*2-1:0]   xbm_awburst, xbm_arburst, xbm_awlock, xbm_arlock;
    wire [N_M*4-1:0]   xbm_awcache, xbm_arcache, xbm_wstrb;
    wire [N_M*QW-1:0]  xbm_awqos, xbm_arqos;
    wire [N_M*DW-1:0]  xbm_wdata;

    genvar gm;
    generate for (gm = 0; gm < N_M; gm = gm + 1) begin : g_xbm_pack
        assign xbm_awid[gm*IDW+:IDW]     = xb_awid[gm];
        assign xbm_awaddr[gm*AW+:AW]     = xb_awaddr[gm];
        assign xbm_awlen[gm*8+:8]        = xb_awlen[gm];
        assign xbm_awsize[gm*3+:3]       = xb_awsize[gm];
        assign xbm_awburst[gm*2+:2]      = xb_awburst[gm];
        assign xbm_awlock[gm*2+:2]       = xb_awlock[gm];
        assign xbm_awcache[gm*4+:4]      = xb_awcache[gm];
        assign xbm_awprot[gm*3+:3]       = xb_awprot[gm];
        assign xbm_awqos[gm*QW+:QW]      = xb_awqos[gm];
        assign xbm_wdata[gm*DW+:DW]      = xb_wdata[gm];
        assign xbm_wstrb[gm*4+:4]        = xb_wstrb[gm];
        assign xbm_arid[gm*IDW+:IDW]     = xb_arid[gm];
        assign xbm_araddr[gm*AW+:AW]     = xb_araddr[gm];
        assign xbm_arlen[gm*8+:8]        = xb_arlen[gm];
        assign xbm_arsize[gm*3+:3]       = xb_arsize[gm];
        assign xbm_arburst[gm*2+:2]      = xb_arburst[gm];
        assign xbm_arlock[gm*2+:2]       = xb_arlock[gm];
        assign xbm_arcache[gm*4+:4]      = xb_arcache[gm];
        assign xbm_arprot[gm*3+:3]       = xb_arprot[gm];
        assign xbm_arqos[gm*QW+:QW]      = xb_arqos[gm];
    end endgenerate

    // Crossbar 0 outputs & slaves
    wire [N_M-1:0]     xb0_awready, xb0_wready, xb0_bvalid, xb0_arready, xb0_rlast, xb0_rvalid;
    wire [N_M*IDW-1:0] xb0_bid, xb0_rid;
    wire [N_M*2-1:0]   xb0_bresp, xb0_rresp;
    wire [N_M*DW-1:0]  xb0_rdata;
    wire [N_S*IDW-1:0] xs0_awid, xs0_arid, xs0_bid, xs0_rid;
    wire [N_S*AW-1:0]  xs0_awaddr, xs0_araddr;
    wire [N_S*8-1:0]   xs0_awlen, xs0_arlen;
    wire [N_S*3-1:0]   xs0_awsize, xs0_arsize, xs0_awprot, xs0_arprot;
    wire [N_S*2-1:0]   xs0_awburst, xs0_arburst, xs0_awlock, xs0_arlock, xs0_bresp, xs0_rresp;
    wire [N_S*4-1:0]   xs0_awcache, xs0_arcache, xs0_wstrb;
    wire [N_S*DW-1:0]  xs0_wdata, xs0_rdata;
    wire [N_S-1:0]     xs0_awvalid, xs0_awready, xs0_wlast, xs0_wvalid, xs0_wready;
    wire [N_S-1:0]     xs0_bvalid, xs0_bready, xs0_arvalid, xs0_arready, xs0_rlast, xs0_rvalid, xs0_rready;

    reg [N_S-1:0] slv0_hold_awr, slv0_hold_wr, slv0_hold_bv, slv0_hold_arr, slv0_hold_rv;
    reg [1:0]     slv0_inj_bresp [0:N_S-1], slv0_inj_rresp [0:N_S-1];
    reg           slv0_use_pat;
    reg [31:0]    slv0_pat_rdata;

    axi_crossbar #(.N_M(N_M), .N_S(N_S), .N_OT(N_OT), .SERIALIZE_W_PER_MASTER(0)) u_xbar0 (
        .clk(clk), .rst_n(rst_n), .m_enable(xb_en),
        .m_awid(xbm_awid), .m_awaddr(xbm_awaddr), .m_awlen(xbm_awlen), .m_awsize(xbm_awsize),
        .m_awburst(xbm_awburst), .m_awlock(xbm_awlock), .m_awcache(xbm_awcache), .m_awprot(xbm_awprot),
        .m_awqos(xbm_awqos), .m_awvalid(xb_awvalid), .m_awready(xb0_awready),
        .m_wdata(xbm_wdata), .m_wstrb(xbm_wstrb), .m_wlast(xb_wlast), .m_wvalid(xb_wvalid), .m_wready(xb0_wready),
        .m_bid(xb0_bid), .m_bresp(xb0_bresp), .m_bvalid(xb0_bvalid), .m_bready(xb_bready),
        .m_arid(xbm_arid), .m_araddr(xbm_araddr), .m_arlen(xbm_arlen), .m_arsize(xbm_arsize),
        .m_arburst(xbm_arburst), .m_arlock(xbm_arlock), .m_arcache(xbm_arcache), .m_arprot(xbm_arprot),
        .m_arqos(xbm_arqos), .m_arvalid(xb_arvalid), .m_arready(xb0_arready),
        .m_rid(xb0_rid), .m_rdata(xb0_rdata), .m_rresp(xb0_rresp), .m_rlast(xb0_rlast),
        .m_rvalid(xb0_rvalid), .m_rready(xb_rready),
        .s_awid(xs0_awid), .s_awaddr(xs0_awaddr), .s_awlen(xs0_awlen), .s_awsize(xs0_awsize),
        .s_awburst(xs0_awburst), .s_awlock(xs0_awlock), .s_awcache(xs0_awcache), .s_awprot(xs0_awprot),
        .s_awvalid(xs0_awvalid), .s_awready(xs0_awready),
        .s_wdata(xs0_wdata), .s_wstrb(xs0_wstrb), .s_wlast(xs0_wlast), .s_wvalid(xs0_wvalid), .s_wready(xs0_wready),
        .s_bid(xs0_bid), .s_bresp(xs0_bresp), .s_bvalid(xs0_bvalid), .s_bready(xs0_bready),
        .s_arid(xs0_arid), .s_araddr(xs0_araddr), .s_arlen(xs0_arlen), .s_arsize(xs0_arsize),
        .s_arburst(xs0_arburst), .s_arlock(xs0_arlock), .s_arcache(xs0_arcache), .s_arprot(xs0_arprot),
        .s_arvalid(xs0_arvalid), .s_arready(xs0_arready),
        .s_rid(xs0_rid), .s_rdata(xs0_rdata), .s_rresp(xs0_rresp), .s_rlast(xs0_rlast),
        .s_rvalid(xs0_rvalid), .s_rready(xs0_rready)
    );

    genvar gs;
    generate for (gs = 0; gs < N_S; gs = gs + 1) begin : g_xs0_slv
        axi_cov_slv #(.IDW(IDW), .AW(AW), .DW(DW)) u_slv0 (
            .clk(clk), .rst_n(rst_n),
            .hold_awready(slv0_hold_awr[gs]), .hold_wready(slv0_hold_wr[gs]),
            .hold_bvalid(slv0_hold_bv[gs]),  .hold_arready(slv0_hold_arr[gs]),
            .hold_rvalid(slv0_hold_rv[gs]),
            .inject_bresp(slv0_inj_bresp[gs]), .inject_rresp(slv0_inj_rresp[gs]),
            .use_pat_rdata(slv0_use_pat), .pat_rdata(slv0_pat_rdata),
            .awid(xs0_awid[gs*IDW+:IDW]), .awaddr(xs0_awaddr[gs*AW+:AW]), .awlen(xs0_awlen[gs*8+:8]),
            .awsize(xs0_awsize[gs*3+:3]), .awburst(xs0_awburst[gs*2+:2]),
            .awvalid(xs0_awvalid[gs]), .awready(xs0_awready[gs]),
            .wdata(xs0_wdata[gs*DW+:DW]), .wstrb(xs0_wstrb[gs*4+:4]), .wlast(xs0_wlast[gs]),
            .wvalid(xs0_wvalid[gs]), .wready(xs0_wready[gs]),
            .bid(xs0_bid[gs*IDW+:IDW]), .bresp(xs0_bresp[gs*2+:2]), .bvalid(xs0_bvalid[gs]), .bready(xs0_bready[gs]),
            .arid(xs0_arid[gs*IDW+:IDW]), .araddr(xs0_araddr[gs*AW+:AW]), .arlen(xs0_arlen[gs*8+:8]),
            .arsize(xs0_arsize[gs*3+:3]), .arburst(xs0_arburst[gs*2+:2]),
            .arvalid(xs0_arvalid[gs]), .arready(xs0_arready[gs]),
            .rid(xs0_rid[gs*IDW+:IDW]), .rdata(xs0_rdata[gs*DW+:DW]), .rresp(xs0_rresp[gs*2+:2]),
            .rlast(xs0_rlast[gs]), .rvalid(xs0_rvalid[gs]), .rready(xs0_rready[gs])
        );
    end endgenerate

    // Crossbar 1 (SERIALIZE_W_PER_MASTER=1) driven simultaneously on separate slave bank
    reg  [N_M-1:0]     xb1_awvalid, xb1_wlast, xb1_wvalid, xb1_bready, xb1_arvalid, xb1_rready;
    wire [N_M-1:0]     xb1_awready, xb1_wready, xb1_bvalid, xb1_arready, xb1_rlast, xb1_rvalid;
    wire [N_M*IDW-1:0] xb1_bid, xb1_rid;
    wire [N_M*2-1:0]   xb1_bresp, xb1_rresp;
    wire [N_M*DW-1:0]  xb1_rdata;
    wire [N_S*IDW-1:0] xs1_awid, xs1_arid, xs1_bid, xs1_rid;
    wire [N_S*AW-1:0]  xs1_awaddr, xs1_araddr;
    wire [N_S*8-1:0]   xs1_awlen, xs1_arlen;
    wire [N_S*3-1:0]   xs1_awsize, xs1_arsize, xs1_awprot, xs1_arprot;
    wire [N_S*2-1:0]   xs1_awburst, xs1_arburst, xs1_awlock, xs1_arlock, xs1_bresp, xs1_rresp;
    wire [N_S*4-1:0]   xs1_awcache, xs1_arcache, xs1_wstrb;
    wire [N_S*DW-1:0]  xs1_wdata, xs1_rdata;
    wire [N_S-1:0]     xs1_awvalid, xs1_awready, xs1_wlast, xs1_wvalid, xs1_wready;
    wire [N_S-1:0]     xs1_bvalid, xs1_bready, xs1_arvalid, xs1_arready, xs1_rlast, xs1_rvalid, xs1_rready;

    axi_crossbar #(.N_M(N_M), .N_S(N_S), .N_OT(N_OT), .SERIALIZE_W_PER_MASTER(1)) u_xbar1 (
        .clk(clk), .rst_n(rst_n), .m_enable(xb_en),
        .m_awid(xbm_awid), .m_awaddr(xbm_awaddr), .m_awlen(xbm_awlen), .m_awsize(xbm_awsize),
        .m_awburst(xbm_awburst), .m_awlock(xbm_awlock), .m_awcache(xbm_awcache), .m_awprot(xbm_awprot),
        .m_awqos(xbm_awqos), .m_awvalid(xb1_awvalid), .m_awready(xb1_awready),
        .m_wdata(xbm_wdata), .m_wstrb(xbm_wstrb), .m_wlast(xb1_wlast), .m_wvalid(xb1_wvalid), .m_wready(xb1_wready),
        .m_bid(xb1_bid), .m_bresp(xb1_bresp), .m_bvalid(xb1_bvalid), .m_bready(xb1_bready),
        .m_arid(xbm_arid), .m_araddr(xbm_araddr), .m_arlen(xbm_arlen), .m_arsize(xbm_arsize),
        .m_arburst(xbm_arburst), .m_arlock(xbm_arlock), .m_arcache(xbm_arcache), .m_arprot(xbm_arprot),
        .m_arqos(xbm_arqos), .m_arvalid(xb1_arvalid), .m_arready(xb1_arready),
        .m_rid(xb1_rid), .m_rdata(xb1_rdata), .m_rresp(xb1_rresp), .m_rlast(xb1_rlast),
        .m_rvalid(xb1_rvalid), .m_rready(xb1_rready),
        .s_awid(xs1_awid), .s_awaddr(xs1_awaddr), .s_awlen(xs1_awlen), .s_awsize(xs1_awsize),
        .s_awburst(xs1_awburst), .s_awlock(xs1_awlock), .s_awcache(xs1_awcache), .s_awprot(xs1_awprot),
        .s_awvalid(xs1_awvalid), .s_awready(xs1_awready),
        .s_wdata(xs1_wdata), .s_wstrb(xs1_wstrb), .s_wlast(xs1_wlast), .s_wvalid(xs1_wvalid), .s_wready(xs1_wready),
        .s_bid(xs1_bid), .s_bresp(xs1_bresp), .s_bvalid(xs1_bvalid), .s_bready(xs1_bready),
        .s_arid(xs1_arid), .s_araddr(xs1_araddr), .s_arlen(xs1_arlen), .s_arsize(xs1_arsize),
        .s_arburst(xs1_arburst), .s_arlock(xs1_arlock), .s_arcache(xs1_arcache), .s_arprot(xs1_arprot),
        .s_arvalid(xs1_arvalid), .s_arready(xs1_arready),
        .s_rid(xs1_rid), .s_rdata(xs1_rdata), .s_rresp(xs1_rresp), .s_rlast(xs1_rlast),
        .s_rvalid(xs1_rvalid), .s_rready(xs1_rready)
    );

    generate for (gs = 0; gs < N_S; gs = gs + 1) begin : g_xs1_slv
        axi_cov_slv #(.IDW(IDW), .AW(AW), .DW(DW)) u_slv1 (
            .clk(clk), .rst_n(rst_n),
            .hold_awready(1'b0), .hold_wready(1'b0), .hold_bvalid(1'b0), .hold_arready(1'b0), .hold_rvalid(1'b0),
            .inject_bresp(2'b00), .inject_rresp(2'b00),
            .use_pat_rdata(slv0_use_pat), .pat_rdata(slv0_pat_rdata),
            .awid(xs1_awid[gs*IDW+:IDW]), .awaddr(xs1_awaddr[gs*AW+:AW]), .awlen(xs1_awlen[gs*8+:8]),
            .awsize(xs1_awsize[gs*3+:3]), .awburst(xs1_awburst[gs*2+:2]),
            .awvalid(xs1_awvalid[gs]), .awready(xs1_awready[gs]),
            .wdata(xs1_wdata[gs*DW+:DW]), .wstrb(xs1_wstrb[gs*4+:4]), .wlast(xs1_wlast[gs]),
            .wvalid(xs1_wvalid[gs]), .wready(xs1_wready[gs]),
            .bid(xs1_bid[gs*IDW+:IDW]), .bresp(xs1_bresp[gs*2+:2]), .bvalid(xs1_bvalid[gs]), .bready(xs1_bready[gs]),
            .arid(xs1_arid[gs*IDW+:IDW]), .araddr(xs1_araddr[gs*AW+:AW]), .arlen(xs1_arlen[gs*8+:8]),
            .arsize(xs1_arsize[gs*3+:3]), .arburst(xs1_arburst[gs*2+:2]),
            .arvalid(xs1_arvalid[gs]), .arready(xs1_arready[gs]),
            .rid(xs1_rid[gs*IDW+:IDW]), .rdata(xs1_rdata[gs*DW+:DW]), .rresp(xs1_rresp[gs*2+:2]),
            .rlast(xs1_rlast[gs]), .rvalid(xs1_rvalid[gs]), .rready(xs1_rready[gs])
        );
    end endgenerate

    // =========================================================================
    // 2. soc_fabric (ENABLE_EXT_AXI_MASTER=1/SERIALIZE=1 AND 0/0)
    // =========================================================================
    reg  [3:0]  f_m0_arid = 0; reg [31:0] f_m0_araddr = 0; reg [7:0] f_m0_arlen = 0;
    reg  [2:0]  f_m0_arsize = 2; reg [1:0] f_m0_arburst = 1, f_m0_arlock = 0;
    reg  [3:0]  f_m0_arcache = 0; reg [2:0] f_m0_arprot = 0;
    reg         f_m0_arvalid = 0, f_m0_rready = 1;
    wire        f_m0_arready, f_m0_rlast, f_m0_rvalid;
    wire [3:0]  f_m0_rid; wire [31:0] f_m0_rdata; wire [1:0] f_m0_rresp;

    // Masters 1..4 on soc_fabric share driven inputs per slot (m1, m2, jtag, ext)
    reg  [3:0]  f_awid[1:4], f_arid[1:4], f_wstrb[1:4], f_awcache[1:4], f_arcache[1:4];
    reg  [31:0] f_awaddr[1:4], f_wdata[1:4], f_araddr[1:4];
    reg  [7:0]  f_awlen[1:4], f_arlen[1:4];
    reg  [2:0]  f_awsize[1:4], f_arsize[1:4], f_awprot[1:4], f_arprot[1:4];
    reg  [1:0]  f_awburst[1:4], f_arburst[1:4], f_awlock[1:4], f_arlock[1:4];
    reg         f_awvalid[1:4], f_wlast[1:4], f_wvalid[1:4], f_bready[1:4], f_arvalid[1:4], f_rready[1:4];
    wire        f_awready[1:4], f_wready[1:4], f_bvalid[1:4], f_arready[1:4], f_rlast[1:4], f_rvalid[1:4];
    wire [3:0]  f_bid[1:4], f_rid[1:4];
    wire [1:0]  f_bresp[1:4], f_rresp[1:4];
    wire [31:0] f_rdata[1:4];

    wire [3:0]  fs_awid[0:4], fs_bid[0:4], fs_arid[0:4], fs_rid[0:4], fs_wstrb[0:4], fs_awcache[0:4], fs_arcache[0:4];
    wire [31:0] fs_awaddr[0:4], fs_wdata[0:4], fs_araddr[0:4], fs_rdata[0:4];
    wire [7:0]  fs_awlen[0:4], fs_arlen[0:4];
    wire [2:0]  fs_awsize[0:4], fs_arsize[0:4], fs_awprot[0:4], fs_arprot[0:4];
    wire [1:0]  fs_awburst[0:4], fs_arburst[0:4], fs_awlock[0:4], fs_arlock[0:4], fs_bresp[0:4], fs_rresp[0:4];
    wire        fs_awvalid[0:4], fs_awready[0:4], fs_wlast[0:4], fs_wvalid[0:4], fs_wready[0:4];
    wire        fs_bvalid[0:4], fs_bready[0:4], fs_arvalid[0:4], fs_arready[0:4], fs_rlast[0:4], fs_rvalid[0:4], fs_rready[0:4];

    soc_fabric #(.ENABLE_EXT_AXI_MASTER(1'b1), .ENABLE_SOC_W_SERIALIZE(1'b1)) u_fab_ext (
        .clk(clk), .rst_n(rst_n),
        .m0_arid(f_m0_arid), .m0_araddr(f_m0_araddr), .m0_arlen(f_m0_arlen), .m0_arsize(f_m0_arsize),
        .m0_arburst(f_m0_arburst), .m0_arlock(f_m0_arlock), .m0_arcache(f_m0_arcache), .m0_arprot(f_m0_arprot),
        .m0_arvalid(f_m0_arvalid), .m0_rready(f_m0_rready), .m0_arready(f_m0_arready),
        .m0_rid(f_m0_rid), .m0_rdata(f_m0_rdata), .m0_rresp(f_m0_rresp), .m0_rlast(f_m0_rlast), .m0_rvalid(f_m0_rvalid),
        .m1_awid(f_awid[1]), .m1_awaddr(f_awaddr[1]), .m1_awlen(f_awlen[1]), .m1_awsize(f_awsize[1]),
        .m1_awburst(f_awburst[1]), .m1_awlock(f_awlock[1]), .m1_awcache(f_awcache[1]), .m1_awprot(f_awprot[1]), .m1_awvalid(f_awvalid[1]),
        .m1_wdata(f_wdata[1]), .m1_wstrb(f_wstrb[1]), .m1_wlast(f_wlast[1]), .m1_wvalid(f_wvalid[1]), .m1_bready(f_bready[1]),
        .m1_arid(f_arid[1]), .m1_araddr(f_araddr[1]), .m1_arlen(f_arlen[1]), .m1_arsize(f_arsize[1]),
        .m1_arburst(f_arburst[1]), .m1_arlock(f_arlock[1]), .m1_arcache(f_arcache[1]), .m1_arprot(f_arprot[1]), .m1_arvalid(f_arvalid[1]), .m1_rready(f_rready[1]),
        .m1_awready(f_awready[1]), .m1_wready(f_wready[1]), .m1_bid(f_bid[1]), .m1_bresp(f_bresp[1]), .m1_bvalid(f_bvalid[1]),
        .m1_arready(f_arready[1]), .m1_rid(f_rid[1]), .m1_rdata(f_rdata[1]), .m1_rresp(f_rresp[1]), .m1_rlast(f_rlast[1]), .m1_rvalid(f_rvalid[1]),
        .m2_awid(f_awid[2]), .m2_awaddr(f_awaddr[2]), .m2_awlen(f_awlen[2]), .m2_awsize(f_awsize[2]),
        .m2_awburst(f_awburst[2]), .m2_awlock(f_awlock[2]), .m2_awcache(f_awcache[2]), .m2_awprot(f_awprot[2]), .m2_awvalid(f_awvalid[2]),
        .m2_wdata(f_wdata[2]), .m2_wstrb(f_wstrb[2]), .m2_wlast(f_wlast[2]), .m2_wvalid(f_wvalid[2]), .m2_bready(f_bready[2]),
        .m2_arid(f_arid[2]), .m2_araddr(f_araddr[2]), .m2_arlen(f_arlen[2]), .m2_arsize(f_arsize[2]),
        .m2_arburst(f_arburst[2]), .m2_arlock(f_arlock[2]), .m2_arcache(f_arcache[2]), .m2_arprot(f_arprot[2]), .m2_arvalid(f_arvalid[2]), .m2_rready(f_rready[2]),
        .m2_awready(f_awready[2]), .m2_wready(f_wready[2]), .m2_bid(f_bid[2]), .m2_bresp(f_bresp[2]), .m2_bvalid(f_bvalid[2]),
        .m2_arready(f_arready[2]), .m2_rid(f_rid[2]), .m2_rdata(f_rdata[2]), .m2_rresp(f_rresp[2]), .m2_rlast(f_rlast[2]), .m2_rvalid(f_rvalid[2]),
        .jtag_awid(f_awid[3]), .jtag_awaddr(f_awaddr[3]), .jtag_awlen(f_awlen[3]), .jtag_awsize(f_awsize[3]),
        .jtag_awburst(f_awburst[3]), .jtag_awlock(f_awlock[3]), .jtag_awcache(f_awcache[3]), .jtag_awprot(f_awprot[3]), .jtag_awvalid(f_awvalid[3]),
        .jtag_wdata(f_wdata[3]), .jtag_wstrb(f_wstrb[3]), .jtag_wlast(f_wlast[3]), .jtag_wvalid(f_wvalid[3]), .jtag_bready(f_bready[3]),
        .jtag_arid(f_arid[3]), .jtag_araddr(f_araddr[3]), .jtag_arlen(f_arlen[3]), .jtag_arsize(f_arsize[3]),
        .jtag_arburst(f_arburst[3]), .jtag_arlock(f_arlock[3]), .jtag_arcache(f_arcache[3]), .jtag_arprot(f_arprot[3]), .jtag_arvalid(f_arvalid[3]), .jtag_rready(f_rready[3]),
        .jtag_awready(f_awready[3]), .jtag_wready(f_wready[3]), .jtag_bid(f_bid[3]), .jtag_bresp(f_bresp[3]), .jtag_bvalid(f_bvalid[3]),
        .jtag_arready(f_arready[3]), .jtag_rid(f_rid[3]), .jtag_rdata(f_rdata[3]), .jtag_rresp(f_rresp[3]), .jtag_rlast(f_rlast[3]), .jtag_rvalid(f_rvalid[3]),
        .ext_awid(f_awid[4]), .ext_awaddr(f_awaddr[4]), .ext_awlen(f_awlen[4]), .ext_awsize(f_awsize[4]),
        .ext_awburst(f_awburst[4]), .ext_awlock(f_awlock[4]), .ext_awcache(f_awcache[4]), .ext_awprot(f_awprot[4]), .ext_awvalid(f_awvalid[4]),
        .ext_wdata(f_wdata[4]), .ext_wstrb(f_wstrb[4]), .ext_wlast(f_wlast[4]), .ext_wvalid(f_wvalid[4]), .ext_bready(f_bready[4]),
        .ext_arid(f_arid[4]), .ext_araddr(f_araddr[4]), .ext_arlen(f_arlen[4]), .ext_arsize(f_arsize[4]),
        .ext_arburst(f_arburst[4]), .ext_arlock(f_arlock[4]), .ext_arcache(f_arcache[4]), .ext_arprot(f_arprot[4]), .ext_arvalid(f_arvalid[4]), .ext_rready(f_rready[4]),
        .ext_awready(f_awready[4]), .ext_wready(f_wready[4]), .ext_bid(f_bid[4]), .ext_bresp(f_bresp[4]), .ext_bvalid(f_bvalid[4]),
        .ext_arready(f_arready[4]), .ext_rid(f_rid[4]), .ext_rdata(f_rdata[4]), .ext_rresp(f_rresp[4]), .ext_rlast(f_rlast[4]), .ext_rvalid(f_rvalid[4]),
        .s0_awid(fs_awid[0]), .s0_awaddr(fs_awaddr[0]), .s0_awlen(fs_awlen[0]), .s0_awsize(fs_awsize[0]),
        .s0_awburst(fs_awburst[0]), .s0_awlock(fs_awlock[0]), .s0_awcache(fs_awcache[0]), .s0_awprot(fs_awprot[0]), .s0_awvalid(fs_awvalid[0]),
        .s0_wdata(fs_wdata[0]), .s0_wstrb(fs_wstrb[0]), .s0_wlast(fs_wlast[0]), .s0_wvalid(fs_wvalid[0]), .s0_bready(fs_bready[0]),
        .s0_arid(fs_arid[0]), .s0_araddr(fs_araddr[0]), .s0_arlen(fs_arlen[0]), .s0_arsize(fs_arsize[0]),
        .s0_arburst(fs_arburst[0]), .s0_arlock(fs_arlock[0]), .s0_arcache(fs_arcache[0]), .s0_arprot(fs_arprot[0]), .s0_arvalid(fs_arvalid[0]), .s0_rready(fs_rready[0]),
        .s0_awready(fs_awready[0]), .s0_wready(fs_wready[0]), .s0_bid(fs_bid[0]), .s0_bresp(fs_bresp[0]), .s0_bvalid(fs_bvalid[0]),
        .s0_arready(fs_arready[0]), .s0_rid(fs_rid[0]), .s0_rdata(fs_rdata[0]), .s0_rresp(fs_rresp[0]), .s0_rlast(fs_rlast[0]), .s0_rvalid(fs_rvalid[0]),
        .s1_awid(fs_awid[1]), .s1_awaddr(fs_awaddr[1]), .s1_awlen(fs_awlen[1]), .s1_awsize(fs_awsize[1]),
        .s1_awburst(fs_awburst[1]), .s1_awlock(fs_awlock[1]), .s1_awcache(fs_awcache[1]), .s1_awprot(fs_awprot[1]), .s1_awvalid(fs_awvalid[1]),
        .s1_wdata(fs_wdata[1]), .s1_wstrb(fs_wstrb[1]), .s1_wlast(fs_wlast[1]), .s1_wvalid(fs_wvalid[1]), .s1_bready(fs_bready[1]),
        .s1_arid(fs_arid[1]), .s1_araddr(fs_araddr[1]), .s1_arlen(fs_arlen[1]), .s1_arsize(fs_arsize[1]),
        .s1_arburst(fs_arburst[1]), .s1_arlock(fs_arlock[1]), .s1_arcache(fs_arcache[1]), .s1_arprot(fs_arprot[1]), .s1_arvalid(fs_arvalid[1]), .s1_rready(fs_rready[1]),
        .s1_awready(fs_awready[1]), .s1_wready(fs_wready[1]), .s1_bid(fs_bid[1]), .s1_bresp(fs_bresp[1]), .s1_bvalid(fs_bvalid[1]),
        .s1_arready(fs_arready[1]), .s1_rid(fs_rid[1]), .s1_rdata(fs_rdata[1]), .s1_rresp(fs_rresp[1]), .s1_rlast(fs_rlast[1]), .s1_rvalid(fs_rvalid[1]),
        .s2_awid(fs_awid[2]), .s2_awaddr(fs_awaddr[2]), .s2_awlen(fs_awlen[2]), .s2_awsize(fs_awsize[2]),
        .s2_awburst(fs_awburst[2]), .s2_awlock(fs_awlock[2]), .s2_awcache(fs_awcache[2]), .s2_awprot(fs_awprot[2]), .s2_awvalid(fs_awvalid[2]),
        .s2_wdata(fs_wdata[2]), .s2_wstrb(fs_wstrb[2]), .s2_wlast(fs_wlast[2]), .s2_wvalid(fs_wvalid[2]), .s2_bready(fs_bready[2]),
        .s2_arid(fs_arid[2]), .s2_araddr(fs_araddr[2]), .s2_arlen(fs_arlen[2]), .s2_arsize(fs_arsize[2]),
        .s2_arburst(fs_arburst[2]), .s2_arlock(fs_arlock[2]), .s2_arcache(fs_arcache[2]), .s2_arprot(fs_arprot[2]), .s2_arvalid(fs_arvalid[2]), .s2_rready(fs_rready[2]),
        .s2_awready(fs_awready[2]), .s2_wready(fs_wready[2]), .s2_bid(fs_bid[2]), .s2_bresp(fs_bresp[2]), .s2_bvalid(fs_bvalid[2]),
        .s2_arready(fs_arready[2]), .s2_rid(fs_rid[2]), .s2_rdata(fs_rdata[2]), .s2_rresp(fs_rresp[2]), .s2_rlast(fs_rlast[2]), .s2_rvalid(fs_rvalid[2]),
        .s3_awid(fs_awid[3]), .s3_awaddr(fs_awaddr[3]), .s3_awlen(fs_awlen[3]), .s3_awsize(fs_awsize[3]),
        .s3_awburst(fs_awburst[3]), .s3_awlock(fs_awlock[3]), .s3_awcache(fs_awcache[3]), .s3_awprot(fs_awprot[3]), .s3_awvalid(fs_awvalid[3]),
        .s3_wdata(fs_wdata[3]), .s3_wstrb(fs_wstrb[3]), .s3_wlast(fs_wlast[3]), .s3_wvalid(fs_wvalid[3]), .s3_bready(fs_bready[3]),
        .s3_arid(fs_arid[3]), .s3_araddr(fs_araddr[3]), .s3_arlen(fs_arlen[3]), .s3_arsize(fs_arsize[3]),
        .s3_arburst(fs_arburst[3]), .s3_arlock(fs_arlock[3]), .s3_arcache(fs_arcache[3]), .s3_arprot(fs_arprot[3]), .s3_arvalid(fs_arvalid[3]), .s3_rready(fs_rready[3]),
        .s3_awready(fs_awready[3]), .s3_wready(fs_wready[3]), .s3_bid(fs_bid[3]), .s3_bresp(fs_bresp[3]), .s3_bvalid(fs_bvalid[3]),
        .s3_arready(fs_arready[3]), .s3_rid(fs_rid[3]), .s3_rdata(fs_rdata[3]), .s3_rresp(fs_rresp[3]), .s3_rlast(fs_rlast[3]), .s3_rvalid(fs_rvalid[3]),
        .s4_awid(fs_awid[4]), .s4_awaddr(fs_awaddr[4]), .s4_awlen(fs_awlen[4]), .s4_awsize(fs_awsize[4]),
        .s4_awburst(fs_awburst[4]), .s4_awlock(fs_awlock[4]), .s4_awcache(fs_awcache[4]), .s4_awprot(fs_awprot[4]), .s4_awvalid(fs_awvalid[4]),
        .s4_wdata(fs_wdata[4]), .s4_wstrb(fs_wstrb[4]), .s4_wlast(fs_wlast[4]), .s4_wvalid(fs_wvalid[4]), .s4_bready(fs_bready[4]),
        .s4_arid(fs_arid[4]), .s4_araddr(fs_araddr[4]), .s4_arlen(fs_arlen[4]), .s4_arsize(fs_arsize[4]),
        .s4_arburst(fs_arburst[4]), .s4_arlock(fs_arlock[4]), .s4_arcache(fs_arcache[4]), .s4_arprot(fs_arprot[4]), .s4_arvalid(fs_arvalid[4]), .s4_rready(fs_rready[4]),
        .s4_awready(fs_awready[4]), .s4_wready(fs_wready[4]), .s4_bid(fs_bid[4]), .s4_bresp(fs_bresp[4]), .s4_bvalid(fs_bvalid[4]),
        .s4_arready(fs_arready[4]), .s4_rid(fs_rid[4]), .s4_rdata(fs_rdata[4]), .s4_rresp(fs_rresp[4]), .s4_rlast(fs_rlast[4]), .s4_rvalid(fs_rvalid[4])
    );

    generate for (gs = 0; gs < N_S; gs = gs + 1) begin : g_fs_slv
        axi_cov_slv #(.IDW(4), .AW(32), .DW(32)) u_fslv (
            .clk(clk), .rst_n(rst_n),
            .hold_awready(1'b0), .hold_wready(1'b0), .hold_bvalid(1'b0), .hold_arready(1'b0), .hold_rvalid(1'b0),
            .inject_bresp(2'b00), .inject_rresp(2'b00),
            .use_pat_rdata(slv0_use_pat), .pat_rdata(slv0_pat_rdata),
            .awid(fs_awid[gs]), .awaddr(fs_awaddr[gs]), .awlen(fs_awlen[gs]), .awsize(fs_awsize[gs]), .awburst(fs_awburst[gs]),
            .awvalid(fs_awvalid[gs]), .awready(fs_awready[gs]),
            .wdata(fs_wdata[gs]), .wstrb(fs_wstrb[gs]), .wlast(fs_wlast[gs]), .wvalid(fs_wvalid[gs]), .wready(fs_wready[gs]),
            .bid(fs_bid[gs]), .bresp(fs_bresp[gs]), .bvalid(fs_bvalid[gs]), .bready(fs_bready[gs]),
            .arid(fs_arid[gs]), .araddr(fs_araddr[gs]), .arlen(fs_arlen[gs]), .arsize(fs_arsize[gs]), .arburst(fs_arburst[gs]),
            .arvalid(fs_arvalid[gs]), .arready(fs_arready[gs]),
            .rid(fs_rid[gs]), .rdata(fs_rdata[gs]), .rresp(fs_rresp[gs]), .rlast(fs_rlast[gs]), .rvalid(fs_rvalid[gs]), .rready(fs_rready[gs])
        );
    end endgenerate

    // Second soc_fabric instance with ENABLE_EXT_AXI_MASTER=0, ENABLE_SOC_W_SERIALIZE=0
    wire fn_ext_awr, fn_ext_wr, fn_ext_bv, fn_ext_arr, fn_ext_rl, fn_ext_rv;
    wire [3:0] fn_ext_bid, fn_ext_rid; wire [1:0] fn_ext_bresp, fn_ext_rresp; wire [31:0] fn_ext_rdata;
    wire [3:0] fns_awid, fns_arid, fns_wstrb, fns_awcache, fns_arcache;
    wire [31:0] fns_awaddr, fns_wdata, fns_araddr; wire [7:0] fns_awlen, fns_arlen;
    wire [2:0] fns_awsize, fns_arsize, fns_awprot, fns_arprot; wire [1:0] fns_awburst, fns_arburst, fns_awlock, fns_arlock;
    wire fns_awvalid, fns_wlast, fns_wvalid, fns_bready, fns_arvalid, fns_rready;
    wire [3:0] fns_bid, fns_rid; wire [1:0] fns_bresp, fns_rresp; wire [31:0] fns_rdata;
    wire fns_awready, fns_wready, fns_bvalid, fns_arready, fns_rlast, fns_rvalid;
    reg  fn_m1_awv = 0, fn_m1_wv = 0, fn_m1_wl = 0, fn_m1_arv = 0, fn_ext_awv = 0, fn_ext_arv = 0;

    soc_fabric #(.ENABLE_EXT_AXI_MASTER(1'b0), .ENABLE_SOC_W_SERIALIZE(1'b0)) u_fab_noext (
        .clk(clk), .rst_n(rst_n),
        .m0_arid(4'd0), .m0_araddr(32'd0), .m0_arlen(8'd0), .m0_arsize(3'd2), .m0_arburst(2'd1), .m0_arlock(2'd0), .m0_arcache(4'd0), .m0_arprot(3'd0),
        .m0_arvalid(1'b0), .m0_rready(1'b1),
        .m1_awid(4'd1), .m1_awaddr(32'h0000_0020), .m1_awlen(8'd0), .m1_awsize(3'd2), .m1_awburst(2'd1), .m1_awlock(2'd0), .m1_awcache(4'd0), .m1_awprot(3'd0),
        .m1_awvalid(fn_m1_awv), .m1_wdata(32'h1234_5678), .m1_wstrb(4'hF), .m1_wlast(fn_m1_wl), .m1_wvalid(fn_m1_wv), .m1_bready(1'b1),
        .m1_arid(4'd1), .m1_araddr(32'h0000_0020), .m1_arlen(8'd0), .m1_arsize(3'd2), .m1_arburst(2'd1), .m1_arlock(2'd0), .m1_arcache(4'd0), .m1_arprot(3'd0),
        .m1_arvalid(fn_m1_arv), .m1_rready(1'b1),
        .m2_awid(4'd0), .m2_awaddr(32'd0), .m2_awlen(8'd0), .m2_awsize(3'd2), .m2_awburst(2'd1), .m2_awlock(2'd0), .m2_awcache(4'd0), .m2_awprot(3'd0),
        .m2_awvalid(1'b0), .m2_wdata(32'd0), .m2_wstrb(4'hF), .m2_wlast(1'b0), .m2_wvalid(1'b0), .m2_bready(1'b1),
        .m2_arid(4'd0), .m2_araddr(32'd0), .m2_arlen(8'd0), .m2_arsize(3'd2), .m2_arburst(2'd1), .m2_arlock(2'd0), .m2_arcache(4'd0), .m2_arprot(3'd0),
        .m2_arvalid(1'b0), .m2_rready(1'b1),
        .jtag_awid(4'd0), .jtag_awaddr(32'd0), .jtag_awlen(8'd0), .jtag_awsize(3'd2), .jtag_awburst(2'd1), .jtag_awlock(2'd0), .jtag_awcache(4'd0), .jtag_awprot(3'd0),
        .jtag_awvalid(1'b0), .jtag_wdata(32'd0), .jtag_wstrb(4'hF), .jtag_wlast(1'b0), .jtag_wvalid(1'b0), .jtag_bready(1'b1),
        .jtag_arid(4'd0), .jtag_araddr(32'd0), .jtag_arlen(8'd0), .jtag_arsize(3'd2), .jtag_arburst(2'd1), .jtag_arlock(2'd0), .jtag_arcache(4'd0), .jtag_arprot(3'd0),
        .jtag_arvalid(1'b0), .jtag_rready(1'b1),
        .ext_awid(4'd2), .ext_awaddr(32'h0000_0040), .ext_awlen(8'd0), .ext_awsize(3'd2), .ext_awburst(2'd1), .ext_awlock(2'd0), .ext_awcache(4'd0), .ext_awprot(3'd0),
        .ext_awvalid(fn_ext_awv), .ext_wdata(32'd0), .ext_wstrb(4'hF), .ext_wlast(fn_ext_awv), .ext_wvalid(fn_ext_awv), .ext_bready(1'b1),
        .ext_arid(4'd2), .ext_araddr(32'h0000_0040), .ext_arlen(8'd0), .ext_arsize(3'd2), .ext_arburst(2'd1), .ext_arlock(2'd0), .ext_arcache(4'd0), .ext_arprot(3'd0),
        .ext_arvalid(fn_ext_arv), .ext_rready(1'b1),
        .ext_awready(fn_ext_awr), .ext_wready(fn_ext_wr), .ext_bid(fn_ext_bid), .ext_bresp(fn_ext_bresp), .ext_bvalid(fn_ext_bv),
        .ext_arready(fn_ext_arr), .ext_rid(fn_ext_rid), .ext_rdata(fn_ext_rdata), .ext_rresp(fn_ext_rresp), .ext_rlast(fn_ext_rl), .ext_rvalid(fn_ext_rv),
        .s0_awid(fns_awid), .s0_awaddr(fns_awaddr), .s0_awlen(fns_awlen), .s0_awsize(fns_awsize), .s0_awburst(fns_awburst), .s0_awlock(fns_awlock), .s0_awcache(fns_awcache), .s0_awprot(fns_awprot), .s0_awvalid(fns_awvalid),
        .s0_wdata(fns_wdata), .s0_wstrb(fns_wstrb), .s0_wlast(fns_wlast), .s0_wvalid(fns_wvalid), .s0_bready(fns_bready),
        .s0_arid(fns_arid), .s0_araddr(fns_araddr), .s0_arlen(fns_arlen), .s0_arsize(fns_arsize), .s0_arburst(fns_arburst), .s0_arlock(fns_arlock), .s0_arcache(fns_arcache), .s0_arprot(fns_arprot), .s0_arvalid(fns_arvalid), .s0_rready(fns_rready),
        .s0_awready(fns_awready), .s0_wready(fns_wready), .s0_bid(fns_bid), .s0_bresp(fns_bresp), .s0_bvalid(fns_bvalid),
        .s0_arready(fns_arready), .s0_rid(fns_rid), .s0_rdata(fns_rdata), .s0_rresp(fns_rresp), .s0_rlast(fns_rlast), .s0_rvalid(fns_rvalid),
        .s1_awready(1'b1), .s1_wready(1'b1), .s1_bid(4'd0), .s1_bresp(2'b00), .s1_bvalid(1'b0), .s1_arready(1'b1), .s1_rid(4'd0), .s1_rdata(32'd0), .s1_rresp(2'b00), .s1_rlast(1'b0), .s1_rvalid(1'b0),
        .s2_awready(1'b1), .s2_wready(1'b1), .s2_bid(4'd0), .s2_bresp(2'b00), .s2_bvalid(1'b0), .s2_arready(1'b1), .s2_rid(4'd0), .s2_rdata(32'd0), .s2_rresp(2'b00), .s2_rlast(1'b0), .s2_rvalid(1'b0),
        .s3_awready(1'b1), .s3_wready(1'b1), .s3_bid(4'd0), .s3_bresp(2'b00), .s3_bvalid(1'b0), .s3_arready(1'b1), .s3_rid(4'd0), .s3_rdata(32'd0), .s3_rresp(2'b00), .s3_rlast(1'b0), .s3_rvalid(1'b0),
        .s4_awready(1'b1), .s4_wready(1'b1), .s4_bid(4'd0), .s4_bresp(2'b00), .s4_bvalid(1'b0), .s4_arready(1'b1), .s4_rid(4'd0), .s4_rdata(32'd0), .s4_rresp(2'b00), .s4_rlast(1'b0), .s4_rvalid(1'b0)
    );
    axi_cov_slv u_fnslv (
        .clk(clk), .rst_n(rst_n),
        .hold_awready(1'b0), .hold_wready(1'b0), .hold_bvalid(1'b0), .hold_arready(1'b0), .hold_rvalid(1'b0),
        .inject_bresp(2'b00), .inject_rresp(2'b00), .use_pat_rdata(1'b0), .pat_rdata(32'd0),
        .awid(fns_awid), .awaddr(fns_awaddr), .awlen(fns_awlen), .awsize(fns_awsize), .awburst(fns_awburst),
        .awvalid(fns_awvalid), .awready(fns_awready),
        .wdata(fns_wdata), .wstrb(fns_wstrb), .wlast(fns_wlast), .wvalid(fns_wvalid), .wready(fns_wready),
        .bid(fns_bid), .bresp(fns_bresp), .bvalid(fns_bvalid), .bready(fns_bready),
        .arid(fns_arid), .araddr(fns_araddr), .arlen(fns_arlen), .arsize(fns_arsize), .arburst(fns_arburst),
        .arvalid(fns_arvalid), .arready(fns_arready),
        .rid(fns_rid), .rdata(fns_rdata), .rresp(fns_rresp), .rlast(fns_rlast), .rvalid(fns_rvalid), .rready(fns_rready)
    );

    // =========================================================================
    // 3. cpu_scheduler
    // =========================================================================
    reg         sc_rst_n = 0, sc_en = 0, sc_tmr = 0, sc_ipi = 0, sc_yld = 0;
    reg  [3:0]  sc_mask = 0;
    reg         sc_sdone = 0, sc_rack = 0;
    reg  [31:0] sc_spc = 0, sc_ssp = 0, sc_sst = 0, sc_spt = 0, sc_ssr = 0, sc_sul = 0, sc_sfc = 0;
    reg  [7:0]  sc_sas = 0;
    reg  [1023:0]  sc_sgpr = 0, sc_sfpr = 0, sc_sfprhi = 0;
    reg  [16383:0] sc_ssrs = 0;
    wire        sc_ack, sc_busy, sc_swv, sc_csreq, sc_crreq, sc_rptv;
    wire [7:0]  sc_cur, sc_swf, sc_swt, sc_cst, sc_crt, sc_ras;
    wire [31:0] sc_rpc, sc_rsp, sc_rstv, sc_rpt, sc_rsr, sc_rul, sc_rfc;
    wire [1023:0]  sc_rgpr, sc_rfpr, sc_rfprhi;
    wire [16383:0] sc_rsrs;

    cpu_scheduler #(.TASKS(4)) u_sched (
        .clk(clk), .rst_n(sc_rst_n), .enable(sc_en), .timer_tick(sc_tmr),
        .ipi_resched(sc_ipi), .yield_req(sc_yld), .active_mask(sc_mask),
        .resched_ack(sc_ack), .scheduler_busy(sc_busy), .current_task(sc_cur),
        .switch_valid(sc_swv), .switch_from(sc_swf), .switch_to(sc_swt),
        .ctx_save_req(sc_csreq), .ctx_save_task(sc_cst), .ctx_save_done(sc_sdone),
        .ctx_save_pc(sc_spc), .ctx_save_sp(sc_ssp), .ctx_save_status(sc_sst), .ctx_save_asid(sc_sas),
        .ctx_save_ptebase(sc_spt), .ctx_save_srsctl(sc_ssr), .ctx_save_userlocal(sc_sul),
        .ctx_save_gpr(sc_sgpr), .ctx_save_srs_gpr(sc_ssrs), .ctx_save_fpr(sc_sfpr), .ctx_save_fpr_hi(sc_sfprhi), .ctx_save_fcsr(sc_sfc),
        .ctx_restore_req(sc_crreq), .ctx_restore_task(sc_crt), .ctx_restore_ack(sc_rack),
        .ctx_restore_pc(sc_rpc), .ctx_restore_sp(sc_rsp), .ctx_restore_status(sc_rstv), .ctx_restore_asid(sc_ras),
        .ctx_restore_ptebase(sc_rpt), .ctx_restore_ptebase_valid(sc_rptv), .ctx_restore_srsctl(sc_rsr), .ctx_restore_userlocal(sc_rul),
        .ctx_restore_gpr(sc_rgpr), .ctx_restore_srs_gpr(sc_rsrs), .ctx_restore_fpr(sc_rfpr), .ctx_restore_fpr_hi(sc_rfprhi), .ctx_restore_fcsr(sc_rfc)
    );

    // =========================================================================
    // 4. axi_boot_rom (ROM_INIT_FILE != "" and ROM_INIT_FILE == "")
    // =========================================================================
    reg  [3:0]  br_awid = 0, br_wstrb = 0, br_awcache = 0, br_arid = 0, br_arcache = 0;
    reg  [31:0] br_awaddr = 0, br_wdata = 0, br_araddr = 0;
    reg  [7:0]  br_awlen = 0, br_arlen = 0;
    reg  [2:0]  br_awsize = 2, br_awprot = 0, br_arsize = 2, br_arprot = 0;
    reg  [1:0]  br_awburst = 1, br_awlock = 0, br_arburst = 1, br_arlock = 0;
    reg         br_awvalid = 0, br_wlast = 0, br_wvalid = 0, br_bready = 0, br_arvalid = 0, br_rready = 0;
    wire        br0_awr, br0_wr, br0_bv, br0_arr, br0_rl, br0_rv;
    wire [3:0]  br0_bid, br0_rid; wire [1:0] br0_br, br0_rr; wire [31:0] br0_rd;
    wire        br1_awr, br1_wr, br1_bv, br1_arr, br1_rl, br1_rv;
    wire [3:0]  br1_bid, br1_rid; wire [1:0] br1_br, br1_rr; wire [31:0] br1_rd;

    axi_boot_rom #(.ROM_INIT_FILE("/home/admin/mips32-soc/build/firmware/soc_smoke/firmware.hex")) u_brom_init (
        .clk(clk), .rst_n(rst_n),
        .s_awid(br_awid), .s_awaddr(br_awaddr), .s_awlen(br_awlen), .s_awsize(br_awsize), .s_awburst(br_awburst), .s_awlock(br_awlock), .s_awcache(br_awcache), .s_awprot(br_awprot),
        .s_awvalid(br_awvalid), .s_awready(br0_awr),
        .s_wdata(br_wdata), .s_wstrb(br_wstrb), .s_wlast(br_wlast), .s_wvalid(br_wvalid), .s_wready(br0_wr),
        .s_bid(br0_bid), .s_bresp(br0_br), .s_bvalid(br0_bv), .s_bready(br_bready),
        .s_arid(br_arid), .s_araddr(br_araddr), .s_arlen(br_arlen), .s_arsize(br_arsize), .s_arburst(br_arburst), .s_arlock(br_arlock), .s_arcache(br_arcache), .s_arprot(br_arprot),
        .s_arvalid(br_arvalid), .s_arready(br0_arr),
        .s_rid(br0_rid), .s_rdata(br0_rd), .s_rresp(br0_rr), .s_rlast(br0_rl), .s_rvalid(br0_rv), .s_rready(br_rready)
    );

    axi_boot_rom #(.ROM_INIT_FILE("")) u_brom_plus (
        .clk(clk), .rst_n(rst_n),
        .s_awid(br_awid), .s_awaddr(br_awaddr), .s_awlen(br_awlen), .s_awsize(br_awsize), .s_awburst(br_awburst), .s_awlock(br_awlock), .s_awcache(br_awcache), .s_awprot(br_awprot),
        .s_awvalid(br_awvalid), .s_awready(br1_awr),
        .s_wdata(br_wdata), .s_wstrb(br_wstrb), .s_wlast(br_wlast), .s_wvalid(br_wvalid), .s_wready(br1_wr),
        .s_bid(br1_bid), .s_bresp(br1_br), .s_bvalid(br1_bv), .s_bready(br_bready),
        .s_arid(br_arid), .s_araddr(br_araddr), .s_arlen(br_arlen), .s_arsize(br_arsize), .s_arburst(br_arburst), .s_arlock(br_arlock), .s_arcache(br_arcache), .s_arprot(br_arprot),
        .s_arvalid(br_arvalid), .s_arready(br1_arr),
        .s_rid(br1_rid), .s_rdata(br1_rd), .s_rresp(br1_rr), .s_rlast(br1_rl), .s_rvalid(br1_rv), .s_rready(br_rready)
    );

    // =========================================================================
    // Helper tasks (bounded waits + @(negedge clk) state sampling)
    // =========================================================================
    task automatic xb_write(input integer mi, input [3:0] id, input [31:0] addr, input [7:0] len, input [31:0] pat);
        integer t, b; reg a0, a1;
    begin
        @(negedge clk);
        xb_awid[mi] = id; xb_awaddr[mi] = addr; xb_awlen[mi] = len;
        xb_awsize[mi] = 3'd2; xb_awburst[mi] = 2'b01; xb_awlock[mi] = pat[1:0];
        xb_awcache[mi] = pat[3:0]; xb_awprot[mi] = pat[2:0]; xb_awqos[mi] = pat[3:0];
        xb_awvalid[mi] = 1'b1; xb1_awvalid[mi] = 1'b1;
        xb_bready[mi] = 1'b1;  xb1_bready[mi]  = 1'b1;
        a0 = 0; a1 = 0; t = 0;
        while (!(a0 && a1) && t < 200) begin
            @(posedge clk);
            if (!a0 && xb0_awready[mi]) begin a0 = 1; xb_awvalid[mi]  <= 1'b0; end
            if (!a1 && xb1_awready[mi]) begin a1 = 1; xb1_awvalid[mi] <= 1'b0; end
            t = t + 1;
        end
        @(negedge clk); xb_awvalid[mi] = 0; xb1_awvalid[mi] = 0;

        for (b = 0; b <= len; b = b + 1) begin
            @(negedge clk);
            xb_wdata[mi] = pat ^ b; xb_wstrb[mi] = (b == 0) ? 4'hF : ((pat[3:0] == 4'h0) ? 4'hA : pat[3:0]);
            xb_wlast[mi] = (b == len); xb1_wlast[mi] = (b == len);
            xb_wvalid[mi] = 1'b1; xb1_wvalid[mi] = 1'b1;
            a0 = 0; a1 = 0; t = 0;
            while (!(a0 && a1) && t < 200) begin
                @(posedge clk);
                if (!a0 && xb0_wready[mi]) begin a0 = 1; xb_wvalid[mi]  <= 1'b0; xb_wlast[mi]  <= 1'b0; end
                if (!a1 && xb1_wready[mi]) begin a1 = 1; xb1_wvalid[mi] <= 1'b0; xb1_wlast[mi] <= 1'b0; end
                t = t + 1;
            end
        end
        @(negedge clk); xb_wvalid[mi] = 0; xb_wlast[mi] = 0; xb1_wvalid[mi] = 0; xb1_wlast[mi] = 0;

        t = 0; a0 = 0; a1 = 0;
        while (!(a0 && a1) && t < 200) begin
            @(posedge clk);
            if (xb0_bvalid[mi]) a0 = 1;
            if (xb1_bvalid[mi]) a1 = 1;
            t = t + 1;
        end
        @(negedge clk); xb_bready[mi] = 0; xb1_bready[mi] = 0;
    end endtask

    task automatic xb_read(input integer mi, input [3:0] id, input [31:0] addr, input [7:0] len, input [31:0] pat);
        integer t; reg a0, a1;
    begin
        @(negedge clk);
        xb_arid[mi] = id; xb_araddr[mi] = addr; xb_arlen[mi] = len;
        xb_arsize[mi] = 3'd2; xb_arburst[mi] = 2'b01; xb_arlock[mi] = pat[1:0];
        xb_arcache[mi] = pat[3:0]; xb_arprot[mi] = pat[2:0]; xb_arqos[mi] = pat[3:0];
        xb_arvalid[mi] = 1'b1; xb1_arvalid[mi] = 1'b1;
        xb_rready[mi]  = 1'b1; xb1_rready[mi]  = 1'b1;
        a0 = 0; a1 = 0; t = 0;
        while (!(a0 && a1) && t < 200) begin
            @(posedge clk);
            if (!a0 && xb0_arready[mi]) begin a0 = 1; xb_arvalid[mi]  <= 1'b0; end
            if (!a1 && xb1_arready[mi]) begin a1 = 1; xb1_arvalid[mi] <= 1'b0; end
            t = t + 1;
        end
        @(negedge clk); xb_arvalid[mi] = 0; xb1_arvalid[mi] = 0;
        a0 = 0; a1 = 0; t = 0;
        while (!(a0 && a1) && t < 400) begin
            @(posedge clk);
            if (xb0_rvalid[mi] && xb0_rlast[mi]) a0 = 1;
            if (xb1_rvalid[mi] && xb1_rlast[mi]) a1 = 1;
            t = t + 1;
        end
        @(negedge clk); xb_rready[mi] = 0; xb1_rready[mi] = 0;
    end endtask

    task automatic fab_rw(input integer mi, input [3:0] id, input [31:0] addr, input [7:0] len, input [31:0] pat);
        integer t, b;
    begin
        if (mi == 0) begin
            @(negedge clk);
            f_m0_arid = id; f_m0_araddr = addr; f_m0_arlen = len;
            f_m0_arsize = pat[1:0] == 2'd3 ? 3'd2 : pat[2:0]; f_m0_arburst = pat[1:0];
            f_m0_arlock = pat[1:0]; f_m0_arcache = pat[3:0]; f_m0_arprot = pat[2:0];
            f_m0_arvalid = 1'b1; f_m0_rready = 1'b1;
            t = 0; @(posedge clk); while (!f_m0_arready && t < 200) begin @(posedge clk); t = t + 1; end
            @(negedge clk); f_m0_arvalid = 0;
            t = 0; while (!(f_m0_rvalid && f_m0_rlast) && t < 400) begin @(posedge clk); t = t + 1; end
        end else begin
            // Write
            @(negedge clk);
            f_awid[mi] = id; f_awaddr[mi] = addr; f_awlen[mi] = len;
            f_awsize[mi] = pat[2:0]; f_awburst[mi] = pat[1:0]; f_awlock[mi] = pat[1:0];
            f_awcache[mi] = pat[3:0]; f_awprot[mi] = pat[2:0];
            f_awvalid[mi] = 1'b1; f_bready[mi] = 1'b1;
            t = 0; @(posedge clk); while (!f_awready[mi] && t < 200) begin @(posedge clk); t = t + 1; end
            @(negedge clk); f_awvalid[mi] = 0;
            for (b = 0; b <= len; b = b + 1) begin
                @(negedge clk);
                f_wdata[mi] = pat ^ b; f_wstrb[mi] = pat[3:0]; f_wlast[mi] = (b == len); f_wvalid[mi] = 1'b1;
                t = 0; @(posedge clk); while (!f_wready[mi] && t < 200) begin @(posedge clk); t = t + 1; end
            end
            @(negedge clk); f_wvalid[mi] = 0; f_wlast[mi] = 0;
            t = 0; while (!f_bvalid[mi] && t < 200) begin @(posedge clk); t = t + 1; end
            @(negedge clk); f_bready[mi] = 0;
            // Read
            @(negedge clk);
            f_arid[mi] = id; f_araddr[mi] = addr; f_arlen[mi] = len;
            f_arsize[mi] = pat[2:0]; f_arburst[mi] = pat[1:0]; f_arlock[mi] = pat[1:0];
            f_arcache[mi] = pat[3:0]; f_arprot[mi] = pat[2:0];
            f_arvalid[mi] = 1'b1; f_rready[mi] = 1'b1;
            t = 0; @(posedge clk); while (!f_arready[mi] && t < 200) begin @(posedge clk); t = t + 1; end
            @(negedge clk); f_arvalid[mi] = 0;
            t = 0; while (!(f_rvalid[mi] && f_rlast[mi]) && t < 400) begin @(posedge clk); t = t + 1; end
            @(negedge clk); f_rready[mi] = 0;
        end
    end endtask

    task automatic brom_write_burst(input [3:0] id, input [31:0] addr, input [7:0] len, input early_wlast, input [31:0] pat);
        integer b, t;
    begin
        @(negedge clk);
        br_awid = id; br_awaddr = addr; br_awlen = len;
        br_awsize = pat[2:0]; br_awburst = pat[1:0]; br_awlock = pat[1:0]; br_awcache = pat[3:0]; br_awprot = pat[2:0];
        br_awvalid = 1'b1; br_bready = 1'b0;
        t = 0; @(posedge clk); while (!(br0_awr && br1_awr) && t < 50) begin @(posedge clk); t = t + 1; end
        @(negedge clk); br_awvalid = 0;
        for (b = 0; b <= len; b = b + 1) begin
            @(negedge clk);
            br_wdata = pat ^ b; br_wstrb = pat[3:0]; br_wlast = (early_wlast && b == 0) ? 1'b1 : (b == len); br_wvalid = 1'b1;
            t = 0; @(posedge clk); while (!(br0_wr && br1_wr) && t < 50) begin @(posedge clk); t = t + 1; end
            if (early_wlast && b == 0) b = len + 1;
        end
        @(negedge clk); br_wvalid = 0; br_wlast = 0;
        repeat(2) @(posedge clk);
        @(negedge clk); br_bready = 1'b1;
        t = 0; while (!(br0_bv && br1_bv) && t < 50) begin @(posedge clk); t = t + 1; end
        if (br0_br !== `SOC_AXI_RESP_SLVERR) errs = errs + 1;
        @(negedge clk); br_bready = 0;
    end endtask

    task automatic brom_read_burst(input [3:0] id, input [31:0] addr, input [7:0] len, input [2:0] size, input [1:0] burst, input [31:0] pat);
        integer t;
    begin
        @(negedge clk);
        br_arid = id; br_araddr = addr; br_arlen = len;
        br_arsize = size; br_arburst = burst; br_arlock = pat[1:0]; br_arcache = pat[3:0]; br_arprot = pat[2:0];
        br_arvalid = 1'b1; br_rready = 1'b0;
        t = 0; @(posedge clk); while (!(br0_arr && br1_arr) && t < 50) begin @(posedge clk); t = t + 1; end
        @(negedge clk); br_arvalid = 0;
        repeat(2) @(posedge clk); // backpressure on rready
        @(negedge clk); br_rready = 1'b1;
        t = 0; while (!(br0_rv && br0_rl && br1_rv && br1_rl) && t < 100) begin @(posedge clk); t = t + 1; end
        @(negedge clk); br_rready = 0;
    end endtask

    reg [31:0] addrs_common [0:7];
    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF; pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
        xb_en = {N_M{1'b1}};
        xb_awvalid = 0; xb_wlast = 0; xb_wvalid = 0; xb_bready = 0; xb_arvalid = 0; xb_rready = 0;
        xb1_awvalid = 0; xb1_wlast = 0; xb1_wvalid = 0; xb1_bready = 0; xb1_arvalid = 0; xb1_rready = 0;
        slv0_hold_awr = 0; slv0_hold_wr = 0; slv0_hold_bv = 0; slv0_hold_arr = 0; slv0_hold_rv = 0;
        slv0_use_pat = 0; slv0_pat_rdata = 0;
        for (i = 0; i < N_S; i = i + 1) begin slv0_inj_bresp[i] = 2'b00; slv0_inj_rresp[i] = 2'b00; end
        for (i = 0; i < N_M; i = i + 1) begin
            xb_awid[i] = 0; xb_awaddr[i] = 0; xb_awlen[i] = 0; xb_awsize[i] = 2; xb_awburst[i] = 1;
            xb_awlock[i] = 0; xb_awcache[i] = 0; xb_awprot[i] = 0; xb_awqos[i] = 0; xb_wdata[i] = 0; xb_wstrb[i] = 4'hF;
            xb_arid[i] = 0; xb_araddr[i] = 0; xb_arlen[i] = 0; xb_arsize[i] = 2; xb_arburst[i] = 1;
            xb_arlock[i] = 0; xb_arcache[i] = 0; xb_arprot[i] = 0; xb_arqos[i] = 0;
        end
        for (i = 1; i <= 4; i = i + 1) begin
            f_awid[i] = 0; f_awaddr[i] = 0; f_awlen[i] = 0; f_awsize[i] = 2; f_awburst[i] = 1; f_awlock[i] = 0; f_awcache[i] = 0; f_awprot[i] = 0;
            f_wdata[i] = 0; f_wstrb[i] = 4'hF; f_wlast[i] = 0; f_wvalid[i] = 0; f_awvalid[i] = 0; f_bready[i] = 1;
            f_arid[i] = 0; f_araddr[i] = 0; f_arlen[i] = 0; f_arsize[i] = 2; f_arburst[i] = 1; f_arlock[i] = 0; f_arcache[i] = 0; f_arprot[i] = 0;
            f_arvalid[i] = 0; f_rready[i] = 1;
        end

        addrs_common[0] = 32'h0000_0040; // S0 SRAM
        addrs_common[1] = 32'h4000_0010; // S1 APB
        addrs_common[2] = 32'h2000_0020; // S2 FLASH
        addrs_common[3] = 32'h8800_0040; // S3 DDR
        addrs_common[4] = 32'h1FC0_0010; // S4 ROM
        addrs_common[5] = 32'hF200_0000; // DECERR
`ifdef SOC_LINUX_BOOT_ENABLE
        addrs_common[6] = 32'h0400_0010; // Linux APB (line 207)
        addrs_common[7] = 32'h0002_0000; // Linux DDR low (line 217)
`else
        addrs_common[6] = 32'h8000_0040; // non-Linux SRAM kseg0 alias (line 222)
        addrs_common[7] = 32'hA000_0080; // non-Linux SRAM kseg1 alias
`endif

        repeat(4) @(posedge clk); rst_n = 1'b1; sc_rst_n = 1'b1;

        // ---------------------------------------------------------------------
        // A. axi_crossbar & soc_fabric window + pattern sweep across ALL 5 masters
        // ---------------------------------------------------------------------
        for (p = 0; p < 4; p = p + 1) begin
            slv0_use_pat = 1'b1; slv0_pat_rdata = pats[p];
            for (i = 0; i < N_S; i = i + 1) begin
                slv0_inj_bresp[i] = (p == 2) ? 2'b10 : ((p == 3) ? 2'b11 : 2'b00);
                slv0_inj_rresp[i] = (p == 1) ? 2'b10 : ((p == 3) ? 2'b11 : 2'b00);
            end
            for (m = 0; m < N_M; m = m + 1) begin
                for (s = 0; s < 8; s = s + 1) begin
                    xb_write(m, pats[p][3:0] ^ m[3:0], addrs_common[s] ^ (m << 4), (s == 5 && p == 2) ? 8'd3 : {7'd0, p[0]}, pats[p]);
                    xb_read (m, pats[p][3:0] ^ m[3:0], addrs_common[s] ^ (m << 4), (s == 5 && p == 1) ? 8'd3 : {7'd0, p[0]}, pats[p]);
                end
                fab_rw(m, pats[p][3:0], addrs_common[p], 8'd1, pats[p]);
            end
            // Full bit toggle on awaddr/araddr/awlen/arlen via xbar + fab (DECERR/S3 high bits)
            xb_write(0, pats[p][3:0], pats[p] | 32'hF000_0000, pats[(p+1)&3][7:0], pats[p]);
            xb_read (1, pats[p][3:0], pats[p] | 32'hF000_0000, 8'h0F, pats[p]);
        end
        slv0_use_pat = 1'b0;
        for (i = 0; i < N_S; i = i + 1) begin slv0_inj_bresp[i] = 2'b00; slv0_inj_rresp[i] = 2'b00; end

`ifdef SOC_LINUX_BOOT_ENABLE
        // Explicitly hit Linux lines 252 (0x8000_xxxx), 254 (0x8800_xxxx), 256 (0xA800_xxxx), and 0xBFC0_0000 ROM
        xb_write(0, 4'h1, 32'h8000_1000, 8'd0, 32'h1122_3344);
        xb_read (0, 4'h1, 32'h8000_1000, 8'd0, 32'h1122_3344);
        xb_write(1, 4'h2, 32'h8800_2000, 8'd0, 32'h5566_7788);
        xb_read (1, 4'h2, 32'h8800_2000, 8'd0, 32'h5566_7788);
        xb_write(2, 4'h3, 32'hA800_3000, 8'd0, 32'h99AA_BBCC);
        xb_read (2, 4'h3, 32'hA800_3000, 8'd0, 32'h99AA_BBCC);
        xb_read (0, 4'h4, 32'hBFC0_0020, 8'd0, 32'hDEAD_BEEF);
`endif

        // Exercise u_fab_noext disabled ext master + enabled m1 path
        @(negedge clk);
        fn_ext_awv = 1'b1; fn_ext_arv = 1'b1;
        fn_m1_awv  = 1'b1; fn_m1_wv   = 1'b1; fn_m1_wl = 1'b1; fn_m1_arv = 1'b1;
        repeat(6) @(posedge clk);
        @(negedge clk);
        fn_ext_awv = 0; fn_ext_arv = 0; fn_m1_awv = 0; fn_m1_wv = 0; fn_m1_wl = 0; fn_m1_arv = 0;
        repeat(6) @(posedge clk);

        // ---------------------------------------------------------------------
        // B. axi_crossbar targeted line 307 (id_in_use) & line 563 (rd_lock drop)
        // ---------------------------------------------------------------------
        // B1: id_in_use on reads (both same-master and different-master same arid to slave 0!)
        @(negedge clk);
        slv0_hold_rv[0] = 1'b1;
        xb_arid[0] = 4'h5; xb_araddr[0] = 32'h0000_0100; xb_arlen[0] = 8'd0; xb_arvalid[0] = 1'b1; xb_rready[0] = 1'b1;
        @(posedge clk); while (!xb0_arready[0]) @(posedge clk);
        @(negedge clk); xb_arvalid[0] = 1'b0;
        // Now master 0 has arid=5 in flight in rd_occ[0]. Try BOTH master 0 AND master 1 with arid=5 (AND different id=6)!
        xb_arid[0] = 4'h5; xb_araddr[0] = 32'h0000_0110; xb_arvalid[0] = 1'b1;
        xb_arid[1] = 4'h5; xb_araddr[1] = 32'h0000_0120; xb_arvalid[1] = 1'b1; xb_rready[1] = 1'b1;
        repeat(4) @(posedge clk);
        @(negedge clk);
        slv0_hold_rv[0] = 1'b0; // Drain! Both queued retries will now proceed and complete.
        cyc = 0;
        while ((xb_arvalid[0] || xb_arvalid[1]) && cyc < 50) begin
            @(posedge clk);
            if (xb0_arready[0]) xb_arvalid[0] <= 1'b0;
            if (xb0_arready[1]) xb_arvalid[1] <= 1'b0;
            cyc = cyc + 1;
        end
        repeat(10) @(posedge clk);
        @(negedge clk); xb_arvalid[0] = 0; xb_arvalid[1] = 0; xb_rready[0] = 0; xb_rready[1] = 0;

        // B2: id_in_use on writes (same-master and different-master same awid to slave 0!)
        @(negedge clk);
        slv0_hold_bv[0] = 1'b1;
        xb_awid[0] = 4'h6; xb_awaddr[0] = 32'h0000_0200; xb_awlen[0] = 8'd0; xb_awvalid[0] = 1'b1;
        xb_wdata[0] = 32'hAAAA_1111; xb_wstrb[0] = 4'hF; xb_wlast[0] = 1'b1; xb_wvalid[0] = 1'b1; xb_bready[0] = 1'b1;
        @(posedge clk); while (!xb0_awready[0]) @(posedge clk);
        @(negedge clk); xb_awvalid[0] = 1'b0;
        repeat(3) @(posedge clk);
        @(negedge clk); xb_wvalid[0] = 1'b0; xb_wlast[0] = 1'b0;
        xb_awid[0] = 4'h6; xb_awaddr[0] = 32'h0000_0210; xb_awvalid[0] = 1'b1;
        xb_awid[1] = 4'h6; xb_awaddr[1] = 32'h0000_0220; xb_awvalid[1] = 1'b1; xb_bready[1] = 1'b1;
        repeat(4) @(posedge clk);
        @(negedge clk);
        slv0_hold_bv[0] = 1'b0;
        cyc = 0;
        while ((xb_awvalid[0] || xb_awvalid[1]) && cyc < 50) begin
            @(posedge clk);
            if (xb0_awready[0]) xb_awvalid[0] <= 1'b0;
            if (xb0_awready[1]) xb_awvalid[1] <= 1'b0;
            cyc = cyc + 1;
        end
        // Supply trailing W beats for queued awvalid[0] and awvalid[1]
        @(negedge clk);
        xb_wvalid[0] = 1'b1; xb_wlast[0] = 1'b1; xb_wvalid[1] = 1'b1; xb_wlast[1] = 1'b1;
        repeat(8) @(posedge clk);
        @(negedge clk); xb_wvalid = 0; xb_wlast = 0; xb_bready = 0;

        // B3: rd_lock[s] <= 1'b0 (line 563) and wr_lock[s] <= 1'b0 via arvalid/awvalid drop AND m_enable drop!
        @(negedge clk);
        slv0_hold_arr[0] = 1'b1; slv0_hold_awr[0] = 1'b1;
        xb_arid[2] = 4'h1; xb_araddr[2] = 32'h0000_0300; xb_arvalid[2] = 1'b1; xb_rready[2] = 1'b1;
        xb_awid[2] = 4'h1; xb_awaddr[2] = 32'h0000_0300; xb_awvalid[2] = 1'b1; xb_bready[2] = 1'b1;
        repeat(2) @(posedge clk);
        @(negedge clk); xb_arvalid[2] = 1'b0; xb_awvalid[2] = 1'b0; // Drop valid before s_arready/s_awready!
        @(posedge clk);

        @(negedge clk);
        xb_arvalid[2] = 1'b1; xb_awvalid[2] = 1'b1;
        repeat(2) @(posedge clk);
        @(negedge clk); xb_en[2] = 1'b0; // Drop m_enable while locked!
        repeat(2) @(posedge clk);
        @(negedge clk); xb_en[2] = 1'b1; xb_arvalid[2] = 1'b0; xb_awvalid[2] = 1'b0; xb_rready[2] = 0; xb_bready[2] = 0;
        slv0_hold_arr[0] = 1'b0; slv0_hold_awr[0] = 1'b0;
        repeat(4) @(posedge clk);

        // B4: Simultaneous 5-master contention on S0 + SERIALIZE_W_PER_MASTER=1 W-before-AW on xbar1
        @(negedge clk);
        for (m = 0; m < N_M; m = m + 1) begin
            xb_arid[m] = m[3:0]; xb_araddr[m] = 32'h0000_0400 + (m << 4); xb_arlen[m] = 8'd1;
            xb_arvalid[m] = 1'b1; xb_rready[m] = 1'b1;
            xb_awid[m] = m[3:0]; xb_awaddr[m] = 32'h0000_0500 + (m << 4); xb_awlen[m] = 8'd0;
            xb_awvalid[m] = 1'b1; xb1_awvalid[m] = 1'b1;
            xb_wdata[m] = 32'hF00D_0000 ^ m; xb_wlast[m] = 1'b1; xb_wvalid[m] = 1'b1; xb1_wlast[m] = 1'b1; xb1_wvalid[m] = 1'b1;
            xb_bready[m] = 1'b1; xb1_bready[m] = 1'b1;
            xb1_arvalid[m] = 1'b1; xb1_rready[m] = 1'b1;
        end
        for (cyc = 0; cyc < 40; cyc = cyc + 1) begin
            @(posedge clk);
            for (m = 0; m < N_M; m = m + 1) begin
                if (xb0_arready[m]) xb_arvalid[m] <= 1'b0;
                if (xb0_awready[m]) xb_awvalid[m] <= 1'b0;
                if (xb0_wready[m])  begin xb_wvalid[m] <= 1'b0; xb_wlast[m] <= 1'b0; end
                if (xb1_arready[m]) xb1_arvalid[m] <= 1'b0;
                if (xb1_awready[m]) xb1_awvalid[m] <= 1'b0;
                if (xb1_wready[m])  begin xb1_wvalid[m] <= 1'b0; xb1_wlast[m] <= 1'b0; end
            end
        end
        @(negedge clk); xb_rready = 0; xb_bready = 0; xb1_rready = 0; xb1_bready = 0;
        xb_arvalid = 0; xb_awvalid = 0; xb_wvalid = 0; xb1_arvalid = 0; xb1_awvalid = 0; xb1_wvalid = 0;

        // Simultaneous contention on soc_fabric
        @(negedge clk);
        f_m0_araddr = 32'h0000_0600; f_m0_arlen = 8'd0; f_m0_arvalid = 1'b1; f_m0_rready = 1'b1;
        for (m = 1; m <= 4; m = m + 1) begin
            f_awaddr[m] = 32'h0000_0640 + (m << 4); f_awlen[m] = 8'd0; f_awvalid[m] = 1'b1;
            f_wdata[m] = pats[m & 3]; f_wlast[m] = 1'b1; f_wvalid[m] = 1'b1; f_bready[m] = 1'b1;
            f_araddr[m] = 32'h0000_0680 + (m << 4); f_arlen[m] = 8'd0; f_arvalid[m] = 1'b1; f_rready[m] = 1'b1;
        end
        for (cyc = 0; cyc < 30; cyc = cyc + 1) begin
            @(posedge clk);
            if (f_m0_arready) f_m0_arvalid <= 1'b0;
            for (m = 1; m <= 4; m = m + 1) begin
                if (f_awready[m]) f_awvalid[m] <= 1'b0;
                if (f_wready[m])  begin f_wvalid[m] <= 1'b0; f_wlast[m] <= 1'b0; end
                if (f_arready[m]) f_arvalid[m] <= 1'b0;
            end
        end
        @(negedge clk); for (m = 1; m <= 4; m = m + 1) begin f_bready[m] = 0; f_rready[m] = 0; end

        // B5: Exhaustive axi_crossbar per-master enable/valid/grant/accept/rready/wlast/bready & DECERR backpressure closure
        // Decoder address holes (<0x0800_0000 DECERR + Linux & non-Linux kseg0/kseg1)
        xb_read(0, 4'h1, 32'h0100_0000, 8'd0, 32'h0);
        xb_read(0, 4'h2, 32'h8000_0040, 8'd0, 32'h0);
        xb_read(0, 4'h3, 32'hA000_0080, 8'd0, 32'h0);
        // DECERR read & write with rready=0 / bready=0 backpressure (C536, C921)
        @(negedge clk);
        xb_arid[0] = 4'h2; xb_araddr[0] = 32'hF200_0100; xb_arlen[0] = 8'd1; xb_arvalid[0] = 1'b1; xb_rready[0] = 1'b0;
        cyc = 0; while (!xb0_arready[0] && cyc < 40) begin @(posedge clk); cyc = cyc + 1; end
        @(posedge clk); @(negedge clk); xb_arvalid[0] = 1'b0;
        repeat(3) @(posedge clk); // r_sel_v[DEC] && !m_rready
        @(negedge clk); xb_rready[0] = 1'b1; repeat(4) @(posedge clk); xb_rready[0] = 1'b0;

        @(negedge clk);
        xb_awid[0] = 4'h3; xb_awaddr[0] = 32'hF200_0200; xb_awlen[0] = 8'd0; xb_awvalid[0] = 1'b1;
        xb_wdata[0] = 32'hDEAD_BEEF; xb_wlast[0] = 1'b1; xb_wvalid[0] = 1'b1; xb_bready[0] = 1'b0;
        cyc = 0;
        while ((xb_awvalid[0] || xb_wvalid[0]) && cyc < 40) begin
            @(posedge clk);
            if (xb0_awready[0]) xb_awvalid[0] <= 1'b0;
            if (xb0_wready[0])  begin xb_wvalid[0] <= 1'b0; xb_wlast[0] <= 1'b0; end
            cyc = cyc + 1;
        end
        @(negedge clk); xb_awvalid[0] = 1'b0; xb_wvalid[0] = 1'b0; xb_wlast[0] = 1'b0;
        repeat(3) @(posedge clk); // b_sel_v[DEC] && !m_bready
        @(negedge clk); xb_bready[0] = 1'b1; repeat(3) @(posedge clk); xb_bready[0] = 1'b0;

        // Per-master enable=0 while holding arvalid/awvalid on held S0 (C394/C713/C708) + multi-beat !wlast & !wvalid + rready=0/bready=0 backpressure
        for (m = 0; m < N_M; m = m + 1) begin
            // 1) Multi-beat read with ar_accept stalled (hold_arr=1), then m_enable dropped briefly, then rready=0 stall on beat 0 & last
            @(negedge clk);
            slv0_hold_arr[0] = 1'b1; slv0_hold_awr[0] = 1'b1;
            xb_arid[m] = 4'h4; xb_araddr[m] = 32'h0000_0400 + (m << 4); xb_arlen[m] = 8'd1; xb_arvalid[m] = 1'b1; xb_rready[m] = 1'b0;
            xb_awid[m] = 4'h4; xb_awaddr[m] = 32'h0000_0500 + (m << 4); xb_awlen[m] = 8'd1; xb_awvalid[m] = 1'b1; xb_bready[m] = 1'b0;
            @(posedge clk);
            @(negedge clk); xb_en[m] = 1'b0; @(posedge clk); // !m_enable[m] while arvalid/awvalid held!
            @(negedge clk); xb_en[m] = 1'b1; slv0_hold_arr[0] = 1'b0; slv0_hold_awr[0] = 1'b0;
            cyc = 0;
            while ((xb_arvalid[m] || xb_awvalid[m]) && cyc < 40) begin
                @(posedge clk);
                if (xb0_arready[m]) xb_arvalid[m] <= 1'b0;
                if (xb0_awready[m]) xb_awvalid[m] <= 1'b0;
                cyc = cyc + 1;
            end
            @(negedge clk); xb_arvalid[m] = 1'b0; xb_awvalid[m] = 1'b0;
            // Drive 2-beat W with 1-cycle !m_wvalid bubble and beat0 !wlast (C818)
            xb_wvalid[m] = 1'b0; @(posedge clk); // wdrive_v[s] && !m_wvalid
            @(negedge clk); xb_wdata[m] = 32'hAAAA_5555; xb_wlast[m] = 1'b0; xb_wvalid[m] = 1'b1;
            cyc = 0; while (xb_wvalid[m] && cyc < 40) begin @(posedge clk); if (xb0_wready[m]) xb_wvalid[m] <= 1'b0; cyc = cyc + 1; end
            @(negedge clk); xb_wvalid[m] = 1'b0; @(posedge clk);
            @(negedge clk); xb_wdata[m] = 32'h5555_AAAA; xb_wlast[m] = 1'b1; xb_wvalid[m] = 1'b1;
            cyc = 0; while (xb_wvalid[m] && cyc < 40) begin @(posedge clk); if (xb0_wready[m]) begin xb_wvalid[m] <= 1'b0; xb_wlast[m] <= 1'b0; end cyc = cyc + 1; end
            @(negedge clk); xb_wvalid[m] = 1'b0; xb_wlast[m] = 1'b0;
            // Hold rvalid/bvalid while rready=0/bready=0, then accept
            repeat(3) @(posedge clk);
            @(negedge clk); xb_rready[m] = 1'b1; xb_bready[m] = 1'b1;
            repeat(8) @(posedge clk);
            @(negedge clk); xb_rready[m] = 1'b0; xb_bready[m] = 1'b0;
        end

        // Simultaneous multi-master arbitration on S0 with alternating m_enable drops and rready/bready backpressure
        @(negedge clk);
        for (m = 0; m < N_M; m = m + 1) begin
            xb_arid[m] = m[3:0]; xb_araddr[m] = 32'h0000_0700 + (m << 4); xb_arlen[m] = 8'd1; xb_arvalid[m] = 1'b1; xb_rready[m] = 1'b0;
            xb_awid[m] = m[3:0]; xb_awaddr[m] = 32'h0000_0780 + (m << 4); xb_awlen[m] = 8'd0; xb_awvalid[m] = 1'b1; xb_bready[m] = 1'b0;
            xb_wdata[m] = 32'hDEAD_0000 | m; xb_wlast[m] = 1'b1; xb_wvalid[m] = 1'b1;
        end
        for (cyc = 0; cyc < 50; cyc = cyc + 1) begin
            @(posedge clk);
            for (m = 0; m < N_M; m = m + 1) begin
                if (xb0_arready[m]) xb_arvalid[m] <= 1'b0;
                if (xb0_awready[m]) xb_awvalid[m] <= 1'b0;
                if (xb0_wready[m])  begin xb_wvalid[m] <= 1'b0; xb_wlast[m] <= 1'b0; end
                if (cyc == 15) begin xb_rready[m] <= 1'b1; xb_bready[m] <= 1'b1; end
            end
        end
        @(negedge clk); xb_arvalid = 0; xb_awvalid = 0; xb_wvalid = 0; xb_rready = 0; xb_bready = 0;

        // ---------------------------------------------------------------------
        // C. cpu_scheduler full closure (line 130 + resets in ST_SAVE & ST_RESTORE + toggle)
        // ---------------------------------------------------------------------
        // C1: active_mask=0 with trigger in ST_RUN -> line 130
        @(negedge clk); sc_en = 1'b1; sc_mask = 4'b0000; sc_tmr = 1'b1; sc_ipi = 1'b0; sc_yld = 1'b0;
        @(posedge clk); @(negedge clk); sc_tmr = 1'b0;

        // C2: Sweep all 4 tasks & 4 bit patterns across full context state
        for (p = 0; p < 4; p = p + 1) begin
            for (i = 0; i < 4; i = i + 1) begin
                @(negedge clk);
                sc_mask = 4'b1111;
                sc_spc = pats[p]; sc_ssp = pats[p]; sc_sst = pats[p]; sc_sas = pats[p][7:0];
                sc_spt = pats[p]; sc_ssr = pats[p]; sc_sul = pats[p]; sc_sfc = pats[p];
                sc_sgpr = {32{pats[p]}}; sc_ssrs = {512{pats[p]}};
                sc_sfpr = {32{pats[p]}}; sc_sfprhi = {32{pats[(p+1)&3]}};
                sc_tmr = (i == 0); sc_ipi = (i == 1); sc_yld = (i >= 2);
                @(posedge clk);
                // Sample registered ST_SAVE at negedge; also assert pending trigger while saving/restoring!
                @(negedge clk); sc_tmr = 1'b1; sc_sdone = 1'b1;
                @(posedge clk); @(negedge clk); sc_tmr = 1'b0; sc_ipi = 1'b0; sc_yld = 1'b0; sc_sdone = 1'b0; sc_rack = 1'b1;
                @(posedge clk); @(negedge clk); sc_rack = 1'b0;
                // Wait out any pending switch cleanly
                for (cyc = 0; cyc < 10; cyc = cyc + 1) begin
                    @(negedge clk);
                    if (u_sched.state == 2'd1) sc_sdone = 1'b1; else sc_sdone = 1'b0;
                    if (u_sched.state == 2'd2) sc_rack  = 1'b1; else sc_rack  = 1'b0;
                    @(posedge clk);
                end
                @(negedge clk); sc_sdone = 1'b0; sc_rack = 1'b0;
            end
        end

        // C3: Reset during ST_SAVE -> ST_RUN
        @(negedge clk); sc_mask = 4'b1111; sc_tmr = 1'b1; sc_sdone = 1'b0; sc_rack = 1'b0;
        @(posedge clk); @(negedge clk); sc_tmr = 1'b0;
        cyc = 0; while (u_sched.state != 2'd1 && cyc < 10) begin @(negedge clk); cyc = cyc + 1; end
        sc_rst_n = 1'b0; @(posedge clk); @(negedge clk); sc_rst_n = 1'b1;

        // C4: Reset during ST_RESTORE -> ST_RUN
        @(negedge clk); sc_mask = 4'b1010; sc_ipi = 1'b1;
        @(posedge clk); @(negedge clk); sc_ipi = 1'b0; sc_sdone = 1'b1;
        @(posedge clk); @(negedge clk); sc_sdone = 1'b0;
        cyc = 0; while (u_sched.state != 2'd2 && cyc < 10) begin @(negedge clk); cyc = cyc + 1; end
        sc_rst_n = 1'b0; @(posedge clk); @(negedge clk); sc_rst_n = 1'b1;

        // ---------------------------------------------------------------------
        // D. axi_boot_rom full closure (multi-beat write line 181, OOB/size errors, toggle)
        // ---------------------------------------------------------------------
        for (p = 0; p < 4; p = p + 1) begin
            brom_write_burst(pats[p][3:0], 32'h1FC0_0000 ^ (pats[p] & 32'h0000_0FFC), 8'd3, 1'b0, pats[p]);
            brom_write_burst(pats[p][3:0], 32'hFFFF_FFFC, 8'd2, 1'b1, pats[p]); // early wlast + high awaddr toggle
            brom_read_burst (pats[p][3:0], 32'h1FC0_0000, 8'd3, 3'd2, 2'b01, pats[p]); // valid INCR burst
            brom_read_burst (pats[p][3:0], 32'h1FC0_0020, 8'd2, 3'd2, 2'b00, pats[p]); // valid FIXED burst
            brom_read_burst (pats[p][3:0], 32'h1FB0_0000, 8'd0, 3'd2, 2'b01, pats[p]); // low OOB -> DECERR
            brom_read_burst (pats[p][3:0], 32'hFFFF_FFFC, 8'd0, 3'd3, 2'b01, pats[p]); // high OOB + invalid arsize > 2
            brom_read_burst (pats[p][3:0], 32'h1FC0_0000, 8'hFF, 3'd2, 2'b01, pats[p]); // toggle all arlen bits!
        end

        repeat(10) @(posedge clk);
        if (errs == 0) $display("REGRESSION_TEST_SUCCESS xbar_sched_brom_cov");
        else $display("REGRESSION_TEST_FAIL errs=%0d", errs);
        $finish;
    end

    initial begin
        #1000000;
        $display("FAIL xbar_sched_brom_cov timeout");
        $finish;
    end
endmodule
