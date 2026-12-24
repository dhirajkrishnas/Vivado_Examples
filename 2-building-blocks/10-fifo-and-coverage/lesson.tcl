set title       "FIFO: assertions and functional coverage"
set rtl         {@sync_fifo.sv rtl/fifo_16.sv rtl/fifo_1024.sv}
set tests       {fifo_tb fifo_coverage_tb}
set xsim_only   {fifo_coverage_tb}
set bug         {bug/sync_fifo.sv}
set measure     {fifo_16 fifo_1024}
set measure_xdc {constraints/measure.xdc}
