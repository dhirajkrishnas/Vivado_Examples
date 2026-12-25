// Sends one line of text when the test is finished. It looks like this (made-up numbers):
//
//   W 01327000 R 0115CA00 J 02A0D211 E 00000000
//
// The numbers are clock cycles for writing, reading and jumping, and the errors.
module report_sender #(
    parameter int CLKS_PER_BIT = 705          // 81.25 MHz / 115,200 baud
) (
    input  logic        clk,
    input  logic        rst,
    input  logic        go,
    input  logic [31:0] numbers [4],
    output logic        line
);
    localparam int LAST = 45;                 // 4 x 11 letters, then CR and LF
    localparam logic [7:0] NAMES [4] = '{"W", "R", "J", "E"};

    logic [5:0] position;                     // in the line of text
    logic [1:0] field;                        // which of the four numbers
    logic [3:0] column;                       // 0 to 10 within "W 0104A2F0 "
    logic       sending, ready;
    logic [7:0] letter;
    logic [31:0] number;
    logic [3:0]  digit;

    assign number = numbers[field];
    assign digit  = number[4 * (9 - column) +: 4];
    always_comb begin
        if (position == 6'(LAST - 1))               letter = 8'h0D;
        else if (position == 6'(LAST))              letter = 8'h0A;
        else if (column == 4'd0)                    letter = NAMES[field];
        else if (column == 4'd1 || column == 4'd10) letter = " ";
        else                                        letter = (digit < 4'd10) ? "0" + 8'(digit) : "A" + 8'(digit) - 8'd10;
    end

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (.clk, .rst, .data(letter), .valid(sending), .ready, .line);

    logic go_before;
    always_ff @(posedge clk) begin
        go_before <= go;
        if (rst) begin
            sending   <= 1'b0;
            go_before <= 1'b0;
            {position, field, column} <= '0;
        end else if (go && !go_before) begin
            sending <= 1'b1;
            {position, field, column} <= '0;
        end else if (sending && ready) begin
            position <= position + 1'b1;
            column   <= (column == 4'd10) ? 4'd0 : column + 1'b1;
            if (column == 4'd10) field <= field + 1'b1;
            if (position == 6'(LAST)) sending <= 1'b0;
        end
    end
endmodule
