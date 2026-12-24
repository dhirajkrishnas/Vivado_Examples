## 100 MHz clock
set_property -dict {PACKAGE_PIN W5   IOSTANDARD LVCMOS33} [get_ports {clk}]
create_clock -name clk -period 10.000 [get_ports clk]

## Push buttons, high while pressed
set_property -dict {PACKAGE_PIN U18  IOSTANDARD LVCMOS33} [get_ports {btnC}]

## LEDs, right to left
set_property -dict {PACKAGE_PIN U16  IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN E19  IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN U19  IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN V19  IOSTANDARD LVCMOS33} [get_ports {led[3]}]
set_property -dict {PACKAGE_PIN W18  IOSTANDARD LVCMOS33} [get_ports {led[4]}]
set_property -dict {PACKAGE_PIN U15  IOSTANDARD LVCMOS33} [get_ports {led[5]}]
set_property -dict {PACKAGE_PIN U14  IOSTANDARD LVCMOS33} [get_ports {led[6]}]
set_property -dict {PACKAGE_PIN V14  IOSTANDARD LVCMOS33} [get_ports {led[7]}]

## ADC on Pmod connector JB: pins 1, 2 and 3
set_property -dict {PACKAGE_PIN A14  IOSTANDARD LVCMOS33} [get_ports adc_cs_n]
set_property -dict {PACKAGE_PIN A16  IOSTANDARD LVCMOS33} [get_ports adc_miso]
set_property -dict {PACKAGE_PIN B15  IOSTANDARD LVCMOS33} [get_ports adc_sclk]

## People and LEDs are slow, and inputs go through synchronisers, so these pins
## have no timing requirement of their own.
set_false_path -from [get_ports {btnC}]
set_false_path -to   [get_ports {led[*]}]

## The Basys 3 powers its configuration pins at 3.3 V
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
