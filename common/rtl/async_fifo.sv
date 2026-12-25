// A queue between two clocks. One side writes, the other side reads, and the two
// clocks may have any speed and any phase.
//
// Each side needs to know how far the other one has got, so the pointers cross
// over. A pointer is several bits wide, and its bits may arrive one cycle apart.
// In plain binary, going from 7 (0111) to 8 (1000) changes four bits, and catching
// it half-way could give any number at all. In Gray code only one bit changes per
// step, so the other side sees either the old value or the new one. Both are safe.
module async_fifo #(
    parameter int WIDTH = 8,
    parameter int DEPTH = 16                  // must be a power of two, at least 4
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
    // Full: one whole lap ahead. In Gray code that means the top two bits differ
    // and all the others are equal.
    wire push = in_valid && in_ready;
    assign in_ready    = (wr_gray != {~rd_gray_seen[AW:AW-1], rd_gray_seen[AW-2:0]});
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
            wr_gray <= wr_bin_next ^ (wr_bin_next >> 1);
        end
    end

    // --- read side ---
    wire pop = out_valid && out_ready;
    logic [AW:0] wr_bin_seen;
    always_comb begin                         // Gray code back to binary, from the top down
        wr_bin_seen[AW] = wr_gray_seen[AW];
        for (int i = AW - 1; i >= 0; i--) wr_bin_seen[i] = wr_bin_seen[i+1] ^ wr_gray_seen[i];
    end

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
            rd_gray <= rd_bin_next ^ (rd_bin_next >> 1);
        end
    end
endmodule
