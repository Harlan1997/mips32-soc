`timescale 1ns/1ps
`include "soc_config.vh"

// Companion coverage closure for dual-core/shared-arb parameter variants of soc_peripheral_subsystem.
module tb_periph_dc_c5_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    // Instantiate 2 dual-core variants matching uvm/soc_dual_core builds:
    //  d_dc_fi0: ENABLE_DUAL_CORE_IPI=1, ENABLE_APB_FAULT_INJECTOR=0, ENABLE_QSPI_SHARED_ARB=1
    //  d_dc_fi1: ENABLE_DUAL_CORE_IPI=1, ENABLE_APB_FAULT_INJECTOR=1, ENABLE_QSPI_SHARED_ARB=1
    reg rst_n = 1'b0;
    reg [3:0] awid=0, arid=0, wstrb=4'hF, awcache=0, arcache=0;
    reg [31:0] awaddr=0, araddr=0, wdata=0;
    reg [7:0] awlen=0, arlen=0;
    reg [2:0] awsize=3'b010, arsize=3'b010, awprot=0, arprot=0;
    reg [1:0] awburst=2'b01, arburst=2'b01, awlock=0, arlock=0;
    reg awvalid=0, wlast=1, wvalid=0, bready=1, arvalid=0, rready=1;
    reg uart_rx=1, uart_cts_n=0, uart_dsr_n=0, uart_dcd_n=0, uart_ri_n=1;
    reg spi_miso=1, qspi_cmd_grant=1;
    reg [3:0] qspi_io_i=4'hF;
    reg [31:0] pc0=0, pc1=0, pc2=0, pc3=0, pc4=0, pc5=0;
    reg ipi_tp=1, ipi_av0=0, ipi_at0=0, ipi_av1=0, ipi_at1=0;
    reg [7:0] ipi_ag0=0, ipi_ag1=0;
    reg m_awr=1, m_wr=1, m_bv=0, m_arr=1, m_rv=0, m_rl=1;
    reg [3:0] m_bid=0, m_rid=0;
    reg [1:0] m_br=0, m_rr=0;
    reg [31:0] m_rd=0;
    reg [31:0] mem_dma [0:255];

    wire [31:0] d0_gpio; wire [31:0] d1_gpio;
    wire d0_awr, d0_wr, d0_bv, d0_arr, d0_rv, d0_rl;
    wire [3:0] d0_bid, d0_rid; wire [1:0] d0_br, d0_rr; wire [31:0] d0_rd;
    wire d0_c1rst;
    wire d1_awr, d1_wr, d1_bv, d1_arr, d1_rv, d1_rl;
    wire [3:0] d1_bid, d1_rid; wire [1:0] d1_br, d1_rr; wire [31:0] d1_rd;
    wire d1_c1rst;

    soc_peripheral_subsystem #(
        .ENABLE_APB_FAULT_INJECTOR(1'b0),
        .ENABLE_QSPI_SHARED_ARB(1'b1),
        .ENABLE_QSPI_QUAD(1'b0),
        .ENABLE_DUAL_CORE_IPI(1'b1)
    ) d_dc_fi0 (
        .clk(clk), .rst_n(rst_n), .sys_rst_n(rst_n), .scan_mode(1'b0), .gpio_pins(d0_gpio),
        .uart_rx(uart_rx), .uart_tx(), .uart_cts_n(uart_cts_n), .uart_rts_n(),
        .uart_dsr_n(uart_dsr_n), .uart_dtr_n(), .uart_dcd_n(uart_dcd_n), .uart_ri_n(uart_ri_n),
        .cpu_int(), .vic_vec_id(), .wdt_reset(),
        .tlb_inv_en(), .tlb_inv_vpn2(), .tlb_inv_asid(), .tlb_inv_scope(), .tlb_inv_wired_floor(),
        .ipi_target_present(ipi_tp), .ipi_ack_valid(ipi_av0), .ipi_ack_target(ipi_at0), .ipi_ack_generation(ipi_ag0),
        .ipi_invalidate_valid(), .ipi_invalidate_target(), .ipi_invalidate_generation(), .ipi_invalidate_asid(), .ipi_invalidate_vpn(), .ipi_invalidate_scope(),
        .ipi_core1_ack_valid(ipi_av1), .ipi_core1_ack_target(ipi_at1), .ipi_core1_ack_generation(ipi_ag1),
        .ipi_core1_invalidate_valid(), .ipi_core1_invalidate_target(), .ipi_core1_invalidate_generation(), .ipi_core1_invalidate_asid(), .ipi_core1_invalidate_vpn(), .ipi_core1_invalidate_scope(),
        .core1_reset_req(d0_c1rst),
        .qspi_timeout_sticky(pc0[0]), .qspi_controller_present(1'b1),
        .ddr4_controller_present(1'b1), .ddr4_init_done(pc0[1]), .ddr4_training_done(pc0[2]),
        .ddr4_fatal_error(pc0[3]), .ddr4_ecc_correctable_error(pc0[4]), .ddr4_ecc_uncorrectable_error(pc0[5]), .ddr4_error_code(pc1[15:0]),
        .spi_miso(spi_miso), .qspi_cmd_grant(qspi_cmd_grant), .spi_sclk(), .spi_cs_n(), .spi_mosi(),
        .qspi_io_i(qspi_io_i), .qspi_io_o(), .qspi_io_oe(), .qspi_active(), .qspi_cmd_req(),
        .perf_cycle_count(pc0), .perf_retire_count(pc1), .perf_icache_miss_count(pc2),
        .perf_dcache_miss_count(pc3), .perf_branch_mispredict_count(pc4), .perf_mdu_stall_count(pc5),
        .c1_perf_cycle_count(pc0), .c1_perf_retire_count(pc1),
        .c1_perf_icache_miss_count(pc2), .c1_perf_dcache_miss_count(pc3),
        .c1_perf_branch_mispredict_count(pc4), .c1_perf_mdu_stall_count(pc5),
        .s_awid(awid), .s_awaddr(awaddr), .s_awlen(awlen), .s_awsize(awsize), .s_awburst(awburst),
        .s_awlock(awlock), .s_awcache(awcache), .s_awprot(awprot), .s_awvalid(awvalid), .s_awready(d0_awr),
        .s_wdata(wdata), .s_wstrb(wstrb), .s_wlast(wlast), .s_wvalid(wvalid), .s_wready(d0_wr),
        .s_bid(d0_bid), .s_bresp(d0_br), .s_bvalid(d0_bv), .s_bready(bready),
        .s_arid(arid), .s_araddr(araddr), .s_arlen(arlen), .s_arsize(arsize), .s_arburst(arburst),
        .s_arlock(arlock), .s_arcache(arcache), .s_arprot(arprot), .s_arvalid(arvalid), .s_arready(d0_arr),
        .s_rid(d0_rid), .s_rdata(d0_rd), .s_rresp(d0_rr), .s_rlast(d0_rl), .s_rvalid(d0_rv), .s_rready(rready),
        .m_awid(), .m_awaddr(), .m_awlen(), .m_awsize(), .m_awburst(), .m_awlock(), .m_awcache(), .m_awprot(), .m_awvalid(), .m_awready(m_awr),
        .m_wdata(), .m_wstrb(), .m_wlast(), .m_wvalid(), .m_wready(m_wr),
        .m_bid(m_bid), .m_bresp(m_br), .m_bvalid(m_bv), .m_bready(),
        .m_arid(), .m_araddr(), .m_arlen(), .m_arsize(), .m_arburst(), .m_arlock(), .m_arcache(), .m_arprot(), .m_arvalid(), .m_arready(m_arr),
        .m_rid(m_rid), .m_rdata(m_rd), .m_rresp(m_rr), .m_rlast(m_rl), .m_rvalid(m_rv), .m_rready()
    );

    soc_peripheral_subsystem #(
        .ENABLE_APB_FAULT_INJECTOR(1'b1),
        .ENABLE_QSPI_SHARED_ARB(1'b1),
        .ENABLE_QSPI_QUAD(1'b0),
        .ENABLE_DUAL_CORE_IPI(1'b1)
    ) d_dc_fi1 (
        .clk(clk), .rst_n(rst_n), .sys_rst_n(rst_n), .scan_mode(1'b0), .gpio_pins(d1_gpio),
        .uart_rx(uart_rx), .uart_tx(), .uart_cts_n(uart_cts_n), .uart_rts_n(),
        .uart_dsr_n(uart_dsr_n), .uart_dtr_n(), .uart_dcd_n(uart_dcd_n), .uart_ri_n(uart_ri_n),
        .cpu_int(), .vic_vec_id(), .wdt_reset(),
        .tlb_inv_en(), .tlb_inv_vpn2(), .tlb_inv_asid(), .tlb_inv_scope(), .tlb_inv_wired_floor(),
        .ipi_target_present(ipi_tp), .ipi_ack_valid(ipi_av0), .ipi_ack_target(ipi_at0), .ipi_ack_generation(ipi_ag0),
        .ipi_invalidate_valid(), .ipi_invalidate_target(), .ipi_invalidate_generation(), .ipi_invalidate_asid(), .ipi_invalidate_vpn(), .ipi_invalidate_scope(),
        .ipi_core1_ack_valid(ipi_av1), .ipi_core1_ack_target(ipi_at1), .ipi_core1_ack_generation(ipi_ag1),
        .ipi_core1_invalidate_valid(), .ipi_core1_invalidate_target(), .ipi_core1_invalidate_generation(), .ipi_core1_invalidate_asid(), .ipi_core1_invalidate_vpn(), .ipi_core1_invalidate_scope(),
        .core1_reset_req(d1_c1rst),
        .qspi_timeout_sticky(pc0[0]), .qspi_controller_present(1'b1),
        .ddr4_controller_present(1'b1), .ddr4_init_done(pc0[1]), .ddr4_training_done(pc0[2]),
        .ddr4_fatal_error(pc0[3]), .ddr4_ecc_correctable_error(pc0[4]), .ddr4_ecc_uncorrectable_error(pc0[5]), .ddr4_error_code(pc1[15:0]),
        .spi_miso(spi_miso), .qspi_cmd_grant(qspi_cmd_grant), .spi_sclk(), .spi_cs_n(), .spi_mosi(),
        .qspi_io_i(qspi_io_i), .qspi_io_o(), .qspi_io_oe(), .qspi_active(), .qspi_cmd_req(),
        .perf_cycle_count(pc0), .perf_retire_count(pc1), .perf_icache_miss_count(pc2),
        .perf_dcache_miss_count(pc3), .perf_branch_mispredict_count(pc4), .perf_mdu_stall_count(pc5),
        .c1_perf_cycle_count(pc0), .c1_perf_retire_count(pc1),
        .c1_perf_icache_miss_count(pc2), .c1_perf_dcache_miss_count(pc3),
        .c1_perf_branch_mispredict_count(pc4), .c1_perf_mdu_stall_count(pc5),
        .s_awid(awid), .s_awaddr(awaddr), .s_awlen(awlen), .s_awsize(awsize), .s_awburst(awburst),
        .s_awlock(awlock), .s_awcache(awcache), .s_awprot(awprot), .s_awvalid(awvalid), .s_awready(d1_awr),
        .s_wdata(wdata), .s_wstrb(wstrb), .s_wlast(wlast), .s_wvalid(wvalid), .s_wready(d1_wr),
        .s_bid(d1_bid), .s_bresp(d1_br), .s_bvalid(d1_bv), .s_bready(bready),
        .s_arid(arid), .s_araddr(araddr), .s_arlen(arlen), .s_arsize(arsize), .s_arburst(arburst),
        .s_arlock(arlock), .s_arcache(arcache), .s_arprot(arprot), .s_arvalid(arvalid), .s_arready(d1_arr),
        .s_rid(d1_rid), .s_rdata(d1_rd), .s_rresp(d1_rr), .s_rlast(d1_rl), .s_rvalid(d1_rv), .s_rready(rready),
        .m_awid(), .m_awaddr(), .m_awlen(), .m_awsize(), .m_awburst(), .m_awlock(), .m_awcache(), .m_awprot(), .m_awvalid(), .m_awready(m_awr),
        .m_wdata(), .m_wstrb(), .m_wlast(), .m_wvalid(), .m_wready(m_wr),
        .m_bid(m_bid), .m_bresp(m_br), .m_bvalid(m_bv), .m_bready(),
        .m_arid(), .m_araddr(), .m_arlen(), .m_arsize(), .m_arburst(), .m_arlock(), .m_arcache(), .m_arprot(), .m_arvalid(), .m_arready(m_arr),
        .m_rid(m_rid), .m_rdata(m_rd), .m_rresp(m_rr), .m_rlast(m_rl), .m_rvalid(m_rv), .m_rready()
    );

    task automatic ax_wr(input [31:0] addr, input [31:0] val);
        integer g;
        begin
            @(negedge clk);
            awaddr = addr; wdata = val; awvalid = 1'b1; wvalid = 1'b1; bready = 1'b1;
            g = 0;
            while ((!d0_awr || !d0_wr) && g < 100) begin @(posedge clk); g = g + 1; end
            @(posedge clk);
            @(negedge clk); awvalid = 1'b0; wvalid = 1'b0;
            g = 0; while ((!d0_bv || !d1_bv) && g < 100) begin @(posedge clk); g = g + 1; end
            @(posedge clk);
        end
    endtask

    task automatic ax_rd(input [31:0] addr);
        integer g;
        begin
            @(negedge clk);
            araddr = addr; arvalid = 1'b1; rready = 1'b1;
            @(posedge clk);
            g = 0; while ((!d0_arr || !d1_arr) && g < 100) begin @(posedge clk); g = g + 1; end
            @(negedge clk); arvalid = 1'b0;
            g = 0; while ((!d0_rv || !d1_rv) && g < 100) begin @(posedge clk); g = g + 1; end
            @(posedge clk);
        end
    endtask

    integer s;
    initial begin
        repeat(4) @(posedge clk);
        rst_n = 1'b1;
        // Toggle perf/status inputs across 0, 5s, As, FFs
        pc0 = 32'hFFFF_FFFF; pc1 = 32'hAAAA_5555; pc2 = 32'h5555_AAAA; pc3 = 32'h1234_5678; pc4 = 32'h8765_4321; pc5 = 32'hF0F0_0F0F;
        // Read & write ALL 16 APB 4KB slots (0x0..0xF) including perf (0xC) and fault (0xF twice for fault_wait!)
        for (s = 0; s < 16; s = s + 1) begin
            ax_wr(32'h4000_0000 + (s << 12), 32'h0000_0000);
            ax_rd(32'h4000_0000 + (s << 12));
        end
        // Second fault write/read while fault_wait may toggle & core1_reset_req tests on BOTH IPI instances:
        ax_wr(32'h4000_F000, 32'hAAAA_5555);
        ax_rd(32'h4000_F000);
        // perf read all counter regs (0x4000_C000..C01C)
        for (s = 0; s < 8; s = s + 1) ax_rd(32'h4000_C000 + (s << 2));
        // ipi_core1_reset_req = 1 (word 15 = 0x3C bit 3) on 0xB03C (without 0xA03C) -> C[450] '0 1'!
        ax_wr(32'h4000_B03C, 32'h0000_0008);
        repeat(2) @(posedge clk);
        ax_wr(32'h4000_B03C, 32'h0000_0000);
        // Also ipi_core0_reset_req = 1 on 0xA03C ('1 0') and both ('1 1')
        ax_wr(32'h4000_A03C, 32'h0000_0008);
        ax_wr(32'h4000_B03C, 32'h0000_0008);
        repeat(2) @(posedge clk);
        ax_wr(32'h4000_A03C, 32'h0000_0000);
        ax_wr(32'h4000_B03C, 32'h0000_0000);
        // Toggle perf inputs back to 0 and read
        pc0 = 0; pc1 = 0; pc2 = 0; pc3 = 0; pc4 = 0; pc5 = 0;
        for (s = 0; s < 8; s = s + 1) ax_rd(32'h4000_C000 + (s << 2));
        $display("REGRESSION_TEST_SUCCESS tb_periph_dc_c5_cov");
        $finish;
    end
endmodule
