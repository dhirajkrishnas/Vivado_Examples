`timescale 1ns / 1ps
// 1000 pulses in, 1000 pulses out, each exactly one cycle long: from a fast clock
// to a slow one, then the other way round.
module pulse_crossing_tb;
    reg from_clk = 0, to_clk = 0, from_rst = 1, pulse_in = 0;
    reg slow_receiver = 1;
    wire pulse_out;
    integer i, received = 0, errors = 0;

    pulse_crossing dut (.from_clk(from_clk), .from_rst(from_rst), .pulse_in(pulse_in), .to_clk(to_clk), .pulse_out(pulse_out));
    always #(slow_receiver ? 2.0 : 13.7) from_clk = ~from_clk;
    always #(slow_receiver ? 13.7 : 2.0) to_clk = ~to_clk;
    always @(negedge to_clk) if (pulse_out === 1'b1) received = received + 1;

    task send_all;
        begin
            received = 0;
            for (i = 0; i < 1000; i = i + 1) begin
                @(negedge from_clk) pulse_in = 1;
                @(negedge from_clk) pulse_in = 0;
                #(82.2 + (i % 13));                   // three slow cycles, then a bit more
            end
            #200;
            if (received != 1000) begin
                $display("  sent 1000 pulses, received %0d", received);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        #100 from_rst = 0;
        #100 send_all;
        slow_receiver = 0;
        #100 send_all;
        if (errors == 0) $display("PASS: pulse_crossing_tb (2 x 1000 pulses)");
        else             $display("FAIL: pulse_crossing_tb (%0d errors)", errors);
        $finish;
    end
endmodule
