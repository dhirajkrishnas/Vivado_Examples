`timescale 1ns / 1ps
// Two 8-bit numbers and a carry make 131,072 cases, which is still quick to try
// in full. Both adders must give the right answer every time, and so must the
// board design, which has no carry input.
module adders_tb;
    reg  [7:0] a, b;
    reg        carry_in;
    wire [8:0] ripple, plus;
    wire [15:0] led;
    reg  [8:0] expected;
    integer i, errors;

    ripple_adder #(.WIDTH(8)) u_ripple (.a(a), .b(b), .carry_in(carry_in), .sum(ripple[7:0]), .carry_out(ripple[8]));
    plus_adder   #(.WIDTH(8)) u_plus   (.a(a), .b(b), .carry_in(carry_in), .sum(plus[7:0]),   .carry_out(plus[8]));
    adder_board u_board (.sw({b, a}), .led(led));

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
            // led[8:0] is the sum, and led[15] must stay off: the adders agree.
            if (!carry_in && led !== {7'b0, expected}) begin
                if (errors < 5) $display("  board: %0d + %0d: led=%b", a, b, led);
                errors = errors + 1;
            end
        end
        if (errors == 0) $display("PASS: adders_tb (131072 cases, both adders and the board)");
        else             $display("FAIL: adders_tb (%0d errors)", errors);
        $finish;
    end
endmodule
