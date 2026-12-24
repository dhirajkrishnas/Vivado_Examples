// Sixteen LEDs brighten and fade one after another, like a wave passing by.
module light_wave #(
    parameter STEP_CYCLES = 390_625          // 512 steps make a 2-second wave
) (
    input  wire        clk,
    input  wire        btnC,                 // reset
    input  wire [0:0]  sw,                   // 1 = switch off the eye correction
    output wire [15:0] led
);
    wire rst, linear, step;
    synchronizer #(.WIDTH(2)) u_sync (.clk(clk), .async_in({btnC, sw}), .sync_out({rst, linear}));
    tick_generator #(.PERIOD(STEP_CYCLES)) u_step (.clk(clk), .rst(rst), .tick(step));

    reg [8:0] phase;
    always @(posedge clk) begin
        if (rst)       phase <= 9'd0;
        else if (step) phase <= phase + 9'd1;
    end

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : lane
            // Each LED is 1/16 of a wave behind its neighbour.
            localparam [8:0] LAG = 32 * i;
            wire [8:0] angle = phase - LAG;

            // Fold the phase into a triangle: 0 up to 255 and back down to 0.
            wire [7:0] level = angle[8] ? ~angle[7:0] : angle[7:0];

            // The eye is far more sensitive to changes in dim light. Squaring
            // the level makes the fade look even.
            reg [15:0] squared;
            reg [7:0]  duty;
            always @(posedge clk) begin
                squared <= level * level;
                duty    <= linear ? level : squared[15:8];
            end

            pwm u_pwm (.clk(clk), .rst(rst), .duty(duty), .out(led[i]));
        end
    endgenerate
endmodule
