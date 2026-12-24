set title       "Buttons: metastability, bouncing and edges"
set rtl         {@synchronizer.v @debouncer.v rtl/press_counter.v}
set top         press_counter
set constraints {constraints/basys3.xdc}
set tests       {debouncer_tb press_counter_tb}
set bug         {bug/debouncer.v}
