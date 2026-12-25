`timescale 1ns / 1ps
// Plays with the buttons: turns, an attempt to turn back, a pause, and a wall. It finds
// the head by watching the processor write it to the screen.
//
// A step takes 9 million cycles, far too many for a simulation. So the counter that the
// program uses as its clock is made to run 10,000 times too fast here.
module game_buttons_tb;
    localparam int BIT = 4, STEP = 10_000;          // a step takes about 9,000 ns here

    logic clk = 0, btnC = 1, btnU = 0, btnD = 0, btnL = 0, btnR = 0;
    logic [15:0] sw = 0, led;
    logic RsTx, Hsync, Vsync;
    logic [3:0] vgaRed, vgaGreen, vgaBlue;
    logic [31:0] fast = 0;
    int errors = 0, steps = 0, x = 0, y = 0, games = 0, ends = 0;
    logic [7:0] c, last = 0;

    game_computer #(.CLKS_PER_BIT(BIT)) dut (.*);
    always #5 clk = ~clk;
    initial #100 btnC = 0;

    always @(negedge clk) fast = fast + 10_000;
    initial force dut.cycles = fast;

    // A square is 2 x 2 blocks. The one at the top left tells where the head is.
    int column, line;
    always @(negedge clk) if (dut.to_screen && dut.write && dut.d_wdata[3:0] == 4'd3) begin
        column = int'(dut.d_addr[14:2]) % 80;
        line   = int'(dut.d_addr[14:2]) / 80;
        if (column % 2 == 0 && line % 2 == 1) begin x = (column - 2) / 2; y = (line - 7) / 2; steps++; end
    end

    initial forever begin                           // "New game" and "Game over"
        @(negedge RsTx);
        #(BIT * 15);
        for (int i = 0; i < 8; i++) begin c[i] = RsTx; #(BIT * 10); end
        if (last == "N" && c == "e") games++;
        if (last == "G" && c == "a") ends++;
        last = c;
    end

    // Waits for one step and checks which way the snake went.
    task automatic expect_step(input int dx, input int dy, input string what);
        int from_x = x, from_y = y, old = steps;
        for (int i = 0; i < 200 && steps == old; i++) #(STEP / 100);
        #(STEP / 10);
        if (steps != old + 1 || x != from_x + dx || y != from_y + dy) begin
            $display("  %s: from %0d,%0d to %0d,%0d, expected %0d,%0d", what, from_x, from_y, x, y, from_x + dx, from_y + dy);
            errors++;
        end
    endtask

    int old;
    initial begin
        for (int i = 0; i < 4000 && games == 0; i++) #(STEP / 10);      // the first game is drawn
        for (int i = 0; i < 200 && steps == 1; i++) #(STEP / 100);
        #(STEP / 10);
        if (games != 1 || x != 14 || y != 13) begin $display("  the game did not start"); errors++; end
        expect_step(1, 0, "no button");

        btnU = 1; #(STEP / 5) btnU = 0;             // released long before the next step
        expect_step(0, -1, "short press of up");
        expect_step(0, -1, "no button again");
        btnD = 1; expect_step(0, -1, "down while going up"); btnD = 0;

        btnL = 1; expect_step(-1, 0, "left");       // keep it pressed, and add another one
        btnU = 1; #(STEP / 5) btnU = 0;
        expect_step(0, -1, "up while left is held");
        expect_step(-1, 0, "left is still held"); btnL = 0;
        btnR = 1; expect_step(-1, 0, "right while going left"); btnR = 0;
        btnD = 1; expect_step(0, 1, "down"); btnD = 0;
        btnR = 1; expect_step(1, 0, "right"); btnR = 0;

        sw[14] = 1;                                 // pause: at most the step that has begun
        #STEP old = steps;
        #(5 * STEP);
        if (steps != old) begin $display("  the snake moved during the pause"); errors++; end
        sw[14] = 0;

        // Straight on, into the wall. After two seconds a new game begins.
        for (int i = 0; i < 40 && ends == 0; i++) #STEP;
        if (ends != 1 || x != 37) begin $display("  the game did not end at the right wall, but at %0d,%0d", x, y); errors++; end
        for (int i = 0; i < 400 && games == 1; i++) #STEP;
        if (games != 2 || x != 13 || y != 13) begin $display("  no new game after the end"); errors++; end

        if (errors == 0) $display("PASS: game_buttons_tb");
        else             $display("FAIL: game_buttons_tb (%0d errors)", errors);
        $finish;
    end
endmodule
