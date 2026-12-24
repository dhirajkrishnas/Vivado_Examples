// A 32-bit ripple_adder between two rows of registers. Vivado measures delay from
// register to register, so this is how to find out how fast the adder is.
module ripple_adder_timed (
    input  wire        clk,
    input  wire [31:0] a,
    input  wire [31:0] b,
    output reg  [32:0] sum
);
    reg  [31:0] a_reg, b_reg;
    wire [32:0] result;

    ripple_adder #(.WIDTH(32)) u_adder (
        .a(a_reg), .b(b_reg), .carry_in(1'b0),
        .sum(result[31:0]), .carry_out(result[32])
    );

    always @(posedge clk) begin
        a_reg <= a;
        b_reg <= b;
        sum   <= result;
    end
endmodule
