// Sends one frame: preamble, the bytes, the checksum, and then the silence that
// Ethernet demands between two frames.
module mii_transmitter import crc32_pkg::*; (
    input  logic        clk,                  // 25 MHz, from the Ethernet chip
    input  logic        rst,
    input  logic        start,
    input  logic [10:0] length,               // bytes, without the checksum
    output logic [10:0] index,                // "give me this byte"
    input  logic [7:0]  data,                 // the answer, two cycles later
    output logic        busy,
    output logic [3:0]  txd,
    output logic        tx_en
);
    enum logic [2:0] {IDLE, PREAMBLE, FRAME, CHECKSUM, SILENCE} state;
    logic [4:0]  count;
    logic        second_half;
    logic [31:0] crc;
    wire  [3:0]  nibble = second_half ? data[7:4] : data[3:0];

    assign busy = (state != IDLE);

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            tx_en <= 1'b0;
        end else begin
            count <= count + 1'b1;
            case (state)
                IDLE: begin
                    tx_en <= 1'b0;
                    count <= '0;
                    index <= '0;
                    if (start) state <= PREAMBLE;
                end
                PREAMBLE: begin                         // 15 times 5, then D
                    tx_en       <= 1'b1;
                    txd         <= (count == 5'd15) ? 4'hD : 4'h5;
                    crc         <= '1;
                    second_half <= 1'b0;
                    if (count == 5'd15) begin
                        state <= FRAME;
                        index <= 11'd1;                 // byte 0 is here; ask for the next in time
                    end
                end
                FRAME: begin
                    txd         <= nibble;
                    crc         <= crc32(crc, nibble);
                    second_half <= !second_half;
                    if (second_half) index <= index + 1'b1;
                    if (second_half && index == length) begin
                        state <= CHECKSUM;
                        count <= '0;
                    end
                end
                CHECKSUM: begin
                    txd <= ~crc[3:0];
                    crc <= crc >> 4;
                    if (count == 5'd7) begin
                        state <= SILENCE;
                        count <= '0;
                    end
                end
                default: begin                          // 96 bits are 24 cycles
                    tx_en <= 1'b0;
                    if (count == 5'd25) state <= IDLE;
                end
            endcase
        end
    end
endmodule
