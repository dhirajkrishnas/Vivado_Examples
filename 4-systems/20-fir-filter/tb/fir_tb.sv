`timescale 1ns / 1ps
// Every design must give exactly the numbers that the formula gives. After that, the
// test listens: a low tone must come through and a high tone must be gone.
module fir_tb;
    `include "fir_coefficients.svh"
    localparam int COUNT = 1200;

    logic clk = 0, rst = 1;
    logic signed [15:0] sound [COUNT + 100];
    logic signed [15:0] expected [COUNT];
    logic signed [15:0] sample [3], result [3];
    logic [2:0] in_valid = '0, in_ready, out_valid;
    int sent [3] = '{0, 0, 0}, received [3] = '{0, 0, 0};
    int errors = 0, low = 0, high = 0, extreme = 0;

    fir_direct   u_direct   (.clk, .rst, .sample(sample[0]), .in_valid(in_valid[0]), .in_ready(in_ready[0]), .result(result[0]), .out_valid(out_valid[0]));
    fir_systolic u_systolic (.clk, .rst, .sample(sample[1]), .in_valid(in_valid[1]), .in_ready(in_ready[1]), .result(result[1]), .out_valid(out_valid[1]));
    fir_serial   u_serial   (.clk, .rst, .sample(sample[2]), .in_valid(in_valid[2]), .in_ready(in_ready[2]), .result(result[2]), .out_valid(out_valid[2]));
    always #5 clk = ~clk;

    function automatic int size(input int v);
        return v < 0 ? -v : v;
    endfunction

    // The textbook formula: the newest 32 samples, each times its coefficient.
    function automatic logic signed [15:0] formula(input int n);
        longint total = 16384;                       // half, for rounding
        for (int k = 0; k < TAPS; k++) if (n >= k) total += longint'(COEFFICIENT[k]) * longint'(sound[n-k]);
        total = total >>> 15;
        if (total > 32767)  begin total = 32767;  extreme++; end
        if (total < -32768) begin total = -32768; extreme++; end
        return 16'(total);
    endfunction

    // 0-399: a tone of 1 kHz. 400-799: 12 kHz. Then noise, and the loudest sound possible.
    initial begin
        for (int n = 0; n < COUNT + 100; n++) begin
            if (n < 400)       sound[n] = 16'(int'(10000.0 * $sin(6.283185307 * 1000.0  * n / 48000.0)));
            else if (n < 800)  sound[n] = 16'(int'(10000.0 * $sin(6.283185307 * 12000.0 * n / 48000.0 + 0.5)));
            else if (n < 1000) sound[n] = 16'($urandom);
            else if (n < COUNT) sound[n] = (COEFFICIENT[(1199 - n) % TAPS] >= 0) ? 16'sh7FFF : 16'sh8000;
            else               sound[n] = '0;
        end
        for (int n = 0; n < COUNT; n++) expected[n] = formula(n);
    end

    for (genvar d = 0; d < 3; d++) begin : g_each
        initial begin
            wait (!rst);
            while (sent[d] < COUNT + 100) begin
                @(negedge clk);
                in_valid[d] = ($urandom_range(3) != 0);
                sample[d]   = in_valid[d] ? sound[sent[d]] : 16'sh5555;
                @(posedge clk);
                if (in_valid[d] && in_ready[d]) sent[d]++;
            end
            @(negedge clk) in_valid[d] = 0;
        end
        always @(negedge clk) if (!rst && out_valid[d] === 1'b1 && received[d] < COUNT) begin
            if (result[d] !== expected[received[d]]) begin
                if (errors < 6) $display("  design %0d, result %0d: %0d, expected %0d", d, received[d], result[d], expected[received[d]]);
                errors++;
            end
            received[d]++;
        end
    end

    initial begin
        for (int d = 0; d < 3; d++) sample[d] = '0;
        repeat (5) @(negedge clk);
        rst = 0;
        fork : wait_all
            wait (received[0] == COUNT && received[1] == COUNT && received[2] == COUNT);
            repeat (200_000) @(posedge clk);
        join_any
        disable wait_all;
        for (int d = 0; d < 3; d++) if (received[d] != COUNT) begin $display("  design %0d gave %0d results", d, received[d]); errors++; end
        for (int n = 100; n < 400; n++) if (size(expected[n]) > low)  low  = size(expected[n]);
        for (int n = 500; n < 800; n++) if (size(expected[n]) > high) high = size(expected[n]);
        $display("  a tone of 1 kHz keeps %0d%% of its size, one of 12 kHz keeps %0d.%0d%%", low / 100, high / 100, (high / 10) % 10);
        if (low < 9700 || high > 100 || extreme == 0) errors++;
        if (errors == 0) $display("PASS: fir_tb (%0d samples, three designs)", COUNT);
        else             $display("FAIL: fir_tb (%0d errors)", errors);
        $finish;
    end
endmodule
