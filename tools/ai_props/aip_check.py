"""Rules every model in data/ai/voxel_props.json must pass (pure Python, no dependencies).

check(doc) returns a list of (model, rule, message). Rules:
  shape      size, origin, voxel and material fields are well formed; voxels are inside the box, none twice; the
             box is tight
  bounds     the box fits the limit for the model's kind
  palette    1 to 16 materials, each used, named once, a known surface, a #rrggbb colour that is not toy-bright
             (chroma at most MAX_CHROMA unless it glows); at most MAX_GLOW glow voxels
  connected  one face-connected piece (edge or corner contact does not count)
  crumbs     no separate piece of CRUMB voxels or fewer (reported apart from `connected` so the fix is plain)
  ground     by stance: 'ground', 'feet' and 'stride' models have their lowest voxel on y = 0; 'ground' and
             'feet' (things at rest) also have their centre of mass over what touches the ground; 'feet' needs
             two separate footprints (four for *_stand); 'stride' is a frame caught mid-step, one foot down is
             enough; 'air' models are on the ground or clear of it, never under it; 'held' models contain
             their grip
  frames     every animal has its idle frame and two cycle frames, and its frames stay near the idle's volume
  required   the models the valley needs are all present
  assembly   models that stand only together (cart and wheels) form one piece that rests on y = 0
  placed     every grounded prop the game places (the `placed` table: models merged into one mesh) names
             known models or assemblies, with whole-voxel offsets on the ground and quarter turns; a part that does
             not stand on the ground itself rests on the model its `rests_on` names, placed at the same offset and
             turn (the still's copper in fine cells on its furnace)
"""
from aip_sculpt import FACES, components

SURFACES = ("MATTE", "LEAF", "STONE", "WOOD", "METAL", "GLASS", "SOIL", "CLOTH", "SKIN")
KINDS = ("animal", "mount", "vehicle", "part", "furniture", "goods", "held", "station")
STANCES = ("ground", "feet", "stride", "air", "held", "part")
MAX_SIZE = {"animal": (20, 48, 48), "mount": (20, 48, 60), "vehicle": (32, 48, 96), "part": (8, 20, 20), "furniture": (40, 20, 40),
            "goods": (16, 16, 16), "held": (9, 16, 40),
            "station": (96, 64, 96)}
MAX_MATERIALS = 16
MAX_GLOW = 12
MAX_CHROMA = 0.45
CRUMB = 4
FRAME_VOLUME = 0.40           # a frame may differ from its idle frame by this share of the voxel count

# family -> (idle frame, the two cycle frames, other frames the game asks for by name)
ANIMALS = {
    "deer": ("stand", ("walk_a", "walk_b"), ("graze", "run_a", "run_b")),
    "stag": ("stand", ("walk_a", "walk_b"), ("graze", "run_a", "run_b")),
    "wolf": ("stand", ("walk_a", "walk_b"), ("run_a", "run_b", "crouch", "lunge", "howl")),
    "boar": ("stand", ("walk_a", "walk_b"), ("root", "run_a", "run_b")),
    "fox": ("stand", ("walk_a", "walk_b"), ("run_a", "run_b", "sit")),
    "mule": ("stand", ("walk_a", "walk_b"), ("graze",)),
    "mule_pack": ("stand", ("walk_a", "walk_b"), ()),
    "rabbit": ("sit", ("hop", "hop_b"), ("alert",)),
    "bird": ("perch", ("fly_a", "fly_b"), ("peck",)),
    "crow": ("perch", ("walk_a", "walk_b"), ("fly_a", "fly_b", "peck")),
    # lane prod-mount: the rider's horse (kind "mount": a saddled horse at full gallop is longer than any wild animal)
    "horse": ("stand", ("walk_a", "walk_b"), ("trot_a", "trot_b", "canter_a", "canter_b", "run_a", "run_b", "graze")),
}
REQUIRED = ("cart_body", "cart_wheel", "wagon_body", "wagon_wheel_front", "bench", "table", "stool", "crate",
            "basket_goods", "barrel", "hammer", "ladle", "broom", "basket", "lantern", "hoe", "scythe",
            # asked for by name in game/ai and data/ai (schedules, road traffic, encounters)
            "tankard", "poker", "sack", "waster", "spear", "ledger", "pail", "staff")


def family_of(name):
    """('wolf', 'run_a') for 'wolf_run_a'; (None, None) when the name is not an animal frame."""
    for fam in sorted(ANIMALS, key=len, reverse=True):
        if name.startswith(fam + "_"):
            return fam, name[len(fam) + 1:]
    return None, None


def chroma(hexcol):
    rgb = [int(hexcol[i:i + 2], 16) / 255.0 for i in (1, 3, 5)]
    return max(rgb) - min(rgb)


def _is_hex(c):
    return isinstance(c, str) and len(c) == 7 and c[0] == "#" and all(ch in "0123456789abcdefABCDEF" for ch in c[1:])


def cells_of(model):
    return {(v[0], v[1], v[2]) for v in model["voxels"]}


def check_model(name, m):
    out = []

    def bad(rule, msg):
        out.append((name, rule, msg))

    # ---- shape
    size = m.get("size")
    origin = m.get("origin")
    mats = m.get("materials")
    vox = m.get("voxels")
    if not (isinstance(size, list) and len(size) == 3 and all(isinstance(v, int) and v >= 1 for v in size)):
        bad("shape", "size must be three whole numbers of at least 1")
        return out
    if not (isinstance(origin, list) and len(origin) == 3 and all(isinstance(v, int) for v in origin)):
        bad("shape", "origin must be three whole numbers")
        return out
    if not (isinstance(mats, list) and isinstance(vox, list) and vox):
        bad("shape", "materials and voxels must be lists, and the model must have voxels")
        return out
    kind = m.get("kind")
    stance = m.get("stance")
    if kind not in KINDS:
        bad("shape", "kind %r is not one of %s" % (kind, ", ".join(KINDS)))
    if stance not in STANCES:
        bad("shape", "stance %r is not one of %s" % (stance, ", ".join(STANCES)))
    seen = set()
    used = set()
    broken = False
    for v in vox:
        if not (isinstance(v, list) and len(v) == 4 and all(isinstance(c, int) for c in v)):
            bad("shape", "voxel %r is not [x, y, z, material]" % (v,))
            broken = True
            break
        k = (v[0], v[1], v[2])
        if any(k[i] < 0 or k[i] >= size[i] for i in range(3)):
            bad("shape", "voxel %s is outside the %s box" % (list(k), size))
            broken = True
        if k in seen:
            bad("shape", "voxel %s is listed twice" % (list(k),))
            broken = True
        seen.add(k)
        if not 0 <= v[3] < len(mats):
            bad("shape", "voxel %s uses material %d of %d" % (list(k), v[3], len(mats)))
            broken = True
        used.add(v[3])
    if broken:
        return out
    for i in range(3):
        if min(k[i] for k in seen) != 0 or max(k[i] for k in seen) != size[i] - 1:
            bad("shape", "the box is not tight on axis %s" % "xyz"[i])

    # ---- bounds
    if kind in MAX_SIZE:
        lim = MAX_SIZE[kind]
        if any(size[i] > lim[i] for i in range(3)):
            bad("bounds", "size %s is over the %s limit %s" % (size, kind, list(lim)))

    # ---- palette
    if not 1 <= len(mats) <= MAX_MATERIALS:
        bad("palette", "%d materials (1 to %d)" % (len(mats), MAX_MATERIALS))
    names = set()
    for i, mat in enumerate(mats):
        if not isinstance(mat, dict) or not isinstance(mat.get("name"), str):
            bad("palette", "material %d has no name" % i)
            continue
        if mat["name"] in names:
            bad("palette", "material name %s is used twice" % mat["name"])
        names.add(mat["name"])
        if mat.get("surface") not in SURFACES:
            bad("palette", "%s: surface %r is unknown" % (mat["name"], mat.get("surface")))
        if not _is_hex(mat.get("color")):
            bad("palette", "%s: colour %r is not #rrggbb" % (mat["name"], mat.get("color")))
        elif not mat.get("glow") and chroma(mat["color"]) > MAX_CHROMA:
            bad("palette", "%s: colour %s is too bright (chroma %.2f, at most %.2f)" % (mat["name"], mat["color"], chroma(mat["color"]), MAX_CHROMA))
        if not isinstance(mat.get("glow"), bool):
            bad("palette", "%s: glow must be true or false" % mat["name"])
        if i not in used:
            bad("palette", "%s is never used" % mat["name"])
    glow = sum(1 for v in vox if isinstance(mats[v[3]], dict) and mats[v[3]].get("glow") is True)
    if glow > MAX_GLOW:
        bad("palette", "%d glow voxels (at most %d)" % (glow, MAX_GLOW))

    # ---- connected, crumbs
    parts = components(seen)
    crumbs = [p for p in parts[1:] if len(p) <= CRUMB]
    loose = [p for p in parts[1:] if len(p) > CRUMB]
    if crumbs:
        bad("crumbs", "%d loose piece(s) of %d voxels or fewer, e.g. at %s" % (len(crumbs), CRUMB, list(min(crumbs[0]))))
    if loose:
        bad("connected", "%d detached piece(s); the largest has %d voxels, e.g. at %s" % (len(loose), len(loose[0]), list(min(loose[0]))))

    # ---- ground
    oy = origin[1]
    if stance in ("ground", "feet", "stride"):
        if oy != 0:
            bad("ground", "the lowest voxel is %d above y = 0" % -oy if oy < 0 else "the model reaches %d below y = 0" % oy)
        else:
            base = [(k[0], k[2]) for k in seen if k[1] == 0]
            cx = sum(k[0] + 0.5 for k in seen) / len(seen)
            cz = sum(k[2] + 0.5 for k in seen) / len(seen)
            if stance != "stride" and not (min(b[0] for b in base) - 1 <= cx <= max(b[0] for b in base) + 2 and min(b[1] for b in base) - 1 <= cz <= max(b[1] for b in base) + 2):
                bad("ground", "the centre of mass is not over what touches the ground (it would fall over)")
            if not (0 <= origin[0] < size[0] and 0 <= origin[2] < size[2]):
                bad("ground", "the origin is outside the footprint")
            if stance == "feet":
                prints = components({(b[0], 0, b[1]) for b in base}, FACES)
                need = 4 if name.endswith("_stand") else 2
                if len(prints) < need:
                    bad("ground", "%d footprint(s) on the ground, %d needed" % (len(prints), need))
    elif stance == "air":
        if oy > 0:
            bad("ground", "the model reaches %d below y = 0" % oy)
    elif stance == "held":
        if not all(-2 <= origin[i] < size[i] + 2 for i in range(3)):
            bad("ground", "the grip (origin) is away from the tool")
    return out


def check_frames(models):
    out = []
    for fam, (idle, cycle, others) in ANIMALS.items():
        have = {family_of(n)[1] for n in models if family_of(n)[0] == fam}
        for f in (idle,) + tuple(cycle) + tuple(others):
            if f not in have:
                out.append(("%s_%s" % (fam, f), "frames", "missing (the %s needs %s, %s and %s)" % (fam, idle, cycle[0], cycle[1])))
        base = models.get("%s_%s" % (fam, idle))
        if not base:
            continue
        n0 = len(base["voxels"])
        for f in sorted(have):
            n = len(models["%s_%s" % (fam, f)]["voxels"])
            if abs(n - n0) > n0 * FRAME_VOLUME:
                out.append(("%s_%s" % (fam, f), "frames", "%d voxels against %d in %s_%s (more than %d%% apart)" % (n, n0, fam, idle, int(FRAME_VOLUME * 100))))
    for name in REQUIRED:
        if name not in models:
            out.append((name, "required", "missing"))
    for name in models:
        if models[name].get("kind") == "animal" and family_of(name)[0] is None:
            out.append((name, "frames", "an animal frame of no known family"))
    return out


def assemble(models, parts):
    """The cells of several models put together: parts = [{'model': name, 'at': [x, y, z]}]."""
    cells = set()
    for p in parts:
        m = models[p["model"]]
        o = m["origin"]
        at = p["at"]
        for v in m["voxels"]:
            cells.add((v[0] - o[0] + at[0], v[1] - o[1] + at[1], v[2] - o[2] + at[2]))
    return cells


def check_assemblies(doc):
    out = []
    models = doc.get("models", {})
    for name, parts in doc.get("assemblies", {}).items():
        missing = [p.get("model") for p in parts if p.get("model") not in models]
        if missing:
            out.append((name, "assembly", "unknown part(s): %s" % ", ".join(map(str, missing))))
            continue
        cells = assemble(models, parts)
        low = min(k[1] for k in cells)
        if low != 0:
            out.append((name, "assembly", "rests %d %s y = 0" % (abs(low), "above" if low > 0 else "below")))
        pieces = components(cells)
        if len(pieces) > 1:
            out.append((name, "assembly", "%d separate pieces when put together" % len(pieces)))
    for name, m in models.items():
        if m.get("stance") == "part" and not any(p.get("model") == name for parts in doc.get("assemblies", {}).values() for p in parts):
            out.append((name, "assembly", "a part that no assembly uses"))
    return out


def check_placed(doc):
    out = []
    models = doc.get("models", {})
    asm = doc.get("assemblies", {})
    placed = doc.get("placed", {})
    if not isinstance(placed, dict):
        return [("(document)", "placed", "placed must be a table of prop name -> parts")]
    for name, parts in placed.items():
        if not isinstance(parts, list) or not parts:
            out.append((name, "placed", "no parts"))
            continue
        for p in parts:
            m = p.get("model") if isinstance(p, dict) else None
            at = p.get("at") if isinstance(p, dict) else None
            known = isinstance(m, str) and ((m.startswith("@") and m[1:] in asm) or m in models)
            if not known:
                out.append((name, "placed", "unknown model or assembly %r" % (m,)))
                continue
            if not (isinstance(at, list) and len(at) == 3 and all(isinstance(v, int) for v in at)) or at[1] != 0:
                out.append((name, "placed", "%s: offset %r must be whole voxels on the ground (y = 0)" % (m, at)))
            if not isinstance(p.get("turn", 0), int):
                out.append((name, "placed", "%s: turn must be whole quarter turns" % m))
            rests = models[m].get("rests_on") if not m.startswith("@") else None
            on_base = rests is not None and any(isinstance(q, dict) and q.get("model") == rests and q.get("at") == at and q.get("turn", 0) == p.get("turn", 0) for q in parts)
            if not m.startswith("@") and models[m].get("stance") not in ("ground",) and not on_base:
                out.append((name, "placed", "%s stands %r; a placed prop part must stand on the ground (or rest on its `rests_on` model placed with it)" % (m, models[m].get("stance"))))
    return out


def check(doc):
    out = []
    models = doc.get("models")
    if not isinstance(models, dict) or not models:
        return [("(document)", "shape", "no models")]
    if doc.get("voxel_m") != 0.0625:
        out.append(("(document)", "shape", "voxel_m must be 0.0625 (1/16 m)"))
    for name in sorted(models):
        out.extend(check_model(name, models[name]))
    if not any(r[1] == "shape" for r in out):
        out.extend(check_frames(models))
        out.extend(check_assemblies(doc))
        out.extend(check_placed(doc))
    return out
