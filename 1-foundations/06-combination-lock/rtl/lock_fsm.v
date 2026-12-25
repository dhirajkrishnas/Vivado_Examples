// A four-button combination lock. The code is UP, UP, LEFT, RIGHT.
//
// A wrong button does not say so straight away: that would tell a thief which
// step was wrong. The lock waits for four presses and then answers. After three
// wrong codes in a row it refuses all buttons for ALARM_TICKS ticks.
module lock_fsm #(
    parameter ALARM_TICKS = 5
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       tick,         // once a second
    input  wire       up,           // one-cycle pulse per press
    input  wire       left,
    input  wire       right,
    input  wire       down,         // locks it again when open
    output wire       open,
    output wire       alarm,
    output reg  [1:0] entered,      // presses so far, 0 to 3
    output reg  [1:0] mistakes      // wrong codes in a row, 0 to 2
);
    localparam [1:0] ENTRY = 2'd0,   // waiting for the next press of the code
                     OPEN  = 2'd1,
                     ALARM = 2'd2;

    localparam [2:0] UP = 3'b100, LEFT = 3'b010, RIGHT = 3'b001;

    localparam TIMER_WIDTH = $clog2(ALARM_TICKS + 1);

    reg [1:0] state;
    reg       wrong;                       // a press in this attempt was wrong
    reg [TIMER_WIDTH-1:0] ticks_left;

    wire [2:0] button  = {up, left, right};
    wire       pressed = |button;

    reg [2:0] expected;
    always @(*) begin
        case (entered)
            2'd0: expected = UP;
            2'd1: expected = UP;
            2'd2: expected = LEFT;
            2'd3: expected = RIGHT;
        endcase
    end

    wire wrong_now = wrong || (button != expected);

    always @(posedge clk) begin
        if (rst) begin
            state      <= ENTRY;
            entered    <= 2'd0;
            wrong      <= 1'b0;
            mistakes   <= 2'd0;
            ticks_left <= {TIMER_WIDTH{1'b0}};
        end else begin
            case (state)
                ENTRY: if (pressed) begin
                    entered <= entered + 2'd1;          // 3 + 1 wraps back to 0
                    wrong   <= wrong_now;
                    if (entered == 2'd3) begin
                        wrong <= 1'b0;                  // ready for the next attempt
                        if (!wrong_now) begin
                            state    <= OPEN;
                            mistakes <= 2'd0;
                        end else if (mistakes == 2'd2) begin
                            state      <= ALARM;
                            mistakes   <= 2'd0;
                            ticks_left <= ALARM_TICKS;
                        end else begin
                            mistakes <= mistakes + 2'd1;
                        end
                    end
                end

                OPEN: if (down) state <= ENTRY;

                ALARM: if (tick) begin
                    ticks_left <= ticks_left - 1'b1;
                    if (ticks_left == 1) state <= ENTRY;
                end

                default: state <= ENTRY;                // the unused value; see the README
            endcase
        end
    end

    assign open  = (state == OPEN);
    assign alarm = (state == ALARM);
endmodule
