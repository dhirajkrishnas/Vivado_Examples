# Simulates the complete board, with the real controller and Micron's model of the chip.
#
#   vivado -mode batch -source full_simulation.tcl
#
# Micron's model comes with Vivado, but may not be copied into this repository. So the
# script lets Vivado write its example project, takes the model from there, and puts
# everything into a project of its own in output/.
set here   [file dirname [file normalize [info script]]]
set lesson [file dirname $here]
set common [file normalize $lesson/../../common/rtl]
set out    [expr {[info exists env(FULL_SIM_OUT)] ? $env(FULL_SIM_OUT) : "$here/output"}]
file mkdir $out

create_project -force full $out/full -part xc7a100tcsg324-1
add_files [concat $common/uart_tx.v [glob $lesson/rtl/*.sv]]
add_files $lesson/ip/ddr3/ddr3.xci
set_property top ddr_board [current_fileset]
generate_target {synthesis simulation} [get_ips ddr3]

# The example project of the controller contains the model, set up for our memory chip.
open_example_project -force -in_process -dir $out [get_ips ddr3]
set model [get_files -of_objects [get_filesets sim_1] {*ddr3_model.sv *ddr3_model_parameters.vh}]
current_project full
add_files -fileset sim_1 [concat $model $lesson/tb/ddr_board_full_tb.sv]
set_property top ddr_board_full_tb [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_1]
launch_simulation
