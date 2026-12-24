// The same memory with a clocked read, so it fits in half of one block RAM.
// The price is one cycle: read_data belongs to the address of the cycle before.
// Reading a word in the same cycle that it is written gives the old value.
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
        if (write) memory[write_address] <= write_data;
        read_data <= memory[read_address];
    end
endmodule
