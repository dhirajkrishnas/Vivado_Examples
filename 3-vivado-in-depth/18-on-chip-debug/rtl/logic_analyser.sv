// A small logic analyser: a memory that keeps recording, and stops a little while
// after something interesting happens. Vivado's ILA works the same way.
//
//   samples   . . . . . . . . . T . . . . . . . . . . . . .
//                     <--PRE-->  <------ DEPTH - PRE ------>
//
// T, the first sample with trigger = 1, ends up at position PRE. The trigger must have
// been 0 for PRE samples in a row before that.
module logic_analyser #(
    parameter int WIDTH = 4,
    parameter int DEPTH = 1024,               // must be a power of two
    parameter int PRE   = 64                  // samples kept from before the trigger
) (
    input  logic                     clk,
    input  logic                     rst,
    input  logic                     arm,           // start looking for the trigger
    input  logic                     sample_en,     // take a sample in this cycle
    input  logic [WIDTH-1:0]         probe,
    input  logic                     trigger,
    output logic                     full,          // a recording is ready to read
    input  logic [$clog2(DEPTH)-1:0] read_position, // 0 is the oldest sample
    output logic [WIDTH-1:0]         read_data      // one cycle later
);
    localparam int AW = $clog2(DEPTH);
    typedef enum logic [1:0] {IDLE, FILL, WATCH, AFTER} state_t;

    state_t        state;
    logic [AW-1:0] write_ptr;                 // wraps round, so old samples are overwritten
    logic [AW-1:0] count;

    (* ram_style = "block" *) logic [WIDTH-1:0] memory [DEPTH];
    wire recording = (state != IDLE) && sample_en;

    always_ff @(posedge clk) begin
        if (recording) memory[write_ptr] <= probe;
        read_data <= memory[write_ptr + read_position];      // write_ptr is the oldest one
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state     <= IDLE;
            full      <= 1'b0;
            write_ptr <= '0;
            count     <= '0;
        end else begin
            if (recording) write_ptr <= write_ptr + 1'b1;
            case (state)
                IDLE: if (arm) begin
                    state <= FILL;
                    full  <= 1'b0;
                    count <= '0;
                end
                // Collect PRE samples from before the trigger first. A sample with trigger = 1
                // starts this again. Otherwise a button that is still down from the last
                // recording would start a new one, and the press itself would not be in it.
                FILL: if (sample_en) begin
                    count <= trigger ? '0 : count + 1'b1;
                    if (!trigger && count == AW'(PRE - 1)) state <= WATCH;
                end
                WATCH: if (sample_en && trigger) begin
                    state <= AFTER;
                    count <= AW'(DEPTH - PRE - 1);           // this sample is one of them
                end
                AFTER: if (sample_en) begin
                    count <= count - 1'b1;
                    if (count == AW'(1)) begin
                        state <= IDLE;
                        full  <= 1'b1;
                    end
                end
            endcase
        end
    end
endmodule
