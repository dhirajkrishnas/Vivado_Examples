`timescale 1ns / 1ps
`include "fifo_checker.svh"
// Passing tests only prove something about what was tested. Coverage records
// which situations came up, and this test keeps going until all of them have.
module fifo_coverage_tb;
    localparam int DEPTH = 8;
    logic clk = 0, rst = 1;
    logic [7:0] in_data = 0, out_data;
    logic in_valid = 0, in_ready, out_valid, out_ready = 0;
    logic [3:0] count;

    sync_fifo #(.WIDTH(8), .DEPTH(DEPTH)) dut (.*);
    always #5 clk = ~clk;

    covergroup fifo_cover @(posedge clk iff !rst);
        level: coverpoint count {
            bins empty       = {0};
            bins one_word    = {1};
            bins middle      = {[2:DEPTH-2]};
            bins almost_full = {DEPTH-1};
            bins full        = {DEPTH};
        }
        write: coverpoint in_valid;
        read:  coverpoint out_ready;
        // Every kind of fill level, with every mix of reading and writing: 5 x 2 x 2.
        every_situation: cross level, write, read;
    endgroup

    fifo_cover cover_it = new();
    int cycles = 0;
    int bias = 50;

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        while (cover_it.get_inst_coverage() < 100.0 && cycles < 20000) begin
            if (cycles % 50 == 0) bias = $urandom_range(5, 95);   // drift towards full or empty
            in_valid  = ($urandom_range(99) < bias);
            out_ready = ($urandom_range(99) >= bias);
            in_data   = 8'($urandom);
            @(negedge clk);
            cycles++;
        end
        $display("  functional coverage %0.1f%% after %0d cycles", cover_it.get_inst_coverage(), cycles);
        // "bind" has put the checker inside the FIFO, under the name u_checker.
        if (cover_it.get_inst_coverage() == 100.0 && dut.u_checker.failures == 0) $display("PASS: fifo_coverage_tb");
        else $display("FAIL: fifo_coverage_tb (%0d broken rules)", dut.u_checker.failures);
        $finish;
    end
endmodule
