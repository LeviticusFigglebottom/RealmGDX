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
for m in warnings:
    print("WARN ", m)
for m in errors:
    print("ERROR", m)
print(f"{len(errors)} errors, {len(warnings)} warnings")
sys.exit(1 if errors else 0)
