// =============================================================================
// Module: ddr4_func_cov
// Description:
//   Comprehensive SystemVerilog Functional Coverage Collector for the
//   Commercial ASIC DDR4 IP Subsystem (Controller + PHY + DRAM).
//   Covers:
//   - All JEDEC commands (ACT, PRE, PREA, RD, RDA, WR, WRA, REF, MRS MR0..MR6,
//     ZQCL, ZQCS, SRE, SRX, PDE, PDX)
//   - Bank & Bank Group distribution, row hit vs row miss/conflict
//   - AXI4 burst lengths (1, 2, 4, 8, 16), sizes (narrow & full), unaligned
//     addresses, all ports, QoS levels, OKAY/SLVERR/DECERR responses
//   - ECC events (clean read, SBE corrected, DBE detected, RMW partial write,
//     background scrub hit)
//   - PHY training stages (wlvl, gate, rdeye, wreye, vref, vt_track) and BIST
//     (internal & IO loopback)
//   - Power & maintenance modes (FGR 1x/2x/4x, Self-Refresh, Power-Down, DFI
//     ctrlupd/phyupd/lp, page policies 0/1/2, addr map modes 0/1/2)
// =============================================================================

`timescale 1ns/1ps

module ddr4_func_cov #(
  parameter int NUM_PORTS  = 2,
  parameter int AXI_ID_W   = 4,
  parameter int AXI_ADDR_W = 32,
  parameter int AXI_DATA_W = 64,
  parameter int NUM_RANKS  = 1,
  parameter int BG_WIDTH   = 2,
  parameter int BA_WIDTH   = 2,
  parameter int ROW_WIDTH  = 16
) (
  input logic                              dfi_clk,
  input logic                              dfi_rst_n,

  // DDR4 Pin Interface
  input logic                              ddr_ck_t,
  input logic [NUM_RANKS-1:0]              ddr_cke,
  input logic [NUM_RANKS-1:0]              ddr_cs_n,
  input logic                              ddr_act_n,
  input logic [16:0]                       ddr_addr,
  input logic [BA_WIDTH-1:0]               ddr_ba,
  input logic [BG_WIDTH-1:0]               ddr_bg,
  input logic                              ddr_reset_n,

  // AXI4 Interface (packed)
  input logic [NUM_PORTS*AXI_ADDR_W-1:0]   s_axi_awaddr,
  input logic [NUM_PORTS*8-1:0]            s_axi_awlen,
  input logic [NUM_PORTS*3-1:0]            s_axi_awsize,
  input logic [NUM_PORTS*2-1:0]            s_axi_awburst,
  input logic [NUM_PORTS*4-1:0]            s_axi_awqos,
  input logic [NUM_PORTS-1:0]              s_axi_awvalid,
  input logic [NUM_PORTS-1:0]              s_axi_awready,
  input logic [NUM_PORTS*2-1:0]            s_axi_bresp,
  input logic [NUM_PORTS-1:0]              s_axi_bvalid,
  input logic [NUM_PORTS-1:0]              s_axi_bready,

  input logic [NUM_PORTS*AXI_ADDR_W-1:0]   s_axi_araddr,
  input logic [NUM_PORTS*8-1:0]            s_axi_arlen,
  input logic [NUM_PORTS*3-1:0]            s_axi_arsize,
  input logic [NUM_PORTS*2-1:0]            s_axi_arburst,
  input logic [NUM_PORTS*4-1:0]            s_axi_arqos,
  input logic [NUM_PORTS-1:0]              s_axi_arvalid,
  input logic [NUM_PORTS-1:0]              s_axi_arready,
  input logic [NUM_PORTS*2-1:0]            s_axi_rresp,
  input logic [NUM_PORTS-1:0]              s_axi_rlast,
  input logic [NUM_PORTS-1:0]              s_axi_rvalid,
  input logic [NUM_PORTS-1:0]              s_axi_rready,

  // DFI Update & Low-Power Interface
  input logic                              dfi_ctrlupd_req,
  input logic                              dfi_ctrlupd_ack,
  input logic                              dfi_phyupd_req,
  input logic                              dfi_phyupd_ack,
  input logic                              dfi_lp_ctrl_req,
  input logic                              dfi_lp_data_req,
  input logic                              dfi_lp_ack,

  // Controller Mode / ECC / Perf Taps
  input logic [1:0]                        cfg_fgr_mode,
  input logic [1:0]                        cfg_page_policy,
  input logic [1:0]                        cfg_map_mode,
  input logic                              cfg_bc4_en,
  input logic                              st_sr_active,
  input logic                              st_pd_active,
  input logic                              perf_hit_inc,
  input logic                              perf_miss_inc,
  input logic                              ecc_rd_clean_pulse,
  input logic                              ecc_sbe_pulse,
  input logic                              ecc_dbe_pulse,
  input logic                              ecc_rmw_pulse,
  input logic                              ecc_scrub_hit_pulse,

  // PHY Training / BIST Taps
  input logic [2:0]                        phy_train_stage,
  input logic                              phy_train_done,
  input logic                              phy_vt_track_en,
  input logic                              phy_bist_en,
  input logic                              phy_bist_loopback,
  input logic                              phy_bist_done,
  input logic                              phy_bist_pass
);

  localparam int NUM_BG     = (1 << BG_WIDTH);
  localparam int NUM_BA     = (1 << BA_WIDTH);
  localparam int FULL_SIZE  = $clog2(AXI_DATA_W / 8);

  // ---------------------------------------------------------------------------
  // 1. JEDEC Command & Bank/BG Covergroup
  // ---------------------------------------------------------------------------
  typedef enum logic [4:0] {
    J_DES  = 5'd0,
    J_ACT  = 5'd1,
    J_PRE  = 5'd2,
    J_PREA = 5'd3,
    J_RD   = 5'd4,
    J_RDA  = 5'd5,
    J_WR   = 5'd6,
    J_WRA  = 5'd7,
    J_REF  = 5'd8,
    J_MRS  = 5'd9,
    J_ZQCL = 5'd10,
    J_ZQCS = 5'd11,
    J_SRE  = 5'd12,
    J_SRX  = 5'd13,
    J_PDE  = 5'd14,
    J_PDX  = 5'd15
  } jedec_cmd_e;

  logic [NUM_RANKS-1:0] cke_prev;
  logic [NUM_RANKS-1:0] in_sr;
  logic [NUM_RANKS-1:0] in_pd;

  covergroup cg_jedec_cmd with function sample(
    jedec_cmd_e cmd,
    int         rk,
    int         bg,
    int         ba,
    int         mr_idx
  );
    option.per_instance = 1;

    cp_cmd: coverpoint cmd {
      bins act  = {J_ACT};
      bins pre  = {J_PRE};
      bins prea = {J_PREA};
      bins rd   = {J_RD};
      bins rda  = {J_RDA};
      bins wr   = {J_WR};
      bins wra  = {J_WRA};
      bins refc = {J_REF};
      bins mrs  = {J_MRS};
      bins zqcl = {J_ZQCL};
      bins zqcs = {J_ZQCS};
      bins sre  = {J_SRE};
      bins srx  = {J_SRX};
      bins pde  = {J_PDE};
      bins pdx  = {J_PDX};
    }

    cp_mrs_idx: coverpoint mr_idx iff (cmd == J_MRS) {
      bins mr0 = {0};
      bins mr1 = {1};
      bins mr2 = {2};
      bins mr3 = {3};
      bins mr4 = {4};
      bins mr5 = {5};
      bins mr6 = {6};
    }

    cp_bg: coverpoint bg iff (cmd inside {J_ACT, J_PRE, J_RD, J_RDA, J_WR, J_WRA}) {
      bins bgs[] = {[0:NUM_BG-1]};
    }

    cp_ba: coverpoint ba iff (cmd inside {J_ACT, J_PRE, J_RD, J_RDA, J_WR, J_WRA}) {
      bins bas[] = {[0:NUM_BA-1]};
    }

    cp_rk: coverpoint rk iff (cmd inside {J_ACT, J_RD, J_WR, J_REF}) {
      bins rks[] = {[0:NUM_RANKS-1]};
    }

    cx_bg_ba: cross cp_bg, cp_ba;
  endgroup

  cg_jedec_cmd u_cg_jedec = new();

  always @(posedge ddr_ck_t or negedge ddr_reset_n) begin
    if (!ddr_reset_n) begin
      cke_prev <= '0;
      in_sr    <= '0;
      in_pd    <= '0;
    end else begin
      for (int r = 0; r < NUM_RANKS; r++) begin
        jedec_cmd_e c;
        logic ras_n, cas_n, we_n;
        int mr_i;
        ras_n = ddr_addr[16];
        cas_n = ddr_addr[15];
        we_n  = ddr_addr[14];
        mr_i  = int'({ddr_bg[0], ddr_ba[1:0]});
        c     = J_DES;

        if (cke_prev[r] && !ddr_cke[r]) begin
          if (!ddr_cs_n[r] && ddr_act_n && {ras_n, cas_n, we_n} == 3'b001) begin
            c = J_SRE;
            in_sr[r] <= 1'b1;
          end else begin
            c = J_PDE;
            in_pd[r] <= 1'b1;
          end
        end else if (!cke_prev[r] && ddr_cke[r]) begin
          if (in_sr[r]) begin
            c = J_SRX;
            in_sr[r] <= 1'b0;
          end else if (in_pd[r]) begin
            c = J_PDX;
            in_pd[r] <= 1'b0;
          end
        end else if (cke_prev[r] && ddr_cke[r] && !ddr_cs_n[r]) begin
          if (!ddr_act_n) c = J_ACT;
          else case ({ras_n, cas_n, we_n})
            3'b000: c = J_MRS;
            3'b001: c = J_REF;
            3'b010: c = ddr_addr[10] ? J_PREA : J_PRE;
            3'b100: c = ddr_addr[10] ? J_WRA  : J_WR;
            3'b101: c = ddr_addr[10] ? J_RDA  : J_RD;
            3'b110: c = ddr_addr[10] ? J_ZQCL : J_ZQCS;
            default: c = J_DES;
          endcase
        end

        if (c != J_DES) begin
          u_cg_jedec.sample(c, r, int'(ddr_bg), int'(ddr_ba), mr_i);
        end
        cke_prev[r] <= ddr_cke[r];
      end
    end
  end

  // ---------------------------------------------------------------------------
  // 2. Row Hit vs Row Miss/Conflict Covergroup
  // ---------------------------------------------------------------------------
  covergroup cg_row_hit_miss @(posedge dfi_clk);
    option.per_instance = 1;
    cp_row_hit:  coverpoint perf_hit_inc  iff (dfi_rst_n) { bins hit  = {1'b1}; }
    cp_row_miss: coverpoint perf_miss_inc iff (dfi_rst_n) { bins miss = {1'b1}; }
  endgroup
  cg_row_hit_miss u_cg_row = new();

  // ---------------------------------------------------------------------------
  // 3. AXI4 Traffic Covergroup
  // ---------------------------------------------------------------------------
  covergroup cg_axi_req with function sample(
    bit         is_wr,
    int         port_idx,
    logic [7:0] len,
    logic [2:0] size,
    logic [1:0] burst,
    logic [3:0] qos,
    bit         unaligned
  );
    option.per_instance = 1;

    cp_dir: coverpoint is_wr {
      bins rd = {1'b0};
      bins wr = {1'b1};
    }

    cp_port: coverpoint port_idx {
      bins ports[] = {[0:NUM_PORTS-1]};
    }

    cp_len: coverpoint len {
      bins len_1  = {8'd0};
      bins len_2  = {8'd1};
      bins len_4  = {8'd3};
      bins len_8  = {8'd7};
      bins len_16 = {8'd15};
      bins other  = default;
    }

    cp_size: coverpoint size {
      bins narrow_1b = {3'd0};
      bins narrow_2b = {3'd1};
      bins narrow_4b = {3'd2};
      bins full_bus  = {FULL_SIZE[2:0]};
    }

    cp_unaligned: coverpoint unaligned {
      bins aligned   = {1'b0};
      bins unaligned = {1'b1};
    }

    cp_qos: coverpoint qos {
      bins low  = {[4'd0:4'd3]};
      bins mid  = {[4'd4:4'd11]};
      bins high = {[4'd12:4'd15]};
    }

    cp_burst: coverpoint burst {
      bins fixed = {2'b00};
      bins incr  = {2'b01};
      bins wrap  = {2'b10};
    }

    cx_dir_port: cross cp_dir, cp_port;
  endgroup

  covergroup cg_axi_resp with function sample(
    bit         is_wr,
    logic [1:0] resp
  );
    option.per_instance = 1;
    cp_dir: coverpoint is_wr {
      bins rd = {1'b0};
      bins wr = {1'b1};
    }
    cp_resp: coverpoint resp {
      bins okay   = {2'b00};
      bins slverr = {2'b10};
      bins decerr = {2'b11};
    }
    cx_dir_resp: cross cp_dir, cp_resp;
  endgroup

  cg_axi_req  u_cg_axi_req  = new();
  cg_axi_resp u_cg_axi_resp = new();

  always @(posedge dfi_clk) begin
    if (dfi_rst_n) begin
      for (int p = 0; p < NUM_PORTS; p++) begin
        if (s_axi_awvalid[p] && s_axi_awready[p]) begin
          logic [AXI_ADDR_W-1:0] a;
          logic [2:0] sz;
          bit unal;
          a    = s_axi_awaddr[p*AXI_ADDR_W +: AXI_ADDR_W];
          sz   = s_axi_awsize[p*3 +: 3];
          unal = ((a & ((1 << sz) - 1)) != 0);
          u_cg_axi_req.sample(
            1'b1, p,
            s_axi_awlen[p*8 +: 8],
            sz,
            s_axi_awburst[p*2 +: 2],
            s_axi_awqos[p*4 +: 4],
            unal
          );
        end
        if (s_axi_arvalid[p] && s_axi_arready[p]) begin
          logic [AXI_ADDR_W-1:0] a;
          logic [2:0] sz;
          bit unal;
          a    = s_axi_araddr[p*AXI_ADDR_W +: AXI_ADDR_W];
          sz   = s_axi_arsize[p*3 +: 3];
          unal = ((a & ((1 << sz) - 1)) != 0);
          u_cg_axi_req.sample(
            1'b0, p,
            s_axi_arlen[p*8 +: 8],
            sz,
            s_axi_arburst[p*2 +: 2],
            s_axi_arqos[p*4 +: 4],
            unal
          );
        end
        if (s_axi_bvalid[p] && s_axi_bready[p]) begin
          u_cg_axi_resp.sample(1'b1, s_axi_bresp[p*2 +: 2]);
        end
        if (s_axi_rvalid[p] && s_axi_rready[p] && s_axi_rlast[p]) begin
          u_cg_axi_resp.sample(1'b0, s_axi_rresp[p*2 +: 2]);
        end
      end
    end
  end

  // ---------------------------------------------------------------------------
  // 4. ECC & RAS Covergroup
  // ---------------------------------------------------------------------------
  covergroup cg_ecc @(posedge dfi_clk);
    option.per_instance = 1;
    cp_clean:     coverpoint ecc_rd_clean_pulse  iff (dfi_rst_n) { bins hit = {1'b1}; }
    cp_sbe:       coverpoint ecc_sbe_pulse       iff (dfi_rst_n) { bins hit = {1'b1}; }
    cp_dbe:       coverpoint ecc_dbe_pulse       iff (dfi_rst_n) { bins hit = {1'b1}; }
    cp_rmw:       coverpoint ecc_rmw_pulse       iff (dfi_rst_n) { bins hit = {1'b1}; }
    cp_scrub_hit: coverpoint ecc_scrub_hit_pulse iff (dfi_rst_n) { bins hit = {1'b1}; }
  endgroup
  cg_ecc u_cg_ecc = new();

  // ---------------------------------------------------------------------------
  // 5. PHY Training & BIST Covergroup
  // ---------------------------------------------------------------------------
  covergroup cg_phy_train_bist @(posedge dfi_clk);
    option.per_instance = 1;
    cp_stage: coverpoint phy_train_stage iff (dfi_rst_n) {
      bins idle_done = {3'd0};
      bins wlvl      = {3'd1};
      bins gate      = {3'd2};
      bins rdeye     = {3'd3};
      bins wreye     = {3'd4};
      bins vref      = {3'd5};
    }
    cp_train_done: coverpoint phy_train_done iff (dfi_rst_n) {
      bins done = {1'b1};
    }
    cp_vt_track: coverpoint phy_vt_track_en iff (dfi_rst_n) {
      bins enabled = {1'b1};
    }
    cp_bist_mode: coverpoint {phy_bist_done, phy_bist_pass, phy_bist_loopback} iff (dfi_rst_n && phy_bist_en) {
      bins bist_int_pass = {3'b110};
      bins bist_io_pass  = {3'b111};
    }
  endgroup
  cg_phy_train_bist u_cg_phy = new();

  // ---------------------------------------------------------------------------
  // 6. Power, Maintenance, DFI & Config Modes Covergroup
  // ---------------------------------------------------------------------------
  covergroup cg_power_maint @(posedge dfi_clk);
    option.per_instance = 1;
    cp_fgr: coverpoint cfg_fgr_mode iff (dfi_rst_n) {
      bins fgr_1x = {2'd0};
      bins fgr_2x = {2'd1};
      bins fgr_4x = {2'd2};
    }
    cp_page_policy: coverpoint cfg_page_policy iff (dfi_rst_n) {
      bins open     = {2'd0};
      bins closed   = {2'd1};
      bins adaptive = {2'd2};
    }
    cp_addr_map: coverpoint cfg_map_mode iff (dfi_rst_n) {
      bins mode0 = {2'd0};
      bins mode1 = {2'd1};
      bins mode2 = {2'd2};
    }
    cp_bc4: coverpoint cfg_bc4_en iff (dfi_rst_n) {
      bins bl8 = {1'b0};
      bins bc4 = {1'b1};
    }
    cp_sr: coverpoint st_sr_active iff (dfi_rst_n) {
      bins active = {1'b1};
    }
    cp_pd: coverpoint st_pd_active iff (dfi_rst_n) {
      bins active = {1'b1};
    }
    cp_ctrlupd: coverpoint (dfi_ctrlupd_req && dfi_ctrlupd_ack) iff (dfi_rst_n) {
      bins handshake = {1'b1};
    }
    cp_phyupd: coverpoint (dfi_phyupd_req && dfi_phyupd_ack) iff (dfi_rst_n) {
      bins handshake = {1'b1};
    }
    cp_lp: coverpoint ((dfi_lp_ctrl_req || dfi_lp_data_req) && dfi_lp_ack) iff (dfi_rst_n) {
      bins handshake = {1'b1};
    }
  endgroup
  cg_power_maint u_cg_power = new();

endmodule
