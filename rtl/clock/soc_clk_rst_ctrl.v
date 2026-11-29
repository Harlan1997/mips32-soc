// =============================================================================
// File Name: soc_clk_rst_ctrl.v
// Design:    Multi-Clock, Clock-Gating (ICG) & Reset-Aggregation Controller (#11)
// Description:
//   Integrates the rtl/clock/ library primitives into a synthesizable SoC
//   clock/reset/low-power control unit:
//     - pll_wrapper: reference clock -> multi-domain divided clocks + pll_lock
//     - reset_agg:   combines POR, soft, WDT, JTAG resets & pll_lock gate
//     - reset_sync:  independent AASD reset synchronizers for sys/periph/jtag
//     - clkgate_icg: glitch-free registered-enable clock gates for CPU, Periph,
//                    DMA, and DDR domains with DFT scan_en bypass
//   Pure synthesizable RTL (0 initial blocks, 0 behavioral storage).
// =============================================================================

module soc_clk_rst_ctrl #(
    parameter integer SIM_LOCK_CYCLES = 8
) (
    input  wire       ref_clk,
    input  wire       pclk_ext,
    input  wire       tck,
    input  wire       por_n,
    input  wire       soft_rst_n,
    input  wire       wdt_rst_n,
    input  wire       jtag_rst_n,

    // PLL configuration
    input  wire       pll_bypass,
    input  wire [7:0] pll_fb_div,
    input  wire [3:0] pll_sys_div,
    input  wire [3:0] pll_periph_div,

    // Software/PMU clock-gate requests (registered internally before ICG)
    input  wire       cpu_clk_en_req,
    input  wire       periph_clk_en_req,
    input  wire       dma_clk_en_req,
    input  wire       ddr_clk_en_req,
    input  wire       scan_en,

    // Status
    output wire       pll_lock,

    // Ungated domain clocks
    output wire       sys_clk_root,
    output wire       periph_clk_root,

    // Gated domain clocks (glitch-free via clkgate_icg)
    output wire       cpu_clk_g,
    output wire       periph_clk_g,
    output wire       dma_clk_g,
    output wire       ddr_clk_g,

    // Synchronized per-domain active-low resets (AASD)
    output wire       sys_rst_n,
    output wire       periph_rst_n,
    output wire       tck_rst_n
);

    wire [3:0] pll_out_clk;
    pll_wrapper #(
        .OUT_DIVIDERS    (4),
        .SIM_LOCK_CYCLES (SIM_LOCK_CYCLES)
    ) u_pll (
        .ref_clk  (ref_clk),
        .rst_n    (por_n),
        .bypass   (pll_bypass),
        .fb_div   (pll_fb_div),
        .out0_div (pll_sys_div),
        .out1_div (pll_periph_div),
        .out2_div (4'd2),
        .out3_div (4'd4),
        .out_clk  (pll_out_clk),
        .lock     (pll_lock)
    );

    assign sys_clk_root    = pll_bypass ? ref_clk  : pll_out_clk[0];
    assign periph_clk_root = pll_bypass ? pclk_ext : pll_out_clk[1];

    wire sys_rst_agg_n;
    reset_agg u_sys_rst_agg (
        .por_n      (por_n),
        .soft_rst_n (soft_rst_n),
        .wdt_rst_n  (wdt_rst_n),
        .jtag_rst_n (jtag_rst_n),
        .pll_lock   (pll_lock),
        .agg_rst_n  (sys_rst_agg_n)
    );

    reset_sync #(.STAGES(3)) u_sys_rst_sync (
        .clk       (sys_clk_root),
        .rst_pre_n (sys_rst_agg_n),
        .rst_n     (sys_rst_n)
    );

    reset_sync #(.STAGES(3)) u_periph_rst_sync (
        .clk       (periph_clk_root),
        .rst_pre_n (sys_rst_agg_n),
        .rst_n     (periph_rst_n)
    );

    reset_sync #(.STAGES(2)) u_tck_rst_sync (
        .clk       (tck),
        .rst_pre_n (por_n & jtag_rst_n),
        .rst_n     (tck_rst_n)
    );

    // Register all ICG enable controls in their own clock domains to guarantee
    // glitch-free gating on clkgate_icg.
    reg cpu_clk_en_r;
    reg dma_clk_en_r;
    reg ddr_clk_en_r;
    always @(posedge sys_clk_root or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            cpu_clk_en_r <= 1'b1;
            dma_clk_en_r <= 1'b1;
            ddr_clk_en_r <= 1'b1;
        end else begin
            cpu_clk_en_r <= cpu_clk_en_req;
            dma_clk_en_r <= dma_clk_en_req;
            ddr_clk_en_r <= ddr_clk_en_req;
        end
    end

    reg periph_clk_en_r;
    always @(posedge periph_clk_root or negedge periph_rst_n) begin
        if (!periph_rst_n) begin
            periph_clk_en_r <= 1'b1;
        end else begin
            periph_clk_en_r <= periph_clk_en_req;
        end
    end

    clkgate_icg u_icg_cpu (
        .clk_in  (sys_clk_root),
        .enable  (cpu_clk_en_r),
        .test_en (scan_en),
        .clk_out (cpu_clk_g)
    );

    clkgate_icg u_icg_dma (
        .clk_in  (sys_clk_root),
        .enable  (dma_clk_en_r),
        .test_en (scan_en),
        .clk_out (dma_clk_g)
    );

    clkgate_icg u_icg_ddr (
        .clk_in  (sys_clk_root),
        .enable  (ddr_clk_en_r),
        .test_en (scan_en),
        .clk_out (ddr_clk_g)
    );

    clkgate_icg u_icg_periph (
        .clk_in  (periph_clk_root),
        .enable  (periph_clk_en_r),
        .test_en (scan_en),
        .clk_out (periph_clk_g)
    );

endmodule
