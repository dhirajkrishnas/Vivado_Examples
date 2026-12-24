// Pulses tick high for one clock cycle in every PERIOD cycles.
//
// This is how to do slow things in an FPGA: keep one fast clock everywhere and
// use tick as a clock enable. Do not divide the clock itself; lesson 03 shows why.
module tick_generator #(
    parameter PERIOD = 100_000   // 1 ms at 100 MHz. Must be at least 2.
) (
    input  wire clk,
    input  wire rst,
    output reg  tick
);
    localparam WIDTH = $clog2(PERIOD);
    localparam [WIDTH-1:0] LAST = PERIOD - 1;

    reg [WIDTH-1:0] count;

    always @(posedge clk) begin
        if (rst) begin
            count <= {WIDTH{1'b0}};
            tick  <= 1'b0;
        end else begin
            tick  <= (count == LAST);
            count <= (count == LAST) ? {WIDTH{1'b0}} : count + 1'b1;
        end
    end
endmodule
