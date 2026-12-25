set title       "Ethernet: an FPGA that answers a ping"
set part        xc7a100tcsg324-1
set rtl         {rtl/crc32_pkg.sv @pointer_sync.sv @async_fifo.sv @reset_release.v rtl/mii_receiver.sv rtl/mii_transmitter.sv rtl/ping_answerer.sv rtl/ethernet_core.sv rtl/ethernet_board.sv}
set top         ethernet_board
set constraints {constraints/arty_a7.xdc}
set tests       {ethernet_core_tb}
set bug         {bug/ping_answerer.sv}
set primitives  1
