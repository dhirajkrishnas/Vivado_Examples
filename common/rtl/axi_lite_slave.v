// The bus side of an AXI4-Lite peripheral. It handles the five AXI channels and
// turns them into two simple requests:
//
//   write:  wr_en for one cycle, with wr_addr, wr_data and wr_strb
//   read:   rd_addr; put the answer on rd_data in the same cycle
//
// rd_en pulses when a read is really taken, for registers that change when read.
module axi_lite_slave #(
    parameter ADDR_WIDTH = 6
) (
    input  wire                  clk,
    input  wire                  rst,

    // write address, write data, write response
    input  wire [ADDR_WIDTH-1:0] s_axi_awaddr,
    input  wire                  s_axi_awvalid,
    output wire                  s_axi_awready,
    input  wire [31:0]           s_axi_wdata,
    input  wire [3:0]            s_axi_wstrb,
    input  wire                  s_axi_wvalid,
    output wire                  s_axi_wready,
    output wire [1:0]            s_axi_bresp,
    output reg                   s_axi_bvalid,
    input  wire                  s_axi_bready,

    // read address, read data
    input  wire [ADDR_WIDTH-1:0] s_axi_araddr,
    input  wire                  s_axi_arvalid,
    output wire                  s_axi_arready,
    output reg  [31:0]           s_axi_rdata,
    output wire [1:0]            s_axi_rresp,
    output reg                   s_axi_rvalid,
    input  wire                  s_axi_rready,

    // the simple side
    output wire                  wr_en,
    output wire [ADDR_WIDTH-1:0] wr_addr,
    output wire [31:0]           wr_data,
    output wire [3:0]            wr_strb,      // which of the four bytes to write
    output wire                  rd_en,
    output wire [ADDR_WIDTH-1:0] rd_addr,
    input  wire [31:0]           rd_data
);
    // Address and data travel separately, and either may come first. Keep each one
    // until its partner is there and the previous answer has been collected.
    reg                  have_addr, have_data;
    reg [ADDR_WIDTH-1:0] addr;
    reg [31:0]           data;
    reg [3:0]            strb;

    assign s_axi_awready = !have_addr;
    assign s_axi_wready  = !have_data;
    assign s_axi_bresp   = 2'b00;                              // "okay"
    assign wr_en   = have_addr && have_data && (!s_axi_bvalid || s_axi_bready);
    assign wr_addr = addr;
    assign wr_data = data;
    assign wr_strb = strb;

    always @(posedge clk) begin
        if (s_axi_awvalid && s_axi_awready) addr <= s_axi_awaddr;
        if (s_axi_wvalid && s_axi_wready)   {data, strb} <= {s_axi_wdata, s_axi_wstrb};

        if (rst) begin
            have_addr    <= 1'b0;
            have_data    <= 1'b0;
            s_axi_bvalid <= 1'b0;
        end else begin
            have_addr <= (s_axi_awvalid && s_axi_awready) || (have_addr && !wr_en);
            have_data <= (s_axi_wvalid  && s_axi_wready)  || (have_data && !wr_en);
            if (wr_en)             s_axi_bvalid <= 1'b1;
            else if (s_axi_bready) s_axi_bvalid <= 1'b0;
        end
    end

    // Reading: take a new address when no answer is waiting. "|| s_axi_rready" would be
    // faster, but AXI allows no path from an input straight to an output of a port.
    assign s_axi_arready = !s_axi_rvalid;
    assign s_axi_rresp   = 2'b00;
    assign rd_en   = s_axi_arvalid && s_axi_arready;
    assign rd_addr = s_axi_araddr;

    always @(posedge clk) begin
        if (rd_en) s_axi_rdata <= rd_data;
        if (rst)               s_axi_rvalid <= 1'b0;
        else if (rd_en)        s_axi_rvalid <= 1'b1;
        else if (s_axi_rready) s_axi_rvalid <= 1'b0;
    end
endmodule
