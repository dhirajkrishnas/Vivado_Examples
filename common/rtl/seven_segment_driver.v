// Drives all four digits of the Basys 3 display.
//
// The digits share their segment wires, so only one can be lit at a time. This
// switches between them once per DIGIT_CYCLES, too fast for the eye to notice.
module seven_segment_driver #(
    parameter DIGIT_CYCLES = 100_000   // 1 ms per digit: the display repeats at 250 Hz
) (
    input  wire        clk,
    input  wire        rst,
    input  wire [27:0] patterns,   // four 7-bit patterns; [6:0] is the rightmost digit
    input  wire [3:0]  points,     // 1 lights that digit's decimal point
    output reg  [6:0]  seg,        // active low
    output reg         dp,         // active low
    output reg  [3:0]  an          // active low, one digit at a time
);
    wire next_digit;
    tick_generator #(.PERIOD(DIGIT_CYCLES)) u_tick (.clk(clk), .rst(rst), .tick(next_digit));

    reg [1:0] digit;
    always @(posedge clk) begin
        if (rst)             digit <= 2'd0;
        else if (next_digit) digit <= digit + 2'd1;
    end

    // Registered outputs, so all twelve pins change on the same clock edge.
    always @(posedge clk) begin
        if (rst) begin
            seg <= 7'b1111111;
            dp  <= 1'b1;
            an  <= 4'b1111;
        end else begin
            seg <= patterns[7*digit +: 7];
            dp  <= ~points[digit];
            an  <= ~(4'b0001 << digit);
        end
    end
endmodule
