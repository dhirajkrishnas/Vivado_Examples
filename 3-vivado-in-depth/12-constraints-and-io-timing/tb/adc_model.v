`timescale 1ns / 1ps
// A pretend ADC, with the delays from its data sheet. See the lesson page.
module adc_model #(
    parameter real T_ACCESS = 12.0,       // falling edge of sclk to new data, at most
    parameter real T_HOLD   = 3.0,        // the old data stays at least this long
    parameter real T_BOARD  = 1.0         // wires on the board, each way
) (
    input  wire       cs_n,
    input  wire       sclk,
    input  wire [7:0] level,              // the value it "measures"
    output wire       miso
);
    reg [7:0] shift;
    reg       out = 1'bx;
    wire      #(T_BOARD) cs_n_here = cs_n;
    wire      #(T_BOARD) sclk_here = sclk;

    always @(negedge cs_n_here) shift <= level;

    // Between "hold" and "access" nobody knows what the pin does, so it is x.
    always @(negedge sclk_here) if (!cs_n_here) begin
        out <= #(T_HOLD)   1'bx;
        out <= #(T_ACCESS) shift[7];
        shift <= {shift[6:0], 1'b0};
    end

    assign #(T_BOARD) miso = out;
endmodule
