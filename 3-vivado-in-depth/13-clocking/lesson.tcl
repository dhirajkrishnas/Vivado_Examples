set title       "Clocking: making exactly 40 MHz for a bigger picture"
set rtl         {@synchronizer.v rtl/pixel_clock.v @reset_release.v rtl/svga_timing.v rtl/screen_board.v}
set top         screen_board
set constraints {constraints/basys3.xdc}
set tests       {reset_release_tb svga_timing_tb pixel_clock_tb}
set xsim_only   {pixel_clock_tb}
set primitives  1
set bug         {bug/reset_release.v}
