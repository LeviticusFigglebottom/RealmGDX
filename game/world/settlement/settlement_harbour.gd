class_name SettlementHarbour
extends RefCounted
## The harbour of a town that stands on a great water (region_planner.gd "harbour"): where its quay runs along the shore, the
## jetties and the mole, and what lies there. Planned before the town's outline, so the streets come down to it; its pieces are
## HarbourProps' (rules "harbour"). Pure: design, hamlet and people in, records out.

const SitePlan := preload("res://world/grammar/valley_site_plan.gd")

const PIECE_M := 8.0


static func rules() -> Dictionary:
	return SettlementPlanner.rules()["harbour"]


static func _edge(design: RegionDesign, p: Vector2) -> float:
	return design._query_river_info(p.x, p.y).x


## The way off the shore at `p` (down the distance to the bank), a unit vector.
static func _out(design: RegionDesign, p: Vector2) -> Vector2:
	const E := 6.0                         # wide enough that a wandering waterline does not turn a quay's piece
	var g := Vector2(_edge(design, p + Vector2(E, 0)) - _edge(design, p - Vector2(E, 0)), _edge(design, p + Vector2(0, E)) - _edge(design, p - Vector2(0, E)))
	return -g.normalized() if g.length() > 0.001 else Vector2.ZERO


## {at, line, out, water_y, deck_y, jetties: [{root, dir, runs}], mole: [Vector2], ...}, {} when the shore is too far off.
static func plan(design: RegionDesign, hm: Dictionary, tier: String, culture: String) -> Dictionary:
	var r := rules()
	var hb: Dictionary = hm["harbour"]
	var c: Vector2 = hm["pos"]
	var front := float(r["front_edge_m"])
	# The nearest shore: walked down the distance to the bank.
	var at := c
	for _k in 60:
		var e := _edge(design, at)
		if e <= front + 0.05:
			break
		var d := _out(design, at) if e < 38.0 else Vector2.ZERO
		if d == Vector2.ZERO:
			d = hb["dir"]
		at += d * minf(maxf(e - front, 0.1), 6.0)
	if absf(_edge(design, at) - front) > 1.5 or at.distance_to(c) > 170.0:
		return {}
	var pieces := int((r["quay"] as Dictionary).get(tier, 0))
	var line: Array[Vector2] = [at]
	for side: float in [1.0, -1.0]:
		var p := at
		for _n in maxi(pieces, 2) / 2:
			var o := _out(design, p)
			var q := p + Vector2(-o.y, o.x) * side * PIECE_M
			for _fit in 4:
				q -= _out(design, q) * (front - _edge(design, q))
			var turn := (q - p).normalized().dot(Vector2(-o.y, o.x) * side)
			if turn < 0.82 or absf(_edge(design, q) - front) > 1.0:
				break                          # the shore turns away too sharply for a quay
			if side > 0.0:
				line.append(q)
			else:
				line.push_front(q)
			p = q
	var level := float(hb["level"])
	var wl := design.water_at(at.x, at.y)
	if wl > RegionDesign.NO_WATER:
		level = wl
	var out := {"at": at, "culture": culture, "dir": _out(design, at), "line": PackedVector2Array(line), "quay": pieces > 0, "water_y": level, "deck_y": snappedf(level + float(r["deck_m"]), 0.25),
		"face": "quay_" + String((r["quays"] as Dictionary).get(culture, (r["quays"] as Dictionary)["default"])), "jetties": [], "mole": [], "berths": [], "crane": (r["crane"] as Array).has(tier)}
	# ---- jetties, evenly along the quay
	var nj := int((r["jetties"] as Dictionary).get(tier, 1))
	for j in nj:
		var i := clampi(int(round(float(line.size() - 1) * (float(j) + 0.5) / float(nj))), 0, line.size() - 1)
		var dir := _out(design, line[i])
		var root: Vector2 = line[i] + dir * (2.0 if pieces > 0 else -3.0)
		(out["jetties"] as Array).append({"root": root, "dir": dir, "runs": int(r["runs"]) + (0 if pieces > 0 else -1)})
	# ---- the mole: out from the quay's upper end, then round before it
	var nm := int((r["mole"] as Dictionary).get(tier, 0))
	if nm > 0 and line.size() > 3:
		var p2: Vector2 = line[0]
		var along := (line[0] - line[1]).normalized()
		var sea := _out(design, p2)
		var way := (sea * 0.8 + along * 0.6).normalized()
		var mole: Array = [p2]
		for k in nm:
			var turn2 := clampf((float(k) - 2.0) / maxf(float(nm) - 3.0, 1.0), 0.0, 1.0)
			var d2 := (way * (1.0 - turn2) + (sea * 0.45 - along).normalized() * turn2).normalized()
			p2 += d2 * PIECE_M
			mole.append(p2)
		out["mole"] = mole
	_berths(design, out, r, culture, pieces)
	return out


## What lies in the harbour: small boats at the jetties' sides, a ship along the quay where the water is deep enough for her.
static func _berths(design: RegionDesign, h: Dictionary, r: Dictionary, culture: String, pieces: int) -> void:
	var small: Array = (r["small"] as Dictionary).get(culture, (r["small"] as Dictionary)["default"])
	var ship := String((r["ships"] as Dictionary).get(culture, (r["ships"] as Dictionary)["default"]))
	var n := 0
	# Her own berth: the outer half of a jetty's side, her bow in, so that she is hauled off astern into open water (HarbourShips).
	if pieces > 0:
		for j3: Dictionary in h["jetties"]:
			var o3: Vector2 = j3["dir"]
			for side3: float in [1.0, -1.0]:
				var hull: Dictionary = HarbourProps.BOATS[ship]
				var at3: Vector2 = (j3["root"] as Vector2) + o3 * (8.0 * float(j3["runs"]) + 4.0 - float(hull["l"]) * 0.5) + Vector2(-o3.y, o3.x) * side3 * (2.6 + float(hull["b"]))
				if not h.has("ship") and _floats(design, h, ship, at3, -o3):
					h["ship"] = {"boat": ship, "pos": at3, "out": o3, "warp_m": 30.0}
					j3["ship_side"] = side3
	for j: Dictionary in h["jetties"]:
		var dir: Vector2 = j["dir"]
		var tg := Vector2(-dir.y, dir.x)
		for k: float in [7.0, 17.0]:
			for side: float in [1.0, -1.0]:
				var what := String(small[n % small.size()])
				var p: Vector2 = (j["root"] as Vector2) + dir * k + tg * side * (1.7 + float(HarbourProps.BOATS[what]["b"]))
				n += 1
				if n % 4 != 3 and (k < 10.0 or float(j.get("ship_side", 0.0)) != side):
					_moor(design, h, what, p, dir if side > 0.0 else -dir)


static func _moor(design: RegionDesign, h: Dictionary, what: String, p: Vector2, dir: Vector2) -> void:
	if _floats(design, h, what, p, dir):
		(h["berths"] as Array).append({"boat": what, "pos": p, "dir": dir})


static func _floats(design: RegionDesign, h: Dictionary, what: String, p: Vector2, dir: Vector2) -> bool:
	var b: Dictionary = HarbourProps.BOATS[what]
	for k: float in [-0.45, 0.0, 0.45]:       # she floats at bow, waist and stern
		var q := p + dir * float(b["l"]) * k
		if design.sample_height(q.x, q.y) > float(h["water_y"]) - float(b["d"]) - 0.15:
			return false
	return true


## The street along the quay, level with its deck: the works that need the water front it.
static func street(h: Dictionary) -> Dictionary:
	var pts := PackedVector2Array()
	var line: PackedVector2Array = h["line"]
	for i in line.size():
		var t := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var n := Vector2(t.y, -t.x)
		if n.dot(h["dir"]) > 0.0:
			n = -n
		pts.append(line[i] + n * (6.3 if bool(h["quay"]) else 9.0))
	var st := {"points": pts, "half_width": 2.2, "real": false, "ring": false, "lane": false, "from_m": 0.0, "level": 0, "whole": true, "quay": true}
	if bool(h["quay"]):
		st["y"] = float(h["deck_y"])
	return st


## The strip between that street and the water, where no house is built.
static func ground(h: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var line: PackedVector2Array = h["line"]
	for i in range(1, line.size()):
		for k: float in [0.0, 0.5, 1.0]:
			out.append(Rect2(line[i - 1].lerp(line[i], k) - Vector2(3.0, 3.0), Vector2(6.0, 6.0)))
	return out


## Sets the pieces down.
static func lay(h: Dictionary, cx: Variant, sid: String) -> void:
	var line: PackedVector2Array = h["line"]
	var deck := float(h["deck_y"])
	var made := [0]
	var put := func(kind: String, p: Vector2, dir: Vector2, y: float, sx: float, sd: int) -> void:
		var part := SettlementPlanner._part(cx, SettlementPlanner._group(cx, p, 0, 0.0), "%s_hb%d" % [sid, made[0]], "prop", kind, p, SitePlan.quarter(dir), sd, y, {})
		part["dir"] = dir
		part["of"] = "harbour"
		if sx != 1.0:
			part["sx"] = sx
		made[0] += 1
	if bool(h["quay"]):
		for i in line.size() - 1:
			var e := line[i + 1] - line[i]
			var dir := Vector2(e.y, -e.x).normalized()
			if dir.dot(h["dir"]) < 0.0:
				dir = -dir
			var mid := (line[i] + line[i + 1]) * 0.5
			put.call(String(h["face"]), mid, dir, deck, snappedf((e.length() + 0.12) / PIECE_M, 0.01), 1 + i % 3)
			if i == 1 and bool(h["crane"]):
				put.call("harbour_crane", mid - dir * 0.4, dir, deck, 1.0, 1)
			elif i % 3 == 0:
				put.call(String(SettlementCity.culture_rules(cx.r, String(h["culture"])).get("lamp", "lamp_post")), mid - dir * 1.9, dir, deck, 1.0, 1)
			elif i % 3 == 2:
				put.call("crates" if i % 2 == 0 else "barrels", mid - dir * 1.4, dir, deck, 1.0, 1 + i % 4)
	for j: Dictionary in h["jetties"]:
		var d: Vector2 = j["dir"]
		for k in int(j["runs"]):
			put.call("jetty_run", (j["root"] as Vector2) + d * (4.0 + 8.0 * k), d, deck, 1.0, 1 + k % 2)
		put.call("jetty_head", (j["root"] as Vector2) + d * (8.0 * int(j["runs"]) + 2.5), d, deck, 1.0, 1)
	var mole: Array = h["mole"]
	for m in range(1, mole.size()):
		var e2 := (mole[m] as Vector2) - (mole[m - 1] as Vector2)
		var o := Vector2(e2.y, -e2.x).normalized()
		var inner: Vector2 = line[line.size() / 2]
		if o.dot((mole[m] as Vector2) - inner) < 0.0:
			o = -o
		put.call("mole_run", ((mole[m] as Vector2) + (mole[m - 1] as Vector2)) * 0.5, o, deck, snappedf((e2.length() + 0.5) / PIECE_M, 0.01), 1 + m % 3)
	if mole.size() > 1:
		put.call("mole_head", mole[mole.size() - 1], h["dir"], deck, 1.0, 1)
	for b: Dictionary in h["berths"]:
		put.call("boat_" + String(b["boat"]), b["pos"], b["dir"], float(h["water_y"]), 1.0, 1)
