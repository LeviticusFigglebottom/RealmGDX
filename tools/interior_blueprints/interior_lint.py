#!/usr/bin/env python3
"""Interior blueprint lint (docs/cloud/s/INTERIORS.md): the room blueprints of settlement buildings.

Reads data/themes/fantasy/interiors/blueprints.json (format realm-interior-blueprints), the interior prop
vocabulary (interiors/props.json over dungeons/props.json) and the play-space bands (data/dungeons/play_space.json,
`interior` and `furnish` blocks). Every blueprint is realised at its smallest and largest size, in every variant
and every change, and each realisation must pass the rules below. The GDScript twin is
game/world/interiors/interior_blueprints.gd (InteriorBlueprints.validate), same rule ids.

  I01 schema: required keys, types, ranges, unique ids, known prop ids, facings, sides, anchors, `by` refs
  I02 every point (props, lights, sight ends, work, sleep, loot, customer path) inside [0, 1]
  I03 heights: room height >= max(SCALE H2, interior.room_h_min); hung lamps >= lamp_bottom_min; props fit under
  I04 keep clear: doorway zones (D4 keep-clear depth x (w + door_keep_extra), and the leaf's swing, D2) and the
      `keep_front` zone of hearths, ovens, counters are free of blocking props; doors at least door_w and inside
      their wall
  I05 walk: on a `cell` grid, blocking props and walls dilated by the capsule radius, every entrance reaches every
      other entrance, every work and sleep spot (standing points), every loot spot (within use_reach) and every
      customer-path point; the customer path's segments are walkable
  I06 way: the same walk with bodies of half `way_w`: entrances reach each other, work and sleep spots and the
      customer path are reached (the room's ways are at least way_w wide)
  I07 gaps: two blocking props, or a blocking prop and a wall, either touch (<= gap_tight, too narrow for a body to
      enter) or leave a way >= way_w, at the smallest and the largest size; a gap other props fill is not a gap
  I08 props do not overlap each other (blocking footprints) and stay inside the walls
  I09 not cramped: the reached standing floor is >= clear_share_min (clear_share_store for store rooms) of the
      standing floor of the empty room
  I10 programmes: every building programme's room purposes have a blueprint for each of its wealth tiers; near and
      far name the programme's purposes; types and trades known; coverage minima of the document
  I11 spots: >= 1 loot spot; sleep purposes have sleep spots; work purposes have work spots; public rooms have a
      customer path starting at an entrance; >= 2 variants; every change key present
  I12 sight: no blocking prop taller than eye height stands on a sight line

Usage:
  interior_lint.py --check [--root DIR] [--json OUT]       lint the repo data (exit 1 on any finding)
  interior_lint.py --doc FILE [--root DIR]                  lint one blueprints document (fixtures)
  interior_lint.py --parity OUT [--root DIR]                write the parity numbers the GDScript test compares
  interior_lint.py --coverage                               print the coverage table (Markdown)
"""
import argparse, json, math, os, re, sys

BP_REL = "data/themes/fantasy/interiors/blueprints.json"
IPROPS_REL = "data/themes/fantasy/interiors/props.json"
DPROPS_REL = "data/themes/fantasy/dungeons/props.json"
PLAY_REL = "data/dungeons/play_space.json"
PARITY_REL = "game/world/interiors/tests/fixtures/interior_parity.json"

FACINGS = ("n", "s", "e", "w", "in", "out", "door")
SIDES = ("n", "s", "e", "w")
DOOR_KINDS = ("front", "back", "internal", "stair", "hatch")
CHANGES = ("poverty", "fire", "abandoned", "new_owner", "siege", "famine")
LIGHT_KINDS = ("hearth", "candle", "lamp_hung", "sconce", "window", "brazier", "oven", "forge", "lantern")
LOOT_KINDS = ("chest", "strongbox", "stash", "hidden", "shelf", "loose", "till", "offering")
REQ_BP = ("id", "purposes", "buildings", "wealth", "size", "entrances", "props", "lights", "work", "loot",
          "variants", "change")
EPS = 1e-6


# ------------------------------------------------------------------ loading

def load_json(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def load_props(root):
    out = {}
    for rel in (DPROPS_REL, IPROPS_REL):
        p = os.path.join(root, rel)
        if os.path.exists(p):
            doc = load_json(p)
            out.update({k: dict(v) for k, v in doc.get("props", {}).items()})
            for k, ext in doc.get("extend", {}).items():
                if k in out:
                    out[k].update(ext)
    return out


def load_play(root):
    return load_json(os.path.join(root, PLAY_REL))


def bands(play):
    i = dict(play.get("interior", {}))
    f = play.get("furnish", {})
    return {
        "cell": float(f.get("cell", 0.25)),
        "r": float(f.get("capsule_r", 0.28)),
        "keep": float(f.get("door_keep_clear", 1.0)),
        "door_w": float(i.get("door_w", 1.0)),
        "room_h": float(i.get("room_h_min", 2.4)),
        "way_w": float(i.get("way_w", 0.9)),
        "h2": float(i.get("ceiling_h2", 2.125)),
        "share": float(i.get("clear_share_min", 0.5)),
        "share_store": float(i.get("clear_share_store", 0.35)),
        "reach": float(i.get("use_reach", 0.6)),
        "tight": float(i.get("gap_tight", 0.5)),
        "lamp": float(i.get("lamp_bottom_min", 2.0)),
        "eye": float(i.get("eye_h", 1.34)),
        "keep_extra": float(i.get("door_keep_extra", 0.25)),
    }


# ------------------------------------------------------------------ realisation (canonical frame)

def rot_size(size, facing):
    w, d, h = float(size[0]), float(size[1]), float(size[2])
    return (d, w, h) if facing in ("e", "w") else (w, d, h)


def resolve_facing(f, x, z, w, d, door):
    if f in SIDES:
        return f
    if f == "in":
        dx, dz = w / 2 - x, d / 2 - z
    elif f == "out":
        # towards the nearest wall
        cand = [(x, "w"), (w - x, "e"), (z, "n"), (d - z, "s")]
        cand.sort(key=lambda t: (t[0], "nsew".index(t[1])))
        return cand[0][1]
    else:  # door
        dx, dz = door[0] - x, door[1] - z
    if abs(dx) > abs(dz) + EPS:
        return "e" if dx > 0 else "w"
    return "s" if dz >= 0 else "n"


def door_point(ent, w, d):
    s, a = ent["side"], float(ent.get("at", 0.5))
    return {"n": (a * w, 0.0), "s": (a * w, d), "w": (0.0, a * d), "e": (w, a * d)}[s]


def main_entrance(bp):
    for e in bp.get("entrances", []):
        if e.get("main"):
            return e
    ents = bp.get("entrances", [])
    return ents[0] if ents else {"side": "s", "at": 0.5, "w": 1.0}


def pid(p):
    """A placed piece names its prop by `prop` (`id` is read too: the dungeon blueprint shape)."""
    return p.get("prop", p.get("id"))


def apply_mods(props, mods):
    """props: list of raw prop records (with _k keys). mods: {remove: [ids], add: [records]}"""
    removed = set(mods.get("remove", []) or [])
    swap = mods.get("swap", {}) or {}
    keep = []
    gone_k = set()
    for p in props:
        if p["id"] in removed or (p.get("by") and p["by"].get("of") in gone_k):
            gone_k.add(p["_k"])
            continue
        if p["id"] in swap:
            p = dict(p, id=swap[p["id"]])
        keep.append(p)
    base_n = len(props)
    for j, a in enumerate(mods.get("add", []) or []):
        q = dict(a)
        q["id"] = pid(a)
        q["_k"] = "add:%s:%d" % (mods.get("_tag", ""), j)
        if q.get("by") and isinstance(q["by"].get("of"), int):
            q["by"] = dict(q["by"])
            q["by"]["of"] = "p%d" % q["by"]["of"]
            if q["by"]["of"] in gone_k:
                continue
        keep.append(q)
    return keep


def raw_props(bp):
    out = []
    for k, p in enumerate(bp.get("props", [])):
        q = dict(p)
        q["id"] = pid(p)
        q["_k"] = "p%d" % k
        if q.get("by") and isinstance(q["by"].get("of"), int):
            q["by"] = dict(q["by"])
            q["by"]["of"] = "p%d" % q["by"]["of"]
        out.append(q)
    return out


def realize(bp, vocab, w, d, variant=None, change=None):
    """Props, lights and spots in room-local metres. x west->east, z north->south, main door on the south wall."""
    door = door_point(main_entrance(bp), w, d)
    props = raw_props(bp)
    if variant:
        v = next((v for v in bp.get("variants", []) if v.get("id") == variant), None)
        if v:
            props = apply_mods(props, dict(v, _tag="v"))
    if change:
        c = bp.get("change", {}).get(change)
        if isinstance(c, dict):
            props = apply_mods(props, dict(c, _tag="c"))
    placed = {}
    out = []
    for p in props:
        rec = vocab.get(p["id"])
        if rec is None:
            continue
        reps = p.get("repeat") or {}
        n = int(reps.get("n", 1))
        step = reps.get("step", [0.0, 0.0])
        for r in range(n):
            if p.get("by"):
                base = placed.get(p["by"]["of"])
                if base is None:
                    break
                bx, bz, bw, bd = base["x"], base["z"], base["w"], base["d"]
                f = p.get("facing", "s")
                f = f if f in SIDES else resolve_facing(f, bx, bz, w, d, door)
                pw, pd, ph = rot_size(rec["size"], f)
                side, gap, along = p["by"].get("side", "s"), float(p["by"].get("gap", 0.0)), float(p["by"].get("along", 0.0))
                if side == "s":
                    x, z = bx + along, bz + bd / 2 + gap + pd / 2
                elif side == "n":
                    x, z = bx + along, bz - bd / 2 - gap - pd / 2
                elif side == "e":
                    x, z = bx + bw / 2 + gap + pw / 2, bz + along
                else:
                    x, z = bx - bw / 2 - gap - pw / 2, bz + along
            else:
                u, v = float(p["at"][0]), float(p["at"][1])
                x, z = u * w, v * d
                f = resolve_facing(p.get("facing", "s"), x, z, w, d, door)
                pw, pd, ph = rot_size(rec["size"], f)
                anc = p.get("anchor", "")
                sides = []
                if anc.startswith("wall:"):
                    sides = [anc[5:]]
                elif anc.startswith("corner:"):
                    sides = list(anc[7:])
                for s in sides:
                    if s == "w":
                        x = pw / 2
                    elif s == "e":
                        x = w - pw / 2
                    elif s == "n":
                        z = pd / 2
                    elif s == "s":
                        z = d - pd / 2
            x += float(step[0]) * r
            z += float(step[1]) * r
            item = {"id": p["id"], "x": x, "z": z, "w": pw, "d": pd, "h": ph, "facing": f,
                    "blocks": bool(rec.get("blocks", False)), "purpose": p.get("purpose", ""),
                    "keep_front": float(rec.get("keep_front", 0.0))}
            if r == 0:
                placed[p["_k"]] = item
            out.append(item)

    def spot(s):
        """A spot at `at` (normalised) or `of` a base prop: off metres out from the side it names (default its front)."""
        if "of" in s:
            base = placed.get("p%d" % int(s["of"]))
            if base is None:
                return None
            side = s.get("side", base["facing"])
            off, along = float(s.get("off", 0.4)), float(s.get("along", 0.0))
            bx, bz, bw, bd = base["x"], base["z"], base["w"], base["d"]
            return {"s": (bx + along, bz + bd / 2 + off), "n": (bx + along, bz - bd / 2 - off),
                    "e": (bx + bw / 2 + off, bz + along), "w": (bx - bw / 2 - off, bz + along)}[side]
        return (float(s["at"][0]) * w, float(s["at"][1]) * d)

    def pts(key):
        return [q for q in (spot(s) for s in bp.get(key, [])) if q is not None]

    lights = []
    for l in bp.get("lights", []):
        q = spot(l)
        if q is not None:
            lights.append(dict(l, x=q[0], z=q[1]))
    return {
        "w": w, "d": d, "props": out,
        "lights": lights,
        "work": pts("work"), "sleep": pts("sleep"), "loot": pts("loot"),
        "customer": [(float(p[0]) * w, float(p[1]) * d) for p in bp.get("customer", [])],
        "sight": [((float(a[0]) * w, float(a[1]) * d), (float(b[0]) * w, float(b[1]) * d)) for a, b in bp.get("sight", [])],
    }


def rect_of(p):
    return (p["x"] - p["w"] / 2, p["z"] - p["d"] / 2, p["x"] + p["w"] / 2, p["z"] + p["d"] / 2)


def rect_gap(a, b):
    dx = max(b[0] - a[2], a[0] - b[2], 0.0)
    dz = max(b[1] - a[3], a[1] - b[3], 0.0)
    if dx > 0 and dz > 0:
        return math.hypot(dx, dz)
    return max(dx, dz)


def gap_rect(a, b):
    """The rectangle between two disjoint rectangles (over their shared extent, or between the near corners)."""
    xs = sorted([a[0], a[2], b[0], b[2]])
    zs = sorted([a[1], a[3], b[1], b[3]])
    if b[0] >= a[2] or a[0] >= b[2]:
        gx = (min(a[2], b[2]), max(a[0], b[0]))
    else:
        gx = (max(a[0], b[0]), min(a[2], b[2]))
    if b[1] >= a[3] or a[1] >= b[3]:
        gz = (min(a[3], b[3]), max(a[1], b[1]))
    else:
        gz = (max(a[1], b[1]), min(a[3], b[3]))
    return (min(gx), min(gz), max(gx), max(gz))


def gap_filled(a, b, others, n=5):
    """True when other blocking props cover at least 80 % of the gap between a and b (no way runs there)."""
    g = gap_rect(a, b)
    hit = tot = 0
    for i in range(n):
        for j in range(n):
            x = g[0] + (g[2] - g[0]) * (i + 0.5) / n
            z = g[1] + (g[3] - g[1]) * (j + 0.5) / n
            tot += 1
            if any(o[0] <= x <= o[2] and o[1] <= z <= o[3] for o in others):
                hit += 1
    return hit >= 0.8 * tot


def rect_overlap(a, b):
    return min(a[2], b[2]) - max(a[0], b[0]), min(a[3], b[3]) - max(a[1], b[1])


def opening(ent, w, d):
    """(side, lo, hi) of a doorway along its wall, metres."""
    s = ent["side"]
    L = w if s in ("n", "s") else d
    c = float(ent.get("at", 0.5)) * L
    hw = float(ent.get("w", 1.0)) / 2
    return s, c - hw, c + hw, L


def wall_segments(bp, w, d):
    """Zero-thickness wall rectangles with the doorways cut out."""
    cuts = {"n": [], "s": [], "e": [], "w": []}
    for e in bp.get("entrances", []):
        s, lo, hi, _ = opening(e, w, d)
        cuts[s].append((lo, hi))
    segs = []
    for s in SIDES:
        L = w if s in ("n", "s") else d
        pos = 0.0
        for lo, hi in sorted(cuts[s]):
            if lo > pos:
                segs.append((s, pos, lo))
            pos = max(pos, hi)
        if pos < L:
            segs.append((s, pos, L))
    out = []
    for s, a, b in segs:
        if s == "n":
            out.append((a, 0.0, b, 0.0))
        elif s == "s":
            out.append((a, d, b, d))
        elif s == "w":
            out.append((0.0, a, 0.0, b))
        else:
            out.append((w, a, w, b))
    return out


class Grid:
    def __init__(self, w, d, cell):
        self.cell = cell
        self.nx = max(1, int(math.floor(w / cell + EPS)))
        self.nz = max(1, int(math.floor(d / cell + EPS)))
        self.blocked = bytearray(self.nx * self.nz)

    def centre(self, i, j):
        return ((i + 0.5) * self.cell, (j + 0.5) * self.cell)

    def stamp(self, rect, r):
        c = self.cell
        i0 = max(0, int(math.floor((rect[0] - r) / c)))
        i1 = min(self.nx - 1, int(math.floor((rect[2] + r) / c)))
        j0 = max(0, int(math.floor((rect[1] - r) / c)))
        j1 = min(self.nz - 1, int(math.floor((rect[3] + r) / c)))
        for j in range(j0, j1 + 1):
            cz = (j + 0.5) * c
            dz = max(rect[1] - cz, cz - rect[3], 0.0)
            for i in range(i0, i1 + 1):
                cx = (i + 0.5) * c
                dx = max(rect[0] - cx, cx - rect[2], 0.0)
                if dx * dx + dz * dz < r * r - EPS:
                    self.blocked[j * self.nx + i] = 1

    def free(self, i, j):
        return 0 <= i < self.nx and 0 <= j < self.nz and not self.blocked[j * self.nx + i]

    def flood(self, seeds):
        seen = bytearray(self.nx * self.nz)
        stack = [s for s in seeds if self.free(*s)]
        for i, j in stack:
            seen[j * self.nx + i] = 1
        while stack:
            i, j = stack.pop()
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                a, b = i + di, j + dj
                if self.free(a, b) and not seen[b * self.nx + a]:
                    seen[b * self.nx + a] = 1
                    stack.append((a, b))
        return seen

    def near(self, seen, p, dist):
        c = self.cell
        i0, i1 = int(math.floor((p[0] - dist) / c)), int(math.floor((p[0] + dist) / c))
        j0, j1 = int(math.floor((p[1] - dist) / c)), int(math.floor((p[1] + dist) / c))
        for j in range(max(0, j0), min(self.nz - 1, j1) + 1):
            for i in range(max(0, i0), min(self.nx - 1, i1) + 1):
                if seen[j * self.nx + i]:
                    cx, cz = self.centre(i, j)
                    if (cx - p[0]) ** 2 + (cz - p[1]) ** 2 <= dist * dist + EPS:
                        return True
        return False


def build_grid(bp, real, r, cell):
    g = Grid(real["w"], real["d"], cell)
    for seg in wall_segments(bp, real["w"], real["d"]):
        g.stamp(seg, r)
    for p in real["props"]:
        if p["blocks"]:
            g.stamp(rect_of(p), r)
    return g


def door_seeds(g, bp, ent, w, d, depth=0.8):
    s, lo, hi, _ = opening(ent, w, d)
    out = []
    for j in range(g.nz):
        for i in range(g.nx):
            cx, cz = g.centre(i, j)
            if s in ("n", "s"):
                along, dep = cx, (cz if s == "n" else d - cz)
            else:
                along, dep = cz, (cx if s == "w" else w - cx)
            if lo - EPS <= along <= hi + EPS and dep <= depth and g.free(i, j):
                out.append((i, j))
    return out


def walk(bp, real, r, cell):
    """{grid, seen (from the main door), doors: [(name, seeds, seen)]}"""
    g = build_grid(bp, real, r, cell)
    ents = bp.get("entrances", [])
    doors = []
    for k, e in enumerate(ents):
        seeds = door_seeds(g, bp, e, real["w"], real["d"])
        doors.append(("%s%d" % (e.get("kind", "door"), k), seeds))
    main = next((k for k, e in enumerate(ents) if e.get("main")), 0)
    seen = g.flood(doors[main][1]) if doors else bytearray(g.nx * g.nz)
    return g, seen, doors, main


# ------------------------------------------------------------------ rules

class Lint:
    def __init__(self, doc, vocab, play, known=None):
        self.doc, self.vocab, self.play, self.known = doc, vocab, play, known or {}
        self.b = bands(play)
        v = doc.get("vocab", {})
        self.changes = tuple(v.get("changes", CHANGES))
        self.door_kinds = tuple(v.get("door_kinds", DOOR_KINDS))
        self.light_kinds = tuple(v.get("light_kinds", LIGHT_KINDS))
        self.loot_kinds = tuple(v.get("loot_kinds", LOOT_KINDS))
        self.hung = v.get("hung_light", "lamp_hung")
        self.out = []
        self.share = {}

    def f(self, rule, where, msg):
        self.out.append((rule, where, msg))

    # I01
    def schema(self):
        d = self.doc
        if d.get("format") != "realm-interior-blueprints":
            self.f("I01", "doc", "format is not realm-interior-blueprints")
        bps = d.get("blueprints")
        if not isinstance(bps, list):
            self.f("I01", "doc", "blueprints is not a list")
            return False
        seen = set()
        ok = True
        wealth = d.get("wealth", {}).get("order", [])
        progs = d.get("buildings", {})
        for bp in bps:
            bid = bp.get("id", "?")
            miss = [k for k in REQ_BP if k not in bp]
            if miss:
                self.f("I01", bid, "missing " + ", ".join(miss))
                ok = False
                continue
            if bid in seen:
                self.f("I01", bid, "duplicate id")
            seen.add(bid)
            sz = bp["size"]
            for k in ("w", "d", "h"):
                rng = sz.get(k)
                if not (isinstance(rng, list) and len(rng) == 2 and 0 < float(rng[0]) <= float(rng[1])):
                    self.f("I01", bid, "size.%s is not a [min, max] range" % k)
                    ok = False
            for wv in bp["wealth"]:
                if wv != "*" and wv not in wealth:
                    self.f("I01", bid, "unknown wealth %s" % wv)
            for pg in bp["buildings"]:
                if pg != "*" and pg not in progs:
                    self.f("I01", bid, "unknown building programme %s" % pg)
            if not any(e.get("main") for e in bp["entrances"]):
                self.f("I01", bid, "no main entrance")
            for e in bp["entrances"]:
                if e.get("side") not in SIDES or e.get("kind", "internal") not in self.door_kinds:
                    self.f("I01", bid, "bad entrance %s" % e)
                    ok = False
            for v in list(bp["variants"]) + [bp["change"].get(c) for c in self.changes]:
                if isinstance(v, dict):
                    for a, b2 in (v.get("swap") or {}).items():
                        if b2 not in self.vocab:
                            self.f("I01", bid, "swap to unknown prop %s" % b2)
            lists = [("props", bp["props"])]
            for v in bp["variants"]:
                lists.append(("variant " + str(v.get("id")), v.get("add", [])))
            for c in self.changes:
                if isinstance(bp["change"].get(c), dict):
                    lists.append(("change " + c, bp["change"][c].get("add", [])))
            for where, lst in lists:
                for k, p in enumerate(lst):
                    if pid(p) not in self.vocab:
                        self.f("I01", bid, "%s: unknown prop %s" % (where, pid(p)))
                    if p.get("facing", "s") not in FACINGS:
                        self.f("I01", bid, "%s: bad facing %s" % (where, p.get("facing")))
                    a = p.get("anchor", "")
                    if a and not (re.fullmatch(r"wall:[nsew]", a) or re.fullmatch(r"corner:[ns][ew]", a)):
                        self.f("I01", bid, "%s: bad anchor %s" % (where, a))
                    if "by" in p:
                        of = p["by"].get("of")
                        lim = k if where == "props" else len(bp["props"])
                        if not (isinstance(of, int) and 0 <= of < lim) or p["by"].get("side", "s") not in SIDES:
                            self.f("I01", bid, "%s: bad by %s" % (where, p["by"]))
                            ok = False
                    elif not (isinstance(p.get("at"), list) and len(p["at"]) == 2):
                        self.f("I01", bid, "%s: prop %s has neither at nor by" % (where, pid(p)))
                        ok = False
            for key in ("lights", "work", "sleep", "loot"):
                for sp in bp.get(key, []):
                    if "of" in sp:
                        if not (isinstance(sp["of"], int) and 0 <= sp["of"] < len(bp["props"])) or sp.get("side", "s") not in SIDES:
                            self.f("I01", bid, "%s spot: bad of %s" % (key, sp))
                            ok = False
                    elif not (isinstance(sp.get("at"), list) and len(sp["at"]) == 2):
                        self.f("I01", bid, "%s spot without at or of" % key)
                        ok = False
            for l in bp["lights"]:
                if l.get("kind") not in self.light_kinds:
                    self.f("I01", bid, "unknown light kind %s" % l.get("kind"))
            for l in bp["loot"]:
                if l.get("kind") not in self.loot_kinds:
                    self.f("I01", bid, "unknown loot kind %s" % l.get("kind"))
            for v in bp["variants"]:
                if not v.get("id") or float(v.get("weight", 1)) <= 0:
                    self.f("I01", bid, "variant without id or weight")
        return ok

    # I02
    def points(self, bp):
        bid = bp["id"]
        pts = []
        for p in bp["props"]:
            if "at" in p:
                pts.append(("prop " + str(pid(p)), p["at"]))
        for v in bp["variants"]:
            for p in v.get("add", []):
                if "at" in p:
                    pts.append(("variant prop " + str(pid(p)), p["at"]))
        for c in self.changes:
            for p in (bp["change"].get(c) or {}).get("add", []):
                if "at" in p:
                    pts.append(("change prop " + str(pid(p)), p["at"]))
        for key in ("lights", "work", "sleep", "loot"):
            for s in bp.get(key, []):
                if "of" not in s:
                    pts.append((key, s.get("at", [-1, -1])))
        for p in bp.get("customer", []):
            pts.append(("customer", p))
        for a, b in bp.get("sight", []):
            pts += [("sight", a), ("sight", b)]
        for e in bp["entrances"]:
            pts.append(("entrance", [float(e.get("at", 0.5)), 0.5]))
        for what, p in pts:
            if not (0 - EPS <= float(p[0]) <= 1 + EPS and 0 - EPS <= float(p[1]) <= 1 + EPS):
                self.f("I02", bid, "%s at %s outside [0, 1]" % (what, p))

    # I03
    def heights(self, bp):
        bid, b = bp["id"], self.b
        hmin = float(bp["size"]["h"][0])
        need = max(b["h2"], b["room_h"])
        if hmin + EPS < need:
            self.f("I03", bid, "room height %.2f < %.2f (SCALE H2 / interior.room_h_min)" % (hmin, need))
        for l in bp["lights"]:
            if l.get("kind") == self.hung and not (b["lamp"] - EPS <= float(l.get("h", 0)) <= hmin + EPS):
                self.f("I03", bid, "hung lamp at %.2f m: bottom under %.2f m or over the ceiling" % (float(l.get("h", 0)), b["lamp"]))
        allp = list(bp["props"]) + [p for v in bp["variants"] for p in v.get("add", [])]
        for p in allp:
            rec = self.vocab.get(pid(p))
            if rec and not rec.get("through") and float(rec["size"][2]) > hmin - 0.1 + EPS:
                self.f("I03", bid, "prop %s %.2f m tall under a %.2f m ceiling" % (pid(p), float(rec["size"][2]), hmin))

    def configs(self, bp):
        sz = bp["size"]
        sizes = [("min", float(sz["w"][0]), float(sz["d"][0])), ("max", float(sz["w"][1]), float(sz["d"][1]))]
        mods = [("base", None, None)]
        mods += [("variant " + v["id"], v["id"], None) for v in bp["variants"]]
        mods += [("change " + c, None, c) for c in self.changes if isinstance(bp["change"].get(c), dict)]
        for sn, w, d in sizes:
            for mn, v, c in mods:
                yield "%s %s" % (sn, mn), sn, w, d, v, c

    def realised(self, bp):
        bid, b = bp["id"], self.b
        store = bool(bp.get("store"))
        gaps = {}
        for label, sn, w, d, var, ch in self.configs(bp):
            real = realize(bp, self.vocab, w, d, var, ch)
            props = real["props"]
            blk = [p for p in props if p["blocks"]]
            # I04 doors
            for e in bp["entrances"]:
                s, lo, hi, L = opening(e, w, d)
                ew = float(e.get("w", 1.0))
                if label == "min base":
                    if ew + EPS < b["door_w"]:
                        self.f("I04", bid, "entrance %s %.2f m wide < door_w %.2f" % (s, ew, b["door_w"]))
                    if lo < 0.1 - EPS or hi > L - 0.1 + EPS:
                        self.f("I04", bid, "entrance %s does not fit its wall at the smallest size" % s)
                leaves = max(1, int(e.get("leaves", 1)))
                depth = max(b["keep"], ew / leaves if e.get("leaf", True) else 0.0)
                ex = b["keep_extra"] / 2
                if s == "s":
                    z = (lo - ex, d - depth, hi + ex, d)
                elif s == "n":
                    z = (lo - ex, 0.0, hi + ex, depth)
                elif s == "w":
                    z = (0.0, lo - ex, depth, hi + ex)
                else:
                    z = (w - depth, lo - ex, w, hi + ex)
                for p in blk:
                    ox, oz = rect_overlap(rect_of(p), z)
                    if ox > 0.01 and oz > 0.01:
                        self.f("I04", bid, "%s: %s in the keep-clear of the %s entrance" % (label, p["id"], s))
            for p in props:
                kf = p["keep_front"]
                if kf <= 0:
                    continue
                r0 = rect_of(p)
                zone = {"s": (r0[0], r0[3], r0[2], r0[3] + kf), "n": (r0[0], r0[1] - kf, r0[2], r0[1]),
                        "e": (r0[2], r0[1], r0[2] + kf, r0[3]), "w": (r0[0] - kf, r0[1], r0[0], r0[3])}[p["facing"]]
                for q in blk:
                    if q is p:
                        continue
                    ox, oz = rect_overlap(rect_of(q), zone)
                    if ox > 0.01 and oz > 0.01:
                        self.f("I04", bid, "%s: %s stands in front of %s" % (label, q["id"], p["id"]))
            # I08 overlap / inside
            for k, p in enumerate(props):
                rp = rect_of(p)
                if rp[0] < -0.01 or rp[1] < -0.01 or rp[2] > w + 0.01 or rp[3] > d + 0.01:
                    self.f("I08", bid, "%s: %s outside the walls" % (label, p["id"]))
                if not p["blocks"]:
                    continue
                for q in props[k + 1:]:
                    if q["blocks"]:
                        ox, oz = rect_overlap(rp, rect_of(q))
                        if ox > 0.01 and oz > 0.01:
                            self.f("I08", bid, "%s: %s overlaps %s" % (label, p["id"], q["id"]))
            # I07 gaps (both sizes, base and each modification)
            wall_rects = {"w": (-1.0, 0.0, 0.0, d), "e": (w, 0.0, w + 1.0, d), "n": (0.0, -1.0, w, 0.0), "s": (0.0, d, w, d + 1.0)}
            rects = [rect_of(p) for p in blk]
            for k, p in enumerate(blk):
                rp = rects[k]
                for s, wr in wall_rects.items():
                    key = (label.split(" ", 1)[1], p["id"], k, "wall", s)
                    gv = rect_gap(rp, wr)
                    if self.b["tight"] < gv < self.b["way_w"] and gap_filled(rp, wr, rects[:k] + rects[k + 1:]):
                        gv = 0.0
                    gaps.setdefault(key, {})[sn] = gv
                for k2 in range(k + 1, len(blk)):
                    key = (label.split(" ", 1)[1], p["id"], k, blk[k2]["id"], k2)
                    gv = rect_gap(rp, rects[k2])
                    if self.b["tight"] < gv < self.b["way_w"] and gap_filled(rp, rects[k2], [r for m, r in enumerate(rects) if m not in (k, k2)]):
                        gv = 0.0
                    gaps.setdefault(key, {})[sn] = gv
            # I05 walk
            g, seen, doors, main = walk(bp, real, b["r"], b["cell"])
            for name, seeds in doors:
                if not any(seen[j * g.nx + i] for i, j in seeds):
                    self.f("I05", bid, "%s: entrance %s not reached from the main entrance" % (label, name))
            for key in ("work", "sleep"):
                for p in real[key]:
                    if not g.near(seen, p, b["cell"]):
                        self.f("I05", bid, "%s: %s spot (%.2f, %.2f) is not standing floor reached from the door" % (label, key, p[0], p[1]))
            for p in real["loot"]:
                if not g.near(seen, p, b["reach"]):
                    self.f("I05", bid, "%s: loot spot (%.2f, %.2f) out of reach" % (label, p[0], p[1]))
            cp = real["customer"]
            for p in cp:
                if not g.near(seen, p, b["cell"]):
                    self.f("I05", bid, "%s: customer point (%.2f, %.2f) not reached" % (label, p[0], p[1]))
            for a, c in zip(cp, cp[1:]):
                n = max(1, int(math.hypot(c[0] - a[0], c[1] - a[1]) / (b["cell"] / 2)))
                for t in range(n + 1):
                    x = a[0] + (c[0] - a[0]) * t / n
                    z = a[1] + (c[1] - a[1]) * t / n
                    if not g.near(seen, (x, z), b["cell"]):
                        self.f("I05", bid, "%s: customer path blocked near (%.2f, %.2f)" % (label, x, z))
                        break
            # I09 share
            empty = Grid(w, d, b["cell"])
            for seg in wall_segments(bp, w, d):
                empty.stamp(seg, b["r"])
            total = sum(1 for k in range(len(empty.blocked)) if not empty.blocked[k])
            got = sum(seen)
            share = got / total if total else 0.0
            self.share.setdefault(bid, {})[label] = round(share, 4)
            need = b["share_store"] if store else b["share"]
            if share + EPS < need:
                self.f("I09", bid, "%s: cramped, %.0f%% of the floor clear (needs %.0f%%)" % (label, share * 100, need * 100))
            # I06 way
            wr = b["way_w"] / 2
            g2, seen2, doors2, _ = walk(bp, real, wr, b["cell"])
            for name, seeds in doors2:
                if not any(seen2[j * g2.nx + i] for i, j in seeds):
                    self.f("I06", bid, "%s: no %.2f m way from the main entrance to %s" % (label, b["way_w"], name))
            for key in ("work", "sleep"):
                for p in real[key]:
                    if not g2.near(seen2, p, b["reach"]):
                        self.f("I06", bid, "%s: no %.2f m way to the %s spot (%.2f, %.2f)" % (label, b["way_w"], key, p[0], p[1]))
            for p in cp:
                if not g2.near(seen2, p, b["reach"]):
                    self.f("I06", bid, "%s: no %.2f m way along the customer path at (%.2f, %.2f)" % (label, b["way_w"], p[0], p[1]))
            # I12 sight
            for a, c in real["sight"]:
                n = max(1, int(math.hypot(c[0] - a[0], c[1] - a[1]) / 0.1))
                hit = None
                for t in range(n + 1):
                    x = a[0] + (c[0] - a[0]) * t / n
                    z = a[1] + (c[1] - a[1]) * t / n
                    for p in blk:
                        rp = rect_of(p)
                        if p["h"] > b["eye"] and rp[0] < x < rp[2] and rp[1] < z < rp[3]:
                            hit = p["id"]
                    if hit:
                        break
                if hit:
                    self.f("I12", bid, "%s: %s blocks a sight line" % (label, hit))
        for key, by in gaps.items():
            vals = [by[s] for s in ("min", "max") if s in by]
            bad = [s for s in ("min", "max") if s in by and self.b["tight"] + EPS < by[s] < self.b["way_w"] - EPS]
            if bad:
                mod, pid, _, other, o = key
                self.f("I07", bid, "%s %s: %s to %s%s leaves %.2f m (touch: <= %.2f, or a way: >= %.2f)" % (
                    bad[0], mod, pid, other, (" " + o) if other == "wall" else "", by[bad[0]], self.b["tight"], self.b["way_w"]))

    # I11
    def spots(self, bp):
        bid = bp["id"]
        d = self.doc
        sleep_p = set(d.get("sleep_purposes", []))
        work_p = set(d.get("work_purposes", []))
        if not bp["loot"]:
            self.f("I11", bid, "no loot spot")
        if sleep_p & set(bp["purposes"]) and not bp.get("sleep"):
            self.f("I11", bid, "a sleeping purpose without sleep spots")
        if work_p & set(bp["purposes"]) and not bp.get("work"):
            self.f("I11", bid, "a work purpose without work spots")
        if bp.get("public"):
            cp = bp.get("customer", [])
            if len(cp) < 2:
                self.f("I11", bid, "public room without a customer path")
            else:
                w, dd = float(bp["size"]["w"][0]), float(bp["size"]["d"][0])
                p0 = (float(cp[0][0]) * w, float(cp[0][1]) * dd)
                if not any(math.hypot(p0[0] - door_point(e, w, dd)[0], p0[1] - door_point(e, w, dd)[1]) <= 1.5
                           for e in bp["entrances"] if e.get("kind") in ("front", "back")):
                    self.f("I11", bid, "customer path does not start at a street entrance")
        if len(bp["variants"]) < 2:
            self.f("I11", bid, "fewer than 2 variants")
        for c in self.changes:
            if not isinstance(bp["change"].get(c), dict):
                self.f("I11", bid, "change %s missing" % c)

    # I10
    def programmes(self):
        d = self.doc
        bps = d.get("blueprints", [])
        progs = d.get("buildings", {})
        order = d.get("wealth", {}).get("order", [])
        trades = d.get("trades", {})
        types = self.known.get("types")
        roles = self.known.get("roles")
        for pid, pg in progs.items():
            purp = [r["purpose"] for r in pg.get("rooms", [])]
            for t in pg.get("types", []):
                if types is not None and t not in types:
                    self.f("I10", pid, "unknown building type %s" % t)
            for tr in pg.get("trades", []):
                if tr != "*" and tr not in trades:
                    self.f("I10", pid, "unknown trade %s" % tr)
            for a, c in pg.get("near", []) + pg.get("far", []):
                if a not in purp or c not in purp:
                    self.f("I10", pid, "near/far pair %s-%s names a purpose the programme lacks" % (a, c))
            for r in pg.get("rooms", []):
                for wv in r.get("wealth", pg.get("wealth", order)):
                    if wv not in pg.get("wealth", order):
                        self.f("I10", pid, "room %s names wealth %s the programme lacks" % (r["purpose"], wv))
                        continue
                    hit = [bp for bp in bps if r["purpose"] in bp.get("purposes", [])
                           and ("*" in bp.get("buildings", []) or pid in bp.get("buildings", []))
                           and ("*" in bp.get("wealth", []) or wv in bp.get("wealth", []))]
                    if not hit:
                        self.f("I10", pid, "no blueprint for %s at wealth %s" % (r["purpose"], wv))
            if not pg.get("rooms"):
                self.f("I10", pid, "programme without rooms")
        for tid, tr in trades.items():
            if roles is not None:
                for r in tr.get("roles", []):
                    if r not in roles:
                        self.f("I10", tid, "trade role %s is not a resident role of the game" % r)
            if not any(tid in pg.get("trades", []) for pg in progs.values()):
                self.f("I10", tid, "trade has no building programme")
        used = set()
        for pg in progs.values():
            used |= {r["purpose"] for r in pg.get("rooms", [])}
        for bp in bps:
            if not set(bp.get("purposes", [])) & used:
                self.f("I10", bp.get("id", "?"), "blueprint serves no programme's room")
        cov = d.get("coverage", {})
        if len(bps) < int(cov.get("blueprints_min", 0)):
            self.f("I10", "doc", "%d blueprints < coverage.blueprints_min %d" % (len(bps), int(cov["blueprints_min"])))
        for wv in cov.get("home_wealth", []):
            if not any(wv in pg.get("wealth", []) and pg.get("home") for pg in progs.values()):
                self.f("I10", "doc", "no home programme for wealth %s" % wv)
        for k in cov.get("kinds", []):
            if not any(pg.get("kind") == k for pg in progs.values()):
                self.f("I10", "doc", "no programme of kind %s" % k)

    def run(self):
        if not self.schema():
            return self.out
        for bp in self.doc["blueprints"]:
            self.points(bp)
            self.heights(bp)
            self.spots(bp)
            self.realised(bp)
        self.programmes()
        return self.out


def known_from_repo(root):
    """Building types and resident roles the game's data and code name."""
    types, roles = set(), set()
    try:
        types |= set(load_json(os.path.join(root, "data/themes/fantasy/structures/types.json"))["types"].keys())
        sr = load_json(os.path.join(root, "data/world/settlement_rules.json"))
        types |= set(sr.get("footprints", {}).keys())
        for t in sr.get("trades", []):
            types |= set(t.get("homes", [])) | set(t.get("work", []))
        for i in sr.get("inns", []):
            types.add(i.get("id"))
        hr = load_json(os.path.join(root, "data/themes/fantasy/structures/hamlet_roles.json"))
        for v in hr.get("building_groups", {}).values():
            types |= set(v)
        st = hr.get("settlement_types", {})
        for v in st.values():
            types |= set(v) if isinstance(v, list) else {v}
        for v in hr.get("resident_roles", {}).values():
            roles |= set(v)
        roles |= set(hr.get("work_order", {}).keys())
        fa = load_json(os.path.join(root, "data/themes/fantasy/structures/furnish_archetypes.json"))
        types |= set(fa.get("types", {}).keys())
    except (OSError, KeyError, ValueError):
        return {}
    bpgd = os.path.join(root, "game/world/plans/building_plan.gd")
    if os.path.exists(bpgd):
        m = re.search(r"const ROLES := \[(.*?)\]", open(bpgd, encoding="utf-8").read())
        if m:
            roles |= set(re.findall(r'&"(\w+)"', m.group(1)))
    return {"types": types, "roles": roles}


def lint_doc(doc, root, known=True):
    L = Lint(doc, load_props(root), load_play(root), known_from_repo(root) if known else {})
    return L.run(), L


def parity(doc, root):
    """Numbers the GDScript twin must reproduce: per blueprint, the clear share of every realisation."""
    _, L = lint_doc(doc, root, known=False)
    return {"format": "realm-interior-parity", "share": L.share}


def coverage_md(doc):
    rows = ["| programme | kind | types | wealth | trades | rooms |", "|---|---|---|---|---|---|"]
    for pid, pg in sorted(doc.get("buildings", {}).items()):
        rows.append("| %s | %s | %s | %s | %s | %s |" % (pid, pg.get("kind", ""), ", ".join(pg.get("types", [])),
                    ", ".join(pg.get("wealth", [])), ", ".join(pg.get("trades", [])),
                    ", ".join("%s %s" % (r["purpose"], "-".join(str(x) for x in r.get("count", [1, 1]))) for r in pg.get("rooms", []))))
    return "\n".join(rows)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", default=os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")))
    ap.add_argument("--check", action="store_true", help="lint the repo data and the parity fixture")
    ap.add_argument("--doc", help="lint this blueprints document instead")
    ap.add_argument("--json", help="write findings as JSON")
    ap.add_argument("--parity", help="write the parity numbers to this path")
    ap.add_argument("--coverage", action="store_true")
    a = ap.parse_args(argv)
    path = a.doc or os.path.join(a.root, BP_REL)
    doc = load_json(path)
    if a.coverage:
        print(coverage_md(doc))
        return 0
    if a.parity:
        with open(a.parity, "w", encoding="utf-8", newline="\n") as f:
            json.dump(parity(doc, a.root), f, indent=1, sort_keys=True)
            f.write("\n")
        print("wrote", a.parity)
        return 0
    out, L = lint_doc(doc, a.root, known=not a.doc)
    stale = False
    if a.check and not a.doc:
        pp = os.path.join(a.root, PARITY_REL)
        want = {"format": "realm-interior-parity", "share": L.share}
        have = load_json(pp) if os.path.exists(pp) else None
        if have != json.loads(json.dumps(want)):
            stale = True
            print("STALE: %s (regenerate: interior_lint.py --parity %s)" % (PARITY_REL, PARITY_REL))
    for r, w, m in out:
        print("%s %s: %s" % (r, w, m))
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump([{"rule": r, "where": w, "msg": m} for r, w, m in out], f, indent=1)
    n_bp = len(doc.get("blueprints", []))
    n_pg = len(doc.get("buildings", {}))
    print("interior_lint: %d blueprints, %d programmes, %d findings%s" % (n_bp, n_pg, len(out), ", parity stale" if stale else ""))
    return 1 if (out or stale) else 0


if __name__ == "__main__":
    sys.exit(main())
