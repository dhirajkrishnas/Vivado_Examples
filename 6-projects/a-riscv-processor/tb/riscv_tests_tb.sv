`timescale 1ns / 1ps
// Runs the official instruction tests on both processors. Each test is a small
// program that checks one instruction in many ways and leaves its verdict in a0:
// 0, or the number of the case that went wrong.
module riscv_tests_tb;
    `include "riscv_tests.svh"

    logic clk = 0, rst = 1;
    always #5 clk = ~clk;

    logic [31:0] all_tests [TESTS * TEST_WORDS];
    logic [31:0] mem_s [TEST_WORDS], mem_p [TEST_WORDS];
    logic [31:0] iaddr_s, idata_s, daddr_s, wdata_s, rdata_s, iaddr_p, idata_p, daddr_p, wdata_p, rdata_p;
    logic [3:0]  wstrb_s, wstrb_p;
    logic        ien_p, read_p, halted_s, halted_p, tv_s, tv_p;
    logic [31:0] tval_s, tval_p, a0_s, a0_p;
    logic [4:0]  trd_s, trd_p;
    int errors = 0;

    rv32_single single (.clk, .rst, .imem_addr(iaddr_s), .imem_data(idata_s), .dmem_addr(daddr_s), .dmem_wdata(wdata_s),
        .dmem_wstrb(wstrb_s), .dmem_read(), .dmem_rdata(rdata_s), .halted(halted_s),
        .trace_valid(tv_s), .trace_pc(), .trace_rd(trd_s), .trace_value(tval_s));
    rv32_pipeline pipeline (.clk, .rst, .imem_addr(iaddr_p), .imem_en(ien_p), .imem_data(idata_p), .dmem_addr(daddr_p),
        .dmem_wdata(wdata_p), .dmem_wstrb(wstrb_p), .dmem_read(read_p), .dmem_rdata(rdata_p), .halted(halted_p),
        .trace_valid(tv_p), .trace_pc(), .trace_rd(trd_p), .trace_value(tval_p));

    assign idata_s = mem_s[iaddr_s[12:2]];
    assign rdata_s = mem_s[daddr_s[12:2]];
    always @(posedge clk) begin
        if (ien_p)  idata_p <= mem_p[iaddr_p[12:2]];
        if (read_p) rdata_p <= mem_p[daddr_p[12:2]];
        for (int i = 0; i < 4; i++) begin
            if (wstrb_s[i]) mem_s[daddr_s[12:2]][8*i +: 8] <= wdata_s[8*i +: 8];
            if (wstrb_p[i]) mem_p[daddr_p[12:2]][8*i +: 8] <= wdata_p[8*i +: 8];
        end
        if (tv_s && trd_s == 5'd10) a0_s <= tval_s;
        if (tv_p && trd_p == 5'd10) a0_p <= tval_p;
    end

    task automatic verdict(input string who, input int n, input logic halted, input logic [31:0] a0);
        if (!halted || a0 !== 32'd0) begin
            $display("  %s: %s %s", who, test_name(n), !halted ? "never finished" : $sformatf("failed in case %0d", a0));
            errors++;
        end
    endtask

    initial begin
        $readmemh("riscv_tests.mem", all_tests);
        for (int n = 0; n < TESTS; n++) begin
            rst = 1;
            for (int i = 0; i < TEST_WORDS; i++) begin
                mem_s[i] = all_tests[n * TEST_WORDS + i];
                mem_p[i] = all_tests[n * TEST_WORDS + i];
            end
            repeat (3) @(posedge clk);
            #1 rst = 0;
            a0_s = 32'hFFFFFFFF; a0_p = 32'hFFFFFFFF;
            fork : until_done
                wait (halted_s && halted_p);
                repeat (5000) @(posedge clk);
            join_any
            disable until_done;
            #1;
            verdict("single cycle", n, halted_s, a0_s);
            verdict("pipeline", n, halted_p, a0_p);
        end
        if (errors == 0) $display("PASS: riscv_tests_tb (%0d official tests, two processors)", TESTS);
        else             $display("FAIL: riscv_tests_tb (%0d errors)", errors);
        $finish;
    end
endmodule
