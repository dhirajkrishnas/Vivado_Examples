// A wide ripple_adder between two rows of registers. Vivado measures delay from
// register to register, so this is how to find out how fast the adder is.
module ripple_adder_timed #(
    parameter WIDTH = 32
) (
    input  wire             clk,
    input  wire [WIDTH-1:0] a,
    input  wire [WIDTH-1:0] b,
    output reg  [WIDTH:0]   sum
);
    reg  [WIDTH-1:0] a_reg, b_reg;
    wire [WIDTH:0]   result;

    ripple_adder #(.WIDTH(WIDTH)) u_adder (
        .a(a_reg), .b(b_reg), .carry_in(1'b0),
        .sum(result[WIDTH-1:0]), .carry_out(result[WIDTH])
    );

    always @(posedge clk) begin
        a_reg <= a;
        b_reg <= b;
        sum   <= result;
    end
endmodule
