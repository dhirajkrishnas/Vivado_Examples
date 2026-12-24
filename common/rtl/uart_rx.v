// Receives bytes from a serial line.
//
// The sender's clock is not ours. The only shared event is the falling edge
// that begins each byte. From there we time half a bit, to reach the middle of
// the start bit, and then whole bits, so every sample lands in the middle of a
// bit. That tolerates a sender whose speed is a few per cent off.
module uart_rx #(
    parameter CLKS_PER_BIT = 868       // 100 MHz / 115,200 baud. Must be at least 4.
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       line,            // straight from the pin
    output reg  [7:0] data,
    output reg        valid,           // one-cycle pulse: data is a new byte
    output reg        frame_error      // one-cycle pulse: the stop bit was missing
);
    localparam WIDTH = $clog2(CLKS_PER_BIT);
    localparam [WIDTH-1:0] FULL = CLKS_PER_BIT - 1;
    localparam [WIDTH-1:0] HALF = CLKS_PER_BIT / 2 - 1;

    localparam [1:0] IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

    // Idle is 1, so invert around the synchroniser, whose registers start at 0.
    wire line_low, rx;
    synchronizer u_sync (.clk(clk), .async_in(~line), .sync_out(line_low));
    assign rx = ~line_low;

    reg [1:0]       state;
    reg [WIDTH-1:0] timer;
    reg [2:0]       bit_number;
    reg             armed;             // the line has been back at 1 since the last byte

    always @(posedge clk) begin
        valid       <= 1'b0;
        frame_error <= 1'b0;
        if (rst) begin
            state      <= IDLE;
            timer      <= {WIDTH{1'b0}};
            bit_number <= 3'd0;
            data       <= 8'd0;
            armed      <= 1'b0;
        end else begin
            timer <= timer + 1'b1;
            case (state)
                IDLE: begin
                    timer <= {WIDTH{1'b0}};
                    if (rx)         armed <= 1'b1;
                    else if (armed) state <= START;
                end
                START: if (timer == HALF) begin
                    timer      <= {WIDTH{1'b0}};
                    bit_number <= 3'd0;
                    state      <= rx ? IDLE : DATA;      // back to 1 already: just a glitch
                end
                DATA: if (timer == FULL) begin
                    timer      <= {WIDTH{1'b0}};
                    data       <= {rx, data[7:1]};       // lowest bit arrives first
                    bit_number <= bit_number + 3'd1;
                    if (bit_number == 3'd7) state <= STOP;
                end
                STOP: if (timer == FULL) begin
                    valid       <= rx;
                    frame_error <= ~rx;
                    armed       <= rx;
                    state       <= IDLE;
                end
            endcase
        end
    end
endmodule
