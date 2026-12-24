"""Builds the official RISC-V instruction tests for this processor.

You only need this to update them; the result is already in the repository.

    git clone https://github.com/riscv-software-src/riscv-tests.git
    python build.py <path to riscv-tests> <path to riscv64-unknown-elf-gcc>

Vivado's installer brings a suitable compiler: <install folder>/gnu/riscv/nt/bin (lin on Linux).
"""
import pathlib
import struct
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
WORDS = 2048                        # memory for each test
SKIP = {"fence_i": "changes its own program, which needs the Zifencei extension",
        "ma_data": "reads from odd addresses, which the standard leaves to the machine"}


def main(checkout, gcc):
    checkout = pathlib.Path(checkout)
    names, lines = [], []
    for source in sorted((checkout / "isa" / "rv32ui").glob("*.S")):
        if source.stem in SKIP:
            continue
        with tempfile.TemporaryDirectory() as folder:
            elf, binary = pathlib.Path(folder, "t.elf"), pathlib.Path(folder, "t.bin")
            subprocess.run([gcc, "-march=rv32i", "-mabi=ilp32", "-nostdlib", "-nostartfiles", "-static", "-I", HERE,
                            "-I", checkout / "isa" / "macros" / "scalar", "-Wl,-Ttext=0,--build-id=none,-n,--no-warn-rwx-segments",
                            source, "-o", elf], check=True)
            subprocess.run([gcc.replace("gcc", "objcopy"), "-O", "binary", elf, binary], check=True)
            data = binary.read_bytes()
        data += b"\0" * (-len(data) % 4)
        words = struct.unpack(f"<{len(data) // 4}I", data)
        assert len(words) <= WORDS, f"{source.stem} needs {len(words)} words"
        lines.append(f"// {source.stem}\n@{len(names) * WORDS:x}")
        lines += [" ".join(f"{w:08x}" for w in words[i:i + 8]) for i in range(0, len(words), 8)]
        names.append(source.stem)
    note = "Built by build.py from https://github.com/riscv-software-src/riscv-tests (see LICENSE.riscv-tests)"
    (HERE / "riscv_tests.mem").write_text(f"// {note}\n" + "\n".join(lines) + "\n", newline="\n")
    (HERE.parent / "tb" / "riscv_tests.svh").write_text(
        f"// {note}\nlocalparam int TEST_WORDS = {WORDS};\nlocalparam int TESTS = {len(names)};\n"
        "function automatic string test_name(input int n);\n    case (n)\n"
        + "".join(f'        {i}: return "{n}";\n' for i, n in enumerate(names))
        + '        default: return "?";\n    endcase\nendfunction\n', newline="\n")
    print(f"{len(names)} tests, {(HERE / 'riscv_tests.mem').stat().st_size} bytes")


if __name__ == "__main__":
    main(*sys.argv[1:])
