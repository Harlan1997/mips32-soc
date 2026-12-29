// =============================================================================
// File Name: mips_ejtag_unit.v
// Design:    MIPS32 EJTAG 4.10 Debug Unit (CP0 Debug/DEPC/DESAVE + IBP/DBP) (#9)
// Description:
//   Pure synthesizable MIPS32 EJTAG 4.10 architectural debug unit supporting:
//     - CP0 Debug (23,0), DEPC (24,0), DESAVE (31,0)
//     - SDBBP (SPECIAL2 funct=6'b111111) software debug breakpoint
//     - DERET (COP0 CO funct=6'b011111) debug exception return (RI if !DM)
//     - Single-Step execution (Debug.SSt -> DSS after 1 retired instruction)
//     - External JTAG Debug Interrupt (ejtag_dint -> DINT)
//     - 2x Hardware Instruction Breakpoints (IBP0/1 with mask -> DIB)
//     - 2x Hardware Data Breakpoints (DBP0/1 load/store with mask -> DDBL/DDBS)
//     - Debug Mode exception isolation (records DExcCode while DM=1)
//     - Standard EJTAG vectors: 0xBFC0_0480 (normal) / 0xFF20_0200 (ProbTrap=1)
// =============================================================================

module mips_ejtag_unit #(
    parameter ENABLE_HW_BP = 1'b1
) (
    input  wire        clk,
    input  wire        rst_n,

    // Pipeline retire / execute observation
    input  wire        inst_valid,
    input  wire [31:0] inst_word,
    input  wire [31:0] inst_pc,
    input  wire        inst_in_bd,

    // Memory access observation (for hardware data breakpoints)
    input  wire        mem_valid,
    input  wire        mem_is_write,
    input  wire [31:0] mem_addr,

    // Normal synchronous exception observed while in Debug Mode
    input  wire        norm_exc_valid,
    input  wire [4:0]  norm_exc_code,

    // External JTAG TAP control inputs
    input  wire        ejtag_dint,      // EjtagBrk / DINT request
    input  wire        ejtag_prob_trap, // 0: 0xBFC0_0480, 1: 0xFF20_0200

    // Hardware breakpoint configuration (2x IBP + 2x DBP)
    input  wire        ibp0_en,
    input  wire [31:0] ibp0_addr,
    input  wire [31:0] ibp0_mask,
    input  wire        ibp1_en,
    input  wire [31:0] ibp1_addr,
    input  wire [31:0] ibp1_mask,
    input  wire        dbp0_ld_en,
    input  wire        dbp0_st_en,
    input  wire [31:0] dbp0_addr,
    input  wire [31:0] dbp0_mask,
    input  wire        dbp1_ld_en,
    input  wire        dbp1_st_en,
    input  wire [31:0] dbp1_addr,
    input  wire [31:0] dbp1_mask,

    // CP0 register read/write interface (reg 23=Debug, 24=DEPC, 31=DESAVE)
    input  wire        cp0_we,
    input  wire [4:0]  cp0_addr,
    input  wire [2:0]  cp0_sel,
    input  wire [31:0] cp0_wdata,
    output reg  [31:0] cp0_rdata,
    output wire        cp0_reg_hit,

    // Architectural outputs to CPU pipeline
    output wire        debug_mode,      // Debug.DM (1 = in Debug Mode)
    output wire        debug_exc_req,   // Enter Debug Mode on this cycle
    output wire        deret_valid,     // Valid DERET executed in Debug Mode
    output wire        deret_illegal,   // DERET executed outside Debug Mode (RI)
    output wire [31:0] debug_target_pc, // Redirect PC (vector or DEPC)
    output wire [31:0] debug_reg_out,
    output wire [31:0] depc_out,
    output wire [31:0] desave_out
);

    localparam [31:0] EJTAG_VEC_NORMAL = 32'hBFC0_0480;
    localparam [31:0] EJTAG_VEC_DMSEG  = 32'hFF20_0200;

    // Instruction decode: SDBBP & DERET
    wire is_sdbbp = inst_valid &&
                    (inst_word[31:26] == 6'b011100) &&
                    (inst_word[5:0]   == 6'b111111);
    wire is_deret = inst_valid &&
                    (inst_word[31:26] == 6'b010000) &&
                    (inst_word[25]    == 1'b1) &&
                    (inst_word[5:0]   == 6'b011111);

    // CP0 Debug (23,0) state fields
    reg        dbg_dbd;
    reg        dbg_dm;
    reg [4:0]  dbg_dexccode;
    reg        dbg_sst;
    reg        dbg_dint;
    reg        dbg_dib;
    reg        dbg_ddbs;
    reg        dbg_ddbl;
    reg        dbg_dbp;
    reg        dbg_dss;
    reg        sst_armed; // Armed after DERET so exactly 1 instruction retires

    reg [31:0] depc_r;
    reg [31:0] desave_r;

    // Hardware breakpoint comparators (active only outside Debug Mode)
    wire ibp_hit;
    wire dbp_ld_hit;
    wire dbp_st_hit;
    wire dint_hit;
    wire [31:0] vec_addr;

    generate
        if (ENABLE_HW_BP != 0) begin : g_hw_bp
            wire ibp0_hit = !dbg_dm && inst_valid && ibp0_en &&
                            ((inst_pc & ~ibp0_mask) == (ibp0_addr & ~ibp0_mask));
            wire ibp1_hit = !dbg_dm && inst_valid && ibp1_en &&
                            ((inst_pc & ~ibp1_mask) == (ibp1_addr & ~ibp1_mask));
            assign ibp_hit = ibp0_hit || ibp1_hit;

            wire dbp0_ld_hit = !dbg_dm && mem_valid && !mem_is_write && dbp0_ld_en &&
                               ((mem_addr & ~dbp0_mask) == (dbp0_addr & ~dbp0_mask));
            wire dbp0_st_hit = !dbg_dm && mem_valid &&  mem_is_write && dbp0_st_en &&
                               ((mem_addr & ~dbp0_mask) == (dbp0_addr & ~dbp0_mask));
            wire dbp1_ld_hit = !dbg_dm && mem_valid && !mem_is_write && dbp1_ld_en &&
                               ((mem_addr & ~dbp1_mask) == (dbp1_addr & ~dbp1_mask));
            wire dbp1_st_hit = !dbg_dm && mem_valid &&  mem_is_write && dbp1_st_en &&
                               ((mem_addr & ~dbp1_mask) == (dbp1_addr & ~dbp1_mask));
            assign dbp_ld_hit = dbp0_ld_hit || dbp1_ld_hit;
            assign dbp_st_hit = dbp0_st_hit || dbp1_st_hit;
            assign dint_hit   = !dbg_dm && ejtag_dint;
            assign vec_addr   = ejtag_prob_trap ? EJTAG_VEC_DMSEG : EJTAG_VEC_NORMAL;
        end else begin : g_no_hw_bp
            wire _unused_hw_bp = &{1'b0, mem_valid, mem_is_write, mem_addr,
                                   ejtag_dint, ejtag_prob_trap,
                                   ibp0_en, ibp0_addr, ibp0_mask,
                                   ibp1_en, ibp1_addr, ibp1_mask,
                                   dbp0_ld_en, dbp0_st_en, dbp0_addr, dbp0_mask,
                                   dbp1_ld_en, dbp1_st_en, dbp1_addr, dbp1_mask};
            assign ibp_hit    = 1'b0;
            assign dbp_ld_hit = 1'b0;
            assign dbp_st_hit = 1'b0;
            assign dint_hit   = 1'b0;
            assign vec_addr   = EJTAG_VEC_NORMAL;
        end
    endgenerate

    // Single-step triggers on the first non-debug instruction after DERET
    wire dss_hit  = !dbg_dm && inst_valid && dbg_sst && sst_armed && !is_sdbbp;
    wire dbp_hit  = !dbg_dm && is_sdbbp;

    assign debug_mode    = dbg_dm;
    assign debug_exc_req = dint_hit || ibp_hit || dbp_hit || dbp_ld_hit || dbp_st_hit || dss_hit;
    assign deret_valid   = dbg_dm && is_deret;
    assign deret_illegal = !dbg_dm && is_deret;

    assign debug_target_pc = deret_valid ? depc_r : vec_addr;

    // Assemble CP0 Debug (23,0) value per MIPS32 EJTAG 4.10
    assign debug_reg_out = {
        dbg_dbd,      // [31] DBD
        dbg_dm,       // [30] DM
        1'b1,         // [29] NoDCR (no memory-mapped DCR block)
        1'b0,         // [28] LSNM
        1'b0,         // [27] Doze
        1'b0,         // [26] Halt
        1'b0,         // [25] CountDM
        1'b0,         // [24] IBusEP
        1'b0,         // [23] MCheckP
        1'b0,         // [22] CacheEP
        1'b0,         // [21] DBusEP
        1'b0,         // [20] IEXI
        1'b0,         // [19] DDbSImpr
        1'b0,         // [18] DDbLImpr
        3'b011,       // [17:15] EJTAGver = 4.10
        dbg_dexccode, // [14:10] DExcCode
        1'b0,         // [9] NoSSt = 0 (single-step supported)
        dbg_sst,      // [8] SSt
        2'b00,        // [7:6] reserved
        dbg_dint,     // [5] DINT
        dbg_dib,      // [4] DIB
        dbg_ddbs,     // [3] DDBS
        dbg_ddbl,     // [2] DDBL
        dbg_dbp,      // [1] DBp
        dbg_dss       // [0] DSS
    };
    assign depc_out   = depc_r;
    assign desave_out = desave_r;

    assign cp0_reg_hit = (cp0_sel == 3'd0) &&
                         ((cp0_addr == 5'd23) || (cp0_addr == 5'd24) || (cp0_addr == 5'd31));

    always @(*) begin
        case (cp0_addr)
            5'd23:   cp0_rdata = debug_reg_out;
            5'd24:   cp0_rdata = depc_r;
            5'd31:   cp0_rdata = desave_r;
            default: cp0_rdata = 32'd0;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dbg_dbd      <= 1'b0;
            dbg_dm       <= 1'b0;
            dbg_dexccode <= 5'd0;
            dbg_sst      <= 1'b0;
            dbg_dint     <= 1'b0;
            dbg_dib      <= 1'b0;
            dbg_ddbs     <= 1'b0;
            dbg_ddbl     <= 1'b0;
            dbg_dbp      <= 1'b0;
            dbg_dss      <= 1'b0;
            sst_armed    <= 1'b0;
            depc_r       <= 32'd0;
            desave_r     <= 32'd0;
        end else begin
            if (debug_exc_req) begin
                // Enter Debug Mode; latch DEPC & exact cause bits
                dbg_dm       <= 1'b1;
                dbg_dbd      <= inst_in_bd;
                depc_r       <= inst_in_bd ? (inst_pc - 32'd4) : inst_pc;
                dbg_dint     <= dint_hit;
                dbg_dib      <= ibp_hit;
                dbg_ddbs     <= dbp_st_hit;
                dbg_ddbl     <= dbp_ld_hit;
                dbg_dbp      <= dbp_hit;
                dbg_dss      <= dss_hit;
                dbg_dexccode <= 5'd0;
                sst_armed    <= 1'b0;
            end else if (deret_valid) begin
                // Exit Debug Mode back to DEPC
                dbg_dm    <= 1'b0;
                sst_armed <= dbg_sst;
            end else begin
                // Record synchronous exceptions occurring inside Debug Mode
                if (dbg_dm && norm_exc_valid) begin
                    dbg_dexccode <= norm_exc_code;
                end
                // CP0 MTC0 writes (Debug/DEPC writable in Debug Mode; DESAVE always writable)
                if (cp0_we && (cp0_sel == 3'd0)) begin
                    case (cp0_addr)
                        5'd23: if (dbg_dm) dbg_sst <= cp0_wdata[8];
                        5'd24: if (dbg_dm) depc_r  <= cp0_wdata;
                        5'd31: desave_r <= cp0_wdata;
                        default: begin end
                    endcase
                end
            end
        end
    end

endmodule
