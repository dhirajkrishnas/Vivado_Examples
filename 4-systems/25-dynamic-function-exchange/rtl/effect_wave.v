// One of two modules that can take the same place in the chip: a light that runs
// back and forth. Both must have the same name and the same ports.
module effect (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output wire [11:0] light
);
    reg [4:0] position;                       // 0 to 21: up and down again
    always @(posedge clk) begin
        if (rst)       position <= 5'd0;
        else if (step) position <= (position == 5'd21) ? 5'd0 : position + 5'd1;
    end
    assign light = 12'd1 << ((position > 5'd11) ? 5'd22 - position : position);
endmodule
