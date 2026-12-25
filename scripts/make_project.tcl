# Creates the Vivado project of a lesson from its lesson.tcl. Used by projects.tcl, which
# writes the .xpr files, and by build.tcl for lessons that contain a block design.
#
#   sources_1 / synth_1 / impl_1   the board design
#   sim_1                          the testbenches
#   sim_bug                        the same tests with the planted bug swapped in
#   <variant> / synth_<variant>    one source set and one pair of runs per variant,
#                                  so Design Runs shows them side by side
proc add_to {fileset files} {
    # add_files -quiet says nothing about a missing file.
    foreach f $files { if {![file exists $f]} { error "there is no file $f" } }
    if {[llength $files]} { add_files -quiet -fileset $fileset -norecurse $files }
}

proc set_up_runs {synth impl out_of_context} {
    global ROOT
    if {$out_of_context} {
        set_property -name {STEPS.SYNTH_DESIGN.ARGS.MORE OPTIONS} -value {-mode out_of_context} -objects [get_runs $synth]
    }
    # Off, because the free tier of Vivado 2026.1 and later does not include it.
    set_property AUTO_INCREMENTAL_CHECKPOINT 0 [get_runs $synth]
    set_property STEPS.ROUTE_DESIGN.TCL.POST [file join $ROOT scripts post_route.tcl] [get_runs $impl]
    set_property STEPS.PHYS_OPT_DESIGN.IS_ENABLED true [get_runs $impl]
}

# Block designs and IP blocks. The script makes the files once; after that they are
# sources like any other. To make them again, delete them first.
#
# Vivado puts what it generates next to them. That is deleted here, so that every
# project starts with exactly the files that are in Git.
proc add_system {L} {
    if {[dict get $L system] eq ""} return
    set files {}
    foreach f [dict get $L system_files] { lappend files [resolve $L $f] }
    if {![file exists [lindex $files 0]]} {
        set lesson [dict get $L dir]
        file mkdir [file dirname [file dirname [lindex $files 0]]]
        if {[catch {source [resolve $L [dict get $L system]]} message]} {
            file delete -force [file dirname [lindex $files 0]]         ;# do not keep half a drawing
            error $message
        }
    }
    foreach f $files {
        foreach x [glob -nocomplain -directory [file dirname $f] *] {
            if {[file extension $x] ni {.bd .xci .prj}} { file delete -force $x }
        }
    }
    if {![llength [get_files -quiet [lindex $files 0]]]} { add_to sources_1 $files }
    # One synthesis run for the whole drawing, in place of one for each block in it.
    foreach f $files { if {[file extension $f] eq ".bd"} { set_property synth_checkpoint_mode None [get_files $f] } }
    # Software goes into the memory of the processor, in simulation and in the bitstream.
    add_program $L sources_1
    add_program $L sim_1
}

proc add_program {L fileset} {
    if {[dict get $L program] eq ""} return
    lassign [dict get $L program] elf design cell
    add_to $fileset [resolve $L $elf]
    set file [get_files -of_objects [get_filesets $fileset] [resolve $L $elf]]
    set_property SCOPED_TO_REF $design $file
    set_property SCOPED_TO_CELLS $cell $file
}

# Creates the project of one lesson in a folder and leaves it open.
proc make_project {L folder} {
    set dir [dict get $L dir]
    set name [file tail $dir]
    file mkdir $folder
    foreach old [glob -nocomplain -directory $folder *] { file delete -force $old }
    create_project -force $name $folder -part [part_of $L]

    set rtl [rtl_files $L 0]
    set data {}; foreach d [dict get $L data] { lappend data [resolve $L $d] }
    # Vivado copies a memory file into its simulation folder only if the name ends in .mem.
    foreach d $data { if {[file extension $d] ne ".mem"} { error "[file tail $d] must be called .mem" } }
    set board {}; foreach x [dict get $L constraints] { lappend board [resolve $L $x] }
    set bench {}; foreach x [dict get $L measure_xdc] { lappend bench [resolve $L $x] }
    set tests {}
    foreach f [dict get $L tb_files] { lappend tests [resolve $L $f] }
    foreach t [dict get $L tests] { lappend tests [test_file $L $t] }

    add_to sources_1 [concat $rtl $data]
    add_to constrs_1 $board
    add_to sim_1 $tests
    if {[dict get $L ip] ne ""} { source [resolve $L [dict get $L ip]] }
    add_system $L

    set tops [concat [dict get $L top] [dict get $L measure] [dict get $L demo_fail]]
    set main [lindex $tops 0]
    if {[llength $bench]} {
        create_fileset -quiet -constrset constrs_measure
        add_to constrs_measure $bench
        set_property USED_IN {synthesis implementation out_of_context} [get_files -of_objects [get_filesets constrs_measure]]
    }
    set done {}
    foreach top $tops {
        if {$top in $done} continue
        lappend done $top
        set ooc [expr {$top in [dict get $L measure]}]
        set v [variant_of $L $top]
        if {$top eq $main} {
            set_property top $top [get_filesets sources_1]
            set synth synth_1; set impl impl_1
            if {$ooc} { set_property CONSTRSET constrs_measure [get_runs {synth_1 impl_1}] }
        } else {
            # Another way to build the main top needs no source set of its own.
            set srcset sources_1
            if {[dict get $v top] ne $main} {
                set srcset $top
                create_fileset -srcset $top
                add_to $top [concat $rtl $data]
                set_property top $top [get_filesets $top]
            }
            set synth synth_$top; set impl impl_$top
            set constrset [expr {$ooc ? "constrs_measure" : "constrs_1"}]
            if {[dict exists $L own_constraints $top]} {
                set constrset constrs_$top
                create_fileset -quiet -constrset $constrset
                add_to $constrset [constraint_files $L $top board]
                if {$ooc} { set_property USED_IN {synthesis implementation out_of_context} [get_files -of_objects [get_filesets $constrset]] }
            }
            create_run -quiet $synth -srcset $srcset -constrset $constrset -flow {Vivado Synthesis 2025}
            create_run -quiet $impl -parent_run $synth -flow {Vivado Implementation 2025}
        }
        if {[dict get $v synth] ne ""} { set_property strategy [dict get $v synth] [get_runs $synth] }
        if {[dict get $v impl] ne ""} { set_property strategy [dict get $v impl] [get_runs $impl] }
        set_up_runs $synth $impl $ooc
    }
    # A lesson that only tests something has no runs to set up, but this is on by default.
    if {![llength $tops]} { set_property AUTO_INCREMENTAL_CHECKPOINT 0 [get_runs synth_1] }

    set first [lindex [dict get $L tests] 0]
    if {$first ne ""} {
        set_property top $first [get_filesets sim_1]
        if {[dict get $L bug] ne ""} {
            create_fileset -simset sim_bug
            if {[dict get $L project_sim] ne ""} {
                # A project can hold a block design only once, so both simulation sets take it from
                # sources_1. The file with the bug is left out there, and each set brings its own.
                foreach b [dict get $L bug] {
                    foreach f $rtl {
                        if {[file tail $f] ne [file tail $b]} continue
                        set_property USED_IN_SIMULATION false [get_files -of_objects [get_filesets sources_1] $f]
                        add_to sim_1 $f
                    }
                    add_to sim_bug [resolve $L $b]
                }
                add_to sim_bug $tests
                add_program $L sim_bug
            } else {
                set_property SOURCE_SET {} [get_filesets sim_bug]
                add_to sim_bug [concat [rtl_files $L 1] $data $tests]
            }
            set show [dict get $L bug_test]
            set_property top [expr {$show ne "" ? $show : $first}] [get_filesets sim_bug]
        }
        foreach s [get_filesets -filter {FILESET_TYPE == SimulationSrcs}] {
            set_property include_dirs [list [file join $dir tb] [file join $dir rtl]] $s
            set_property -name xsim.simulate.runtime -value all -objects $s
            # Recording everything inside a processor would make the simulation crawl.
            set_property -name xsim.simulate.log_all_signals -value [expr {[dict get $L project_sim] eq ""}] -objects $s
            # Post-implementation simulation: a pulse shorter than the delay of a gate dies in it.
            if {[dict get $L gate_test] ne ""} { set_property TRANSPORT_PATH_DELAY 100 $s }
            if {[dict get $L xelab_args] ne ""} {
                set_property -name xsim.elaborate.xelab.more_options -value [dict get $L xelab_args] -objects $s
                if {"uvm" in [dict get $L xelab_args]} {
                    set_property -name xsim.compile.xvlog.more_options -value {-L uvm} -objects $s
                }
            }
        }
        update_compile_order -fileset sim_1
        current_fileset -simset [get_filesets sim_1]
    }
    update_compile_order -fileset sources_1
}
