`timescale 1ns / 1ps
// The probe is a counter, so every sample shows when it was taken. The trigger
// comes at different moments, some of them between two samples. In every fourth run it is
// still 1 from before when the analyser is armed. That must not start a recording.
module logic_analyser_tb;
    localparam int DEPTH = 64, PRE = 16;

    logic clk = 0, rst = 1, arm = 0, sample_en = 0, trigger = 0, full;
    logic [15:0] probe = 0, read_data, first;
    logic [5:0] read_position = 0;
    int errors = 0, phase = 0;
    logic [15:0] trigger_sample;                     // the first sample taken with trigger = 1

    logic_analyser #(.WIDTH(16), .DEPTH(DEPTH), .PRE(PRE)) dut (.*);
    always #5 clk = ~clk;

    // A sample every fourth cycle.
    always @(negedge clk) begin
        phase     = (phase + 1) % 4;
        sample_en = (phase == 0);
        if (phase == 1) probe = probe + 1'b1;
    end

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        for (int n = 0; n < 40; n++) begin
            trigger = (n % 4 == 3);
            @(negedge clk) arm = 1;
            @(negedge clk) arm = 0;
            if (trigger) begin
                repeat (4 * 2 * DEPTH) @(negedge clk);       // time for two whole recordings
                if (full) begin
                    if (errors < 5) $display("  run %0d: an old trigger started a recording", n);
                    errors++;
                end
                trigger = 0;
            end
            repeat (100 + 7 * n) @(posedge clk);     // long enough for the history
            #1 trigger = 1;
            @(posedge clk);
            while (!sample_en) @(posedge clk);
            trigger_sample = probe;
            #1 trigger = 0;
            wait (full);
            for (int i = 0; i < DEPTH; i++) begin
                @(negedge clk) read_position = 6'(i);
                @(negedge clk);
                if (i == 0) first = read_data;
                if (read_data !== first + 16'(i)) errors++;                  // no gaps, no repeats
                if (i == PRE && read_data !== trigger_sample) begin
                    if (errors < 5) $display("  run %0d: the trigger is off by %0d samples", n, int'(trigger_sample) - int'(read_data));
                    errors++;
                end
            end
        end
        if (errors == 0) $display("PASS: logic_analyser_tb (40 recordings)");
        else             $display("FAIL: logic_analyser_tb (%0d errors)", errors);
        $finish;
    end
endmodule
