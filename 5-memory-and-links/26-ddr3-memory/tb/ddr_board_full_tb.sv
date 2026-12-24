`timescale 1ps / 1ps
// The complete board: our design, the real controller, and Micron's model of the memory
// chip, which complains if a command comes a moment too early. Started by
// tcl/full_simulation.tcl.
module ddr_board_full_tb;
    logic clk = 0, ck_rst = 0;
    logic [3:0]  led;
    logic        uart_tx_pin;
    wire  [15:0] ddr3_dq;
    wire  [1:0]  ddr3_dqs_p, ddr3_dqs_n;
    wire  [13:0] ddr3_addr;
    wire  [2:0]  ddr3_ba;
    wire         ddr3_ras_n, ddr3_cas_n, ddr3_we_n, ddr3_reset_n;
    wire  [0:0]  ddr3_ck_p, ddr3_ck_n, ddr3_cke, ddr3_cs_n, ddr3_odt;
    wire  [1:0]  ddr3_dm;

    localparam int N = 11;                    // 2,048 bursts: 32 KB of the 256 MB
    ddr_board #(.BURSTS_LOG2(N)) dut (.*);
    ddr3_model memory (
        .rst_n(ddr3_reset_n), .ck(ddr3_ck_p), .ck_n(ddr3_ck_n), .cke(ddr3_cke), .cs_n(ddr3_cs_n),
        .ras_n(ddr3_ras_n), .cas_n(ddr3_cas_n), .we_n(ddr3_we_n), .dm_tdqs(ddr3_dm), .ba(ddr3_ba), .addr(ddr3_addr),
        .dq(ddr3_dq), .dqs(ddr3_dqs_p), .dqs_n(ddr3_dqs_n), .tdqs_n(), .odt(ddr3_odt)
    );
    always #5000 clk = ~clk;

    // MB per second: every burst has 16 bytes, every cycle takes 4 x 3.077 ns.
    function automatic int speed(input logic [31:0] cycles);
        return int'(16.0 * 2**N / (real'(cycles) * 4 * 3.077e-9) / 1.0e6);
    endfunction

    initial begin
        #200_000 ck_rst = 1;
        wait (led[0]);
        $display("  the controller has calibrated the memory after %0d us", $time / 1_000_000);
        wait (dut.done);
        #1_000_000;
        $display("  write %0d MB/s, read %0d MB/s, read with jumps %0d MB/s", speed(dut.write_cycles), speed(dut.read_cycles), speed(dut.jump_cycles));
        if (led === 4'b0101) $display("PASS: ddr_board_full_tb");
        else                 $display("FAIL: ddr_board_full_tb (%0d errors)", dut.errors);
        $finish;
    end
    initial begin
        #1_000_000_000;
        $display("FAIL: ddr_board_full_tb (nothing after 1 ms)");
        $finish;
    end
endmodule
