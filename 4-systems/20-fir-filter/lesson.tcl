set title       "FIR filter: sound through DSP blocks"
set rtl         {rtl/round_saturate.sv rtl/fir_direct.sv rtl/fir_systolic.sv rtl/fir_serial.sv}
set tests       {fir_tb}
set bug         {bug/fir_systolic.sv}
set measure     {fir_direct fir_systolic fir_serial}
set demo_fail   {fir_direct}
set measure_xdc {constraints/measure.xdc}
