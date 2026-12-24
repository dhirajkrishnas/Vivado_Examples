// RV32I with five stages, like an assembly line. Every stage works on a different
// instruction, so one instruction finishes per cycle even though each takes five.
//
//   FETCH     send the address to the instruction memory
//   DECODE    the instruction arrives; read the registers
//   EXECUTE   calculate, and decide about branches
//   MEMORY    send the address to the data memory
//   WRITE     the data arrives; write the register
//
// Three things can go wrong on an assembly line, and each has its cure:
//
//   1. A result is needed before it is written.   FORWARDING: take it from MEMORY or WRITE.
//   2. The result of a load is needed at once.    STALL: wait until it is there.
//   3. A branch goes somewhere else.              FLUSH: throw away the two instructions behind it.
module rv32_pipeline #(
    parameter logic [31:0] START = 32'h0000_0000
) (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] imem_addr,
    output logic        imem_en,                    // keep the old instruction when 0
    input  logic [31:0] imem_data,                  // one cycle later
    output logic [31:0] dmem_addr,
    output logic [31:0] dmem_wdata,
    output logic [3:0]  dmem_wstrb,
    output logic        dmem_read,
    input  logic [31:0] dmem_rdata,                 // one cycle later
    output logic        halted,
    // each instruction that finishes, for testing
    output logic        trace_valid,
    output logic [31:0] trace_pc,
    output logic [4:0]  trace_rd,                   // 0 if it wrote no register
    output logic [31:0] trace_value
);
    // What later stages need to know about an instruction.
    typedef struct packed {
        logic        valid;
        logic [31:0] pc;
        logic [4:0]  rd;                            // 0 if it writes no register
        logic        is_load, is_store;
        logic [2:0]  funct3;
        logic        halt;
    } info_t;

    logic        stall, redirect, stopping;
    logic [31:0] redirect_pc;

    // ------------------------------------------------------------ FETCH ----
    logic [31:0] pc_f, pc_d;
    logic        valid_d;

    assign imem_addr = pc_f;
    assign imem_en   = !stall;

    always_ff @(posedge clk) begin
        if (rst) begin
            pc_f    <= START;
            pc_d    <= START;
            valid_d <= 1'b0;
        end else if (redirect) begin
            pc_f    <= redirect_pc;
            valid_d <= 1'b0;                        // the one being fetched is wrong
        end else if (!stall) begin
            pc_f    <= pc_f + 32'd4;
            pc_d    <= pc_f;
            valid_d <= !stopping;
        end
    end

    // ----------------------------------------------------------- DECODE ----
    logic [4:0]  rs1, rs2, rd;
    logic [31:0] imm;
    logic [3:0]  alu_op;
    logic [2:0]  funct3;
    logic uses_rs1, uses_rs2, writes_rd, alu_a_is_pc, alu_b_is_imm, is_load, is_store, is_branch, is_jump;
    logic result_is_next_pc, halt;
    rv32_decode u_decode (.instr(imem_data), .*);

    info_t       w;                                 // the instruction in WRITE
    logic [31:0] result_w;

    (* ram_style = "distributed" *) logic [31:0] registers [32];
    initial for (int i = 0; i < 32; i++) registers[i] = '0;
    always_ff @(posedge clk) if (w.valid && w.rd != 0) registers[w.rd] <= result_w;

    // A register that is being written in this very cycle: take the new value.
    // Register 0 is never written, so it stays 0.
    wire [31:0] a_d = (w.valid && w.rd != 0 && w.rd == rs1) ? result_w : registers[rs1];
    wire [31:0] b_d = (w.valid && w.rd != 0 && w.rd == rs2) ? result_w : registers[rs2];

    // ---------------------------------------------------------- EXECUTE ----
    info_t       x;
    logic [31:0] a_x, b_x, imm_x;
    logic [4:0]  rs1_x, rs2_x;
    logic [3:0]  alu_op_x;
    logic        a_is_pc_x, b_is_imm_x, is_branch_x, is_jump_x, next_pc_x;

    // Cure 2: this instruction wants the result of a load that has not arrived yet. It
    // waits here until the load is in WRITE.
    info_t       m;                                 // the instruction in MEMORY
    wire load_in_x = x.valid && x.is_load && (x.rd != 0) && ((uses_rs1 && rs1 == x.rd) || (uses_rs2 && rs2 == x.rd));
    wire load_in_m = m.valid && m.is_load && (m.rd != 0) && ((uses_rs1 && rs1 == m.rd) || (uses_rs2 && rs2 == m.rd));
    assign stall = valid_d && (load_in_x || load_in_m);

    always_ff @(posedge clk) begin
        x.valid    <= valid_d && !stall && !redirect && !stopping && !rst;
        x.pc       <= pc_d;
        x.rd       <= writes_rd ? rd : 5'd0;
        x.is_load  <= is_load;
        x.is_store <= is_store;
        x.funct3   <= funct3;
        x.halt     <= halt;
        {a_x, b_x, imm_x, rs1_x, rs2_x} <= {a_d, b_d, imm, rs1, rs2};
        {alu_op_x, a_is_pc_x, b_is_imm_x} <= {alu_op, alu_a_is_pc, alu_b_is_imm};
        {is_branch_x, is_jump_x, next_pc_x} <= {is_branch, is_jump, result_is_next_pc};
    end

    // Cure 1: the newest value of each register, wherever it is right now.
    // Never loaded data: whoever needs that has waited in DECODE. The memory is slow, and
    // memory plus ALU in one cycle would be the slowest path of the whole processor.
    logic [31:0] value_m, value_w, a, b, alu_result;
    logic        taken;
    always_comb begin
        a = a_x;
        if (w.valid && w.rd != 0 && w.rd == rs1_x) a = value_w;
        if (m.valid && m.rd != 0 && m.rd == rs1_x) a = value_m;      // newer, so it wins
        b = b_x;
        if (w.valid && w.rd != 0 && w.rd == rs2_x) b = value_w;
        if (m.valid && m.rd != 0 && m.rd == rs2_x) b = value_m;
    end

    rv32_alu    u_alu    (.a(a_is_pc_x ? x.pc : a), .b(b_is_imm_x ? imm_x : b), .op(alu_op_x), .result(alu_result));
    rv32_branch u_branch (.a, .b, .funct3(x.funct3), .taken);

    // Cure 3.
    assign redirect    = x.valid && (is_jump_x || (is_branch_x && taken));
    assign redirect_pc = {alu_result[31:1], 1'b0};

    always_ff @(posedge clk) begin                  // after a halt, let nothing more in
        if (rst)                      stopping <= 1'b0;
        else if (x.valid && x.halt)   stopping <= 1'b1;
    end

    // ----------------------------------------------------------- MEMORY ----
    logic [31:0] store_m;
    logic [3:0]  strobe;
    always_ff @(posedge clk) begin
        m       <= x;
        m.valid <= x.valid && !stopping && !rst;
        value_m <= next_pc_x ? x.pc + 32'd4 : alu_result;           // for loads and stores: the address
        store_m <= b;
    end

    assign dmem_addr = value_m;
    assign dmem_read = m.valid && m.is_load;
    rv32_store_align u_store (.value(store_m), .offset(value_m[1:0]), .size(m.funct3[1:0]), .data(dmem_wdata), .strobe);
    assign dmem_wstrb = (m.valid && m.is_store) ? strobe : 4'b0000;

    // ------------------------------------------------------------ WRITE ----
    logic [31:0] load_value;
    always_ff @(posedge clk) begin
        w       <= m;
        w.valid <= m.valid && !rst;
        value_w <= value_m;
    end
    rv32_load_align u_load (.data(dmem_rdata), .offset(value_w[1:0]), .funct3(w.funct3), .value(load_value));
    assign result_w = w.is_load ? load_value : value_w;

    always_ff @(posedge clk) begin
        if (rst)                    halted <= 1'b0;
        else if (w.valid && w.halt) halted <= 1'b1;
    end

    assign trace_valid = w.valid && !w.halt;
    assign trace_pc    = w.pc;
    assign trace_rd    = w.rd;
    assign trace_value = result_w;
endmodule
