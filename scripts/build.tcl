# Runs inside Vivado. Takes one or more jobs named lesson:top:mode and, for each:
#
#   read sources -> synthesise -> optimise -> place -> route -> report -> check
#
# mode "board"    uses the lesson's pin constraints and writes a bitstream
# mode "measure"  is out-of-context: no pins, for comparing design variants
#
# Lines starting with "@@ " are what the run command shows on screen.

set argv0 build.tcl
source [file join [file dirname [file normalize [info script]]] run.tcl]
source [file join $ROOT scripts checks.tcl]
source [file join $ROOT scripts make_project.tcl]

# What the strategies used in lesson 16 mean as options for each step.
set SYNTH_OPTIONS {
    ""                      {}
    Flow_AreaOptimized_high {-directive AreaOptimized_high -control_set_opt_threshold 1}
    Flow_PerfOptimized_high {-directive PerformanceOptimized -fsm_extraction one_hot -keep_equivalent_registers -resource_sharing off -no_lc -shreg_min_size 5}
}
set IMPL_OPTIONS {
    ""                  {}
    Performance_Explore {-directive Explore}
}

proc say {text} { puts "@@ $text" }

proc count_messages {severity} { return [get_msg_config -count -severity $severity] }

proc read_design {L} {
    foreach f [rtl_files $L 0] {
        if {[file extension $f] eq ".v"} { read_verilog $f } else { read_verilog -sv $f }
    }
    foreach d [dict get $L data] { file copy -force [resolve $L $d] [pwd] }
}

proc dynamic_power {} {
    if {[regexp {Dynamic \(W\) +\| +([0-9.]+)} [report_power -return_string] -> watts]} { return $watts }
    return n/a
}

# Simulates the routed netlist with its real delays, records how often every wire
# changes, and gives that to the power report. Returns extra results.
proc gate_level {L name} {
    set test [dict get $L gate_test]
    set top [dict get [variant_of $L $name] top]
    set r [dict create power_guess [dynamic_power]]
    say "  simulating the routed netlist"
    write_verilog -force -mode timesim -sdf_anno false gate.v
    write_sdf -force gate.sdf
    set glbl [file join $::env(XILINX_VIVADO) data verilog src glbl.v]
    set f [open gate.tcl w]
    puts $f "open_saif activity.saif\nlog_saif \[get_objects -r /$test/dut/*\]\nrun all\nclose_saif\nexit"
    close $f
    # Options with "=" in them go into files: on Windows, a .bat file would split them.
    foreach {file options} [list define.opt "-d DUT=$top" delays.opt "-sdfmax /$test/dut=gate.sdf"] {
        set f [open $file w]; puts $f $options; close $f
    }
    # A pulse shorter than the delay of a gate dies in that gate (100 %), as in the chip.
    # The wires between the gates pass every pulse (0).
    set steps [list \
        [list [tool xvlog] -nolog gate.v $glbl] \
        [list [tool xvlog] -sv -nolog -f define.opt [test_file $L $test]] \
        [list [tool xelab] $test glbl -L simprims_ver -L secureip -s gate -timescale 1ns/1ps -debug typical -nolog \
              -f delays.opt -maxdelay \
              -transport_int_delays -pulse_r 100 -pulse_e 100 -pulse_int_r 0 -pulse_int_e 0] \
        [list [tool xsim] gate -tclbatch gate.tcl -nolog]]
    foreach step $steps {
        if {![run_step [pwd] gate.log {*}$step]} { error "netlist simulation failed: see gate.log" }
    }
    dict set r gate_test [expr {[regexp -line "^PASS: $test" [read_file gate.log]] ? "pass" : "fail"}]
    read_saif -strip_path $test/dut activity.saif
    dict set r power_real [dynamic_power]
    report_power -file power_measured.rpt
    return $r
}

# The normal way: every step in this one Vivado, nothing kept on disk but the results.
proc build_in_memory {L top mode} {
    global SYNTH_OPTIONS IMPL_OPTIONS
    set PART [part_of $L]
    create_project -in_memory -part $PART
    set_property XPM_LIBRARIES {XPM_CDC XPM_MEMORY} [current_project]
    if {[dict get $L ip] ne "" && $mode eq "board"} {
        say "  creating IP"
        source [resolve $L [dict get $L ip]]
    }
    read_design $L
    if {$mode eq "board"} {
        foreach x [constraint_files $L $top board] { read_xdc $x }
    } else {
        foreach x [constraint_files $L $top measure] { read_xdc -mode out_of_context $x }
    }

    say "  synthesis"
    set v [variant_of $L $top]
    set impl [dict get $IMPL_OPTIONS [dict get $v impl]]
    synth_design -top [dict get $v top] -part $PART {*}[dict get $SYNTH_OPTIONS [dict get $v synth]] {*}[expr {$mode eq "measure" ? {-mode out_of_context} : {}}]
    report_utilization -hierarchical -file synth_hierarchy.rpt
    say "  place and route"
    opt_design {*}$impl
    place_design {*}$impl
    phys_opt_design {*}$impl
    route_design {*}$impl
}

# For lessons with a block design: the same project a learner opens, with its runs.
# Returns the number of critical warnings in the logs of those runs.
proc build_in_project {L top folder} {
    make_project $L [file join $folder project]
    file copy -force [file join [dict get $L dir] lesson.tcl] $folder        ;# post_route.tcl looks for it there
    set runs [expr {$top eq [lindex [dict get $L top] 0] ? {synth_1 impl_1} : [list synth_$top impl_$top]}]
    lassign $runs synth impl
    say "  synthesis"
    launch_runs $synth -jobs 2
    wait_on_runs $synth
    if {[get_property PROGRESS [get_runs $synth]] ne "100%"} { error "synthesis failed, see [get_property DIRECTORY [get_runs $synth]]/runme.log" }
    say "  place and route"
    launch_runs $impl -to_step write_bitstream
    wait_on_runs $impl
    if {[get_property PROGRESS [get_runs $impl]] ne "100%"} { error "implementation failed, see [get_property DIRECTORY [get_runs $impl]]/runme.log" }
    file copy -force {*}[glob [get_property DIRECTORY [get_runs $impl]]/*.bit] $folder/$top.bit
    set n 0
    foreach r [get_runs] {
        set log [get_property DIRECTORY $r]/runme.log
        if {![file exists $log]} continue
        foreach line [regexp -all -inline -line {^CRITICAL WARNING.*$} [read_file $log]] {
            say "  $line"
            incr n
        }
    }
    open_run $impl
    return $n
}

proc build_one {L top mode} {
    global BUILD
    set folder [file join $BUILD [dict get $L id] $top]
    file mkdir $folder
    cd $folder
    file delete result.txt              ;# a build that stops must not leave the old result behind
    say ""
    say "[dict get $L id] $top"
    set errors_before [count_messages {CRITICAL WARNING}]

    if {[dict get $L system] ne "" && $mode eq "board"} {
        set from_runs [build_in_project $L $top $folder]
    } else {
        set from_runs 0
        build_in_memory $L $top $mode
    }

    report_utilization -file utilization.rpt
    report_timing_summary -file timing_summary.rpt
    report_timing -max_paths 3 -nworst 1 -file worst_paths.rpt
    report_methodology -file methodology.rpt
    report_drc -file drc.rpt
    report_cdc -details -file cdc.rpt
    report_power -file power.rpt
    write_checkpoint -force routed.dcp

    set r [dict merge [dict create lesson [dict get $L id] top $top mode $mode] [measure_design]]
    set problems [check_design [dict get $L allow] $r]
    if {[dict get $L gate_test] ne ""} {
        set r [dict merge $r [gate_level $L $top]]
        say "  netlist simulation: [dict get $r gate_test]; dynamic power: guess [dict get $r power_guess] W, measured [dict get $r power_real] W"
        if {[dict get $r gate_test] ne "pass"} { lappend problems "GATE: the routed netlist fails its test" }
    }
    set crit [expr {[count_messages {CRITICAL WARNING}] - $errors_before + $from_runs}]
    if {$crit > 0} { lappend problems "LOG: $crit critical warnings in vivado.log" }
    dict set r problems $problems

    say [format "  LUTs %s   FFs %s   BRAM %s   DSP %s" [dict get $r luts] [dict get $r ffs] [dict get $r brams] [dict get $r dsps]]
    say [format "  setup slack %s ns   hold slack %s ns   limit about %s MHz" [dict get $r wns] [dict get $r whs] [dict get $r fmax]]
    foreach p $problems { say "  PROBLEM  $p" }

    set expected_to_fail [expr {$top in [dict get $L demo_fail]}]
    set ok [expr {[llength $problems] == 0}]
    if {$ok && !$expected_to_fail} {
        if {$mode eq "board" && [dict get $L system] eq ""} { write_bitstream -force $top.bit }
        if {[llength [get_debug_cores -quiet]]} { write_debug_probes -force $top.ltx }
    }

    set f [open result.txt w]
    dict for {k v} $r { puts $f "$k=$v" }
    close $f

    if {$expected_to_fail} {
        say [expr {$ok ? "  UNEXPECTED: this design is meant to fail the checks" : "  FAILED THE CHECKS, as this lesson intends"}]
        set ok [expr {!$ok}]
    } elseif {$ok} {
        say "  ALL CHECKS PASSED"
    } else {
        say "  CHECKS FAILED"
    }
    say "  reports: build/[dict get $L id]/$top/"
    return $ok
}

set failed 0
foreach job $argv {
    lassign [split $job :] id top mode
    if {[catch {build_one [load_lesson [find_lesson $id]] $top $mode} ok]} {
        say "  STOPPED: [lindex [split $ok \n] 0]"
        set ok 0
    }
    if {!$ok} { incr failed }
    catch {close_design -quiet}
    catch {close_project -quiet}
}
exit [expr {$failed ? 1 : 0}]
