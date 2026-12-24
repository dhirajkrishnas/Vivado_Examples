`timescale 1ns / 1ps
// Reads every possible value from a pretend ADC. The delays of the FPGA's own
// pins are included, because they are what makes this design hard.
module adc_reader_tb;
    localparam real PIN_OUT = 7.0, PIN_IN = 2.0;      // slow-corner delays, rounded up

    reg clk = 0, rst = 1, start = 0;
    reg  [7:0] level = 0;
    wire [7:0] sample;
    wire done, cs_n, sclk, miso;
    wire #(PIN_OUT) cs_n_pin = cs_n;
    wire #(PIN_OUT) sclk_pin = sclk;
    wire #(PIN_IN)  miso_in  = miso;
    integer i, wait_cycles, errors = 0;
    realtime cs_changed = 0;

    adc_reader dut (.clk(clk), .rst(rst), .start(start), .sample(sample), .done(done),
                    .cs_n(cs_n), .sclk(sclk), .miso(miso_in));
    adc_model  adc (.cs_n(cs_n_pin), .sclk(sclk_pin), .level(level), .miso(miso));
    always #5 clk = ~clk;

    // The ADC wants cs_n to be steady for 10 ns before every falling edge of sclk.
    always @(cs_n_pin) cs_changed = $realtime;
    always @(negedge sclk_pin) if (!rst && $realtime - cs_changed < 10.0) begin
        $display("  cs_n changed only %0.1f ns before sclk fell", $realtime - cs_changed);
        errors = errors + 1;
    end

    initial begin
        repeat (4) @(negedge clk);
        rst = 0;
        for (i = 0; i < 256; i = i + 1) begin
            level = i[7:0] ^ 8'hA5;
            start = 1;
            @(negedge cs_n) start = 0;
            wait_cycles = 0;
            while (!done && wait_cycles < 60) begin @(negedge clk); wait_cycles = wait_cycles + 1; end
            if (!done || sample !== level) begin
                if (errors < 5) $display("  read %h, but the ADC measured %h", sample, level);
                errors = errors + 1;
            end
            wait (cs_n);
        end
        if (errors == 0) $display("PASS: adc_reader_tb (256 samples)");
        else             $display("FAIL: adc_reader_tb (%0d errors)", errors);
        $finish;
    end
endmodule
