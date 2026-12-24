"""Works out the filter coefficients and writes them to rtl/fir_coefficients.svh.

A windowed sinc: the ideal low-pass filter, cut to 32 taps and faded out at both ends.
Needs only Python, no extra packages.
"""
import math
import pathlib

TAPS, SAMPLE_RATE, CUTOFF = 32, 48_000, 6_000

middle = (TAPS - 1) / 2
ideal = []
for n in range(TAPS):
    x = 2 * CUTOFF / SAMPLE_RATE * (n - middle)
    window = 0.54 - 0.46 * math.cos(2 * math.pi * n / (TAPS - 1))       # Hamming
    ideal.append(math.sin(math.pi * x) / (math.pi * x) * window)
scale = 32768 / sum(ideal)                                              # gain 1 for a constant input
taps = [round(c * scale) for c in ideal]

lines = [f"    16'(signed'({c}))" for c in taps]
text = f"""// Made by make_coefficients.py: {TAPS} taps, low-pass, {CUTOFF} Hz at {SAMPLE_RATE} samples a second.
// 32768 stands for 1.0.
localparam int TAPS = {TAPS};
localparam logic signed [15:0] COEFFICIENT [TAPS] = '{{
""" + ",\n".join(lines) + "\n};\n"
path = pathlib.Path(__file__).with_name("rtl") / "fir_coefficients.svh"
path.write_text(text, encoding="utf-8", newline="\n")
print(f"{path}: sum {sum(taps)}, largest {max(taps)}")
