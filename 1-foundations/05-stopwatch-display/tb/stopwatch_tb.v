`timescale 1ns / 1ps
// Reads the display as an eye would: watches the digit enables and turns each
// segment pattern back into a number.
module stopwatch_tb;
    localparam HUNDREDTH = 200;
    reg clk = 0, btnC = 1, btnU = 0;
    wire [6:0] seg;
    wire dp;
    wire [3:0] an;
    integer shown [0:3];
    integer i, first, second, errors = 0;

    stopwatch #(.HUNDREDTH(HUNDREDTH), .STABLE_CYCLES(8), .DIGIT_CYCLES(4)) dut (
        .clk(clk), .btnC(btnC), .btnU(btnU), .seg(seg), .dp(dp), .an(an));
    always #5 clk = ~clk;

    function integer digit_of(input [6:0] s);
        case (~s)                                 // 1 = lit; bits are gfedcba
            7'h3F: digit_of = 0;  7'h06: digit_of = 1;  7'h5B: digit_of = 2;
            7'h4F: digit_of = 3;  7'h66: digit_of = 4;  7'h6D: digit_of = 5;
            7'h7D: digit_of = 6;  7'h07: digit_of = 7;  7'h7F: digit_of = 8;
            7'h6F: digit_of = 9;  default: digit_of = -1;
        endcase
    endfunction

    always @(negedge clk) if (!btnC) begin
        case (an)
            4'b1110: shown[0] = digit_of(seg);
            4'b1101: shown[1] = digit_of(seg);
            4'b1011: shown[2] = digit_of(seg);
            4'b0111: shown[3] = digit_of(seg);
            4'b1111: ;                            // blank during reset
            default: begin $display("  two digits lit at once: an=%b", an); errors = errors + 1; end
        endcase
        if (an !== 4'b1111 && dp !== (an != 4'b1011)) begin
            errors = errors + 1;
            $display("  decimal point in the wrong place: an=%b dp=%b", an, dp);
        end
    end

    task press_start_stop;
        begin btnU = 1; repeat (20) @(negedge clk); btnU = 0; repeat (20) @(negedge clk); end
    endtask

    function integer reading(input dummy);
        reading = shown[3] * 1000 + shown[2] * 100 + shown[1] * 10 + shown[0];
    endfunction

    initial begin
        repeat (5) @(negedge clk);
        btnC = 0;
        repeat (30) @(negedge clk);
        if (reading(0) !== 0) begin $display("  did not start at zero"); errors = errors + 1; end

        press_start_stop;
        repeat (123 * HUNDREDTH) @(negedge clk);
        press_start_stop;
        repeat (30) @(negedge clk);
        first = reading(0);
        repeat (5 * HUNDREDTH) @(negedge clk);
        second = reading(0);

        $display("  ran for 1.23 s of stopwatch time, display shows %0d%0d.%0d%0d", shown[3], shown[2], shown[1], shown[0]);
        if (first !== 123 && first !== 124) errors = errors + 1;       // !== so that x is wrong too
        if (first !== second) begin $display("  kept counting after stop"); errors = errors + 1; end
        if (errors == 0) $display("PASS: stopwatch_tb");
        else             $display("FAIL: stopwatch_tb (%0d errors)", errors);
        $finish;
    end
endmodule
