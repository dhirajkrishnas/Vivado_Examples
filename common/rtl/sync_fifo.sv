// A queue: bytes come out in the order they went in.
//
// Both sides use the same valid/ready handshake as AXI. A word moves in every
// cycle where valid and ready are both 1. The oldest word is always visible on
// out_data while out_valid is 1 ("first-word fall-through").
module sync_fifo #(
    parameter int WIDTH = 8,
    parameter int DEPTH = 16                  // must be a power of two
) (
    input  logic             clk,
    input  logic             rst,

    input  logic [WIDTH-1:0] in_data,
    input  logic             in_valid,
    output logic             in_ready,        // 0 when full

    output logic [WIDTH-1:0] out_data,
    output logic             out_valid,       // 0 when empty
    input  logic             out_ready,

    output logic [$clog2(DEPTH):0] count
);
    localparam int AW = $clog2(DEPTH);

    logic [WIDTH-1:0] memory [DEPTH];

    // The pointers have one bit more than an address needs. When the addresses
    // match, that extra bit tells "full" (one lap ahead) from "empty" (same lap).
    logic [AW:0] write_ptr, read_ptr;

    wire push = in_valid  && in_ready;
    wire pop  = out_valid && out_ready;

    assign count     = write_ptr - read_ptr;
    assign out_valid = (write_ptr != read_ptr);
    assign in_ready  = !(write_ptr[AW-1:0] == read_ptr[AW-1:0] && write_ptr[AW] != read_ptr[AW]);
    assign out_data  = memory[read_ptr[AW-1:0]];

    always_ff @(posedge clk) begin
        if (push) memory[write_ptr[AW-1:0]] <= in_data;     // no reset, so it can be LUT RAM
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            write_ptr <= '0;
            read_ptr  <= '0;
        end else begin
            if (push) write_ptr <= write_ptr + 1'b1;
            if (pop)  read_ptr  <= read_ptr + 1'b1;
        end
    end
endmodule
