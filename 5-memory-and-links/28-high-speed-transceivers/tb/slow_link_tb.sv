`timescale 1ns / 1ps
// A cable with a delay that nobody knows, and later with noise. Also measures what the
// code promises: never more than five equal bits, and as many ones as zeros.
module slow_link_tb;
    logic clk = 0, rst = 1, in_ready, line_out, line_in, out_valid, up, in_valid, quiet = 1;
    logic [7:0]  tx_data, out_data;
    logic        tx_valid;
    logic [31:0] received, errors;
    int failures = 0;
    always #5 clk = ~clk;

    link_tester #(.WIDTH(8)) u_tester (.clk, .rst(rst || !up), .tx_data, .tx_valid, .tx_ready(in_ready && !quiet), .rx_data(out_data), .rx_valid(out_valid), .received, .errors);
    assign in_valid = tx_valid && !quiet;
    slow_link dut (.clk, .rst, .in_data(tx_data), .in_valid, .in_ready, .line_out, .line_in, .out_data, .out_valid, .up);

    // --- the cable ---
    logic [63:0] cable = '0;
    int          delay = 0;
    logic        noise = 0;
    always @(posedge clk) cable <= {cable[62:0], line_out};
    assign line_in = cable[delay] ^ noise;

    // --- the promises of the code ---
    int  sum = 0, highest = 0, lowest = 0, run = 0, longest = 0, settle = 0;
    logic last = 0;
    always @(posedge clk) begin
        if (rst) begin sum = 0; run = 0; settle = 0; highest = 0; lowest = 0; end
        else if (settle < 30) settle++;
        else begin
            sum += line_out ? 1 : -1;
            if (sum > highest) highest = sum;
            if (sum < lowest)  lowest  = sum;
            run  = (line_out == last) ? run + 1 : 1;
            last = line_out;
            if (run > longest) longest = run;
        end
    end

    task complain(input string what);
        failures++;
        $display("  %0t: %s", $time, what);
    endtask

    initial begin
        // Every distance must work, because the receiver has to find the bytes by itself.
        for (int d = 0; d < 12; d++) begin
            rst = 1; quiet = 1; delay = d;
            repeat (100) @(negedge clk);
            rst = 0;
            repeat (400) @(negedge clk);
            if (!up) complain("the receiver did not find the bytes");
            quiet = 0;
            repeat (10 * 600) @(negedge clk);         // all 256 bytes, twice
            if (errors != 0)    complain("wrong bytes");
            if (received < 590) complain("bytes are missing");
        end
        $display("  longest row of equal bits: %0d.  Ones minus zeros: from %0d to %0d", longest, lowest, highest);
        if (longest > 5)           complain("too many equal bits in a row");
        if (highest - lowest > 12) complain("the ones and zeros are not in balance");

        // One flipped bit costs a byte or two, and then everything goes on.
        noise = 1; @(negedge clk); noise = 0;
        repeat (3000) @(negedge clk);
        if (!up)              complain("one flipped bit broke the link");
        if (errors == 0 || errors > 3) complain("one flipped bit must give one to three errors");
        // A broken cable must be noticed.
        delay = 63; force line_in = 1'b0;
        repeat (500) @(negedge clk);
        if (up) complain("the link still looks good without a cable");

        if (failures == 0) $display("PASS: slow_link_tb");
        else               $display("FAIL: slow_link_tb (%0d errors)", failures);
        $finish;
    end
endmodule
