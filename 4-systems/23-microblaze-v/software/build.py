"""Compiles main.c into program.elf. Vivado takes that file apart itself and fills the
processor's memory with it.

    python build.py [path to riscv64-unknown-elf-gcc]

Vivado's installer brings the compiler. Without an argument, this looks for it in
C:/AMDDesignTools, C:/Xilinx, /opt/Xilinx and /tools/Xilinx.
"""
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent


def find_compiler():
    for root in ("C:/AMDDesignTools", "C:/Xilinx", "/opt/Xilinx", "/tools/Xilinx"):
        for path in sorted(pathlib.Path(root).glob("20*/gnu/riscv/*/bin/riscv64-unknown-elf-gcc*"), reverse=True):
            if path.stem.endswith("elf-gcc"):
                return str(path)
    sys.exit("No compiler found. Give its path: python build.py <riscv64-unknown-elf-gcc>")


def main():
    gcc = sys.argv[1] if len(sys.argv) > 1 else find_compiler()
    out = HERE / "output"
    out.mkdir(exist_ok=True)
    elf = HERE / "program.elf"
    subprocess.run([gcc, "-march=rv32i", "-mabi=ilp32", "-O2", "-ffreestanding", "-nostdlib", "-nostartfiles", "-static",
                    "-Wall", "-Wextra", "-ffunction-sections", "-Wl,--gc-sections,--build-id=none,-n,--no-warn-rwx-segments",
                    "-T", HERE / "link.ld", HERE / "start.S", *sorted(HERE.glob("*.c")), "-lgcc", "-o", elf], check=True)
    tool = lambda name: gcc.replace("elf-gcc", "elf-" + name)
    listing = subprocess.run([tool("objdump"), "-d", elf], check=True, capture_output=True, text=True).stdout
    (out / "program.lst").write_text(listing)
    size = subprocess.run([tool("size"), elf], check=True, capture_output=True, text=True).stdout
    print(size + "output/program.lst shows the instructions.")


main()
