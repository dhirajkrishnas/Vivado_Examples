// Reads one 8-bit sample from a serial converter (ADC).
//
// sclk runs at a quarter of clk: 25 MHz, 40 ns per bit. The ADC puts out a new
// bit after every falling edge of sclk, highest bit first.
//
//   phase    0   1   2   3   0   1   2   3
//   sclk    ‾‾‾‾‾‾‾\_______/‾‾‾‾‾‾‾\_______
//                  ^ ADC starts to send a bit
//                          ^ SAMPLE_LATE = 0 looks here, 20 ns later
//                                  ^ SAMPLE_LATE = 1 looks here, 40 ns later
module adc_reader #(
    parameter SAMPLE_LATE = 1
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    output reg  [7:0] sample,
    output reg        done,           // one-cycle pulse when sample is new
    // to the ADC
    output reg        cs_n,
    output reg        sclk,
    input  wire       miso
);
    reg [1:0] phase;
    reg [3:0] bits_left;              // falling edges still to come
    reg       expecting;              // a bit is on its way
    reg       last;
    reg [7:0] shift;

    wire falling = (phase == 2'd1) && !cs_n && (bits_left != 4'd0);
    wire rising  = (phase == 2'd3);
    wire look    = expecting && (SAMPLE_LATE ? (phase == 2'd1) : (phase == 2'd3));

    // The register that catches the pin does nothing else. That keeps the path
    // from the pin short and easy to constrain.
    always @(posedge clk) if (look) shift <= {shift[6:0], miso};

    always @(posedge clk) begin
        done <= 1'b0;
        if (rst) begin
            phase     <= 2'd0;
            bits_left <= 4'd0;
            expecting <= 1'b0;
            last      <= 1'b0;
            cs_n      <= 1'b1;
            sclk      <= 1'b1;
        end else begin
            phase <= phase + 2'd1;
            last  <= 1'b0;

            if (falling)     sclk <= 1'b0;
            else if (rising) sclk <= 1'b1;

            if (falling) begin
                expecting <= 1'b1;
                bits_left <= bits_left - 4'd1;
            end else if (look) begin
                expecting <= 1'b0;
                last      <= (bits_left == 4'd0);
            end

            // cs_n changes together with a rising edge of sclk, so that it is
            // steady for 20 ns before the ADC looks at it.
            if (rising && cs_n && start) begin
                cs_n      <= 1'b0;
                bits_left <= 4'd8;
            end else if (rising && !cs_n && bits_left == 4'd0 && !expecting) begin
                cs_n <= 1'b1;
            end

            if (last) begin
                sample <= shift;
                done   <= 1'b1;
            end
        end
    end
endmodule
