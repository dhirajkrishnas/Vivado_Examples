# Vivado runs this after routing in every lesson project, so building from the
# GUI gets the same checks. Results go to the run's log and to checks.txt.
source [file join [file dirname [file normalize [info script]]] checks.tcl]

# The run folder is <lesson>/vivado/<name>.runs/<run>; lesson.tcl is above it.
set allow {}
set lesson [file join [file dirname [file dirname [file dirname [pwd]]]] lesson.tcl]
if {[file exists $lesson]} { source $lesson }

set result [measure_design]
set problems [check_design $allow $result]
set out [open checks.txt w]
foreach channel [list stdout $out] {
    puts $channel "=== Lesson checks ==="
    dict for {name value} $result { puts $channel [format "  %-7s %s" $name $value] }
    foreach p $problems { puts $channel "  PROBLEM  $p" }
    puts $channel [expr {[llength $problems] ? "  CHECKS FAILED" : "  ALL CHECKS PASSED"}]
}
close $out
foreach p $problems { send_msg_id {Lesson 1-1} {CRITICAL WARNING} $p }
