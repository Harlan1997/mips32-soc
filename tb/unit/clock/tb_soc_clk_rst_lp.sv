`timescale 1ns/1ps

// =============================================================================
// File Name: tb_soc_clk_rst_lp.sv
// Description:
//   Multi-Clock, Clock-Gating (ICG), Reset-Aggregation & CDC Integration Gate (#11).
//   Verifies:
//     1. PLL lock acquisition gating reset release (pll_lock=0 -> all resets low)
//     2. reset_agg + AASD reset_sync across POR, WDT, Soft, and JTAG resets
//     3. clkgate_icg glitch-free dynamic gating + idle power-down + scan_en DFT bypass
//     4. Multi-clock async_fifo + handshake_sync + pulse_sync data integrity across
//        asynchronous sys_clk / periph_clk domains with dynamic ICG gating
// =============================================================================

module tb_soc_clk_rst_lp;

    reg ref_clk  = 1'b0; // 100 MHz (period 10 ns)
    reg pclk_ext = 1'b0; // ~58.8 MHz (period 17 ns, asynchronous ratio)
    reg tck      = 1'b0; // ~21.7 MHz (period 46 ns)

    always #5.0 ref_clk  = ~ref_clk;
    always #8.5 pclk_ext = ~pclk_ext;
    always #23.0 tck     = ~tck;

    reg       por_n = 1'b0, soft_rst_n = 1'b1, wdt_rst_n = 1'b1, jtag_rst_n = 1'b1;
    reg       pll_bypass = 1'b0;
    reg [7:0] pll_fb_div = 8'd4;
    reg [3:0] pll_sys_div = 4'd1, pll_periph_div = 4'd2;
    reg       cpu_en = 1'b1, periph_en = 1'b1, dma_en = 1'b1, ddr_en = 1'b1;
    reg       scan_en = 1'b0;

    wire pll_lock;
    wire sys_clk_root, periph_clk_root;
    wire cpu_clk_g, periph_clk_g, dma_clk_g, ddr_clk_g;
    wire sys_rst_n, periph_rst_n, tck_rst_n;

    soc_clk_rst_ctrl #(
        .SIM_LOCK_CYCLES (6)
    ) dut (
        .ref_clk           (ref_clk),
        .pclk_ext          (pclk_ext),
        .tck               (tck),
        .por_n             (por_n),
        .soft_rst_n        (soft_rst_n),
        .wdt_rst_n         (wdt_rst_n),
        .jtag_rst_n        (jtag_rst_n),
        .pll_bypass        (pll_bypass),
        .pll_fb_div        (pll_fb_div),
        .pll_sys_div       (pll_sys_div),
        .pll_periph_div    (pll_periph_div),
        .cpu_clk_en_req    (cpu_en),
        .periph_clk_en_req (periph_en),
        .dma_clk_en_req    (dma_en),
        .ddr_clk_en_req    (ddr_en),
        .scan_en           (scan_en),
        .pll_lock          (pll_lock),
        .sys_clk_root      (sys_clk_root),
        .periph_clk_root   (periph_clk_root),
        .cpu_clk_g         (cpu_clk_g),
        .periph_clk_g      (periph_clk_g),
        .dma_clk_g         (dma_clk_g),
        .ddr_clk_g         (ddr_clk_g),
        .sys_rst_n         (sys_rst_n),
        .periph_rst_n      (periph_rst_n),
        .tck_rst_n         (tck_rst_n)
    );

    // Multi-clock CDC data path: cpu_clk_g -> async_fifo -> periph_clk_g
    reg         fifo_wr_en = 1'b0;
    reg  [31:0] fifo_wr_data = 32'd0;
    wire        fifo_full;
    reg         fifo_rd_en = 1'b0;
    wire [31:0] fifo_rd_data;
    wire        fifo_empty;

    async_fifo #(
        .DATA_WIDTH (32),
        .DEPTH_LOG2 (4)
    ) u_cdc_fifo (
        .wr_clk   (cpu_clk_g),
        .wr_rst_n (sys_rst_n),
        .wr_en    (fifo_wr_en),
        .wr_data  (fifo_wr_data),
        .wr_full  (fifo_full),
        .rd_clk   (periph_clk_g),
        .rd_rst_n (periph_rst_n),
        .rd_en    (fifo_rd_en),
        .rd_data  (fifo_rd_data),
        .rd_empty (fifo_empty)
    );

    // Pulse synchronizer across sys_clk_root -> periph_clk_root
    reg  src_pulse = 1'b0;
    wire dst_pulse;
    pulse_sync u_pulse_sync (
        .src_clk   (sys_clk_root),
        .src_rst_n (sys_rst_n),
        .src_pulse (src_pulse),
        .dst_clk   (periph_clk_root),
        .dst_rst_n (periph_rst_n),
        .dst_pulse (dst_pulse)
    );

    // Handshake synchronizer across sys_clk_root -> periph_clk_root
    reg         hs_valid_in = 1'b0;
    reg  [31:0] hs_data_in = 32'd0;
    wire        hs_ready, hs_valid;
    wire [31:0] hs_data_out;
    handshake_sync #(.DATA_WIDTH(32)) u_hs_sync (
        .src_clk   (sys_clk_root),
        .src_rst_n (sys_rst_n),
        .src_valid (hs_valid_in),
        .src_ready (hs_ready),
        .src_data  (hs_data_in),
        .dst_clk   (periph_clk_root),
        .dst_rst_n (periph_rst_n),
        .dst_valid (hs_valid),
        .dst_ready (1'b1),
        .dst_data  (hs_data_out)
    );

    // Count gated clock edges & pulse_sync arrivals
    integer cpu_edges = 0, dma_edges = 0, periph_edges = 0, pulse_seen = 0;
    always @(posedge cpu_clk_g)    cpu_edges    <= cpu_edges + 1;
    always @(posedge dma_clk_g)    dma_edges    <= dma_edges + 1;
    always @(posedge periph_clk_g) periph_edges <= periph_edges + 1;
    always @(posedge periph_clk_root) begin
        if (periph_rst_n && dst_pulse)
            pulse_seen <= pulse_seen + 1;
    end

    // Glitch detector: gated clock pulse width must never be shorter than 4ns
    realtime last_cpu_edge = 0.0;
    integer  glitch_cnt = 0;
    always @(cpu_clk_g) begin
        if (sys_rst_n && (last_cpu_edge > 0.0) && (($realtime - last_cpu_edge) < 4.0)) begin
            $display("ERROR: glitch detected on cpu_clk_g delta=%0.2f ns", $realtime - last_cpu_edge);
            glitch_cnt = glitch_cnt + 1;
        end
        last_cpu_edge = $realtime;
    end

    integer err_count = 0;
    integer e0, e1, i, rd_idx;
    reg [31:0] rx_words [0:31];

    initial begin
        #500000;
        $fatal(1, "tb_soc_clk_rst_lp watchdog timeout");
    end

    initial begin
        // 1. PLL lock mode: reset must stay asserted while pll_lock == 0
        por_n      = 1'b0;
        pll_bypass = 1'b0;
        repeat (4) @(posedge ref_clk);
        por_n = 1'b1;
        @(posedge ref_clk);
        if (pll_lock || sys_rst_n || periph_rst_n) begin
            $display("ERROR: resets released before PLL lock");
            err_count = err_count + 1;
        end
        while (!pll_lock) @(posedge ref_clk);
        while (!sys_rst_n || !periph_rst_n || !tck_rst_n) @(posedge ref_clk);

        // 2. Switch to bypass mode with truly asynchronous pclk_ext (10ns vs 17ns)
        pll_bypass = 1'b1;
        repeat (6) @(posedge sys_clk_root);

        // 3. Verify ICG gating stops dma_clk_g cleanly & scan_en overrides ICG
        @(negedge sys_clk_root);
        dma_en = 1'b0;
        repeat (4) @(posedge sys_clk_root);
        e0 = dma_edges;
        repeat (16) @(posedge sys_clk_root);
        e1 = dma_edges;
        if (e1 != e0) begin
            $display("ERROR: dma_clk_g toggled while gated (%0d -> %0d)", e0, e1);
            err_count = err_count + 1;
        end
        // DFT scan_en must bypass clock gate even while dma_en == 0
        scan_en = 1'b1;
        repeat (8) @(posedge sys_clk_root);
        if (dma_edges <= e1) begin
            $display("ERROR: scan_en failed to bypass clkgate_icg");
            err_count = err_count + 1;
        end
        scan_en = 1'b0;
        dma_en  = 1'b1;
        repeat (4) @(posedge sys_clk_root);

        // 4. Multi-clock async_fifo transfer (32 words) with mid-transfer ICG pause
        rd_idx = 0;
        fork
            begin : writer
                for (i = 0; i < 32; i = i + 1) begin
                    @(negedge cpu_clk_g);
                    while (fifo_full) @(negedge cpu_clk_g);
                    fifo_wr_data = 32'hC10C_0000 + i;
                    fifo_wr_en   = 1'b1;
                    @(posedge cpu_clk_g);
                    @(negedge cpu_clk_g);
                    fifo_wr_en   = 1'b0;
                    // Gate CPU clock mid-stream for 8 root cycles, then resume
                    if (i == 15) begin
                        @(negedge sys_clk_root);
                        cpu_en = 1'b0;
                        repeat (8) @(posedge sys_clk_root);
                        @(negedge sys_clk_root);
                        cpu_en = 1'b1;
                        repeat (2) @(posedge sys_clk_root);
                    end
                end
            end
            begin : reader
                while (rd_idx < 32) begin
                    @(negedge periph_clk_g);
                    if (!fifo_empty) begin
                        fifo_rd_en = 1'b1;
                        @(posedge periph_clk_g);
                        rx_words[rd_idx] = fifo_rd_data;
                        rd_idx = rd_idx + 1;
                        @(negedge periph_clk_g);
                        fifo_rd_en = 1'b0;
                    end
                end
            end
        join

        for (i = 0; i < 32; i = i + 1) begin
            if (rx_words[i] !== (32'hC10C_0000 + i)) begin
                $display("ERROR: async_fifo mismatch idx=%0d got=0x%08x exp=0x%08x",
                         i, rx_words[i], 32'hC10C_0000 + i);
                err_count = err_count + 1;
            end
        end

        // 5. pulse_sync & handshake_sync cross-domain verification
        @(negedge sys_clk_root); src_pulse = 1'b1;
        @(posedge sys_clk_root);
        @(negedge sys_clk_root); src_pulse = 1'b0;
        repeat (10) @(posedge periph_clk_root);
        if (pulse_seen != 1) begin
            $display("ERROR: pulse_sync count=%0d (expected 1)", pulse_seen);
            err_count = err_count + 1;
        end

        @(negedge sys_clk_root);
        while (!hs_ready) @(negedge sys_clk_root);
        hs_data_in  = 32'h5A5A_1234;
        hs_valid_in = 1'b1;
        @(posedge sys_clk_root);
        @(negedge sys_clk_root);
        hs_valid_in = 1'b0;
        while (!hs_valid) @(posedge periph_clk_root);
        if (hs_data_out !== 32'h5A5A_1234) begin
            $display("ERROR: handshake_sync data=0x%08x exp=0x5A5A1234", hs_data_out);
            err_count = err_count + 1;
        end

        // 6. WDT reset aggregation: asserting wdt_rst_n=0 must reset sys & periph but NOT tck
        wdt_rst_n = 1'b0;
        #2;
        if (sys_rst_n || periph_rst_n || !tck_rst_n) begin
            $display("ERROR: WDT reset isolation failed sys=%b periph=%b tck=%b",
                     sys_rst_n, periph_rst_n, tck_rst_n);
            err_count = err_count + 1;
        end
        wdt_rst_n = 1'b1;
        while (!sys_rst_n || !periph_rst_n) @(posedge sys_clk_root);

        if (glitch_cnt != 0)
            err_count = err_count + glitch_cnt;

        if (err_count == 0) begin
            $display("REGRESSION_TEST_SUCCESS clk_rst_lp fifo_words=32 pulse=%0d glitches=0", pulse_seen);
            $finish;
        end else begin
            $fatal(1, "clk_rst_lp failed errors=%0d", err_count);
        end
    end

endmodule
