`timescale 1ns / 1ps
// Two 8-bit numbers and a carry make 131,072 cases, which is still quick to try
// in full. Both adders must give the right answer every time.
module adders_tb;
    reg  [7:0] a, b;
    reg        carry_in;
    wire [8:0] ripple, plus;
    reg  [8:0] expected;
    integer i, errors;

    ripple_adder #(.WIDTH(8)) u_ripple (.a(a), .b(b), .carry_in(carry_in), .sum(ripple[7:0]), .carry_out(ripple[8]));
    plus_adder   #(.WIDTH(8)) u_plus   (.a(a), .b(b), .carry_in(carry_in), .sum(plus[7:0]),   .carry_out(plus[8]));

    initial begin
        errors = 0;
        for (i = 0; i < 131072; i = i + 1) begin
            {carry_in, a, b} = i[16:0];
            #1;
            expected = a + b + carry_in;
            if (ripple !== expected || plus !== expected) begin
                if (errors < 5) $display("  %0d + %0d + %0d: ripple=%0d plus=%0d", a, b, carry_in, ripple, plus);
                errors = errors + 1;
            end
        end
        if (errors == 0) $display("PASS: adders_tb (131072 cases, both adders)");
        else             $display("FAIL: adders_tb (%0d errors)", errors);
        $finish;
    end
endmodule
