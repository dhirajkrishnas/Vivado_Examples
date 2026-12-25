`timescale 1ns / 1ps
// Presses a bouncing button and reads the recording from the serial line, as a
// terminal program would. All times are shortened: a sample takes 80 ns. The button then
// stays down, which must not send another line. A second press must.
module capture_board_tb;
    localparam int BIT = 4;

    logic clk = 0, btnC = 1, btnL = 0, RsTx;
    logic [0:0] led;
    byte line [1100];
    int length = 0, errors = 0, changes = 0, first_clean = -1, repeats = 0;
    logic [7:0] received;
    logic quiet = 0;                                 // no line may start now
    always @(negedge RsTx) if (quiet) begin
        $display("  a line was sent without a new press");
        errors++;
        quiet = 0;
    end

    capture_board #(.STABLE_CYCLES(2000), .SAMPLE_CYCLES(8), .CLKS_PER_BIT(BIT)) dut (.*);
    always #5 clk = ~clk;

    task automatic expect_true(input logic ok, input string what);
        if (!ok) begin $display("  %s", what); errors++; end
    endtask

    // The letters A to F stand for 10 to 15.
    function automatic logic [3:0] digit(input byte c);
        return (c >= "A") ? 4'(c - "A" + 10) : 4'(c - "0");
    endfunction

    initial begin                                    // press, bounce a few times, stay down
        #200 btnC = 0;
        #8000;
        repeat (4) begin btnL = 1; #900 btnL = 0; #500; end
        btnL = 1;
    end

    initial begin
        do begin
            @(negedge RsTx);
            #(BIT * 15);                             // the middle of bit 0
            for (int i = 0; i < 8; i++) begin received[i] = RsTx; #(BIT * 10); end
            line[length++] = received;
        end while (received != 8'h0A && length < 1100);

        expect_true(length == 1026, $sformatf("%0d characters, expected 1026", length));
        expect_true(line[63] == "0" && line[64] == "1", "the press is not at position 64");
        for (int i = 1; i < 1024; i++) begin
            if (((digit(line[i]) ^ digit(line[i-1])) & 4'd1) != 0) changes++;
            if (first_clean < 0 && (digit(line[i]) & 4'd2) != 0) first_clean = i;
        end
        expect_true(changes == 9, $sformatf("%0d changes of the button, expected 9", changes));
        // The button is still after 5600 ns, which is 70 samples. Then the debouncer waits 2000 cycles.
        expect_true(first_clean >= 64 + 70 + 249 && first_clean <= 64 + 70 + 252, $sformatf("debounced at sample %0d", first_clean));
        $write("  the line, with repeats counted:");
        for (int i = 0; i < 1024; i++) begin
            repeats++;
            if (line[i+1] != line[i]) begin $write(" %0dx%c", repeats, line[i]); repeats = 0; end
        end
        $display("");
        $display("  recorded: %0d bounces, debounced after %0d samples", (changes - 1) / 2, first_clean - 64);

        #1000 quiet = 1;                             // the line is finished, the button still down
        #200_000;                                    // more than two recordings long
        repeat (3) begin btnL = 0; #700 btnL = 1; #300; end
        btnL = 0;                                    // letting go bounces as well
        #200_000 quiet = 0;
        btnL = 1;
        fork : second_press
            begin @(negedge RsTx); disable second_press; end
            begin #200_000 expect_true(0, "the second press sent nothing"); disable second_press; end
        join
        if (errors == 0) $display("PASS: capture_board_tb");
        else             $display("FAIL: capture_board_tb (%0d errors)", errors);
        $finish;
    end
    initial begin #2_000_000 $display("FAIL: capture_board_tb (no line received)"); $finish; end
endmodule
