# The whole flow without a project. In the Tcl Console of Vivado, with no project open:
#
#   cd <this folder>
#   source build.tcl
#
# Or from a terminal, without opening the window:
#
#   vivado -mode batch -source build.tcl

# Reading files would add them to a project that is open in this window, so stop then.
# A design without a project file is only what an earlier script left behind: close it.
foreach p [get_projects -quiet] {
    if {[file exists [file join [get_property DIRECTORY $p] $p.xpr]]} {
        error "Project $p is open. Close it first: File > Project > Close"
    }
    current_project $p
    close_project
}

set here   [file dirname [file normalize [info script]]]
set lesson [file dirname $here]
set common [file normalize $lesson/../../common/rtl]
set out    $here/output
file mkdir $out

# 1. Ask Git which version this is. "catch" keeps going if there is no Git. Only changes to
#    what goes into the chip count. Vivado changes the .xpr whenever you open the project.
set version 0000000
set dirty 0
catch {
    set version [string range [exec git -C $lesson rev-parse HEAD] 0 6]
    set dirty   [expr {[exec git -C $lesson status --porcelain -- rtl constraints tcl ../../common/rtl] ne ""}]
}
puts "Building version $version[expr {$dirty ? { with uncommitted changes} : {}}]"

# 2. Read the sources into memory. Nothing is copied and no project is made.
read_verilog [list $common/synchronizer.v $common/tick_generator.v \
    $common/hex_to_seven_segment.v $common/seven_segment_driver.v $lesson/rtl/version_board.v]
read_xdc $lesson/constraints/basys3.xdc

# 3. Every step is one command. -generic sets a parameter of the top module.
synth_design -top version_board -part xc7a35tcpg236-1 \
    -generic VERSION=28'h$version -generic DIRTY=$dirty
opt_design
place_design
route_design
write_checkpoint -force $out/routed.dcp
report_timing_summary -file $out/timing.rpt
report_utilization    -file $out/utilization.rpt

# 4. Never hand out a bitstream that failed timing. "max" is setup: is every signal in time?
#    "min" is hold: does every signal stay long enough? Asked without -delay_type, Vivado
#    reports setup only.
foreach {check type} {setup max hold min} {
    set slack($check) [get_property SLACK [get_timing_paths -delay_type $type -max_paths 1]]
    if {$slack($check) < 0} { error "Timing failed: $check slack is $slack($check) ns" }
}

# 5. The version goes into the bitstream too. The Hardware Manager can read it
#    back from a running chip as USERCODE.
set_property BITSTREAM.CONFIG.USERID 0x0$version [current_design]
write_bitstream -force $out/version_$version.bit
puts "DONE: version_$version.bit, setup slack $slack(setup) ns, hold slack $slack(hold) ns"
