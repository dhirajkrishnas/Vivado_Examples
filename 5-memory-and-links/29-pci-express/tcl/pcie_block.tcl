# Creates the PCI Express block: one lane, 5 GT/s, 64 bits per clock cycle at 62.5 MHz, 4 KB of addresses.
if {![info exists lesson]} { set lesson [file dirname [file dirname [file normalize [info script]]]] }

create_ip -vlnv xilinx.com:ip:pcie_7x -module_name pcie -dir $lesson/ip
set_property -dict {
    CONFIG.mode_selection        Advanced
    CONFIG.en_ext_clk            false
    CONFIG.shared_logic_in_core  false
    CONFIG.Maximum_Link_Width    X1
    CONFIG.Link_Speed            5.0_GT/s
    CONFIG.Trgt_Link_Speed       4'h2
    CONFIG.Interface_Width       64_bit
    CONFIG.User_Clk_Freq         62.5
    CONFIG.PCIe_Blk_Locn         X0Y0
    CONFIG.Bar0_Scale            Kilobytes
    CONFIG.Bar0_Size             4
} [get_ips pcie]
# Ports that this lesson does not need
set_property -dict {
    CONFIG.cfg_mgmt_if           false
    CONFIG.pl_interface          false
    CONFIG.cfg_ctl_if            false
    CONFIG.rcv_msg_if            false
    CONFIG.cfg_fc_if             false
    CONFIG.err_reporting_if      false
} [get_ips pcie]
