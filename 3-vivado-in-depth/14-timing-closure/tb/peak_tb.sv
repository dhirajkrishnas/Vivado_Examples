`timescale 1ns / 1ps
// Feeds all three designs the same values, with gaps, and checks each result
// against a model. The designs take different numbers of cycles, so each one has
// its own queue of expected answers.
module peak_tb;
    localparam int SETS = 5000;

    logic clk = 0, in_valid = 0;
    logic [15:0][11:0] values;
    logic [2:0] out_valid;
    logic [11:0] peak [3];
    logic [3:0] position [3];

    peak_chain     u_chain     (.clk, .in_valid, .values, .out_valid(out_valid[0]), .peak(peak[0]), .position(position[0]));
    peak_tree      u_tree      (.clk, .in_valid, .values, .out_valid(out_valid[1]), .peak(peak[1]), .position(position[1]));
    peak_pipelined u_pipelined (.clk, .in_valid, .values, .out_valid(out_valid[2]), .peak(peak[2]), .position(position[2]));
    always #2.5 clk = ~clk;

    logic [15:0] expected [SETS];               // {position, peak} of every set sent
    int sent = 0, errors = 0;
    int received [3] = '{0, 0, 0};
    int sent_at [SETS], cycle = 0, latency [3];

    // The model searches from the top down, so the lowest position is kept.
    function automatic logic [15:0] model(input logic [15:0][11:0] v);
        logic [15:0] best = 0;
        for (int i = 15; i >= 0; i--) if (v[i] >= best[11:0]) best = {4'(i), v[i]};
        return best;
    endfunction

    always @(posedge clk) cycle <= cycle + 1;

    always @(negedge clk) begin
        for (int d = 0; d < 3; d++) if (out_valid[d] === 1'b1) begin
            if (received[d] >= sent || {position[d], peak[d]} !== expected[received[d]]) begin
                if (errors < 5) $display("  design %0d, result %0d: %h at %0d, expected %h at %0d", d, received[d],
                                         peak[d], position[d], expected[received[d]][11:0], expected[received[d]][15:12]);
                errors++;
            end
            latency[d] = cycle - sent_at[received[d]];
            received[d]++;
        end
    end

    initial begin
        repeat (8) @(posedge clk);
        for (int n = 0; n < SETS; n++) begin
            @(posedge clk); #1;
            in_valid = 1;
            for (int i = 0; i < 16; i++) values[i] = 12'($urandom);
            if (n % 4 == 0) for (int i = 0; i < 16; i++) values[i] = 12'($urandom_range(3));      // many ties
            if (n < 16) begin values = '0; values[n] = 12'd1; end                                // every position
            expected[n] = model(values);
            sent_at[n] = cycle;
            sent = n + 1;
            if ($urandom_range(3) == 0) begin
                @(posedge clk); #1;
                in_valid = 0;
                repeat ($urandom_range(5)) @(posedge clk);
            end
        end
        @(posedge clk); #1 in_valid = 0;
        repeat (10) @(posedge clk);
        for (int d = 0; d < 3; d++) if (received[d] != SETS) begin
            $display("  design %0d gave %0d results, expected %0d", d, received[d], SETS);
            errors++;
        end
        $display("  cycles from input to result: chain %0d, tree %0d, pipelined %0d", latency[0], latency[1], latency[2]);
        if (errors == 0) $display("PASS: peak_tb (%0d sets, three designs)", SETS);
        else             $display("FAIL: peak_tb (%0d errors)", errors);
        $finish;
    end
endmodule
