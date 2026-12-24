// Scrolls a text across the display. The text and the font are both ROMs, and
// both come from files, so you can change the message without touching the code.
module scrolling_message #(
    parameter SCROLL_CYCLES = 30_000_000,    // 0.3 s per letter
    parameter DIGIT_CYCLES  = 100_000
) (
    input  wire       clk,
    input  wire       btnC,
    output wire [6:0] seg,
    output wire       dp,
    output wire [3:0] an
);
    wire rst, scroll;
    synchronizer u_rst (.clk(clk), .async_in(btnC), .sync_out(rst));
    tick_generator #(.PERIOD(SCROLL_CYCLES)) u_scroll (.clk(clk), .rst(rst), .tick(scroll));

    // A ROM is a memory that is never written. $readmemh fills it during
    // synthesis, and the contents become part of the bitstream.
    reg [7:0] message [0:31];                // 32 ASCII characters
    reg [6:0] font    [0:127];               // segment pattern for each of them
    initial begin
        $readmemh("message.mem", message);
        $readmemh("font.mem", font);
    end

    reg [4:0] start;                         // character shown on the leftmost digit
    always @(posedge clk) begin
        if (rst)         start <= 5'd0;
        else if (scroll) start <= start + 5'd1;
    end

    // One read port is enough: look up the four characters one after another.
    // Stage 1 reads the letter, stage 2 its pattern, stage 3 files it away.
    reg [1:0] slot, slot_1, slot_2;
    reg [6:0] letter;
    reg [6:0] pattern;
    reg [27:0] patterns;
    wire [4:0] position = start + {3'b000, slot};

    always @(posedge clk) begin
        if (rst) slot <= 2'd0;
        else     slot <= slot + 2'd1;

        letter  <= message[position][6:0];
        slot_1  <= slot;
        pattern <= font[letter];
        slot_2  <= slot_1;
        patterns[7 * (3 - slot_2) +: 7] <= pattern;      // slot 0 is the leftmost digit
    end

    seven_segment_driver #(.DIGIT_CYCLES(DIGIT_CYCLES)) u_display (
        .clk(clk), .rst(rst), .patterns(patterns), .points(4'b0000), .seg(seg), .dp(dp), .an(an)
    );
endmodule
