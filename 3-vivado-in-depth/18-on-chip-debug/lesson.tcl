set title       "On-chip debug: build a logic analyser, then use Vivado's"
set rtl         {@synchronizer.v @tick_generator.v @debouncer.v @uart_tx.v rtl/logic_analyser.sv rtl/capture_printer.sv rtl/capture_board.sv}
set top         {capture_board capture_board_ila}
set constraints {constraints/basys3.xdc}
set own_constraints {capture_board_ila {constraints/basys3.xdc constraints/debug_ila.xdc}}
set variants    {capture_board_ila {top capture_board}}
set tests       {logic_analyser_tb capture_board_tb}
set bug         {bug/logic_analyser.sv}
