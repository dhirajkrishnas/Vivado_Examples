// The same filter with a single multiplier that does all 32 products in turn. At
// 100 MHz it has 2000 cycles for every sample of sound and needs fewer than 40.
module fir_serial (
    input  logic               clk,
    input  logic               rst,
    input  logic signed [15:0] sample,
    input  logic               in_valid,
    output logic               in_ready,
    output logic signed [15:0] result,
    output logic               out_valid
);
    `include "fir_coefficients.svh"
    localparam int AW = $clog2(TAPS);

    logic signed [15:0] history [TAPS];        // a circle; "newest" points at the last sample
    logic [AW-1:0]      newest, k;
    logic               running, busy;
    logic signed [15:0] x0, c0, x, c;          // two registers: one near the memory, one in the DSP
    logic signed [31:0] product;
    logic signed [39:0] sum;
    logic [3:0]         working, last;         // follow each product through the pipeline
    logic [2:0]         first;

    initial for (int i = 0; i < TAPS; i++) history[i] = '0;

    assign in_ready = !busy;

    always_ff @(posedge clk) begin
        if (in_valid && in_ready) history[newest + 1'b1] <= sample;
        x0      <= history[newest - k];
        c0      <= COEFFICIENT[k];
        x       <= x0;
        c       <= c0;
        product <= x * c;
        first   <= {first[1:0], running && (k == '0)};
        if (working[2]) sum <= (first[2] ? 40'sd16384 : sum) + 40'(product);      // starts at one half, to round
    end

    always_ff @(posedge clk) begin
        out_valid <= 1'b0;
        if (rst) begin
            newest  <= '0;
            k       <= '0;
            running <= 1'b0;
            busy    <= 1'b0;
            working <= '0;
            last    <= '0;
        end else begin
            working <= {working[2:0], running};
            last    <= {last[2:0], running && (k == AW'(TAPS - 1))};
            if (in_valid && in_ready) begin
                newest  <= newest + 1'b1;
                k       <= '0;
                running <= 1'b1;
                busy    <= 1'b1;
            end else if (running) begin
                k <= k + 1'b1;
                if (k == AW'(TAPS - 1)) running <= 1'b0;
            end
            if (last[3]) busy <= 1'b0;
            out_valid <= last[3];
        end
    end

    round_saturate u_round (.clk, .en(last[3]), .sum, .result);
endmodule
