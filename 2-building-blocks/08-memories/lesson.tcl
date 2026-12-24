set title       "Memories: registers, LUT RAM, block RAM and ROM"
set rtl         {@synchronizer.v @tick_generator.v @seven_segment_driver.v rtl/ram_registers.v rtl/ram_lut.v rtl/ram_block.v rtl/scrolling_message.v}
set top         scrolling_message
set constraints {constraints/basys3.xdc}
set tests       {rams_tb scrolling_message_tb}
set data        {data/message.mem data/font.mem}
set bug         {bug/ram_block.v}
set measure     {ram_registers ram_lut ram_block}
set measure_xdc {constraints/measure.xdc}
