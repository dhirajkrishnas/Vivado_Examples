`timescale 1ns / 1ps
// Writes and reads all three memories at random and compares them with a simple
// model. Addresses stay below 16 for half of the test, so that reading and
// writing the same word in the same cycle happens often. At the end it checks that
// a reset clears the registers and leaves the other two alone.
module rams_tb;
    reg clk = 0, rst = 1, write = 0;
    reg [8:0]  wa = 0, ra = 0;
    reg [15:0] wd = 0;
    wire [15:0] from_registers, from_lut, from_block;
    reg [15:0] model [0:511];
    reg [15:0] block_expected;
    integer i, clashes = 0, errors = 0;

    ram_registers u_registers (.clk(clk), .rst(rst), .write(write), .write_address(wa), .write_data(wd), .read_address(ra), .read_data(from_registers));
    ram_lut       u_lut       (.clk(clk), .write(write), .write_address(wa), .write_data(wd), .read_address(ra), .read_data(from_lut));
    ram_block     u_block     (.clk(clk), .write(write), .write_address(wa), .write_data(wd), .read_address(ra), .read_data(from_block));
    always #5 clk = ~clk;

    task check(input [15:0] got, input [15:0] want, input [8*10-1:0] name);
        if (got !== want) begin
            if (errors < 5) $display("  %0s: address %0d gave %h, expected %h", name, ra, got, want);
            errors = errors + 1;
        end
    endtask

    initial begin
        repeat (2) @(negedge clk);
        rst = 0;
        for (i = 0; i < 512; i = i + 1) begin                // fill, so nothing is unknown
            write = 1; wa = i[8:0]; wd = $urandom; model[i] = wd;
            @(negedge clk);
        end
        for (i = 0; i < 20000; i = i + 1) begin
            write = $urandom;
            wa = $urandom; ra = $urandom; wd = $urandom;
            if (i < 10000) begin wa = wa & 9'd15; ra = ra & 9'd15; end
            if (write && wa == ra) clashes = clashes + 1;
            #1;
            check(from_registers, model[ra], "registers");   // answers at once
            check(from_lut,       model[ra], "LUT RAM");
            block_expected = model[ra];                      // answers after the edge
            @(negedge clk);
            check(from_block, block_expected, "block RAM");
            if (write) model[wa] = wd;
        end
        write = 0; rst = 1; @(negedge clk); rst = 0;         // one cycle clears all 512 words
        for (i = 0; i < 512; i = i + 1) begin
            ra = i[8:0];
            @(negedge clk);
            check(from_registers, 16'd0,    "registers");
            check(from_lut,       model[i], "LUT RAM");
            check(from_block,     model[i], "block RAM");
        end
        if (errors == 0) $display("PASS: rams_tb (20000 cycles, %0d same-address clashes, 1 reset)", clashes);
        else             $display("FAIL: rams_tb (%0d errors)", errors);
        $finish;
    end
endmodule
