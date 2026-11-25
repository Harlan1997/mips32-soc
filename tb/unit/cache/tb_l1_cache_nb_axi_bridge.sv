`timescale 1ns/1ps

module tb_l1_cache_nb_axi_bridge;
    reg clk = 0, rst_n = 0;
    reg line_req_valid = 0, line_req_we = 0;
    reg [31:0] line_req_addr = 0;
    reg [255:0] line_req_wdata = 0;
    reg force_uncached_read = 0;
    wire line_req_ready;
    wire line_rsp_valid, line_rsp_error;
    wire [31:0] line_rsp_addr;
    wire [255:0] line_rsp_data;

    wire [3:0] awid, arid, bid;
    wire [31:0] awaddr, araddr;
    wire [7:0] awlen, arlen;
    wire [2:0] awsize, arsize;
    wire [1:0] awburst, awlock, bresp;
    wire [1:0] arburst, arlock;
    wire [3:0] awcache, arcache;
    wire [2:0] awprot, arprot;
    wire awvalid, wvalid, wlast, bready, arvalid, rready;
    wire [31:0] wdata, rdata;
    wire [3:0] wstrb;
    reg awready = 0, wready = 0, bvalid = 0;
    reg arready = 1, rvalid = 0, rlast = 0;
    reg [3:0] rid = 0;
    reg [1:0] rresp = 2'b00;
    reg [31:0] rdata_q = 0;
    integer errors = 0;
    integer ar_count = 0;
    reg [3:0] seen_id0 = 0, seen_id1 = 0;
    reg seen0 = 0, seen1 = 0;
    reg seen_uncached = 0;

    assign rdata = rdata_q;
    assign bid = 4'd0;
    assign bresp = 2'b00;
    always #5 clk = ~clk;

    l1_cache_nb_axi_bridge dut (.*);

    always @(posedge clk) begin
        if (arvalid && arready) begin
            ar_count <= ar_count + 1;
            if (arcache == 4'b0000) seen_uncached <= 1'b1;
            if (arid == 4'd0) begin seen0 <= 1'b1; seen_id0 <= arid; end
            if (arid == 4'd1) begin seen1 <= 1'b1; seen_id1 <= arid; end
        end
    end

    task issue_read(input [31:0] addr);
        integer cycles;
        begin
            @(negedge clk);
            line_req_addr = addr; line_req_we = 1'b0; line_req_valid = 1'b1;
            cycles = 0;
            while (!line_req_ready && cycles < 20) begin @(negedge clk); cycles = cycles + 1; end
            if (!line_req_ready) begin
                $display("FAIL request timeout addr=%h", addr); errors = errors + 1;
            end
            @(negedge clk); line_req_valid = 1'b0;
        end
    endtask

    task send_burst(input [3:0] id, input [31:0] first_word,
                    input [1:0] resp_code);
        integer beat;
        begin
            for (beat = 0; beat < 8; beat = beat + 1) begin
                @(negedge clk);
                rid = id; rresp = resp_code; rlast = (beat == 7);
                rdata_q = (beat == 0) ? first_word : 32'd0;
                rvalid = 1'b1;
                // The bridge consumes one beat on the next rising edge.  On
                // the final beat rready drops immediately after that edge as
                // the slot is retired, so do not poll it at the following
                // falling edge.
                @(posedge clk);
                if (!rready) begin
                    $display("FAIL R timeout id=%0d beat=%0d", id, beat);
                    errors = errors + 1;
                end
                @(negedge clk); rvalid = 1'b0; rlast = 1'b0;
            end
        end
    endtask

    task check_response(input [31:0] expected_addr,
                        input [31:0] expected_word,
                        input expected_error);
        begin
            #1;
            if (!line_rsp_valid || line_rsp_addr != expected_addr ||
                line_rsp_data[31:0] != expected_word ||
                line_rsp_error != expected_error) begin
                $display("FAIL response valid=%b addr=%h data=%h err=%b expected addr=%h data=%h err=%b",
                         line_rsp_valid, line_rsp_addr, line_rsp_data[31:0],
                         line_rsp_error, expected_addr, expected_word, expected_error);
                errors = errors + 1;
            end
            @(negedge clk);
        end
    endtask

    initial begin
        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        // A maintenance-triggered refill can be marked uncached so a stale
        // lower-level read-cache line is bypassed.
        force_uncached_read = 1'b1;
        issue_read(32'h00000300);
        force_uncached_read = 1'b0;
        @(posedge clk); #1;
        if (!seen_uncached) begin
            $display("FAIL uncached refill attribute was not observed");
            errors = errors + 1;
        end
        send_burst(4'd0, 32'h00000300, 2'b00);
        check_response(32'h00000300, 32'h00000300, 1'b0);

        // Two independent reads must be accepted before either response.
        issue_read(32'h00000040);
        issue_read(32'h00000100);
        repeat (2) @(posedge clk);
        #1;
        if (ar_count != 3 || !seen0 || !seen1 || seen_id0 != 0 || seen_id1 != 1) begin
            $display("FAIL AR issue count=%0d seen0=%b seen1=%b ids=%h/%h",
                     ar_count, seen0, seen1, seen_id0, seen_id1);
            errors = errors + 1;
        end

        // Return ID 1 first, with an error, then ID 0 without an error.
        send_burst(4'd1, 32'h11110001, 2'b10);
        check_response(32'h00000100, 32'h11110001, 1'b1);
        send_burst(4'd0, 32'h00000040, 2'b00);
        check_response(32'h00000040, 32'h00000040, 1'b0);

        // Reset must remove both read slots and suppress further responses.
        issue_read(32'h00000200);
        @(negedge clk); rst_n = 1'b0;
        repeat (2) @(posedge clk);
        #1;
        if (arvalid || line_rsp_valid || dut.rd_active[0] || dut.rd_active[1]) begin
            $display("FAIL reset did not flush bridge arvalid=%b rsp=%b active=%b/%b",
                     arvalid, line_rsp_valid, dut.rd_active[0], dut.rd_active[1]);
            errors = errors + 1;
        end
        rst_n = 1'b1;

        // Multi-beat read with error on beat 0 followed by OKAY beats (covers L141/147 [1 0])
        issue_read(32'h00000400);
        begin : err_b0
            integer beat;
            for (beat = 0; beat < 8; beat = beat + 1) begin
                @(negedge clk);
                rid = 4'd0; rresp = (beat == 0) ? 2'b10 : 2'b00; rlast = (beat == 7);
                rdata_q = 32'h4444_0000 + beat; rvalid = 1'b1;
                @(posedge clk);
                @(negedge clk); rvalid = 1'b0; rlast = 1'b0; rresp = 2'b00;
            end
        end
        check_response(32'h00000400, 32'h44440000, 1'b1);

        // Write transaction with AW/W/B wait-state backpressure (L156, L157, L161)
        begin : wr_bp
            integer beat, cyc;
            @(negedge clk);
            line_req_addr = 32'h00000500; line_req_we = 1'b1;
            line_req_wdata = {8{32'hA5A5_5A5A}}; line_req_valid = 1'b1;
            cyc = 0; while (!line_req_ready && cyc < 20) begin @(negedge clk); cyc = cyc + 1; end
            @(negedge clk); line_req_valid = 1'b0; line_req_we = 1'b0;
            repeat(2) @(posedge clk);
            @(negedge clk); awready = 1'b1; @(posedge clk); @(negedge clk); awready = 1'b0;
            repeat(2) @(posedge clk);
            @(negedge clk); wready = 1'b1;
            for (beat = 0; beat < 8; beat = beat + 1) @(posedge clk);
            @(negedge clk); wready = 1'b0;
            repeat(2) @(posedge clk);
            @(negedge clk); bvalid = 1'b1; @(posedge clk); @(negedge clk); bvalid = 1'b0;

            // Campaign 5 additions: idle handshakes, bvalid while !bready, full read slots + write conflict,
            // beat==7 && !rlast, force_uncached_read, and reset during active write FSM states.
            repeat(2) @(posedge clk);
            // Idle ready/bvalid pulses while bridge is idle (C[156], C[157], C[161])
            @(negedge clk);
            awready = 1'b1; wready = 1'b1; arready = 1'b1; bvalid = 1'b1;
            @(posedge clk);
            @(negedge clk);
            awready = 1'b0; wready = 1'b0; arready = 1'b0; bvalid = 1'b0;

            // Issue 2 concurrent reads: slot 0 uncached (stalled AR first for C[86]), slot 1 normal
            @(negedge clk);
            line_req_valid = 1'b1; line_req_we = 1'b0; force_uncached_read = 1'b1; line_req_addr = 32'h0000_0400;
            @(posedge clk);
            @(negedge clk);
            force_uncached_read = 1'b0; arready = 1'b1; // ar_sel=0 accepted with uncached=1
            line_req_addr = 32'h0000_0500;
            @(posedge clk);
            // Both slots now active (free_rd==-1): hold line_req_valid=1, line_req_we=1 (C[64] free_rd=-1 -> '0 0')
            @(negedge clk);
            arready = 1'b1;
            line_req_valid = 1'b1; line_req_we = 1'b1; line_req_addr = 32'h0000_0600;
            @(posedge clk);
            @(negedge clk);
            line_req_valid = 1'b0; line_req_we = 1'b0; arready = 1'b0;

            // Drain slot 0 with 8 beats where beat==7 has rlast=0 (C[142] '0 1')
            for (beat = 0; beat < 8; beat = beat + 1) begin
                @(negedge clk);
                rvalid = 1'b1; rid = 4'd0; rresp = 2'b00; rdata_q = 32'hA000_0000 + beat;
                rlast = 1'b0; // deliberately 0 even on beat 7!
                @(posedge clk);
            end
            @(negedge clk); rvalid = 1'b0;

            // Now rd_active[0]==0, rd_active[1]==1: assert write request (C[64] '1 1 1 0')
            line_req_valid = 1'b1; line_req_we = 1'b1; line_req_addr = 32'h0000_0600;
            @(posedge clk);
            @(negedge clk); line_req_valid = 1'b0; line_req_we = 1'b0;

            // Drain slot 1 cleanly
            for (beat = 0; beat < 8; beat = beat + 1) begin
                @(negedge clk);
                rvalid = 1'b1; rid = 4'd1; rresp = 2'b00; rdata_q = 32'hB000_0000 + beat;
                rlast = (beat == 7);
                @(posedge clk);
            end
            @(negedge clk); rvalid = 1'b0; rlast = 1'b0;

            // Issue another single read into slot 0? Use write first, then request slot 0 read + hold, complete write etc.
            // First check rd_active[0]=1, rd_active[1]=0 while attempting write (C[64] '1 1 0 1')
            @(negedge clk);
            line_req_valid = 1'b1; line_req_we = 1'b0; line_req_addr = 32'h0000_0700; arready = 1'b1;
            @(posedge clk);
            @(negedge clk);
            line_req_valid = 1'b1; line_req_we = 1'b1; line_req_addr = 32'h0000_0800; arready = 1'b0;
            @(posedge clk);
            @(negedge clk); line_req_valid = 1'b0; line_req_we = 1'b0;
            // Drain slot 0 read
            for (beat = 0; beat < 8; beat = beat + 1) begin
                @(negedge clk);
                rvalid = 1'b1; rid = 4'd0; rresp = 2'b00; rdata_q = 32'hC000_0000 + beat;
                rlast = (beat == 7);
                @(posedge clk);
            end
            @(negedge clk); rvalid = 1'b0; rlast = 1'b0;

            // Start a write while holding awready=0 -> wr_active=1 -> assert another write (C[64] '0 1 1 1')
            @(negedge clk);
            line_req_valid = 1'b1; line_req_we = 1'b1; line_req_addr = 32'h0000_0900; line_req_wdata = {8{32'h5A5A_A5A5}};
            awready = 1'b0; wready = 1'b0; bvalid = 1'b0;
            @(posedge clk);
            @(negedge clk); // Now in ST_AW with wr_active=1
            line_req_valid = 1'b1; line_req_we = 1'b1;
            @(posedge clk);
            // Reset while in ST_W after accepting AW, then reset while in ST_B after W
            @(negedge clk); line_req_valid = 1'b0; line_req_we = 1'b0; awready = 1'b1;
            @(posedge clk); // ST_AW -> ST_W
            @(negedge clk); awready = 1'b0; wready = 1'b0;
            @(posedge clk); // hold ST_W
            @(negedge clk); rst_n = 1'b0; @(posedge clk);
            @(negedge clk); rst_n = 1'b1; @(posedge clk);

            // Second write through ST_W -> ST_B -> reset during ST_B
            @(negedge clk);
            line_req_valid = 1'b1; line_req_we = 1'b1; line_req_addr = 32'h0000_0A00; awready = 1'b1;
            @(posedge clk);
            @(negedge clk); line_req_valid = 1'b0; line_req_we = 1'b0; awready = 1'b0;
            @(posedge clk); // ST_AW -> ST_W
            @(negedge clk); wready = 1'b1;
            for (beat = 0; beat < 8; beat = beat + 1) @(posedge clk);
            @(negedge clk); wready = 1'b0; bvalid = 1'b0;
            @(posedge clk); // stay ST_B
            @(negedge clk); rst_n = 1'b0; @(posedge clk);
            @(negedge clk); rst_n = 1'b1; @(posedge clk);
        end

        if (errors == 0)
            $display("REGRESSION_TEST_SUCCESS l1nb_axi_bridge slots=2 ooo=1 reset=1");
        else
            $display("REGRESSION_TEST_FAILED l1nb_axi_bridge errors=%0d", errors);
        $finish;
    end
endmodule
