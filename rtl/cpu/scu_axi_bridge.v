// =============================================================================
// File Name: scu_axi_bridge.v
// Design:    SCU Inclusive L2 256-bit Line <-> AXI4 Burst Master Bridge
// Description:
//   Converts scu_mesi's 256-bit line read/write interface into AXI4 INCR
//   bursts (32 bytes per cache line: 8 beats x 32b or 4 beats x 64b) for
//   soc_fabric / L2 / SRAM / DDR4.
// =============================================================================

module scu_axi_bridge #(
    parameter integer LINE_BITS  = 256,
    parameter integer TAG_W      = 27,
    parameter integer DATA_WIDTH = 32
) (
    input  wire                 clk,
    input  wire                 rst_n,

    // SCU Inclusive L2 Line Interface
    input  wire                 l2_req_valid,
    output wire                 l2_req_ready,
    input  wire                 l2_req_we,
    input  wire [TAG_W-1:0]     l2_req_addr,
    input  wire [LINE_BITS-1:0] l2_req_wdata,
    output reg                  l2_resp_valid,
    output reg  [LINE_BITS-1:0] l2_resp_rdata,

    // AXI4 Master Interface
    output wire [3:0]           awid,
    output reg  [31:0]          awaddr,
    output wire [7:0]           awlen,
    output wire [2:0]           awsize,
    output wire [1:0]           awburst,
    output wire [1:0]           awlock,
    output wire [3:0]           awcache,
    output wire [2:0]           awprot,
    output reg                  awvalid,
    input  wire                 awready,

    output reg  [DATA_WIDTH-1:0]     wdata,
    output wire [(DATA_WIDTH/8)-1:0] wstrb,
    output reg                  wlast,
    output reg                  wvalid,
    input  wire                 wready,

    input  wire [3:0]           bid,
    input  wire [1:0]           bresp,
    input  wire                 bvalid,
    output reg                  bready,

    output wire [3:0]           arid,
    output reg  [31:0]          araddr,
    output wire [7:0]           arlen,
    output wire [2:0]           arsize,
    output wire [1:0]           arburst,
    output wire [1:0]           arlock,
    output wire [3:0]           arcache,
    output wire [2:0]           arprot,
    output reg                  arvalid,
    input  wire                 arready,

    input  wire [3:0]           rid,
    input  wire [DATA_WIDTH-1:0] rdata,
    input  wire [1:0]           rresp,
    input  wire                 rlast,
    input  wire                 rvalid,
    output reg                  rready
);
    localparam [2:0] ST_IDLE    = 3'd0;
    localparam [2:0] ST_RD_AR   = 3'd1;
    localparam [2:0] ST_RD_R    = 3'd2;
    localparam [2:0] ST_WR_AW   = 3'd3;
    localparam [2:0] ST_WR_W    = 3'd4;
    localparam [2:0] ST_WR_B    = 3'd5;

    localparam integer STRB_W        = DATA_WIDTH / 8;
    localparam [7:0]   BURST_LEN     = (DATA_WIDTH == 64) ? 8'd3   : 8'd7;
    localparam [2:0]   BURST_SIZE    = (DATA_WIDTH == 64) ? 3'b011 : 3'b010;
    localparam [2:0]   LAST_PRE_BEAT = (DATA_WIDTH == 64) ? 3'd2   : 3'd6;

    reg [2:0]           state;
    reg [2:0]           beat_cnt;
    reg [LINE_BITS-1:0] wdata_buf;

    // Fixed AXI4 INCR cacheable line burst attributes (8x32b or 4x64b)
    assign awid    = 4'd0;
    assign awlen   = BURST_LEN;
    assign awsize  = BURST_SIZE;
    assign awburst = 2'b01;
    assign awlock  = 2'b00;
    assign awcache = 4'b0010;
    assign awprot  = 3'b000;
    assign wstrb   = {STRB_W{1'b1}};

    assign arid    = 4'd0;
    assign arlen   = BURST_LEN;
    assign arsize  = BURST_SIZE;
    assign arburst = 2'b01;
    assign arlock  = 2'b00;
    assign arcache = 4'b0010;
    assign arprot  = 3'b000;

    assign l2_req_ready = (state == ST_IDLE);

    // Unused AXI response sidebands (kept clean for lint)
    wire _unused_ok = &{1'b0, bid, bresp, rid, rresp};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= ST_IDLE;
            beat_cnt      <= 3'd0;
            wdata_buf     <= {LINE_BITS{1'b0}};
            l2_resp_valid <= 1'b0;
            l2_resp_rdata <= {LINE_BITS{1'b0}};
            awvalid       <= 1'b0;
            awaddr        <= 32'd0;
            wvalid        <= 1'b0;
            wdata         <= {DATA_WIDTH{1'b0}};
            wlast         <= 1'b0;
            bready        <= 1'b0;
            arvalid       <= 1'b0;
            araddr        <= 32'd0;
            rready        <= 1'b0;
        end else begin
            l2_resp_valid <= 1'b0;

            case (state)
                ST_IDLE: begin
                    if (l2_req_valid) begin
                        beat_cnt <= 3'd0;
                        if (l2_req_we) begin
                            wdata_buf <= l2_req_wdata;
                            awvalid   <= 1'b1;
                            awaddr    <= {l2_req_addr, 5'd0};
                            state     <= ST_WR_AW;
                        end else begin
                            arvalid <= 1'b1;
                            araddr  <= {l2_req_addr, 5'd0};
                            state   <= ST_RD_AR;
                        end
                    end
                end

                ST_RD_AR: begin
                    if (arvalid && arready) begin
                        arvalid <= 1'b0;
                        rready  <= 1'b1;
                        state   <= ST_RD_R;
                    end
                end

                ST_RD_R: begin
                    if (rvalid && rready) begin
                        l2_resp_rdata[beat_cnt*DATA_WIDTH +: DATA_WIDTH] <= rdata;
                        beat_cnt <= beat_cnt + 3'd1;
                        if (rlast) begin
                            rready        <= 1'b0;
                            l2_resp_valid <= 1'b1;
                            state         <= ST_IDLE;
                        end
                    end
                end

                ST_WR_AW: begin
                    if (awvalid && awready) begin
                        awvalid <= 1'b0;
                        wvalid  <= 1'b1;
                        wdata   <= wdata_buf[DATA_WIDTH-1:0];
                        wlast   <= 1'b0;
                        state   <= ST_WR_W;
                    end
                end

                ST_WR_W: begin
                    if (wvalid && wready) begin
                        if (wlast) begin
                            wvalid <= 1'b0;
                            wlast  <= 1'b0;
                            bready <= 1'b1;
                            state  <= ST_WR_B;
                        end else begin
                            beat_cnt <= beat_cnt + 3'd1;
                            if (beat_cnt == LAST_PRE_BEAT) wlast <= 1'b1;
                            wdata <= wdata_buf[(beat_cnt + 3'd1)*DATA_WIDTH +: DATA_WIDTH];
                        end
                    end
                end

                ST_WR_B: begin
                    if (bvalid && bready) begin
                        bready        <= 1'b0;
                        l2_resp_valid <= 1'b1;
                        state         <= ST_IDLE;
                    end
                end

                default: begin
                    state <= ST_IDLE;
                end
            endcase
        end
    end

endmodule
