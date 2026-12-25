extends RefCounted
## Travellers on the region's roads (docs/cloud/l/ROADSIDE.md section 4): pedlars, pilgrims, drovers with their
## beasts and patrols of the kingdom, as cheap ambient agents (pillar P8).
##
## The roster is world data made with the roadside plan (RegionRoadside.setup): each traveller walks one route (the
## roads between two places, or a place and the valley's edge, or a gate and the edge) to and fro, and waits out of
## sight at each end (in the place, or beyond the valley). Where every member of a group is at time `t` (seconds)
## is `members(i, t)`: a pure function of the roster and `t`, with no state kept per traveller, so every machine and
## every player sees the same people at the same clock. Members keep to the carriageway: their sideways offset never
## passes the narrowest half width of the route.
##
## Route ends: a place's node (the hub's routes leave by its gates: the basin's own roads are Belorgard's traffic,
## game/ai/road_traffic.gd), an `edge_` node, or a basin gate.

const STREAM := RealmRng.STREAM_TRV_ENCOUNTER
const ENT := 0x52E000

var rs = null                              # RegionRoadside
var routes: Array = []                     # [{id, kind ("place-place" ...), a, b, poly, cum, length, hw, culture}]
var roster: Array = []                     # one Dictionary a traveller group (see `_agent`)
var rules := {}


func setup(p_rs: Object) -> void:
	var _qt := ValleyLife.QB()
	setup_q122(p_rs)
	ValleyLife.QE("roadside_travellers.setup", _qt)


func setup_q122(p_rs: Object) -> void:
	rs = p_rs
	rules = (rs.rules as Dictionary).get("travellers", {})
	routes = []
	roster = []
	_routes()
	_roster()


# ------------------------------------------------------------------ routes

## The shortest way from `a` to `b` over the region's roads (basin roads count only to leave the hub): the region
## road ids in order with their direction, or [] when there is none.
func _path(a: String, b: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _path_q122(a, b)
	ValleyLife.QE("roadside_travellers._path", _qt)
	return _qr


func _path_q122(a: String, b: String) -> Array:
	var dist := {a: 0.0}
	var prev := {}
	var done := {}
	var ids: Array = rs.adj.keys()
	ids.sort()
	while true:
		var best := ""
		var bd := INF
		for n: String in ids:
			if dist.has(n) and not done.has(n) and float(dist[n]) < bd:
				bd = float(dist[n])
				best = n
		if best == "" or best == b:
			break
		done[best] = true
		for e: Array in rs.adj[best]:
			var nb := String(e[1])
			var nd := bd + float(e[2])
			if not dist.has(nb) or nd < float(dist[nb]) - 0.0001:
				dist[nb] = nd
				prev[nb] = [best, String(e[0])]
	if not dist.has(b):
		return []
	var out: Array = []
	var cur := b
	while cur != a:
		var pv: Array = prev[cur]
		out.push_front([String(pv[1]), String(pv[0]), cur])
		cur = String(pv[0])
	return out


func _routes() -> void:
	var _qt := ValleyLife.QB()
	_routes_q122()
	ValleyLife.QE("roadside_travellers._routes", _qt)


func _routes_q122() -> void:
	var place_ids: Array = rs.places.keys()
	place_ids.sort()
	var edges: Array = []
	var gates: Array = []
	for n: String in rs.node_pos:
		if n.begins_with("edge_"):
			edges.append(n)
	for ex: Dictionary in rs.design.plan["basin"]["exits"]:
		if String(ex["kind"]) == "road" and rs.node_pos.has(String(ex["id"])):
			gates.append(String(ex["id"]))
	edges.sort()
	gates.sort()
	var pairs: Array = []
	for i in place_ids.size():
		for j in range(i + 1, place_ids.size()):
			pairs.append(["place-place", place_ids[i], place_ids[j]])
		for e: String in edges:
			pairs.append(["place-edge", place_ids[i], e])
	for g: String in gates:
		for e: String in edges:
			pairs.append(["gate-edge", g, e])
	for pr: Array in pairs:
		var steps := _path(String(pr[1]), String(pr[2]))
		var poly := PackedVector2Array()
		var hw := INF
		var start := ""
		var gap := false
		for st: Array in steps:
			var rid := String(st[0])
			if not rs.road_rec.has(rid):
				gap = gap or not poly.is_empty()  # a basin road past the first region road: the way runs through Belorgard
				continue                          # a basin road: the hub's routes start at its gate
			if gap:
				poly = PackedVector2Array()
				break
			if start == "":
				start = String(st[1])
			var rd: Dictionary = rs.road_rec[rid]
			var pts: PackedVector2Array = (rs.road_poly[rid] as PackedVector2Array).duplicate()
			if String(rd["to"]) == String(st[1]):
				pts.reverse()
			poly.append_array(pts if poly.is_empty() else pts.slice(1))
			hw = minf(hw, float(rd["half_width"]))
		if poly.size() < 2:
			continue
		var cum := PackedFloat64Array()
		cum.resize(poly.size())
		for q in range(1, poly.size()):
			cum[q] = cum[q - 1] + float(poly[q].distance_to(poly[q - 1]))
		var cul := String(rs.places[pr[1]]["culture"]) if rs.places.has(pr[1]) else ""
		if cul == "":
			var kg: Array = rs.kingdom_at(String(steps[steps.size() - 1][0]), 0.0) if rs.road_rec.has(String(steps[steps.size() - 1][0])) else ["", 0.0]
			cul = String(rs.places[kg[0]]["culture"]) if rs.places.has(kg[0]) else String(rs.rules.get("default_culture", "hearthfolk"))
		routes.append({"id": "%s:%s-%s" % pr, "kind": String(pr[0]), "a": String(pr[1]), "b": String(pr[2]), "start": start,
			"poly": poly, "cum": cum, "length": cum[cum.size() - 1], "hw": hw, "culture": cul})


# ------------------------------------------------------------------ the roster

func _f(key: int, a: int, b: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _f_q122(key, a, b)
	ValleyLife.QE("roadside_travellers._f", _qt)
	return _qr


func _f_q122(key: int, a: int, b: int) -> float:
	return RealmRng.draw_f01(rs.seed_val, ENT + key * 256 + a, STREAM, key, b)


func _range_f(v: Variant, key: int, a: int, b: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _range_f_q122(v, key, a, b)
	ValleyLife.QE("roadside_travellers._range_f", _qt)
	return _qr


func _range_f_q122(v: Variant, key: int, a: int, b: int) -> float:
	var arr: Array = v if v is Array else [v, v]
	return lerpf(float(arr[0]), float(arr[1]), _f(key, a, b))


func _range_i(v: Variant, key: int, a: int, b: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _range_i_q122(v, key, a, b)
	ValleyLife.QE("roadside_travellers._range_i", _qt)
	return _qr


func _range_i_q122(v: Variant, key: int, a: int, b: int) -> int:
	var arr: Array = v if v is Array else [v, v]
	return int(arr[0]) + mini(int(_f(key, a, b) * float(int(arr[1]) - int(arr[0]) + 1)), int(arr[1]) - int(arr[0]))


func _roster() -> void:
	var _qt := ValleyLife.QB()
	_roster_q122()
	ValleyLife.QE("roadside_travellers._roster", _qt)


func _roster_q122() -> void:
	var kinds: Array = rules.get("kinds", [])
	var cap := int(rules.get("max_routes_per_kind", 6))
	for ki in kinds.size():
		var kd: Dictionary = kinds[ki]
		var want: Array = kd.get("routes", [])
		var cands: Array = []
		for ri in routes.size():
			if want.has(String(routes[ri]["kind"])):
				cands.append([_f(ki + 1, ri, 0), ri])
		cands.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]) or (float(x[0]) == float(y[0]) and int(x[1]) < int(y[1])))
		cands = cands.slice(0, cap)
		var made := 0
		for ci in cands.size():
			var ri: int = cands[ci][1]
			var r: Dictionary = routes[ri]
			var n := int(floor(float(kd.get("per_km", 0.5)) * float(r["length"]) / 1000.0 + _f(ki + 1, ri, 1)))
			if made == 0 and ci == cands.size() - 1:
				n = maxi(n, int(rules.get("least_per_kind", 1)))
			for j in n:
				roster.append(_agent(kd, ki, ri, j))
				made += 1


## One group: {id, kind, route, speed (m/s), dwell (s at each end), phase (0..1 of its round trip), people, animals,
## species, outfit, role, hold, culture, lane (m right of the centre line, toward its own verge)}.
func _agent(kd: Dictionary, ki: int, ri: int, j: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _agent_q122(kd, ki, ri, j)
	ValleyLife.QE("roadside_travellers._agent", _qt)
	return _qr


func _agent_q122(kd: Dictionary, ki: int, ri: int, j: int) -> Dictionary:
	var key := 16 + ki
	var a := ri * 8 + j
	var sp: Array = kd.get("species", [])
	var r: Dictionary = routes[ri]
	var cul := String(r["culture"])
	if String(kd.get("id", "")) == "patrol":
		var mid: Array = rs.kingdom_at(_road_of(r), 0.0) if _road_of(r) != "" else ["", 0.0]
		if rs.places.has(mid[0]):
			cul = String(rs.places[mid[0]]["culture"])
	return {"id": "%s_%d_%d" % [kd.get("id", "t"), ri, j], "kind": String(kd.get("id", "traveller")), "route": ri,
		"speed": _range_f(kd.get("speed_mps", [1.0, 1.2]), key, a, 0), "dwell": _range_f(kd.get("dwell_s", [60.0, 120.0]), key, a, 1),
		"phase": _f(key, a, 2), "people": _range_i(kd.get("people", [1, 1]), key, a, 3), "animals": _range_i(kd.get("animals", [0, 0]), key, a, 4),
		"species": String(sp[mini(int(_f(key, a, 5) * sp.size()), sp.size() - 1)]) if not sp.is_empty() else "",
		"outfit": String(kd.get("outfit", "")), "role": String(kd.get("role", "commoner")), "hold": String(kd.get("hold", "")),
		"culture": cul, "lane": float(kd.get("lane_m", 0.8))}


func _road_of(r: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _road_of_q122(r)
	ValleyLife.QE("roadside_travellers._road_of", _qt)
	return _qr


func _road_of_q122(r: Dictionary) -> String:
	var mid: Vector2 = RegionRoadside.poly_at(r["poly"], r["cum"], float(r["length"]) * 0.5)[0]
	var best := ""
	var bd := INF
	for rid: String in rs.road_rec:
		for p: Vector2 in (rs.road_poly[rid] as PackedVector2Array):
			var d := p.distance_squared_to(mid)
			if d < bd:
				bd = d
				best = rid
	return best


# ------------------------------------------------------------------ where they are (pure functions of t)

## The group's state at `t` seconds: {visible, s (m along its route), dir (+1 out, -1 back)}. A group out of sight
## waits at an end (in the place, or past the edge of the valley).
func state(i: int, t: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = state_q122(i, t)
	ValleyLife.QE("roadside_travellers.state", _qt)
	return _qr


func state_q122(i: int, t: float) -> Dictionary:
	var ag: Dictionary = roster[i]
	var r: Dictionary = routes[int(ag["route"])]
	var l := float(r["length"])
	var v := maxf(float(ag["speed"]), 0.1)
	var w := float(ag["dwell"])
	var leg := l / v
	var period := 2.0 * (leg + w)
	var u := fposmod(t + float(ag["phase"]) * period, period)
	if u < w:
		return {"visible": false, "s": 0.0, "dir": 1.0}
	u -= w
	if u < leg:
		return {"visible": true, "s": u * v, "dir": 1.0}
	u -= leg
	if u < w:
		return {"visible": false, "s": l, "dir": -1.0}
	u -= w
	return {"visible": true, "s": l - u * v, "dir": -1.0}


## Every member of group `i` at `t`: [{pos: Vector2, fwd: Vector2 (unit, the way it walks), what ("person" |
## "animal"), n}]; [] while the group is out of sight. People walk in file, beasts ahead (a drove) or behind (a pack
## mule), all on the carriageway.
func members(i: int, t: float) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = members_q122(i, t)
	ValleyLife.QE("roadside_travellers.members", _qt)
	return _qr


func members_q122(i: int, t: float) -> Array:
	var st := state(i, t)
	if not bool(st["visible"]):
		return []
	var ag: Dictionary = roster[i]
	var r: Dictionary = routes[int(ag["route"])]
	var l := float(r["length"])
	var hw := float(r["hw"])
	var dsg := float(st["dir"])
	var gap := float(rules.get("file_gap_m", 1.3))
	var spread := float(rules.get("herd_spread_m", 2.6))
	var out: Array = []
	var lane := clampf(float(ag["lane"]), 0.0, maxf(hw - 0.45, 0.0))
	var at := func(s: float, side: float) -> Dictionary:
		var pa: Array = RegionRoadside.poly_at(r["poly"], r["cum"], clampf(s, 0.0, l))
		var tg: Vector2 = (pa[1] as Vector2) * dsg
		var right := Vector2(-tg.y, tg.x)
		return {"pos": (pa[0] as Vector2) + right * clampf(side, -(hw - 0.35), hw - 0.35), "fwd": tg}
	var s0 := float(st["s"])
	for k in int(ag["people"]):
		var m: Dictionary = at.call(s0 - dsg * gap * float(k), lane + (0.35 if k % 2 == 1 else 0.0))
		m["what"] = "person"
		m["n"] = k
		out.append(m)
	var na := int(ag["animals"])
	var ahead := String(ag["kind"]) == "drover"
	for k2 in na:
		var row := k2 / 2
		var side := (float(k2 % 2) - 0.5) * spread * (0.6 + 0.4 * _f(40, i, k2))
		var ds := (2.0 + float(row) * 1.5) if ahead else -(1.8 + float(row) * 1.6)
		var m2: Dictionary = at.call(s0 + dsg * ds, side if ahead else lane)
		m2["what"] = "animal"
		m2["n"] = k2
		out.append(m2)
	return out
