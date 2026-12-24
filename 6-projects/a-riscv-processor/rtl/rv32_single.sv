// RV32I in the simplest possible way: every instruction takes one clock cycle.
// That needs a memory that answers in the same cycle, and a clock slow enough for
// the longest instruction. Use this one to understand, and to check the other one.
module rv32_single #(
    parameter logic [31:0] START = 32'h0000_0000
) (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] imem_addr,
    input  logic [31:0] imem_data,                  // in the same cycle
    output logic [31:0] dmem_addr,
    output logic [31:0] dmem_wdata,
    output logic [3:0]  dmem_wstrb,
    output logic        dmem_read,
    input  logic [31:0] dmem_rdata,                 // in the same cycle
    output logic        halted,
    // what the instruction did, for testing
    output logic        trace_valid,
    output logic [31:0] trace_pc,
    output logic [4:0]  trace_rd,                   // 0 if it wrote no register
    output logic [31:0] trace_value
);
    logic [31:0] pc, imm, a, b, alu_a, alu_b, alu_result, load_value, result, next_pc, store_data;
    logic [31:0] registers [32];
    logic [4:0]  rs1, rs2, rd;
    logic [3:0]  alu_op, strobe;
    logic [2:0]  funct3;
    logic uses_rs1, uses_rs2, writes_rd, alu_a_is_pc, alu_b_is_imm, is_load, is_store, is_branch, is_jump;
    logic result_is_next_pc, halt, taken;

    initial for (int i = 0; i < 32; i++) registers[i] = '0;

    assign imem_addr = pc;
    rv32_decode u_decode (.instr(imem_data), .*);

    assign a = (rs1 == 0) ? '0 : registers[rs1];
    assign b = (rs2 == 0) ? '0 : registers[rs2];
    assign alu_a = alu_a_is_pc  ? pc  : a;
    assign alu_b = alu_b_is_imm ? imm : b;
    rv32_alu    u_alu    (.a(alu_a), .b(alu_b), .op(alu_op), .result(alu_result));
    rv32_branch u_branch (.a, .b, .funct3, .taken);

    wire run = !rst && !halted;
    assign dmem_addr = alu_result;
    assign dmem_read = run && is_load;
    rv32_store_align u_store (.value(b), .offset(alu_result[1:0]), .size(funct3[1:0]), .data(store_data), .strobe);
    assign dmem_wdata = store_data;
    assign dmem_wstrb = (run && is_store) ? strobe : 4'b0000;
    rv32_load_align u_load (.data(dmem_rdata), .offset(alu_result[1:0]), .funct3, .value(load_value));

    wire [31:0] pc_plus_4 = pc + 32'd4;
    assign result  = is_load ? load_value : result_is_next_pc ? pc_plus_4 : alu_result;
    assign next_pc = (is_jump || (is_branch && taken)) ? {alu_result[31:1], 1'b0} : pc_plus_4;

    always_ff @(posedge clk) begin
        if (rst) begin
            pc     <= START;
            halted <= 1'b0;
        end else if (!halted) begin
            if (halt) halted <= 1'b1;
            else      pc     <= next_pc;
        end
        if (run && !halt && writes_rd) registers[rd] <= result;
    end

    assign trace_valid = run && !halt;
    assign trace_pc    = pc;
    assign trace_rd    = writes_rd ? rd : 5'd0;
    assign trace_value = result;
endmodule
