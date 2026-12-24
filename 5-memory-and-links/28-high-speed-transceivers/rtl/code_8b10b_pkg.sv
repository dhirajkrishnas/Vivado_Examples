// The 8b/10b code. Every byte becomes ten bits, chosen so that
//
//   - there are never more than five equal bits in a row, so the receiver always finds
//     enough edges to keep its clock in step
//   - ones and zeros are equally frequent, so the line can go through a capacitor
//
// A byte is cut in two: the low five bits become six, the high three become four. Most
// halves have as many ones as zeros. The others exist in two versions, one with more
// ones and one with more zeros, and the encoder picks the one that evens out the sum.
package code_8b10b_pkg;
    // The version with more ones. The first bit on the wire is on the left.
    function automatic logic [5:0] six(input logic [4:0] x);
        case (x)
            5'd0:  six = 6'b100111;  5'd1:  six = 6'b011101;  5'd2:  six = 6'b101101;  5'd3:  six = 6'b110001;
            5'd4:  six = 6'b110101;  5'd5:  six = 6'b101001;  5'd6:  six = 6'b011001;  5'd7:  six = 6'b111000;
            5'd8:  six = 6'b111001;  5'd9:  six = 6'b100101;  5'd10: six = 6'b010101;  5'd11: six = 6'b110100;
            5'd12: six = 6'b001101;  5'd13: six = 6'b101100;  5'd14: six = 6'b011100;  5'd15: six = 6'b010111;
            5'd16: six = 6'b011011;  5'd17: six = 6'b100011;  5'd18: six = 6'b010011;  5'd19: six = 6'b110010;
            5'd20: six = 6'b001011;  5'd21: six = 6'b101010;  5'd22: six = 6'b011010;  5'd23: six = 6'b111010;
            5'd24: six = 6'b110011;  5'd25: six = 6'b100110;  5'd26: six = 6'b010110;  5'd27: six = 6'b110110;
            5'd28: six = 6'b001110;  5'd29: six = 6'b101110;  5'd30: six = 6'b011110;  default: six = 6'b101011;
        endcase
    endfunction
    function automatic logic [3:0] four(input logic [2:0] y);
        case (y)
            3'd0: four = 4'b1011;  3'd1: four = 4'b1001;  3'd2: four = 4'b0101;  3'd3: four = 4'b1100;
            3'd4: four = 4'b1101;  3'd5: four = 4'b1010;  3'd6: four = 4'b0110;  default: four = 4'b1110;
        endcase
    endfunction

    function automatic logic even6(input logic [5:0] c); return $countones(c) == 3; endfunction
    function automatic logic even4(input logic [3:0] c); return $countones(c) == 2; endfunction

    // "more" is the running sum: 1 when more ones than zeros went out so far.
    function automatic logic [5:0] encode6(input logic [4:0] x, input logic more);
        // 7 is even, but has two versions as well. Otherwise too many equal bits could meet.
        return (more && (!even6(six(x)) || x == 5'd7)) ? ~six(x) : six(x);
    endfunction
    function automatic logic [3:0] encode4(input logic [2:0] y, input logic [4:0] x, input logic more);
        logic [3:0] c;
        c = four(y);
        // The same reason: after some halves, 1110 would make a row of five or six.
        if (y == 3'd7 && more  && (x == 5'd11 || x == 5'd13 || x == 5'd14)) c = 4'b0111;
        if (y == 3'd7 && !more && (x == 5'd17 || x == 5'd18 || x == 5'd20)) c = 4'b0111;
        return (more && (!even4(c) || y == 3'd3)) ? ~c : c;
    endfunction

    // The comma: ten bits that no two bytes can ever form, at any position. With it, the
    // receiver finds out where a byte begins.
    localparam logic [9:0] COMMA = 10'b0011111010;
endpackage
