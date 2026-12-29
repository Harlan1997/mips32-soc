// =============================================================================
// Wave AA Formal Unreachability Proofs (small, fast, non-vacuous)
// =============================================================================

module fpv_axi2apb_bridge_unreach (
    input  wire        clk, rst_n,
    input  wire [3:0]  s_awid, s_wstrb, s_awcache, s_arid, s_arcache,
    input  wire [31:0] s_awaddr, s_wdata, s_araddr, prdata,
    input  wire [7:0]  s_awlen, s_arlen,
    input  wire [2:0]  s_awsize, s_awprot, s_arsize, s_arprot,
    input  wire [1:0]  s_awburst, s_awlock, s_arburst, s_arlock,
    input  wire        s_awvalid, s_wlast, s_wvalid, s_bready, s_arvalid, s_rready, pready, pslverr
);
    wire s_awready, s_wready, s_bvalid, s_arready, s_rlast, s_rvalid, psel, penable, pwrite;
    wire [3:0] s_bid, s_rid, pstrb; wire [1:0] s_bresp, s_rresp;
    wire [31:0] s_rdata, paddr, pwdata;
    axi2apb_bridge dut (.*);

    a_ab_wsetup_from_idle: assert property (@(posedge clk) disable iff (!rst_n)
        (dut.next_state == 3'd1) |-> (dut.state == 3'd0));
endmodule

module fpv_mips_rob_fifo_unreach (
    input wire clk, rst_n, stall, flush, complete_valid, complete_error,
    input wire [1:0] complete_tag, mem_mem_to_reg,
    input wire [31:0] complete_rdata, mem_rdata_fmt, mem_ex_out, mem_pc_plus_8, mem_inst, mem_val_rt,
    input wire [31:0] mem_delay_slot_next_pc, mem_delay_slot_branch_inst,
    input wire mem_alloc_valid, mem_ready_at_alloc, mem_mem_read, mem_mem_write,
    input wire [2:0] mem_mem_op, mem_cp0_sel, mem_tlb_op,
    input wire [4:0] mem_waddr, mem_rd_addr, mem_cp0_raddr, mem_except_code,
    input wire mem_reg_write, mem_cp0_we, mem_is_eret, mem_except_req, mem_except_is_data,
    input wire mem_except_is_tlb_refill, mem_bd
);
    wire [31:0] wb_rdata_fmt, wb_ex_out, wb_pc_plus_8, wb_inst, wb_val_rt, wb_delay_slot_next_pc, wb_delay_slot_branch_inst;
    wire wb_mem_read, wb_mem_write, wb_valid, wb_reg_write, wb_cp0_we, wb_is_eret, wb_except_req;
    wire wb_except_is_data, wb_except_is_tlb_refill, wb_bd, alloc_ready, head_ready, busy;
    wire [2:0] wb_mem_op, wb_cp0_sel, wb_tlb_op;
    wire [4:0] wb_waddr, wb_rd_addr, wb_cp0_raddr, wb_except_code;
    wire [1:0] wb_mem_to_reg, alloc_tag, wb_tag;
    mips_rob_fifo #(.DEPTH(4), .READY_AT_ALLOC(1'b1)) dut (.*);

    a_rob_no_cutthrough: assert property (@(posedge clk) disable iff (!rst_n)
        !dut.cutthrough_commit);
endmodule

module fpv_xbar_serialize_w4 #(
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

    assume_m0_wlast: assume property (@(posedge clk) disable iff (!rst_n) m_wlast[0] == 1'b1);
    reg aw_active_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) aw_active_q <= 1'b0;
        else if (aw_active_q && m_wvalid[0] && m_wready[0]) aw_active_q <= 1'b0;
        else if (!aw_active_q && m_awvalid[0] && m_awready[0] && !(m_wvalid[0] && m_wready[0])) aw_active_q <= 1'b1;
    end
    // With SERIALIZE_W_PER_MASTER=1 and m_wlast=1, no second AW completes while W is pending!
    a_ser_no_aw_while_w_pend: assert property (@(posedge clk) disable iff (!rst_n)
        !(aw_active_q && m_awvalid[0] && m_awready[0]));
endmodule
