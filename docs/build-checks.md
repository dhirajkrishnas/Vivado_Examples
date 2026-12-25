# The build checks

Vivado can finish a build, make a bitstream, and still give you a design that does not work. So each project in this course
runs a few extra checks after routing. The result is in the log of the implementation run and in `checks.txt` in its folder.

The checks are a short Tcl script, [`checks.tcl`](../scripts/checks.tcl), and you can use it in your own projects.

| Check | What went wrong | Where you meet it |
|---|---|---|
| **EMPTY** | Nothing in your design reaches an output pin, so Vivado removed all of it. A processor without outputs is a classic. | |
| **TIMING** | Setup or hold slack is negative: some signal does not arrive in time. Or *pulse width* slack is negative: the clock itself is too fast for a memory, a DSP block or a clock buffer. | [Lesson 14](../3-vivado-in-depth/14-timing-closure) |
| **LATCH** | An output has no value on some path through an `always` block. | [Lesson 02](../1-foundations/02-calculator-alu) |
| **METHODOLOGY** | Vivado's own methodology report has a critical warning. The most common is `TIMING-17`: registers whose clock Vivado does not know, so nothing checks their timing. | [Lesson 03](../1-foundations/03-registers-and-clock-enables) |
| **DRC** | A design rule is broken, such as a pin without a location. | |
| **CDC** | A signal goes from one clock to another without protection. | [Lesson 15](../3-vivado-in-depth/15-clock-domain-crossing) |

If you build with the [scripts](maintaining.md) in place of the Vivado window, there are two more:

| Check | What went wrong |
|---|---|
| **LOG** | Vivado wrote a critical warning somewhere in its log, during any step. |
| **GATE** | The finished netlist, simulated with its real delays, fails its test. Only [lesson 17](../3-vivado-in-depth/17-power-and-gate-level-simulation) does this. |

## A warning can be fine

Sometimes a warning is understood and harmless. Then `lesson.tcl` lists it under `allow`, *with the reason*. A warning without
a reason is just one that nobody has read.
