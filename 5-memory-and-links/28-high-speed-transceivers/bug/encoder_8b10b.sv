// PLANTED BUG. The tests must fail with this file.
// One byte, or a comma, per "enable". The code word comes one cycle later.
module encoder_8b10b import code_8b10b_pkg::*; (
    input  logic       clk,
    input  logic       rst,
    input  logic       enable,
    input  logic [7:0] data,
    input  logic       comma,                 // send a comma in place of data
    output logic [9:0] code                   // bit 9 goes out first
);
    logic       more, between;                // more ones than zeros so far?
    logic [5:0] first;
    logic [3:0] second;
    always_comb begin
        first   = encode6(data[4:0], more);
        between = even6(first) ? more : !more;
        second  = encode4(data[7:5], data[4:0], between);
    end
    always_ff @(posedge clk) begin
        if (rst) more <= 1'b0;
        else if (enable) begin
            code <= comma ? (more ? ~COMMA : COMMA) : {first, second};
            more <= 1'b0;
        end
    end
endmodule
