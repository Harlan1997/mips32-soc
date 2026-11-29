// =============================================================================
// File Name: ddr4_dram_behavioral.sv
// Design:    Off-Chip DDR4 x16 Pin-Level Behavioral DRAM Model (WP3)
// Description:
//   Lives strictly in tb/models/ and connects ONLY to external DDR4 x16 pins.
//   Decodes standard DDR4 ACT, READ, WRITE, PRE, REF commands, tracks open
//   rows across 8 banks (2 bank groups x 4 banks), and transfers 32-bit words
//   as x16 DDR (low 16b on posedge ck_t, high 16b on negedge ck_t).
// =============================================================================

module ddr4_dram_behavioral #(
    parameter integer MEM_DEPTH_WORDS = 65536,
    parameter integer RD_LATENCY      = 2
) (
    input  wire        ddr_ck_t,
    input  wire        ddr_ck_c,
    input  wire        ddr_cke,
    input  wire        ddr_cs_n,
    input  wire        ddr_act_n,
    input  wire [16:0] ddr_addr,
    input  wire [1:0]  ddr_ba,
    input  wire        ddr_bg,
    input  wire        ddr_odt,
    input  wire        ddr_reset_n,
    inout  wire [15:0] ddr_dq,
    inout  wire [1:0]  ddr_dqs_t,
    inout  wire [1:0]  ddr_dqs_c,
    input  wire [1:0]  ddr_dm_n
);

    reg [31:0] mem [0:MEM_DEPTH_WORDS-1];
    reg        bank_open [0:7];
    reg [15:0] open_row  [0:7];

    integer i;
    initial begin
        for (i = 0; i < MEM_DEPTH_WORDS; i = i + 1)
            mem[i] = 32'd0;
        for (i = 0; i < 8; i = i + 1) begin
            bank_open[i] = 1'b0;
            open_row[i]  = 16'd0;
        end
    end

    wire [2:0] bank_idx = {ddr_bg, ddr_ba};
    wire cmd_en   = ddr_reset_n && ddr_cke && !ddr_cs_n;
    wire is_act   = cmd_en && !ddr_act_n;
    wire is_ras_n = ddr_addr[16];
    wire is_cas_n = ddr_addr[15];
    wire is_we_n  = ddr_addr[14];
    wire is_rd    = cmd_en && ddr_act_n &&  is_ras_n && !is_cas_n &&  is_we_n;
    wire is_wr    = cmd_en && ddr_act_n &&  is_ras_n && !is_cas_n && !is_we_n;
    wire is_pre   = cmd_en && ddr_act_n && !is_ras_n &&  is_cas_n && !is_we_n;
    wire is_ref   = cmd_en && ddr_act_n && !is_ras_n && !is_cas_n &&  is_we_n;

    function automatic integer word_addr_from_dram(
        input [15:0] row,
        input [2:0]  bank,
        input [6:0]  col
    );
        reg [25:0] full_word;
        begin
            full_word = {row, col[6], bank, col[5:0]};
            word_addr_from_dram = full_word % MEM_DEPTH_WORDS;
        end
    endfunction

    // Write capture (low 16b on posedge, high 16b on negedge)
    reg         wr_pending;
    integer     wr_widx;
    reg [15:0]  wr_lo_data;
    reg [1:0]   wr_lo_dm_n;

    // Read response pipeline
    reg         rd_v_pipe   [0:7];
    reg [31:0]  rd_d_pipe   [0:7];
    integer     p;

    always @(posedge ddr_ck_t or negedge ddr_reset_n) begin
        if (!ddr_reset_n) begin
            wr_pending <= 1'b0;
            wr_widx    <= 0;
            wr_lo_data <= 16'd0;
            wr_lo_dm_n <= 2'b11;
            for (p = 0; p < 8; p = p + 1) begin
                bank_open[p] <= 1'b0;
                open_row[p]  <= 16'd0;
                rd_v_pipe[p] <= 1'b0;
                rd_d_pipe[p] <= 32'd0;
            end
        end else begin
            wr_pending <= 1'b0;

            // Advance read pipeline
            for (p = 7; p > 0; p = p - 1) begin
                rd_v_pipe[p] <= rd_v_pipe[p-1];
                rd_d_pipe[p] <= rd_d_pipe[p-1];
            end
            rd_v_pipe[0] <= 1'b0;
            rd_d_pipe[0] <= 32'd0;

            if (is_act) begin
                bank_open[bank_idx] <= 1'b1;
                open_row[bank_idx]  <= ddr_addr[15:0];
            end else if (is_pre) begin
                if (ddr_addr[10]) begin
                    for (p = 0; p < 8; p = p + 1)
                        bank_open[p] <= 1'b0;
                end else begin
                    bank_open[bank_idx] <= 1'b0;
                end
            end else if (is_ref) begin
                for (p = 0; p < 8; p = p + 1)
                    bank_open[p] <= 1'b0;
            end else if (is_wr) begin
                wr_pending <= 1'b1;
                wr_widx    <= word_addr_from_dram(open_row[bank_idx], bank_idx, ddr_addr[6:0]);
                wr_lo_data <= ddr_dq;
                wr_lo_dm_n <= ddr_dm_n;
            end else if (is_rd) begin
                rd_v_pipe[0] <= 1'b1;
                rd_d_pipe[0] <= mem[word_addr_from_dram(open_row[bank_idx], bank_idx, ddr_addr[6:0])];
            end
        end
    end

    // Commit full 32-bit word on negedge ddr_ck_t (DDR4 DM_n is active-low mask: 1=write, 0=mask)
    always @(negedge ddr_ck_t) begin
        if (ddr_reset_n && wr_pending) begin
            if (wr_lo_dm_n[0]) mem[wr_widx][7:0]   <= wr_lo_data[7:0];
            if (wr_lo_dm_n[1]) mem[wr_widx][15:8]  <= wr_lo_data[15:8];
            if (ddr_dm_n[0])   mem[wr_widx][23:16] <= ddr_dq[7:0];
            if (ddr_dm_n[1])   mem[wr_widx][31:24] <= ddr_dq[15:8];
        end
    end

    // Drive x16 DQ on read beat (low 16b when ck_t high, high 16b when ck_t low)
    wire        rd_drive_en = rd_v_pipe[RD_LATENCY - 1];
    wire [31:0] rd_word     = rd_d_pipe[RD_LATENCY - 1];
    wire [15:0] rd_dq_out   = ddr_ck_t ? rd_word[15:0] : rd_word[31:16];

    assign #1 ddr_dq    = rd_drive_en ? rd_dq_out    : 16'bz;
    assign #1 ddr_dqs_t = rd_drive_en ? {2{ddr_ck_t}} : 2'bz;
    assign #1 ddr_dqs_c = rd_drive_en ? {2{ddr_ck_c}} : 2'bz;

endmodule
