`timescale 1ns / 1ps
// Follows the light for three full trips and checks its position at every step.
module led_chaser_tb;
    reg clk = 0, rst = 1, step = 0;
    wire [15:0] led;
    integer i, k, position, errors = 0;

    led_chaser dut (.clk(clk), .rst(rst), .step(step), .led(led));
    always #5 clk = ~clk;

    initial begin
        repeat (2) @(negedge clk);
        rst = 0;
        for (i = 0; i < 90; i = i + 1) begin
            // A full trip is 30 steps: positions 0,1,...,15,14,...,1.
            position = i % 30;
            if (position > 15) position = 30 - position;

            if (led !== (16'd1 << position)) begin
                if (errors < 5) $display("  step %0d: led=%b, expected LED %0d", i, led, position);
                errors = errors + 1;
            end
            // With step low the light must stay where it is.
            for (k = 0; k < 2; k = k + 1) begin
                @(negedge clk);
                if (led !== (16'd1 << position)) errors = errors + 1;
            end
            step = 1; @(negedge clk); step = 0;
        end
        if (errors == 0) $display("PASS: led_chaser_tb (90 steps)");
        else             $display("FAIL: led_chaser_tb (%0d errors)", errors);
        $finish;
    end
endmodule
