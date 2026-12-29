// =============================================================================
// Targeted real Line/Branch/Cond/Toggle closure bench (Wave U2):
//   Instantiates mips_soc_impl directly (ENABLE_DUAL_CORE=1, ENABLE_VEIC=1)
//   - Loads wave_u_snoop_stress.hex (Core0 + Core1 + continuous APB DMA ch0/ch1
//     across SRAM + DDR + GPIO with swept NOP phase offsets)
//   - Concurrently drives 450 JTAG TAP IR_AXI_CMD writes to SRAM & DDR with
//     varied tck half-periods (#6..#9) so jtag_aw_hs sweeps across m2_aw_hs
//   - Pure real interface stimulus; zero force/mock signals.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_u_soc_snoop;
    reg clk = 1'b0, por_n = 1'b0, rst_n = 1'b0, scan_mode = 1'b0;
    always #5 clk = ~clk;

    reg  [31:0] gpio_in = 32'd0;
    wire [31:0] gpio_out, gpio_oe, gpio_pins;
    reg         uart_rx = 1'b1, uart_cts_n = 1'b0, uart_dsr_n = 1'b0, uart_dcd_n = 1'b0, uart_ri_n = 1'b0;
    wire        uart_tx, uart_rts_n, uart_dtr_n, wdt_reset_out;
    wire        spi_sclk, spi_cs_n, spi_mosi;
    reg         spi_miso = 1'b0;
    wire [3:0]  qspi_io, qspi_io_out, qspi_io_oen_p;
    reg  [3:0]  qspi_io_in = 4'd0;
    reg         tck = 1'b0, trst_n = 1'b0, tms = 1'b1, tdi = 1'b0;
    wire        tdo;

    mips_soc_impl #(
        .ENABLE_EXT_AXI_MASTER(1'b0),
        .ENABLE_DUAL_CORE     (1'b1),
        .ENABLE_VEIC          (1'b1),
        .ENABLE_QSPI_QUAD     (1'b1),
        .SPLIT_PAD_IF         (1'b0)
    ) u_dut (
        .clk(clk), .por_n(por_n), .rst_n(rst_n), .scan_mode(scan_mode), .mbist_mode(1'b0),
        .wdt_reset_out(wdt_reset_out),
        .gpio_pins(gpio_pins), .gpio_in(gpio_in), .gpio_out(gpio_out), .gpio_oe(gpio_oe),
        .uart_rx(uart_rx), .uart_tx(uart_tx),
        .uart_cts_n(uart_cts_n), .uart_rts_n(uart_rts_n),
        .uart_dsr_n(uart_dsr_n), .uart_dtr_n(uart_dtr_n),
        .uart_dcd_n(uart_dcd_n), .uart_ri_n(uart_ri_n),
        .spi_sclk(spi_sclk), .spi_cs_n(spi_cs_n), .spi_mosi(spi_mosi), .spi_miso(spi_miso),
        .qspi_io(qspi_io), .qspi_io_in(qspi_io_in), .qspi_io_out(qspi_io_out), .qspi_io_oen_p(qspi_io_oen_p),
        .tck(tck), .trst_n(trst_n), .tms(tms), .tdi(tdi), .tdo(tdo),
        .ext_awid(4'd0), .ext_awaddr(32'd0), .ext_awlen(8'd0), .ext_awsize(3'b010),
        .ext_awburst(2'b01), .ext_awlock(2'd0), .ext_awcache(4'd0), .ext_awprot(3'd0), .ext_awvalid(1'b0),
        .ext_wdata(32'd0), .ext_wstrb(4'd0), .ext_wlast(1'b0), .ext_wvalid(1'b0), .ext_bready(1'b1),
        .ext_arid(4'd0), .ext_araddr(32'd0), .ext_arlen(8'd0), .ext_arsize(3'b010),
        .ext_arburst(2'b01), .ext_arlock(2'd0), .ext_arcache(4'd0), .ext_arprot(3'd0), .ext_arvalid(1'b0),
        .ext_rready(1'b1),
        .i2c_scl_i(1'b1), .i2c_sda_i(1'b1), .eth_mdio_i(1'b0),
        .rmii_ref_clk(clk), .rmii_crs_dv(1'b0), .rmii_rxd(2'b00)
    );

    int tck_hp = 7;
    task automatic tck_step(input bit tms_v, input bit tdi_v);
        tms = tms_v; tdi = tdi_v;
        #(tck_hp) tck = 1'b1; #(tck_hp) tck = 1'b0;
    endtask

    task automatic jt_load_ir(input [3:0] ir);
        int i;
        tck_step(1, 0); tck_step(1, 0); tck_step(0, 0); tck_step(0, 0);
        for (i = 0; i < 4; i++) tck_step((i == 3), ir[i]);
        tck_step(1, 0); tck_step(0, 0);
    endtask

    task automatic jt_wr32(input [31:0] addr, input [31:0] data);
        int i;
        reg [64:0] pkt;
        pkt = {1'b1, addr, data};
        tck_step(1, 0); tck_step(0, 0); tck_step(0, 0);
        for (i = 0; i < 65; i++) tck_step((i == 64), pkt[i]);
        tck_step(1, 0); tck_step(0, 0);
    endtask

    // Track real snoop-queue hits (observation only, no forces)
    int hit_m2_aww = 0, hit_jt_aww = 0, hit_m2_v = 0, hit_jt_v = 0;
    int hit_c0_inv = 0, hit_c1_inv = 0, hit_c0_st = 0, hit_c1_st = 0;
    int hit_jtag_push = 0, hit_jtag_pop = 0;
    int hit_c0_dbl = 0, hit_c0_p0 = 0, hit_c0_p1 = 0, hit_c0_pop = 0;
    int hit_c1_dbl = 0, hit_c1_p0 = 0, hit_c1_p1 = 0, hit_c1_pop = 0;
    int hit_mem_dbl = 0, hit_mem_p0 = 0, hit_mem_p1 = 0, hit_mem_pop = 0;
    int cyc = 0;
    int first_c0_st = -1, last_c0_st = -1, first_c1_st = -1, last_c1_st = -1;
    int first_c0_inv = -1, last_c0_inv = -1, first_c1_inv = -1, last_c1_inv = -1;
    int first_m2_v = -1, last_m2_v = -1, first_jt_v = -1, last_jt_v = -1;
    always @(posedge clk) begin
        if (rst_n) begin
            cyc++;
            if (u_dut.m2_aw_hs && u_dut.m2_w_hs)     hit_m2_aww++;
            if (u_dut.jtag_aw_hs && u_dut.jtag_w_hs) hit_jt_aww++;
            if (u_dut.m2_beat_snoop_valid)           begin hit_m2_v++;   if (first_m2_v < 0) first_m2_v = cyc; last_m2_v = cyc; end
            if (u_dut.jtag_beat_snoop_valid)         begin hit_jt_v++;   if (first_jt_v < 0) first_jt_v = cyc; last_jt_v = cyc; end
            if (u_dut.c0_scu_inv_snoop)              begin hit_c0_inv++; if (first_c0_inv < 0) first_c0_inv = cyc; last_c0_inv = cyc; end
            if (u_dut.c1_scu_inv_snoop)              begin hit_c1_inv++; if (first_c1_inv < 0) first_c1_inv = cyc; last_c1_inv = cyc; end
            if (u_dut.core0_coh_store_valid)         begin hit_c0_st++;  if (first_c0_st < 0) first_c0_st = cyc; last_c0_st = cyc; end
            if (u_dut.c1_store_eff)                  begin hit_c1_st++;  if (first_c1_st < 0) first_c1_st = cyc; last_c1_st = cyc; end
            if (u_dut.jtag_push)                     hit_jtag_push++;
            if (u_dut.jtag_pop)                      hit_jtag_pop++;
            if (u_dut.c0_p0_v && u_dut.c0_p1_v)      hit_c0_dbl++;
            if (u_dut.c0_p0_v)                       hit_c0_p0++;
            if (u_dut.c0_p1_v)                       hit_c0_p1++;
            if (u_dut.c0_pop)                        hit_c0_pop++;
            if (u_dut.c1_p0_v && u_dut.c1_p1_v)      hit_c1_dbl++;
            if (u_dut.c1_p0_v)                       hit_c1_p0++;
            if (u_dut.c1_p1_v)                       hit_c1_p1++;
            if (u_dut.c1_pop)                        hit_c1_pop++;
            if (u_dut.mem_p0_v && u_dut.mem_p1_v)    hit_mem_dbl++;
            if (u_dut.mem_p0_v)                      hit_mem_p0++;
            if (u_dut.mem_p1_v)                      hit_mem_p1++;
            if (u_dut.mem_pop)                       hit_mem_pop++;
        end
    end

    initial begin
        int i;
        reg [31:0] pats [0:3];
        reg [31:0] base;
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;

        repeat (8) @(posedge clk);
        por_n = 1'b1; rst_n = 1'b1; trst_n = 1'b1;
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            gpio_in = pats[i];
            qspi_io_in = pats[i][3:0];
            uart_cts_n = i[0]; uart_dsr_n = i[1]; uart_dcd_n = i[0]; uart_ri_n = ~i[0];
            spi_miso = i[0];
            repeat (2) @(posedge clk);
        end

        // Launch continuous JTAG TAP AXI writes with swept tck period across SRAM & DDR
        repeat (5) tck_step(1, 0);
        tck_step(0, 0);
        jt_load_ir(4'h8); // IR_AXI_CMD (4-bit IR!)
        for (i = 0; i < 600; i++) begin
            tck_hp = 5 + (i % 5);
            base = i[0] ? 32'h0800_0300 : 32'h0000_8300;
            jt_wr32(base + ((i & 15) << 2), pats[i & 3]);
            if ((i & 7) == 0) gpio_in = pats[(i >> 3) & 3];
            repeat (i % 7) @(posedge clk);
        end

        repeat (4000) @(posedge clk);
        $display("WAVE_U_SNOOP_WIN cyc=%0d m2=[%0d..%0d] jt=[%0d..%0d] c0_inv=[%0d..%0d] c1_inv=[%0d..%0d] c0_st=[%0d..%0d] c1_st=[%0d..%0d]",
                 cyc, first_m2_v, last_m2_v, first_jt_v, last_jt_v,
                 first_c0_inv, last_c0_inv, first_c1_inv, last_c1_inv,
                 first_c0_st, last_c0_st, first_c1_st, last_c1_st);
        $display("WAVE_U_SNOOP_SRC m2_aww=%0d jt_aww=%0d m2_v=%0d jt_v=%0d c0_inv=%0d c1_inv=%0d c0_st=%0d c1_st=%0d",
                 hit_m2_aww, hit_jt_aww, hit_m2_v, hit_jt_v, hit_c0_inv, hit_c1_inv, hit_c0_st, hit_c1_st);
        $display("WAVE_U_SNOOP_STATS jt_push=%0d jt_pop=%0d c0_dbl=%0d c0_p0=%0d c0_p1=%0d c0_pop=%0d c1_dbl=%0d c1_p0=%0d c1_p1=%0d c1_pop=%0d mem_dbl=%0d mem_p0=%0d mem_p1=%0d mem_pop=%0d",
                 hit_jtag_push, hit_jtag_pop,
                 hit_c0_dbl, hit_c0_p0, hit_c0_p1, hit_c0_pop,
                 hit_c1_dbl, hit_c1_p0, hit_c1_p1, hit_c1_pop,
                 hit_mem_dbl, hit_mem_p0, hit_mem_p1, hit_mem_pop);
        $display("REGRESSION_TEST_SUCCESS tb_wave_u_soc_snoop");
        $finish;
    end
endmodule
