`timescale 1ns / 1ps
// Plays the part of the software. In a simulation, Vivado replaces the ARM processor by a
// "verification IP". It runs no program. It offers tasks in its place: write to an
// address, read from an address, look into the memory.
`define PS dut.u_system.ps.inst
module zynq_board_tb;
    localparam int WIDTH = 128, HEIGHT = 24, SIZE = WIDTH * HEIGHT;
    localparam logic [31:0] DMA = 32'h4040_0000, SOURCE = 32'h0100_0000, TARGET = 32'h0200_0000;

    wire [14:0] DDR_addr;
    wire [2:0]  DDR_ba;
    wire        DDR_cas_n, DDR_ck_n, DDR_ck_p, DDR_cke, DDR_cs_n, DDR_odt, DDR_ras_n, DDR_reset_n, DDR_we_n;
    wire [3:0]  DDR_dm, DDR_dqs_n, DDR_dqs_p;
    wire [31:0] DDR_dq;
    wire        FIXED_IO_ddr_vrn, FIXED_IO_ddr_vrp;
    wire [53:0] FIXED_IO_mio;
    logic [3:0] led;
    logic       ps_clk = 0, ps_reset_n = 0;
    wire        FIXED_IO_ps_clk = ps_clk, FIXED_IO_ps_porb = ps_reset_n, FIXED_IO_ps_srstb = ps_reset_n;
    always #10 ps_clk = ~ps_clk;

    zynq_board dut (.*);

    int errors = 0;
    logic [1:0] response;

    task automatic write(input logic [31:0] address, input logic [31:0] value);
        `PS.write_data(address, 4, value, response);
        if (response != 2'b00) begin errors++; $display("  the write to %h was refused", address); end
    endtask
    task automatic read(input logic [31:0] address, output logic [31:0] value);
        logic [1023:0] long;
        `PS.read_data(address, 4, long, response);
        value = long[31:0];
    endtask

    // The same filter, written the slow and obvious way.
    byte unsigned picture [1:4][HEIGHT][WIDTH];
    function automatic int edge_at(input int n, input int row, input int col);
        int gx, gy, size;
        if (row < 2 || col < 2) return 0;
        gx = (picture[n][row-2][col]   + 2 * picture[n][row-1][col] + picture[n][row][col])
           - (picture[n][row-2][col-2] + 2 * picture[n][row-1][col-2] + picture[n][row][col-2]);
        gy = (picture[n][row][col-2]   + 2 * picture[n][row][col-1] + picture[n][row][col])
           - (picture[n][row-2][col-2] + 2 * picture[n][row-2][col-1] + picture[n][row-2][col]);
        size = (gx < 0 ? -gx : gx) + (gy < 0 ? -gy : gy);
        return (size > 255) ? 255 : size;
    endfunction

    // Every result gets a place of its own.
    function automatic logic [31:0] target(input int number);
        return TARGET + number * 32'h1_0000;
    endfunction

    task automatic filter_picture(input int number);
        logic [31:0]   status;
        logic [1023:0] piece;
        int            tries = 0;

        // 1. The program draws a picture in the memory: a bright box, and some noise.
        for (int row = 0; row < HEIGHT; row++) begin
            for (int col = 0; col < WIDTH; col++) begin
                picture[number][row][col] = 8'((row > 6 && row < 18 && col > 20 * number && col < 20 * number + 30) ? 200 : 30) + 8'($urandom_range(0, 9));
                piece[8*col +: 8] = picture[number][row][col];
            end
            `PS.write_mem(piece, SOURCE + row * WIDTH, WIDTH);
            `PS.write_mem({128{8'hEE}}, target(number) + row * WIDTH, WIDTH);
        end

        // 2. It tells the DMA where to put the result, and then what to send.
        write(DMA + 32'h30, 32'h1);            // receive: on
        write(DMA + 32'h48, target(number));
        write(DMA + 32'h58, SIZE);             // the length starts it
        write(DMA + 32'h00, 32'h1);            // send: on
        write(DMA + 32'h18, SOURCE);
        write(DMA + 32'h28, SIZE);

        // 3. It could do something else now. This one just asks until the DMA has finished.
        do begin
            #2000;
            read(DMA + 32'h34, status);
            tries++;
        end while (!status[1] && tries < 100);
        if (!status[1]) begin errors++; $display("  picture %0d: the DMA is still waiting", number); return; end
        if (status[6:4] != 3'b000) begin errors++; $display("  picture %0d: the DMA reports an error: %h", number, status); end
    endtask

    // 4. The result is in the memory.
    task automatic check_picture(input int number);
        logic [1023:0] piece;
        int            wrong = 0;
        for (int row = 0; row < HEIGHT; row++) begin
            `PS.read_mem(target(number) + row * WIDTH, WIDTH, piece);
            for (int col = 0; col < WIDTH; col++) if (piece[8*col +: 8] !== 8'(edge_at(number, row, col))) begin
                if (wrong < 3) $display("  picture %0d, line %0d, column %0d: got %0d, expected %0d", number, row, col, piece[8*col +: 8], edge_at(number, row, col));
                wrong++;
            end
        end
        if (wrong != 0) errors++;
        else $display("  picture %0d is right: %0d pixels", number, SIZE);
    endtask

    initial begin
        #200 ps_reset_n = 1;
        `PS.set_debug_level_info(0);
        `PS.set_stop_on_error(0);
        #200 `PS.fpga_soft_reset(32'h1);
        #400 `PS.fpga_soft_reset(32'h0);
        #2000;
        // The memory model keeps the last 64 bytes to itself until something else is written.
        // So each picture is checked after the next one, and the fourth is only there for the third.
        for (int n = 1; n <= 4 && errors == 0; n++) begin
            filter_picture(n);
            if (n > 1 && errors == 0) check_picture(n - 1);
        end
        if (errors == 0 && led !== 4'd4) begin errors++; $display("  the LEDs show %0d in place of 4", led); end
        if (errors == 0) $display("PASS: zynq_board_tb (3 pictures checked)");
        else             $display("FAIL: zynq_board_tb (%0d errors)", errors);
        $finish;
    end
endmodule
