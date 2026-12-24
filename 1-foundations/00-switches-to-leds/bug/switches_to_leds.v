// PLANTED BUG. The tests must fail with this file.
module switches_to_leds (
    input  wire [15:0] sw,
    output wire [15:0] led
);
    assign led = {sw[15:8], sw[6], sw[6:0]};
endmodule
