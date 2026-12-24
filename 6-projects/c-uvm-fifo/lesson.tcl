set title       "Professional verification: a UVM testbench for the FIFO"
set rtl         {@sync_fifo.sv}
set tests       {fifo_uvm_tb}
set tb_files    {tb/fifo_if.sv tb/fifo_uvm_pkg.sv}
set xsim_only   {fifo_uvm_tb}
set xelab_args  {-L uvm}
set bug         {bug/sync_fifo.sv}
