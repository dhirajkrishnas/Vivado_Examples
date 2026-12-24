`timescale 1ns / 1ps
// A testbench is a module with no ports. It pretends to be the outside world:
// it drives the design's inputs and checks its outputs.
module switches_to_leds_tb;
    reg  [15:0] sw;    // we drive inputs, so they are reg
    wire [15:0] led;   // the design drives outputs, so they are wire
    integer i;
    integer errors;

    switches_to_leds dut (.sw(sw), .led(led));   // dut = "design under test"

    initial begin
        errors = 0;
        // Turn on one switch at a time. This finds swapped or missing wires.
        for (i = 0; i < 16; i = i + 1) begin
            sw = 16'd1 << i;
            #10;                                 // wait 10 ns, then look
            if (led !== sw) begin                // !== also catches x and z
                $display("  sw=%b gave led=%b", sw, led);
                errors = errors + 1;
            end
        end
        if (errors == 0) $display("PASS: switches_to_leds_tb (16 patterns)");
        else             $display("FAIL: switches_to_leds_tb (%0d errors)", errors);
        $finish;
    end
endmodule
