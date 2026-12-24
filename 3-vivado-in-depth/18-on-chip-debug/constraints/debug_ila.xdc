## Vivado's own logic analyser, watching the same four signals. This is what the
## "Set Up Debug" wizard writes into your constraints file.
create_debug_core ila ila
set_property C_DATA_DEPTH      1024  [get_debug_cores ila]
set_property C_INPUT_PIPE_STAGES 1   [get_debug_cores ila]
set_property C_TRIGIN_EN       false [get_debug_cores ila]
set_property C_TRIGOUT_EN      false [get_debug_cores ila]
connect_debug_port ila/clk [get_nets clk_IBUF_BUFG]

set_property PORT_WIDTH 4 [get_debug_ports ila/probe0]
connect_debug_port ila/probe0 [get_nets {probe[0] probe[1] probe[2] probe[3]}]
