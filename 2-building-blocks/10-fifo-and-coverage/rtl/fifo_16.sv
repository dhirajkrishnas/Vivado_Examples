// sync_fifo with 16 places, for measuring its size and speed.
module fifo_16 (
    input  logic       clk, rst,
    input  logic [7:0] in_data,
    input  logic       in_valid,
    output logic       in_ready,
    output logic [7:0] out_data,
    output logic       out_valid,
    input  logic       out_ready,
    output logic [4:0] count
);
    sync_fifo #(.WIDTH(8), .DEPTH(16)) u_fifo (.*);
endmodule
