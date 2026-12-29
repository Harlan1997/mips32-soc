// =============================================================================
// Wave Y3 Formal Unreachability Proofs:
//   1. axi_crossbar (SERIALIZE_W_PER_MASTER=1): proves m2_aw_hs && m2_w_hs == 0
//      and no second m2_aw_hs while W pending (jointly with apb_axi_dma m_wlast=1
//      proves ALL of mips_soc_impl:902-932 unreachable!)
//   2. dcache (SCU MESI + non-SCU): targeted invariants with abstract SRAM stub
// =============================================================================

module fpv_xbar_serialize_unreach #(
    parameter integer N_M  = 2,
    parameter integer N_S  = 5,
    parameter integer N_OT = 2,
    parameter integer IDW  = 4,
    parameter integer AW   = 32,
    parameter integer DW   = 32,
    parameter integer QW   = 4
) (
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire [N_M-1:0]        m_enable,
    input  wire [N_M*IDW-1:0]    m_awid,
    input  wire [N_M*AW-1:0]     m_awaddr,
    input  wire [N_M*8-1:0]      m_awlen,
    input  wire [N_M*3-1:0]      m_awsize,
    input  wire [N_M*2-1:0]      m_awburst,
    input  wire [N_M*2-1:0]      m_awlock,
    input  wire [N_M*4-1:0]      m_awcache,
    input  wire [N_M*3-1:0]      m_awprot,
    input  wire [N_M*QW-1:0]     m_awqos,
    input  wire [N_M-1:0]        m_awvalid,
    input  wire [N_M*DW-1:0]     m_wdata,
    input  wire [N_M*(DW/8)-1:0] m_wstrb,
    input  wire [N_M-1:0]        m_wlast,
    input  wire [N_M-1:0]        m_wvalid,
    input  wire [N_M-1:0]        m_bready,
    input  wire [N_M*IDW-1:0]    m_arid,
    input  wire [N_M*AW-1:0]     m_araddr,
    input  wire [N_M*8-1:0]      m_arlen,
    input  wire [N_M*3-1:0]      m_arsize,
    input  wire [N_M*2-1:0]      m_arburst,
    input  wire [N_M*2-1:0]      m_arlock,
    input  wire [N_M*4-1:0]      m_arcache,
    input  wire [N_M*3-1:0]      m_arprot,
    input  wire [N_M*QW-1:0]     m_arqos,
    input  wire [N_M-1:0]        m_arvalid,
    input  wire [N_M-1:0]        m_rready,
    input  wire [N_S-1:0]        s_awready,
    input  wire [N_S-1:0]        s_wready,
    input  wire [N_S*IDW-1:0]    s_bid,
    input  wire [N_S*2-1:0]      s_bresp,
    input  wire [N_S-1:0]        s_bvalid,
    input  wire [N_S-1:0]        s_arready,
    input  wire [N_S*IDW-1:0]    s_rid,
    input  wire [N_S*DW-1:0]     s_rdata,
    input  wire [N_S*2-1:0]      s_rresp,
    input  wire [N_S-1:0]        s_rlast,
    input  wire [N_S-1:0]        s_rvalid
);
    wire [N_M-1:0]        m_awready, m_wready, m_bvalid, m_arready, m_rlast, m_rvalid;
    wire [N_M*IDW-1:0]    m_bid, m_rid;
    wire [N_M*2-1:0]      m_bresp, m_rresp;
    wire [N_M*DW-1:0]     m_rdata;
    wire [N_S*IDW-1:0]    s_awid, s_arid;
    wire [N_S*AW-1:0]     s_awaddr, s_araddr;
    wire [N_S*8-1:0]      s_awlen, s_arlen;
    wire [N_S*3-1:0]      s_awsize, s_awprot, s_arsize, s_arprot;
    wire [N_S*2-1:0]      s_awburst, s_awlock, s_arburst, s_arlock;
    wire [N_S*4-1:0]      s_awcache, s_arcache;
    wire [N_S-1:0]        s_awvalid, s_wlast, s_wvalid, s_bready, s_arvalid, s_rready;
    wire [N_S*DW-1:0]     s_wdata;
    wire [N_S*(DW/8)-1:0] s_wstrb;

    axi_crossbar #(
        .N_M(N_M), .N_S(N_S), .N_OT(N_OT), .IDW(IDW), .AW(AW), .DW(DW), .QW(QW),
        .SERIALIZE_W_PER_MASTER(1)
    ) dut (.*);

    // Track single-beat master invariant (m_wlast == 1 on every accepted W beat)
    assume_m0_wlast: assume property (@(posedge clk) disable iff (!rst_n) m_wlast[0] == 1'b1);
    reg aw_active_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) aw_active_q <= 1'b0;
        else if (aw_active_q && m_wvalid[0] && m_wready[0]) aw_active_q <= 1'b0;
        else if (!aw_active_q && m_awvalid[0] && m_awready[0]) aw_active_q <= 1'b1;
    end
    // With SERIALIZE_W_PER_MASTER=1:
    // 1. AW and W never handshake on the same cycle! (proves mips_soc_impl:929-932 unreachable!)
    a_ser_no_aw_w_same_cyc: assert property (@(posedge clk) disable iff (!rst_n)
        !(m_awvalid[0] && m_awready[0] && m_wvalid[0] && m_wready[0]));
    // 2. While W is pending, no second AW can handshake! (proves mips_soc_impl:902-925 unreachable!)
    a_ser_no_aw_while_w_pend: assert property (@(posedge clk) disable iff (!rst_n)
        !(aw_active_q && m_awvalid[0] && m_awready[0]));
endmodule

module fpv_dcache_fast_unreach (
    input wire         clk, rst_n, cpu_req, cpu_we, cpu_uncacheable, cpu_atomic,
    input wire [31:0]  cpu_addr, cpu_wdata, cache_op_addr, cache_tag_wdata, rdata, coh_snoop_addr,
    input wire [3:0]   cpu_be, bid, rid,
    input wire         sim_parity_inject_valid, sim_parity_inject_tag, sim_parity_inject_data,
    input wire [1:0]   sim_parity_inject_way, bresp, rresp, scu_resp_state, scu_snp_cmd,
    input wire [5:0]   sim_parity_inject_index,
    input wire         cache_op_valid, awready, wready, bvalid, arready, rlast, rvalid, coh_snoop_valid,
    input wire [4:0]   cache_op,
    input wire         scu_req_ready, scu_resp_valid, scu_resp_from_peer, scu_snp_valid,
    input wire [255:0] scu_resp_data,
    input wire [26:0]  scu_snp_addr
);
    wire [31:0] cpu_rdata, cache_tag_rdata, awaddr, wdata, araddr, coh_store_addr;
    wire cpu_addr_ok, cpu_data_ok, cpu_bus_error, cpu_cache_error, cache_op_ready, cache_op_done, cache_op_error;
    wire [3:0] awid, awcache, wstrb, arid, arcache; wire [7:0] awlen, arlen;
    wire [2:0] awsize, awprot, arsize, arprot; wire [1:0] awburst, awlock, arburst, arlock, scu_req_cmd;
    wire awvalid, wlast, wvalid, bready, arvalid, rready, coh_store_valid;
    wire scu_req_valid, scu_snp_resp_valid, scu_snp_resp_hit, scu_snp_resp_dirty;
    wire [26:0] scu_req_addr; wire [255:0] scu_req_wdata, scu_snp_resp_data;

    dcache #(.ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1)) dut (.*);

    a_dc_err_has_cep:       assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd12) |-> dut.cache_error_pending);
    a_dc_uc_wresp_bready:   assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd10) |-> bready);
    a_dc_wb_resp_bready:    assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd4)  |-> bready);
    a_dc_refill_rready:     assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd6)  |-> rready);
    a_dc_scu_store_mutex:   assert property (@(posedge clk) disable iff (!rst_n) !(scu_req_valid && coh_store_valid));
    a_dc_scu_ucwresp_mutex: assert property (@(posedge clk) disable iff (!rst_n) !(scu_req_valid && dut.state == 5'd10));
endmodule
