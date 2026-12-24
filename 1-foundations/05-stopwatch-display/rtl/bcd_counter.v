// Counts in decimal, one 4-bit group per digit ("binary-coded decimal"), so the
// digits can go straight to a display without any division.
module bcd_counter #(
    parameter DIGITS = 4
) (
    input  wire                clk,
    input  wire                rst,
    input  wire                enable,
    output reg  [4*DIGITS-1:0] value
);
    // First work out what comes next. This part is plain logic with no memory:
    // it ripples through the digits from right to left, and uses = because each
    // step needs the result of the one before.
    reg [4*DIGITS-1:0] next;
    reg carry;                      // "every digit to the right of this one is 9"
    integer i;

    always @(*) begin
        next  = value;
        carry = enable;
        for (i = 0; i < DIGITS; i = i + 1) begin
            if (carry) next[4*i +: 4] = (value[4*i +: 4] == 4'd9) ? 4'd0 : value[4*i +: 4] + 4'd1;
            carry = carry && (value[4*i +: 4] == 4'd9);
        end
    end

    // Then store it. This part is a register and uses <=.
    always @(posedge clk) begin
        if (rst) value <= {4*DIGITS{1'b0}};
        else     value <= next;
    end
endmodule
