`timescale 1ns / 1ps
// A person at a terminal. This runs the real software on a full model of the real
// processor, and that is slow: 0.2 ms on the board take a few minutes here. So the
// test is short, and checks only that all the parts work together.
module soc_board_tb;
    localparam BIT = 8680;                    // ns per bit at 115,200 baud
    reg clk = 0, btnC = 1, btnU = 0, RsRx = 1;
    reg [15:0] sw = 16'hA5C3;
    wire [15:0] led;
    wire RsTx;
    integer errors = 0;

    soc_board dut (.clk(clk), .btnC(btnC), .btnU(btnU), .sw(sw), .led(led), .RsRx(RsRx), .RsTx(RsTx));
    always #5 clk = ~clk;

    // --- the terminal: collect and show what the board says ---
    reg [8*16-1:0] heard = 0;                 // the last 16 letters
    reg [7:0] letter;
    integer i;
    always @(negedge RsTx) begin
        #(BIT / 2);
        for (i = 0; i < 8; i = i + 1) #BIT letter[i] = RsTx;
        #BIT;
        if (RsTx !== 1'b1) begin errors = errors + 1; $display("  broken letter at %0t", $time); end
        heard = {heard[8*15-1:0], letter};
        $display("  the board says \"%c\"", letter);
    end

    task send(input [7:0] c);
        integer k;
        begin
            RsRx = 0; #BIT;
            for (k = 0; k < 8; k = k + 1) begin RsRx = c[k]; #BIT; end
            RsRx = 1; #BIT;
        end
    endtask

    // For how many cycles out of 255 is a lit LED on?
    integer on;
    reg [15:0] lit;                           // which LEDs were on at all
    task measure;
        begin
            on = 0;
            lit = 0;
            repeat (255) begin @(negedge clk); on = on + led[0]; lit = lit | led; end
        end
    endtask

    task check(input ok, input [8*48-1:0] what);
        if (ok !== 1'b1) begin
            $display("  %0t: %0s", $time, what);
            errors = errors + 1;
        end
    endtask

    task finish;
        begin
            if (errors == 0) $display("PASS: soc_board_tb");
            else             $display("FAIL: soc_board_tb (%0d errors)", errors);
            $finish;
        end
    endtask

    initial begin
        #1000 btnC = 0;
        #40000;                               // the program starts, and sets up the panel
        measure;
        check(on == 128, "the LEDs do not have half brightness");
        check(lit === 16'hA5C3, "the LEDs do not show the switches");
        if (errors != 0) finish;              // nothing works, so do not wait for the rest
        sw = 16'h3C01;
        #20000;
        measure;
        check(lit === 16'h3C01, "the LEDs do not follow the switches");

        send("-");
        #20000;
        measure;
        check(on == 96, "the LEDs did not become darker");

        wait (heard[8*2-1:0] === "Pa");       // the beginning of "Panel 50414E4C"
        finish;
    end

    initial begin
        #1_000_000;
        errors = errors + 1;
        $display("  no answer for 1 ms");
        finish;
    end
endmodule
