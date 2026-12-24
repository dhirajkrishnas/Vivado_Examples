// The same memory without the reset. The read happens without a clock, which
// LUT RAM ("distributed RAM") can do and block RAM cannot.
module ram_lut (
    input  wire        clk,
    input  wire        write,
    input  wire [8:0]  write_address,
    input  wire [15:0] write_data,
    input  wire [8:0]  read_address,
    output wire [15:0] read_data        // follows read_address in the same cycle
);
    reg [15:0] memory [0:511];

    always @(posedge clk) begin
        if (write) memory[write_address] <= write_data;
    end

    assign read_data = memory[read_address];
endmodule
