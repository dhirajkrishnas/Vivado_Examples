`timescale 1ns / 1ps
// Tries every operation on every pair of numbers: 524,288 cases.
//
// The expected answers are worked out a different way from the design (whole
// numbers, loops, if statements). Copying the design's own formulas here would
// copy its mistakes too.
//
// The board design gets the same numbers through its switches and buttons, which
// checks that every wire goes to the right place.
module calculator_alu_tb;
    reg  [7:0] a, b;
    reg  [2:0] op;
    wire [7:0] result;
    wire       carry, zero;
    wire [15:0] led;
    integer x, y, k, i, want, want_carry, errors;

    calculator_alu dut (.a(a), .b(b), .op(op), .result(result), .carry(carry), .zero(zero));
    calculator_board board (.sw({b, a}), .btnL(op[2]), .btnU(op[1]), .btnR(op[0]), .led(led));

    initial begin
        errors = 0;
        for (i = 0; i < 524288; i = i + 1) begin
            // op changes fastest, so a result remembered from the previous
            // operation shows up as an error.
            {a, b, op} = i[18:0];
            x = a; y = b;
            #1;
            want_carry = 0;
            case (op)
                0: begin want = x + y; want_carry = (want > 255); end
                1: begin want = x - y; want_carry = (want < 0);   end
                2: if (x < y) want = x; else want = y;
                3: if (x > y) want = x; else want = y;
                4: if (x > y) want = x - y; else want = y - x;
                5: want = (x + y) / 2;
                6: begin want = 0; for (k = 0; k < 8; k = k + 1) want = want * 2 + ((x >> k) % 2); end
                7: begin want = 0; for (k = 0; k < 8; k = k + 1) want = want + ((x >> k) % 2); end
            endcase
            want = want & 255;
            if (result !== want[7:0] || carry !== want_carry[0] || zero !== (want == 0)) begin
                if (errors < 5)
                    $display("  op=%0d a=%0d b=%0d: result=%0d carry=%b zero=%b, expected %0d %0d",
                             op, a, b, result, carry, zero, want, want_carry);
                errors = errors + 1;
            end else if (led !== {carry, zero, 6'b0, result}) begin
                if (errors < 5) $display("  board: op=%0d a=%0d b=%0d: led=%b", op, a, b, led);
                errors = errors + 1;
            end
        end
        if (errors == 0) $display("PASS: calculator_alu_tb (524288 cases, ALU and board)");
        else             $display("FAIL: calculator_alu_tb (%0d errors)", errors);
        $finish;
    end
endmodule
