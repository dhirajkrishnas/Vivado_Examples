set title        "High-speed transceivers: gigabits over two wires"
set part         xc7a100tfgg484-2L
set rtl          {@reset_release.v rtl/code_8b10b_pkg.sv rtl/encoder_8b10b.sv rtl/decoder_8b10b.sv rtl/slow_link.sv rtl/link_tester.sv rtl/transceiver_board.sv}
set top          transceiver_board
set constraints  {constraints/litefury.xdc}
set tests        {slow_link_tb}
set bug          {bug/encoder_8b10b.sv}
set measure      {slow_link}
set measure_xdc  {constraints/measure.xdc}
set system       tcl/transceiver.tcl
set system_files {ip/aurora/aurora.xci}
