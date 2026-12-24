// A register for a valid/ready stream that also registers "ready".
//
// Without it, a chain of ten blocks has a ready path through all ten, and timing
// fails. The price is a second place to put data: when the receiver stops, the
// sender only hears about it one cycle later, and the word that is already on its
// way needs somewhere to go. This is often called a skid buffer.
module stream_register #(
    parameter int WIDTH = 8
) (
    input  logic             clk,
    input  logic             rst,
    input  logic [WIDTH-1:0] in_data,
    input  logic             in_valid,
    output logic             in_ready,
    output logic [WIDTH-1:0] out_data,
    output logic             out_valid,
    input  logic             out_ready
);
    logic [WIDTH-1:0] spare;
    logic             spare_full;

    assign in_ready = !spare_full;

    always_ff @(posedge clk) begin
        if (!spare_full) spare <= in_data;
        if (out_ready || !out_valid) out_data <= spare_full ? spare : in_data;

        if (rst) begin
            out_valid  <= 1'b0;
            spare_full <= 1'b0;
        end else if (out_ready || !out_valid) begin
            out_valid  <= spare_full || in_valid;
            spare_full <= 1'b0;
        end else if (in_valid && in_ready) begin
            spare_full <= 1'b1;
        end
    end
endmodule
