`timescale 1ns / 1ps
// Switches the computer on and reads what its C program prints. It also counts, to see how
// many cycles an instruction of a real program needs.
module computer_tb;
    localparam int BIT = 4;
    logic clk = 0, btnC = 1, RsTx;
    logic [15:0] sw = 0, led;
    logic [7:0]  c;
    string       line = "";
    int          errors = 0, lines = 0, instructions = 0, cycles = 0;

    computer #(.CLKS_PER_BIT(BIT)) dut (.*);
    always #5 clk = ~clk;
    initial #100 btnC = 0;
    always @(negedge clk) if (!btnC && !dut.rst && !dut.halted) begin
        cycles++;
        if (dut.u_cpu.trace_valid) instructions++;
    end

    task automatic check_line(input string want);
        if (line != want) begin $display("  expected \"%s\"", want); errors++; end
    endtask

    initial forever begin
        @(negedge RsTx);
        #(BIT * 15);
        for (int i = 0; i < 8; i++) begin c[i] = RsTx; #(BIT * 10); end
        if (c == 8'h0A) begin
            $display("  | %s", line);
            if (lines == 0) check_line("Hello from RISC-V!");
            if (lines == 1) check_line("Primes: 2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59");
            lines++;
            line = "";
        end else if (c != 8'h0D) line = {line, string'(c)};
    end

    initial begin
        #200;
        fork : until_done
            wait (dut.halted);
            #5_000_000;
        join_any
        disable until_done;
        if (!dut.halted) begin $display("  the program did not finish"); errors++; end
        #2000;
        if (lines != 3)   begin $display("  %0d lines, expected 3", lines); errors++; end
        if (led != 16'd17) begin $display("  the LEDs show %0d, expected 17", led); errors++; end
        if (instructions > 0) $display("  %0d instructions in %0d cycles: %0d.%02d cycles per instruction", instructions, cycles,
            cycles / instructions, (cycles * 100 / instructions) % 100);
        if (errors == 0) $display("PASS: computer_tb");
        else             $display("FAIL: computer_tb (%0d errors)", errors);
        $finish;
    end
endmodule
