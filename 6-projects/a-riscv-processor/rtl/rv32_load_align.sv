// Picks the byte or half that the program asked for, and fills the rest of the
// register with zeros or with copies of the sign.
//
// A word must start at a multiple of 4 and a half at a multiple of 2. Address bits that
// break this rule are ignored, here and in rv32_store_align. Real processors report an
// error or do two accesses.
module rv32_load_align (
    input  logic [31:0] data,
    input  logic [1:0]  offset,
    input  logic [2:0]  funct3,                     // [2] is 1 for "unsigned"
    output logic [31:0] value
);
    logic [7:0]  b;
    logic [15:0] h;
    assign b = data[8*offset +: 8];
    assign h = offset[1] ? data[31:16] : data[15:0];
    always_comb begin
        case (funct3[1:0])
            2'd0:    value = {{24{b[7]  && !funct3[2]}}, b};
            2'd1:    value = {{16{h[15] && !funct3[2]}}, h};
            default: value = data;
        endcase
    end
endmodule
