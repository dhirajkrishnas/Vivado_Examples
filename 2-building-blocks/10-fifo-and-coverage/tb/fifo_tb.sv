`timescale 1ns / 1ps
// A self-checking random test. A SystemVerilog queue plays the perfect FIFO;
// the design must agree with it in every cycle.
//
// Pure 50/50 randomness does not stay full or empty for long, and with a deep FIFO
// it hardly ever gets there. So the test runs in phases: mostly writing, mostly
// reading, both, and so on.
module fifo_tb;
    localparam int DEPTH = 8;
    logic clk = 0, rst = 1;
    logic [7:0] in_data = 0, out_data;
    logic in_valid = 0, in_ready, out_valid, out_ready = 0;
    logic [3:0] count;

    sync_fifo #(.WIDTH(8), .DEPTH(DEPTH)) dut (.*);
    always #5 clk = ~clk;

    byte unsigned model[$];
    int errors = 0, moved = 0, times_full = 0, times_empty = 0;
    int write_chance, read_chance;

    task automatic check(logic ok, string what);
        if (ok !== 1'b1) begin                 // not "!ok": an unknown (x) must count as wrong
            if (errors < 5) $display("  %0t: %s (model holds %0d words)", $time, what, model.size());
            errors++;
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        for (int i = 0; i < 40000; i++) begin
            case ((i / 200) % 5)
                0: begin write_chance = 90; read_chance = 20; end
                1: begin write_chance = 20; read_chance = 90; end
                2: begin write_chance = 50; read_chance = 50; end
                3: begin write_chance = 100; read_chance = 100; end
                4: begin write_chance = 100; read_chance = 50; end
            endcase
            in_valid  = ($urandom_range(99) < write_chance);
            out_ready = ($urandom_range(99) < read_chance);
            in_data   = 8'($urandom);
            #1;
            check(in_ready  == (model.size() < DEPTH), "in_ready is wrong");
            check(out_valid == (model.size() > 0),     "out_valid is wrong");
            check(count     == model.size(),           "count is wrong");
            if (model.size() > 0) check(out_data == model[0], "out_data is wrong");
            if (model.size() == DEPTH) times_full++;
            if (model.size() == 0)     times_empty++;

            // What will happen at the coming clock edge? Decide both before changing the model.
            begin
                automatic bit push = in_valid && model.size() < DEPTH;
                automatic bit pop  = out_ready && model.size() > 0;
                if (pop)  begin void'(model.pop_front()); moved++; end
                if (push) model.push_back(in_data);
            end
            @(negedge clk);
        end
        $display("  %0d words went through; full %0d times, empty %0d times", moved, times_full, times_empty);
        if (errors == 0) $display("PASS: fifo_tb");
        else             $display("FAIL: fifo_tb (%0d errors)", errors);
        $finish;
    end
endmodule
