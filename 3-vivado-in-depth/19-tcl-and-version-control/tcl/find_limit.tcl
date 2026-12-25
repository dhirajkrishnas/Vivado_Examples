# How fast can a design really go? Asks for a shorter and shorter clock period,
# and stops when Vivado cannot do it any more. Uses the pipelined design of lesson 14.
#
#   vivado -mode batch -source find_limit.tcl
#
# or "source find_limit.tcl" in the Tcl Console, with no project open.

# Reading files would add them to a project that is open in this window, so stop then.
# A design without a project file is only what an earlier script left behind: close it.
foreach p [get_projects -quiet] {
    if {[file exists [file join [get_property DIRECTORY $p] $p.xpr]]} {
        error "Project $p is open. Close it first: File > Project > Close"
    }
    current_project $p
    close_project
}

set here  [file dirname [file normalize [info script]]]
set out   $here/output
file mkdir $out
read_verilog -sv [file normalize $here/../../14-timing-closure/rtl/peak_pipelined.sv]
synth_design -top peak_pipelined -part xc7a35tcpg236-1 -mode out_of_context
write_checkpoint -force $out/start.dcp

set table {}
foreach period {5.0 4.0 3.5 3.0 2.5} {
    close_design
    open_checkpoint $out/start.dcp               ;# begin from the same point each time
    create_clock -name clk -period $period [get_ports clk]
    opt_design
    place_design
    phys_opt_design
    route_design
    set slack [get_property SLACK [get_timing_paths -max_paths 1]]
    lappend table [format "%6.1f ns  %5.0f MHz   slack %6.3f ns" $period [expr {1000.0 / $period}] $slack]
    if {$slack < 0} break
}
puts "RESULT\n[join $table \n]"
