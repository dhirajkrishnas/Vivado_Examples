`timescale 1ns / 1ps
// A pretend monitor. It knows nothing about the design's insides: it finds the
// picture from the sync pulses alone and saves it as frame<N>.ppm, which most
// image viewers can open. It also spot-checks a few pixels.
module vga_board_tb;
    reg clk = 0, btnC = 1;
    reg [1:0] sw = 0;
    wire [3:0] r, g, b;
    wire Hsync, Vsync;
    integer file, px, py, picture, errors = 0;
    reg [11:0] screen [0:640*480-1];
    reg [8*10-1:0] name;

    vga_board dut (.clk(clk), .btnC(btnC), .sw(sw), .vgaRed(r), .vgaGreen(g), .vgaBlue(b), .Hsync(Hsync), .Vsync(Vsync));
    always #5 clk = ~clk;

    // From the end of vsync there are 33 dark lines, and from the end of hsync
    // 48 dark pixels, before the picture starts. A pixel lasts 40 ns.
    task capture;
        begin
            @(posedge Vsync);
            repeat (33) @(posedge Hsync);
            for (py = 0; py < 480; py = py + 1) begin
                if (py > 0 || Hsync === 1'b0) @(posedge Hsync);
                #(48 * 40 + 20);                                    // middle of the first pixel
                for (px = 0; px < 640; px = px + 1) begin
                    screen[py * 640 + px] = {r, g, b};
                    #40;
                end
                if ({r, g, b} !== 12'h000) begin                    // dark again after the last pixel
                    if (errors < 5) $display("  picture %0d, line %0d: not dark after the last pixel", picture, py);
                    errors = errors + 1;
                end
            end
        end
    endtask

    task expect_pixel(input integer x, input integer y, input [11:0] want);
        if (screen[y * 640 + x] !== want) begin
            $display("  picture %0d, pixel (%0d,%0d) is %h, expected %h", picture, x, y, screen[y * 640 + x], want);
            errors = errors + 1;
        end
    endtask

    initial begin
        #100 btnC = 0;
        for (picture = 0; picture < 4; picture = picture + 1) begin
            sw = picture[1:0];
            capture;
            $sformat(name, "frame%0d.ppm", picture);
            file = $fopen(name, "w");
            $fwrite(file, "P3\n640 480\n15\n");
            for (px = 0; px < 640 * 480; px = px + 1)
                $fwrite(file, "%0d %0d %0d\n", screen[px][11:8], screen[px][7:4], screen[px][3:0]);
            $fclose(file);
            case (picture)
                0: begin expect_pixel(0, 0, 12'h000); expect_pixel(64, 5, 12'h00F); expect_pixel(63, 5, 12'h000);
                         expect_pixel(639, 479, 12'h00F); end
                1: begin expect_pixel(0, 0, 12'h024); expect_pixel(32, 31, 12'hFFF); expect_pixel(32, 32, 12'h024); end
                2: begin expect_pixel(0, 0, 12'h00F); expect_pixel(32, 64, 12'h12E); end
                // Rings, worked out by hand: the distance from (320,240), squared, divided by 512,
                // minus twice the number of frames so far, which is 4. The colour comes from that.
                3: begin expect_pixel(320, 240, 12'hF30); expect_pixel(384, 240, 12'h00F); expect_pixel(320, 304, 12'h00F);
                         expect_pixel(256, 240, 12'h00F); expect_pixel(0, 0, 12'h30C); end
            endcase
        end
        if (errors == 0) $display("PASS: vga_board_tb (4 pictures saved)");
        else             $display("FAIL: vga_board_tb (%0d errors)", errors);
        $finish;
    end
endmodule
