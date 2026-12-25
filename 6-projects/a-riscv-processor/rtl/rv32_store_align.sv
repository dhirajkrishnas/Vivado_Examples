// Memory is 32 bits wide, but programs also write single bytes and halves. This
// copies the value to every place it could go and says which bytes to write.
// As for loads, a word must start at a multiple of 4 and a half at a multiple of 2.
module rv32_store_align (
    input  logic [31:0] value,
    input  logic [1:0]  offset,                     // the two lowest address bits
    input  logic [1:0]  size,                       // 0 byte, 1 half, 2 word
    output logic [31:0] data,
    output logic [3:0]  strobe
);
    always_comb begin
        case (size)
            2'd0:    begin data = {4{value[7:0]}};  strobe = 4'b0001 << offset; end
            2'd1:    begin data = {2{value[15:0]}}; strobe = offset[1] ? 4'b1100 : 4'b0011; end
            default: begin data = value;            strobe = 4'b1111; end
        endcase
    end
endmodule
