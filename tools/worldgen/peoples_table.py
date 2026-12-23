"""The table of peoples and houses out of peoples_table.gd's out= file: for each kind of business what every people has of it.

    python -I -B tools/worldgen/peoples_table.py peoples.json [--inside]

A cell: OWN  the kind stands in a body only this people builds
        x N  the body is shared by N peoples
        -    no place of this people had one
and with a small letter behind it where the body was grown and measured (HouseRoom): c cramped, d a doorway one cannot walk
through, n no room at all. --inside lists those bodies, the worst first.
"""
import collections
import json
import sys

DOOR_M, CLEAR_M, ROOM_M2 = 0.9, 2.0, 12.0


def fault(inside):
    """'' when a player can walk in and turn round, else the letter of the worst fault. None when it was not measured."""
    if inside is None:
        return None
    if not inside:
        return "n"
    if inside["door_m"] < DOOR_M:
        return "d"
    return "c" if inside["clear_m"] < CLEAR_M or inside["room_m2"] < ROOM_M2 else ""


def table(data):
    """-> peoples, {kind: {people: set of bodies}}, {body: set of peoples}, {people|body: fault}"""
    peoples, kinds, users = [], collections.defaultdict(lambda: collections.defaultdict(set)), collections.defaultdict(set)
    for p in data["places"]:
        if p["people"] not in peoples:
            peoples.append(p["people"])
        for key in p["types"]:
            kind, body = key.split(">")
            kinds[kind][p["people"]].add(body)
            users[body].add(p["people"])
    faults = {k: fault(v.get("inside")) for k, v in data.get("bodies", {}).items()}
    return peoples, kinds, users, faults


def main(argv):
    with open(argv[0], encoding="utf-8") as f:
        data = json.load(f)
    peoples, kinds, users, faults = table(data)
    print("%-20s" % "kind" + "".join("%-11s" % p[:10] for p in peoples))
    own = collections.Counter()
    for kind in sorted(kinds):
        row = "%-20s" % kind
        for p in peoples:
            bodies = kinds[kind].get(p)
            if not bodies:
                row += "%-11s" % "-"
                continue
            n = min(len(users[b]) for b in bodies)
            own[p] += n == 1
            letters = "".join(sorted({faults.get(p + "|" + b) or "" for b in bodies}))
            row += "%-11s" % (("OWN" if n == 1 else "x %d" % n) + (" " + letters if letters else ""))
        print(row)
    print("%-20s" % "own forms" + "".join("%-11d" % own[p] for p in peoples), "of %d kinds" % len(kinds))
    got = [v for v in faults.values() if v is not None]
    print("insides: %d measured, %d good, %s" % (len(got), got.count(""), dict(collections.Counter(v for v in got if v))))
    if "--inside" in argv:
        by_body = collections.defaultdict(list)
        for k, v in faults.items():
            if v:
                by_body[k.split("|")[1]].append((k.split("|")[0], v, data["bodies"][k]["inside"]))
        for body, rows in sorted(by_body.items(), key=lambda x: -len(x[1])):
            i = rows[0][2]
            print("  %-20s %2d peoples  %s  %s" % (body, len(rows), "".join(sorted({r[1] for r in rows})), "door %.2f clear %.2f room %.1f" % (i["door_m"], i["clear_m"], i["room_m2"]) if i else "no room"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
