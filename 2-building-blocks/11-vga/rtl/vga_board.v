// Four test pictures for a VGA monitor; the switches choose one.
module vga_board (
    input  wire       clk,
    input  wire       btnC,
    input  wire [1:0] sw,
    output reg  [3:0] vgaRed,
    output reg  [3:0] vgaGreen,
    output reg  [3:0] vgaBlue,
    output reg        Hsync,
    output reg        Vsync
);
    wire rst;
    wire [1:0] select;
    synchronizer #(.WIDTH(3)) u_sync (.clk(clk), .async_in({btnC, sw}), .sync_out({rst, select}));

    wire pixel_step, visible, sync_h, sync_v, frame_done;
    wire [9:0] x, y;
    vga_timing u_timing (
        .clk(clk), .rst(rst), .pixel_step(pixel_step), .x(x), .y(y),
        .visible(visible), .hsync(sync_h), .vsync(sync_v), .frame_done(frame_done)
    );

    reg [9:0] time_step;
    always @(posedge clk) begin
        if (rst)             time_step <= 10'd0;
        else if (frame_done) time_step <= time_step + 10'd1;
    end

    wire [11:0] rgb;
    vga_patterns u_patterns (.clk(clk), .select(select), .x(x), .y(y), .time_step(time_step), .rgb(rgb));

    // Colour and sync go through registers together, so they reach the monitor
    // at the same moment. Outside the visible area the colour must be black.
    always @(posedge clk) begin
        if (rst) begin
            {vgaRed, vgaGreen, vgaBlue} <= 12'd0;
            Hsync <= 1'b1;
            Vsync <= 1'b1;
        end else if (pixel_step) begin
            {vgaRed, vgaGreen, vgaBlue} <= visible ? rgb : 12'd0;
            Hsync <= sync_h;
            Vsync <= sync_v;
        end
    end
endmodule
