// A test card at 800 x 600. Everything after the MMCM runs at 40 MHz.
//
//   sw[0]=0: colour bars inside a white frame    sw[0]=1: fine checkerboard
module screen_board (
    input  wire       clk,          // 100 MHz; only the MMCM uses it
    input  wire       btnC,
    input  wire [0:0] sw,
    output reg  [3:0] vgaRed,
    output reg  [3:0] vgaGreen,
    output reg  [3:0] vgaBlue,
    output reg        Hsync,
    output reg        Vsync,
    output wire [0:0] led           // lit while the MMCM is locked
);
    wire clk_40, locked, rst, checker_mode;
    wire [10:0] x;
    wire [9:0]  y;
    wire visible, h, v;

    pixel_clock   u_clock (.clk_in(clk), .clk_40(clk_40), .locked(locked));
    reset_release u_reset (.clk(clk_40), .async_rst(~locked | btnC), .rst(rst));
    synchronizer  u_sync  (.clk(clk_40), .async_in(sw[0]), .sync_out(checker_mode));
    svga_timing   u_timing (.clk_40(clk_40), .rst(rst), .x(x), .y(y), .visible(visible), .hsync(h), .vsync(v));

    assign led[0] = locked;

    wire frame = (x == 11'd0) || (x == 11'd799) || (y == 10'd0) || (y == 10'd599);
    wire [2:0] bar = ~x[9:7];                   // 128 pixels each, brightest first
    reg  [11:0] colour;

    always @(*) begin
        if (!visible)          colour = 12'h000;
        else if (frame)        colour = 12'hFFF;
        else if (checker_mode) colour = {12{x[0] ^ y[0]}};
        else                   colour = {{4{bar[1]}}, {4{bar[2]}}, {4{bar[0]}}};
    end

    // Colour and sync go through the same number of registers, so they stay lined up.
    always @(posedge clk_40) begin
        {vgaRed, vgaGreen, vgaBlue} <= colour;
        Hsync <= h;
        Vsync <= v;
    end
endmodule
