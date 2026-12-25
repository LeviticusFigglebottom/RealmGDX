class_name VillageShape
extends RefCounted
## The shapes a village may have (settlement_rules.json "village_shapes"): round a long green, along one street, in a ring that
## looks inward, in terraces on a slope, on the bank of a river or a sea, under a hill with its keep; and two that mix. Which of
## them a place can have, its ground says (`lie`); which it has, its people's taste (town_cultures "shapes") and the seed.
## SettlementCity lays it out as it does every place: this class only says what is different.

enum { K_SHAPE = 81 }
const BANK_FAR := 999.0
## What a country with grounded places has over the rules of the older ones (RegionSwitch.GROUNDED), under the active theme.
const OVER_REL := "lands/village_shapes.json"


static func over() -> Dictionary:
	var v: Variant = ThemeData.load_json(OVER_REL)
	return v if v is Dictionary else {}


## Are these the rules of a country whose villages have shapes? One begun before is laid out to the last house as it was.
static func on(r: Dictionary) -> bool:
	return r.has("village_shapes")


## What the ground round `c` offers: {water (metres to open water, 999 when far), water_at, slope (rise over run), up (the way it
## rises), knoll (how far the highest ground near it stands over it), knoll_at}.
static func lie(design: RegionDesign, c: Vector2) -> Dictionary:
	var gx := design.sample_height(c.x + 45.0, c.y) - design.sample_height(c.x - 45.0, c.y)
	var gz := design.sample_height(c.x, c.y + 45.0) - design.sample_height(c.x, c.y - 45.0)
	var grad := Vector2(gx, gz) / 90.0
	var out := {"water": BANK_FAR, "water_at": c, "slope": grad.length(), "up": grad.normalized() if grad.length() > 0.001 else Vector2(0, -1),
		"knoll": 0.0, "knoll_at": c}
	var h0 := design.sample_height(c.x, c.y)
	for d: Vector2 in SettlementCity.round24():
		for r: float in [20.0, 28.0, 36.0, 44.0, 52.0, 60.0, 68.0, 76.0, 84.0]:
			var p := c + d * r
			var w := water_m(design, p)
			if w < 6.0 and r < float(out["water"]):
				out["water"] = r
				out["water_at"] = p
			if r >= 36.0 and r <= 68.0 and w > 20.0:
				var up := design.sample_height(p.x, p.y) - h0
				if up > float(out["knoll"]) + 0.25:
					out["knoll"] = up
					out["knoll_at"] = p
	return out


## Metres from `p` to the nearest water's edge: the river's, a lake's or a great water's.
static func water_m(design: RegionDesign, p: Vector2) -> float:
	var e := design._query_river_info(p.x, p.y).x
	if design.has_method(&"great_edge"):
		e = minf(e, float(design.call(&"great_edge", p.x, p.y)))
	return e


## May a place with this lie have the shape?
static func can(rule: Dictionary, li: Dictionary) -> bool:
	for k: String in (rule.get("when", {}) as Dictionary):
		var span: Array = rule["when"][k]
		if float(li[k]) < float(span[0]) or float(li[k]) > float(span[1]):
			return false
	return true


## The shape of a village: the one asked for (a home chosen at New Journey, a tool) if the ground allows it, else one drawn, none of those `used` while
## another would do.
static func pick(r: Dictionary, cr: Dictionary, li: Dictionary, asked: String, s: int, ent: int, used := {}) -> String:
	var all: Dictionary = r.get("village_shapes", {}).get("shapes", {})
	if all.has(asked) and can(all[asked], li):
		return asked
	var ids: Array = []
	var weights: Array = []
	var taste: Dictionary = cr.get("shapes", {})
	var fresh := all.keys().any(func(k: String) -> bool: return not used.has(k) and float(taste.get(k, (all[k] as Dictionary).get("weight", 1.0))) > 0.0 and can(all[k], li))
	for id: String in all:
		if fresh and used.has(id):
			continue
		var w := float(taste.get(id, (all[id] as Dictionary).get("weight", 1.0)))
		if w > 0.0 and can(all[id], li):
			ids.append(id)
			weights.append(w)
	if ids.is_empty():
		return ""
	return String(ids[clampi(RealmRng.pick_weighted_index(weights, s, ent, K_SHAPE, 0), 0, ids.size() - 1)])


## A ring's radius for so many houses facing inward, two in three of them on it.
static func ring_r(target: int) -> float:
	return clampf(float(target) * 0.7 * 10.5 / TAU, 21.0, 42.0)


## The streets a shape has of its own.
static func lanes(kind: String, g: SettlementCity.Ground, style: Dictionary, tr: Dictionary, li: Dictionary, s := 0, ent := 0) -> Array:
	var hws: Array = tr.get("street_half_m", [1.6, 1.4, 1.2])
	var out: Array = []
	match kind:
		"round":
			var rr := float(style.get("round_m", 26.0))
			var pts := PackedVector2Array()
			for i in 24:
				pts.append(g.c + g.dirs[i] * rr)
				pts.append(g.c + (g.dirs[i] + g.dirs[(i + 1) % 24]).normalized() * rr)
			pts.append(pts[0])
			var ring := SettlementCity._lane(pts, float(hws[0]), 1)
			ring["ring_arc"] = true
			ring["round"] = "round"
			out.append(ring)
			var k_n := int(style.get("spokes", 0))
			var road: Vector2 = style.get("first", Vector2(0, 1))
			for k2 in range(1, k_n + 1):
				var way0 := road.rotated(TAU * (float(k2) + (RealmRng.draw_f01(s, ent, K_SHAPE, k2) - 0.5) * 0.35) / float(k_n + 1))
				var spoke := PackedVector2Array()
				var far := rr
				while far < 140.0 and g.inside(g.c + way0 * far, 1.0):
					spoke.append(g.c + way0 * far)
					far += 3.0
				if far - rr > 14.0:
					out.append(SettlementCity._lane(spoke, float(hws[1]), 1))
		"terraces":
			var up: Vector2 = li["up"]
			var step := float(style.get("terrace_m", 19.0))
			var f := func(p: Vector2) -> float: return g.cx.design.sample_height(p.x, p.y)
			for k: int in [1, -1, 2, -2, 3, -3]:
				var at := g.c + up * step * float(k)
				if not g.inside(at, 6.0):
					continue
				var way := trace(f, at, g, 95.0, 0.36)
				if SettlementPlanner.poly_len(way) > 24.0:
					var ln := SettlementCity._lane(way, float(hws[0]), 1)
					ln["round"] = "terrace"
					out.append(ln)
			# the climb that joins them, straight up the slope
			var climb := PackedVector2Array()
			for q in range(-20, 21):
				var pc := g.c + up * float(q) * 4.0
				if g.inside(pc, 3.0):
					climb.append(pc)
			if climb.size() > 4:
				out.append(SettlementCity._lane(climb, float(hws[1]), 1))
		"bank":
			var off := float(style.get("bank_m", 12.5))
			var fw := func(p: Vector2) -> float: return water_m(g.cx.design, p)
			var near: Vector2 = li["water_at"]
			var back := (g.c - near).normalized()
			var p0 := near
			for _i in 60:
				if water_m(g.cx.design, p0) >= off:
					break
				p0 += back * 0.5
			var way2 := trace(fw, p0, g, 80.0, 0.54)
			if SettlementPlanner.poly_len(way2) > 24.0:
				var front := SettlementCity._lane(way2, float(style.get("front_half_m", 2.2)), 0)
				front["round"] = "bank"
				front["main"] = true
				out.append(front)
				out.append(SettlementCity._lane(PackedVector2Array([g.c, SettlementCity._near_pt(g.c, p0 - back.orthogonal(), p0 + back.orthogonal())]), float(hws[0]), 1))
			# ... and a second street behind the green, along the same water: the upper row, for those who find no place on the front.
			if bool(style.get("upper", false)):
				var p1 := g.c + back * float(style.get("upper_m", 17.0))
				var way3 := trace(fw, p1, g, 70.0, 0.54)
				if SettlementPlanner.poly_len(way3) > 24.0:
					out.append(SettlementCity._lane(way3, float(hws[0]), 1))
	return out


## The line through `from` along which `f` keeps its value, both ways as far as `reach` and the place's own ground go.
static func trace(f: Callable, from: Vector2, g: SettlementCity.Ground, reach: float, least_dot: float) -> PackedVector2Array:
	const STEP := 4.0
	var v0 := float(f.call(from))
	var halves: Array = []
	for way: float in [1.0, -1.0]:
		var pts := PackedVector2Array()
		var p := from
		var last := Vector2.ZERO
		var gone := 0.0
		while gone < reach:
			var gr := Vector2(float(f.call(p + Vector2(3, 0))) - float(f.call(p - Vector2(3, 0))), float(f.call(p + Vector2(0, 3))) - float(f.call(p - Vector2(0, 3)))) / 6.0
			if gr.length() < 0.004:
				break
			var t := gr.normalized().orthogonal() * way
			if last != Vector2.ZERO:
				if t.dot(last) < least_dot:
					break
				t = (t + last * 1.5).normalized()             # a street, not every wrinkle of the ground
			var q := p + t * STEP
			q -= gr.normalized() * clampf((float(f.call(q)) - v0) / gr.length(), -1.5, 1.5)
			if not g.inside(q, 1.0):
				break
			pts.append(q)
			last = (q - p).normalized()
			gone += p.distance_to(q)
			p = q
		halves.append(pts)
	var out := PackedVector2Array()
	var b: PackedVector2Array = halves[1]
	b.reverse()
	out.append_array(b)
	out.append(from)
	out.append_array(halves[0])
	return out


## Ground for a compound that stands above the place: the highest clear ground near `aim`.
static func high_ground(g: SettlementCity.Ground, rule: Dictionary, aim: Vector2, sq_rect: Rect2) -> Dictionary:
	var h: Array = rule["half"]
	var best := -INF
	var out := {}
	for dx in range(-9, 10):
		for dz in range(-9, 10):
			var p := (aim + Vector2(float(dx), float(dz)) * 3.0).snapped(Vector2(0.5, 0.5))
			var worth := g.cx.design.sample_height(p.x, p.y) * 4.0 - p.distance_to(aim) * 0.35
			if worth <= best:
				continue
			var rot := SitePlan.quarter(g.c - p)
			var wh := Vector2(float(h[0]), float(h[1])) if (rot & 1) == 0 else Vector2(float(h[1]), float(h[0]))
			var rc := Rect2(p - wh, wh * 2.0)
			if not g.inside_rect(rc, 1.0) or not g.is_free(rc.grow(3.2)) or rc.grow(3.2).intersects(sq_rect.grow(3.5)) or g.street_hit(rc, 3.2):
				continue
			if not g.cx.dry(rc) or g.cx.level(rc.grow(1.0), float(rule.get("relief_m", 4.0))) == null:
				continue
			best = worth
			out = {"rect": rc, "rot": rot, "pos": p}
	return out


const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
