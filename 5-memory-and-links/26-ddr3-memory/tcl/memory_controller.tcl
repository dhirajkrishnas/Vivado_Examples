# Creates the DDR3 controller from its settings file. In the window this is the Memory
# Interface Generator with "Import settings". Runs inside an open project.
if {![info exists lesson]} { set lesson [file dirname [file dirname [file normalize [info script]]]] }

create_ip -vlnv xilinx.com:ip:mig_7series -module_name ddr3 -dir $lesson/ip
file copy -force $lesson/ip/ddr3.prj $lesson/ip/ddr3/mig_a.prj
set_property -dict {
    CONFIG.XML_INPUT_FILE        mig_a.prj
    CONFIG.RESET_BOARD_INTERFACE Custom
    CONFIG.MIG_DONT_TOUCH_PARAM  Custom
    CONFIG.BOARD_MIG_PARAM       Custom
} [get_ips ddr3]
