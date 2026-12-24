`timescale 1ns / 1ps
// Checks every clock cycle of the line for all 256 byte values, sent back to back.
module uart_tx_tb;
    localparam CPB = 8;
    reg clk = 0, rst = 1, valid = 0;
    reg [7:0] data = 0;
    wire ready, line;
    reg [9:0] frame;
    integer v, b, c, errors = 0;

    uart_tx #(.CLKS_PER_BIT(CPB)) dut (.clk(clk), .rst(rst), .data(data), .valid(valid), .ready(ready), .line(line));
    always #5 clk = ~clk;

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        @(negedge clk);
        if (line !== 1) begin $display("  the line does not rest at 1"); errors = errors + 1; end
        for (v = 0; v < 256; v = v + 1) begin
            if (!ready) begin $display("  not ready for byte %0d", v); errors = errors + 1; end
            data = v[7:0]; valid = 1;
            @(negedge clk);
            data = 8'hxx; valid = 0;               // the byte must have been stored
            frame = {1'b1, v[7:0], 1'b0};
            for (b = 0; b < 10; b = b + 1)
                for (c = 0; c < CPB; c = c + 1) begin
                    if (line !== frame[b]) begin
                        if (errors < 5) $display("  byte %h, bit %0d, cycle %0d: line is %b", v[7:0], b, c, line);
                        errors = errors + 1;
                    end
                    @(negedge clk);
                end
        end
        if (errors == 0) $display("PASS: uart_tx_tb (256 bytes)");
        else             $display("FAIL: uart_tx_tb (%0d errors)", errors);
        $finish;
    end
endmodule
