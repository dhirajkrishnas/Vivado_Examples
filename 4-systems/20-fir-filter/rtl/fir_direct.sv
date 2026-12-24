// The filter as the formula says: keep the last 32 samples, multiply each by its
// coefficient, and add up all the products at once.
module fir_direct (
    input  logic               clk,
    input  logic               rst,
    input  logic signed [15:0] sample,
    input  logic               in_valid,
    output logic               in_ready,
    output logic signed [15:0] result,
    output logic               out_valid
);
    `include "fir_coefficients.svh"

    logic signed [15:0] history [TAPS];
    logic signed [31:0] product [TAPS];
    logic signed [39:0] sum, total;
    logic [3:0]         valid;

    assign in_ready = 1'b1;
    initial for (int k = 0; k < TAPS; k++) history[k] = '0;      // silence at the start

    always_ff @(posedge clk) begin
        if (in_valid) begin
            history[0] <= sample;
            for (int k = 1; k < TAPS; k++) history[k] <= history[k-1];
        end
        for (int k = 0; k < TAPS; k++) product[k] <= history[k] * COEFFICIENT[k];
        total <= sum;                          // 32 numbers added in one clock cycle
        valid <= rst ? '0 : {valid[2:0], in_valid};
    end

    always_comb begin
        sum = 40'sd16384;                      // one half, to round (see round_saturate)
        for (int k = 0; k < TAPS; k++) sum += 40'(product[k]);
    end

    round_saturate u_round (.clk, .en(1'b1), .sum(total), .result);
    assign out_valid = valid[3];
endmodule
