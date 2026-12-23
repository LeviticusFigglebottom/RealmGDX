#!/usr/bin/env python3
"""Cloud PR: what is the same in every played world, and what differs (reads the JSONs of game/tests/pr/pr_play_worlds.gd).

  python3 -I -B tools/pr_worlds/compare_worlds.py --out cmp.md RUN.json RUN.json ...

Shown words first (what a player can tell the worlds apart by), then `probe` (what the code knows). For every source
(notices, a stall, each page, talk, toasts): the lines all runs share, and the lines only one run has.
"""
from __future__ import annotations
import argparse, json, re


def norm(t: str) -> str:
    """Numbers, dates and capitalised names out: two lines that differ only by a name are the same line."""
    t = re.sub(r"\d+([.,]\d+)?", "#", t)
    return re.sub(r"\b[A-Z][\w'’-]+(\s+(of|the)?\s*[A-Z][\w'’-]+)*", "@", t).strip().lower()


def label(d: dict) -> str:
    return d["meta"]["preset"] + ("" if d["meta"]["way"] == "sandbox" else "/" + d["meta"]["way"])


def names_of(ds: list) -> list:
    """The world's name, with the seed when the same world is compared by seed."""
    ls = [label(d) for d in ds]
    return [f"{l} s{d['meta']['seed']}" if ls.count(l) > 1 else l for l, d in zip(ls, ds)]


def sources(d: dict) -> dict:
    s: dict = {}
    for r in d["seen"]:
        s.setdefault(re.sub(r", day \d", "", r["src"]).split(" with ")[0].split(": ")[0], []).append(r["text"])
    s["The game told me"] = [t["text"] for t in d["toasts"]]
    s["I could do"] = [t["text"] for t in d["prompts"]]
    return s


def ruler_of(d: dict) -> tuple:
    pr = d["probe"].get("arrival", {})
    town = pr.get("town", {})
    rid = town.get("owner", 0)
    for r in pr.get("realms", []):
        if r.get("id") == rid:
            return r, pr, town
    return {}, pr, town


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("runs", nargs="+")
    ap.add_argument("--out")
    ap.add_argument("--show", type=int, default=12)
    a = ap.parse_args()
    ds = [json.load(open(p, encoding="utf-8")) for p in a.runs]
    names = names_of(ds)
    o = ["# Worlds compared", ""]
    keys = ["name", "government", "leader_name", "law", "capital", "settlements", "population"]
    o += ["## The realm (code)", "", "| | " + " | ".join(names) + " |", "|---" * (len(ds) + 1) + "|"]
    rr = [ruler_of(d) for d in ds]
    seenk = [k for k in keys if any(k in r[0] for r in rr)] + ["cohesion", "legitimacy", "treasury", "army", "founded_year"]
    for k in seenk:
        o.append(f"| {k} | " + " | ".join(str(r[0].get(k, ""))[:40] for r in rr) + " |")
    for k in ("date", "town_shown", "climate", "n_settlements", "overrides"):
        o.append(f"| {k} | " + " | ".join(str(r[1].get(k, ""))[:80] for r in rr) + " |")
    for k in ("population", "food_security", "prosperity", "unrest", "garrison", "walls", "caravans", "besieged"):
        o.append(f"| town {k} | " + " | ".join(str(r[2].get(k, ""))[:6] for r in rr) + " |")
    o.append("| situations open here | " + " | ".join(", ".join(str(x.get("kind_name", x.get("kind", ""))) for x in r[1].get("situations", []))[:80] for r in rr) + " |")
    o.append("| realms alive (towns each) | " + " | ".join(", ".join(str(x["settlements"]) for x in r[1].get("realms", []) if x.get("alive")) for r in rr) + " |")
    o.append("| other governments | " + " | ".join(", ".join(sorted({x["government"] for x in r[1].get("realms", []) if x.get("alive")})) for r in rr) + " |")
    o.append("| realms at war | " + " | ".join(str(sum(1 for x in r[1].get("realms", []) if x.get("alive") and x.get("at_war_with"))) for r in rr) + " |")
    o.append("| realms ever | " + " | ".join(str(len(r[1].get("realms", []))) for r in rr) + " |")
    o += ["", "## Prices in the town (code)", "", "| good | " + " | ".join(names) + " |", "|---" * (len(ds) + 1) + "|"]
    ps = []
    for r in rr:
        p = r[1].get("prices", {})
        if isinstance(p, dict) and "goods" in p:      # as a share of the good's own fair price
            p = {g["theme_id"]: f"{g['price'] / g['base']:.2f} {g['band']}" for g in p["goods"]}
        if isinstance(p, list):
            p = {str(x.get("good", x.get("name"))): x.get("price", x) for x in p if isinstance(x, dict)}
        ps.append({k: (v.get("price", v) if isinstance(v, dict) else v) for k, v in p.items()})
    for g in sorted({g for p in ps for g in p}):
        o.append(f"| {g} | " + " | ".join(str(p.get(g, ""))[:14] for p in ps) + " |")
    o += ["", "## What he was left with", "", "| | " + " | ".join(names) + " |", "|---" * (len(ds) + 1) + "|"]
    n = max(len(d["days"]) for d in ds)
    for i in range(n):
        o.append(f"| day mark {i + 1}: purse, health, defeats, goal | " + " | ".join(
            (lambda x: f"{x['purse']}, {x['hp']}, {x['defeats']}, {x['goal'][:50]}")(d["days"][i]) if i < len(d["days"]) else "" for d in ds) + " |")
    ss = [sources(d) for d in ds]
    order = sorted({k for s in ss for k in s})
    o += ["", "## Words shown: share of each world's lines that every world also shows (names and numbers taken out)", "",
          "| source | " + " | ".join(names) + " |", "|---" * (len(ds) + 1) + "|"]
    detail = []
    for k in order:
        ns = [{norm(t): t for t in s.get(k, [])} for s in ss]
        present = [x for x in ns if x]
        common = set.intersection(*[set(x) for x in present]) if present else set()
        o.append(f"| {k} | " + " | ".join(f"{100 * len(common) // len(x)}% of {len(x)}" if x else "-" for x in ns) + " |")
        detail += ["", f"### {k}", "", f"In all {len(present)} that show it ({len(common)}): " + " // ".join(sorted(present[0][c][:140] for c in common)[:a.show]) if present else ""]
        for nm, x in zip(names, ns):
            only = [t for c, t in x.items() if sum(c in y for y in ns) == 1]
            detail.append(f"- only {nm} ({len(only)}): " + " // ".join(t[:200] for t in only[:a.show]))
    o += ["", "## Line by line"] + detail
    txt = "\n".join(o) + "\n"
    if a.out:
        open(a.out, "w", encoding="utf-8", newline="\n").write(txt)
    else:
        print(txt)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
