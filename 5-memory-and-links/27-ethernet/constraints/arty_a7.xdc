## Digilent Arty A7-100T
set_property -dict {PACKAGE_PIN E3   IOSTANDARD LVCMOS33} [get_ports {clk}]
set_property -dict {PACKAGE_PIN C2   IOSTANDARD LVCMOS33} [get_ports {ck_rst}]
set_property -dict {PACKAGE_PIN H5   IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN J5   IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN T9   IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN T10  IOSTANDARD LVCMOS33} [get_ports {led[3]}]

## The Ethernet chip, a DP83848J
set_property -dict {PACKAGE_PIN G18  IOSTANDARD LVCMOS33} [get_ports {eth_ref_clk}]
set_property -dict {PACKAGE_PIN C16  IOSTANDARD LVCMOS33} [get_ports {eth_rstn}]
set_property -dict {PACKAGE_PIN F15  IOSTANDARD LVCMOS33} [get_ports {eth_rx_clk}]
set_property -dict {PACKAGE_PIN G16  IOSTANDARD LVCMOS33} [get_ports {eth_rx_dv}]
set_property -dict {PACKAGE_PIN C17  IOSTANDARD LVCMOS33} [get_ports {eth_rxerr}]
set_property -dict {PACKAGE_PIN D18  IOSTANDARD LVCMOS33} [get_ports {eth_rxd[0]}]
set_property -dict {PACKAGE_PIN E17  IOSTANDARD LVCMOS33} [get_ports {eth_rxd[1]}]
set_property -dict {PACKAGE_PIN E18  IOSTANDARD LVCMOS33} [get_ports {eth_rxd[2]}]
set_property -dict {PACKAGE_PIN G17  IOSTANDARD LVCMOS33} [get_ports {eth_rxd[3]}]
set_property -dict {PACKAGE_PIN H16  IOSTANDARD LVCMOS33} [get_ports {eth_tx_clk}]
set_property -dict {PACKAGE_PIN H15  IOSTANDARD LVCMOS33} [get_ports {eth_tx_en}]
set_property -dict {PACKAGE_PIN H14  IOSTANDARD LVCMOS33} [get_ports {eth_txd[0]}]
set_property -dict {PACKAGE_PIN J14  IOSTANDARD LVCMOS33} [get_ports {eth_txd[1]}]
set_property -dict {PACKAGE_PIN J13  IOSTANDARD LVCMOS33} [get_ports {eth_txd[2]}]
set_property -dict {PACKAGE_PIN H17  IOSTANDARD LVCMOS33} [get_ports {eth_txd[3]}]

## COL tells the chip its address during the reset, and must be 1 then. No other resistor on
## the board pulls it up (schematic of the Arty A7), and an unused pin would pull it down.
set_property -dict {PACKAGE_PIN D17  IOSTANDARD LVCMOS33 PULLUP true} [get_ports {eth_col}]

## Three clocks: ours, and two that the Ethernet chip sends
create_clock -name clk    -period 10.000 [get_ports clk]
create_clock -name rx_clk -period 40.000 [get_ports eth_rx_clk]
create_clock -name tx_clk -period 40.000 [get_ports eth_tx_clk]

## From the data sheet of the DP83848: received data changes 10 to 30 ns after rx_clk.
## Data to send must be there 10 ns before tx_clk and may change right after it.
set_input_delay  -clock rx_clk -max 30.0 [get_ports {eth_rxd[*] eth_rx_dv eth_rxerr}]
set_input_delay  -clock rx_clk -min 10.0 [get_ports {eth_rxd[*] eth_rx_dv eth_rxerr}]
set_output_delay -clock tx_clk -max 10.0 [get_ports {eth_txd[*] eth_tx_en}]
set_output_delay -clock tx_clk -min  0.0 [get_ports {eth_txd[*] eth_tx_en}]

## The clocks have nothing to do with each other. Between them there are only the FIFO's
## Gray-coded pointers, whose bits must stay close together, and resets.
set_max_delay -datapath_only 40.000 -from [get_clocks rx_clk] -to [get_clocks tx_clk]
set_max_delay -datapath_only 40.000 -from [get_clocks tx_clk] -to [get_clocks rx_clk]
set_max_delay -datapath_only 10.000 -from [get_clocks clk]    -to [get_clocks {rx_clk tx_clk}]

## Slow or without a clock of their own
set_false_path -from [get_ports {ck_rst eth_col}]
set_false_path -to   [get_ports {led[*] eth_rstn eth_ref_clk}]

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
