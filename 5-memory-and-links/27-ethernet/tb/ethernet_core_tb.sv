`timescale 1ns / 1ps
// Plays a computer that asks for the address of the board and then pings it. Every answer
// is taken apart and checked with sums that are worked out in another way than in the
// design. In between come damaged frames and frames for somebody else: no answer allowed.
//
// The whole conversation goes to conversation.txt. Wireshark can read that: File >
// Import from Hex Dump.
module ethernet_core_tb;
    localparam logic [47:0] BOARD_MAC = 48'h02_00_00_46_50_47, PC_MAC = 48'h02_00_00_00_00_99;
    localparam logic [31:0] BOARD_IP  = 32'hC0A8_0132,         PC_IP  = 32'hC0A8_0101;

    logic async_rst = 1, rx_clk = 0, tx_clk = 0, rx_dv = 0, rx_er = 0, tx_en, answered_ping;
    logic [3:0] rxd = 0, txd;
    int errors = 0, answers = 0, pings = 0;
    ethernet_core dut (.*);
    always #20    rx_clk = ~rx_clk;            // both are 25 MHz, but not quite the same
    always #20.03 tx_clk = ~tx_clk;

    typedef byte unsigned bytes [$];

    task complain(input string what);
        errors++;
        if (errors < 8) $display("  %0t: %s", $time, what);
    endtask

    // --- the checksums again, but the slow way from the standards ---
    function automatic logic [31:0] frame_check(input bytes f, input int n);
        logic [31:0] r;
        logic [7:0]  c;
        r = '1;
        for (int i = 0; i < n; i++) begin
            c = f[i];
            for (int b = 0; b < 8; b++) r = {r[30:0], 1'b0} ^ ((r[31] ^ c[b]) ? 32'h04C1_1DB7 : 32'h0);
        end
        r = ~r;
        for (int i = 0; i < 32; i++) frame_check[i] = r[31 - i];
    endfunction
    function automatic logic [15:0] word_sum(input bytes f, input int from, input int to);
        int s;
        s = 0;
        for (int i = from; i < to; i += 2) s += {f[i], (i + 1 < to) ? f[i + 1] : 8'h00};
        while (s > 65535) s = (s & 65535) + (s >> 16);
        return 16'(s);
    endfunction

    // --- the computer's side ---
    int log_file;
    function automatic void put(ref bytes f, input logic [47:0] value, input int n);
        for (int i = n - 1; i >= 0; i--) f.push_back(value[8*i +: 8]);
    endfunction
    task write_down(input bytes f);
        for (int i = 0; i < f.size() - 4; i++) begin
            if (i % 16 == 0 && i != 0) $fwrite(log_file, "\n");
            if (i % 16 == 0) $fwrite(log_file, "%06x", i[23:0]);
            $fwrite(log_file, " %02x", f[i]);
        end
        $fwrite(log_file, "\n\n");
    endtask

    task send(input bytes f, input bit damage);
        bytes g;
        logic [7:0]  c;
        logic [31:0] check;
        g = f;
        while (g.size() < 60) g.push_back(8'h00);
        check = frame_check(g, g.size());
        for (int i = 0; i < 4; i++) g.push_back(check[8*i +: 8]);
        write_down(g);
        if (damage) g[$urandom_range(g.size() - 1)] ^= 8'(1 << $urandom_range(7));
        for (int i = 0; i < 16; i++) begin @(posedge rx_clk); #15 rx_dv = 1; rxd = (i == 15) ? 4'hD : 4'h5; end
        foreach (g[i]) begin
            c = g[i];
            @(posedge rx_clk); #15 rxd = c[3:0];
            @(posedge rx_clk); #15 rxd = c[7:4];
        end
        @(posedge rx_clk); #15 rx_dv = 0; rxd = 0;
        repeat (24) @(posedge rx_clk);
    endtask

    function automatic bytes arp_question(input logic [31:0] who);
        bytes f;
        put(f, '1, 6); put(f, PC_MAC, 6); put(f, 16'h0806, 2);
        put(f, 48'h0001_0800_0604, 6); put(f, 16'h0001, 2);
        put(f, PC_MAC, 6); put(f, PC_IP, 4); put(f, 0, 6); put(f, who, 4);
        return f;
    endfunction

    function automatic bytes ping(input logic [47:0] mac, input logic [31:0] ip, input logic [7:0] protocol, input int n);
        bytes f;
        logic [15:0] s;
        put(f, mac, 6); put(f, PC_MAC, 6); put(f, 16'h0800, 2);
        put(f, 16'h4500, 2); put(f, 16'(28 + n), 2); put(f, 16'($urandom), 2); put(f, 16'h4000, 2);
        put(f, {8'd64, protocol}, 2); put(f, 0, 2); put(f, PC_IP, 4); put(f, ip, 4);
        s = ~word_sum(f, 14, 34); f[24] = s[15:8]; f[25] = s[7:0];
        put(f, 16'h0800, 2); put(f, 0, 2); put(f, $urandom, 4);
        for (int i = 0; i < n; i++) f.push_back(8'($urandom));
        s = ~word_sum(f, 34, f.size()); f[36] = s[15:8]; f[37] = s[7:0];
        return f;
    endfunction

    // --- collect what the board sends ---
    bytes answer;
    int   silence = 100;
    initial forever begin
        bytes nibbles, f;
        @(posedge tx_clk);
        if (tx_en !== 1'b1) silence++;
        else begin
            if (silence < 24) complain("the pause between two frames is too short");
            silence = 0;
            nibbles.delete();
            f.delete();
            while (tx_en) begin nibbles.push_back(8'(txd)); @(posedge tx_clk); end
            silence = 1;
            for (int i = 0; i < 15; i++) if (nibbles[i] != 8'h05) complain("wrong preamble");
            if (nibbles[15] != 8'h0D) complain("wrong start mark");
            for (int i = 16; i + 1 < nibbles.size(); i += 2) f.push_back(nibbles[i] + 8'd16 * nibbles[i + 1]);
            if (nibbles.size() % 2 != 0) complain("half a byte");
            if (f.size() < 64) complain("the frame is too short");
            if ({f[f.size()-1], f[f.size()-2], f[f.size()-3], f[f.size()-4]} != frame_check(f, f.size() - 4)) complain("wrong frame checksum");
            write_down(f);
            answer = f;
            answers++;
        end
    end

    task expect_answers(input int n, input string what);
        repeat (400) @(posedge tx_clk);
        while (tx_en) @(posedge tx_clk);
        repeat (5) @(posedge tx_clk);
        if (answers != n) begin complain({what, ": wrong number of answers"}); answers = n; end
    endtask

    function automatic logic [47:0] get(input int from, input int n);
        get = 0;
        for (int i = 0; i < n; i++) get = {get[39:0], answer[from + i]};
    endfunction

    task ping_and_check(input int n);
        bytes q;
        q = ping(BOARD_MAC, BOARD_IP, 8'd1, n);
        send(q, 0);
        pings++;
        expect_answers(pings + 1, "ping");
        if (get(0, 6) != PC_MAC || get(6, 6) != BOARD_MAC)  complain("wrong hardware addresses");
        if (get(26, 4) != 48'(BOARD_IP) || get(30, 4) != 48'(PC_IP)) complain("wrong IP addresses");
        if (word_sum(answer, 14, 34) != 16'hFFFF)           complain("wrong IP checksum");
        if (word_sum(answer, 34, 42 + n) != 16'hFFFF)       complain("wrong ping checksum");
        if (answer[34] != 0 || answer[35] != 0)             complain("not a ping answer");
        for (int i = 38; i < 42 + n; i++) if (answer[i] != q[i]) begin complain("the content changed"); break; end
    endtask

    initial begin
        log_file = $fopen("conversation.txt", "w");
        #200 async_rst = 0;
        repeat (20) @(posedge rx_clk);

        send(arp_question(BOARD_IP), 0);
        expect_answers(1, "ARP");
        if (get(0, 6) != PC_MAC || get(6, 6) != BOARD_MAC || get(12, 2) != 48'h0806 || get(20, 2) != 2) complain("wrong ARP answer");
        if (get(22, 6) != BOARD_MAC || get(28, 4) != 48'(BOARD_IP)) complain("wrong address in the ARP answer");
        if (get(32, 6) != PC_MAC || get(38, 4) != 48'(PC_IP))       complain("the ARP answer goes to the wrong one");

        ping_and_check(32);                                 // what Windows sends
        ping_and_check(56);                                 // what Linux sends
        ping_and_check(0);
        ping_and_check(1472);                               // the largest one
        for (int i = 0; i < 60; i++) ping_and_check($urandom_range(100));

        // None of these may be answered.
        send(arp_question(BOARD_IP + 1), 0);
        send(ping(BOARD_MAC, BOARD_IP + 1, 8'd1, 32), 0);   // another IP address
        send(ping(PC_MAC, BOARD_IP, 8'd1, 32), 0);          // another hardware address
        send(ping(BOARD_MAC, BOARD_IP, 8'd17, 32), 0);      // not a ping
        for (int i = 0; i < 20; i++) send(ping(BOARD_MAC, BOARD_IP, 8'd1, 32), 1);
        expect_answers(pings + 1, "frames to ignore");

        // Two questions right after each other: the second comes too early and is lost.
        send(ping(BOARD_MAC, BOARD_IP, 8'd1, 400), 0);
        send(ping(BOARD_MAC, BOARD_IP, 8'd1, 10), 0);
        pings++;
        repeat (800) @(posedge tx_clk);
        expect_answers(pings + 1, "a question during an answer");
        ping_and_check(20);                                 // and life goes on

        $display("  %0d pings answered", pings);
        if (errors == 0) $display("PASS: ethernet_core_tb");
        else             $display("FAIL: ethernet_core_tb (%0d errors)", errors);
        $finish;
    end
endmodule
