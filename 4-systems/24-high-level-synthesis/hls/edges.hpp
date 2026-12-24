#pragma once
#include <ap_axi_sdata.h>
#include <hls_stream.h>

constexpr int WIDTH = 128;
constexpr int MAX_HEIGHT = 1080;

// One pixel on an AXI4-Stream: 8 bits of data, and "user" for the first pixel of a picture.
using Pixel = ap_axiu<8, 1, 0, 0>;

void edges(hls::stream<Pixel> &in, hls::stream<Pixel> &out, int height);
