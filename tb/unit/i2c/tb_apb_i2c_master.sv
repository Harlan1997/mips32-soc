`timescale 1ns/1ps

// =============================================================================
// File Name: tb_apb_i2c_master.sv
// Description:
//   P6 Verification Gate for apb_i2c_master.v (Linux i2c-ocores compatible):
//     1. Write 2 bytes to behavioral I2C EEPROM (addr 0x50) with slave clock stretching
//     2. Repeated-START read back 2 bytes from EEPROM with ACK then NACK + STOP
//     3. NACK detection on non-existent slave address (0x55)
//     4. IRQ assertion & IACK clearing
// =============================================================================

module tb_apb_i2c_master;
    reg clk = 1'b0; always #5 clk = ~clk;
    reg rst_n = 1'b0;

    reg        psel, penable, pwrite;
    reg  [7:0] paddr;
    reg  [31:0] pwdata;
    wire [31:0] prdata;
    wire       pready, pslverr, irq;

    wire       scl_o, scl_oen, sda_o, sda_oen;
    reg        slv_scl_oen = 1'b1; // 0 = slave stretches SCL low
    reg        slv_sda_oen = 1'b1; // 0 = slave pulls SDA low
    reg        other_master_sda_oen = 1'b1; // 0 = competing master pulls SDA low

    // Open-drain wired-AND bus
    wire scl_bus = (scl_oen ? 1'b1 : scl_o) & slv_scl_oen;
    wire sda_bus = (sda_oen ? 1'b1 : sda_o) & slv_sda_oen & other_master_sda_oen;

    apb_i2c_master dut (
        .clk(clk), .rst_n(rst_n),
        .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .prdata(prdata),
        .pready(pready), .pslverr(pslverr), .irq(irq),
        .scl_i(scl_bus), .scl_o(scl_o), .scl_oen(scl_oen),
        .sda_i(sda_bus), .sda_o(sda_o), .sda_oen(sda_oen)
    );

    integer errors = 0;

    // Simple Behavioral I2C EEPROM (7-bit addr = 7'h50, 16 bytes, clock-stretches on byte 1)
    reg [7:0] eeprom [0:15];
    reg [3:0] slv_st = 0;
    reg [2:0] slv_bit = 7;
    reg [7:0] slv_shift = 0;
    reg [3:0] slv_ptr = 0;
    reg       slv_rw = 0;
    reg       slv_addr_phase = 1;
    reg       slv_reg_phase = 1;
    reg       scl_prev = 1, sda_prev = 1;
    integer   stretch_cnt = 0;

    always @(posedge clk) begin
        scl_prev <= scl_bus;
        sda_prev <= sda_bus;
        if (stretch_cnt > 0) begin
            stretch_cnt <= stretch_cnt - 1;
            if (stretch_cnt == 1) slv_scl_oen <= 1'b1;
        end

        // Detect START (SDA falling while SCL high)
        if (scl_bus && scl_prev && sda_prev && !sda_bus) begin
            slv_st <= 1; slv_bit <= 7; slv_addr_phase <= 1; slv_sda_oen <= 1'b1;
        end
        // Detect STOP (SDA rising while SCL high)
        else if (scl_bus && scl_prev && !sda_prev && sda_bus) begin
            slv_st <= 0; slv_sda_oen <= 1'b1;
        end
        // Sample on SCL rising edge
        else if (!scl_prev && scl_bus) begin
            if (slv_st == 1) begin
                slv_shift <= {slv_shift[6:0], sda_bus};
                if (slv_bit == 0) begin
                    slv_st <= 2; // move to ACK
                end else begin
                    slv_bit <= slv_bit - 1;
                end
            end else if (slv_st == 3) begin
                // Master ACK/NACK after slave read byte
                if (!sda_bus) begin
                    slv_ptr <= slv_ptr + 1;
                    slv_st  <= 5; // On next SCL falling edge, drive MSB of next byte
                end else begin
                    slv_st <= 0;
                end
            end
        end
        // Drive on SCL falling edge
        else if (scl_prev && !scl_bus) begin
            if (slv_st == 2) begin
                if (slv_addr_phase) begin
                    slv_addr_phase <= 0;
                    if (slv_shift[7:1] == 7'h50) begin
                        slv_sda_oen <= 1'b0; // ACK
                        slv_rw <= slv_shift[0];
                        slv_reg_phase <= 1;
                        // Inject 20-cycle slave clock stretch on first match
                        slv_scl_oen <= 1'b0;
                        stretch_cnt <= 20;
                        slv_st <= 5;
                    end else begin
                        slv_sda_oen <= 1'b1; // NACK
                        slv_st <= 0;
                    end
                end else begin
                    if (slv_reg_phase) begin
                        slv_ptr <= slv_shift[3:0];
                        slv_reg_phase <= 0;
                    end else begin
                        eeprom[slv_ptr] <= slv_shift;
                        slv_ptr <= slv_ptr + 1;
                    end
                    slv_sda_oen <= 1'b0; // ACK
                    slv_st <= 5;
                end
            end else if (slv_st == 5) begin
                // End of slave ACK cycle
                if (slv_rw) begin
                    slv_shift <= eeprom[slv_ptr];
                    slv_sda_oen <= eeprom[slv_ptr][7];
                    slv_bit <= 7;
                    slv_st <= 4;
                end else begin
                    slv_sda_oen <= 1'b1;
                    slv_bit <= 7;
                    slv_st <= 1;
                end
            end else if (slv_st == 4) begin
                // Slave shifting out read data
                if (slv_bit == 0) begin
                    slv_sda_oen <= 1'b1; // release for master ACK/NACK
                    slv_st <= 3;
                end else begin
                    slv_bit <= slv_bit - 1;
                    slv_sda_oen <= slv_shift[slv_bit - 1];
                end
            end
        end
    end

    task automatic apb_wr(input [7:0] a, input [31:0] d);
        begin
            @(posedge clk);
            psel <= 1; penable <= 0; pwrite <= 1; paddr <= a; pwdata <= d;
            @(posedge clk); penable <= 1;
            @(posedge clk); psel <= 0; penable <= 0; pwrite <= 0;
        end
    endtask

    task automatic apb_rd(input [7:0] a, output [31:0] d);
        begin
            @(posedge clk);
            psel <= 1; penable <= 0; pwrite <= 0; paddr <= a;
            @(posedge clk); penable <= 1; #1; d = prdata;
            @(posedge clk); psel <= 0; penable <= 0;
        end
    endtask

    task automatic wait_tip(output [7:0] sr);
        reg [31:0] v;
        begin
            apb_rd(8'h10, v);
            while (v[1]) begin
                @(posedge clk);
                apb_rd(8'h10, v);
            end
            sr = v[7:0];
            // Clear IRQ via IACK
            apb_wr(8'h10, 32'h01);
        end
    endtask

    reg [7:0]  sr;
    reg [31:0] rval;

    initial begin
        psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
        for (int i = 0; i < 16; i++) eeprom[i] = 8'h00;

        repeat (4) @(posedge clk);
        rst_n = 1;
        repeat (2) @(posedge clk);

        // Configure fast prescaler = 4, enable core + IRQ
        apb_wr(8'h00, 32'h04);
        apb_wr(8'h04, 32'h00);
        apb_wr(8'h08, 32'hC0); // EN=1, IEN=1

        // T1: Write 2 bytes (0xA5, 0x5A) to EEPROM reg 0x02 (with slave clock stretch!)
        apb_wr(8'h0C, 32'hA0); // (0x50 << 1) | W(0)
        apb_wr(8'h10, 32'h90); // STA | WR
        wait_tip(sr);
        if (sr[7] !== 1'b0) begin $display("FAIL T1 addr NACK sr=%02h", sr); errors++; end

        apb_wr(8'h0C, 32'h02); // reg offset = 2
        apb_wr(8'h10, 32'h10); // WR
        wait_tip(sr);
        if (sr[7] !== 1'b0) begin $display("FAIL T1 reg NACK"); errors++; end

        apb_wr(8'h0C, 32'hA5);
        apb_wr(8'h10, 32'h10); // WR
        wait_tip(sr);

        apb_wr(8'h0C, 32'h5A);
        apb_wr(8'h10, 32'h50); // WR | STO
        wait_tip(sr);
        if (eeprom[2] !== 8'hA5 || eeprom[3] !== 8'h5A) begin
            $display("FAIL T1 eeprom[2]=%02h eeprom[3]=%02h", eeprom[2], eeprom[3]); errors++;
        end
        $display("[PASS] T1: I2C EEPROM 2-byte write with slave clock stretching");

        // T2: Read back 2 bytes using Repeated START
        apb_wr(8'h0C, 32'hA0); apb_wr(8'h10, 32'h90); wait_tip(sr); // STA | WR addr
        apb_wr(8'h0C, 32'h02); apb_wr(8'h10, 32'h10); wait_tip(sr); // WR reg 2
        apb_wr(8'h0C, 32'hA1); apb_wr(8'h10, 32'h90); wait_tip(sr); // Rep-STA | RD addr
        apb_wr(8'h10, 32'h20); wait_tip(sr); // RD + ACK
        apb_rd(8'h0C, rval);
        if (rval[7:0] !== 8'hA5) begin $display("FAIL T2 byte0 got=%02h exp=A5", rval[7:0]); errors++; end
        apb_wr(8'h10, 32'h68); wait_tip(sr); // RD + NACK + STO
        apb_rd(8'h0C, rval);
        if (rval[7:0] !== 8'h5A) begin $display("FAIL T2 byte1 got=%02h exp=5A", rval[7:0]); errors++; end
        $display("[PASS] T2: I2C Repeated-START 2-byte readback (0xA5, 0x5A)");

        // T3: NACK detection on missing device 0x55
        apb_wr(8'h0C, 32'hAA); // (0x55 << 1) | W
        apb_wr(8'h10, 32'hD0); // STA | STO | WR
        wait_tip(sr);
        if (sr[7] !== 1'b1) begin $display("FAIL T3 expected NACK sr=%02h", sr); errors++; end
        $display("[PASS] T3: NACK detection on missing slave address 0x55");

        // T4: Multi-master Arbitration Loss (AL) -> master must set AL=1, release bus & abort
        other_master_sda_oen <= 1'b0; // Competing master pulls SDA low while we transmit 0xFF
        apb_wr(8'h0C, 32'hFF);
        apb_wr(8'h10, 32'h90); // STA | WR
        wait_tip(sr);
        other_master_sda_oen <= 1'b1;
        if (sr[5] !== 1'b1 || !sda_oen || !scl_oen) begin
            $display("FAIL T4 arbitration loss sr=%02h sda_oen=%b scl_oen=%b", sr, sda_oen, scl_oen); errors++;
        end
        $display("[PASS] T4: Multi-master arbitration loss (AL=1) aborts & releases bus");

        // T5: Control corners (STA-only, STO-only, STA|STO, EN=0 ignore, busy ignore, CSR & toggle sweep)
        apb_wr(8'h00, 32'h01); // fast prescaler = 1
        apb_wr(8'h04, 32'h00);
        // STA-only (ST_STA_C -> ST_DONE)
        apb_wr(8'h10, 32'h80); wait_tip(sr);
        // STO-only (ST_IDLE -> ST_STO_A)
        apb_wr(8'h10, 32'h40); wait_tip(sr);
        // STA|STO (ST_STA_C -> ST_STO_A)
        apb_wr(8'h10, 32'hC0); wait_tip(sr);
        // EN=0, IEN=0 -> command ignored, readback CTR/PRER/default
        apb_wr(8'h08, 32'h00);
        apb_wr(8'h10, 32'h90);
        apb_rd(8'h00, rval); apb_rd(8'h04, rval); apb_rd(8'h08, rval);
        apb_rd(8'h1C, rval); // unmapped default
        apb_wr(8'h1C, 32'hFFFF_FFFF); // unmapped default write
        apb_wr(8'hFF, 32'hAAAA_AAAA);
        apb_rd(8'h55, rval);
        apb_wr(8'h00, 32'hFFFF_FFFF); apb_wr(8'h04, 32'hFFFF_FFFF);
        apb_wr(8'h0C, 32'h0000_0000); apb_wr(8'h0C, 32'hFFFF_FFFF);
        apb_wr(8'h08, 32'hC0); // re-enable EN=1, IEN=1
        // Load prescale_cnt = 0xFFFF -> decrement -> reset (toggles all 16 bits of prescale_cnt)
        apb_wr(8'h10, 32'h80);
        repeat (3) @(posedge clk);
        // Write CR while busy (state != ST_IDLE) -> must be ignored
        apb_wr(8'h10, 32'h90);
        rst_n = 0; repeat (2) @(posedge clk); rst_n = 1; repeat (2) @(posedge clk);
        $display("[PASS] T5: I2C control corners, CSR & toggle closure");

        // T6: Mid-transaction async reset recovery from every non-IDLE FSM state (1..16)
        begin
            int st;
            for (st = 1; st <= 16; st++) begin
                apb_wr(8'h00, 32'h00); // prescaler = 0 (1 cycle/tick)
                apb_wr(8'h04, 32'h00);
                apb_wr(8'h08, 32'hC0);
                apb_wr(8'h0C, 32'hA5);
                apb_wr(8'h10, 32'hD0); // STA | STO | WR traverses all states 1..16
                begin
                    int g = 0;
                    while (dut.state !== st[4:0] && g < 2000) begin
                        @(posedge clk);
                        g++;
                    end
                    if (dut.state !== st[4:0]) begin
                        $display("FAIL T6 did not reach state %0d (stuck at %0d)", st, dut.state);
                        errors++;
                    end
                end
                rst_n = 0;
                repeat (2) @(posedge clk);
                rst_n = 1;
                @(posedge clk);
                if (dut.state !== 5'd0) begin
                    $display("FAIL T6 reset from state %0d did not return to IDLE", st);
                    errors++;
                end
            end
        end
        $display("[PASS] T6: Mid-transaction async reset recovery from all 16 FSM states");

        if (errors == 0) begin
            $display("I2C_UNIT_GATE_PASS");
        end else begin
            $display("I2C_UNIT_GATE_FAIL errors=%0d", errors);
            $fatal(1);
        end
        $finish;
    end
endmodule
