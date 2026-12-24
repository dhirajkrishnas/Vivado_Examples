## What the ADC needs from us and promises us. All numbers are in ns.
##
##   ADC data sheet: new data at most 12 after sclk falls, old data stays at least 3
##                   cs_n steady 10 before sclk falls, and 5 after
##   Board wires:    1 in each direction

## sclk leaves the chip as a clock, made by a register that toggles every second
## cycle. This also tells Vivado to include the delay of getting sclk to its pin.
create_generated_clock -name adc_sclk -source [get_pins {u_reader/sclk_reg/C}] -divide_by 4 [get_ports adc_sclk]

## Data comes back after a falling edge: 1 + 12 + 1 at the latest, 1 + 3 + 1 at the earliest.
set_input_delay -clock adc_sclk -clock_fall -max 14.0 [get_ports adc_miso]
set_input_delay -clock adc_sclk -clock_fall -min  5.0 [get_ports adc_miso]

## By default Vivado assumes the data is caught by the very next clk edge, 10 ns after
## sclk falls. The reader looks at the fourth edge instead, 40 ns after. The second
## line keeps the hold check where it belongs: the old bit, at the edge where sclk falls.
set_multicycle_path -setup 4 -from [get_clocks adc_sclk] -to [get_clocks clk]
set_multicycle_path -hold  3 -from [get_clocks adc_sclk] -to [get_clocks clk]

## cs_n changes only together with a rising edge of sclk: 20 ns before the next
## falling edge, and 20 ns after the last one.
set_output_delay -clock adc_sclk -clock_fall -max 10.0 [get_ports adc_cs_n]
set_output_delay -clock adc_sclk -clock_fall -min -5.0 [get_ports adc_cs_n]
set_multicycle_path -setup 2 -start -from [get_clocks clk] -to [get_clocks adc_sclk]
set_multicycle_path -hold  3 -start -from [get_clocks clk] -to [get_clocks adc_sclk]
