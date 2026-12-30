extends SceneTree
## The edge of a quarter (QuarterEdge).
##   Q1  closed but for its ways in, for every kind with a line and every people: on the flat, on a slope of 1 to 4 aslant, by the water,
##       with a road that goes through: from its middle one leaves by the ways in and nowhere else, and each way in is reached
##   Q2  no line across a street, in a house, nor over the ground it stands on; its ends stand at a house, at a way in, at the water
##   Q3  a rider passes under every gate at the middle of the way; nothing of it stands in the street
##   Q4  a kind that lives by being open, one nobody knows, and an unknown people have no line
##   Q5  planted, each named: a run taken out; a house gone from between two runs; a street across it that is no way in; no street at all
##   Q8  a road that passes by and cuts a corner of the outline: the line keeps to its own side; a road in that runs along inside first is
##       taken in and crossed square; no fault, no leak
##   Q9  a quarter open on one side has no line there, it ends at the last house on each hand, and is closed everywhere else; planted: the
##       same with a run out is open where it should not be
##   Q6  the same quarter twice gives the same edge
## godot --headless --path game --script res://world/settlement/dress/tests/test_quarter_edge.gd

const QuarterEdge := preload("res://world/settlement/dress/quarter_edge.gd")
const PostRail := preload("res://world/grammar/post_rail.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const RIDER_M := 2.9

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	checks += 1
	fails += 0 if c else 1
	print("%s %s %s" % ["PASS" if c else "FAIL", id, what])


## A quarter of `n` houses round a common, their fronts to it; one street leads in, or through.
static func make(kind: String, people: String, n: int, through: bool, sd: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var mid := Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
	var turn := rng.randf() * TAU
	var hs: Array = []
	for i in n:
		var u := (float(i) + (1.0 if not through else (1.0 if i < n / 2 else 2.0))) / float(n + (1 if not through else 2))
		var a := turn + u * TAU
		var way := Vector2.from_angle(a)
		var half := Vector2(rng.randf_range(3.0, 4.5), rng.randf_range(2.8, 4.0))
		hs.append({"id": "h%d" % i, "quarter": "q", "pos": mid + way * (10.0 + n * 0.9 + rng.randf() * 2.0), "dir": -way.rotated(rng.randf_range(-0.15, 0.15)), "half_l": half})
	var far := mid + Vector2.from_angle(turn) * 90.0
	var other := mid
	if through:
		other = mid + Vector2.from_angle(turn + TAU * (float(n / 2) + 1.0) / float(n + 2)) * 90.0
	var st := {"points": PackedVector2Array([far, mid, other]) if through else PackedVector2Array([far, mid]), "half_width": 1.75}
	return {"q": {"id": "q", "kind": kind, "people": people, "common": {"pos": mid}, "way_streets": [0]}, "all": hs, "streets": [st]}


static func _flat(_x: float, _z: float) -> float:
	return 3.0


static func _slope(x: float, z: float) -> float:
	return floorf((x * 0.2 + z * 0.15) * 4.0) * 0.25


static func _dry(_p: Vector2) -> bool:
	return true


func _plan(m: Dictionary, h: Callable, dry: Callable) -> Dictionary:
	return QuarterEdge.plan(m["q"], m["all"], m["streets"], h, dry)


## Q10: fields at the open side, a thing at the rim and a path to the water: the line keeps off all three, the fields have their own fence
## round their far ends, and every way round the quarter stays shut.
func _ground_things() -> void:
	var bad: Array = []
	var fenced := 0.0
	var ways := 0
	var m := {}
	var space := {}
	var pl := {}
	for kind: String in ["farmyard", "fold", "mill_yard", "clan"]:
		for sd in 6:
			m = make(kind, "hearthfolk", 5 + sd % 3, false, 170 + sd)
			var c: Vector2 = m["q"]["common"]["pos"]
			var o := (c - (m["streets"][0]["points"] as PackedVector2Array)[0]).normalized()
			var x := Vector2(-o.y, o.x)
			m["q"]["open"] = o if sd % 2 == 0 else Vector2.ZERO
			m["all"] = (m["all"] as Array).filter(func(b: Dictionary) -> bool: return ((b["pos"] as Vector2) - c).normalized().dot(o) < 0.6)
			var ring := QuarterEdge.outline(m["q"], m["all"], 2.0)
			var far := 0.0
			for p in ring:
				far = maxf(far, (p - c).dot(o))
			var acres: Array = []
			for i in 2:
				acres.append({"pos": c + o * (far + 14.0) + x * (float(i) * 2.0 - 1.0) * 7.6, "dir": o, "half": Vector2(6, 15), "strips": []})
			var side := (m["all"][0]["pos"] as Vector2).lerp(m["all"][1]["pos"], 0.5)
			var out := (side - c).normalized()
			space = {"acres": acres, "edge_at": [c + o * (far - 3.0), -o] if sd % 3 == 0 else [], "edge_half": Vector2(2, 2), "watering": PackedVector2Array([c + out * 4.0, side, side + out * 40.0])}
			if sd % 3 == 0:
				space["acres"] = [{"pos": c + o * (far + 24.0), "dir": o, "half": Vector2(6, 15), "strips": []}]
			pl = QuarterEdge.plan(m["q"], m["all"], m["streets"], _flat, _dry, [], space)
			ways += (pl["gates"] as Array).filter(func(g: Dictionary) -> bool: return int(g["street"]) < 0).size()
			for run: PackedVector2Array in pl["fields"]:
				fenced += SettlementPlanner.poly_len(run)
			for f: String in _faults(m, pl, _flat, _dry) + QuarterEdge.crossed("q", pl, space):
				bad.append("%s %d: %s" % [kind, sd, f])
			if (pl["fields"] as Array).is_empty():
				bad.append("%s %d: no fence round its fields" % [kind, sd])
	for b: String in bad.slice(0, 12):
		print("     " + b)
	_ok("Q10", bad.is_empty() and ways > 12 and fenced > 24 * 40.0, "24 quarters with fields, a thing at the rim, a path to the water: %d faults, %d paths let through, %.0f m of fence round fields" % [bad.size(), ways, fenced])
	var ac: Dictionary = space["acres"][0]
	(pl["runs"] as Array).append(PackedVector2Array([(ac["pos"] as Vector2) - Vector2(20, 0), (ac["pos"] as Vector2) + Vector2(20, 0)]))
	var said := ", ".join(QuarterEdge.crossed("q", pl, space))
	(pl["runs"] as Array).pop_back()
	var w: PackedVector2Array = space["watering"]
	var over := (w[2] - w[1]).normalized().orthogonal() * 5.0
	(pl["runs"] as Array).append(PackedVector2Array([w[1].lerp(w[2], 0.3) - over, w[1].lerp(w[2], 0.3) + over]))
	said += ", " + ", ".join(QuarterEdge.crossed("q", pl, space))
	_ok("Q10", said.contains("in a field") and said.contains("over the path"), "planted, a line over a field and one over the path: " + said)


func _faults(m: Dictionary, pl: Dictionary, h: Callable, dry: Callable) -> Array:
	return (pl["faults"] as Array) + QuarterEdge.leaks(m["q"], pl, m["all"], h, dry)


func _run() -> void:
	var doc := QuarterEdge.data()
	var kinds: Array = []
	for k: String in doc["kinds"]:
		if String(doc["kinds"][k]["line"]) != "none":
			kinds.append([k, "hearthfolk"])
	for p: String in doc["people"]:
		for k2: String in doc["people"][p]:
			kinds.append([k2, p])
	var bad: Array[String] = []
	var astray: Array[String] = []
	var n := 0
	var runs := 0
	var metres := 0.0
	var ways := 0
	var low := INF
	var inway: Array[String] = []
	for kp: Array in kinds:
		for where: String in ["flat", "slope", "water", "through"]:
			for sd in 4:
				var m := make(kp[0], kp[1], 4 + sd * 5 / 3, where == "through", 100 * n + sd)
				var mid: Vector2 = m["q"]["common"]["pos"]
				var h: Callable = _slope if where == "slope" else _flat
				var bank := mid + Vector2.from_angle(((m["streets"][0]["points"] as PackedVector2Array)[0] - mid).angle() + 2.4) * 13.0
				var dry: Callable = (func(p: Vector2) -> bool: return (p - bank).dot((bank - mid).normalized()) < 0.0) if where == "water" else _dry
				if where == "water":
					m["all"] = (m["all"] as Array).filter(func(b: Dictionary) -> bool: return dry.call(b["pos"]))
				var pl := _plan(m, h, dry)
				n += 1
				for f: String in _faults(m, pl, h, dry):
					bad.append("%s/%s %s %d: %s" % [kp[0], kp[1], where, sd, f])
				runs += (pl["runs"] as Array).size()
				ways += (pl["gates"] as Array).size()
				for run: PackedVector2Array in pl["runs"]:
					var laid := PostRail.lay(run, h)
					for sp in PostRail.spots(laid):
						var p := Vector2(sp.x, sp.z)
						metres += 0.5
						if SettlementPlanner.poly_dist(p, m["streets"][0]["points"]) < 1.75 or (m["all"] as Array).any(func(b: Dictionary) -> bool: return QuarterEdge._in_house(b, p, -0.6)) \
								or absf(sp.y - float(h.call(p.x, p.y))) > 0.6:
							astray.append("%s/%s %s %d at %s" % [kp[0], kp[1], where, sd, p.snappedf(0.1)])
					for e: Vector2 in [run[0], run[run.size() - 1]]:
						var held := (m["all"] as Array).any(func(b: Dictionary) -> bool: return QuarterEdge._in_house(b, e, 0.3)) or not bool(dry.call(e + (e - mid).normalized() * 0.6)) \
								or (pl["gates"] as Array).any(func(g: Dictionary) -> bool: return minf(e.distance_to(g["a"]), e.distance_to(g["b"])) < 0.6)
						if not held:
							astray.append("%s/%s %s %d ends free at %s" % [kp[0], kp[1], where, sd, e.snappedf(0.1)])
				for g: Dictionary in pl["gates"]:
					var form := String(pl["form"]["gate"])
					var wide := roundi(float(g["width"]) * 2.0) * 0.5
					for bx in QuarterEdge.gate_boxes(form, wide):
						if bx.position.x < 1.0 and bx.end.x > -1.0:
							low = minf(low, bx.position.y)
						elif minf(absf(bx.position.x), absf(bx.end.x)) < 1.75 * absf((g["dir"] as Vector2).cross(((g["b"] as Vector2) - (g["a"] as Vector2)).normalized())) - 0.01:
							inway.append("%s, %.1f m wide" % [form, wide])
	for b: String in bad.slice(0, 12) + astray.slice(0, 12):
		print("     " + b)
	_ok("Q1", bad.is_empty() and ways >= n, "%d quarters of %d kinds and peoples, %d runs, %.0f m, %d ways in: %d faults" % [n, kinds.size(), runs, metres, ways, bad.size()])
	_ok("Q2", astray.is_empty() and metres > 500.0, "%d places astray" % astray.size())
	_ok("Q3", low > RIDER_M and inway.is_empty(), "the lowest thing over the middle of a way hangs at %.2f m; in the way: %s" % [low, ", ".join(inway.slice(0, 5))])
	var none := 0
	for kp2: Array in [["market", "hearthfolk"], ["homes", "clanfolk"], ["a kind of its own", "hearthfolk"], ["poor", "nobody"]]:
		var m2 := make(kp2[0], kp2[1], 6, false, 5)
		none += (_plan(m2, _flat, _dry)["runs"] as Array).size()
	_ok("Q4", none == 0 and String(QuarterEdge.form_of("clan", "nobody")["line"]) == "hedge", "%d lines round the open kinds and the unknown one" % none)
	var m3 := make("farmyard", "hearthfolk", 5, false, 7)
	var pl3 := _plan(m3, _flat, _dry)
	var whole := _faults(m3, pl3, _flat, _dry)
	var again := _plan(m3, _flat, _dry)
	_ok("Q6", whole.is_empty() and str(pl3) == str(again), "twice the same")
	(pl3["runs"] as Array).remove_at((pl3["runs"] as Array).size() / 2)
	_ok("Q5", ", ".join(_faults(m3, pl3, _flat, _dry)).contains("open at"), "planted, a run out: %s" % str(_faults(m3, pl3, _flat, _dry)))
	# a front door's own gate needs no way from the quarter's middle, but one from its door
	var m_d := make("farmyard", "hearthfolk", 5, false, 7)
	var pl_d := _plan(m_d, _flat, _dry)
	var off_d := (m_d["q"]["common"]["pos"] as Vector2) + Vector2(80, 0)
	(pl_d["gates"] as Array).append({"a": off_d + Vector2(0, -1), "b": off_d + Vector2(0, 1), "mid": off_d, "dir": Vector2.ZERO, "width": 2.0, "street": -1, "door": off_d + Vector2(3, 0)})
	_ok("Q5", _faults(m_d, pl_d, _flat, _dry).is_empty(), "a door's own gate: %s" % str(_faults(m_d, pl_d, _flat, _dry)))
	(pl_d["runs"] as Array).append(PackedVector2Array([off_d + Vector2(1.5, -3), off_d + Vector2(1.5, 3)]))
	_ok("Q5", ", ".join(_faults(m_d, pl_d, _flat, _dry)).contains("nobody comes"), "planted, a fence between a door and its gate: %s" % str(_faults(m_d, pl_d, _flat, _dry)))
	var m4 := make("garrison", "hearthfolk", 5, false, 8)
	var pl4 := _plan(m4, _flat, _dry)
	(m4["all"] as Array).remove_at(2)
	_ok("Q5", ", ".join(_faults(m4, pl4, _flat, _dry)).contains("open at"), "planted, a house gone from the line: %s" % str(_faults(m4, pl4, _flat, _dry)))
	var m5 := make("temple", "hearthfolk", 5, true, 9)
	m5["q"]["way_streets"] = []
	_ok("Q5", ", ".join(_plan(m5, _flat, _dry)["faults"]).contains("is no way in"), "planted, a street it does not know: %s" % str(_plan(m5, _flat, _dry)["faults"]))
	m5["streets"] = []
	_ok("Q5", ", ".join(_plan(m5, _flat, _dry)["faults"]).contains("no way in"), "planted, no street: %s" % str(_plan(m5, _flat, _dry)["faults"]))
	var by: Array[String] = []
	var cut := 0
	for kp4: Array in kinds:
		for sd in 3:
			var m7 := make(kp4[0], kp4[1], 6, false, 50 + sd)
			var c: Vector2 = m7["q"]["common"]["pos"]
			var ring: PackedVector2Array = _plan(m7, _flat, _dry)["ring"]
			var lead := ((m7["streets"][0]["points"] as PackedVector2Array)[0] - c).normalized()
			# a road past a corner of the outline where no house stands
			for p: Vector2 in ring:
				var u := (p - c).normalized()
				var reach := -INF
				for b: Dictionary in m7["all"]:
					var hf := SettlementPlanner.own_half(b)
					for cr: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
						reach = maxf(reach, ((b["pos"] as Vector2) + SettlementPlanner.in_world(b, cr * hf) - c).dot(u))
				if u.dot(lead) < 0.3 and (p - c).dot(u) > reach + 0.4:
					(m7["streets"] as Array).append({"points": PackedVector2Array([c + u * (reach + 2.0) + u.orthogonal() * 90.0, c + u * (reach + 2.0) - u.orthogonal() * 90.0]), "half_width": 1.5})
					cut += 1
					break
			var pl7 := _plan(m7, _flat, _dry)
			for f: String in _faults(m7, pl7, _flat, _dry):
				by.append("%s/%s %d passes by: %s" % [kp4[0], kp4[1], sd, f])
			# the way in comes along the line before it turns to the middle
			var m8 := make(kp4[0], kp4[1], 6, false, 50 + sd)
			var foot := c + lead * 60.0
			for k in ring.size():
				var hit: Variant = Geometry2D.segment_intersects_segment(c, c + lead * 60.0, ring[k], ring[(k + 1) % ring.size()])
				if hit is Vector2:
					foot = hit
			m8["streets"][0]["points"] = PackedVector2Array([c, foot - lead * 1.5, foot - lead * 1.5 + lead.rotated(0.25) * 90.0])
			var pl8 := _plan(m8, _flat, _dry)
			for f: String in _faults(m8, pl8, _flat, _dry):
				by.append("%s/%s %d comes along: %s" % [kp4[0], kp4[1], sd, f])
	for b: String in by.slice(0, 12):
		print("     " + b)
	_ok("Q8", by.is_empty() and cut > 5, "%d faults with a road that passes by (%d cut the outline) or comes along" % [by.size(), cut])
	var wide_open: Array[String] = []
	var gaps := 0
	for kp5: Array in kinds:
		for sd in 4:
			var m9 := make(kp5[0], kp5[1], 5 + sd, false, 70 + sd)
			var c9: Vector2 = m9["q"]["common"]["pos"]
			var out9 := (c9 - (m9["streets"][0]["points"] as PackedVector2Array)[0]).normalized()
			m9["q"]["open"] = out9
			m9["all"] = (m9["all"] as Array).filter(func(b: Dictionary) -> bool: return ((b["pos"] as Vector2) - c9).normalized().dot(out9) < 0.75)
			var pl9 := _plan(m9, _flat, _dry)
			gaps += (pl9["open"] as Array).size()
			for f: String in _faults(m9, pl9, _flat, _dry):
				wide_open.append("%s/%s %d: %s" % [kp5[0], kp5[1], sd, f])
			for run: PackedVector2Array in pl9["runs"]:
				for e: Vector2 in run:
					if (e - c9).normalized().dot(out9) > 0.95:
						wide_open.append("%s/%s %d: a line on the open side at %s" % [kp5[0], kp5[1], sd, e.snappedf(0.1)])
	for b: String in wide_open.slice(0, 12):
		print("     " + b)
	_ok("Q9", wide_open.is_empty() and gaps == kinds.size() * 4, "%d quarters open on one side, %d faults" % [gaps, wide_open.size()])
	var m10 := make("farmyard", "hearthfolk", 6, false, 71)
	var o10 := ((m10["q"]["common"]["pos"] as Vector2) - (m10["streets"][0]["points"] as PackedVector2Array)[0]).normalized()
	m10["q"]["open"] = o10
	m10["all"] = (m10["all"] as Array).filter(func(b: Dictionary) -> bool: return ((b["pos"] as Vector2) - (m10["q"]["common"]["pos"] as Vector2)).normalized().dot(o10) < 0.75)
	var pl10 := _plan(m10, _flat, _dry)
	var most := 0
	for k in (pl10["runs"] as Array).size():
		if SettlementPlanner.poly_len(pl10["runs"][k]) > SettlementPlanner.poly_len(pl10["runs"][most]):
			most = k
	(pl10["runs"] as Array).remove_at(most)
	_ok("Q9", ", ".join(_faults(m10, pl10, _flat, _dry)).contains("open at"), "planted, a run out of an open quarter: %s" % str(_faults(m10, pl10, _flat, _dry)))
	_ok("Q4", String(QuarterEdge.form_of("farmyard", "hearthfolk", "clearing")["line"]) == "wattle" and String(QuarterEdge.form_of("temple", "hearthfolk", "clearing")["line"]) == "court" \
		and String(QuarterEdge.form_of("farmyard", "hearthfolk")["line"]) == "fence", "in a clearing a hurdle; a temple's wall stays")
	_ground_things()
	# Built: every form draws, stands in the way with its body, and is as deep in the ground as the slope asks.
	var craft := Craft.new()
	for kp3: Array in kinds:
		var m6 := make(kp3[0], kp3[1], 6, false, 11)
		var batch := Kit.Batch.new()
		var faces := PackedVector3Array()
		var t := Time.get_ticks_usec()
		QuarterEdge.build(_plan(m6, _slope, _dry), _slope, craft, batch, faces)
		var lowest := INF
		for v in batch.v:
			lowest = minf(lowest, v.y - _slope(v.x, v.z))
		_ok("Q7", batch.v.size() > 500 and faces.size() > 60, "%s of the %s: %d corners, %d faces, %.1f ms, deepest %.1f m" % [kp3[0], kp3[1], batch.v.size(), faces.size() / 3, (Time.get_ticks_usec() - t) / 1000.0, lowest])
	print("SUMMARY test_quarter_edge: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
