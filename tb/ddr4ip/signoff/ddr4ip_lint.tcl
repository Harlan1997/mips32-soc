set root_dir [file normalize [pwd]/../../../..]
if {[info exists ::env(ROOT_DIR)]} {
    set root_dir $::env(ROOT_DIR)
}
set run_dir [pwd]
if {[info exists ::env(RUN_ROOT)]} {
    set run_dir $::env(RUN_ROOT)
}

new_project ddr4ip_lint -projectwdir "${run_dir}" -force

set top_mod "ddr4_subsys_top"
if {[info exists ::env(SPYGLASS_TOP)]} {
    set top_mod $::env(SPYGLASS_TOP)
}

set_option enableSV yes
set_option language_mode mixed
set_option top "${top_mod}"
set_option define {SYNTHESIS}
set_option stop {ddr4phy_io_macro}
set_option incdir [list \
    "${root_dir}/rtl/ddr4ip" \
    "${root_dir}/rtl/ddr4ip/ctrl" \
    "${root_dir}/rtl/ddr4ip/phy" \
]
set_option libext [list .v .sv]
set_option mthresh 16384
set_option sgsyn_loop_limit 4096
set_parameter handle_large_bus yes

foreach f [lsort [glob -nocomplain "${root_dir}/rtl/ddr4ip/ctrl/*.v"]] {
    read_file -type verilog "${f}"
}
foreach f [lsort [glob -nocomplain "${root_dir}/rtl/ddr4ip/phy/*.v"]] {
    read_file -type verilog "${f}"
}
read_file -type verilog "${root_dir}/rtl/ddr4ip/ddr4_subsys_top.v"
read_file -type waiver "${root_dir}/tb/ddr4ip/signoff/ddr4ip_lint.swl"

current_goal lint/lint_rtl
run_goal
write_report moresimple > "${run_dir}/lint_moresimple.rpt"
write_report summary > "${run_dir}/lint_summary.rpt"

exit -force
