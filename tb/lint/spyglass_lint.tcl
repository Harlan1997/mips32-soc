set root_dir [file normalize [pwd]/../../..]
if {[info exists ::env(ROOT_DIR)]} {
    set root_dir $::env(ROOT_DIR)
}
set run_dir [pwd]
if {[info exists ::env(RUN_ROOT)]} {
    set run_dir $::env(RUN_ROOT)
}

new_project spyglass_lint -projectwdir "${run_dir}" -force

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
    "${root_dir}/rtl/ddr4ip" \
    "${root_dir}/rtl/ddr4ip/ctrl" \
    "${root_dir}/rtl/ddr4ip/phy" \
    "${root_dir}/rtl/io" \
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
    "${root_dir}/rtl/ddr4ip" \
    "${root_dir}/rtl/ddr4ip/ctrl" \
    "${root_dir}/rtl/ddr4ip/phy" \
    "${root_dir}/rtl/io" \
    "${root_dir}/rtl/perips" \
    "${root_dir}/rtl/perips/eth_mac" \
]
set_option libext [list .v .sv]
set_option mthresh 16384
set_option sgsyn_loop_limit 4096
set_parameter handle_large_bus yes
if {[info exists ::env(SPYGLASS_SRC)]} {
    set_option define {SYNTHESIS SOC_USE_DFI_DDR_SUBSYS}
    set_option stop {rom_sp_wrapper ddr4_phy_wrapper sram_sp_wrapper sram_1rw_be_macro clkgate_icg}
    foreach src_file [split $::env(SPYGLASS_SRC) " "] {
        if {$src_file ne ""} {
            read_file -type verilog "${root_dir}/${src_file}"
        }
    }
} elseif {$top_mod eq "soc_chip_top"} {
    set_option define {SYNTHESIS SOC_USE_COMMERCIAL_DDR4_IP}
    set_option stop {rom_sp_wrapper ddr4_phy_wrapper ddr4phy_io_macro sram_sp_wrapper sram_1rw_be_macro clkgate_icg}
    read_file -type verilog "${root_dir}/rtl/io/pad_cells.v"
    read_file -type verilog "${root_dir}/rtl/soc_chip_top.v"
    if {[file exists "${root_dir}/tb/lint/soc_chip_top_ddr4ip_lint.swl"]} {
        read_file -type awl "${root_dir}/tb/lint/soc_chip_top_ddr4ip_lint.swl"
    }
} else {
    set_option stop {axi_ddr_model axi_ddr_behavioral axi_flash_image_model rom_sp_wrapper ddr4_backing_mem_behavioral ddr4_phy_wrapper sram_sp_wrapper sram_1rw_be_macro clkgate_icg}
    read_file -type verilog "${root_dir}/rtl/soc_top.v"
}

current_goal lint/lint_rtl
run_goal
write_report moresimple > "${run_dir}/lint_moresimple.rpt"
write_report summary > "${run_dir}/lint_summary.rpt"

exit -force
