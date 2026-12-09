// =============================================================================
// File Name: apb_efuse_ctrl.v
// Design:    APB3 OTP / eFuse Root-of-Trust Controller
// Description:
//   Pure-synthesizable One-Time-Programmable (OTP) fuse array controller for
//   commercial ASIC lifecycle management and hardware Root-of-Trust:
//   - Sticky bit-OR programming (0->1 irreversible, 1->0 forbidden).
//   - Lifecycle State (LCS): 2'b00=TEST, 2'b01=DEV, 2'b10=PROD, 2'b11=RMA.
//   - JTAG_LOCK_FUSE: dynamically locks JTAG AXI debug port in PROD state.
//   - SEC_KEY_LOCK: once set, blocks software APB reads of ROOT_KEY[127:0]
//     (returns 0) while hardware `hw_root_key` feeds apb_crypto_engine directly.
//   - PROG_LOCK: locks entire OTP array against further writes (returns PSLVERR).
//   - Stores 64-bit Chip UID, 32-bit Analog Trim, 128-bit Root Key, and
//     256-bit Secure Boot Public-Key SHA-256 Hash.
// =============================================================================

module apb_efuse_ctrl (
    input  wire         pclk,
    input  wire         presetn,
    input  wire         psel,
    input  wire         penable,
    input  wire         pwrite,
    input  wire [7:0]   paddr,
    input  wire [31:0]  pwdata,
    output reg  [31:0]  prdata,
    output wire         pready,
    output wire         pslverr,

    // Hardware Root-of-Trust Sideband Outputs (direct to JTAG / Crypto / Analog)
    output wire [1:0]   lcs_state,
    output wire         jtag_lock_active,
    output wire         sec_boot_en,
    output wire [127:0] hw_root_key,
    output wire [31:0]  analog_trim
);

    // =========================================================================
    // CSR Map (word-aligned offsets):
    //   0x00 CTRL_LOCK  : [1:0]=LCS, [2]=JTAG_LOCK_FUSE, [3]=SEC_BOOT_EN,
    //                     [4]=SEC_KEY_LOCK, [31]=PROG_LOCK
    //   0x04 CHIP_UID0  : Chip Unique ID [31:0]
    //   0x08 CHIP_UID1  : Chip Unique ID [63:32]
    //   0x0C TRIM_CFG   : Analog / PLL calibration trim [31:0]
    //   0x10..0x1C ROOT_KEY0..3 : 128-bit hardware root key (read-masked when SEC_KEY_LOCK=1)
    //   0x20..0x3C BOOT_HASH0..7: 256-bit Secure Boot SHA-256 public-key hash
    // =========================================================================
    reg [1:0]   fuse_lcs;
    reg         fuse_jtag_lock;
    reg         fuse_sec_boot_en;
    reg         fuse_sec_key_lock;
    reg         fuse_prog_lock;
    reg [63:0]  fuse_uid;
    reg [31:0]  fuse_trim;
    reg [127:0] fuse_root_key;
    reg [31:0]  fuse_boot_hash [0:7];

    reg         jtag_lock_active_r;

    wire apb_wr = psel && penable && pwrite;
    wire [1:0]  next_lcs       = (apb_wr && !fuse_prog_lock && paddr[7:2] == 6'h00) ? (fuse_lcs | pwdata[1:0]) : fuse_lcs;
    wire        next_jtag_lock = (apb_wr && !fuse_prog_lock && paddr[7:2] == 6'h00) ? (fuse_jtag_lock | pwdata[2]) : fuse_jtag_lock;

    assign pready           = 1'b1;
    assign pslverr          = apb_wr && fuse_prog_lock;
    assign lcs_state        = fuse_lcs;
    assign jtag_lock_active = jtag_lock_active_r; // Registered for glitch-free CDC into JTAG TCK domain
    assign sec_boot_en      = fuse_sec_boot_en;
    assign hw_root_key      = fuse_root_key;
    assign analog_trim      = fuse_trim;

    integer i;
    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            fuse_lcs          <= 2'b00;
            fuse_jtag_lock    <= 1'b0;
            jtag_lock_active_r<= 1'b0;
            fuse_sec_boot_en  <= 1'b0;
            fuse_sec_key_lock <= 1'b0;
            fuse_prog_lock    <= 1'b0;
            fuse_uid          <= 64'd0;
            fuse_trim         <= 32'd0;
            fuse_root_key     <= 128'd0;
            for (i = 0; i < 8; i = i + 1) begin
                fuse_boot_hash[i] <= 32'd0;
            end
        end else begin
            jtag_lock_active_r <= next_jtag_lock || (next_lcs == 2'b10);
            if (apb_wr && !fuse_prog_lock) begin
            // Sticky OTP bit-OR programming: bits can only transition 0 -> 1
            case (paddr[7:2])
                6'h00: begin
                    fuse_lcs          <= fuse_lcs          | pwdata[1:0];
                    fuse_jtag_lock    <= fuse_jtag_lock    | pwdata[2];
                    fuse_sec_boot_en  <= fuse_sec_boot_en  | pwdata[3];
                    fuse_sec_key_lock <= fuse_sec_key_lock | pwdata[4];
                    fuse_prog_lock    <= fuse_prog_lock    | pwdata[31];
                end
                6'h01: fuse_uid[31:0]        <= fuse_uid[31:0]        | pwdata;
                6'h02: fuse_uid[63:32]       <= fuse_uid[63:32]       | pwdata;
                6'h03: fuse_trim             <= fuse_trim             | pwdata;
                6'h04: if (!fuse_sec_key_lock) fuse_root_key[127:96] <= fuse_root_key[127:96] | pwdata;
                6'h05: if (!fuse_sec_key_lock) fuse_root_key[95:64]  <= fuse_root_key[95:64]  | pwdata;
                6'h06: if (!fuse_sec_key_lock) fuse_root_key[63:32]  <= fuse_root_key[63:32]  | pwdata;
                6'h07: if (!fuse_sec_key_lock) fuse_root_key[31:0]   <= fuse_root_key[31:0]   | pwdata;
                6'h08: fuse_boot_hash[0]     <= fuse_boot_hash[0]     | pwdata;
                6'h09: fuse_boot_hash[1]     <= fuse_boot_hash[1]     | pwdata;
                6'h0a: fuse_boot_hash[2]     <= fuse_boot_hash[2]     | pwdata;
                6'h0b: fuse_boot_hash[3]     <= fuse_boot_hash[3]     | pwdata;
                6'h0c: fuse_boot_hash[4]     <= fuse_boot_hash[4]     | pwdata;
                6'h0d: fuse_boot_hash[5]     <= fuse_boot_hash[5]     | pwdata;
                6'h0e: fuse_boot_hash[6]     <= fuse_boot_hash[6]     | pwdata;
                6'h0f: fuse_boot_hash[7]     <= fuse_boot_hash[7]     | pwdata;
                default: ;
            endcase
            end
        end
    end

    always @(*) begin
        case (paddr[7:2])
            6'h00: prdata = {fuse_prog_lock, 26'd0, fuse_sec_key_lock, fuse_sec_boot_en, fuse_jtag_lock, fuse_lcs};
            6'h01: prdata = fuse_uid[31:0];
            6'h02: prdata = fuse_uid[63:32];
            6'h03: prdata = fuse_trim;
            6'h04: prdata = fuse_sec_key_lock ? 32'd0 : fuse_root_key[127:96];
            6'h05: prdata = fuse_sec_key_lock ? 32'd0 : fuse_root_key[95:64];
            6'h06: prdata = fuse_sec_key_lock ? 32'd0 : fuse_root_key[63:32];
            6'h07: prdata = fuse_sec_key_lock ? 32'd0 : fuse_root_key[31:0];
            6'h08: prdata = fuse_boot_hash[0];
            6'h09: prdata = fuse_boot_hash[1];
            6'h0a: prdata = fuse_boot_hash[2];
            6'h0b: prdata = fuse_boot_hash[3];
            6'h0c: prdata = fuse_boot_hash[4];
            6'h0d: prdata = fuse_boot_hash[5];
            6'h0e: prdata = fuse_boot_hash[6];
            6'h0f: prdata = fuse_boot_hash[7];
            default: prdata = 32'd0;
        endcase
    end

endmodule
