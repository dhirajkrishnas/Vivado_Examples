// The checksum at the end of every Ethernet frame, four bits at a time.
//
// It is the remainder of a long division of the whole frame by a fixed number, done
// with XOR in place of subtraction. Lowest bit first, like the bits on the cable.
package crc32_pkg;
    function automatic logic [31:0] crc32(input logic [31:0] crc, input logic [3:0] nibble);
        for (int i = 0; i < 4; i++) crc = (crc >> 1) ^ ((crc[0] ^ nibble[i]) ? 32'hEDB8_8320 : 32'h0);
        return crc;
    endfunction

    // Whoever divides a complete frame, checksum included, always gets this remainder.
    localparam logic [31:0] GOOD = 32'hDEBB_20E3;
endpackage
