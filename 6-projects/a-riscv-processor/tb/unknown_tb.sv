`timescale 1ns / 1ps
// An instruction that the processor does not know must stop it, and must do nothing else.
// First the decoder gets every opcode with every funct3 and funct7. The list of what RV32I
// has is written here a second time, straight from the table in the RISC-V manual. Then
// both processors run short programs with an unknown instruction in the middle.
module unknown_tb;
    logic clk = 0, rst = 1;
    always #5 clk = ~clk;
    int errors = 0, known = 0;

    // ---- the decoder ----
    logic [31:0] instr, imm;
    logic [4:0]  rs1, rs2, rd;
    logic [3:0]  alu_op;
    logic [2:0]  funct3;
    logic uses_rs1, uses_rs2, writes_rd, alu_a_is_pc, alu_b_is_imm, is_load, is_store, is_branch, is_jump, result_is_next_pc, halt;
    rv32_decode decoder (.*);

    function automatic logic in_manual(input logic [31:0] i);
        casez (i)
            32'b???????_?????_?????_???_?????_0110111,                                              // LUI
            32'b???????_?????_?????_???_?????_0010111,                                              // AUIPC
            32'b???????_?????_?????_???_?????_1101111,                                              // JAL
            32'b???????_?????_?????_000_?????_1100111,                                              // JALR
            32'b???????_?????_?????_00?_?????_1100011, 32'b???????_?????_?????_1??_?????_1100011,   // BEQ BNE, BLT BGE BLTU BGEU
            32'b???????_?????_?????_00?_?????_0000011, 32'b???????_?????_?????_010_?????_0000011,   // LB LH, LW
            32'b???????_?????_?????_10?_?????_0000011,                                              // LBU LHU
            32'b???????_?????_?????_00?_?????_0100011, 32'b???????_?????_?????_010_?????_0100011,   // SB SH, SW
            32'b???????_?????_?????_000_?????_0010011, 32'b???????_?????_?????_01?_?????_0010011,   // ADDI, SLTI SLTIU
            32'b???????_?????_?????_100_?????_0010011, 32'b???????_?????_?????_11?_?????_0010011,   // XORI, ORI ANDI
            32'b0000000_?????_?????_?01_?????_0010011, 32'b0100000_?????_?????_101_?????_0010011,   // SLLI SRLI, SRAI
            32'b0000000_?????_?????_???_?????_0110011,                                              // ADD SLL SLT SLTU XOR SRL OR AND
            32'b0100000_?????_?????_000_?????_0110011, 32'b0100000_?????_?????_101_?????_0110011,   // SUB, SRA
            32'b???????_?????_?????_000_?????_0001111: return 1'b1;                                 // FENCE
            default:                                   return 1'b0;
        endcase
    endfunction

    // ---- the processors ----
    logic [31:0] code [8];
    logic [31:0] iaddr_s, idata_s, iaddr_p, idata_p, value_s, value_p, pc_s, pc_p;
    logic [3:0]  wstrb_s, wstrb_p;
    logic        read_s, read_p, ien_p, halted_s, halted_p, valid_s, valid_p;
    logic [4:0]  rd_s, rd_p;
    int          done_s, done_p, stray;

    rv32_single single (.clk, .rst, .imem_addr(iaddr_s), .imem_data(idata_s), .dmem_addr(), .dmem_wdata(),
        .dmem_wstrb(wstrb_s), .dmem_read(read_s), .dmem_rdata(32'd0), .halted(halted_s),
        .trace_valid(valid_s), .trace_pc(pc_s), .trace_rd(rd_s), .trace_value(value_s));
    rv32_pipeline pipeline (.clk, .rst, .imem_addr(iaddr_p), .imem_en(ien_p), .imem_data(idata_p), .dmem_addr(), .dmem_wdata(),
        .dmem_wstrb(wstrb_p), .dmem_read(read_p), .dmem_rdata(32'd0), .halted(halted_p),
        .trace_valid(valid_p), .trace_pc(pc_p), .trace_rd(rd_p), .trace_value(value_p));

    assign idata_s = code[iaddr_s[4:2]];
    always @(posedge clk) if (ien_p) idata_p <= code[iaddr_p[4:2]];
    always @(negedge clk) if (!rst) begin
        if (valid_s) done_s++;
        if (valid_p) done_p++;
        if (wstrb_s != 0 || wstrb_p != 0 || read_s || read_p) stray++;
    end

    task automatic must_stop(input logic [31:0] unknown, input string name);
        rst = 1;
        code[0] = 32'h00600093;                         // addi x1, x0, 6
        code[1] = 32'h00700113;                         // addi x2, x0, 7
        code[2] = unknown;
        code[3] = 32'h00102023;                         // sw x1, 0(x0): must never happen
        for (int i = 4; i < 8; i++) code[i] = 32'h00100193;     // addi x3, x0, 1
        done_s = 0; done_p = 0; stray = 0;
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (20) @(posedge clk);
        #1;
        if (halted_s !== 1'b1 || halted_p !== 1'b1 || done_s != 2 || done_p != 2 || stray != 0) begin
            $display("  %s (%h): stopped %b and %b, after %0d and %0d instructions, %0d uses of the memory; expected 1 and 1, 2 and 2, 0",
                name, unknown, halted_s, halted_p, done_s, done_p, stray);
            errors++;
        end
    endtask

    initial begin
        for (int i = 0; i < 2**17; i++) begin
            instr = $urandom;
            {instr[31:25], instr[14:12], instr[6:0]} = 17'(i);
            #1;
            if (in_manual(instr)) known++;
            if (halt !== !in_manual(instr) || (halt && (writes_rd || is_load || is_store || is_branch || is_jump))) begin
                if (errors < 5) $display("  %h: halt is %b, expected %b, or it does something else too", instr, halt, !in_manual(instr));
                errors++;
            end
        end
        $display("  %0d of %0d combinations of opcode, funct3 and funct7 belong to RV32I", known, 2**17);

        must_stop(32'h022081b3, "mul x3,x1,x2");
        must_stop(32'h0220d1b3, "divu x3,x1,x2");
        must_stop(32'h4020f1b3, "andn x3,x1,x2");       // an extension uses bit 30 too
        must_stop(32'h02109193, "slli with a shift of 33");
        must_stop(32'h00003183, "ld x3,0(x0)");         // 64 bits
        must_stop(32'h00103023, "sd x1,0(x0)");
        must_stop(32'h0000a063, "branch with funct3 2");
        must_stop(32'h0000100f, "fence.i");
        must_stop(32'h00000073, "ecall");
        must_stop(32'h00100073, "ebreak");
        must_stop(32'hc00021f3, "rdcycle x3");
        must_stop(32'h00000000, "all zeros");
        must_stop(32'hffffffff, "all ones");

        if (errors == 0) $display("PASS: unknown_tb");
        else             $display("FAIL: unknown_tb (%0d errors)", errors);
        $finish;
    end
endmodule
