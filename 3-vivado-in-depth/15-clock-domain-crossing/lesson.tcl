set title       "Crossing between two clocks"
set rtl         {@synchronizer.v @pointer_sync.sv @async_fifo.sv rtl/pulse_crossing.v rtl/crossing_naive.v rtl/crossing_fifo.sv}
set tests       {async_fifo_tb pulse_crossing_tb}
set bug         {bug/async_fifo.sv}
set measure     {crossing_naive crossing_fifo}
set demo_fail   {crossing_naive}
set measure_xdc {constraints/two_clocks.xdc}
