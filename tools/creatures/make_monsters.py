"""Writes the monsters (data/creatures/<species id>.json) from the body plans of monster_kit.py.

    python -I -B tools/creatures/make_monsters.py [id ...]     writes all, or the named
    python -I -B tools/creatures/make_monsters.py --check      writes nothing; exit 1 if a file on disk differs

Then bake: godot --headless --path game --script res://tools/creatures/bake_creatures.gd -- only=<id,...>
Species ids are those of data/monsters/species.json, so whatever asks the creature kit for that species has it.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import monster_kit as mk                                            # noqa: E402

OUT = os.path.join(HERE, "..", "..", "data", "creatures")
# what a blow rings on when it is not flesh
SURFACE = dict({q: "bone" for q in ("bone_dragon", "wendigo", "ash_ghoul")}, **{q: "stone" for q in ("stone_giant", "chalk_giant", "crystal_golem", "obsidian_golem", "kurgan_guardian", "magma_wyrm")},
               **{q: "wood" for q in ("leshy", "green_man", "rot_hulk", "vine_horror", "scarecrow_thing", "mimic", "shrieker", "myconid")}, **{q: "metal" for q in ("barrow_wight", "draugr", "revenant_soldier")})
GROUPS = ["monsters_goblins", "monsters_dead", "monsters_beasts", "monsters_wild", "monsters_made", "monsters_folk"]


def every():
    out = {}
    for g in GROUPS:
        if os.path.exists(os.path.join(HERE, g + ".py")):
            out.update(__import__(g).SPECIES)
    return out


def main():
    check = "--check" in sys.argv
    want = [a for a in sys.argv[1:] if not a.startswith("-")]
    sp = every()
    bad = 0
    for w in want:
        if w not in sp:
            print("no such monster: " + w)
            bad += 1
    for sid, make in sp.items():
        if want and sid not in want:
            continue
        d = make()
        mk.settle(d)
        d = mk.describe(d, d.spec(), SURFACE.get(sid, "flesh"))
        if len(d.get("clips", {})) > 16:
            print("%s: more than 16 clips" % sid)
            bad += 1
        text = mk.dump(d)
        json.loads(text)
        path = os.path.join(OUT, sid + ".json")
        if check:
            same = os.path.exists(path) and open(path, encoding="utf8", newline="").read().replace("\r\n", "\n") == text
            if not same:
                print("DIFFERS  " + sid)
                bad += 1
        else:
            with open(path, "w", encoding="utf8", newline="\n") as f:
                f.write(text)
    print("%d monsters %s" % (len(want) or len(sp), "checked" if check else "written"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
