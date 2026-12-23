extends SceneTree
## Top-down hillshaded heightmaps of the region design per forced biome, sections, a border between two biomes and
## the default valley (docs/cloud/l/landforms/). Computed from the design (no GPU).
## godot --headless --path game --script res://world/region/tools/landform_pictures.gd [-- out=<abs dir>]

const D := preload("res://world/region/region_design.gd")
const Probe := preload("res://world/region/tools/landform_probe.gd")

const TINT := {"badlands": Color(0.78, 0.52, 0.36), "redrock_canyon": Color(0.74, 0.42, 0.3), "desert_dunes": Color(0.88, 0.76, 0.52),
	"alpine": Color(0.66, 0.68, 0.66), "highland_moor": Color(0.56, 0.56, 0.4), "fen": Color(0.42, 0.55, 0.38),
	"ashlands": Color(0.35, 0.33, 0.32), "obsidian_fields": Color(0.28, 0.27, 0.3), "karst": Color(0.7, 0.7, 0.62),
	"chalk_downs": Color(0.7, 0.78, 0.55), "lakeland": Color(0.45, 0.62, 0.4), "steppe": Color(0.72, 0.7, 0.48),
	"olive_terraces": Color(0.62, 0.64, 0.42)}

var out_dir := ""
var bel: ValleyLandscapeBuilder
var seed_v := 1
var base_plan := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://").path_join("../docs/cloud/l/landforms")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	bel = vw.landscape
	seed_v = vw.region.seed_val
	base_plan = vw.region.design.plan
	# The window: east of Belorgard's skirt, inside the bounds (x 300..1000, z -560..140), 1.4 m a pixel.
	var win := Rect2(300.0, -560.0, 700.0, 700.0)
	for id: String in TINT.keys():
		var d := Probe.design_for(bel, seed_v, Probe.forced_plan(base_plan, [id]))
		_map(d, win, 500, id, Callable(), d.cave_mouths())
		print("SAVED ", id, " lakes ", d.lakes.size(), " caves ", d.cave_mouths().size())
		if id == "badlands":
			_section(d, Vector2(300.0, -200.0), Vector2(1000.0, -200.0), "section_badlands", TINT[id])
		if id == "desert_dunes":
			var w := Vector2(d._lfk[D.K_WIND_X], d._lfk[D.K_WIND_Z])
			_section(d, Vector2(420.0, -500.0), Vector2(420.0, -500.0) + w * 400.0, "section_dunes_along_wind", TINT[id])
		if id == "ashlands":
			_section(d, Vector2(300.0, -330.0), Vector2(1000.0, -330.0), "section_ashlands", TINT[id])
	var bd := Probe.design_for(bel, seed_v, Probe.forced_plan(base_plan, ["steppe", "badlands"], 650.0))
	_map(bd, win, 500, "border_steppe_badlands", func(x: float, z: float) -> Color:
		var w := bd.biome_weights(x, z)
		return (TINT["steppe"] as Color).lerp(TINT["badlands"], w[1]), [])
	var dd: RegionDesign = vw.region.design
	_map(dd, Rect2(-dd.half - 60.0, -dd.half - 60.0, dd.half * 2.0 + 120.0, dd.half * 2.0 + 120.0), 640, "default_seed1", func(x: float, z: float) -> Color:
		var w := dd.biome_weights(x, z)
		var c := Color(0.5, 0.6, 0.4)
		var best := -1.0
		for b in w.size():
			if w[b] > best:
				best = w[b]
				c = Color.from_hsv(float(b) / float(w.size()) * 0.8 + 0.05, 0.35, 0.75)
		return c, dd.cave_mouths())
	quit(0)


## A hillshaded map of `win` at `px` pixels a side: tint by `tint_fn(x, z)` (or the biome's), light from the north-west,
## contour lines every 5 m, water blue, roads buff, cave mouths red dots, Belorgard's square grey.
func _map(d: RegionDesign, win: Rect2, px: int, name: String, tint_fn: Callable, caves: Array) -> void:
	var step := win.size.x / float(px)
	var hs := Probe.height_grid(d, win.position.x, win.position.y, px, px, step)
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var light := Vector3(-0.55, 0.7, -0.45).normalized()
	var base: Color = TINT.get(name, Color(0.6, 0.6, 0.5))
	for j in px:
		for i in px:
			var x := win.position.x + float(i) * step
			var z := win.position.y + float(j) * step
			var h := hs[j * px + i]
			var gx := (hs[j * px + mini(i + 1, px - 1)] - hs[j * px + maxi(i - 1, 0)]) / (step * 2.0)
			var gz := (hs[mini(j + 1, px - 1) * px + i] - hs[maxi(j - 1, 0) * px + i]) / (step * 2.0)
			var nrm := Vector3(-gx, 1.0, -gz).normalized()
			var sh := clampf(nrm.dot(light), 0.0, 1.0) * 0.85 + 0.25
			var c := base
			if tint_fn.is_valid():
				c = tint_fn.call(x, z)
			c = c * sh
			var hn := hs[j * px + mini(i + 1, px - 1)]
			if floorf(h / 5.0) != floorf(hn / 5.0):
				c = c.darkened(0.25)
			if maxf(absf(x), absf(z)) <= 256.0:
				c = Color(0.5, 0.5, 0.5) * sh
			elif (i + j) % 2 == 0 or true:
				var nv := Probe.node_values(d, x, z)
				if nv[D.O_WATER + 1] > h + 0.05:
					c = Color(0.2, 0.38, 0.62).lerp(Color(0.1, 0.2, 0.42), clampf((nv[D.O_WATER + 1] - h) / 3.0, 0.0, 1.0))
				elif nv[D.O_ROAD + 1] < 0.0:
					c = Color(0.86, 0.78, 0.6) * (0.6 + 0.4 * sh)
			img.set_pixel(i, j, Color(c, 1.0))
	for cv: Dictionary in caves:
		var p: Vector2 = cv["pos"]
		var ci := int((p.x - win.position.x) / step)
		var cj := int((p.y - win.position.y) / step)
		for dj in range(-2, 3):
			for di in range(-2, 3):
				if ci + di >= 0 and cj + dj >= 0 and ci + di < px and cj + dj < px:
					img.set_pixel(ci + di, cj + dj, Color(0.9, 0.1, 0.1))
	img.save_png(out_dir.path_join(name + ".png"))


## A section: the design's height along a line, 1 m a pixel, 4x vertical scale off; water blue.
func _section(d: RegionDesign, a: Vector2, b: Vector2, name: String, col: Color) -> void:
	var n := int(a.distance_to(b))
	var hs := PackedFloat64Array()
	var ws := PackedFloat64Array()
	var lo := INF
	var hi := -INF
	for k in n:
		var p := a.lerp(b, float(k) / float(n))
		var nv := Probe.node_values(d, p.x, p.y)
		hs.append(nv[0])
		ws.append(nv[D.O_WATER + 1])
		lo = minf(lo, nv[0])
		hi = maxf(hi, nv[0])
	var H := 220
	var vs := 2.0                       # pixels a metre, upright
	lo = floorf(lo) - 4.0
	var img := Image.create(n, H, false, Image.FORMAT_RGB8)
	img.fill(Color(0.86, 0.9, 0.95))
	for k in n:
		var top := H - 1 - int((hs[k] - lo) * vs)
		for y in range(maxi(top, 0), H):
			img.set_pixel(k, y, col.darkened(0.25 * float(y - top) / float(H)))
		if ws[k] > hs[k]:
			for y in range(maxi(H - 1 - int((ws[k] - lo) * vs), 0), maxi(top, 0)):
				img.set_pixel(k, y, Color(0.25, 0.45, 0.7))
		if k % 50 == 0:
			for y in 6:
				img.set_pixel(k, y, Color(0, 0, 0))
	for m in range(0, int((hi - lo) * vs), 20):
		for k in range(0, n, 4):
			img.set_pixel(k, H - 1 - m, Color(0.3, 0.3, 0.3))
	img.save_png(out_dir.path_join(name + ".png"))
	print("SAVED section ", name, " ", a, " -> ", b, " relief ", hi - lo - 4.0)
