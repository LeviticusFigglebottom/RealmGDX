"""Is every seat of a realm (lands/seats.json) one that can be laid, lived in and told from the others?
    python3 -I -B tools/town_life/seats_lint.py
S01 a people without a seat, or a seat of nobody; S02 a body or a thing nobody raises; S03 two things on one ground; S04 outside its wall or in it;
S05 in its own street's way, or no way from the gate; S06 nobody rules, advises, guards, prays or keeps stores; S07 the ring does not close, runs the
wrong way round, has no gate or a front edge too short for one; S08 two seats alike: the same hall, the same line of wall, the same name or sight;
S09 no arms at the gate or the hall, or arms in the way; S10 words missing."""
import json
import sys
from math import hypot
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SEATS = ROOT / "data/themes/fantasy/lands/seats.json"
SERVES = ("rule", "council", "guard", "holy", "store")
WALL_HALF = 1.6
GATE_M = 7.4
LANDS = {"high", "flat", "low", "water", "slope", "wood"}


def rules() -> dict:
    return json.loads((ROOT / "data/world/settlement_rules.json").read_text(encoding="utf-8"))


def form(seat: dict, r: dict, people: str, t: str) -> str:
    return seat.get("forms", {}).get(t) or r["town_cultures"].get(people, {}).get("swap", {}).get(t, t)


def half(r: dict, body: str):
    return r["bodies"].get(body) or r["footprints"].get(body) or r["square_bodies"].get(body)


def box(x, y, h, turn, grow=0.0):
    a, b = (h[0], h[1]) if turn % 2 == 0 else (h[1], h[0])
    return (x - a - grow, y - b - grow, x + a + grow, y + b + grow)


def cross(a, b) -> bool:
    return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]


def edges(ring):
    return [(ring[i], ring[(i + 1) % len(ring)]) for i in range(len(ring))]


def seg_dist(p, a, b) -> float:
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return hypot(p[0] - a[0] - dx * t, p[1] - a[1] - dy * t)


def box_seg(bx, a, b) -> float:
    n = max(2, int(hypot(b[0] - a[0], b[1] - a[1]) * 4))
    out = 1e9
    for i in range(n + 1):
        x, y = a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n
        out = min(out, hypot(max(bx[0] - x, x - bx[2], 0.0), max(bx[1] - y, y - bx[3], 0.0)))
    return out


def inside(p, ring) -> bool:
    odd = False
    for a, b in edges(ring):
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]:
            odd = not odd
    return odd


def validate(d: dict, r: dict) -> list[str]:
    out: list[str] = []
    seats = d["seats"]
    peoples = {p for p in r["town_cultures"] if p not in ("doc", "default")}
    out += [f"S01 {p}: no seat" for p in sorted(peoples - set(seats))] + [f"S01 {p}: no such people" for p in sorted(set(seats) - peoples)]
    out += [f"S01 {p}: no small seat" for p in sorted(peoples - set(d["small"]))]
    out += _all(seats, r, 4) + ["small: " + f if not f.startswith("S") else f[:4] + "small " + f[4:] for f in _all({p: {**seats.get(p, {}), "inner": {}, "tower": "", **s} for p, s in d["small"].items()}, r, 2)]
    return out


def _all(seats: dict, r: dict, arms: int) -> list[str]:
    out: list[str] = []
    halls, rings, said = {}, {}, {}
    for p, s in seats.items():
        lh = s["half"]
        boxes = []
        for t, x, y, turn in s["items"]:
            f = form(s, r, p, t)
            h = half(r, f)
            if h is None:
                out.append(f"S02 {p}: {t} is raised as {f}, which has no ground of its own")
                continue
            boxes.append((f"{t} at {x:g},{y:g}", box(x, y, h, turn)))
        for i, (na, a) in enumerate(boxes):
            out += [f"S03 {p}: {na} and {nb} stand on one ground" for nb, b in boxes[i + 1:] if cross((a[0] - 0.4, a[1] - 0.4, a[2] + 0.4, a[3] + 0.4), (b[0] - 0.4, b[1] - 0.4, b[2] + 0.4, b[3] + 0.4))]
        walls = [(ring["ring"], ring.get("gates", []), ring.get("open", [])) for ring in (s, s.get("inner", {})) if ring.get("ring")]
        hw = s["way_half_m"]
        street = (-hw, s["way"], hw, lh[1])
        for n, bx in boxes:
            if min(bx[0] + lh[0], bx[1] + lh[1], lh[0] - bx[2], lh[1] - bx[3]) < 0:
                out.append(f"S04 {p}: {n} leaves its ground")
            for ring, _, gone in walls:
                for i, (a, b) in enumerate(edges(ring)):
                    if i not in gone and box_seg(bx, a, b) < WALL_HALF + 0.3:
                        out.append(f"S04 {p}: {n} stands in the wall {a} to {b}")
            if cross(bx, street):
                out.append(f"S05 {p}: {n} stands in the street")
        for t, x, y, *turn in s["props"]:
            h = half(r, t) or [0.6, 0.6]
            bx = box(x, y, h, turn[0] if turn else 0)
            out += [f"S03 {p}: {t} at {x:g},{y:g} stands in {n}" for n, b in boxes if cross(bx, b)]
            if cross(bx, street) and t not in ("market_fountain", "garden"):
                out.append(f"S05 {p}: {t} at {x:g},{y:g} stands in the street")
        for ring, gates, gone in walls:
            area = sum(a[0] * b[1] - b[0] * a[1] for a, b in edges(ring))
            if area >= 0:
                out.append(f"S07 {p}: its wall is told the wrong way round")
            if not gates or any(g >= len(ring) or g in gone for g in gates):
                out.append(f"S07 {p}: a wall without a way through")
            else:
                out += [f"S07 {p}: no room for a gate between {a} and {b}" for a, b in (edges(ring)[g] for g in gates) if hypot(b[0] - a[0], b[1] - a[1]) < GATE_M + 2.0]
            if any(abs(x) > lh[0] or abs(y) > lh[1] for x, y in ring):
                out.append(f"S07 {p}: its wall leaves its ground")
        if walls and 0 not in walls[0][1]:
            out.append(f"S05 {p}: its street comes to a wall without a gate")
        if walls:
            out += [f"S04 {p}: {n} stands outside the wall" for n, b in boxes if not inside(((b[0] + b[2]) / 2, (b[1] + b[3]) / 2), walls[0][0]) and not n.startswith("toll_house")]
        have = [i[0] for i in s["items"]]
        out += [f"S06 {p}: nobody to {k}" for k in SERVES if s.get("serves", {}).get(k) not in have]
        rule = s.get("serves", {}).get("rule")
        for key, seen, what in ((form(s, r, p, rule) if rule else "", halls, "hall"), (json.dumps([s["ring"], s.get("open")]), rings, "line of wall")):
            if key in seen:
                out.append(f"S08 {p}: the same {what} as {seen[key]}")
            seen[key] = p
        for key in (s.get("name", ""), s.get("sight", {}).get("what", ""), s.get("idea", "")):
            if key in said:
                out.append(f"S08 {p}: says of itself what {said[key]} says: {key}")
            said[key] = p
        if len(s.get("arms", [])) < arms:
            out.append(f"S09 {p}: arms at the gate and at the hall are wanted")
        for x, y, _ in s.get("arms", []):
            if -hw < x < hw and s["way"] < y or any(cross((x - 0.3, y - 0.3, x + 0.3, y + 0.3), b) for _, b in boxes):
                out.append(f"S09 {p}: arms at {x:g},{y:g} stand in the way")
        if not all(s.get(k) for k in ("name", "in", "idea", "approach")) or not s.get("sight", {}).get("h_m") or not set(s.get("land", [])) or not set(s["land"]) <= LANDS:
            out.append(f"S10 {p}: words missing")
    return out


if __name__ == "__main__":
    found = validate(json.loads(SEATS.read_text(encoding="utf-8")), rules())
    print("\n".join(found) or "seats_lint: ten seats, great and small, none of them another's")
    sys.exit(int(bool(found)))
