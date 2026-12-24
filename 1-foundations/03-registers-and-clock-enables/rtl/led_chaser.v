// One lit LED that runs left, bounces, runs right, and bounces again.
// It moves only in cycles where step is 1; otherwise it holds still.
module led_chaser (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output reg  [15:0] led
);
    reg going_left;

    always @(posedge clk) begin
        if (rst) begin
            led        <= 16'h0001;
            going_left <= 1'b1;
        end else if (step) begin
            if (going_left) led <= led << 1;
            else            led <= led >> 1;

            // Turn round one step early, so the end LEDs light only once.
            if (led[14]) going_left <= 1'b0;
            if (led[1])  going_left <= 1'b1;
        end
    end
endmodule
