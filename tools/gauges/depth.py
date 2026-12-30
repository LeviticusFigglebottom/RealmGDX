#!/usr/bin/env python3
"""Gauge: depth. How many real decisions each system offers in the walked valley, and what is left of them a week later.

    python3 tools/gauges/depth.py                      every point of the valley (four to five hours for one Godot, see below)
    python3 tools/gauges/depth.py --jobs 2 --keep DIR  the same with two Godots at once (4.4 GB each)
                                                       (the same command again takes up a run that was stopped)
    python3 tools/gauges/depth.py --only 'home:|law:'  only the points whose id matches (two minutes, and 20 s a choice)
    python3 tools/gauges/depth.py --from DIR           no run: the tables again from the files of an earlier one (--keep DIR)
    python3 tools/gauges/depth.py --roles              what a bystander, a servant and a lord can do in each world event
    python3 tools/gauges/depth.py --self-test          the planted faults (some minutes)
    python3 tools/gauges/depth.py --self-test --no-godot   those that need no Godot (seconds; data_tools_ci.sh runs these)

The walked half is game/tests/gauges/depth_choices.gd: New Journey by its buttons, then every card, talk, shop and page
the keys open. Each choice is taken from the same saved and restored start, seven game days run on, and the whole save
and the Chronicle are compared with a run that opened the same card and left. It is long because every choice needs its
own restore (8 s) and its own week (6 s; at war 150 s), and there are some hundreds. GODOT names the program to run Godot with.
Exit 1 when two runs that do nothing differ in more than the masked rows, when a restore is not the saved start, when a
point of the walk was in no half, or when an anchor of --roles is gone.
Every Godot run has its own user folder, which is removed after it.
"""
import argparse
import collections
import concurrent.futures
import datetime
import json
import os
import re
import subprocess
import sys
import tempfile
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import depth_roles

ROOT = depth_roles.ROOT
SCRIPT = "res://tests/gauges/depth_choices.gd"
RESULTS = os.path.join(ROOT, "tools", "gauges", "results", "depth.md")
MARK = "## The tables (written by `depth.py --write`)"
CROWN = "great"         # the card of "Rule a Realm" the lord begins with
WAR_SEED = 9            # A Land at War that has foreign hosts in the field on its first day; at seed 11 the walked valley saw none in 60 days
LORD = r"war_council|faction_hall|lord:|court|assize|counting|open_council|warband|drill|arrival:"

# Disruptions: walk -> what is done to the town, and after how many days its cards are read again. The siege is laid in a
# world at war, where a week took ten times as long to pass (150 s against 15): it is followed for a week.
DISRUPT = {"variants": (["calm", "night", "no coin", "wanted", "fire"], [0, 7, 28]), "wartime": (["calm", "siege"], [0, 7])}
WALKS = ["traveller", "variants", "lord", "siege", "wartime"]

# Rows that are no part of the world: counters of the save itself, clocks and places of the player's body, words that wait
# to be spoken and sounds that were heard, the picture of where he has stood, the practice of walking up, the order two cries of one day are cried in,
# (and whether the board has cried a closed notice yet: at war two idle weeks differ by one notice there),
# the stamp of when a thing was last looked at, the people's copy of the purse.
MASK = re.compile(r"client_seq|/seq$|next_\w*seq|checksum|state_hash|_ms(/|$)|/clock/|pos_mm|/yaw|/barks/|store/rev$|store/_dirty|"
                  r"map_knowledge|fog_cells|(xp|level)/scouting|skill_book/total_xp|notice_feed|autosave|CHRON/hash|\$i64|walked_mm|"
                  r"(audio|vfx|caption)_log/|last_(badge|cue|summary)_by_|(decree|plot)_mode$|valley_craft/mode$|"      # sound, pictures and what page a card was on
                  r"needs(_sim)?/(body_temp_c|cold|wetness|stamina_regen_mult)$|store/_(arrival|serial|tag_index)|wild_encounters/last_min|"      # rain on the coat, counters
                  r"board/(proclamations|_open_seen|_seen_closed)|stride:|xp/athletics|valley_surfaces/tick|journey/shops/.*/week$|"
                  r"store/schedule/|schedule_phase$|persons/\d+/(needs/\d+|mood)$|"                 # what somebody does and feels this minute
                  r"((^|/|_)tick(_i64)?|/day|_day|_days?_left|/date|/ms)$|persons/\d+/wealth")
# Records: what happened is written down. Alone they are not a change that lasts.
RECORD = re.compile(r"town_life/(biz/[^/]+/(done/|serial$)|parts/own/(serial|v)$)|rumours/told/|road_life/met/[^/]+/did|"
                    r"wild_places/(hunts|used|boons)/|_log(/|$)|journal|discovered_rumors|deed_history|deeds_log|/log/|history|line_memory|/seen|toasts|/notices?/|said|last_\w*(tick|day)|"
                    r"met_by|_by_encounter|investigation_notes|rest_count|skill_book/log|store/(events|info)/|people/log|dialogue/memor|codex|/count$|visits|KEYF|orientation|discovered|CHRON/players/.*cursor")
# Owner of a changed row, first match wins.
OWNERS = [
    ("purse", r"(^|/)(coin|coin_cp|purse|purse_cp)(/|$)|persons/\d+/coin|realm_collectors/slot|ledger/coin"),
    ("crime and law", r"valley_law|crime_page|warrant|bounty|crim_|/court|valley_court|infamy|sub_sims/stealth"),
    ("skills", r"sub_sims/combat|activity_stations_state/slots"),                   # practice at the ring, the stables and the trail
    ("home and land owned", r"property_deeds|valley_homes|homestead|manor|estate|stash"),
    ("buildings and ground", r"structure_states|voxel_hashes"),
    ("nature", r"farming_fishing"),
    ("quests and stories", r"^QDIR|quest|map_pins|valley_board|errand|stories|villains"),
    ("family", r"family|spouse|heir|/pets"),
    ("companions and band", r"war_band|warband|companion|retinue|sellsword|/party/"),
    ("mounts", r"mount|horse|saddle|stables"),
    ("people's minds", r"town_life/biz/[^/]+/friend"),
    ("standing", r"faction_ledger|standing|rank_verbs|reputation|/fame|renown|valley_council|faction_council"),
    ("skills", r"skill|/xp/|perk|weapon_skills|lessons|trade_skill"),
    ("body and needs", r"vitals|needs|hardship|disease|hunger|/hp|stamina|swim|wounds|buff|livelihoods"),
    ("shops and prices", r"valley_land/(glut|base_bp|sold)|valley_craft|shops|valley_surfaces|CHRON/prices|town_life|market|price|valley_economy"),
    ("pack and gear", r"^LDGR|item|inventory|loadout|gear"),
    ("roads and caravans", r"caravan|n_water|road_life|road_encounters|wild_encounters|wayside|CHRON/parties|rumours"),
    ("nature", r"wild_places|wilderness|^GATH|valley_land|valley_water|wildlife|ecology|LAIR"),
    ("people's minds", r"valley_people|dialogue|mood|opinion"),
    ("realm", r"^CHRON|politics|directive|siege|war_campaign|realm"),
    ("body and needs", r"journey/defeats"),
    ("magic", r"m9|spell|magic|arcane"),
    ("dungeon", r"^DUNG|barrow|site_dungeon"),
]
OWNERS = [(n, re.compile(p)) for n, p in OWNERS]
SMALL = {"purse", "pack and gear", "shops and prices", "skills"}      # what any purchase changes, and the practice of making it

# System of a moment: first match on "<point> <choices so far> <title>".
SYSTEMS = [
    ("talk", r"^(talk:|roadlife:|rumours:|arrival:|stories:past)|minstrel"),
    ("politics and decrees", r"realm_decrees|open_council|lord:(works|levy|notice)"),
    ("plots", r"realm_plots"),
    ("war", r"warband_muster|sellswords|war_council|muster_field"),
    ("crises (siege)", r"side:siege"),
    ("companions", r"^comp:|open_companions"),
    ("crime and law", r"^law:|lord:(court|stocks)|open_crime|guild_strongbox|villains:board"),
    ("standing and rank", r"faction_hall|assize_exchequer|grand_guild|road_patrol"),
    ("home", r"^home:|homestead|home_chest"),
    ("family", r"side:family"),
    ("mounts", r"mounts|rehost:smithy"),
    ("quests", r"deeds:board|open_journal"),
    ("skills", r"skills:|sparring_ring|open_character"),
    ("needs", r"^needs:|rest_wait|wayside:.*camp|valley:inn"),
    ("day labour", r"valley:(bakery|guard_tower)"),
    ("crafting", r"craft:|kitchen|wise_bench|open_crafting|valley:smith"),
    ("economy", r"counting_house|deeds:granary|land:buyer"),
    ("trade", r"deeds:stall|general_shop|armory|open_market|caravan:|theme"),
    ("nature and gathering", r"^land:|^places:|hunters|herbalist|side:water|wayside:"),
    ("travel", r"^travel:|open_travel|wayfarer"),
    ("faith", r"temple"),
]
SYSTEMS = [(n, re.compile(p)) for n, p in SYSTEMS]
HOME_OWNER = {"trade": "shops and prices", "crafting": "pack and gear", "home": "home and land owned", "family": "family", "needs": "body and needs",
              "skills": "skills", "crime and law": "crime and law", "standing and rank": "standing", "companions": "companions and band",
              "mounts": "mounts", "quests": "quests and stories", "war": "companions and band", "politics and decrees": "realm", "plots": "realm",
              "economy": "shops and prices", "crises (siege)": "realm", "nature and gathering": "nature", "talk": "people's minds"}
ASKED = ["trade", "crafting", "day labour", "home", "family", "needs", "skills", "crime and law", "standing and rank", "companions", "mounts",
         "magic", "combat", "quests", "dungeon", "war", "politics and decrees", "plots", "economy", "crises (siege)", "nature and gathering", "talk"]
WHY_NOT = {
    "magic": "the spell in hand is thrown by aim, not chosen on a card; no card or page of the walk offers one",
    "family": "the family's card did not open for a man without one; courting stands on a talk's card and is counted there",
    "companions": "the two who were asked show 'Take ... on' shut and nothing else; no other choice to try",
    "combat": "a fight is played with the mouse and the feet; the gauge has no hand for it",
    "dungeon": "below ground the key acts on rooms, not on cards; the gauge does not walk the levels",
}


def godot():
    return os.environ.get("GODOT") or os.path.expanduser("~/.cache/realmgdx-cloud/godot/godot")


def play(folder, tag, tries=8, **opts):
    """One walk: {tag: its rows}. A Godot that is stopped before its end (the machine ran out of memory) loses only the
    point it was at: the next one, `tag.2` and so on, takes up what is left. An earlier run's files in `folder` count.
    A walk that never came to its end keeps its cut last file, and faults() names it."""
    runs, skip = {}, []
    for n in range(1, tries + 1):
        name = tag + (f"-{n}" if n > 1 else "")
        out = os.path.join(folder, name + ".jsonl")
        if not os.path.exists(out):
            wait_for_memory(7680 if opts.get("start") == "war" else 5120)       # the world at war is heavier
            with open(os.path.join(folder, name + ".skip.json"), "w", encoding="utf-8") as f:
                json.dump(skip, f)
            with tempfile.TemporaryDirectory() as home:         # a user folder of its own
                env = dict(os.environ, XDG_DATA_HOME=home)
                cmd = [godot(), "--headless", "--fixed-fps", "60", "--path", os.path.join(ROOT, "game"), "--script", SCRIPT, "--", "out=" + out,
                       "mask=" + MASK.pattern, "skip=" + f.name] + [f"{k}={v}" for k, v in opts.items()]
                with open(os.path.join(folder, name + ".log"), "w") as log:
                    code = subprocess.run(cmd, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=4 * 3600).returncode
            if code:
                print(f"KILLED {name}: Godot was stopped by signal {-code}" if code < 0 else f"FAILED {name}: Godot left with {code}", file=sys.stderr, flush=True)
        rows = whole_points(load(out))
        runs[name] = rows
        if rows and not cut(rows):
            return runs
        skip += [done(r) for r in rows if r["kind"] in ("point", "disrupt")]
        print(f"CUT {name}: no end mark; {len(skip)} points are whole, the rest is walked again", file=sys.stderr, flush=True)
    return runs


def done(row):
    return row["point"] if row["kind"] == "point" else f"{row['what']} {row['days']}"


def cut(rows):
    return not rows or rows[-1]["kind"] != "end"


def wait_for_memory(need_mb):
    """One Godot of this gauge grows to 4.4 GB, at war to 7; started without that much free, it gets itself or a neighbour killed."""
    while os.path.exists("/proc/meminfo"):
        with open("/proc/meminfo", encoding="ascii") as f:
            if int(re.search(r"MemAvailable:\s+(\d+)", f.read()).group(1)) // 1024 > need_mb:
                return
        time.sleep(15)


def load(path):
    rows = []
    for line in open(path, encoding="utf-8", errors="replace") if os.path.exists(path) else ():
        try:
            rows.append(json.loads(line))
        except ValueError:                                      # the line it was writing when it was stopped
            break
    return rows


def whole_points(rows):
    """The rows of a stopped run without the point it was at: that one is not measured."""
    if cut(rows) and rows and rows[-1]["kind"] in ("point", "choice"):
        return [r for r in rows if r.get("point") != rows[-1]["point"]]
    return rows


# ------------------------------------------------------------------ reading a run

def shape(path):
    return re.sub(r"\d+", "N", path)


class Reader:
    def __init__(self, rows):
        self.noise = next((r for r in rows if r["kind"] == "noise"), {"same": {}, "idle": {}, "restore": {}})
        # What two more seconds of standing about change by themselves is no choice's doing.
        self.idle = {shape(k) for k in self.noise["idle"]}
        # Nor is what differs between two weeks in which nobody did anything (30 December 2026: a plea that opens only before the
        # first load, and one villager's hour). It stays a fault of the run (faults(), "two runs that did nothing differ"),
        # and is kept out of the count: too few decisions are named by this, never too many.
        self.idle |= {shape(k) for k in self.noise["same"]}
        self.end = self.noise.get("tick", 0) + 7 * 1440

    def kept(self, diff):
        return {k: v for k, v in (diff or {}).items() if not MASK.search(k) and shape(k) not in self.idle}

    def world(self, diff):
        """The changed rows that count, without the records."""
        return {k: v for k, v in self.kept(diff).items() if not RECORD.search(k)}

    def past(self, when):
        """A tick, or a day (the world is some thousand days old), before the end of the week."""
        n = int(when) if re.fullmatch(r"\d+", str(when)) else 0
        return 0 < n <= (self.end if n > 100000 else self.end // 1440)

    def week(self, diff):
        """The same a week later, without what is written down but over: a blessing whose hour has passed, a rumour that has faded."""
        over = {k.rsplit("/", 1)[0] + "/" for k, v in (diff or {}).items()
                if k.endswith("/until") and self.past(v[1]) or k.endswith("/state") and v[1] == "faded"}
        over |= {k for k, v in (diff or {}).items() if k.endswith("_until") and self.past(v[1])}
        return {k: v for k, v in self.world(diff).items() if k.rsplit("/", 1)[0] + "/" not in over and not any(k.startswith(o) for o in over)}


def owner(path):
    return next((n for n, p in OWNERS if p.search(path)), "other")


def owners(diff):
    return {owner(k) for k in diff}


def result(diff, drop=()):
    return frozenset((k, json.dumps(v[1])) for k, v in diff.items() if owner(k) not in drop)


def beyond(diff, before):
    """What a choice changed on top of the choices that led to its card: rows that differ from the run that stopped there."""
    return {k: diff.get(k, [None, "as if never"]) for k in diff.keys() | before.keys() if diff.get(k, [0, None])[1] != before.get(k, [0, None])[1] or (k in diff) != (k in before)}


def system(point, at=(), title=""):
    key = " ".join([point, *at, title or ""])
    return next((n for n, p in SYSTEMS if p.search(key)), "other")


def moments(rows):
    """[{system, point, at, title, choices: [{id, now, week}]}]"""
    r = Reader(rows)
    out, whole = {}, {}
    for row in rows:
        if row["kind"] != "choice":
            continue
        at = row.get("moment", row["at"])
        key = (row["point"], tuple(at))
        m = out.setdefault(key, {"point": row["point"], "at": at, "title": row["title"], "system": system(row["point"], at), "choices": [], "failed": 0})
        if not row.get("pressed") or row.get("left_valley"):
            m["failed"] += 1
            continue
        now, week = r.world(row.get("now")), r.week(row.get("week"))
        way = tuple(row["at"])
        whole[(row["point"], way + (row["choice"],))] = (now, week)
        while way and way[-1] == "E":
            way = way[:-1]
        if way:
            before = whole.get((row["point"], way), ({}, {}))
            now, week = beyond(now, before[0]), beyond(week, before[1])
        m["choices"].append({"id": row["choice"], "min": row.get("min", 0), "now": now, "week": week})
    for row in rows:                                        # a key that acts at once, without a card, is one choice
        if row["kind"] == "point" and r.world(row.get("press")):
            out[(row["point"], ("E",))] = {"point": row["point"], "at": ["E"], "title": row["prompt"], "system": system(row["point"]), "failed": 0,
                                           "choices": [{"id": "E", "min": 0, "now": r.world(row["press"]), "week": {}}]}
    return list(out.values())


def judge(m):
    """How many different results the moment's choices have: at once, after a week, and after a week beyond purse, pack, shop and practice."""
    small = () if m["system"] == "skills" else ("skills",)          # practice alone is no result, but of a lesson
    now = {result(c["now"], small) for c in m["choices"]} - {frozenset()}
    week = {result(c["week"], small) for c in m["choices"]} - {frozenset()}
    deep = {result(c["week"], SMALL) for c in m["choices"]} - {frozenset()}
    return {"now": len(now), "week": len(week), "deep": len(deep)}


def disrupted(runs):
    """{system: {what: [offers in calm, shut by it, {days: back after so many}]}}"""
    out = collections.defaultdict(dict)
    for walk, (whats, spans) in DISRUPT.items():
        by = {(r["what"], r["days"]): r["offers"] for tag, rows in runs.items() if walk_of(tag) == walk for r in rows if r["kind"] == "disrupt" and r.get("ok")}
        for what in whats[1:]:
            if (what, 0) not in by or ("calm", 0) not in by:
                continue
            for p, calm in by[("calm", 0)].items():
                if p.startswith("caravan:"):                    # a cart drives on by itself: "no coin" would seem to shut it
                    continue
                shut = set(calm) - set(by[(what, 0)].get(p, []))
                n = out[system(p)].setdefault(what, [0, 0, {}])
                n[0] += len(calm)
                n[1] += len(shut)
                for d in spans[1:]:
                    if (what, d) in by and ("calm", d) in by:   # what calm has shut by then too is not the disruption's doing
                        n[2][d] = n[2].get(d, 0) + sum(1 for c in shut if c in by[(what, d)].get(p, []) or c not in by[("calm", d)].get(p, []))
    return out


def rank(tag):
    """The traveller's cards first: what a lord meets again is then counted once, as the traveller's."""
    return [i for i, n in enumerate(["traveller", "lord", "siege", ""]) if tag.startswith(n)][0], tag


def tables(runs):
    ms = [dict(m, run=tag) for tag in sorted(runs, key=rank) if walk_of(tag) not in DISRUPT for m in moments(runs[tag])]
    seen, uniq = set(), []
    for m in ms:                                            # the lord meets the same cards; what only he is offered is new
        key = (m["point"], tuple(m["at"]), tuple(sorted(c["id"] for c in m["choices"])))
        if key not in seen:
            seen.add(key)
            uniq.append(m)
    leafed = collections.Counter()                          # a page's buttons that only turn it or mark a line are no choices
    for m in uniq:
        for c in [c for c in m["choices"] if c["id"].startswith("page:") and not c["now"]]:
            leafed[m["point"][5:]] += 1
            m["choices"].remove(c)
    opens = {(m["point"], tuple(m["at"])[:n]) for m in uniq for n in range(1, len(m["at"]) + 1)}
    for m in uniq:                                          # an act that only opens the next card, or goes back, is the way to a choice
        m["choices"] = [c for c in m["choices"] if c["now"] or not (re.search(r"_(back|more)$", c["id"]) or (m["point"], (*m["at"], c["id"])) in opens)]
    dis = disrupted(runs)
    out = ["| System | Moments with a choice | Choices tried | Real decisions (two or more different results) | Take it or leave it | Still different after a week | ... beyond purse, pack, shop and practice | Other systems touched | Interrupted by | Put right |",
           "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
    names = ASKED + sorted({m["system"] for m in uniq} - set(ASKED))
    missing, total = [], collections.Counter()
    for s in names:
        mine = [m for m in uniq if m["system"] == s and m["choices"]]
        if not mine:
            missing.append(s)
            continue
        j = [judge(m) for m in mine]
        n = {"moments": len(mine), "choices": sum(len(m["choices"]) for m in mine), "real": sum(1 for x in j if x["now"] >= 2),
             "one": sum(1 for x in j if x["now"] == 1), "week": sum(1 for x in j if x["now"] >= 2 and x["week"] >= 2),
             "deep": sum(1 for x in j if x["now"] >= 2 and x["deep"] >= 2)}
        total.update(n)
        touch = collections.Counter(o for m in mine for o in set().union(*[owners(c["week"]) for c in m["choices"]]))
        touch.pop(HOME_OWNER.get(s, ""), None)
        cut = [(w, v) for w, v in dis.get(s, {}).items() if v[1]]
        calm = max([v[0] for v in dis.get(s, {}).values()] or [0])
        few = " (thinly sampled)" if n["real"] <= 1 and n["choices"] < 3 else ""      # too little tried to call it shallow
        shut = "; ".join(f"{w} shuts {v[1]} of {calm}" for w, v in cut) or ("nothing that was tried" if calm else "not measured")
        right = "; ".join(f"{w}: of {v[1]} back " + ", ".join(f"{n} in {d} days" for d, n in v[2].items()) for w, v in cut) or "-"
        out.append(f"| {s}{few} | {n['moments']} | {n['choices']} | **{n['real']}** | {n['one']} | **{n['week']}** | {n['deep']} | "
                   f"{len(touch)}: {', '.join(k for k, _ in touch.most_common()) or 'none'} | {shut} | {right} |")
    out.append(f"| **All** | {total['moments']} | {total['choices']} | **{total['real']}** | {total['one']} | **{total['week']}** | {total['deep']} | | | |")
    out += ["", "Not measured:", ""]
    for s in missing:
        out.append(f"- {s}: {WHY_NOT.get(s, 'no point of the walk opened a choice of it')}.")
    dead = [(m, c) for m in uniq for c in m["choices"] if not c["now"]]
    gone = [(m, c) for m in uniq for c in m["choices"] if c["now"] and not c["week"]]
    alike = []
    for m in uniq:
        g = collections.defaultdict(list)
        for c in m["choices"]:
            if c["now"]:
                g[result(c["week"])].append(c["id"])
        alike += [(m, v) for k, v in g.items() if len(v) > 1 and k]
    unreached = sorted({r["point"] + (f" ({r['why']})" if r.get("why") else "") for rows in runs.values() for r in rows if r["kind"] == "point" and not r["reached"]})
    lost, pages = [], collections.Counter()
    for r in [r for rows in runs.values() for r in rows if r["kind"] == "choice" and (not r.get("pressed") or r.get("left_valley"))]:
        if r["choice"].startswith("page:"):
            pages[r["point"][5:]] += 1
        else:
            lost.append(r)
    twins = sorted({p for rows in runs.values() for r in rows if r["kind"] == "ids" for p in r["alike"]})
    lab = lambda m, c="": f"{m['point']}" + (" > " + " > ".join(m["at"]) if m["at"] else "") + (f" > {c}" if c else "")
    out += ["", "Buttons on the hub's pages that only turned a page or marked a line, not counted above: " + (", ".join(f"{k} {v}" for k, v in sorted(leafed.items())) or "none") + ".",
            "", f"Choices that changed nothing that lasts beyond the word on the card: a refusal, an answer, a setting ({len(dead)}):", "", ", ".join(f"`{lab(m, c['id'])}`" for m, c in dead) or "none",
            "", f"Choices that changed something, of which nothing was left after a week ({len(gone)}):", "", ", ".join(f"`{lab(m, c['id'])}`" for m, c in gone) or "none",
            "", f"Choices with the same world a week later ({len(alike)} groups):", "", "; ".join(f"`{lab(m)}`: {', '.join(v)}" for m, v in alike) or "none",
            "", f"Points the walk could not open ({len(unreached)}): " + (", ".join(f"`{u}`" for u in unreached) or "none") + ".",
            "", f"Choices seen that could not be measured ({len(lost)}): " + (", ".join(f"`{lab(r, r['choice'])}` ({'left the valley' if r.get('left_valley') else 'not there on the second visit'})" for r in lost) or "none") + ". "
            "On the hub's pages, which open again where they were left: " + (", ".join(f"{k} {v} buttons" for k, v in sorted(pages.items())) or "none") + ".",
            "", f"Points left out as the same card with another face ({len(twins)}): " + (", ".join(f"`{t}`" for t in twins) or "none") + "."]
    return "\n".join(out), uniq


def walk_of(tag):
    return re.split(r"[.-]", tag)[0]


def faults(runs, want=()):
    """What makes the tables untrue. want: the walks a full run has."""
    out = [f"{w}: this walk is missing" for w in want if w not in {walk_of(t) for t in runs}]
    for tag, rows in runs.items():
        n = next((r for r in rows if r["kind"] == "noise"), None)
        if cut(rows):                                           # stopped: sound only when another run came to the end
            part = re.sub(r"-\d+$", "", tag)
            if not any(re.sub(r"-\d+$", "", t) == part and not cut(r) for t, r in runs.items()):
                out.append(f"{tag}: the run stopped before its end and no other finished it")
        elif rows[-1]["restore_bad"]:
            out.append(f"{tag}: {rows[-1]['restore_bad']} of {rows[-1]['restore_checked']} checked restores were not the saved start")
        out += [f"{tag}: {r['text']}" for r in rows if r["kind"] == "note" and r["text"].startswith("no ")]
        if n is None:
            if not cut(rows):
                out.append(f"{tag}: the run gave no noise row")
            continue
        if n["restore"]:
            out.append(f"{tag}: two restores of the same start differ in {len(n['restore'])} rows")
        left = {k for k in n["same"] if not MASK.search(k)}
        if left:
            out.append(f"{tag}: two runs that did nothing differ in {len(left)} rows that are not masked, first {sorted(left)[:3]}")
    for walk, (whats, spans) in DISRUPT.items():
        tried = {(r["what"], r["days"]): r["ok"] for tag, rows in runs.items() if walk_of(tag) == walk for r in rows if r["kind"] == "disrupt"}
        gone = [f"{w} {d}" for w in whats for d in spans if (w, d) not in tried and tried.get((w, 0), True)]
        if tried and gone:
            out.append(f"{walk}: {len(gone)} disruptions have no row, first {gone[:3]}")
        out += [f"{walk}: {w} could not be brought about" for (w, d), ok in tried.items() if not ok]
        out += [f"{walk}: the calm town was read at {sum(map(bool, r['offers'].values()))} points only, of {len(r['offers'])}" for tag, rows in runs.items() if walk_of(tag) == walk
                for r in rows if r["kind"] == "disrupt" and (r["what"], r["days"]) == ("calm", 0) and sum(map(bool, r["offers"].values())) * 2 < len(r["offers"])]
    return out + halves(runs)


def halves(runs):
    """Parts of one walk must have seen the same points, and every point must have its row in one of them."""
    out, walks = [], collections.defaultdict(list)
    for tag, rows in runs.items():
        for r in rows:
            if r["kind"] == "ids":
                walks[walk_of(tag)].append((tag, r["all"], {x["point"] for x in rows if x["kind"] == "point"}))
    for walk, parts in walks.items():
        if len({json.dumps(p[1]) for p in parts}) > 1:
            out.append(f"{walk}: its parts did not see the same points")
        left = set().union(*[p[1] for p in parts]) - set().union(*[p[2] for p in parts])
        if left:
            out.append(f"{walk}: {len(left)} points were never walked, first {sorted(left)[:3]}")
    return out


def noise_words(runs):
    out = []
    for tag, rows in runs.items():
        n = next((r for r in rows if r["kind"] == "noise"), None)
        if not n:
            continue
        left = [k for k in n["same"] if not MASK.search(k)]
        e = rows[-1]
        out.append(f"- {tag}: {n['paths']} rows compared a run; two restores differ in {len(n['restore'])}; two weeks of doing nothing differ in {len(n['same'])}, "
                   + (f"{len(left)} of them not masked" if left else "all masked") + f"; two seconds of standing elsewhere change {len(n['idle'])}, masked. "
                   + ("Stopped before its end; what it had not finished is in the next." if cut(rows) else
                      f"{e['restores']} restores, {e['restore_checked']} compared whole with the start, {e['restore_bad']} bad; {e['ms'] // 60000} minutes."))
    return "\n".join(out)


def self_test(folder, with_godot=True):
    ok = True

    def said(good, words):
        nonlocal ok
        ok &= bool(good)
        print(f"{'ok  ' if good else 'FAIL'} {words}")

    point = "^deeds:granary$|^home:cottage_e$"
    for tag, undo in (("whole", 0), ("undone", 1)) if with_godot else ():
        ms = moments(sum(play(folder, tag, only=point, depth=1, undo=undo).values(), []))
        real = sum(1 for m in ms if judge(m)["now"] >= 1)
        want = real > 0 if not undo else real == 0 and any(m["choices"] for m in ms)
        said(want, f"{tag}: {real} of {len(ms)} moments change something" + (" (every choice was undone after it was taken)" if undo else ""))
    same = {"point": "x", "at": [], "system": "x", "choices": [{"id": a, "now": {"LDGR/a": [0, 1]}, "week": {"LDGR/a": [0, 1]}} for a in "ab"]}
    said(judge(same)["now"] == 1, "two choices with one result count as one")
    other = dict(same, choices=[same["choices"][0], {"id": "b", "now": {"VITL/hp": [0, 1]}, "week": {}}])
    said(judge(other) == {"now": 2, "week": 1, "deep": 0}, "two results at once, one of them gone in a week, is no lasting decision")
    quiet = {"kind": "noise", "same": {"ECON/clock/x": [0, 1]}, "idle": {}, "restore": {}}
    end = {"kind": "end", "restore_bad": 0, "restore_checked": 1}
    ids = {"kind": "ids", "all": ["a", "b"], "alike": []}
    at = [{"kind": "point", "point": x} for x in "ab"]
    said(not faults({"t.1": [quiet, ids, at[0], end], "t.2": [quiet, ids, at[1], end]}), "a sound run in two halves has no fault")
    for what, runs in {
            "a world that differs from itself": {"t": [dict(quiet, same={"ECON/grain": [0, 1]}), end]},
            "a restore that is not the start": {"t": [dict(quiet, restore={"ECON/grain": [0, 1]}), end]},
            "a later restore that is not the start": {"t": [quiet, dict(end, restore_bad=1)]},
            "a run that broke off": {"t": [quiet]},
            "a run without a row": {"t": []},
            "disruptions never tried": {"variants": [quiet, {"kind": "disrupt", "what": "calm", "days": 0, "ok": True, "offers": {}}, end]},
            "a round of the town that ended at its third point": {"variants": [quiet] + [{"kind": "disrupt", "what": w, "days": d, "ok": True, "offers": {"a": ["x"], "b": [], "c": []}}
                                                                                       for w in DISRUPT["variants"][0] for d in (0, 7, 28)] + [end]},
            "a point in neither half": {"t.1": [quiet, ids, at[0], end], "t.2": [quiet, ids, end]},
            "halves of two different walks": {"t.1": [quiet, ids, at[0], at[1], end], "t.2": [quiet, dict(ids, all=["a"]), end]}}.items():
        said(len(faults(runs)) == 1, f"{what}: {faults(runs)}")
    blessed = {"kind": "choice", "point": "x", "at": [], "title": "x", "choice": "pray", "pressed": True, "now": {"T/blessed/label": [None, "Blessed"]},
               "week": {"T/blessed/label": [None, "Blessed"], "T/blessed/until": [None, "2875160"], "T/ill/label": [None, "Ill"], "T/ill/until": [None, "2975140"]}}
    said(set(moments([dict(quiet, tick=2875140), blessed])[0]["choices"][0]["week"]) == {"T/ill/label", "T/ill/until"}, "a blessing that is over does not last the week, one that is not does")
    seen = lambda what, days, offers: {"kind": "disrupt", "what": what, "days": days, "ok": True, "offers": {"law:x": offers}}
    town = [seen("calm", 0, ["a", "b", "c"]), seen("calm", 7, ["a", "b"]), seen("wanted", 0, ["a"]), seen("wanted", 7, ["a", "b"]), seen("no coin", 0, ["a", "b", "c"]), seen("no coin", 7, ["a", "b"])]
    said(disrupted({"variants": town}) == {"crime and law": {"wanted": [3, 2, {7: 2}], "no coin": [3, 0, {7: 0}]}}, "what a disruption shuts is counted, and what comes back")
    half = [quiet, ids, at[0], {"kind": "choice", "point": "a"}, at[1], {"kind": "choice", "point": "b"}]
    said([r["point"] for r in whole_points(half) if "point" in r] == ["a", "a"], "a killed run loses the point it was at, no other")
    said(any("no other finished" in f for f in faults({"t.1": whole_points(half)})), "a killed run that nobody finished is a fault")
    said(not faults({"t.1": whole_points(half), "t.1-2": [quiet, ids, at[1], end]}), "a killed run that the next one finished is none")
    said(any("missing" in f for f in faults({"traveller.1": [quiet, end]}, ["traveller", "lord"])), "a walk that was never made is a fault")
    gone = "game/scenes/valley/valley_court.gd::func judge"
    named = [f for f in depth_roles.check([gone])[2] if "valley_court.gd" in f]
    clean = depth_roles.check()[2]
    said(named and not clean, f"an anchor that is not there: {named[:1]}" + "".join("\n     FAULT " + c for c in clean))
    return ok


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", default="")
    ap.add_argument("--seed", type=int, default=11)
    ap.add_argument("--keep", help="keep the raw rows of each run in this folder")
    ap.add_argument("--from", dest="src", help="read an earlier run's folder")
    ap.add_argument("--roles", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--no-godot", action="store_true", help="with --self-test: only what needs no Godot")
    ap.add_argument("--walk", help="with --keep: only the walks whose name matches (traveller.1, traveller.2, variants, wartime, lord, siege); join them with --from")
    ap.add_argument("--jobs", type=int, default=1, help="Godot runs at once; each takes a core and up to 4.4 GB")
    ap.add_argument("--parts", type=int, default=2, help="how many runs the traveller's points are split into")
    ap.add_argument("--write", action="store_true", help="put the tables into tools/gauges/results/depth.md, below its mark; the words above it stay")
    a = ap.parse_args()
    if a.roles and not a.write:
        rows, idle, bad = depth_roles.check()
        print(depth_roles.table(rows, idle))
        print("\n" + ("\n".join("FAULT " + b for b in bad) or f"Every one of the {len(rows)} verbs still has its place in the code and a caller outside tests."))
        return 1 if bad else 0
    with tempfile.TemporaryDirectory() as tmp:
        folder = a.src or a.keep or tmp
        os.makedirs(folder, exist_ok=True)
        if a.self_test:
            return 0 if self_test(folder, not a.no_godot) else 1
        runs = {}
        if a.src:
            runs = {f[:-6]: whole_points(load(os.path.join(folder, f))) for f in sorted(os.listdir(folder)) if f.endswith(".jsonl")}
            about = json.load(open(os.path.join(folder, "about.json"), encoding="utf-8"))
        else:
            head = subprocess.run(["git", "rev-parse", "--short=9", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
            about = {"commit": head, "date": f"{datetime.date.today():%d %B %Y}", "seed": a.seed, "only": a.only}
            kept = os.path.join(folder, "about.json")
            if os.path.exists(kept):                            # a run that goes on: the commit it began with
                about = json.load(open(kept, encoding="utf-8"))
            json.dump(about, open(kept, "w", encoding="utf-8"))
            todo = {f"traveller.{i + 1}": dict(only=a.only, part=f"{i + 1}/{a.parts}") for i in range(a.parts)}
            if not a.only:
                for w, (whats, spans) in DISRUPT.items():
                    todo[w] = dict(variants=1, whats=",".join(whats), spans=",".join(map(str, spans)))
                todo["wartime"].update(start="war", seed=WAR_SEED, host=1)
                todo["lord"] = dict(start="ruler", crown=CROWN, only=LORD)
                todo["siege"] = dict(start="war", seed=WAR_SEED, siege=1)
            if a.walk:
                todo = {t: o for t, o in todo.items() if re.search(a.walk, t)}
            with concurrent.futures.ThreadPoolExecutor(a.jobs) as pool:
                for got in pool.map(lambda tag: play(folder, tag, **{"seed": a.seed, **todo[tag]}), todo):
                    runs.update(got)
        text, _ = tables(runs)
        bad = faults(runs, () if about["only"] else WALKS)
        rows, idle, gone = depth_roles.check()
        page = [MARK, f"\nMeasured on {about['commit']}, {about['date']}, seed {about['seed']}, The Old Empire" + (f", only `{about['only']}`" if about["only"] else f"; the siege: A Land at War, seed {WAR_SEED}") + ".\n",
                text, "\n### How sure\n\n" + noise_words(runs), "\nFaults: " + ("; ".join(bad) if bad else "none") + ".",
                "\n### What each role can do in each event (`--roles`)\n", depth_roles.table(rows, idle),
                "\n" + ("\n".join("FAULT " + g for g in gone) or f"All {len(rows)} verbs have their place in the code and a caller outside tests.")]
        page = "\n".join(page) + "\n"
        print(page)
        if a.write:
            words = open(RESULTS, encoding="utf-8").read().split(MARK)[0] if os.path.exists(RESULTS) else "# Gauge: depth\n\n"
            with open(RESULTS, "w", encoding="utf-8", newline="\n") as f:
                f.write(words + page)
        return 1 if bad or gone else 0


if __name__ == "__main__":
    sys.exit(main())
