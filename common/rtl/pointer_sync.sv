`timescale 1ns / 1ps
// Brings a Gray-coded pointer into another clock with two registers per bit.
//
// In simulation, registers never go metastable: a crossing that is broken in
// hardware looks perfect. So this one plays dice. If a bit changed less than 1 ns
// before the clock edge, simulation picks the old or the new value at random, for
// every bit separately. That is what a real chip does.
module pointer_sync #(
    parameter int WIDTH = 5
) (
    input  logic             clk,
    input  logic             rst,
    input  logic [WIDTH-1:0] async_in,
    output logic [WIDTH-1:0] sync_out
);
    (* ASYNC_REG = "TRUE" *) logic [WIDTH-1:0] meta, stable;
    assign sync_out = stable;

`ifdef SYNTHESIS
    always_ff @(posedge clk) begin
        if (rst) {stable, meta} <= '0;
        else     {stable, meta} <= {meta, async_in};
    end
`else
    logic [WIDTH-1:0] a_moment_ago;
    logic [WIDTH-1:0] dice;
    always @(async_in) a_moment_ago <= #1 async_in;

    always @(posedge clk) begin
        dice = WIDTH'($urandom);
        if (rst) {stable, meta} <= '0;
        else     {stable, meta} <= {meta, (async_in & dice) | (a_moment_ago & ~dice)};
    end
`endif
endmodule
