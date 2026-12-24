// Makes 40 MHz from the board's 100 MHz clock.
//
// An MMCM is a fixed block in the chip. It multiplies the clock up to a fast
// internal one (the VCO) and divides that down again:
//
//   VCO    = 100 MHz x 10 = 1000 MHz     (must be 600 to 1200 MHz in this chip)
//   output = 1000 MHz / 25 = 40 MHz
//
// The feedback path goes through a clock buffer like the output does. The MMCM
// uses it to cancel the delay of the clock network.
module pixel_clock (
    input  wire clk_in,       // 100 MHz, from the pin
    output wire clk_40,
    output wire locked        // 1 when the output can be trusted
);
    wire vco_feedback, feedback, out;

    MMCME2_BASE #(
        .CLKIN1_PERIOD   (10.0),
        .CLKFBOUT_MULT_F (10.0),
        .DIVCLK_DIVIDE   (1),
        .CLKOUT0_DIVIDE_F(25.0)
    ) u_mmcm (
        .CLKIN1(clk_in), .CLKFBIN(feedback), .CLKFBOUT(vco_feedback),
        .CLKOUT0(out), .LOCKED(locked), .RST(1'b0), .PWRDWN(1'b0),
        .CLKFBOUTB(), .CLKOUT0B(), .CLKOUT1(), .CLKOUT1B(), .CLKOUT2(), .CLKOUT2B(),
        .CLKOUT3(), .CLKOUT3B(), .CLKOUT4(), .CLKOUT5(), .CLKOUT6()
    );

    // Global buffers carry a clock to every register at nearly the same moment.
    BUFG u_feedback_buffer (.I(vco_feedback), .O(feedback));
    BUFG u_output_buffer   (.I(out),          .O(clk_40));
endmodule
