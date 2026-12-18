# =============================================================================
# Synopsys VC Formal (FPV) Script for DDR4 IP Controller Formal Suite
# Invoked by run_ddr4ip_formal.sh via:
#   vcf -fmode _default -batch -f ddr4ip_formal.tcl
# Required environment variables:
#   VCF_TOP      - Top formal wrapper module name
#   VCF_SRCS     - Space-separated list of RTL + formal harness source files
#   VCF_REPORT   - Output report path (e.g. build/ddr4ip/formal/<top>/fv_report.txt)
# Optional environment variables:
#   VCF_MAX_TIME - Per-target time limit (default: 180S)
#   VCF_WORKERS  - Worker threads per property (default: 2)
# =============================================================================

set top_mod  $env(VCF_TOP)
set src_list $env(VCF_SRCS)
set rpt_file $env(VCF_REPORT)
set max_time [expr {[info exists env(VCF_MAX_TIME)] ? $env(VCF_MAX_TIME) : "180S"}]
set workers  [expr {[info exists env(VCF_WORKERS)]  ? $env(VCF_WORKERS)  : 2}]

set_fml_appmode FPV
set_fml_var fml_max_time $max_time
set_fml_var fml_max_mem 2048MB
set_fml_var fml_max_worker_per_property $workers

read_file -top $top_mod -format sverilog -sva -vcs "-assert svaext +define+FORMAL $src_list"

create_clock clk -period 10
create_reset rst_n -sense low

sim_run -stable
sim_save_reset

check_fv -block
report_fv -list > $rpt_file
exit
