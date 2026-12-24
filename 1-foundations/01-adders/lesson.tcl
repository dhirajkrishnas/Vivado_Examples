set title       "Adders: from gates to the carry chain"
set rtl         {rtl/full_adder.v rtl/ripple_adder.v rtl/plus_adder.v rtl/adder_board.v rtl/ripple_adder_timed.v rtl/plus_adder_timed.v}
set top         adder_board
set constraints {constraints/basys3.xdc}
set tests       {full_adder_tb adders_tb}
set bug         {bug/full_adder.v}
set measure     {ripple_adder_timed plus_adder_timed}
set measure_xdc {constraints/measure.xdc}
set demo_fail   {ripple_adder_timed}
