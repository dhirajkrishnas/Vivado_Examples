## PYNQ-Z2. The Arty Z7-20 and the PYNQ-Z1 have their LEDs on the same pins.
## The processor's own pins and its clock need no lines here: they come with the block "ps".
set_property -dict {PACKAGE_PIN R14  IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN P14  IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN N16  IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN M14  IOSTANDARD LVCMOS33} [get_ports {led[3]}]
set_false_path -to [get_ports {led[*]}]
