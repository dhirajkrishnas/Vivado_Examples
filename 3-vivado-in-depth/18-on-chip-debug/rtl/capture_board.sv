// Records what a push button really does. Press btnL: 20 milliseconds of its life
// arrive on the USB serial port (115200 baud) as a line of 1024 digits. Holding the
// button longer does not send more.
//
//   digit = 8 x LED  +  4 x (press seen)  +  2 x debounced  +  1 x button
module capture_board #(
    parameter int STABLE_CYCLES = 1_000_000,       // debouncer: 10 ms
    parameter int SAMPLE_CYCLES = 2_000,           // one sample every 20 us
    parameter int CLKS_PER_BIT  = 868
) (
    input  logic       clk,
    input  logic       btnC,
    input  logic       btnL,
    output logic       RsTx,
    output logic [0:0] led
);
    logic rst, button, clean, pressed, press_seen;
    logic arm, full, text_valid, text_ready;
    logic [9:0] read_position;
    logic [3:0] read_data;
    logic [7:0] text;

    // mark_debug keeps the names and makes the signals easy to find for Vivado's ILA.
    (* mark_debug = "true" *) logic [3:0] probe;
    (* mark_debug = "true" *) logic       sample_en;

    synchronizer u_rst    (.clk, .async_in(btnC), .sync_out(rst));
    synchronizer u_button (.clk, .async_in(btnL), .sync_out(button));

    // The circuit we want to watch: a button that switches an LED.
    debouncer #(.STABLE_CYCLES(STABLE_CYCLES)) u_debounce (.clk, .rst, .button(btnL), .level(clean), .pressed);
    always_ff @(posedge clk) begin
        if (rst)          led <= 1'b0;
        else if (pressed) led <= ~led;
    end

    // "pressed" lasts 10 ns, and samples are 20 us apart. Hold it until it is seen.
    always_ff @(posedge clk) begin
        if (rst)            press_seen <= 1'b0;
        else if (pressed)   press_seen <= 1'b1;
        else if (sample_en) press_seen <= 1'b0;
    end

    assign probe = {led[0], press_seen, clean, button};

    tick_generator #(.PERIOD(SAMPLE_CYCLES)) u_sample (.clk, .rst, .tick(sample_en));
    logic_analyser #(.WIDTH(4), .DEPTH(1024), .PRE(64)) u_analyser (
        .clk, .rst, .arm, .sample_en, .probe, .trigger(button), .full, .read_position, .read_data
    );
    capture_printer #(.DEPTH(1024)) u_printer (
        .clk, .rst, .full, .arm, .read_position, .read_data, .text, .text_valid, .text_ready
    );
    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk, .rst, .data(text), .valid(text_valid), .ready(text_ready), .line(RsTx)
    );
endmodule
