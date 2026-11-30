// =============================================================================
// File Name: axi_timeout_guard.v
// Design:    Full Read/Write AXI4 Slave Timeout Guard (Industrial Bus-Hang RAS)
// Description:
//   Pure-synthesizable AXI4 pass-through firewall that protects the SoC fabric
//   from a hung or unresponsive downstream slave on BOTH Read and Write paths.
//   - Normal operation: zero-wait pass-through for AW/W/B and AR/R channels.
//   - If a slave fails to respond within TIMEOUT_CYCLES:
//       * Read path: synthesizes exact remaining (arlen+1) beats with RRESP=SLVERR
//         and RLAST=1 on final beat, returning exact RID.
//       * Write path: drains remaining W beats (if any) and synthesizes BRESP=SLVERR
//         with exact BID.
//       * Latches sticky fault status (timeout_irq, timeout_addr, timeout_is_write,
//         timeout_count) and recovers cleanly for subsequent transactions.
// =============================================================================

module axi_timeout_guard #(
    parameter integer IDW            = 4,
    parameter integer AW             = 32,
    parameter integer DW             = 32,
    parameter integer TIMEOUT_CYCLES = 1024
) (
    input  wire           clk,
    input  wire           rst_n,
    input  wire           timeout_clr,
    input  wire           timeout_inhibit,

    // ---- Upstream (from Crossbar) ----
    input  wire [IDW-1:0] s_awid,
    input  wire [AW-1:0]  s_awaddr,
    input  wire [7:0]     s_awlen,
    input  wire [2:0]     s_awsize,
    input  wire [1:0]     s_awburst,
    input  wire           s_awvalid,
    output wire           s_awready,

    input  wire [DW-1:0]  s_wdata,
    input  wire [DW/8-1:0] s_wstrb,
    input  wire           s_wlast,
    input  wire           s_wvalid,
    output wire           s_wready,

    output wire [IDW-1:0] s_bid,
    output wire [1:0]     s_bresp,
    output wire           s_bvalid,
    input  wire           s_bready,

    input  wire [IDW-1:0] s_arid,
    input  wire [AW-1:0]  s_araddr,
    input  wire [7:0]     s_arlen,
    input  wire [2:0]     s_arsize,
    input  wire [1:0]     s_arburst,
    input  wire           s_arvalid,
    output wire           s_arready,

    output wire [IDW-1:0] s_rid,
    output wire [DW-1:0]  s_rdata,
    output wire [1:0]     s_rresp,
    output wire           s_rlast,
    output wire           s_rvalid,
    input  wire           s_rready,

    // ---- Downstream (to Slave) ----
    output wire [IDW-1:0] m_awid,
    output wire [AW-1:0]  m_awaddr,
    output wire [7:0]     m_awlen,
    output wire [2:0]     m_awsize,
    output wire [1:0]     m_awburst,
    output wire           m_awvalid,
    input  wire           m_awready,

    output wire [DW-1:0]  m_wdata,
    output wire [DW/8-1:0] m_wstrb,
    output wire           m_wlast,
    output wire           m_wvalid,
    input  wire           m_wready,

    input  wire [IDW-1:0] m_bid,
    input  wire [1:0]     m_bresp,
    input  wire           m_bvalid,
    output wire           m_bready,

    output wire [IDW-1:0] m_arid,
    output wire [AW-1:0]  m_araddr,
    output wire [7:0]     m_arlen,
    output wire [2:0]     m_arsize,
    output wire [1:0]     m_arburst,
    output wire           m_arvalid,
    input  wire           m_arready,

    input  wire [IDW-1:0] m_rid,
    input  wire [DW-1:0]  m_rdata,
    input  wire [1:0]     m_rresp,
    input  wire           m_rlast,
    input  wire           m_rvalid,
    output wire           m_rready,

    // ---- RAS Fault Telemetry ----
    output reg            timeout_irq,
    output reg            timeout_is_write,
    output reg  [AW-1:0]  timeout_addr,
    output reg  [15:0]    timeout_count
);

    localparam [1:0] RESP_SLVERR = 2'b10;

    // -------------------------------------------------------------------------
    // Read Channel Guard FSM
    // -------------------------------------------------------------------------
    localparam [1:0] R_IDLE     = 2'd0;
    localparam [1:0] R_ACTIVE   = 2'd1;
    localparam [1:0] R_SYNTH    = 2'd2;

    reg [1:0]     r_state;
    reg [IDW-1:0] r_id_lat;
    reg [AW-1:0]  r_addr_lat;
    reg [7:0]     r_rem_beats;
    reg [31:0]    r_timer;
    reg           r_ar_sent;

    wire r_ar_timeout = !timeout_inhibit && (r_state == R_IDLE)   && s_arvalid && !m_arready && (r_timer >= TIMEOUT_CYCLES - 1);
    wire r_d_timeout  = !timeout_inhibit && (r_state == R_ACTIVE) && !m_rvalid && (r_timer >= TIMEOUT_CYCLES - 1);

    assign m_arid    = s_arid;
    assign m_araddr  = s_araddr;
    assign m_arlen   = s_arlen;
    assign m_arsize  = s_arsize;
    assign m_arburst = s_arburst;
    assign m_arvalid = (r_state == R_IDLE) && s_arvalid && !r_ar_timeout;
    assign s_arready = (r_state == R_IDLE) && (m_arready || r_ar_timeout);

    assign s_rid    = (r_state == R_SYNTH) ? r_id_lat   : m_rid;
    assign s_rdata  = (r_state == R_SYNTH) ? {DW{1'b0}} : m_rdata;
    assign s_rresp  = (r_state == R_SYNTH) ? RESP_SLVERR : m_rresp;
    assign s_rlast  = (r_state == R_SYNTH) ? (r_rem_beats == 8'd0) : m_rlast;
    assign s_rvalid = (r_state == R_SYNTH) ? 1'b1 : ((r_state == R_ACTIVE) ? m_rvalid : 1'b0);
    assign m_rready = (r_state == R_ACTIVE) ? s_rready : 1'b0;

    // -------------------------------------------------------------------------
    // Write Channel Guard FSM
    // -------------------------------------------------------------------------
    localparam [1:0] W_IDLE     = 2'd0;
    localparam [1:0] W_DATA     = 2'd1;
    localparam [1:0] W_BRESP    = 2'd2;
    localparam [1:0] W_SYNTH    = 2'd3;

    reg [1:0]     w_state;
    reg [IDW-1:0] w_id_lat;
    reg [AW-1:0]  w_addr_lat;
    reg           w_drain_w;
    reg [31:0]    w_timer;

    wire w_aw_timeout = !timeout_inhibit && (w_state == W_IDLE)  && s_awvalid && !m_awready && (w_timer >= TIMEOUT_CYCLES - 1);
    wire w_d_timeout  = !timeout_inhibit && (w_state == W_DATA)  && s_wvalid  && !m_wready  && (w_timer >= TIMEOUT_CYCLES - 1);
    wire w_b_timeout  = !timeout_inhibit && (w_state == W_BRESP) && !m_bvalid && (w_timer >= TIMEOUT_CYCLES - 1);

    assign m_awid    = s_awid;
    assign m_awaddr  = s_awaddr;
    assign m_awlen   = s_awlen;
    assign m_awsize  = s_awsize;
    assign m_awburst = s_awburst;
    assign m_awvalid = (w_state == W_IDLE) && s_awvalid && !w_aw_timeout;
    assign s_awready = (w_state == W_IDLE) && (m_awready || w_aw_timeout);

    assign m_wdata   = s_wdata;
    assign m_wstrb   = s_wstrb;
    assign m_wlast   = s_wlast;
    assign m_wvalid  = (w_state == W_DATA) && !w_drain_w && s_wvalid && !w_d_timeout;
    assign s_wready  = (w_state == W_DATA) ? (w_drain_w ? 1'b1 : (m_wready || w_d_timeout)) : 1'b0;

    assign s_bid     = (w_state == W_SYNTH) ? w_id_lat    : m_bid;
    assign s_bresp   = (w_state == W_SYNTH) ? RESP_SLVERR : m_bresp;
    assign s_bvalid  = (w_state == W_SYNTH) ? 1'b1 : ((w_state == W_BRESP) ? m_bvalid : 1'b0);
    assign m_bready  = (w_state == W_BRESP) ? s_bready : 1'b0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r_state          <= R_IDLE;
            r_id_lat         <= {IDW{1'b0}};
            r_addr_lat       <= {AW{1'b0}};
            r_rem_beats      <= 8'd0;
            r_timer          <= 32'd0;
            r_ar_sent        <= 1'b0;
            w_state          <= W_IDLE;
            w_id_lat         <= {IDW{1'b0}};
            w_addr_lat       <= {AW{1'b0}};
            w_drain_w        <= 1'b0;
            w_timer          <= 32'd0;
            timeout_irq      <= 1'b0;
            timeout_is_write <= 1'b0;
            timeout_addr     <= {AW{1'b0}};
            timeout_count    <= 16'd0;
        end else begin
            if (timeout_clr) begin
                timeout_irq <= 1'b0;
            end

            // ---- Read Guard ----
            case (r_state)
                R_IDLE: begin
                    if (s_arvalid) begin
                        if (m_arready && !r_ar_timeout) begin
                            r_id_lat    <= s_arid;
                            r_addr_lat  <= s_araddr;
                            r_rem_beats <= s_arlen;
                            r_timer     <= 32'd0;
                            r_ar_sent   <= 1'b1;
                            r_state     <= R_ACTIVE;
                        end else if (r_ar_timeout) begin
                            r_id_lat         <= s_arid;
                            r_addr_lat       <= s_araddr;
                            r_rem_beats      <= s_arlen;
                            r_timer          <= 32'd0;
                            r_ar_sent        <= 1'b0;
                            timeout_irq      <= 1'b1;
                            timeout_is_write <= 1'b0;
                            timeout_addr     <= s_araddr;
                            timeout_count    <= timeout_count + 16'd1;
                            r_state          <= R_SYNTH;
                        end else if (!timeout_inhibit) begin
                            r_timer <= r_timer + 32'd1;
                        end
                    end else begin
                        r_timer <= 32'd0;
                    end
                end

                R_ACTIVE: begin
                    if (m_rvalid && s_rready) begin
                        r_timer <= 32'd0;
                        if (m_rlast || r_rem_beats == 8'd0) begin
                            r_state <= R_IDLE;
                        end else begin
                            r_rem_beats <= r_rem_beats - 8'd1;
                        end
                    end else if (r_d_timeout) begin
                        r_timer          <= 32'd0;
                        timeout_irq      <= 1'b1;
                        timeout_is_write <= 1'b0;
                        timeout_addr     <= r_addr_lat;
                        timeout_count    <= timeout_count + 16'd1;
                        r_state          <= R_SYNTH;
                    end else if (!timeout_inhibit) begin
                        r_timer <= r_timer + 32'd1;
                    end
                end

                R_SYNTH: begin
                    if (s_rready) begin
                        if (r_rem_beats == 8'd0) begin
                            r_state <= R_IDLE;
                        end else begin
                            r_rem_beats <= r_rem_beats - 8'd1;
                        end
                    end
                end

                default: r_state <= R_IDLE;
            endcase

            // ---- Write Guard ----
            case (w_state)
                W_IDLE: begin
                    w_drain_w <= 1'b0;
                    if (s_awvalid) begin
                        if (m_awready && !w_aw_timeout) begin
                            w_id_lat   <= s_awid;
                            w_addr_lat <= s_awaddr;
                            w_timer    <= 32'd0;
                            w_state    <= W_DATA;
                        end else if (w_aw_timeout) begin
                            w_id_lat         <= s_awid;
                            w_addr_lat       <= s_awaddr;
                            w_drain_w        <= 1'b1;
                            w_timer          <= 32'd0;
                            timeout_irq      <= 1'b1;
                            timeout_is_write <= 1'b1;
                            timeout_addr     <= s_awaddr;
                            timeout_count    <= timeout_count + 16'd1;
                            w_state          <= W_DATA;
                        end else if (!timeout_inhibit) begin
                            w_timer <= w_timer + 32'd1;
                        end
                    end else begin
                        w_timer <= 32'd0;
                    end
                end

                W_DATA: begin
                    if (s_wvalid && s_wready) begin
                        w_timer <= 32'd0;
                        if (w_d_timeout && !w_drain_w) begin
                            w_drain_w        <= 1'b1;
                            timeout_irq      <= 1'b1;
                            timeout_is_write <= 1'b1;
                            timeout_addr     <= w_addr_lat;
                            timeout_count    <= timeout_count + 16'd1;
                        end
                        if (s_wlast) begin
                            w_state <= (w_drain_w || w_d_timeout) ? W_SYNTH : W_BRESP;
                        end
                    end else if (s_wvalid && !w_drain_w && !timeout_inhibit) begin
                        w_timer <= w_timer + 32'd1;
                    end
                end

                W_BRESP: begin
                    if (m_bvalid && s_bready) begin
                        w_timer <= 32'd0;
                        w_state <= W_IDLE;
                    end else if (w_b_timeout) begin
                        w_timer          <= 32'd0;
                        timeout_irq      <= 1'b1;
                        timeout_is_write <= 1'b1;
                        timeout_addr     <= w_addr_lat;
                        timeout_count    <= timeout_count + 16'd1;
                        w_state          <= W_SYNTH;
                    end else if (!timeout_inhibit) begin
                        w_timer <= w_timer + 32'd1;
                    end
                end

                W_SYNTH: begin
                    if (s_bready) begin
                        w_drain_w <= 1'b0;
                        w_state   <= W_IDLE;
                    end
                end

                default: w_state <= W_IDLE;
            endcase
        end
    end

endmodule
