set title       "VGA: drawing a picture, one pixel at a time"
set rtl         {@synchronizer.v @tick_generator.v @vga_timing.v rtl/vga_patterns.v rtl/vga_board.v}
set top         vga_board
set constraints {constraints/basys3.xdc}
set tests       {vga_timing_tb vga_board_tb}
set bug         {bug/vga_timing.v}
