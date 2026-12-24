// The way back. "bad" means that this is no code word at all: there was an error on the
// line. (Not every error is noticed. Some turn one valid word into another.)
module decoder_8b10b import code_8b10b_pkg::*; (
    input  logic [9:0] code,
    output logic [7:0] data,
    output logic       comma,
    output logic       bad
);
    logic found6, found4;
    always_comb begin
        data   = 8'h00;
        found6 = 1'b0;
        found4 = 1'b0;
        for (int i = 0; i < 32; i++)
            if (code[9:4] == encode6(5'(i), 1'b0) || code[9:4] == encode6(5'(i), 1'b1)) begin
                data[4:0] = 5'(i);
                found6    = 1'b1;
            end
        for (int i = 0; i < 8; i++)
            if (code[3:0] == encode4(3'(i), 5'd0, 1'b0) || code[3:0] == encode4(3'(i), 5'd0, 1'b1)) begin
                data[7:5] = 3'(i);
                found4    = 1'b1;
            end
        if (code[3:0] == 4'b0111 || code[3:0] == 4'b1000) begin     // the other form of 7
            data[7:5] = 3'd7;
            found4    = 1'b1;
        end
        comma = (code == COMMA || code == ~COMMA);
        bad   = !comma && !(found6 && found4);
    end
endmodule
