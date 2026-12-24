`timescale 1ns / 1ps
// Types a sentence, back to back, and reads the reply from the other wire.
module uart_echo_tb;
    localparam BIT = 200;                          // ns; 20 clock cycles
    localparam LENGTH = 17;
    reg clk = 0, btnC = 1, to_fpga = 1;
    wire from_fpga;
    wire [15:0] led;
    reg [8*LENGTH-1:0] sent     = "Hello, FPGA #1 z!";
    reg [8*LENGTH-1:0] expected = "hELLO, fpga #1 Z!";
    reg [8*LENGTH-1:0] reply    = 0;
    reg [7:0] in_byte;
    integer i, b, k;

    uart_echo #(.CLKS_PER_BIT(BIT / 10)) dut (.clk(clk), .btnC(btnC), .RsRx(to_fpga), .RsTx(from_fpga), .led(led));
    always #5 clk = ~clk;

    initial begin                                  // the keyboard
        #100 btnC = 0; #500;
        for (i = LENGTH - 1; i >= 0; i = i - 1) begin
            to_fpga = 0; #BIT;
            for (b = 0; b < 8; b = b + 1) begin to_fpga = sent[8*i + b]; #BIT; end
            to_fpga = 1; #BIT;
        end
    end

    initial begin                                  // the screen
        for (k = 0; k < LENGTH; k = k + 1) begin
            @(negedge from_fpga);
            #(BIT / 2);
            repeat (8) begin #BIT; in_byte = {from_fpga, in_byte[7:1]}; end
            #BIT;
            reply = {reply, in_byte};
        end
        $display("  sent  \"%0s\"\n  reply \"%0s\"", sent, reply);
        if (reply === expected && led[7:0] === "!" && !led[15]) $display("PASS: uart_echo_tb");
        else                                                    $display("FAIL: uart_echo_tb");
        $finish;
    end

    initial begin #1_000_000 $display("FAIL: uart_echo_tb (no reply)"); $finish; end
endmodule
