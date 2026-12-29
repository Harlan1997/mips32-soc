#ifndef SKU_COMMON_H
#define SKU_COMMON_H

#include <stdint.h>

#define REG32(addr)             (*(volatile uint32_t *)(addr))
#define APB_VA                  0xC0000000u

/* UART 16550 */
#define UART_RBR                REG32(APB_VA + 0x0000u)
#define UART_THR                REG32(APB_VA + 0x0000u)
#define UART_DLL                REG32(APB_VA + 0x0000u)
#define UART_IER                REG32(APB_VA + 0x0004u)
#define UART_DLM                REG32(APB_VA + 0x0004u)
#define UART_IIR                REG32(APB_VA + 0x0008u)
#define UART_FCR                REG32(APB_VA + 0x0008u)
#define UART_LCR                REG32(APB_VA + 0x000Cu)
#define UART_MCR                REG32(APB_VA + 0x0010u)
#define UART_LSR                REG32(APB_VA + 0x0014u)
#define UART_MSR                REG32(APB_VA + 0x0018u)
#define UART_SCR                REG32(APB_VA + 0x001Cu)

/* Timer */
#define TMR_CTRL                REG32(APB_VA + 0x1000u)
#define TMR_LOAD                REG32(APB_VA + 0x1004u)
#define TMR_VAL                 REG32(APB_VA + 0x1008u)
#define TMR_INT                 REG32(APB_VA + 0x100Cu)

/* GPIO */
#define GPIO_DATA               REG32(APB_VA + 0x2000u)
#define GPIO_DIR                REG32(APB_VA + 0x2004u)

/* AXI DMA */
#define DMA_BASE                (APB_VA + 0x3000u)
#define DMA_GLOBAL_CTRL         REG32(DMA_BASE + 0x100u)
#define DMA_IRQ_STATUS          REG32(DMA_BASE + 0x104u)
#define DMA_CH_REG(ch, off)     REG32(DMA_BASE + (((ch) == 3u) ? 0x140u : (0x40u + ((ch) * 0x40u))) + (off))

/* VIC */
#define VIC_BASE                (APB_VA + 0x4000u)
#define VIC_RAW                 REG32(VIC_BASE + 0x000u)
#define VIC_EN                  REG32(VIC_BASE + 0x004u)
#define VIC_MASKED              REG32(VIC_BASE + 0x008u)
#define VIC_EN_SET              REG32(VIC_BASE + 0x00Cu)
#define VIC_EN_CLR              REG32(VIC_BASE + 0x010u)
#define VIC_TYPE                REG32(VIC_BASE + 0x014u)
#define VIC_POL                 REG32(VIC_BASE + 0x018u)
#define VIC_SOFT                REG32(VIC_BASE + 0x01Cu)
#define VIC_SOFT_CLR            REG32(VIC_BASE + 0x020u)
#define VIC_PRIO(i)             REG32(VIC_BASE + 0x100u + ((i) * 4u))
#define VIC_VEC_ID              REG32(VIC_BASE + 0x200u)
#define VIC_VEC_IPRIO           REG32(VIC_BASE + 0x204u)
#define VIC_ACK                 REG32(VIC_BASE + 0x208u)
#define VIC_ACTIVE              REG32(VIC_BASE + 0x20Cu)
#define VIC_RUNNING_PRIO        REG32(VIC_BASE + 0x210u)

/* QSPI Status */
#define QSPI_BASE               (APB_VA + 0x5000u)

/* DDR4 Status & Native IP CSRs */
#define SOC_DDR4_VER            REG32(APB_VA + 0x6000u)
#define SOC_DDR4_STAT           REG32(APB_VA + 0x6004u)
#define SOC_DDR4_ERR            REG32(APB_VA + 0x6008u)
#define DDR_C_ID                REG32(APB_VA + 0x6100u)
#define DDR_C_CFG               REG32(APB_VA + 0x6104u)
#define DDR_C_STATUS            REG32(APB_VA + 0x6108u)
#define DDR_C_TIM0              REG32(APB_VA + 0x610Cu)
#define DDR_C_TIM1              REG32(APB_VA + 0x6110u)
#define DDR_C_TIM2              REG32(APB_VA + 0x6114u)
#define DDR_C_TIM3              REG32(APB_VA + 0x6118u)
#define DDR_C_TIM4              REG32(APB_VA + 0x611Cu)
#define DDR_C_TIM5              REG32(APB_VA + 0x6120u)
#define DDR_C_TIM6              REG32(APB_VA + 0x6124u)
#define DDR_C_DFI_TIM           REG32(APB_VA + 0x6128u)
#define DDR_C_MR01              REG32(APB_VA + 0x612Cu)
#define DDR_C_MR23              REG32(APB_VA + 0x6130u)
#define DDR_C_MR45              REG32(APB_VA + 0x6134u)
#define DDR_C_MR6               REG32(APB_VA + 0x6138u)
#define DDR_C_ADDR_MAP          REG32(APB_VA + 0x613Cu)
#define DDR_C_QOS_CFG           REG32(APB_VA + 0x6140u)
#define DDR_C_SW_CMD            REG32(APB_VA + 0x6144u)
#define DDR_C_ECC_INJ           REG32(APB_VA + 0x6148u)
#define DDR_C_ECC_STAT          REG32(APB_VA + 0x614Cu)
#define DDR_C_ECC_ADDR          REG32(APB_VA + 0x6150u)
#define DDR_C_SCRUB_CFG         REG32(APB_VA + 0x6154u)
#define DDR_C_IRQ_EN            REG32(APB_VA + 0x6158u)
#define DDR_C_IRQ_STAT          REG32(APB_VA + 0x615Cu)
#define DDR_C_PERF_RD           REG32(APB_VA + 0x6160u)
#define DDR_C_PERF_WR           REG32(APB_VA + 0x6164u)
#define DDR_C_PERF_HIT          REG32(APB_VA + 0x6168u)
#define DDR_C_PERF_MISS         REG32(APB_VA + 0x616Cu)
#define DDR_PHY_CTRL            REG32(APB_VA + 0x6184u)
#define DDR_PHY_STATUS          REG32(APB_VA + 0x6188u)
#define DDR_PHY_EYE             REG32(APB_VA + 0x61A0u)

/* Crypto / eFuse / PMU */
#define CRYPTO_BASE             (APB_VA + 0x6400u)
#define EFUSE_BASE              (APB_VA + 0x6800u)
#define PMU_BASE                (APB_VA + 0x6C00u)

/* WDT / Boot Status / MMU Status / Perf / I2C / SMP / ETH */
#define WDT_CTRL                REG32(APB_VA + 0x7000u)
#define WDT_LOAD                REG32(APB_VA + 0x7004u)
#define WDT_VAL                 REG32(APB_VA + 0x7008u)
#define WDT_KICK                REG32(APB_VA + 0x700Cu)
#define WDT_STATUS              REG32(APB_VA + 0x7010u)
#define BOOT_STAT_BASE          (APB_VA + 0x8000u)
#define MMU_CTX_BASE            (APB_VA + 0x9000u)
#define MMU_IPI0_BASE           (APB_VA + 0xA000u)
#define MMU_IPI1_BASE           (APB_VA + 0xB000u)
#define PERF_BASE               (APB_VA + 0xC000u)

#define I2C_PRER_LO             REG32(APB_VA + 0xD000u)
#define I2C_PRER_HI             REG32(APB_VA + 0xD004u)
#define I2C_CTR                 REG32(APB_VA + 0xD008u)
#define I2C_TXR                 REG32(APB_VA + 0xD00Cu)
#define I2C_RXR                 REG32(APB_VA + 0xD00Cu)
#define I2C_CR                  REG32(APB_VA + 0xD010u)
#define I2C_SR                  REG32(APB_VA + 0xD010u)

#define SMP_C1_ADDR             REG32(APB_VA + 0xD800u)
#define SMP_C1_ARG              REG32(APB_VA + 0xD804u)
#define SMP_C1_CTRL             REG32(APB_VA + 0xD808u)
#define SMP_IPI_C0_SET          REG32(APB_VA + 0xD810u)
#define SMP_IPI_C0_CLR          REG32(APB_VA + 0xD814u)
#define SMP_IPI_C0_STAT         REG32(APB_VA + 0xD818u)
#define SMP_IPI_C1_SET          REG32(APB_VA + 0xD820u)
#define SMP_IPI_C1_CLR          REG32(APB_VA + 0xD824u)
#define SMP_IPI_C1_STAT         REG32(APB_VA + 0xD828u)
#define SMP_MBOX_01             REG32(APB_VA + 0xD830u)
#define SMP_MBOX_10             REG32(APB_VA + 0xD834u)

#define ETH_BASE                (APB_VA + 0xE000u)
#define ETH_MODER               REG32(ETH_BASE + 0x000u)
#define ETH_INT_SRC             REG32(ETH_BASE + 0x004u)
#define ETH_INT_MASK            REG32(ETH_BASE + 0x008u)
#define ETH_TX_BD_NUM           REG32(ETH_BASE + 0x020u)
#define ETH_MIIMODER            REG32(ETH_BASE + 0x028u)
#define ETH_MIICOMMAND          REG32(ETH_BASE + 0x02Cu)
#define ETH_MIIADDR             REG32(ETH_BASE + 0x030u)
#define ETH_MIITX               REG32(ETH_BASE + 0x034u)
#define ETH_MIIRX               REG32(ETH_BASE + 0x038u)
#define ETH_MIISTAT             REG32(ETH_BASE + 0x03Cu)
#define ETH_MAC0                REG32(ETH_BASE + 0x040u)
#define ETH_MAC1                REG32(ETH_BASE + 0x044u)
#define ETH_BD_CTRL(i)          REG32(ETH_BASE + 0x400u + ((i) * 8u))
#define ETH_BD_PTR(i)           REG32(ETH_BASE + 0x404u + ((i) * 8u))

/* Exception Hook Slots in uncached SRAM */
#define EXC_HOOK_C0_GEN         REG32(0xA000DD00u)
#define EXC_HOOK_C0_TLB         REG32(0xA000DD04u)
#define EXC_HOOK_C1_GEN         REG32(0xA000DD08u)
#define EXC_HOOK_C1_TLB         REG32(0xA000DD0Cu)

#define MAILBOX_EXIT            REG32(0xA000FFFCu)
#define MAILBOX_PASS            0xDEADBEEFu
#define MAILBOX_FAIL            0xDEADDEADu

static inline void uart_init(void) {
    UART_LCR = 0x83u;
    UART_DLL = 0x01u;
    UART_DLM = 0x00u;
    UART_LCR = 0x03u;
    UART_FCR = 0x07u;
}

static inline void uart_putc(char c) {
    while ((UART_LSR & 0x20u) == 0u) { }
    UART_THR = (uint32_t)(uint8_t)c;
}

static inline void uart_puts(const char *s) {
    while (*s) uart_putc(*s++);
}

static inline void uart_puthex(uint32_t v) {
    static const char h[16] = "0123456789ABCDEF";
    int s;
    uart_puts("0x");
    for (s = 28; s >= 0; s -= 4) uart_putc(h[(v >> s) & 0xFu]);
}

static inline void fail_halt(const char *tag, uint32_t got, uint32_t exp) {
    uart_puts("[CPU][FAIL] ");
    uart_puts(tag);
    uart_puts(" got=");
    uart_puthex(got);
    uart_puts(" exp=");
    uart_puthex(exp);
    uart_putc('\n');
    MAILBOX_EXIT = MAILBOX_FAIL;
    for (;;) { }
}

static inline void ddr4_wait_ready_and_train(void) {
    uint32_t t = 0;
    while (((DDR_C_STATUS & 0x3u) != 0x3u) || ((SOC_DDR4_STAT & 0x7u) != 0x7u)) {
        if (++t > 40000u) fail_halt("DDR4_INIT_TO", DDR_C_STATUS, 0x3u);
    }
    DDR_PHY_CTRL = 0x0000007Fu;
    t = 0;
    for (;;) {
        uint32_t v = DDR_PHY_STATUS;
        if (v & 0x10u) fail_halt("PHY_TRAIN_ERR", v, 0x0Fu);
        if ((v & 0x0Fu) == 0x0Fu) break;
        if (++t > 40000u) fail_halt("PHY_TRAIN_TO", v, 0x0Fu);
    }
}

#endif
