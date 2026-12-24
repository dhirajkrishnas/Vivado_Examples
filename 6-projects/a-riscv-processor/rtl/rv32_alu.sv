// The arithmetic of RV32I. op is {funct7[5], funct3} straight from the instruction.
module rv32_alu (
    input  logic [31:0] a, b,
    input  logic [3:0]  op,
    output logic [31:0] result
);
    always_comb begin
        case (op[2:0])
            3'b000:  result = op[3] ? a - b : a + b;
            3'b001:  result = a << b[4:0];
            3'b010:  result = {31'd0, $signed(a) < $signed(b)};
            3'b011:  result = {31'd0, a < b};
            3'b100:  result = a ^ b;
            3'b101:  result = op[3] ? $unsigned($signed(a) >>> b[4:0]) : a >> b[4:0];
            3'b110:  result = a | b;
            default: result = a & b;
        endcase
    end
endmodule
