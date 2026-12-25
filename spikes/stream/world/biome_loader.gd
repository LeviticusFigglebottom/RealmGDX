class_name BiomeLoader
extends RefCounted
## Loads data/biomes/<id>.json into TerrainStreamer biome dictionaries and registers every material they use in a
## VoxelWorld. Global ids: the reference overworld VoxelPalette first (ids = palette ids), then _shared_palette.json
## groups, then biome-local groups named "<biome>.<group>" (BIOMES.md naming rule 7), in a stable order.
## Unsupported data (flora ops not built in C++ yet, seasonal/field-only ground cover) is listed in `skipped`.

const OPS := {"oak": "oak", "birch": "birch", "pine": "pine", "bush": "bush", "fern": "fern", "boulder": "boulder",
		"stump": "stump", "dead": "stump"}
const TRUNK := {"oak": "bark", "birch": "birch", "pine": "pinebark", "bush": "bush", "fern": "fern", "stump": "bark", "dead": "deadwood", "boulder": "stone"}
const LEAF := {"oak": "oakleaf", "birch": "birchleaf", "pine": "pine", "bush": "bush", "fern": "fern", "stump": "bark", "dead": "deadwood", "boulder": "stone"}
const COVER_OK := ["flat", "north_faces", "canopy_gaps", "gullies"]

var groups := {}          # name -> [first_id, count]
var next_id := 1
var skipped: Array[String] = []
var world: VoxelWorld
var data_dir := ""
var _shared := {}
var colors := {}          # id -> linear Color (far-field tint)


func _init(w: VoxelWorld, dir: String) -> void:
	world = w
	data_dir = dir
	var pal := VoxelPalette.new()
	for i in range(1, pal._entries.size()):
		var e: Array = pal._entries[i]
		world.set_material(i, e[0], e[1], e[2], e[3])
		colors[i] = e[0]
	next_id = pal._entries.size()
	for g in pal.groups:
		var ids: Array = pal.groups[g]
		groups[String(g)] = [ids[0], ids.size()]
	var sp: Dictionary = _json("_shared_palette.json")
	_shared = sp.get("groups", {})


func _json(name: String) -> Dictionary:
	var t := FileAccess.get_file_as_string(data_dir.path_join(name))
	var d: Variant = JSON.parse_string(t)
	return d if d is Dictionary else {}


func _register(name: String, g: Dictionary) -> Array:
	var surf := VoxelPalette.Surface.MATTE
	var sname := String(g.get("surface", "MATTE"))
	if VoxelPalette.Surface.has(sname):
		surf = VoxelPalette.Surface[sname]
	var hexes: Array = g.get("hex", [])
	var first := next_id
	for h in hexes:
		world.set_material(next_id, Color.html(h).srgb_to_linear(), float(g.get("sway", 0.0)), bool(g.get("glow", false)), float(surf))
		colors[next_id] = Color.html(h).srgb_to_linear()
		next_id += 1
	groups[name] = [first, hexes.size()]
	return groups[name]


## Group ids for a biome: biome-local first, then shared, then the reference palette.
func resolve(biome: Dictionary, name: String) -> Array:
	var local: Dictionary = biome.get("palette", {}).get("groups", {})
	var bid := String(biome.get("id", ""))
	if local.has(name):
		var key := bid + "." + name
		return groups[key] if groups.has(key) else _register(key, local[name])
	if groups.has(name):
		return groups[name]
	if _shared.has(name):
		return _register(name, _shared[name])
	skipped.append("%s: group %s not found" % [bid, name])
	return groups["stone"]


## The TerrainStreamer dictionary for one biome id.
func load_biome(id: String) -> Dictionary:
	var d := _json(id + ".json")
	if d.is_empty():
		push_error("BiomeLoader: no data for " + id)
		return {}
	var pl: Dictionary = d.placement
	var te: Dictionary = d.terrain
	var roles: Dictionary = d.palette.roles
	var strata: Array = te.get("strata", [])
	var top := resolve(d, roles.top)
	var sub := resolve(d, roles.sub)
	var deep := resolve(d, roles.get("deep", "strata"))
	var cliff := resolve(d, roles.get("cliff", "stone"))
	var stone := resolve(d, String(strata[-1].group) if strata.size() > 0 else "stone")
	var d0: float = strata[0].depth_m if strata.size() > 0 else 0.5
	var d1: float = strata[1].depth_m if strata.size() > 1 else 1.0
	var d2: float = strata[2].depth_m if strata.size() > 2 else 4.0
	var sub_depth := maxi(2, roundi((d0 + d1) * 16.0))
	var out := {
		id = id, weight = float(d.get("default_weight", 1.0)),
		temp = pl.temperature_c, rain = pl.rainfall, elev = pl.elevation_m,
		base_m = float(te.base_height_m), relief_m = float(te.relief_m), roughness = float(te.roughness),
		octaves = int(te.octaves), warp = float(te.get("domain_warp", 0.0)), ridge = float(te.get("ridge", 0.0)),
		top = top[0], top_n = top[1], sub = sub[0], sub_n = sub[1], deep = deep[0], deep_n = deep[1],
		cliff = cliff[0], cliff_n = cliff[1], stone = stone[0],
		sub_depth = sub_depth, deep_depth = sub_depth + maxi(4, roundi(d2 * 16.0)),
		cover = [], flora = [],
	}
	var c0 := Color(0, 0, 0)
	for k in top[1]:
		c0 += colors.get(top[0] + k, Color(0.3, 0.45, 0.2)) / float(top[1])
	out.far_rgb = c0 * 0.92
	for c: Dictionary in d.get("ground_cover", []):
		var where := String(c.get("where", "flat"))
		if not where in COVER_OK or float(c.get("density", 0.0)) <= 0.0:
			skipped.append("%s: ground_cover %s (where=%s)" % [id, c.group, where])
			continue
		var g := resolve(d, c.group)
		var tall := String(c.group) in ["tuft", "fern", "reed", "wheat"]
		out.cover.append({mat = g[0], n = g[1], density = float(c.density), max_h = 3 if tall else (2 if String(c.group) in ["flower", "buttercup", "clover", "bluebell"] else 1)})
	for f: Dictionary in d.get("flora", []):
		var op := String(f.op)
		if not OPS.has(op):
			skipped.append("%s: flora %s (op %s not built yet)" % [id, f.species, op])
			continue
		var over: Dictionary = f.get("palette", {})
		var tg := String(over.get(TRUNK[op], TRUNK[op]))
		var lg := String(over.get(LEAF[op], LEAF[op]))
		if op == "boulder":
			tg = String(roles.get("cliff", "stone"))
			lg = tg
		var tr := resolve(d, tg)
		var lf := resolve(d, lg)
		out.flora.append({op = OPS[op], density = float(f.density_per_ha), slope_max = float(f.slope[1]), scale = f.scale,
				trunk = tr[0], trunk_n = tr[1], leaf = lf[0], leaf_n = lf[1]})
	return out
