# The build checks. A design can finish in Vivado and still be wrong, so these
# look at a routed design and list what is wrong with it in plain words.
# docs/build-checks.md explains each one.

# Pulls one "Used" number out of a utilisation report.
proc used {report name} {
    if {[regexp -line "^\\| $name\\*? +\\| +(\[0-9.\]+) " $report -> n]} { return $n }
    return 0
}

# The worst pulse width slack in a timing summary: is every clock slow enough for the
# registers, memories and DSP blocks it drives? No other report command gives it as a number.
proc pulse_slack {report} {
    if {[regexp {WPWS\(ns\)[^\n]*\n[- ]+\n([^\n]*)} $report -> numbers]
        && [string is double -strict [lindex $numbers 8]]} { return [lindex $numbers 8] }
    return n/a
}

# Size and speed of the open design, as a dict.
proc measure_design {} {
    set util [report_utilization -return_string]
    set r [dict create luts [used $util "Slice LUTs"] ffs [used $util "Slice Registers"] \
        brams [used $util "Block RAM Tile"] dsps [used $util "DSPs"] fmax n/a levels n/a]
    foreach {name type} {wns max whs min} {
        set path [get_timing_paths -quiet -delay_type $type -max_paths 1]
        set slack [expr {[llength $path] ? [get_property SLACK $path] : ""}]
        dict set r $name [expr {$slack eq "" ? "n/a" : [format %.3f $slack]}]
    }
    dict set r wpws [pulse_slack [report_timing_summary -quiet -no_detailed_paths -return_string]]
    # The clock could shrink by the slack before the slowest path breaks. That is only true if
    # this path has exactly one cycle of one clock.
    set path [get_timing_paths -quiet -delay_type max -max_paths 1]
    if {[llength $path] && [get_property SLACK $path] ne ""} {
        dict set r levels [get_property LOGIC_LEVELS $path]
        set from [get_property STARTPOINT_CLOCK $path]
        set to   [get_property ENDPOINT_CLOCK $path]
        set time [get_property REQUIREMENT $path]
        set need [expr {$time - [get_property SLACK $path]}]
        if {$from ne "" && $from eq $to && abs($time - [get_property PERIOD [get_clocks $to]]) < 0.002 && $need > 0} {
            dict set r fmax [format %.0f [expr {1000.0 / $need}]]
        }
    }
    return $r
}

# Returns a list of problems. "allowed" maps a check ID to the reason it is fine.
proc check_design {allowed r} {
    set problems {}
    if {[dict get $r luts] + [dict get $r ffs] + [dict get $r brams] + [dict get $r dsps] == 0
        && ![llength [get_cells -quiet -hierarchical -filter {REF_NAME =~ *BUF*}]]} {
        lappend problems "EMPTY: synthesis removed the whole design"
    }
    foreach {name label} {wns setup whs hold wpws "pulse width"} {
        set v [dict get $r $name]
        if {$v ne "n/a" && $v < 0} { lappend problems "TIMING: $label slack is $v ns" }
    }
    set latches [llength [get_cells -quiet -hierarchical -filter {REF_NAME =~ LD*}]]
    if {$latches} { lappend problems "LATCH: $latches latches were inferred" }

    report_methodology -quiet -return_string
    report_drc -quiet -return_string
    foreach {kind violations} [list METHODOLOGY [get_methodology_violations -quiet] DRC [get_drc_violations -quiet]] {
        set seen {}
        foreach v $violations {
            if {[get_property SEVERITY $v] ni {{Critical Warning} Error}} continue
            set id [regsub {#.*} $v ""]
            if {![dict exists $allowed $id]} { dict incr seen $id }
        }
        dict for {id n} $seen { lappend problems "$kind: $n x $id" }
    }
    foreach {-> id n} [regexp -all -inline -line {^(CDC-[0-9]+) +Critical +([0-9]+)} [report_cdc -quiet -details -return_string]] {
        if {![dict exists $allowed $id]} { lappend problems "CDC: $n x $id, a critical clock-domain crossing" }
    }
    return $problems
}
