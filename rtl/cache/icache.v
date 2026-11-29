// =============================================================================
// File Name: icache.v
// Design:    L1 Instruction Cache
// Author:    Antigravity
// Description:
//   8KB 4-way set-associative I-Cache.
//   Line size: 32 bytes (8 words). 64 sets.
//   Physical addressing. Tree pseudo-LRU (PLRU) replacement. Read-only.
//   AXI4 Master interface (AR and R channels). Single-outstanding blocking.
// =============================================================================

module icache (
    input  wire        clk,
    input  wire        rst_n,

    // CPU Instruction Fetch Interface
    input  wire        cpu_req,
    input  wire [31:0] cpu_addr,
    // MIPS C=2 instruction references are single-word, uncached accesses.
    // An omitted legacy connection is treated as disabled below.
    input  wire        cpu_uncacheable,
    output reg  [31:0] cpu_rdata,
    output wire        cpu_addr_ok,
    output wire        cpu_data_ok,
    output wire        cpu_bus_error,
    // All I-cache AXI failures are refill failures and use MIPS CacheErr.
    output wire        cpu_cache_error,

    // MIPS CACHE index tag maintenance. I-cache is read-only, so these
    // operations only inspect or replace the valid/tag tuple and never issue
    // AXI traffic. The request is held by the CPU MEM stage until done.
    input  wire        cache_op_valid,
    input  wire [4:0]  cache_op,
    input  wire [31:0] cache_op_addr,
    output wire        cache_op_ready,
    output wire        cache_op_done,
    output wire        cache_op_error,
    input  wire [31:0] cache_tag_wdata,
    output wire [31:0] cache_tag_rdata,

    // Simulation-only parity fault injection. Production instances may
    // leave these inputs unconnected; only an explicit 1 enables injection.
    input  wire        sim_parity_inject_valid,
    input  wire        sim_parity_inject_tag,
    input  wire        sim_parity_inject_data,
    input  wire [1:0]  sim_parity_inject_way,
    input  wire [5:0]  sim_parity_inject_index,

    // AXI4 Master Interface (AR and R channels)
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
    input  wire [3:0]  rid,
    input  wire [31:0] rdata,
    input  wire [1:0]  rresp,
    input  wire        rlast,
    input  wire        rvalid,
    output reg         rready,

    // Redirect/restore flush from the CPU. A request whose AXI burst has not
    // started can be discarded; an active burst is drained before restart.
    input  wire        flush
);

    // Fixed AXI AR signals for cache line refill
    // Keep the instruction and data masters distinct at shared slaves.  AXI
    // IDs are local to a master, but the SoC crossbar carries the fixed-width
    // ID through the slave interface; a dedicated I-side value makes the
    // ownership visible and avoids ambiguity during concurrent refills.
    assign arid    = 4'd1;
    assign arsize  = 3'b010;   // 4 bytes per transfer
    assign arburst = 2'b01;    // INCR
    assign arlock  = 2'd0;
    assign arprot  = 3'b100;   // Instruction access

    // Cache parameters
    // 8KB, 4 ways => 2KB/way. 32B/line => 64 sets/way.
    // Offset [4:0]  Index [10:5] (6b)  Tag [31:11] (21b)
    localparam WAYS     = 4;
    localparam SETS     = 64;
    localparam TAG_BITS = 21;

    // State Machine
    localparam IDLE    = 4'd0;
    localparam LOOKUP  = 4'd1;
    localparam MISS    = 4'd2;
    localparam REFILL  = 4'd3;
    localparam ERROR   = 4'd4;
    localparam CACHE_LOOKUP = 4'd5;
    localparam CACHE_DONE   = 4'd6;
    localparam UC_REQ  = 4'd7;
    localparam UC_RDATA = 4'd8;
    localparam UC_DRAIN = 4'd9;

    reg [3:0] state, next_state;

    assign arlen   = (state == UC_REQ) ? 8'd0 : 8'd7; // one word vs line
    assign arcache = (state == UC_REQ) ? 4'b0000 : 4'b0010;

    // Request buffer
    reg        req_buf_valid;
    reg [31:0] req_buf_addr;

    wire [5:0]  lookup_index = req_buf_valid ? req_buf_addr[10:5] : cpu_addr[10:5];
    wire [20:0] lookup_tag   = req_buf_addr[31:11];
    wire [2:0]  lookup_word  = req_buf_addr[4:2];

    // SRAM arrays (4-way). tag entry = {valid[21], tag[20:0]}
    reg [TAG_BITS:0] tag_ram  [0:WAYS-1][0:SETS-1];
    reg              tag_parity_ram  [0:WAYS-1][0:SETS-1];
    reg              data_parity_ram [0:WAYS-1][0:SETS-1];
    reg [2:0]        plru_ram [0:SETS-1];

    // Registered read-out of the indexed set
    reg  [TAG_BITS:0] tag_rdata  [0:WAYS-1];
    wire [255:0]      data_rdata [0:WAYS-1];
    reg              tag_parity_rdata  [0:WAYS-1];
    reg              data_parity_rdata [0:WAYS-1];
    reg [2:0]        plru_rdata;

    // Refill buffer
    reg [255:0] refill_buf;
    reg [2:0]   refill_word_cnt;
    reg         refill_error;
    reg         miss_flush_pending;
    reg         uc_flush_pending;
    wire        flush_active = (flush === 1'b1);

    // Keep legacy direct icache unit benches source-compatible while the
    // maintenance ports are added: an omitted input is Z, never a request.
    wire        maint_req = (cache_op_valid === 1'b1);

    reg [31:0]  maint_addr;
    reg [4:0]   maint_op;
    reg [1:0]   maint_way;
    reg [31:0]  maint_tag_wdata;
    reg         maint_error;

    wire [5:0]  maint_index = maint_addr[10:5];
    wire [TAG_BITS:0] maint_tag_entry = tag_rdata[maint_way];
    wire              maint_index_invalidate = (maint_op == 5'b00000);
    wire              maint_load_tag = (maint_op == 5'b00100);
    wire              maint_store_tag = (maint_op == 5'b01000);
    wire              maint_hit_invalidate = (maint_op == 5'b10000);
    reg               maint_hit;
    reg [1:0]         maint_hit_way;
    integer           mw;
    always @(*) begin
        maint_hit = 1'b0;
        maint_hit_way = 2'd0;
        for (mw = 0; mw < WAYS; mw = mw + 1) begin
            if (tag_rdata[mw][TAG_BITS] &&
                (tag_rdata[mw][TAG_BITS-1:0] == maint_addr[31:11])) begin
                maint_hit = 1'b1;
                maint_hit_way = mw[1:0];
            end
        end
    end

    // Synchronous read for SRAM (fan out across 4 ways)
    wire sram_read_en  = (state == IDLE &&
                          ((cpu_req && (cpu_uncacheable !== 1'b1)) || maint_req)) ||
                         (state == LOOKUP && cpu_req && cpu_addr_ok);
    wire sram_write_en = (state == REFILL && rvalid && rlast &&
                          !(refill_error || (rresp != 2'b00)));
    wire [5:0] sram_addr = sram_write_en ? req_buf_addr[10:5] :
                           ((state == IDLE && maint_req) ? cache_op_addr[10:5] :
                            (sram_read_en ? cpu_addr[10:5] : req_buf_addr[10:5]));
    wire sim_parity_target = (sim_parity_inject_valid === 1'b1) &&
                             (sram_addr == sim_parity_inject_index);

    integer ri;
    always @(posedge clk) begin
        if (sram_read_en || sram_write_en) begin
            for (ri=0; ri<WAYS; ri=ri+1) begin
                tag_rdata[ri]  <= tag_ram[ri][sram_addr];
                tag_parity_rdata[ri]  <= tag_parity_ram[ri][sram_addr] ^
                    (sim_parity_target && (sim_parity_inject_way == ri) &&
                     (sim_parity_inject_tag === 1'b1));
                data_parity_rdata[ri] <= data_parity_ram[ri][sram_addr] ^
                    (sim_parity_target && (sim_parity_inject_way == ri) &&
                     (sim_parity_inject_data === 1'b1));
            end
            plru_rdata <= plru_ram[sram_addr];
        end
    end

    // Hit detection across 4 ways
    integer wi;
    reg [WAYS-1:0] way_hit;
    reg [WAYS-1:0] way_valid;
    always @(*) begin
        for (wi=0; wi<WAYS; wi=wi+1) begin
            way_valid[wi] = tag_rdata[wi][TAG_BITS];
            way_hit[wi]   = tag_rdata[wi][TAG_BITS] && (tag_rdata[wi][TAG_BITS-1:0] == lookup_tag);
        end
    end
    wire cache_hit = |way_hit;
    reg  [WAYS-1:0] tag_parity_bad;
    reg  [WAYS-1:0] data_parity_bad;
    always @(*) begin
        for (wi=0; wi<WAYS; wi=wi+1) begin
            tag_parity_bad[wi]  = way_valid[wi] && ((^tag_rdata[wi]) != tag_parity_rdata[wi]);
            data_parity_bad[wi] = way_hit[wi] && ((^data_rdata[wi]) != data_parity_rdata[wi]);
        end
    end
    wire icache_parity_error = (|tag_parity_bad) || (|data_parity_bad);
    reg [1:0] hit_way;
    always @(*) begin
        hit_way = 2'd0;
        for (wi=0; wi<WAYS; wi=wi+1) if (way_hit[wi]) hit_way = wi[1:0];
    end

    // Victim selection: prefer invalid way, else tree-PLRU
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

    // CPU interface logic
    assign cpu_addr_ok = (state == IDLE && !maint_req) ||
                         (state == LOOKUP && cache_hit);
    assign cpu_data_ok = (state == LOOKUP && cache_hit) ||
                         (state == ERROR) ||
                         ((state == UC_RDATA) && rvalid);
    assign cpu_bus_error = (state == ERROR) ||
                           ((state == UC_RDATA) && rvalid &&
                            (rresp != 2'b00));
    // An uncached instruction response is an ordinary IBE. CacheErr is only
    // raised for a failed cached line refill or parity error.
    assign cpu_cache_error = (state == ERROR);
    assign cache_op_ready = (state == IDLE) && !cpu_req;
    assign cache_op_done = (state == CACHE_DONE);
    assign cache_op_error = (state == CACHE_DONE) && maint_error;
    // I-cache TagLo contract: [22]=valid, [21]=0 (read-only clean line),
    // [20:0]=physical tag. Upper bits are reserved and read as zero.
    assign cache_tag_rdata = {9'd0, maint_tag_entry[TAG_BITS], 1'b0,
                              maint_tag_entry[TAG_BITS-1:0]};

    // Next State Logic
    always @(*) begin
        next_state = state;
        case (state)
            IDLE:   begin
                if (cpu_req)
                    next_state = (cpu_uncacheable === 1'b1) ? UC_REQ : LOOKUP;
                else if (maint_req) next_state = CACHE_LOOKUP;
            end
            LOOKUP: begin
                if (icache_parity_error) begin
                    next_state = ERROR;
                end else if (cache_hit) begin
                    if (!cpu_req) next_state = IDLE;
                end else next_state = MISS;
            end
            MISS:   if (arready && arvalid) next_state = REFILL;
            REFILL: if (rvalid && rlast)
                        next_state = ((refill_error || (rresp != 2'b00)) &&
                                      !(flush_active || miss_flush_pending)) ? ERROR : IDLE;
            UC_REQ: if (arready && arvalid)
                        next_state = (flush_active || uc_flush_pending) ? UC_DRAIN : UC_RDATA;
            UC_RDATA: if (rvalid && rready) next_state = IDLE;
            // A redirected fetch may leave a single uncached response in
            // flight. Drain it without presenting stale data to the CPU.
            UC_DRAIN: if (rvalid && rready) next_state = IDLE;
            ERROR:  next_state = IDLE;
            CACHE_LOOKUP: next_state = CACHE_DONE;
            CACHE_DONE:   next_state = IDLE;
            default:      next_state = IDLE;
        endcase
    end

    // Assemble full refilled line (last beat merges combinationally)
    wire [255:0] full_refill_line;
    genvar g;
    generate
        for (g=0; g<8; g=g+1) begin : gen_line
            assign full_refill_line[g*32 +: 32] =
                (refill_word_cnt == g[2:0]) ? rdata : refill_buf[g*32 +: 32];
        end
    endgenerate

    // State Reg & Data Path
    integer si, sw;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            req_buf_valid <= 1'b0; req_buf_addr <= 32'd0;
            arvalid <= 1'b0; araddr <= 32'd0; rready <= 1'b0;
            refill_word_cnt <= 3'd0; refill_buf <= 256'd0; refill_error <= 1'b0;
            miss_flush_pending <= 1'b0; uc_flush_pending <= 1'b0;
            maint_addr <= 32'd0; maint_op <= 5'd0; maint_way <= 2'd0;
            maint_tag_wdata <= 32'd0; maint_error <= 1'b0;
            for (si=0; si<SETS; si=si+1) begin
                plru_ram[si] <= 3'd0;
                for (sw=0; sw<WAYS; sw=sw+1) begin
                    tag_ram[sw][si] <= {(TAG_BITS+1){1'b0}};
                    tag_parity_ram[sw][si] <= 1'b0;
                    data_parity_ram[sw][si] <= 1'b0;
                end
            end
        end else if (flush_active && state == UC_REQ && arvalid && arready) begin
            // The AR handshake won the same edge as a redirect. Preserve the
            // response obligation and discard the stale instruction later.
            state <= UC_DRAIN;
            req_buf_valid <= 1'b0;
            arvalid <= 1'b0;
            rready <= 1'b1;
            uc_flush_pending <= 1'b0;
        end else if (flush_active && state == UC_REQ && arvalid && !arready) begin
            // AXI4 A3.2.1: once ARVALID is asserted, hold ARVALID/ARADDR
            // stable until ARREADY; drain the stale uncached response after
            // the handshake completes.
            req_buf_valid <= 1'b0;
            uc_flush_pending <= 1'b1;
        end else if (flush_active && state == MISS && arvalid) begin
            // AXI4 A3.2.1: never drop ARVALID before ARREADY. Keep the miss
            // request valid until handshake, then drain REFILL cleanly.
            req_buf_valid <= 1'b0;
            miss_flush_pending <= 1'b1;
            if (arready) begin
                state <= REFILL;
                arvalid <= 1'b0;
                rready <= 1'b1;
                refill_word_cnt <= 3'd0;
                refill_error <= 1'b0;
            end
        end else if (flush_active && state == UC_RDATA) begin
            // Keep RREADY asserted until the already accepted request is
            // consumed; a response arriving on this edge is discarded too.
            req_buf_valid <= 1'b0;
            rready <= 1'b1;
            if (rvalid && rready) begin
                state <= IDLE;
                rready <= 1'b0;
            end else begin
                state <= UC_DRAIN;
            end
        end else if (flush_active && state == UC_DRAIN) begin
            req_buf_valid <= 1'b0;
            rready <= 1'b1;
            if (rvalid && rready) begin
                state <= IDLE;
                rready <= 1'b0;
            end
        end else if (flush_active &&
                     !(state == REFILL) &&
                     !(state == MISS && arvalid) &&
                     !(state == UC_REQ && arvalid) &&
                     !(state == UC_RDATA) &&
                     !(state == UC_DRAIN)) begin
            // No downstream AXI request or response is active in these states.
            // Clear the lookup so the redirected address is sampled from IDLE.
            state <= IDLE;
            req_buf_valid <= 1'b0;
            arvalid <= 1'b0;
            rready <= 1'b0;
            refill_word_cnt <= 3'd0;
            refill_buf <= 256'd0;
            refill_error <= 1'b0;
            miss_flush_pending <= 1'b0;
            uc_flush_pending <= 1'b0;
        end else begin
            state <= next_state;
            case (state)
                IDLE: begin
                    if (maint_req && !cpu_req) begin
                        maint_addr <= cache_op_addr;
                        maint_op <= cache_op;
                        maint_way <= cache_op_addr[12:11];
                        maint_tag_wdata <= cache_tag_wdata;
                        maint_error <= 1'b0;
                    end else if (cpu_req) begin
                        req_buf_valid <= 1'b1;
                        req_buf_addr  <= cpu_addr;
                        if (cpu_uncacheable === 1'b1) begin
                            araddr  <= {cpu_addr[31:2], 2'b00};
                            arvalid <= 1'b1;
                        end
                    end
                end
                LOOKUP: begin
                    if (icache_parity_error) begin
                        // Parity error transitions to ERROR; do not assert arvalid.
                    end else if (cache_hit) begin
                        // accessed way becomes MRU
                        plru_ram[lookup_index] <= plru_touch(plru_rdata, hit_way);
                        if (cpu_req) req_buf_addr <= cpu_addr;
                        else         req_buf_valid <= 1'b0;
                    end else begin
                        arvalid <= 1'b1;
                        araddr  <= {req_buf_addr[31:5], 5'd0};
                    end
                end
                MISS: begin
                    if (arready && arvalid) begin
                        arvalid <= 1'b0; rready <= 1'b1; refill_word_cnt <= 3'd0;
                        refill_error <= 1'b0;
                    end
                end
                UC_REQ: begin
                    if (arready && arvalid) begin
                        arvalid <= 1'b0;
                        rready  <= 1'b1;
                        uc_flush_pending <= 1'b0;
                    end
                end
                UC_RDATA: begin
                    if (rvalid && rready)
                        rready <= 1'b0;
                end
                UC_DRAIN: begin
                    if (rvalid && rready)
                        rready <= 1'b0;
                end
                REFILL: begin
                    if (flush_active) begin
                        req_buf_valid <= 1'b0;
                        miss_flush_pending <= 1'b1;
                    end
                    if (rvalid && rready) begin
                        refill_buf[refill_word_cnt*32 +: 32] <= rdata;
                        refill_word_cnt <= refill_word_cnt + 1'b1;
                        if (rresp != 2'b00)
                            refill_error <= 1'b1;
                        if (rlast) begin
                            rready <= 1'b0;
                            miss_flush_pending <= 1'b0;
                        end
                    end
                    if (sram_write_en) begin
                        tag_ram[victim_way][sram_addr]  <= {1'b1, req_buf_addr[31:11]};
                        data_parity_ram[victim_way][sram_addr] <= ^full_refill_line;
                        tag_parity_ram[victim_way][sram_addr]  <= ^{1'b1, req_buf_addr[31:11]};
                        plru_ram[sram_addr]             <= plru_touch(plru_rdata, victim_way);
                    end
                end
                ERROR: begin
                    req_buf_valid <= 1'b0;
                end
                CACHE_LOOKUP: begin
                    if (maint_index_invalidate) begin
                        tag_ram[maint_way][maint_index][TAG_BITS] <= 1'b0;
                        tag_parity_ram[maint_way][maint_index] <= 1'b0;
                    end else if (maint_hit_invalidate) begin
                        if (maint_hit) begin
                            tag_ram[maint_hit_way][maint_index][TAG_BITS] <= 1'b0;
                            tag_parity_ram[maint_hit_way][maint_index] <= 1'b0;
                        end
                    end else if (maint_store_tag) begin
                        // Ignore the D-cache dirty bit in TagLo[21].
                        tag_ram[maint_way][maint_index] <=
                            {maint_tag_wdata[22], maint_tag_wdata[20:0]};
                        tag_parity_ram[maint_way][maint_index] <=
                            ^{maint_tag_wdata[22], maint_tag_wdata[20:0]};
                    end else if (!maint_load_tag) begin
                        maint_error <= 1'b1;
                    end
                end
                CACHE_DONE: begin
                    // cache_op_done/cache_op_error are state-qualified outputs.
                end
                default: ;
            endcase
        end
    end

    // Extract correct word for CPU data (from the hit way)
    always @(*) begin
        cpu_rdata = 32'd0;
        if (state == LOOKUP && cache_hit)
            cpu_rdata = data_rdata[hit_way][lookup_word*32 +: 32];
        else if (state == UC_RDATA)
            cpu_rdata = rdata;
    end

    // 4-way Data SRAM macro wrappers (16,384 bits per way)
    wire data_sram_re = sram_read_en || sram_write_en;
    genvar gw;
    generate
        for (gw = 0; gw < WAYS; gw = gw + 1) begin : g_data_sram
            wire way_we = (state == REFILL) && sram_write_en && (victim_way == gw[1:0]);
            sram_sp_wrapper #(
                .DEPTH      (SETS),
                .WIDTH      (256),
                .ADDR_W     (6),
                .RESET_ZERO (1)
            ) u_data_ram (
                .clk     (clk),
                .rst_n   (rst_n),
                .re      (data_sram_re),
                .raddr   (sram_addr),
                .rdata   (data_rdata[gw]),
                .we      (way_we),
                .waddr   (sram_addr),
                .wdata   (full_refill_line),
                .c_raddr (6'd0),
                .c_rdata ()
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
            assert (state <= UC_DRAIN);
            cover (state == REFILL);
            cover (state == UC_DRAIN);
            cover (state == CACHE_DONE);
        end
        if (f_past_valid && rst_n && $past(rst_n)) begin
            if ($past(arvalid && !arready)) begin
                assert (arvalid);
                assert (araddr == $past(araddr));
            end
        end
    end
`endif

endmodule
