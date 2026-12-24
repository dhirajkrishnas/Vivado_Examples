set title       "Constraints and I/O timing: reading a chip outside the FPGA"
set rtl         {@synchronizer.v @tick_generator.v rtl/adc_reader.v rtl/adc_board.v rtl/adc_board_early.v}
set top         adc_board
set constraints {constraints/basys3.xdc constraints/adc_timing.xdc}
set tests       {adc_reader_tb}
set tb_files    {tb/adc_model.v}
set bug         {bug/adc_reader.v}
set demo_fail   {adc_board_early}
set own_constraints {adc_board_early {constraints/basys3.xdc constraints/adc_timing_early.xdc}}
