#!/usr/bin/env python3
"""Reference planner for roadside vignettes (docs/VOXEL_WORLD_OVERHAUL_SPEC.md section 5).

Walks every road outside settlements, picks a vignette type per slot with RealmRng draws exactly as the
spec's place_along_road sketch does, then runs the gap post-pass and checks rules 1 (road gap), 2 (no
repeat within 150 m), 4 (register mix) and 5 (zone fit). The output is the golden plan that the GDScript
port (game/world/grammar/world_grammar.gd) must reproduce for the same seed, plus a layout file that
tools/overhaul_checks/road_vignettes.py (PR #30) reads with --layout.

Not covered here: rule 3 (bare 50 m cells, needs flora and ground cover) and slope or height fit (needs
the real terrain). The GDScript port adds those to fits_terrain().

Usage:
  python3 tools/world_grammar/plan_vignettes.py plan   [--seed N] [--no-dark-places] [--out plan.json]
                                                       [--layout layout.json] [--png map.png]
  python3 tools/world_grammar/plan_vignettes.py check  [--seed N]          # exit 1 on a rule error
  python3 tools/world_grammar/plan_vignettes.py golden --out rng.json      # RealmRng test vectors
"""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import realm_rng as rr  # noqa: E402

ROOT_DEFAULT = os.path.normpath(os.path.join(HERE, "..", ".."))
CATALOGUE = "data/world/roadside_vignettes.json"
VALLEY = os.path.join(HERE, "valley.json")
_NUM = r"-?\d+(?:\.\d+)?"


# --------------------------------------------------------------------------------------------- geometry
def catmull_rom(ctrl, segs: int = 8):
    """Mirror of ValleyLandscapeBuilder._sample_catmull_rom()."""
    out = []
    n = len(ctrl)
    for i in range(n - 1):
        p0, p1, p2, p3 = ctrl[max(0, i - 1)], ctrl[i], ctrl[i + 1], ctrl[min(n - 1, i + 2)]
        steps = segs if i < n - 2 else segs + 1
        for s in range(steps):
            t = s / segs
            t2, t3 = t * t, t * t * t
            out.append(tuple(
                0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                       + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3)
                for k in (0, 1)))
    return out


class Polyline:
    def __init__(self, pts):
        self.pts = [tuple(p) for p in pts]
        self.cum = [0.0]
        for a, b in zip(self.pts, self.pts[1:]):
            self.cum.append(self.cum[-1] + math.dist(a, b))
        self.length = self.cum[-1]

    def _seg(self, s):
        s = min(max(s, 0.0), self.length)
        lo, hi = 0, len(self.cum) - 1
        while hi - lo > 1:
            mid = (lo + hi) // 2
            if self.cum[mid] <= s:
                lo = mid
            else:
                hi = mid
        return lo, s

    def point_at(self, s):
        i, s = self._seg(s)
        a, b = self.pts[i], self.pts[i + 1]
        seg = self.cum[i + 1] - self.cum[i]
        t = 0.0 if seg <= 0 else (s - self.cum[i]) / seg
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

    def tangent_at(self, s):
        i, _ = self._seg(s)
        a, b = self.pts[i], self.pts[i + 1]
        d = math.dist(a, b) or 1.0
        return ((b[0] - a[0]) / d, (b[1] - a[1]) / d)

    def project(self, p):
        """(distance to the line, arc length of the nearest point)."""
        best = (float("inf"), 0.0)
        for i, (a, b) in enumerate(zip(self.pts, self.pts[1:])):
            ax, az = a
            dx, dz = b[0] - ax, b[1] - az
            L2 = dx * dx + dz * dz
            t = 0.0 if L2 <= 0 else max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - az) * dz) / L2))
            q = (ax + dx * t, az + dz * t)
            d = math.dist(p, q)
            if d < best[0]:
                best = (d, self.cum[i] + t * math.sqrt(L2))
        return best

    def dist(self, p):
        return self.project(p)[0]


def seg_intersections(pa: Polyline, pb: Polyline):
    out = []
    for i, (a, b) in enumerate(zip(pa.pts, pa.pts[1:])):
        for c, d in zip(pb.pts, pb.pts[1:]):
            r = (b[0] - a[0], b[1] - a[1])
            q = (d[0] - c[0], d[1] - c[1])
            den = r[0] * q[1] - r[1] * q[0]
            if abs(den) < 1e-12:
                continue
            t = ((c[0] - a[0]) * q[1] - (c[1] - a[1]) * q[0]) / den
            u = ((c[0] - a[0]) * r[1] - (c[1] - a[1]) * r[0]) / den
            if 0 <= t <= 1 and 0 <= u <= 1:
                out.append((a[0] + r[0] * t, a[1] + r[1] * t, pa.cum[i] + t * math.hypot(*r)))
    return out


# --------------------------------------------------------------------------------------------- inputs
def _vec2s(block: str):
    return [(float(x), float(z)) for x, z in re.findall(rf"Vector2\(\s*({_NUM})\s*,\s*({_NUM})\s*\)", block)]


def load_valley(root: str, valley_path: str = VALLEY):
    valley = json.load(open(valley_path))
    text = open(os.path.join(root, valley["builder"]), encoding="utf-8").read()
    m = re.search(r"var river_ctrl[^=]*=\s*\[(.*?)\]", text, re.S)
    if not m:
        raise SystemExit("river_ctrl not found in " + valley["builder"])
    river = Polyline(catmull_rom(_vec2s(m.group(1)), 8))
    m = re.search(r"var road_defs[^=]*=\s*\[(.*?)\n\t\]", text, re.S)
    if not m:
        raise SystemExit("road_defs not found in " + valley["builder"])
    roads = []
    for blk in re.split(r"\n\t\t\{", m.group(1))[1:]:
        rid = re.search(r'"id":\s*"(\w+)"', blk).group(1)
        kind = int(re.search(r'"kind":\s*(\d+)', blk).group(1))
        hw = float(re.search(rf'"hw":\s*({_NUM})', blk).group(1))
        ctrl = _vec2s(blk.split('"pts"', 1)[1])
        roads.append({"id": rid, "kind": kind, "hw": hw, "line": Polyline(catmull_rom(ctrl, 8))})
    consts = {k: (float(x), float(z)) for k, x, z in
              re.findall(rf"^const\s+(\w+)\s*:?=\s*Vector2\(\s*({_NUM})\s*,\s*({_NUM})\s*\)", text, re.M)}
    m = re.search(r"landmarks = \{(.*?)\n\t\}", text, re.S)
    landmarks = {}
    # A line's own comment is no part of it: with one behind its comma a landmark used to be dropped without a word.
    block = re.sub(r"[ \t]*#[^\n]*", "", m.group(1))
    for name, expr in re.findall(r'"(\w+)":\s*(.+?),\n', block + ",\n"):
        g = re.search(rf"g\.call\(\s*({_NUM})\s*,\s*({_NUM})\s*\)", expr)
        if g:
            landmarks[name] = (float(g.group(1)), float(g.group(2)))
            continue
        c = re.search(r"Vector3\(\s*(\w+)\.x\s*,[^,]+,\s*(\w+)\.y\s*\)", expr)
        if c and c.group(1) in consts:
            landmarks[name] = consts[c.group(1)]
    return valley, roads, river, landmarks


# --------------------------------------------------------------------------------------------- planner
class Planner:
    def __init__(self, catalogue: dict, valley: dict, roads, river: Polyline, landmarks: dict, seed: int,
                 dark_places: bool = True):
        self.cat = catalogue
        self.P = catalogue["placement"]
        self.types = catalogue["types"]
        self.by_key = {t["key"]: i for i, t in enumerate(self.types)}
        self.valley = valley
        self.roads = sorted(roads, key=lambda r: r["id"])
        self.river = river
        self.seed = seed
        self.dark_places = dark_places
        self.settlements = valley["settlements"]
        self.half = valley["world_half_extent_m"]
        self.keep_clear = valley["keep_clear"]
        self.crossings = []  # (x, z, road_id, s)
        for r in self.roads:
            for x, z, s in seg_intersections(r["line"], river):
                self.crossings.append((x, z, r["id"], s))
        self.existing = []
        for name, (x, z) in sorted(landmarks.items()):
            if name not in valley["landmark_types"] or self._in_settlement((x, z), 0.0):
                continue
            key = valley["landmark_types"][name]
            t = self.by_key.get(key) if key else None
            reg = None
            if t is not None:
                reg = self.types[t]["register"]
                if key == "standing_stones_or_fairy_ring":
                    reg = "regal"
            self.existing.append({"id": name, "type": key, "t": t, "register": reg, "x": x, "z": z,
                                  "radius": 0.0, "source": "existing"})
        self.placed: list[dict] = []
        self.log: list[str] = []

    # -- spatial queries
    def _in_settlement(self, p, pad):
        return any(math.dist(p, (s["x"], s["z"])) < s["r"] + pad for s in self.settlements)

    def settlement_edge_dist(self, p):
        return min(math.dist(p, (s["x"], s["z"])) - s["r"] for s in self.settlements)

    def river_edge(self, p):
        d = self.river.dist(p) - self.valley["river_half_width_m"]
        mp = self.valley.get("millpond_r_m", 0.0)
        for k in self.keep_clear:
            if k["name"] == "millpond":
                d = min(d, math.dist(p, (k["x"], k["z"])) - mp)
        return d

    def zone(self, p):
        x, z = p
        found = "meadow"
        for zr in self.valley["zones"]:
            ok = True
            if "river_edge_lt" in zr and not self.river_edge(p) < zr["river_edge_lt"]:
                ok = False
            for k, f in (("x_gt", lambda v: x > v), ("x_lt", lambda v: x < v),
                         ("z_gt", lambda v: z > v), ("z_lt", lambda v: z < v)):
                if k in zr and not f(zr[k]):
                    ok = False
            if ok:
                found = zr["zone"]
        return found

    def at_junction(self, road, p):
        return any(r is not road and r["line"].dist(p) <= self.P["junction_m"] for r in self.roads)

    def near_bridge(self, road, s):
        return any(c[2] == road["id"] and abs(c[3] - s) <= self.P["near_bridge_m"] for c in self.crossings)

    def all_sites(self):
        return self.existing + self.placed

    # -- weights (spec: biome_weights(p, register_budget(placed, p)))
    def weights(self, road, s, p):
        zone = self.zone(p)
        junction = self.at_junction(road, p)
        water = self.river_edge(p) <= self.P["water_reach_m"]
        bridge = self.near_bridge(road, s)
        window = [v for v in self.placed + self._existing_on(road)
                  if v.get("road") == road["id"] and s - self.P["register_window_m"] <= v["s"] <= s]
        regs = [v["register"] for v in window if v.get("register")]
        no_dark = (not self.dark_places or regs.count("dark") >= self.P["register_max"]["dark"]
                   or self.settlement_edge_dist(p) < self.P["dark_clear_of_settlement_edge_m"])
        out = []
        for t in self.types:
            w = float(t["zone_weights"].get(zone, 0.0))
            needs = t["needs"]
            if not t["road_walk"]:
                w = 0.0
            if "junction" in needs and not junction:
                w = 0.0
            if "water" in needs and not water:
                w = 0.0
            if "near_bridge" in needs and not bridge:
                w = 0.0
            if junction and t.get("junction_bonus"):
                w += t["junction_bonus"]
            reg = t["register"]
            if reg == "dark" and no_dark:
                w = 0.0
            if reg in self.P["register_min"] and regs.count(reg) < self.P["register_min"][reg]:
                w *= self.P["missing_register_boost"]
            out.append(w)
        return out, zone

    def _existing_on(self, road):
        out = []
        for e in self.existing:
            d, s = road["line"].project((e["x"], e["z"]))
            if d <= self.P["count_within_m"]:
                out.append(dict(e, road=road["id"], s=s))
        return out

    # -- footprint and fit
    def footprint(self, road, s, side, t):
        p = road["line"].point_at(s)
        tx, tz = road["line"].tangent_at(s)
        nx, nz = -tz * side, tx * side
        w, d = self.types[t]["footprint_m"]
        off = road["hw"] + self.P["road_margin_m"] + d / 2.0
        c = (p[0] + nx * off, p[1] + nz * off)
        yaw = math.degrees(math.atan2(-nx, -nz))  # front faces the road
        return {"x": c[0], "z": c[1], "yaw_deg": yaw, "radius": 0.5 * math.hypot(w, d), "w": w, "d": d}

    def fits(self, road, fp, t):
        c, r = (fp["x"], fp["z"]), fp["radius"]
        if abs(c[0]) > self.half - r or abs(c[1]) > self.half - r:
            return "edge"
        if self._in_settlement(c, r):
            return "settlement"
        if self.river_edge(c) < r:
            return "river"
        if "water" in self.types[t]["needs"] and self.river_edge(c) - r > self.P["water_reach_m"]:
            return "no_water"
        for o in self.roads:
            # Own road: the footprint is set beside it, so only its depth counts (curves can still clip it).
            need = o["hw"] + fp["d"] / 2.0 + 1.0 if o is road else o["hw"] + r + 1.0
            if o["line"].dist(c) < need:
                return "road"
        for k in self.keep_clear:
            if math.dist(c, (k["x"], k["z"])) < k["r"] + r:
                return "keep_clear"
        for e in self.existing:
            if math.dist(c, (e["x"], e["z"])) < self.P["landmark_clear_m"] + r:
                return "landmark"
        for v in self.placed:
            if math.dist(c, (v["x"], v["z"])) < v["radius"] + r + self.P["vignette_clear_m"]:
                return "overlap"
        return None

    def too_close_along(self, road, s):
        """Spacing floor: low end of the spec's target spacing, measured along this road to counted sites."""
        near = self.settlement_edge_dist(road["line"].point_at(s)) <= self.P["near_settlement_m"]
        floor = self.P["min_spacing_near_m"] if near else self.P["min_spacing_m"]
        return any(abs(s2 - s) < floor for s2, _ in self.counted(road))

    def spacing_ok(self, fp):
        """The footprint also counts on any other road it sits within count_within_m of."""
        for r in self.roads:
            d, s = r["line"].project((fp["x"], fp["z"]))
            if d - fp["radius"] <= self.P["count_within_m"] and s >= r["exit_s"] and self.too_close_along(r, s):
                return False
        return True

    def repeats(self, t, c):
        key = self.types[t]["key"]
        return any(v["type"] == key and math.dist(c, (v["x"], v["z"])) < self.P["repeat_m"]
                   for v in self.all_sites())

    def _entry(self, road, s, side, t, fp, slot, n, source, zone):
        ty = self.types[t]
        reg = ty["register"]
        variant = None
        if ty.get("variants"):
            variant = "fairy_ring" if zone == "deepwood" else "standing_stones"
            reg = ty["variants"][variant]["register"]
        e = {"id": f"{road['id']}#{slot}", "type": ty["key"], "n": ty["n"], "register": reg, "road": road["id"],
             "s": round(s, 3), "side": side, "x": round(fp["x"], 3), "z": round(fp["z"], 3),
             "yaw_deg": round(fp["yaw_deg"], 2), "footprint_m": [fp["w"], fp["d"]], "radius": fp["radius"],
             "zone": zone, "slot": slot, "retry": n, "source": source, "hooks": ty["hooks"]}
        if variant:
            e["variant"] = variant
        if ty.get("ai_type"):
            e["ai_type"] = ty["ai_type"]
        return e

    def exit_s(self, road):
        line = road["line"]
        s = 0.0
        while s < line.length and self._in_settlement(line.point_at(s), 0.0):
            s += 0.5
        return s

    def try_place(self, road, s, side, weights, slot, n_base, source, zone):
        """Spec loop: up to `retries` weighted picks, then the gap-filling fallbacks."""
        if self.too_close_along(road, s):
            return None
        w = list(weights)
        for n in range(self.P["retries"]):
            if sum(x for x in w if x > 0) <= 0:
                break
            t = rr.pick_weighted_index(w, self.seed, road["hash"], rr.STREAM_WG_POI, slot, n_base + n)
            fp = self.footprint(road, s, side, t)
            if not self.repeats(t, (fp["x"], fp["z"])) and self.fits(road, fp, t) is None and self.spacing_ok(fp):
                return self._entry(road, s, side, t, fp, slot, n, source, zone)
            w[t] = 0.0
        for key in self.P["fallback_keys"]:
            t = self.by_key[key]
            for sd in (side, -side):
                fp = self.footprint(road, s, sd, t)
                if not self.repeats(t, (fp["x"], fp["z"])) and self.fits(road, fp, t) is None and self.spacing_ok(fp):
                    return self._entry(road, s, sd, t, fp, slot, -1, source + "_fallback", zone)
        return None

    def place_along_road(self, road):
        rid = road["hash"]
        line = road["line"]
        s = road["exit_s"] + self.P["start_after_gate_m"]
        slot = 0
        lo, hi = self.P["step_open_m"]
        while s < line.length:
            step = lo + rr.draw_f01(self.seed, rid, rr.STREAM_WG_POI, slot, 0) * (hi - lo)
            if self.settlement_edge_dist(line.point_at(s)) <= self.P["near_settlement_m"]:
                step *= self.P["near_settlement_scale"]
            if s + step > line.length:
                break
            p = line.point_at(s + step)
            side = 1 if rr.draw_chance(self.seed, rid, rr.STREAM_WG_POI, slot, 1, 0.5) else -1
            w, zone = self.weights(road, s + step, p)
            e = self.try_place(road, s + step, side, w, slot, 2, "slot", zone)
            if e:
                self.placed.append(e)
            else:
                self.log.append(f"{road['id']} slot {slot} at s={s + step:.1f}: nothing fits")
            s += step
            slot += 1

    # -- gaps
    def counted(self, road):
        out = []
        for v in self.all_sites():
            d, s = road["line"].project((v["x"], v["z"]))
            if d - v.get("radius", 0.0) <= self.P["count_within_m"]:
                out.append((s, v))
        return sorted(out, key=lambda sv: sv[0])

    def gaps(self, road):
        """Arc-length gaps from where the road leaves the settlement to its end."""
        marks = [road["exit_s"]] + [s for s, _ in self.counted(road) if s >= road["exit_s"]] + [road["line"].length]
        return [(a, b, b - a) for a, b in zip(marks, marks[1:])]

    def post_pass(self, road):
        key = self.P["filler_key_base"]
        for _ in range(64):
            big = [g for g in self.gaps(road) if g[2] > self.P["road_gap_max_m"]]
            if not big:
                return
            fixed = False
            for a, b, _ in big:
                for frac in (0.5, 0.4, 0.6, 0.3, 0.7):
                    s = a + (b - a) * frac
                    side = 1 if rr.draw_chance(self.seed, road["hash"], rr.STREAM_WG_POI, key, 1, 0.5) else -1
                    w, zone = self.weights(road, s, road["line"].point_at(s))
                    e = self.try_place(road, s, side, w, key, 2, "filler", zone)
                    key += 1
                    if e:
                        self.placed.append(e)
                        fixed = True
                        break
                if fixed:
                    break
            if not fixed:
                return

    def run(self):
        for r in self.roads:
            r["hash"] = rr.hash_string(r["id"])
            r["exit_s"] = self.exit_s(r)
        for r in self.roads:
            self.place_along_road(r)
        for r in self.roads:
            self.post_pass(r)
        return self

    # -- checks
    def check(self):
        errors, warnings, info = [], [], []
        P = self.P
        for r in self.roads:
            for a, b, g in self.gaps(r):
                if g > P["road_gap_max_m"]:
                    errors.append(f"rule 1: {r['id']} gap {g:.1f} m between s={a:.1f} and s={b:.1f}")
        for r in self.roads:
            cs = [(s, v) for s, v in self.counted(r) if s >= r["exit_s"]]
            for (s1, a), (s2, b) in zip(cs, cs[1:]):
                near = self.settlement_edge_dist(r["line"].point_at(0.5 * (s1 + s2))) <= P["near_settlement_m"]
                floor = P["min_spacing_near_m"] if near else P["min_spacing_m"]
                if s2 - s1 < floor:
                    msg = f"spacing: {r['id']} {a['id']} and {b['id']} are {s2 - s1:.1f} m apart along the road (floor {floor:.0f} m)"
                    (warnings if a["source"] == b["source"] == "existing" else errors).append(msg)
        sites = [v for v in self.all_sites() if v["type"]]
        for i, a in enumerate(sites):
            for b in sites[i + 1:]:
                if a["type"] == b["type"] and math.dist((a["x"], a["z"]), (b["x"], b["z"])) < P["repeat_m"]:
                    msg = f"rule 2: {a['type']} at {a['id']} and {b['id']} are {math.dist((a['x'], a['z']), (b['x'], b['z'])):.0f} m apart"
                    (warnings if a["source"] == b["source"] == "existing" else errors).append(msg)
        for r in self.roads:
            items = [(s, v) for s, v in self.counted(r) if v.get("register")]
            L = r["line"].length
            starts = [0.0] if L <= P["register_window_m"] else [x * 25.0 for x in range(int((L - P["register_window_m"]) / 25.0) + 1)]
            for s0 in starts:
                regs = [v["register"] for s, v in items if s0 <= s <= s0 + P["register_window_m"]]
                full = L >= P["register_window_m"]
                for reg, mn in P["register_min"].items():
                    if regs.count(reg) < mn:
                        msg = f"rule 4: {r['id']} window from s={s0:.0f} has no {reg} vignette"
                        (errors if full else warnings).append(msg + ("" if full else f" (road is {L:.0f} m, shorter than the window)"))
                if regs.count("dark") > P["register_max"]["dark"]:
                    errors.append(f"rule 4: {r['id']} window from s={s0:.0f} has {regs.count('dark')} dark vignettes")
        for v in self.all_sites():
            if v.get("register") == "dark" and self.settlement_edge_dist((v["x"], v["z"])) < P["dark_clear_of_settlement_edge_m"]:
                msg = f"rule 4: dark {v['type']} at {v['id']} is {self.settlement_edge_dist((v['x'], v['z'])):.0f} m from a settlement edge"
                (warnings if v["source"] == "existing" else errors).append(msg)
        for v in self.placed:
            t = self.types[self.by_key[v["type"]]]
            if v["source"].endswith("fallback"):
                continue
            if t["zone_weights"].get(v["zone"], 0.0) <= 0 and not t.get("junction_bonus"):
                errors.append(f"rule 5: {v['type']} at {v['id']} has weight 0 in zone {v['zone']}")
        info.extend(self.log)
        return errors, warnings, info

    # -- outputs
    def plan_json(self):
        errors, warnings, info = self.check()
        return {
            "doc": "Generated by tools/world_grammar/plan_vignettes.py. The GDScript world grammar must reproduce "
                   "the placed list (type, road, s, side) for the same seed.",
            "seed": self.seed,
            "dark_places": self.dark_places,
            "catalogue_version": self.cat["version"],
            "roads": [{"id": r["id"], "hash_hex": rr.to_hex64(r["hash"]), "length_m": round(r["line"].length, 3),
                       "exit_s": round(r["exit_s"], 3),
                       "max_gap_m": round(max(g for _, _, g in self.gaps(r)), 3)} for r in self.roads],
            "river_crossings": [{"road": c[2], "x": round(c[0], 3), "z": round(c[1], 3), "s": round(c[3], 3)}
                                for c in self.crossings],
            "existing": [{k: e[k] for k in ("id", "type", "register", "x", "z")} for e in self.existing],
            "placed": [{k: v for k, v in e.items() if k != "radius"} for e in self.placed],
            "counts": {"placed": len(self.placed),
                       "by_register": {g: sum(1 for v in self.placed if v["register"] == g)
                                       for g in self.cat["registers"]}},
            "check": {"errors": errors, "warnings": warnings, "info": info},
        }

    def layout_json(self):
        return {
            "doc": "Layout for tools/overhaul_checks/road_vignettes.py --layout (PR #30). Existing landmarks plus the plan.",
            "roads": [{"id": r["id"], "points": [[round(x, 3), round(z, 3)] for x, z in r["line"].pts]} for r in self.roads],
            "vignettes": [{"id": v["id"], "type": v["type"] or v["id"], "x": v["x"], "z": v["z"]} for v in self.all_sites()],
            "exclude_circles": [{"name": s["name"], "x": s["x"], "z": s["z"], "r": s["r"]} for s in self.settlements],
        }


# --------------------------------------------------------------------------------------------- render
REG_COL = {"whimsical": (226, 170, 60), "regal": (120, 92, 200), "serious": (70, 130, 90), "dark": (170, 40, 40),
           None: (110, 110, 110)}
ZONE_COL = {"meadow": (206, 220, 170), "farmland": (226, 214, 150), "orchard": (196, 222, 150),
            "riverbank": (178, 210, 196), "west_woods": (150, 186, 140), "pine_upland": (160, 176, 160),
            "deepwood": (128, 162, 124), "crag": (184, 180, 170)}


def render(pl: Planner, path: str, scale: float = 2.0):
    from PIL import Image, ImageDraw
    half = pl.half
    W = int(2 * half * scale)
    img = Image.new("RGB", (W + 300, W), (245, 242, 235))
    dr = ImageDraw.Draw(img)

    def px(x, z):
        return ((x + half) * scale, (z + half) * scale)

    step = 8
    for gx in range(0, int(2 * half), step):
        for gz in range(0, int(2 * half), step):
            x, z = gx - half + step / 2, gz - half + step / 2
            dr.rectangle([px(gx - half, gz - half), px(gx - half + step, gz - half + step)], fill=ZONE_COL[pl.zone((x, z))])
    hw = pl.valley["river_half_width_m"]
    dr.line([px(*p) for p in pl.river.pts], fill=(80, 140, 200), width=int(2 * hw * scale))
    for s in pl.settlements:
        x0, z0 = px(s["x"] - s["r"], s["z"] - s["r"])
        x1, z1 = px(s["x"] + s["r"], s["z"] + s["r"])
        dr.ellipse([x0, z0, x1, z1], outline=(90, 70, 50), width=3, fill=(228, 214, 196))
    for r in pl.roads:
        dr.line([px(*p) for p in r["line"].pts], fill=(150, 120, 80), width=max(2, int(2 * r["hw"] * scale)))
    for e in pl.existing:
        x, z = px(e["x"], e["z"])
        dr.ellipse([x - 7, z - 7, x + 7, z + 7], outline=REG_COL[e["register"]], width=3)
    for v in pl.placed:
        c = (v["x"], v["z"])
        a = math.radians(v["yaw_deg"])
        w, d = v["footprint_m"]
        ax, az = math.cos(a), -math.sin(a)
        bx, bz = math.sin(a), math.cos(a)
        corners = [(c[0] + ax * sx * w / 2 + bx * sz * d / 2, c[1] + az * sx * w / 2 + bz * sz * d / 2)
                   for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        dr.polygon([px(*k) for k in corners], fill=REG_COL[v["register"]], outline=(30, 30, 30))
        x, z = px(*c)
        dr.text((x + 6, z - 6), str(v["n"]), fill=(20, 20, 20))
    lx = W + 14
    dr.text((lx, 12), f"Roadside plan, seed {pl.seed}", fill=(0, 0, 0))
    dr.text((lx, 28), f"{len(pl.placed)} placed, squares = new", fill=(0, 0, 0))
    dr.text((lx, 44), "rings = existing landmarks", fill=(0, 0, 0))
    y = 70
    for reg in pl.cat["registers"]:
        dr.rectangle([lx, y, lx + 12, y + 12], fill=REG_COL[reg])
        dr.text((lx + 18, y), reg, fill=(0, 0, 0))
        y += 18
    y += 8
    for zname, col in ZONE_COL.items():
        dr.rectangle([lx, y, lx + 12, y + 12], fill=col, outline=(120, 120, 120))
        dr.text((lx + 18, y), zname, fill=(0, 0, 0))
        y += 18
    y += 8
    for t in pl.types:
        if any(v["type"] == t["key"] for v in pl.placed):
            dr.text((lx, y), f"{t['n']:>2} {t['name']}"[:40], fill=(0, 0, 0))
            y += 14
    img.save(path, optimize=True)


# --------------------------------------------------------------------------------------------- CLI
GOLDEN_CASES = [
    (0, 0, 0, 0, 0), (1, 0, rr.STREAM_WG_POI, 0, 0), (12345, 99, 0x0A02, 7, 0),
    (1, rr.hash_string("west_bridge_mill"), rr.STREAM_WG_POI, 0, 0),
    (1, rr.hash_string("west_bridge_mill"), rr.STREAM_WG_POI, 3, 2),
    (-1, -7046029254386353131, rr.STREAM_WG_POI, 12, 5),
]


def golden():
    out = {"doc": "RealmRng test vectors from tools/world_grammar/realm_rng.py. Hex is RealmRng.to_hex64 of the int64.",
           "splitmix64": [{"x": x, "hex": rr.to_hex64(rr.splitmix64(rr.u64(x)))} for x in (0, 1, -1, 42)],
           "hash_string": [{"s": s, "hex": rr.to_hex64(rr.hash_string(s))} for s in
                           ("", "west_bridge_mill", "east_caravan_highroad", "deepwood_glade_trail")],
           "draw_u64": [], "draw_f01": [], "pick_weighted": []}
    for seed, ent, stream, key, n in GOLDEN_CASES:
        args = {"seed": rr.to_signed(seed), "entity_id": rr.to_signed(ent), "stream": stream, "key": key, "n": n}
        out["draw_u64"].append(dict(args, hex=rr.to_hex64(rr.draw_u64(seed, ent, stream, key, n))))
        out["draw_f01"].append(dict(args, value=repr(rr.draw_f01(seed, ent, stream, key, n))))
    for weights in ([1, 2, 3], [0.0, 0.6, 0.0, 1.8, 0.4]):
        for key in range(4):
            out["pick_weighted"].append({"weights": weights, "seed": 1, "entity_id": 77, "stream": rr.STREAM_WG_POI,
                                         "key": key, "n": 2, "index": rr.pick_weighted(weights, 1, 77, rr.STREAM_WG_POI, key, 2)})
    return out


def build(root, seed, dark_places=True):
    cat = json.load(open(os.path.join(root, CATALOGUE)))
    valley, roads, river, landmarks = load_valley(root)
    return Planner(cat, valley, roads, river, landmarks, seed, dark_places).run()


def _dump(obj, path):
    text = json.dumps(obj, indent=1) + "\n"
    if path in (None, "-"):
        sys.stdout.write(text)
    else:
        os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
        open(path, "w").write(text)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("cmd", choices=["plan", "check", "golden"])
    ap.add_argument("--root", default=ROOT_DEFAULT)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--no-dark-places", action="store_true")
    ap.add_argument("--out")
    ap.add_argument("--layout")
    ap.add_argument("--png")
    a = ap.parse_args(argv)
    if a.cmd == "golden":
        _dump(golden(), a.out)
        return 0
    pl = build(a.root, a.seed, not a.no_dark_places)
    errors, warnings, info = pl.check()
    if a.cmd == "plan":
        if a.out:
            _dump(pl.plan_json(), a.out)
        if a.layout:
            _dump(pl.layout_json(), a.layout)
        if a.png:
            render(pl, a.png)
    print(f"seed {a.seed}: {len(pl.placed)} vignettes on {len(pl.roads)} roads, "
          f"{len(errors)} errors, {len(warnings)} warnings")
    for r in pl.roads:
        print(f"  {r['id']:<30} {r['line'].length:6.1f} m  max gap {max(g for _, _, g in pl.gaps(r)):5.1f} m  "
              f"{sum(1 for v in pl.placed if v['road'] == r['id'])} placed")
    for m in errors:
        print("ERROR " + m)
    for m in warnings:
        print("WARN  " + m)
    for m in info:
        print("INFO  " + m)
    return 1 if (a.cmd == "check" and errors) else 0


if __name__ == "__main__":
    sys.exit(main())
