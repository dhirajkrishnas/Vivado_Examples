// An ordinary C++ program that tests an ordinary C++ function. The tool runs it
// twice: with the function (csim), and with the hardware made from it (cosim).
#include "edges.hpp"
#include <cstdio>
#include <cstdlib>

constexpr int H = 96;

static int scene(int x, int y) {
    int dx = x - 96, dy = y - 26;
    if (x >= 24 && x < 56 && y >= 60 && y < 88) return (x >= 36 && x < 45 && y >= 70) ? 40 : 200;
    if (y >= 44 && y < 60 && x >= 84 - y && x < y - 4) return 90;
    if (dx * dx + dy * dy < 196) return 250;
    if (y >= 88) return 70;
    if (y >= 40 && abs(x - 92) < y - 40) return 120;
    return 130 + y / 2;
}

static int expected(int x, int y) {
    if (x < 2 || y < 2) return 0;
    int gx = scene(x, y-2) + 2*scene(x, y-1) + scene(x, y) - scene(x-2, y-2) - 2*scene(x-2, y-1) - scene(x-2, y);
    int gy = scene(x-2, y) + 2*scene(x-1, y) + scene(x, y) - scene(x-2, y-2) - 2*scene(x-1, y-2) - scene(x, y-2);
    int sum = abs(gx) + abs(gy);
    return sum > 255 ? 255 : sum;
}

int main() {
    hls::stream<Pixel> in, out;
    int errors = 0;
    for (int picture = 0; picture < 2; picture++) {
        for (int y = 0; y < H; y++) for (int x = 0; x < WIDTH; x++) {
            Pixel p;
            p.data = scene(x, y);
            p.keep = p.strb = 1;
            p.user = (x == 0 && y == 0);
            p.last = (x == WIDTH - 1);
            in.write(p);
        }
        edges(in, out, H);
        for (int y = 0; y < H; y++) for (int x = 0; x < WIDTH; x++) {
            Pixel p = out.read();
            if (p.data != expected(x, y) || p.last != (x == WIDTH - 1) || p.user != (x == 0 && y == 0)) errors++;
        }
    }
    printf(errors ? "FAIL: edges_tb (%d errors)\n" : "PASS: edges_tb (2 pictures)\n", errors);
    return errors ? 1 : 0;                  // a value other than 0 tells the tool that it failed
}
