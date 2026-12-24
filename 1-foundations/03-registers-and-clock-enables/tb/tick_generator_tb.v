`timescale 1ns / 1ps
// The tick must be exactly one cycle long and come exactly every PERIOD cycles.
module tick_generator_tb;
    localparam PERIOD = 10;
    reg clk = 0, rst = 1;
    wire tick;
    integer cycle = 0, last = -1, ticks = 0, errors = 0;

    tick_generator #(.PERIOD(PERIOD)) dut (.clk(clk), .rst(rst), .tick(tick));

    always #5 clk = ~clk;              // 10 ns period = 100 MHz

    // Look just before each rising edge, when everything has settled.
    always @(negedge clk) begin
        cycle = cycle + 1;
        if (tick) begin
            ticks = ticks + 1;
            if (last >= 0 && cycle - last != PERIOD) begin
                $display("  ticks %0d cycles apart, expected %0d", cycle - last, PERIOD);
                errors = errors + 1;
            end
            last = cycle;
        end
    end

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        repeat (20 * PERIOD + 5) @(negedge clk);
        if (ticks != 20) begin $display("  %0d ticks, expected 20", ticks); errors = errors + 1; end
        if (errors == 0) $display("PASS: tick_generator_tb (%0d ticks)", ticks);
        else             $display("FAIL: tick_generator_tb (%0d errors)", errors);
        $finish;
    end
endmodule
