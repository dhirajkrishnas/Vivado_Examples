// Scales a sum of products (32768 = 1.0) back to 16 bits, and stops at the largest value
// instead of wrapping round to a negative number.
//
// To round to the nearest value, one half (HALF, 16384) must be added first. The filters
// do that for free: their sums do not start at 0 but at one half.
module round_saturate (
    input  logic                clk,
    input  logic                en,
    input  logic signed [39:0]  sum,
    output logic signed [15:0]  result
);
    // It fits into 16 bits if everything above them is a copy of the sign.
    wire fits = (sum[39:30] == '0) || (sum[39:30] == '1);

    always_ff @(posedge clk) if (en) begin
        if (fits)         result <= sum[30:15];
        else if (sum[39]) result <= 16'sh8000;
        else              result <= 16'sh7FFF;
    end
endmodule
