// Everything between the pins of the Ethernet chip. Receiving and sending have two
// different clocks, both made by that chip, so a FIFO sits in between (lesson 15).
module ethernet_core #(
    parameter logic [47:0] MAC = 48'h02_00_00_46_50_47,
    parameter logic [31:0] IP  = {8'd192, 8'd168, 8'd1, 8'd50}
) (
    input  logic       async_rst,
    input  logic       rx_clk,
    input  logic [3:0] rxd,
    input  logic       rx_dv, rx_er,
    input  logic       tx_clk,
    output logic [3:0] txd,
    output logic       tx_en,
    output logic       answered_ping          // on tx_clk
);
    logic rx_rst, tx_rst;
    reset_release u_rx_reset (.clk(rx_clk), .async_rst, .rst(rx_rst));
    reset_release u_tx_reset (.clk(tx_clk), .async_rst, .rst(tx_rst));

    logic [7:0] rx_data, fifo_data, data;
    logic       rx_valid, rx_last, fifo_valid, fifo_last, valid, last;
    mii_receiver u_receiver (.clk(rx_clk), .rst(rx_rst), .rxd, .rx_dv, .rx_er,
                             .out_data(rx_data), .out_valid(rx_valid), .out_last(rx_last));

    // The reader takes a byte per cycle and the writer brings one every second cycle, so
    // the FIFO never fills up.
    async_fifo #(.WIDTH(9), .DEPTH(16)) u_fifo (
        .wr_clk(rx_clk), .wr_rst(rx_rst), .in_data({rx_last, rx_data}), .in_valid(rx_valid), .in_ready(),
        .rd_clk(tx_clk), .rd_rst(tx_rst), .out_data({fifo_last, fifo_data}), .out_valid(fifo_valid), .out_ready(1'b1), .rd_count()
    );

    // The FIFO's memory is written on the other clock. A register that loads only when a byte
    // is ready keeps everything behind it on one clock. Without it, report_cdc complains.
    always_ff @(posedge tx_clk) begin
        valid <= fifo_valid && !tx_rst;
        if (fifo_valid) {last, data} <= {fifo_last, fifo_data};
    end

    logic        start, busy;
    logic [10:0] length, index;
    logic [7:0]  answer;
    ping_answerer #(.MAC(MAC), .IP(IP)) u_answerer (
        .clk(tx_clk), .rst(tx_rst), .in_data(data), .in_valid(valid), .in_last(last),
        .start, .length, .index, .data(answer), .busy, .answered_ping
    );
    mii_transmitter u_transmitter (.clk(tx_clk), .rst(tx_rst), .start, .length, .index, .data(answer), .busy, .txd, .tx_en);
endmodule
