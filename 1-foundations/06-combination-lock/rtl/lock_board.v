// The lock on the board: buttons in, a word on the display.
module lock_board #(
    parameter STABLE_CYCLES = 1_000_000,
    parameter SECOND        = 100_000_000,
    parameter DIGIT_CYCLES  = 100_000
) (
    input  wire        clk,
    input  wire        btnC,                          // reset
    input  wire        btnU, btnL, btnR, btnD,
    output wire [15:0] led,
    output wire [6:0]  seg,
    output wire        dp,
    output wire [3:0]  an
);
    wire rst, tick, open, alarm;
    wire [1:0] entered, mistakes;
    wire [3:0] pulse;
    synchronizer u_rst (.clk(clk), .async_in(btnC), .sync_out(rst));

    genvar b;
    wire [3:0] button = {btnU, btnL, btnR, btnD};
    generate
        for (b = 0; b < 4; b = b + 1) begin : buttons
            debouncer #(.STABLE_CYCLES(STABLE_CYCLES)) u_button (
                .clk(clk), .rst(rst), .button(button[b]), .level(), .pressed(pulse[b])
            );
        end
    endgenerate

    tick_generator #(.PERIOD(SECOND)) u_second (.clk(clk), .rst(rst), .tick(tick));

    lock_fsm u_lock (
        .clk(clk), .rst(rst), .tick(tick),
        .up(pulse[3]), .left(pulse[2]), .right(pulse[1]), .down(pulse[0]),
        .open(open), .alarm(alarm), .entered(entered), .mistakes(mistakes)
    );

    // Letters are just more segment patterns, {g,f,e,d,c,b,a} with 0 = lit.
    localparam [6:0] DASH = 7'b0111111, LOW = 7'b1110111,
                     O = 7'b1000000, P = 7'b0001100, E = 7'b0000110, N = 7'b0101011,
                     S = 7'b0010010, T = 7'b0000111;
    reg [27:0] word;
    always @(*) begin
        if (open)       word = {O, P, E, N};
        else if (alarm) word = {S, T, O, P};
        else case (entered)                           // a dash for each press so far
            2'd0: word = {LOW,  LOW,  LOW,  LOW};
            2'd1: word = {DASH, LOW,  LOW,  LOW};
            2'd2: word = {DASH, DASH, LOW,  LOW};
            2'd3: word = {DASH, DASH, DASH, LOW};
        endcase
    end

    seven_segment_driver #(.DIGIT_CYCLES(DIGIT_CYCLES)) u_display (
        .clk(clk), .rst(rst), .patterns(word), .points(4'b0000), .seg(seg), .dp(dp), .an(an)
    );

    assign led = {{14{alarm}}, mistakes};
endmodule
