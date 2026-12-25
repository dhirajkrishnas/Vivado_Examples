# 12 · Constraints and I/O timing

Read a sensor chip that sits outside the FPGA, as fast as it allows. The logic is easy. The hard part is time:
signals need nanoseconds to leave the chip, cross the board and come back. You will tell Vivado about the world
outside, and it will find a bug that an ordinary simulation can miss.

**Before this:** [11 · VGA](../../2-building-blocks/11-vga)

## The idea

Vivado knows every delay *inside* the chip. It knows nothing about the outside until you write it down.
Our imaginary converter (ADC) has this data sheet, much like a real one. It talks over **SPI**, the most common link to small chips:
a clock (`sclk`), a wire that selects the chip (`cs_n`) and a data wire.

| | min | max |
|---|---:|---:|
| New data after `sclk` falls | 3 ns | 12 ns |
| `cs_n` steady before `sclk` falls | 10 ns | |
| `cs_n` steady after `sclk` falls | 5 ns | |

`sclk` runs at 25 MHz, so half a period is 20 ns. The converter answers within 12 ns. So we can look at the
data at the next rising edge, 20 ns later. Right? Follow one bit around:

```text
FPGA: sclk falls ──> output pin ──> board ──> ADC answers ──> board ──> input pin ──> register
                       ~7 ns        1 ns        12 ns         1 ns       ~2 ns      = 23 ns
```

It comes 3 ns too late. The fix is not a faster chip. It is to look one half period later, when the data is surely there:

![Reading one sample](images/read.svg)

## The design

| File | What it does |
|---|---|
| [`adc_reader.v`](rtl/adc_reader.v) | Makes `sclk` and `cs_n`, collects the bits. `SAMPLE_LATE` chooses the moment |
| [`adc_board.v`](rtl/adc_board.v) | Takes 1000 readings a second and shows them on the LEDs |
| [`adc_board_early.v`](rtl/adc_board_early.v) | The version that looks too soon |

## Simulate

Open [`vivado/12-constraints-and-io-timing.xpr`](vivado). The testbench contains a [model of the ADC](tb/adc_model.v) with the delays of its data sheet.
While the ADC changes its output, the model drives `x`: *nobody knows*.

**Find the bug:** make `sim_bug` active. Every sample is `x`. Now set `PIN_OUT` and `PIN_IN` in the
[testbench](tb/adc_reader_tb.v) to 0 and run again.

<details><summary>Answer</summary>

The buggy file looks at the rising edge. With the pin delays set to 0 it *passes*, because then the data arrives
after 14 ns. A simulation is only as good as the delays you put into it, and most testbenches put in none.
</details>

## The constraints

Read [`adc_timing.xdc`](constraints/adc_timing.xdc) from top to bottom. It has four ideas in it:

1. **`create_generated_clock`** says that the pin `adc_sclk` is a clock, made by dividing `clk` by four. Vivado now includes the time `sclk` needs to reach its pin.
2. **`set_input_delay`** says when the data arrives at our pin, counted from `sclk`: the board, plus the ADC, plus the board.
   The *max* is for setup and the *min* is for hold.
3. **`set_output_delay`** says what the ADC needs from us.
4. **`set_multicycle_path`** says *which* clock edge catches the data. Vivado assumes the very next one. Moving the setup check
   moves the hold check too, so a setup exception nearly always needs a hold exception that moves it back, usually one smaller.
   When data goes from a slow clock to a fast one, the hold line also needs **`-end`**. Without it Vivado counts in periods of the slow
   clock, the hold check always passes, and nobody notices.

There is a fifth in [`basys3.xdc`](constraints/basys3.xdc): **`set_false_path`** says "do not check this". It is right for a button
that goes through a synchroniser, and wrong as a way to make a red number go away.

**Order matters.** Vivado reads constraints from top to bottom, one file after the other. A clock must exist before a line that uses it,
so `basys3.xdc`, which makes `clk`, comes before `adc_timing.xdc`. Write clocks first, then input and output delays, then exceptions.
For the exceptions it is not the order that decides. If two of them cover the same path, this one wins, strongest first: `set_clock_groups`,
`set_false_path`, `set_max_delay` and `set_min_delay`, `set_multicycle_path`. So one broad false path can silently switch off a careful `set_max_delay`.

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `adc_board` | 20 | 47 | 0 | 0 | +6.42 ns | 279 MHz | passed |
| `adc_board_early` | 20 | 47 | 0 | 0 | -2.07 ns | – | **failed** |
<!-- results:end -->

`impl_1` passes. `impl_adc_board_early` fails, and no simulation was needed to find out: with
honest constraints, Vivado did the sum above by itself, for the slowest chip at the worst temperature. Its answer is a little better
than ours, because we rounded the delays of the pins up.

Open its implemented design, choose **Report Timing Summary**, and double-click the worst path from `adc_sclk` to `clk`. You can find each
step of the journey, including your own 14 ns as *input delay*.

## Try it yourself

1. Delete the two `set_input_delay` lines in `adc_timing_early.xdc` and build again. The timing passes, because nothing checks that path any more.
   Where does Vivado admit it? Open **Report Timing Summary** → *Check Timing* → *no_input_delay*.
2. The ADC is replaced by a slower one that needs 20 ns. Does the late version still work? Work it out first, then change the constraint.
3. Constrain `adc_cs_n` without the multicycle lines, and explain the number you get.

**Next:** [13 · Clocking](../13-clocking)
