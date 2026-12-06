// =============================================================================
// File Name: axi_security_firewall.v
// Design:    Synthesizable AXI4 Security Firewall / Bus Memory Protection Unit
// Description:
//   Inline AXI4 security filter that enforces per-region Read/Write/Privileged
//   access permissions (checking AXI4 AWPROT/ARPROT[1:0]) before forwarding
//   transactions downstream. Unauthorized transactions are cleanly terminated
//   with AXI4 SLVERR (2'b10), logged in violation registers, and raise
//   `sec_viol_irq` without ever reaching the protected slave.
// =============================================================================

module axi_security_firewall #(
    parameter integer IDW = 4,
    parameter integer AW  = 32,
    parameter integer DW  = 32
) (
    input  wire             clk,
    input  wire             rst_n,

    // Protected Region Configuration (e.g., Crypto / eFuse / Secure SRAM window)
    input  wire             region_en,
    input  wire [AW-1:0]    region_base,
    input  wire [AW-1:0]    region_limit,     // inclusive end address
    input  wire             require_priv,     // 1 = require AxPROT[0]==1 (privileged)
    input  wire             require_secure,   // 1 = require AxPROT[1]==0 (secure)
    input  wire             deny_write,       // 1 = read-only region
    input  wire             viol_clr,         // 1-cycle pulse to clear violation irq

    // Violation Telemetry
    output reg              sec_viol_irq,
    output reg  [AW-1:0]    viol_addr,
    output reg  [IDW-1:0]   viol_id,
    output reg              viol_is_write,

    // Upstream AXI4 Slave
    input  wire [IDW-1:0]   s_awid,
    input  wire [AW-1:0]    s_awaddr,
    input  wire [7:0]       s_awlen,
    input  wire [2:0]       s_awsize,
    input  wire [1:0]       s_awburst,
    input  wire [2:0]       s_awprot,
    input  wire             s_awvalid,
    output wire             s_awready,

    input  wire [DW-1:0]    s_wdata,
    input  wire [(DW/8)-1:0] s_wstrb,
    input  wire             s_wlast,
    input  wire             s_wvalid,
    output wire             s_wready,

    output wire [IDW-1:0]   s_bid,
    output wire [1:0]       s_bresp,
    output wire             s_bvalid,
    input  wire             s_bready,

    input  wire [IDW-1:0]   s_arid,
    input  wire [AW-1:0]    s_araddr,
    input  wire [7:0]       s_arlen,
    input  wire [2:0]       s_arsize,
    input  wire [1:0]       s_arburst,
    input  wire [2:0]       s_arprot,
    input  wire             s_arvalid,
    output wire             s_arready,

    output wire [IDW-1:0]   s_rid,
    output wire [DW-1:0]    s_rdata,
    output wire [1:0]       s_rresp,
    output wire             s_rlast,
    output wire             s_rvalid,
    input  wire             s_rready,

    // Downstream AXI4 Master
    output wire [IDW-1:0]   m_awid,
    output wire [AW-1:0]    m_awaddr,
    output wire [7:0]       m_awlen,
    output wire [2:0]       m_awsize,
    output wire [1:0]       m_awburst,
    output wire [2:0]       m_awprot,
    output wire             m_awvalid,
    input  wire             m_awready,

    output wire [DW-1:0]    m_wdata,
    output wire [(DW/8)-1:0] m_wstrb,
    output wire             m_wlast,
    output wire             m_wvalid,
    input  wire             m_wready,

    input  wire [IDW-1:0]   m_bid,
    input  wire [1:0]       m_bresp,
    input  wire             m_bvalid,
    output wire             m_bready,

    output wire [IDW-1:0]   m_arid,
    output wire [AW-1:0]    m_araddr,
    output wire [7:0]       m_arlen,
    output wire [2:0]       m_arsize,
    output wire [1:0]       m_arburst,
    output wire [2:0]       m_arprot,
    output wire             m_arvalid,
    input  wire             m_arready,

    input  wire [IDW-1:0]   m_rid,
    input  wire [DW-1:0]    m_rdata,
    input  wire [1:0]       m_rresp,
    input  wire             m_rlast,
    input  wire             m_rvalid,
    output wire             m_rready
);

    wire _unused_prot = &{1'b0, s_awprot[2], s_arprot[2]};

    // Permission checks
    wire aw_in_reg = region_en && (s_awaddr >= region_base) && (s_awaddr <= region_limit);
    wire aw_denied = aw_in_reg && (deny_write ||
                                   (require_priv   && !s_awprot[0]) ||
                                   (require_secure &&  s_awprot[1]));

    wire ar_in_reg = region_en && (s_araddr >= region_base) && (s_araddr <= region_limit);
    wire ar_denied = ar_in_reg && ((require_priv   && !s_arprot[0]) ||
                                   (require_secure &&  s_arprot[1]));

    // ---- Write Path Firewall FSM ----
    localparam [1:0] W_PASS   = 2'd0;
    localparam [1:0] W_SINK_W = 2'd1;
    localparam [1:0] W_ERR_B  = 2'd2;

    reg [1:0]     w_state;
    reg [IDW-1:0] w_err_id;

    assign m_awid    = s_awid;
    assign m_awaddr  = s_awaddr;
    assign m_awlen   = s_awlen;
    assign m_awsize  = s_awsize;
    assign m_awburst = s_awburst;
    assign m_awprot  = s_awprot;
    assign m_awvalid = (w_state == W_PASS) && s_awvalid && !aw_denied;
    assign s_awready = (w_state == W_PASS) ? (aw_denied ? 1'b1 : m_awready) : 1'b0;

    assign m_wdata   = s_wdata;
    assign m_wstrb   = s_wstrb;
    assign m_wlast   = s_wlast;
    assign m_wvalid  = (w_state == W_PASS) && s_wvalid;
    assign s_wready  = (w_state == W_SINK_W) ? 1'b1 : ((w_state == W_PASS) ? m_wready : 1'b0);

    assign s_bid     = (w_state == W_ERR_B) ? w_err_id : m_bid;
    assign s_bresp   = (w_state == W_ERR_B) ? 2'b10    : m_bresp;
    assign s_bvalid  = (w_state == W_ERR_B) ? 1'b1     : m_bvalid;
    assign m_bready  = (w_state == W_ERR_B) ? 1'b0     : s_bready;

    // ---- Read Path Firewall FSM ----
    localparam [1:0] R_PASS  = 2'd0;
    localparam [1:0] R_ERR_R = 2'd1;

    reg [1:0]     r_state;
    reg [IDW-1:0] r_err_id;
    reg [7:0]     r_err_cnt;

    assign m_arid    = s_arid;
    assign m_araddr  = s_araddr;
    assign m_arlen   = s_arlen;
    assign m_arsize  = s_arsize;
    assign m_arburst = s_arburst;
    assign m_arprot  = s_arprot;
    assign m_arvalid = (r_state == R_PASS) && s_arvalid && !ar_denied;
    assign s_arready = (r_state == R_PASS) ? (ar_denied ? 1'b1 : m_arready) : 1'b0;

    assign s_rid     = (r_state == R_ERR_R) ? r_err_id  : m_rid;
    assign s_rdata   = (r_state == R_ERR_R) ? {DW{1'b0}} : m_rdata;
    assign s_rresp   = (r_state == R_ERR_R) ? 2'b10     : m_rresp;
    assign s_rlast   = (r_state == R_ERR_R) ? (r_err_cnt == 8'd0) : m_rlast;
    assign s_rvalid  = (r_state == R_ERR_R) ? 1'b1      : m_rvalid;
    assign m_rready  = (r_state == R_ERR_R) ? 1'b0      : s_rready;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            w_state       <= W_PASS;
            w_err_id      <= {IDW{1'b0}};
            r_state       <= R_PASS;
            r_err_id      <= {IDW{1'b0}};
            r_err_cnt     <= 8'd0;
            sec_viol_irq  <= 1'b0;
            viol_addr     <= {AW{1'b0}};
            viol_id       <= {IDW{1'b0}};
            viol_is_write <= 1'b0;
        end else begin
            if (viol_clr) begin
                sec_viol_irq <= 1'b0;
            end

            case (w_state)
                W_PASS: begin
                    if (s_awvalid && aw_denied) begin
                        w_err_id      <= s_awid;
                        sec_viol_irq  <= 1'b1;
                        viol_addr     <= s_awaddr;
                        viol_id       <= s_awid;
                        viol_is_write <= 1'b1;
                        w_state       <= W_SINK_W;
                    end
                end
                W_SINK_W: begin
                    if (s_wvalid && s_wlast) begin
                        w_state <= W_ERR_B;
                    end
                end
                W_ERR_B: begin
                    if (s_bready) begin
                        w_state <= W_PASS;
                    end
                end
                default: w_state <= W_PASS;
            endcase

            case (r_state)
                R_PASS: begin
                    if (s_arvalid && ar_denied) begin
                        r_err_id      <= s_arid;
                        r_err_cnt     <= s_arlen;
                        sec_viol_irq  <= 1'b1;
                        viol_addr     <= s_araddr;
                        viol_id       <= s_arid;
                        viol_is_write <= 1'b0;
                        r_state       <= R_ERR_R;
                    end
                end
                R_ERR_R: begin
                    if (s_rready) begin
                        if (r_err_cnt == 8'd0) begin
                            r_state <= R_PASS;
                        end else begin
                            r_err_cnt <= r_err_cnt - 8'd1;
                        end
                    end
                end
                default: r_state <= R_PASS;
            endcase
        end
    end

endmodule
