class_name SettlementAudit
extends RefCounted
## Is a settlement laid out by reason? (the owner's playtest, 2026-12-21: walls "completely messed up", a gate at an angle,
## "random stuff everywhere ... not even oriented correctly"). Reads a finished design; every breach is a line of text:
##   prop    every loose piece belongs to something (its part's or dress row's `of`) and stands by it: against its building's
##           wall with its back to it, on the square, by its street, in its field or its compound; none in a street's way
##   square  the square's own piece stands on it, beside the ways that cross there; stalls, seats and the board face the market
##   house   every door looks at its street
##   gate    square to its road and to the wall either side of it, the road through its middle
##   wall    the ring closes: run meets run, no overlap, no step a walker sees; only water opens it
## Pure; used by tests/test_settlement_placement.gd, with planted faults.

const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const DressProps := preload("res://world/settlement/dress/dress_props.gd")
const GATE_DEG := 4.0
const FACES_IN := ["market_stall", "bench", "notice_board", "hitching_rail", "water_trough", "smith_stock"]


static func _cos(deg: float) -> float:
	return cos(deg_to_rad(deg))


static func _rect_poly(rc: Rect2, pts: PackedVector2Array) -> float:
	var best := INF
	for i in range(1, pts.size()):
		best = minf(best, SettlementCity.rect_seg_dist(rc, pts[i - 1], pts[i]))
	return best


static func half_of(type: String, rot: int) -> Vector2:
	var h := Vector2(0.4, 0.4)
	if type.begins_with("lamp"):
		h = Vector2(0.3, 0.3)
	elif DressProps.HALF.has(type):
		h = DressProps.HALF[type]
	elif (SettlementDress.data().get("sizes", {}) as Dictionary).has(type):
		var a: Array = SettlementDress.data()["sizes"][type]
		h = Vector2(float(a[0]), float(a[1]))
	return h if (rot & 1) == 0 else Vector2(h.y, h.x)


## Every breach in one settlement.
static func faults(design: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	var id := String(rec["hamlet_id"])
	var by := {}
	for b: Dictionary in rec["buildings"]:
		by[String(b["id"])] = b
	var c: Vector2 = rec["pos"]
	var sq: Rect2 = rec.get("square", Rect2(c - Vector2(14, 14), Vector2(28, 28)))
	var streets: Array = rec["streets"]
	# ---- props
	var props: Array = []
	for st: Dictionary in design.sites:
		if String(st.get("settlement", "")) != String(rec["id"]):
			continue
		for p: Dictionary in st["parts"]:
			if String(p["kind"]) == "prop" and String(p.get("of", "")) != "wall":
				props.append(p)
		if st.has("dress"):
			props.append_array(st["dress"]["props"])
	for p2: Dictionary in props:
		var type := String(p2["type"])
		var of := String(p2.get("of", ""))
		var pos: Vector2 = p2["pos"]
		var rot := int(p2["rot"])
		var h := half_of(type, rot)
		var rc := Rect2(pos - h, h * 2.0)
		var said := "%s: %s at (%.1f, %.1f)" % [id, type, pos.x, pos.y]
		var front := SettlementPlanner.in_world(p2, Vector2(0, 1))
		if p2.has("dir"):
			var hl0 := half_of(type, 0)
			h = Vector2(absf(front.y) * hl0.x + absf(front.x) * hl0.y, absf(front.x) * hl0.x + absf(front.y) * hl0.y)
			rc = Rect2(pos - h, h * 2.0)
		if of == "":
			out.append("prop %s belongs to nothing" % said)
			continue
		if of == "square" and rec.has("space"):
			pass                                  # MarketPlace.faults measures these
		elif of == "square":
			if not sq.grow(3.5).has_point(pos):
				out.append("prop %s is the square's but stands off it" % said)
			if FACES_IN.has(type) and pos.distance_to(c) > 2.0:
				# to the middle, or across the market to the row opposite
				var v := c - pos
				var heart: Vector2 = (rec["centre_pieces"] as Array)[0]["pos"] if not (rec["centre_pieces"] as Array).is_empty() else c
				if front.dot(v) < 0.5 and (heart.distance_to(pos) > 7.0 or front.dot(heart - pos) < 0.5):      # nor on the well it stands by
					out.append("square %s turns its back on the market" % said)
		elif of == "street":
			var best := INF
			for st2: Dictionary in streets:
				best = minf(best, SettlementPlanner.poly_dist(pos, st2["points"]) - float(st2["half_width"]))
			if best > 2.5:
				out.append("prop %s lights no street (%.1f m off)" % [said, best])
		elif of == "field":
			if not (rec.get("fields", []) as Array).any(func(f: Rect2) -> bool: return f.grow(1.5).has_point(pos)) and type != "stooks" and type != "strips":
				out.append("prop %s is a field's but in none" % said)
		elif by.has(of):
			var b2: Dictionary = by[of]
			# in the house's own frame: how far off which wall
			var bh := SettlementPlanner.own_half(b2)
			var bf := SettlementPlanner.in_world(b2, Vector2(0, 1))
			var bx := SettlementPlanner.in_world(b2, Vector2(1, 0))
			var d2 := pos - (b2["pos"] as Vector2)
			var v2 := Vector2(d2.dot(bx), d2.dot(bf))
			var pl := half_of(type, 0)
			var pe := pl if absf(front.dot(bf)) > 0.7 else Vector2(pl.y, pl.x)
			var gx := absf(v2.x) - bh.x - pe.x
			var gy := absf(v2.y) - bh.y - pe.y
			var gap := maxf(gx, gy)
			if (rec.get("town_gardens", []) as Array).any(func(gd: Dictionary) -> bool: return String(gd["of"]) == of and Geometry2D.is_point_in_polygon(pos, gd["poly"])):
				pass                                  # in its own garden, however long that is: behind the fence, at whatever wall of the house it lies
			elif gap > (3.4 if ["hitching_rail", "water_trough"].has(type) else 2.0):       # a rail stands a horse's length before the inn
				out.append("prop %s stands loose, %.1f m from %s" % [said, gap, of])
			else:
				var n := bx * signf(v2.x) if gx > gy else bf * signf(v2.y)
				if front.dot(n) < 0.9 and not (SettlementPlanner.rules()["tiers"]["common"]["any_way_round"] as Array).has(type):
					out.append("prop %s has its front to the wall of %s" % [said, of])
		elif of != "compound" and of != "road":
			out.append("prop %s names an owner that is not there (%s)" % [said, of])
		# none in the way: a street's walking line, or a door
		if of != "square" and of != "field":
			for st3: Dictionary in streets:
				var pts: PackedVector2Array = st3["points"]
				for i in range(1, pts.size()):
					if SettlementCity.rect_seg_dist(rc, pts[i - 1], pts[i]) < float(st3["half_width"]) - 0.25:
						out.append("street %s stands in a street" % said)
						break
		for b3: Dictionary in rec["buildings"]:
			var door: Vector2 = b3["door"]
			if door.distance_to(pos) < 8.0 and SettlementCity.rect_seg_dist(rc, door, door + (b3["front"] as Vector2) * 1.2) < 0.35:
				out.append("door %s blocks the door of %s" % [said, b3["id"]])
	# ---- the square's middle
	var mid: Array = (rec["centre_pieces"] as Array).filter(func(q: Dictionary) -> bool: return not FACES_IN.has(String(q["type"])) and sq.grow(-0.5).has_point(q["pos"]))
	if rec.has("quarters"):
		out.append_array(Quarter.faults(rec, design).map(func(f1: String) -> String: return "%s %s" % [id, f1]))
	if rec.has("space"):
		out.append_array(MarketPlace.faults(rec, design).map(func(f0: String) -> String: return "%s %s" % [id, f0]))
	elif mid.is_empty():
		out.append("square %s: nothing in its middle" % id)
	for q2: Dictionary in ([] if rec.has("space") else rec["centre_pieces"]):                  # and every way through it is free: a horse was stopped by a well
		var hq := SettlementCity._square_half(String(q2["type"]), int(q2["rot"]))
		for st4: Dictionary in streets:
			if int(st4.get("level", 1)) == 0 and _rect_poly(Rect2((q2["pos"] as Vector2) - hq, hq * 2.0), st4["points"]) < float(st4["half_width"]):
				out.append("square %s: the %s at (%.1f, %.1f) stands in the way" % [id, q2["type"], (q2["pos"] as Vector2).x, (q2["pos"] as Vector2).y])
				break
	# ---- doors
	for b4: Dictionary in rec["buildings"]:
		var fr := SettlementPlanner.in_world(b4, Vector2(0, 1))
		if fr.dot(b4["front"]) < 0.96 or fr.dot((b4["edge"] as Vector2) - (b4["door"] as Vector2)) < 0.0:
			out.append("house %s: the door of %s (%s) does not look at its street" % [id, b4["id"], b4["type"]])
	out.append_array(wall_faults(design, rec))
	out.append_array(gate_ways(design, rec))
	return out


const GATE_WAY_M := 40.0
const GATE_STEP_M := 0.15


## The way in: along the road through each gate, the first forty metres inside are a way all along (a road's bed or a paved street),
## and as it is drawn (its height averaged over the three metres round, as the mesher grades a way) no step is above 0.15 m.
static func gate_ways(design: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	var c: Vector2 = rec["pos"]
	for w: Dictionary in rec.get("walls", []):
		if not bool(w["gate"]) or String(w["side"]) != "gate":
			continue
		var way := PackedVector2Array()
		for rd: Dictionary in design.plan.get("roads", []):
			if SettlementPlanner.poly_dist(w["pos"], rd["points"]) < 2.0:
				way = rd["points"]
		if way.is_empty():
			for st: Dictionary in rec["streets"]:
				if SettlementPlanner.poly_dist(w["pos"], st["points"]) < 2.0:
					way = st["points"]
		if way.is_empty():
			out.append("way %s: no road or street through the gate at (%.0f, %.0f)" % [rec["hamlet_id"], (w["pos"] as Vector2).x, (w["pos"] as Vector2).y])
			continue
		var k0 := SettlementCity.Build._along(way, w["pos"])
		var bed := design.graded_way(w["pos"])
		if is_finite(bed) and absf(float(w["y"]) - bed) > GATE_STEP_M - 0.07:              # its floor is a voxel (0.06 m) proud
			out.append("way %s: the gate's floor lies %.2f m off its road at (%.0f, %.0f)" % [rec["hamlet_id"], float(w["y"]) - bed, (w["pos"] as Vector2).x, (w["pos"] as Vector2).y])
		var inn := 1.0 if (SettlementPlanner.poly_at(way, k0 + 6.0)[0] as Vector2).distance_to(c) < (w["pos"] as Vector2).distance_to(c) else -1.0
		var hs := PackedFloat64Array()
		var L := SettlementPlanner.poly_len(way)
		var k := 0.0
		while k <= GATE_WAY_M:
			var at := k0 + inn * k
			if at < 0.0 or at > L:
				break
			var p: Vector2 = SettlementPlanner.poly_at(way, at)[0]
			var here := design.way_at(p.x, p.y)
			if not bool(here[0]):
				var sq: Rect2 = rec.get("square", Rect2())
				if sq.grow(4.0).has_point(p):
					break                                  # the way in ends at the market
				out.append("way %s: no paving %.0f m inside the gate at (%.0f, %.0f)" % [rec["hamlet_id"], k, (w["pos"] as Vector2).x, (w["pos"] as Vector2).y])
				break
			hs.append(float(here[1]))
			k += 0.25
		var was := INF
		for i in hs.size():
			var sum := 0.0
			var n := 0
			for j in range(maxi(i - 6, 0), mini(i + 6, hs.size() - 1) + 1):
				sum += hs[j]
				n += 1
			var g := sum / float(n)
			if was != INF and absf(g - was) > GATE_STEP_M:
				out.append("way %s: a step of %.2f m, %.0f m inside the gate at (%.0f, %.0f)" % [rec["hamlet_id"], absf(g - was), float(i) * 0.25, (w["pos"] as Vector2).x, (w["pos"] as Vector2).y])
				break
			was = g
	return out


## The two ends of a piece of wall.
static func ends(w: Dictionary) -> Array:
	var d: Vector2 = w["dir"]
	var half := 3.7 if bool(w["gate"]) else 4.0 * float(w["sx"])
	var t := Vector2(-d.y, d.x) * half
	return [(w["pos"] as Vector2) - t, (w["pos"] as Vector2) + t]


## Water within a stride or two of a wall's end (a river or a lake): the bank closes the ring there.
static func _by_water(design: RegionDesign, p: Vector2) -> bool:
	for d in SettlementPlanner.dodecagon():
		if SettlementCity._wet(design, p + d * 2.0, 2.5):
			return true
	return false


static func wall_faults(design: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	var id := String(rec["hamlet_id"])
	var ring: Array = (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return ["run", "gate"].has(String(w["side"])))
	if ring.is_empty():
		return out
	for i in ring.size():
		var w: Dictionary = ring[i]
		var mine := ends(w)
		for e: Vector2 in mine:
			var near := INF
			var nb: Dictionary = {}
			var other: Vector2 = mine[0] if e != mine[0] else mine[1]
			for j in ring.size():
				if j == i or design.country_rev >= RegionSwitch.TOWNED and Array(ends(ring[j])).any(func(e3: Vector2) -> bool: return e3.distance_to(other) < 0.35 and e3.distance_to(e) > 0.35):
					continue                           # (the piece at its other end does not close this one)
				for e2: Vector2 in ends(ring[j]):
					if e.distance_to(e2) < near:
						near = e.distance_to(e2)
						nb = ring[j]
			if near > 0.35:
				var way_out := false                       # the wall stops for a road that passes there
				for rd0: Dictionary in design.plan.get("roads", []):
					way_out = way_out or SettlementPlanner.poly_dist(e + (e - (w["pos"] as Vector2)).normalized() * 4.0, rd0["points"]) < float(rd0["half_width"]) + 4.5
				if way_out and near < 9.0:
					continue
				if not _by_water(design, e):
					out.append("wall %s: a gap of %.1f m at (%.0f, %.0f)" % [id, near, e.x, e.y])
			elif absf(float(nb["y"]) - float(w["y"])) > 0.8:
				out.append("wall %s: a step of %.2f m at (%.0f, %.0f)" % [id, absf(float(nb["y"]) - float(w["y"])), e.x, e.y])
			elif bool(w["gate"]) and (nb["dir"] as Vector2).dot(w["dir"]) < _cos(GATE_DEG):
				out.append("gate %s: at (%.0f, %.0f) not in line with its wall (%.0f degrees)" % [id, e.x, e.y, rad_to_deg(acos(clampf((nb["dir"] as Vector2).dot(w["dir"]), -1.0, 1.0)))])
		for k in range(i + 1, ring.size()):
			if (ring[k]["pos"] as Vector2).distance_to(w["pos"]) < 4.0 * (float(w["sx"]) + float(ring[k]["sx"])) * 0.7:
				out.append("wall %s: two pieces overlap at (%.0f, %.0f)" % [id, (w["pos"] as Vector2).x, (w["pos"] as Vector2).y])
		if bool(w["gate"]):
			var best := INF
			var way := PackedVector2Array()
			for st: Dictionary in rec["streets"] + design.plan.get("roads", []):
				var d := SettlementPlanner.poly_dist(w["pos"], st["points"])
				if d < best - 0.2 or (d < best + 0.2 and SettlementPlanner.poly_len(st["points"]) > SettlementPlanner.poly_len(way)):
					best = minf(best, d)
					way = st["points"]
			if best > 1.0:
				out.append("gate %s: no road through its middle (%.1f m off)" % [id, best])
			else:
				var rd := SettlementCity.way_dir(way, w["pos"])
				var met := SettlementCity.meeting(design.plan.get("roads", []).map(func(r1: Dictionary) -> PackedVector2Array: return r1["points"]), w["pos"], rec["pos"])
				if not met.is_empty():                       # roads that meet at the gate: square to the way through
					rd = met[1]
				if absf(rd.dot(w["dir"])) < _cos(GATE_DEG + 4.0):
					out.append("gate %s: %.0f degrees off its road" % [id, rad_to_deg(acos(clampf(absf(rd.dot(w["dir"])), 0.0, 1.0)))])
	# A road that comes to the wall finds a gate, or the wall stops for it: no run stands across its way.
	var ways: Array = design.plan.get("roads", []).map(func(r0: Dictionary) -> PackedVector2Array: return r0["points"])
	for st0: Dictionary in rec["streets"]:
		if int(st0.get("level", 1)) == 0:
			ways.append(st0["points"])
	for w3: Dictionary in ring:
		if bool(w3["gate"]):
			continue
		var we := ends(w3)
		for way2: PackedVector2Array in ways:
			for k2 in range(1, way2.size()):
				if Geometry2D.segment_intersects_segment(way2[k2 - 1], way2[k2], we[0], we[1]) != null:
					out.append("wall %s: a road runs into it at (%.0f, %.0f)" % [id, (w3["pos"] as Vector2).x, (w3["pos"] as Vector2).y])
					break
	return out
