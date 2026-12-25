# Dynamic Function eXchange, step by step. One static design, two effects.
#
#   vivado -mode batch -source build.tcl
#
# Results in output/: a full bitstream for each effect, and a small partial one that
# replaces only the effect while the rest keeps running.
set here   [file dirname [file normalize [info script]]]
set lesson [file dirname $here]
set common [file normalize $lesson/../../common/rtl]
set out    [expr {[info exists env(DFX_OUT)] ? $env(DFX_OUT) : "$here/output"}]
set part   xc7a35tcpg236-1
file mkdir $out

# read_verilog and remove_files below would change a project that is open.
if {[llength [get_projects -quiet]]} {
    error "A project is still open. Type close_project, then source this script again."
}

# 1. Synthesise every effect by itself. "out_of_context" means: no pins.
foreach effect {wave count} {
    read_verilog $lesson/rtl/effect_$effect.v
    synth_design -top effect -part $part -mode out_of_context
    write_checkpoint -force $out/effect_$effect.dcp
    close_design
    remove_files [get_files effect_$effect.v]
}

# 2. Synthesise the static part. The effect is missing, so it becomes a black box.
read_verilog [list $common/synchronizer.v $common/tick_generator.v $lesson/rtl/effect_empty.v $lesson/rtl/dfx_board.v]
read_xdc $lesson/constraints/basys3.xdc
synth_design -top dfx_board -part $part
set_property HD.RECONFIGURABLE true [get_cells u_effect]
read_xdc $lesson/constraints/floorplan.xdc

# 3. First configuration: static part plus the first effect.
read_checkpoint -cell u_effect $out/effect_wave.dcp
opt_design
place_design
route_design
write_checkpoint -force $out/config_wave.dcp
report_timing_summary -file $out/timing_wave.rpt
report_utilization -pblocks effect_area -file $out/effect_area.rpt
set slack_wave [get_property SLACK [get_timing_paths]]

# 4. Take the effect out again and freeze everything else exactly where it is.
update_design -cell u_effect -black_box
lock_design -level routing
write_checkpoint -force $out/static.dcp

# 5. Second configuration: the frozen static part plus the other effect.
read_checkpoint -cell u_effect $out/effect_count.dcp
opt_design
place_design
route_design
write_checkpoint -force $out/config_count.dcp
report_timing_summary -file $out/timing_count.rpt
set slack_count [get_property SLACK [get_timing_paths]]
close_design

# 6. The two must really have the same static part. Never skip this check.
pr_verify -file $out/pr_verify.rpt $out/config_wave.dcp $out/config_count.dcp

# 7. Bitstreams.
foreach effect {wave count} {
    open_checkpoint $out/config_$effect.dcp
    write_bitstream -force $out/$effect.bit
    close_design
}
foreach f [lsort [glob $out/*.bit]] { puts "RESULT [file tail $f] [file size $f] bytes" }
puts "RESULT slack: wave $slack_wave ns, count $slack_count ns"
