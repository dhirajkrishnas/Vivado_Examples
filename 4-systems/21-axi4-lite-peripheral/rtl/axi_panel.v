// The board's LEDs, switches and one button as a peripheral with registers.
//
//   offset  name        access  meaning
//   0x00    ID          read    0x50414E4C, "PANL" in ASCII
//   0x04    LEDS        r/w     [15:0] one bit per LED
//   0x08    BRIGHTNESS  r/w     [7:0]  0 is off, 255 is brightest
//   0x0C    SWITCHES    read    [15:0]
//   0x10    PRESSES     read    how often the button was pressed; reading sets it to 0
//
// The names s_axi_*, aclk and aresetn are what Vivado looks for. Because of them it
// recognises the whole group as one AXI4-Lite port.
module axi_panel #(
    parameter STABLE_CYCLES = 1_000_000
) (
    input  wire        aclk,
    input  wire        aresetn,             // active low, as always in AXI
    input  wire [5:0]  s_axi_awaddr,
    input  wire [2:0]  s_axi_awprot,
    input  wire        s_axi_awvalid,
    output wire        s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output wire        s_axi_wready,
    output wire [1:0]  s_axi_bresp,
    output wire        s_axi_bvalid,
    input  wire        s_axi_bready,
    input  wire [5:0]  s_axi_araddr,
    input  wire [2:0]  s_axi_arprot,
    input  wire        s_axi_arvalid,
    output wire        s_axi_arready,
    output wire [31:0] s_axi_rdata,
    output wire [1:0]  s_axi_rresp,
    output wire        s_axi_rvalid,
    input  wire        s_axi_rready,

    input  wire [15:0] switches,
    input  wire        button,
    output reg  [15:0] leds
);
    localparam ID = 4'h0, LEDS = 4'h1, BRIGHTNESS = 4'h2, SWITCHES = 4'h3, PRESSES = 4'h4;

    wire rst = !aresetn;
    wire        wr_en, rd_en;
    wire [5:0]  wr_addr, rd_addr;
    wire [31:0] wr_data;
    wire [3:0]  wr_strb;
    reg  [31:0] rd_data;

    axi_lite_slave #(.ADDR_WIDTH(6)) u_bus (
        .clk(aclk), .rst(rst),
        .s_axi_awaddr(s_axi_awaddr), .s_axi_awvalid(s_axi_awvalid), .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(s_axi_wstrb), .s_axi_wvalid(s_axi_wvalid), .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp), .s_axi_bvalid(s_axi_bvalid), .s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr), .s_axi_arvalid(s_axi_arvalid), .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata), .s_axi_rresp(s_axi_rresp), .s_axi_rvalid(s_axi_rvalid), .s_axi_rready(s_axi_rready),
        .wr_en(wr_en), .wr_addr(wr_addr), .wr_data(wr_data), .wr_strb(wr_strb),
        .rd_en(rd_en), .rd_addr(rd_addr), .rd_data(rd_data)
    );

    wire [15:0] switches_sync;
    wire        pressed;
    synchronizer #(.WIDTH(16)) u_switches (.clk(aclk), .async_in(switches), .sync_out(switches_sync));
    debouncer #(.STABLE_CYCLES(STABLE_CYCLES)) u_button (
        .clk(aclk), .rst(rst), .button(button), .level(), .pressed(pressed));

    reg [15:0] led_bits;
    reg [7:0]  brightness;
    reg [15:0] presses;

    always @(posedge aclk) begin
        if (rst) begin
            led_bits   <= 16'h0000;
            brightness <= 8'hFF;
        end else if (wr_en) begin
            case (wr_addr[5:2])
                LEDS: begin
                    if (wr_strb[0]) led_bits[7:0]  <= wr_data[7:0];
                    if (wr_strb[1]) led_bits[15:8] <= wr_data[15:8];
                end
                BRIGHTNESS: if (wr_strb[0]) brightness <= wr_data[7:0];
                default: ;                                      // the others cannot be written
            endcase
        end
    end

    // A press in the very cycle in which the counter is read must not be lost.
    always @(posedge aclk) begin
        if (rst)                                     presses <= 16'd0;
        else if (rd_en && rd_addr[5:2] == PRESSES)   presses <= {15'd0, pressed};
        else if (pressed && presses != 16'hFFFF)     presses <= presses + 16'd1;
    end

    always @(*) begin
        case (rd_addr[5:2])
            ID:         rd_data = 32'h50414E4C;
            LEDS:       rd_data = {16'd0, led_bits};
            BRIGHTNESS: rd_data = {24'd0, brightness};
            SWITCHES:   rd_data = {16'd0, switches_sync};
            PRESSES:    rd_data = {16'd0, presses};
            default:    rd_data = 32'd0;
        endcase
    end

    // PWM, as in lesson 07. 255 steps, so that 255 means "always on".
    reg [7:0] step;
    always @(posedge aclk) begin
        if (rst) begin
            step <= 8'd0;
            leds <= 16'd0;
        end else begin
            step <= (step == 8'd254) ? 8'd0 : step + 8'd1;
            leds <= (step < brightness) ? led_bits : 16'd0;
        end
    end
endmodule
