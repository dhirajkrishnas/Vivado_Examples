// PLANTED BUG. The tests must fail with this file.
module bcd_counter #(
    parameter DIGITS = 4
) (
    input  wire                clk,
    input  wire                rst,
    input  wire                enable,
    output reg  [4*DIGITS-1:0] value
);
    reg [4*DIGITS-1:0] next;
    reg carry;
    integer i;

    always @(*) begin
        next  = value;
        carry = enable;
        for (i = 0; i < DIGITS; i = i + 1) begin
            if (carry) next[4*i +: 4] = (value[4*i +: 4] == 4'd9) ? 4'd0 : value[4*i +: 4] + 4'd1;
            carry = enable && (value[4*i +: 4] == 4'd9);
        end
    end

    always @(posedge clk) begin
        if (rst) value <= {4*DIGITS{1'b0}};
        else     value <= next;
    end
endmodule
