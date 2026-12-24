// Sends one byte over a serial line: a 0 (start bit), eight data bits with the
// lowest first, then a 1 (stop bit). The line rests at 1.
module uart_tx #(
    parameter CLKS_PER_BIT = 868       // 100 MHz / 115,200 baud
) (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] data,
    input  wire       valid,           // "please send data"
    output wire       ready,           // "I can take a byte in this cycle"
    output wire       line
);
    localparam WIDTH = $clog2(CLKS_PER_BIT);
    localparam [WIDTH-1:0] LAST = CLKS_PER_BIT - 1;

    reg [9:0]       frame;             // stop bit, data, start bit; bit 0 is on the line
    reg [3:0]       bits_left;
    reg [WIDTH-1:0] timer;

    assign ready = (bits_left == 4'd0);
    assign line  = frame[0];

    always @(posedge clk) begin
        if (rst) begin
            frame     <= 10'h3FF;
            bits_left <= 4'd0;
            timer     <= {WIDTH{1'b0}};
        end else if (ready) begin
            timer <= {WIDTH{1'b0}};
            if (valid) begin
                frame     <= {1'b1, data, 1'b0};
                bits_left <= 4'd10;
            end
        end else if (timer == LAST) begin
            timer     <= {WIDTH{1'b0}};
            frame     <= {1'b1, frame[9:1]};      // next bit; fill with the resting 1
            bits_left <= bits_left - 4'd1;
        end else begin
            timer <= timer + 1'b1;
        end
    end
endmodule
