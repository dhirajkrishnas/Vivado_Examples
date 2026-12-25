`timescale 1ns / 1ps
// Sends three pictures through the filter and compares every pixel with a model.
// From the second picture on, the receiver refuses at random. In the third, the sender
// pauses at random as well. The picture and its edges are also saved as files (camera.ppm and edges.ppm) so that you can look at them.
module stream_edges_tb;
    localparam int W = 128, H = 96, PICTURES = 3;

    logic aclk = 0, aresetn = 0;
    logic [7:0] s_axis_tdata = 0, m_axis_tdata;
    logic s_axis_tvalid = 0, s_axis_tready, s_axis_tlast = 0, s_axis_tuser = 0;
    logic m_axis_tvalid, m_axis_tready = 0, m_axis_tlast, m_axis_tuser;
    logic [7:0] picture [W*H], edges [W*H];
    int errors = 0, received = 0, stalls = 0, file;

    stream_edges #(.WIDTH(W)) dut (.*);
    always #5 aclk = ~aclk;

    // A scene: a sky that gets lighter, a sun, a mountain and a house.
    function automatic logic [7:0] scene(input int x, input int y);
        int dx = x - 96, dy = y - 26;
        if (x >= 24 && x < 56 && y >= 60 && y < 88) return (x >= 36 && x < 45 && y >= 70) ? 8'd40 : 8'd200;
        if (y >= 44 && y < 60 && x >= 40 - (y - 44) && x < 40 + (y - 44)) return 8'd90;
        if (dx * dx + dy * dy < 196) return 8'd250;
        if (y >= 88) return 8'd70;
        if (y >= 40 && (x - 92) < (y - 40) && (92 - x) < (y - 40)) return 8'd120;
        return 8'(130 + y / 2);
    endfunction

    function automatic int at(input int x, input int y);
        return int'(picture[y*W + x]);
    endfunction
    function automatic logic [7:0] model(input int x, input int y);   // the square ends at x, y
        int gx, gy;
        if (x < 2 || y < 2) return 8'd0;
        gx = at(x, y-2) + 2*at(x, y-1) + at(x, y) - at(x-2, y-2) - 2*at(x-2, y-1) - at(x-2, y);
        gy = at(x-2, y) + 2*at(x-1, y) + at(x, y) - at(x-2, y-2) - 2*at(x-1, y-2) - at(x, y-2);
        if (gx < 0) gx = -gx;
        if (gy < 0) gy = -gy;
        return (gx + gy > 255) ? 8'd255 : 8'(gx + gy);
    endfunction

    // The receiver is busy half of the time, from the second picture on.
    always @(negedge aclk) m_axis_tready = (received < W*H) ? 1'b1 : ($urandom_range(1) == 1);

    logic [9:0] held;
    logic       was_waiting = 0;
    always @(posedge aclk) if (aresetn) begin
        // The rule of AXI: an offer that has not been taken must not change.
        if (was_waiting && (!m_axis_tvalid || held != {m_axis_tuser, m_axis_tlast, m_axis_tdata})) begin
            if (errors < 5) $display("  the output changed while it was waiting");
            errors++;
        end
        was_waiting = m_axis_tvalid && !m_axis_tready;
        held        = {m_axis_tuser, m_axis_tlast, m_axis_tdata};
        if (was_waiting) stalls++;

        if (m_axis_tvalid && m_axis_tready) begin
            automatic int n = received % (W*H);
            if ({m_axis_tuser, m_axis_tlast, m_axis_tdata} !== {n == 0, n % W == W-1, model(n % W, n / W)}) begin
                if (errors < 5) $display("  picture %0d, pixel (%0d,%0d) is %0d (tuser %b, tlast %b), expected %0d (%b, %b)", received / (W*H), n % W, n / W,
                                         m_axis_tdata, m_axis_tuser, m_axis_tlast, model(n % W, n / W), n == 0, n % W == W-1);
                errors++;
            end
            edges[n] = m_axis_tdata;
            received++;
        end
    end

    initial begin
        for (int n = 0; n < W*H; n++) picture[n] = scene(n % W, n / W);
        repeat (4) @(negedge aclk);
        aresetn = 1;
        for (int n = 0; n < PICTURES*W*H; n++) begin
            while (n >= 2*W*H && $urandom_range(2) == 0) @(negedge aclk) s_axis_tvalid = 0;
            @(negedge aclk);
            s_axis_tvalid = 1;
            s_axis_tdata  = picture[n % (W*H)];
            s_axis_tuser  = (n % (W*H) == 0);
            s_axis_tlast  = (n % W == W-1);
            do @(posedge aclk); while (!s_axis_tready);
        end
        @(negedge aclk) s_axis_tvalid = 0;
        repeat (50) @(posedge aclk);
        if (received != PICTURES*W*H) begin $display("  %0d pixels came out, expected %0d", received, PICTURES*W*H); errors++; end
        if (stalls == 0) errors++;

        file = $fopen("camera.ppm", "w");
        $fwrite(file, "P3\n%0d %0d\n255\n", W, H);
        for (int n = 0; n < W*H; n++) $fwrite(file, "%0d %0d %0d\n", picture[n], picture[n], picture[n]);
        $fclose(file);
        file = $fopen("edges.ppm", "w");
        $fwrite(file, "P3\n%0d %0d\n255\n", W, H);
        for (int n = 0; n < W*H; n++) $fwrite(file, "%0d %0d %0d\n", edges[n], edges[n], edges[n]);
        $fclose(file);

        if (errors == 0) $display("PASS: stream_edges_tb (%0d pictures, %0d stalls)", PICTURES, stalls);
        else             $display("FAIL: stream_edges_tb (%0d errors)", errors);
        $finish;
    end
endmodule
