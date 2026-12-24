`timescale 1ns / 1ps
// Measures the sync pulses in nanoseconds, as a monitor would.
module vga_timing_tb;
    reg clk = 0, rst = 1;
    wire pixel_step, visible, hsync, vsync, frame_done;
    wire [9:0] x, y;
    realtime h_fall = 0, v_fall = 0;
    integer lines = 0, visible_pixels = 0, frames = 0, errors = 0;

    vga_timing dut (.clk(clk), .rst(rst), .pixel_step(pixel_step), .x(x), .y(y), .visible(visible),
                    .hsync(hsync), .vsync(vsync), .frame_done(frame_done));
    always #5 clk = ~clk;

    task expect_time(input realtime got, input realtime want, input [8*24-1:0] what);
        if (got != want) begin
            if (errors < 5) $display("  %0s: %0.0f ns, expected %0.0f ns", what, got, want);
            errors = errors + 1;
        end
    endtask

    always @(negedge hsync) begin
        if (h_fall != 0) expect_time($realtime - h_fall, 32000, "line length");
        h_fall = $realtime;
        lines = lines + 1;
    end
    always @(posedge hsync) if (h_fall != 0) expect_time($realtime - h_fall, 3840, "hsync width");

    always @(negedge clk) if (pixel_step && visible) visible_pixels = visible_pixels + 1;

    always @(posedge vsync) if (v_fall != 0) expect_time($realtime - v_fall, 64000, "vsync width");
    always @(negedge vsync) begin
        if (v_fall != 0) begin
            expect_time($realtime - v_fall, 16800000, "frame length");
            if (lines != 525)             begin $display("  %0d lines, expected 525", lines); errors = errors + 1; end
            if (visible_pixels != 307200) begin $display("  %0d visible pixels, expected 307200", visible_pixels); errors = errors + 1; end
            if (errors == 0) $display("PASS: vga_timing_tb (one full frame, 59.5 per second)");
            else             $display("FAIL: vga_timing_tb (%0d errors)", errors);
            $finish;
        end
        v_fall = $realtime;
        lines = 0;
        visible_pixels = 0;
    end

    initial begin #32 rst = 0; end
    initial begin #40_000_000 $display("FAIL: vga_timing_tb (no vsync)"); $finish; end
endmodule
