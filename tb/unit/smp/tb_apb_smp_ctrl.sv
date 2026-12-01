`timescale 1ns/1ps

// =============================================================================
// File Name: tb_apb_smp_ctrl.sv
// Description:
//   Verification gate for apb_smp_ctrl.v (P2 SMP System):
//     1. Reset defaults (IRQ affinity all Core 0, Core 1 held, IPIs clear)
//     2. Spin-table boot protocol: Core 0 writes boot_addr/arg + release -> Core 1 acks online
//     3. Bidirectional 8-channel IPI ping-pong & W1S/W1C semantics + mailbox payloads
//     4. Peripheral IRQ affinity routing between Core 0 and Core 1 (including dual-target)
//     5. Core 1 soft reset pulse
// =============================================================================

module tb_apb_smp_ctrl;
    reg         clk = 1'b0;
    always #5 clk = ~clk;
    reg         rst_n = 1'b0;

    reg         psel, penable, pwrite;
    reg  [11:0] paddr;
    reg  [31:0] pwdata;
    wire [31:0] prdata;
    wire        pready, pslverr;

    reg  [31:0] ext_irq_src;
    wire [31:0] irq_out_c0, irq_out_c1;
    wire        ipi_irq_c0, ipi_irq_c1;
    wire [31:0] core1_boot_addr, core1_boot_arg;
    wire        core1_release, core1_soft_reset;

    apb_smp_ctrl dut (
        .clk              (clk),
        .rst_n            (rst_n),
        .psel             (psel),
        .penable          (penable),
        .pwrite           (pwrite),
        .paddr            (paddr),
        .pwdata           (pwdata),
        .prdata           (prdata),
        .pready           (pready),
        .pslverr          (pslverr),
        .ext_irq_src      (ext_irq_src),
        .irq_out_c0       (irq_out_c0),
        .irq_out_c1       (irq_out_c1),
        .ipi_irq_c0       (ipi_irq_c0),
        .ipi_irq_c1       (ipi_irq_c1),
        .core1_boot_addr  (core1_boot_addr),
        .core1_boot_arg   (core1_boot_arg),
        .core1_release    (core1_release),
        .core1_soft_reset (core1_soft_reset)
    );

    integer errors = 0;

    task automatic apb_write(input [11:0] addr, input [31:0] data);
        begin
            @(posedge clk);
            psel <= 1'b1; penable <= 1'b0; pwrite <= 1'b1; paddr <= addr; pwdata <= data;
            @(posedge clk);
            penable <= 1'b1;
            @(posedge clk);
            psel <= 1'b0; penable <= 1'b0; pwrite <= 1'b0;
        end
    endtask

    task automatic apb_read(input [11:0] addr, output [31:0] data);
        begin
            @(posedge clk);
            psel <= 1'b1; penable <= 1'b0; pwrite <= 1'b0; paddr <= addr;
            @(posedge clk);
            penable <= 1'b1;
            #1;
            data = prdata;
            @(posedge clk);
            psel <= 1'b0; penable <= 1'b0;
        end
    endtask

    reg [31:0] rval;

    initial begin
        psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
        ext_irq_src = 32'd0;
        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        // 1. Reset defaults
        if (core1_release !== 1'b0 || ipi_irq_c0 !== 1'b0 || ipi_irq_c1 !== 1'b0) begin
            $display("FAIL T1 reset defaults"); errors++;
        end
        ext_irq_src = 32'h0000_0005; #1;
        if (irq_out_c0 !== 32'h0000_0005 || irq_out_c1 !== 32'h0000_0000) begin
            $display("FAIL T1 default affinity"); errors++;
        end
        $display("[PASS] T1: Reset defaults & default Core0 IRQ affinity");

        // 2. Spin-table boot handoff
        apb_write(12'h000, 32'h8010_0000);
        apb_write(12'h004, 32'h80FF_F000);
        apb_write(12'h008, 32'h0000_0001); // release Core 1
        #1;
        if (core1_boot_addr !== 32'h8010_0000 || core1_boot_arg !== 32'h80FF_F000 || !core1_release) begin
            $display("FAIL T2 spin-table boot outputs"); errors++;
        end
        // Core 1 signals online_ack
        apb_write(12'h008, 32'h0001_0001);
        apb_read(12'h008, rval);
        if (rval !== 32'h0001_0001) begin $display("FAIL T2 online_ack got=%08h", rval); errors++; end
        $display("[PASS] T2: Spin-table boot entry/arg/release & online ack");

        // 3. Bidirectional IPI ping-pong & mailboxes
        apb_write(12'h030, 32'hCAFE_0101); // C0 -> C1 mailbox
        apb_write(12'h020, 32'h0000_0003); // set IPI bits 0,1 to Core 1
        #1;
        if (!ipi_irq_c1) begin $display("FAIL T3 ipi_irq_c1 not asserted"); errors++; end
        apb_read(12'h028, rval);
        if (rval !== 32'h0000_0003) begin $display("FAIL T3 ipi_c1_status=%08h", rval); errors++; end
        apb_write(12'h024, 32'h0000_0001); // clear bit 0 only -> bit 1 still pending
        #1;
        if (!ipi_irq_c1) begin $display("FAIL T3 ipi_irq_c1 cleared prematurely"); errors++; end
        apb_write(12'h024, 32'h0000_0002); // clear bit 1 -> deassert
        #1;
        if (ipi_irq_c1) begin $display("FAIL T3 ipi_irq_c1 stuck high"); errors++; end

        // Core 1 -> Core 0 reply
        apb_write(12'h034, 32'hBEEF_0202);
        apb_write(12'h010, 32'h0000_0080);
        #1;
        if (!ipi_irq_c0) begin $display("FAIL T3 ipi_irq_c0 not asserted"); errors++; end
        apb_read(12'h034, rval);
        if (rval !== 32'hBEEF_0202) begin $display("FAIL T3 mbox_c1_to_c0=%08h", rval); errors++; end
        apb_write(12'h014, 32'h0000_0080);
        #1;
        if (ipi_irq_c0) begin $display("FAIL T3 ipi_irq_c0 stuck high"); errors++; end
        $display("[PASS] T3: Bidirectional 8-channel IPI W1S/W1C & mailboxes");

        // 4. Peripheral IRQ affinity steering (e.g., Ethernet IRQ bit 4 -> Core 1, UART bit 0 -> Core 0)
        apb_write(12'h040, 32'h0000_0001); // Core 0 gets bit 0
        apb_write(12'h044, 32'h0000_0010); // Core 1 gets bit 4
        ext_irq_src = 32'h0000_0011; #1;
        if (irq_out_c0 !== 32'h0000_0001 || irq_out_c1 !== 32'h0000_0010) begin
            $display("FAIL T4 affinity steering c0=%08h c1=%08h", irq_out_c0, irq_out_c1); errors++;
        end
        $display("[PASS] T4: Peripheral IRQ affinity steering to Core 0 / Core 1");

        // 5. Core 1 soft reset control
        apb_write(12'h008, 32'h0000_0002);
        #1;
        if (!core1_soft_reset || core1_release) begin $display("FAIL T5 soft reset"); errors++; end
        $display("[PASS] T5: Core 1 soft reset control");

        // 6. Full CSR & toggle closure sweep (all RW/RO/unmapped offsets + 0/F/A/5 walking)
        begin
            reg [31:0] pats [0:3];
            int pi;
            pats[0] = 32'h0000_0000;
            pats[1] = 32'hFFFF_FFFF;
            pats[2] = 32'hAAAA_AAAA;
            pats[3] = 32'h5555_5555;
            for (pi = 0; pi < 4; pi++) begin
                apb_write(12'h000, pats[pi]); apb_read(12'h000, rval);
                if (rval !== pats[pi]) begin $display("FAIL T6 boot_addr"); errors++; end
                apb_write(12'h004, pats[pi]); apb_read(12'h004, rval);
                if (rval !== pats[pi]) begin $display("FAIL T6 boot_arg"); errors++; end
                apb_write(12'h030, pats[pi]); apb_read(12'h030, rval);
                if (rval !== pats[pi]) begin $display("FAIL T6 mbox01"); errors++; end
                apb_write(12'h034, pats[pi]); apb_read(12'h034, rval);
                if (rval !== pats[pi]) begin $display("FAIL T6 mbox10"); errors++; end
                apb_write(12'h040, pats[pi]); apb_read(12'h040, rval);
                if (rval !== pats[pi]) begin $display("FAIL T6 aff0"); errors++; end
                apb_write(12'h044, pats[pi]); apb_read(12'h044, rval);
                if (rval !== pats[pi]) begin $display("FAIL T6 aff1"); errors++; end
                ext_irq_src = pats[pi]; #1;
                apb_read(12'h048, rval);
                apb_read(12'h04C, rval);
                apb_write(12'h010, pats[pi]); apb_read(12'h018, rval);
                apb_write(12'h014, pats[pi]); apb_read(12'h018, rval);
                apb_write(12'h020, pats[pi]); apb_read(12'h028, rval);
                apb_write(12'h024, pats[pi]); apb_read(12'h028, rval);
            end
            // Unmapped default write & read + toggle paddr[11:0] all bits
            apb_write(12'hFFF, 32'hDEAD_BEEF);
            apb_read (12'hFFF, rval);
            if (rval !== 32'd0) begin $display("FAIL T6 default read got=%08h", rval); errors++; end
            apb_write(12'h555, 32'h1234_5678);
            apb_read (12'hAAA, rval);
            apb_read (12'h000, rval);
        end
        $display("[PASS] T6: Full CSR, default-decode & toggle closure sweep");

        if (errors == 0) begin
            $display("SMP_BOOT_GATE_PASS");
        end else begin
            $display("SMP_BOOT_GATE_FAIL errors=%0d", errors);
            $fatal(1);
        end
        $finish;
    end
endmodule
