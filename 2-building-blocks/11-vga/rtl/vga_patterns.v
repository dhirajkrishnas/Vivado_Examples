// Works out the colour of one pixel from its position. There is no picture in
// any memory: the picture IS this logic.
//
// x and y must stay the same for four clock cycles, and rgb is right in the last
// two of them. That leaves time to do the calculation in steps.
module vga_patterns (
    input  wire        clk,
    input  wire [1:0]  select,
    input  wire [9:0]  x,
    input  wire [9:0]  y,
    input  wire [9:0]  time_step,    // goes up by one per frame, for movement
    output reg  [11:0] rgb           // four bits each of red, green and blue
);
    // Distance from the centre, squared. All pixels with the same value lie on a circle.
    // Step 1 subtracts, step 2 multiplies, and the rest follows after that.
    reg signed [10:0] dx, dy;
    reg signed [21:0] dx2, dy2;
    always @(posedge clk) begin
        dx  <= $signed({1'b0, x}) - 11'sd320;
        dy  <= $signed({1'b0, y}) - 11'sd240;
        dx2 <= dx * dx;
        dy2 <= dy * dy;
    end
    wire [21:0] radius2 = dx2 + dy2;
    wire [7:0]  ring    = radius2[16:9] - {time_step[6:0], 1'b0};

    always @(*) begin
        case (select)
            2'd0: rgb = {{4{x[8]}}, {4{x[7]}}, {4{x[6]}}};                 // eight colours, then the first two again
            2'd1: rgb = (x[5] ^ y[5]) ? 12'hFFF : 12'h024;                 // chessboard
            2'd2: rgb = {x[8:5], y[8:5], ~x[8:5]};                         // colour gradient
            2'd3: rgb = {ring[7:4], 2'b00, ring[7:6], ~ring[7:4]};         // moving rings
        endcase
    end
endmodule
