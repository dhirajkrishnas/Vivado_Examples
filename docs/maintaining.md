# Maintaining this repository

Learners do not need this page.

The `.xpr` projects are generated. Each lesson has a `lesson.tcl` that lists its files, and one script turns all of them into projects.
The same list drives the tests and builds, so the projects cannot drift away from what is tested.

Use `scripts\run.cmd` on Windows and `scripts/run.sh` on Linux. Both find Vivado themselves: first a `vivado` that is on your `PATH`, then version 2025.2,
then the newest other version, which they mention. To choose it yourself, set `VIVADO_DIR`. The Python scripts need Python 3.10 or later.

| Command | What it does |
|---|---|
| `run test` | Every testbench, and every planted bug, which must be caught. An unknown lesson number is an error, and so is a run in which nothing was tested |
| `run test 03 09` | The same for some lessons |
| `run build-all` | Builds every design in one Vivado session and applies the [checks](build-checks.md) |
| `run projects` | Regenerates the `.xpr` files. Do this after changing a `lesson.tcl` |
| `run lint` | Lints the RTL with Verilator. It skips designs with AMD's blocks inside, and names them |
| `run 03 vcd led_chaser_tb` | Saves a waveform, which `python scripts/wave.py <lesson folder>` turns into the picture on the page |
| `python scripts/results.py` | Copies the measured numbers into the pages and into [RESULTS.md](RESULTS.md). Designs without a new build keep their old numbers, and the script names them |
| `python scripts/ppm2png.py in.ppm out.png` | Turns a picture that a testbench saved into a PNG file |

`JOBS=4` runs more simulations at once. `SIM=icarus` uses Icarus Verilog in place of XSim; the GitHub checks do that. They do **not** run Vivado, so they do
not build anything, and they skip the tests that only Vivado can run: all of lessons 23 and 30 and project C, and one testbench each in lessons 10 and 13 and
project B. Run `run test` with Vivado before you trust a change there.

## Lessons with blocks from AMD

Lessons 23, 26, 28, 29 and 30 contain a block design or IP. A Tcl script, named by `system` in `lesson.tcl`, creates it once. After that the `.bd` or `.xci` file is a
source like any other and is kept in Git. To make it again after a change to the script, delete that file and run `run projects NN`.

Everything else that Vivado writes next to it is generated. Git ignores it, and `run projects` and `run NN build` delete it, so every build starts from what is in Git.
AMD's own files must not be committed: their licence does not allow it.

Lesson 24 has no `lesson.tcl`, because it needs Vitis. Its page lists the commands.

## Adding a lesson

1. Copy the folder of a similar lesson and give it the next number.
2. Edit `lesson.tcl`. The top of [`run.tcl`](../scripts/run.tcl) explains every setting.
3. Write the design, a testbench that works out the answers in a different way, and a file in `bug/` that breaks the design.
4. Run `run test NN`, `run projects NN` and `run build-all NN`, then `python scripts/results.py`.
5. Add the lesson to the tables in [README.md](../README.md) and [ROADMAP.md](ROADMAP.md).
