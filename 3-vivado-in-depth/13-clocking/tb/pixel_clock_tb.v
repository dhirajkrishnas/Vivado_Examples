`timescale 1ns / 1ps
// Simulates the whole board design with Vivado's model of the MMCM. Checks that
// nothing moves before the clock is locked, and then measures the clock.
module pixel_clock_tb;
    reg clk = 0;
    wire [3:0] r, g, b;
    wire Hsync, Vsync, locked;
    realtime start;
    integer errors = 0;

    screen_board dut (.clk(clk), .btnC(1'b0), .sw(1'b0), .vgaRed(r), .vgaGreen(g), .vgaBlue(b),
                      .Hsync(Hsync), .Vsync(Vsync), .led(locked));
    always #5 clk = ~clk;

    always @(dut.x) if (!locked && $time > 0 && dut.x !== 11'd0) begin
        $display("  %0t: counting before the clock is locked", $time);
        errors = errors + 1;
    end

    initial begin
        wait (locked === 1'b1);
        $display("  locked after %0.0f ns", $realtime);
        @(posedge dut.clk_40) start = $realtime;
        repeat (1000) @(posedge dut.clk_40);
        $display("  the pixel clock runs at %0.3f MHz", 1.0e6 / ($realtime - start));
        if ($realtime - start < 24_999 || $realtime - start > 25_001) errors = errors + 1;
        @(posedge Hsync) start = $realtime;
        @(posedge Hsync);
        if ($realtime - start < 26_399 || $realtime - start > 26_401) errors = errors + 1;
        if (errors == 0) $display("PASS: pixel_clock_tb");
        else             $display("FAIL: pixel_clock_tb (%0d errors)", errors);
        $finish;
    end
    initial begin #200_000 $display("FAIL: pixel_clock_tb (never locked)"); $finish; end
endmodule
