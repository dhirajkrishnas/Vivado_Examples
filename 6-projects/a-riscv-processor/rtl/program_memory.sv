// One block RAM memory with two doors: one for instructions, one for data. The
// data door can write single bytes. The contents come from a file and become part
// of the bitstream, so the program is there as soon as the chip wakes up.
module program_memory #(
    parameter int    WORDS = 4096,
    parameter string FILE  = "program.mem"
) (
    input  logic                     clk,
    input  logic                     i_en,
    input  logic [$clog2(WORDS)-1:0] i_addr,
    output logic [31:0]              i_data,
    input  logic                     d_en,
    input  logic [3:0]               d_wstrb,
    input  logic [$clog2(WORDS)-1:0] d_addr,
    input  logic [31:0]              d_wdata,
    output logic [31:0]              d_rdata
);
    (* ram_style = "block" *) logic [31:0] memory [WORDS];
    initial $readmemh(FILE, memory);

    always_ff @(posedge clk) if (i_en) i_data <= memory[i_addr];

    always_ff @(posedge clk) if (d_en) begin
        for (int i = 0; i < 4; i++) if (d_wstrb[i]) memory[d_addr][8*i +: 8] <= d_wdata[8*i +: 8];
        d_rdata <= memory[d_addr];
    end
endmodule
