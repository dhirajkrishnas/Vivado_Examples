// An 8-bit calculator with eight operations. All inputs are unsigned.
module calculator_alu (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire [2:0] op,
    output reg  [7:0] result,
    output reg        carry,    // ADD went past 255, or SUBTRACT went below 0
    output wire       zero
);
    localparam [2:0] ADD        = 3'd0,
                     SUBTRACT   = 3'd1,
                     SMALLER    = 3'd2,
                     LARGER     = 3'd3,
                     DIFFERENCE = 3'd4,   // distance between a and b, never negative
                     AVERAGE    = 3'd5,   // rounded down
                     MIRROR     = 3'd6,   // the bits of a in reverse order
                     COUNT_ONES = 3'd7;   // how many bits of a are 1

    wire [8:0] total   = a + b;       // nine bits, so the carry is not lost
    wire [8:0] minus   = a - b;       // bit 8 is 1 when b is larger
    wire       a_wins  = ~minus[8];

    always @(*) begin
        // Give every output a value first. If any path through this block left
        // one unassigned, it would have to remember its old value, and Vivado
        // would build a latch.
        result = 8'd0;
        carry  = 1'b0;

        case (op)
            ADD:        {carry, result} = total;
            SUBTRACT:   {carry, result} = minus;
            SMALLER:    result = a_wins ? b : a;
            LARGER:     result = a_wins ? a : b;
            DIFFERENCE: result = a_wins ? minus[7:0] : b - a;
            AVERAGE:    result = total[8:1];
            MIRROR:     result = {a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]};
            COUNT_ONES: result = a[0] + a[1] + a[2] + a[3] + a[4] + a[5] + a[6] + a[7];
        endcase
    end

    assign zero = (result == 8'd0);
endmodule
