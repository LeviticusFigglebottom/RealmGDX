#!/usr/bin/env python3
"""Deterministic config fuzzer and toggle-matrix verifier for REALM configs (JOB-024, GAME_PLAN M6 foundation).

It builds config records from data/config/schema.json and checks three things:

1. Rule twin.  Every record is evaluated by the Python rule twin (chronicle/tools/rules_ref.py) and by
   `chronicle_cli --config <record> --rules`. The rule hits (id:severity, in schema order) and the CLI exit
   code (1 iff an error rule fires) must agree on every preset, example, fuzzed sample, boundary toggle and
   rule-threshold case.
2. Lint.  tools/config_lint.py runs once over every record (records are dropped into a scratch copy of the
   repo as data/config/examples/*.json). Valid-lane records must lint clean (proves the generator stays in
   range); every negative fixture must be flagged. How the CLI treats a value the linter rejects is reported
   (the CLI does not range-check knob values, see docs/CONFIG_FUZZ.md).
3. Short sims.  --sim-samples records run `chronicle_cli --seed S --years Y --hash --site all` twice (1 and 4
   threads): no crash, 0 site invariant violations, 0 lot overlaps, ruined counters in step, identical hashes.

Same --seed gives identical records and a byte-identical report (no timings or paths in the JSON).

    python3 tools/config_fuzz/fuzz_configs.py --seed 1 --samples 100 --sim-samples 12 --sim-years 10 \
        --cli chronicle/build/linux/chronicle_cli --out /tmp/fuzz_report.json

Exit 0 = everything agrees and every sim is clean, 1 = a mismatch / crash / violation (listed in the report),
2 = usage or setup error. Python 3.11+, standard library only.
"""
import argparse, concurrent.futures as cf, hashlib, importlib.util, json, os, random, re, shutil, subprocess, sys, tempfile, time

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))

# The toggle matrix named by JOB-024. A knob the schema lacks falls back to the listed alternative (the job
# text says death.permadeath; the schema's knob is combat.permadeath) and the substitution is reported.
MATRIX_KNOBS = [
    ("world.size", None), ("combat.style", None), ("content.gore", None), ("magic.fire_spread_in_towns", None),
    ("sim.fire_response", None), ("death.permadeath", "combat.permadeath"), ("sim.dynamism", None),
    ("sim.injector_rate", None), ("sim.town_fire_rate", None), ("sim.stagnation_guard", None),
]
# Extreme corners: "chaos" pushes every matrix knob to its wildest value, "calm" to its tamest.
CHAOS = {"world.size": "huge", "combat.style": "arcade", "content.gore": "full", "magic.fire_spread_in_towns": True,
         "sim.fire_response": "none", "combat.permadeath": True, "sim.dynamism": "chaotic", "sim.injector_rate": "max",
         "sim.town_fire_rate": "max", "sim.stagnation_guard": False}
CALM = {"world.size": "tiny", "combat.style": "simple", "content.gore": "off", "magic.fire_spread_in_towns": False,
        "sim.fire_response": "organised", "combat.permadeath": False, "sim.dynamism": "calm", "sim.injector_rate": "min",
        "sim.town_fire_rate": "min", "sim.stagnation_guard": True}
SIM_SETTLEMENT_CAP = 160          # sims only use records whose expected settlement count stays small (time budget)
TWIN_LANES = ("preset", "example", "fuzz", "matrix", "corner", "single", "threshold", "derived")


# ------------------------------------------------------------------------------------------------ schema
class Schema:
    def __init__(self, root):
        self.root = root
        cfg = os.path.join(root, "data", "config")
        with open(os.path.join(cfg, "schema.json"), encoding="utf-8") as f:
            self.raw = json.load(f)
        self.knobs = {k["key"]: k for k in self.raw["knobs"]}
        self.keys = [k["key"] for k in self.raw["knobs"]]
        self.fuzz_keys = [k for k in self.keys if self.knobs[k]["type"] != "macro"]   # macros are UI sliders, not stored
        self.rules = self.raw["rules"]
        self.presets = {}
        for fn in sorted(os.listdir(os.path.join(cfg, "presets"))):
            if fn.endswith(".json"):
                with open(os.path.join(cfg, "presets", fn), encoding="utf-8") as f:
                    self.presets[fn[:-5]] = json.load(f)
        self.default_preset = next((p for p, d in self.presets.items() if d.get("is_default")), sorted(self.presets)[0])
        self.examples = sorted(fn[:-5] for fn in os.listdir(os.path.join(cfg, "examples")) if fn.endswith(".json"))
        self.biomes = sorted(fn[:-5] for fn in os.listdir(os.path.join(root, "data", "biomes"))
                             if fn.endswith(".json") and not fn.startswith("_"))
        self.biome_meta = []
        with open(os.path.join(root, "data", "biomes", "_index.json"), encoding="utf-8") as f:
            for e in json.load(f).get("biomes", []):
                with open(os.path.join(root, "data", "biomes", e["id"] + ".json"), encoding="utf-8") as g:
                    b = json.load(g)
                ov = b.get("placement", {}).get("overlay")
                self.biome_meta.append({"id": e["id"], "surface": e.get("layer") == "surface",
                                        "overlay": bool(e.get("overlay")) or isinstance(ov, dict),
                                        "hab": b.get("habitability", 0), "hosts": ov.get("hosts", []) if isinstance(ov, dict) else []})
        self.biome_meta.sort(key=lambda b: b["id"])
        self.rule_keys = sorted({self.base_key(k) for r in self.rules for k in leaf_keys(r["when"])
                                 if not k.startswith("$") and self.base_key(k) in self.knobs})

    def base_key(self, k):
        if k.endswith((".min", ".max")) and k[:-4] in self.knobs:
            return k[:-4]
        return k

    def options(self, key):
        k = self.knobs[key]
        bad = set(k.get("unavailable", []))
        return [o for o in k.get("options", []) if o not in bad]


def leaf_keys(c):
    for leaf in leaves(c):
        yield leaf["k"]


def leaves(c):
    if "all" in c:
        for x in c["all"]:
            yield from leaves(x)
    elif "any" in c:
        for x in c["any"]:
            yield from leaves(x)
    elif "not" in c:
        yield from leaves(c["not"])
    else:
        yield c


# ------------------------------------------------------------------------------------------------ values
def fnum(x, decimals=4):
    """A float rounded to <= 4 decimals; never written in exponent form (configs use plain decimals)."""
    return float(f"{x:.{decimals}f}")


def int_choices(k):
    lo, hi = k["range"]
    if "divides" in k:
        return [d for d in range(max(1, lo), min(hi, k["divides"]) + 1) if k["divides"] % d == 0]
    return None


def gen_value(sc, key, rnd):
    """A random value the schema accepts for `key` (config_lint check_value must pass it)."""
    k = sc.knobs[key]
    t, rng = k["type"], k.get("range")
    edge = rnd.random() < 0.25
    if t == "bool":
        return rnd.random() < 0.5
    if t == "enum":
        return rnd.choice(sc.options(key))
    if t == "int":
        ch = int_choices(k)
        if ch:
            return rnd.choice(ch)
        lo, hi = rng
        m = k.get("multiple_of", 1)
        lo_m, hi_m = -(-lo // m), hi // m
        return m * (rnd.choice([lo_m, hi_m]) if edge else rnd.randint(lo_m, hi_m))
    if t == "float":
        lo, hi = rng
        if edge:
            return float(rnd.choice([lo, hi]))
        return min(hi, max(lo, fnum(rnd.uniform(lo, hi), rnd.choice([1, 2, 3, 4]))))
    if t == "int_range":
        lo, hi = rng
        a, b = sorted(rnd.randint(lo, min(hi, lo + 12)) for _ in range(2))
        return [a, b]
    if t == "weights":
        lo, hi = rng
        dom = sc.biomes if k.get("domain") == "biome_registry" else list(k.get("domain") or [])
        names = sorted(rnd.sample(dom, rnd.randint(0, min(5, len(dom)))))
        return {n: min(hi, max(lo, fnum(rnd.uniform(lo, hi), 2))) for n in names}
    if t == "biome_set":
        if rnd.random() < 0.4:
            return "all"
        return sorted(rnd.sample(sc.biomes, rnd.randint(1, len(sc.biomes))))
    if t == "set":
        opts = sc.options(key)
        return sorted(rnd.sample(opts, rnd.randint(0, len(opts))))
    if t == "seed":
        return rnd.choice(["random", f"0x{rnd.getrandbits(48):X}", str(rnd.getrandbits(40))])
    raise ValueError(f"no generator for {key} ({t})")


def extreme(sc, key, which):
    k = sc.knobs[key]
    if which in ("min", "max"):
        return k["range"][0 if which == "min" else 1]
    if k["type"] == "enum" and which not in sc.options(key):     # e.g. combat.style arcade is listed as unavailable
        opts = sc.options(key)
        return opts[-1] if k["options"].index(which) >= len(k["options"]) // 2 else opts[0]
    return which


# ------------------------------------------------------------------------------------------------ cases
def record(preset, overrides, label):
    return {"format": "realm-config", "schema_version": 2, "theme": "fantasy", "preset": preset,
            "label": label, "overrides": overrides}


def build_cases(sc, seed, samples, anchors=None):
    """Every case: {id, lane, kind ('file'|'record'|'raw'), ...}. Deterministic in (schema, seed, samples).
    `anchors` (derived values of the default preset from the Python twin) adds exact-edge cases for knob-vs-derived
    rules (R05, R24)."""
    rnd = random.Random(seed)
    cases, notes = [], []

    for p in sorted(sc.presets):
        cases.append({"id": f"preset-{p}", "lane": "preset", "kind": "file", "rel": f"presets/{p}.json"})
    for e in sc.examples:
        cases.append({"id": f"example-{e}", "lane": "example", "kind": "file", "rel": f"examples/{e}.json"})

    # Fuzzed samples: a random preset plus 3..40 overrides, half drawn from rule-referenced knobs.
    for i in range(samples):
        preset = rnd.choice(sorted(sc.presets))
        keys = set(rnd.sample(sc.rule_keys, rnd.randint(1, max(1, len(sc.rule_keys) // 2))))
        keys |= set(rnd.sample(sc.fuzz_keys, rnd.randint(2, 30)))
        ov = {key: gen_value(sc, key, rnd) for key in sorted(keys)}
        cases.append({"id": f"fuzz-{i:04d}", "lane": "fuzz", "kind": "record", "record": record(preset, ov, f"fuzz seed {seed} #{i}")})

    # Boundary toggle matrix: one factor at a time over every preset, plus chaos/calm corners.
    mkeys = []
    for want, alt in MATRIX_KNOBS:
        if want in sc.knobs:
            mkeys.append(want)
        elif alt and alt in sc.knobs:
            mkeys.append(alt)
            notes.append(f"matrix knob {want} is not in the schema; used {alt}")
        else:
            notes.append(f"matrix knob {want} is not in the schema; skipped")
    for p in sorted(sc.presets):
        for key in mkeys:
            k = sc.knobs[key]
            vals = ([False, True] if k["type"] == "bool" else sc.options(key) if k["type"] == "enum"
                    else [k["range"][0], k["range"][1]])
            for v in vals:
                cases.append({"id": f"matrix-{p}-{key}={json.dumps(v)}", "lane": "matrix", "kind": "record",
                              "record": record(p, {key: v}, "toggle matrix")})
        for name, corner in (("chaos", CHAOS), ("calm", CALM)):
            ov = {key: extreme(sc, key, v) for key, v in corner.items() if key in sc.knobs}
            cases.append({"id": f"corner-{p}-{name}", "lane": "corner", "kind": "record", "record": record(p, ov, f"{name} corner")})

    # Single-knob sweep on the default preset: every numeric range end, every enum option, both bools.
    for key in sc.fuzz_keys:
        k = sc.knobs[key]
        t = k["type"]
        if t == "bool":
            vals = [False, True]
        elif t == "enum":
            vals = sc.options(key)
        elif t == "float":
            vals = [float(k["range"][0]), float(k["range"][1])]
        elif t == "int":
            ch = int_choices(k)
            m = k.get("multiple_of", 1)
            vals = [ch[0], ch[-1]] if ch else [m * -(-k["range"][0] // m), m * (k["range"][1] // m)]
        elif t == "int_range":
            lo, hi = k["range"]
            vals = [[lo, lo], [hi, hi], [lo, hi]]
        else:
            continue
        for v in vals:
            cases.append({"id": f"single-{key}={json.dumps(v)}", "lane": "single", "kind": "record",
                          "record": record(sc.default_preset, {key: v}, "single-knob sweep")})

    # Rule thresholds: make each rule fire on the default preset, then step every numeric leaf to v-d, v, v+d.
    for r in sc.rules:
        fire, numeric = rule_firing(sc, r)
        if fire is None:
            continue
        cases.append({"id": f"threshold-{r['id']}-fire", "lane": "threshold", "kind": "record",
                      "record": record(sc.default_preset, dict(sorted(fire.items())), f"fire {r['id']}")})
        for key, end, v, step in numeric:
            for d, tag in ((-step, "below"), (0, "at"), (step, "above")):
                x = step_value(sc, key, end, v + d, fire)
                if x is None:
                    continue
                ov = dict(fire)
                ov[key] = x
                cases.append({"id": f"threshold-{r['id']}-{key}{'.' + end if end else ''}-{tag}", "lane": "threshold",
                              "kind": "record", "record": record(sc.default_preset, dict(sorted(ov.items())), f"{r['id']} {tag}")})

    cases += derived_cases(sc, anchors or {})
    cases += negative_cases(sc)
    return cases, notes


def derived_cases(sc, anchors):
    """Rules on $derived values: biome-registry selections that make R06/R07/R09/R20 fire, and exact edges."""
    out = []

    def add(name, ov):
        out.append({"id": f"derived-{name}", "lane": "derived", "kind": "record",
                    "record": record(sc.default_preset, dict(sorted(ov.items())), f"derived {name}")})

    base = [b for b in sc.biome_meta if b["surface"] and not b["overlay"]]
    if "biomes.enabled" in sc.knobs and base:
        low = [b["id"] for b in base if b["hab"] < 0.5]
        if low:
            add("R07-all-low-habitability", {"biomes.enabled": low})
        good = [b["id"] for b in sorted(base, key=lambda b: (-b["hab"], b["id"]))]
        add("R06-two-surface-biomes", {"biomes.enabled": sorted(good[:2])})
        add("R06-three-surface-biomes", {"biomes.enabled": sorted(good[:3])})
        if "biomes.weights" in sc.knobs:
            three = sorted(good[:3])
            add("R09-weights-zero", {"biomes.enabled": three, "biomes.weights": {b: 0.0 for b in three}})
            add("R09-one-weight-left", {"biomes.enabled": three, "biomes.weights": {b: (0.0 if i else 0.01) for i, b in enumerate(three)}})
        for ov in sc.biome_meta:
            if ov["overlay"] and ov["hosts"] and "*" not in ov["hosts"]:
                others = [g for g in good if g not in ov["hosts"]][:3]
                host = next((h for h in ov["hosts"] if any(b["id"] == h for b in base)), None)
                if others:
                    add(f"R20-{ov['id']}-without-host", {"biomes.enabled": sorted({ov["id"], *others})})
                if host:
                    add(f"R20-{ov['id']}-with-host", {"biomes.enabled": sorted({ov["id"], host, *others})})
                break
        only = [b["id"] for b in sc.biome_meta if b["overlay"]]
        if only:
            add("overlays-only", {"biomes.enabled": only})
    if "world.size_km" in sc.knobs and "world.size" in sc.knobs and "custom" in sc.options("world.size"):
        for km in (7.9999, 8.0, 8.0001):
            add(f"R04-edge-{km}", {"world.size": "custom", "world.size_km": km})
    exp = anchors.get("settlements_expected")
    if exp is not None and "perf.max_settlements" in sc.knobs and float(exp) == int(exp):
        for d in (-1, 0, 1):
            add(f"R05-cap-{int(exp) + d}", {"perf.max_settlements": int(exp) + d})
    cap = anchors.get("area_cap")
    if cap is not None and "biomes.target_count" in sc.knobs:
        for d in (0, 1):
            add(f"R24-target-{int(cap) + d}", {"biomes.target_count": int(cap) + d})
    return out


def in_range(sc, key, v):
    rng = sc.knobs[key].get("range")
    return rng is None or rng[0] <= v <= rng[1]


def step_value(sc, key, end, v, fire):
    k = sc.knobs[key]
    if k["type"] == "int_range":
        cur = list(fire.get(key, k["default"]))
        v = int(v)
        if end == "min":
            cur = [v, max(v, cur[1])]
        else:
            cur = [min(v, cur[0]), v]
        return cur if in_range(sc, key, cur[0]) and in_range(sc, key, cur[1]) else None
    if k["type"] == "int":
        v = int(round(v))
    else:
        v = fnum(v)
    return v if in_range(sc, key, v) else None


def rule_firing(sc, r):
    """Overrides that make rule `r` fire (best effort), plus its numeric leaves on plain knobs."""
    w = r["when"]
    leafs = w["all"] if "all" in w else w["any"][:1] if "any" in w else [w]
    if any(not ("k" in c) for c in leafs):
        return None, []
    fire, numeric = {}, []
    for c in leafs:
        key, op, v = c["k"], c["op"], c["v"]
        if key.startswith("$") or (isinstance(v, str) and (v.startswith("$") or sc.base_key(v) in sc.knobs)):
            continue                                       # derived or knob-vs-knob: covered by fuzz and the sweep
        base = sc.base_key(key)
        end = key[-3:] if base != key else None
        k = sc.knobs.get(base)
        if k is None:
            return None, []
        num = isinstance(v, (int, float)) and not isinstance(v, bool)
        step = 1 if k["type"] in ("int", "int_range") else 0.0001
        if op == "==":
            x = v
        elif op == "!=":
            if isinstance(v, bool):
                x = not v
            elif num:
                x = v + step if in_range(sc, base, v + step) else v - step
            else:
                x = next((o for o in sc.options(base) if o != v), None)
        elif op == "in":
            x = next((o for o in v if o in sc.options(base)), None)
            if x is None:
                fire = None
                break
        elif op == "contains":
            x = [v]
        elif op in ("<", "<=", ">", ">="):
            x = v - step if op == "<" else v + step if op == ">" else v
        else:
            continue
        if end:
            x = step_value(sc, base, end, x, fire)
        elif num or op in ("<", "<=", ">", ">="):
            x = step_value(sc, base, None, x, fire)
        if x is None:
            fire = None
            break
        fire[base] = x
        if num:
            numeric.append((base, end, v, step))
    if not fire:
        return None, []
    return fire, numeric


def negative_cases(sc):
    """Fixtures the linter must reject (and that the CLI may or may not reject). Each prefers a knob the sim
    actually reads, falling back to the first knob of the right type."""
    out = []

    def add(name, ov, expect="lint_error"):
        out.append({"id": f"negative-{name}", "lane": "negative", "kind": "record", "expect": expect,
                    "record": record(sc.default_preset, dict(sorted(ov.items())), f"negative fixture {name}")})

    def pick(prefer, t, pred=lambda k: True):
        if prefer in sc.knobs and sc.knobs[prefer]["type"] == t and pred(sc.knobs[prefer]):
            return prefer
        return next((k for k in sc.fuzz_keys if sc.knobs[k]["type"] == t and pred(sc.knobs[k])), None)

    custom = {"world.size": "custom"} if "world.size" in sc.knobs and "custom" in sc.options("world.size") else {}
    key = pick("settlement.density", "float")
    if key:
        add("float-above-range", {key: fnum(sc.knobs[key]["range"][1] + 1)})
    key = pick("world.size_km", "float")
    if key:
        add("float-below-range", {**(custom if key == "world.size_km" else {}), key: fnum(sc.knobs[key]["range"][0] - 5)})
    key = pick("biomes.target_count", "int")
    if key:
        add("int-above-range", {key: sc.knobs[key]["range"][1] + 1})
    key = pick("perf.max_settlements", "int")
    if key:
        add("int-below-range", {key: sc.knobs[key]["range"][0] - 10})
        add("int-as-float", {key: float(sc.knobs[key]["default"]) + 0.5})
    key = pick("time.days_per_season", "int", lambda k: "divides" in k)
    if key:
        d = sc.knobs[key]["divides"]
        bad = next((x for x in range(sc.knobs[key]["range"][0], sc.knobs[key]["range"][1] + 1) if d % x), None)
        if bad is not None:
            add("int-not-divisor", {key: bad})
    key = pick("magic.fire_spread_in_towns", "bool")
    if key:
        add("bool-as-string", {key: "yes"})
    key = pick("world.size", "enum")
    if key:
        add("enum-unknown-option", {key: "no_such_option"})
    unavail = next((k for k in sc.fuzz_keys if sc.knobs[k]["type"] == "enum" and sc.knobs[k].get("unavailable")), None)
    if unavail:
        add("enum-unavailable-option", {unavail: sc.knobs[unavail]["unavailable"][0]})
    key = pick("politics.realm_count", "int_range")
    if key:
        lo, hi = sc.knobs[key]["range"]
        add("int-range-reversed", {key: [min(hi, lo + 5), lo]})      # also fires R10 (an error rule) on both sides
    add("unknown-knob", {"no.such_knob": 1})
    for alias, target in sorted(sc.raw.get("requested_aliases", {}).items()):
        add(f"alias-{alias}", {alias: sc.knobs[target]["default"]})
    for key, mig in sorted(sc.raw.get("option_migrations", {}).items()):
        old = sorted(mig.get("map", {}))[:2]
        if old:
            add(f"migrated-option-{key}", {key: old if sc.knobs[key]["type"] == "set" else old[0]})
    # JSON spelling: an in-range number written with an exponent. config_lint and the Python twin read it; the C++
    # fixed-point parser does not ("exponents are not used in config files") and treats it as no value. Aimed at
    # a "!=" rule leaf so the two sides visibly diverge (R23: combat.directional_assist != 0.5).
    leaf = next(((r["id"], c) for r in sc.rules for c in leaves(r["when"]) if c.get("op") == "!=" and
                 isinstance(c.get("v"), float) and c["k"] in sc.knobs), None)
    if leaf:
        key, v = leaf[1]["k"], leaf[1]["v"]
        txt = f"{v:.0e}" if float(f"{v:.0e}") == v else f"{v:e}"
        out.append({"id": f"negative-exponent-{key}", "lane": "negative", "kind": "raw", "expect": "lint_clean",
                    "record": None,
                    "raw": '{"format": "realm-config", "schema_version": 2, "theme": "fantasy", "preset": "%s", '
                           '"label": "exponent spelling of %s", "overrides": {"%s": %s}}' % (sc.default_preset, leaf[0], key, txt)})
    return out


# ------------------------------------------------------------------------------------------------ scratch root
# Lightweight directories and individual source files read by config_lint + rules_ref when os.symlink is
# unavailable (e.g. Windows without Developer Mode, WinError 1314). Avoids copying reference/, captures/, or builds.
SCRATCH_COPY_DIRS = ("tools", "docs", os.path.join("chronicle", "tools"), os.path.join("game", "scenes", "dungeon"))   # the last: config_lint L21 reads the hand-made places
SCRATCH_COPY_FILES = (
    os.path.join("reference", "game", "world", "voxel_palette.gd"),
    os.path.join("reference", "game", "world", "flora.gd"),
    os.path.join("chronicle", "src", "streams.h"),
    os.path.join("gdx", "src", "matter_sim.cpp"),
)
_COPY_IGNORE = shutil.ignore_patterns("__pycache__", ".pytest_cache", "out")


def _populate_scratch_links(root, tmp):
    linked = []
    try:
        for name in sorted(os.listdir(root)):
            if name in ("data", ".git"):
                continue
            dst = os.path.join(tmp, name)
            os.symlink(os.path.join(root, name), dst)
            linked.append(dst)
        return
    except OSError:
        for p in linked:
            try:
                os.unlink(p)
            except OSError:
                pass
    for rel in SCRATCH_COPY_DIRS:
        src = os.path.join(root, rel)
        if os.path.isdir(src):
            shutil.copytree(src, os.path.join(tmp, rel), symlinks=False, ignore=_COPY_IGNORE)
    for rel in SCRATCH_COPY_FILES:
        src = os.path.join(root, rel)
        if os.path.isfile(src):
            dst = os.path.join(tmp, rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copy2(src, dst)


def make_scratch(root, cases):
    """A scratch repo root: data/ copied (config_lint walks it without following links), the rest symlinked
    (falling back to copying only lightweight config_lint/rules_ref inputs if os.symlink raises OSError).
    Records go to data/config/examples/zz_fuzz_<n>.json; returns (dir, {case id: record path})."""
    tmp = tempfile.mkdtemp(prefix="config_fuzz_")
    try:
        _populate_scratch_links(root, tmp)
        shutil.copytree(os.path.join(root, "data"), os.path.join(tmp, "data"), symlinks=False)
        ex = os.path.join(tmp, "data", "config", "examples")
        paths = {}
        n = 0
        for c in cases:
            if c["kind"] == "file":
                paths[c["id"]] = os.path.join(tmp, "data", "config", c["rel"])
                continue
            fn = os.path.join(ex, f"zz_fuzz_{n:05d}.json")
            n += 1
            with open(fn, "w", encoding="utf-8", newline="") as f:
                f.write(c["raw"] if c["kind"] == "raw" else json.dumps(c["record"], indent=1, sort_keys=True))
            c["file"] = os.path.basename(fn)
            paths[c["id"]] = fn
        return tmp, paths
    except Exception:
        shutil.rmtree(tmp, ignore_errors=True)
        raise


LINT_LINE = re.compile(r"^(ERROR|WARN)\s+example (\S+?\.json): (.*)$")


def run_lint(root, scratch):
    """Run tools/config_lint.py on the scratch root; per-example-file diagnostics plus the global ones."""
    lint = os.path.join(root, "tools", "config_lint.py")
    p = subprocess.run([sys.executable, "-I", "-B", lint, scratch], capture_output=True, text=True, encoding="utf-8")
    per, other = {}, []
    for line in p.stdout.splitlines():
        m = LINT_LINE.match(line)
        if m:
            per.setdefault(m.group(2), []).append((m.group(1), m.group(3)))
        elif line.startswith(("ERROR", "WARN")):
            other.append(line)
    if p.returncode not in (0, 1):
        raise RuntimeError(f"config_lint crashed (rc {p.returncode}): {p.stderr[-400:]}")
    return per, other


def load_twin(root):
    path = os.path.join(root, "chronicle", "tools", "rules_ref.py")
    spec = importlib.util.spec_from_file_location("realm_rules_ref", path)
    mod = importlib.util.module_from_spec(spec)
    old, sys.dont_write_bytecode = sys.dont_write_bytecode, True     # leave no __pycache__ in chronicle/ (read-only)
    try:
        spec.loader.exec_module(mod)
    finally:
        sys.dont_write_bytecode = old
    return mod


# ------------------------------------------------------------------------------------------------ CLI
RULE_LINE = re.compile(r"^rule (\S+) \[(\w+)\]")


def cli_rules(cli, path, schema_path, timeout=60):
    try:
        p = subprocess.run([cli, "--config", path, "--schema", schema_path, "--rules"], capture_output=True, text=True,
                           timeout=timeout)
    except subprocess.TimeoutExpired:
        return {"rc": "timeout", "hits": [], "config_error": "", "notes": []}
    hits = [f"{m.group(1)}:{m.group(2)}" for m in map(RULE_LINE.match, p.stdout.splitlines()) if m]
    cerr = next((l for l in p.stderr.splitlines() if l.startswith(("config error", "rules:"))), "")
    notes = [l for l in p.stdout.splitlines() if l.startswith("note:")]
    return {"rc": p.returncode, "hits": hits, "config_error": cerr, "notes": notes}


HASH_LINE = re.compile(r"^year=\s*(\d+)\s+tick=\s*(\d+)\s+H=(0x[0-9a-f]{16})")
WORLD_LINE = re.compile(r"off by (\d+) in (\d+) towns\); lot overlaps (\d+); invariant violations (\d+)$")
HEAD_LINE = re.compile(r"settlements=(\d+)")


def cli_sim(cli, path, schema_path, seed, years, threads, timeout=300):
    args = [cli, "--config", path, "--schema", schema_path, "--seed", str(seed), "--years", str(years), "--quiet",
            "--hash", "--site", "all", "--threads", str(threads)]
    try:
        p = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return {"rc": "timeout"}
    return parse_sim(p.returncode, p.stdout, p.stderr)


def parse_sim(rc, out, err):
    res = {"rc": rc, "hashes": [], "settlements": None, "world": None, "stderr_tail": ""}
    for line in out.splitlines():
        m = HASH_LINE.match(line)
        if m:
            res["hashes"].append(f"y{int(m.group(1))}:{m.group(3)}")
            continue
        m = WORLD_LINE.search(line)
        if m and line.startswith("sites world:"):
            res["world"] = {"ruined_off": int(m.group(1)), "towns_off": int(m.group(2)), "lot_overlaps": int(m.group(3)),
                            "invariant_violations": int(m.group(4))}
        if line.startswith("chronicle_cli ") and res["settlements"] is None:
            m = HEAD_LINE.search(line)
            res["settlements"] = int(m.group(1)) if m else None
    if rc != 0:
        res["stderr_tail"] = err.strip().splitlines()[-1][:200] if err.strip() else ""
    return res


def sim_problems(a, b):
    """Problems with a pair of runs of the same config (threads 1 and 4)."""
    probs = []
    for tag, r in (("t1", a), ("t4", b)):
        if r["rc"] != 0:
            probs.append(f"{tag}: exit {r['rc']} {r.get('stderr_tail', '')}".strip())
            continue
        if not r["hashes"]:
            probs.append(f"{tag}: no hash lines")
        w = r["world"]
        if w is None:
            if (r["settlements"] or 0) > 1:
                probs.append(f"{tag}: no sites world line")
        else:
            for f in ("invariant_violations", "lot_overlaps", "ruined_off"):
                if w[f]:
                    probs.append(f"{tag}: {f} {w[f]}")
    if a["rc"] == 0 and b["rc"] == 0 and a["hashes"] != b["hashes"]:
        probs.append("hash differs between 1 and 4 threads")
    return probs


# ------------------------------------------------------------------------------------------------ main run
def twin_compare(py_hits, cli):
    """Problems with one rule-twin comparison (empty = agree)."""
    probs = []
    if cli["rc"] not in (0, 1):
        probs.append(f"cli exit {cli['rc']}")
        return probs
    if cli["config_error"]:
        probs.append(f"cli rejected the config: {cli['config_error']}")
        return probs
    if cli["hits"] != py_hits:
        probs.append("rule hits differ")
    want_rc = 1 if any(h.endswith(":error") for h in py_hits) else 0
    if cli["rc"] != want_rc:
        probs.append(f"cli exit {cli['rc']}, expected {want_rc}")
    return probs


def digest(obj):
    return hashlib.sha256(json.dumps(obj, sort_keys=True, separators=(",", ":")).encode()).hexdigest()


def run(args):
    t_start = time.time()
    root = os.path.abspath(args.root)
    sc = Schema(root)
    twin = load_twin(root)
    ev = twin.Eval(twin.resolve(os.path.join(root, "data", "config", "presets", sc.default_preset + ".json"), []))
    anchors = {"settlements_expected": ev.derived("$settlements.expected"), "area_cap": ev.derived("$biomes.area_cap")}
    cases, notes = build_cases(sc, args.seed, args.samples, anchors)
    if args.lanes:
        keep = set(args.lanes.split(","))
        cases = [c for c in cases if c["lane"] in keep]
    scratch, paths = make_scratch(root, cases)
    try:
        return _run(args, root, sc, cases, notes, scratch, paths, t_start)
    finally:
        if not args.keep_scratch:
            shutil.rmtree(scratch, ignore_errors=True)
        else:
            print(f"scratch kept at {scratch}")


def _run(args, root, sc, cases, notes, scratch, paths, t_start):
    schema_path = os.path.join(scratch, "data", "config", "schema.json")
    lint_per, lint_other = run_lint(root, scratch)
    twin = load_twin(root)                                  # module-level state is read-only; a second load is cheap
    cli = os.path.abspath(args.cli) if args.cli else None

    # Python twin (in process) and CLI --rules (parallel subprocesses), results kept in case order.
    py = {}
    for c in cases:
        try:
            py[c["id"]] = twin.hits_for(paths[c["id"]], [])
        except Exception as e:                              # the twin itself choked (e.g. a malformed value)
            py[c["id"]] = [f"<python error {type(e).__name__}: {str(e)[:80]}>"]
    clir = {}
    if cli:
        with cf.ThreadPoolExecutor(max_workers=args.jobs) as ex:
            futs = {c["id"]: ex.submit(cli_rules, cli, paths[c["id"]], schema_path) for c in cases}
            clir = {k: f.result() for k, f in futs.items()}

    lanes = {}
    mismatches, lint_failures, negative, fired = [], [], [], {}
    for c in cases:
        cid, lane = c["id"], c["lane"]
        L = lanes.setdefault(lane, {"cases": 0, "agree": 0, "lint_errors": 0, "lint_warnings": 0})
        L["cases"] += 1
        diags = lint_per.get(c.get("file", ""), [])
        lerr = [m for s, m in diags if s == "ERROR"]
        L["lint_errors"] += bool(lerr)
        L["lint_warnings"] += any(s == "WARN" for s, _ in diags)
        for h in py[cid]:
            fired[h.split(":")[0]] = fired.get(h.split(":")[0], 0) + 1
        entry_record = c.get("record") if c["kind"] != "file" else c["rel"]
        if lane == "negative":
            cr = clir.get(cid)
            neg = {"id": cid, "expect": c["expect"], "lint": lerr[:2], "python": py[cid],
                   "cli": None if cr is None else {"rc": cr["rc"], "hits": cr["hits"], "config_error": cr["config_error"],
                                                   "notes": cr["notes"]}}
            ok_lint = bool(lerr) if c["expect"] == "lint_error" else not lerr
            neg["lint_ok"] = ok_lint
            if cr is not None:
                how = ("load" if cr["config_error"] else "crash" if cr["rc"] not in (0, 1) else
                       "error rule" if any(h.endswith(":error") for h in cr["hits"]) else None)
                neg["cli_rejects"] = how
                neg["twin_agrees"] = None if cr["config_error"] else cr["hits"] == py[cid]
                if c["expect"] == "lint_error":
                    neg["lint_vs_cli"] = f"both reject (cli: {how})" if how else "cli accepts a value config_lint rejects"
                else:
                    neg["lint_vs_cli"] = "both accept" if not how else f"cli rejects ({how}) a value config_lint accepts"
            if not ok_lint:
                lint_failures.append({"id": cid, "problem": "negative fixture not flagged by config_lint" if lerr == [] else
                                      "fixture unexpectedly flagged", "lint": lerr[:2]})
            if cr is not None and cr["rc"] not in (0, 1):
                mismatches.append({"id": cid, "lane": lane, "problems": [f"cli exit {cr['rc']}"], "record": entry_record})
            negative.append(neg)
            continue
        if lerr and lane in ("fuzz", "matrix", "corner", "single", "threshold", "derived"):
            lint_failures.append({"id": cid, "problem": "generated record fails config_lint", "lint": lerr[:3]})
        if lerr and lane in ("preset", "example"):
            lint_failures.append({"id": cid, "problem": "shipped config fails config_lint", "lint": lerr[:3]})
        if cli:
            probs = twin_compare(py[cid], clir[cid])
            if probs:
                mismatches.append({"id": cid, "lane": lane, "problems": probs, "python": py[cid], "cli": clir[cid]["hits"],
                                   "cli_rc": clir[cid]["rc"], "record": entry_record})
            else:
                L["agree"] += 1

    # Sims.
    sims = []
    if cli and args.sim_samples > 0:
        sims = run_sims(args, sc, cases, paths, py, lint_per, twin, cli, schema_path)

    # Robustness: every negative fixture the CLI accepts also runs as a short sim (1 thread). Not part of the
    # agreement verdict except that a crash or a site invariant violation fails the run.
    neg_sims = []
    if cli and args.sim_samples > 0:
        acc = [c for c in cases if c["lane"] == "negative" and not clir[c["id"]]["config_error"]
               and clir[c["id"]]["rc"] == 0]
        with cf.ThreadPoolExecutor(max_workers=args.jobs) as ex:
            futs = [(c, ex.submit(cli_sim, cli, paths[c["id"]], schema_path, 1, args.sim_years, 1)) for c in acc]
            for c, f in futs:
                r = f.result()
                probs = ["timeout"] if r.get("rc") == "timeout" else [p for p in sim_problems(r, r) if not p.startswith("hash")]
                neg_sims.append({"id": c["id"], "settlements": r.get("settlements"), "hash": (r.get("hashes") or ["-"])[-1],
                                 "world": r.get("world"), "problems": probs})
    sim_bad_neg = [s for s in neg_sims if s["problems"]]

    twin_total = sum(lanes[l]["cases"] for l in lanes if l in TWIN_LANES)
    twin_agree = sum(lanes[l]["agree"] for l in lanes if l in TWIN_LANES)
    sim_bad = [s for s in sims if s["problems"]]
    report = {
        "job": "JOB-024 config-fuzz-matrix",
        "params": {"seed": args.seed, "samples": args.samples, "sim_samples": args.sim_samples, "sim_years": args.sim_years,
                   "cli": bool(cli), "lanes": args.lanes or "all"},
        "schema": {"knobs": len(sc.keys), "fuzzed_knobs": len(sc.fuzz_keys), "rules": len(sc.rules), "presets": len(sc.presets),
                   "examples": len(sc.examples), "biomes": len(sc.biomes), "rule_knobs": len(sc.rule_keys)},
        "notes": notes,
        "configs_digest": digest([c.get("record") or c.get("raw") or c.get("rel") for c in cases]),
        "lanes": dict(sorted(lanes.items())),
        "twin": {"cases": twin_total, "agree": twin_agree, "mismatches": mismatches},
        "lint": {"failures": lint_failures, "baseline": lint_other},
        "negative": negative,
        "rules_fired": {r["id"]: fired.get(r["id"], 0) for r in sc.rules},
        "rules_never_fired": [r["id"] for r in sc.rules if not fired.get(r["id"])],
        "sims": sims,
        "negative_sims": neg_sims,
        "summary": {
            "twin_agreement": f"{twin_agree}/{twin_total}" if cli else "skipped (no --cli)",
            "lint_failures": len(lint_failures),
            "negative_cli_accepts_invalid": sum(1 for n in negative if n.get("lint_vs_cli", "").startswith("cli accepts")),
            "negative_twin_disagreements": sum(1 for n in negative if n.get("twin_agrees") is False),
            "sims": f"{len(sims) - len(sim_bad)}/{len(sims)} clean",
            "negative_sims": f"{len(neg_sims) - len(sim_bad_neg)}/{len(neg_sims)} clean",
        },
    }
    ok = (not mismatches) and (not lint_failures) and (not sim_bad) and (not sim_bad_neg) and (twin_agree == twin_total or not cli)
    report["summary"]["ok"] = ok
    text = json.dumps(report, indent=1, sort_keys=True, ensure_ascii=False) + "\n"
    if args.out:
        with open(args.out, "w", encoding="utf-8", newline="") as f:
            f.write(text)
    s = report["summary"]
    print(f"config_fuzz seed {args.seed}: {len(cases)} cases ({', '.join(f'{k} {v['cases']}' for k, v in sorted(lanes.items()))})")
    print(f"  rule twin (rules_ref.py vs chronicle_cli --rules): {s['twin_agreement']}")
    print(f"  config_lint: {s['lint_failures']} failures; negative fixtures: {len(negative)} "
          f"({s['negative_cli_accepts_invalid']} accepted by the CLI, {s['negative_twin_disagreements']} twin disagreements)")
    print(f"  rules never fired: {', '.join(report['rules_never_fired']) or 'none'}")
    print(f"  sims: {s['sims']}; invalid-but-accepted configs as sims: {s['negative_sims']}")
    for n in negative:
        if n.get("lint_vs_cli", "").startswith("cli ") or n.get("twin_agrees") is False:
            print(f"  FINDING {n['id']}: {n['lint_vs_cli']}" + ("; python and C++ rule hits differ" if n.get("twin_agrees") is False else ""))
    for m in mismatches[:10]:
        print(f"  MISMATCH {m['id']}: {'; '.join(m['problems'])}")
    for m in lint_failures[:10]:
        print(f"  LINT {m['id']}: {m['problem']} {m['lint'][:1]}")
    for sm in (sim_bad + sim_bad_neg)[:10]:
        print(f"  SIM {sm['id']}: {'; '.join(sm['problems'])}")
    for n in notes:
        print(f"  note: {n}")
    print(f"  {'OK' if ok else 'FAILED'} in {time.time() - t_start:.1f} s" + (f"; report {args.out}" if args.out else ""))
    return 0 if ok else 1


def run_sims(args, sc, cases, paths, py, lint_per, twin, cli, schema_path):
    rnd = random.Random(args.seed * 1000003 + 17)

    def eligible(c):
        if c["lane"] not in ("preset", "example", "fuzz", "corner") or any(h.endswith(":error") for h in py[c["id"]]):
            return False
        if any(s == "ERROR" for s, _ in lint_per.get(c.get("file", ""), [])):
            return False
        vals = twin.resolve(paths[c["id"]], [])
        ev = twin.Eval(vals)
        exp = float(ev.derived("$settlements.expected"))
        cap = vals.get("perf.max_settlements")
        if isinstance(cap, (int, float)) and not isinstance(cap, bool):
            exp = min(exp, float(cap))
        return exp <= SIM_SETTLEMENT_CAP

    pres = [c for c in cases if c["lane"] == "preset" and eligible(c)]
    corners = [c for c in cases if c["lane"] == "corner" and eligible(c)]
    fuzz = [c for c in cases if c["lane"] == "fuzz" and eligible(c)]
    n = args.sim_samples
    pick = rnd.sample(pres, min(len(pres), max(1, n // 3)))
    pick += rnd.sample(corners, min(len(corners), max(0, min(2, n - len(pick)))))
    pick += rnd.sample(fuzz, min(len(fuzz), n - len(pick)))
    if len(pick) < n:                                                   # top up from whatever else is eligible
        rest = [c for c in pres + corners + fuzz if c not in pick]
        pick += rest[: n - len(pick)]
    jobs = [(c, rnd.randint(1, 2**31 - 1)) for c in pick]
    out = []
    with cf.ThreadPoolExecutor(max_workers=max(1, args.jobs // 2)) as ex:
        futs = [(c, s, ex.submit(cli_sim, cli, paths[c["id"]], schema_path, s, args.sim_years, 1),
                 ex.submit(cli_sim, cli, paths[c["id"]], schema_path, s, args.sim_years, 4)) for c, s in jobs]
        for c, s, fa, fb in futs:
            a, b = fa.result(), fb.result()
            if a.get("rc") == "timeout" or b.get("rc") == "timeout":
                probs = ["timeout"]
            else:
                probs = sim_problems(a, b)
            out.append({"id": c["id"], "seed": s, "years": args.sim_years, "settlements": a.get("settlements"),
                        "hash": (a.get("hashes") or ["-"])[-1], "world": a.get("world"), "problems": probs})
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--samples", type=int, default=100, help="fuzzed config records")
    ap.add_argument("--sim-samples", type=int, default=12, help="records to run as short headless sims")
    ap.add_argument("--sim-years", type=int, default=10)
    ap.add_argument("--cli", help="path to chronicle_cli (without it only the Python side and config_lint run)")
    ap.add_argument("--out", help="write the JSON report here")
    ap.add_argument("--root", default=DEFAULT_ROOT, help="repo root (default: this checkout)")
    ap.add_argument("--jobs", type=int, default=max(2, min(8, os.cpu_count() or 2)), help="parallel CLI processes")
    ap.add_argument("--lanes", help="comma list of lanes to run (default all): preset,example,fuzz,matrix,corner,"
                                    "single,threshold,derived,negative")
    ap.add_argument("--keep-scratch", action="store_true", help="keep the scratch root with the generated records")
    args = ap.parse_args(argv)
    if args.cli and not os.path.isfile(args.cli):
        print(f"no chronicle_cli at {args.cli} (build: cd chronicle && make build/linux/chronicle_cli)", file=sys.stderr)
        return 2
    return run(args)


if __name__ == "__main__":
    sys.exit(main())
