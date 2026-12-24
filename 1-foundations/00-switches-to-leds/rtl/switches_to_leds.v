// The smallest useful FPGA design: sixteen wires, one from each switch to the
// LED above it.
module switches_to_leds (
    input  wire [15:0] sw,
    output wire [15:0] led
);
    assign led = sw;
endmodule
