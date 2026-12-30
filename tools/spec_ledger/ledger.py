#!/usr/bin/env python3
"""The spec ledger: rows.tsv -> SPEC_LEDGER.md, and the checks that keep it honest.

    python3 tools/spec_ledger/ledger.py --write OUT.md     check, then render
    python3 tools/spec_ledger/ledger.py --check            check only (exit 1 on a fault)
    python3 tools/spec_ledger/ledger.py --counts           one line a slice row
    python3 tools/spec_ledger/ledger.py --diff OLD.tsv     what went up and what went down since OLD
    python3 tools/spec_ledger/ledger.py --arrived REF      rows that wait on a commit which REF already holds: measure them again
    python3 tools/spec_ledger/ledger.py --self-test        planted faults: each check catches its own
"""
import argparse
import collections
import csv
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ROWS = os.path.join(HERE, "rows.tsv")
COLS = ["id", "slice", "miss", "demand", "source", "target", "measured", "evidence", "state", "lane", "next", "proof", "gap", "cure"]
PROOFS = ["keys", "older keys", "test", "read", "none"]   # how it was measured on the named sha; "older keys": played on an earlier commit, and nothing it stands on has moved since
STATES = ["met", "partial", "built, not reached", "missing", "not measured", "put off"]   # put off: by the lead, not counted against the slice
RANK = {"put off": 0, "not measured": 0, "missing": 1, "built, not reached": 2, "partial": 3, "met": 4}
SLICE = ["Beside the slice", "Worlds", "The open country", "Biomes and scenic places", "Settlements and cultures", "Dungeons", "Bosses",
         "Combat and movement", "Quests", "Politics and war", "Economy", "A life", "Drawn in", "A world that evolves", "Modular",
         "Sound, screens, saves, speed"]


KEYS = re.compile(r"InputEvent(?:Key|Action|MouseButton|Joypad\w+)|action_event\(|parse_input_event|push_input|Input\.action_press|LJ\.press\(|\bp\.key\(")
LOADS = re.compile(r'^(?:const \w+\s*:?=\s*preload\(|extends )"res://([^"]+\.gd)"', re.M)


def presses(path, root=ROOT, deep=2):
    """Does this suite, or a test helper it is built on, send a player's input?"""
    if not os.path.exists(path):
        return False
    with open(path, encoding="utf-8") as f:
        t = f.read()
    return bool(KEYS.search(t)) or (deep > 0 and any(presses(os.path.join(root, "game", q), root, deep - 1) for q in LOADS.findall(t) if "test" in q))


def suites(root=ROOT, found={}):
    if root not in found:
        found[root] = {f[:-3]: os.path.join(d, f) for d, _, fs in os.walk(os.path.join(root, "game")) for f in fs if f.startswith("test_") and f.endswith(".gd")}
    return found[root]


def by_whom(r, root=ROOT):
    """Who met a row: "QA" on a page of theirs, "SP" when a driver of the
    ledger's graders did (game/tests/gauges/rows, with the page RES_SP_<commit>), "suite" when only a suite that presses keys did and a page of the gate says how it ended
    (the lead's order of 30 December 2026 lets such suites count; before it only a play did), "" when nobody."""
    e = r["evidence"]
    unplayed = re.search(r"no QA play|(not (yet|played) by|not.{0,12} yet by) QA|QA (has|have) not|nobody of QA|not played by QA", e + " " + r["measured"])
    if not unplayed and re.search(r"qa/(play/)?(PLAY|AUDIT|ROWS|LOOK|WORLDS|LANDS)_|\b(PLAY|AUDIT|ROWS)_|\bSTATUS_QA\b", e):
        return "QA"
    if "RES_SP_" in e and any(os.path.exists(os.path.join(root, "game/tests/gauges/rows", n)) for n in re.findall(r"\b[a-f]_\w+\.gd", e)):
        return "SP"
    if re.search(r"\bRES_\w+", e) and any(presses(suites(root).get(n, ""), root) for n in re.findall(r"\btest_\w+", e)):
        return "suite"
    return ""


def load(path):
    with open(path, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def faults(rows, root=ROOT):
    out, seen = [], set()
    for r in rows:
        i = r.get("id") or "?"
        if None in r or any(r.get(c) is None for c in COLS):
            out.append(f"{i}: wrong number of columns")
            continue
        if i in seen:
            out.append(f"{i}: number used twice")
        seen.add(i)
        if r["state"] not in STATES:
            out.append(f"{i}: unknown state '{r['state']}'")
        if not r["slice"].isdigit() or int(r["slice"]) >= len(SLICE):
            out.append(f"{i}: unknown slice row '{r['slice']}'")
        if r["miss"] not in ("1", "2", "3", "4", "5", "-"):
            out.append(f"{i}: miss is 1 to 5, or - for a row that is met or put off")
        if not r["demand"].strip() or not r["source"].strip():
            out.append(f"{i}: no demand or no source")
        if r["state"] == "met" and not by_whom(r, root):
            out.append(f"{i}: 'met' without a play as evidence: no page of QA, no suite that presses keys with its result")
        if r["proof"] not in PROOFS:
            out.append(f"{i}: proof is one of {', '.join(PROOFS)}, not '{r['proof']}'")
        if r["state"] == "met" and r["proof"] not in ("keys", "older keys"):
            out.append(f"{i}: 'met', but not by keys")
        if r["state"] not in ("met", "put off") and not r["gap"].strip("- "):
            out.append(f"{i}: not whole, and it does not say what is missing")
        if any("|" in (r[c] or "") for c in COLS):
            out.append(f"{i}: a bar in a cell breaks the table")
        for name, line in re.findall(r"(?<![\w/])([A-Z_0-9]+\.md):(\d+)", r["source"]):
            p = os.path.join(root, "docs", name)
            if os.path.exists(p) and int(line) > sum(1 for _ in open(p, encoding="utf-8")):
                out.append(f"{i}: {name} has no line {line}")
    return out


def counts(rows):
    c = collections.defaultdict(collections.Counter)
    for r in rows:
        c[int(r["slice"])][r["state"]] += 1
    return c


def table(rows):
    c = counts(rows)
    alone = collections.Counter(int(r["slice"]) for r in rows if r["state"] == "met" and by_whom(r) == "suite")
    out = ["| Slice row | Demands | Met (of these by a suite's keys alone) | " + " | ".join(s.capitalize() for s in STATES[1:]) + " |", "|" + " --- |" * (len(STATES) + 2)]
    for n in list(range(1, len(SLICE))) + [0]:
        out.append(f"| {n or '-'}. {SLICE[n]} | {sum(c[n].values())} | " + " | ".join(f"{c[n][s]} ({alone[n]})" if s == "met" else str(c[n][s]) for s in STATES) + " |")
    t = collections.Counter(r["state"] for r in rows)
    out.append(f"| **All** | **{len(rows)}** | " + " | ".join(f"**{t[s]} ({sum(alone.values())})**" if s == "met" else f"**{t[s]}**" for s in STATES) + " |")
    return out


def render(rows, head):
    out = [head.rstrip(), ""] + table(rows) + [""]
    order = {s: i for i, s in enumerate(["missing", "built, not reached", "partial", "not measured", "met", "put off"])}
    for n in list(range(1, len(SLICE))) + [0]:
        part = sorted((r for r in rows if int(r["slice"]) == n), key=lambda r: (r["miss"].replace("-", "9"), order[r["state"]], r["id"]))
        if not part:
            continue
        out += [f"## {n or '-'}. {SLICE[n]}", "", "| No. | Missed by | State | Proof | Demand | Source | What is missing | Measured now | Evidence | Lane | Cured by | Next |", "|" + " --- |" * 12]
        out += ["| " + " | ".join([r["id"], r["miss"], f"**{r['state']}**", r["proof"], r["demand"], r["source"], r["gap"], r["measured"], r["evidence"], r["lane"], r["cure"], r["next"]]) + " |" for r in part]
        out.append("")
    return "\n".join(out)


def dropped(path=os.path.join(HERE, "dropped.tsv")):
    """The features that were built and never joined (the lead's list of 30 December 2026), by who carries them now."""
    rows = load(path)
    order = ["NOBODY", "PART", "CARRIED", "IN BASE"]
    out = ["## Built and dropped: the old branches, and who carries them now", "",
           "**NOBODY:** in no live branch. **PART:** some of it is carried, the rest named. **CARRIED:** the whole of it is on a live branch; that says the code is there, not that it is green. **IN BASE:** in the graded commit.", "",
           "| State | Feature | Branch | Commit | Where now | Left behind | For whoever takes it |", "|" + " --- |" * 7]
    for r in sorted(rows, key=lambda r: (order.index(r["state"]), r["feature"], r["branch"])):
        out.append("| " + " | ".join([f"**{r['state']}**", r["feature"], r["branch"], r["sha"], r["where"], r["left"], r["note"]]) + " |")
    return "\n".join(out) + "\n"


def diff(old, new):
    a = {r["id"]: r for r in old}
    up, down = [], []
    for r in new:
        o = a.get(r["id"])
        if o and o["state"] != r["state"]:
            (up if RANK[r["state"]] > RANK[o["state"]] else down).append(f"{r['id']} {o['state']} -> {r['state']} ({r['lane']}): {r['demand']}")
    return up, down


def arrived(rows, ref, root=ROOT):
    """[(row, what)] for every commit or branch named under "next" that `ref` holds. Unknown ones are left out."""
    out, known = [], {}
    for r in rows:
        named = re.findall(r"\b(?=[0-9a-f]*\d)[0-9a-f]{7,40}\b", r["next"])
        named += ["origin/" + b for b in re.findall(r"\bclaude/[\w-]+", r["next"]) if b != "claude/one"]
        for sha in named:
            if sha not in known:
                known[sha] = subprocess.run(["git", "merge-base", "--is-ancestor", sha, ref], cwd=root, stderr=subprocess.DEVNULL).returncode == 0
            if known[sha]:
                out.append((r, sha))
    return out


def self_test():
    good = dict(zip(COLS, ["X1", "1", "3", "a demand", "VISION.md:1", "yes", "yes", "qa/play/PLAY_1.md:3", "met", "Z", "-", "keys", "-", "-"]))
    cases = [("a clean row", {}, None), ("unknown state", {"state": "done"}, "unknown state"), ("met by a test alone", {"evidence": "test_x.gd"}, "without a play"),
             ("met by a suite that presses keys", {"evidence": "test_life_wanted.gd green, gate/RES_1229_x.md"}, None),
             ("the same without its result", {"evidence": "test_life_wanted.gd green"}, "without a play"),
             ("a page of QA that did not play it", {"evidence": "qa/AUDIT_9.md; no QA play of it found"}, "without a play"),
             ("a suite that presses no key", {"evidence": "test_combat_rules.gd green, gate/RES_1229_x.md"}, "without a play"),
             ("a line that is not there", {"source": "VISION.md:99999"}, "has no line"), ("no rank", {"miss": ""}, "miss is"), ("no slice row", {"slice": "77"}, "unknown slice"),
             ("met without keys", {"proof": "read"}, "not by keys"), ("an unknown proof", {"proof": "surely"}, "proof is one of"),
             ("partial and silent about it", {"state": "partial"}, "what is missing"), ("partial with its gap", {"state": "partial", "proof": "read", "gap": "no roof"}, None),
             ("a broken cell", {"next": "a | b"}, "a bar")]
    ok = True
    for name, change, want in cases:
        got = faults([{**good, **change}])
        fine = (not got) if want is None else any(want in g for g in got)
        ok = ok and fine
        print(("PASS" if fine else "FAIL"), f"[{name}]", got)
    twice = any("used twice" in g for g in faults([good, good]))
    up, down = diff([good], [{**good, "state": "partial"}])
    head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    waits = [{**good, "next": "waits on " + head}, {**good, "next": "waits on deadbeef1"}, {**good, "next": "waits on claude/no-such-branch"}]
    came = [r["next"] for r, _ in arrived(waits, "HEAD")] == [waits[0]["next"]]
    print("PASS" if twice else "FAIL", "[a number used twice]")
    print("PASS" if came else "FAIL", "[a commit that has arrived is named, one that has not is not]")
    print("PASS" if down and not up else "FAIL", "[a row that falls back is named]")
    return ok and twice and came and bool(down) and not up


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--rows", default=ROWS)
    ap.add_argument("--write")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--counts", action="store_true")
    ap.add_argument("--diff")
    ap.add_argument("--arrived")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    if a.self_test:
        return 0 if self_test() else 1
    rows = load(a.rows)
    bad = faults(rows)
    for b in bad:
        print("FAULT", b)
    if a.counts:
        print("\n".join(table(rows)))
    if a.diff:
        up, down = diff(load(a.diff), rows)
        print(f"up {len(up)}, down {len(down)}")
        print("\n".join(["UP   " + x for x in up] + ["DOWN " + x for x in down]))
    if a.arrived:
        for r, sha in arrived(rows, a.arrived):
            print(f"{r['id']} [{r['state']}] {sha}: {r['demand']}")
    if a.write and not bad:
        with open(os.path.join(HERE, "head.md"), encoding="utf-8") as f:
            text = render(rows, f.read()) + "\n" + dropped()
        with open(a.write, "w", encoding="utf-8") as f:
            f.write(text)
    print(f"{len(rows)} rows, {len(bad)} faults")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
