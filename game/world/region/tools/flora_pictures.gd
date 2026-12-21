extends SceneTree
## Pictures of the biome flora (docs/cloud/l/FLORA.md), headless, from the voxel volumes themselves:
##   lineup/<variant>.png   an orthographic side view of every variant (1 px = one 1/16 m voxel, nearest voxel shown,
##                          a little darker with depth, lit from the top);
##   biome/<id>_top.png     a 96 m plot where the biome rules, top-down (1 px = 1/8 m), every scatter point drawn with
##                          RegionFlora.choose as a page would, on the biome's ground colour;
##   biome/<id>_side.png    the same plot's skyline seen from the south, far rows hazed;
##   border.png             a 160 m square across a biome border, top-down: the interfingering;
##   index.json             names, spots and counts (tools compose the sheets with labels).
## godot --headless --path game --script res://world/region/tools/flora_pictures.gd -- out=/abs/dir [seed=1]

const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const RegionFloraT := preload("res://world/region/region_flora.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const PLOT_M := 96.0
const PX_M := 8.0                     # pixels per metre on the plot pictures

var out_dir := ""
var side := {}                        # variant -> Image (side view, 1 px per voxel)
var top := {}                         # variant -> Image (top view)
var foot := {}                        # variant -> Vector2i pivot column in the images (x, ground row)
var scale := {}                       # variant -> metres per voxel


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seed_v := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
		elif a.begins_with("seed="):
			seed_v = int(a.substr(5))
	if out_dir == "":
		print("out=/abs/dir is required")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir.path_join("lineup"))
	DirAccess.make_dir_recursive_absolute(out_dir.path_join("biome"))
	var fs := FloraSet.new()
	var index := {"variants": [], "biomes": {}}
	# ---- every variant, and Belorgard's shared ones for comparison
	var bank := Bank.new()
	bank.build(null)
	for v: String in Bank.SOLID:
		_project_bank(bank, v)
	var names: Array = fs.variants.keys()
	names.sort()
	for v: String in names:
		var res := fs.build_variant(v, true)
		_project(v, res["data"], res["size"], res["entries"], fs.is_tree(v))
		(side[v] as Image).save_png(out_dir.path_join("lineup/%s.png" % v))
		index["variants"].append({"id": v, "form": fs.variants[v]["form"], "tree": fs.is_tree(v), "tris": res["info"]["tris"]})
	for v2: String in Bank.SOLID:
		(side[v2] as Image).save_png(out_dir.path_join("lineup/%s.png" % v2))
	# ---- a region whose plan holds as many of the listed biomes as it can
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed_v, &"temperate_meadow", false)
	var want: Array = (fs.data.get("biomes", {}) as Dictionary).keys()
	want.sort()
	var plan := RegionDesign.make_plan(seed_v, [], 0, {"biomes.enabled": want, "biomes.target_count": want.size(), "world.size": "large"})
	var design := RegionDesign.new()
	design.setup(bel, seed_v, plan, true)
	var ch := RegionFloraT.new(design, fs.data)
	print("plan biomes: %s" % str(design.biome_ids))
	for bi in design.biome_ids.size():
		var id := String(design.biome_ids[bi])
		var spot := _spot(design, bi)
		if spot.z < 0.45:
			print("  %s: no spot where it rules (best %.2f)" % [id, spot.z])
			continue
		var counts := _plot(design, ch, Vector2(spot.x, spot.y), id, seed_v, PLOT_M, id)
		index["biomes"][id] = {"x": spot.x, "z": spot.y, "weight": spot.z, "counts": counts, "y": design.sample_height(spot.x, spot.y)}
		print("  %s at (%.0f, %.0f) weight %.2f: %s" % [id, spot.x, spot.y, spot.z, str(counts)])
	# ---- a border, top-down
	var border := _border(design)
	if border.x > -1e8:
		_plot(design, ch, Vector2(border.x, border.y), "border", seed_v, 160.0, "")
		index["border"] = {"x": border.x, "z": border.y}
	var f := FileAccess.open(out_dir.path_join("index.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(index, "  "))
	f.close()
	print("done")
	quit(0)


func _project_bank(bank: Bank, v: String) -> void:
	# Belorgard's variants are kept as meshes; rebuild their voxels with the bank's own grower for the lineup.
	var arr: Array = bank.arrays[v]
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var tree := v in Bank.TREES
	var step := 1.0 / 16.0
	var w := 128 if tree else 48
	var h := 176 if tree else 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var zb := PackedFloat32Array()
	zb.resize(w * h)
	zb.fill(1e9)
	# Rasterise the quads facing the viewer (-z normal toward the camera at -z) by their bounding box.
	for t in range(0, ix.size(), 6):
		var n := nr[ix[t]]
		if n.z > -0.5:
			continue
		var lo := vs[ix[t]]
		var hi := vs[ix[t]]
		for k in 4:
			var q := vs[ix[t + [0, 1, 2, 5][k]]]
			lo = lo.min(q)
			hi = hi.max(q)
		var col := cs[ix[t]]
		for py in range(int(floor(lo.y / step)), int(ceil(hi.y / step))):
			for px in range(int(floor(lo.x / step)), int(ceil(hi.x / step))):
				var ix2 := px + w / 2
				var iy := h - 1 - (py + 3)
				if ix2 < 0 or ix2 >= w or iy < 0 or iy >= h:
					continue
				if lo.z < zb[iy * w + ix2]:
					zb[iy * w + ix2] = lo.z
					img.set_pixel(ix2, iy, Color(col.r, col.g, col.b, 1.0).linear_to_srgb())
	side[v] = img
	# Top view: the quads facing up, highest wins.
	var timg := Image.create(w, w, false, Image.FORMAT_RGBA8)
	var yb := PackedFloat32Array()
	yb.resize(w * w)
	yb.fill(-1e9)
	for t2 in range(0, ix.size(), 6):
		if nr[ix[t2]].y < 0.5:
			continue
		var lo2 := vs[ix[t2]]
		var hi2 := vs[ix[t2]]
		for k2 in 4:
			var q2 := vs[ix[t2 + [0, 1, 2, 5][k2]]]
			lo2 = lo2.min(q2)
			hi2 = hi2.max(q2)
		var col2 := cs[ix[t2]]
		for pz in range(int(floor(lo2.z / step)), int(ceil(hi2.z / step))):
			for px2 in range(int(floor(lo2.x / step)), int(ceil(hi2.x / step))):
				var ax := px2 + w / 2
				var az := pz + w / 2
				if ax < 0 or az < 0 or ax >= w or az >= w:
					continue
				if hi2.y > yb[az * w + ax]:
					yb[az * w + ax] = hi2.y
					timg.set_pixel(ax, az, Color(col2.r, col2.g, col2.b, 1.0).linear_to_srgb())
	top[v] = timg
	scale[v] = step * (Bank.TREE_SCALE if tree else 1.0)
	foot[v] = Vector2i(w / 2, h - 1 - 3)


func _project(v: String, d: PackedByteArray, size: Vector3i, entries: Array, tree: bool) -> void:
	var w := size.x
	var h := size.y
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var timg := Image.create(size.x, size.z, false, Image.FORMAT_RGBA8)
	var sxz := size.x * size.z
	var cols: Array[Color] = [Color(0, 0, 0, 0)]
	for id in range(1, entries.size()):
		cols.append((entries[id][0] as Color).linear_to_srgb())
	for y in h:
		for x in w:
			for z in size.z:
				var id := d[y * sxz + z * size.x + x]
				if id != 0:
					var lit := 1.0
					if y + 1 < h and d[(y + 1) * sxz + z * size.x + x] == 0:
						lit = 1.12
					var c: Color = cols[id] * (lit * (1.0 - 0.35 * float(z) / size.z))
					c.a = 1.0
					img.set_pixel(x, h - 1 - y, c)
					break
	for z in size.z:
		for x in size.x:
			for y in range(h - 1, -1, -1):
				var id2 := d[y * sxz + z * size.x + x]
				if id2 != 0:
					var c2: Color = cols[id2] * (0.7 + 0.3 * float(y) / h)
					c2.a = 1.0
					timg.set_pixel(x, z, c2)
					break
	side[v] = img
	top[v] = timg
	scale[v] = (1.0 / 16.0) * (Bank.TREE_SCALE if tree else 1.0)
	foot[v] = Vector2i(size.x / 2, h - 1 - 3)


## Where biome `bi` rules most, near the middle of the plan: (x, z, weight).
static func _spot(design: RegionDesign, bi: int) -> Vector3:
	var best := Vector3(0, 0, -1)
	var lim := design.half - 80.0
	var step := 40.0
	var x := -lim
	while x <= lim:
		var z := -lim
		while z <= lim:
			if maxf(absf(x), absf(z)) > 330.0:
				var w := design.biome_weights(x, z)
				var tot := 0.0
				for q in w:
					tot += q
				var s := w[bi] / maxf(tot, 0.001)
				# Prefer whole plots: the corners must belong too.
				var c := 1.0
				for o: Vector2 in [Vector2(-40, -40), Vector2(40, -40), Vector2(-40, 40), Vector2(40, 40)]:
					var w2 := design.biome_weights(x + o.x, z + o.y)
					var t2 := 0.0
					for q2 in w2:
						t2 += q2
					c = minf(c, w2[bi] / maxf(t2, 0.001))
				var score := s * 0.5 + c * 0.5
				if score > best.z + 0.0001:
					best = Vector3(x, z, score)
			z += step
		x += step
	return best


## The middle of the longest stretch where two biomes meet, along a few rays from the centre.
static func _border(design: RegionDesign) -> Vector2:
	for k in 32:
		var a := k * TAU / 32.0
		var prev := -1
		var r := 420.0
		while r < design.half - 60.0:
			var p := Vector2(cos(a), sin(a)) * r
			var w := design.biome_weights(p.x, p.y)
			var best := 0
			for i in w.size():
				if w[i] > w[best]:
					best = i
			if prev >= 0 and best != prev and w[best] > 0.4:
				return p
			prev = best
			r += 8.0
	return Vector2(-1e9, -1e9)


static func _ground_hex(id: String) -> Color:
	var raw: Variant = DataRoot.load_json(DataRoot.biomes_dir().path_join(id + ".json"))
	var top_g := "grass"
	var groups := {}
	if raw is Dictionary:
		var pal: Dictionary = (raw as Dictionary).get("palette", {})
		top_g = String((pal.get("roles", {}) as Dictionary).get("top", "grass"))
		groups = pal.get("groups", {})
	if groups.has(top_g):
		return Color.html(String(groups[top_g]["hex"][0]))
	var shared: Variant = DataRoot.load_json(DataRoot.biomes_dir().path_join("_shared_palette.json"))
	if shared is Dictionary and ((shared as Dictionary).get("groups", {}) as Dictionary).has(top_g):
		return Color.html(String(shared["groups"][top_g]["hex"][0]))
	var vp := VoxelPalette.new()
	if vp.groups.has(StringName(top_g)):
		return vp.color_of(int(vp.groups[StringName(top_g)][0]))
	return Color.html("#5c7c2c")


## Scatters a plot with the page rule and draws it top-down and from the south.
func _plot(design: RegionDesign, ch: RefCounted, at: Vector2, tag: String, s: int, size_m: float, ground_id: String) -> Dictionary:
	var n := int(size_m * PX_M)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var pts: Array = []                       # [x, z, variant, rot]
	var counts := {}
	var g0 := int(floor((at.x - size_m * 0.5 + 256.0) / VoxelOverworld.SCATTER_M))
	var g1 := int(ceil((at.x + size_m * 0.5 + 256.0) / VoxelOverworld.SCATTER_M))
	var j0 := int(floor((at.y - size_m * 0.5 + 256.0) / VoxelOverworld.SCATTER_M))
	var j1 := int(ceil((at.y + size_m * 0.5 + 256.0) / VoxelOverworld.SCATTER_M))
	var ground := {}
	for gj in range(j0, j1):
		for gi in range(g0, g1):
			var x := -256.0 + (float(gi) + 0.15 + 0.7 * VoxelOverworld._h2(gi, gj, s + 1)) * VoxelOverworld.SCATTER_M
			var z := -256.0 + (float(gj) + 0.15 + 0.7 * VoxelOverworld._h2(gi, gj, s + 2)) * VoxelOverworld.SCATTER_M
			if absf(x - at.x) > size_m * 0.5 or absf(z - at.y) > size_m * 0.5:
				continue
			var b := design.sample_biome(x, z)
			var clump := ValleyLandscapeBuilder._vnoise(x * 0.028 + 9.0, z * 0.028 - 4.0, s + 211)
			var copse := ValleyLandscapeBuilder._vnoise(x * 0.06 - 2.0, z * 0.06 + 6.0, s + 223)
			var r: Array = ch.call(&"choose", x, z, gi, gj, s, b, 30.0, clump, copse)
			var v := ""
			if r.is_empty():
				v = "oak_a"          # a biome the data does not list keeps Belorgard's rule; not drawn exactly here
			elif String(r[0]) != "":
				v = r[0]
			if v == "" or not side.has(v):
				continue
			counts[v] = int(counts.get(v, 0)) + 1
			pts.append([x, z, v, int(VoxelOverworld._h2(gi, gj, s + 7) * 4.0)])
	# Ground: the dithered biome of every 1 m, in each biome's own ground colour (so a border shows interfingering).
	var gcol := {}
	for py in range(0, n, int(PX_M)):
		for px in range(0, n, int(PX_M)):
			var wx := at.x - size_m * 0.5 + (px + 0.5) / PX_M
			var wz := at.y - size_m * 0.5 + (py + 0.5) / PX_M
			var gid := ground_id
			if gid == "":
				var bi := int(ch.call(&"biome_at", wx, wz))
				gid = String(design.biome_ids[bi]) if bi >= 0 else "temperate_meadow"
			if not gcol.has(gid):
				gcol[gid] = _ground_hex(gid)
			var c: Color = gcol[gid]
			var hh := design.sample_height(wx, wz)
			c = c * (0.85 + 0.15 * clampf(fposmod(hh, 4.0) / 4.0, 0.0, 1.0))
			c.a = 1.0
			img.fill_rect(Rect2i(px, py, int(PX_M), int(PX_M)), c)
	# Instances, small first so trees cover undergrowth.
	pts.sort_custom(func(a: Array, b: Array) -> bool: return (side[a[2]] as Image).get_height() < (side[b[2]] as Image).get_height())
	for e: Array in pts:
		var v2: String = e[2]
		if not top.has(v2):
			# Belorgard's variants: a disc of their side image's mean colour.
			var rad := 1.6 if v2 in Bank.TREES else 0.8
			var mc := _mean(side[v2] as Image)
			_disc(img, Vector2((e[0] - at.x + size_m * 0.5) * PX_M, (e[1] - at.y + size_m * 0.5) * PX_M), rad * PX_M * (2.0 if v2 in Bank.TREES else 1.0), mc)
			continue
		var t: Image = (top[v2] as Image).duplicate()
		for _r in int(e[3]):
			t.rotate_90(CLOCKWISE)
		var sc := float(scale[v2]) * PX_M
		var tw := maxi(1, int(t.get_width() * sc))
		t.resize(tw, maxi(1, int(t.get_height() * sc)), Image.INTERPOLATE_NEAREST)
		var dst := Vector2i(int((e[0] - at.x + size_m * 0.5) * PX_M) - tw / 2, int((e[1] - at.y + size_m * 0.5) * PX_M) - t.get_height() / 2)
		img.blend_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), dst)
	img.save_png(out_dir.path_join("biome/%s_top.png" % tag) if tag != "border" else out_dir.path_join("border.png"))
	if tag == "border":
		return counts
	# Skyline from the south: far rows first, hazed.
	var sh := 30.0
	var sky := Image.create(n, int(sh * PX_M), false, Image.FORMAT_RGBA8)
	var haze := Color("#c8d4dc")
	sky.fill(haze)
	var base_y := INF
	for e2: Array in pts:
		base_y = minf(base_y, design.sample_height(e2[0], e2[1]))
	for px2 in n:
		var wx2 := at.x - size_m * 0.5 + (px2 + 0.5) / PX_M
		var gh := design.sample_height(wx2, at.y + size_m * 0.5)
		var row := int(sh * PX_M) - 1 - int((gh - base_y + 2.0) * PX_M)
		for py2 in range(clampi(row, 0, int(sh * PX_M)), int(sh * PX_M)):
			sky.set_pixel(px2, py2, (gcol.get(tag, Color("#5c7c2c")) as Color).darkened(0.2))
	pts.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for e3: Array in pts:
		var v3: String = e3[2]
		var si: Image = (side[v3] as Image).duplicate()
		var sc2 := float(scale[v3]) * PX_M
		var sw := maxi(1, int(si.get_width() * sc2))
		var shh := maxi(1, int(si.get_height() * sc2))
		si.resize(sw, shh, Image.INTERPOLATE_NEAREST)
		var depth := clampf((at.y + size_m * 0.5 - float(e3[1])) / size_m, 0.0, 1.0)
		for yy in shh:
			for xx in sw:
				var pc := si.get_pixel(xx, yy)
				if pc.a > 0.0:
					si.set_pixel(xx, yy, pc.lerp(haze, depth * 0.55))
		var fy := float(foot[v3].y) * sc2
		var gy0 := design.sample_height(e3[0], e3[1]) - base_y + 2.0
		var dst2 := Vector2i(int((e3[0] - at.x + size_m * 0.5) * PX_M) - sw / 2, int(sh * PX_M) - int(gy0 * PX_M) - int(fy))
		sky.blend_rect(si, Rect2i(Vector2i.ZERO, si.get_size()), dst2)
	sky.save_png(out_dir.path_join("biome/%s_side.png" % tag))
	return counts


static func _mean(img: Image) -> Color:
	var acc := Color(0, 0, 0, 0)
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				acc += c
				n += 1
	return Color(acc.r / maxf(n, 1), acc.g / maxf(n, 1), acc.b / maxf(n, 1), 1.0)


static func _disc(img: Image, c: Vector2, r: float, col: Color) -> void:
	for y in range(int(c.y - r), int(c.y + r) + 1):
		for x in range(int(c.x - r), int(c.x + r) + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and Vector2(x, y).distance_to(c) <= r:
				img.set_pixel(x, y, col)
