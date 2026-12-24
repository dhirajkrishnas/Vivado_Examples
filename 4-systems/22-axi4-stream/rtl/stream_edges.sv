// Finds the edges in a picture that streams through, one pixel per clock cycle.
//
// For every pixel it looks at the 3 x 3 square around it (the Sobel filter):
//
//        -1  0  1            -1 -2 -1
//   gx = -2  0  2       gy =  0  0  0       result = |gx| + |gy|, at most 255
//        -1  0  1             1  2  1
//
// The chip never stores the whole picture. Two lines are enough: the square needs
// the current line and the two above it. The result belongs to the middle of the
// square, so the picture moves down and to the right by one pixel. The first two
// lines and columns have no full square; there the result is 0.
//
// Pictures in AXI4-Stream: tuser marks the first pixel of a picture, tlast marks
// the last pixel of each line.
module stream_edges #(
    parameter int WIDTH = 128                  // pixels per line
) (
    input  logic       aclk,
    input  logic       aresetn,
    input  logic [7:0] s_axis_tdata,
    input  logic       s_axis_tvalid,
    output logic       s_axis_tready,
    input  logic       s_axis_tlast,
    input  logic       s_axis_tuser,
    output logic [7:0] m_axis_tdata,
    output logic       m_axis_tvalid,
    input  logic       m_axis_tready,
    output logic       m_axis_tlast,
    output logic       m_axis_tuser
);
    localparam int XW = $clog2(WIDTH);
    wire rst = !aresetn;

    // --- clean cut at the input ---
    logic [7:0] pixel;
    logic       last, first, valid, move;
    stream_register #(.WIDTH(10)) u_in (
        .clk(aclk), .rst, .in_data({s_axis_tuser, s_axis_tlast, s_axis_tdata}), .in_valid(s_axis_tvalid), .in_ready(s_axis_tready),
        .out_data({first, last, pixel}), .out_valid(valid), .out_ready(move)
    );

    // Everything below moves together, or not at all.
    assign move = !m_axis_tvalid || m_axis_tready;
    wire take = move && valid;

    // --- step 1: which pixel is this, and what was above it? ---
    logic [XW-1:0] x, x1;
    logic          line_ok, two_ok;            // at least one / two lines above
    logic          square_ok1, valid1, last1, first1;
    logic [7:0]    pixel1, above1, above2;
    logic [7:0]    line_a [WIDTH], line_b [WIDTH];

    always_ff @(posedge aclk) if (take) begin
        above1 <= line_a[first ? '0 : x];      // one line up
        above2 <= line_b[first ? '0 : x];      // two lines up
    end
    always_ff @(posedge aclk) if (move && valid1) begin
        line_a[x1] <= pixel1;                  // the current line becomes "one up" ...
        line_b[x1] <= above1;                  // ... and that one becomes "two up"
    end

    always_ff @(posedge aclk) begin
        if (rst) begin
            x       <= '0;
            line_ok <= 1'b0;
            two_ok  <= 1'b0;
        end else if (take) begin
            x <= last ? '0 : (first ? XW'(1) : x + 1'b1);
            if (first)     {two_ok, line_ok} <= 2'b00;
            else if (last) {two_ok, line_ok} <= {line_ok, 1'b1};
        end
        if (take) begin
            pixel1     <= pixel;
            x1         <= first ? '0 : x;
            last1      <= last;
            first1     <= first;
            square_ok1 <= two_ok && !first && (x >= XW'(2));
        end
    end

    // --- step 2: slide the 3 x 3 square ---
    logic [7:0] s [3][3];                      // s[row][column]; row 0 on top, column 0 on the left
    logic       square_ok2, valid2, last2, first2;
    always_ff @(posedge aclk) if (move && valid1) begin
        for (int r = 0; r < 3; r++) begin
            s[r][0] <= s[r][1];
            s[r][1] <= s[r][2];
        end
        s[0][2] <= above2;
        s[1][2] <= above1;
        s[2][2] <= pixel1;
        square_ok2 <= square_ok1;
        last2      <= last1;
        first2     <= first1;
    end

    // --- step 3: the four sides. step 4: their differences. step 5: the sizes of those ---
    logic [9:0]         left, right, top, bottom;          // each at most 4 x 255
    logic signed [10:0] gx, gy;
    logic               square_ok3, valid3, last3, first3;
    logic               square_ok4, valid4, last4, first4;
    function automatic logic [9:0] side(input logic [7:0] a, input logic [7:0] b, input logic [7:0] c);
        return 10'(a) + {1'b0, b, 1'b0} + 10'(c);
    endfunction
    always_ff @(posedge aclk) if (move) begin
        left   <= side(s[0][0], s[1][0], s[2][0]);
        right  <= side(s[0][2], s[1][2], s[2][2]);
        top    <= side(s[0][0], s[0][1], s[0][2]);
        bottom <= side(s[2][0], s[2][1], s[2][2]);
        gx     <= signed'({1'b0, right})  - signed'({1'b0, left});
        gy     <= signed'({1'b0, bottom}) - signed'({1'b0, top});
        {square_ok3, last3, first3} <= {square_ok2, last2, first2};
        {square_ok4, last4, first4} <= {square_ok3, last3, first3};
    end

    logic [11:0] size;
    always_comb size = 12'(gx < 0 ? -gx : gx) + 12'(gy < 0 ? -gy : gy);

    always_ff @(posedge aclk) begin
        if (move) begin
            m_axis_tdata <= !square_ok4 ? 8'd0 : (size > 12'd255) ? 8'd255 : size[7:0];
            m_axis_tlast <= last4;
            m_axis_tuser <= first4;
        end
        if (rst)       {m_axis_tvalid, valid4, valid3, valid2, valid1} <= '0;
        else if (move) {m_axis_tvalid, valid4, valid3, valid2, valid1} <= {valid4, valid3, valid2, valid1, valid};
    end
endmodule
