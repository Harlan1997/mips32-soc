// =============================================================================
// File Name: apb_async_bridge.v
// Design:    Asynchronous APB3/4 Clock-Domain Crossing Bridge
// Description:
//   Pure-synthesizable 4-phase toggle-handshake APB CDC bridge using sync_2ff.
//   Transfers APB requests from upstream (s_clk) to downstream (m_clk) across
//   arbitrary asynchronous clock ratios with zero data corruption and full
//   PREADY / PSLVERR propagation.
// =============================================================================

module apb_async_bridge #(
    parameter integer AW = 16,
    parameter integer DW = 32
) (
    // Upstream APB Slave (source clock domain)
    input  wire          s_clk,
    input  wire          s_rst_n,
    input  wire          s_psel,
    input  wire          s_penable,
    input  wire          s_pwrite,
    input  wire [AW-1:0] s_paddr,
    input  wire [DW-1:0] s_pwdata,
    output reg  [DW-1:0] s_prdata,
    output reg           s_pready,
    output reg           s_pslverr,

    // Downstream APB Master (destination clock domain)
    input  wire          m_clk,
    input  wire          m_rst_n,
    output reg           m_psel,
    output reg           m_penable,
    output reg           m_pwrite,
    output reg  [AW-1:0] m_paddr,
    output reg  [DW-1:0] m_pwdata,
    input  wire [DW-1:0] m_prdata,
    input  wire          m_pready,
    input  wire          m_pslverr
);

    // ---- Source domain (s_clk) ----
    reg          req_tog_s;
    reg          s_busy;
    reg          s_pwrite_lat;
    reg [AW-1:0] s_paddr_lat;
    reg [DW-1:0] s_pwdata_lat;

    // ---- Destination domain (m_clk) ----
    reg          ack_tog_m;
    reg          req_tog_m_d;
    reg [1:0]    m_state;
    reg [DW-1:0] m_prdata_lat;
    reg          m_pslverr_lat;

    localparam [1:0] M_IDLE   = 2'd0;
    localparam [1:0] M_SETUP  = 2'd1;
    localparam [1:0] M_ACCESS = 2'd2;

    wire req_tog_m;
    wire ack_tog_s;

    sync_2ff u_sync_req (
        .dst_clk   (m_clk),
        .dst_rst_n (m_rst_n),
        .src_data  (req_tog_s),
        .dst_data  (req_tog_m)
    );

    sync_2ff u_sync_ack (
        .dst_clk   (s_clk),
        .dst_rst_n (s_rst_n),
        .src_data  (ack_tog_m),
        .dst_data  (ack_tog_s)
    );

    reg ack_tog_s_d;

    always @(posedge s_clk or negedge s_rst_n) begin
        if (!s_rst_n) begin
            req_tog_s    <= 1'b0;
            ack_tog_s_d  <= 1'b0;
            s_busy       <= 1'b0;
            s_pwrite_lat <= 1'b0;
            s_paddr_lat  <= {AW{1'b0}};
            s_pwdata_lat <= {DW{1'b0}};
            s_prdata     <= {DW{1'b0}};
            s_pready     <= 1'b0;
            s_pslverr    <= 1'b0;
        end else begin
            ack_tog_s_d <= ack_tog_s;
            s_pready    <= 1'b0;

            if (!s_busy) begin
                if (s_psel && !s_penable) begin
                    s_pwrite_lat <= s_pwrite;
                    s_paddr_lat  <= s_paddr;
                    s_pwdata_lat <= s_pwdata;
                    req_tog_s    <= ~req_tog_s;
                    s_busy       <= 1'b1;
                end
            end else if (ack_tog_s ^ ack_tog_s_d) begin
                s_prdata  <= m_prdata_lat;
                s_pslverr <= m_pslverr_lat;
                s_pready  <= 1'b1;
                s_busy    <= 1'b0;
            end
        end
    end

    always @(posedge m_clk or negedge m_rst_n) begin
        if (!m_rst_n) begin
            req_tog_m_d   <= 1'b0;
            ack_tog_m     <= 1'b0;
            m_state       <= M_IDLE;
            m_psel        <= 1'b0;
            m_penable     <= 1'b0;
            m_pwrite      <= 1'b0;
            m_paddr       <= {AW{1'b0}};
            m_pwdata      <= {DW{1'b0}};
            m_prdata_lat  <= {DW{1'b0}};
            m_pslverr_lat <= 1'b0;
        end else begin
            req_tog_m_d <= req_tog_m;

            case (m_state)
                M_IDLE: begin
                    m_psel    <= 1'b0;
                    m_penable <= 1'b0;
                    if (req_tog_m ^ req_tog_m_d) begin
                        m_psel   <= 1'b1;
                        m_pwrite <= s_pwrite_lat;
                        m_paddr  <= s_paddr_lat;
                        m_pwdata <= s_pwdata_lat;
                        m_state  <= M_SETUP;
                    end
                end

                M_SETUP: begin
                    m_penable <= 1'b1;
                    m_state   <= M_ACCESS;
                end

                M_ACCESS: begin
                    if (m_pready) begin
                        m_prdata_lat  <= m_prdata;
                        m_pslverr_lat <= m_pslverr;
                        m_psel        <= 1'b0;
                        m_penable     <= 1'b0;
                        ack_tog_m     <= ~ack_tog_m;
                        m_state       <= M_IDLE;
                    end
                end

                default: m_state <= M_IDLE;
            endcase
        end
    end

endmodule
