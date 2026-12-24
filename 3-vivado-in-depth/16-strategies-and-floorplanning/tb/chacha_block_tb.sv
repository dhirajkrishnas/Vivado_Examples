`timescale 1ns / 1ps
// Two published answers from RFC 8439, then random blocks checked against a model
// that is written like software. It only uses the ports, so it can also test the
// design after synthesis and after routing (lesson 17).
module chacha_block_tb;
    logic clk = 0, rst = 1, start = 0;
    logic [255:0] key;
    logic [31:0]  counter;
    logic [95:0]  nonce;
    logic busy, done;
    logic [511:0] block;
    int errors = 0;

    chacha_block dut (.*);
    always #5 clk = ~clk;

    logic [31:0] s [16];
    function automatic logic [31:0] rotate(input logic [31:0] v, input int n);
        return (v << n) | (v >> (32 - n));
    endfunction
    task automatic quarter(input int a, input int b, input int c, input int d);
        s[a] += s[b]; s[d] = rotate(s[d] ^ s[a], 16);
        s[c] += s[d]; s[b] = rotate(s[b] ^ s[c], 12);
        s[a] += s[b]; s[d] = rotate(s[d] ^ s[a], 8);
        s[c] += s[d]; s[b] = rotate(s[b] ^ s[c], 7);
    endtask
    task automatic model(output logic [511:0] result);
        logic [511:0] begin_state;
        begin_state = {nonce, counter, key, 128'h6b20657479622d323320646e61707865};
        for (int i = 0; i < 16; i++) s[i] = begin_state[32*i +: 32];
        repeat (10) begin
            quarter(0, 4, 8, 12); quarter(1, 5, 9, 13); quarter(2, 6, 10, 14); quarter(3, 7, 11, 15);
            quarter(0, 5, 10, 15); quarter(1, 6, 11, 12); quarter(2, 7, 8, 13); quarter(3, 4, 9, 14);
        end
        for (int i = 0; i < 16; i++) result[32*i +: 32] = s[i] + begin_state[32*i +: 32];
    endtask

    task automatic try(input logic [511:0] want);
        @(negedge clk) start = 1;
        @(negedge clk) start = 0;
        fork : wait_done
            begin @(posedge done); disable wait_done; end
            begin repeat (100) @(posedge clk); disable wait_done; end
        join
        @(negedge clk);
        if (block !== want) begin
            if (errors < 3) $display("  got      %h\n  expected %h", block, want);
            errors++;
        end
    endtask

    // The RFC lists bytes; the first byte is the lowest. This turns them round.
    function automatic logic [511:0] bytes(input logic [511:0] listed);
        for (int i = 0; i < 64; i++) bytes[8*i +: 8] = listed[8*(63 - i) +: 8];
    endfunction

    logic [511:0] want;
    initial begin
        key = '0; counter = 0; nonce = '0;
        #200;                                        // the chip's own start-up reset in a gate-level simulation
        repeat (4) @(negedge clk);
        rst = 0;

        // RFC 8439, appendix A.1, test vector 1
        try(bytes(512'h76b8e0ada0f13d90405d6ae55386bd28bdd219b8a08ded1aa836efcc8b770dc7da41597c5157488d7724e03fb8d84a376a43b8f41518a11cc387b669b2ee6586));

        // RFC 8439, section 2.3.2
        for (int i = 0; i < 32; i++) key[8*i +: 8] = 8'(i);
        counter = 1;
        nonce   = {32'h00000000, 32'h4a000000, 32'h09000000};
        try(bytes(512'h10f1e7e4d13b5915500fdd1fa32071c4c7d1f4c733c068030422aa9ac3d46c4ed2826446079faa0914c2d705d98b02a2b5129cd1de164eb9cbd083e8a2503c4e));

        for (int n = 0; n < 50; n++) begin
            for (int i = 0; i < 8; i++) key[32*i +: 32] = $urandom;
            for (int i = 0; i < 3; i++) nonce[32*i +: 32] = $urandom;
            counter = $urandom;
            model(want);
            try(want);
        end
        if (errors == 0) $display("PASS: chacha_block_tb (2 RFC answers, 50 random blocks)");
        else             $display("FAIL: chacha_block_tb (%0d errors)", errors);
        $finish;
    end
endmodule
