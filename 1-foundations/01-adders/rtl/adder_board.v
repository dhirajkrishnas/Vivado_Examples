// Adds two 8-bit numbers set on the switches, with both adders at once.
module adder_board (
    input  wire [15:0] sw,      // sw[7:0] is one number, sw[15:8] the other
    output wire [15:0] led      // led[8:0] the sum, led[15] on if the adders disagree
);
    wire [8:0] from_gates, from_plus;

    ripple_adder #(.WIDTH(8)) u_gates (
        .a(sw[7:0]), .b(sw[15:8]), .carry_in(1'b0),
        .sum(from_gates[7:0]), .carry_out(from_gates[8])
    );
    plus_adder #(.WIDTH(8)) u_plus (
        .a(sw[7:0]), .b(sw[15:8]), .carry_in(1'b0),
        .sum(from_plus[7:0]), .carry_out(from_plus[8])
    );

    assign led = {from_gates != from_plus, 6'b0, from_gates};
endmodule
