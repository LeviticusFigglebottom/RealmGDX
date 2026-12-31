#!/usr/bin/env python3
"""A month's paper from one run of game/tests/pr/pr_month.gd: one row a day, and what the month says as a whole.

  python3 -I month_table.py run.json [out.md]

What is "new" is counted by one rule for every life: a sentence he read or heard is new when, its names and numbers taken out, nothing like
it stood in any day before. `fresh` lists the first of them. A day is DULL when it brought at most DULL new sentences and no new thing to do.
"""
import json, re, sys

DULL = 6
SENT = re.compile(r"(?<=[.!?\"”])\s+|\s\|\s|\s/\s|\s·\s")
KINDS = {"card", "said", "heard", "notice", "goal", "place", "foe"}


def norm(t):
    t = re.sub(r"\[I asked:.*?\]|\[@\w+\]", "", t)
    t = re.sub(r"\d+", "#", t)
    t = re.sub(r"\b[A-Z][\w']*", "N", t[:1].lower() + t[1:])
    return re.sub(r"(N\s*(of|the|and)?\s*)+", "N ", t).strip(" .!?\"'")


def main():
    run = json.load(open(sys.argv[1], encoding="utf-8"))
    seen, acts, out = set(), set(), []
    m = run["meta"]
    out += ["# %s, seed %s, %s: %d days" % (m.get("preset"), m.get("seed"), m.get("kind"), len(run["days"]) - 1), "",
            "| Day | Did | New sentences | Coin by source | Purse | Health | Open to him | The world here | Saved |", "|---|---|---|---|---|---|---|---|---|"]
    dull, fresh_all, world_n, per = [], [], 0, []
    for d in run["days"]:
        fresh = []
        for e in run["log"][d["log0"]:d["log1"]]:
            if e["kind"] not in KINDS:
                continue
            for s in SENT.split(e["text"]):
                k = norm(s)
                if len(k.split()) < 4 or k in seen:
                    continue
                seen.add(k)
                fresh.append((e["at"], e["kind"], e["src"], s.strip()))
        what = [re.sub(r"^\S+ ", "", x) for x in d["did"]]
        newact = [w for w in what if norm(w) not in acts]
        acts.update(norm(w) for w in what)
        here = [e["text"] for e in d["events"] if e["place"] == d["home"]]
        world_n += len(d["events"])
        per.append(len(fresh))
        if len(fresh) <= DULL and not newact:
            dull.append(d["day"])
        out.append("| %d | %s | %d | %s | %d to %d | %d | %d | %s | %s |" % (d["day"], "; ".join(w.rstrip(".") for w in what)[:260].replace("|", "/"), len(fresh),
                   ", ".join("%s %+d" % kv for kv in d["coin"].items()), d["purse0"], d["purse1"], d["hp1"], len(d["open"]),
                   (("%d here, %d in all: " % (len(here), d["events_all"])) + "; ".join(t[:70] for t in here[:2])).replace("|", "/"),
                   "" if "save" not in d else "right" if not d["save"] else "OTHERWISE " + "; ".join(d["save"])[:120].replace("|", "/")))
        fresh_all.append((d["day"], fresh[:14]))
    out += ["", "Days without anything new: %s. New sentences a day: %s." % (dull or "none", " ".join(map(str, per))),
            "Errors of the game: %s. How he moved: %s." % (run.get("errors", {}).get("count"), run.get("how")), "", "## What was new, by day", ""]
    for n, fr in fresh_all:
        out.append("- **%d**: %s" % (n, " · ".join("%s %s%s" % (a, (s + ": ") if s and k == "said" else "", t[:170]) for a, k, s, t in fr) or "nothing"))
    text = "\n".join(out) + "\n"
    if len(sys.argv) > 2:
        open(sys.argv[2], "w", encoding="utf-8").write(text)
        print("%s: %d days, dull %s" % (sys.argv[2], len(run["days"]), dull))
    else:
        print(text)


if __name__ == "__main__":
    main()
