// Turns a noisy push button into one clean level and one-cycle pulses.
//
// A button's contacts bounce for a few milliseconds, so the raw input flickers.
// The output only follows once the input has disagreed with it for
// STABLE_CYCLES cycles in a row. Lesson 04 builds this step by step.
module debouncer #(
    parameter STABLE_CYCLES = 1_000_000   // 10 ms at 100 MHz. Must be at least 2.
) (
    input  wire clk,
    input  wire rst,
    input  wire button,     // straight from the pin
    output reg  level,      // clean button level
    output reg  pressed     // one-cycle pulse when level goes from 0 to 1
);
    localparam WIDTH = $clog2(STABLE_CYCLES);
    localparam [WIDTH-1:0] LAST = STABLE_CYCLES - 1;

    wire button_sync;
    synchronizer u_sync (.clk(clk), .async_in(button), .sync_out(button_sync));

    reg [WIDTH-1:0] count;

    always @(posedge clk) begin
        pressed <= 1'b0;
        if (rst) begin
            level <= 1'b0;
            count <= {WIDTH{1'b0}};
        end else if (button_sync == level) begin
            count <= {WIDTH{1'b0}};          // no disagreement: start again
        end else if (count == LAST) begin
            level   <= button_sync;          // stable for long enough: accept it
            pressed <= button_sync;
            count   <= {WIDTH{1'b0}};
        end else begin
            count <= count + 1'b1;
        end
    end
endmodule
