// Vendor-neutral APB view of the CPU performance counters (Core 0 + Core 1).
// The counters are owned by the CPUs and are intentionally read-only here.
// APB offsets:
//   0x00..0x14: Core 0 cycle, retire, I-miss, D-miss, branch-mispredict, MDU-stall
//   0x18:       VERSION (0x5043_0002)
//   0x20..0x34: Core 1 cycle, retire, I-miss, D-miss, branch-mispredict, MDU-stall
module apb_perf_counters (
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [7:0]  paddr,
    output reg  [31:0] prdata,
    output wire        pready,
    output wire        pslverr,
    input  wire [31:0] cycle_count,
    input  wire [31:0] retire_count,
    input  wire [31:0] icache_miss_count,
    input  wire [31:0] dcache_miss_count,
    input  wire [31:0] branch_mispredict_count,
    input  wire [31:0] mdu_stall_count,
    input  wire [31:0] c1_cycle_count,
    input  wire [31:0] c1_retire_count,
    input  wire [31:0] c1_icache_miss_count,
    input  wire [31:0] c1_dcache_miss_count,
    input  wire [31:0] c1_branch_mispredict_count,
    input  wire [31:0] c1_mdu_stall_count
);
    localparam [31:0] VERSION = 32'h5043_0001;
    wire rd = psel & penable & ~pwrite;

    assign pready  = 1'b1;
    assign pslverr = 1'b0;

    always @(*) begin
        prdata = 32'd0;
        if (rd) begin
            case (paddr[5:2])
                4'h0: prdata = cycle_count;
                4'h1: prdata = retire_count;
                4'h2: prdata = icache_miss_count;
                4'h3: prdata = dcache_miss_count;
                4'h4: prdata = branch_mispredict_count;
                4'h5: prdata = mdu_stall_count;
                4'h6: prdata = VERSION;
                4'h8: prdata = c1_cycle_count;
                4'h9: prdata = c1_retire_count;
                4'hA: prdata = c1_icache_miss_count;
                4'hB: prdata = c1_dcache_miss_count;
                4'hC: prdata = c1_branch_mispredict_count;
                4'hD: prdata = c1_mdu_stall_count;
                default: prdata = 32'd0;
            endcase
        end
    end
endmodule
