extends SceneTree
## Numbers for what cannot be seen headless (docs/slice/b1/PLAN_WORLD.md sections 5e and 5f):
##
##   godot --headless --path game --script res://world/region/tools/region_shape_measure.gd -- [seed=1] \
##       [terraces=1] [pages="1,0;1,1"] [sky=1] [views=24] [far=<m>]
##
## terraces=1  How long the terrace steps run. Each listed page is built twice, with RegionPageField.terrace as it
##             ships and with it empty (every terrace cut on the one set of levels, as before). A step edge is the
##             0.25 m side between two neighbouring cells of different height; a run is a set of step edges with the
##             same pair of heights (the same lower and the same upper level) joined end to end, corners included: one
##             band of one height along a contour. Printed per page, for 0.5 m steps (a turf lip over a course of
##             earth: the dark band), for taller ones (rock) and for all steps (a 0.25 m step is turf alone): the length in km, the share of it on runs longer than 16 m
##             and than 48 m, the run an average metre of step belongs to, the longest run; and how many step edges
##             are 0.75 m and taller (what a walker cannot take): the grade check.
## sky=1       What a viewer on reachable ground sees past the far ground and the ring. Reachable is the wall walk's
##             definition (test_region_pages._wall_walk): the design's ground on a 2 m grid, from Belorgard over every
##             place whose slope over 4 m is at most 0.42, out to the unseen wall. From the `views` highest reachable
##             places at least 120 m apart (eye 2.6 m up: a rider), on 360 bearings, the sight line over the open
##             pages' ground and the ring to where the ring ends: on how many bearings all the ground lies under the
##             eye's own level (the viewer then looks past the ring's end, down at nothing), how deep that band is,
##             and how far off the ground that makes the skyline lies at the most (the far plane a closed skyline needs).
## anywhere=1  The sky check from any ground inside the unseen wall, walkable or not (a climber who jumps up every
##             rock step: the worst case), instead of the wall walk's reachable ground.
## climb=<s> The sky check from the ground a climber reaches: the wall walk with this slope limit (over 4 m) instead
##             of 0.42. 1.0 is a player who jumps and mantles every 1 m terrace (jump 0.65 m, mantle 0.5 m); steeper
##             ground is cut in 1.5 m steps, which nobody climbs.
## eye=<m>     The eye's height over the ground for the sky check (default 2.6, a rider).

const D := preload("res://world/region/region_design.gd")
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var rg: RegionPager
var anywhere := false                 # anywhere=1: the sky check from any ground inside the unseen wall
var climb := 0.42                     # climb=: the wall walk's slope limit for the sky check
var eye_up := 2.6                     # eye=: the eye's height over the ground for the sky check
var cut_far := 0.0                    # far=: the far plane the sky check cuts at (default the cameras' own, GraphicsQuality.view_far_m)
var bel: VoxelTerrainField


func _initialize() -> void:
	call_deferred(&"_run")


func _strip(page: Vector2i, side: Vector2i, terr: bool) -> Array:
	if page == Vector2i.ZERO:
		return RegionPager._strip_of(bel, side)
	var f := RegionPageField.new()
	f.setup_page(rg.design, page, rg.seed_val, rg.use_native)
	if not terr:
		f.terrace = PackedFloat64Array()
	f.high_priority = true
	return f.border_strip(side)


func _page(p: Vector2i, terr: bool) -> RegionPageField:
	var f := RegionPageField.new()
	f.setup_page(rg.design, p, rg.seed_val, rg.use_native)
	if not terr:
		f.terrace = PackedFloat64Array()
	f.high_priority = true
	for side in SIDES:
		var q := p + side
		if q == Vector2i.ZERO or q in rg.open_pages:
			f.border[side] = _strip(q, -side, terr)
	RegionPager.close_corners(f.border)
	f.build_page()
	return f


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		var eq := a.find("=")
		if eq > 0:
			args[a.substr(0, eq)] = a.substr(eq + 1)
	var seed_v := String(args.get("seed", "1")).to_int()
	var vw := ValleyWorld.new()
	root.add_child(vw)
	var opts := {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false}
	if args.has("seed"):
		opts["seed"] = seed_v
	vw.build_valley(null, 0, opts)
	rg = vw.region
	if rg == null:
		print("shape_measure: no region")
		quit(1)
		return
	bel = vw.landscape.voxel_field
	print("shape_measure: seed %d, kernel %s, design setup %d ms %s" % [rg.seed_val, rg.use_native and RegionPageField.kernel_ok(), rg.design.setup_ms, str(rg.design.setup_split)])
	if String(args.get("terraces", "1")) != "0":
		for s: String in String(args.get("pages", "1,0;1,1")).split(";", false):
			var xy := s.split(",")
			var p := Vector2i(int(xy[0]), int(xy[1]))
			for terr: bool in [false, true]:
				var f := _page(p, terr)
				_terraces(f, "page %d,%d %s" % [p.x, p.y, "broken up" if terr else "one set of levels"])
	cut_far = String(args.get("far", "0")).to_float()
	if cut_far <= 0.0:
		cut_far = GraphicsQuality.view_far_m()
	anywhere = String(args.get("anywhere", "0")) == "1"
	eye_up = String(args.get("eye", "2.6")).to_float()
	climb = String(args.get("climb", "0.42")).to_float()
	if String(args.get("sky", "1")) != "0":
		_sky(rg.design, String(args.get("views", "24")).to_int())
	vw.queue_free()
	quit(0)


## Step-edge runs of a built page (see the header).
func _terraces(f: RegionPageField, what: String) -> void:
	var n := VoxelTerrainField.N
	var hs := PackedInt32Array()
	hs.resize(n * n)
	for t in VoxelTerrainField.TILES * VoxelTerrainField.TILES:
		var th: PackedInt32Array = f.tiles_h[t]
		var ti := t % VoxelTerrainField.TILES
		var tj := t / VoxelTerrainField.TILES
		var ts := VoxelTerrainField.TILE
		for j in ts:
			for i in ts:
				hs[(tj * ts + j) * n + ti * ts + i] = th[j * ts + i]
	# Edges: [vertex a, vertex b, key]; vertices on the (n + 1) lattice.
	var parent := PackedInt32Array()
	var ekey := PackedInt64Array()
	var etall := PackedByteArray()
	var seen := {}
	var vn := n + 1
	var by_d := [0, 0, 0, 0, 0]
	var find := func(e: int) -> int:
		while parent[e] != e:
			parent[e] = parent[parent[e]]
			e = parent[e]
		return e
	for j in n:
		for i in n:
			var c := hs[j * n + i]
			for dir in 2:
				if (dir == 0 and i == n - 1) or (dir == 1 and j == n - 1):
					continue
				var o := hs[j * n + i + 1] if dir == 0 else hs[(j + 1) * n + i]
				if o == c:
					continue
				var d := absi(o - c)
				by_d[mini(d, 4)] += 1
				var key := (int(mini(c, o) + 8192) << 14) | int(maxi(c, o) + 8192)
				var va := j * vn + i + 1 if dir == 0 else (j + 1) * vn + i
				var vb := (j + 1) * vn + i + 1
				var e := parent.size()
				parent.append(e)
				ekey.append(key)
				etall.append(mini(d, 4))
				for v: int in [va, vb]:
					var k := (v << 28) | key
					if seen.has(k):
						var ra: int = find.call(int(seen[k]))
						var rb: int = find.call(e)
						if ra != rb:
							parent[rb] = ra
					else:
						seen[k] = e
	var size := {}
	for e in parent.size():
		var r: int = find.call(e)
		size[r] = int(size.get(r, 0)) + 1
	var out: Array[String] = []
	for cls in 3:
		var total := 0
		var over16 := 0
		var over48 := 0
		var wsum := 0.0
		var longest := 0
		for r: int in size:
			if (cls == 0 and etall[r] != 2) or (cls == 1 and etall[r] < 3):
				continue
			var m: int = size[r]
			total += m
			wsum += float(m) * float(m)
			longest = maxi(longest, m)
			if m > 64:
				over16 += m
			if m > 192:
				over48 += m
		out.append("%s: %.1f km, %.0f%% on runs over 16 m, %.0f%% over 48 m, an average metre lies on a run of %.0f m, longest %.0f m" % [
			["0.5 m steps", "steps of 0.75 m and more", "all steps"][cls], float(total) * 0.25 / 1000.0, 100.0 * float(over16) / maxf(float(total), 1.0),
			100.0 * float(over48) / maxf(float(total), 1.0), wsum / maxf(float(total), 1.0) * 0.25, float(longest) * 0.25])
	print("shape_measure: terraces, %s: %s; step edges by height 0.25 m %d, 0.5 m %d, 0.75 m %d, 1 m and more %d" % [what, "; ".join(out), by_d[1], by_d[2], by_d[3], by_d[4]])
	# The dark band: a 0.5 m turf step shows a course of earth under its one voxel of grass unless the grass hangs
	# over the whole lip (VoxelTerrainMesher.lip_drape, RegionPageField.lip; empty lip when `what` is the old cut).
	VoxelTerrainMesher.ensure_tables()
	var lp: PackedFloat64Array = f.lip if what.ends_with("broken up") else PackedFloat64Array()
	var turf2 := 0
	var dark := 0
	for j in n - 1:
		for i in n - 1:
			var c := hs[j * n + i]
			for dir in 2:
				var o := hs[j * n + i + 1] if dir == 0 else hs[(j + 1) * n + i]
				if absi(o - c) != 2:
					continue
				var ui := i if c > o else (i + 1 if dir == 0 else i)
				var uj := j if c > o else (j if dir == 0 else j + 1)
				var t := (uj / VoxelTerrainField.TILE) * VoxelTerrainField.TILES + ui / VoxelTerrainField.TILE
				var mb := int((f.tiles_m[t] as PackedByteArray)[(uj % VoxelTerrainField.TILE) * VoxelTerrainField.TILE + ui % VoxelTerrainField.TILE])
				if VoxelTerrainMesher._class[mb >> 2] != 0:
					continue
				turf2 += 1
				var dr := 1 if lp.is_empty() else VoxelTerrainMesher.lip_drape(lp, f.x0 + (float(ui) + 0.5) * 0.25, f.z0 + (float(uj) + 0.5) * 0.25)
				if dr < 2:
					dark += 1
	print("shape_measure: lips, %s: %d edges of 0.5 m turf step, %d (%.0f %%) show the earth band under the grass" % [what, turf2, dark, 100.0 * float(dark) / maxf(1.0, float(turf2))])


## The reachable ground (the wall walk's definition) as [heights (w * w), flags (2 where reached), w, cell, lim].
static func reachable(design: RegionDesign, max_slope := 0.42) -> Array:
	var lim := design.half + D.WALL_M
	var c := 2.0
	var n := int(lim * 2.0 / c)
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var at := PackedInt32Array()
	for j in range(-2, n + 2):
		var z := -lim + (float(j) + 0.5) * c
		for i in range(-2, n + 2):
			var x := -lim + (float(i) + 0.5) * c
			if maxf(absf(x), absf(z)) > 258.0:
				xs.append(x)
				zs.append(z)
				at.append((j + 2) * (n + 4) + i + 2)
	var hs := design.design_heights(xs, zs)
	var w := n + 4
	var h := PackedFloat32Array()
	h.resize(w * w)
	for k in at.size():
		h[at[k]] = hs[k]
	var open := PackedByteArray()
	open.resize(w * w)
	for j in range(2, n + 2):
		for i in range(2, n + 2):
			var k := j * w + i
			var x := -lim + (float(i - 2) + 0.5) * c
			var z := -lim + (float(j - 2) + 0.5) * c
			if maxf(absf(x), absf(z)) < 262.0:
				open[k] = 1
				continue
			var gx := (h[k + 1] - h[k - 1]) / (2.0 * c)
			var gz := (h[k + w] - h[k - w]) / (2.0 * c)
			if gx * gx + gz * gz <= max_slope * max_slope:
				open[k] = 1
	var queue := PackedInt32Array([(n / 2 + 2) * w + n / 2 + 2])
	open[queue[0]] = 2
	var head := 0
	while head < queue.size():
		var k := queue[head]
		head += 1
		for d: int in [1, -1, w, -w]:
			if open[k + d] == 1:
				open[k + d] = 2
				queue.append(k + d)
	return [h, open, w, c, lim]


## The ring's ground as it is drawn: the vista height in the ring's 4 m steps.
static func _ring_y(design: RegionDesign, x: float, z: float) -> float:
	return roundf(design.sample_vista_height(x, z) / VoxelOverworld.RING_STEP) * VoxelOverworld.RING_STEP


func _sky(design: RegionDesign, views: int) -> void:
	var r := reachable(design, climb)
	var h: PackedFloat32Array = r[0]
	var open: PackedByteArray = r[1]
	var w: int = r[2]
	var c: float = r[3]
	var lim: float = r[4]
	# The highest reachable places, at least 120 m apart.
	var order: Array = []
	for k in open.size():
		var i0 := k % w
		var j0 := k / w
		if open[k] == 2 or (anywhere and i0 >= 2 and j0 >= 2 and i0 < w - 2 and j0 < w - 2):
			var i := k % w
			var j := k / w
			var x := -lim + (float(i - 2) + 0.5) * c
			var z := -lim + (float(j - 2) + 0.5) * c
			if maxf(absf(x), absf(z)) > 262.0:
				order.append([h[k], x, z])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var pts: Array = []
	for o: Array in order:
		var far := true
		for p: Array in pts:
			if Vector2(p[1], p[2]).distance_to(Vector2(o[1], o[2])) < 120.0:
				far = false
				break
		if far:
			pts.append(o)
			if pts.size() >= views:
				break
	var edge := design.ext + 768.0
	var worst_n := 0
	var worst_band := 0.0
	var worst_at := Vector3.ZERO
	var worst_bearing := 0.0
	var open_views := 0
	var need_far := 0.0
	var need_at := Vector3.ZERO
	var lowest_sky := INF           # the least skyline angle met anywhere (degrees over the eye's level)
	var cut_views := 0
	var cut_worst := 0
	var cut_band := 0.0
	var cut_at := Vector3.ZERO
	var cut_bearing := 0.0
	for p: Array in pts:
		var eye := float(p[0]) + eye_up
		var ex := float(p[1])
		var ez := float(p[2])
		var n_open := 0
		var cut_n := 0
		for b in 360:
			var a := TAU * float(b) / 360.0
			var dx := sin(a)
			var dz := -cos(a)
			# How far to the ring's end on this bearing.
			var reach := INF
			if absf(dx) > 0.000001:
				reach = minf(reach, ((edge if dx > 0.0 else -edge) - ex) / dx)
			if absf(dz) > 0.000001:
				reach = minf(reach, ((edge if dz > 0.0 else -edge) - ez) / dz)
			var xs := PackedFloat64Array()
			var zs := PackedFloat64Array()
			var ds := PackedFloat64Array()
			var d := 6.0
			while d < reach:
				xs.append(ex + dx * d)
				zs.append(ez + dz * d)
				ds.append(d)
				d += 6.0 if d < 400.0 else 12.0
			var best := -INF
			var best_d := 0.0
			var hh := PackedFloat64Array()
			# Inside Belorgard's square the design answers point by point; outside, in one call.
			hh.resize(xs.size())
			for q in xs.size():
				if maxf(absf(xs[q]), absf(zs[q])) <= design.ext:
					hh[q] = design.design_height(xs[q], zs[q])
				else:
					hh[q] = _ring_y(design, xs[q], zs[q])
			for q in xs.size():
				var t := (hh[q] - eye) / ds[q]
				if t > best:
					best = t
					best_d = ds[q]
			# The same with the view cut at the player's far plane.
			var cut := -INF
			for q in xs.size():
				if ds[q] > cut_far:
					break
				cut = maxf(cut, (hh[q] - eye) / ds[q])
			if cut < 0.0:
				cut_n += 1
				if -rad_to_deg(atan(cut)) > cut_band:
					cut_band = -rad_to_deg(atan(cut))
					cut_at = Vector3(ex, eye, ez)
					cut_bearing = float(b)
			var deg := rad_to_deg(atan(best))
			lowest_sky = minf(lowest_sky, deg)
			if best < 0.0:
				n_open += 1
				if -deg > worst_band:
					worst_band = -deg
					worst_at = Vector3(ex, eye, ez)
					worst_bearing = float(b)
			elif best_d > need_far:
				need_far = best_d
				need_at = Vector3(ex, eye, ez)
		if n_open > 0:
			open_views += 1
		worst_n = maxi(worst_n, n_open)
		if cut_n > 0:
			cut_views += 1
		cut_worst = maxi(cut_worst, cut_n)
	print("shape_measure: sky (%s, eye %.1f m up): %d viewpoints, the highest reachable ground %.1f m at (%.0f, %.0f), the lowest of them %.1f m; from %d of them the view passes the ring's end under the eye's level on some bearing (%d bearings of 360 at the worst; the deepest band %.2f degrees, from (%.0f, %.0f) at eye %.1f m, bearing %.0f); the lowest skyline met stands %.2f degrees over the eye; the furthest skyline ground lies %.0f m from its viewer at (%.0f, %.0f)" % [
		"any ground inside the wall" if anywhere else "reachable ground, slope %.2f" % climb, eye_up, pts.size(), float(pts[0][0]) if not pts.is_empty() else 0.0, float(pts[0][1]) if not pts.is_empty() else 0.0, float(pts[0][2]) if not pts.is_empty() else 0.0,
		float(pts[pts.size() - 1][0]) if not pts.is_empty() else 0.0, open_views, worst_n, worst_band, worst_at.x, worst_at.z, worst_at.y, worst_bearing, lowest_sky, need_far, need_at.x, need_at.z])
	print("shape_measure: sky: the highest ground inside the wall %.1f m (a 16 m lattice and the wall's line), the ring's rim at least %.1f m" % [design.top_y, design.rim_y])
	print("shape_measure: sky, cut at the player's far plane (%.0f m): from %d of the %d viewpoints all the ground within it lies under the eye's level on some bearing (%d bearings of 360 at the worst); the deepest band of nothing under the horizon is %.2f degrees, from (%.0f, %.0f) at eye %.1f m, bearing %.0f. RegionDesign.view_far_m() is %.0f m" % [
		cut_far, cut_views, pts.size(), cut_worst, cut_band, cut_at.x, cut_at.z, cut_at.y, cut_bearing, design.view_far_m()])
