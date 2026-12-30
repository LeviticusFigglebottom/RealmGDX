extends RefCounted
## Checks a region plan against docs/slice/region/PLAN_FORMAT.md section 11.
## validate(plan, inputs, opts) -> {ok, errors}. `inputs` (the planner's inputs) is optional: with it the
## rule-driven checks run too (spacing, counts, basin copy). opts.minimal = true accepts a skeleton plan.
## Pure: reads only its arguments. Use: preload("res://world/region/region_plan_validator.gd").

const P := preload("res://world/region/region_plan.gd")

const TOP_KEYS := {
	"format": TYPE_STRING, "version": TYPE_INT, "seed": TYPE_INT, "inputs": TYPE_DICTIONARY,
	"bounds": TYPE_DICTIONARY, "basin": TYPE_DICTIONARY, "elevation": TYPE_DICTIONARY, "biomes": TYPE_DICTIONARY,
	"river": TYPE_DICTIONARY, "hamlets": TYPE_ARRAY, "nodes": TYPE_ARRAY, "roads": TYPE_ARRAY,
	"bridges": TYPE_ARRAY, "sites": TYPE_ARRAY, "stats": TYPE_DICTIONARY, "digest": TYPE_STRING,
}
const PARISH_M := 320.0               # so far from its village an outlying hamlet may lie
const HAMLET_KEYS := {
	"id": TYPE_STRING, "kind": TYPE_STRING, "hub": TYPE_BOOL, "settlement_id": TYPE_INT, "name": TYPE_STRING,
	"synthetic": TYPE_BOOL, "pos": TYPE_VECTOR2, "radius_m": TYPE_FLOAT, "ground_y": TYPE_FLOAT,
	"biome": TYPE_STRING, "culture": TYPE_STRING, "population": TYPE_INT, "tier": TYPE_INT, "node": TYPE_STRING,
}
const NODE_KEYS := {"id": TYPE_STRING, "kind": TYPE_STRING, "pos": TYPE_VECTOR2, "ref": TYPE_STRING}
const ROAD_KEYS := {
	"id": TYPE_STRING, "kind": TYPE_STRING, "half_width": TYPE_FLOAT, "points": TYPE_PACKED_VECTOR2_ARRAY,
	"length_m": TYPE_FLOAT, "from": TYPE_STRING, "to": TYPE_STRING, "basin": TYPE_BOOL, "bridges": TYPE_ARRAY,
}
const BRIDGE_KEYS := {
	"id": TYPE_STRING, "road": TYPE_STRING, "pos": TYPE_VECTOR2, "dir": TYPE_VECTOR2, "length_m": TYPE_FLOAT,
	"half_width": TYPE_FLOAT, "water_y": TYPE_FLOAT, "deck_y": TYPE_FLOAT, "basin": TYPE_BOOL,
}
const SITE_KEYS := {
	"id": TYPE_STRING, "kind": TYPE_STRING, "poi": TYPE_STRING, "pos": TYPE_VECTOR2, "ground_y": TYPE_FLOAT,
	"biome": TYPE_STRING, "seed": TYPE_INT, "node": TYPE_STRING, "basin": TYPE_BOOL,
}
const EXIT_KEYS := {"id": TYPE_STRING, "kind": TYPE_STRING, "pos": TYPE_VECTOR2, "dir": TYPE_VECTOR2, "ref": TYPE_STRING}
const FIELD_KEYS := {"cell_m": TYPE_FLOAT, "n": TYPE_INT, "origin": TYPE_FLOAT}

var errors: Array[String] = []
var _plan: Dictionary = {}
var _half := 0.0
var _basin_half := 0.0
var _minimal := false


static func validate(plan: Dictionary, inputs: Dictionary = {}, opts: Dictionary = {}) -> Dictionary:
	var script: GDScript = load("res://world/region/region_plan_validator.gd")
	var v: RefCounted = script.new()
	return v.call("run", plan, inputs, opts)


func _err(msg: String) -> void:
	if errors.size() < 60:
		errors.append(msg)


func _shape(d: Dictionary, keys: Dictionary, where: String) -> bool:
	var ok := true
	for k: String in keys.keys():
		if not d.has(k):
			_err("%s: key '%s' missing" % [where, k])
			ok = false
		elif typeof(d[k]) != int(keys[k]):
			_err("%s: key '%s' has type %d, wants %d" % [where, k, typeof(d[k]), int(keys[k])])
			ok = false
	return ok


static func _on_step(v: float, steps_per_unit: float) -> bool:
	return absf(v * steps_per_unit - roundf(v * steps_per_unit)) < 1.0e-4


func _q(v: float, where: String) -> void:
	if not _on_step(v, P.Q_POS):
		_err("%s: %f is not on the 1/16 m step" % [where, v])


func _qp(p: Vector2, where: String) -> void:
	if not (_on_step(p.x, P.Q_POS) and _on_step(p.y, P.Q_POS)):
		_err("%s: %s is not on the 1/16 m step" % [where, str(p)])


func _inside(p: Vector2, where: String) -> void:
	if absf(p.x) > _half + 0.001 or absf(p.y) > _half + 0.001:
		_err("%s: %s is outside the bounds" % [where, str(p)])


static func _cheb(p: Vector2) -> float:
	return maxf(absf(p.x), absf(p.y))


func run(plan: Dictionary, inputs: Dictionary, opts: Dictionary) -> Dictionary:
	_plan = plan
	var minimal := bool(opts.get("minimal", false))
	_minimal = minimal
	if not _shape(plan, TOP_KEYS, "plan"):
		return {"ok": false, "errors": errors}
	if String(plan["format"]) != P.FORMAT:
		_err("format is '%s'" % String(plan["format"]))
	if int(plan["version"]) != P.VERSION:
		_err("version is %d, this validator knows %d" % [int(plan["version"]), P.VERSION])
	if plan.has("planner_rev") and (typeof(plan["planner_rev"]) != TYPE_INT or int(plan["planner_rev"]) < 1 or int(plan["planner_rev"]) > P.PLANNER_REV):
		_err("planner_rev is %s, this validator knows 1 to %d" % [str(plan["planner_rev"]), P.PLANNER_REV])
	if not P.verify_digest(plan):
		_err("digest does not match the plan")
	var bounds: Dictionary = plan["bounds"]
	if not _shape(bounds, {"size_m": TYPE_FLOAT, "half_m": TYPE_FLOAT}, "bounds"):
		return {"ok": false, "errors": errors}
	_half = float(bounds["half_m"])
	if absf(float(bounds["size_m"]) - 2.0 * _half) > 0.001:
		_err("bounds: size_m is not twice half_m")
	var basin: Dictionary = plan["basin"]
	if not _shape(basin, {"id": TYPE_STRING, "half_m": TYPE_FLOAT, "skirt_m": TYPE_FLOAT, "biome": TYPE_STRING, "exits": TYPE_ARRAY}, "basin"):
		return {"ok": false, "errors": errors}
	_basin_half = float(basin["half_m"])
	if _basin_half + float(basin["skirt_m"]) >= _half:
		_err("basin: the basin and its skirt do not fit in the bounds")
	for e: Variant in basin["exits"]:
		if e is Dictionary:
			_shape(e, EXIT_KEYS, "basin.exits")
		else:
			_err("basin.exits: entry is not a dictionary")
	var rules: Dictionary = inputs.get("rules", {})

	_check_fields(minimal, rules)
	_check_river(inputs)
	_check_hamlets(minimal, rules)
	_check_roads(inputs)
	_check_sites(minimal, inputs)
	return {"ok": errors.is_empty(), "errors": errors}


# ------------------------------------------------------------------ fields

func _check_fields(minimal: bool, rules: Dictionary) -> void:
	var size := 2.0 * _half
	var el: Dictionary = _plan["elevation"]
	if _shape(el, FIELD_KEYS, "elevation") and _shape(el, {"min_y": TYPE_FLOAT, "max_y": TYPE_FLOAT, "data": TYPE_PACKED_FLOAT32_ARRAY}, "elevation"):
		var n := int(el["n"])
		var data: PackedFloat32Array = el["data"]
		if data.size() != n * n:
			_err("elevation: data has %d samples, wants %d" % [data.size(), n * n])
		if absf(float(n - 1) * float(el["cell_m"]) - size) > 0.001 or absf(float(el["origin"]) + _half) > 0.001:
			_err("elevation: the lattice does not span the bounds")
		var bad := 0
		for h: float in data:
			if not _on_step(h, P.Q_POS):
				bad += 1
		if bad > 0:
			_err("elevation: %d samples are off the 1/16 m step" % bad)
	var bf: Dictionary = _plan["biomes"]
	if _shape(bf, FIELD_KEYS, "biomes") and _shape(bf, {"ids": TYPE_ARRAY, "data": TYPE_PACKED_BYTE_ARRAY, "share": TYPE_ARRAY}, "biomes"):
		var n := int(bf["n"])
		var ids: Array = bf["ids"]
		var k := ids.size()
		var data: PackedByteArray = bf["data"]
		if k < 1:
			_err("biomes: no ids")
			return
		for i in range(1, k):
			if String(ids[i - 1]) >= String(ids[i]):
				_err("biomes: ids are not sorted and unique")
		if (bf["share"] as Array).size() != k:
			_err("biomes: share has %d entries, wants %d" % [(bf["share"] as Array).size(), k])
		if data.size() != n * n * k:
			_err("biomes: data has %d bytes, wants %d" % [data.size(), n * n * k])
			return
		if absf(float(n - 1) * float(bf["cell_m"]) - size) > 0.001 or absf(float(bf["origin"]) + _half) > 0.001:
			_err("biomes: the lattice does not span the bounds")
		var bad := 0
		var dominant := PackedInt32Array()
		dominant.resize(k)
		for s in n * n:
			var total := 0
			var best := 0
			for b in k:
				var w := int(data[s * k + b])
				total += w
				if w > int(data[s * k + best]):
					best = b
			dominant[best] += 1
			if total != P.WEIGHT_SUM:
				bad += 1
		if bad > 0:
			_err("biomes: %d samples do not add up to %d" % [bad, P.WEIGHT_SUM])
		if not minimal:
			var want := int(_plan["inputs"].get("knobs", {}).get("biome_target_count", 0))
			var fit := int(_plan["stats"].get("lands_fit", 7))
			var most := mini(6, fit - 1 if fit == 6 else fit)        # a frozen or dry world honestly has ground for few; one with room for just six may do without one (_choose_lands)
			if want == 0 and k < most:
				_err("biomes: %d biomes, an automatic count wants at least %d" % [k, most])
			var min_share := float(rules.get("biomes", {}).get("min_share_valid", 0.02))
			if k >= 6:
				for b in k:
					var share := float(dominant[b]) / float(n * n)
					if share < min_share:
						_err("biomes: '%s' leads on %.3f of the valley, under %.3f" % [String(ids[b]), share, min_share])
		if not rules.is_empty() and _plan.has("inputs"):
			pass


# ------------------------------------------------------------------ river

func _check_river(inputs: Dictionary) -> void:
	var r: Dictionary = _plan["river"]
	if not _shape(r, {"id": TYPE_STRING, "points": TYPE_PACKED_VECTOR2_ARRAY, "half_width": TYPE_PACKED_FLOAT32_ARRAY,
			"surface_y": TYPE_PACKED_FLOAT32_ARRAY, "basin_range": TYPE_ARRAY, "depth_m": TYPE_FLOAT}, "river"):
		return
	var pts: PackedVector2Array = r["points"]
	var hw: PackedFloat32Array = r["half_width"]
	var sy: PackedFloat32Array = r["surface_y"]
	var br: Array = r["basin_range"]
	if pts.size() < 2 or hw.size() != pts.size() or sy.size() != pts.size() or br.size() != 2:
		_err("river: arrays do not agree in length")
		return
	var b0 := int(br[0])
	var b1 := int(br[1])
	if b0 < 1 or b1 <= b0 or b1 >= pts.size() - 1:
		_err("river: basin_range %s does not leave an upstream and a downstream part" % str(br))
		return
	for i in pts.size():
		_inside(pts[i], "river.points[%d]" % i)
		if i < b0 or i > b1:
			_qp(pts[i], "river.points[%d]" % i)
		_q(hw[i], "river.half_width[%d]" % i)
		_q(sy[i], "river.surface_y[%d]" % i)
		if hw[i] <= 0.0:
			_err("river.half_width[%d] is not positive" % i)
		if i > 0:
			if not (pts[i].y > pts[i - 1].y):
				_err("river.points[%d]: z does not increase" % i)
			if sy[i] > sy[i - 1] + 1.0e-6:
				_err("river.surface_y[%d] rises going downstream" % i)
	if absf(pts[0].y + _half) > 0.001 or absf(pts[pts.size() - 1].y - _half) > 0.001:
		_err("river: does not run from the north edge to the south edge")
	for i in range(b0, b1 + 1):
		if not P.in_basin(_plan, pts[i].x, pts[i].y, 4.0):
			_err("river.points[%d] is marked basin but lies outside it" % i)
	if inputs.has("basin"):
		var bd: Dictionary = inputs["basin"]
		var want := P.catmull_rom(_pv(bd["river"]["ctrl"]), int(bd["segs_per_span"]))
		if want.size() != b1 - b0 + 1:
			_err("river: %d basin points, the basin's river has %d" % [b1 - b0 + 1, want.size()])
		else:
			for i in want.size():
				if pts[b0 + i] != want[i]:
					_err("river.points[%d] differs from the basin's river" % (b0 + i))
					break
	# Rule 3b (planner_rev 3): along Belorgard's reach above its falls the water covers the bed from each point
	# down to the falls by river.reach_depth_m (inputs.basin_reach, from the live builder for the plan's seed).
	var reach: Variant = inputs.get("basin_reach", null)
	if reach is Dictionary and (reach as Dictionary).has("z") and int(_plan.get("planner_rev", 1)) >= 3:
		var zs := PackedFloat64Array((reach as Dictionary)["z"])
		var beds := PackedFloat64Array((reach as Dictionary)["bed"])
		var depth := float((inputs.get("rules", {}) as Dictionary).get("river", {}).get("reach_depth_m", P.REACH_DEPTH_M))
		if zs.size() == beds.size() and zs.size() > 0:
			for i in range(0, b1 + 1):
				var z := pts[i].y
				if z > zs[zs.size() - 1]:
					break
				var need := -INF
				for k in zs.size():
					if zs[k] >= z:
						need = maxf(need, beds[k] + depth)
				if sy[i] < need - 1.0 / 32.0:
					_err("river.surface_y[%d] %.2f does not cover Belorgard's bed below it (needs %.2f)" % [i, sy[i], need])
					break


static func _pv(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e: Variant in list:
		out.append(Vector2(float(e[0]), float(e[1])))
	return out


# ------------------------------------------------------------------ hamlets

func _check_hamlets(minimal: bool, rules: Dictionary) -> void:
	var hamlets: Array = _plan["hamlets"]
	var hr: Dictionary = rules.get("hamlets", {})
	var outlying := 0
	var hubs := 0
	var seen := {}
	for idx in hamlets.size():
		if not (hamlets[idx] is Dictionary) or not _shape(hamlets[idx], HAMLET_KEYS, "hamlets[%d]" % idx):
			continue
		var h: Dictionary = hamlets[idx]
		var where := "hamlet '%s'" % String(h["id"])
		if seen.has(String(h["id"])):
			_err("%s: id used twice" % where)
		seen[String(h["id"])] = true
		var pos: Vector2 = h["pos"]
		var radius := float(h["radius_m"])
		_qp(pos, where + ".pos")
		_q(radius, where + ".radius_m")
		_q(float(h["ground_y"]), where + ".ground_y")
		_inside(pos, where)
		if P.find_by_id(_plan["nodes"], String(h["node"])).is_empty():
			_err("%s: node '%s' does not exist" % [where, String(h["node"])])
		if bool(h["hub"]):
			hubs += 1
			if idx != 0 or pos != Vector2.ZERO:
				_err("%s: the hub must be first and at the origin" % where)
			continue
		outlying += 0 if h.has("of") else 1       # (a village's own hamlets are not counted: a parish is one settlement)
		if h.has("of"):
			var home := hamlets.filter(func(o: Variant) -> bool: return o is Dictionary and String((o as Dictionary).get("id", "")) == String(h["of"]))
			if home.is_empty() or (home[0] as Dictionary).has("of") or bool((home[0] as Dictionary)["hub"]) or int((home[0] as Dictionary)["settlement_id"]) != int(h["settlement_id"]):
				_err("%s: its village '%s' is none, or another settlement" % [where, String(h["of"])])
			elif (home[0]["pos"] as Vector2).distance_to(pos) < radius + float(home[0]["radius_m"]) or (home[0]["pos"] as Vector2).distance_to(pos) > PARISH_M:
				_err("%s: %.0f m from its village" % [where, (home[0]["pos"] as Vector2).distance_to(pos)])
		if bool(h["synthetic"]) != (int(h["settlement_id"]) == 0):
			_err("%s: synthetic must be true exactly when settlement_id is 0" % where)
		if _cheb(pos) - radius < _basin_half:
			_err("%s: its pad reaches into the basin" % where)
		if _cheb(pos) + radius > _half:
			_err("%s: its pad leaves the bounds" % where)
		var river := P.river_at(_plan, pos.x, pos.y)
		if float(river["edge_m"]) < radius:
			_err("%s: the river is %.1f m from its centre, inside its %.1f m pad" % [where, float(river["edge_m"]), radius])
		for off: Vector2 in [Vector2(0.5, 0.0), Vector2(-0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.0, -0.5)]:
			var hgt := P.elevation_at(_plan, pos.x + off.x * radius, pos.y + off.y * radius)
			if absf(hgt - float(h["ground_y"])) > 1.5:
				_err("%s: the ground %.0f m from its centre is %.2f m off its pad height" % [where, radius * 0.5, hgt - float(h["ground_y"])])
				break
		if String(h["biome"]) != P.dominant_biome_at(_plan, pos.x, pos.y):
			_err("%s: biome '%s' is not the dominant biome at its centre" % [where, String(h["biome"])])
		if not hr.is_empty():
			var min_sp := float(hr["min_spacing_m"]) * minf(1.0, _half / 1000.0) * 0.75
			for jdx in range(1, idx):
				var o: Dictionary = hamlets[jdx]
				if not h.has("of") and not o.has("of") and (o["pos"] as Vector2).distance_to(pos) < min_sp:
					_err("%s: %.0f m from '%s', under %.0f m" % [where, (o["pos"] as Vector2).distance_to(pos), String(o["id"]), min_sp])
	if hubs != 1:
		_err("hamlets: %d hubs, wants 1" % hubs)
	var far: Dictionary = rules.get("far", {})
	if not far.is_empty():                  # the wide country: home's own, a town, a city and the villages round the way
		var parts := {}
		for h2: Variant in hamlets:
			if h2 is Dictionary:
				var part := String((h2 as Dictionary).get("part", ""))
				parts[part] = int(parts.get(part, 0)) + 1
		if int(parts.get("town", 0)) != 1 or int(parts.get("city", 0)) != 1:
			_err("hamlets: %d towns and %d cities, the wide country wants one of each" % [int(parts.get("town", 0)), int(parts.get("city", 0))])
		outlying -= int(parts.get("town", 0)) + int(parts.get("city", 0)) + int(parts.get("village", 0))
	if not minimal and (outlying < 3 or outlying > 4):
		_err("hamlets: %d outlying hamlets, wants 3 or 4" % outlying)


# ------------------------------------------------------------------ roads, bridges, nodes

func _check_roads(inputs: Dictionary) -> void:
	var nodes: Array = _plan["nodes"]
	var roads: Array = _plan["roads"]
	var bridges: Array = _plan["bridges"]
	var node_pos := {}
	for idx in nodes.size():
		if not (nodes[idx] is Dictionary) or not _shape(nodes[idx], NODE_KEYS, "nodes[%d]" % idx):
			continue
		var nd: Dictionary = nodes[idx]
		if node_pos.has(String(nd["id"])):
			_err("node '%s': id used twice" % String(nd["id"]))
		node_pos[String(nd["id"])] = nd["pos"]
		_inside(nd["pos"], "node '%s'" % String(nd["id"]))
	var exits: Array = _plan["basin"]["exits"]
	var bridge_ok := {}
	for idx in bridges.size():
		if not (bridges[idx] is Dictionary) or not _shape(bridges[idx], BRIDGE_KEYS, "bridges[%d]" % idx):
			continue
		var b: Dictionary = bridges[idx]
		var where := "bridge '%s'" % String(b["id"])
		bridge_ok[String(b["id"])] = b
		_inside(b["pos"], where)
		_qp(b["pos"], where + ".pos")
		_q(float(b["length_m"]), where + ".length_m")
		var dir: Vector2 = b["dir"]
		if absf(dir.length() - 1.0) > 0.01:
			_err("%s: dir is not a unit vector" % where)
		var road := P.find_by_id(roads, String(b["road"]))
		if road.is_empty():
			_err("%s: road '%s' does not exist" % [where, String(b["road"])])
		elif not (String(b["id"]) in (road.get("bridges", []) as Array)):
			_err("%s: road '%s' does not list it" % [where, String(b["road"])])
		if not bool(b["basin"]):
			var river := P.river_at(_plan, (b["pos"] as Vector2).x, (b["pos"] as Vector2).y)
			if float(river["dist_m"]) > 1.0:
				_err("%s: %.2f m off the river's centre line" % [where, float(river["dist_m"])])
			if float(b["length_m"]) < 2.0 * float(river["half_width"]):
				_err("%s: shorter than the river is wide" % where)
			if float(b["deck_y"]) <= float(b["water_y"]):
				_err("%s: deck is not above the water" % where)
	var rpts: PackedVector2Array = _plan["river"]["points"]
	var adjacency := {}
	var seen := {}
	for idx in roads.size():
		if not (roads[idx] is Dictionary) or not _shape(roads[idx], ROAD_KEYS, "roads[%d]" % idx):
			continue
		var rd: Dictionary = roads[idx]
		var where := "road '%s'" % String(rd["id"])
		if seen.has(String(rd["id"])):
			_err("%s: id used twice" % where)
		seen[String(rd["id"])] = true
		var pts: PackedVector2Array = rd["points"]
		if pts.size() < 2:
			_err("%s: fewer than 2 points" % where)
			continue
		var is_basin := bool(rd["basin"])
		_q(float(rd["half_width"]), where + ".half_width")
		for end: Array in [["from", 0], ["to", pts.size() - 1]]:
			var nid := String(rd[end[0]])
			if nid == "":
				if not is_basin:
					_err("%s: '%s' names no node" % [where, String(end[0])])
			elif not node_pos.has(nid):
				_err("%s: node '%s' does not exist" % [where, nid])
			elif (node_pos[nid] as Vector2).distance_to(pts[int(end[1])]) > 0.001:
				_err("%s: its %s end is %.3f m from node '%s'" % [where, String(end[0]), (node_pos[nid] as Vector2).distance_to(pts[int(end[1])]), nid])
		if String(rd["from"]) != "" and String(rd["to"]) != "":
			for pair: Array in [[String(rd["from"]), String(rd["to"])], [String(rd["to"]), String(rd["from"])]]:
				if not adjacency.has(pair[0]):
					adjacency[pair[0]] = []
				(adjacency[pair[0]] as Array).append(pair[1])
		var my_bridges: Array = []
		for bid: Variant in rd["bridges"]:
			if bridge_ok.has(String(bid)):
				my_bridges.append(bridge_ok[String(bid)])
			else:
				_err("%s: bridge '%s' does not exist" % [where, String(bid)])
		for i in pts.size():
			var p := pts[i]
			_inside(p, "%s.points[%d]" % [where, i])
			if not is_basin:
				var at_exit := false
				var near_exit := false
				for e: Variant in exits:
					if (e as Dictionary)["pos"] is Vector2:
						at_exit = at_exit or ((e as Dictionary)["pos"] as Vector2) == p
						near_exit = near_exit or ((e as Dictionary)["pos"] as Vector2).distance_to(p) < 4.0
				if not at_exit:
					_qp(p, "%s.points[%d]" % [where, i])
				if _cheb(p) < _basin_half - 0.001 and not near_exit:
					_err("%s.points[%d] %s is inside the basin" % [where, i, str(p)])
			# Water: only on a bridge.
			if absf(p.x) < _half and _near_river_z(rpts, p):
				var river := P.river_at(_plan, p.x, p.y)
				if float(river["edge_m"]) < -0.01 and not _on_bridge(my_bridges, p):
					_err("%s.points[%d] %s is in the water off a bridge" % [where, i, str(p)])
			if i > 0 and _crosses_river(rpts, pts[i - 1], p) and not _on_bridge(my_bridges, (pts[i - 1] + p) * 0.5):
				_err("%s: crosses the river near %s with no bridge" % [where, str((pts[i - 1] + p) * 0.5)])
	# Every hamlet reachable from the hub.
	var reached := {"hub": true}
	var queue: Array = ["hub"]
	while not queue.is_empty():
		var cur: String = queue.pop_back()
		for nxt: Variant in adjacency.get(cur, []):
			if not reached.has(String(nxt)):
				reached[String(nxt)] = true
				queue.append(String(nxt))
	for h: Variant in _plan["hamlets"]:
		if h is Dictionary and (h as Dictionary).has("node") and not reached.has(String((h as Dictionary)["node"])):
			_err("hamlet '%s' is not reachable from the hub by road" % String((h as Dictionary).get("id", "")))
	# A site with a trail is reachable from the hub (additive rule 7b, planner_rev 2).
	for st: Variant in _plan["sites"]:
		if st is Dictionary and String((st as Dictionary).get("node", "")) != "" and not reached.has(String((st as Dictionary)["node"])):
			_err("site '%s' has a trail that does not reach the hub" % String((st as Dictionary).get("id", "")))
	_check_road_crossings(roads)
	var kinds: Dictionary = (inputs.get("rules", {}) as Dictionary).get("kinds", {})
	if kinds.has("road") and kinds.has("node") and not _minimal:
		_check_highroads(nodes, roads, exits, String(kinds["road"]["trunk"]), String(kinds["node"]["edge"]))
	# The basin's own roads are the basin's.
	if inputs.has("basin"):
		var bd: Dictionary = inputs["basin"]
		for brd: Variant in bd["roads"]:
			var want := P.catmull_rom(_pv((brd as Dictionary)["ctrl"]), int(bd["segs_per_span"]))
			var have := P.find_by_id(roads, String((brd as Dictionary)["id"]))
			if have.is_empty() or not bool(have["basin"]) or (have["points"] as PackedVector2Array) != want:
				_err("basin road '%s' is missing or changed" % String((brd as Dictionary)["id"]))


## Rule 6c (additive, no output change; PLAN_FORMAT section 8 "Walking the highroads"): every region road with a
## basin road exit at an end is a highroad, and following region highroads from each such exit through the junctions
## ends on an edge node of its own (one edge node per exit). The paged world walks them this way.
func _check_highroads(nodes: Array, roads: Array, exits: Array, trunk: String, edge_kind: String) -> void:
	var gates := {}
	for e: Variant in exits:
		if e is Dictionary and String((e as Dictionary).get("kind", "")) == "road":
			gates[String((e as Dictionary).get("id", ""))] = true
	var edges := {}
	for nd: Variant in nodes:
		if nd is Dictionary and String((nd as Dictionary).get("kind", "")) == edge_kind:
			edges[String((nd as Dictionary).get("id", ""))] = true
	var region: Array = []
	for rd: Variant in roads:
		if rd is Dictionary and (rd as Dictionary).has_all(["id", "kind", "from", "to", "basin"]) and not bool((rd as Dictionary)["basin"]):
			region.append(rd)
	for rd: Dictionary in region:
		if (gates.has(String(rd["from"])) or gates.has(String(rd["to"]))) and String(rd["kind"]) != trunk:
			_err("road '%s': it leaves a basin gate but is a %s, not a %s" % [String(rd["id"]), String(rd["kind"]), trunk])
	var owner := {}
	var gate_ids: Array = gates.keys()
	gate_ids.sort()
	for g: String in gate_ids:
		var node := g
		var used := {}
		for _hop in 256:
			var nxt := ""
			for rd: Dictionary in region:
				if used.has(String(rd["id"])) or String(rd["kind"]) != trunk:
					continue
				if String(rd["from"]) == node:
					nxt = String(rd["to"])
				elif String(rd["to"]) == node:
					nxt = String(rd["from"])
				else:
					continue
				used[String(rd["id"])] = true
				break
			if nxt == "":
				break
			node = nxt
			if edges.has(node):
				break
		if not edges.has(node):
			_err("the highroad from gate '%s' stops at '%s', not on the valley's edge" % [g, node])
		elif owner.has(node):
			_err("the highroads from gates '%s' and '%s' end on the same edge node '%s'" % [String(owner[node]), g, node])
		else:
			owner[node] = g


## Rule 6b (additive, planner_rev 2): two roads, at least one of them a region road, never cross except where they
## share a point (a node). Segments are bucketed on a 40 m grid; a crossing counts only strictly inside both segments.
func _check_road_crossings(roads: Array) -> void:
	const BUCKET := 40.0
	var segs: Array = []           # [road index, a, b, basin]
	var buckets := {}
	for idx in roads.size():
		if not (roads[idx] is Dictionary) or not (roads[idx] as Dictionary).has("points"):
			continue
		var rd: Dictionary = roads[idx]
		if not (rd["points"] is PackedVector2Array):
			continue
		var pts: PackedVector2Array = rd["points"]
		var is_basin := bool(rd.get("basin", false))
		for i in range(pts.size() - 1):
			var a := pts[i]
			var b := pts[i + 1]
			var s := segs.size()
			segs.append([idx, a, b, is_basin, i])
			var bx0 := int(floorf(minf(a.x, b.x) / BUCKET))
			var bx1 := int(floorf(maxf(a.x, b.x) / BUCKET))
			var bz0 := int(floorf(minf(a.y, b.y) / BUCKET))
			var bz1 := int(floorf(maxf(a.y, b.y) / BUCKET))
			for bz in range(bz0, bz1 + 1):
				for bx in range(bx0, bx1 + 1):
					var key := Vector2i(bx, bz)
					if not buckets.has(key):
						buckets[key] = []
					(buckets[key] as Array).append(s)
	var reported := {}
	for key: Vector2i in buckets:
		var list: Array = buckets[key]
		for x in list.size():
			var sa: Array = segs[int(list[x])]
			for y in range(x + 1, list.size()):
				var sb: Array = segs[int(list[y])]
				if bool(sa[3]) and bool(sb[3]):
					continue
				if int(sa[0]) == int(sb[0]) and absi(int(sa[4]) - int(sb[4])) <= 1:
					continue
				var a: Vector2 = sa[1]
				var b: Vector2 = sa[2]
				var c: Vector2 = sb[1]
				var d: Vector2 = sb[2]
				if a == c or a == d or b == c or b == d:
					continue
				var r := b - a
				var q := d - c
				var den := r.x * q.y - r.y * q.x
				if absf(den) < 1.0e-9:
					continue
				var t := ((c.x - a.x) * q.y - (c.y - a.y) * q.x) / den
				var u := ((c.x - a.x) * r.y - (c.y - a.y) * r.x) / den
				if t > 1.0e-6 and t < 1.0 - 1.0e-6 and u > 1.0e-6 and u < 1.0 - 1.0e-6:
					var ra := String((roads[int(sa[0])] as Dictionary).get("id", ""))
					var rb := String((roads[int(sb[0])] as Dictionary).get("id", ""))
					var pair := "%s|%s" % [ra, rb] if ra < rb else "%s|%s" % [rb, ra]
					if reported.has(pair):
						continue
					reported[pair] = true
					_err("roads '%s' and '%s' cross near %s without a shared node" % [ra, rb, str(a + r * t)])


## A cheap reject for the water test: only points whose z is covered by the river are looked at closely.
static func _near_river_z(rpts: PackedVector2Array, p: Vector2) -> bool:
	return rpts.size() >= 2 and p.y >= rpts[0].y - 40.0 and p.y <= rpts[rpts.size() - 1].y + 40.0


static func _on_bridge(bridges: Array, p: Vector2) -> bool:
	for b: Variant in bridges:
		var d: Dictionary = b
		if (d["pos"] as Vector2).distance_to(p) <= float(d["length_m"]) * 0.5 + 0.75:
			return true
	return false


static func _crosses_river(rpts: PackedVector2Array, a: Vector2, b: Vector2) -> bool:
	var lo := minf(a.y, b.y)
	var hi := maxf(a.y, b.y)
	for i in range(rpts.size() - 1):
		var c := rpts[i]
		var d := rpts[i + 1]
		if d.y < lo or c.y > hi:
			continue
		var r := b - a
		var s := d - c
		var den := r.x * s.y - r.y * s.x
		if absf(den) < 1.0e-9:
			continue
		var t := ((c.x - a.x) * s.y - (c.y - a.y) * s.x) / den
		var u := ((c.x - a.x) * r.y - (c.y - a.y) * r.x) / den
		if t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0:
			return true
	return false


# ------------------------------------------------------------------ sites

func _check_sites(minimal: bool, inputs: Dictionary) -> void:
	var sites: Array = _plan["sites"]
	var rules: Dictionary = inputs.get("rules", {})
	var dr: Dictionary = rules.get("dungeons", {})
	var poi_ids := {}
	for p: Variant in inputs.get("pois", []):
		poi_ids[String((p as Dictionary)["id"])] = true
	var seen := {}
	for idx in sites.size():
		if not (sites[idx] is Dictionary) or not _shape(sites[idx], SITE_KEYS, "sites[%d]" % idx):
			continue
		var s: Dictionary = sites[idx]
		var where := "site '%s'" % String(s["id"])
		if seen.has(String(s["id"])):
			_err("%s: id used twice" % where)
		seen[String(s["id"])] = true
		var pos: Vector2 = s["pos"]
		_qp(pos, where + ".pos")
		_q(float(s["ground_y"]), where + ".ground_y")
		_inside(pos, where)
		if P.in_basin(_plan, pos.x, pos.y):
			_err("%s: inside the basin" % where)
		if float(P.river_at(_plan, pos.x, pos.y)["edge_m"]) < 10.0:
			_err("%s: in or at the river" % where)
		if String(s["node"]) != "" and P.find_by_id(_plan["nodes"], String(s["node"])).is_empty():
			_err("%s: node '%s' does not exist" % [where, String(s["node"])])
		if not poi_ids.is_empty() and not poi_ids.has(String(s["poi"])):
			_err("%s: poi '%s' is not in the registry" % [where, String(s["poi"])])
		for h: Variant in _plan["hamlets"]:
			var hd: Dictionary = h
			if hd.has("pos") and hd.has("radius_m") and (hd["pos"] as Vector2).distance_to(pos) < float(hd["radius_m"]) + 20.0:
				_err("%s: on the pad of hamlet '%s'" % [where, String(hd.get("id", ""))])
		if not dr.is_empty():
			for jdx in idx:
				var o: Dictionary = sites[jdx]
				if (o["pos"] as Vector2).distance_to(pos) < float(dr["min_spacing_m"]) - 0.5:
					_err("%s: %.0f m from '%s', under %.0f m" % [where, (o["pos"] as Vector2).distance_to(pos), String(o["id"]), float(dr["min_spacing_m"])])
	if not minimal and not dr.is_empty():
		var area_km2 := (2.0 * _half / 1000.0) * (2.0 * _half / 1000.0)
		var density := float(_plan["inputs"].get("knobs", {}).get("dungeon_density", 1.0))
		var want := mini(int(roundf(float(dr["per_km2"]) * area_km2 * density)), int(dr["max"]))
		var short := int(_plan["stats"].get("sites_unplaced", 0))
		want += int(_plan["stats"].get("wild_sites", 0))      # at the ends of the ways into the wild (the wide country)
		if sites.size() + short != want:
			_err("sites: %d placed and %d reported unplaced, the knob asks for %d" % [sites.size(), short, want])
