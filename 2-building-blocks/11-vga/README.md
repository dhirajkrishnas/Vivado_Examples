# 11 · VGA

Draw on a monitor without a processor, a graphics card or even a picture. The colour of every
pixel is *calculated* at the moment the screen needs it, 25 million times a second.

![Rings drawn by the design](images/frame3.png)

*This picture was not drawn. It was read back from the simulated pins of the design.*

**Before this:** [10 · FIFO](../10-fifo-and-coverage)

## The idea

A VGA signal draws the screen from left to right and top to bottom. After each line it needs a dark
pause with a sync pulse, and after each picture a longer one:

| | Visible | Front porch | Sync | Back porch | Total |
|---|---:|---:|---:|---:|---:|
| Pixels per line | 640 | 16 | 96 | 48 | 800 |
| Lines per picture | 480 | 10 | 2 | 33 | 525 |

![One line](images/line.svg)

So the heart of the design is two counters, `x` and `y`. Everything else follows from them.

## The design

- [`vga_timing.v`](../../common/rtl/vga_timing.v) counts, and makes the sync pulses. A pixel lasts four clock
  cycles, so it uses a clock enable and there is still only one clock.
- [`vga_patterns.v`](rtl/vga_patterns.v) turns a position into a colour. The colour bars are just three bits of `x`: eight colours, 64 pixels
  each, and the first two again because the screen is 640 wide. The rings compare
  `x² + y²`, the squared distance from the centre.
- [`vga_board.v`](rtl/vga_board.v) sends colour and sync through registers *together*, so that they arrive together.

| `sw = 0` | `sw = 1` | `sw = 2` |
|---|---|---|
| ![bars](images/frame0.png) | ![chess](images/frame1.png) | ![gradient](images/frame2.png) |

## Simulate

Open [`vivado/11-vga.xpr`](vivado). [`vga_timing_tb`](tb/vga_timing_tb.v) measures the pulses in
nanoseconds. Then set `vga_board_tb` as top. [`vga_board_tb`](tb/vga_board_tb.v) is a pretend monitor: it finds the picture from the
sync pulses alone and saves it as `frame0.ppm` to `frame3.ppm` in
`vivado/11-vga.sim/sim_1/behav/xsim/`. GIMP and many image viewers open these files. This test covers
several full pictures, so give it a minute or two.

**Find the bug:** make `sim_bug` active. A monitor would probably still show a picture.

<details><summary>Answer</summary>

One line too many per picture: 526 instead of 525. Counters that start at 0 end at one less than
the total. Many monitors would forgive it and some would not, so measure it.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `vga_board` | 64 | 49 | 0 | 2 | +4.23 ns | 173 MHz | passed |
<!-- results:end -->

The squares go into DSP slices this time, because the numbers are larger than in lesson 07.

**A true story.** The first version of [`vga_patterns.v`](rtl/vga_patterns.v) did the subtraction, the square and the addition in one go. It passed every simulation, and then
missed 100 MHz by 1.1 ns in the build. Simulation knows nothing about speed. The cure was easy, because a pixel lasts four clock cycles: two rows of registers
split the calculation into steps, and the picture is exactly the same. [Lesson 14](../../3-vivado-in-depth/14-timing-closure) is all about this.

## Try it yourself

1. Draw a filled circle that follows the switches.
2. Make a square bounce off the edges of the screen.
3. Show the text of lesson 08 on the screen, with a font of 8 x 8 pixels per letter. The `font.mem` of lesson 08 cannot help, because it
   holds seven-segment patterns. Make a new one with eight lines of 8 bits per letter, for only the letters you need. Then `x` and `y` find the
   dot: `x[9:3]` says which letter, `y[2:0]` which line of it, and `x[2:0]` which bit.

For 1 and 2 you may want more switches or buttons. Their pins are in the [full pin list](../../common/constraints/basys3_all_pins.xdc).

**Next:** [12 · Constraints and I/O timing](../../3-vivado-in-depth/12-constraints-and-io-timing)
