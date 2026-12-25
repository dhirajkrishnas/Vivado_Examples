// The LiteFury with one transceiver at 5 Gbit/s, driven by the IP block Aurora 8B10B.
//
//   led[0] the link is up    led[1] blinks while data flows    led[2] there was an error,
//                                                              at any time since the reset
//
// loopback = 010 sends the signal back to the receiver just before the pins of the chip.
module transceiver_board (
    input  logic       sys_clk_p, sys_clk_n,  // 200 MHz, from the card itself
    input  logic       ref_clk_p, ref_clk_n,  // 100 MHz, very clean, from the computer
    output logic       clkreq_n,              // 0: "please send me that clock"
    input  logic       rst_n,                 // from the computer
    output logic       tx_p, tx_n,
    input  logic       rx_p, rx_n,
    output logic [3:0] led_n                  // these LEDs light up at 0
);
    assign clkreq_n = 1'b0;

    // --- a slow clock to start everything up: 200 / 4 = 50 MHz ---
    logic clk_200, divided, clk_50;
    IBUFDS u_in (.I(sys_clk_p), .IB(sys_clk_n), .O(clk_200));
    BUFR #(.BUFR_DIVIDE("4")) u_divide (.I(clk_200), .CE(1'b1), .CLR(1'b0), .O(divided));
    BUFG u_global (.I(divided), .O(clk_50));

    logic [7:0] start = 8'hFF;                // the transceiver wants a long reset
    logic       hold;
    reset_release u_reset (.clk(clk_50), .async_rst(!rst_n), .rst(hold));
    always_ff @(posedge clk_50) start <= hold ? 8'hFF : (start != 0) ? start - 1'b1 : start;
    logic gt_reset, reset;
    always_ff @(posedge clk_50) begin
        gt_reset <= (start > 8'd128);
        reset    <= (start != 0);
    end

    // --- the link ---
    logic        clk, link_rst, up;
    logic [31:0] tx_data, rx_data, received, errors;
    logic        tx_valid, tx_ready, rx_valid;
    aurora u_aurora (
        .s_axi_tx_tdata(tx_data), .s_axi_tx_tvalid(tx_valid), .s_axi_tx_tready(tx_ready),
        .m_axi_rx_tdata(rx_data), .m_axi_rx_tvalid(rx_valid),
        .txp(tx_p), .txn(tx_n), .rxp(rx_p), .rxn(rx_n),
        .gt_refclk1_p(ref_clk_p), .gt_refclk1_n(ref_clk_n), .init_clk_in(clk_50),
        .reset, .gt_reset, .loopback(3'b010), .power_down(1'b0),
        // A port for changing its settings while it runs. Not used here.
        .drpclk_in(clk_50), .drpaddr_in(9'd0), .drpen_in(1'b0), .drpdi_in(16'd0), .drpwe_in(1'b0),
        .channel_up(up), .lane_up(), .hard_err(), .soft_err(),
        .user_clk_out(clk), .sys_reset_out(link_rst)
    );

    link_tester #(.WIDTH(32)) u_tester (
        .clk, .rst(link_rst || !up), .tx_data, .tx_valid, .tx_ready, .rx_data, .rx_valid, .received, .errors
    );

    // The tester starts again with every new link. This remembers an error until the reset.
    logic failed;
    always_ff @(posedge clk) begin
        if (link_rst)         failed <= 1'b0;
        else if (errors != 0) failed <= 1'b1;
    end

    always_ff @(posedge clk) led_n <= ~{1'b0, failed, received[26], up};
endmodule
