`timescale 1ns / 1ps
// Measures the brightness of all sixteen LEDs at several moments of the wave.
// The wave is held still while measuring: a step takes 2048 cycles here and a
// measurement takes 256.
module light_wave_tb;
    localparam STEP = 2048;
    reg clk = 0, btnC = 1;
    reg [0:0] sw = 0;
    wire [15:0] led;
    integer on [0:15];
    integer s, i, c, angle, level, want, errors = 0;

    light_wave #(.STEP_CYCLES(STEP)) dut (.clk(clk), .btnC(btnC), .sw(sw), .led(led));
    always #5 clk = ~clk;

    initial begin
        repeat (6) @(negedge clk);
        btnC = 0;
        repeat (20) @(negedge clk);
        for (s = 0; s < 80; s = s + 1) begin
            sw = (s >= 60);                                  // the last few without correction
            repeat (20) @(negedge clk);
            for (i = 0; i < 16; i = i + 1) on[i] = 0;
            for (c = 0; c < 256; c = c + 1) begin
                @(negedge clk);
                for (i = 0; i < 16; i = i + 1) on[i] = on[i] + led[i];
            end
            for (i = 0; i < 16; i = i + 1) begin
                angle = (s - 32 * i + 512) % 512;
                level = (angle < 256) ? angle : 511 - angle;
                want  = sw[0] ? level : level * level / 256;
                if (on[i] !== want) begin              // !== also catches unknown (x)
                    if (errors < 5) $display("  step %0d LED %0d: brightness %0d, expected %0d", s, i, on[i], want);
                    errors = errors + 1;
                end
            end
            repeat (STEP - 276) @(negedge clk);
        end
        if (errors == 0) $display("PASS: light_wave_tb (1280 brightness readings)");
        else             $display("FAIL: light_wave_tb (%0d errors)", errors);
        $finish;
    end
endmodule
