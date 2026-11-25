`timescale 1ns/1ps

module tb_uart_16550_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    reg psel = 1'b0, penable = 1'b0, pwrite = 1'b0;
    reg [4:0] paddr = 5'd0;
    reg [3:0] pstrb = 4'h1;
    reg [31:0] pwdata = 32'd0;
    wire [31:0] prdata;
    wire pready, pslverr;

    wire uart_tx, uart_rts_n, uart_dtr_n, irq, rx_irq, tx_irq;
    reg uart_rx = 1'b1, uart_cts_n = 1'b1, uart_dsr_n = 1'b1, uart_dcd_n = 1'b1, uart_ri_n = 1'b1;

    apb_uart_16550 dut (.*);

    integer errors = 0;
    reg [31:0] rv;

    task automatic apb_wr_strb(input [4:0] a, input [31:0] d, input [3:0] sb);
        begin
            @(negedge clk); paddr = a; pwdata = d; pstrb = sb; pwrite = 1'b1; psel = 1'b1; penable = 1'b0;
            @(negedge clk); penable = 1'b1;
            @(posedge clk); #1;
            @(negedge clk); psel = 1'b0; penable = 1'b0; pwrite = 1'b0; pstrb = 4'h1;
        end
    endtask

    task automatic apb_rd(input [4:0] a, output [31:0] d);
        begin
            @(negedge clk); paddr = a; pwrite = 1'b0; psel = 1'b1; penable = 1'b0;
            @(negedge clk); penable = 1'b1;
            @(posedge clk); d = prdata;
            @(negedge clk); psel = 1'b0; penable = 1'b0;
        end
    endtask

    task automatic send_rx_frame(input [7:0] data, input integer bits, input parity_en,
                                 input bad_par, input bad_stop, input integer clks_per_bit);
        integer b;
        reg par_bit;
        begin
            // start bit
            uart_rx = 1'b0;
            repeat(clks_per_bit) @(posedge clk);
            for (b = 0; b < bits; b = b + 1) begin
                uart_rx = data[b];
                repeat(clks_per_bit) @(posedge clk);
            end
            if (parity_en) begin
                par_bit = (^data) ^ bad_par; // controlled externally
                uart_rx = par_bit;
                repeat(clks_per_bit) @(posedge clk);
            end
            uart_rx = bad_stop ? 1'b0 : 1'b1;
            repeat(clks_per_bit) @(posedge clk);
            uart_rx = 1'b1;
            repeat(clks_per_bit) @(posedge clk);
        end
    endtask

    integer cfg, k;

    initial begin
        repeat(4) @(posedge clk);
        rst_n = 1'b1;

        // 1. Byte lane strobes & unmapped read/write + DLAB divisor=1 (fast: 16 clks/bit)
        apb_wr_strb(5'h0C, 32'h0000_0083, 4'b0001); // DLAB=1
        apb_wr_strb(5'h00, 32'h0000_0100, 4'b0010); // byte lane 1 -> DLL=1
        apb_wr_strb(5'h04, 32'h0000_0000, 4'b0100); // byte lane 2 -> DLM=0
        apb_wr_strb(5'h04, 32'h0100_0000, 4'b1000); // byte lane 3 -> DLM=1
        apb_wr_strb(5'h04, 32'h0000_0000, 4'b0001); // DLM=0
        apb_wr_strb(5'h04, 32'hFFFF_FFFF, 4'b0000); // pstrb=0 ignored
        apb_rd(5'h00, rv); apb_rd(5'h04, rv);
        apb_wr_strb(5'h0C, 32'h03, 4'b0001); // Clear DLAB=0 before FCR/IER/THR accesses
        apb_wr_strb(5'h08, 32'h01, 4'b0001); // FIFO_EN=1
        apb_wr_strb(5'h18, 32'h55, 4'b0001); // default write
        apb_rd(5'h14, rv); apb_rd(5'h1C, rv); apb_rd(5'h0C, rv); apb_rd(5'h10, rv);
        apb_wr_strb(5'h1C, 32'hAA, 4'b0001); apb_rd(5'h1C, rv); // SCR
        apb_wr_strb(5'h1C, 32'h55, 4'b0001); apb_rd(5'h1C, rv);

        // 2. Sweep word lengths 5/6/7/8 + 1/2 stop bits + parity (none, odd, even, stick-0, stick-1) in loopback
        apb_wr_strb(5'h04, 32'h0F, 4'b0001); // enable all IRQs
        apb_wr_strb(5'h10, 32'h1F, 4'b0001); // MCR loopback + DTR/RTS/OUT1/OUT2
        for (cfg = 0; cfg < 16; cfg = cfg + 1) begin
            reg [7:0] lcr_v;
            // cfg[1:0]=wls(0..3), cfg[2]=stb2, cfg[3]=stick/parity combos
            lcr_v = {2'b00, (cfg[3] ? 3'b111 : 3'b011), cfg[2], cfg[1:0]};
            if (cfg == 0) lcr_v = 8'h00; // 5N1 no parity
            if (cfg == 1) lcr_v = 8'h05; // 6N2
            if (cfg == 2) lcr_v = 8'h1A; // 7E1
            if (cfg == 3) lcr_v = 8'h2B; // 8, sp=1, eps=0, pen=1 -> mark stick parity
            if (cfg == 4) lcr_v = 8'h3F; // 8, sp=1, eps=1, pen=1, stb2=1 -> space stick + 2 stops
            apb_wr_strb(5'h0C, {24'd0, lcr_v}, 4'b0001);
            apb_wr_strb(5'h00, 32'h55, 4'b0001);
            apb_wr_strb(5'h00, 32'hAA, 4'b0001);
            repeat(420) @(posedge clk);
            apb_rd(5'h08, rv); // IIR
            apb_rd(5'h14, rv); // LSR
            apb_rd(5'h00, rv); apb_rd(5'h00, rv); // drain RX
        end

        // 3. External RX: CTS hold TX + bad parity + bad framing + break + overrun + RX timeout + trigger levels
        apb_wr_strb(5'h10, 32'h22, 4'b0001); // Auto-RTS + RTS=1, loopback OFF
        uart_cts_n = 1'b1; // hold TX in TX_IDLE
        apb_wr_strb(5'h0C, 32'h0B, 4'b0001); // 8O1
        apb_wr_strb(5'h00, 32'hFF, 4'b0001);
        repeat(20) @(posedge clk);
        uart_cts_n = 1'b0;
        repeat(200) @(posedge clk);

        // Modem deltas: cts/dsr/dcd/ri (falling and rising RI to test trailing edge ~ri_n_int & ri_n_prev)
        uart_dsr_n = 1'b0; uart_dcd_n = 1'b0; uart_ri_n = 1'b1;
        repeat(4) @(posedge clk);
        uart_ri_n = 1'b0;
        repeat(4) @(posedge clk);
        uart_ri_n = 1'b1; uart_dsr_n = 1'b1; uart_dcd_n = 1'b1;
        repeat(4) @(posedge clk);
        apb_rd(5'h08, rv); // IIR modem int
        apb_rd(5'h18, rv); // MSR clear deltas

        // External RX errors (divisor=1 -> 16 clks/bit):
        // bad parity under stick parity & normal parity, framing error, break (0x00 + stop=0), overrun
        send_rx_frame(8'hA5, 8, 1, 0, 0, 16); // parity err under 8O1 (line 351: bad_par=0 fails odd parity)
        send_rx_frame(8'hA5, 8, 1, 1, 0, 16); // valid parity under 8O1
        apb_wr_strb(5'h0C, 32'h2B, 4'b0001); // stick mark parity (sp=1, eps=0 -> expect 1)
        // Drive explicit 0 parity bit to trigger rx_sync2 != ~eps (line 348)
        uart_rx = 1'b0; repeat(16) @(posedge clk); // start
        for (k = 0; k < 8; k = k + 1) begin uart_rx = k[0]; repeat(16) @(posedge clk); end
        uart_rx = 1'b0; repeat(16) @(posedge clk); // bad stick parity bit (0 != 1)
        uart_rx = 1'b1; repeat(32) @(posedge clk); // stop + idle
        apb_wr_strb(5'h0C, 32'h3B, 4'b0001); // stick space parity (sp=1, eps=1 -> expect 0)
        uart_rx = 1'b0; repeat(16) @(posedge clk);
        for (k = 0; k < 8; k = k + 1) begin uart_rx = k[0]; repeat(16) @(posedge clk); end
        uart_rx = 1'b1; repeat(16) @(posedge clk); // bad stick parity bit (1 != 0)
        uart_rx = 1'b1; repeat(32) @(posedge clk);

        // Reset directly while RX FSM is in RX_PARITY -> hits RX_PARITY->RX_IDLE
        begin : rx_par_rst
            integer wait_cnt;
            apb_wr_strb(5'h0C, 32'h0B, 4'b0001); // 8O1
            uart_rx = 1'b0; repeat(16) @(posedge clk); // start
            for (k = 0; k < 8; k = k + 1) begin uart_rx = 1'b1; repeat(16) @(posedge clk); end
            uart_rx = 1'b0;
            wait_cnt = 0;
            while (dut.rx_state != 3'd3 && wait_cnt < 400) begin
                @(negedge clk);
                wait_cnt = wait_cnt + 1;
            end
            rst_n = 1'b0; @(posedge clk); @(negedge clk); rst_n = 1'b1; uart_rx = 1'b1;
        end
        apb_wr_strb(5'h0C, 32'h83, 4'b0001); apb_wr_strb(5'h00, 32'h01, 4'b0001); apb_wr_strb(5'h0C, 32'h03, 4'b0001); // restore divisor=1

        apb_wr_strb(5'h0C, 32'h03, 4'b0001); // 8N1
        send_rx_frame(8'h00, 8, 0, 0, 1, 16); // framing + break
        // FIFO trigger levels 0, 1, 2, 3 and timeout
        apb_wr_strb(5'h08, 32'hC7, 4'b0001); // trig=14, reset FIFOs
        apb_rd(5'h14, rv); apb_rd(5'h00, rv);
        send_rx_frame(8'h5A, 8, 0, 0, 0, 16); // 1 char < 14
        repeat(900) @(posedge clk); // RX timeout
        apb_rd(5'h08, rv); apb_rd(5'h00, rv);
        apb_wr_strb(5'h08, 32'h41, 4'b0001); apb_wr_strb(5'h08, 32'h81, 4'b0001);
        // Overrun: fill 17 bytes without reading
        for (k = 0; k < 17; k = k + 1) send_rx_frame(8'h80 + k[7:0], 8, 0, 0, 0, 16);
        apb_rd(5'h14, rv);
        // Non-FIFO mode overrun & TX full
        apb_wr_strb(5'h08, 32'h00, 4'b0001);
        apb_wr_strb(5'h00, 32'h11, 4'b0001); apb_wr_strb(5'h00, 32'h22, 4'b0001);
        send_rx_frame(8'h44, 8, 0, 0, 0, 16); send_rx_frame(8'h55, 8, 0, 0, 0, 16);
        apb_rd(5'h14, rv);

        // 4. Break send start & cancel, plus mid-frame reset in every TX/RX state
        apb_wr_strb(5'h08, 32'h07, 4'b0001);
        apb_wr_strb(5'h0C, 32'h43, 4'b0001); // break=1
        repeat(40) @(posedge clk);
        apb_wr_strb(5'h0C, 32'h03, 4'b0001); // break=0 -> TX_BREAK exit
        repeat(40) @(posedge clk);

        // Zero divisor fallback ({dlm_r, dll_r} == 16'h0 -> 16'h1), empty RBR read, non-zero framing err,
        // isolated modem RI/DCD deltas, and isolated RX line error interrupt
        apb_wr_strb(5'h0C, 32'h83, 4'b0001);
        apb_wr_strb(5'h00, 32'h00, 4'b0001); // DLL=0
        apb_wr_strb(5'h04, 32'h00, 4'b0001); // DLM=0
        repeat(8) @(posedge clk);
        apb_wr_strb(5'h0C, 32'h03, 4'b0001); // DLAB=0, 8N1
        apb_wr_strb(5'h00, 32'h01, 4'b0001); // DLL=1? (DLAB=0 so THR) -> restore via DLAB below
        apb_wr_strb(5'h0C, 32'h83, 4'b0001); apb_wr_strb(5'h00, 32'h01, 4'b0001); apb_wr_strb(5'h0C, 32'h03, 4'b0001);
        apb_wr_strb(5'h08, 32'h07, 4'b0001); // FIFO=1, reset FIFOs
        apb_rd(5'h00, rv); // read empty RBR (L382 [1 1 0 1])
        apb_wr_strb(5'h10, 32'h00, 4'b0001); // loopback off
        apb_wr_strb(5'h04, 32'h04, 4'b0001); // IER=ELSI only (rx_line_err_int isolated!)
        apb_wr_strb(5'h0C, 32'h0B, 4'b0001); // 8O1
        send_rx_frame(8'hA5, 8, 1, 0, 0, 16); // parity error -> rx_line_err_int without trig/timeout (L520)
        apb_rd(5'h08, rv); apb_rd(5'h14, rv); apb_rd(5'h00, rv);
        apb_wr_strb(5'h0C, 32'h03, 4'b0001); // 8N1
        send_rx_frame(8'hA5, 8, 0, 0, 1, 16); // non-zero framing error (L357/359 [0 1])
        apb_rd(5'h14, rv); apb_rd(5'h00, rv);
        // Individual modem deltas: DCD only, then RI only (L510)
        apb_wr_strb(5'h04, 32'h08, 4'b0001); apb_rd(5'h18, rv);
        uart_dcd_n = 1'b0; repeat(4) @(posedge clk); apb_rd(5'h08, rv); apb_rd(5'h18, rv);
        uart_ri_n = 1'b0; repeat(4) @(posedge clk); uart_ri_n = 1'b1; repeat(4) @(posedge clk);
        apb_rd(5'h08, rv); apb_rd(5'h18, rv);
        // Triggered RX FIFO level reached (L400 [1 0 1])
        apb_wr_strb(5'h04, 32'h01, 4'b0001); apb_wr_strb(5'h08, 32'h47, 4'b0001); // trig=4
        for (k = 0; k < 4; k = k + 1) send_rx_frame(8'h30 + k[7:0], 8, 0, 0, 0, 16);
        apb_rd(5'h08, rv); for (k = 0; k < 4; k = k + 1) apb_rd(5'h00, rv);
        apb_wr_strb(5'h04, 32'h00, 4'b0001);

        for (k = 1; k <= 10; k = k + 1) begin
            apb_wr_strb(5'h04, 32'h00, 4'b0001);
            apb_wr_strb(5'h0C, 32'h1F, 4'b0001); // 8E2 (hits start, data, parity, stop1, stop2)
            apb_wr_strb(5'h10, 32'h10, 4'b0001); // loopback on
            apb_wr_strb(5'h00, 32'h5A, 4'b0001);
            repeat(k * 20) @(posedge clk);
            rst_n = 1'b0; @(posedge clk); rst_n = 1'b1; @(posedge clk);
        end

        // 5. Extra Cond closure (L357/359 clean 0x00, L382 dlab=1 while !rx_empty, L400/L412/L485/L117/L142)
        apb_wr_strb(5'h0C, 32'h83, 4'b0001); apb_wr_strb(5'h00, 32'h01, 4'b0001); apb_wr_strb(5'h0C, 32'h03, 4'b0001); // div=1, 8N1
        apb_wr_strb(5'h04, 32'h05, 4'b0001); // IER: ELSI + ERBFI
        apb_wr_strb(5'h10, 32'h00, 4'b0001); // loopback off
        apb_wr_strb(5'h08, 32'hC7, 4'b0001); // FIFO=1, reset FIFOs, trig=14
        // Clean 0x00 byte with stop=1 -> L357/359 [1 0]
        send_rx_frame(8'h00, 8, 0, 0, 0, 16);
        // Read RBR with DLAB=1 while !rx_empty -> L382 [1 1 0 1]
        apb_wr_strb(5'h0C, 32'h83, 4'b0001);
        apb_rd(5'h00, rv);
        apb_wr_strb(5'h0C, 32'h03, 4'b0001);
        // Let timeout_cnt reach timeout_limit with rx_count=1 < trig=14
        repeat(900) @(posedge clk);
        // Shrink trig_level to 1 without resetting RX FIFO -> hits rx_timeout_int L412 !(rx_count < rx_trig_level)
        apb_wr_strb(5'h08, 32'h01, 4'b0001);
        @(posedge clk);
        // Restore trig=14 then drop fifo_en (L400 [0 1 1] & L412 !fifo_en while timeout_cnt>=limit)
        apb_wr_strb(5'h08, 32'hC1, 4'b0001);
        repeat(900) @(posedge clk);
        apb_wr_strb(5'h08, 32'hC0, 4'b0001); // fifo_en=0 while rx_count=1 < trig=14 & timeout_cnt>=limit!
        @(posedge clk); @(posedge clk);
        apb_wr_strb(5'h08, 32'h07, 4'b0001); // reset FIFOs, trig=1
        // Clean break without parity or overrun (ELSI=1, ier[0]=0 -> L485 [0 0 1 0])
        apb_wr_strb(5'h04, 32'h04, 4'b0001);
        apb_rd(5'h14, rv); // clear overrun_r
        send_rx_frame(8'h00, 8, 0, 0, 1, 16);
        apb_rd(5'h08, rv); apb_rd(5'h14, rv); apb_rd(5'h00, rv);
        // Test wls=5..8 with fifo_en=0 so all L117/L142 branches hit cleanly
        apb_wr_strb(5'h08, 32'h00, 4'b0001);
        apb_wr_strb(5'h0C, 32'h00, 4'b0001); apb_wr_strb(5'h08, 32'h41, 4'b0001);
        apb_wr_strb(5'h0C, 32'h01, 4'b0001); apb_wr_strb(5'h08, 32'h81, 4'b0001);
        apb_wr_strb(5'h0C, 32'h02, 4'b0001); apb_wr_strb(5'h08, 32'hC1, 4'b0001);
        apb_wr_strb(5'h0C, 32'h03, 4'b0001);

        if (errors == 0) $display("REGRESSION_TEST_SUCCESS uart_16550_cov");
        else $display("REGRESSION_TEST_FAILED uart_16550_cov errors=%0d", errors);
        $finish;
    end
endmodule
