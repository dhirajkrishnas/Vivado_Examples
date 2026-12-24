// The same filter as a chain of identical cells. Each cell multiplies, adds its
// product to the sum from its neighbour, and passes both on:
//
//   sample ──> [2 registers] ──> [2 registers] ──> ...
//                   | x c0            | x c1
//      1/2 ──────> (+) ──[register]─>(+) ──[register]─> ...
//
// The samples move at half the speed of the sums. That difference puts every
// product into the right sum. One cell is exactly one DSP48 block, and the wires
// between neighbours are special fast ones, so 32 additions cost no speed at all.
module fir_systolic (
    input  logic               clk,
    input  logic               rst,
    input  logic signed [15:0] sample,
    input  logic               in_valid,
    output logic               in_ready,
    output logic signed [15:0] result,
    output logic               out_valid
);
    `include "fir_coefficients.svh"
    localparam int STEPS = TAPS + 3;           // samples between an input and its output

    logic signed [15:0] x1 [TAPS], x2 [TAPS];
    logic signed [31:0] product [TAPS];
    logic signed [39:0] sum [TAPS];
    logic [STEPS-1:0]   valid;

    assign in_ready = 1'b1;
    initial for (int k = 0; k < TAPS; k++) begin       // silence at the start
        x1[k] = '0; x2[k] = '0; product[k] = '0; sum[k] = '0;
    end

    // Nothing moves without a new sample, so the last answers only come out when
    // more samples go in.
    always_ff @(posedge clk) if (in_valid) begin
        for (int k = 0; k < TAPS; k++) begin
            x1[k]      <= (k == 0) ? sample : x2[k-1];
            x2[k]      <= x1[k];
            product[k] <= x2[k] * COEFFICIENT[k];
            sum[k]     <= ((k == 0) ? 40'sd16384 : sum[k-1]) + 40'(product[k]);
        end
    end

    always_ff @(posedge clk) begin
        out_valid <= !rst && in_valid && valid[STEPS-1];
        if (rst)           valid <= '0;
        else if (in_valid) valid <= {valid[STEPS-2:0], 1'b1};
    end

    round_saturate u_round (.clk, .en(in_valid), .sum(sum[TAPS-1]), .result);
endmodule
