set title       "Stopwatch: four digits on seven wires"
set rtl         {@synchronizer.v @tick_generator.v @debouncer.v @hex_to_seven_segment.v @seven_segment_driver.v rtl/bcd_counter.v rtl/stopwatch.v}
set top         stopwatch
set constraints {constraints/basys3.xdc}
set tests       {bcd_counter_tb stopwatch_tb}
set bug         {bug/bcd_counter.v}
