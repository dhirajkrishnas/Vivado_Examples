// PLANTED BUG. The tests must fail with this file.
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

            if (led[15]) going_left <= 1'b0;
            if (led[1])  going_left <= 1'b1;
        end
    end
endmodule
