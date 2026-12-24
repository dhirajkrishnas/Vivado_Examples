// Takes one 32-bit RV32I instruction apart. Pure logic, no memory.
//
//   31      25 24  20 19  15 14 12 11   7 6     0
//   [ funct7 ][ rs2 ][ rs1 ][ f3  ][ rd  ][opcode]
//
// The fields sit in the same place in every format, so the registers can be read
// before anybody knows which instruction it is.
module rv32_decode (
    input  logic [31:0] instr,
    output logic [4:0]  rs1, rs2, rd,
    output logic        uses_rs1, uses_rs2,     // for finding hazards
    output logic        writes_rd,
    output logic [31:0] imm,
    output logic [3:0]  alu_op,                 // {funct7[5], funct3} of the matching R-type
    output logic        alu_a_is_pc,
    output logic        alu_b_is_imm,
    output logic        is_load, is_store, is_branch, is_jump,
    output logic [2:0]  funct3,
    output logic        result_is_next_pc,      // JAL and JALR save the way back
    output logic        halt                    // ECALL, EBREAK and anything unknown
);
    typedef enum logic [6:0] {
        LUI = 7'b0110111, AUIPC = 7'b0010111, JAL = 7'b1101111, JALR = 7'b1100111, BRANCH = 7'b1100011,
        LOAD = 7'b0000011, STORE = 7'b0100011, ALU_IMM = 7'b0010011, ALU_REG = 7'b0110011, FENCE = 7'b0001111
    } opcode_t;

    wire [6:0] opcode = instr[6:0];
    assign rd     = instr[11:7];
    assign funct3 = instr[14:12];
    assign rs1    = (opcode == LUI) ? 5'd0 : instr[19:15];        // LUI is "0 + immediate"
    assign rs2    = instr[24:20];

    // The constant inside the instruction. Its bits are scattered so that the sign
    // is always bit 31, and most bits stay where they are from format to format.
    always_comb begin
        case (opcode)
            LUI, AUIPC: imm = {instr[31:12], 12'd0};
            JAL:        imm = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};
            BRANCH:     imm = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
            STORE:      imm = {{21{instr[31]}}, instr[30:25], instr[11:7]};
            default:    imm = {{21{instr[31]}}, instr[30:20]};
        endcase
    end

    always_comb begin
        uses_rs1  = 1'b0;  uses_rs2 = 1'b0;  writes_rd = 1'b0;
        alu_op    = 4'b0000;                                       // add
        alu_a_is_pc = 1'b0;  alu_b_is_imm = 1'b1;
        is_load   = 1'b0;  is_store = 1'b0;  is_branch = 1'b0;  is_jump = 1'b0;
        result_is_next_pc = 1'b0;
        halt      = 1'b0;
        case (opcode)
            LUI:     writes_rd = 1'b1;
            AUIPC:   begin writes_rd = 1'b1; alu_a_is_pc = 1'b1; end
            JAL:     begin writes_rd = 1'b1; alu_a_is_pc = 1'b1; is_jump = 1'b1; result_is_next_pc = 1'b1; end
            JALR:    begin writes_rd = 1'b1; uses_rs1 = 1'b1;    is_jump = 1'b1; result_is_next_pc = 1'b1; end
            BRANCH:  begin uses_rs1 = 1'b1; uses_rs2 = 1'b1; alu_a_is_pc = 1'b1; is_branch = 1'b1; end
            LOAD:    begin uses_rs1 = 1'b1; writes_rd = 1'b1; is_load = 1'b1; end
            STORE:   begin uses_rs1 = 1'b1; uses_rs2 = 1'b1; is_store = 1'b1; end
            ALU_IMM: begin
                uses_rs1 = 1'b1; writes_rd = 1'b1;
                // Bit 30 belongs to the constant, except in a shift to the right.
                alu_op = {(funct3 == 3'b101) && instr[30], funct3};
            end
            ALU_REG: begin
                uses_rs1 = 1'b1; uses_rs2 = 1'b1; writes_rd = 1'b1; alu_b_is_imm = 1'b0;
                alu_op = {instr[30], funct3};
            end
            FENCE:   ;                                              // nothing to do: one core, one memory
            default: halt = 1'b1;
        endcase
    end
endmodule
