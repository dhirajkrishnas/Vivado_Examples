`timescale 1ns / 1ps
// Reads the version back from the display, as a person would.
module version_board_tb;
    reg clk = 0, btnC = 1;
    reg [0:0] sw = 0;
    wire [0:0] led;
    wire [6:0] seg;
    wire dp;
    wire [3:0] an;
    reg [15:0] read;
    integer i, errors = 0;

    version_board #(.VERSION(28'h3FA91C7), .DIRTY(1), .DIGIT_CYCLES(4)) dut (
        .clk(clk), .btnC(btnC), .sw(sw), .led(led), .seg(seg), .dp(dp), .an(an));
    always #5 clk = ~clk;

    // What each digit looks like; bit 0 is segment a, and 0 means lit.
    function [3:0] digit(input [6:0] s);
        case (~s)
            7'h3F: digit = 4'h0; 7'h06: digit = 4'h1; 7'h5B: digit = 4'h2; 7'h4F: digit = 4'h3;
            7'h66: digit = 4'h4; 7'h6D: digit = 4'h5; 7'h7D: digit = 4'h6; 7'h07: digit = 4'h7;
            7'h7F: digit = 4'h8; 7'h6F: digit = 4'h9; 7'h77: digit = 4'hA; 7'h7C: digit = 4'hB;
            7'h39: digit = 4'hC; 7'h5E: digit = 4'hD; 7'h79: digit = 4'hE; 7'h71: digit = 4'hF;
            default: digit = 4'hx;
        endcase
    endfunction

    task check(input [15:0] want);
        begin
            repeat (20) @(negedge clk);
            read = 16'hxxxx;
            for (i = 0; i < 16; i = i + 1) begin
                @(negedge clk);
                case (an)
                    4'b1110: read[3:0]   = digit(seg);
                    4'b1101: read[7:4]   = digit(seg);
                    4'b1011: read[11:8]  = digit(seg);
                    4'b0111: read[15:12] = digit(seg);
                    default: errors = errors + 1;
                endcase
            end
            if (read !== want) begin
                $display("  sw=%b: the display shows %h, expected %h", sw, read, want);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        #100 btnC = 0;
        check(16'h3FA9);
        sw = 1;
        check(16'h01C7);
        if (led !== 1'b1) begin $display("  led[0] should be on"); errors = errors + 1; end
        if (errors == 0) $display("PASS: version_board_tb");
        else             $display("FAIL: version_board_tb (%0d errors)", errors);
        $finish;
    end
endmodule
