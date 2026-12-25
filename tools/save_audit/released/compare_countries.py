"""Lays two files of country_by_seed.gd or country_by_setting.gd side by side and says what differs. python compare_countries.py OLD NEW"""
import collections
import json
import sys


def countries(path):
    d = json.load(open(path, encoding="utf8"))
    if "land" not in d:
        return d
    out = {s: dict(d["land"][s]) for s in d["land"]}
    for s in out:
        for name in ("rows", "full"):
            for i, row in enumerate(d[name][s]):
                out[s]["dungeon:%s:%d" % (name, i)] = row
    return out


old, new = countries(sys.argv[1]), countries(sys.argv[2])
every, off, first = collections.Counter(), collections.Counter(), {}
for s in sorted(set(old) | set(new)):
    a, b = old.get(s, {}), new.get(s, {})
    for k in sorted(set(a) | set(b)):
        sort = k.split(":")[0]
        every[sort] += 1
        if a.get(k) != b.get(k):
            off[sort] += 1
            first.setdefault(sort, []).append((s, k, a.get(k), b.get(k)))
print(len(old), "countries", dict(every))
print("differ:", dict(off))
for sort, rows in first.items():
    print(sort, "in", len({r[0] for r in rows}), "countries:", rows[:4])
sys.exit(1 if off or not every else 0)
