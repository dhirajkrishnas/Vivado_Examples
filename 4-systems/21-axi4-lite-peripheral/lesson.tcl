set title       "An AXI4-Lite peripheral, packaged as IP"
set rtl         {@synchronizer.v @debouncer.v @axi_lite_slave.v rtl/axi_panel.v}
set tests       {axi_panel_tb}
set bug         {bug/axi_lite_slave.v}
set measure     {axi_panel}
set measure_xdc {constraints/measure.xdc}
