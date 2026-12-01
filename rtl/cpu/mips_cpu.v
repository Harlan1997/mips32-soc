// =============================================================================
// File Name: mips_cpu.v
// Design:    MIPS32 CPU Core Pipeline Integration (Full)
// Author:    Antigravity
// =============================================================================

`include "soc_config.vh"

module mips_cpu #(
    parameter ENABLE_VEIC = 1'b0,
    parameter [9:0] CPUNUM = 10'd0,
    parameter ENABLE_PERF_COUNTERS = (`SOC_PERF_COUNTERS != 0)
) (
    input  wire        clk,
    input  wire        rst_n,
    
    // Instruction Cache Interface (to be connected to icache)
    output wire        inst_req,
    output wire [31:0] inst_addr,
    // MIPS C=2 instruction references bypass the line-filling I-cache.
    output wire        inst_uncacheable,
    input  wire        inst_addr_ok,
    input  wire        inst_data_ok,
    input  wire        inst_bus_error,
    // I-cache refill failure; kept separate from an ordinary IBE response.
    input  wire        inst_cache_error,
    input  wire [31:0] inst_rdata,
    
    // Data Cache Interface (to be connected to dcache)
    output wire        data_req,
    output wire [3:0]  data_req_id,
    output wire        data_we,
    output wire [31:0] data_addr,
    output wire [31:0] data_wdata,
    output wire [3:0]  data_be,
    output wire        data_uncacheable,
    // LL/SC must retain the blocking cache's reservation/response ordering.
    output wire        data_atomic,
    output wire        data_cache_op_valid,
    output wire [4:0]  data_cache_op,
    output wire [31:0] data_cache_op_addr,
    // CACHE I-cache invalidate and index-tag operations are routed by mips_core.
    // The raw operation and completion remain on the existing maintenance
    // handshake so the pipeline/CP0 ordering contract is unchanged.
    output wire        data_cache_op_is_icache,
    input  wire        data_cache_op_done,
    input  wire        data_cache_op_error,
    input  wire        data_addr_ok,
    input  wire        data_data_ok,
    input  wire [3:0]  data_resp_id,
    input  wire        data_bus_error,
    // Cached D-side refill/writeback failure; uncached errors remain DBE.
    input  wire        data_cache_error,
    input  wire [31:0] data_cache_tag_rdata,
    output wire [31:0] data_cache_tag_wdata,
    input  wire [31:0] data_rdata,
    
    input  wire [5:0]  ext_int,
    input  wire        tlb_inv_en,
    input  wire [18:0] tlb_inv_vpn2,
    input  wire [7:0]  tlb_inv_asid,
    input  wire [1:0]  tlb_inv_scope,
    input  wire [5:0]  tlb_inv_wired_floor,
    input  wire        sim_exception_req,
    input  wire [4:0]  sim_exception_code,
    input  wire [7:0]  external_vec_id,
    // A peer successful store invalidates reservations in the same cache line.
    input  wire        coh_snoop_valid,
    input  wire [31:0] coh_snoop_addr,

    input  wire        ctx_save_req,
    output wire        ctx_save_done,
    output wire [31:0] ctx_save_pc,
    output wire [31:0] ctx_save_status,
    output wire [7:0]  ctx_save_asid,
    output wire [31:0] ctx_save_ptebase,
    output wire [31:0] ctx_save_srsctl,
    output wire [31:0] ctx_save_userlocal,
    output wire [1023:0] ctx_save_gpr,
    output wire [16383:0] ctx_save_srs_gpr,
    output wire [1023:0] ctx_save_fpr,
    // FR=1 exposes one 64-bit architectural register per index.  Keep the
    // upper words in the context image so a task switch cannot lose them.
    output wire [1023:0] ctx_save_fpr_hi,
    output wire [31:0] ctx_save_fcsr,
    input  wire        ctx_restore_req,
    input  wire [31:0] ctx_restore_pc,
    input  wire [31:0] ctx_restore_status,
    input  wire [7:0]  ctx_restore_asid,
    input  wire [31:0] ctx_restore_ptebase,
    input  wire        ctx_restore_ptebase_valid,
    input  wire [31:0] ctx_restore_srsctl,
    input  wire [31:0] ctx_restore_userlocal,
    input  wire [1023:0] ctx_restore_gpr,
    input  wire [16383:0] ctx_restore_srs_gpr,
    input  wire [3:0]  ctx_restore_set,
    input  wire [1023:0] ctx_restore_fpr,
    input  wire [1023:0] ctx_restore_fpr_hi,
    input  wire [31:0] ctx_restore_fcsr,
    output wire        ctx_restore_ack,

    input  wire        hardware_walker_enable,
    input  wire [31:0] hardware_walker_ptbr,
    output wire        ptw_mem_valid,
    output wire [31:0] ptw_mem_addr,
    output wire        ptw_mem_write_valid,
    output wire [31:0] ptw_mem_write_addr,
    output wire [31:0] ptw_mem_write_data,
    input  wire        ptw_mem_ready,
    input  wire [31:0] ptw_mem_rdata,
    input  wire        ptw_mem_error,
    input  wire        ptw_mem_write_ready,
    input  wire        ptw_mem_write_error,
    output wire        ptw_fault_valid,
    output wire [2:0]  ptw_fault_code,
    // Pulses when the externally requested TLB invalidation is consumed by
    // CP0/TLB on this CPU instance.  The SoC shootdown mailbox uses this as
    // the target-side ACK boundary.
    output wire        tlb_inv_applied,
    
    // Pipeline controls
    output wire        debug_stall,
    output wire        debug_flush,
    output wire [31:0] perf_cycle_count,
    output wire [31:0] perf_retire_count,
    output wire [31:0] perf_icache_miss_count,
    output wire [31:0] perf_dcache_miss_count,
    output wire [31:0] perf_branch_mispredict_count,
    output wire [31:0] perf_mdu_stall_count,
    // Invalidates any in-flight instruction-cache lookup on a precise
    // redirect. The cache drains an already-issued AXI burst before restart.
    output wire        inst_flush
);

    // =========================================================================
    // Pipeline Control Signals
    // =========================================================================
    wire [31:0] cp0_ptebase;
    wire stall_req_if;
    wire stall_req_id_raw;
    wire stall_req_id;
    wire stall_req_mem;
    wire mdu_ready;
    wire rob_backpressure;
    wire rob_head_ready;
    wire rob_busy;
    wire [1:0] rob_alloc_tag;
    wire rob_alloc_ready;
    wire [1:0] rob_retire_tag;
    wire [31:0] wb_pc_plus_8;
    wire [31:0] ex_inst;
    // Forward declarations used by interrupt priority logic.  Their
    // combinational definitions are kept next to the IF/MEM fault logic.
    wire        if_fault_req;
    wire        dmem_translation_fault;
    wire        mem_mem_read;
    wire        mem_mem_write;
    wire [2:0]  mem_mem_op;
    wire [31:0] mem_ex_out_wb;
    wire        mem_cache_op_valid;
    wire [31:0] mem_inst;
    // WB memory metadata is also part of the D-fault owner identity. Declare
    // it with the other forward references because the owner token is formed
    // before the retirement-buffer wiring below.
    wire        wb_mem_write_trace;
    wire        mem_unaligned_double_mem = (`SOC_FPU_ENABLE != 0) &&
                                           (mem_inst[31:26] == 6'b010011) &&
                                           (mem_inst[5:0] == 6'h05 ||
                                            mem_inst[5:0] == 6'h0d);
    wire        mem_double_mem = (`SOC_FPU_ENABLE != 0) &&
                                 ((mem_inst[31:26] == 6'b110101) ||
                                  (mem_inst[31:26] == 6'b111101) ||
                                  ((mem_inst[31:26] == 6'b010011) &&
                                   (mem_inst[5:0] == 6'h01 ||
                                    mem_inst[5:0] == 6'h09)) ||
                                  mem_unaligned_double_mem);
    wire [1:0]  mem_double_phase;
    wire        mem_done;
    wire        dmem_request_blocked;
    wire        id_is_wait;
    wire data_req_raw;
    wire data_addr_ok_effective;
    reg  [3:0] nb_load_busy;
    reg  [4:0] nb_load_rd [0:3];
    wire tagged_data_response = (`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                                (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                                (`SOC_ROB_FIFO_ENABLE != 0) &&
                                data_data_ok && data_resp_id[3];
    // Tagged late responses are consumed by the ROB, not by the instruction
    // currently occupying MEM.  Keeping a separate current-transaction
    // handshake prevents an older load response from completing a legacy
    // store or a newer load.
    wire data_data_ok_current = data_data_ok && !tagged_data_response;
    // A two-word COP1 access must also freeze the upstream pipeline on the
    // response cycles.  Otherwise ID/EX can advance the successor while
    // EX/MEM is still consuming the second beat, dropping that successor.
    wire double_response_stall = mem_double_mem && data_data_ok_current &&
                                  !mem_done;
    wire data_bus_error_current = data_bus_error && !tagged_data_response;
    wire data_cache_error_current = data_cache_error && !tagged_data_response;
    
    // Global stall if IF, MEM, or MDU stalls. Keep the ROB backpressure term
    // separate so the allocation event below can be defined without a
    // combinational self-dependency: the FIFO must stop a pipeline advance,
    // but it must not make an already-held EX/MEM instruction look newly
    // retired on every cycle.
    reg ptw_busy;
    reg ptw_refill_pending;
    reg ptw_fault_pending;
    reg ptw_fault_is_data;
    reg wait_state;
    reg [31:0] wait_resume_pc;
    wire walker_d_stall;
    wire context_active = (ctx_save_req === 1'b1) | (ctx_restore_req === 1'b1);
    wire global_stall_pre_rob = stall_req_if | stall_req_mem | double_response_stall |
                                ~mdu_ready |
                                context_active | ptw_busy | ptw_refill_pending |
                                walker_d_stall | wait_state;
    wire global_stall = global_stall_pre_rob | rob_backpressure;

    // WAIT is retired before entering the suspended state.  The CP0 interrupt
    // request remains combinational, so a pending enabled interrupt can wake
    // the core even though ordinary pipeline movement is frozen.
    // Exceptions
    wire wb_except_req;
    wire wb_valid;
    wire [4:0] wb_except_code;
    wire wb_except_is_tlb_refill;
    wire wb_tlb_refill_exception = wb_except_req & wb_except_is_tlb_refill;
    wire wb_is_eret;
    wire        intr_req;
    wire        cp0_exl;
    wire exception_flush;
    wire [31:0] epc_out;
    wire [31:0] wb_inst;
    wire [31:0] wb_val_rt;
    wire        wb_reg_write;
    wire [1:0]  wb_mem_to_reg;
    wire [3:0]  srs_current_set;
    wire [3:0]  srs_previous_set;
    wire        srs_shadow_we;
    wire [3:0]  srs_shadow_wset = srs_previous_set;
    wire [4:0]  srs_shadow_waddr = wb_inst[15:11];
    wire [31:0] srs_shadow_wdata = wb_val_rt;
    // These pipeline nets are assigned by the stage registers below but
    // participate in the earlier asynchronous-interrupt arbitration.
    wire [31:0] id_pc_plus_4;
    wire [31:0] ex_pc_plus_8;
    wire [31:0] mem_pc_plus_8;
    wire        id_bd;
    wire        irq_id_gpr_write;
    wire        irq_ex_gpr_write;
    wire [4:0]  irq_id_waddr;
    wire [4:0]  irq_ex_waddr;
    wire        irq_mem_gpr_write;
    wire [4:0]  irq_mem_waddr;
    wire        irq_wb_gpr_write;
    wire [4:0]  irq_wb_waddr;
    wire        wb_bd;
    wire        linux_irq_restart_hazard;
    wire        mem_is_control_transfer;
    wire        ex_is_control_transfer;
    wire [31:0] id_pc = id_pc_plus_4 - 32'd4;
    wire [31:0] ex_pc = ex_pc_plus_8 - 32'd8;
    wire [31:0] mem_pc = mem_pc_plus_8 - 32'd8;
    wire        mem_flush_valid = (mem_pc_plus_8 != 32'd0);
    wire        ex_flush_valid  = (ex_pc_plus_8 != 32'd0);
    wire        id_flush_valid  = (id_pc_plus_4 != 32'd0);
    assign mem_is_control_transfer =
        (mem_inst[31:26] == 6'b000001) ||
        (mem_inst[31:26] == 6'b000010) ||
        (mem_inst[31:26] == 6'b000011) ||
        ((mem_inst[31:26] >= 6'b000100) &&
         (mem_inst[31:26] <= 6'b000111)) ||
        ((mem_inst[31:26] == 6'b000000) &&
         ((mem_inst[5:0] == 6'b001000) ||
          (mem_inst[5:0] == 6'b001001)));
    assign ex_is_control_transfer =
        (ex_inst[31:26] == 6'b000001) ||
        (ex_inst[31:26] == 6'b000010) ||
        (ex_inst[31:26] == 6'b000011) ||
        ((ex_inst[31:26] >= 6'b000100) &&
         (ex_inst[31:26] <= 6'b000111)) ||
        ((ex_inst[31:26] == 6'b000000) &&
         ((ex_inst[5:0] == 6'b001000) ||
          (ex_inst[5:0] == 6'b001001)));
    
    // Exception PC redirection
    wire sim_exception_active = (sim_exception_req === 1'b1);
    // The ROB's wb_valid pulse is the sole ownership token for the registered
    // WB bundle.  In particular, wb_except_req and wb_is_eret are payload
    // fields, not independent valid signals: a stalled/empty FIFO may retain
    // those fields from a prior cycle while wb_valid is already low.  Treating
    // retained payload as an architectural event can flush a younger MEM
    // operation with an unrelated exception (and can repeatedly enter the
    // exception vector).  Both the legacy and FIFO ROBs assert wb_valid when
    // a bundle is actually committed, so CP0 and redirect logic must use that
    // transaction boundary.
    wire wb_arch_valid = wb_valid;
    // EXL suppresses CP0 state overwrite inside mips_cp0, but it must not
    // suppress the architectural redirect: nested synchronous faults (the
    // product refill ROM deliberately uses SYSCALL to enter its general
    // handler) still need to reach the general vector.  wb_arch_valid is the
    // precise-retirement guard against replaying a flushed fault.
    wire effective_except_req = (wb_except_req && wb_arch_valid) |
                                sim_exception_active;
    // A delay-slot interrupt restarts at the branch PC and re-executes the
    // slot after ERET. Keep the WB bundle visible for EPC/BD bookkeeping,
    // but suppress its architectural side effects on that edge so a slot
    // GPR write cannot change the replayed branch condition. This rollback
    // behavior is opt-in: the default blocking Linux path retains its
    // established WB contract, while the focused rollback gate enables the
    // stricter replay semantics explicitly.
    wire wb_interrupt_delay_slot_commit;
    wire wb_commit_valid = wb_arch_valid &&
                            ((`SOC_DELAY_SLOT_ROLLBACK_ENABLE == 0) ||
                             !wb_interrupt_delay_slot_commit);
    wire [4:0] effective_except_code = sim_exception_active ? sim_exception_code : wb_except_code;
    // Decode DI/EI at the architectural WB boundary. These signals are
    // declared before interrupt arbitration because an EI commit must not
    // accept a pending interrupt on the same edge.  EI needs a separate
    // candidate signal: wb_commit_valid is itself suppressed when an IRQ
    // lands in a delay slot, and feeding that final signal back into
    // interrupt_accept would create a combinational loop
    // (wb_commit_valid -> wb_ei -> interrupt_accept -> delay-slot commit).
    wire wb_ei_candidate = wb_arch_valid && wb_reg_write &&
                           (wb_mem_to_reg == 2'b11) &&
                           (wb_inst[31:26] == 6'b010000) &&
                           (wb_inst[25:21] == 5'b01011) &&
                           (wb_inst[15:11] == 5'd12) &&
                           (wb_inst[10:6] == 5'd0) && wb_inst[5];
    wire wb_di = wb_commit_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) &&
                 (wb_inst[31:26] == 6'b010000) &&
                 (wb_inst[25:21] == 5'b01011) &&
                 (wb_inst[15:11] == 5'd12) &&
                 (wb_inst[10:6] == 5'd0) && !wb_inst[5];
    wire wb_ei = wb_ei_candidate;
    // MIPS Cause.CE identifies the coprocessor that raised CpU.  The
    // pipeline retains the faulting instruction through WB, so the opt-in
    // COP1 unusable path can report CE=1 without affecting CP0/RI traps.
    wire wb_is_cp1_encoding = (wb_inst[31:26] == 6'b010001) ||
                              (wb_inst[31:26] == 6'b010011) ||
                              (wb_inst[31:26] == 6'b110001) ||
                              (wb_inst[31:26] == 6'b110101) ||
                              (wb_inst[31:26] == 6'b111001) ||
                              (wb_inst[31:26] == 6'b111101) ||
                              ((wb_inst[31:26] == 6'b000000) &&
                               (wb_inst[5:0] == 6'b000001));
    wire [1:0] effective_except_ce = (!sim_exception_active &&
                                      effective_except_code == 5'h0B &&
                                      wb_is_cp1_encoding) ? 2'b01 : 2'b00;
    // A tagged load must retire before an asynchronous interrupt can flush
    // the pipeline. Otherwise the handler may observe a pre-load register
    // value while the response is still in the ROB.
    wire interrupt_accept = intr_req &&
                            // EI updates Status.IE in CP0 at this same
                            // retirement edge. Do not accept the pending IRQ
                            // from the pre-update pipeline state; otherwise
                            // an EI immediately followed by EHB can be
                            // interrupted before EI has architecturally
                            // completed (Linux die() relies on this boundary).
                            !wb_ei &&
                            // A synchronous address/translation fault is
                            // already the oldest architectural event.  Do
                            // not let a timer or external IRQ flush it from
                            // IF/MEM before it reaches WB; otherwise the
                            // faulting instruction retries forever and the
                            // handler never gets a chance to refill TLB.
                            !if_fault_req &&
                            !dmem_translation_fault &&
                            // WAIT must reach retirement before a pending
                            // interrupt is accepted.  Otherwise the interrupt
                            // can preempt the instruction in an earlier stage
                            // and leave WAIT with no wakeup source.  After the
                            // WAIT has retired, wait_state intentionally holds
                            // its WB bundle while the interrupt request remains
                            // combinational; reject only the pre-retirement
                            // WB occurrence so a timer IRQ can wake the core.
                            !(id_is_wait || ex_inst == 32'h42000020 ||
                              mem_inst == 32'h42000020 ||
                              (!wait_state && wb_valid && wb_arch_valid &&
                               wb_inst == 32'h42000020)) &&
                            // An interrupt sampled while an uncached or
                            // blocking load/store is still in MEM can race
                            // the response edge.  `stall_req_mem` alone is
                            // insufficient here: on an address-accepted
                            // request it can be low for one cycle even though
                            // the cache still owns the transaction and the
                            // load has not reached architectural retirement.
                            // Keep the IRQ behind the complete MEM handshake;
                            // the following cycle is the first precise point
                            // at which the request can no longer be flushed.
                            !stall_req_mem &&
                            !data_req_raw &&
                            // A response cycle only marks the legacy MEM
                            // bundle done; the instruction still has to cross
                            // MEM/WB on the next edge.  Do not accept an IRQ
                            // in that boundary or flush the completed load
                            // before its architectural writeback.  Tagged
                            // nonblocking loads are covered by the ROB guard
                            // below and leave MEM before their response.
                            !(mem_mem_read || mem_mem_write ||
                              mem_cache_op_valid) &&
                            // If a control transfer is in EX and its delay
                            // slot is in ID, an older ordinary MEM
                            // instruction must reach WB before the IRQ can
                            // flush the pipe.  Otherwise a precise
                            // branch-delay EPC is recorded, but the older
                            // instruction's architectural write is lost;
                            // Linux then returns with a stale argument
                            // register and faults inside the callee.
                            ((`SOC_DELAY_SLOT_ROLLBACK_ENABLE == 0) ||
                             !((mem_flush_valid && ex_flush_valid &&
                                id_flush_valid && !mem_is_control_transfer &&
                                ex_is_control_transfer && id_bd &&
                                (id_pc == (ex_pc + 32'd4))))) &&
                            // In the default blocking path, a committed WB
                            // delay-slot token is the last precise evidence
                            // that a control transfer is completing.  Its
                            // producer metadata can already be gone after a
                            // replay, so accepting the IRQ here would treat
                            // the slot as a sequential instruction and resume
                            // at the post-slot address.  Let the branch pair
                            // retire, then accept the still-pending IRQ on the
                            // following edge.  The opt-in rollback path keeps
                            // its explicit delay-slot replay behavior.
                            !((`SOC_DELAY_SLOT_ROLLBACK_ENABLE == 0) &&
                              wb_arch_valid && wb_bd) &&
                            // An asynchronous Linux IRQ must not flush an
                            // older producer for registers whose restart
                            // windows are known to be non-replay-safe.  The
                            // The v0 canary load, a2 argument, and __bzero's
                            // t1 bound setup all lose architectural state
                            // when restarted before writeback.
                            // Defer the IRQ while a known restart-sensitive
                            // producer is still in flight.  The guard is
                            // owner-scoped to the valid pipeline bundle and
                            // only covers the registers whose Linux replay
                            // windows have been proven unsafe.
`ifndef SOC_DISABLE_LINUX_IRQ_RESTART_HAZARD
                            !linux_irq_restart_hazard &&
`endif
                            !((`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                              (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                              (`SOC_ROB_FIFO_ENABLE != 0) &&
                              ((|nb_load_busy) || rob_busy));

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wait_state <= 1'b0;
            wait_resume_pc <= 32'd0;
        end
        else if (interrupt_accept || ctx_restore_req || exception_flush)
            wait_state <= 1'b0;
        else if (wb_valid && wb_arch_valid &&
                 wb_inst == 32'h42000020) begin
            wait_state <= 1'b1;
            wait_resume_pc <= wb_pc_plus_8 - 32'd4;
        end
    end
    // EJTAG 4.10 Debug Unit forward wires (active only when SOC_EJTAG_ENABLE is defined)
    wire        ejtag_debug_mode;
    wire        ejtag_debug_exc_req;
    wire        ejtag_deret_valid;
    wire        ejtag_deret_illegal;
    wire        ejtag_cp0_reg_hit;
    wire [31:0] ejtag_cp0_rdata;
    wire [31:0] ejtag_depc_out;
    wire        ejtag_redirect = ejtag_debug_exc_req || ejtag_deret_valid;
    wire [31:0] ejtag_vec_base = ((`SOC_PRODUCT_BOOT_ENABLE != 0) || (`SOC_LINUX_BOOT_ENABLE != 0)) ?
                                 32'hBFC0_0480 : 32'h0000_0480;
    wire [31:0] ejtag_redirect_pc = ejtag_deret_valid ? ejtag_depc_out : ejtag_vec_base;

    wire sync_exception_flush = effective_except_req |
                                (wb_is_eret && wb_commit_valid) |
                                ejtag_redirect;
    assign exception_flush = sync_exception_flush |
                            interrupt_accept;
    wire [31:0] ebase_out;
    wire        cp0_bev;
    wire        cp0_vint_enabled;
    wire [31:0] cp0_vint_offset;
    wire [3:0]  cp0_vint_srs_set;
    wire [31:0] cp0_taglo;
    wire [31:0] cp0_taghi;
    // LL/SC reservation state. A peer store clears a reservation at line
    // granularity, matching the coherency write-invalidate contract.
    reg         ll_reservation_valid;
    reg [31:0]  ll_reservation_addr;
    // LLAddr is an architectural diagnostic view of the virtual LL address;
    // the reservation itself is physical so MMU aliases cannot bypass snoops.
    reg [31:0]  lladdr_visible;
    // Retire tracing needs the SC address separately because wb_ex_out is
    // architecturally reused for the SC success result.
    reg [31:0]  sc_trace_addr;
    // A synchronous WB exception always takes precedence over an interrupt;
    // only an accepted interrupt may use the Cause.IV vector table.
    wire take_interrupt = interrupt_accept &&
                          !ejtag_debug_mode &&
                          !(wb_except_req && wb_arch_valid && !cp0_exl) &&
                          !(wb_is_eret && wb_arch_valid);
    wire wb_cache_error_exception = wb_except_req && wb_arch_valid &&
                                    (wb_except_code == 5'h1E);
    // MMU-enabled prototype firmware is linked in kseg0 so reset and the
    // general exception handler remain executable before software has created
    // any useg TLB entry. Product boot follows the CP0 bootstrap/general-vector
    // contract. TLB refill is distinct from Invalid even though both report
    // TLBL/TLBS; its sideband survives the pipeline to select the refill slot.
    wire [31:0] veic_offset = 32'h0000_0200 + ({24'd0, external_vec_id} << 5);
    // MIPS32 R2: EBase[11:0] holds CPUNum (read-only) and must be masked to 0
    // when forming 4KB-aligned exception vector addresses.
    wire [31:0] ebase_base = {ebase_out[31:12], 12'h000};
    wire [31:0] sync_exception_vector = ejtag_redirect ? ejtag_redirect_pc :
                                  (wb_is_eret && wb_commit_valid) ? epc_out :
                                  ((`SOC_PRODUCT_BOOT_ENABLE != 0) ||
                                   (`SOC_LINUX_BOOT_ENABLE != 0)) ?
                                  (cp0_bev ? (wb_cache_error_exception ? 32'hBFC0_0100 :
                                              wb_tlb_refill_exception ? 32'hBFC0_0200 : 32'hBFC0_0380) :
                                             (wb_cache_error_exception ? (ebase_base + 32'h0000_0100) :
                                              wb_tlb_refill_exception ? ebase_base :
                                              (ebase_base + 32'h0000_0180))) :
                                  (`SOC_MMU_BOOTSTRAP_ENABLE != 0) ? 32'h8000_0180 :
                                  32'h0000_0180;
    wire [31:0] exception_vector = ejtag_redirect ? ejtag_redirect_pc :
                                  (wb_is_eret && wb_commit_valid) ? epc_out :
                                  ((`SOC_PRODUCT_BOOT_ENABLE != 0) ||
                                   (`SOC_LINUX_BOOT_ENABLE != 0)) ?
                                  (cp0_bev ? (wb_cache_error_exception ? 32'hBFC0_0100 :
                                              wb_tlb_refill_exception ? 32'hBFC0_0200 : 32'hBFC0_0380) :
                                             (wb_cache_error_exception ? (ebase_base + 32'h0000_0100) :
                                              wb_tlb_refill_exception ? ebase_base :
                                              ((take_interrupt && ENABLE_VEIC && (external_vec_id != 8'hff)) ?
                                               (ebase_base + veic_offset) :
                                              ((take_interrupt && cp0_vint_enabled) ?
                                               (ebase_base + cp0_vint_offset) :
                                               (ebase_base + 32'h0000_0180))))) :
                                  (`SOC_MMU_BOOTSTRAP_ENABLE != 0) ? 32'h8000_0180 :
                                  32'h0000_0180;
    
    // ID stage outputs (for flush logic)
    wire        id_branch_taken;
    wire        id_branch_likely_annul;
    wire        id_branch_likely_taken;
    wire        id_fpu_branch_invert;
    wire [31:0] id_branch_target;
    wire        id_jump_taken;
    wire [31:0] id_jump_target;
    wire        id_control_valid;
    wire        id_control_taken;
    wire [31:0] id_control_target;
    wire [1:0]  id_control_type;
    wire        bpu_predict_hit;
    wire        bpu_predict_taken;
    wire [31:0] bpu_predict_target;
    wire [1:0]  bpu_predict_type;
    wire        id_bpu_valid;
    wire        id_bpu_taken;
    wire [31:0] id_bpu_target;
    wire [1:0]  id_bpu_type;
    wire        bpu_mispredict;
    wire [31:0] bpu_actual_next_pc = id_branch_likely_annul ? (id_pc_plus_4 + 32'd4) :
                                     (id_control_taken ? id_control_target : id_pc_plus_4);
    wire [31:0] bpu_predicted_next_pc = id_bpu_taken ? id_bpu_target :
                                        id_pc_plus_4;
    assign bpu_mispredict = (`SOC_BPU_ENABLE != 0) && id_control_valid &&
                            id_bpu_valid &&
                            (bpu_actual_next_pc != bpu_predicted_next_pc);

    mips_perf_counters u_perf_counters (
        .clk(clk), .rst_n(rst_n), .enable(ENABLE_PERF_COUNTERS), .clear(1'b0),
        // `wb_valid` is the registered one-cycle architectural commit pulse
        // from either the legacy ROB or the opt-in nonblocking retirement
        // FIFO.  Counting ID validity would include instructions later
        // flushed by an exception, branch recovery, or reset/restore.
        .retire_event(wb_valid),
        .icache_miss_event(inst_req && inst_addr_ok && !inst_data_ok),
        .dcache_miss_event(data_req && data_addr_ok && !data_data_ok_current),
        .branch_mispredict_event(bpu_mispredict),
        .mdu_stall_event(!mdu_ready),
        .cycle_count(perf_cycle_count), .retire_count(perf_retire_count),
        .icache_miss_count(perf_icache_miss_count),
        .dcache_miss_count(perf_dcache_miss_count),
        .branch_mispredict_count(perf_branch_mispredict_count),
        .mdu_stall_count(perf_mdu_stall_count)
    );

    
    // WB stage signals (for ID regfile write)
    wire [4:0]  wb_waddr;
    wire [4:0]  wb_rd_addr;
    wire [4:0]  wb_cp0_raddr;
    wire [31:0] wb_wdata;

    // PC and IF/ID stall if global_stall or load-use hazard
    wire stall_pc = global_stall | stall_req_id;
    
    // IF flush on exception/eret
    wire if_flush = exception_flush | ctx_restore_req;
    assign inst_flush = if_flush;
    
    // Ordinary branches retain their architectural delay slot.  A not-taken
    // branch-likely is the exception: the already-fetched slot must be
    // annulled, while the current branch itself continues into ID/EX.
    // Gate branch-likely IF/ID flush with ~(global_stall | stall_req_id) so a
    // branch-likely held in ID behind a MEM/MDU/IF or ID-hazard stall is never
    // erased before ID/EX accepts it.
    wire if_id_flush = exception_flush | ctx_restore_req |
                        ((id_branch_likely_annul | id_branch_likely_taken) &
                         ~global_stall & ~stall_req_id);
    
    // ID/EX flushes (inserts bubble) if load-use hazard occurs without global stall, or on exception
    wire flush_id_ex = (stall_req_id & ~global_stall) | exception_flush | ctx_restore_req;
    
    // EX/MEM and MEM/WB flush on exception
    wire flush_ex_mem = exception_flush | ctx_restore_req;
    wire flush_mem_wb = exception_flush | ctx_restore_req;
    
    assign debug_stall = global_stall;
    assign debug_flush = if_id_flush;

    // IF stage outputs
    wire [31:0] if_pc_plus_4;
    wire        if_adel_exception;

    // Phase B.3.c: MMU translation intermediate wires. Stages drive VA; MMU
    // combinationally translates to the PA that leaves the CPU boundary.
    wire [31:0] if_vaddr;
    wire [31:0] if_vaddr_normal;
    // Pre-IRQ fetch virtual address used for I-MMU translation and fault
    // detection so that interrupt_accept -> exception_flush -> if_vaddr does
    // not form a combinational loop back through mmu_i_ok -> if_fault_req.
    wire [31:0] if_vaddr_pre_irq = sync_exception_flush ? sync_exception_vector : if_vaddr_normal;
    wire [31:0] mem_vaddr;
    wire [31:0] mem_access_addr;
    wire [31:0] mmu_i_pa;
    wire [31:0] mmu_d_pa;
    wire [2:0]  mmu_i_cache_attr;
    wire [2:0]  mmu_d_cache_attr;
    wire        mmu_i_ok;
    wire        mmu_d_ok;
    wire [2:0]  mmu_i_fault_type;
    wire [2:0]  mmu_d_fault_type;
    wire [7:0]  cp0_asid;
    wire [2:0]  cp0_config_k0;
    // Phase B.4: effective privilege from CP0 (combinational readback)
    wire        cpu_kernel_mode;
    wire        cpu_supervisor_mode;
    // The privilege state is updated at the same edge that accepts a
    // synchronous exception, but the redirected vector is fetched before that
    // edge. Keep the I-side translation in kernel mode during that redirect
    // cycle (excluding ERET, whose target is the returning context's PC).
    // Interrupt redirects bypass u_mmu_i directly via irq_vec_pa below so
    // interrupt_accept cannot feed back into u_mmu_i -> if_fault_req.
    wire        mmu_i_kernel_mode = cpu_kernel_mode ||
                                    (sync_exception_flush &&
                                     !(wb_is_eret && wb_commit_valid));
    wire        mmu_i_supervisor_mode = cpu_supervisor_mode && !sync_exception_flush;
    wire        cpu_cu0;
    wire        cpu_cu1;
    wire        cpu_fpu_fr;
    wire        cpu_reverse_endian;
    wire [31:0] cpu_hwrena;
    wire [31:0] mmu_ilookup_va;
    wire        mmu_ilookup_hit;
    wire        mmu_ilookup_multi_hit;
    wire        mmu_ilookup_v;
    wire        mmu_ilookup_d;
    wire [2:0]  mmu_ilookup_c;
    wire [19:0] mmu_ilookup_pfn;
    wire [31:0] mmu_dlookup_va;
    wire        mmu_dlookup_hit;
    wire        mmu_dlookup_multi_hit;
    wire        mmu_dlookup_v;
    wire        mmu_dlookup_d;
    wire [2:0]  mmu_dlookup_c;
    wire [19:0] mmu_dlookup_pfn;
    // Translation is requested from the MEM-stage operation itself rather
    // than from data_req.  data_req is intentionally suppressed below when
    // translation fails, so deriving the MMU request from it would hide the
    // fault and deadlock the pipeline waiting for data_data_ok.
    wire dmem_translate_req;

    wire hw_walker_i_miss = (hardware_walker_enable === 1'b1) &&
                             inst_req && !mmu_i_ok &&
                             (mmu_i_fault_type == 3'b001);
    wire hw_walker_d_miss = (hardware_walker_enable === 1'b1) &&
                             dmem_translate_req && !mmu_d_ok &&
                             ((mmu_d_fault_type == 3'b001) ||
                             (mmu_d_fault_type == 3'b010));
    assign walker_d_stall = hw_walker_d_miss && !ptw_fault_pending;
    wire ptw_req_valid = !ptw_busy && !ptw_refill_pending && !ptw_fault_pending &&
                         ((hw_walker_i_miss && !take_interrupt) || hw_walker_d_miss);
    wire ptw_req_ready;
    wire ptw_resp_valid;
    wire [31:0] ptw_pa;
    wire ptw_fault_i;
    wire [2:0] ptw_fault_code_i;
    wire [31:0] ptw_leaf_pte;
    // The walker must see the original effective VA.  mem_vaddr is the
    // word-aligned address emitted by the MEM formatter and loses the page
    // offset needed to classify a merge access at a page boundary.
    wire [31:0] ptw_req_va = hw_walker_i_miss ? if_vaddr : mem_access_addr;
    wire [1:0] ptw_req_access = hw_walker_i_miss ? 2'd0 :
                                 (data_we ? 2'd2 : 2'd1);
    wire ptw_req_user = !cpu_kernel_mode;
    reg [31:0] ptw_va_q;
    wire hw_tlb_wr_ready;
    wire hw_tlb_wr_en = ptw_refill_pending && hw_tlb_wr_ready;
    // Use the low VPN2 bits as a deterministic hardware-refill slot.  A
    // fixed slot lets an instruction refill evict the D-side translation
    // immediately (and vice versa), preventing the original operation from
    // retrying when both pages are active.
    wire [5:0] hw_tlb_wr_index = {2'b00, ptw_va_q[16:13]};
    wire hw_walker_i_fault = ptw_fault_pending && !ptw_fault_is_data;
    wire hw_walker_d_fault = ptw_fault_pending && ptw_fault_is_data;
    // The walker owns one 4KB leaf at a time.  Do not mirror that PFN into
    // both halves of the 8KB TLB pair: doing so aliases the adjacent page and
    // prevents a later fault/refill for the other half.
    wire [31:0] hw_tlb_entrylo_leaf = {2'b0, 4'b0, ptw_leaf_pte[31:12],
                                       3'b011, ptw_leaf_pte[1], ptw_leaf_pte[0], 1'b0};
    function automatic [5:0] hw_page_odd_bit;
        input [15:0] mask;
        begin
            case (mask)
                16'h0003: hw_page_odd_bit = 6'd14;
                16'h000f: hw_page_odd_bit = 6'd16;
                16'h003f: hw_page_odd_bit = 6'd18;
                16'h00ff: hw_page_odd_bit = 6'd20;
                16'h03ff: hw_page_odd_bit = 6'd22;
                16'h0fff: hw_page_odd_bit = 6'd24;
                16'h3fff: hw_page_odd_bit = 6'd26;
                16'hffff: hw_page_odd_bit = 6'd28;
                default:  hw_page_odd_bit = 6'd12;
            endcase
        end
    endfunction
    wire hw_tlb_odd = ptw_va_q[hw_page_odd_bit(`SOC_HARDWARE_WALKER_PAGE_MASK)];
    wire [31:0] hw_tlb_entrylo0 = hw_tlb_odd ? 32'd0 : hw_tlb_entrylo_leaf;
    wire [31:0] hw_tlb_entrylo1 = hw_tlb_odd ? hw_tlb_entrylo_leaf : 32'd0;
    
    // =========================================================================
    // IF Stage
    // =========================================================================
    mips_if_stage #(
        .RESET_ADDR((`SOC_PRODUCT_BOOT_ENABLE != 0) ? `SOC_BOOT_ROM_KSEG1 :
                    ((`SOC_MMU_BOOTSTRAP_ENABLE != 0) ? 32'h8000_0000 : `SOC_BOOT_BASE))
    ) u_mips_if_stage (
        .clk              (clk),
        .rst_n            (rst_n),
        .stall            (stall_pc),
        .branch_taken     (id_branch_taken),
        .branch_likely_annul(id_branch_likely_annul),
        .branch_likely_taken(id_branch_likely_taken),
        .branch_target    (id_branch_target),
        .jump_taken       (id_jump_taken),
        .jump_target      (id_jump_target),
        .bpu_enable       (`SOC_BPU_ENABLE != 0),
        .bpu_predict_valid(bpu_predict_hit),
        .bpu_predict_taken(bpu_predict_taken),
        .bpu_predict_target(bpu_predict_target),
        .bpu_recover      (bpu_mispredict),
        .bpu_recover_target(bpu_actual_next_pc),
        .exception_req    (exception_flush),
        .exception_vector (exception_vector),
        
        .inst_req         (inst_req),
        .inst_addr        (if_vaddr),
        .inst_addr_normal (if_vaddr_normal),
        .inst_addr_ok     (inst_addr_ok),
        .inst_data_ok     (inst_data_ok),
        
        .stall_req_if     (stall_req_if),
        
        .pc               (ctx_save_pc),
        .pc_plus_4        (if_pc_plus_4),
        .adel_exception   (if_adel_exception),
        .ctx_save_req     (ctx_save_req),
        .ctx_save_done    (),
        .ctx_restore_req  (ctx_restore_req),
        .ctx_restore_pc   (ctx_restore_pc),
        .ctx_restore_done ()
    );
    
    // =========================================================================
    // IF/ID Pipeline Register
    // =========================================================================
    wire [31:0] id_inst;
    wire        id_except_req_in;
    wire [4:0]  id_except_code_in;
    wire        id_except_is_tlb_refill_in;
    
    // Phase B.3.d + B.4: fold MMU I-side fault into the IF-stage exception path.
    // AdEL (misaligned PC) wins over MMU-TLBL because misalignment is detected
    // before translation would run in a real pipeline. MMU can additionally
    // report AdEL when a user-mode fetch hits kseg (Phase B.4). Under
    // SOC_MMU_ENABLE=0 with kernel-mode default, mmu_i_ok is always 1 → this
    // reduces to the pre-B.3.d AdEL-only behaviour and no regression is
    // possible.
    // Case equality keeps legacy standalone CPU harnesses that omit the new
    // optional cache-error sideband electrically quiet rather than X-active.
    wire        if_bus_fault  = inst_req & inst_data_ok & (inst_bus_error === 1'b1);
    wire        if_cache_fault = inst_req & inst_data_ok & (inst_cache_error === 1'b1);
    assign if_fault_req  = if_adel_exception | if_cache_fault | if_bus_fault |
                           hw_walker_i_fault |
                           ((~mmu_i_ok & inst_req) & !hw_walker_i_miss);
    wire [4:0]  if_fault_code = hw_walker_i_fault            ? 5'h02 :  // walker TLBL
                                if_adel_exception            ? 5'h04 :  // misaligned PC
                                if_cache_fault                ? 5'h1E :  // CacheErr
                                if_bus_fault                  ? 5'h06 :  // IBE
                                (mmu_i_fault_type == 3'b110) ? 5'h18 :  // MCheck
                                (mmu_i_fault_type == 3'b100) ? 5'h04 :  // AdEL from MMU
                                                                5'h02;  // TLBL default
    // A lookup miss is a refill candidate. A lookup hit with V=0 is Invalid
    // and must use the general exception vector despite the shared TLBL code.
    wire if_except_is_tlb_refill = ~if_adel_exception & inst_req & ~mmu_i_ok &
                                   !hw_walker_i_fault &
                                   (mmu_i_fault_type == 3'b001) & ~mmu_ilookup_hit;

    // IF faults are carried through the pipeline as control-only metadata.
    // Once the exception reaches WB, the fetch PC has already redirected to
    // the vector, so except_pc may describe an older kseg0 instruction rather
    // than the virtual address that missed translation. Hold the first fault
    // until CP0 consumes the exception bundle.
    reg        if_fault_pending_q;
    reg [31:0] if_fault_vaddr_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            if_fault_pending_q <= 1'b0;
            if_fault_vaddr_q   <= 32'd0;
        end else if (exception_flush) begin
            if_fault_pending_q <= 1'b0;
        end else if (if_fault_req && !if_fault_pending_q) begin
            if_fault_pending_q <= 1'b1;
            if_fault_vaddr_q   <= if_vaddr;
        end
    end

    mips_if_id_reg u_mips_if_id_reg (
        .clk          (clk),
        .rst_n        (rst_n),
        .stall        (stall_pc),
        .flush        (if_id_flush),
        .if_pc_plus_4 (if_pc_plus_4),
        .if_inst      (inst_rdata),
        .if_except_req  (if_fault_req),
        .if_except_code (if_fault_code),
        .if_except_is_tlb_refill (if_except_is_tlb_refill),
        .if_bpu_valid  (bpu_predict_hit),
        .if_bpu_taken  (bpu_predict_taken),
        .if_bpu_target (bpu_predict_target),
        .if_bpu_type   (bpu_predict_type),
        .id_pc_plus_4 (id_pc_plus_4),
        .id_inst      (id_inst),
        .id_except_req  (id_except_req_in),
        .id_except_code (id_except_code_in),
        .id_except_is_tlb_refill (id_except_is_tlb_refill_in),
        .id_bpu_valid  (id_bpu_valid),
        .id_bpu_taken  (id_bpu_taken),
        .id_bpu_target (id_bpu_target),
        .id_bpu_type   (id_bpu_type)
    );
    
    // PC+8 calculation for link instructions
    wire [31:0] id_pc_plus_8 = id_pc_plus_4 + 32'd4;
    
    // =========================================================================
    // ID Stage
    // =========================================================================
    wire [31:0] id_val_rs;
    wire [31:0] id_val_rt;
    wire [31:0] nb_pending_reg;
    wire [31:0] id_imm_ext;
    wire [31:0] mem_rdata_fmt;
    wire [4:0]  id_waddr;
    wire [4:0]  id_sa;
    
    wire [4:0]  id_alu_op;
    wire [3:0]  id_mdu_op;
    wire        id_mdu_start;
    wire        id_sel_mdu_out;
    wire        id_alu_src;
    wire        id_reg_write;
    wire        id_mem_read;
    wire        id_mem_write;
    wire [2:0]  id_mem_op;
    wire        id_cache_op_valid;
    wire [4:0]  id_cache_op;

    wire        id_illegal_inst;
    wire        id_cp0_we;
    wire        id_is_mfc0;
    wire        id_is_eret;
    wire        id_is_syscall;
    wire        id_is_break;
    wire        id_is_di;
    wire        id_is_ei;
    wire        id_is_trap;
    wire [3:0]  id_trap_op;
    
    wire [4:0]  id_rs_addr;
    wire [4:0]  id_rt_addr;
    wire [4:0]  id_rd_addr;
    wire [4:0]  id_cp0_raddr;
    wire [4:0]  ex_cp0_raddr;
    wire [4:0]  mem_cp0_raddr;
    wire [2:0]  id_cp0_sel;
    wire [2:0]  ex_cp0_sel;
    wire [2:0]  mem_cp0_sel;
    wire [2:0]  wb_cp0_sel;
    wire [2:0]  id_tlb_op;
    wire [2:0]  ex_tlb_op;
    wire [2:0]  mem_tlb_op;
    wire [2:0]  wb_tlb_op;
    
    // Pipeline outputs for forwarding and hazard
    wire        ex_reg_write;
    wire [4:0]  ex_waddr;
    wire [31:0] ex_out; // from EX stage output
    wire        ex_mem_read;
    wire        ex_mem_write;
    wire        ex_cache_op_valid;
    wire [2:0]  ex_mem_op;

    assign irq_id_gpr_write = id_reg_write;
    assign irq_ex_gpr_write = ex_reg_write;
    assign irq_id_waddr = id_waddr;
    assign irq_ex_waddr = ex_waddr;
    
    wire        mem_reg_write;
    wire        mem_cp0_we;
    wire        mem_is_eret;
    wire        mem_except_req;
    wire [4:0]  mem_except_code;
    wire [4:0]  mem_waddr;
    assign irq_mem_gpr_write = mem_reg_write;
    assign irq_mem_waddr = mem_waddr;
    assign irq_wb_gpr_write = wb_reg_write;
    assign irq_wb_waddr = wb_waddr;
    wire [31:0] mem_ex_out;
    wire [4:0]  mem_cache_op;
    
    wire        wb_cp0_we;
    wire [1:0]  id_mem_to_reg;

    // EX/MEM control fields can remain registered while a pipeline slot is
    // empty (for example after a nonblocking load is admitted to the ROB or
    // while a flush is being consumed).  Forwarding must be owned by the
    // valid PC bundle, otherwise an old destination/value can override the
    // register file for an unrelated ID instruction.  WB already uses the
    // architectural commit pulse below, so keep its existing ownership rule.
    // An SC's EX result is its effective address, not its architectural
    // success bit.  Do not forward that address to an immediate consumer;
    // the success bit is only defined once the MEM-side reservation check
    // completes.
    wire        fw_ex_we  = ex_reg_write  && ex_flush_valid &&
                            !(ex_mem_write && (ex_mem_op == 3'b111));
    wire        fw_mem_we = mem_reg_write && mem_flush_valid;
    
    wire        ex_illegal_inst;
    wire        ex_except_req;
    wire        ex_except_req_out;
    wire [4:0]  ex_except_code;
    wire        ex_except_is_data;    // Phase B.3.d
    wire        mem_except_is_data;
    wire        mem_except_req_out;
    wire        wb_except_is_data;
    wire        ex_except_is_tlb_refill;
    wire        mem_except_is_tlb_refill;
    wire        fpu_mem_lwc1;
    wire        fpu_mem_swc1;
    wire        fpu_mem_lwc1_commit;
    wire        fpu_mem_ldc1_commit;
    wire [31:0] mem_fpu_store_data;
    wire [31:0] mem_fpu_store_data_hi;
    wire [4:0]  mem_fpu_reg = (mem_inst[31:26] == 6'b010011) ?
                               mem_inst[15:11] : mem_inst[20:16];
    // Phase B.5: delay-slot marker propagated with each instruction so an
    // exception on a delay-slot instruction can drive Cause.BD=1 and EPC=PC-4.
    reg  [31:0] id_delay_slot_next_pc_r;
    wire [31:0] id_delay_slot_next_pc = id_delay_slot_next_pc_r;
    // Keep the branch PC paired with the delay-slot metadata.  A flush can
    // leave id_bd asserted for one sampled cycle; the resume target alone is
    // not enough to prove that the marker belongs to the current ID word.
    reg  [31:0] id_delay_slot_branch_pc_r;
    wire [31:0] id_delay_slot_branch_pc = id_delay_slot_branch_pc_r;
    // Keep the producer instruction with the delay-slot metadata.  A stalled
    // branch can otherwise leave id_bd and its PCs paired with a later
    // ordinary instruction, causing an asynchronous IRQ to fabricate BD.
    reg  [31:0] id_delay_slot_branch_inst_r;
    wire [31:0] id_delay_slot_branch_inst = id_delay_slot_branch_inst_r;
    // Keep the last four control-transfer producers in flight.  The normal
    // BD bundle is the architectural source, but a blocking MEM/WB replay
    // can overwrite that bundle after the branch has redirected IF.  The
    // history provides a bounded provenance record until the delay slot
    // reaches WB.
    reg        control_transfer_hist_valid [0:3];
    reg [31:0] control_transfer_hist_pc    [0:3];
    reg [31:0] control_transfer_hist_target[0:3];
    reg [31:0] control_transfer_hist_inst  [0:3];
    integer control_transfer_hist_i;
    wire        ex_bd;
    wire [31:0] ex_delay_slot_next_pc;
    wire [31:0] ex_delay_slot_branch_inst;
    wire        mem_bd;
    wire [31:0] mem_delay_slot_next_pc;
    wire [31:0] mem_delay_slot_branch_inst;
    wire [31:0] wb_delay_slot_next_pc;
    wire [31:0] wb_delay_slot_branch_inst;
    wire        ex_cp0_we;
    wire        ex_is_eret;
    wire [1:0]  ex_mem_to_reg;
    wire [1:0]  mem_mem_to_reg;


    // Opt-in COP1 development slice. State is committed in ID because the
    // existing integer pipeline has no CP1 payload fields. MFC1/CFC1 use the
    // single integer register-file write port and wait on an older WB write.
    wire        fpu_id_cop1x = (id_inst[31:26] == 6'b010011);
    wire        fpu_id_cop1 = (id_inst[31:26] == 6'b010001);
    wire        fpu_id_valid = (`SOC_FPU_ENABLE != 0) &&
                               (fpu_id_cop1 || fpu_id_cop1x);
    // MIPS32 FCSR bits 22:18 are reserved and read as zero. CTC1 writes
    // every other architectural field, including the Cause field; keeping
    // the mask in one place also prevents a scheduler restore from exposing
    // non-architectural state through CFC1 or the retire trace.
    localparam [31:0] FCSR_RW_MASK = 32'hff83ffff;
    // Match the QEMU 24Kf capability contract used by the opt-in system
    // differential: F64/L/W plus S/D formats and implementation ID 0x93.
    // FCR0 is read-only; CTC1 to fs=0 is accepted as an ignored write.
    localparam [31:0] FCR0_VALUE = 32'h0073_9300;
    reg [31:0] fcsr;

    // MIPS32 exposes three compact FCSR aliases in addition to FCR31:
    // FCCR (25), FEXR (26), and FENR (28). Keep the projections explicit so
    // CFC1/CTC1 preserve unrelated FCSR fields and reserved bits exactly as
    // the architectural register definitions require.
    function automatic [31:0] fcsr_alias_read;
        input [31:0] value;
        input [4:0]  sel;
        begin
            case (sel)
                5'd0:  fcsr_alias_read = FCR0_VALUE;
                5'd25: fcsr_alias_read = ((value >> 24) & 32'h000000fe) |
                                         ((value >> 23) & 32'h00000001);
                5'd26: fcsr_alias_read = value & 32'h0003f07c;
                5'd28: fcsr_alias_read = (value & 32'h00000f83) |
                                         ((value >> 22) & 32'h00000004);
                default: fcsr_alias_read = value & FCSR_RW_MASK;
            endcase
        end
    endfunction

    function automatic [31:0] fcsr_alias_write;
        input [31:0] current;
        input [31:0] value;
        input [4:0]  sel;
        reg [31:0] next_value;
        begin
            case (sel)
                5'd25: next_value = (current & 32'h017fffff) |
                                    ((value & 32'h000000fe) << 24) |
                                    ((value & 32'h00000001) << 23);
                5'd26: next_value = (current & 32'hfffc0f83) |
                                    (value & 32'h0003f07c);
                5'd28: next_value = (current & 32'hfefff07c) |
                                    (value & 32'h00000f83) |
                                    ((value & 32'h00000004) << 22);
                default: next_value = value;
            endcase
            fcsr_alias_write = next_value & FCSR_RW_MASK;
        end
    endfunction
    // FCSR condition-code layout: FCC0 is bit 23; FCC1..FCC7 are bits
    // 25..31; bit 24 is the FS flush-subnormals mode.
    wire [7:0] fpu_conditions = {fcsr[31:25], fcsr[23]};
    wire        fpu_mem_id_valid = (`SOC_FPU_ENABLE != 0) &&
                                   ((id_inst[31:26] == 6'b110001) ||
                                    (id_inst[31:26] == 6'b111001) ||
                                    (id_inst[31:26] == 6'b110101) ||
                                    (id_inst[31:26] == 6'b111101) ||
                                    ((id_inst[31:26] == 6'b010011) &&
                                     (id_inst[5:0] == 6'h00 ||
                                      id_inst[5:0] == 6'h01 ||
                                      id_inst[5:0] == 6'h05 ||
                                      id_inst[5:0] == 6'h08 ||
                                      id_inst[5:0] == 6'h09 ||
                                      id_inst[5:0] == 6'h0d)));
    wire        fpu_id_mfc1 = fpu_id_cop1 && (id_inst[25:21] == 5'b00000);
    wire        fpu_id_fcr0 = (id_inst[15:11] == 5'd0);
    wire        fpu_id_fcsr_alias = (id_inst[15:11] == 5'd25) ||
                                    (id_inst[15:11] == 5'd26) ||
                                    (id_inst[15:11] == 5'd28) ||
                                    (id_inst[15:11] == 5'd31);
    wire        fpu_id_cfc1 = fpu_id_cop1 &&
                              (id_inst[25:21] == 5'b00010) &&
                              (fpu_id_fcr0 || fpu_id_fcsr_alias);
    wire        fpu_id_mfhc1 = fpu_id_cop1 && (id_inst[25:21] == 5'b00011);
    wire        fpu_id_mtc1 = fpu_id_cop1 && (id_inst[25:21] == 5'b00100);
    wire        fpu_id_ctc1 = fpu_id_cop1 &&
                              (id_inst[25:21] == 5'b00110) &&
                              fpu_id_fcsr_alias;
    wire        fpu_id_mthc1 = fpu_id_cop1 && (id_inst[25:21] == 5'b00111);
    wire        fpu_id_cop1x_arith = fpu_id_cop1x &&
                               ((id_inst[5:0] == 6'h20) ||
                                (id_inst[5:0] == 6'h21) ||
                                (id_inst[5:0] == 6'h28) ||
                                (id_inst[5:0] == 6'h29) ||
                                (id_inst[5:0] == 6'h30) ||
                                (id_inst[5:0] == 6'h31) ||
                                (id_inst[5:0] == 6'h38) ||
                                (id_inst[5:0] == 6'h39));
    wire        fpu_id_arith = fpu_id_cop1x_arith ||
                               (fpu_id_cop1 &&
                               ((id_inst[25:21] == 5'b10000) ||
                                (id_inst[25:21] == 5'b10001) ||
                                (id_inst[25:21] == 5'b10100) ||
                                (id_inst[25:21] == 5'b10101)));
    wire        fpu_id_cond_move = fpu_id_cop1 &&
                                   (id_inst[5:0] == 6'h12 ||
                                    id_inst[5:0] == 6'h13);
    // COP1 MOVF/MOVT use funct=0x11 and the same FCC selector/tf encoding as
    // integer conditional moves, but commit an FPR (fd <- fs).
    wire        fpu_id_fpr_cond_move = fpu_id_cop1 &&
                                       (id_inst[5:0] == 6'h11) &&
                                       (id_inst[25:21] == 5'b10000 ||
                                        id_inst[25:21] == 5'b10001);
    wire        fpu_id_fpr_cond_move_ok = !fpu_id_fpr_cond_move ||
                         (fpu_conditions[id_inst[20:18]] ^ ~id_inst[16]);
    wire        fpu_id_cond_move_ok = !fpu_id_cond_move ||
                                      ((id_inst[5:0] == 6'h12) ?
                                       (id_val_rt == 32'd0) :
                                       (id_val_rt != 32'd0));
    wire        fpu_id_double = (fpu_id_cop1 &&
                                (id_inst[25:21] == 5'b10001)) ||
                                (fpu_id_cop1x && id_inst[0]);
    wire        fpu_id_long = fpu_id_cop1 &&
                              (id_inst[25:21] == 5'b10101);
    wire        fpu_id_double_result =
                         (fpu_id_cop1x && id_inst[0]) ||
                         (fpu_id_double && (id_inst[5:0] <= 6'h07)) ||
                               (fpu_id_double && (id_inst[5:0] == 6'h12 ||
                                                  id_inst[5:0] == 6'h13)) ||
                               (fpu_id_double && (id_inst[5:0] == 6'h15 ||
                                                  id_inst[5:0] == 6'h16)) ||
                               ((fpu_id_cop1 &&
                                 (id_inst[25:21] == 5'b10000 ||
                                 id_inst[25:21] == 5'b10100) &&
                                id_inst[5:0] == 6'h21)) ||
                               (fpu_id_cop1 &&
                                ((id_inst[5:0] == 6'h25) ||
                                 (id_inst[5:0] >= 6'h08 &&
                                  id_inst[5:0] <= 6'h0b)) &&
                                (id_inst[25:21] == 5'b10000 ||
                                 id_inst[25:21] == 5'b10001)) ||
                               (fpu_id_cop1 && fpu_id_long &&
                                id_inst[5:0] == 6'h21);
    wire        fpu_id_gpr_write = fpu_id_mfc1 | fpu_id_cfc1 | fpu_id_mfhc1;
    wire        fpu_id_gpr_movft = (`SOC_FPU_ENABLE != 0) &&
                                   (id_inst[31:26] == 6'b000000) &&
                                   (id_inst[5:0] == 6'b000001) &&
                                   !id_illegal_inst;
    wire        id_fpu_unusable = (fpu_id_valid || fpu_mem_id_valid ||
                                   fpu_id_gpr_movft) && !cpu_cu1;
    // FCSR Enables[11:7] correspond to the primitive flag order
    // {invalid, div0, overflow, underflow, inexact}.  An enabled flag is a
    // precise FPE exception: the FPU result must not commit and CP0 receives
    // ExcCode 15 through the normal exception pipeline. CTC1 also checks the
    // newly written Cause/Enable fields immediately; Cause.Unimplemented is
    // unconditionally enabled by the architecture.
    wire [4:0]  fpu_exception_flags;
    // IEEE 754 / MIPS32: when the Underflow trap enable (FCSR[8]) is clear,
    // Underflow is raised only when the tiny result also loses accuracy
    // (Inexact=1).  When Underflow trap is enabled, tininess alone triggers it.
    wire [4:0] fpu_arch_flags = {fpu_exception_flags[4:2],
                                 fpu_exception_flags[1] & (fcsr[8] | fpu_exception_flags[0]),
                                 fpu_exception_flags[0]};
    wire [4:0] fpu_enabled_flags = fpu_arch_flags & fcsr[11:7];
    wire [31:0] fpu_ctc1_next = fcsr_alias_write(fcsr, id_val_rt,
                                                  id_inst[15:11]);
    wire [4:0] fpu_ctc1_cause = fpu_ctc1_next[16:12];
    wire [4:0] fpu_ctc1_enable = fpu_ctc1_next[11:7];
    wire       fpu_ctc1_exception = fpu_id_ctc1 &&
                                    (fpu_ctc1_next[17] ||
                                     (|(fpu_ctc1_cause & fpu_ctc1_enable)));
    wire       id_fpu_exception = (`SOC_FPU_ENABLE != 0) &&
                                  fpu_id_valid && !id_except_req_in &&
                                  !id_fpu_unusable && !id_illegal_inst &&
                                  (fpu_ctc1_exception ||
                                   (|fpu_enabled_flags));
    // LWC1 completes through the ordinary MEM response edge, while COP1
    // consumers read the FPR array combinationally in ID. Hold a dependent
    // COP1 instruction until the load has committed to avoid observing the
    // previous FPR value.
    wire        ex_fpu_word_load = (ex_inst[31:26] == 6'b110001) ||
                                    (ex_inst[31:26] == 6'b110101) ||
                                    ((ex_inst[31:26] == 6'b010011) &&
                                     (ex_inst[5:0] == 6'h00 ||
                                      ex_inst[5:0] == 6'h01 ||
                                      ex_inst[5:0] == 6'h05));
    wire        mem_fpu_word_load = (mem_inst[31:26] == 6'b110001) ||
                                     (mem_inst[31:26] == 6'b110101) ||
                                     ((mem_inst[31:26] == 6'b010011) &&
                                      (mem_inst[5:0] == 6'h00 ||
                                       mem_inst[5:0] == 6'h01 ||
                                       mem_inst[5:0] == 6'h05));
    wire [4:0]  ex_fpu_load_reg = (ex_inst[31:26] == 6'b010011) ?
                                   ex_inst[15:11] : ex_inst[20:16];
    wire [4:0]  mem_fpu_load_reg = (mem_inst[31:26] == 6'b010011) ?
                                    mem_inst[15:11] : mem_inst[20:16];
    wire        ex_fpu_load_double = (ex_inst[31:26] == 6'b110101) ||
                                     ((ex_inst[31:26] == 6'b010011) &&
                                      (ex_inst[5:0] == 6'h01 ||
                                       ex_inst[5:0] == 6'h05));
    wire        mem_fpu_load_double = (mem_inst[31:26] == 6'b110101) ||
                                      ((mem_inst[31:26] == 6'b010011) &&
                                       (mem_inst[5:0] == 6'h01 ||
                                        mem_inst[5:0] == 6'h05));
    wire ex_fpu_load_hazard = ex_fpu_word_load &&
                              ((ex_fpu_load_reg == id_inst[15:11]) ||
                               (ex_fpu_load_double &&
                                (ex_fpu_load_reg + 1'b1 == id_inst[15:11])) ||
                               (ex_fpu_load_reg == id_inst[20:16]) ||
                               (ex_fpu_load_double &&
                                (ex_fpu_load_reg + 1'b1 == id_inst[20:16])) ||
                               (ex_fpu_load_reg == id_inst[10:6]) ||
                               (ex_fpu_load_double &&
                                (ex_fpu_load_reg + 1'b1 == id_inst[10:6])));
    wire mem_fpu_load_hazard = mem_fpu_word_load &&
                               ((mem_fpu_load_reg == id_inst[15:11]) ||
                                (mem_fpu_load_double &&
                                 (mem_fpu_load_reg + 1'b1 == id_inst[15:11])) ||
                                (mem_fpu_load_reg == id_inst[20:16]) ||
                                (mem_fpu_load_double &&
                                 (mem_fpu_load_reg + 1'b1 == id_inst[20:16])) ||
                                (mem_fpu_load_reg == id_inst[10:6]) ||
                                (mem_fpu_load_double &&
                                 (mem_fpu_load_reg + 1'b1 == id_inst[10:6])));
    wire        fpu_lwc1_hazard = fpu_id_valid &&
                                  (ex_fpu_load_hazard || mem_fpu_load_hazard);
    reg [31:0]  fpr [0:31];
    // FR=1 gives each FPR its own high word. FR=0 retains the architectural
    // even/odd pair view used by the legacy 24Kf path.
    reg [31:0]  fpr_hi [0:31];
    // FCSR condition-code layout: FCC0 is bit 23, FCC1..FCC7 are bits
    // 25..31 (bit 24 is the FS mode) in this vector order. Keep the
    // architectural selector local to the decoder so all COP1 consumers use
    // the same mapping.
    reg [31:0]  fpu_double_low;
    integer     fpu_i;
    function automatic [31:0] fpu_double_high_word;
        input [4:0] index;
        begin
            fpu_double_high_word = cpu_fpu_fr ? fpr_hi[index] :
                                   fpr[index + 1'b1];
        end
    endfunction
    // LUXC1 uses the same ordered two-word commit as aligned doubleword loads.
    // Its effective address is aligned down before the first beat is issued;
    // the architectural low address bits are ignored rather than merged.
    wire [31:0] fpu_mem_low_commit = fpu_double_low;
    wire [31:0] fpu_mem_high_commit = mem_rdata_fmt;
    wire [5:0]  fpu_op = (fpu_id_cop1x &&
                          (id_inst[5:0] == 6'h20 || id_inst[5:0] == 6'h21)) ? 6'd25 :
                         (fpu_id_cop1x &&
                          (id_inst[5:0] == 6'h28 || id_inst[5:0] == 6'h29)) ? 6'd26 :
                         (fpu_id_cop1x &&
                          (id_inst[5:0] == 6'h30 || id_inst[5:0] == 6'h31)) ? 6'd27 :
                         (fpu_id_cop1x &&
                          (id_inst[5:0] == 6'h38 || id_inst[5:0] == 6'h39)) ? 6'd28 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10101 &&
                          id_inst[5:0] == 6'h20) ? 6'd29 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10101 &&
                          id_inst[5:0] == 6'h21) ? 6'd30 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h25) ? 6'd31 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h25) ? 6'd32 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h08) ? 6'd33 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h09) ? 6'd34 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h0a) ? 6'd35 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h0b) ? 6'd36 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h08) ? 6'd37 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h09) ? 6'd38 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h0a) ? 6'd39 :
                         (fpu_id_cop1 && id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h0b) ? 6'd40 :
                         (id_inst[25:21] == 5'b10100 &&
                         id_inst[5:0] == 6'h20) ? 6'd9 :
                         (id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h20) ? 6'd15 :
                         (id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h21) ? 6'd16 :
                         (id_inst[25:21] == 5'b10100 &&
                          id_inst[5:0] == 6'h21) ? 6'd17 :
                         (id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h24) ? 6'd18 :
                         (id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h0c) ? 6'd19 :
                         (id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h0d) ? 6'd20 :
                         (id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h0e) ? 6'd21 :
                         (id_inst[25:21] == 5'b10001 &&
                          id_inst[5:0] == 6'h0f) ? 6'd22 :
                         (id_inst[5:0] == 6'h15) ? 6'd23 :
                         (id_inst[5:0] == 6'h16) ? 6'd24 :
                         ((id_inst[25:21] == 5'b10000 ||
                           id_inst[25:21] == 5'b10001) &&
                          (id_inst[5:0] == 6'h12 ||
                           id_inst[5:0] == 6'h13)) ? 6'd6 :
                         (id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h24) ? 6'd10 :
                         (id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h0c) ? 6'd11 :
                         (id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h0d) ? 6'd12 :
                         (id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h0e) ? 6'd13 :
                         (id_inst[25:21] == 5'b10000 &&
                          id_inst[5:0] == 6'h0f) ? 6'd14 :
                         (id_inst[5:0] <= 6'h07) ? {2'b0, id_inst[3:0]} :
                         ((fpu_id_cop1 && id_inst[5:0] >= 6'h30) ? 6'd8 : 6'd63);
    wire [31:0] fpu_result;
    wire [63:0] fpu_result_double;
    wire [31:0] fpu_result_word;
    wire        fpu_compare_true;
    wire [3:0]  fpu_compare_condition = id_inst[3:0];
    // COP1X arithmetic is fs * ft +/- fr; the encoding names these as
    // rd, rt, and rs respectively, with sa as fd.
    wire [4:0] fpu_a_index = id_inst[15:11];
    wire [4:0] fpu_b_index = id_inst[20:16];
    wire [4:0] fpu_c_index = fpu_id_cop1x ? id_inst[25:21] : id_inst[10:6];
    wire [63:0] fpu_a_double = {fpu_double_high_word(fpu_a_index),
                                 fpr[fpu_a_index]};
    wire [63:0] fpu_b_double = {fpu_double_high_word(fpu_b_index),
                                 fpr[fpu_b_index]};
    wire [31:0] fpu_c = fpr[fpu_c_index];
    wire [63:0] fpu_c_double = {fpu_double_high_word(fpu_c_index),
                                fpr[fpu_c_index]};
    // Product boundary: mips_fpu is an opt-in simulation-only IEEE-754 model
    // (uses $shortrealtobits). Exclude it from elaboration when SOC_FPU_ENABLE=0
    // so the default product configuration is 100% synthesizable.
    generate
        if (`SOC_FPU_ENABLE != 0) begin : g_fpu
            mips_fpu u_mips_fpu (
                .op               (fpu_op),
                .a                (fpr[fpu_a_index]),
                .b                (fpr[fpu_b_index]),
                .result           (fpu_result),
                .compare_true     (fpu_compare_true),
                .compare_condition(fpu_compare_condition),
                .fmt_double       (fpu_id_double),
                .rounding_mode    (fcsr[1:0]),
                .flush_subnormals (fcsr[24]),
                .a_double         (fpu_a_double),
                .b_double         (fpu_b_double),
                .c                (fpu_c),
                .c_double         (fpu_c_double),
                .result_double    (fpu_result_double),
                .result_word      (fpu_result_word),
                .exception_flags  (fpu_exception_flags)
            );
        end else begin : g_no_fpu
            assign fpu_result          = 32'd0;
            assign fpu_compare_true    = 1'b0;
            assign fpu_result_double   = 64'd0;
            assign fpu_result_word     = 32'd0;
            assign fpu_exception_flags = 5'd0;
        end
    endgenerate
    wire older_except_pending = ex_except_req_out || mem_except_req_out ||
                                exception_flush || ctx_restore_req;
    wire fpu_id_commit = fpu_id_valid && !global_stall && !stall_req_id &&
                         !older_except_pending && !id_except_req_in &&
                         !id_fpu_unusable && !id_illegal_inst &&
                         !id_fpu_exception &&
                         fpu_id_cond_move_ok && fpu_id_fpr_cond_move_ok;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fcsr <= 32'd0;
            fpu_double_low <= 32'd0;
            for (fpu_i = 0; fpu_i < 32; fpu_i = fpu_i + 1) begin
                fpr[fpu_i] <= 32'd0;
                fpr_hi[fpu_i] <= 32'd0;
            end
        end else if (ctx_restore_req) begin
            fcsr <= ctx_restore_fcsr & FCSR_RW_MASK;
            fpu_double_low <= 32'd0;
            for (fpu_i = 0; fpu_i < 32; fpu_i = fpu_i + 1) begin
                fpr[fpu_i] <= ctx_restore_fpr[fpu_i*32 +: 32];
                fpr_hi[fpu_i] <= ((`SOC_FPU_ENABLE != 0) &&
                                  (ctx_restore_status[26] === 1'b1)) ?
                                  ctx_restore_fpr_hi[fpu_i*32 +: 32] : 32'd0;
            end
        end else begin
            // MEM-stage FPU load commits and ID-stage FPU execution can target
            // disjoint registers in the same cycle; keep them independent so
            // an in-flight LWC1/LDC1 never drops an unrelated ID FPU commit.
            if (mem_double_mem &&
                ((mem_inst[31:26] == 6'b110101) ||
                 ((mem_inst[31:26] == 6'b010011) &&
                  (mem_inst[5:0] == 6'h01 ||
                   mem_inst[5:0] == 6'h05))) &&
                mem_mem_read &&
                (mem_double_phase == 2'd0) && data_data_ok_current &&
                !(data_bus_error_current === 1'b1) &&
                !(data_cache_error_current === 1'b1) &&
                !dmem_request_blocked) begin
                fpu_double_low <= mem_rdata_fmt;
            end else if (fpu_mem_lwc1_commit) begin
                // LWC1 is a normal word memory transaction; its architectural
                // destination is the FPR named by rt, not the GPR file.
                fpr[mem_fpu_reg] <= mem_rdata_fmt;
            end else if (fpu_mem_ldc1_commit) begin
                fpr[mem_fpu_reg] <= fpu_mem_low_commit;
                if (cpu_fpu_fr)
                    fpr_hi[mem_fpu_reg] <= fpu_mem_high_commit;
                else
                    fpr[mem_fpu_reg + 1'b1] <= fpu_mem_high_commit;
            end

            if (id_fpu_exception && fpu_id_valid && !global_stall &&
                !stall_req_id && !older_except_pending) begin
                if (fpu_id_ctc1) begin
                    // CTC1 commits its masked control image before the enabled
                    // Cause condition raises FPE, matching the CP1 helper path.
                    fcsr <= fpu_ctc1_next;
                end else begin
                    // Arithmetic is trapped before architectural FPR commit, but
                    // the sticky flag and most-recent Cause field are still
                    // visible to the FPE handler through CFC1.
                    fcsr[6:2] <= fcsr[6:2] | fpu_arch_flags;
                    fcsr[16:12] <= fpu_arch_flags;
                end
            end else if (fpu_id_commit) begin
            if (fpu_id_mtc1)
                fpr[id_inst[15:11]] <= id_val_rt;
            else if (fpu_id_mthc1) begin
                // MTHC1 writes the high word of the selected 64-bit FPR.
                if (cpu_fpu_fr)
                    fpr_hi[id_inst[15:11]] <= id_val_rt;
                else
                    fpr[id_inst[15:11] + 1'b1] <= id_val_rt;
            end
            else if (fpu_id_ctc1)
                fcsr <= fpu_ctc1_next;
            else if (fpu_id_fpr_cond_move) begin
                if (fpu_id_double) begin
                    if (cpu_fpu_fr)
                        fpr_hi[id_inst[10:6]] <= fpr_hi[id_inst[15:11]];
                    else
                        fpr[id_inst[10:6] + 1'b1] <= fpr[id_inst[15:11] + 1'b1];
                end
                fpr[id_inst[10:6]] <= fpr[id_inst[15:11]];
            end
            else if (fpu_id_arith) begin
                if (fpu_id_cop1 && id_inst[5:0] >= 6'h30) begin
                    case (id_inst[10:8])
                        3'd0: fcsr[23] <= fpu_compare_true;
                        3'd1: fcsr[25] <= fpu_compare_true;
                        3'd2: fcsr[26] <= fpu_compare_true;
                        3'd3: fcsr[27] <= fpu_compare_true;
                        3'd4: fcsr[28] <= fpu_compare_true;
                        3'd5: fcsr[29] <= fpu_compare_true;
                        3'd6: fcsr[30] <= fpu_compare_true;
                        3'd7: fcsr[31] <= fpu_compare_true;
                    endcase
                end
                else if (fpu_id_double_result) begin
                    fpr[id_inst[10:6]] <= fpu_result_double[31:0];
                    if (cpu_fpu_fr)
                        fpr_hi[id_inst[10:6]] <= fpu_result_double[63:32];
                    else
                        fpr[id_inst[10:6] + 1] <= fpu_result_double[63:32];
                end else if ((fpu_op >= 5'd10 && fpu_op <= 5'd14) ||
                             (fpu_op >= 5'd18 && fpu_op <= 5'd22))
                    fpr[id_inst[10:6]] <= fpu_result_word;
                else
                    fpr[id_inst[10:6]] <= fpu_result;
                // FCSR Flags[6:2] are sticky; Cause[16:12] describes the
                // exception from the most recent completed arithmetic operation.
                // Bitwise moves (ABS/MOV/NEG) do not update FCSR Cause/Flags.
                if (fpu_op != 5'd5 && fpu_op != 5'd6 && fpu_op != 5'd7) begin
                    fcsr[6:2] <= fcsr[6:2] | fpu_arch_flags;
                    fcsr[16:12] <= fpu_arch_flags;
                end
            end
            end
        end
    end

    // The architectural GPR write port is shared by the ID-stage COP1
    // transfers and the ordinary WB stage.  WB has priority when both are
    // active; selecting the FPU destination while accepting an older WB
    // write would redirect that older write into the COP1 transfer's `rt`.
    wire        fpu_id_gpr_write_port = fpu_id_gpr_write && !wb_reg_write;
    wire [4:0]  rf_waddr_selected = fpu_id_gpr_write_port ? id_inst[20:16] : wb_waddr;
    wire [31:0] rf_wdata_selected = fpu_id_gpr_write_port && fpu_id_mfc1 ? fpr[id_inst[15:11]] :
                                    fpu_id_gpr_write_port && fpu_id_mfhc1 ?
                                    fpu_double_high_word(id_inst[15:11]) :
                                    fpu_id_gpr_write_port && fpu_id_cfc1 ?
                                    fcsr_alias_read(fcsr, id_inst[15:11]) : wb_wdata;
    // The nonblocking retirement FIFO keeps its control bundle registered,
    // while wb_valid is the one-cycle commit pulse.  Gate GPR writes with
    // that pulse or an older load/store control word will be replayed into
    // later instructions after the FIFO goes empty.
    wire        wb_rf_we = wb_reg_write && wb_commit_valid &&
                           !(wb_except_req && wb_arch_valid);
    wire        rf_we_selected = fpu_id_gpr_write_port ?
                                 (!global_stall && !stall_req_id &&
                                  !older_except_pending && !id_except_req_in &&
                                  !id_fpu_unusable && !id_illegal_inst &&
                                  !id_fpu_exception) :
                                 wb_rf_we;

    // MFC1/MFHC1/CFC1 write the integer register file directly from ID.
    // A following branch or ALU instruction can already be in ID when that
    // edge occurs, so retain one cycle of the transfer and expose it through
    // the ordinary WB forwarding path.  Without this bypass the consumer
    // sees the pre-transfer GPR value and can redirect control flow using
    // stale state.
    reg        fpu_gpr_bypass_valid;
    reg [4:0]  fpu_gpr_bypass_addr;
    reg [31:0] fpu_gpr_bypass_data;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fpu_gpr_bypass_valid <= 1'b0;
            fpu_gpr_bypass_addr <= 5'd0;
            fpu_gpr_bypass_data <= 32'd0;
        end else begin
            fpu_gpr_bypass_valid <= 1'b0;
            if (rf_we_selected && fpu_id_gpr_write_port &&
                (rf_waddr_selected != 5'd0)) begin
                fpu_gpr_bypass_valid <= 1'b1;
                fpu_gpr_bypass_addr <= rf_waddr_selected;
                fpu_gpr_bypass_data <= rf_wdata_selected;
            end
        end
    end

    // Use wb_rf_we (not rf_we_selected) on the WB forwarding path: ID-stage
    // MFC1/MFHC1/CFC1 writes are already committed into regs[] on the previous
    // edge (and mirrored in fpu_gpr_bypass_*), so an active WB write takes
    // forwarding priority while avoiding any stall_req_id -> rf_we_selected
    // combinational feedback loop.
    wire        fw_wb_we_selected = wb_rf_we || fpu_gpr_bypass_valid;
    wire [4:0]  fw_wb_waddr_selected = wb_rf_we ? wb_waddr : fpu_gpr_bypass_addr;
    wire [31:0] fw_wb_val_selected = wb_rf_we ? wb_wdata : fpu_gpr_bypass_data;

    // MFC1/MFHC1/CFC1 write the integer register file directly from ID, so
    // they do not carry an ordinary GPR-write bit through the EX/MEM/WB
    // registers.  Mark their valid in-flight destinations explicitly for the
    // next ID instruction.  This closes the branch/ALU consumer window while
    // retaining the precise exception and FPR-selector decode rules.
    wire ex_fpu_gpr_transfer = (`SOC_FPU_ENABLE != 0) && ex_flush_valid &&
                                !ex_except_req &&
                                (ex_inst[31:26] == 6'b010001) &&
                                ((ex_inst[25:21] == 5'b00000) ||
                                 (ex_inst[25:21] == 5'b00011) ||
                                 ((ex_inst[25:21] == 5'b00010) &&
                                  ((ex_inst[15:11] == 5'd0) ||
                                   (ex_inst[15:11] == 5'd25) ||
                                   (ex_inst[15:11] == 5'd26) ||
                                   (ex_inst[15:11] == 5'd28) ||
                                   (ex_inst[15:11] == 5'd31))));
    wire mem_fpu_gpr_transfer = (`SOC_FPU_ENABLE != 0) && mem_flush_valid &&
                                 !mem_except_req &&
                                 (mem_inst[31:26] == 6'b010001) &&
                                 ((mem_inst[25:21] == 5'b00000) ||
                                  (mem_inst[25:21] == 5'b00011) ||
                                  ((mem_inst[25:21] == 5'b00010) &&
                                   ((mem_inst[15:11] == 5'd0) ||
                                    (mem_inst[15:11] == 5'd25) ||
                                    (mem_inst[15:11] == 5'd26) ||
                                    (mem_inst[15:11] == 5'd28) ||
                                    (mem_inst[15:11] == 5'd31))));
    wire [31:0] fpu_gpr_pending_reg =
        (ex_fpu_gpr_transfer && (ex_inst[20:16] != 5'd0) ?
         (32'b1 << ex_inst[20:16]) : 32'd0) |
        (mem_fpu_gpr_transfer && (mem_inst[20:16] != 5'd0) ?
         (32'b1 << mem_inst[20:16]) : 32'd0);

    wire id_is_rdhwr = (id_inst[31:26] == 6'b011111) &&
                       (id_inst[25:21] == 5'b00000) &&
                       ((id_inst[15:11] == 5'd0) || (id_inst[15:11] == 5'd1) ||
                        (id_inst[15:11] == 5'd2) || (id_inst[15:11] == 5'd3) ||
                        (id_inst[15:11] == 5'd29)) &&
                       (id_inst[5:0] == 6'b111011);

    // CP0 reads are serialized through the WB read-data mux.  Treat them as
    // a distinct one-entry resource so adjacent MFC0 instructions
    // cannot observe the previous instruction's CP0 address/selector.
    wire cp0_read_hazard = id_is_mfc0 &&
                           ((ex_mem_to_reg == 2'b11) ||
                            (mem_mem_to_reg == 2'b11) ||
                            (wb_mem_to_reg == 2'b11));
    // COP1 instructions read CU1/FR combinationally from CP0 in ID.  A
    // preceding MTC0 Status is still in flight while it occupies EX/MEM/WB,
    // so decoding COP1 in that window would sample the old CU1/FR value and
    // either raise a false Coprocessor Unusable exception or use the wrong
    // FPR mode.  Use the stage validity tokens rather than the retained
    // control bundles; an empty or squashed slot must not stall unrelated
    // COP1 work.  CP0 writes that already carry an exception cannot commit
    // and therefore are not hazards for this purpose.
    wire ex_cp0_status_write = ex_flush_valid && ex_cp0_we &&
                               !ex_except_req &&
                               (ex_cp0_raddr == 5'd12) &&
                               (ex_cp0_sel == 3'd0);
    wire mem_cp0_status_write = mem_flush_valid && mem_cp0_we &&
                                !mem_except_req &&
                                (mem_cp0_raddr == 5'd12) &&
                                (mem_cp0_sel == 3'd0);
    wire wb_cp0_status_write = wb_arch_valid && wb_cp0_we &&
                               !(wb_except_req && wb_arch_valid) &&
                               (wb_cp0_raddr == 5'd12) &&
                               (wb_cp0_sel == 3'd0);
    // The memory forms are decoded separately from ordinary COP1 arithmetic,
    // but they consume the same CU1 and FR state in ID/EX.  Include them so a
    // Status write cannot let LWC1/LDC1/SWC1/SDC1 or indexed COP1X memory
    // observe the pre-write privilege or register-pair mode.  In nonblocking
    // ROB-FIFO mode an MTC0 Status can also sit inside mips_rob_fifo between
    // MEM and WB, so drain queued ROB entries before decoding COP1 CU1/FR.
    wire rob_cp0_status_pending = (`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                                  (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                                  (`SOC_ROB_FIFO_ENABLE != 0) &&
                                  rob_busy;
    wire fpu_cp0_status_hazard = (fpu_id_valid || fpu_mem_id_valid) &&
                                 id_flush_valid &&
                                 (ex_cp0_status_write ||
                                  mem_cp0_status_write ||
                                  wb_cp0_status_write ||
                                  rob_cp0_status_pending);
    // A tagged load can leave EX/MEM before its data reaches architectural
    // WB.  Its consumer is not limited to a branch/jump: ordinary ALU,
    // address-generation, store, and CP0-source instructions must also wait
    // while the destination tag remains outstanding.  Restricting this check
    // to id_control_valid allowed an `addu` immediately after an LHU/LW to
    // consume the older value from the register file.
    wire nb_load_use_hazard = (`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                               ((nb_load_busy[0] && (nb_load_rd[0] != 0) &&
                                 ((nb_load_rd[0] == id_rs_addr) ||
                                  (nb_load_rd[0] == id_rt_addr))) ||
                                (nb_load_busy[1] && (nb_load_rd[1] != 0) &&
                                 ((nb_load_rd[1] == id_rs_addr) ||
                                  (nb_load_rd[1] == id_rt_addr))) ||
                                (nb_load_busy[2] && (nb_load_rd[2] != 0) &&
                                 ((nb_load_rd[2] == id_rs_addr) ||
                                  (nb_load_rd[2] == id_rt_addr))) ||
                                (nb_load_busy[3] && (nb_load_rd[3] != 0) &&
                                 ((nb_load_rd[3] == id_rs_addr) ||
                                  (nb_load_rd[3] == id_rt_addr))));
    // MFC1/CFC1/MFHC1 write the integer regfile directly in ID.  Stall when
    // WB is using the write port OR when an older EX/MEM instruction targets
    // the same GPR (preventing an older WB write from overwriting the younger
    // ID-stage transfer, i.e., a WAW hazard, and preserving retire-order state).
    wire        fpu_rf_conflict = fpu_id_gpr_write &&
                                  (wb_reg_write ||
                                   ((id_inst[20:16] != 5'd0) &&
                                    ((ex_flush_valid && ex_reg_write &&
                                      (ex_waddr == id_inst[20:16])) ||
                                     (mem_flush_valid && mem_reg_write &&
                                      (mem_waddr == id_inst[20:16])) ||
                                     fpu_gpr_pending_reg[id_inst[20:16]])));
    // ID-stage FPU commits mutate architectural FPR/FCSR/GPR state ahead of
    // WB.  Hold them until older EX/MEM instructions that can still fault in
    // MEM (loads, stores, CACHE ops, ERET) have completed, preserving precise
    // architectural FPU state on AdEL/AdES/TLB/DBE/CacheErr exceptions in both
    // blocking and nonblocking configurations.
    wire        fpu_precise_order_hazard = (`SOC_FPU_ENABLE != 0) &&
                                           (fpu_id_valid || fpu_id_gpr_write ||
                                            fpu_id_gpr_movft) &&
                                           ((ex_flush_valid &&
                                             (ex_mem_read || ex_mem_write ||
                                              ex_cache_op_valid || ex_is_eret)) ||
                                            (mem_flush_valid &&
                                             (mem_mem_read || mem_mem_write ||
                                              mem_cache_op_valid || mem_is_eret)));
    // In nonblocking ROB-FIFO mode, also wait for outstanding nonblocking
    // loads and queued ROB entries to drain so an older faulting load cannot
    // be preceded by speculative FPU state mutations (and retire-aligned FPU
    // snapshots remain exact).
    wire        fpu_nb_order_hazard = (`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                                      (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                                      (`SOC_ROB_FIFO_ENABLE != 0) &&
                                      (fpu_id_valid || fpu_id_gpr_write ||
                                       fpu_id_gpr_movft) &&
                                      ((|nb_load_busy) || rob_busy);
    assign stall_req_id = stall_req_id_raw | fpu_rf_conflict |
                          fpu_lwc1_hazard |
                          cp0_read_hazard |
                          fpu_cp0_status_hazard |
                          nb_load_use_hazard |
                          fpu_precise_order_hazard |
                          fpu_nb_order_hazard;
    
    mips_id_stage u_mips_id_stage (
        .clk           (clk),
        .rst_n         (rst_n),
        .fpu_condition (fpu_conditions),
        .fpu_branch_invert (id_fpu_branch_invert),
        .fpu_fr_enable (cpu_fpu_fr),
        .inst          (id_inst),
        .pc_plus_4     (id_pc_plus_4),
        
        // Writeback port
        .rf_waddr      (rf_waddr_selected),
        .rf_wdata      (rf_wdata_selected),
        .rf_we         (rf_we_selected),
        .srs_current_set(srs_current_set),
        .srs_previous_set(srs_previous_set),
        .srs_shadow_we(srs_shadow_we),
        .srs_shadow_wset(srs_shadow_wset),
        .srs_shadow_waddr(srs_shadow_waddr),
        .srs_shadow_wdata(srs_shadow_wdata),
        .ctx_save_req  (ctx_save_req),
        .ctx_save_done (),
        .ctx_save_data (ctx_save_gpr),
        .ctx_save_srs_data (ctx_save_srs_gpr),
        .ctx_restore_req(ctx_restore_req),
        .ctx_restore_data(ctx_restore_gpr),
        .ctx_restore_srs_data(ctx_restore_srs_gpr),
        .ctx_restore_set(ctx_restore_set),
        .ctx_restore_done(),
        
        // Forwarding
        // Link instructions (JAL/JALR/BGEZAL/BLTZAL/likely) architecturally
        // write PC+8; forward ex_pc_plus_8 so a delay-slot consumer reading
        // $ra/rd from EX receives the link address instead of ALU output.
        .fw_ex_we      (fw_ex_we),
        .fw_ex_waddr   (ex_waddr),
        .fw_ex_val     ((ex_mem_to_reg == 2'b10) ? ex_pc_plus_8 : ex_out),
        .fw_mem_we     (fw_mem_we),
        .fw_mem_waddr  (mem_waddr),
        // SC writes its architectural success bit through the same MEM/WB
        // payload used by retirement. Forward that value to an immediate
        // consumer instead of forwarding the SC address from EX.
        .fw_mem_val    (mem_ex_out_wb),
        .fw_wb_we      (fw_wb_we_selected),
        .fw_wb_waddr   (fw_wb_waddr_selected),
        .fw_wb_val     (fw_wb_val_selected),
        
        // Hazard detection
        // SC has a deferred register result just like a load.  Keep a
        // dependent instruction in ID while SC is in EX, then use the
        // MEM-side success-bit forwarding once its response is available.
        .ex_mem_read   (ex_mem_read ||
                        (ex_mem_write && (ex_mem_op == 3'b111))),
        .ex_waddr      (ex_waddr),
        // An outstanding SC has a load-like result dependency: its success
        // bit is unknown until the data response determines reservation
        // ownership. Hold a dependent consumer until that response arrives.
        .mem_mem_read  (mem_mem_read ||
                        (mem_mem_write && (mem_mem_op == 3'b111) &&
                         !mem_done && !data_data_ok_current)),
        .ex_mem_to_reg (ex_mem_to_reg),
        .mem_mem_to_reg(mem_mem_to_reg),
        .nb_pending_reg(nb_pending_reg),
        .fpu_gpr_pending_reg(fpu_gpr_pending_reg),
        .stall_req     (stall_req_id_raw),
        
        // Branch & Jump
        .branch_taken  (id_branch_taken),
        .branch_likely_annul(id_branch_likely_annul),
        .branch_likely_taken(id_branch_likely_taken),
        .branch_target (id_branch_target),
        .jump_taken    (id_jump_taken),
        .jump_target   (id_jump_target),
        .control_valid (id_control_valid),
        .control_taken (id_control_taken),
        .control_target(id_control_target),
        .control_type  (id_control_type),
        
        // Outputs to ID/EX
        .val_rs        (id_val_rs),
        .val_rt        (id_val_rt),
        .imm_ext       (id_imm_ext),
        .waddr_out     (id_waddr),
        .sa_out        (id_sa),
        .rs_addr       (id_rs_addr),
        .rt_addr       (id_rt_addr),
        .rd_addr       (id_rd_addr),
        .id_cp0_raddr  (id_cp0_raddr),
        .id_cp0_sel    (id_cp0_sel),
        
        // Controls to ID/EX
        .alu_op        (id_alu_op),
        .mdu_op        (id_mdu_op),
        .mdu_start     (id_mdu_start),
        .sel_mdu_out   (id_sel_mdu_out),
        .alu_src       (id_alu_src),
        .reg_write     (id_reg_write),
        .mem_read      (id_mem_read),
        .mem_write     (id_mem_write),
        .mem_op        (id_mem_op),
        .mem_to_reg    (id_mem_to_reg),
        .cache_op_valid(id_cache_op_valid),
        .cache_op      (id_cache_op),

        .illegal_inst  (id_illegal_inst),
        .cp0_we        (id_cp0_we),
        .is_mfc0       (id_is_mfc0),
        .is_eret       (id_is_eret),
        .is_syscall    (id_is_syscall),
        .is_break      (id_is_break),
        .is_di        (id_is_di),
        .is_ei        (id_is_ei),
        .is_wait      (id_is_wait),
        .is_trap       (id_is_trap),
        .trap_op       (id_trap_op),
        .tlb_op        (id_tlb_op)
    );

    // Phase B.4: privileged instruction detection + CU0 gate. If the current
    // ID instruction is MTC0/MFC0/ERET/TLB* or an opt-in shadow-register-set
    // operation and the effective mode is user-mode without Status.CU0
    // override, raise Coprocessor Unusable (ExcCode 11).  RDPGPR/WRPGPR are
    // decoded inside mips_id_stage for their architectural side effects, so
    // detect their fixed encodings here as well; otherwise enabling SRS would
    // accidentally make those privileged operations executable in user mode.
    wire id_is_rdpgpr = (`SOC_SRS_ENABLE != 0) &&
                        (id_inst[31:26] == 6'b010000) &&
                        (id_inst[25:21] == 5'b01010) &&
                        (id_inst[10:6] == 5'd0) &&
                        (id_inst[5:0] == 6'd0);
    wire id_is_wrpgpr = (`SOC_SRS_ENABLE != 0) &&
                        (id_inst[31:26] == 6'b010000) &&
                        (id_inst[25:21] == 5'b01110) &&
                        (id_inst[10:6] == 5'd0) &&
                        (id_inst[5:0] == 6'd0);
    // MFMC0 DI/EI also access Status atomically and are privileged in User
    // mode. Keep them behind the same CU0/kernel gate as MFC0/MTC0 so a
    // userspace instruction cannot change interrupt state before trapping.
    wire id_is_priv     = id_cp0_we | id_is_mfc0 | id_is_di | id_is_ei |
                          id_is_eret | id_is_wait | (|id_tlb_op) |
                          id_is_rdpgpr | id_is_wrpgpr;
    wire id_rdhwr_allowed = id_is_rdhwr && cpu_hwrena[id_inst[15:11]];
    wire id_cpu_unusable = id_is_priv & ~cpu_kernel_mode & ~cpu_cu0 &
                           ~id_rdhwr_allowed;

    wire id_trap_imm = (id_inst[31:26] == 6'b000001) && (id_trap_op >= 4'd6);
    wire [31:0] id_trap_rhs = id_trap_imm ? id_imm_ext : id_val_rt;
    wire id_trap_taken = id_is_trap &&
                         ((id_trap_op == 4'd0 || id_trap_op == 4'd6) ? ($signed(id_val_rs) >= $signed(id_trap_rhs)) :
                          (id_trap_op == 4'd1 || id_trap_op == 4'd7) ? (id_val_rs >= id_trap_rhs) :
                          (id_trap_op == 4'd2 || id_trap_op == 4'd8) ? ($signed(id_val_rs) < $signed(id_trap_rhs)) :
                          (id_trap_op == 4'd3 || id_trap_op == 4'd9) ? (id_val_rs < id_trap_rhs) :
                          (id_trap_op == 4'd4 || id_trap_op == 4'd10) ? (id_val_rs == id_trap_rhs) :
                                                                        (id_val_rs != id_trap_rhs));

    // Exception priority at ID: upstream (IF-origin) > CpU > BREAK > TRAP > SYSCALL > RI.
    wire id_except_req_out = id_except_req_in | id_illegal_inst | id_is_syscall | id_is_break | id_trap_taken
                           | id_cpu_unusable | id_fpu_unusable | id_fpu_exception;
    wire [4:0] id_except_code_out = id_except_req_in ? id_except_code_in :
                                    (id_cpu_unusable || id_fpu_unusable) ? 5'h0B : // CpU
                                    id_fpu_exception ? 5'h0F : // FPE
                                    id_is_break     ? 5'h09 :   // Breakpoint
                                    id_trap_taken   ? 5'h0D :   // Trap
                                    id_is_syscall    ? 5'h08 :   // Sys
                                    id_illegal_inst  ? 5'h0A :   // RI
                                                        5'h00;
    wire id_except_is_tlb_refill_out = id_except_req_in & id_except_is_tlb_refill_in;

    // Phase B.5: delay-slot detector. The current ID-stage instruction is in a
    // delay slot iff the *previous* cycle's ID decoded a control transfer that
    // is advancing. Use control_valid rather than branch_taken: ordinary MIPS
    // branches execute their delay slot even when not taken, and a branch can
    // be held by a data hazard while its resolved taken bit is suppressed.
    // A not-taken branch-likely is the one exception because its slot is
    // annulled by the IF/ID flush.
    reg id_bd_r;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            id_bd_r <= 1'b0;
        else if (if_id_flush)
            id_bd_r <= 1'b0;
        else if (!global_stall &&
                 ((`SOC_DELAY_SLOT_ROLLBACK_ENABLE == 0) || !stall_req_id))
            id_bd_r <= id_control_valid && !id_branch_likely_annul;
    end
    assign id_bd = id_bd_r;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            id_delay_slot_next_pc_r <= 32'd0;
            id_delay_slot_branch_pc_r <= 32'd0;
            id_delay_slot_branch_inst_r <= 32'd0;
        end else if (if_id_flush) begin
            id_delay_slot_next_pc_r <= 32'd0;
            id_delay_slot_branch_pc_r <= 32'd0;
            id_delay_slot_branch_inst_r <= 32'd0;
        end else if (!global_stall &&
                     ((`SOC_DELAY_SLOT_ROLLBACK_ENABLE == 0) || !stall_req_id)) begin
            if (id_control_valid && !id_branch_likely_annul) begin
                id_delay_slot_next_pc_r <= id_control_taken ? id_control_target :
                                           id_pc_plus_4 + 32'd4;
                id_delay_slot_branch_pc_r <= id_pc_plus_4 - 32'd4;
                id_delay_slot_branch_inst_r <= id_inst;
            end else begin
                id_delay_slot_next_pc_r <= 32'd0;
                id_delay_slot_branch_pc_r <= 32'd0;
                id_delay_slot_branch_inst_r <= 32'd0;
            end
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (control_transfer_hist_i = 0;
                 control_transfer_hist_i < 4;
                 control_transfer_hist_i = control_transfer_hist_i + 1) begin
                control_transfer_hist_valid[control_transfer_hist_i]  <= 1'b0;
                control_transfer_hist_pc[control_transfer_hist_i]     <= 32'd0;
                control_transfer_hist_target[control_transfer_hist_i] <= 32'd0;
                control_transfer_hist_inst[control_transfer_hist_i]   <= 32'd0;
            end
        end else if (exception_flush || ctx_restore_req) begin
            for (control_transfer_hist_i = 0;
                 control_transfer_hist_i < 4;
                 control_transfer_hist_i = control_transfer_hist_i + 1) begin
                control_transfer_hist_valid[control_transfer_hist_i]  <= 1'b0;
                control_transfer_hist_pc[control_transfer_hist_i]     <= 32'd0;
                control_transfer_hist_target[control_transfer_hist_i] <= 32'd0;
                control_transfer_hist_inst[control_transfer_hist_i]   <= 32'd0;
            end
        end else if (!global_stall && !stall_req_id) begin
            control_transfer_hist_valid[3]  <= control_transfer_hist_valid[2];
            control_transfer_hist_pc[3]     <= control_transfer_hist_pc[2];
            control_transfer_hist_target[3] <= control_transfer_hist_target[2];
            control_transfer_hist_inst[3]   <= control_transfer_hist_inst[2];
            control_transfer_hist_valid[2]  <= control_transfer_hist_valid[1];
            control_transfer_hist_pc[2]     <= control_transfer_hist_pc[1];
            control_transfer_hist_target[2] <= control_transfer_hist_target[1];
            control_transfer_hist_inst[2]   <= control_transfer_hist_inst[1];
            control_transfer_hist_valid[1]  <= control_transfer_hist_valid[0];
            control_transfer_hist_pc[1]     <= control_transfer_hist_pc[0];
            control_transfer_hist_target[1] <= control_transfer_hist_target[0];
            control_transfer_hist_inst[1]   <= control_transfer_hist_inst[0];
            control_transfer_hist_valid[0]  <= id_control_valid &&
                                               !id_branch_likely_annul;
            control_transfer_hist_pc[0]     <= id_pc_plus_4 - 32'd4;
            control_transfer_hist_target[0] <= id_control_taken ?
                                               id_control_target :
                                               (id_pc_plus_4 + 32'd4);
            control_transfer_hist_inst[0]   <= id_inst;
        end
    end
    
    // =========================================================================
    // ID/EX Pipeline Register
    // =========================================================================
    wire [31:0] ex_val_rs;
    wire [31:0] ex_val_rt;
    wire [31:0] ex_imm_ext;
    wire [4:0]  ex_rd_addr;
    wire [4:0]  ex_sa;
    
    wire [4:0]  ex_alu_op;
    wire [3:0]  ex_mdu_op;
    wire        ex_mdu_start;
    wire        ex_sel_mdu_out;
    wire        ex_alu_src;
    wire linux_irq_restart_hazard_any =
        (`SOC_LINUX_GUEST_ENABLE != 0) &&
        ((ex_flush_valid && irq_ex_gpr_write && (irq_ex_waddr != 5'd0)) ||
         (id_flush_valid && irq_id_gpr_write && (irq_id_waddr != 5'd0)) ||
         (mem_flush_valid && irq_mem_gpr_write && (irq_mem_waddr != 5'd0)) ||
         // A committed load has already produced its architectural value and
         // is safe to interrupt.  Other WB producers still need the restart
         // guard: CP0 reads, ALU/link writes, and control-delay-slot writes
         // can be replay-sensitive at this pipeline boundary.
         (wb_arch_valid && irq_wb_gpr_write && (irq_wb_waddr != 5'd0) &&
          (wb_mem_to_reg != 2'b01)));
    wire linux_irq_restart_hazard_selected =
        (`SOC_LINUX_GUEST_ENABLE != 0) &&
        ((ex_flush_valid && irq_ex_gpr_write &&
          ((irq_ex_waddr == 5'd2) ||
           (irq_ex_waddr == 5'd6) ||
           (irq_ex_waddr == 5'd9) || (irq_ex_waddr == 5'd20))) ||
        (id_flush_valid && irq_id_gpr_write &&
          ((irq_id_waddr == 5'd2) ||
           (irq_id_waddr == 5'd6) ||
           (irq_id_waddr == 5'd9) || (irq_id_waddr == 5'd20))) ||
        (mem_flush_valid && irq_mem_gpr_write &&
          ((irq_mem_waddr == 5'd2) ||
           (irq_mem_waddr == 5'd6) ||
           (irq_mem_waddr == 5'd9) || (irq_mem_waddr == 5'd20))));
    wire linux_irq_restart_hazard_wb_selected =
        (`SOC_LINUX_GUEST_ENABLE != 0) && wb_arch_valid &&
        irq_wb_gpr_write && (irq_wb_waddr != 5'd0) &&
        (wb_mem_to_reg != 2'b01) &&
        ((irq_wb_waddr == 5'd2) ||
         (irq_wb_waddr == 5'd6) ||
         (irq_wb_waddr == 5'd9) || (irq_wb_waddr == 5'd20));
`ifdef SOC_LINUX_IRQ_RESTART_HAZARD_SELECTED
    assign linux_irq_restart_hazard = !wait_state &&
                                      (linux_irq_restart_hazard_selected ||
                                       linux_irq_restart_hazard_wb_selected);
`else
    // Restarting any in-flight register producer across an asynchronous Linux
    // IRQ can replay a side effect before its architectural writeback.  Keep
    // the all-register guard for EX/ID/MEM as the default. WB is already
    // architecturally committed; including it would let a retiring polling
    // load suppress a timer IRQ indefinitely. Once WAIT has retired, held
    // pipeline producers are younger than the saved resume PC and are flushed
    // on wakeup, so they must not suppress the interrupt that wakes the core.
    assign linux_irq_restart_hazard = !wait_state &&
                                      linux_irq_restart_hazard_any;
`endif
    wire [4:0]  ex_cache_op;
    
    mips_id_ex_reg u_mips_id_ex_reg (
        .clk            (clk),
        .rst_n          (rst_n),
        .stall          (global_stall),
        .flush          (flush_id_ex), // bubble
        
        .id_val_rs      (id_val_rs),
        .id_val_rt      (id_val_rt),
        .id_imm_ext     (id_imm_ext),
        .id_pc_plus_8   (id_pc_plus_8),
        .id_inst        (id_inst),
        .id_waddr       (id_waddr),
        .id_rd_addr     (id_rd_addr),
        .id_cp0_raddr   (id_cp0_raddr),
        .id_cp0_sel     (id_cp0_sel),
        .id_sa          (id_sa),
        .id_alu_op      (id_alu_op),
        .id_mdu_op      (id_mdu_op),
        .id_mdu_start   (id_mdu_start),
        .id_illegal_inst(id_illegal_inst),
        .id_except_req  (id_except_req_out),
        .id_except_code (id_except_code_out),
        .id_except_is_data (1'b0),  // IF-origin faults + ID-added (RI/SYS) are never MEM-side
        .id_except_is_tlb_refill (id_except_is_tlb_refill_out),
        .id_bd          (id_bd),
        .id_delay_slot_next_pc(id_delay_slot_next_pc),
        .id_delay_slot_branch_inst(id_delay_slot_branch_inst),
        .id_cp0_we      (id_cp0_we && !id_except_req_out),
        .id_is_eret     (id_is_eret && !id_except_req_out),
        .id_tlb_op      (id_except_req_out ? 3'd0 : id_tlb_op),
        .id_sel_mdu_out (id_sel_mdu_out),
        .id_alu_src     (id_alu_src),
        .id_reg_write   (id_reg_write && !id_except_req_out),
        .id_mem_read    (id_mem_read && !id_except_req_out),
        .id_mem_write   (id_mem_write && !id_except_req_out),
        .id_mem_op      (id_mem_op),
        .id_mem_to_reg  (id_mem_to_reg),
        .id_cache_op_valid(id_cache_op_valid && !id_except_req_out),
        .id_cache_op    (id_cache_op),
        
        .ex_val_rs      (ex_val_rs),
        .ex_val_rt      (ex_val_rt),
        .ex_imm_ext     (ex_imm_ext),
        .ex_pc_plus_8   (ex_pc_plus_8),
        .ex_inst        (ex_inst),
        .ex_waddr       (ex_waddr),
        .ex_rd_addr     (ex_rd_addr),
        .ex_cp0_raddr   (ex_cp0_raddr),
        .ex_cp0_sel     (ex_cp0_sel),
        .ex_sa          (ex_sa),
        .ex_alu_op      (ex_alu_op),
        .ex_mdu_op      (ex_mdu_op),
        .ex_mdu_start   (ex_mdu_start),
        .ex_illegal_inst(ex_illegal_inst),
        .ex_except_req  (ex_except_req),
        .ex_except_code (ex_except_code),
        .ex_except_is_data (ex_except_is_data),
        .ex_except_is_tlb_refill (ex_except_is_tlb_refill),
        .ex_bd          (ex_bd),
        .ex_delay_slot_next_pc(ex_delay_slot_next_pc),
        .ex_delay_slot_branch_inst(ex_delay_slot_branch_inst),
        .ex_cp0_we      (ex_cp0_we),
        .ex_is_eret     (ex_is_eret),
        .ex_tlb_op      (ex_tlb_op),
        .ex_sel_mdu_out (ex_sel_mdu_out),
        .ex_alu_src     (ex_alu_src),
        .ex_reg_write   (ex_reg_write),
        .ex_mem_read    (ex_mem_read),
        .ex_mem_write   (ex_mem_write),
        .ex_mem_op      (ex_mem_op),
        .ex_mem_to_reg  (ex_mem_to_reg),
        .ex_cache_op_valid(ex_cache_op_valid),
        .ex_cache_op    (ex_cache_op)
    );
    
    // =========================================================================
    // EX Stage
    // =========================================================================
    wire [31:0] ex_op_a = ex_val_rs;
    wire [31:0] ex_op_b = ex_alu_src ? ex_imm_ext : ex_val_rt;
    
    wire        ex_overflow;
    wire        ex_zero;
    wire [31:0] ex_hi_val;
    wire [31:0] ex_lo_val;

    // ADD/SUB/ADDI overflow is an architectural synchronous exception. The
    // ALU also reports overflow for its default add operation, so a register
    // write enable is not enough: JAL/JALR write a link register but must not
    // be classified as arithmetic overflow.
    wire ex_signed_arith = (ex_inst[31:26] == 6'b001000) ||
                           ((ex_inst[31:26] == 6'b000000) &&
                            ((ex_inst[5:0] == 6'b100000) ||
                             (ex_inst[5:0] == 6'b100010)));
    wire ex_overflow_exception = ex_overflow && ex_reg_write && ex_signed_arith;
    assign ex_except_req_out = ex_except_req | ex_overflow_exception;
    wire [4:0] ex_except_code_out = ex_except_req ? ex_except_code : 5'h0C;
    // Do not start a speculative MDU operation in EX when an older
    // instruction in MEM/WB already carries a synchronous exception or ERET:
    // ~mdu_ready would otherwise stall the faulting instruction in MEM until
    // MDU commits HI/LO (e.g. ST_ACC on MSUB/MADD), causing double execution
    // after ERET. Asynchronous interrupts still cancel MDU via u_mips_ex_stage
    // .flush (exception_flush | ctx_restore_req), while avoiding an
    // interrupt_accept -> ex_mdu_issue_valid -> mdu_ready -> stall_pc loop.
    wire ex_mdu_issue_valid = ex_mdu_start && !ex_except_req &&
                              !mem_except_req_out && !sync_exception_flush &&
                              !ctx_restore_req;
    
    mips_ex_stage u_mips_ex_stage (
        .clk         (clk),
        .rst_n       (rst_n),
        .flush       (exception_flush | ctx_restore_req),
        .op_a        (ex_op_a),
        .op_b        (ex_op_b),
        .sa          (ex_sa),
        .msbd        (ex_rd_addr),
        .alu_op      (ex_alu_op),
        .mdu_op      (ex_mdu_op),
        .mdu_start   (ex_mdu_issue_valid),
        .sel_mdu_out (ex_sel_mdu_out),
        
        .ex_out      (ex_out),
        .overflow    (ex_overflow),
        .zero        (ex_zero),
        .mdu_ready   (mdu_ready),
        .hi_val      (ex_hi_val),
        .lo_val      (ex_lo_val)
    );
    
    // =========================================================================
    // EX/MEM Pipeline Register
    // =========================================================================
    wire [31:0] mem_val_rt;
    wire [4:0] ex_fpu_store_reg = (ex_inst[31:26] == 6'b010011) ?
                                   ex_inst[15:11] : ex_inst[20:16];
    wire [31:0] ex_fpu_store_data =
                ((`SOC_FPU_ENABLE != 0) &&
                 ((ex_inst[31:26] == 6'b111001) ||
                  ((ex_inst[31:26] == 6'b010011) && ex_inst[5:0] == 6'h08))) ?
                fpr[ex_fpu_store_reg] :
                ((`SOC_FPU_ENABLE != 0) &&
                 ((ex_inst[31:26] == 6'b111101) ||
                  ((ex_inst[31:26] == 6'b010011) &&
                   (ex_inst[5:0] == 6'h09 || ex_inst[5:0] == 6'h0d)))) ?
                fpr[ex_fpu_store_reg] : ex_val_rt;
    wire [4:0]  mem_rd_addr;
    // Only ordinary cacheable loads use the decoupled issue path.  MMU
    // faults, uncached accesses, stores, CACHE operations, and LL/SC remain
    // blocking: the atomic pair needs the established reservation/response
    // ordering and must not be reduced to an ordinary tagged load.
    // LUXC1/SUXC1 ignore EffectiveAddress[2:0], so every doubleword form
    // consists of exactly two aligned word beats.
    wire [1:0] mem_last_double_phase = 2'd1;
    wire [31:0] mem_double_base_addr = mem_unaligned_double_mem ?
                                       {mem_ex_out[31:3], 3'b000} :
                                       mem_ex_out;
    assign mem_access_addr = mem_double_base_addr +
                             {28'd0, mem_double_phase, 2'b00};
    wire mem_double_align_fault = mem_double_mem &&
                                  !mem_unaligned_double_mem &&
                                  (mem_ex_out[2:0] != 3'b000);
    wire mem_enable_nb_load = (`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                              (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                              (`SOC_ROB_FIFO_ENABLE != 0) &&
                              !fpu_mem_lwc1 &&
                              (mem_inst[31:26] != 6'b110000) &&
                              (mem_inst[31:26] != 6'b111000) &&
                              !mem_double_mem &&
                              !data_uncacheable &&
                              // The prototype L1 owns the on-chip SRAM
                              // window by default.  The explicit DDR opt-in
                              // extends the same tagged request/ROB
                              // contract to the behavioral DDR model; keep
                              // all other physical regions on the blocking
                              // response path.
                              ((data_addr[31:16] == 16'h0000) ||
                               ((`SOC_L1_NONBLOCKING_DDR_ENABLE != 0) &&
                                (data_addr >= `SOC_DDR_BASE) &&
                                (data_addr < (`SOC_DDR_BASE + `SOC_DDR_SIZE))));

    assign dmem_translate_req = ((mem_mem_read | mem_mem_write) & ~mem_done) |
                                (mem_cache_op_valid & ~mem_done);
    assign dmem_translation_fault = (~mmu_d_ok & dmem_translate_req &
                                     !hw_walker_d_miss) || hw_walker_d_fault;
    // A D-side walker miss must hold the MEM operation without exposing the
    // untranslated address to the data fabric.  The architectural exception
    // remains deferred until the walker returns a latched fault.
    reg completed_mem_bus_fault_q;
    reg completed_mem_cache_fault_q;
    assign dmem_request_blocked = dmem_translation_fault | hw_walker_d_miss |
                                  completed_mem_bus_fault_q |
                                  completed_mem_cache_fault_q;

    wire [4:0] d_fault_capture_code = hw_walker_d_fault ?
                                      (mem_mem_write ? 5'h03 : 5'h02) :
                                      (mmu_d_fault_type == 3'b010) ? 5'h03 :
                                      (mmu_d_fault_type == 3'b011) ? 5'h01 :
                                      (mmu_d_fault_type == 3'b110) ? 5'h18 :
                                      (mmu_d_fault_type == 3'b100) ? 5'h04 :
                                      (mmu_d_fault_type == 3'b101) ? 5'h05 :
                                                                      5'h02;
    // Translation and the external data port operate on the current aligned
    // beat (`mem_access_addr`).  COP1X unaligned doubleword operations define
    // their effective address after clearing the low three bits.  Keep that
    // aligned base for beat 0, but preserve the phase-1 beat address when the
    // second page faults so BadVAddr identifies the page that actually failed.
    wire [31:0] d_fault_capture_vaddr = mem_unaligned_double_mem ?
                                         ((mem_double_phase == 2'd0) ?
                                          mem_double_base_addr : mem_access_addr) :
                                         mem_access_addr;

    // The MEM/WB and ROB control bundles are flushed on the same edge that
    // CP0 consumes a translation exception.  Keep the original virtual
    // address independently of that flush so BadVAddr/EntryHi cannot be
    // replaced by the following bubble (or by a younger instruction).
    reg        d_fault_vaddr_pending_q;
    reg [31:0] d_fault_vaddr_q;
    // Fault ownership travels with the virtual address.  A pending address
    // without an instruction identity can be consumed by an unrelated WB
    // exception after an older flush, which corrupts CP0 BadVAddr.
    reg [31:0] d_fault_owner_pc_q;
    reg [31:0] d_fault_owner_inst_q;
    reg [4:0]  d_fault_owner_code_q;
    reg        d_fault_owner_write_q;
    reg [7:0]  d_fault_owner_asid_q;
    wire d_fault_owner_match = d_fault_vaddr_pending_q &&
                               wb_except_req && wb_arch_valid &&
                               wb_except_is_data &&
                               (wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q &&
                               wb_inst == d_fault_owner_inst_q &&
                               wb_except_code == d_fault_owner_code_q &&
                               wb_mem_write_trace == d_fault_owner_write_q &&
                               cp0_asid == d_fault_owner_asid_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            d_fault_vaddr_pending_q <= 1'b0;
            d_fault_vaddr_q         <= 32'd0;
            d_fault_owner_pc_q      <= 32'd0;
            d_fault_owner_inst_q    <= 32'd0;
            d_fault_owner_code_q    <= 5'd0;
            d_fault_owner_write_q   <= 1'b0;
            d_fault_owner_asid_q    <= 8'd0;
        end else if (ctx_restore_req) begin
            // A scheduler restore changes the architectural address space and
            // flushes all in-flight instructions. Clear the token before
            // evaluating a coincident WB bundle so the incoming task cannot
            // consume stale fault metadata.
            d_fault_vaddr_pending_q <= 1'b0;
        end else if (d_fault_owner_match) begin
            // CP0 samples bad_vaddr combinationally before this edge. Clear
            // the consumed token only after its owning exception commits.
            d_fault_vaddr_pending_q <= 1'b0;
        end else if (wb_is_eret && wb_commit_valid) begin
            d_fault_vaddr_pending_q <= 1'b0;
        end else if (exception_flush) begin
            // Any flush that is not the matching data exception proves that
            // the pending MEM owner was squashed.  Do not retain its address
            // for a later instruction.  The matching data exception is
            // sampled by CP0 through bad_vaddr on this same edge.
            if (!d_fault_owner_match) begin
                d_fault_vaddr_pending_q <= 1'b0;
            end
        end else if (dmem_translation_fault && !d_fault_vaddr_pending_q) begin
            // Capture only after an older exception/flush has had the chance
            // to discard a younger MEM fault in this cycle.  Otherwise a
            // younger address could survive the flush and be consumed by a
            // later unrelated WB exception.
            d_fault_vaddr_pending_q <= 1'b1;
            d_fault_vaddr_q         <= d_fault_capture_vaddr;
            d_fault_owner_pc_q      <= mem_pc;
            d_fault_owner_inst_q    <= mem_inst;
            d_fault_owner_code_q    <= d_fault_capture_code;
            d_fault_owner_write_q   <= mem_mem_write;
            d_fault_owner_asid_q    <= cp0_asid;
        end
    end

`ifdef SVA_ENABLE
    // Synchronous translation faults have priority over asynchronous IRQs.
    // Losing this ordering flushes the faulting instruction before CP0 can
    // update BadVAddr/EntryHi and makes a software TLB refill impossible.
    property p_sync_translation_fault_priority;
        @(posedge clk) disable iff (!rst_n)
            (if_fault_req || dmem_translation_fault) |-> !interrupt_accept;
    endproperty
    assert property (p_sync_translation_fault_priority)
        else $error("synchronous translation fault was preempted by IRQ");

    // A blocking data request remains the owner of MEM until its response
    // edge. In particular, the address-accepted/waiting-response cycle must
    // not be mistaken for an idle cycle by interrupt arbitration.
    property p_blocking_mem_irq_barrier;
        @(posedge clk) disable iff (!rst_n)
            (data_req_raw && !data_data_ok_current) |-> !interrupt_accept;
    endproperty
    assert property (p_blocking_mem_irq_barrier)
        else $error("blocking MEM request was interrupted before response");

    property p_d_fault_owner_stable;
        @(posedge clk) disable iff (!rst_n)
            (d_fault_vaddr_pending_q && !exception_flush &&
             !ctx_restore_req) |=>
                d_fault_vaddr_pending_q &&
                $stable(d_fault_vaddr_q) &&
                $stable(d_fault_owner_pc_q) &&
                $stable(d_fault_owner_inst_q) &&
                $stable(d_fault_owner_code_q) &&
                $stable(d_fault_owner_write_q) &&
                $stable(d_fault_owner_asid_q);
    endproperty
    assert property (p_d_fault_owner_stable)
        else $error("pending D fault owner changed before commit or squash");

    property p_d_fault_context_restore_clear;
        @(posedge clk) disable iff (!rst_n)
            (ctx_restore_req && d_fault_vaddr_pending_q) |=> !d_fault_vaddr_pending_q;
    endproperty
    assert property (p_d_fault_context_restore_clear)
        else $error("context restore retained a stale D fault owner");

    property p_d_fault_capture_has_owner;
        @(posedge clk) disable iff (!rst_n)
            (dmem_translation_fault && !d_fault_vaddr_pending_q) |=>
                d_fault_vaddr_pending_q &&
                d_fault_owner_inst_q != 32'd0;
    endproperty
    assert property (p_d_fault_capture_has_owner)
        else $error("D translation fault captured without an instruction owner");

    property p_d_fault_mismatch_is_squashed;
        @(posedge clk) disable iff (!rst_n)
            (d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid &&
             wb_except_is_data && !d_fault_owner_match) |=>
                !d_fault_vaddr_pending_q;
    endproperty
    assert property (p_d_fault_mismatch_is_squashed)
        else $error("mismatched data exception retained a stale D fault owner");

    property p_d_fault_matching_commit_identity;
        @(posedge clk) disable iff (!rst_n)
            d_fault_owner_match |->
                ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) &&
                (wb_inst == d_fault_owner_inst_q) &&
                (wb_except_code == d_fault_owner_code_q) &&
                (wb_mem_write_trace == d_fault_owner_write_q) &&
                (cp0_asid == d_fault_owner_asid_q);
    endproperty
    assert property (p_d_fault_matching_commit_identity)
        else $error("matching data exception lost its D fault owner identity");
`endif

    assign fpu_mem_lwc1 = (`SOC_FPU_ENABLE != 0) &&
                          mem_mem_read &&
                          ((mem_inst[31:26] == 6'b110001) ||
                           ((mem_inst[31:26] == 6'b010011) &&
                            mem_inst[5:0] == 6'h00));
    assign fpu_mem_swc1 = (`SOC_FPU_ENABLE != 0) &&
                          mem_mem_write &&
                          ((mem_inst[31:26] == 6'b111001) ||
                           ((mem_inst[31:26] == 6'b010011) &&
                            mem_inst[5:0] == 6'h08));
    assign fpu_mem_lwc1_commit = fpu_mem_lwc1 && data_data_ok_current &&
                                 !(data_bus_error_current === 1'b1) &&
                                 !(data_cache_error_current === 1'b1) &&
                                 !dmem_request_blocked;
    assign fpu_mem_ldc1_commit = mem_double_mem &&
                                 ((mem_inst[31:26] == 6'b110101) ||
                                  ((mem_inst[31:26] == 6'b010011) &&
                                   (mem_inst[5:0] == 6'h01 ||
                                    mem_inst[5:0] == 6'h05))) &&
                                 mem_mem_read &&
                                 (mem_double_phase == mem_last_double_phase) &&
                                 data_data_ok_current &&
                                 !(data_bus_error_current === 1'b1) &&
                                 !(data_cache_error_current === 1'b1) &&
                                 !dmem_request_blocked;
    assign mem_fpu_store_data = fpu_mem_swc1 ?
                                fpr[mem_fpu_reg] :
                                (mem_double_mem &&
                                 ((mem_inst[31:26] == 6'b111101) ||
                                  ((mem_inst[31:26] == 6'b010011) &&
                                   (mem_inst[5:0] == 6'h09 ||
                                    mem_inst[5:0] == 6'h0d))) ?
                                 (mem_double_phase != 2'd0 ? fpu_double_high_word(mem_fpu_reg) :
                                                      fpr[mem_fpu_reg]) : mem_val_rt);
    assign mem_fpu_store_data_hi = (mem_double_mem && mem_mem_write) ?
                                   fpu_double_high_word(mem_fpu_reg) : 32'd0;
    
    mips_ex_mem_reg u_mips_ex_mem_reg (
        .clk             (clk),
        .rst_n           (rst_n),
        .stall           (global_stall),
        .flush           (flush_ex_mem),
        // Advance EX/MEM on a nonblocking address handshake, not merely on
        // a cache-ready level. Otherwise a held load can be transferred and
        // allocated repeatedly while the cache remains ready.
        // A nonblocking load may normally advance EX/MEM on its address
        // handshake even while the front end is stalled.  Do not use that
        // bypass while the EX instruction is launching or waiting on the
        // multi-cycle MDU: otherwise a MUL can be captured with the previous
        // product before its completion edge.
        .dmem_addr_ok    (data_addr_ok_effective && data_req && mdu_ready),
        .dmem_data_ok    (data_data_ok_current),
        .enable_nonblocking_load(mem_enable_nb_load),
        .cache_op_done   (data_cache_op_done),
        
        .ex_out          (ex_out),
        .ex_val_rt       (ex_fpu_store_data),
        .ex_pc_plus_8    (ex_pc_plus_8),
        .ex_inst         (ex_inst),
        .ex_waddr        (ex_waddr),
        .ex_rd_addr      (ex_rd_addr),
        .ex_cp0_raddr    (ex_cp0_raddr),
        .ex_cp0_sel      (ex_cp0_sel),
        .ex_reg_write    (ex_reg_write),
        .ex_cp0_we       (ex_cp0_we),
        .ex_is_eret      (ex_is_eret),
        .ex_tlb_op       (ex_tlb_op),
        .ex_except_req   (ex_except_req_out),
        .ex_except_code  (ex_except_code_out),
        .ex_except_is_data (ex_except_is_data),
        .ex_except_is_tlb_refill (ex_except_is_tlb_refill),
        .ex_bd           (ex_bd),
        .ex_delay_slot_next_pc(ex_delay_slot_next_pc),
        .ex_delay_slot_branch_inst(ex_delay_slot_branch_inst),
        .ex_mem_read     (ex_mem_read),
        .ex_mem_write    (ex_mem_write),
        .ex_mem_op       (ex_mem_op),
        .ex_mem_to_reg   (ex_mem_to_reg),
        .ex_cache_op_valid(ex_cache_op_valid),
        .ex_cache_op     (ex_cache_op),
        
        .mem_ex_out      (mem_ex_out),
        .mem_val_rt      (mem_val_rt),
        .mem_pc_plus_8   (mem_pc_plus_8),
        .mem_inst        (mem_inst),
        .mem_waddr       (mem_waddr),
        .mem_rd_addr     (mem_rd_addr),
        .mem_cp0_raddr   (mem_cp0_raddr),
        .mem_cp0_sel     (mem_cp0_sel),
        .mem_reg_write   (mem_reg_write),
        .mem_cp0_we      (mem_cp0_we),
        .mem_is_eret     (mem_is_eret),
        .mem_tlb_op      (mem_tlb_op),
        .mem_except_req  (mem_except_req),
        .mem_except_code (mem_except_code),
        .mem_except_is_data (mem_except_is_data),
        .mem_except_is_tlb_refill (mem_except_is_tlb_refill),
        .mem_bd          (mem_bd),
        .mem_delay_slot_next_pc(mem_delay_slot_next_pc),
        .mem_delay_slot_branch_inst(mem_delay_slot_branch_inst),
        .mem_mem_read    (mem_mem_read),
        .mem_mem_write   (mem_mem_write),
        .mem_mem_op      (mem_mem_op),
        .mem_mem_to_reg  (mem_mem_to_reg),
        .mem_cache_op_valid(mem_cache_op_valid),
        .mem_cache_op    (mem_cache_op),
        .mem_done        (mem_done),
        .mem_double_phase(mem_double_phase)
    );
    
    // =========================================================================
    // MEM Stage
    // =========================================================================
    wire        mem_adel_exception;
    wire        mem_ades_exception;
    wire        mem_cache_op_fault;
    wire [31:0] cache_op_vaddr;
    wire        data_we_raw;
    
    mips_mem_stage u_mips_mem_stage (
        .mem_ex_out      (mem_access_addr),
        .mem_val_rt      (mem_fpu_store_data),
        .mem_read        (mem_mem_read),
        .mem_write       (mem_mem_write),
        .mem_op          (mem_mem_op),
        .mem_done        (mem_done),
        .mem_unaligned_double(mem_unaligned_double_mem),
        .mem_double_phase(mem_double_phase),
        .mem_double_store_low(fpr[mem_fpu_reg]),
        .mem_double_store_high(mem_fpu_store_data_hi),
        .enable_nonblocking_load(mem_enable_nb_load),
        .reverse_endian  (cpu_reverse_endian),
        .mem_cache_op_valid(mem_cache_op_valid),
        .mem_cache_op    (mem_cache_op),
        
        .dmem_rdata      (data_rdata),
        .dmem_addr       (mem_vaddr),
        .dmem_wdata      (data_wdata),
        .dmem_we         (data_we_raw),
        .dmem_be         (data_be),
        .dmem_en         (data_req_raw),
        .dmem_addr_ok    (data_addr_ok_effective),
        .dmem_data_ok    (data_data_ok_current),
        .translation_fault(dmem_request_blocked | mem_double_align_fault),
        .cache_op_done   (data_cache_op_done),
        .cache_op_error  (data_cache_op_error),
        
        .stall_req_mem   (stall_req_mem),
        .cache_op_valid  (data_cache_op_valid),
        .cache_op        (data_cache_op),
        .cache_op_addr   (cache_op_vaddr),
        .cache_op_fault  (mem_cache_op_fault),
        
        .mem_rdata_ext   (mem_rdata_fmt),
        .adel_exception  (mem_adel_exception),
        .ades_exception  (mem_ades_exception)
    );

    wire is_ll_mem = mem_mem_read  && (mem_mem_op == 3'b111);
    wire is_sc_mem = mem_mem_write && (mem_mem_op == 3'b111);
    assign data_atomic = is_ll_mem || is_sc_mem;
    // Coherency producers normally emit physical addresses, but the legacy
    // kseg1 test/integration path may emit its uncached virtual alias.
    function [31:0] normalize_ll_snoop_addr;
        input [31:0] addr;
        begin
            normalize_ll_snoop_addr = ((addr[31:28] == 4'hA) &&
                                       (addr[27:16] == 12'd0)) ?
                                      {16'd0, addr[15:0]} : addr;
        end
    endfunction
    wire [31:0] coh_snoop_addr_phys = normalize_ll_snoop_addr(coh_snoop_addr);
    wire [31:0] reservation_data_addr = normalize_ll_snoop_addr(data_addr);
    wire sc_reservation_match = ll_reservation_valid &&
                                 (ll_reservation_addr == reservation_data_addr);
    assign data_we = data_we_raw && (!is_sc_mem || sc_reservation_match);
    assign mem_ex_out_wb = is_sc_mem ? {31'd0, sc_reservation_match} : mem_ex_out;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ll_reservation_valid <= 1'b0;
            ll_reservation_addr  <= 32'd0;
            lladdr_visible       <= 32'd0;
            sc_trace_addr        <= 32'd0;
        end else if (ctx_restore_req) begin
            // A reservation belongs to the executing thread, not to the
            // destination task. Never carry LL/SC state across a switch.
            ll_reservation_valid <= 1'b0;
            ll_reservation_addr  <= 32'd0;
            lladdr_visible       <= 32'd0;
            sc_trace_addr        <= 32'd0;
        end else if (exception_flush) begin
            // An exception boundary terminates the atomic sequence.  This
            // prevents an SC after SYSCALL/interrupt/ERET from inheriting an
            // LL reservation created before the handler ran.
            ll_reservation_valid <= 1'b0;
            ll_reservation_addr  <= 32'd0;
            lladdr_visible       <= 32'd0;
            sc_trace_addr        <= 32'd0;
        end else if (coh_snoop_valid &&
                     (ll_reservation_addr[31:5] == coh_snoop_addr_phys[31:5])) begin
            ll_reservation_valid <= 1'b0;
        end else if (data_req_raw && is_sc_mem && !data_data_ok_current) begin
            // Capture the effective SC address at request issue as well as
            // at response.  A held/cacheable transaction can advance the
            // retire bundle before the response-side sample is visible.
            sc_trace_addr <= {mem_vaddr[31:2], 2'b00};
        end else if (data_data_ok_current) begin
            if (is_sc_mem) begin
                sc_trace_addr <= {mem_vaddr[31:2], 2'b00};
                // Linux guest compatibility is opt-in.  The default strict
                // contract consumes every completed SC attempt, including a
                // failed or mismatched attempt; the Linux bring-up profile
                // retains the reservation to match its reference machine.
                if (`SOC_LINUX_GUEST_ENABLE == 0)
                    ll_reservation_valid <= 1'b0;
            end
            if (is_ll_mem) begin
                ll_reservation_valid <= 1'b1;
                ll_reservation_addr  <= reservation_data_addr;
                lladdr_visible       <= {mem_vaddr[31:2], 2'b00};
            end else if (mem_mem_write && !is_sc_mem) begin
                ll_reservation_valid <= 1'b0;
            end
        end
    end

    // Phase B.3.d: fold MMU D-side fault into MEM-stage exception path.
    // Priority within MEM stage: upstream (mem_except_req) > MMU fault >
    // AdEL/AdES. Under SOC_MMU_ENABLE=0 mmu_d_ok is always 1 → this reduces
    // to the pre-B.3.d AdEL/AdES-only behaviour.
    //   MMU fault_type encoding: 010=TLBS, 011=Mod, else (001) → TLBL.
    wire        mem_mmu_fault      = dmem_translation_fault;
    wire [4:0]  mem_mmu_fault_code = hw_walker_d_fault ?
                                     (mem_mem_write ? 5'h03 : 5'h02) :
                                     (mmu_d_fault_type == 3'b010) ? 5'h03 :  // TLBS
                                     (mmu_d_fault_type == 3'b011) ? 5'h01 :  // Mod
                                     (mmu_d_fault_type == 3'b110) ? 5'h18 :  // MCheck
                                     (mmu_d_fault_type == 3'b100) ? 5'h04 :  // AdEL (user kseg)
                                     (mmu_d_fault_type == 3'b101) ? 5'h05 :  // AdES (user kseg)
                                                                     5'h02;  // TLBL
    wire mem_mmu_refill = mem_mmu_fault & !hw_walker_d_fault &
                          ((mmu_d_fault_type == 3'b001) || (mmu_d_fault_type == 3'b010)) &
                          ~mmu_dlookup_hit;
    wire mem_bus_fault_now  = data_req & data_data_ok_current & (data_bus_error_current === 1'b1);
    wire mem_cache_fault_now= data_req & data_data_ok_current & (data_cache_error_current === 1'b1);
    wire mem_bus_fault      = mem_bus_fault_now | completed_mem_bus_fault_q;
    wire mem_cache_fault    = mem_cache_fault_now | completed_mem_cache_fault_q;
    wire mem_cache_op_fault_seen = mem_cache_op_fault |
                                   (data_cache_op_valid & data_cache_op_done &
                                    (data_cache_op_error === 1'b1));
    assign mem_except_req_out = mem_except_req | mem_mmu_fault | mem_double_align_fault | mem_cache_fault |
                                mem_cache_op_fault_seen | mem_bus_fault
                              | mem_adel_exception | mem_ades_exception;
    wire [4:0] mem_except_code_out = mem_except_req      ? mem_except_code
                                   : mem_mmu_fault       ? mem_mmu_fault_code
                                   : mem_double_align_fault ? (mem_mem_write ? 5'h05 : 5'h04)
                                   : (mem_cache_fault || mem_cache_op_fault_seen) ? 5'h1E // CacheErr
                                   : mem_bus_fault       ? 5'h07 // DBE
                                   : mem_adel_exception  ? 5'h04
                                   : mem_ades_exception  ? 5'h05
                                                          : 5'h00;
    // Upstream (IF-origin) faults keep their is_data (=0); any fault added at
    // MEM stage is MEM-origin (data-address related), so is_data becomes 1.
    wire mem_except_is_data_out = mem_except_req ? mem_except_is_data : 1'b1;
    wire mem_except_is_tlb_refill_out = mem_except_req ? mem_except_is_tlb_refill
                                                        : mem_mmu_refill;
    
    // =========================================================================
    // MEM/WB Pipeline Register
    // =========================================================================
    wire [31:0] wb_rdata_fmt;
    wire [31:0] wb_ex_out;
    wire        wb_mem_read_trace;
    wire [2:0]  wb_mem_op_trace;
    reg  [31:0] completed_load_data;

    wire ex_mem_bundle_advance = (!global_stall ||
                                  (mem_enable_nb_load && mem_mem_read &&
                                   !mem_done && data_addr_ok_effective &&
                                   data_req && mdu_ready)) &&
                                 !(mem_double_mem && data_data_ok_current);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            completed_load_data         <= 32'd0;
            completed_mem_bus_fault_q   <= 1'b0;
            completed_mem_cache_fault_q <= 1'b0;
        end else if (flush_ex_mem) begin
            completed_load_data         <= 32'd0;
            completed_mem_bus_fault_q   <= 1'b0;
            completed_mem_cache_fault_q <= 1'b0;
        end else begin
            if (data_data_ok_current && mem_mem_read)
                completed_load_data <= mem_rdata_fmt;
            if (ex_mem_bundle_advance) begin
                completed_mem_bus_fault_q   <= 1'b0;
                completed_mem_cache_fault_q <= 1'b0;
            end else begin
                if (mem_bus_fault_now)
                    completed_mem_bus_fault_q <= 1'b1;
                if (mem_cache_fault_now)
                    completed_mem_cache_fault_q <= 1'b1;
            end
        end
    end

    // A blocking response can complete while an unrelated front-end stall
    // keeps the MEM bundle in place. The cache response is one cycle wide, so
    // use its captured value when that completed load is eventually allocated.
    wire [31:0] rob_mem_rdata_fmt = (mem_mem_read && mem_done) ?
                                    completed_load_data : mem_rdata_fmt;
    
    // In-order-retirement completion buffer (mini-ROB). Stage 2: DEPTH=2,
    // real circular-buffer bookkeeping now runs, but is still a bit-exact
    // drop-in for the old MEM/WB register because the D-cache is still
    // blocking (see mips_rob.v header comment). Ports match mips_mem_wb_reg
    // exactly.
    // The current D-cache is blocking, so use the proven single-entry
    // retirement path. The depth-2 bookkeeping path remains opt-in until its
    // late-response capture semantics are closed.
    // The opt-in nonblocking path reserves the full architectural commit
    // depth before a late-response cache is connected.  The blocking default
    // remains DEPTH=1 and retains its cycle-for-cycle retirement behavior.
    localparam integer ROB_DEPTH = ((`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                                    (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                                    (`SOC_ROB_FIFO_ENABLE != 0)) ? 4 : 1;
    // Couple a cacheable load address handshake to ROB capacity. A load may
    // be accepted while an unrelated front-end stall is active, but the ROB
    // must be allowed to allocate that same request. Conversely, a full ROB
    // must hide addr_ok from MEM/cache so a response cannot arrive for a
    // nonexistent slot.
    // A cacheable nonblocking load is issued once while its MEM bundle is
    // held. The state is cleared when that bundle advances, allowing a later
    // dynamic instance at the same PC to issue normally.
    reg        nb_mem_issue_valid_q;
    reg [31:0] nb_mem_issue_pc_q;
    wire nb_mem_issue_active = nb_mem_issue_valid_q &&
                               mem_enable_nb_load && mem_mem_read &&
                               (nb_mem_issue_pc_q == mem_pc_plus_8);
    wire nb_rob_issue = mem_enable_nb_load && data_req &&
                        data_addr_ok_effective && rob_alloc_ready;
    // A blocking response is a one-cycle architectural event.  It must be
    // captured even when an unrelated IF/exception stall is asserted in the
    // same cycle; otherwise the cache drops data_ok and MEM/WB later samples
    // an invalid bus value.  Nonblocking issue/ROB backpressure retains its
    // original priority.
    // Two-beat COP1/COP1X accesses remain in EX/MEM until mem_done (or an
    // unblocked fault) advances the bundle; committing beat 0 into the
    // legacy ROB would fire wb_valid prematurely and swallow beat-1 faults.
    wire blocking_response_commit = data_data_ok_current &&
                                    (mem_mem_read || mem_mem_write) &&
                                    !mem_double_mem;
    wire rob_stall = global_stall && !rob_head_ready && !nb_rob_issue &&
                     !blocking_response_commit;
    wire nb_rob_block = mem_enable_nb_load && data_req_raw && !rob_alloc_ready;
    assign data_req = data_req_raw && !nb_rob_block &&
                      !nb_mem_issue_active;
    assign data_addr_ok_effective = data_addr_ok && !nb_rob_block;
    // A nonblocking load must not occupy a ROB slot until its cache request
    // has actually handshaken.  `mem_done` is the legacy MEM-stage completion
    // signal and may be asserted while the cache is still backpressuring the
    // request; admitting that bubble creates an unmatchable, permanently
    // unready ROB entry.  Faulted requests are admitted so exception ordering
    // remains precise.
    wire nb_load_alloc_eligible = !nb_mem_issue_active &&
                                  (dmem_translation_fault ||
                                  mem_adel_exception || mem_ades_exception ||
                                  (data_req && data_addr_ok_effective));
    // The FIFO must not admit a blocking/uncached load at address acceptance:
    // its data is not available until the later data_ok edge, and no tagged
    // response will ever complete that entry.  Nonblocking cacheable loads
    // are the one exception: their address handshake allocates an unready
    // entry which is completed by the tagged response path.
    // This must match the advance condition in mips_ex_mem_reg. In
    // particular, an IF-side stall can hold EX/MEM while the FIFO head is
    // ready; allocating the held bundle again would create duplicate retire
    // records and duplicate architectural writes. A tagged nonblocking load
    // is the one intentional exception: its address handshake transfers the
    // instruction to the ROB before the late data response arrives.
    wire mem_pipeline_advance = (!global_stall_pre_rob) ||
                                (mem_enable_nb_load && mem_mem_read &&
                                 !mem_done && data_req &&
                                 data_addr_ok_effective);
    // The FIFO may be able to accept an entry while EX/MEM is still holding
    // the same bundle (for example at a refill/ROB stall boundary). Keep a
    // one-shot ownership record for every MEM bundle, not only loads, so a
    // held ALU instruction cannot be allocated twice and retire twice.
    reg        rob_mem_bundle_valid_q;
    reg [31:0] rob_mem_bundle_pc_q;
    reg [31:0] rob_mem_bundle_inst_q;
    wire rob_mem_bundle_already_allocated = rob_mem_bundle_valid_q &&
                                             (rob_mem_bundle_pc_q == mem_pc_plus_8) &&
                                             (rob_mem_bundle_inst_q == mem_inst);
    wire rob_alloc_valid = (mem_pc_plus_8 >= 32'd8) && mem_pipeline_advance &&
                           !rob_mem_bundle_already_allocated &&
                           (mem_enable_nb_load && mem_mem_read ?
                            nb_load_alloc_eligible :
                            (mem_mem_read ?
                             (mem_done || data_data_ok_current ||
                              dmem_translation_fault || mem_adel_exception ||
                              mem_ades_exception) :
                             ((!mem_mem_write) || mem_done ||
                              data_data_ok_current || dmem_translation_fault ||
                              mem_adel_exception || mem_ades_exception)));
    wire rob_ready_at_alloc = !mem_mem_read ||
                              ((!mem_enable_nb_load) && data_data_ok_current) ||
                              mem_done ||
                              dmem_translation_fault || mem_adel_exception;
    wire rob_complete_valid = (`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                              (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                              (`SOC_ROB_FIFO_ENABLE != 0) && data_data_ok &&
                              data_resp_id[3];
    wire [1:0] rob_complete_tag = data_resp_id[1:0];
    wire nb_load_alloc = (`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                         (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                         (`SOC_ROB_FIFO_ENABLE != 0) &&
                         mem_enable_nb_load && mem_mem_read && data_req &&
                         data_addr_ok_effective && (mem_waddr != 0);
    wire nb_load_request_accepted = (`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                                    (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                                    (`SOC_ROB_FIFO_ENABLE != 0) &&
                                    mem_enable_nb_load && mem_mem_read &&
                                    data_req && data_addr_ok_effective;

    wire rob_alloc_fire = rob_alloc_valid && rob_alloc_ready && !rob_stall;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rob_mem_bundle_valid_q <= 1'b0;
            rob_mem_bundle_pc_q    <= 32'd0;
            rob_mem_bundle_inst_q  <= 32'd0;
        end else if (flush_mem_wb) begin
            rob_mem_bundle_valid_q <= 1'b0;
            rob_mem_bundle_pc_q    <= 32'd0;
            rob_mem_bundle_inst_q  <= 32'd0;
        end else begin
            if (rob_mem_bundle_valid_q && !rob_mem_bundle_already_allocated)
                rob_mem_bundle_valid_q <= 1'b0;
            if (rob_alloc_fire) begin
                rob_mem_bundle_valid_q <= 1'b1;
                rob_mem_bundle_pc_q    <= mem_pc_plus_8;
                rob_mem_bundle_inst_q  <= mem_inst;
            end
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            nb_mem_issue_valid_q <= 1'b0;
            nb_mem_issue_pc_q    <= 32'd0;
        end else if (flush_mem_wb) begin
            nb_mem_issue_valid_q <= 1'b0;
            nb_mem_issue_pc_q    <= 32'd0;
        end else begin
            if (nb_mem_issue_valid_q &&
                (mem_pc_plus_8 != nb_mem_issue_pc_q ||
                 !mem_enable_nb_load || !mem_mem_read)) begin
                nb_mem_issue_valid_q <= 1'b0;
            end
            if (nb_load_request_accepted) begin
                nb_mem_issue_valid_q <= 1'b1;
                nb_mem_issue_pc_q    <= mem_pc_plus_8;
            end
        end
    end

`ifdef SVA_ENABLE
    property p_rob_bundle_one_allocation;
        @(posedge clk) disable iff (!rst_n)
            rob_mem_bundle_already_allocated |-> !rob_alloc_valid;
    endproperty
    assert property (p_rob_bundle_one_allocation)
        else $error("same MEM bundle was presented for a second ROB allocation");

    property p_nb_load_one_issue_per_mem_bundle;
        @(posedge clk) disable iff (!rst_n)
            nb_mem_issue_active |-> !data_req;
    endproperty
    assert property (p_nb_load_one_issue_per_mem_bundle)
        else $error("nonblocking MEM load was re-issued after ROB allocation");
`endif

    // Track only loads that have left MEM before their data response. The
    // scoreboard is indexed by the same ROB tag carried on the cache request;
    // this blocks dependent ID instructions without stalling independent work.
    integer nb_load_i;
    reg [31:0] nb_pending_reg_q;
    assign nb_pending_reg = nb_pending_reg_q;

    // Keep a count of outstanding in-order writes per GPR instead of a
    // single bit.  The bitmap implementation loses a dependency when an
    // older write retires in the same register after a younger write has
    // already been allocated: its clear wins over the younger set.  That
    // permits the consumer to read the stale register-file value while the
    // newer ROB entry is still waiting to retire.
    reg [2:0] nb_pending_count [0:31];
    integer nb_pending_i;
    integer nb_pending_bitmap_i;
    wire nb_pending_retire = wb_valid && wb_reg_write && (wb_waddr != 5'd0);
    wire nb_pending_alloc = rob_alloc_fire && mem_reg_write &&
                            (mem_waddr != 5'd0);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (nb_pending_i = 0; nb_pending_i < 32; nb_pending_i = nb_pending_i + 1)
                nb_pending_count[nb_pending_i] <= 3'd0;
        end else if (flush_mem_wb) begin
            for (nb_pending_i = 0; nb_pending_i < 32; nb_pending_i = nb_pending_i + 1)
                nb_pending_count[nb_pending_i] <= 3'd0;
        end else begin
            for (nb_pending_i = 1; nb_pending_i < 32; nb_pending_i = nb_pending_i + 1) begin
                case ({nb_pending_alloc && (mem_waddr == nb_pending_i[4:0]),
                       nb_pending_retire && (wb_waddr == nb_pending_i[4:0])})
                    2'b10:
                        if (nb_pending_count[nb_pending_i] != 3'd7)
                            nb_pending_count[nb_pending_i] <= nb_pending_count[nb_pending_i] + 3'd1;
                    2'b01:
                        if (nb_pending_count[nb_pending_i] != 3'd0)
                            nb_pending_count[nb_pending_i] <= nb_pending_count[nb_pending_i] - 3'd1;
                    default:
                        nb_pending_count[nb_pending_i] <= nb_pending_count[nb_pending_i];
                endcase
            end
            nb_pending_count[0] <= 3'd0;
        end
    end

    always @(*) begin
        nb_pending_reg_q = 32'd0;
        for (nb_pending_bitmap_i = 1;
             nb_pending_bitmap_i < 32;
             nb_pending_bitmap_i = nb_pending_bitmap_i + 1)
            nb_pending_reg_q[nb_pending_bitmap_i] =
                (nb_pending_count[nb_pending_bitmap_i] != 3'd0);
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            nb_load_busy <= 4'b0;
            for (nb_load_i = 0; nb_load_i < 4; nb_load_i = nb_load_i + 1)
                nb_load_rd[nb_load_i] <= 5'd0;
        end else if (flush_mem_wb) begin
            nb_load_busy <= 4'b0;
            for (nb_load_i = 0; nb_load_i < 4; nb_load_i = nb_load_i + 1)
                nb_load_rd[nb_load_i] <= 5'd0;
        end else begin
            // The FIFO is the source of truth for outstanding tagged loads.
            // Clear stale slot bits before processing a same-cycle allocation;
            // the allocation update below then wins for a genuinely new load.
            if (!rob_busy)
                nb_load_busy <= 4'b0;
            // A response makes the entry ready, but it is not architectural
            // state yet. Keep interrupts behind the FIFO retirement edge so
            // an exception flush cannot discard a completed load before WB.
            // The scoreboard is keyed by the ROB slot, so retirement of
            // that slot is the authoritative clear event.  Do not depend on
            // the delayed MEM-read trace bit: at a wrap/reuse boundary that
            // bit can describe the following bubble while the tag has
            // already retired, leaving a stale dependency that deadlocks ID.
            if (wb_valid)
                nb_load_busy[rob_retire_tag] <= 1'b0;
            if (nb_load_alloc) begin
                nb_load_busy[rob_alloc_tag] <= 1'b1;
                nb_load_rd[rob_alloc_tag] <= mem_waddr;
            end
            // Once the FIFO is empty there cannot be an outstanding tagged
            // load.  This also closes the same-cycle retire/tag-reuse corner:
            // a stale scoreboard bit must not hold the whole front end after
            // its ROB entry has already retired.
        end
    end
    assign rob_backpressure = (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                              (`SOC_ROB_FIFO_ENABLE != 0) &&
                              rob_alloc_valid && !rob_alloc_ready;
    assign data_req_id = ((`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                          (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
                          (`SOC_ROB_FIFO_ENABLE != 0) &&
                          mem_enable_nb_load && mem_mem_read && data_req) ?
                         {1'b1, 1'b0, rob_alloc_tag} : 4'd0;

    generate
    if ((`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
        (`SOC_L1_NONBLOCKING_ENABLE != 0) &&
        (`SOC_ROB_FIFO_ENABLE != 0)) begin : g_fifo_rob
    mips_rob_fifo #(.DEPTH(ROB_DEPTH), .READY_AT_ALLOC(1'b1)) u_mips_rob (
        .clk             (clk),
        .rst_n           (rst_n),
        .stall           (rob_stall),
        .flush           (flush_mem_wb),
        .complete_valid  (rob_complete_valid),
        .complete_tag    (rob_complete_tag),
        .complete_rdata  (data_rdata),
        .complete_error  (data_bus_error | data_cache_error),
        .mem_alloc_valid (rob_alloc_valid),
        .mem_ready_at_alloc(rob_ready_at_alloc),

        .mem_rdata_fmt   (rob_mem_rdata_fmt),
        .mem_ex_out      (mem_ex_out_wb),
        .mem_pc_plus_8   (mem_pc_plus_8),
        .mem_inst        (mem_inst),
        .mem_val_rt      (mem_val_rt),
        .mem_mem_read    (mem_mem_read),
        .mem_mem_write   (mem_mem_write),
        .mem_mem_op      (mem_mem_op),
        .mem_waddr       (mem_waddr),
        .mem_rd_addr     (mem_rd_addr),
        .mem_cp0_raddr   (mem_cp0_raddr),
        .mem_cp0_sel     (mem_cp0_sel),

        .mem_reg_write   (mem_reg_write),
        .mem_cp0_we      (mem_cp0_we),
        .mem_is_eret     (mem_is_eret),
        .mem_tlb_op      (mem_tlb_op),
        .mem_except_req  (mem_except_req_out),
        .mem_except_code (mem_except_code_out),
        .mem_except_is_data (mem_except_is_data_out),
        .mem_except_is_tlb_refill (mem_except_is_tlb_refill_out),
        .mem_bd          (mem_bd),
        .mem_delay_slot_next_pc(mem_delay_slot_next_pc),
        .mem_delay_slot_branch_inst(mem_delay_slot_branch_inst),
        .mem_mem_to_reg  (mem_mem_to_reg),
        
        .wb_rdata_fmt    (wb_rdata_fmt),
        .wb_ex_out       (wb_ex_out),
        .wb_pc_plus_8    (wb_pc_plus_8),
        .wb_valid        (wb_valid),
        .wb_inst         (wb_inst),
        .wb_val_rt       (wb_val_rt),
        .wb_mem_read     (wb_mem_read_trace),
        .wb_mem_write    (wb_mem_write_trace),
        .wb_mem_op       (wb_mem_op_trace),
        .wb_waddr        (wb_waddr),
        .wb_rd_addr      (wb_rd_addr),
        .wb_cp0_raddr    (wb_cp0_raddr),
        .wb_cp0_sel      (wb_cp0_sel),

        .wb_reg_write    (wb_reg_write),
        .wb_cp0_we       (wb_cp0_we),
        .wb_is_eret      (wb_is_eret),
        .wb_tlb_op       (wb_tlb_op),
        .wb_except_req   (wb_except_req),
        .wb_except_code  (wb_except_code),
        .wb_except_is_data (wb_except_is_data),
        .wb_except_is_tlb_refill (wb_except_is_tlb_refill),
        .wb_bd           (wb_bd),
        .wb_delay_slot_next_pc(wb_delay_slot_next_pc),
        .wb_delay_slot_branch_inst(wb_delay_slot_branch_inst),
        .wb_mem_to_reg   (wb_mem_to_reg),
        .alloc_tag       (rob_alloc_tag),
        .alloc_ready     (rob_alloc_ready),
        .head_ready      (rob_head_ready),
        .busy            (rob_busy),
        .wb_tag          (rob_retire_tag)
    );
    end else begin : g_legacy_rob
    assign rob_alloc_tag  = 2'd0;
    assign rob_alloc_ready = 1'b1;
    assign rob_head_ready = 1'b0;
    assign rob_busy       = 1'b0;
    assign rob_retire_tag = 2'd0;
    mips_rob #(.DEPTH(ROB_DEPTH)) u_mips_rob (
        .clk(clk), .rst_n(rst_n), .stall(rob_stall), .flush(flush_mem_wb),
        .mem_rdata_fmt(mem_rdata_fmt), .mem_ex_out(mem_ex_out_wb),
        .mem_pc_plus_8(mem_pc_plus_8), .mem_inst(mem_inst), .mem_val_rt(mem_val_rt),
        .mem_mem_read(mem_mem_read), .mem_mem_write(mem_mem_write), .mem_mem_op(mem_mem_op),
        .mem_waddr(mem_waddr), .mem_rd_addr(mem_rd_addr), .mem_cp0_raddr(mem_cp0_raddr),
        .mem_cp0_sel(mem_cp0_sel), .mem_reg_write(mem_reg_write), .mem_cp0_we(mem_cp0_we),
        .mem_is_eret(mem_is_eret), .mem_tlb_op(mem_tlb_op),
        .mem_except_req(mem_except_req_out), .mem_except_code(mem_except_code_out),
        .mem_except_is_data(mem_except_is_data_out),
        .mem_except_is_tlb_refill(mem_except_is_tlb_refill_out), .mem_bd(mem_bd),
        .mem_delay_slot_next_pc(mem_delay_slot_next_pc), .mem_delay_slot_branch_inst(mem_delay_slot_branch_inst), .mem_mem_to_reg(mem_mem_to_reg),
        .wb_rdata_fmt(wb_rdata_fmt), .wb_ex_out(wb_ex_out), .wb_pc_plus_8(wb_pc_plus_8),
        .wb_inst(wb_inst), .wb_val_rt(wb_val_rt), .wb_mem_read(wb_mem_read_trace),
        .wb_mem_write(wb_mem_write_trace), .wb_mem_op(wb_mem_op_trace), .wb_valid(wb_valid),
        .wb_waddr(wb_waddr), .wb_rd_addr(wb_rd_addr), .wb_cp0_raddr(wb_cp0_raddr),
        .wb_cp0_sel(wb_cp0_sel), .wb_reg_write(wb_reg_write), .wb_cp0_we(wb_cp0_we),
        .wb_is_eret(wb_is_eret), .wb_tlb_op(wb_tlb_op), .wb_except_req(wb_except_req),
        .wb_except_code(wb_except_code), .wb_except_is_data(wb_except_is_data),
        .wb_except_is_tlb_refill(wb_except_is_tlb_refill), .wb_bd(wb_bd),
        .wb_delay_slot_next_pc(wb_delay_slot_next_pc), .wb_delay_slot_branch_inst(wb_delay_slot_branch_inst), .wb_mem_to_reg(wb_mem_to_reg)
    );
    end
    endgenerate
    
    // =========================================================================
    // Write Back (WB) Stage
    // =========================================================================
    wire [31:0] cp0_rdata;
    // WRPGPR has no ordinary GPR destination. Commit its source value to the
    // bank selected by SRSCtl.PSS at the same architectural WB edge.
    assign srs_shadow_we = (`SOC_SRS_ENABLE != 0) && wb_commit_valid &&
                           !wb_except_req &&
                           (wb_inst[31:26] == 6'b010000) &&
                           (wb_inst[25:21] == 5'b01110) &&
                           (wb_inst[10:6] == 5'd0) &&
                           (wb_inst[5:0] == 6'd0);
    
    // The retirement buffer already owns the formatted load value for both
    // blocking and tagged nonblocking paths. A separate completion register
    // can be overwritten by the next load before the older WB entry consumes
    // it, which aliases adjacent LB/LBU/LH/LHU results.
    wire [31:0] wb_rdata_selected = wb_rdata_fmt;

    wire [31:0] wb_cp0_rdata_mux = ejtag_cp0_reg_hit ? ejtag_cp0_rdata : cp0_rdata;

    mips_wb_stage u_mips_wb_stage (
        .mem_rdata_fmt (wb_rdata_selected),
        .ex_out      (wb_ex_out),
        .pc_plus_8   (wb_pc_plus_8),
        .mem_to_reg  (wb_mem_to_reg),
        .cp0_data    (wb_cp0_rdata_mux),
        
        .wb_wdata    (wb_wdata)
    );

`ifdef SOC_EJTAG_ENABLE
    wire [31:0] ejtag_target_pc_unused;
    wire [31:0] ejtag_debug_reg_unused;
    wire [31:0] ejtag_desave_unused;
    mips_ejtag_unit u_mips_ejtag (
        .clk             (clk),
        .rst_n           (rst_n),
        .inst_valid      (wb_commit_valid && !(wb_except_req && wb_arch_valid)),
        .inst_word       (wb_inst),
        .inst_pc         (wb_pc_plus_8 - 32'd8),
        .inst_in_bd      (wb_bd),
        .mem_valid       (1'b0),
        .mem_is_write    (1'b0),
        .mem_addr        (32'd0),
        .norm_exc_valid  (wb_except_req && wb_arch_valid),
        .norm_exc_code   (wb_except_code),
        .ejtag_dint      (1'b0),
        .ejtag_prob_trap (1'b0),
        .ibp0_en         (1'b0),
        .ibp0_addr       (32'd0),
        .ibp0_mask       (32'd0),
        .ibp1_en         (1'b0),
        .ibp1_addr       (32'd0),
        .ibp1_mask       (32'd0),
        .dbp0_ld_en      (1'b0),
        .dbp0_st_en      (1'b0),
        .dbp0_addr       (32'd0),
        .dbp0_mask       (32'd0),
        .dbp1_ld_en      (1'b0),
        .dbp1_st_en      (1'b0),
        .dbp1_addr       (32'd0),
        .dbp1_mask       (32'd0),
        .cp0_we          (wb_cp0_we && wb_commit_valid && !(wb_except_req && wb_arch_valid)),
        .cp0_addr        (wb_cp0_we ? wb_rd_addr : wb_cp0_raddr),
        .cp0_sel         (wb_cp0_sel),
        .cp0_wdata       (wb_ex_out),
        .cp0_rdata       (ejtag_cp0_rdata),
        .cp0_reg_hit     (ejtag_cp0_reg_hit),
        .debug_mode      (ejtag_debug_mode),
        .debug_exc_req   (ejtag_debug_exc_req),
        .deret_valid     (ejtag_deret_valid),
        .deret_illegal   (ejtag_deret_illegal),
        .debug_target_pc (ejtag_target_pc_unused),
        .debug_reg_out   (ejtag_debug_reg_unused),
        .depc_out        (ejtag_depc_out),
        .desave_out      (ejtag_desave_unused)
    );
`else
    assign ejtag_debug_mode    = 1'b0;
    assign ejtag_debug_exc_req = 1'b0;
    assign ejtag_deret_valid   = 1'b0;
    assign ejtag_deret_illegal = 1'b0;
    assign ejtag_cp0_reg_hit   = 1'b0;
    assign ejtag_cp0_rdata     = 32'd0;
    assign ejtag_depc_out      = 32'd0;
`endif
    
    // =========================================================================
    // Coprocessor 0
    // =========================================================================

    wire [31:0] wb_pc  = wb_pc_plus_8 - 32'd8;
    // Defined after the retirement-side delay-slot history below.  The
    // pipeline BD bundle is primarily exception metadata and can be lost
    // while an I-cache stall holds the delay slot; retire tracing still needs
    // the architectural next PC in that case.
    wire [31:0] wb_next_pc;
    
    wire [31:0] oldest_flushed_pc = 
        (mem_pc_plus_8 != 32'd0) ? mem_pc :
        (ex_pc_plus_8  != 32'd0) ? ex_pc :
        (id_pc_plus_4  != 32'd0) ? id_pc :
        if_pc_plus_4 - 32'd4;

    // An interrupt can be accepted before the interrupted instruction reaches
    // WB.  In that case wb_bd is not available yet, but an in-flight delay
    // slot still has the architectural EPC/BD rule: EPC points to its branch
    // and Cause.BD is set.  BD must belong to the oldest flushed event.  An
    // arbitrary younger delay slot must not mark an older ordinary instruction
    // as a branch-delay exception (that would subtract four from EPC).
    //
    // When the branch is in MEM and its delay slot is in EX, mem_bd is zero but
    // ex_bd is valid evidence only when the two stage PCs are adjacent.  The
    // same relation applies to EX/ID.  This keeps the marker tied to the
    // architectural branch rather than to stale pipeline metadata.
    // The stage bit alone is not sufficient at an exception boundary.  A
    // flush can leave a stale delay-slot bit on a bubble while the paired
    // branch target metadata has already been cleared.  Treat the marker as
    // architectural only when its companion resume target is present.
    function automatic is_control_transfer_inst;
        input [31:0] inst;
        begin
            is_control_transfer_inst = (inst[31:26] == 6'b000001) ||
                                       (inst[31:26] == 6'b000010) ||
                                       (inst[31:26] == 6'b000011) ||
                                       ((inst[31:26] >= 6'b000100) &&
                                        (inst[31:26] <= 6'b000111)) ||
                                       ((inst[31:26] == 6'b000000) &&
                                        ((inst[5:0] == 6'b001000) ||
                                         (inst[5:0] == 6'b001001)));
        end
    endfunction
    wire wb_history_delay_slot_valid = wb_arch_valid && mem_flush_valid &&
                                       ((control_transfer_hist_valid[0] &&
                                         (wb_pc == control_transfer_hist_pc[0] + 32'd4) &&
                                         (mem_pc == control_transfer_hist_target[0]) &&
                                         is_control_transfer_inst(control_transfer_hist_inst[0])) ||
                                        (control_transfer_hist_valid[1] &&
                                         (wb_pc == control_transfer_hist_pc[1] + 32'd4) &&
                                         (mem_pc == control_transfer_hist_target[1]) &&
                                         is_control_transfer_inst(control_transfer_hist_inst[1])) ||
                                        (control_transfer_hist_valid[2] &&
                                         (wb_pc == control_transfer_hist_pc[2] + 32'd4) &&
                                         (mem_pc == control_transfer_hist_target[2]) &&
                                         is_control_transfer_inst(control_transfer_hist_inst[2])) ||
                                        (control_transfer_hist_valid[3] &&
                                         (wb_pc == control_transfer_hist_pc[3] + 32'd4) &&
                                         (mem_pc == control_transfer_hist_target[3]) &&
                                         is_control_transfer_inst(control_transfer_hist_inst[3])));
    // EX/MEM do not carry the producer PC alongside their delay-slot bundle.
    // Tie the marker back to the bounded decode history instead of trusting a
    // stale branch opcode/target left on a replayed pipeline slot.
    wire mem_delay_slot_history_valid =
        (control_transfer_hist_valid[0] &&
         (mem_pc == (control_transfer_hist_pc[0] + 32'd4)) &&
         is_control_transfer_inst(control_transfer_hist_inst[0])) ||
        (control_transfer_hist_valid[1] &&
         (mem_pc == (control_transfer_hist_pc[1] + 32'd4)) &&
         is_control_transfer_inst(control_transfer_hist_inst[1])) ||
        (control_transfer_hist_valid[2] &&
         (mem_pc == (control_transfer_hist_pc[2] + 32'd4)) &&
         is_control_transfer_inst(control_transfer_hist_inst[2])) ||
        (control_transfer_hist_valid[3] &&
         (mem_pc == (control_transfer_hist_pc[3] + 32'd4)) &&
         is_control_transfer_inst(control_transfer_hist_inst[3]));
    wire ex_delay_slot_history_valid =
        (control_transfer_hist_valid[0] &&
         (ex_pc == (control_transfer_hist_pc[0] + 32'd4)) &&
         is_control_transfer_inst(control_transfer_hist_inst[0])) ||
        (control_transfer_hist_valid[1] &&
         (ex_pc == (control_transfer_hist_pc[1] + 32'd4)) &&
         is_control_transfer_inst(control_transfer_hist_inst[1])) ||
        (control_transfer_hist_valid[2] &&
         (ex_pc == (control_transfer_hist_pc[2] + 32'd4)) &&
         is_control_transfer_inst(control_transfer_hist_inst[2])) ||
        (control_transfer_hist_valid[3] &&
         (ex_pc == (control_transfer_hist_pc[3] + 32'd4)) &&
         is_control_transfer_inst(control_transfer_hist_inst[3]));
    wire mem_delay_slot_valid = mem_bd &&
                                 (mem_delay_slot_next_pc != 32'd0) &&
                                 mem_delay_slot_history_valid &&
                                 is_control_transfer_inst(mem_delay_slot_branch_inst);
    wire ex_delay_slot_valid  = ex_bd &&
                                (ex_delay_slot_next_pc != 32'd0) &&
                                ex_delay_slot_history_valid &&
                                is_control_transfer_inst(ex_delay_slot_branch_inst);
    wire id_delay_slot_branch_is_control_transfer =
                                   (id_delay_slot_branch_inst[31:26] == 6'b000001) ||
                                   (id_delay_slot_branch_inst[31:26] == 6'b000010) ||
                                   (id_delay_slot_branch_inst[31:26] == 6'b000011) ||
                                   ((id_delay_slot_branch_inst[31:26] >= 6'b000100) &&
                                    (id_delay_slot_branch_inst[31:26] <= 6'b000111)) ||
                                   ((id_delay_slot_branch_inst[31:26] == 6'b000000) &&
                                    ((id_delay_slot_branch_inst[5:0] == 6'b001000) ||
                                     (id_delay_slot_branch_inst[5:0] == 6'b001001)));
    wire id_delay_slot_valid  = id_bd &&
                                 (id_delay_slot_next_pc != 32'd0) &&
                                 (id_delay_slot_branch_pc != 32'd0) &&
                                 id_delay_slot_branch_is_control_transfer &&
                                 (id_pc == (id_delay_slot_branch_pc + 32'd4));
    // WB delay-slot metadata is the architectural producer record for the
    // retiring instruction.  It can outlive the visible MEM/EX/ID pipeline
    // during a replay or a nonblocking load, so requiring MEM to be the
    // sequential next PC is incorrect for an indirect jump.  In particular,
    // a JR delay slot has an arbitrary target (often already visible in MEM)
    // and cannot satisfy a WB+4 adjacency test.  The carried BD bit, producer
    // opcode, and non-zero resume target form the precise provenance check;
    // wb_arch_valid ties it to the current architectural retirement.
    wire wb_carried_delay_slot_valid = wb_arch_valid && wb_bd &&
                                       (wb_delay_slot_next_pc != 32'd0) &&
                                       is_control_transfer_inst(wb_delay_slot_branch_inst);
    // The WB bundle carries the branch producer and its architectural resume
    // target in every ROB mode, including the blocking/default path.  Do not
    // require MEM to contain the sequential PC after the WB instruction:
    // when the WB instruction is a JR/JALR delay slot, MEM already contains
    // the indirect branch target.  That exact boundary is where a timer IRQ
    // must save the branch PC (Cause.BD=1), otherwise ERET resumes at the
    // cleanup label after the delay slot and reuses the caller's stack frame.
    // The history relation remains a bounded recovery path for a replay that
    // has cleared the carried bundle before the interrupt is accepted.
    wire wb_prior_branch_delay_valid;
    wire wb_prior_indirect_branch_delay_valid;
    wire wb_rollback_delay_slot_valid = wb_carried_delay_slot_valid |
                                         wb_history_delay_slot_valid |
                                         wb_prior_branch_delay_valid |
                                         (wb_arch_valid && wb_bd &&
                                          (wb_delay_slot_next_pc != 32'd0) &&
                                          is_control_transfer_inst(wb_delay_slot_branch_inst) &&
                                          mem_flush_valid &&
                                          ((mem_pc == (wb_pc + 32'd4)) ||
                                           (mem_pc == wb_delay_slot_next_pc)));
    // Preserve the established blocking-path predicate. The broader
    // provenance recovery is intentionally limited to the opt-in rollback
    // configuration so the default Linux contract is unchanged.
    wire wb_delay_slot_valid = (`SOC_DELAY_SLOT_ROLLBACK_ENABLE != 0) ?
                                wb_rollback_delay_slot_valid :
                                (wb_bd &&
                                 (wb_delay_slot_next_pc != 32'd0) &&
                                 mem_flush_valid &&
                                 (mem_pc == (wb_pc + 32'd4)));
    assign wb_interrupt_delay_slot_commit = interrupt_accept &&
                                            wb_delay_slot_valid;
    // Synchronous exceptions retain the WB bundle for the faulting
    // instruction, so their architectural delay-slot bit is already tied to
    // the exception itself.  Keep this path separate from the stricter
    // asynchronous-interrupt validation above; otherwise a real syscall in a
    // delay slot loses BD/EPC semantics when the branch has left MEM.
    wire wb_exception_delay_slot_valid = (`SOC_DELAY_SLOT_ROLLBACK_ENABLE != 0) ?
                                          wb_rollback_delay_slot_valid :
                                          (wb_bd && wb_arch_valid &&
                                           (wb_delay_slot_next_pc != 32'd0) &&
                                           is_control_transfer_inst(wb_delay_slot_branch_inst));

    // The interrupt request may remain blocked during the cycle in which a
    // load completes, then become acceptable on the following cycle after
    // the WB pulse has already disappeared.  Remember that last ordinary
    // retirement so the delayed interrupt cannot fall back to a stale MEM/EX
    // PC and restart the completed instruction.
    reg        prior_wb_arch_valid;
    reg [31:0] prior_wb_pc;
    reg [31:0] prior_wb_inst;
    reg        prior_wb_delay_slot_valid;
    reg        prior2_wb_arch_valid;
    reg [31:0] prior2_wb_pc;
    reg        prior2_wb_delay_slot_valid;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            prior_wb_arch_valid      <= 1'b0;
            prior_wb_pc              <= 32'd0;
            prior_wb_inst            <= 32'd0;
            prior_wb_delay_slot_valid <= 1'b0;
            prior2_wb_arch_valid      <= 1'b0;
            prior2_wb_pc              <= 32'd0;
            prior2_wb_delay_slot_valid <= 1'b0;
        end else begin
            prior2_wb_arch_valid      <= prior_wb_arch_valid;
            prior2_wb_pc              <= prior_wb_pc;
            prior2_wb_delay_slot_valid <= prior_wb_delay_slot_valid;
            prior_wb_arch_valid       <= wb_arch_valid && !wb_except_req;
            prior_wb_pc               <= wb_pc;
            prior_wb_inst             <= wb_inst;
            prior_wb_delay_slot_valid <= wb_delay_slot_valid;
        end
    end

    // Retire-side direct-jump history is intentionally separate from the
    // pipeline delay-slot marker.  A direct J/JAL can retire, then leave its
    // delay slot waiting behind an instruction-cache response.  The slot is
    // still architecturally followed by the jump target even when wb_bd and
    // its carried target have been cleared by that stall/replay boundary.
    reg        retire_direct_jump_pending;
    reg [31:0] retire_direct_jump_pc;
    reg [31:0] retire_direct_jump_target;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            retire_direct_jump_pending <= 1'b0;
            retire_direct_jump_pc      <= 32'd0;
            retire_direct_jump_target  <= 32'd0;
        end else if (wb_arch_valid) begin
            if (retire_direct_jump_pending &&
                (wb_pc == (retire_direct_jump_pc + 32'd4))) begin
                retire_direct_jump_pending <= 1'b0;
            end else if (!wb_except_req &&
                         ((wb_inst[31:26] == 6'b000010) ||
                          (wb_inst[31:26] == 6'b000011))) begin
                retire_direct_jump_pending <= 1'b1;
                retire_direct_jump_pc      <= wb_pc;
                retire_direct_jump_target  <= {wb_pc[31:28],
                                                wb_inst[25:0], 2'b00};
            end else begin
                retire_direct_jump_pending <= 1'b0;
            end
        end
    end

    wire wb_direct_jump_delay_slot = wb_arch_valid &&
                                      retire_direct_jump_pending &&
                                      (wb_pc == (retire_direct_jump_pc + 32'd4));
    assign wb_next_pc = (wb_except_req && wb_arch_valid) ? exception_vector :
                        ((wb_is_eret && wb_arch_valid) ? epc_out :
                         (wb_direct_jump_delay_slot ? retire_direct_jump_target :
                          (wb_bd && wb_delay_slot_next_pc != 32'd0 ?
                           wb_delay_slot_next_pc : wb_pc + 32'd4)));
    wire interrupt_after_prior_wb = interrupt_accept &&
                                    !wb_arch_valid &&
                                    ((prior_wb_arch_valid &&
                                      !prior_wb_delay_slot_valid &&
                                      ((prior_wb_pc + 32'd4 == ex_pc) ||
                                       (prior_wb_pc + 32'd4 == id_pc))) ||
                                     (prior2_wb_arch_valid &&
                                      !prior2_wb_delay_slot_valid &&
                                      ((prior2_wb_pc + 32'd4 == ex_pc) ||
                                       (prior2_wb_pc + 32'd4 == id_pc))));
    // A control-transfer instruction is retired immediately before its
    // architectural delay slot. This remains observable when a redirected
    // target has already replaced MEM, which is the common JR/JALR case.
    // Keep this as a precise fallback when replay has lost the carried BD
    // metadata.
    assign wb_prior_branch_delay_valid = wb_arch_valid &&
                                         prior_wb_arch_valid &&
                                         (wb_pc == (prior_wb_pc + 32'd4)) &&
                                         is_control_transfer_inst(prior_wb_inst);
    // The default path only needs WB-history recovery for JR/JALR. Direct
    // branches already carry precise delay-slot metadata; applying this
    // fallback to every control transfer changes ordinary branch IRQ restart
    // behavior and can corrupt Linux early-boot state.
    assign wb_prior_indirect_branch_delay_valid = wb_arch_valid &&
                                                 prior_wb_arch_valid &&
                                                 (wb_pc == (prior_wb_pc + 32'd4)) &&
                                                 (prior_wb_inst[31:26] == 6'b000000) &&
                                                 ((prior_wb_inst[5:0] == 6'b001000) ||
                                                  (prior_wb_inst[5:0] == 6'b001001));
    wire wb_is_control_transfer =
        (wb_inst[31:26] == 6'b000001) || // REGIMM branches
        (wb_inst[31:26] == 6'b000010) || // J
        (wb_inst[31:26] == 6'b000011) || // JAL
        ((wb_inst[31:26] >= 6'b000100) &&
         (wb_inst[31:26] <= 6'b000111)) || // conditional branches
        ((wb_inst[31:26] == 6'b000000) &&
         ((wb_inst[5:0] == 6'b001000) || // JR/JR.HB
          (wb_inst[5:0] == 6'b001001)));  // JALR/JALR.HB
    // A stalled/replayed instruction can be present in both WB and MEM on
    // the interrupt edge.  Its carried delay-slot bit belongs to an older
    // pipeline transaction and must not manufacture Cause.BD.  When WB is
    // valid, accept MEM's marker only for the strictly adjacent younger PC;
    // when WB is empty, the existing MEM/EX/ID ordering checks apply.
    wire interrupt_mem_delay_slot = mem_delay_slot_valid &&
                                    // A MEM delay-slot marker is useful only
                                    // when the younger pipeline stage carries
                                    // the immediately following instruction.
                                    // Without this relation, a replay can
                                    // leave mem_bd set on an older branch
                                    // while EX still contains the preceding
                                    // load; treating that marker as BD makes
                                    // ERET restart the load with a new base.
                                    (ex_flush_valid &&
                                     (ex_pc == (mem_pc + 32'd4)) &&
                                     ((!wb_arch_valid) ||
                                      (wb_is_control_transfer &&
                                       (mem_pc == (wb_pc + 32'd4)))));
    // The delay-slot metadata is normally carried with the younger
    // instruction.  A branch can nevertheless be in WB while its slot is in
    // MEM when an asynchronous interrupt is accepted; in that window the
    // metadata may already have been cleared by a replay/flush.  Recover the
    // architectural relation from the adjacent PCs and the older instruction
    // encoding so EPC/BD remain precise for real Linux interrupt traffic.
    wire id_is_control_transfer =
        (id_inst[31:26] == 6'b000001) ||
        (id_inst[31:26] == 6'b000010) ||
        (id_inst[31:26] == 6'b000011) ||
        ((id_inst[31:26] >= 6'b000100) &&
         (id_inst[31:26] <= 6'b000111)) ||
        ((id_inst[31:26] == 6'b000000) &&
         ((id_inst[5:0] == 6'b001000) ||
          (id_inst[5:0] == 6'b001001)));
    // A retained WB branch can have wb_arch_valid=0 after the ROB commit
    // pulse has passed while its architectural delay slot is still visible in
    // MEM. Recover this pair from the stage PCs and branch encoding; relying
    // only on wb_delay_slot_valid loses the precise EPC at this boundary.
    wire interrupt_wb_branch_delay = interrupt_accept &&
                                      mem_flush_valid &&
                                      (wb_pc_plus_8 != 32'd0) &&
                                      (mem_pc == (wb_pc + 32'd4)) &&
                                      wb_is_control_transfer;
    // Recover the WB-to-ID boundary only when MEM and EX are bubbles.  This
    // is the stalled/replayed case where the architectural delay slot really
    // remains in ID; requiring both empty stages prevents stale speculative
    // adjacency from fabricating Cause.BD.
    wire interrupt_wb_branch_delay_from_ex = interrupt_accept &&
                                             !mem_flush_valid &&
                                             ex_flush_valid &&
                                             (wb_pc_plus_8 != 32'd0) &&
                                             (ex_pc == (wb_pc + 32'd4)) &&
                                             wb_is_control_transfer;
    wire interrupt_wb_branch_delay_from_id = interrupt_accept &&
                                             !mem_flush_valid &&
                                             !ex_flush_valid &&
                                             id_flush_valid &&
                                             (wb_pc_plus_8 != 32'd0) &&
                                             (id_pc == (wb_pc + 32'd4)) &&
                                             wb_is_control_transfer;
    wire interrupt_prior_wb_branch_delay = interrupt_accept &&
                                           ((`SOC_DELAY_SLOT_ROLLBACK_ENABLE != 0) ?
                                            wb_prior_branch_delay_valid :
                                            wb_prior_indirect_branch_delay_valid);
    // Metadata can be cleared by a replay while an asynchronous interrupt is
    // accepted. Recover the two adjacent pipeline cases from the actual
    // control-transfer encoding and PCs. This is required by Linux timing
    // loops, where a timer interrupt commonly lands on a branch delay slot.
    wire interrupt_mem_delay_from_ex = interrupt_accept &&
                                       mem_flush_valid &&
                                       mem_is_control_transfer &&
                                       ex_flush_valid &&
                                       (ex_pc == (mem_pc + 32'd4));
    // A data-side stall can leave the branch in MEM while its delay slot is
    // still held in ID and EX is a bubble. Recover this adjacent pair
    // directly from the stage PCs.
    wire interrupt_mem_delay_from_id = interrupt_accept &&
                                       mem_flush_valid &&
                                       !ex_flush_valid &&
                                       id_flush_valid &&
                                       mem_is_control_transfer &&
                                       (id_pc == (mem_pc + 32'd4));
    wire interrupt_ex_delay_from_id = interrupt_accept &&
                                      ex_flush_valid &&
                                      id_flush_valid &&
                                      ex_is_control_transfer &&
                                      (id_pc == (ex_pc + 32'd4));
    wire interrupt_wb_delay_from_mem = (`SOC_DELAY_SLOT_ROLLBACK_ENABLE != 0) ?
                                       (interrupt_accept && wb_arch_valid &&
                                        mem_flush_valid && wb_is_control_transfer &&
                                        (mem_pc == (wb_pc + 32'd4))) :
                                       (interrupt_accept && wb_arch_valid &&
                                        mem_flush_valid && mem_is_control_transfer &&
                                        (wb_pc == (mem_pc + 32'd4)));
    wire interrupt_delay_slot = interrupt_wb_branch_delay ||
                                interrupt_wb_branch_delay_from_ex ||
                                interrupt_wb_branch_delay_from_id ||
                                interrupt_mem_delay_from_ex ||
                                interrupt_mem_delay_from_id ||
                                interrupt_wb_delay_from_mem ||
                                // A taken branch can leave its delay slot in
                                // WB while the redirected target is already
                                // in MEM. Replay/flush may have erased wb_bd,
                                // but the +12 gap is unambiguous here.
                                (interrupt_accept && wb_arch_valid &&
                                 mem_flush_valid &&
                                 // From the delay-slot PC, the taken target
                                 // is branch PC+16, i.e. WB PC+12.
                                 (mem_pc == (wb_pc + 32'd12))) ||
                                (interrupt_accept && wb_delay_slot_valid);
    wire interrupt_after_prior_wb_non_delay = interrupt_after_prior_wb &&
                                              !interrupt_delay_slot;
    wire [31:0] interrupt_delay_slot_pc =
        (`SOC_DELAY_SLOT_ROLLBACK_ENABLE != 0) ?
        (interrupt_mem_delay_from_ex ? ex_pc :
         interrupt_mem_delay_from_id ? id_pc :
         interrupt_ex_delay_from_id ? id_pc :
         interrupt_wb_branch_delay ? mem_pc :
         interrupt_wb_branch_delay_from_ex ? ex_pc :
         interrupt_wb_branch_delay_from_id ? id_pc :
         interrupt_wb_delay_from_mem ? wb_pc :
         // A retained WB branch can have wb_arch_valid=0 after the ROB commit
         // pulse has passed while its architectural delay slot is still
         // visible in MEM. Use this bounded history only after the current
         // pipeline adjacency has been checked above.
         interrupt_prior_wb_branch_delay ? wb_pc : wb_pc) :
        (interrupt_wb_branch_delay ? mem_pc :
         interrupt_wb_branch_delay_from_ex ? ex_pc :
         interrupt_wb_branch_delay_from_id ? id_pc :
         interrupt_mem_delay_from_ex ? ex_pc :
         interrupt_mem_delay_from_id ? id_pc :
         // Preserve the established blocking-path exception PC contract.
         // The default CP0 path expects the control-transfer PC here and
         // applies its existing BD adjustment when recording EPC.
         interrupt_ex_delay_from_id ? ex_pc :
         interrupt_wb_delay_from_mem ? wb_pc : wb_pc);
    wire interrupt_except_bd = interrupt_accept &&
                               (mem_flush_valid ?
                                 (interrupt_mem_delay_slot || interrupt_delay_slot ||
                                 (ex_flush_valid && ex_delay_slot_valid &&
                                  mem_is_control_transfer &&
                                  (ex_pc == mem_pc + 32'd4)) ||
                                 (ex_flush_valid && id_flush_valid && id_delay_slot_valid &&
                                   mem_is_control_transfer &&
                                   ex_is_control_transfer &&
                                   (id_pc == ex_pc + 32'd4) &&
                                   (ex_pc == mem_pc + 32'd4))) :
                                 (ex_flush_valid ?
                                 (interrupt_delay_slot || ex_delay_slot_valid) :
                                 (interrupt_delay_slot || id_delay_slot_valid)));

    // If an ordinary instruction is retiring in WB on the same edge as an
    // asynchronous interrupt, it has already committed architecturally.
    // Resume after it; selecting the oldest visible MEM/EX PC can point back
    // at that completed load and re-execute it with a changed base register.
    wire interrupt_wb_sequential_epc = interrupt_accept &&
                                       wb_arch_valid &&
                                       !wb_is_control_transfer &&
                                       !wb_delay_slot_valid &&
                                       !interrupt_delay_slot;
    // A delay-slot marker is architectural only when its paired resume target
    // is present.  Pipeline flush/replay can transiently leave wb_bd asserted
    // on a bubble or on the retried instruction while the target metadata has
    // already been cleared; forwarding that lone bit would fabricate
    // Cause.BD and subtract four from a non-delay-slot exception EPC.
    // WAIT is an architecturally retired, non-control-transfer instruction.
    // The frozen pipeline can still contain stale delay-slot metadata from
    // the instruction stream that preceded WAIT, so that metadata must never
    // manufacture Cause.BD when an interrupt wakes the suspended core.  The
    // wakeup EPC is already the sequential PC captured at WAIT retirement.
    wire exception_bd = (interrupt_accept && wait_state) ? 1'b0 :
                        interrupt_after_prior_wb_non_delay ? 1'b0 :
                        ((effective_except_req && wb_exception_delay_slot_valid) |
                         (wb_delay_slot_valid && wb_arch_valid) |
                         interrupt_except_bd);

`ifdef SVA_ENABLE
    // A suspended WAIT has no architectural delay slot. Guard both halves of
    // the wakeup contract so stale frozen-pipeline metadata cannot regress
    // the precise EPC/BD behavior fixed above.
    property p_wait_interrupt_precise_resume;
        @(posedge clk) disable iff (!rst_n)
            (interrupt_accept && wait_state) |->
                (!exception_bd && (except_pc == wait_resume_pc));
    endproperty
    WAIT_INTERRUPT_PRECISE_RESUME: assert property (p_wait_interrupt_precise_resume)
        else $error("WAIT interrupt did not preserve sequential EPC/clear BD");
`endif
        
    // An interrupt accepted while the core is suspended by WAIT is taken
    // after WAIT has retired.  Save the sequential PC so ERET resumes at the
    // instruction following WAIT instead of re-executing it forever.
    wire [31:0] wait_interrupt_epc = wait_resume_pc;
    // WB can still be retiring the delay slot while a younger branch target
    // is visible in MEM.  When the interrupt is accepted on that edge, the
    // WB delay-slot PC is the precise fault PC; using oldest_flushed_pc would
    // select the younger target and Cause.BD would then subtract four from
    // the wrong address (skipping back into the preceding instruction).
    wire [31:0] except_pc = sim_exception_active ? inst_addr :
                             ((interrupt_accept && wait_state) ?
                              wait_interrupt_epc :
                             ((wb_except_req && wb_arch_valid) ? wb_pc :
                             (interrupt_wb_sequential_epc ? (wb_pc + 32'd4) :
                             (interrupt_after_prior_wb_non_delay ?
                              (prior_wb_arch_valid &&
                               !prior_wb_delay_slot_valid &&
                               ((prior_wb_pc + 32'd4 == ex_pc) ||
                                (prior_wb_pc + 32'd4 == id_pc)) ?
                               prior_wb_pc + 32'd4 : prior2_wb_pc + 32'd4) :
                             // With the branch in WB and its delay slot in
                             // MEM, exception_pc must be the actual delay
                             // slot. CP0 applies the normal Cause.BD -4
                             // adjustment and stores the branch PC in EPC;
                             // passing wb_pc here would subtract twice.
                             (interrupt_accept && interrupt_delay_slot ?
                              interrupt_delay_slot_pc :
                              ((interrupt_accept &&
                                ((wb_delay_slot_valid && wb_arch_valid) ||
                                interrupt_wb_branch_delay ||
                                interrupt_wb_branch_delay_from_ex ||
                                interrupt_wb_branch_delay_from_id)) ?
                                wb_pc : oldest_flushed_pc))))));
    // Phase B.3.d: BadVAddr source. A data translation fault can be flushed
    // and replayed before its exception reaches WB; in that case wb_ex_out is
    // not guaranteed to retain the original virtual address. Prefer the
    // fault latch captured at the first MEM translation-fault edge, then fall
    // back to the normal MEM/WB ALU result for non-translation data faults.
    // The latch is cleared on the same exception-flush edge, after CP0 has
    // sampled this combinational value.
    wire wb_if_address_exception = !wb_except_is_data &&
                                   ((wb_except_code == 5'h02) ||
                                    (wb_except_code == 5'h03) ||
                                    (wb_except_code == 5'h04));
    wire [31:0] bad_vaddr = wb_except_is_data ?
                            (d_fault_owner_match ? d_fault_vaddr_q : wb_ex_out) :
                            (wb_if_address_exception && if_fault_pending_q ?
                             if_fault_vaddr_q : except_pc);
    mips_cp0 #(.ENABLE_VEIC(ENABLE_VEIC), .CPUNUM(CPUNUM)) u_mips_cp0 (
        .clk          (clk),
        .rst_n        (rst_n),
        .hw_int       (ext_int), // Connect hardware interrupt
        .we           (wb_cp0_we && wb_commit_valid &&
                       !(wb_except_req && wb_arch_valid)),
        .waddr        (wb_rd_addr),
        .wsel         (wb_cp0_sel),
        .wdata        (wb_ex_out),
        .raddr        (wb_cp0_raddr),
        .rsel         (wb_cp0_sel),
        .rdata        (cp0_rdata),
        .tlb_op       (wb_commit_valid ? wb_tlb_op : 3'd0),
        .cache_op_done(data_cache_op_done),
        .cache_op     (data_cache_op),
        .cache_tag_rdata(data_cache_tag_rdata),
        .except_req   (effective_except_req | interrupt_accept),
        .except_code  (effective_except_req ? effective_except_code : 5'h00), // 0x00 for INT
        .except_ce    (effective_except_req ? effective_except_ce : 2'b00),
        .except_pc    (except_pc),
        .except_bd    (exception_bd),
        .eret         (wb_is_eret && wb_commit_valid),
        .di           (wb_di),
        .ei           (wb_ei),
        .retire_event (wb_arch_valid),
        .bad_vaddr    (bad_vaddr),
        .lladdr_in    (lladdr_visible),
        .ctx_save_req (ctx_save_req),
        .ctx_save_done(),
        .ctx_save_status(ctx_save_status),
        .ctx_save_asid(ctx_save_asid),
        .ctx_save_ptebase(ctx_save_ptebase),
        .ctx_save_srsctl(ctx_save_srsctl),
        .ctx_save_userlocal(ctx_save_userlocal),
        .ctx_restore_req(ctx_restore_req),
        .ctx_restore_status(ctx_restore_status),
        .ctx_restore_asid(ctx_restore_asid),
        .ctx_restore_ptebase(ctx_restore_ptebase),
        .ctx_restore_ptebase_valid(ctx_restore_ptebase_valid),
        .ctx_restore_srsctl(ctx_restore_srsctl),
        .ctx_restore_userlocal(ctx_restore_userlocal),
        .ctx_restore_done(),
        .interrupt_srs_set(cp0_vint_srs_set),
        .interrupt_accept_in(interrupt_accept),
        .hw_tlb_wr_en(hw_tlb_wr_en),
        .hw_tlb_wr_index(hw_tlb_wr_index),
        .hw_tlb_wr_vpn2(ptw_va_q[31:13]),
        .hw_tlb_wr_asid(cp0_asid),
        .hw_tlb_wr_mask(`SOC_HARDWARE_WALKER_PAGE_MASK),
        .hw_tlb_wr_entrylo0(hw_tlb_entrylo0),
        .hw_tlb_wr_entrylo1(hw_tlb_entrylo1),
        .hw_tlb_wr_ready(hw_tlb_wr_ready),
        .tlb_inv_applied(tlb_inv_applied),
        .tlb_inv_en   (tlb_inv_en),
        .tlb_inv_vpn2 (tlb_inv_vpn2),
        .tlb_inv_asid (tlb_inv_asid),
        .tlb_inv_scope(tlb_inv_scope),
        .tlb_inv_wired_floor(tlb_inv_wired_floor),
        .epc_out      (epc_out),
        .ebase_out    (ebase_out),
        .bev_out      (cp0_bev),
        .intr_req     (intr_req),
        .vint_enabled_out (cp0_vint_enabled),
        .vint_offset_out  (cp0_vint_offset),
        .vint_srs_set_out (cp0_vint_srs_set),
        .kernel_mode  (cpu_kernel_mode),
        .supervisor_mode(cpu_supervisor_mode),
        .cu0_enable   (cpu_cu0),
        .cu1_enable   (cpu_cu1),
        .fpu_fr_enable(cpu_fpu_fr),
        .reverse_endian_out(cpu_reverse_endian),
        .exl_out      (cp0_exl),
        .hwrena_out   (cpu_hwrena),

        // MMU pass-through
        .cp0_asid_out       (cp0_asid),
        .cp0_ptebase_out    (cp0_ptebase),
        .cp0_config_k0_out  (cp0_config_k0),
        .taglo_out          (cp0_taglo),
        .taghi_out          (cp0_taghi),
        .srs_current_set_out(srs_current_set),
        .srs_previous_set_out(srs_previous_set),
        .mmu_ilookup_va     (mmu_ilookup_va),
        .mmu_ilookup_hit    (mmu_ilookup_hit),
        .mmu_ilookup_multi_hit (mmu_ilookup_multi_hit),
        .mmu_ilookup_v      (mmu_ilookup_v),
        .mmu_ilookup_d      (mmu_ilookup_d),
        .mmu_ilookup_c      (mmu_ilookup_c),
        .mmu_ilookup_pfn    (mmu_ilookup_pfn),
        .mmu_dlookup_va     (mmu_dlookup_va),
        .mmu_dlookup_hit    (mmu_dlookup_hit),
        .mmu_dlookup_multi_hit (mmu_dlookup_multi_hit),
        .mmu_dlookup_v      (mmu_dlookup_v),
        .mmu_dlookup_d      (mmu_dlookup_d),
        .mmu_dlookup_c      (mmu_dlookup_c),
        .mmu_dlookup_pfn    (mmu_dlookup_pfn)
    );

    assign ctx_save_done = ctx_save_req;
    assign ctx_restore_ack = ctx_restore_req;

    genvar fpu_ctx_i;
    generate
        for (fpu_ctx_i = 0; fpu_ctx_i < 32; fpu_ctx_i = fpu_ctx_i + 1) begin : gen_fpu_context
            assign ctx_save_fpr[fpu_ctx_i*32 +: 32] = fpr[fpu_ctx_i];
            assign ctx_save_fpr_hi[fpu_ctx_i*32 +: 32] = cpu_fpu_fr ?
                                                         fpr_hi[fpu_ctx_i] :
                                                         32'd0;
        end
    endgenerate
    assign ctx_save_fcsr = fcsr & FCSR_RW_MASK;

    // -------------------------------------------------------------------------
    // Phase B.3.c: address translation for I-fetch and D-load/store.
    // With SOC_MMU_ENABLE=0 (default) both MMUs act as identity translators —
    // the CPU output PA equals the pipeline VA and downstream caches are
    // completely unaffected. When MMU is enabled, kseg0/1 direct-map is
    // active and useg/kseg2/kseg3 consult the CP0 TLB via the dual lookup
    // ports above.
    // -------------------------------------------------------------------------
    mips_mmu u_mmu_i (
        .req_valid       (inst_req),
        .req_va          (if_vaddr_pre_irq),
        .req_is_store    (1'b0),
        .req_is_fetch    (1'b1),
        .asid            (cp0_asid),
        .config_k0       (cp0_config_k0),
        .is_kernel       (mmu_i_kernel_mode),
        .is_supervisor   (mmu_i_supervisor_mode),
        .tlb_lookup_va   (mmu_ilookup_va),
        .tlb_lookup_asid (),                 // driven internally by CP0 (asid)
        .tlb_lookup_hit  (mmu_ilookup_hit),
        .tlb_lookup_multi_hit (mmu_ilookup_multi_hit),
        .tlb_lookup_v    (mmu_ilookup_v),
        .tlb_lookup_d    (mmu_ilookup_d),
        .tlb_lookup_c    (mmu_ilookup_c),
        .tlb_lookup_pfn  (mmu_ilookup_pfn),
        .pa              (mmu_i_pa),
        .cache_attr      (mmu_i_cache_attr),
        .translation_ok  (mmu_i_ok),
        .fault_type      (mmu_i_fault_type)
    );

    mips_mmu u_mmu_d (
        .req_valid       (dmem_translate_req),
        .req_va          (mem_access_addr),
        .req_is_store    (data_we),
        .req_is_fetch    (1'b0),
        .asid            (cp0_asid),
        .config_k0       (cp0_config_k0),
        .is_kernel       (cpu_kernel_mode),
        .is_supervisor   (cpu_supervisor_mode),
        .tlb_lookup_va   (mmu_dlookup_va),
        .tlb_lookup_asid (),                 // driven internally by CP0 (asid)
        .tlb_lookup_hit  (mmu_dlookup_hit),
        .tlb_lookup_multi_hit (mmu_dlookup_multi_hit),
        .tlb_lookup_v    (mmu_dlookup_v),
        .tlb_lookup_d    (mmu_dlookup_d),
        .tlb_lookup_c    (mmu_dlookup_c),
        .tlb_lookup_pfn  (mmu_dlookup_pfn),
        .pa              (mmu_d_pa),
        .cache_attr      (mmu_d_cache_attr),
        .translation_ok  (mmu_d_ok),
        .fault_type      (mmu_d_fault_type)
    );

    // The Linux bring-up fabric maps the low physical RAM aliases into the
    // behavioral DDR window by adding SOC_DDR_BASE.  Canonicalize those
    // aliases before either cache sees them; otherwise 0x008xxxxx and
    // 0x088xxxxx occupy distinct physically-tagged lines while reaching the
    // same DDR backing word, allowing a dirty D-cache eviction to overwrite
    // an instruction fetched through the direct DDR address.  Keep the APB
    // alias and on-chip SRAM ranges out of this normalization.
    function [31:0] canonical_linux_phys_addr;
        input [31:0] addr;
        begin
            canonical_linux_phys_addr = addr;
            if ((`SOC_LINUX_BOOT_ENABLE != 0) &&
                (((addr >= 32'h0002_0000) && (addr < 32'h0400_0000)) ||
                ((addr >= 32'h0401_0000) && (addr < 32'h0800_0000))))
                canonical_linux_phys_addr = addr + `SOC_DDR_BASE;
        end
    endfunction

    // Interrupt vectors are kernel direct-mapped addresses (kseg0/kseg1 when
    // MMU/product/Linux boot is enabled, identity otherwise). Translating
    // them on a dedicated post-IRQ mux keeps u_mmu_i free of any combinational
    // dependency on interrupt_accept.
    wire        mmu_direct_map_active = (`SOC_MMU_ENABLE != 0) ||
                                        (`SOC_PRODUCT_BOOT_ENABLE != 0) ||
                                        (`SOC_LINUX_BOOT_ENABLE != 0);
    wire        irq_vec_is_kseg0 = (exception_vector[31:29] == 3'b100);
    wire        irq_vec_is_kseg1 = (exception_vector[31:29] == 3'b101);
    wire [31:0] irq_vec_pa = (mmu_direct_map_active && (irq_vec_is_kseg0 || irq_vec_is_kseg1)) ?
                             {3'b000, exception_vector[28:0]} : exception_vector;
    wire [2:0]  irq_vec_cache_attr = (mmu_direct_map_active && irq_vec_is_kseg1) ? 3'b010 :
                                     (mmu_direct_map_active && irq_vec_is_kseg0) ? cp0_config_k0 :
                                     3'b011;
    wire [31:0] if_fetch_pa = take_interrupt ? irq_vec_pa : mmu_i_pa;
    wire [2:0]  if_fetch_cache_attr = take_interrupt ? irq_vec_cache_attr : mmu_i_cache_attr;

    assign inst_addr = canonical_linux_phys_addr(if_fetch_pa);
    assign inst_uncacheable = (if_fetch_cache_attr == 3'b010);

    // The MMU receives the original effective VA so page-boundary accesses
    // fault on the correct page.  Reverse-endian doubleword references swap
    // the two translated word beats by toggling physical address bit 2;
    // applying the toggle after translation keeps TLB ownership and BadVAddr
    // tied to the architectural virtual address.
    wire [31:0] data_phys_word_addr = {mmu_d_pa[31:2], 2'b00} ^
                                      ((cpu_reverse_endian && mem_double_mem) ?
                                       32'd4 : 32'd0);
    assign data_addr = canonical_linux_phys_addr(data_phys_word_addr);

    // A fixed integration root remains the compatibility override.  A zero
    // root selects Context.PTEBase so an OS can change the page-table root
    // with MTC0 without rebuilding the SoC.  This path is only observable
    // when the hardware walker is explicitly enabled.
    wire [31:0] hardware_walker_root = (hardware_walker_ptbr != 32'd0) ?
                                        hardware_walker_ptbr : cp0_ptebase;

    mips_page_table_walker #(.PAGE_MASK(`SOC_HARDWARE_WALKER_PAGE_MASK),
                             .ENABLE_AD_UPDATE(`SOC_HARDWARE_WALKER_AD_ENABLE)) u_hardware_walker (
        .clk(clk), .rst_n(rst_n),
        .req_valid(ptw_req_valid), .req_ready(ptw_req_ready),
        .ptbr(hardware_walker_root), .va(ptw_req_va),
        .access(ptw_req_access), .user_mode(ptw_req_user),
        .mem_valid(ptw_mem_valid), .mem_addr(ptw_mem_addr),
        .mem_ready(ptw_mem_ready), .mem_rdata(ptw_mem_rdata),
        .mem_error(ptw_mem_error), .resp_valid(ptw_resp_valid),
        .pa(ptw_pa), .fault_valid(ptw_fault_i),
        .fault_code(ptw_fault_code_i), .leaf_pte(ptw_leaf_pte),
        .pte_update_valid(ptw_mem_write_valid),
        .pte_update_addr(ptw_mem_write_addr),
        .pte_update_data(ptw_mem_write_data),
        .pte_update_ready(ptw_mem_write_ready),
        .pte_update_error(ptw_mem_write_error)
    );

    assign ptw_fault_valid = ptw_resp_valid && ptw_fault_i;
    assign ptw_fault_code = ptw_fault_code_i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ptw_busy <= 1'b0;
            ptw_refill_pending <= 1'b0;
            ptw_fault_pending <= 1'b0;
            ptw_fault_is_data <= 1'b0;
            ptw_va_q <= 32'd0;
        end else begin
            if (ptw_req_valid && ptw_req_ready) begin
                ptw_busy <= 1'b1;
                ptw_va_q <= ptw_req_va;
            end
            if (ptw_busy && ptw_resp_valid) begin
                if (ptw_fault_i) begin
                    ptw_busy <= 1'b0;
                    ptw_fault_pending <= 1'b1;
                    ptw_fault_is_data <= hw_walker_d_miss;
                end else begin
                    ptw_refill_pending <= 1'b1;
                end
            end
            if (ptw_refill_pending && hw_tlb_wr_ready) begin
                ptw_refill_pending <= 1'b0;
                ptw_busy <= 1'b0;
            end
            if (ptw_fault_pending && wb_except_req)
                ptw_fault_pending <= 1'b0;
        end
    end

    // D-cache consumes the MIPS C=2 uncached attribute. In the prototype
    // (MMU disabled), the translation path strips kseg1's A-segment bit before
    // the cache sees the address, so preserve the legacy alias attribute from
    // the original virtual address here. Otherwise control/peripheral reads
    // such as 0xA0002100 can incorrectly become cached line bursts.
    wire legacy_data_uncacheable = (`SOC_MMU_ENABLE == 0) &&
                                   ((mem_vaddr[31:28] == 4'h4) ||
                                    (mem_vaddr[31:28] == 4'hA) ||
                                    (data_addr[31:28] == 4'h4) ||
                                    (data_addr[31:28] == 4'hA));
    assign data_uncacheable = (mmu_d_cache_attr == 3'b010) ||
                              legacy_data_uncacheable;
    assign data_cache_op_is_icache = data_cache_op_valid &&
                                     ((data_cache_op == 5'b00000) ||
                                      (data_cache_op == 5'b00100) ||
                                      (data_cache_op == 5'b01000) ||
                                      (data_cache_op == 5'b10000));
    // Both caches are physically tagged in this integration: the I-cache
    // receives MMU output on inst_addr and exposes a physical TagLo. Keep
    // maintenance on the translated physical address for both I and D sides.
    assign data_cache_op_addr = data_addr;
    assign data_cache_tag_wdata = cp0_taglo;
    wire _mmu_unused = &{1'b0, mmu_i_cache_attr,
                              mmu_i_ok, mmu_d_ok,
                              mmu_i_fault_type, mmu_d_fault_type};

    // -------------------------------------------------------------------------
    // Phase B.6 — Branch Prediction Unit
    // -------------------------------------------------------------------------
    // The architectural result is still resolved in ID. BPU state is updated
    // for every control transfer, including not-taken conditional branches;
    // the optional IF path uses the prediction only when explicitly enabled.
    wire        bpu_resolve_v     = id_control_valid & ~global_stall &
                                    !exception_flush & !ctx_restore_req;
    wire [1:0]  bpu_resolve_type  = id_control_type;
    wire [31:0] bpu_resolve_pc    = id_pc;
    wire [31:0] bpu_resolve_tgt   = id_control_target;
    wire        bpu_resolve_taken = id_control_taken;

    mips_bpu #(.ENABLE_BPU(`SOC_BPU_ENABLE != 0)) u_mips_bpu (
        .clk               (clk),
        .rst_n             (rst_n),
        .if_valid          (inst_req),
        // IF/ID's instruction PC is the registered IF pc.  if_vaddr is the
        // look-ahead cache address and would associate a prediction with the
        // following instruction rather than the one entering ID.
        .if_pc             (ctx_save_pc),
        .predict_hit       (bpu_predict_hit),
        .predict_taken     (bpu_predict_taken),
        .predict_target    (bpu_predict_target),
        .predict_type      (bpu_predict_type),
        .resolve_valid     (bpu_resolve_v),
        .resolve_pc        (bpu_resolve_pc),
        .resolve_taken     (bpu_resolve_taken),
        .resolve_target    (bpu_resolve_tgt),
        .resolve_type      (bpu_resolve_type),
        .resolve_mispredict(bpu_mispredict),
        // A branch mispredict is also the architectural resolution event;
        // the BPU must learn the actual target/direction on that cycle.
        // Suppress predictor state updates only for an unrelated precise
        // exception or context restore.
        .flush_if          (if_flush)
    );

endmodule
