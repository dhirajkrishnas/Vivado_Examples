## Digilent Arty A7-100T. The pins of the memory itself are in the IP block "ddr3".
create_clock -name clk -period 10.000 [get_ports clk]
set_property -dict {PACKAGE_PIN E3   IOSTANDARD LVCMOS33} [get_ports {clk}]
set_property -dict {PACKAGE_PIN C2   IOSTANDARD LVCMOS33} [get_ports {ck_rst}]
set_property -dict {PACKAGE_PIN H5   IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN J5   IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN T9   IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN T10  IOSTANDARD LVCMOS33} [get_ports {led[3]}]
set_property -dict {PACKAGE_PIN D10  IOSTANDARD LVCMOS33} [get_ports {uart_tx_pin}]

## A person, a slow serial line and LEDs do not care about nanoseconds.
set_false_path -from [get_ports ck_rst]
set_false_path -to   [get_ports {led[*] uart_tx_pin}]

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
