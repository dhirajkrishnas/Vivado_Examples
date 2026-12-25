# 15 · Clock-domain crossing

Two clocks from two crystals never stay in step. Passing data between them causes the nastiest bugs in digital design: rare, random and invisible in
simulation. You will build the standard solutions, make simulation show the problem after all, and let Vivado search for
crossings you missed.

**Before this:** [14 · Timing closure](../14-timing-closure)

## The idea

[Lesson 04](../../1-foundations/04-buttons-and-debouncing) solved it for one bit: two registers in a row. For several bits, that is not enough.
Each bit may arrive one cycle earlier or later than its neighbours. When a counter goes from 7 to 8, the other side can see anything:

```text
binary   0111 -> 1000     four bits change:  any number from 0 to 15 may be seen
Gray     0100 -> 1100     one bit changes:   7 or 8, nothing else
```

| What has to cross | What to use |
|---|---|
| One slow signal | `synchronizer` |
| A short pulse | Turn it into a change of level: [`pulse_crossing.v`](rtl/pulse_crossing.v) |
| A counter that goes one step at a time | Gray code |
| A stream of data | [`async_fifo.sv`](../../common/rtl/async_fifo.sv), which uses Gray code inside |

## The FIFO

It works like the one in [lesson 10](../../2-building-blocks/10-fifo-and-coverage), but the write side and the read side have their own clocks. The data
itself never needs a synchroniser. It waits in the memory, and only the *pointers* cross. By the time the reader learns about a word, the word has long been written.

News arrives two or three cycles late. That is safe: the writer may think the FIFO is still full when it is not, but never the other way round.

![Crossing](images/crossing.svg)

## Making simulation honest

Registers in a simulator are never metastable, so a broken crossing looks perfect. [`pointer_sync.sv`](../../common/rtl/pointer_sync.sv) therefore rolls dice: if a bit
changes just before the clock edge, simulation picks the old or the new value at random, as a real chip would.

Open [`vivado/15-clock-domain-crossing.xpr`](vivado). The test uses six pairs of clocks, one of them almost equal, so that the edges slowly drift past each other.

**Find the bug:** make `sim_bug` active. The data is all correct, and yet the test fails. Why does that matter?

<details><summary>Answer</summary>

The pointers cross in plain binary. `rd_count` then sometimes promises words that do not exist. The FIFO itself only asks "is it empty?" and gets away with it. The first
design that reads a whole block because `rd_count` says so will read rubbish, perhaps once an hour.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `crossing_naive` | 6 | 16 | 0 | 0 | +4.65 ns | 426 MHz | **failed** |
| `crossing_fifo` | 29 | 55 | 0 | 0 | +3.61 ns | 295 MHz | passed |
<!-- results:end -->

[`crossing_naive.v`](rtl/crossing_naive.v) reads a counter directly with the other clock. Its timing is fine and it simulates without a mistake, but the
checks fail. Open its implemented design and choose **Reports** → **Timing** → **Report CDC**. Vivado compares every crossing with the patterns it knows, and
marks this one *Critical*.

In [`two_clocks.xdc`](constraints/two_clocks.xdc), `set_max_delay -datapath_only` tells Vivado that the clocks have nothing to do with each other, but that the pointer bits
must still arrive within one period of each other. Many designs use `set_clock_groups -asynchronous` instead. It is shorter, but then
nothing limits how far apart the bits arrive.

### Reading the reports

`crossing_fifo` passes, but its CDC report is not empty. Always find out why a warning is harmless before you ignore it:

- **CDC-6**, twice: several bits go through synchronisers side by side. These are the two pointers. Vivado cannot know that they count in Gray code, where only
  one bit changes at a time, so it asks you to check.
- **CDC-26**, eight times, once per data bit: the memory could be written and read at the same address at the same moment. That can only happen while the FIFO is empty.
  Then `out_valid` is 0, so nobody uses the value. A word is announced only after its pointer has crossed, and by then it has been written.

**Reports** → **Timing** → **Report Clock Interaction** gives the overview: a table with every clock against every other. Look at it first in any design with more than one clock.
Here both directions should say *Max Delay Datapath Only*. *Timed (unsafe)* means that Vivado checks a crossing as if the clocks were in step, though it has no reason
to believe it. Then a constraint is missing.

## Try it yourself

1. Remove `ASYNC_REG` from `pointer_sync.sv`. What does Report CDC say now?
2. Remove the `set_max_delay` lines. Which slack do you get, and why is it so bad? What does Report Clock Interaction say now?
3. Vivado comes with tested crossings, the **XPM** macros. Replace `async_fifo` with `xpm_fifo_async` (*Language Templates*) and compare the size.

**Next:** [16 · Strategies and floorplanning](../16-strategies-and-floorplanning)
