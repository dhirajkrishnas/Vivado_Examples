## 100 MHz clock
set_property -dict {PACKAGE_PIN W5   IOSTANDARD LVCMOS33} [get_ports {clk}]
create_clock -name clk -period 10.000 [get_ports clk]

## Push buttons, high while pressed
set_property -dict {PACKAGE_PIN U18  IOSTANDARD LVCMOS33} [get_ports {btnC}]

## Slide switches, right to left
set_property -dict {PACKAGE_PIN V17  IOSTANDARD LVCMOS33} [get_ports {sw[0]}]

## LEDs, right to left
set_property -dict {PACKAGE_PIN U16  IOSTANDARD LVCMOS33} [get_ports {led[0]}]

## Seven-segment display: segments a to g, then the point, then the digit enables (all active low)
set_property -dict {PACKAGE_PIN W7   IOSTANDARD LVCMOS33} [get_ports {seg[0]}]
set_property -dict {PACKAGE_PIN W6   IOSTANDARD LVCMOS33} [get_ports {seg[1]}]
set_property -dict {PACKAGE_PIN U8   IOSTANDARD LVCMOS33} [get_ports {seg[2]}]
set_property -dict {PACKAGE_PIN V8   IOSTANDARD LVCMOS33} [get_ports {seg[3]}]
set_property -dict {PACKAGE_PIN U5   IOSTANDARD LVCMOS33} [get_ports {seg[4]}]
set_property -dict {PACKAGE_PIN V5   IOSTANDARD LVCMOS33} [get_ports {seg[5]}]
set_property -dict {PACKAGE_PIN U7   IOSTANDARD LVCMOS33} [get_ports {seg[6]}]
set_property -dict {PACKAGE_PIN V7   IOSTANDARD LVCMOS33} [get_ports {dp}]
set_property -dict {PACKAGE_PIN U2   IOSTANDARD LVCMOS33} [get_ports {an[0]}]
set_property -dict {PACKAGE_PIN U4   IOSTANDARD LVCMOS33} [get_ports {an[1]}]
set_property -dict {PACKAGE_PIN V4   IOSTANDARD LVCMOS33} [get_ports {an[2]}]
set_property -dict {PACKAGE_PIN W4   IOSTANDARD LVCMOS33} [get_ports {an[3]}]

## People and LEDs are slow, and inputs go through synchronisers, so these pins
## have no timing requirement of their own.
set_false_path -from [get_ports {btnC sw[*]}]
set_false_path -to   [get_ports {led[*] seg[*] dp an[*]}]

## The Basys 3 powers its configuration pins at 3.3 V
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
