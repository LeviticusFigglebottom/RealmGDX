#!/usr/bin/env python3
"""Belorgard resident schedules: check, list and draw data/ai/*.json.

The AI spec (docs/AI_BEHAVIOR_AUDIT_SPEC.md section 2, PR #31) says a new
resident_schedule_table.gd wraps NpcBrain.evaluate_base_routine and maps each
brain state to a Belorgard zone and activity. This tool does that mapping in
Python against the real NpcBrain code (brain_mirror.py translates it from
npc_brain.gd), so the port has a fixed target:

  check     zone map covers everything the brain returns, landmarks and names
            exist, the spec's sample table holds on an ordinary day, no seat is
            double-booked, plus findings for the port
  day       every resident's transitions through one day (Markdown)
  render    a 24-hour chart per resident (PNG)
  golden    resident -> zone/activity at every 30 minutes, ordinary and market
            day, as JSON for a GDScript parity test

Usage (from the repo root):
  python3 tools/ai_schedules/schedules.py check
  python3 tools/ai_schedules/schedules.py day --out docs/ai-schedules/DAY.md
  python3 tools/ai_schedules/schedules.py render --out docs/ai-schedules/day.png
  python3 tools/ai_schedules/schedules.py golden --out docs/ai-schedules/golden.json
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import brain_mirror  # noqa: E402

ROOT = brain_mirror.ROOT
DATA = os.path.join(ROOT, "data", "ai")
BUILDER = os.path.join(ROOT, "game", "scenes", "valley", "valley_landscape_builder.gd")
SAMPLE_TIMES = ("06:00", "12:00", "18:00", "00:00")


def hm(minute: int) -> str:
    minute %= 1440
    return "%02d:%02d" % (minute // 60, minute % 60)


def parse_hm(s: str) -> int:
    h, m = s.split(":")
    return (int(h) * 60 + int(m)) % 1440


def load_json(path):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def in_window(minute: int, start: int, end: int) -> bool:
    """[start, end) on a 24-hour clock; a window may wrap past midnight."""
    if start <= end:
        return start <= minute < end
    return minute >= start or minute < end


def load_landmarks(path: str = BUILDER) -> dict:
    out = {}
    if not os.path.exists(path):
        return out
    with open(path, encoding="utf-8") as fh:
        src = fh.read()
    m = re.search(r"landmarks = \{(.*?)\n\t\}", src, re.S)
    if not m:
        return out
    for lm in re.finditer(r'"([a-z_]+)":\s*g\.call\((-?[0-9.]+),\s*(-?[0-9.]+)\)', m.group(1)):
        out[lm.group(1)] = [float(lm.group(2)), float(lm.group(3))]
    for lm in re.finditer(r'"([a-z_]+)":\s*Vector3\(', m.group(1)):
        out.setdefault(lm.group(1), None)
    return out


class Model:
    def __init__(self, data_dir: str = DATA, brain: brain_mirror.Brain | None = None):
        self.clock = load_json(os.path.join(data_dir, "valley_clock.json"))
        self.places = load_json(os.path.join(data_dir, "belorgard_places.json"))
        self.cast = load_json(os.path.join(data_dir, "belorgard_residents.json"))
        self.brain = brain or brain_mirror.Brain()
        self.residents = {r["key"]: r for r in self.cast["residents"]}

    def map_zone(self, state: str, brain_zone: str, role: str | None = None):
        for rule in self.cast["zone_map"]:
            if "role" in rule and rule["role"] != role:
                continue
            if "state" in rule and rule["state"] != state:
                continue
            if "brain_zone" in rule and rule["brain_zone"] != brain_zone:
                continue
            return rule["zone"], rule["activity"]
        return None, None

    def at(self, key: str, minute: int, market_day: bool = False, shift_min: int = 0) -> dict:
        r = self.residents[key]
        out = self.brain.routine(r["role"], minute, market_day, shift_min, r.get("shift_parity", 0),
                                 r.get("pious", 0), None, r.get("work_zone"))
        zone, act = self.map_zone(out["state"], out["zone"], r["role"])
        res = {"zone": zone, "activity": act, "source": "brain", "brain_state": out["state"],
               "brain_zone": out["zone"]}
        for ov in r.get("overrides", []):
            if ov.get("day", "any") == "market" and not market_day:
                continue
            if ov.get("day", "any") == "ordinary" and market_day:
                continue
            if in_window(minute, parse_hm(ov["from"]), parse_hm(ov["to"])):
                res.update(zone=ov["zone"], activity=ov["activity"], source="override")
                break
        if res["zone"] == "patrol":
            res["loop"] = r.get("patrol_loop")
        return res

    def seated(self, activity: str) -> bool:
        return activity in self.cast.get("seated_activities", [])

    def seat_count(self, zone: str) -> int:
        z = self.places["zones"].get(zone, {})
        return sum(1 for s in z.get("seats", []) if not s.get("keep"))     # (a kept place is for a player)


# ---------------------------------------------------------------------------

class Report:
    def __init__(self):
        self.items = []

    def add(self, level, code, text):
        self.items.append((level, code, text))

    def count(self, level):
        return sum(1 for i in self.items if i[0] == level)

    def lines(self):
        order = {"error": 0, "warning": 1, "info": 2}
        for level, code, text in sorted(self.items, key=lambda i: (order[i[0]], i[1])):
            yield "%-7s %-5s %s" % (level.upper(), code, text)


def check(model: Model, landmarks: dict | None = None, step: int = 5) -> Report:
    rep = Report()
    for name, doc in (("valley_clock", model.clock), ("belorgard_places", model.places),
                      ("belorgard_residents", model.cast)):
        if doc.get("schema") != "realm-ai/1" or doc.get("id") != name or "version" not in doc or "doc" not in doc:
            rep.add("error", "A01", "%s.json header must be schema realm-ai/1, id %s, version, doc" % (name, name))
    zones = set(model.places["zones"]) | {"patrol"}
    loops = set(model.places.get("patrol_loops", {}))

    # A02 zone map covers every brain answer, and names real zones
    for rule in model.cast["zone_map"]:
        if rule["zone"] not in zones:
            rep.add("error", "A02", "zone_map names unknown zone %r" % rule["zone"])
        if "state" in rule and rule["state"] not in model.brain.states:
            rep.add("error", "A02", "zone_map names unknown brain state %r" % rule["state"])
    unmapped = set()
    for key, r in model.residents.items():
        for market in (False, True):
            for m in range(0, 1440, step):
                out = model.brain.routine(r["role"], m, market, 0, r.get("shift_parity", 0), r.get("pious", 0),
                                          None, r.get("work_zone"))
                z, _ = model.map_zone(out["state"], out["zone"], r["role"])
                if z is None:
                    unmapped.add((r["role"], out["state"], out["zone"]))
        for ov in r.get("overrides", []):
            if ov["zone"] not in zones:
                rep.add("error", "A02", "%s override names unknown zone %r" % (key, ov["zone"]))
        if r.get("patrol_loop") and r["patrol_loop"] not in loops:
            rep.add("error", "A02", "%s: unknown patrol loop %r" % (key, r["patrol_loop"]))
    for role, st, bz in sorted(unmapped):
        rep.add("error", "A02", "no zone_map rule for role %s, state %s, brain zone %s" % (role, st, bz))

    # A03 landmarks
    if landmarks:
        for zk, z in model.places["zones"].items():
            lm = z.get("landmark")
            if lm is None:
                continue
            if lm not in landmarks:
                rep.add("error", "A03", "zone %s: landmark %r is not in valley_landscape_builder.gd" % (zk, lm))
            elif landmarks[lm] is not None and z.get("pos") and [float(v) for v in z["pos"]] != landmarks[lm]:
                rep.add("error", "A03", "zone %s: pos %s but landmark %s is at %s" % (zk, z["pos"], lm, landmarks[lm]))

    # A04 names exist in their sources
    for key, r in model.residents.items():
        src = r.get("source", "")
        if r.get("generated") or not src.endswith((".gd", ".json")):
            continue
        p = os.path.join(ROOT, src)
        if not os.path.exists(p):
            rep.add("error", "A04", "%s: source %s does not exist" % (key, src))
            continue
        with open(p, encoding="utf-8") as fh:
            text = fh.read()
        probe = r["name"].replace("Ser Aldric of Belorgard", "Ser Aldric")
        if probe not in text:
            rep.add("error", "A04", "%s: name %r not found in %s" % (key, r["name"], src))

    # A05 spec samples on an ordinary day; departures from the brain listed as info
    for key, r in model.residents.items():
        for t, want in r.get("spec_samples", {}).items():
            got = model.at(key, parse_hm(t), False)
            if got["zone"] not in want["zone"]:
                rep.add("error", "A05", "%s at %s: %s (%s), spec says %s (%s)"
                        % (key, t, got["zone"], got["source"], "/".join(want["zone"]), want["text"]))
            mk = model.at(key, parse_hm(t), True)
            if mk["zone"] not in want["zone"]:
                rep.add("info", "A05", "%s at %s on a market day: %s, not the spec's %s"
                        % (key, t, mk["zone"], "/".join(want["zone"])))
        for ov in r.get("overrides", []):
            rep.add("info", "A06", "%s %s-%s: %s / %s instead of NpcBrain (%s)"
                    % (key, ov["from"], ov["to"], ov["zone"], ov["activity"], ov.get("why", "")))

    # A07 seats. Seat claims go through a reservation table (spec 2.6), so a seat is never
    # double-booked; anyone over the seat count stands at a stand point (spec 2.4). Report the
    # overflow so World can size the anchors.
    for market in (False, True):
        worst = {}
        for m in range(0, 1440, step):
            load = {}
            for key, r in model.residents.items():
                a = model.at(key, m, market)
                if model.seated(a["activity"]):
                    load[a["zone"]] = load.get(a["zone"], 0) + int(r.get("count", 1))
            for z, n in load.items():
                if z == "homes":
                    continue
                if n > worst.get(z, (0, 0, 0))[0]:
                    worst[z] = (n, m, m)
                elif n == worst[z][0] and worst[z][2] == m - step:
                    worst[z] = (n, worst[z][1], m)
        kind = "market day" if market else "ordinary day"
        for z, (n, m0, m1) in sorted(worst.items()):
            cap = model.seat_count(z)
            if n > cap:
                rep.add("warning", "A07", "%s: %d want a seat at %s %s-%s, %d seats, %d stand (spec 2.4); World's anchors or the evening rows need changing"
                        % (kind, n, z, hm(m0), hm(m1 + step), cap, n - cap))
            elif not market:
                rep.add("info", "A07", "busiest %s: %d of %d seats from %s" % (z, n, cap, hm(m0)))

    # A08 findings for the port
    clamp = model.brain.shift_clamp
    jit = model.clock.get("schedule_jitter_min")
    if clamp and jit is not None and (clamp[0] != -jit or clamp[1] != jit):
        rep.add("info", "A08", "NpcBrain clamps shift_min to %d..%d (npc_brain.gd:161); the spec's jitter is 0 to %d minutes"
                % (clamp[0], clamp[1], jit))
    inn = os.path.join(ROOT, "game", "people", "data", "inn_cast.json")
    if os.path.exists(inn):
        st = load_json(inn).get("settlement")
        name = st.get("name") if isinstance(st, dict) else st
        if name and "Belorgard" not in str(name):
            rep.add("info", "A08", "inn_cast.json places Marta, Wendel, Harl and Odile in %s; the spec uses them in Belorgard (spec 2.3 decision)" % name)
    return rep


# ---------------------------------------------------------------------------

def day_segments(model: Model, key: str, market: bool = False, step: int = 5):
    segs = []
    for m in range(0, 1440, step):
        a = model.at(key, m, market)
        tag = (a["zone"], a["activity"], a["source"], a.get("loop"))
        if segs and segs[-1][2] == tag:
            segs[-1][1] = m + step
        else:
            segs.append([m, m + step, tag])
    return segs


def day_markdown(model: Model) -> str:
    lines = ["# Belorgard: one ordinary day",
             "",
             "Generated by `python3 tools/ai_schedules/schedules.py day` from `data/ai/` and NpcBrain "
             "(`game/people/ai/npc_brain.gd`). Times have no per-resident jitter. *Italic* rows come from "
             "an override in `belorgard_residents.json`, the rest from NpcBrain through `zone_map`. Do not edit by hand.",
             ""]
    for key, r in model.residents.items():
        lines.append("**%s** (%s%s)" % (r["name"], r["role"], ", " + r["variant"] if r.get("variant") else ""))
        lines.append("")
        for s, e, (zone, act, src, loop) in day_segments(model, key):
            where = zone + (" " + loop if loop else "")
            row = "%s-%s %s, %s" % (hm(s), hm(e), where, act.replace("_", " "))
            lines.append("- " + ("*%s*" % row if src == "override" else row))
        lines.append("")
    return "\n".join(lines)


def golden(model: Model) -> dict:
    out = {"source": "data/ai + game/people/ai/npc_brain.gd", "step_min": 30, "residents": {}}
    for key in model.residents:
        out["residents"][key] = {}
        for kind, market in (("ordinary", False), ("market", True)):
            out["residents"][key][kind] = [
                [hm(m), model.at(key, m, market)["zone"], model.at(key, m, market)["activity"]]
                for m in range(0, 1440, 30)]
    return out


ZONE_COLOURS = {
    "homes": (70, 66, 84), "forge": (196, 96, 44), "inn_bar": (150, 92, 52), "inn_tables": (186, 132, 70),
    "market": (200, 170, 80), "well": (90, 140, 170), "yard": (150, 60, 60), "granary": (170, 150, 100),
    "fields": (110, 150, 70), "mill": (120, 110, 90), "jetty": (70, 120, 150), "shrine": (210, 200, 170),
    "crossroads": (140, 140, 140), "patrol": (60, 90, 130), "east_road": (130, 110, 80),
}


def render(model: Model, out: str, market: bool = False) -> None:
    from PIL import Image, ImageDraw

    left, top, row_h, px_per_min = 230, 44, 24, 0.75
    width = int(left + 1440 * px_per_min + 30)
    keys = list(model.residents)
    legend_h = 60
    height = top + len(keys) * row_h + legend_h
    img = Image.new("RGB", (width, height), (24, 22, 20))
    d = ImageDraw.Draw(img)
    d.text((8, 10), "Belorgard, %s day (no jitter). Outlined = override, otherwise NpcBrain." % ("market" if market else "ordinary"),
           fill=(232, 224, 208))
    for h in range(0, 25, 3):
        x = left + h * 60 * px_per_min
        d.line([(x, top - 6), (x, top + len(keys) * row_h)], fill=(60, 56, 50))
        d.text((x - 12, top - 20), "%02d:00" % (h % 24), fill=(200, 190, 170))
    for i, key in enumerate(keys):
        y = top + i * row_h
        d.text((8, y + 5), model.residents[key]["name"][:30], fill=(232, 224, 208))
        for s, e, (zone, act, src, loop) in day_segments(model, key, market):
            x0, x1 = left + s * px_per_min, left + e * px_per_min - 1
            d.rectangle([x0, y + 3, x1, y + row_h - 4], fill=ZONE_COLOURS.get(zone, (255, 0, 255)),
                        outline=(250, 250, 250) if src == "override" else None)
    ly = top + len(keys) * row_h + 12
    x = 8
    for z, c in ZONE_COLOURS.items():
        d.rectangle([x, ly, x + 12, ly + 12], fill=c)
        d.text((x + 16, ly), z, fill=(232, 224, 208))
        x += 16 + 8 * len(z) + 16
        if x > width - 120:
            x, ly = 8, ly + 20
    img.save(out)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--data", default=DATA)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    for name in ("day", "render", "golden"):
        s = sub.add_parser(name)
        s.add_argument("--out", default=None)
        if name == "render":
            s.add_argument("--market", action="store_true")
    args = ap.parse_args(argv)
    model = Model(args.data)
    if args.cmd == "check":
        rep = check(model, load_landmarks())
        for line in rep.lines():
            print(line)
        print("schedules check: %d errors, %d warnings, %d info"
              % (rep.count("error"), rep.count("warning"), rep.count("info")))
        return 1 if rep.count("error") else 0
    if args.cmd == "render":
        render(model, args.out or "day.png", args.market)
        return 0
    text = day_markdown(model) if args.cmd == "day" else json.dumps(golden(model), indent=1) + "\n"
    if args.out:
        with open(args.out, "w", encoding="utf-8") as fh:
            fh.write(text)
    else:
        sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
