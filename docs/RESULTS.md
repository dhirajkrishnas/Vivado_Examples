# Measured results

Vivado 2025.2 Standard, after routing. Made by `scripts/results.py` from the build reports.

*Setup slack* is the time left over on the slowest path; negative means too slow.
*Speed limit* is the clock at which that slack would reach zero. There is a dash if the slowest path is not one cycle of one clock.
Designs marked **failed** are the ones a lesson uses to show a mistake.

### [00-switches-to-leds](../1-foundations/00-switches-to-leds)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `switches_to_leds` | 0 | 0 | 0 | 0 | – | – | passed |

### [01-adders](../1-foundations/01-adders)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `adder_board` | 20 | 0 | 0 | 0 | – | – | passed |
| `ripple_adder_timed` | 85 | 98 | 0 | 0 | -0.55 ns | 180 MHz | **failed** |
| `plus_adder_timed` | 32 | 97 | 0 | 0 | +2.19 ns | 356 MHz | passed |

### [02-calculator-alu](../1-foundations/02-calculator-alu)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `calculator_board` | 77 | 0 | 0 | 0 | – | – | passed |

### [03-registers-and-clock-enables](../1-foundations/03-registers-and-clock-enables)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `chaser_board` | 20 | 48 | 0 | 0 | +6.49 ns | 285 MHz | passed |
| `chaser_divided_clock` | 17 | 39 | 0 | 0 | +6.59 ns | 293 MHz | **failed** |

### [04-buttons-and-debouncing](../1-foundations/04-buttons-and-debouncing)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `press_counter` | 36 | 69 | 0 | 0 | +4.84 ns | 194 MHz | passed |

### [05-stopwatch-display](../1-foundations/05-stopwatch-display)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `stopwatch` | 69 | 96 | 0 | 0 | +5.22 ns | 209 MHz | passed |

### [06-combination-lock](../1-foundations/06-combination-lock)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `lock_board` | 77 | 168 | 0 | 0 | +4.87 ns | 195 MHz | passed |

### [07-pwm-dimming](../2-building-blocks/07-pwm-dimming)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `light_wave` | 1268 | 351 | 0 | 0 | +1.16 ns | 113 MHz | passed |

### [08-memories](../2-building-blocks/08-memories)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `scrolling_message` | 56 | 112 | 0 | 0 | +6.13 ns | 258 MHz | passed |
| `ram_registers` | 2736 | 8192 | 0 | 0 | – | – | passed |
| `ram_lut` | 216 | 0 | 0 | 0 | – | – | passed |
| `ram_block` | 0 | 0 | 0.5 | 0 | – | – | passed |

### [09-uart](../2-building-blocks/09-uart)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `uart_echo` | 62 | 71 | 0 | 0 | +5.36 ns | 216 MHz | passed |

### [10-fifo-and-coverage](../2-building-blocks/10-fifo-and-coverage)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `fifo_16` | 23 | 10 | 0 | 0 | +1.64 ns | 298 MHz | passed |
| `fifo_1024` | 282 | 22 | 0 | 0 | +0.17 ns | 207 MHz | passed |

### [11-vga](../2-building-blocks/11-vga)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `vga_board` | 64 | 49 | 0 | 2 | +4.23 ns | 173 MHz | passed |

### [12-constraints-and-io-timing](../3-vivado-in-depth/12-constraints-and-io-timing)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `adc_board` | 20 | 47 | 0 | 0 | +6.42 ns | 279 MHz | passed |
| `adc_board_early` | 20 | 47 | 0 | 0 | -2.07 ns | – | **failed** |

### [13-clocking](../3-vivado-in-depth/13-clocking)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `screen_board` | 37 | 40 | 0 | 0 | +20.10 ns | 204 MHz | passed |

### [14-timing-closure](../3-vivado-in-depth/14-timing-closure)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `peak_chain` | 411 | 211 | 0 | 0 | -17.49 ns | 44 MHz | **failed** |
| `peak_tree` | 369 | 212 | 0 | 0 | -6.64 ns | 86 MHz | **failed** |
| `peak_pipelined` | 189 | 400 | 0 | 0 | +1.21 ns | 264 MHz | passed |

### [15-clock-domain-crossing](../3-vivado-in-depth/15-clock-domain-crossing)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `crossing_naive` | 6 | 16 | 0 | 0 | +4.65 ns | 426 MHz | **failed** |
| `crossing_fifo` | 29 | 55 | 0 | 0 | +3.61 ns | 295 MHz | passed |

### [16-strategies-and-floorplanning](../3-vivado-in-depth/16-strategies-and-floorplanning)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `chacha_block` | 1855 | 1430 | 0 | 0 | -3.55 ns | 87 MHz | **failed** |
| `small` | 1781 | 1427 | 0 | 0 | -4.22 ns | 82 MHz | **failed** |
| `fast` | 1851 | 1434 | 0 | 0 | -4.32 ns | 81 MHz | **failed** |
| `explore` | 1841 | 1444 | 0 | 0 | -3.46 ns | 87 MHz | **failed** |
| `corner` | 1855 | 1428 | 0 | 0 | -4.02 ns | 83 MHz | **failed** |

### [17-power-and-gate-level-simulation](../3-vivado-in-depth/17-power-and-gate-level-simulation)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks | Dynamic power |
|---|---:|---:|---:|---:|---:|---:|---|---:|
| `loudness_always` | 334 | 177 | 0 | 16 | +0.79 ns | 192 MHz | passed | 54 mW |
| `loudness_gated` | 334 | 177 | 0 | 16 | +0.30 ns | 175 MHz | passed | 9 mW |

### [18-on-chip-debug](../3-vivado-in-depth/18-on-chip-debug)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `capture_board` | 120 | 101 | 0.5 | 0 | +4.87 ns | 195 MHz | passed |
| `capture_board_ila` | 1305 | 2076 | 1 | 0 | +3.45 ns | 153 MHz | passed |

### [19-tcl-and-version-control](../3-vivado-in-depth/19-tcl-and-version-control)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `version_board` | 10 | 32 | 0 | 0 | +6.17 ns | 261 MHz | passed |

### [20-fir-filter](../4-systems/20-fir-filter)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `fir_direct` | 19 | 525 | 0 | 32 | -52.67 ns | 18 MHz | **failed** |
| `fir_systolic` | 21 | 52 | 0 | 32 | +0.28 ns | 331 MHz | passed |
| `fir_serial` | 60 | 68 | 0 | 1 | +0.01 ns | 304 MHz | passed |

### [21-axi4-lite-peripheral](../4-systems/21-axi4-lite-peripheral)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `axi_panel` | 64 | 163 | 0 | 0 | +5.71 ns | 233 MHz | passed |

### [22-axi4-stream](../4-systems/22-axi4-stream)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `stream_edges` | 106 | 195 | 1 | 0 | +0.34 ns | 215 MHz | passed |

### [23-microblaze-v](../4-systems/23-microblaze-v)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `soc_board` | 2013 | 1912 | 8 | 0 | +1.36 ns | 116 MHz | passed |

### [25-dynamic-function-exchange](../4-systems/25-dynamic-function-exchange)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `dfx_board` | 22 | 58 | 0 | 0 | +6.17 ns | 261 MHz | passed |

### [26-ddr3-memory](../5-memory-and-links/26-ddr3-memory)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `ddr_board` | 4509 | 4002 | 0 | 0 | +1.32 ns | – | passed |

### [27-ethernet](../5-memory-and-links/27-ethernet)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `ethernet_board` | 259 | 280 | 0.5 | 0 | +6.79 ns | 312 MHz | passed |

### [28-high-speed-transceivers](../5-memory-and-links/28-high-speed-transceivers)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `transceiver_board` | 584 | 1008 | 0 | 0 | +4.62 ns | 296 MHz | passed |
| `slow_link` | 66 | 62 | 0 | 0 | +1.47 ns | 283 MHz | passed |

### [29-pci-express](../5-memory-and-links/29-pci-express)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `pcie_board` | 468 | 900 | 8 | 0 | +0.44 ns | 281 MHz | passed |

### [30-zynq](../5-memory-and-links/30-zynq)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `zynq_board` | 2574 | 3559 | 3 | 0 | +1.00 ns | 111 MHz | passed |

### [a-riscv-processor](../6-projects/a-riscv-processor)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `computer` | 966 | 493 | 4 | 0 | +0.68 ns | 107 MHz | passed |
| `speed_single` | 1223 | 43 | 0 | 0 | -5.46 ns | 65 MHz | **failed** |
| `speed_pipeline` | 896 | 342 | 4 | 0 | +0.26 ns | 103 MHz | passed |

### [b-snake](../6-projects/b-snake)

| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `game_computer` | 1014 | 548 | 5 | 0 | +0.80 ns | 109 MHz | passed |
