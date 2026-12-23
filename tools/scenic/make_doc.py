#!/usr/bin/env python3
"""Writes the lists in docs/cloud/y/SCENIC.md (between their marks) from data/surfacing/scenic.json and tools/scenic/table.txt.

    python3 -I -B tools/scenic/make_doc.py            writes them
    python3 -I -B tools/scenic/make_doc.py --check    fails when a place has no row, two are seen alike or the doc is stale"""
import json, os, re, sys
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
D = json.load(open(os.path.join(R, "data/surfacing/scenic.json"), encoding="utf-8"))
W = json.load(open(os.path.join(R, "data/surfacing/wild_places.json"), encoding="utf-8"))
ACTS = json.load(open(os.path.join(R, "data/surfacing/nature_acts.json"), encoding="utf-8"))
ITEMS = {**W["items"], **ACTS.get("items", {})}
DOC = os.path.join(R, "docs/cloud/y/SCENIC.md")
STOP = set("a an the of and in on to with that as at by it is its one two for from round under like no not which than small tall long row line".split())


def rows():
    out = {}
    for l in open(os.path.join(R, "tools/scenic/table.txt"), encoding="utf-8"):
        if l.strip() and not l.startswith("#"):
            a = [x.strip() for x in l.split(" | ")]
            out["sc:" + a[0]] = {"afar": a[1], "whose": a[2], "kin": a[3], "near": int(a[4])}
    return out


def gives(p):
    """What its two acts give, in few words; the look always marks a place."""
    got = []
    for m in p["more"]:
        e, g = m["effect"], []
        if "item" in e: g.append(re.sub(r"^(a|an|the) ", "", str(ITEMS.get(e["item"], e["item"].replace("_", " ")))))
        if "heal" in e: g.append("rest")
        if "drink" in e: g.append("water")
        if "tend_days" in e: g.append("care, spoken of")
        if e.get("boon") == "ill_omen": g.append("an ill omen")
        elif "boon" in e: g.append(W["boons"][e["boon"]]["name"].lower())
        if "reveal" in e: g.append("the way to %d more" % e["reveal_n"])
        if "risk" in e or "hurt" in e: g.append("a hurt" if "hurt" in e else "a risk")
        if "cost_cp" in e: g.append("for %d copper" % e["cost_cp"])
        got.append("*%s*: %s" % (m["id"], ", ".join(g)))
    return "; ".join(got)


def words(t):
    return {w for w in re.findall(r"[a-z]+", t.lower()) if w not in STOP and len(w) > 2}


def alike(t):
    """Pairs seen alike from afar: half of the shorter one's words shared."""
    ids, out = sorted(t), []
    for i, a in enumerate(ids):
        for b in ids[i + 1:]:
            x, y = words(t[a]["afar"]), words(t[b]["afar"])
            if len(x & y) * 2 >= min(len(x), len(y)):
                out.append((a, b))
    return out


def tables():
    t = rows()
    if set(t) != set(D["places"]):
        raise SystemExit("table.txt and scenic.json differ: %s" % sorted(set(t) ^ set(D["places"])))
    known = set(W["places"]) | set(t)
    for k, r in t.items():
        if r["kin"] not in known and not r["kin"].startswith("n:"):
            raise SystemExit("%s: no such kin %s" % (k, r["kin"]))
    if alike(t):
        raise SystemExit("seen alike from afar: %s" % alike(t))
    one, two = [], []
    for b in sorted(D["by_biome"]):
        for pid in D["by_biome"][b]:
            p, r = D["places"][pid], t[pid]
            one.append("| %s | **%s** `%s` | %s | %s | %s | %s | %s |" % (b, p["title"], pid[3:], r["afar"], p["line"], r["whose"], gives(p), ("%s (%d)" % (r["kin"], r["near"])) if r["near"] else "-"))
            two.append("| %s | %s%s |" % (pid, p["form"], (" *Best: %s.*" % p["hours"]) if p["hours"] else ""))
    return {"LIST": "| Biome | Place | From afar | What one finds | Whose story | What it gives | Nearest kin |\n| --- | --- | --- | --- | --- | --- | --- |\n" + "\n".join(one),
            "FORMS": "| Place | Its form |\n| --- | --- |\n" + "\n".join(two)}


def main():
    s = open(DOC, encoding="utf-8").read()
    n = s
    for mark, body in tables().items():
        a, b = n.index("<!-- %s -->" % mark), n.index("<!-- /%s -->" % mark)
        n = n[:a] + "<!-- %s -->\n%s\n" % (mark, body) + n[b:]
    if "--check" in sys.argv:
        print("SCENIC.md is " + ("fresh" if n == s else "stale: run make_doc.py"))
        return 0 if n == s else 1
    open(DOC, "w", encoding="utf-8", newline="\n").write(n)
    print("%d places" % len(D["places"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
