// Only the shape of the hole: the name and the ports that every effect must have.
// Vivado leaves the place empty (a "black box") until a real effect is put in.
(* black_box *)
module effect (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output wire [11:0] light
);
endmodule
