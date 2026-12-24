`timescale 1ns / 1ps
// Tests the whole board design. STEP_CYCLES is 8 instead of 2,500,000, so the
// simulation takes microseconds of simulated time instead of seconds.
module chaser_board_tb;
    localparam STEP = 8;
    reg clk = 0, btnC = 1;
    reg [1:0] sw = 2'b00;
    wire [15:0] led;
    reg [15:0] previous;
    integer moves, errors = 0;

    chaser_board #(.STEP_CYCLES(STEP)) dut (.clk(clk), .btnC(btnC), .sw(sw), .led(led));
    always #5 clk = ~clk;

    // Counts how often the LEDs change during a number of cycles.
    task count_moves(input integer cycles);
        integer c;
        begin
            moves = 0;
            previous = led;
            for (c = 0; c < cycles; c = c + 1) begin
                @(negedge clk);
                if (led !== previous) begin moves = moves + 1; previous = led; end
            end
        end
    endtask

    task expect_moves(input integer want);
        if (moves != want) begin
            $display("  sw=%b: %0d moves, expected %0d", sw, moves, want);
            errors = errors + 1;
        end
    endtask

    initial begin
        repeat (5) @(negedge clk);
        btnC = 0;
        repeat (5) @(negedge clk);
        count_moves(32 * STEP); expect_moves(32);              // normal speed
        sw = 2'b10; repeat (5) @(negedge clk);
        count_moves(32 * STEP); expect_moves(8);               // slow: a quarter
        sw = 2'b01; repeat (5) @(negedge clk);
        count_moves(32 * STEP); expect_moves(0);               // paused
        if (errors == 0) $display("PASS: chaser_board_tb");
        else             $display("FAIL: chaser_board_tb (%0d errors)", errors);
        $finish;
    end
endmodule
