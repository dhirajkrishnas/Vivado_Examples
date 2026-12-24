// The same design, but it looks at the data at the next rising edge of sclk, as
// most descriptions of SPI tell you to. At this speed that is too early.
module adc_board_early (
    input  wire       clk,
    input  wire       btnC,
    input  wire       adc_miso,
    output wire       adc_cs_n,
    output wire       adc_sclk,
    output wire [7:0] led
);
    adc_board #(.SAMPLE_LATE(0)) u_board (
        .clk(clk), .btnC(btnC), .adc_miso(adc_miso),
        .adc_cs_n(adc_cs_n), .adc_sclk(adc_sclk), .led(led)
    );
endmodule
