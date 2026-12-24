// Brings signals from outside the chip, or from another clock, into this clock.
//
// The first register may go metastable when its input changes too close to the
// clock edge. The second gives it a full clock period to settle.
// ASYNC_REG tells Vivado to place the two side by side, which maximises that time.
//
// Use one bit per independent signal. It does NOT keep the bits of a bus
// together; lesson 15 shows what to do for that.
module synchronizer #(
    parameter WIDTH = 1
) (
    input  wire             clk,
    input  wire [WIDTH-1:0] async_in,
    output wire [WIDTH-1:0] sync_out
);
    (* ASYNC_REG = "TRUE" *) reg [WIDTH-1:0] meta   = {WIDTH{1'b0}};
    (* ASYNC_REG = "TRUE" *) reg [WIDTH-1:0] stable = {WIDTH{1'b0}};

    always @(posedge clk) begin
        meta   <= async_in;
        stable <= meta;
    end

    assign sync_out = stable;
endmodule
