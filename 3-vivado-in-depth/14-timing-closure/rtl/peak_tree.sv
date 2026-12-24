// Second attempt: a knockout tournament. 16 values play 8 matches, the winners
// play 4, then 2, then the final. Just as many comparisons as the chain (15), but
// a value passes through only 4 of them instead of 15.
module peak_tree (
    input  logic              clk,
    input  logic              in_valid,
    input  logic [15:0][11:0] values,
    output logic              out_valid,
    output logic [11:0]       peak,
    output logic [3:0]        position
);
    // Entries 0 to 15 are the inputs. Match number m decides entry 16 + m.
    // Its players are entries 2m and 2m + 1; entry 30 is the winner of the final.
    logic [15:0][11:0] v;
    logic              v_valid;
    logic [30:0][11:0] value;
    logic [30:0][3:0]  where;

    for (genvar i = 0; i < 16; i++) begin : g_in
        assign value[i] = v[i];
        assign where[i] = 4'(i);
    end
    for (genvar m = 0; m < 15; m++) begin : g_match
        wire second_wins = value[2*m+1] > value[2*m];
        assign value[16+m] = second_wins ? value[2*m+1] : value[2*m];
        assign where[16+m] = second_wins ? where[2*m+1] : where[2*m];
    end

    always_ff @(posedge clk) begin
        v         <= values;
        v_valid   <= in_valid;
        peak      <= value[30];
        position  <= where[30];
        out_valid <= v_valid;
    end
endmodule
