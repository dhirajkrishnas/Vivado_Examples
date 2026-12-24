// Stopwatch from 00.00 to 99.99 seconds.
module stopwatch #(
    parameter HUNDREDTH     = 1_000_000,    // clock cycles in 10 ms
    parameter STABLE_CYCLES = 1_000_000,
    parameter DIGIT_CYCLES  = 100_000
) (
    input  wire       clk,
    input  wire       btnC,                 // back to zero, stopped
    input  wire       btnU,                 // start / stop
    output wire [6:0] seg,
    output wire       dp,
    output wire [3:0] an
);
    wire rst, start_stop, tick;
    synchronizer u_rst (.clk(clk), .async_in(btnC), .sync_out(rst));
    debouncer #(.STABLE_CYCLES(STABLE_CYCLES)) u_button (
        .clk(clk), .rst(rst), .button(btnU), .level(), .pressed(start_stop)
    );

    reg running;
    always @(posedge clk) begin
        if (rst)             running <= 1'b0;
        else if (start_stop) running <= ~running;
    end

    tick_generator #(.PERIOD(HUNDREDTH)) u_tick (.clk(clk), .rst(rst), .tick(tick));

    wire [15:0] value;
    bcd_counter #(.DIGITS(4)) u_count (.clk(clk), .rst(rst), .enable(tick && running), .value(value));

    // One decoder per digit; the driver takes turns showing them.
    wire [27:0] patterns;
    genvar d;
    generate
        for (d = 0; d < 4; d = d + 1) begin : digit
            hex_to_seven_segment u_hex (.hex(value[4*d +: 4]), .segments(patterns[7*d +: 7]));
        end
    endgenerate

    seven_segment_driver #(.DIGIT_CYCLES(DIGIT_CYCLES)) u_display (
        .clk(clk), .rst(rst), .patterns(patterns), .points(4'b0100),   // point after the seconds
        .seg(seg), .dp(dp), .an(an)
    );
endmodule
