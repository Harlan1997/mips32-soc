// =============================================================================
// File Name: dfi_phy_stub.sv
// Design:    Simulation-Only DFI 4.0 -> DDR4 x16 Pin-Level PHY Stub (WP3)
// Description:
//   Translates DFI 4.0 subset signals from axi_ddr4_dfi_controller to DDR4 x16
//   double-data-rate pad pins (low 16b on posedge ck_t, high 16b on negedge
//   ck_t). Placed in tb/models/ and never included in synth.f.
// =============================================================================

module dfi_phy_stub #(
    parameter integer INIT_CYCLES = 4,
    parameter integer RD_LATENCY  = 2
) (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [16:0] dfi_address,
    input  wire [1:0]  dfi_bank,
    input  wire        dfi_bg,
    input  wire        dfi_act_n,
    input  wire        dfi_ras_n,
    input  wire        dfi_cas_n,
    input  wire        dfi_we_n,
    input  wire        dfi_cs_n,
    input  wire        dfi_cke,
    input  wire        dfi_odt,
    input  wire        dfi_reset_n,
    input  wire        dfi_wrdata_en,
    input  wire [31:0] dfi_wrdata,
    input  wire [3:0]  dfi_wrdata_mask,
    input  wire        dfi_rddata_en,
    output reg  [31:0] dfi_rddata,
    output reg         dfi_rddata_valid,
    input  wire        dfi_init_start,
    output reg         dfi_init_complete,
    input  wire        dfi_ctrlupd_req,
    output reg         dfi_ctrlupd_ack,
    output reg         dfi_phyupd_req,
    input  wire        dfi_phyupd_ack,

    output wire        ddr_ck_t,
    output wire        ddr_ck_c,
    output wire        ddr_cke,
    output wire        ddr_cs_n,
    output wire        ddr_act_n,
    output wire [16:0] ddr_addr,
    output wire [1:0]  ddr_ba,
    output wire        ddr_bg,
    output wire        ddr_odt,
    output wire        ddr_reset_n,
    inout  wire [15:0] ddr_dq,
    inout  wire [1:0]  ddr_dqs_t,
    inout  wire [1:0]  ddr_dqs_c,
    output wire [1:0]  ddr_dm_n
);

    // DDR4 command encoding on A16=RAS_n, A15=CAS_n, A14=WE_n when ACT_n=1
    assign ddr_ck_t    = clk;
    assign ddr_ck_c    = ~clk;
    assign ddr_cke     = dfi_cke;
    assign ddr_cs_n    = dfi_cs_n;
    assign ddr_act_n   = dfi_act_n;
    assign ddr_addr    = dfi_act_n ? {dfi_ras_n, dfi_cas_n, dfi_we_n, dfi_address[13:0]} : dfi_address;
    assign ddr_ba      = dfi_bank;
    assign ddr_bg      = dfi_bg;
    assign ddr_odt     = dfi_odt;
    assign ddr_reset_n = dfi_reset_n;

    // Double-data-rate write drive on x16 DQ with half-cycle setup:
    //   clk low  half (setup before posedge ddr_ck_t): low 16b from current dfi_wrdata
    //   clk high half (setup before negedge ddr_ck_t): high 16b from registered wr_data_q
    reg        wr_en_q;
    reg [31:0] wr_data_q;
    reg [3:0]  wr_mask_q;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_en_q   <= 1'b0;
            wr_data_q <= 32'd0;
            wr_mask_q <= 4'hF;
        end else begin
            wr_en_q   <= dfi_wrdata_en;
            wr_data_q <= dfi_wrdata;
            wr_mask_q <= dfi_wrdata_mask;
        end
    end

    wire        wr_drive_en = (!clk && dfi_wrdata_en) || (clk && wr_en_q);
    wire [15:0] wr_dq_out   = clk ? wr_data_q[31:16] : dfi_wrdata[15:0];
    // DFI mask is active-high; DDR4 DM_n is active-low
    wire [1:0]  wr_dm_n_out = clk ? ~wr_mask_q[3:2] : ~dfi_wrdata_mask[1:0];

    assign #1 ddr_dq    = wr_drive_en ? wr_dq_out : 16'bz;
    assign #1 ddr_dqs_t = wr_drive_en ? {2{clk}}  : 2'bz;
    assign #1 ddr_dqs_c = wr_drive_en ? {2{~clk}} : 2'bz;
    assign #1 ddr_dm_n  = wr_drive_en ? wr_dm_n_out : 2'b11;

    // Read capture pipeline from external DRAM x16 DQ:
    //   DRAM drives low 16b while ck_t=1 (captured on negedge clk)
    //   DRAM drives high 16b while ck_t=0 (captured & assembled on posedge clk)
    reg [7:0]  rd_pipe;
    reg [15:0] rd_lo_cap;

    always @(negedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_lo_cap <= 16'd0;
        end else if (rd_pipe[RD_LATENCY - 1]) begin
            rd_lo_cap <= ddr_dq;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_pipe          <= 8'd0;
            dfi_rddata       <= 32'd0;
            dfi_rddata_valid <= 1'b0;
        end else begin
            rd_pipe <= {rd_pipe[6:0], dfi_rddata_en};
            if (rd_pipe[RD_LATENCY - 1]) begin
                dfi_rddata       <= {ddr_dq, rd_lo_cap};
                dfi_rddata_valid <= 1'b1;
            end else begin
                dfi_rddata_valid <= 1'b0;
            end
        end
    end

    // DFI init and update handshakes
    integer init_cnt;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            init_cnt          <= INIT_CYCLES;
            dfi_init_complete <= 1'b0;
            dfi_ctrlupd_ack   <= 1'b0;
            dfi_phyupd_req    <= 1'b0;
        end else begin
            dfi_ctrlupd_ack <= dfi_ctrlupd_req;
            if (dfi_init_start && !dfi_init_complete) begin
                if (init_cnt > 1)
                    init_cnt <= init_cnt - 1;
                else
                    dfi_init_complete <= 1'b1;
            end
            if (dfi_phyupd_req && dfi_phyupd_ack) begin
                dfi_phyupd_req <= 1'b0;
            end
        end
    end

endmodule
