set title       "A RISC-V processor: one cycle, then five stages"
set rtl         {@synchronizer.v @uart_tx.v
                 rtl/rv32_decode.sv rtl/rv32_alu.sv rtl/rv32_branch.sv rtl/rv32_store_align.sv rtl/rv32_load_align.sv
                 rtl/rv32_single.sv rtl/rv32_pipeline.sv
                 rtl/program_memory.sv rtl/computer.sv rtl/speed_single.sv rtl/speed_pipeline.sv}
set top         computer
set constraints {constraints/basys3.xdc}
set tests       {compare_tb riscv_tests_tb unknown_tb computer_tb}
set data        {software/program.mem tests/riscv_tests.mem}
set bug         {bug/rv32_pipeline.sv}
set measure     {speed_single speed_pipeline}
set demo_fail   {speed_single}
set measure_xdc {constraints/measure.xdc}
