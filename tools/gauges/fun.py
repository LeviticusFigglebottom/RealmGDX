#!/usr/bin/env python3
"""Gauge: fun, as far as numbers carry. A journey is played from New Journey by keys and its hours are counted.

    python3 tools/gauges/fun.py                          two players, two worlds, two seeds, two game days each (long: see results)
    python3 tools/gauges/fun.py --who goal --presets dark_age --seeds 5 --days 1
    python3 tools/gauges/fun.py --read out/fun/*.jsonl    count journals already played
    python3 tools/gauges/fun.py --self-test               the planted faults, played: a notice that repeats, a stretch with nothing (Godot)
    python3 tools/gauges/fun.py --self-test-count         a journal written by hand whose counts are known, and three faults planted in it (no Godot; CI)

The players are game/tests/gauges/fun_play.gd, over QA's hands and eyes (fun_qa_lib.gd, fun_eyes.gd). Godot is $GODOT, or
`godot` on the path. Exit 1 when a journey has a fault (FAULTS below); the table is printed either way.

PLAY TIME. A headless run has no clock on the wall. A minute of play is a minute of the game's own time in which the hero
walks at his true speed, fights, or stands; reading is time too: each word he has not read before takes 0.3 seconds (200
words a minute, at most 45 seconds a page) with the page left open, and the game's clock runs on meanwhile as it would.
Loading is left out. What the harness did for him (carried him past a hedge, opened a door) is "helped": it is not play,
it counts in no minute, and it is shown. Hours the game passes by itself (sleep, "until dusk", a trip) are "skipped".

MEASURES, one sentence each:
"""
import argparse
import collections
import datetime
import json
import os
import re
import statistics
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MEASURES = [
    ("first choice", "The first card, board or talk that shows two or more open options of different result (questions about the same person count as one, the way out as none)."),
    ("first choice that told", "The first such option he took after which his purse, pack, skill, errands, map or journal was not the same."),
    ("first danger", "The first moment a foe that means him harm stands within 15 m of him, or a wound from one (Ser Aldric's bouts do not count)."),
    ("first reward", "The first coin, thing or finished errand he got without his purse going down in the same moment."),
    ("first surprise", "The first notice, foe or fall that comes at least three seconds after his last key, in words he has not seen, and is neither the goal line's own step nor the end of an hour he chose to spend."),
    ("longest empty stretch", "The longest play time between two new things: a prompt, notice, spoken line, offer, place name, errand, mark, foe, wound or gain he has not had before (views of the land cannot be counted)."),
    ("empty hours", "How often an hour of the game's clock (75 seconds of play) went by awake without one new thing."),
    ("walking, reading, acting, waiting", "Each second of play is one of these: moving; a page or talk open; a foe on him, a swing or a key; none of them."),
    ("longest under one goal line", "The longest play time in which the goal line on the screen said the same (an errand he cannot do, or does not know how to)."),
    ("repeated lines an hour", "Lines spoken to him or in his hearing, word for word as one he heard before, for each hour of play."),
    ("repeated errands an hour", "Errands offered that are an earlier one with only the names changed (\"Bread for X\", \"Bread for Y\"), for each hour of play."),
    ("failures that lead on", "Of his falls, lost bouts and refused choices, those after which the game gave a new goal, errand, mark, rumour or journal line within a minute of play."),
    ("notices in ten minutes", "Notices on the screen for each ten minutes of the game's clock awake (QA's measure; its limit is 4), and the most in any ten; ten minutes of play are eight of the game's hours."),
]
__doc__ += "\n".join(f"  {a}: {b}" for a, b in MEASURES)

REPEAT_N, REPEAT_S = 4, 600.0        # the same notice this often within ten minutes of play
EMPTY_S = 180.0                      # three minutes of play (over two of the game's hours) with nothing new
HOUR_S = 75.0                        # an hour of the game's clock while he walks about (time.day_length_min 30)
CHOICE_S = 600.0
FAULTS = [
    f"the same notice {REPEAT_N} times or more within ten minutes of play",
    f"{EMPTY_S / 60:.0f} minutes of play or more with nothing new to see, decide or do",
    "no real choice in the first ten minutes of play",
]
PLAY = ("walking", "reading", "acting", "waiting")
WAY_OUT = re.compile(r"^(leave|close|cancel|farewell|back|later|no|not_now|told|topic:menu)\b|close|\[esc\]|farewell", re.I)
ASKING = re.compile(r"^(topic|people|person|about|look|read|open_|peek|wares$)", re.I)
REFUSED = re.compile(r"cannot|can't|could not|not enough|no room|refus|shut|closed|nobody|nothing|too (poor|little|far|late|early)|you carry|asks \d|only (a|an|the)|come back|not now|won't|does not", re.I)


def norm(text):
    """The words without the speaker's name before them."""
    return re.sub(r"^[A-Z][\w' ]{0,40}: ", "", text).strip().lower()


def errand_kind(title):
    """'Bread for Zanaven' and 'Bread for Evunwyn' are one kind: every capitalised word after the first is a name."""
    w = title.split()
    return " ".join([w[0]] + ["_" if x[:1].isupper() else x for x in w[1:]]) if w else ""


def real_options(e):
    """The options of different result: each asking option is the same one (words), the way out is none."""
    out = set()
    for o in e["opts"]:
        key = o["id"] or o["text"]
        if not o["on"] or WAY_OUT.search(key):
            continue
        out.add("asking" if ASKING.search(key) else key)
    return out


def is_choice(e):
    return e["kind"] != "wait" and len(real_options(e)) >= 2


class Journey:
    def __init__(self, path):
        self.path = path
        rows = [json.loads(x) for x in open(path, encoding="utf-8") if x.strip().endswith("}")]
        self.head = next((r for r in rows if r["k"] == "head"), {})
        self.end = next((r for r in rows if r["k"] == "end"), None)
        self.began = any(r["k"] == "begin" for r in rows)
        self.rows = rows
        self.spans = [(r["t"] - r["s"], r["t"], r["cls"], r["m"], r["g0"], r["g"]) for r in rows if r["k"] == "span"]
        self.secs = collections.Counter()
        self.metres = collections.Counter()
        self._cum, total = [], 0.0
        for a, b, cls, m, _g0, _g in self.spans:
            self.secs[cls] += b - a
            self.metres[cls] += m
            self._cum.append((a, b, total, cls in PLAY))
            total += (b - a) if cls in PLAY else 0.0
        self.play = total
        self.skipped = sum(r["min"] for r in rows if r["k"] == "skip" and "inn" not in r["doing"])
        self.awake = max(1, (rows[-1]["g"] if rows else 0) - self.skipped)
        self._i = 0
        for r in rows:
            r["p"] = self._at(r["t"])
        self.spars, came = [], 0.0
        for r in rows:                                   # from the word with Ser Aldric to six seconds after the bout
            if r["k"] == "to_aldric":
                came = r["t"]
            elif r["k"] == "fight" and r.get("spar"):
                self.spars.append((came, r["t"] + 6))
        self.count()

    def _at(self, t):
        """Seconds of play at the journal's second t (rows come in order)."""
        while self._i < len(self._cum) - 1 and self._cum[self._i][1] < t:
            self._i += 1
        if not self._cum:
            return 0.0
        a, b, base, playing = self._cum[self._i]
        return base + (min(max(t - a, 0.0), b - a) if playing else 0.0)

    def of(self, *kinds):
        return [r for r in self.rows if r["k"] in kinds]

    def spar(self, r):
        """In Ser Aldric's bout: the journal says so itself; a journal from before it did has the driver's windows."""
        return r["spar"] if "spar" in r else any(a <= r["t"] <= b for a, b in self.spars)

    def count(self):
        first = {}

        def note(name, r, words):
            first.setdefault(name, (r["p"], r["g"], words))

        losses = [r["t"] for r in self.of("purse") if r["by"] < 0]
        steps = [r["t"] for r in self.of("goal", "quest")]
        seen, news, offer = set(), [], None
        lines = collections.Counter()
        self.repeated_lines, self.line_n = 0, 0
        kinds, self.repeated_errands, self.errand_n, had = collections.Counter(), 0, 0, set()
        notes = collections.defaultdict(list)
        self.choices, passed = 0, -99.0
        for r in self.rows:
            k = r["k"]
            words = r.get("text", "")
            new = None
            if k == "skip":
                passed = r["t"]
            if k in ("prompt", "place", "marker", "goal", "notice"):
                new = (k, norm(words))
            if k == "notice":
                notes[words].append(r["p"])
                if r["since_key"] >= 3.0 and new not in seen and r["t"] - passed > 10.0 and not any(abs(t - r["t"]) < 2.0 for t in steps):
                    note("first surprise", r, words)
            elif k == "line":
                t = norm(words)
                if t:
                    self.line_n += 1
                    lines[t] += 1
                    self.repeated_lines += lines[t] > 1
                    new = (k, t)
            elif k == "offer":
                offer = r
                new = (k, r["title"], tuple(sorted(real_options(r))))
                if is_choice(r):
                    self.choices += new not in seen
                    note("first choice", r, r["title"])
                    if r["title"] != "the arrival card":
                        note("first choice after the arrival card", r, r["title"])
            elif k == "outcome":
                if r["changed"] and offer is not None and is_choice(offer):
                    note("first choice that told", r, f"{r['card']}: {r['label'] or r['id']}")
            elif k == "danger" and not self.spar(r):
                new = (k, r["name"], r["t"])
                note("first danger", r, f"{r['name']}, {r['m']} m off")
                note("first surprise", r, r["name"])
            elif k == "hurt" and not self.spar(r):
                new = (k, r["t"])
                note("first danger", r, f"a wound, health {r['hp']}")
            elif k == "defeat":
                new = (k, r["t"])
            elif k == "gain" and r["what"] == "items" or k == "purse" and r["by"] > 0:
                new = (k, r["t"])
                if not any(abs(t - r["t"]) < 1.0 for t in losses):
                    note("first reward", r, f"{r['by']:g} copper" if k == "purse" else r["id"])
            elif k == "gain":
                new = (k, r["id"], r["t"])
            elif k == "quest":
                new = (k, r["id"], r["status"])
                if r["status"] == "completed":
                    note("first reward", r, "done: " + r["title"])
            elif k in ("road_choice", "read"):
                new = (k, r["t"])
            errands = [(o["id"][7:], o["text"].split(": ", 1)[-1]) for o in r["opts"] if o["id"].startswith("accept:")] if k == "offer" else []
            if k == "quest" and r["was"] == "" and not r["id"].startswith("orient"):
                errands.append((r["id"], r["title"]))
            for eid, title in errands:
                if eid not in had:
                    had.add(eid)
                    self.errand_n += 1
                    kinds[errand_kind(title)] += 1
                    self.repeated_errands += kinds[errand_kind(title)] > 1
            if new is not None and new not in seen:
                seen.add(new)
                news.append(r)
        self.first = first
        self.top_lines = lines.most_common(3)
        self.errand_kinds = kinds
        # the empty stretches: play time only, the hours of sleep left out; the hours of the clock beside it
        pts = [(0.0, 0, "the beginning")] + [(r["p"], r["g"], r["k"]) for r in news] + [(self.play, self.rows[-1]["g"] if self.rows else 0, "the end")]
        skips = [(r["g"], r["min"]) for r in self.of("skip")]
        self.gaps = []
        for (p0, g0, _), (p1, g1, what) in zip(pts, pts[1:]):
            slept = sum(m for g, m in skips if g0 < g <= g1)
            mid = [r for r in self.rows if p0 <= r["p"] <= p1]
            doing = collections.Counter()
            for a, b, cls, _m, _x, _y in self.spans:
                if cls in PLAY and mid and mid[0]["t"] < b <= mid[-1]["t"]:
                    doing[cls] += b - a
            self.gaps.append({"s": p1 - p0, "p": p0, "g0": g0, "g1": g1, "awake": g1 - g0 - slept, "ends": what, "doing": doing})
        self.empty = max(self.gaps, key=lambda x: x["s"])
        self.empty_hours = sum(int(x["s"] // HOUR_S) for x in self.gaps)
        # notices
        all_n = [r for r in self.of("notice")]
        self.notices = len(all_n)
        per = collections.Counter(r["g"] // 10 for r in all_n)
        self.notice_max = max(per.values(), default=0)
        self.notice_over = sum(1 for v in per.values() if v > 4)
        self.again = []
        for text, ps in notes.items():
            best = max((sum(1 for q in ps if p <= q <= p + REPEAT_S) for p in ps), default=0)
            self.again.append((best, len(ps), text))
        self.again.sort(reverse=True)
        self.fail()

    def fail(self):
        """Falls, lost bouts, refused choices and goals he could not do: told why, and led on?"""
        ways = [r for r in self.of("goal", "marker", "rumours", "journal") + [q for q in self.of("quest") if q["status"] == "active"]]
        out = []
        for r in self.rows:
            what = ""
            if r["k"] == "defeat":
                what = "lost a bout" if self.spar(r) else "fell"
            elif r["k"] == "outcome" and not r["changed"] and not ASKING.search(r["id"]) and REFUSED.search(r["said"]):
                what = "refused"
            elif r["k"] == "used" and not r["answered"] and not any(q["text"] != r["prompt"] and -1.0 <= q["t"] - r["t"] <= 0.2 for q in self.of("prompt")):
                what = "no answer to E"                  # (mounting a horse changes nothing but the words of the prompt)
            elif r["k"] == "quest" and r["status"] in ("failed", "moot"):
                what = "errand lost"
            elif r["k"] == "goal_stuck":
                what = "goal not to be done"
            if what:
                led = next((w for w in ways if 0 <= w["p"] - r["p"] <= 60.0 and w["t"] > r["t"] - 1.0), None)
                out.append((what, led is not None, r))
        self.failures = out

    # ------------------------------------------------------------------ what is wrong with it

    def faults(self):
        out = []
        for best, _n, text in self.again:
            if best >= REPEAT_N:
                out.append(f"the same notice {best} times within ten minutes of play: \"{text[:80]}\"")
        if self.empty["s"] >= EMPTY_S:
            e = self.empty
            doing = ", ".join(f"{k} {v / 60:.1f}" for k, v in e["doing"].most_common(2))
            out.append(f"nothing new for {e['s'] / 60:.1f} minutes of play ({max(0, e['awake']) / 60:.1f} h of the clock), from {clock(self, e['g0'])}, {e['p'] / 60:.0f} min in ({doing})")
        c = self.first.get("first choice")
        if c is None and self.play >= CHOICE_S or c and c[0] > CHOICE_S:
            out.append("no real choice in the first ten minutes of play")
        return out


def clock(j, g):
    b = next((r["clock"] for r in j.rows if r["k"] == "begin"), "d1 15:00")
    h, m = b.split()[1].split(":")
    t = int(h) * 60 + int(m) + g
    return f"day {t // 1440 + 1} {t // 60 % 24:02d}:{t % 60:02d}"


def when(j, name):
    f = j.first.get(name)
    return f"{f[0] / 60:.1f} / {f[1]}" if f else "never"


def table(js):
    """One column a journey."""
    names = [f"{j.head.get('who')} {j.head.get('preset')} {j.head.get('seed')}" for j in js]
    rows = [["minutes of play"] + [f"{j.play / 60:.0f}" for j in js],
            ["game hours, awake + skipped"] + [f"{j.awake / 60:.0f} + {j.skipped / 60:.0f}" for j in js]]
    for n in ("first choice", "first choice after the arrival card", "first choice that told", "first danger", "first reward", "first surprise"):
        rows.append([n + " (min of play / game min)"] + [when(j, n) for j in js])
    rows.append(["longest empty stretch, min of play"] + [f"{j.empty['s'] / 60:.1f}" for j in js])
    rows.append(["empty hours of the clock, of all awake"] + [f"{j.empty_hours} of {j.play / HOUR_S:.0f}" for j in js])
    rows.append(["longest under one goal line, min of play"] + [f"{goal_still(j)[0] / 60:.0f}" for j in js])
    rows.append(["different real choices offered an hour of play"] + [f"{j.choices / (j.play / 3600):.0f}" for j in js])
    for c in PLAY:
        rows.append([c] + [f"{100 * j.secs[c] / max(1, j.play):.0f}%" for j in js])
    rows.append(["lines heard; repeated an hour of play"] + [f"{j.line_n}; {j.repeated_lines / (j.play / 3600):.0f}" for j in js])
    rows.append(["errands seen; repeated an hour of play"] + [f"{j.errand_n}; {j.repeated_errands / (j.play / 3600):.1f}" for j in js])
    rows.append(["failures; led on"] + [f"{len(j.failures)}; {sum(1 for f in j.failures if f[1])}" for j in js])
    rows.append(["falls; led on"] + [(lambda d: f"{len(d)}; {sum(1 for f in d if f[1])}")([f for f in j.failures if f[0] == "fell"]) for j in js])
    rows.append(["notices in ten game minutes awake: mean; most; tens over 4"] + [f"{10 * j.notices / j.awake:.2f}; {j.notice_max}; {j.notice_over}" for j in js])
    rows.append(["notices in ten minutes of play"] + [f"{600 * j.notices / max(1, j.play):.0f}" for j in js])
    rows.append(["same notice most often in ten min of play"] + [f"{j.again[0][0] if j.again else 0}" for j in js])
    rows.append(["not play: helped, minutes; times"] + [f"{j.secs['helped'] / 60:.1f}; {len(j.of('helped'))}" for j in js])
    rows.append(["on foot by keys, km; speed m/s"] + [f"{j.metres['walking'] / 1000:.1f}; {j.metres['walking'] / max(1, j.secs['walking']):.1f}" for j in js])
    rows.append(["script errors; run complete"] + [f"{j.end['errors'] if j.end else '?'}; {'yes' if j.end else 'NO'}" for j in js])
    if len(js) > 1:
        names.append("least to most")
        for r in rows:
            cells = [[float(x) for x in re.findall(r"\d+\.?\d*", c)] for c in r[1:]]
            few = [c for c in cells if c]                      # "never" is said, not counted
            r.append("; ".join(f"{min(c[i] for c in few):g} to {max(c[i] for c in few):g}" for i in range(min(map(len, few)))) + (f"; never {len(cells) - len(few)}" if len(few) < len(cells) else "") if few else "never")
    out = ["| | " + " | ".join(names) + " |", "|---|" + "---|" * len(names)]
    return "\n".join(out + ["| " + " | ".join(r) + " |" for r in rows])


def goal_still(j):
    """The longest play time with one and the same goal line on the screen, and that line."""
    g = [(r["p"], r["text"]) for r in j.of("goal")] + [(j.play, "")]
    return max(((b[0] - a[0], a[1]) for a, b in zip(g, g[1:])), default=(0.0, ""))


def alike(js):
    """How much of what one journey showed him the other showed too, word for word (names of people and towns are words too)."""
    def words(j):
        return {norm(r["text"]) for r in j.of("prompt", "notice", "line", "goal")} - {""}

    out = ["\n**The same player twice: of all different prompts, notices, lines and goals the two journeys showed, so many were word for word in both**\n"]
    for i, a in enumerate(js):
        for b in js[i + 1:]:
            x, y = a.head, b.head
            if x["who"] == y["who"] and (x["preset"] == y["preset"]) != (x["seed"] == y["seed"]):
                s, t = words(a), words(b)
                what = "another world" if x["preset"] != y["preset"] else "another seed"
                out.append(f"- {what}: {x['who']}, {x['preset']} {x['seed']} and {y['preset']} {y['seed']}: {100 * len(s & t) / max(1, len(s | t)):.0f}% ({len(s & t)} of {len(s | t)})")
    return "\n".join(out) if len(out) > 1 else ""


def details(js):
    out = []
    for j in js:
        h = j.head
        out.append(f"\n**{h.get('who')}, {h.get('preset')}, seed {h.get('seed')}**\n")
        for n in ("first choice", "first choice after the arrival card", "first choice that told", "first danger", "first reward", "first surprise"):
            f = j.first.get(n)
            if f:
                out.append(f"- {n}: {clock(j, f[1])}, \"{f[2][:110]}\"")
        top = sorted(j.gaps, key=lambda x: -x["s"])[:3]
        out.append("- emptiest: " + "; ".join(f"{x['s'] / 60:.1f} min from {clock(j, x['g0'])} ({', '.join(f'{k} {v / 60:.1f}' for k, v in x['doing'].most_common(2))}), ended by a {x['ends']}" for x in top))
        out.append("- lines most repeated: " + "; ".join(f"{n}x \"{t[:70]}\"" for t, n in j.top_lines))
        out.append("- notices most repeated: " + "; ".join(f"{n}x \"{t[:70]}\"" for _b, n, t in sorted(j.again, key=lambda x: -x[1])[:3]))
        out.append(f"- the goal line that stood longest: {goal_still(j)[0] / 60:.0f} min, \"{goal_still(j)[1]}\"")
        rep = [f"{n}x \"{k}\"" for k, n in j.errand_kinds.most_common(4) if n > 1]
        out.append("- errands repeated: " + ("; ".join(rep) or "none"))
        f = collections.Counter((a, b) for a, b, _r in j.failures)
        out.append("- failures: " + ("; ".join(f"{a} {n}x, {'led on' if b else 'nothing after'}" for (a, b), n in f.most_common()) or "none"))
        for x in j.faults():
            out.append(f"- FAULT: {x}")
    return "\n".join(out)


def play(who, preset, seed, days, out, plant="", max_s=5400, fps=60):
    path = os.path.join(out, f"{who}_{preset}_{seed}{'_' + plant if plant else ''}.jsonl")
    if os.path.exists(path):
        os.remove(path)
    with tempfile.TemporaryDirectory(prefix="fun_") as home:
        cmd = [os.environ.get("GODOT", "godot"), "--headless", "--fixed-fps", str(fps), "--path", os.path.join(ROOT, "game"), "--script", "res://tests/gauges/fun_play.gd", "--",
               f"who={who}", f"preset={preset}", f"seed={seed}", f"days={days}", f"max_s={max_s}", f"plant={plant}", f"out={path}"]
        with open(path + ".log", "w", encoding="utf-8") as log:
            try:
                subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT, env=dict(os.environ, XDG_DATA_HOME=home), timeout=7200)
            except subprocess.TimeoutExpired:
                print(f"  {who} {preset} {seed}: stopped after two hours", file=sys.stderr)
    return path


def self_test(out):
    """The same twelve minutes three times: clean, with a notice that repeats, with a stretch in which nothing is offered.

    The clean run must not name what is planted in the others. It may name a notice the game itself repeats: on 022f03905
    "The notice is yours. It is written in your journal." comes five times in ten minutes, which is a finding, not a slip.
    """
    want = {"": None, "repeat": "the same notice", "empty": "nothing new for"}
    ok = True
    for plant, words in want.items():
        j = Journey(play("goal", "old_empire", 11, 1, out, plant, max_s=700))
        named = [f for f in j.faults() if (words or "") in f]
        if plant == "":
            good = j.began and j.end is not None and not [f for f in j.faults() if "planted crier" in f or want["empty"] in f]
        else:
            good = j.end is not None and any("planted crier" in f for f in named) if plant == "repeat" else j.end is not None and bool(named)
        ok &= good
        print(f"{'OK  ' if good else 'MISS'} planted: {plant or 'nothing'} -> {named or 'no fault named'}")
    return ok


def hand_journal(plant=""):
    """Twenty minutes of play written by hand: one new thing a minute, and of each measure a number known beforehand."""
    rows, t = [], 0.0

    def ev(k, at=None, **d):
        rows.append({"k": k, "t": round(t if at is None else at, 1), "g": int((t if at is None else at) * 60 / HOUR_S), **d})

    def span(cls, s, m=0.0):
        nonlocal t
        g0 = int(t * 60 / HOUR_S)
        t += s
        ev("span", cls=cls, s=s, m=m, g0=g0)

    def two(a, b, title="a card"):
        ev("offer", kind="card", title=title, opts=[{"id": a, "text": a, "on": True}, {"id": b, "text": b, "on": True}, {"id": "leave", "text": "Leave", "on": True}])

    ev("head", who="hand", preset="paper", seed=1)
    ev("begin", clock="d1 15:00")
    for i in range(20):
        if i == 1 and plant != "no_choice":
            two("wares", "topic:people", "only questions")                     # one kind of asking: no choice
            two("help", "refuse")
        if i == 2:
            ev("outcome", card="a card", id="help", label="Help", changed=True, clock=0, said="")
        if i == 3:
            ev("notice", text="Goal: go on", ch="toast", since_key=9.0)        # the goal line's own step: no surprise
            ev("goal", text="Go on")
        if i == 4:
            ev("purse", by=-5, now=10)
            ev("gain", what="items", id="bread", by=1)                         # bought: no reward
        if i == 5:
            ev("notice", text="A bell rings.", ch="toast", since_key=30.0)
        if i == 6:
            ev("purse", by=7, now=17)
        if i == 7:
            ev("danger", name="Wolf", m=9, aggro=True)
        if i == 8:
            ev("defeat", plan="")
            ev("goal", t + 30, text="Get up and go on")
        if i == 15:
            ev("defeat", plan="")                                              # nothing after it
        if i in (9, 10):
            ev("line", who="A", text="Best harvest I can remember.", via="heard")
        if i in (11, 12):
            ev("offer", kind="board", title=f"board {i}", opts=[{"id": f"accept:{i}", "text": "Take: Bread for " + ("Ann" if i == 11 else "Bob"), "on": True}])
        if plant == "repeat" and i < 5:
            ev("notice", text="The planted crier says the same thing again.", ch="again", since_key=1.0)
        if not (plant == "empty" and 15 < i < 19):
            ev("prompt", text=f"[E] thing {i}")
        span("walking", 30.0, 90.0)
        span("reading", 12.0)
        span("acting", 6.0)
        span("waiting", 12.0)
        span("helped", 5.0)                                                    # no play: in no minute
    ev("end", errors=0)
    rows.sort(key=lambda r: r["t"])
    return rows


def self_test_count(out):
    """The counting by itself: known numbers must come out, and each planted fault must be named and no other."""
    ok = True
    for plant, words in {"": "", "repeat": "the same notice 5 times", "empty": "nothing new for 4.0 minutes of play (3.5 h of the clock), from day 2 04:00", "no_choice": "no real choice"}.items():
        path = os.path.join(out, f"hand_{plant or 'clean'}.jsonl")
        with open(path, "w", encoding="utf-8") as f:
            f.writelines(json.dumps(r) + "\n" for r in hand_journal(plant))
        j = Journey(path)
        faults = j.faults()
        good = len(faults) == (1 if plant else 0) and all(words in f for f in faults)
        if plant == "":
            got = {"play": round(j.play), "first choice": round(j.first["first choice"][0]), "words": j.first["first choice"][2], "told": round(j.first["first choice that told"][0]),
                   "danger": round(j.first["first danger"][0]), "reward": round(j.first["first reward"][0]), "surprise": j.first["first surprise"][2], "empty": round(j.empty["s"]),
                   "walking": round(j.secs["walking"]), "reading": round(j.secs["reading"]), "acting": round(j.secs["acting"]), "waiting": round(j.secs["waiting"]), "helped": round(j.secs["helped"]),
                   "lines repeated": j.repeated_lines, "errands": j.errand_n, "errands repeated": j.repeated_errands, "falls": [f[1] for f in j.failures], "notices": j.notices, "goal stood": round(goal_still(j)[0])}
            want = {"play": 1200, "first choice": 60, "words": "a card", "told": 120, "danger": 420, "reward": 360, "surprise": "A bell rings.", "empty": 60,
                    "walking": 600, "reading": 240, "acting": 120, "waiting": 240, "helped": 100, "lines repeated": 1, "errands": 2, "errands repeated": 1, "falls": [True, False], "notices": 2, "goal stood": 690}
            for k in want:
                if got[k] != want[k]:
                    good = False
                    print(f"MISS {k}: counted {got[k]}, written {want[k]}")
        ok &= good
        print(f"{'OK  ' if good else 'MISS'} by hand: {plant or 'nothing planted'} -> {faults or 'no fault named'}")
    return ok


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--who", default="goal,wander")
    a.add_argument("--presets", default="old_empire,dark_age")
    a.add_argument("--seeds", default="11,5")
    a.add_argument("--days", type=int, default=2)
    a.add_argument("--max-s", type=int, default=5400, help="stop a journey after so many seconds of play")
    a.add_argument("--fps", type=int, default=60, help="frames in a second of play; at 20 a journey is a third shorter, but his cuts and arrows miss: not for a result")
    a.add_argument("--out", default=os.path.join(tempfile.gettempdir(), "fun_gauge"))
    a.add_argument("--read", nargs="*")
    a.add_argument("--self-test", action="store_true")
    a.add_argument("--self-test-count", action="store_true")
    o = a.parse_args()
    os.makedirs(o.out, exist_ok=True)
    if o.self_test_count:
        with tempfile.TemporaryDirectory(prefix="fun_hand_") as d:
            return 0 if self_test_count(d) else 1
    if o.self_test:
        return 0 if self_test(o.out) else 1
    if o.read:
        paths = o.read
    else:
        paths = [play(w, p, s, o.days, o.out, max_s=o.max_s, fps=o.fps) for p in o.presets.split(",") for s in o.seeds.split(",") for w in o.who.split(",")]
    js = [Journey(p) for p in paths if os.path.exists(p)]
    js = [j for j in js if j.began]
    if not js:
        print("no journey was played: see the .log files in " + o.out)
        return 1
    sha = subprocess.run(["git", "-C", ROOT, "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()
    print(f"Commit {sha}, {datetime.date.today()}. Headless; nothing here judges the look, the sound or the frame rate.\n")
    print(table(js))
    print(details(js))
    print(alike(js))
    print("\nWhat each row means:\n\n" + "\n".join(f"- **{n}**: {d}" for n, d in MEASURES))
    print("\nA fault is: " + "; ".join(FAULTS) + ".")
    missing = len(paths) - len(js) + sum(1 for j in js if j.end is None)
    if missing:
        print(f"\n{missing} journeys did not come to their end.")
    return 1 if missing or any(j.faults() for j in js) else 0


if __name__ == "__main__":
    sys.exit(main())
