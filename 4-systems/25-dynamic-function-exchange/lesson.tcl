set title       "Dynamic Function eXchange: new hardware while the old keeps running"
set rtl         {@synchronizer.v @tick_generator.v rtl/effect_wave.v rtl/dfx_board.v}
set top         dfx_board
set constraints {constraints/basys3.xdc}
set tests       {dfx_board_tb}
set bug         {bug/dfx_board.v}
