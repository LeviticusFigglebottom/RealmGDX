#!/usr/bin/env python3
"""Check, tabulate, simulate and draw the valley enemy timings in data/ai/combat_enemies.json.

AI spec docs/AI_BEHAVIOR_AUDIT_SPEC.md section 5 (PR #31). Game code does not read the file yet.

    python3 tools/ai_combat/enemies.py check
    python3 tools/ai_combat/enemies.py table  --out docs/ai-combat/ENEMIES.md
    python3 tools/ai_combat/enemies.py sim
    python3 tools/ai_combat/enemies.py render --out docs/ai-combat/timelines.png
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "data/ai/combat_enemies.json"
GROUP = ROOT / "data/combat/group_fights.json"
BEHAVIOURS = ROOT / "data/monsters/behaviours.json"
ARCHETYPES = ROOT / "data/monsters/archetypes.json"
VALLEY = ROOT / "game/scenes/valley/valley_combat_encounters.gd"
ROAD = ROOT / "data/surfacing/wild_encounters.json"
TOKENS = {"melee", "ranged", "lunge"}
ENCOUNTERS = {
    "bandit_camp": ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"],
    "wolf_pack": ["wolf_alpha", "wolf_stalker", "wolf_runner"],
}
CODE_KEYS = ("windup_sec", "active_sec", "recover_sec", "hp", "poise", "attack_damage",
             "attack_poise", "reach_m", "move_speed")


@dataclass
class Finding:
    level: str  # error | warning | info
    code: str
    msg: str

    def __str__(self) -> str:
        return f"{self.level.upper():7} {self.code} {self.msg}"


def load(path: Path = DATA) -> dict:
    return json.loads(path.read_text())


def attacks_of(data: dict, enemy: dict) -> list[dict]:
    """An enemy's own attacks; a wolf gets the shared wolf attacks its pack role uses."""
    a = enemy.get("attacks", [])
    if isinstance(a, str):
        shared = data.get("shared_attacks", {}).get(a, [])
        role = data.get("wolf_packs", {}).get(enemy.get("pack", ""), {}).get("roles", {}).get(enemy.get("pack_role", ""))
        if role is not None:
            return [x for x in shared if x["id"] in role.get("attacks", [])]
        return shared
    return a


def all_attacks(data: dict):
    for e in data["enemies"]:
        for a in attacks_of(data, e):
            yield e, a


# ---------------------------------------------------------------- code reader

def _num(expr: str, index: int):
    expr = expr.strip().rstrip(",").strip()
    m = re.fullmatch(r"([-\d.]+)\s+if\s+i\s*==\s*(\d+)\s+else\s+([-\d.]+)", expr)
    if m:
        return float(m.group(1)) if index == int(m.group(2)) else float(m.group(3))
    try:
        return float(expr)
    except ValueError:
        return None


def read_code(path: Path = VALLEY) -> dict:
    """Current per-enemy numbers and encounter homes from valley_combat_encounters.gd."""
    text = path.read_text()
    out: dict[str, dict] = {}
    # Literal spec dictionaries: "id": "x", then key: value lines up to the closing brace.
    for m in re.finditer(r'"id":\s*"(\w+)",\n(.*?)\n\t*\}', text, re.S):
        vals = {}
        for k, v in re.findall(r'"(\w+)":\s*([^\n]+)', m.group(2)):
            if k in CODE_KEYS:
                n = _num(v, 0)
                if n is not None:
                    vals[k] = n
        if "windup_sec" in vals:
            out[m.group(1)] = vals
    # The wolf loop builds one generic dictionary for ids[i].
    ids = re.search(r'var ids: Array\[String\] = \[([^\]]*)\]', text)
    rec = re.search(r'"kind": "wolf",\n(.*?)\n\t*\}', text, re.S)
    if ids and rec:
        for i, wid in enumerate(re.findall(r'"(\w+)"', ids.group(1))):
            vals = {}
            for k, v in re.findall(r'"(\w+)":\s*([^\n]+)', rec.group(1)):
                if k in CODE_KEYS:
                    n = _num(v, i)
                    if n is not None:
                        vals[k] = n
            out[wid] = vals
    # Those met only on the road have their numbers in the encounters' fighter_kits.
    for kid, kit in json.loads(ROAD.read_text())["fighter_kits"].items():
        if isinstance(kit, dict) and kid not in out:
            out[kid] = {k: float(v) for k, v in kit.items() if k in CODE_KEYS}
    homes = {}
    for var in ("bc_c", "wp_c"):
        h = re.search(rf"var {var} := Vector3\(([-\d.]+),.*?,\s*([-\d.]+)\)\n", text)
        if h:
            homes[var] = (float(h.group(1)), float(h.group(2)))
    return {"enemies": out, "homes": homes}


# ---------------------------------------------------------------- check

def check(data: dict, group: dict, behaviours: dict, archetypes: dict, code: dict) -> list[Finding]:
    f: list[Finding] = []
    err = lambda c, m: f.append(Finding("error", c, m))
    warn = lambda c, m: f.append(Finding("warning", c, m))
    info = lambda c, m: f.append(Finding("info", c, m))

    # E01 headers
    if data.get("schema") != "realm-ai/1" or data.get("id") != "combat_enemies":
        err("E01", "header must be schema realm-ai/1, id combat_enemies")

    floor = data["telegraph"]["windup_floor_s"]
    shared_ids = {a["id"] for a in data.get("shared_attacks", {}).get("wolf", [])}

    # E02 telegraph floor, E03 shape
    for e, a in all_attacks(data):
        tag = f"{e['id']}.{a['id']}"
        if a["windup_s"] < floor:
            err("E02", f"{tag} windup {a['windup_s']} s is under the {floor} s floor")
        for k in ("windup_s", "active_s", "recover_s"):
            if not (isinstance(a.get(k), (int, float)) and a[k] > 0):
                err("E03", f"{tag} {k} must be a positive number")
        if a.get("token") not in TOKENS:
            err("E03", f"{tag} token must be one of {sorted(TOKENS)}")
    for e in data["enemies"]:
        ids = {a["id"] for a in attacks_of(data, e)}
        if not ids:
            err("E03", f"{e['id']} has no attacks")
        for p in e.get("pattern", []):
            if p not in ids:
                err("E03", f"{e['id']} pattern names unknown attack {p}")
        for a in attacks_of(data, e):
            if a.get("only_after") and a["only_after"] not in ids:
                err("E03", f"{e['id']}.{a['id']} only_after names unknown attack {a['only_after']}")
        feint = e.get("feint")
        if feint:
            real = next((a for a in attacks_of(data, e) if a["id"] == feint.get("real_attack")), None)
            if real is None:
                err("E03", f"{e['id']} feint names an unknown real_attack")
            elif feint["windup_s"] < floor:
                err("E02", f"{e['id']} feint windup {feint['windup_s']} s is under the floor")
        if e.get("kind") == "wolf":
            pack = data["wolf_packs"].get(e.get("pack", ""))
            if pack is None or e.get("pack_role") not in pack["roles"]:
                err("E03", f"{e['id']} names an unknown pack or role")
            else:
                for a in pack["roles"][e["pack_role"]]["attacks"]:
                    if a not in shared_ids:
                        err("E03", f"{e['id']} role attack {a} is not in shared_attacks.wolf")

    # E04 tokens: a harder fight sends as many as an easier one or more, and the ring has a depth
    t = data["tokens"]
    n = [t["melee_by_difficulty"].get(k, 0) for k in ("story", "easy", "normal", "hard", "brutal")]
    if n[0] < 1 or n != sorted(n):
        err("E04", f"melee tokens {n} must begin at 1 or more and not fall as the fight gets harder")
    if t["ranged"] < 1:
        err("E04", "ranged tokens must be 1 or more")
    if not 0 < t["ring_wait_radius_m"][0] < t["ring_wait_radius_m"][1]:
        err("E04", "the waiting ring must have a depth")
    roles = {r["id"] for r in group["roles"]}

    # E05 packs against behaviours.json
    hp = behaviours["behaviours"]["hunt_pack"]["params"]
    for pid, pack in data["wolf_packs"].items():
        if pack["flank_angle_deg"] != hp["flank_angle_deg"]:
            err("E05", f"{pid} flank angle differs from behaviours.json hunt_pack")
        if pack["break_off_wounded_count"] != hp["give_up_wounded"]:
            err("E05", f"{pid} break-off count differs from hunt_pack give_up_wounded")
        for rid, r in pack["roles"].items():
            if r["group_role"] not in roles:
                err("E05", f"{pid}.{rid} group_role {r['group_role']} is not a group_fights.json role")

    # E06 code: enemies and homes
    cur = code["enemies"]
    for e in data["enemies"]:
        if e["id"] not in cur:
            info("E06", f"{e['id']} has no spec dictionary in valley_combat_encounters.gd (port done?)")
    for kind, lv in data["leash"].items():
        if not isinstance(lv, dict) or "home_var" not in lv:
            continue
        got = code["homes"].get(lv["home_var"])
        if got is None:
            warn("E06", f"{kind} home {lv['home_var']} not found in valley_combat_encounters.gd")
        elif tuple(lv["home_xz"]) != got:
            err("E06", f"{kind} home {lv['home_xz']} differs from code {lv['home_var']} {list(got)}")

    # E07 archetype floor list
    arch = archetypes["archetypes"]
    under = {(k, a["id"]): a["windup_s"] for k, v in arch.items() for a in v.get("attacks", [])
             if isinstance(a.get("windup_s"), (int, float)) and a["windup_s"] < floor}
    listed = {(r["archetype"], r["attack"]): r for r in data["archetype_floor"]["raise"]}
    for key in sorted(set(under) - set(listed)):
        err("E07", f"archetypes.json {key[0]}.{key[1]} windup {under[key]} s is under the floor and not listed")
    for key, r in sorted(listed.items()):
        if r["proposed_s"] < floor:
            err("E07", f"{key[0]}.{key[1]} proposed {r['proposed_s']} s is under the floor")
        if key[0] not in arch or key[1] not in {a["id"] for a in arch[key[0]].get("attacks", [])}:
            err("E07", f"{key[0]}.{key[1]} is not an archetypes.json attack")
        elif key not in under:
            info("E07", f"{key[0]}.{key[1]} already meets the floor in archetypes.json (raised?)")
    if under:
        info("E07", f"{len(under)} archetypes.json attacks are under {floor} s; the lead raises them (list in archetype_floor)")

    if any(x.level == "error" for x in f):
        return f  # the findings below assume well-formed data

    # E08 findings: what the port changes
    for e in data["enemies"]:
        c = cur.get(e["id"])
        if not c:
            continue
        first = next(a for a in attacks_of(data, e) if a["id"] == e["pattern"][0])
        d = [f"{k[:-4]} {c[k]:g} -> {first[k[:-4] + '_s']:g}" for k in ("windup_sec", "active_sec", "recover_sec")
             if abs(c[k] - first[k[:-4] + "_s"]) > 1e-9]
        if d:
            info("E08", f"{e['id']} {first['id']}: {', '.join(d)} (code -> spec)")
    pack = data["wolf_packs"]["deepwood"]
    lunge = next(a for a in data["shared_attacks"]["wolf"] if a["id"] == "lunge")
    wolf_reach = {c.get("reach_m") for k, c in cur.items() if k.startswith("wolf_")}
    if wolf_reach and wolf_reach != {lunge["fixed_path_m"]}:
        info("E08", f"wolf reach in code {sorted(wolf_reach)} m; spec lunge travels a fixed {lunge['fixed_path_m']} m")
    ph = arch.get("pack_hunter", {}).get("stats", {}).get("speed_mps")
    if ph is not None and ph != pack["chase_speed_mps"]:
        info("E08", f"wolf chase {pack['chase_speed_mps']} m/s vs pack_hunter speed_mps {ph} (spec: verify in live play)")

    # E09 simulation finding
    for name, ids in ENCOUNTERS.items():
        rates = {d: sim(data, ids, d)["per_10s"] for d in t["melee_by_difficulty"]}
        free = sim(data, ids, "normal", lock=False)["per_10s"]
        info("E09", f"{name}: {', '.join(f'{d} {r:.1f}' for d, r in rates.items())} attacks per 10 s with the "
                    f"windup lock; {free:.1f} at normal without it")
    return f


# ---------------------------------------------------------------- simulation

@dataclass
class _Actor:
    eid: str
    attacks: dict
    pattern: list
    token_of: dict
    step: int = 0
    busy_until: float = 0.0  # end of recover
    holds: str | None = None
    hold_until: float = 0.0
    waited_since: float = 0.0
    log: list = field(default_factory=list)


def sim(data: dict, ids: list[str], difficulty: str, seconds: float = 60.0, lock: bool = True) -> dict:
    """Deterministic model of spec 5.6 against one target that never dodges or blocks.

    Every enemy wants to attack all the time and cycles its pattern. A token is held from windup
    start to recover end. With the lock, only one enemy is in windup or active at once and the next
    enemy waits gap_between_enemies_s after the last active ends. combo_second may start the moment
    its own light_slash active ends (inferred: it cancels the recover). Ties go to the enemy that
    has waited longest, then list order.
    """
    t = data["tokens"]
    limits = {"melee": t["melee_by_difficulty"][difficulty], "ranged": t["ranged"],
              "lunge": t["lunge_tokens_per_pack"]}
    by_id = {e["id"]: e for e in data["enemies"]}
    actors = []
    for i in ids:
        e = by_id[i]
        atk = {a["id"]: a for a in attacks_of(data, e)}
        actors.append(_Actor(i, atk, list(e["pattern"]), {k: v["token"] for k, v in atk.items()}))
    now, dt = 0.0, 0.01
    lock_until = 0.0      # end of the current windup+active
    last_active_end = -9.0
    last_owner = None
    starts = []
    while now < seconds - 1e-9:
        ready = []
        held = {k: sum(1 for a in actors if a.holds == k and a.hold_until > now + 1e-9) for k in limits}
        for a in actors:
            if a.hold_until <= now + 1e-9:
                a.holds = None
            atk_id = a.pattern[a.step % len(a.pattern)]
            atk = a.attacks[atk_id]
            chained = atk.get("only_after") and a.log and a.log[-1][1] == atk["only_after"] \
                and abs(a.log[-1][3] - now) < dt / 2
            if a.busy_until > now + 1e-9 and not chained:
                continue
            if lock:
                if lock_until > now + 1e-9:
                    continue
                if last_owner != a.eid and now < last_active_end + t["gap_between_enemies_s"] - 1e-9:
                    continue
            tok = atk["token"]
            if not chained and a.holds != tok and held[tok] >= limits[tok]:
                continue
            ready.append((a.waited_since, ids.index(a.eid), a, atk, tok, chained))
        if ready:
            ready.sort(key=lambda r: (r[0], r[1]))
            for _, _, a, atk, tok, chained in (ready[:1] if lock else ready):
                if not chained and a.holds != tok and held[tok] >= limits[tok]:
                    continue
                held[tok] += 0 if (chained or a.holds == tok) else 1
                w, ac, rc = atk["windup_s"], atk["active_s"], atk["recover_s"]
                active_end = now + w + ac
                a.log.append((now, atk["id"], a.eid, active_end))
                starts.append(now)
                a.step += 1
                a.busy_until = active_end + rc
                a.holds, a.hold_until = tok, active_end + rc
                a.waited_since = a.busy_until
                if lock:
                    lock_until = active_end
                    last_active_end, last_owner = active_end, a.eid
        now = round(now + dt, 6)
    starts.sort()
    gaps = [b - a for a, b in zip(starts, starts[1:])]
    return {
        "attacks": len(starts),
        "per_10s": len(starts) * 10.0 / seconds,
        "min_gap_s": min(gaps) if gaps else None,
        "by_enemy": {a.eid: len(a.log) for a in actors},
        "windows": sorted((st, end, eid, aid) for a in actors for st, aid, eid, end in a.log),
    }


# ---------------------------------------------------------------- outputs

def table_md(data: dict, findings: list[Finding], code: dict) -> str:
    cur = code["enemies"]
    L = ["# Valley enemy timings", "",
         "Generated by `tools/ai_combat/enemies.py table` from `data/ai/combat_enemies.json` (AI spec section 5).",
         "Do not edit by hand.", "",
         f"Every windup is at least {data['telegraph']['windup_floor_s']} s. Times in seconds.", "",
         "## Attacks", "",
         "| Enemy | Attack | Windup | Active | Recover | Token | Today in code (w / a / r) |",
         "|---|---|---|---|---|---|---|"]
    for e in data["enemies"]:
        c = cur.get(e["id"])
        today = f"{c['windup_sec']:g} / {c['active_sec']:g} / {c['recover_sec']:g}" if c else "-"
        for j, a in enumerate(attacks_of(data, e)):
            L.append(f"| {e['name'] if j == 0 else ''} | {a['id']} | {a['windup_s']:g} | {a['active_s']:g} | "
                     f"{a['recover_s']:g} | {a['token']} | {today if a['id'] == e['pattern'][0] else ''} |")
        if e.get("feint"):
            L.append(f"| | feint, then {e['feint']['real_attack']} | {e['feint']['windup_s']:g} | - | - | - | |")
    L += ["", "Today's code uses one windup, active and recover per enemy for every swing.", "",
          "## Attack rate against one player", "",
          "From `enemies.py sim`: every enemy attacks as often as the rules allow, the player never dodges or blocks.", "",
          "| Encounter | story | easy | normal | hard | brutal | normal without the lock |",
          "|---|---|---|---|---|---|---|"]
    for name, ids in ENCOUNTERS.items():
        row = [f"{sim(data, ids, d)['per_10s']:.1f}" for d in data["tokens"]["melee_by_difficulty"]]
        free = sim(data, ids, "normal", lock=False)["per_10s"]
        L.append(f"| {name} | " + " | ".join(row) + f" | {free:.1f} |")
    L += ["", "Attacks per 10 s. With the windup lock only one enemy swings at a time, so the token count",
          "decides how many enemies close in, not how often the player is attacked: above one melee token the",
          "rate is set by windup + active + the 0.35 s gap. If harder difficulties should press harder, that has",
          "to come from another knob (the gap, damage, or how eagerly a token holder swings). Lead's call.", "",
          "The sim shares the wolves' lunge token evenly; the spec's \"runner makes most lunges\" is a weight",
          "for `wolf_pack_brain.gd`. combo_second is modelled as cancelling light_slash's recover (inferred).", "",
          "## Archetype windups to raise", "",
          "| Archetype | Attack | Today | Proposed |", "|---|---|---|---|"]
    arch = load(ARCHETYPES)["archetypes"]
    for r in data["archetype_floor"]["raise"]:
        today = next((a["windup_s"] for a in arch.get(r["archetype"], {}).get("attacks", []) if a["id"] == r["attack"]), "-")
        L.append(f"| {r['archetype']} | {r['attack']} | {today} | {r['proposed_s']:g} |")
    L += ["", "## Check findings", ""] + [f"- {x}" for x in findings] + [""]
    return "\n".join(L)


def render(data: dict, code: dict, out: Path) -> None:
    from PIL import Image, ImageDraw
    rows = [(e, a) for e, a in all_attacks(data)]
    scale, left, top, rh = 260, 260, 40, 22
    W = left + int(2.4 * scale) + 30
    H = top + rh * len(rows) + 40
    img = Image.new("RGB", (W, H), "white")
    d = ImageDraw.Draw(img)
    floor = data["telegraph"]["windup_floor_s"]
    for s in range(0, 25, 2):
        x = left + s / 10 * scale
        d.line([(x, top - 6), (x, H - 30)], fill=(225, 225, 225))
        d.text((x - 6, H - 26), f"{s / 10:.1f}", fill="black")
    fx = left + floor * scale
    d.line([(fx, top - 10), (fx, H - 30)], fill=(200, 0, 0), width=2)
    d.text((fx + 4, 8), f"floor {floor} s", fill=(200, 0, 0))
    d.text((8, 8), "windup (amber), active (red), recover (grey); black tick = today's windup", fill="black")
    last = None
    for i, (e, a) in enumerate(rows):
        y = top + i * rh
        label = (e["name"] if e["id"] != last else "") + f"  {a['id']}"
        last = e["id"]
        d.text((8, y + 4), label[:40], fill="black")
        x0 = left
        for k, col in (("windup_s", (240, 170, 40)), ("active_s", (210, 40, 40)), ("recover_s", (160, 160, 160))):
            x1 = x0 + a[k] * scale
            d.rectangle([x0, y + 3, x1, y + rh - 4], fill=col)
            x0 = x1
        c = code["enemies"].get(e["id"])
        if c and a["id"] == e["pattern"][0]:
            tx = left + c["windup_sec"] * scale
            d.line([(tx, y), (tx, y + rh - 1)], fill="black", width=2)
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)


def main(argv=None) -> int:
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    s = sub.add_parser("table"); s.add_argument("--out", type=Path)
    sub.add_parser("sim")
    r = sub.add_parser("render"); r.add_argument("--out", type=Path, required=True)
    args = p.parse_args(argv)
    data, code = load(), read_code()
    findings = check(data, load(GROUP), load(BEHAVIOURS), load(ARCHETYPES), code)
    if args.cmd == "check":
        for x in findings:
            print(x)
        n = {k: sum(1 for x in findings if x.level == k) for k in ("error", "warning", "info")}
        print(f"{n['error']} errors, {n['warning']} warnings, {n['info']} info")
        return 1 if n["error"] else 0
    if args.cmd == "table":
        md = table_md(data, findings, code)
        if args.out:
            args.out.write_text(md)
        else:
            print(md)
    elif args.cmd == "sim":
        for name, ids in ENCOUNTERS.items():
            for dname in data["tokens"]["melee_by_difficulty"]:
                r = sim(data, ids, dname)
                print(f"{name:12} {dname:7} {r['per_10s']:5.1f} per 10 s, min gap {r['min_gap_s']:.2f} s, {r['by_enemy']}")
            r = sim(data, ids, "normal", lock=False)
            print(f"{name:12} no lock {r['per_10s']:5.1f} per 10 s, {r['by_enemy']}")
    elif args.cmd == "render":
        render(data, code, args.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
