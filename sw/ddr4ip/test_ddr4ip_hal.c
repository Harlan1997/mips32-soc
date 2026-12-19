/**
 * @file    test_ddr4ip_hal.c
 * @brief   Commercial Self-Test & Hardware Emulation Suite for DDR4 IP C99 HAL
 *
 * Verifies:
 *   1. Direct volatile MMIO pointer access (reg_read/reg_write == NULL)
 *   2. JEDEC JESD79-4 MR0, MR1, MR2, MR3, MR6 bitfield encodings across speed bins
 *   3. All 12 JEDEC presets (4 speed bins x 3 densities) against RTL reset baseline
 *   4. Full bring-up register sequence in ddr4ip_init() & FGR scaling
 *   5. 5-stage PHY training + VT tracking & per-lane indirect eye-margin readback
 *   6. PHY LFSR PRBS loopback BIST (pass and error-injection paths)
 *   7. SECDED ECC patrol scrubber, SBE/DBE fault injection & W1C ISR telemetry
 *   8. Self-Refresh (SRE/SRX), Power-Down (PDE/PDX), SW Direct MRS/ZQ/REF/PREA
 *   9. Performance telemetry hit-rate calculation & counter reset
 *  10. Negative / defensive tests (bad HW ID, poll timeout, invalid parameters)
 */

#include "ddr4ip_hal.h"
#include <stdio.h>
#include <string.h>

/* ========================================================================== */
/* Mock Behavioral APB3 Hardware Model (1 KB CSR Space = 256 x 32-bit Words)  */
/* ========================================================================== */

#define MOCK_REG_WORDS     (256U)
#define MAX_RECORDED_OPS   (256U)

typedef struct {
    uint32_t regs[MOCK_REG_WORDS];
    uint32_t lane_dly[DDR4IP_MAX_DBYTE_LANES];
    uint32_t lane_eye[DDR4IP_MAX_DBYTE_LANES];
    uint32_t wr_log_offset[MAX_RECORDED_OPS];
    uint32_t wr_log_val[MAX_RECORDED_OPS];
    uint32_t wr_log_count;
    uint8_t  freeze_status;    /* 1 = simulate hardware hang for timeout tests */
    uint8_t  force_train_err;  /* 1 = simulate PHY training failure */
    uint16_t force_bist_errs;  /* >0 = simulate BIST bit errors */
    uint32_t last_bist_ctrl;   /* captured PHY_CTRL on BIST_EN assertion */
} mock_hw_t;

static void mock_hw_reset(mock_hw_t *hw)
{
    uint8_t ln;
    memset(hw, 0, sizeof(*hw));

    hw->regs[DDR4IP_REG_CTRL_ID >> 2U]    = DDR4IP_EXPECTED_CTRL_ID;
    hw->regs[DDR4IP_REG_PHY_ID  >> 2U]    = DDR4IP_EXPECTED_PHY_ID;
    /* PLL + ZQ + DLL analog lock ready */
    hw->regs[DDR4IP_REG_PHY_STATUS >> 2U] = DDR4IP_PHY_STS_ANALOG_READY;
    /* Calibrated VREF & ZQ codes (PU=0x2A, PD=0x26, DRAM_VREF=36, RX_VREF=36) */
    hw->regs[DDR4IP_REG_PHY_VREF_CFG >> 2U] = (0x26U << 24U) | (0x2AU << 16U) |
                                              (36U   << 8U)  | 36U;

    for (ln = 0U; ln < DDR4IP_MAX_DBYTE_LANES; ln++) {
        uint32_t wl = 10U + (uint32_t)ln;
        uint32_t gt = 12U + (uint32_t)ln;
        uint32_t rd = 14U + (uint32_t)ln;
        uint32_t wr = 15U + (uint32_t)ln;
        hw->lane_dly[ln] = (wr << 24U) | (rd << 16U) | (gt << 8U) | wl;
        /* Eye margins: RD [rd-5 .. rd+5] (width 11), WR [wr-5 .. wr+5] (width 11) */
        hw->lane_eye[ln] = ((wr + 5U) << 24U) | ((wr - 5U) << 16U) |
                           ((rd + 5U) << 8U)  | (rd - 5U);
    }
}

static uint32_t mock_mmio_read(void *ctx, uint32_t offset)
{
    mock_hw_t *hw  = (mock_hw_t *)ctx;
    uint32_t   idx = offset >> 2U;
    uint8_t    sel = (uint8_t)(hw->regs[DDR4IP_REG_PHY_LANE_SEL >> 2U] & 0x0FU);

    if (offset == DDR4IP_REG_PHY_LANE_DLY) {
        return (sel < DDR4IP_MAX_DBYTE_LANES) ? hw->lane_dly[sel] : 0U;
    }
    if (offset == DDR4IP_REG_PHY_EYE_MARGIN) {
        return (sel < DDR4IP_MAX_DBYTE_LANES) ? hw->lane_eye[sel] : 0U;
    }
    return hw->regs[idx];
}

static void mock_mmio_write(void *ctx, uint32_t offset, uint32_t val)
{
    mock_hw_t *hw  = (mock_hw_t *)ctx;
    uint32_t   idx = offset >> 2U;

    if (hw->wr_log_count < MAX_RECORDED_OPS) {
        hw->wr_log_offset[hw->wr_log_count] = offset;
        hw->wr_log_val[hw->wr_log_count]    = val;
        hw->wr_log_count++;
    }

    /* Emulate W1C registers and hardware FSM responses matching RTL */
    if (offset == DDR4IP_REG_CTRL_ECC_STAT) {
        hw->regs[idx] &= ~(val & (DDR4IP_ECC_STAT_SBE_STICKY | DDR4IP_ECC_STAT_DBE_STICKY));
        return;
    }
    if (offset == DDR4IP_REG_CTRL_IRQ_STAT) {
        hw->regs[idx] &= ~(val & DDR4IP_IRQ_ALL_MASK);
        return;
    }

    hw->regs[idx] = val;

    if (hw->freeze_status != 0U) {
        return;
    }

    if (offset == DDR4IP_REG_CTRL_CFG) {
        uint32_t sts = hw->regs[DDR4IP_REG_CTRL_STATUS >> 2U];
        if ((val & DDR4IP_CTRL_CFG_INIT_START) != 0U) {
            sts |= (DDR4IP_CTRL_STS_INIT_DONE | DDR4IP_CTRL_STS_DFI_INIT_COMP);
            hw->regs[DDR4IP_REG_CTRL_IRQ_STAT >> 2U] |= DDR4IP_IRQ_INIT_DONE;
        }
        if ((val & DDR4IP_CTRL_CFG_SR_REQ) != 0U) {
            sts |= DDR4IP_CTRL_STS_SR_ACTIVE;
        } else {
            sts &= ~DDR4IP_CTRL_STS_SR_ACTIVE;
        }
        if ((val & DDR4IP_CTRL_CFG_PD_REQ) != 0U) {
            sts |= DDR4IP_CTRL_STS_PD_ACTIVE;
        } else {
            sts &= ~DDR4IP_CTRL_STS_PD_ACTIVE;
        }
        hw->regs[DDR4IP_REG_CTRL_STATUS >> 2U] = sts;
    } else if (offset == DDR4IP_REG_CTRL_SW_CMD) {
        /* Hardware maintenance sequencer self-clears GO on completion */
        hw->regs[idx] = val & ~0x01U;
    } else if (offset == DDR4IP_REG_PHY_CTRL) {
        uint32_t psts = hw->regs[DDR4IP_REG_PHY_STATUS >> 2U];
        /* Self-clear TRAIN_START pulse */
        hw->regs[idx] = val & ~DDR4IP_PHY_CTRL_TRAIN_START;

        if ((val & DDR4IP_PHY_CTRL_TRAIN_START) != 0U) {
            psts &= ~(DDR4IP_PHY_STS_TRAIN_DONE | DDR4IP_PHY_STS_TRAIN_ERR);
            if (hw->force_train_err != 0U) {
                psts |= DDR4IP_PHY_STS_TRAIN_ERR;
            } else {
                psts |= DDR4IP_PHY_STS_TRAIN_DONE | (5U << DDR4IP_PHY_STS_TRAIN_STAGE_SHF);
            }
        }
        if ((val & DDR4IP_PHY_CTRL_BIST_EN) != 0U) {
            hw->last_bist_ctrl = val;
            psts |= DDR4IP_PHY_STS_BIST_DONE;
            hw->regs[DDR4IP_REG_PHY_BIST_ERR >> 2U] = (uint32_t)hw->force_bist_errs;
            if (hw->force_bist_errs == 0U) {
                psts |= DDR4IP_PHY_STS_BIST_PASS;
            } else {
                psts &= ~DDR4IP_PHY_STS_BIST_PASS;
            }
        }
        hw->regs[DDR4IP_REG_PHY_STATUS >> 2U] = psts;
    }
}

/* ========================================================================== */
/* Minimalist Test Assertion Macros                                           */
/* ========================================================================== */

static uint32_t g_tests_run    = 0U;
static uint32_t g_tests_failed = 0U;

#define CHECK_TRUE(cond, msg)                                                  \
    do {                                                                       \
        g_tests_run++;                                                         \
        if (!(cond)) {                                                         \
            g_tests_failed++;                                                  \
            printf("[FAIL] %s:%d: %s\n", __FILE__, __LINE__, (msg));           \
        }                                                                      \
    } while (0)

#define CHECK_EQ_U32(actual, expected, msg)                                    \
    do {                                                                       \
        uint32_t _a = (uint32_t)(actual);                                      \
        uint32_t _e = (uint32_t)(expected);                                    \
        g_tests_run++;                                                         \
        if (_a != _e) {                                                        \
            g_tests_failed++;                                                  \
            printf("[FAIL] %s:%d: %s (got 0x%08lX, expected 0x%08lX)\n",       \
                   __FILE__, __LINE__, (msg),                                  \
                   (unsigned long)_a, (unsigned long)_e);                      \
        }                                                                      \
    } while (0)

/* ========================================================================== */
/* Individual Unit Test Suites                                                */
/* ========================================================================== */

static void test_direct_volatile_mmio(void)
{
    volatile uint32_t raw_regs[MOCK_REG_WORDS];
    ddr4ip_dev_t      dev;
    size_t            i;

    for (i = 0U; i < MOCK_REG_WORDS; i++) {
        raw_regs[i] = 0U;
    }
    raw_regs[DDR4IP_REG_CTRL_ID >> 2U] = DDR4IP_EXPECTED_CTRL_ID;
    raw_regs[DDR4IP_REG_PHY_ID  >> 2U] = DDR4IP_EXPECTED_PHY_ID;

    memset(&dev, 0, sizeof(dev));
    dev.base_addr  = raw_regs;
    dev.num_lanes  = 5U; /* x40 (32b + 8b ECC) */
    dev.num_ranks  = 1U;
    dev.poll_limit = 16U;

    CHECK_EQ_U32(ddr4ip_reg_read(&dev, DDR4IP_REG_CTRL_ID), DDR4IP_EXPECTED_CTRL_ID,
                 "Direct volatile MMIO CTRL_ID read");
    CHECK_EQ_U32(ddr4ip_reg_read(&dev, DDR4IP_REG_PHY_ID), DDR4IP_EXPECTED_PHY_ID,
                 "Direct volatile MMIO PHY_ID read");

    ddr4ip_reg_write(&dev, DDR4IP_REG_CTRL_QOS_CFG, 0x10200804U);
    CHECK_EQ_U32(raw_regs[DDR4IP_REG_CTRL_QOS_CFG >> 2U], 0x10200804U,
                 "Direct volatile MMIO CTRL_QOS_CFG write");

    /* Out-of-bounds / unaligned offsets safely ignored */
    ddr4ip_reg_write(&dev, 0x400U, 0xDEADBEEFU);
    CHECK_EQ_U32(ddr4ip_reg_read(&dev, 0x400U), 0U, "OOB offset returns 0");
    CHECK_EQ_U32(ddr4ip_reg_read(&dev, 0x005U), 0U, "Unaligned offset returns 0");
}

static void test_jedec_mr_and_preset_tables(void)
{
    ddr4ip_jedec_preset_t p2400_8g;
    ddr4ip_jedec_preset_t p;
    uint16_t              mr;
    int                   s;
    int                   d;

    /* Verify DDR4-2400 8Gb preset matches ddr4c_csr.v hardware reset baseline */
    CHECK_TRUE(ddr4ip_get_jedec_preset(DDR4IP_SPEED_2400_16_16_16, DDR4IP_DENSITY_8GB, &p2400_8g) == DDR4IP_OK,
               "Lookup DDR4-2400 8Gb preset");
    CHECK_EQ_U32(p2400_8g.cl,        16U,     "DDR4-2400 CL=16");
    CHECK_EQ_U32(p2400_8g.cwl,       12U,     "DDR4-2400 CWL=12");
    CHECK_EQ_U32(p2400_8g.trcd,      16U,     "DDR4-2400 tRCD=16");
    CHECK_EQ_U32(p2400_8g.trp,       16U,     "DDR4-2400 tRP=16");
    CHECK_EQ_U32(p2400_8g.tras,      39U,     "DDR4-2400 tRAS=39");
    CHECK_EQ_U32(p2400_8g.trc,       55U,     "DDR4-2400 tRC=55");
    CHECK_EQ_U32(p2400_8g.trfc1_ck,  420U,    "DDR4-2400 8Gb tRFC1=420 CK");
    CHECK_EQ_U32(p2400_8g.trefi_dfi, 2340U,   "DDR4-2400 tREFI=2340 DFI");
    CHECK_EQ_U32(p2400_8g.txs_dfi,   108U,    "DDR4-2400 8Gb tXS=108 DFI (432 CK)");
    CHECK_EQ_U32(p2400_8g.mr0,       0x0935U, "DDR4-2400 MR0 matches RTL 0x0935");
    CHECK_EQ_U32(p2400_8g.mr1,       0x0101U, "DDR4-2400 MR1 matches RTL 0x0101");
    CHECK_EQ_U32(p2400_8g.mr2,       0x0218U, "DDR4-2400 MR2 matches RTL 0x0218");
    CHECK_EQ_U32(p2400_8g.mr5,       0x0400U, "DDR4-2400 MR5 matches RTL 0x0400");
    CHECK_EQ_U32(p2400_8g.mr6,       0x0818U, "DDR4-2400 MR6 tCCD_L=6 (010) + Vref 0x18 = 0x0818");

    /* Sweep all 12 speed x density combinations */
    for (s = 0; s < (int)DDR4IP_SPEED_COUNT; s++) {
        for (d = 0; d < (int)DDR4IP_DENSITY_COUNT; d++) {
            CHECK_TRUE(ddr4ip_get_jedec_preset((ddr4ip_speed_bin_t)s, (ddr4ip_density_t)d, &p) == DDR4IP_OK,
                       "Valid JEDEC preset across 4x3 table");
            CHECK_TRUE(p.trc == (uint8_t)(p.trp + p.tras), "tRC == tRP + tRAS");
            CHECK_TRUE(p.trfc1_ck > p.trfc2_ck && p.trfc2_ck > p.trfc4_ck,
                       "tRFC1 > tRFC2 > tRFC4 monotonic");
            CHECK_TRUE((p.mr0 & (1U << 8U)) != 0U, "MR0 DLL Reset bit set during init");
        }
    }

    /* Specific MR0/MR1/MR2/MR3/MR6 bitfield checks */
    CHECK_TRUE(ddr4ip_encode_mr0(11U, 12U, 1U, 1U, &mr) == DDR4IP_OK, "MR0 DDR4-1600 CL11/WR12");
    CHECK_EQ_U32(mr, 0x0311U, "MR0 CL11 (00010->0x10) + WR12 (001->0x200) + DLL_RST (0x100) + OTF (0x1)");

    CHECK_TRUE(ddr4ip_encode_mr2(9U, 2U, &mr) == DDR4IP_OK, "MR2 CWL9 + RTT_WR RZQ/1");
    CHECK_EQ_U32(mr, 0x0400U, "MR2 CWL9 (000) + RTT_WR=2 (0x400)");

    CHECK_TRUE(ddr4ip_encode_mr3(DDR4IP_FGR_4X, &mr) == DDR4IP_OK, "MR3 4x FGR");
    CHECK_EQ_U32(mr, 0x0080U, "MR3[8:6] = 010 (0x0080)");

    CHECK_TRUE(ddr4ip_encode_mr6(5U, 1U, 0x20U, &mr) == DDR4IP_OK, "MR6 tCCD_L=5 Range 2");
    CHECK_EQ_U32(mr, 0x0460U, "MR6 tCCD_L=5 (001->0x400) + Range2 (0x40) + 0x20");

    /* Invalid MR arguments rejected cleanly */
    CHECK_TRUE(ddr4ip_encode_mr0(7U, 12U, 1U, 0U, &mr) == DDR4IP_ERR_INVALID_ARG,
               "Reject illegal DDR4 CL=7");
    CHECK_TRUE(ddr4ip_encode_mr2(13U, 0U, &mr) == DDR4IP_ERR_INVALID_ARG,
               "Reject illegal odd DDR4 CWL=13");
    CHECK_TRUE(ddr4ip_encode_mr6(3U, 0U, 0x18U, &mr) == DDR4IP_ERR_INVALID_ARG,
               "Reject illegal DDR4 tCCD_L=3");
}

static void test_full_bringup_training_bist_and_ras(void)
{
    mock_hw_t            hw;
    ddr4ip_dev_t         dev;
    ddr4ip_init_cfg_t    cfg;
    ddr4ip_eye_report_t  eye_rep;
    ddr4ip_bist_report_t bist_rep;
    ddr4ip_irq_event_t   irq_ev;
    ddr4ip_perf_stats_t  perf;

    mock_hw_reset(&hw);
    memset(&dev, 0, sizeof(dev));
    dev.reg_read   = mock_mmio_read;
    dev.reg_write  = mock_mmio_write;
    dev.user_ctx   = &hw;
    dev.num_lanes  = 9U; /* Full x72 (64-bit data + 8-bit ECC) */
    dev.num_ranks  = 2U; /* Dual-rank */
    dev.poll_limit = 64U;

    /* 1. Initialize DDR4-2133 16Gb in 2x FGR mode */
    memset(&cfg, 0, sizeof(cfg));
    cfg.speed_bin       = DDR4IP_SPEED_2133_15_15_15;
    cfg.density         = DDR4IP_DENSITY_16GB;
    cfg.fgr_mode        = DDR4IP_FGR_2X;
    cfg.page_policy     = DDR4IP_PAGE_ADAPTIVE;
    cfg.addr_map        = DDR4IP_MAP_ROW_BA_BG_RK_COL;
    cfg.row_width       = 17U;
    cfg.ecc_enable      = 1U;
    cfg.bc4_enable      = 1U;
    cfg.auto_precharge  = 0U;
    cfg.zqcs_enable     = 1U;
    cfg.fast_init       = 0U;
    cfg.p0_qos_weight   = 8U;
    cfg.p1_qos_weight   = 4U;
    cfg.age_limit       = 24U;
    cfg.rw_batch_limit  = 12U;
    cfg.irq_enable_mask = DDR4IP_IRQ_INIT_DONE | DDR4IP_IRQ_ECC_SBE |
                          DDR4IP_IRQ_ECC_DBE   | DDR4IP_IRQ_DRAM_ALERT;

    CHECK_TRUE(ddr4ip_init(&dev, &cfg) == DDR4IP_OK, "ddr4ip_init DDR4-2133 16Gb 2x FGR");

    /* Verify CTRL_TIMING4 programmed tRFC2 (374 CK for 2133 16Gb) and tREFI=2080 */
    CHECK_EQ_U32(hw.regs[DDR4IP_REG_CTRL_TIMING4 >> 2U], (2080U << 16U) | 374U,
                 "CTRL_TIMING4 uses tRFC2=374 CK in 2x FGR mode");
    /* Verify MR3[8:6] programmed 2x FGR (0x0040) */
    CHECK_EQ_U32(hw.regs[DDR4IP_REG_CTRL_MR23 >> 2U] >> 16U, 0x0040U,
                 "CTRL_MR23[31:16] MR3 encodes 2x FGR");
    /* Verify CTRL_CFG Was written LAST after all timing/MR CSRs */
    CHECK_EQ_U32(hw.wr_log_offset[hw.wr_log_count - 1U], DDR4IP_REG_CTRL_CFG,
                 "CTRL_CFG.INIT_START written last in initialization sequence");

    /* 2. Run 5-Stage PHY Training + Periodic VT Tracking */
    CHECK_TRUE(ddr4ip_run_phy_training(&dev, DDR4IP_PHY_TRAIN_ALL_STAGES, 1U, 2048U, 3U) == DDR4IP_OK,
               "5-stage PHY training + VT tracking");
    CHECK_EQ_U32(hw.regs[DDR4IP_REG_PHY_VT_CFG >> 2U], (3U << 16U) | 2048U,
                 "PHY_VT_CFG interval=2048 step=3");

    /* 3. Read Eye Margins across all 9 x72 DBYTE lanes */
    CHECK_TRUE(ddr4ip_get_eye_margins(&dev, &eye_rep) == DDR4IP_OK, "Read 9-lane eye margins");
    CHECK_EQ_U32(eye_rep.num_lanes, 9U, "9 active DBYTE lanes");
    CHECK_EQ_U32(eye_rep.zq_pu_code, 0x2AU, "ZQ pull-up code 0x2A");
    CHECK_EQ_U32(eye_rep.zq_pd_code, 0x26U, "ZQ pull-down code 0x26");
    CHECK_EQ_U32(eye_rep.min_rd_eye_width, 11U, "Min read eye width = 11 taps");
    CHECK_EQ_U32(eye_rep.min_wr_eye_width, 11U, "Min write eye width = 11 taps");
    CHECK_EQ_U32(eye_rep.lanes[8].wlvl_dly, 18U, "ECC lane 8 wlvl_dly = 18");

    /* 4. Run PHY LFSR Loopback BIST (PASS & FAIL & Loopback Polarity cases) */
    CHECK_TRUE(ddr4ip_run_phy_bist(&dev, 128U, 0xBEEFU, 1U, &bist_rep) == DDR4IP_OK,
               "PHY IO-pad loopback BIST pass");
    CHECK_TRUE((hw.last_bist_ctrl & DDR4IP_PHY_CTRL_BIST_LOOPBACK) == 0U,
               "io_pad_loopback=1 clears BIST_LOOPBACK (0 = IO macro pad loopback)");
    CHECK_EQ_U32(bist_rep.passed, 1U, "BIST report passed=1");
    CHECK_EQ_U32(bist_rep.err_count, 0U, "BIST report err_count=0");
    CHECK_TRUE((hw.regs[DDR4IP_REG_PHY_CTRL >> 2U] & DDR4IP_PHY_CTRL_BIST_EN) == 0U,
               "BIST_EN restored to 0 after BIST completes");

    CHECK_TRUE(ddr4ip_run_phy_bist(&dev, 64U, 0xACE1U, 0U, &bist_rep) == DDR4IP_OK,
               "PHY internal digital loopback BIST pass");
    CHECK_TRUE((hw.last_bist_ctrl & DDR4IP_PHY_CTRL_BIST_LOOPBACK) != 0U,
               "io_pad_loopback=0 sets BIST_LOOPBACK (1 = internal digital DBYTE loopback)");

    hw.force_bist_errs = 7U;
    CHECK_TRUE(ddr4ip_run_phy_bist(&dev, 64U, 0U, 1U, &bist_rep) == DDR4IP_ERR_BIST_FAILED,
               "PHY loopback BIST detects injected bit errors");
    CHECK_EQ_U32(bist_rep.passed, 0U, "BIST report passed=0 on error");
    CHECK_EQ_U32(bist_rep.err_count, 7U, "BIST report err_count=7");
    hw.force_bist_errs = 0U;

    /* 5. Configure ECC Patrol Scrubber & Inject SBE / DBE Faults */
    CHECK_TRUE(ddr4ip_cfg_ecc_scrub(&dev, 1U, 512U, 1024U) == DDR4IP_OK,
               "Enable ECC patrol scrubber");
    CHECK_EQ_U32(hw.regs[DDR4IP_REG_CTRL_SCRUB_CFG >> 2U], (1024U << 16U) | 512U,
                 "CTRL_SCRUB_CFG programmed");
    CHECK_TRUE((hw.regs[DDR4IP_REG_CTRL_CFG >> 2U] & DDR4IP_CTRL_CFG_SCRUB_EN) != 0U,
               "CTRL_CFG.SCRUB_EN asserted");

    CHECK_TRUE(ddr4ip_inject_ecc_error(&dev, DDR4IP_ECC_INJ_DBE, 1U, 3U, 71U) == DDR4IP_OK,
               "Inject DBE across bit 3 and ECC bit 71 (x72 boundary)");
    CHECK_TRUE(ddr4ip_inject_ecc_error(&dev, DDR4IP_ECC_INJ_DBE, 1U, 5U, 5U) == DDR4IP_ERR_INVALID_ARG,
               "Reject DBE with identical bit0 == bit1");
    CHECK_TRUE(ddr4ip_inject_ecc_error(&dev, DDR4IP_ECC_INJ_SBE, 1U, 72U, 0U) == DDR4IP_ERR_INVALID_ARG,
               "Reject bit position >= 72 on x72 device");

    /* Simulate hardware latching an SBE + DBE interrupt and service via ISR */
    hw.regs[DDR4IP_REG_CTRL_ECC_STAT >> 2U] = (1U << 24U) | (3U << 16U) |
                                              (0x5BU << 8U) |
                                              DDR4IP_ECC_STAT_DBE_STICKY |
                                              DDR4IP_ECC_STAT_SBE_STICKY;
    hw.regs[DDR4IP_REG_CTRL_ECC_ADDR >> 2U] = 0x12345640U;
    hw.regs[DDR4IP_REG_CTRL_IRQ_STAT >> 2U] |= (DDR4IP_IRQ_ECC_SBE | DDR4IP_IRQ_ECC_DBE);

    CHECK_TRUE(ddr4ip_handle_irq(&dev, &irq_ev) == DDR4IP_OK, "Service IRQ & ECC telemetry");
    CHECK_EQ_U32(irq_ev.sbe_detected,  1U,          "ISR captured SBE sticky");
    CHECK_EQ_U32(irq_ev.dbe_detected,  1U,          "ISR captured DBE sticky");
    CHECK_EQ_U32(irq_ev.last_syndrome, 0x5BU,       "ISR captured syndrome 0x5B");
    CHECK_EQ_U32(irq_ev.sbe_total_cnt, 3U,          "ISR captured SBE count 3");
    CHECK_EQ_U32(irq_ev.dbe_total_cnt, 1U,          "ISR captured DBE count 1");
    CHECK_EQ_U32(irq_ev.last_err_addr, 0x12345640U,"ISR captured fault address");
    CHECK_EQ_U32(hw.regs[DDR4IP_REG_CTRL_IRQ_STAT >> 2U], 0U, "W1C cleared CTRL_IRQ_STAT");
    CHECK_EQ_U32(hw.regs[DDR4IP_REG_CTRL_ECC_STAT >> 2U] & 0x03U, 0U,
                 "W1C cleared sticky SBE/DBE flags while preserving counters");

    /* 6. Low-Power Self-Refresh & Power-Down Transitions */
    CHECK_TRUE(ddr4ip_enter_self_refresh(&dev) == DDR4IP_OK, "Enter Self-Refresh");
    CHECK_TRUE((hw.regs[DDR4IP_REG_CTRL_STATUS >> 2U] & DDR4IP_CTRL_STS_SR_ACTIVE) != 0U,
               "SR_ACTIVE asserted");
    CHECK_TRUE(ddr4ip_exit_self_refresh(&dev) == DDR4IP_OK, "Exit Self-Refresh");
    CHECK_TRUE((hw.regs[DDR4IP_REG_CTRL_STATUS >> 2U] & DDR4IP_CTRL_STS_SR_ACTIVE) == 0U,
               "SR_ACTIVE cleared");

    CHECK_TRUE(ddr4ip_enter_power_down(&dev) == DDR4IP_OK, "Enter Power-Down");
    CHECK_TRUE((hw.regs[DDR4IP_REG_CTRL_STATUS >> 2U] & DDR4IP_CTRL_STS_PD_ACTIVE) != 0U,
               "PD_ACTIVE asserted");
    CHECK_TRUE(ddr4ip_exit_power_down(&dev) == DDR4IP_OK, "Exit Power-Down");
    CHECK_TRUE((hw.regs[DDR4IP_REG_CTRL_STATUS >> 2U] & DDR4IP_CTRL_STS_PD_ACTIVE) == 0U,
               "PD_ACTIVE cleared");

    /* 7. Software Direct Command (Rank 1 MR6 VrefDQ update & ZQCS) */
    CHECK_TRUE(ddr4ip_sw_cmd(&dev, DDR4IP_SW_CMD_MRS, 1U, 6U, 0x0820U) == DDR4IP_OK,
               "Direct SW MRS command to Rank 1 MR6");
    CHECK_TRUE(ddr4ip_sw_cmd(&dev, DDR4IP_SW_CMD_ZQCS, 0U, 0U, 0U) == DDR4IP_OK,
               "Direct SW ZQCS command to Rank 0");
    CHECK_TRUE(ddr4ip_sw_cmd(&dev, DDR4IP_SW_CMD_MRS, 2U, 0U, 0U) == DDR4IP_ERR_INVALID_ARG,
               "Reject rank_sel >= num_ranks");

    /* 8. Performance Counters & Open-Page Hit Rate */
    hw.regs[DDR4IP_REG_CTRL_PERF_RD   >> 2U] = 1500U;
    hw.regs[DDR4IP_REG_CTRL_PERF_WR   >> 2U] = 500U;
    hw.regs[DDR4IP_REG_CTRL_PERF_HIT  >> 2U] = 1700U;
    hw.regs[DDR4IP_REG_CTRL_PERF_MISS >> 2U] = 300U;
    hw.regs[DDR4IP_REG_CTRL_STATUS    >> 2U] |= (6U << 8U);

    CHECK_TRUE(ddr4ip_read_perf_stats(&dev, 1U, &perf) == DDR4IP_OK, "Read & clear perf stats");
    CHECK_EQ_U32(perf.total_reads,       1500U, "PERF_RD = 1500");
    CHECK_EQ_U32(perf.total_writes,      500U,  "PERF_WR = 500");
    CHECK_EQ_U32(perf.hit_rate_permille, 850U,  "Hit rate = 1700/2000 = 850 permille (85.0%)");
    CHECK_EQ_U32(perf.active_banks,      6U,     "Active banks = 6");
    CHECK_EQ_U32(hw.regs[DDR4IP_REG_CTRL_PERF_HIT >> 2U], 0U, "Counters cleared after snapshot");

    /* 9. Negative / Defensive Error Paths (Timeout, Training Error, Bad HW ID) */
    hw.force_train_err = 1U;
    CHECK_TRUE(ddr4ip_run_phy_training(&dev, DDR4IP_PHY_TRAIN_ALL_STAGES, 0U, 0U, 0U) == DDR4IP_ERR_TRAIN_FAILED,
               "Detect PHY_STATUS.TRAIN_ERR");
    hw.force_train_err = 0U;

    hw.freeze_status = 1U;
    CHECK_TRUE(ddr4ip_enter_self_refresh(&dev) == DDR4IP_ERR_TIMEOUT,
               "Bounded polling returns DDR4IP_ERR_TIMEOUT when hardware stalls");
    hw.freeze_status = 0U;

    hw.regs[DDR4IP_REG_CTRL_ID >> 2U] = 0xDEAD0000U;
    CHECK_TRUE(ddr4ip_init(&dev, &cfg) == DDR4IP_ERR_BAD_HW_ID,
               "Detect mismatched CTRL_ID before touching hardware");
}

int main(void)
{
    printf("=== Commercial DDR4 Subsystem IP C99 HAL Self-Test ===\n");
    test_direct_volatile_mmio();
    test_jedec_mr_and_preset_tables();
    test_full_bringup_training_bist_and_ras();

    printf("Executed %lu assertions: %lu PASSED, %lu FAILED\n",
           (unsigned long)g_tests_run,
           (unsigned long)(g_tests_run - g_tests_failed),
           (unsigned long)g_tests_failed);

    if (g_tests_failed != 0U) {
        printf("RESULT: FAIL\n");
        return 1;
    }

    printf("RESULT: 100%% HAL SELF-TEST PASS\n");
    return 0;
}
