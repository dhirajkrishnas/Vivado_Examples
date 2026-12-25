`timescale 1ns / 1ps
// Measures one whole frame in nanoseconds, from one vsync to the next, as a monitor would.
module svga_timing_tb;
    reg clk = 0, rst = 1;
    wire [10:0] x;
    wire [9:0]  y;
    wire visible, hsync, vsync;
    realtime h_start = 0, v_start = 0;
    integer lines = 0, pixels = 0, errors = 0;

    svga_timing dut (.clk_40(clk), .rst(rst), .x(x), .y(y), .visible(visible), .hsync(hsync), .vsync(vsync));
    always #12.5 clk = ~clk;

    task expect_time(input realtime got, input realtime want, input [8*16-1:0] what);
        if (got != want) begin
            if (errors < 5) $display("  %0s: %0.0f ns, expected %0.0f ns", what, got, want);
            errors = errors + 1;
        end
    endtask

    always @(posedge hsync) begin
        if (h_start != 0) expect_time($realtime - h_start, 26400, "line length");
        h_start = $realtime;
        lines = lines + 1;
    end
    always @(negedge hsync) if (h_start != 0) expect_time($realtime - h_start, 3200, "hsync width");
    always @(negedge vsync) if (v_start != 0) expect_time($realtime - v_start, 105600, "vsync width");
    always @(negedge clk) if (visible) pixels = pixels + 1;

    always @(posedge vsync) begin
        if (v_start != 0) begin
            expect_time($realtime - v_start, 16579200, "frame length");
            if (lines != 628)     begin $display("  %0d lines, expected 628", lines); errors = errors + 1; end
            if (pixels != 480000) begin $display("  %0d pixels, expected 480000", pixels); errors = errors + 1; end
            if (errors == 0) $display("PASS: svga_timing_tb (60.3 frames per second)");
            else             $display("FAIL: svga_timing_tb (%0d errors)", errors);
            $finish;
        end
        v_start = $realtime;
        lines = 0;
        pixels = 0;
    end

    initial #60 rst = 0;
    initial begin #60_000_000 $display("FAIL: svga_timing_tb (no vsync)"); $finish; end
endmodule
