"""Writes docs/prod/creatures/ROSTER.md: every monster species, what a player met of it before this work and meets now, and where.

  python -I -B tools/creatures/roster_doc.py          (reads data/ only)

"Before" is the state of 2026-12-21 (trial/stage3), fixed below; "now" and "where" are read from the data each time."""
import glob
import json
import os

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OWN_BODY = {"wolf": "its own (creature kit)", "giant_spider": "its own (creature kit)", "skeleton": "its own (creature kit)", "goblin_tribe": "a stiff voxel figure, one pose, one look",
            "hearth_drake": "nothing (a voxel rig existed, fielded nowhere)", "restless_ghost": "a stiff voxel figure, one pose, one look"}
ALIAS = {"skeleton": "skeleton_risen", "skeleton_host": "skeleton_risen"}


def load(rel):
    with open(os.path.join(ROOT, rel), encoding="utf8") as f:
        return json.load(f)


def main():
    sp = load("data/monsters/species.json")["species"]
    th = load("data/themes/fantasy/monsters/species.json")
    th = th.get("species", th)
    wild = load("data/monsters/wilds.json")
    fac = load("data/themes/fantasy/dungeons/kinds.json")["factions"]
    land, dung = {}, {}
    for p in sorted(glob.glob(os.path.join(ROOT, "data/biomes/*.json"))):
        d = json.load(open(p, encoding="utf8"))
        for m in d.get("monsters", []) if isinstance(d, dict) else []:
            if m.get("lair") in wild["never_ashore"]:
                land.setdefault(m["species"], []).append(os.path.basename(p)[:-5].replace("_", " ") + " (in deep water: not yet met)")
            else:
                land.setdefault(m["species"], []).append(os.path.basename(p)[:-5].replace("_", " "))
    for b, ms in wild["also"].items():
        for m in ms:
            land.setdefault(m["species"], []).append(b.replace("_", " "))
    for f, v in fac.items():
        for role in ("guard", "lair", "boss"):
            for s in v.get(role, []) + [q for b in v.get("biome_swap", {}).values() for q in b.get(role, [])]:
                dung.setdefault(s, []).append("%s %s" % (f.replace("_", " "), role))
    for q in wild["rare"]:
        land.setdefault(q["species"], []).append("anywhere (rare)")
    rows, tally = [], {"own": 0, "stiff": 0, "undrawn": 0, "never": 0}
    for s, v in sp.items():
        if s in OWN_BODY:
            before = OWN_BODY[s]
            tally["own" if "its own" in before else ("never" if before.startswith("nothing") else "stiff")] += 1
        elif s in dung:
            before = "**fought unseen**: site dungeons fielded it, nothing drew it"
            tally["undrawn"] += 1
        else:
            before = "nothing: never fielded"
            tally["never"] += 1
        cid = ALIAS.get(s, s)
        path = os.path.join(ROOT, "data/creatures", cid + ".json")
        if os.path.exists(path):
            c = json.load(open(path, encoding="utf8"))
            looks = ["ragged", "mailed"] if cid == "skeleton_risen" else list(c.get("coats", {}))
            lead = c.get("leader")
            now = ", ".join(("**%s**" % q if q == lead else q) for q in looks)
            size = "%.1f m" % c["stature"]["height"] if "stature" in c else ""
        else:
            now, size = "none", ""
        where = "; ".join(sorted(set(land.get(s, [])), key=land.get(s, []).index)) or "-"
        dg = "; ".join(dict.fromkeys(dung.get(s, []))) or "-"
        rows.append((v.get("family", ""), th.get(s, {}).get("name", s), s, size, before, now, where, dg))
    out = ["# The monsters: who is met, and where", "",
           "Written by `tools/creatures/roster_doc.py` from the data; do not edit by hand.", "",
           "Before this work (2026-12-21), of %d species a player met **%d** in a moving body of their own (wolf, giant spider, skeleton), **%d** as a stiff" % (len(rows), tally["own"], tally["stiff"]),
           "one-pose voxel figure, and **%d were fought without being seen**: the site dungeons fielded them by name and nothing drew them" % tally["undrawn"],
           "(`DungeonBestiary._build_visuals` skipped any species its six-entry rig builder did not know). The other **%d** were in no" % tally["never"],
           "live place at all, because nothing read the biomes' `monsters[]` rows.", "",
           "Now each has a figure of its own with twelve clips. The open country holds lairs of the biome's own rows (`game/ai/wild_monsters.gd`,", "region on), and the dungeons draw what they field. A look in bold is the leader's.", ""]
    for fam in dict.fromkeys(q[0] for q in rows):
        out += ["## " + fam.capitalize(), "", "| Species | Stands | Before | Looks now | In the open country | In dungeons |", "| --- | --- | --- | --- | --- | --- |"]
        out += ["| %s `%s` | %s | %s | %s | %s | %s |" % q[1:] for q in rows if q[0] == fam]
        out.append("")
    with open(os.path.join(ROOT, "docs/prod/creatures/ROSTER.md"), "w", encoding="utf8", newline="\n") as f:
        f.write("\n".join(out))
    print(tally, len(rows))


if __name__ == "__main__":
    main()
