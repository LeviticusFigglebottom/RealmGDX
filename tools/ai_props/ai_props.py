#!/usr/bin/env python3
"""Voxel models for the AI track: animals, carts, furniture, market goods and held tools.

Source of data/ai/voxel_props.json, which game/ai/models/ai_voxel_models.gd turns into meshes with the same
pieces the gear uses (VoxelVolume -> VoxelGear._volume_mesh -> RigBake.merge, one surface, rig_voxel.gdshader).
1 voxel = 1/16 m (docs/STYLE_RULES.md). Every model is sculpted in code, in whole voxels: aip_animals.py (with
aip_quadruped.py), aip_things.py, on the primitives in aip_sculpt.py. Animals come as pose frames (stand, walk_a,
walk_b, ...) that the game swaps, the way the bow swaps its three draw frames.

    python -I -B tools/ai_props/ai_props.py export            # writes data/ai/voxel_props.json
    python -I -B tools/ai_props/ai_props.py export --check    # CI: fails if the file is stale
    python -I -B tools/ai_props/ai_props.py check             # the rules in aip_check.py, on the file
    python -I -B tools/ai_props/ai_props.py render [OUT_DIR] [SHEET ...]  # preview sheets (needs Pillow);
                                                              # default docs/visual-audit/ai/props
    python -I -B tools/ai_props/ai_props.py sizes             # a Markdown table of sizes in voxels and metres

Frames: animals stand on y = 0, face +z, origin under the middle of the body. Held tools: origin = the fist,
+z out of the top of the fist (VoxelRig weapon frame). Furniture, goods and vehicles: origin on the ground under
the middle. Each model also carries `kind` and `stance` (what the checker holds it to); vehicles carry `markers`
(wheel hubs and the hitch, in voxels from the origin). `assemblies` lists the models that stand only together.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import aip_animals  # noqa: E402
import aip_check  # noqa: E402
import aip_fronts  # noqa: E402
import aip_homes  # noqa: E402
import aip_lair  # noqa: E402
import aip_mounts  # noqa: E402
import aip_places  # noqa: E402
import aip_prides  # noqa: E402
import aip_squares  # noqa: E402
import aip_stations  # noqa: E402
import aip_table  # noqa: E402
import aip_waystones  # noqa: E402
import aip_things  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "data", "ai", "voxel_props.json")
PREVIEWS = os.path.join(ROOT, "docs", "visual-audit", "ai", "props")
SURFACES = aip_check.SURFACES

# Preview sheets: (file, title, rows). A row is a model name, or (label, assembly name), or
# (label, [(model, (dx, dy, dz)), ...]) for a staged group.
SHEETS = [
    ("deer_hind", "Red deer hind (deer_*)", ["deer_stand", "deer_walk_a", "deer_walk_b", "deer_graze", "deer_run_a", "deer_run_b"]),
    ("stag", "Red deer stag (stag_*)", ["stag_stand", "stag_walk_a", "stag_walk_b", "stag_graze", "stag_run_a", "stag_run_b"]),
    ("wolf", "Wolf (wolf_*)", ["wolf_stand", "wolf_walk_a", "wolf_walk_b", "wolf_run_a", "wolf_run_b", "wolf_crouch", "wolf_lunge", "wolf_howl"]),
    ("boar", "Boar (boar_*)", ["boar_stand", "boar_walk_a", "boar_walk_b", "boar_root", "boar_run_a", "boar_run_b"]),
    ("fox", "Fox (fox_*)", ["fox_stand", "fox_walk_a", "fox_walk_b", "fox_run_a", "fox_run_b", "fox_sit"]),
    ("mule", "Mule (mule_*)", ["mule_stand", "mule_walk_a", "mule_walk_b", "mule_graze"]),
    ("mule_pack", "Pack mule (mule_pack_*)", ["mule_pack_stand", "mule_pack_walk_a", "mule_pack_walk_b"]),
    ("rabbit", "Rabbit (rabbit_*)", ["rabbit_sit", "rabbit_alert", "rabbit_hop", "rabbit_hop_b"]),
    ("songbird", "Songbird (bird_*)", ["bird_perch", "bird_peck", "bird_fly_a", "bird_fly_b"]),
    ("crow", "Crow (crow_*)", ["crow_perch", "crow_walk_a", "crow_walk_b", "crow_peck", "crow_fly_a", "crow_fly_b"]),
    ("cart", "Two-wheel cart (cart_body + 2 x cart_wheel)", [
        ("cart, wheels on", "cart"),
        ("cart in its shafts behind mule_stand (2.1 m, as road_traffic.gd places it)", [("cart_body", (0, 0, 0)), ("cart_wheel", (13, 8, 0)), ("cart_wheel", (-13, 8, 0)), ("mule_stand", (0, 0, 34))]),
        "cart_wheel"]),
    ("wagon", "Four-wheel wagon with canvas tilt (wagon_body + 2 x cart_wheel + 2 x wagon_wheel_front)", [("wagon, wheels on", "wagon"), "wagon_wheel_front"]),
    ("furniture", "Bench, trestle table, stool", ["bench", "table", "stool"]),
    ("goods", "Market crate, basket of goods, barrel", ["crate", "basket_goods", "barrel", "bedroll"]),
    ("goods_stall", "What lies on a stall of his own (TownStand)", ["grain_sack", "cloth_bolts", "iron_bars", "tool_box", "finery_box", "goods_cover"]),
    ("tools", "Held tools (origin = the fist, +z out of the fist)", ["hammer", "ladle", "broom", "basket", "lantern", "hoe", "scythe"]),
    ("tools_other", "Other held props the game asks for", ["tankard", "poker", "sack", "waster", "spear", "ledger", "pail", "staff"]),
    ("tools_small", "What people take out while the panel says so (SaidGestures)", ["knife_small", "carving", "flask", "cards", "candle", "morsel"]),
    # Grounded props for the re-hosted mechanics (aip_stations.py, docs/slice/props/README.md).
    ("st_sparring_ring", "Captain's tilting pell and drill ring (sparring_ring station)", ["sparring_ring"]),
    ("st_strongbox_council", "Guild practice strongbox and tripwire; retinue banner and map table", ["guild_strongbox", "war_council_table"]),
    ("st_trailhead_blind", "Hunter's spoor post (trailhead station); hunter's blind (tracking site)", ["hunters_trailhead", "hunters_blind"]),
    ("st_herbalist_glade", "Herbalist's glade: herb beds and drying rack (herbalist_glade site)", ["herbalist_glade"]),
    ("road_patrol_gear", "Road watch checkpoint: barrier, lantern pole, banner (road_patrol)", [
        ("checkpoint as placed (one merged mesh)", "@road_patrol"), "patrol_barrier", "patrol_lantern_pole", "patrol_banner"]),
    ("road_minstrel_gear", "Wandering minstrel's stop: stool, lute case, hat (wandering_minstrel)", [
        ("the stop as placed (one merged mesh)", "@wandering_minstrel"), "lute_case", "minstrel_hat"]),
    ("cart_raided", "Raided cart by the verge, and the escorted cart's pennant", [
        ("raided cart (cart_body_raided + cart_wheel + cart_wheel_broken)", "cart_raided"),
        ("escorted cart (cart + cart_pennant on the front right stave)", "cart_escorted"), "cart_pennant"]),
    # The rider's horse and Harrow's Stable (aip_mounts.py, docs/slice/prod-mount/README.md).
    ("horse", "Bramble, the bay riding mare (horse_*)", ["horse_stand", "horse_walk_a", "horse_walk_b", "horse_trot_a", "horse_trot_b",
                                                       "horse_canter_a", "horse_canter_b", "horse_run_a", "horse_run_b", "horse_graze"]),
    ("st_stable", "Harrow's Stable: two stalls, trough, hitching rail (belorgard_stable)", ["stable"]),
    # The valley's waystones as standing stones (aip_waystones.py, docs/slice/polish-r4/README.md).
    ("waystones", "Waystones: guild, cathedral, wayfarers, assize, physick (ValleyWaystoneStones)", sorted(aip_waystones.WAYSTONES)),
    # What the cloud lanes placed with plain boxes (aip_places.py, lane play-review).
    *aip_places.SHEETS,
    # What a square holds because of the world it lies in (aip_squares.py, cloud PR).
    *aip_squares.SHEETS,
    # The land about a great dragon (aip_lair.py, cloud DB).
    *aip_lair.SHEETS,
    # The one thing each town is proud of (aip_prides.py, cloud CT).
    *aip_prides.SHEETS,
    # What stands before a business's door: its sign and its front (aip_fronts.py, cloud CT).
    *aip_fronts.SHEETS,
    # What a home has of its people (aip_homes.py, cloud CT).
    *aip_homes.SHEETS,
]
LINEUP = ["songbird:bird_perch", "crow:crow_perch", "rabbit:rabbit_sit", "fox:fox_stand", "wolf:wolf_stand", "boar:boar_stand",
          "hind:deer_stand", "stag:stag_stand", "mule:mule_stand", "pack mule:mule_pack_stand", "stool:stool", "bench:bench",
          "table:table", "barrel:barrel", "crate:crate", "basket:basket_goods", "cart:@cart", "wagon:@wagon"]


def build_all():
    models = {}
    models.update(aip_animals.build())
    models.update(aip_things.build())
    models.update(aip_stations.build())
    models.update(aip_places.build())
    models.update(aip_squares.build())
    models.update(aip_lair.build())
    models.update(aip_prides.build())
    models.update(aip_fronts.build())
    models.update(aip_table.build())
    models.update(aip_homes.build())
    models.update(aip_mounts.build())
    models.update(aip_waystones.build())
    return models


def all_assemblies():
    out = dict(aip_things.ASSEMBLIES)
    out.update(aip_stations.ASSEMBLIES)
    out.update(aip_waystones.ASSEMBLIES)
    return out


def all_placed():
    out = dict(aip_stations.PLACED)
    out.update(aip_waystones.PLACED)
    out.update(aip_mounts.PLACED)
    return out


def export_doc():
    models = build_all()
    return {
        "schema": "realm-ai/1",
        "id": "voxel_props",
        "version": 2,
        "doc": "Generated by tools/ai_props/ai_props.py (never edit by hand): animals in pose frames, carts and wheels, furniture, market goods and held tools as voxel lists at 1/16 m, or at the model's own voxel_m (worked tools, 1/64 m). game/ai/models/ai_voxel_models.gd meshes them with VoxelGear's volume mesher and RigBake (one surface, rig_voxel.gdshader). voxels = [x, y, z, material index]; origin = the model's own zero in volume coordinates; kind and stance are what tools/ai_props/aip_check.py holds the model to; markers (vehicles) and assemblies are in voxels from the origin.",
        "voxel_m": 0.0625,
        "surfaces": list(SURFACES),
        "assemblies": {name: [{"model": m, "at": list(at)} for (m, at) in parts] for name, parts in sorted(all_assemblies().items())},
        "placed": {name: [{"model": m, "at": list(at), "turn": q} for (m, at, q) in parts] for name, parts in sorted(all_placed().items())},
        "models": {k: _packed(models[k].export()) for k in sorted(models)},
    }


RUNS_OVER = 5000        # a model with more voxels than this ships as runs along x: [x, y, z, material, length]


def _packed(m):
    """Big models as runs along x under "runs" (a sixth of the size); the rest keep their plain "voxels"."""
    if len(m["voxels"]) <= RUNS_OVER:
        return m
    runs = []
    for x, y, z, k in sorted(m["voxels"], key=lambda v: (v[1], v[2], v[0])):
        r = runs[-1] if runs else None
        if r and r[1] == y and r[2] == z and r[3] == k and r[0] + r[4] == x:
            r[4] += 1
        else:
            runs.append([x, y, z, k, 1])
    out = {key: val for key, val in m.items() if key != "voxels"}
    out["runs"] = runs
    return out


def unpacked(doc):
    """The document with every model's runs written out as voxels, as the checker and the renderer read them."""
    for m in doc["models"].values():
        if "runs" in m:
            m["voxels"] = sorted([x + i, y, z, k] for x, y, z, k, n in m.pop("runs") for i in range(n))
    return doc


def dump(doc):
    lines = ["{"]
    for k in [k for k in doc if k != "models"]:
        lines.append("  %s: %s," % (json.dumps(k), json.dumps(doc[k])))
    lines.append('  "models": {')
    names = list(doc["models"])
    for i, n in enumerate(names):
        lines.append("    %s: %s%s" % (json.dumps(n), json.dumps(doc["models"][n], separators=(",", ":")), "," if i < len(names) - 1 else ""))
    lines.append("  }")
    lines.append("}")
    return "\n".join(lines) + "\n"


def load(path=OUT):
    with open(path, encoding="utf-8") as f:
        return unpacked(json.load(f))


def check(doc=None):
    """The checker's findings on the shipped file (or on `doc`) as plain lines."""
    return ["%s: [%s] %s" % r for r in aip_check.check(unpacked(doc) if doc is not None else load())]


def _row_model(doc, row):
    import aip_render
    if isinstance(row, str):
        return row, doc["models"][row]
    label, what = row
    if isinstance(what, str) and what.startswith("@"):
        return label, aip_render.place(placed_parts(doc, what[1:]))
    parts = [(p["model"], tuple(p["at"])) for p in doc["assemblies"][what]] if isinstance(what, str) else what
    return label, aip_render.place([(doc["models"][m], at) for (m, at) in parts])


def placed_parts(doc, name):
    """A placed prop's models as [(model dict, (dx, dy, dz))], each turned by its quarter turns about y."""
    import aip_render
    out = []
    for p in doc["placed"][name]:
        m = p["model"]
        if m.startswith("@"):
            model = aip_render.place([(doc["models"][a["model"]], tuple(a["at"])) for a in doc["assemblies"][m[1:]]])
        else:
            model = doc["models"][m]
        out.append((aip_render.turn(model, int(p.get("turn", 0))), tuple(p["at"])))
    return out


def render(out_dir=PREVIEWS, doc=None, only=None):
    import aip_render
    doc = doc or load()
    gg = aip_render._gear_grids()
    paths = []
    for (fname, title, rows) in SHEETS:
        if only and fname not in only:
            continue
        built = []
        for i, row in enumerate(rows):
            label, model = _row_model(doc, row)
            big = max(model["size"])
            scale = 14 if big <= 14 else (9 if big <= 26 else (7 if big <= 44 else 4))
            held = isinstance(row, str) and doc["models"][row].get("stance") == "held"
            scale = min(scale, max(2, 360 // max(1, big)))                    # big stations stay on a small sheet
            sz = model["size"]
            label = "%s   %d x %d x %d voxels" % (label, sz[0], sz[1], sz[2])
            built.append((label, aip_render.triptych(model, scale, on_ground=not held, with_person=(i == 0 or big > 44) and "voxel_m" not in model, gg=gg)))
        paths.append(aip_render.sheet(title, built, os.path.join(out_dir, fname + ".png"), "front, side, three-quarter; the grey figure is a 26-voxel (1.63 m) person"))
    if only and "lineup" not in only:
        return paths
    line = []
    for ent in LINEUP:
        label, name = ent.split(":")
        line.append((label, _row_model(doc, ("", name[1:]))[1] if name.startswith("@") else doc["models"][name]))
    paths.append(aip_render.lineup(line, os.path.join(out_dir, "lineup.png")))
    return paths


def sizes(doc=None):
    doc = doc or load()
    lines = ["| Model | Voxels (x across, y up, z along) | Metres | Voxel count | Colours |", "|---|---|---|---|---|"]
    for name, m in doc["models"].items():
        s = m["size"]
        lines.append("| `%s` | %d x %d x %d | %.2f x %.2f x %.2f | %d | %d |" % (name, s[0], s[1], s[2], *[v * m.get("voxel_m", 0.0625) for v in s], len(m["voxels"]), len(m["materials"])))
    return "\n".join(lines)


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    cmd = argv[0] if argv else "check"
    if cmd == "export":
        text = dump(export_doc())
        n = len(json.loads(text)["models"])
        if "--check" in argv:
            cur = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
            if cur.replace("\r\n", "\n") != text:
                print("ai_props: %s is stale; run `ai_props.py export`" % os.path.relpath(OUT, ROOT))
                return 1
            print("ai_props: export up to date (%d models)" % n)
            return 0
        with open(OUT, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print("ai_props: wrote %s (%d models)" % (os.path.relpath(OUT, ROOT), n))
        return 0
    if cmd == "check":
        doc = load()
        errs = check(doc)
        for e in errs:
            print("ERROR " + e)
        print("ai_props: %d models, %d assemblies, %d errors" % (len(doc["models"]), len(doc.get("assemblies", {})), len(errs)))
        return 1 if errs else 0
    if cmd == "render":
        for p in render(argv[1] if len(argv) > 1 else PREVIEWS, only=set(argv[2:]) or None):
            print(os.path.relpath(p, ROOT))
        return 0
    if cmd == "sizes":
        print(sizes())
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
