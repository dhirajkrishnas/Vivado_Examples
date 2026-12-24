// Turns the four data wires from the Ethernet chip into bytes. Runs on the chip's clock.
//
//   on the wire:  55 55 55 55 55 55 55 D5 | frame ... | 4 bytes of checksum
//
// "out_last" comes with one extra word after the last byte. Its data says whether the
// checksum was right (1) or not (0), because that is only known at the very end.
module mii_receiver import crc32_pkg::*; (
    input  logic       clk,                   // 25 MHz, from the Ethernet chip
    input  logic       rst,
    input  logic [3:0] rxd,
    input  logic       rx_dv,                 // 1 during a frame
    input  logic       rx_er,
    output logic [7:0] out_data,
    output logic       out_valid,
    output logic       out_last
);
    logic [3:0]  data, low;
    logic        dv, er, bad, second_half;
    logic [31:0] crc;
    enum logic [1:0] {IDLE, PREAMBLE, FRAME, WAIT_END} state;

    always_ff @(posedge clk) begin
        {data, dv, er} <= {rxd, rx_dv, rx_er};        // right at the pins
        out_valid <= 1'b0;
        out_last  <= 1'b0;
        if (rst) state <= WAIT_END;                    // never start in the middle of a frame
        else case (state)
            IDLE: if (dv) state <= PREAMBLE;
            PREAMBLE: begin
                crc         <= '1;
                bad         <= 1'b0;
                second_half <= 1'b0;
                if (!dv)                state <= IDLE;
                else if (data == 4'hD)  state <= FRAME;
                else if (data != 4'h5)  state <= WAIT_END;
            end
            FRAME: if (dv) begin
                crc         <= crc32(crc, data);
                bad         <= bad | er;
                low         <= data;                   // the low half comes first
                second_half <= !second_half;
                out_data    <= {data, low};
                out_valid   <= second_half;
            end else begin
                out_data  <= {7'd0, crc == GOOD && !bad && !second_half};
                out_valid <= 1'b1;
                out_last  <= 1'b1;
                state     <= IDLE;
            end
            WAIT_END: if (!dv) state <= IDLE;
        endcase
    end
endmodule
