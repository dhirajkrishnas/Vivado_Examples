## 100 MHz clock
set_property -dict {PACKAGE_PIN W5   IOSTANDARD LVCMOS33} [get_ports {clk}]
create_clock -name clk -period 10.000 [get_ports clk]

## Push buttons, high while pressed
set_property -dict {PACKAGE_PIN U18  IOSTANDARD LVCMOS33} [get_ports {btnC}]
set_property -dict {PACKAGE_PIN W19  IOSTANDARD LVCMOS33} [get_ports {btnL}]

## USB serial port, named from the FPGA's side: RsTx goes out
set_property -dict {PACKAGE_PIN A18  IOSTANDARD LVCMOS33} [get_ports {RsTx}]

## LEDs, right to left
set_property -dict {PACKAGE_PIN U16  IOSTANDARD LVCMOS33} [get_ports {led[0]}]

## People and LEDs are slow, and inputs go through synchronisers, so these pins
## have no timing requirement of their own.
set_false_path -from [get_ports {btnC btnL}]
set_false_path -to   [get_ports {RsTx led[*]}]

## The Basys 3 powers its configuration pins at 3.3 V
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
