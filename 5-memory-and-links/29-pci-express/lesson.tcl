set title        "PCI Express: a card inside the computer"
set part         xc7a100tfgg484-2L
set rtl          {rtl/pcie_target.sv rtl/pcie_board.sv}
set top          pcie_board
set constraints  {constraints/litefury.xdc}
set tests        {pcie_target_tb}
set bug          {bug/pcie_target.sv}
set system       tcl/pcie_block.tcl
set system_files {ip/pcie/pcie.xci}
set allow        {
    CDC-13 "Inside AMD's block: the select input of the clock buffer that switches between 125 and 250 MHz. That buffer is made for a late select signal."
}
