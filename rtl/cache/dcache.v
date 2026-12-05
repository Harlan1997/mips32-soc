// =============================================================================
// File Name: dcache.v
// Design:    L1 Data Cache
// Author:    Antigravity
// Description:
//   8KB 4-way set-associative D-Cache.
//   Line size: 32 bytes (8 words). 64 sets.
//   Write-back, write-allocate. Tree pseudo-LRU (PLRU) replacement.
//   AXI4 Master interface. Single-outstanding blocking miss handling.
//   VIPT non-aliasing: index [10:5] lies within the 4KB page offset.
// =============================================================================

module dcache #(
    // Product mips_core disables the prototype physical-address alias check;
    // standalone block tests retain it by default.
    parameter ENABLE_LEGACY_ADDR_HEURISTIC = 1'b1,
    parameter ENABLE_COHERENCY = 1'b0,
    parameter ENABLE_SCU_MESI  = 1'b0
) (
    input  wire        clk,
    input  wire        rst_n,

    // CPU Data Memory Interface
    input  wire        cpu_req,
    input  wire        cpu_we,
    input  wire [31:0] cpu_addr,
    input  wire [31:0] cpu_wdata,
    input  wire [3:0]  cpu_be,
    input  wire        cpu_uncacheable,
    input  wire        cpu_atomic,
    output reg  [31:0] cpu_rdata,
    output wire        cpu_addr_ok,
    output wire        cpu_data_ok,
    output wire        cpu_bus_error,
    // Cached refill/writeback failures are distinguished from uncached AXI
    // response errors. The CPU maps this sideband to MIPS CacheErr (30).
    output wire        cpu_cache_error,

    // Simulation-only parity fault injection. Production instances may leave
    // these ports unconnected; only an explicit 1 enables injection.
    input  wire        sim_parity_inject_valid,
    input  wire        sim_parity_inject_tag,
    input  wire        sim_parity_inject_data,
    input  wire [1:0]  sim_parity_inject_way,
    input  wire [5:0]  sim_parity_inject_index,

    // MIPS CACHE maintenance interface. The request is held by the MEM
    // stage until cache_op_done is observed; no CPU data request is issued
    // for a maintenance operation.
    input  wire        cache_op_valid,
    input  wire [4:0]  cache_op,
    input  wire [31:0] cache_op_addr,
    output wire        cache_op_ready,
    output wire        cache_op_done,
    output wire        cache_op_error,
    input  wire [31:0] cache_tag_wdata,
    output wire [31:0] cache_tag_rdata,

    // AXI4 Master Interface
    // AW Channel
    output wire [3:0]  awid,
    output reg  [31:0] awaddr,
    output wire [7:0]  awlen,
    output wire [2:0]  awsize,
    output wire [1:0]  awburst,
    output wire [1:0]  awlock,
    output wire [3:0]  awcache,
    output wire [2:0]  awprot,
    output reg         awvalid,
    input  wire        awready,
    // W Channel
    output reg  [31:0] wdata,
    output reg  [3:0]  wstrb,
    output reg         wlast,
    output reg         wvalid,
    input  wire        wready,
    // B Channel
    input  wire [3:0]  bid,
    input  wire [1:0]  bresp,
    input  wire        bvalid,
    output reg         bready,
    // AR Channel
    output wire [3:0]  arid,
    output reg  [31:0] araddr,
    output wire [7:0]  arlen,
    output wire [2:0]  arsize,
    output wire [1:0]  arburst,
    output wire [1:0]  arlock,
    output wire [3:0]  arcache,
    output wire [2:0]  arprot,
    output reg         arvalid,
    input  wire        arready,
    // R Channel
    input  wire [3:0]  rid,
    input  wire [31:0] rdata,
    input  wire [1:0]  rresp,
    input  wire        rlast,
    input  wire        rvalid,
    output reg         rready,

    // Minimal dual-core write-invalidate contract. In legacy coherency mode
    // (ENABLE_COHERENCY=1, ENABLE_SCU_MESI=0) stores bypass this cache;
    // in MESI mode (ENABLE_SCU_MESI=1) cached stores are write-back via SCU.
    output wire        coh_store_valid,
    output wire [31:0] coh_store_addr,
    input  wire        coh_snoop_valid,
    input  wire [31:0] coh_snoop_addr,

    // SCU MESI Coherency Port (active when ENABLE_SCU_MESI=1)
    output reg          scu_req_valid,
    input  wire         scu_req_ready,
    output reg  [1:0]   scu_req_cmd,
    output reg  [26:0]  scu_req_addr,
    output reg  [255:0] scu_req_wdata,
    input  wire         scu_resp_valid,
    input  wire [1:0]   scu_resp_state,
    input  wire         scu_resp_from_peer,
    input  wire [255:0] scu_resp_data,
    input  wire         scu_snp_valid,
    input  wire [1:0]   scu_snp_cmd,
    input  wire [26:0]  scu_snp_addr,
    output reg          scu_snp_resp_valid,
    output reg          scu_snp_resp_hit,
    output reg          scu_snp_resp_dirty,
    output reg  [255:0] scu_snp_resp_data
);

    wire uncacheable;

    // Fixed AXI configuration for cache line (8 words)
    assign awid    = 4'd0;
    assign awlen   = cache_op_valid ? 8'd7 : (uncacheable ? 8'd0 : 8'd7);
    assign awsize  = 3'b010; // 4 bytes
    assign awburst = 2'b01;  // INCR
    assign awlock  = 2'd0;
    assign awcache = cache_op_valid ? 4'b0010 : (uncacheable ? 4'b0000 : 4'b0010);
    assign awprot  = 3'b000;

    assign arid    = 4'd0;
    assign arlen   = uncacheable ? 8'd0 : 8'd7;
    assign arsize  = 3'b010; // 4 bytes
    assign arburst = 2'b01;  // INCR
    assign arlock  = 2'd0;
    assign arcache = uncacheable ? 4'b0000 : 4'b0010;
    assign arprot  = 3'b000;

    // Cache parameters
    // 8KB, 4 ways => 2KB per way. 32B/line => 64 lines (sets) per way.
    // Offset: [4:0] (5 bits)   Index: [10:5] (6 bits)   Tag: [31:11] (21 bits)
    localparam WAYS     = 4;
    localparam SETS     = 64;
    localparam TAG_BITS = 21;

    // State Machine
    localparam IDLE           = 4'd0;
    localparam COMPARE        = 4'd1;
    localparam WRITEBACK_REQ  = 4'd2;
    localparam WRITEBACK_DATA = 4'd3;
    localparam WRITEBACK_RESP = 4'd4;
    localparam REFILL_REQ     = 4'd5;
    localparam REFILL_DATA    = 4'd6;
    localparam WRITE_MERGE    = 4'd7;
    localparam UC_REQ         = 4'd8;
    localparam UC_WDATA       = 4'd9;
    localparam UC_WRESP       = 4'd10;
    localparam UC_RDATA       = 4'd11;
    localparam ERROR_RESP     = 5'd12;
    localparam CACHE_LOOKUP   = 5'd13;
    localparam CACHE_WB_REQ   = 5'd14;
    localparam CACHE_WB_DATA  = 5'd15;
    localparam CACHE_WB_RESP  = 5'd16;
    localparam CACHE_DONE     = 5'd17;
    localparam SCU_WB_REQ     = 5'd18;
    localparam SCU_WB_WAIT    = 5'd19;
    localparam SCU_MISS_REQ   = 5'd20;
    localparam SCU_MISS_WAIT  = 5'd21;
    localparam SCU_UPGRADE_REQ  = 5'd22;
    localparam SCU_UPGRADE_WAIT = 5'd23;
    localparam UC_COH_RD        = 5'd24;
    localparam UC_COH_MERGE     = 5'd25;

    localparam [1:0] MESI_I = 2'b00;
    localparam [1:0] MESI_S = 2'b01;
    localparam [1:0] MESI_E = 2'b10;
    localparam [1:0] MESI_M = 2'b11;

    localparam [1:0] CMD_READ_SHARED  = 2'b00;
    localparam [1:0] CMD_READ_UNIQUE  = 2'b01;
    localparam [1:0] CMD_CLEAN_UNIQUE = 2'b10;
    localparam [1:0] CMD_WRITEBACK    = 2'b11;

    localparam [1:0] SNP_READ_SHARED  = 2'b00;

    reg [4:0] state, next_state;

    reg [31:0] maint_addr;
    reg [4:0]  maint_op;
    reg [1:0]  maint_way;
    reg [1:0]  maint_target_way_lat;
    reg        coh_refill_snoop_pending;
    reg        coh_snoop_block;
    reg        scu_snp_block;
    reg        scu_snp_rd_pending;
    reg [1:0]  scu_snp_way_lat;
    reg        scu_snp_dirty_lat;
    reg [1:0]  scu_grant_state;
    reg [1:0]  victim_way_lat;
    reg [1:0]  upgrade_way;
    reg [255:0] upgrade_line_buf;
    reg        upgrade_became_rfo;
    reg        scu_wb_cancelled;
    reg        sc_aborted;
    reg        req_buf_atomic;
    reg [31:0] maint_tag_wdata;
    reg [255:0] maint_line;
    reg         maint_error;
    reg         maint_clear_valid;
    reg         maint_clear_dirty;

    // CPU request buffer
    reg        req_buf_valid;
    reg        req_buf_we;
    reg [31:0] req_buf_addr;
    reg [31:0] req_buf_wdata;
    reg [3:0]  req_buf_be;
    reg        req_buf_uncacheable;

    wire [31:0] lookup_addr  = (state == CACHE_LOOKUP || state == CACHE_WB_REQ ||
                                state == CACHE_WB_DATA || state == CACHE_WB_RESP ||
                                state == CACHE_DONE) ? maint_addr :
                               (req_buf_valid ? req_buf_addr : cpu_addr);
    wire [5:0]  lookup_index = lookup_addr[10:5];
    wire [20:0] lookup_tag   = lookup_addr[31:11];
    wire [2:0]  lookup_word  = lookup_addr[4:2];

    // Product-mode kseg1 accesses are translated before reaching this cache,
    // so the physical address alone cannot identify them as uncached. Preserve
    // the MMU attribute with the buffered request while retaining legacy APB
    // and SRAM-alias decoding for the prototype configuration.
    // In the prototype, untranslated physical 0x4xxx/0xAxxx accesses are
    // legacy uncached aliases. Product MMU mode must honor the translated
    // EntryLo C attribute instead: a cacheable kseg2 mapping may legitimately
    // target physical APB/alias-looking addresses.
    wire force_wt_store = ENABLE_COHERENCY && !ENABLE_SCU_MESI;
    wire legacy_addr_uncacheable = ENABLE_LEGACY_ADDR_HEURISTIC;
    wire legacy_cpu_uncacheable = legacy_addr_uncacheable &&
                                  (cpu_addr[31:28] == 4'h4 || cpu_addr[31:28] == 4'hA);
    wire legacy_req_uncacheable = legacy_addr_uncacheable &&
                                  (req_buf_addr[31:28] == 4'h4 || req_buf_addr[31:28] == 4'hA);
    assign uncacheable = req_buf_valid ? (req_buf_uncacheable || legacy_req_uncacheable ||
                                          (force_wt_store && req_buf_we))
                                       : (cpu_uncacheable || legacy_cpu_uncacheable ||
                                          (force_wt_store && cpu_we));

    // Coherency tags are physical. Prototype SRAM accesses may arrive through
    // the A000xxxx alias, so normalize that alias before broadcasting or
    // comparing a peer store against a cached physical line.
    function [31:0] normalize_coh_addr;
        input [31:0] addr;
        begin
            normalize_coh_addr = ((addr[31:28] == 4'hA) &&
                                  (addr[27:16] == 12'd0)) ?
                                 {16'd0, addr[15:0]} : addr;
        end
    endfunction

    function [255:0] merge_coh_word;
        input [255:0] line;
        input [31:0]  wdata;
        input [3:0]   be;
        input [2:0]   word;
        reg [31:0] old_word;
        reg [31:0] new_word;
        begin
            old_word = line[word*32 +: 32];
            new_word[7:0]   = be[0] ? wdata[7:0]   : old_word[7:0];
            new_word[15:8]  = be[1] ? wdata[15:8]  : old_word[15:8];
            new_word[23:16] = be[2] ? wdata[23:16] : old_word[23:16];
            new_word[31:24] = be[3] ? wdata[31:24] : old_word[31:24];
            merge_coh_word = line;
            merge_coh_word[word*32 +: 32] = new_word;
        end
    endfunction
    wire [31:0] coh_snoop_addr_norm = normalize_coh_addr(coh_snoop_addr);

    // SRAM arrays (4-way). tag entry = {valid[22], dirty[21], tag[20:0]}
    reg [TAG_BITS+1:0] tag_ram  [0:WAYS-1][0:SETS-1];
    reg                shared_ram [0:WAYS-1][0:SETS-1];
    reg                tag_parity_ram [0:WAYS-1][0:SETS-1];
    reg                data_parity_ram [0:WAYS-1][0:SETS-1];
    reg [2:0]          plru_ram [0:SETS-1];   // tree-PLRU: b0=top, b1=left, b2=right

    // Combinational SCU peer snoop tag lookup
    wire [5:0]          scu_snp_index = scu_snp_addr[5:0];
    wire [TAG_BITS-1:0] scu_snp_tag   = scu_snp_addr[26:6];
    wire [WAYS-1:0]     scu_snp_way_hit;
    assign scu_snp_way_hit[0] = tag_ram[0][scu_snp_index][TAG_BITS+1] && (tag_ram[0][scu_snp_index][TAG_BITS-1:0] == scu_snp_tag);
    assign scu_snp_way_hit[1] = tag_ram[1][scu_snp_index][TAG_BITS+1] && (tag_ram[1][scu_snp_index][TAG_BITS-1:0] == scu_snp_tag);
    assign scu_snp_way_hit[2] = tag_ram[2][scu_snp_index][TAG_BITS+1] && (tag_ram[2][scu_snp_index][TAG_BITS-1:0] == scu_snp_tag);
    assign scu_snp_way_hit[3] = tag_ram[3][scu_snp_index][TAG_BITS+1] && (tag_ram[3][scu_snp_index][TAG_BITS-1:0] == scu_snp_tag);
    wire                scu_snp_any_hit = |scu_snp_way_hit;
    reg  [1:0]          scu_snp_hit_way;
    always @(*) begin
        if      (scu_snp_way_hit[0]) scu_snp_hit_way = 2'd0;
        else if (scu_snp_way_hit[1]) scu_snp_hit_way = 2'd1;
        else if (scu_snp_way_hit[2]) scu_snp_hit_way = 2'd2;
        else                         scu_snp_hit_way = 2'd3;
    end
    wire                dcache_line_commit = (state == UC_COH_MERGE) ||
                                             (state == WRITE_MERGE) ||
                                             ((state == SCU_UPGRADE_WAIT) && scu_resp_valid);
    wire                scu_snp_active     = ENABLE_SCU_MESI && scu_snp_valid && !dcache_line_commit;
    wire                _unused_scu_fp = scu_resp_from_peer;

`ifdef DCACHE_ARRAY_TRACE
    // Diagnostic-only array write attribution.  The trace is deliberately
    // inside the cache so registered SRAM read snapshots cannot hide which
    // RTL branch changed a line.  kind: 1=maintenance tag, 2=maintenance
    // invalidate, 3=uncached coherency merge, 4=COMPARE hit store,
    // 5=WRITE_MERGE refill install, 6=error invalidate.
    integer array_trace_enable;
    integer array_trace_limit;
    integer array_trace_count;
    integer array_trace_cycle;
    integer array_trace_cycle_start;
    integer array_trace_cycle_end;
    integer array_trace_word3_only;
    integer array_trace_word_index;
    reg [26:0] array_trace_line;

    initial begin
        array_trace_enable = 0;
        array_trace_limit = 1024;
        array_trace_count = 0;
        array_trace_cycle = 0;
        array_trace_cycle_start = 0;
        array_trace_cycle_end = 0;
        array_trace_word3_only = 0;
        array_trace_word_index = 3;
        array_trace_line = 27'd0;
        if (!$value$plusargs("DCACHE_ARRAY_TRACE=%d", array_trace_enable)) begin end
        if (!$value$plusargs("DCACHE_ARRAY_TRACE_LIMIT=%d", array_trace_limit)) begin end
        if (!$value$plusargs("DCACHE_ARRAY_TRACE_CYCLE_START=%d", array_trace_cycle_start)) begin end
        if (!$value$plusargs("DCACHE_ARRAY_TRACE_CYCLE_END=%d", array_trace_cycle_end)) begin end
        if (!$value$plusargs("DCACHE_ARRAY_TRACE_WORD3_ONLY=%d", array_trace_word3_only)) begin end
        if (!$value$plusargs("DCACHE_ARRAY_TRACE_WORD_INDEX=%d", array_trace_word_index)) begin end
        if (!$value$plusargs("DCACHE_ARRAY_TRACE_LINE=%h", array_trace_line)) begin end
    end

    task automatic trace_array_write;
        input integer kind;
        input integer way;
        input [5:0] index;
        input [26:0] line;
        input [TAG_BITS+1:0] old_tag;
        input [TAG_BITS+1:0] new_tag;
        input [255:0] old_data;
        input [255:0] new_data;
        begin
            if (array_trace_enable != 0 &&
                array_trace_count < array_trace_limit &&
                (array_trace_cycle_start == 0 ||
                 array_trace_cycle >= array_trace_cycle_start) &&
                (array_trace_cycle_end == 0 ||
                 array_trace_cycle <= array_trace_cycle_end) &&
                (array_trace_line == 27'd0 || line == array_trace_line) &&
                (!array_trace_word3_only ||
                 old_data[array_trace_word_index*32 +: 32] !=
                 new_data[array_trace_word_index*32 +: 32])) begin
                $display("DCACHE_ARRAY_TRACE cycle=%0d kind=%0d way=%0d index=%0d line=%07h word=%0d oldword=%08h newword=%08h oldtag=%07h newtag=%07h olddata=%08h/%08h/%08h/%08h newdata=%08h/%08h/%08h/%08h req=%b/%08h/%08h/%h addr=%08h state=%0d",
                         array_trace_cycle, kind, way, index, line,
                         array_trace_word_index,
                         old_data[array_trace_word_index*32 +: 32],
                         new_data[array_trace_word_index*32 +: 32],
                         old_tag, new_tag,
                         old_data[31:0], old_data[63:32],
                         old_data[95:64], old_data[127:96],
                         new_data[31:0], new_data[63:32],
                         new_data[95:64], new_data[127:96],
                         req_buf_we, req_buf_wdata, req_buf_addr, req_buf_be,
                         lookup_addr, state);
                array_trace_count = array_trace_count + 1;
            end
        end
    endtask
`endif

    wire coh_snoop_index_hit = tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS+1] &&
                                ((tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS-1:0] == coh_snoop_addr_norm[31:11]) ||
                                 tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS+1] &&
                                 (tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS-1:0] == coh_snoop_addr_norm[31:11]) ||
                                 tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS+1] &&
                                 (tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS-1:0] == coh_snoop_addr_norm[31:11]) ||
                                 tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS+1] &&
                                 (tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS-1:0] == coh_snoop_addr_norm[31:11]));
    assign coh_store_valid = ENABLE_COHERENCY && req_buf_valid && req_buf_we &&
                             (state == UC_WRESP) && bvalid && (bresp == 2'b00);
    assign coh_store_addr = normalize_coh_addr(req_buf_addr);
    wire coh_refill_collision = !ENABLE_SCU_MESI &&
                                (coh_refill_snoop_pending ||
                                 (ENABLE_COHERENCY && coh_snoop_valid &&
                                  req_buf_valid &&
                                  (state == REFILL_REQ || state == REFILL_DATA || state == WRITE_MERGE) &&
                                  (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5])));

    // Registered read-out of the indexed set
    reg  [TAG_BITS+1:0] tag_rdata  [0:WAYS-1];
    reg                 shared_rdata [0:WAYS-1];
    wire [255:0]        data_rdata [0:WAYS-1];
    reg                tag_parity_rdata [0:WAYS-1];
    reg                data_parity_rdata [0:WAYS-1];
    reg [2:0]          plru_rdata;

    // Hit detection across 4 ways
    integer wi;
    reg [WAYS-1:0] way_hit;
    reg [WAYS-1:0] way_valid;
    always @(*) begin
        for (wi=0; wi<WAYS; wi=wi+1) begin
            way_valid[wi] = tag_rdata[wi][TAG_BITS+1];
            way_hit[wi]   = tag_rdata[wi][TAG_BITS+1] &&
                            (tag_rdata[wi][TAG_BITS-1:0] == lookup_tag);
        end
    end
    wire sim_parity_target = sim_parity_inject_valid &&
                             (lookup_index == sim_parity_inject_index);
    reg [WAYS-1:0] tag_parity_bad;
    reg [WAYS-1:0] data_parity_bad;
    integer pi;
    always @(*) begin
        for (pi=0; pi<WAYS; pi=pi+1) begin
            tag_parity_bad[pi] = way_valid[pi] &&
                ((^tag_rdata[pi]) != tag_parity_rdata[pi]);
            data_parity_bad[pi] = way_hit[pi] &&
                ((^data_rdata[pi]) != data_parity_rdata[pi]);
        end
    end
    wire dcache_parity_error = (|tag_parity_bad) || (|data_parity_bad);
    wire cache_hit = |way_hit;
    wire coh_snoop_hits_lookup = ENABLE_COHERENCY && coh_snoop_valid &&
                                  (lookup_addr[31:5] == coh_snoop_addr_norm[31:5]);
    reg [1:0] hit_way;
    always @(*) begin
        hit_way = 2'd0;
        for (wi=0; wi<WAYS; wi=wi+1) if (way_hit[wi]) hit_way = wi[1:0];
    end
    wire hit_is_shared       = ENABLE_SCU_MESI && shared_rdata[hit_way];
    wire store_needs_upgrade = ENABLE_SCU_MESI && req_buf_we && cache_hit && hit_is_shared;
    wire scu_snoop_retry     = (ENABLE_COHERENCY && (coh_snoop_valid || coh_snoop_block)) ||
                               (ENABLE_SCU_MESI && (scu_snp_valid || scu_snp_block));
    wire cache_hit_for_request = cache_hit && !coh_snoop_hits_lookup && !coh_snoop_block &&
                                 !scu_snoop_retry && !store_needs_upgrade;

    // Victim selection: prefer an invalid way, else tree-PLRU.
    // Tree bits: b0 top (0=>left pair {0,1}, 1=>right pair {2,3}),
    //            b1 left pair (0=>way0, 1=>way1), b2 right pair (0=>way2,1=>way3).
    function [1:0] plru_victim;
        input [2:0] p;
        begin
            if (p[0]==1'b0) plru_victim = (p[1]==1'b0) ? 2'd0 : 2'd1;
            else            plru_victim = (p[2]==1'b0) ? 2'd2 : 2'd3;
        end
    endfunction

    reg [1:0] victim_way;
    always @(*) begin
        if      (!way_valid[0]) victim_way = 2'd0;
        else if (!way_valid[1]) victim_way = 2'd1;
        else if (!way_valid[2]) victim_way = 2'd2;
        else if (!way_valid[3]) victim_way = 2'd3;
        else                    victim_way = plru_victim(plru_rdata);
    end

    wire [TAG_BITS+1:0] victim_tag_entry = tag_rdata[victim_way];
    wire victim_dirty = victim_tag_entry[TAG_BITS+1] && victim_tag_entry[TAG_BITS];

    // PLRU update: mark accessed way as most-recently-used (point bits away).
    function automatic [2:0] plru_touch;
        input [2:0] p;
        input [1:0] w;
        reg   [2:0] n;
        begin
            n = p;
            case (w)
                2'd0: begin n[0]=1'b1; n[1]=1'b1; end
                2'd1: begin n[0]=1'b1; n[1]=1'b0; end
                2'd2: begin n[0]=1'b0; n[2]=1'b1; end
                2'd3: begin n[0]=1'b0; n[2]=1'b0; end
            endcase
            plru_touch = n;
        end
    endfunction

    // Internal buffers for refill and writeback
    reg [255:0] line_buf;
    reg [2:0]   word_cnt;
    reg         refill_error;
    reg         cache_error_pending;

    wire [WAYS-1:0] uc_coh_way_hit;
    assign uc_coh_way_hit[0] = ENABLE_COHERENCY && tag_ram[0][req_buf_addr[10:5]][TAG_BITS+1] &&
                               (tag_ram[0][req_buf_addr[10:5]][TAG_BITS-1:0] == coh_store_addr[31:11]);
    assign uc_coh_way_hit[1] = ENABLE_COHERENCY && tag_ram[1][req_buf_addr[10:5]][TAG_BITS+1] &&
                               (tag_ram[1][req_buf_addr[10:5]][TAG_BITS-1:0] == coh_store_addr[31:11]);
    assign uc_coh_way_hit[2] = ENABLE_COHERENCY && tag_ram[2][req_buf_addr[10:5]][TAG_BITS+1] &&
                               (tag_ram[2][req_buf_addr[10:5]][TAG_BITS-1:0] == coh_store_addr[31:11]);
    assign uc_coh_way_hit[3] = ENABLE_COHERENCY && tag_ram[3][req_buf_addr[10:5]][TAG_BITS+1] &&
                               (tag_ram[3][req_buf_addr[10:5]][TAG_BITS-1:0] == coh_store_addr[31:11]);
    wire uc_coh_any_hit = |uc_coh_way_hit;

    wire scu_sram_re    = scu_snp_active && !scu_snp_rd_pending && !scu_snp_resp_valid && scu_snp_any_hit;
    wire uc_coh_sram_re = !scu_snp_active && !scu_snp_rd_pending &&
                          (((state == UC_WRESP) && bready && bvalid && (bresp == 2'b00) && uc_coh_any_hit) ||
                           (state == UC_COH_RD));
    wire sram_read_en   = !coh_snoop_valid && !scu_snp_active && !scu_snp_rd_pending &&
                          (state == IDLE) &&
                          (((cpu_req || req_buf_valid) && !uncacheable) || cache_op_valid);

    // CPU handshakes
    assign cpu_addr_ok = (state == IDLE && !req_buf_valid) || (state == COMPARE && cache_hit_for_request && !uncacheable);
    wire sc_compare_abort = ENABLE_SCU_MESI && (state == COMPARE) &&
                            scu_snoop_retry && req_buf_atomic && req_buf_we && !cpu_we;
    assign cpu_data_ok = (state == COMPARE && cache_hit_for_request && !uncacheable &&
                          !dcache_parity_error) ||
                         sc_compare_abort ||
                         (ENABLE_SCU_MESI && sc_aborted &&
                          (state == SCU_UPGRADE_REQ || state == SCU_MISS_REQ)) ||
                         (ENABLE_SCU_MESI && (state == WRITE_MERGE)) ||
                         (ENABLE_SCU_MESI && (state == SCU_UPGRADE_WAIT) && scu_resp_valid) ||
                         (state == UC_WRESP && bvalid && !((bresp == 2'b00) && uc_coh_any_hit)) ||
                         (state == UC_COH_MERGE) ||
                         (state == UC_RDATA && rvalid) ||
                         (state == ERROR_RESP);
    assign cpu_bus_error = ((state == UC_WRESP) && bvalid && (bresp != 2'b00)) ||
                            ((state == UC_RDATA) && rvalid && (rresp != 2'b00)) ||
                            (state == ERROR_RESP);
    assign cpu_cache_error = (state == ERROR_RESP) && cache_error_pending;
    assign cache_op_ready  = (state == IDLE) && !cpu_req;
    assign cache_op_done   = (state == CACHE_DONE);
    assign cache_op_error  = (state == CACHE_DONE) && maint_error;
    wire maint_index_wbi = (maint_op == 5'b00001);
    wire maint_index_load_tag = (maint_op == 5'b00101);
    wire maint_index_store_tag = (maint_op == 5'b01001);
    wire maint_index_tag = maint_index_load_tag || maint_index_store_tag;
    wire maint_hit_inv   = (maint_op == 5'b10001);
    // The current project contract treats 0x1d as the writeback-only alias
    // used by the existing cache maintenance tests; it must retain validity.
    wire maint_hit_wb_inv= (maint_op == 5'b10101);
    // MIPS32 R2 software commonly uses 0x1d for Hit_Writeback_D.  Keep the
    // historical 0x19 encoding as an alias so blocking and nonblocking L1
    // paths expose the same maintenance contract.
    wire maint_hit_wb    = (maint_op == 5'b11001) ||
                           (maint_op == 5'b11101);
    wire [1:0] maint_target_way = (maint_index_wbi || maint_index_tag) ? maint_way : hit_way;
    wire [TAG_BITS+1:0] maint_target_tag_entry = tag_rdata[maint_target_way];
    wire maint_target_valid = maint_target_tag_entry[TAG_BITS+1];
    wire maint_target_dirty = maint_target_tag_entry[TAG_BITS];
    wire maint_needs_wb = (maint_index_wbi || maint_hit_wb_inv || maint_hit_wb) &&
                          maint_target_valid && maint_target_dirty;
    // TagLo contract: [22]=valid, [21]=dirty, [20:0]=physical tag.
    // The upper bits are reserved and read as zero.
    assign cache_tag_rdata = {9'd0, maint_target_tag_entry};

    integer ri;
    always @(posedge clk) begin
        if (sram_read_en) begin
            for (ri=0; ri<WAYS; ri=ri+1) begin
                tag_rdata[ri]  <= tag_ram[ri][((state == IDLE) && cache_op_valid) ?
                                                cache_op_addr[10:5] : lookup_addr[10:5]];
                shared_rdata[ri] <= shared_ram[ri][((state == IDLE) && cache_op_valid) ?
                                                cache_op_addr[10:5] : lookup_addr[10:5]];
                tag_parity_rdata[ri] <= tag_parity_ram[ri][((state == IDLE) && cache_op_valid) ?
                                                cache_op_addr[10:5] : lookup_addr[10:5]] ^
                    (sim_parity_target && (sim_parity_inject_way == ri) &&
                     sim_parity_inject_tag);
                data_parity_rdata[ri] <= data_parity_ram[ri][((state == IDLE) && cache_op_valid) ?
                                                 cache_op_addr[10:5] : lookup_addr[10:5]] ^
                    (sim_parity_target && (sim_parity_inject_way == ri) &&
                     sim_parity_inject_data);
            end
            plru_rdata <= plru_ram[((state == IDLE) && cache_op_valid) ?
                                   cache_op_addr[10:5] : lookup_addr[10:5]];
        end
        if ((ENABLE_COHERENCY && coh_snoop_valid) || (scu_snp_active && scu_snp_any_hit)) begin
            // tag_rdata is a registered lookup snapshot and can still describe a
            // line invalidated on this same clock edge. Drop its valid bits for
            // the duration of the snoop; the next lookup repopulates it.
            tag_rdata[0][TAG_BITS+1] <= 1'b0;
            tag_rdata[1][TAG_BITS+1] <= 1'b0;
            tag_rdata[2][TAG_BITS+1] <= 1'b0;
            tag_rdata[3][TAG_BITS+1] <= 1'b0;
        end
    end

    // Next State Logic
    always @(*) begin
        next_state = state;
        case (state)
            IDLE: begin
                // A request is captured before the state register advances.
                // Keep a buffered request live if the upstream master drops
                // its pulse after address acceptance; this is required by
                // adapters that decouple address and completion handshakes.
                if ((cpu_req || req_buf_valid) &&
                    (uncacheable || (!scu_snp_active && !(ENABLE_COHERENCY && coh_snoop_valid))))
                    next_state = uncacheable ? UC_REQ : COMPARE;
                else if (cache_op_valid && !scu_snp_active && !(ENABLE_COHERENCY && coh_snoop_valid)) next_state = CACHE_LOOKUP;
            end
            COMPARE: begin
                if (dcache_parity_error) next_state = ERROR_RESP;
                else if (scu_snoop_retry) next_state = IDLE;
                else if (store_needs_upgrade) next_state = SCU_UPGRADE_REQ;
                else if (cache_hit_for_request) next_state = IDLE;
                else if (ENABLE_SCU_MESI) next_state = victim_dirty ? SCU_WB_REQ : SCU_MISS_REQ;
                else next_state = victim_dirty ? WRITEBACK_REQ : REFILL_REQ;
            end
            SCU_WB_REQ: begin
                if (scu_wb_cancelled) next_state = SCU_MISS_REQ;
                else if (scu_req_valid && scu_req_ready) next_state = SCU_WB_WAIT;
            end
            SCU_WB_WAIT: begin
                if (scu_resp_valid) next_state = SCU_MISS_REQ;
            end
            SCU_MISS_REQ: begin
                if (sc_aborted) next_state = IDLE;
                else if (scu_req_valid && scu_req_ready) next_state = SCU_MISS_WAIT;
            end
            SCU_MISS_WAIT: begin
                if (scu_resp_valid) next_state = WRITE_MERGE;
            end
            SCU_UPGRADE_REQ: begin
                if (sc_aborted) next_state = IDLE;
                else if (scu_req_valid && scu_req_ready) next_state = SCU_UPGRADE_WAIT;
            end
            SCU_UPGRADE_WAIT: begin
                if (scu_resp_valid) next_state = IDLE;
            end
            WRITEBACK_REQ:  if (awready && awvalid) next_state = WRITEBACK_DATA;
            WRITEBACK_DATA: if (wready && wvalid && wlast) next_state = WRITEBACK_RESP;
            WRITEBACK_RESP: if (bready && bvalid)
                                next_state = (bresp != 2'b00) ? ERROR_RESP : REFILL_REQ;
            REFILL_REQ:     if (arready && arvalid) next_state = REFILL_DATA;
            REFILL_DATA:    if (rvalid && rlast)
                                next_state = (refill_error || (rresp != 2'b00)) ? ERROR_RESP : WRITE_MERGE;
            WRITE_MERGE:    next_state = IDLE;
            UC_REQ:         next_state = req_buf_we ? UC_WDATA : UC_RDATA;
            UC_WDATA:       if ((!awvalid || awready) && (!wvalid || wready)) next_state = UC_WRESP;
            UC_WRESP:       if (bready && bvalid) begin
                                if ((bresp == 2'b00) && uc_coh_any_hit)
                                    next_state = (!scu_snp_active && !scu_snp_rd_pending) ? UC_COH_MERGE : UC_COH_RD;
                                else
                                    next_state = IDLE;
                            end
            UC_COH_RD:      if (!scu_snp_active && !scu_snp_rd_pending) next_state = UC_COH_MERGE;
            UC_COH_MERGE:   next_state = IDLE;
            UC_RDATA:       if (rready && rvalid) next_state = IDLE;
            ERROR_RESP:     next_state = IDLE;
            CACHE_LOOKUP:   next_state = scu_snoop_retry ? IDLE : (maint_needs_wb ? CACHE_WB_REQ : CACHE_DONE);
            CACHE_WB_REQ:   if (awready && awvalid) next_state = CACHE_WB_DATA;
            CACHE_WB_DATA:  if (wready && wvalid && wlast) next_state = CACHE_WB_RESP;
            CACHE_WB_RESP:  if (bready && bvalid) next_state = CACHE_DONE;
            CACHE_DONE:     next_state = IDLE;
            default:        next_state = IDLE;
        endcase
    end

    // Line merge for writes: target line = hit way's line (hit) or refilled buf (miss)
    wire [255:0] target_line = (state == COMPARE && cache_hit_for_request) ? data_rdata[hit_way] : line_buf;
    wire [31:0] orig_word = target_line[lookup_word*32 +: 32];
    wire [31:0] merged_word;
    assign merged_word[7:0]   = req_buf_be[0] ? req_buf_wdata[7:0]   : orig_word[7:0];
    assign merged_word[15:8]  = req_buf_be[1] ? req_buf_wdata[15:8]  : orig_word[15:8];
    assign merged_word[23:16] = req_buf_be[2] ? req_buf_wdata[23:16] : orig_word[23:16];
    assign merged_word[31:24] = req_buf_be[3] ? req_buf_wdata[31:24] : orig_word[31:24];

    reg [255:0] new_line;
    integer nw;
    always @(*) begin
        new_line = target_line;
        if (req_buf_we) new_line[lookup_word*32 +: 32] = merged_word;
    end

    // CPU Read Data
    always @(*) begin
        cpu_rdata = orig_word;
        if (state == UC_RDATA) cpu_rdata = rdata;
    end

    // Main Control and SRAM Writes
    integer si, sw;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            req_buf_valid <= 1'b0; req_buf_we <= 1'b0; req_buf_uncacheable <= 1'b0;
            req_buf_addr <= 32'd0; req_buf_wdata <= 32'd0; req_buf_be <= 4'd0;
            awvalid <= 1'b0; awaddr <= 32'd0;
            wvalid <= 1'b0; wlast <= 1'b0; wdata <= 32'd0; wstrb <= 4'hF;
            bready <= 1'b0; arvalid <= 1'b0; araddr <= 32'd0; rready <= 1'b0;
            word_cnt <= 3'd0; line_buf <= 256'd0;
            refill_error <= 1'b0; cache_error_pending <= 1'b0;
            maint_addr <= 32'd0; maint_op <= 5'd0; maint_way <= 2'd0; maint_target_way_lat <= 2'd0;
            maint_tag_wdata <= 32'd0;
            maint_line <= 256'd0;
            maint_error <= 1'b0;
            maint_clear_valid <= 1'b0; maint_clear_dirty <= 1'b0;
            coh_refill_snoop_pending <= 1'b0;
            coh_snoop_block <= 1'b0;
            scu_snp_block <= 1'b0;
            scu_snp_rd_pending <= 1'b0;
            scu_snp_way_lat <= 2'd0;
            scu_snp_dirty_lat <= 1'b0;
            scu_grant_state <= MESI_I;
            victim_way_lat <= 2'd0;
            upgrade_way <= 2'd0;
            upgrade_line_buf <= 256'd0;
            upgrade_became_rfo <= 1'b0;
            scu_wb_cancelled <= 1'b0;
            sc_aborted <= 1'b0;
            req_buf_atomic <= 1'b0;
            scu_req_valid <= 1'b0;
            scu_req_cmd <= CMD_READ_SHARED;
            scu_req_addr <= 27'd0;
            scu_req_wdata <= 256'd0;
            scu_snp_resp_valid <= 1'b0;
            scu_snp_resp_hit <= 1'b0;
            scu_snp_resp_dirty <= 1'b0;
            scu_snp_resp_data <= 256'd0;
            for (si=0; si<SETS; si=si+1) begin
                plru_ram[si] <= 3'd0;
                for (sw=0; sw<WAYS; sw=sw+1) begin
                    tag_ram[sw][si] <= {(TAG_BITS+2){1'b0}};
                    shared_ram[sw][si] <= 1'b0;
                    tag_parity_ram[sw][si] <= 1'b0;
                    data_parity_ram[sw][si] <= 1'b0;
                end
            end
        end else begin
`ifdef DCACHE_ARRAY_TRACE
            array_trace_cycle = array_trace_cycle + 1;
`endif
            state <= next_state;
            coh_snoop_block <= ENABLE_COHERENCY && coh_snoop_valid;
            scu_snp_block <= scu_snp_active || scu_snp_rd_pending;
            scu_snp_resp_valid <= 1'b0;
            if (scu_snp_rd_pending) begin
                scu_snp_rd_pending <= 1'b0;
                scu_snp_resp_valid <= 1'b1;
                scu_snp_resp_hit   <= 1'b1;
                scu_snp_resp_dirty <= scu_snp_dirty_lat;
                scu_snp_resp_data  <= data_rdata[scu_snp_way_lat];
            end else if (scu_snp_active && !scu_snp_resp_valid) begin
                if (scu_snp_any_hit) begin
                    scu_snp_rd_pending <= 1'b1;
                    scu_snp_way_lat    <= scu_snp_hit_way;
                    scu_snp_dirty_lat  <= tag_ram[scu_snp_hit_way][scu_snp_index][TAG_BITS];
                    if (scu_snp_cmd == SNP_READ_SHARED) begin
                        tag_ram[scu_snp_hit_way][scu_snp_index][TAG_BITS] <= 1'b0;
                        tag_parity_ram[scu_snp_hit_way][scu_snp_index]    <= ^{1'b1, 1'b0, scu_snp_tag};
                        shared_ram[scu_snp_hit_way][scu_snp_index]        <= 1'b1;
                    end else begin
                        tag_ram[scu_snp_hit_way][scu_snp_index][TAG_BITS+1] <= 1'b0;
                        tag_ram[scu_snp_hit_way][scu_snp_index][TAG_BITS]   <= 1'b0;
                        tag_parity_ram[scu_snp_hit_way][scu_snp_index]      <= ^{1'b0, 1'b0, scu_snp_tag};
                        shared_ram[scu_snp_hit_way][scu_snp_index]          <= 1'b0;
                    end
                end else begin
                    scu_snp_resp_valid <= 1'b1;
                    scu_snp_resp_hit   <= 1'b0;
                    scu_snp_resp_dirty <= 1'b0;
                    scu_snp_resp_data  <= 256'd0;
                end
                // Concurrent race handling: if peer invalidates our unsent CLEAN_UNIQUE,
                // abort contended SC (reservation lost -> CPU returns 0 without writing),
                // otherwise upgrade normal store to READ_UNIQUE (RFO).
                if (state == SCU_UPGRADE_REQ && scu_req_valid && !scu_req_ready &&
                    (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) begin
                    if (req_buf_atomic && req_buf_we) begin
                        scu_req_valid <= 1'b0;
                        sc_aborted    <= 1'b1;
                    end else begin
                        scu_req_cmd        <= CMD_READ_UNIQUE;
                        upgrade_became_rfo <= 1'b1;
                    end
                end
                if (state == SCU_MISS_REQ && scu_req_valid && !scu_req_ready &&
                    req_buf_atomic && req_buf_we &&
                    (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) begin
                    scu_req_valid <= 1'b0;
                    sc_aborted    <= 1'b1;
                end
                if (state == SCU_WB_REQ && scu_req_valid && !scu_req_ready &&
                    (scu_snp_addr == scu_req_addr)) begin
                    scu_req_valid    <= 1'b0;
                    scu_wb_cancelled <= 1'b1;
                end
            end
            if (ENABLE_COHERENCY && coh_snoop_valid) begin
                // Peer uncached-store snoop: invalidate matching clean lines.
                // In ENABLE_SCU_MESI mode, never drop a dirty (M) line here so
                // peer uncached stores cannot silently discard dirty data.
                if (tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS+1] &&
                    (!ENABLE_SCU_MESI || !tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS]) &&
                    tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS-1:0] == coh_snoop_addr_norm[31:11])
                    tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS+1] <= 1'b0;
                if (tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS+1] &&
                    (!ENABLE_SCU_MESI || !tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS]) &&
                    tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS-1:0] == coh_snoop_addr_norm[31:11])
                    tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS+1] <= 1'b0;
                if (tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS+1] &&
                    (!ENABLE_SCU_MESI || !tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS]) &&
                    tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS-1:0] == coh_snoop_addr_norm[31:11])
                    tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS+1] <= 1'b0;
                if (tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS+1] &&
                    (!ENABLE_SCU_MESI || !tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS]) &&
                    tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS-1:0] == coh_snoop_addr_norm[31:11])
                    tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS+1] <= 1'b0;
                if (req_buf_valid &&
                    (state == REFILL_REQ || state == REFILL_DATA || state == WRITE_MERGE) &&
                    (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5]))
                    coh_refill_snoop_pending <= 1'b1;
            end
            case (state)
                IDLE: begin
                    if (cpu_req) begin
                        req_buf_valid <= 1'b1; req_buf_we <= cpu_we;
                        req_buf_addr  <= cpu_addr; req_buf_wdata <= cpu_wdata;
                        req_buf_be    <= cpu_be;
                        req_buf_uncacheable <= cpu_uncacheable || legacy_cpu_uncacheable;
                        req_buf_atomic <= cpu_atomic;
                        sc_aborted <= 1'b0;
                    end else if (cache_op_valid) begin
                        maint_addr <= cache_op_addr;
                        maint_op   <= cache_op;
                        maint_tag_wdata <= cache_tag_wdata;
                        // The index operation selects its way from VA[12:11].
                        // This is the explicit contract used by the directed
                        // tests; hit operations ignore this field.
                        maint_way  <= cache_op_addr[12:11];
                        maint_error <= 1'b0;
                        maint_clear_valid <= (cache_op == 5'b00001) ||
                                             (cache_op == 5'b10001) ||
                                             (cache_op == 5'b10101);
                        maint_clear_dirty <= (cache_op == 5'b11001) ||
                                             (cache_op == 5'b11101);
                    end
                end

                CACHE_LOOKUP: begin
                    if (scu_snoop_retry) begin
                        // Snoop arrived during CACHE_LOOKUP: retry from IDLE so tag_rdata is fresh.
                    end else if (!maint_needs_wb) begin
                        if (maint_index_store_tag) begin
`ifdef DCACHE_ARRAY_TRACE
                            trace_array_write(1, maint_target_way, lookup_index,
                                              maint_addr[31:5],
                                              tag_ram[maint_target_way][lookup_index],
                                              maint_tag_wdata[22:0],
                                              data_rdata[maint_target_way],
                                              data_rdata[maint_target_way]);
`endif
                            tag_ram[maint_target_way][lookup_index] <= maint_tag_wdata[22:0];
                            tag_parity_ram[maint_target_way][lookup_index] <= ^maint_tag_wdata[22:0];
                        end else if ((maint_index_wbi || maint_hit_inv || maint_hit_wb_inv || maint_hit_wb) &&
                            maint_target_valid && (maint_clear_valid || maint_clear_dirty)) begin
`ifdef DCACHE_ARRAY_TRACE
                            trace_array_write(2, maint_target_way, lookup_index,
                                              maint_addr[31:5],
                                              tag_ram[maint_target_way][lookup_index],
                                              maint_clear_valid ?
                                              {1'b0, tag_ram[maint_target_way][lookup_index][TAG_BITS:0]} :
                                              {tag_ram[maint_target_way][lookup_index][TAG_BITS+1],
                                               1'b0,
                                               tag_ram[maint_target_way][lookup_index][TAG_BITS-1:0]},
                                              data_rdata[maint_target_way],
                                              data_rdata[maint_target_way]);
`endif
                            if (maint_clear_valid)
                                tag_ram[maint_target_way][lookup_index][TAG_BITS+1] <= 1'b0;
                            else if (maint_clear_dirty)
                                tag_ram[maint_target_way][lookup_index][TAG_BITS] <= 1'b0;
                            tag_parity_ram[maint_target_way][lookup_index] <=
                                maint_clear_valid ?
                                ^{1'b0, tag_ram[maint_target_way][lookup_index][TAG_BITS:0]} :
                                ^{1'b1, tag_ram[maint_target_way][lookup_index][TAG_BITS:0]};
                        end
                    end else begin
                        maint_target_way_lat <= maint_target_way;
                        maint_line <= data_rdata[maint_target_way];
                        awvalid <= 1'b1;
                        awaddr <= {maint_target_tag_entry[TAG_BITS-1:0], lookup_index, 5'd0};
                        word_cnt <= 3'd0;
                    end
                end

                CACHE_WB_REQ: begin
                    if (awready && awvalid) begin
                        awvalid <= 1'b0;
                        wvalid <= 1'b1;
                        wstrb <= 4'hF;
                        wdata <= maint_line[31:0];
                        wlast <= 1'b0;
                    end
                end

                CACHE_WB_DATA: begin
                    if (wready && wvalid) begin
                        if (wlast) begin
                            wvalid <= 1'b0;
                            wlast <= 1'b0;
                            bready <= 1'b1;
                        end else begin
                            word_cnt <= word_cnt + 1'b1;
                            if (word_cnt == 3'd6) wlast <= 1'b1;
                            wdata <= maint_line[(word_cnt+1'b1)*32 +: 32];
                        end
                    end
                end

                CACHE_WB_RESP: begin
                    if (bready && bvalid) begin
                        bready <= 1'b0;
                        if (bresp != 2'b00) begin
                            maint_error <= 1'b1;
                        end else begin
                            if (maint_clear_valid) begin
                                tag_ram[maint_target_way_lat][lookup_index][TAG_BITS+1] <= 1'b0;
                                shared_ram[maint_target_way_lat][lookup_index]          <= 1'b0;
                            end else if (maint_clear_dirty) begin
                                tag_ram[maint_target_way_lat][lookup_index][TAG_BITS] <= 1'b0;
                            end
                            tag_parity_ram[maint_target_way_lat][lookup_index] <=
                                maint_clear_valid ?
                                ^{1'b0, tag_ram[maint_target_way_lat][lookup_index][TAG_BITS:0]} :
                                ^{tag_ram[maint_target_way_lat][lookup_index][TAG_BITS+1],
                                  1'b0, tag_ram[maint_target_way_lat][lookup_index][TAG_BITS-1:0]};
                        end
                    end
                end

                CACHE_DONE: begin
                    // cache_op_done/cache_op_error are state-qualified outputs;
                    // the MEM stage samples them while this state is active.
                end

                UC_REQ: begin
                    if (req_buf_we) begin
                        awvalid <= 1'b1; awaddr <= req_buf_addr;
                        wvalid  <= 1'b1; wstrb <= req_buf_be; wdata <= req_buf_wdata; wlast <= 1'b1;
                    end else begin
                        arvalid <= 1'b1; araddr <= req_buf_addr;
                    end
                end
                UC_WDATA: begin
                    if (awready && awvalid) awvalid <= 1'b0;
                    if (wready && wvalid) begin wvalid <= 1'b0; wlast <= 1'b0; end
                    if ((!awvalid || awready) && (!wvalid || wready)) bready <= 1'b1;
                end
                UC_WRESP: begin
                    if (bready && bvalid) begin
                        bready <= 1'b0;
                        if (!((bresp == 2'b00) && uc_coh_any_hit)) begin
                            req_buf_valid <= 1'b0;
                        end
                    end
                end
                UC_COH_RD: begin
                    // Wait for single-port SRAM read slot (scu_snp_active == 0)
                end
                UC_COH_MERGE: begin
                    // Keep a local copy coherent on uncached alias writes using
                    // synchronous data_rdata read in UC_WRESP/UC_COH_RD.
                    for (sw=0; sw<WAYS; sw=sw+1) begin
                        if (uc_coh_way_hit[sw]) begin
`ifdef DCACHE_ARRAY_TRACE
                            trace_array_write(3, sw, req_buf_addr[10:5],
                                              coh_store_addr[31:5],
                                              tag_ram[sw][req_buf_addr[10:5]],
                                              {1'b1,
                                               ENABLE_SCU_MESI ? tag_ram[sw][req_buf_addr[10:5]][TAG_BITS] : 1'b0,
                                               coh_store_addr[31:11]},
                                              data_rdata[sw],
                                              merge_coh_word(data_rdata[sw],
                                                             req_buf_wdata, req_buf_be,
                                                             req_buf_addr[4:2]));
`endif
                            data_parity_ram[sw][req_buf_addr[10:5]] <=
                                ^merge_coh_word(data_rdata[sw],
                                                req_buf_wdata, req_buf_be,
                                                req_buf_addr[4:2]);
                            tag_ram[sw][req_buf_addr[10:5]] <=
                                {1'b1,
                                 ENABLE_SCU_MESI ? tag_ram[sw][req_buf_addr[10:5]][TAG_BITS] : 1'b0,
                                 coh_store_addr[31:11]};
                            tag_parity_ram[sw][req_buf_addr[10:5]] <=
                                ^{1'b1,
                                  ENABLE_SCU_MESI ? tag_ram[sw][req_buf_addr[10:5]][TAG_BITS] : 1'b0,
                                  coh_store_addr[31:11]};
                        end
                    end
                    req_buf_valid <= 1'b0;
                end
                UC_RDATA: begin
                    if (rready && rvalid) begin rready <= 1'b0; req_buf_valid <= 1'b0; end
                    else if (arready && arvalid) begin arvalid <= 1'b0; rready <= 1'b1; end
                end

            COMPARE: begin
                if (dcache_parity_error) begin
                    cache_error_pending <= 1'b1;
                end else if (scu_snoop_retry) begin
                    // Snoop arrived during COMPARE: if contended SC lost reservation, abort without writing.
                    if (sc_compare_abort) begin
                        req_buf_valid <= 1'b0;
                    end
                end else if (store_needs_upgrade) begin
                    // Hit in S state on store: issue SCU CLEAN_UNIQUE (S -> M)
                    upgrade_way        <= hit_way;
                    upgrade_line_buf   <= data_rdata[hit_way];
                    upgrade_became_rfo <= 1'b0;
                    scu_req_valid      <= 1'b1;
                    scu_req_cmd        <= CMD_CLEAN_UNIQUE;
                    scu_req_addr       <= normalize_coh_addr(req_buf_addr) >> 5;
                    scu_req_wdata      <= 256'd0;
                end else if (cache_hit_for_request) begin
                        // Update PLRU: accessed (hit) way is MRU
                        plru_ram[lookup_index] <= plru_touch(plru_rdata, hit_way);
                        if (req_buf_we) begin
`ifdef DCACHE_ARRAY_TRACE
                            trace_array_write(4, hit_way, lookup_index,
                                              lookup_addr[31:5],
                                              tag_ram[hit_way][lookup_index],
                                              {1'b1, 1'b1, lookup_tag},
                                              data_rdata[hit_way],
                                              new_line);
`endif
                            data_parity_ram[hit_way][lookup_index] <= ^new_line;
                            tag_ram[hit_way][lookup_index]  <= {1'b1, 1'b1, lookup_tag};
                            shared_ram[hit_way][lookup_index] <= 1'b0;
                            tag_parity_ram[hit_way][lookup_index] <=
                                ^{1'b1, 1'b1, lookup_tag};
                        end
                        req_buf_valid <= 1'b0;
                    end else begin
                        // Miss: latch victim_way so mid-miss snoops clearing tag_rdata
                        // cannot change the victim way and clobber a live dirty line.
                        victim_way_lat <= victim_way;
                        refill_error <= 1'b0;
                        cache_error_pending <= 1'b0;
                        if (ENABLE_SCU_MESI) begin
                            scu_wb_cancelled <= 1'b0;
                            if (victim_dirty) begin
                                scu_req_valid <= 1'b1;
                                scu_req_cmd   <= CMD_WRITEBACK;
                                scu_req_addr  <= {victim_tag_entry[TAG_BITS-1:0], req_buf_addr[10:5]};
                                scu_req_wdata <= data_rdata[victim_way];
                            end else begin
                                scu_req_valid <= 1'b1;
                                scu_req_cmd   <= req_buf_we ? CMD_READ_UNIQUE : CMD_READ_SHARED;
                                scu_req_addr  <= normalize_coh_addr(req_buf_addr) >> 5;
                                scu_req_wdata <= 256'd0;
                            end
                        end else if (victim_dirty) begin
                            awvalid <= 1'b1;
                            awaddr  <= {victim_tag_entry[TAG_BITS-1:0], req_buf_addr[10:5], 5'd0};
                            word_cnt <= 3'd0;
                        end else begin
                            arvalid <= 1'b1;
                            araddr  <= {req_buf_addr[31:5], 5'd0};
                            word_cnt <= 3'd0;
                        end
                    end
                end

                SCU_WB_REQ: begin
                    if (scu_wb_cancelled) begin
                        scu_wb_cancelled <= 1'b0;
                        scu_req_valid    <= 1'b1;
                        scu_req_cmd      <= req_buf_we ? CMD_READ_UNIQUE : CMD_READ_SHARED;
                        scu_req_addr     <= normalize_coh_addr(req_buf_addr) >> 5;
                        scu_req_wdata    <= 256'd0;
                    end else if (scu_req_valid && scu_req_ready) begin
                        scu_req_valid <= 1'b0;
                    end
                end

                SCU_WB_WAIT: begin
                    if (scu_resp_valid) begin
                        // Victim written back; now issue miss request to SCU
                        tag_ram[victim_way_lat][lookup_index][TAG_BITS+1] <= 1'b0;
                        tag_ram[victim_way_lat][lookup_index][TAG_BITS]   <= 1'b0;
                        shared_ram[victim_way_lat][lookup_index]          <= 1'b0;
                        scu_req_valid <= 1'b1;
                        scu_req_cmd   <= req_buf_we ? CMD_READ_UNIQUE : CMD_READ_SHARED;
                        scu_req_addr  <= normalize_coh_addr(req_buf_addr) >> 5;
                        scu_req_wdata <= 256'd0;
                    end
                end

                SCU_MISS_REQ: begin
                    if (sc_aborted) begin
                        sc_aborted    <= 1'b0;
                        req_buf_valid <= 1'b0;
                    end else if (scu_req_valid && scu_req_ready) begin
                        scu_req_valid <= 1'b0;
                    end
                end

                SCU_MISS_WAIT: begin
                    if (scu_resp_valid) begin
                        line_buf        <= scu_resp_data;
                        scu_grant_state <= scu_resp_state;
                    end
                end

                SCU_UPGRADE_REQ: begin
                    if (sc_aborted) begin
                        sc_aborted    <= 1'b0;
                        req_buf_valid <= 1'b0;
                    end else if (scu_req_valid && scu_req_ready) begin
                        scu_req_valid <= 1'b0;
                    end
                end

                SCU_UPGRADE_WAIT: begin
                    if (scu_resp_valid) begin
                        data_parity_ram[upgrade_way][lookup_index] <=
                            ^merge_coh_word(upgrade_became_rfo ? scu_resp_data : upgrade_line_buf,
                                            req_buf_wdata, req_buf_be, lookup_word);
                        tag_ram[upgrade_way][lookup_index]        <= {1'b1, 1'b1, lookup_tag};
                        shared_ram[upgrade_way][lookup_index]     <= 1'b0;
                        tag_parity_ram[upgrade_way][lookup_index] <= ^{1'b1, 1'b1, lookup_tag};
                        plru_ram[lookup_index]                    <= plru_touch(plru_rdata, upgrade_way);
                        upgrade_became_rfo                        <= 1'b0;
                        req_buf_valid                             <= 1'b0;
                    end
                end

                WRITEBACK_REQ: begin
                    if (awready && awvalid) begin
                        awvalid <= 1'b0;
                        wvalid  <= 1'b1; wstrb <= 4'hF;
                        wdata   <= data_rdata[victim_way_lat][31:0];
                        wlast   <= 1'b0;
                    end
                end
                WRITEBACK_DATA: begin
                    if (wready && wvalid) begin
                        if (wlast) begin
                            wvalid <= 1'b0; wlast <= 1'b0; bready <= 1'b1;
                        end else begin
                            word_cnt <= word_cnt + 1'b1;
                            if (word_cnt == 3'd6) wlast <= 1'b1;
                            wdata <= data_rdata[victim_way_lat][(word_cnt+1'b1)*32 +: 32];
                        end
                    end
                end
                WRITEBACK_RESP: begin
                    if (bready && bvalid) begin
                        bready <= 1'b0;
                        if (bresp != 2'b00) begin
                            cache_error_pending <= 1'b1;
                        end else begin
                            arvalid <= 1'b1; araddr <= {req_buf_addr[31:5], 5'd0}; word_cnt <= 3'd0;
                        end
                    end
                end

                REFILL_REQ: begin
                    if (arready && arvalid) begin arvalid <= 1'b0; rready <= 1'b1; end
                end
                REFILL_DATA: begin
                    if (rready && rvalid) begin
                        line_buf[word_cnt*32 +: 32] <= rdata;
                        word_cnt <= word_cnt + 1'b1;
                        if (rresp != 2'b00) begin
                            refill_error <= 1'b1;
                            cache_error_pending <= 1'b1;
                        end
                        if (rlast) rready <= 1'b0;
                    end
                end
                WRITE_MERGE: begin
                    // Install refilled (optionally write-merged) line into latched victim way
`ifdef DCACHE_ARRAY_TRACE
                    trace_array_write(5, victim_way_lat, lookup_index,
                                      lookup_addr[31:5],
                                      tag_ram[victim_way_lat][lookup_index],
                                      {~coh_refill_collision, req_buf_we, lookup_tag},
                                      data_rdata[victim_way_lat],
                                      new_line);
`endif
                    data_parity_ram[victim_way_lat][lookup_index] <= ^new_line;
                    // A peer store may have arrived after the refill had
                    // already read the affected word. Do not publish this
                    // stale line; the next access must refill from memory.
                    tag_ram[victim_way_lat][lookup_index]  <= {~coh_refill_collision,
                        ENABLE_SCU_MESI ? (req_buf_we || (scu_grant_state == MESI_M)) : req_buf_we,
                        lookup_tag};
                    shared_ram[victim_way_lat][lookup_index] <=
                        ENABLE_SCU_MESI ? (!req_buf_we && (scu_grant_state == MESI_S)) : 1'b0;
                    tag_parity_ram[victim_way_lat][lookup_index] <=
                        ^{~coh_refill_collision,
                          ENABLE_SCU_MESI ? (req_buf_we || (scu_grant_state == MESI_M)) : req_buf_we,
                          lookup_tag};
                    // Accessed way becomes MRU
                    plru_ram[lookup_index] <= plru_touch(plru_rdata, victim_way_lat);
                    req_buf_valid <= 1'b0;
                    coh_refill_snoop_pending <= 1'b0;
                end
                ERROR_RESP: begin
`ifdef DCACHE_ARRAY_TRACE
                    if (cache_error_pending)
                        trace_array_write(6, victim_way_lat, lookup_index,
                                          {victim_tag_entry[TAG_BITS-1:0], lookup_index},
                                          tag_ram[victim_way_lat][lookup_index],
                                          {(TAG_BITS+2){1'b0}},
                                          data_rdata[victim_way_lat],
                                          data_rdata[victim_way_lat]);
`endif
                    if (cache_error_pending)
                        tag_ram[victim_way_lat][lookup_index] <= {(TAG_BITS+2){1'b0}};
                    req_buf_valid <= 1'b0;
                    coh_refill_snoop_pending <= 1'b0;
                end
                default: ;
            endcase
        end
    end

    // 4-way 1RW Synchronous Data SRAM macro wrappers (64 x 256b per way)
    wire       dcache_data_re    = scu_sram_re || uc_coh_sram_re || sram_read_en;
    wire [5:0] dcache_sram_raddr = scu_sram_re    ? scu_snp_index :
                                   uc_coh_sram_re ? req_buf_addr[10:5] :
                                   (((state == IDLE) && cache_op_valid) ?
                                    cache_op_addr[10:5] : lookup_addr[10:5]);
    wire [WAYS-1:0] way_we_vec;
    genvar gw;
    generate
        for (gw = 0; gw < WAYS; gw = gw + 1) begin : g_data_sram
            wire way_uc_coh_we    = (state == UC_COH_MERGE) && uc_coh_way_hit[gw];
            wire way_hit_store_we = (state == COMPARE) && !dcache_parity_error &&
                                    cache_hit_for_request && req_buf_we &&
                                    (hit_way == gw[1:0]);
            wire way_refill_we    = (state == WRITE_MERGE) && (victim_way_lat == gw[1:0]);
            wire way_upgrade_we   = (state == SCU_UPGRADE_WAIT) && scu_resp_valid &&
                                    (upgrade_way == gw[1:0]);
            wire way_we           = way_uc_coh_we || way_hit_store_we || way_refill_we || way_upgrade_we;
            assign way_we_vec[gw] = way_we;
            wire [5:0] way_waddr  = way_uc_coh_we ? req_buf_addr[10:5] : lookup_index;
            wire [5:0] way_addr   = way_we ? way_waddr : dcache_sram_raddr;
            wire       way_cen    = ~(dcache_data_re | way_we);
            wire       way_wen    = ~way_we;
            wire [255:0] way_wdata = way_uc_coh_we ?
                merge_coh_word(data_rdata[gw], req_buf_wdata, req_buf_be, req_buf_addr[4:2]) :
                way_upgrade_we ?
                merge_coh_word(upgrade_became_rfo ? scu_resp_data : upgrade_line_buf,
                               req_buf_wdata, req_buf_be, lookup_word) :
                new_line;
            sram_sp_wrapper #(
                .DEPTH  (SETS),
                .WIDTH  (256),
                .ADDR_W (6)
            ) u_data_ram (
                .clk         (clk),
                .cen         (way_cen),
                .wen         (way_wen),
                .addr        (way_addr),
                .wdata       (way_wdata),
                .rdata       (data_rdata[gw]),
                .mbist_en    (1'b0),
                .mbist_cen   (1'b1),
                .mbist_wen   (1'b1),
                .mbist_addr  (6'd0),
                .mbist_wdata (256'd0),
                .mbist_rdata (),
                .ema         (3'b010),
                .emaw        (2'b01),
                .ret1n       (1'b1)
            );
        end
    endgenerate

`ifdef FORMAL
    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid)
            assume (!rst_n);
        if (rst_n) begin
            assert (state <= UC_COH_MERGE);
            assert (!(dcache_data_re && (|way_we_vec)));
            cover (state == REFILL_REQ);
            cover (state == WRITEBACK_REQ);
            cover (state == CACHE_LOOKUP);
        end
        if (f_past_valid && rst_n && $past(rst_n)) begin
            if ($past(arvalid && !arready)) begin
                assert (arvalid);
                assert (araddr == $past(araddr));
            end
            if ($past(awvalid && !awready)) begin
                assert (awvalid);
                assert (awaddr == $past(awaddr));
            end
            if ($past(wvalid && !wready)) begin
                assert (wvalid);
                assert (wdata == $past(wdata));
                assert (wstrb == $past(wstrb));
                assert (wlast == $past(wlast));
            end
        end
    end
`endif

endmodule
