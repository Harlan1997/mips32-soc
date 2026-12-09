`timescale 1ns/1ps

// =============================================================================
// File Name: tb_jtag_cdc_sweep.sv
// Description:
//   Dynamic CDC verification testbench for soc_debug_subsystem (jtag_debug_top
//   + tck-domain reset_sync + bidirectional toggle-handshake & DMUX CDC).
//   Supports runtime plusargs for frequency ratio, initial phase offset, and
//   variable AXI slave latency:
//     +CLK_HALF_PS=<int>   (default 5000  -> 10 ns / 100 MHz)
//     +TCK_HALF_PS=<int>   (default 50000 -> 100 ns / 10 MHz)
//     +TCK_PHASE_PS=<int>  (default 0)
//     +AXI_MAX_LAT=<int>   (default 8)
//     +SEED=<int>          (default 1)
//     +NUM_TXNS=<int>      (default 16)
// =============================================================================

module tb_jtag_cdc_sweep;

    // Timing configuration (in ps via real ns delays under timescale 1ns/1ps)
    integer clk_half_ps  = 5000;
    integer tck_half_ps  = 50000;
    integer tck_phase_ps = 0;
    integer axi_max_lat  = 8;
    integer seed         = 1;
    integer num_txns     = 16;

    reg clk    = 1'b0;
    reg rst_n  = 1'b0;
    reg tck    = 1'b0;
    reg trst_n = 1'b0;
    reg tms    = 1'b1;
    reg tdi    = 1'b0;
    wire tdo;

    // AXI4 Master signals from DUT
    wire [3:0]  m_awid;
    wire [31:0] m_awaddr;
    wire [7:0]  m_awlen;
    wire [2:0]  m_awsize;
    wire [1:0]  m_awburst;
    wire [1:0]  m_awlock;
    wire [3:0]  m_awcache;
    wire [2:0]  m_awprot;
    wire        m_awvalid;
    reg         m_awready = 1'b0;

    wire [31:0] m_wdata;
    wire [3:0]  m_wstrb;
    wire        m_wlast;
    wire        m_wvalid;
    reg         m_wready  = 1'b0;

    reg  [3:0]  m_bid     = 4'd0;
    reg  [1:0]  m_bresp   = 2'b00;
    reg         m_bvalid  = 1'b0;
    wire        m_bready;

    wire [3:0]  m_arid;
    wire [31:0] m_araddr;
    wire [7:0]  m_arlen;
    wire [2:0]  m_arsize;
    wire [1:0]  m_arburst;
    wire [1:0]  m_arlock;
    wire [3:0]  m_arcache;
    wire [2:0]  m_arprot;
    wire        m_arvalid;
    reg         m_arready = 1'b0;

    reg  [3:0]  m_rid     = 4'd0;
    reg  [31:0] m_rdata   = 32'd0;
    reg  [1:0]  m_rresp   = 2'b00;
    reg         m_rlast   = 1'b0;
    reg         m_rvalid  = 1'b0;
    wire        m_rready;

    soc_debug_subsystem dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .scan_mode (1'b0),
        .efuse_jtag_lock (1'b0),
        .tck       (tck),
        .trst_n    (trst_n),
        .tms       (tms),
        .tdi       (tdi),
        .tdo       (tdo),

        .m_awid    (m_awid),
        .m_awaddr  (m_awaddr),
        .m_awlen   (m_awlen),
        .m_awsize  (m_awsize),
        .m_awburst (m_awburst),
        .m_awlock  (m_awlock),
        .m_awcache (m_awcache),
        .m_awprot  (m_awprot),
        .m_awvalid (m_awvalid),
        .m_awready (m_awready),

        .m_wdata   (m_wdata),
        .m_wstrb   (m_wstrb),
        .m_wlast   (m_wlast),
        .m_wvalid  (m_wvalid),
        .m_wready  (m_wready),

        .m_bid     (m_bid),
        .m_bresp   (m_bresp),
        .m_bvalid  (m_bvalid),
        .m_bready  (m_bready),

        .m_arid    (m_arid),
        .m_araddr  (m_araddr),
        .m_arlen   (m_arlen),
        .m_arsize  (m_arsize),
        .m_arburst (m_arburst),
        .m_arlock  (m_arlock),
        .m_arcache (m_arcache),
        .m_arprot  (m_arprot),
        .m_arvalid (m_arvalid),
        .m_arready (m_arready),

        .m_rid     (m_rid),
        .m_rdata   (m_rdata),
        .m_rresp   (m_rresp),
        .m_rlast   (m_rlast),
        .m_rvalid  (m_rvalid),
        .m_rready  (m_rready)
    );

    // -------------------------------------------------------------------------
    // Asynchronous Clock Generators
    // -------------------------------------------------------------------------
    initial begin
        void'($value$plusargs("CLK_HALF_PS=%d",  clk_half_ps));
        void'($value$plusargs("TCK_HALF_PS=%d",  tck_half_ps));
        void'($value$plusargs("TCK_PHASE_PS=%d", tck_phase_ps));
        void'($value$plusargs("AXI_MAX_LAT=%d",  axi_max_lat));
        void'($value$plusargs("SEED=%d",         seed));
        void'($value$plusargs("NUM_TXNS=%d",     num_txns));

        fork
            forever begin
                #(clk_half_ps * 0.001);
                clk = ~clk;
            end
            begin
                if (tck_phase_ps > 0)
                    #(tck_phase_ps * 0.001);
                forever begin
                    #(tck_half_ps * 0.001);
                    tck = ~tck;
                end
            end
        join
    end

    // -------------------------------------------------------------------------
    // Variable-Latency AXI4 Slave Memory Responder (64 words @ 0x1000_0000)
    // -------------------------------------------------------------------------
    localparam integer MEM_WORDS = 64;
    reg [31:0] slave_mem [0:MEM_WORDS-1];
    integer    axi_wr_count = 0;
    integer    axi_rd_count = 0;
    integer    err_count    = 0;

    reg        wr_seen_aw, wr_seen_w;
    reg [31:0] wr_addr_lat, wr_data_lat;
    reg [3:0]  wr_id_lat;
    integer    wr_delay;

    reg        rd_pending;
    reg [31:0] rd_addr_lat;
    reg [3:0]  rd_id_lat;
    integer    rd_delay;

    integer    rng_state;
    function automatic integer next_rand(input integer max_val);
        begin
            rng_state = rng_state * 1103515245 + 12345;
            if (max_val <= 0)
                next_rand = 0;
            else
                next_rand = ((rng_state >> 16) & 32'h7fff) % (max_val + 1);
        end
    endfunction

    // AXI Write Channel with randomized ready/response latency
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_awready   <= 1'b0;
            m_wready    <= 1'b0;
            m_bvalid    <= 1'b0;
            m_bid       <= 4'd0;
            m_bresp     <= 2'b00;
            wr_seen_aw  <= 1'b0;
            wr_seen_w   <= 1'b0;
            wr_addr_lat <= 32'd0;
            wr_data_lat <= 32'd0;
            wr_id_lat   <= 4'd0;
            wr_delay    <= 0;
        end else begin
            // Randomize AWREADY / WREADY when idle
            if (!wr_seen_aw && !m_bvalid)
                m_awready <= (next_rand(axi_max_lat > 2 ? 2 : axi_max_lat) == 0);
            else
                m_awready <= 1'b0;

            if (!wr_seen_w && !m_bvalid)
                m_wready <= (next_rand(axi_max_lat > 2 ? 2 : axi_max_lat) == 0);
            else
                m_wready <= 1'b0;

            if (m_awvalid && m_awready) begin
                wr_seen_aw  <= 1'b1;
                wr_addr_lat <= m_awaddr;
                wr_id_lat   <= m_awid;
                m_awready   <= 1'b0;
            end
            if (m_wvalid && m_wready) begin
                wr_seen_w   <= 1'b1;
                wr_data_lat <= m_wdata;
                m_wready    <= 1'b0;
            end

            if (wr_seen_aw && wr_seen_w && !m_bvalid) begin
                if (wr_delay > 0) begin
                    wr_delay <= wr_delay - 1;
                end else begin
                    slave_mem[wr_addr_lat[7:2]] <= wr_data_lat;
                    axi_wr_count <= axi_wr_count + 1;
                    m_bvalid   <= 1'b1;
                    m_bid      <= wr_id_lat;
                    m_bresp    <= 2'b00;
                    wr_seen_aw <= 1'b0;
                    wr_seen_w  <= 1'b0;
                    wr_delay   <= next_rand(axi_max_lat);
                end
            end else if (m_bvalid && m_bready) begin
                m_bvalid <= 1'b0;
            end
        end
    end

    // AXI Read Channel with randomized ready/response latency
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_arready   <= 1'b0;
            m_rvalid    <= 1'b0;
            m_rid       <= 4'd0;
            m_rdata     <= 32'd0;
            m_rresp     <= 2'b00;
            m_rlast     <= 1'b0;
            rd_pending  <= 1'b0;
            rd_addr_lat <= 32'd0;
            rd_id_lat   <= 4'd0;
            rd_delay    <= 0;
        end else begin
            if (!rd_pending && !m_rvalid)
                m_arready <= (next_rand(axi_max_lat > 2 ? 2 : axi_max_lat) == 0);
            else
                m_arready <= 1'b0;

            if (m_arvalid && m_arready) begin
                rd_pending  <= 1'b1;
                rd_addr_lat <= m_araddr;
                rd_id_lat   <= m_arid;
                rd_delay    <= next_rand(axi_max_lat);
                m_arready   <= 1'b0;
            end

            if (rd_pending && !m_rvalid) begin
                if (rd_delay > 0) begin
                    rd_delay <= rd_delay - 1;
                end else begin
                    m_rvalid   <= 1'b1;
                    m_rid      <= rd_id_lat;
                    m_rdata    <= slave_mem[rd_addr_lat[7:2]];
                    m_rresp    <= 2'b00;
                    m_rlast    <= 1'b1;
                    rd_pending <= 1'b0;
                    axi_rd_count <= axi_rd_count + 1;
                end
            end else if (m_rvalid && m_rready) begin
                m_rvalid <= 1'b0;
                m_rlast  <= 1'b0;
            end
        end
    end

    // -------------------------------------------------------------------------
    // JTAG TAP Helper Tasks (TCK domain)
    // -------------------------------------------------------------------------
    task automatic jtag_tick(input logic tms_v, input logic tdi_v, output logic tdo_v);
        begin
            @(negedge tck);
            tms = tms_v;
            tdi = tdi_v;
            @(posedge tck);
            #0.01;
            tdo_v = tdo;
        end
    endtask

    task automatic jtag_reset_to_idle;
        logic dummy;
        integer i;
        begin
            for (i = 0; i < 6; i = i + 1)
                jtag_tick(1'b1, 1'b0, dummy);
            jtag_tick(1'b0, 1'b0, dummy); // RUN_TEST_IDLE
        end
    endtask

    task automatic jtag_set_ir(input logic [3:0] ir_val);
        logic dummy;
        integer i;
        begin
            jtag_tick(1'b1, 1'b0, dummy); // SELECT_DR_SCAN
            jtag_tick(1'b1, 1'b0, dummy); // SELECT_IR_SCAN
            jtag_tick(1'b0, 1'b0, dummy); // CAPTURE_IR
            jtag_tick(1'b0, 1'b0, dummy); // SHIFT_IR
            for (i = 0; i < 4; i = i + 1)
                jtag_tick((i == 3) ? 1'b1 : 1'b0, ir_val[i], dummy); // EXIT1_IR on last bit
            jtag_tick(1'b1, 1'b0, dummy); // UPDATE_IR
            jtag_tick(1'b0, 1'b0, dummy); // RUN_TEST_IDLE
        end
    endtask

    task automatic jtag_read_idcode(output logic [31:0] idcode_out);
        logic dummy, bit_out;
        integer i;
        begin
            jtag_set_ir(4'h1); // IR_IDCODE
            jtag_tick(1'b1, 1'b0, dummy); // SELECT_DR_SCAN
            jtag_tick(1'b0, 1'b0, dummy); // CAPTURE_DR
            jtag_tick(1'b0, 1'b0, dummy); // SHIFT_DR
            idcode_out = 32'd0;
            for (i = 0; i < 32; i = i + 1) begin
                // TDO updates on negedge tck during SHIFT_DR, sample before posedge
                @(negedge tck);
                tms = (i == 31) ? 1'b1 : 1'b0;
                tdi = 1'b0;
                #0.01;
                idcode_out[i] = tdo;
                @(posedge tck);
            end
            jtag_tick(1'b1, 1'b0, dummy); // UPDATE_DR
            jtag_tick(1'b0, 1'b0, dummy); // RUN_TEST_IDLE
        end
    endtask

    // Shift 65-bit IR_AXI_CMD DR: {is_write, addr[31:0], wdata[31:0]}
    // Captures prior axi_rdata_tck in shifted_out[31:0].
    task automatic jtag_axi_shift65(
        input  logic        is_write,
        input  logic [31:0] addr,
        input  logic [31:0] wdata,
        output logic [64:0] shifted_out
    );
        logic [64:0] payload;
        logic        dummy;
        integer      i;
        begin
            payload     = {is_write, addr, wdata};
            shifted_out = 65'd0;
            jtag_tick(1'b1, 1'b0, dummy); // SELECT_DR_SCAN
            jtag_tick(1'b0, 1'b0, dummy); // CAPTURE_DR
            jtag_tick(1'b0, 1'b0, dummy); // SHIFT_DR
            for (i = 0; i < 65; i = i + 1) begin
                @(negedge tck);
                tms = (i == 64) ? 1'b1 : 1'b0;
                tdi = payload[i];
                #0.01;
                shifted_out[i] = tdo;
                @(posedge tck);
            end
            jtag_tick(1'b1, 1'b0, dummy); // UPDATE_DR (launches cmd_req_tog)
            jtag_tick(1'b0, 1'b0, dummy); // RUN_TEST_IDLE
        end
    endtask

    task automatic jtag_idle_cycles(input integer n);
        logic dummy;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1)
                jtag_tick(1'b0, 1'b0, dummy);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main Verification Sequence
    // -------------------------------------------------------------------------
    logic [31:0] expected_mem [0:MEM_WORDS-1];
    logic [31:0] idcode;
    logic [64:0] rx_shift;
    integer      i, idx;
    logic [31:0] addr, wval;
    integer      idle_wait;

    initial begin
        rng_state = seed * 32'h9e3779b1 + 32'h12345;
        for (i = 0; i < MEM_WORDS; i = i + 1) begin
            slave_mem[i]    = 32'hA5A5_0000 | i;
            expected_mem[i] = 32'hA5A5_0000 | i;
        end

        // Wait enough idle TCK cycles for AXI + 2FF CDC turnaround.
        // Under slow clk/tck ratios, AXI latency (axi_max_lat*3 clk cycles)
        // plus 2FF req+ack sync needs conservative idle turnaround.
        idle_wait = 6 + ((axi_max_lat * 4 * clk_half_ps) / tck_half_ps);
        if (idle_wait < 8)
            idle_wait = 8;

        // Initial async reset
        rst_n  = 1'b0;
        trst_n = 1'b0;
        tms    = 1'b1;
        tdi    = 1'b0;
        #((tck_half_ps * 6 + clk_half_ps * 6) * 0.001);
        rst_n  = 1'b1;
        trst_n = 1'b1;
        #((tck_half_ps * 6 + clk_half_ps * 6) * 0.001);

        jtag_reset_to_idle();

        // 1. Verify IDCODE
        jtag_read_idcode(idcode);
        if (idcode !== 32'h1000_A001) begin
            $display("ERROR: IDCODE mismatch: got 0x%08x, expected 0x1000a001", idcode);
            err_count = err_count + 1;
        end

        // 2. Randomized back-to-back AXI writes across clock domains
        jtag_set_ir(4'h8); // IR_AXI_CMD
        for (i = 0; i < num_txns; i = i + 1) begin
            idx  = i % MEM_WORDS;
            addr = 32'h1000_0000 + (idx * 4);
            wval = (seed << 24) ^ (i * 32'h0101_0101) ^ 32'h5A3C_96F1;
            jtag_axi_shift65(1'b1, addr, wval, rx_shift);
            jtag_idle_cycles(idle_wait);
            expected_mem[idx] = wval;
        end

        // 3. Read back all written addresses and verify exact data
        for (i = 0; i < num_txns; i = i + 1) begin
            idx  = i % MEM_WORDS;
            addr = 32'h1000_0000 + (idx * 4);
            // Launch read command
            jtag_axi_shift65(1'b0, addr, 32'd0, rx_shift);
            jtag_idle_cycles(idle_wait);
            // Capture returned axi_rdata_tck on next SHIFT_DR (issue dummy read to addr 0)
            jtag_axi_shift65(1'b0, 32'h1000_0000, 32'd0, rx_shift);
            jtag_idle_cycles(idle_wait);
            if (rx_shift[31:0] !== expected_mem[idx]) begin
                $display("ERROR [Phase1] read idx=%0d addr=0x%08x got=0x%08x exp=0x%08x",
                         idx, addr, rx_shift[31:0], expected_mem[idx]);
                err_count = err_count + 1;
            end
        end

        // 4. Mid-shift asynchronous reset injection & clean recovery
        begin : mid_shift_reset
            logic dummy;
            jtag_tick(1'b1, 1'b0, dummy); // SELECT_DR_SCAN
            jtag_tick(1'b0, 1'b0, dummy); // CAPTURE_DR
            jtag_tick(1'b0, 1'b0, dummy); // SHIFT_DR
            for (i = 0; i < 17; i = i + 1)
                jtag_tick(1'b0, i[0], dummy);

            // Assert async reset unrelated to either clock edge
            #((clk_half_ps * 0.37) * 0.001);
            rst_n  = 1'b0;
            trst_n = 1'b0;
            #((tck_half_ps * 5 + clk_half_ps * 5) * 0.001);
            rst_n  = 1'b1;
            trst_n = 1'b1;
            #((tck_half_ps * 6 + clk_half_ps * 6) * 0.001);
        end

        // 5. Post-reset recovery check (IDCODE + write + readback)
        jtag_reset_to_idle();
        jtag_read_idcode(idcode);
        if (idcode !== 32'h1000_A001) begin
            $display("ERROR [PostReset]: IDCODE mismatch: got 0x%08x", idcode);
            err_count = err_count + 1;
        end

        jtag_set_ir(4'h8);
        for (i = 0; i < 4; i = i + 1) begin
            idx  = (i + 20) % MEM_WORDS;
            addr = 32'h1000_0000 + (idx * 4);
            wval = 32'hCAFE_0000 ^ (seed << 8) ^ i;
            jtag_axi_shift65(1'b1, addr, wval, rx_shift);
            jtag_idle_cycles(idle_wait);
            expected_mem[idx] = wval;

            jtag_axi_shift65(1'b0, addr, 32'd0, rx_shift);
            jtag_idle_cycles(idle_wait);
            jtag_axi_shift65(1'b0, 32'h1000_0000, 32'd0, rx_shift);
            jtag_idle_cycles(idle_wait);
            if (rx_shift[31:0] !== expected_mem[idx]) begin
                $display("ERROR [PostReset] read idx=%0d addr=0x%08x got=0x%08x exp=0x%08x",
                         idx, addr, rx_shift[31:0], expected_mem[idx]);
                err_count = err_count + 1;
            end
        end

        if (axi_wr_count < num_txns + 4) begin
            $display("ERROR: AXI write count too low: got %0d, expected >= %0d",
                     axi_wr_count, num_txns + 4);
            err_count = err_count + 1;
        end

        if (err_count == 0) begin
            $display("REGRESSION_TEST_SUCCESS jtag_cdc_sweep clk_half_ps=%0d tck_half_ps=%0d phase_ps=%0d lat=%0d wr=%0d rd=%0d",
                     clk_half_ps, tck_half_ps, tck_phase_ps, axi_max_lat, axi_wr_count, axi_rd_count);
            $finish;
        end else begin
            $display("REGRESSION_TEST_FAILURE jtag_cdc_sweep errors=%0d", err_count);
            $fatal(1, "jtag_cdc_sweep failed");
        end
    end

endmodule
