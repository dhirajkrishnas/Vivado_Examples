## LiteFury (XC7A100T-L2FGG484E). Pins of a transceiver have no IOSTANDARD.
set_property PACKAGE_PIN F6  [get_ports ref_clk_p]
create_clock -name ref_clk -period 10.000 [get_ports ref_clk_p]
set_property PACKAGE_PIN B6  [get_ports tx_p]
set_property PACKAGE_PIN B10 [get_ports rx_p]

## The IP block assumes another transceiver than the one that this board uses for lane 0.
set_property LOC GTPE2_CHANNEL_X0Y6 [get_cells -hierarchical -filter {REF_NAME == GTPE2_CHANNEL}]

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
