// The single-cycle processor with a small memory around it, to measure its speed.
module speed_single (
    input  logic       clk,
    input  logic       rst,
    output logic       halted
);
    logic [31:0] ia, id, da, dw, dr;
    logic [3:0]  ws;
    (* ram_style = "distributed" *) logic [31:0] code [256];
    (* ram_style = "distributed" *) logic [31:0] data [256];
    initial $readmemh("program.mem", code, 0, 255);

    rv32_single u_cpu (.clk, .rst, .imem_addr(ia), .imem_data(id), .dmem_addr(da), .dmem_wdata(dw), .dmem_wstrb(ws),
        .dmem_read(), .dmem_rdata(dr), .halted, .trace_valid(), .trace_pc(), .trace_rd(), .trace_value());

    assign id = code[ia[9:2]];
    assign dr = data[da[9:2]];
    always_ff @(posedge clk) for (int i = 0; i < 4; i++) if (ws[i]) data[da[9:2]][8*i +: 8] <= dw[8*i +: 8];
endmodule
