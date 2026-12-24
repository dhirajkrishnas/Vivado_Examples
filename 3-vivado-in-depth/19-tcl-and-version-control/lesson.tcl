set title       "Tcl and version control: which code is in this chip?"
set rtl         {@synchronizer.v @tick_generator.v @hex_to_seven_segment.v @seven_segment_driver.v rtl/version_board.v}
set top         version_board
set constraints {constraints/basys3.xdc}
set tests       {version_board_tb}
set bug         {bug/version_board.v}
