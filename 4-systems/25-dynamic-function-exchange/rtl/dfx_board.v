// The part that never stops. It counts the seconds since the last reset on the four
// left LEDs. The twelve others belong to "effect", which can be exchanged while
// everything else keeps running.
module dfx_board #(
    parameter STEP_CYCLES = 10_000_000        // 0.1 s
) (
    input  wire        clk,
    input  wire        btnC,
    input  wire [0:0]  sw,                    // sw[0]=1 while the effect is being exchanged
    output reg  [15:0] led
);
    wire rst, exchanging, step;
    synchronizer #(.WIDTH(2)) u_sync (.clk(clk), .async_in({btnC, sw[0]}), .sync_out({rst, exchanging}));
    tick_generator #(.PERIOD(STEP_CYCLES)) u_step (.clk(clk), .rst(rst), .tick(step));

    reg [3:0] tenths, seconds;
    always @(posedge clk) begin
        if (rst) begin
            tenths  <= 4'd0;
            seconds <= 4'd0;
        end else if (step) begin
            tenths <= (tenths == 4'd9) ? 4'd0 : tenths + 4'd1;
            if (tenths == 4'd9) seconds <= seconds + 4'd1;
        end
    end

    // While its logic is being replaced, the outputs of "effect" can do anything. So
    // the border is closed: nothing it says gets out, and it starts again from reset.
    wire [11:0] light;
    effect u_effect (.clk(clk), .rst(rst | exchanging), .step(step), .light(light));

    always @(posedge clk) led <= {seconds, exchanging ? 12'd0 : light};
endmodule
