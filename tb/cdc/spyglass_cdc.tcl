set root_dir [file normalize [pwd]/../../..]
if {[info exists ::env(ROOT_DIR)]} {
    set root_dir $::env(ROOT_DIR)
}
set run_dir [pwd]
if {[info exists ::env(RUN_ROOT)]} {
    set run_dir $::env(RUN_ROOT)
}

new_project spyglass_cdc -projectwdir "${run_dir}" -force

set top_mod "soc_top"
if {[info exists ::env(SPYGLASS_TOP)]} {
    set top_mod $::env(SPYGLASS_TOP)
}

set_option enableSV yes
set_option language_mode mixed
set_option top "${top_mod}"
set_option incdir [list \
    "${root_dir}/rtl/include" \
    "${root_dir}/rtl/cpu" \
    "${root_dir}/rtl/axi" \
    "${root_dir}/rtl/cache" \
    "${root_dir}/rtl/ddr" \
    "${root_dir}/rtl/perips" \
    "${root_dir}/rtl/clock" \
]
set_option y [list \
    "${root_dir}/rtl" \
    "${root_dir}/rtl/clock" \
    "${root_dir}/rtl/cpu" \
    "${root_dir}/rtl/axi" \
    "${root_dir}/rtl/cache" \
    "${root_dir}/rtl/ddr" \
    "${root_dir}/rtl/perips" \
    "${root_dir}/rtl/perips/eth_mac" \
]
set_option libext [list .v .sv]
set_option mthresh 16384
set_option sgsyn_loop_limit 4096
if {$top_mod eq "soc_chip_top"} {
    set_option define {SYNTHESIS SOC_USE_DFI_DDR_SUBSYS}
    set_option stop {rom_sp_wrapper ddr4_phy_wrapper sram_sp_wrapper sram_sp_be_wrapper sram_async_rd_wrapper clkgate_icg pll_wrapper}
    read_file -type verilog "${root_dir}/rtl/soc_chip_top.v"
    read_file -type sgdc "${root_dir}/tb/cdc/soc_chip_top.sgdc"
} else {
    set_option stop {axi_ddr_model axi_ddr_behavioral axi_flash_image_model rom_sp_wrapper ddr4_backing_mem_behavioral ddr4_phy_wrapper sram_sp_wrapper sram_sp_be_wrapper sram_async_rd_wrapper}
    read_file -type verilog "${root_dir}/rtl/soc_top.v"
    read_file -type sgdc "${root_dir}/tb/cdc/soc_top.sgdc"
    if {[file exists "${root_dir}/tb/cdc/soc_top_cdc_waivers.swl"]} {
        read_file -type awl "${root_dir}/tb/cdc/soc_top_cdc_waivers.swl"
    }
}

set cdc_goal "cdc/cdc_verify_struct"
if {[info exists ::env(CDC_GOAL)]} {
    set cdc_goal $::env(CDC_GOAL)
}
set rpt_prefix "cdc"
if {[info exists ::env(CDC_RPT_PREFIX)]} {
    set rpt_prefix $::env(CDC_RPT_PREFIX)
}

current_goal "${cdc_goal}"
if {$cdc_goal eq "cdc/cdc_verify" || $cdc_goal eq "cdc/cdc_verify_struct"} {
    set fa_atime_val 2
    if {[info exists ::env(CDC_FA_ATIME)]} {
        set fa_atime_val $::env(CDC_FA_ATIME)
    }
    set_parameter fa_atime $fa_atime_val
}
if {$cdc_goal eq "rdc/rdc_verify_struct"} {
    set_parameter report_all_reset_cross no
}
run_goal
write_report moresimple > "${run_dir}/${rpt_prefix}_moresimple.rpt"
write_report summary > "${run_dir}/${rpt_prefix}_summary.rpt"

exit -force
