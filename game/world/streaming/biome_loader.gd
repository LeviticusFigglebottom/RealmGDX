class_name BiomeLoader
extends RefCounted
## Loads canonical `data/biomes/<id>.json` definitions via Step 0 `DataRoot` into `TerrainStreamer`
## biome dictionaries and registers every material they reference on a `VoxelWorld`.
##
## Global material ID layout (stable, deterministic):
##   1. Canonical `VoxelPalette(&"overworld")` entries first (IDs match overworld palette IDs 1:1).
##   2. Lazily registered `_shared_palette.json` groups on first reference.
##   3. Lazily registered supplementary canonical `VoxelPalette` kits (`dungeon`, `matter`, `town`,
##      `cottage`) when biomes reference subterranean/volcanic/corrupt/wetland groups (e.g. `ddirt`,
##      `drock`, `fungus`, `ash`, `char`, `basalt`, `corrupt`, `silt`).
##   4. Biome-local groups registered as `"<biome>.<group>"` (BIOMES.md naming rule 7).
##
## Unsupported flora ops (not yet built in native C++ `sm::FloraDef`) and seasonal/context-only
## ground cover are recorded in `skipped`; unresolved palette groups are recorded in both `skipped`
## and `missing_groups`.

const OPS := {
	"oak": "oak",
	"birch": "birch",
	"pine": "pine",
	"bush": "bush",
	"fern": "fern",
	"boulder": "boulder",
	"stump": "stump",
	"dead": "stump",
}
const TRUNK := {
	"oak": "bark",
	"birch": "birch",
	"pine": "pinebark",
	"bush": "bush",
	"fern": "fern",
	"stump": "bark",
	"dead": "deadwood",
	"boulder": "stone",
}
const LEAF := {
	"oak": "oakleaf",
	"birch": "birchleaf",
	"pine": "pine",
	"bush": "bush",
	"fern": "fern",
	"stump": "bark",
	"dead": "deadwood",
	"boulder": "stone",
}
const COVER_OK := ["flat", "north_faces", "canopy_gaps", "gullies"]
const TALL_COVER_GROUPS := ["tuft", "fern", "reed", "wheat"]
const MID_COVER_GROUPS := ["flower", "buttercup", "clover", "bluebell"]
const SUPPLEMENTARY_KITS: Array[StringName] = [&"dungeon", &"matter", &"town", &"cottage"]

var groups: Dictionary = {}             # name -> [first_id, count]
var next_id: int = 1
var skipped: Array[String] = []
var missing_groups: Array[String] = []
var world: VoxelWorld = null
var data_dir: String = ""
var colors: Dictionary = {}             # id -> linear Color (far-field tint)

var _shared: Dictionary = {}
var _extra_pal: Dictionary = {}         # group_name -> Array of [Color linear, sway, glow, surface]
var _index_entries: Array[Dictionary] = []


func _init(w: VoxelWorld = null, dir: String = "") -> void:
	world = w
	var trimmed := dir.strip_edges()
	data_dir = trimmed.simplify_path() if trimmed != "" else DataRoot.biomes_dir()

	# 1. Canonical overworld VoxelPalette: preserves 1:1 ID parity with VoxelPalette(&"overworld").
	var pal := VoxelPalette.new(&"overworld")
	for i in range(1, pal._entries.size()):
		var e: Array = pal._entries[i]
		if world != null:
			world.set_material(i, e[0], float(e[1]), bool(e[2]), float(e[3]))
		colors[i] = e[0]
	next_id = pal._entries.size()
	for g in pal.groups:
		var ids: Array = pal.groups[g]
		if not ids.is_empty():
			groups[String(g)] = [int(ids[0]), ids.size()]

	# 2. Index supplementary canonical VoxelPalette kits for lazy resolution (ZERO hardcoded hexes).
	for kit: StringName in SUPPLEMENTARY_KITS:
		var kp := VoxelPalette.new(kit)
		for g in kp.groups:
			var gname := String(g)
			if groups.has(gname) or _extra_pal.has(gname):
				continue
			var entries: Array = []
			for raw_id in (kp.groups[g] as Array):
				var pid := int(raw_id)
				if pid > 0 and pid < kp._entries.size():
					entries.append((kp._entries[pid] as Array).duplicate())
			if not entries.is_empty():
				_extra_pal[gname] = entries

	# 3. Shared palette and canonical biome index via resolved biomes dir (DataRoot by default).
	var sp: Dictionary = _json("_shared_palette.json")
	var raw_shared: Variant = sp.get("groups", {})
	if raw_shared is Dictionary:
		_shared = raw_shared
	_load_index()


## Returns canonical biome IDs from `_index.json` without needing a VoxelWorld instance.
static func canonical_biome_ids(dir: String = "", include_underground: bool = true, include_overlays: bool = true) -> PackedStringArray:
	var base := dir.strip_edges().simplify_path() if dir.strip_edges() != "" else DataRoot.biomes_dir()
	var d := _read_json_file(base.path_join("_index.json"))
	var out := PackedStringArray()
	var entries: Variant = d.get("biomes", [])
	if entries is Array:
		for item in (entries as Array):
			if not (item is Dictionary):
				continue
			var ed: Dictionary = item
			var id := String(ed.get("id", "")).strip_edges()
			if id == "":
				continue
			if not include_underground and String(ed.get("layer", "surface")) != "surface":
				continue
			if not include_overlays and bool(ed.get("overlay", false)):
				continue
			out.append(id)
	return out


static func _read_json_file(abs_or_res_path: String) -> Dictionary:
	var layered := DataPacks.overlaid_rel(abs_or_res_path)
	if layered != "":
		# Layered read (docs/prod/packs/DESIGN.md): a theme override or a data pack touches this file.
		var merged: Variant = DataPacks.load_json(layered)
		return merged if merged is Dictionary else {}
	if not FileAccess.file_exists(abs_or_res_path):
		return {}
	var raw := FileAccess.get_file_as_string(abs_or_res_path)
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return {}
	return parser.data if parser.data is Dictionary else {}


func _json(file_name: String) -> Dictionary:
	return _read_json_file(data_dir.path_join(file_name))


func _load_index() -> void:
	_index_entries.clear()
	var idx := _json("_index.json")
	var raw_biomes: Variant = idx.get("biomes", [])
	if raw_biomes is Array:
		for item in (raw_biomes as Array):
			if item is Dictionary:
				_index_entries.append((item as Dictionary).duplicate(true))


func index_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in _index_entries:
		out.append(entry.duplicate(true))
	return out


func list_biome_ids(include_underground: bool = true, include_overlays: bool = true) -> PackedStringArray:
	var out := PackedStringArray()
	for entry: Dictionary in _index_entries:
		var id := String(entry.get("id", "")).strip_edges()
		if id == "":
			continue
		if not include_underground and String(entry.get("layer", "surface")) != "surface":
			continue
		if not include_overlays and bool(entry.get("overlay", false)):
			continue
		out.append(id)
	return out


func has_biome(id: String) -> bool:
	var clean := id.strip_edges()
	return clean != "" and DataPacks.file_exists(data_dir.path_join(clean + ".json"))


func _register(name: String, g: Dictionary) -> Array:
	var surf: int = VoxelPalette.Surface.MATTE
	var sname := String(g.get("surface", "MATTE"))
	if VoxelPalette.Surface.has(sname):
		surf = int(VoxelPalette.Surface[sname])
	var hexes: Array = g.get("hex", [])
	var sway := float(g.get("sway", 0.0))
	var glow := bool(g.get("glow", false))
	var first := next_id
	var count := 0
	for h in hexes:
		var hs := String(h).strip_edges()
		if not Color.html_is_valid(hs):
			continue
		var lin := Color.html(hs).srgb_to_linear()
		if world != null:
			world.set_material(next_id, lin, sway, glow, float(surf))
		colors[next_id] = lin
		next_id += 1
		count += 1
	if count == 0:
		return groups.get("stone", [1, 1])
	groups[name] = [first, count]
	return groups[name]


func _register_palette_entries(name: String, entries: Array) -> Array:
	var first := next_id
	var count := 0
	for item in entries:
		if not (item is Array) or (item as Array).size() < 4:
			continue
		var e: Array = item
		var lin: Color = e[0]
		if world != null:
			world.set_material(next_id, lin, float(e[1]), bool(e[2]), float(e[3]))
		colors[next_id] = lin
		next_id += 1
		count += 1
	if count == 0:
		return groups.get("stone", [1, 1])
	groups[name] = [first, count]
	return groups[name]


## Resolves palette group IDs `[first_id, count]` for a biome:
## biome-local first, then already-registered groups (overworld palette), then `_shared_palette.json`,
## then supplementary canonical `VoxelPalette` kits (`dungeon`, `matter`, `town`, `cottage`).
func resolve(biome: Dictionary, name: String) -> Array:
	var pal_dict: Dictionary = biome.get("palette", {})
	var local: Dictionary = pal_dict.get("groups", {})
	var bid := String(biome.get("id", ""))
	if local.has(name):
		var key := bid + "." + name
		return groups[key] if groups.has(key) else _register(key, local[name])
	if groups.has(name):
		return groups[name]
	if _shared.has(name):
		return _register(name, _shared[name])
	if _extra_pal.has(name):
		return _register_palette_entries(name, _extra_pal[name])
	var msg := "%s: group %s not found" % [bid, name]
	skipped.append(msg)
	missing_groups.append(msg)
	return groups.get("stone", [1, 1])


## Loads one biome ID into the Dictionary schema consumed by `TerrainStreamer.set_map()`.
func load_biome(id: String) -> Dictionary:
	var clean_id := id.strip_edges()
	var d := _json(clean_id + ".json")
	if d.is_empty():
		push_error("BiomeLoader: no data for %s (dir=%s)" % [clean_id, data_dir])
		return {}
	var pl: Dictionary = d.get("placement", {})
	var te: Dictionary = d.get("terrain", {})
	var pal_dict: Dictionary = d.get("palette", {})
	var roles: Dictionary = pal_dict.get("roles", {})
	var strata: Array = te.get("strata", [])

	var top := resolve(d, String(roles.get("top", "grass")))
	var sub := resolve(d, String(roles.get("sub", "dirt")))
	var deep := resolve(d, String(roles.get("deep", "strata")))
	var cliff := resolve(d, String(roles.get("cliff", "stone")))
	var stone_group := String((strata[-1] as Dictionary).get("group", "stone")) if not strata.is_empty() and strata[-1] is Dictionary else "stone"
	var stone := resolve(d, stone_group)

	var d0 := float((strata[0] as Dictionary).get("depth_m", 0.5)) if strata.size() > 0 and strata[0] is Dictionary else 0.5
	var d1 := float((strata[1] as Dictionary).get("depth_m", 1.0)) if strata.size() > 1 and strata[1] is Dictionary else 1.0
	var d2 := float((strata[2] as Dictionary).get("depth_m", 4.0)) if strata.size() > 2 and strata[2] is Dictionary else 4.0
	var sub_depth := maxi(2, roundi((d0 + d1) * 16.0))

	var out := {
		"id": clean_id,
		"weight": float(d.get("default_weight", 1.0)),
		"temp": pl.get("temperature_c", [5.0, 20.0]),
		"rain": pl.get("rainfall", [0.2, 0.8]),
		"elev": pl.get("elevation_m", [0.0, 500.0]),
		"base_m": float(te.get("base_height_m", 20.0)),
		"relief_m": float(te.get("relief_m", 20.0)),
		"roughness": float(te.get("roughness", 0.5)),
		"octaves": int(te.get("octaves", 4)),
		"warp": float(te.get("domain_warp", 0.0)),
		"ridge": float(te.get("ridge", 0.0)),
		"top": int(top[0]),
		"top_n": maxi(1, int(top[1])),
		"sub": int(sub[0]),
		"sub_n": maxi(1, int(sub[1])),
		"deep": int(deep[0]),
		"deep_n": maxi(1, int(deep[1])),
		"cliff": int(cliff[0]),
		"cliff_n": maxi(1, int(cliff[1])),
		"stone": int(stone[0]),
		"sub_depth": sub_depth,
		"deep_depth": sub_depth + maxi(4, roundi(d2 * 16.0)),
		"cover": [],
		"flora": [],
	}

	var c0 := Color(0.0, 0.0, 0.0)
	var top_count := maxi(1, int(top[1]))
	for k in top_count:
		c0 += (colors.get(int(top[0]) + k, Color(0.3, 0.45, 0.2)) as Color) / float(top_count)
	out["far_rgb"] = c0 * 0.92

	var cover_out: Array = out["cover"]
	for raw_c in d.get("ground_cover", []):
		if not (raw_c is Dictionary):
			continue
		var c: Dictionary = raw_c
		var cgroup := String(c.get("group", ""))
		var where := String(c.get("where", "flat"))
		var density := float(c.get("density", 0.0))
		if not (where in COVER_OK) or density <= 0.0:
			skipped.append("%s: ground_cover %s (where=%s)" % [clean_id, cgroup, where])
			continue
		var g := resolve(d, cgroup)
		var max_h := 3 if (cgroup in TALL_COVER_GROUPS) else (2 if (cgroup in MID_COVER_GROUPS) else 1)
		cover_out.append({
			"mat": int(g[0]),
			"n": maxi(1, int(g[1])),
			"density": density,
			"max_h": max_h,
		})

	var flora_out: Array = out["flora"]
	for raw_f in d.get("flora", []):
		if not (raw_f is Dictionary):
			continue
		var f: Dictionary = raw_f
		var op := String(f.get("op", ""))
		if not OPS.has(op):
			skipped.append("%s: flora %s (op %s not built yet)" % [clean_id, String(f.get("species", "")), op])
			continue
		var over: Dictionary = f.get("palette", {})
		var tg := String(over.get(TRUNK[op], TRUNK[op]))
		var lg := String(over.get(LEAF[op], LEAF[op]))
		if op == "boulder":
			tg = String(roles.get("cliff", "stone"))
			lg = tg
		var tr := resolve(d, tg)
		var lf := resolve(d, lg)
		var slope_arr: Array = f.get("slope", [0.0, 1.0])
		var slope_max := float(slope_arr[1]) if slope_arr.size() >= 2 else 1.0
		var scale_arr: Array = f.get("scale", [1.0, 1.0])
		if scale_arr.size() < 2:
			scale_arr = [1.0, 1.0]
		flora_out.append({
			"op": OPS[op],
			"density": float(f.get("density_per_ha", 0.0)),
			"slope_max": slope_max,
			"scale": scale_arr,
			"trunk": int(tr[0]),
			"trunk_n": maxi(1, int(tr[1])),
			"leaf": int(lf[0]),
			"leaf_n": maxi(1, int(lf[1])),
		})

	return out


## Loads a list of biome IDs in deterministic order.
func load_biomes(ids: PackedStringArray) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in ids:
		var b := load_biome(id)
		if not b.is_empty():
			out.append(b)
	return out


## Loads all canonical biomes from `_index.json` (37 total when both flags are true).
func load_all_biomes(include_underground: bool = true, include_overlays: bool = true) -> Array[Dictionary]:
	return load_biomes(list_biome_ids(include_underground, include_overlays))


## Convenience for overworld scenes: surface biomes only (excludes `underdeep`).
func load_surface_biomes(include_overlays: bool = false) -> Array[Dictionary]:
	return load_biomes(list_biome_ids(false, include_overlays))
