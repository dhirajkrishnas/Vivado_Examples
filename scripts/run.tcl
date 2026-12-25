# Maintainer tool: tests and builds lessons without opening the Vivado GUI.
# Learners do not need it. Every lesson can be done from its .xpr project.
#
# Start it with scripts\run.cmd (Windows) or scripts/run.sh (Linux).
#
# A lesson is a folder with a lesson.tcl file. That file only sets variables:
#
#   title        one-line name
#   rtl          design sources. "@name.v" means common/rtl/name.v
#   top          top module for the board, or "" if the lesson has no board design
#   constraints  .xdc files for the board design
#   own_constraints  "top {files}" pairs for tops that need different ones
#   variants     names in "measure" that build another top in a different way:
#                name {top module  synth strategy  impl strategy}
#   gate_test    testbench to run on the routed netlist, which also measures power
#   part         the chip, if it is not the one on the Basys 3
#   tests        testbench modules; each lives in tb/<name>.v or tb/<name>.sv
#   tb_files     extra testbench sources
#   data         memory images read with $readmemh
#   bug          files in bug/ that replace the rtl file of the same name
#   bug_test     the test that shows the bug, if it is not the first one
#   measure      extra tops to place and route without pins, to compare them
#   measure_xdc  constraints for those
#   demo_fail    tops that are supposed to fail the build checks
#   allow        "message-id reason" pairs for warnings that are understood
#   ip           Tcl script that creates Vivado IP before synthesis
#   xsim_only    tests that need XSim (UVM, coverage, Xilinx IP models)
#   primitives   1 if the design uses blocks of the chip directly, such as an MMCM
#   xelab_args   extra xelab options
#   system       Tcl script that makes a block design or IP. These belong to it:
#   system_files the files it makes, relative to the lesson folder
#   project_sim  1 if the tests need them too, and so a Vivado project
#   program      software for a processor: {file.elf  block design  cell}

set ROOT [file normalize [file join [file dirname [info script]] ..]]
set BUILD [file join $ROOT build]
set VIVADO [expr {[info exists env(VIVADO_DIR)] && $env(VIVADO_DIR) ne "" ? [file normalize $env(VIVADO_DIR)] : ""}]
set WINDOWS [expr {$tcl_platform(platform) eq "windows"}]

# "xsim" or "icarus". Icarus is what the GitHub checks use.
if {[info exists env(SIM)]} {
    set SIM $env(SIM)
} else {
    set SIM [expr {$VIVADO eq "" ? "icarus" : "xsim"}]
}

proc help {} {
    puts {
Usage: run <lesson> <action>      for example: run 03 sim

  list                    Show every lesson
  <lesson> sim [test]     Run the testbenches
  <lesson> bug            Swap in the planted bug and check that a test catches it
  <lesson> build [top]    Synthesise, place, route, check and make a bitstream
  <lesson> measure        Place and route each variant and compare them
  <lesson> vcd <test>     Save a waveform for the README pictures

  test [lessons]          Run every testbench and every planted bug
  build-all [lessons]     Build and measure everything in one Vivado session
  projects [lessons]      Regenerate the .xpr projects
  lint                    Lint the RTL with Verilator (if installed)
  clean                   Delete the build folder
}
}

proc finish {code} {
    global env
    if {[info exists env(RUN_STATUS_FILE)]} {
        set f [open $env(RUN_STATUS_FILE) w]
        puts $f $code
        close $f
    }
    exit $code
}

proc die {message} {
    puts "ERROR: $message"
    finish 1
}

# ---------------------------------------------------------------- lessons ----

proc lesson_dirs {} {
    global ROOT
    set dirs {}
    foreach f [lsort [glob -nocomplain -directory $ROOT {[1-9]-*/*/lesson.tcl}]] {
        lappend dirs [file dirname $f]
    }
    return $dirs
}

proc lesson_id {dir} { return [lindex [split [file tail $dir] -] 0] }

proc find_lesson {id} {
    foreach dir [lesson_dirs] {
        if {[string equal -nocase [lesson_id $dir] $id] || [file tail $dir] eq $id} { return $dir }
    }
    if {[llength [glob -nocomplain -directory $::ROOT "\[1-9\]-*/$id-*"]]} {
        die "Lesson $id has no lesson.tcl, so this script cannot run it. See the page of the lesson."
    }
    die "There is no lesson \"$id\". Try: run list"
}

# The folders of the lessons with these numbers, or of all lessons. An unknown number stops
# the script, so that a typing mistake cannot look like a success.
proc chosen_lessons {ids} {
    if {![llength $ids]} { return [lesson_dirs] }
    set dirs {}
    foreach id $ids { lappend dirs [find_lesson $id] }
    return [lsort -unique $dirs]
}

# Reads lesson.tcl into a dict, with defaults for everything it leaves out.
proc load_lesson {dir} {
    foreach key {title top constraints tests tb_files data bug bug_test measure measure_xdc
                 demo_fail allow ip xsim_only xelab_args rtl
                 own_constraints part primitives variants gate_test system system_files project_sim program} { set $key {} }
    source [file join $dir lesson.tcl]
    set L [dict create dir $dir id [lesson_id $dir]]
    foreach key {title top constraints tests tb_files data bug bug_test measure measure_xdc
                 demo_fail allow ip xsim_only xelab_args rtl
                 own_constraints part primitives variants gate_test system system_files project_sim program} { dict set L $key [set $key] }
    return $L
}

proc resolve {L path} {
    global ROOT
    if {[string match @* $path]} { return [file join $ROOT common rtl [string range $path 1 end]] }
    return [file normalize [file join [dict get $L dir] $path]]
}

# The constraint files for one top. mode is "board" or "measure".
proc constraint_files {L top mode} {
    if {[dict exists $L own_constraints $top]} {
        set list [dict get $L own_constraints $top]
    } else {
        set list [dict get $L [expr {$mode eq "measure" ? "measure_xdc" : "constraints"}]]
    }
    set files {}
    foreach x $list { lappend files [resolve $L $x] }
    return $files
}

# What to build for one name: the module, and the strategies to use.
proc variant_of {L name} {
    set v [dict create top $name synth "" impl ""]
    if {[dict exists $L variants $name]} { set v [dict merge $v [dict get $L variants $name]] }
    return $v
}

proc part_of {L} {
    set part [dict get $L part]
    return [expr {$part eq "" ? "xc7a35tcpg236-1" : $part}]
}

proc rtl_files {L with_bug} {
    set files {}
    foreach f [dict get $L rtl] {
        set path [resolve $L $f]
        if {$with_bug} {
            foreach b [dict get $L bug] {
                if {[file tail $b] eq [file tail $path]} { set path [resolve $L $b] }
            }
        }
        lappend files $path
    }
    return $files
}

proc test_file {L test} {
    foreach ext {sv v} {
        set f [file join [dict get $L dir] tb $test.$ext]
        if {[file exists $f]} { return $f }
    }
    die "No testbench file for \"$test\" in [dict get $L dir]/tb"
}

# ------------------------------------------------------------- simulation ----

proc tool {name} {
    global VIVADO WINDOWS
    if {$VIVADO eq ""} { die "This needs Vivado, and I could not find it. See docs/setup.md" }
    return [file join $VIVADO bin [expr {$WINDOWS ? "$name.bat" : $name}]]
}

proc read_file {path} {
    if {![file exists $path]} { return "" }
    set f [open $path r]; set text [read $f]; close $f
    return $text
}

# Runs one program in a folder. Returns 1 if it succeeded; output goes to a log.
proc run_step {folder log args} {
    set here [pwd]
    cd $folder
    set failed [catch {exec {*}$args >& $log} message]
    cd $here
    return [expr {!$failed}]
}

proc prepare_sim_folder {L test with_bug} {
    global BUILD
    set folder [file join $BUILD [dict get $L id] [expr {$with_bug ? "bug" : "sim"}] $test]
    file mkdir $folder
    foreach d [dict get $L data] { file copy -force [resolve $L $d] $folder }
    return $folder
}

# Compiles a testbench. Returns "" on success, or the name of the failing log.
proc xsim_compile {L test with_bug folder} {
    set sources [rtl_files $L $with_bug]
    foreach f [dict get $L tb_files] { lappend sources [resolve $L $f] }
    lappend sources [test_file $L $test]

    set verilog {}; set sv {}
    foreach f $sources {
        if {[file extension $f] eq ".v"} { lappend verilog $f } else { lappend sv $f }
    }
    set inc [list -i [file join [dict get $L dir] tb] -i [file join [dict get $L dir] rtl]]
    set libs {}
    if {[lsearch [dict get $L xelab_args] uvm] >= 0} { set libs {-L uvm} }
    # Vivado's models of the chip's own blocks, and the global reset they expect.
    set models {}
    if {[dict get $L primitives] ne ""} {
        lappend verilog [file join [file dirname [file dirname [tool xvlog]]] data verilog src glbl.v]
        set models {-L unisims_ver -L secureip glbl}
    }
    if {[llength $verilog] && ![run_step $folder xvlog.log [tool xvlog] -nolog {*}$inc {*}$verilog]} { return xvlog.log }
    if {[llength $sv] && ![run_step $folder xvlog_sv.log [tool xvlog] -sv -nolog {*}$libs {*}$inc {*}$sv]} { return xvlog_sv.log }
    if {![run_step $folder xelab.log [tool xelab] $test {*}$models -s snap -timescale 1ns/1ps -debug typical -nolog {*}[dict get $L xelab_args]]} { return xelab.log }
    return ""
}

# A test passes if it says so and nothing complained on the way.
proc says_pass {test text} {
    return [expr {[regexp -line "^PASS: $test" $text]
                  && ![regexp -line {^(FAIL|Error|Fatal|FATAL|ERROR|UVM_FATAL [^:]|UVM_ERROR [^:])} $text]}]
}

# Runs one testbench. Returns {passed text}.
proc simulate {L test with_bug} {
    global SIM
    set folder [prepare_sim_folder $L $test $with_bug]
    if {$SIM eq "icarus"} {
        set inc [list -I [file join [dict get $L dir] tb] -I [file join [dict get $L dir] rtl]]
        set sources [rtl_files $L $with_bug]
        foreach f [dict get $L tb_files] { lappend sources [resolve $L $f] }
        lappend sources [test_file $L $test]
        if {![run_step $folder compile.log iverilog -g2012 -gno-assertions -s $test -o sim.vvp {*}$inc {*}$sources]} {
            return [list 0 [read_file [file join $folder compile.log]]]
        }
        run_step $folder sim.log vvp -N sim.vvp
        # A missing simulator leaves an empty log, which fails the PASS check below.
    } else {
        set bad [xsim_compile $L $test $with_bug $folder]
        if {$bad ne ""} { return [list 0 [read_file [file join $folder $bad]]] }
        run_step $folder sim.log [tool xsim] snap -R -nolog
    }
    set text [read_file [file join $folder sim.log]]
    return [list [says_pass $test $text] $text]
}

# Keeps what the testbench printed and drops the simulator's banner.
proc interesting {text} {
    set out {}
    foreach line [split $text \n] {
        if {[string trim $line] eq ""} continue
        if {[regexp {^(\*\*\*\*|    \*\*|INFO|Running: |Multi-threading|Starting static|Pass Through|Completed static|source |# |run |exit|Time resolution|\$finish|\$stop|Vivado|Copyright|xsim )} [string trimright $line]]} continue
        if {[regexp {^\s*(\*\*|Time: )|\$finish called} $line]} continue
        lappend out "    [string trimright $line]"
    }
    return [join $out \n]
}

proc runnable_tests {L} {
    global SIM
    set tests {}
    if {$SIM eq "icarus" && [dict get $L project_sim] ne ""} { return {} }
    foreach t [dict get $L tests] {
        if {$SIM eq "icarus" && $t in [dict get $L xsim_only]} continue
        lappend tests $t
    }
    return $tests
}

# Says which tests this simulator cannot run. Returns how many.
proc report_skipped {L {only ""}} {
    set n 0
    foreach t [dict get $L tests] {
        if {$t in [runnable_tests $L] || ($only ne "" && $t ne $only)} continue
        puts "skip  [dict get $L id] $t: needs Vivado"
        incr n
    }
    return $n
}

proc do_sim {L only} {
    set skipped [report_skipped $L $only]
    if {$skipped && ($only ne "" || ![llength [runnable_tests $L]])} { return 1 }
    if {[dict get $L project_sim] ne ""} { return [do_vivado_sim $L sim_1] }
    set tests [expr {$only eq "" ? [runnable_tests $L] : [list $only]}]
    set ok 1
    foreach t $tests {
        puts "Simulating $t ..."
        flush stdout
        lassign [simulate $L $t 0] passed text
        puts [interesting $text]
        if {!$passed} { set ok 0; puts "  $t did not pass." }
    }
    return $ok
}

# The planted bug must be caught by at least one test.
proc do_bug {L} {
    if {[dict get $L bug] eq ""} { puts "Lesson [dict get $L id] has no planted bug."; return 1 }
    if {![llength [runnable_tests $L]]} { report_skipped $L; return 1 }
    puts "Using [dict get $L bug] in place of the working file."
    if {[dict get $L project_sim] ne ""} { return [do_vivado_sim $L sim_bug] }
    foreach t [runnable_tests $L] {
        lassign [simulate $L $t 1] passed text
        # Only a test that ran and said FAIL counts. A compile error proves nothing.
        if {!$passed && ![regexp -line {^(FAIL|Error|Fatal|FATAL|UVM_ERROR|UVM_FATAL)} $text]} {
            puts "$t did not run:\n$text"
            return 0
        }
        if {!$passed} {
            puts [interesting $text]
            puts "BUG CAUGHT by $t. Now find it in [file join [dict get $L dir] [lindex [dict get $L bug] 0]]"
            return 1
        }
    }
    puts "The tests did not notice the bug."
    return 0
}

# Writes a VCD file, which scripts/wave.py turns into the README pictures.
proc do_vcd {L test} {
    global SIM
    set folder [prepare_sim_folder $L $test 0]
    if {$SIM eq "icarus"} {
        set f [open [file join $folder save_wave.v] w]
        puts $f "module save_wave; initial begin \$dumpfile(\"wave.vcd\"); \$dumpvars(0, $test); end endmodule"
        close $f
        set files [rtl_files $L 0]
        foreach x [dict get $L tb_files] { lappend files [resolve $L $x] }
        lappend files [test_file $L $test] save_wave.v
        set files [concat -I [file join [dict get $L dir] tb] $files]
        set ok [expr {[run_step $folder vcd.log iverilog -g2012 -gno-assertions -s $test -s save_wave -o vcd.vvp {*}$files]
                      && [run_step $folder vcd.log vvp -N vcd.vvp]}]
        if {!$ok} { puts [read_file [file join $folder vcd.log]] }
        return $ok
    }
    set bad [xsim_compile $L $test 0 $folder]
    if {$bad ne ""} { puts [read_file [file join $folder $bad]]; return 0 }
    set f [open [file join $folder vcd.tcl] w]
    puts $f "open_vcd wave.vcd\nlog_vcd *\nlog_vcd -level 3 /$test\nrun all\nclose_vcd\nexit"
    close $f
    run_step $folder vcd.log [tool xsim] snap -tclbatch vcd.tcl
    puts "Wrote [file join $folder wave.vcd]"
    return [file exists [file join $folder wave.vcd]]
}

# ----------------------------------------------------------------- Vivado ----

# Starts Vivado on scripts/build.tcl and shows only the lines meant for people.
proc vivado {folder script args} {
    global ROOT
    file mkdir $folder
    set here [pwd]
    cd $folder
    set cmd [list [tool vivado] -mode batch -nojournal -log vivado.log -source [file join $ROOT scripts $script] -tclargs {*}$args]
    set pipe [open |[concat $cmd [list 2>@1]] r]
    fconfigure $pipe -buffering line
    while {[gets $pipe line] >= 0} {
        if {[string match "@@ *" $line]} { puts [string range $line 3 end]; flush stdout }
        if {[regexp {^(ERROR|CRITICAL WARNING)} $line]} { puts $line; flush stdout }
    }
    set failed [catch {close $pipe}]
    cd $here
    return [expr {!$failed}]
}

proc do_build {L tops mode} {
    global BUILD
    set jobs {}
    foreach t $tops { lappend jobs "[dict get $L id]:$t:$mode" }
    puts "Starting Vivado. The full log is in build/[dict get $L id]/vivado.log"
    flush stdout
    return [vivado [file join $BUILD [dict get $L id]] build.tcl {*}$jobs]
}

proc do_build_all {ids} {
    global BUILD
    set jobs {}
    foreach dir [chosen_lessons $ids] {
        set L [load_lesson $dir]
        foreach t [dict get $L top] { lappend jobs "[dict get $L id]:$t:board" }
        foreach t [dict get $L measure] { lappend jobs "[dict get $L id]:$t:measure" }
        foreach t [dict get $L demo_fail] { if {$t ni [dict get $L measure]} { lappend jobs "[dict get $L id]:$t:board" } }
    }
    if {![llength $jobs]} { die "These lessons have no design to build." }
    return [vivado [file join $BUILD all] build.tcl {*}$jobs]
}

# A block design with a processor can only be simulated through a Vivado project. simset is sim_1 or
# sim_bug; without it, both run.
proc do_vivado_sim {L {simset ""}} {
    global BUILD
    puts "Starting Vivado to generate and simulate the system ..."
    flush stdout
    return [vivado [file join $BUILD [dict get $L id]] system_sim.tcl [dict get $L id] {*}$simset]
}

# ------------------------------------------------------------ whole repo ----

# Runs "sim" and "bug" for every lesson, a few lessons at a time.
proc do_test {ids jobs} {
    global SIM queue results
    set queue {}; set results {}; set systems {}; set skipped 0
    foreach dir [chosen_lessons $ids] {
        set L [load_lesson $dir]
        incr skipped [report_skipped $L]
        if {![llength [runnable_tests $L]]} continue
        if {[dict get $L project_sim] ne ""} { lappend systems $L; continue }
        lappend queue [list [dict get $L id] sim]
        if {[dict get $L bug] ne ""} { lappend queue [list [dict get $L id] bug] }
    }
    set total [llength $queue]
    for {set i 0} {$i < $jobs} {incr i} { start_next }
    while {[llength $results] < $total} { vwait results }
    # These start a complete Vivado, so one at a time.
    foreach L $systems {
        set ok [do_vivado_sim $L]
        puts "[expr {$ok ? {ok  } : {FAIL}}]  [dict get $L id] sim and bug"
        lappend results [list [dict get $L id] $ok]
        incr total
    }
    set bad 0
    foreach r $results { if {![lindex $r 1]} { incr bad; puts "FAILED: [lindex $r 0]" } }
    puts "[expr {$total - $bad}] of $total jobs passed ($SIM)."
    if {$skipped} { puts "Skipped, because $SIM cannot run them: $skipped. These testbenches need Vivado." }
    if {!$total} { puts "Nothing was tested." }
    return [expr {$total > 0 && $bad == 0}]
}

proc start_next {} {
    global queue output
    if {![llength $queue]} return
    set job [lindex $queue 0]
    set queue [lrange $queue 1 end]
    set pipe [open |[list [info nameofexecutable] [info script] {*}$job 2>@1] r]
    set output($pipe) ""
    fconfigure $pipe -blocking 0
    fileevent $pipe readable [list job_output $pipe $job]
}

proc job_output {pipe job} {
    global output results
    append output($pipe) [read $pipe]
    if {![eof $pipe]} return
    fconfigure $pipe -blocking 1
    set ok [expr {![catch {close $pipe}]}]
    puts "[expr {$ok ? {ok  } : {FAIL}}]  $job"
    if {!$ok} { puts $output($pipe) }
    flush stdout
    start_next
    lappend results [list $job $ok]
}

proc do_lint {} {
    set verilator [expr {[info exists ::env(VERILATOR)] ? $::env(VERILATOR) : "verilator"}]
    set ok 1
    foreach dir [lesson_dirs] {
        set L [load_lesson $dir]
        set tops [concat [dict get $L top] [dict get $L measure] [dict get $L demo_fail]]
        set files {}
        foreach f [rtl_files $L 0] { lappend files $f }
        # Designs built around Vivado IP have black boxes that Verilator cannot see.
        if {[dict get $L ip] ne "" || [dict get $L system] ne "" || [dict get $L primitives] ne "" || ![llength $files]} {
            foreach t $tops { if {$t ni [dict get $L measure]} { puts "skip  [dict get $L id] $t: contains blocks that only Vivado knows" } }
            set tops [dict get $L measure]
        } elseif {![llength $tops]} {
            puts "skip  [dict get $L id]: has no design of its own"
        }
        set modules {}
        foreach t $tops { lappend modules [dict get [variant_of $L $t] top] }
        foreach t [lsort -unique $modules] {
            if {[catch {exec $verilator --lint-only -DSYNTHESIS -Wall -Wno-fatal -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL \
                    -Wno-UNUSEDPARAM -Wno-WIDTHEXPAND -Wno-PROCASSINIT -Wno-PINCONNECTEMPTY -Wno-PINMISSING -Wno-TIMESCALEMOD \
                    -I[file join $dir rtl] --top-module $t {*}$files 2>@1} text] || [string match "*%Warning*" $text]} {
                set ok 0
                puts "FAIL  [dict get $L id] $t\n$text"
            } else {
                puts "ok    [dict get $L id] $t"
            }
        }
    }
    return $ok
}

proc do_list {} {
    set level ""
    foreach dir [lesson_dirs] {
        set L [load_lesson $dir]
        set this [file tail [file dirname $dir]]
        if {$this ne $level} { puts "\n$this"; set level $this }
        puts [format "  %-4s %s" [dict get $L id] [dict get $L title]]
    }
}

# ------------------------------------------------------------------- main ----

proc main {argv} {
    global BUILD
    catch {unset ::env(NoDefaultCurrentDirectoryInExePath)}
    file mkdir $BUILD
    lassign $argv first action extra
    switch -- $first {
        "" - help - -h - --help { help; return 1 }
        list  { do_list; return 1 }
        lint  { return [do_lint] }
        projects  {
            chosen_lessons [lrange $argv 1 end]
            return [vivado [file join $BUILD projects] projects.tcl {*}[lrange $argv 1 end]]
        }
        build-all { return [do_build_all [lrange $argv 1 end]] }
        clean { file delete -force {*}[glob -nocomplain -directory $BUILD *]; return 1 }
        test  {
            set jobs [expr {[info exists ::env(JOBS)] ? $::env(JOBS) : 2}]
            return [do_test [lrange $argv 1 end] $jobs]
        }
    }
    set L [load_lesson [find_lesson $first]]
    switch -- $action {
        "" - sim { return [do_sim $L $extra] }
        vcd      { return [do_vcd $L $extra] }
        bug      { return [do_bug $L] }
        build {
            set tops [expr {$extra eq "" ? [dict get $L top] : [list $extra]}]
            if {$tops eq ""} { die "Lesson [dict get $L id] has no board design. Try: run [dict get $L id] measure" }
            return [do_build $L $tops board]
        }
        measure {
            if {[dict get $L measure] eq ""} { die "Lesson [dict get $L id] has nothing to measure. Try: run [dict get $L id] build" }
            return [do_build $L [dict get $L measure] measure]
        }
    }
    help
    die "I do not know the action \"$action\"."
}

if {[info exists argv0] && [file tail $argv0] eq "run.tcl"} {
    finish [expr {[main $argv] ? 0 : 1}]
}
