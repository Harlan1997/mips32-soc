`timescale 1ns/1ps

module tb_scu_cov_closure;
    localparam int LINE_BITS = 256;
    localparam int TAG_W     = 27;

    localparam [1:0] CMD_READ_SHARED  = 2'd0;
    localparam [1:0] CMD_READ_UNIQUE  = 2'd1;
    localparam [1:0] CMD_CLEAN_UNIQUE = 2'd2;
    localparam [1:0] CMD_WRITE_BACK   = 2'd3;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // DUT 1: scu_mesi (direct stimulus for 100% branch/FSM/toggle closure)
    // -------------------------------------------------------------------------
    reg                  scu_rst_n;
    reg                  c0_req_valid, c1_req_valid;
    wire                 c0_req_ready, c1_req_ready;
    reg  [1:0]           c0_req_cmd,   c1_req_cmd;
    reg  [TAG_W-1:0]     c0_req_addr,  c1_req_addr;
    reg  [LINE_BITS-1:0] c0_req_wdata, c1_req_wdata;
    wire                 c0_resp_valid, c1_resp_valid;
    wire [1:0]           c0_resp_state, c1_resp_state;
    wire                 c0_resp_from_peer, c1_resp_from_peer;
    wire [LINE_BITS-1:0] c0_resp_data, c1_resp_data;

    wire                 c0_snp_valid, c1_snp_valid;
    wire [1:0]           c0_snp_cmd,   c1_snp_cmd;
    wire [TAG_W-1:0]     c0_snp_addr,  c1_snp_addr;
    reg                  c0_snp_resp_valid, c1_snp_resp_valid;
    reg                  c0_snp_resp_hit,   c1_snp_resp_hit;
    reg                  c0_snp_resp_dirty, c1_snp_resp_dirty;
    reg  [LINE_BITS-1:0] c0_snp_resp_data,  c1_snp_resp_data;

    wire                 l2_req_valid;
    reg                  l2_req_ready;
    wire                 l2_req_we;
    wire [TAG_W-1:0]     l2_req_addr;
    wire [LINE_BITS-1:0] l2_req_wdata;
    reg                  l2_resp_valid;
    reg  [LINE_BITS-1:0] l2_resp_rdata;
    reg                  c0_ll_set, c0_sc_clear, c1_ll_set, c1_sc_clear;
    reg  [TAG_W-1:0]     c0_ll_addr, c1_ll_addr;
    wire                 c0_res_valid, c1_res_valid;
    wire [TAG_W-1:0]     c0_res_addr, c1_res_addr;
    wire [31:0]          stat_snoop_count, stat_intervention_count, stat_upgrade_count;

    scu_mesi u_scu (
        .clk(clk), .rst_n(scu_rst_n),
        .c0_req_valid(c0_req_valid), .c0_req_ready(c0_req_ready),
        .c0_req_cmd(c0_req_cmd), .c0_req_addr(c0_req_addr), .c0_req_wdata(c0_req_wdata),
        .c0_resp_valid(c0_resp_valid), .c0_resp_state(c0_resp_state),
        .c0_resp_from_peer(c0_resp_from_peer), .c0_resp_data(c0_resp_data),
        .c0_snp_valid(c0_snp_valid), .c0_snp_cmd(c0_snp_cmd), .c0_snp_addr(c0_snp_addr),
        .c0_snp_resp_valid(c0_snp_resp_valid), .c0_snp_resp_hit(c0_snp_resp_hit),
        .c0_snp_resp_dirty(c0_snp_resp_dirty), .c0_snp_resp_data(c0_snp_resp_data),
        .c1_req_valid(c1_req_valid), .c1_req_ready(c1_req_ready),
        .c1_req_cmd(c1_req_cmd), .c1_req_addr(c1_req_addr), .c1_req_wdata(c1_req_wdata),
        .c1_resp_valid(c1_resp_valid), .c1_resp_state(c1_resp_state),
        .c1_resp_from_peer(c1_resp_from_peer), .c1_resp_data(c1_resp_data),
        .c1_snp_valid(c1_snp_valid), .c1_snp_cmd(c1_snp_cmd), .c1_snp_addr(c1_snp_addr),
        .c1_snp_resp_valid(c1_snp_resp_valid), .c1_snp_resp_hit(c1_snp_resp_hit),
        .c1_snp_resp_dirty(c1_snp_resp_dirty), .c1_snp_resp_data(c1_snp_resp_data),
        .l2_req_valid(l2_req_valid), .l2_req_ready(l2_req_ready),
        .l2_req_we(l2_req_we), .l2_req_addr(l2_req_addr), .l2_req_wdata(l2_req_wdata),
        .l2_resp_valid(l2_resp_valid), .l2_resp_rdata(l2_resp_rdata),
        .c0_ll_set(c0_ll_set), .c0_ll_addr(c0_ll_addr), .c0_sc_clear(c0_sc_clear),
        .c0_res_valid(c0_res_valid), .c0_res_addr(c0_res_addr),
        .c1_ll_set(c1_ll_set), .c1_ll_addr(c1_ll_addr), .c1_sc_clear(c1_sc_clear),
        .c1_res_valid(c1_res_valid), .c1_res_addr(c1_res_addr),
        .stat_snoop_count(stat_snoop_count),
        .stat_intervention_count(stat_intervention_count),
        .stat_upgrade_count(stat_upgrade_count)
    );

    // -------------------------------------------------------------------------
    // DUT 2: scu_axi_bridge (direct stimulus for 100% branch/FSM/toggle closure)
    // -------------------------------------------------------------------------
    reg                  br_rst_n;
    reg                  br_req_valid;
    wire                 br_req_ready;
    reg                  br_req_we;
    reg  [TAG_W-1:0]     br_req_addr;
    reg  [LINE_BITS-1:0] br_req_wdata;
    wire                 br_resp_valid;
    wire [LINE_BITS-1:0] br_resp_rdata;

    wire [3:0]  awid, awcache, wstrb, arid, arcache;
    wire [31:0] awaddr, wdata, araddr;
    wire [7:0]  awlen, arlen;
    wire [2:0]  awsize, awprot, arsize, arprot;
    wire [1:0]  awburst, awlock, arburst, arlock;
    wire        awvalid, wlast, wvalid, bready, arvalid, rready;
    reg         awready, wready, bvalid, arready, rvalid, rlast;
    reg  [3:0]  bid, rid;
    reg  [1:0]  bresp, rresp;
    reg  [31:0] rdata;

    scu_axi_bridge u_bridge (
        .clk(clk), .rst_n(br_rst_n),
        .l2_req_valid(br_req_valid), .l2_req_ready(br_req_ready),
        .l2_req_we(br_req_we), .l2_req_addr(br_req_addr), .l2_req_wdata(br_req_wdata),
        .l2_resp_valid(br_resp_valid), .l2_resp_rdata(br_resp_rdata),
        .awid(awid), .awaddr(awaddr), .awlen(awlen), .awsize(awsize),
        .awburst(awburst), .awlock(awlock), .awcache(awcache), .awprot(awprot),
        .awvalid(awvalid), .awready(awready),
        .wdata(wdata), .wstrb(wstrb), .wlast(wlast), .wvalid(wvalid), .wready(wready),
        .bid(bid), .bresp(bresp), .bvalid(bvalid), .bready(bready),
        .arid(arid), .araddr(araddr), .arlen(arlen), .arsize(arsize),
        .arburst(arburst), .arlock(arlock), .arcache(arcache), .arprot(arprot),
        .arvalid(arvalid), .arready(arready),
        .rid(rid), .rdata(rdata), .rresp(rresp), .rlast(rlast), .rvalid(rvalid), .rready(rready)
    );

    task automatic scu_idle();
        c0_req_valid = 0; c1_req_valid = 0;
        c0_req_cmd = 0; c1_req_cmd = 0;
        c0_req_addr = 0; c1_req_addr = 0;
        c0_req_wdata = 0; c1_req_wdata = 0;
        c0_snp_resp_valid = 0; c1_snp_resp_valid = 0;
        c0_snp_resp_hit = 0; c1_snp_resp_hit = 0;
        c0_snp_resp_dirty = 0; c1_snp_resp_dirty = 0;
        c0_snp_resp_data = 0; c1_snp_resp_data = 0;
        l2_req_ready = 1; l2_resp_valid = 0; l2_resp_rdata = 0;
        c0_ll_set = 0; c0_sc_clear = 0; c0_ll_addr = 0;
        c1_ll_set = 0; c1_sc_clear = 0; c1_ll_addr = 0;
    endtask

    task automatic scu_reset();
        scu_idle();
        scu_rst_n = 0;
        repeat (2) @(posedge clk);
        scu_rst_n = 1;
        @(posedge clk);
    endtask

    // Complete one SCU transaction with configurable snoop/L2 responses & stalls
    task automatic scu_tx(
        input bit             core,
        input bit             both_valid,
        input [1:0]           cmd,
        input [TAG_W-1:0]     addr,
        input [LINE_BITS-1:0] wdata_in,
        input bit             peer_hit,
        input bit             peer_dirty,
        input [LINE_BITS-1:0] peer_data,
        input [LINE_BITS-1:0] l2_data,
        input int             l2_stall_cycs
    );
        int g;
        @(negedge clk);
        if (both_valid) begin
            c0_req_valid = 1; c0_req_cmd = cmd; c0_req_addr = addr; c0_req_wdata = wdata_in;
            c1_req_valid = 1; c1_req_cmd = cmd; c1_req_addr = ~addr; c1_req_wdata = ~wdata_in;
        end else if (core == 0) begin
            c0_req_valid = 1; c0_req_cmd = cmd; c0_req_addr = addr; c0_req_wdata = wdata_in;
            c1_req_valid = 0;
        end else begin
            c1_req_valid = 1; c1_req_cmd = cmd; c1_req_addr = addr; c1_req_wdata = wdata_in;
            c0_req_valid = 0;
        end
        @(posedge clk);
        @(negedge clk);
        c0_req_valid = 0; c1_req_valid = 0;

        // Handle snoop and/or L2 until resp_valid
        for (g = 0; g < 40; g++) begin
            if (c0_snp_valid) begin
                c0_snp_resp_valid = 1;
                c0_snp_resp_hit   = peer_hit;
                c0_snp_resp_dirty = peer_dirty;
                c0_snp_resp_data  = peer_data;
            end else begin
                c0_snp_resp_valid = 0;
            end
            if (c1_snp_valid) begin
                c1_snp_resp_valid = 1;
                c1_snp_resp_hit   = peer_hit;
                c1_snp_resp_dirty = peer_dirty;
                c1_snp_resp_data  = peer_data;
            end else begin
                c1_snp_resp_valid = 0;
            end
            if (l2_req_valid) begin
                if (l2_stall_cycs > 0) begin
                    l2_req_ready = 0;
                    l2_stall_cycs--;
                end else begin
                    l2_req_ready = 1;
                end
            end else begin
                l2_req_ready = 1;
            end
            if (u_scu.state == 3'd3 || u_scu.state == 3'd5) begin
                // Wait 1 cycle then respond
                l2_resp_valid = 1;
                l2_resp_rdata = l2_data;
            end else begin
                l2_resp_valid = 0;
            end
            @(posedge clk);
            if (c0_resp_valid || c1_resp_valid) begin
                @(negedge clk);
                c0_snp_resp_valid = 0; c1_snp_resp_valid = 0;
                l2_resp_valid = 0; l2_req_ready = 1;
                return;
            end
            @(negedge clk);
        end
        $fatal(1, "SCU tx timeout cmd=%0d", cmd);
    endtask

    task automatic br_idle();
        br_req_valid = 0; br_req_we = 0; br_req_addr = 0; br_req_wdata = 0;
        awready = 1; wready = 1; bvalid = 0; bid = 0; bresp = 0;
        arready = 1; rvalid = 0; rlast = 0; rid = 0; rresp = 0; rdata = 0;
    endtask

    task automatic br_reset();
        br_idle();
        br_rst_n = 0;
        repeat (2) @(posedge clk);
        br_rst_n = 1;
        @(posedge clk);
    endtask

    task automatic br_read(
        input [TAG_W-1:0]     addr,
        input [LINE_BITS-1:0] rline,
        input bit             with_stalls,
        input [3:0]           rid_in,
        input [1:0]           rresp_in
    );
        int beat;
        @(negedge clk);
        br_req_valid = 1; br_req_we = 0; br_req_addr = addr;
        arready = with_stalls ? 0 : 1;
        @(posedge clk);
        @(negedge clk);
        br_req_valid = 0;
        if (with_stalls) begin
            @(posedge clk); @(negedge clk);
            arready = 1;
        end
        while (!arvalid) @(posedge clk);
        @(posedge clk); // AR handshake
        @(negedge clk);
        arready = 0;
        for (beat = 0; beat < 8; beat++) begin
            if (with_stalls && (beat == 2 || beat == 6)) begin
                rvalid = 0; rlast = 0;
                @(posedge clk); @(negedge clk);
            end
            rvalid = 1;
            rlast  = (beat == 7);
            rid    = rid_in;
            rresp  = rresp_in;
            rdata  = rline[beat*32 +: 32];
            @(posedge clk);
            @(negedge clk);
        end
        rvalid = 0; rlast = 0;
        if (!br_resp_valid || br_resp_rdata !== rline)
            $fatal(1, "Bridge read mismatch got=%h exp=%h", br_resp_rdata, rline);
        @(posedge clk);
    endtask

    task automatic br_write(
        input [TAG_W-1:0]     addr,
        input [LINE_BITS-1:0] wline,
        input bit             with_stalls,
        input [3:0]           bid_in,
        input [1:0]           bresp_in
    );
        int beat;
        reg [LINE_BITS-1:0] cap;
        cap = 0;
        @(negedge clk);
        br_req_valid = 1; br_req_we = 1; br_req_addr = addr; br_req_wdata = wline;
        awready = with_stalls ? 0 : 1;
        wready  = with_stalls ? 0 : 1;
        bvalid  = 0;
        @(posedge clk);
        @(negedge clk);
        br_req_valid = 0;
        if (with_stalls) begin
            @(posedge clk); @(negedge clk);
            awready = 1;
        end
        while (!awvalid) @(posedge clk);
        @(posedge clk); // AW handshake
        @(negedge clk);
        awready = 0;
        beat = 0;
        while (beat < 8) begin
            if (with_stalls && (beat == 1 || beat == 5)) begin
                wready = 0;
                @(posedge clk); @(negedge clk);
            end
            wready = 1;
            @(posedge clk);
            if (wvalid && wready) begin
                cap[beat*32 +: 32] = wdata;
                beat++;
            end
            @(negedge clk);
        end
        wready = 0;
        if (with_stalls) begin
            bvalid = 0;
            @(posedge clk); @(negedge clk);
        end
        bvalid = 1; bid = bid_in; bresp = bresp_in;
        @(posedge clk);
        @(negedge clk);
        bvalid = 0;
        if (!br_resp_valid || cap !== wline)
            $fatal(1, "Bridge write mismatch got=%h exp=%h", cap, wline);
        @(posedge clk);
    endtask

    initial begin
        int k;
        reg [LINE_BITS-1:0] p0, p1, p2, p3;
        p0 = {LINE_BITS{1'b0}};
        p1 = {LINE_BITS{1'b1}};
        p2 = {32{8'hAA}};
        p3 = {32{8'h55}};

        // =====================================================================
        // PART 1: scu_mesi full command/snoop/backpressure/toggle/reset closure
        // =====================================================================
        scu_reset();

        // Walking 0/1/A/5 across all 4 commands & both cores & all snoop paths
        // 1. CMD_READ_SHARED: peer miss (L2 RD -> E), peer hit clean (S), peer hit dirty (WB + S)
        scu_tx(0, 0, CMD_READ_SHARED,  27'h0000000, p0, 0, 0, p0, p1, 2);
        scu_tx(1, 0, CMD_READ_SHARED,  27'h7FFFFFF, p1, 0, 0, p1, p0, 1);
        scu_tx(0, 0, CMD_READ_SHARED,  27'h5555555, p2, 1, 0, p3, p0, 0);
        scu_tx(1, 0, CMD_READ_SHARED,  27'h2AAAAAA, p3, 1, 0, p2, p1, 0);
        scu_tx(0, 0, CMD_READ_SHARED,  27'h5555555, p0, 1, 1, p1, p0, 2);
        scu_tx(1, 0, CMD_READ_SHARED,  27'h2AAAAAA, p1, 1, 1, p0, p1, 2);

        // 2. CMD_READ_UNIQUE: peer miss, peer hit CLEAN (lines 336-340!), peer hit DIRTY
        scu_tx(0, 0, CMD_READ_UNIQUE,  27'h7FFFFFF, p1, 0, 0, p0, p2, 2);
        scu_tx(1, 0, CMD_READ_UNIQUE,  27'h0000000, p0, 0, 0, p1, p3, 1);
        scu_tx(0, 0, CMD_READ_UNIQUE,  27'h5555555, p2, 1, 0, p1, p0, 0);
        scu_tx(1, 0, CMD_READ_UNIQUE,  27'h2AAAAAA, p3, 1, 0, p0, p1, 0);
        scu_tx(0, 0, CMD_READ_UNIQUE,  27'h1234567, p0, 1, 1, p2, p0, 0);
        scu_tx(1, 0, CMD_READ_UNIQUE,  27'h6543210, p1, 1, 1, p3, p0, 0);

        // 3. CMD_CLEAN_UNIQUE: peer miss, peer hit clean, peer hit dirty
        scu_tx(0, 0, CMD_CLEAN_UNIQUE, 27'h5555555, p2, 0, 0, p0, p0, 0);
        scu_tx(1, 0, CMD_CLEAN_UNIQUE, 27'h2AAAAAA, p3, 1, 0, p1, p0, 0);
        scu_tx(0, 0, CMD_CLEAN_UNIQUE, 27'h7FFFFFF, p1, 1, 1, p2, p0, 1);
        scu_tx(1, 0, CMD_CLEAN_UNIQUE, 27'h0000000, p0, 1, 1, p3, p0, 1);

        // 4. CMD_WRITE_BACK with stalls + full data/addr toggles
        scu_tx(0, 0, CMD_WRITE_BACK,   27'h7FFFFFF, p1, 0, 0, p0, p0, 2);
        scu_tx(1, 0, CMD_WRITE_BACK,   27'h0000000, p0, 0, 0, p0, p0, 2);
        scu_tx(0, 0, CMD_WRITE_BACK,   27'h5555555, p2, 0, 0, p0, p0, 0);
        scu_tx(1, 0, CMD_WRITE_BACK,   27'h2AAAAAA, p3, 0, 0, p0, p0, 0);

        // 5. Simultaneous dual-core arbitration (rr_prio = 0 and rr_prio = 1)
        scu_tx(0, 1, CMD_READ_SHARED,  27'h1111111, p2, 0, 0, p0, p3, 0);
        scu_tx(1, 1, CMD_READ_UNIQUE,  27'h6666666, p3, 1, 0, p2, p0, 0);

        // 5b. Global LL/SC reservation monitor full toggle & match/mismatch/clear closure
        @(negedge clk); c0_ll_set = 1; c0_ll_addr = 27'h7FFFFFF; c1_ll_set = 1; c1_ll_addr = 27'h7FFFFFF;
        @(posedge clk); @(negedge clk); c0_ll_set = 0; c1_ll_set = 0;
        // Peer exclusive to DIFFERENT address (res_valid=1, addr!=req_addr)
        scu_tx(1, 0, CMD_READ_UNIQUE,  27'h0000001, p0, 0, 0, p0, p0, 0);
        scu_tx(0, 0, CMD_READ_UNIQUE,  27'h0000002, p0, 0, 0, p0, p0, 0);
        // Peer exclusive to SAME address (clears reservation)
        scu_tx(1, 0, CMD_READ_UNIQUE,  27'h7FFFFFF, p0, 0, 0, p0, p0, 0);
        scu_tx(0, 0, CMD_CLEAN_UNIQUE, 27'h7FFFFFF, p0, 0, 0, p0, p0, 0);
        // Peer exclusive to SAME address while res_valid=0 (res_valid=0, addr==req_addr)
        scu_tx(1, 0, CMD_READ_UNIQUE,  27'h7FFFFFF, p0, 0, 0, p0, p0, 0);
        scu_tx(0, 0, CMD_READ_UNIQUE,  27'h7FFFFFF, p0, 0, 0, p0, p0, 0);
        // Walk 0/A/5 on ll_addr + sc_clear
        @(negedge clk); c0_ll_set = 1; c0_ll_addr = 27'h0000000; c1_ll_set = 1; c1_ll_addr = 27'h0000000;
        @(posedge clk); @(negedge clk); c0_ll_set = 0; c1_ll_set = 0; c0_sc_clear = 1; c1_sc_clear = 1;
        @(posedge clk); @(negedge clk); c0_sc_clear = 0; c1_sc_clear = 0;
        @(negedge clk); c0_ll_set = 1; c0_ll_addr = 27'h5555555; c1_ll_set = 1; c1_ll_addr = 27'h2AAAAAA;
        @(posedge clk); @(negedge clk); c0_ll_set = 0; c1_ll_set = 0;
        @(negedge clk); c0_ll_set = 1; c0_ll_addr = 27'h2AAAAAA; c1_ll_set = 1; c1_ll_addr = 27'h5555555;
        @(posedge clk); @(negedge clk); c0_ll_set = 0; c1_ll_set = 0; c0_sc_clear = 1; c1_sc_clear = 1;
        @(posedge clk); @(negedge clk); c0_sc_clear = 0; c1_sc_clear = 0;

        // 6. Mid-transaction async reset from EVERY non-IDLE FSM state
        // 6a. ST_SNOOP_WAIT -> ST_IDLE
        @(negedge clk); c0_req_valid = 1; c0_req_cmd = CMD_READ_SHARED; c0_req_addr = 27'h1;
        @(posedge clk); @(negedge clk); c0_req_valid = 0;
        @(posedge clk); // in ST_SNOOP_WAIT
        scu_rst_n = 0; @(posedge clk); scu_rst_n = 1; @(posedge clk);

        // 6b. ST_L2_WB_REQ -> ST_IDLE
        @(negedge clk); c0_req_valid = 1; c0_req_cmd = CMD_WRITE_BACK; l2_req_ready = 0;
        @(posedge clk); @(negedge clk); c0_req_valid = 0;
        @(posedge clk); // in ST_L2_WB_REQ
        scu_rst_n = 0; @(posedge clk); scu_rst_n = 1; l2_req_ready = 1; @(posedge clk);

        // 6c. ST_L2_WB_WAIT -> ST_IDLE
        @(negedge clk); c0_req_valid = 1; c0_req_cmd = CMD_WRITE_BACK; l2_req_ready = 1; l2_resp_valid = 0;
        @(posedge clk); @(negedge clk); c0_req_valid = 0;
        @(posedge clk); @(posedge clk); // in ST_L2_WB_WAIT
        scu_rst_n = 0; @(posedge clk); scu_rst_n = 1; @(posedge clk);

        // 6d. ST_L2_RD_REQ -> ST_IDLE
        @(negedge clk); c0_req_valid = 1; c0_req_cmd = CMD_READ_SHARED; l2_req_ready = 0;
        @(posedge clk); @(negedge clk); c0_req_valid = 0;
        c1_snp_resp_valid = 1; c1_snp_resp_hit = 0; c1_snp_resp_dirty = 0;
        @(posedge clk); @(negedge clk); c1_snp_resp_valid = 0;
        @(posedge clk); // in ST_L2_RD_REQ
        scu_rst_n = 0; @(posedge clk); scu_rst_n = 1; l2_req_ready = 1; @(posedge clk);

        // 6e. ST_L2_RD_WAIT -> ST_IDLE
        @(negedge clk); c0_req_valid = 1; c0_req_cmd = CMD_READ_SHARED; l2_req_ready = 1; l2_resp_valid = 0;
        @(posedge clk); @(negedge clk); c0_req_valid = 0;
        c1_snp_resp_valid = 1; c1_snp_resp_hit = 0; c1_snp_resp_dirty = 0;
        @(posedge clk); @(negedge clk); c1_snp_resp_valid = 0;
        @(posedge clk); @(posedge clk); // in ST_L2_RD_WAIT
        scu_rst_n = 0; @(posedge clk); scu_rst_n = 1; @(posedge clk);

        // =====================================================================
        // PART 2: scu_axi_bridge full read/write/stall/toggle/reset closure
        // =====================================================================
        br_reset();

        br_read (27'h0000000, p0, 0, 4'h0, 2'b00);
        br_read (27'h7FFFFFF, p1, 1, 4'hF, 2'b11);
        br_read (27'h5555555, p2, 1, 4'hA, 2'b10);
        br_read (27'h2AAAAAA, p3, 0, 4'h5, 2'b01);

        br_write(27'h0000000, p0, 0, 4'h0, 2'b00);
        br_write(27'h7FFFFFF, p1, 1, 4'hF, 2'b11);
        br_write(27'h5555555, p2, 1, 4'hA, 2'b10);
        br_write(27'h2AAAAAA, p3, 0, 4'h5, 2'b01);

        // Mid-transaction async reset from ST_RD_AR, ST_RD_R, ST_WR_AW, ST_WR_W, ST_WR_B
        // ST_RD_AR -> ST_IDLE
        @(negedge clk); br_req_valid = 1; br_req_we = 0; arready = 0;
        @(posedge clk); @(negedge clk); br_req_valid = 0;
        @(posedge clk);
        br_rst_n = 0; @(posedge clk); br_rst_n = 1; @(posedge clk);

        // ST_RD_R -> ST_IDLE
        @(negedge clk); br_req_valid = 1; br_req_we = 0; arready = 1; rvalid = 0;
        @(posedge clk); @(negedge clk); br_req_valid = 0;
        @(posedge clk); @(posedge clk);
        br_rst_n = 0; @(posedge clk); br_rst_n = 1; @(posedge clk);

        // ST_WR_AW -> ST_IDLE
        @(negedge clk); br_req_valid = 1; br_req_we = 1; awready = 0;
        @(posedge clk); @(negedge clk); br_req_valid = 0;
        @(posedge clk);
        br_rst_n = 0; @(posedge clk); br_rst_n = 1; @(posedge clk);

        // ST_WR_W -> ST_IDLE
        @(negedge clk); br_req_valid = 1; br_req_we = 1; awready = 1; wready = 0;
        @(posedge clk); @(negedge clk); br_req_valid = 0;
        @(posedge clk); @(posedge clk);
        br_rst_n = 0; @(posedge clk); br_rst_n = 1; @(posedge clk);

        // ST_WR_B -> ST_IDLE
        @(negedge clk); br_req_valid = 1; br_req_we = 1; awready = 1; wready = 1; bvalid = 0;
        @(posedge clk); @(negedge clk); br_req_valid = 0;
        repeat (10) @(posedge clk);
        br_rst_n = 0; @(posedge clk); br_rst_n = 1; @(posedge clk);

        $display("SCU_COV_CLOSURE_PASS");
        $finish;
    end
endmodule
