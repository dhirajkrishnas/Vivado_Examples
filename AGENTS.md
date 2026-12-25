# Vivado Examples: agent instructions

A course for Vivado 2025.2 Standard, from beginner to complete systems. Main board: Basys 3 (`xc7a35tcpg236-1`, Artix-7). `docs/ROADMAP.md` has the curriculum and what is finished.

## Layout
- `1-foundations/` to `6-projects/`: one folder per lesson, with `lesson.tcl`, `rtl/`, `tb/`, `bug/` (a planted bug that the tests must catch), `constraints/`, `images/`, `README.md` and a generated `vivado/*.xpr`. Lesson 24 (Vitis HLS) is different: it has no `lesson.tcl`, no planted bug and no project.
- `common/`: shared modules and the full Basys 3 pin list. In `lesson.tcl`, `@x.v` means `common/rtl/x.v`.
- `scripts/`: maintainer tools. Learners work in the Vivado GUI and do not need them. See `docs/maintaining.md`.

## Build and test
`scripts\run.cmd` on Windows, `scripts/run.sh` on Linux:

    scripts\run.cmd test 03 09        simulate, and check that the planted bug is caught
    scripts\run.cmd 03 build          synthesise, place, route, check, write a bitstream
    scripts\run.cmd build-all 03 09   everything that these lessons build
    scripts\run.cmd projects 03       regenerate the .xpr after a change to lesson.tcl
    python scripts/results.py         copy the measured numbers into the pages

- The script unsets `NoDefaultCurrentDirectoryInExePath`. Claude Code sets that variable, and it makes Vivado fail with `Spawn failed: The system cannot find the file specified`. Unset it yourself if you start Vivado another way.
- A testbench passes only if it prints `PASS: <name>` and no error. Report the real output, and what was skipped: without Vivado, some tests cannot run.
- After an RTL or testbench change, rerun that lesson's tests. For board designs, also report timing (WNS) and any critical warnings.
- Never type size or speed numbers into a page by hand. They come from the reports.

## Vivado MCP
- Use the `vivado-mcp-server` tools for interactive Tcl and inspection, and `scripts/` for full flows.
- Stop sessions you start with `vivado_stop`.
- Look up unfamiliar messages with `amd-doc-search`.

## Rules
- This PC has 8 GB RAM: one Vivado run at a time, and never alongside a Blender render.
- Verilog-2001 in Levels 1 and 2 (`.v`) except lesson 10, SystemVerilog where a lesson needs it (`.sv`). Source paths in `.xpr` files stay relative.
- `Lab/` is private and ignored by Git. Never track, commit, publish or edit it, and never copy from it.
- Vivado rewrites the `.xpr` (absolute path, launch counters) on every run. If you did not mean to change the project, run `git restore <file>.xpr` afterwards.
- Do not commit generated Vivado files. Commit or push only when asked.
- Pages use plain, simple English. Say what was tested and what was not. Nothing has run on a real board yet.
