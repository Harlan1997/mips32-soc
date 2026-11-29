// =============================================================================
// File Name: apb_smp_ctrl.v
// Design:    Dual-Core SMP Control, Spin-Table Boot, IPI Mailbox & IRQ Affinity
// Description:
//   Pure-synthesizable APB slave providing Linux plat_smp_ops hardware support:
//     - Core 1 spin-table boot entry address, boot argument, release & reset
//     - Bidirectional 8-channel IPI (Set/Clear/Status) for Core 0 and Core 1
//     - Bidirectional 32-bit inter-core mailboxes
//     - 32-source peripheral IRQ affinity router (routes sources to Core 0/1)
//
// Register Map (Byte Offsets):
//   0x000 CORE1_BOOT_ADDR   RW   32-bit entry PC for Core 1
//   0x004 CORE1_BOOT_ARG    RW   32-bit boot arg / stack pointer for Core 1
//   0x008 CORE1_BOOT_CTRL   RW   [0]=release, [1]=soft_reset, [16]=online_ack
//   0x010 IPI_C0_SET        W1S  [7:0] set Core 0 IPI pending bits
//   0x014 IPI_C0_CLR        W1C  [7:0] clear Core 0 IPI pending bits
//   0x018 IPI_C0_STATUS     RO   [7:0] Core 0 IPI pending bitmap
//   0x020 IPI_C1_SET        W1S  [7:0] set Core 1 IPI pending bits
//   0x024 IPI_C1_CLR        W1C  [7:0] clear Core 1 IPI pending bits
//   0x028 IPI_C1_STATUS     RO   [7:0] Core 1 IPI pending bitmap
//   0x030 MBOX_C0_TO_C1     RW   32-bit payload Core 0 -> Core 1
//   0x034 MBOX_C1_TO_C0     RW   32-bit payload Core 1 -> Core 0
//   0x040 IRQ_AFFINITY_C0   RW   32-bit IRQ mask routed to Core 0 (default all 1)
//   0x044 IRQ_AFFINITY_C1   RW   32-bit IRQ mask routed to Core 1 (default all 0)
//   0x048 IRQ_ROUTED_C0     RO   ext_irq_src & IRQ_AFFINITY_C0
//   0x04C IRQ_ROUTED_C1     RO   ext_irq_src & IRQ_AFFINITY_C1
// =============================================================================

module apb_smp_ctrl #(
    parameter integer NUM_IRQ_SRC = 32
) (
    input  wire                   clk,
    input  wire                   rst_n,

    // APB3/4 Slave Interface
    input  wire                   psel,
    input  wire                   penable,
    input  wire                   pwrite,
    input  wire [11:0]            paddr,
    input  wire [31:0]            pwdata,
    output reg  [31:0]            prdata,
    output wire                   pready,
    output wire                   pslverr,

    // Peripheral IRQ input bus -> per-core routed IRQ outputs
    input  wire [NUM_IRQ_SRC-1:0] ext_irq_src,
    output wire [NUM_IRQ_SRC-1:0] irq_out_c0,
    output wire [NUM_IRQ_SRC-1:0] irq_out_c1,

    // Per-core IPI interrupt outputs
    output wire                   ipi_irq_c0,
    output wire                   ipi_irq_c1,

    // Core 1 Boot / Reset control outputs
    output reg  [31:0]            core1_boot_addr,
    output reg  [31:0]            core1_boot_arg,
    output reg                    core1_release,
    output reg                    core1_soft_reset
);

    assign pready  = 1'b1;
    assign pslverr = 1'b0;

    wire apb_wr = psel && penable && pwrite;

    reg                   core1_online_ack;
    reg [7:0]             ipi_c0_pend;
    reg [7:0]             ipi_c1_pend;
    reg [31:0]            mbox_c0_to_c1;
    reg [31:0]            mbox_c1_to_c0;
    reg [NUM_IRQ_SRC-1:0] irq_aff_c0;
    reg [NUM_IRQ_SRC-1:0] irq_aff_c1;

    assign ipi_irq_c0 = |ipi_c0_pend;
    assign ipi_irq_c1 = |ipi_c1_pend;
    assign irq_out_c0 = ext_irq_src & irq_aff_c0;
    assign irq_out_c1 = ext_irq_src & irq_aff_c1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            core1_boot_addr  <= 32'hBFC0_0000;
            core1_boot_arg   <= 32'd0;
            core1_release    <= 1'b0;
            core1_soft_reset <= 1'b0;
            core1_online_ack <= 1'b0;
            ipi_c0_pend      <= 8'd0;
            ipi_c1_pend      <= 8'd0;
            mbox_c0_to_c1    <= 32'd0;
            mbox_c1_to_c0    <= 32'd0;
            irq_aff_c0       <= {NUM_IRQ_SRC{1'b1}};
            irq_aff_c1       <= {NUM_IRQ_SRC{1'b0}};
        end else if (apb_wr) begin
            case (paddr[7:2])
                6'h00: core1_boot_addr <= pwdata;
                6'h01: core1_boot_arg  <= pwdata;
                6'h02: begin
                    core1_release    <= pwdata[0];
                    core1_soft_reset <= pwdata[1];
                    core1_online_ack <= pwdata[16];
                end
                6'h04: ipi_c0_pend     <= ipi_c0_pend | pwdata[7:0];
                6'h05: ipi_c0_pend     <= ipi_c0_pend & ~pwdata[7:0];
                6'h08: ipi_c1_pend     <= ipi_c1_pend | pwdata[7:0];
                6'h09: ipi_c1_pend     <= ipi_c1_pend & ~pwdata[7:0];
                6'h0C: mbox_c0_to_c1   <= pwdata;
                6'h0D: mbox_c1_to_c0   <= pwdata;
                6'h10: irq_aff_c0      <= pwdata[NUM_IRQ_SRC-1:0];
                6'h11: irq_aff_c1      <= pwdata[NUM_IRQ_SRC-1:0];
                default: ;
            endcase
        end
    end

    always @(*) begin
        case (paddr[7:2])
            6'h00:   prdata = core1_boot_addr;
            6'h01:   prdata = core1_boot_arg;
            6'h02:   prdata = {15'd0, core1_online_ack, 14'd0, core1_soft_reset, core1_release};
            6'h06:   prdata = {24'd0, ipi_c0_pend};
            6'h0A:   prdata = {24'd0, ipi_c1_pend};
            6'h0C:   prdata = mbox_c0_to_c1;
            6'h0D:   prdata = mbox_c1_to_c0;
            6'h10:   prdata = irq_aff_c0;
            6'h11:   prdata = irq_aff_c1;
            6'h12:   prdata = irq_out_c0;
            6'h13:   prdata = irq_out_c1;
            default: prdata = 32'd0;
        endcase
    end

endmodule
