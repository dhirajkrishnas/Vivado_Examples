// The chaser at a speed people can see. Every register uses the same 100 MHz
// clock; the tick only says in which cycles the chaser may move.
module chaser_board #(
    parameter STEP_CYCLES = 2_500_000     // 25 ms at 100 MHz
) (
    input  wire        clk,
    input  wire        btnC,              // reset
    input  wire [1:0]  sw,                // sw[0] = pause, sw[1] = slow
    output wire [15:0] led
);
    wire rst, pause, slow, tick;
    synchronizer #(.WIDTH(3)) u_sync (.clk(clk), .async_in({btnC, sw}), .sync_out({rst, slow, pause}));

    tick_generator #(.PERIOD(STEP_CYCLES)) u_tick (.clk(clk), .rst(rst), .tick(tick));

    // In slow mode, use only every fourth tick.
    reg [1:0] skipped;
    always @(posedge clk) begin
        if (rst)       skipped <= 2'd0;
        else if (tick) skipped <= skipped + 2'd1;
    end
    wire step = tick && !pause && (!slow || skipped == 2'd3);

    led_chaser u_chaser (.clk(clk), .rst(rst), .step(step), .led(led));
endmodule
