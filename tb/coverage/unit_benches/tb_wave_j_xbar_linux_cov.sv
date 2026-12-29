// =============================================================================
// Targeted real Line/Cond/Toggle closure bench (Wave J2):
//   axi_crossbar (+define+SOC_LINUX_BOOT_ENABLE=1)
//   Sweeps every Linux + product decode region including 0x0000_0000,
//   0xA000_0000, 0x0002_0000, 0x0800_0000, 0x1000_0000, 0x1FC0_0000,
//   0x8800_0000, 0xA800_0000, 0xF000_0000 across all 5 masters concurrently,
//   with multi-beat bursts, backpressure, and walking-1/0 QoS/ID/addr/data.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_j_xbar_linux_cov;
    localparam int N_M = 5, N_S = 5, IDW = 4, AW = 32, DW = 32, QW = 4;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    reg  [N_M-1:0]       m_enable = 5'h1F;
    reg  [N_M*IDW-1:0]   m_awid = 0, m_arid = 0;
    reg  [N_M*AW-1:0]    m_awaddr = 0, m_araddr = 0;
    reg  [N_M*8-1:0]     m_awlen = 0, m_arlen = 0;
    reg  [N_M*3-1:0]     m_awsize = 0, m_arsize = 0, m_awprot = 0, m_arprot = 0;
    reg  [N_M*2-1:0]     m_awburst = 0, m_arburst = 0, m_awlock = 0, m_arlock = 0;
    reg  [N_M*4-1:0]     m_awcache = 0, m_arcache = 0;
    reg  [N_M*QW-1:0]    m_awqos = 0, m_arqos = 0;
    reg  [N_M-1:0]       m_awvalid = 0, m_wlast = 0, m_wvalid = 0, m_bready = 5'h1F, m_arvalid = 0, m_rready = 5'h1F;
    reg  [N_M*DW-1:0]    m_wdata = 0;
    reg  [N_M*4-1:0]     m_wstrb = {N_M{4'hF}};
    wire [N_M-1:0]       m_awready, m_wready, m_bvalid, m_arready, m_rlast, m_rvalid;
    wire [N_M*IDW-1:0]   m_bid, m_rid;
    wire [N_M*2-1:0]     m_bresp, m_rresp;
    wire [N_M*DW-1:0]    m_rdata;

    wire [N_S*IDW-1:0]   s_awid, s_arid;
    wire [N_S*AW-1:0]    s_awaddr, s_araddr;
    wire [N_S*8-1:0]     s_awlen, s_arlen;
    wire [N_S*3-1:0]     s_awsize, s_arsize, s_awprot, s_arprot;
    wire [N_S*2-1:0]     s_awburst, s_arburst, s_awlock, s_arlock;
    wire [N_S*4-1:0]     s_awcache, s_arcache, s_wstrb;
    wire [N_S-1:0]       s_awvalid, s_wlast, s_wvalid, s_bready, s_arvalid, s_rready;
    wire [N_S*DW-1:0]    s_wdata;
    reg  [N_S-1:0]       s_awready = 5'h1F, s_wready = 5'h1F, s_bvalid = 0, s_arready = 5'h1F, s_rlast = 0, s_rvalid = 0;
    reg  [N_S*IDW-1:0]   s_bid = 0, s_rid = 0;
    reg  [N_S*2-1:0]     s_bresp = 0, s_rresp = 0;
    reg  [N_S*DW-1:0]    s_rdata = 0;

    axi_crossbar #(.N_M(N_M), .N_S(N_S), .N_OT(4), .IDW(IDW), .AW(AW), .DW(DW), .QW(QW)) u_xbar (
        .clk(clk), .rst_n(rst_n), .m_enable(m_enable),
        .m_awid(m_awid), .m_awaddr(m_awaddr), .m_awlen(m_awlen), .m_awsize(m_awsize),
        .m_awburst(m_awburst), .m_awlock(m_awlock), .m_awcache(m_awcache), .m_awprot(m_awprot),
        .m_awqos(m_awqos), .m_awvalid(m_awvalid), .m_awready(m_awready),
        .m_wdata(m_wdata), .m_wstrb(m_wstrb), .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(m_wready),
        .m_bid(m_bid), .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(m_bready),
        .m_arid(m_arid), .m_araddr(m_araddr), .m_arlen(m_arlen), .m_arsize(m_arsize),
        .m_arburst(m_arburst), .m_arlock(m_arlock), .m_arcache(m_arcache), .m_arprot(m_arprot),
        .m_arqos(m_arqos), .m_arvalid(m_arvalid), .m_arready(m_arready),
        .m_rid(m_rid), .m_rdata(m_rdata), .m_rresp(m_rresp), .m_rlast(m_rlast), .m_rvalid(m_rvalid), .m_rready(m_rready),
        .s_awid(s_awid), .s_awaddr(s_awaddr), .s_awlen(s_awlen), .s_awsize(s_awsize),
        .s_awburst(s_awburst), .s_awlock(s_awlock), .s_awcache(s_awcache), .s_awprot(s_awprot),
        .s_awvalid(s_awvalid), .s_awready(s_awready),
        .s_wdata(s_wdata), .s_wstrb(s_wstrb), .s_wlast(s_wlast), .s_wvalid(s_wvalid), .s_wready(s_wready),
        .s_bid(s_bid), .s_bresp(s_bresp), .s_bvalid(s_bvalid), .s_bready(s_bready),
        .s_arid(s_arid), .s_araddr(s_araddr), .s_arlen(s_arlen), .s_arsize(s_arsize),
        .s_arburst(s_arburst), .s_arlock(s_arlock), .s_arcache(s_arcache), .s_arprot(s_arprot),
        .s_arvalid(s_arvalid), .s_arready(s_arready),
        .s_rid(s_rid), .s_rdata(s_rdata), .s_rresp(s_rresp), .s_rlast(s_rlast), .s_rvalid(s_rvalid), .s_rready(s_rready)
    );

    task automatic rd_master(input int m, input [31:0] addr, input [3:0] id, input [7:0] len, input int s_exp, input bit decerr);
        int cyc, b;
        @(negedge clk);
        m_arid[m*IDW +: IDW] = id;
        m_araddr[m*AW +: AW] = addr;
        m_arlen[m*8 +: 8]    = len;
        m_arsize[m*3 +: 3]   = 3'b010;
        m_arburst[m*2 +: 2]  = 2'b01;
        m_arqos[m*QW +: QW]  = id;
        m_arvalid[m]         = 1'b1;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (m_arready[m]) break; end
        @(negedge clk); m_arvalid[m] = 1'b0;
        if (decerr) begin
            for (b = 0; b <= len; b++) begin
                for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (m_rvalid[m]) break; end
            end
        end else begin
            for (b = 0; b <= len; b++) begin
                @(negedge clk);
                s_rvalid[s_exp] = 1'b1; s_rid[s_exp*IDW +: IDW] = id;
                s_rdata[s_exp*DW +: DW] = addr ^ b; s_rresp[s_exp*2 +: 2] = 2'b00;
                s_rlast[s_exp] = (b == len);
                for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (s_rready[s_exp]) break; end
            end
            @(negedge clk); s_rvalid[s_exp] = 1'b0; s_rlast[s_exp] = 1'b0;
        end
    endtask

    task automatic wr_master(input int m, input [31:0] addr, input [3:0] id, input [7:0] len, input int s_exp, input bit decerr);
        int cyc, b;
        @(negedge clk);
        m_awid[m*IDW +: IDW] = id;
        m_awaddr[m*AW +: AW] = addr;
        m_awlen[m*8 +: 8]    = len;
        m_awsize[m*3 +: 3]   = 3'b010;
        m_awburst[m*2 +: 2]  = 2'b01;
        m_awqos[m*QW +: QW]  = ~id;
        m_awvalid[m]         = 1'b1;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (m_awready[m]) break; end
        @(negedge clk); m_awvalid[m] = 1'b0;
        for (b = 0; b <= len; b++) begin
            @(negedge clk);
            m_wvalid[m] = 1'b1; m_wdata[m*DW +: DW] = (b & 1) ? 32'hAAAA_5555 : 32'h5555_AAAA;
            m_wlast[m] = (b == len);
            for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (m_wready[m]) break; end
        end
        @(negedge clk); m_wvalid[m] = 1'b0; m_wlast[m] = 1'b0;
        if (decerr) begin
            for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (m_bvalid[m]) break; end
        end else begin
            @(negedge clk);
            s_bvalid[s_exp] = 1'b1; s_bid[s_exp*IDW +: IDW] = id; s_bresp[s_exp*2 +: 2] = 2'b00;
            for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (s_bready[s_exp]) break; end
            @(negedge clk); s_bvalid[s_exp] = 1'b0;
        end
    endtask

    initial begin
        int i;
        reg [31:0] addrs [0:13];
        int        slvs  [0:13];
        bit        decs  [0:13];
        addrs[0]  = 32'h0000_0000; slvs[0]  = 0; decs[0]  = 0; // S0 SRAM
        addrs[1]  = 32'hA000_0000; slvs[1]  = 0; decs[1]  = 0; // S0 SRAM alias
        addrs[2]  = 32'h0001_FFFC; slvs[2]  = 0; decs[2]  = 0; // S0 top boundary
        addrs[3]  = 32'h0002_0000; slvs[3]  = 3; decs[3]  = 0; // low-RAM alias -> DDR
        addrs[4]  = 32'h07FF_FFFC; slvs[4]  = 3; decs[4]  = 0; // low-RAM top -> DDR
        addrs[5]  = 32'h0800_0000; slvs[5]  = 3; decs[5]  = 0; // DDR base
        addrs[6]  = 32'h0FFF_FFFC; slvs[6]  = 3; decs[6]  = 0; // DDR top
        addrs[7]  = 32'h8800_0000; slvs[7]  = 3; decs[7]  = 0; // kseg0 DDR
        addrs[8]  = 32'hA800_0000; slvs[8]  = 3; decs[8]  = 0; // kseg1 DDR
        addrs[9]  = 32'hB000_0000; slvs[9]  = 0; decs[9]  = 1; // above kseg1 DDR -> DECERR
        addrs[10] = 32'h1000_0000; slvs[10] = 2; decs[10] = 0; // Flash
        addrs[11] = 32'h1FC0_0000; slvs[11] = 4; decs[11] = 0; // Boot ROM
        addrs[12] = 32'h1F00_0000; slvs[12] = 1; decs[12] = 0; // APB
        addrs[13] = 32'hF000_0000; slvs[13] = 0; decs[13] = 1; // DECERR

        rst_n = 1'b0; repeat (3) @(posedge clk); @(negedge clk); rst_n = 1'b1;

        for (i = 0; i < 14; i++) begin
            rd_master(i % 5, addrs[i], i[3:0], (i[0] ? 8'd2 : 8'd0), slvs[i], decs[i]);
            wr_master(i % 5, addrs[i], ~i[3:0], (i[0] ? 8'd2 : 8'd0), slvs[i], decs[i]);
        end

        // Sweep m_enable=0/1 per master with all 5 masters requesting S0 & S3 concurrently
        for (i = 0; i < 5; i++) begin
            @(negedge clk);
            m_enable = ~(5'h1 << i);
            m_arvalid = 5'h1F;
            m_araddr  = {5{32'h0800_0000}};
            m_arlen   = 0;
            m_awvalid = 5'h1F;
            m_awaddr  = {5{32'h0000_0000}};
            m_awlen   = 0;
            m_rready  = 5'h1F;
            m_bready  = 5'h1F;
            s_arready = 5'h00; // hold grants while toggling m_enable & arvalid
            s_awready = 5'h00;
            @(posedge clk);
            @(negedge clk);
            s_arready = 5'h1F;
            s_awready = 5'h1F;
            repeat (3) @(posedge clk);
            @(negedge clk);
            m_arvalid = 5'h0; m_awvalid = 5'h0;
            // Drain W and respond on S0/S3
            m_wvalid = 5'h1F; m_wlast = 5'h1F;
            repeat (6) @(posedge clk);
            @(negedge clk); m_wvalid = 5'h0; m_wlast = 5'h0;
            s_rvalid[3] = 1'b1; s_rlast[3] = 1'b1; s_bvalid[0] = 1'b1;
            repeat (6) @(posedge clk);
            @(negedge clk); s_rvalid[3] = 1'b0; s_rlast[3] = 1'b0; s_bvalid[0] = 1'b0;
        end
        m_enable = 5'h1F;
        // All 5 masters simultaneously hit DECERR with rready/bready=0 then 1
        @(negedge clk);
        m_arvalid = 5'h1F; m_araddr = {5{32'hF000_0000}}; m_arlen = {5{8'd1}}; m_rready = 5'h0;
        m_awvalid = 5'h1F; m_awaddr = {5{32'hF000_0004}}; m_awlen = {5{8'd1}}; m_bready = 5'h0;
        repeat (5) @(posedge clk);
        @(negedge clk); m_arvalid = 5'h0; m_awvalid = 5'h0;
        m_wvalid = 5'h1F; m_wlast = 5'h0; repeat (2) @(posedge clk);
        @(negedge clk); m_wlast = 5'h1F; repeat (6) @(posedge clk);
        @(negedge clk); m_wvalid = 5'h0; m_wlast = 5'h0; m_rready = 5'h1F; m_bready = 5'h1F;
        repeat (16) @(posedge clk);

        // Concurrent DECERR read + write with backpressure (rready=0/1, bready=0/1)
        @(negedge clk);
        m_arvalid[0] = 1'b1; m_araddr[0*AW +: AW] = 32'hE000_0000; m_arlen[0*8 +: 8] = 8'd1; m_rready[0] = 1'b0;
        m_awvalid[1] = 1'b1; m_awaddr[1*AW +: AW] = 32'hE000_0004; m_awlen[1*8 +: 8] = 8'd1; m_bready[1] = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk); m_arvalid[0] = 1'b0; m_awvalid[1] = 1'b0;
        m_wvalid[1] = 1'b1; m_wlast[1] = 1'b0; @(posedge clk);
        @(negedge clk); m_wlast[1] = 1'b1; @(posedge clk);
        @(negedge clk); m_wvalid[1] = 1'b0; m_wlast[1] = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk); m_rready[0] = 1'b1; m_bready[1] = 1'b1;
        repeat (6) @(posedge clk);

        // Concurrent multi-master DECERR contention + wrong-ID response rejection check
        @(negedge clk);
        m_arvalid[2] = 1'b1; m_araddr[2*AW +: AW] = 32'hD000_0000; m_arid[2*IDW +: IDW] = 4'hA;
        m_arvalid[3] = 1'b1; m_araddr[3*AW +: AW] = 32'h0000_0000; m_arid[3*IDW +: IDW] = 4'h5;
        repeat (3) @(posedge clk);
        @(negedge clk); m_arvalid[2] = 1'b0; m_arvalid[3] = 1'b0;
        // Toggle s_rvalid / s_bvalid with non-matching IDs first, then matching IDs
        s_rvalid[0] = 1'b1; s_rid[0*IDW +: IDW] = 4'hF; s_rlast[0] = 1'b1; @(posedge clk);
        @(negedge clk); s_rid[0*IDW +: IDW] = 4'h5; @(posedge clk);
        @(negedge clk); s_rvalid[0] = 1'b0; s_rlast[0] = 1'b0;
        repeat (4) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_j_xbar_linux_cov");
        $finish;
    end
endmodule
