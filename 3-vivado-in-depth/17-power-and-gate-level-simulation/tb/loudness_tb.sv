`timescale 1ns / 1ps
// Samples arrive in 1 of 10 cycles, but the input wires never rest. The test uses
// only the ports, so the same file can test the RTL and the routed netlist.
//
// It tests loudness_gated. Define DUT to test another module with the same ports.
`ifndef DUT
`define DUT loudness_gated
`endif
module loudness_tb;
    localparam int SETS = 300;

    logic clk = 0, rst = 1, in_valid = 0;
    logic [255:0] samples = '0;
    logic out_valid;
    logic [35:0] loudness;
    logic [35:0] expected [SETS];
    int sent = 0, received = 0, errors = 0, cycle = 0;

    `DUT dut (.*);
    always #3 clk = ~clk;                            // 166.7 MHz

    function automatic logic [35:0] model(input logic [15:0][15:0] s);
        longint total = 0, value;
        for (int i = 0; i < 16; i++) begin
            value = longint'(shortint'(s[i]));
            total += value * value;
        end
        return total[35:0];
    endfunction

    // Inputs change 1.5 ns after the clock edge, as they would coming from a register.
    // The first set holds the largest value there is: -32768 squared, 16 times.
    always @(posedge clk) if (!rst) begin
        cycle <= cycle + 1;
        #1.5;
        for (int i = 0; i < 16; i++) samples[16*i +: 16] = (sent == 0) ? 16'h8000 : 16'($urandom);
        in_valid = (sent < SETS) && (cycle % 10 == 9);
        if (in_valid) begin
            expected[sent] = model(samples);
            sent++;
        end
    end

    always @(negedge clk) if (!rst && out_valid === 1'b1) begin
        if (loudness !== expected[received]) begin
            if (errors < 5) $display("  set %0d: got %0d, expected %0d", received, loudness, expected[received]);
            errors++;
        end
        received++;
    end

    initial begin
        #200;                                        // the chip's start-up reset, in a netlist simulation
        repeat (4) @(negedge clk);
        rst = 0;
        wait (sent == SETS);
        repeat (12) @(posedge clk);
        if (received != SETS) begin $display("  %0d answers for %0d sets", received, SETS); errors++; end
        if (errors == 0) $display("PASS: loudness_tb (%0d sets)", SETS);
        else             $display("FAIL: loudness_tb (%0d errors)", errors);
        $finish;
    end
endmodule
