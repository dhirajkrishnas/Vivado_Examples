`timescale 1ns / 1ps
// Presses the buttons the way a person would, bounces included.
module press_counter_tb;
    reg clk = 0, btnC = 1, btnU = 0, btnD = 0;
    wire [15:0] led;
    integer i, errors = 0;

    press_counter #(.STABLE_CYCLES(20)) dut (.clk(clk), .btnC(btnC), .btnU(btnU), .btnD(btnD), .led(led));
    always #5 clk = ~clk;

    task press_up;
        begin
            repeat (3) begin btnU = 1; #43; btnU = 0; #38; end     // bounce going down
            btnU = 1; #600;
            repeat (3) begin btnU = 0; #38; btnU = 1; #43; end     // and coming up
            btnU = 0; #600;
        end
    endtask

    task press_down;
        begin
            repeat (3) begin btnD = 1; #43; btnD = 0; #38; end
            btnD = 1; #600;
            btnD = 0; #600;
        end
    endtask

    initial begin
        #52 btnC = 0; #50;
        for (i = 0; i < 5; i = i + 1) press_up;
        press_down;
        press_down;
        $display("  5 presses up, 2 down: clean count %0d, undebounced count %0d", led[7:0], led[15:8]);
        if (led[7:0]  !== 8'd3) errors = errors + 1;
        if ((led[15:8] > 8'd5) !== 1'b1) errors = errors + 1;   // the raw count must have gone wrong
        if (errors == 0) $display("PASS: press_counter_tb");
        else             $display("FAIL: press_counter_tb");
        $finish;
    end
endmodule
