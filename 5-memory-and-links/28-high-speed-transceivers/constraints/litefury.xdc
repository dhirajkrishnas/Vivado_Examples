## LiteFury (XC7A100T-L2FGG484E)
set_property PACKAGE_PIN J19 [get_ports sys_clk_p]
set_property PACKAGE_PIN H19 [get_ports sys_clk_n]
set_property IOSTANDARD LVDS_25 [get_ports {sys_clk_p sys_clk_n}]
create_clock -name sys_clk -period 5.000 [get_ports sys_clk_p]

## Pins of a transceiver have no IOSTANDARD. The reference clock and lane 0 of the slot:
set_property PACKAGE_PIN F6  [get_ports ref_clk_p]
set_property PACKAGE_PIN B6  [get_ports tx_p]
set_property PACKAGE_PIN B10 [get_ports rx_p]
create_clock -name ref_clk -period 10.000 [get_ports ref_clk_p]

set_property -dict {PACKAGE_PIN J1  IOSTANDARD LVCMOS33 PULLUP true} [get_ports rst_n]
set_property -dict {PACKAGE_PIN G1  IOSTANDARD LVCMOS33} [get_ports clkreq_n]
set_property -dict {PACKAGE_PIN G3  IOSTANDARD LVCMOS33} [get_ports {led_n[0]}]
set_property -dict {PACKAGE_PIN H3  IOSTANDARD LVCMOS33} [get_ports {led_n[1]}]
set_property -dict {PACKAGE_PIN G4  IOSTANDARD LVCMOS33} [get_ports {led_n[2]}]
set_property -dict {PACKAGE_PIN H4  IOSTANDARD LVCMOS33} [get_ports {led_n[3]}]
set_false_path -from [get_ports rst_n]
set_false_path -to   [get_ports {led_n[*] clkreq_n}]

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
