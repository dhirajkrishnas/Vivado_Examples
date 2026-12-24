// The heart of ChaCha20: four additions, four XORs and four rotations. Rotating by
// a fixed amount costs nothing in hardware; it is only a different way to connect wires.
module chacha_quarter_round (
    input  logic [31:0] a, b, c, d,
    output logic [31:0] a_out, b_out, c_out, d_out
);
    logic [31:0] a1, b1, c1, d1, x1, x2, x3, x4;

    assign a1 = a + b;       assign x1 = d ^ a1;     assign d1 = {x1[15:0], x1[31:16]};    // rotate by 16
    assign c1 = c + d1;      assign x2 = b ^ c1;     assign b1 = {x2[19:0], x2[31:20]};    // by 12
    assign a_out = a1 + b1;  assign x3 = d1 ^ a_out; assign d_out = {x3[23:0], x3[31:24]}; // by 8
    assign c_out = c1 + d_out; assign x4 = b1 ^ c_out; assign b_out = {x4[24:0], x4[31:25]}; // by 7
endmodule
