# Draws the block design. Every command here is a click in the window; the lesson
# page shows the clicks. Runs inside an open project.
if {![info exists lesson]} { set lesson [file dirname [file dirname [file normalize [info script]]]] }

create_bd_design -dir $lesson/bd system

# The processor side ("PS"): two ARM cores that are always there. We choose which doors to open.
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7 ps
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {
    make_external "FIXED_IO, DDR"  apply_board_preset 0  Master Disable  Slave Disable
} [get_bd_cells ps]
set_property -dict {
    CONFIG.PCW_CRYSTAL_PERIPHERAL_FREQMHZ   50
    CONFIG.PCW_UIPARAM_DDR_PARTNO           {MT41K256M16 RE-125}
    CONFIG.PCW_UIPARAM_DDR_BUS_WIDTH        {16 Bit}
    CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ     100
    CONFIG.PCW_USE_M_AXI_GP0                1
    CONFIG.PCW_USE_S_AXI_HP0                1
    CONFIG.PCW_S_AXI_HP0_DATA_WIDTH         64
    CONFIG.PCW_UART0_PERIPHERAL_ENABLE      1
    CONFIG.PCW_UART0_UART0_IO               {MIO 14 .. 15}
} [get_bd_cells ps]

# DMA: fetches bytes from the memory as a stream, and puts another stream back.
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma dma
set_property -dict {
    CONFIG.c_include_sg                0
    CONFIG.c_sg_length_width           23
    CONFIG.c_m_axi_mm2s_data_width     32
    CONFIG.c_m_axis_mm2s_tdata_width   8
    CONFIG.c_mm2s_burst_size           16
    CONFIG.c_s2mm_burst_size           16
} [get_bd_cells dma]

# The two streams leave the drawing: the filter between them is ordinary Verilog.
create_bd_intf_port -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 to_filter
create_bd_intf_port -mode Slave  -vlnv xilinx.com:interface:axis_rtl:1.0 from_filter
set_property -dict {CONFIG.TDATA_NUM_BYTES 1 CONFIG.HAS_TKEEP 1 CONFIG.HAS_TLAST 1} [get_bd_intf_ports from_filter]
connect_bd_intf_net [get_bd_intf_pins dma/M_AXIS_MM2S] [get_bd_intf_ports to_filter]
connect_bd_intf_net [get_bd_intf_ports from_filter]    [get_bd_intf_pins dma/S_AXIS_S2MM]

# "Run Connection Automation": the processor commands the DMA through GP0, a slow door ...
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {
    Master /ps/M_AXI_GP0  Slave /dma/S_AXI_LITE  Clk_master {/ps/FCLK_CLK0 (100 MHz)}  Clk_slave Auto  Clk_xbar Auto
    intc_ip {New AXI Interconnect}  master_apm 0
} [get_bd_intf_pins dma/S_AXI_LITE]
# ... and the DMA reaches the memory through HP0, a fast one.
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {
    Master /dma/M_AXI_MM2S  Slave /ps/S_AXI_HP0  Clk_master Auto  Clk_slave Auto  Clk_xbar Auto
    intc_ip {New AXI Interconnect}  master_apm 0
} [get_bd_intf_pins ps/S_AXI_HP0]
set hp [get_bd_cells -of_objects [get_bd_intf_pins -of_objects [get_bd_intf_nets -of_objects [get_bd_intf_pins ps/S_AXI_HP0]] -filter {MODE == Master}]]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config "
    Master /dma/M_AXI_S2MM  Slave /ps/S_AXI_HP0  Clk_master Auto  Clk_slave Auto  Clk_xbar Auto
    intc_ip $hp  master_apm 0
" [get_bd_intf_pins dma/M_AXI_S2MM]

# The filter needs the clock and the reset too.
create_bd_port -dir O -type clk clk
create_bd_port -dir O -type rst resetn
connect_bd_net [get_bd_ports clk] [get_bd_pins ps/FCLK_CLK0]
connect_bd_net [get_bd_ports resetn] [get_bd_pins -of_objects [get_bd_cells -filter {VLNV =~ *proc_sys_reset*}] -filter {NAME == peripheral_aresetn}]
set_property CONFIG.ASSOCIATED_BUSIF {to_filter:from_filter} [get_bd_ports clk]

# The address map. The software uses the same numbers.
assign_bd_address
set_property offset 0x40400000 [get_bd_addr_segs ps/Data/SEG_dma_Reg]

regenerate_bd_layout
validate_bd_design
save_bd_design
