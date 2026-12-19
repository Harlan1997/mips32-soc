/**
 * @file    ddr4ip_hal.h
 * @brief   Commercial DDR4 Controller + Digital PHY IP Bare-Metal C99 HAL
 * @target  TSMC N28 DDR4-1600/1866/2133/2400 Subsystem (ddr4_subsys_top v1.0)
 *
 * MISRA-C:2012 / Strict ANSI C99 compliant bare-metal Hardware Abstraction Layer.
 * Zero dynamic allocation, bounded polling loops, deterministic error reporting.
 */

#ifndef DDR4IP_HAL_H
#define DDR4IP_HAL_H

#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/* ========================================================================== */
/* 1. Hardware Identification & APB3 Register Byte Offsets                    */
/* ========================================================================== */

#define DDR4IP_EXPECTED_CTRL_ID         (0x44340100U) /* "D4" v1.0 */
#define DDR4IP_EXPECTED_PHY_ID          (0x50480100U) /* "PH" v1.0 */
#define DDR4IP_MAX_DBYTE_LANES          (9U)           /* Up to x72 (8 data + 1 ECC) */

/* Controller CSRs (0x000 - 0x06C) */
#define DDR4IP_REG_CTRL_ID              (0x000U)
#define DDR4IP_REG_CTRL_CFG             (0x004U)
#define DDR4IP_REG_CTRL_STATUS          (0x008U)
#define DDR4IP_REG_CTRL_TIMING0         (0x00CU)
#define DDR4IP_REG_CTRL_TIMING1         (0x010U)
#define DDR4IP_REG_CTRL_TIMING2         (0x014U)
#define DDR4IP_REG_CTRL_TIMING3         (0x018U)
#define DDR4IP_REG_CTRL_TIMING4         (0x01CU)
#define DDR4IP_REG_CTRL_TIMING5         (0x020U)
#define DDR4IP_REG_CTRL_TIMING6         (0x024U)
#define DDR4IP_REG_CTRL_DFI_TIM         (0x028U)
#define DDR4IP_REG_CTRL_MR01            (0x02CU)
#define DDR4IP_REG_CTRL_MR23            (0x030U)
#define DDR4IP_REG_CTRL_MR45            (0x034U)
#define DDR4IP_REG_CTRL_MR6             (0x038U)
#define DDR4IP_REG_CTRL_ADDR_MAP        (0x03CU)
#define DDR4IP_REG_CTRL_QOS_CFG         (0x040U)
#define DDR4IP_REG_CTRL_SW_CMD          (0x044U)
#define DDR4IP_REG_CTRL_ECC_INJ         (0x048U)
#define DDR4IP_REG_CTRL_ECC_STAT        (0x04CU)
#define DDR4IP_REG_CTRL_ECC_ADDR        (0x050U)
#define DDR4IP_REG_CTRL_SCRUB_CFG       (0x054U)
#define DDR4IP_REG_CTRL_IRQ_EN          (0x058U)
#define DDR4IP_REG_CTRL_IRQ_STAT        (0x05CU)
#define DDR4IP_REG_CTRL_PERF_RD         (0x060U)
#define DDR4IP_REG_CTRL_PERF_WR         (0x064U)
#define DDR4IP_REG_CTRL_PERF_HIT        (0x068U)
#define DDR4IP_REG_CTRL_PERF_MISS       (0x06CU)

/* Digital PHY CSRs (0x200 - 0x224) */
#define DDR4IP_REG_PHY_ID               (0x200U)
#define DDR4IP_REG_PHY_CTRL             (0x204U)
#define DDR4IP_REG_PHY_STATUS           (0x208U)
#define DDR4IP_REG_PHY_BIST_CFG         (0x20CU)
#define DDR4IP_REG_PHY_BIST_ERR         (0x210U)
#define DDR4IP_REG_PHY_VREF_CFG         (0x214U)
#define DDR4IP_REG_PHY_LANE_SEL         (0x218U)
#define DDR4IP_REG_PHY_LANE_DLY         (0x21CU)
#define DDR4IP_REG_PHY_EYE_MARGIN       (0x220U)
#define DDR4IP_REG_PHY_VT_CFG           (0x224U)

/* ========================================================================== */
/* 2. Register Bit Masks & Shifts                                             */
/* ========================================================================== */

/* CTRL_CFG (0x004) */
#define DDR4IP_CTRL_CFG_INIT_START      (1U << 0U)
#define DDR4IP_CTRL_CFG_ECC_EN          (1U << 1U)
#define DDR4IP_CTRL_CFG_SCRUB_EN        (1U << 2U)
#define DDR4IP_CTRL_CFG_BC4_EN          (1U << 3U)
#define DDR4IP_CTRL_CFG_AUTO_PRE        (1U << 4U)
#define DDR4IP_CTRL_CFG_FGR_SHIFT       (5U)
#define DDR4IP_CTRL_CFG_FGR_MASK        (3U << 5U)
#define DDR4IP_CTRL_CFG_FAST_INIT       (1U << 7U)
#define DDR4IP_CTRL_CFG_PAGE_POL_SHIFT  (8U)
#define DDR4IP_CTRL_CFG_PAGE_POL_MASK   (3U << 8U)
#define DDR4IP_CTRL_CFG_SR_REQ          (1U << 10U)
#define DDR4IP_CTRL_CFG_PD_REQ          (1U << 11U)
#define DDR4IP_CTRL_CFG_ZQCS_EN         (1U << 12U)

/* CTRL_STATUS (0x008) */
#define DDR4IP_CTRL_STS_INIT_DONE       (1U << 0U)
#define DDR4IP_CTRL_STS_DFI_INIT_COMP   (1U << 1U)
#define DDR4IP_CTRL_STS_SR_ACTIVE       (1U << 2U)
#define DDR4IP_CTRL_STS_PD_ACTIVE       (1U << 3U)
#define DDR4IP_CTRL_STS_REF_BUSY        (1U << 4U)
#define DDR4IP_CTRL_STS_ZQ_BUSY         (1U << 5U)
#define DDR4IP_CTRL_STS_SCRUB_BUSY      (1U << 6U)
#define DDR4IP_CTRL_STS_FATAL_ERR       (1U << 7U)

/* CTRL_IRQ_EN / CTRL_IRQ_STAT (0x058 / 0x05C) */
#define DDR4IP_IRQ_INIT_DONE            (1U << 0U)
#define DDR4IP_IRQ_ECC_SBE              (1U << 1U)
#define DDR4IP_IRQ_ECC_DBE              (1U << 2U)
#define DDR4IP_IRQ_FATAL_ERR            (1U << 3U)
#define DDR4IP_IRQ_DRAM_ALERT           (1U << 4U)
#define DDR4IP_IRQ_ALL_MASK             (0x1FU)

/* CTRL_ECC_STAT (0x04C) */
#define DDR4IP_ECC_STAT_SBE_STICKY      (1U << 0U)
#define DDR4IP_ECC_STAT_DBE_STICKY      (1U << 1U)

/* PHY_CTRL (0x204) */
#define DDR4IP_PHY_CTRL_TRAIN_EN        (1U << 0U)
#define DDR4IP_PHY_CTRL_TRAIN_START     (1U << 1U)
#define DDR4IP_PHY_CTRL_WLVL_EN         (1U << 2U)
#define DDR4IP_PHY_CTRL_GATE_EN         (1U << 3U)
#define DDR4IP_PHY_CTRL_RDEYE_EN        (1U << 4U)
#define DDR4IP_PHY_CTRL_WREYE_EN        (1U << 5U)
#define DDR4IP_PHY_CTRL_VREF_EN         (1U << 6U)
#define DDR4IP_PHY_CTRL_VT_TRACK_EN     (1U << 7U)
#define DDR4IP_PHY_CTRL_BIST_EN         (1U << 8U)
#define DDR4IP_PHY_CTRL_BIST_LOOPBACK   (1U << 9U)
#define DDR4IP_PHY_CTRL_DELAY_OVERRIDE  (1U << 10U)
#define DDR4IP_PHY_TRAIN_ALL_STAGES     (DDR4IP_PHY_CTRL_WLVL_EN  | \
                                         DDR4IP_PHY_CTRL_GATE_EN  | \
                                         DDR4IP_PHY_CTRL_RDEYE_EN | \
                                         DDR4IP_PHY_CTRL_WREYE_EN | \
                                         DDR4IP_PHY_CTRL_VREF_EN)

/* PHY_STATUS (0x208) */
#define DDR4IP_PHY_STS_PLL_LOCK         (1U << 0U)
#define DDR4IP_PHY_STS_ZQ_CAL_DONE      (1U << 1U)
#define DDR4IP_PHY_STS_DLL_LOCK         (1U << 2U)
#define DDR4IP_PHY_STS_ANALOG_READY     (0x07U)
#define DDR4IP_PHY_STS_TRAIN_DONE       (1U << 3U)
#define DDR4IP_PHY_STS_TRAIN_ERR        (1U << 4U)
#define DDR4IP_PHY_STS_TRAIN_STAGE_SHF  (5U)
#define DDR4IP_PHY_STS_TRAIN_STAGE_MSK  (7U << 5U)
#define DDR4IP_PHY_STS_BIST_DONE        (1U << 8U)
#define DDR4IP_PHY_STS_BIST_PASS        (1U << 9U)

/* ========================================================================== */
/* 3. Enumerations & Data Structures                                          */
/* ========================================================================== */

/** HAL Return Status Codes */
typedef enum {
    DDR4IP_OK                 =  0,
    DDR4IP_ERR_INVALID_ARG    = -1,
    DDR4IP_ERR_BAD_HW_ID      = -2,
    DDR4IP_ERR_TIMEOUT        = -3,
    DDR4IP_ERR_TRAIN_FAILED   = -4,
    DDR4IP_ERR_BIST_FAILED    = -5,
    DDR4IP_ERR_FATAL_HW       = -6
} ddr4ip_status_t;

/** JEDEC JESD79-4 Speed Bins */
typedef enum {
    DDR4IP_SPEED_1600_11_11_11 = 0, /* 1600 MT/s (800 MHz CK, 200 MHz DFI), CL=11, CWL=9  */
    DDR4IP_SPEED_1866_13_13_13 = 1, /* 1866 MT/s (933 MHz CK, 233 MHz DFI), CL=13, CWL=10 */
    DDR4IP_SPEED_2133_15_15_15 = 2, /* 2133 MT/s (1067 MHz CK, 267 MHz DFI), CL=15, CWL=11 */
    DDR4IP_SPEED_2400_16_16_16 = 3, /* 2400 MT/s (1200 MHz CK, 300 MHz DFI), CL=16, CWL=12 */
    DDR4IP_SPEED_COUNT         = 4
} ddr4ip_speed_bin_t;

/** JEDEC JESD79-4 Component Densities (determines tRFC1/tRFC2/tRFC4 and tXS) */
typedef enum {
    DDR4IP_DENSITY_4GB         = 0, /* tRFC1 = 260 ns, tRFC2 = 160 ns, tRFC4 = 110 ns */
    DDR4IP_DENSITY_8GB         = 1, /* tRFC1 = 350 ns, tRFC2 = 260 ns, tRFC4 = 160 ns */
    DDR4IP_DENSITY_16GB        = 2, /* tRFC1 = 550 ns, tRFC2 = 350 ns, tRFC4 = 260 ns */
    DDR4IP_DENSITY_COUNT       = 3
} ddr4ip_density_t;

/** Fine-Granularity Refresh (FGR) Mode */
typedef enum {
    DDR4IP_FGR_1X              = 0, /* Normal 7.8 us tREFI, tRFC1 */
    DDR4IP_FGR_2X              = 1, /* 2x FGR 3.9 us tREFI, tRFC2 */
    DDR4IP_FGR_4X              = 2  /* 4x FGR 1.95 us tREFI, tRFC4 */
} ddr4ip_fgr_mode_t;

/** Page Management Policy */
typedef enum {
    DDR4IP_PAGE_OPEN           = 0,
    DDR4IP_PAGE_CLOSED         = 1,
    DDR4IP_PAGE_ADAPTIVE       = 2
} ddr4ip_page_policy_t;

/** Address Mapping Policy (CTRL_ADDR_MAP[1:0]) */
typedef enum {
    DDR4IP_MAP_ROW_RK_BG_BA_COL = 0, /* Max open-page locality & BG parallelism */
    DDR4IP_MAP_RK_ROW_BG_BA_COL = 1, /* Linear rank-contiguous power-down friendly */
    DDR4IP_MAP_ROW_BA_BG_RK_COL = 2  /* Fine-grained dual-rank + bank-group striping */
} ddr4ip_addr_map_t;

/** Direct Software Maintenance Command Type (CTRL_SW_CMD[3:1]) */
typedef enum {
    DDR4IP_SW_CMD_MRS          = 0,
    DDR4IP_SW_CMD_ZQCL         = 1,
    DDR4IP_SW_CMD_ZQCS         = 2,
    DDR4IP_SW_CMD_REF          = 3,
    DDR4IP_SW_CMD_PREA         = 4
} ddr4ip_sw_cmd_type_t;

/** ECC Fault Injection Mode (CTRL_ECC_INJ[3:2]) */
typedef enum {
    DDR4IP_ECC_INJ_NONE        = 0,
    DDR4IP_ECC_INJ_SBE         = 1, /* Single-bit error (correctable) */
    DDR4IP_ECC_INJ_DBE         = 2  /* Double-bit error (uncorrectable -> SLVERR) */
} ddr4ip_ecc_inj_type_t;

/** Optional Custom MMIO Bus Accessors (leave NULL for direct volatile MMIO) */
typedef uint32_t (*ddr4ip_reg_read_fn)(void *user_ctx, uint32_t byte_offset);
typedef void     (*ddr4ip_reg_write_fn)(void *user_ctx, uint32_t byte_offset, uint32_t value);

/** HAL Device Handle */
typedef struct {
    volatile uint32_t  *base_addr;    /* Base address of 1 KB APB3 CSR window */
    ddr4ip_reg_read_fn  reg_read;     /* Optional indirect read hook (or NULL) */
    ddr4ip_reg_write_fn reg_write;    /* Optional indirect write hook (or NULL) */
    void               *user_ctx;     /* Context pointer passed to hooks */
    uint8_t             num_lanes;    /* Active DBYTE lanes: 4 (x32), 5 (x40), 8 (x64), 9 (x72) */
    uint8_t             num_ranks;    /* Active physical ranks: 1 or 2 */
    uint32_t            poll_limit;   /* Max register poll iterations (0 -> default 100000) */
} ddr4ip_dev_t;

/** Pre-Computed JEDEC JESD79-4 AC Timing & Mode Register Preset */
typedef struct {
    uint16_t data_rate_mts;   /* 1600, 1866, 2133, 2400 */
    uint32_t dfi_clk_khz;     /* 200000, 233333, 266667, 300000 */

    /* Row / Bank / Column AC Timings (in DDR CK cycles) */
    uint8_t  trcd;
    uint8_t  trp;
    uint8_t  tras;
    uint8_t  trc;
    uint8_t  trrd_s;
    uint8_t  trrd_l;
    uint8_t  tfaw;
    uint8_t  tccd_s;
    uint8_t  tccd_l;
    uint8_t  twtr_s;
    uint8_t  twtr_l;
    uint8_t  trtw;
    uint8_t  trtp;
    uint8_t  twr;
    uint8_t  cl;
    uint8_t  cwl;

    /* Refresh, Mode Register & Calibration Timings */
    uint16_t trfc1_ck;        /* 1x FGR tRFC in CK cycles */
    uint16_t trfc2_ck;        /* 2x FGR tRFC in CK cycles */
    uint16_t trfc4_ck;        /* 4x FGR tRFC in CK cycles */
    uint16_t trefi_dfi;       /* Base 7.8 us tREFI in DFI cycles (hardware scales for 2x/4x) */
    uint8_t  tmrd;
    uint8_t  tmod;
    uint8_t  txp;
    uint8_t  tcke;
    uint16_t tzqinit;
    uint8_t  tzqcs;
    uint8_t  txs_dfi;         /* Self-refresh exit tXS in DFI cycles (hardware x4 -> CK) */

    /* DFI 4.0 1:4 Pipeline Timings */
    uint8_t  tphy_wrlat;      /* in CK cycles */
    uint8_t  trddata_en;      /* in CK cycles */
    uint8_t  tphy_wrdata;     /* in DFI cycles */
    uint8_t  odt_wr_dur;      /* in CK cycles */
    uint8_t  odt_rd_dur;      /* in CK cycles */

    /* Pre-encoded JEDEC JESD79-4 Mode Registers MR0..MR6 (1x FGR baseline) */
    uint16_t mr0;
    uint16_t mr1;
    uint16_t mr2;
    uint16_t mr3;
    uint16_t mr4;
    uint16_t mr5;
    uint16_t mr6;
} ddr4ip_jedec_preset_t;

/** Top-Level Initialization Configuration */
typedef struct {
    ddr4ip_speed_bin_t    speed_bin;
    ddr4ip_density_t      density;
    ddr4ip_fgr_mode_t     fgr_mode;
    ddr4ip_page_policy_t  page_policy;
    ddr4ip_addr_map_t     addr_map;
    uint8_t               row_width;       /* 14..17 (0 -> keep default 16) */
    uint8_t               ecc_enable;      /* 1 = enable SECDED ECC */
    uint8_t               bc4_enable;      /* 1 = enable BC4 OTF narrow bursts */
    uint8_t               auto_precharge;  /* 1 = force RDA/WRA auto-precharge */
    uint8_t               zqcs_enable;     /* 1 = periodic ZQCS calibration */
    uint8_t               fast_init;       /* 1 = simulation shortened timers (0 in silicon!) */
    uint8_t               p0_qos_weight;   /* Port 0 QoS weight (0 -> default 4) */
    uint8_t               p1_qos_weight;   /* Port 1 QoS weight (0 -> default 4) */
    uint8_t               age_limit;       /* Starvation age limit (0 -> default 32) */
    uint8_t               rw_batch_limit;  /* R/W batch turnaround threshold (0 -> default 8) */
    uint32_t              irq_enable_mask; /* Bitmask of DDR4IP_IRQ_* to unmask */
} ddr4ip_init_cfg_t;

/** Per-Lane Trained Delay Taps & Eye Margin Diagnostics */
typedef struct {
    uint8_t lane_id;
    uint8_t wlvl_dly;
    uint8_t gate_dly;
    uint8_t rd_eye_dly;
    uint8_t wr_eye_dly;
    uint8_t rd_eye_left;
    uint8_t rd_eye_right;
    uint8_t rd_eye_width;
    uint8_t wr_eye_left;
    uint8_t wr_eye_right;
    uint8_t wr_eye_width;
} ddr4ip_lane_margin_t;

/** Subsystem-Wide Eye Margin Summary */
typedef struct {
    uint8_t              num_lanes;
    uint8_t              rx_vref_code;
    uint8_t              dram_vref_code;
    uint8_t              zq_pu_code;
    uint8_t              zq_pd_code;
    uint8_t              min_rd_eye_width;
    uint8_t              min_wr_eye_width;
    ddr4ip_lane_margin_t lanes[DDR4IP_MAX_DBYTE_LANES];
} ddr4ip_eye_report_t;

/** Loopback BIST Report */
typedef struct {
    uint8_t  passed;
    uint16_t burst_len;
    uint16_t lfsr_seed;
    uint16_t err_count;
} ddr4ip_bist_report_t;

/** Interrupt & RAS ECC Event Snapshot Returned by ddr4ip_handle_irq() */
typedef struct {
    uint32_t irq_pending;     /* Latched & enabled interrupt flags cleared by ISR */
    uint8_t  sbe_detected;    /* 1 if correctable single-bit ECC error occurred */
    uint8_t  dbe_detected;    /* 1 if uncorrectable double-bit ECC error occurred */
    uint8_t  last_syndrome;   /* 8-bit Hsiao syndrome of most recent ECC fault */
    uint8_t  sbe_total_cnt;   /* Saturating 8-bit SBE counter */
    uint8_t  dbe_total_cnt;   /* Saturating 8-bit DBE counter */
    uint32_t last_err_addr;   /* Byte address of most recent ECC fault */
} ddr4ip_irq_event_t;

/** Controller Performance Telemetry Snapshot */
typedef struct {
    uint32_t total_reads;
    uint32_t total_writes;
    uint32_t row_hits;
    uint32_t row_misses;
    uint32_t hit_rate_permille; /* Open-page hit rate in parts-per-thousand (0..1000) */
    uint8_t  active_banks;
} ddr4ip_perf_stats_t;

/* ========================================================================== */
/* 4. Public HAL API Prototypes                                               */
/* ========================================================================== */

/** Read a 32-bit CSR register at byte_offset (0x000..0x3FC). */
uint32_t ddr4ip_reg_read(const ddr4ip_dev_t *dev, uint32_t byte_offset);

/** Write a 32-bit CSR register at byte_offset (0x000..0x3FC). */
void ddr4ip_reg_write(const ddr4ip_dev_t *dev, uint32_t byte_offset, uint32_t value);

/**
 * Retrieve the pre-computed JEDEC JESD79-4 AC timing & MR0-MR6 preset for a
 * given speed bin (1600/1866/2133/2400) and DRAM component density (4Gb/8Gb/16Gb).
 */
ddr4ip_status_t ddr4ip_get_jedec_preset(
    ddr4ip_speed_bin_t     speed_bin,
    ddr4ip_density_t       density,
    ddr4ip_jedec_preset_t *out_preset
);

/** JEDEC JESD79-4 Mode Register Bitfield Encoders */
ddr4ip_status_t ddr4ip_encode_mr0(uint8_t cl, uint8_t twr, uint8_t dll_rst, uint8_t burst_mode, uint16_t *out_mr0);
ddr4ip_status_t ddr4ip_encode_mr1(uint8_t dll_en, uint8_t dic_code, uint8_t al_code, uint8_t rtt_nom_code, uint16_t *out_mr1);
ddr4ip_status_t ddr4ip_encode_mr2(uint8_t cwl, uint8_t rtt_wr_code, uint16_t *out_mr2);
ddr4ip_status_t ddr4ip_encode_mr3(ddr4ip_fgr_mode_t fgr_mode, uint16_t *out_mr3);
ddr4ip_status_t ddr4ip_encode_mr6(uint8_t tccd_l, uint8_t vref_range, uint8_t vref_val, uint16_t *out_mr6);

/**
 * Verify CTRL_ID/PHY_ID, wait for PHY analog PLL/ZQ/DLL lock, program JEDEC
 * AC timings, DFI timings, MR0-MR6, address map, QoS, IRQ enables, trigger
 * JESD79-4 DRAM initialization, and poll until CTRL_STATUS.INIT_DONE asserts.
 */
ddr4ip_status_t ddr4ip_init(const ddr4ip_dev_t *dev, const ddr4ip_init_cfg_t *cfg);

/**
 * Execute hardware PHY training across the selected stage mask
 * (e.g. DDR4IP_PHY_TRAIN_ALL_STAGES: Write Leveling, DQS Gate, Read Eye,
 * Write Eye, VREF optimization) and optionally enable periodic VT tracking.
 */
ddr4ip_status_t ddr4ip_run_phy_training(
    const ddr4ip_dev_t *dev,
    uint32_t            stage_mask,
    uint8_t             enable_vt_track,
    uint16_t            vt_interval_dfi,
    uint8_t             vt_step_limit
);

/**
 * Read back trained delay taps, left/right passing eye boundaries, eye widths,
 * VREF DAC codes, and ZQ impedance codes across all active DBYTE lanes.
 */
ddr4ip_status_t ddr4ip_get_eye_margins(
    const ddr4ip_dev_t  *dev,
    ddr4ip_eye_report_t *out_report
);

/**
 * Run the PHY hardware LFSR PRBS loopback BIST across all DBYTE lanes and
 * report pass/fail status and mismatch count.
 */
ddr4ip_status_t ddr4ip_run_phy_bist(
    const ddr4ip_dev_t   *dev,
    uint16_t              burst_len,
    uint16_t              lfsr_seed,
    uint8_t               io_pad_loopback,
    ddr4ip_bist_report_t *out_report
);

/**
 * Configure and enable/disable the background SECDED ECC patrol scrubber.
 */
ddr4ip_status_t ddr4ip_cfg_ecc_scrub(
    const ddr4ip_dev_t *dev,
    uint8_t             enable,
    uint16_t            interval_dfi,
    uint16_t            max_blocks
);

/**
 * Arm or disarm hardware SECDED single-bit (SBE) or double-bit (DBE) write
 * error injection for RAS verification and fault-handling self-test.
 */
ddr4ip_status_t ddr4ip_inject_ecc_error(
    const ddr4ip_dev_t   *dev,
    ddr4ip_ecc_inj_type_t inj_type,
    uint8_t               inject_once,
    uint8_t               bit0_pos,
    uint8_t               bit1_pos
);

/**
 * Service pending controller interrupts, capture ECC syndrome/address/counter
 * telemetry, and write-1-to-clear (W1C) serviced interrupt and sticky ECC bits.
 */
ddr4ip_status_t ddr4ip_handle_irq(
    const ddr4ip_dev_t *dev,
    ddr4ip_irq_event_t *out_event
);

/** Request DRAM Self-Refresh Entry (SRE) and poll until SR_ACTIVE asserts. */
ddr4ip_status_t ddr4ip_enter_self_refresh(const ddr4ip_dev_t *dev);

/** Request DRAM Self-Refresh Exit (SRX) and poll until SR_ACTIVE deasserts. */
ddr4ip_status_t ddr4ip_exit_self_refresh(const ddr4ip_dev_t *dev);

/** Request DRAM Precharge Power-Down Entry (PDE) and poll until PD_ACTIVE asserts. */
ddr4ip_status_t ddr4ip_enter_power_down(const ddr4ip_dev_t *dev);

/** Request DRAM Power-Down Exit (PDX) and poll until PD_ACTIVE deasserts. */
ddr4ip_status_t ddr4ip_exit_power_down(const ddr4ip_dev_t *dev);

/**
 * Issue a software-triggered direct maintenance command (MRS, ZQCL, ZQCS, REF, PREA)
 * and poll until the self-clearing GO bit completes.
 * Note: addr_val[13:0] (CSR bits [21:8]) drives DRAM A[13:0] operands; bits [16:14]
 * are retained in CSR bits [24:22] as software scratch bits.
 */
ddr4ip_status_t ddr4ip_sw_cmd(
    const ddr4ip_dev_t  *dev,
    ddr4ip_sw_cmd_type_t cmd_type,
    uint8_t              rank_sel,
    uint8_t              mr_idx,
    uint32_t             addr_val
);

/**
 * Snapshot read/write/hit/miss performance counters, compute open-page hit rate,
 * and optionally reset the 32-bit counters to zero.
 */
ddr4ip_status_t ddr4ip_read_perf_stats(
    const ddr4ip_dev_t  *dev,
    uint8_t              clear_after_read,
    ddr4ip_perf_stats_t *out_stats
);

#ifdef __cplusplus
}
#endif

#endif /* DDR4IP_HAL_H */
