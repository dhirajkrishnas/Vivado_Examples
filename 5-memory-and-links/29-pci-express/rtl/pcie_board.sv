// The LiteFury as a PCI Express card: the IP block brings the packets, pcie_target answers.
module pcie_board (
    input  logic       ref_clk_p, ref_clk_n,  // 100 MHz, from the computer
    input  logic       rst_n,                 // from the computer
    output logic       clkreq_n,              // 0: "please send me that clock"
    output logic       tx_p, tx_n,
    input  logic       rx_p, rx_n,
    output logic [3:0] led_n                  // these LEDs light up at 0
);
    assign clkreq_n = 1'b0;

    logic ref_clk, rst_n_in;
    IBUFDS_GTE2 u_ref   (.I(ref_clk_p), .IB(ref_clk_n), .CEB(1'b0), .O(ref_clk), .ODIV2());
    IBUF        u_reset (.I(rst_n), .O(rst_n_in));

    logic        clk, rst;                    // 62.5 MHz, made by the IP block
    logic [63:0] rx_data, tx_data;
    logic [7:0]  tx_keep, bus;
    logic [4:0]  device;
    logic [2:0]  func;
    logic        rx_valid, rx_last, rx_ready, tx_valid, tx_last, tx_ready;
    logic [3:0]  leds;

    pcie u_pcie (
        .sys_clk(ref_clk), .sys_rst_n(rst_n_in),
        .pci_exp_txp(tx_p), .pci_exp_txn(tx_n), .pci_exp_rxp(rx_p), .pci_exp_rxn(rx_n),
        .user_clk_out(clk), .user_reset_out(rst), .user_lnk_up(), .user_app_rdy(),

        .m_axis_rx_tdata(rx_data), .m_axis_rx_tkeep(), .m_axis_rx_tlast(rx_last),
        .m_axis_rx_tvalid(rx_valid), .m_axis_rx_tready(rx_ready), .m_axis_rx_tuser(),
        .s_axis_tx_tdata(tx_data), .s_axis_tx_tkeep(tx_keep), .s_axis_tx_tlast(tx_last),
        .s_axis_tx_tvalid(tx_valid), .s_axis_tx_tready(tx_ready), .s_axis_tx_tuser(4'b0000),

        // The address of this card. The computer decides it at start-up.
        .cfg_bus_number(bus), .cfg_device_number(device), .cfg_function_number(func),

        // This card never interrupts the computer, and never changes the settings of the block.
        .cfg_interrupt(1'b0), .cfg_interrupt_assert(1'b0), .cfg_interrupt_di(8'd0),
        .cfg_interrupt_stat(1'b0), .cfg_pciecap_interrupt_msgnum(5'd0),
        .pcie_drp_clk(clk), .pcie_drp_en(1'b0), .pcie_drp_we(1'b0), .pcie_drp_addr(9'd0), .pcie_drp_di(16'd0)
    );

    pcie_target u_target (
        .clk, .rst, .my_id({bus, device, func}),
        .rx_data, .rx_valid, .rx_last, .rx_ready,
        .tx_data, .tx_keep, .tx_valid, .tx_last, .tx_ready, .leds
    );

    always_ff @(posedge clk) led_n <= ~leds;
endmodule
