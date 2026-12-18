# ==============================================================================
# Automated Vivado Batch Build Script (Synthesis, P&R, PPA Reports, Bitstream)
# Usage: vivado -mode batch -source scripts/build.tcl
# Target: Digilent Nexys 4 (Xilinx Artix-7 xc7a100tcsg324-1)
# ==============================================================================

set project_name "rv32i_cellular_automata"
set build_dir    "build"
set part_name    "xc7a100tcsg324-1"
set top_module   "TOP_MMC"

file mkdir $build_dir
create_project -force $project_name "$build_dir/$project_name" -part $part_name

# Add SystemVerilog RTL, Firmware Memory Images, Testbenches, and XDC Constraints
add_files -fileset sources_1 [glob ./rtl/*.sv]
add_files -fileset sources_1 [glob ./firmware/*.mem]
add_files -fileset sim_1     [glob ./tb/*.sv]
add_files -fileset constrs_1 ./constraints/Nexys4_Master.xdc

set_property top $top_module [current_fileset]
set_property top tb_riscv_selfcheck [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

# Run Synthesis
launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
    error "ERROR: Synthesis failed."
}

# Run Implementation & Bitstream Generation
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    error "ERROR: Implementation failed."
}

# Export Post-Route PPA (Power, Performance, Area) Reports
open_run impl_1
file mkdir "$build_dir/reports"
report_utilization    -file "$build_dir/reports/utilization_placed.rpt"
report_timing_summary -file "$build_dir/reports/timing_summary_routed.rpt"
report_power          -file "$build_dir/reports/power_routed.rpt"

puts "Build complete! Bitstream and PPA reports generated under $build_dir/"
