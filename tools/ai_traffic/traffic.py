#!/usr/bin/env python3
"""Check, tabulate and draw the valley road traffic and wildlife data in data/ai/.

AI spec docs/AI_BEHAVIOR_AUDIT_SPEC.md sections 3 and 4 (PR #31). Game code does not read the files yet.

    python3 tools/ai_traffic/traffic.py check
    python3 tools/ai_traffic/traffic.py table  --out docs/ai-traffic/TRAFFIC.md
    python3 tools/ai_traffic/traffic.py render --out docs/ai-traffic/valley_map.png
"""
from __future__ import annotations

import argparse
import json
import math
import re
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TRAFFIC = ROOT / "data/ai/road_traffic.json"
WILDLIFE = ROOT / "data/ai/wildlife.json"
BUILDER = ROOT / "game/scenes/valley/valley_landscape_builder.gd"
ENCOUNTERS = ROOT / "game/scenes/valley/valley_combat_encounters.gd"
FORAGE = ROOT / "game/gather/forage_hunt.gd"
MEADOW = ROOT / "data/biomes/temperate_meadow.json"
VIGNETTES = ROOT / "data/world/roadside_vignettes.json"  # added by PR #35; optional here
KIND_CLASS = {1: {"arterial"}, 2: {"lane", "trail"}}
GAITS = ("sneak", "walk", "run", "sprint")
DEN_XZ = (108.0, 136.0)
SWEEP_STEP_M = 10.0


@dataclass
class Finding:
    level: str
    code: str
    msg: str

    def __str__(self) -> str:
        return f"{self.level.upper():7} {self.code} {self.msg}"


def load(p: Path) -> dict:
    return json.loads(p.read_text())


def round_half_up(x: float) -> float:
    return math.floor(x + 0.5)


# ---------------------------------------------------------------- game code readers

def catmull_rom(ctrl: list[tuple], segs: int = 8) -> list[tuple]:
    """valley_landscape_builder.gd _sample_catmull_rom, line for line."""
    out = []
    n = len(ctrl)
    for i in range(n - 1):
        p0, p1, p2, p3 = ctrl[max(0, i - 1)], ctrl[i], ctrl[i + 1], ctrl[min(n - 1, i + 2)]
        steps = segs if i < n - 2 else segs + 1
        for s in range(steps):
            t = s / segs
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t
                                    + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                    + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in (0, 1)))
    return out


def read_roads(path: Path = BUILDER) -> dict:
    text = path.read_text()
    block = text[text.index("var road_defs: Array[Dictionary] = ["):]
    block = block[:block.index("\n\t]\n")]
    roads = {}
    for m in re.finditer(r'"id":\s*"(\w+)",\s*"kind":\s*(\d+),\s*"hw":\s*([\d.]+),\s*"pts":\s*\[(.*?)\]', block, re.S):
        pts = [(float(a), float(b)) for a, b in re.findall(r"Vector2\(([-\d.]+),\s*([-\d.]+)\)", m.group(4))]
        poly = catmull_rom(pts)
        length = sum(math.dist(a, b) for a, b in zip(poly, poly[1:]))
        roads[m.group(1)] = {"kind": int(m.group(2)), "hw": float(m.group(3)), "ctrl": pts, "poly": poly, "length": length}
    return roads


def read_landmarks(path: Path = BUILDER) -> dict:
    text = path.read_text()
    block = text[text.index("landmarks = {"):]
    block = block[:block.index("\n\t}\n")]
    return {k: (float(x), float(z)) for k, x, z in
            re.findall(r'"(\w+)":\s*g\.call\(([-\d.]+),\s*([-\d.]+)\)', block)}


def read_spook(path: Path = FORAGE) -> dict:
    return {k: float(v) for k, v in re.findall(r'"(\w+)":\s*\{[^}]*spook_dist\s*=\s*([\d.]+)', path.read_text())}


def read_stag_rule(path: Path = ENCOUNTERS) -> dict:
    t = path.read_text()
    out = {}
    for k in ("STAG_SPRINT_FLEE_RADIUS_M", "STAG_WALK_FLEE_RADIUS_M"):
        m = re.search(rf"const {k} := ([\d.]+)", t)
        if m:
            out[k] = float(m.group(1))
    return out


# ---------------------------------------------------------------- geometry

def seg_dist(p, a, b) -> float:
    ab = (b[0] - a[0], b[1] - a[1])
    l2 = ab[0] ** 2 + ab[1] ** 2
    t = 0.0 if l2 < 1e-9 else max(0.0, min(1.0, ((p[0] - a[0]) * ab[0] + (p[1] - a[1]) * ab[1]) / l2))
    return math.dist(p, (a[0] + ab[0] * t, a[1] + ab[1] * t))


def poly_dist(p, poly) -> float:
    return min(seg_dist(p, a, b) for a, b in zip(poly, poly[1:]))


def length_within(poly, centre, radius) -> float:
    """Length of the polyline inside a circle, by 0.5 m resampling."""
    total = 0.0
    for a, b in zip(poly, poly[1:]):
        L = math.dist(a, b)
        n = max(1, int(L / 0.5))
        for i in range(n):
            t = (i + 0.5) / n
            q = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
            if math.dist(q, centre) <= radius:
                total += L / n
    return total


# ---------------------------------------------------------------- traffic model

def slots_per_direction(length: float, spacing: float) -> int:
    return max(1, math.floor(length / spacing))


def slot_table(traffic: dict, roads: dict) -> list[dict]:
    rows = []
    for r in traffic["roads"]:
        geo = roads.get(r["id"])
        if not geo:
            continue
        cls = traffic["classes"][r["class"]]
        n = slots_per_direction(geo["length"], cls["spacing_m"])
        rows.append({"id": r["id"], "class": r["class"], "length": geo["length"], "per_dir": n,
                     "groups_per_km": 2 * n / (geo["length"] / 1000.0), "spec_per_km": cls["groups_per_km_both"],
                     "cart_min": cls.get("cart_slots_per_direction_min", 0)})
    return rows


def max_people(traffic: dict) -> int:
    return max(g["people"][1] for g in traffic["group_types"])


def moving_share(traffic: dict, minute: float) -> float:
    def mins(hhmm):
        h, m = hhmm.split(":")
        return int(h) * 60 + int(m)
    for b in traffic["time_of_day"]["bands"]:
        a, z = mins(b["from"]), mins(b["to"])
        inside = a <= minute < z if a < z else (minute >= a or minute < z)
        if inside:
            mv = b["moving"]
            if isinstance(mv, list):
                return mv[0] + (mv[1] - mv[0]) * ((minute - a) % 1440) / ((z - a) % 1440)
            return mv
    raise ValueError(f"minute {minute} not covered")


def crowd_sweep(traffic: dict, roads: dict, step: float = SWEEP_STEP_M) -> dict:
    """Worst point in the valley for the spawn caps.

    Over a day every slot's conveyor visits its whole road, so a slot can have a body near a player
    if any part of its road (plus the wobble) is inside the spawn ring: that is the worst case.
    The expected count weights each slot by the share of its road inside the ring.
    """
    ring = traffic["spawn"]["spawn_ring_m"]
    wob = traffic["slots"]["wobble_m"]
    rows = {r["id"]: r for r in slot_table(traffic, roads)}
    best = {"groups": (0, None), "carts": (0, None), "expected": (0.0, None), "expected_carts": (0.0, None)}
    lim = 260
    x = -lim
    while x <= lim:
        z = -lim
        while z <= lim:
            p = (x, z)
            g = carts = 0
            exp = exp_c = 0.0
            for rid, row in rows.items():
                poly = roads[rid]["poly"]
                d = poly_dist(p, poly)
                if d <= ring + wob:
                    g += 2 * row["per_dir"]
                    carts += 2 * row["cart_min"]
                if d <= ring:
                    share = length_within(poly, p, ring) / row["length"]
                    exp += 2 * row["per_dir"] * share
                    exp_c += 2 * row["cart_min"] * share
            if g > best["groups"][0]:
                best["groups"] = (g, p)
            if carts > best["carts"][0]:
                best["carts"] = (carts, p)
            if exp > best["expected"][0]:
                best["expected"] = (exp, p)
            if exp_c > best["expected_carts"][0]:
                best["expected_carts"] = (exp_c, p)
            z += step
        x += step
    return best


# ---------------------------------------------------------------- wildlife model

def wildlife_cells(w: dict, landmarks: dict) -> dict:
    pl = w["placement"]
    cell, bound = pl["cell_m"], pl["bounds_m"]
    total = allowed = 0
    cells = []
    k0 = -math.ceil(bound / cell)
    for i in range(k0, -k0):
        for j in range(k0, -k0):
            c = ((i + 0.5) * cell, (j + 0.5) * cell)
            if abs(c[0]) > bound or abs(c[1]) > bound:
                continue
            total += 1
            ok = True
            for ko in pl["keep_out"]:
                pts = [landmarks[n] for n in ko.get("from_landmarks", []) if n in landmarks]
                if "xz" in ko:
                    pts.append(tuple(ko["xz"]))
                if any(math.dist(c, q) < ko["radius_m"] for q in pts):
                    ok = False
            cells.append((c, ok))
            allowed += ok
    return {"total": total, "allowed": allowed, "cells": cells}


# ---------------------------------------------------------------- check

def check(traffic: dict, wild: dict, roads: dict, landmarks: dict, spook: dict, meadow: dict,
          stag: dict, vignettes: dict | None) -> list[Finding]:
    f: list[Finding] = []
    err = lambda c, m: f.append(Finding("error", c, m))
    warn = lambda c, m: f.append(Finding("warning", c, m))
    info = lambda c, m: f.append(Finding("info", c, m))

    # T01 headers
    for d, want in ((traffic, "road_traffic"), (wild, "wildlife")):
        if d.get("schema") != "realm-ai/1" or d.get("id") != want:
            err("T01", f"{want}: header must be schema realm-ai/1, id {want}")

    # T02 roads against the builder
    listed = {r["id"]: r for r in traffic["roads"]}
    for rid in sorted(set(roads) - set(listed)):
        err("T02", f"builder road {rid} is not in road_traffic.json")
    for rid, r in listed.items():
        geo = roads.get(rid)
        if geo is None:
            err("T02", f"{rid} is not a road in valley_landscape_builder.gd")
            continue
        if r["class"] not in traffic["classes"]:
            err("T02", f"{rid} class {r['class']} is not defined")
        if r["class"] not in KIND_CLASS.get(geo["kind"], set()):
            warn("T02", f"{rid} is class {r['class']} but builder kind {geo['kind']}")
        elif geo["kind"] == 2 and r["class"] == "trail":
            info("T02", f"{rid} is a trail in the spec; the builder draws it as kind 2 like the lanes")
        rel = abs(geo["length"] - r["spec_length_m"]) / r["spec_length_m"]
        if rel > 0.15:
            warn("T02", f"{rid} measures {geo['length']:.0f} m against the spec's ~{r['spec_length_m']} m")
    if any(x.level == "error" for x in f):
        return f

    # T03 slots
    rows = slot_table(traffic, roads)
    for row in rows:
        if abs(row["groups_per_km"] - row["spec_per_km"]) / row["spec_per_km"] > 0.25:
            info("T03", f"{row['id']}: {row['per_dir']} slot per direction on {row['length']:.0f} m gives "
                        f"{row['groups_per_km']:.1f} groups per km, spec ~{row['spec_per_km']}")
    art = [r for r in rows if r["class"] == "arterial"]
    if art and all(r["per_dir"] <= r["cart_min"] for r in art):
        warn("T03", "every arterial is shorter than two 220 m spacings, so it has 1 slot per direction and the "
                    "'at least 1 cart slot per direction' rule makes all arterial traffic carts")
    info("T03", f"{sum(2 * r['per_dir'] for r in rows)} slots in the valley "
                f"({sum(2 * r['cart_min'] for r in rows)} carts at the minimum)")

    # T04 spawn caps
    sw = crowd_sweep(traffic, roads)
    sp = traffic["spawn"]
    ring = sp["spawn_ring_m"]
    e, ep = sw["expected"]
    ec, ecp = sw["expected_carts"]
    lo = min(gt["people"][0] for gt in traffic["group_types"])
    hi = max_people(traffic)
    if e * lo > sp["max_road_people"] or e * hi > sp["max_road_people"]:
        warn("T04", f"on average {e:.1f} groups are inside the {ring} m ring near ({ep[0]:.0f},{ep[1]:.0f}), "
                    f"{e * lo:.0f} to {e * hi:.0f} people against the cap of {sp['max_road_people']}, so the spawner queues there")
    if ec > sp["max_carts"]:
        warn("T04", f"on average {ec:.1f} carts are inside the ring near ({ecp[0]:.0f},{ecp[1]:.0f}); cap {sp['max_carts']}")
    g, gp = sw["groups"]
    c, cp = sw["carts"]
    info("T04", f"worst case with the {traffic['slots']['wobble_m']} m wobble: {g} groups near ({gp[0]:.0f},{gp[1]:.0f}), "
                f"{c} carts near ({cp[0]:.0f},{cp[1]:.0f}) (caps {sp['max_road_people']} people, {sp['max_carts']} carts)")

    # T05 hooks
    for h in traffic["hooks"]:
        if "landmark" in h:
            lm = landmarks.get(h["landmark"])
            if lm is None:
                err("T05", f"hook {h['contract_type']} landmark {h['landmark']} not in the builder")
            elif tuple(h["pos_xz"]) != lm:
                err("T05", f"hook {h['contract_type']} at {h['pos_xz']} but landmark {h['landmark']} is at {list(lm)}")
    if vignettes is None:
        info("T05", "data/world/roadside_vignettes.json not present (PR #35); world_key not checked")
    else:
        keys = {v["key"] for v in vignettes.get("types", vignettes.get("vignettes", []))}
        for h in traffic["hooks"]:
            if h["world_key"] not in keys:
                err("T05", f"hook {h['contract_type']} world_key {h['world_key']} is not a World vignette key")
    renamed = [h for h in traffic["hooks"] if h["contract_type"] != h["world_key"]]
    if renamed:
        info("T05", "the anchor contract (spec 3.6) and World's catalogue name "
                    f"{len(renamed)} types differently: " + ", ".join(f"{h['contract_type']}={h['world_key']}" for h in renamed))
    camp = next(h for h in traffic["hooks"] if h["contract_type"] == "bandit_camp")
    for row in rows:
        inside = length_within(roads[row["id"]]["poly"], tuple(camp["pos_xz"]), camp["thin_radius_m"])
        if inside > 0:
            info("T05", f"{row['id']}: {inside:.0f} of {row['length']:.0f} m is in the camp's {camp['thin_radius_m']} m "
                        "empty zone until bandits_cleared")
            end = roads[row["id"]]["poly"][-1]
            if math.dist(end, tuple(camp["pos_xz"])) < camp["thin_radius_m"]:
                warn("T05", f"{row['id']} ends inside the camp zone, so its groups must turn back at the zone's edge "
                            "(in view of a player there) until bandits_cleared")

    # T06 wolf den and herd near roads
    for row in rows:
        d = poly_dist(DEN_XZ, roads[row["id"]]["poly"])
        if d < 40:
            warn("T06", f"{row['id']} passes {d:.0f} m from the wolf den; the spec thins traffic only at the bandit camp")
    for herd in wild["placement"]["fixed_herds"]:
        for row in rows:
            d = poly_dist(tuple(herd["xz"]), roads[row["id"]]["poly"])
            if d < herd["radius_m"] + wild["triggers"]["cart_wary_m"]:
                info("T06", f"{row['id']} passes {d:.0f} m from the {herd['id']} herd centre (radius {herd['radius_m']} m)")

    # T07 time of day covers the day once
    for minute in range(0, 1440, 5):
        try:
            s = moving_share(traffic, minute)
        except ValueError as ex:
            err("T07", str(ex))
            break
        if not 0 <= s <= 1:
            err("T07", f"share {s} at minute {minute} is outside 0..1")

    # W02 flee table, W03 spook_dist against ForageHunt
    gaits = wild["gaits"]
    for a in wild["animals"]:
        vals = [a["flee_m"][g] for g in GAITS]
        if vals != sorted(vals):
            err("W02", f"{a['id']} flee radius does not grow from sneak to sprint")
        base = a.get("spook_dist")
        if base is None:
            info("W02", f"{a['id']} flee radii are set by hand (no ForageHunt spook_dist)")
            continue
        for gname in GAITS:
            want = round_half_up(base * gaits[gname]["mult"])
            if a["flee_m"][gname] != want:
                err("W02", f"{a['id']} {gname} {a['flee_m'][gname]} m, spook_dist x multiplier gives {want:g} m")
        if spook.get(a["id"]) != base:
            err("W03", f"{a['id']} spook_dist {base} differs from forage_hunt.gd {spook.get(a['id'])}")

    # W04 species against the biome
    fauna = meadow.get("fauna", {})
    listed_fauna = {s for v in fauna.values() for s in v}
    for a in wild["animals"]:
        if a["id"] == "birds":
            continue
        if a["id"] not in listed_fauna:
            info("W04", f"{a['id']} is not in temperate_meadow's fauna list")
    rows_ids = {a["id"] for a in wild["animals"]}
    missing = sorted(s for s in listed_fauna if s not in rows_ids and s not in fauna.get("birds", []))
    if missing:
        info("W04", f"temperate_meadow fauna with no flee row: {', '.join(missing)}")

    # W05 placement
    cells = wildlife_cells(wild, landmarks)
    info("W05", f"{cells['allowed']} of {cells['total']} {wild['placement']['cell_m']} m cells inside the bounds can hold wildlife")
    for herd in wild["placement"]["fixed_herds"]:
        for ko in wild["placement"]["keep_out"]:
            if "xz" in ko and math.dist(tuple(herd["xz"]), tuple(ko["xz"])) < ko["radius_m"] + herd["radius_m"]:
                gap = math.dist(tuple(herd["xz"]), tuple(ko["xz"])) - herd["radius_m"]
                info("W05", f"the {herd['id']} herd's {herd['radius_m']} m range comes within {gap:.0f} m of the {ko['what']}")

    # W06 the stag rule this replaces
    red = next((a for a in wild["animals"] if a["id"] == "red_deer"), None)
    if red and stag:
        info("W06", f"stags today flee at {stag.get('STAG_WALK_FLEE_RADIUS_M', '?'):g} m walking and "
                    f"{stag.get('STAG_SPRINT_FLEE_RADIUS_M', '?'):g} m sprinting; the spec makes it "
                    f"{red['flee_m']['walk']:g} / {red['flee_m']['sprint']:g} m, and {red['flee_m']['sneak']:g} m sneaking")
    elif red:
        # The 16 / 9 m constants are gone from valley_combat_encounters.gd: the stags read this table by gait.
        info("W06", f"stags flee by gait from this table: {red['flee_m']['sneak']:g} m sneaking, {red['flee_m']['walk']:g} m walking, "
                    f"{red['flee_m']['run']:g} m running, {red['flee_m']['sprint']:g} m sprinting (the old 9 / 16 m rule is removed)")
    return f


# ---------------------------------------------------------------- outputs

def context():
    vig = load(VIGNETTES) if VIGNETTES.exists() else None
    return (load(TRAFFIC), load(WILDLIFE), read_roads(), read_landmarks(), read_spook(), load(MEADOW),
            read_stag_rule(), vig)


def table_md(ctx, findings) -> str:
    traffic, wild, roads = ctx[0], ctx[1], ctx[2]
    L = ["# Valley road traffic and wildlife", "",
         "Generated by `tools/ai_traffic/traffic.py table` from `data/ai/road_traffic.json` and "
         "`data/ai/wildlife.json` (AI spec sections 3 and 4). Do not edit by hand.", "",
         "## Roads and slots", "",
         "| Road | Class | Length (builder) | Spec | Slots per direction | Groups per km | Spec per km |",
         "|---|---|---|---|---|---|---|"]
    spec_len = {r["id"]: r["spec_length_m"] for r in traffic["roads"]}
    for row in slot_table(traffic, roads):
        L.append(f"| {row['id']} | {row['class']} | {row['length']:.0f} m | ~{spec_len[row['id']]} m | {row['per_dir']} | "
                 f"{row['groups_per_km']:.1f} | ~{row['spec_per_km']} |")
    L += ["", "Lengths are the builder's Catmull-Rom roads (8 samples per span). Slots per direction use "
          "max(1, floor(length / spacing)), which is inferred.", "",
          "## Share of groups moving", "", "| Hour | " + " | ".join(f"{h:02d}" for h in range(0, 24, 2)) + " |",
          "|---|" + "---|" * 12, "| Moving | " + " | ".join(f"{moving_share(traffic, h * 60):.0%}" for h in range(0, 24, 2)) + " |",
          "", "## Flee radius by gait", "", "| Animal | spook_dist | Sneak | Walk | Run | Sprint |", "|---|---|---|---|---|---|"]
    for a in wild["animals"]:
        sd = "-" if a.get("spook_dist") is None else f"{a['spook_dist']:g}"
        L.append(f"| {a['id']} | {sd} | " + " | ".join(f"{a['flee_m'][g]:g}" for g in GAITS) + " |")
    L += ["", f"Wary at {wild['wary_at_flee_mult']:g} x the flee radius.", "", "## Check findings", ""]
    L += [f"- {x}" for x in findings] + [""]
    return "\n".join(L)


def render(ctx, out: Path) -> None:
    from PIL import Image, ImageDraw
    traffic, wild, roads, landmarks = ctx[0], ctx[1], ctx[2], ctx[3]
    S, half = 900, 270
    k = S / (2 * half)
    to = lambda p: ((p[0] + half) * k, (p[1] + half) * k)
    img = Image.new("RGB", (S, S + 40), "white")
    d = ImageDraw.Draw(img)
    cells = wildlife_cells(wild, landmarks)
    cs = wild["placement"]["cell_m"] / 2
    for c, ok in cells["cells"]:
        a, b = to((c[0] - cs, c[1] - cs)), to((c[0] + cs, c[1] + cs))
        d.rectangle([a, b], fill=(222, 240, 214) if ok else (245, 222, 222), outline=(230, 230, 230))
    bnd = wild["placement"]["bounds_m"]
    d.rectangle([to((-bnd, -bnd)), to((bnd, bnd))], outline=(120, 160, 110))
    circle = lambda c, r, col, w=2: d.ellipse([to((c[0] - r, c[1] - r)), to((c[0] + r, c[1] + r))], outline=col, width=w)
    camp = next(h for h in traffic["hooks"] if h["contract_type"] == "bandit_camp")
    circle(tuple(camp["pos_xz"]), camp["thin_radius_m"], (200, 40, 40))
    circle(DEN_XZ, 40, (120, 60, 150))
    for herd in wild["placement"]["fixed_herds"]:
        circle(tuple(herd["xz"]), herd["radius_m"], (60, 130, 60))
    cols = {"arterial": (60, 60, 60), "lane": (150, 110, 60), "trail": (90, 140, 90)}
    width = {"arterial": 5, "lane": 3, "trail": 2}
    cls = {r["id"]: r["class"] for r in traffic["roads"]}
    for rid, geo in roads.items():
        c = cls.get(rid, "lane")
        d.line([to(p) for p in geo["poly"]], fill=cols[c], width=width[c])
    sw = crowd_sweep(traffic, roads)
    cp = sw["expected"][1]
    if cp:
        circle(cp, traffic["spawn"]["spawn_ring_m"], (40, 90, 200), 1)
    for name in ("village_center", "wayside_shrine", "watermill", "watchtower_crag"):
        if name in landmarks:
            x, y = to(landmarks[name])
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill="black")
            d.text((x + 5, y - 6), name, fill="black")
    d.text((8, S + 4), "roads: arterial (dark), lane (brown), trail (green). red: camp 80 m empty zone. purple: wolf den 40 m. "
                       "green ring: stag herd.", fill="black")
    d.text((8, S + 20), "green cells: 64 m wildlife cells allowed, pink: kept out. North (-z) is up. blue ring: 160 m spawn ring where the most groups are expected.",
           fill="black")
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)


def main(argv=None) -> int:
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    t = sub.add_parser("table"); t.add_argument("--out", type=Path)
    r = sub.add_parser("render"); r.add_argument("--out", type=Path, required=True)
    args = p.parse_args(argv)
    ctx = context()
    findings = check(*ctx)
    if args.cmd == "check":
        for x in findings:
            print(x)
        n = {lv: sum(1 for x in findings if x.level == lv) for lv in ("error", "warning", "info")}
        print(f"{n['error']} errors, {n['warning']} warnings, {n['info']} info")
        return 1 if n["error"] else 0
    if args.cmd == "table":
        md = table_md(ctx, findings)
        if args.out:
            args.out.parent.mkdir(parents=True, exist_ok=True)
            args.out.write_text(md)
        else:
            print(md)
    else:
        render(ctx, args.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
