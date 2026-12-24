set title       "UART: talking to a computer"
set rtl         {@synchronizer.v @uart_tx.v @uart_rx.v rtl/uart_echo.v}
set top         uart_echo
set constraints {constraints/basys3.xdc}
set tests       {uart_tx_tb uart_rx_tb uart_echo_tb}
set bug         {bug/uart_rx.v}
set bug_test    uart_rx_tb
