"""Compiles main.c into program.mem, which Vivado puts into the processor's memory.

    python build.py [path to riscv64-unknown-elf-gcc]

The processor is the one of project A, so its script does the work.
"""
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parents[1] / "a-riscv-processor" / "software"))
from build import build

build(HERE)
