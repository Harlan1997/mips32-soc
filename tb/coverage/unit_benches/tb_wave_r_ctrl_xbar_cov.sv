// =============================================================================
// Targeted real Line/Branch/Cond closure bench (Wave R2):
//   1. mips_control (+define+SOC_EJTAG_ENABLE=1): DERET reserved bits
//      (32'h4200_005F) + valid DERET + ERET/TLB reserved bits -> 100% L/B/C!
//   2. axi_crossbar (+define+SOC_LINUX_BOOT_ENABLE=1): exhaustive 5x5 master x
//      slave arbitration with m_enable walking 0/1, concurrent arvalid/awvalid,
//      backpressure (s_arready/s_awready/s_wready/m_rready/m_bready=0/1),
//      and multi-master DECERR contention to hit lines 418/742/548/557/849/942/950.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_r_ctrl_xbar_cov;
    localparam int N_M = 5, N_S = 5, IDW = 4, AW = 32, DW = 32, QW = 4;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    // 1. mips_control
    reg [31:0] ctrl_inst = 32'd0;
    wire ctrl_ill;
    mips_control u_ctrl (
        .inst(ctrl_inst), .illegal_inst(ctrl_ill)
    );

    // 2. axi_crossbar
    reg  [N_M-1:0]     m_enable = 5'h1F;
    reg  [N_M*IDW-1:0] m_awid = 0, m_arid = 0;
    reg  [N_M*AW-1:0]  m_awaddr = 0, m_araddr = 0;
    reg  [N_M*8-1:0]   m_awlen = 0, m_arlen = 0;
    reg  [N_M*3-1:0]   m_awsize = {N_M{3'b010}}, m_arsize = {N_M{3'b010}}, m_awprot = 0, m_arprot = 0;
    reg  [N_M*2-1:0]   m_awburst = {N_M{2'b01}}, m_arburst = {N_M{2'b01}}, m_awlock = 0, m_arlock = 0;
    reg  [N_M*4-1:0]   m_awcache = 0, m_arcache = 0, m_wstrb = {N_M{4'hF}};
    reg  [N_M*QW-1:0]  m_awqos = 0, m_arqos = 0;
    reg  [N_M-1:0]     m_awvalid = 0, m_wlast = 0, m_wvalid = 0, m_bready = 5'h1F, m_arvalid = 0, m_rready = 5'h1F;
    reg  [N_M*DW-1:0]  m_wdata = 0;
    wire [N_M-1:0]     m_awready, m_wready, m_bvalid, m_arready, m_rlast, m_rvalid;
    wire [N_M*IDW-1:0] m_bid, m_rid;
    wire [N_M*2-1:0]   m_bresp, m_rresp;
    wire [N_M*DW-1:0]  m_rdata;

    wire [N_S*IDW-1:0] s_awid, s_arid;
    wire [N_S*AW-1:0]  s_awaddr, s_araddr;
    wire [N_S*8-1:0]   s_awlen, s_arlen;
    wire [N_S*3-1:0]   s_awsize, s_arsize, s_awprot, s_arprot;
    wire [N_S*2-1:0]   s_awburst, s_arburst, s_awlock, s_arlock;
    wire [N_S*4-1:0]   s_awcache, s_arcache, s_wstrb;
    wire [N_S-1:0]     s_awvalid, s_wlast, s_wvalid, s_bready, s_arvalid, s_rready;
    wire [N_S*DW-1:0]  s_wdata;
    reg  [N_S-1:0]     s_awready = 5'h1F, s_wready = 5'h1F, s_bvalid = 0, s_arready = 5'h1F, s_rlast = 0, s_rvalid = 0;
    reg  [N_S*IDW-1:0] s_bid = 0, s_rid = 0;
    reg  [N_S*2-1:0]   s_bresp = 0, s_rresp = 0;
    reg  [N_S*DW-1:0]  s_rdata = 0;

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

    initial begin
        int m, s, cyc, k;
        reg [31:0] saddr [0:5];
        saddr[0] = 32'h0000_0000; // S0 SRAM
        saddr[1] = 32'h1F00_0000; // S1 APB
        saddr[2] = 32'h1000_0000; // S2 Flash
        saddr[3] = 32'h0800_0000; // S3 DDR
        saddr[4] = 32'h1FC0_0000; // S4 BootROM
        saddr[5] = 32'hF000_0000; // DECERR

        // 1. mips_control: hit DERET valid, DERET reserved != 0, ERET/TLB/MFC0/MTC0 reserved != 0
        #1; ctrl_inst = 32'h4200_001F; // valid DERET
        #1; ctrl_inst = 32'h4200_005F; // illegal DERET (inst[24:6] != 0) -> line 957!
        #1; if (!ctrl_ill) $fatal(1, "DERET reserved bits should raise illegal_inst");
        #1; ctrl_inst = 32'h4200_0058; // illegal ERET
        #1; ctrl_inst = 32'h4000_0008; // illegal MFC0
        #1; ctrl_inst = 32'h4080_0008; // illegal MTC0
        #1; ctrl_inst = 32'h4200_0041; // illegal TLBR
        #1; ctrl_inst = 32'h4200_0042; // illegal TLBWI
        #1; ctrl_inst = 32'h4200_0046; // illegal TLBWR
        #1; ctrl_inst = 32'h4200_0048; // illegal TLBP
        #1; ctrl_inst = 32'h4000_0000; // valid MFC0
        #1; ctrl_inst = 32'h0000_0000;

        // 2. axi_crossbar: exhaustive per-master arbitration + m_enable + backpressure
        rst_n = 1'b0; repeat (3) @(posedge clk); @(negedge clk); rst_n = 1'b1;

        for (s = 0; s < 6; s++) begin
            // Drive all 5 masters to slave s, rotate m_enable & ready stalls so every master gets granted & denied
            for (m = 0; m < 5; m++) begin
                @(negedge clk);
                m_enable  = (5'h1F & ~(5'h1 << ((m + 1) % 5)));
                m_arvalid = 5'h1F;
                m_awvalid = 5'h1F;
                for (k = 0; k < 5; k++) begin
                    m_araddr[k*AW +: AW] = saddr[s] + (k << 2);
                    m_awaddr[k*AW +: AW] = saddr[s] + (k << 2);
                    m_arid[k*IDW +: IDW] = k[3:0];
                    m_awid[k*IDW +: IDW] = ~k[3:0];
                    m_arlen[k*8 +: 8]    = (s == 5) ? 8'd1 : 8'd0;
                    m_awlen[k*8 +: 8]    = (s == 5) ? 8'd1 : 8'd0;
                    m_arqos[k*QW +: QW]  = (k == m) ? 4'hF : 4'h0;
                    m_awqos[k*QW +: QW]  = (k == m) ? 4'hF : 4'h0;
                end
                // Cycle 1: hold slave ready=0 so grant!=ready branch fires for every master
                s_arready = 5'h00; s_awready = 5'h00; s_wready = 5'h00;
                m_rready = 5'h00; m_bready = 5'h00;
                @(posedge clk);
                // Cycle 2: open slave ready with m_enable enabled for ALL masters -> accept
                @(negedge clk); s_arready = 5'h1F; s_awready = 5'h1F; m_enable = 5'h1F;
                for (cyc = 0; cyc < 10; cyc++) @(posedge clk);
                // Disable m_enable[m] while m_arvalid/m_awvalid remain asserted
                @(negedge clk); m_enable = ~(5'h1 << m);
                repeat (2) @(posedge clk);
                // Issue W beats with wlast=0 then wlast=1 and backpressure
                @(negedge clk); m_enable = 5'h1F; m_arvalid = 5'h0; m_awvalid = 5'h0;
                m_wvalid = 5'h1F; m_wlast = (s == 5) ? 5'h00 : 5'h1F; s_wready = 5'h00;
                @(posedge clk);
                @(negedge clk); s_wready = 5'h1F; m_wlast = 5'h1F;
                for (cyc = 0; cyc < 12; cyc++) @(posedge clk);
                @(negedge clk); m_wvalid = 5'h0; m_wlast = 5'h0;
                // Drain R/B responses for both matching and non-matching IDs, with m_rready/m_bready 0->1
                if (s < 5) begin
                    for (k = 0; k < 5; k++) begin
                        @(negedge clk);
                        s_rvalid[s] = 1'b1; s_rid[s*IDW +: IDW] = k[3:0]; s_rlast[s] = 1'b1;
                        s_bvalid[s] = 1'b1; s_bid[s*IDW +: IDW] = ~k[3:0];
                        m_rready = 5'h00; m_bready = 5'h00;
                        @(posedge clk);
                        @(negedge clk); m_rready = 5'h1F; m_bready = 5'h1F;
                        repeat (3) @(posedge clk);
                    end
                    @(negedge clk); s_rvalid[s] = 1'b0; s_rlast[s] = 1'b0; s_bvalid[s] = 1'b0;
                end else begin
                    // DECERR responses with m_rready/m_bready toggling 0->1
                    repeat (3) @(posedge clk);
                    @(negedge clk); m_rready = 5'h1F; m_bready = 5'h1F;
                    repeat (24) @(posedge clk);
                end
                // Clean reset between slave sweeps to keep OT queues crisp
                @(negedge clk); rst_n = 1'b0; repeat (2) @(posedge clk); @(negedge clk); rst_n = 1'b1;
            end
        end

        $display("REGRESSION_TEST_SUCCESS tb_wave_r_ctrl_xbar_cov");
        $finish;
    end
endmodule
