// =============================================================================
// File Name: gmac_rgmii_csum.v
// Design:    1000Mbps RGMII PHY Interface Adapter & Hardware IPv4 CSUM Offload
// Description:
//   Pure-synthesizable commercial Gigabit Ethernet companion modules:
//   1. gmac_rgmii_adapter:
//      Converts 8-bit 125 MHz GMII TX/RX streams to/from 4-bit DDR RGMII pins
//      (supporting 1000M DDR and 10/100M SDR modes) with clean registered IO
//      boundaries ready for foundry DDR IO cell mapping.
//   2. eth_ipv4_csum_offload:
//      Streaming RFC 1071 16-bit one's-complement IPv4 header checksum engine
//      for both TX checksum calculation/insertion and RX header verification
//      (EtherType 0x0800 detection, variable IHL 5..15 support).
// =============================================================================

module gmac_rgmii_adapter (
    input  wire       tx_clk,        // 125 MHz (1G) / 25 MHz (100M) / 2.5 MHz (10M)
    input  wire       tx_rst_n,
    input  wire       speed_1000m,   // 1 = 1000Mbps DDR, 0 = 10/100Mbps

    // GMII TX Side (from MAC)
    input  wire [7:0] gmii_txd,
    input  wire       gmii_tx_en,
    input  wire       gmii_tx_er,

    // RGMII TX Pins (to DDR IO pads)
    output wire       rgmii_txc,
    output wire [3:0] rgmii_txd,
    output wire       rgmii_tx_ctl,

    // RGMII RX Pins (from DDR IO pads)
    input  wire       rgmii_rxc,
    input  wire       rx_rst_n,
    input  wire [3:0] rgmii_rxd,
    input  wire       rgmii_rx_ctl,

    // GMII RX Side (to MAC)
    output reg  [7:0] gmii_rxd,
    output reg        gmii_rx_dv,
    output reg        gmii_rx_er
);

    // =========================================================================
    // TX Path: GMII 8-bit -> RGMII 4-bit DDR
    //   Rising edge of tx_clk : rgmii_txd = txd[3:0], rgmii_tx_ctl = tx_en
    //   Falling edge of tx_clk: rgmii_txd = txd[7:4], rgmii_tx_ctl = tx_en ^ tx_er
    // =========================================================================
    reg [3:0] tx_lo_r;
    reg [3:0] tx_hi_r;
    reg       tx_en_r;
    reg       tx_err_xor_r;

    always @(posedge tx_clk or negedge tx_rst_n) begin
        if (!tx_rst_n) begin
            tx_lo_r      <= 4'd0;
            tx_hi_r      <= 4'd0;
            tx_en_r      <= 1'b0;
            tx_err_xor_r <= 1'b0;
        end else begin
            tx_lo_r      <= gmii_txd[3:0];
            tx_hi_r      <= speed_1000m ? gmii_txd[7:4] : gmii_txd[3:0];
            tx_en_r      <= gmii_tx_en;
            tx_err_xor_r <= gmii_tx_en ^ gmii_tx_er;
        end
    end

    // Foundry-replaceable ODDR mux boundary
    assign rgmii_txc    = tx_clk;
    assign rgmii_txd    = tx_clk ? tx_lo_r : tx_hi_r;
    assign rgmii_tx_ctl = tx_clk ? tx_en_r : tx_err_xor_r;

    // =========================================================================
    // RX Path: RGMII 4-bit DDR -> GMII 8-bit
    //   Rising edge of rgmii_rxc : captures low nibble & rx_dv
    //   Falling edge of rgmii_rxc: captures high nibble & (rx_dv ^ rx_er)
    // =========================================================================
    reg [3:0] rx_lo_p;
    reg       rx_dv_p;
    reg [3:0] rx_hi_n;
    reg       rx_ctl_n;

    always @(posedge rgmii_rxc or negedge rx_rst_n) begin
        if (!rx_rst_n) begin
            rx_lo_p <= 4'd0;
            rx_dv_p <= 1'b0;
        end else begin
            rx_lo_p <= rgmii_rxd;
            rx_dv_p <= rgmii_rx_ctl;
        end
    end

    always @(negedge rgmii_rxc or negedge rx_rst_n) begin
        if (!rx_rst_n) begin
            rx_hi_n  <= 4'd0;
            rx_ctl_n <= 1'b0;
        end else begin
            rx_hi_n  <= rgmii_rxd;
            rx_ctl_n <= rgmii_rx_ctl;
        end
    end

    always @(posedge rgmii_rxc or negedge rx_rst_n) begin
        if (!rx_rst_n) begin
            gmii_rxd   <= 8'd0;
            gmii_rx_dv <= 1'b0;
            gmii_rx_er <= 1'b0;
        end else begin
            gmii_rxd   <= speed_1000m ? {rx_hi_n, rx_lo_p} : {4'd0, rx_lo_p};
            gmii_rx_dv <= rx_dv_p;
            gmii_rx_er <= rx_dv_p ^ rx_ctl_n;
        end
    end

endmodule

module eth_ipv4_csum_offload (
    input  wire        clk,
    input  wire        rst_n,

    // Byte stream input (Ethernet II frame starting at Dest MAC byte 0)
    input  wire        sof,          // 1-cycle pulse on byte 0 (or start of frame)
    input  wire        valid,        // 1 when data_byte is valid
    input  wire        eof,          // 1 on final byte of frame
    input  wire        tx_mode,      // 1 = TX compute (zeroes bytes 24..25), 0 = RX verify
    input  wire [7:0]  data_byte,

    // Offload results (latched at end of IPv4 header, cleared on next sof)
    output reg         is_ipv4,
    output reg         csum_valid,
    output reg  [15:0] tx_csum,      // Computed RFC 1071 IPv4 header checksum (for TX insertion)
    output reg         rx_csum_ok,   // 1 if received IPv4 header checksum is valid
    output reg         rx_csum_err   // 1 if IPv4 frame has bad header checksum
);

    reg [10:0] byte_idx;
    reg        in_frame;
    reg        mode_r;
    reg [7:0]  eth_type_hi;
    reg        ipv4_det;
    reg [6:0]  hdr_end_idx;  // 14 + IHL*4 - 1 (max 14 + 60 - 1 = 73)
    reg [7:0]  hi_byte;
    reg [19:0] acc;

    // One's-complement fold of 20-bit accumulator to 16 bits
    function [15:0] fold_ones_comp;
        input [19:0] sum_in;
        reg   [16:0] s1;
        reg   [16:0] s2;
        begin
            s1 = {1'b0, sum_in[15:0]} + {13'd0, sum_in[19:16]};
            s2 = {1'b0, s1[15:0]} + {16'd0, s1[16]};
            fold_ones_comp = s2[15:0];
        end
    endfunction

    wire [10:0] cur_idx = sof ? 11'd0 : byte_idx;
    wire        cur_mode = sof ? tx_mode : mode_r;
    wire        in_ipv4_hdr = (cur_idx >= 11'd14) && (cur_idx <= {4'd0, hdr_end_idx});
    wire        is_csum_field = (cur_idx == 11'd24) || (cur_idx == 11'd25);
    wire [7:0]  eff_byte = (cur_mode && is_csum_field) ? 8'h00 : data_byte;

    wire [19:0] acc_next = acc + {4'd0, hi_byte, eff_byte};
    wire [15:0] folded_final = fold_ones_comp(acc_next);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            byte_idx    <= 11'd0;
            in_frame    <= 1'b0;
            mode_r      <= 1'b0;
            eth_type_hi <= 8'd0;
            ipv4_det    <= 1'b0;
            hdr_end_idx <= 7'd33;
            hi_byte     <= 8'd0;
            acc         <= 20'd0;
            is_ipv4     <= 1'b0;
            csum_valid  <= 1'b0;
            tx_csum     <= 16'd0;
            rx_csum_ok  <= 1'b0;
            rx_csum_err <= 1'b0;
        end else if (valid) begin
            if (sof) begin
                in_frame    <= 1'b1;
                mode_r      <= tx_mode;
                byte_idx    <= 11'd1;
                eth_type_hi <= 8'd0;
                ipv4_det    <= 1'b0;
                hdr_end_idx <= 7'd33; // default 20-byte IPv4 header: bytes 14..33
                hi_byte     <= 8'd0;
                acc         <= 20'd0;
                is_ipv4     <= 1'b0;
                csum_valid  <= 1'b0;
                tx_csum     <= 16'd0;
                rx_csum_ok  <= 1'b0;
                rx_csum_err <= 1'b0;
            end else if (in_frame) begin
                if (eof) begin
                    in_frame <= 1'b0;
                end
                byte_idx <= cur_idx + 11'd1;

                // Parse Ethernet II EtherType at bytes 12..13
                if (cur_idx == 11'd12) begin
                    eth_type_hi <= data_byte;
                end else if (cur_idx == 11'd13) begin
                    if ((eth_type_hi == 8'h08) && (data_byte == 8'h00)) begin
                        ipv4_det <= 1'b1;
                        is_ipv4  <= 1'b1;
                    end
                end

                // Parse IPv4 Version & IHL at byte 14
                if (ipv4_det && (cur_idx == 11'd14)) begin
                    if ((data_byte[7:4] == 4'd4) && (data_byte[3:0] >= 4'd5)) begin
                        hdr_end_idx <= 7'd13 + {1'b0, data_byte[3:0], 2'b00};
                    end else begin
                        ipv4_det <= 1'b0;
                        is_ipv4  <= 1'b0;
                    end
                end

                // Accumulate 16-bit big-endian words across IPv4 header
                if (ipv4_det && in_ipv4_hdr) begin
                    if (cur_idx[0] == 1'b0) begin
                        // Even byte offset (14, 16, 18, ...) = MSB of 16-bit word
                        hi_byte <= eff_byte;
                    end else begin
                        // Odd byte offset (15, 17, ..., hdr_end_idx) = LSB of 16-bit word
                        acc <= acc_next;
                        if (cur_idx == {4'd0, hdr_end_idx}) begin
                            csum_valid <= 1'b1;
                            if (cur_mode) begin
                                tx_csum <= ~folded_final;
                            end else begin
                                rx_csum_ok  <= (folded_final == 16'hFFFF);
                                rx_csum_err <= (folded_final != 16'hFFFF);
                            end
                        end
                    end
                end
            end
        end
    end

endmodule
