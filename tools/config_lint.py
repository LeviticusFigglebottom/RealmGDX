"""Lint for REALM config data: data/config/schema.json, presets, examples and the biome registry.

Usage:  python -I tools/config_lint.py [repo_root]
Exit 0 = clean (warnings allowed), 1 = errors. Implements the rules in docs/CONFIG_SCHEMA.md section 7 and
docs/BIOMES.md section 6, including the "every RNG stream maps to >= 1 knob" principle and (once sim code exists)
the raw randf()/randi() scan.
"""
import json, os, re, sys

ROOT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), ".."))
errors, warnings = [], []


def err(m):
    errors.append(m)


def warn(m):
    warnings.append(m)


def load(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        return json.load(f)


HEX = re.compile(r"^#[0-9a-fA-F]{6}$")
SURFACES = {"MATTE", "LEAF", "STONE", "WOOD", "METAL", "GLASS", "SOIL", "CLOTH", "SKIN", "MUD", "GRASS", "HANG", "SEEP"}
FRONTS = ["clear", "cloudy", "drizzle", "rain", "downpour", "storm"]

# ---------------------------------------------------------------- schema
schema = load("data/config/schema.json")
groups = {g["id"] for g in schema["groups"]}
systems = set(schema["systems"])
knobs = {}
for k in schema["knobs"]:
    key = k["key"]
    if key in knobs:
        err(f"schema: duplicate knob {key}")
    knobs[key] = k
    for f in ("type", "default", "tier", "group", "read_by", "doc"):
        if f not in k:
            err(f"schema: {key} missing {f}")
    if k["group"] not in groups:
        err(f"schema: {key} group {k['group']} not declared")
    if k["tier"] not in schema["tiers"]:
        err(f"schema: {key} bad tier {k['tier']}")
    for s in k["read_by"]:
        if s not in systems:
            err(f"schema: {key} read_by unknown system {s}")
    if "live" in k and not isinstance(k["live"], bool):
        err(f"schema: {key} live must be true/false")
    if "supported_range" in k and "range" in k:
        lo, hi = k["range"]
        slo, shi = k["supported_range"]
        if not (lo <= slo <= shi <= hi):
            err(f"schema: {key} supported_range outside range")

biome_ids = set()
for fn in os.listdir(os.path.join(ROOT, "data/biomes")):
    if fn.endswith(".json") and not fn.startswith("_"):
        biome_ids.add(fn[:-5])


def check_value(key, v, where):
    k = knobs.get(key)
    if k is None:
        err(f"{where}: unknown knob {key}")
        return
    t = k["type"]
    rng = k.get("range")
    ok = True
    if t == "bool":
        ok = isinstance(v, bool)
    elif t in ("int", "float", "macro"):
        ok = isinstance(v, (int, float)) and not isinstance(v, bool) and (t != "int" or isinstance(v, int))
        if ok and rng:
            ok = rng[0] <= v <= rng[1]
    elif t == "enum":
        ok = v in k["options"] and v not in k.get("unavailable", [])
    elif t == "set":
        ok = isinstance(v, list) and len(set(v)) == len(v) and all(x in k["options"] for x in v)
        bad = [x for x in v if x in k.get("unavailable", [])] if isinstance(v, list) else []
        if bad:
            err(f"{where}: {key} uses unavailable options {bad}")
    elif t == "int_range":
        ok = (isinstance(v, list) and len(v) == 2 and all(isinstance(x, int) for x in v) and v[0] <= v[1]
              and rng[0] <= v[0] and v[1] <= rng[1])
    elif t == "weights":
        dom = k.get("domain")
        names = biome_ids if dom == "biome_registry" else set(dom or [])
        ok = isinstance(v, dict) and all(n in names and rng[0] <= w <= rng[1] for n, w in v.items())
    elif t == "biome_set":
        ok = v == "all" or (isinstance(v, list) and all(x in biome_ids for x in v))
    elif t == "seed":
        ok = v == "random" or (isinstance(v, str) and re.fullmatch(r"(0x[0-9a-fA-F]{1,16}|\d{1,20})", v) is not None)
    else:
        err(f"schema: {key} unknown type {t}")
    if ok and t == "int" and "divides" in k and k["divides"] % v != 0:
        ok = False
    if ok and t == "int" and "multiple_of" in k and v % k["multiple_of"] != 0:
        ok = False
    if not ok:
        err(f"{where}: invalid value for {key} ({t}): {v!r}")
    if ok and "supported_range" in k and isinstance(v, (int, float)) and not isinstance(v, bool):
        lo, hi = k["supported_range"]
        if not lo <= v <= hi:
            warn(f"{where}: {key}={v} outside supported_range {k['supported_range']} (experimental badge)")


for key, k in knobs.items():
    check_value(key, k["default"], "schema default")
    if k["type"] == "macro":
        for stop in k.get("writes", []):
            for kk, vv in stop["set"].items():
                check_value(kk, vv, f"macro {key}@{stop['at']}")

# RNG principle: every stream maps to >= 1 existing knob
streams = {}
for s in schema["rng_streams"]:
    if not s["knobs"]:
        err(f"rng stream {s['stream']} maps to no knob")
    for kk in s["knobs"]:
        if kk not in knobs:
            err(f"rng stream {s['stream']} references unknown knob {kk}")
    streams[s["stream"]] = s["knobs"]
    if s.get("side", "sim") not in ("sim", "planner", "local"):
        err(f"rng stream {s['stream']}: bad side {s.get('side')}")
    if s.get("side", "sim") != "local" and not s.get("enum"):
        err(f"rng stream {s['stream']}: sim/planner streams must list their C++ Stream constants (enum)")

# L10: schema stream registry <-> SIM_CONTRACT §4.3 enum <-> chronicle/src/streams.h agree
contract_path = os.path.join(ROOT, "docs/SIM_CONTRACT.md")
contract_enum = set()
if os.path.exists(contract_path):
    ctext = open(contract_path, encoding="utf-8").read()
    m = re.search(r"### 4\.3 Named streams.*?```\n(.*?)```", ctext, re.S)
    if not m:
        err("SIM_CONTRACT.md: cannot find the §4.3 stream block")
    else:
        for line in m.group(1).splitlines():
            dm = re.match(r"\s*0x[0-9A-Fa-f]{2}\s+(\w+)\s+(.*)$", line)
            if dm:
                dom, rest = dm.group(1), dm.group(2)
            elif line.strip():
                rest = line.strip()
            else:
                continue
            for sub in re.findall(r"[0-9A-Fa-f]{2}\s+(\w+)", rest):
                contract_enum.add(f"{dom}_{sub}")
    mapped = {}
    for s in schema["rng_streams"]:
        for e in s.get("enum", []):
            if e in mapped:
                err(f"L10: Stream {e} mapped by both {mapped[e]} and {s['stream']}")
            mapped[e] = s["stream"]
            if contract_enum and e not in contract_enum:
                err(f"L10: rng stream {s['stream']} lists {e}, which is not in SIM_CONTRACT §4.3")
    for e in sorted(contract_enum - set(mapped)):
        err(f"L10: SIM_CONTRACT §4.3 Stream {e} has no schema rng_streams entry (no knob)")
    hdr = os.path.join(ROOT, "chronicle/src/streams.h")
    if os.path.exists(hdr):
        for e in re.findall(r"\b([A-Z]+_\w+)\s*=\s*0x", open(hdr, encoding="utf-8").read()):
            if e not in contract_enum:
                err(f"L10: chronicle/src/streams.h declares {e}, which is not in SIM_CONTRACT §4.3")
    # L11: every knob named in the contract's §13.3 stream->knob table exists in the schema
    m = re.search(r"### 13\.3 .*?\n(.*?)\n#{2,3} ", ctext, re.S)
    body = m.group(1) if m else ""
    knob_cells = []
    for row in body.splitlines():                     # | Stream(s) | Registry name | Knob(s) | Default | Range |
        cells = row.split("|")
        if len(cells) >= 5 and not cells[1].strip().startswith(("Stream", "---")):
            knob_cells.append(cells[3])
            reg = re.findall(r"`([\w.]+)`", cells[2])
            for r_ in reg:
                if r_ not in streams:
                    err(f"L11: SIM_CONTRACT §13.3 names registry stream {r_}, which is not in schema.json")
    for kk in sorted(set(re.findall(r"`([a-z_]+\.[a-z_.<>]+)`", " ".join(knob_cells)))):
        if "<" in kk:
            continue
        if kk not in knobs:
            err(f"L11: SIM_CONTRACT §13.3 names knob {kk}, which is not in schema.json")

# Rules reference real knobs / derived values
DERIVED = set(schema["derived"])


def cond_keys(c):
    if "all" in c:
        for x in c["all"]:
            yield from cond_keys(x)
    elif "any" in c:
        for x in c["any"]:
            yield from cond_keys(x)
    elif "not" in c:
        yield from cond_keys(c["not"])
    else:
        yield c["k"]
        if isinstance(c["v"], str) and (c["v"] in knobs or c["v"].startswith("$")):
            yield c["v"]


for r in schema["rules"]:
    if r["severity"] not in ("info", "warn", "adjust", "error"):
        err(f"rule {r['id']}: bad severity")
    for kk in cond_keys(r["when"]):
        base = kk[:-4] if kk.endswith((".min", ".max")) else kk
        if kk.startswith("$"):
            if kk not in DERIVED:
                err(f"rule {r['id']}: unknown derived {kk}")
        elif base not in knobs:
            err(f"rule {r['id']}: unknown knob {kk}")
    for kk, vv in r.get("suggest", {}).items():
        check_value(kk, vv, f"rule {r['id']} suggest")

# ---------------------------------------------------------------- presets
presets = {}
pdir = os.path.join(ROOT, "data/config/presets")
for fn in sorted(os.listdir(pdir)):
    p = load(f"data/config/presets/{fn}")
    if p["id"] + ".json" != fn:
        err(f"preset {fn}: id mismatch")
    presets[p["id"]] = p
defaults = [p for p in presets.values() if p.get("is_default")]
if len(defaults) != 1:
    err("presets: exactly one preset must be is_default")
elif defaults[0]["overrides"]:
    err("presets: the default preset must have no overrides (schema defaults ARE the default preset)")
for pid, p in presets.items():
    seen, cur = set(), pid
    while cur:
        if cur in seen:
            err(f"preset {pid}: inheritance cycle")
            break
        seen.add(cur)
        nxt = presets.get(cur, {}).get("inherits")
        if nxt and nxt not in presets:
            err(f"preset {cur}: inherits unknown {nxt}")
            break
        cur = nxt
    if len(seen) > 4:
        err(f"preset {pid}: inheritance deeper than 4")
    for kk, vv in p["overrides"].items():
        check_value(kk, vv, f"preset {pid}")
        if knobs.get(kk, {}).get("type") == "macro":
            err(f"preset {pid}: presets store concrete knobs, not macro {kk}")

edir = os.path.join(ROOT, "data/config/examples")
if os.path.isdir(edir):
    for fn in sorted(os.listdir(edir)):
        e = load(f"data/config/examples/{fn}")
        if e["preset"] not in presets:
            err(f"example {fn}: unknown preset {e['preset']}")
        for kk, vv in e["overrides"].items():
            check_value(kk, vv, f"example {fn}")

# ---------------------------------------------------------------- biomes
ref_groups = set()
pal_src = os.path.join(ROOT, "reference/game/world/voxel_palette.gd")
if os.path.exists(pal_src):
    ref_groups = set(re.findall(r'_add\(&"(\w+)"', open(pal_src, encoding="utf-8").read()))
flora_ops = set()
fl_src = os.path.join(ROOT, "reference/game/world/flora.gd")
if os.path.exists(fl_src):
    flora_ops = set(re.findall(r"^func ([a-z]\w*)\(", open(fl_src, encoding="utf-8").read(), re.M)) - {"ids", "rnd"}

pois = {p["id"]: p for p in load("data/biomes/_pois.json")["pois"]}
for pid, p in pois.items():
    if p["dark"] and set(p.get("gore_variants", {})) != {"off", "low", "full"}:
        err(f"poi {pid}: dark POI needs gore_variants off/low/full")
shared = load("data/biomes/_shared_palette.json")["groups"]


def check_group(where, name, gdef):
    if not (3 <= len(gdef["hex"]) <= 6) and not (gdef.get("glow") or len(gdef["hex"]) >= 2):
        warn(f"{where}: group {name} has {len(gdef['hex'])} shades (style: 3-6, glow groups may use 2)")
    for h in gdef["hex"]:
        if not HEX.match(h):
            err(f"{where}: group {name} bad hex {h}")
    if gdef["surface"] not in SURFACES:
        err(f"{where}: group {name} bad surface {gdef['surface']}")
    if not 0.0 <= gdef["sway"] <= 1.0:
        err(f"{where}: group {name} sway out of 0..1")


for n, gd in shared.items():
    check_group("shared_palette", n, gd)

# "human" rows are faction parties (bandits, pirates, cultists) governed by factions.* knobs, not monsters.species_set.
species_families = set(knobs["monsters.species_set"]["options"]) | {"human"}
quirk_ids, top_colours = {}, {}
used_pois = set()
REQ = ["schema", "id", "name", "family", "tagline", "rollout", "default_weight", "habitability", "tone", "placement",
       "terrain", "palette", "water", "flora", "ground_cover", "fauna", "monsters", "weather", "matter", "pois",
       "settlement", "quirks", "ambience", "rng_streams"]
for bid in sorted(biome_ids):
    b = load(f"data/biomes/{bid}.json")
    w = f"biome {bid}"
    for f in REQ:
        if f not in b:
            err(f"{w}: missing {f}")
    if b["id"] != bid:
        err(f"{w}: id/filename mismatch")
    pal = b["palette"]
    local = pal["groups"]
    for n, gd in local.items():
        check_group(w, n, gd)
    for n in pal["inherit"]:
        if ref_groups and n not in ref_groups:
            err(f"{w}: inherits {n}, which is not a reference voxel_palette.gd group")
    avail = set(local) | set(pal["inherit"]) | set(shared)
    for role, n in pal["roles"].items():
        if n not in avail and n not in ref_groups:
            err(f"{w}: role {role} -> {n} not available")
    for st in b["terrain"]["strata"]:
        if st["group"] not in avail and st["group"] not in ref_groups:
            err(f"{w}: strata group {st['group']} not available")
    top = pal["roles"]["top"]
    tc = tuple(local[top]["hex"]) if top in local else ("ref:" + top,)
    top_colours.setdefault(tc, []).append(bid)
    for fl in b["flora"]:
        op = fl["op"]
        if op.startswith("planned:"):
            if "recipe" not in fl and not op.startswith("planned:reeds") and not op.startswith("planned:hang_curtain"):
                warn(f"{w}: flora {fl['species']} planned op without recipe")
        elif flora_ops and op not in flora_ops:
            err(f"{w}: flora {fl['species']} op {op} not in flora.gd")
        for gname, repl in fl.get("palette", {}).items():
            if repl not in avail:
                err(f"{w}: flora {fl['species']} palette override {repl} not available")
    for cv in b["ground_cover"]:
        if cv["group"] not in avail:
            err(f"{w}: ground cover {cv['group']} not available")
    for m in b["monsters"]:
        if m["family"] not in species_families:
            err(f"{w}: monster {m['species']} family {m['family']} not in monsters.species_set options")
    fr = b["weather"]["fronts"]
    if list(fr) != FRONTS or sum(fr.values()) <= 0:
        err(f"{w}: weather fronts must list {FRONTS} with positive total")
    for p in b["pois"]:
        if p["poi"] not in pois:
            err(f"{w}: unknown poi {p['poi']}")
        used_pois.add(p["poi"])
    if not any(pois[p["poi"]]["dark"] for p in b["pois"] if p["poi"] in pois):
        warn(f"{w}: no dark POI (tone decision 3 wants dark places everywhere, even rarely)")
    mats = []
    for v in b["settlement"]["materials"].values():
        mats += v if isinstance(v, list) else [v]
    for mat_name in mats:
        if mat_name != "none" and mat_name not in avail and mat_name not in ref_groups:
            err(f"{w}: settlement material {mat_name} not available")
    if not 2 <= len(b["quirks"]) <= 4:
        err(f"{w}: needs 2-4 quirks, has {len(b['quirks'])}")
    for qd in b["quirks"]:
        if qd["id"] in quirk_ids:
            err(f"{w}: quirk id {qd['id']} also used by {quirk_ids[qd['id']]}")
        quirk_ids[qd["id"]] = bid
        if qd["rng_stream"] not in streams:
            err(f"{w}: quirk {qd['id']} stream {qd['rng_stream']} not registered")
        if qd["knob"] not in knobs:
            err(f"{w}: quirk {qd['id']} knob {qd['knob']} unknown")
        for s in qd["systems"]:
            if s not in systems:
                err(f"{w}: quirk {qd['id']} system {s} unknown")
    for s in b["rng_streams"]:
        if s not in streams:
            err(f"{w}: rng stream {s} not registered")
    ov = b["placement"].get("overlay")
    if ov:
        for h in ov["hosts"]:
            if h != "*" and h not in biome_ids:
                err(f"{w}: overlay host {h} unknown")
    for side in ("prefers", "avoids"):
        for o in b["placement"]["adjacency"][side]:
            if o not in biome_ids:
                err(f"{w}: adjacency {side} unknown biome {o}")
for tc, ids in top_colours.items():
    if len(ids) > 1:
        warn(f"biomes {ids} share the same top-surface palette {tc} (distinctness)")
for pid in pois:
    if pid not in used_pois and pid != "execution_block":
        warn(f"poi {pid} is not used by any biome table")
if len(biome_ids) < 24:
    err(f"biome registry has {len(biome_ids)} biomes; owner decision 7 needs >= 24")

# ---------------------------------------------------------------- v2 rules (schema_version 2, SIM_CONTRACT v0.3)
# L12-L27: knob scope, enum presets, option migrations, and the cross-file data rules of DESIGN_DATA_INDEX §7.
SCOPES = ("world", "player", "machine")
SIM_SYSTEMS = {s for s in systems if s.startswith("chronicle.")} | {"worldgen", "director", "crafting"}
for key, k in knobs.items():
    sc = k.get("scope", "world")
    if sc not in SCOPES:
        err(f"L12: {key} scope {sc!r} not in {SCOPES}")
    elif sc != "world":
        bad = sorted(set(k["read_by"]) & SIM_SYSTEMS)
        if bad:
            err(f"L13: {key} has scope {sc} but is read by sim systems {bad} (only world knobs enter the KnobTable)")
        if k.get("owner_decision") is None and k["tier"] == "basic" and sc == "machine":
            warn(f"L13: machine-scope knob {key} sits on the basic tier")
    if "presets" in k:
        if k["type"] != "enum":
            err(f"L14: {key}: presets{{}} only on enum knobs")
        for opt, writes in k["presets"].items():
            if opt not in k.get("options", []):
                err(f"L14: {key}: preset for unknown option {opt}")
            for kk, vv in writes.items():
                check_value(kk, vv, f"{key} preset {opt}")
                if kk in knobs and knobs[kk].get("scope", "world") == "world":
                    err(f"L14: {key} preset {opt} writes world knob {kk} (a machine/player preset must not reshape the world)")
for key, mig in schema.get("option_migrations", {}).items():
    if key not in knobs:
        err(f"L14: option_migrations names unknown knob {key}")
        continue
    if not isinstance(mig.get("since_schema"), int) or mig["since_schema"] > schema["schema_version"]:
        err(f"L14: option_migrations {key}: bad since_schema")
    for old, new in mig.get("map", {}).items():
        if new not in knobs[key].get("options", []):
            err(f"L14: option_migrations {key}: {old} -> {new}, which is not an option")
        if old in knobs[key].get("options", []):
            err(f"L14: option_migrations {key}: old name {old} is still an option")
for alias, target in schema.get("requested_aliases", {}).items():
    if target not in knobs:
        err(f"L14: requested_aliases {alias} -> unknown knob {target}")
    if alias in knobs:
        err(f"L14: requested_aliases {alias} is itself a knob")

# Load every non-config data file once for the cross-file rules.
DATA = {}
for dp, _, fns in os.walk(os.path.join(ROOT, "data")):
    for fn in fns:
        if fn.endswith(".json"):
            rel = os.path.relpath(os.path.join(dp, fn), os.path.join(ROOT, "data")).replace("\\", "/")
            if rel.startswith("config/"):
                continue
            try:
                with open(os.path.join(dp, fn), encoding="utf-8") as f:
                    DATA[rel] = json.load(f)
            except ValueError as e:
                err(f"data/{rel}: invalid JSON ({e})")


def walk(o, path=()):
    if isinstance(o, dict):
        for k, v in o.items():
            yield path + (k,), k, v
            yield from walk(v, path + (k,))
    elif isinstance(o, list):
        for i, v in enumerate(o):
            yield from walk(v, path + (i,))


def P(path):
    return "/".join(str(x) for x in path[-4:])


# L15: unique Stream constants and values in SIM_CONTRACT §4.3; other docs that quote a constant with a different value
CONST_VAL = {}
if os.path.exists(contract_path):
    m = re.search(r"### 4\.3 Named streams.*?```\n(.*?)```", ctext, re.S)
    if m:
        seen_val = {}
        for line in m.group(1).splitlines():
            dm = re.match(r"\s*(0x[0-9A-Fa-f]{2})\s+(\w+)\s+(.*)$", line)
            if dm:
                dhex, dom, rest = dm.group(1), dm.group(2), dm.group(3)
            elif line.strip():
                rest = line.strip()
            else:
                continue
            for sub_hex, sub in re.findall(r"([0-9A-Fa-f]{2})\s+(\w+)", rest):
                name, val = f"{dom}_{sub}", int(dhex, 16) << 8 | int(sub_hex, 16)
                if name in CONST_VAL and CONST_VAL[name] != val:
                    err(f"L15: Stream {name} declared twice in §4.3")
                if val in seen_val and seen_val[val] != name:
                    err(f"L15: Stream value 0x{val:04X} used by {seen_val[val]} and {name}")
                CONST_VAL[name], seen_val[val] = val, name
    QUOTE = re.compile(r"\b([A-Z]{2,4}_[A-Z][A-Za-z0-9]+)[`*\s=:(]{1,8}0x([0-9A-Fa-f]{4})\b")
    for dp, _, fns in os.walk(os.path.join(ROOT, "docs")):
        for fn in fns:
            if fn.endswith(".md") and fn != "SIM_CONTRACT.md":
                for name, hx in QUOTE.findall(open(os.path.join(dp, fn), encoding="utf-8").read()):
                    if name in CONST_VAL and CONST_VAL[name] != int(hx, 16):
                        warn(f"L15: docs/{fn} quotes {name} = 0x{hx}, contract says 0x{CONST_VAL[name]:04X}")
    for rel, o in DATA.items():
        for path, k, v in walk(o):
            if k in ("proposed_value", "value") and isinstance(v, str) and re.fullmatch(r"0x[0-9A-Fa-f]{4}", v):
                parent = o
                for x in path[:-1]:
                    parent = parent[x]
                c = parent.get("constant") if isinstance(parent, dict) else None
                if c in CONST_VAL and CONST_VAL[c] != int(v, 16):
                    err(f"L15: data/{rel} {P(path)}: {c} = {v}, contract says 0x{CONST_VAL[c]:04X}")

# L16: stream references in data name a registered registry entry or Stream constant
consts_all = set(CONST_VAL) | {e for s in schema["rng_streams"] for e in s.get("enum", [])}
CONST_TOK = re.compile(r"\b([A-Z]{2,4}_[A-Z][A-Za-z0-9]+)\b")
REG_TOK = re.compile(r"^([a-z_]+(?:\.[a-z_]+)+)")
STREAM_KEYS = {"stream", "handoff_stream", "rng_stream", "reward_stream", "exposure_stream", "callback_stream", "constant"}
n_stream_refs = 0


def check_stream_ref(where, s):
    global n_stream_refs
    if not isinstance(s, str):
        return
    st = s.strip()
    if not st or st.lower().startswith(("none", "-", "n/a")):
        return
    n_stream_refs += 1
    m = REG_TOK.match(st)
    if m and m.group(1) not in streams:
        err(f"L16: {where}: stream {m.group(1)} is not a schema rng_streams entry")
    for t in CONST_TOK.findall(st):
        if t not in consts_all:
            err(f"L16: {where}: Stream constant {t} is not in SIM_CONTRACT §4.3")


for rel, o in DATA.items():
    for path, k, v in walk(o):
        w = f"data/{rel} {P(path)}"
        if k in STREAM_KEYS:
            if isinstance(v, dict):
                check_stream_ref(w, v.get("stream"))
            elif isinstance(v, list):
                for x in v:
                    check_stream_ref(w, x)
            else:
                check_stream_ref(w, v)
        elif k == "rng_streams" and isinstance(v, list):
            for x in v:
                check_stream_ref(w, x)
        elif k == "streams" and isinstance(v, dict) and rel.startswith("cultures/"):
            for x in v.values():
                check_stream_ref(w, x)
sr = DATA.get("monsters/sim_responses.json", {})
for rid, r in (sr.get("responses") or {}).items():
    s = r.get("stream") if isinstance(r, dict) else None
    if isinstance(s, str) and not s.startswith(("MON_", "monsters.")):
        err(f"L16: monsters/sim_responses.json {rid}: stream {s} must be a MON_* stream (SIM_CONTRACT §4.4)")

# L17: policy tags (law.policy_bias keys, structures policy lists, structures/_vocab.json policy_surfaces keys)
POLICY = set((DATA.get("cultures/_shared.json") or {}).get("policy_tags", {}))
for rel, o in DATA.items():
    for path, k, v in walk(o):
        bad = []
        if k == "policy_bias" and isinstance(v, dict):
            bad = [t for t in v if t not in POLICY]
        elif k in ("policy", "policies") and isinstance(v, list) and rel.startswith("structures/"):
            bad = [t for t in v if isinstance(t, str) and t not in POLICY]
        elif k == "policy_surfaces" and isinstance(v, dict):
            bad = [t for t in v if not t.startswith(("_", "doc")) and t not in POLICY]
        for t in bad:
            warn(f"L17: data/{rel} {P(path)}: policy tag {t} is not in cultures/_shared.json policy_tags")

# L18: judgement lives only in dialogue/deed_surfacing.json; L19: deed kinds used in data are contract DeedKinds with a row
for rel, o in DATA.items():
    if rel == "dialogue/deed_surfacing.json":
        continue
    for path, k, v in walk(o):
        if k == "judges" and isinstance(v, dict):
            err(f"L18: data/{rel} {P(path)}: trait-weight judges map outside dialogue/deed_surfacing.json judgement")
DEED_KINDS = []
if os.path.exists(contract_path):
    m = re.search(r"<!-- enum DeedKind -->\s*```\n(.*?)```", ctext, re.S)
    if not m:
        err("L19: SIM_CONTRACT.md: cannot find the DeedKind enum block (§10.1)")
    else:
        DEED_KINDS = [n for _, n in re.findall(r"(\d+)\s+([A-Z]\w+)", m.group(1))]
JUDGED = {d[5:] for d in ((DATA.get("dialogue/deed_surfacing.json") or {}).get("judgement", {}).get("deeds", {}))}
DEED_TOK = re.compile(r"\bdeed\.([A-Z][A-Za-z]+)\b")
deed_uses = set()
for rel, o in DATA.items():
    for path, k, v in walk(o):
        for s in ([v] if isinstance(v, str) else []) + ([k] if isinstance(k, str) else []):
            for d in DEED_TOK.findall(s):
                deed_uses.add((d, rel))
        if k in ("deed", "deeds", "deed_kind"):
            for x in (v if isinstance(v, list) else [v]):
                if isinstance(x, str) and re.fullmatch(r"[A-Z][A-Za-z]+", x):
                    deed_uses.add((x, rel))
for d, rel in sorted(deed_uses):
    if DEED_KINDS and d not in DEED_KINDS:
        err(f"L19: data/{rel}: deed kind {d} is not in SIM_CONTRACT §10.1 DeedKind")
    elif d not in JUDGED and d not in ("BuildingDamaged", "Death", "None"):
        err(f"L19: data/{rel}: deed kind {d} has no judgement row in dialogue/deed_surfacing.json")
for d in DEED_KINDS:
    if d not in JUDGED and d not in ("None", "BuildingDamaged", "Death"):
        warn(f"L19: DeedKind {d} has no judgement row in dialogue/deed_surfacing.json yet")
for d in sorted(JUDGED):
    if DEED_KINDS and d not in DEED_KINDS:
        err(f"L19: judgement row deed.{d} is not a contract DeedKind")

# L20: material keys = MatterSim.define_material keys; density < 25 g/cm3
MAT_KEYS = set()
msrc = os.path.join(ROOT, "gdx/src/matter_sim.cpp")
if os.path.exists(msrc):
    src = open(msrc, encoding="utf-8").read()
    a = src.find("int MatterSim::define_material")
    body = src[a:src.find("\n}\n", a)] if a >= 0 else ""
    MAT_KEYS = set(re.findall(r'(?:RD\(|d\.has\(|d\.get\()\s*"(\w+)"', body))
    MAT_KEYS |= set(re.findall(r'_resolve\(d,\s*"(\w+)"', src))
MAT_META = {"doc", "role_tags", "name", "id"}


def check_material(where, m):
    if not isinstance(m, dict):
        return
    for kk in m:
        if kk.startswith("_") or kk in MAT_META:
            continue
        if MAT_KEYS and kk not in MAT_KEYS:
            err(f"L20: {where}: key {kk} is not a MatterSim.define_material key")
    if isinstance(m.get("density"), (int, float)) and m["density"] >= 25:
        err(f"L20: {where}: density {m['density']} >= 25 g/cm3")


mm = (DATA.get("monsters/materials.json") or {}).get("materials", {})
for mid, m in (mm.items() if isinstance(mm, dict) else []):
    if not mid.startswith("_"):
        check_material(f"monsters/materials.json {mid}", m)
gm = DATA.get("magic/materials.json") or {}
for m in gm.get("materials", []) if isinstance(gm.get("materials"), list) else []:
    check_material(f"magic/materials.json {m.get('name')}", m)
for mid, m in (gm.get("requested_base_links") or {}).items():
    check_material(f"magic/materials.json requested_base_links.{mid}", m)
for m in (DATA.get("crafting/materials.json") or {}).get("materials", []):
    if isinstance(m, dict) and isinstance(m.get("matter"), dict):
        check_material(f"crafting/materials.json {m.get('id')} matter.props", m["matter"].get("props"))

# L21: weak/resist keys are substances, damage types or special tags, never weapon families; every species spawns
arch = DATA.get("monsters/archetypes.json") or {}
SUBST = set(knobs["magic.schools"].get("options", [])) | {"heat", "cold", "charge", "water", "earth", "rot", "sanctity", "mind", "air"}
DMG = {"cut", "pierce", "crush"}
SPECIAL = set(arch.get("special_weakness_tags", {}))
FAMILIES = {"blade", "heavy", "polearm", "short", "ranged", "unarmed", "blunt", "thrown"}
for rel in ("monsters/archetypes.json", "monsters/species.json"):
    for path, k, v in walk(DATA.get(rel) or {}):
        if k in ("weak", "resist") and isinstance(v, dict):
            for kk in v:
                if kk in FAMILIES:
                    err(f"L21: data/{rel} {P(path)}: {k} key {kk} is a weapon family")
                elif kk not in SUBST | DMG | SPECIAL and not kk.startswith("bane_"):
                    err(f"L21: data/{rel} {P(path)}: {k} key {kk} is not a substance, damage type or special tag")
species = set((DATA.get("monsters/species.json") or {}).get("species", {}))
spawned = {r.get("species") for r in (DATA.get("monsters/spawn_rows.json") or {}).get("rows", [])}
for rel, o in DATA.items():
    if rel.startswith(("biomes/", "world/region_biomes/")) and isinstance(o, dict):
        spawned |= {r.get("species") for r in o.get("monsters", []) if isinstance(r, dict)}
# one that a place laid out by hand fields by name (`fielded_by: "dungeons"`): it has to stand in that place's own roster
HAND_DIR = os.path.join(ROOT, "game", "scenes", "dungeon")
HAND = " ".join(open(os.path.join(HAND_DIR, f), encoding="utf-8").read() for f in sorted(os.listdir(HAND_DIR)) if f.endswith(".gd"))
HOUSED = {s for s, v in ((DATA.get("monsters/species.json") or {}).get("species", {})).items()
          if isinstance(v, dict) and v.get("fielded_by") == "dungeons" and f'"{s}"' in HAND}
# a lord of a hall lives in no land: a dungeon's plan fields it by its body (a creature file with a trophy)
LORDS = {s for s, v in ((DATA.get("monsters/species.json") or {}).get("species", {})).items()
         if isinstance(v, dict) and v.get("fielded_by") == "dungeons" and "trophy" in (DATA.get(f"creatures/{s}.json") or {})}
# a beast of the herds that stands and fights comes from the fauna's own row (`life.foe`), not from a lair
HERDS = {(k.get("life") or {}).get("foe") for rel, o in DATA.items() if rel.endswith("lands/fauna.json") and isinstance(o, dict)
         for k in (o.get("kinds") or {}).values() if isinstance(k, dict)}
for s in sorted(species - spawned - HOUSED - LORDS - HERDS):
    err(f"L21: species {s} has no biome monsters[] row and no monsters/spawn_rows.json row (never spawns)")

# L22-L24: text (theme grammar symbols)
SYMS = {}
for rel, o in DATA.items():
    if rel.startswith("themes/") and isinstance(o, dict) and isinstance(o.get("symbols"), dict):
        for s, forms in o["symbols"].items():
            SYMS.setdefault(s, []).extend(forms if isinstance(forms, list) else [forms])
TEMPLATE_IDS = set()
for rel in ("quests/story_templates.json", "quests/dark_templates.json"):
    for t in (DATA.get(rel) or {}).get("templates", []):
        if isinstance(t, dict) and t.get("id"):
            TEMPLATE_IDS.add(t["id"])
for s in sorted(SYMS):
    if s.startswith("request.beat.") and s[len("request.beat."):] not in TEMPLATE_IDS:
        warn(f"L22: symbol {s} names no quest template (story_templates / dark_templates); it falls back to text_templates")
for lad in (DATA.get("quests/clocks.json") or {}).get("ladders", []):
    for st in lad.get("stages", []):
        for surf in st.get("surfaces", []):
            if surf.startswith("request.") and surf not in SYMS:
                err(f"L22: clocks ladder {lad.get('id')}/{st.get('id')}: surface {surf} is not a grammar symbol")
            elif surf.startswith(("bark.", "rumour.")) and surf not in SYMS and not any(x.startswith(surf + ".") for x in SYMS):
                warn(f"L22: clocks ladder {lad.get('id')}/{st.get('id')}: surface {surf} has no grammar symbol yet")
DELEG = re.compile(r"^#([\w.]+)#$")


def n_forms(sym, depth=0):
    if depth > 6:
        return 0
    n = 0
    for f in SYMS.get(sym, []):
        t = f.get("t") if isinstance(f, dict) else f
        m = DELEG.match(t.strip()) if isinstance(t, str) else None
        n += n_forms(m.group(1), depth + 1) if m else 1
    return n


FLOOR = ["bark.guard.patrol", "bark.hawker", "bark.idle.merchant", "bark.idle.guard", "request.offer",
         "request.kind.shortage", "request.kind.feud", "request.kind.threat", "request.kind.debt", "request.kind.missing_person"]
for s in FLOOR:
    n = n_forms(s)
    if n < 8:
        err(f"L23: symbol {s} has {n} surface forms (fragment floor is 8, after #delegation#)")
TAGSET = set((DATA.get("dialogue/voice.json") or {}).get("tag_set", []))
for s, forms in SYMS.items():
    for f in forms:
        for tg in (f.get("tags", []) if isinstance(f, dict) else []):
            if TAGSET and tg not in TAGSET:
                err(f"L24: symbol {s}: voice tag {tg} is not in dialogue/voice.json tag_set")

# L25: cross-file consistency (defeat outcomes, situation kinds, theme packs)
for rel, o in DATA.items():
    if rel == "combat/defeat.json":
        continue
    for path, k, v in walk(o):
        if k == "defeat_outcomes" and isinstance(v, (dict, list)):
            err(f"L25: data/{rel} {P(path)}: defeat outcome table outside combat/defeat.json")
SIT_KINDS = []
if os.path.exists(contract_path):
    m = re.search(r"<!-- enum SituationKind -->\s*```\n(.*?)```", ctext, re.S)
    if not m:
        err("L25: SIM_CONTRACT.md: cannot find the SituationKind enum block (§6.11)")
    else:
        SIT_KINDS = [n for _, n in sorted((int(i), n) for i, n in re.findall(r"(\d+)\s+([a-z_]+)", m.group(1)))]
for row in (DATA.get("quests/situation_kinds.json") or {}).get("kinds", []):
    ci = row.get("core_index")
    if SIT_KINDS and (ci is None or ci >= len(SIT_KINDS) or SIT_KINDS[ci] != row.get("id")):
        err(f"L25: quests/situation_kinds.json {row.get('id')}: core_index {ci} does not match SIM_CONTRACT §6.11")
for rel, o in DATA.items():
    for path, k, v in walk(o):
        if k == "situation_kind" and isinstance(v, str) and SIT_KINDS and v not in SIT_KINDS:
            err(f"L25: data/{rel} {P(path)}: situation_kind {v} is not a contract kind")
        elif k == "situation" and isinstance(v, str) and SIT_KINDS:
            head = re.match(r"[a-z_]+", v)
            if head and "." not in v.split(" ")[0] and head.group(0) not in SIT_KINDS + ["none"]:
                warn(f"L25: data/{rel} {P(path)}: situation {v[:40]!r} does not start with a contract kind")
        if rel.startswith("themes/") and k in ("trait_means", "proportions"):
            err(f"L25: data/{rel} {P(path)}: {k} belongs in core data, not a theme pack")

# L26: knob references in data exist; L27: culture.enabled options = the people cultures
for rel, o in DATA.items():
    for path, k, v in walk(o):
        if k in ("knob", "rate_knob", "scale_knob", "knobs", "gate_knob"):
            for x in (v if isinstance(v, list) else [v]):
                if isinstance(x, str):
                    m = re.match(r"([a-z_]+\.[a-z_.]*[a-z_])", x)
                    if m and m.group(1) not in knobs and "<" not in x:
                        err(f"L26: data/{rel} {P(path)}: knob {m.group(1)} is not in schema.json")
cidx = DATA.get("cultures/_index.json") or {}
people = {fn[:-5] for fn in os.listdir(os.path.join(ROOT, "data/cultures")) if fn.endswith(".json") and not fn.startswith("_")}
people = {c for c in people if (DATA.get(f"cultures/{c}.json") or {}).get("kind", "people") == "people"}
if "culture.enabled" in knobs:
    opts = set(knobs["culture.enabled"].get("options", []))
    if opts != people:
        err(f"L27: culture.enabled options {sorted(opts ^ people)} differ from data/cultures people files")

# ---------------------------------------------------------------- code scan (raw RNG + unregistered streams)
CODE_DIRS = ["chronicle/src", "gdx/src/chronicle", "gdx/src/worldgen", "gdx/src/content", "game/sim", "game/worldgen", "game/content"]
RAW = re.compile(r"\b(randf|randi|randf_range|randi_range|std::rand|rand\(\))\b")
STREAM_CALL = re.compile(r'(?:rng\.stream|rng_stream|RngStream)\(\s*"([\w.]+)"')
scanned = 0
for d in CODE_DIRS:
    full = os.path.join(ROOT, d)
    if not os.path.isdir(full):
        continue
    for dp, _, fns in os.walk(full):
        for fn in fns:
            if not fn.endswith((".gd", ".cpp", ".h", ".hpp")):
                continue
            scanned += 1
            txt = open(os.path.join(dp, fn), encoding="utf-8", errors="replace").read()
            rel = os.path.relpath(os.path.join(dp, fn), ROOT)
            for m in RAW.finditer(txt):
                err(f"{rel}: raw {m.group(1)} in sim/worldgen/content code; use rng.stream(purpose)")
            for m in STREAM_CALL.finditer(txt):
                if m.group(1) not in streams:
                    err(f"{rel}: rng stream '{m.group(1)}' not registered in schema.json rng_streams")

print(f"knobs {len(knobs)}, streams {len(streams)} ({len(contract_enum)} contract Stream constants), rules {len(schema['rules'])}, presets {len(presets)}, "
      f"biomes {len(biome_ids)}, pois {len(pois)}, code files scanned {scanned}")
print(f"schema_version {schema['schema_version']}, data files {len(DATA)}, stream refs {n_stream_refs}, deed kinds {len(DEED_KINDS)} "
      f"({len(JUDGED)} judged), grammar symbols {len(SYMS)}, material keys {len(MAT_KEYS)}")
for m in warnings:
    print("WARN ", m)
for m in errors:
    print("ERROR", m)
print(f"{len(errors)} errors, {len(warnings)} warnings")
sys.exit(1 if errors else 0)
