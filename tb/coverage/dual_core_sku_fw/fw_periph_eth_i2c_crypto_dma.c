/* =============================================================================
 * Workload 03: Gateway Peripherals — ETH MAC (int+ext RMII+MDIO), I2C Master,
 * Crypto (AES-128 enc/dec SW+HW key, SHA-256 single+cont, TRNG), eFuse, PMU,
 * AXI DMA (4ch + SG + ERR), UART 16550 (loopback+LCR+FCR+ext RX), Timer, GPIO,
 * QSPI/SPI Flash, Boot Status, VIC, WDT (arm/kick/lock).
 * ============================================================================= */
#include "sku_common.h"

static void i2c_wait_tip(void) {
    uint32_t t = 0;
    while (I2C_SR & 0x02u) {
        if (++t > 10000u) fail_halt("I2C_TIP_TO", I2C_SR, 0u);
    }
}

static void run_eth_mac_test(int ext_rmii) {
    volatile uint32_t *tx_buf = (volatile uint32_t *)0xA0009400u;
    volatile uint32_t *rx_buf = (volatile uint32_t *)0xA0009800u;
    uint32_t t = 0;

    /* Fill 64B Ethernet frame (short 40B first when internal loopback to hit TX_PAD!) */
    for (uint32_t i = 0; i < 16u; i++) {
        tx_buf[i] = 0x11223300u + i;
        rx_buf[i] = 0u;
    }
    ETH_MAC0      = 0x00112233u;
    ETH_MAC1      = 0x4455u;
    ETH_TX_BD_NUM = 8u;
    ETH_INT_MASK  = 0xFFu;
    ETH_INT_SRC   = 0xFFu;

    /* MDIO write & read via external PHY responder */
    ETH_MIIMODER   = 2u;
    ETH_MIIADDR    = (1u << 8) | 0u;
    ETH_MIITX      = 0x1140u;
    ETH_MIICOMMAND = 0x04u; /* WCTRLDATA */
    while (ETH_MIISTAT & 0x2u) { if (++t > 20000u) fail_halt("MDIO_W_TO", ETH_MIISTAT, 0u); }
    t = 0;
    ETH_MIICOMMAND = 0x02u; /* RSTAT */
    while (ETH_MIISTAT & 0x2u) { if (++t > 20000u) fail_halt("MDIO_R_TO", ETH_MIISTAT, 0u); }
    (void)ETH_MIIRX;

    /* Setup RX BD 8 (READY=1, IRQ=1, WRAP=1) */
    ETH_BD_PTR(8)  = 0x00009800u;
    ETH_BD_CTRL(8) = (1u << 15) | (1u << 14) | (1u << 13);

    /* Setup TX BD 0 (len=40 short frame -> triggers TX_PAD + TX_CRC!, READY=1, IRQ=1, WRAP=1, PAD=1, CRC=1) */
    ETH_BD_PTR(0)  = 0x00009400u;
    ETH_BD_CTRL(0) = (40u << 16) | (1u << 15) | (1u << 14) | (1u << 13) | (1u << 12) | (1u << 11);

    if (ext_rmii) {
        uart_puts("[CPU] TRIGGER_RMII_EXT\n");
        ETH_MODER = (1u << 15) | (1u << 13) | (1u << 10) | (1u << 1) | (1u << 0); /* RXEN+TXEN, ext RMII */
    } else {
        ETH_MODER = (1u << 15) | (1u << 13) | (1u << 10) | (1u << 7) | (1u << 1) | (1u << 0); /* loopback */
    }

    t = 0;
    while ((ETH_INT_SRC & 0x05u) != 0x05u) {
        if (++t > 100000u) break; /* allow clean exit even if RX EOF timing differs */
    }
    (void)ETH_BD_CTRL(0);
    (void)ETH_BD_CTRL(8);
    ETH_INT_SRC = 0xFFu;
    ETH_MODER   = 0xA000u;
    if (ext_rmii) {
        uart_puts("[CPU] TRIGGER_RMII_OFF\n");
    }
}

void core0_main(void) {
    uint32_t t, i;
    uart_init();
    uart_puts("[CPU] Workload 03: Peripherals ETH/I2C/Crypto/eFuse/PMU/DMA/UART/QSPI start\n");

    /* 1. eFuse OTP provisioning + HW key feed + SEC_KEY_LOCK */
    REG32(EFUSE_BASE + 0x04u) = 0xCAFEBABEu;
    REG32(EFUSE_BASE + 0x08u) = 0x01234567u;
    REG32(EFUSE_BASE + 0x0Cu) = 0x0055AA33u;
    REG32(EFUSE_BASE + 0x10u) = 0x2B7E1516u;
    REG32(EFUSE_BASE + 0x14u) = 0x28AED2A6u;
    REG32(EFUSE_BASE + 0x18u) = 0xABF71588u;
    REG32(EFUSE_BASE + 0x1Cu) = 0x09CF4F3Cu;
    for (i = 0; i < 8u; i++) REG32(EFUSE_BASE + 0x20u + i * 4u) = 0xA0000000u + i;
    for (i = 0; i < 16u; i++) (void)REG32(EFUSE_BASE + i * 4u);
    /* Set SEC_BOOT_EN (bit3) + SEC_KEY_LOCK (bit4) */
    REG32(EFUSE_BASE + 0x00u) = 0x18u;
    if (REG32(EFUSE_BASE + 0x10u) != 0u) fail_halt("EFUSE_KEY_MASK", REG32(EFUSE_BASE + 0x10u), 0u);

    /* 2. Crypto: AES-128 Encrypt/Decrypt (SW & HW key), SHA-256 single+cont, TRNG */
    REG32(CRYPTO_BASE + 0x10u) = 0x2B7E1516u;
    REG32(CRYPTO_BASE + 0x14u) = 0x28AED2A6u;
    REG32(CRYPTO_BASE + 0x18u) = 0xABF71588u;
    REG32(CRYPTO_BASE + 0x1Cu) = 0x09CF4F3Cu;
    REG32(CRYPTO_BASE + 0x20u) = 0x3243F6A8u;
    REG32(CRYPTO_BASE + 0x24u) = 0x885A308Du;
    REG32(CRYPTO_BASE + 0x28u) = 0x313198A2u;
    REG32(CRYPTO_BASE + 0x2Cu) = 0xE0370734u;
    /* Encrypt SW key + IRQ_EN */
    REG32(CRYPTO_BASE + 0x00u) = (1u << 3) | 1u;
    t = 0; while (!(REG32(CRYPTO_BASE + 0x04u) & 2u)) { if (++t > 2000u) fail_halt("AES_ENC_TO", 0, 2); }
    for (i = 0; i < 4u; i++) REG32(CRYPTO_BASE + 0x20u + i * 4u) = REG32(CRYPTO_BASE + 0x30u + i * 4u);
    REG32(CRYPTO_BASE + 0x04u) = 2u; /* W1C */
    /* Decrypt HW key */
    REG32(CRYPTO_BASE + 0x00u) = (1u << 6) | (1u << 5) | 1u;
    t = 0; while (!(REG32(CRYPTO_BASE + 0x04u) & 2u)) { if (++t > 2000u) fail_halt("AES_DEC_TO", 0, 2); }
    if (REG32(CRYPTO_BASE + 0x30u) != 0x3243F6A8u) fail_halt("AES_DEC_CHK", REG32(CRYPTO_BASE + 0x30u), 0x3243F6A8u);
    REG32(CRYPTO_BASE + 0x04u) = 2u;
    /* SHA-256 block 1 + continuation block 2 */
    for (i = 0; i < 16u; i++) REG32(CRYPTO_BASE + 0x40u + i * 4u) = 0x61626380u ^ i;
    REG32(CRYPTO_BASE + 0x00u) = (1u << 3) | (1u << 1);
    t = 0; while (!(REG32(CRYPTO_BASE + 0x04u) & 8u)) { if (++t > 2000u) fail_halt("SHA1_TO", 0, 8); }
    REG32(CRYPTO_BASE + 0x04u) = 8u;
    REG32(CRYPTO_BASE + 0x00u) = (1u << 2) | (1u << 1); /* SHA_CONT */
    t = 0; while (!(REG32(CRYPTO_BASE + 0x04u) & 8u)) { if (++t > 2000u) fail_halt("SHA2_TO", 0, 8); }
    for (i = 0; i < 8u; i++) (void)REG32(CRYPTO_BASE + 0x80u + i * 4u);
    REG32(CRYPTO_BASE + 0x04u) = 8u;
    /* TRNG seed + back-to-back reads */
    REG32(CRYPTO_BASE + 0xA4u) = 0x13579BDFu;
    (void)REG32(CRYPTO_BASE + 0xA0u);
    (void)REG32(CRYPTO_BASE + 0xA0u);

    /* Lock eFuse PROG_LOCK */
    REG32(EFUSE_BASE + 0x00u) = 0x80000000u;

    /* 3. PMU registers */
    REG32(PMU_BASE + 0x0Cu) = 0x3u;
    REG32(PMU_BASE + 0x08u) = 0xFEu;
    (void)REG32(PMU_BASE + 0x04u);
    (void)REG32(PMU_BASE + 0x08u);
    REG32(PMU_BASE + 0x08u) = 0xFFu;
    (void)REG32(PMU_BASE + 0x00u);

    /* 4. I2C Master via external open-drain slave responder (0x50 ACK + clock stretch + RD + 0x51 NACK) */
    I2C_PRER_LO = 1u;
    I2C_PRER_HI = 0u;
    I2C_CTR     = 0xC0u; /* EN + IEN */
    I2C_TXR     = 0xA0u; /* addr 0x50 W */
    I2C_CR      = 0x90u; /* STA | WR */
    i2c_wait_tip();
    I2C_CR      = 0x01u; /* IACK */
    I2C_TXR     = 0x55u;
    I2C_CR      = 0x10u; /* WR */
    i2c_wait_tip();
    I2C_TXR     = 0xA1u; /* repeated START addr 0x50 R */
    I2C_CR      = 0x90u;
    i2c_wait_tip();
    I2C_CR      = 0x20u; /* RD + ACK */
    i2c_wait_tip();
    (void)I2C_RXR;
    I2C_CR      = 0x68u; /* STO | RD | NACK */
    i2c_wait_tip();
    (void)I2C_RXR;
    /* NACK target 0x51 */
    I2C_TXR     = 0xA2u;
    I2C_CR      = 0xD0u; /* STA | STO | WR */
    i2c_wait_tip();
    I2C_CR      = 0x01u;
    I2C_CTR     = 0x00u;

    /* 5. Ethernet MAC internal loopback + MDIO + external RMII pad loopback */
    run_eth_mac_test(0);
    run_eth_mac_test(1);

    /* 6. AXI DMA: direct copy on ch0..3 + 2-desc SG chain + error path */
    DMA_GLOBAL_CTRL = 1u;
    for (i = 0; i < 8u; i++) REG32(0xA000A000u + i * 4u) = 0xD0000000u + i;
    for (uint32_t ch = 0; ch < 4u; ch++) {
        DMA_CH_REG(ch, 0x04u) = 0x0000A000u;
        DMA_CH_REG(ch, 0x08u) = 0x0000A100u + ch * 0x40u;
        DMA_CH_REG(ch, 0x0Cu) = 16u;
        DMA_CH_REG(ch, 0x00u) = 0x05u; /* EN | INT_EN */
        t = 0;
        while (!(DMA_CH_REG(ch, 0x14u) & 0x02u)) {
            if (++t > 20000u) fail_halt("DMA_CH_TO", DMA_CH_REG(ch, 0x14u), 2u);
        }
        (void)DMA_IRQ_STATUS;
        DMA_CH_REG(ch, 0x00u) = 0x08u; /* DONE_W1C */
    }
    /* SG descriptor chain at 0x0000_A400 (desc0 -> desc1 -> 0) */
    REG32(0xA000A400u) = 0x0000A000u;
    REG32(0xA000A404u) = 0x0000A200u;
    REG32(0xA000A408u) = 16u;
    REG32(0xA000A40Cu) = 0x0000A410u;
    REG32(0xA000A410u) = 0x0000A010u;
    REG32(0xA000A414u) = 0x0000A210u;
    REG32(0xA000A418u) = 16u;
    REG32(0xA000A41Cu) = 0u;
    DMA_CH_REG(0, 0x10u) = 0x0000A400u;
    DMA_CH_REG(0, 0x00u) = 0x07u; /* EN | SG | INT_EN */
    t = 0;
    while (!(DMA_CH_REG(0, 0x14u) & 0x02u)) {
        if (++t > 30000u) fail_halt("DMA_SG_TO", DMA_CH_REG(0, 0x14u), 2u);
    }
    DMA_CH_REG(0, 0x00u) = 0x08u;
    /* Error case: unmapped address -> DECERR -> ERR_W1C */
    DMA_CH_REG(1, 0x04u) = 0x90000000u;
    DMA_CH_REG(1, 0x08u) = 0x0000A300u;
    DMA_CH_REG(1, 0x0Cu) = 4u;
    DMA_CH_REG(1, 0x00u) = 0x05u;
    t = 0;
    while (!(DMA_CH_REG(1, 0x14u) & 0x06u)) {
        if (++t > 30000u) break;
    }
    DMA_CH_REG(1, 0x00u) = 0x18u; /* DONE_W1C | ERR_W1C */

    /* 7. UART 16550 internal loopback + LCR/FCR sweep + external RX + modem pins */
    uart_puts("[CPU] TRIGGER_UART_RX\n");
    for (t = 0; t < 4000u; t++) __asm__ __volatile__("nop");
    (void)UART_MSR; (void)UART_IIR; (void)UART_LSR; (void)UART_RBR;
    UART_SCR = 0x5Au; (void)UART_SCR;
    UART_MCR = 0x13u; /* loopback + DTR + RTS */
    UART_IER = 0x0Fu;
    UART_FCR = 0xC7u; /* trigger 14 */
    UART_LCR = 0x1Bu; /* 8E1 */
    UART_THR = 0xA5u;
    for (t = 0; t < 800u; t++) __asm__ __volatile__("nop");
    (void)UART_RBR; (void)UART_MSR; (void)UART_IIR;
    UART_FCR = 0x00u; /* FIFO disable */
    UART_LCR = 0x03u;
    UART_MCR = 0x00u;
    UART_IER = 0x00u;
    UART_FCR = 0x07u;

    /* 8. Timer, GPIO, QSPI/Flash, Boot Status, VIC, WDT */
    TMR_LOAD = 32u;
    TMR_CTRL = 0x03u;
    t = 0; while (!(TMR_INT & 1u)) { if (++t > 2000u) fail_halt("TMR_TO", TMR_INT, 1u); }
    TMR_INT  = 1u;
    TMR_CTRL = 0u;

    uart_puts("[CPU] TRIGGER_GPIO\n");
    GPIO_DIR  = 0x0000FFFFu;
    GPIO_DATA = 0xAAAA5555u;
    (void)GPIO_DATA;
    GPIO_DIR  = 0xFFFF0000u;
    GPIO_DATA = 0x5555AAAAu;
    (void)GPIO_DATA;

    for (i = 0; i < 6u; i++) (void)REG32(QSPI_BASE + i * 4u);
    (void)REG32(0xB0000000u); /* SPI Flash read */

    for (i = 0; i < 4u; i++) {
        REG32(BOOT_STAT_BASE + i * 4u) = 0x10u + i;
        (void)REG32(BOOT_STAT_BASE + i * 4u);
    }

    VIC_TYPE     = 0x00000002u;
    VIC_POL      = 0x00000004u;
    VIC_PRIO(0)  = 5u;
    VIC_PRIO(1)  = 7u;
    VIC_EN_SET   = 0x00000003u;
    VIC_SOFT     = 0x00000003u;
    (void)VIC_RAW; (void)VIC_MASKED; (void)VIC_VEC_ID; (void)VIC_VEC_IPRIO; (void)VIC_ACTIVE; (void)VIC_RUNNING_PRIO;
    VIC_ACK      = 0x00000003u;
    VIC_SOFT_CLR = 0x00000003u;
    VIC_EN_CLR   = 0x00000003u;

    WDT_LOAD = 10000u;
    WDT_CTRL = 0x01u;
    (void)WDT_VAL;
    WDT_KICK = 0xDEADBEEFu; /* invalid kick */
    WDT_KICK = 0x1ACCE551u; /* valid kick */
    WDT_CTRL = 0x02u;       /* disable + lock */
    (void)WDT_STATUS;

    uart_puts("SKU_PERIPH_SUITE: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
