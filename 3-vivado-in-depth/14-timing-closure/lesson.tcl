set title       "Timing closure: from failing to 200 MHz"
set rtl         {rtl/peak_chain.sv rtl/peak_tree.sv rtl/peak_pipelined.sv}
set tests       {peak_tb}
set bug         {bug/peak_pipelined.sv}
set measure     {peak_chain peak_tree peak_pipelined}
set demo_fail   {peak_chain peak_tree}
set measure_xdc {constraints/measure.xdc}
