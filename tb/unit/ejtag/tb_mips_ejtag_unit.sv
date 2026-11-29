`timescale 1ns/1ps

// =============================================================================
// File Name: tb_mips_ejtag_unit.sv
// Description:
//   MIPS32 EJTAG 4.10 Debug Architecture Verification Gate (#9).
//   Verifies all 8 architectural EJTAG behaviors:
//     1. SDBBP entry -> DM=1, DBp=1, DEPC=pc, vector=0xBFC0_0480 (and 0xFF20_0200)
//     2. SDBBP in branch delay slot -> DBD=1, DEPC=pc-4
//     3. CP0 Debug/DEPC/DESAVE read/write in Debug Mode
//     4. DERET return -> DM=0, target=DEPC; DERET outside Debug Mode -> RI
//     5. Single-step (Debug.SSt=1) -> retires 1 instruction then DSS=1
//     6. Hardware Instruction Breakpoint (IBP0 with mask) -> DIB=1
//     7. Hardware Data Breakpoints (DBP0 load & DBP1 store) -> DDBL/DDBS=1
//     8. External ejtag_dint -> DINT=1 & Debug-Mode exception DExcCode recording
// =============================================================================

module tb_mips_ejtag_unit;

    localparam [31:0] INST_SDBBP = 32'h7000_003F; // SPECIAL2 funct=6'b111111
    localparam [31:0] INST_DERET = 32'h4200_001F; // COP0 CO  funct=6'b011111
    localparam [31:0] INST_NOP   = 32'h0000_0000;

    reg clk   = 1'b0;
    reg rst_n = 1'b0;
    always #5 clk = ~clk;

    reg        inst_valid = 1'b0, inst_in_bd = 1'b0;
    reg [31:0] inst_word = 32'd0, inst_pc = 32'd0;
    reg        mem_valid = 1'b0, mem_is_write = 1'b0;
    reg [31:0] mem_addr = 32'd0;
    reg        norm_exc_valid = 1'b0;
    reg [4:0]  norm_exc_code = 5'd0;
    reg        ejtag_dint = 1'b0, ejtag_prob_trap = 1'b0;

    reg        ibp0_en = 1'b0, ibp1_en = 1'b0;
    reg [31:0] ibp0_addr = 32'd0, ibp0_mask = 32'd0, ibp1_addr = 32'd0, ibp1_mask = 32'd0;
    reg        dbp0_ld_en = 1'b0, dbp0_st_en = 1'b0, dbp1_ld_en = 1'b0, dbp1_st_en = 1'b0;
    reg [31:0] dbp0_addr = 32'd0, dbp0_mask = 32'd0, dbp1_addr = 32'd0, dbp1_mask = 32'd0;

    reg        cp0_we = 1'b0;
    reg [4:0]  cp0_addr = 5'd0;
    reg [2:0]  cp0_sel = 3'd0;
    reg [31:0] cp0_wdata = 32'd0;
    wire [31:0] cp0_rdata;
    wire       cp0_reg_hit;

    wire       debug_mode, debug_exc_req, deret_valid, deret_illegal;
    wire [31:0] debug_target_pc, debug_reg_out, depc_out, desave_out;

    mips_ejtag_unit dut (
        .clk             (clk),
        .rst_n           (rst_n),
        .inst_valid      (inst_valid),
        .inst_word       (inst_word),
        .inst_pc         (inst_pc),
        .inst_in_bd      (inst_in_bd),
        .mem_valid       (mem_valid),
        .mem_is_write    (mem_is_write),
        .mem_addr        (mem_addr),
        .norm_exc_valid  (norm_exc_valid),
        .norm_exc_code   (norm_exc_code),
        .ejtag_dint      (ejtag_dint),
        .ejtag_prob_trap (ejtag_prob_trap),
        .ibp0_en         (ibp0_en),
        .ibp0_addr       (ibp0_addr),
        .ibp0_mask       (ibp0_mask),
        .ibp1_en         (ibp1_en),
        .ibp1_addr       (ibp1_addr),
        .ibp1_mask       (ibp1_mask),
        .dbp0_ld_en      (dbp0_ld_en),
        .dbp0_st_en      (dbp0_st_en),
        .dbp0_addr       (dbp0_addr),
        .dbp0_mask       (dbp0_mask),
        .dbp1_ld_en      (dbp1_ld_en),
        .dbp1_st_en      (dbp1_st_en),
        .dbp1_addr       (dbp1_addr),
        .dbp1_mask       (dbp1_mask),
        .cp0_we          (cp0_we),
        .cp0_addr        (cp0_addr),
        .cp0_sel         (cp0_sel),
        .cp0_wdata       (cp0_wdata),
        .cp0_rdata       (cp0_rdata),
        .cp0_reg_hit     (cp0_reg_hit),
        .debug_mode      (debug_mode),
        .debug_exc_req   (debug_exc_req),
        .deret_valid     (deret_valid),
        .deret_illegal   (deret_illegal),
        .debug_target_pc (debug_target_pc),
        .debug_reg_out   (debug_reg_out),
        .depc_out        (depc_out),
        .desave_out      (desave_out)
    );

    integer err_count = 0;

    task automatic step_idle;
        begin
            @(negedge clk);
            inst_valid = 1'b0; inst_word = 32'd0; inst_in_bd = 1'b0;
            mem_valid  = 1'b0; mem_is_write = 1'b0;
            norm_exc_valid = 1'b0; ejtag_dint = 1'b0; cp0_we = 1'b0;
            @(posedge clk);
        end
    endtask

    task automatic do_deret;
        begin
            @(negedge clk);
            inst_valid = 1'b1; inst_word = INST_DERET; inst_pc = 32'hBFC0_0490;
            #1;
            if (!deret_valid || deret_illegal) begin
                $display("ERROR: DERET in Debug Mode invalid");
                err_count = err_count + 1;
            end
            @(posedge clk);
            step_idle();
            if (debug_mode) begin
                $display("ERROR: DM still 1 after DERET");
                err_count = err_count + 1;
            end
        end
    endtask

    initial begin
        rst_n = 1'b0;
        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        step_idle();

        // 1. DERET outside Debug Mode must signal deret_illegal (RI)
        @(negedge clk);
        inst_valid = 1'b1; inst_word = INST_DERET; inst_pc = 32'h8000_0100;
        #1;
        if (!deret_illegal || deret_valid) begin
            $display("ERROR: DERET outside DM did not flag RI");
            err_count = err_count + 1;
        end
        step_idle();

        // 2. SDBBP normal entry -> DM=1, DBp=1, DEPC=pc, vector=0xBFC0_0480
        @(negedge clk);
        inst_valid = 1'b1; inst_word = INST_SDBBP; inst_pc = 32'h8000_0200; inst_in_bd = 1'b0;
        #1;
        if (!debug_exc_req || (debug_target_pc !== 32'hBFC0_0480)) begin
            $display("ERROR: SDBBP entry failed req=%b vec=0x%08x", debug_exc_req, debug_target_pc);
            err_count = err_count + 1;
        end
        @(posedge clk);
        step_idle();
        if (!debug_mode || !debug_reg_out[1] || debug_reg_out[31] || (depc_out !== 32'h8000_0200)) begin
            $display("ERROR: post-SDBBP state mismatch dm=%b dbg=0x%08x depc=0x%08x",
                     debug_mode, debug_reg_out, depc_out);
            err_count = err_count + 1;
        end

        // 3. CP0 DESAVE / DEPC / Debug.SSt write & readback in Debug Mode
        @(negedge clk); cp0_we = 1'b1; cp0_addr = 5'd31; cp0_wdata = 32'hDEAD_C0DE; @(posedge clk);
        @(negedge clk); cp0_we = 1'b1; cp0_addr = 5'd24; cp0_wdata = 32'h8000_0204; @(posedge clk);
        @(negedge clk); cp0_we = 1'b1; cp0_addr = 5'd23; cp0_wdata = 32'h0000_0100; @(posedge clk); // SSt=1
        step_idle();
        if ((desave_out !== 32'hDEAD_C0DE) || (depc_out !== 32'h8000_0204) || !debug_reg_out[8]) begin
            $display("ERROR: CP0 debug regs write mismatch");
            err_count = err_count + 1;
        end

        // 4. Synchronous exception inside Debug Mode records DExcCode without leaving DM
        @(negedge clk); norm_exc_valid = 1'b1; norm_exc_code = 5'd4; @(posedge clk);
        step_idle();
        if (!debug_mode || (debug_reg_out[14:10] !== 5'd4)) begin
            $display("ERROR: Debug Mode DExcCode mismatch dbg=0x%08x", debug_reg_out);
            err_count = err_count + 1;
        end

        // 5. DERET with SSt=1 -> retires 1 instruction then triggers DSS=1
        do_deret();
        @(negedge clk);
        inst_valid = 1'b1; inst_word = INST_NOP; inst_pc = 32'h8000_0208;
        #1;
        if (!debug_exc_req) begin
            $display("ERROR: Single-step DSS did not trigger");
            err_count = err_count + 1;
        end
        @(posedge clk);
        step_idle();
        if (!debug_mode || !debug_reg_out[0] || (depc_out !== 32'h8000_0208)) begin
            $display("ERROR: post-DSS state mismatch dbg=0x%08x depc=0x%08x", debug_reg_out, depc_out);
            err_count = err_count + 1;
        end
        // Disable SSt and return
        @(negedge clk); cp0_we = 1'b1; cp0_addr = 5'd23; cp0_wdata = 32'd0; @(posedge clk);
        step_idle();
        do_deret();

        // 6. SDBBP in branch delay slot with prob_trap=1 -> DBD=1, DEPC=pc-4, vec=0xFF20_0200
        ejtag_prob_trap = 1'b1;
        @(negedge clk);
        inst_valid = 1'b1; inst_word = INST_SDBBP; inst_pc = 32'h8000_0304; inst_in_bd = 1'b1;
        #1;
        if (!debug_exc_req || (debug_target_pc !== 32'hFF20_0200)) begin
            $display("ERROR: ProbTrap vector mismatch vec=0x%08x", debug_target_pc);
            err_count = err_count + 1;
        end
        @(posedge clk);
        step_idle();
        if (!debug_reg_out[31] || (depc_out !== 32'h8000_0300)) begin
            $display("ERROR: BD SDBBP failed dbd=%b depc=0x%08x", debug_reg_out[31], depc_out);
            err_count = err_count + 1;
        end
        ejtag_prob_trap = 1'b0;
        do_deret();

        // 7. Hardware Instruction Breakpoint (IBP0 with mask 0x0F) -> DIB=1
        ibp0_en = 1'b1; ibp0_addr = 32'h8000_0400; ibp0_mask = 32'h0000_000F;
        @(negedge clk);
        inst_valid = 1'b1; inst_word = INST_NOP; inst_pc = 32'h8000_0408;
        @(posedge clk);
        ibp0_en = 1'b0;
        step_idle();
        if (!debug_mode || !debug_reg_out[4]) begin
            $display("ERROR: IBP0 DIB failed dbg=0x%08x", debug_reg_out);
            err_count = err_count + 1;
        end
        do_deret();

        // 8. Hardware Data Breakpoints (DBP0 load -> DDBL, DBP1 store -> DDBS) + DINT
        dbp0_ld_en = 1'b1; dbp0_addr = 32'hA000_1000; dbp0_mask = 32'h0000_0003;
        @(negedge clk);
        mem_valid = 1'b1; mem_is_write = 1'b0; mem_addr = 32'hA000_1002; inst_pc = 32'h8000_0500;
        @(posedge clk);
        dbp0_ld_en = 1'b0;
        step_idle();
        if (!debug_mode || !debug_reg_out[2]) begin
            $display("ERROR: DBP0 load DDBL failed dbg=0x%08x", debug_reg_out);
            err_count = err_count + 1;
        end
        do_deret();

        dbp1_st_en = 1'b1; dbp1_addr = 32'hA000_2000; dbp1_mask = 32'd0;
        @(negedge clk);
        mem_valid = 1'b1; mem_is_write = 1'b1; mem_addr = 32'hA000_2000; inst_pc = 32'h8000_0504;
        @(posedge clk);
        dbp1_st_en = 1'b0;
        step_idle();
        if (!debug_mode || !debug_reg_out[3]) begin
            $display("ERROR: DBP1 store DDBS failed dbg=0x%08x", debug_reg_out);
            err_count = err_count + 1;
        end
        do_deret();

        // External DINT (EjtagBrk)
        @(negedge clk); ejtag_dint = 1'b1; inst_pc = 32'h8000_0600; @(posedge clk);
        step_idle();
        if (!debug_mode || !debug_reg_out[5]) begin
            $display("ERROR: External DINT failed dbg=0x%08x", debug_reg_out);
            err_count = err_count + 1;
        end

        if (err_count == 0) begin
            $display("REGRESSION_TEST_SUCCESS ejtag_debug scenarios=8/8");
            $finish;
        end else begin
            $fatal(1, "ejtag_debug failed errors=%0d", err_count);
        end
    end

endmodule
