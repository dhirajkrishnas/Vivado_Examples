// Timing for a 640 x 480 picture, 60 times a second.
//
// The monitor draws from left to right and top to bottom. Around the visible
// picture it needs some dark time, with a sync pulse in it, to get ready for
// the next line or the next picture:
//
//              visible   front porch   sync   back porch   total
//   pixels         640            16     96           48     800
//   lines          480            10      2           33     525
//
// 800 x 525 x 60 is about 25 million pixels a second: one per four cycles of
// the 100 MHz clock. (The standard says 25.175; monitors accept 25.)
module vga_timing (
    input  wire       clk,
    input  wire       rst,
    output wire       pixel_step,     // 1 in the last cycle of every pixel
    output reg  [9:0] x,
    output reg  [9:0] y,
    output wire       visible,
    output wire       hsync,          // active low
    output wire       vsync,          // active low
    output wire       frame_done      // one-cycle pulse after the last visible line
);
    reg [1:0] quarter;
    assign pixel_step = (quarter == 2'd3);

    wire last_x = (x == 10'd799);
    wire last_y = (y == 10'd524);

    always @(posedge clk) begin
        if (rst) begin
            quarter <= 2'd0;
            x       <= 10'd0;
            y       <= 10'd0;
        end else begin
            quarter <= quarter + 2'd1;
            if (pixel_step) begin
                x <= last_x ? 10'd0 : x + 10'd1;
                if (last_x) y <= last_y ? 10'd0 : y + 10'd1;
            end
        end
    end

    assign visible    = (x < 10'd640) && (y < 10'd480);
    assign hsync      = ~((x >= 10'd656) && (x < 10'd752));
    assign vsync      = ~((y >= 10'd490) && (y < 10'd492));
    assign frame_done = pixel_step && last_x && (y == 10'd479);
endmodule
