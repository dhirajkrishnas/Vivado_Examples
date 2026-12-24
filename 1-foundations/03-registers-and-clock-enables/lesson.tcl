set title       "Registers and clock enables: an LED chaser"
set rtl         {@synchronizer.v @tick_generator.v rtl/led_chaser.v rtl/chaser_board.v rtl/chaser_divided_clock.v}
set top         chaser_board
set constraints {constraints/basys3.xdc}
set tests       {tick_generator_tb led_chaser_tb chaser_board_tb}
set bug         {bug/led_chaser.v}
set bug_test    led_chaser_tb
set demo_fail   {chaser_divided_clock}
