// =============================================================================
// File Name: axi_sram.v
// Design:    AXI4 On-Chip Boot SRAM Controller (Productized 128 KB Default)
// Description:
//   Synthesizable AXI4 slave controller for on-chip synchronous SRAM backed by
//   foundry-replaceable `sram_sp_be_wrapper`. Supports INCR, FIXED, and WRAP
//   bursts, byte-lane write strobes, and 0-extra-cycle synchronous macro reads
//   via look-ahead address generation.
// =============================================================================

module axi_sram #(
    parameter integer MEM_DEPTH_WORDS = 32768, // 128 KB unified default
    parameter         INJECT_RESP_ERROR = 1'b0,
    parameter [31:0]  INJECT_RESP_ERROR_ADDR = 32'h0000_8000,
    parameter         INJECT_RESP_ERROR_TWO = 1'b0,
    parameter [31:0]  INJECT_RESP_ERROR_ADDR2 = 32'h0000_9000,
    parameter         INJECT_WRITE_RESP_ERROR = 1'b0,
    parameter [31:0]  INJECT_WRITE_RESP_ERROR_ADDR = 32'h0000_2080
) (
    input  wire        clk,
    input  wire        rst_n,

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
    input  wire [31:0] s_wdata,
    input  wire [3:0]  s_wstrb,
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
    output reg  [3:0]  s_rid,
    output wire [31:0] s_rdata,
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
    // Read Logic
    // =========================================================================
    localparam R_IDLE  = 2'd0;
    localparam R_BURST = 2'd1;

    reg [1:0]  r_state;
    reg [31:0] r_addr;
    reg [7:0]  r_len;
    reg [7:0]  r_burst_len;
    reg [2:0]  r_size;
    reg [1:0]  r_burst;
    reg [3:0]  r_id;

    // =========================================================================
    // Write Logic
    // =========================================================================
    localparam W_IDLE  = 2'd0;
    localparam W_DATA  = 2'd1;
    localparam W_RESP  = 2'd2;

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

    wire        sram_re = ((r_state == R_IDLE) && s_arvalid && s_arready) ||
                          ((r_state == R_BURST) && s_rvalid && s_rready && (r_len != 8'd0));
    wire [31:0] sram_next_raddr = (r_state == R_IDLE) ? s_araddr :
                                  next_burst_addr(r_addr, r_burst, r_burst_len, r_size);
    wire [ADDR_W-1:0] sram_raddr = sram_next_raddr[ADDR_W+1:2];

    wire              sram_we    = (w_state == W_DATA) && s_wvalid && s_wready && !inject_wr_err;
    wire [ADDR_W-1:0] sram_waddr = w_addr[ADDR_W+1:2];
    wire [31:0]       sram_rdata;

    sram_sp_be_wrapper #(
        .DEPTH  (MEM_DEPTH_WORDS),
        .ADDR_W (ADDR_W),
        .DATA_W (32)
    ) u_sram_macro (
        .clk   (clk),
        .re    (sram_re),
        .raddr (sram_raddr),
        .rdata (sram_rdata),
        .we    (sram_we),
        .wstrb (s_wstrb),
        .waddr (sram_waddr),
        .wdata (s_wdata)
    );

    assign s_rdata = sram_rdata;

`ifndef SYNTHESIS
    task load_hex;
        input [4095:0] hex_path;
        begin
            u_sram_macro.load_hex(hex_path);
        end
    endtask
`endif

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // VCS coverage off
            r_state     <= R_IDLE;
            // VCS coverage on
            r_addr      <= 32'd0;
            r_len       <= 8'd0;
            r_burst_len <= 8'd0;
            r_size      <= 3'd2;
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
                    s_arready <= 1'b1;
                    if (s_arvalid && s_arready) begin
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
                            s_rresp <= 2'b00; // OKAY
                        end
                    end
                end
                R_BURST: begin
                    if (s_rvalid && s_rready) begin
                        if (r_len == 8'd0) begin
                            s_rvalid  <= 1'b0;
                            s_rlast   <= 1'b0;
                            r_state   <= R_IDLE;
                            s_arready <= 1'b1;
                        end else begin
                            r_addr  <= next_burst_addr(r_addr, r_burst, r_burst_len, r_size);
                            r_len   <= r_len - 8'd1;
                            s_rlast <= (r_len == 8'd1);
                        end
                    end
                end
                // VCS coverage off
                default: begin
                    r_state   <= R_IDLE;
                    s_rvalid  <= 1'b0;
                    s_rlast   <= 1'b0;
                    s_arready <= 1'b1;
                end
                // VCS coverage on
            endcase
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // VCS coverage off
            w_state     <= W_IDLE;
            // VCS coverage on
            w_addr      <= 32'd0;
            w_len       <= 8'd0;
            w_burst_len <= 8'd0;
            w_size      <= 3'd2;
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
                        w_state     <= W_DATA;
                        s_wready    <= 1'b1;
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
                // VCS coverage off
                default: begin
                    w_state   <= W_IDLE;
                    s_awready <= 1'b1;
                    s_wready  <= 1'b0;
                    s_bvalid  <= 1'b0;
                end
                // VCS coverage on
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
