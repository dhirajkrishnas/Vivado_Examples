`timescale 1ns / 1ps
// Lets the message scroll all the way round and compares what the display shows
// with the same two files that the design reads.
module scrolling_message_tb;
    localparam SCROLL = 400;
    reg clk = 0, btnC = 1;
    wire [6:0] seg;
    wire dp;
    wire [3:0] an;
    reg [7:0] message [0:31];
    reg [6:0] font [0:127];
    reg [27:0] shown, want;
    integer s, errors = 0;

    scrolling_message #(.SCROLL_CYCLES(SCROLL), .DIGIT_CYCLES(8)) dut (.clk(clk), .btnC(btnC), .seg(seg), .dp(dp), .an(an));
    always #5 clk = ~clk;

    always @(negedge clk) case (an)
        4'b1110: shown[6:0]   = seg;
        4'b1101: shown[13:7]  = seg;
        4'b1011: shown[20:14] = seg;
        4'b0111: shown[27:21] = seg;
        default: ;
    endcase

    initial begin
        $readmemh("message.mem", message);
        $readmemh("font.mem", font);
        repeat (5) @(negedge clk);
        btnC = 0;
        repeat (SCROLL / 2) @(negedge clk);               // look halfway between moves
        for (s = 0; s < 34; s = s + 1) begin
            want = {font[message[s % 32][6:0]],       font[message[(s + 1) % 32][6:0]],
                    font[message[(s + 2) % 32][6:0]], font[message[(s + 3) % 32][6:0]]};
            if (shown !== want) begin $display("  position %0d is wrong", s); errors = errors + 1; end
            repeat (SCROLL) @(negedge clk);
        end
        if (errors == 0) $display("PASS: scrolling_message_tb (34 positions)");
        else             $display("FAIL: scrolling_message_tb (%0d errors)", errors);
        $finish;
    end
endmodule
