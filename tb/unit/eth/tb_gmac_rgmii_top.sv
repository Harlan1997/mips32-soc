`timescale 1ns/1ps

// =============================================================================
// Unit Test: gmac_rgmii_top (v4.2 Commercial 1000M RGMII GMAC Fusion)
// Verifies:
//   T1: 1000M DDR RGMII loopback + Unicast MAC match + HW TX/RX IPv4 CSUM offload
//   T2: Hardware L2 MAC filter drops unmatched unicast frame (RX_DROP_CNT++)
//   T3: Broadcast frame accepted (FF:FF:FF:FF:FF:FF)
//   T4: IEEE 802.1Q VLAN tag detection (0x8100) & 16-bit TCI extraction
//   T5: Corrupted IPv4 checksum flagged by RX_CSUM_ERR
// =============================================================================
module tb_gmac_rgmii_top;
    // 125 MHz GMAC clock (8ns period)
    reg clk = 1'b0;
    always #4 clk = ~clk;

    reg        rst_n = 1'b0;
    reg        psel = 1'b0, penable = 1'b0, pwrite = 1'b0;
    reg  [7:0] paddr = 8'd0;
    reg [31:0] pwdata = 32'd0;
    wire [31:0] prdata;
    wire       pready, pslverr, irq;

    wire       rgmii_txc;
    wire [3:0] rgmii_txd;
    wire       rgmii_tx_ctl;

    // RGMII-ID 90-degree (2ns) clock skew loopback
    wire       rgmii_rxc;
    assign #2  rgmii_rxc = rgmii_txc;

    gmac_rgmii_top #(.BUF_BYTES(256)) dut (
        .clk(clk), .rst_n(rst_n),
        .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .prdata(prdata),
        .pready(pready), .pslverr(pslverr), .irq(irq),
        .rgmii_txc(rgmii_txc), .rgmii_txd(rgmii_txd), .rgmii_tx_ctl(rgmii_tx_ctl),
        .rgmii_rxc(rgmii_rxc), .rgmii_rxd(rgmii_txd), .rgmii_rx_ctl(rgmii_tx_ctl)
    );

    localparam [7:0] REG_CTRL        = 8'h00;
    localparam [7:0] REG_STATUS      = 8'h04;
    localparam [7:0] REG_MAC_LO      = 8'h08;
    localparam [7:0] REG_MAC_HI      = 8'h0C;
    localparam [7:0] REG_TX_DATA     = 8'h10;
    localparam [7:0] REG_TX_LEN      = 8'h14;
    localparam [7:0] REG_TX_PTR      = 8'h18;
    localparam [7:0] REG_RX_DATA     = 8'h1C;
    localparam [7:0] REG_RX_LEN      = 8'h20;
    localparam [7:0] REG_RX_PTR      = 8'h24;
    localparam [7:0] REG_RX_VLAN     = 8'h28;
    localparam [7:0] REG_TX_OK_CNT   = 8'h2C;
    localparam [7:0] REG_RX_OK_CNT   = 8'h30;
    localparam [7:0] REG_RX_DROP_CNT = 8'h34;

    task automatic apb_write(input [7:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            psel = 1'b1; penable = 1'b0; pwrite = 1'b1; paddr = addr; pwdata = data;
            @(negedge clk);
            penable = 1'b1;
            @(posedge clk);
            @(negedge clk);
            psel = 1'b0; penable = 1'b0; pwrite = 1'b0;
        end
    endtask

    task automatic apb_read(input [7:0] addr, output [31:0] data);
        begin
            @(negedge clk);
            psel = 1'b1; penable = 1'b0; pwrite = 1'b0; paddr = addr;
            @(negedge clk);
            penable = 1'b1;
            #1; data = prdata;
            @(posedge clk);
            @(negedge clk);
            psel = 1'b0; penable = 1'b0;
        end
    endtask

    reg [7:0] frame [0:63];
    integer i, errors = 0;
    reg [31:0] rd, status, rx_len, rx_vlan, rx_ok, rx_drop;

    task automatic load_tx_frame(input integer len);
        integer w;
        begin
            apb_write(REG_TX_PTR, 32'd0);
            for (w = 0; w < len; w = w + 4) begin
                apb_write(REG_TX_DATA, {frame[w+3], frame[w+2], frame[w+1], frame[w]});
            end
            apb_write(REG_TX_LEN, len);
        end
    endtask

    task automatic wait_tx_done();
        begin
            status = 32'd0;
            while (!status[1]) begin
                repeat(4) @(posedge clk);
                apb_read(REG_STATUS, status);
            end
            repeat(20) @(posedge clk); // Let RGMII loopback finish RX_CHECK
        end
    endtask

    // Helper: build standard 60B Ethernet II + RFC 1071 IPv4 frame (expected csum = 0xB861)
    task automatic build_ipv4_frame(
        input [47:0] dst_mac,
        input [15:0] ip_csum
    );
        begin
            for (i = 0; i < 64; i = i + 1) frame[i] = 8'h00;
            // Dst MAC (bytes 0..5)
            frame[0] = dst_mac[47:40]; frame[1] = dst_mac[39:32]; frame[2] = dst_mac[31:24];
            frame[3] = dst_mac[23:16]; frame[4] = dst_mac[15:8];  frame[5] = dst_mac[7:0];
            // Src MAC (bytes 6..11)
            frame[6] = 8'hAA; frame[7] = 8'hBB; frame[8] = 8'hCC;
            frame[9] = 8'hDD; frame[10]= 8'hEE; frame[11]= 8'h01;
            // EtherType = IPv4 (0x0800)
            frame[12] = 8'h08; frame[13] = 8'h00;
            // RFC 1071 IPv4 header: 45 00 00 73 00 00 40 00 40 11 <csum> c0 a8 00 01 c0 a8 00 c7
            frame[14] = 8'h45; frame[15] = 8'h00; frame[16] = 8'h00; frame[17] = 8'h73;
            frame[18] = 8'h00; frame[19] = 8'h00; frame[20] = 8'h40; frame[21] = 8'h00;
            frame[22] = 8'h40; frame[23] = 8'h11;
            frame[24] = ip_csum[15:8]; frame[25] = ip_csum[7:0];
            frame[26] = 8'hC0; frame[27] = 8'hA8; frame[28] = 8'h00; frame[29] = 8'h01;
            frame[30] = 8'hC0; frame[31] = 8'hA8; frame[32] = 8'h00; frame[33] = 8'hC7;
            // Payload pattern
            for (i = 34; i < 60; i = i + 1) frame[i] = i[7:0];
        end
    endtask

    initial begin
        repeat(6) @(posedge clk);
        rst_n = 1'b1;
        repeat(4) @(posedge clk);

        // Program Station MAC = 02:11:22:33:44:55
        apb_write(REG_MAC_LO, 32'h3322_1102);
        apb_write(REG_MAC_HI, 32'h0000_5544);

        // =====================================================================
        // T1: 1000M RGMII Loopback + Unicast + HW TX/RX IPv4 CSUM Offload
        // =====================================================================
        $display("[TEST 1] 1000M RGMII loopback + Unicast + HW TX/RX IPv4 CSUM offload...");
        build_ipv4_frame(48'h0211_2233_4455, 16'h0000);
        load_tx_frame(60);
        // CTRL: IRQ_EN(6)=1, RX_EN(5)=1, BCAST_EN(4)=1, PROMISC(3)=0, TX_CSUM_EN(2)=1, SPEED_1000M(1)=1, TX_START(0)=1
        apb_write(REG_CTRL, 32'h0000_0077);
        wait_tx_done();

        apb_read(REG_STATUS, status);
        apb_read(REG_RX_LEN, rx_len);
        // Read RX_DATA at byte offset 24 (word 6) to inspect inserted IPv4 checksum
        apb_write(REG_RX_PTR, 32'd24);
        apb_read(REG_RX_DATA, rd);
        if (!status[2] || !status[3] || status[4] || status[5] || !status[6] || rx_len !== 32'd60 ||
            rd[15:0] !== 16'h61B8 || !irq) begin
            $display("  [FAIL] T1 status=0x%08x rx_len=%0d csum_word=0x%08x irq=%0d", status, rx_len, rd, irq);
            errors = errors + 1;
        end else begin
            $display("  [PASS] T1: 1000M RGMII loopback + TX/RX IPv4 CSUM=0xB861 verified (len=%0d, irq=1)", rx_len);
        end
        apb_write(REG_STATUS, 32'h0000_0006); // W1C TX_DONE & RX_VALID

        // =====================================================================
        // T2: L2 MAC Filter Drops Unmatched Unicast Frame
        // =====================================================================
        $display("[TEST 2] Hardware L2 MAC filter drops unmatched unicast frame...");
        build_ipv4_frame(48'hAABB_CCDD_EEFF, 16'h0000);
        load_tx_frame(60);
        apb_write(REG_CTRL, 32'h0000_0077);
        wait_tx_done();

        apb_read(REG_STATUS, status);
        apb_read(REG_RX_DROP_CNT, rx_drop);
        if (status[2] !== 1'b0 || rx_drop !== 32'd1) begin
            $display("  [FAIL] T2 unmatched frame not dropped! status=0x%08x drop=%0d", status, rx_drop);
            errors = errors + 1;
        end else begin
            $display("  [PASS] T2: Unmatched unicast silently dropped (RX_DROP_CNT=%0d)", rx_drop);
        end
        apb_write(REG_STATUS, 32'h0000_0006);

        // =====================================================================
        // T3: Broadcast Frame Accepted
        // =====================================================================
        $display("[TEST 3] Broadcast frame accepted (FF:FF:FF:FF:FF:FF)...");
        build_ipv4_frame(48'hFFFF_FFFF_FFFF, 16'h0000);
        load_tx_frame(60);
        apb_write(REG_CTRL, 32'h0000_0077);
        wait_tx_done();

        apb_read(REG_STATUS, status);
        apb_read(REG_RX_OK_CNT, rx_ok);
        if (!status[2] || !status[3] || rx_ok !== 32'd2) begin
            $display("  [FAIL] T3 broadcast rejected! status=0x%08x rx_ok=%0d", status, rx_ok);
            errors = errors + 1;
        end else begin
            $display("  [PASS] T3: Broadcast frame accepted (RX_OK_CNT=%0d)", rx_ok);
        end
        apb_write(REG_STATUS, 32'h0000_0006);

        // =====================================================================
        // T4: IEEE 802.1Q VLAN Tag Detection & TCI Extraction (0x8100, TCI=0xA123)
        // =====================================================================
        $display("[TEST 4] IEEE 802.1Q VLAN tag detection & TCI extraction...");
        build_ipv4_frame(48'h0211_2233_4455, 16'h0000);
        frame[12] = 8'h81; frame[13] = 8'h00; // 802.1Q TPID
        frame[14] = 8'hA1; frame[15] = 8'h23; // TCI: PCP=5, DEI=0, VID=0x123
        frame[16] = 8'h08; frame[17] = 8'h00; // Inner EtherType
        load_tx_frame(60);
        apb_write(REG_CTRL, 32'h0000_0073); // TX_CSUM_EN=0
        wait_tx_done();

        apb_read(REG_STATUS, status);
        apb_read(REG_RX_VLAN, rx_vlan);
        if (!status[2] || !status[7] || rx_vlan[16:0] !== 17'h1_A123) begin
            $display("  [FAIL] T4 VLAN mismatch! status=0x%08x rx_vlan=0x%08x", status, rx_vlan);
            errors = errors + 1;
        end else begin
            $display("  [PASS] T4: 802.1Q VLAN detected (RX_VLAN_TCI=0x%04x)", rx_vlan[15:0]);
        end
        apb_write(REG_STATUS, 32'h0000_0006);

        // =====================================================================
        // T5: Corrupted IPv4 Checksum Flagged by RX_CSUM_ERR
        // =====================================================================
        $display("[TEST 5] Corrupted IPv4 checksum flagged by RX_CSUM_ERR...");
        build_ipv4_frame(48'h0211_2233_4455, 16'hDEAD);
        load_tx_frame(60);
        apb_write(REG_CTRL, 32'h0000_0073); // TX_CSUM_EN=0 (preserve bad checksum)
        wait_tx_done();

        apb_read(REG_STATUS, status);
        if (!status[2] || status[3] || !status[4] || !status[6]) begin
            $display("  [FAIL] T5 bad IPv4 csum not flagged! status=0x%08x", status);
            errors = errors + 1;
        end else begin
            $display("  [PASS] T5: Corrupted IPv4 checksum flagged (RX_CSUM_ERR=1, RX_CSUM_OK=0)");
        end

        if (errors == 0) begin
            $display("================================================================");
            $display("PASS: tb_gmac_rgmii_top ALL 5 TESTS PASSED (0 errors)");
            $display("================================================================");
        end else begin
            $display("FAIL: tb_gmac_rgmii_top had %0d errors", errors);
            $fatal(1);
        end
        $finish;
    end
endmodule
