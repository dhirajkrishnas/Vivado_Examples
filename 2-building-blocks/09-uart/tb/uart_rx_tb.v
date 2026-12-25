`timescale 1ns / 1ps
// Plays the computer. Real computers do not run at exactly our speed, so the
// bytes are sent at the right speed, 3% too fast and 3% too slow.
module uart_rx_tb;
    localparam CPB = 100;                     // so a perfect bit lasts 1000 ns
    reg clk = 0, rst = 1, line = 1;
    wire [7:0] data;
    wire valid, frame_error;
    reg [7:0] last;
    integer got = 0, bad_frames = 0, errors = 0, i, s, bit_ns;
    reg [7:0] value;

    uart_rx #(.CLKS_PER_BIT(CPB)) dut (.clk(clk), .rst(rst), .line(line), .data(data), .valid(valid), .frame_error(frame_error));
    always #5 clk = ~clk;
    always @(negedge clk) begin
        if (valid) begin got = got + 1; last = data; end
        if (frame_error) bad_frames = bad_frames + 1;
    end

    task send(input [7:0] value, input stop_bit);
        integer b;
        begin
            line = 0; #(bit_ns);
            for (b = 0; b < 8; b = b + 1) begin line = value[b]; #(bit_ns); end
            line = stop_bit; #(bit_ns);
            line = 1;
        end
    endtask

    initial begin
        #42 rst = 0; #1000;
        for (s = 0; s < 3; s = s + 1) begin
            bit_ns = (s == 0) ? 1000 : (s == 1) ? 970 : 1030;
            for (i = 0; i < 64; i = i + 1) begin
                value = $urandom;
                got = 0;
                send(value, 1);
                #200;
                if (got != 1 || last !== value) begin
                    if (errors < 5) $display("  bit time %0d ns: sent %h, received %0d bytes, last %h", bit_ns, value, got, last);
                    errors = errors + 1;
                end
            end
        end
        got = 0; bad_frames = 0;
        line = 0; #200; line = 1; #12000;      // a glitch is not a start bit
        if (got != 0 || bad_frames != 0) begin $display("  a glitch was taken for a byte"); errors = errors + 1; end
        got = 0; bad_frames = 0;
        send(8'h55, 0); #2000;                 // a byte without a stop bit
        if (got != 0 || bad_frames != 1) begin $display("  the missing stop bit was not reported"); errors = errors + 1; end
        if (errors == 0) $display("PASS: uart_rx_tb (192 bytes at three speeds)");
        else             $display("FAIL: uart_rx_tb (%0d errors)", errors);
        $finish;
    end
endmodule
