`timescale 1ns / 1ps
// Runs the same random programs on both processors and compares every instruction
// that finishes: its address, the register it wrote and the value. The simple one
// has no hazards, so any difference is a mistake in the pipeline.
//
// The programs are nasty on purpose. They use only eight registers, so nearly every
// instruction needs the result of the one before it.
module compare_tb;
    localparam int PROGRAMS = 150, LENGTH = 200;
    localparam int WORDS = 512;                     // code from 0, data from 1024

    logic clk = 0, rst = 1;
    always #5 clk = ~clk;

    logic [31:0] program_code [WORDS];
    logic [31:0] mem_s [WORDS], mem_p [WORDS];      // each processor has its own memory
    logic [31:0] iaddr_s, idata_s, daddr_s, wdata_s, rdata_s, iaddr_p, idata_p, daddr_p, wdata_p, rdata_p;
    logic [3:0]  wstrb_s, wstrb_p;
    logic        read_s, read_p, ien_p, halted_s, halted_p, tv_s, tv_p;
    logic [31:0] tpc_s, tval_s, tpc_p, tval_p;
    logic [4:0]  trd_s, trd_p;

    rv32_single single (.clk, .rst, .imem_addr(iaddr_s), .imem_data(idata_s), .dmem_addr(daddr_s), .dmem_wdata(wdata_s),
        .dmem_wstrb(wstrb_s), .dmem_read(read_s), .dmem_rdata(rdata_s), .halted(halted_s),
        .trace_valid(tv_s), .trace_pc(tpc_s), .trace_rd(trd_s), .trace_value(tval_s));
    rv32_pipeline pipeline (.clk, .rst, .imem_addr(iaddr_p), .imem_en(ien_p), .imem_data(idata_p), .dmem_addr(daddr_p),
        .dmem_wdata(wdata_p), .dmem_wstrb(wstrb_p), .dmem_read(read_p), .dmem_rdata(rdata_p), .halted(halted_p),
        .trace_valid(tv_p), .trace_pc(tpc_p), .trace_rd(trd_p), .trace_value(tval_p));

    assign idata_s = program_code[iaddr_s[10:2]];
    assign rdata_s = mem_s[daddr_s[10:2]];
    always @(posedge clk) begin
        if (ien_p)  idata_p <= program_code[iaddr_p[10:2]];
        rdata_p <= read_p ? mem_p[daddr_p[10:2]] : 32'hDEADBEEF;
        for (int i = 0; i < 4; i++) begin
            if (wstrb_s[i]) mem_s[daddr_s[10:2]][8*i +: 8] <= wdata_s[8*i +: 8];
            if (wstrb_p[i]) mem_p[daddr_p[10:2]][8*i +: 8] <= wdata_p[8*i +: 8];
        end
    end

    // ---- making programs ----
    function automatic logic [4:0] reg8();
        return 5'($urandom_range(7));
    endfunction
    function automatic logic [31:0] random_instruction(input int n);
        logic [4:0]  rd = reg8(), rs1 = reg8(), rs2 = reg8();
        logic [2:0]  f3 = 3'($urandom);
        logic [11:0] imm = 12'($urandom);
        logic [12:0] forward;
        int kind = $urandom_range(99);
        // Branches go a few instructions forward, so every program ends.
        forward = 13'(4 * $urandom_range(6, 1));
        if (n + int'(forward) / 4 >= LENGTH) forward = 13'd4;
        if (rd == 5'd7) rd = 5'd6;                  // x7 always holds the address of the data
        if (kind < 30) return {(f3 == 0 || f3 == 5) ? {1'b0, 1'($urandom), 5'd0} : 7'd0, rs2, rs1, f3, rd, 7'b0110011};
        if (kind < 50) begin
            if (f3 == 1) imm[11:5] = 7'd0;
            if (f3 == 5) imm[11:5] = {1'b0, imm[10], 5'd0};
            return {imm, rs1, f3, rd, 7'b0010011};
        end
        if (kind < 55) return {20'($urandom), rd, 7'b0110111};
        if (kind < 60) return {20'($urandom), rd, 7'b0010111};
        if (kind < 75) begin                        // loads, always in line with their size
            case ($urandom_range(4))
                0: f3 = 3'b000; 1: f3 = 3'b100; 2: begin f3 = 3'b001; imm[0] = 0; end
                3: begin f3 = 3'b101; imm[0] = 0; end default: begin f3 = 3'b010; imm[1:0] = 0; end
            endcase
            return {6'd0, imm[5:0], 5'd7, f3, rd, 7'b0000011};
        end
        if (kind < 85) begin
            case ($urandom_range(2))
                0: f3 = 3'b000; 1: begin f3 = 3'b001; imm[0] = 0; end default: begin f3 = 3'b010; imm[1:0] = 0; end
            endcase
            return {6'd0, imm[5], rs2, 5'd7, f3, imm[4:0], 7'b0100011};
        end
        if (kind < 97) begin
            if (f3 == 2 || f3 == 3) f3[2] = 1'b1;
            return {forward[12], forward[10:5], rs2, rs1, f3, forward[4:1], forward[11], 7'b1100011};
        end
        return {1'b0, forward[10:1], 1'b0, 8'd0, rd, 7'b1101111};
    endfunction

    // ---- comparing ----
    logic [68:0] expected [1024];
    int written, checked, errors = 0, total = 0, cycles, all_cycles = 0;
    always @(negedge clk) if (!rst) begin
        if (tv_s) begin expected[written % 1024] = {tpc_s, trd_s, trd_s == 0 ? 32'd0 : tval_s}; written++; end
        if (tv_p) begin
            if (checked >= written || {tpc_p, trd_p, trd_p == 0 ? 32'd0 : tval_p} !== expected[checked % 1024]) begin
                if (errors < 5) $display("  at %h (%h): x%0d = %h, expected x%0d = %h at %h", tpc_p, program_code[tpc_p[10:2]], trd_p, tval_p,
                    expected[checked % 1024][36:32], expected[checked % 1024][31:0], expected[checked % 1024][68:37]);
                errors++;
            end
            checked++;
        end
        if (!halted_p) cycles++;
    end

    initial begin
        for (int p = 0; p < PROGRAMS && errors < 20; p++) begin
            rst = 1;
            for (int i = 0; i < WORDS; i++) begin
                program_code[i] = 32'h00100073;                         // EBREAK: stop
                mem_s[i] = $urandom;
                mem_p[i] = mem_s[i];
            end
            program_code[0] = 32'h40000393;                             // addi x7, x0, 1024
            for (int i = 1; i < LENGTH; i++) program_code[i] = random_instruction(i);
            written = 0; checked = 0; cycles = 0;
            repeat (3) @(posedge clk);
            #1 rst = 0;
            fork : until_done
                wait (halted_s && halted_p);
                repeat (2000) @(posedge clk);
            join_any
            disable until_done;
            @(negedge clk);
            if (!halted_s || !halted_p || checked != written) begin
                $display("  program %0d: finished %0d of %0d instructions", p, checked, written);
                errors++;
            end
            for (int i = 0; i < WORDS; i++) if (mem_s[i] !== mem_p[i]) errors++;
            total += checked;
            all_cycles += cycles;
        end
        $display("  %0d instructions compared; the pipeline needs %0d.%02d cycles per instruction", total, all_cycles / total, (all_cycles * 100 / total) % 100);
        if (errors == 0) $display("PASS: compare_tb (%0d random programs)", PROGRAMS);
        else             $display("FAIL: compare_tb (%0d errors)", errors);
        $finish;
    end
endmodule
