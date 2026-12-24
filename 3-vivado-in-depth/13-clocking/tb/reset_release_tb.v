`timescale 1ns / 1ps
// Resets with the clock stopped, then checks that the end of the reset always
// comes right after a clock edge, whenever the button is let go.
module reset_release_tb;
    reg clk = 0, running = 1, async_rst = 0;
    wire rst;
    integer i, errors = 0;
    realtime edge_time = 0;

    reset_release dut (.clk(clk), .async_rst(async_rst), .rst(rst));
    always #12.5 if (running) clk = ~clk;
    always @(posedge clk) edge_time = $realtime;

    task check(input ok, input [8*40-1:0] what);
        if (ok !== 1'b1) begin
            if (errors < 5) $display("  %0t: %0s", $time, what);
            errors = errors + 1;
        end
    endtask

    always @(negedge rst) check($realtime == edge_time, "reset ended between clock edges");

    initial begin
        #200 check(!rst, "reset should be over");
        running = 0;                                   // the clock stops ...
        #100 async_rst = 1;
        #1 check(rst, "no reset while the clock is stopped");
        #100 running = 1;                              // ... and comes back
        for (i = 0; i < 100; i = i + 1) begin
            #(100 + i * 0.7) async_rst = 0;            // let go at every possible moment
            #20  check(rst, "reset ended too soon");
            #80  check(!rst, "reset did not end");
            #(50 + i * 1.3) async_rst = 1;
            #1   check(rst, "reset did not start at once");
        end
        if (errors == 0) $display("PASS: reset_release_tb");
        else             $display("FAIL: reset_release_tb (%0d errors)", errors);
        $finish;
    end
endmodule
