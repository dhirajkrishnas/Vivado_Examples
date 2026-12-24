`timescale 1ns / 1ps
// Sends numbered words through the FIFO for six pairs of clock speeds. Each word
// must arrive exactly once, in order. pointer_sync adds random metastability, so
// this also catches mistakes that an ordinary simulation cannot see.
module async_fifo_tb;
    localparam int WORDS = 5_000;
    realtime wr_half = 3.5, rd_half = 5.0;

    logic wr_clk = 0, rd_clk = 0, wr_rst = 1, rd_rst = 1;
    logic [15:0] in_data = 0, out_data, expected = 0;
    logic in_valid = 0, in_ready, out_valid, out_ready = 0;
    logic [4:0] rd_count;
    int errors = 0, sent = 0, taken = 0, full_seen = 0, empty_seen = 0, run;

    async_fifo #(.WIDTH(16), .DEPTH(16)) dut (.*);
    always #(wr_half) wr_clk = ~wr_clk;
    always #(rd_half) rd_clk = ~rd_clk;

    // Writer: offers a word most of the time, and keeps it until it is taken.
    always @(posedge wr_clk) begin
        #0.2;
        if (wr_rst) begin in_valid = 0; end
        else if (!in_valid) in_valid = ($urandom_range(3) != 0) && (sent < WORDS);
    end
    always @(posedge wr_clk) if (!wr_rst) begin
        if (in_valid && !in_ready) full_seen++;
        if (in_valid && in_ready) begin
            sent++;
            in_data  <= #0.1 in_data + 1'b1;
            in_valid <= #0.1 1'b0;
        end
    end

    // Reader: takes a word most of the time.
    always @(posedge rd_clk) out_ready <= #0.2 ($urandom_range(3) != 0);
    always @(posedge rd_clk) if (!rd_rst) begin
        if (!out_valid) empty_seen++;
        if (rd_count > sent - taken) begin
            if (errors < 5) $display("  run %0d: rd_count promises %0d words, but only %0d are there", run, rd_count, sent - taken);
            errors++;
        end
        if (out_valid && out_ready) begin
            if (out_data !== expected) begin
                if (errors < 5) $display("  run %0d: got word %0d, expected %0d", run, out_data, expected);
                errors++;
            end
            expected <= out_data + 1'b1;
            taken++;
        end
    end

    initial begin
        for (run = 0; run < 6; run++) begin
            wr_rst = 1; rd_rst = 1;
            case (run)
                0: begin wr_half = 3.5;  rd_half = 5.0;  end
                1: begin wr_half = 5.0;  rd_half = 3.5;  end
                2: begin wr_half = 5.0;  rd_half = 5.0;  end       // same speed, same phase
                3: begin wr_half = 5.0;  rd_half = 5.01; end       // almost the same: the phase drifts
                4: begin wr_half = 2.0;  rd_half = 15.3; end
                5: begin wr_half = 15.3; rd_half = 2.0;  end
            endcase
            #200;
            in_data = 0; expected = 0; sent = 0; taken = 0;
            @(negedge wr_clk) wr_rst = 0;
            @(negedge rd_clk) rd_rst = 0;
            fork : wait_for_all
                begin wait (sent == WORDS); #1000; disable wait_for_all; end
                begin #2_000_000; disable wait_for_all; end
            join
            if (expected != 16'(WORDS)) begin
                $display("  run %0d: %0d of %0d words arrived", run, expected, WORDS);
                errors++;
            end
        end
        $display("  FIFO was full %0d times and empty %0d times", full_seen, empty_seen);
        if (full_seen == 0 || empty_seen == 0) errors++;
        if (errors == 0) $display("PASS: async_fifo_tb (6 clock pairs, %0d words each)", WORDS);
        else             $display("FAIL: async_fifo_tb (%0d errors)", errors);
        $finish;
    end
endmodule
