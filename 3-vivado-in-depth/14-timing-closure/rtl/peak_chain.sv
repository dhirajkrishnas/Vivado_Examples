// Finds the largest of 16 values and says where it is. If two are equal, the
// lower position wins.
//
// First attempt: write it like software. "Look at each one; keep the best."
// The loop becomes 15 comparisons in a row, all within one clock cycle.
module peak_chain (
    input  logic              clk,
    input  logic              in_valid,
    input  logic [15:0][11:0] values,
    output logic              out_valid,
    output logic [11:0]       peak,
    output logic [3:0]        position
);
    logic [15:0][11:0] v;
    logic              v_valid;
    logic [11:0]       best;
    logic [3:0]        best_position;

    always_comb begin
        best          = v[0];
        best_position = 4'd0;
        for (int i = 1; i < 16; i++) begin
            if (v[i] > best) begin
                best          = v[i];
                best_position = 4'(i);
            end
        end
    end

    always_ff @(posedge clk) begin
        v         <= values;                     // register the inputs ...
        v_valid   <= in_valid;
        peak      <= best;                       // ... and the result
        position  <= best_position;
        out_valid <= v_valid;
    end
endmodule
