// Counts button presses twice: once properly and once without debouncing.
// On a real board the right-hand count goes up by one per press, while the
// left-hand count jumps by several.
module press_counter #(
    parameter STABLE_CYCLES = 1_000_000      // 10 ms at 100 MHz
) (
    input  wire        clk,
    input  wire        btnC,                 // reset
    input  wire        btnU,                 // count up
    input  wire        btnD,                 // count down
    output wire [15:0] led                   // [15:8] raw count, [7:0] clean count
);
    wire rst;
    synchronizer u_rst (.clk(clk), .async_in(btnC), .sync_out(rst));

    // The right way: synchronise, debounce, then take one pulse per press.
    wire up, down;
    debouncer #(.STABLE_CYCLES(STABLE_CYCLES)) u_up   (.clk(clk), .rst(rst), .button(btnU), .level(), .pressed(up));
    debouncer #(.STABLE_CYCLES(STABLE_CYCLES)) u_down (.clk(clk), .rst(rst), .button(btnD), .level(), .pressed(down));

    reg [7:0] clean_count;
    always @(posedge clk) begin
        if (rst)              clean_count <= 8'd0;
        else if (up && !down) clean_count <= clean_count + 8'd1;
        else if (down && !up) clean_count <= clean_count - 8'd1;
    end

    // For comparison: synchronised, but every bounce counts as a press.
    wire raw;
    reg  raw_before;
    reg  [7:0] raw_count;
    synchronizer u_raw (.clk(clk), .async_in(btnU), .sync_out(raw));
    always @(posedge clk) begin
        raw_before <= raw;
        if (rst)                     raw_count <= 8'd0;
        else if (raw && !raw_before) raw_count <= raw_count + 8'd1;    // rising edge
    end

    assign led = {raw_count, clean_count};
endmodule
