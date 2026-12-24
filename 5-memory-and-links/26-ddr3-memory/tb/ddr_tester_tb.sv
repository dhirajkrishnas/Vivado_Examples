`timescale 1ns / 1ps
// Who tests the tester? A good memory must pass. Then the memory gets three faults, one
// after the other, and the tester must find each of them.
module ddr_tester_tb;
    localparam int N = 10;
    logic clk = 0, rst = 1, start = 0, done;
    logic [27:0]  app_addr;
    logic [2:0]   app_cmd;
    logic         app_en, app_rdy, app_wdf_wren, app_wdf_rdy, app_rd_data_valid;
    logic [127:0] app_wdf_data, app_rd_data;
    logic [31:0]  write_cycles, read_cycles, jump_cycles, errors;
    int broken_line = -1, failures = 0;

    ddr_tester   #(.BURSTS_LOG2(N)) dut (.*);
    memory_model #(.BURSTS_LOG2(N)) memory (.*);
    always #6 clk = ~clk;

    // The rules of the interface: an offer that was not taken must stay as it is.
    logic         en_before = 0, wren_before = 0;
    logic [30:0]  command_before;
    logic [127:0] data_before;
    int           sent = 0, commanded = 0;
    always @(posedge clk) if (!rst) begin
        if (en_before && !(app_en && {app_cmd, app_addr} === command_before)) begin
            failures++;
            if (failures < 5) $display("  %0t: a command changed before it was taken", $time);
        end
        if (wren_before && !(app_wdf_wren && app_wdf_data === data_before)) begin
            failures++;
            if (failures < 5) $display("  %0t: write data changed before it was taken", $time);
        end
        en_before      <= app_en && !app_rdy;
        command_before <= {app_cmd, app_addr};
        wren_before    <= app_wdf_wren && !app_wdf_rdy;
        data_before    <= app_wdf_data;
    end else {en_before, wren_before} <= '0;

    // Damage the contents of the memory between writing and reading.
    bit flip_one = 0, stuck_line = 0;
    always @(dut.step) if (dut.step == 1) begin
        if (flip_one) memory.memory[300][77] = ~memory.memory[300][77];
        if (stuck_line) for (int i = 0; i < 2**N; i++) memory.memory[i][12] = 1'b1;
    end

    task run(input string what, input bit must_find);
        rst = 1; start = 0;
        repeat (5) @(negedge clk);
        rst = 0;
        repeat (20) @(negedge clk);
        start = 1;
        fork
            wait (done);
            repeat (200_000) @(negedge clk);
        join_any
        disable fork;
        repeat (5) @(negedge clk);
        $display("  %-28s write %0d, read %0d, jump %0d cycles, %0d errors", what, write_cycles, read_cycles, jump_cycles, errors);
        if (!done || (errors != 0) != must_find) begin
            failures++;
            $display("    that is wrong");
        end
    endtask

    initial begin
        run("good memory:", 0);
        if (jump_cycles < read_cycles) begin failures++; $display("  jumping cannot be faster"); end
        broken_line = 7;
        run("address bit stuck at 0:", 1);
        broken_line = -1;
        flip_one = 1;
        run("one bit flips after writing:", 1);
        flip_one = 0;
        stuck_line = 1;
        run("a data line is stuck at 1:", 1);
        if (failures == 0) $display("PASS: ddr_tester_tb");
        else               $display("FAIL: ddr_tester_tb (%0d errors)", failures);
        $finish;
    end
endmodule
