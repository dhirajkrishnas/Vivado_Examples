// PLANTED BUG. The tests must fail with this file.
module async_fifo #(
    parameter int WIDTH = 8,
    parameter int DEPTH = 16                  // must be a power of two
) (
    input  logic             wr_clk,
    input  logic             wr_rst,
    input  logic [WIDTH-1:0] in_data,
    input  logic             in_valid,
    output logic             in_ready,

    input  logic             rd_clk,
    input  logic             rd_rst,
    output logic [WIDTH-1:0] out_data,
    output logic             out_valid,
    input  logic             out_ready,
    output logic [$clog2(DEPTH):0] rd_count   // words that are certainly there; may lag behind
);
    localparam int AW = $clog2(DEPTH);

    logic [WIDTH-1:0] memory [DEPTH];

    // As in sync_fifo, one bit more than an address needs. Each pointer is kept in
    // binary for its own side and in Gray code, straight from registers, for the other.
    logic [AW:0] wr_bin, wr_bin_next, wr_gray, wr_gray_seen;
    logic [AW:0] rd_bin, rd_bin_next, rd_gray, rd_gray_seen;

    pointer_sync #(.WIDTH(AW + 1)) u_to_read  (.clk(rd_clk), .rst(rd_rst), .async_in(wr_gray), .sync_out(wr_gray_seen));
    pointer_sync #(.WIDTH(AW + 1)) u_to_write (.clk(wr_clk), .rst(wr_rst), .async_in(rd_gray), .sync_out(rd_gray_seen));

    // --- write side ---
    // Full: one whole lap ahead. That means the top bit differs and all the others
    // are equal.
    wire push = in_valid && in_ready;
    assign in_ready    = (wr_gray != {~rd_gray_seen[AW], rd_gray_seen[AW-1:0]});
    assign wr_bin_next = wr_bin + (AW + 1)'(push);

    always_ff @(posedge wr_clk) begin
        if (push) memory[wr_bin[AW-1:0]] <= in_data;
    end
    always_ff @(posedge wr_clk) begin
        if (wr_rst) begin
            wr_bin  <= '0;
            wr_gray <= '0;
        end else begin
            wr_bin  <= wr_bin_next;
            wr_gray <= wr_bin_next;
        end
    end

    // --- read side ---
    wire pop = out_valid && out_ready;
    wire [AW:0] wr_bin_seen = wr_gray_seen;
    assign rd_count    = wr_bin_seen - rd_bin;
    assign out_valid   = (rd_count != 0);
    assign rd_bin_next = rd_bin + (AW + 1)'(pop);
    assign out_data    = memory[rd_bin[AW-1:0]];

    always_ff @(posedge rd_clk) begin
        if (rd_rst) begin
            rd_bin  <= '0;
            rd_gray <= '0;
        end else begin
            rd_bin  <= rd_bin_next;
            rd_gray <= rd_bin_next;
        end
    end
endmodule
