// Reads frames and answers two kinds of them:
//
//   ARP      "Who has 192.168.1.50?"       "I do, and this is my hardware address."
//   ping     "Are you there? abcdef..."    "Yes. abcdef..."
//
// The trick: an answer is nearly the same as the question. So the question stays where
// it is, in a memory of 2 KB. While the answer goes out, a few bytes are taken from
// another place (sender and receiver change sides) and a few are replaced.
//
//   byte  0: to       6: from     12: type (0800 IP, 0806 ARP)
//   IP   14: 45      23: 1 = ICMP  26: from    30: to     34: 8 = ping   36: checksum
//   ARP  20: 1 = question          22: from (hardware)  28: from  32: -  38: who has?
module ping_answerer #(
    parameter logic [47:0] MAC = 48'h02_00_00_46_50_47,
    parameter logic [31:0] IP  = {8'd192, 8'd168, 8'd1, 8'd50}
) (
    input  logic        clk,
    input  logic        rst,
    // From the receiver. Always taken at once: a frame that comes too early is dropped.
    input  logic [7:0]  in_data,
    input  logic        in_valid,
    input  logic        in_last,              // in_data[0] then says whether the frame was good
    // To the transmitter.
    output logic        start,
    output logic [10:0] length,
    input  logic [10:0] index,
    output logic [7:0]  data,
    input  logic        busy,

    output logic        answered_ping         // one pulse per answer, for the LEDs
);
    logic [7:0]  frame [2048];
    logic [10:0] count;
    logic        dropping;                    // this frame came while an answer was going out

    // --- listen: compare every byte with what it must be ---
    logic for_me, broadcast, is_arp, is_ping, too_long;
    function automatic logic [7:0] mac_byte(input logic [2:0] i);
        return MAC[8 * (5 - i) +: 8];
    endfunction
    function automatic logic [7:0] ip_byte(input logic [1:0] i);
        return IP[8 * (3 - i) +: 8];
    endfunction

    logic       arp_ok, ping_ok;              // false for a byte that does not fit
    always_comb begin
        arp_ok  = 1'b1;
        ping_ok = 1'b1;
        case (count)
            11'd12: begin arp_ok = (in_data == 8'h08); ping_ok = (in_data == 8'h08); end
            11'd13: begin arp_ok = (in_data == 8'h06); ping_ok = (in_data == 8'h00); end
            11'd14: ping_ok = (in_data == 8'h45);                            // IPv4, normal header
            11'd20: begin arp_ok = (in_data == 8'h00); ping_ok = (in_data[5:0] == 6'd0); end
            11'd21: begin arp_ok = (in_data == 8'h01); ping_ok = (in_data == 8'h00); end    // not a fragment
            11'd23: ping_ok = (in_data == 8'h01);
            11'd30, 11'd31, 11'd32, 11'd33: ping_ok = (in_data == ip_byte(2'(count - 11'd30)));
            11'd34: ping_ok = (in_data == 8'h08);
            11'd35: ping_ok = (in_data == 8'h00);
            11'd38, 11'd39, 11'd40, 11'd41: arp_ok = (in_data == ip_byte(2'(count - 11'd38)));
            default: ;
        endcase
    end

    logic [15:0] checksum, new_checksum;
    logic        waiting;                     // an answer is due
    logic        is_ping_answer;              // to a ping; otherwise to an ARP question
    always_ff @(posedge clk) begin
        start         <= 1'b0;
        answered_ping <= 1'b0;
        if (rst) begin
            count    <= '0;
            dropping <= 1'b0;
            waiting  <= 1'b0;
            {for_me, broadcast, is_arp, is_ping} <= '1;
            too_long <= 1'b0;
        end else begin
            if (waiting) begin                                   // let the last bytes settle
                waiting       <= 1'b0;
                start         <= 1'b1;
                answered_ping <= is_ping_answer;
            end
            if (in_valid && in_last) begin
                count    <= '0;
                dropping <= 1'b0;
                {for_me, broadcast, is_arp, is_ping} <= '1;
                too_long <= 1'b0;
                if (in_data[0] && !dropping && !too_long && count >= 11'd64
                    && ((is_ping && for_me) || (is_arp && (for_me || broadcast)))) begin
                    waiting        <= 1'b1;
                    is_ping_answer <= is_ping;
                    length         <= count - 11'd4;             // the old checksum stays behind
                end
            end else if (in_valid) begin
                if (count == '0) dropping <= busy || waiting || start;
                if (count == 11'd2047) too_long <= 1'b1;
                else                   count <= count + 1'b1;
                if (count < 11'd6) begin
                    if (in_data != mac_byte(3'(count))) for_me    <= 1'b0;
                    if (in_data != 8'hFF)               broadcast <= 1'b0;
                end
                if (!arp_ok)  is_arp  <= 1'b0;
                if (!ping_ok) is_ping <= 1'b0;
            end
        end
    end

    wire writing = in_valid && !in_last && !((count == '0) ? (busy || waiting || start) : dropping);
    always_ff @(posedge clk) if (writing) begin
        frame[count] <= in_data;
        if (count == 11'd36) checksum[15:8] <= in_data;
        if (count == 11'd37) checksum[7:0]  <= in_data;
    end

    // The type changes from 8 to 0, so the sum of all 16-bit words falls by 0800. The
    // checksum is the opposite of that sum, so it grows by 0800. What overflows at the
    // top comes back in at the bottom.
    wire [16:0] grown = {1'b0, checksum} + 17'h0800;
    always_ff @(posedge clk) new_checksum <= grown[15:0] + 16'(grown[16]);

    // --- answer: where does byte number "index" come from? ---
    logic [10:0] from;
    logic        replace, replace_1;
    logic [7:0]  by, by_1, stored;
    always_comb begin
        from    = index;
        replace = 1'b0;
        by      = 8'h00;
        if (index < 11'd6)                          from = index + 11'd6;         // to whoever asked
        else if (index < 11'd12)                    begin replace = 1'b1; by = mac_byte(3'(index - 11'd6)); end
        else if (is_ping_answer) begin
            if (index >= 11'd26 && index < 11'd30)      from = index + 11'd4;
            else if (index >= 11'd30 && index < 11'd34) from = index - 11'd4;
            else if (index == 11'd34)               replace = 1'b1;               // type 0: an answer
            else if (index == 11'd36)               begin replace = 1'b1; by = new_checksum[15:8]; end
            else if (index == 11'd37)               begin replace = 1'b1; by = new_checksum[7:0]; end
        end else begin
            if (index == 11'd21)                    begin replace = 1'b1; by = 8'h02; end       // an answer
            else if (index >= 11'd22 && index < 11'd28) begin replace = 1'b1; by = mac_byte(3'(index - 11'd22)); end
            else if (index >= 11'd28 && index < 11'd32) begin replace = 1'b1; by = ip_byte(2'(index - 11'd28)); end
            else if (index >= 11'd32 && index < 11'd42) from = index - 11'd10;    // asked by, both addresses
        end
    end
    always_ff @(posedge clk) begin
        stored    <= frame[from];
        replace_1 <= replace;
        by_1      <= by;
        data      <= replace_1 ? by_1 : stored;
    end
endmodule
