// All the wires of the FIFO in one bundle. The clocking blocks fix *when* the
// testbench looks at them and when it changes them, so nothing races the clock.
interface fifo_if (input logic clk);
    logic       rst;
    logic [7:0] in_data, out_data;
    logic       in_valid, in_ready, out_valid, out_ready;
    logic [4:0] count;

    clocking drive @(posedge clk);
        default input #1step output #1ns;
        output rst, in_data, in_valid, out_ready;
        input  in_ready, out_valid;
    endclocking

    clocking watch @(posedge clk);
        default input #1step;
        input rst, in_data, in_valid, in_ready, out_data, out_valid, out_ready, count;
    endclocking
endinterface
