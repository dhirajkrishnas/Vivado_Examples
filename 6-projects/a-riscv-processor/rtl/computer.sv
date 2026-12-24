// A complete small computer: the pipelined processor, 16 KB of memory and a few
// devices. To the program, a device is just an address:
//
//   0x0000_0000   memory
//   0x1000_0000   LEDS      write  one bit per LED
//   0x1000_0004   SERIAL    write  send a character;  read: 1 if it can take one
//   0x1000_0008   SWITCHES  read
//   0x1000_000C   CYCLES    read   clock cycles since the start
module computer #(
    parameter int    CLKS_PER_BIT = 868,
    parameter string PROGRAM      = "program.mem"
) (
    input  logic        clk,
    input  logic        btnC,
    input  logic [15:0] sw,
    output logic [15:0] led,
    output logic        RsTx
);
    logic        rst, i_en, d_read, halted, serial_ready;
    logic [31:0] i_addr, i_data, d_addr, d_wdata, d_rdata, memory_data, device_data, cycles;
    logic [3:0]  d_wstrb;
    logic [15:0] switches;

    synchronizer               u_rst      (.clk, .async_in(btnC), .sync_out(rst));
    synchronizer #(.WIDTH(16)) u_switches (.clk, .async_in(sw), .sync_out(switches));

    rv32_pipeline u_cpu (
        .clk, .rst, .imem_addr(i_addr), .imem_en(i_en), .imem_data(i_data),
        .dmem_addr(d_addr), .dmem_wdata(d_wdata), .dmem_wstrb(d_wstrb), .dmem_read(d_read), .dmem_rdata(d_rdata),
        .halted, .trace_valid(), .trace_pc(), .trace_rd(), .trace_value()
    );

    // The highest address digit decides who is meant.
    wire  to_device = (d_addr[31:28] == 4'h1);
    wire  write     = (d_wstrb != 4'b0000);
    logic was_device;

    program_memory #(.WORDS(4096), .FILE(PROGRAM)) u_memory (
        .clk, .i_en, .i_addr(i_addr[13:2]), .i_data,
        .d_en((d_read || write) && !to_device), .d_wstrb, .d_addr(d_addr[13:2]), .d_wdata, .d_rdata(memory_data)
    );

    always_ff @(posedge clk) begin                 // answers come one cycle later, as from memory
        was_device <= to_device;
        case (d_addr[3:2])
            2'd1:    device_data <= {31'd0, serial_ready};
            2'd2:    device_data <= {16'd0, switches};
            2'd3:    device_data <= cycles;
            default: device_data <= {16'd0, led};
        endcase
    end
    assign d_rdata = was_device ? device_data : memory_data;

    always_ff @(posedge clk) begin
        if (rst) begin
            led    <= '0;
            cycles <= '0;
        end else begin
            cycles <= cycles + 32'd1;
            if (to_device && write && d_addr[3:2] == 2'd0) led <= d_wdata[15:0];
        end
    end

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_serial (
        .clk, .rst, .data(d_wdata[7:0]), .valid(to_device && write && d_addr[3:2] == 2'd1),
        .ready(serial_ready), .line(RsTx)
    );
endmodule
