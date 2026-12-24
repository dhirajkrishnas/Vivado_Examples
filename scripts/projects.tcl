# Runs inside Vivado. Writes <lesson>/vivado/<lesson>.xpr from each lesson.tcl.
set argv0 projects.tcl
source [file join [file dirname [file normalize [info script]]] run.tcl]
source [file join $ROOT scripts make_project.tcl]

proc write_project {dir} {
    global ROOT
    set L [load_lesson $dir]
    set name [file tail $dir]
    set folder [file join $dir vivado]
    make_project $L $folder
    close_project

    # Vivado stores this computer's absolute path; the project does not need it.
    set xpr [file join $folder $name.xpr]
    set text [read_file $xpr]
    regsub {(<Project [^>]*Path=")[^"]*"} $text "\\1$name.xpr\"" text
    set f [open $xpr w]; fconfigure $f -translation lf; puts -nonewline $f $text; close $f
    foreach extra [glob -nocomplain -directory $folder *] {
        if {[file extension $extra] ne ".xpr"} { file delete -force $extra }
    }
    set leaks [regexp -all [file dirname $ROOT] $text]
    puts "@@ [dict get $L id] $name.xpr[expr {$leaks ? "   WARNING: $leaks absolute paths" : ""}]"
}

set failed 0
foreach dir [lesson_dirs] {
    if {[llength $argv] && [lesson_id $dir] ni $argv} continue
    if {[catch {write_project $dir} message]} {
        puts "@@ FAILED [file tail $dir]: $message"
        incr failed
        catch {close_project -quiet}
    }
}
exit [expr {$failed ? 1 : 0}]
