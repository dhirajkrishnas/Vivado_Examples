`timescale 1ns / 1ps
// Part 1 tries all 81 four-press codes: exactly one may open the lock.
// Part 2 checks the alarm. Part 3 checks that a mistake does not linger, and that
// only wrong codes in a row count.
module lock_fsm_tb;
    reg clk = 0, rst = 1, tick = 0, up = 0, left = 0, right = 0, down = 0;
    wire open, alarm;
    wire [1:0] entered, mistakes;
    integer code, opened = 0, i, errors = 0;

    lock_fsm #(.ALARM_TICKS(5)) dut (.clk(clk), .rst(rst), .tick(tick), .up(up), .left(left), .right(right),
        .down(down), .open(open), .alarm(alarm), .entered(entered), .mistakes(mistakes));
    always #5 clk = ~clk;

    localparam U = 0, L = 1, R = 2;

    task press(input integer which);
        begin
            up = (which == U); left = (which == L); right = (which == R);
            @(negedge clk);
            up = 0; left = 0; right = 0;
            @(negedge clk);
        end
    endtask

    task enter(input integer a, input integer b, input integer c, input integer d);
        begin press(a); press(b); press(c); press(d); end
    endtask

    task reset;
        begin rst = 1; @(negedge clk); rst = 0; @(negedge clk); end
    endtask

    task expect_state(input want_open, input want_alarm, input [8*40-1:0] what);
        if (open !== want_open || alarm !== want_alarm) begin
            $display("  %0s: open=%b alarm=%b", what, open, alarm);
            errors = errors + 1;
        end
    endtask

    initial begin
        for (code = 0; code < 81; code = code + 1) begin
            reset;
            enter(code / 27 % 3, code / 9 % 3, code / 3 % 3, code % 3);
            if (open) opened = opened + 1;
            expect_state(code == U*27 + U*9 + L*3 + R, 0, "one of 81 codes");
        end
        if (opened != 1) errors = errors + 1;

        reset;                                                     // the alarm
        enter(L, U, L, R); enter(U, U, L, L); expect_state(0, 0, "two wrong codes");
        enter(R, R, R, R);                    expect_state(0, 1, "three wrong codes");
        enter(U, U, L, R);                    expect_state(0, 1, "right code during the alarm");
        for (i = 0; i < 5; i = i + 1) begin
            expect_state(0, 1, "alarm ended early");
            tick = 1; @(negedge clk); tick = 0; @(negedge clk);
        end
        expect_state(0, 0, "alarm did not end");

        reset;                                                     // recovering from a mistake
        enter(L, L, L, L);
        enter(U, U, L, R);                    expect_state(1, 0, "right code after a wrong one");
        down = 1; @(negedge clk); down = 0;   expect_state(0, 0, "locking again");
        enter(L, L, L, L); enter(R, R, R, R); expect_state(0, 0, "three wrong codes, not in a row");

        if (errors == 0) $display("PASS: lock_fsm_tb (81 codes, 1 opens)");
        else             $display("FAIL: lock_fsm_tb (%0d errors)", errors);
        $finish;
    end
endmodule
