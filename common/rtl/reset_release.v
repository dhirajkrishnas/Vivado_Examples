// A reset that starts at once but ends in step with the clock.
//
// Starting must not wait for a clock edge, because the clock may not be running
// yet. Ending must happen well away from a clock edge; otherwise some registers
// would leave reset one cycle before others.
module reset_release (
    input  wire clk,
    input  wire async_rst,
    output wire rst
);
    (* ASYNC_REG = "TRUE" *) reg [2:0] held = 3'b111;

    always @(posedge clk or posedge async_rst) begin
        if (async_rst) held <= 3'b111;
        else           held <= {held[1:0], 1'b0};
    end

    assign rst = held[2];
endmodule
