extends SceneTree
## Pictures of the region's biome looks (docs/cloud/l/LOOKS.md): per biome six top-down 64 m tiles of real page cells
## (RegionPageField, a plan made to favour that biome), each cell drawn in the colour the look's region path gives its
## material there, with a hillshade from the cell heights and the water in the biome's tint. Four tiles inside the biome
## (open ground, the most wooded, the highest, the nearest the river) and two on its borders with two neighbours.
## Also a whole-region overview of the default plan. PNGs go to user://looks/, a JSON index beside them; a Python
## script (tools/biome_sheets is separate) or the caller composes the sheets.
## godot --headless --path game --script res://world/region/tools/biome_look_sheets.gd [-- only=<biome_id>]

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const LISTED: Array[String] = ["temperate_meadow", "mixed_forest", "birch_hills", "taiga", "pine_upland", "highland_moor",
	"fen", "coastal_cliffs", "alpine", "steppe", "desert_dunes", "badlands", "ashlands", "jungle", "witchwood", "deepwood", "lakeland", "olive_terraces", "laurel_forest", "cactus_scrub"]
## Two neighbours each, for the border tiles.
const NEXT := {"temperate_meadow": ["mixed_forest", "fen"], "mixed_forest": ["temperate_meadow", "deepwood"],
	"birch_hills": ["taiga", "highland_moor"], "taiga": ["pine_upland", "alpine"], "pine_upland": ["birch_hills", "alpine"],
	"highland_moor": ["fen", "pine_upland"], "fen": ["lakeland", "highland_moor"], "coastal_cliffs": ["temperate_meadow", "highland_moor"],
	"alpine": ["taiga", "pine_upland"], "steppe": ["desert_dunes", "temperate_meadow"], "desert_dunes": ["badlands", "steppe"],
	"badlands": ["desert_dunes", "ashlands"], "ashlands": ["badlands", "witchwood"], "jungle": ["fen", "deepwood"],
	"witchwood": ["deepwood", "ashlands"], "deepwood": ["mixed_forest", "witchwood"], "lakeland": ["temperate_meadow", "fen"],
	"olive_terraces": ["pine_upland", "desert_dunes"],
	"laurel_forest": ["mixed_forest", "deepwood"], "cactus_scrub": ["desert_dunes", "steppe"]}
## Biomes the inland planner never places here (coast required, or no registry file in this branch yet): drawn on a
## stand-in biome's ground.
const STAND_IN := {"coastal_cliffs": "highland_moor"}
const TILE_M := 64.0
const OUT := "user://looks"

var bel: ValleyLandscapeBuilder
var index := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	DirAccess.make_dir_recursive_absolute(OUT)
	bel = ValleyLandscapeBuilder.new()
	bel.prepare(1, &"temperate_meadow", false)
	if only == "" or only == "overview":
		_overview()
	for id in LISTED:
		if only != "" and only != id:
			continue
		var t0 := Time.get_ticks_msec()
		_sheet(id)
		print("sheet %s %d ms" % [id, Time.get_ticks_msec() - t0])
	var f := FileAccess.open(OUT + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, " "))
	f.close()
	print("wrote %s (%s)" % [OUT, ProjectSettings.globalize_path(OUT)])
	quit(0)


func _design(ids: Array) -> RegionDesign:
	var w := {}
	for id: String in ids:
		w[id] = 10.0
	var d := RegionDesign.new()
	d.setup(bel, 1, RegionDesign.make_plan(1, [], 0, {"biomes.enabled": ids, "biomes.target_count": ids.size() + 1, "biomes.weights": w}), true)
	return d


func _sheet(id: String) -> void:
	var ground := String(STAND_IN.get(id, id))
	var d := _design([ground])
	var lk := RegionBiomeLook.new()
	lk.start(d, true, {ground: id} if ground != id else {})
	var k := lk.slot_ids.find(id)
	var tiles: Array = []
	if k < 0:
		print("  %s: not in the plan (%s)" % [id, str(d.biome_ids)])
	else:
		# Candidates: tile centres on a 64 m lattice inside the open pages, deep in the biome, off Belorgard.
		var cands: Array = []
		var ext := d.playable().grow(-110.0)      # inside the bounds: the ground a player walks
		var o := PackedFloat64Array()
		o.resize(RegionDesign.O_N)
		for gz in range(int(ext.position.y / TILE_M), int(ext.end.y / TILE_M)):
			for gx in range(int(ext.position.x / TILE_M), int(ext.end.x / TILE_M)):
				var c := Vector2((float(gx) + 0.5) * TILE_M, (float(gz) + 0.5) * TILE_M)
				if maxf(absf(c.x), absf(c.y)) < 420.0:
					continue
				var w := d.biome_weights(c.x, c.y)
				if w[k] < 0.97 or d.biome_weights(c.x + 30.0, c.y + 30.0)[k] < 0.97 or d.biome_weights(c.x - 30.0, c.y - 30.0)[k] < 0.97:
					continue
				var h := d.node(c.x, c.y, o)
				cands.append({"c": c, "h": h, "forest": o[RegionDesign.O_FOREST], "edge": o[RegionDesign.O_EDGE], "road": o[RegionDesign.O_ROAD]})
		print("  %s: %d candidate tiles, slots %s" % [id, cands.size(), str(lk.slot_ids)])
		if not cands.is_empty():
			var used: Array = []
			tiles.append(_pick(cands, used, func(e: Dictionary) -> float: return -absf(float(e["forest"]) - 0.25) - (1.0 if float(e["road"]) > 30.0 else 0.0), "open ground"))
			tiles.append(_pick(cands, used, func(e: Dictionary) -> float: return float(e["forest"]), "most wooded"))
			tiles.append(_pick(cands, used, func(e: Dictionary) -> float: return float(e["h"]), "highest"))
			tiles.append(_pick(cands, used, func(e: Dictionary) -> float: return -float(e["edge"]), "by the river"))
	for t: Dictionary in tiles:
		t["png"] = _tile(d, lk, t["c"], "%s_%s" % [id, String(t["what"]).replace(" ", "_")])
	# Borders with two neighbours.
	for nb: String in NEXT[id]:
		var g2 := String(STAND_IN.get(nb, nb))
		var d2 := _design([ground, g2]) if g2 != ground else _design([ground])
		var remap := {}
		if ground != id:
			remap[ground] = id
		if g2 != nb:
			remap[g2] = nb
		var lk2 := RegionBiomeLook.new()
		lk2.start(d2, true, remap)
		var ka := lk2.slot_ids.find(id)
		var kb := lk2.slot_ids.find(nb)
		var best := {}
		var best_s := INF
		if ka >= 0 and kb >= 0:
			var ext2 := d2.playable().grow(-110.0)
			for gz in range(int(ext2.position.y / 16.0), int(ext2.end.y / 16.0)):
				for gx in range(int(ext2.position.x / 16.0), int(ext2.end.x / 16.0)):
					var c2 := Vector2(float(gx) * 16.0, float(gz) * 16.0)
					if maxf(absf(c2.x), absf(c2.y)) < 420.0:
						continue
					var w2 := d2.biome_weights(c2.x, c2.y)
					var s := absf(w2[ka] - w2[kb]) + (1.0 - w2[ka] - w2[kb]) * 3.0
					if s < best_s:
						best_s = s
						best = {"c": c2}
		if best.is_empty():
			print("  %s/%s: no border in the plan (%s)" % [id, nb, str(d2.biome_ids)])
			tiles.append({"what": "border " + nb, "c": Vector2.ZERO, "png": ""})
			continue
		best["what"] = "border " + nb
		best["png"] = _tile(d2, lk2, best["c"], "%s_border_%s" % [id, nb])
		tiles.append(best)
	var rows: Array = []
	for t: Dictionary in tiles:
		rows.append({"what": t["what"], "x": (t["c"] as Vector2).x, "z": (t["c"] as Vector2).y, "png": t["png"]})
	index[id] = {"tiles": rows, "stand_in": STAND_IN.get(id, "")}


func _pick(cands: Array, used: Array, score: Callable, what: String) -> Dictionary:
	var best: Dictionary = {}
	var bs := -INF
	for e: Dictionary in cands:
		var far_enough := true
		for u: Vector2 in used:
			if u.distance_to(e["c"]) < 150.0:
				far_enough = false
		if not far_enough and used.size() < cands.size():
			continue
		var s: float = score.call(e)
		if s > bs:
			bs = s
			best = e
	if best.is_empty():
		best = cands[0]
	used.append(best["c"])
	return {"what": what, "c": best["c"]}


## One 64 m tile at 0.25 m a pixel (256 x 256): the page's cells in the look's colours with a hillshade.
func _tile(d: RegionDesign, lk: RegionBiomeLook, c: Vector2, name: String) -> String:
	var x0 := c.x - TILE_M * 0.5
	var z0 := c.y - TILE_M * 0.5
	var p := RegionGrid.page_at(c.x, c.y)
	var f := RegionPageField.new()
	f.setup_page(d, p, 1, true)
	f.high_priority = true
	f.serial = true
	f.build_page()
	var n := int(TILE_M / F.CELL)
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var ci0 := int(floor((x0 - f.x0) / F.CELL))
	var cj0 := int(floor((z0 - f.z0) / F.CELL))
	var sun := Vector3(-0.5, 0.8, -0.35).normalized()
	for j in n:
		for i in n:
			var ci := ci0 + i
			var cj := cj0 + j
			var x := f.x0 + (float(ci) + 0.5) * F.CELL
			var z := f.z0 + (float(cj) + 0.5) * F.CELL
			var h := float(f.cell_h(ci, cj)) * F.CELL
			var ms := f.cell_m(ci, cj)
			var col := lk.ground_colour(x, h, z, ms)
			var hx := float(f.cell_h(ci + 1, cj) - f.cell_h(ci - 1, cj)) * F.CELL / (2.0 * F.CELL)
			var hz := float(f.cell_h(ci, cj + 1) - f.cell_h(ci, cj - 1)) * F.CELL / (2.0 * F.CELL)
			var nrm := Vector3(-hx, 1.0, -hz).normalized()
			var shade := clampf(0.55 + 0.6 * nrm.dot(sun), 0.25, 1.25)
			var wl := f.water_at(x, z)
			if wl > h + 0.05:
				var tx := lk._texel(int(floor((x - lk.map_origin.x) / lk.map_cell)), int(floor((z - lk.map_origin.y) / lk.map_cell)))
				var sh: Color = lk._pc(int(tx[0]), RegionBiomeLook.C_WATER).lerp(lk._pc(int(tx[1]), RegionBiomeLook.C_WATER), float(tx[2]))
				var dp: Color = lk._pc(int(tx[0]), RegionBiomeLook.C_WATER + 1).lerp(lk._pc(int(tx[1]), RegionBiomeLook.C_WATER + 1), float(tx[2]))
				col = sh.lerp(dp, clampf((wl - h) / 1.5, 0.0, 1.0))
				shade = 1.0
			# The game draws albedo at half gain under a bright sun: here a fixed exposure so the shades read.
			var out := Color(col.r * shade * 1.35, col.g * shade * 1.35, col.b * shade * 1.35).linear_to_srgb()
			img.set_pixel(i, j, out)
	var path := "%s/%s.png" % [OUT, name]
	img.save_png(path)
	return ProjectSettings.globalize_path(path)


## The whole region of the default plan (seed 1) at 8 m a pixel: the look's turf or forest-floor colour by woods,
## rock where the country is rocky, the river; hillshade from the design height.
func _overview() -> void:
	var d := RegionDesign.new()
	d.setup(bel, 1, RegionDesign.make_plan(1), true)
	var lk := RegionBiomeLook.new()
	lk.start(d, true)
	var ext := d.extent()
	var step := 5.0
	var n := int(ext.size.x / step)
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for j in n:
		for i in n:
			hs[j * n + i] = d.sample_height(ext.position.x + (float(i) + 0.5) * step, ext.position.y + (float(j) + 0.5) * step)
	var sun := Vector3(-0.5, 0.8, -0.35).normalized()
	for j in n:
		for i in n:
			var x := ext.position.x + (float(i) + 0.5) * step
			var z := ext.position.y + (float(j) + 0.5) * step
			var h := hs[j * n + i]
			d.node(x, z, o)
			var ms := F.Mat.MEADOW * 4 + 1
			if o[RegionDesign.O_FOREST] > 0.5:
				ms = F.Mat.FOREST * 4 + 1
			if o[RegionDesign.O_ROCK] > 0.55:
				ms = F.Mat.ROCK * 4 + 1
			var col := lk.ground_colour(x, h, z, ms)
			if maxf(absf(x), absf(z)) < 256.0:
				col = M_default(ms)
			if o[RegionDesign.O_EDGE] < 0.0:
				col = Color("#3c5f78").srgb_to_linear() * 0.5
			var hx := (hs[j * n + mini(i + 1, n - 1)] - hs[j * n + maxi(i - 1, 0)]) / (2.0 * step)
			var hz := (hs[mini(j + 1, n - 1) * n + i] - hs[maxi(j - 1, 0) * n + i]) / (2.0 * step)
			var shade := clampf(0.55 + 0.6 * Vector3(-hx, 1.0, -hz).normalized().dot(sun), 0.25, 1.25)
			img.set_pixel(i, j, Color(col.r * shade * 1.35, col.g * shade * 1.35, col.b * shade * 1.35).linear_to_srgb())
	img.save_png(OUT + "/overview_seed1.png")
	index["overview"] = {"png": ProjectSettings.globalize_path(OUT + "/overview_seed1.png"), "biomes": d.biome_ids, "m_per_px": step,
		"origin": [ext.position.x, ext.position.y]}


static func M_default(ms: int) -> Color:
	return preload("res://world/grammar/voxel_terrain_mesher.gd").top_color(ms)
