set title       "PWM: a wave of light across the LEDs"
set rtl         {@synchronizer.v @tick_generator.v rtl/pwm.v rtl/light_wave.v}
set top         light_wave
set constraints {constraints/basys3.xdc}
set tests       {pwm_tb light_wave_tb}
set bug         {bug/pwm.v}
