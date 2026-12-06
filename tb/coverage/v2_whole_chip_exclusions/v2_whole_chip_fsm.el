//==================================================
// Whole-Chip v2.1.1 Strict Coverage Exclusions (fsm)
// ExclMode: strict
// Version: X-2025.06
//==================================================

CHECKSUM: "3126509266 2392215492"
MODULE: mips_mdu
Fsm state "2392215492"
Transition ST_DIV_ITR->ST_DONE "3->5"

CHECKSUM: "3290556106 1194491656"
MODULE: dcache
Fsm state "1194491656"
State UC_COH_RD "54"
Transition SCU_MISS_REQ->IDLE "50->0"
Transition SCU_MISS_WAIT->IDLE "51->0"
Transition SCU_UPGRADE_REQ->IDLE "52->0"
Transition SCU_WB_REQ->IDLE "36->0"
Transition SCU_WB_REQ->SCU_MISS_REQ "36->50"
Transition SCU_WB_WAIT->IDLE "37->0"
Transition UC_COH_RD->IDLE "54->0"
Transition UC_COH_RD->UC_COH_MERGE "54->55"
Transition UC_WRESP->UC_COH_RD "22->54"

CHECKSUM: "3247633207 4106468331"
MODULE: l2_cache_wt
Fsm state "4106468331"
Transition ST_R_RELOAD->ST_IDLE "24->0"

CHECKSUM: "322711211 2496850268"
MODULE: axi_ddr4_controller
Fsm state "2496850268"
Transition ST_ACT->ST_FATAL "2->9"
Transition ST_ACT->ST_READY "2->1"
Transition ST_FATAL->ST_READY "9->1"
Transition ST_PRE->ST_FATAL "7->9"
Transition ST_PRE->ST_READY "7->1"
Transition ST_READY->ST_FATAL "1->9"
Transition ST_READ_CMD->ST_FATAL "3->9"
Transition ST_READ_CMD->ST_READY "3->1"
Transition ST_READ_DATA->ST_FATAL "4->9"
Transition ST_REFRESH->ST_FATAL "8->9"
Transition ST_WRITE_CMD->ST_FATAL "5->9"
Transition ST_WRITE_CMD->ST_READY "5->1"
Transition ST_WRITE_DATA->ST_FATAL "6->9"

CHECKSUM: "2673879610 865517832"
MODULE: l1_cache_nb_axi_bridge
Fsm wr_state "865517832"
Transition ST_B->ST_AW "3->1"
Transition ST_W->ST_AW "2->1"

CHECKSUM: "3203496096 4005649262"
MODULE: qspi_axi_xip
Fsm state "4005649262"
Transition ST_CLEAR->ST_CTRL "23->1"

