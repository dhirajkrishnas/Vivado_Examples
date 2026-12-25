`timescale 1ns / 1ps
// The only module: the clock, the wires, the design, and a start signal for UVM.
module fifo_uvm_tb;
    import uvm_pkg::*;
    import fifo_uvm_pkg::*;

    logic clk = 0;
    always #5 clk = ~clk;

    fifo_if bus (clk);
    sync_fifo #(.WIDTH(8), .DEPTH(DEPTH)) dut (
        .clk, .rst(bus.rst),
        .in_data(bus.in_data), .in_valid(bus.in_valid), .in_ready(bus.in_ready),
        .out_data(bus.out_data), .out_valid(bus.out_valid), .out_ready(bus.out_ready), .count(bus.count)
    );

    initial begin
        uvm_config_db#(virtual fifo_if)::set(null, "*", "vif", bus);
        uvm_top.set_timeout(1ms);              // a test that hangs is a test that fails
        run_test("fifo_test");
    end
endmodule
