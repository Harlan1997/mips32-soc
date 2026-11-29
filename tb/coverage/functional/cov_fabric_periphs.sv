`ifndef COV_FABRIC_PERIPHS_SV
`define COV_FABRIC_PERIPHS_SV

module cov_fabric_xbar (
    input logic       clk,
    input logic       rst_n,
    input logic [4:0] m_arvalid,
    input logic [4:0] m_arready,
    input logic [4:0] m_awvalid,
    input logic [4:0] m_awready,
    input logic [4:0] m_rvalid,
    input logic [9:0] m_rresp,
    input logic [4:0] m_bvalid,
    input logic [9:0] m_bresp,
    input logic       dec_rvalid,
    input logic       dec_bvalid
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_periph_holders h;
            h = cov_hub::get_periph();
            if (m_arvalid != 5'd0) h.xb_mar = $countones(m_arvalid);
            if (m_awvalid != 5'd0) h.xb_maw = $countones(m_awvalid);
            h.xb_bp = {|(m_arvalid & ~m_arready), |(m_awvalid & ~m_awready)};
            if (dec_rvalid || dec_bvalid) h.xb_dec = {dec_rvalid, dec_bvalid};
            h.fabric_xbar_cg.sample();
        end
    end
endmodule

module cov_ddr4_ctrl (
    input logic       clk,
    input logic       rst_n,
    input logic       s_awvalid,
    input logic       s_awready,
    input logic       s_arvalid,
    input logic       s_arready,
    input logic [7:0] s_awlen,
    input logic [7:0] s_arlen,
    input logic       refresh_busy,
    input logic       init_done,
    input logic       fatal_error,
    input logic       ecc_correctable_error,
    input logic       ecc_uncorrectable_error
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_periph_holders h;
            h = cov_hub::get_periph();
            if (s_awvalid && s_awready) h.ddr_wrb = (s_awlen == 8'd0);
            if (s_arvalid && s_arready) h.ddr_rdb = (s_arlen == 8'd0);
            if (init_done) h.ddr_ecc = {ecc_correctable_error, ecc_uncorrectable_error};
            h.ddr_st = {init_done, refresh_busy, fatal_error};
            h.periph_ddr4_cg.sample();
        end
    end
endmodule

module cov_qspi_xip (
    input logic       clk,
    input logic       rst_n,
    input logic       s_arvalid,
    input logic       s_arready,
    input logic [7:0] s_arlen,
    input logic       s_rvalid,
    input logic [1:0] s_rresp,
    input logic [3:0] state,
    input logic       retry_request,
    input logic       retry_terminal_error
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_periph_holders h;
            h = cov_hub::get_periph();
            if (s_arvalid && s_arready) h.q_len  = (s_arlen == 8'd0);
            if (s_rvalid)               h.q_resp = s_rresp;
            if (retry_request || retry_terminal_error) h.q_retry = {retry_request, retry_terminal_error};
            h.periph_qspi_cg.sample();
        end
    end
endmodule

module cov_dma (
    input logic       clk,
    input logic       rst_n,
    input logic       m_awvalid,
    input logic       m_arvalid,
    input logic       m_bvalid,
    input logic [1:0] m_bresp,
    input logic       m_rvalid,
    input logic [1:0] m_rresp,
    input logic [3:0] ch_int
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1 && (m_bvalid || m_rvalid || (ch_int != 4'd0))) begin
            cov_periph_holders h;
            h = cov_hub::get_periph();
            if (m_bvalid) h.dm_br = m_bresp;
            if (m_rvalid) h.dm_rr = m_rresp;
            if (ch_int != 4'd0) h.dm_int = {|ch_int[0], |ch_int[1], |ch_int[2]};
            h.periph_dma_cg.sample();
        end
    end
endmodule

module cov_vic_uart_wdt (
    input logic        clk,
    input logic        rst_n,
    input logic        vic_irq,
    input logic [3:0]  vic_prio,
    input logic        uart_rx_irq,
    input logic        uart_tx_irq,
    input logic        uart_cts_n,
    input logic        wdt_reset
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_periph_holders h;
            h = cov_hub::get_periph();
            if (vic_irq) h.vic_p = vic_prio;
            if (uart_rx_irq || uart_tx_irq) h.u_ev = {uart_rx_irq, uart_tx_irq, uart_cts_n};
            h.wdt_rst = wdt_reset;
            h.periph_vic_wdt_uart_cg.sample();
        end
    end
endmodule

`endif
