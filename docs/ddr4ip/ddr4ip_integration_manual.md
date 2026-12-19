# Commercial DDR4 Controller + Digital PHY IP — Customer Integration & Backend Handoff Manual (v1.0)

**Target Process:** TSMC 28nm HPC+ (`0.90 V` Core / `1.20 V` POD12 DDR4 IO / `1.80 V` Analog)  
**Top-Level Module:** `ddr4_subsys_top` (`vendor: mips32-soc`, `library: memory_ip`, `version: 1.0`)  
**Standards Compliance:** JEDEC JESD79-4B (DDR4-1600 / 1866 / 2133 / 2400), DFI 4.0 (1:4 Ratio), AMBA AXI4, AMBA 3 APB v1.0, IEEE 1801-2015 (UPF 2.1), IEEE 1685-2014 (IP-XACT)

---

## 1. Commercial IP Delivery Package Inventory

| Deliverable | Repository Path | Purpose |
|---|---|---|
| **Architecture & CSR Spec** | `docs/ddr4ip/ddr4ip_arch_spec.md` | Parameters, DFI 4.0 1:4 phase contract, ECC layout, CSR map, JESD79-4 traceability |
| **Pure-Synthesizable Filelist** | `filelists/ddr4ip_synth.f` | 17 pure Verilog-2001 RTL modules with `+define+SYNTHESIS` for DC / Genus / Yosys / SpyGlass |
| **Timing Constraints (SDC 2.1)** | `constraints/ddr4_subsys_top.sdc` | TSMC N28 DDR4-2400 (`dfi_clk` 300 MHz, `v_ddr_ck` 1200 MHz), IO & hard-macro budgets, DFT modes |
| **Power Intent (UPF 2.1)** | `constraints/ddr4_subsys_top.upf` | `PD_CTRL_AON`, switchable `PD_PHY_DIG`, multi-rail `PD_PHY_IO`, isolation, retention & PST |
| **IP-XACT Component XML** | `docs/ddr4ip/ddr4_subsys_ipxact.xml` | IEEE 1685-2014 machine-readable bus interfaces, parameters, 38 CSR definitions & fileSets |
| **Bare-Metal C99 HAL Driver** | `sw/ddr4ip/ddr4ip_hal.h`, `sw/ddr4ip/ddr4ip_hal.c` | MISRA-clean ANSI C99 driver with JEDEC 1600–2400 / 4Gb–16Gb tables, training, BIST & RAS APIs |
| **HAL Self-Test Suite** | `sw/ddr4ip/test_ddr4ip_hal.c` | 134-assertion standalone C99 verification harness against behavioral APB3 MMIO emulation |

---

## 2. Clocking & Reset Architecture

### 2.1 DFI 4.0 `1:4` Frequency Ratio
The digital subsystem (`u_ctrl` and digital lanes/training inside `u_phy`) operates exclusively in a **single synchronous clock domain (`dfi_clk`)** at one-quarter of the external DDR4 DRAM clock (`ddr_ck_t/c`) and one-eighth of the DDR data rate:

| JEDEC Speed Bin | Data Rate | External `ddr_ck` ($t_{CK}$) | Digital `dfi_clk` ($T_{\text{DFI}}$) | Burst Transfer per `dfi_clk` |
|---|---|---|---|---|
| **DDR4-1600 (11-11-11)** | 1600 MT/s | 800.0 MHz (`1.250 ns`) | **200.000 MHz** (`5.000 ns`) | 1 complete BL8 (8 UI beats) |
| **DDR4-1866 (13-13-13)** | 1866 MT/s | 933.3 MHz (`1.071 ns`) | **233.333 MHz** (`4.286 ns`) | 1 complete BL8 (8 UI beats) |
| **DDR4-2133 (15-15-15)** | 2133 MT/s | 1066.7 MHz (`0.9375 ns`) | **266.667 MHz** (`3.750 ns`) | 1 complete BL8 (8 UI beats) |
| **DDR4-2400 (16-16-16)** | 2400 MT/s | 1200.0 MHz (`0.8333 ns`) | **300.000 MHz** (`3.333 ns`) | 1 complete BL8 (8 UI beats) |

Inside `u_phy/u_io_macro` (`ddr4phy_io_macro`), an integrated low-jitter 4x multiplying PLL generates the 0°/90° high-speed serialization clocks (`1200 MHz` at DDR4-2400) directly from `dfi_clk`, guaranteeing zero long-term frequency drift across the 4:1 AC and 8:1 DBYTE boundaries.

### 2.2 Reset Sequencing (`dfi_rst_n`)
- `dfi_rst_n` is an **active-low synchronous reset** timed to `dfi_clk` inside all synthesizable digital blocks (`u_ctrl` and `u_phy`).
- **SoC CRG Integration Requirement:** Assert `dfi_rst_n = 0` during power-up while `VDD` (0.90 V), `VDDQ` (1.20 V), and `VAA` (1.80 V) stabilize and `dfi_clk` runs cleanly for at least **32 `dfi_clk` cycles**. Synchronize the deassertion edge (`0 -> 1`) to `posedge dfi_clk` using a 2-stage reset synchronizer (`rtl/clock/reset_sync.v`) gated by `dft_scan_mode`.
- While `dfi_rst_n = 0`, `ddr4_subsys_top` holds external `ddr_reset_n = 0` and `ddr_cke = 0` in compliance with **JESD79-4 §3.3 Power-Up and Initialization**.

### 2.3 Asynchronous AXI4 & APB3 Clock-Domain Crossing (CDC)
All `s_axi_*`, APB3 (`p*`), and interrupt (`irq*`) ports on `ddr4_subsys_top` are synchronous to `dfi_clk`. When the host CPU interconnect or peripheral bus runs on an independent clock (`sys_clk` / `pclk`):
1. **AXI4 Memory Ports:** Instantiate one `axi_async_bridge` (`rtl/clock/axi_async_bridge.v`, Gray-coded dual-clock FIFO per AW/W/B/AR/R channel) per asynchronous AXI master port prior to packing into `s_axi_*`.
2. **APB3 CSR Port:** Instantiate `apb_async_bridge` (`rtl/clock/apb_async_bridge.v`, toggle-handshake CDC bridge) between the SoC `pclk` APB fabric and `ddr4_subsys_top`.
3. **Interrupts:** Pass `irq`, `irq_ecc_corr`, and `irq_ecc_uncorr` (level-sensitive active-high outputs) through 2-FF synchronizers (`rtl/clock/sync_2ff.v`) into the CPU interrupt controller domain.

---

## 3. Parameter Configuration & Multi-Port Bus Packing Guide

### 3.1 Supported Hardware Configurations

| Configuration Profile | `DQ_WIDTH` | `ECC_ENABLE` | `PHY_DQ_W` | `PHY_DM_W` | BL8 Payload + ECC | Recommended Use Case |
|---|---|---|---|---|---|---|
| **32-bit Non-ECC (x32)** | `32` | `0` | `32` | `4` | 32 B data | Cost-sensitive consumer / IoT gateway |
| **32-bit SECDED ECC (x40)** | `32` | `1` | `40` | `5` | 32 B data + 8 B ECC | Industrial / automotive / networking SoC |
| **64-bit Non-ECC (x64)** | `64` | `0` | `64` | `8` | 64 B data | High-bandwidth multimedia / AI edge |
| **64-bit SECDED ECC (x72)** | `64` | `1` | `72` | `9` | 64 B data + 8 B ECC | Enterprise server / carrier gateway / UDIMM/ECC |

Additional top-level parameters:
- `NUM_PORTS` (`1..4`, default `2`): Number of concurrent AXI4 slave ports arbitrated with programmable WRR QoS weights and anti-starvation aging (`CTRL_QOS_CFG`).
- `NUM_RANKS` (`1..2`, default `1`): Single-rank or dual-rank (`ddr_ck_t/c`, `ddr_cke`, `ddr_cs_n`, `ddr_odt` scale to `[NUM_RANKS-1:0]`, with hardware cross-rank $t_{RTRS}$ turnaround inserted automatically when `NUM_RANKS == 2`).
- `BG_WIDTH` (`2` for x4/x8 DRAMs with 4 Bank Groups / 16 banks per rank; `1` for x16 DRAMs with 2 Bank Groups / 8 banks per rank).
- `ROW_WIDTH` (`14..17`, default `16`): Compile-time physical DRAM row width (`CTRL_ADDR_MAP.ROW_BITS_SEL` records `ROW_WIDTH[3:0]` for software telemetry).
- `AXI_DATA_W` (`32`, `64`, or `128`, default `64`): Per-port AXI4 data width; upsizing/downsizing and partial-strobe atomic Read-Modify-Write (RMW) when `ECC_ENABLE=1` are handled natively in `ddr4c_axi_frontend`.

### 3.2 Packed Multi-Port AXI4 Vector Slicing
For Verilog-2001 tool compatibility across DC, Genus, Yosys, and SpyGlass, multi-port AXI4 signals are packed as `{Port[NUM_PORTS-1], ..., Port[1], Port[0]}`:
- Port `p` (`0 <= p < NUM_PORTS`) occupies slice `[p*FIELD_W +: FIELD_W]`.
- Example 2-port (`Port 0 = CPU/L2 Cache`, `Port 1 = DMA/Ethernet`) instantiation:

```verilog
ddr4_subsys_top #(
    .NUM_PORTS   (2),
    .AXI_ID_W    (4),
    .AXI_ADDR_W  (32),
    .AXI_DATA_W  (64),
    .DQ_WIDTH    (32),
    .ECC_ENABLE  (1),   // x40 (4 data DBYTEs + 1 SECDED ECC DBYTE)
    .NUM_RANKS   (1),
    .BG_WIDTH    (2),
    .BA_WIDTH    (2),
    .ROW_WIDTH   (16),
    .COL_WIDTH   (10),
    .CMD_Q_DEPTH (8)
) u_ddr4_subsys (
    .dfi_clk        (dfi_clk_300m),
    .dfi_rst_n      (dfi_rst_sync_n),
    .dft_scan_mode  (scan_mode),
    .dft_scan_en    (scan_en),
    .dft_rst_n      (scan_rst_n),
    // Unified APB3 CSR Slave (1 KB window: 0x000-0x1FF Ctrl, 0x200-0x3FF PHY)
    .psel           (ddr_apb_psel),
    .penable        (ddr_apb_penable),
    .pwrite         (ddr_apb_pwrite),
    .paddr          (ddr_apb_paddr[11:0]),
    .pwdata         (ddr_apb_pwdata),
    .prdata         (ddr_apb_prdata),
    .pready         (ddr_apb_pready),
    .pslverr        (ddr_apb_pslverr),
    // Interrupts
    .irq            (ddr_irq),
    .irq_ecc_corr   (ddr_irq_sbe),
    .irq_ecc_uncorr (ddr_irq_dbe),
    // Packed 2-Port AXI4 Slave ({Port1_DMA, Port0_CPU})
    .s_axi_awid     ({dma_awid,    cpu_awid}),
    .s_axi_awaddr   ({dma_awaddr,  cpu_awaddr}),
    .s_axi_awlen    ({dma_awlen,   cpu_awlen}),
    .s_axi_awsize   ({dma_awsize,  cpu_awsize}),
    .s_axi_awburst  ({dma_awburst, cpu_awburst}),
    .s_axi_awqos    ({dma_awqos,   cpu_awqos}),
    .s_axi_awvalid  ({dma_awvalid, cpu_awvalid}),
    .s_axi_awready  ({dma_awready, cpu_awready}),
    // ... remaining W, B, AR, R channels packed identically ...
);
```

---

## 4. DFT, Scan / ATPG & At-Speed Loopback BIST Integration Guide

### 4.1 Scan / ATPG Collar Ports
`ddr4_subsys_top` exposes three dedicated DFT collar pins constrained in `constraints/ddr4_subsys_top.sdc`:
1. `dft_scan_mode`: Asserted (`1`) throughout ATPG scan shift and capture. Forces internal reset muxes onto `dft_rst_n` and prevents functional reset or self-clearing CSR logic from disturbing scan state. Must be constrained to `0` (`set_case_analysis 0`) in mission-mode STA.
2. `dft_scan_en`: Scan shift enable (`SE`) routed to scan flip-flops and Integrated Clock Gating (`ICG` `TE`) cells during DC DFT Compiler / Cadence Modus scan insertion.
3. `dft_rst_n`: Dedicated ATPG pin-controlled active-low reset bypassing functional reset generation when `dft_scan_mode == 1`.

**Scan Chain Partitioning Recommendation:**
- Exclude the foundry analog/IO hard macro (`u_phy/u_io_macro`) from digital scan chains (`set_scan_element false [get_cells u_phy/u_io_macro]`).
- Insert shadow/observation wrapper flops around `u_phy/u_io_macro` digital boundary pins (`io_ac_*`, `io_tx_*`, `io_rx_*`) if targeting `>99.0%` stuck-at and `>95.0%` transition-delay fault coverage at block level.
- Ensure scan chains do not cross between `PD_CTRL_AON` (`VDD`) and switchable `PD_PHY_DIG` (`VDD_PHY_SW`) without power-domain-aware scan segmentation (`set_scan_path -power_domain`).

### 4.2 High-Speed Digital-to-IO-Pad Loopback BIST (Wafer Sort / Final Test)
Before an external DRAM device is attached (e.g., wafer-probe CP testing), `u_phy` can self-test all `PHY_DM_W` DBYTE lanes at full `dfi_clk` speed (`300 MHz` / `2400 MT/s` equivalent):
1. `ddr4phy_train_engine` generates deterministic 64-bit per-lane PRBS patterns via a 16-bit maximal-length Galois LFSR seeded by `PHY_BIST_CFG.BIST_SEED`.
2. When `PHY_CTRL.BIST_EN = 1`, `PHY_CTRL.BIST_LOOPBACK = 1` selects internal digital DBYTE loopback (isolating digital lanes from IO pads), whereas `PHY_CTRL.BIST_LOOPBACK = 0` asserts `io_bist_io_lb` to loop serialized TX beats at the `ddr4phy_io_macro` pad driver boundary directly back into the RX deserializer and digital DBYTE comparison pipeline.
3. Upon completing `PHY_BIST_CFG.BIST_LEN` bursts, hardware asserts `PHY_STATUS.BIST_DONE` and `PHY_STATUS.BIST_PASS` (with `PHY_BIST_ERR == 0`). Software invokes this in one call via `ddr4ip_run_phy_bist()`.

---

## 5. TSMC N28 Hard Macro (`ddr4phy_io_macro`), UPF, SDC & PCB/Package SI/PI

### 5.1 Synthesis Blackbox & Foundry Hard-Macro Binding
- Compiling `filelists/ddr4ip_synth.f` defines `+define+SYNTHESIS`, causing `rtl/ddr4ip/phy/ddr4phy_io_macro.v` to elaborate as an empty `(* blackbox *)` / `/* synopsys black_box */` module shell with zero behavioral constructs.
- In Synopsys Design Compiler / ICC2 or Cadence Genus / Innovus, link the foundry TSMC N28 DDR4 PHY hard macro views:
  - **Timing / Power:** `.db` / `.lib` (CCS timing + CCS noise across `SSG_0P81V_M40C`, `SSG_0P81V_125C`, `TT_0P90V_25C`, `FFG_0P99V_125C`, `FFG_0P99V_M40C`).
  - **Physical:** `.lef` (9M_6X1Z1U or compatible TSMC N28 metal stack), `.gds` / `.oas`, `.cdl` for LVS.
- Place `u_phy/u_io_macro` abutted against the die edge (`North` or `South` edge recommended to minimize flip-chip RDL trace length to POD12 bumps), with the AC slice centered between symmetric DBYTE groups (`DBYTE0..1` | `AC` | `DBYTE2..4` for x40; `DBYTE0..3` | `AC` | `DBYTE4..8` for x72).
- Connect the hard macro's precision impedance calibration pad `ZQ` directly to an external **240 Ω ± 1%** resistor tied to `VSS` (keep trace `< 5 mm` with no stubs).

### 5.2 Multi-Voltage Power Domains (`constraints/ddr4_subsys_top.upf`)

| Power Domain | Hierarchy Scope | Primary Supply | Aux Supplies | Low-Power Behavior in `SELF_REFRESH_LP` |
|---|---|---|---|---|
| `PD_CTRL_AON` | `ddr4_subsys_top`, `u_ctrl` | `VDD` (`0.90 V`) | `VSS` (`0.0 V`) | **Always-On:** Maintains `st_sr_active`, refresh/wakeup timers & AXI stall |
| `PD_PHY_DIG` | `u_phy` (excl. `u_io_macro`) | `VDD_PHY_SW` (`0.90 V`) | `VDD` (ret.), `VSS` | **Power-Gated** via `SW_PHY_DIG` (`u_ctrl/st_sr_active`); `u_csr` & `u_train_engine` retained |
| `PD_PHY_IO` | `u_phy/u_io_macro` | `VDDQ` (`1.20 V`) | `VAA` (`1.80 V`), `VDD` | **Self-Refresh Hold:** POD12 pads hold `CKE=0`, `RESET_n=1`; PLL/DLL in `LP_1P8` |

- **Isolation Rules:** `ISO_PHY_TO_CTRL_LO` clamps `PD_PHY_DIG -> PD_CTRL_AON` active-high outputs to `0`, while `ISO_PHY_ALERT_HI` clamps active-low `u_phy/dfi_alert_n` to `1` to prevent spurious alert interrupts. `ISO_PHY_TO_IO_LO` / `ISO_PHY_TO_IO_HI` clamp `CKE=0` and `CS_n=1, ACT_n=1, RESET_n=1` at the hard-macro boundary.
- **State Retention (`RET_PHY_TRAINED_CSR`):** Balloon retention registers on `{u_phy/u_csr u_phy/u_train_engine}` save both CSR VREF/override fields and hardware-trained `wlvl_dly`, `gate_dly`, `rd_eye_dly`, and `wr_eye_dly` taps on `posedge dfi_lp_data_req` and restore them on `negedge dfi_lp_data_req`, allowing fast Self-Refresh Exit (`SRX`) within $t_{XS}$ without re-running full DRAM training.

### 5.3 Timing Closure Signoff (`constraints/ddr4_subsys_top.sdc`)
- **Clock Target:** `dfi_clk` = `3.333 ns` (`300.0 MHz`) with `0.150 ns` setup uncertainty, `0.050 ns` hold uncertainty, `0.080 ns` clock transition, `0.200 ns` max data transition, and `24` max fanout on TSMC N28 HPC+ (`ulvt`/`lvt` allowed on critical CAM/ECC paths; restrict `ulvt` leakage `< 15%` of total cell area).
- **Boundary Budgets:** AXI4, APB3, and IRQ ports use a `35%` (`1.167 ns`) IO budget. The `u_phy <-> u_phy/u_io_macro` digital serializer interface allocates `55%` (`1.833 ns`) to digital logic and `45%` (`1.500 ns`) internal setup to the hard macro. Quasi-static calibrated delay-tap and VREF buses carry a 2-cycle `set_multicycle_path` setup relaxation because `ddr4phy_train_engine` updates taps only during quiescent `DFI phyupd` / training intervals.

### 5.4 Package & PCB SI/PI Routing Guidelines (DDR4-2400 POD12)
1. **Impedance Targets:** Single-ended `DQ`, `DM_n`, `ADDR/CMD/CTRL`: **$40\text{--}45\text{ }\Omega \pm 10\%$**; differential `CK_t/CK_c` and `DQS_t/DQS_c`: **$80\text{--}90\text{ }\Omega \pm 10\%$**.
2. **Fly-By Command/Address/Clock Topology:** Route `CK_t/CK_c`, `CKE`, `CS_n`, `ODT`, `ACT_n`, `BG`, `BA`, `A[16:0]`, and `PAR` in daisy-chain fly-by order from DBYTE0 toward DBYTE8, terminated at the far end after the last DRAM component to **$V_{TT} = 0.60\text{ V}$ ($V_{DDQ}/2$)** via $36\text{--}39\text{ }\Omega$ resistors. Ensure `CK_t/CK_c` flight time to every DRAM chip exceeds `DQS_t/DQS_c` flight time ($t_{CK\_i} - t_{DQS\_i} \in [-0.15\text{ ns}, +1.25\text{ ns}]$) so Stage-1 Write Leveling converges cleanly with positive delay margin.
3. **Length-Matching Rules (Package + PCB Combined Electrical Delay):**
   - `CK_t` to `CK_c` & `DQS_t[k]` to `DQS_c[k]` intra-pair skew: **$\le \pm 1.0\text{ ps}$ ($\approx \pm 0.15\text{ mm}$)**.
   - `ADDR/CMD/PAR` to `CK_t/CK_c` at each DRAM ball: **$\le \pm 15\text{ ps}$ ($\approx \pm 2.2\text{ mm}$)**.
   - `CS_n`, `CKE`, `ODT` to `CK_t/CK_c`: **$\le \pm 12\text{ ps}$ ($\approx \pm 1.8\text{ mm}$)**.
   - Intra-byte `DQ[8k+7 : 8k]` and `DM_n[k]` to `DQS_t/c[k]`: **$\le \pm 5.0\text{ ps}$ ($\approx \pm 0.75\text{ mm}$)**.
4. **Power Integrity (PI):** Supply DRAM wordline boost rail **$V_{PP} = 2.50\text{ V}$** (sequences ON before or with $V_{DDQ} = 1.20\text{ V}$). Isolate the PHY `VAA` (`1.80 V`) rail with a dedicated low-noise LDO + $\pi$-filter (`< 10 mVpp` ripple from `100 kHz` to `1 GHz`). Place at least one `0.1 uF` + `1.0 uF` ultra-low-ESL 0201 X6S capacitor per DBYTE pair directly beneath the SoC BGA bump array.

---

## 6. Software Bring-Up, 5-Stage PHY Training & RAS ECC Handling

### 6.1 Recommended Boot Firmware Bring-Up Sequence (`sw/ddr4ip/ddr4ip_hal.h`)

```c
#include "ddr4ip_hal.h"

ddr4ip_status_t board_ddr4_bringup(volatile uint32_t *ddr_apb_base)
{
    ddr4ip_dev_t         dev;
    ddr4ip_init_cfg_t    cfg;
    ddr4ip_bist_report_t bist;
    ddr4ip_eye_report_t  eyes;
    ddr4ip_status_t      st;

    /* 1. Bind APB3 MMIO handle (x40: 4 data lanes + 1 SECDED ECC lane, 1 rank) */
    dev.base_addr  = ddr_apb_base;
    dev.reg_read   = NULL;
    dev.reg_write  = NULL;
    dev.user_ctx   = NULL;
    dev.num_lanes  = 5U;
    dev.num_ranks  = 1U;
    dev.poll_limit = 250000U;

    /* 2. Optional Pre-DRAM PHY IO Pad Loopback BIST */
    st = ddr4ip_run_phy_bist(&dev, 128U, 0xACE1U, 1U, &bist);
    if (st != DDR4IP_OK) {
        return st;
    }

    /* 3. JESD79-4 Initialization (DDR4-2400 16-16-16, 8Gb density, Open-Page, SECDED ECC) */
    cfg.speed_bin       = DDR4IP_SPEED_2400_16_16_16;
    cfg.density         = DDR4IP_DENSITY_8GB;
    cfg.fgr_mode        = DDR4IP_FGR_1X;
    cfg.page_policy     = DDR4IP_PAGE_ADAPTIVE;
    cfg.addr_map        = DDR4IP_MAP_ROW_RK_BG_BA_COL;
    cfg.row_width       = 16U;
    cfg.ecc_enable      = 1U;
    cfg.bc4_enable      = 0U;
    cfg.auto_precharge  = 0U;
    cfg.zqcs_enable     = 1U;
    cfg.fast_init       = 0U; /* MUST be 0 on silicon to enforce 200us RESET + 500us CKE */
    cfg.p0_qos_weight   = 8U;
    cfg.p1_qos_weight   = 4U;
    cfg.age_limit       = 32U;
    cfg.rw_batch_limit  = 8U;
    cfg.irq_enable_mask = DDR4IP_IRQ_ECC_SBE | DDR4IP_IRQ_ECC_DBE |
                          DDR4IP_IRQ_FATAL_ERR | DDR4IP_IRQ_DRAM_ALERT;

    st = ddr4ip_init(&dev, &cfg);
    if (st != DDR4IP_OK) {
        return st;
    }

    /* 4. Execute All 5 Hardware PHY Training Stages + Enable Periodic VT Tracking */
    st = ddr4ip_run_phy_training(&dev, DDR4IP_PHY_TRAIN_ALL_STAGES, 1U, 2048U, 4U);
    if (st != DDR4IP_OK) {
        return st;
    }

    /* 5. Verify Trained Read/Write Data-Eye Opening Across All 5 Byte Lanes */
    st = ddr4ip_get_eye_margins(&dev, &eyes);
    if ((st != DDR4IP_OK) || (eyes.min_rd_eye_width < 6U) || (eyes.min_wr_eye_width < 6U)) {
        return DDR4IP_ERR_TRAIN_FAILED;
    }

    /* 6. Zero-Initialize ECC Memory Space via DMA, Then Enable Patrol Scrubber */
    st = ddr4ip_cfg_ecc_scrub(&dev, 1U, 1024U, 4096U);
    return st;
}
```

### 6.2 5-Stage Hardware PHY Training & Eye Diagnostics
When `ddr4ip_run_phy_training()` sets `PHY_CTRL.TRAIN_START = 1`, `ddr4phy_train_engine` first requests bus quiescence via DFI `dfi_phyupd_req` (`type=1`), then sequentially trains each rank (`0 .. NUM_RANKS-1`) across the JESD79-4 calibration stages (`PHY_STATUS.TRAIN_STAGE` `1..5`):
1. **Stage 1 — Write Leveling (`WLVL_EN`, `TRAIN_STAGE=1`):** Sets DRAM `MR1[7]=1` (preserving controller `MR1` fields), pulses `DQS_t/c` per byte lane while sweeping `wlvl_dly`, and detects the `0 -> 1` `DQ` sampling transition to align `DQS` arrival with fly-by `CK` at each DRAM ball.
2. **Stage 2 — MPR Read DQS Gate Training (`GATE_EN`, `TRAIN_STAGE=2`):** Enables DRAM Multi-Purpose Register (`MR3[2]=1`, preserving `MR3` fields) and sweeps `gate_dly` to center the RX DQS preamble gating window without false glitches.
3. **Stage 3 — MPR Read Eye Centering & Host RX VREF Optimization (`RDEYE_EN` + `VREF_EN`, `TRAIN_STAGE=3`):** Reads `0x55` MPR0 bursts while sweeping `rd_eye_dly` (and sweeping host RX VREF DAC codes when `VREF_EN=1`), records `[rd_eye_left, rd_eye_right]` passing tap boundaries per DBYTE lane, and parks `rd_eye_dly = (left + right) / 2`.
4. **Stage 4 — Write Eye Centering & DRAM VrefDQ Optimization (`WREYE_EN` + `VREF_EN`, `TRAIN_STAGE=4`):** Writes and reads back alternating 64-bit burst patterns across all DBYTE lanes while sweeping `wr_eye_dly` (and sweeping JESD79-4 `MR6[7]=1` DRAM VrefDQ codes when `VREF_EN=1`, preserving `MR6.tCCD_L`), records `[wr_eye_left, wr_eye_right]`, centers TX DQ-to-DQS quadrature phase, exits `MR6[7]=0`, and asserts `PHY_STATUS.TRAIN_DONE`.
5. **Stage 5 — Mission-Mode Periodic VT Tracking (`VT_TRACK_EN`, `TRAIN_STAGE=5`):** During mission mode, whenever the PHY services a periodic DLL drift update every `PHY_VT_CFG.VT_INTERVAL` DFI cycles, `TRAIN_STAGE` reports `5` while `dfi_phyupd_req` (`type=0`) / `dfi_phyupd_ack` is active and active delay taps are nudged within `VT_STEP_LIMIT`.
- **Silicon Characterization / Shmoo Plotting:** Setting `PHY_CTRL.CSR_DELAY_OVERRIDE = 1` switches all lanes from hardware-trained taps to software-programmed `PHY_LANE_SEL` + `PHY_LANE_DLY` / `PHY_VREF_CFG` values for 2D lab margin shmoo sweeps.

### 6.3 SECDED ECC, Patrol Scrubbing & RAS Fault Handling
- **ECC Codeword Organization:** Every beat carries a systematic Hsiao SECDED code (`(39,32)` + parity in x40; `(72,64)` in x72).
  - **Important ECC Initialization Rule:** Before enabling general read traffic or background patrol scrubbing on silicon with `ECC_ENABLE=1`, firmware or boot DMA must perform full-cacheline (`BL8`) aligned zero-fill writes across active DRAM capacity so valid SECDED syndromes are stored in every location (preventing uninitialized DRAM power-on garbage from triggering false DBEs on partial-write RMW or reads).
- **Single-Bit Error (SBE — `irq_ecc_corr`):** Corrected transparently on the fly with zero latency penalty. Hardware increments saturating `CTRL_ECC_STAT.SBE_CNT`, latches `LAST_SYNDROME` and `CTRL_ECC_ADDR`, and asserts `irq_ecc_corr`. The background patrol scrubber (`CTRL_SCRUB_CFG`) periodically reads blocks and writes back corrected codewords to prevent SBE accumulation into DBEs. Firmware ISR (`ddr4ip_handle_irq()`) should log the physical rank/bank/row/DQ pin via `LAST_SYNDROME` and schedule OS soft page-offlining if an address exceeds an SBE threshold.
- **Double-Bit Error (DBE — `irq_ecc_uncorr`):** Detected with 100% guarantee, increments `CTRL_ECC_STAT.DBE_CNT`, latches `CTRL_ECC_ADDR`, returns AXI `RRESP = SLVERR (2'b10)` to poison the corrupted transaction at the CPU/DMA master, and asserts `irq_ecc_uncorr` for immediate NMI / Machine-Check containment.
- **Production RAS Self-Test:** During boot POST, firmware can call `ddr4ip_inject_ecc_error(&dev, DDR4IP_ECC_INJ_SBE, 1U, 7U, 0U)` (`INJ_ONCE=1`), write and read a scratchpad cacheline, and verify via `ddr4ip_handle_irq()` that the SBE interrupt, syndrome decoder, and counter pipeline are 100% operational prior to starting mission workloads.
