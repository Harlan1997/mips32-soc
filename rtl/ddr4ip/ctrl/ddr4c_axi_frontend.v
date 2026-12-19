`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_axi_frontend
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : Multi-Port AXI4 Slave with Weighted QoS/Aging Arbiter, Burst Split/
//           Pack, Narrow/Unaligned Support, Error Checks, Atomic ECC RMW, and
//           Read Reorder Buffer
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_axi_frontend #(
    parameter NUM_PORTS      = 2,
    parameter AXI_ID_W       = 4,
    parameter AXI_ADDR_W     = 32,
    parameter AXI_DATA_W     = 64,
    parameter DQ_WIDTH       = 32,
    parameter CMD_Q_DEPTH    = 8,
    parameter TAG_W          = 4,
    parameter USED_ADDR_BITS = 32,
    parameter LINE_ADDR_W    = AXI_ADDR_W - ((DQ_WIDTH == 64) ? 6 : 5)
) (
    input  wire                                  clk,
    input  wire                                  rst_n,

    // Status & Config
    input  wire                                  st_init_done,
    input  wire                                  cfg_ecc_en,
    input  wire                                  cfg_bc4_en,
    input  wire [7:0]                            cfg_p0_weight,
    input  wire [7:0]                            cfg_p1_weight,
    input  wire [7:0]                            cfg_age_limit,

    // Multi-Port AXI4 Slave Interface (packed buses)
    input  wire [NUM_PORTS*AXI_ID_W-1:0]         s_axi_awid,
    input  wire [NUM_PORTS*AXI_ADDR_W-1:0]       s_axi_awaddr,
    input  wire [NUM_PORTS*8-1:0]                s_axi_awlen,
    input  wire [NUM_PORTS*3-1:0]                s_axi_awsize,
    input  wire [NUM_PORTS*2-1:0]                s_axi_awburst,
    input  wire [NUM_PORTS*4-1:0]                s_axi_awqos,
    input  wire [NUM_PORTS-1:0]                  s_axi_awvalid,
    output reg  [NUM_PORTS-1:0]                  s_axi_awready,

    input  wire [NUM_PORTS*AXI_DATA_W-1:0]       s_axi_wdata,
    input  wire [NUM_PORTS*(AXI_DATA_W/8)-1:0]   s_axi_wstrb,
    input  wire [NUM_PORTS-1:0]                  s_axi_wlast,
    input  wire [NUM_PORTS-1:0]                  s_axi_wvalid,
    output reg  [NUM_PORTS-1:0]                  s_axi_wready,

    output reg  [NUM_PORTS*AXI_ID_W-1:0]         s_axi_bid,
    output reg  [NUM_PORTS*2-1:0]                s_axi_bresp,
    output reg  [NUM_PORTS-1:0]                  s_axi_bvalid,
    input  wire [NUM_PORTS-1:0]                  s_axi_bready,

    input  wire [NUM_PORTS*AXI_ID_W-1:0]         s_axi_arid,
    input  wire [NUM_PORTS*AXI_ADDR_W-1:0]       s_axi_araddr,
    input  wire [NUM_PORTS*8-1:0]                s_axi_arlen,
    input  wire [NUM_PORTS*3-1:0]                s_axi_arsize,
    input  wire [NUM_PORTS*2-1:0]                s_axi_arburst,
    input  wire [NUM_PORTS*4-1:0]                s_axi_arqos,
    input  wire [NUM_PORTS-1:0]                  s_axi_arvalid,
    output reg  [NUM_PORTS-1:0]                  s_axi_arready,

    output reg  [NUM_PORTS*AXI_ID_W-1:0]         s_axi_rid,
    output reg  [NUM_PORTS*AXI_DATA_W-1:0]       s_axi_rdata,
    output reg  [NUM_PORTS*2-1:0]                s_axi_rresp,
    output reg  [NUM_PORTS-1:0]                  s_axi_rlast,
    output reg  [NUM_PORTS-1:0]                  s_axi_rvalid,
    input  wire [NUM_PORTS-1:0]                  s_axi_rready,

    // Command Queue Push Interface
    output reg                                   req_valid,
    input  wire                                  req_ready,
    output reg                                   req_is_write,
    output reg                                   req_is_bc4,
    output reg                                   req_is_rmw_rd,
    output reg  [LINE_ADDR_W-1:0]                req_addr,
    output reg  [1:0]                            req_port_id,
    output reg  [AXI_ID_W-1:0]                   req_axi_id,
    output reg  [TAG_W-1:0]                      req_rd_tag,
    output reg  [8*DQ_WIDTH-1:0]                 req_wdata,
    output reg  [DQ_WIDTH-1:0]                   req_wstrb,

    // Read Return Interface (from ECC decoder)
    input  wire                                  rd_ret_valid,
    input  wire                                  rd_ret_is_rmw,
    input  wire                                  rd_ret_is_scrub,
    input  wire [TAG_W-1:0]                      rd_ret_tag,
    input  wire [8*DQ_WIDTH-1:0]                 rd_ret_data,
    input  wire                                  rd_ret_dbe
);

    localparam AXI_STRB_W = AXI_DATA_W / 8;
    localparam AXI_OFF_W  = (AXI_STRB_W == 16) ? 4 : ((AXI_STRB_W == 8) ? 3 : 2);
    localparam [2:0] MAX_SIZE = (AXI_STRB_W == 16) ? 3'd4 : ((AXI_STRB_W == 8) ? 3'd3 : 3'd2);
    localparam BL8_BYTES  = DQ_WIDTH;
    localparam BL8_SHIFT  = (DQ_WIDTH == 64) ? 6 : 5;
    localparam BL8_BITS   = 8 * DQ_WIDTH;
    localparam RD_SLOTS   = CMD_Q_DEPTH;
    localparam SLOT_W     = (RD_SLOTS <= 4) ? 2 : ((RD_SLOTS <= 8) ? 3 : 4);
    localparam PORT_W     = (NUM_PORTS <= 2) ? 1 : 2;

    localparam [1:0] RESP_OKAY   = 2'b00;
    localparam [1:0] RESP_SLVERR = 2'b10;
    localparam [1:0] RESP_DECERR = 2'b11;

    // Helper: compute next AXI beat address for INCR/single-beat FIXED
    function [AXI_ADDR_W-1:0] next_axi_addr;
        input [AXI_ADDR_W-1:0] cur;
        input [2:0]            sz;
        reg   [AXI_ADDR_W-1:0] step;
        reg   [AXI_ADDR_W-1:0] mask;
        begin
            step = {{(AXI_ADDR_W-1){1'b0}}, 1'b1} << sz;
            mask = ~(step - {{(AXI_ADDR_W-1){1'b0}}, 1'b1});
            next_axi_addr = (cur & mask) + step;
        end
    endfunction

    // Helper: AXI protocol + 4KB boundary + OOB check
    function [1:0] check_axi_err;
        input [11:0]           addr_lo;
        input [7:0]            len;
        input [2:0]            sz;
        input [1:0]            burst;
        input                  oob;
        reg   [12:0]           tot_bytes;
        reg                    bad_burst;
        reg                    bad_size;
        reg                    bad_4k;
        begin
            bad_burst = (burst == 2'b10) || (burst == 2'b11) || ((burst == 2'b00) && (len != 8'd0));
            bad_size  = (sz > MAX_SIZE);
            tot_bytes = ({5'd0, len} + 13'd1) << sz;
            bad_4k    = !bad_size && (({1'b0, addr_lo} + tot_bytes) > 13'h1000);
            if (oob) begin
                check_axi_err = RESP_DECERR;
            end else if (bad_burst || bad_size || bad_4k) begin
                check_axi_err = RESP_SLVERR;
            end else begin
                check_axi_err = RESP_OKAY;
            end
        end
    endfunction

    //--------------------------------------------------------------------------
    // Weighted QoS + Starvation-Aging Arbiters (AW and AR)
    //--------------------------------------------------------------------------
    reg [7:0] aw_age [0:NUM_PORTS-1];
    reg [7:0] ar_age [0:NUM_PORTS-1];
    reg [1:0] aw_rr_ptr;
    reg [1:0] ar_rr_ptr;

    reg       aw_arb_valid;
    reg [1:0] aw_arb_port;
    reg       ar_arb_valid;
    reg [1:0] ar_arb_port;

    integer p, idx_p;
    reg       best_aw_urg;
    reg [8:0] best_aw_score;
    reg       best_ar_urg;
    reg [8:0] best_ar_score;
    reg [1:0] cand_p;
    reg       cand_urg;
    reg [7:0] cand_weight;
    reg [8:0] cand_score;

    function [1:0] int_to_2b;
        /* verilator lint_off UNUSEDSIGNAL */
        input [31:0] val;
        /* verilator lint_on UNUSEDSIGNAL */
        begin
            int_to_2b = val[1:0];
        end
    endfunction

    function [SLOT_W-1:0] int_to_slot;
        /* verilator lint_off UNUSEDSIGNAL */
        input [31:0] val;
        /* verilator lint_on UNUSEDSIGNAL */
        begin
            int_to_slot = val[SLOT_W-1:0];
        end
    endfunction

    always @(*) begin
        aw_arb_valid  = 1'b0;
        aw_arb_port   = 2'd0;
        best_aw_urg   = 1'b0;
        best_aw_score = 9'd0;

        for (p = 0; p < NUM_PORTS; p = p + 1) begin
            idx_p       = (p + {30'd0, aw_rr_ptr}) % NUM_PORTS;
            cand_p      = int_to_2b(idx_p & 32'hFFFF_FFFF);
            cand_urg    = (aw_age[idx_p] >= cfg_age_limit);
            cand_weight = (cand_p == 2'd0) ? cfg_p0_weight : ((cand_p == 2'd1) ? cfg_p1_weight : 8'd4);
            cand_score  = {5'd0, s_axi_awqos[idx_p*4 +: 4]} + {1'b0, cand_weight};
            if (s_axi_awvalid[idx_p]) begin
                if (!aw_arb_valid ||
                    (cand_urg && !best_aw_urg) ||
                    ((cand_urg == best_aw_urg) && (cand_score > best_aw_score))) begin
                    aw_arb_valid  = 1'b1;
                    aw_arb_port   = cand_p;
                    best_aw_urg   = cand_urg;
                    best_aw_score = cand_score;
                end
            end
        end

        ar_arb_valid  = 1'b0;
        ar_arb_port   = 2'd0;
        best_ar_urg   = 1'b0;
        best_ar_score = 9'd0;

        for (p = 0; p < NUM_PORTS; p = p + 1) begin
            idx_p       = (p + {30'd0, ar_rr_ptr}) % NUM_PORTS;
            cand_p      = int_to_2b(idx_p & 32'hFFFF_FFFF);
            cand_urg    = (ar_age[idx_p] >= cfg_age_limit);
            cand_weight = (cand_p == 2'd0) ? cfg_p0_weight : ((cand_p == 2'd1) ? cfg_p1_weight : 8'd4);
            cand_score  = {5'd0, s_axi_arqos[idx_p*4 +: 4]} + {1'b0, cand_weight};
            if (s_axi_arvalid[idx_p]) begin
                if (!ar_arb_valid ||
                    (cand_urg && !best_ar_urg) ||
                    ((cand_urg == best_ar_urg) && (cand_score > best_ar_score))) begin
                    ar_arb_valid  = 1'b1;
                    ar_arb_port   = cand_p;
                    best_ar_urg   = cand_urg;
                    best_ar_score = cand_score;
                end
            end
        end
    end

    wire aw_addr_oob;
    wire ar_addr_oob;
    generate
        if (AXI_ADDR_W > USED_ADDR_BITS) begin : gen_oob_chk
            assign aw_addr_oob = |s_axi_awaddr[aw_arb_port*AXI_ADDR_W + USED_ADDR_BITS +: (AXI_ADDR_W - USED_ADDR_BITS)];
            assign ar_addr_oob = |s_axi_araddr[ar_arb_port*AXI_ADDR_W + USED_ADDR_BITS +: (AXI_ADDR_W - USED_ADDR_BITS)];
        end else begin : gen_no_oob_chk
            assign aw_addr_oob = 1'b0;
            assign ar_addr_oob = 1'b0;
        end
    endgenerate

    //--------------------------------------------------------------------------
    // Write Path FSM (with Atomic ECC RMW)
    //--------------------------------------------------------------------------
    localparam [2:0] WR_IDLE        = 3'd0;
    localparam [2:0] WR_DATA        = 3'd1;
    localparam [2:0] WR_RMW_RD_REQ  = 3'd2;
    localparam [2:0] WR_RMW_RD_WAIT = 3'd3;
    localparam [2:0] WR_CMD_PUSH    = 3'd4;
    localparam [2:0] WR_ERR_DRAIN   = 3'd5;
    localparam [2:0] WR_RESP        = 3'd6;

    reg [2:0]            wr_state;
    reg [1:0]            wr_port;
    reg [AXI_ID_W-1:0]   wr_id;
    reg [AXI_ADDR_W-1:0] wr_cur_addr;
    reg [LINE_ADDR_W-1:0] wr_issue_addr;
    reg [7:0]            wr_rem_beats;
    reg [2:0]            wr_size;
    reg [1:0]            wr_resp;
    reg                  wr_more_beats;
    reg [BL8_BITS-1:0]   wr_bl8_data;
    reg [BL8_BYTES-1:0]  wr_bl8_strb;

    wire [AXI_DATA_W-1:0] cur_wdata = s_axi_wdata[wr_port*AXI_DATA_W +: AXI_DATA_W];
    wire [AXI_STRB_W-1:0] cur_wstrb = s_axi_wstrb[wr_port*AXI_STRB_W +: AXI_STRB_W];
    wire                  cur_wval  = s_axi_wvalid[wr_port[PORT_W-1:0]];
    wire                  cur_wlast = s_axi_wlast[wr_port[PORT_W-1:0]];

    // Merge incoming AXI W beat into BL8 line buffer
    reg [BL8_BITS-1:0]  merged_wdata;
    reg [BL8_BYTES-1:0] merged_wstrb;
    wire [BL8_SHIFT-AXI_OFF_W-1:0] wr_sub_word = wr_cur_addr[BL8_SHIFT-1:AXI_OFF_W];

    integer b_k;
    always @(*) begin
        merged_wdata = wr_bl8_data;
        merged_wstrb = wr_bl8_strb;
        for (b_k = 0; b_k < AXI_STRB_W; b_k = b_k + 1) begin
            if (cur_wstrb[b_k]) begin
                merged_wdata[({{(32-BL8_SHIFT){1'b0}}, wr_sub_word, {AXI_OFF_W{1'b0}}} + b_k)*8 +: 8] = cur_wdata[b_k*8 +: 8];
                merged_wstrb[{{(32-BL8_SHIFT){1'b0}}, wr_sub_word, {AXI_OFF_W{1'b0}}} + b_k]          = 1'b1;
            end
        end
    end

    wire [AXI_ADDR_W-1:0] wr_next_addr = next_axi_addr(wr_cur_addr, wr_size);
    wire wr_last_beat  = (wr_rem_beats == 8'd0);
    wire wr_cross_bl8  = (wr_next_addr[AXI_ADDR_W-1:BL8_SHIFT] != wr_cur_addr[AXI_ADDR_W-1:BL8_SHIFT]);
    wire wr_need_rmw   = cfg_ecc_en && (|merged_wstrb) && !(&merged_wstrb);

    wire wr_wants_req  = (wr_state == WR_RMW_RD_REQ) || (wr_state == WR_CMD_PUSH);
    reg  wr_req_grant;

    //--------------------------------------------------------------------------
    // Read Issue FSM + Reorder Buffer + Read Response FSM
    //--------------------------------------------------------------------------
    localparam [0:0] RI_IDLE  = 1'b0;
    localparam [0:0] RI_ISSUE = 1'b1;

    reg                  ri_state;
    reg [1:0]            ri_port;
    reg [AXI_ID_W-1:0]   ri_id;
    reg [AXI_ADDR_W-1:0] ri_cur_addr;
    reg [7:0]            ri_rem_beats;
    reg [2:0]            ri_size;

    // Read Reorder Data Buffer (indexed by rd_tag 0..RD_SLOTS-1)
    reg [RD_SLOTS-1:0]   rb_alloc;
    reg [RD_SLOTS-1:0]   rb_done;
    reg [RD_SLOTS-1:0]   rb_dbe;
    reg [BL8_BITS-1:0]   rb_data [0:RD_SLOTS-1];

    // Read Transaction FIFO (in-order per accepted AR)
    reg [1:0]            rt_port [0:RD_SLOTS-1];
    reg [AXI_ID_W-1:0]   rt_id   [0:RD_SLOTS-1];
    reg [AXI_ADDR_W-1:0] rt_addr [0:RD_SLOTS-1];
    reg [7:0]            rt_len  [0:RD_SLOTS-1];
    reg [2:0]            rt_size [0:RD_SLOTS-1];
    reg [1:0]            rt_err  [0:RD_SLOTS-1];
    reg [SLOT_W-1:0]     rt_wptr;
    reg [SLOT_W-1:0]     rt_rptr;
    reg [SLOT_W:0]       rt_cnt;

    // Read Line-Tag FIFO (maps each BL8 line of active reads to its rb_slot)
    reg [SLOT_W-1:0]     rl_tag  [0:RD_SLOTS-1];
    reg [SLOT_W-1:0]     rl_wptr;
    reg [SLOT_W-1:0]     rl_rptr;
    reg [SLOT_W:0]       rl_cnt;

    // Find free rb_slot
    wire rb_has_free = !(&rb_alloc);
    reg [SLOT_W-1:0] rb_free_idx;
    integer s_i;
    always @(*) begin
        rb_free_idx = {SLOT_W{1'b0}};
        for (s_i = RD_SLOTS - 1; s_i >= 0; s_i = s_i - 1) begin
            if (!rb_alloc[s_i]) begin
                rb_free_idx = int_to_slot(s_i & 32'hFFFF_FFFF);
            end
        end
    end

    wire rt_has_space = (rt_cnt < RD_SLOTS[SLOT_W:0]);
    wire rd_wants_req = (ri_state == RI_ISSUE) && rb_has_free;
    reg  rd_req_grant;

    // Compute how many beats in current BL8 line for RI_ISSUE
    // Advance ri_cur_addr across all beats within the current BL8 line in one shot or beat-by-beat
    // Beat-by-beat advancement in RI_ISSUE is 1 cycle per BL8 line when AXI_DATA_W == BL8, or
    // we compute the last beat in this BL8 line cleanly:
    wire [LINE_ADDR_W-1:0] ri_line_addr = ri_cur_addr[AXI_ADDR_W-1:BL8_SHIFT];
    // Aligned offset within BL8 line so unaligned start beat counts exact beats in this line
    wire [BL8_SHIFT-1:0]  ri_size_mask     = ~(({{(BL8_SHIFT-1){1'b0}}, 1'b1} << ri_size) - {{(BL8_SHIFT-1){1'b0}}, 1'b1});
    wire [BL8_SHIFT-1:0]  ri_aligned_off   = ri_cur_addr[BL8_SHIFT-1:0] & ri_size_mask;
    wire [BL8_SHIFT:0]    ri_bytes_in_line = BL8_BYTES[BL8_SHIFT:0] - {1'b0, ri_aligned_off};
    wire [8:0]            ri_beats_in_line = {{(8-BL8_SHIFT){1'b0}}, ri_bytes_in_line} >> ri_size;
    wire [7:0]            ri_step_beats    = (({1'b0, ri_rem_beats} + 9'd1) <= ri_beats_in_line) ?
                                             (ri_rem_beats + 8'd1) :
                                             ri_beats_in_line[7:0];
    wire                  ri_last_line     = ({1'b0, ri_step_beats} >= ({1'b0, ri_rem_beats} + 9'd1));
    wire [LINE_ADDR_W-1:0] ri_next_line_addr = ri_line_addr + {{(LINE_ADDR_W-1){1'b0}}, 1'b1};
    wire [8:0]            ri_end_byte      = {{(9-BL8_SHIFT){1'b0}}, ri_aligned_off} + ({1'b0, ri_step_beats} << ri_size);
    wire                  ri_fits_bc4      = (ri_end_byte <= (BL8_BYTES[8:0] >> 1));

    //--------------------------------------------------------------------------
    // Arbiter between Write Path and Read Path for Command Queue Push
    //--------------------------------------------------------------------------
    reg rw_push_rr;

    always @(*) begin
        wr_req_grant  = 1'b0;
        rd_req_grant  = 1'b0;
        req_valid     = 1'b0;
        req_is_write  = 1'b0;
        req_is_bc4    = 1'b0;
        req_is_rmw_rd = 1'b0;
        req_addr      = {LINE_ADDR_W{1'b0}};
        req_port_id   = 2'd0;
        req_axi_id    = {AXI_ID_W{1'b0}};
        req_rd_tag    = {TAG_W{1'b0}};
        req_wdata     = wr_bl8_data;
        req_wstrb     = wr_bl8_strb;

        if (wr_wants_req && (!rd_wants_req || !rw_push_rr)) begin
            wr_req_grant  = req_ready;
            req_valid     = 1'b1;
            req_is_write  = (wr_state == WR_CMD_PUSH);
            req_is_rmw_rd = (wr_state == WR_RMW_RD_REQ);
            req_is_bc4    = cfg_bc4_en && !cfg_ecc_en &&
                            (wr_bl8_strb[BL8_BYTES-1 : BL8_BYTES/2] == {(BL8_BYTES/2){1'b0}});
            req_addr      = wr_issue_addr;
            req_port_id   = wr_port;
            req_axi_id    = wr_id;
            req_rd_tag    = {TAG_W{1'b0}};
        end else if (rd_wants_req) begin
            rd_req_grant  = req_ready;
            req_valid     = 1'b1;
            req_is_write  = 1'b0;
            req_is_rmw_rd = 1'b0;
            req_is_bc4    = cfg_bc4_en && !cfg_ecc_en && ri_fits_bc4;
            req_addr      = ri_line_addr;
            req_port_id   = ri_port;
            req_axi_id    = ri_id;
            req_rd_tag    = {{(TAG_W-SLOT_W){1'b0}}, rb_free_idx};
        end
    end

    //--------------------------------------------------------------------------
    // Read Response FSM (strict in-order per Read Txn FIFO)
    //--------------------------------------------------------------------------
    localparam [1:0] RR_IDLE = 2'd0;
    localparam [1:0] RR_DATA = 2'd1;
    localparam [1:0] RR_ERR  = 2'd2;

    reg [1:0]            rr_state;
    reg [1:0]            rr_port;
    reg [AXI_ID_W-1:0]   rr_id;
    reg [AXI_ADDR_W-1:0] rr_cur_addr;
    reg [7:0]            rr_rem_beats;
    reg [2:0]            rr_size;
    reg [1:0]            rr_err;

    wire [SLOT_W-1:0]     rr_head_tag  = rl_tag[rl_rptr];
    wire                  rr_line_rdy  = (rl_cnt != {(SLOT_W+1){1'b0}}) && rb_done[rr_head_tag];
    wire [AXI_ADDR_W-1:0] rr_next_addr = next_axi_addr(rr_cur_addr, rr_size);
    wire                  rr_last_beat = (rr_rem_beats == 8'd0);
    wire                  rr_cross_bl8 = (rr_next_addr[AXI_ADDR_W-1:BL8_SHIFT] != rr_cur_addr[AXI_ADDR_W-1:BL8_SHIFT]);
    wire [BL8_SHIFT-AXI_OFF_W-1:0] rr_sub_word = rr_cur_addr[BL8_SHIFT-1:AXI_OFF_W];

    reg [AXI_DATA_W-1:0]  rr_beat_data;
    always @(*) begin
        rr_beat_data = {AXI_DATA_W{1'b0}};
        for (b_k = 0; b_k < AXI_STRB_W; b_k = b_k + 1) begin
            rr_beat_data[b_k*8 +: 8] = rb_data[rr_head_tag][({{(32-BL8_SHIFT){1'b0}}, rr_sub_word, {AXI_OFF_W{1'b0}}} + b_k)*8 +: 8];
        end
    end

    //--------------------------------------------------------------------------
    // AXI Output Handshakes
    //--------------------------------------------------------------------------
    wire aw_accept = st_init_done && (wr_state == WR_IDLE) && aw_arb_valid;
    wire ar_accept = st_init_done && (ri_state == RI_IDLE) && ar_arb_valid && rt_has_space;
    wire rr_fire   = ((rr_state == RR_DATA) && rr_line_rdy && s_axi_rready[rr_port[PORT_W-1:0]]) ||
                     ((rr_state == RR_ERR)  && s_axi_rready[rr_port[PORT_W-1:0]]);
    wire rl_pop    = (rr_state == RR_DATA) && rr_line_rdy && s_axi_rready[rr_port[PORT_W-1:0]] && (rr_last_beat || rr_cross_bl8);
    wire rt_pop    = (rr_state == RR_IDLE) && (rt_cnt != {(SLOT_W+1){1'b0}});

    always @(*) begin
        s_axi_awready = {NUM_PORTS{1'b0}};
        s_axi_wready  = {NUM_PORTS{1'b0}};
        s_axi_bid     = {(NUM_PORTS*AXI_ID_W){1'b0}};
        s_axi_bresp   = {(NUM_PORTS*2){1'b0}};
        s_axi_bvalid  = {NUM_PORTS{1'b0}};

        s_axi_arready = {NUM_PORTS{1'b0}};
        s_axi_rid     = {(NUM_PORTS*AXI_ID_W){1'b0}};
        s_axi_rdata   = {(NUM_PORTS*AXI_DATA_W){1'b0}};
        s_axi_rresp   = {(NUM_PORTS*2){1'b0}};
        s_axi_rlast   = {NUM_PORTS{1'b0}};
        s_axi_rvalid  = {NUM_PORTS{1'b0}};

        if (aw_accept) begin
            s_axi_awready[aw_arb_port[PORT_W-1:0]] = 1'b1;
        end
        if ((wr_state == WR_DATA) || (wr_state == WR_ERR_DRAIN)) begin
            s_axi_wready[wr_port[PORT_W-1:0]] = 1'b1;
        end
        if (wr_state == WR_RESP) begin
            s_axi_bvalid[wr_port[PORT_W-1:0]]         = 1'b1;
            s_axi_bid[wr_port*AXI_ID_W +: AXI_ID_W]   = wr_id;
            s_axi_bresp[wr_port*2 +: 2]               = wr_resp;
        end

        if (ar_accept) begin
            s_axi_arready[ar_arb_port[PORT_W-1:0]] = 1'b1;
        end
        if ((rr_state == RR_DATA) && rr_line_rdy) begin
            s_axi_rvalid[rr_port[PORT_W-1:0]]           = 1'b1;
            s_axi_rid[rr_port*AXI_ID_W +: AXI_ID_W]     = rr_id;
            s_axi_rdata[rr_port*AXI_DATA_W +: AXI_DATA_W] = rr_beat_data;
            s_axi_rresp[rr_port*2 +: 2]                 = rb_dbe[rr_head_tag] ? RESP_SLVERR : RESP_OKAY;
            s_axi_rlast[rr_port[PORT_W-1:0]]            = rr_last_beat;
        end else if (rr_state == RR_ERR) begin
            s_axi_rvalid[rr_port[PORT_W-1:0]]           = 1'b1;
            s_axi_rid[rr_port*AXI_ID_W +: AXI_ID_W]     = rr_id;
            s_axi_rdata[rr_port*AXI_DATA_W +: AXI_DATA_W] = {AXI_DATA_W{1'b0}};
            s_axi_rresp[rr_port*2 +: 2]                 = rr_err;
            s_axi_rlast[rr_port[PORT_W-1:0]]            = rr_last_beat;
        end
    end

    //--------------------------------------------------------------------------
    // Sequential State Updates
    //--------------------------------------------------------------------------
    wire [1:0] aw_err_chk = check_axi_err(
        s_axi_awaddr[aw_arb_port*AXI_ADDR_W +: 12],
        s_axi_awlen[aw_arb_port*8 +: 8],
        s_axi_awsize[aw_arb_port*3 +: 3],
        s_axi_awburst[aw_arb_port*2 +: 2],
        aw_addr_oob
    );

    wire [1:0] ar_err_chk = check_axi_err(
        s_axi_araddr[ar_arb_port*AXI_ADDR_W +: 12],
        s_axi_arlen[ar_arb_port*8 +: 8],
        s_axi_arsize[ar_arb_port*3 +: 3],
        s_axi_arburst[ar_arb_port*2 +: 2],
        ar_addr_oob
    );

    integer m_i;

    always @(posedge clk) begin
        if (!rst_n) begin
            aw_rr_ptr     <= 2'd0;
            ar_rr_ptr     <= 2'd0;
            rw_push_rr    <= 1'b0;
            for (p = 0; p < NUM_PORTS; p = p + 1) begin
                aw_age[p] <= 8'd0;
                ar_age[p] <= 8'd0;
            end

            wr_state      <= WR_IDLE;
            wr_port       <= 2'd0;
            wr_id         <= {AXI_ID_W{1'b0}};
            wr_cur_addr   <= {AXI_ADDR_W{1'b0}};
            wr_issue_addr <= {LINE_ADDR_W{1'b0}};
            wr_rem_beats  <= 8'd0;
            wr_size       <= 3'd0;
            wr_resp       <= RESP_OKAY;
            wr_more_beats <= 1'b0;
            wr_bl8_data   <= {BL8_BITS{1'b0}};
            wr_bl8_strb   <= {BL8_BYTES{1'b0}};

            ri_state      <= RI_IDLE;
            ri_port       <= 2'd0;
            ri_id         <= {AXI_ID_W{1'b0}};
            ri_cur_addr   <= {AXI_ADDR_W{1'b0}};
            ri_rem_beats  <= 8'd0;
            ri_size       <= 3'd0;

            rb_alloc      <= {RD_SLOTS{1'b0}};
            rb_done       <= {RD_SLOTS{1'b0}};
            rb_dbe        <= {RD_SLOTS{1'b0}};
            rt_wptr       <= {SLOT_W{1'b0}};
            rt_rptr       <= {SLOT_W{1'b0}};
            rt_cnt        <= {(SLOT_W+1){1'b0}};
            rl_wptr       <= {SLOT_W{1'b0}};
            rl_rptr       <= {SLOT_W{1'b0}};
            rl_cnt        <= {(SLOT_W+1){1'b0}};

            for (s_i = 0; s_i < RD_SLOTS; s_i = s_i + 1) begin
                rb_data[s_i] <= {BL8_BITS{1'b0}};
                rt_port[s_i] <= 2'd0;
                rt_id[s_i]   <= {AXI_ID_W{1'b0}};
                rt_addr[s_i] <= {AXI_ADDR_W{1'b0}};
                rt_len[s_i]  <= 8'd0;
                rt_size[s_i] <= 3'd0;
                rt_err[s_i]  <= RESP_OKAY;
                rl_tag[s_i]  <= {SLOT_W{1'b0}};
            end

            rr_state      <= RR_IDLE;
            rr_port       <= 2'd0;
            rr_id         <= {AXI_ID_W{1'b0}};
            rr_cur_addr   <= {AXI_ADDR_W{1'b0}};
            rr_rem_beats  <= 8'd0;
            rr_size       <= 3'd0;
            rr_err        <= RESP_OKAY;
        end else begin
            // Port starvation aging
            for (p = 0; p < NUM_PORTS; p = p + 1) begin
                if (s_axi_awvalid[p] && !s_axi_awready[p]) begin
                    if (aw_age[p] != 8'hFF) aw_age[p] <= aw_age[p] + 8'd1;
                end else begin
                    aw_age[p] <= 8'd0;
                end
                if (s_axi_arvalid[p] && !s_axi_arready[p]) begin
                    if (ar_age[p] != 8'hFF) ar_age[p] <= ar_age[p] + 8'd1;
                end else begin
                    ar_age[p] <= 8'd0;
                end
            end

            if (wr_req_grant) rw_push_rr <= 1'b1;
            else if (rd_req_grant) rw_push_rr <= 1'b0;

            //--- Write FSM ---
            case (wr_state)
                default: begin // WR_IDLE
                    if (aw_accept) begin
                        aw_rr_ptr     <= (({1'b0, aw_arb_port} + 3'd1) >= NUM_PORTS[2:0]) ? 2'd0 : (aw_arb_port + 2'd1);
                        wr_port       <= aw_arb_port;
                        wr_id         <= s_axi_awid[aw_arb_port*AXI_ID_W +: AXI_ID_W];
                        wr_cur_addr   <= s_axi_awaddr[aw_arb_port*AXI_ADDR_W +: AXI_ADDR_W];
                        wr_rem_beats  <= s_axi_awlen[aw_arb_port*8 +: 8];
                        wr_size       <= s_axi_awsize[aw_arb_port*3 +: 3];
                        wr_resp       <= aw_err_chk;
                        wr_bl8_data   <= {BL8_BITS{1'b0}};
                        wr_bl8_strb   <= {BL8_BYTES{1'b0}};
                        wr_state      <= (aw_err_chk != RESP_OKAY) ? WR_ERR_DRAIN : WR_DATA;
                    end
                end

                WR_ERR_DRAIN: begin
                    if (cur_wval) begin
                        if (wr_last_beat) begin
                            wr_state <= WR_RESP;
                        end else begin
                            wr_rem_beats <= wr_rem_beats - 8'd1;
                        end
                    end
                end

                WR_DATA: begin
                    if (cur_wval) begin
                        wr_bl8_data <= merged_wdata;
                        wr_bl8_strb <= merged_wstrb;
                        wr_cur_addr <= wr_next_addr;
                        if (cur_wlast != wr_last_beat) begin
                            wr_resp <= RESP_SLVERR;
                        end
                        if (!wr_last_beat) begin
                            wr_rem_beats <= wr_rem_beats - 8'd1;
                        end
                        if (wr_last_beat || wr_cross_bl8) begin
                            wr_issue_addr <= wr_cur_addr[AXI_ADDR_W-1:BL8_SHIFT];
                            wr_more_beats <= !wr_last_beat;
                            wr_state      <= wr_need_rmw ? WR_RMW_RD_REQ : WR_CMD_PUSH;
                        end
                    end
                end

                WR_RMW_RD_REQ: begin
                    if (wr_req_grant) begin
                        wr_state <= WR_RMW_RD_WAIT;
                    end
                end

                WR_RMW_RD_WAIT: begin
                    if (rd_ret_valid && rd_ret_is_rmw) begin
                        for (m_i = 0; m_i < BL8_BYTES; m_i = m_i + 1) begin
                            if (!wr_bl8_strb[m_i]) begin
                                wr_bl8_data[m_i*8 +: 8] <= rd_ret_data[m_i*8 +: 8];
                            end
                        end
                        wr_bl8_strb <= {BL8_BYTES{1'b1}};
                        if (rd_ret_dbe) begin
                            wr_resp <= RESP_SLVERR;
                        end
                        wr_state <= WR_CMD_PUSH;
                    end
                end

                WR_CMD_PUSH: begin
                    if (wr_req_grant) begin
                        wr_bl8_data <= {BL8_BITS{1'b0}};
                        wr_bl8_strb <= {BL8_BYTES{1'b0}};
                        wr_state    <= wr_more_beats ? WR_DATA : WR_RESP;
                    end
                end

                WR_RESP: begin
                    if (s_axi_bready[wr_port[PORT_W-1:0]]) begin
                        wr_state <= WR_IDLE;
                    end
                end
            endcase

            //--- Read Issue FSM ---
            case (ri_state)
                default: begin // RI_IDLE
                    if (ar_accept) begin
                        ar_rr_ptr        <= (({1'b0, ar_arb_port} + 3'd1) >= NUM_PORTS[2:0]) ? 2'd0 : (ar_arb_port + 2'd1);
                        rt_port[rt_wptr] <= ar_arb_port;
                        rt_id[rt_wptr]   <= s_axi_arid[ar_arb_port*AXI_ID_W +: AXI_ID_W];
                        rt_addr[rt_wptr] <= s_axi_araddr[ar_arb_port*AXI_ADDR_W +: AXI_ADDR_W];
                        rt_len[rt_wptr]  <= s_axi_arlen[ar_arb_port*8 +: 8];
                        rt_size[rt_wptr] <= s_axi_arsize[ar_arb_port*3 +: 3];
                        rt_err[rt_wptr]  <= ar_err_chk;
                        rt_wptr          <= rt_wptr + {{(SLOT_W-1){1'b0}}, 1'b1};

                        if (ar_err_chk == RESP_OKAY) begin
                            ri_port      <= ar_arb_port;
                            ri_id        <= s_axi_arid[ar_arb_port*AXI_ID_W +: AXI_ID_W];
                            ri_cur_addr  <= s_axi_araddr[ar_arb_port*AXI_ADDR_W +: AXI_ADDR_W];
                            ri_rem_beats <= s_axi_arlen[ar_arb_port*8 +: 8];
                            ri_size      <= s_axi_arsize[ar_arb_port*3 +: 3];
                            ri_state     <= RI_ISSUE;
                        end
                    end
                end

                RI_ISSUE: begin
                    if (rd_req_grant) begin
                        rb_alloc[rb_free_idx] <= 1'b1;
                        rb_done[rb_free_idx]  <= 1'b0;
                        rl_tag[rl_wptr]       <= rb_free_idx;
                        rl_wptr               <= rl_wptr + {{(SLOT_W-1){1'b0}}, 1'b1};

                        if (ri_last_line) begin
                            ri_state <= RI_IDLE;
                        end else begin
                            ri_cur_addr  <= {ri_next_line_addr, {BL8_SHIFT{1'b0}}};
                            ri_rem_beats <= ri_rem_beats - ri_step_beats;
                        end
                    end
                end
            endcase

            //--- Read Data Return Capture ---
            if (rd_ret_valid && !rd_ret_is_rmw && !rd_ret_is_scrub) begin
                rb_data[rd_ret_tag[SLOT_W-1:0]] <= rd_ret_data;
                rb_dbe[rd_ret_tag[SLOT_W-1:0]]  <= rd_ret_dbe;
                rb_done[rd_ret_tag[SLOT_W-1:0]] <= 1'b1;
            end

            //--- Read Response FSM ---
            case (rr_state)
                default: begin // RR_IDLE
                    if (rt_pop) begin
                        rr_port      <= rt_port[rt_rptr];
                        rr_id        <= rt_id[rt_rptr];
                        rr_cur_addr  <= rt_addr[rt_rptr];
                        rr_rem_beats <= rt_len[rt_rptr];
                        rr_size      <= rt_size[rt_rptr];
                        rr_err       <= rt_err[rt_rptr];
                        rt_rptr      <= rt_rptr + {{(SLOT_W-1){1'b0}}, 1'b1};
                        rr_state     <= (rt_err[rt_rptr] != RESP_OKAY) ? RR_ERR : RR_DATA;
                    end
                end

                RR_DATA: begin
                    if (rr_fire) begin
                        if (rl_pop) begin
                            rb_alloc[rr_head_tag] <= 1'b0;
                            rb_done[rr_head_tag]  <= 1'b0;
                            rl_rptr               <= rl_rptr + {{(SLOT_W-1){1'b0}}, 1'b1};
                        end
                        if (rr_last_beat) begin
                            rr_state <= RR_IDLE;
                        end else begin
                            rr_cur_addr  <= rr_next_addr;
                            rr_rem_beats <= rr_rem_beats - 8'd1;
                        end
                    end
                end

                RR_ERR: begin
                    if (rr_fire) begin
                        if (rr_last_beat) begin
                            rr_state <= RR_IDLE;
                        end else begin
                            rr_rem_beats <= rr_rem_beats - 8'd1;
                        end
                    end
                end
            endcase

            // FIFO counts
            case ({ar_accept, rt_pop})
                2'b10: rt_cnt <= rt_cnt + {{SLOT_W{1'b0}}, 1'b1};
                2'b01: rt_cnt <= rt_cnt - {{SLOT_W{1'b0}}, 1'b1};
                default: begin end
            endcase

            case ({rd_req_grant, rl_pop})
                2'b10: rl_cnt <= rl_cnt + {{SLOT_W{1'b0}}, 1'b1};
                2'b01: rl_cnt <= rl_cnt - {{SLOT_W{1'b0}}, 1'b1};
                default: begin end
            endcase
        end
    end

endmodule
