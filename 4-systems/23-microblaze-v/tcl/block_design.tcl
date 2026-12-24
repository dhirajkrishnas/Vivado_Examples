# Draws the block design. Every command here is a click in the window; the lesson
# page shows the clicks. Runs inside an open project that has the RTL of the lesson.
if {![info exists lesson]} { set lesson [file dirname [file dirname [file normalize [info script]]]] }

create_bd_design -dir $lesson/bd system

# The wires to the outside.
create_bd_port -dir I -type clk -freq_hz 100000000 clk
create_bd_port -dir I -type rst resetn
set_property CONFIG.POLARITY ACTIVE_LOW [get_bd_ports resetn]
create_bd_port -dir I -from 15 -to 0 switches
create_bd_port -dir I button
create_bd_port -dir O -from 15 -to 0 leds
create_bd_intf_port -mode Master -vlnv xilinx.com:interface:uart_rtl:1.0 uart     ;# uart_rxd and uart_txd

# The processor. "Run Block Automation" adds its memory, debugger and reset.
create_bd_cell -type ip -vlnv xilinx.com:ip:microblaze_riscv microblaze_0
apply_bd_automation -rule xilinx.com:bd_rule:microblaze_riscv -config {
    preset None  local_mem 32KB  ecc None  cache None  debug_module {Debug Enabled}
    axi_periph Enabled  axi_intc 0  clk {/clk (100 MHz)}
} [get_bd_cells microblaze_0]

# Two peripherals: a serial port from the catalog, and our own module from lesson 21.
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_uartlite uart
set_property CONFIG.C_BAUDRATE 115200 [get_bd_cells uart]
create_bd_cell -type module -reference axi_panel panel

# "Run Connection Automation" adds the bus between them.
foreach port {uart/S_AXI panel/s_axi} {
    apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {
        Master {/microblaze_0 (Periph)}  Clk_master {/clk (100 MHz)}  Clk_slave Auto  Clk_xbar Auto  intc_ip Auto
    } [get_bd_intf_pins $port]
}

connect_bd_net [get_bd_ports switches] [get_bd_pins panel/switches]
connect_bd_net [get_bd_ports button]   [get_bd_pins panel/button]
connect_bd_net [get_bd_ports leds]     [get_bd_pins panel/leds]
connect_bd_net [get_bd_ports resetn]   [get_bd_pins rst_clk_100M/ext_reset_in]
connect_bd_intf_net [get_bd_intf_ports uart] [get_bd_intf_pins uart/UART]

# The address map. The software uses the same numbers.
assign_bd_address
set_property offset 0x40600000 [get_bd_addr_segs microblaze_0/Data/SEG_uart_Reg]
set_property offset 0x44A00000 [get_bd_addr_segs microblaze_0/Data/SEG_panel_reg0]

regenerate_bd_layout
validate_bd_design
save_bd_design
