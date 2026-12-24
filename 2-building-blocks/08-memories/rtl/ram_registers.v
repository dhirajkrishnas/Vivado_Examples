// 512 words of 16 bits, with a reset that clears them all at once.
// No memory block in the chip can do that, so Vivado has to build this out of
// 8,192 separate flip-flops. Usually a mistake.
module ram_registers (
    input  wire        clk,
    input  wire        rst,
    input  wire        write,
    input  wire [8:0]  write_address,
    input  wire [15:0] write_data,
    input  wire [8:0]  read_address,
    output wire [15:0] read_data
);
    reg [15:0] memory [0:511];
    integer i;

    always @(posedge clk) begin
        if (rst) for (i = 0; i < 512; i = i + 1) memory[i] <= 16'd0;
        else if (write) memory[write_address] <= write_data;
    end

    assign read_data = memory[read_address];
endmodule
