// PLANTED BUG. The tests must fail with this file.
module ram_block (
    input  wire        clk,
    input  wire        write,
    input  wire [8:0]  write_address,
    input  wire [15:0] write_data,
    input  wire [8:0]  read_address,
    output reg  [15:0] read_data
);
    reg [15:0] memory [0:511];

    always @(posedge clk) begin
        if (write) memory[write_address] = write_data;
        read_data <= memory[read_address];
    end
endmodule
