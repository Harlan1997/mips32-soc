// =============================================================================
// File Name: axi_ddr4_dfi_controller.v
// Design:    Synthesizable AXI4-to-DFI 4.0 DDR4 Controller (WP3)
// Description:
//   Pure synthesizable protocol-level DDR4 controller speaking a standard
//   DFI 4.0 subset to an external/vendor DDR4 PHY wrapper. Contains zero
//   internal behavioral storage arrays and zero `initial` blocks.
//   Enforces configurable JEDEC timing parameters (T_RCD, T_RP, T_RAS, T_RFC,
//   T_REFI) and DFI init/phyupd handshakes.
// =============================================================================

`include "soc_config.vh"

module axi_ddr4_dfi_controller #(
    parameter integer T_RCD    = 2,   // ACT -> RD/WR cycles
    parameter integer T_RP     = 2,   // PRE -> ACT/REF cycles
    parameter integer T_RAS    = 4,   // ACT -> PRE minimum cycles
    parameter integer T_RFC    = 4,   // REF -> next command cycles
    parameter integer T_REFI   = 128, // Auto-refresh interval cycles
    parameter integer T_WR     = 2,   // Write recovery (last WR -> PRE)
    parameter [0:0]   FAST_MODE = 1'b0,
    parameter [0:0]   INJECT_FATAL = 1'b0
) (
    input  wire        clk,
    input  wire        rst_n,

    // AXI4 Slave Interface
    input  wire [3:0]  s_awid,
    input  wire [31:0] s_awaddr,
    input  wire [7:0]  s_awlen,
    input  wire [2:0]  s_awsize,
    input  wire [1:0]  s_awburst,
    input  wire        s_awvalid,
    output wire        s_awready,
    input  wire [31:0] s_wdata,
    input  wire [3:0]  s_wstrb,
    input  wire        s_wlast,
    input  wire        s_wvalid,
    output wire        s_wready,
    output reg  [3:0]  s_bid,
    output reg  [1:0]  s_bresp,
    output reg         s_bvalid,
    input  wire        s_bready,

    input  wire [3:0]  s_arid,
    input  wire [31:0] s_araddr,
    input  wire [7:0]  s_arlen,
    input  wire [2:0]  s_arsize,
    input  wire [1:0]  s_arburst,
    input  wire        s_arvalid,
    output wire        s_arready,
    output reg  [3:0]  s_rid,
    output reg  [31:0] s_rdata,
    output reg  [1:0]  s_rresp,
    output reg         s_rlast,
    output reg         s_rvalid,
    input  wire        s_rready,

    // Status / Control (compatible with 0x4000_6000 APB status contract)
    input  wire        refresh_req,
    output wire        controller_present,
    output wire        init_done,
    output wire        training_done,
    output wire        refresh_busy,
    output wire        fatal_error,
    output wire [15:0] error_code,
    output reg         last_row_hit,
    output reg         last_row_miss,
    output wire        ecc_correctable_error,
    output wire        ecc_uncorrectable_error,

    // Runtime programmable JEDEC timing override & Self-Refresh control (from ddr4_cmd_scheduler)
    input  wire        cfg_timing_en,
    input  wire [7:0]  cfg_t_rcd,
    input  wire [7:0]  cfg_t_rp,
    input  wire [7:0]  cfg_t_ras,
    input  wire [7:0]  cfg_t_rfc,
    input  wire [7:0]  cfg_t_wr,
    input  wire [15:0] cfg_t_refi,
    input  wire        self_refresh_req,
    output wire        self_refresh_active,

    // DFI 4.0 Subset Interface
    output reg  [16:0] dfi_address,
    output reg  [1:0]  dfi_bank,
    output reg         dfi_bg,
    output reg         dfi_act_n,
    output reg         dfi_ras_n,
    output reg         dfi_cas_n,
    output reg         dfi_we_n,
    output reg         dfi_cs_n,
    output wire        dfi_cke,
    output reg         dfi_odt,
    output wire        dfi_reset_n,
    output reg         dfi_wrdata_en,
    output reg  [31:0] dfi_wrdata,
    output reg  [3:0]  dfi_wrdata_mask,
    output reg         dfi_rddata_en,
    input  wire [31:0] dfi_rddata,
    input  wire        dfi_rddata_valid,
    output reg         dfi_init_start,
    input  wire        dfi_init_complete,
    output wire        dfi_ctrlupd_req,
    input  wire        dfi_ctrlupd_ack,
    input  wire        dfi_phyupd_req,
    output reg         dfi_phyupd_ack
);

    localparam [3:0] ERR_FATAL = 4'h4;
    localparam [3:0] ERR_WLAST = 4'h5;

    localparam [3:0] ST_INIT       = 4'd0;
    localparam [3:0] ST_READY      = 4'd1;
    localparam [3:0] ST_PRE        = 4'd2;
    localparam [3:0] ST_PRE_WAIT   = 4'd3;
    localparam [3:0] ST_ACT        = 4'd4;
    localparam [3:0] ST_ACT_WAIT   = 4'd5;
    localparam [3:0] ST_READ_ISSUE = 4'd6;
    localparam [3:0] ST_READ_WAIT  = 4'd7;
    localparam [3:0] ST_READ_RESP  = 4'd8;
    localparam [3:0] ST_WRITE_DATA = 4'd9;
    localparam [3:0] ST_REFRESH    = 4'd10;
    localparam [3:0] ST_REF_WAIT   = 4'd11;
    localparam [3:0] ST_PHYUPD       = 4'd12;
    localparam [3:0] ST_FATAL        = 4'd13;
    localparam [3:0] ST_SELF_REFRESH = 4'd14;
    localparam [3:0] ST_SR_EXIT      = 4'd15;
    localparam [15:0] T_XS_CYCLES    = 16'd8;

    wire [15:0] eff_t_rcd  = cfg_timing_en ? {8'd0, cfg_t_rcd} : T_RCD[15:0];
    wire [15:0] eff_t_rp   = cfg_timing_en ? {8'd0, cfg_t_rp}  : T_RP[15:0];
    wire [15:0] eff_t_ras  = cfg_timing_en ? {8'd0, cfg_t_ras} : T_RAS[15:0];
    wire [15:0] eff_t_rfc  = cfg_timing_en ? {8'd0, cfg_t_rfc} : T_RFC[15:0];
    wire [15:0] eff_t_wr   = cfg_timing_en ? {8'd0, cfg_t_wr}  : T_WR[15:0];
    wire [15:0] eff_t_refi = cfg_timing_en ? cfg_t_refi        : T_REFI[15:0];

    reg [3:0]  state;
    reg [15:0] timer;
    reg [15:0] ras_timer;
    reg [15:0] wr_rec_timer;
    reg [15:0] refresh_timer;

    reg        pending_is_write;
    reg        pre_for_refresh;
    reg        pre_for_sr;

    reg        write_active;
    reg [3:0]  write_id;
    reg [31:0] write_addr;
    reg [7:0]  write_left;
    reg        write_bad;

    reg        read_active;
    reg [3:0]  read_id;
    reg [31:0] read_addr;
    reg [7:0]  read_left;
    reg        read_bad;

    reg [31:0] command_addr;
    reg [2:0]  active_bank;
    reg [15:0] active_row;
    reg        bank_open;
    reg [15:0] error_code_r;

    wire [32:0] aw_last_addr = {1'b0, s_awaddr} + ({25'd0, s_awlen} << s_awsize);
    wire        aw_valid_burst = (s_awaddr[1:0] == 2'b00) &&
                                 (s_awsize == 3'd2) && (s_awburst == 2'b01) &&
                                 (s_awlen <= 8'd15) &&
                                 (s_awaddr >= `SOC_DDR_BASE) &&
                                 (aw_last_addr[31:0] < (`SOC_DDR_BASE + `SOC_DDR_SIZE)) &&
                                 (aw_last_addr[31:12] == s_awaddr[31:12]);

    wire [32:0] ar_last_addr = {1'b0, s_araddr} + ({25'd0, s_arlen} << s_arsize);
    wire        ar_valid_burst = (s_araddr[1:0] == 2'b00) &&
                                 (s_arsize == 3'd2) && (s_arburst == 2'b01) &&
                                 (s_arlen <= 8'd15) &&
                                 (s_araddr >= `SOC_DDR_BASE) &&
                                 (ar_last_addr[31:0] < (`SOC_DDR_BASE + `SOC_DDR_SIZE)) &&
                                 (ar_last_addr[31:12] == s_araddr[31:12]);

    // Lossless DDR4 address slicing matching SOC_DDR_SIZE = 128 MB:
    //   row  = addr[27:12] (16 bits)
    //   bank = addr[10:8]  (bg=addr[10], ba=addr[9:8])
    //   col  = {addr[11], addr[7:2]} (7 bits -> 128 words per bank-row slice)
    wire [15:0] cmd_row  = command_addr[27:12];
    wire [2:0]  cmd_bank = command_addr[10:8];
    wire [6:0]  rd_col   = {read_addr[11], read_addr[7:2]};
    wire [6:0]  wr_col   = {write_addr[11], write_addr[7:2]};

    wire controller_ready = (state == ST_READY) && !write_active &&
                            !read_active && !s_bvalid && !s_rvalid;
    wire refresh_due = refresh_req ||
                       ((!FAST_MODE) && (eff_t_refi > 16'd0) &&
                        (refresh_timer >= (eff_t_refi - 16'd1)) && controller_ready);

    assign controller_present      = 1'b1;
    assign init_done               = (state != ST_INIT) && (state != ST_FATAL);
    assign training_done           = init_done;
    assign refresh_busy            = (state == ST_REFRESH) || (state == ST_REF_WAIT) ||
                                     (state == ST_SELF_REFRESH) || (state == ST_SR_EXIT) ||
                                     ((state == ST_PRE || state == ST_PRE_WAIT) && (pre_for_refresh || pre_for_sr));
    assign self_refresh_active     = (state == ST_SELF_REFRESH) || (state == ST_SR_EXIT);
    assign fatal_error             = (state == ST_FATAL);
    assign error_code              = error_code_r;
    assign ecc_correctable_error   = 1'b0;
    assign ecc_uncorrectable_error = 1'b0;

    assign dfi_cke         = rst_n && (state != ST_SELF_REFRESH);
    assign dfi_reset_n     = rst_n;
    assign dfi_ctrlupd_req = 1'b0;

    assign s_awready = controller_ready && !refresh_due && !self_refresh_req && !dfi_phyupd_req;
    assign s_arready = controller_ready && !refresh_due && !self_refresh_req && !dfi_phyupd_req && !s_awvalid;
    assign s_wready  = (state == ST_WRITE_DATA) && write_active;

    // Separate small always block for row-hit/miss telemetry flops
    wire aw_accept_ok = (state == ST_READY) && controller_ready && !refresh_due &&
                        !dfi_phyupd_req && s_awvalid && s_awready && aw_valid_burst;
    wire ar_accept_ok = (state == ST_READY) && controller_ready && !refresh_due &&
                        !dfi_phyupd_req && !(s_awvalid && s_awready) &&
                        s_arvalid && s_arready && ar_valid_burst;
    wire aw_is_hit    = bank_open && (active_bank == s_awaddr[10:8]) &&
                        (active_row == s_awaddr[27:12]);
    wire ar_is_hit    = bank_open && (active_bank == s_araddr[10:8]) &&
                        (active_row == s_araddr[27:12]);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            last_row_hit  <= 1'b0;
            last_row_miss <= 1'b0;
        end else if (aw_accept_ok) begin
            last_row_hit  <= aw_is_hit;
            last_row_miss <= ~aw_is_hit;
        end else if (ar_accept_ok) begin
            last_row_hit  <= ar_is_hit;
            last_row_miss <= ~ar_is_hit;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state            <= ST_INIT;
            timer            <= 16'd0;
            ras_timer        <= 16'd0;
            wr_rec_timer     <= 16'd0;
            refresh_timer    <= 16'd0;
            pending_is_write <= 1'b0;
            pre_for_refresh  <= 1'b0;
            pre_for_sr       <= 1'b0;

            write_active     <= 1'b0;
            write_id         <= 4'd0;
            write_addr       <= `SOC_DDR_BASE;
            write_left       <= 8'd0;
            write_bad        <= 1'b0;

            read_active      <= 1'b0;
            read_id          <= 4'd0;
            read_addr        <= `SOC_DDR_BASE;
            read_left        <= 8'd0;
            read_bad         <= 1'b0;

            command_addr     <= `SOC_DDR_BASE;
            active_bank      <= 3'd0;
            active_row       <= 16'd0;
            bank_open        <= 1'b0;
            error_code_r     <= 16'd0;

            s_bid            <= 4'd0;
            s_bresp          <= 2'b00;
            s_bvalid         <= 1'b0;
            s_rid            <= 4'd0;
            s_rdata          <= 32'd0;
            s_rresp          <= 2'b00;
            s_rlast          <= 1'b0;
            s_rvalid         <= 1'b0;

            dfi_address      <= 17'd0;
            dfi_bank         <= 2'd0;
            dfi_bg           <= 1'b0;
            dfi_act_n        <= 1'b1;
            dfi_ras_n        <= 1'b1;
            dfi_cas_n        <= 1'b1;
            dfi_we_n         <= 1'b1;
            dfi_cs_n         <= 1'b1;
            dfi_odt          <= 1'b0;
            dfi_wrdata_en    <= 1'b0;
            dfi_wrdata       <= 32'd0;
            dfi_wrdata_mask  <= 4'hF;
            dfi_rddata_en    <= 1'b0;
            dfi_init_start   <= 1'b0;
            dfi_phyupd_ack   <= 1'b0;
        end else begin
            // Default DFI NOP/idle each cycle
            dfi_cs_n        <= 1'b1;
            dfi_act_n       <= 1'b1;
            dfi_ras_n       <= 1'b1;
            dfi_cas_n       <= 1'b1;
            dfi_we_n        <= 1'b1;
            dfi_odt         <= 1'b0;
            dfi_wrdata_en   <= 1'b0;
            dfi_wrdata_mask <= 4'hF;
            dfi_rddata_en   <= 1'b0;

            if (ras_timer > 16'd0)
                ras_timer <= ras_timer - 16'd1;
            if (wr_rec_timer > 16'd0)
                wr_rec_timer <= wr_rec_timer - 16'd1;

            if (s_bvalid && s_bready)
                s_bvalid <= 1'b0;

            if (INJECT_FATAL && (state != ST_FATAL)) begin
                state          <= ST_FATAL;
                error_code_r   <= {12'd0, ERR_FATAL};
                write_active   <= 1'b0;
                read_active    <= 1'b0;
                s_bvalid       <= 1'b0;
                s_rvalid       <= 1'b0;
                dfi_init_start <= 1'b0;
                dfi_phyupd_ack <= 1'b0;
            end else begin
                case (state)
                    ST_INIT: begin
                        dfi_init_start <= 1'b1;
                        if (dfi_init_complete) begin
                            dfi_init_start <= 1'b0;
                            refresh_timer  <= 16'd0;
                            state          <= ST_READY;
                        end
                    end

                    ST_READY: begin
                        if (controller_ready && dfi_phyupd_req) begin
                            dfi_phyupd_ack <= 1'b1;
                            state          <= ST_PHYUPD;
                        end else if (controller_ready && self_refresh_req) begin
                            if (bank_open) begin
                                pre_for_sr      <= 1'b1;
                                pre_for_refresh <= 1'b0;
                                state           <= ST_PRE;
                            end else begin
                                pre_for_sr  <= 1'b0;
                                // Issue JEDEC SRE (Self-Refresh Enter) command on entry
                                dfi_cs_n    <= 1'b0;
                                dfi_act_n   <= 1'b1;
                                dfi_ras_n   <= 1'b0;
                                dfi_cas_n   <= 1'b0;
                                dfi_we_n    <= 1'b1;
                                state       <= ST_SELF_REFRESH;
                            end
                        end else if (refresh_due) begin
                            refresh_timer <= 16'd0;
                            if (bank_open) begin
                                pre_for_refresh <= 1'b1;
                                pre_for_sr      <= 1'b0;
                                state           <= ST_PRE;
                            end else begin
                                pre_for_refresh <= 1'b0;
                                state           <= ST_REFRESH;
                            end
                        end else if (controller_ready) begin
                            if (!FAST_MODE && (eff_t_refi > 16'd0))
                                refresh_timer <= refresh_timer + 16'd1;

                            if (s_awvalid && s_awready) begin
                                write_active     <= 1'b1;
                                write_id         <= s_awid;
                                write_addr       <= s_awaddr;
                                write_left       <= s_awlen;
                                write_bad        <= !aw_valid_burst;
                                command_addr     <= s_awaddr;
                                pending_is_write <= 1'b1;
                                pre_for_refresh  <= 1'b0;
                                if (!aw_valid_burst) begin
                                    state <= ST_WRITE_DATA;
                                end else if (aw_is_hit) begin
                                    state <= ST_WRITE_DATA;
                                end else if (bank_open) begin
                                    state <= ST_PRE;
                                end else begin
                                    state <= ST_ACT;
                                end
                            end else if (s_arvalid && s_arready) begin
                                read_active      <= 1'b1;
                                read_id          <= s_arid;
                                read_addr        <= s_araddr;
                                read_left        <= s_arlen;
                                read_bad         <= !ar_valid_burst;
                                command_addr     <= s_araddr;
                                pending_is_write <= 1'b0;
                                pre_for_refresh  <= 1'b0;
                                if (!ar_valid_burst) begin
                                    s_rid    <= s_arid;
                                    s_rdata  <= 32'd0;
                                    s_rresp  <= 2'b11;
                                    s_rlast  <= (s_arlen == 8'd0);
                                    s_rvalid <= 1'b1;
                                    state    <= ST_READ_RESP;
                                end else if (ar_is_hit) begin
                                    state <= ST_READ_ISSUE;
                                end else if (bank_open) begin
                                    state <= ST_PRE;
                                end else begin
                                    state <= ST_ACT;
                                end
                            end
                        end
                    end

                    ST_PRE: begin
                        // Respect tRAS and tWR before issuing PRECHARGE
                        if ((ras_timer == 16'd0) && (wr_rec_timer == 16'd0)) begin
                            dfi_cs_n    <= 1'b0;
                            dfi_act_n   <= 1'b1;
                            dfi_ras_n   <= 1'b0;
                            dfi_cas_n   <= 1'b1;
                            dfi_we_n    <= 1'b0;
                            dfi_bg      <= active_bank[2];
                            dfi_bank    <= active_bank[1:0];
                            dfi_address <= 17'd0; // single-bank precharge
                            bank_open   <= 1'b0;
                            timer       <= (eff_t_rp > 16'd1) ? (eff_t_rp - 16'd1) : 16'd0;
                            state       <= ST_PRE_WAIT;
                        end
                    end

                    ST_PRE_WAIT: begin
                        if (timer > 16'd0) begin
                            timer <= timer - 16'd1;
                        end else if (pre_for_sr) begin
                            pre_for_sr <= 1'b0;
                            dfi_cs_n   <= 1'b0;
                            dfi_act_n  <= 1'b1;
                            dfi_ras_n  <= 1'b0;
                            dfi_cas_n  <= 1'b0;
                            dfi_we_n   <= 1'b1;
                            state      <= ST_SELF_REFRESH;
                        end else if (pre_for_refresh) begin
                            pre_for_refresh <= 1'b0;
                            state           <= ST_REFRESH;
                        end else begin
                            state <= ST_ACT;
                        end
                    end

                    ST_ACT: begin
                        dfi_cs_n    <= 1'b0;
                        dfi_act_n   <= 1'b0;
                        dfi_ras_n   <= 1'b0;
                        dfi_cas_n   <= 1'b1;
                        dfi_we_n    <= 1'b1;
                        dfi_bg      <= cmd_bank[2];
                        dfi_bank    <= cmd_bank[1:0];
                        dfi_address <= {1'b0, cmd_row};
                        active_bank <= cmd_bank;
                        active_row  <= cmd_row;
                        bank_open   <= 1'b1;
                        ras_timer   <= (eff_t_ras > 16'd0) ? eff_t_ras : 16'd1;
                        timer       <= (eff_t_rcd > 16'd1) ? (eff_t_rcd - 16'd1) : 16'd0;
                        state       <= ST_ACT_WAIT;
                    end

                    ST_ACT_WAIT: begin
                        if (timer > 16'd0) begin
                            timer <= timer - 16'd1;
                        end else begin
                            state <= pending_is_write ? ST_WRITE_DATA : ST_READ_ISSUE;
                        end
                    end

                    ST_READ_ISSUE: begin
                        // Issue DDR4 READ command + DFI read enable
                        dfi_cs_n      <= 1'b0;
                        dfi_act_n     <= 1'b1;
                        dfi_ras_n     <= 1'b1;
                        dfi_cas_n     <= 1'b0;
                        dfi_we_n      <= 1'b1;
                        dfi_bg        <= active_bank[2];
                        dfi_bank      <= active_bank[1:0];
                        dfi_address   <= {10'd0, rd_col};
                        dfi_rddata_en <= 1'b1;
                        state         <= ST_READ_WAIT;
                    end

                    ST_READ_WAIT: begin
                        if (dfi_rddata_valid) begin
                            s_rid    <= read_id;
                            s_rdata  <= dfi_rddata;
                            s_rresp  <= 2'b00;
                            s_rlast  <= (read_left == 8'd0);
                            s_rvalid <= 1'b1;
                            state    <= ST_READ_RESP;
                        end
                    end

                    ST_READ_RESP: begin
                        if (s_rvalid && s_rready) begin
                            if (read_left == 8'd0) begin
                                s_rvalid    <= 1'b0;
                                s_rlast     <= 1'b0;
                                read_active <= 1'b0;
                                state       <= ST_READY;
                            end else begin
                                read_left <= read_left - 8'd1;
                                read_addr <= read_addr + 32'd4;
                                if (read_bad) begin
                                    s_rdata  <= 32'd0;
                                    s_rresp  <= 2'b11;
                                    s_rlast  <= (read_left == 8'd1);
                                    s_rvalid <= 1'b1;
                                end else begin
                                    s_rvalid <= 1'b0;
                                    s_rlast  <= 1'b0;
                                    state    <= ST_READ_ISSUE;
                                end
                            end
                        end
                    end

                    ST_WRITE_DATA: begin
                        if (s_wvalid && s_wready) begin
                            if (!write_bad && (s_wlast == (write_left == 8'd0))) begin
                                dfi_cs_n        <= 1'b0;
                                dfi_act_n       <= 1'b1;
                                dfi_ras_n       <= 1'b1;
                                dfi_cas_n       <= 1'b0;
                                dfi_we_n        <= 1'b0;
                                dfi_odt         <= 1'b1;
                                dfi_bg          <= active_bank[2];
                                dfi_bank        <= active_bank[1:0];
                                dfi_address     <= {10'd0, wr_col};
                                dfi_wrdata_en   <= 1'b1;
                                dfi_wrdata      <= s_wdata;
                                dfi_wrdata_mask <= ~s_wstrb;
                                wr_rec_timer    <= (eff_t_wr > 16'd0) ? eff_t_wr : 16'd1;
                            end

                            if (s_wlast || (write_left == 8'd0)) begin
                                if (!write_bad && (s_wlast != (write_left == 8'd0)))
                                    error_code_r <= {12'd0, ERR_WLAST};
                                s_bid        <= write_id;
                                s_bresp      <= write_bad ? 2'b11 :
                                                ((s_wlast == (write_left == 8'd0)) ? 2'b00 : 2'b10);
                                s_bvalid     <= 1'b1;
                                write_active <= 1'b0;
                                state        <= ST_READY;
                            end else begin
                                write_left <= write_left - 8'd1;
                                write_addr <= write_addr + 32'd4;
                            end
                        end
                    end

                    ST_REFRESH: begin
                        dfi_cs_n    <= 1'b0;
                        dfi_act_n   <= 1'b1;
                        dfi_ras_n   <= 1'b0;
                        dfi_cas_n   <= 1'b0;
                        dfi_we_n    <= 1'b1;
                        dfi_address <= 17'd0;
                        timer       <= (eff_t_rfc > 16'd1) ? (eff_t_rfc - 16'd1) : 16'd0;
                        state       <= ST_REF_WAIT;
                    end

                    ST_REF_WAIT: begin
                        if (timer > 16'd0)
                            timer <= timer - 16'd1;
                        else
                            state <= ST_READY;
                    end

                    ST_SELF_REFRESH: begin
                        if (!self_refresh_req) begin
                            timer         <= (T_XS_CYCLES > 16'd1) ? (T_XS_CYCLES - 16'd1) : 16'd0;
                            refresh_timer <= 16'd0;
                            state         <= ST_SR_EXIT;
                        end
                    end

                    ST_SR_EXIT: begin
                        if (timer > 16'd0)
                            timer <= timer - 16'd1;
                        else
                            state <= ST_READY;
                    end

                    ST_PHYUPD: begin
                        if (!dfi_phyupd_req) begin
                            dfi_phyupd_ack <= 1'b0;
                            state          <= ST_READY;
                        end
                    end

                    ST_FATAL: begin
                        state <= ST_FATAL;
                    end

                    default: begin
                        state        <= ST_FATAL;
                        error_code_r <= {12'd0, ERR_FATAL};
                    end
                endcase
            end
        end
    end

endmodule
