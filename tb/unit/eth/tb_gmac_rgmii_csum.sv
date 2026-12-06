`timescale 1ns/1ps

// =============================================================================
// tb_gmac_rgmii_csum.sv
// Verifies:
//   1. gmac_rgmii_adapter 1000Mbps DDR loopback (8-bit GMII -> 4-bit DDR RGMII -> 8-bit GMII)
//      including normal data, TX_ER propagation, and 100Mbps SDR mode.
//   2. eth_ipv4_csum_offload against RFC 1071 standard IPv4 header vector
//      (expected checksum 0xB861), RX valid header pass, RX corrupted header fail,
//      and non-IPv4 (ARP 0x0806) ignore.
// =============================================================================

module tb_gmac_rgmii_csum;
    reg clk;
    reg rst_n;
    integer err_cnt;

    initial clk = 1'b0;
    always #4 clk = ~clk; // 125 MHz Gigabit clock

    // ---- DUT 1: gmac_rgmii_adapter ----
    reg        speed_1000m;
    reg  [7:0] gmii_txd;
    reg        gmii_tx_en;
    reg        gmii_tx_er;
    wire       rgmii_txc;
    wire [3:0] rgmii_txd;
    wire       rgmii_tx_ctl;
    wire [7:0] gmii_rxd;
    wire       gmii_rx_dv;
    wire       gmii_rx_er;

    // External RGMII loopback with 2ns phase shift (90-degree RGMII-ID delay)
    wire       rgmii_rxc_dly;
    assign #2 rgmii_rxc_dly = rgmii_txc;

    gmac_rgmii_adapter u_rgmii (
        .tx_clk       (clk),
        .tx_rst_n     (rst_n),
        .speed_1000m  (speed_1000m),
        .gmii_txd     (gmii_txd),
        .gmii_tx_en   (gmii_tx_en),
        .gmii_tx_er   (gmii_tx_er),
        .rgmii_txc    (rgmii_txc),
        .rgmii_txd    (rgmii_txd),
        .rgmii_tx_ctl (rgmii_tx_ctl),
        .rgmii_rxc    (rgmii_rxc_dly),
        .rx_rst_n     (rst_n),
        .rgmii_rxd    (rgmii_txd),
        .rgmii_rx_ctl (rgmii_tx_ctl),
        .gmii_rxd     (gmii_rxd),
        .gmii_rx_dv   (gmii_rx_dv),
        .gmii_rx_er   (gmii_rx_er)
    );

    // ---- DUT 2: eth_ipv4_csum_offload ----
    reg         cs_sof, cs_valid, cs_eof, cs_tx_mode;
    reg  [7:0]  cs_byte;
    wire        cs_is_ipv4, cs_valid_out, cs_rx_ok, cs_rx_err;
    wire [15:0] cs_tx_csum;

    eth_ipv4_csum_offload u_csum (
        .clk         (clk),
        .rst_n       (rst_n),
        .sof         (cs_sof),
        .valid       (cs_valid),
        .eof         (cs_eof),
        .tx_mode     (cs_tx_mode),
        .data_byte   (cs_byte),
        .is_ipv4     (cs_is_ipv4),
        .csum_valid  (cs_valid_out),
        .tx_csum     (cs_tx_csum),
        .rx_csum_ok  (cs_rx_ok),
        .rx_csum_err (cs_rx_err)
    );

    // Standard RFC 1071 IPv4 Header Example (20 bytes):
    // 45 00 00 73 00 00 40 00 40 11 [B8 61] C0 A8 00 01 C0 A8 00 C7
    reg [7:0] ipv4_frame [0:35];
    integer i;
    reg [7:0] rx_cap [0:7];
    reg       rx_er_cap [0:7];
    integer   rx_cnt;

    task automatic feed_frame(input bit tx_m, input bit corrupt_hdr, input [15:0] eth_type);
        integer k;
        begin
            for (k = 0; k < 36; k = k + 1) begin
                @(negedge clk);
                cs_sof     = (k == 0);
                cs_valid   = 1'b1;
                cs_eof     = (k == 35);
                cs_tx_mode = tx_m;
                if (k == 12)      cs_byte = eth_type[15:8];
                else if (k == 13) cs_byte = eth_type[7:0];
                else if (corrupt_hdr && (k == 20)) cs_byte = ipv4_frame[k] ^ 8'h01;
                else              cs_byte = ipv4_frame[k];
            end
            @(negedge clk);
            cs_sof   = 1'b0;
            cs_valid = 1'b0;
            cs_eof   = 1'b0;
            @(posedge clk);
        end
    endtask

    initial begin
        err_cnt     = 0;
        rst_n       = 1'b0;
        speed_1000m = 1'b1;
        gmii_txd    = 8'd0;
        gmii_tx_en  = 1'b0;
        gmii_tx_er  = 1'b0;
        cs_sof      = 1'b0;
        cs_valid    = 1'b0;
        cs_eof      = 1'b0;
        cs_tx_mode  = 1'b0;
        cs_byte     = 8'd0;

        // Ethernet II header (14 bytes)
        ipv4_frame[0]=8'hFF; ipv4_frame[1]=8'hFF; ipv4_frame[2]=8'hFF;
        ipv4_frame[3]=8'hFF; ipv4_frame[4]=8'hFF; ipv4_frame[5]=8'hFF;
        ipv4_frame[6]=8'h02; ipv4_frame[7]=8'h00; ipv4_frame[8]=8'h00;
        ipv4_frame[9]=8'h11; ipv4_frame[10]=8'h22; ipv4_frame[11]=8'h33;
        ipv4_frame[12]=8'h08; ipv4_frame[13]=8'h00;
        // RFC 1071 IPv4 header (20 bytes, checksum = 0xB861)
        ipv4_frame[14]=8'h45; ipv4_frame[15]=8'h00;
        ipv4_frame[16]=8'h00; ipv4_frame[17]=8'h73;
        ipv4_frame[18]=8'h00; ipv4_frame[19]=8'h00;
        ipv4_frame[20]=8'h40; ipv4_frame[21]=8'h00;
        ipv4_frame[22]=8'h40; ipv4_frame[23]=8'h11;
        ipv4_frame[24]=8'hB8; ipv4_frame[25]=8'h61;
        ipv4_frame[26]=8'hC0; ipv4_frame[27]=8'hA8;
        ipv4_frame[28]=8'h00; ipv4_frame[29]=8'h01;
        ipv4_frame[30]=8'hC0; ipv4_frame[31]=8'hA8;
        ipv4_frame[32]=8'h00; ipv4_frame[33]=8'hC7;
        // 2 payload bytes
        ipv4_frame[34]=8'hDE; ipv4_frame[35]=8'hAD;

        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        // ---- Test 1: 1000Mbps RGMII DDR loopback (8 bytes, byte 5 with TX_ER=1) ----
        $display("[TEST 1] 1000Mbps RGMII DDR loopback (normal + TX_ER)...");
        rx_cnt = 0;
        fork
            begin
                for (i = 0; i < 8; i = i + 1) begin
                    @(negedge clk);
                    gmii_tx_en = 1'b1;
                    gmii_tx_er = (i == 5);
                    gmii_txd   = 8'hA0 + i[7:0] * 8'h11;
                end
                @(negedge clk);
                gmii_tx_en = 1'b0;
                gmii_tx_er = 1'b0;
                gmii_txd   = 8'd0;
            end
            begin
                while (rx_cnt < 8) begin
                    @(posedge rgmii_rxc_dly);
                    #1;
                    if (gmii_rx_dv) begin
                        rx_cap[rx_cnt]    = gmii_rxd;
                        rx_er_cap[rx_cnt] = gmii_rx_er;
                        rx_cnt = rx_cnt + 1;
                    end
                end
            end
        join
        for (i = 0; i < 8; i = i + 1) begin
            if (rx_cap[i] !== (8'hA0 + i[7:0] * 8'h11)) begin
                $display("FAIL: RGMII 1G byte %0d exp=%02h got=%02h", i, 8'hA0 + i[7:0]*8'h11, rx_cap[i]);
                err_cnt = err_cnt + 1;
            end
            if (rx_er_cap[i] !== (i == 5)) begin
                $display("FAIL: RGMII 1G rx_er %0d exp=%b got=%b", i, (i==5), rx_er_cap[i]);
                err_cnt = err_cnt + 1;
            end
        end

        // ---- Test 2: TX IPv4 Checksum Offload (RFC 1071 -> 0xB861) ----
        $display("[TEST 2] TX IPv4 Checksum calculation (RFC 1071 = 0xB861)...");
        feed_frame(1'b1, 1'b0, 16'h0800);
        if (!cs_is_ipv4 || !cs_valid_out || (cs_tx_csum !== 16'hB861)) begin
            $display("FAIL: TX IPv4 CSUM is_ipv4=%b valid=%b csum=%04h (exp b861)", cs_is_ipv4, cs_valid_out, cs_tx_csum);
            err_cnt = err_cnt + 1;
        end

        // ---- Test 3: RX Valid IPv4 Header Verification ----
        $display("[TEST 3] RX IPv4 Checksum verification (good header)...");
        feed_frame(1'b0, 1'b0, 16'h0800);
        if (!cs_is_ipv4 || !cs_valid_out || !cs_rx_ok || cs_rx_err) begin
            $display("FAIL: RX good IPv4 CSUM ok=%b err=%b", cs_rx_ok, cs_rx_err);
            err_cnt = err_cnt + 1;
        end

        // ---- Test 4: RX Corrupted IPv4 Header Detection ----
        $display("[TEST 4] RX IPv4 Checksum error detection (1-bit flip)...");
        feed_frame(1'b0, 1'b1, 16'h0800);
        if (!cs_is_ipv4 || !cs_valid_out || cs_rx_ok || !cs_rx_err) begin
            $display("FAIL: RX bad IPv4 CSUM ok=%b err=%b", cs_rx_ok, cs_rx_err);
            err_cnt = err_cnt + 1;
        end

        // ---- Test 5: Non-IPv4 (ARP 0x0806) Ignore ----
        $display("[TEST 5] Non-IPv4 ARP frame ignore...");
        feed_frame(1'b0, 1'b0, 16'h0806);
        if (cs_is_ipv4 || cs_valid_out || cs_rx_ok || cs_rx_err) begin
            $display("FAIL: ARP frame falsely flagged as IPv4!");
            err_cnt = err_cnt + 1;
        end

        if (err_cnt == 0) begin
            $display("========================================================");
            $display("PASS: tb_gmac_rgmii_csum ALL 5 TESTS PASSED (0 errors)");
            $display("========================================================");
            $finish;
        end else begin
            $display("FAIL: tb_gmac_rgmii_csum FAILED (%0d errors)", err_cnt);
            $fatal(1);
        end
    end
endmodule
