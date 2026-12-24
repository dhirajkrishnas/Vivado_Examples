// WIDTH full adders in a row. Each one waits for the carry of the one before,
// so the delay grows with WIDTH.
module ripple_adder #(
    parameter WIDTH = 8
) (
    input  wire [WIDTH-1:0] a,
    input  wire [WIDTH-1:0] b,
    input  wire             carry_in,
    output wire [WIDTH-1:0] sum,
    output wire             carry_out
);
    wire [WIDTH:0] carry;       // carry[i] goes into bit i
    assign carry[0]  = carry_in;
    assign carry_out = carry[WIDTH];

    genvar i;
    generate
        for (i = 0; i < WIDTH; i = i + 1) begin : stage
            full_adder u_adder (
                .a         (a[i]),
                .b         (b[i]),
                .carry_in  (carry[i]),
                .sum       (sum[i]),
                .carry_out (carry[i+1])
            );
        end
    endgenerate
endmodule
