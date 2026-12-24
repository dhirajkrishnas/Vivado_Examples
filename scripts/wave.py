"""Maintainer tool: draws the waveform pictures in the lesson pages.

python scripts/wave.py <lesson folder>

Reads <lesson>/images/waves.json, which lists the pictures to draw, and the
wave.vcd files that "run <lesson> vcd <test>" saves. The pictures therefore show
what the simulator really produced. Each entry in waves.json has:

  test, out          testbench name and picture file name
  from, to           time window in nanoseconds
  signals            [path below the testbench, label, format], where format is
                     "hex", "dec", "bin" or "ascii"
  marks              [time in ns, text] notes drawn above the waveforms
"""
import json
import pathlib
import sys
from html import escape

LEFT, WIDTH, ROW, HIGH = 150, 900, 34, 18
INK, GRID, WIRE, BUS, NOTE = "#24292f", "#d8dee4", "#0969da", "#8250df", "#bc4c00"


def read_vcd(path, wanted):
    """Returns {signal path: [(time in ns, value string), ...]}."""
    ids, widths, scope, scale, now = {}, {}, [], 1.0, 0.0
    changes = {name: [] for name in wanted}
    with open(path) as f:
        words = iter(f.read().split())
    for w in words:
        if w == "$timescale":
            text = ""
            while (t := next(words)) != "$end":
                text += t
            number = "".join(c for c in text if c.isdigit())
            scale = int(number) * {"s": 1e9, "ms": 1e6, "us": 1e3, "ns": 1, "ps": 1e-3, "fs": 1e-6}[text[len(number):]]
        elif w == "$scope":
            next(words)
            scope.append(next(words))
        elif w == "$upscope":
            scope.pop()
        elif w == "$var":
            next(words)
            width, code, name = int(next(words)), next(words), next(words)
            widths[code] = width
            full = ".".join(scope[1:] + [name.split("[")[0]])
            if full in changes:
                ids.setdefault(code, []).append(full)
        elif w[0] == "#" and w[1:].isdigit():
            now = int(w[1:]) * scale
        elif w[0] in "bB":
            code = next(words)
            for name in ids.get(code, []):      # VCD leaves out leading zeros
                changes[name].append((now, w[1:].lower().rjust(widths[code], "0")))
        elif w[0] in "01xzXZ" and w[1:] in ids:
            for name in ids[w[1:]]:
                changes[name].append((now, w[0].lower()))
    return changes


def show(value, style):
    if "x" in value or "z" in value:
        return "x"
    n = int(value, 2)
    if style == "dec":
        return str(n)
    if style == "bin":
        return value
    if style == "ascii":
        return chr(n) if 32 < n < 127 else "·"
    return f"{n:X}"


def draw(spec, vcd, target):
    start, stop, signals = spec["from"], spec["to"], spec["signals"]
    marks = spec.get("marks", [])
    top = 24 + 18 * len(marks)
    height = top + ROW * len(signals) + 26

    def x(t):
        return LEFT + (min(max(t, start), stop) - start) / (stop - start) * WIDTH

    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {LEFT + WIDTH + 40} {height}" '
           f'font-family="ui-monospace, Consolas, monospace" font-size="13" role="img">',
           f'<title>{escape(spec.get("title", spec["test"]))}</title>',
           f'<rect width="100%" height="100%" rx="6" fill="#ffffff"/>']
    for i in range(6):
        t = start + (stop - start) * i / 5
        out.append(f'<line x1="{x(t):.1f}" y1="{top}" x2="{x(t):.1f}" y2="{height - 22}" stroke="{GRID}"/>')
        label = f"{t:g} ns" if stop < 20000 else f"{t / 1000:g} µs"
        out.append(f'<text x="{x(t):.1f}" y="{height - 7}" text-anchor="middle" fill="#57606a" font-size="11">{label}</text>')
    for row, (path, label, *style) in enumerate(signals):
        if not vcd[path]:
            sys.exit(f'{spec["test"]}: no signal called {path}')
        low = top + ROW * row + ROW - 8
        out.append(f'<text x="{LEFT - 12}" y="{low - 4}" text-anchor="end" fill="{INK}">{escape(label)}</text>')
        # Reduce the history to (time, value) segments inside the window.
        segments = []
        for t, v in vcd[path]:
            if t <= start or not segments:
                segments = [[start, v]] if t <= start else [[start, "x"], [t, v]]
            elif t < stop:
                if segments[-1][0] == t:
                    segments[-1][1] = v
                else:
                    segments.append([t, v])
        segments = [s for i, s in enumerate(segments) if i == 0 or s[1] != segments[i - 1][1]]
        ends = [s[0] for s in segments[1:]] + [stop]
        if not style:
            points = []
            for (t, v), end in zip(segments, ends):
                y = low - HIGH if v == "1" else low if v == "0" else low - HIGH / 2
                points += [f"{x(t):.1f},{y}", f"{x(end):.1f},{y}"]
            out.append(f'<polyline points="{" ".join(points)}" fill="none" stroke="{WIRE}" stroke-width="1.6"/>')
        else:
            for (t, v), end in zip(segments, ends):
                a, b, m = x(t), x(end), low - HIGH / 2
                k = min(4, (b - a) / 2)
                out.append(f'<polygon points="{a:.1f},{m} {a + k:.1f},{low - HIGH} {b - k:.1f},{low - HIGH} {b:.1f},{m} '
                           f'{b - k:.1f},{low} {a + k:.1f},{low}" fill="#fbefff" stroke="{BUS}" stroke-width="1.2"/>')
                text = show(v, style[0])
                if b - a > 8 * len(text) + 4:
                    out.append(f'<text x="{(a + b) / 2:.1f}" y="{low - 4.5}" text-anchor="middle" fill="{INK}" font-size="12">{escape(text)}</text>')
    for i, (t, text) in enumerate(marks):
        y = 18 + 18 * i
        right = x(t) > LEFT + WIDTH * 0.6
        out.append(f'<line x1="{x(t):.1f}" y1="{y + 3}" x2="{x(t):.1f}" y2="{height - 22}" stroke="{NOTE}" stroke-dasharray="3 3"/>')
        out.append(f'<text x="{x(t) + (-5 if right else 5):.1f}" y="{y}" text-anchor="{"end" if right else "start"}" fill="{NOTE}">{escape(text)}</text>')
    out.append("</svg>")
    target.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
    print(target)


def main(folder):
    folder = pathlib.Path(folder).resolve()
    build = folder.parents[1] / "build" / folder.name.split("-")[0] / "sim"
    for spec in json.loads((folder / "images" / "waves.json").read_text(encoding="utf-8")):
        paths = {s[0] for s in spec["signals"]}
        draw(spec, read_vcd(build / spec["test"] / "wave.vcd", paths), folder / "images" / spec["out"])


if __name__ == "__main__":
    main(sys.argv[1])
