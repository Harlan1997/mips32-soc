// =============================================================================
// File Name: axi_sram.v
// Design:    AXI4 On-Chip Boot SRAM Controller (True 1RW 4-Bank 128 KB Default)
// Description:
//   Synthesizable AXI4 slave controller for on-chip synchronous Single-Port
//   (1RW) SRAM backed by foundry-replaceable `sram_sp_be_wrapper` (4 x 8192x32b
//   macros for 128 KB). Arbitrates AXI read vs write bursts cleanly onto the
//   single shared 1RW SRAM port with zero combinational cross-channel paths.
// =============================================================================

module axi_sram #(
    parameter integer MEM_DEPTH_WORDS = 32768, // 128 KB unified default
    parameter         INJECT_RESP_ERROR = 1'b0,
    parameter [31:0]  INJECT_RESP_ERROR_ADDR = 32'h0000_8000,
    parameter         INJECT_RESP_ERROR_TWO = 1'b0,
    parameter [31:0]  INJECT_RESP_ERROR_ADDR2 = 32'h0000_9000,
    parameter         INJECT_WRITE_RESP_ERROR = 1'b0,
    parameter [31:0]  INJECT_WRITE_RESP_ERROR_ADDR = 32'h0000_2080,
    parameter integer DATA_WIDTH = 32
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        mbist_mode,

    // AXI4 Slave Interface
    // AW Channel
    input  wire [3:0]  s_awid,
    input  wire [31:0] s_awaddr,
    input  wire [7:0]  s_awlen,
    input  wire [2:0]  s_awsize,
    input  wire [1:0]  s_awburst,
    input  wire        s_awvalid,
    output reg         s_awready,
    // W Channel
    input  wire [DATA_WIDTH-1:0]     s_wdata,
    input  wire [(DATA_WIDTH/8)-1:0] s_wstrb,
    input  wire        s_wlast,
    input  wire        s_wvalid,
    output reg         s_wready,
    // B Channel
    output reg  [3:0]  s_bid,
    output reg  [1:0]  s_bresp,
    output reg         s_bvalid,
    input  wire        s_bready,
    // AR Channel
    input  wire [3:0]  s_arid,
    input  wire [31:0] s_araddr,
    input  wire [7:0]  s_arlen,
    input  wire [2:0]  s_arsize,
    input  wire [1:0]  s_arburst,
    input  wire        s_arvalid,
    output reg         s_arready,
    // R Channel
    output reg  [3:0]            s_rid,
    output wire [DATA_WIDTH-1:0] s_rdata,
    output reg  [1:0]  s_rresp,
    output reg         s_rlast,
    output reg         s_rvalid,
    input  wire        s_rready
);

    localparam integer ADDR_W = (MEM_DEPTH_WORDS <= 2)     ? 1  :
                                (MEM_DEPTH_WORDS <= 4)     ? 2  :
                                (MEM_DEPTH_WORDS <= 8)     ? 3  :
                                (MEM_DEPTH_WORDS <= 16)    ? 4  :
                                (MEM_DEPTH_WORDS <= 32)    ? 5  :
                                (MEM_DEPTH_WORDS <= 64)    ? 6  :
                                (MEM_DEPTH_WORDS <= 128)   ? 7  :
                                (MEM_DEPTH_WORDS <= 256)   ? 8  :
                                (MEM_DEPTH_WORDS <= 512)   ? 9  :
                                (MEM_DEPTH_WORDS <= 1024)  ? 10 :
                                (MEM_DEPTH_WORDS <= 2048)  ? 11 :
                                (MEM_DEPTH_WORDS <= 4096)  ? 12 :
                                (MEM_DEPTH_WORDS <= 8192)  ? 13 :
                                (MEM_DEPTH_WORDS <= 16384) ? 14 :
                                (MEM_DEPTH_WORDS <= 32768) ? 15 : 16;

    function [31:0] next_burst_addr;
        input [31:0] cur_addr;
        input [1:0]  burst_type;
        input [7:0]  burst_len;
        input [2:0]  burst_size;
        reg   [31:0] stride;
        reg   [31:0] wrap_bytes;
        reg   [31:0] wrap_mask;
        begin
            stride = 32'd1 << burst_size;
            if (burst_type == 2'b00) begin
                next_burst_addr = cur_addr;
            end else if (burst_type == 2'b10) begin
                wrap_bytes = ({24'd0, burst_len} + 32'd1) << burst_size;
                wrap_mask  = wrap_bytes - 32'd1;
                next_burst_addr = (cur_addr & ~wrap_mask) |
                                  ((cur_addr + stride) & wrap_mask);
            end else begin
                next_burst_addr = cur_addr + stride;
            end
        end
    endfunction

    // =========================================================================
    // Read & Write FSMs (serialized onto single-port 1RW SRAM)
    // =========================================================================
    localparam R_IDLE    = 2'd0;
    localparam R_BURST   = 2'd1;

    localparam W_IDLE    = 2'd0;
    localparam W_DATA    = 2'd1;
    localparam W_RESP    = 2'd2;
    localparam W_WAIT_RD = 2'd3;

    reg [1:0]  r_state;
    reg [31:0] r_addr;
    reg [7:0]  r_len;
    reg [7:0]  r_burst_len;
    reg [2:0]  r_size;
    reg [1:0]  r_burst;
    reg [3:0]  r_id;

    reg [1:0]  w_state;
    reg [31:0] w_addr;
    reg [7:0]  w_len;
    reg [7:0]  w_burst_len;
    reg [2:0]  w_size;
    reg [1:0]  w_burst;
    reg [3:0]  w_id;

`ifndef SYNTHESIS
    reg error_injected;
    reg error_injected2;
    reg write_error_injected;
    wire inject_rd_err1 = INJECT_RESP_ERROR && !error_injected &&
                          (s_araddr[31:5] == INJECT_RESP_ERROR_ADDR[31:5]);
    wire inject_rd_err2 = INJECT_RESP_ERROR && INJECT_RESP_ERROR_TWO &&
                          !error_injected2 &&
                          (s_araddr[31:5] == INJECT_RESP_ERROR_ADDR2[31:5]);
    wire inject_wr_err  = INJECT_WRITE_RESP_ERROR && !write_error_injected &&
                          (w_addr[31:5] == INJECT_WRITE_RESP_ERROR_ADDR[31:5]);
`else
    wire inject_rd_err1 = 1'b0;
    wire inject_rd_err2 = 1'b0;
    wire inject_wr_err  = 1'b0;
`endif

    wire ar_accept      = (r_state == R_IDLE) && s_arvalid && s_arready;
    wire rd_last_done   = (r_state == R_BURST) && s_rvalid && s_rready && (r_len == 8'd0);
    wire wr_last_done   = (w_state == W_DATA) && s_wvalid && s_wready &&
                          (s_wlast || (w_len == 8'd0));

    localparam integer STRB_W     = DATA_WIDTH / 8;
    localparam integer BEAT_SHIFT = (DATA_WIDTH == 64) ? 3 : 2;
    localparam [2:0]   DEF_SIZE   = (DATA_WIDTH == 64) ? 3'd3 : 3'd2;

    wire sram_re = ar_accept ||
                   ((r_state == R_BURST) && s_rvalid && s_rready && (r_len != 8'd0));
    wire [31:0] sram_next_raddr = (r_state == R_IDLE) ? s_araddr :
                                  next_burst_addr(r_addr, r_burst, r_burst_len, r_size);
    wire [ADDR_W-1:0] sram_raddr = sram_next_raddr[ADDR_W + BEAT_SHIFT - 1 : BEAT_SHIFT];

    wire              sram_we    = (w_state == W_DATA) && s_wvalid && s_wready && !inject_wr_err;
    wire [ADDR_W-1:0] sram_waddr = w_addr[ADDR_W + BEAT_SHIFT - 1 : BEAT_SHIFT];
    wire [ADDR_W-1:0] sram_addr  = sram_we ? sram_waddr : sram_raddr;
    wire              sram_cen   = ~(sram_re | sram_we);
    wire              sram_wen   = ~sram_we;
    wire [DATA_WIDTH-1:0] sram_rdata;

    sram_sp_be_wrapper #(
        .DEPTH         (MEM_DEPTH_WORDS),
        .ADDR_W        (ADDR_W),
        .DATA_W        (DATA_WIDTH),
        .STRB_W        (STRB_W),
        .ALLOW_FW_LOAD (1'b1)
    ) u_sram_macro (
        .clk         (clk),
        .cen         (sram_cen),
        .wen         (sram_wen),
        .wstrb       (s_wstrb),
        .addr        (sram_addr),
        .wdata       (s_wdata),
        .rdata       (sram_rdata),
        .mbist_en    (mbist_mode),
        .mbist_cen   (1'b1),
        .mbist_wen   (1'b1),
        .mbist_wstrb ({STRB_W{1'b0}}),
        .mbist_addr  ({ADDR_W{1'b0}}),
        .mbist_wdata ({DATA_WIDTH{1'b0}}),
        .mbist_rdata (),
        .ema         (3'b010),
        .emaw        (2'b01),
        .ret1n       (1'b1)
    );

    assign s_rdata = sram_rdata;

`ifndef SYNTHESIS
    // VCS coverage off
    task load_hex;
        input [4095:0] hex_path;
        begin
            u_sram_macro.load_hex(hex_path);
        end
    endtask
    // VCS coverage on
`endif

    wire w_blocks_ar = (w_state == W_WAIT_RD) ||
                       ((w_state == W_DATA) && !wr_last_done) ||
                       ((w_state == W_IDLE) && s_awvalid && s_awready);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r_state     <= R_IDLE;
            r_addr      <= 32'd0;
            r_len       <= 8'd0;
            r_burst_len <= 8'd0;
            r_size      <= DEF_SIZE;
            r_burst     <= 2'b01;
            r_id        <= 4'd0;
            s_arready   <= 1'b0;
            s_rvalid    <= 1'b0;
            s_rlast     <= 1'b0;
            s_rid       <= 4'd0;
            s_rresp     <= 2'd0;
`ifndef SYNTHESIS
            error_injected  <= 1'b0;
            error_injected2 <= 1'b0;
`endif
        end else begin
            case (r_state)
                R_IDLE: begin
                    if (ar_accept) begin
                        s_arready   <= 1'b0;
                        r_addr      <= s_araddr;
                        r_len       <= s_arlen;
                        r_burst_len <= s_arlen;
                        r_size      <= s_arsize;
                        r_burst     <= s_arburst;
                        r_id        <= s_arid;
                        r_state     <= R_BURST;

                        s_rvalid    <= 1'b1;
                        s_rlast     <= (s_arlen == 8'd0);
                        s_rid       <= s_arid;
                        if (inject_rd_err1) begin
                            s_rresp <= 2'b10;
`ifndef SYNTHESIS
                            error_injected <= 1'b1;
                            $display("axi_sram: injected SLVERR addr=%08h id=%0h len=%0d", s_araddr, s_arid, s_arlen);
`endif
                        end else if (inject_rd_err2) begin
                            s_rresp <= 2'b10;
`ifndef SYNTHESIS
                            error_injected2 <= 1'b1;
                            $display("axi_sram: injected SLVERR addr=%08h id=%0h len=%0d slot=2", s_araddr, s_arid, s_arlen);
`endif
                        end else begin
                            s_rresp <= 2'b00;
                        end
                    end else begin
                        s_arready <= !w_blocks_ar;
                    end
                end
                R_BURST: begin
                    if (s_rvalid && s_rready) begin
                        if (r_len == 8'd0) begin
                            s_rvalid  <= 1'b0;
                            s_rlast   <= 1'b0;
                            r_state   <= R_IDLE;
                            s_arready <= (w_state != W_WAIT_RD) && !((w_state == W_IDLE) && s_awvalid && s_awready);
                        end else begin
                            r_addr  <= next_burst_addr(r_addr, r_burst, r_burst_len, r_size);
                            r_len   <= r_len - 8'd1;
                            s_rlast <= (r_len == 8'd1);
                        end
                    end
                end
                default: begin
                    r_state   <= R_IDLE;
                    s_rvalid  <= 1'b0;
                    s_rlast   <= 1'b0;
                    s_arready <= 1'b0;
                end
            endcase
        end
    end

    wire r_busy_next = ar_accept || ((r_state == R_BURST) && !rd_last_done);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            w_state     <= W_IDLE;
            w_addr      <= 32'd0;
            w_len       <= 8'd0;
            w_burst_len <= 8'd0;
            w_size      <= DEF_SIZE;
            w_burst     <= 2'b01;
            w_id        <= 4'd0;
            s_awready   <= 1'b0;
            s_wready    <= 1'b0;
            s_bvalid    <= 1'b0;
            s_bresp     <= 2'd0;
            s_bid       <= 4'd0;
`ifndef SYNTHESIS
            write_error_injected <= 1'b0;
`endif
        end else begin
            case (w_state)
                W_IDLE: begin
                    s_awready <= 1'b1;
                    s_wready  <= 1'b0;
                    if (s_awvalid && s_awready) begin
                        s_awready   <= 1'b0;
                        w_addr      <= s_awaddr;
                        w_len       <= s_awlen;
                        w_burst_len <= s_awlen;
                        w_size      <= s_awsize;
                        w_burst     <= s_awburst;
                        w_id        <= s_awid;
                        if (r_busy_next) begin
                            w_state  <= W_WAIT_RD;
                            s_wready <= 1'b0;
                        end else begin
                            w_state  <= W_DATA;
                            s_wready <= 1'b1;
                        end
                    end
                end

                W_WAIT_RD: begin
                    if (!r_busy_next) begin
                        w_state  <= W_DATA;
                        s_wready <= 1'b1;
                    end
                end

                W_DATA: begin
                    if (s_wvalid && s_wready) begin
`ifndef SYNTHESIS
                        if (inject_wr_err) begin
                            write_error_injected <= 1'b1;
                            $display("axi_sram: injected write SLVERR addr=%08h id=%0h", w_addr, w_id);
                        end
`endif
                        if (s_wlast || (w_len == 8'd0)) begin
                            s_wready <= 1'b0;
                            s_bvalid <= 1'b1;
                            s_bresp  <= inject_wr_err ? 2'b10 : 2'b00;
                            s_bid    <= w_id;
                            w_state  <= W_RESP;
                        end else begin
                            w_addr <= next_burst_addr(w_addr, w_burst, w_burst_len, w_size);
                            w_len  <= w_len - 8'd1;
                        end
                    end
                end

                W_RESP: begin
                    if (s_bvalid && s_bready) begin
                        s_bvalid  <= 1'b0;
                        w_state   <= W_IDLE;
                        s_awready <= 1'b1;
                    end
                end
                default: begin
                    w_state   <= W_IDLE;
                    s_awready <= 1'b1;
                    s_wready  <= 1'b0;
                    s_bvalid  <= 1'b0;
                end
            endcase
        end
    end

`ifdef FORMAL
    reg f_past_valid = 1'b0;

    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid)
            assume (!rst_n);

        if (rst_n) begin
            assert (s_rvalid == (r_state == R_BURST));
            assert (s_bvalid == (w_state == W_RESP));
            assert (!(sram_re && sram_we));
        end

        if (f_past_valid && rst_n && $past(rst_n)) begin
            if ($past(s_rvalid && !s_rready)) begin
                assert (s_rvalid);
                assert (s_rid == $past(s_rid));
                assert (s_rdata == $past(s_rdata));
                assert (s_rresp == $past(s_rresp));
                assert (s_rlast == $past(s_rlast));
            end
            if ($past(s_bvalid && !s_bready)) begin
                assert (s_bvalid);
                assert (s_bid == $past(s_bid));
                assert (s_bresp == $past(s_bresp));
            end
        end

        if (rst_n) begin
            cover (s_rvalid && !s_rready);
            cover (s_bvalid && !s_bready);
            cover (s_rvalid && s_rready && s_rlast);
        end
    end
`endif

endmodule
