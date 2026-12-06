`timescale 1ns/1ps

module tb_apb_misc_perips_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    // Shared APB bus helpers
    reg        psel_perf=0, psel_boot=0, psel_wdt=0, psel_qspi=0, psel_ddr4=0, psel_ddr4_inj=0;
    reg        psel_gpio=0, psel_timer=0, psel_vic=0;
    reg        penable=0, pwrite=0;
    reg [31:0] paddr=0, pwdata=0;

    // 1. apb_perf_counters
    wire [31:0] perf_prdata; wire perf_pready, perf_pslverr;
    reg  [31:0] cyc=0, ret=0, icm=0, dcm=0, brm=0, mdus=0;
    apb_perf_counters u_perf (
        .psel(psel_perf), .penable(penable), .pwrite(pwrite), .paddr(paddr[7:0]),
        .prdata(perf_prdata), .pready(perf_pready), .pslverr(perf_pslverr),
        .cycle_count(cyc), .retire_count(ret), .icache_miss_count(icm),
        .dcache_miss_count(dcm), .branch_mispredict_count(brm), .mdu_stall_count(mdus),
        .c1_cycle_count(cyc), .c1_retire_count(ret), .c1_icache_miss_count(icm),
        .c1_dcache_miss_count(dcm), .c1_branch_mispredict_count(brm), .c1_mdu_stall_count(mdus)
    );

    // 2. apb_wdt & apb_boot_status
    wire [31:0] wdt_prdata, boot_prdata;
    wire wdt_pready, wdt_pslverr, wdt_reset;
    wire boot_pready, boot_pslverr;
    apb_wdt u_wdt (
        .clk(clk), .rst_n(rst_n), .psel(psel_wdt), .penable(penable),
        .pwrite(pwrite), .paddr(paddr[4:0]), .pwdata(pwdata),
        .prdata(wdt_prdata), .pready(wdt_pready), .pslverr(wdt_pslverr),
        .wdt_reset(wdt_reset)
    );
    reg ext_wdt_pulse = 1'b0;
    apb_boot_status u_boot (
        .clk(clk), .rst_n(rst_n), .wdt_reset(wdt_reset | ext_wdt_pulse),
        .psel(psel_boot), .penable(penable), .pwrite(pwrite),
        .paddr(paddr[4:0]), .pwdata(pwdata), .prdata(boot_prdata),
        .pready(boot_pready), .pslverr(boot_pslverr)
    );

    // 3. apb_qspi_status
    reg qspi_pres=0, qspi_to=0, qspi_ev=0; reg [31:0] qspi_ev_val=0;
    wire [31:0] qspi_prdata; wire qspi_pready, qspi_pslverr;
    apb_qspi_status u_qspi_st (
        .clk(clk), .rst_n(rst_n), .controller_present(qspi_pres),
        .xip_timeout_sticky(qspi_to), .error_event(qspi_ev), .error_value(qspi_ev_val),
        .psel(psel_qspi), .penable(penable), .pwrite(pwrite), .paddr(paddr[4:0]),
        .pwdata(pwdata), .prdata(qspi_prdata), .pready(qspi_pready), .pslverr(qspi_pslverr)
    );

    // 4. apb_ddr4_status (default + ENABLE_ERROR_INJECT=1)
    reg ddr_pres=0, ddr_init=0, ddr_trn=0, ddr_fatal=0, ddr_ecc_c=0, ddr_ecc_u=0;
    reg [15:0] ddr_err_code=0;
    wire [31:0] ddr4_prdata, ddr4_inj_prdata;
    wire ddr4_pready, ddr4_pslverr, ddr4_inj_pready, ddr4_inj_pslverr;
    apb_ddr4_status #(.ENABLE_ERROR_INJECT(1'b0)) u_ddr4_st (
        .clk(clk), .rst_n(rst_n), .controller_present(ddr_pres),
        .init_done(ddr_init), .training_done(ddr_trn), .fatal_error(ddr_fatal),
        .error_code(ddr_err_code), .ecc_correctable_error(ddr_ecc_c),
        .ecc_uncorrectable_error(ddr_ecc_u),
        .psel(psel_ddr4), .penable(penable), .pwrite(pwrite), .paddr(paddr[4:0]),
        .pwdata(pwdata), .prdata(ddr4_prdata), .pready(ddr4_pready), .pslverr(ddr4_pslverr)
    );
    apb_ddr4_status #(.ENABLE_ERROR_INJECT(1'b1)) u_ddr4_st_inj (
        .clk(clk), .rst_n(rst_n), .controller_present(ddr_pres),
        .init_done(ddr_init), .training_done(ddr_trn), .fatal_error(ddr_fatal),
        .error_code(ddr_err_code), .ecc_correctable_error(ddr_ecc_c),
        .ecc_uncorrectable_error(ddr_ecc_u),
        .psel(psel_ddr4_inj), .penable(penable), .pwrite(pwrite), .paddr(paddr[4:0]),
        .pwdata(pwdata), .prdata(ddr4_inj_prdata), .pready(ddr4_inj_pready), .pslverr(ddr4_inj_pslverr)
    );

    // 5. apb_gpio
    reg [31:0] gpio_ext_drv = 32'd0, gpio_ext_oe = 32'd0;
    tri [31:0] gpio_pins;
    genvar g;
    generate
        for (g = 0; g < 32; g = g + 1) begin : g_gpio
            assign gpio_pins[g] = gpio_ext_oe[g] ? gpio_ext_drv[g] : 1'bz;
        end
    endgenerate
    wire [31:0] gpio_prdata; wire gpio_pready, gpio_pslverr;
    apb_gpio u_gpio (
        .pclk(clk), .presetn(rst_n), .paddr(paddr[11:0]),
        .psel(psel_gpio), .penable(penable), .pwrite(pwrite), .pwdata(pwdata),
        .pready(gpio_pready), .prdata(gpio_prdata), .pslverr(gpio_pslverr),
        .gpio_pins(gpio_pins), .gpio_in(32'd0), .gpio_out(), .gpio_oe()
    );

    // 6. apb_timer
    wire [31:0] tmr_prdata; wire tmr_pready, tmr_pslverr, tmr_int;
    apb_timer u_timer (
        .pclk(clk), .presetn(rst_n), .paddr(paddr),
        .psel(psel_timer), .penable(penable), .pwrite(pwrite), .pwdata(pwdata),
        .prdata(tmr_prdata), .pready(tmr_pready), .pslverr(tmr_pslverr), .timer_int(tmr_int)
    );

    // 7. apb_vic
    reg [31:0] vic_src = 32'd0;
    wire [31:0] vic_prdata; wire vic_pready, vic_pslverr, vic_irq;
    wire [7:0] vic_vec_id; wire [3:0] vic_vec_prio;
    apb_vic u_vic (
        .clk(clk), .rst_n(rst_n), .psel(psel_vic), .penable(penable),
        .pwrite(pwrite), .paddr(paddr[11:0]), .pwdata(pwdata),
        .prdata(vic_prdata), .pready(vic_pready), .pslverr(vic_pslverr),
        .src_in(vic_src), .irq(vic_irq), .vec_id(vic_vec_id), .vec_prio(vic_vec_prio)
    );

    // 8. qspi_shared_pin_arbiter
    reg arb_cmd_req=0, arb_cmd_act=0, arb_cmd_sclk=0, arb_cmd_cs=1, arb_cmd_mosi=0;
    reg arb_mem_req=0, arb_mem_act=0, arb_mem_sclk=0, arb_mem_cs=1, arb_mem_mosi=0;
    wire arb_cmd_gr, arb_mem_gr, arb_sclk, arb_cs, arb_mosi, arb_busy, arb_conf;
    qspi_shared_pin_arbiter u_arb (
        .clk(clk), .rst_n(rst_n),
        .cmd_req(arb_cmd_req), .cmd_active(arb_cmd_act), .cmd_sclk(arb_cmd_sclk),
        .cmd_cs_n(arb_cmd_cs), .cmd_mosi(arb_cmd_mosi),
        .mem_req(arb_mem_req), .mem_active(arb_mem_act), .mem_sclk(arb_mem_sclk),
        .mem_cs_n(arb_mem_cs), .mem_mosi(arb_mem_mosi),
        .cmd_grant(arb_cmd_gr), .mem_grant(arb_mem_gr), .spi_sclk(arb_sclk),
        .spi_cs_n(arb_cs), .spi_mosi(arb_mosi), .busy(arb_busy), .conflict(arb_conf)
    );

    // IDs: 0=perf, 1=wdt, 2=boot, 3=qspi, 4=ddr4, 5=ddr4_inj, 6=gpio, 7=tmr, 8=vic
    task automatic apb_wr(input integer id, input [31:0] a, input [31:0] d);
        begin
            @(negedge clk);
            paddr = a; pwdata = d; pwrite = 1'b1; penable = 1'b0;
            psel_perf=(id==0); psel_wdt=(id==1); psel_boot=(id==2);
            psel_qspi=(id==3); psel_ddr4=(id==4); psel_ddr4_inj=(id==5);
            psel_gpio=(id==6); psel_timer=(id==7); psel_vic=(id==8);
            @(negedge clk); penable = 1'b1;
            @(posedge clk);
            while (id == 7 && !tmr_pready) @(posedge clk);
            #1;
            @(negedge clk);
            penable = 1'b0; pwrite = 1'b0;
            psel_perf=0; psel_wdt=0; psel_boot=0; psel_qspi=0;
            psel_ddr4=0; psel_ddr4_inj=0; psel_gpio=0; psel_timer=0; psel_vic=0;
        end
    endtask

    task automatic apb_rd(input integer id, input [31:0] a);
        begin
            @(negedge clk);
            paddr = a; pwrite = 1'b0; penable = 1'b0;
            psel_perf=(id==0); psel_wdt=(id==1); psel_boot=(id==2);
            psel_qspi=(id==3); psel_ddr4=(id==4); psel_ddr4_inj=(id==5);
            psel_gpio=(id==6); psel_timer=(id==7); psel_vic=(id==8);
            @(negedge clk); penable = 1'b1;
            @(posedge clk);
            while (id == 7 && !tmr_pready) @(posedge clk);
            #1;
            @(negedge clk);
            penable = 1'b0;
            psel_perf=0; psel_wdt=0; psel_boot=0; psel_qspi=0;
            psel_ddr4=0; psel_ddr4_inj=0; psel_gpio=0; psel_timer=0; psel_vic=0;
        end
    endtask

    integer i, errors = 0;

    initial begin
        repeat(4) @(posedge clk);
        rst_n = 1'b1;

        // Perf counters: read all offsets 0x0..0x3C (Core 0 + Core 1) + toggle all counters 0->A->5->F->0 + write ignored
        cyc=32'hFFFF_FFFF; ret=32'hAAAA_AAAA; icm=32'h5555_5555; dcm=32'hFFFF_FFFF; brm=32'hAAAA_AAAA; mdus=32'h5555_5555;
        for (i = 0; i < 16; i = i + 1) apb_rd(0, i * 4);
        apb_wr(0, 32'h0, 32'hDEAD_BEEF);
        cyc=32'h0; ret=32'h5555_5555; icm=32'hAAAA_AAAA; dcm=32'h0; brm=32'h5555_5555; mdus=32'hAAAA_AAAA;
        for (i = 0; i < 16; i = i + 1) apb_rd(0, i * 4);

        // WDT: read/write CTRL, LOAD, VAL (0x08), STATUS (0x10), default (0x18), PET wrong/right, ctrl_lock=1, expiry
        apb_wr(1, 32'h04, 32'hAAAA_AAAA); apb_rd(1, 32'h04); apb_rd(1, 32'h08);
        apb_wr(1, 32'h04, 32'h5555_5555); apb_rd(1, 32'h04);
        apb_wr(1, 32'h04, 32'h0000_0003); // small load
        apb_wr(1, 32'h00, 32'h0000_0003); // enable + lock=1
        apb_wr(1, 32'h00, 32'h0000_0000); // blocked by lock
        apb_wr(1, 32'h04, 32'h0000_0099); // load blocked by lock
        apb_wr(1, 32'h0C, 32'h1234_5678); // wrong pet key
        apb_wr(1, 32'h0C, 32'h1ACC_E551); // valid PETVAL key
        apb_wr(1, 32'h18, 32'hFFFF_FFFF); // default write
        apb_rd(1, 32'h00); apb_rd(1, 32'h08); apb_rd(1, 32'h10); apb_rd(1, 32'h18);
        repeat(8) @(posedge clk); // expire -> wdt_reset pulse
        apb_rd(1, 32'h10); // wdt_expired sticky
        apb_wr(1, 32'h10, 32'h1); // W1C
        apb_rd(1, 32'h10);
        // Reset cleanly so lock_r clears
        rst_n = 1'b0; repeat(2) @(posedge clk); rst_n = 1'b1;
        apb_wr(1, 32'h04, 32'h0000_0005);
        apb_wr(1, 32'h00, 32'h0000_0001); // enable without lock
        apb_wr(1, 32'h00, 32'h0000_0000); // disable cleanly (pwdata[0]==0, !ctrl_lock)
        apb_wr(1, 32'h10, 32'h0000_0000); // W1C with pwdata[0]==0
        apb_wr(1, 32'h04, 32'hFFFF_FFFF); apb_wr(1, 32'h04, 32'd0);

        // Boot status: magic/scratch toggles + default read/write + external wdt pulse + W1C
        apb_wr(2, 32'h00, 32'hAAAA_AAAA); apb_wr(2, 32'h04, 32'h5555_5555);
        apb_wr(2, 32'h00, 32'h5555_5555); apb_wr(2, 32'h04, 32'hFFFF_FFFF);
        apb_wr(2, 32'h00, 32'h0000_0000); apb_wr(2, 32'h04, 32'h0000_0000);
        ext_wdt_pulse = 1'b1; @(posedge clk); ext_wdt_pulse = 1'b0;
        apb_rd(2, 32'h00); apb_rd(2, 32'h04); apb_rd(2, 32'h08); apb_rd(2, 32'h10); apb_rd(2, 32'h18);
        apb_wr(2, 32'h10, 32'h1); apb_wr(2, 32'h18, 32'h1); // clear + default write

        // QSPI status: timeout edge, error_event edge, simultaneous W1C while high, all offsets
        qspi_pres = 1'b1; qspi_to = 1'b1; @(posedge clk);
        apb_rd(3, 32'h00); apb_rd(3, 32'h04); apb_rd(3, 32'h08); apb_rd(3, 32'h0C); apb_rd(3, 32'h14);
        apb_wr(3, 32'h0C, 32'h1); // W1C while still high
        qspi_to = 1'b0; @(posedge clk);
        qspi_ev = 1'b1; qspi_ev_val = 32'hAAAA_5555; @(posedge clk); qspi_ev = 1'b0;
        qspi_ev = 1'b1; qspi_ev_val = 32'h5555_AAAA; @(posedge clk); qspi_ev = 1'b0;
        apb_rd(3, 32'h08); apb_wr(3, 32'h0C, 32'h1);

        // DDR4 status: both instances (ENABLE_ERROR_INJECT=0 and 1), fatal, ecc_corr, ecc_uncorr, W1C, default
        ddr_pres=1; ddr_init=1; ddr_trn=1; ddr_fatal=1; ddr_err_code=16'h0007;
        repeat(2) @(posedge clk);
        apb_rd(4, 32'h00); apb_rd(4, 32'h04); apb_rd(4, 32'h08); apb_rd(4, 32'h14);
        apb_wr(4, 32'h0C, 32'h3); // W1C + inject attempt on inj=0
        ddr_fatal=0; ddr_err_code=0; @(posedge clk);
        ddr_ecc_c=1; ddr_ecc_u=1; repeat(2) @(posedge clk);
        apb_rd(4, 32'h04); apb_rd(4, 32'h08); apb_wr(4, 32'h0C, 32'h1);
        ddr_ecc_c=0; ddr_ecc_u=0;
        // Inject=1 instance
        apb_wr(5, 32'h0C, 32'h2); repeat(2) @(posedge clk); apb_rd(5, 32'h08);
        apb_wr(5, 32'h0C, 32'h4); @(posedge clk); apb_wr(5, 32'h0C, 32'h1);
        apb_rd(5, 32'h00); apb_rd(5, 32'h04); apb_rd(5, 32'h18);

        // GPIO: dir all-out, data 0->F->A->5->0, dir all-in with external 0->F->A->5->0, default R/W
        apb_wr(6, 32'h04, 32'hFFFF_FFFF); apb_wr(6, 32'h00, 32'hAAAA_AAAA); apb_rd(6, 32'h00);
        apb_wr(6, 32'h00, 32'h5555_5555); apb_wr(6, 32'h08, 32'h1234_5678); apb_rd(6, 32'h04); apb_rd(6, 32'h08);
        apb_wr(6, 32'h04, 32'h0000_0000);
        gpio_ext_oe = 32'hFFFF_FFFF;
        gpio_ext_drv = 32'hAAAA_AAAA; repeat(3) @(posedge clk); apb_rd(6, 32'h00);
        gpio_ext_drv = 32'h5555_5555; repeat(3) @(posedge clk); apb_rd(6, 32'h00);
        gpio_ext_oe = 32'd0;

        // Timer: explicit VAL write, wrap reload, int enable/disable, W1C int, default R/W, bit toggles
        apb_wr(7, 32'h04, 32'h0000_0003);
        apb_wr(7, 32'h08, 32'h0000_0002);
        apb_wr(7, 32'h00, 32'h0000_0003); // enable + irq_en
        repeat(10) @(posedge clk);
        apb_rd(7, 32'h00); apb_rd(7, 32'h04); apb_rd(7, 32'h08); apb_rd(7, 32'h0C); apb_rd(7, 32'h18);
        apb_wr(7, 32'h0C, 32'h0); // W1C with pwdata[0]==0
        apb_wr(7, 32'h0C, 32'h1); // W1C
        apb_wr(7, 32'h00, 32'h0000_0001); // enable without irq_en
        repeat(6) @(posedge clk);
        apb_wr(7, 32'h18, 32'hDEAD_BEEF); // default write
        apb_wr(7, 32'h00, 32'h0);
        apb_wr(7, 32'h04, 32'hFFFF_FFFF); apb_wr(7, 32'h08, 32'hAAAA_AAAA);
        apb_wr(7, 32'h04, 32'h0000_0000); apb_wr(7, 32'h08, 32'h5555_5555);

        // VIC: all 32 sources, priority, type/polarity, soft/clear, ENABLE_SET/CLR, VEC_ID accept & nesting, unmapped
        apb_wr(8, 32'h004, 32'hFFFF_FFFF);
        apb_wr(8, 32'h010, 32'hAAAA_AAAA); apb_wr(8, 32'h00C, 32'hAAAA_AAAA);
        apb_wr(8, 32'h014, 32'h0000_FFFF); // 0..15 edge, 16..31 level
        apb_wr(8, 32'h018, 32'h5555_5555);
        for (i = 0; i < 32; i = i + 1) apb_wr(8, 32'h100 + i * 4, i[3:0]);
        apb_wr(8, 32'h100 + 33 * 4, 32'hF); // out-of-range prio write
        apb_rd(8, 32'h100 + 33 * 4);
        vic_src = 32'hFFFF_FFFF; repeat(4) @(posedge clk);
        vic_src = 32'h0000_0000; repeat(4) @(posedge clk);
        apb_wr(8, 32'h01C, 32'h0000_00F0); // soft set
        apb_wr(8, 32'h020, 32'h0000_0030); // soft clr
        apb_rd(8, 32'h000); apb_rd(8, 32'h004); apb_rd(8, 32'h008);
        apb_rd(8, 32'h014); apb_rd(8, 32'h018); apb_rd(8, 32'h01C);
        apb_rd(8, 32'h100); apb_rd(8, 32'h204);
        apb_rd(8, 32'h200); // VEC_ID accept -> sets active_r
        apb_rd(8, 32'h20C); apb_rd(8, 32'h210); // ACTIVE, RUNNING_PRIO
        apb_wr(8, 32'h208, 32'hFFFF_FFFF); // ACK all
        apb_wr(8, 32'h004, 32'h0000_0000); apb_wr(8, 32'h008, 32'hFFFF_FFFF); // ENABLE_CLR / irq=0 paths
        apb_rd(8, 32'h200); // VEC_ID read when idle
        apb_wr(8, 32'h080, 32'h0); apb_rd(8, 32'h300);

        // qspi_shared_pin_arbiter: all transitions IDLE->CMD->MEM->CMD->IDLE & resets
        arb_mem_req = 1; @(posedge clk); @(posedge clk); // IDLE->MEM
        arb_cmd_req = 1; arb_mem_req = 0; @(posedge clk); @(posedge clk); // MEM->CMD directly
        arb_cmd_req = 0; @(posedge clk); // CMD->IDLE
        arb_cmd_req = 1; @(posedge clk); arb_cmd_req = 0; arb_mem_req = 1; @(posedge clk); // CMD->MEM directly
        arb_mem_req = 0; @(posedge clk); // MEM->IDLE

        // Extra Wave A Cond closure: apb_qspi_status (C77), apb_ddr4_status (C18/26/35), apb_timer (C37/38)
        apb_wr(3, 32'h0C, 32'h0); // apb_qspi_status wr && paddr==3'b011 && !pwdata[0]
        ddr_fatal = 1; ddr_err_code = 16'h0; @(posedge clk); // fatal_error && error_code==0
        apb_wr(4, 32'h18, 32'h1); // inj=0: wr && paddr!=3'b011 && pwdata[0]=1
        apb_wr(5, 32'h18, 32'h1); // inj=1: wr && paddr!=3'b011 && pwdata[0]=1
        ddr_fatal = 0; @(posedge clk);
        // Idle APB phase glitches while psel=0/penable=1 and psel=1/penable=0 (for apb_timer C37/38)
        @(negedge clk); paddr = 32'h0; pwrite = 1'b1; psel_timer = 1'b0; penable = 1'b1; @(posedge clk);
        @(negedge clk); pwrite = 1'b0; psel_timer = 1'b0; penable = 1'b1; @(posedge clk);
        @(negedge clk); pwrite = 1'b1; psel_timer = 1'b1; penable = 1'b0; @(posedge clk);
        @(negedge clk); pwrite = 1'b0; psel_timer = 1'b0; penable = 1'b0; @(posedge clk);

        if (errors == 0) $display("REGRESSION_TEST_SUCCESS apb_misc_perips_cov");
        else $display("REGRESSION_TEST_FAILED apb_misc_perips_cov errors=%0d", errors);
        $finish;
    end
endmodule
