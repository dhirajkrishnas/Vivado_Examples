`timescale 1ns / 1ps
// Presses the real buttons and reads the word on the display.
module lock_board_tb;
    reg clk = 0, btnC = 1;
    reg [3:0] btn = 0;                    // {U, L, R, D}
    wire [15:0] led;
    wire [6:0] seg;
    wire dp;
    wire [3:0] an;
    reg [27:0] shown = 0;
    integer errors = 0;

    lock_board #(.STABLE_CYCLES(4), .SECOND(200), .DIGIT_CYCLES(3)) dut (
        .clk(clk), .btnC(btnC), .btnU(btn[3]), .btnL(btn[2]), .btnR(btn[1]), .btnD(btn[0]),
        .led(led), .seg(seg), .dp(dp), .an(an));
    always #5 clk = ~clk;

    always @(negedge clk) case (an)
        4'b1110: shown[6:0]   = ~seg;
        4'b1101: shown[13:7]  = ~seg;
        4'b1011: shown[20:14] = ~seg;
        4'b0111: shown[27:21] = ~seg;
        default: ;
    endcase

    task press(input [3:0] which);
        begin btn = which; repeat (10) @(negedge clk); btn = 0; repeat (10) @(negedge clk); end
    endtask

    task expect_word(input [27:0] want, input [8*8-1:0] name);
        begin
            repeat (30) @(negedge clk);
            if (shown !== want) begin $display("  display does not read %0s: %b", name, shown); errors = errors + 1; end
        end
    endtask

    task expect_led(input [15:0] want);
        if (led !== want) begin $display("  led=%b, expected %b", led, want); errors = errors + 1; end
    endtask

    localparam [3:0] U = 8, L = 4, R = 2, D = 1;
    initial begin
        repeat (5) @(negedge clk); btnC = 0;
        expect_word({4{7'h08}}, "____");
        press(U); press(U);
        expect_word({7'h40, 7'h40, 7'h08, 7'h08}, "--__");
        press(L); press(R);
        expect_word({7'h3F, 7'h73, 7'h79, 7'h54}, "OPEN");
        expect_led(16'h0000);
        press(D);
        expect_word({4{7'h08}}, "____");
        repeat (4) press(L);  expect_led(16'h0001);        // led[1:0] counts the mistakes
        repeat (4) press(L);  expect_led(16'h0002);
        repeat (4) press(L);  expect_led(16'hFFFC);        // and the rest show the alarm
        expect_word({7'h6D, 7'h78, 7'h3F, 7'h73}, "STOP");
        if (errors == 0) $display("PASS: lock_board_tb");
        else             $display("FAIL: lock_board_tb (%0d errors)", errors);
        $finish;
    end
endmodule
