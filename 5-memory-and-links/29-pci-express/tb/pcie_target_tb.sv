`timescale 1ns / 1ps
// Plays the computer, one packet at a time: writes of single bytes, reads, and questions
// and writes that the card does not support. The other side is slow at random moments.
module pcie_target_tb;
    localparam logic [15:0] CARD = 16'h0300, COMPUTER = 16'h0018;
    logic clk = 0, rst = 1, rx_valid = 0, rx_last = 0, rx_ready, tx_valid, tx_last, tx_ready = 0;
    logic [63:0] rx_data = 0, tx_data;
    logic [7:0]  tx_keep;
    logic [3:0]  leds;
    int errors = 0, reads = 0;
    pcie_target dut (.my_id(CARD), .*);
    always #8 clk = ~clk;

    task complain(input string what);
        errors++;
        if (errors < 10) $display("  %0t: %s", $time, what);
    endtask

    // --- packets to the card. The words go into the queue in the order of the standard. ---
    logic [31:0] w [$];
    task send();
        while (w.size() > 0) begin
            while ($urandom_range(3) == 0) begin rx_valid = 0; rx_data = 'x; @(negedge clk); end
            rx_valid = 1;
            rx_data[31:0]  = w.pop_front();
            rx_data[63:32] = (w.size() > 0) ? w.pop_front() : 'x;
            rx_last = (w.size() == 0);
            while (!rx_ready) @(negedge clk);
            @(negedge clk);
        end
        rx_valid = 0; rx_last = 0; rx_data = 'x;
    endtask
    function automatic logic [31:0] swap(input logic [31:0] v); return {v[7:0], v[15:8], v[23:16], v[31:24]}; endfunction

    task write(input logic [31:0] address, input logic [31:0] value, input logic [3:0] be);
        w.delete();
        w.push_back(32'h4000_0001); w.push_back({COMPUTER, 8'h00, 4'h0, be}); w.push_back(address); w.push_back(swap(value));
        send();
    endtask

    // --- answers from the card ---
    logic [31:0] a [8];                       // the words of the last answer ...
    int          a_size = 0;                  // ... and how many
    logic        held = 0;
    logic [73:0] was;
    int          answers = 0;
    always @(negedge clk) tx_ready = ($urandom_range(2) != 0);
    always @(posedge clk) begin
        if (held && {tx_valid, tx_last, tx_keep, tx_data} !== was) complain("an answer changed before it was taken");
        held   <= tx_valid && !tx_ready && !rst;
        was  <= {tx_valid, tx_last, tx_keep, tx_data};
        if (tx_valid && tx_ready && !rst) begin
            a[a_size % 8] = tx_data[31:0];
            a_size++;
            if (tx_keep[4]) begin a[a_size % 8] = tx_data[63:32]; a_size++; end
            if (tx_last) answers++;
        end
    end

    // Asks for one word, or for whatever "head" says. Leaves the answer in "a".
    logic [7:0] tag = 0;
    logic [2:0] traffic_class;                // two fields that the answer must repeat
    logic [1:0] attributes;
    task ask(input logic [31:0] head, input logic [31:0] address, input logic [3:0] be, input logic more_words);
        int count;
        a_size = 0;
        tag = 8'($urandom);
        {traffic_class, attributes} = (head[28:24] == 0) ? 5'($urandom) : 5'd0;      // only for memory
        w.delete();
        w.push_back(head | {9'd0, traffic_class, 6'd0, attributes, 12'd0}); w.push_back({COMPUTER, tag, 4'h0, be});
        if (more_words) w.push_back(32'h0000_0001);           // the upper half of a 64-bit address
        w.push_back(address);
        count = answers;
        send();
        repeat (60) if (answers == count) @(negedge clk);
        if (answers != count + 1) complain("no answer: a real computer would hang now");
        if (a_size < 3) complain("the answer is too short");
        if (a[0][22:20] != traffic_class || a[0][13:12] != attributes) complain("the answer has another traffic class or other attributes");
        a[0][22:20] = 0; a[0][13:12] = 0;     // checked; the rest is easier to compare without them
        if (a[1][31:16] != CARD)     complain("the answer does not say who sends it");
        if (a[2][31:16] != COMPUTER) complain("the answer goes to somebody else");
        if (a[2][15:8] != tag)       complain("the answer belongs to another question (wrong tag)");
        reads++;
    endtask

    task read(input logic [31:0] address, input logic [3:0] be, input logic [31:0] want);
        int first, last;
        logic [31:0] got, mask;
        ask(32'h0000_0001, address, be, 0);
        for (int i = 0; i < 4; i++) mask[8*i +: 8] = {8{be[i]}};
        for (first = 0; first < 3 && !be[first]; first++);
        for (last = 3; last > 0 && !be[last]; last--);
        if (a[0] != 32'h4A00_0001 || a_size != 4) complain("not an answer with one word");
        if (a[1][15:0] != 16'(last - first + 1))    complain("wrong number of bytes");
        if (a[2][6:0] != address[6:0] + 7'(first))  complain("wrong address in the answer");
        got = swap(a[3]);
        if (((got ^ want) & mask) != 0) complain("wrong data");
    endtask

    task refused(input string what);
        if (a[0] != 32'h0A00_0000 || a[1][15:13] != 3'b001 || a_size != 3) complain({what, " must be refused politely"});
    endtask

    logic [31:0] model;                       // what SCRATCH must hold

    // Writes that the card cannot do. It must ignore them, and nobody may get an answer.
    task ignored(input string what, input logic [31:0] head, input int words, input logic more_words);
        int count;
        count = answers;
        w.delete();
        w.push_back(head); w.push_back({COMPUTER, 8'h00, (words > 1) ? 8'hFF : 8'h0F});
        if (more_words) w.push_back(32'h0000_0004);           // a careless card takes this for the address
        w.push_back(32'hF7C0_0004);                           // LEDS, and SCRATCH behind it
        for (int i = 0; i < words; i++) w.push_back(32'h0000_0001);     // looks like the start of a question
        send();
        repeat (60) @(negedge clk);
        if (answers != count) complain({what, " got an answer"});
        if (leds != 4'hA)     complain({what, " changed the LEDs"});
        read(32'hF7C0_0008, 4'hF, model);                     // unchanged, and the card still listens
    endtask

    logic [31:0] v, t1;
    logic [3:0]  be;
    initial begin
        repeat (5) @(negedge clk);
        rst = 0;
        read(32'hF7C0_0000, 4'hF, 32'h5043_4945);
        write(32'hF7C0_0004, 32'h0000_000A, 4'hF);
        repeat (3) @(negedge clk);
        if (leds != 4'hA) complain("the LEDs did not change");
        read(32'hF7C0_0004, 4'hF, 32'h0000_000A);

        write(32'hF7C0_0008, 32'h1122_3344, 4'hF);
        model = 32'h1122_3344;
        for (int i = 0; i < 200; i++) begin
            v  = $urandom;
            be = 4'($urandom_range(15, 1));
            write(32'hF7C0_0008, v, be);
            for (int b = 0; b < 4; b++) if (be[b]) model[8*b +: 8] = v[8*b +: 8];
            be = 4'(1 << $urandom_range(3));
            read(32'hF7C0_0008, be, model);
            read(32'hF7C0_0008, 4'hF, model);
        end

        ask(32'h0000_0001, 32'hF7C0_000C, 4'hF, 0); t1 = swap(a[3]);
        repeat (1000) @(negedge clk);
        ask(32'h0000_0001, 32'hF7C0_000C, 4'hF, 0);
        if (swap(a[3]) - t1 < 1000 || swap(a[3]) - t1 > 1100) complain("the clock counts wrong");

        ask(32'h0000_0002, 32'hF7C0_0000, 4'hF, 0); refused("a read of two words");
        ask(32'h2000_0001, 32'hF7C0_0000, 4'hF, 1); refused("a read with a 64-bit address");
        ask(32'h0200_0001, 32'h0000_0000, 4'hF, 0); refused("an old I/O read");
        read(32'hF7C0_0008, 4'hF, model);
        ignored("a write of two words", 32'h4000_0002, 2, 0);
        ignored("a write of seven words", 32'h4000_0007, 7, 0);
        ignored("a write with a 64-bit address", 32'h6000_0001, 1, 1);

        $display("  %0d questions answered", reads);
        if (errors == 0) $display("PASS: pcie_target_tb");
        else             $display("FAIL: pcie_target_tb (%0d errors)", errors);
        $finish;
    end
endmodule
