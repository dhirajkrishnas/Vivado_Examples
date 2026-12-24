// Two 8-bit numbers on the switches; hold buttons to choose the operation.
module calculator_board (
    input  wire [15:0] sw,      // sw[7:0] = a, sw[15:8] = b
    input  wire        btnL,    // operation bit 2
    input  wire        btnU,    // operation bit 1
    input  wire        btnR,    // operation bit 0
    output wire [15:0] led      // led[7:0] = result, led[15] = carry, led[14] = zero
);
    wire carry, zero;

    calculator_alu u_alu (
        .a(sw[7:0]), .b(sw[15:8]), .op({btnL, btnU, btnR}),
        .result(led[7:0]), .carry(carry), .zero(zero)
    );

    assign led[15:8] = {carry, zero, 6'b0};
endmodule
