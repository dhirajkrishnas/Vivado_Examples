# Creates the DDR3 controller from its settings file, without the pages of the Memory
# Interface Generator. Runs inside an open project.
#
# The controller keeps a copy of the settings, mig_a.prj, and reads only that one.
if {![info exists lesson]} { set lesson [file dirname [file dirname [file normalize [info script]]]] }

create_ip -vlnv xilinx.com:ip:mig_7series -module_name ddr3 -dir $lesson/ip
file copy -force $lesson/ip/ddr3.prj $lesson/ip/ddr3/mig_a.prj
set_property -dict {
    CONFIG.XML_INPUT_FILE        mig_a.prj
    CONFIG.RESET_BOARD_INTERFACE Custom
    CONFIG.MIG_DONT_TOUCH_PARAM  Custom
    CONFIG.BOARD_MIG_PARAM       Custom
} [get_ips ddr3]
