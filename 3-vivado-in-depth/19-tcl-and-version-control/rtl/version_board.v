// Shows which version of the source code this chip was built from. The build
// script sets VERSION to the first seven digits of the Git commit.
//
//   sw[0]=0: the first four digits    sw[0]=1: the last three
//   led[0] is lit if there were changes that had not been committed
module version_board #(
    parameter [27:0] VERSION      = 28'h0000000,
    parameter        DIRTY        = 0,
    parameter        DIGIT_CYCLES = 100_000
) (
    input  wire       clk,
    input  wire       btnC,
    input  wire [0:0] sw,
    output wire [0:0] led,
    output wire [6:0] seg,
    output wire       dp,
    output wire [3:0] an
);
    wire rst, last_digits;
    synchronizer #(.WIDTH(2)) u_sync (.clk(clk), .async_in({btnC, sw[0]}), .sync_out({rst, last_digits}));

    wire [15:0] shown = last_digits ? {4'h0, VERSION[11:0]} : VERSION[27:12];
    wire [27:0] patterns;

    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : g_digit
            hex_to_seven_segment u_hex (.hex(shown[4*i +: 4]), .segments(patterns[7*i +: 7]));
        end
    endgenerate

    seven_segment_driver #(.DIGIT_CYCLES(DIGIT_CYCLES)) u_display (
        .clk(clk), .rst(rst), .patterns(patterns), .points(4'b0000), .seg(seg), .dp(dp), .an(an)
    );
    assign led[0] = (DIRTY != 0);
endmodule
