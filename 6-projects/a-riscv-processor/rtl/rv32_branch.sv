// Is this branch taken?
module rv32_branch (
    input  logic [31:0] a, b,
    input  logic [2:0]  funct3,
    output logic        taken
);
    logic condition;
    always_comb begin
        case (funct3[2:1])
            2'b00:   condition = (a == b);
            2'b10:   condition = ($signed(a) < $signed(b));
            default: condition = (a < b);
        endcase
        taken = condition ^ funct3[0];              // the lowest bit turns the question round
    end
endmodule
