// The same adder, described by what it does. Vivado recognises the + and uses
// the fast carry chain (CARRY4) that is built into every slice.
module plus_adder #(
    parameter WIDTH = 8
) (
    input  wire [WIDTH-1:0] a,
    input  wire [WIDTH-1:0] b,
    input  wire             carry_in,
    output wire [WIDTH-1:0] sum,
    output wire             carry_out
);
    assign {carry_out, sum} = a + b + carry_in;
endmodule
