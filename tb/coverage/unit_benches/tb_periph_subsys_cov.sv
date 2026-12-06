`timescale 1ns/1ps

module tb_periph_subsys_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst_n = 1'b0;
    wire [31:0] gpio_pins;
    wire uart_tx, uart_rts_n, uart_dtr_n, cpu_int, wdt_reset, tlb_inv_en;
    wire [7:0] vic_vec_id, tlb_inv_asid, ipi_invalidate_generation, ipi_invalidate_asid;
    wire [7:0] ipi_core1_invalidate_generation, ipi_core1_invalidate_asid;
    wire [18:0] tlb_inv_vpn2;
    wire [19:0] ipi_invalidate_vpn, ipi_core1_invalidate_vpn;
    wire [1:0] tlb_inv_scope, ipi_invalidate_scope, ipi_core1_invalidate_scope;
    wire [5:0] tlb_inv_wired_floor;
    wire ipi_invalidate_valid, ipi_invalidate_target;
    wire ipi_core1_invalidate_valid, ipi_core1_invalidate_target, core1_reset_req;
    wire spi_sclk, spi_cs_n, spi_mosi, qspi_active, qspi_cmd_req;
    wire [3:0] qspi_io_o, qspi_io_oe;

    reg        ipi_ack_v = 1'b0, ipi_ack_t = 1'b0;
    reg [7:0]  ipi_ack_g = 8'd0;
    reg        ipi1_ack_v = 1'b0, ipi1_ack_t = 1'b0;
    reg [7:0]  ipi1_ack_g = 8'd0;

    reg [3:0]  s_awid = 0, s_wstrb = 4'hF, s_arid = 0, s_awcache = 0, s_arcache = 0;
    reg [31:0] s_awaddr = 0, s_wdata = 0, s_araddr = 0;
    reg [7:0]  s_awlen = 0, s_arlen = 0;
    reg [2:0]  s_awsize = 3'd2, s_awprot = 0, s_arsize = 3'd2, s_arprot = 0;
    reg [1:0]  s_awburst = 2'b01, s_awlock = 0, s_arburst = 2'b01, s_arlock = 0;
    reg        s_awvalid = 0, s_wlast = 1, s_wvalid = 0, s_bready = 1, s_arvalid = 0, s_rready = 1;
    wire       s_awready, s_wready, s_bvalid, s_arready, s_rlast, s_rvalid;
    wire [3:0] s_bid, s_rid;
    wire [1:0] s_bresp, s_rresp;
    wire [31:0] s_rdata;

    wire [3:0] m_awid, m_wstrb, m_awcache, m_arid, m_arcache;
    wire [31:0] m_awaddr, m_wdata, m_araddr;
    wire [7:0] m_awlen, m_arlen;
    wire [2:0] m_awsize, m_awprot, m_arsize, m_arprot;
    wire [1:0] m_awburst, m_awlock, m_arburst, m_arlock;
    wire m_awvalid, m_wlast, m_wvalid, m_bready, m_arvalid, m_rready;

    integer slot, guard, errors = 0;
    reg saw_wdt_reset = 1'b0;
    reg [31:0] last_rdata;
    reg [1:0] last_resp;

    soc_peripheral_subsystem #(
        .ENABLE_APB_FAULT_INJECTOR(1'b1),
        .ENABLE_QSPI_SHARED_ARB(1'b1),
        .ENABLE_QSPI_QUAD(1'b1),
        .ENABLE_DUAL_CORE_IPI(1'b1)
    ) dut (
        .clk(clk), .rst_n(rst_n), .sys_rst_n(rst_n), .scan_mode(1'b0), .gpio_pins(gpio_pins),
        .uart_rx(1'b1), .uart_tx(uart_tx), .uart_cts_n(1'b0), .uart_rts_n(uart_rts_n),
        .uart_dsr_n(1'b1), .uart_dtr_n(uart_dtr_n), .uart_dcd_n(1'b1), .uart_ri_n(1'b1),
        .cpu_int(cpu_int), .vic_vec_id(vic_vec_id), .wdt_reset(wdt_reset),
        .tlb_inv_en(tlb_inv_en), .tlb_inv_vpn2(tlb_inv_vpn2), .tlb_inv_asid(tlb_inv_asid),
        .tlb_inv_scope(tlb_inv_scope), .tlb_inv_wired_floor(tlb_inv_wired_floor),
        .ipi_target_present(1'b1),
        .ipi_ack_valid(ipi_ack_v), .ipi_ack_target(ipi_ack_t), .ipi_ack_generation(ipi_ack_g),
        .ipi_invalidate_valid(ipi_invalidate_valid), .ipi_invalidate_target(ipi_invalidate_target),
        .ipi_invalidate_generation(ipi_invalidate_generation), .ipi_invalidate_asid(ipi_invalidate_asid),
        .ipi_invalidate_vpn(ipi_invalidate_vpn), .ipi_invalidate_scope(ipi_invalidate_scope),
        .ipi_core1_ack_valid(ipi1_ack_v), .ipi_core1_ack_target(ipi1_ack_t), .ipi_core1_ack_generation(ipi1_ack_g),
        .ipi_core1_invalidate_valid(ipi_core1_invalidate_valid), .ipi_core1_invalidate_target(ipi_core1_invalidate_target),
        .ipi_core1_invalidate_generation(ipi_core1_invalidate_generation), .ipi_core1_invalidate_asid(ipi_core1_invalidate_asid),
        .ipi_core1_invalidate_vpn(ipi_core1_invalidate_vpn), .ipi_core1_invalidate_scope(ipi_core1_invalidate_scope),
        .core1_reset_req(core1_reset_req),
        .qspi_timeout_sticky(1'b0), .qspi_controller_present(1'b1),
        .ddr4_controller_present(1'b1), .ddr4_init_done(1'b1), .ddr4_training_done(1'b1),
        .ddr4_fatal_error(1'b0), .ddr4_ecc_correctable_error(1'b0), .ddr4_ecc_uncorrectable_error(1'b0),
        .ddr4_error_code(16'd0),
        .spi_miso(1'b1), .qspi_cmd_grant(1'b1),
        .spi_sclk(spi_sclk), .spi_cs_n(spi_cs_n), .spi_mosi(spi_mosi),
        .qspi_io_i(4'hF), .qspi_io_o(qspi_io_o), .qspi_io_oe(qspi_io_oe),
        .qspi_active(qspi_active), .qspi_cmd_req(qspi_cmd_req),
        .perf_cycle_count(32'hAAAA_5555), .perf_retire_count(32'h5555_AAAA),
        .perf_icache_miss_count(32'h1234_5678), .perf_dcache_miss_count(32'h8765_4321),
        .perf_branch_mispredict_count(32'h0F0F_F0F0), .perf_mdu_stall_count(32'hF0F0_0F0F),
        .c1_perf_cycle_count(32'd0), .c1_perf_retire_count(32'd0),
        .c1_perf_icache_miss_count(32'd0), .c1_perf_dcache_miss_count(32'd0),
        .c1_perf_branch_mispredict_count(32'd0), .c1_perf_mdu_stall_count(32'd0),
        .s_awid(s_awid), .s_awaddr(s_awaddr), .s_awlen(s_awlen), .s_awsize(s_awsize),
        .s_awburst(s_awburst), .s_awlock(s_awlock), .s_awcache(s_awcache), .s_awprot(s_awprot),
        .s_awvalid(s_awvalid), .s_awready(s_awready), .s_wdata(s_wdata), .s_wstrb(s_wstrb),
        .s_wlast(s_wlast), .s_wvalid(s_wvalid), .s_wready(s_wready),
        .s_bid(s_bid), .s_bresp(s_bresp), .s_bvalid(s_bvalid), .s_bready(s_bready),
        .s_arid(s_arid), .s_araddr(s_araddr), .s_arlen(s_arlen), .s_arsize(s_arsize),
        .s_arburst(s_arburst), .s_arlock(s_arlock), .s_arcache(s_arcache), .s_arprot(s_arprot),
        .s_arvalid(s_arvalid), .s_arready(s_arready), .s_rid(s_rid), .s_rdata(s_rdata),
        .s_rresp(s_rresp), .s_rlast(s_rlast), .s_rvalid(s_rvalid), .s_rready(s_rready),
        .m_awid(m_awid), .m_awaddr(m_awaddr), .m_awlen(m_awlen), .m_awsize(m_awsize),
        .m_awburst(m_awburst), .m_awlock(m_awlock), .m_awcache(m_awcache), .m_awprot(m_awprot),
        .m_awvalid(m_awvalid), .m_awready(1'b1), .m_wdata(m_wdata), .m_wstrb(m_wstrb),
        .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(1'b1),
        .m_bid(4'd0), .m_bresp(2'b00), .m_bvalid(1'b0), .m_bready(m_bready),
        .m_arid(m_arid), .m_araddr(m_araddr), .m_arlen(m_arlen), .m_arsize(m_arsize),
        .m_arburst(m_arburst), .m_arlock(m_arlock), .m_arcache(m_arcache), .m_arprot(m_arprot),
        .m_arvalid(m_arvalid), .m_arready(1'b1),
        .m_rid(4'd0), .m_rdata(32'd0), .m_rresp(2'b00), .m_rlast(1'b0), .m_rvalid(1'b0), .m_rready(m_rready)
    );

    always @(posedge clk) begin
        if (wdt_reset) saw_wdt_reset <= 1'b1;
        ipi_ack_v <= 1'b0;
        if (ipi_invalidate_valid) begin
            ipi_ack_v <= 1'b1; ipi_ack_t <= ipi_invalidate_target; ipi_ack_g <= ipi_invalidate_generation;
        end
        ipi1_ack_v <= 1'b0;
        if (ipi_core1_invalidate_valid) begin
            ipi1_ack_v <= 1'b1; ipi1_ack_t <= ipi_core1_invalidate_target; ipi1_ack_g <= ipi_core1_invalidate_generation;
        end
    end

    task automatic ax_wr(input [31:0] addr, input [31:0] data);
        begin
            @(negedge clk); s_awaddr = addr; s_awvalid = 1; s_wdata = data; s_wvalid = 1; s_wlast = 1;
            guard = 0; while ((!(s_awready && s_wready)) && guard < 200) begin @(posedge clk); guard = guard + 1; end
            @(posedge clk); @(negedge clk); s_awvalid = 0; s_wvalid = 0;
            guard = 0; while (!s_bvalid && guard < 200) begin @(posedge clk); guard = guard + 1; end
            last_resp = s_bresp; @(posedge clk);
        end
    endtask

    task automatic ax_rd(input [31:0] addr);
        begin
            @(negedge clk); s_araddr = addr; s_arvalid = 1;
            guard = 0; while (!s_arready && guard < 200) begin @(posedge clk); guard = guard + 1; end
            @(posedge clk); @(negedge clk); s_arvalid = 0;
            guard = 0; while (!s_rvalid && guard < 200) begin @(posedge clk); guard = guard + 1; end
            last_rdata = s_rdata; last_resp = s_rresp; @(posedge clk);
        end
    endtask

    initial begin
        repeat(4) @(posedge clk);
        rst_n = 1'b1;
        // Sweep all 16 APB slots (0x4000_0000 .. 0x4000_F000): timer, qspi, ddr4, wdt, boot_status, mmu, ipi0, ipi1, perf, unmapped(D/E), fault(F)
        for (slot = 0; slot < 16; slot = slot + 1) begin
            ax_rd(32'h4000_0000 + (slot << 12));
            if (slot == 15 && last_resp !== 2'b10) begin $display("ERROR: fault slot R SLVERR missing"); errors = errors + 1; end
            ax_wr(32'h4000_0000 + (slot << 12), 32'h0000_0000);
            if (slot == 15 && last_resp !== 2'b10) begin $display("ERROR: fault slot W SLVERR missing"); errors = errors + 1; end
        end
        // Exercise IPI1 (0xB000) both target=0 and target=1
        ax_wr(32'h4000_B020, 32'h0000_0100); ax_wr(32'h4000_B024, 32'h11); ax_wr(32'h4000_B028, 32'h12345); ax_wr(32'h4000_B02C, 32'h0); ax_wr(32'h4000_B030, 32'h1);
        repeat(4) @(posedge clk);
        ax_wr(32'h4000_B038, 32'hFF);
        ax_wr(32'h4000_B020, 32'h0000_0201); ax_wr(32'h4000_B030, 32'h1);
        repeat(4) @(posedge clk);
        ax_rd(32'h4000_B034);
        // Trigger WDT reset while rst_n=1 (so soc_peripheral_subsystem:159 rst_n & ~wdt_reset sees 1 0)
        ax_wr(32'h4000_7004, 32'd4); // load=4
        ax_wr(32'h4000_7000, 32'd1); // enable
        repeat(20) @(posedge clk);
        if (!saw_wdt_reset) begin $display("ERROR: wdt_reset never pulsed"); errors = errors + 1; end
        if (errors == 0) $display("REGRESSION_TEST_SUCCESS periph_subsys_cov");
        else $display("REGRESSION_TEST_FAILED periph_subsys_cov errors=%0d", errors);
        $finish;
    end
endmodule
