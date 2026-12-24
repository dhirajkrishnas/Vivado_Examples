## Two clocks from two different crystals: 142.9 MHz and 100 MHz.
create_clock -name wr_clk -period  7.000 [get_ports wr_clk]
create_clock -name rd_clk -period 10.000 [get_ports rd_clk]

## Vivado assumes that clocks are related unless you say otherwise. These are not,
## so there is no edge-to-edge timing to check. What must be checked is that the
## bits of one Gray-coded pointer do not arrive more than one period apart, so the
## delay across is limited to the shorter of the two periods.
set_max_delay -datapath_only 7.000 -from [get_clocks wr_clk] -to [get_clocks rd_clk]
set_max_delay -datapath_only 7.000 -from [get_clocks rd_clk] -to [get_clocks wr_clk]
