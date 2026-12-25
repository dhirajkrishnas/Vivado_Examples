## Vivado's own logic analyser, watching the same four signals. The "Set Up Debug"
## wizard writes lines like these into your constraints file.
create_debug_core ila ila
set_property C_DATA_DEPTH      1024  [get_debug_cores ila]
set_property C_INPUT_PIPE_STAGES 1   [get_debug_cores ila]
set_property C_TRIGIN_EN       false [get_debug_cores ila]
set_property C_TRIGOUT_EN      false [get_debug_cores ila]
connect_debug_port ila/clk [get_nets clk_IBUF_BUFG]

## Capture control: store a sample only when a condition is true, and not in every clock
## cycle. It takes one comparator of each probe, and the trigger needs another: two.
set_property C_EN_STRG_QUAL        true [get_debug_cores ila]
set_property ALL_PROBE_SAME_MU     true [get_debug_cores ila]
set_property ALL_PROBE_SAME_MU_CNT 2    [get_debug_cores ila]

set_property PORT_WIDTH 4 [get_debug_ports ila/probe0]
connect_debug_port ila/probe0 [get_nets {probe[0] probe[1] probe[2] probe[3]}]

## The condition: our own analyser's "take a sample now".
create_debug_port ila probe
set_property PORT_WIDTH 1 [get_debug_ports ila/probe1]
connect_debug_port ila/probe1 [get_nets sample_en]
