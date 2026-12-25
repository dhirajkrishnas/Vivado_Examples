# Packs the peripheral into an IP block that shows up in Vivado's IP Catalog.
#
#   vivado -mode batch -source package_ip.tcl
#
# The result is in output/ip. Add that folder under Settings > IP > Repository to use it
# in another project. (Lesson 23 takes the module without packaging it.)
set here   [file dirname [file normalize [info script]]]
set lesson [file dirname $here]
set common [file normalize $lesson/../../common/rtl]
set out    [expr {[info exists ip_output] ? $ip_output : "$here/output/ip"}]

create_project -force package_panel $out/../package_project -part xc7a35tcpg236-1
add_files [list $common/synchronizer.v $common/debouncer.v $common/axi_lite_slave.v $lesson/rtl/axi_panel.v]
set_property top axi_panel [current_fileset]
update_compile_order -fileset sources_1

# Vivado finds the AXI port, the clock and the reset by their names.
ipx::package_project -root_dir $out -vendor vivado_examples -library learn -taxonomy /UserIP -import_files -force
set core [ipx::current_core]
set_property name         axi_panel $core
set_property version      1.0 $core
set_property display_name "LEDs, switches and a button (AXI4-Lite)" $core
set_property description  "Lesson 21 of Vivado Examples" $core

puts "Interfaces found: [get_property NAME [ipx::get_bus_interfaces -of_objects $core]]"
ipx::create_xgui_files $core
ipx::update_checksums $core
ipx::check_integrity $core
ipx::save_core $core
close_project
puts "DONE: $out/component.xml"
