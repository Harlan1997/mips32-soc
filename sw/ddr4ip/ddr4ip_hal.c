/**
 * @file    ddr4ip_hal.c
 * @brief   Commercial DDR4 Controller + Digital PHY IP Bare-Metal C99 HAL
 * @target  TSMC N28 DDR4-1600/1866/2133/2400 Subsystem (ddr4_subsys_top v1.0)
 */

#include "ddr4ip_hal.h"

/* Default bounded polling limit when dev->poll_limit == 0 */
#define DDR4IP_DEFAULT_POLL_LIMIT  (100000U)
#define DDR4IP_MAX_APB_OFFSET      (0x3FCU)

/* ========================================================================== */
/* 1. Pre-Computed JEDEC JESD79-4 AC Timing & Mode Register Tables            */
/* ========================================================================== */

typedef struct {
    uint16_t data_rate_mts;
    uint32_t dfi_clk_khz;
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
    uint16_t trefi_dfi;
    uint8_t  tmrd;
    uint8_t  tmod;
    uint8_t  txp;
    uint8_t  tcke;
    uint16_t tzqinit;
    uint8_t  tzqcs;
    uint8_t  tphy_wrlat;
    uint8_t  trddata_en;
} ddr4ip_speed_entry_t;

typedef struct {
    uint16_t trfc1_ck;
    uint16_t trfc2_ck;
    uint16_t trfc4_ck;
    uint8_t  txs_dfi;
} ddr4ip_rfc_entry_t;

/* Speed-bin table per JEDEC JESD79-4 (1600K, 1866M, 2133R, 2400R) */
static const ddr4ip_speed_entry_t g_speed_table[DDR4IP_SPEED_COUNT] = {
    /* DDR4-1600 (11-11-11): tCK = 1.250 ns, dfi_clk = 200.0 MHz */
    {
        1600U, 200000U,
        11U, 11U, 28U, 39U,   /* tRCD=11, tRP=11, tRAS=28, tRC=39 */
        4U,  5U,  20U, 4U,    /* tRRD_S=4, tRRD_L=5, tFAW=20, tCCD_S=4 */
        5U,  2U,  6U,  8U,    /* tCCD_L=5, tWTR_S=2, tWTR_L=6, tRTW=8 */
        6U,  12U, 11U, 9U,    /* tRTP=6, tWR=12, CL=11, CWL=9 */
        1560U,                /* tREFI = 7800 ns / 5.0 ns = 1560 DFI cycles */
        8U,  24U, 5U,  4U,    /* tMRD=8, tMOD=24, tXP=5, tCKE=4 */
        1024U, 128U,          /* tZQinit=1024 CK, tZQCS=128 CK */
        9U,  7U               /* tphy_wrlat=9 CK, trddata_en=7 CK (CL-4) */
    },
    /* DDR4-1866 (13-13-13): tCK = 1.071 ns, dfi_clk = 233.333 MHz */
    {
        1866U, 233333U,
        13U, 13U, 32U, 45U,   /* tRCD=13, tRP=13, tRAS=32, tRC=45 */
        4U,  5U,  22U, 4U,    /* tRRD_S=4, tRRD_L=5, tFAW=22, tCCD_S=4 */
        5U,  3U,  7U,  9U,    /* tCCD_L=5, tWTR_S=3, tWTR_L=7, tRTW=9 */
        7U,  14U, 13U, 10U,   /* tRTP=7, tWR=14, CL=13, CWL=10 */
        1820U,                /* tREFI = 7800 ns / 4.2857 ns = 1820 DFI cycles */
        8U,  24U, 6U,  5U,    /* tMRD=8, tMOD=24, tXP=6, tCKE=5 */
        1024U, 128U,
        10U, 9U               /* tphy_wrlat=10 CK, trddata_en=9 CK */
    },
    /* DDR4-2133 (15-15-15): tCK = 0.9375 ns, dfi_clk = 266.667 MHz */
    {
        2133U, 266667U,
        15U, 15U, 36U, 51U,   /* tRCD=15, tRP=15, tRAS=36, tRC=51 */
        4U,  6U,  23U, 4U,    /* tRRD_S=4, tRRD_L=6, tFAW=23, tCCD_S=4 */
        6U,  3U,  8U,  10U,   /* tCCD_L=6, tWTR_S=3, tWTR_L=8, tRTW=10 */
        8U,  16U, 15U, 11U,   /* tRTP=8, tWR=16, CL=15, CWL=11 */
        2080U,                /* tREFI = 7800 ns / 3.75 ns = 2080 DFI cycles */
        8U,  24U, 7U,  6U,    /* tMRD=8, tMOD=24, tXP=7, tCKE=6 */
        1024U, 128U,
        11U, 11U              /* tphy_wrlat=11 CK, trddata_en=11 CK */
    },
    /* DDR4-2400 (16-16-16): tCK = 0.8333 ns, dfi_clk = 300.0 MHz */
    {
        2400U, 300000U,
        16U, 16U, 39U, 55U,   /* tRCD=16, tRP=16, tRAS=39, tRC=55 */
        4U,  6U,  26U, 4U,    /* tRRD_S=4, tRRD_L=6, tFAW=26, tCCD_S=4 */
        6U,  4U,  9U,  10U,   /* tCCD_L=6, tWTR_S=4, tWTR_L=9, tRTW=10 */
        9U,  18U, 16U, 12U,   /* tRTP=9, tWR=18, CL=16, CWL=12 */
        2340U,                /* tREFI = 7800 ns / 3.3333 ns = 2340 DFI cycles */
        8U,  24U, 8U,  6U,    /* tMRD=8, tMOD=24, tXP=8, tCKE=6 */
        1024U, 128U,
        12U, 12U              /* tphy_wrlat=12 CK, trddata_en=12 CK */
    }
};

/* Density-dependent tRFC1/tRFC2/tRFC4 (CK) & tXS (DFI cycles) per JESD79-4 Table 161 */
static const ddr4ip_rfc_entry_t g_rfc_table[DDR4IP_SPEED_COUNT][DDR4IP_DENSITY_COUNT] = {
    /* DDR4-1600 (tCK = 1.250 ns, tDFI = 5.000 ns) */
    {
        { 208U, 128U,  88U,  54U }, /* 4Gb  : 260/160/110 ns, tXS=270ns -> 54 DFI  */
        { 280U, 208U, 128U,  72U }, /* 8Gb  : 350/260/160 ns, tXS=360ns -> 72 DFI  */
        { 440U, 280U, 208U, 112U }  /* 16Gb : 550/350/260 ns, tXS=560ns -> 112 DFI */
    },
    /* DDR4-1866 (tCK = 1.0714 ns, tDFI = 4.2857 ns) */
    {
        { 243U, 150U, 103U,  63U }, /* 4Gb  */
        { 327U, 243U, 150U,  84U }, /* 8Gb  */
        { 514U, 327U, 243U, 131U }  /* 16Gb */
    },
    /* DDR4-2133 (tCK = 0.9375 ns, tDFI = 3.750 ns) */
    {
        { 278U, 171U, 118U,  72U }, /* 4Gb  */
        { 374U, 278U, 171U,  96U }, /* 8Gb  */
        { 587U, 374U, 278U, 150U }  /* 16Gb */
    },
    /* DDR4-2400 (tCK = 0.8333 ns, tDFI = 3.3333 ns) */
    {
        { 312U, 192U, 132U,  81U }, /* 4Gb  */
        { 420U, 312U, 192U, 108U }, /* 8Gb  */
        { 660U, 420U, 312U, 168U }  /* 16Gb */
    }
};

/* ========================================================================== */
/* 2. Internal Validation & Polling Helpers                                   */
/* ========================================================================== */

static uint8_t ddr4ip_dev_valid(const ddr4ip_dev_t *dev)
{
    if (dev == NULL) {
        return 0U;
    }
    if ((dev->reg_read == NULL) || (dev->reg_write == NULL)) {
        if (dev->base_addr == NULL) {
            return 0U;
        }
    }
    if ((dev->num_lanes == 0U) || (dev->num_lanes > DDR4IP_MAX_DBYTE_LANES)) {
        return 0U;
    }
    if ((dev->num_ranks == 0U) || (dev->num_ranks > 2U)) {
        return 0U;
    }
    return 1U;
}

static uint32_t ddr4ip_get_poll_limit(const ddr4ip_dev_t *dev)
{
    return (dev->poll_limit != 0U) ? dev->poll_limit : DDR4IP_DEFAULT_POLL_LIMIT;
}

uint32_t ddr4ip_reg_read(const ddr4ip_dev_t *dev, uint32_t byte_offset)
{
    if ((dev == NULL) || (byte_offset > DDR4IP_MAX_APB_OFFSET) || ((byte_offset & 0x3U) != 0U)) {
        return 0U;
    }
    if (dev->reg_read != NULL) {
        return dev->reg_read(dev->user_ctx, byte_offset);
    }
    return dev->base_addr[byte_offset >> 2U];
}

void ddr4ip_reg_write(const ddr4ip_dev_t *dev, uint32_t byte_offset, uint32_t value)
{
    if ((dev == NULL) || (byte_offset > DDR4IP_MAX_APB_OFFSET) || ((byte_offset & 0x3U) != 0U)) {
        return;
    }
    if (dev->reg_write != NULL) {
        dev->reg_write(dev->user_ctx, byte_offset, value);
        return;
    }
    dev->base_addr[byte_offset >> 2U] = value;
}

/* ========================================================================== */
/* 3. JEDEC JESD79-4 Mode Register Encoders & Preset Lookup                   */
/* ========================================================================== */

ddr4ip_status_t ddr4ip_encode_mr0(
    uint8_t   cl,
    uint8_t   twr,
    uint8_t   dll_rst,
    uint8_t   burst_mode,
    uint16_t *out_mr0
)
{
    uint16_t cl_code;
    uint16_t wr_code;
    uint16_t val;

    if ((out_mr0 == NULL) || (burst_mode > 2U)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    /* JESD79-4 Table 2 CAS Latency {A12, A6:A4, A2} */
    switch (cl) {
        case  9U: cl_code = 0x00U; break;
        case 10U: cl_code = 0x01U; break;
        case 11U: cl_code = 0x02U; break;
        case 12U: cl_code = 0x03U; break;
        case 13U: cl_code = 0x04U; break;
        case 14U: cl_code = 0x05U; break;
        case 15U: cl_code = 0x06U; break;
        case 16U: cl_code = 0x07U; break;
        case 17U: cl_code = 0x0DU; break;
        case 18U: cl_code = 0x08U; break;
        case 19U: cl_code = 0x0EU; break;
        case 20U: cl_code = 0x09U; break;
        case 21U: cl_code = 0x0FU; break;
        case 22U: cl_code = 0x0AU; break;
        case 23U: cl_code = 0x0CU; break;
        case 24U: cl_code = 0x0BU; break;
        default:  return DDR4IP_ERR_INVALID_ARG;
    }

    /* JESD79-4 Table 2 Write Recovery & Read-to-Precharge {A13, A11:A9} */
    switch (twr) {
        case 10U: wr_code = 0x00U; break;
        case 12U: wr_code = 0x01U; break;
        case 14U: wr_code = 0x02U; break;
        case 16U: wr_code = 0x03U; break;
        case 18U: wr_code = 0x04U; break;
        case 20U: wr_code = 0x05U; break;
        case 22U: wr_code = 0x07U; break;
        case 24U: wr_code = 0x06U; break;
        case 26U: wr_code = 0x08U; break;
        default:  return DDR4IP_ERR_INVALID_ARG;
    }

    val  = (uint16_t)(burst_mode & 0x03U);
    val |= (uint16_t)((cl_code & 0x01U) << 2U);
    val |= (uint16_t)(((cl_code >> 1U) & 0x07U) << 4U);
    val |= (uint16_t)(((cl_code >> 4U) & 0x01U) << 12U);
    if (dll_rst != 0U) {
        val |= (uint16_t)(1U << 8U);
    }
    val |= (uint16_t)((wr_code & 0x07U) << 9U);
    val |= (uint16_t)(((wr_code >> 3U) & 0x01U) << 13U);

    *out_mr0 = val;
    return DDR4IP_OK;
}

ddr4ip_status_t ddr4ip_encode_mr1(
    uint8_t   dll_en,
    uint8_t   dic_code,
    uint8_t   al_code,
    uint8_t   rtt_nom_code,
    uint16_t *out_mr1
)
{
    uint16_t val;

    if ((out_mr1 == NULL) || (dic_code > 1U) || (al_code > 2U) || (rtt_nom_code > 7U)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    val  = (dll_en != 0U) ? 0x0001U : 0x0000U;
    val |= (uint16_t)((uint16_t)(dic_code & 0x03U) << 1U);
    val |= (uint16_t)((uint16_t)(al_code & 0x03U) << 3U);
    val |= (uint16_t)((uint16_t)(rtt_nom_code & 0x07U) << 8U);

    *out_mr1 = val;
    return DDR4IP_OK;
}

ddr4ip_status_t ddr4ip_encode_mr2(
    uint8_t   cwl,
    uint8_t   rtt_wr_code,
    uint16_t *out_mr2
)
{
    uint16_t cwl_code;

    if ((out_mr2 == NULL) || (rtt_wr_code > 3U)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    /* JESD79-4 Table 5 CAS Write Latency (MR2[5:3]) */
    switch (cwl) {
        case  9U: cwl_code = 0U; break;
        case 10U: cwl_code = 1U; break;
        case 11U: cwl_code = 2U; break;
        case 12U: cwl_code = 3U; break;
        case 14U: cwl_code = 4U; break;
        case 16U: cwl_code = 5U; break;
        case 18U: cwl_code = 6U; break;
        case 20U: cwl_code = 7U; break;
        default:  return DDR4IP_ERR_INVALID_ARG;
    }

    *out_mr2 = (uint16_t)((cwl_code << 3U) | ((uint16_t)(rtt_wr_code & 0x03U) << 9U));
    return DDR4IP_OK;
}

ddr4ip_status_t ddr4ip_encode_mr3(
    ddr4ip_fgr_mode_t fgr_mode,
    uint16_t         *out_mr3
)
{
    uint16_t fgr_bits;

    if (out_mr3 == NULL) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    switch (fgr_mode) {
        case DDR4IP_FGR_1X: fgr_bits = 0U; break;
        case DDR4IP_FGR_2X: fgr_bits = 1U; break;
        case DDR4IP_FGR_4X: fgr_bits = 2U; break;
        default:            return DDR4IP_ERR_INVALID_ARG;
    }

    /* JESD79-4 Table 7 Fine Granularity Refresh Mode in MR3[8:6] */
    *out_mr3 = (uint16_t)(fgr_bits << 6U);
    return DDR4IP_OK;
}

ddr4ip_status_t ddr4ip_encode_mr6(
    uint8_t   tccd_l,
    uint8_t   vref_range,
    uint8_t   vref_val,
    uint16_t *out_mr6
)
{
    uint16_t ccd_code;

    if ((out_mr6 == NULL) || (tccd_l < 4U) || (tccd_l > 8U) ||
        (vref_range > 1U) || (vref_val > 50U)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    /* JESD79-4 Table 13 tCCD_L encoding in MR6[12:10]: 4->000 .. 8->100 */
    ccd_code = (uint16_t)(tccd_l - 4U);
    *out_mr6 = (uint16_t)((ccd_code << 10U) |
                          ((uint16_t)(vref_range & 0x01U) << 6U) |
                          (uint16_t)(vref_val & 0x3FU));
    return DDR4IP_OK;
}

ddr4ip_status_t ddr4ip_get_jedec_preset(
    ddr4ip_speed_bin_t     speed_bin,
    ddr4ip_density_t       density,
    ddr4ip_jedec_preset_t *out_preset
)
{
    const ddr4ip_speed_entry_t *sp;
    const ddr4ip_rfc_entry_t   *rf;
    ddr4ip_status_t             st;

    if ((out_preset == NULL) ||
        ((int)speed_bin < 0) || (speed_bin >= DDR4IP_SPEED_COUNT) ||
        ((int)density < 0)   || (density >= DDR4IP_DENSITY_COUNT)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    sp = &g_speed_table[speed_bin];
    rf = &g_rfc_table[speed_bin][density];

    out_preset->data_rate_mts = sp->data_rate_mts;
    out_preset->dfi_clk_khz   = sp->dfi_clk_khz;
    out_preset->trcd          = sp->trcd;
    out_preset->trp           = sp->trp;
    out_preset->tras          = sp->tras;
    out_preset->trc           = sp->trc;
    out_preset->trrd_s        = sp->trrd_s;
    out_preset->trrd_l        = sp->trrd_l;
    out_preset->tfaw          = sp->tfaw;
    out_preset->tccd_s        = sp->tccd_s;
    out_preset->tccd_l        = sp->tccd_l;
    out_preset->twtr_s        = sp->twtr_s;
    out_preset->twtr_l        = sp->twtr_l;
    out_preset->trtw          = sp->trtw;
    out_preset->trtp          = sp->trtp;
    out_preset->twr           = sp->twr;
    out_preset->cl            = sp->cl;
    out_preset->cwl           = sp->cwl;

    out_preset->trfc1_ck      = rf->trfc1_ck;
    out_preset->trfc2_ck      = rf->trfc2_ck;
    out_preset->trfc4_ck      = rf->trfc4_ck;
    out_preset->trefi_dfi     = sp->trefi_dfi;
    out_preset->tmrd          = sp->tmrd;
    out_preset->tmod          = sp->tmod;
    out_preset->txp           = sp->txp;
    out_preset->tcke          = sp->tcke;
    out_preset->tzqinit       = sp->tzqinit;
    out_preset->tzqcs         = sp->tzqcs;
    out_preset->txs_dfi       = rf->txs_dfi;

    out_preset->tphy_wrlat    = sp->tphy_wrlat;
    out_preset->trddata_en    = sp->trddata_en;
    out_preset->tphy_wrdata   = 0U;
    out_preset->odt_wr_dur    = 6U;
    out_preset->odt_rd_dur    = 6U;

    /* Encode standard JEDEC Mode Registers:
     * MR0: BC4/BL8 On-The-Fly (1), DLL Reset = 1
     * MR1: DLL Enable = 1, RZQ/7 (34 Ohm) driver, AL = 0, RTT_NOM = RZQ/4 (60 Ohm)
     * MR2: CWL per speed bin, RTT_WR = RZQ/2 (120 Ohm)
     * MR3: 1x FGR, MPR disabled
     * MR4: 1tCK preamble, CS-to-cmd latency disabled
     * MR5: Data Mask (DM_n) enabled (A10 = 1 -> 0x0400)
     * MR6: tCCD_L per speed bin, VrefDQ Range 1 code 0x18 (~75.6% / nominal)
     */
    st = ddr4ip_encode_mr0(sp->cl, sp->twr, 1U, 1U, &out_preset->mr0);
    if (st != DDR4IP_OK) {
        return st;
    }
    st = ddr4ip_encode_mr1(1U, 0U, 0U, 1U, &out_preset->mr1);
    if (st != DDR4IP_OK) {
        return st;
    }
    st = ddr4ip_encode_mr2(sp->cwl, 1U, &out_preset->mr2);
    if (st != DDR4IP_OK) {
        return st;
    }
    st = ddr4ip_encode_mr3(DDR4IP_FGR_1X, &out_preset->mr3);
    if (st != DDR4IP_OK) {
        return st;
    }
    out_preset->mr4 = 0x0000U;
    out_preset->mr5 = 0x0400U;
    st = ddr4ip_encode_mr6(sp->tccd_l, 0U, 0x18U, &out_preset->mr6);
    if (st != DDR4IP_OK) {
        return st;
    }

    return DDR4IP_OK;
}

/* ========================================================================== */
/* 4. Core Initialization & PHY Training / BIST APIs                          */
/* ========================================================================== */

ddr4ip_status_t ddr4ip_init(const ddr4ip_dev_t *dev, const ddr4ip_init_cfg_t *cfg)
{
    ddr4ip_jedec_preset_t preset;
    ddr4ip_status_t       st;
    uint32_t              ctrl_id;
    uint32_t              phy_id;
    uint32_t              limit;
    uint32_t              iter;
    uint16_t              trfc_sel;
    uint16_t              mr3_val;
    uint8_t               row_w;
    uint8_t               p0_w;
    uint8_t               p1_w;
    uint8_t               age_l;
    uint8_t               rwb_l;
    uint32_t              reg_val;

    if ((ddr4ip_dev_valid(dev) == 0U) || (cfg == NULL)) {
        return DDR4IP_ERR_INVALID_ARG;
    }
    if (((int)cfg->fgr_mode < 0) || (cfg->fgr_mode > DDR4IP_FGR_4X) ||
        ((int)cfg->page_policy < 0) || (cfg->page_policy > DDR4IP_PAGE_ADAPTIVE) ||
        ((int)cfg->addr_map < 0) || (cfg->addr_map > DDR4IP_MAP_ROW_BA_BG_RK_COL)) {
        return DDR4IP_ERR_INVALID_ARG;
    }
    if ((cfg->row_width != 0U) && ((cfg->row_width < 14U) || (cfg->row_width > 17U))) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    st = ddr4ip_get_jedec_preset(cfg->speed_bin, cfg->density, &preset);
    if (st != DDR4IP_OK) {
        return st;
    }

    /* 1. Verify Hardware Identification Registers */
    ctrl_id = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_ID);
    phy_id  = ddr4ip_reg_read(dev, DDR4IP_REG_PHY_ID);
    if ((ctrl_id != DDR4IP_EXPECTED_CTRL_ID) || (phy_id != DDR4IP_EXPECTED_PHY_ID)) {
        return DDR4IP_ERR_BAD_HW_ID;
    }

    /* 2. Wait for TSMC N28 Hard Macro Analog PLL, ZQ Calibration, and Master DLL Lock */
    limit = ddr4ip_get_poll_limit(dev);
    for (iter = 0U; iter < limit; iter++) {
        reg_val = ddr4ip_reg_read(dev, DDR4IP_REG_PHY_STATUS);
        if ((reg_val & DDR4IP_PHY_STS_ANALOG_READY) == DDR4IP_PHY_STS_ANALOG_READY) {
            break;
        }
    }
    if (iter >= limit) {
        return DDR4IP_ERR_TIMEOUT;
    }

    /* 3. Select FGR-adjusted tRFC and MR3 */
    st = ddr4ip_encode_mr3(cfg->fgr_mode, &mr3_val);
    if (st != DDR4IP_OK) {
        return st;
    }
    if (cfg->fgr_mode == DDR4IP_FGR_4X) {
        trfc_sel = preset.trfc4_ck;
    } else if (cfg->fgr_mode == DDR4IP_FGR_2X) {
        trfc_sel = preset.trfc2_ck;
    } else {
        trfc_sel = preset.trfc1_ck;
    }

    /* 4. Program JEDEC AC Timings (CTRL_TIMING0..6) and DFI Timings */
    reg_val = ((uint32_t)preset.trcd) |
              ((uint32_t)preset.trp  << 8U) |
              ((uint32_t)preset.tras << 16U) |
              ((uint32_t)preset.trc  << 24U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_TIMING0, reg_val);

    reg_val = ((uint32_t)preset.trrd_s) |
              ((uint32_t)preset.trrd_l << 8U) |
              ((uint32_t)preset.tfaw   << 16U) |
              ((uint32_t)preset.tccd_s << 24U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_TIMING1, reg_val);

    reg_val = ((uint32_t)preset.tccd_l) |
              ((uint32_t)preset.twtr_s << 8U) |
              ((uint32_t)preset.twtr_l << 16U) |
              ((uint32_t)preset.trtw   << 24U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_TIMING2, reg_val);

    reg_val = ((uint32_t)preset.trtp) |
              ((uint32_t)preset.twr << 8U) |
              ((uint32_t)preset.cl  << 16U) |
              ((uint32_t)preset.cwl << 24U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_TIMING3, reg_val);

    reg_val = ((uint32_t)trfc_sel) |
              ((uint32_t)preset.trefi_dfi << 16U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_TIMING4, reg_val);

    reg_val = ((uint32_t)preset.tmrd) |
              ((uint32_t)preset.tmod << 8U) |
              ((uint32_t)preset.txp  << 16U) |
              ((uint32_t)preset.tcke << 24U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_TIMING5, reg_val);

    reg_val = ((uint32_t)preset.tzqinit) |
              ((uint32_t)preset.tzqcs   << 16U) |
              ((uint32_t)preset.txs_dfi << 24U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_TIMING6, reg_val);

    reg_val = ((uint32_t)preset.tphy_wrlat) |
              ((uint32_t)preset.trddata_en               << 8U) |
              ((uint32_t)(preset.tphy_wrdata & 0x0FU)    << 16U) |
              ((uint32_t)(preset.odt_wr_dur  & 0x0FU)    << 20U) |
              ((uint32_t)(preset.odt_rd_dur  & 0x0FU)    << 24U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_DFI_TIM, reg_val);

    /* 5. Program Mode Registers MR0..MR6 */
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_MR01, ((uint32_t)preset.mr1 << 16U) | (uint32_t)preset.mr0);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_MR23, ((uint32_t)mr3_val    << 16U) | (uint32_t)preset.mr2);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_MR45, ((uint32_t)preset.mr5 << 16U) | (uint32_t)preset.mr4);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_MR6,  (uint32_t)preset.mr6);

    /* 6. Program Address Mapper, Multi-Port QoS & Interrupt Mask */
    row_w = (cfg->row_width != 0U) ? cfg->row_width : 16U;
    reg_val = ((uint32_t)cfg->addr_map & 0x03U) |
              (((uint32_t)row_w & 0x0FU) << 4U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_ADDR_MAP, reg_val);

    p0_w  = (cfg->p0_qos_weight  != 0U) ? cfg->p0_qos_weight  : 4U;
    p1_w  = (cfg->p1_qos_weight  != 0U) ? cfg->p1_qos_weight  : 4U;
    age_l = (cfg->age_limit      != 0U) ? cfg->age_limit      : 32U;
    rwb_l = (cfg->rw_batch_limit != 0U) ? cfg->rw_batch_limit : 8U;
    reg_val = ((uint32_t)p0_w) |
              ((uint32_t)p1_w  << 8U) |
              ((uint32_t)age_l << 16U) |
              ((uint32_t)rwb_l << 24U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_QOS_CFG, reg_val);

    /* Clear any stale IRQ/ECC flags before unmasking interrupts */
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_ECC_STAT,
                     DDR4IP_ECC_STAT_SBE_STICKY | DDR4IP_ECC_STAT_DBE_STICKY);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_IRQ_STAT, DDR4IP_IRQ_ALL_MASK);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_IRQ_EN, cfg->irq_enable_mask & DDR4IP_IRQ_ALL_MASK);

    /* 7. Assemble CTRL_CFG and Trigger JESD79-4 Power-Up & MRS Sequence */
    reg_val = DDR4IP_CTRL_CFG_INIT_START;
    if (cfg->ecc_enable != 0U) {
        reg_val |= DDR4IP_CTRL_CFG_ECC_EN;
    }
    if (cfg->bc4_enable != 0U) {
        reg_val |= DDR4IP_CTRL_CFG_BC4_EN;
    }
    if (cfg->auto_precharge != 0U) {
        reg_val |= DDR4IP_CTRL_CFG_AUTO_PRE;
    }
    reg_val |= (((uint32_t)cfg->fgr_mode & 0x03U) << DDR4IP_CTRL_CFG_FGR_SHIFT);
    if (cfg->fast_init != 0U) {
        reg_val |= DDR4IP_CTRL_CFG_FAST_INIT;
    }
    reg_val |= (((uint32_t)cfg->page_policy & 0x03U) << DDR4IP_CTRL_CFG_PAGE_POL_SHIFT);
    if (cfg->zqcs_enable != 0U) {
        reg_val |= DDR4IP_CTRL_CFG_ZQCS_EN;
    }
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_CFG, reg_val);

    /* 8. Poll CTRL_STATUS until INIT_DONE asserts (or FATAL_ERR aborts) */
    for (iter = 0U; iter < limit; iter++) {
        reg_val = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_STATUS);
        if ((reg_val & DDR4IP_CTRL_STS_FATAL_ERR) != 0U) {
            return DDR4IP_ERR_FATAL_HW;
        }
        if ((reg_val & DDR4IP_CTRL_STS_INIT_DONE) != 0U) {
            return DDR4IP_OK;
        }
    }

    return DDR4IP_ERR_TIMEOUT;
}

ddr4ip_status_t ddr4ip_run_phy_training(
    const ddr4ip_dev_t *dev,
    uint32_t            stage_mask,
    uint8_t             enable_vt_track,
    uint16_t            vt_interval_dfi,
    uint8_t             vt_step_limit
)
{
    uint32_t phy_ctrl;
    uint32_t phy_sts;
    uint32_t limit;
    uint32_t iter;

    if (ddr4ip_dev_valid(dev) == 0U) {
        return DDR4IP_ERR_INVALID_ARG;
    }
    if ((stage_mask & DDR4IP_PHY_TRAIN_ALL_STAGES) == 0U) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    /* Configure periodic VT drift tracker parameters prior to enabling */
    if (enable_vt_track != 0U) {
        uint16_t eff_int  = (vt_interval_dfi != 0U) ? vt_interval_dfi : 1024U;
        uint8_t  eff_step = (vt_step_limit   != 0U) ? vt_step_limit   : 4U;
        ddr4ip_reg_write(dev, DDR4IP_REG_PHY_VT_CFG,
                         ((uint32_t)eff_step << 16U) | (uint32_t)eff_int);
    }

    /* Launch hardware training engine (self-clearing TRAIN_START pulse) */
    phy_ctrl = DDR4IP_PHY_CTRL_TRAIN_EN |
               DDR4IP_PHY_CTRL_TRAIN_START |
               (stage_mask & DDR4IP_PHY_TRAIN_ALL_STAGES);
    if (enable_vt_track != 0U) {
        phy_ctrl |= DDR4IP_PHY_CTRL_VT_TRACK_EN;
    }
    ddr4ip_reg_write(dev, DDR4IP_REG_PHY_CTRL, phy_ctrl);

    limit = ddr4ip_get_poll_limit(dev);
    for (iter = 0U; iter < limit; iter++) {
        phy_sts = ddr4ip_reg_read(dev, DDR4IP_REG_PHY_STATUS);
        if ((phy_sts & DDR4IP_PHY_STS_TRAIN_ERR) != 0U) {
            return DDR4IP_ERR_TRAIN_FAILED;
        }
        if ((phy_sts & DDR4IP_PHY_STS_TRAIN_DONE) != 0U) {
            return DDR4IP_OK;
        }
    }

    return DDR4IP_ERR_TIMEOUT;
}

ddr4ip_status_t ddr4ip_get_eye_margins(
    const ddr4ip_dev_t  *dev,
    ddr4ip_eye_report_t *out_report
)
{
    uint32_t vref_reg;
    uint8_t  ln;
    uint8_t  min_rd;
    uint8_t  min_wr;

    if ((ddr4ip_dev_valid(dev) == 0U) || (out_report == NULL)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    vref_reg = ddr4ip_reg_read(dev, DDR4IP_REG_PHY_VREF_CFG);
    out_report->num_lanes      = dev->num_lanes;
    out_report->rx_vref_code   = (uint8_t)(vref_reg & 0x7FU);
    out_report->dram_vref_code = (uint8_t)((vref_reg >> 8U) & 0x7FU);
    out_report->zq_pu_code     = (uint8_t)((vref_reg >> 16U) & 0xFFU);
    out_report->zq_pd_code     = (uint8_t)((vref_reg >> 24U) & 0xFFU);

    min_rd = 0xFFU;
    min_wr = 0xFFU;

    for (ln = 0U; ln < DDR4IP_MAX_DBYTE_LANES; ln++) {
        ddr4ip_lane_margin_t *entry = &out_report->lanes[ln];
        if (ln < dev->num_lanes) {
            uint32_t dly_reg;
            uint32_t eye_reg;
            uint8_t  rd_l;
            uint8_t  rd_r;
            uint8_t  wr_l;
            uint8_t  wr_r;

            ddr4ip_reg_write(dev, DDR4IP_REG_PHY_LANE_SEL, (uint32_t)ln);
            dly_reg = ddr4ip_reg_read(dev, DDR4IP_REG_PHY_LANE_DLY);
            eye_reg = ddr4ip_reg_read(dev, DDR4IP_REG_PHY_EYE_MARGIN);

            rd_l = (uint8_t)(eye_reg & 0xFFU);
            rd_r = (uint8_t)((eye_reg >> 8U) & 0xFFU);
            wr_l = (uint8_t)((eye_reg >> 16U) & 0xFFU);
            wr_r = (uint8_t)((eye_reg >> 24U) & 0xFFU);

            entry->lane_id      = ln;
            entry->wlvl_dly     = (uint8_t)(dly_reg & 0xFFU);
            entry->gate_dly     = (uint8_t)((dly_reg >> 8U) & 0xFFU);
            entry->rd_eye_dly   = (uint8_t)((dly_reg >> 16U) & 0xFFU);
            entry->wr_eye_dly   = (uint8_t)((dly_reg >> 24U) & 0xFFU);
            entry->rd_eye_left  = rd_l;
            entry->rd_eye_right = rd_r;
            entry->rd_eye_width = (rd_r >= rd_l) ? (uint8_t)((rd_r - rd_l) + 1U) : 0U;
            entry->wr_eye_left  = wr_l;
            entry->wr_eye_right = wr_r;
            entry->wr_eye_width = (wr_r >= wr_l) ? (uint8_t)((wr_r - wr_l) + 1U) : 0U;

            if (entry->rd_eye_width < min_rd) {
                min_rd = entry->rd_eye_width;
            }
            if (entry->wr_eye_width < min_wr) {
                min_wr = entry->wr_eye_width;
            }
        } else {
            entry->lane_id      = ln;
            entry->wlvl_dly     = 0U;
            entry->gate_dly     = 0U;
            entry->rd_eye_dly   = 0U;
            entry->wr_eye_dly   = 0U;
            entry->rd_eye_left  = 0U;
            entry->rd_eye_right = 0U;
            entry->rd_eye_width = 0U;
            entry->wr_eye_left  = 0U;
            entry->wr_eye_right = 0U;
            entry->wr_eye_width = 0U;
        }
    }

    out_report->min_rd_eye_width = (min_rd == 0xFFU) ? 0U : min_rd;
    out_report->min_wr_eye_width = (min_wr == 0xFFU) ? 0U : min_wr;
    return DDR4IP_OK;
}

ddr4ip_status_t ddr4ip_run_phy_bist(
    const ddr4ip_dev_t   *dev,
    uint16_t              burst_len,
    uint16_t              lfsr_seed,
    uint8_t               io_pad_loopback,
    ddr4ip_bist_report_t *out_report
)
{
    uint32_t saved_ctrl;
    uint32_t bist_ctrl;
    uint32_t phy_sts;
    uint32_t limit;
    uint32_t iter;
    uint16_t eff_seed;
    uint16_t err_cnt;

    if ((ddr4ip_dev_valid(dev) == 0U) || (burst_len == 0U)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    eff_seed = (lfsr_seed != 0U) ? lfsr_seed : 0xACE1U;
    ddr4ip_reg_write(dev, DDR4IP_REG_PHY_BIST_CFG,
                     ((uint32_t)eff_seed << 16U) | (uint32_t)burst_len);

    saved_ctrl = ddr4ip_reg_read(dev, DDR4IP_REG_PHY_CTRL) & ~DDR4IP_PHY_CTRL_TRAIN_START;

    /* Ensure rising edge on BIST_EN */
    ddr4ip_reg_write(dev, DDR4IP_REG_PHY_CTRL, saved_ctrl & ~DDR4IP_PHY_CTRL_BIST_EN);

    bist_ctrl = (saved_ctrl & ~DDR4IP_PHY_CTRL_BIST_LOOPBACK) | DDR4IP_PHY_CTRL_BIST_EN;
    if (io_pad_loopback == 0U) {
        /* BIST_LOOPBACK=1 selects internal digital DBYTE loopback; 0 selects IO macro pad loopback */
        bist_ctrl |= DDR4IP_PHY_CTRL_BIST_LOOPBACK;
    }
    ddr4ip_reg_write(dev, DDR4IP_REG_PHY_CTRL, bist_ctrl);

    limit = ddr4ip_get_poll_limit(dev);
    phy_sts = 0U;
    for (iter = 0U; iter < limit; iter++) {
        phy_sts = ddr4ip_reg_read(dev, DDR4IP_REG_PHY_STATUS);
        if ((phy_sts & DDR4IP_PHY_STS_BIST_DONE) != 0U) {
            break;
        }
    }

    err_cnt = (uint16_t)(ddr4ip_reg_read(dev, DDR4IP_REG_PHY_BIST_ERR) & 0xFFFFU);

    /* Deassert BIST_EN so mission-mode DFI traffic can resume */
    ddr4ip_reg_write(dev, DDR4IP_REG_PHY_CTRL, saved_ctrl & ~DDR4IP_PHY_CTRL_BIST_EN);

    if (iter >= limit) {
        return DDR4IP_ERR_TIMEOUT;
    }

    if (out_report != NULL) {
        out_report->burst_len = burst_len;
        out_report->lfsr_seed = eff_seed;
        out_report->err_count = err_cnt;
        out_report->passed    = (((phy_sts & DDR4IP_PHY_STS_BIST_PASS) != 0U) &&
                                 (err_cnt == 0U)) ? 1U : 0U;
    }

    if (((phy_sts & DDR4IP_PHY_STS_BIST_PASS) == 0U) || (err_cnt != 0U)) {
        return DDR4IP_ERR_BIST_FAILED;
    }

    return DDR4IP_OK;
}

/* ========================================================================== */
/* 5. RAS SECDED ECC, Interrupt Handling, Low-Power & Telemetry APIs          */
/* ========================================================================== */

ddr4ip_status_t ddr4ip_cfg_ecc_scrub(
    const ddr4ip_dev_t *dev,
    uint8_t             enable,
    uint16_t            interval_dfi,
    uint16_t            max_blocks
)
{
    uint32_t ctrl_cfg;

    if (ddr4ip_dev_valid(dev) == 0U) {
        return DDR4IP_ERR_INVALID_ARG;
    }
    if ((enable != 0U) && ((interval_dfi == 0U) || (max_blocks == 0U))) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    if (enable != 0U) {
        ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_SCRUB_CFG,
                         ((uint32_t)max_blocks << 16U) | (uint32_t)interval_dfi);
    }

    ctrl_cfg = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_CFG);
    if (enable != 0U) {
        ctrl_cfg |= (DDR4IP_CTRL_CFG_ECC_EN | DDR4IP_CTRL_CFG_SCRUB_EN);
    } else {
        ctrl_cfg &= ~DDR4IP_CTRL_CFG_SCRUB_EN;
    }
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_CFG, ctrl_cfg);

    return DDR4IP_OK;
}

ddr4ip_status_t ddr4ip_inject_ecc_error(
    const ddr4ip_dev_t   *dev,
    ddr4ip_ecc_inj_type_t inj_type,
    uint8_t               inject_once,
    uint8_t               bit0_pos,
    uint8_t               bit1_pos
)
{
    uint32_t max_codeword_bits;
    uint32_t inj_reg;

    if (ddr4ip_dev_valid(dev) == 0U) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    if (inj_type == DDR4IP_ECC_INJ_NONE) {
        ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_ECC_INJ, 0U);
        return DDR4IP_OK;
    }

    if ((inj_type != DDR4IP_ECC_INJ_SBE) && (inj_type != DDR4IP_ECC_INJ_DBE)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    max_codeword_bits = (uint32_t)dev->num_lanes * 8U;
    if ((uint32_t)bit0_pos >= max_codeword_bits) {
        return DDR4IP_ERR_INVALID_ARG;
    }
    if ((inj_type == DDR4IP_ECC_INJ_DBE) &&
        (((uint32_t)bit1_pos >= max_codeword_bits) || (bit0_pos == bit1_pos))) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    inj_reg = 0x01U | /* INJ_EN */
              ((inject_once != 0U) ? 0x02U : 0x00U) |
              (((uint32_t)inj_type & 0x03U) << 2U) |
              ((uint32_t)bit0_pos << 4U) |
              ((uint32_t)bit1_pos << 12U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_ECC_INJ, inj_reg);

    return DDR4IP_OK;
}

ddr4ip_status_t ddr4ip_handle_irq(
    const ddr4ip_dev_t *dev,
    ddr4ip_irq_event_t *out_event
)
{
    uint32_t irq_stat;
    uint32_t irq_en;
    uint32_t active_irqs;
    uint32_t ecc_stat;
    uint32_t ecc_w1c;

    if ((ddr4ip_dev_valid(dev) == 0U) || (out_event == NULL)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    irq_stat    = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_IRQ_STAT) & DDR4IP_IRQ_ALL_MASK;
    irq_en      = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_IRQ_EN)   & DDR4IP_IRQ_ALL_MASK;
    active_irqs = irq_stat & irq_en;

    ecc_stat = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_ECC_STAT);

    out_event->irq_pending   = active_irqs;
    out_event->sbe_detected  = ((ecc_stat & DDR4IP_ECC_STAT_SBE_STICKY) != 0U) ? 1U : 0U;
    out_event->dbe_detected  = ((ecc_stat & DDR4IP_ECC_STAT_DBE_STICKY) != 0U) ? 1U : 0U;
    out_event->last_syndrome = (uint8_t)((ecc_stat >> 8U) & 0xFFU);
    out_event->sbe_total_cnt = (uint8_t)((ecc_stat >> 16U) & 0xFFU);
    out_event->dbe_total_cnt = (uint8_t)((ecc_stat >> 24U) & 0xFFU);
    out_event->last_err_addr = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_ECC_ADDR);

    /* Write-1-to-Clear serviced ECC sticky flags and latched IRQ status bits */
    ecc_w1c = ecc_stat & (DDR4IP_ECC_STAT_SBE_STICKY | DDR4IP_ECC_STAT_DBE_STICKY);
    if (ecc_w1c != 0U) {
        ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_ECC_STAT, ecc_w1c);
    }
    if (irq_stat != 0U) {
        ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_IRQ_STAT, irq_stat);
    }

    return DDR4IP_OK;
}

ddr4ip_status_t ddr4ip_enter_self_refresh(const ddr4ip_dev_t *dev)
{
    uint32_t cfg_val;
    uint32_t limit;
    uint32_t iter;

    if (ddr4ip_dev_valid(dev) == 0U) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    /* Mutually exclusive with Power-Down: clear PD_REQ and assert SR_REQ */
    cfg_val  = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_CFG);
    cfg_val &= ~DDR4IP_CTRL_CFG_PD_REQ;
    cfg_val |= DDR4IP_CTRL_CFG_SR_REQ;
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_CFG, cfg_val);

    limit = ddr4ip_get_poll_limit(dev);
    for (iter = 0U; iter < limit; iter++) {
        if ((ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_STATUS) & DDR4IP_CTRL_STS_SR_ACTIVE) != 0U) {
            return DDR4IP_OK;
        }
    }
    return DDR4IP_ERR_TIMEOUT;
}

ddr4ip_status_t ddr4ip_exit_self_refresh(const ddr4ip_dev_t *dev)
{
    uint32_t cfg_val;
    uint32_t limit;
    uint32_t iter;

    if (ddr4ip_dev_valid(dev) == 0U) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    cfg_val  = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_CFG);
    cfg_val &= ~DDR4IP_CTRL_CFG_SR_REQ;
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_CFG, cfg_val);

    limit = ddr4ip_get_poll_limit(dev);
    for (iter = 0U; iter < limit; iter++) {
        if ((ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_STATUS) & DDR4IP_CTRL_STS_SR_ACTIVE) == 0U) {
            return DDR4IP_OK;
        }
    }
    return DDR4IP_ERR_TIMEOUT;
}

ddr4ip_status_t ddr4ip_enter_power_down(const ddr4ip_dev_t *dev)
{
    uint32_t cfg_val;
    uint32_t limit;
    uint32_t iter;

    if (ddr4ip_dev_valid(dev) == 0U) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    cfg_val  = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_CFG);
    cfg_val &= ~DDR4IP_CTRL_CFG_SR_REQ;
    cfg_val |= DDR4IP_CTRL_CFG_PD_REQ;
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_CFG, cfg_val);

    limit = ddr4ip_get_poll_limit(dev);
    for (iter = 0U; iter < limit; iter++) {
        if ((ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_STATUS) & DDR4IP_CTRL_STS_PD_ACTIVE) != 0U) {
            return DDR4IP_OK;
        }
    }
    return DDR4IP_ERR_TIMEOUT;
}

ddr4ip_status_t ddr4ip_exit_power_down(const ddr4ip_dev_t *dev)
{
    uint32_t cfg_val;
    uint32_t limit;
    uint32_t iter;

    if (ddr4ip_dev_valid(dev) == 0U) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    cfg_val  = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_CFG);
    cfg_val &= ~DDR4IP_CTRL_CFG_PD_REQ;
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_CFG, cfg_val);

    limit = ddr4ip_get_poll_limit(dev);
    for (iter = 0U; iter < limit; iter++) {
        if ((ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_STATUS) & DDR4IP_CTRL_STS_PD_ACTIVE) == 0U) {
            return DDR4IP_OK;
        }
    }
    return DDR4IP_ERR_TIMEOUT;
}

ddr4ip_status_t ddr4ip_sw_cmd(
    const ddr4ip_dev_t  *dev,
    ddr4ip_sw_cmd_type_t cmd_type,
    uint8_t              rank_sel,
    uint8_t              mr_idx,
    uint32_t             addr_val
)
{
    uint32_t sw_reg;
    uint32_t limit;
    uint32_t iter;

    if (ddr4ip_dev_valid(dev) == 0U) {
        return DDR4IP_ERR_INVALID_ARG;
    }
    if (((int)cmd_type < 0) || (cmd_type > DDR4IP_SW_CMD_PREA) ||
        (rank_sel >= dev->num_ranks) || (mr_idx > 6U) || (addr_val > 0x1FFFFU)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    sw_reg = 0x01U | /* GO (self-clearing on hardware ack) */
             (((uint32_t)cmd_type & 0x07U) << 1U) |
             (((uint32_t)mr_idx   & 0x07U) << 4U) |
             (((uint32_t)rank_sel & 0x01U) << 7U) |
             ((addr_val & 0x1FFFFU) << 8U);
    ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_SW_CMD, sw_reg);

    limit = ddr4ip_get_poll_limit(dev);
    for (iter = 0U; iter < limit; iter++) {
        if ((ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_SW_CMD) & 0x01U) == 0U) {
            return DDR4IP_OK;
        }
    }
    return DDR4IP_ERR_TIMEOUT;
}

ddr4ip_status_t ddr4ip_read_perf_stats(
    const ddr4ip_dev_t  *dev,
    uint8_t              clear_after_read,
    ddr4ip_perf_stats_t *out_stats
)
{
    uint32_t rd_cnt;
    uint32_t wr_cnt;
    uint32_t hit_cnt;
    uint32_t miss_cnt;
    uint32_t sts_reg;
    uint64_t total_acc;

    if ((ddr4ip_dev_valid(dev) == 0U) || (out_stats == NULL)) {
        return DDR4IP_ERR_INVALID_ARG;
    }

    rd_cnt   = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_PERF_RD);
    wr_cnt   = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_PERF_WR);
    hit_cnt  = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_PERF_HIT);
    miss_cnt = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_PERF_MISS);
    sts_reg  = ddr4ip_reg_read(dev, DDR4IP_REG_CTRL_STATUS);

    out_stats->total_reads  = rd_cnt;
    out_stats->total_writes = wr_cnt;
    out_stats->row_hits     = hit_cnt;
    out_stats->row_misses   = miss_cnt;
    out_stats->active_banks = (uint8_t)((sts_reg >> 8U) & 0xFFU);

    total_acc = (uint64_t)hit_cnt + (uint64_t)miss_cnt;
    if (total_acc > 0ULL) {
        out_stats->hit_rate_permille = (uint32_t)(((uint64_t)hit_cnt * 1000ULL) / total_acc);
    } else {
        out_stats->hit_rate_permille = 0U;
    }

    if (clear_after_read != 0U) {
        ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_PERF_RD,   0U);
        ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_PERF_WR,   0U);
        ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_PERF_HIT,  0U);
        ddr4ip_reg_write(dev, DDR4IP_REG_CTRL_PERF_MISS, 0U);
    }

    return DDR4IP_OK;
}
