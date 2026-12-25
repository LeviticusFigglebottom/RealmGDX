#!/usr/bin/env python3
"""Reference evaluator for schema.json -> rules[] (CONFIG_SCHEMA §7), the Python twin of chronicle/src/rules.cpp.

Exact rational arithmetic (fractions.Fraction); the C++ evaluator uses Q47.16, so the two can only disagree on a
value that sits exactly on a threshold after rounding. tests/rules.sh compares them on every preset, every
example record and a seeded random knob sweep:

    python3 chronicle/tools/rules_ref.py --sweep N --seed S --cli build/linux/chronicle_cli
"""
import json, math, os, random, subprocess, sys
from fractions import Fraction as Fr

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
CFG = os.path.join(ROOT, "data", "config")
SCHEMA = json.load(open(os.path.join(CFG, "schema.json"), encoding="utf-8"))
KTYPE = {k["key"]: k["type"] for k in SCHEMA["knobs"]}
KVALS = {k["key"]: k.get("values") for k in SCHEMA["knobs"]}
KDEF = {k["key"]: k.get("default") for k in SCHEMA["knobs"]}
BDIR = os.path.join(ROOT, "data", "biomes")


def num(x):
    if isinstance(x, bool):
        return Fr(int(x))
    if isinstance(x, (int, float)):
        return Fr(str(x))
    return None


def load_biomes():
    idx = json.load(open(os.path.join(BDIR, "_index.json"), encoding="utf-8"))["biomes"]
    out = []
    for e in idx:
        b = json.load(open(os.path.join(BDIR, e["id"] + ".json"), encoding="utf-8"))
        pl = b.get("placement", {})
        ov = pl.get("overlay")
        out.append(dict(id=e["id"], overlay=bool(e.get("overlay")) or isinstance(ov, dict), surface=e.get("layer") == "surface",
                        hab=num(b.get("habitability", 0)), weight=num(b.get("default_weight", 1)),
                        t=[num(v) for v in pl.get("temperature_c", [0, 0])], r=[num(v) for v in pl.get("rainfall", [0, 0])],
                        hosts=ov.get("hosts", []) if isinstance(ov, dict) else []))
    return sorted(out, key=lambda b: b["id"])


BIOMES = load_biomes()


def resolve(path, sets):
    vals = dict(KDEF)
    chain, p = [], path
    while p:
        d = json.load(open(p, encoding="utf-8"))
        chain.append(d)
        if d.get("inherits"):
            p = os.path.join(os.path.dirname(p), d["inherits"] + ".json")
        elif d.get("preset"):
            p = os.path.join(os.path.dirname(p), "..", "presets", d["preset"] + ".json")
        else:
            p = None
    for d in reversed(chain):
        vals.update(d.get("overrides", {}))
    for k, v in sets:
        try:
            vals[k] = json.loads(v)
        except Exception:
            vals[k] = v
    return vals


class Eval:
    def __init__(self, vals):
        self.v, self.cache = vals, {}

    def is_key(self, s):
        if not s:
            return False
        if s[0] == "$" or s in KTYPE:
            return True
        b, _, end = s.rpartition(".")
        return end in ("min", "max") and KTYPE.get(b) == "int_range"

    def lookup(self, key):
        if key[0] == "$":
            return self.derived(key)
        if key not in KTYPE:
            b, _, end = key.rpartition(".")
            r = self.v.get(b)
            if isinstance(r, list) and len(r) == 2:
                return num(r[0] if end == "min" else r[1])
            return num(r) if r is not None else Fr(0)
        r = self.v.get(key)
        if isinstance(r, bool) or isinstance(r, str) or isinstance(r, list):
            return r
        return num(r) if r is not None else None

    def number(self, key):
        r = self.v.get(key)
        if isinstance(r, bool):
            return Fr(int(r))
        if isinstance(r, (int, float)):
            return num(r)
        if isinstance(r, str) and KVALS.get(key):
            return num(KVALS[key].get(r, 0)) or Fr(0)
        return Fr(0)

    def enabled(self, bid):
        e = self.v.get("biomes.enabled", "all")
        return e == "all" or not isinstance(e, list) or bid in e

    def weight(self, bid):
        w = self.v.get("biomes.weights") or {}
        return num(w[bid]) if bid in w else Fr(1)

    def derived(self, key):
        if key in self.cache:
            return self.cache[key]
        v = Fr(0)
        if key == "$world.edge_km":
            v = self.number("world.size_km") if self.v.get("world.size") == "custom" else self.number("world.size")
        elif key == "$world.area_km2":
            e = self.derived("$world.edge_km")
            v = e * e * self.number("world.aspect")
        elif key == "$settlements.expected":
            v = self.derived("$world.area_km2") * Fr(5, 2) * self.number("settlement.density") * (1 - self.number("world.wilderness_share") + Fr(35, 100))
        elif key == "$biomes.enabled_surface_count":
            v = Fr(sum(1 for b in BIOMES if self.enabled(b["id"]) and b["surface"] and not b["overlay"]))
        elif key == "$biomes.max_habitability":
            v = max([b["hab"] for b in BIOMES if self.enabled(b["id"])] + [Fr(0)])
        elif key == "$biomes.weight_sum":
            v = sum((b["weight"] * self.weight(b["id"]) for b in BIOMES if self.enabled(b["id"]) and not b["overlay"]), Fr(0))
        elif key == "$biomes.overlays_without_host":
            base = any(self.enabled(b["id"]) and not b["overlay"] for b in BIOMES)
            n = 0
            for b in BIOMES:
                if not (self.enabled(b["id"]) and b["overlay"]):
                    continue
                host = any((h == "*" and base) or any(x["id"] == h and self.enabled(h) and not x["overlay"] for x in BIOMES) for h in b["hosts"])
                n += 0 if host else 1
            v = Fr(n)
        elif key == "$biomes.area_cap":
            ps = self.number("biomes.patch_scale_km")
            den = ps * ps * Fr(3, 2)
            v = Fr(math.floor(self.derived("$world.area_km2") / den)) if den > 0 else Fr(0)
        elif key == "$biomes.climate_coverage":
            sp, tm = self.number("world.climate_spread"), self.number("world.climate")
            rc = Fr(1, 2) * self.number("world.rainfall")
            t0, t1 = tm - 12 * sp, tm + 12 * sp
            r0, r1 = max(Fr(0), rc - Fr(3, 10) * sp), rc + Fr(3, 10) * sp
            inside = 0
            for i in range(32):
                for j in range(32):
                    t = t0 + (t1 - t0) * (2 * i + 1) / 64
                    r = r0 + (r1 - r0) * (2 * j + 1) / 64
                    if any(self.enabled(b["id"]) and b["surface"] and not b["overlay"] and b["t"][0] <= t <= b["t"][1] and b["r"][0] <= r <= b["r"][1] for b in BIOMES):
                        inside += 1
            v = Fr(inside, 1024)
        self.cache[key] = v
        return v

    def leaf(self, c):
        a = self.lookup(c["k"])
        vv = c["v"]
        b = self.lookup(vv) if isinstance(vv, str) and self.is_key(vv) else (num(vv) if isinstance(vv, (int, float)) and not isinstance(vv, bool) else vv)
        op = c["op"]
        if op == "in":
            return isinstance(b, list) and a in b
        if op == "contains":
            return isinstance(a, list) and b in a
        if isinstance(a, Fr) and isinstance(b, Fr):
            return {"==": a == b, "!=": a != b, "<": a < b, "<=": a <= b, ">": a > b, ">=": a >= b}[op]
        if op == "==":
            return type(a) == type(b) and a == b
        if op == "!=":
            return not (type(a) == type(b) and a == b)
        return False

    def cond(self, c):
        if "all" in c:
            return all(self.cond(x) for x in c["all"])
        if "any" in c:
            return any(self.cond(x) for x in c["any"])
        if "not" in c:
            return not self.cond(c["not"])
        return self.leaf(c)


def hits_for(path, sets):
    ev = Eval(resolve(path, sets))
    return [f"{r['id']}:{r['severity']}" for r in SCHEMA["rules"] if ev.cond(r["when"])]


def cli_hits(cli, path, sets):
    args = [cli, "--config", path, "--schema", os.path.join(CFG, "schema.json"), "--rules"]
    for k, v in sets:
        args += ["--set", f"{k}={v}"]
    out = subprocess.run(args, capture_output=True, text=True).stdout
    return [l.split()[1] + ":" + l.split()[2].strip("[]") for l in out.splitlines() if l.startswith("rule ")]


SWEEP = {
    "world.size": ['"tiny"', '"small"', '"medium"', '"large"', '"huge"', '"custom"'],
    "world.size_km": ["2.0", "6.5", "9.0", "12.65", "24.0"],
    "world.aspect": ['"square"', '"wide"', '"tall"'],
    "settlement.density": ["0.2", "0.35", "0.4", "1.0", "2.5"],
    "world.wilderness_share": ["0.0", "0.35", "0.9"],
    "perf.max_settlements": ["40", "400", "2000"],
    "politics.realm_count": ["[0,0]", "[1,1]", "[3,2]", "[2,5]"],
    "politics.minor_realms": ["[0,0]", "[2,1]", "[1,3]"],
    "politics.colony_founding": ["0.0", "0.3", "2.0"],
    "politics.max_realm_share": ["0.5", "0.95"],
    "politics.admin_capacity_mult": ["0.6", "1.5", "2.0"],
    "magic.fire_spread_in_towns": ["true", "false"],
    "sim.fire_response": ['"none"', '"basic"', '"organised"'],
    "sim.town_fire_rate": ["0.5", "1.0", "2.0"],
    "monsters.pressure": ['"none"', '"low"', '"high"', '"very_high"'],
    "quests.director_strength": ['"off"', '"gentle"', '"normal"'],
    "magic.prevalence": ['"none"', '"rare"', '"common"'],
    "systems.magic": ["true", "false"],
    "systems.monsters": ["true", "false"],
    "sim.dynamism": ['"calm"', '"low"', '"normal"', '"high"'],
    "sim.injector_rate": ["0.1", "1.0"],
    "sim.stagnation_guard": ["true", "false"],
    "quests.clock_speed": ["1.0", "2.5"],
    "time.travel_compression": ["30", "90"],
    "time.day_length_min": ["10", "30"],
    "player.needs": ['"off"', '"full"'],
    "history.epoch_years": ["0", "100"],
    "content.ruin_frequency": ["0.0", "1.0"],
    "content.gore": ['"off"', '"low"'],
    "content.dark_places": ["0.0", "1.0"],
    "combat.permadeath": ["true", "false"],
    "combat.difficulty": ['"normal"', '"brutal"'],
    "biomes.dynamic_overlays": ["true", "false"],
    "sim.injector_set": ['["plague","drought"]', '["blight_spread","plague"]'],
    "combat.style": ['"simple"', '"directional"'],
    "combat.directional_assist": ["0.5", "0.8"],
    "world.climate": ['"frozen"', '"temperate"', '"hot"'],
    "world.climate_spread": ["0.0", "1.0", "2.4"],
    "world.rainfall": ["0.2", "1.0", "2.5"],
    "biomes.target_count": ["0", "12", "40"],
    "biomes.patch_scale_km": ["0.5", "1.0", "3.0"],
    "biomes.enabled": ['"all"', '["temperate_meadow","mixed_forest"]', '["blighted_land","glacier"]',
                       '["temperate_meadow","mixed_forest","pine_upland","lakeland","blighted_land"]'],
    "biomes.weights": ["{}", '{"temperate_meadow":0.0,"mixed_forest":0.0}'],
}


def main():
    cli = sys.argv[sys.argv.index("--cli") + 1] if "--cli" in sys.argv else None
    n = int(sys.argv[sys.argv.index("--sweep") + 1]) if "--sweep" in sys.argv else 0
    seed = int(sys.argv[sys.argv.index("--seed") + 1]) if "--seed" in sys.argv else 1
    cases = []
    for d in ("presets", "examples"):
        for f in sorted(os.listdir(os.path.join(CFG, d))):
            cases.append((os.path.join(CFG, d, f), []))
    rnd = random.Random(seed)
    base = os.path.join(CFG, "presets", "old_empire.json")
    # Targeted cases: every multi-condition rule fires at least once (and its near-miss does not).
    for sets in ([("politics.realm_count", "[1,1]"), ("politics.max_realm_share", "0.95"), ("politics.admin_capacity_mult", "1.5")],
                 [("politics.realm_count", "[1,1]"), ("politics.max_realm_share", "0.95"), ("politics.admin_capacity_mult", "1.49")],
                 [("settlement.density", "0.35"), ("monsters.pressure", '"high"'), ("quests.director_strength", '"gentle"')],
                 [("politics.realm_count", "[0,0]"), ("politics.minor_realms", "[0,0]"), ("politics.colony_founding", "0.0")],
                 [("politics.realm_count", "[0,0]"), ("politics.minor_realms", "[0,0]"), ("politics.colony_founding", "0.1")],
                 [("biomes.enabled", '["blighted_land"]')],
                 [("biomes.dynamic_overlays", "true"), ("sim.injector_set", '["blight_spread"]'), ("magic.prevalence", '"rare"')]):
        cases.append((base, sets))
    keys = sorted(SWEEP)
    for _ in range(n):
        picked = rnd.sample(keys, rnd.randint(3, 12))
        cases.append((base, [(k, rnd.choice(SWEEP[k])) for k in sorted(picked)]))
    bad, fired = 0, {}
    for path, sets in cases:
        ref = hits_for(path, sets)
        for h in ref:
            fired[h.split(":")[0]] = fired.get(h.split(":")[0], 0) + 1
        if cli:
            got = cli_hits(cli, path, sets)
            if got != ref:
                bad += 1
                print(f"MISMATCH {os.path.basename(path)} {sets}\n  python {ref}\n  c++    {got}")
        elif not sets:
            print(os.path.basename(path), ref)
    never = [r["id"] for r in SCHEMA["rules"] if r["id"] not in fired]
    print(f"rules C++ vs Python: {len(cases) - bad}/{len(cases)} configs agree; {len(fired)}/{len(SCHEMA['rules'])} rules fired at least once"
          + (f" (never: {', '.join(never)})" if never else ""))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
