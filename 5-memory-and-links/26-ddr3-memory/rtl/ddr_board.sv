// The Arty A7-100T with its 256 MB of DDR3 memory. "ddr3" is the controller, made by
// the Memory Interface Generator. Its 81.25 MHz clock drives everything else.
//
//   led[0] memory calibrated   led[1] test running   led[2] passed   led[3] failed
module ddr_board #(
    parameter int BURSTS_LOG2 = 24
) (
    input  logic        clk,                  // 100 MHz
    input  logic        ck_rst,               // the red reset button, 0 while pressed
    output logic [3:0]  led,
    output logic        uart_tx_pin,

    inout  wire  [15:0] ddr3_dq,
    inout  wire  [1:0]  ddr3_dqs_p, ddr3_dqs_n,
    output logic [13:0] ddr3_addr,
    output logic [2:0]  ddr3_ba,
    output logic        ddr3_ras_n, ddr3_cas_n, ddr3_we_n, ddr3_reset_n,
    output logic [0:0]  ddr3_ck_p, ddr3_ck_n, ddr3_cke, ddr3_cs_n, ddr3_odt,
    output logic [1:0]  ddr3_dm
);
    // --- clocks: 100 MHz for the controller, and 200 MHz to measure its input delays with ---
    logic clk_pin, clk_100, clk_200, vco_feedback, feedback, out_200, locked;
    IBUF u_pin (.I(clk), .O(clk_pin));
    BUFG u_100 (.I(clk_pin), .O(clk_100));
    MMCME2_BASE #(.CLKIN1_PERIOD(10.0), .CLKFBOUT_MULT_F(10.0), .CLKOUT0_DIVIDE_F(5.0)) u_mmcm (
        .CLKIN1(clk_100), .CLKFBIN(feedback), .CLKFBOUT(vco_feedback), .CLKOUT0(out_200),
        .LOCKED(locked), .RST(1'b0), .PWRDWN(1'b0),
        .CLKFBOUTB(), .CLKOUT0B(), .CLKOUT1(), .CLKOUT1B(), .CLKOUT2(), .CLKOUT2B(),
        .CLKOUT3(), .CLKOUT3B(), .CLKOUT4(), .CLKOUT5(), .CLKOUT6()
    );
    BUFG u_feedback (.I(vco_feedback), .O(feedback));
    BUFG u_200      (.I(out_200), .O(clk_200));

    // --- the controller ---
    logic         ui_clk, ui_rst, calibrated;
    logic [27:0]  app_addr;
    logic [2:0]   app_cmd;
    logic         app_en, app_rdy, app_wdf_wren, app_wdf_rdy, app_rd_data_valid;
    logic [127:0] app_wdf_data, app_rd_data;

    ddr3 u_ddr3 (
        .sys_clk_i(clk_100), .clk_ref_i(clk_200), .sys_rst(ck_rst && locked),

        .ui_clk, .ui_clk_sync_rst(ui_rst), .init_calib_complete(calibrated),
        .app_addr, .app_cmd, .app_en, .app_rdy,
        .app_wdf_data, .app_wdf_wren, .app_wdf_end(app_wdf_wren), .app_wdf_mask(16'h0000), .app_wdf_rdy,
        .app_rd_data, .app_rd_data_valid, .app_rd_data_end(),
        .app_sr_req(1'b0), .app_ref_req(1'b0), .app_zq_req(1'b0), .app_sr_active(), .app_ref_ack(), .app_zq_ack(),
        .device_temp(),

        .ddr3_dq, .ddr3_dqs_p, .ddr3_dqs_n, .ddr3_addr, .ddr3_ba, .ddr3_ras_n, .ddr3_cas_n, .ddr3_we_n,
        .ddr3_reset_n, .ddr3_ck_p, .ddr3_ck_n, .ddr3_cke, .ddr3_cs_n, .ddr3_odt, .ddr3_dm
    );

    logic        done;
    logic [31:0] write_cycles, read_cycles, jump_cycles, errors;
    logic [31:0] numbers [4];
    assign numbers = '{write_cycles, read_cycles, jump_cycles, errors};

    ddr_tester #(.BURSTS_LOG2(BURSTS_LOG2)) u_tester (.clk(ui_clk), .rst(ui_rst), .start(calibrated), .*);
    report_sender u_report (.clk(ui_clk), .rst(ui_rst), .go(done), .numbers, .line(uart_tx_pin));

    always_ff @(posedge ui_clk) led <= {errors != '0, done && errors == '0, calibrated && !done, calibrated};
endmodule
