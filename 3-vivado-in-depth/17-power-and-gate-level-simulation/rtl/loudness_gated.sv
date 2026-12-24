// The same calculation. Each register loads only when there is something new for it.
// When nothing arrives, nothing moves, and what does not move uses (almost) no energy.
module loudness_gated (
    input  logic                     clk,
    input  logic                     rst,
    input  logic                     in_valid,
    input  logic [255:0]             samples,      // 16 bits from each of 16 microphones
    output logic                     out_valid,
    output logic [35:0]              loudness      // the sum of the 16 squares
);
    logic [15:0][15:0] a;
    logic [15:0][31:0] square, square_reg;
    logic [3:0][33:0]  part;
    logic [4:0]        valid;                      // valid[n]: stage n holds something useful

    always_ff @(posedge clk) begin
        if (rst) valid <= '0;
        else     valid <= {valid[3:0], in_valid};
    end

    // A multiplier uses energy whenever its inputs change, wanted or not.
    always_ff @(posedge clk) begin
        for (int i = 0; i < 16; i++) begin
            if (in_valid) a[i]          <= samples[16*i +: 16];
            if (valid[0]) square[i]     <= 32'($signed(a[i]) * $signed(a[i]));
            if (valid[1]) square_reg[i] <= square[i];
        end
        for (int p = 0; p < 4; p++)
            if (valid[2]) part[p] <= 34'(square_reg[4*p]) + 34'(square_reg[4*p+1]) + 34'(square_reg[4*p+2]) + 34'(square_reg[4*p+3]);
        if (valid[3]) loudness <= 36'(part[0]) + 36'(part[1]) + 36'(part[2]) + 36'(part[3]);
    end

    assign out_valid = valid[4];
endmodule
