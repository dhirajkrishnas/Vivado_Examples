// The block design on the board. Inside "system" are the processor, its memory, a
// serial port and the peripheral of lesson 21.
module soc_board (
    input  wire        clk,
    input  wire        btnC,                  // reset
    input  wire        btnU,                  // the button that the software sees
    input  wire [15:0] sw,
    output wire [15:0] led,
    input  wire        RsRx,
    output wire        RsTx
);
    system u_system (
        .clk(clk),
        .resetn(!btnC),                       // AXI resets are active low, the button is active high
        .switches(sw), .button(btnU), .leds(led),
        .uart_rxd(RsRx), .uart_txd(RsTx)
    );
endmodule
