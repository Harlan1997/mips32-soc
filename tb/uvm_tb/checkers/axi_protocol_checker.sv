`ifndef AXI_PROTOCOL_CHECKER_SV
`define AXI_PROTOCOL_CHECKER_SV

module axi_protocol_checker #(
    parameter string CHECKER_NAME = "axi",
    parameter bit    REQUIRE_SINGLE_OUTSTANDING = 1'b1,
    parameter bit    REQUIRE_W_AFTER_AW = 1'b1,
    parameter bit    CHECK_BURST_SPEC = 1'b1,
    parameter bit    CHECK_EXOKAY = 1'b1,
    parameter int unsigned MAX_OUTSTANDING = 0,
    parameter bit    SILENT_ERROR_COUNT = 1'b0,
    parameter int unsigned DATA_WIDTH = 32
) (
    input  logic        clk,
    input  logic        rst_n,

    input  logic [3:0]  awid,
    input  logic [31:0] awaddr,
    input  logic [7:0]  awlen,
    input  logic [2:0]  awsize,
    input  logic [1:0]  awburst,
    input  logic [1:0]  awlock,
    input  logic [3:0]  awcache,
    input  logic [2:0]  awprot,
    input  logic        awvalid,
    input  logic        awready,

    input  logic [DATA_WIDTH-1:0]     wdata,
    input  logic [(DATA_WIDTH/8)-1:0] wstrb,
    input  logic        wlast,
    input  logic        wvalid,
    input  logic        wready,

    input  logic [3:0]  bid,
    input  logic [1:0]  bresp,
    input  logic        bvalid,
    input  logic        bready,

    input  logic [3:0]  arid,
    input  logic [31:0] araddr,
    input  logic [7:0]  arlen,
    input  logic [2:0]  arsize,
    input  logic [1:0]  arburst,
    input  logic [1:0]  arlock,
    input  logic [3:0]  arcache,
    input  logic [2:0]  arprot,
    input  logic        arvalid,
    input  logic        arready,

    input  logic [3:0]            rid,
    input  logic [DATA_WIDTH-1:0] rdata,
    input  logic [1:0]  rresp,
    input  logic        rlast,
    input  logic        rvalid,
    input  logic        rready
);

    logic        aw_hold_q;
    logic [57:0] aw_payload_q;
    logic        w_hold_q;
    logic [36:0] w_payload_q;
    logic        b_hold_q;
    logic [5:0]  b_payload_q;
    logic        ar_hold_q;
    logic [57:0] ar_payload_q;
    logic        r_hold_q;
    logic [38:0] r_payload_q;

    int unsigned err_count;

    task automatic report_err(string msg);
        err_count++;
        if (!SILENT_ERROR_COUNT) begin
            $error("[%0t] %s: %s", $time, CHECKER_NAME, msg);
        end
    endtask

    typedef struct {
        logic [3:0] id;
        logic [8:0] expected_beats;
        logic [8:0] seen_beats;
        logic       is_excl;
    } write_req_s;

    typedef struct {
        logic [8:0] expected_beats;
        logic [8:0] seen_beats;
        logic       is_excl;
    } read_req_s;

    write_req_s write_data_q[$];
    logic       write_resp_excl_q[16][$];
    read_req_s  read_q[16][$];

    wire         aw_fire = awvalid && awready;
    wire         w_fire  = wvalid  && wready;
    wire         b_fire  = bvalid  && bready;
    wire         ar_fire = arvalid && arready;
    wire         r_fire  = rvalid  && rready;

    wire [57:0] aw_payload = {awid, awaddr, awlen, awsize, awburst, awlock, awcache, awprot};
    wire [36:0] w_payload  = {wdata, wstrb, wlast};
    wire [5:0]  b_payload  = {bid, bresp};
    wire [57:0] ar_payload = {arid, araddr, arlen, arsize, arburst, arlock, arcache, arprot};
    wire [38:0] r_payload  = {rid, rdata, rresp, rlast};

    function int unsigned write_outstanding_count();
        int unsigned count;

        count = write_data_q.size();
        for (int i = 0; i < 16; i++) begin
            count += write_resp_excl_q[i].size();
        end
        return count;
    endfunction

    function int unsigned read_outstanding_count();
        int unsigned count;

        count = 0;
        for (int i = 0; i < 16; i++) begin
            count += read_q[i].size();
        end
        return count;
    endfunction

    always @(posedge clk or negedge rst_n) begin
        automatic write_req_s write_req;
        automatic read_req_s  read_req;
        automatic logic [3:0] resp_id;
        automatic logic       resp_excl;
        automatic logic [8:0] next_write_beat;
        automatic logic [8:0] next_read_beat;

        if (!rst_n) begin
            err_count            = 0;
            aw_hold_q           <= 1'b0;
            aw_payload_q        <= '0;
            w_hold_q            <= 1'b0;
            w_payload_q         <= '0;
            b_hold_q            <= 1'b0;
            b_payload_q         <= '0;
            ar_hold_q           <= 1'b0;
            ar_payload_q        <= '0;
            r_hold_q            <= 1'b0;
            r_payload_q         <= '0;
            write_data_q.delete();
            for (int i = 0; i < 16; i++) begin
                write_resp_excl_q[i].delete();
                read_q[i].delete();
            end
        end else begin
            if (aw_hold_q) begin
                if (!awvalid) begin
                    report_err("AWVALID deasserted before AWREADY");
                end
                if (aw_payload !== aw_payload_q) begin
                    report_err("AW payload changed while AWVALID waited for AWREADY");
                end
            end
            if (w_hold_q) begin
                if (!wvalid) begin
                    report_err("WVALID deasserted before WREADY");
                end
                if (w_payload !== w_payload_q) begin
                    report_err("W payload changed while WVALID waited for WREADY");
                end
            end
            if (b_hold_q) begin
                if (!bvalid) begin
                    report_err("BVALID deasserted before BREADY");
                end
                if (b_payload !== b_payload_q) begin
                    report_err("B payload changed while BVALID waited for BREADY");
                end
            end
            if (ar_hold_q) begin
                if (!arvalid) begin
                    report_err($sformatf("ARVALID deasserted before ARREADY; held={id=%h addr=%h len=%h size=%h burst=%h lock=%h cache=%h prot=%h}",
                               ar_payload_q[57:54], ar_payload_q[53:22],
                               ar_payload_q[21:14], ar_payload_q[13:11], ar_payload_q[10:9],
                               ar_payload_q[8:7], ar_payload_q[6:3], ar_payload_q[2:0]));
                end
                if (ar_payload !== ar_payload_q) begin
                    report_err($sformatf("AR payload changed while ARVALID waited for ARREADY; held={id=%h addr=%h} current={id=%h addr=%h}",
                               ar_payload_q[57:54], ar_payload_q[53:22], arid, araddr));
                end
            end
            if (r_hold_q) begin
                if (!rvalid) begin
                    report_err("RVALID deasserted before RREADY");
                end
                if (r_payload !== r_payload_q) begin
                    report_err("R payload changed while RVALID waited for RREADY");
                end
            end

            if (aw_fire) begin
                if (CHECK_BURST_SPEC) begin
                    if (awburst == 2'b11) begin
                        report_err("reserved AWBURST=2'b11");
                    end
                    if ((32'd1 << awsize) > (DATA_WIDTH / 8)) begin
                        report_err($sformatf("AWSIZE=%0d exceeds %0d-bit bus width", awsize, DATA_WIDTH));
                    end
                    if (awburst == 2'b10) begin
                        if (!(awlen inside {8'd1, 8'd3, 8'd7, 8'd15})) begin
                            report_err($sformatf("illegal WRAP AWLEN=%0d", awlen));
                        end
                        if ((awaddr & ((32'd1 << awsize) - 32'd1)) != 32'd0) begin
                            report_err($sformatf("unaligned WRAP AWADDR=%h AWSIZE=%0d", awaddr, awsize));
                        end
                    end
                    if (awburst == 2'b01) begin
                        if (({20'd0, awaddr[11:0]} + (({23'd0, awlen} + 32'd1) << awsize)) > 32'd4096) begin
                            report_err($sformatf("AW INCR burst crosses 4KB boundary addr=%h len=%0d size=%0d",
                                       awaddr, awlen, awsize));
                        end
                    end
                end
                if (REQUIRE_SINGLE_OUTSTANDING &&
                    (write_outstanding_count() != 0) &&
                    !(b_fire && (write_resp_excl_q[bid].size() != 0))) begin
                    report_err("AW accepted while another write transaction is outstanding");
                end
                if (!REQUIRE_SINGLE_OUTSTANDING && (MAX_OUTSTANDING > 0) &&
                    (write_outstanding_count() >= MAX_OUTSTANDING) &&
                    !(b_fire && (write_resp_excl_q[bid].size() != 0))) begin
                    report_err($sformatf("AW outstanding exceeded MAX_OUTSTANDING=%0d", MAX_OUTSTANDING));
                end
                write_req.id             = awid;
                write_req.expected_beats = {1'b0, awlen} + 9'd1;
                write_req.seen_beats     = '0;
                write_req.is_excl        = awlock[0];
                write_data_q.push_back(write_req);
            end

            if (w_fire) begin
                if (REQUIRE_W_AFTER_AW && (write_data_q.size() == 0)) begin
                    report_err("W beat accepted before an AW transaction");
                end else if (write_data_q.size() != 0) begin
                    write_req = write_data_q[0];
                    next_write_beat = write_req.seen_beats + 9'd1;

                    if (wlast !== (next_write_beat == write_req.expected_beats)) begin
                        report_err($sformatf("WLAST mismatch beat=%0d expected_beats=%0d wlast=%0b",
                                   next_write_beat, write_req.expected_beats, wlast));
                    end

                    write_req.seen_beats = next_write_beat;
                    if (next_write_beat == write_req.expected_beats) begin
                        void'(write_data_q.pop_front());
                        write_resp_excl_q[write_req.id].push_back(write_req.is_excl);
                    end else begin
                        write_data_q[0] = write_req;
                    end
                end
            end

            if (bvalid) begin
                if (write_resp_excl_q[bid].size() == 0) begin
                    report_err($sformatf("BVALID asserted with no completed write data for BID=%0d", bid));
                end
            end

            if (b_fire) begin
                resp_id = bid;
                if (write_resp_excl_q[resp_id].size() != 0) begin
                    resp_excl = write_resp_excl_q[resp_id].pop_front();
                    if (CHECK_EXOKAY && (bresp == 2'b01) && !resp_excl) begin
                        report_err($sformatf("EXOKAY BRESP returned for non-exclusive write BID=%0d", resp_id));
                    end
                end
            end

            if (ar_fire) begin
                if (CHECK_BURST_SPEC) begin
                    if (arburst == 2'b11) begin
                        report_err("reserved ARBURST=2'b11");
                    end
                    if ((32'd1 << arsize) > (DATA_WIDTH / 8)) begin
                        report_err($sformatf("ARSIZE=%0d exceeds %0d-bit bus width", arsize, DATA_WIDTH));
                    end
                    if (arburst == 2'b10) begin
                        if (!(arlen inside {8'd1, 8'd3, 8'd7, 8'd15})) begin
                            report_err($sformatf("illegal WRAP ARLEN=%0d", arlen));
                        end
                        if ((araddr & ((32'd1 << arsize) - 32'd1)) != 32'd0) begin
                            report_err($sformatf("unaligned WRAP ARADDR=%h ARSIZE=%0d", araddr, arsize));
                        end
                    end
                    if (arburst == 2'b01) begin
                        if (({20'd0, araddr[11:0]} + (({23'd0, arlen} + 32'd1) << arsize)) > 32'd4096) begin
                            report_err($sformatf("AR INCR burst crosses 4KB boundary addr=%h len=%0d size=%0d",
                                       araddr, arlen, arsize));
                        end
                    end
                end
                if (REQUIRE_SINGLE_OUTSTANDING &&
                    (read_outstanding_count() != 0) &&
                    !(r_fire && rlast && (read_q[rid].size() != 0))) begin
                    report_err("AR accepted while another read transaction is outstanding");
                end
                if (!REQUIRE_SINGLE_OUTSTANDING && (MAX_OUTSTANDING > 0) &&
                    (read_outstanding_count() >= MAX_OUTSTANDING) &&
                    !(r_fire && rlast && (read_q[rid].size() != 0))) begin
                    report_err($sformatf("AR outstanding exceeded MAX_OUTSTANDING=%0d", MAX_OUTSTANDING));
                end
                read_req.expected_beats = {1'b0, arlen} + 9'd1;
                read_req.seen_beats     = '0;
                read_req.is_excl        = arlock[0];
                read_q[arid].push_back(read_req);
            end

            if (rvalid) begin
                if (read_q[rid].size() == 0) begin
                    report_err($sformatf("RVALID asserted with no read transaction outstanding for RID=%0d", rid));
                end else if (r_fire) begin
                    read_req = read_q[rid][0];
                    next_read_beat = read_req.seen_beats + 9'd1;

                    if (CHECK_EXOKAY && (rresp == 2'b01) && !read_req.is_excl) begin
                        report_err($sformatf("EXOKAY RRESP returned for non-exclusive read RID=%0d", rid));
                    end

                    if (rlast !== (next_read_beat == read_req.expected_beats)) begin
                        report_err($sformatf("RLAST mismatch beat=%0d expected_beats=%0d rlast=%0b",
                                   next_read_beat, read_req.expected_beats, rlast));
                    end

                    read_req.seen_beats = next_read_beat;
                    if (next_read_beat == read_req.expected_beats) begin
                        void'(read_q[rid].pop_front());
                    end else begin
                        read_q[rid][0] = read_req;
                    end
                end
            end

            aw_hold_q    <= awvalid && !awready;
            aw_payload_q <= aw_payload;
            w_hold_q     <= wvalid && !wready;
            w_payload_q  <= w_payload;
            b_hold_q     <= bvalid && !bready;
            b_payload_q  <= b_payload;
            ar_hold_q    <= arvalid && !arready;
            ar_payload_q <= ar_payload;
            r_hold_q     <= rvalid && !rready;
            r_payload_q  <= r_payload;
        end
    end

endmodule

`endif
