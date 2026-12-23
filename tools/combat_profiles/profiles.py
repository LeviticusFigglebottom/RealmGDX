#!/usr/bin/env python3
"""Combat profiles: check, resolve and draw data/combat/profiles.json.

data/combat/profiles.json holds the third-person (tp) and first-person (fp)
timing tables from docs/COMBAT_CONTROLS_AUDIT_SPEC.md section 4. Game code does
not read it yet; the Camera and combat track ports ActionFSM onto it. This tool
gives that port a fixed target:

  check    validate the file against the spec's own rules and the weapon data
  resolve  print or write every archetype's final numbers per profile
           (docs/combat-profiles/resolved.json is what the GDScript loader
           must reproduce)
  table    the resolved numbers as a Markdown table
  render   a timeline picture of windup / active / recovery per archetype

Usage (from the repo root):
  python3 tools/combat_profiles/profiles.py check
  python3 tools/combat_profiles/profiles.py resolve --out docs/combat-profiles/resolved.json
  python3 tools/combat_profiles/profiles.py table --out docs/combat-profiles/RESOLVED.md
  python3 tools/combat_profiles/profiles.py render --out docs/combat-profiles/timelines.png

Exit code of check: 0 when there are no errors (warnings and info are fine).
"""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
PROFILES = os.path.join(ROOT, "data", "combat", "profiles.json")
WEAPONS = os.path.join(ROOT, "data", "combat", "weapons.json")
FEEDBACK = os.path.join(ROOT, "data", "combat", "feedback.json")
LOADOUT_GD = os.path.join(ROOT, "game", "combat", "weapon_loadout_controller.gd")
# What the voxel weapons really cover, written by game/combat/tests/measure_weapon_reach.gd.
MEASURED = os.path.join(ROOT, "docs", "combat-profiles", "measured_reach.json")
REACH_TOLERANCE_M = 0.05

PROFILE_KEYS = ("tp", "fp")
MELEE_ATTACKS = ("light", "heavy")

# The spec's own summary line (section 4.3, last paragraph): third person,
# light attack. Family -> (total frames, stamina, parry ms, i-frames ms).
SPEC_SUMMARY_TP = {
    "dagger": (27, 10, 150, 367),
    "one_hand_shield": (44, 17, 167, 300),
    "polearm": (56, 20, 117, 267),
    "staff": (46, 10, 133, 300),
    "two_hand_heavy": (73, 28, 100, 250),
}


# ---------------------------------------------------------------------------
# helpers

def roundi(x: float) -> int:
    """GDScript roundi: round half away from zero."""
    return int(math.floor(abs(x) + 0.5)) * (1 if x >= 0 else -1)


def ms(frames: int, fps: int) -> int:
    return roundi(frames * 1000.0 / fps)


def load_json(path: str):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def load_weapons_json(path: str = WEAPONS) -> dict:
    d = load_json(path)
    out = {}
    for group in ("melee", "ranged"):
        for w in d.get(group, []):
            out[w["id"]] = w
    return out


_FALLBACK_LINE = re.compile(r'^\s*"(wpn\.[a-z_.]+)":\s*\{(.*)\},?\s*$')


def load_fallback_weapons(path: str = LOADOUT_GD) -> dict:
    """Read FALLBACK_WEAPONS from weapon_loadout_controller.gd (one entry per line)."""
    out = {}
    if not os.path.exists(path):
        return out
    inside = False
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            if line.startswith("const FALLBACK_WEAPONS"):
                inside = True
                continue
            if inside and line.startswith("}"):
                break
            if not inside:
                continue
            m = _FALLBACK_LINE.match(line)
            if not m:
                continue
            body = m.group(2)
            entry = {"id": m.group(1)}
            r = re.search(r'"reach_m":\s*([0-9.]+)', body)
            if r:
                entry["reach_m"] = float(r.group(1))
            h = re.search(r'"hands":\s*(\[[0-9, ]+\]|[0-9]+)', body)
            if h:
                entry["hands"] = json.loads(h.group(1))
            for k in ("draw_time", "hold_time"):
                v = re.search(r'"%s":\s*([0-9.]+)' % k, body)
                if v:
                    entry[k] = float(v.group(1))
            out[m.group(1)] = entry
    return out


def hands_list(h) -> list:
    return h if isinstance(h, list) else [h]


# ---------------------------------------------------------------------------
# resolve

def _scale_cancel(cancel: dict, fm: float) -> dict:
    out = {}
    for k, v in cancel.items():
        if k == "windup" and isinstance(v, list):
            out[k] = [roundi(v[0] * fm), roundi(v[1] * fm)]
        elif k == "recovery_from" and isinstance(v, (int, float)) and v > 0:
            out[k] = roundi(v * fm)
        else:
            out[k] = v
    return out


def resolve_one(doc: dict, arch: dict, prof: str) -> dict:
    """Final numbers for one archetype in one profile.

    Reading of spec 4.2 used here (inferred where the spec is silent):
    frame_mult scales the attack frames (windup / active / recovery, chain-from,
    cancel frames, hyper-armour windup frame); poise_mult scales poise damage;
    parry_mult scales the parry window. Dodge, block, stamina and hit-stop are
    family values. Frames are rounded half away from zero after multiplying.
    """
    fps = doc["fps"]
    fam = doc["families"][arch["family"]]
    p = fam[prof]
    base = fam["tp"]        # parry window, guard and protected dodge frames hold in both views
    fm, pm, parm = arch["frame_mult"], arch["poise_mult"], arch["parry_mult"]
    out = {
        "key": arch["key"],
        "weapon_id": arch["weapon_id"],
        "family": arch["family"],
        "profile": prof,
        "reach_m": arch["reach_m"],
        "thrust_reach_m": arch.get("thrust_reach_m"),
    }
    if "arc_deg" in fam:
        out["arc_deg"] = fam["arc_deg"]
    if fam.get("ranged") and "draw_full_f" in p:
        out["draw_full_f"] = roundi(p["draw_full_f"] * fm)
        out["release_a_f"] = p["release_a_f"]
        out["recovery_f"] = roundi(p["recovery_f"] * fm)
        out["chain_from_f"] = roundi(p["chain_from_f"] * fm)
        out["hold_before_sway_f"] = p["hold_before_sway_f"]
        out["stamina"] = dict(p["stamina"])
        out["poise_full_draw"] = roundi(p["poise_full_draw"] * pm)
    else:
        for atk in MELEE_ATTACKS:
            w = p[atk]
            out[atk] = {
                "w": roundi(w["w"] * fm),
                "a": roundi(w["a"] * fm),
                "r": roundi(w["r"] * fm),
            }
            out[atk]["total"] = out[atk]["w"] + out[atk]["a"] + out[atk]["r"]
            out[atk]["total_ms"] = ms(out[atk]["total"], fps)
        out["stamina"] = dict(p["stamina"])
        out["poise"] = {k: roundi(v * pm) for k, v in p["poise"].items()}
        out["chain_from_f"] = roundi(p["chain_from_f"] * fm)
        out["cancel"] = _scale_cancel(p["cancel"], fm)
        ha = dict(p.get("hyper_armour", {}))
        if "heavy_windup_from_f" in ha:
            ha["heavy_windup_from_f"] = roundi(ha["heavy_windup_from_f"] * fm)
        out["hyper_armour"] = ha
        out["move_mult"] = p["move_mult"]
        out["lunge_m"] = p["lunge_m"]
    out["parry_f"] = roundi(p.get("parry_f", base.get("parry_f", 0)) * parm)
    out["parry_ms"] = ms(out["parry_f"], fps)
    out["hitstop_ms"] = dict(p["hitstop_ms"])
    out["block"] = dict(p.get("block", base["block"]))
    out["dodge"] = dict({"iframes_f": base["dodge"]["iframes_f"]}, **p["dodge"])
    out["dodge"]["iframes_ms"] = ms(out["dodge"]["iframes_f"], fps)
    return out


def resolve_all(doc: dict) -> dict:
    res = {"source": "data/combat/profiles.json", "version": doc["version"], "fps": doc["fps"], "archetypes": {}}
    for arch in doc["archetypes"]:
        res["archetypes"][arch["key"]] = {prof: resolve_one(doc, arch, prof) for prof in PROFILE_KEYS}
    return res


# ---------------------------------------------------------------------------
# check

class Report:
    def __init__(self):
        self.items = []  # (level, code, text)

    def add(self, level, code, text):
        self.items.append((level, code, text))

    def count(self, level):
        return sum(1 for i in self.items if i[0] == level)

    def lines(self):
        order = {"error": 0, "warning": 1, "info": 2}
        for level, code, text in sorted(self.items, key=lambda i: (order[i[0]], i[1])):
            yield "%-7s %-5s %s" % (level.upper(), code, text)


def _is_frames(v) -> bool:
    return isinstance(v, int) and not isinstance(v, bool) and v >= 0


def check(doc: dict, weapons: dict | None = None, fallback: dict | None = None,
          feedback: dict | None = None, measured: dict | None = None) -> Report:
    rep = Report()
    weapons = weapons or {}
    fallback = fallback or {}
    if measured is None:
        measured = load_json(MEASURED).get("archetypes", {}) if os.path.exists(MEASURED) else {}

    # P01 header
    for k, want in (("schema", "realm-combat/1"), ("id", "profiles")):
        if doc.get(k) != want:
            rep.add("error", "P01", "header %s is %r, expected %r" % (k, doc.get(k), want))
    for k in ("version", "doc", "fps", "profiles", "shared", "families", "archetypes"):
        if k not in doc:
            rep.add("error", "P01", "missing top-level key %r" % k)
    if rep.count("error"):
        return rep
    fps = doc["fps"]
    if fps != 60:
        rep.add("error", "P01", "fps is %r; the spec's frame tables are at 60" % fps)

    fams = doc["families"]
    archs = doc["archetypes"]

    # P02 families and archetypes agree
    keys = [a["key"] for a in archs]
    if len(set(keys)) != len(keys):
        rep.add("error", "P02", "duplicate archetype keys")
    for a in archs:
        if a["family"] not in fams:
            rep.add("error", "P02", "%s: unknown family %r" % (a["key"], a["family"]))
    for fk, f in fams.items():
        want = sorted(a["key"] for a in archs if a["family"] == fk)
        if sorted(f.get("members", [])) != want:
            rep.add("error", "P02", "%s: members %s do not match archetypes %s" % (fk, f.get("members"), want))
        for prof in PROFILE_KEYS:
            if prof not in f:
                rep.add("error", "P02", "%s: no %s profile" % (fk, prof))
    if rep.count("error"):
        return rep

    # P03 frame values are whole, chain and cancel sit inside the swing
    for fk, f in fams.items():
        for prof in PROFILE_KEYS:
            p = f[prof]
            where = "%s.%s" % (fk, prof)
            if f.get("ranged") and "draw_full_f" in p:
                for k in ("draw_full_f", "release_a_f", "recovery_f", "hold_before_sway_f"):
                    if not _is_frames(p.get(k)) or p.get(k) == 0:
                        rep.add("error", "P03", "%s.%s must be a positive whole frame count" % (where, k))
            else:
                for atk in MELEE_ATTACKS:
                    for part in ("w", "a", "r"):
                        v = p[atk][part]
                        if not _is_frames(v) or v == 0:
                            rep.add("error", "P03", "%s.%s.%s must be a positive whole frame count" % (where, atk, part))
                r = p["light"]["r"]
                if not (0 < p["chain_from_f"] < r):
                    rep.add("error", "P03", "%s: chain_from_f %s is not inside light recovery (1..%d)" % (where, p["chain_from_f"], r - 1))
                c = p.get("cancel", {})
                rf = c.get("recovery_from")
                if isinstance(rf, int) and not (0 <= rf < r):
                    rep.add("error", "P03", "%s: cancel.recovery_from %s is past light recovery %d" % (where, rf, r))
                wu = c.get("windup")
                if isinstance(wu, list) and not (0 <= wu[0] <= wu[1] < p["light"]["w"]):
                    rep.add("error", "P03", "%s: cancel.windup %s is not inside light windup %d" % (where, wu, p["light"]["w"]))
                if isinstance(rf, int) and rf < p["chain_from_f"] and prof == "tp":
                    rep.add("info", "P03", "%s: dodge/block cancel opens (frame %d) before chain (frame %d)" % (where, rf, p["chain_from_f"]))
            if prof != "tp":
                continue
            if not _is_frames(p.get("parry_f", 0)):
                rep.add("error", "P03", "%s.parry_f must be whole frames" % where)
            if not _is_frames(p["dodge"].get("iframes_f")):
                rep.add("error", "P03", "%s.dodge.iframes_f must be whole frames" % where)

    # P04 the spec's own summary line (tp light)
    for fk, (tot, stam, parry_ms, if_ms) in SPEC_SUMMARY_TP.items():
        p = fams[fk]["tp"]
        got = (p["light"]["w"] + p["light"]["a"] + p["light"]["r"], p["stamina"]["light"],
               ms(p["parry_f"], fps), ms(p["dodge"]["iframes_f"], fps))
        if got != (tot, stam, parry_ms, if_ms):
            rep.add("error", "P04", "%s tp light (total f, stamina, parry ms, i-frame ms) is %s; spec summary says %s"
                    % (fk, got, (tot, stam, parry_ms, if_ms)))

    # P05 first person is shorter in every timing row, cheaper in light stamina, and protected as third person is
    for fk, f in fams.items():
        tp, fp = f["tp"], f["fp"]
        if f.get("ranged") and "draw_full_f" in tp:
            for k in ("draw_full_f", "recovery_f"):
                if not fp[k] < tp[k]:
                    rep.add("error", "P05", "%s: fp %s %d is not shorter than tp %d" % (fk, k, fp[k], tp[k]))
            if fp["hold_before_sway_f"] > tp["hold_before_sway_f"]:
                rep.add("info", "P05", "%s: fp holds longer before sway (%d f vs %d f); the spec's table chooses this, the one timing where fp is more forgiving"
                        % (fk, fp["hold_before_sway_f"], tp["hold_before_sway_f"]))
            if not fp["stamina"]["draw"] < tp["stamina"]["draw"]:
                rep.add("error", "P05", "%s: fp draw stamina is not cheaper" % fk)
        else:
            for atk in MELEE_ATTACKS:
                t = sum(tp[atk][x] for x in "war")
                q = sum(fp[atk][x] for x in "war")
                if not q < t:
                    rep.add("error", "P05", "%s %s: fp total %d is not shorter than tp %d" % (fk, atk, q, t))
                for x in "war":
                    if fp[atk][x] > tp[atk][x]:
                        rep.add("error", "P05", "%s %s.%s: fp %d longer than tp %d" % (fk, atk, x, fp[atk][x], tp[atk][x]))
            if not fp["stamina"]["light"] < tp["stamina"]["light"]:
                rep.add("error", "P05", "%s: fp light stamina is not cheaper" % fk)
            if not fp["chain_from_f"] < tp["chain_from_f"]:
                rep.add("error", "P05", "%s: fp chain is not earlier" % fk)
        own = [k for k in ("parry_f", "block") if k in fp] + (["dodge.iframes_f"] if "iframes_f" in fp["dodge"] else [])
        if own:
            rep.add("error", "P05", "%s: fp has its own %s; what protects him is tp's in both views" % (fk, ", ".join(own)))
        if fp.get("hyper_armour"):
            rep.add("error", "P05", "%s: fp has hyper armour; spec 4.1 says none in first person" % fk)

    # P06 profile-level rules
    pr = doc["profiles"]
    costs = [doc["shared"].get(prof, {}).get("dodge_stamina") for prof in PROFILE_KEYS]
    if costs[0] is None or costs[0] != costs[1]:
        rep.add("error", "P06", "a dodge must cost the same in both views, not %s" % costs)
    if not 60 <= doc["shared"].get("guard_arc_deg", 0) <= 180:
        rep.add("error", "P06", "shared.guard_arc_deg must be 60 to 180 degrees, one for both views")
    for prof, cap in (("tp", 0.0), ("fp", 0.15)):
        p = pr.get(prof, {})
        if "block_arc_deg" in p or "block_arc_cos" in p:
            rep.add("error", "P06", "profile %s has a block arc of its own; it is shared.guard_arc_deg" % prof)
        if abs(p.get("forgiveness_capsule_m", -1) - cap) > 1e-9:
            rep.add("error", "P06", "profile %s forgiveness capsule should be %s m" % (prof, cap))

    # P07 archetypes against the weapon data
    if not measured:
        rep.add("warning", "P07", "docs/combat-profiles/measured_reach.json is missing: reach is not checked "
                "(run game/combat/tests/measure_weapon_reach.gd)")
    for fkey, fam in fams.items():
        if fam.get("ranged") and "draw_full_f" in fam.get("tp", {}):
            continue
        arc = fam.get("arc_deg")
        if not isinstance(arc, (int, float)) or not 30 <= arc <= 180:
            rep.add("error", "P07", "%s: arc_deg %r must be a hit cone of 30 to 180 degrees" % (fkey, arc))
    for a in archs:
        wid = a["weapon_id"]
        fam = fams[a["family"]]
        if weapons and wid not in weapons:
            rep.add("error", "P07", "%s: weapon %s is not in data/combat/weapons.json" % (a["key"], wid))
            continue
        fb = fallback.get(wid)
        if fallback and fb is None:
            rep.add("warning", "P07", "%s: weapon %s has no FALLBACK_WEAPONS row" % (a["key"], wid))
        if fam.get("ranged") and "draw_full_f" in fam["tp"]:
            if a["reach_m"] is not None:
                rep.add("error", "P07", "%s: a bow has no melee reach (null)" % a["key"])
            w = weapons.get(wid, {})
            if "draw_time" in w and roundi(w["draw_time"] * fps) != fam["tp"]["draw_full_f"]:
                rep.add("warning", "P07", "%s: tp draw %d f, weapons.json draw_time %.2f s (%d f)"
                        % (a["key"], fam["tp"]["draw_full_f"], w["draw_time"], roundi(w["draw_time"] * fps)))
            if "hold_time" in w and roundi(w["hold_time"] * fps) != fam["tp"]["hold_before_sway_f"]:
                rep.add("warning", "P07", "%s: tp hold %d f, weapons.json hold_time %.2f s"
                        % (a["key"], fam["tp"]["hold_before_sway_f"], w["hold_time"]))
            continue
        m = measured.get(a["key"]) if measured else None
        if measured and m is None:
            rep.add("warning", "P07", "%s: no row in measured_reach.json" % a["key"])
        if a["reach_m"] is None:
            rep.add("error", "P07", "%s: a melee archetype needs reach_m" % a["key"])
            continue
        if m is not None:
            # Cuts against cuts, thrusts against thrusts: a lunge carries the point much further than a cut.
            for field, what in (("reach_m", "cuts"), ("thrust_reach_m", "thrusts")):
                have, want = a.get(field), m.get(field)
                if have is None:
                    rep.add("error", "P07", "%s: a melee archetype needs %s" % (a["key"], field))
                elif want is None:
                    rep.add("warning", "P07", "%s: no %s in measured_reach.json" % (a["key"], field))
                elif abs(have - want) > REACH_TOLERANCE_M + 1e-9:
                    rep.add("error", "P07", "%s: %s %.2f m, the voxel weapon's tip was measured at %.2f m in its %s within 30 degrees of the aim (tolerance %.2f)"
                            % (a["key"], field, have, want, what, REACH_TOLERANCE_M))
            if m.get("side_reach_m") is not None and m["side_reach_m"] > m["reach_m"] + REACH_TOLERANCE_M:
                rep.add("info", "P07", "%s: side reach %.2f m, beyond its %.2f m ahead (contact decides side hits)"
                        % (a["key"], m["side_reach_m"], m["reach_m"]))
            arc = fam.get("arc_deg")
            if isinstance(arc, (int, float)) and m.get("arc_deg"):
                lo, hi = m["arc_deg"]
                swept = 2.0 * max(abs(lo), abs(hi))
                if arc > max(swept + 10.0, 30.0):      # 30 is the narrowest cone there is: a push sweeps less
                    rep.add("error", "P07", "%s: family cone %d degrees is wider than the tip sweeps (%.0f measured)"
                            % (a["key"], arc, swept))
        w = weapons.get(wid)
        if w is not None and "reach_m" in w and fb is not None and "reach_m" in fb and abs(w["reach_m"] - fb["reach_m"]) > 1e-9:
            rep.add("warning", "P07", "%s: weapons.json reach_m %.2f differs from FALLBACK_WEAPONS %.2f (the nominal reach must agree)"
                    % (a["key"], w["reach_m"], fb["reach_m"]))
        if w is not None and a["hands"] not in hands_list(w.get("hands", a["hands"])):
            rep.add("warning", "P07", "%s: spec says %d-handed, weapons.json hands %s"
                    % (a["key"], a["hands"], w.get("hands")))
        if fb is not None and "hands" in fb and a["hands"] not in hands_list(fb["hands"]):
            rep.add("warning", "P07", "%s: spec says %d-handed, FALLBACK_WEAPONS hands %s" % (a["key"], a["hands"], fb["hands"]))

    # P08 resolved numbers stay sane after the multipliers
    res = resolve_all(doc)
    for key, by in res["archetypes"].items():
        for prof, r in by.items():
            if "light" in r:
                if not (0 < r["chain_from_f"] < r["light"]["r"]):
                    rep.add("error", "P08", "%s %s: chain frame %d falls outside resolved recovery %d"
                            % (key, prof, r["chain_from_f"], r["light"]["r"]))
                rf = r["cancel"].get("recovery_from")
                if isinstance(rf, int) and rf >= r["light"]["r"]:
                    rep.add("error", "P08", "%s %s: cancel frame %d falls outside resolved recovery %d"
                            % (key, prof, rf, r["light"]["r"]))
        tp, fp = by["tp"], by["fp"]
        if "light" in tp and not fp["light"]["total"] < tp["light"]["total"]:
            rep.add("error", "P08", "%s: resolved fp light is not shorter than tp" % key)

    # P09 telegraph floor for NPCs (spec 4.4 item 5): NPCs use tp; windups under
    # the floor are clamped by the FSM, so this is info for the port.
    floor_ms = doc["shared"].get("telegraph_min_ms")
    fb_floor = (feedback or {}).get("telegraph_min_ms")
    if feedback is not None and fb_floor is None:
        rep.add("warning", "P09", "data/combat/feedback.json has no telegraph_min_ms yet (spec 4.4 item 5 puts it there; this file copies %s)" % floor_ms)
    elif feedback is not None and fb_floor != floor_ms:
        rep.add("error", "P09", "telegraph_min_ms %s here, %s in feedback.json" % (floor_ms, fb_floor))
    if floor_ms:
        floor_f = int(math.ceil(floor_ms * fps / 1000.0))
        clamped = []
        for key, by in res["archetypes"].items():
            r = by["tp"]
            for atk in MELEE_ATTACKS:
                if atk in r and r[atk]["w"] < floor_f:
                    clamped.append("%s %s %d f" % (key, atk, r[atk]["w"]))
        if clamped:
            rep.add("info", "P09", "%d NPC (tp) windups are under the %d f telegraph floor and get clamped up by the FSM: %s"
                    % (len(clamped), floor_f, ", ".join(clamped)))
    return rep


# ---------------------------------------------------------------------------
# table and render

def markdown_table(res: dict) -> str:
    lines = [
        "# Resolved combat profiles",
        "",
        "Generated by `python3 tools/combat_profiles/profiles.py table` from `data/combat/profiles.json`. "
        "Frames at %d fps; archetype multipliers applied and rounded half away from zero. "
        "Do not edit by hand." % res["fps"],
        "",
        "| Archetype | View | Light w/a/r (ms) | Heavy w/a/r (ms) | Stamina L/H | Poise L/H | Parry | Chain from | Dodge i-frames | Reach |",
        "|---|---|---|---|---|---|---|---|---|---|",
    ]
    for key, by in res["archetypes"].items():
        for prof in PROFILE_KEYS:
            r = by[prof]
            if "light" in r:
                lt = "%d/%d/%d (%d)" % (r["light"]["w"], r["light"]["a"], r["light"]["r"], r["light"]["total_ms"])
                hv = "%d/%d/%d (%d)" % (r["heavy"]["w"], r["heavy"]["a"], r["heavy"]["r"], r["heavy"]["total_ms"])
                st = "%d / %d" % (r["stamina"]["light"], r["stamina"]["heavy"])
                po = "%d / %d" % (r["poise"]["light"], r["poise"]["heavy"])
                ch = "%d" % r["chain_from_f"]
            else:
                lt = "draw %d f, release %d, recover %d" % (r["draw_full_f"], r["release_a_f"], r["recovery_f"])
                hv = "hold %d f before sway" % r["hold_before_sway_f"]
                st = "draw %d, %d/s held" % (r["stamina"]["draw"], r["stamina"]["per_s_held"])
                po = "%d at full draw" % r["poise_full_draw"]
                ch = "n/a"
            parry = "%d f (%d ms)" % (r["parry_f"], r["parry_ms"]) if r["parry_f"] else "none"
            dodge = "%d f (%d ms), %.1f m %s" % (r["dodge"]["iframes_f"], r["dodge"]["iframes_ms"],
                                                r["dodge"]["distance_m"], r["dodge"]["kind"])
            reach = "%.2f m" % r["reach_m"] if r["reach_m"] is not None else "n/a"
            if r.get("thrust_reach_m") is not None:
                reach += ", thrust %.2f m" % r["thrust_reach_m"]
            if prof == "fp" and r["reach_m"] is not None:
                reach += " + 0.15"
            lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |"
                         % (key if prof == "tp" else "", prof, lt, hv, st, po, parry, ch, dodge, reach))
    lines.append("")
    return "\n".join(lines)


COLOURS = {"w": (214, 170, 84), "a": (190, 64, 52), "r": (92, 110, 140), "bg": (24, 22, 20),
           "text": (232, 224, 208), "grid": (60, 56, 50), "chain": (120, 200, 120)}


def render(res: dict, out: str) -> None:
    from PIL import Image, ImageDraw

    rows = []
    for key, by in res["archetypes"].items():
        for prof in PROFILE_KEYS:
            r = by[prof]
            if "light" in r:
                rows.append((key, prof, r))
    px_per_f = 6
    left, top, row_h = 230, 40, 22
    max_f = max(r["heavy"]["total"] for _, _, r in rows)
    width = left + 2 * (max_f * px_per_f) + 80
    height = top + len(rows) * row_h + 40
    img = Image.new("RGB", (width, height), COLOURS["bg"])
    d = ImageDraw.Draw(img)
    col_x = (left, left + max_f * px_per_f + 40)
    d.text((col_x[0], 10), "LIGHT  (windup / ACTIVE / recovery, 1 px = %.1f ms)" % (1000.0 / res["fps"] / px_per_f), fill=COLOURS["text"])
    d.text((col_x[1], 10), "HEAVY", fill=COLOURS["text"])
    for i, (key, prof, r) in enumerate(rows):
        y = top + i * row_h
        if prof == "tp":
            d.line([(0, y - 2), (width, y - 2)], fill=COLOURS["grid"])
        d.text((8, y + 4), "%s %s" % (key if prof == "tp" else "", prof), fill=COLOURS["text"])
        for c, atk in enumerate(MELEE_ATTACKS):
            x = col_x[c]
            for part in "war":
                n = r[atk][part]
                d.rectangle([x, y + 3, x + n * px_per_f - 1, y + row_h - 5], fill=COLOURS[part])
                x += n * px_per_f
            d.text((x + 4, y + 4), "%d ms" % r[atk]["total_ms"], fill=COLOURS["text"])
            if atk == "light":
                cx = col_x[c] + (r["light"]["w"] + r["light"]["a"] + r["chain_from_f"]) * px_per_f
                d.line([(cx, y + 1), (cx, y + row_h - 3)], fill=COLOURS["chain"], width=2)
    d.text((8, height - 22), "green tick: chain-from frame. Generated from data/combat/profiles.json.", fill=COLOURS["text"])
    img.save(out)


# ---------------------------------------------------------------------------
# CLI

def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--profiles", default=PROFILES)
    ap.add_argument("--weapons", default=WEAPONS)
    ap.add_argument("--feedback", default=FEEDBACK)
    ap.add_argument("--loadout-gd", default=LOADOUT_GD)
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("check")
    c.add_argument("--json", action="store_true", help="print findings as JSON")
    for name in ("resolve", "table", "render"):
        s = sub.add_parser(name)
        s.add_argument("--out", default=None)
    s = sub.add_parser("verify-resolved", help="exit 1 if --file differs from a fresh resolve")
    s.add_argument("--file", default=os.path.join(ROOT, "docs", "combat-profiles", "resolved.json"))
    args = ap.parse_args(argv)

    doc = load_json(args.profiles)
    if args.cmd == "check":
        weapons = load_weapons_json(args.weapons) if os.path.exists(args.weapons) else {}
        fallback = load_fallback_weapons(args.loadout_gd)
        feedback = load_json(args.feedback) if os.path.exists(args.feedback) else None
        rep = check(doc, weapons, fallback, feedback)
        if args.json:
            print(json.dumps([{"level": l, "code": c, "text": t} for l, c, t in rep.items], indent=2))
        else:
            for line in rep.lines():
                print(line)
            print("profiles check: %d errors, %d warnings, %d info"
                  % (rep.count("error"), rep.count("warning"), rep.count("info")))
        return 1 if rep.count("error") else 0
    res = resolve_all(doc)
    if args.cmd == "resolve":
        text = json.dumps(res, indent=2) + "\n"
        if args.out:
            with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(text)
        else:
            sys.stdout.write(text)
        return 0
    if args.cmd == "table":
        text = markdown_table(res)
        if args.out:
            with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(text)
        else:
            sys.stdout.write(text)
        return 0
    if args.cmd == "render":
        render(res, args.out or "timelines.png")
        return 0
    if args.cmd == "verify-resolved":
        have = load_json(args.file)
        if have != json.loads(json.dumps(res)):
            print("resolved.json is stale: run resolve --out %s" % args.file)
            return 1
        print("resolved.json matches data/combat/profiles.json")
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
