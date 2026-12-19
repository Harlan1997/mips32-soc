# Commercial ASIC DDR4 IP — Architecture & Interface Specification (v1.0)

## 1. Overview & Configuration Parameters

Target: TSMC N28, DDR4-1600/1866/2133/2400, x32/x40 and x64/x72 (with SECDED ECC), 1–2 ranks, DFI 4.0 1:4 frequency ratio.

### Top-Level Parameters (`ddr4_subsys_top`, `ddr4c_top`, `ddr4phy_top`)
| Parameter | Default | Allowed Values | Description |
|---|---|---|---|
| `NUM_PORTS` | 2 | 1..4 | Number of AXI4 slave ports |
| `AXI_ID_W` | 4 | 1..8 | AXI ID width |
| `AXI_ADDR_W` | 32 | 28..40 | AXI byte address width |
| `AXI_DATA_W` | 64 | 32, 64, 128 | AXI data bus width |
| `DQ_WIDTH` | 32 | 32, 64 | DRAM data DQ width (excluding ECC) |
| `ECC_ENABLE` | 1 | 0, 1 | Enable SECDED ECC (adds 8-bit ECC byte lane) |
| `PHY_DQ_W` | `DQ_WIDTH + (ECC_ENABLE ? 8 : 0)` | 32, 40, 64, 72 | Total DRAM DQ pins |
| `PHY_DM_W` | `PHY_DQ_W / 8` | 4, 5, 8, 9 | Total DRAM DM_n/DBI_n & DQS pairs |
| `NUM_RANKS` | 1 | 1, 2 | Number of ranks (CS_n, CKE, ODT width) |
| `BG_WIDTH` | 2 | 1, 2 | Bank group bits (2 = 4 BGs for x8, 1 = 2 BGs for x16) |
| `BA_WIDTH` | 2 | 2 | Bank address bits (4 banks per BG) |
| `ROW_WIDTH` | 16 | 14..17 | DRAM row address width |
| `COL_WIDTH` | 10 | 10 | DRAM column address width (A[9:0]) |
| `CMD_Q_DEPTH` | 8 | 4, 8, 16 | Controller CAM command queue depth |

Notes:
- Total banks per rank = `(1 << BG_WIDTH) * (1 << BA_WIDTH)` (default 16 banks/rank for x8-based DIMM/component, 8 banks/rank for x16).
- DFI 4.0 1:4 frequency ratio: 1 `dfi_clk` = 4 `ddr_ck` cycles = 8 DDR UI (1 complete BL8 transfer).
  - For DDR4-2400: `ddr_ck` = 1200 MHz (tCK = 833 ps), `dfi_clk` = 300 MHz (3.333 ns).
  - For DDR4-2133: `ddr_ck` = 1066.7 MHz (tCK = 937.5 ps), `dfi_clk` = 266.7 MHz.
- Data width per DFI cycle = `8 * PHY_DQ_W`:
  - x32 no-ECC (`PHY_DQ_W=32`): 256 bits/DFI cycle (32 bytes = 1 BL8).
  - x32+ECC (`PHY_DQ_W=40`): 320 bits/DFI cycle (256-bit data + 64-bit ECC = 8 beats × (32b data + 8b ECC)).
  - x64 no-ECC (`PHY_DQ_W=64`): 512 bits/DFI cycle (64 bytes = 1 BL8).
  - x64+ECC (`PHY_DQ_W=72`): 576 bits/DFI cycle (512-bit data + 64-bit ECC = 8 beats × (64b data + 8b ECC)).

## 2. DFI 4.0 (1:4) Interface Contract (`ddr4c_top` <-> `ddr4phy_top`)

All signals synchronous to `dfi_clk` (rising edge), reset active-low `dfi_rst_n`.
To keep Verilog-2001 compatibility (for SpyGlass/Yosys/VCS), 4 phases are packed into flattened vectors: `{p3, p2, p1, p0}` where `p0` is earliest CK cycle in the DFI cycle and `p3` is latest CK cycle.

### 2.1 Control / Command Interface (Controller -> PHY)
- `dfi_address   [4*17-1:0]` : 4 phases × 17-bit address (`A[16:0]`; when `act_n=1`, `A16=RAS_n`, `A15=CAS_n`, `A14=WE_n`).
- `dfi_bank      [4*BA_WIDTH-1:0]` : 4 phases × BA[1:0]
- `dfi_bg        [4*BG_WIDTH-1:0]` : 4 phases × BG[BG_WIDTH-1:0]
- `dfi_act_n     [3:0]` : 4 phases × ACT_n (active low)
- `dfi_ras_n     [3:0]` : 4 phases × RAS_n (active low, also drives A16 when `act_n=1`)
- `dfi_cas_n     [3:0]` : 4 phases × CAS_n (active low, also drives A15 when `act_n=1`)
- `dfi_we_n      [3:0]` : 4 phases × WE_n  (active low, also drives A14 when `act_n=1`)
- `dfi_cs_n      [4*NUM_RANKS-1:0]` : 4 phases × CS_n[NUM_RANKS-1:0] (active low)
- `dfi_cke       [4*NUM_RANKS-1:0]` : 4 phases × CKE[NUM_RANKS-1:0]
- `dfi_odt       [4*NUM_RANKS-1:0]` : 4 phases × ODT[NUM_RANKS-1:0]
- `dfi_reset_n   [3:0]` : 4 phases × RESET_n (active low)

### 2.2 Write Data Interface (Controller -> PHY)
Each phase `k` (0..3) carries 1 CK cycle = 2 DDR beats (rise beat in low `PHY_DQ_W` bits, fall beat in high `PHY_DQ_W` bits):
- `dfi_wrdata_en   [3:0]` : 1 bit per phase (for BL8: all 4 phases = `4'b1111` for 1 DFI cycle; for BC4: `4'b0011` on aligned p0 or shifted by phase).
- `dfi_wrdata      [8*PHY_DQ_W-1:0]` : 8 DDR beats × `PHY_DQ_W` bits. Beat 0 = `[PHY_DQ_W-1:0]` (p0 rise), Beat 1 = `[2*PHY_DQ_W-1:PHY_DQ_W]` (p0 fall), ..., Beat 7 = `[8*PHY_DQ_W-1:7*PHY_DQ_W]` (p3 fall).
- `dfi_wrdata_mask [8*PHY_DM_W-1:0]` : 8 DDR beats × `PHY_DM_W` bits (DFI active-high mask: `1` = mask/do not write; PHY inverts to DDR4 active-low `DM_n`).

### 2.3 Read Data Interface (Controller <-> PHY)
- `dfi_rddata_en    [3:0]` : Controller -> PHY, 1 bit per phase (`4'b1111` for BL8, `4'b0011` for BC4).
- `dfi_rddata       [8*PHY_DQ_W-1:0]` : PHY -> Controller, 8 DDR beats packed identically to `dfi_wrdata`.
- `dfi_rddata_valid [3:0]` : PHY -> Controller, 1 bit per phase (`4'b1111` when full BL8 valid, `4'b0011` for BC4).

### 2.4 Update, Status, Low-Power & Training Interface
- `dfi_init_start` (C->P), `dfi_init_complete` (P->C)
- `dfi_ctrlupd_req` (C->P), `dfi_ctrlupd_ack` (P->C)
- `dfi_phyupd_req` (P->C), `dfi_phyupd_type [1:0]` (P->C), `dfi_phyupd_ack` (C->P)
- `dfi_lp_ctrl_req` (C->P), `dfi_lp_data_req` (C->P), `dfi_lp_wakeup [3:0]` (C->P), `dfi_lp_ack` (P->C)
- `dfi_dram_clk_disable [NUM_RANKS-1:0]` (C->P)
- `dfi_parity_in [3:0]` (C->P), `dfi_alert_n` (P->C)

### 2.5 DFI Timing Relationship
- Write command issued at DFI cycle `T`, phase `0`:
  - `dfi_wrdata_en` is asserted at `T + tphy_wrlat_dfi` (where `CWL = tphy_wrlat_ck + tphy_wrdata_ck + phy_tx_lat_ck`).
  - `dfi_wrdata` & `dfi_wrdata_mask` are driven `tphy_wrdata` DFI cycles after `dfi_wrdata_en` (default `tphy_wrdata = 0` or `1` DFI cycle, programmable).
- Read command issued at DFI cycle `T`, phase `0`:
  - `dfi_rddata_en` is asserted at `T + trddata_en_dfi` (where `CL = trddata_en_ck + phy_rx_lat_ck`).
  - PHY asserts `dfi_rddata_valid` and drives `dfi_rddata` `tphy_rdlat` DFI cycles later (captured via DQS gate + read FIFO).

## 3. ECC Data Layout (`ddr4c_ecc`)
- Per DDR beat:
  - For `DQ_WIDTH=32, ECC_ENABLE=1` (`PHY_DQ_W=40`): bits `[31:0]` = data, bits `[38:32]` = 7-bit Hsiao SECDED syndrome, bit `[39]` = 0 (or overall parity).
  - For `DQ_WIDTH=64, ECC_ENABLE=1` (`PHY_DQ_W=72`): bits `[63:0]` = data, bits `[71:64]` = 8-bit Hsiao SECDED syndrome.
- Single-Bit Error (SBE): automatically corrected on read, increments `ecc_corr_cnt`, logs address & syndrome, sets status bit.
- Double-Bit Error (DBE): detected on read, increments `ecc_uncorr_cnt`, logs address & syndrome, asserts `irq_ecc_uncorr`, returns AXI `SLVERR` (`2'b10`).
- Partial write (RMW): when `ECC_ENABLE=1` and a beat has partial byte strobes (`wstrb != all-1` and `wstrb != all-0`), controller performs atomic Read-Modify-Write before encoding new ECC! (Or if `ECC_ENABLE=0`, uses DRAM `DM_n` directly.)
- Hardware Scrubber: background scrubber periodically reads DRAM addresses (programmable interval and range) and writes back corrected data on SBE.
- Error Injection: CSR-controlled 1-bit or 2-bit mask XORed onto write ECC/data for verification & RAS testing.

## 4. APB3 CSR Address Map

### 4.1 Controller CSRs (`0x000`–`0x1FF`, 32-bit registers)
| Offset | Name | R/W | Description |
|---|---|---|---|
| `0x000` | `CTRL_ID` | RO | IP ID (`32'h4434_0100` = "D4" v1.0) |
| `0x004` | `CTRL_CFG` | RW | `[0]` init_start, `[1]` ecc_en, `[2]` scrub_en, `[3]` bc4_en, `[4]` auto_precharge, `[6:5]` fgr_mode (0=1x,1=2x,2=4x), `[7]` fast_init, `[9:8]` page_policy (0=open,1=closed,2=adaptive), `[10]` sr_req, `[11]` pd_req, `[12]` zqcs_en |
| `0x008` | `CTRL_STATUS` | RO | `[0]` init_done, `[1]` dfi_init_complete, `[2]` sr_active, `[3]` pd_active, `[4]` ref_busy, `[5]` zq_busy, `[6]` scrub_busy, `[7]` fatal_err, `[15:8]` active_banks_cnt |
| `0x00C` | `CTRL_TIMING0` | RW | `[7:0]` tRCD, `[15:8]` tRP, `[23:16]` tRAS, `[31:24]` tRC (in CK) |
| `0x010` | `CTRL_TIMING1` | RW | `[7:0]` tRRD_S, `[15:8]` tRRD_L, `[23:16]` tFAW, `[31:24]` tCCD_S (in CK) |
| `0x014` | `CTRL_TIMING2` | RW | `[7:0]` tCCD_L, `[15:8]` tWTR_S, `[23:16]` tWTR_L, `[31:24]` tRTW (in CK) |
| `0x018` | `CTRL_TIMING3` | RW | `[7:0]` tRTP, `[15:8]` tWR, `[23:16]` CL, `[31:24]` CWL (in CK) |
| `0x01C` | `CTRL_TIMING4` | RW | `[15:0]` tRFC (in CK), `[31:16]` tREFI (in DFI cycles) |
| `0x020` | `CTRL_TIMING5` | RW | `[7:0]` tMRD, `[15:8]` tMOD, `[23:16]` tXP, `[31:24]` tCKE (in CK) |
| `0x024` | `CTRL_TIMING6` | RW | `[15:0]` tZQinit (CK), `[23:16]` tZQCS (CK), `[31:24]` tXS (in DFI cyc) |
| `0x028` | `CTRL_DFI_TIM` | RW | `[7:0]` tphy_wrlat (CK), `[15:8]` trddata_en (CK), `[19:16]` tphy_wrdata (DFI), `[23:20]` odt_wr_dur, `[27:24]` odt_rd_dur |
| `0x02C` | `CTRL_MR01` | RW | `[15:0]` MR0, `[31:16]` MR1 |
| `0x030` | `CTRL_MR23` | RW | `[15:0]` MR2, `[31:16]` MR3 |
| `0x034` | `CTRL_MR45` | RW | `[15:0]` MR4, `[31:16]` MR5 |
| `0x038` | `CTRL_MR6` | RW | `[15:0]` MR6 |
| `0x03C` | `CTRL_ADDR_MAP` | RW | `[1:0]` map_mode (0=R-RK-BG-BA-C, 1=RK-R-BG-BA-C, 2=R-BA-BG-RK-C), `[7:4]` row_bits_sel (`ROW_WIDTH[3:0]` telemetry) |
| `0x040` | `CTRL_QOS_CFG` | RW | `[7:0]` p0_weight, `[15:8]` p1_weight, `[23:16]` age_limit, `[31:24]` rw_batch_limit |
| `0x044` | `CTRL_SW_CMD` | RW | Software direct MRS/ZQ/MPR/REF trigger: `[0]` go (self-clear), `[3:1]` cmd_type (0=MRS,1=ZQCL,2=ZQCS,3=REF,4=PREA), `[6:4]` mr_idx, `[7]` rank_sel, `[21:8]` addr_val (`A[13:0]`), `[24:22]` scratch |
| `0x048` | `CTRL_ECC_INJ` | RW | `[0]` inj_en, `[1]` inj_once, `[3:2]` inj_type (1=SBE,2=DBE), `[11:4]` bit0_pos, `[19:12]` bit1_pos |
| `0x04C` | `CTRL_ECC_STAT` | R/W1C | `[0]` sbe_sticky, `[1]` dbe_sticky, `[15:8]` last_syndrome, `[23:16]` sbe_cnt, `[31:24]` dbe_cnt |
| `0x050` | `CTRL_ECC_ADDR` | RO | Last ECC error byte address |
| `0x054` | `CTRL_SCRUB_CFG` | RW | `[15:0]` scrub_interval (DFI cyc), `[31:16]` scrub_max_blks |
| `0x058` | `CTRL_IRQ_EN` | RW | `[0]` init_done_ie, `[1]` sbe_ie, `[2]` dbe_ie, `[3]` fatal_ie, `[4]` alert_ie |
| `0x05C` | `CTRL_IRQ_STAT` | R/W1C | Interrupt status matching `CTRL_IRQ_EN` |
| `0x060` | `CTRL_PERF_RD` | RW | Total completed read transactions (writable to clear/preset) |
| `0x064` | `CTRL_PERF_WR` | RW | Total completed write transactions (writable to clear/preset) |
| `0x068` | `CTRL_PERF_HIT` | RW | Total open-row hits (writable to clear/preset) |
| `0x06C` | `CTRL_PERF_MISS` | RW | Total row misses / conflicts (writable to clear/preset) |

### 4.2 PHY CSRs (`0x200`–`0x3FF`, 32-bit registers)
| Offset | Name | R/W | Description |
|---|---|---|---|
| `0x200` | `PHY_ID` | RO | `32'h5048_0100` ("PH" v1.0) |
| `0x204` | `PHY_CTRL` | RW | `[0]` train_en, `[1]` train_start, `[2]` wlvl_en, `[3]` gate_en, `[4]` rdeye_en, `[5]` wreye_en, `[6]` vref_en, `[7]` vt_track_en, `[8]` bist_en, `[9]` bist_loopback (1=digital DBYTE, 0=IO pad), `[10]` csr_delay_override |
| `0x208` | `PHY_STATUS` | RO | `[0]` pll_lock, `[1]` zq_cal_done, `[2]` dll_lock, `[3]` train_done, `[4]` train_err, `[7:5]` train_stage, `[8]` bist_done, `[9]` bist_pass |
| `0x20C` | `PHY_BIST_CFG` | RW | `[15:0]` bist_len, `[31:16]` bist_seed |
| `0x210` | `PHY_BIST_ERR` | RO | BIST error count |
| `0x214` | `PHY_VREF_CFG` | RW | `[6:0]` rx_vref_val, `[14:8]` dram_vref_val, `[23:16]` zq_pu_code, `[31:24]` zq_pd_code |
| `0x218` | `PHY_LANE_SEL` | RW | `[3:0]` selected DBYTE lane (0..8) for indirect delay/eye access |
| `0x21C` | `PHY_LANE_DLY` | RW | Selected lane: `[7:0]` wlvl_dly, `[15:8]` gate_dly, `[23:16]` rd_eye_dly, `[31:24]` wr_eye_dly |
| `0x220` | `PHY_EYE_MARGIN` | RO | Selected lane (5-bit tap indices 0..31): `[4:0]` rd_eye_left, `[12:8]` rd_eye_right, `[20:16]` wr_eye_left, `[28:24]` wr_eye_right |
| `0x224` | `PHY_VT_CFG` | RW | `[15:0]` vt_interval (DFI cyc), `[23:16]` vt_step_limit, `[31:24]` vt_drift_status |

## 5. JESD79-4 Traceability Matrix (Core Requirements)

| Req ID | JESD79-4 Feature | RTL Owner | Verification Check |
|---|---|---|---|
| `J-INIT-01` | RESET_n low, CKE low before RESET_n high, tXPR before first MRS | `ddr4c_maint_seq` | `ddr4_jedec_sva`, DRAM model |
| `J-INIT-02` | MRS sequence MR3->MR6->MR5->MR4->MR2->MR1->MR0 + ZQCL + tZQinit/tDLLK | `ddr4c_maint_seq` | `ddr4_jedec_sva`, DRAM model |
| `J-CMD-01` | ACT, PRE, PREA, RD, RDA, WR, WRA, REF, MRS, ZQCL, ZQCS, SRE/SRX, PDE/PDX | `ddr4c_bank_fsm`, `ddr4c_maint_seq` | DRAM model + cov |
| `J-TIM-01` | tRCD, tRP, tRAS, tRC per bank | `ddr4c_timing_engine` | `ddr4_jedec_sva` + Formal |
| `J-TIM-02` | tRRD_S, tRRD_L, tFAW across bank groups | `ddr4c_timing_engine` | `ddr4_jedec_sva` + Formal |
| `J-TIM-03` | tCCD_S, tCCD_L, tWTR_S, tWTR_L, tRTW, tRTP, tWR | `ddr4c_timing_engine` | `ddr4_jedec_sva` + Formal |
| `J-TIM-04` | tRFC (1x/2x/4x FGR), tREFI, max postponed refresh (8) | `ddr4c_maint_seq` | `ddr4_jedec_sva` |
| `J-TIM-05` | tMRD, tMOD, tZQCS, tXS, tXP, tCKE | `ddr4c_maint_seq` | `ddr4_jedec_sva` |
| `J-DATA-01` | BL8 and BC4 OTF (A12), DM_n byte masking | `ddr4c_dfi_adapter`, `ddr4phy_dbyte_lane` | DRAM model scoreboard |
| `J-TRAIN-01` | Write Leveling (MR1[7]=1, DQS toggling, DQ feedback) | `ddr4phy_train_engine` | DRAM model + PHY TB |
| `J-TRAIN-02` | MPR Read Gate & Read Eye Training (MR3[2]=1, pattern 0x55/0x33) | `ddr4phy_train_engine` | DRAM model + PHY TB |
| `J-TRAIN-03` | Write Eye & VrefDQ Training (MR6[7]=1, Vref sweep) | `ddr4phy_train_engine` | DRAM model + PHY TB |
| `J-RAS-01` | SECDED ECC SBE correction, DBE detection/SLVERR, RMW partial write, scrub | `ddr4c_ecc`, `ddr4c_axi_frontend` | ECC fault injection TB |
| `J-DFI-01` | DFI 4.0 1:4 init, ctrlupd, phyupd, lp handshake & phase alignment | `ddr4c_dfi_adapter`, `ddr4phy_top` | `dfi4_protocol_sva` |
