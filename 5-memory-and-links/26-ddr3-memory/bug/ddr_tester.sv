// PLANTED BUG. The tests must fail with this file.
// Tests a DDR3 memory through the "user interface" of AMD's memory controller (MIG),
// and measures how fast it is.
//
//   1. write everything   2. read it all in order   3. read with large jumps
//
// One step is a burst: 8 words of 16 bits, 128 bits together. Every burst gets a value
// made from its own address. So if two addresses reach the same place, the test notices.
module ddr_tester #(
    parameter int BURSTS_LOG2 = 24            // 2^24 bursts x 16 bytes = 256 MB
) (
    input  logic         clk,                 // ui_clk, made by the controller
    input  logic         rst,
    input  logic         start,               // high when the controller has calibrated the memory

    // Commands
    output logic [27:0]  app_addr,            // counts 16-bit words
    output logic [2:0]   app_cmd,             // 0 = write, 1 = read
    output logic         app_en,
    input  logic         app_rdy,
    // Data to write. It has its own handshake.
    output logic [127:0] app_wdf_data,
    output logic         app_wdf_wren,
    input  logic         app_wdf_rdy,
    // Data that was read. There is no "ready": you must take it when it comes.
    input  logic [127:0] app_rd_data,
    input  logic         app_rd_data_valid,

    output logic [31:0]  write_cycles, read_cycles, jump_cycles,
    output logic [31:0]  errors,
    output logic         done
);
    localparam int N = BURSTS_LOG2;
    typedef enum logic [1:0] {WRITE, READ, JUMP, FINISHED} step_t;
    step_t step;

    logic        active;
    logic [31:0] cycles;
    logic [N:0]   commands, words;            // how many are done in this step; the top bit means "all"
    logic [N-1:0] command_place, word_place;  // the burst that comes next

    // Add 1 for the next burst, or a large odd number to land in another row. Because it
    // is odd, the sum visits every burst exactly once before it comes back to the start.
    wire [N-1:0] stride = (step == JUMP) ? N'(32'h9E3779B1) : N'(1);

    function automatic logic [127:0] pattern(input logic [N-1:0] burst);
        logic [31:0] a;
        a = 32'(burst);
        return {~a, a ^ 32'hA5A5_5A5A, {a[15:0], a[31:16]}, a};
    endfunction

    // --- commands ---
    // A write command goes out only after its data, which keeps the two in step.
    // While writing, "words" counts what was sent. While reading, what came back.
    wire writing       = (step == WRITE);
    wire command_taken = app_en;
    wire word_done     = writing ? (app_wdf_wren && app_wdf_rdy) : app_rd_data_valid;

    assign app_cmd      = writing ? 3'd0 : 3'd1;
    assign app_addr     = 28'({command_place, 3'b000});
    assign app_en       = active && !commands[N] && (!writing || words > commands);
    assign app_wdf_data = pattern(word_place);
    assign app_wdf_wren = active && writing && !words[N];

    // --- sequence ---
    wire step_finished = commands[N] && words[N];
    always_ff @(posedge clk) begin
        if (rst) begin
            step     <= WRITE;
            active   <= 1'b0;
            cycles   <= '0;
            {commands, words, command_place, word_place} <= '0;
            {write_cycles, read_cycles, jump_cycles} <= '0;
        end else begin
            if (step != FINISHED) active <= start;
            if (active) cycles <= cycles + 1'b1;
            if (command_taken) begin
                commands      <= commands + 1'b1;
                command_place <= command_place + stride;
            end
            if (word_done) begin
                words      <= words + 1'b1;
                word_place <= word_place + stride;
            end
            if (active && step_finished) begin
                cycles <= '0;
                {commands, words, command_place, word_place} <= '0;
                case (step)
                    WRITE:   begin write_cycles <= cycles; step <= READ; end
                    READ:    begin read_cycles  <= cycles; step <= JUMP; end
                    default: begin jump_cycles  <= cycles; step <= FINISHED; active <= 1'b0; end
                endcase
            end
        end
    end
    assign done = (step == FINISHED);

    // --- compare, in two steps because 128 bits are many ---
    logic [127:0] got, want;
    logic         compare;
    logic [3:0]   differs;
    logic         compared;
    always_ff @(posedge clk) begin
        got  <= app_rd_data;
        want <= pattern(word_place);
        for (int i = 0; i < 4; i++) differs[i] <= (got[32*i +: 32] != want[32*i +: 32]);
        if (rst) begin
            compare  <= 1'b0;
            compared <= 1'b0;
            errors   <= '0;
        end else begin
            compare  <= app_rd_data_valid;
            compared <= compare;
            if (compared && |differs && errors != '1) errors <= errors + 1'b1;
        end
    end
endmodule
