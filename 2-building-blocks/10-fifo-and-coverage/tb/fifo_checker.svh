// Rules that must hold in every cycle, whoever is using the FIFO. "bind" below
// attaches them to every sync_fifo in the simulation without editing its code.
module fifo_checker #(
    parameter int WIDTH = 8,
    parameter int DEPTH = 16
) (
    input logic clk, rst,
    input logic [WIDTH-1:0] in_data, out_data,
    input logic in_valid, in_ready, out_valid, out_ready,
    input logic [$clog2(DEPTH):0] count
);
    // The standard lets you name the clock once, with "default clocking", but XSim
    // cannot use it for $past and $stable, so every rule spells it out.
    // "disable iff (rst)" switches a rule off during reset.
    // |->  means "in the same cycle";  |=>  means "in the next cycle".
    never_too_full: assert property (@(posedge clk) disable iff (rst)
        count <= DEPTH) else $error("count is above DEPTH");
    full_refuses: assert property (@(posedge clk) disable iff (rst)
        count == DEPTH |-> !in_ready) else $error("accepted a word while full");
    empty_is_silent: assert property (@(posedge clk) disable iff (rst)
        count == 0 |-> !out_valid) else $error("offered a word while empty");

    // Once a word is offered, it must stay until somebody takes it.
    offer_is_kept: assert property (@(posedge clk) disable iff (rst)
        out_valid && !out_ready |=> out_valid && $stable(out_data)) else $error("withdrew an offered word");

    // Every accepted write adds one word and every read removes one.
    count_goes_up: assert property (@(posedge clk) disable iff (rst)
        in_valid && in_ready && !(out_valid && out_ready) |=> count == $past(count) + 1) else $error("lost a write");
    count_goes_down: assert property (@(posedge clk) disable iff (rst)
        out_valid && out_ready && !(in_valid && in_ready) |=> count == $past(count) - 1) else $error("lost a read");
endmodule

bind sync_fifo fifo_checker #(.WIDTH(WIDTH), .DEPTH(DEPTH)) u_checker (.*);
