// HOW NOT TO DO IT. This works in simulation, and probably on the board, but it
// makes a second clock out of an ordinary register. Vivado is never told about
// that clock, so it does not check the timing of anything that uses it.
// Build it to see the lesson's checks complain.
module chaser_divided_clock #(
    parameter HALF_PERIOD = 1_250_000
) (
    input  wire        clk,
    input  wire        btnC,
    input  wire [1:0]  sw,
    output wire [15:0] led
);
    reg [20:0] count = 21'd0;
    reg slow_clk = 1'b0;

    always @(posedge clk) begin
        if (count == HALF_PERIOD - 1) begin
            count    <= 21'd0;
            slow_clk <= ~slow_clk;
        end else begin
            count <= count + 21'd1;
        end
    end

    led_chaser u_chaser (.clk(slow_clk), .rst(btnC), .step(~sw[0]), .led(led));
endmodule
