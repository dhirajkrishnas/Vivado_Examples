set title        "DDR3 memory: 256 MB outside the chip"
set part         xc7a100tcsg324-1
set rtl          {@uart_tx.v rtl/ddr_tester.sv rtl/report_sender.sv rtl/ddr_board.sv}
set top          ddr_board
set constraints  {constraints/arty_a7.xdc}
set tests        {ddr_tester_tb}
set tb_files     {tb/memory_model.sv}
set bug          {bug/ddr_tester.sv}
set system       tcl/memory_controller.tcl
set system_files {ip/ddr3/ddr3.xci}
