// =============================================================================
// Module: dfi4_protocol_sva
// Description:
//   SystemVerilog Assertions (SVA) & functional coverage module for DFI 4.0
//   1:4 frequency-ratio interface protocol verification.
//   Checks:
//   - dfi_init_start / dfi_init_complete handshake
//   - dfi_ctrlupd_req/ack & dfi_phyupd_req/ack handshakes and mutual exclusion
//   - No DRAM commands or data enables during dfi_phyupd_ack
//   - dfi_lp_ctrl_req / dfi_lp_data_req / dfi_lp_ack handshake & quiescence
//   - dfi_wrdata_en / dfi_rddata_en pulse validity & known values
//   - dfi_rddata_valid bounded response after dfi_rddata_en & phase balance
//   - Functional coverage for DFI 4.0 operations
// =============================================================================

`timescale 1ps/1ps

module dfi4_protocol_sva #(
  parameter int PHY_DQ_W      = 40,
  parameter int PHY_DM_W      = 5,
  parameter int NUM_RANKS     = 1,
  parameter int BG_WIDTH      = 2,
  parameter int BA_WIDTH      = 2,
  parameter int MAX_RDLAT_DFI = 32
) (
  input logic                    dfi_clk,
  input logic                    dfi_rst_n,

  // Control / Command Interface (4 phases packed {p3, p2, p1, p0})
  input logic [4*17-1:0]         dfi_address,
  input logic [4*BA_WIDTH-1:0]   dfi_bank,
  input logic [4*BG_WIDTH-1:0]   dfi_bg,
  input logic [3:0]              dfi_act_n,
  input logic [3:0]              dfi_ras_n,
  input logic [3:0]              dfi_cas_n,
  input logic [3:0]              dfi_we_n,
  input logic [4*NUM_RANKS-1:0]  dfi_cs_n,
  input logic [4*NUM_RANKS-1:0]  dfi_cke,
  input logic [4*NUM_RANKS-1:0]  dfi_odt,
  input logic [3:0]              dfi_reset_n,

  // Write Data Interface
  input logic [3:0]              dfi_wrdata_en,
  input logic [8*PHY_DQ_W-1:0]   dfi_wrdata,
  input logic [8*PHY_DM_W-1:0]   dfi_wrdata_mask,

  // Read Data Interface
  input logic [3:0]              dfi_rddata_en,
  input logic [8*PHY_DQ_W-1:0]   dfi_rddata,
  input logic [3:0]              dfi_rddata_valid,

  // Update, Status, Low-Power & Parity Interface
  input logic                    dfi_init_start,
  input logic                    dfi_init_complete,
  input logic                    dfi_ctrlupd_req,
  input logic                    dfi_ctrlupd_ack,
  input logic                    dfi_phyupd_req,
  input logic [1:0]              dfi_phyupd_type,
  input logic                    dfi_phyupd_ack,
  input logic                    dfi_lp_ctrl_req,
  input logic                    dfi_lp_data_req,
  input logic [3:0]              dfi_lp_wakeup,
  input logic                    dfi_lp_ack,
  input logic [NUM_RANKS-1:0]    dfi_dram_clk_disable,
  input logic [3:0]              dfi_parity_in,
  input logic                    dfi_alert_n
);

  // ---------------------------------------------------------------------------
  // Auxiliary Helper Logic
  // ---------------------------------------------------------------------------
  wire all_cs_deselected = (dfi_cs_n === {4*NUM_RANKS{1'b1}});
  wire lp_any_req        = dfi_lp_ctrl_req || dfi_lp_data_req;

  // Check that a 4-bit phase enable vector has no non-contiguous 1-0-1 holes
  function automatic logic is_valid_phase_mask(input logic [3:0] mask);
    case (mask)
      4'b0000,
      4'b0001, 4'b0010, 4'b0100, 4'b1000,
      4'b0011, 4'b0110, 4'b1100,
      4'b0111, 4'b1110,
      4'b1111: return 1'b1;
      default: return 1'b0;
    endcase
  endfunction

  wire wrdata_en_valid_pat    = is_valid_phase_mask(dfi_wrdata_en);
  wire rddata_en_valid_pat    = is_valid_phase_mask(dfi_rddata_en);
  wire rddata_valid_valid_pat = is_valid_phase_mask(dfi_rddata_valid);

  // Track outstanding read data phases (dfi_rddata_en vs dfi_rddata_valid)
  int outstanding_rd_phases;
  always_ff @(posedge dfi_clk or negedge dfi_rst_n) begin
    if (!dfi_rst_n) begin
      outstanding_rd_phases <= 0;
    end else begin
      outstanding_rd_phases <= outstanding_rd_phases
                               + int'($countones(dfi_rddata_en))
                               - int'($countones(dfi_rddata_valid));
    end
  end

  // ---------------------------------------------------------------------------
  // 1. DFI Initialization Handshake (dfi_init_start / dfi_init_complete)
  // ---------------------------------------------------------------------------
  a_init_start_hold: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    (dfi_init_start && !dfi_init_complete) |=> dfi_init_start
  ) else $error("[DFI4_SVA][%0t] dfi_init_start deasserted before dfi_init_complete", $time);

  a_init_complete_stable: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    (dfi_init_complete && !dfi_init_start) |=> (dfi_init_complete || dfi_init_start)
  ) else $error("[DFI4_SVA][%0t] dfi_init_complete dropped without dfi_init_start", $time);

  a_init_known: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    (!$isunknown(dfi_init_start) && !$isunknown(dfi_init_complete))
  ) else $error("[DFI4_SVA][%0t] X/Z on dfi_init_start or dfi_init_complete", $time);

  // ---------------------------------------------------------------------------
  // 2. Update Interface: ctrlupd / phyupd Handshake & Mutual Exclusion
  // ---------------------------------------------------------------------------
  a_upd_ack_mutex: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    !(dfi_ctrlupd_ack && dfi_phyupd_ack)
  ) else $error("[DFI4_SVA][%0t] dfi_ctrlupd_ack and dfi_phyupd_ack asserted simultaneously", $time);

  a_ctrlupd_req_phyupd_ack_mutex: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    !(dfi_ctrlupd_req && dfi_phyupd_ack)
  ) else $error("[DFI4_SVA][%0t] dfi_ctrlupd_req and dfi_phyupd_ack asserted simultaneously", $time);

  a_ctrlupd_ack_requires_req: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    dfi_ctrlupd_ack |-> dfi_ctrlupd_req
  ) else $error("[DFI4_SVA][%0t] dfi_ctrlupd_ack asserted without dfi_ctrlupd_req", $time);

  a_phyupd_ack_requires_req: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    dfi_phyupd_ack |-> dfi_phyupd_req
  ) else $error("[DFI4_SVA][%0t] dfi_phyupd_ack asserted without dfi_phyupd_req", $time);

  a_phyupd_req_hold: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    (dfi_phyupd_req && !dfi_phyupd_ack) |=> dfi_phyupd_req
  ) else $error("[DFI4_SVA][%0t] dfi_phyupd_req dropped before dfi_phyupd_ack", $time);

  a_phyupd_type_stable: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    (dfi_phyupd_req && $past(dfi_phyupd_req)) |-> $stable(dfi_phyupd_type)
  ) else $error("[DFI4_SVA][%0t] dfi_phyupd_type changed while dfi_phyupd_req active", $time);

  // ---------------------------------------------------------------------------
  // 3. No Commands or Data Enables During dfi_phyupd_ack
  // ---------------------------------------------------------------------------
  a_no_cmd_during_phyupd_ack: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    dfi_phyupd_ack |-> all_cs_deselected
  ) else $error("[DFI4_SVA][%0t] DRAM command issued (dfi_cs_n=%b) during dfi_phyupd_ack", $time, dfi_cs_n);

  a_no_data_during_phyupd_ack: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    dfi_phyupd_ack |-> (dfi_wrdata_en == 4'b0000 && dfi_rddata_en == 4'b0000)
  ) else $error("[DFI4_SVA][%0t] dfi_wrdata_en/dfi_rddata_en active during dfi_phyupd_ack", $time);

  // ---------------------------------------------------------------------------
  // 4. Low-Power Interface Handshake (dfi_lp_ctrl_req / dfi_lp_data_req / dfi_lp_ack)
  // ---------------------------------------------------------------------------
  a_lp_ack_requires_req: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    dfi_lp_ack |-> lp_any_req
  ) else $error("[DFI4_SVA][%0t] dfi_lp_ack asserted without dfi_lp_ctrl_req or dfi_lp_data_req", $time);

  a_lp_wakeup_known: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    lp_any_req |-> !$isunknown(dfi_lp_wakeup)
  ) else $error("[DFI4_SVA][%0t] dfi_lp_wakeup is X/Z while LP request active", $time);

  a_lp_ctrl_quiescent: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    (dfi_lp_ack && dfi_lp_ctrl_req) |-> all_cs_deselected
  ) else $error("[DFI4_SVA][%0t] DRAM command issued during LP control acknowledge", $time);

  a_lp_data_quiescent: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    (dfi_lp_ack && dfi_lp_data_req) |-> (dfi_wrdata_en == 4'b0000 && dfi_rddata_en == 4'b0000)
  ) else $error("[DFI4_SVA][%0t] Data enable active during LP data acknowledge", $time);

  // ---------------------------------------------------------------------------
  // 5. Write / Read Data Enable Pulse Validity
  // ---------------------------------------------------------------------------
  a_wrdata_en_known: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    !$isunknown(dfi_wrdata_en)
  ) else $error("[DFI4_SVA][%0t] dfi_wrdata_en contains X/Z (%b)", $time, dfi_wrdata_en);

  a_rddata_en_known: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    !$isunknown(dfi_rddata_en)
  ) else $error("[DFI4_SVA][%0t] dfi_rddata_en contains X/Z (%b)", $time, dfi_rddata_en);

  a_rddata_valid_known: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    !$isunknown(dfi_rddata_valid)
  ) else $error("[DFI4_SVA][%0t] dfi_rddata_valid contains X/Z (%b)", $time, dfi_rddata_valid);

  a_wrdata_en_valid_pattern: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    wrdata_en_valid_pat
  ) else $error("[DFI4_SVA][%0t] Invalid non-contiguous dfi_wrdata_en pattern: %b", $time, dfi_wrdata_en);

  a_rddata_en_valid_pattern: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    rddata_en_valid_pat
  ) else $error("[DFI4_SVA][%0t] Invalid non-contiguous dfi_rddata_en pattern: %b", $time, dfi_rddata_en);

  a_rddata_valid_pattern: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    rddata_valid_valid_pat
  ) else $error("[DFI4_SVA][%0t] Invalid non-contiguous dfi_rddata_valid pattern: %b", $time, dfi_rddata_valid);

  // ---------------------------------------------------------------------------
  // 6. dfi_rddata_valid Bounded Response After dfi_rddata_en & Balance Check
  // ---------------------------------------------------------------------------
  a_rddata_valid_bounded: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    (|dfi_rddata_en) |-> ##[1:MAX_RDLAT_DFI] (|dfi_rddata_valid)
  ) else $error("[DFI4_SVA][%0t] No dfi_rddata_valid within %0d DFI cycles of dfi_rddata_en", $time, MAX_RDLAT_DFI);

  a_rddata_valid_no_underflow: assert property (
    @(posedge dfi_clk) disable iff (!dfi_rst_n)
    (|dfi_rddata_valid) |-> ((outstanding_rd_phases + int'($countones(dfi_rddata_en))) >= int'($countones(dfi_rddata_valid)))
  ) else $error("[DFI4_SVA][%0t] Spurious dfi_rddata_valid exceeding outstanding dfi_rddata_en phases", $time);

  // ---------------------------------------------------------------------------
  // 7. Functional Coverage
  // ---------------------------------------------------------------------------
  c_dfi_init_done:    cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) $rose(dfi_init_complete));
  c_dfi_ctrlupd:      cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) dfi_ctrlupd_req && dfi_ctrlupd_ack);
  c_dfi_phyupd:       cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) dfi_phyupd_req && dfi_phyupd_ack);
  c_dfi_lp_ctrl:      cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) dfi_lp_ctrl_req && dfi_lp_ack);
  c_dfi_lp_data:      cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) dfi_lp_data_req && dfi_lp_ack);
  c_dfi_wr_bl8:       cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) dfi_wrdata_en == 4'b1111);
  c_dfi_wr_bc4:       cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) ($countones(dfi_wrdata_en) == 2));
  c_dfi_rd_bl8:       cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) dfi_rddata_en == 4'b1111);
  c_dfi_rd_bc4:       cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) ($countones(dfi_rddata_en) == 2));
  c_dfi_rd_valid_bl8: cover property (@(posedge dfi_clk) disable iff (!dfi_rst_n) dfi_rddata_valid == 4'b1111);

endmodule
