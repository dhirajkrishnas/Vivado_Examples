// PLANTED BUG. The tests must fail with this file.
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
    wire last_y = (y == 10'd525);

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
