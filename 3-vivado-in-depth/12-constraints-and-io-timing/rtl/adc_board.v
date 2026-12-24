// Shows the ADC's reading on the LEDs. The ADC is on Pmod connector JB.
module adc_board #(
    parameter SAMPLE_LATE   = 1,
    parameter SAMPLE_CYCLES = 100_000     // 1000 readings a second
) (
    input  wire       clk,
    input  wire       btnC,
    input  wire       adc_miso,
    output wire       adc_cs_n,
    output wire       adc_sclk,
    output wire [7:0] led
);
    wire rst, tick;
    reg  start;

    synchronizer u_sync (.clk(clk), .async_in(btnC), .sync_out(rst));
    tick_generator #(.PERIOD(SAMPLE_CYCLES)) u_tick (.clk(clk), .rst(rst), .tick(tick));

    // Keep asking until the reader has started.
    always @(posedge clk) begin
        if (rst)            start <= 1'b0;
        else if (tick)      start <= 1'b1;
        else if (!adc_cs_n) start <= 1'b0;
    end

    adc_reader #(.SAMPLE_LATE(SAMPLE_LATE)) u_reader (
        .clk(clk), .rst(rst), .start(start), .sample(led), .done(),
        .cs_n(adc_cs_n), .sclk(adc_sclk), .miso(adc_miso)
    );
endmodule
