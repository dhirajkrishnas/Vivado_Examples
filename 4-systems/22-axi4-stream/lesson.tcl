set title       "AXI4-Stream: finding edges in a picture"
set rtl         {@stream_register.sv rtl/stream_edges.sv}
set tests       {stream_edges_tb}
set bug         {bug/stream_edges.sv}
set measure     {stream_edges}
set measure_xdc {constraints/measure.xdc}
