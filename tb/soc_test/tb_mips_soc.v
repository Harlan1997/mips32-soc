// =============================================================================
// File Name: tb_mips_soc.v
// Design:    Testbench for MIPS32 SoC Top
// Author:    Antigravity
// =============================================================================

`ifdef SOC_FAST_SIM
`timescale 1ps/1ps
`else
`timescale 1ns/1ps
`endif
`include "soc_legacy_observation_if.sv"
`ifdef TB_RETIRE_TRACE
`include "../uvm_tb/tb_top/soc_observation_if.sv"
`include "../uvm_tb/tb_top/soc_observation_bind.sv"
`include "../isa_ref/retire_trace_capture.sv"
`endif

`ifdef TB_L1_NONBLOCKING
`ifdef SOC_CPU_NONBLOCKING_ENABLE
`define TB_DCACHE_PATH u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache
`else
`define TB_DCACHE_PATH u_soc.u_impl.u_core_subsystem.u_core.g_blocking.u_dcache
`endif
`else
`define TB_DCACHE_PATH u_soc.u_impl.u_core_subsystem.u_core.g_blocking.u_dcache
`endif

// The Linux forwarding trace is shared by blocking and nonblocking builds.
// Keep nonblocking-only probes behind compile-time aliases so a blocking
// elaboration does not resolve the absent g_l1_nonblocking generate block.
`ifdef TB_L1_NONBLOCKING
`define TB_NB_TRACE_RSP_VALID u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_rsp_valid
`define TB_NB_TRACE_RSP_ID u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_rsp_id
`define TB_NB_TRACE_RSP_DATA u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_rsp_data
`define TB_NB_TRACE_LINE_RSP_VALID u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_valid
`define TB_NB_TRACE_RVALID u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rvalid
`define TB_NB_TRACE_RID u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rid
`define TB_NB_TRACE_RDATA u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rdata
`define TB_NB_TRACE_LINE_RSP_ADDR u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_addr
`define TB_NB_TRACE_MVALID u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mvalid[0]
`define TB_NB_TRACE_MLINE u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mline[0]
`else
`define TB_NB_TRACE_RSP_VALID 1'b0
`define TB_NB_TRACE_RSP_ID 4'd0
`define TB_NB_TRACE_RSP_DATA 32'd0
`define TB_NB_TRACE_LINE_RSP_VALID 1'b0
`define TB_NB_TRACE_RVALID 1'b0
`define TB_NB_TRACE_RID 4'd0
`define TB_NB_TRACE_RDATA 32'd0
`define TB_NB_TRACE_LINE_RSP_ADDR 32'd0
`define TB_NB_TRACE_MVALID 1'b0
`define TB_NB_TRACE_MLINE 32'd0
`endif
`include "soc_legacy_observation_bind.sv"

module tb_mips_soc;

    reg tck_r = 0;
    reg tms_r = 1;
    reg tdi_r = 0;
    wire tdo;
    wire spi_sclk;
    wire spi_cs_n;
    wire spi_mosi;
    wire [3:0] qspi_io;
    wire uart_tx;
    wire uart_rts_n;
    wire uart_dtr_n;

    reg clk;
    reg rst_n;
    integer soc_timeout_ns;

    wire        legacy_uart_tx_valid;
    wire [7:0]  legacy_uart_tx_data;

    soc_legacy_observation_if legacy_obs_if(clk, rst_n);
`ifdef TB_RETIRE_TRACE
    soc_observation_if retire_obs_if(clk, rst_n);
    retire_trace_capture u_retire_trace_capture(.clk(clk), .rst_n(rst_n),
                                                 .obs_if(retire_obs_if));
`endif
    reg [4095:0] firmware_hex;
`ifdef TB_LINUX_BOOT
    reg [4095:0] ddr_hex;
    // Cycle-derived Linux bounds can exceed a 32-bit signed integer.  Keep
    // the delay value wide so long userspace runs do not wrap early in boot.
    time linux_timeout_ns;
    // Nonblocking Linux can spend several billion SoC cycles in the declared
    // workload. Keep the watchdog wide enough that the requested bound does
    // not wrap through a signed 32-bit integer before simulation starts.
    longint unsigned linux_timeout_cycles;
    integer linux_timeout_grace_cycles;
`endif
`ifdef TB_LINUX_BOOT_TRACE
    // Keep the trace/schedule clock in the same wide domain as the Linux
    // watchdog. Nonblocking Linux may cross 2^31 cycles before its terminal
    // marker, and a wrapped sample would invalidate QEMU peripheral timing.
    longint unsigned linux_trace_cycle;
    integer linux_trace_limit;
    integer linux_terminal_stop;
    integer linux_terminal_progress;
    reg linux_terminal_seen;
    reg linux_terminal_finish_started;
    reg [31:0] linux_retire_count;
    reg linux_trace_limit_finish_started;
    integer linux_irq_schedule_fd;
    reg [4095:0] linux_irq_schedule_path;
    reg [31:0] linux_irq_schedule_start_pc;
    reg [31:0] linux_irq_schedule_retire_base;
    reg linux_irq_schedule_started;
    integer linux_timer_pending_schedule_fd;
    reg [4095:0] linux_timer_pending_schedule_path;
    reg [31:0] linux_timer_pending_schedule_start_pc;
    reg [31:0] linux_timer_pending_schedule_retire_base;
    reg linux_timer_pending_schedule_started;
    integer linux_timer_trace_fd;
    reg [4095:0] linux_timer_trace_path;
    reg linux_timer_event_pending;
    reg linux_timer_event_is_compare_write;
    reg [63:0] linux_timer_event_cycle;
    reg [31:0] linux_timer_event_retire_seq;
    reg [31:0] linux_timer_event_pc;
    reg [31:0] linux_timer_event_pre_count;
    reg [31:0] linux_timer_event_pre_compare;
    reg [31:0] linux_timer_event_pre_cause;
    reg linux_timer_event_pre_cnt_eq_cmp;
    reg [31:0] linux_timer_event_pre_compare_wdata;
    reg linux_timer_event_pre_intr_req;
    reg linux_timer_event_pre_interrupt_accept;
    integer linux_random_schedule_fd;
    integer linux_random_schedule_count;
    reg [4095:0] linux_random_schedule_path;
    reg [31:0] linux_random_schedule_start_pc;
    reg [31:0] linux_random_schedule_retire_base;
    reg linux_random_schedule_started;
    reg linux_irq_accept_prev;
    integer linux_refill_trace;
    integer linux_progress_trace;
    integer linux_timer_heartbeat;
    integer linux_stall_trace;
    integer linux_stall_trace_limit;
    integer linux_stall_trace_count;
    integer linux_stall_trace_cycle_start;
    reg [31:0] linux_stall_trace_pc;
    reg linux_global_stall_prev;
    reg linux_wait_trace_prev;
    reg linux_intr_trace_prev;
    integer linux_exception_trace;
    integer linux_exception_trace_limit;
    integer linux_exception_trace_count;
    integer linux_exception_trace_cycle_start;
    integer linux_exception_trace_cycle_end;
    integer linux_exception_frame_trace;
    integer linux_exception_frame_trace_limit;
    integer linux_exception_frame_trace_count;
    integer linux_exception_frame_trace_cycle_start;
    integer linux_exception_frame_trace_cycle_end;
    integer linux_exception_frame_pending;
    integer linux_exception_frame_pending_cycle;
    reg [31:0] linux_exception_frame_pending_pc;
    reg [4:0]  linux_exception_frame_pending_code;
    reg        linux_exception_frame_pending_interrupt;
    reg        linux_exception_frame_pending_bd;
    integer linux_ebase_trace;
    integer linux_ebase_trace_limit;
    integer linux_ebase_trace_count;
    integer linux_wb_trace;
    integer linux_wb_trace_limit;
    integer linux_wb_trace_count;
    integer linux_wb_trace_cycle_start;
    integer linux_wb_trace_cycle_end;
    integer linux_mode_trace;
    integer linux_mode_trace_limit;
    integer linux_mode_trace_count;
    integer linux_mode_trace_cycle_start;
    integer linux_mode_trace_cycle_end;
    reg     linux_cpu_kernel_prev;
    integer linux_pc_trace;
    integer linux_pc_trace_limit;
    integer linux_pc_trace_count;
    integer linux_pc_trace_retire_only;
    integer linux_pc_trace_cycle_start;
    integer linux_pc_trace_cycle_end;
    reg [31:0] linux_pc_trace_start;
    reg [31:0] linux_pc_trace_end;
    integer linux_focus_trace;
    integer linux_focus_trace_limit;
    integer linux_focus_trace_count;
    integer linux_focus_trace_target_only;
    integer linux_focus_trace_cycle_start;
    integer linux_focus_trace_cycle_end;
    reg [31:0] linux_focus_trace_start;
    reg [31:0] linux_focus_trace_end;
    reg [1023:0] linux_focus_gprs;
    integer linux_focus_gpr_idx;

    function automatic [31:0] get_focus_retire_gpr(input [4:0] reg_idx);
        if (reg_idx == 5'd0)
            get_focus_retire_gpr = 32'd0;
        else if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_we_selected &&
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_waddr_selected == reg_idx)
            get_focus_retire_gpr = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_wdata_selected;
        else
            get_focus_retire_gpr = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[reg_idx];
    endfunction

    function automatic bit is_focus_target_pc(input [31:0] pc);
        is_focus_target_pc = (pc == 32'h88a38c1c) ||
                             (pc == 32'h88a38c24) ||
                             (pc == 32'h88a38978) ||
                             (pc == 32'h88a3897c) ||
                             (pc == 32'h88a38980) ||
                             (pc == 32'h88a38984) ||
                             (pc == 32'h88a3898c) ||
                             (pc == 32'h88a38998);
    endfunction
    integer linux_wait_trace;
    integer linux_wait_trace_limit;
    integer linux_wait_trace_count;
    reg        linux_wait_task_load_valid;
    reg [31:0] linux_wait_task_load_cycle;
    reg [31:0] linux_wait_task_load_pc;
    reg [31:0] linux_wait_task_load_va;
    reg [31:0] linux_wait_task_load_pa;
    reg [31:0] linux_wait_task_load_data;
    reg [31:0] linux_wait_task_load_inst;
    reg     linux_wait_state_prev;
    integer linux_vector_trace;
    integer linux_vector_trace_limit;
    integer linux_vector_trace_count;
    integer linux_cacheop_trace_limit;
    integer linux_cacheop_trace_count;
    reg [26:0] linux_cacheop_trace_line;
    integer linux_cp0_trace_limit;
    integer linux_cp0_trace_count;
    integer linux_cp0_op_trace;
    integer linux_cp0_op_trace_limit;
    integer linux_cp0_op_trace_count;
    integer linux_cp0_op_trace_cycle_start;
    integer linux_cp0_op_trace_cycle_end;
    integer linux_cp0_read_trace_limit;
    integer linux_cp0_read_trace_count;
    integer linux_cp0_read_trace_cycle_start;
    integer linux_cp0_read_trace_cycle_end;
    integer linux_ddr_trace;
    integer linux_ddr_trace_limit;
    integer linux_ddr_trace_count;
    integer linux_late_icache_trace;
    integer linux_late_icache_trace_limit;
    integer linux_late_icache_trace_count;
    integer linux_ddr_write_trace;
    integer linux_ddr_write_trace_limit;
    integer linux_ddr_write_trace_count;
    integer linux_ddr_write_trace_handshake_only;
    integer linux_memory_owner_trace;
    integer linux_memory_owner_trace_limit;
    integer linux_memory_owner_trace_count;
    integer linux_target_dside_trace;
    integer linux_target_dside_trace_limit;
    integer linux_target_dside_trace_count;
    reg [26:0] linux_target_trace_line;
    wire [31:0] linux_target_phys_line = {linux_target_trace_line, 5'd0};
    wire [31:0] linux_target_ddr_word_index =
        (linux_target_phys_line - `SOC_DDR_BASE) >> 2;
    integer linux_ddr_ram_watch;
    initial begin
        linux_ddr_ram_watch = 0;
        if (!$value$plusargs("LINUX_DDR_RAM_WATCH=%d", linux_ddr_ram_watch)) begin end
    end
    always @(u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index]) begin
        if (linux_ddr_ram_watch != 0)
            $display("LINUX_DDR_RAM_CHANGE cycle=%0d index=%0d words=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h",
                linux_trace_cycle,
                linux_target_ddr_word_index,
                u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 0],
                u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 1],
                u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 2],
                u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 3],
                u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 4],
                u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 5],
                u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 6],
                u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 7]);
    end
    // The target Linux line is in the DDR slave window.  The separately
    // instantiated u_axi_sram is the SRAM/L2 slave and is not the owner of
    // this address.  Keep both indices explicit so diagnostics cannot
    // silently attribute a DDR transaction to the low-address SRAM array.
    wire [13:0] linux_target_sram_word_index = linux_target_phys_line[15:2];
    integer linux_target_trace_cycle_start;
    integer linux_target_trace_cycle_end;
    integer linux_delay_trace;
    integer linux_delay_trace_limit;
    integer linux_delay_trace_count;
    integer linux_delay_trace_cycle_start;
    integer linux_delay_trace_cycle_end;
    reg [31:0] linux_delay_trace_start;
    reg [31:0] linux_delay_trace_end;
    integer linux_gpr_trace;
    integer linux_gpr_trace_limit;
    integer linux_gpr_trace_count;
    integer linux_gpr_trace_cycle_start;
    integer linux_gpr_trace_cycle_end;
    reg [4:0] linux_gpr_trace_reg;
    reg [31:0] linux_gpr_trace_pc_start;
    reg [31:0] linux_gpr_trace_pc_end;
    reg [31:0] linux_gpr_trace_value;
    reg        linux_gpr_trace_value_valid;
    integer linux_forward_trace;
    integer linux_forward_trace_limit;
    integer linux_forward_trace_count;
    reg [31:0] linux_forward_trace_start;
    reg [31:0] linux_forward_trace_end;
    integer linux_forward_trace_cycle_start;
    integer linux_forward_trace_cycle_end;
    integer linux_uart_trace;
    integer linux_uart_trace_limit;
    integer linux_uart_trace_count;
    integer linux_uart_trace_cycle_start;
    integer linux_uart_trace_cycle_end;
    integer linux_uart_transcript_fd;
    integer linux_uart_transcript_enabled;
    reg [1023:0] linux_uart_transcript_path;
    integer linux_uart_apb_schedule_fd;
    reg [1023:0] linux_uart_apb_schedule_path;
    integer linux_apb_trace;
    integer linux_apb_trace_limit;
    integer linux_apb_trace_count;
    integer linux_apb_trace_cycle_start;
    integer linux_apb_trace_cycle_end;
    integer linux_apb_select_trace;
    integer linux_apb_select_trace_limit;
    integer linux_apb_select_trace_count;
    integer linux_apb_select_trace_cycle_start;
    integer linux_apb_select_trace_cycle_end;
    integer linux_vic_trace;
    integer linux_vic_trace_limit;
    integer linux_vic_trace_count;
    integer linux_vic_trace_cycle_start;
    integer linux_vic_trace_cycle_end;
    integer linux_vic_accept_trace;
    integer linux_vic_accept_trace_limit;
    integer linux_vic_accept_trace_count;
    integer linux_vic_accept_trace_cycle_start;
    integer linux_vic_accept_trace_cycle_end;
    reg [31:0] linux_vic_prev_raw;
    reg [31:0] linux_vic_prev_pending;
    reg [31:0] linux_vic_prev_enable;
    reg [31:0] linux_vic_prev_active;
    reg        linux_vic_prev_irq;
    reg [7:0]  linux_vic_prev_vec_id;
    integer linux_panic_trace;
    integer linux_panic_trace_limit;
    integer linux_panic_trace_count;
    reg [31:0] linux_panic_trace_start;
    reg [31:0] linux_panic_trace_end;
    integer linux_cache_owner_trace;
    integer linux_cache_owner_trace_limit;
    integer linux_cache_owner_trace_count;
    integer linux_tlb_trace;
    integer linux_tlb_trace_limit;
    integer linux_tlb_trace_count;
    integer linux_tlb_trace_cycle_start;
    integer linux_tlb_trace_cycle_end;
    integer linux_tlb_detail_i;
    integer linux_fault_trace;
    integer linux_fault_trace_limit;
    integer linux_fault_trace_count;
    reg [31:0] linux_fault_trace_start;
    reg [31:0] linux_fault_trace_end;
    integer linux_fault_trace_cycle_start;
    integer linux_fault_trace_cycle_end;
    integer linux_vector_line_trace;
    integer linux_vector_line_trace_limit;
    integer linux_vector_line_trace_count;
    reg [26:0] linux_vector_line;

    // Keep terminal matching byte-oriented.  A packed Verilog string's bit
    // ordering is easy to get wrong, while the guest UART emits CRLF framing.
    function [7:0] linux_terminal_expected_byte;
        input integer index;
        begin
            case (index)
                0:  linux_terminal_expected_byte = 8'h4d; // M
                1:  linux_terminal_expected_byte = 8'h49; // I
                2:  linux_terminal_expected_byte = 8'h50; // P
                3:  linux_terminal_expected_byte = 8'h53; // S
                4:  linux_terminal_expected_byte = 8'h33; // 3
                5:  linux_terminal_expected_byte = 8'h32; // 2
                6:  linux_terminal_expected_byte = 8'h5f; // _
                7:  linux_terminal_expected_byte = 8'h53; // S
                8:  linux_terminal_expected_byte = 8'h4f; // O
                9:  linux_terminal_expected_byte = 8'h43; // C
                10: linux_terminal_expected_byte = 8'h5f; // _
                11: linux_terminal_expected_byte = 8'h4c; // L
                12: linux_terminal_expected_byte = 8'h49; // I
                13: linux_terminal_expected_byte = 8'h4e; // N
                14: linux_terminal_expected_byte = 8'h55; // U
                15: linux_terminal_expected_byte = 8'h58; // X
                16: linux_terminal_expected_byte = 8'h5f; // _
                17: linux_terminal_expected_byte = 8'h54; // T
                18: linux_terminal_expected_byte = 8'h45; // E
                19: linux_terminal_expected_byte = 8'h52; // R
                20: linux_terminal_expected_byte = 8'h4d; // M
                21: linux_terminal_expected_byte = 8'h49; // I
                22: linux_terminal_expected_byte = 8'h4e; // N
                23: linux_terminal_expected_byte = 8'h41; // A
                24: linux_terminal_expected_byte = 8'h4c; // L
                25: linux_terminal_expected_byte = 8'h0d; // CR
                26: linux_terminal_expected_byte = 8'h0a; // LF
                default: linux_terminal_expected_byte = 8'h00;
            endcase
        end
    endfunction
`endif
    integer cp0_interrupt_count;
    integer cp0_syscall_count;
    integer cp0_ri_count;
    integer cp0_adel_count;
    integer cp0_cacheerr_count;
    integer cp0_eret_count;
    integer irq_wb_delay_ex_count;
    integer irq_wb_delay_id_count;
    integer irq_unowned_bd_count;
    integer irq_delay_bubble_mode;
    integer irq_delay_bubble_remaining;
    integer irq_delay_bubble_started;
    integer irq_delay_force_active;
    integer dual_core_ipi_count;
    integer dual_core_reverse_ipi_count;
    integer dual_core_reset_count;
    integer dual_core_exception_count;
`ifdef TB_MMU_HW_WALKER_AD
    integer hw_ad_aw_count;
    integer hw_ad_w_count;
    integer hw_ad_delayed_w_count;
    integer hw_ad_reset_seen;
    integer hw_ad_write_error_seen;
    integer hw_ad_downstream_error_seen;
    reg hw_ad_aw_pending;
    time hw_ad_aw_time;
`endif
`ifdef TB_L1_MAINTENANCE
    integer l1_maintenance_count;
    integer l1_maintenance_refill_count;
    reg l1_maintenance_waiting_refill;
`endif
`ifdef DMA_EVENT_TRACE
    integer dma_event_fd;
    reg [1023:0] dma_event_path;
    reg [3:0] dma_done_seen;
    reg [3:0] dma_err_seen;
    reg [3:0] dma_busy_seen;
    reg [3:0] dma_irq_seen;
`endif

`ifdef TB_DMA_RESET_STRESS
    initial begin
        wait (rst_n === 1'b1);
        wait (u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.busy_r[0] === 1'b1);
        $display("DMA_RESET_STRESS: busy observed, asserting reset in flight");
        #20 rst_n = 1'b0;
        #50 rst_n = 1'b1;
        $display("DMA_RESET_STRESS: reset released");
    end

    always @(posedge clk) begin
        if (rst_n && u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.busy_r[0])
            $display("DMA_RESET_STRESS: live src=%08h dst=%08h len=%0d state=%0d ar=%b r=%b aw=%b w=%b b=%b",
                     u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.cur_src_r[0],
                     u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.cur_dst_r[0],
                     u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.cur_len_r[0],
                     u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.ch_state[0],
                     u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.m_arvalid,
                     u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.m_rvalid,
                     u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.m_awvalid,
                     u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.m_wvalid,
                     u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.m_bvalid);
    end
`endif

`ifdef TB_MMU_OWNER_TRACE
    integer d_fault_owner_trace_count;
    initial d_fault_owner_trace_count = 0;
    always @(posedge clk) begin
        if (rst_n &&
            d_fault_owner_trace_count < 4096) begin
            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.dmem_translation_fault &&
                !u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_pending_q) begin
                $display("D_FAULT_OWNER_CAPTURE cycle=%0d pc=%08h inst=%08h va=%08h code=%0d write=%b asid=%02h",
                    d_fault_owner_trace_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_access_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_capture_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cp0_asid);
                d_fault_owner_trace_count = d_fault_owner_trace_count + 1;
            end
            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_owner_match) begin
                $display("D_FAULT_OWNER_COMMIT cycle=%0d pc=%08h inst=%08h va=%08h code=%0d cp0_bad=%08h match=%b write=%b asid=%02h",
                    d_fault_owner_trace_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_q,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.bad_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_owner_match,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_mem_write_trace,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cp0_asid);
                d_fault_owner_trace_count = d_fault_owner_trace_count + 1;
            end
            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.exception_flush &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.dmem_translation_fault &&
                !u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_owner_match) begin
                $display("D_FAULT_OWNER_SQUASH cycle=%0d owner_pc=%08h owner_inst=%08h owner_va=%08h owner_code=%0d owner_write=%b owner_asid=%02h wb_pc=%08h wb_inst=%08h wb_code=%0d",
                    d_fault_owner_trace_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_pending_q ?
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_owner_pc_q :
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_pending_q ?
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_owner_inst_q :
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_pending_q ?
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_q :
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_access_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_pending_q ?
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_owner_code_q :
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_capture_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_pending_q ?
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_owner_write_q :
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_pending_q ?
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_owner_asid_q :
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cp0_asid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_code);
                d_fault_owner_trace_count = d_fault_owner_trace_count + 1;
            end
        end
    end
`endif

`ifdef TB_LINUX_BOOT_TRACE
    // Keep the Linux diagnostic at the testbench boundary so it cannot alter
    // CPU/cache timing.  The trace is opt-in and samples only the first refill
    // path plus a sparse heartbeat to keep logs bounded.
    always @(posedge clk) begin
        if (!rst_n) begin
            linux_trace_cycle = 0;
            linux_retire_count = 32'd0;
            linux_irq_schedule_retire_base = 32'd0;
            linux_irq_schedule_started = 1'b0;
            linux_timer_pending_schedule_retire_base = 32'd0;
            linux_timer_pending_schedule_started = 1'b0;
            linux_timer_event_pending = 1'b0;
            linux_random_schedule_retire_base = 32'd0;
            linux_random_schedule_started = 1'b0;
            linux_random_schedule_count = 0;
            linux_irq_accept_prev = 1'b0;
            linux_trace_limit_finish_started = 1'b0;
            linux_terminal_progress = 0;
            linux_terminal_seen = 1'b0;
            linux_terminal_finish_started = 1'b0;
            linux_wait_task_load_valid = 1'b0;
            linux_wait_task_load_cycle = 32'd0;
            linux_wait_task_load_pc = 32'd0;
            linux_wait_task_load_va = 32'd0;
            linux_wait_task_load_pa = 32'd0;
            linux_wait_task_load_data = 32'd0;
            linux_wait_task_load_inst = 32'd0;
        end else begin
            linux_trace_cycle = linux_trace_cycle + 1;
            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid)
                linux_retire_count = linux_retire_count + 32'd1;
            if ((linux_timer_pending_schedule_fd != 0 ||
                 linux_timer_trace_fd != 0) &&
                !linux_timer_pending_schedule_started &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc ==
                    linux_timer_pending_schedule_start_pc) begin
                linux_timer_pending_schedule_retire_base =
                    linux_retire_count - 32'd1;
                linux_timer_pending_schedule_started = 1'b1;
            end
            if (linux_timer_pending_schedule_started &&
                !linux_timer_event_pending &&
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.we &&
                 {u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.waddr,
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.wsel} ==
                    {5'd11, 3'd0} ||
                 (!u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause[30] &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cnt_eq_cmp))) begin
                linux_timer_event_pending = 1'b1;
                linux_timer_event_is_compare_write =
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.we &&
                    {u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.waddr,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.wsel} ==
                        {5'd11, 3'd0};
                linux_timer_event_cycle = linux_trace_cycle;
                linux_timer_event_retire_seq =
                    linux_retire_count - linux_timer_pending_schedule_retire_base;
                linux_timer_event_pc =
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid ?
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc :
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc;
                linux_timer_event_pre_count =
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count;
                linux_timer_event_pre_compare =
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare;
                linux_timer_event_pre_cause =
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause;
                linux_timer_event_pre_cnt_eq_cmp =
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cnt_eq_cmp;
                linux_timer_event_pre_compare_wdata =
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.wdata;
                linux_timer_event_pre_intr_req =
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req;
                linux_timer_event_pre_interrupt_accept =
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept;
            end
            if (linux_random_schedule_fd != 0 &&
                !linux_random_schedule_started &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc ==
                    linux_random_schedule_start_pc) begin
                linux_random_schedule_retire_base = linux_retire_count - 32'd1;
                linux_random_schedule_started = 1'b1;
            end
            if (linux_random_schedule_fd != 0 &&
                linux_random_schedule_started &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid) begin
                if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst[31:26] == 6'h10 &&
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst[25:21] == 5'd0 &&
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst[15:11] == 5'd1 &&
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst[2:0] == 3'd0) begin
                    $fdisplay(linux_random_schedule_fd, "%0d mfc0 %08h %08h",
                        linux_retire_count - linux_random_schedule_retire_base,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata);
                    $fflush(linux_random_schedule_fd);
                    linux_random_schedule_count = linux_random_schedule_count + 1;
                end else if (
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_tlb_op == 3'b011 &&
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.wr_en) begin
                    $fdisplay(linux_random_schedule_fd, "%0d tlbwr %08h %02h",
                        linux_retire_count - linux_random_schedule_retire_base,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.tlb_wr_index);
                    $fflush(linux_random_schedule_fd);
                    linux_random_schedule_count = linux_random_schedule_count + 1;
                end
            end
            if (linux_irq_schedule_fd != 0 &&
                !linux_irq_schedule_started &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc ==
                    linux_irq_schedule_start_pc) begin
                // QEMU begins at the ELF entry with retire count zero. Use
                // the pre-entry count so the first shared retire is sequence
                // one on both producers.
                linux_irq_schedule_retire_base = linux_retire_count - 32'd1;
                linux_irq_schedule_started = 1'b1;
            end
            if (linux_irq_schedule_fd != 0 &&
                linux_irq_schedule_started &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept &&
                !linux_irq_accept_prev) begin
                // The replay schedule is the completed-retire count at the
                // IRQ boundary, before the next instruction is fetched.  The
                // CP0 Cause register is sampled on the pre-NBA side of this
                // clock edge, so replace its stale BD bit with the precise
                // exception result that CP0 will latch on this acceptance.
                // Capture the architectural EPC boundary.  except_pc names
                // the faulting/delay-slot instruction, while CP0.EPC names
                // its owning branch when Cause.BD is set.
                $fdisplay(linux_irq_schedule_fd, "%0d %08h %08h",
                    linux_retire_count - linux_irq_schedule_retire_base,
                    {u_soc.u_impl.u_core_subsystem.u_core.u_cpu.exception_bd,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause[30:0]},
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.exception_bd ?
                        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.except_pc - 32'd4) :
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.except_pc);
                $fflush(linux_irq_schedule_fd);
            end
            linux_irq_accept_prev =
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept;
            // Keep a raw transcript separate from diagnostic $display output.
            // The transcript is opt-in and therefore has no default log cost.
            if (linux_uart_transcript_enabled != 0 && legacy_uart_tx_valid)
                $fwrite(linux_uart_transcript_fd, "%c", legacy_uart_tx_data);
            if (linux_terminal_stop != 0 && !linux_terminal_seen &&
                legacy_uart_tx_valid) begin
                if (legacy_uart_tx_data ==
                    linux_terminal_expected_byte(linux_terminal_progress)) begin
                    linux_terminal_progress = linux_terminal_progress + 1;
                    if (linux_terminal_progress == 27) begin
                        linux_terminal_seen = 1'b1;
                        $display("LINUX_TERMINAL_MARKER_REACHED cycle=%0d retire=%0d",
                                 linux_trace_cycle, linux_retire_count);
                        if (!linux_terminal_finish_started) begin
                            linux_terminal_finish_started = 1'b1;
                            fork
                                begin
                                    // Stop after the marker retirement has
                                    // flushed; one additional cycle emits a
                                    // producer-only post-marker record.
                                    repeat (1) @(posedge clk);
                                    #1;
                                    $display("LINUX_TERMINAL_STOP_COMPLETE cycle=%0d",
                                             linux_trace_cycle);
                                    $finish;
                                end
                            join_none
                        end
                    end
                end else if (legacy_uart_tx_data == 8'h4d) begin
                    linux_terminal_progress = 1;
                end else begin
                    linux_terminal_progress = 0;
                end
            end
            // Focused forwarding diagnostic for the integrated nonblocking
            // Linux replay.  Keep it opt-in and bounded: this samples the ID
            // operands before the edge, alongside every candidate producer.
            if (linux_forward_trace != 0 &&
                linux_forward_trace_count < linux_forward_trace_limit &&
                ((linux_forward_trace_cycle_start == 0 ||
                  linux_trace_cycle >= linux_forward_trace_cycle_start) &&
                 (linux_forward_trace_cycle_end == 0 ||
                  linux_trace_cycle <= linux_forward_trace_cycle_end)) &&
                ((linux_forward_trace_start != linux_forward_trace_end) ?
                 (((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc >= linux_forward_trace_start) &&
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc < linux_forward_trace_end)) ||
                  ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc >= linux_forward_trace_start) &&
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc < linux_forward_trace_end)) ||
                  ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc >= linux_forward_trace_start) &&
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc < linux_forward_trace_end))) :
                 ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst == 32'h01431821) ||
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc_plus_4 == 32'h8889c484)))) begin
                $display("LINUX_FORWARD_TRACE cycle=%0d idpc=%08h idpc4=%08h inst=%08h rs=%0d rt=%0d rd=%0d idrs=%08h idrt=%08h rf1=%08h rf2=%08h ex=%b/%0d/%08h/%08h mem=%b/%0d/%08h/%08h/%b wb=%b/%0d/%08h/%08h exvalid=%b memvalid=%b wbvalid=%b mempc=%08h meminst=%08h memout=%08h memrd=%b memmtr=%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc_plus_4,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_rs_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_rt_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_rd_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_val_rs,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_val_rt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.rf_rdata1,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.rf_rdata2,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_reg_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_flush_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_rdata_fmt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_flush_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_we_selected,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_waddr_selected,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_wdata_selected,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_flush_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_flush_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_read,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_to_reg);
                $strobe("LINUX_FORWARD_POST cycle=%0d idpc=%08h idinst=%08h idrs=%0d idrt=%0d idvalrs=%08h idvalrt=%08h exvalid=%b expc=%08h exinst=%08h exrs=%08h exrt=%08h exout=%08h aluop=%0d alusrc=%b opa=%08h opb=%08h exwe=%b/%0d memvalid=%b mempc=%08h meminst=%08h memout=%08h memread=%b memdone=%b wbvalid=%b wb=%b/%0d/%08h wbarch=%b stall=%b/%b/%b pending=%08h p2=%0d p3=%0d p4=%0d gpr2=%08h gpr4=%08h loadbusy=%b/%b/%b/%b loadrd=%0d/%0d/%0d/%0d rob=%b/%b/%b/%0d retire=%0d data=%b/%b/%b/%b/%08h memfmt=%08h wbfmt=%08h l1=%b/%h/%08h bridge=%b/%b/%h/%08h/%08h/%08h/%08h store=%b/%08h/%08h/%h/%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_rs_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_rt_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_val_rs,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_val_rt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_flush_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_val_rs,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_val_rt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_alu_op,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_alu_src,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_op_a,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_op_b,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_reg_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_flush_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_read,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_done,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_we_selected,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_waddr_selected,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_wdata_selected,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_id,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.flush_id_ex,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_pending_reg,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_pending_count[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_pending_count[3],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_pending_count[4],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[4],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_busy[0],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_busy[1],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_busy[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_busy[3],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_rd[0],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_rd[1],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_rd[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_rd[3],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_ready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_fire,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_tag,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_retire_tag,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok_current,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_rdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_rdata_fmt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rdata_fmt,
                    `TB_NB_TRACE_RSP_VALID,
                    `TB_NB_TRACE_RSP_ID,
                    `TB_NB_TRACE_RSP_DATA,
                    `TB_NB_TRACE_LINE_RSP_VALID,
                    `TB_NB_TRACE_RVALID,
                    `TB_NB_TRACE_RID,
                    `TB_NB_TRACE_RDATA,
                    `TB_NB_TRACE_LINE_RSP_ADDR,
                    `TB_NB_TRACE_MVALID,
                    `TB_NB_TRACE_MLINE,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_val_rt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_be,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we);
                linux_forward_trace_count = linux_forward_trace_count + 1;
            end
            if (linux_trace_limit > 0 && linux_trace_cycle >= linux_trace_limit &&
                !linux_trace_limit_finish_started) begin
                // A cycle-derived trace limit can land on the same edge as a
                // cache response. Let the response and its ROB retirement
                // settle before ending a bounded diagnostic replay.
                linux_trace_limit_finish_started = 1'b1;
                fork
                    begin
                        repeat (2) @(posedge clk);
                        #1;
                        $display("LINUX_TRACE_LIMIT_REACHED cycle=%0d time=%0t",
                                 linux_trace_cycle, $time);
                        $finish;
                    end
                join_none
            end
            // Save the completed load of task_struct->flags when it is
            // visible in the real CPU data path.  This is deliberately
            // diagnostic-only and does not participate in any handshake.
            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_read &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok_current &&
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr ==
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28] + 32'd4))) begin
                linux_wait_task_load_valid = 1'b1;
                linux_wait_task_load_cycle = linux_trace_cycle;
                linux_wait_task_load_pc = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc;
                linux_wait_task_load_va = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr;
                linux_wait_task_load_pa = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr;
                linux_wait_task_load_data = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_rdata;
                linux_wait_task_load_inst = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst;
                if (linux_wait_trace != 0 &&
                    linux_wait_trace_count < linux_wait_trace_limit) begin
                    $display("LINUX_TASK_LOAD_TRACE cycle=%0d pc=%08h inst=%08h va=%08h pa=%08h data=%08h gp4=%08h",
                        linux_trace_cycle,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_rdata,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28] + 32'd4);
                end
            end
            if (linux_stall_trace != 0 &&
                linux_stall_trace_count < linux_stall_trace_limit &&
                linux_trace_cycle >= linux_stall_trace_cycle_start &&
                ((linux_stall_trace_pc != 32'd0) ?
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc ==
                  linux_stall_trace_pc) :
                 ((linux_trace_cycle < 20) ||
                  (linux_wait_trace_prev !=
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state) ||
                  (linux_intr_trace_prev !=
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.intr_req)))) begin
                $display("LINUX_STALL_TRACE cycle=%0d pc=%08h global=%b if=%b mem=%b mdu=%b rob=%b wait=%b ifok=%b memdone=%b memrd=%b memwr=%b dreq=%b dok=%b icstate=%0d icflush=%b ichit=%b icreqv=%b icreqa=%08h icidx=%0d ictag=%08h icvalid=%b%b%b%b ichitv=%b%b%b%b dcstate=%0d mdu_ready=%b idpc=%08h exp=%b intr=%b status=%08h cause=%08h count=%08h compare=%08h timer_ip=%b ext_int=%b wait_resume=%08h wb_eret=%b wb_arch=%b exc_flush=%b irq_hazard=%b dreq_raw=%b mem_active=%b wb_ei=%b wb_bd=%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_if,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_mem,
                    ~u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mdu_ready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_backpressure,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_data_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_done,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_read,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_flush,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.cache_hit,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.req_buf_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.req_buf_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.lookup_index,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.lookup_tag,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.way_valid[3],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.way_valid[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.way_valid[1],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.way_valid[0],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.way_hit[3],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.way_hit[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.way_hit[1],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.way_hit[0],
                    `TB_DCACHE_PATH.state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mdu_ready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.timer_ip_active,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ext_int,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_resume_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.exception_flush,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.linux_irq_restart_hazard,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_raw,
                    (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_read ||
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_write ||
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_cache_op_valid),
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ei,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_bd);
                linux_stall_trace_count = linux_stall_trace_count + 1;
            end
            if (linux_mode_trace != 0 &&
                linux_mode_trace_count < linux_mode_trace_limit &&
                linux_trace_cycle >= linux_mode_trace_cycle_start &&
                (linux_mode_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_mode_trace_cycle_end) &&
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cpu_kernel_mode !=
                    linux_cpu_kernel_prev ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret)) begin
                $display("LINUX_MODE_TRACE cycle=%0d kernel=%b eret=%b pc=%08h wbpc=%08h status=%08h cause=%08h epc=%08h sp=%08h ra=%08h a0=%08h a1=%08h v0=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cpu_kernel_mode,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[29],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[31],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[4],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[5],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[2]);
                linux_mode_trace_count = linux_mode_trace_count + 1;
            end
            if (linux_pc_trace != 0 &&
                linux_pc_trace_count < linux_pc_trace_limit &&
                linux_trace_cycle >= linux_pc_trace_cycle_start &&
                (linux_pc_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_pc_trace_cycle_end) &&
                linux_pc_trace_start != linux_pc_trace_end &&
                ((linux_pc_trace_retire_only != 0) ?
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc >= linux_pc_trace_start) &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc < linux_pc_trace_end)) :
                 (((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc >= linux_pc_trace_start) &&
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc < linux_pc_trace_end)) ||
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc >= linux_pc_trace_start) &&
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc < linux_pc_trace_end))))) begin
                $display("LINUX_PC_TRACE cycle=%0d retire_seq=%0d commit=%b ifpc=%08h wbpc=%08h wbinst=%08h wbarch=%b wbreg=%b/%0d/%08h mem=%b/%08h/%08h llsc=%b/%b/%b/%b/%08h/%08h/%08h data=%b/%b/%b/%08h/%08h status=%08h cause=%08h epc=%08h sp=%08h ra=%08h a0=%08h a1=%08h v0=%08h gp=%08h t0=%08h t1=%08h s0=%08h s3=%08h s4=%08h irqacc=%b",
                    linux_trace_cycle,
                    linux_retire_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_commit_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ll_reservation_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.is_ll_mem,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.is_sc_mem,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.sc_reservation_match,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ll_reservation_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.reservation_data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.lladdr_visible,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok_current,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[29],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[31],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[4],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[5],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[8],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[9],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[16],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[19],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[20],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept);
                linux_pc_trace_count = linux_pc_trace_count + 1;
            end
            if (linux_focus_trace != 0 &&
                linux_focus_trace_count < linux_focus_trace_limit &&
                (linux_focus_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_focus_trace_cycle_start) &&
                (linux_focus_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_focus_trace_cycle_end) &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                (is_focus_target_pc(u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc) ||
                 (!linux_focus_trace_target_only &&
                  linux_focus_trace_start != linux_focus_trace_end &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc >= linux_focus_trace_start &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc < linux_focus_trace_end))) begin
                for (linux_focus_gpr_idx = 0; linux_focus_gpr_idx < 32; linux_focus_gpr_idx = linux_focus_gpr_idx + 1)
                    linux_focus_gprs[(31 - linux_focus_gpr_idx) * 32 +: 32] =
                        get_focus_retire_gpr(linux_focus_gpr_idx[4:0]);
                $display("RTL_FOCUS seq=%0d cycle=%0d phase=retired pc=%08h inst=%08h a0=%08h a1=%08h t5=%08h t9=%08h v0=%08h v1=%08h sp=%08h ra=%08h r30=%08h gprs=%h we=%b/%0d/%08h except=%b/%0d bad=%08h epc=%08h bd=%b",
                    linux_focus_trace_count,
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    get_focus_retire_gpr(5'd4),
                    get_focus_retire_gpr(5'd5),
                    get_focus_retire_gpr(5'd13),
                    get_focus_retire_gpr(5'd25),
                    get_focus_retire_gpr(5'd2),
                    get_focus_retire_gpr(5'd3),
                    get_focus_retire_gpr(5'd29),
                    get_focus_retire_gpr(5'd31),
                    get_focus_retire_gpr(5'd30),
                    linux_focus_gprs,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_badvaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_bd);
                linux_focus_trace_count = linux_focus_trace_count + 1;
            end
            linux_cpu_kernel_prev =
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cpu_kernel_mode;
            if (linux_uart_trace != 0 &&
                linux_uart_trace_count < linux_uart_trace_limit &&
                (linux_uart_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_uart_trace_cycle_start) &&
                (linux_uart_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_uart_trace_cycle_end) &&
                legacy_uart_tx_valid) begin
                $display("LINUX_UART_TRACE cycle=%0d paddr=%08h data=%02h",
                         linux_trace_cycle,
                         u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.paddr,
                         legacy_uart_tx_data);
                linux_uart_trace_count = linux_uart_trace_count + 1;
            end
            if (linux_uart_apb_schedule_fd != 0 &&
                u_soc.u_impl.u_peripheral_subsystem.apb_psel &&
                u_soc.u_impl.u_peripheral_subsystem.apb_penable &&
                u_soc.u_impl.u_peripheral_subsystem.apb_pready &&
                ((u_soc.u_impl.u_peripheral_subsystem.apb_paddr >= 32'h04000000 &&
                  u_soc.u_impl.u_peripheral_subsystem.apb_paddr <= 32'h0400001c) ||
                 (u_soc.u_impl.u_peripheral_subsystem.apb_paddr >= 32'h40000000 &&
                  u_soc.u_impl.u_peripheral_subsystem.apb_paddr <= 32'h4000001c)) &&
                u_soc.u_impl.u_peripheral_subsystem.apb_paddr[1:0] == 2'b00) begin
                $fdisplay(linux_uart_apb_schedule_fd, "%0d %0d %08h %08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pwrite,
                    (u_soc.u_impl.u_peripheral_subsystem.apb_paddr >= 32'h40000000) ?
                        (32'h04000000 |
                         {27'd0, u_soc.u_impl.u_peripheral_subsystem.apb_paddr[4:0]}) :
                        u_soc.u_impl.u_peripheral_subsystem.apb_paddr,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pwrite ?
                        u_soc.u_impl.u_peripheral_subsystem.apb_pwdata :
                        u_soc.u_impl.u_peripheral_subsystem.apb_prdata);
            end
            if (linux_apb_trace != 0 &&
                linux_apb_trace_count < linux_apb_trace_limit &&
                (linux_apb_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_apb_trace_cycle_start) &&
                (linux_apb_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_apb_trace_cycle_end) &&
                u_soc.u_impl.u_peripheral_subsystem.apb_psel &&
                u_soc.u_impl.u_peripheral_subsystem.apb_penable) begin
                $display("LINUX_APB_TRACE cycle=%0d paddr=%08h pwrite=%b pwdata=%08h pstrb=%1h pready=%b pslverr=%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_peripheral_subsystem.apb_paddr,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pwrite,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pwdata,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pstrb,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pready,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pslverr);
                linux_apb_trace_count = linux_apb_trace_count + 1;
            end
            if (linux_apb_select_trace != 0 &&
                linux_apb_select_trace_count < linux_apb_select_trace_limit &&
                (linux_apb_select_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_apb_select_trace_cycle_start) &&
                (linux_apb_select_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_apb_select_trace_cycle_end) &&
                u_soc.u_impl.u_peripheral_subsystem.apb_psel) begin
                $display("LINUX_APB_SELECT_TRACE cycle=%0d paddr=%08h penable=%b pwrite=%b pwdata=%08h pstrb=%1h pready=%b pslverr=%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_peripheral_subsystem.apb_paddr,
                    u_soc.u_impl.u_peripheral_subsystem.apb_penable,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pwrite,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pwdata,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pstrb,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pready,
                    u_soc.u_impl.u_peripheral_subsystem.apb_pslverr);
                linux_apb_select_trace_count = linux_apb_select_trace_count + 1;
            end
            // Sample the VIC at the SoC boundary only when requested. Keep
            // this edge-triggered and bounded so diagnosis cannot grow logs
            // without limit during a long Linux run.
            if (linux_vic_trace != 0 &&
                linux_vic_trace_count < linux_vic_trace_limit &&
                (linux_vic_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_vic_trace_cycle_start) &&
                (linux_vic_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_vic_trace_cycle_end) &&
                ((linux_vic_prev_raw != u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.raw) ||
                ((linux_vic_prev_pending != u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.pending) ||
                 (linux_vic_prev_enable != u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.enable_r) ||
                 (linux_vic_prev_active != u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.active_r) ||
                 (linux_vic_prev_irq != u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.irq) ||
                 (linux_vic_prev_vec_id != u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.vec_id)))) begin
                $display("LINUX_VIC_TRACE cycle=%0d raw=%08h pending=%08h enable=%08h active=%08h irq=%b vec_id=%02h vec_prio=%1h uart_irq=%b uart_rx_irq=%b uart_tx_irq=%b cpu_accept=%b cause=%08h status=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.raw,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.pending,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.enable_r,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.active_r,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.irq,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.vec_id,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.vec_prio,
                    u_soc.u_impl.u_peripheral_subsystem.uart_16550_irq,
                    u_soc.u_impl.u_peripheral_subsystem.uart_16550_rx_irq,
                    u_soc.u_impl.u_peripheral_subsystem.uart_16550_tx_irq,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status);
                linux_vic_trace_count = linux_vic_trace_count + 1;
            end
            // CPU timer acceptance is deliberately budgeted independently of
            // VIC state changes. This keeps a late source-1 probe visible even
            // when Count/Compare generates frequent interrupts.
            if (linux_vic_accept_trace != 0 &&
                linux_vic_accept_trace_count < linux_vic_accept_trace_limit &&
                (linux_vic_accept_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_vic_accept_trace_cycle_start) &&
                (linux_vic_accept_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_vic_accept_trace_cycle_end) &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept) begin
                $display("LINUX_VIC_ACCEPT_TRACE cycle=%0d pc=%08h epc=%08h wait=%b timer_ip=%b raw=%08h pending=%08h enable=%08h active=%08h vec_id=%02h cause=%08h status=%08h irq_hazard=%b stall_mem=%b dreq_raw=%b mem_active=%b wb_bd=%b exception_bd=%b delay_slot=%b except_pc=%08h wb_pc=%08h wb_inst=%08h wb_valid=%b mem_pc=%08h ex_pc=%08h id_pc=%08h s0=%08h s1=%08h s2=%08h sp=%08h ra=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.timer_ip_active,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.raw,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.pending,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.enable_r,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.active_r,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.vec_id,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.linux_irq_restart_hazard,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_mem,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_raw,
                    (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_read ||
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_write ||
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_cache_op_valid),
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.exception_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_delay_slot,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.except_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[16],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[17],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[18],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[29],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[31]);
                linux_vic_accept_trace_count = linux_vic_accept_trace_count + 1;
            end
            linux_vic_prev_raw = u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.raw;
            linux_vic_prev_pending = u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.pending;
            linux_vic_prev_enable = u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.enable_r;
            linux_vic_prev_active = u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.active_r;
            linux_vic_prev_irq = u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.irq;
            linux_vic_prev_vec_id = u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.vec_id;
            // Capture a bounded panic context without tracing the whole wait
            // loop. This diagnostic is sampled at the testbench boundary.
            if (linux_panic_trace != 0 &&
                linux_panic_trace_count < linux_panic_trace_limit &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc >= linux_panic_trace_start &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc < linux_panic_trace_end) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc >= linux_panic_trace_start &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc < linux_panic_trace_end))) begin
                $display("LINUX_PANIC_TRACE cycle=%0d ifpc=%08h wbpc=%08h sp=%08h ra=%08h a0=%08h a1=%08h a2=%08h a3=%08h v0=%08h gp=%08h status=%08h cause=%08h epc=%08h bad=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[29],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[31],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[4],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[5],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[6],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[7],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_badvaddr);
                linux_panic_trace_count = linux_panic_trace_count + 1;
            end
            // Linux installs generated exception vectors through the
            // uncached CKSEG1 alias. Keep this trace narrow and bounded so it
            // can distinguish vector writes, vector fetches and actual TLB
            // writes without turning a long boot into an unbounded log.
            if (linux_tlb_trace != 0 &&
                linux_tlb_trace_count < linux_tlb_trace_limit &&
                (linux_tlb_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_tlb_trace_cycle_start) &&
                (linux_tlb_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_tlb_trace_cycle_end) &&
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req &&
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we &&
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr >= 32'ha8e0_0000) &&
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr < 32'ha8e1_0000) ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr >= 32'hc006_0000) &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr < 32'hc006_8000) ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_req &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_vaddr >= 32'h88e0_0000) &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_vaddr < 32'h88e1_0000) ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.wr_en ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                  (|u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_tlb_op))) begin
                $display("LINUX_TLB_TRACE cycle=%0d pc=%08h inst=%08h vr=%b/%08h/%08h dw=%b/%08h/%08h/%h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_be);
                $display("LINUX_TLB_STATE cycle=%0d tlb=%b/%0d/%08h/%08h/%08h/%08h op=%0d hit=%b/%0d/%b/%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.wr_en,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.wr_index,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.wr_vpn2,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.wr_entrylo0,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.wr_entrylo1,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.wr_mask,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_tlb_op,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_d_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_d_fault_type,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_dlookup_pfn,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_ilookup_pfn);
                // Data accesses in the Linux page-table area are useful even
                // when they are not vector writes.  Capture the complete D
                // lookup result and the selected architectural entry so a
                // TLB miss, invalid leaf, ASID mismatch, or dirty-bit fault
                // can be distinguished without dumping all 64 entries.
                if ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr >= 32'hc006_0000) &&
                    (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr < 32'hc006_8000)) begin
                    $display("LINUX_TLB_DATA_DETAIL cycle=%0d va=%08h asid=%02h req=%b/%b/%b mmu=%b/%b/%b/%b fault=%0d pfn=%05h idx=%0d hits=%016h valid=%b vpn2=%05h mask=%04h entrylo0=%08h entrylo1=%08h entryasid=%02h g=%b",
                        linux_trace_cycle,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cp0_asid,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.dmem_translate_req,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_dlookup_hit,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_dlookup_v,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_dlookup_d,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_dlookup_multi_hit,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_d_fault_type,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_dlookup_pfn,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_index_r,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_vec,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_valid[
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_index_r],
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_vpn2[
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_index_r],
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_mask[
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_index_r],
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_entrylo0[
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_index_r],
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_entrylo1[
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_index_r],
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_asid[
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_index_r],
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_g[
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_index_r]);
                    if (!u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_dlookup_hit) begin
                        for (linux_tlb_detail_i = 0;
                             linux_tlb_detail_i < `SOC_CP0_TLB_ENTRIES;
                             linux_tlb_detail_i = linux_tlb_detail_i + 1) begin
                            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_valid[linux_tlb_detail_i])
                                $display("LINUX_TLB_DATA_ENTRY cycle=%0d idx=%0d valid=%b vpn2=%05h mask=%04h entrylo0=%08h entrylo1=%08h entryasid=%02h g=%b",
                                    linux_trace_cycle,
                                    linux_tlb_detail_i,
                                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_valid[linux_tlb_detail_i],
                                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_vpn2[linux_tlb_detail_i],
                                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_mask[linux_tlb_detail_i],
                                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_entrylo0[linux_tlb_detail_i],
                                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_entrylo1[linux_tlb_detail_i],
                                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_asid[linux_tlb_detail_i],
                                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_g[linux_tlb_detail_i]);
                        end
                    end
                end
                linux_tlb_trace_count = linux_tlb_trace_count + 1;
            end
            // Keep fault/address evidence independent from broad TLB logs:
            // Linux can clear many entries in a loop before the useful event.
            if (linux_fault_trace != 0 &&
                linux_fault_trace_count < linux_fault_trace_limit &&
                (linux_fault_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_fault_trace_cycle_start) &&
                (linux_fault_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_fault_trace_cycle_end) &&
                (((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_req) &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code == 5'd2 ||
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code == 5'd3 ||
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code == 5'd4 ||
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code == 5'd5)) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr >= linux_fault_trace_start) &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr < linux_fault_trace_end)) ||
                 (u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.psel &&
                  u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.penable))) begin
                $display("LINUX_FAULT_TRACE cycle=%0d pc=%08h code=%0d bad=%08h status=%08h cause=%08h vaddr=%08h data=%b/%b/%08h/%h apb=%b/%b/%b/%08h/%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_badvaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_be,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.psel,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.penable,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.pwrite,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.paddr,
                    u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.pwdata);
                linux_fault_trace_count = linux_fault_trace_count + 1;
            end
            if (linux_exception_trace != 0 &&
                linux_exception_trace_count < linux_exception_trace_limit &&
                linux_trace_cycle >= linux_exception_trace_cycle_start &&
                (linux_exception_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_exception_trace_cycle_end) &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_req) begin
                $display("LINUX_EXCEPTION_TRACE cycle=%0d pc=%08h code=%0d intr=%b accept=%b wbei=%b wbctl=%b/%b epc=%08h bad=%08h status=%08h cause=%08h ebase=%08h d=%b/%b/%08h vaddr=%08h wbd=%08h if=%b/%08h/%08h mmui=%b/%0d k=%b tlbi=%b/%b/%b/%08h ifmeta=%b/%0d/%08h wb=%b/%0d/%b/%b/%08h/%08h valid=%b arch=%b mem=%b/%0d/%b/%b/%08h meminst=%08h exinst=%08h old=%08h ibd=%b mbd=%b ebd=%b idbd=%b dside=%b/%b/%08h/%0d dataok=%b/%08h s1=%08h s3=%08h s0=%08h bd=%b/%b/%b tlb41=%b/%08h/%08h/%08h/%b asid=%02h/%02h va=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ei,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_mem_to_reg,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_badvaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    {u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_ebase_hi, 12'd0},
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_i_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_i_fault_type,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cpu_kernel_mode,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_ilookup_hit,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_ilookup_multi_hit,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_ilookup_v,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_ilookup_pfn,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_fault_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_fault_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_fault_vaddr_q,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_is_data,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_is_tlb_refill,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_except_is_data,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_except_is_tlb_refill,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.oldest_flushed_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_wb_branch_delay,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.dmem_translate_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_d_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_d_fault_type,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_rdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[17],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[19],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[16],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_valid[41],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_vpn2[41],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_mask[41],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_entrylo0[41],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.lookup1_hit_vec[41],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.tlb_asid[41],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cp0_asid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_dlookup_va);
                // The live MEM signals may already describe a younger
                // instruction than the WB exception. Keep this detail record
                // separate so existing trace parsers remain compatible.
                $display("LINUX_EXCEPTION_DETAIL cycle=%0d wbpc=%08h wbinst=%08h wbex=%08h wbexc=%b/%0d/%b/%b mempc=%08h meminst=%08h memex=%08h memva=%08h memreq=%b/%b/%08h mmud=%b/%0d/%08h dflt=%b/%08h dpend=%b data=%b/%b/%08h/%h/%b/%b dcache=%0d/%b/%b/%08h/%08h/%h axi=%b/%b/%08h/%b/%b/%08h/%h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_is_data,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_is_tlb_refill,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_d_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_d_fault_type,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_d_pa,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.dmem_translation_fault,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_q,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.d_fault_vaddr_pending_q,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_bus_error,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_error,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_be,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                    `TB_DCACHE_PATH.state,
                    `TB_DCACHE_PATH.req_buf_valid,
                    `TB_DCACHE_PATH.req_buf_we,
                    `TB_DCACHE_PATH.req_buf_addr,
                    `TB_DCACHE_PATH.req_buf_wdata,
                    `TB_DCACHE_PATH.req_buf_be,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awaddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_bvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_bresp,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_bready);
                $display("LINUX_INTERRUPT_PIPE cycle=%0d accept=%b mem_valid=%b ex_valid=%b id_valid=%b mem_pc=%08h ex_pc=%08h id_pc=%08h mem_inst=%08h ex_inst=%08h id_inst=%08h mem_ctrl=%b ex_ctrl=%b id_ctrl=%b mem_bd=%b ex_bd=%b id_bd=%b mem_target=%08h ex_target=%08h id_target=%08h delay=%b delay_pc=%08h bd=%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_flush_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_flush_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_flush_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_is_control_transfer,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_is_control_transfer,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_is_control_transfer,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_delay_slot_next_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_delay_slot_next_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_delay_slot_next_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_delay_slot,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_delay_slot_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.exception_bd);
                // $display observes the active region before CP0's nonblocking
                // assignments. Pair it with $strobe so an exception trace can
                // distinguish the sampled inputs from the post-edge state.
                $display("LINUX_CP0_EXCEPTION_EDGE cycle=%0d phase=pre req=%b accept=%b except_pc=%08h except_bd=%b except_code=%0d epc=%08h cause=%08h status=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status);
                $strobe("LINUX_CP0_EXCEPTION_EDGE cycle=%0d phase=post req=%b accept=%b except_pc=%08h except_bd=%b except_code=%0d epc=%08h cause=%08h status=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status);
                linux_exception_trace_count = linux_exception_trace_count + 1;
            end
            // Capture the CP0 exception frame across the clock boundary.  The
            // event line observes the pre-NBA state; the following line
            // observes the state after CP0 has consumed the event.  This is
            // intentionally independent from the broad exception trace and
            // remains bounded for long Linux probes.
            if (linux_exception_frame_trace != 0 &&
                linux_exception_frame_pending != 0) begin
                $display("LINUX_EXCEPTION_FRAME_AFTER cycle=%0d event_cycle=%0d event_pc=%08h event_code=%0d event_int=%b event_bd=%b status=%08h cause=%08h epc=%08h errorepc=%08h bad=%08h entryhi=%08h",
                    linux_trace_cycle,
                    linux_exception_frame_pending_cycle,
                    linux_exception_frame_pending_pc,
                    linux_exception_frame_pending_code,
                    linux_exception_frame_pending_interrupt,
                    linux_exception_frame_pending_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_errorepc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_badvaddr,
                    {u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_ebase_hi, 12'd0});
                linux_exception_frame_pending = 0;
            end
            if (linux_exception_frame_trace != 0 &&
                linux_exception_frame_trace_count < linux_exception_frame_trace_limit &&
                linux_trace_cycle >= linux_exception_frame_trace_cycle_start &&
                (linux_exception_frame_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_exception_frame_trace_cycle_end) &&
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_req ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept)) begin
                $display("LINUX_EXCEPTION_FRAME_BEFORE cycle=%0d pc=%08h code=%0d int=%b accept=%b eret=%b restore=%b status=%08h cause=%08h epc=%08h errorepc=%08h bad=%08h entryhi=%08h wbpc=%08h wbinst=%08h wbex=%b/%0d/%b/%b bd=%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ctx_restore_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_errorepc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_badvaddr,
                    {u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_ebase_hi, 12'd0},
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_is_data,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_is_tlb_refill,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_bd);
                linux_exception_frame_pending = 1;
                linux_exception_frame_pending_cycle = linux_trace_cycle;
                linux_exception_frame_pending_pc = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_pc;
                linux_exception_frame_pending_code = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code;
                linux_exception_frame_pending_interrupt = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept;
                linux_exception_frame_pending_bd = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.exception_bd;
                linux_exception_frame_trace_count = linux_exception_frame_trace_count + 1;
            end
            // Trace architectural GPR writeback only when explicitly enabled.
            // Register and cycle filters keep long Linux probes bounded.
            if (linux_gpr_trace != 0 &&
                linux_gpr_trace_count < linux_gpr_trace_limit &&
                linux_trace_cycle >= linux_gpr_trace_cycle_start &&
                (linux_gpr_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_gpr_trace_cycle_end) &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr != 5'd0 &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr == linux_gpr_trace_reg &&
                  (linux_gpr_trace_pc_start == 32'd0 ||
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc >= linux_gpr_trace_pc_start &&
                    (linux_gpr_trace_pc_end == 32'd0 ||
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc <= linux_gpr_trace_pc_end))) &&
                  (!linux_gpr_trace_value_valid ||
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata == linux_gpr_trace_value)) ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ctx_restore_req)) begin
                $display("LINUX_GPR_WRITE_TRACE cycle=%0d pc=%08h inst=%08h rd=%0d data=%08h restore=%b restore_s0=%08h s0=%08h sp=%08h ra=%08h epc=%08h cause=%08h status=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ctx_restore_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ctx_restore_gpr[16*32 +: 32],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[16],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[29],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[31],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status);
                linux_gpr_trace_count = linux_gpr_trace_count + 1;
            end
            if (linux_wb_trace != 0 &&
                linux_wb_trace_count < linux_wb_trace_limit &&
                linux_trace_cycle >= linux_wb_trace_cycle_start &&
                (linux_wb_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_wb_trace_cycle_end) &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                (((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc >= 32'h8800_d800) &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc <= 32'h8800_d850)) ||
                 ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc >= 32'h8000_0000) &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc < 32'h8000_0200)))) begin
                $display("LINUX_WB_TRACE cycle=%0d pc=%08h inst=%08h valid=%b ex=%b/%0d/%b/%b w=%b/%0d/%08h gpr=%08h/%08h/%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_code,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_is_data,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_is_tlb_refill,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[16],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[17],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[19]);
                linux_wb_trace_count = linux_wb_trace_count + 1;
            end
            if (linux_wait_trace != 0 &&
                linux_wait_trace_count < linux_wait_trace_limit &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state &&
                  (!linux_wait_state_prev ||
                   (linux_trace_cycle % 100000 == 0))) ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_is_wait ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_inst == 32'h42000020 ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst == 32'h42000020 ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst == 32'h42000020) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state))) begin
                $display("LINUX_WAIT_TRACE cycle=%0d ifpc=%08h wbpc=%08h wbinst=%08h wait=%b resume=%08h intr=%b req=%b epc=%08h status=%08h cause=%08h count=%08h compare=%08h intctl_ipti=%0d intctl_vs=%0d gp=%08h t0=%08h taskload=%b/%0d/%08h/%08h/%08h/%08h/%08h/%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_resume_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.intr_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_intctl_ipti,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_intctl_vs,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[8],
                    linux_wait_task_load_valid,
                    linux_wait_task_load_cycle,
                    linux_wait_task_load_pc,
                    linux_wait_task_load_inst,
                    linux_wait_task_load_va,
                    linux_wait_task_load_pa,
                    linux_wait_task_load_data,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28] + 32'd4);
                linux_wait_trace_count = linux_wait_trace_count + 1;
            end
            // Trace the relocated Linux __delay loop and exception return
            // boundary without enabling the broad instruction trace.  The
            // address window is configurable because KASLR/image layout can
            // move the helper, and the count bound keeps long boots bounded.
            if (linux_delay_trace != 0 &&
                linux_delay_trace_count < linux_delay_trace_limit &&
                linux_trace_cycle >= linux_delay_trace_cycle_start &&
                (linux_delay_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_delay_trace_cycle_end) &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc >= linux_delay_trace_start &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc <= linux_delay_trace_end) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc >= linux_delay_trace_start &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc <= linux_delay_trace_end))) begin
                $display("LINUX_DELAY_TRACE cycle=%0d pc=%08h ifpc=%08h inst=%08h valid=%b arch=%b sp=%08h a0=%08h a1=%08h a2=%08h a3=%08h t0=%08h v0=%08h v1=%08h ra=%08h gp=%08h idrs=%08h exrs=%08h exout=%08h exw=%b/%0d idinst=%08h ex=%08h/%08h mem=%08h/%08h d=%b/%b/%08h/%08h/%08h r=%b/%08h w=%b/%0d/%08h eret=%b intr=%b epc=%08h cause=%08h status=%08h bd=%b wb_bd=%b wbds=%08h wbpc=%08h mempc=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[29],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[4],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[5],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[6],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[7],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[8],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[3],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[31],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_val_rs,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_val_rs,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_reg_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_val_rt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_val_rt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_rdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause[31],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_bd,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_delay_slot_next_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc);
                linux_delay_trace_count = linux_delay_trace_count + 1;
            end
            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_op_valid &&
                ((linux_cacheop_trace_line == 27'd0) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_op_addr[31:5] ==
                  linux_cacheop_trace_line)) &&
                linux_cacheop_trace_count < linux_cacheop_trace_limit) begin
                $display("LINUX_CACHEOP_TRACE cycle=%0d op=%02h addr=%08h ic=%b done=%b err=%0d daw=%b/%b/%08h/%08h/%b ist=%0d dst=%0d",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_op,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_op_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_op_is_icache,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_op_done,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_op_error,
                    `TB_DCACHE_PATH.awvalid,
                    `TB_DCACHE_PATH.awready,
                    `TB_DCACHE_PATH.awaddr,
                    `TB_DCACHE_PATH.wdata,
                    `TB_DCACHE_PATH.wlast,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.state,
                    `TB_DCACHE_PATH.state);
                linux_cacheop_trace_count = linux_cacheop_trace_count + 1;
            end
            if (linux_cp0_trace_count < linux_cp0_trace_limit &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_we &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rd_addr == 5'd9) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rd_addr == 5'd11) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rd_addr == 5'd12))) begin
                $display("LINUX_CP0_TRACE cycle=%0d pc=%08h retire=%08h rd=%0d sel=%0d data=%08h count=%08h compare=%08h cause=%08h status=%08h intr=%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    linux_retire_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rd_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_sel,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req);
                linux_cp0_trace_count = linux_cp0_trace_count + 1;
            end
            if (linux_cp0_op_trace != 0 &&
                linux_cp0_op_trace_count < linux_cp0_op_trace_limit &&
                (linux_cp0_op_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_cp0_op_trace_cycle_start) &&
                (linux_cp0_op_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_cp0_op_trace_cycle_end) &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ei ||
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_di ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_commit_valid) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_we &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rd_addr == 5'd12 &&
                  u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_sel == 3'd0))) begin
                $display("LINUX_CP0_OP_TRACE cycle=%0d pc=%08h inst=%08h ei=%b di=%b eret=%b cp0we=%b data=%08h count=%08h compare=%08h cause=%08h status=%08h intr=%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ei,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_di,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret &&
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_commit_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req);
                linux_cp0_op_trace_count = linux_cp0_op_trace_count + 1;
            end
            if (linux_cp0_read_trace_count < linux_cp0_read_trace_limit &&
                (linux_cp0_read_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_cp0_read_trace_cycle_start) &&
                (linux_cp0_read_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_cp0_read_trace_cycle_end) &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write &&
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_mem_to_reg == 2'b11) &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_raddr == 5'd9) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_raddr == 5'd11) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_raddr == 5'd13))) begin
                $display("LINUX_CP0_READ_TRACE cycle=%0d pc=%08h retire=%08h cp0rd=%0d sel=%0d gpr=%0d data=%08h count=%08h compare=%08h cause=%08h status=%08h intr=%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    linux_retire_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_raddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_sel,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req);
                linux_cp0_read_trace_count = linux_cp0_read_trace_count + 1;
            end
            if (linux_ebase_trace != 0 &&
                linux_ebase_trace_count < linux_ebase_trace_limit &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_we &&
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rd_addr == 5'd15) &&
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_sel == 3'd1)) begin
                $display("LINUX_EBASE_WRITE_TRACE cycle=%0d pc=%08h inst=%08h data=%08h status=%08h bev=%b exl=%b ebase_hi=%05h ebase=%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ex_out,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status[22],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status[1],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_ebase_hi,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.ebase_out);
                linux_ebase_trace_count = linux_ebase_trace_count + 1;
            end
            if (linux_vector_trace != 0 &&
                linux_vector_trace_count < linux_vector_trace_limit &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr >= 32'h8000_0000) &&
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr < 32'h8000_2000))) begin
                $display("LINUX_VECTOR_STORE_TRACE cycle=%0d va=%08h pa=%08h data=%08h be=%h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_be);
                linux_vector_trace_count = linux_vector_trace_count + 1;
            end
            // Follow the generated EBase+0x200 instruction line through all
            // cache and DDR boundaries.  The line is configurable because a
            // relocated image may choose a different EBase.  This observes
            // only existing signals and is intentionally bounded.
            if (linux_vector_line_trace != 0 &&
                linux_vector_line_trace_count < linux_vector_line_trace_limit &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_req &&
                  ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_vaddr[31:5] ==
                    (linux_vector_line + 27'h4000000)) ||
                   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_addr[31:5] ==
                    linux_vector_line))) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[31:5] ==
                   linux_vector_line)))) begin
                $display("LINUX_VECTOR_LINE_TRACE cycle=%0d pc=%08h if=%b/%08h/%08h ok=%b/%b err=%b/%b ic=%0d req=%b/%08h ar=%b/%b/%08h r=%b/%b/%08h/%0h/%b cnt=%0d install=%b line=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h l2=%0d lar=%b/%b/%08h lr=%b/%b/%08h/%0h/%b ddr=%0d dar=%b/%b/%08h rd=%b/%b/%08h/%0h/%b ram=%08h/%08h/%08h/%08h dc=%0d dreq=%b/%b/%08h/%08h/%h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_addr_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_data_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_bus_error,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_cache_error,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.req_buf_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.req_buf_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.arvalid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.arready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.araddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rvalid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rlast,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_word_cnt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.sram_write_en,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[31:0],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[63:32],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[95:64],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[127:96],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[159:128],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[191:160],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[223:192],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[255:224],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.state,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.state,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_addr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00e08200 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00e08204 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00e08208 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00e0820c >> 2],
                    `TB_DCACHE_PATH.state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_be);
                linux_vector_line_trace_count = linux_vector_line_trace_count + 1;
            end
            // Follow the known failing instruction line through the actual
            // Linux S3 DDR path. This is opt-in and independently bounded so
            // a stuck refill cannot recreate the previous OOM failure.
            if (linux_ddr_trace != 0 &&
                linux_ddr_trace_count < linux_ddr_trace_limit &&
                (linux_target_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_target_trace_cycle_start) &&
                (linux_target_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_target_trace_cycle_end) &&
                ((u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_araddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_addr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_icache.araddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_araddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_ex_out[31:5] == linux_target_trace_line) ||
                 (`TB_DCACHE_PATH.req_buf_addr[31:5] == linux_target_trace_line))) begin
                $display("LINUX_DDR_TRACE cycle=%0d ic=%0d ar=%b/%b/%08h r=%b/%b/%08h/%0h/%b l2=%0d lar=%b/%b/%08h lr=%b/%b/%08h/%0h/%b ddr=%0d dar=%b/%b/%08h rd=%b/%b/%08h/%0h/%b targetram=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h ram=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h icbuf=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.arvalid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.arready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.araddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rvalid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rlast,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.state,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.state,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_addr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[((32'h09425c60 - `SOC_DDR_BASE) >> 2) + 0],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[((32'h09425c60 - `SOC_DDR_BASE) >> 2) + 1],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[((32'h09425c60 - `SOC_DDR_BASE) >> 2) + 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[((32'h09425c60 - `SOC_DDR_BASE) >> 2) + 3],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[((32'h09425c60 - `SOC_DDR_BASE) >> 2) + 4],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[((32'h09425c60 - `SOC_DDR_BASE) >> 2) + 5],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[((32'h09425c60 - `SOC_DDR_BASE) >> 2) + 6],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[((32'h09425c60 - `SOC_DDR_BASE) >> 2) + 7],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00026760 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00026764 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00026768 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h0002676c >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00026770 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00026774 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00026778 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h0002677c >> 2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_buf[31:0],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_buf[63:32],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_buf[95:64],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_buf[127:96],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_buf[159:128],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_buf[191:160],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_buf[223:192],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_buf[255:224]);
                linux_ddr_trace_count = linux_ddr_trace_count + 1;
            end
            // Follow the later Linux instruction line that previously
            // retired as 0xffffffff. This trace is independently bounded and
            // includes the refill install state so a bad line can be
            // attributed to DDR, L2, AXI routing, or I-cache installation.
            if (linux_late_icache_trace != 0 &&
                linux_late_icache_trace_count < linux_late_icache_trace_limit &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_icache.araddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_araddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_araddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_addr[31:5] == linux_target_trace_line))) begin
                $display("LINUX_LATE_ICACHE_TRACE cycle=%0d ic=%0d req=%b/%08h ar=%b/%b/%08h r=%b/%b/%08h/%0h/%b cnt=%0d err=%b victim=%0d saddr=%0d install=%b line=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h tag=%08h/%08h/%08h/%08h data=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h l2=%0d lar=%b/%b/%08h lr=%b/%b/%08h/%0h/%b ddr=%0d dar=%b/%b/%08h rd=%b/%b/%08h/%0h/%b ram=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.req_buf_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.req_buf_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.arvalid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.arready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.araddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rvalid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rlast,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_word_cnt,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.refill_error,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.victim_way,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.sram_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.sram_write_en,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[31:0],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[63:32],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[95:64],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[127:96],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[159:128],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[191:160],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[223:192],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.full_refill_line[255:224],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.tag_rdata[0],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.tag_rdata[1],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.tag_rdata[2],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.tag_rdata[3],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.data_rdata[0][31:0],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.data_rdata[0][63:32],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.data_rdata[0][95:64],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.data_rdata[0][127:96],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.data_rdata[0][159:128],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.data_rdata[0][191:160],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.data_rdata[0][223:192],
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.data_rdata[0][255:224],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.state,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.state,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_addr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00094680 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00094684 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00094688 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h0009468c >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00094690 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00094694 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h00094698 >> 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[32'h0009469c >> 2]);
                linux_late_icache_trace_count = linux_late_icache_trace_count + 1;
            end
            if (linux_ddr_write_trace != 0 &&
                linux_ddr_write_trace_count < linux_ddr_write_trace_limit &&
                (!linux_ddr_write_trace_handshake_only ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awvalid &&
                  u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awready) ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wvalid &&
                  u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wready) ||
                 (`TB_DCACHE_PATH.awvalid && `TB_DCACHE_PATH.awready) ||
                 (`TB_DCACHE_PATH.wvalid && `TB_DCACHE_PATH.wready)) &&
                (linux_target_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_target_trace_cycle_start) &&
                (linux_target_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_target_trace_cycle_end) &&
                ((u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awaddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.write_addr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_awaddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_awaddr[31:5] == linux_target_trace_line))) begin
                $display("LINUX_DDR_WRITE_TRACE cycle=%0d ddr=%0d aw=%b/%b/%08h/%0h/%b w=%b/%b/%08h/%h/%b active=%b/%0d/%08h l2=%0d maw=%b/%b/%08h mw=%b/%b/%08h/%h/%b saw=%b/%b/%08h sw=%b/%b/%08h/%h/%b dc=%0d daw=%b/%b/%08h dw=%b/%b/%08h/%h/%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.state,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awaddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awlen,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wdata,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wstrb,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.write_active,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.write_left,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.write_addr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.state,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_awvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_awready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_awaddr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_wvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_wready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_wdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_wstrb,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_wlast,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_awvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_awready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_awaddr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wstrb,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wlast,
                    `TB_DCACHE_PATH.state,
                    `TB_DCACHE_PATH.awvalid,
                    `TB_DCACHE_PATH.awready,
                    `TB_DCACHE_PATH.awaddr,
                    `TB_DCACHE_PATH.wvalid,
                    `TB_DCACHE_PATH.wready,
                    `TB_DCACHE_PATH.wdata,
                    `TB_DCACHE_PATH.wstrb,
                    `TB_DCACHE_PATH.wlast);
                linux_ddr_write_trace_count = linux_ddr_write_trace_count + 1;
            end
            // The Linux data path uses u_l2_cache -> u_axi_sram.  The
            // axi_ddr4_controller instance is a separate status/model path;
            // do not use it to attribute a Linux load value.
`ifndef SOC_L2_NONBLOCKING
`ifndef SOC_L2_WRITEBACK
            if (linux_memory_owner_trace != 0 &&
                linux_memory_owner_trace_count < linux_memory_owner_trace_limit &&
                (linux_target_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_target_trace_cycle_start) &&
                (linux_target_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_target_trace_cycle_end) &&
                ((u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_araddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_araddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_awaddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_awaddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_araddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_sram.r_addr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_awaddr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_memory_subsystem.u_axi_sram.w_addr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[31:5] == linux_target_trace_line) ||
                 (`TB_DCACHE_PATH.req_buf_addr[31:5] == linux_target_trace_line))) begin
                $display("LINUX_MEMORY_OWNER_L2 cycle=%0d line=%08h state=%0d s_ar=%b/%b/%08h s_r=%b/%b/%08h/%b m_ar=%b/%b/%08h m_r=%b/%b/%08h/%b s_aw=%b/%b/%08h s_w=%b/%b/%08h/%h/%b",
                    linux_trace_cycle, linux_target_phys_line,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.state,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_arready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_rready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_rdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_awvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_awready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_awaddr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wstrb,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_wlast);
                $display("LINUX_MEMORY_OWNER_L2_ARRAY cycle=%0d line=%08h valid=%b tag=%08h words=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h",
                    linux_trace_cycle, linux_target_phys_line,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.valid_ram[linux_target_trace_line[9:0]],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.u_tag_ram.mem[linux_target_trace_line[9:0]],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.u_data_ram.mem[linux_target_trace_line[9:0]][31:0],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.u_data_ram.mem[linux_target_trace_line[9:0]][63:32],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.u_data_ram.mem[linux_target_trace_line[9:0]][95:64],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.u_data_ram.mem[linux_target_trace_line[9:0]][127:96],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.u_data_ram.mem[linux_target_trace_line[9:0]][159:128],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.u_data_ram.mem[linux_target_trace_line[9:0]][191:160],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.u_data_ram.mem[linux_target_trace_line[9:0]][223:192],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.u_data_ram.mem[linux_target_trace_line[9:0]][255:224]);
                $display("LINUX_MEMORY_OWNER_DDR cycle=%0d line=%08h backend=ddr_controller word_index=%0d cpu_ar=%b/%b/%08h cpu_r=%b/%b/%08h/%h/%b inst_ar=%b/%b/%08h s_ar=%b/%b/%08h read=%0d/%08h/%0d s_r=%b/%b/%08h/%h/%b s_aw=%b/%b/%08h s_w=%b/%b/%08h/%h/%b words=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h",
                    linux_trace_cycle, linux_target_phys_line,
                    linux_target_ddr_word_index,
                    u_soc.u_impl.u_core_subsystem.data_arvalid,
                    u_soc.u_impl.u_core_subsystem.data_arready,
                    u_soc.u_impl.u_core_subsystem.data_araddr,
                    u_soc.u_impl.u_core_subsystem.data_rvalid,
                    u_soc.u_impl.u_core_subsystem.data_rready,
                    u_soc.u_impl.u_core_subsystem.data_rdata,
                    u_soc.u_impl.u_core_subsystem.data_rid,
                    u_soc.u_impl.u_core_subsystem.data_rlast,
                    u_soc.u_impl.u_core_subsystem.inst_arvalid,
                    u_soc.u_impl.u_core_subsystem.inst_arready,
                    u_soc.u_impl.u_core_subsystem.inst_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_active,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_addr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_left,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rdata,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awaddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wdata,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wstrb,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 0],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 1],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 2],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 3],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 4],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 5],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 6],
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.u_backing_mem.ram[linux_target_ddr_word_index + 7]);
                $display("LINUX_MEMORY_OWNER_STORE cycle=%0d line=%08h cpu_req=%b we=%b addr=%08h data=%08h be=%h addr_ok=%b reqbuf=%b/%b/%08h/%08h/%h",
                    linux_trace_cycle, linux_target_phys_line,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_be,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr_ok,
                    `TB_DCACHE_PATH.req_buf_valid,
                    `TB_DCACHE_PATH.req_buf_we,
                    `TB_DCACHE_PATH.req_buf_addr,
                    `TB_DCACHE_PATH.req_buf_wdata,
                    `TB_DCACHE_PATH.req_buf_be);
                linux_memory_owner_trace_count = linux_memory_owner_trace_count + 1;
            end
`endif
`endif
            // Record ownership events for one physical line.  Unlike the
            // broad DDR trace above, these conditions are actual channel
            // handshakes, so a held valid signal cannot manufacture repeated
            // writes.  The cache line snapshots make the originating CPU
            // store/refill distinguishable from a downstream protocol issue.
            if (linux_cache_owner_trace != 0 &&
                linux_cache_owner_trace_count < linux_cache_owner_trace_limit &&
                (linux_target_trace_cycle_start == 0 ||
                 linux_trace_cycle >= linux_target_trace_cycle_start) &&
                (linux_target_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_target_trace_cycle_end)) begin
                if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req &&
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we &&
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr_ok &&
                    !`TB_DCACHE_PATH.req_buf_valid &&
                    (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[31:5] == linux_target_trace_line)) begin
                    $display("LINUX_CACHE_OWNER_TRACE kind=CPU_STORE_ACCEPT cycle=%0d pc=%08h mempc=%08h addr=%08h data=%08h be=%h dstate=%0d reqbuf=%b/%b/%08h/%08h/%h",
                        linux_trace_cycle,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_be,
                        `TB_DCACHE_PATH.state,
                        `TB_DCACHE_PATH.req_buf_valid,
                        `TB_DCACHE_PATH.req_buf_we,
                        `TB_DCACHE_PATH.req_buf_addr,
                        `TB_DCACHE_PATH.req_buf_wdata,
                        `TB_DCACHE_PATH.req_buf_be);
                    linux_cache_owner_trace_count = linux_cache_owner_trace_count + 1;
                end else if (`TB_DCACHE_PATH.state == 5'd2 &&
                             `TB_DCACHE_PATH.awvalid && `TB_DCACHE_PATH.awready &&
                             (`TB_DCACHE_PATH.awaddr[31:5] == linux_target_trace_line)) begin
                    $display("LINUX_CACHE_OWNER_TRACE kind=DCACHE_WB_AW cycle=%0d pc=%08h mempc=%08h aw=%08h victim_way=%0d victim_tag=%08h line=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h reqbuf=%b/%b/%08h/%08h/%h",
                        linux_trace_cycle,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                        `TB_DCACHE_PATH.awaddr,
                        `TB_DCACHE_PATH.victim_way,
                        `TB_DCACHE_PATH.victim_tag_entry,
                        `TB_DCACHE_PATH.data_rdata[`TB_DCACHE_PATH.victim_way][31:0],
                        `TB_DCACHE_PATH.data_rdata[`TB_DCACHE_PATH.victim_way][63:32],
                        `TB_DCACHE_PATH.data_rdata[`TB_DCACHE_PATH.victim_way][95:64],
                        `TB_DCACHE_PATH.data_rdata[`TB_DCACHE_PATH.victim_way][127:96],
                        `TB_DCACHE_PATH.data_rdata[`TB_DCACHE_PATH.victim_way][159:128],
                        `TB_DCACHE_PATH.data_rdata[`TB_DCACHE_PATH.victim_way][191:160],
                        `TB_DCACHE_PATH.data_rdata[`TB_DCACHE_PATH.victim_way][223:192],
                        `TB_DCACHE_PATH.data_rdata[`TB_DCACHE_PATH.victim_way][255:224],
                        `TB_DCACHE_PATH.req_buf_valid,
                        `TB_DCACHE_PATH.req_buf_we,
                        `TB_DCACHE_PATH.req_buf_addr,
                        `TB_DCACHE_PATH.req_buf_wdata,
                        `TB_DCACHE_PATH.req_buf_be);
                    linux_cache_owner_trace_count = linux_cache_owner_trace_count + 1;
                end else if (`TB_DCACHE_PATH.state == 5'd3 &&
                             `TB_DCACHE_PATH.wvalid && `TB_DCACHE_PATH.wready &&
                             (`TB_DCACHE_PATH.awaddr[31:5] == linux_target_trace_line)) begin
                    $display("LINUX_CACHE_OWNER_TRACE kind=DCACHE_WB_W cycle=%0d pc=%08h mempc=%08h aw=%08h word=%0d wdata=%08h wstrb=%h wlast=%b victim_way=%0d victim_tag=%08h",
                        linux_trace_cycle,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                        `TB_DCACHE_PATH.awaddr,
                        `TB_DCACHE_PATH.word_cnt,
                        `TB_DCACHE_PATH.wdata,
                        `TB_DCACHE_PATH.wstrb,
                        `TB_DCACHE_PATH.wlast,
                        `TB_DCACHE_PATH.victim_way,
                        `TB_DCACHE_PATH.victim_tag_entry);
                    linux_cache_owner_trace_count = linux_cache_owner_trace_count + 1;
                end else if (`TB_DCACHE_PATH.state == 5'd6 &&
                             `TB_DCACHE_PATH.rready && `TB_DCACHE_PATH.rvalid &&
                             (`TB_DCACHE_PATH.araddr[31:5] == linux_target_trace_line)) begin
                    $display("LINUX_CACHE_OWNER_TRACE kind=DCACHE_REFILL_R cycle=%0d pc=%08h mempc=%08h ar=%08h word=%0d rdata=%08h rresp=%h rlast=%b linebuf=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h reqbuf=%b/%b/%08h/%08h/%h",
                        linux_trace_cycle,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                        `TB_DCACHE_PATH.araddr,
                        `TB_DCACHE_PATH.word_cnt,
                        `TB_DCACHE_PATH.rdata,
                        `TB_DCACHE_PATH.rresp,
                        `TB_DCACHE_PATH.rlast,
                        `TB_DCACHE_PATH.line_buf[31:0],
                        `TB_DCACHE_PATH.line_buf[63:32],
                        `TB_DCACHE_PATH.line_buf[95:64],
                        `TB_DCACHE_PATH.line_buf[127:96],
                        `TB_DCACHE_PATH.line_buf[159:128],
                        `TB_DCACHE_PATH.line_buf[191:160],
                        `TB_DCACHE_PATH.line_buf[223:192],
                        `TB_DCACHE_PATH.line_buf[255:224],
                        `TB_DCACHE_PATH.req_buf_valid,
                        `TB_DCACHE_PATH.req_buf_we,
                        `TB_DCACHE_PATH.req_buf_addr,
                        `TB_DCACHE_PATH.req_buf_wdata,
                        `TB_DCACHE_PATH.req_buf_be);
                    linux_cache_owner_trace_count = linux_cache_owner_trace_count + 1;
                end
            end
            if (linux_target_dside_trace != 0 &&
                linux_target_dside_trace_count < linux_target_dside_trace_limit &&
                linux_trace_cycle >= linux_target_trace_cycle_start &&
                (linux_target_trace_cycle_end == 0 ||
                 linux_trace_cycle <= linux_target_trace_cycle_end) &&
                ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[31:5] == linux_target_trace_line) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_ex_out[31:5] == linux_target_trace_line) ||
                 (`TB_DCACHE_PATH.req_buf_addr[31:5] == linux_target_trace_line))) begin
                $display("LINUX_TARGET_DSIDE_TRACE cycle=%0d pc=%08h mempc=%08h va=%08h pa=%08h we=%b wdata=%08h be=%h memop=%03h done=%b req=%b rdata=%08h dok=%b dstate=%0d reqbuf=%b/%b/%08h/%08h/%h victim=%0d/%08h lookup=%0d/%08h hit=%b/%b/%0d orig=%08h tags=%08h/%08h/%08h/%08h words=%08h/%08h/%08h/%08h l2=%b/%08h/%0d/%b ddr=%0d/%b/%b/%08h/%b/%b/%08h/%0d/%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_be,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_op,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_done,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_rdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok_current,
                    `TB_DCACHE_PATH.state,
                    `TB_DCACHE_PATH.req_buf_valid,
                    `TB_DCACHE_PATH.req_buf_we,
                    `TB_DCACHE_PATH.req_buf_addr,
                    `TB_DCACHE_PATH.req_buf_wdata,
                    `TB_DCACHE_PATH.req_buf_be,
                    `TB_DCACHE_PATH.victim_way,
                    `TB_DCACHE_PATH.victim_tag_entry,
                    `TB_DCACHE_PATH.lookup_index,
                    `TB_DCACHE_PATH.lookup_tag,
                    `TB_DCACHE_PATH.way_hit,
                    `TB_DCACHE_PATH.way_valid,
                    `TB_DCACHE_PATH.hit_way,
                    `TB_DCACHE_PATH.orig_word,
                    `TB_DCACHE_PATH.tag_rdata[0],
                    `TB_DCACHE_PATH.tag_rdata[1],
                    `TB_DCACHE_PATH.tag_rdata[2],
                    `TB_DCACHE_PATH.tag_rdata[3],
                    `TB_DCACHE_PATH.data_rdata[0][127:96],
                    `TB_DCACHE_PATH.data_rdata[1][127:96],
                    `TB_DCACHE_PATH.data_rdata[2][127:96],
                    `TB_DCACHE_PATH.data_rdata[3][127:96],
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.state,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_arready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_addr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rlast);
                linux_target_dside_trace_count = linux_target_dside_trace_count + 1;
`ifdef TB_L1_NONBLOCKING
                // The wrapper's legacy-cache aliases do not represent the
                // DDR opt-in owner. Capture the actual target set and MSHRs
                // to attribute a stale line to refill or response routing.
                $display("LINUX_L1_TARGET_TRACE cycle=%0d set=%02h req=%b/%b/%08h/%08h/%h hit=%b ready=%b valid=%b dirty=%b tag=%08h line=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h m0=%b/%b/%b/%b/%08h/%08h m1=%b/%b/%b/%b/%08h/%08h rsp=%0d/%0d/%0d/%b/%h/%08h mem=%b/%b/%08h/%b/%08h bridge=%b/%b/%08h/%0d/%b/%b/%08h/%0d/%b rsp_line=%08h/%08h/%08h/%08h/%08h/%08h/%08h/%08h",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_we,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_be,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.hit,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_ready,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.valid[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.dirty[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.tags[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.lines[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]][31:0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.lines[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]][63:32],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.lines[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]][95:64],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.lines[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]][127:96],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.lines[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]][159:128],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.lines[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]][191:160],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.lines[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]][223:192],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.lines[u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr[12:5]][255:224],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mvalid[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.miss_issued[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mwe[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.secondary_valid[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mline[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.maddr[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mvalid[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.miss_issued[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mwe[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.secondary_valid[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mline[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.maddr[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_count,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_head,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_tail,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_id,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_rdata,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mem_req_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mem_req_we,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mem_req_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mem_rsp_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mem_rsp_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rd_active[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rd_issued[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rd_addr_q[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rd_beat_q[0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rd_active[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rd_issued[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rd_addr_q[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.rd_beat_q[1],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_valid,
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_data[31:0],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_data[63:32],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_data[95:64],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_data[127:96],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_data[159:128],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_data[191:160],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_data[223:192],
                    u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.line_rsp_data[255:224]);
`endif
            end
            if (linux_progress_trace != 0 &&
                ((linux_trace_cycle < 20) ||
                 (linux_trace_cycle % 100000 == 0) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_icache.arvalid &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_icache.araddr[31:5] == 27'h045062c)))) begin
                $display("LINUX_PROGRESS_TRACE cycle=%0d pc=%08h retire=%08h", linux_trace_cycle,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                         linux_retire_count);
`ifdef SOC_ENABLE_DUAL_CORE
                if (u_soc.u_impl.smp_core1_release) begin
                    $display("LINUX_CORE1_PROGRESS cycle=%0d pc=%08h status=%08h cause=%08h epc=%08h badv=%08h sp=%08h gp=%08h ra=%08h",
                             linux_trace_cycle,
                             u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc,
                             u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_status,
                             u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_cause,
                             u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_epc,
                             u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_badvaddr,
                             u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_id_stage.u_mips_regfile.regs[29],
                             u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28],
                             u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_id_stage.u_mips_regfile.regs[31]);
                end
`endif
            end
            if (linux_timer_heartbeat != 0 &&
                ((linux_trace_cycle < 20) ||
                 (linux_trace_cycle % 100000 == 0))) begin
                $display("LINUX_TIMER_HEARTBEAT cycle=%0d pc=%08h retire=%08h count=%08h compare=%08h cause=%08h status=%08h intr=%b wait=%b wait_resume=%08h",
                         linux_trace_cycle,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                         linux_retire_count,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_resume_pc);
            end
            if (linux_refill_trace != 0 &&
                ((linux_trace_cycle < 20) ||
                 (linux_trace_cycle % 100000 == 0) ||
                 (u_soc.u_impl.u_core_subsystem.u_core.u_icache.arvalid &&
                  (u_soc.u_impl.u_core_subsystem.u_core.u_icache.araddr[31:5] == 27'h045062c)))) begin
                $display("LINUX_REFILL_TRACE cycle=%0d pc=%08h if=%b/%08h/%08h mmui=%b/%0d k=%b tlbi=%b/%b/%b/%08h ic=%0d ar=%b/%b/%08h r=%b/%b/%08h/%0h/%b l2=%0d lar=%b/%b/%08h lr=%b/%b/%08h/%0h/%b ddr=%0d dar=%b/%b/%08h dr=%b/%b/%08h/%0h/%b cpu=%b/%b/%08h/%08h stall=%b dc=%0d aw=%b/%b/%08h w=%b/%b/%08h/%h/%b b=%b/%b da=%b/%b/%08h/%0h dr=%b/%b/%08h/%0h/%b",
                    linux_trace_cycle,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_i_ok,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_i_fault_type,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cpu_kernel_mode,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_ilookup_hit,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_ilookup_multi_hit,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_ilookup_v,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mmu_ilookup_pfn,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.state,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.arvalid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.arready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.araddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rvalid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rready,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rid,
                    u_soc.u_impl.u_core_subsystem.u_core.u_icache.rlast,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.state,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_arready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rready,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rdata,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rid,
                    u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.m_rlast,
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.r_state,
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_arvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_arready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_araddr,
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_rvalid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_rready,
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_rdata,
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_rid,
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_rlast,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall,
                    `TB_DCACHE_PATH.state,
                    `TB_DCACHE_PATH.awvalid,
                    `TB_DCACHE_PATH.awready,
                    `TB_DCACHE_PATH.awaddr,
                    `TB_DCACHE_PATH.wvalid,
                    `TB_DCACHE_PATH.wready,
                    `TB_DCACHE_PATH.wdata,
                    `TB_DCACHE_PATH.wstrb,
                    `TB_DCACHE_PATH.wlast,
                    `TB_DCACHE_PATH.bvalid,
                    `TB_DCACHE_PATH.bready,
                    u_soc.u_impl.m1_arvalid,
                    u_soc.u_impl.m1_arready,
                    u_soc.u_impl.m1_araddr,
                    u_soc.u_impl.m1_arlen,
                    u_soc.u_impl.m1_rvalid,
                    u_soc.u_impl.m1_rready,
                    u_soc.u_impl.m1_rdata,
                    u_soc.u_impl.m1_rid,
                    u_soc.u_impl.m1_rlast);
            end
            linux_wait_state_prev =
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state;
            linux_global_stall_prev =
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall;
            linux_wait_trace_prev =
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state;
            linux_intr_trace_prev =
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.intr_req;
        end
    end

    always @(negedge clk) begin
        if (rst_n && linux_timer_event_pending) begin
            if (!linux_timer_event_is_compare_write &&
                !u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause[30])
                $fatal(1, "Cause.TI match was not latched after the CP0 edge");
            if (linux_timer_trace_fd != 0) begin
                $fdisplay(linux_timer_trace_fd,
                    "%0d %0d %s %08h %08h %08h %08h %b %b %08h %08h %08h %b %b %b %b %b %b",
                    linux_timer_event_cycle,
                    linux_timer_event_retire_seq,
                    linux_timer_event_is_compare_write ? "compare" : "ti",
                    linux_timer_event_pc,
                    linux_timer_event_pre_count,
                    linux_timer_event_pre_compare,
                    linux_timer_event_pre_cause,
                    linux_timer_event_pre_cnt_eq_cmp,
                    linux_timer_event_is_compare_write,
                    linux_timer_event_pre_compare_wdata,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause[30],
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cnt_eq_cmp,
                    linux_timer_event_pre_intr_req,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req,
                    linux_timer_event_pre_interrupt_accept,
                    u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept);
                $fflush(linux_timer_trace_fd);
            end
            if (!linux_timer_event_is_compare_write &&
                linux_timer_pending_schedule_fd != 0) begin
                $fdisplay(linux_timer_pending_schedule_fd, "%0d %08h",
                    linux_timer_event_retire_seq, linux_timer_event_pc);
                $fflush(linux_timer_pending_schedule_fd);
            end
            linux_timer_event_pending = 1'b0;
        end
    end

    initial begin
        linux_trace_limit = 0;
        if (!$value$plusargs("LINUX_TRACE_LIMIT=%d", linux_trace_limit)) begin end
        linux_refill_trace = 0;
        if (!$value$plusargs("LINUX_REFILL_TRACE=%d", linux_refill_trace)) begin end
        linux_progress_trace = 1;
        if (!$value$plusargs("LINUX_PROGRESS_TRACE=%d", linux_progress_trace)) begin end
        linux_timer_heartbeat = 0;
        if (!$value$plusargs("LINUX_TIMER_HEARTBEAT=%d", linux_timer_heartbeat)) begin end
        linux_stall_trace = 0;
        if (!$value$plusargs("LINUX_STALL_TRACE=%d", linux_stall_trace)) begin end
        linux_stall_trace_limit = 256;
        if (!$value$plusargs("LINUX_STALL_TRACE_LIMIT=%d", linux_stall_trace_limit)) begin end
        linux_stall_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_STALL_TRACE_CYCLE_START=%d", linux_stall_trace_cycle_start)) begin end
        linux_stall_trace_pc = 32'd0;
        if (!$value$plusargs("LINUX_STALL_TRACE_PC=%h", linux_stall_trace_pc)) begin end
        linux_stall_trace_count = 0;
        linux_global_stall_prev = 1'b0;
        linux_wait_trace_prev = 1'b0;
        linux_intr_trace_prev = 1'b0;
        linux_exception_trace = 0;
        if (!$value$plusargs("LINUX_EXCEPTION_TRACE=%d", linux_exception_trace)) begin end
        linux_exception_trace_limit = 256;
        if (!$value$plusargs("LINUX_EXCEPTION_TRACE_LIMIT=%d", linux_exception_trace_limit)) begin end
        linux_exception_trace_count = 0;
        linux_exception_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_EXCEPTION_TRACE_CYCLE_START=%d", linux_exception_trace_cycle_start)) begin end
        linux_exception_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_EXCEPTION_TRACE_CYCLE_END=%d", linux_exception_trace_cycle_end)) begin end
        linux_exception_frame_trace = 0;
        if (!$value$plusargs("LINUX_EXCEPTION_FRAME_TRACE=%d", linux_exception_frame_trace)) begin end
        linux_exception_frame_trace_limit = 64;
        if (!$value$plusargs("LINUX_EXCEPTION_FRAME_TRACE_LIMIT=%d", linux_exception_frame_trace_limit)) begin end
        linux_exception_frame_trace_count = 0;
        linux_exception_frame_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_EXCEPTION_FRAME_TRACE_CYCLE_START=%d", linux_exception_frame_trace_cycle_start)) begin end
        linux_exception_frame_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_EXCEPTION_FRAME_TRACE_CYCLE_END=%d", linux_exception_frame_trace_cycle_end)) begin end
        linux_exception_frame_pending = 0;
        linux_exception_frame_pending_cycle = 0;
        linux_exception_frame_pending_pc = 32'd0;
        linux_exception_frame_pending_code = 5'd0;
        linux_exception_frame_pending_interrupt = 1'b0;
        linux_exception_frame_pending_bd = 1'b0;
        linux_ebase_trace = 0;
        if (!$value$plusargs("LINUX_EBASE_TRACE=%d", linux_ebase_trace)) begin end
        linux_ebase_trace_limit = 64;
        if (!$value$plusargs("LINUX_EBASE_TRACE_LIMIT=%d", linux_ebase_trace_limit)) begin end
        linux_ebase_trace_count = 0;
        linux_wb_trace = 0;
        if (!$value$plusargs("LINUX_WB_TRACE=%d", linux_wb_trace)) begin end
        linux_wb_trace_limit = 256;
        if (!$value$plusargs("LINUX_WB_TRACE_LIMIT=%d", linux_wb_trace_limit)) begin end
        linux_wb_trace_count = 0;
        linux_wb_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_WB_TRACE_CYCLE_START=%d", linux_wb_trace_cycle_start)) begin end
        linux_wb_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_WB_TRACE_CYCLE_END=%d", linux_wb_trace_cycle_end)) begin end
        linux_mode_trace = 0;
        if (!$value$plusargs("LINUX_MODE_TRACE=%d", linux_mode_trace)) begin end
        linux_mode_trace_limit = 64;
        if (!$value$plusargs("LINUX_MODE_TRACE_LIMIT=%d", linux_mode_trace_limit)) begin end
        linux_mode_trace_count = 0;
        linux_mode_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_MODE_TRACE_CYCLE_START=%d", linux_mode_trace_cycle_start)) begin end
        linux_mode_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_MODE_TRACE_CYCLE_END=%d", linux_mode_trace_cycle_end)) begin end
        linux_cpu_kernel_prev = 1'b1;
        linux_pc_trace = 0;
        if (!$value$plusargs("LINUX_PC_TRACE=%d", linux_pc_trace)) begin end
        linux_pc_trace_limit = 256;
        if (!$value$plusargs("LINUX_PC_TRACE_LIMIT=%d", linux_pc_trace_limit)) begin end
        linux_pc_trace_count = 0;
        linux_pc_trace_retire_only = 0;
        if (!$value$plusargs("LINUX_PC_TRACE_RETIRE_ONLY=%d", linux_pc_trace_retire_only)) begin end
        linux_pc_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_PC_TRACE_CYCLE_START=%d", linux_pc_trace_cycle_start)) begin end
        linux_pc_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_PC_TRACE_CYCLE_END=%d", linux_pc_trace_cycle_end)) begin end
        linux_pc_trace_start = 32'd0;
        if (!$value$plusargs("LINUX_PC_TRACE_START=%h", linux_pc_trace_start)) begin end
        linux_pc_trace_end = 32'd0;
        if (!$value$plusargs("LINUX_PC_TRACE_END=%h", linux_pc_trace_end)) begin end
        linux_focus_trace = 0;
        if (!$value$plusargs("LINUX_FOCUS_TRACE=%d", linux_focus_trace)) begin end
        linux_focus_trace_limit = 16384;
        if (!$value$plusargs("LINUX_FOCUS_TRACE_LIMIT=%d", linux_focus_trace_limit)) begin end
        linux_focus_trace_count = 0;
        linux_focus_trace_target_only = 1;
        if (!$value$plusargs("LINUX_FOCUS_TRACE_TARGET_ONLY=%d", linux_focus_trace_target_only)) begin end
        linux_focus_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_FOCUS_TRACE_CYCLE_START=%d", linux_focus_trace_cycle_start)) begin end
        linux_focus_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_FOCUS_TRACE_CYCLE_END=%d", linux_focus_trace_cycle_end)) begin end
        linux_focus_trace_start = 32'h88a3_5000;
        if (!$value$plusargs("LINUX_FOCUS_TRACE_START=%h", linux_focus_trace_start)) begin end
        linux_focus_trace_end = 32'h88a4_0000;
        if (!$value$plusargs("LINUX_FOCUS_TRACE_END=%h", linux_focus_trace_end)) begin end
        linux_wait_trace = 0;
        if (!$value$plusargs("LINUX_WAIT_TRACE=%d", linux_wait_trace)) begin end
        linux_wait_trace_limit = 256;
        if (!$value$plusargs("LINUX_WAIT_TRACE_LIMIT=%d", linux_wait_trace_limit)) begin end
        linux_wait_trace_count = 0;
        linux_wait_state_prev = 1'b0;
        linux_vector_trace = 0;
        if (!$value$plusargs("LINUX_VECTOR_TRACE=%d", linux_vector_trace)) begin end
        linux_vector_trace_limit = 1000;
        if (!$value$plusargs("LINUX_VECTOR_TRACE_LIMIT=%d", linux_vector_trace_limit)) begin end
        linux_vector_trace_count = 0;
        // Diagnostic streams are opt-in.  A direct simv invocation must not
        // emit thousands of cache-maintenance records by default.
        linux_cacheop_trace_limit = 0;
        if (!$value$plusargs("LINUX_CACHEOP_TRACE_LIMIT=%d", linux_cacheop_trace_limit)) begin end
        linux_cacheop_trace_line = 27'd0;
        if (!$value$plusargs("LINUX_CACHEOP_TRACE_LINE=%h", linux_cacheop_trace_line)) begin end
        linux_cacheop_trace_count = 0;
        linux_cp0_trace_limit = 0;
        if (!$value$plusargs("LINUX_CP0_TRACE_LIMIT=%d", linux_cp0_trace_limit)) begin end
        linux_cp0_trace_count = 0;
        linux_cp0_op_trace = 0;
        if (!$value$plusargs("LINUX_CP0_OP_TRACE=%d", linux_cp0_op_trace)) begin end
        linux_cp0_op_trace_limit = 1024;
        if (!$value$plusargs("LINUX_CP0_OP_TRACE_LIMIT=%d", linux_cp0_op_trace_limit)) begin end
        linux_cp0_op_trace_count = 0;
        linux_cp0_op_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_CP0_OP_TRACE_CYCLE_START=%d", linux_cp0_op_trace_cycle_start)) begin end
        linux_cp0_op_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_CP0_OP_TRACE_CYCLE_END=%d", linux_cp0_op_trace_cycle_end)) begin end
        linux_cp0_read_trace_limit = 0;
        if (!$value$plusargs("LINUX_CP0_READ_TRACE_LIMIT=%d", linux_cp0_read_trace_limit)) begin end
        linux_cp0_read_trace_count = 0;
        linux_cp0_read_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_CP0_READ_TRACE_CYCLE_START=%d", linux_cp0_read_trace_cycle_start)) begin end
        linux_cp0_read_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_CP0_READ_TRACE_CYCLE_END=%d", linux_cp0_read_trace_cycle_end)) begin end
        linux_ddr_trace = 0;
        if (!$value$plusargs("LINUX_DDR_TRACE=%d", linux_ddr_trace)) begin end
        linux_ddr_trace_limit = 200;
        if (!$value$plusargs("LINUX_DDR_TRACE_LIMIT=%d", linux_ddr_trace_limit)) begin end
        linux_ddr_trace_count = 0;
        linux_late_icache_trace = 0;
        if (!$value$plusargs("LINUX_LATE_ICACHE_TRACE=%d", linux_late_icache_trace)) begin end
        linux_late_icache_trace_limit = 160;
        if (!$value$plusargs("LINUX_LATE_ICACHE_TRACE_LIMIT=%d", linux_late_icache_trace_limit)) begin end
        linux_late_icache_trace_count = 0;
        linux_ddr_write_trace = 0;
        if (!$value$plusargs("LINUX_DDR_WRITE_TRACE=%d", linux_ddr_write_trace)) begin end
        linux_ddr_write_trace_limit = 240;
        if (!$value$plusargs("LINUX_DDR_WRITE_TRACE_LIMIT=%d", linux_ddr_write_trace_limit)) begin end
        linux_ddr_write_trace_count = 0;
        linux_ddr_write_trace_handshake_only = 0;
        if (!$value$plusargs("LINUX_DDR_WRITE_TRACE_HANDSHAKE_ONLY=%d", linux_ddr_write_trace_handshake_only)) begin end
        linux_memory_owner_trace = 0;
        if (!$value$plusargs("LINUX_MEMORY_OWNER_TRACE=%d", linux_memory_owner_trace)) begin end
        linux_memory_owner_trace_limit = 512;
        if (!$value$plusargs("LINUX_MEMORY_OWNER_TRACE_LIMIT=%d", linux_memory_owner_trace_limit)) begin end
        linux_memory_owner_trace_count = 0;
        linux_target_dside_trace = 0;
        if (!$value$plusargs("LINUX_TARGET_DSIDE_TRACE=%d", linux_target_dside_trace)) begin end
        linux_target_dside_trace_limit = 160;
        if (!$value$plusargs("LINUX_TARGET_DSIDE_TRACE_LIMIT=%d", linux_target_dside_trace_limit)) begin end
        linux_target_dside_trace_count = 0;
        linux_target_trace_line = 27'h40133b;
        if (!$value$plusargs("LINUX_TARGET_TRACE_LINE=%h", linux_target_trace_line)) begin end
        linux_target_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_TARGET_TRACE_CYCLE_START=%d", linux_target_trace_cycle_start)) begin end
        linux_target_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_TARGET_TRACE_CYCLE_END=%d", linux_target_trace_cycle_end)) begin end
        linux_delay_trace = 0;
        if (!$value$plusargs("LINUX_DELAY_TRACE=%d", linux_delay_trace)) begin end
        linux_delay_trace_limit = 256;
        if (!$value$plusargs("LINUX_DELAY_TRACE_LIMIT=%d", linux_delay_trace_limit)) begin end
        linux_delay_trace_count = 0;
        linux_delay_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_DELAY_TRACE_CYCLE_START=%d", linux_delay_trace_cycle_start)) begin end
        linux_delay_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_DELAY_TRACE_CYCLE_END=%d", linux_delay_trace_cycle_end)) begin end
        linux_delay_trace_start = 32'h8924_34e0;
        if (!$value$plusargs("LINUX_DELAY_TRACE_START=%h", linux_delay_trace_start)) begin end
        linux_delay_trace_end = 32'h8924_34e4;
        if (!$value$plusargs("LINUX_DELAY_TRACE_END=%h", linux_delay_trace_end)) begin end
        linux_gpr_trace = 0;
        if (!$value$plusargs("LINUX_GPR_TRACE=%d", linux_gpr_trace)) begin end
        linux_gpr_trace_limit = 256;
        if (!$value$plusargs("LINUX_GPR_TRACE_LIMIT=%d", linux_gpr_trace_limit)) begin end
        linux_gpr_trace_count = 0;
        linux_gpr_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_GPR_TRACE_CYCLE_START=%d", linux_gpr_trace_cycle_start)) begin end
        linux_gpr_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_GPR_TRACE_CYCLE_END=%d", linux_gpr_trace_cycle_end)) begin end
        linux_gpr_trace_reg = 5'd16;
        if (!$value$plusargs("LINUX_GPR_TRACE_REG=%d", linux_gpr_trace_reg)) begin end
        linux_gpr_trace_pc_start = 32'd0;
        if (!$value$plusargs("LINUX_GPR_TRACE_PC_START=%h", linux_gpr_trace_pc_start)) begin end
        linux_gpr_trace_pc_end = 32'd0;
        if (!$value$plusargs("LINUX_GPR_TRACE_PC_END=%h", linux_gpr_trace_pc_end)) begin end
        linux_gpr_trace_value = 32'd0;
        linux_gpr_trace_value_valid = 1'b0;
        if ($value$plusargs("LINUX_GPR_TRACE_VALUE=%h", linux_gpr_trace_value))
            linux_gpr_trace_value_valid = 1'b1;
        linux_forward_trace = 0;
        if (!$value$plusargs("LINUX_FORWARD_TRACE=%d", linux_forward_trace)) begin end
        linux_forward_trace_limit = 32;
        if (!$value$plusargs("LINUX_FORWARD_TRACE_LIMIT=%d", linux_forward_trace_limit)) begin end
        linux_forward_trace_count = 0;
        linux_forward_trace_start = 32'd0;
        if (!$value$plusargs("LINUX_FORWARD_TRACE_START=%h", linux_forward_trace_start)) begin end
        linux_forward_trace_end = 32'd0;
        if (!$value$plusargs("LINUX_FORWARD_TRACE_END=%h", linux_forward_trace_end)) begin end
        linux_forward_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_FORWARD_TRACE_CYCLE_START=%d", linux_forward_trace_cycle_start)) begin end
        linux_forward_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_FORWARD_TRACE_CYCLE_END=%d", linux_forward_trace_cycle_end)) begin end
        linux_uart_trace = 0;
        if (!$value$plusargs("LINUX_UART_TRACE=%d", linux_uart_trace)) begin end
        linux_uart_trace_limit = 256;
        if (!$value$plusargs("LINUX_UART_TRACE_LIMIT=%d", linux_uart_trace_limit)) begin end
        linux_uart_trace_count = 0;
        linux_uart_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_UART_TRACE_CYCLE_START=%d", linux_uart_trace_cycle_start)) begin end
        linux_uart_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_UART_TRACE_CYCLE_END=%d", linux_uart_trace_cycle_end)) begin end
        linux_terminal_stop = 0;
        if (!$value$plusargs("LINUX_TERMINAL_STOP=%d", linux_terminal_stop)) begin end
        linux_irq_schedule_fd = 0;
        linux_irq_schedule_path = {4096{1'b0}};
        linux_irq_schedule_start_pc = 32'd0;
        if ($value$plusargs("LINUX_IRQ_SCHEDULE_PATH=%s", linux_irq_schedule_path)) begin
            if (!$value$plusargs("LINUX_IRQ_SCHEDULE_START_PC=%h",
                                 linux_irq_schedule_start_pc))
                $fatal(1, "LINUX_IRQ_SCHEDULE_START_PC is required with LINUX_IRQ_SCHEDULE_PATH");
            linux_irq_schedule_fd = $fopen(linux_irq_schedule_path, "w");
            if (linux_irq_schedule_fd == 0)
                $fatal(1, "cannot open LINUX_IRQ_SCHEDULE_PATH=%s",
                       linux_irq_schedule_path);
        end
        linux_timer_pending_schedule_fd = 0;
        linux_timer_pending_schedule_path = {4096{1'b0}};
        linux_timer_pending_schedule_start_pc = 32'd0;
        linux_timer_trace_fd = 0;
        linux_timer_trace_path = {4096{1'b0}};
        linux_timer_event_pending = 1'b0;
        linux_timer_event_is_compare_write = 1'b0;
        if ($value$plusargs("LINUX_TIMER_PENDING_SCHEDULE_PATH=%s",
                            linux_timer_pending_schedule_path)) begin
            if (!$value$plusargs("LINUX_TIMER_PENDING_SCHEDULE_START_PC=%h",
                                 linux_timer_pending_schedule_start_pc))
                $fatal(1, "LINUX_TIMER_PENDING_SCHEDULE_START_PC is required with timer schedule capture");
            linux_timer_pending_schedule_fd =
                $fopen(linux_timer_pending_schedule_path, "w");
            if (linux_timer_pending_schedule_fd == 0)
                $fatal(1, "cannot open LINUX_TIMER_PENDING_SCHEDULE_PATH=%s",
                       linux_timer_pending_schedule_path);
            $fdisplay(linux_timer_pending_schedule_fd,
                "# cp0-ti-pending-schedule-v1 start_pc=%08h sequence pc",
                linux_timer_pending_schedule_start_pc);
        end
        if ($value$plusargs("LINUX_TIMER_TRACE_PATH=%s", linux_timer_trace_path)) begin
            if (!$value$plusargs("LINUX_TIMER_PENDING_SCHEDULE_START_PC=%h",
                                 linux_timer_pending_schedule_start_pc))
                $fatal(1, "LINUX_TIMER_PENDING_SCHEDULE_START_PC is required with timer edge trace");
            linux_timer_trace_fd = $fopen(linux_timer_trace_path, "w");
            if (linux_timer_trace_fd == 0)
                $fatal(1, "cannot open LINUX_TIMER_TRACE_PATH=%s",
                       linux_timer_trace_path);
            $fdisplay(linux_timer_trace_fd,
                "# cycle sequence event pc count_pre compare_pre cause_pre cnt_eq_cmp_pre compare_write compare_wdata count_post compare_post ti_post cnt_eq_cmp_post intr_req_pre intr_req_post interrupt_accept_pre interrupt_accept_post");
        end
        linux_random_schedule_fd = 0;
        linux_random_schedule_path = {4096{1'b0}};
        linux_random_schedule_start_pc = 32'd0;
        if ($value$plusargs("LINUX_RANDOM_SCHEDULE_PATH=%s",
                            linux_random_schedule_path)) begin
            if (!$value$plusargs("LINUX_RANDOM_SCHEDULE_START_PC=%h",
                                 linux_random_schedule_start_pc))
                $fatal(1, "LINUX_RANDOM_SCHEDULE_START_PC is required with LINUX_RANDOM_SCHEDULE_PATH");
            linux_random_schedule_fd = $fopen(linux_random_schedule_path, "w");
            if (linux_random_schedule_fd == 0)
                $fatal(1, "cannot open LINUX_RANDOM_SCHEDULE_PATH=%s",
                       linux_random_schedule_path);
            $fdisplay(linux_random_schedule_fd,
                      "# cp0-random-schedule-v1 start_pc=%08h sequence kind pc value",
                      linux_random_schedule_start_pc);
        end
        linux_uart_transcript_fd = 0;
        linux_uart_transcript_enabled = 0;
        linux_uart_transcript_path = {1024{1'b0}};
        if ($value$plusargs("LINUX_UART_TRANSCRIPT=%s", linux_uart_transcript_path)) begin
            linux_uart_transcript_fd = $fopen(linux_uart_transcript_path, "w");
            if (linux_uart_transcript_fd != 0)
                linux_uart_transcript_enabled = 1;
            else
                $display("LINUX_UART_TRANSCRIPT_OPEN_FAILED path=%s", linux_uart_transcript_path);
        end
        linux_uart_apb_schedule_fd = 0;
        linux_uart_apb_schedule_path = {1024{1'b0}};
        if ($value$plusargs("LINUX_UART_APB_SCHEDULE_PATH=%s",
                            linux_uart_apb_schedule_path)) begin
            linux_uart_apb_schedule_fd = $fopen(linux_uart_apb_schedule_path, "w");
            if (linux_uart_apb_schedule_fd == 0)
                $fatal(1, "cannot open LINUX_UART_APB_SCHEDULE_PATH=%s",
                       linux_uart_apb_schedule_path);
            $fdisplay(linux_uart_apb_schedule_fd,
                      "# uart-apb-schedule-v1 cycle write address data");
        end
        linux_apb_trace = 0;
        if (!$value$plusargs("LINUX_APB_TRACE=%d", linux_apb_trace)) begin end
        linux_apb_trace_limit = 512;
        if (!$value$plusargs("LINUX_APB_TRACE_LIMIT=%d", linux_apb_trace_limit)) begin end
        linux_apb_trace_count = 0;
        linux_apb_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_APB_TRACE_CYCLE_START=%d", linux_apb_trace_cycle_start)) begin end
        linux_apb_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_APB_TRACE_CYCLE_END=%d", linux_apb_trace_cycle_end)) begin end
        linux_apb_select_trace = 0;
        if (!$value$plusargs("LINUX_APB_SELECT_TRACE=%d", linux_apb_select_trace)) begin end
        linux_apb_select_trace_limit = 512;
        if (!$value$plusargs("LINUX_APB_SELECT_TRACE_LIMIT=%d", linux_apb_select_trace_limit)) begin end
        linux_apb_select_trace_count = 0;
        linux_apb_select_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_APB_SELECT_TRACE_CYCLE_START=%d", linux_apb_select_trace_cycle_start)) begin end
        linux_apb_select_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_APB_SELECT_TRACE_CYCLE_END=%d", linux_apb_select_trace_cycle_end)) begin end
        linux_vic_trace = 0;
        if (!$value$plusargs("LINUX_VIC_TRACE=%d", linux_vic_trace)) begin end
        linux_vic_trace_limit = 256;
        if (!$value$plusargs("LINUX_VIC_TRACE_LIMIT=%d", linux_vic_trace_limit)) begin end
        linux_vic_trace_count = 0;
        linux_vic_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_VIC_TRACE_CYCLE_START=%d", linux_vic_trace_cycle_start)) begin end
        linux_vic_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_VIC_TRACE_CYCLE_END=%d", linux_vic_trace_cycle_end)) begin end
        linux_vic_accept_trace = 0;
        if (!$value$plusargs("LINUX_VIC_ACCEPT_TRACE=%d", linux_vic_accept_trace)) begin end
        linux_vic_accept_trace_limit = 256;
        if (!$value$plusargs("LINUX_VIC_ACCEPT_TRACE_LIMIT=%d", linux_vic_accept_trace_limit)) begin end
        linux_vic_accept_trace_count = 0;
        linux_vic_accept_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_VIC_ACCEPT_TRACE_CYCLE_START=%d", linux_vic_accept_trace_cycle_start)) begin end
        linux_vic_accept_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_VIC_ACCEPT_TRACE_CYCLE_END=%d", linux_vic_accept_trace_cycle_end)) begin end
        linux_vic_prev_raw = 32'd0;
        linux_vic_prev_pending = 32'd0;
        linux_vic_prev_enable = 32'd0;
        linux_vic_prev_active = 32'd0;
        linux_vic_prev_irq = 1'b0;
        linux_vic_prev_vec_id = 8'hff;
        linux_panic_trace = 0;
        if (!$value$plusargs("LINUX_PANIC_TRACE=%d", linux_panic_trace)) begin end
        linux_panic_trace_limit = 32;
        if (!$value$plusargs("LINUX_PANIC_TRACE_LIMIT=%d", linux_panic_trace_limit)) begin end
        linux_panic_trace_count = 0;
        linux_panic_trace_start = 32'h8924_5cbc;
        if (!$value$plusargs("LINUX_PANIC_TRACE_START=%h", linux_panic_trace_start)) begin end
        linux_panic_trace_end = 32'h8924_6010;
        if (!$value$plusargs("LINUX_PANIC_TRACE_END=%h", linux_panic_trace_end)) begin end
        linux_cache_owner_trace = 0;
        if (!$value$plusargs("LINUX_CACHE_OWNER_TRACE=%d", linux_cache_owner_trace)) begin end
        linux_cache_owner_trace_limit = 256;
        if (!$value$plusargs("LINUX_CACHE_OWNER_TRACE_LIMIT=%d", linux_cache_owner_trace_limit)) begin end
        linux_cache_owner_trace_count = 0;
        linux_tlb_trace = 0;
        if (!$value$plusargs("LINUX_TLB_TRACE=%d", linux_tlb_trace)) begin end
        linux_tlb_trace_limit = 256;
        if (!$value$plusargs("LINUX_TLB_TRACE_LIMIT=%d", linux_tlb_trace_limit)) begin end
        linux_tlb_trace_count = 0;
        linux_tlb_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_TLB_TRACE_CYCLE_START=%d", linux_tlb_trace_cycle_start)) begin end
        linux_tlb_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_TLB_TRACE_CYCLE_END=%d", linux_tlb_trace_cycle_end)) begin end
        linux_fault_trace = 0;
        if (!$value$plusargs("LINUX_FAULT_TRACE=%d", linux_fault_trace)) begin end
        linux_fault_trace_limit = 256;
        if (!$value$plusargs("LINUX_FAULT_TRACE_LIMIT=%d", linux_fault_trace_limit)) begin end
        linux_fault_trace_count = 0;
        linux_fault_trace_start = 32'hc000_0000;
        if (!$value$plusargs("LINUX_FAULT_TRACE_START=%h", linux_fault_trace_start)) begin end
        linux_fault_trace_end = 32'hc001_0000;
        if (!$value$plusargs("LINUX_FAULT_TRACE_END=%h", linux_fault_trace_end)) begin end
        linux_fault_trace_cycle_start = 0;
        if (!$value$plusargs("LINUX_FAULT_TRACE_CYCLE_START=%d", linux_fault_trace_cycle_start)) begin end
        linux_fault_trace_cycle_end = 0;
        if (!$value$plusargs("LINUX_FAULT_TRACE_CYCLE_END=%d", linux_fault_trace_cycle_end)) begin end
        linux_vector_line_trace = 0;
        if (!$value$plusargs("LINUX_VECTOR_LINE_TRACE=%d", linux_vector_line_trace)) begin end
        linux_vector_line_trace_limit = 256;
        if (!$value$plusargs("LINUX_VECTOR_LINE_TRACE_LIMIT=%d", linux_vector_line_trace_limit)) begin end
        linux_vector_line_trace_count = 0;
        linux_vector_line = 27'h470410;
        if (!$value$plusargs("LINUX_VECTOR_LINE=%h", linux_vector_line)) begin end
    end
`endif

`ifdef TB_L1_AXI_ERROR_RESET_STRESS
    // Exercise reset while the injected refill is genuinely in flight.  The
    // error model and L1 state both reset, so the restarted firmware must
    // observe the injected fault again and complete precise ErrorEPC recovery.
    initial begin
        wait (rst_n === 1'b1);
        wait (u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mshr_occ != 0);
        $display("L1_AXI_ERROR_RESET: refill in flight, asserting reset");
        #20 rst_n = 1'b0;
        #50 rst_n = 1'b1;
        $display("L1_AXI_ERROR_RESET: reset released");
    end
`endif

`ifdef TB_L1_AXI_ERROR_TWO_RESET_STRESS
    // Exercise reset after both independent L1 MSHRs are allocated.  The
    // cache and DDR model must discard the pre-reset transactions; the
    // restarted firmware then re-issues both faults and recovers precisely.
    initial begin
        wait (rst_n === 1'b1);
        wait (u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mshr_occ >= 2);
        $display("L1_AXI_TWO_ERROR_RESET: two refills in flight mshr=%0d, asserting reset",
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mshr_occ);
        #20 rst_n = 1'b0;
        #50 rst_n = 1'b1;
        $display("L1_AXI_TWO_ERROR_RESET: reset released");
    end
`endif

`ifdef SOC_L2_E2E
    integer l2_e2e_ar_total;
    integer l2_e2e_aw_total;
    integer l2_e2e_w_total;
    integer l2_e2e_b_total;
    integer l2_e2e_ar_target;
    integer l2_e2e_aw_target;
    localparam [31:0] L2_E2E_TARGET_LINE = 32'h00008000;
`endif
    
    wire [31:0] gpio_pins;
`ifdef SOC_UART_EXTERNAL_RX_WAVEFORM
    reg uart_rx = 1'b1;
`else
    wire uart_rx = 1'b1;
`endif
`ifdef SOC_UART_CTS_FLOW_CONTROL
    reg uart_cts_n = 1'b1;
`else
    wire uart_cts_n = 1'b0;
`endif
    wire uart_dsr_n = 1'b0;
    wire uart_dcd_n = 1'b0;
    wire uart_ri_n = 1'b1;
    reg uart_tx_seen_low;
`ifdef SOC_UART_CTS_FLOW_CONTROL
    reg uart_cts_release_seen;
    reg uart_tx_low_before_cts_release;
`endif
    
    // Pull down GPIOs weakly to avoid 'z' in simulation if not driven
    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : gpio_pull
            pullup(gpio_pins[i]);
        end
    endgenerate
    
    mips_soc #(
`ifdef SOC_ENABLE_DUAL_CORE
               .ENABLE_DUAL_CORE(1'b1),
`endif
`ifdef SOC_HARDWARE_WALKER_ENABLE
               .ENABLE_HARDWARE_WALKER(1'b1),
               .HARDWARE_WALKER_PTBR(32'h0000_1000),
`endif
               .ENABLE_UART_PINS(1'b1),
`ifdef SOC_ENABLE_DDR4_STATUS
               .ENABLE_DDR4_STATUS(1'b1)
`else
               .ENABLE_DDR4_STATUS(1'b0)
`endif
`ifdef SOC_DDR4_STATUS_FATAL
               ,.ENABLE_DDR4_STATUS_FATAL(1'b1)
`else
               ,.ENABLE_DDR4_STATUS_FATAL(1'b0)
`endif
    ) u_soc(
        .clk        (clk),
        .rst_n      (rst_n),
        .gpio_pins  (gpio_pins),
        .uart_rx    (uart_rx),
        .uart_tx    (uart_tx),
        .uart_cts_n (uart_cts_n),
        .uart_rts_n (uart_rts_n),
        .uart_dsr_n (uart_dsr_n),
        .uart_dtr_n (uart_dtr_n),
        .uart_dcd_n (uart_dcd_n),
        .uart_ri_n  (uart_ri_n),
        .spi_sclk   (spi_sclk),
        .spi_cs_n   (spi_cs_n),
        .spi_mosi   (spi_mosi),
        .spi_miso   (1'b0),
        .qspi_io    (qspi_io),
        .tck        (tck_r),
        .tms        (tms_r),
        .tdi        (tdi_r),
        .tdo        (tdo)
    );

    wire        legacy_mailbox_valid = legacy_obs_if.mailbox_valid;
    wire [31:0] legacy_mailbox_wdata = legacy_obs_if.mailbox_wdata;
    wire [31:0] legacy_trace_pc = legacy_obs_if.trace_pc;
    wire        legacy_cp0_except_req = legacy_obs_if.cp0_except_req;
    wire [4:0]  legacy_cp0_except_code = legacy_obs_if.cp0_except_code;
    wire        legacy_cp0_intr_req = legacy_obs_if.cp0_intr_req;
    wire        legacy_cp0_exl = legacy_obs_if.cp0_exl;
    wire        legacy_cp0_eret = legacy_obs_if.cp0_eret;
    assign legacy_uart_tx_valid = legacy_obs_if.uart_tx_valid;
    assign legacy_uart_tx_data  = legacy_obs_if.uart_tx_data;
    wire        legacy_core_global_stall = legacy_obs_if.core_global_stall;
    wire [4:0]  legacy_dcache_state = legacy_obs_if.dcache_state;
    wire [4:0]  legacy_dcache_next_state = legacy_obs_if.dcache_next_state;
    wire [31:0] legacy_dcache_req_buf_addr = legacy_obs_if.dcache_req_buf_addr;
    wire        legacy_dcache_req_buf_we = legacy_obs_if.dcache_req_buf_we;
    wire        legacy_dcache_uncacheable = legacy_obs_if.dcache_uncacheable;
    wire        legacy_dcache_awvalid = legacy_obs_if.dcache_awvalid;
    wire        legacy_dcache_wvalid = legacy_obs_if.dcache_wvalid;
    wire        legacy_dcache_bready = legacy_obs_if.dcache_bready;
    
    // Clock Generation
/* obsolete L1 debug block removed from the active testbench
            $display("ROBEX t=%0t pc=%08h code=%0d memex=%b codein=%0d cache=%b/%b op=%b/%b bus=%b/%b adel=%b/%b owner=%b/%b rsp=%b/%h dstate=%0d r=%b/%b/%h b=%b/%b/%h",
                     $time,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc_plus_8 - 8,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_except_code_out,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_except_req_out,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_except_code,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_cache_fault,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_error,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_cache_op_fault_seen,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_op_valid,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_bus_fault,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_bus_error,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_adel_exception,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_ades_exception,
                     `TB_DCACHE_PATH.legacy_sel, `TB_DCACHE_PATH.l1_sel,
                     `TB_DCACHE_PATH.n_rsp_valid, `TB_DCACHE_PATH.n_rsp_id,
                     `TB_DCACHE_PATH.state,
                     `TB_DCACHE_PATH.rready, `TB_DCACHE_PATH.rvalid,
                     `TB_DCACHE_PATH.rresp,
                     `TB_DCACHE_PATH.bready, `TB_DCACHE_PATH.bvalid,
                     `TB_DCACHE_PATH.bresp);
        if (rst_n && u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_req &&
            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_code == 5'h1e)
            $display("CACHEERR t=%0t pc=%08h wbpc=%08h wbcode=%0d wbreq=%b if=%b/%b mem=%b/%b rob=%b rsp=%h err=%b",
                     $time,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_code,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_cache_fault,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_bus_fault,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_cache_fault,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_bus_fault,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_complete_valid,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_resp_id,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_error);
        if (rst_n && `TB_DCACHE_PATH.n_rsp_valid)
            $display("L1RSP t=%0t id=%h err=%b data=%08h cpu_id=%h req=%b/%b addr=%08h pc=%08h bridge=%0d/%08h mline=%08h/%08h",
                     $time, `TB_DCACHE_PATH.n_rsp_id, `TB_DCACHE_PATH.n_rsp_error,
                     `TB_DCACHE_PATH.n_rsp_data,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_id,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                     `TB_DCACHE_PATH.u_bridge.state, `TB_DCACHE_PATH.u_bridge.addr_q,
                     `TB_DCACHE_PATH.u_l1.mline[0], `TB_DCACHE_PATH.u_l1.mline[1]);
        if (rst_n && `TB_DCACHE_PATH.l1_req && `TB_DCACHE_PATH.n_cpu_ready)
            $strobe("L1REQ t=%0t id=%h addr=%08h pc=%08h done/read/en/raw=%b/%b/%b/%b req/ok=%b/%b ready/latch=%b/%b flush/exfl/eff=%b/%b/%b eret/intr=%b/%b",
                     $time,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_id,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_done,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_read,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_enable_nb_load,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_raw,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr_ok,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_ready,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_mem_addr_accepted,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.flush_ex_mem,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.exception_flush,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_req,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.intr_req);
        if (rst_n && l1_trace_count < 80 &&
            ((u_soc.u_impl.u_soc_fabric.s0_awvalid && u_soc.u_impl.u_soc_fabric.s0_awready) ||
             (u_soc.u_impl.u_soc_fabric.s0_wvalid && u_soc.u_impl.u_soc_fabric.s0_wready) ||
             (u_soc.u_impl.u_soc_fabric.s0_bvalid && u_soc.u_impl.u_soc_fabric.s0_bready) ||
             (u_soc.u_impl.u_soc_fabric.s0_arvalid && u_soc.u_impl.u_soc_fabric.s0_arready) ||
             (u_soc.u_impl.u_soc_fabric.s0_rvalid && u_soc.u_impl.u_soc_fabric.s0_rready))) begin
            $display("L1TRACE t=%0t aw=%b/%b/%08h w=%b/%b/%08h/%b b=%b/%b ar=%b/%b/%08h r=%b/%b/%08h/%b l2=%0d owner=%b/%b/%b l1=%b/%b bridge=%0d xwr=%b/%b/%0d/%0d",
                     $time,
                     u_soc.u_impl.u_soc_fabric.s0_awvalid, u_soc.u_impl.u_soc_fabric.s0_awready,
                     u_soc.u_impl.u_soc_fabric.s0_awaddr,
                     u_soc.u_impl.u_soc_fabric.s0_wvalid, u_soc.u_impl.u_soc_fabric.s0_wready,
                     u_soc.u_impl.u_soc_fabric.s0_wdata, u_soc.u_impl.u_soc_fabric.s0_wlast,
                     u_soc.u_impl.u_soc_fabric.s0_bvalid, u_soc.u_impl.u_soc_fabric.s0_bready,
                     u_soc.u_impl.u_soc_fabric.s0_arvalid, u_soc.u_impl.u_soc_fabric.s0_arready,
                     u_soc.u_impl.u_soc_fabric.s0_araddr,
                     u_soc.u_impl.u_soc_fabric.s0_rvalid, u_soc.u_impl.u_soc_fabric.s0_rready,
                     u_soc.u_impl.u_soc_fabric.s0_rdata, u_soc.u_impl.u_soc_fabric.s0_rlast,
                     u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.state,
                     `TB_DCACHE_PATH.legacy_sel, `TB_DCACHE_PATH.l1_sel,
                     `TB_DCACHE_PATH.legacy_aw_seen,
                     `TB_DCACHE_PATH.n_awvalid, `TB_DCACHE_PATH.n_wvalid,
                     `TB_DCACHE_PATH.u_bridge.state,
                     u_soc.u_impl.u_soc_fabric.u_xbar.wr_valid[0],
                     u_soc.u_impl.u_soc_fabric.u_xbar.wr_wdone[0],
                     u_soc.u_impl.u_soc_fabric.u_xbar.wr_wpend[0],
                     u_soc.u_impl.u_soc_fabric.u_xbar.wr_cnt[0]);
            l1_trace_count = l1_trace_count + 1;
        end
    end

`endif

*/
`ifdef TB_L1_NONBLOCKING_DEBUG
    integer l1_debug_count;
    integer l1_debug_limit;
    reg [31:0] l1_debug_target_line;
    always @(posedge clk) begin
        if (rst_n && l1_debug_count < l1_debug_limit &&
                      ((l1_debug_target_line == 32'd0) ||
                       (u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_bridge.addr_q[31:5] == l1_debug_target_line[31:5]) ||
                       (u_soc.u_impl.u_soc_fabric.m1_awaddr[31:5] == l1_debug_target_line[31:5]) ||
                       (u_soc.u_impl.u_soc_fabric.s3_awaddr[31:5] == l1_debug_target_line[31:5]))) begin
            $display("NBDBG t=%0t state=%0d legacy=%b awseen=%b mux_aw=%b/%b/%08h mux_w=%b/%b/%08h/%b mux_b=%b/%b/%b l_aw=%b l_w=%b l_b=%b x_m1_aw=%b/%b/%08h x_m1_w=%b/%b/%08h/%b x_m1_b=%b/%b/%b x_s1_aw=%b/%b/%08h x_s1_w=%b/%b/%08h/%b x_s1_b=%b/%b/%b x_s3_aw=%b/%b/%08h x_s3_w=%b/%b/%08h/%b x_s3_b=%b/%b/%b ddr=%0d aw=%b/%b/%08h/%0h/%0h w=%b/%b/%08h/%h/%b active=%b/%0d/%08h b=%b/%b/%b r=%b/%b/%08h/%h/%b xrd3=%b/%0d/%0d/%0d xrdv=%b/%b/%0d xroute0=%b/%0d wr3=%b/%b/%0d/%0d",
                     $time,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.state,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.legacy_sel,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.legacy_aw_seen,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.awvalid,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.awready,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.awaddr,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.wvalid,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.wready,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.wdata,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.wlast,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.bvalid,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.bready,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.bresp,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l_awvalid,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l_wvalid,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l_bready,
                     u_soc.u_impl.u_soc_fabric.m1_awvalid,
                     u_soc.u_impl.u_soc_fabric.m1_awready,
                     u_soc.u_impl.u_soc_fabric.m1_awaddr,
                     u_soc.u_impl.u_soc_fabric.m1_wvalid,
                     u_soc.u_impl.u_soc_fabric.m1_wready,
                     u_soc.u_impl.u_soc_fabric.m1_wdata,
                     u_soc.u_impl.u_soc_fabric.m1_wlast,
                     u_soc.u_impl.u_soc_fabric.m1_bvalid,
                     u_soc.u_impl.u_soc_fabric.m1_bready,
                     u_soc.u_impl.u_soc_fabric.m1_bresp,
                     u_soc.u_impl.u_soc_fabric.s1_awvalid,
                     u_soc.u_impl.u_soc_fabric.s1_awready,
                     u_soc.u_impl.u_soc_fabric.s1_awaddr,
                     u_soc.u_impl.u_soc_fabric.s1_wvalid,
                     u_soc.u_impl.u_soc_fabric.s1_wready,
                     u_soc.u_impl.u_soc_fabric.s1_wdata,
                     u_soc.u_impl.u_soc_fabric.s1_wlast,
                     u_soc.u_impl.u_soc_fabric.s1_bvalid,
                     u_soc.u_impl.u_soc_fabric.s1_bready,
                     u_soc.u_impl.u_soc_fabric.s1_bresp,
                     u_soc.u_impl.u_soc_fabric.s3_awvalid,
                     u_soc.u_impl.u_soc_fabric.s3_awready,
                     u_soc.u_impl.u_soc_fabric.s3_awaddr,
                     u_soc.u_impl.u_soc_fabric.s3_wvalid,
                     u_soc.u_impl.u_soc_fabric.s3_wready,
                     u_soc.u_impl.u_soc_fabric.s3_wdata,
                     u_soc.u_impl.u_soc_fabric.s3_wlast,
                     u_soc.u_impl.u_soc_fabric.s3_bvalid,
                     u_soc.u_impl.u_soc_fabric.s3_bready,
                     u_soc.u_impl.u_soc_fabric.s3_bresp,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.state,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awvalid,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awready,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awaddr,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awlen,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_awid,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wvalid,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wready,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wdata,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wstrb,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_wlast,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.write_active,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.write_left,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.write_addr,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_bvalid,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_bready,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_bresp,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rvalid,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rready,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rdata,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rid,
                     u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rlast,
                     u_soc.u_impl.u_soc_fabric.u_xbar.rd_valid[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.rd_head[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.rd_tail[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.rd_cnt[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.rd_resp_v[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.rd_resp_mid[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.rd_resp_slot[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.m_rvalid_c[0],
                     u_soc.u_impl.u_soc_fabric.u_xbar.r_sel_s[0],
                     u_soc.u_impl.u_soc_fabric.u_xbar.wr_valid[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.wr_wdone[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.wr_wpend[3],
                     u_soc.u_impl.u_soc_fabric.u_xbar.wr_cnt[3]);
            l1_debug_count = l1_debug_count + 1;
        end
    end

    // soc_smoke's failure counter is a stable diagnostic point in the
    // monolithic firmware image. Capture the first transition together with
    // the visible pipeline PCs; this keeps a broad CPU/L1 regression useful
    // when its UART output is interleaved by the concurrent testbench probes.
    reg [31:0] smoke_failure_diag_prev;
    initial smoke_failure_diag_prev = 32'd0;
    always @(posedge clk) begin
        if (rst_n &&
            u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h22d4/4] !==
            smoke_failure_diag_prev) begin
            $display("L1_SMOKE_FAILURE_TRACE count=%08h if_pc=%08h mem_pc=%08h wb_pc=%08h",
                     u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h22d4/4],
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc);
            smoke_failure_diag_prev <=
                u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h22d4/4];
        end
    end

    initial begin
        l1_debug_count = 0;
        l1_debug_limit = 240;
        l1_debug_target_line = 32'd0;
        if (!$value$plusargs("L1_DEBUG_LIMIT=%d", l1_debug_limit)) begin end
        if (!$value$plusargs("L1_DEBUG_TARGET_LINE=%h", l1_debug_target_line)) begin end
    end

    // Narrow CPU/L1 trace for a single nonblocking request window.  The
    // active-region record shows the handshake visible at the clock edge;
    // the strobe record shows the settled state after NBA updates.  Keeping
    // both views avoids mistaking a response-pop edge for a lost response.
    integer nb_cpu_trace_cycle;
    integer nb_cpu_trace_start;
    integer nb_cpu_trace_end;
    integer nb_cpu_trace_limit;
    integer nb_cpu_trace_count;
    task automatic nb_cpu_trace_dump(input [8*4-1:0] phase);
        begin
            $display("NB_CPU_TRACE phase=%s cycle=%0d ifpc=%08h mempc=%08h inst=%08h done=%b raw=%b req=%b addr_ok=%b data_ok=%b cur_ok=%b reqid=%h respid=%h addr=%08h issue=%b/%08h active=%b alloc=%b/%b/%b/%0d complete=%b/%0d robstall=%b global=%b l1=%b/%b/%b/%b/%h rsp=%b/%0d/%0d hit=%b hitpush=%b rsp_pop=%b",
                     phase, nb_cpu_trace_cycle,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_done,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_raw,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr_ok,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok_current,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_id,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_resp_id,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_mem_issue_valid_q,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_mem_issue_pc_q,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_mem_issue_active,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_valid,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_ready,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_fire,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_tag,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_complete_valid,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_complete_tag,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_stall,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l1_active,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l1_req,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_cpu_ready,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_rsp_valid,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_rsp_id,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_count,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_head,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_tail,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.hit,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.hit_push,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_pop);
            nb_cpu_trace_count = nb_cpu_trace_count + 1;
        end
    endtask
    always @(posedge clk) begin
        if (rst_n && nb_cpu_trace_cycle >= nb_cpu_trace_start &&
            (nb_cpu_trace_end == 0 || nb_cpu_trace_cycle <= nb_cpu_trace_end) &&
            nb_cpu_trace_count < nb_cpu_trace_limit) begin
            nb_cpu_trace_dump("PRE");
            $strobe("NB_CPU_TRACE phase=POST cycle=%0d ifpc=%08h mempc=%08h inst=%08h done=%b raw=%b req=%b addr_ok=%b data_ok=%b cur_ok=%b reqid=%h respid=%h addr=%08h issue=%b/%08h active=%b alloc=%b/%b/%b/%0d complete=%b/%0d robstall=%b global=%b l1=%b/%b/%b/%b/%h rsp=%b/%0d/%0d hit=%b hitpush=%b rsp_pop=%b",
                     nb_cpu_trace_cycle,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_done,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_raw,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr_ok,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok_current,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_id,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_resp_id,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_mem_issue_valid_q,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_mem_issue_pc_q,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_mem_issue_active,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_valid,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_ready,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_fire,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_tag,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_complete_valid,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_complete_tag,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_stall,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l1_active,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l1_req,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_ready,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_rsp_valid,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_rsp_id,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_count,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_head,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_tail,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.hit,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.hit_push,
                     u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_pop);
        end
        if (rst_n)
            nb_cpu_trace_cycle = nb_cpu_trace_cycle + 1;
    end
    initial begin
        nb_cpu_trace_cycle = 0;
        nb_cpu_trace_start = 0;
        nb_cpu_trace_end = 0;
        nb_cpu_trace_limit = 0;
        nb_cpu_trace_count = 0;
        if (!$value$plusargs("NB_CPU_TRACE_START=%d", nb_cpu_trace_start)) begin end
        if (!$value$plusargs("NB_CPU_TRACE_END=%d", nb_cpu_trace_end)) begin end
        if (!$value$plusargs("NB_CPU_TRACE_LIMIT=%d", nb_cpu_trace_limit)) begin end
    end
`endif
    initial begin
        clk = 0;
`ifdef SOC_FAST_SIM
        // Keep the cycle sequence identical while making long Linux replays
        // practical for bounded diagnostics. The default clock remains 10 ns.
        forever #5 clk = ~clk;
`else
        forever #5 clk = ~clk;
`endif
    end
    
    // Test Sequence
    initial begin
        rst_n = 0;
        cp0_interrupt_count = 0;
        cp0_syscall_count = 0;
        cp0_ri_count = 0;
        cp0_adel_count = 0;
        cp0_cacheerr_count = 0;
        cp0_eret_count = 0;
        irq_wb_delay_ex_count = 0;
        irq_wb_delay_id_count = 0;
        irq_unowned_bd_count = 0;
        irq_delay_bubble_mode = 0;
        irq_delay_bubble_remaining = 0;
        irq_delay_bubble_started = 0;
        irq_delay_force_active = 0;
        if (!$value$plusargs("IRQ_DELAY_BUBBLE_MODE=%d", irq_delay_bubble_mode)) begin end
        dual_core_ipi_count = 0;
        dual_core_reverse_ipi_count = 0;
        dual_core_reset_count = 0;
        dual_core_exception_count = 0;
`ifdef TB_MMU_HW_WALKER_AD
        hw_ad_aw_count = 0;
        hw_ad_w_count = 0;
        hw_ad_delayed_w_count = 0;
        hw_ad_reset_seen = 0;
        hw_ad_write_error_seen = 0;
        hw_ad_downstream_error_seen = 0;
        hw_ad_aw_pending = 1'b0;
        hw_ad_aw_time = 0;
`endif
`ifdef TB_L1_MAINTENANCE
        l1_maintenance_count = 0;
        l1_maintenance_refill_count = 0;
        l1_maintenance_waiting_refill = 1'b0;
`endif
`ifdef DMA_EVENT_TRACE
        dma_event_fd = 0;
        dma_event_path = "dma_rtl_events.jsonl";
        dma_done_seen = 0;
        dma_err_seen = 0;
        dma_busy_seen = 0;
        dma_irq_seen = 0;
        if (!$value$plusargs("DMA_EVENT_TRACE=%s", dma_event_path)) begin end
        dma_event_fd = $fopen(dma_event_path, "w");
`endif
        uart_tx_seen_low = 1'b0;
`ifdef SOC_UART_CTS_FLOW_CONTROL
        uart_cts_release_seen = 1'b0;
        uart_tx_low_before_cts_release = 1'b0;
`endif

        // Initialize memory with an explicit firmware artifact before reset release.
        firmware_hex = "firmware.hex";
        if ($value$plusargs("FW_HEX=%s", firmware_hex)) begin
            $display("tb_mips_soc: loading firmware from %0s", firmware_hex);
        end else begin
            $display("tb_mips_soc: loading default firmware.hex");
        end
        u_soc.preload_sram_hex(firmware_hex);

`ifdef TB_LINUX_BOOT
        ddr_hex = "";
        if ($value$plusargs("DDR_HEX=%s", ddr_hex)) begin
            $display("tb_mips_soc: loading DDR image from %0s", ddr_hex);
            u_soc.u_impl.u_memory_subsystem.preload_ddr_hex(ddr_hex);
        end else begin
            $display("tb_mips_soc: ERROR: TB_LINUX_BOOT requires +DDR_HEX");
            $finish;
        end
`endif

        // Wait a few cycles
        #25;
        rst_n = 1;
        
        // We need to wait enough cycles for instruction fetch, cache miss, uncacheable writes
    end

    // Directed coverage stimulus for the two recovery terms that are only
    // reachable when a branch delay slot is held behind an ID/EX bubble.  The
    // stimulus is inert unless the caller supplies IRQ_DELAY_BUBBLE_MODE:
    // mode 1 inserts one ID hazard (WB branch + EX slot), mode 2 inserts two
    // hazards (WB branch + ID slot).  The interrupt is forced only after the
    // requested stage adjacency is visible, so the recovery predicate and the
    // CP0 EPC/BD path are exercised by the actual pipeline signals.
    always @(negedge clk or negedge rst_n) begin
        if (!rst_n) begin
            irq_delay_bubble_remaining = 0;
            irq_delay_bubble_started = 0;
            irq_delay_force_active = 0;
            release u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_id;
            release u_soc.u_impl.u_core_subsystem.u_core.u_cpu.intr_req;
        end else if (irq_delay_bubble_mode != 0) begin
            if (irq_delay_force_active != 0) begin
                release u_soc.u_impl.u_core_subsystem.u_core.u_cpu.intr_req;
                irq_delay_force_active = 0;
            end
            release u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_id;

            if (irq_delay_bubble_remaining > 0) begin
                force u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_id = 1'b1;
                irq_delay_bubble_remaining = irq_delay_bubble_remaining - 1;
            end else if (!irq_delay_bubble_started &&
                         !u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall &&
                         !u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_if &&
                         !u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_mem &&
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_flush_valid &&
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_flush_valid &&
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_is_control_transfer &&
                         (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc ==
                          (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc + 32'd4))) begin
                irq_delay_bubble_started = 1;
                // The current edge is the first held cycle. The remaining
                // count therefore adds one more cycle only for WB-to-ID.
                irq_delay_bubble_remaining = (irq_delay_bubble_mode == 2) ? 1 : 0;
                force u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_id = 1'b1;
                $display("CPU_DELAY_SLOT_BUBBLE_INJECT mode=%0d branch_pc=%08h slot_pc=%08h",
                         irq_delay_bubble_mode,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc);
            end

            if ((irq_delay_bubble_mode == 1 &&
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc_plus_8 != 32'd0 &&
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_flush_valid &&
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_control_transfer &&
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc ==
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc + 32'd4))) ||
                (irq_delay_bubble_mode == 2 &&
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc_plus_8 != 32'd0 &&
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_flush_valid &&
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_control_transfer &&
                 (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc ==
                  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc + 32'd4)))) begin
                force u_soc.u_impl.u_core_subsystem.u_core.u_cpu.intr_req = 1'b1;
                irq_delay_force_active = 1;
                $display("CPU_DELAY_SLOT_INTERRUPT_INJECT mode=%0d wb_pc=%08h ex_pc=%08h id_pc=%08h",
                         irq_delay_bubble_mode,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc);
            end
        end
    end

`ifdef DMA_EVENT_TRACE
    // Architectural DMA event monitor.  Poll-cycle differences are omitted;
    // state transitions and programmed transfer semantics remain strict.
    always @(posedge clk) begin : dma_event_monitor
        integer di;
        reg [31:0] dstatus;
        if (rst_n === 1'b1) begin
            for (di = 0; di < 4; di = di + 1) begin
                if (u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.done_r[di] &&
                    !dma_done_seen[di] && !dma_busy_seen[di])
                    $fwrite(dma_event_fd, "{\"event\":\"START\",\"ch\":%0d,\"src\":\"%08x\",\"dst\":\"%08x\",\"len\":%0d,\"sg\":%0d}\n", di, u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.src_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.dst_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.len_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.sg_mode_r[di]);
                if (u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.busy_r[di] && !dma_busy_seen[di])
                    $fwrite(dma_event_fd, "{\"event\":\"START\",\"ch\":%0d,\"src\":\"%08x\",\"dst\":\"%08x\",\"len\":%0d,\"sg\":%0d}\n", di, u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.src_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.dst_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.len_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.sg_mode_r[di]);
                if (u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.done_r[di] && !dma_done_seen[di])
                    $fwrite(dma_event_fd, "{\"event\":\"DONE\",\"ch\":%0d,\"err\":%0d,\"code\":%0d,\"src\":\"%08x\",\"dst\":\"%08x\",\"len\":%0d,\"sg\":%0d}\n", di, u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.err_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.err_code_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.src_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.dst_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.len_r[di], u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.sg_mode_r[di]);
                if (!u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.done_r[di] && dma_done_seen[di])
                    $fwrite(dma_event_fd, "{\"event\":\"W1C\",\"ch\":%0d}\n", di);
                if (u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.ch_int[di] && !dma_irq_seen[di])
                    $fwrite(dma_event_fd, "{\"event\":\"IRQ\",\"ch\":%0d,\"level\":1}\n", di);
                if (!u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.ch_int[di] && dma_irq_seen[di])
                    $fwrite(dma_event_fd, "{\"event\":\"IRQ\",\"ch\":%0d,\"level\":0}\n", di);
                dma_busy_seen[di] = u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.busy_r[di];
                dma_done_seen[di] = u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.done_r[di];
                dma_err_seen[di] = u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.err_r[di];
                dma_irq_seen[di] = u_soc.u_impl.u_peripheral_subsystem.u_apb_dma.ch_int[di];
            end
            $fflush(dma_event_fd);
        end
    end
`endif

`ifdef SOC_ENABLE_DUAL_CORE
`ifdef SOC_COHERENCY_FW_STRESS
    reg coh_llsc_peer_pass_seen;

    initial begin
        coh_llsc_peer_pass_seen = 1'b0;
    end

    // The two firmware cores share the UART, so character-level markers can
    // interleave. Publish the LL/SC result from the testbench only after the
    // mailbox and final memory value prove that core 1's peer store completed,
    // core 0's SC failed, and no firmware failure code was reported.
    always @(posedge clk) begin
        if (rst_n === 1'b1 && !coh_llsc_peer_pass_seen &&
            u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2134/4] == 32'h1 &&
            u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2138/4] == 32'h1 &&
            u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2118/4] == 32'h0 &&
            u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2000/4] == 32'h87654321) begin
            coh_llsc_peer_pass_seen = 1'b1;
            $display("COH_STRESS_LLSC_PEER_PASS peer_store=87654321 sc_suppressed=1");
        end
    end
`endif

    initial begin
        wait (rst_n === 1'b1);

`ifdef SOC_COHERENCY_FW_STRESS
        $display("COH_STRESS_CPUNUM core0=%0d core1=%0d",
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.CPUNUM,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.CPUNUM);
`endif
        repeat (100) @(posedge clk);
        if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.ebase_out[9:0] !== 10'd0 ||
            u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.ebase_out[9:0] !== 10'd1) begin
            $display("REGRESSION_TEST_FAILED dual-core EBase.CPUNum mismatch core0=%0d core1=%0d",
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.ebase_out[9:0],
                     u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.ebase_out[9:0]);
            $finish;
        end
        $display("DUAL_CORE_EBASE_CPUNUM core0=%0d core1=%0d",
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.ebase_out[9:0],
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.ebase_out[9:0]);
        if (^u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc === 1'bx) begin
            $display("REGRESSION_TEST_FAILED dual-core core1 PC is unknown");
            $finish;
        end
        $display("DUAL_CORE_CORE1_ACTIVE pc=%08h", u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc);
    end

    // Dual-core SMP retire trace capture (Core 0 + Core 1 simultaneous JSONL)
    integer dc_trace_fd0;
    integer dc_trace_fd1;
    longint unsigned dc_cycle_cnt;
    longint unsigned dc_seq0;
    longint unsigned dc_seq1;
    string dc_trace_path0;
    string dc_trace_path1;

    initial begin
        dc_trace_fd0 = 0;
        dc_trace_fd1 = 0;
        dc_cycle_cnt = 0;
        dc_seq0 = 0;
        dc_seq1 = 0;
        if ($value$plusargs("DUAL_CORE_TRACE_C0=%s", dc_trace_path0)) begin
            dc_trace_fd0 = $fopen(dc_trace_path0, "w");
        end
        if ($value$plusargs("DUAL_CORE_TRACE_C1=%s", dc_trace_path1)) begin
            dc_trace_fd1 = $fopen(dc_trace_path1, "w");
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            dc_cycle_cnt <= 0;
            dc_seq0      <= 0;
            dc_seq1      <= 0;
        end else begin
            dc_cycle_cnt <= dc_cycle_cnt + 1;
            if (dc_trace_fd0 != 0 &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_valid === 1'b1) begin
                logic c0_we;
                logic [4:0] c0_rd;
                logic [31:0] c0_wd;
                logic c0_mr, c0_mw;
                logic [31:0] c0_ma, c0_mv;
                c0_we = (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write === 1'b1) &&
                        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_commit_valid === 1'b1) &&
                        !((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req === 1'b1) &&
                          (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid === 1'b1)) &&
                        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr != 5'd0);
                c0_rd = c0_we ? u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr : 5'd0;
                c0_wd = c0_we ? u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata : 32'd0;
                c0_mr = (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_mem_read_trace === 1'b1);
                c0_mw = (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_mem_write_trace === 1'b1);
                c0_ma = u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ex_out;
                c0_mv = c0_mw ? u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_val_rt :
                                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rdata_selected;
                $fwrite(dc_trace_fd0,
                        "{\"cpu\":0,\"seq\":%0d,\"cycle\":%0d,\"pc\":\"%08h\",\"instr\":\"%08h\",\"rd\":%0d,\"wdata\":\"%08h\",\"mr\":%0d,\"mw\":%0d,\"ma\":\"%08h\",\"mv\":\"%08h\"}\n",
                        dc_seq0, dc_cycle_cnt,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                        u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst,
                        c0_rd, c0_wd, c0_mr, c0_mw, c0_ma, c0_mv);
                dc_seq0 <= dc_seq0 + 1;
            end
            if (dc_trace_fd1 != 0 &&
                u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_valid === 1'b1) begin
                logic c1_we;
                logic [4:0] c1_rd;
                logic [31:0] c1_wd;
                logic c1_mr, c1_mw;
                logic [31:0] c1_ma, c1_mv;
                c1_we = (u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_reg_write === 1'b1) &&
                        (u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_commit_valid === 1'b1) &&
                        !((u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_except_req === 1'b1) &&
                          (u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_arch_valid === 1'b1)) &&
                        (u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_waddr != 5'd0);
                c1_rd = c1_we ? u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_waddr : 5'd0;
                c1_wd = c1_we ? u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_wdata : 32'd0;
                c1_mr = (u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_mem_read_trace === 1'b1);
                c1_mw = (u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_mem_write_trace === 1'b1);
                c1_ma = u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_ex_out;
                c1_mv = c1_mw ? u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_val_rt :
                                u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_rdata_selected;
                $fwrite(dc_trace_fd1,
                        "{\"cpu\":1,\"seq\":%0d,\"cycle\":%0d,\"pc\":\"%08h\",\"instr\":\"%08h\",\"rd\":%0d,\"wdata\":\"%08h\",\"mr\":%0d,\"mw\":%0d,\"ma\":\"%08h\",\"mv\":\"%08h\"}\n",
                        dc_seq1, dc_cycle_cnt,
                        u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_pc,
                        u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_inst,
                        c1_rd, c1_wd, c1_mr, c1_mw, c1_ma, c1_mv);
                dc_seq1 <= dc_seq1 + 1;
            end
        end
    end

    final begin
        if (dc_trace_fd0 != 0) $fclose(dc_trace_fd0);
        if (dc_trace_fd1 != 0) $fclose(dc_trace_fd1);
    end

`ifndef SOC_COHERENCY_LL_SC
`ifndef SOC_COHERENCY_FW_STRESS
`ifndef SOC_L2_E2E
`ifndef TB_DUAL_CORE_MMU_SHOOTDOWN
`ifndef SOC_GATEWAY_PERIPHS_ENABLE
    initial begin
        wait (rst_n === 1'b1);
        repeat (200) @(posedge clk);
        @(negedge clk);
        force u_soc.u_impl.core1_sim_exception_req = 1'b1;
        @(negedge clk);
        release u_soc.u_impl.core1_sim_exception_req;
        $display("DUAL_CORE_CORE1_EXCEPTION_INJECTED code=0A");
    end
`endif
`endif
`endif

`endif

`endif

`endif

`ifdef SOC_COHERENCY_LL_SC
    reg llsc_coherency_injected;
    reg llsc_coherency_observed;
    integer ll_valid_rise_count;

    initial begin
        force u_soc.u_impl.core1_reset_req = 1'b1;
        llsc_coherency_injected = 0;
        llsc_coherency_observed = 0;
        ll_valid_rise_count = 0;

        wait (rst_n === 1'b1);

        // The firmware creates reservations for the normal success case,
        // ordinary-store invalidation, exception-boundary invalidation, and
        // finally this peer-notification case.  Inject only after the fifth
        // rise so the notification applies to the intended reservation.
        while (ll_valid_rise_count < 5) begin
            @(posedge u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ll_reservation_valid);
            ll_valid_rise_count = ll_valid_rise_count + 1;
            $display("tb_mips_soc: Observed LL reservation rise #%0d at time=%0t", ll_valid_rise_count, $time);
        end

        repeat (5) @(posedge clk);
        @(negedge clk);
        $display("tb_mips_soc: Injecting peer store notification for address 0xA0002000");
        force u_soc.u_impl.core1_coh_store_valid = 1'b1;
        force u_soc.u_impl.core1_coh_store_addr = 32'ha0002000;
        llsc_coherency_injected = 1;
        $display("LLSC_COHERENCY_PEER_NOTIF_INJECTED addr=A0002000");

        @(negedge clk);
        release u_soc.u_impl.core1_coh_store_valid;
        release u_soc.u_impl.core1_coh_store_addr;

        @(posedge clk);
        #1;
        if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ll_reservation_valid === 1'b0) begin
            llsc_coherency_observed = 1;
            $display("tb_mips_soc: Observed core-0 reservation cleared by peer notification");
        end else begin
            $display("REGRESSION_TEST_FAILED core-0 reservation was not cleared by peer notification");
            $finish;
        end
    end
`endif

    initial begin
        soc_timeout_ns = 5200000;
        if (!$value$plusargs("SOC_TIMEOUT_NS=%d", soc_timeout_ns)) begin end
`ifdef SOC_COHERENCY_FW_STRESS
        #20000000;
`elsif SOC_L2_CPU_GATE
        #20000000;
`elsif TB_LINUX_BOOT
        // Linux boot is intentionally a long-running opt-in integration
        // test. The runner supplies a cycle-derived bound so a bounded
        // userspace gate can finish cleanly instead of relying on SIGTERM
        // from the host timeout.
        linux_timeout_cycles = 0;
        if (!$value$plusargs("LINUX_TIMEOUT_CYCLES=%d", linux_timeout_cycles)) begin end
        linux_timeout_ns = 2000000000;
        if (!$value$plusargs("LINUX_TIMEOUT_NS=%d", linux_timeout_ns)) begin end
        if (linux_timeout_cycles > 0)
            repeat (linux_timeout_cycles) @(posedge clk);
        else
            #linux_timeout_ns;
        $display("LINUX_SIMULATION_BOUND_REACHED time=%0t", $time);
        // The bound is derived from a cycle limit and can coincide with a
        // request edge. Give accepted cache/AXI traffic a small NBA and
        // response window before taking the diagnostic snapshot; otherwise a
        // valid final-cycle request is reported as a lost transaction.
        linux_timeout_grace_cycles = 2;
        if (!$value$plusargs("LINUX_TIMEOUT_GRACE_CYCLES=%d",
                            linux_timeout_grace_cycles)) begin end
        if (linux_timeout_grace_cycles > 0) begin
            $display("LINUX_SIMULATION_GRACE_BEGIN cycles=%0d",
                     linux_timeout_grace_cycles);
            repeat (linux_timeout_grace_cycles) @(posedge clk);
            #1;
            $display("LINUX_SIMULATION_GRACE_EXPIRED cycles=%0d time=%0t",
                     linux_timeout_grace_cycles, $time);
        end
`else
        #soc_timeout_ns;
`endif
`ifdef SOC_COHERENCY_FW_STRESS
        $display("COH_STRESS_TIMEOUT core0_pc=%08h core1_pc=%08h c0_req=%b/%b/%08h c1_exc=%b/%0d c1_epc=%08h c1_req=%b/%b/%08h c1_wdata=%08h c1_be=%h rd=%b/%b/%08h/%b/%b owner=%b seen0=%08h seen1=%08h start=%08h ready=%08h command=%08h ack_word=%08h ack_part=%08h done=%08h fail=%08h",
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.except_req,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.except_code,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_epc,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.data_req,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.data_we,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.data_addr,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.data_wdata,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.data_be,
                 u_soc.u_impl.fx_arvalid, u_soc.u_impl.fx_arready,
                 u_soc.u_impl.fx_araddr, u_soc.u_impl.fx_rvalid,
                 u_soc.u_impl.fx_rready,
                 u_soc.u_impl.g_dual_core.u_core1.rd_owner,
                 u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2120/4],
                 u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2124/4],
                 u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2100/4],
                 u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2104/4],
                 u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2108/4],
                 u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h210c/4],
                 u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2110/4],
                 u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2114/4],
                 u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2118/4]);
`endif
        $display("\n==================================================");
`ifdef TB_LINUX_BOOT
        $display("SoC Linux bounded-end diagnostic");
`ifdef TB_LINUX_BOOT_TRACE
        // This compact record classifies the bounded stop before the larger
        // cache dump below is inspected. A future timer event is a legal sleep
        // interval and must not be reported as a CPU deadlock.
        if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state) begin
            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.timer_ip_active ||
                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count ==
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare))
                $display("LINUX_BOUNDED_END_STATE classification=WAIT_TIMER_PENDING");
            else
                $display("LINUX_BOUNDED_END_STATE classification=WAIT_FUTURE_TIMER");
        end else if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_req)
            $display("LINUX_BOUNDED_END_STATE classification=EXCEPTION_PENDING");
        else if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req &&
                 !u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok)
            $display("LINUX_BOUNDED_END_STATE classification=DATA_TRANSACTION_WAIT");
        else
            $display("LINUX_BOUNDED_END_STATE classification=ACTIVE_OR_IDLE");
        $display("LINUX_BOUNDED_END_STATE cycle=%0d pc=%08h wbpc=%08h wait=%b resume=%08h count=%08h compare=%08h delta=%08h timer_ip=%b interrupt_accept=%b status=%08h cause=%08h epc=%08h badv=%08h sp=%08h gp=%08h ra=%08h",
                 linux_trace_cycle,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_state,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wait_resume_pc,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_compare -
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_count,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.timer_ip_active,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_badvaddr,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[29],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_id_stage.u_mips_regfile.regs[31]);
`ifdef SOC_ENABLE_DUAL_CORE
        $display("LINUX_BOUNDED_END_CORE1 cycle=%0d pc=%08h wbpc=%08h wait=%b status=%08h cause=%08h epc=%08h badv=%08h sp=%08h gp=%08h ra=%08h",
                 linux_trace_cycle,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wb_pc,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.wait_state,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_status,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_cause,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_epc,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_badvaddr,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_id_stage.u_mips_regfile.regs[29],
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_id_stage.u_mips_regfile.regs[28],
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_id_stage.u_mips_regfile.regs[31]);
`endif
        $display("LINUX_BOUNDED_END_UART ier=%02h iir=%02h fcr=%02h lcr=%02h mcr=%02h lsr=%02h msr=%02h scr=%02h dll=%02h dlm=%02h tx=%b rx_empty=%b tx_irq=%b rx_irq=%b",
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.ier_r,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.iir,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.fcr_r,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.lcr_r,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.mcr_r,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.lsr,
                 {~u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.dcd_n_int,
                  ~u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.ri_n_int,
                  ~u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.dsr_n_int,
                  ~u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.cts_n_int,
                  u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.d_dcd,
                  u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.d_ri,
                  u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.d_dsr,
                  u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.d_cts},
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.scr_r,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.dll_r,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.dlm_r,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.tx_line,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.rx_empty,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.tx_irq,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.rx_irq);
        $display("LINUX_BOUNDED_END_VIC raw=%08h pending=%08h enable=%08h active=%08h irq=%b vec_id=%02h vec_prio=%1h source1_raw=%b source1_pending=%b source1_enable=%b source1_active=%b uart_irq=%b uart_rx_irq=%b uart_tx_irq=%b",
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.raw,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.pending,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.enable_r,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.active_r,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.irq,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.vec_id,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.vec_prio,
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.raw[1],
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.pending[1],
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.enable_r[1],
                 u_soc.u_impl.u_peripheral_subsystem.u_apb_pic.active_r[1],
                 u_soc.u_impl.u_peripheral_subsystem.uart_16550_irq,
                 u_soc.u_impl.u_peripheral_subsystem.uart_16550_rx_irq,
                 u_soc.u_impl.u_peripheral_subsystem.uart_16550_tx_irq);
`endif
`else
        $display("SoC Simulation Timeout");
`endif
`ifdef TB_L1_NONBLOCKING
`ifdef TB_LINUX_BOOT
        $display("L1 bounded-end state pc=%08h mem_vaddr=%08h data_req=%b data_we=%b data_ok=%b addr_ok=%b cause=%08h epc=%08h badv=%08h status=%08h dcache_state=%0d next=%0d req_buf=%08h/%b unc=%b legacy=%b l1=%b l_aw=%b/%b l_w=%b/%b out_w=%b/%b out_b=%b/%b bridge=%0d mshr=%0d wb=%0d rob=%0d/%0d/%0d v=%b%b%b%b r=%b%b%b%b headpc=%08h inst=%08h mr=%b mw=%b",
`else
        $display("L1 timeout pc=%08h mem_vaddr=%08h data_req=%b data_we=%b data_ok=%b addr_ok=%b cause=%08h epc=%08h badv=%08h status=%08h dcache_state=%0d next=%0d req_buf=%08h/%b unc=%b legacy=%b l1=%b l_aw=%b/%b l_w=%b/%b out_w=%b/%b out_b=%b/%b bridge=%0d mshr=%0d wb=%0d rob=%0d/%0d/%0d v=%b%b%b%b r=%b%b%b%b headpc=%08h inst=%08h mr=%b mw=%b",
`endif
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr_ok,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_badvaddr,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                 `TB_DCACHE_PATH.state, `TB_DCACHE_PATH.next_state,
                 `TB_DCACHE_PATH.req_buf_addr, `TB_DCACHE_PATH.req_buf_we,
                 `TB_DCACHE_PATH.uncacheable,
                 `TB_DCACHE_PATH.legacy_sel, `TB_DCACHE_PATH.l1_sel,
                 `TB_DCACHE_PATH.l_awvalid, `TB_DCACHE_PATH.awready,
                 `TB_DCACHE_PATH.l_wvalid, `TB_DCACHE_PATH.wready,
                 `TB_DCACHE_PATH.wvalid, `TB_DCACHE_PATH.wready,
                 `TB_DCACHE_PATH.bvalid, `TB_DCACHE_PATH.bready,
                 `TB_DCACHE_PATH.u_bridge.state,
                 `TB_DCACHE_PATH.u_l1.mshr_occupancy,
                 `TB_DCACHE_PATH.u_l1.wb_occupancy,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.head,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.tail,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.count,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.valid[3],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.valid[2],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.valid[1],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.valid[0],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.ready[3],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.ready[2],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.ready[1],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.ready[0],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.slot[
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.head][167:136],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.slot[
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.head][135:104],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.slot[
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.head][71],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.slot[
                   u_soc.u_impl.u_core_subsystem.u_core.u_cpu.g_fifo_rob.u_mips_rob.head][70]);
        $display("NB_TIMEOUT_DDR state=%0d read_active=%b read_left=%0d read_addr=%08h",
                 u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.state,
                 u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_active,
                 u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_left,
                 u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.read_addr);
        $display("NB_TIMEOUT_R valid=%b ready=%b rid=%h last=%b resp=%b xvalid=%b head=%0d tail=%0d cnt=%0d",
                 u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rvalid,
                 u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rready,
                 u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rid,
                 u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rlast,
                 u_soc.u_impl.u_memory_subsystem.u_axi_ddr4_controller.s_rresp,
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_valid[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_head[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_tail[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_cnt[3]);
        $display("NB_TIMEOUT_RID rid0=%h rid1=%h rid2=%h rid3=%h resp=%b mid=%0d slot=%0d",
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_rid[3][0],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_rid[3][1],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_rid[3][2],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_rid[3][3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_resp_v[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_resp_mid[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_resp_slot[3]);
        $display("NB_TIMEOUT_M0 valid=%b ready=%b rid=%h last=%b arvalid=%b",
                 u_soc.u_impl.u_soc_fabric.m0_rvalid,
                 u_soc.u_impl.u_soc_fabric.m0_rready,
                 u_soc.u_impl.u_soc_fabric.m0_rid,
                 u_soc.u_impl.u_soc_fabric.m0_rlast,
                 u_soc.u_impl.u_soc_fabric.m0_arvalid);
        $display("NB_TIMEOUT_M1 valid=%b ready=%b rid=%h last=%b arvalid=%b",
                 u_soc.u_impl.u_soc_fabric.m1_rvalid,
                 u_soc.u_impl.u_soc_fabric.m1_rready,
                 u_soc.u_impl.u_soc_fabric.m1_rid,
                 u_soc.u_impl.u_soc_fabric.m1_rlast,
                 u_soc.u_impl.u_soc_fabric.m1_arvalid);
        $display("NB_TIMEOUT_W valid=%b done=%b head=%0d wptr=%0d tail=%0d cnt=%0d wpend=%0d",
                 u_soc.u_impl.u_soc_fabric.u_xbar.wr_valid[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.wr_wdone[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.wr_head[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.wr_wptr[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.wr_tail[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.wr_cnt[3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.wr_wpend[3]);
        $display("NB_TIMEOUT_WPORT s3_aw=%b/%b s3_w=%b/%b/%b s3_b=%b/%b/%b m1_aw=%b/%b m1_w=%b/%b/%b m1_b=%b/%b/%b",
                 u_soc.u_impl.u_soc_fabric.s3_awvalid,
                 u_soc.u_impl.u_soc_fabric.s3_awready,
                 u_soc.u_impl.u_soc_fabric.s3_wvalid,
                 u_soc.u_impl.u_soc_fabric.s3_wready,
                 u_soc.u_impl.u_soc_fabric.s3_wlast,
                 u_soc.u_impl.u_soc_fabric.s3_bvalid,
                 u_soc.u_impl.u_soc_fabric.s3_bready,
                 u_soc.u_impl.u_soc_fabric.s3_bresp,
                 u_soc.u_impl.u_soc_fabric.m1_awvalid,
                 u_soc.u_impl.u_soc_fabric.m1_awready,
                 u_soc.u_impl.u_soc_fabric.m1_wvalid,
                 u_soc.u_impl.u_soc_fabric.m1_wready,
                 u_soc.u_impl.u_soc_fabric.m1_wlast,
                 u_soc.u_impl.u_soc_fabric.m1_bvalid,
                 u_soc.u_impl.u_soc_fabric.m1_bready,
                 u_soc.u_impl.u_soc_fabric.m1_bresp);
        $display("NB_TIMEOUT_ADAPTER l1_active=%b l1_req=%b l1_path=%b legacy_sel=%b legacy_req=%b legacy_can=%b n_ready=%b n_rsp=%b n_mem=%b/%b/%08h/%b",
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l1_active,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l1_req,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.l1_path_request,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.legacy_sel,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.legacy_data_req,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.legacy_can_start,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_cpu_ready,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_rsp_valid,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mem_req_valid,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mem_req_we,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mem_req_addr,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.n_mem_req_ready);
        $display("NB_TIMEOUT_CACHE rsp_count=%0d wb_count=%0d maint=%b snoop=%b/%b hit=%b free=%b merge=%b mvalid=%b/%b issued=%b/%b m0=%08h m1=%08h",
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_count,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.wb_count,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.maint_active,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.snoop_pending,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.coh_snoop_valid,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.hit,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.free_mshr,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.merge_mshr,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mvalid[0],
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mvalid[1],
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.miss_issued[0],
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.miss_issued[1],
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mline[0],
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.mline[1]);
        $display("NB_TIMEOUT_HANDSHAKE cpu_valid=%b cpu_ready=%b cpu_we=%b cpu_id=%h cpu_addr=%08h hit_push=%b rsp_pop=%b push_count=%0d rsp_head=%0d rsp_tail=%0d fifo_id=%h fifo_data=%08h",
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_valid,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_ready,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_we,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_id,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.cpu_addr,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.hit_push,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_pop,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.response_push_count,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_head,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_tail,
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_fifo_id[
                   u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_head],
                 u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_fifo_data[
                   u_soc.u_impl.u_core_subsystem.u_core.g_l1_nonblocking.u_dcache.u_l1.rsp_head]);
        $display("NB_TIMEOUT_CPU data_req_raw=%b data_req=%b addr_ok=%b data_ok=%b ok_current=%b req_id=%h resp_id=%h addr=%08h mem_inst=%08h mem_pc8=%08h mem_done=%b nb_enable=%b issue_q=%b issue_active=%b alloc=%b/%b/%b tag=%0d complete=%b/%0d rob_stall=%b global=%b flush=%b exc_flush=%b wb=%b wb_exc=%b wb_eret=%b wb_arch=%b intr=%b if_fault=%b d_fault=%b",
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_raw,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr_ok,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok_current,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req_id,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_resp_id,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_addr,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc_plus_8,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_done,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_enable_nb_load,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_mem_issue_valid_q,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_mem_issue_active,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_valid,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_ready,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_fire,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_tag,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_complete_valid,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_complete_tag,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_stall,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.flush_mem_wb,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.exception_flush,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_valid,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.if_fault_req,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.dmem_translation_fault);
        $display("NB_TIMEOUT_M1AR valid=%b ready=%b addr=%08h len=%0d r=%b/%b/%h/%b",
                 u_soc.u_impl.u_soc_fabric.m1_arvalid,
                 u_soc.u_impl.u_soc_fabric.m1_arready,
                 u_soc.u_impl.u_soc_fabric.m1_araddr,
                 u_soc.u_impl.u_soc_fabric.m1_arlen,
                 u_soc.u_impl.u_soc_fabric.m1_rvalid,
                 u_soc.u_impl.u_soc_fabric.m1_rready,
                 u_soc.u_impl.u_soc_fabric.m1_rid,
                 u_soc.u_impl.u_soc_fabric.m1_rlast);
`endif
`ifndef SOC_L2_NONBLOCKING
        // These probes belong to the blocking L2 implementation.  Keep the
        // timeout diagnostics buildable when the opt-in NB implementation is
        // selected; its internal state is intentionally different.
        $display("L1 READ TABLE valid=%b mid=%0d/%0d/%0d/%0d rid=%0d/%0d/%0d/%0d head=%0d tail=%0d cnt=%0d/%0d/%0d/%0d L2 req=%08h beat=%0d hit=%b lookup=%b snoop=%b/%08h sr=%b/%b rv=%b/%b/%08h/%b",
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_valid[0],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_mid[0][0],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_mid[0][1],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_mid[0][2],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_mid[0][3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_rid[0][0],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_rid[0][1],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_rid[0][2],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_rid[0][3],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_head[0],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_tail[0],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_cnt[0],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_cnt[1],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_cnt[2],
                 u_soc.u_impl.u_soc_fabric.u_xbar.rd_cnt[3],
                 u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.req_addr,
                 u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.beat_cnt,
                 u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.hit,
                 u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.lookup_hit,
                 u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.snoop_valid,
                 u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.snoop_addr,
                 u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_rvalid,
                 u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.s_rready,
                 u_soc.u_impl.u_memory_subsystem.u_l2_cache.u_impl.state,
                 u_soc.u_impl.u_soc_fabric.s0_rvalid,
                 u_soc.u_impl.u_soc_fabric.s0_rdata,
                 u_soc.u_impl.u_soc_fabric.s0_rlast);
`endif
        $display("ICACHE state=%0d req=%b/%08h ok=%b/%b err=%b ar=%b/%b r=%b/%b/%08h/%b cpu_pc=%08h stall=%b/%b/%b id=%08h haz=%b/%b/%b ex=%b/%0d mem=%b/%0d/%b wb=%b/%0d arch=%b busy=%b rd=%0d/%0d/%0d/%0d",
                 u_soc.u_impl.u_core_subsystem.u_core.u_icache.state,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_req,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_addr,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_data_ok,
                 u_soc.u_impl.u_core_subsystem.u_core.u_icache.cpu_data_ok,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.inst_cache_error,
                 u_soc.u_impl.u_core_subsystem.u_core.u_icache.arvalid,
                 u_soc.u_impl.u_core_subsystem.u_core.u_icache.arready,
                 u_soc.u_impl.u_core_subsystem.u_core.u_icache.rvalid,
                 u_soc.u_impl.u_core_subsystem.u_core.u_icache.rready,
                 u_soc.u_impl.u_core_subsystem.u_core.u_icache.rdata,
                 u_soc.u_impl.u_core_subsystem.u_core.u_icache.rlast,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_if,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_id,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_id_raw,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_use_hazard,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cp0_read_hazard,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_mem_read,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_waddr,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_read,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_waddr,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_mem_to_reg,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_busy,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_rd[0],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_rd[1],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_rd[2],
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.nb_load_rd[3]);
`ifdef TB_DUAL_CORE_MMU_SHOOTDOWN
        $display("DUAL_MMU_TIMEOUT core0_pc=%08h core1_pc=%08h c0_status=%08h c0_cause=%08h c0_epc=%08h c1_status=%08h c1_cause=%08h c1_epc=%08h c1_data=%b/%08h/%b",
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                 u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_status,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_cause,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_epc,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.data_req,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.data_addr,
                 u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.data_we);
`endif
        $display("==================================================");
`ifdef TB_LINUX_BOOT_TRACE
        if (linux_uart_transcript_enabled != 0)
            $fclose(linux_uart_transcript_fd);
        if (linux_uart_apb_schedule_fd != 0)
            $fclose(linux_uart_apb_schedule_fd);
        if (linux_irq_schedule_fd != 0)
            $fclose(linux_irq_schedule_fd);
        if (linux_timer_pending_schedule_fd != 0)
            $fclose(linux_timer_pending_schedule_fd);
        if (linux_timer_trace_fd != 0)
            $fclose(linux_timer_trace_fd);
        if (linux_random_schedule_fd != 0) begin
            $display("LINUX_RANDOM_SCHEDULE_CAPTURE events=%0d",
                     linux_random_schedule_count);
            $fclose(linux_random_schedule_fd);
        end
`endif
        $finish;
    end
    
`ifdef TB_MMU_HW_WALKER_AD
    // Observe the three fixed hardware-walker leaf PTE transactions.  The
    // behavioral DDR endpoint holds WREADY after AW, so this also proves the
    // shared bridge preserves the payload across independent channel timing.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hw_ad_aw_pending <= 1'b0;
            hw_ad_aw_time <= 0;
        end else begin
            if (u_soc.u_impl.u_core_subsystem.data_awvalid &&
                u_soc.u_impl.u_core_subsystem.data_awready &&
                ((u_soc.u_impl.u_core_subsystem.data_awaddr == 32'h00002080) ||
                 (u_soc.u_impl.u_core_subsystem.data_awaddr == 32'h00002084) ||
                 (u_soc.u_impl.u_core_subsystem.data_awaddr == 32'h00002088))) begin
                hw_ad_aw_count = hw_ad_aw_count + 1;
                hw_ad_aw_pending <= 1'b1;
                hw_ad_aw_time <= $time;
            end
            if (u_soc.u_impl.u_core_subsystem.data_wvalid &&
                u_soc.u_impl.u_core_subsystem.data_wready &&
                hw_ad_aw_pending) begin
                hw_ad_w_count = hw_ad_w_count + 1;
                if ($time > hw_ad_aw_time)
                    hw_ad_delayed_w_count = hw_ad_delayed_w_count + 1;
                hw_ad_aw_pending <= 1'b0;
            end
        end
    end
`endif

`ifdef TB_MMU_HW_WALKER_AD_RESET
    // Reset only after the walker has accepted AW while W is still pending.
    // This exercises cancellation of the shared AXI write owner and requires
    // the firmware's post-reset sequence to reproduce all three writebacks.
    initial begin
        wait (rst_n === 1'b1);
        wait (u_soc.u_impl.u_core_subsystem.ptw_axi_write_busy === 1'b1);
        wait (u_soc.u_impl.u_core_subsystem.ptw_axi_write_aw_done === 1'b1 &&
              u_soc.u_impl.u_core_subsystem.ptw_axi_write_w_done === 1'b0);
        @(negedge clk);
        $display("tb_mips_soc: resetting during hardware-walker AW/W split");
        hw_ad_reset_seen = 1;
        rst_n = 1'b0;
        repeat (5) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        $display("tb_mips_soc: hardware-walker reset released");
    end
`endif

`ifdef TB_MMU_HW_WALKER_AD_WRITE_ERROR
    // The negative gate ends only after a real walker B-channel SLVERR is
    // observed and confirms that the failed PTE write did not commit.
    always @(posedge u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_bvalid) begin
        if (rst_n && u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_bresp == 2'b10)
            hw_ad_downstream_error_seen = 1;
    end

    always @(posedge clk) begin
        if (rst_n && hw_ad_downstream_error_seen && !hw_ad_write_error_seen &&
            u_soc.u_impl.u_core_subsystem.core_ptw_mem_write_error === 1'b1) begin
            hw_ad_write_error_seen = 1;
            if (u_soc.u_impl.u_core_subsystem.core_ptw_mem_write_addr != 32'h00002080 ||
                u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2080/4] != 32'h0000600B ||
                u_soc.u_impl.u_core_subsystem.core_ptw_mem_write_error !== 1'b1) begin
                $display("REGRESSION_TEST_FAILED MMU A/D write error address or commit state addr=%08h pte=%08h core_err=%b ddr_bresp=%0d impl_s0=%b/%0d/%b fabric_s0=%b/%0d/%b xbar_s0=%b m1=%b/%0d/%b",
                         u_soc.u_impl.u_core_subsystem.core_ptw_mem_write_addr,
                         u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2080/4],
                         u_soc.u_impl.u_core_subsystem.core_ptw_mem_write_error,
                         u_soc.u_impl.u_memory_subsystem.u_axi_sram.s_bresp,
                         u_soc.u_impl.s0_bvalid,
                         u_soc.u_impl.s0_bresp,
                         u_soc.u_impl.s0_bready,
                         u_soc.u_impl.u_soc_fabric.s0_bvalid,
                         u_soc.u_impl.u_soc_fabric.s0_bresp,
                         u_soc.u_impl.u_soc_fabric.s0_bready,
                         u_soc.u_impl.u_soc_fabric.u_xbar.s_bvalid[0],
                         u_soc.u_impl.u_soc_fabric.m1_bvalid,
                         u_soc.u_impl.u_soc_fabric.m1_bresp,
                         u_soc.u_impl.u_soc_fabric.m1_bready);
                $finish;
            end
            $display("MMU_AD_AXI_WRITE_ERROR_PASS addr=%08h resp=%0d pte=%08h",
                     u_soc.u_impl.u_core_subsystem.core_ptw_mem_write_addr,
                     u_soc.u_impl.u_core_subsystem.data_bresp,
                     u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2080/4]);
            $display("REGRESSION_TEST_SUCCESS");
            $finish;
        end
    end
`endif

    // Mailbox Monitor for Regression Tests
    always @(posedge clk) begin
`ifdef TB_L1_MAINTENANCE
        if (rst_n && `TB_DCACHE_PATH.l1_maintenance_issue) begin
            l1_maintenance_count = l1_maintenance_count + 1;
            l1_maintenance_waiting_refill = 1'b1;
        end
        if (rst_n && l1_maintenance_waiting_refill &&
            `TB_DCACHE_PATH.n_mem_req_valid) begin
            l1_maintenance_refill_count = l1_maintenance_refill_count + 1;
            l1_maintenance_waiting_refill = 1'b0;
        end
`endif
`ifdef TB_FPU_ROUND_DEBUG
        if (rst_n && (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst == 32'h46000124 ||
                      u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_req))
            $display("FPU_ROUND_DEBUG t=%0t pc=%08h id=%08h fcsr=%08h rm=%b result_word=%08h fpr4=%08h",
                     $time,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fcsr,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fcsr[1:0],
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_result_word,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpr[4]);
`endif
`ifdef TB_FPU_FPE_DEBUG
        if (rst_n && (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst == 32'h46020103 ||
                      u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst == 32'h46220103 ||
                      u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst == 32'h46263203 ||
                      u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst == 32'h462c5382 ||
                      u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_req))
            $display("FPU_FPE_DEBUG t=%0t pc=%08h id=%08h cu1=%b fcsr=%08h flags=%b en=%b idfpe=%b fpr4=%08h exc=%b code=%0d epc=%08h",
                     $time,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cpu_cu1,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fcsr,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_exception_flags,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_enabled_flags,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_fpu_exception,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpr[4],
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_req,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_code,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc);
`endif
`ifdef TB_LINUX_FPU_TRACE
        // Keep the Linux ABI probe diagnostic bounded to the guest's first
        // user-mode COP1 sequence.  The opt-in trace records the ID-side FPR
        // operands and commit controls alongside the direct MFC1 GPR port so
        // a failed probe can distinguish bad arithmetic from a transfer
        // hazard without producing a full Linux trace.
        if (rst_n &&
            (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc >= 32'h00400030) &&
            (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc <  32'h00400084))
            $display("LINUX_FPU_TRACE cycle=%0d pc=%08h inst=%08h cu1=%b fr=%b fcsr=%08h fpr0=%08h fpr2=%08h fpr4=%08h idrs=%08h idrt=%08h result=%08h op=%0d commit=%b unusable=%b exc=%b stall=%b/%b gprxfer=%b/%b gpraddr=%0d gprdata=%08h rfwe=%b rfaddr=%0d rfdata=%08h expc=%08h exinst=%08h mempc=%08h meminst=%08h",
                     linux_trace_cycle,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_inst,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cpu_cu1,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cpu_fpu_fr,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fcsr,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpr[0],
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpr[2],
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpr[4],
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_val_rs,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_val_rt,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_result,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_op,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_id_commit,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_fpu_unusable,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_fpu_exception,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.stall_req_id,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_id_gpr_write_port,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_id_gpr_write,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_waddr_selected,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_wdata_selected,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_we_selected,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_waddr_selected,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rf_wdata_selected,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_inst,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_inst);
`endif
`ifdef TB_L1_AXI_ERROR
        if (rst_n && u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_req)
            $display("L1ERR_EXC t=%0t code=%0d pc=%08h dataok=%b tagged=%b respid=%h dberr=%b cacheerr=%b model_injected=%b",
                     $time,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.effective_except_code,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_data_ok,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.tagged_data_response,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_resp_id,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_bus_error,
                     u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_cache_error,
                     u_soc.u_impl.u_memory_subsystem.u_axi_sram.error_injected);
`endif
        if (legacy_mailbox_valid) begin
            $display("CPU_CP0_SUMMARY intr=%0d syscall=%0d ri=%0d adel=%0d eret=%0d wb_ex=%0d wb_id=%0d unowned_bd=%0d",
                     cp0_interrupt_count, cp0_syscall_count, cp0_ri_count, cp0_adel_count,
                     cp0_eret_count, irq_wb_delay_ex_count, irq_wb_delay_id_count,
                     irq_unowned_bd_count);
            if (legacy_mailbox_wdata == 32'hdeadbeef) begin
`ifdef TB_L1_MAINTENANCE
                if (l1_maintenance_count != 8 ||
                    l1_maintenance_refill_count < 2) begin
                    $display("REGRESSION_TEST_FAILED L1 maintenance count=%0d refill_after=%0d",
                             l1_maintenance_count, l1_maintenance_refill_count);
                    $finish;
                end
                $display("L1_MAINTENANCE_PATH_PASS issues=%0d refills=%0d",
                         l1_maintenance_count, l1_maintenance_refill_count);
`endif
`ifdef TB_MMU_HW_WALKER
                if (u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'hfff0/4] != 32'h48415750) begin
                    $display("REGRESSION_TEST_FAILED MMU hardware walker marker mismatch: %08h",
                             u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'hfff0/4]);
                    $finish;
                end
`endif
`ifdef TB_MMU_HW_WALKER_AD
`ifdef TB_MMU_HW_WALKER_AD_RESET
                if (hw_ad_reset_seen != 1 || hw_ad_aw_count < 3 || hw_ad_w_count < 3 ||
`else
                if (hw_ad_aw_count != 3 || hw_ad_w_count != 3 ||
`endif
                    hw_ad_delayed_w_count == 0 ||
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2080/4] != 32'h0000603B ||
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2084/4] != 32'h0000703B ||
                    u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2088/4] != 32'h0000801D) begin
                    $display("REGRESSION_TEST_FAILED MMU A/D writeback aw=%0d w=%0d delayed_w=%0d ptes=%08h/%08h/%08h",
                             hw_ad_aw_count, hw_ad_w_count, hw_ad_delayed_w_count,
                             u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2080/4],
                             u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2084/4],
                             u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h2088/4]);
                    $finish;
                end
                $display("MMU_AD_AXI_WRITEBACK_PASS aw=%0d w=%0d delayed_w=%0d",
                         hw_ad_aw_count, hw_ad_w_count, hw_ad_delayed_w_count);
`endif
`ifdef TB_MMU_REFILL
`ifndef TB_MMU_HW_WALKER
                if (u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'hfff4/4] != 32'h4D4D5550) begin
                    $display("REGRESSION_TEST_FAILED MMU refill marker mismatch: %08h",
                             u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'hfff4/4]);
                    $finish;
                end
                $display("MMU_REFILL_MARKER_PASS");
`endif
`endif
`ifdef TB_L1_AXI_ERROR
                if (cp0_cacheerr_count == 0) begin
                    $display("REGRESSION_TEST_FAILED L1 AXI response error did not retire CacheErr");
                    $finish;
                end
`endif
`ifdef TB_L1_AXI_ERROR_TWO
                if (cp0_cacheerr_count < 1) begin
                    $display("REGRESSION_TEST_FAILED L1 AXI simultaneous-response precise error count=%0d", cp0_cacheerr_count);
                    $finish;
                end
                $display("L1_AXI_TWO_PRECISE_REPLAY_PASS errors=%0d", cp0_cacheerr_count);
`endif
`ifdef SOC_L2_E2E
                if (l2_e2e_ar_target < 1) begin
                    $display("L2_E2E_COUNTER_MISMATCH target_ar=%0d total_ar=%0d",
                             l2_e2e_ar_target, l2_e2e_ar_total);
                    $finish;
                end
`ifdef SOC_L2_WRITEBACK
                $display("L2_E2E_WB_L1_EVICTION target_aw=%0d w=%0d b=%0d",
                         l2_e2e_aw_target, l2_e2e_w_total, l2_e2e_b_total);
`endif
                $display("L2_E2E_TEST_SUCCESS policy=%s target_ar=%0d target_aw=%0d w=%0d b=%0d",
`ifdef SOC_L2_NONBLOCKING
                         "nonblocking-write-back",
`else
`ifdef SOC_L2_WRITEBACK
                         "write-back",
`else
                         "write-through",
`endif
`endif
                         l2_e2e_ar_target, l2_e2e_aw_target,
                         l2_e2e_w_total, l2_e2e_b_total);
`endif
`ifdef SOC_COHERENCY_LL_SC
                if (!llsc_coherency_injected || !llsc_coherency_observed) begin
                    $display("REGRESSION_TEST_FAILED LL/SC peer coherency notification not injected/observed");
                    $finish;
                end
`else
`ifdef SOC_ENABLE_DUAL_CORE
`ifndef TB_DUAL_CORE_MMU_SHOOTDOWN
`ifndef SOC_COHERENCY_FW_STRESS
`ifndef SOC_GATEWAY_PERIPHS_ENABLE
                if (dual_core_ipi_count == 0) begin
                    $display("REGRESSION_TEST_FAILED dual-core IPI invalidate not observed");
                    $finish;
                end
                if (dual_core_reverse_ipi_count == 0) begin
                    $display("REGRESSION_TEST_FAILED target-0 IPI invalidate not observed");
                    $finish;
                end
                if (dual_core_reset_count == 0) begin
                    $display("REGRESSION_TEST_FAILED core1 reset isolation not observed");
                    $finish;
                end
                if (dual_core_exception_count == 0) begin
                    $display("REGRESSION_TEST_FAILED core1 exception isolation not observed");
                    $finish;
                end
`endif
`endif
`endif
`endif
`endif
`ifdef SOC_UART_CTS_FLOW_CONTROL
                if (uart_tx_low_before_cts_release) begin
                    $display("REGRESSION_TEST_FAILED UART TX asserted before CTS release");
                    $finish;
                end
                if (!uart_cts_release_seen) begin
                    $display("REGRESSION_TEST_FAILED UART CTS release checkpoint not reached");
                    $finish;
                end
`endif
`ifndef SOC_ENABLE_DUAL_CORE
`ifndef SOC_L2_E2E
`ifndef TB_SKIP_UART_PIN_CHECK
                if (!uart_tx_seen_low) begin
                    $display("REGRESSION_TEST_FAILED UART TX pin never asserted");
                    $finish;
                end
`endif
`endif
`endif
                $display("REGRESSION_TEST_SUCCESS");
                $finish;
            end else if (legacy_mailbox_wdata == 32'hdeaddead ||
                         legacy_mailbox_wdata[31:16] == 16'hdeaf) begin
                // soc_smoke keeps its failure counter at this stable SRAM
                // address. Keep this common diagnostic independent of the
                // selected cache generate branch; detailed nonblocking cache
                // state is available through TB_L1_NONBLOCKING_DEBUG.
                $display("REGRESSION_FAILURE_DIAG smoke_failures_sram=%08h irq=%08h overflow=%08h",
                         u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h22d4/4],
                         u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h22d8/4],
                         u_soc.u_impl.u_memory_subsystem.u_axi_sram.u_sram_macro.ram[32'h22d0/4]);
                $display("REGRESSION_TEST_FAILED code=%08h", legacy_mailbox_wdata);
                $finish;
            end
        end

`ifdef SOC_ENABLE_DUAL_CORE
        if (u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.except_req &&
            u_soc.u_impl.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.except_code == 5'h0A)
            dual_core_exception_count = dual_core_exception_count + 1;
        if (u_soc.u_impl.core1_reset_req)
            dual_core_reset_count = dual_core_reset_count + 1;
        if (u_soc.u_impl.g_dual_core.u_core1.tlb_inv_en &&
            u_soc.u_impl.g_dual_core.u_core1.tlb_inv_vpn2 == 19'h12345) begin
            dual_core_ipi_count = dual_core_ipi_count + 1;
        end
        if (u_soc.u_impl.u_core_subsystem.tlb_inv_en &&
            u_soc.u_impl.u_core_subsystem.tlb_inv_vpn2 == 19'h12346) begin
            dual_core_reverse_ipi_count = dual_core_reverse_ipi_count + 1;
        end
`endif
        
        // Debug PC Trace
        if ($time % 5000000 == 0) begin
            $display("Time=%0t PC=%h", $time, legacy_trace_pc);
        end
    end

`ifdef SOC_UART_EXTERNAL_RX_WAVEFORM
    // Wait until firmware enables RX with loopback disabled, then inject one
    // asynchronous 8N1 frame at the DUT's divisor=1 (16 clocks/bit) rate.
    task automatic external_uart_bit(input bit value);
    begin
        uart_rx = value;
        repeat (16) @(posedge clk);
    end
    endtask

    task automatic external_uart_frame(input [7:0] value);
        integer b;
    begin
        external_uart_bit(1'b0);
        for (b = 0; b < 8; b = b + 1)
            external_uart_bit(value[b]);
        external_uart_bit(1'b1);
        external_uart_bit(1'b1);
    end
    endtask

    initial begin
        wait (rst_n === 1'b1);
        wait (u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.ier_r[0] === 1'b1 &&
              u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.mcr_r[4] === 1'b0);
        repeat (32) @(posedge clk);
        $display("tb_mips_soc: injecting external UART RX frame 0x5A");
        external_uart_frame(8'h5A);
    end
`endif

`ifdef SOC_UART_CTS_FLOW_CONTROL
    initial begin
        wait (rst_n === 1'b1);
        wait (u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.mcr_r[5] === 1'b1 &&
              u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.tx_empty === 1'b0);
        repeat (512) @(posedge clk);
        if (uart_tx !== 1'b1) begin
            $display("REGRESSION_TEST_FAILED UART TX started while CTS inactive");
            $finish;
        end
        $display("tb_mips_soc: UART CTS inactive held TX idle");
        uart_cts_release_seen = 1'b1;
        uart_cts_n = 1'b0;
        wait (uart_tx === 1'b0);
        $display("tb_mips_soc: UART CTS release allowed TX frame");
    end
`endif

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cp0_interrupt_count <= 0;
            cp0_syscall_count <= 0;
            cp0_ri_count <= 0;
            cp0_adel_count <= 0;
            cp0_eret_count <= 0;
            irq_wb_delay_ex_count <= 0;
            irq_wb_delay_id_count <= 0;
            irq_unowned_bd_count <= 0;
        end else begin
            if (legacy_cp0_except_req && !legacy_cp0_exl) begin
                if (legacy_cp0_intr_req) begin
                    cp0_interrupt_count <= cp0_interrupt_count + 1;
                end else begin
                    case (legacy_cp0_except_code)
                        5'h08: cp0_syscall_count <= cp0_syscall_count + 1;
                        5'h0a: cp0_ri_count <= cp0_ri_count + 1;
                        5'h04: cp0_adel_count <= cp0_adel_count + 1;
                        5'h1e: cp0_cacheerr_count <= cp0_cacheerr_count + 1;
                    endcase
                end
            end

            if (legacy_cp0_eret) begin
                cp0_eret_count <= cp0_eret_count + 1;
            end

            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_wb_branch_delay_from_ex) begin
                irq_wb_delay_ex_count <= irq_wb_delay_ex_count + 1;
                $display("CPU_DELAY_SLOT_RECOVERY source=wb_ex wbpc=%08h delaypc=%08h mem_valid=%b ex_valid=%b id_valid=%b",
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_flush_valid,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_flush_valid,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_flush_valid);
            end
            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_wb_branch_delay_from_id) begin
                irq_wb_delay_id_count <= irq_wb_delay_id_count + 1;
                $display("CPU_DELAY_SLOT_RECOVERY source=wb_id wbpc=%08h delaypc=%08h mem_valid=%b ex_valid=%b id_valid=%b",
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_flush_valid,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_flush_valid,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_flush_valid);
            end
            if (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_accept &&
                u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_except_bd &&
                !u_soc.u_impl.u_core_subsystem.u_core.u_cpu.interrupt_delay_slot) begin
                irq_unowned_bd_count <= irq_unowned_bd_count + 1;
                $display("CPU_DELAY_SLOT_BAD_BD wbpc=%08h mempc=%08h expc=%08h idpc=%08h",
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc,
                         u_soc.u_impl.u_core_subsystem.u_core.u_cpu.id_pc);
            end
        end
    end
    
    always @(posedge clk) begin
`ifdef SOC_UART_CTS_FLOW_CONTROL
        if (rst_n && !uart_cts_release_seen && !uart_tx)
            uart_tx_low_before_cts_release <= 1'b1;
`endif
        if (rst_n && !uart_tx)
            uart_tx_seen_low <= 1'b1;
        if (legacy_uart_tx_valid) begin
            $write("%c", legacy_uart_tx_data);
            $fflush();
        end
`ifndef TB_LINUX_BOOT
        if (rst_n && legacy_core_global_stall && $time > 20900000) begin
            $display("Time=%0t DCACHE: state=%0d next_state=%0d req_buf_addr=%x req_buf_we=%b uc_req=%b awv=%b wv=%b bready=%b", 
                $time, legacy_dcache_state, legacy_dcache_next_state, legacy_dcache_req_buf_addr, legacy_dcache_req_buf_we, legacy_dcache_uncacheable, legacy_dcache_awvalid, legacy_dcache_wvalid, legacy_dcache_bready);
        end
`endif
    end

    



    task jtag_reset;
        begin
            tms_r = 1;
            repeat(5) begin
                #10 tck_r = 1; #10 tck_r = 0;
            end
        end
    endtask

    task jtag_shift_ir;
        input [3:0] ir_val;
        integer i;
        begin
            // RUN_TEST_IDLE
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            // SELECT_DR_SCAN
            tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
            // SELECT_IR_SCAN
            tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
            // CAPTURE_IR
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            // SHIFT_IR
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            for (i=0; i<4; i=i+1) begin
                tdi_r = ir_val[i];
                tms_r = (i==3) ? 1 : 0; // EXIT1_IR on last bit
                #10 tck_r = 1; #10 tck_r = 0;
            end
            
            // Go to PAUSE_IR
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            // Go to EXIT2_IR
            tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
            
            // UPDATE_IR
            tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
            // RUN_TEST_IDLE
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        end
    endtask

    task jtag_shift_dr;
        input [31:0] dr_val;
        integer i;
        begin
            // RUN_TEST_IDLE
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            // SELECT_DR_SCAN
            tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
            // CAPTURE_DR
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            // SHIFT_DR
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            for (i=0; i<32; i=i+1) begin
                tdi_r = dr_val[i];
                tms_r = (i==31) ? 1 : 0; // EXIT1_DR on last bit
                #10 tck_r = 1; 
                #10 tck_r = 0;
            end
            
            // Go to PAUSE_DR
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            // Stay in PAUSE_DR
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            // Go to EXIT2_DR
            tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
            
            // UPDATE_DR
            tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
            // RUN_TEST_IDLE
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        end
    endtask

    task jtag_shift_dr_65;
        input [64:0] dr_val;
        integer i;
        begin
            // RUN_TEST_IDLE
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            // SELECT_DR_SCAN
            tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
            // CAPTURE_DR
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            // SHIFT_DR
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
            for (i=0; i<65; i=i+1) begin
                tdi_r = dr_val[i];
                tms_r = (i==64) ? 1 : 0; // EXIT1_DR on last bit
                #10 tck_r = 1; 
                #10 tck_r = 0;
            end
            // UPDATE_DR
            tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
            // RUN_TEST_IDLE
            tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        end
    endtask

`ifndef SOC_COHERENCY_FW_STRESS
`ifndef SOC_L2_E2E
`ifndef SOC_L2_CPU_GATE
`ifndef TB_LINUX_BOOT
    initial begin
        // Let system reset finish
        #1500;
        jtag_reset();
        jtag_shift_ir(4'h1); // IDCODE
        jtag_shift_dr(32'h00000000); // shift out IDCODE (dummy shift)
        
        // JTAG AXI Write to GPIO direction register (0x4000_2004)
        jtag_shift_ir(4'h8); // IR_AXI_CMD
        // CMD: Write (1) | Addr (0x4000_2004) | Data (0xFFFF_FFFF)
        jtag_shift_dr_65({1'b1, 32'h40002004, 32'hFFFFFFFF});
        #100; // wait for AXI transaction

        // JTAG AXI Write to GPIO data register (0x4000_2000)
        // CMD: Write (1) | Addr (0x4000_2000) | Data (0xDEADBEEF)
        jtag_shift_dr_65({1'b1, 32'h40002000, 32'hDEADBEEF});
        #100; // wait for AXI transaction
        
        // JTAG AXI Read from GPIO data register (0x4000_2000)
        // CMD: Read (0) | Addr (0x4000_2000) | Data (0x0)
        jtag_shift_dr_65({1'b0, 32'h40002000, 32'h00000000});
        #100; // wait for AXI transaction
        // Read out the result (shift again to capture)
        jtag_shift_dr_65({1'b0, 32'h40002000, 32'h00000000});
        
        // JTAG Toggle Coverage Boost
        $display("Testing JTAG Toggle Coverage...");
        jtag_shift_ir(4'hA); // dummy IR pattern
        jtag_shift_ir(4'h5); // dummy IR pattern
        jtag_shift_dr_65({1'b1, 32'hAAAAAAAA, 32'h55555555});
        jtag_shift_dr_65({1'b0, 32'h55555555, 32'hAAAAAAAA});
        jtag_shift_dr_65({1'b1, 32'hFFFFFFFF, 32'hFFFFFFFF});
        jtag_shift_dr_65({1'b0, 32'h00000000, 32'h00000000});
        
        
        // --- JTAG FSM Coverage Sequence ---
        $display("Running JTAG FSM Coverage Sequence...");
        // Currently in RUN_TEST_IDLE.
        // Go to SELECT_DR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to SELECT_IR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to CAPTURE_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        // Go to EXIT1_IR (length 0 shift)
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to UPDATE_IR (Cover EXIT1_IR -> UPDATE_IR)
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to SELECT_DR_SCAN (Cover UPDATE_IR -> SELECT_DR_SCAN)
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to CAPTURE_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        // Go to EXIT1_DR (length 0 shift)
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to PAUSE_DR (Cover EXIT1_DR -> PAUSE_DR)
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        // Go to EXIT2_DR 
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to SHIFT_DR (Cover EXIT2_DR -> SHIFT_DR)
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        // Go to EXIT1_DR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to UPDATE_DR 
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to SELECT_DR_SCAN (Cover UPDATE_DR -> SELECT_DR_SCAN)
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        
        // Go to SELECT_IR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to CAPTURE_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        // Go to EXIT1_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to PAUSE_IR (Cover EXIT1_IR -> PAUSE_IR)
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        // Go to EXIT2_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to SHIFT_IR (Cover EXIT2_IR -> SHIFT_IR)
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        // Go to EXIT1_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // Go to UPDATE_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        
        // Back to RUN_TEST_IDLE
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        
        $display("JTAG Test Completed");
        
`ifndef SOC_COHERENCY_FW_STRESS
`ifndef TB_SKIP_JTAG_RESET_STRESS
        // The normal regression waits until after the firmware completes. The
        // opt-in L1 stress mode moves this sequence into the active workload
        // so an outstanding cache transaction is actually reset in flight.
`ifdef TB_L1_NONBLOCKING_RESET_STRESS
        #500000;
`else
        #3000000;
`endif
        
        $display("Testing Async Reset in middle of operations to boost FSM transition coverage...");
        // Start a JTAG shift
        // SELECT_DR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        // CAPTURE_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        // SHIFT_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        tdi_r = 1; #10 tck_r = 1; #5;
        
        // Assert System Reset while in SHIFT_DR!
        rst_n = 0;
        #5 tck_r = 0;
        #20 rst_n = 1; // Release reset
        
        // Let system reset finish
        #100;
        
        $display("Testing JTAG synchronous reset (5 TCKs with TMS=1)...");
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // Should now be in TEST_LOGIC_RESET
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // Stay in TEST_LOGIC_RESET
        
        $display("Testing JTAG asynchronous resets...");
        // From RUN_TEST_IDLE
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From SELECT_DR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0;
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From CAPTURE_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_DR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From SHIFT_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // SHIFT_DR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From EXIT1_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_DR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT1_DR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From PAUSE_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_DR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT1_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // PAUSE_DR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From EXIT2_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_DR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT1_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // PAUSE_DR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT2_DR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From UPDATE_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_DR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT1_DR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // UPDATE_DR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // Now do IR states
        // From SELECT_IR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_IR_SCAN
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From CAPTURE_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_IR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_IR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From SHIFT_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_IR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // SHIFT_IR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From EXIT1_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_IR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT1_IR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From PAUSE_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_IR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT1_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // PAUSE_IR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From EXIT2_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_IR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT1_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // PAUSE_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT2_IR
        rst_n = 0; #10; rst_n = 1; #10;
        
        // From UPDATE_IR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_IR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // EXIT1_IR
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // UPDATE_IR
        rst_n = 0; #10; rst_n = 1; #10;
        
        $display("Testing AXI mid-flight reset via JTAG...");
        // Start JTAG AXI transaction
        jtag_shift_ir(4'h8); // IR_AXI_CMD
        // Start shifting DR, but don't finish
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // RUN_TEST_IDLE
        tms_r = 1; #10 tck_r = 1; #10 tck_r = 0; // SELECT_DR_SCAN
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // CAPTURE_DR
        tms_r = 0; #10 tck_r = 1; #10 tck_r = 0; // SHIFT_DR
        
        // Shift a few bits
        tdi_r = 1; #10 tck_r = 1; #10 tck_r = 0;
        
        // Assert system reset
        rst_n = 0;
        #50 rst_n = 1;
`endif
`endif
        
    end
`endif
`endif
`endif
`endif

`ifdef SOC_L2_E2E
    initial begin
        l2_e2e_ar_total = 0;
        l2_e2e_aw_total = 0;
        l2_e2e_w_total = 0;
        l2_e2e_b_total = 0;
        l2_e2e_ar_target = 0;
        l2_e2e_aw_target = 0;
    end

    always @(posedge clk) begin
        if (rst_n) begin
            if (u_soc.u_impl.u_memory_subsystem.l2m_arvalid &&
                u_soc.u_impl.u_memory_subsystem.l2m_arready) begin
                l2_e2e_ar_total = l2_e2e_ar_total + 1;
                if (l2_e2e_ar_total < 40)
                    $display("L2_E2E_AR addr=%08h len=%0d",
                             u_soc.u_impl.u_memory_subsystem.l2m_araddr,
                             u_soc.u_impl.u_memory_subsystem.l2m_arlen);
                if ((u_soc.u_impl.u_memory_subsystem.l2m_araddr & 32'hffffffe0) ==
                    L2_E2E_TARGET_LINE)
                    l2_e2e_ar_target = l2_e2e_ar_target + 1;
            end
            if (u_soc.u_impl.u_memory_subsystem.l2m_awvalid &&
                u_soc.u_impl.u_memory_subsystem.l2m_awready) begin
                l2_e2e_aw_total = l2_e2e_aw_total + 1;
                if ((u_soc.u_impl.u_memory_subsystem.l2m_awaddr & 32'hffffffe0) ==
                    L2_E2E_TARGET_LINE)
                    l2_e2e_aw_target = l2_e2e_aw_target + 1;
            end
            if (u_soc.u_impl.u_memory_subsystem.l2m_wvalid &&
                u_soc.u_impl.u_memory_subsystem.l2m_wready)
                l2_e2e_w_total = l2_e2e_w_total + 1;
            if (u_soc.u_impl.u_memory_subsystem.l2m_bvalid &&
                u_soc.u_impl.u_memory_subsystem.l2m_bready)
                l2_e2e_b_total = l2_e2e_b_total + 1;

        end
    end
`endif

`ifdef SOC_GATEWAY_PERIPHS_ENABLE
`ifdef SOC_ENABLE_DUAL_CORE
    // F3: Full-SoC AXI4 protocol checkers on SCU L2 bridge, m1 post-arbiter, and ETH SG-DMA
    axi_protocol_checker #(
        .CHECKER_NAME               ("soc_scu_axi_bridge"),
        .REQUIRE_SINGLE_OUTSTANDING (1'b1),
        .REQUIRE_W_AFTER_AW         (1'b1)
    ) u_chk_scu_bridge (
        .clk     (clk), .rst_n (rst_n),
        .awid    (u_soc.u_impl.g_scu_mesi.scu_awid),    .awaddr  (u_soc.u_impl.g_scu_mesi.scu_awaddr),
        .awlen   (u_soc.u_impl.g_scu_mesi.scu_awlen),   .awsize  (u_soc.u_impl.g_scu_mesi.scu_awsize),
        .awburst (u_soc.u_impl.g_scu_mesi.scu_awburst), .awlock  (u_soc.u_impl.g_scu_mesi.scu_awlock),
        .awcache (u_soc.u_impl.g_scu_mesi.scu_awcache), .awprot  (u_soc.u_impl.g_scu_mesi.scu_awprot),
        .awvalid (u_soc.u_impl.g_scu_mesi.scu_awvalid), .awready (u_soc.u_impl.g_scu_mesi.scu_awready),
        .wdata   (u_soc.u_impl.g_scu_mesi.scu_wdata),   .wstrb   (u_soc.u_impl.g_scu_mesi.scu_wstrb),
        .wlast   (u_soc.u_impl.g_scu_mesi.scu_wlast),   .wvalid  (u_soc.u_impl.g_scu_mesi.scu_wvalid),
        .wready  (u_soc.u_impl.g_scu_mesi.scu_wready),
        .bid     (u_soc.u_impl.g_scu_mesi.scu_bid),     .bresp   (u_soc.u_impl.g_scu_mesi.scu_bresp),
        .bvalid  (u_soc.u_impl.g_scu_mesi.scu_bvalid),  .bready  (u_soc.u_impl.g_scu_mesi.scu_bready),
        .arid    (u_soc.u_impl.g_scu_mesi.scu_arid),    .araddr  (u_soc.u_impl.g_scu_mesi.scu_araddr),
        .arlen   (u_soc.u_impl.g_scu_mesi.scu_arlen),   .arsize  (u_soc.u_impl.g_scu_mesi.scu_arsize),
        .arburst (u_soc.u_impl.g_scu_mesi.scu_arburst), .arlock  (u_soc.u_impl.g_scu_mesi.scu_arlock),
        .arcache (u_soc.u_impl.g_scu_mesi.scu_arcache), .arprot  (u_soc.u_impl.g_scu_mesi.scu_arprot),
        .arvalid (u_soc.u_impl.g_scu_mesi.scu_arvalid), .arready (u_soc.u_impl.g_scu_mesi.scu_arready),
        .rid     (u_soc.u_impl.g_scu_mesi.scu_rid),     .rdata   (u_soc.u_impl.g_scu_mesi.scu_rdata),
        .rresp   (u_soc.u_impl.g_scu_mesi.scu_rresp),   .rlast   (u_soc.u_impl.g_scu_mesi.scu_rlast),
        .rvalid  (u_soc.u_impl.g_scu_mesi.scu_rvalid),  .rready  (u_soc.u_impl.g_scu_mesi.scu_rready)
    );

    axi_protocol_checker #(
        .CHECKER_NAME               ("soc_m1_post_arb"),
        .REQUIRE_SINGLE_OUTSTANDING (1'b0),
        .REQUIRE_W_AFTER_AW         (1'b0)
    ) u_chk_m1_arb (
        .clk     (clk), .rst_n (rst_n),
        .awid    (u_soc.u_impl.m1_awid),    .awaddr  (u_soc.u_impl.m1_awaddr),
        .awlen   (u_soc.u_impl.m1_awlen),   .awsize  (u_soc.u_impl.m1_awsize),
        .awburst (u_soc.u_impl.m1_awburst), .awlock  (u_soc.u_impl.m1_awlock),
        .awcache (u_soc.u_impl.m1_awcache), .awprot  (u_soc.u_impl.m1_awprot),
        .awvalid (u_soc.u_impl.m1_awvalid), .awready (u_soc.u_impl.m1_awready),
        .wdata   (u_soc.u_impl.m1_wdata),   .wstrb   (u_soc.u_impl.m1_wstrb),
        .wlast   (u_soc.u_impl.m1_wlast),   .wvalid  (u_soc.u_impl.m1_wvalid),
        .wready  (u_soc.u_impl.m1_wready),
        .bid     (u_soc.u_impl.m1_bid),     .bresp   (u_soc.u_impl.m1_bresp),
        .bvalid  (u_soc.u_impl.m1_bvalid),  .bready  (u_soc.u_impl.m1_bready),
        .arid    (u_soc.u_impl.m1_arid),    .araddr  (u_soc.u_impl.m1_araddr),
        .arlen   (u_soc.u_impl.m1_arlen),   .arsize  (u_soc.u_impl.m1_arsize),
        .arburst (u_soc.u_impl.m1_arburst), .arlock  (u_soc.u_impl.m1_arlock),
        .arcache (u_soc.u_impl.m1_arcache), .arprot  (u_soc.u_impl.m1_arprot),
        .arvalid (u_soc.u_impl.m1_arvalid), .arready (u_soc.u_impl.m1_arready),
        .rid     (u_soc.u_impl.m1_rid),     .rdata   (u_soc.u_impl.m1_rdata),
        .rresp   (u_soc.u_impl.m1_rresp),   .rlast   (u_soc.u_impl.m1_rlast),
        .rvalid  (u_soc.u_impl.m1_rvalid),  .rready  (u_soc.u_impl.m1_rready)
    );

    final begin
        $display("SCU_MESI_TELEMETRY snoops=%0d interventions=%0d upgrades=%0d",
                 u_soc.u_impl.g_scu_mesi.scu_stat_snoop_count,
                 u_soc.u_impl.g_scu_mesi.scu_stat_intervention_count,
                 u_soc.u_impl.g_scu_mesi.scu_stat_upgrade_count);
        if (u_soc.u_impl.g_scu_mesi.scu_stat_intervention_count > 0 &&
            u_soc.u_impl.g_scu_mesi.scu_stat_upgrade_count > 0) begin
            $display("SCU_MESI_TELEMETRY_PASS");
        end
        if (u_chk_scu_bridge.err_count == 0 && u_chk_m1_arb.err_count == 0) begin
            $display("FULL_SOC_AXI_CHECKERS_PASS");
        end else begin
            $display("FULL_SOC_AXI_CHECKERS_FAIL scu=%0d m1=%0d",
                     u_chk_scu_bridge.err_count, u_chk_m1_arb.err_count);
        end
    end

`ifdef TB_LINUX_BOOT
    // Behavioral external IEEE 802.3 Clause-22 MDIO PHY0 responder for Linux ethoc_mdio_probe
    reg [15:0] sim_mdio_phy0_reg;
    reg        sim_mdio_phy_out;
    always @(*) begin
        case (u_soc.u_impl.u_peripheral_subsystem.g_gateway_periphs.u_eth_mac.miiaddress[12:8])
            5'd0:    sim_mdio_phy0_reg = 16'h2100; // BMCR: 100Mbps Full Duplex
            5'd1:    sim_mdio_phy0_reg = 16'h782D; // BMSR: 100Base-TX FD, AN complete, Link UP
            5'd2:    sim_mdio_phy0_reg = 16'h001C; // PHYID1
            5'd3:    sim_mdio_phy0_reg = 16'hC816; // PHYID2
            5'd4:    sim_mdio_phy0_reg = 16'h01E1; // ADVERTISE
            5'd5:    sim_mdio_phy0_reg = 16'h45E1; // LPA
            default: sim_mdio_phy0_reg = 16'h0000;
        endcase
        if (u_soc.u_impl.u_peripheral_subsystem.g_gateway_periphs.u_eth_mac.miiaddress[4:0] == 5'd0)
            sim_mdio_phy_out = sim_mdio_phy0_reg[u_soc.u_impl.u_peripheral_subsystem.g_gateway_periphs.u_eth_mac.mii_bit_cnt[3:0]];
        else
            sim_mdio_phy_out = 1'b1;
    end
    initial begin
        force u_soc.u_impl.eth_mdio_i = sim_mdio_phy_out;
    end
`endif
`endif
`endif

endmodule

bind tb_mips_soc soc_legacy_observation_bind u_soc_legacy_observation_bind (
    .obs_if              (legacy_obs_if),
    // Phase B.3.c + Phase C.1 note: watch the pre-MMU virtual address
    // (mem_vaddr) rather than the post-translation PA (data_addr). Firmware
    // always writes the mailbox as VA 0xA000FFFC (kseg1 alias); the MMU may
    // later translate this to PA 0x0000FFFC once SOC_MMU_ENABLE=1 flips,
    // which would silently break the observation if we watched data_addr.
    .mailbox_valid       (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req &&
                          u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we &&
                          (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr == 32'ha000fffc)),
    .mailbox_wdata       (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata),
    .trace_pc            (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc),
    .cp0_except_req      (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_req),
    .cp0_except_code     (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code),
    .cp0_intr_req        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req),
    .cp0_exl             (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status[1]),
    .cp0_eret            (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret),
    .uart_tx_valid       (u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.psel &&
                          u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.penable &&
                          u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.pwrite &&
                          (u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.paddr[4:0] == 5'h00)),
    .uart_tx_data        (u_soc.u_impl.u_peripheral_subsystem.u_apb_uart.pwdata[7:0]),
    .core_global_stall   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.global_stall),
    .dcache_state        (`TB_DCACHE_PATH.state),
    .dcache_next_state   (`TB_DCACHE_PATH.next_state),
    .dcache_req_buf_addr (`TB_DCACHE_PATH.req_buf_addr),
    .dcache_req_buf_we   (`TB_DCACHE_PATH.req_buf_we),
    .dcache_uncacheable  (`TB_DCACHE_PATH.uncacheable),
    .dcache_awvalid      (`TB_DCACHE_PATH.awvalid),
    .dcache_wvalid       (`TB_DCACHE_PATH.wvalid),
    .dcache_bready       (`TB_DCACHE_PATH.bready)
);

`ifdef TB_RETIRE_TRACE
// Keep the standalone SoC top on the same architectural retire schema used by
// the UVM wrapper. This bind is intentionally verification-only and does not
// alter the RTL datapath or the production top.
bind tb_mips_soc soc_observation_bind u_soc_retire_observation_bind (
    .obs_if               (retire_obs_if),
    .retire_schema        (32'h00010000),
    .retire_valid         (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_valid),
    .retire_stall         (!u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_mem_bundle_advance),
    .retire_rob_alloc     (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_alloc_fire),
    .retire_rob_commit    (!u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_stall &&
                           u_soc.u_impl.u_core_subsystem.u_core.u_cpu.rob_head_ready),
    .retire_rob_flush     (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.flush_mem_wb),
    .retire_fpu_mem_load  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_mem_lwc1_commit ||
                           u_soc.u_impl.u_core_subsystem.u_core.u_cpu.fpu_mem_ldc1_commit),
    .retire_pc            (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_pc),
    .retire_instr         (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst),
    .retire_next_pc       (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_next_pc),
    .retire_gpr_we        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_reg_write &&
                           u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_commit_valid &&
                           !(u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req &&
                             u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid) &&
                           (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr != 5'd0)),
    .retire_gpr_addr      (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_waddr),
    .retire_gpr_data      (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_wdata),
    .retire_gpr_state     (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ctx_save_gpr),
    .retire_hilo_state    ({u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_ex_stage.u_mips_mdu.hi_out,
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_ex_stage.u_mips_mdu.lo_out}),
    .retire_mdu_done      (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_ex_stage.mdu_done),
    .retire_mdu_op        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_ex_stage.u_mips_mdu.op_r),
    .retire_cp0_we        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_we &&
                           u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_commit_valid &&
                           !(u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req &&
                             u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_arch_valid)),
    .retire_cp0_addr      (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rd_addr),
    .retire_cp0_sel       (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_cp0_sel),
    .retire_cp0_data      (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ex_out),
    .retire_fpr_state     (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ctx_save_fpr),
    .retire_fpr_hi_state  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ctx_save_fpr_hi),
    .retire_fpr_fr        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.cpu_fpu_fr),
    .retire_fcsr_state    (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ctx_save_fcsr),
    .retire_mem_valid     (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_mem_read_trace ||
                           u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_mem_write_trace),
    .retire_mem_read      (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_mem_read_trace),
    .retire_mem_write     (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_mem_write_trace),
    // SC reuses wb_ex_out for the architectural success flag.  Preserve the
    // effective address in the retire trace so system-mode differential sees
    // the same memory transaction as QEMU.
    .retire_mem_addr      (((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst[31:26] == 6'b111000)) ?
                           ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.sc_trace_addr != 32'd0) ?
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.sc_trace_addr :
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.lladdr_visible) :
                           u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_ex_out),
    .retire_mem_wdata     ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst[31:26] == 6'b101000) ?
                           {24'd0, u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_val_rt[7:0]} :
                           ((u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_inst[31:26] == 6'b101001) ?
                            {16'd0, u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_val_rt[15:0]} :
                            u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_val_rt)),
    .retire_mem_be        (4'b1111),
    .retire_mem_rdata     (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_rdata_selected),
    .retire_except        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_req),
    .retire_except_code   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_except_code),
    .retire_bd            (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_bd),
    .retire_eret          (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret),
    .mailbox_valid        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_req &&
                           u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_we &&
                           (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.mem_vaddr == 32'ha000fffc)),
    .mailbox_wdata        (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.data_wdata),
    .ex_reg_write         (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_reg_write),
    .ex_pc                (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.ex_pc_plus_8 - 32'd8),
    .jtag_axi_state       (u_soc.u_impl.u_debug_subsystem.u_jtag_debug_top.axi_state),
    .cpu_cp0_except_req   (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_req),
    .cpu_cp0_except_code  (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code),
    .cpu_cp0_intr_req     (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.intr_req),
    .cpu_cp0_eret         (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.wb_is_eret),
    .cpu_cp0_exl          (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status[1]),
    .cpu_cp0_epc          (u_soc.u_impl.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc)
);
`endif
