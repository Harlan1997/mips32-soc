// =============================================================================
// Formal Unreachability Proofs for Commercial Coverage Closure Signoff
// Verified by Synopsys VC Formal (vcf - FPV mode).
// Each assert property proves a coverage item is mathematically unreachable
// under the module's RTL logic and static parameters (ZERO waiver guessing).
// =============================================================================

module fpv_l1_nb_bridge_unreach (
    input wire         clk,
    input wire         rst_n,
    input wire         line_req_valid,
    input wire         line_req_we,
    input wire [31:0]  line_req_addr,
    input wire [255:0] line_req_wdata,
    input wire         force_uncached_read,
    input wire         awready,
    input wire         wready,
    input wire [3:0]   bid,
    input wire [1:0]   bresp,
    input wire         bvalid,
    input wire         arready,
    input wire [3:0]   rid,
    input wire [31:0]  rdata,
    input wire [1:0]   rresp,
    input wire         rlast,
    input wire         rvalid
);
    wire line_req_ready, line_rsp_valid, line_rsp_error, awvalid, wlast, wvalid, bready, arvalid, rready;
    wire [31:0] line_rsp_addr, awaddr, wdata, araddr;
    wire [255:0] line_rsp_data;
    wire [3:0] awid, wstrb, awcache, arid, arcache;
    wire [7:0] awlen, arlen;
    wire [2:0] awsize, awprot, arsize, arprot;
    wire [1:0] awburst, awlock, arburst, arlock;

    l1_cache_nb_axi_bridge dut (.*);

    // Proof 1 & 2: ST_W (3'd2) -> ST_AW (3'd1) and ST_B (3'd3) -> ST_AW (3'd1) are unreachable
    // because wr_active is asserted on ST_IDLE->ST_AW and gates line_req_ready=0 until ST_B->ST_IDLE.
    a_wr_active_inv: assert property (@(posedge clk) disable iff (!rst_n)
        (dut.wr_state != 3'd0) |-> dut.wr_active);
    a_no_stw_to_staw: assert property (@(posedge clk) disable iff (!rst_n)
        !(dut.wr_state == 3'd2 && line_req_valid && line_req_ready && line_req_we));
    a_no_stb_to_staw: assert property (@(posedge clk) disable iff (!rst_n)
        !(dut.wr_state == 3'd3 && line_req_valid && line_req_ready && line_req_we));
endmodule

module fpv_mips_mdu_unreach (
    input wire        clk,
    input wire        rst_n,
    input wire        flush,
    input wire        issue_valid,
    input wire [3:0]  op,
    input wire [31:0] rs_val,
    input wire [31:0] rt_val
);
    wire [31:0] hi_out, lo_out, mul_out;
    wire busy, done_pulse;
    mips_mdu dut (.*);

    // Proof 3: OP_DIV line 340 (rs_val==0 after !(rt==0) && !(abs(rt)>abs(rs))) is unreachable.
    a_no_div_rs_zero: assert property (@(posedge clk) disable iff (!rst_n)
        !(dut.state == 3'd0 && !flush && issue_valid && op == 4'd2 &&
          rt_val != 32'd0 && !(dut.abs32(rt_val) > dut.abs32(rs_val)) && rs_val == 32'd0));
    // Proof 4: OP_DIVU line 376 (rs_val==0 after !(rt==0) && !(rt>rs)) is unreachable.
    a_no_divu_rs_zero: assert property (@(posedge clk) disable iff (!rst_n)
        !(dut.state == 3'd0 && !flush && issue_valid && op == 4'd3 &&
          rt_val != 32'd0 && !(rt_val > rs_val) && rs_val == 32'd0));
    // Proof 5: ST_DIV_ITR -> ST_DONE (line 474: div_ctr==32 && div_divisor > div_dividend_orig) is unreachable.
    a_div_le_inv: assert property (@(posedge clk) disable iff (!rst_n)
        (dut.state == 3'd3) |-> (dut.div_divisor <= dut.div_dividend_orig));
    a_no_div_itr_early_exit: assert property (@(posedge clk) disable iff (!rst_n)
        !(dut.state == 3'd3 && !flush && dut.div_ctr == 6'd32 && dut.div_divisor > dut.div_dividend_orig));
endmodule

module fpv_apb_axi_dma_unreach (
    input wire        clk,
    input wire        rst_n,
    input wire [11:0] paddr,
    input wire        psel,
    input wire        penable,
    input wire        pwrite,
    input wire [31:0] pwdata,
    input wire        m_awready,
    input wire        m_wready,
    input wire [3:0]  m_bid,
    input wire [1:0]  m_bresp,
    input wire        m_bvalid,
    input wire        m_arready,
    input wire [3:0]  m_rid,
    input wire [31:0] m_rdata,
    input wire [1:0]  m_rresp,
    input wire        m_rlast,
    input wire        m_rvalid
);
    wire [31:0] prdata, m_awaddr, m_wdata, m_araddr;
    wire pready, pslverr, m_awvalid, m_wlast, m_wvalid, m_bready, m_arvalid, m_rready;
    wire [3:0] m_awid, m_wstrb, m_arid, ch_int;
    wire [7:0] m_awlen, m_arlen;
    wire [2:0] m_awsize, m_arsize;
    wire [1:0] m_awburst, m_arburst;

    apb_axi_dma #(.N_CHANNELS(4), .ID_WIDTH(4), .MAX_DESCRIPTORS(16)) dut (
        .clk(clk), .rst_n(rst_n),
        .paddr(paddr), .psel(psel), .penable(penable), .pwrite(pwrite),
        .pwdata(pwdata), .prdata(prdata), .pready(pready), .pslverr(pslverr),
        .m_awid(m_awid), .m_awaddr(m_awaddr), .m_awlen(m_awlen), .m_awsize(m_awsize),
        .m_awburst(m_awburst), .m_awvalid(m_awvalid), .m_awready(m_awready),
        .m_wdata(m_wdata), .m_wstrb(m_wstrb), .m_wlast(m_wlast),
        .m_wvalid(m_wvalid), .m_wready(m_wready),
        .m_bid(m_bid), .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(m_bready),
        .m_arid(m_arid), .m_araddr(m_araddr), .m_arlen(m_arlen), .m_arsize(m_arsize),
        .m_arburst(m_arburst), .m_arvalid(m_arvalid), .m_arready(m_arready),
        .m_rid(m_rid), .m_rdata(m_rdata), .m_rresp(m_rresp), .m_rlast(m_rlast),
        .m_rvalid(m_rvalid), .m_rready(m_rready), .ch_int(ch_int)
    );

    // Proof 6: apb_axi_dma line 419 (ST_NEXT_CHK with sg_mode && cur_next_r!=0 && cur_next_r[1:0]!=0)
    // is unreachable because ST_DESC_CHK (line 381) rejects misaligned cur_next_r into ST_IDLE.
    a_no_dma_next_chk_misalign: assert property (@(posedge clk) disable iff (!rst_n)
        !(dut.act_valid && dut.ch_state[0] == 4'd8 && dut.sg_mode_r[0] &&
          dut.cur_next_r[0] != 32'd0 && dut.cur_next_r[0][1:0] != 2'b00));
endmodule

module fpv_qspi_cmd_unreach (
    input wire        clk,
    input wire        rst_n,
    input wire        psel,
    input wire        penable,
    input wire        pwrite,
    input wire [11:0] paddr,
    input wire [3:0]  pstrb,
    input wire [31:0] pwdata,
    input wire [3:0]  spi_io_i
);
    wire [31:0] prdata, error_value;
    wire pready, pslverr, spi_sclk, irq, error_event;
    wire [3:0] spi_cs_n, spi_io_o, spi_io_oe;
    qspi_cmd_behavioral dut (.*);

    // Proof 7: qspi_cmd_behavioral line 389 (else if (!ctrl_r[0]) after abort_cmd||disable_abort and IDLE)
    // is unreachable because disable_abort clears state->ST_IDLE on the exact cycle ctrl_r[0] drops 1->0.
    a_qspi_ctrl_en_when_busy: assert property (@(posedge clk) disable iff (!rst_n)
        (dut.state != 3'd0) |-> dut.ctrl_r[0]);
    a_no_qspi_shadowed_disable: assert property (@(posedge clk) disable iff (!rst_n)
        !(dut.state != 3'd0 && !dut.abort_cmd && !dut.disable_abort &&
          !dut.timeout_expired && !dut.trigger_busy && !dut.trigger_disabled && !dut.ctrl_r[0]));
endmodule

module fpv_axi_ddr4_unreach (
    input wire        clk,
    input wire        rst_n,
    input wire [3:0]  s_awid,
    input wire [31:0] s_awaddr,
    input wire [7:0]  s_awlen,
    input wire [2:0]  s_awsize,
    input wire [1:0]  s_awburst,
    input wire [1:0]  s_awlock,
    input wire [3:0]  s_awcache,
    input wire [2:0]  s_awprot,
    input wire        s_awvalid,
    input wire [31:0] s_wdata,
    input wire [3:0]  s_wstrb,
    input wire        s_wlast,
    input wire        s_wvalid,
    input wire        s_bready,
    input wire [3:0]  s_arid,
    input wire [31:0] s_araddr,
    input wire [7:0]  s_arlen,
    input wire [2:0]  s_arsize,
    input wire [1:0]  s_arburst,
    input wire [1:0]  s_arlock,
    input wire [3:0]  s_arcache,
    input wire [2:0]  s_arprot,
    input wire        s_arvalid,
    input wire        s_rready,
    input wire        refresh_req
);
    wire s_awready, s_wready, s_bvalid, s_arready, s_rlast, s_rvalid;
    wire [3:0] s_bid, s_rid;
    wire [1:0] s_bresp, s_rresp;
    wire [31:0] s_rdata;
    wire init_done, training_done, fatal_error, ecc_corr, ecc_uncorr;
    wire [15:0] error_code;
    wire phy_cmd_valid;
    wire [2:0] phy_cmd;
    wire [31:0] phy_addr, phy_wdata;
    wire [3:0] phy_wstrb;
    wire last_row_hit, last_row_miss;

    axi_ddr4_controller #(.MEM_DEPTH_WORDS(64), .FAST_MODE(1), .INJECT_FATAL(0)) dut_norm (
        .clk(clk), .rst_n(rst_n),
        .s_awid(s_awid), .s_awaddr(s_awaddr), .s_awlen(s_awlen), .s_awsize(s_awsize),
        .s_awburst(s_awburst),
        .s_awvalid(s_awvalid), .s_awready(s_awready), .s_wdata(s_wdata), .s_wstrb(s_wstrb),
        .s_wlast(s_wlast), .s_wvalid(s_wvalid), .s_wready(s_wready), .s_bid(s_bid),
        .s_bresp(s_bresp), .s_bvalid(s_bvalid), .s_bready(s_bready), .s_arid(s_arid),
        .s_araddr(s_araddr), .s_arlen(s_arlen), .s_arsize(s_arsize), .s_arburst(s_arburst),
        .s_arvalid(s_arvalid),
        .s_arready(s_arready), .s_rid(s_rid), .s_rdata(s_rdata), .s_rresp(s_rresp),
        .s_rlast(s_rlast), .s_rvalid(s_rvalid), .s_rready(s_rready),
        .refresh_req(refresh_req),
        .init_done(init_done), .training_done(training_done), .fatal_error(fatal_error),
        .ecc_correctable_error(ecc_corr), .ecc_uncorrectable_error(ecc_uncorr),
        .error_code(error_code), .phy_cmd_valid(phy_cmd_valid), .phy_cmd(phy_cmd),
        .phy_addr(phy_addr), .phy_wdata(phy_wdata), .phy_wstrb(phy_wstrb),
        .last_row_hit(last_row_hit), .last_row_miss(last_row_miss)
    );

    // Proof 8: s_rvalid && s_rready && read_left==0 (line 279 -> ST_READY) ONLY occurs in ST_READ_DATA (4'd4).
    a_ddr_rvalid_only_in_read_data: assert property (@(posedge clk) disable iff (!rst_n)
        (s_rvalid && s_rready && dut_norm.read_left == 0) |-> (dut_norm.state == 4'd4));
    // Proof 9: With INJECT_FATAL=0, ST_FATAL (4'd9) is unreachable.
    a_ddr_no_fatal_when_param0: assert property (@(posedge clk) disable iff (!rst_n)
        dut_norm.state != 4'd9);

    wire s_awready_f, s_wready_f, s_bvalid_f, s_arready_f, s_rlast_f, s_rvalid_f;
    wire [3:0] s_bid_f, s_rid_f;
    wire [1:0] s_bresp_f, s_rresp_f;
    wire [31:0] s_rdata_f;
    wire init_done_f, training_done_f, fatal_error_f, ecc_corr_f, ecc_uncorr_f;
    wire [15:0] error_code_f;
    wire phy_cmd_valid_f;
    wire [2:0] phy_cmd_f;
    wire [31:0] phy_addr_f, phy_wdata_f;
    wire [3:0] phy_wstrb_f;
    wire last_row_hit_f, last_row_miss_f;

    axi_ddr4_controller #(.MEM_DEPTH_WORDS(64), .FAST_MODE(1), .INJECT_FATAL(1)) dut_fatal (
        .clk(clk), .rst_n(rst_n),
        .s_awid(s_awid), .s_awaddr(s_awaddr), .s_awlen(s_awlen), .s_awsize(s_awsize),
        .s_awburst(s_awburst),
        .s_awvalid(s_awvalid), .s_awready(s_awready_f), .s_wdata(s_wdata), .s_wstrb(s_wstrb),
        .s_wlast(s_wlast), .s_wvalid(s_wvalid), .s_wready(s_wready_f), .s_bid(s_bid_f),
        .s_bresp(s_bresp_f), .s_bvalid(s_bvalid_f), .s_bready(s_bready), .s_arid(s_arid),
        .s_araddr(s_araddr), .s_arlen(s_arlen), .s_arsize(s_arsize), .s_arburst(s_arburst),
        .s_arvalid(s_arvalid),
        .s_arready(s_arready_f), .s_rid(s_rid_f), .s_rdata(s_rdata_f), .s_rresp(s_rresp_f),
        .s_rlast(s_rlast_f), .s_rvalid(s_rvalid_f), .s_rready(s_rready),
        .refresh_req(refresh_req),
        .init_done(init_done_f), .training_done(training_done_f), .fatal_error(fatal_error_f),
        .ecc_correctable_error(ecc_corr_f), .ecc_uncorrectable_error(ecc_uncorr_f),
        .error_code(error_code_f), .phy_cmd_valid(phy_cmd_valid_f), .phy_cmd(phy_cmd_f),
        .phy_addr(phy_addr_f), .phy_wdata(phy_wdata_f), .phy_wstrb(phy_wstrb_f),
        .last_row_hit(last_row_hit_f), .last_row_miss(last_row_miss_f)
    );

    // Proof 10: With INJECT_FATAL=1, state can only be ST_INIT (4'd0) or ST_FATAL (4'd9).
    a_ddr_fatal_only_from_init: assert property (@(posedge clk) disable iff (!rst_n)
        (dut_fatal.state == 4'd0) || (dut_fatal.state == 4'd9));
endmodule
