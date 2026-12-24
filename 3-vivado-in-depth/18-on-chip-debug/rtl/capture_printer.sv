// Sends a recording to the computer as text: one hexadecimal digit per sample, then
// a new line. Afterwards it asks for the next recording.
module capture_printer #(
    parameter int DEPTH = 1024
) (
    input  logic                     clk,
    input  logic                     rst,
    input  logic                     full,
    output logic                     arm,
    output logic [$clog2(DEPTH)-1:0] read_position,
    input  logic [3:0]               read_data,
    output logic [7:0]               text,
    output logic                     text_valid,
    input  logic                     text_ready
);
    typedef enum logic [2:0] {ARM, WAIT, FETCH, DIGIT, RETURN, NEWLINE} state_t;
    state_t state;

    assign arm        = (state == ARM);
    assign text_valid = (state == DIGIT) || (state == RETURN) || (state == NEWLINE);

    always_comb begin
        case (state)
            RETURN:  text = 8'h0D;
            NEWLINE: text = 8'h0A;
            default: text = (read_data < 4'd10) ? 8'h30 + 8'(read_data) : 8'h37 + 8'(read_data);   // 0-9, A-F
        endcase
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state         <= ARM;
            read_position <= '0;
        end else begin
            case (state)
                ARM:     state <= WAIT;                       // "full" drops one cycle after arm
                WAIT:    if (full) state <= FETCH;
                FETCH:   state <= DIGIT;                      // the memory needs a cycle
                DIGIT:   if (text_ready) begin
                             read_position <= read_position + 1'b1;
                             if (&read_position) state <= RETURN;      // that was the last one
                             else                state <= FETCH;
                         end
                RETURN:  if (text_ready) state <= NEWLINE;
                NEWLINE: if (text_ready) state <= ARM;
                default: state <= ARM;
            endcase
        end
    end
endmodule
