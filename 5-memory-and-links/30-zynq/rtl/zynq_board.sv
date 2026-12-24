// The whole chip. "system" is the block design: the processor and the DMA. The filter is ours.
module zynq_board (
    // These belong to the processor. They have fixed places on the chip.
    inout  wire [14:0] DDR_addr,
    inout  wire [2:0]  DDR_ba,
    inout  wire        DDR_cas_n, DDR_ck_n, DDR_ck_p, DDR_cke, DDR_cs_n, DDR_odt, DDR_ras_n, DDR_reset_n, DDR_we_n,
    inout  wire [3:0]  DDR_dm, DDR_dqs_n, DDR_dqs_p,
    inout  wire [31:0] DDR_dq,
    inout  wire        FIXED_IO_ddr_vrn, FIXED_IO_ddr_vrp, FIXED_IO_ps_clk, FIXED_IO_ps_porb, FIXED_IO_ps_srstb,
    inout  wire [53:0] FIXED_IO_mio,
    // And these to the FPGA side.
    output logic [3:0] led                     // counts the pictures
);
    logic       clk, resetn;                   // 100 MHz, made by the processor side
    logic [7:0] to_data, from_data;
    logic       to_valid, to_ready, to_last, from_valid, from_ready, from_last;

    system u_system (
        .DDR_addr, .DDR_ba, .DDR_cas_n, .DDR_ck_n, .DDR_ck_p, .DDR_cke, .DDR_cs_n, .DDR_dm, .DDR_dq, .DDR_dqs_n,
        .DDR_dqs_p, .DDR_odt, .DDR_ras_n, .DDR_reset_n, .DDR_we_n,
        .FIXED_IO_ddr_vrn, .FIXED_IO_ddr_vrp, .FIXED_IO_mio, .FIXED_IO_ps_clk, .FIXED_IO_ps_porb, .FIXED_IO_ps_srstb,
        .clk, .resetn,
        .to_filter_tdata(to_data), .to_filter_tkeep(), .to_filter_tlast(to_last),
        .to_filter_tvalid(to_valid), .to_filter_tready(to_ready),
        .from_filter_tdata(from_data), .from_filter_tkeep(1'b1), .from_filter_tlast(from_last),
        .from_filter_tvalid(from_valid), .from_filter_tready(from_ready)
    );

    picture_filter u_filter (
        .clk, .rst(!resetn),
        .in_data(to_data), .in_valid(to_valid), .in_last(to_last), .in_ready(to_ready),
        .out_data(from_data), .out_valid(from_valid), .out_last(from_last), .out_ready(from_ready),
        .pictures(led)
    );
endmodule
