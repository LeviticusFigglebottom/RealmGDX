#!/usr/bin/env python3
"""A blind dossier from one run of game/tests/pr/pr_play_blind.gd: what the player saw and heard, in the game's own words.

  python3 -I blind_dossier.py run.json out.md        exit 1 when a world's title or its sentence of New Journey stands in it

No judgement goes in: every world is cut by the same rules. The arrival card, what stands in the square, the board, the stall, the errand, the purse and the
blows are always given. Of what people say about TALK words are given, of what the road, the screen and the pages say as much
as fits into MOST words; which lines, a fixed draw decides (what somebody says of himself and of trade comes last), so that no hand
chooses. A talk's answer is given whole, also where it repeats itself. A row already read is not given again.
"""
import hashlib, json, re, sys

MOST = 2500
TALK = 1000                     # fewer when the rest that is always given is long
FORBIDDEN = ["Old Empire", "Dark Age", "Free Cities", "Frontier Colonies", "Shattered Provinces", "Wide Country", "daggerfall", "preset",
             "One vast realm rules", "Few hearths are left", "Rich trading cities", "Young settlements cut", "A dozen feuding", "A wide land thick"]
CHROME = re.compile(r"^(Leave|Close|Not now|Q / E.*|‹.*|›.*|Pages|Active \(.*|Settled \(.*|Full|Light|None|HINTS|All Entries|Clear|Inventory|Map|Market|Crafting|Chronicle|Realm >|"
                    r"Chronicle Book|Worldline|Realm Ledger|World Codex|I+V?\. .*|Drop a pin|Survey from here|Your pack|For sale|Danger|Resource|Shelter|Look at a thing.*)$")
ASK = {"ruler": "of the rulers", "rumours": "for news", "town": "how things are", "work": "for work", "prices": "of trade", "self": "about themselves"}
KEYS = [("ruler", "ruler"), ("rumour", "rumours"), ("how are things", "town"), ("work", "work"), ("trade", "prices"), ("price", "prices"), ("yourself", "self"), ("about you", "self")]
SPOKEN = {"opening": 0, "ruler": 0, "rumours": 0, "town": 0, "work": 0, "heard": 0, "prices": 1, "self": 2}      # drawn first .. last
LOOSE = {"road", "notice", "page", "wares"}


def words(t):
    return len(t.split())


def rows(run):
    out, seen, n = [], set(), {}
    group = [0]
    pages = {"The journal": 8, "The chronicle book": 10, "The chronicle": 8, "The map": 8}

    def new(parts, cap=99, cut=230):
        got = []
        for x in parts:
            x = x.strip()
            if not x or CHROME.match(x) or (x in seen and len(x) > 18):
                continue
            seen.add(x)
            got.append(x if len(x) <= cut else x[:cut].rsplit(" ", 1)[0] + " ...")
            if len(got) >= cap:
                break
        return got

    fight = None
    board = set()
    for e in run["log"]:
        if e["text"].startswith("You wait "):
            continue
        k, src, t, day, at = e["kind"], e["src"], e["text"], e["day"], e["at"]
        add = lambda tag, line: out.append({"day": day, "at": at, "tag": tag, "line": line, "group": group[0]})
        if k == "card":
            parts = t.split(" | ")
            if src in pages:
                got = new(parts, pages[src], 160)
                if got:
                    add("page", "%s: %s" % (src, " · ".join(got)))
            elif src.startswith("In the square"):
                got = new(parts, 99, 400)
                if got:
                    add("act", "%s: %s" % (src.replace("[@interact] ", ""), " · ".join(got)))
            elif src == "The wares":
                if day == 1:
                    add("wares", "The wares: " + parts[-1])
            elif src == "A market stall":
                got = [x for x in parts if re.search(r"\d+ (copper|coin)", x) and re.match(r"(Buy|\d+ copper a measure)", x)] + new([x for x in parts if re.match(r"(Deals|.*busy|Sold out|Nobody|.*dear)", x)])
                add("card", "%s (%s): %s" % (src, parts[0], " · ".join(got)))
            elif src == "The notice board":
                still, got, skip = [], [], False
                for x in parts[1:]:
                    if skip:
                        skip = False
                        continue
                    if x.startswith(("Take on: ", "Accepted: ", "Hand in: ")) and x.split(": ", 1)[1] in board:
                        still.append(x)
                        skip = True
                        continue
                    if x.startswith("Take on: "):
                        board.add(x.split(": ", 1)[1])
                    got += new([x], 1, 420) if x not in ("Today.", "Tomorrow.") else [x]
                add("card", "The notice board: %s%s" % (" · ".join(got), " · Hanging still: " + "; ".join(still) if still else ""))
            elif src == "The Sunken Flagon":
                got = new([x for x in parts if "copper" in x])
                if got:
                    add("card", "%s: %s" % (src, " · ".join(got)))
            else:
                road = src.startswith("On the road") or src == "Then"
                if src != "Then":
                    group[0] += 1
                mine = src.startswith("My errand")             # what he answered stands below it; the other answers are left out
                got = new(parts, 9 if road else 3 if mine else 40, 420 if mine else 600)
                if got:
                    add("road" if road else "card", "%s: %s" % (src.replace("[@interact] ", ""), " · ".join(got)))
        elif k == "said":
            m = re.match(r"\[I asked: (.*?)\] ?(.*)", t)
            tag, body = "opening", t
            if m:
                q = m.group(1).lower()
                tag = next((v for w, v in KEYS if w in q), "work")
                body = m.group(2)
            body = re.sub(r"^› ?[^?.]*[?.] ?", "", body)
            if body:
                add(tag, "%s%s: \"%s\"" % (src, ", asked " + ASK[tag] if tag in ASK else "", body))
        elif k == "heard":
            for x in new([t]):
                add("heard", "Overheard, %s: \"%s\"" % (src, x))
        elif k == "notice":
            for x in new([t]):
                add("notice", "The screen: \"%s\"" % x)
        elif k == "goal":
            for x in new([t]):
                add("notice", "I am told to: \"%s\"" % x)
        elif k == "place":
            for x in new(["The place's name: " + t.split(",")[0]]):
                add("notice", x)
        elif k == "prompt":
            if n.get(("p", day), 0) < 0:
                add("hint", t)
        elif k == "hurt":
            if fight and fight["at"][:4] == at[:4] and fight["who"] == src:
                fight["n"] += int(t)
                fight["row"]["line"] = "I was hurt%s: %d health." % (" (near me: %s)" % src if src else "", fight["n"])
            else:
                add("act", "I was hurt%s: %s health." % (" (near me: %s)" % src if src else "", t))
                fight = {"at": at, "who": src, "n": int(t), "row": out[-1]}
        elif k == "foe":
            for x in new([t]):
                add("act", "Before me: %s" % x)
        elif k == "purse":
            add("act", "Purse %s." % t)
        elif k == "state":
            add("act", t)
        elif k == "act":
            if t.startswith("What stands on my screen"):
                got = new(t.split(": ", 1)[1].split(" | "), 14)
                add("act", "On my screen: " + " · ".join(got))
            elif t.startswith("I answered"):
                add("act" if out and out[-1]["line"].startswith("Purse") else "road", t)      # what he paid for is always told
            else:
                add("act", t.replace("[@interact] ", ""))
    return out


def main():
    run = json.load(open(sys.argv[1], encoding="utf-8"))
    rs = rows(run)
    draw = lambda r: hashlib.sha1(r["line"].encode()).hexdigest()
    total = sum(words(r["line"]) for r in rs if r["tag"] not in SPOKEN and r["tag"] not in LOOSE)
    spoken = 0
    talk = min(TALK, MOST - total)
    for r in sorted((r for r in rs if r["tag"] in SPOKEN), key=lambda r: (SPOKEN[r["tag"]], draw(r))):
        r["gone"] = spoken >= talk
        spoken += 0 if r["gone"] else words(r["line"])
    total += spoken
    loose = {}
    for r in rs:
        if r["tag"] in LOOSE:
            loose.setdefault(r["group"] if r["tag"] == "road" else r["line"], []).append(r)
    for rows_ in sorted(loose.values(), key=lambda g: draw(g[0])):
        n = sum(words(r["line"]) for r in rows_)
        gone = total + n > MOST
        total += 0 if gone else n
        for r in rows_:
            r["gone"] = gone
    out, day, at = ["A traveller's three days", "", "Everything below stood on the screen or was said in the traveller's hearing, in order. It is cut to length by a draw: not every talk and not every sign is here."], 0, ""
    for r in rs:
        if r.get("gone"):
            continue
        if r["day"] != day:
            day, at = r["day"], ""
            out += ["", "## Day %d" % day if day < 4 else "## The morning after", ""]
        out.append("- %s%s" % (r["at"] + " " if r["at"] != at else "", r["line"]))
        at = r["at"]
    text = "\n".join(out) + "\n"
    bad = [w for w in FORBIDDEN if w.lower() in text.lower()]
    open(sys.argv[2], "w", encoding="utf-8").write(text)
    print("%s: %d words, %d of %d lines let go%s" % (sys.argv[2], words(text), sum(1 for r in rs if r.get("gone")), len(rs), "; TELLS: %s" % bad if bad else ""))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
