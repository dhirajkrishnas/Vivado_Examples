"""Runs on the ARM processor of a PYNQ-Z2 with the PYNQ system, as a program or in a notebook.

Copy next to this file: zynq_board.bit, and system.hwh under the name zynq_board.hwh.
It must run as root, because it loads a design into the FPGA. Notebooks do.
Not tried on a real board yet.
"""
import time

import numpy as np
from pynq import Overlay, allocate

WIDTH, HEIGHT = 128, 96                       # WIDTH must be the one in the hardware

overlay = Overlay("zynq_board.bit")           # loads the FPGA side while Linux keeps running
source = allocate((HEIGHT, WIDTH), dtype=np.uint8)
target = allocate((HEIGHT, WIDTH), dtype=np.uint8)

source[:] = 30                                # a dark picture ...
source[30:60, 40:90] = 200                    # ... with a bright box

start = time.perf_counter()
source.flush()                                # out of the processor's cache, into the memory
overlay.dma.recvchannel.transfer(target)      # first say where the result goes
overlay.dma.sendchannel.transfer(source)
overlay.dma.sendchannel.wait()
overlay.dma.recvchannel.wait()
target.invalidate()                           # forget old copies in the cache
hardware = time.perf_counter() - start


def edges(p):
    """The same filter in software."""
    p = p.astype(int)
    a, b, c = p[:-2], p[1:-1], p[2:]
    gx = (a[:, 2:] + 2 * b[:, 2:] + c[:, 2:]) - (a[:, :-2] + 2 * b[:, :-2] + c[:, :-2])
    gy = (c[:, :-2] + 2 * c[:, 1:-1] + c[:, 2:]) - (a[:, :-2] + 2 * a[:, 1:-1] + a[:, 2:])
    out = np.zeros(p.shape, dtype=np.uint8)
    out[2:, 2:] = np.minimum(abs(gx) + abs(gy), 255)
    return out


start = time.perf_counter()
expected = edges(np.array(source))
software = time.perf_counter() - start

print("same result:", np.array_equal(expected, np.array(target)))
print(f"hardware {hardware * 1e6:.0f} us, software {software * 1e6:.0f} us")
