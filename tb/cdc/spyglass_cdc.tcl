set root_dir [file normalize [pwd]/../../..]
if {[info exists ::env(ROOT_DIR)]} {
    set root_dir $::env(ROOT_DIR)
}
set run_dir [pwd]
if {[info exists ::env(RUN_ROOT)]} {
    set run_dir $::env(RUN_ROOT)
}

new_project spyglass_cdc -projectwdir "${run_dir}" -force

set_option enableSV yes
set_option language_mode mixed
set_option top soc_top
set_option incdir [list \
    "${root_dir}/rtl/include" \
    "${root_dir}/rtl/cpu" \
    "${root_dir}/rtl/axi" \
    "${root_dir}/rtl/cache" \
    "${root_dir}/rtl/perips" \
    "${root_dir}/rtl/clock" \
]
set_option y [list \
    "${root_dir}/rtl" \
    "${root_dir}/rtl/clock" \
    "${root_dir}/rtl/cpu" \
    "${root_dir}/rtl/axi" \
    "${root_dir}/rtl/cache" \
    "${root_dir}/rtl/perips" \
]
set_option libext [list .v .sv]
set_option mthresh 16384
set_option sgsyn_loop_limit 4096
set_option stop {axi_ddr_model axi_ddr_behavioral axi_flash_image_model boot_rom_mem_behavioral ddr4_backing_mem_behavioral sram_sp_wrapper sram_async_rd_wrapper}

read_file -type verilog "${root_dir}/rtl/soc_top.v"
read_file -type sgdc "${root_dir}/tb/cdc/soc_top.sgdc"

current_goal cdc/cdc_verify_struct
run_goal
write_report moresimple > "${run_dir}/cdc_moresimple.rpt"
write_report summary > "${run_dir}/cdc_summary.rpt"

exit -force
