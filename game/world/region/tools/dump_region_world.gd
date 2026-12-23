extends SceneTree
## Top-down PNG maps of the BUILT valley (the pages' cells, not the plan), for judging the look without a GPU:
##
##   godot --headless --path game --script res://world/region/tools/dump_region_world.gd -- out=/abs/dir \
##       [seed=1] [views="valley:-1280,-1280,1280,1280,2;gate_e:200,-120,520,120,0.5"] [trees=1] [profiles=1] \
##       [world.size=tiny] ...
##
## A view is name:x0,z0,x1,z1,metres per pixel. For each view it writes
##   <name>_ground.png   every pixel the top colour of the cell there (the mesher's own table), shaded by the cells'
##                       heights, with the river's water where a page draws it and a dot per tree of the flora scatter;
##   <name>_relief.png   the same cells as shaded relief with a contour every 5 m, roads, bridges, hamlet pads,
##                       the plan's bounds (white) and page borders (faint), to look for lips, kinks and lattice lines.
## It first prints the `river check` line (`_river_check`); river_only=1 stops after it (seconds, no page built).
## profiles=1 also writes profile_<road>.png and profile_river.png: ground, road bed and water along each highroad
## and along the river, and prints the steepest stretch of each.
## Belorgard's own square is drawn from its own field. Pages are built one at a time (native kernel if present).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const Water := preload("res://world/region/region_water.gd")
const D := preload("res://world/region/region_design.gd")

var design: RegionDesign
var bel: ValleyLandscapeBuilder
var seed_v := 1
var use_native := true


class View:
	var name := ""
	var rect := Rect2()
	var m := 2.0
	var w := 0
	var h := 0
	var hgt := PackedFloat32Array()      # cell height at the pixel (m)
	var mat := PackedByteArray()         # material byte
	var wat := PackedFloat32Array()      # water top or -1000
	var tree := PackedByteArray()        # 1 oak, 2 birch, 3 pine, 4 undergrowth
	var count := [0, 0, 0, 0, 0]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	var overrides := {}
	for a: String in OS.get_cmdline_user_args():
		var eq := a.find("=")
		if eq <= 0:
			continue
		var key := a.substr(0, eq)
		var val := a.substr(eq + 1)
		if key.contains("."):
			overrides[key] = val.to_float() if val.is_valid_float() else val
		else:
			args[key] = val
	var out_dir := String(args.get("out", ""))
	if out_dir == "":
		print("dump_region_world: out=<absolute directory> is required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	seed_v = String(args.get("seed", "1")).to_int()
	use_native = String(args.get("native", "1")) != "0"
	var want_trees := String(args.get("trees", "1")) != "0"
	var want_profiles := String(args.get("profiles", "0")) != "0"
	var t0 := Time.get_ticks_msec()
	bel = ValleyLandscapeBuilder.new()
	bel.prepare(seed_v)
	design = RegionDesign.new()
	design.setup(bel, seed_v, D.make_plan(seed_v, [], 0, overrides), use_native)
	print("design: half %.0f, pages %d..%d, setup %d ms, native %s, biomes %s" % [design.half, design.page_min, design.page_max, design.setup_ms, design.native != null, str(design.biome_ids)])
	var river_ok := _river_check()
	if String(args.get("river_only", "0")) != "0":
		quit(0 if river_ok else 1)
		return
	var views: Array[View] = []
	var spec := String(args.get("views", "valley:%d,%d,%d,%d,2" % [-design.ext, -design.ext, design.ext, design.ext]))
	for vs: String in spec.split(";", false):
		var nm := vs.get_slice(":", 0)
		var nums := vs.get_slice(":", 1).split(",")
		var v := View.new()
		v.name = nm
		v.rect = Rect2(nums[0].to_float(), nums[1].to_float(), nums[2].to_float() - nums[0].to_float(), nums[3].to_float() - nums[1].to_float())
		v.m = nums[4].to_float()
		v.w = int(v.rect.size.x / v.m)
		v.h = int(v.rect.size.y / v.m)
		v.hgt.resize(v.w * v.h)
		v.mat.resize(v.w * v.h)
		v.wat.resize(v.w * v.h)
		v.wat.fill(-1000.0)
		v.tree.resize(v.w * v.h)
		views.append(v)
	# Profile samples: [road id or "river", Array of [dist, x, z, ground, bed, water]].
	var profiles: Array = []
	if want_profiles:
		for id in design.road_ids:
			if int(design.road_kinds[id]) == 1:
				profiles.append([id, _along(design.road_splines[id] as PackedVector2Array, 2.0)])
		profiles.append(["river", _along(design.river_spline, 2.0)])
	# Belorgard's own water, as its overworld draws it (its falls' ledges among it).
	var bel_gen := VoxelOverworld.new()
	bel_gen.field = bel.voxel_field
	# Pages, one at a time.
	var pages: Array[Vector2i] = [Vector2i.ZERO]
	pages.append_array(design.open_pages())
	var built := 0
	for p in pages:
		var pr := RegionGrid.page_rect(p)
		var needed := false
		for v in views:
			if v.rect.intersects(pr):
				needed = true
		for pf: Array in profiles:
			for s: Array in pf[1]:
				if pr.has_point(Vector2(s[1], s[2])):
					needed = true
					break
		if not needed:
			continue
		var f: VoxelTerrainField = bel.voxel_field
		var pfld: RegionPageField = null
		if p != Vector2i.ZERO:
			pfld = RegionPageField.new()
			pfld.setup_page(design, p, seed_v, use_native)
			for sz in range(-1, 2):
				for sx in range(-1, 2):
					var side := Vector2i(sx, sz)
					var q := p + side
					if side == Vector2i.ZERO:
						continue
					if q == Vector2i.ZERO:
						pfld.border[side] = RegionPager._strip_of(bel.voxel_field, -side)
					elif q in design.open_pages():
						var nf := RegionPageField.new()
						nf.setup_page(design, q, seed_v, use_native)
						pfld.border[side] = nf.border_strip(-side)
			var t := Time.get_ticks_msec()
			pfld.build_page()
			f = pfld
			built += 1
			print("page %s built in %d ms %s" % [p, Time.get_ticks_msec() - t, pfld.timings])
		for v in views:
			if v.rect.intersects(pr):
				_fill(v, f, pfld, pr)
				if want_trees and pfld != null:
					_trees(v, pfld, pr)
		for pf: Array in profiles:
			for s: Array in pf[1]:
				if pr.has_point(Vector2(s[1], s[2])):
					var x := float(s[1])
					var z := float(s[2])
					s[3] = f.height_at(x, z)
					s[4] = f.design(f.d_bed, x, z) if f.road_edge_at(x, z) < 1.0 else NAN
					if pfld != null:
						s[5] = pfld.water_at(x, z)
					else:
						# Belorgard: the region's water in its upper channel, else its own two levels.
						var rl := design.bel_reach_level(x, z)
						s[5] = rl if rl > -999.0 else bel_gen.water_top_at(x, z)
	bel_gen.free()
	for v in views:
		_write(v, out_dir)
	for pf: Array in profiles:
		_write_profile(String(pf[0]), pf[1], out_dir)
	print("dump_region_world: %d pages built, %d ms" % [built, Time.get_ticks_msec() - t0])
	quit(0)


## Points every `step` metres along a polyline: [dist, x, z, ground, bed, water].
static func _along(poly: PackedVector2Array, step: float) -> Array:
	var out: Array = []
	var dist := 0.0
	var carry := 0.0
	for i in poly.size() - 1:
		var a := poly[i]
		var b := poly[i + 1]
		var l := a.distance_to(b)
		var t := carry
		while t < l:
			var p := a.lerp(b, t / maxf(l, 0.001))
			out.append([dist + t, p.x, p.y, NAN, NAN, -1000.0])
			t += step
		carry = t - l
		dist += l
	return out


func _fill(v: View, f: VoxelTerrainField, pfld: RegionPageField, pr: Rect2) -> void:
	var r := v.rect.intersection(pr)
	var i0 := int(floor((r.position.x - v.rect.position.x) / v.m))
	var i1 := mini(int(ceil((r.end.x - v.rect.position.x) / v.m)), v.w)
	var j0 := int(floor((r.position.y - v.rect.position.y) / v.m))
	var j1 := mini(int(ceil((r.end.y - v.rect.position.y) / v.m)), v.h)
	var rows := j1 - j0
	var grp := WorkerThreadPool.add_group_task(func(k: int) -> void:
		var j := j0 + k
		var z := v.rect.position.y + (float(j) + 0.5) * v.m
		if z < pr.position.y or z >= pr.end.y:
			return
		for i in range(i0, i1):
			var x := v.rect.position.x + (float(i) + 0.5) * v.m
			if x < pr.position.x or x >= pr.end.x:
				continue
			var ci := int(floor((x - f.x0) * 4.0))
			var cj := int(floor((z - f.z0) * 4.0))
			v.hgt[j * v.w + i] = float(f.cell_h(ci, cj)) * 0.25
			v.mat[j * v.w + i] = f.cell_m(ci, cj)
			if pfld != null:
				v.wat[j * v.w + i] = Water.top(pfld, int(floor((x - f.x0) * 2.0)), int(floor((z - f.z0) * 2.0)))
			else:
				var wl := bel.WATER_LEVEL if z > -176.0 else VoxelOverworld.UPPER_WATER_Y
				var rl := Water.reach_top(design, f, int(floor((x - f.x0) * 2.0)), int(floor((z - f.z0) * 2.0)))
				if rl > -999.0:
					v.wat[j * v.w + i] = rl
				elif f.river_edge_at(x, z) < 3.0 and float(f.cell_h(ci, cj)) * 0.25 < wl - 0.1:
					v.wat[j * v.w + i] = wl,
		rows, -1, true, "dump fill")
	WorkerThreadPool.wait_for_group_task_completion(grp)


## The flora scatter of the page's blocks, as the pager runs it.
func _trees(v: View, pfld: RegionPageField, pr: Rect2) -> void:
	var blocks: Array = []
	for bz in 4:
		for bx in 4:
			var br := RegionGrid.block_rect(pfld.page, Vector2i(bx, bz))
			if br.intersects(v.rect):
				blocks.append(br)
	var outs: Array = []
	outs.resize(blocks.size())
	var grp := WorkerThreadPool.add_group_task(func(k: int) -> void:
		var gen := VoxelOverworld.new()
		gen.landscape = design
		gen.field = pfld
		gen.world_seed = seed_v + pfld.page.x * 7919 + pfld.page.y * 104729
		gen._page = true
		var buckets := {}
		gen.scatter_flora(buckets, blocks[k])
		outs[k] = buckets
		gen.free(),
		blocks.size(), -1, true, "dump flora")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	for buckets: Dictionary in outs:
		for key: String in buckets:
			var vname := key.get_slice("|", 2)
			var code := 4
			if vname.begins_with("oak"):
				code = 1
			elif vname.begins_with("birch"):
				code = 2
			elif vname.begins_with("pine"):
				code = 3
			var blob := 1 if v.m >= 1.5 or code == 4 else int(round(1.5 / v.m))     # a crown some 3 m across
			for xf: Transform3D in buckets[key]:
				var i := int(floor((xf.origin.x - v.rect.position.x) / v.m))
				var j := int(floor((xf.origin.z - v.rect.position.y) / v.m))
				if i >= 0 and j >= 0 and i < v.w and j < v.h:
					v.count[code] += 1
				for dj in range(-blob + 1, blob):
					for di in range(-blob + 1, blob):
						if i + di >= 0 and j + dj >= 0 and i + di < v.w and j + dj < v.h and absi(di) + absi(dj) < blob * 2 - 1:
							v.tree[(j + dj) * v.w + i + di] = code


func _shade(v: View, i: int, j: int) -> float:
	var a := v.hgt[j * v.w + maxi(i - 1, 0)]
	var b := v.hgt[j * v.w + mini(i + 1, v.w - 1)]
	var c := v.hgt[maxi(j - 1, 0) * v.w + i]
	var d := v.hgt[mini(j + 1, v.h - 1) * v.w + i]
	# Light from the north-west.
	var s := ((a - b) + (c - d)) / (2.0 * v.m)
	return clampf(1.0 + s * 0.55, 0.45, 1.5)


func _write(v: View, out_dir: String) -> void:
	M.ensure_tables()
	var ground := Image.create(v.w, v.h, false, Image.FORMAT_RGB8)
	var relief := Image.create(v.w, v.h, false, Image.FORMAT_RGB8)
	var tree_col := [Color.BLACK, Color8(34, 92, 36), Color8(178, 196, 72), Color8(10, 44, 52), Color8(92, 84, 60)]
	var lo := INF
	var hi := -INF
	for k in v.hgt.size():
		lo = minf(lo, v.hgt[k])
		hi = maxf(hi, v.hgt[k])
	for j in v.h:
		var z := v.rect.position.y + (float(j) + 0.5) * v.m
		for i in v.w:
			var x := v.rect.position.x + (float(i) + 0.5) * v.m
			var k := j * v.w + i
			var sh := _shade(v, i, j)
			var c: Color = M.top_color(v.mat[k]).linear_to_srgb()
			c = Color(c.r * sh, c.g * sh, c.b * sh)
			var hgt := v.hgt[k]
			var t := clampf((hgt - lo) / maxf(hi - lo, 1.0), 0.0, 1.0)
			var rc := Color(0.55 + 0.4 * t, 0.62 + 0.3 * t, 0.5 + 0.42 * t) * sh
			# Contours every 5 m (20 m bolder).
			var here := floorf(hgt / 5.0)
			if i + 1 < v.w and j + 1 < v.h and (floorf(v.hgt[k + 1] / 5.0) != here or floorf(v.hgt[k + v.w] / 5.0) != here):
				rc = rc * (0.55 if int(here) % 4 == 0 or floorf(v.hgt[k + 1] / 20.0) != floorf(hgt / 20.0) else 0.78)
			if v.wat[k] > -999.0:
				var depth := clampf((v.wat[k] - hgt) / 2.5, 0.0, 1.0)
				c = Color(0.25, 0.5, 0.62).lerp(Color(0.08, 0.22, 0.36), depth)
				rc = Color(0.3, 0.55, 0.85)
			elif v.tree[k] > 0:
				c = tree_col[v.tree[k]]
			ground.set_pixel(i, j, Color(c.r, c.g, c.b))
			relief.set_pixel(i, j, Color(rc.r, rc.g, rc.b))
	# Overlays on the relief: roads, bridges, pads, bounds, page borders.
	for id: String in design.road_splines:
		var col := Color8(90, 50, 20) if int(design.road_kinds.get(id, 1)) == 1 else Color8(170, 120, 60)
		var poly: PackedVector2Array = design.road_splines[id]
		for q in poly.size() - 1:
			_line(relief, v, poly[q], poly[q + 1], col)
	for bg: Dictionary in design.bridges:
		var bp: Vector2 = bg["pos"]
		var bd: Vector2 = bg["dir"]
		_line(relief, v, bp - bd * float(bg["half_len"]), bp + bd * float(bg["half_len"]), Color.WHITE)
	for h: Dictionary in design.hamlets:
		var hp: Vector2 = h["pos"]
		var hr := float(h["radius_m"])
		for a in 64:
			var a0 := TAU * float(a) / 64.0
			var a1 := TAU * float(a + 1) / 64.0
			_line(relief, v, hp + Vector2(cos(a0), sin(a0)) * hr, hp + Vector2(cos(a1), sin(a1)) * hr, Color8(200, 150, 40))
	var hb := design.half
	for sq: Array in [[hb, Color.WHITE], [hb + D.WALL_M, Color8(255, 90, 90)], [256.0, Color8(60, 60, 60)]]:
		var e := float(sq[0])
		var cs := [Vector2(-e, -e), Vector2(e, -e), Vector2(e, e), Vector2(-e, e)]
		for q in 4:
			_line(relief, v, cs[q], cs[(q + 1) % 4], sq[1])
	ground.save_png(out_dir.path_join(v.name + "_ground.png"))
	relief.save_png(out_dir.path_join(v.name + "_relief.png"))
	var mats := {}
	for k in v.mat.size():
		mats[v.mat[k] >> 2] = int(mats.get(v.mat[k] >> 2, 0)) + 1
	var shares: Array = []
	for mk: int in mats:
		if int(mats[mk]) * 200 > v.mat.size():
			shares.append("%s %d%%" % [F.Mat.keys()[mk], int(mats[mk]) * 100 / v.mat.size()])
	print("view %s: %d x %d px at %.2f m, heights %.1f .. %.1f m; trees oak %d, birch %d, pine %d, undergrowth %d; ground %s" % [v.name, v.w, v.h, v.m, lo, hi, v.count[1], v.count[2], v.count[3], v.count[4], ", ".join(shares)])


static func _line(img: Image, v: View, a: Vector2, b: Vector2, col: Color) -> void:
	var pa := (a - v.rect.position) / v.m
	var pb := (b - v.rect.position) / v.m
	var n := int(maxf(absf(pb.x - pa.x), absf(pb.y - pa.y))) + 1
	if n > 20000:
		return
	for k in n + 1:
		var p := pa.lerp(pb, float(k) / float(n))
		var i := int(p.x)
		var j := int(p.y)
		if i >= 0 and j >= 0 and i < v.w and j < v.h:
			img.set_pixel(i, j, col)


## The river against the ground beside it, from the design alone (no page is built; `river_only=1` stops after it):
## every 4 m along the river outside Belorgard's square and inside the plan's bounds,
##   the least depth of the water over the bed in the river's middle (the design's bed; cells round it by 0.125 m);
##   the lowest ground, against the river's level there, on lines square to the course from 16 m to 150 m off either
##     bank edge, every 6 m (places inside Belorgard's square or within 12 m of another stretch of river left out).
## Passes when the water is at least 0.5 m deep everywhere and no ground beside the river lies under its level.
func _river_check() -> bool:
	var sp := design.river_spline
	var least := INF
	var least_at := Vector2.ZERO
	var low := INF
	var low_at := Vector2.ZERO
	var low_from := Vector2.ZERO
	var stations := 0
	var beside := 0
	var under := 0
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	var carry := 0.0
	for i in sp.size() - 1:
		var a := sp[i]
		var b := sp[i + 1]
		var l := a.distance_to(b)
		if l < 0.001:
			continue
		var dir := (b - a) / l
		var t := carry
		while t < l:
			var p := a + dir * t
			t += 4.0
			if maxf(absf(p.x), absf(p.y)) <= 256.0 or maxf(absf(p.x), absf(p.y)) > design.half:
				continue
			var w := design.water_at(p.x, p.y)
			if w < -999.0:
				continue
			stations += 1
			var dpt := w - design.design_height(p.x, p.y)
			if dpt < least:
				least = dpt
				least_at = p
			design._river(p.x, p.y, o)
			var hw := o[D.O_HW]
			for side: float in [-1.0, 1.0]:
				var nrm := Vector2(-dir.y, dir.x) * side
				var off := hw + 16.0
				while off <= hw + 150.0:
					var q := p + nrm * off
					off += 6.0
					if maxf(absf(q.x), absf(q.y)) <= 256.0:
						continue
					design._river(q.x, q.y, o)
					if o[D.O_EDGE] < 12.0:
						continue
					beside += 1
					var g := design.design_height(q.x, q.y) - w
					if g < 0.0:
						under += 1
					if g < low:
						low = g
						low_at = q
						low_from = p
		carry = t - l
	var ok := stations > 0 and least >= 0.5 and low >= 0.0
	print("river check: %s: %d stations; least depth of water over its bed %.2f m at (%.1f, %.1f); ground under river level beside it at %d of %d places, the lowest %.2f m %s the river's level at (%.1f, %.1f), beside (%.1f, %.1f)" % [
		"PASS" if ok else "FAIL", stations, least, least_at.x, least_at.y, under, beside, absf(low), "over" if low >= 0.0 else "under", low_at.x, low_at.y, low_from.x, low_from.y])
	return ok


## Ground (green), road bed (brown) and water (blue) along a line, 2 m a pixel across, 0.25 m a pixel up.
func _write_profile(id: String, samples: Array, out_dir: String) -> void:
	if samples.is_empty():
		return
	var lo := INF
	var hi := -INF
	var steep := 0.0
	var steep_at := 0.0
	var rises := 0
	var prev_w := INF
	var float_min := INF
	var float_at := Vector2.ZERO
	for q in samples.size():
		var s: Array = samples[q]
		if is_nan(float(s[3])):
			continue
		lo = minf(lo, float(s[3]))
		hi = maxf(hi, float(s[3]))
		if q >= 5 and not is_nan(float(samples[q - 5][3])):
			var g := absf(float(s[3]) - float(samples[q - 5][3])) / 10.0
			if g > steep:
				steep = g
				steep_at = float(s[0])
		if float(s[5]) > -999.0:
			if id == "river":
				if float(s[5]) > prev_w + 0.001:
					rises += 1
				prev_w = float(s[5])
				if float(s[5]) - float(s[3]) < float_min:
					float_min = float(s[5]) - float(s[3])
					float_at = Vector2(float(s[1]), float(s[2]))
	if lo == INF:
		return
	var w := samples.size()
	var k := 4.0
	var h := int((hi - lo + 6.0) * k)
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color8(245, 245, 240))
	for q in w:
		var s: Array = samples[q]
		if is_nan(float(s[3])):
			continue
		var gy := int((hi + 3.0 - float(s[3])) * k)
		for y in range(clampi(gy, 0, h - 1), h):
			img.set_pixel(q, y, Color8(120, 150, 90))
		if float(s[5]) > -999.0 and float(s[5]) > float(s[3]):
			for y in range(clampi(int((hi + 3.0 - float(s[5])) * k), 0, h - 1), clampi(gy, 0, h - 1)):
				img.set_pixel(q, y, Color8(70, 130, 200))
		if not is_nan(float(s[4])):
			var by := clampi(int((hi + 3.0 - float(s[4])) * k), 0, h - 1)
			img.set_pixel(q, by, Color8(110, 60, 20))
		# A tick where the line leaves Belorgard's square or the plan's bounds.
		var cheb := maxf(absf(float(s[1])), absf(float(s[2])))
		if q > 0:
			var pc := maxf(absf(float(samples[q - 1][1])), absf(float(samples[q - 1][2])))
			for e: float in [256.0, design.half]:
				if (cheb - e) * (pc - e) <= 0.0:
					for y in h:
						if y % 3 == 0:
							img.set_pixel(q, y, Color8(200, 60, 60))
	img.save_png(out_dir.path_join("profile_%s.png" % id))
	var extra := ""
	if id == "river":
		extra = "; water rises going downstream at %d samples; least depth of water over its bed %.2f m at (%.1f, %.1f)" % [rises, float_min, float_at.x, float_at.y]
	print("profile %s: %d m long, ground %.1f .. %.1f m, steepest 10 m stretch %.0f%% at %.0f m%s" % [id, int(float(samples[w - 1][0])), lo, hi, steep * 100.0, steep_at, extra])
