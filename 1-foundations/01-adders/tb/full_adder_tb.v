`timescale 1ns / 1ps
// Three inputs have only eight combinations, so try them all.
module full_adder_tb;
    reg a, b, carry_in;
    wire sum, carry_out;
    integer i, errors;

    full_adder dut (.a(a), .b(b), .carry_in(carry_in), .sum(sum), .carry_out(carry_out));

    initial begin
        errors = 0;
        for (i = 0; i < 8; i = i + 1) begin
            {a, b, carry_in} = i[2:0];
            #10;
            if ({carry_out, sum} !== a + b + carry_in) begin
                $display("  %b + %b + %b gave %b%b", a, b, carry_in, carry_out, sum);
                errors = errors + 1;
            end
        end
        if (errors == 0) $display("PASS: full_adder_tb (8 combinations)");
        else             $display("FAIL: full_adder_tb (%0d errors)", errors);
        $finish;
    end
endmodule
