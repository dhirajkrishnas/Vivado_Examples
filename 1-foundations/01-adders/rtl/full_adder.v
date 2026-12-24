// Adds three single bits. The largest answer is 3, so it needs two output bits.
// Written with gate primitives to show the circuit itself.
module full_adder (
    input  wire a,
    input  wire b,
    input  wire carry_in,
    output wire sum,
    output wire carry_out
);
    wire a_xor_b, both, passed_on;

    xor (a_xor_b,   a, b);
    xor (sum,       a_xor_b, carry_in);     // 1 when an odd number of inputs are 1
    and (both,      a, b);                  // a and b make a carry on their own
    and (passed_on, a_xor_b, carry_in);     // or one of them passes the carry on
    or  (carry_out, both, passed_on);
endmodule
