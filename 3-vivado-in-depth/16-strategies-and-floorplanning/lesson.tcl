set title       "Strategies and floorplanning: one design, five builds"
set rtl         {rtl/chacha_quarter_round.sv rtl/chacha_block.sv}
set tests       {chacha_block_tb}
set bug         {bug/chacha_block.sv}
set measure     {chacha_block small fast explore corner}
set measure_xdc {constraints/measure.xdc}
# Asked for more than any of them can reach, so that Vivado tries as hard as it can.
set demo_fail   {chacha_block small fast explore corner}
# The same top, built in different ways.
set variants {
    small   {top chacha_block synth Flow_AreaOptimized_high}
    fast    {top chacha_block synth Flow_PerfOptimized_high}
    explore {top chacha_block impl  Performance_Explore}
    corner  {top chacha_block}
}
set own_constraints {corner {constraints/measure.xdc constraints/floorplan.xdc}}
