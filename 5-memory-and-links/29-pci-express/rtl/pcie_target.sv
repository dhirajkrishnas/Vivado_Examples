// A few registers that a computer can read and write over PCI Express.
//
//   offset  name     access  meaning
//   0x00    ID       read    0x50434945, "PCIE" in ASCII
//   0x04    LEDS     r/w     [3:0]
//   0x08    SCRATCH  r/w     32 bits to play with
//   0x0C    TIME     read    clock cycles since the reset
//
// The IP block takes care of the wires and of everything that keeps the link alive. What
// comes out are packets, called TLPs. A packet is a row of 32-bit words:
//
//   word 0   what is it, and how much data     word 2   the address
//   word 1   who asks, and a number (tag)      word 3   the data, if there is any
//
// Two of them arrive per clock cycle: the first in [31:0], the second in [63:32].
module pcie_target (
    input  logic        clk,
    input  logic        rst,
    input  logic [15:0] my_id,                // the address of this card: bus, device, function

    input  logic [63:0] rx_data,
    input  logic        rx_valid,
    input  logic        rx_last,
    output logic        rx_ready,

    output logic [63:0] tx_data,
    output logic [7:0]  tx_keep,
    output logic        tx_valid,
    output logic        tx_last,
    input  logic        tx_ready,

    output logic [3:0]  leds
);
    localparam logic [7:0] READ_32 = 8'h00, WRITE_32 = 8'h40;       // the first byte of word 0
    localparam logic [7:0] ANSWER_WITH_DATA = 8'h4A, ANSWER_EMPTY = 8'h0A;

    // --- receive ---
    enum logic [2:0] {WORDS_01, WORDS_23, SKIP, LOOK_UP, ANSWER_01, ANSWER_23} state;
    logic [7:0]  kind;
    logic [9:0]  length;
    logic [2:0]  traffic_class;               // the answer must repeat these two
    logic [1:0]  attributes;
    logic [15:0] asked_by;
    logic [7:0]  tag;
    logic [3:0]  bytes;                       // which of the four bytes are meant
    logic [6:0]  address;
    logic [31:0] value;
    logic        supported;

    // Bytes travel in the opposite order from the bits in a word.
    function automatic logic [31:0] turn(input logic [31:0] w);
        return {w[7:0], w[15:8], w[23:16], w[31:24]};
    endfunction

    // Every question must get an answer, or the computer hangs. Only writes and answers
    // expect none, and neither do the messages that keep the system informed.
    function automatic logic wants_answer(input logic [7:0] k);
        logic write_memory, answer, message;
        write_memory = (k[7:6] == 2'b01) && (k[4:0] == 5'd0);
        answer       = (k[4:1] == 4'b0101);
        message      = k[4];
        return !write_memory && !answer && !message;
    endfunction

    assign rx_ready  = (state == WORDS_01 || state == WORDS_23 || state == SKIP);
    assign supported = (length == 10'd1);

    // --- registers ---
    logic [31:0] scratch, now;
    wire  [31:0] data_in = turn(rx_data[63:32]);
    wire         write   = (state == WORDS_23) && rx_valid && (kind == WRITE_32) && supported;
    always_ff @(posedge clk) begin
        now <= now + 1'b1;
        if (rst) begin
            now     <= '0;
            leds    <= '0;
            scratch <= '0;
        end else if (write) begin
            if (rx_data[6:2] == 5'd1 && bytes[0]) leds <= data_in[3:0];
            if (rx_data[6:2] == 5'd2) for (int i = 0; i < 4; i++) if (bytes[i]) scratch[8*i +: 8] <= data_in[8*i +: 8];
        end
    end

    // --- sequence ---
    always_ff @(posedge clk) begin
        if (rst) state <= WORDS_01;
        else case (state)
            WORDS_01: if (rx_valid) begin
                kind     <= rx_data[31:24];
                length   <= rx_data[9:0];
                traffic_class <= rx_data[22:20];
                attributes    <= rx_data[13:12];
                asked_by <= rx_data[63:48];
                tag      <= rx_data[47:40];
                bytes    <= rx_data[35:32];
                if (!rx_last) state <= WORDS_23;
            end
            WORDS_23: if (rx_valid) begin
                address <= rx_data[6:0];
                if (!rx_last)                state <= SKIP;
                else if (wants_answer(kind)) state <= LOOK_UP;
                else                         state <= WORDS_01;
            end
            SKIP: if (rx_valid && rx_last) begin
                if (wants_answer(kind)) state <= LOOK_UP;
                else                    state <= WORDS_01;
            end
            LOOK_UP: begin
                case (address[6:2])
                    5'd0:    value <= 32'h5043_4945;
                    5'd1:    value <= {28'd0, leds};
                    5'd2:    value <= scratch;
                    5'd3:    value <= now;
                    default: value <= 32'd0;
                endcase
                state <= ANSWER_01;
            end
            ANSWER_01: if (tx_ready) state <= ANSWER_23;
            default:   if (tx_ready) state <= WORDS_01;
        endcase
    end

    // --- answer ---
    wire good = (kind == READ_32) && supported;
    logic [1:0]  first;                       // the first byte that was asked for
    logic [11:0] amount;                      // from the first to the last one
    always_comb begin
        first  = bytes[0] ? 2'd0 : bytes[1] ? 2'd1 : bytes[2] ? 2'd2 : bytes[3] ? 2'd3 : 2'd0;
        amount = 12'(bytes[3] ? 3'd4 : bytes[2] ? 3'd3 : bytes[1] ? 3'd2 : 3'd1) - 12'(first);
    end
    always_comb begin
        tx_valid = (state == ANSWER_01 || state == ANSWER_23);
        tx_last  = (state == ANSWER_23);
        if (state != ANSWER_23) begin
            tx_data = {my_id, good ? 3'b000 : 3'b001, 1'b0, good ? amount : 12'd4,     // 001: "I cannot do that"
                       good ? ANSWER_WITH_DATA : ANSWER_EMPTY,
                       1'b0, traffic_class, 6'd0, attributes, 2'd0, good ? 10'd1 : 10'd0};
            tx_keep = 8'hFF;
        end else begin
            tx_data = {turn(value), asked_by, tag, 1'b0, address[6:2], good ? first : 2'b00};
            tx_keep = good ? 8'hFF : 8'h0F;
        end
    end
endmodule
