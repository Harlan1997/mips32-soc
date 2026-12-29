/* =============================================================================
 * Workload 05: Watchdog Hardware Reboot Path (`apb_wdt` -> `soc_clk_rst_ctrl` ->
 * sticky `WDT_STATUS.expired` surviving reboot -> W1C clear).
 * ============================================================================= */
#include "sku_common.h"

void core0_main(void) {
    uart_init();
    if (WDT_STATUS & 1u) {
        uart_puts("[CPU] WDT reboot detected (expired=1), clearing...\n");
        WDT_STATUS = 1u;
        if (WDT_STATUS & 1u) fail_halt("WDT_CLR_FAIL", WDT_STATUS, 0u);
        uart_puts("SKU_WDT_REBOOT: PASS\n");
        MAILBOX_EXIT = MAILBOX_PASS;
        for (;;) { }
    }
    uart_puts("[CPU] Arming WDT for hardware reboot...\n");
    WDT_LOAD = 64u;
    WDT_CTRL = 1u;
    for (;;) { }
}
