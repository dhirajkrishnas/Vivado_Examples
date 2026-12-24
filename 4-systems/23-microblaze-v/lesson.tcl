set title        "MicroBlaze V: a processor, a block design and software"
set rtl          {@synchronizer.v @debouncer.v @axi_lite_slave.v ../21-axi4-lite-peripheral/rtl/axi_panel.v rtl/soc_board.v}
set top          soc_board
set constraints  {constraints/basys3.xdc}
set tests        {soc_board_tb}
set bug          {bug/soc_board.v}
set system       tcl/block_design.tcl
set system_files {bd/system/system.bd}
set project_sim  1
set program      {software/program.elf system microblaze_0}
