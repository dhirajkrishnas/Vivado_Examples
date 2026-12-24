set title       "Switches to LEDs: the whole Vivado flow once"
set rtl         {rtl/switches_to_leds.v}
set top         switches_to_leds
set constraints {constraints/basys3.xdc}
set tests       {switches_to_leds_tb}
set bug         {bug/switches_to_leds.v}
