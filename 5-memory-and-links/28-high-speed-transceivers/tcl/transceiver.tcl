# Creates the Aurora link: one lane, 5 Gbit/s, 32 bits per clock cycle at 125 MHz.
if {![info exists lesson]} { set lesson [file dirname [file dirname [file normalize [info script]]]] }

create_ip -vlnv xilinx.com:ip:aurora_8b10b -module_name aurora -dir $lesson/ip
set_property -dict {
    CONFIG.C_LINE_RATE        5
    CONFIG.C_LANE_WIDTH       4
    CONFIG.C_REFCLK_FREQUENCY 100.000
    CONFIG.C_INIT_CLK         50.0
    CONFIG.SINGLEEND_INITCLK  true
    CONFIG.Interface_Mode     Streaming
    CONFIG.SupportLevel       1
    CONFIG.C_DRP_IF           false
} [get_ips aurora]
