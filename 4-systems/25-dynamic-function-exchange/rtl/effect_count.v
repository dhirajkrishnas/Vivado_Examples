// The other one: a binary counter.
module effect (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output wire [11:0] light
);
    reg [11:0] count;
    always @(posedge clk) begin
        if (rst)       count <= 12'd0;
        else if (step) count <= count + 12'd1;
    end
    assign light = count;
endmodule
