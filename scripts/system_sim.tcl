# Runs inside Vivado. Simulates a lesson with a block design through its project:
#
#   system_sim.tcl <lesson> [sim_1 | sim_bug]
#
# sim_1 must pass, and sim_bug must fail.
set argv0 system_sim.tcl
source [file join [file dirname [file normalize [info script]]] run.tcl]
source [file join $ROOT scripts make_project.tcl]

lassign $argv id only
set L [load_lesson [find_lesson $id]]
set folder [file join $BUILD $id sim project]
make_project $L $folder

set ok 1
foreach s [expr {$only ne "" ? $only : {sim_1 sim_bug}}] {
    if {![llength [get_filesets -quiet $s]]} continue
    set test [get_property top [get_filesets $s]]
    puts "@@ $s: $test"
    if {[catch {launch_simulation -simset $s} message]} {
        puts "@@   did not run: [lindex [split $message \n] 0]"
        set ok 0
        continue
    }
    close_sim -quiet
    set text [read_file [file join $folder [file tail [dict get $L dir]].sim $s behav xsim simulate.log]]
    puts "@@ [string map {\n "\n@@ "} [interesting $text]]"
    set passed [regexp -line "^PASS: $test" $text]
    set failed [regexp -line "^FAIL: $test" $text]
    if {$s eq "sim_1" && !$passed} { set ok 0; puts "@@   $test did not pass." }
    if {$s eq "sim_bug"} {
        if {$failed} { puts "@@ BUG CAUGHT by $test." } else { set ok 0; puts "@@   the test did not notice the bug." }
    }
}
exit [expr {$ok ? 0 : 1}]
