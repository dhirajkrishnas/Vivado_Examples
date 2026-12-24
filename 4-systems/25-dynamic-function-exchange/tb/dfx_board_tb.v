`timescale 1ns / 1ps
// Runs with one effect. Then it pretends that the effect is being exchanged: its
// outputs go wild, and the rest of the board must not notice. Dynamic Function
// eXchange itself cannot be simulated this simply; this checks the border around it.
module dfx_board_tb;
    localparam STEP = 4;
    reg clk = 0, btnC = 1;
    reg [0:0] sw = 0;
    wire [15:0] led;
    reg [3:0] seconds_then;
    integer i, errors = 0, changes = 0;
    reg [15:0] last;

    dfx_board #(.STEP_CYCLES(STEP)) dut (.clk(clk), .btnC(btnC), .sw(sw), .led(led));
    always #5 clk = ~clk;

    task check(input ok, input [8*48-1:0] what);
        if (ok !== 1'b1) begin
            if (errors < 5) $display("  %0t: %0s", $time, what);
            errors = errors + 1;
        end
    endtask

    initial begin
        repeat (5) @(negedge clk);
        btnC = 0;
        last = led;
        repeat (30 * STEP) begin @(negedge clk); if (led[11:0] !== last[11:0]) changes = changes + 1; last = led; end
        check(changes >= 25, "the effect does not move");

        sw = 1;
        repeat (4) @(negedge clk);
        seconds_then = led[15:12];
        force dut.u_effect.light = 12'hxxx;
        for (i = 0; i < 10 * STEP; i = i + 1) begin
            @(negedge clk);
            check(led[11:0] === 12'd0, "something came across the border");
        end
        check(led[15:12] === seconds_then + 4'd1, "the seconds did not keep running");
        release dut.u_effect.light;
        sw = 0;
        repeat (4) @(negedge clk);
        check(^led !== 1'bx && led[11:0] <= 12'd2, "the effect did not start again");

        if (errors == 0) $display("PASS: dfx_board_tb");
        else             $display("FAIL: dfx_board_tb (%0d errors)", errors);
        $finish;
    end
endmodule
