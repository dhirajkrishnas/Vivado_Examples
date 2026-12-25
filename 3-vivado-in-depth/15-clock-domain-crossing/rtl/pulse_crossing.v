// Carries a one-cycle pulse to another clock.
//
// A pulse can be too short for a slower clock to see. So it is sent as a change of
// level instead: every pulse flips "toggle", and the other side looks for flips.
// Leave at least three cycles of the slower clock between two pulses.
//
// The reset does not touch "toggle". Setting it back to 0 could itself be a flip, and
// the other side would see a pulse that nobody sent. It gets its first value when the
// chip is configured.
module pulse_crossing (
    input  wire from_clk,
    input  wire from_rst,
    input  wire pulse_in,
    input  wire to_clk,
    output wire pulse_out
);
    reg toggle      = 1'b0;
    reg seen_before = 1'b0;
    wire seen;

    always @(posedge from_clk) begin
        if (pulse_in && !from_rst) toggle <= ~toggle;
    end

    synchronizer u_sync (.clk(to_clk), .async_in(toggle), .sync_out(seen));

    always @(posedge to_clk) seen_before <= seen;
    assign pulse_out = seen ^ seen_before;
endmodule
