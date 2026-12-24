// HOW NOT TO DO IT. A counter that belongs to one clock is read directly with
// another. Simulation looks fine. In a chip the bits do not arrive together, so
// now and then the value read was never in the counter at all.
module crossing_naive (
    input  wire       wr_clk,
    input  wire       rd_clk,
    input  wire       rst,
    output reg  [7:0] seen
);
    reg [7:0] count;

    always @(posedge wr_clk) begin
        if (rst) count <= 8'd0;
        else     count <= count + 8'd1;
    end

    always @(posedge rd_clk) seen <= count;
endmodule
