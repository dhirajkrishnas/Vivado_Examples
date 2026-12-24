// Bytes over a single wire, one bit per clock cycle. This is what happens inside a
// transceiver, only a few dozen times slower. What is missing here is the hardest part:
// a real one also recovers the clock from the edges of the signal.
module slow_link import code_8b10b_pkg::*; (
    input  logic       clk,
    input  logic       rst,
    input  logic [7:0] in_data,
    input  logic       in_valid,
    output logic       in_ready,
    output logic       line_out,
    input  logic       line_in,
    output logic [7:0] out_data,
    output logic       out_valid,
    output logic       up                     // the receiver knows where the bytes begin
);
    // --- sender: ten bits per byte, and commas whenever there is nothing to say ---
    logic [3:0] tx_count;
    logic [9:0] code, tx_shift;
    wire        tx_next = (tx_count == 4'd9);
    encoder_8b10b u_encoder (.clk, .rst, .enable(tx_next), .data(in_data), .comma(!in_valid), .code);
    assign in_ready = tx_next;
    assign line_out = tx_shift[9];
    always_ff @(posedge clk) begin
        if (rst) begin
            tx_count <= '0;
            tx_shift <= '0;
        end else begin
            tx_count <= tx_next ? 4'd0 : tx_count + 1'b1;
            tx_shift <= (tx_count == 4'd0) ? code : tx_shift << 1;
        end
    end

    // --- receiver: look for commas at every position, then count from there ---
    logic [9:0] rx_shift, window;
    logic [3:0] rx_count;
    logic [2:0] trust;                        // grows with commas in the right place
    logic       check, comma, bad;
    logic [7:0] data;
    decoder_8b10b u_decoder (.code(window), .data, .comma, .bad);
    always_ff @(posedge clk) begin
        rx_shift <= {rx_shift[8:0], line_in};
        check    <= 1'b0;
        rx_count <= (rx_count == 4'd9) ? 4'd0 : rx_count + 1'b1;
        if (rx_count == 4'd9) begin
            window <= rx_shift;
            check  <= 1'b1;
        end
        if (rst) begin
            rx_count <= '0;
            trust    <= '0;
        end else if (!up && (rx_shift == COMMA || rx_shift == ~COMMA)) begin
            if (rx_count == 4'd9) trust <= trust + 1'b1;
            else                  trust <= '0;        // a new position; start to count again
            rx_count <= '0;
        end else if (check && bad) trust <= up ? trust - 1'b1 : '0;
        else if (check && comma && up && trust != '1) trust <= trust + 1'b1;
    end
    assign up = trust[2];

    always_ff @(posedge clk) begin
        out_data  <= data;
        out_valid <= check && up && !comma && !bad && !rst;
    end
endmodule
