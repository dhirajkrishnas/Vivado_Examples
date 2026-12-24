// PLANTED BUG. The tests must fail with this file.
module reset_release (
    input  wire clk,
    input  wire async_rst,
    output wire rst
);
    (* ASYNC_REG = "TRUE" *) reg [2:0] held = 3'b111;

    always @(posedge clk) begin
        if (async_rst) held <= 3'b111;
        else           held <= {held[1:0], 1'b0};
    end

    assign rst = held[2];
endmodule
