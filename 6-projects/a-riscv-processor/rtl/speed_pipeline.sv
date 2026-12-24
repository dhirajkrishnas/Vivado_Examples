// The pipelined processor with block RAM around it, to measure its speed.
module speed_pipeline (
    input  logic       clk,
    input  logic       rst,
    output logic       halted
);
    logic [31:0] ia, id, da, dw, dr;
    logic [3:0]  ws;
    logic        ien, read;

    rv32_pipeline u_cpu (.clk, .rst, .imem_addr(ia), .imem_en(ien), .imem_data(id), .dmem_addr(da), .dmem_wdata(dw), .dmem_wstrb(ws),
        .dmem_read(read), .dmem_rdata(dr), .halted, .trace_valid(), .trace_pc(), .trace_rd(), .trace_value());
    program_memory #(.WORDS(4096)) u_memory (.clk, .i_en(ien), .i_addr(ia[13:2]), .i_data(id),
        .d_en(read || (ws != 0)), .d_wstrb(ws), .d_addr(da[13:2]), .d_wdata(dw), .d_rdata(dr));
endmodule
