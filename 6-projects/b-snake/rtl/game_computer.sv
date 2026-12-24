// The computer of project A, with a screen and buttons.
//
//   0x0000_0000   memory, 16 KB
//   0x1000_0000   LEDS      write
//   0x1000_0004   SERIAL    write: send a character;  read: 1 if it can take one
//   0x1000_0008   SWITCHES  read
//   0x1000_000C   CYCLES    read
//   0x1000_0010   BUTTONS   read   bit 0 up, 1 down, 2 left, 3 right
//   0x2000_0000   SCREEN    write  one colour (0 to 7) per block, 80 x 60 blocks
module game_computer #(
    parameter int    CLKS_PER_BIT = 868,
    parameter string PROGRAM      = "program.mem"
) (
    input  logic        clk,
    input  logic        btnC, btnU, btnD, btnL, btnR,
    input  logic [15:0] sw,
    output logic [15:0] led,
    output logic        RsTx,
    output logic [3:0]  vgaRed, vgaGreen, vgaBlue,
    output logic        Hsync, Vsync
);
    logic        rst, i_en, d_read, halted, serial_ready;
    logic [31:0] i_addr, i_data, d_addr, d_wdata, d_rdata, memory_data, device_data, cycles;
    logic [3:0]  d_wstrb, buttons;
    logic [15:0] switches;

    synchronizer               u_rst      (.clk, .async_in(btnC), .sync_out(rst));
    synchronizer #(.WIDTH(20)) u_inputs   (.clk, .async_in({btnR, btnL, btnD, btnU, sw}), .sync_out({buttons, switches}));

    rv32_pipeline u_cpu (
        .clk, .rst, .imem_addr(i_addr), .imem_en(i_en), .imem_data(i_data),
        .dmem_addr(d_addr), .dmem_wdata(d_wdata), .dmem_wstrb(d_wstrb), .dmem_read(d_read), .dmem_rdata(d_rdata),
        .halted, .trace_valid(), .trace_pc(), .trace_rd(), .trace_value()
    );

    wire  to_memory = (d_addr[31:28] == 4'h0);
    wire  to_device = (d_addr[31:28] == 4'h1);
    wire  to_screen = (d_addr[31:28] == 4'h2);
    wire  write     = (d_wstrb != 4'b0000);
    logic was_memory;

    program_memory #(.WORDS(4096), .FILE(PROGRAM)) u_memory (
        .clk, .i_en, .i_addr(i_addr[13:2]), .i_data,
        .d_en((d_read || write) && to_memory), .d_wstrb, .d_addr(d_addr[13:2]), .d_wdata, .d_rdata(memory_data)
    );

    always_ff @(posedge clk) begin
        was_memory <= to_memory;
        case (d_addr[4:2])
            3'd0:    device_data <= {16'd0, led};
            3'd1:    device_data <= {31'd0, serial_ready};
            3'd2:    device_data <= {16'd0, switches};
            3'd3:    device_data <= cycles;
            3'd4:    device_data <= {28'd0, buttons};
            default: device_data <= '0;
        endcase
    end
    assign d_rdata = was_memory ? memory_data : device_data;

    always_ff @(posedge clk) begin
        if (rst) begin
            led    <= '0;
            cycles <= '0;
        end else begin
            cycles <= cycles + 32'd1;
            if (to_device && write && d_addr[4:2] == 3'd0) led <= d_wdata[15:0];
        end
    end

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_serial (
        .clk, .rst, .data(d_wdata[7:0]), .valid(to_device && write && d_addr[4:2] == 3'd1),
        .ready(serial_ready), .line(RsTx)
    );

    // --- the screen ---
    logic        pixel_step, visible, h, v;
    logic [9:0]  x, y;
    logic [11:0] rgb;
    vga_timing    u_timing (.clk, .rst, .pixel_step, .x, .y, .visible, .hsync(h), .vsync(v), .frame_done());
    screen_memory u_screen (.clk, .write(to_screen && write), .write_addr(d_addr[14:2]), .write_colour(d_wdata[3:0]), .x, .y, .rgb);

    // A pixel lasts four cycles, and the colour is ready after two. Everything goes
    // out together in the last one.
    always_ff @(posedge clk) if (pixel_step) begin
        {vgaRed, vgaGreen, vgaBlue} <= visible ? rgb : 12'h000;
        Hsync <= h;
        Vsync <= v;
    end
endmodule
