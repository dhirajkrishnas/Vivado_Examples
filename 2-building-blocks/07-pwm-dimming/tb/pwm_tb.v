`timescale 1ns / 1ps
// Measures the on-time for every one of the 256 duty values.
module pwm_tb;
    reg clk = 0, rst = 1;
    reg [7:0] duty = 0;
    wire out;
    integer d, c, on, errors = 0;

    pwm dut (.clk(clk), .rst(rst), .duty(duty), .out(out));
    always #5 clk = ~clk;

    initial begin
        repeat (2) @(negedge clk);
        rst = 0;
        for (d = 0; d < 256; d = d + 1) begin
            duty = d[7:0];
            repeat (2) @(negedge clk);
            on = 0;
            for (c = 0; c < 256; c = c + 1) begin
                @(negedge clk);
                on = on + out;
            end
            if (on !== d) begin                     // !== also catches an output that is unknown (x)
                if (errors < 5) $display("  duty %0d: on for %0d of 256 cycles", d, on);
                errors = errors + 1;
            end
        end
        if (errors == 0) $display("PASS: pwm_tb (256 duty values)");
        else             $display("FAIL: pwm_tb (%0d errors)", errors);
        $finish;
    end
endmodule
