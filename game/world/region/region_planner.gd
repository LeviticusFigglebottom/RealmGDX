extends RefCounted
## The region planner: (seed, Chronicle settlements, knobs, registries) -> one frozen region plan.
## Format and rules: docs/slice/region/PLAN_FORMAT.md. Inputs: region_plan_inputs.gd.
##
## Pure and deterministic. No scene tree, no clock, no files, no global RNG: every random choice is a RealmRng
## draw. Double arithmetic is limited to + - * /, sqrt, floor and round so that Windows and Linux agree bit for
## bit (no sin/cos/pow/exp/atan2). Every name written into the plan comes from the inputs.
##
## Use: const RegionPlanner := preload("res://world/region/region_planner.gd"); RegionPlanner.plan(inputs).

const P := preload("res://world/region/region_plan.gd")

var seed: int = 1
var knobs: Dictionary = {}
var rules: Dictionary = {}
var basin: Dictionary = {}
var biome_defs: Array = []
var poi_defs: Array = []
var settlements: Array = []
var focus_id: int = 0

var size_m: float = 2000.0
var half: float = 1000.0
var cell: float = 20.0
var n: int = 101                      # samples per side
var basin_half: float = 256.0
var relief: float = 1.0               # from world.mountainousness

# River (north to south), quantised.
var r_pts := PackedVector2Array()
var r_hw := PackedFloat32Array()
var r_sy := PackedFloat32Array()
var r_basin_first: int = 0
var r_basin_last: int = 0
# Per grid row j: the river's x, half width and surface at that row's z.
var row_x := PackedFloat64Array()
var row_hw := PackedFloat64Array()
var row_sy := PackedFloat64Array()
var row_sy_smooth := PackedFloat64Array()

# Grids (n * n, index j * n + i).
var g_elev := PackedFloat64Array()
var g_redge := PackedFloat64Array()   # horizontal distance to the river's edge (negative in the water)

var stats: Dictionary = {}


## Plans one valley. Returns the frozen plan, or {"error": "..."} when the inputs are unusable.
static func plan(inputs: Dictionary) -> Dictionary:
	var script: GDScript = load("res://world/region/region_planner.gd")
	var planner: RefCounted = script.new()
	return planner.call("run", inputs)


func run(inputs: Dictionary) -> Dictionary:
	if inputs.has("error") and String(inputs["error"]) != "":
		return {"error": String(inputs["error"])}
	for key: String in ["knobs", "rules", "basin", "biomes"]:
		if not inputs.has(key):
			return {"error": "inputs.%s missing" % key}
	seed = int(inputs.get("seed", 1))
	knobs = inputs["knobs"]
	rules = inputs["rules"]
	basin = inputs["basin"]
	biome_defs = inputs["biomes"]
	poi_defs = inputs.get("pois", [])
	settlements = inputs.get("settlements", [])
	focus_id = int(inputs.get("focus_settlement_id", 0))

	_setup_extent()
	_build_river()
	_build_elevation()
	var biome_field := _build_biomes()
	var hamlets := _place_hamlets(biome_field)
	var net := _build_roads(hamlets)
	var sites := _place_sites(biome_field, hamlets, net)
	return _assemble(inputs, biome_field, hamlets, net, sites)


# ===================================================================== Helpers

func _f01(stream: int, entity: int, key: int, idx: int = 0) -> float:
	return RealmRng.draw_f01(seed, entity, stream, key, idx)


static func _sstep(e0: float, e1: float, x: float) -> float:
	if e1 == e0:
		return 1.0 if x >= e1 else 0.0
	var t := clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _v2(a: Variant) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


static func _v2a(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e: Variant in list:
		out.append(_v2(e))
	return out


static func _unit(dx: float, dz: float) -> Vector2:
	var l := sqrt(dx * dx + dz * dz)
	if l < 1.0e-9:
		return Vector2(1.0, 0.0)
	return Vector2(dx / l, dz / l)


func _gx(i: int) -> float:
	return -half + float(i) * cell


## Seeded value noise on a lattice of `wavelength` metres, in 0..1. Lattice values are RealmRng draws, kept in a
## table so that a sample costs four reads.
class LatticeNoise extends RefCounted:
	var origin: float
	var inv: float
	var w: int
	var vals := PackedFloat64Array()

	func _init(p_seed: int, stream: int, entity: int, half_m: float, wavelength: float) -> void:
		origin = -half_m - wavelength
		inv = 1.0 / wavelength
		w = int(ceilf((2.0 * half_m) / wavelength)) + 4
		vals.resize(w * w)
		for j in w:
			for i in w:
				vals[j * w + i] = RealmRng.draw_f01(p_seed, entity, stream, j * 4096 + i)

	func at(x: float, z: float) -> float:
		var gx := clampf((x - origin) * inv, 0.0, float(w) - 1.001)
		var gz := clampf((z - origin) * inv, 0.0, float(w) - 1.001)
		var i0 := int(gx)
		var j0 := int(gz)
		var fx := gx - float(i0)
		var fz := gz - float(j0)
		var ux := fx * fx * (3.0 - 2.0 * fx)
		var uz := fz * fz * (3.0 - 2.0 * fz)
		var o := j0 * w + i0
		var a := vals[o] + (vals[o + 1] - vals[o]) * ux
		var b := vals[o + w] + (vals[o + w + 1] - vals[o + w]) * ux
		return a + (b - a) * uz


# ===================================================================== Extent

func _setup_extent() -> void:
	var rs: Dictionary = rules["size"]
	var km := float(knobs.get("size_km", 4.0))
	var raw := clampf(float(rs["base_m"]) + float(rs["per_km_m"]) * km, float(rs["min_m"]), float(rs["max_m"]))
	var snap := float(rs["snap_m"])
	size_m = roundf(raw / snap) * snap
	half = size_m * 0.5
	cell = float(rules["grid"]["cell_m"])
	n = int(roundf(size_m / cell)) + 1
	basin_half = float(basin["half_m"])
	relief = 0.3 + 0.7 * clampf(float(knobs.get("mountainousness", 1.0)), 0.0, 3.0)


# ===================================================================== River

func _basin_step(steps: Array, z: float, key: String) -> float:
	for s: Variant in steps:
		if z < float((s as Dictionary)["z_below"]):
			return float((s as Dictionary)[key])
	return float((steps[steps.size() - 1] as Dictionary)[key])


func _build_river() -> void:
	var br: Dictionary = basin["river"]
	var rr: Dictionary = rules["river"]
	var segs := int(basin["segs_per_span"])
	var bpts := P.catmull_rom(_v2a(br["ctrl"]), segs)
	var step := float(rr["ctrl_step_m"])
	var meander := float(rr["meander_m"])
	var max_x := half * float(rr["max_abs_x_frac"])

	# Upstream control points, walked north from the basin's first point. The first one is straight along the
	# basin river's own heading so the join has no kink.
	var first := bpts[0]
	var head_in := _unit(float(bpts[1].x) - float(first.x), float(bpts[1].y) - float(first.y))
	var up: Array[Vector2] = []
	var x := float(first.x) - head_in.x * step * 0.5
	var z := float(first.y) - head_in.y * step * 0.5
	up.append(Vector2(x, z))
	var drift := 0.0
	var k := 0
	while z > -half - step:
		z -= step
		drift = drift * 0.5 + (_f01(RealmRng.STREAM_WG_RIVERS, 1, k) * 2.0 - 1.0) * meander
		x = clampf(x + drift, -max_x, max_x)
		up.append(Vector2(x, z))
		k += 1
	var up_ctrl := PackedVector2Array()
	for i in range(up.size() - 1, -1, -1):
		up_ctrl.append(up[i])
	up_ctrl.append(first)
	var up_pts := P.catmull_rom(up_ctrl, segs)
	up_pts.remove_at(up_pts.size() - 1)          # the basin's own first point follows

	# Downstream, walked south from the basin's last point along its heading.
	var last := bpts[bpts.size() - 1]
	var prev := bpts[bpts.size() - 2]
	var head_out := _unit(float(last.x) - float(prev.x), float(last.y) - float(prev.y))
	var down_ctrl := PackedVector2Array()
	down_ctrl.append(last)
	x = float(last.x) + head_out.x * step * 0.5
	z = float(last.y) + head_out.y * step * 0.5
	down_ctrl.append(Vector2(x, z))
	drift = head_out.x * step * 0.5
	k = 0
	while z < half + step:
		z += step
		drift = drift * 0.5 + (_f01(RealmRng.STREAM_WG_RIVERS, 2, k) * 2.0 - 1.0) * meander
		x = clampf(x + drift, -max_x, max_x)
		down_ctrl.append(Vector2(x, z))
		k += 1
	var down_pts := P.catmull_rom(down_ctrl, segs)
	down_pts.remove_at(0)                        # the basin's own last point precedes

	# Clip both tails at the valley's edge and quantise them (the basin's points stay as the builder makes them).
	var up_q := PackedVector2Array()
	for i in up_pts.size():
		var p := up_pts[i]
		if float(p.y) <= -half:
			if i + 1 < up_pts.size() and float(up_pts[i + 1].y) > -half:
				var q := up_pts[i + 1]
				var t := (-half - float(p.y)) / (float(q.y) - float(p.y))
				up_q.append(Vector2(P.q16(float(p.x) + (float(q.x) - float(p.x)) * t), -half))
			continue
		var pq := P.qv(p)
		if up_q.is_empty() or float(pq.y) > float(up_q[up_q.size() - 1].y):
			up_q.append(pq)
	while up_q.size() > 0 and float(up_q[up_q.size() - 1].y) >= float(first.y):
		up_q.remove_at(up_q.size() - 1)
	var down_q := PackedVector2Array()
	var last_z := float(last.y)
	for i in down_pts.size():
		var p := down_pts[i]
		if float(p.y) >= half:
			var q := down_pts[i - 1] if i > 0 else last
			var t := (half - float(q.y)) / (float(p.y) - float(q.y))
			down_q.append(Vector2(P.q16(float(q.x) + (float(p.x) - float(q.x)) * t), half))
			break
		var pq := P.qv(p)
		if float(pq.y) > last_z:
			down_q.append(pq)
			last_z = float(pq.y)

	r_pts = PackedVector2Array()
	r_pts.append_array(up_q)
	r_basin_first = r_pts.size()
	r_pts.append_array(bpts)
	r_basin_last = r_pts.size() - 1
	r_pts.append_array(down_q)

	# Half width and water surface per point.
	var hw_steps: Array = br["half_width_steps"]
	var sy_steps: Array = br["surface_steps"]
	var hw_first := _basin_step(hw_steps, float(first.y), "half_width")
	var hw_last := _basin_step(hw_steps, float(last.y), "half_width")
	var sy_first := _basin_step(sy_steps, float(first.y), "surface_y")
	var sy_last := _basin_step(sy_steps, float(last.y), "surface_y")
	var grade_up := float(rr["grade_up"]) * relief
	var grade_down := float(rr["grade_down"])
	r_hw.resize(r_pts.size())
	r_sy.resize(r_pts.size())
	for i in r_pts.size():
		var pz := float(r_pts[i].y)
		if i < r_basin_first:
			var t := clampf((float(first.y) - pz) / maxf(float(first.y) + half, 1.0), 0.0, 1.0)
			r_hw[i] = P.q16(hw_first + (float(rr["half_width_north_edge"]) - hw_first) * t)
			r_sy[i] = P.q16(sy_first + grade_up * (float(first.y) - pz))
		elif i <= r_basin_last:
			r_hw[i] = P.q16(_basin_step(hw_steps, pz, "half_width"))
			r_sy[i] = P.q16(_basin_step(sy_steps, pz, "surface_y"))
		else:
			var t := clampf((pz - float(last.y)) / maxf(half - float(last.y), 1.0), 0.0, 1.0)
			r_hw[i] = P.q16(hw_last + (float(rr["half_width_south_edge"]) - hw_last) * t)
			r_sy[i] = P.q16(sy_last - grade_down * (pz - float(last.y)))

	# The river at each grid row.
	row_x.resize(n)
	row_hw.resize(n)
	row_sy.resize(n)
	var seg := 0
	for j in n:
		var gz := _gx(j)
		var info := _river_at_z(gz, seg)
		seg = int(info[3])
		row_x[j] = info[0]
		row_hw[j] = info[1]
		row_sy[j] = info[2]
	# A smoothed surface for the ground away from the water (the falls are a step in the river, not in the hills).
	row_sy_smooth = row_sy.duplicate()
	for _pass in 2:
		var src := row_sy_smooth.duplicate()
		for j in n:
			var total := 0.0
			var count := 0
			for d in range(-8, 9):
				var jj := clampi(j + d, 0, n - 1)
				total += src[jj]
				count += 1
			row_sy_smooth[j] = total / float(count)


## [x, half_width, surface_y, segment] of the river where it crosses latitude `z` (z rises along the river).
func _river_at_z(z: float, from_seg: int = 0) -> Array:
	var last := r_pts.size() - 2
	var s := clampi(from_seg, 0, last)
	while s < last and float(r_pts[s + 1].y) < z:
		s += 1
	while s > 0 and float(r_pts[s].y) > z:
		s -= 1
	var az := float(r_pts[s].y)
	var bz := float(r_pts[s + 1].y)
	var t := 0.0
	if bz > az:
		t = clampf((z - az) / (bz - az), 0.0, 1.0)
	return [
		float(r_pts[s].x) + (float(r_pts[s + 1].x) - float(r_pts[s].x)) * t,
		float(r_hw[s]) + (float(r_hw[s + 1]) - float(r_hw[s])) * t,
		float(r_sy[s]) + (float(r_sy[s + 1]) - float(r_sy[s])) * t,
		s,
	]


# ===================================================================== Elevation

func _build_elevation() -> void:
	var rt: Dictionary = rules["terrain"]
	var wl := float(rt["hill_wavelength_m"])
	var hill1 := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 1, half, wl)
	var hill2 := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 2, half, wl * 0.5)
	var hill3 := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 3, half, wl * 0.25)
	var rim_n := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 4, half, 340.0)
	var floor_n := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 5, half, 400.0)
	var floor_min := float(rt["floor_min_m"])
	var floor_max := float(rt["floor_max_m"])
	var side := float(rt["side_rise_m"]) * relief
	var side_far := float(rt["side_rise_far_m"]) * relief
	var hill_amp := float(rt["hill_amp_m"]) * relief
	var rim_rise := float(rt["rim_rise_m"]) * relief
	var rim_w := float(rt["rim_width_m"])
	var bank := float(rt["bank_m"])
	g_elev.resize(n * n)
	g_redge.resize(n * n)
	for j in n:
		var z := _gx(j)
		var xr := row_x[j]
		var hw := row_hw[j]
		var sy := row_sy[j]
		var sys := row_sy_smooth[j]
		for i in n:
			var x := _gx(i)
			var edge := absf(x - xr) - hw
			g_redge[j * n + i] = edge
			var d := maxf(edge, 0.0)
			var base := sy + (sys - sy) * _sstep(10.0, 180.0, d)
			var floor_w := floor_min + (floor_max - floor_min) * floor_n.at(x, z)
			var rise := side * _sstep(floor_w, 480.0, d) + side_far * _sstep(380.0, 1000.0, d)
			var fbm := (hill1.at(x, z) * 4.0 + hill2.at(x, z) * 2.0 + hill3.at(x, z)) / 7.0
			var away := _sstep(30.0, 240.0, d)
			var hills := hill_amp * (fbm * 2.0 - 1.0) * away
			var cheb := maxf(absf(x), absf(z))
			var rim := rim_rise * _sstep(half - rim_w, half, cheb) * (0.4 + 0.6 * rim_n.at(x, z)) * away
			g_elev[j * n + i] = maxf(base + bank + rise + hills + rim, base + bank)


## Slope (rise over run) of the design ground at grid node (i, j): the steepest step to a 4-neighbour.
func _slope(i: int, j: int) -> float:
	var h := g_elev[j * n + i]
	var m := 0.0
	if i > 0:
		m = maxf(m, absf(h - g_elev[j * n + i - 1]))
	if i < n - 1:
		m = maxf(m, absf(h - g_elev[j * n + i + 1]))
	if j > 0:
		m = maxf(m, absf(h - g_elev[(j - 1) * n + i]))
	if j < n - 1:
		m = maxf(m, absf(h - g_elev[(j + 1) * n + i]))
	return m / cell


# ===================================================================== Biomes (stage 2)

func _build_biomes() -> Dictionary:
	var id := String(basin["biome"])
	var data := PackedByteArray()
	data.resize(n * n)
	data.fill(P.WEIGHT_SUM)
	return {"ids": [id], "cell_m": cell, "n": n, "origin": -half, "data": data, "share": [1.0]}


# ===================================================================== Hamlets (stage 2)

func _place_hamlets(_biome_field: Dictionary) -> Array:
	var kinds: Dictionary = rules["kinds"]
	return [{
		"id": "hub", "kind": String(kinds["hamlet"]), "hub": true, "settlement_id": focus_id, "name": "",
		"synthetic": focus_id == 0, "pos": Vector2.ZERO, "radius_m": 56.0, "ground_y": 0.0,
		"biome": String(basin["biome"]), "culture": "", "population": 0, "tier": 0, "node": "hub",
	}]


# ===================================================================== Roads (stage 2)

## The basin's own roads, bridge and exits, as plan records.
func _basin_network() -> Dictionary:
	var kinds: Dictionary = rules["kinds"]["node"]
	var segs := int(basin["segs_per_span"])
	var nodes: Array = [{"id": "hub", "kind": String(kinds["hub"]), "pos": Vector2.ZERO, "ref": "hub"}]
	var roads: Array = []
	var exits: Array = []
	for rd: Variant in basin["roads"]:
		var d: Dictionary = rd
		var pts := P.catmull_rom(_v2a(d["ctrl"]), segs)
		roads.append({
			"id": String(d["id"]), "kind": String(d["kind"]), "half_width": P.q16(float(d["half_width"])),
			"points": pts, "length_m": P.q16(P.polyline_length(pts)), "from": String(d["from"]), "to": String(d["to"]),
			"basin": true, "bridges": [],
		})
	var bridges: Array = []
	for bd: Variant in basin["bridges"]:
		var d: Dictionary = bd
		bridges.append({
			"id": String(d["id"]), "road": String(d["road"]), "pos": P.qv(_v2(d["pos"])), "dir": P.qdir(_v2(d["dir"])),
			"length_m": P.q16(float(d["length_m"])), "half_width": P.q16(float(d["half_width"])),
			"water_y": P.q16(float(d["water_y"])), "deck_y": P.q16(float(d["deck_y"])), "basin": true,
		})
		(P.find_by_id(roads, String(d["road"]))["bridges"] as Array).append(String(d["id"]))
	for ed: Variant in basin["exits"]:
		var d: Dictionary = ed
		var kind := String(d["kind"])
		var pos := Vector2.ZERO
		var dir := Vector2(1.0, 0.0)
		if kind == "road":
			var pts: PackedVector2Array = P.find_by_id(roads, String(d["ref"]))["points"]
			pos = pts[pts.size() - 1]
			var back := pts[pts.size() - 2]
			dir = _unit(float(pos.x) - float(back.x), float(pos.y) - float(back.y))
			nodes.append({"id": String(d["id"]), "kind": String(kinds["gate"]), "pos": pos, "ref": String(d["id"])})
		elif kind == "river_in":
			pos = r_pts[r_basin_first]
			var nxt := r_pts[r_basin_first + 1]
			dir = _unit(float(pos.x) - float(nxt.x), float(pos.y) - float(nxt.y))
		else:
			pos = r_pts[r_basin_last]
			var back := r_pts[r_basin_last - 1]
			dir = _unit(float(pos.x) - float(back.x), float(pos.y) - float(back.y))
		exits.append({"id": String(d["id"]), "kind": kind, "pos": pos, "dir": P.qdir(dir), "ref": String(d["ref"])})
	return {"nodes": nodes, "roads": roads, "bridges": bridges, "exits": exits}


func _build_roads(_hamlets: Array) -> Dictionary:
	return _basin_network()


# ===================================================================== Sites (stage 2)

func _place_sites(_biome_field: Dictionary, _hamlets: Array, _net: Dictionary) -> Array:
	return []


# ===================================================================== Assembly

func _assemble(inputs: Dictionary, biome_field: Dictionary, hamlets: Array, net: Dictionary, sites: Array) -> Dictionary:
	var elev := PackedFloat32Array()
	elev.resize(n * n)
	var lo := 1.0e30
	var hi := -1.0e30
	for i in n * n:
		var h := P.q16(g_elev[i])
		elev[i] = h
		lo = minf(lo, h)
		hi = maxf(hi, h)
	var used_ids: Array = []
	for h: Variant in hamlets:
		used_ids.append(int((h as Dictionary)["settlement_id"]))
	var data_digest := P._sha256_hex(P.canonical_text([inputs["biomes"], inputs.get("pois", []), rules, basin]).to_utf8_buffer())
	stats["hamlets"] = hamlets.size()
	stats["roads"] = (net["roads"] as Array).size()
	stats["bridges"] = (net["bridges"] as Array).size()
	stats["sites"] = sites.size()
	stats["biomes"] = (biome_field["ids"] as Array).size()
	var plan := {
		"format": P.FORMAT,
		"version": P.VERSION,
		"seed": seed,
		"inputs": {
			"knobs": knobs.duplicate(true),
			"focus_settlement_id": focus_id,
			"settlement_ids": used_ids,
			"data_digest": data_digest,
		},
		"bounds": {"size_m": size_m, "half_m": half},
		"basin": {
			"id": String(basin["id"]), "half_m": basin_half, "skirt_m": float(basin["skirt_m"]),
			"biome": String(basin["biome"]), "exits": net["exits"],
		},
		"elevation": {"cell_m": cell, "n": n, "origin": -half, "min_y": lo, "max_y": hi, "data": elev},
		"biomes": biome_field,
		"river": {
			"id": String(basin["river"]["id"]), "points": r_pts, "half_width": r_hw, "surface_y": r_sy,
			"basin_range": [r_basin_first, r_basin_last], "depth_m": P.q16(float(rules["river"]["depth_m"])),
		},
		"hamlets": hamlets,
		"nodes": net["nodes"],
		"roads": net["roads"],
		"bridges": net["bridges"],
		"sites": sites,
		"stats": stats,
	}
	plan["digest"] = P.compute_digest(plan)
	return plan
