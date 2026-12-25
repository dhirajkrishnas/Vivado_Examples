`timescale 1ns / 1ps
// Checks the debouncer's three promises:
//   1. a glitch shorter than STABLE_CYCLES never gets through, however many come
//   2. a bouncy press gives exactly one "pressed" pulse
//   3. releasing the button gives no pulse
module debouncer_tb;
    localparam STABLE = 20;
    reg clk = 0, rst = 1, button = 0;
    wire level, pressed;
    integer pulses = 0, errors = 0, i;

    debouncer #(.STABLE_CYCLES(STABLE)) dut (.clk(clk), .rst(rst), .button(button), .level(level), .pressed(pressed));
    always #5 clk = ~clk;
    always @(negedge clk) if (pressed) pulses = pulses + 1;

    // Flicker for a while and settle at one level, as real contacts do.
    task bounce(input settled);
        integer n;
        begin
            for (n = 0; n < 12; n = n + 1) begin
                button = ~button;
                #(7 + $urandom % 90);          // always shorter than 20 cycles
            end
            button = settled;
        end
    endtask

    task check(input want_level, input integer want_pulses, input [8*24-1:0] what);
        if (level !== want_level || pulses != want_pulses) begin
            $display("  %0s: level=%b pulses=%0d, expected %b and %0d", what, level, pulses, want_level, want_pulses);
            errors = errors + 1;
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        for (i = 0; i < 10; i = i + 1) begin   // glitches of 15 cycles, 15 apart
            button = 1; #150;
            button = 0; #150;
        end
        for (i = 0; i < 3; i = i + 1) begin    // one cycle too short
            button = 1; #190;
            button = 0; #150;
        end
        check(0, 0, "after short glitches");
        bounce(1); #400;
        check(1, 1, "after a bouncy press");
        bounce(0); #400;
        check(0, 1, "after a bouncy release");
        bounce(1); #400;
        check(1, 2, "after a second press");
        if (errors == 0) $display("PASS: debouncer_tb");
        else             $display("FAIL: debouncer_tb (%0d errors)", errors);
        $finish;
    end
endmodule
