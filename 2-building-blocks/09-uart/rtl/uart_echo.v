// Sends back everything it receives, with capital and small letters swapped.
module uart_echo #(
    parameter CLKS_PER_BIT = 868             // 115,200 baud at 100 MHz
) (
    input  wire        clk,
    input  wire        btnC,
    input  wire        RsRx,                 // from the computer
    output wire        RsTx,                 // to the computer
    output wire [15:0] led                   // [7:0] last byte, [15] framing error seen
);
    wire rst;
    synchronizer u_rst (.clk(clk), .async_in(btnC), .sync_out(rst));

    wire [7:0] received;
    wire       received_valid, frame_error;
    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
        .clk(clk), .rst(rst), .line(RsRx),
        .data(received), .valid(received_valid), .frame_error(frame_error)
    );

    // In ASCII, bit 5 is the only difference between A-Z and a-z.
    wire [7:0] lower_case = received | 8'h20;
    wire       is_letter  = (lower_case >= "a") && (lower_case <= "z");
    wire [7:0] swapped    = is_letter ? received ^ 8'h20 : received;

    // One byte of waiting room, in case the transmitter is still busy. That is plenty
    // for typing. The README explains why a very long paste can still lose a byte.
    reg  [7:0] waiting;
    reg        waiting_valid;
    wire       tx_ready;
    reg        error_seen;

    always @(posedge clk) begin
        if (rst) begin
            waiting       <= 8'd0;
            waiting_valid <= 1'b0;
            error_seen    <= 1'b0;
        end else begin
            if (received_valid) begin
                waiting       <= swapped;
                waiting_valid <= 1'b1;
            end else if (tx_ready) begin
                waiting_valid <= 1'b0;       // the transmitter took it
            end
            if (frame_error) error_seen <= 1'b1;
        end
    end

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk(clk), .rst(rst), .data(waiting), .valid(waiting_valid), .ready(tx_ready), .line(RsTx)
    );

    assign led = {error_seen, 7'd0, waiting};
endmodule
