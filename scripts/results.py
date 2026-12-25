"""Maintainer tool: copies measured numbers into the documentation.

python scripts/results.py

Reads the result.txt files that "run build-all" leaves in build/, and rewrites
the table between the "results" markers of each lesson page and docs/RESULTS.md.
Nobody types these numbers by hand.

A design that has no result.txt keeps the row it already has in docs/RESULTS.md, so you
can rebuild one lesson without losing the others. The script names those designs.
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[1]
START, END = "<!-- results:start -->", "<!-- results:end -->"


def load():
    results = {}
    for path in sorted((ROOT / "build").glob("*/*/result.txt")):
        r = dict(line.split("=", 1) for line in path.read_text().splitlines() if "=" in line)
        results.setdefault(r["lesson"], {})[r["top"]] = r
    return results


def old_rows():
    """{lesson folder name: {top: row}} from the present docs/RESULTS.md."""
    path, rows, lesson = ROOT / "docs" / "RESULTS.md", {}, None
    for line in path.read_text(encoding="utf-8").splitlines() if path.exists() else []:
        if m := re.match(r"### \[(.+?)\]", line):
            lesson = rows.setdefault(m[1], {})
        elif lesson is not None and (m := re.match(r"\| `(\w+)` \|", line)):
            lesson[m[1]] = line
    return rows


def tops_in_order(lesson, found):
    text = (lesson / "lesson.tcl").read_text(encoding="utf-8")
    order = []
    for key in ("top", "measure", "demo_fail"):
        m = re.search(rf"^set {key}\s+(?:\{{([^}}]*)\}}|(\S+))", text, re.M)
        if m:
            order += (m[1] if m[1] is not None else m[2]).split()
    return [t for t in dict.fromkeys(order) if t in found]


def power(r):
    return f'{float(r[key]) * 1000:.0f} mW' if (key := "power_real") in r else ""


def row(r, with_power=False):
    ns = "–" if r["wns"] == "n/a" else f'{float(r["wns"]):+.2f} ns'
    mhz = "–" if r["fmax"] == "n/a" else f'{r["fmax"]} MHz'
    checks = "passed" if not r["problems"] else "**failed**"
    return f'| `{r["top"]}` | {r["luts"]} | {r["ffs"]} | {r["brams"]} | {r["dsps"]} | {ns} | {mhz} | {checks} |' + (f" {power(r)} |" if with_power else "")


HEAD = ("| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |\n"
        "|---|---:|---:|---:|---:|---:|---:|---|")


def replace(path, table, start=START, end=END):
    text = path.read_text(encoding="utf-8")
    if start in text:
        text = re.sub(re.escape(start) + ".*?" + re.escape(end), lambda _: f"{start}\n{table}\n{end}", text, flags=re.S)
        path.write_text(text, encoding="utf-8", newline="\n")


def bitstream_sizes():
    """Lesson 25: the files that its own tcl/build.tcl wrote."""
    lesson = next(ROOT.glob("4-*/25-*"))
    files = sorted((lesson / "tcl" / "output").glob("*.bit"), key=lambda f: (-f.stat().st_size, f.name))
    if files:
        rows = [f"| `{f.name}` | {'Part of the chip' if 'partial' in f.name else 'The whole chip'} | {f.stat().st_size:,} bytes |" for f in files]
        table = "\n".join(["| File | Contains | Size |", "|---|---|---:|"] + rows)
        replace(lesson / "README.md", table, "<!-- dfx:start -->", "<!-- dfx:end -->")


def main():
    bitstream_sizes()
    results, old = load(), old_rows()
    everything = []
    for lesson in sorted(p.parent for p in ROOT.glob("[1-9]-*/*/lesson.tcl")):
        number = lesson.name.split("-")[0]
        found, before = results.get(number, {}), old.get(lesson.name, {})
        with_power = any("power_real" in r for r in found.values()) or any(line.endswith(" mW |") for line in before.values())
        head = HEAD.replace(" Checks |", " Checks | Dynamic power |") if with_power else HEAD
        if with_power:
            head += "---:|"
        tops = tops_in_order(lesson, {**before, **found})
        rows = [row(found[t], with_power) if t in found else before[t] for t in tops]
        for t in tops:
            if t not in found:
                stopped = (ROOT / "build" / number / t).is_dir()
                print(f"{lesson.name} {t}: kept the old row, {'BECAUSE ITS LAST BUILD STOPPED' if stopped else 'no new result'}")
        if not rows:
            continue
        if found and (lesson / "README.md").exists():
            replace(lesson / "README.md", "\n".join([head] + rows))
        link = f"../{lesson.relative_to(ROOT).as_posix()}"
        everything += [f"\n### [{lesson.name}]({link})\n", head] + rows
    (ROOT / "docs" / "RESULTS.md").write_text(
        "# Measured results\n\nVivado 2025.2 Standard, after routing. Made by `scripts/results.py` from the build reports.\n\n"
        "*Setup slack* is the time left over on the slowest path; negative means too slow.\n"
        "*Speed limit* is the clock at which that slack would reach zero. There is a dash if the slowest path is not one cycle of one clock.\n"
        "Designs marked **failed** are the ones a lesson uses to show a mistake.\n"
        + "\n".join(everything) + "\n", encoding="utf-8", newline="\n")
    print(f"{sum(len(v) for v in results.values())} results")


if __name__ == "__main__":
    main()
