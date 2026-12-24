`timescale 1ns / 1ps
// Lets the snake steer itself until it has eaten 12 times. Then a pretend monitor
// catches one picture from the VGA pins, and the test counts the coloured squares:
// as many as the snake is long, one head, and one piece of food.
module game_picture_tb;
    localparam int BIT = 4, MEALS = 12;

    logic clk = 0, btnC = 1, btnU = 0, btnD = 0, btnL = 0, btnR = 0;
    logic [15:0] sw = 16'h8001, led;
    logic RsTx, Hsync, Vsync;
    logic [3:0] vgaRed, vgaGreen, vgaBlue;
    logic [11:0] screen [640*480];
    int errors = 0, body = 0, heads = 0, food = 0, meals = 0, file;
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
        @(posedge Vsync);
        repeat (33) @(posedge Hsync);
        for (int y = 0; y < 480; y++) begin
            if (y > 0 || Hsync === 1'b0) @(posedge Hsync);
            #(48 * 40 + 20);
            for (int x = 0; x < 640; x++) begin screen[y*640 + x] = {vgaRed, vgaGreen, vgaBlue}; #40; end
        end
        for (int y = 60; y < 472; y += 16) for (int x = 20; x < 620; x += 16) begin
            if (screen[y*640 + x] == 12'h2C4) body++;
            if (screen[y*640 + x] == 12'hAF6) heads++;
            if (screen[y*640 + x] == 12'hF43) food++;
        end
        $display("  after %0d meals the picture shows a snake of %0d squares", led, body + heads);
        expect_equal(int'(led), MEALS, "score");
        expect_equal(body + heads, MEALS + 4, "length of the snake");
        expect_equal(heads, 1, "heads");
        expect_equal(food, 1, "pieces of food");
        file = $fopen("snake.ppm", "w");
        $fwrite(file, "P3\n640 480\n15\n");
        for (int i = 0; i < 640*480; i++) $fwrite(file, "%0d %0d %0d\n", screen[i][11:8], screen[i][7:4], screen[i][3:0]);
        $fclose(file);
        if (errors == 0) $display("PASS: game_picture_tb");
        else             $display("FAIL: game_picture_tb (%0d errors)", errors);
        $finish;
    end
endmodule
