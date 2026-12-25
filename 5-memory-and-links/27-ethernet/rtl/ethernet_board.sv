// The Arty A7-100T answers pings. Its Ethernet chip needs a 25 MHz clock and a clean
// reset from us; everything else comes from the chip. The LEDs count the answers.
module ethernet_board #(
    parameter int RESET_CYCLES = 1_000_000    // 10 ms
) (
    input  logic       clk,                   // 100 MHz
    input  logic       ck_rst,                // 0 while pressed
    output logic [3:0] led,
    output logic       eth_ref_clk, eth_rstn,
    input  logic       eth_rx_clk, eth_rx_dv, eth_rxerr,
    input  logic [3:0] eth_rxd,
    input  logic       eth_col,               // only here for its pull-up, see below
    input  logic       eth_tx_clk,
    output logic       eth_tx_en,
    output logic [3:0] eth_txd
);
    logic rst;
    reset_release u_reset (.clk, .async_rst(!ck_rst), .rst);

    // Lesson 03 said: never divide a clock with a register. That holds for clocks *inside*
    // the chip. This one only leaves through a pin.
    logic half = 1'b0, ref_clk = 1'b0;
    assign eth_ref_clk = ref_clk;
    always_ff @(posedge clk) begin
        half <= !half;
        if (half) ref_clk <= !ref_clk;
    end

    logic [$clog2(RESET_CYCLES)-1:0] count;
    always_ff @(posedge clk) begin
        if (rst) begin
            count    <= '0;
            eth_rstn <= 1'b0;
        end else if (count != $bits(count)'(RESET_CYCLES - 1)) count <= count + 1'b1;
        else eth_rstn <= 1'b1;
    end

    // While eth_rstn is 0, the Ethernet chip reads its pin COL as the lowest bit of its own
    // address. With address 0 it switches the bus to us off. Inside the chip a weak resistor
    // pulls COL to 1, but Vivado gives every unused pin a weak pull-down, and nobody
    // promises which one wins. So COL is a used pin with a pull-up (see the constraints).
    // Nothing reads it, and DONT_TOUCH keeps Vivado from removing it for that reason.
    (* DONT_TOUCH = "TRUE" *) IBUF u_col (.I(eth_col), .O());

    logic answered_ping;
    ethernet_core u_core (
        .async_rst(!eth_rstn), .rx_clk(eth_rx_clk), .rxd(eth_rxd), .rx_dv(eth_rx_dv), .rx_er(eth_rxerr),
        .tx_clk(eth_tx_clk), .txd(eth_txd), .tx_en(eth_tx_en), .answered_ping
    );

    always_ff @(posedge eth_tx_clk or negedge eth_rstn) begin
        if (!eth_rstn)          led <= '0;
        else if (answered_ping) led <= led + 1'b1;
    end
endmodule
