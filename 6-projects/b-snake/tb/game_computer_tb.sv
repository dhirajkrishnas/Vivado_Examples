`timescale 1ns / 1ps
// Lets the snake steer itself until it has eaten 12 times. Then it counts the
// coloured squares in the screen memory: as many as the snake is long, one head, and
// one piece of food. game_picture_tb looks at the real VGA signals, but takes longer.
module game_computer_tb;
    localparam int BIT = 4, MEALS = 12;

    logic clk = 0, btnC = 1, btnU = 0, btnD = 0, btnL = 0, btnR = 0;
    logic [15:0] sw = 16'h8001, led;
    logic RsTx, Hsync, Vsync;
    logic [3:0] vgaRed, vgaGreen, vgaBlue;
    int errors = 0, body = 0, heads = 0, food = 0, meals = 0;
    logic [7:0] c;

    game_computer #(.CLKS_PER_BIT(BIT)) dut (.*);
    always #5 clk = ~clk;
    initial #100 btnC = 0;

    initial forever begin                           // it says "Yum" after every meal
        @(negedge RsTx);
        #(BIT * 15);
        for (int i = 0; i < 8; i++) begin c[i] = RsTx; #(BIT * 10); end
        if (c == "Y") meals++;
    end

    task automatic expect_equal(input int got, input int want, input string what);
        if (got != want) begin $display("  %s: %0d, expected %0d", what, got, want); errors++; end
    endtask

    initial begin
        #1000;
        fork : playing
            wait (meals >= MEALS);
            #20_000_000;
        join_any
        disable playing;
        sw[14] = 1;                                 // pause, so that the picture stands still
        #100_000;
        for (int y = 7; y < 59; y += 2) for (int x = 2; x < 78; x += 2) begin
            if (dut.u_screen.blocks[y*80 + x] == 4'd2) body++;
            if (dut.u_screen.blocks[y*80 + x] == 4'd3) heads++;
            if (dut.u_screen.blocks[y*80 + x] == 4'd4) food++;
        end
        $display("  after %0d meals the screen shows a snake of %0d squares", led, body + heads);
        expect_equal(int'(led), MEALS, "score");
        expect_equal(body + heads, MEALS + 4, "length of the snake");
        expect_equal(heads, 1, "heads");
        expect_equal(food, 1, "pieces of food");
        if (errors == 0) $display("PASS: game_computer_tb");
        else             $display("FAIL: game_computer_tb (%0d errors)", errors);
        $finish;
    end
endmodule
