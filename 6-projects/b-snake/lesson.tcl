set title       "Snake on your own computer"
set rtl         {@synchronizer.v @uart_tx.v @vga_timing.v
                 ../a-riscv-processor/rtl/rv32_decode.sv ../a-riscv-processor/rtl/rv32_alu.sv ../a-riscv-processor/rtl/rv32_branch.sv ../a-riscv-processor/rtl/rv32_store_align.sv ../a-riscv-processor/rtl/rv32_load_align.sv
                 ../a-riscv-processor/rtl/rv32_pipeline.sv ../a-riscv-processor/rtl/program_memory.sv
                 rtl/screen_memory.sv rtl/game_computer.sv}
set top         game_computer
set constraints {constraints/basys3.xdc}
set tests       {game_computer_tb game_buttons_tb game_picture_tb}
set xsim_only   {game_picture_tb}
set bug         {bug/screen_memory.sv}
set data        {software/program.mem}
