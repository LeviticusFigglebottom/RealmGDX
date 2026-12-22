#!/usr/bin/env python3
"""Two benchmark rides side by side: bench_compare.py <before.json> <after.json>.

Prints each leg's numbers before and after. A leg is only called slower or faster when it moved by more than a tenth
and by more than the two runs' own title legs differ, so a busy machine is not read as a regression."""
import json
import sys


def main(argv):
    if len(argv) != 3:
        print(__doc__)
        return 2
    a, b = (json.load(open(p, encoding="utf-8")) for p in argv[1:])
    for k in ("gpu", "preset", "size", "exported"):
        if a.get(k) != b.get(k):
            print(f"not alike: {k} {a.get(k)} / {b.get(k)}")
    la, lb = ({r["leg"]: r for r in d["legs"]} for d in (a, b))
    noise = abs(la["title"]["p99_ms"] - lb["title"]["p99_ms"]) if "title" in la and "title" in lb else 0.0
    print(f"title legs differ by {noise:.2f} ms at the 99th percentile")
    print(f"{'leg':8}{'avg fps':>18}{'1% low':>18}{'worst ms':>18}{'draw calls':>16}{'video MB':>16}")
    for leg in lb:
        if leg not in la:
            continue
        x, y = la[leg], lb[leg]
        cells = [f"{x[k]} > {y[k]}" for k in ("avg_fps", "low1_fps", "worst_ms", "calls_p50", "video_mb")]
        d = y["p99_ms"] - x["p99_ms"]
        said = "" if abs(d) <= max(0.1 * x["p99_ms"], noise) else ("  slower" if d > 0 else "  faster")
        print(f"{leg:8}{cells[0]:>18}{cells[1]:>18}{cells[2]:>18}{cells[3]:>16}{cells[4]:>16}{said}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
