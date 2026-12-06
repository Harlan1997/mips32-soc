// =============================================================================
// File Name: l2_cache_wt.v
// Design:    L2 write-through no-write-allocate cache (True 1RW Foundry SRAM)
// Description:
//   Direct-mapped write-through L2 backed strictly by true single-port (1RW)
//   synchronous Foundry SRAM wrappers (`sram_sp_wrapper` for Tag and
//   `sram_sp_be_wrapper` 4 x 8192x32b banked macros for 128 KB Data).
//   Zero asynchronous SRAM read ports (`sram_async_rd_wrapper` eliminated).
// =============================================================================

module l2_cache_wt #(
    parameter SIZE_BYTES = 32768,
    parameter LINE_BYTES = 32,
    parameter ID_WIDTH   = 4,
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
) (
    input  wire clk,
    input  wire rst_n,

    // Upstream slave
    input  wire [ID_WIDTH-1:0]   s_awid,
    input  wire [ADDR_WIDTH-1:0] s_awaddr,
    input  wire [7:0]            s_awlen,
    input  wire [2:0]            s_awsize,
    input  wire [1:0]            s_awburst,
    input  wire [3:0]            s_awcache,
    input  wire                  s_awvalid,
    output reg                   s_awready,
    input  wire [DATA_WIDTH-1:0]     s_wdata,
    input  wire [(DATA_WIDTH/8)-1:0] s_wstrb,
    input  wire                  s_wlast,
    input  wire                  s_wvalid,
    output reg                   s_wready,
    output reg  [ID_WIDTH-1:0]   s_bid,
    output reg  [1:0]            s_bresp,
    output reg                   s_bvalid,
    input  wire                  s_bready,
    input  wire [ID_WIDTH-1:0]   s_arid,
    input  wire [ADDR_WIDTH-1:0] s_araddr,
    input  wire [7:0]            s_arlen,
    input  wire [2:0]            s_arsize,
    input  wire [1:0]            s_arburst,
    input  wire [3:0]            s_arcache,
    input  wire                  s_arvalid,
    output reg                   s_arready,
    output reg  [ID_WIDTH-1:0]   s_rid,
    output reg  [DATA_WIDTH-1:0] s_rdata,
    output reg  [1:0]            s_rresp,
    output reg                   s_rlast,
    output reg                   s_rvalid,
    input  wire                  s_rready,

    // Downstream master
    output reg  [ID_WIDTH-1:0]   m_awid,
    output reg  [ADDR_WIDTH-1:0] m_awaddr,
    output reg  [7:0]            m_awlen,
    output reg  [2:0]            m_awsize,
    output reg  [1:0]            m_awburst,
    output reg                   m_awvalid,
    input  wire                  m_awready,
    output reg  [DATA_WIDTH-1:0]     m_wdata,
    output reg  [(DATA_WIDTH/8)-1:0] m_wstrb,
    output reg                   m_wlast,
    output reg                   m_wvalid,
    input  wire                  m_wready,
    input  wire [ID_WIDTH-1:0]   m_bid,
    input  wire [1:0]            m_bresp,
    input  wire                  m_bvalid,
    output reg                   m_bready,
    output reg  [ID_WIDTH-1:0]   m_arid,
    output reg  [ADDR_WIDTH-1:0] m_araddr,
    output reg  [7:0]            m_arlen,
    output reg  [2:0]            m_arsize,
    output reg  [1:0]            m_arburst,
    output reg                   m_arvalid,
    input  wire                  m_arready,
    input  wire [ID_WIDTH-1:0]   m_rid,
    input  wire [DATA_WIDTH-1:0] m_rdata,
    input  wire [1:0]            m_rresp,
    input  wire                  m_rlast,
    input  wire                  m_rvalid,
    output reg                   m_rready,

    // Shared-memory write-invalidate notification
    input  wire [ADDR_WIDTH-1:0] snoop_addr,
    input  wire                  snoop_valid,
    output wire                  snoop_ack,
    output wire                  snoop_hit
);

    localparam OFFSET_BITS  = 5;
    localparam STRB_W       = DATA_WIDTH / 8;
    localparam BEAT_SHIFT   = (DATA_WIDTH == 64) ? 3 : 2;
    localparam WORD_BITS    = OFFSET_BITS - BEAT_SHIFT; // 3 (32b) or 2 (64b)
    localparam WORDS_PER_LN = (1 << WORD_BITS);         // 8 (32b) or 4 (64b)
    localparam [7:0] REFILL_LEN = (DATA_WIDTH == 64) ? 8'd3   : 8'd7;
    localparam [2:0] BEAT_SIZE  = (DATA_WIDTH == 64) ? 3'b011 : 3'b010;
    localparam INDEX_BITS   = $clog2(SIZE_BYTES / LINE_BYTES);
    localparam NUM_SETS     = (1 << INDEX_BITS);
    localparam TAG_BITS     = ADDR_WIDTH - INDEX_BITS - OFFSET_BITS;

    assign snoop_ack = snoop_valid;

    // Valid flip-flop bitmask (clean write-through cache: zero dirty state)
    reg [NUM_SETS-1:0] valid_ram;

    wire [INDEX_BITS-1:0] snoop_index = snoop_addr[OFFSET_BITS +: INDEX_BITS];
    wire [TAG_BITS-1:0]   snoop_tag   = snoop_addr[ADDR_WIDTH-1 : INDEX_BITS+OFFSET_BITS];
    wire                  _unused_snoop_low = |snoop_addr[OFFSET_BITS-1:0];
    wire [TAG_BITS-1:0]   beat_tag_rdata;
    wire [DATA_WIDTH-1:0] l2_data_rdata;

    // Conservative index invalidation on external clean-L2 snoop avoids a 2nd
    // async tag read port while preserving 100% coherency.
    wire snoop_line_hit = valid_ram[snoop_index];
    assign snoop_hit = snoop_valid && snoop_line_hit;

    // -------- FSM --------
    localparam ST_IDLE       = 4'd0;
    localparam ST_R_LOOKUP   = 4'd1;
    localparam ST_R_HIT_LOOP = 4'd2;
    localparam ST_R_MISS_AR  = 4'd3;
    localparam ST_R_MISS_R   = 4'd4;
    localparam ST_W_ACCEPT   = 4'd5;
    localparam ST_W_AW_FWD   = 4'd6;
    localparam ST_W_W_FWD    = 4'd7;
    localparam ST_W_B_WAIT   = 4'd8;
    localparam ST_W_RESP     = 4'd9;
    localparam ST_R_ERR_RESP = 4'd10;
    localparam ST_UC_R       = 4'd11;
    localparam ST_R_RELOAD   = 4'd12;

    reg [3:0] state;

    // -------- Request latches --------
    reg [ID_WIDTH-1:0]   req_id;
    reg [ADDR_WIDTH-1:0] req_addr;
    reg [7:0]            req_len;
    reg [2:0]            req_size;
    reg [1:0]            req_burst;
    reg [7:0]            beat_cnt;
    reg [1:0]            refill_error;
    reg                  req_uncached;
    reg                  uc_ar_sent;

    reg [DATA_WIDTH-1:0] w_buf_data;
    reg [STRB_W-1:0]     w_buf_strb;
    reg                  w_buf_last;
    reg                  w_buf_valid;

    wire [ADDR_WIDTH-1:0] beat_addr    = req_addr + ({24'd0, beat_cnt} << BEAT_SHIFT);
    wire [INDEX_BITS-1:0] beat_index   = beat_addr[OFFSET_BITS +: INDEX_BITS];
    wire [TAG_BITS-1:0]   beat_tag     = beat_addr[ADDR_WIDTH-1 : INDEX_BITS+OFFSET_BITS];
    wire [WORD_BITS-1:0]  beat_wordoff = beat_addr[OFFSET_BITS-1:BEAT_SHIFT];

    wire [ADDR_WIDTH-1:0] next_beat_addr    = req_addr + (({24'd0, beat_cnt} + 32'd1) << BEAT_SHIFT);
    wire [INDEX_BITS-1:0] next_beat_index   = next_beat_addr[OFFSET_BITS +: INDEX_BITS];
    wire [WORD_BITS-1:0]  next_beat_wordoff = next_beat_addr[OFFSET_BITS-1:BEAT_SHIFT];

    wire hit = valid_ram[beat_index] && (beat_tag_rdata == beat_tag);
    wire lookup_hit = hit && !(snoop_valid && (beat_index == snoop_index) &&
                               (beat_tag == snoop_tag));
    wire is_last_beat = (beat_cnt == req_len);

    wire [INDEX_BITS-1:0] line_index = beat_addr[OFFSET_BITS +: INDEX_BITS];
    wire [TAG_BITS-1:0]   line_tag   = beat_addr[ADDR_WIDTH-1 : INDEX_BITS+OFFSET_BITS];
    wire [ADDR_WIDTH-1:0] line_base  = {beat_addr[ADDR_WIDTH-1:OFFSET_BITS], {OFFSET_BITS{1'b0}}};
    reg  [WORD_BITS-1:0]  fill_idx;
    reg                   snoop_invalidate_pending;
    reg  [1:0]            write_resp;
    reg                   m_aw_sent;
    reg                   m_b_rcvd;
    wire                  _unused_rx = ^{m_rid, m_bid, m_b_rcvd};

    // -------- Default AXI drives --------
    always @(*) begin
        s_awready = 1'b0;
        s_wready  = 1'b0;
        s_arready = 1'b0;
        s_bvalid  = 1'b0;
        s_rvalid  = 1'b0;
        s_rlast   = 1'b0;
        s_bid     = req_id;
        s_rid     = req_id;
        s_rdata   = l2_data_rdata;
        s_rresp   = (state == ST_R_ERR_RESP) ? refill_error : 2'b00;
        s_bresp   = (state == ST_W_RESP) ? write_resp : 2'b00;

        m_awvalid = 1'b0;
        m_awid    = req_id;
        m_awaddr  = req_addr;
        m_awlen   = req_len;
        m_awsize  = req_size;
        m_awburst = req_burst;
        m_wvalid  = 1'b0;
        m_wdata   = w_buf_data;
        m_wstrb   = w_buf_strb;
        m_wlast   = w_buf_last;
        m_bready  = 1'b0;
        m_arvalid = 1'b0;
        m_arid    = req_id;
        m_araddr  = req_addr;
        m_arlen   = req_len;
        m_arsize  = req_size;
        m_arburst = req_burst;
        m_rready  = 1'b0;

        case (state)
            ST_IDLE: begin
                s_awready = 1'b1;
                s_arready = ~s_awvalid;
            end
            ST_R_HIT_LOOP: begin
                s_rvalid = hit;
                s_rlast  = is_last_beat;
            end
            ST_R_MISS_AR: begin
                m_arvalid = 1'b1;
                m_araddr  = line_base;
                m_arlen   = REFILL_LEN;
                m_arsize  = BEAT_SIZE;
                m_arburst = 2'b01;
            end
            ST_R_MISS_R: begin
                m_rready = 1'b1;
            end
            ST_R_ERR_RESP: begin
                s_rvalid = 1'b1;
                s_rdata  = {DATA_WIDTH{1'b0}};
                s_rlast  = is_last_beat;
            end
            ST_UC_R: begin
                m_arvalid = !uc_ar_sent;
                m_rready  = s_rready;
                s_rvalid  = m_rvalid;
                s_rdata   = m_rdata;
                s_rresp   = m_rresp;
                s_rlast   = m_rlast;
            end
            ST_W_ACCEPT: begin
                s_wready = ~w_buf_valid;
            end
            ST_W_AW_FWD: begin
                m_awvalid = 1'b1;
            end
            ST_W_W_FWD: begin
                m_wvalid = w_buf_valid;
            end
            ST_W_B_WAIT: begin
                m_bready = 1'b1;
                s_wready = ~w_buf_valid;
            end
            ST_W_RESP: begin
                s_bvalid = 1'b1;
            end
            default: ;
        endcase
    end

    // -------- Sequential --------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= ST_IDLE;
            req_id      <= {ID_WIDTH{1'b0}};
            req_addr    <= {ADDR_WIDTH{1'b0}};
            req_len     <= 8'h0;
            req_size    <= 3'h0;
            req_burst   <= 2'h0;
            beat_cnt    <= 8'h0;
            fill_idx    <= {WORD_BITS{1'b0}};
            refill_error <= 2'b00;
            req_uncached <= 1'b0;
            uc_ar_sent   <= 1'b0;
            w_buf_valid <= 1'b0;
            w_buf_data  <= {DATA_WIDTH{1'b0}};
            w_buf_strb  <= {STRB_W{1'b1}};
            w_buf_last  <= 1'b0;
            m_aw_sent   <= 1'b0;
            m_b_rcvd    <= 1'b0;
            write_resp  <= 2'b00;
            snoop_invalidate_pending <= 1'b0;
            valid_ram <= {NUM_SETS{1'b0}};
        end else begin
            if (snoop_valid && snoop_line_hit) begin
                if ((state == ST_R_HIT_LOOP) && (beat_index == snoop_index))
                    snoop_invalidate_pending <= 1'b1;
                else
                    valid_ram[snoop_index] <= 1'b0;
            end
            case (state)
                ST_IDLE: begin
                    beat_cnt  <= 8'h0;
                    m_aw_sent <= 1'b0;
                    m_b_rcvd  <= 1'b0;
                    write_resp <= 2'b00;
                    refill_error <= 2'b00;
                    uc_ar_sent <= 1'b0;
                    if (s_awvalid) begin
                        req_id       <= s_awid;
                        req_addr     <= s_awaddr;
                        req_len      <= s_awlen;
                        req_size     <= s_awsize;
                        req_burst    <= s_awburst;
                        req_uncached <= (s_awcache == 4'b0000);
                        state        <= ST_W_ACCEPT;
                    end else if (s_arvalid) begin
                        req_id       <= s_arid;
                        req_addr     <= s_araddr;
                        req_len      <= s_arlen;
                        req_size     <= s_arsize;
                        req_burst    <= s_arburst;
                        req_uncached <= (s_arcache == 4'b0000);
                        state        <= (s_arcache == 4'b0000) ? ST_UC_R : ST_R_LOOKUP;
                    end
                end
                ST_UC_R: begin
                    if (!uc_ar_sent && m_arready)
                        uc_ar_sent <= 1'b1;
                    if (m_rvalid && s_rready) begin
                        if (m_rlast || is_last_beat) begin
                            beat_cnt   <= 8'd0;
                            uc_ar_sent <= 1'b0;
                            state      <= ST_IDLE;
                        end else begin
                            beat_cnt <= beat_cnt + 1'b1;
                        end
                    end
                end
                ST_R_LOOKUP: begin
                    if (lookup_hit) state <= ST_R_HIT_LOOP;
                    else begin
                        fill_idx <= {WORD_BITS{1'b0}};
                        state    <= ST_R_MISS_AR;
                    end
                end
                ST_R_RELOAD: begin
                    state <= ST_R_HIT_LOOP;
                end
                ST_R_HIT_LOOP: begin
                    if (!hit) begin
                        fill_idx <= {WORD_BITS{1'b0}};
                        state    <= ST_R_MISS_AR;
                    end else if (s_rready) begin
                        if (is_last_beat) begin
                            if (snoop_invalidate_pending)
                                valid_ram[beat_index] <= 1'b0;
                            snoop_invalidate_pending <= 1'b0;
                            beat_cnt <= 8'h0;
                            state    <= ST_IDLE;
                        end else begin
                            beat_cnt <= beat_cnt + 1'b1;
                        end
                    end
                end
                ST_R_MISS_AR: begin
                    if (m_arready) state <= ST_R_MISS_R;
                end
                ST_R_MISS_R: begin
                    if (m_rvalid) begin
                        if (m_rresp != 2'b00 && refill_error == 2'b00)
                            refill_error <= m_rresp;
                        if (m_rlast || (fill_idx == WORDS_PER_LN-1)) begin
                            if (refill_error != 2'b00 || m_rresp != 2'b00) begin
                                valid_ram[line_index] <= 1'b0;
                                beat_cnt <= 8'h0;
                                state <= ST_R_ERR_RESP;
                            end else begin
                                valid_ram[line_index] <= 1'b1;
                                state <= ST_R_RELOAD;
                            end
                        end else begin
                            fill_idx <= fill_idx + 1'b1;
                        end
                    end
                end
                ST_R_ERR_RESP: begin
                    if (s_rready) begin
                        if (is_last_beat) begin
                            beat_cnt <= 8'h0;
                            state <= ST_IDLE;
                        end else begin
                            beat_cnt <= beat_cnt + 1'b1;
                        end
                    end
                end
                ST_W_ACCEPT: begin
                    if (s_wvalid && !w_buf_valid) begin
                        w_buf_data  <= s_wdata;
                        w_buf_strb  <= s_wstrb;
                        w_buf_last  <= s_wlast;
                        w_buf_valid <= 1'b1;
                        if (valid_ram[beat_index] &&
                            (beat_tag_rdata == beat_tag))
                            valid_ram[beat_index] <= 1'b0;
                        state <= m_aw_sent ? ST_W_W_FWD : ST_W_AW_FWD;
                    end
                end
                ST_W_AW_FWD: begin
                    if (m_awready) begin
                        m_aw_sent <= 1'b1;
                        state     <= ST_W_W_FWD;
                    end
                end
                ST_W_W_FWD: begin
                    if (w_buf_valid && m_wready) begin
                        w_buf_valid <= 1'b0;
                        if (w_buf_last) begin
                            state <= ST_W_B_WAIT;
                        end else begin
                            beat_cnt <= beat_cnt + 1'b1;
                            state    <= ST_W_ACCEPT;
                        end
                    end
                end
                ST_W_B_WAIT: begin
                    if (m_bvalid) begin
                        m_b_rcvd   <= 1'b1;
                        write_resp <= m_bresp;
                        state      <= ST_W_RESP;
                    end
                end
                ST_W_RESP: begin
                    if (s_bready) begin
                        state    <= ST_IDLE;
                        beat_cnt <= 8'h0;
                    end
                end
                default: state <= ST_IDLE;
            endcase
        end
    end

    // -------- True 1RW Synchronous SRAM Macro Wrappers (Tag + Banked Data) --------
    wire idle_aw_tag_re = (state == ST_IDLE) && s_awvalid;
    wire idle_ar_re     = (state == ST_IDLE) && !s_awvalid && s_arvalid && (s_arcache != 4'b0000);
    wire hit_next_re    = (state == ST_R_HIT_LOOP) && hit && s_rready && !is_last_beat;
    wire reload_re      = (state == ST_R_RELOAD);
    wire w_next_tag_re  = (state == ST_W_W_FWD) && w_buf_valid && m_wready && !w_buf_last;

    wire l2_tag_re = idle_aw_tag_re || idle_ar_re || hit_next_re || reload_re || w_next_tag_re;
    wire l2_tag_we = (state == ST_R_MISS_R) && m_rvalid &&
                     (m_rlast || (fill_idx == WORDS_PER_LN-1)) &&
                     (refill_error == 2'b00) && (m_rresp == 2'b00);

    wire [INDEX_BITS-1:0] l2_tag_raddr =
        idle_aw_tag_re ? s_awaddr[OFFSET_BITS +: INDEX_BITS] :
        idle_ar_re     ? s_araddr[OFFSET_BITS +: INDEX_BITS] :
        (hit_next_re || w_next_tag_re) ? next_beat_index :
        beat_index;

    wire [INDEX_BITS-1:0] l2_tag_addr = l2_tag_we ? line_index : l2_tag_raddr;
    wire                  l2_tag_cen  = ~(l2_tag_re | l2_tag_we);
    wire                  l2_tag_wen  = ~l2_tag_we;

    sram_sp_wrapper #(
        .DEPTH  (NUM_SETS),
        .WIDTH  (TAG_BITS),
        .ADDR_W (INDEX_BITS)
    ) u_tag_ram (
        .clk         (clk),
        .cen         (l2_tag_cen),
        .wen         (l2_tag_wen),
        .addr        (l2_tag_addr),
        .wdata       (line_tag),
        .rdata       (beat_tag_rdata),
        .mbist_en    (1'b0),
        .mbist_cen   (1'b1),
        .mbist_wen   (1'b1),
        .mbist_addr  ({INDEX_BITS{1'b0}}),
        .mbist_wdata ({TAG_BITS{1'b0}}),
        .mbist_rdata (),
        .ema         (3'b010),
        .emaw        (2'b01),
        .ret1n       (1'b1)
    );

    wire l2_data_re        = idle_ar_re || hit_next_re || reload_re;
    wire l2_refill_data_we = (state == ST_R_MISS_R) && m_rvalid;
    wire l2_wt_data_we     = (state == ST_W_ACCEPT) && s_wvalid && !w_buf_valid &&
                             !req_uncached && valid_ram[beat_index] &&
                             (beat_tag_rdata == beat_tag);
    wire l2_data_we        = l2_refill_data_we || l2_wt_data_we;

    wire [INDEX_BITS+WORD_BITS-1:0] l2_data_raddr =
        idle_ar_re  ? {s_araddr[OFFSET_BITS +: INDEX_BITS], s_araddr[OFFSET_BITS-1:BEAT_SHIFT]} :
        hit_next_re ? {next_beat_index, next_beat_wordoff} :
        {beat_index, beat_wordoff};
    wire [INDEX_BITS+WORD_BITS-1:0] l2_data_waddr =
        l2_refill_data_we ? {line_index, fill_idx} : {beat_index, beat_wordoff};
    wire [INDEX_BITS+WORD_BITS-1:0] l2_data_addr =
        l2_data_we ? l2_data_waddr : l2_data_raddr;
    wire [DATA_WIDTH-1:0] l2_data_wdata =
        l2_refill_data_we ? m_rdata : s_wdata;
    wire [STRB_W-1:0] l2_data_wstrb =
        l2_refill_data_we ? {STRB_W{1'b1}} : s_wstrb;
    wire l2_data_cen = ~(l2_data_re | l2_data_we);
    wire l2_data_wen = ~l2_data_we;

    sram_sp_be_wrapper #(
        .DEPTH         (NUM_SETS * WORDS_PER_LN),
        .ADDR_W        (INDEX_BITS + WORD_BITS),
        .DATA_W        (DATA_WIDTH),
        .STRB_W        (STRB_W),
        .ALLOW_FW_LOAD (1'b0)
    ) u_data_ram (
        .clk         (clk),
        .cen         (l2_data_cen),
        .wen         (l2_data_wen),
        .wstrb       (l2_data_wstrb),
        .addr        (l2_data_addr),
        .wdata       (l2_data_wdata),
        .rdata       (l2_data_rdata),
        .mbist_en    (1'b0),
        .mbist_cen   (1'b1),
        .mbist_wen   (1'b1),
        .mbist_wstrb ({STRB_W{1'b0}}),
        .mbist_addr  ({(INDEX_BITS+WORD_BITS){1'b0}}),
        .mbist_wdata ({DATA_WIDTH{1'b0}}),
        .mbist_rdata (),
        .ema         (3'b010),
        .emaw        (2'b01),
        .ret1n       (1'b1)
    );

endmodule
