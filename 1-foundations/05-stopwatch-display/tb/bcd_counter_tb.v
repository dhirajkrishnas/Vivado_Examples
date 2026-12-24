`timescale 1ns / 1ps
// Counts through every value from 0000 to 9999 and over the top.
module bcd_counter_tb;
    reg clk = 0, rst = 1, enable = 0;
    wire [15:0] value;
    integer i, n, errors = 0;

    bcd_counter #(.DIGITS(4)) dut (.clk(clk), .rst(rst), .enable(enable), .value(value));
    always #5 clk = ~clk;

    initial begin
        repeat (2) @(negedge clk);
        rst = 0; enable = 1;
        for (i = 0; i < 10050; i = i + 1) begin
            n = i % 10000;
            if (value !== 4096 * (n / 1000) + 256 * (n / 100 % 10) + 16 * (n / 10 % 10) + n % 10) begin
                if (errors < 5) $display("  after %0d steps the counter shows %h", i, value);
                errors = errors + 1;
            end
            @(negedge clk);
        end
        n = value; enable = 0;
        repeat (5) @(negedge clk);
        if (value !== n[15:0]) begin $display("  counted while disabled"); errors = errors + 1; end
        if (errors == 0) $display("PASS: bcd_counter_tb (10050 steps)");
        else             $display("FAIL: bcd_counter_tb (%0d errors)", errors);
        $finish;
    end
endmodule
