"""Compiles main.c into program.mem, which Vivado puts into the processor's memory.

    python build.py [path to riscv64-unknown-elf-gcc]

Vivado's installer brings the compiler. Without an argument, this looks for it in
C:/AMDDesignTools, C:/Xilinx, /opt/Xilinx and /tools/Xilinx.

Project B uses this script too, with the start.S, link.ld and library.c next to it.
"""
import pathlib
import struct
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent


def find_compiler():
    for root in ("C:/AMDDesignTools", "C:/Xilinx", "/opt/Xilinx", "/tools/Xilinx"):
        for path in sorted(pathlib.Path(root).glob("20*/gnu/riscv/*/bin/riscv64-unknown-elf-gcc*"), reverse=True):
            if path.stem.endswith("elf-gcc"):
                return str(path)
    sys.exit("No compiler found. Give its path: python build.py <riscv64-unknown-elf-gcc>")


def compile_program(gcc, folder):
    out = folder / "output"
    out.mkdir(exist_ok=True)
    elf = out / "program.elf"
    sources = [HERE / "start.S", *sorted({*folder.glob("*.c"), HERE / "library.c"})]
    subprocess.run([gcc, "-march=rv32i", "-mabi=ilp32", "-O2", "-ffreestanding", "-nostdlib", "-nostartfiles", "-static",
                    "-Wall", "-Wextra", "-ffunction-sections", "-Wl,--gc-sections,--build-id=none,-n,--no-warn-rwx-segments",
                    "-T", HERE / "link.ld", *sources, "-lgcc", "-o", elf], check=True)
    tool = lambda name: gcc.replace("elf-gcc", "elf-" + name)
    subprocess.run([tool("objcopy"), "-O", "binary", elf, out / "program.bin"], check=True)
    listing = subprocess.run([tool("objdump"), "-d", elf], check=True, capture_output=True, text=True).stdout
    (out / "program.lst").write_text(listing)
    data = (out / "program.bin").read_bytes()
    data += b"\0" * (-len(data) % 4)
    words = struct.unpack(f"<{len(data) // 4}I", data)
    (folder / "program.mem").write_text("\n".join(f"{w:08x}" for w in words) + "\n", newline="\n")
    print(f"program.mem: {len(data)} bytes. output/program.lst shows the instructions.")


def build(folder):
    gcc = sys.argv[1] if len(sys.argv) > 1 else find_compiler()
    try:
        compile_program(gcc, folder)
    except subprocess.CalledProcessError:
        sys.exit("The program was not built, so program.mem is still the old one. The reason is above.")
    except OSError as error:
        sys.exit(f"Could not run the compiler {gcc}: {error}")


if __name__ == "__main__":
    build(HERE)
