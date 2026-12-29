// =============================================================================
// Module: soc_sku_functional_cov
// Description:
//   Chip-level SystemVerilog Functional Coverage (`covergroup`) monitor for the
//   single frozen Commercial Dual-Core Gateway ASIC SKU
//   (`dual_core_gateway_asic_v1`, top `soc_chip_top` + `filelists/synth.f`).
//   Pure passive verification monitor (excluded from RTL code coverage via
//   `tb/coverage/cov_dual_core_sku_suite.cfg`); captures end-to-end functional
//   signoff across all 7 chip architecture domains:
//     1. cg_dft_clk_rst_modes       : ATE DFT/scan/MBIST/PLL/TRST/WDT modes
//     2. cg_dual_core_isa_priv_exc  : Dual-Core privilege, 15 ExcCodes, MDU, IRQs
//     3. cg_scu_mesi_l2_coherency   : SCU MESI snoop/upgrade/UC-coh/LL-SC & 2x L2
//     4. cg_mmu_tlb_shootdown       : 64-entry JTLB, uTLB, PageMasks, Alloc & IPI
//     5. cg_axi_fabric_ras          : 5 Masters x 6 Targets, Contention, RAS Guard
//     6. cg_ddr4_jedec_ecc_phy      : 16 Banks, LP/ZQ/Alert, 4KB Err, ECC, PHY
//     7. cg_gateway_peripherals     : ETH RMII/MDIO, QSPI Arb, 4ch DMA, I2C,
//                                     UART, Crypto/ICG, eFuse, PMU, EJTAG TAP
// =============================================================================
`timescale 1ns/1ps

module soc_sku_functional_cov (
    input wire        ref_clk,
    input wire        sys_clk,
    input wire        rst_n_pad,
    input wire        sys_rst_n,

    // 1. External Chip DFT / Clock / Reset Pins
    input wire        pll_bypass,
    input wire        pll_lock_pad,
    input wire        scan_mode,
    input wire        scan_en,
    input wire        dft_cg_en,
    input wire        mbist_mode,
    input wire        trst_n,
    input wire        chip_wdt_reset,

    // 2. Dual-Core CPU Privilege, Exceptions, MDU & Interrupts
    input wire [31:0] c0_cp0_status,
    input wire        c0_debug_mode,
    input wire        c0_wb_exc_req,
    input wire [4:0]  c0_wb_exc_code,
    input wire        c0_wb_bd,
    input wire        c0_mdu_issue,
    input wire [3:0]  c0_mdu_op,
    input wire        c0_mdu_busy,
    input wire        c0_mdu_flush,

    input wire        c1_rst_n,
    input wire [31:0] c1_cp0_status,
    input wire        c1_debug_mode,
    input wire        c1_wb_exc_req,
    input wire [4:0]  c1_wb_exc_code,
    input wire        c1_mdu_issue,
    input wire [3:0]  c1_mdu_op,
    input wire [2:0]  c1_ext_int,

    // 3. Dual-Core SCU MESI Coherency, D$ Race States & 2x 4-Way WB L2 Caches
    input wire        scu_c0_req_valid,
    input wire        scu_c0_req_ready,
    input wire [1:0]  scu_c0_req_cmd,
    input wire        scu_c0_resp_valid,
    input wire        scu_c0_resp_from_peer,
    input wire        scu_c1_req_valid,
    input wire        scu_c1_req_ready,
    input wire [1:0]  scu_c1_req_cmd,
    input wire        scu_c1_resp_valid,
    input wire        scu_c1_resp_from_peer,
    input wire [4:0]  c0_dcache_state,
    input wire [4:0]  c1_dcache_state,
    input wire        c0_sc_aborted,
    input wire        c1_sc_aborted,
    input wire [3:0]  sram_l2_state,
    input wire        sram_l2_uncached,
    input wire [3:0]  ddr_l2_state,
    input wire        ddr_l2_uncached,

    // 4. Dual-Core MMU, 64-Entry JTLB, uTLB, Context Allocators & IPI Shootdown
    input wire [2:0]  c0_tlb_op,
    input wire        c0_tlb_probe_hit,
    input wire        c0_tlb_probe_multi,
    input wire [15:0] c0_pagemask,
    input wire        c0_utlb_i_hit,
    input wire        c0_utlb_d_hit,
    input wire [2:0]  c1_tlb_op,
    input wire        c1_tlb_probe_hit,
    input wire        c1_tlb_probe_multi,
    input wire        tlb_inv_en,
    input wire [1:0]  tlb_inv_scope,
    input wire [3:0]  mmu_ctx_asid_event,
    input wire [3:0]  mmu_ctx_root_event,
    input wire [3:0]  mmu_ctx_page_event,
    input wire [5:0]  mmu_ipi0_status,
    input wire [5:0]  mmu_ipi1_status,
    input wire        core1_reset_req,

    // 5. 6x6 AXI4 Crossbar, Snoop Queues & Hardware RAS Timeout Guard
    input wire [5:0]  xbar_m_arvalid,
    input wire [5:0]  xbar_m_awvalid,
    input wire [4:0]  xbar_s_arvalid,
    input wire [4:0]  xbar_s_awvalid,
    input wire        xbar_dec_rvalid,
    input wire        xbar_dec_bvalid,
    input wire        s2_timeout_irq,
    input wire        mem_p0_v,
    input wire        mem_p1_v,
    input wire        jtag_snoop_push,

    // 6. Commercial DDR4 Controller, SECDED ECC & Digital PHY
    input wire [3:0]  dfi_cs_n,
    input wire [3:0]  dfi_act_n,
    input wire [3:0]  dfi_ras_n,
    input wire [3:0]  dfi_cas_n,
    input wire [3:0]  dfi_we_n,
    input wire [7:0]  dfi_bg,
    input wire [7:0]  dfi_bank,
    input wire        ddr_sr_active,
    input wire        ddr_pd_active,
    input wire        ddr_alert_low,
    input wire [1:0]  ddr_map_mode,
    input wire [1:0]  ddr_page_policy,
    input wire [1:0]  ddr_fe_rr_state,
    input wire [2:0]  ddr_fe_wr_state,
    input wire        ddr_ecc_sbe,
    input wire        ddr_ecc_dbe,
    input wire        ddr_scrub_en,
    input wire [2:0]  phy_train_stage,
    input wire        phy_train_done,
    input wire        phy_bist_done,
    input wire        phy_bist_pass,

    // 7. Commercial Gateway Peripherals, Security, PMU & EJTAG TAP
    input wire        rmii_txen,
    input wire        rmii_crs_dv,
    input wire [7:0]  eth_int_src,
    input wire        eth_mdc,
    input wire [1:0]  qspi_arb_owner,
    input wire        qspi_arb_wait,
    input wire [3:0]  dma_ch_busy,
    input wire        dma_sg_active,
    input wire        dma_any_err,
    input wire        i2c_sr_rxack,
    input wire        i2c_sr_al,
    input wire        i2c_sr_tip,
    input wire        i2c_SlaveStretch,
    input wire        uart_tx_busy,
    input wire        uart_rx_valid,
    input wire        uart_par_err,
    input wire        uart_loop_en,
    input wire        crypto_aes_done,
    input wire        crypto_sha_done,
    input wire        crypto_cg_en,
    input wire        efuse_jtag_lock,
    input wire        efuse_pslverr,
    input wire        pmu_c0_clk_en,
    input wire        pmu_c1_clk_en,
    input wire        ejtag_auth_unlocked,
    input wire        ejtag_m_req
);

    // =========================================================================
    // 1. Chip-Pin DFT, Clocking, PLL & Reset Modes
    // =========================================================================
    covergroup cg_dft_clk_rst_modes @(posedge ref_clk);
        option.per_instance = 1;
        cp_rst_pad    : coverpoint rst_n_pad      { bins low = {1'b0}; bins high = {1'b1}; }
        cp_pll_bypass : coverpoint pll_bypass     { bins pll = {1'b0}; bins byp  = {1'b1}; }
        cp_pll_lock   : coverpoint pll_lock_pad   { bins unlk= {1'b0}; bins lk   = {1'b1}; }
        cp_scan_mode  : coverpoint scan_mode      { bins func= {1'b0}; bins scan = {1'b1}; }
        cp_scan_en    : coverpoint scan_en        { bins off = {1'b0}; bins on   = {1'b1}; }
        cp_dft_cg_en  : coverpoint dft_cg_en      { bins off = {1'b0}; bins on   = {1'b1}; }
        cp_mbist_mode : coverpoint mbist_mode     { bins off = {1'b0}; bins on   = {1'b1}; }
        cp_trst_n     : coverpoint trst_n         { bins rst = {1'b0}; bins run  = {1'b1}; }
        cp_wdt_reset  : coverpoint chip_wdt_reset { bins idle= {1'b0}; bins fire = {1'b1}; }
        cx_scan_dft   : cross cp_scan_mode, cp_scan_en;
    endgroup

    // =========================================================================
    // 2. Dual-Core MIPS32 R2 Privilege, Exceptions, MDU & Interrupts
    // =========================================================================
    wire [2:0] c0_mode_enc = c0_debug_mode ? 3'd4 :
                             c0_cp0_status[2] ? 3'd3 :
                             c0_cp0_status[1] ? 3'd2 :
                             (c0_cp0_status[4:3] == 2'b10 && c0_cp0_status[25]) ? 3'd5 :
                             (c0_cp0_status[4:3] == 2'b10) ? 3'd1 : 3'd0;

    wire [2:0] c1_mode_enc = c1_debug_mode ? 3'd4 :
                             c1_cp0_status[2] ? 3'd3 :
                             c1_cp0_status[1] ? 3'd2 :
                             (c1_cp0_status[4:3] == 2'b10 && c1_cp0_status[25]) ? 3'd5 :
                             (c1_cp0_status[4:3] == 2'b10) ? 3'd1 : 3'd0;

    covergroup cg_dual_core_isa_priv_exc @(posedge sys_clk iff (sys_rst_n && !scan_mode));
        option.per_instance = 1;

        cp_c0_priv_mode : coverpoint c0_mode_enc {
            bins kernel  = {3'd0};
            bins user    = {3'd1};
            bins exl     = {3'd2};
            bins erl     = {3'd3};
            bins debug   = {3'd4};
            bins user_re = {3'd5};
        }
        cp_c1_priv_mode : coverpoint c1_mode_enc iff (c1_rst_n) {
            bins kernel  = {3'd0};
            bins user    = {3'd1};
            bins exl     = {3'd2};
            bins erl     = {3'd3};
            bins debug   = {3'd4};
            bins user_re = {3'd5};
        }
        cp_c0_exc_code : coverpoint c0_wb_exc_code iff (c0_wb_exc_req) {
            bins exc_int    = {5'h00};
            bins exc_mod    = {5'h01};
            bins exc_tlbl   = {5'h02};
            bins exc_tlbs   = {5'h03};
            bins exc_adel   = {5'h04};
            bins exc_ades   = {5'h05};
            bins exc_ibe    = {5'h06};
            bins exc_dbe    = {5'h07};
            bins exc_sys    = {5'h08};
            bins exc_bp     = {5'h09};
            bins exc_ri     = {5'h0a};
            bins exc_cpu    = {5'h0b};
            bins exc_ov     = {5'h0c};
            bins exc_tr     = {5'h0d};
            bins exc_mcheck = {5'h18};
            bins exc_cerr   = {5'h1e};
        }
        cp_c1_exc_active : coverpoint c1_wb_exc_code iff (c1_rst_n && c1_wb_exc_req) {
            bins exc_int    = {5'h00};
            bins exc_tlb    = {5'h01, 5'h02, 5'h03};
            bins exc_addr   = {5'h04, 5'h05};
            bins exc_trap   = {5'h08, 5'h09, 5'h0a, 5'h0c, 5'h0d};
            bins exc_mcheck = {5'h18};
        }
        cp_c0_exc_bd : coverpoint c0_wb_bd iff (c0_wb_exc_req) {
            bins normal     = {1'b0};
            bins delay_slot = {1'b1};
        }
        cp_c0_mdu_op : coverpoint c0_mdu_op iff (c0_mdu_issue) {
            bins mult  = {4'd0};
            bins multu = {4'd1};
            bins div   = {4'd2};
            bins divu  = {4'd3};
            bins madd  = {4'd8};
            bins maddu = {4'd9};
            bins msub  = {4'd10};
            bins msubu = {4'd11};
            bins mul   = {4'd12};
        }
        cp_c1_mdu_op : coverpoint c1_mdu_op iff (c1_rst_n && c1_mdu_issue) {
            bins mul_family = {4'd0, 4'd1, 4'd8, 4'd9, 4'd10, 4'd11, 4'd12};
            bins div_family = {4'd2, 4'd3};
        }
        cp_mdu_irq_flush : coverpoint (c0_mdu_busy && c0_mdu_flush) {
            bins no_flush  = {1'b0};
            bins mid_flush = {1'b1};
        }
        cp_c1_ext_irq_src : coverpoint c1_ext_int iff (c1_rst_n && (|c1_ext_int)) {
            wildcard bins mmu_ipi = {3'b??1};
            wildcard bins smp_ipi = {3'b?1?};
            wildcard bins smp_vic = {3'b1??};
        }
    endgroup

    // =========================================================================
    // 3. Dual-Core SCU MESI Coherency, D$ Race Handling & Dual 4-Way WB L2
    // =========================================================================
    wire uc_coh_active = (c0_dcache_state == 5'd24) || (c0_dcache_state == 5'd25) ||
                         (c1_dcache_state == 5'd24) || (c1_dcache_state == 5'd25);
    wire uc_coh_rd_hit = (c0_dcache_state == 5'd24) || (c1_dcache_state == 5'd24);

    covergroup cg_scu_mesi_l2_coherency @(posedge sys_clk iff (sys_rst_n && !scan_mode));
        option.per_instance = 1;

        cp_scu_c0_cmd : coverpoint scu_c0_req_cmd iff (scu_c0_req_valid && scu_c0_req_ready) {
            bins rd_shared    = {2'd0};
            bins rd_unique    = {2'd1};
            bins clean_unique = {2'd2};
            bins writeback    = {2'd3};
        }
        cp_scu_c1_cmd : coverpoint scu_c1_req_cmd iff (scu_c1_req_valid && scu_c1_req_ready) {
            bins rd_shared    = {2'd0};
            bins rd_unique    = {2'd1};
            bins clean_unique = {2'd2};
            bins writeback    = {2'd3};
        }
        cp_scu_c0_peer_src : coverpoint scu_c0_resp_from_peer iff (scu_c0_resp_valid) {
            bins from_l2   = {1'b0};
            bins from_peer = {1'b1};
        }
        cp_scu_c1_peer_src : coverpoint scu_c1_resp_from_peer iff (scu_c1_resp_valid) {
            bins from_l2   = {1'b0};
            bins from_peer = {1'b1};
        }
        cp_uc_coh_self_snoop : coverpoint {uc_coh_active, uc_coh_rd_hit} {
            bins idle         = {2'b00};
            bins uc_coh_merge = {2'b10};
            bins uc_coh_rd    = {2'b11};
        }
        cp_ll_sc_snoop_abort : coverpoint (c0_sc_aborted || c1_sc_aborted) {
            bins clean   = {1'b0};
            bins aborted = {1'b1};
        }
        cp_sram_l2_fsm : coverpoint {sram_l2_uncached, sram_l2_state} {
            wildcard bins lookup_hit   = {5'b0_0001, 5'b0_0010};
            wildcard bins dirty_evict  = {5'b0_0011, 5'b0_0100, 5'b0_0101};
            wildcard bins miss_refill  = {5'b0_0110, 5'b0_0111};
            wildcard bins uc_bypass    = {5'b1_????};
        }
        cp_ddr_l2_fsm : coverpoint {ddr_l2_uncached, ddr_l2_state} {
            wildcard bins lookup_hit   = {5'b0_0001, 5'b0_0010};
            wildcard bins dirty_evict  = {5'b0_0011, 5'b0_0100, 5'b0_0101};
            wildcard bins miss_refill  = {5'b0_0110, 5'b0_0111};
            wildcard bins uc_bypass    = {5'b1_????};
        }
    endgroup

    // =========================================================================
    // 4. Dual-Core MMU, 64-Entry JTLB, uTLB, Context Allocators & IPI Shootdown
    // =========================================================================
    wire [5:0] ipi_any_status = mmu_ipi0_status | mmu_ipi1_status;

    covergroup cg_mmu_tlb_shootdown @(posedge sys_clk iff (sys_rst_n && !scan_mode));
        option.per_instance = 1;

        cp_c0_tlb_op : coverpoint c0_tlb_op iff (|c0_tlb_op) {
            bins tlbr  = {3'b001};
            bins tlbwi = {3'b010};
            bins tlbwr = {3'b011};
            bins tlbp  = {3'b100};
        }
        cp_c1_tlb_op : coverpoint c1_tlb_op iff (c1_rst_n && (|c1_tlb_op)) {
            bins tlbr  = {3'b001};
            bins tlbwi = {3'b010};
            bins tlbwr = {3'b011};
            bins tlbp  = {3'b100};
        }
        cp_tlbp_outcome : coverpoint {c0_tlb_probe_hit, c0_tlb_probe_multi} iff (c0_tlb_op == 3'b100) {
            bins miss       = {2'b00};
            bins single_hit = {2'b10};
            bins multi_hit  = {2'b11};
        }
        cp_pagemask_sizes : coverpoint c0_pagemask {
            bins pm_4k   = {16'h0000};
            bins pm_16k  = {16'h0003};
            bins pm_64k  = {16'h000f};
            bins pm_256k = {16'h003f};
            bins pm_1m   = {16'h00ff};
            bins pm_4m   = {16'h03ff};
            bins pm_16m  = {16'h0fff};
        }
        cp_utlb_hits : coverpoint {c0_utlb_i_hit, c0_utlb_d_hit} {
            bins both_miss = {2'b00};
            bins d_only    = {2'b01};
            bins i_only    = {2'b10};
            bins both_hit  = {2'b11};
        }
        cp_tlb_inv_scope : coverpoint tlb_inv_scope iff (tlb_inv_en) {
            bins page_scope    = {2'd0};
            bins asid_scope    = {2'd1};
            bins dynamic_scope = {2'd2};
        }
        cp_ctx_alloc_events : coverpoint (mmu_ctx_asid_event | mmu_ctx_root_event | mmu_ctx_page_event) {
            wildcard bins alloc_ok       = {4'b???1};
            wildcard bins alloc_full     = {4'b??1?};
            wildcard bins release_ok     = {4'b?1??};
            wildcard bins release_reject = {4'b1???};
        }
        cp_ipi_shootdown : coverpoint {core1_reset_req, ipi_any_status[5:2]} {
            wildcard bins done_ok      = {5'b?_???1};
            wildcard bins timeout_err  = {5'b?_??1?};
            wildcard bins busy_reject  = {5'b?_?1??};
            wildcard bins stale_ack    = {5'b?_1???};
            wildcard bins c1_rst_byp   = {5'b1_????};
        }
    endgroup

    // =========================================================================
    // 5. 6x6 AXI4 Fabric Arbitration, Snoop Queues & Hardware RAS Guard
    // =========================================================================
    wire [5:0] xbar_m_act = xbar_m_arvalid | xbar_m_awvalid;
    wire [2:0] active_m_cnt = $countones(xbar_m_act);

    covergroup cg_axi_fabric_ras @(posedge sys_clk iff (sys_rst_n && !scan_mode));
        option.per_instance = 1;

        cp_masters : coverpoint xbar_m_act iff (|xbar_m_act) {
            wildcard bins m0_c0_i     = {6'b????_?1};
            wildcard bins m1_c0_d_scu = {6'b????_1?};
            wildcard bins m2_dma_eth  = {6'b???1_??};
            wildcard bins m3_ejtag    = {6'b??1?_??};
            wildcard bins m5_c1_axi   = {6'b1???_??};
        }
        cp_slaves_rd : coverpoint {xbar_dec_rvalid, xbar_s_arvalid} iff (|{xbar_dec_rvalid, xbar_s_arvalid}) {
            wildcard bins s0_sram    = {6'b?_????1};
            wildcard bins s1_apb     = {6'b?_???1?};
            wildcard bins s2_qspi    = {6'b?_??1??};
            wildcard bins s3_ddr4    = {6'b?_?1???};
            wildcard bins s4_bootrom = {6'b?_1????};
            wildcard bins decerr_rd  = {6'b1_?????};
        }
        cp_slaves_wr : coverpoint {xbar_dec_bvalid, xbar_s_awvalid} iff (|{xbar_dec_bvalid, xbar_s_awvalid}) {
            wildcard bins s0_sram    = {6'b?_????1};
            wildcard bins s1_apb     = {6'b?_???1?};
            wildcard bins s2_qspi_ro = {6'b?_??1??};
            wildcard bins s3_ddr4    = {6'b?_?1???};
            wildcard bins s4_rom_ro  = {6'b?_1????};
            wildcard bins decerr_wr  = {6'b1_?????};
        }
        cp_contention : coverpoint active_m_cnt {
            bins single_m = {3'd1};
            bins dual_m   = {3'd2};
            bins multi_m  = {[3'd3:3'd5]};
        }
        cp_ras_guard_irq : coverpoint s2_timeout_irq {
            bins healthy  = {1'b0};
            bins tripped  = {1'b1};
        }
        cp_snoop_queues : coverpoint {jtag_snoop_push, mem_p1_v, mem_p0_v} {
            wildcard bins mem_q_depth1 = {3'b?_01};
            wildcard bins mem_q_depth2 = {3'b?_11};
            wildcard bins jtag_q_push  = {3'b1_??};
        }
    endgroup

    // =========================================================================
    // 6. Commercial DDR4 Controller, 16-Bank JEDEC, SECDED ECC & PHY
    // =========================================================================
    wire [3:0] dfi_ph_cmd = {
        (!dfi_cs_n[3]) && ((!dfi_act_n[3]) || (dfi_act_n[3] && dfi_ras_n[3] && (!dfi_cas_n[3]))),
        (!dfi_cs_n[2]) && ((!dfi_act_n[2]) || (dfi_act_n[2] && dfi_ras_n[2] && (!dfi_cas_n[2]))),
        (!dfi_cs_n[1]) && ((!dfi_act_n[1]) || (dfi_act_n[1] && dfi_ras_n[1] && (!dfi_cas_n[1]))),
        (!dfi_cs_n[0]) && ((!dfi_act_n[0]) || (dfi_act_n[0] && dfi_ras_n[0] && (!dfi_cas_n[0])))
    };
    wire [3:0] dfi_cmd_bg_ba = dfi_ph_cmd[0] ? {dfi_bg[1:0], dfi_bank[1:0]} :
                               dfi_ph_cmd[1] ? {dfi_bg[3:2], dfi_bank[3:2]} :
                               dfi_ph_cmd[2] ? {dfi_bg[5:4], dfi_bank[5:4]} :
                                               {dfi_bg[7:6], dfi_bank[7:6]};
    wire _unused_dfi_we = |dfi_we_n;

    covergroup cg_ddr4_jedec_ecc_phy @(posedge sys_clk iff (sys_rst_n && !scan_mode));
        option.per_instance = 1;

        cp_16_banks : coverpoint dfi_cmd_bg_ba iff (|dfi_ph_cmd) {
            bins bg_ba[] = {[4'h0:4'hF]};
        }
        cp_lp_alert_modes : coverpoint {ddr_alert_low, ddr_pd_active, ddr_sr_active} {
            wildcard bins self_refresh = {3'b??1};
            wildcard bins power_down   = {3'b?1?};
            wildcard bins ca_par_alert = {3'b1??};
        }
        cp_addr_map : coverpoint ddr_map_mode {
            bins mode_rbc = {2'd0};
            bins mode_rcb = {2'd1};
            bins mode_brc = {2'd2};
        }
        cp_page_policy : coverpoint ddr_page_policy {
            bins open_page  = {2'd0};
            bins close_page = {2'd1};
            bins smart_page = {2'd2};
        }
        cp_axi_fe_4k_err : coverpoint {(ddr_fe_wr_state == 3'd5), (ddr_fe_rr_state == 2'd2)} {
            bins normal       = {2'b00};
            bins rd_4k_slverr = {2'b01};
            bins wr_4k_slverr = {2'b10};
        }
        cp_ecc_ras : coverpoint {ddr_scrub_en, ddr_ecc_dbe, ddr_ecc_sbe} {
            wildcard bins sbe_corr  = {3'b??1};
            wildcard bins dbe_det   = {3'b?1?};
            wildcard bins hw_scrub  = {3'b1??};
        }
        cp_phy_train_bist : coverpoint {phy_bist_done && phy_bist_pass, phy_train_done, phy_train_stage} {
            wildcard bins stg_wlvl  = {5'b??_001};
            wildcard bins stg_gate  = {5'b??_010};
            wildcard bins stg_rdeye = {5'b??_011};
            wildcard bins stg_wreye = {5'b??_100};
            wildcard bins stg_vref  = {5'b??_101};
            wildcard bins trn_done  = {5'b?1_???};
            wildcard bins bist_ok   = {5'b1?_???};
        }
    endgroup

    // =========================================================================
    // 7. Commercial Gateway Peripherals, Security, PMU & EJTAG TAP
    // =========================================================================
    covergroup cg_gateway_peripherals @(posedge sys_clk iff (sys_rst_n && !scan_mode));
        option.per_instance = 1;

        cp_eth_rmii_mdio : coverpoint {eth_mdc, eth_int_src[3], eth_int_src[2], rmii_crs_dv, rmii_txen} {
            wildcard bins rmii_tx     = {5'b????1};
            wildcard bins rmii_rx     = {5'b???1?};
            wildcard bins rxb_ok_irq  = {5'b??1??};
            wildcard bins rxe_err_irq = {5'b?1???};
            wildcard bins mdio_clk    = {5'b1????};
        }
        cp_qspi_pin_arb : coverpoint {qspi_arb_wait, qspi_arb_owner} {
            wildcard bins owner_idle = {3'b?_00};
            wildcard bins owner_mem  = {3'b?_01};
            wildcard bins owner_cmd  = {3'b?_10};
            wildcard bins cmd_wait   = {3'b1_??};
        }
        cp_dma_engine : coverpoint {dma_any_err, dma_sg_active, dma_ch_busy} {
            wildcard bins ch0_busy = {6'b??_???1};
            wildcard bins ch1_busy = {6'b??_??1?};
            wildcard bins ch2_busy = {6'b??_?1??};
            wildcard bins ch3_busy = {6'b??_1???};
            wildcard bins sg_mode  = {6'b?1_????};
            wildcard bins err_det  = {6'b1?_????};
        }
        cp_i2c_master : coverpoint {i2c_SlaveStretch, i2c_sr_al, i2c_sr_rxack, i2c_sr_tip} {
            wildcard bins tip_ack     = {4'b??01};
            wildcard bins tip_nack    = {4'b??1?};
            wildcard bins arb_loss    = {4'b?1??};
            wildcard bins clk_stretch = {4'b1???};
        }
        cp_uart_16550 : coverpoint {uart_loop_en, uart_par_err, uart_rx_valid, uart_tx_busy} {
            wildcard bins tx_active = {4'b???1};
            wildcard bins rx_byte   = {4'b??1?};
            wildcard bins par_err   = {4'b?1??};
            wildcard bins loopback  = {4'b1???};
        }
        cp_crypto_icg : coverpoint {(!crypto_cg_en), crypto_sha_done, crypto_aes_done} {
            wildcard bins aes_done = {3'b??1};
            wildcard bins sha_done = {3'b?1?};
            wildcard bins icg_gate = {3'b1??};
        }
        cp_efuse_rot : coverpoint {efuse_pslverr, efuse_jtag_lock} {
            wildcard bins jtag_lock_fuse = {2'b?1};
            wildcard bins prog_lock_err  = {2'b1?};
        }
        cp_pmu_ejtag : coverpoint {ejtag_m_req, ejtag_auth_unlocked, (!pmu_c1_clk_en), (!pmu_c0_clk_en)} {
            wildcard bins c0_sleep_gate = {4'b???1};
            wildcard bins c1_sleep_gate = {4'b??1?};
            wildcard bins ejtag_auth    = {4'b?1??};
            wildcard bins ejtag_axi_req = {4'b1???};
        }
    endgroup

    cg_dft_clk_rst_modes      u_cg_dft_clk_rst      = new();
    cg_dual_core_isa_priv_exc u_cg_dual_core_cpu    = new();
    cg_scu_mesi_l2_coherency  u_cg_scu_mesi_l2      = new();
    cg_mmu_tlb_shootdown      u_cg_mmu_tlb          = new();
    cg_axi_fabric_ras         u_cg_axi_fabric_ras   = new();
    cg_ddr4_jedec_ecc_phy     u_cg_ddr4_jedec_ecc   = new();
    cg_gateway_peripherals    u_cg_gateway_periphs  = new();

endmodule
