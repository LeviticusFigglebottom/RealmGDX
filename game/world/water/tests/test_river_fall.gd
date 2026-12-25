extends SceneTree
## The open country's river goes down without a step (RegionDesign.river_fall, WaterSurface.mesh `level_at`): it stood in the river
## as a pale bar from bank to bank at every quarter metre of its fall.
##   F  no face of water stands up in it but at a fall; (fault) the sheet made from the cells' own levels is full of them
##   J  at Belorgard's border, up the river and down, and at a border between two pages on each side farther out: the two sheets
##      meet at the same height, and neither takes the border for a bank (its distance to the bank, its broken water)
##   O  one height: what the pager tells a swimmer, a horse, a drinker or an angler is the sheet as it is drawn; (fault) the cells'
##      own level is not
##   B  at the banks: the sheet's edge never hangs over lower ground, nor does a dry strip lie under the level beside it
## godot --headless --path game --script res://world/water/tests/test_river_fall.gd [-- seed=1]

const RegionWater := preload("res://world/region/region_water.gd")

var checks := 0
var fails := 0
var bel: ValleyLandscapeBuilder
var d: RegionDesign
var rg: RegionPager
var flow: WaterFlow


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


func _field(pid: Vector2i) -> RegionPageField:
	if rg.pages.has(pid):
		return (rg.pages[pid] as RegionPager.Page).field
	var f := RegionPageField.new()
	f.setup_page(d, pid, d.seed_val)
	f.build_page()
	var pg := RegionPager.Page.new()
	pg.field = f
	pg.ready = true
	rg.pages[pid] = pg
	return f


## The sheets of the page's tiles within 40 m of `at`.
func _sheets(pid: Vector2i, at: Vector2) -> Array:
	var f := _field(pid)
	var out: Array = []
	for t in 64:
		var r := Rect2(f.x0 + float(t % 8) * 64.0, f.z0 + float(t / 8) * 64.0, 64.0, 64.0)
		if r.grow(40.0).has_point(at):
			var a := RegionWater.tile(f, t, flow)
			if not a.is_empty():
				out.append(a)
	return out


## Corners of the flat water on the line x or z = `line`, within 40 m of `at`: half metre along it -> [height, bank, churn].
func _seam(sheets: Array, axis: int, line: float, at: Vector2) -> Dictionary:
	var out := {}
	for a: Array in sheets:
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		for q in v.size():
			var p := Vector2(v[q].x, v[q].z)
			if c[q].a > 0.5 and n[q].y > 0.5 and absf(p[axis] - line) < 0.001 and p.distance_to(at) < 40.0:
				out[roundi(p[1 - axis] * 2.0)] = [v[q].y, uv[q].x, c[q].g]
	return out


var said := 0
var where: Array[String] = []
var low: Array[String] = []


## [upright faces lower than half a metre, corners of flat water, the steepest fall over one cell]. `tell`: where they stand.
func _bars(sheets: Array, tell := false) -> Array:
	var out: Array = [0, 0, 0.0]
	for a: Array in sheets:
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for q in range(0, v.size(), 4):
			if c[q].a < 0.5:
				continue
			if n[q].y < 0.5:
				if absf(v[q].y - v[q + 2].y) < 0.5 and absf(v[q].z - ValleyLandscapeBuilder.FALLS_LIP_Z) > 2.0:      # (the lip of Belorgard's own falls is one)
					out[0] += 1
					if low.size() < 30 and tell:
						var p := (v[q] + v[q + 2]) * 0.5
						var over := p + n[q] * 0.25
						var under := p - n[q] * 0.25
						var bf := bel.voxel_field
						low.append("(%.2f, %.2f) to %s %.2f..%.2f; ground %.2f, beyond %.2f; edge %.2f, beyond %.2f" % [p.x, p.z, "ENWS"[int(n[q].x < -0.5) * 2 + int(absf(n[q].z) > 0.5) * (1 if n[q].z < 0.0 else 3)],
							minf(v[q].y, v[q + 2].y), maxf(v[q].y, v[q + 2].y), bf.surface_at(under.x, under.z), bf.surface_at(over.x, over.z), bf.river_edge_at(under.x, under.z), bf.river_edge_at(over.x, over.z)])
						var o := PackedFloat64Array()
						o.resize(RegionDesign.O_N)
						d._river(p.x, p.z, o)
						print("       a low face at %s, %.2f m: %.1f m from the river's edge, its cells there %.2f, the nearest fall %.0f m off" % [p.snappedf(0.01), absf(v[q].y - v[q + 2].y), o[RegionDesign.O_EDGE],
							d.water_at(p.x, p.z), d.falls.reduce(func(m: float, fl: Dictionary) -> float: return minf(m, (fl["pos"] as Vector2).distance_to(Vector2(p.x, p.z))), 9999.0)])
			else:
				out[1] += 4
				out[2] = maxf(out[2], absf(v[q].y - v[q + 2].y))
	return out


func _run() -> void:
	var sd := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.substr(5))
	bel = ValleyLandscapeBuilder.new()
	bel.prepare(sd, &"temperate_meadow", true)
	d = RegionDesign.new()
	d.setup(bel, sd, RegionDesign.make_plan(sd), true)
	rg = RegionPager.new()
	rg.design = d
	rg.bel = bel
	flow = RegionWater.flow_of(d)
	rg.water_flow = flow
	var reach := RegionWater.reach(d, bel.voxel_field, WaterFlow.belorgard(bel))
	# Where the river crosses a border: [point, axis, the page on either side], walked upstream and downstream from Belorgard.
	var n := d._rx.size()
	var downhill: bool = d._rs[0] > d._rs[n - 1]
	var at_home: Array = []
	var farther: Array = []
	var got := {}
	for i in n - 1:
		var p := Vector2(d._rx[i], d._rz[i])
		var q := Vector2(d._rx[i + 1], d._rz[i + 1])
		if maxf(absf(p.x), absf(p.y)) > d.half - 8.0 or maxf(absf(q.x), absf(q.y)) > d.half - 8.0:
			continue
		var a := RegionGrid.page_at(p.x, p.y)
		var b := RegionGrid.page_at(q.x, q.y)
		if a == b or (a.x != b.x and a.y != b.y):
			continue
		var axis := 0 if a.x != b.x else 1
		var r := RegionGrid.page_rect(b)
		var line := r.position[axis] if b[axis] > a[axis] else r.end[axis]
		var at := p.lerp(q, (line - p[axis]) / (q[axis] - p[axis]))
		var home := maxf(absf(p.x), absf(p.y)) < 256.0 or maxf(absf(q.x), absf(q.y)) < 256.0
		(at_home if home else farther).append([at, axis, line, a, b, d._rs[i] >= d._s_mid])
	_ok("J", at_home.size() == 2 and farther.size() >= 2 and not reach.is_empty(), "the river leaves Belorgard at %s and crosses %d borders farther out" % [
		at_home.map(func(c: Array) -> Vector2: return (c[0] as Vector2).snappedf(0.1)), farther.size()])
	for up: bool in [true, false]:
		var there := farther.filter(func(c: Array) -> bool: return c[5] == up)
		if not there.is_empty():
			got[up] = there[-1] if up == downhill else there[0]        # the one nearest Belorgard
	for c: Array in at_home + got.values():
		var at: Vector2 = c[0]
		var sheets: Array = [[], []]
		for k in 2:
			var pr := RegionGrid.page_rect(c[3 + k])
			if maxf(absf(pr.get_center().x), absf(pr.get_center().y)) < 1.0:
				if c[5]:
					sheets[k] = [reach]
			else:
				sheets[k] = _sheets(c[3 + k], at)
		var one := _seam(sheets[0], c[1], c[2], at)
		var two := _seam(sheets[1], c[1], c[2], at)
		var name := "%s of (%.0f, %.0f)" % ["up the river" if c[5] else "down the river", at.x, at.y]
		if one.is_empty() != two.is_empty() and not c[5]:             # Belorgard's own water: one level
			var worst0 := 0.0
			var side: Dictionary = two if one.is_empty() else one
			for k: int in side:
				worst0 = maxf(worst0, absf(float(side[k][0]) - bel.voxel_field.water_level))
			_ok("J", side.size() > 12 and worst0 < 0.002, "%s: %d corners at Belorgard's own level, at most %.4f m off" % [name, side.size(), worst0])
			continue
		var both := 0
		var worst := 0.0
		var bank := 0
		var broken := 0.0
		var mid := 0
		for k: int in one:
			if not two.has(k):
				continue
			both += 1
			worst = maxf(worst, absf(float(one[k][0]) - float(two[k][0])))
			broken = maxf(broken, absf(float(one[k][2]) - float(two[k][2])))
			# Midstream on one side and at a bank on the other: foam along the border.
			if maxf(one[k][1], two[k][1]) > 1.6:
				mid += 1
				bank += 1 if minf(one[k][1], two[k][1]) < 0.8 else 0
		_ok("J", both > 12 and worst < 0.002, "%s: %d corners of both sheets, at most %.4f m apart (%d and %d on one side only)" % [name, both, worst, one.size() - both, two.size() - both])
		_ok("J", mid > 5 and bank == 0 and broken < 0.12, "%s: %d corners in midstream, %d of them a bank to one side; broken water differs by at most %.2f" % [name, mid, bank, broken])
	# Where the country's river hands over to Belorgard's own water above the falls: one line, one height, the whole way across.
	var foot := _seam([reach], 1, VoxelOverworld.UPPER_FOOT_Z, Vector2(ValleyLandscapeBuilder.WATERFALL_CENTER.x, VoxelOverworld.UPPER_FOOT_Z))
	var gap := 0.0
	for k: int in foot:
		gap = maxf(gap, absf(float(foot[k][0]) - VoxelOverworld.UPPER_WATER_Y))
	_ok("J", bel.land_rev < VoxelTerrainField.SPRAY_REV or (foot.size() > 12 and gap < 0.002), "above the falls: %d corners at the level of Belorgard's own water there, at most %.4f m off" % [foot.size(), gap])
	# The whole of the pages that were built.
	var all: Array = [reach]
	var cells := [0, 0, 0, 0, 0.0]          # corners asked, off, dry strips, off by the cells' own level, worst
	var t0 := Time.get_ticks_msec()
	_height(bel.voxel_field, reach, cells)
	var hung: int = cells[2]
	cells[2] = 0
	# The same channel with its steps: what hangs over lower ground there hangs by the cells' own rule (3 m from the river's edge).
	var even: PackedFloat64Array = d.bel_reach["fall"]
	d.bel_reach["fall"] = d.bel_reach["level"]
	var before := [0, 0, 0, 0, 0.0]
	_height(bel.voxel_field, RegionWater.reach(d, bel.voxel_field, WaterFlow.belorgard(bel)), before)
	d.bel_reach["fall"] = even
	_ok("O", int(cells[0]) > 500 and int(cells[1]) == 0, "in Belorgard's upper channel %d places, %d of them told another height: %s" % [cells[0], cells[1], "; ".join(where)])
	_ok("B", hung <= int(before[2]) + 2, "in Belorgard's upper channel %d edges of the sheet hang over ground a hand lower; with its steps %d" % [hung, before[2]])
	for pid: Vector2i in rg.pages:
		var f := (rg.pages[pid] as RegionPager.Page).field
		for t in 64:
			var a := RegionWater.tile(f, t, flow)
			if a.is_empty():
				continue
			all.append(a)
			_height(f, a, cells)
	var ms := Time.get_ticks_msec() - t0
	var falls := 0
	var bars := _bars(all, true)
	for pid: Vector2i in rg.pages:
		for fl: Dictionary in d.falls:
			falls += 1 if RegionGrid.page_rect(pid).has_point(fl["pos"]) else 0
	_ok("F", int(bars[1]) > 20000 and int(bars[0]) == 0, "%d pages, %d falls on them: %d low faces across %d corners of water; at most %.3f m down over one quad (%d ms): %s" % [rg.pages.size(), falls, bars[0], bars[1], bars[2], ms, "; ".join(low)])
	_ok("O", int(cells[0]) > 5000 and int(cells[1]) == 0, "%d places in the river: the pager's height is the sheet's at all but %d (worst %.4f m)" % [cells[0], cells[1], cells[4]])
	_ok("O", int(cells[3]) > 1000, "(fault) told by the cells' own level %d would be off" % cells[3])
	_ok("B", int(cells[2]) * 500 < int(cells[0]), "%d edges of the sheet hang over ground a hand lower" % cells[2])
	# The fault: the sheet made as it was, from the cells' levels.
	var was := 0
	for pid: Vector2i in rg.pages:
		var f := (rg.pages[pid] as RegionPager.Page).field
		for t in 64:
			var s := _stepped(f, t)
			if not s.is_empty():
				was += int(_bars([s])[0])
	_ok("F", was > 50, "(fault) from the cells' own levels: %d low faces" % was)
	rg.pages.clear()
	rg.free()
	print("SUMMARY test_river_fall: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)


func _stepped(f: RegionPageField, t: int) -> Array:
	const L := RegionWater.L
	const G := RegionWater.G
	var tops := PackedFloat32Array()
	tops.resize((L + G * 2) * (L + G * 2))
	tops.fill(-1000.0)
	var any := false
	for j in L + G * 2:
		for i in L + G * 2:
			var li := (t % 8) * L + i - G
			var lj := (t / 8) * L + j - G
			var w := f.water_at((float(li) + 0.5) * 0.5 + f.x0, (float(lj) + 0.5) * 0.5 + f.z0)
			if w > -999.0 and float(f.cell_h(li * 2, lj * 2)) * 0.25 < w - 0.1:
				tops[j * (L + G * 2) + i] = w
				any = true
	return WaterSurface.mesh(f, tops, (t % 8) * L, (t / 8) * L, L, L, flow) if any else []


## Every flat quad of `a` against RegionPager.water_y at its middle; and its open edges against the ground beside them.
func _height(f: VoxelTerrainField, a: Array, cells: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var wet := {}
	var steep := {}                        # over a rapid's quad (and Belorgard's channel is one) the pager follows the stream, the sheet lies flat between its corners
	var skin := {}
	for q in range(0, v.size(), 4):
		var key := Vector2i(roundi(v[q].x * 2.0), roundi(v[q].z * 2.0))
		if c[q].a < 0.5:
			skin[key] = maxf(maxf(v[q].y, v[q + 1].y), maxf(v[q + 2].y, v[q + 3].y))
		elif n[q].y > 0.5:
			for i in roundi((v[q + 1].x - v[q].x) * 2.0):
				steep[key] = maxf(absf(v[q].y - v[q + 2].y), absf(v[q + 1].y - v[q + 3].y)) > 0.04
				wet[key + Vector2i(i, 0)] = (v[q].y + v[q + 2].y) * 0.5 if v[q + 1].x - v[q].x < 0.6 else v[q].y
	for key: Vector2i in wet:
		var x := float(key.x) * 0.5 + 0.25
		var z := float(key.y) * 0.5 + 0.25
		var y: float = wet[key]
		var home := not f is RegionPageField
		var told := rg.reach_water_y(x, z) if home else rg.water_y(x, z)
		if is_finite(told):
			cells[0] += 1
			cells[4] = maxf(cells[4], absf(told - y))
			if absf(told - y) > (0.1 if home or steep.get(key, false) else 0.011):
				cells[1] += 1
				if where.size() < 12:
					where.append("(%.2f, %.2f) told %.2f drawn %.2f" % [x, z, told, y])
				if int(cells[1]) <= 8:
					print("       told %.3f, drawn %.3f at (%.2f, %.2f)%s" % [told, y, x, z, " on a rapid" if steep.get(key, false) else ""])
			cells[3] += 1 if absf((d.bel_reach_level(x, z) if home else (f as RegionPageField).water_at(x, z)) - y) > 0.011 else 0
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var at := key + o
			var nx := float(at.x) * 0.5 + 0.25
			var nz := float(at.y) * 0.5 + 0.25
			if wet.has(at) or posmod(at.x - roundi(f.x0 * 2.0), 128) in [0, 127] or posmod(at.y - roundi(f.z0 * 2.0), 128) in [0, 127]:
				continue
			if y > f.surface_at(x, z) and maxf(f.surface_at(nx, nz), float(skin.get(at, -INF))) < y - 0.1:
				cells[2] += 1
				if said < 24:
					said += 1
					print("       an edge at (%.2f, %.2f), %.2f, over ground %.2f" % [nx, nz, y, f.surface_at(nx, nz)])
