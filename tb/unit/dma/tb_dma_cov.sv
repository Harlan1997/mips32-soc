`timescale 1ns/1ps

module tb_dma_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    reg [11:0] paddr = 12'd0;
    reg psel = 1'b0, penable = 1'b0, pwrite = 1'b0;
    reg [31:0] pwdata = 32'd0;
    wire [31:0] prdata;
    wire pready, pslverr;

    wire [3:0] m_awid, m_arid, m_wstrb;
    wire [31:0] m_awaddr, m_wdata, m_araddr;
    wire [7:0] m_awlen, m_arlen;
    wire [2:0] m_awsize, m_arsize;
    wire [1:0] m_awburst, m_arburst;
    wire m_awvalid, m_wlast, m_wvalid, m_bready, m_arvalid, m_rready;
    reg m_awready = 1'b1, m_wready = 1'b1, m_bvalid = 1'b0;
    reg [3:0] m_bid = 4'd5, m_rid = 4'd5;
    reg [1:0] m_bresp = 2'b00, m_rresp = 2'b00;
    reg m_arready = 1'b1, m_rlast = 1'b1, m_rvalid = 1'b0;
    reg [31:0] m_rdata = 32'd0;
    wire [3:0] ch_int;

    reg [31:0] mem [0:4095];
    integer inject_rd_err_cnt = 0; // inject SLVERR on Nth AR response (1-indexed, 0=none)
    integer ar_seen = 0;
    integer inject_wr_err = 0;
    integer axi_stall_cycles = 0;

    reg ar_pending = 1'b0;
    reg [31:0] ar_addr_q = 32'd0;
    reg aw_seen = 1'b0, w_seen = 1'b0;
    reg [31:0] aw_addr_q = 32'd0, w_data_q = 32'd0;
    integer wait_r = 0, wait_b = 0;
    integer errors = 0;

    apb_axi_dma dut (.*);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_rvalid <= 1'b0; m_bvalid <= 1'b0; m_rresp <= 2'b00; m_bresp <= 2'b00;
            m_rdata <= 32'd0; ar_pending <= 1'b0; aw_seen <= 1'b0; w_seen <= 1'b0;
            wait_r <= 0; wait_b <= 0;
            m_arready <= 1'b1; m_awready <= 1'b1; m_wready <= 1'b1;
        end else begin
            m_rvalid <= 1'b0;
            m_bvalid <= 1'b0;
            if (axi_stall_cycles > 0) begin
                m_arready <= !ar_pending && (wait_r == axi_stall_cycles);
                m_awready <= !aw_seen    && (wait_b == axi_stall_cycles);
                m_wready  <= !w_seen     && (wait_b == axi_stall_cycles);
                if (!ar_pending && wait_r < axi_stall_cycles) wait_r <= wait_r + 1;
                if ((!aw_seen || !w_seen) && wait_b < axi_stall_cycles) wait_b <= wait_b + 1;
            end else begin
                m_arready <= !ar_pending;
                m_awready <= !aw_seen;
                m_wready  <= !w_seen;
            end

            if (m_arvalid && m_arready) begin
                ar_seen <= ar_seen + 1;
                ar_pending <= 1'b1;
                ar_addr_q <= m_araddr;
                wait_r <= 0;
            end else if (ar_pending) begin
                m_rvalid <= 1'b1;
                m_rdata <= mem[ar_addr_q[13:2]];
                m_rresp <= (inject_rd_err_cnt > 0 && ar_seen == inject_rd_err_cnt) ? 2'b10 : 2'b00;
                m_rlast <= 1'b1;
                ar_pending <= 1'b0;
            end

            if (m_awvalid && m_awready) begin aw_seen <= 1'b1; aw_addr_q <= m_awaddr; end
            if (m_wvalid  && m_wready)  begin w_seen  <= 1'b1; w_data_q  <= m_wdata;  end
            if ((aw_seen || (m_awvalid && m_awready)) && (w_seen || (m_wvalid && m_wready))) begin
                mem[(m_awvalid && m_awready ? m_awaddr[13:2] : aw_addr_q[13:2])] <=
                    (m_wvalid && m_wready ? m_wdata : w_data_q);
                m_bvalid <= 1'b1;
                m_bresp <= inject_wr_err ? 2'b10 : 2'b00;
                aw_seen <= 1'b0; w_seen <= 1'b0; wait_b <= 0;
            end
        end
    end

    task automatic apb_wr(input [11:0] a, input [31:0] d);
        begin
            @(negedge clk); paddr = a; pwdata = d; pwrite = 1'b1; psel = 1'b1; penable = 1'b0;
            @(negedge clk); penable = 1'b1;
            @(posedge clk); #1;
            @(negedge clk); psel = 1'b0; penable = 1'b0; pwrite = 1'b0;
        end
    endtask

    task automatic apb_rd(input [11:0] a, output [31:0] d);
        begin
            @(negedge clk); paddr = a; pwrite = 1'b0; psel = 1'b1; penable = 1'b0;
            @(negedge clk); penable = 1'b1;
            @(posedge clk); d = prdata;
            @(negedge clk); psel = 1'b0; penable = 1'b0;
        end
    endtask

    task automatic wait_ch_done(input integer ch);
        reg [31:0] st;
        integer g;
        begin
            st = 32'd1; g = 0;
            while (st[0] && g < 2000) begin
                apb_rd(12'h040 + ch * 12'h040 + 12'h14, st);
                g = g + 1;
            end
            if (g >= 2000) errors = errors + 1;
        end
    endtask

    integer ch, k, d;
    reg [31:0] rv;

    initial begin
        for (k = 0; k < 4096; k = k + 1) mem[k] = 32'd0;
        repeat(4) @(posedge clk);
        rst_n = 1'b1;

        // 1. Legacy v1 alias read/write + default reads/writes + patterns (AAAA/5555/FFFF/0000)
        apb_wr(12'h000, 32'h0000_0100);
        apb_wr(12'h004, 32'h0000_0200);
        apb_wr(12'h008, 32'd8);
        apb_rd(12'h000, rv); apb_rd(12'h004, rv); apb_rd(12'h008, rv); apb_rd(12'h00C, rv);
        apb_wr(12'h010, 32'h1234_5678); apb_rd(12'h010, rv); // default in v1_alias
        mem[32'h100 >> 2] = 32'hAAAA_AAAA; mem[32'h104 >> 2] = 32'h5555_5555;
        apb_wr(12'h00C, 32'h5); // en + int_en via v1 alias
        // Reprogram while busy (ignored) & read global status while busy
        apb_wr(12'h040, 32'h4);
        apb_wr(12'h044, 32'hFFFF_FFFF);
        apb_wr(12'h048, 32'hFFFF_FFFF);
        apb_wr(12'h04C, 32'hFFFF_FFFF);
        apb_wr(12'h050, 32'hFFFF_FFFF);
        apb_wr(12'h054, 32'h0); // default write inside channel
        wait_ch_done(0);
        // Clear done via v1 alias / read v2 CUR_*
        apb_rd(12'h058, rv); apb_rd(12'h05C, rv); apb_rd(12'h060, rv); apb_rd(12'h064, rv); apb_rd(12'h068, rv);
        apb_wr(12'h00C, 32'h0); // v1 alias done W1C=0 / clear
        // Toggle full patterns on channel regs
        for (ch = 0; ch < 4; ch = ch + 1) begin
            reg [11:0] b;
            b = 12'h040 + ch * 12'h040;
            apb_wr(b + 12'h04, 32'hFFFF_FFFF); apb_wr(b + 12'h08, 32'hAAAA_AAAA);
            apb_wr(b + 12'h0C, 32'h5555_5555); apb_wr(b + 12'h10, 32'hFFFF_FFF0);
            apb_rd(b + 12'h00, rv); apb_rd(b + 12'h04, rv); apb_rd(b + 12'h08, rv);
            apb_rd(b + 12'h0C, rv); apb_rd(b + 12'h10, rv); apb_rd(b + 12'h14, rv);
            apb_wr(b + 12'h04, 32'h0000_0000); apb_wr(b + 12'h08, 32'h5555_5555);
            apb_wr(b + 12'h0C, 32'hAAAA_AAAA); apb_wr(b + 12'h10, 32'h0000_0000);
        end
        // Unmapped global addresses
        apb_wr(12'h100, 32'h0); apb_rd(12'h100, rv);
        apb_wr(12'h200, 32'h1); apb_rd(12'h200, rv);
        apb_wr(12'h100, 32'h1); apb_rd(12'h104, rv);

        // 2. Direct mode error branches: len=0, alignment errors, AXI read/write errors
        // len=0 direct
        apb_wr(12'h044, 32'h0000_0100); apb_wr(12'h048, 32'h0000_0200); apb_wr(12'h04C, 32'd0);
        apb_wr(12'h040, 32'h5); wait_ch_done(0);
        // unaligned src/dst/len
        apb_wr(12'h044, 32'h0000_0101); apb_wr(12'h048, 32'h0000_0200); apb_wr(12'h04C, 32'd4);
        apb_wr(12'h040, 32'h5); wait_ch_done(0);
        apb_wr(12'h040, 32'h18); // clear both done & err
        // AXI write error (with 2-cycle stall to cover wait_b & act_ch lock)
        axi_stall_cycles = 2; inject_wr_err = 1;
        apb_wr(12'h044, 32'h0000_0100); apb_wr(12'h048, 32'h0000_0300); apb_wr(12'h04C, 32'd8);
        apb_wr(12'h040, 32'h5); wait_ch_done(0);
        inject_wr_err = 0; axi_stall_cycles = 0;
        apb_wr(12'h040, 32'h08); // W1C done only (err stays -> !err_r && done W1C branch)
        apb_wr(12'h040, 32'h10); // W1C err

        // 3. Multi-channel arbitration concurrently across ch0..3
        for (ch = 0; ch < 4; ch = ch + 1) begin
            apb_wr(12'h040 + ch * 12'h040 + 12'h04, 32'h0000_0400 + ch * 32'h40);
            apb_wr(12'h040 + ch * 12'h040 + 12'h08, 32'h0000_0800 + ch * 32'h40);
            apb_wr(12'h040 + ch * 12'h040 + 12'h0C, 32'd8);
        end
        for (ch = 0; ch < 4; ch = ch + 1) apb_wr(12'h040 + ch * 12'h040, 32'h5);
        for (ch = 0; ch < 4; ch = ch + 1) wait_ch_done(ch);
        apb_rd(12'h104, rv);

        // 4. Scatter-Gather exhaustive branches
        // Unaligned DESC_HEAD
        apb_wr(12'h050, 32'h0000_1002);
        apb_wr(12'h040, 32'h7); wait_ch_done(0);

        // Descriptor read SLVERR at each load state (1=SRC, 2=DST, 3=LEN, 4=NEXT)
        mem[32'h1000 >> 2] = 32'h0000_0100;
        mem[32'h1004 >> 2] = 32'h0000_0200;
        mem[32'h1008 >> 2] = 32'd4;
        mem[32'h100C >> 2] = 32'd0;
        for (k = 1; k <= 5; k = k + 1) begin
            ar_seen = 0; inject_rd_err_cnt = k;
            apb_wr(12'h050, 32'h0000_1000);
            apb_wr(12'h040, 32'h7); wait_ch_done(0);
            apb_wr(12'h040, 32'h18);
        end
        inject_rd_err_cnt = 0;

        // SG descriptor len == 0 && next == 0 -> ST_DESC_CHK fast done (lines 380-383)
        mem[32'h1008 >> 2] = 32'd0; mem[32'h100C >> 2] = 32'd0;
        apb_wr(12'h050, 32'h0000_1000);
        apb_wr(12'h040, 32'h7); wait_ch_done(0);
        apb_wr(12'h040, 32'h18);

        // SG descriptor len == 0 && next != 0 -> ERR_DESC (line 374)
        mem[32'h1008 >> 2] = 32'd0; mem[32'h100C >> 2] = 32'h0000_1020;
        apb_wr(12'h050, 32'h0000_1000);
        apb_wr(12'h040, 32'h7); wait_ch_done(0);
        apb_wr(12'h040, 32'h18);
        mem[32'h100C >> 2] = 32'd0;

        // SG unaligned cur_src / cur_dst / cur_len in ST_DESC_CHK
        mem[32'h1000 >> 2] = 32'h0000_0102; mem[32'h1008 >> 2] = 32'd4;
        apb_wr(12'h050, 32'h0000_1000); apb_wr(12'h040, 32'h7); wait_ch_done(0);
        mem[32'h1000 >> 2] = 32'h0000_0100;

        // SG unaligned next in ST_NEXT_CHK (lines 412-416)
        mem[32'h100C >> 2] = 32'h0000_1022;
        apb_wr(12'h050, 32'h0000_1000); apb_wr(12'h040, 32'h7); wait_ch_done(0);

        // SG 17 descriptors exceeding MAX_DESCRIPTORS=16 -> ERR_DESC_LIMIT
        for (d = 0; d < 17; d = d + 1) begin
            reg [31:0] da;
            da = 32'h2000 + d * 32'h10;
            mem[(da + 0) >> 2] = 32'h0000_0100;
            mem[(da + 4) >> 2] = 32'h0000_0200;
            mem[(da + 8) >> 2] = 32'd4;
            mem[(da + 12) >> 2] = da + 32'h10;
        end
        apb_wr(12'h050, 32'h0000_2000); apb_wr(12'h040, 32'h7); wait_ch_done(0);
        apb_wr(12'h040, 32'h18);

        // 4b. Full chained 2-descriptor SG (len=8 -> multi-beat EXEC_R/W + NEXT_CHK->LOAD_SRC) on all 4 APB channels ch=0..3
        // (ch=3 uses unshadowed aperture 0x140..0x17C, avoiding global CTRL/IRQ_STATUS at 0x100/0x104)
        mem[32'h1000 >> 2] = 32'h0000_0100; mem[32'h1004 >> 2] = 32'h0000_0200;
        mem[32'h1008 >> 2] = 32'd8;        mem[32'h100C >> 2] = 32'h0000_1020;
        mem[32'h1020 >> 2] = 32'h0000_0120; mem[32'h1024 >> 2] = 32'h0000_0220;
        mem[32'h1028 >> 2] = 32'd8;        mem[32'h102C >> 2] = 32'd0;
        for (ch = 0; ch < 4; ch = ch + 1) begin : sg_all_ch
            reg [11:0] cb;
            cb = (ch == 3) ? 12'h140 : (12'h040 + ch * 12'h040);
            apb_wr(cb + 12'h00, 32'h18);
            apb_wr(cb + 12'h10, 32'h0000_1000);
            apb_wr(cb + 12'h00, 32'h7);
            wait_ch_done(ch);
            apb_wr(cb + 12'h00, 32'h18);
        end

        // 5. Mid-state synchronous rst_n inside every FSM state ST_LOAD_SRC(1)..ST_NEXT_CHK(8) on all 4 APB channels ch=0..3
        for (ch = 0; ch < 4; ch = ch + 1) begin : sg_rst_ch
            integer st, g;
            reg [11:0] cb;
            cb = (ch == 3) ? 12'h140 : (12'h040 + ch * 12'h040);
            for (st = 1; st <= 8; st = st + 1) begin
                apb_wr(12'h100, 32'h1); // restore global_en after rst_n!
                apb_wr(cb + 12'h00, 32'h18);
                apb_wr(cb + 12'h10, 32'h0000_1000);
                apb_wr(cb + 12'h00, 32'h7);
                g = 0;
                while (dut.ch_state[ch] !== st[3:0] && g < 400) begin
                    @(negedge clk);
                    g = g + 1;
                end
                if (dut.ch_state[ch] !== st[3:0]) begin
                    $display("[FAIL] DMA ch%0d failed to reach state %0d (in %0d)", ch, st, dut.ch_state[ch]);
                    errors = errors + 1;
                end
                rst_n = 1'b0;
                @(posedge clk); @(negedge clk);
                rst_n = 1'b1;
                @(posedge clk);
            end
        end
        apb_wr(12'h100, 32'h1);

        // 6. Channel 1..3 error / direct copy / int_en=0 coverage (L487: ch_int[1..3])
        for (ch = 1; ch <= 3; ch = ch + 1) begin : err_ch_loop
            reg [11:0] cb;
            cb = (ch == 3) ? 12'h140 : (12'h040 + ch * 12'h040);
            apb_wr(cb + 12'h04, 32'h0000_0100);
            apb_wr(cb + 12'h08, 32'h0000_0280);
            apb_wr(cb + 12'h0C, 32'd8);
            apb_wr(cb + 12'h00, 32'h5); // direct copy, int_en=1
            wait_ch_done(ch);
            apb_wr(cb + 12'h00, 32'h18); // W1C
            apb_wr(cb + 12'h10, 32'h0000_1002); // unaligned DESC_HEAD -> err_r[ch]=1
            apb_wr(cb + 12'h00, 32'h3); // en=1, sg=1, int_en=0 -> err_r & !int_en_r
            wait_ch_done(ch);
            apb_wr(cb + 12'h00, 32'h1C); // W1C
        end

        if (errors == 0) $display("REGRESSION_TEST_SUCCESS dma_cov");
        else $display("REGRESSION_TEST_FAILED dma_cov errors=%0d", errors);
        $finish;
    end
endmodule
