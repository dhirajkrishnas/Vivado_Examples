// The picture: 80 x 60 blocks of 8 x 8 pixels, 4 bits of colour each. The
// processor writes on one side, and the monitor side reads all the time.
module screen_memory (
    input  logic        clk,
    input  logic        write,
    input  logic [12:0] write_addr,                 // line * 80 + column
    input  logic [3:0]  write_colour,
    input  logic [9:0]  x, y,                       // the pixel being drawn
    output logic [11:0] rgb                         // two cycles later
);
    (* ram_style = "block" *) logic [3:0] blocks [4800];
    initial for (int i = 0; i < 4800; i++) blocks[i] = '0;

    logic [12:0] read_addr;
    logic [3:0]  colour;
    always_comb read_addr = 13'(y[8:3]) * 13'd80 + 13'(x[9:3]);

    always_ff @(posedge clk) begin
        if (write) blocks[write_addr] <= write_colour;
        colour <= blocks[read_addr];
    end

    always_ff @(posedge clk) begin
        case (colour)                               // red, green, blue
            4'd0:    rgb <= 12'h012;                // background
            4'd1:    rgb <= 12'h345;                // wall
            4'd2:    rgb <= 12'h2C4;                // snake
            4'd3:    rgb <= 12'hAF6;                // its head
            4'd4:    rgb <= 12'hF43;                // food
            4'd5:    rgb <= 12'hFFF;                // digits
            4'd6:    rgb <= 12'h123;                // chequered floor
            default: rgb <= 12'hFC0;
        endcase
    end
endmodule
