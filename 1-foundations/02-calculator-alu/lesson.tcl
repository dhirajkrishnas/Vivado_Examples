set title       "Calculator ALU: choosing between operations"
set rtl         {rtl/calculator_alu.v rtl/calculator_board.v}
set top         calculator_board
set constraints {constraints/basys3.xdc}
set tests       {calculator_alu_tb}
set bug         {bug/calculator_alu.v}
