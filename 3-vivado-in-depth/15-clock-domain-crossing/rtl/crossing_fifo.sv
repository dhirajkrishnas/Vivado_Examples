// The same job done properly: every value of the counter goes through the FIFO,
// so none is lost, doubled or torn. The counter waits when the FIFO is full.
module crossing_fifo (
    input  logic       wr_clk,
    input  logic       rd_clk,
    input  logic       wr_rst,
    input  logic       rd_rst,
    output logic [7:0] seen,
    output logic       seen_valid
);
    logic [7:0] count, data;
    logic ready, valid;

    always_ff @(posedge wr_clk) begin
        if (wr_rst)     count <= 8'd0;
        else if (ready) count <= count + 8'd1;
    end

    async_fifo #(.WIDTH(8), .DEPTH(16)) u_fifo (
        .wr_clk, .wr_rst, .in_data(count), .in_valid(1'b1), .in_ready(ready),
        .rd_clk, .rd_rst, .out_data(data), .out_valid(valid), .out_ready(1'b1), .rd_count()
    );

    always_ff @(posedge rd_clk) begin
        seen       <= data;
        seen_valid <= valid && !rd_rst;
    end
endmodule
