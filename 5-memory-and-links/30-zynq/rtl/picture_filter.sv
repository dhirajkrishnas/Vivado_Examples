// Puts the edge filter of lesson 22 behind a DMA block.
//
// They do not speak quite the same language. The DMA marks only the end of the whole
// picture. The filter wants to know the first pixel and the end of every line. This
// module counts, and translates in both directions. It takes one picture at a time.
module picture_filter #(
    parameter int WIDTH = 128                  // pixels per line
) (
    input  logic       clk,
    input  logic       rst,
    input  logic [7:0] in_data,
    input  logic       in_valid, in_last,
    output logic       in_ready,
    output logic [7:0] out_data,
    output logic       out_valid, out_last,
    input  logic       out_ready,
    output logic [3:0] pictures                // how many are done
);
    logic [$clog2(WIDTH)-1:0] x;
    logic [22:0] count_in, count_out;          // up to 8 MB, like the counter in the DMA
    logic        all_in, filter_ready;

    assign in_ready = filter_ready && !all_in;
    assign out_last = all_in && (count_out + 1'b1 == count_in);

    stream_edges #(.WIDTH(WIDTH)) u_edges (
        .aclk(clk), .aresetn(!rst),
        .s_axis_tdata(in_data), .s_axis_tvalid(in_valid && !all_in), .s_axis_tready(filter_ready),
        .s_axis_tlast(x == $bits(x)'(WIDTH - 1)), .s_axis_tuser(count_in == '0),
        .m_axis_tdata(out_data), .m_axis_tvalid(out_valid), .m_axis_tready(out_ready),
        .m_axis_tlast(), .m_axis_tuser()
    );

    always_ff @(posedge clk) begin
        if (rst) begin
            {x, count_in, count_out, all_in, pictures} <= '0;
        end else begin
            if (in_valid && in_ready) begin
                x        <= (x == $bits(x)'(WIDTH - 1)) ? '0 : x + 1'b1;
                count_in <= count_in + 1'b1;
                all_in   <= in_last;
            end
            if (out_valid && out_ready) begin
                count_out <= count_out + 1'b1;
                if (out_last) begin
                    {x, count_in, count_out, all_in} <= '0;
                    pictures <= pictures + 1'b1;
                end
            end
        end
    end
endmodule
