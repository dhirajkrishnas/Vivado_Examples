// Behaves like the memory controller seen from the user interface: it accepts commands
// only when it feels like it, and answers reads in order, some time later. A read from
// another row takes longer, and every now and then everything waits for a refresh.
//
// The real controller and the real memory chip are simulated in tcl/full_simulation.tcl.
// That takes minutes. This takes seconds, and is nastier.
module memory_model #(
    parameter int BURSTS_LOG2 = 10
) (
    input  logic         clk, rst,
    input  logic [27:0]  app_addr,
    input  logic [2:0]   app_cmd,
    input  logic         app_en,
    output logic         app_rdy,
    input  logic [127:0] app_wdf_data,
    input  logic         app_wdf_wren,
    output logic         app_wdf_rdy,
    output logic [127:0] app_rd_data,
    output logic         app_rd_data_valid,
    input  int           broken_line          // an address bit that is stuck at 0, or -1
);
    localparam int N = BURSTS_LOG2;
    logic [127:0] memory [2**N];
    logic [127:0] data_queue [$];
    logic [N-1:0] write_queue [$], read_queue [$];
    int           wait_cycles, refresh, row, ready_in;

    function automatic logic [N-1:0] cell_of(input logic [27:0] address);
        logic [N-1:0] c;
        c = address[3 +: N];
        if (broken_line >= 0) c[broken_line] = 1'b0;
        return c;
    endfunction

    always @(posedge clk) begin
        logic [N-1:0] c;
        app_rd_data_valid <= 1'b0;
        app_rd_data       <= 'x;              // nobody may use the data at any other time
        if (rst) begin
            app_rdy     <= 1'b0;
            app_wdf_rdy <= 1'b0;
            refresh     <= 0;
            ready_in    <= 0;
            row         <= -1;
            data_queue.delete();
            write_queue.delete();
            read_queue.delete();
        end else begin
            if (app_en && app_rdy) begin
                if (app_cmd == 3'd0) write_queue.push_back(cell_of(app_addr));
                else                 read_queue.push_back(cell_of(app_addr));
            end
            if (app_wdf_wren && app_wdf_rdy) data_queue.push_back(app_wdf_data);
            if (write_queue.size() > 0 && data_queue.size() > 0) begin
                c = write_queue.pop_front();
                memory[c] = data_queue.pop_front();
            end
            refresh <= (refresh == 200) ? 0 : refresh + 1;
            if (ready_in > 0) ready_in <= ready_in - 1;
            else if (refresh > 20 && read_queue.size() > 0) begin
                c = read_queue[0];
                if (int'(c >> 5) != row) begin             // another row: close one, open one
                    row      <= int'(c >> 5);
                    ready_in <= 8;
                end else begin
                    app_rd_data       <= memory[c];
                    app_rd_data_valid <= 1'b1;
                    void'(read_queue.pop_front());
                end
            end
            app_rdy     <= (read_queue.size() < 12) && (refresh > 20) && ($urandom_range(3) != 0);
            app_wdf_rdy <= (data_queue.size() < 12) && ($urandom_range(3) != 0);
        end
    end
endmodule
