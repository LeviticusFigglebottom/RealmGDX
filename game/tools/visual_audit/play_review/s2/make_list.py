"""The one list of what the PC looks at in stage S2, written from the scripts beside this file: docs/cloud/S2_LOOK.md.

python -I game/tools/visual_audit/play_review/s2/make_list.py      (from the repository's root)
"""
import glob
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "../../../../.."))
PARTS = [("a", "People and the first hour"), ("b", "Towns, their keepers and trades"), ("c", "Pages"), ("d", "Dungeons: the mouths"),
         ("e", "Magic"), ("f", "War, siege and crowns"), ("g", "Trades, home, land and rule"), ("h", "Great quest scenes"),
         ("i", "Roads and wild country"), ("j", "The second theme")]
PLACE = re.compile(r"^(at|go|find|use|talk|scene|town|mouth|country|ride|land|walk|siege|tosiege|click|stage) ?(.*)")


def rows(path):
    lines = open(path, encoding="utf8").read().splitlines()
    args = lines[0][2:].strip() if lines and lines[0].startswith("#!") else ""
    title = next((l[2:] for l in lines[1:3] if l.startswith("# ")), "")
    hour, where, note, out = ("title" if "menu=1" in args else "15"), "", "", []
    for l in lines:
        w = l.split()
        if not w or l.startswith("#"):
            continue
        if w[0] in ("till", "hour"):
            hour = w[1]
        elif w[0] == "night":
            hour = "morning"
        elif w[0] == "hours":
            hour = "+%s h" % w[1]
        elif w[0] == "note":
            note = l[5:]
        elif w[0] in ("shot", "film", "screen"):
            name = w[1] if w[0] != "screen" else w[2]
            film = " (film of %s)" % w[2] if w[0] == "film" else ""
            out.append((name, "key " + w[1] if w[0] == "screen" else where, hour, note + film))
            note = ""
        elif w[0] == "keepers":
            out.append((w[3] + "_NN_trade", "town " + w[1], hour,
                        "each open house's keeper at the door, then the card (up to %s houses)" % w[2]))
        elif PLACE.match(l):
            where = l
    return args, title, out


def main():
    o = ["# S2: what the PC looks at", "",
         "Everything the cloud lanes built was only ever seen headless. This is every \"the PC must look at\" list of their",
         "STATUS files and of `z/PHOTOS.md` in one, in the order it is photographed. The table is written from the scripts",
         "(`python -I game/tools/visual_audit/play_review/s2/make_list.py`): what is not here is not photographed.", "",
         "One script is one start of the game of under five minutes:",
         "`godot --path game --script res://tools/visual_audit/play_review.gd -- script=res://tools/visual_audit/play_review/s2/<name>.txt out=<dir>`",
         "(`dry=1` with `--headless`: every step, prompt and card in the log, no pictures). \"Where\" is the script's own command:",
         "`at x z looking-at-x z`, `use x z words of the prompt`, `scene line stage`; metres of the valley.", ""]
    total = starts = 0
    for k, head in PARTS:
        fs = sorted(glob.glob(os.path.join(HERE, k + "*.txt")))
        if not fs:
            continue
        o += ["## " + head, ""]
        for f in fs:
            args, title, rs = rows(f)
            total += len(rs)
            starts += 1
            o += ["### `%s` %s" % (os.path.basename(f)[:-4], title), "", "Start: `%s`" % args, "",
                  "| picture | where | hour | what it has to show |", "|---|---|---|---|"]
            o += ["| %s | %s | %s | %s |" % tuple(str(c).replace("|", " / ") for c in r) for r in rs]
            o.append("")
    o += ["## By the other tools", "",
          "- **Dungeons by kind** (`dungeon_kind_frames.gd`, region on, seed 1): all 25 kinds, up to three a start: entry, hall, fight, trap, loot, pool, boss, way out.",
          "- **Bosses** (the same tool, `shots=bossface`): each kind's boss from the hero's own lens: wind-ups at full health, then in its later phases.",
          "- **The six hand-made ones**, once their branch is in the tree: `kinds=<id> shots=entry,hall,fight,loot,boss,out rows`; the twenty views that must work are in `db/HANDMADE.md`.",
          "- **Scripts that were there before**, run as they are: solo, caught, siege, plot, roads, places, villains.", "",
          "## Not photographed by any script", "",
          "- The pad's own lists (`t/CONTROLS_PAD.md`, `t/REACH_B9.md` 1 to 5 and 8): they need a pad in the hand.",
          "- An old playtest's save on the shelf (`t/REACH_B9.md` 9): needs the fixture unpacked by hand.",
          "- Set pieces that wait for days of the war (`w/reach/war.md` 5 and 7: about 82 days in), and the fair and the hanging unless their day falls so.",
          "- The perks' own effects (`sk/reach/*`): numbers, proved by tests; only the choice card is photographed.",
          "- The twelve new entrance pieces side by side (`db/KINDS.md` 1): `site_entrance_frames.gd`, no window needed.",
          "- What `y/ONWARD.md` asks: on a branch that is not in the tree this list was made on.", "",
          "%d pictures and films in %d starts by script, besides the kinds, the bosses and the older scripts." % (total, starts), ""]
    open(os.path.join(ROOT, "docs/cloud/S2_LOOK.md"), "w", encoding="utf8", newline="\n").write("\n".join(o))
    print(o[-2])


main()
