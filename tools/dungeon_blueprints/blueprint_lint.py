#!/usr/bin/env python3
"""Dungeon room blueprint validator (cloud S, docs/cloud/s/BLUEPRINTS.md section 5).

Checks every blueprint of data/themes/<theme>/dungeons/blueprints/*.json against the play-space bands of
data/dungeons/play_space.json and the prop vocabulary of data/themes/<theme>/dungeons/props.json:

  B01 schema        B02 points inside      B03 heights and doors     B04 fight clear square
  B05 walk          B06 doors keep clear   B07 props overlap / walls B08 programme coverage
  B09 programme refs B10 boss rooms        B11 the clear disc        B12 fits the generator's rooms

Usage:
  python3 -I -B tools/dungeon_blueprints/blueprint_lint.py --root . [--theme fantasy] [--extra pack.json ...]
          [--report out.md] [--json out.json]
Exit 1 when any error is found. A file given with --extra is merged as a mod pack row file would be (rows by id).
"""
from __future__ import annotations

import argparse
import glob
import json
import math
import os
import sys
from collections import deque

SIDES = ("n", "s", "e", "w")
EPS = 1e-4  # the same tolerance as RoomBlueprints.EPS (float32 there)
FACINGS = ("n", "s", "e", "w", "in", "out", "door")
ZONES = ("entry", "mid", "deep", "any")
ROLES = ("entrance", "room", "hall", "junction", "side", "reward", "key", "lever", "boss", "secret",
         "stair_up", "stair_down", "set_piece")
CHANGES = ("age", "flood", "fire", "occupant")


class Ctx:
    def __init__(self, play: dict, props: dict, kinds: dict):
        self.play = play
        self.props = props
        self.kinds = kinds
        self.errors: list[tuple[str, str, str]] = []  # (rule, where, message)
        self._seen: dict = {}

    def err(self, rule: str, where: str, msg: str) -> None:
        # one row per fault: the same fault in several layouts (variant+change at a size) is counted, not repeated
        core = msg.split(": ", 1)[1] if " m: " in msg else msg
        key = (rule, where, core)
        if key in self._seen:
            self._seen[key] += 1
            return
        self._seen[key] = 1
        self.errors.append((rule, where, msg))


def load_json(p: str):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def load_docs(root: str, theme: str, extra: list[str]):
    base = os.path.join(root, "data", "themes", theme, "dungeons")
    play = load_json(os.path.join(root, "data", "dungeons", "play_space.json"))
    props = dict(load_json(os.path.join(base, "props.json"))["props"])
    kinds = load_json(os.path.join(base, "kinds.json"))
    files = {}
    for p in sorted(glob.glob(os.path.join(base, "blueprints", "*.json"))):
        files[os.path.basename(p)] = load_json(p)
    for p in extra:
        doc = load_json(p)
        name = os.path.basename(p)
        tgt = files.get(name)
        if tgt is None:
            files[name] = doc
            continue
        rows = {r.get("id"): i for i, r in enumerate(tgt.get("blueprints", []))}
        for r in doc.get("blueprints", []):
            if r.get("$pack") == "remove":
                if r.get("id") in rows:
                    tgt["blueprints"][rows[r["id"]]] = None
                continue
            if r.get("id") in rows and r.get("$pack") != "replace":
                tgt["blueprints"][rows[r["id"]]].update(r)
            elif r.get("id") in rows:
                tgt["blueprints"][rows[r["id"]]] = r
            else:
                tgt.setdefault("blueprints", []).append(r)
        tgt["blueprints"] = [r for r in tgt.get("blueprints", []) if r is not None]
        if "programme" in doc:
            tgt["programme"] = doc["programme"]
        if "props" in doc:
            tgt.setdefault("props", {}).update(doc["props"])
    clashes = []
    for name, doc in files.items():
        for pid, rec in doc.get("props", {}).items():
            if pid in props and props[pid] != rec:
                clashes.append((name, pid))
            props[pid] = rec
    play["_prop_clashes"] = clashes
    return play, props, kinds, files


# ---------------------------------------------------------------- geometry

def pname(p) -> str:
    """A placement's prop id: "prop" (data packs merge list rows by "id", so placements do not use it); "id" read too."""
    return p.get("prop", p.get("id")) if isinstance(p, dict) else None


def is_pair(v) -> bool:
    return isinstance(v, list) and len(v) == 2 and all(isinstance(x, (int, float)) for x in v)


def footprint(prop_size, facing: str):
    w, d = float(prop_size[0]), float(prop_size[1])
    return (d, w) if facing in ("e", "w") else (w, d)


def resolve_facing(f: str, u: float, v: float) -> str:
    if f in ("n", "s", "e", "w"):
        return f
    du, dv = u - 0.5, v - 0.5
    if f == "door":
        return "s"
    if f == "in":
        return ("w" if du > 0 else "e") if abs(du) > abs(dv) else ("n" if dv > 0 else "s")
    # out: towards the nearest wall
    return ("e" if du > 0 else "w") if abs(du) > abs(dv) else ("s" if dv > 0 else "n")


def expand_props(plist, props_vocab, w, d, rep_max=True, entrances=None, keep=1.0):
    """Props -> list of (id, cx, cz, fw, fd, blocks) in metres, room-local (x east, z south)."""
    out = []
    free = []
    for pr in plist:
        pid = pname(pr)
        if pid not in props_vocab:
            continue
        if min(w, d) < float(pr.get("min_side", 0.0)) - EPS:
            continue   # furniture that comes only when the room is stretched this far
        at = pr.get("at", [0.5, 0.5])
        if at == "wall":
            free.append(pr)
            continue
        if not is_pair(at):
            continue
        rep = pr.get("repeat")
        pts = [tuple(at)]
        if isinstance(rep, dict):
            n = rep.get("n", [1, 1])
            n = int(n[1] if rep_max else n[0]) if isinstance(n, list) else int(n)
            span = float(rep.get("span", 0.8))
            along = rep.get("along", "u")
            pts = []
            for i in range(max(1, n)):
                t = 0.0 if n <= 1 else (i / (n - 1) - 0.5) * span
                pts.append((at[0] + t, at[1]) if along == "u" else (at[0], at[1] + t))
        for (u, v) in pts:
            fac = resolve_facing(pr.get("facing", "n"), u, v)
            fw, fd = footprint(props_vocab[pid]["size"], fac)
            cx, cz = u * w, v * d
            anchor = pr.get("anchor", "")
            if anchor == "wall:w":
                cx = fw / 2
            elif anchor == "wall:e":
                cx = w - fw / 2
            elif anchor == "wall:n":
                cz = fd / 2
            elif anchor == "wall:s":
                cz = d - fd / 2
            out.append((pid, cx, cz, fw, fd, bool(pr.get("blocks", props_vocab[pid]["blocks"])), u, v))
    for k, pr in enumerate(free):
        out.append(place_on_wall(pr, props_vocab, w, d, out, entrances or [], keep, k))
    return out


def wall_slots(w, d, k):
    """The wall slots a free prop tries, in a fixed order that starts at a different wall for each free prop."""
    order = ["n", "e", "w", "s"]
    order = order[k % 4:] + order[:k % 4]
    ts = [0.15, 0.85, 0.5, 0.3, 0.7, 0.05, 0.95, 0.4, 0.6, 0.2, 0.8]
    return [(side, t) for side in order for t in ts]


def place_on_wall(pr, props_vocab, w, d, placed, entrances, keep, k):
    """A prop with "at": "wall" goes to the first wall slot where it fits: inside the walls, clear of the blocking
    props already placed and of every entrance's keep-clear box. No slot: it is reported at [-1, -1] (B07)."""
    pid = pname(pr)
    blk = bool(pr.get("blocks", props_vocab[pid]["blocks"]))
    for side, t in wall_slots(w, d, k):
        fac = {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
        fw, fd = footprint(props_vocab[pid]["size"], fac)
        if side in ("n", "s"):
            cx = min(max(t * w, fw / 2), w - fw / 2)
            cz = fd / 2 if side == "n" else d - fd / 2
        else:
            cz = min(max(t * d, fd / 2), d - fd / 2)
            cx = fw / 2 if side == "w" else w - fw / 2
        if fw > w or fd > d:
            continue
        ok = True
        for q in placed:
            if (blk and q[5]) and abs(cx - q[1]) < (fw + q[3]) / 2 - EPS and abs(cz - q[2]) < (fd + q[4]) / 2 - EPS:
                ok = False
                break
        if ok and blk:
            for e in entrances:
                bx0, bx1, bz0, bz1 = keep_box(e, w, d, keep)
                if cx + fw / 2 > bx0 + EPS and cx - fw / 2 < bx1 - EPS and cz + fd / 2 > bz0 + EPS and cz - fd / 2 < bz1 - EPS:
                    ok = False
                    break
        if ok:
            return (pid, cx, cz, fw, fd, blk, cx / w, cz / d)
    return (pid, -1.0, -1.0, 0.0, 0.0, blk, -1.0, -1.0)


def keep_box(e, w, d, keep):
    ex, ez = entrance_point(e, w, d, 0.0)
    hw = float(e["w"]) / 2
    s = e.get("side")
    if s in ("n", "s"):
        return (ex - hw, ex + hw) + ((0.0, keep) if s == "n" else (d - keep, d))
    return ((0.0, keep) if s == "w" else (w - keep, w)) + (ez - hw, ez + hw)


def apply_change(base_props, variant, change):
    plist = [dict(p) for p in base_props]
    if variant:
        rem = set(variant.get("remove", []))
        plist = [p for p in plist if pname(p) not in rem] + [dict(p) for p in variant.get("add", [])]
    if change:
        rem = set(change.get("remove", []))
        plist = [p for p in plist if pname(p) not in rem] + [dict(p) for p in change.get("add", [])]
    return plist


class Grid:
    def __init__(self, w, d, cell):
        self.cell = cell
        self.nx = max(1, int(math.floor(w / cell + 1e-6)))
        self.nz = max(1, int(math.floor(d / cell + 1e-6)))
        self.blocked = [[False] * self.nx for _ in range(self.nz)]

    def mark(self, cx, cz, hw, hd):
        c = self.cell
        x0 = int(math.floor((cx - hw) / c + EPS))
        x1 = int(math.ceil((cx + hw) / c - EPS))
        z0 = int(math.floor((cz - hd) / c + EPS))
        z1 = int(math.ceil((cz + hd) / c - EPS))
        for z in range(max(0, z0), min(self.nz, z1)):
            row = self.blocked[z]
            for x in range(max(0, x0), min(self.nx, x1)):
                row[x] = True

    def cell_of(self, x, z):
        return (min(self.nx - 1, max(0, int(x / self.cell))), min(self.nz - 1, max(0, int(z / self.cell))))

    def largest_square(self) -> float:
        best = 0
        prev = [0] * (self.nx + 1)
        for z in range(self.nz):
            cur = [0] * (self.nx + 1)
            for x in range(self.nx):
                if not self.blocked[z][x]:
                    cur[x + 1] = 1 + min(prev[x], prev[x + 1], cur[x])
                    best = max(best, cur[x + 1])
            prev = cur
        return best * self.cell

    def flood(self, start):
        sx, sz = start
        seen = [[False] * self.nx for _ in range(self.nz)]
        if self.blocked[sz][sx]:
            return seen
        q = deque([start])
        seen[sz][sx] = True
        while q:
            x, z = q.popleft()
            for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx_, nz_ = x + dx, z + dz
                if 0 <= nx_ < self.nx and 0 <= nz_ < self.nz and not seen[nz_][nx_] and not self.blocked[nz_][nx_]:
                    seen[nz_][nx_] = True
                    q.append((nx_, nz_))
        return seen


def entrance_point(e, w, d, inset):
    at = float(e.get("at", 0.5))
    s = e.get("side", "s")
    if s == "s":
        return (at * w, d - inset)
    if s == "n":
        return (at * w, inset)
    if s == "e":
        return (w - inset, at * d)
    return (inset, at * d)


def near_free(seen, grid, x, z, radius):
    """Any reached cell within radius metres of (x, z)."""
    r = int(math.ceil(radius / grid.cell))
    cx, cz = grid.cell_of(x, z)
    for zz in range(max(0, cz - r), min(grid.nz, cz + r + 1)):
        for xx in range(max(0, cx - r), min(grid.nx, cx + r + 1)):
            if seen[zz][xx]:
                return True
    return False


# ---------------------------------------------------------------- checks

def check_points(ctx: Ctx, bp: dict, where: str):
    pts = []
    for key in ("props", "lights", "ambush", "loot", "cover", "clue_spots"):
        for i, r in enumerate(bp.get(key, []) or []):
            pts.append((f"{key}[{i}]", r.get("at") if isinstance(r, dict) else None))
    for i, p in enumerate(bp.get("patrol", []) or []):
        pts.append((f"patrol[{i}]", p))
    for i, s in enumerate(bp.get("sight", []) or []):
        if isinstance(s, list):
            for j, p in enumerate(s):
                pts.append((f"sight[{i}][{j}]", p))
    for ch in (bp.get("change") or {}).values():
        if isinstance(ch, dict):
            blocks = [ch] + [v for v in ch.values() if isinstance(v, dict)]
            for b in blocks:
                for i, r in enumerate(b.get("add", []) or []):
                    pts.append((f"change.add[{i}]", r.get("at")))
    for var in bp.get("variants", []) or []:
        for i, r in enumerate(var.get("add", []) or []):
            pts.append((f"variant {var.get('id')}.add[{i}]", r.get("at")))
    for name, p in pts:
        if p == "wall" and name.split("[")[0] != "loot":
            continue
        if not is_pair(p):
            ctx.err("B01", where, f"{name}: 'at' must be [u, v]")
        elif not (0.0 <= p[0] <= 1.0 and 0.0 <= p[1] <= 1.0):
            ctx.err("B02", where, f"{name}: {p} outside the room [0, 1]")


def check_schema(ctx: Ctx, bp: dict, where: str, kind_names) -> bool:
    ok = True
    for key in ("id", "kinds", "purposes", "roles", "size", "entrances", "props", "lights", "patrol", "change", "variants"):
        if key not in bp:
            ctx.err("B01", where, f"missing '{key}'")
            ok = False
    if not ok:
        return False
    for k in bp["kinds"]:
        if k != "*" and k not in kind_names:
            ctx.err("B01", where, f"unknown kind '{k}'")
    for r in bp["roles"]:
        if r not in ROLES:
            ctx.err("B01", where, f"unknown role '{r}'")
    if not bp["purposes"]:
        ctx.err("B01", where, "no purposes")
    sz = bp["size"]
    for ax in ("w", "d", "h"):
        v = sz.get(ax) if isinstance(sz, dict) else None
        if not is_pair(v) or v[0] <= 0 or v[0] > v[1]:
            ctx.err("B01", where, f"size.{ax} must be [min, max] with 0 < min <= max")
            ok = False
    mains = [e for e in bp["entrances"] if e.get("main")]
    if len(mains) != 1:
        ctx.err("B01", where, f"needs exactly one main entrance (has {len(mains)})")
        ok = False
    for e in bp["entrances"]:
        if e.get("side") not in SIDES or not isinstance(e.get("at", 0.5), (int, float)) or not 0 <= e.get("at", 0.5) <= 1:
            ctx.err("B01", where, f"entrance {e}: side n/s/e/w and at 0..1")
            ok = False
        if not isinstance(e.get("w"), (int, float)):
            ctx.err("B01", where, f"entrance {e}: no width")
            ok = False
    allp = list(bp["props"])
    for var in bp["variants"]:
        allp += var.get("add", [])
    for ch in bp["change"].values():
        if isinstance(ch, dict):
            allp += ch.get("add", [])
            for sub in ch.values():
                if isinstance(sub, dict):
                    allp += sub.get("add", [])
    for pr in allp:
        if "id" in pr:
            ctx.err("B01", where, f"placement of '{pname(pr)}' keys its prop by 'id': use 'prop' (packs merge rows by id)")
        if pname(pr) not in ctx.props:
            ctx.err("B01", where, f"unknown prop '{pname(pr)}'")
        if pr.get("facing", "n") not in FACINGS:
            ctx.err("B01", where, f"prop {pr.get('id')}: bad facing '{pr.get('facing')}'")
        a = pr.get("anchor", "")
        if a and a not in ("wall:n", "wall:s", "wall:e", "wall:w"):
            ctx.err("B01", where, f"prop {pr.get('id')}: bad anchor '{a}'")
    if len(bp["patrol"]) < 2:
        ctx.err("B01", where, "patrol needs >= 2 points")
    if not bp.get("loot") and set(bp["roles"]) - {"junction", "stair_up", "stair_down"}:
        ctx.err("B01", where, "no loot spot")
    for c in CHANGES:
        if c not in bp["change"]:
            ctx.err("B01", where, f"change.{c} missing")
    facs = set(ctx.kinds.get("factions", {}).keys()) | {"*"}
    for fac in (bp["change"].get("occupant") or {}):
        if fac not in facs:
            ctx.err("B09", where, f"change.occupant names unknown faction '{fac}'")
    if len(bp["variants"]) < 2:
        ctx.err("B01", where, "needs >= 2 variants")
    ids = [v.get("id") for v in bp["variants"]]
    if len(set(ids)) != len(ids):
        ctx.err("B01", where, "variant ids repeat")
    return ok


def layouts(bp: dict):
    """(label, prop list) for the base, every variant, and every variant under each change."""
    out = []
    ch = bp["change"]
    changes = [("", None)]
    for c in ("age", "flood", "fire"):
        if isinstance(ch.get(c), dict):
            changes.append((c, ch[c]))
    for fac, blk in (ch.get("occupant") or {}).items():
        if isinstance(blk, dict):
            changes.append((f"occupant.{fac}", blk))
    for var in bp["variants"]:
        for cname, cblk in changes:
            out.append((f"{var.get('id')}{'+' + cname if cname else ''}", apply_change(bp["props"], var, cblk)))
    return out


def check_space(ctx: Ctx, bp: dict, where: str):
    PS = ctx.play
    FU = PS["furnish"]
    cell, cap, keep = float(FU["cell"]), float(FU["capsule_r"]), float(FU["door_keep_clear"])
    sz = bp["size"]
    boss = "boss" in bp["roles"]
    if sz["h"][0] < PS["room_h_min"] - 1e-6:
        ctx.err("B03", where, f"height {sz['h'][0]} m < room_h_min {PS['room_h_min']}")
    for e in bp["entrances"]:
        need = PS["door_main_w"] if e.get("main") else PS["door_side_w"]
        if float(e["w"]) < need - 1e-6:
            ctx.err("B03", where, f"entrance {e.get('side')}@{e.get('at')} width {e['w']} m < {need}")
    if boss and sz["h"][0] < PS["boss_h_min"] - 1e-6:
        ctx.err("B10", where, f"boss room height {sz['h'][0]} m < boss_h_min {PS['boss_h_min']}")
    GE = PS.get("generator", {})
    if GE:
        box = GE["boss_box"] if boss else GE["room_box"]
        if sz["w"][0] > box[0] + EPS or sz["d"][0] > box[0] + EPS:
            ctx.err("B12", where, f"smallest size {sz['w'][0]}x{sz['d'][0]} m does not fit the generator's smallest {'boss ' if boss else ''}room {box[0]} m")
        hmax = GE["boss_h_fit_max"] if boss else GE["h_fit_max"]
        if sz["h"][0] > hmax + EPS:
            ctx.err("B12", where, f"lowest height {sz['h'][0]} m above {hmax} m: no level floor leaves room for it")
    sizes = {(w, d) for w in sz["w"] for d in sz["d"]}   # all four corners of the size range
    for (w, d) in sorted(sizes):
        for label, plist in layouts(bp):
            tag = f"{label} at {w}x{d} m"
            placed = expand_props(plist, ctx.props, w, d, True, bp["entrances"], keep)
            # B07 walls and overlap (blocking props only; flat props may overlap)
            for (pid, cx, cz, fw, fd, blk, u, v) in placed:
                if u < 0:
                    ctx.err("B07", where, f"{tag}: no wall slot has room for {pid}")
                    continue
                if cx - fw / 2 < -1e-6 or cx + fw / 2 > w + 1e-6 or cz - fd / 2 < -1e-6 or cz + fd / 2 > d + 1e-6:
                    ctx.err("B07", where, f"{tag}: {pid} at [{u:.2f}, {v:.2f}] crosses a wall")
            bl = [p for p in placed if p[5] and p[6] >= 0]
            for i in range(len(bl)):
                for j in range(i + 1, len(bl)):
                    a, b = bl[i], bl[j]
                    if abs(a[1] - b[1]) < (a[3] + b[3]) / 2 - 0.02 and abs(a[2] - b[2]) < (a[4] + b[4]) / 2 - 0.02:
                        ctx.err("B07", where, f"{tag}: {a[0]} and {b[0]} overlap")
            # B06 doors keep clear
            for e in bp["entrances"]:
                bx0, bx1, bz0, bz1 = keep_box(e, w, d, keep)
                s = e.get("side")
                for (pid, cx, cz, fw, fd, blk, u, v) in bl:
                    if cx + fw / 2 > bx0 + 1e-6 and cx - fw / 2 < bx1 - 1e-6 and cz + fd / 2 > bz0 + 1e-6 and cz - fd / 2 < bz1 - 1e-6:
                        ctx.err("B06", where, f"{tag}: {pid} in the keep-clear of the {s} entrance")
            # B04 / B10 clear square
            g = Grid(w, d, cell)
            for (pid, cx, cz, fw, fd, blk, u, v) in bl:
                g.mark(cx, cz, fw / 2, fd / 2)
            if GE and (bp.get("fight") or boss):
                r = GE["boss_disc_r"] if boss else GE["fight_disc_r"]
                for (pid, cx, cz, fw, fd, blk, u, v) in bl:
                    dx = max(abs(cx - w / 2) - fw / 2, 0.0)
                    dz = max(abs(cz - d / 2) - fd / 2, 0.0)
                    if math.hypot(dx, dz) < r - EPS:
                        ctx.err("B11", where, f"{tag}: {pid} inside the clear disc (r {r} m) at the room's middle")
            sq = g.largest_square()
            if bp.get("fight") and sq < PS["fight_clear"] - 1e-6:
                ctx.err("B04", where, f"{tag}: clear square {sq:.2f} m < fight_clear {PS['fight_clear']}")
            if boss and sq < PS["boss_clear"] - 1e-6:
                ctx.err("B10", where, f"{tag}: clear square {sq:.2f} m < boss_clear {PS['boss_clear']}")
            # B05 walk with capsule dilation
            gw = Grid(w, d, cell)
            for (pid, cx, cz, fw, fd, blk, u, v) in bl:
                gw.mark(cx, cz, fw / 2 + cap, fd / 2 + cap)
            for z in range(gw.nz):  # walls dilate too
                for x in range(gw.nx):
                    px, pz = (x + 0.5) * cell, (z + 0.5) * cell
                    if px < cap or pz < cap or px > w - cap or pz > d - cap:
                        gw.blocked[z][x] = True
            main = [e for e in bp["entrances"] if e.get("main")][0]
            sx, sz_ = entrance_point(main, w, d, cap + cell)
            seen = gw.flood(gw.cell_of(sx, sz_))
            if not near_free(seen, gw, sx, sz_, 0.3):
                ctx.err("B05", where, f"{tag}: the main entrance is blocked")
                continue
            for e in bp["entrances"]:
                ex, ez = entrance_point(e, w, d, cap + cell)
                if not near_free(seen, gw, ex, ez, 0.3):
                    ctx.err("B05", where, f"{tag}: entrance {e.get('side')}@{e.get('at')} not reached from the main one")
            for i, p in enumerate(bp.get("patrol", [])):
                if is_pair(p) and not near_free(seen, gw, p[0] * w, p[1] * d, 0.4):
                    ctx.err("B05", where, f"{tag}: patrol point {i} {p} not reached")
            for i, l in enumerate(bp.get("loot", [])):
                at = l.get("at")
                if is_pair(at) and not near_free(seen, gw, at[0] * w, at[1] * d, 1.2):
                    ctx.err("B05", where, f"{tag}: loot spot {i} {at} not reachable")


def check_programmes(ctx: Ctx, files: dict, bps: list):
    K = ctx.kinds["kinds"]
    by_kind = {k: 0 for k in K}
    shared = 0
    for bp in bps:
        if "*" in bp.get("kinds", []):
            shared += 1
        for k in bp.get("kinds", []):
            if k in by_kind:
                by_kind[k] += 1
    for k, n in by_kind.items():
        if n < 8:
            ctx.err("B08", k, f"{n} blueprints of its own (< 8)")
    if shared < 25:
        ctx.err("B08", "shared", f"{shared} shared blueprints (< 25)")
    progs = {}
    for name, doc in files.items():
        if isinstance(doc.get("programme"), dict):
            progs[doc.get("kind", name[:-5])] = doc["programme"]
    for k, kd in K.items():
        pg = progs.get(k)
        if pg is None:
            ctx.err("B08", k, "no programme")
            continue
        rooms = pg.get("rooms", [])
        purposes = {r.get("purpose") for r in rooms}
        for r in rooms:
            if r.get("zone", "any") not in ZONES:
                ctx.err("B09", k, f"room {r.get('purpose')}: bad zone {r.get('zone')}")
            c = r.get("count", [0, 1])
            if not is_pair(c) or c[0] > c[1] or c[0] < 0:
                ctx.err("B09", k, f"room {r.get('purpose')}: bad count {c}")
            for role in r.get("roles", []):
                if role not in ROLES:
                    ctx.err("B09", k, f"room {r.get('purpose')}: unknown role {role}")
                ok = any((k in bp.get("kinds", []) or "*" in bp.get("kinds", [])) and r.get("purpose") in bp.get("purposes", [])
                         and role in bp.get("roles", []) for bp in bps)
                if not ok:
                    ctx.err("B08", k, f"no blueprint for purpose '{r.get('purpose')}' as role '{role}'")
        # every role the kind's plan uses is taken by some purpose; every plan purpose is in the programme
        for role, plist in kd.get("purposes", {}).items():
            if not any(role in r.get("roles", []) for r in rooms):
                ctx.err("B08", k, f"plan role '{role}' has no programme purpose")
            for pp in plist:
                if pp not in purposes:
                    ctx.err("B08", k, f"plan purpose '{pp}' (role {role}) missing from the programme")
        for key in ("near", "far"):
            for pair in pg.get(key, []):
                if not (isinstance(pair, list) and len(pair) == 2 and all(p in purposes for p in pair)):
                    ctx.err("B09", k, f"{key} pair {pair} names a purpose not in the programme")
        facs = set(kd.get("factions", {}).keys())
        for fac, mp in (pg.get("reuse") or {}).items():
            if fac not in facs:
                ctx.err("B09", k, f"reuse names faction '{fac}' that does not live in a {k}")
                continue
            for src in mp:
                if src not in purposes:
                    ctx.err("B09", k, f"reuse {fac}: '{src}' is not a programme purpose")
                    continue
                if not any(src in bp.get("purposes", []) and (k in bp.get("kinds", []) or "*" in bp.get("kinds", []))
                           and (fac in (bp.get("change", {}).get("occupant") or {}) or "*" in (bp.get("change", {}).get("occupant") or {}))
                           for bp in bps):
                    ctx.err("B09", k, f"reuse {fac}: no blueprint of '{src}' says what {fac} do to it (change.occupant)")


def lint(root: str, theme: str = "fantasy", extra: list[str] | None = None, docs=None):
    play, props, kinds, files = docs if docs is not None else load_docs(root, theme, extra or [])
    ctx = Ctx(play, props, kinds)
    for name, pid in play.get("_prop_clashes", []):
        ctx.err("B01", name, f"prop '{pid}' is defined again with a different record (ids are shared by every file)")
    bps = []
    seen_ids = {}
    for name, doc in files.items():
        if doc.get("format") != "realm-dungeon-blueprints":
            ctx.err("B01", name, "format must be realm-dungeon-blueprints")
        for i, bp in enumerate(doc.get("blueprints", [])):
            where = f"{name}:{bp.get('id', i)}"
            if bp.get("id") in seen_ids:
                ctx.err("B01", where, f"id repeats (also in {seen_ids[bp.get('id')]})")
            seen_ids[bp.get("id")] = name
            bps.append(bp)
            if check_schema(ctx, bp, where, kinds["kinds"].keys()):
                check_points(ctx, bp, where)
                check_space(ctx, bp, where)
    check_programmes(ctx, files, bps)
    return ctx, bps, files


def main(argv=None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=os.path.join(os.path.dirname(__file__), "..", ".."))
    ap.add_argument("--theme", default="fantasy")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--report")
    ap.add_argument("--json")
    a = ap.parse_args(argv)
    ctx, bps, files = lint(os.path.abspath(a.root), a.theme, a.extra)
    kinds = ctx.kinds["kinds"]
    counts = {k: sum(1 for b in bps if k in b.get("kinds", [])) for k in kinds}
    shared = sum(1 for b in bps if "*" in b.get("kinds", []))
    lines = [f"blueprints: {len(bps)} ({shared} shared); per kind: " + ", ".join(f"{k} {n}" for k, n in counts.items())]
    by_rule = {}
    for r, w, m in ctx.errors:
        by_rule[r] = by_rule.get(r, 0) + 1
    lines.append("errors: %d %s" % (len(ctx.errors), json.dumps(by_rule, sort_keys=True)))
    for r, w, m in ctx.errors[:200]:
        lines.append(f"  {r} {w}: {m}")
    print("\n".join(lines))
    if a.report:
        with open(a.report, "w", encoding="utf-8") as f:
            f.write("# Blueprint lint\n\n" + "\n".join(lines) + "\n")
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump({"errors": [list(e) for e in ctx.errors], "counts": counts, "shared": shared}, f, indent=1)
    return 1 if ctx.errors else 0


if __name__ == "__main__":
    sys.exit(main())
