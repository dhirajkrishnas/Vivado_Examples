// Sends an endless row of numbers that look random, and checks what comes back. Each
// number follows from the one before. So the checker needs no copy of the sender, and
// notices a wrong word as well as a missing one.
module link_tester #(
    parameter int WIDTH = 32
) (
    input  logic             clk,
    input  logic             rst,
    output logic [WIDTH-1:0] tx_data,
    output logic             tx_valid,
    input  logic             tx_ready,
    input  logic [WIDTH-1:0] rx_data,
    input  logic             rx_valid,
    output logic [31:0]      received,
    output logic [31:0]      errors
);
    // x -> 5x + 13 visits every number before it repeats. (It is enough that the factor
    // minus 1 is a multiple of 4, and that the second number is odd.)
    function automatic logic [WIDTH-1:0] next(input logic [WIDTH-1:0] x);
        return (x << 2) + x + WIDTH'(13);
    endfunction

    always_ff @(posedge clk) begin
        tx_valid <= !rst;
        if (rst)                       tx_data <= '0;
        else if (tx_valid && tx_ready) tx_data <= next(tx_data);
    end

    logic [WIDTH-1:0] got, want;
    logic             check, wrong, known;
    always_ff @(posedge clk) begin
        got   <= rx_data;
        check <= rx_valid && !rst;
        if (check) want <= next(got);
        wrong <= check && known && (got != want);
        if (rst) begin
            known    <= 1'b0;
            received <= '0;
            errors   <= '0;
        end else begin
            if (check)                 known    <= 1'b1;       // the first word can be anything
            if (check)                 received <= received + 1'b1;
            if (wrong && errors != '1) errors   <= errors + 1'b1;
        end
    end
endmodule
