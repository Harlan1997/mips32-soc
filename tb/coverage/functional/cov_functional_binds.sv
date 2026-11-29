`ifndef COV_FUNCTIONAL_BINDS_SV
`define COV_FUNCTIONAL_BINDS_SV

`ifdef COV_BIND_CPU
bind mips_cpu cov_cpu_isa_pipeline u_cov_cpu_isa_pipeline (
    .clk                    (clk),
    .rst_n                  (rst_n),
    .id_inst                (id_inst),
    .id_control_valid       (id_control_valid),
    .id_branch_taken        (id_branch_taken),
    .id_branch_likely_annul (id_branch_likely_annul),
    .stall_req_id           (stall_req_id),
    .global_stall           (global_stall),
    .exception_flush        (exception_flush),
    .fw_ex_we               (fw_ex_we),
    .ex_waddr               (ex_waddr),
    .fw_mem_we              (fw_mem_we),
    .mem_waddr              (mem_waddr),
    .wb_arch_valid          (wb_arch_valid),
    .wb_commit_valid        (wb_commit_valid),
    .wb_except_req          (wb_except_req),
    .wb_except_code         (wb_except_code),
    .wb_bd                  (wb_bd),
    .wb_is_eret             (wb_is_eret),
    .cp0_exl                (cp0_exl),
    .interrupt_accept       (interrupt_accept),
    .wb_inst                (wb_inst)
);

bind mips_bpu cov_bpu u_cov_bpu (
    .clk                (clk),
    .rst_n              (rst_n),
    .if_valid           (if_valid),
    .predict_hit        (predict_hit),
    .predict_taken      (predict_taken),
    .resolve_valid      (resolve_valid),
    .resolve_taken      (resolve_taken),
    .resolve_mispredict (resolve_mispredict)
);

bind mips_mdu cov_mdu u_cov_mdu (
    .clk         (clk),
    .rst_n       (rst_n),
    .issue_valid (issue_valid),
    .flush       (flush),
    .op          (op),
    .rs_val      (rs_val),
    .rt_val      (rt_val),
    .done_pulse  (done_pulse)
);
`endif

`ifdef COV_BIND_MMU
bind mips_tlb cov_mmu_tlb u_cov_mmu_tlb (
    .clk             (clk),
    .rst_n           (rst_n),
    .wr_en           (wr_en),
    .wr_mask         (wr_mask),
    .wr_asid         (wr_asid),
    .wr_entrylo0     (wr_entrylo0),
    .wr_entrylo1     (wr_entrylo1),
    .inv_en          (inv_en),
    .inv_scope       (inv_scope),
    .lookup0_hit     (lookup0_hit),
    .lookup0_v       (lookup0_v),
    .lookup0_d       (lookup0_d),
    .lookup0_asid    (lookup0_asid),
    .lookup1_hit     (lookup1_hit),
    .lookup1_v       (lookup1_v),
    .lookup1_d       (lookup1_d),
    .lookup1_asid    (lookup1_asid),
    .probe_hit       (probe_hit),
    .probe_multi_hit (probe_multi_hit)
);

bind mips_mmu cov_mmu_unit u_cov_mmu_unit (
    .req_valid      (req_valid),
    .req_va         (req_va),
    .req_is_store   (req_is_store),
    .req_is_fetch   (req_is_fetch),
    .is_kernel      (is_kernel),
    .is_supervisor  (is_supervisor),
    .translation_ok (translation_ok),
    .fault_type     (fault_type),
    .cache_attr     (cache_attr)
);

bind mips_page_table_walker cov_mmu_ptw u_cov_mmu_ptw (
    .clk              (clk),
    .rst_n            (rst_n),
    .req_valid        (req_valid),
    .req_ready        (req_ready),
    .access           (access),
    .user_mode        (user_mode),
    .resp_valid       (resp_valid),
    .fault_valid      (fault_valid),
    .fault_code       (fault_code),
    .pte_update_valid (pte_update_valid),
    .pte_update_ready (pte_update_ready),
    .pte_update_error (pte_update_error),
    .state            (state)
);
`endif

`ifdef COV_BIND_CACHE_BLK
bind icache cov_icache u_cov_icache (
    .clk             (clk),
    .rst_n           (rst_n),
    .cpu_req         (cpu_req),
    .cpu_uncacheable (cpu_uncacheable),
    .cpu_addr_ok     (cpu_addr_ok),
    .cpu_data_ok     (cpu_data_ok),
    .cpu_bus_error   (cpu_bus_error),
    .cpu_cache_error (cpu_cache_error),
    .cache_op_valid  (cache_op_valid),
    .cache_op        (cache_op),
    .cache_op_done   (cache_op_done),
    .cache_hit       (cache_hit)
);

bind dcache cov_dcache u_cov_dcache (
    .clk                   (clk),
    .rst_n                 (rst_n),
    .cpu_req               (cpu_req),
    .cpu_we                (cpu_we),
    .uncacheable           (uncacheable),
    .cpu_data_ok           (cpu_data_ok),
    .cpu_bus_error         (cpu_bus_error),
    .cpu_cache_error       (cpu_cache_error),
    .cache_hit_for_request (cache_hit_for_request),
    .victim_dirty          (victim_dirty),
    .cache_op_valid        (cache_op_valid),
    .cache_op              (cache_op),
    .cache_op_done         (cache_op_done),
    .coh_snoop_valid       (coh_snoop_valid),
    .coh_snoop_index_hit   (coh_snoop_index_hit),
    .state                 (state)
);

bind l2_cache_wt cov_l2_cache_wt u_cov_l2_cache_wt (
    .clk       (clk),
    .rst_n     (rst_n),
    .state     (state),
    .hit       (hit),
    .snoop_hit (snoop_hit),
    .s_bvalid  (s_bvalid),
    .s_bresp   (s_bresp),
    .s_rvalid  (s_rvalid),
    .s_rresp   (s_rresp)
);
`endif

`ifdef COV_BIND_CACHE_NB
bind l1_cache_nb cov_l1_cache_nb u_cov_l1_cache_nb (
    .clk                    (clk),
    .rst_n                  (rst_n),
    .cpu_valid              (cpu_valid),
    .cpu_ready              (cpu_ready),
    .cpu_we                 (cpu_we),
    .hit                    (hit),
    .merge_mshr             (merge_mshr),
    .free_mshr              (free_mshr),
    .mshr_occupancy         (mshr_occupancy),
    .wb_occupancy           (wb_occupancy),
    .rsp_valid              (rsp_valid),
    .rsp_error              (rsp_error),
    .cache_maint_invalidate (cache_maint_invalidate),
    .cache_maint_done       (cache_maint_done),
    .coh_snoop_valid        (coh_snoop_valid),
    .snoop_line_hit         (snoop_line_hit),
    .snoop_mshr_match       (snoop_mshr_match)
);
`endif

`ifdef COV_BIND_FPU
bind mips_fpu cov_fpu_ieee u_cov_fpu_ieee (
    .op                (op),
    .a                 (a),
    .b                 (b),
    .fmt_double        (fmt_double),
    .rounding_mode     (rounding_mode),
    .flush_subnormals  (flush_subnormals),
    .a_double          (a_double),
    .b_double          (b_double),
    .exception_flags   (exception_flags),
    .compare_condition (compare_condition),
    .compare_true      (compare_true)
);
`endif

`ifdef COV_BIND_FABRIC
bind axi_crossbar cov_fabric_xbar u_cov_fabric_xbar (
    .clk        (clk),
    .rst_n      (rst_n),
    .m_arvalid  (m_arvalid),
    .m_arready  (m_arready),
    .m_awvalid  (m_awvalid),
    .m_awready  (m_awready),
    .m_rvalid   (m_rvalid),
    .m_rresp    (m_rresp),
    .m_bvalid   (m_bvalid),
    .m_bresp    (m_bresp),
    .dec_rvalid (dec_rvalid),
    .dec_bvalid (dec_bvalid)
);
`endif

`ifdef COV_BIND_DDR4
bind axi_ddr4_controller cov_ddr4_ctrl u_cov_ddr4_ctrl (
    .clk                     (clk),
    .rst_n                   (rst_n),
    .s_awvalid               (s_awvalid),
    .s_awready               (s_awready),
    .s_arvalid               (s_arvalid),
    .s_arready               (s_arready),
    .s_awlen                 (s_awlen),
    .s_arlen                 (s_arlen),
    .refresh_busy            (refresh_busy),
    .init_done               (init_done),
    .fatal_error             (fatal_error),
    .ecc_correctable_error   (ecc_correctable_error),
    .ecc_uncorrectable_error (ecc_uncorrectable_error)
);
`endif

`ifdef COV_BIND_QSPI
bind qspi_axi_xip cov_qspi_xip u_cov_qspi_xip (
    .clk                  (clk),
    .rst_n                (rst_n),
    .s_arvalid            (s_arvalid),
    .s_arready            (s_arready),
    .s_arlen              (s_arlen),
    .s_rvalid             (s_rvalid),
    .s_rresp              (s_rresp),
    .state                (state),
    .retry_request        (retry_request),
    .retry_terminal_error (retry_terminal_error)
);
`endif

`ifdef COV_BIND_DMA
bind apb_axi_dma cov_dma u_cov_dma (
    .clk       (clk),
    .rst_n     (rst_n),
    .m_awvalid (m_awvalid),
    .m_arvalid (m_arvalid),
    .m_bvalid  (m_bvalid),
    .m_bresp   (m_bresp),
    .m_rvalid  (m_rvalid),
    .m_rresp   (m_rresp),
    .ch_int    (ch_int)
);
`endif

`ifdef COV_BIND_SOC_PERIPHS
bind mips_soc_impl cov_vic_uart_wdt u_cov_vic_uart_wdt (
    .clk         (clk),
    .rst_n       (soc_rst_n),
    .vic_irq     (u_peripheral_subsystem.u_apb_pic.irq),
    .vic_prio    (u_peripheral_subsystem.u_apb_pic.vec_prio),
    .uart_rx_irq (u_peripheral_subsystem.u_apb_uart.rx_irq),
    .uart_tx_irq (u_peripheral_subsystem.u_apb_uart.tx_irq),
    .uart_cts_n  (uart_cts_n),
    .wdt_reset   (u_peripheral_subsystem.u_apb_wdt.wdt_reset)
);
`endif

`endif
