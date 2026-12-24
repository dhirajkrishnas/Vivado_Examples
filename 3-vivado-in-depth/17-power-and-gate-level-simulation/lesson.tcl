set title       "Power, and simulating the finished chip"
set rtl         {rtl/loudness_always.sv rtl/loudness_gated.sv}
set tests       {loudness_tb}
set bug         {bug/loudness_gated.sv}
set measure     {loudness_always loudness_gated}
set measure_xdc {constraints/measure.xdc}
# After routing, simulate the netlist of these tops with this testbench, and use
# the activity it records to estimate the power.
set gate_test   loudness_tb
