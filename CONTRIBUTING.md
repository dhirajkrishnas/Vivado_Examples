# Contributing

Thank you for helping. The most useful things you can do:

- **Try a lesson on a real board** and [tell us how it went](https://github.com/dhirajkrishnas/Vivado_Examples/issues/new/choose), also if it simply worked. Nothing here has been
  tested on a board yet.
- **Report a mistake**, or a sentence that you had to read three times.
- **Send a fix** as a pull request.

## Before you send a pull request

1. Run the tests of the lessons you changed: `scripts\run.cmd test 03` on Windows, `scripts/run.sh test 03` on Linux. Without Vivado, the Linux script uses
   [Icarus Verilog](https://steveicarus.github.io/iverilog/) and tells you what it skips.
2. If you changed a `lesson.tcl`, run `projects 03` in the same way. It writes the `.xpr` file.
3. Do not commit an `.xpr` file that changed only because you opened it, and no other files that Vivado made.
4. Do not type measured numbers into a page. They come from [`results.py`](scripts/results.py).

[Maintaining this repository](docs/maintaining.md) explains the scripts and how to add a lesson.

## Style

- Plain, simple English. Say what was tested and what was not.
- Only your own work, or work whose licence allows it. No files from AMD's installation, and no course material from a school.
- By sending a change you agree to share it under the [MIT licence](LICENSE).
