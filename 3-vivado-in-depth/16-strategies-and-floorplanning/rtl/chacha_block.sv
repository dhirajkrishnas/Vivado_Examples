// The ChaCha20 block function from RFC 8439, the cipher that protects much of the
// web. From a key, a counter and a nonce it makes 512 bits that look random.
//
// It does one of the 20 rounds per clock cycle, so a block takes 22 cycles.
// This is a teaching design. It has not been reviewed for use as real security.
module chacha_block (
    input  logic         clk,
    input  logic         rst,
    input  logic         start,        // ignored while busy
    input  logic [255:0] key,          // word 0 in the lowest 32 bits
    input  logic [31:0]  counter,
    input  logic [95:0]  nonce,
    output logic         busy,
    output logic         done,         // one-cycle pulse; block is valid until the next start
    output logic [511:0] block
);
    typedef logic [15:0][31:0] words_t;

    words_t     first, state, mixed, round_in, round_out;
    logic [4:0] round;
    logic       finish;

    assign first = {nonce, counter, key, 32'h6b206574, 32'h79622d32, 32'h3320646e, 32'h61707865};

    // Think of the state as a 4 x 4 square. Even rounds mix its columns. Odd rounds
    // mix its diagonals: row r is first turned left by r places, and back afterwards.
    wire diagonal = round[0];

    for (genvar row = 0; row < 4; row++) begin : g_row
        for (genvar col = 0; col < 4; col++) begin : g_col
            assign round_in[4*row + col] = diagonal ? state[4*row + (col + row) % 4]     : state[4*row + col];
            assign mixed[4*row + col]    = diagonal ? round_out[4*row + (col - row + 4) % 4] : round_out[4*row + col];
        end
    end
    for (genvar col = 0; col < 4; col++) begin : g_mix
        chacha_quarter_round u_mix (
            .a(round_in[col]),      .b(round_in[4 + col]),      .c(round_in[8 + col]),      .d(round_in[12 + col]),
            .a_out(round_out[col]), .b_out(round_out[4 + col]), .c_out(round_out[8 + col]), .d_out(round_out[12 + col])
        );
    end

    words_t original;
    always_ff @(posedge clk) begin
        done <= 1'b0;
        if (rst) begin
            busy   <= 1'b0;
            finish <= 1'b0;
            round  <= '0;
        end else if (start && !busy) begin
            busy     <= 1'b1;
            finish   <= 1'b0;
            round    <= '0;
            state    <= first;
            original <= first;
        end else if (busy && !finish) begin
            state  <= mixed;
            round  <= round + 1'b1;
            finish <= (round == 5'd19);
        end else if (finish) begin
            for (int i = 0; i < 16; i++) block[32*i +: 32] <= state[i] + original[i];
            busy   <= 1'b0;
            finish <= 1'b0;
            done   <= 1'b1;
        end
    end
endmodule
