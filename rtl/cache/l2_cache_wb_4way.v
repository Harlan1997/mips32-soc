// =============================================================================
// File Name: l2_cache_wb_4way.v
// Design:    4-Way Set-Associative Write-Back L2 Cache (True 1RW Foundry SRAM)
// Description:
//   Pure-synthesizable 4-way set-associative write-back, write-allocate L2
//   cache strictly backed by true single-port (1RW) synchronous Foundry SRAM
//   wrappers (4 x sram_sp_wrapper for Tag, 4 x sram_sp_be_wrapper for Data).
//   - Supports DATA_WIDTH = 32 (8 beats/line) or 64 (4 beats/line).
//   - Tree-PLRU (3-bit/set) replacement policy.
//   - Write hits absorb directly into L2 with zero downstream memory traffic.
//   - Dirty victim eviction automatically writes back full 32B line before refill.
//   - Uncached accesses (awcache/arcache == 4'b0000) bypass transparently.
// =============================================================================

module l2_cache_wb_4way #(
    parameter integer SIZE_BYTES = 131072, // 128 KB default (4 ways x 1024 sets x 32B)
    parameter integer LINE_BYTES = 32,
    parameter integer ID_WIDTH   = 4,
    parameter integer ADDR_WIDTH = 32,
    parameter integer DATA_WIDTH = 32
) (
    input  wire                      clk,
    input  wire                      rst_n,
    input  wire                      mbist_mode,

    // Upstream AXI4 Slave
    input  wire [ID_WIDTH-1:0]       s_awid,
    input  wire [ADDR_WIDTH-1:0]     s_awaddr,
    input  wire [7:0]                s_awlen,
    input  wire [2:0]                s_awsize,
    input  wire [1:0]                s_awburst,
    input  wire [3:0]                s_awcache,
    input  wire                      s_awvalid,
    output reg                       s_awready,
    input  wire [DATA_WIDTH-1:0]     s_wdata,
    input  wire [(DATA_WIDTH/8)-1:0] s_wstrb,
    input  wire                      s_wlast,
    input  wire                      s_wvalid,
    output reg                       s_wready,
    output reg  [ID_WIDTH-1:0]       s_bid,
    output reg  [1:0]                s_bresp,
    output reg                       s_bvalid,
    input  wire                      s_bready,
    input  wire [ID_WIDTH-1:0]       s_arid,
    input  wire [ADDR_WIDTH-1:0]     s_araddr,
    input  wire [7:0]                s_arlen,
    input  wire [2:0]                s_arsize,
    input  wire [1:0]                s_arburst,
    input  wire [3:0]                s_arcache,
    input  wire                      s_arvalid,
    output reg                       s_arready,
    output reg  [ID_WIDTH-1:0]       s_rid,
    output reg  [DATA_WIDTH-1:0]     s_rdata,
    output reg  [1:0]                s_rresp,
    output reg                       s_rlast,
    output reg                       s_rvalid,
    input  wire                      s_rready,

    // Downstream AXI4 Master
    output reg  [ID_WIDTH-1:0]       m_awid,
    output reg  [ADDR_WIDTH-1:0]     m_awaddr,
    output reg  [7:0]                m_awlen,
    output reg  [2:0]                m_awsize,
    output reg  [1:0]                m_awburst,
    output reg                       m_awvalid,
    input  wire                      m_awready,
    output reg  [DATA_WIDTH-1:0]     m_wdata,
    output reg  [(DATA_WIDTH/8)-1:0] m_wstrb,
    output reg                       m_wlast,
    output reg                       m_wvalid,
    input  wire                      m_wready,
    input  wire [ID_WIDTH-1:0]       m_bid,
    input  wire [1:0]                m_bresp,
    input  wire                      m_bvalid,
    output reg                       m_bready,
    output reg  [ID_WIDTH-1:0]       m_arid,
    output reg  [ADDR_WIDTH-1:0]     m_araddr,
    output reg  [7:0]                m_arlen,
    output reg  [2:0]                m_arsize,
    output reg  [1:0]                m_arburst,
    output reg                       m_arvalid,
    input  wire                      m_arready,
    input  wire [ID_WIDTH-1:0]       m_rid,
    input  wire [DATA_WIDTH-1:0]     m_rdata,
    input  wire [1:0]                m_rresp,
    input  wire                      m_rlast,
    input  wire                      m_rvalid,
    output reg                       m_rready,

    // Coherency snoop invalidate
    input  wire [ADDR_WIDTH-1:0]     snoop_addr,
    input  wire                      snoop_valid,
    output wire                      snoop_ack,
    output wire                      snoop_hit
);

    localparam integer WAYS         = 4;
    localparam integer OFFSET_BITS  = 5;
    localparam integer STRB_W       = DATA_WIDTH / 8;
    localparam integer BEAT_SHIFT   = (DATA_WIDTH == 64) ? 3 : 2;
    localparam integer WORD_BITS    = OFFSET_BITS - BEAT_SHIFT; // 3 (32b) or 2 (64b)
    localparam integer WORDS_PER_LN = (1 << WORD_BITS);         // 8 (32b) or 4 (64b)
    localparam [7:0]   LINE_LEN     = (DATA_WIDTH == 64) ? 8'd3   : 8'd7;
    localparam [2:0]   LINE_SIZE    = (DATA_WIDTH == 64) ? 3'b011 : 3'b010;
    localparam integer NUM_SETS     = SIZE_BYTES / (WAYS * LINE_BYTES);
    localparam integer INDEX_BITS   = $clog2(NUM_SETS);
    localparam integer TAG_BITS     = ADDR_WIDTH - INDEX_BITS - OFFSET_BITS;

    // =========================================================================
    // Per-Way Metadata (FF bitmasks: valid, dirty, 3-bit tree-PLRU)
    // =========================================================================
    reg [NUM_SETS-1:0] valid_arr [0:3];
    reg [NUM_SETS-1:0] dirty_arr [0:3];
    reg [2:0]          plru_arr  [0:NUM_SETS-1];

    wire [INDEX_BITS-1:0] snoop_index = snoop_addr[OFFSET_BITS +: INDEX_BITS];
    wire _unused_snoop = &{1'b0, snoop_addr[ADDR_WIDTH-1:INDEX_BITS+OFFSET_BITS],
                           snoop_addr[OFFSET_BITS-1:0], m_bid, m_rid};
    assign snoop_ack = snoop_valid;
    assign snoop_hit = snoop_valid && (valid_arr[0][snoop_index] | valid_arr[1][snoop_index] |
                                       valid_arr[2][snoop_index] | valid_arr[3][snoop_index]);

    // =========================================================================
    // FSM States
    // =========================================================================
    localparam [3:0] ST_IDLE       = 4'd0;
    localparam [3:0] ST_LOOKUP     = 4'd1;
    localparam [3:0] ST_RD_HIT     = 4'd2;
    localparam [3:0] ST_WR_DATA    = 4'd3;
    localparam [3:0] ST_WR_RESP    = 4'd4;
    localparam [3:0] ST_EVICT_RD   = 4'd5;
    localparam [3:0] ST_EVICT_AW   = 4'd6;
    localparam [3:0] ST_EVICT_W    = 4'd7;
    localparam [3:0] ST_EVICT_B    = 4'd8;
    localparam [3:0] ST_REFILL_AR  = 4'd9;
    localparam [3:0] ST_REFILL_R   = 4'd10;
    localparam [3:0] ST_RELOAD     = 4'd11;
    localparam [3:0] ST_UC_RD      = 4'd12;
    localparam [3:0] ST_UC_WR_AW   = 4'd13;
    localparam [3:0] ST_UC_WR_W    = 4'd14;
    localparam [3:0] ST_UC_WR_B    = 4'd15;

    reg [3:0]            state;
    reg                  req_is_write;
    reg [ID_WIDTH-1:0]   req_id;
    reg [ADDR_WIDTH-1:0] req_addr;
    reg [7:0]            req_len;
    reg [2:0]            req_size;
    reg [1:0]            req_burst;
    reg [7:0]            beat_cnt;
    reg [WORD_BITS-1:0]  line_beat;
    reg [1:0]            active_way;
    reg [TAG_BITS-1:0]   evict_tag;
    reg [DATA_WIDTH-1:0] evict_buf [0:WORDS_PER_LN-1];
    reg                  uc_ar_sent;
    reg                  req_uncached;
    reg [ADDR_WIDTH-1:0] uc_scan_addr;
    reg [ADDR_WIDTH-1:0] uc_end_addr;
    reg [1:0]            resp_err;

    wire [ADDR_WIDTH-1:0] beat_addr    = req_addr + ({24'd0, beat_cnt} << req_size);
    wire [ADDR_WIDTH-1:0] lookup_addr  = req_uncached ? uc_scan_addr : beat_addr;
    wire [INDEX_BITS-1:0] beat_index   = lookup_addr[OFFSET_BITS +: INDEX_BITS];
    wire [TAG_BITS-1:0]   beat_tag     = lookup_addr[ADDR_WIDTH-1 : INDEX_BITS+OFFSET_BITS];
    wire [WORD_BITS-1:0]  beat_wordoff = beat_addr[OFFSET_BITS-1:BEAT_SHIFT];
    wire                  uc_more_lines = req_uncached &&
                                          (uc_scan_addr[ADDR_WIDTH-1:OFFSET_BITS] < uc_end_addr[ADDR_WIDTH-1:OFFSET_BITS]);
    wire [ADDR_WIDTH-1:0] uc_next_line  = {uc_scan_addr[ADDR_WIDTH-1:OFFSET_BITS] + 1'b1, {OFFSET_BITS{1'b0}}};

    wire [ADDR_WIDTH-1:0] next_beat_addr    = req_addr + (({24'd0, beat_cnt} + 32'd1) << req_size);
    wire [INDEX_BITS-1:0] next_beat_index   = next_beat_addr[OFFSET_BITS +: INDEX_BITS];
    wire [WORD_BITS-1:0]  next_beat_wordoff = next_beat_addr[OFFSET_BITS-1:BEAT_SHIFT];

    wire [ADDR_WIDTH-1:0] line_base    = {beat_addr[ADDR_WIDTH-1:OFFSET_BITS], {OFFSET_BITS{1'b0}}};
    wire                  is_last_beat = (beat_cnt == req_len);

    // =========================================================================
    // 4-Way True 1RW Synchronous SRAM Wrappers (Tag + Data)
    // =========================================================================
    wire [TAG_BITS-1:0]   tag_rdata  [0:3];
    wire [DATA_WIDTH-1:0] data_rdata [0:3];

    wire [3:0] way_hit_vec;
    assign way_hit_vec[0] = valid_arr[0][beat_index] && (tag_rdata[0] == beat_tag);
    assign way_hit_vec[1] = valid_arr[1][beat_index] && (tag_rdata[1] == beat_tag);
    assign way_hit_vec[2] = valid_arr[2][beat_index] && (tag_rdata[2] == beat_tag);
    assign way_hit_vec[3] = valid_arr[3][beat_index] && (tag_rdata[3] == beat_tag);

    wire       any_hit = |way_hit_vec;
    wire [1:0] hit_way = way_hit_vec[0] ? 2'd0 :
                         way_hit_vec[1] ? 2'd1 :
                         way_hit_vec[2] ? 2'd2 : 2'd3;

    // Victim selection: prefer invalid way first, else tree-PLRU
    wire [2:0] cur_plru = plru_arr[beat_index];
    wire [1:0] plru_way = cur_plru[0] ? (cur_plru[2] ? 2'd3 : 2'd2) :
                                        (cur_plru[1] ? 2'd1 : 2'd0);
    wire [1:0] vic_way  = !valid_arr[0][beat_index] ? 2'd0 :
                          !valid_arr[1][beat_index] ? 2'd1 :
                          !valid_arr[2][beat_index] ? 2'd2 :
                          !valid_arr[3][beat_index] ? 2'd3 : plru_way;

    // Next PLRU value after accessing way `w` (point tree bits AWAY from `w`)
    function [2:0] next_plru;
        input [2:0] old_p;
        input [1:0] w;
        begin
            next_plru = old_p;
            case (w)
                2'd0: begin next_plru[0] = 1'b1; next_plru[1] = 1'b1; end
                2'd1: begin next_plru[0] = 1'b1; next_plru[1] = 1'b0; end
                2'd2: begin next_plru[0] = 1'b0; next_plru[2] = 1'b1; end
                2'd3: begin next_plru[0] = 1'b0; next_plru[2] = 1'b0; end
            endcase
        end
    endfunction

    // SRAM read/write enables (lookup tag on ALL requests so uncached/DMA
    // transactions maintain coherency against dirty L2 lines)
    wire idle_aw_c = (state == ST_IDLE) && s_awvalid;
    wire idle_ar_c = (state == ST_IDLE) && !s_awvalid && s_arvalid;
    wire rd_next   = (state == ST_RD_HIT) && s_rready && !is_last_beat;
    wire wr_next   = (state == ST_WR_DATA) && s_wvalid && !s_wlast && !is_last_beat;
    wire refill_we = (state == ST_REFILL_R) && m_rvalid;
    wire refill_tag_we = refill_we && (m_rlast || (line_beat == WORDS_PER_LN - 1));
    wire wr_hit_we = (state == ST_WR_DATA) && s_wvalid;

    wire evict_hit_uc = req_uncached && any_hit && dirty_arr[hit_way][beat_index];
    wire evict_re  = (state == ST_LOOKUP &&
                      (evict_hit_uc || (!req_uncached && !any_hit && valid_arr[vic_way][beat_index] && dirty_arr[vic_way][beat_index]))) ||
                     (state == ST_EVICT_RD && (line_beat < WORDS_PER_LN - 1));

    wire uc_next_tag_re = (state == ST_LOOKUP && req_uncached && !evict_hit_uc && uc_more_lines) ||
                          (state == ST_EVICT_B && m_bvalid && req_uncached && uc_more_lines);

    wire [INDEX_BITS-1:0] tag_addr_mux =
        refill_tag_we  ? beat_index :
        idle_aw_c      ? s_awaddr[OFFSET_BITS +: INDEX_BITS] :
        idle_ar_c      ? s_araddr[OFFSET_BITS +: INDEX_BITS] :
        uc_next_tag_re ? uc_next_line[OFFSET_BITS +: INDEX_BITS] :
        (rd_next || wr_next) ? next_beat_index : beat_index;

    wire [INDEX_BITS+WORD_BITS-1:0] data_addr_mux =
        refill_we ? {beat_index, line_beat} :
        wr_hit_we ? {beat_index, beat_wordoff} :
        (state == ST_LOOKUP && (evict_hit_uc || (!req_uncached && !any_hit))) ? {beat_index, {WORD_BITS{1'b0}}} :
        (state == ST_EVICT_RD) ? {beat_index, line_beat + {{(WORD_BITS-1){1'b0}}, 1'b1}} :
        idle_ar_c ? {s_araddr[OFFSET_BITS +: INDEX_BITS], s_araddr[OFFSET_BITS-1:BEAT_SHIFT]} :
        rd_next   ? {next_beat_index, next_beat_wordoff} :
                    {beat_index, beat_wordoff};

    wire [DATA_WIDTH-1:0] data_wdata_mux = refill_we ? m_rdata : s_wdata;
    wire [STRB_W-1:0]     data_wstrb_mux = refill_we ? {STRB_W{1'b1}} : s_wstrb;

    genvar gw;
    generate
        for (gw = 0; gw < 4; gw = gw + 1) begin : g_way
            wire w_tag_we  = refill_tag_we && (active_way == gw[1:0]);
            wire w_tag_re  = idle_aw_c || idle_ar_c || uc_next_tag_re || rd_next || wr_next || (state == ST_RELOAD);
            wire w_data_we = (refill_we || wr_hit_we) && (active_way == gw[1:0]);
            wire w_data_re = idle_ar_c || rd_next || (state == ST_RELOAD) ||
                             (evict_re && ((state == ST_LOOKUP) ? ((req_uncached ? hit_way : vic_way) == gw[1:0]) : (active_way == gw[1:0])));

            sram_sp_wrapper #(
                .DEPTH  (NUM_SETS),
                .WIDTH  (TAG_BITS),
                .ADDR_W (INDEX_BITS)
            ) u_tag_ram (
                .clk(clk), .cen(~(w_tag_re | w_tag_we)), .wen(~w_tag_we),
                .addr(tag_addr_mux), .wdata(beat_tag), .rdata(tag_rdata[gw]),
                .mbist_en(mbist_mode), .mbist_cen(1'b1), .mbist_wen(1'b1),
                .mbist_addr({INDEX_BITS{1'b0}}), .mbist_wdata({TAG_BITS{1'b0}}), .mbist_rdata(),
                .ema(3'b010), .emaw(2'b01), .ret1n(1'b1)
            );

            sram_sp_be_wrapper #(
                .DEPTH         (NUM_SETS * WORDS_PER_LN),
                .ADDR_W        (INDEX_BITS + WORD_BITS),
                .DATA_W        (DATA_WIDTH),
                .STRB_W        (STRB_W),
                .ALLOW_FW_LOAD (1'b0)
            ) u_data_ram (
                .clk(clk), .cen(~(w_data_re | w_data_we)), .wen(~w_data_we),
                .wstrb(data_wstrb_mux), .addr(data_addr_mux), .wdata(data_wdata_mux),
                .rdata(data_rdata[gw]),
                .mbist_en(mbist_mode), .mbist_cen(1'b1), .mbist_wen(1'b1),
                .mbist_wstrb({STRB_W{1'b0}}), .mbist_addr({(INDEX_BITS+WORD_BITS){1'b0}}),
                .mbist_wdata({DATA_WIDTH{1'b0}}), .mbist_rdata(),
                .ema(3'b010), .emaw(2'b01), .ret1n(1'b1)
            );
        end
    endgenerate

    // =========================================================================
    // AXI4 Combinational Outputs
    // =========================================================================
    always @(*) begin
        s_awready = 1'b0; s_wready = 1'b0; s_bvalid = 1'b0;
        s_bid     = req_id; s_bresp = resp_err;
        s_arready = 1'b0; s_rvalid = 1'b0; s_rlast  = 1'b0;
        s_rid     = req_id; s_rdata = data_rdata[active_way]; s_rresp = resp_err;

        m_awvalid = 1'b0; m_awid = req_id;
        m_awaddr  = {evict_tag, beat_index, {OFFSET_BITS{1'b0}}};
        m_awlen   = LINE_LEN; m_awsize = LINE_SIZE; m_awburst = 2'b01;
        m_wvalid  = 1'b0; m_wdata = evict_buf[line_beat]; m_wstrb = {STRB_W{1'b1}};
        m_wlast   = (line_beat == WORDS_PER_LN - 1);
        m_bready  = 1'b0;

        m_arvalid = 1'b0; m_arid = req_id;
        m_araddr  = line_base; m_arlen = LINE_LEN; m_arsize = LINE_SIZE; m_arburst = 2'b01;
        m_rready  = 1'b0;

        case (state)
            ST_IDLE: begin
                s_awready = 1'b1;
                s_arready = ~s_awvalid;
            end
            ST_RD_HIT: begin
                s_rvalid = 1'b1;
                s_rlast  = is_last_beat;
                s_rdata  = data_rdata[active_way];
            end
            ST_WR_DATA: begin
                s_wready = 1'b1;
            end
            ST_WR_RESP: begin
                s_bvalid = 1'b1;
            end
            ST_EVICT_AW: begin
                m_awvalid = 1'b1;
            end
            ST_EVICT_W: begin
                m_wvalid = 1'b1;
            end
            ST_EVICT_B: begin
                m_bready = 1'b1;
            end
            ST_REFILL_AR: begin
                m_arvalid = 1'b1;
            end
            ST_REFILL_R: begin
                m_rready = 1'b1;
            end
            ST_UC_RD: begin
                m_arvalid = !uc_ar_sent;
                m_araddr  = req_addr;
                m_arlen   = req_len;
                m_arsize  = req_size;
                m_arburst = req_burst;
                m_rready  = s_rready;
                s_rvalid  = m_rvalid;
                s_rdata   = m_rdata;
                s_rresp   = m_rresp;
                s_rlast   = m_rlast;
            end
            ST_UC_WR_AW: begin
                m_awvalid = 1'b1;
                m_awaddr  = req_addr;
                m_awlen   = req_len;
                m_awsize  = req_size;
                m_awburst = req_burst;
            end
            ST_UC_WR_W: begin
                m_wvalid = s_wvalid;
                s_wready = m_wready;
                m_wdata  = s_wdata;
                m_wstrb  = s_wstrb;
                m_wlast  = s_wlast;
            end
            ST_UC_WR_B: begin
                m_bready = s_bready;
                s_bvalid = m_bvalid;
                s_bresp  = m_bresp;
            end
            default: ;
        endcase
    end

    // =========================================================================
    // Sequential Control & Metadata Update
    // =========================================================================
    integer si;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= ST_IDLE;
            req_is_write <= 1'b0;
            req_id       <= {ID_WIDTH{1'b0}};
            req_addr     <= {ADDR_WIDTH{1'b0}};
            req_len      <= 8'd0;
            req_size     <= 3'd2;
            req_burst    <= 2'b01;
            beat_cnt     <= 8'd0;
            line_beat    <= {WORD_BITS{1'b0}};
            active_way   <= 2'd0;
            evict_tag    <= {TAG_BITS{1'b0}};
            uc_ar_sent   <= 1'b0;
            req_uncached <= 1'b0;
            uc_scan_addr <= {ADDR_WIDTH{1'b0}};
            uc_end_addr  <= {ADDR_WIDTH{1'b0}};
            resp_err     <= 2'b00;
            for (si = 0; si < 4; si = si + 1) begin
                valid_arr[si] <= {NUM_SETS{1'b0}};
                dirty_arr[si] <= {NUM_SETS{1'b0}};
            end
            for (si = 0; si < NUM_SETS; si = si + 1) begin
                plru_arr[si] <= 3'b000;
            end
            for (si = 0; si < WORDS_PER_LN; si = si + 1) begin
                evict_buf[si] <= {DATA_WIDTH{1'b0}};
            end
        end else begin
            // External snoop invalidation (clears clean lines in matching set)
            if (snoop_valid) begin
                for (si = 0; si < 4; si = si + 1) begin
                    if (!dirty_arr[si][snoop_index]) begin
                        valid_arr[si][snoop_index] <= 1'b0;
                    end
                end
            end

            case (state)
                ST_IDLE: begin
                    beat_cnt   <= 8'd0;
                    line_beat  <= {WORD_BITS{1'b0}};
                    uc_ar_sent <= 1'b0;
                    resp_err   <= 2'b00;
                    if (s_awvalid) begin
                        req_is_write <= 1'b1;
                        req_uncached <= (s_awcache == 4'b0000);
                        uc_scan_addr <= s_awaddr;
                        uc_end_addr  <= (s_awburst == 2'b00) ? s_awaddr : (s_awaddr + ({24'd0, s_awlen} << s_awsize));
                        req_id       <= s_awid;
                        req_addr     <= s_awaddr;
                        req_len      <= s_awlen;
                        req_size     <= s_awsize;
                        req_burst    <= s_awburst;
                        state        <= ST_LOOKUP;
                    end else if (s_arvalid) begin
                        req_is_write <= 1'b0;
                        req_uncached <= (s_arcache == 4'b0000);
                        uc_scan_addr <= s_araddr;
                        uc_end_addr  <= (s_arburst == 2'b00) ? s_araddr : (s_araddr + ({24'd0, s_arlen} << s_arsize));
                        req_id       <= s_arid;
                        req_addr     <= s_araddr;
                        req_len      <= s_arlen;
                        req_size     <= s_arsize;
                        req_burst    <= s_arburst;
                        state        <= ST_LOOKUP;
                    end
                end

                ST_LOOKUP: begin
                    if (req_uncached) begin
                        line_beat <= {WORD_BITS{1'b0}};
                        if (any_hit && dirty_arr[hit_way][beat_index]) begin
                            // Flush dirty L2 line before bypassing to DRAM so uncached/DMA
                            // reads see fresh data and uncached/DMA writes never go stale.
                            active_way <= hit_way;
                            evict_tag  <= tag_rdata[hit_way];
                            state      <= ST_EVICT_RD;
                        end else begin
                            if (any_hit && req_is_write) begin
                                valid_arr[hit_way][beat_index] <= 1'b0;
                            end
                            if (uc_more_lines) begin
                                uc_scan_addr <= uc_next_line;
                                state        <= ST_LOOKUP;
                            end else begin
                                state <= req_is_write ? ST_UC_WR_AW : ST_UC_RD;
                            end
                        end
                    end else if (any_hit) begin
                        active_way           <= hit_way;
                        plru_arr[beat_index] <= next_plru(cur_plru, hit_way);
                        state                <= req_is_write ? ST_WR_DATA : ST_RD_HIT;
                    end else begin
                        active_way <= vic_way;
                        line_beat  <= {WORD_BITS{1'b0}};
                        if (valid_arr[vic_way][beat_index] && dirty_arr[vic_way][beat_index]) begin
                            evict_tag <= tag_rdata[vic_way];
                            state     <= ST_EVICT_RD;
                        end else begin
                            state <= ST_REFILL_AR;
                        end
                    end
                end

                ST_EVICT_RD: begin
                    evict_buf[line_beat] <= data_rdata[active_way];
                    if (line_beat == WORDS_PER_LN - 1) begin
                        line_beat <= {WORD_BITS{1'b0}};
                        state     <= ST_EVICT_AW;
                    end else begin
                        line_beat <= line_beat + {{(WORD_BITS-1){1'b0}}, 1'b1};
                    end
                end

                ST_EVICT_AW: begin
                    if (m_awready) begin
                        line_beat <= {WORD_BITS{1'b0}};
                        state     <= ST_EVICT_W;
                    end
                end

                ST_EVICT_W: begin
                    if (m_wready) begin
                        if (line_beat == WORDS_PER_LN - 1) begin
                            state <= ST_EVICT_B;
                        end else begin
                            line_beat <= line_beat + {{(WORD_BITS-1){1'b0}}, 1'b1};
                        end
                    end
                end

                ST_EVICT_B: begin
                    if (m_bvalid) begin
                        dirty_arr[active_way][beat_index] <= 1'b0;
                        line_beat <= {WORD_BITS{1'b0}};
                        if (req_uncached) begin
                            if (req_is_write) begin
                                valid_arr[active_way][beat_index] <= 1'b0;
                            end
                            if (uc_more_lines) begin
                                uc_scan_addr <= uc_next_line;
                                state        <= ST_LOOKUP;
                            end else begin
                                state <= req_is_write ? ST_UC_WR_AW : ST_UC_RD;
                            end
                        end else begin
                            state <= ST_REFILL_AR;
                        end
                    end
                end

                ST_REFILL_AR: begin
                    if (m_arready) begin
                        line_beat <= {WORD_BITS{1'b0}};
                        state     <= ST_REFILL_R;
                    end
                end

                ST_REFILL_R: begin
                    if (m_rvalid) begin
                        if (m_rresp != 2'b00) resp_err <= m_rresp;
                        if (m_rlast || (line_beat == WORDS_PER_LN - 1)) begin
                            valid_arr[active_way][beat_index] <= 1'b1;
                            dirty_arr[active_way][beat_index] <= 1'b0;
                            plru_arr[beat_index]              <= next_plru(cur_plru, active_way);
                            state                             <= ST_RELOAD;
                        end else begin
                            line_beat <= line_beat + {{(WORD_BITS-1){1'b0}}, 1'b1};
                        end
                    end
                end

                ST_RELOAD: begin
                    state <= req_is_write ? ST_WR_DATA : ST_RD_HIT;
                end

                ST_RD_HIT: begin
                    if (s_rready) begin
                        if (is_last_beat) begin
                            beat_cnt <= 8'd0;
                            state    <= ST_IDLE;
                        end else begin
                            beat_cnt <= beat_cnt + 8'd1;
                            // If burst crosses a cacheline boundary, re-lookup next line
                            if (next_beat_addr[ADDR_WIDTH-1:OFFSET_BITS] != beat_addr[ADDR_WIDTH-1:OFFSET_BITS]) begin
                                state <= ST_LOOKUP;
                            end
                        end
                    end
                end

                ST_WR_DATA: begin
                    if (s_wvalid) begin
                        dirty_arr[active_way][beat_index] <= 1'b1;
                        if (s_wlast || is_last_beat) begin
                            beat_cnt <= 8'd0;
                            state    <= ST_WR_RESP;
                        end else begin
                            beat_cnt <= beat_cnt + 8'd1;
                            if (next_beat_addr[ADDR_WIDTH-1:OFFSET_BITS] != beat_addr[ADDR_WIDTH-1:OFFSET_BITS]) begin
                                state <= ST_LOOKUP;
                            end
                        end
                    end
                end

                ST_WR_RESP: begin
                    if (s_bready) begin
                        state <= ST_IDLE;
                    end
                end

                ST_UC_RD: begin
                    if (!uc_ar_sent && m_arready) uc_ar_sent <= 1'b1;
                    if (m_rvalid && s_rready && m_rlast) begin
                        uc_ar_sent <= 1'b0;
                        state      <= ST_IDLE;
                    end
                end

                ST_UC_WR_AW: begin
                    if (m_awready) state <= ST_UC_WR_W;
                end

                ST_UC_WR_W: begin
                    if (s_wvalid && m_wready && s_wlast) state <= ST_UC_WR_B;
                end

                ST_UC_WR_B: begin
                    if (m_bvalid && s_bready) state <= ST_IDLE;
                end

                default: state <= ST_IDLE;
            endcase
        end
    end

endmodule
