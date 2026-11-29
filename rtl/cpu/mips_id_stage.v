// =============================================================================
// File Name: mips_id_stage.v
// Design:    MIPS32 ID (Instruction Decode) Stage Wrapper
// Author:    Antigravity
// Description:
//   Ties together the register file and control unit. Resolves branch and jump
//   decisions early in the ID stage using forwarding to reduce branch penalty.
//   Performs hazard detection for load-use stalls.
// =============================================================================

`include "../include/soc_config.vh"

module mips_id_stage (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [7:0]  fpu_condition,
    output wire        fpu_branch_invert,
    input  wire        fpu_fr_enable,
    
    // Instruction and PC from IF/ID Pipeline Register
    input  wire [31:0] inst,
    input  wire [31:0] pc_plus_4,    // PC + 4 of the current instruction
    
    // RegFile Writeback Interface (from WB stage)
    input  wire [4:0]  rf_waddr,
    input  wire [31:0] rf_wdata,
    input  wire        rf_we,
    input  wire [3:0]  srs_current_set,
    input  wire [3:0]  srs_previous_set,
    input  wire        srs_shadow_we,
    input  wire [3:0]  srs_shadow_wset,
    input  wire [4:0]  srs_shadow_waddr,
    input  wire [31:0] srs_shadow_wdata,
    input  wire        ctx_save_req,
    output wire        ctx_save_done,
    output wire [1023:0] ctx_save_data,
    output wire [16383:0] ctx_save_srs_data,
    input  wire        ctx_restore_req,
    input  wire [1023:0] ctx_restore_data,
    input  wire [16383:0] ctx_restore_srs_data,
    input  wire [3:0]  ctx_restore_set,
    output wire        ctx_restore_done,
    
    // Forwarding paths from downstream stages for ID stage branch comparison
    input  wire        fw_ex_we,
    input  wire [4:0]  fw_ex_waddr,
    input  wire [31:0] fw_ex_val,
    
    input  wire        fw_mem_we,
    input  wire [4:0]  fw_mem_waddr,
    input  wire [31:0] fw_mem_val,
    
    input  wire        fw_wb_we,
    input  wire [4:0]  fw_wb_waddr,
    input  wire [31:0] fw_wb_val,
    
    // Hazard detection helper inputs
    input  wire        ex_mem_read,  // EX stage instruction is a Load
    input  wire [4:0]  ex_waddr,     // EX stage write register address
    input  wire        mem_mem_read, // MEM stage instruction is a Load
    input  wire [1:0]  ex_mem_to_reg, // EX stage mem_to_reg
    input  wire [1:0]  mem_mem_to_reg, // MEM stage mem_to_reg
    // Destination registers already admitted to the nonblocking retirement
    // FIFO.  These writes are no longer visible in EX/MEM forwarding, so a
    // dependent instruction must wait for the corresponding architectural
    // retire edge.
    input  wire [31:0] nb_pending_reg,
    // Integer destinations of COP1 transfer instructions are written from
    // the ID-side FPU port.  Keep an immediately following integer consumer
    // in ID until that direct write is visible in the register file.
    input  wire [31:0] fpu_gpr_pending_reg,
    
    // Outputs to Pipeline Control / Hazard Unit
    output wire        stall_req,    // Stall request due to load-use hazard
    
    // Outputs to Fetch (IF) stage
    output wire        branch_taken, // 1: Branch condition met
    output wire        branch_likely_annul, // Skip delay slot for not-taken likely branch
    output wire        branch_likely_taken, // Taken likely branch retains delay slot
    output wire [31:0] branch_target,// Calculated branch target address
    output wire        jump_taken,   // 1: Jump instruction detected
    output wire [31:0] jump_target,   // Calculated jump target address
    output wire        control_valid,
    output wire        control_taken,
    output wire [31:0] control_target,
    output wire [1:0]  control_type,
    output wire [4:0]  id_cp0_raddr,
    output wire [2:0]  id_cp0_sel,   // CP0 register sub-select field (MIPS32 R2)
    
    // Decoded Outputs to ID/EX Pipeline Register
    output wire [31:0] val_rs,       // rs register value (with forwarding)
    output wire [31:0] val_rt,       // rt register value (with forwarding)
    output wire [31:0] imm_ext,      // Extended immediate value
    output wire [4:0]  waddr_out,    // Selected destination register address
    output wire [4:0]  sa_out,       // Shift amount
    output wire [4:0]  rs_addr,      // rs register address
    output wire [4:0]  rt_addr,      // rt register address
    output wire [4:0]  rd_addr,      // rd register address
    
    // Control Signals to ID/EX Pipeline Register
    output wire [4:0]  alu_op,
    output wire [3:0]  mdu_op,
    output wire        mdu_start,
    output wire        sel_mdu_out,
    output wire        alu_src,
    output wire        reg_write,
    output wire        mem_read,
    output wire        mem_write,
    output wire [2:0]  mem_op,
    output wire [1:0]  mem_to_reg,
    output wire        cache_op_valid,
    output wire [4:0]  cache_op,
    
    // CP0 and Exceptions
    output wire        cp0_we,
    output wire        is_mfc0,
    output wire        is_eret,
    output wire        illegal_inst,
    output wire        is_syscall,
    output wire        is_break,
    output wire        is_di,
    output wire        is_ei,
    output wire        is_wait,
    output wire        is_trap,
    output wire [3:0]  trap_op,

    // TLB instruction op (see mips_control.v encoding)
    output wire [2:0]  tlb_op
);

    // Register File Address Extraction
    assign rs_addr = inst[25:21];
    assign rt_addr = inst[20:16];
    assign rd_addr = inst[15:11];

    // Raw Register File Outputs
    wire [31:0] rf_rdata1;
    wire [31:0] rf_rdata2;
    wire [31:0] shadow_rdata;

    // Instantiate General-Purpose Register File (WB forwarding is explicit below)
    mips_regfile #(
        .INTERNAL_BYPASS(0)
    ) u_mips_regfile (
        .clk    (clk),
        .rst_n  (rst_n),
        .raddr1 (rs_addr),
        .rdata1 (rf_rdata1),
        .raddr2 (rt_addr),
        .rdata2 (rf_rdata2),
        .waddr  (rf_waddr),
        .wdata  (rf_wdata),
        .we     (rf_we),
        .current_set(srs_current_set),
        .previous_set(srs_previous_set),
        .shadow_raddr(rt_addr),
        .shadow_rdata(shadow_rdata),
        .shadow_we(srs_shadow_we),
        .shadow_wset(srs_shadow_wset),
        .shadow_waddr(srs_shadow_waddr),
        .shadow_wdata(srs_shadow_wdata),
        .ctx_save_req(ctx_save_req),
        .ctx_save_done(ctx_save_done),
        .ctx_save_data(ctx_save_data),
        .ctx_save_srs_data(ctx_save_srs_data),
        .ctx_restore_req(ctx_restore_req),
        .ctx_restore_data(ctx_restore_data),
        .ctx_restore_srs_data(ctx_restore_srs_data),
        .ctx_restore_set(ctx_restore_set),
        .ctx_restore_done(ctx_restore_done)
    );

    // Instantiate Control Unit
    wire [2:0] branch_op;
    wire       branch_likely;
    wire [1:0] jump_op;
    wire       imm_signed;
    wire       use_sa;
    wire [1:0] reg_dst;

    // Phase B ISA R2: MOVN/MOVZ conditional-write gate (local to id_stage).
    wire cond_move_is_movn;
    wire cond_move_is_movz;
    wire cond_move_is_movf;
    wire cond_move_is_movt;
    wire [2:0] fpu_condition_code;
    wire       is_rdpgpr;
    wire       is_wrpgpr;

    mips_control u_mips_control (
        .inst        (inst),
        .alu_op      (alu_op),
        .mdu_op      (mdu_op),
        .mdu_start   (mdu_start),
        .sel_mdu_out (sel_mdu_out),
        .alu_src     (alu_src),
        .reg_write   (reg_write),
        .reg_dst     (reg_dst),
        .imm_signed  (imm_signed),
        .use_sa      (use_sa),
        .mem_read    (mem_read),
        .mem_write   (mem_write),
        .mem_op      (mem_op),
        .mem_to_reg  (mem_to_reg),
        .cache_op_valid(cache_op_valid),
        .cache_op    (cache_op),
        .branch_op   (branch_op),
        .branch_likely(branch_likely),
        .fpu_branch_invert(fpu_branch_invert),
        .jump_op     (jump_op),
        .illegal_inst(illegal_inst),
        .cp0_we      (cp0_we),
        .is_mfc0     (is_mfc0),
        .is_eret     (is_eret),
        .is_syscall  (is_syscall),
        .is_break    (is_break),
        .is_di      (is_di),
        .is_ei      (is_ei),
        .is_wait    (is_wait),
        .is_trap     (is_trap),
        .trap_op     (trap_op),
        .tlb_op      (tlb_op),
        .is_movn     (cond_move_is_movn),
        .is_movz     (cond_move_is_movz),
        .is_movf     (cond_move_is_movf),
        .is_movt     (cond_move_is_movt),
        .is_rdpgpr   (is_rdpgpr),
        .is_wrpgpr   (is_wrpgpr),
        .fpu_condition_code(fpu_condition_code),
        .fpu_fr_enable(fpu_fr_enable)
    );

    // Forwarding logic to resolve raw dependencies for ID-stage branch comparator
    assign val_rs = is_rdpgpr ? shadow_rdata :
                    ((rs_addr == 5'd0) ? 32'd0 :
                    ((fw_ex_we  && (fw_ex_waddr  == rs_addr)) ? fw_ex_val :
                     ((fw_mem_we && (fw_mem_waddr == rs_addr)) ? fw_mem_val :
                      ((fw_wb_we  && (fw_wb_waddr  == rs_addr)) ? fw_wb_val : rf_rdata1))));

    assign val_rt = (rt_addr == 5'd0) ? 32'd0 :
                    ((fw_ex_we  && (fw_ex_waddr  == rt_addr)) ? fw_ex_val :
                     ((fw_mem_we && (fw_mem_waddr == rt_addr)) ? fw_mem_val :
                      ((fw_wb_we  && (fw_wb_waddr  == rt_addr)) ? fw_wb_val : rf_rdata2)));

    // Branch Condition Evaluation
    reg br_taken;
    always @(*) begin
        case (branch_op)
            3'b001:  br_taken = (val_rs == val_rt);                      // BEQ
            3'b010:  br_taken = (val_rs != val_rt);                      // BNE
            3'b011:  br_taken = ($signed(val_rs) <= $signed(32'd0));     // BLEZ
            3'b100:  br_taken = ($signed(val_rs) >  $signed(32'd0));     // BGTZ
            3'b101:  br_taken = ($signed(val_rs) <  $signed(32'd0));     // BLTZ
            3'b110:  br_taken = ($signed(val_rs) >= $signed(32'd0));     // BGEZ
            3'b111:  br_taken = fpu_condition[fpu_condition_code] ^ fpu_branch_invert; // BC1T/BC1F
            default: br_taken = 1'b0;
        endcase
    end
    
    wire is_branch = (branch_op != 3'b000);
    wire is_jump   = (jump_op != 2'b00);
    
    assign branch_taken = br_taken & ~stall_req;
    assign branch_likely_annul = branch_likely & ~br_taken & ~stall_req;
    assign branch_likely_taken = branch_likely & br_taken & ~stall_req;

    assign jump_taken   = is_jump & ~stall_req;

    // Direct / Register Jump Resolution
    assign jump_target = (jump_op == 2'b01) ? {pc_plus_4[31:28], inst[25:0], 2'b00} : val_rs;

`ifdef DEBUG_DIRECT_JAL
    always @(posedge clk) begin
        if (rst_n && jump_taken &&
            ((inst[31:26] == 6'b000010) ||
             (inst[31:26] == 6'b000011)))
            $display("DIRECT_JAL_ID pc=%08h inst=%08h target=%08h stall_req=%b",
                     pc_plus_4 - 32'd4, inst, jump_target, stall_req);
    end
`endif

    wire is_direct_jump = (inst[31:26] == 6'b000010) ||
                          (inst[31:26] == 6'b000011);
    wire is_reg_return  = (inst[31:26] == 6'b000000) &&
                          (inst[5:0] == 6'b001000);
    wire is_reg_call    = (inst[31:26] == 6'b000000) &&
                          (inst[5:0] == 6'b001001);
    assign control_valid  = is_branch | is_jump;
    assign control_taken  = is_branch ? branch_taken : jump_taken;
    assign control_target = is_branch ? branch_target : jump_target;
    assign control_type   = is_branch ? 2'b00 :
                            is_direct_jump ? 2'b01 :
                            is_reg_return ? 2'b10 :
                            is_reg_call ? 2'b11 : 2'b10;

    // Immediate extension
    assign imm_ext = imm_signed ? { {16{inst[15]}}, inst[15:0] } : { 16'd0, inst[15:0] };

    // Branch Target Calculation (Relative to PC+4)
    assign branch_target = pc_plus_4 + { {14{inst[15]}}, inst[15:0], 2'b00 };

    // Register Destination Multiplexer
    wire [4:0] waddr_raw = (reg_dst == 2'b00) ? rt_addr :
                           (reg_dst == 2'b01) ? rd_addr :
                           (reg_dst == 2'b10) ? 5'd31    : 5'd0;
    // Phase B ISA R2 MOVN/MOVZ: if the condition on val_rt fails, redirect
    // waddr to r0 so the RF write becomes a nop (spec-defined behaviour).
    wire cond_move_ok = cond_move_is_movn ? (val_rt != 32'd0) :
                        cond_move_is_movz ? (val_rt == 32'd0) :
                        cond_move_is_movf ? !fpu_condition[fpu_condition_code] :
                        cond_move_is_movt ? fpu_condition[fpu_condition_code] : 1'b1;
    assign waddr_out = (cond_move_ok && !branch_likely_annul) ? waddr_raw : 5'd0;

    // Shift Amount Multiplexer
    assign sa_out = use_sa ? inst[10:6] : val_rs[4:0];

    // Precision Hazard Stall Logic: Only stall if the current instruction actually reads the hazard register
    wire [5:0] opcode = inst[31:26];
    wire [5:0] func   = inst[5:0];

    // Decode the actual GPR sources for hazard tracking.  The instruction
    // fields are reused as FPR selectors, CP0 operation codes, and shadow-bank
    // selectors in several MIPS encodings, so a broad opcode-level default
    // creates false stalls while a narrow omission can redirect control flow
    // with stale data.
    reg reads_rs_dec;
    reg reads_rt_dec;
    always @(*) begin
        reads_rs_dec = 1'b0;
        reads_rt_dec = 1'b0;
        case (opcode)
            6'b000000: begin // SPECIAL
                case (func)
                    6'b000000, 6'b000010, 6'b000011: reads_rt_dec = 1'b1; // shifts
                    6'b001000, 6'b001001: reads_rs_dec = 1'b1; // JR/JALR
                    6'b010000, 6'b010010: begin end // MFHI/MFLO
                    6'b010001, 6'b010011: reads_rs_dec = 1'b1; // MTHI/MTLO
                    6'b001100, 6'b001101, 6'b001111: begin end // SYSCALL/BREAK/SYNC
                    6'b000001: reads_rs_dec = 1'b1; // MOVF/MOVT
                    default: begin
                        reads_rs_dec = 1'b1;
                        reads_rt_dec = 1'b1;
                    end
                endcase
            end
            6'b000001: reads_rs_dec = 1'b1; // REGIMM, including SYNCI/traps
            6'b000010, 6'b000011: begin end // J/JAL
            6'b000100, 6'b000101, 6'b010100, 6'b010101: begin
                reads_rs_dec = 1'b1;
                reads_rt_dec = 1'b1;
            end // BEQ/BNE and likely forms
            6'b000110, 6'b000111, 6'b010110, 6'b010111: reads_rs_dec = 1'b1; // BLEZ/BGTZ
            6'b011100: begin // SPECIAL2
                reads_rs_dec = 1'b1;
                reads_rt_dec = (func == 6'b000000 || func == 6'b000001 ||
                                func == 6'b000010 || func == 6'b000100 ||
                                func == 6'b000101);
            end
            6'b011111: begin // SPECIAL3
                if (func == 6'b000000) begin // EXT
                    reads_rs_dec = 1'b1;
                end else if (func == 6'b000100) begin // INS
                    reads_rs_dec = 1'b1;
                    reads_rt_dec = 1'b1;
                end else if (func == 6'b100000) begin // BSHFL
                    if (inst[10:6] >= 5'b01000 && inst[10:6] <= 5'b01011)
                        reads_rs_dec = 1'b1; // ALIGN
                    reads_rt_dec = 1'b1;
                end
            end
            6'b010000: begin // COP0
                // MTC0 and WRPGPR consume the ordinary GPR in rt. RDPGPR
                // reads the shadow bank and is intentionally excluded.
                reads_rt_dec = (inst[25:21] == 5'b00100 ||
                                inst[25:21] == 5'b01110);
            end
            6'b010001: begin // COP1
                reads_rt_dec = (inst[25:21] == 5'b00100 || // MTC1
                                inst[25:21] == 5'b00110 || // CTC1
                                inst[25:21] == 5'b00111 || // MTHC1
                                ((inst[25:21] == 5'b10000 ||
                                  inst[25:21] == 5'b10001) &&
                                 (func == 6'h12 || func == 6'h13))); // MOVZ/N
            end
            6'b010011: begin // COP1X
                reads_rs_dec = (func == 6'h00 || func == 6'h01 ||
                                func == 6'h05 || func == 6'h08 ||
                                func == 6'h09 || func == 6'h0d ||
                                func == 6'h0f);
                reads_rt_dec = reads_rs_dec;
            end
            6'b101111, 6'b110011: reads_rs_dec = 1'b1; // CACHE/PREF
            6'b100011, 6'b110001, 6'b110101, 6'b110000,
            6'b100000, 6'b100100, 6'b100001, 6'b100101,
            6'b100010, 6'b100110: begin // loads
                reads_rs_dec = 1'b1;
                // LWL/LWR merge the fetched word into the prior rt value.
                reads_rt_dec = (opcode == 6'b100010 || opcode == 6'b100110);
            end
            6'b101011, 6'b111001, 6'b111101, 6'b111000,
            6'b101000, 6'b101001, 6'b101010, 6'b101110: begin
                reads_rs_dec = 1'b1;
                reads_rt_dec = (opcode == 6'b101011 || opcode == 6'b111000 ||
                                opcode == 6'b101000 || opcode == 6'b101001 ||
                                opcode == 6'b101010 || opcode == 6'b101110);
            end // stores; COP1 stores use FPR rt, not a GPR source
            6'b001111: begin end // LUI
            default: reads_rs_dec = 1'b1; // immediate ALU operations
        endcase
    end
    wire reads_rs = reads_rs_dec;
    wire reads_rt = reads_rt_dec;


    wire load_use_hazard = ((ex_mem_read || ex_mem_to_reg == 2'b11) && (ex_waddr != 5'd0) && 
                           ((reads_rs && (ex_waddr == rs_addr)) || 
                            (reads_rt && (ex_waddr == rt_addr)))) ||
                           ((mem_mem_read || mem_mem_to_reg == 2'b11) && (fw_mem_waddr != 5'd0) &&
                           ((reads_rs && (fw_mem_waddr == rs_addr)) || 
                            (reads_rt && (fw_mem_waddr == rt_addr))));

    // Keep one explicit bubble at the WB boundary for loads whose consumer
    // is decoded in the same cycle as register-file writeback.  This matters
    // for APB/AXI reads where the formatted result becomes valid late in the
    // blocking transaction; forwarding alone cannot bypass the regfile edge.
    wire wb_use_hazard = (`SOC_CPU_NONBLOCKING_ENABLE == 0) &&
                         fw_wb_we && (fw_wb_waddr != 5'd0) &&
                         ((reads_rs && (fw_wb_waddr == rs_addr)) ||
                          (reads_rt && (fw_wb_waddr == rt_addr)));

    wire nb_pending_hazard = (`SOC_CPU_NONBLOCKING_ENABLE != 0) &&
                              ((reads_rs && (rs_addr != 5'd0) && nb_pending_reg[rs_addr]) ||
                               (reads_rt && (rt_addr != 5'd0) && nb_pending_reg[rt_addr]));

    wire fpu_gpr_pending_hazard =
                              ((reads_rs && (rs_addr != 5'd0) &&
                                fpu_gpr_pending_reg[rs_addr]) ||
                               (reads_rt && (rt_addr != 5'd0) &&
                                fpu_gpr_pending_reg[rt_addr]));

    assign stall_req = load_use_hazard || wb_use_hazard || nb_pending_hazard ||
                       fpu_gpr_pending_hazard;
    
    // MFC0 carries CP0 reg/sel in rd/low bits. RDHWR is SPECIAL3 rs=0,
    // funct=0x3b; hwreg selector is rd. UserLocal (29) maps to CP0 (4,2),
    // while CPUNum (0) uses CP0 (15,2), SYNCI_Step (1) uses CP0 (7,1),
    // Count (2) uses CP0 (9,0), and CCRes (3) uses CP0 (9,1).
    wire is_rdhwr = (inst[31:26] == 6'b011111) &&
                              (inst[25:21] == 5'b00000) &&
                              ((inst[15:11] == 5'd0) || (inst[15:11] == 5'd1) ||
                               (inst[15:11] == 5'd2) || (inst[15:11] == 5'd3) ||
                               (inst[15:11] == 5'd29)) &&
                              (inst[5:0] == 6'b111011);
    assign id_cp0_raddr = is_rdhwr ? ((inst[15:11] == 5'd29) ? 5'd4 :
                                      (inst[15:11] == 5'd0)  ? 5'd15 :
                                      ((inst[15:11] == 5'd2) || (inst[15:11] == 5'd3)) ? 5'd9 : 5'd7) : inst[15:11];
    assign id_cp0_sel   = is_rdhwr ? ((inst[15:11] == 5'd29) ? 3'd2 :
                                      (inst[15:11] == 5'd0)  ? 3'd2 :
                                      (inst[15:11] == 5'd1)  ? 3'd1 :
                                      (inst[15:11] == 5'd3)  ? 3'd1 : 3'd0) : inst[2:0];

endmodule
