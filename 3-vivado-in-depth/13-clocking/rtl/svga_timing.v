// Timing for an 800 x 600 picture. The clock is the pixel clock, so there is no
// "pixel_step" as in lesson 11: every cycle is a new pixel.
//
//              visible   front porch   sync   back porch   total
//   pixels         800            40    128           88    1056
//   lines          600             1      4           23     628
//
// 40 MHz / 1056 / 628 = 60.3 pictures a second. Sync pulses are active high.
module svga_timing (
    input  wire        clk_40,
    input  wire        rst,
    output reg  [10:0] x,
    output reg  [9:0]  y,
    output wire        visible,
    output wire        hsync,
    output wire        vsync
);
    wire last_x = (x == 11'd1055);
    wire last_y = (y == 10'd627);

    always @(posedge clk_40) begin
        if (rst) begin
            x <= 11'd0;
            y <= 10'd0;
        end else begin
            x <= last_x ? 11'd0 : x + 11'd1;
            if (last_x) y <= last_y ? 10'd0 : y + 10'd1;
        end
    end

    assign visible = (x < 11'd800) && (y < 10'd600);
    assign hsync   = (x >= 11'd840) && (x < 11'd968);
    assign vsync   = (y >= 10'd601) && (y < 10'd605);
endmodule
