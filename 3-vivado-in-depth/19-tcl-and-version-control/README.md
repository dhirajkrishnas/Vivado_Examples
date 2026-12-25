# 19 · Tcl and version control

Everything you clicked in this course is also a command. Look at the **Tcl Console** at the bottom of Vivado: each click leaves a line there. In this lesson
you use those commands to build without clicking, to let the computer search for you, and to answer the question that comes up in every laboratory:
*which version of the code is in this board?*

**Before this:** [18 · On-chip debug](../18-on-chip-debug)

## Tcl in one minute

```tcl
set period 10.0                                   ;# a variable
puts "Half is [expr {$period / 2}]"               ;# [ ] runs a command, $ gives a value
foreach p [get_ports led*] { puts $p }            ;# a loop over objects of the design
get_property SLACK [get_timing_paths]             ;# every object has properties
report_property [get_cells u_display]             ;# show them all
help place_design                                 ;# the manual
```

Open any implemented design and try these in the console. The `get_` commands are the same ones you use in constraint files.

## Two ways to work

| | Project mode | Non-project mode |
|---|---|---|
| Who keeps track of files and results | Vivado, in the `.xpr` | You, in a script |
| Good for | Exploring, learning, looking at things | Repeating the same build, on any computer |
| The commands | `launch_runs`, `wait_on_run` | `synth_design`, `place_design`, `route_design` |

[`tcl/build.tcl`](tcl/build.tcl) is a complete non-project build in about sixty lines, and a third of them are comments. Read it; you know every step by now. Then run it in the Tcl Console.
**Close your project first** (**File** → **Project** → **Close**): commands such as `read_verilog` would add files to it. Both scripts here stop if a project is open.

```tcl
cd <the tcl folder of this lesson>
source build.tcl
```

## The design

[`version_board.v`](rtl/version_board.v) shows the Git commit it was built from on the display. The script asks Git and passes the answer with `-generic`,
which sets a `parameter` from outside. It also lights an LED if the source files contain changes that you forgot to commit.

## Simulate

Open [`vivado/19-tcl-and-version-control.xpr`](vivado). The testbench reads the version back from the display, as a person would.

**Find the bug:** make `sim_bug` active. Which digits are wrong, and where did the others go?

<details><summary>Answer</summary>

The slice takes 12 bits in place of 16, so a digit is lost and a zero appears in front. Verilog fills the missing bits with zeros and does not complain.
</details>

## Build

**Generate Bitstream** in the project builds the design with the version set to zeros. Only the script puts the real one in.

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `version_board` | 10 | 32 | 0 | 0 | +6.17 ns | 261 MHz | passed |
<!-- results:end -->

## Let the computer search

[`tcl/find_limit.tcl`](tcl/find_limit.tcl) takes the pipelined design of lesson 14 and builds it for shorter and shorter clock periods until it fails:

<!-- limit:start -->
```text
   5.0 ns    200 MHz   slack  1.212 ns
   4.0 ns    250 MHz   slack  0.449 ns
   3.5 ns    286 MHz   slack  0.072 ns
   3.0 ns    333 MHz   slack -0.391 ns
```
<!-- limit:end -->

So the limit is somewhere between 286 and 333 MHz. Look at the first line: with 1.2 ns to spare at 5 ns, you might have guessed 264 MHz. When you ask for more, Vivado tries harder.

Each line is a complete build. By hand, that would be a lot of clicking, and easy to get wrong.

## Vivado and Git

Keep what people write. Leave out what Vivado can make again.

| Commit | Do not commit |
|---|---|
| `.v`, `.sv`, `.xdc`, `.tcl`, memory files | `.runs`, `.cache`, `.gen`, `.sim`, `.Xil`, logs, journals |
| `.xci` (the settings of an IP block) | What the IP block generated from them |
| `.bd` (a block design) | Its wrapper and output products |
| `.xpr`, *or* a script that makes it | Bitstreams. Put those in a release |

The [`.gitignore`](../../.gitignore) of this repository does it. The projects here are made by a script as well: [`projects.tcl`](../../scripts/projects.tcl) writes all the `.xpr` files,
so they always match the sources that were tested. For your own project, **File** → **Project** → **Write Tcl** writes such a script for you.

## Try it yourself

1. Change a comment in `version_board.v`, do not commit it, and run `build.tcl`. Which LED would light up?
2. Write a script that builds lesson 16 with every strategy that `list_property_value strategy [get_runs impl_1]` prints, and shows a table.
3. Make `build.tcl` stop if `report_methodology` finds a critical warning. [`checks.tcl`](../../scripts/checks.tcl) shows how.

**Next:** [20 · FIR filter](../../4-systems/20-fir-filter)
