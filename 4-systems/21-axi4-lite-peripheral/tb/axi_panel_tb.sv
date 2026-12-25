`timescale 1ns / 1ps
// Plays the processor. The AXI rules leave a lot of freedom: the address may come
// before the data, after it or together with it, and answers may be collected late.
// A peripheral must cope with all of it, so the test picks at random.
module axi_panel_tb;
    logic aclk = 0, aresetn = 0;
    logic [5:0]  s_axi_awaddr = 0, s_axi_araddr = 0;
    logic [2:0]  s_axi_awprot = 0, s_axi_arprot = 0;
    logic        s_axi_awvalid = 0, s_axi_awready, s_axi_wvalid = 0, s_axi_wready;
    logic [31:0] s_axi_wdata = 0, s_axi_rdata;
    logic [3:0]  s_axi_wstrb = 0;
    logic [1:0]  s_axi_bresp, s_axi_rresp;
    logic        s_axi_bvalid, s_axi_bready = 0, s_axi_arvalid = 0, s_axi_arready, s_axi_rvalid, s_axi_rready = 0;
    logic [15:0] switches = 16'h1234, leds;
    logic        button = 0;
    int          errors = 0, on;
    logic [31:0] got;
    logic [15:0] want_leds;

    axi_panel #(.STABLE_CYCLES(4)) dut (.*);
    always #5 aclk = ~aclk;

    task automatic fail(input string what);
        if (errors < 8) $display("  %0t: %s", $time, what);
        errors++;
    endtask

    // A sender must keep valid and its data until ready. These two do.
    task automatic send_address(input logic [5:0] addr);
        repeat ($urandom_range(4)) @(negedge aclk);
        s_axi_awaddr = addr; s_axi_awvalid = 1;
        do @(posedge aclk); while (!s_axi_awready);
        @(negedge aclk) s_axi_awvalid = 0; s_axi_awaddr = 6'($urandom);
    endtask
    task automatic send_data(input logic [31:0] data, input logic [3:0] strb);
        repeat ($urandom_range(4)) @(negedge aclk);
        s_axi_wdata = data; s_axi_wstrb = strb; s_axi_wvalid = 1;
        do @(posedge aclk); while (!s_axi_wready);
        @(negedge aclk) s_axi_wvalid = 0; s_axi_wdata = $urandom;
    endtask

    task automatic send_read(input logic [5:0] addr);
        repeat ($urandom_range(4)) @(negedge aclk);
        s_axi_araddr = addr; s_axi_arvalid = 1;
        do @(posedge aclk); while (!s_axi_arready);
        @(negedge aclk) s_axi_arvalid = 0; s_axi_araddr = 6'($urandom);
    endtask

    // --- the rules, checked in every clock cycle ---
    // An answer waits, unchanged, until it is taken. It says "okay" (00). And a write is
    // answered only after its address and its data have both arrived.
    int          aw = 0, w = 0, b = 0, ar = 0, r = 0;           // how many moved on each channel
    logic        b_waiting = 0, r_waiting = 0;
    logic [31:0] r_held;
    always @(posedge aclk) if (aresetn) begin
        if (b_waiting && s_axi_bvalid !== 1'b1)                         fail("bvalid went away before bready came");
        if (r_waiting && (s_axi_rvalid !== 1'b1 || s_axi_rdata !== r_held)) fail("the answer to a read did not wait for rready");
        if (s_axi_bvalid && s_axi_bresp !== 2'b00)                      fail("bresp is not okay");
        if (s_axi_rvalid && s_axi_rresp !== 2'b00)                      fail("rresp is not okay");
        if (s_axi_bvalid && (b >= aw || b >= w))                        fail("a write was answered before it was complete");
        if (s_axi_rvalid && r >= ar)                                    fail("an answer to a read that nobody asked for");
        b_waiting = s_axi_bvalid && !s_axi_bready;
        r_waiting = s_axi_rvalid && !s_axi_rready;
        r_held    = s_axi_rdata;
        if (s_axi_awvalid && s_axi_awready) aw++;
        if (s_axi_wvalid  && s_axi_wready)  w++;
        if (s_axi_bvalid  && s_axi_bready)  b++;
        if (s_axi_arvalid && s_axi_arready) ar++;
        if (s_axi_rvalid  && s_axi_rready)  r++;
    end

    task automatic write(input logic [5:0] addr, input logic [31:0] data, input logic [3:0] strb = 4'hF);
        int waited = 0;
        @(negedge aclk);
        fork
            send_address(addr);
            send_data(data, strb);
        join
        repeat ($urandom_range(3)) @(negedge aclk);
        s_axi_bready = 1;
        do begin @(posedge aclk); waited++; end while (!s_axi_bvalid && waited < 50);
        if (!s_axi_bvalid) fail($sformatf("no answer to a write to %h", addr));
        @(negedge aclk) s_axi_bready = 0;
    endtask

    task automatic read(input logic [5:0] addr, output logic [31:0] data);
        int waited = 0;
        @(negedge aclk) s_axi_araddr = addr; s_axi_arvalid = 1;
        do @(posedge aclk); while (!s_axi_arready);
        @(negedge aclk) s_axi_arvalid = 0;
        repeat ($urandom_range(3)) @(negedge aclk);
        s_axi_rready = 1;
        do begin @(posedge aclk); waited++; end while (!s_axi_rvalid && waited < 50);
        data = s_axi_rdata;
        @(negedge aclk) s_axi_rready = 0;
    endtask

    task automatic expect_read(input logic [5:0] addr, input logic [31:0] want);
        logic [31:0] value;
        read(addr, value);
        if (value !== want) fail($sformatf("register %h is %h, expected %h", addr, value, want));
    endtask

    // --- a busy processor: new requests go out before the old ones are answered ---
    // Half of the time "ready" stays 0 until the answer is there. A peripheral that waits for
    // "ready" before it raises "valid" would then wait for ever.
    task automatic take_writes(input int n);
        repeat (n) begin
            int waited = 0;
            if ($urandom_range(1)) while (!s_axi_bvalid && waited < 50) begin @(negedge aclk); waited++; end
            repeat ($urandom_range(6)) @(negedge aclk);
            s_axi_bready = 1;
            do begin @(posedge aclk); waited++; end while (!s_axi_bvalid && waited < 50);
            if (waited >= 50) fail("an answer to a write is missing");
            @(negedge aclk) s_axi_bready = 0;
        end
    endtask
    task automatic take_reads(input int n);
        for (int i = 0; i < n; i++) begin
            int          waited = 0;
            logic        was_ready;
            logic [31:0] want;
            want = (i % 2) ? {16'd0, switches} : 32'h50414E4C;
            if ($urandom_range(1)) while (!s_axi_rvalid && waited < 50) begin @(negedge aclk); waited++; end
            repeat ($urandom_range(6)) @(negedge aclk);
            was_ready = s_axi_arready;
            s_axi_rready = 1;
            #1 if (s_axi_arready !== was_ready) fail("there is a path from rready straight to arready");
            do begin @(posedge aclk); waited++; end while (!s_axi_rvalid && waited < 50);
            if (waited >= 50)                  fail("an answer to a read is missing");
            else if (s_axi_rdata !== want)     fail($sformatf("read %0d gave %h, expected %h", i, s_axi_rdata, want));
            @(negedge aclk) s_axi_rready = 0;
        end
    endtask

    task automatic busy(input int n);
        logic [31:0] last [2];                                  // the last value for LEDS and for BRIGHTNESS
        @(negedge aclk);
        fork
            for (int i = 0; i < n; i++) send_address((i % 2) ? 6'h08 : 6'h04);
            for (int i = 0; i < n; i++) begin
                logic [31:0] data;
                data = $urandom;
                last[i % 2] = data;
                send_data(data, 4'hF);
            end
            take_writes(n);
            for (int i = 0; i < n; i++) send_read((i % 2) ? 6'h0C : 6'h00);
            take_reads(n);
        join
        expect_read(6'h04, {16'd0, last[0][15:0]});
        expect_read(6'h08, {24'd0, last[1][7:0]});
    endtask

    initial begin
        repeat (4) @(negedge aclk);
        aresetn = 1;
        expect_read(6'h00, 32'h50414E4C);
        expect_read(6'h08, 32'd255);

        want_leds = 0;
        for (int n = 0; n < 200; n++) begin
            logic [31:0] data;
            logic [3:0]  strb;
            data = $urandom; strb = 4'($urandom);
            write(6'h04, data, strb);
            if (strb[0]) want_leds[7:0]  = data[7:0];
            if (strb[1]) want_leds[15:8] = data[15:8];
            expect_read(6'h04, {16'd0, want_leds});
        end
        if (leds !== want_leds) fail("the LEDs do not show the register");

        write(6'h00, 32'hFFFFFFFF);                             // read-only: nothing may happen
        expect_read(6'h00, 32'h50414E4C);
        expect_read(6'h0C, 32'h1234);

        write(6'h04, 32'h0001);                                 // brightness: count the cycles
        write(6'h08, 32'd64);
        repeat (3) @(posedge aclk);
        on = 0;
        repeat (255) begin @(negedge aclk); if (leds[0]) on++; end
        if (on != 64) fail($sformatf("on for %0d of 255 cycles, expected 64", on));

        repeat (3) begin                                        // three presses
            button = 1; repeat (12) @(posedge aclk);
            button = 0; repeat (12) @(posedge aclk);
        end
        expect_read(6'h10, 32'd3);
        expect_read(6'h10, 32'd0);

        if (errors == 0) repeat (20) busy(10);                  // only makes sense if single requests work

        if (errors == 0) $display("PASS: axi_panel_tb");
        else             $display("FAIL: axi_panel_tb (%0d errors)", errors);
        $finish;
    end
    initial begin #1_000_000 $display("FAIL: axi_panel_tb (stuck)"); $finish; end
endmodule
