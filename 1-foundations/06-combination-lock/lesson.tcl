set title       "Combination lock: finite state machines"
set rtl         {@synchronizer.v @tick_generator.v @debouncer.v @seven_segment_driver.v rtl/lock_fsm.v rtl/lock_board.v}
set top         lock_board
set constraints {constraints/basys3.xdc}
set tests       {lock_fsm_tb lock_board_tb}
set bug         {bug/lock_fsm.v}
