# CDC Waivers & Engineering Review Ledger

This ledger records all reviewed SpyGlass CDC (`cdc/cdc_verify_struct` and
`cdc/cdc_verify`) warnings on `soc_top` (`tb/cdc/soc_top.sgdc`,
`tb/cdc/spyglass_cdc.tcl`). Both CDC goals currently report **0 ERROR / 0 FATAL**
and **0 failed** functional CDC properties (`Ac_report01`: 5 implicit properties
analyzed, 0 failed, 5 partially proved).

Every entry below documents the exact crossing, tool rule, architectural
protocol guarantee, owner, and removal/expiration condition.

---

## W-CDC-01 — JTAG `rdata_ack_tog` Fast-to-Slow Pulse-Hold (`Ac_cdc01a`, Partially-Proved)

- **Tool / Goal / Rule**: Synopsys SpyGlass `cdc/cdc_verify` — `Ac_cdc01a` (Warning, `Data hold check: Partially-Proved`)
- **Crossing**: `soc_top.clk` (fast, 100 MHz / 10 ns) → `soc_top.tck` (slow, 10 MHz / 100 ns)
- **Source → Destination**:
  `rtl/perips/jtag_debug_top.v` (`rdata_ack_tog`) → `rtl/clock/sync_2ff.v:28` (`u_jtag_ack_sync.sync_r[0]`)
- **Rationale**:
  `rdata_ack_tog` is a toggle-handshake signal (not a single-cycle pulse): the
  `clk` domain toggles `rdata_ack_tog` strictly once per completed AXI debug
  transaction after receiving a synchronized `cmd_req_tog` edge from `tck`, and
  holds `rdata_ack_tog` stable until the JTAG host shifts in a new 65-bit
  `SHIFT_DR` command and asserts `UPDATE_DR` (at least 65+ `tck` cycles later).
  Under the closed-loop toggle handshake (`req_tog` → AXI completion →
  `ack_tog`), `rdata_ack_tog` remains stable for far longer than `2 * T_tck`, so
  no toggle edge can be lost. SpyGlass reports `Partially-Proved` only because
  the formal engine is bounded without an explicit JTAG TAP protocol assumption
  constraining `tms`/`tdi` shift-cycle spacing.
- **Owner**: Frontend RTL / Debug Subsystem
- **Expiration / Removal Condition**:
  Re-verify if `jtag_debug_top.v` is changed to pipeline back-to-back debug
  commands without waiting for `SHIFT_DR` turnaround, or if `f_clk < 2 * f_tck`.

---

## W-CDC-02 — JTAG Command Payload DMUX Enable Sequencing (`Ac_datahold01a` × 3, Partially-Proved)

- **Tool / Goal / Rule**: Synopsys SpyGlass `cdc/cdc_verify` — `Ac_datahold01a` (Warning × 3, `Data-enable sequencing check: Partially-Proved`)
- **Crossing**: `soc_top.tck` (10 MHz) → `soc_top.clk` (100 MHz)
- **Source → Destination** (`rtl/perips/jtag_debug_top.v:270-272`):
  1. `cmd_is_write` → `cmd_is_write_q`
  2. `axi_addr[31:0]` → `axi_addr_q[31:0]`
  3. `axi_wdata[31:0]` → `axi_wdata_q[31:0]`
- **Rationale**:
  In `rtl/perips/jtag_debug_top.v`, `cmd_is_write`, `axi_addr`, and `axi_wdata`
  are launched together in the `tck` domain on `UPDATE_DR` alongside toggling
  `cmd_req_tog`. In the `clk` domain, `cmd_req_tog` passes through 2-FF
  synchronizer `u_jtag_req_sync` and edge detector `cmd_req_pulse` before
  enabling the pure DMUX capture stage (`cmd_is_write_q`, `axi_addr_q`,
  `axi_wdata_q`). Because `tck` is slow relative to `clk` and the TAP state
  machine must traverse `RUN_TEST_IDLE`/`SELECT_DR`/`CAPTURE_DR`/`SHIFT_DR`
  (≥ 65 `tck` cycles) before the next `UPDATE_DR`, the source payload registers
  are guaranteed static throughout the `clk`-domain capture window. SpyGlass
  verifies the DMUX structure cleanly (`Ac_unsync02 = 0`) and marks the formal
  data-stability check `Partially-Proved` due to unconstrained primary TAP pins
  (`tms`/`tdi`).
- **Owner**: Frontend RTL / Debug Subsystem
- **Expiration / Removal Condition**:
  Re-verify if `jtag_debug_top.v` allows `UPDATE_DR` payload updates while a
  previous `cmd_req_tog` is still in flight.

---

## W-CDC-03 — JTAG Read-Data Return DMUX Enable Sequencing (`Ac_datahold01a` × 1, Partially-Proved)

- **Tool / Goal / Rule**: Synopsys SpyGlass `cdc/cdc_verify` — `Ac_datahold01a` (Warning × 1, `Data-enable sequencing check: Partially-Proved`)
- **Crossing**: `soc_top.clk` (100 MHz) → `soc_top.tck` (10 MHz)
- **Source → Destination** (`rtl/perips/jtag_debug_top.v:334`):
  `captured_rdata[31:0]` → `axi_rdata_tck[31:0]`
- **Rationale**:
  `captured_rdata[31:0]` is latched in the `clk` domain when the AXI read
  response completes, at the same cycle `rdata_ack_tog` toggles. It is then held
  completely constant until a subsequent JTAG AXI read command is issued from
  the `tck` domain. `u_jtag_ack_sync` synchronizes `rdata_ack_tog` into `tck`
  before enabling the `axi_rdata_tck` capture flop. Thus `captured_rdata` is
  guaranteed stable across the entire `tck` capture window.
- **Owner**: Frontend RTL / Debug Subsystem
- **Expiration / Removal Condition**:
  Re-verify if `captured_rdata` is ever overwritten before the `tck` domain has
  completed reading the prior response.

---

## W-CDC-04 — Primary Reset Synchronized in Multiple Peripheral Synchronizers (`Reset_sync04` × 1)

- **Tool / Goal / Rule**: Synopsys SpyGlass `cdc/cdc_verify_struct` & `cdc/cdc_verify` — `Reset_sync04` (Warning × 1)
- **Affected Nodes**:
  `rtl/perips/apb_gpio.v:65` (`gpio_in_sync1[0]`) and `rtl/perips/apb_uart_16550.v:280` (`rx_sync1`), both driven by `soc_top.rst_n` in the `soc_top.clk` domain.
- **Rationale**:
  `soc_top.rst_n` is constrained as a synchronous-deassert reset for `soc_top.clk`
  (`tb/cdc/soc_top.sgdc`). Both `gpio_in_sync1` and `rx_sync1` are independent
  2-FF input synchronizers for asynchronous primary I/O pins (`gpio_pins`,
  `uart_rx`) that share the same `clk`-domain reset. There is no cross-domain
  reset reconvergence hazard between `apb_gpio` and `apb_uart_16550`.
- **Owner**: Frontend RTL / Peripheral Subsystem
- **Expiration / Removal Condition**:
  Review if `apb_gpio` and `apb_uart_16550` are ever placed in different reset
  domains with combinational paths between them.

---

## R-RDC-01 — Full-Chip RDC Structural Scope (`rdc/rdc_verify_struct`, 0 ERROR / 0 WARNING)

- **Tool / Goal**: Synopsys SpyGlass `rdc/rdc_verify_struct` (`make spyglass-rdc-gate`, `tb/cdc/spyglass_cdc.tcl`)
- **Result**: **0 FATAL / 0 ERROR / 0 WARNING** on full-chip `soc_top` (`mthresh 16384`, `ErrorAnalyzeBBox = 0`, `Ar_resetcross01 = 0`).
- **Scope & Engineering Notes**:
  1. `ResetCrossingMatrix.01.csv` confirms `soc_top` has a single primary reset source (`soc_top.rst_n`, synchronized independently into `clk` via `u_soc_reset_sync` and `tck` via `u_jtag_tck_reset_sync`).
  2. `set_parameter report_all_reset_cross no` is configured for full-chip RDC so SpyGlass focuses on inter-reset-domain crossings without expanding 16 Kb+ unreset register/tag arrays (`mips_regfile`, `icache`/`dcache` `tag_ram`, `cpu_scheduler` `gpr_bank`, `apb_uart_16550` `tx_fifo`/`rx_fifo`, `axi_ddr4_controller` datapath regs) against `Reset: 'NULL'` beyond the 3 GiB host memory limit.
  3. Inside `rtl/mips_soc_impl.v`, `wdt_reset` (a `clk`-synchronous register from `apb_wdt`) is combined into `soc_rst_pre_n = rst_n & ~wdt_reset` while `u_peripheral_subsystem` uses `rst_n`. If a future product revision splits primary reset pins or requires `report_all_reset_cross yes` signoff, add explicit reset/enable qualification on the unreset peripheral FIFOs and `wdt_reset` boundary.
- **Owner**: Frontend RTL / SoC Integration
- **Expiration / Removal Condition**:
  Re-run with expanded SGDC reset declarations if a second primary reset pin (e.g., independent `trst_n` or power-domain reset) is added to `soc_top`.

---

## Dynamic CDC Evidence — `make jtag-cdc-sweep-gate` (15/15 PASS)

- **Harness**: `tb/unit/jtag/tb_jtag_cdc_sweep.sv` (`tb/unit/jtag/run_cdc_sweep_gate.sh`), instantiating `soc_debug_subsystem` (`u_jtag_tck_reset_sync` + `u_jtag_debug_top`) with a variable-latency AXI4 slave responder.
- **Matrix**: 15 asynchronous cases spanning `f_clk : f_tck` ratios `10:1`, `7:3`, `13:5`, `3:1`, and `2.1:1` (at the `f_clk >= 2 * f_tck` waiver boundary), multiple initial phase offsets (`0`..`9 ns`), randomized AXI latency (`0`..`10` cycles), and mid-`SHIFT_DR` asynchronous reset assertion/recovery. All 15/15 cases pass with zero dropped toggles and zero data mismatches.
