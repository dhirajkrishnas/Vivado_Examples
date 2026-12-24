set title        "Zynq: an ARM processor and an FPGA in one chip"
set part         xc7z020clg400-1
set rtl          {@stream_register.sv ../../4-systems/22-axi4-stream/rtl/stream_edges.sv rtl/picture_filter.sv rtl/zynq_board.sv}
set top          zynq_board
set constraints  {constraints/pynq_z2.xdc}
set tests        {zynq_board_tb}
set bug          {bug/zynq_board.sv}
set system       tcl/block_design.tcl
set system_files {bd/system/system.bd}
set project_sim  1
