// The filter of lesson 22, written in C++. Compare the two: here nothing says what
// happens in which clock cycle, and there is no word about registers, valid or
// ready. The #pragma lines are the only hints about hardware.
#include "edges.hpp"

static int size(int v) { return v < 0 ? -v : v; }

void edges(hls::stream<Pixel> &in, hls::stream<Pixel> &out, int height) {
#pragma HLS INTERFACE axis port=in
#pragma HLS INTERFACE axis port=out
#pragma HLS INTERFACE s_axilite port=height
#pragma HLS INTERFACE s_axilite port=return

    static ap_uint<8> line_a[WIDTH], line_b[WIDTH];     // one and two lines up
    ap_uint<8> s[3][3];
#pragma HLS ARRAY_PARTITION variable=s complete dim=0

    for (int y = 0; y < height; y++) {
#pragma HLS LOOP_TRIPCOUNT min=96 max=96
        for (int x = 0; x < WIDTH; x++) {
#pragma HLS PIPELINE II=1
#pragma HLS LOOP_FLATTEN
            Pixel p = in.read();

            for (int r = 0; r < 3; r++) { s[r][0] = s[r][1]; s[r][1] = s[r][2]; }
            s[0][2] = line_b[x];
            s[1][2] = line_a[x];
            s[2][2] = p.data;
            line_b[x] = line_a[x];
            line_a[x] = p.data;

            int gx = (s[0][2] + 2 * s[1][2] + s[2][2]) - (s[0][0] + 2 * s[1][0] + s[2][0]);
            int gy = (s[2][0] + 2 * s[2][1] + s[2][2]) - (s[0][0] + 2 * s[0][1] + s[0][2]);
            int sum = size(gx) + size(gy);
            p.data = (x < 2 || y < 2) ? 0 : sum > 255 ? 255 : sum;
            out.write(p);
        }
    }
}
