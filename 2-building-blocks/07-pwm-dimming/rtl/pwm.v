// Pulse-width modulation: the output is on for duty out of every 256 cycles.
// Switched this fast (390,000 times a second) an LED looks dimmed, not flickering.
module pwm (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] duty,      // 0 = always off, 255 = on for 255 of 256 cycles
    output reg        out
);
    reg [7:0] count;

    always @(posedge clk) begin
        if (rst) begin
            count <= 8'd0;
            out   <= 1'b0;
        end else begin
            count <= count + 8'd1;
            out   <= (count < duty);
        end
    end
endmodule
