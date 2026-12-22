class_name SettlementTown
extends RefCounted
## Settlements above the hamlet: villages of the Chronicle's plan, towns, cities and capitals (SETTLEMENTS.md 20).
##
## SettlementPlanner.plan_one asks this file four things, in order, when `tier_of` names a tier that has rules in
## `data/world/settlement_rules.json` "tiers" (a hamlet has none and keeps its own path, unchanged):
##   1. `layout_of`   the layout (organic, grid, radial, linear) from the Chronicle plan's own `layout` when it has one,
##                    else the kind's layout weights (data/structures/settlements.json) times the culture's;
##   2. `network`     the lanes of that layout added to the planner's streets (the real roads stay the main streets);
##   3. `districts`   anchors of the plan's districts (settlements.json "districts" place rules: high ground, upwind,
##                    the waterfront, the main gate, the head of the axis ...); every plot takes its nearest anchor;
##   4. `walls`       a ring from the plan's `walls` (palisade or curtain wall, with towers and a gatehouse where a
##                    street goes out), on the plots' own bounds, in quarter turns (the craft's rule).
## Pure: reads the design, the data and the content seed (the world seed only as the planner hands it, the same
## draw the hamlets use); only + - * / sqrt floor, so Linux and Windows agree.

const RegionPlan := preload("res://world/region/region_plan.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const KINDS_REL := "structures/settlements.json"

## Streams of the RealmRng draws (after SettlementPlanner's own).
enum { S_LAYOUT = 41, S_NET, S_DISTRICT, S_WALL }

const TIER_BY_INDEX := ["hamlet", "village", "town", "city", "metropolis"]
const KIND_BY_TIER := {"hamlet": "hamlet", "village": "village", "town": "market_town", "city": "city",
	"metropolis": "city", "capital": "capital", "farmstead": "hamlet"}

static var _kinds_cache: Dictionary = {}
static var _mutex := Mutex.new()


static func kinds() -> Dictionary:
	_mutex.lock()
	var hit: Variant = _kinds_cache.get("all")
	_mutex.unlock()
	if hit is Dictionary:
		return hit
	var d: Variant = DataRoot.load_json(KINDS_REL)
	var out: Dictionary = d if d is Dictionary else {}
	_mutex.lock()
	_kinds_cache["all"] = out
	_mutex.unlock()
	return out


## The tier's name: the Chronicle plan's own, else the region plan's tier index.
static func tier_of(hm: Dictionary, plan: Dictionary) -> String:
	if not plan.is_empty() and String(plan.get("tier_name", "")) != "":
		return String(plan["tier_name"])
	return String(TIER_BY_INDEX[clampi(int(hm.get("tier", 0)), 0, TIER_BY_INDEX.size() - 1)])


## The rules of a tier ({} for a hamlet or any tier without "tiers" rules: the hamlet path). The classic path
## (no Chronicle plan) takes the layer only from `classic_from` up, so the hamlets and villages of a classic world
## stand as they did.
static func tier_rules(r: Dictionary, tier: String, plan: Dictionary) -> Dictionary:
	var tiers: Dictionary = r.get("tiers", {})
	var own: Variant = tiers.get(tier, {})
	if not (own is Dictionary) or (own as Dictionary).is_empty() or tier == "common":
		return {}
	if plan.is_empty():
		var order: Array = tiers.get("order", TIER_BY_INDEX)
		if order.find(tier) < order.find(String(tiers.get("classic_from", "town"))):
			return {}
	var tr: Dictionary = (tiers.get("common", {}) as Dictionary).duplicate()
	tr.merge(own, true)
	return tr


static func _pick(weights: Dictionary, u: float) -> String:
	var keys: Array = weights.keys()
	keys.sort()
	var total := 0.0
	for k: String in keys:
		total += maxf(float(weights[k]), 0.0)
	if total <= 0.0:
		return ""
	var at := u * total
	for k2: String in keys:
		at -= maxf(float(weights[k2]), 0.0)
		if at < 0.0:
			return k2
	return String(keys[keys.size() - 1])


## The layout id of settlements.json (organic, grid, radial, linear, scattered ...) and the street network it
## builds (rules tiers.net_of: organic, grid, radial, linear). Returns {layout, net}.
static func layout_of(r: Dictionary, plan: Dictionary, culture_layout: Dictionary, tier: String, s: int, ent: int) -> Dictionary:
	var kd := kinds()
	var aliases: Dictionary = kd.get("layout_aliases", {})
	var lay := String(plan.get("layout", "")) if not plan.is_empty() else ""
	if lay == "":
		var kind := String(plan.get("kind_id", "")) if not plan.is_empty() else ""
		if kind == "" or not (kd.get("kinds", {}) as Dictionary).has(kind):
			kind = String(KIND_BY_TIER.get(tier, "village"))
		var kw: Dictionary = ((kd.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("layout", {})
		var w := {}
		for k: Variant in kw:
			w[String(k)] = float(kw[k]) * float(culture_layout.get(String(k), 0.0))
		var any := false
		for k3: Variant in w:
			any = any or float(w[k3]) > 0.0
		if not any:
			w = kw.duplicate()                                 # the culture builds none of the kind's: the kind decides
		lay = _pick(w, RealmRng.draw_f01(s, ent, S_LAYOUT, 1))
	if aliases.has(lay):
		lay = String((aliases[lay] as Array)[0])
	var net_of: Dictionary = (r.get("tiers", {}) as Dictionary).get("net_of", {})
	return {"layout": lay, "net": String(net_of.get(lay, "organic"))}


# ------------------------------------------------------------------ the street network

static func _dry_runs(design: RegionDesign, a: Vector2, b: Vector2, min_m: float, step := 4.0) -> Array:
	# The dry pieces of a straight lane a-b (rivers and water cut it), each at least min_m long.
	var out: Array = []
	var L := a.distance_to(b)
	if L < 1.0:
		return out
	var n := maxi(1, int(ceil(L / step)))
	var run_from := -1
	for i in n + 1:
		var p := a.lerp(b, float(i) / float(n))
		var wet := design._query_river_info(p.x, p.y).x < 8.0 or design.water_at(p.x, p.y) > RegionDesign.NO_WATER
		if not wet and run_from < 0:
			run_from = i
		if (wet or i == n) and run_from >= 0:
			var j := i - 1 if wet else i
			var pa := a.lerp(b, float(run_from) / float(n))
			var pb := a.lerp(b, float(j) / float(n))
			if pa.distance_to(pb) >= min_m:
				out.append(PackedVector2Array([pa, pb]))
			run_from = -1
	return out


static func _lane(pts: PackedVector2Array, hw: float, from_m := 0.0) -> Dictionary:
	return {"points": pts, "half_width": hw, "real": false, "ring": false, "lane": true, "from_m": from_m}


## True when `p` lies within `d` of any street of `streets`.
static func _near_street(p: Vector2, streets: Array, d: float, skip: Dictionary = {}) -> bool:
	for st: Dictionary in streets:
		if st == skip:
			continue
		if SettlementPlanner.poly_dist(p, st["points"]) < d + float(st["half_width"]):
			return true
	return false


## The lanes of a layout, added to `streets` (the planner's: the real roads cut at the reach, and the pattern's own).
## `reach`: how far the town reaches from its centre (m); `tr`: the tier's rules; `first`: the first road's way out.
static func network(design: RegionDesign, c: Vector2, streets: Array, net: String, tr: Dictionary, reach: float,
		first: Vector2, s: int, ent: int, frontage_m := 0.0) -> Array:
	var out := streets.duplicate()
	var hw := float(tr.get("lane_half_m", 1.75))
	var block := float(tr.get("block_m", 30.0))
	var sq := float(tr.get("square_m", 12.0))
	# The square's rim: a lane round it whose plots face in (a market is lined with houses, a town's densest frontage).
	var rim := PackedVector2Array()
	var dd := SettlementPlanner.dodecagon()
	for k0 in 13:
		rim.append(c + dd[k0 % 12] * (sq + hw))
	var rim_lane := _lane(rim, hw)
	rim_lane["ring_arc"] = true
	rim_lane["faces_in"] = true
	out.append(rim_lane)
	match net:
		"grid":
			# The axes snap to the world's (the craft turns in quarter turns): blocks of block_m on two main axes,
			# clipped to a square of the reach; a lane that would lie along a real road is left to the road.
			var u := Vector2(1, 0) if absf(first.x) >= absf(first.y) else Vector2(0, 1)
			var v := Vector2(-u.y, u.x)
			var half := reach * float(tr.get("grid_frac", 0.85))
			var n := int(floor(half / block))
			for axis: Vector2 in [u, v]:
				var across := Vector2(-axis.y, axis.x)
				for k in range(-n, n + 1):
					var off := float(k) * block
					var a := c + across * off - axis * half
					var b := c + across * off + axis * half
					if _near_street(c + across * off, out.filter(func(x: Dictionary) -> bool: return bool(x["real"])), block * 0.3) \
							and absf(off) < block * 0.5:
						continue
					for run: PackedVector2Array in _dry_runs(design, a, b, block * 0.6):
						for half_run: PackedVector2Array in _outward(run, c, sq, block * 0.4):
							out.append(_lane(half_run, hw))
		"radial":
			_radial(design, c, out, tr, reach, first, sq, hw, block, s, ent, 0.0, 0.0)
		"linear":
			# One spine (the main road through), back lanes behind each row of plots on both sides of it.
			var spine := first
			var back := float(tr.get("back_lane_m", 26.0))
			var nrm := Vector2(-spine.y, spine.x)
			for side: float in [1.0, -1.0]:
				var a3 := c + nrm * back * side - spine * reach * 0.8
				var b3 := c + nrm * back * side + spine * reach * 0.8
				for run4: PackedVector2Array in _dry_runs(design, a3, b3, block):
					for half4: PackedVector2Array in _outward(run4, c, 0.0, block * 0.4):
						out.append(_lane(half4, hw))
				# a cross lane from the spine to each back lane, every block_m * 2
				var k3 := -reach * 0.6
				while k3 <= reach * 0.6:
					if absf(k3) > sq + hw:
						for run5: PackedVector2Array in _dry_runs(design, c + spine * k3 + nrm * side * 3.0, c + spine * k3 + nrm * side * back, 8.0):
							out.append(_lane(run5, hw * 0.8))
					k3 += block * 2.0
		_:
			# organic: lanes branch off every street already there (the real roads first), at uneven steps, on
			# alternate sides, leaning forward or back, each with one bend.
			# Irregular spokes and broken rings (an old town's ways converge on its market), then generations of lanes
			# branching off them until the frontage holds the homes (frontage_m), at most tiers.organic_generations;
			# a ring branches outward only.
			_radial(design, c, out, tr, reach, first, sq, hw, block, s, ent, float(tr.get("organic_jitter", 0.3)), float(tr.get("organic_drop", 0.3)))
			var mains := out.duplicate()
			var inner_r := reach * float((tr.get("rings_frac", [0.5]) as Array)[0])
			var q := 0
			var have := 0.0
			for st0: Dictionary in out:
				if not bool(st0["real"]):
					have += SettlementPlanner.poly_len(st0["points"])
			for gen in int(tr.get("organic_generations", 3)):
				if gen > 0 and have >= frontage_m:
					break
				var born: Array = []
				for mi in mains.size():
					var st2: Dictionary = mains[mi]
					var pts2: PackedVector2Array = st2["points"]
					var L := SettlementPlanner.poly_len(pts2)
					var ring2 := bool(st2["ring"])
					var k4 := (0.0 if ring2 else sq if bool(st2["real"]) or not bool(st2.get("lane", false)) else 3.0) + block * (0.2 + 0.6 * RealmRng.draw_f01(s, ent, S_NET, 100 + mi + 1000 * gen))
					var side2 := 1.0 if RealmRng.draw_f01(s, ent, S_NET, 200 + mi + 1000 * gen) < 0.5 else -1.0
					while k4 < L - 4.0:
						q += 1
						var pa: Array = SettlementPlanner.poly_at(pts2, k4)
						var tg: Vector2 = pa[1]
						if (pa[0] as Vector2).distance_to(c) < inner_r:
							k4 += block * 0.25                   # the heart is left to its spokes and its houses
							continue
						var lean := RealmRng.draw_f01(s, ent, S_NET, 300 + q) * 1.2 - 0.6
						if ring2:
							side2 = 1.0 if Vector2(-tg.y, tg.x).dot((pa[0] as Vector2) - c) > 0.0 else -1.0
						var d2 := (Vector2(-tg.y, tg.x) * side2 + tg * lean).normalized()
						var len1 := reach * (0.35 + 0.3 * RealmRng.draw_f01(s, ent, S_NET, 400 + q)) * (1.0 if gen == 0 else 0.75)
						var bend := RealmRng.draw_f01(s, ent, S_NET, 500 + q) * 0.8 - 0.4
						var d3 := (d2 + Vector2(-d2.y, d2.x) * bend).normalized()
						var p0: Vector2 = (pa[0] as Vector2) + d2 * (float(st2["half_width"]) + 0.5)
						var p1 := p0 + d2 * len1 * 0.55
						var p2 := p1 + d3 * len1 * 0.45
						if p2.distance_to(c) > reach * 1.05:
							p2 = c + (p2 - c).normalized() * reach * 1.05
						var pieces := _dry_runs(design, p0, p1, len1 * 0.5)
						# a lane that would run into another street's frontage stops short of it
						if not pieces.is_empty() and (pieces[0] as PackedVector2Array)[0].distance_to(p0) < 0.5 \
								and not _near_street(p1, out, block * 0.35, st2):
							var pts3 := PackedVector2Array([p0, (pieces[0] as PackedVector2Array)[1]])
							if (pieces[0] as PackedVector2Array)[1].distance_to(p1) < 0.5 and not _near_street(p2, out, block * 0.35, st2):
								for run6: PackedVector2Array in _dry_runs(design, p1, p2, 2.0):
									if run6[0].distance_to(p1) < 0.5:
										pts3.append(run6[1])
									break
							var ln := _lane(pts3, hw)
							out.append(ln)
							born.append(ln)
							have += SettlementPlanner.poly_len(pts3)
						side2 = -side2
						k4 += block * (0.5 + 0.5 * RealmRng.draw_f01(s, ent, S_NET, 600 + q))
				mains = out.duplicate()                        # every street may branch again where it has room
	return out


## Spokes from the square (the real roads are some of them) and rings round it at tiers.rings_frac, appended to
## `out`. `jitter` bends each spoke and moves each ring corner in and out by that share; `drop` leaves out that
## share of the spokes and ring arcs (0, 0: the planned radial town).
static func _radial(design: RegionDesign, c: Vector2, out: Array, tr: Dictionary, reach: float, first: Vector2, sq: float,
		hw: float, block: float, s: int, ent: int, jitter: float, drop: float) -> void:
	var spokes := int(tr.get("spokes", 6))
	var dirs := SettlementPlanner.dodecagon()
	var start := 0
	var best := -2.0
	for i in dirs.size():
		if dirs[i].dot(first) > best:
			best = dirs[i].dot(first)
			start = i
	var stride := maxi(1, int(round(12.0 / float(spokes))))
	for i2 in range(0, 12, stride):
		var d: Vector2 = dirs[(start + i2) % 12]
		if i2 > 0 and RealmRng.draw_f01(s, ent, S_NET, 700 + i2) < drop:
			continue
		var covered := false
		for st: Dictionary in out:
			if bool(st["real"]) or not bool(st.get("lane", false)) and not bool(st["ring"]):
				var pts: PackedVector2Array = st["points"]
				if pts.size() >= 2 and (SettlementPlanner.poly_at(pts, 12.0)[0] - c).normalized().dot(d) > 0.9:
					covered = true
		if covered:
			continue
		var p0 := c + d * (sq + 2.0)
		var nd := Vector2(-d.y, d.x)
		var pm := c + d * reach * 0.55 + nd * reach * jitter * (RealmRng.draw_f01(s, ent, S_NET, 720 + i2) - 0.5)
		var pe := c + d * reach + nd * reach * jitter * (RealmRng.draw_f01(s, ent, S_NET, 740 + i2) - 0.5)
		var runs1 := _dry_runs(design, p0, pm, block * 0.6)
		if runs1.is_empty() or (runs1[0] as PackedVector2Array)[0].distance_to(p0) > 0.5:
			continue
		var spoke := PackedVector2Array([p0, (runs1[0] as PackedVector2Array)[1]])
		if spoke[1].distance_to(pm) < 0.5:
			for r2: PackedVector2Array in _dry_runs(design, pm, pe, 4.0):
				if r2[0].distance_to(pm) < 0.5:
					spoke.append(r2[1])
				break
		out.append(_lane(spoke, hw))
	var ri := 0
	for rf: Variant in tr.get("rings_frac", [0.5]):
		ri += 1
		var corners: Array[Vector2] = []
		for k in 12:
			var rr := reach * float(rf) * (1.0 + jitter * (RealmRng.draw_f01(s, ent, S_NET, 800 + k + 20 * ri) - 0.5))
			corners.append(c + dirs[k] * rr)
		# One lane for each unbroken stretch of the ring (a dropped arc or water breaks it), so its plots follow on.
		var cur := PackedVector2Array()
		var arcs: Array = []
		for k2 in 12:
			var dropped := RealmRng.draw_f01(s, ent, S_NET, 900 + k2 + 20 * ri) < drop
			var runs3 := [] if dropped else _dry_runs(design, corners[k2], corners[(k2 + 1) % 12], 4.0, 2.0)
			var whole := runs3.size() == 1 and (runs3[0] as PackedVector2Array)[0].distance_to(corners[k2]) < 0.5 \
					and (runs3[0] as PackedVector2Array)[1].distance_to(corners[(k2 + 1) % 12]) < 0.5
			for run3: PackedVector2Array in runs3:
				if cur.is_empty() or cur[cur.size() - 1].distance_to(run3[0]) > 0.5:
					if cur.size() >= 2:
						arcs.append(cur)
					cur = PackedVector2Array([run3[0]])
				cur.append(run3[1])
			if not whole and cur.size() >= 2:
				arcs.append(cur)
				cur = PackedVector2Array()
		if cur.size() >= 2:
			if not arcs.is_empty() and (arcs[0] as PackedVector2Array)[0].distance_to(cur[cur.size() - 1]) < 0.5:
				cur.append_array((arcs[0] as PackedVector2Array).slice(1))   # the ring closes over its start
				arcs[0] = cur
			else:
				arcs.append(cur)
		for arc: PackedVector2Array in arcs:
			if SettlementPlanner.poly_len(arc) >= 8.0:
				var lane := _lane(arc, hw)
				lane["ring_arc"] = true
				out.append(lane)


## A straight lane split where it passes nearest the centre, each piece running outward from there (the plots fill
## from the centre out, so a town is dense at its heart), the square left open; pieces shorter than `min_m` go.
static func _outward(run: PackedVector2Array, c: Vector2, sq: float, min_m: float) -> Array:
	var d := (run[1] - run[0]).normalized()
	var L := run[0].distance_to(run[1])
	var t := clampf((c - run[0]).dot(d), 0.0, L)
	var mid := run[0] + d * t
	var gap := 0.0
	if mid.distance_to(c) < sq:
		gap = sqrt(maxf(sq * sq - mid.distance_squared_to(c), 0.0))
	var out: Array = []
	if L - t - gap >= min_m:
		out.append(PackedVector2Array([mid + d * gap, run[1]]))
	if t - gap >= min_m:
		out.append(PackedVector2Array([mid - d * gap, run[0]]))
	return out


## Density by distance from the centre: [spacing factor, setback factor] (tiers.dense: near the square, at the edge).
static func density(tr: Dictionary, c: Vector2, p: Vector2, reach: float) -> Vector2:
	var dn: Array = tr.get("dense", [[0.75, 0.4], [1.15, 1.0]])
	var t := clampf(p.distance_to(c) / maxf(reach, 1.0), 0.0, 1.0)
	return Vector2(lerpf(float(dn[0][0]), float(dn[1][0]), t), lerpf(float(dn[0][1]), float(dn[1][1]), t))


# ------------------------------------------------------------------ districts

## The plan's districts (Chronicle `plan.districts`, else the kind's in settlements.json without the "?" ones) and
## where each stands: [{id, anchor: Vector2}]. Place rules (tiers.district_place, after settlements.json's words):
## centre, high (highest ground on a ring), low (lowest), water (nearest river point), gate (the first road out),
## trade_gate (the second), axis_head (the far end of the first road's line), behind (opposite the first road),
## edge (the ring opposite the market's busiest side).
static func districts(design: RegionDesign, c: Vector2, plan: Dictionary, tier: String, tr: Dictionary, reach: float,
		arms: Array, first: Vector2, s: int, ent: int) -> Array:
	var kd := kinds()
	var want: Array = []
	if not plan.is_empty() and plan.get("districts") is Array and not (plan["districts"] as Array).is_empty():
		for dv: Variant in plan["districts"]:
			want.append(String(dv).trim_suffix("?").split(" ")[0])
	else:
		var kind := String(plan.get("kind_id", "")) if not plan.is_empty() else String(KIND_BY_TIER.get(tier, "village"))
		for dv2: Variant in ((kd.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("districts", []):
			var ds := String(dv2)
			if not ds.ends_with("?"):
				want.append(ds.split(" ")[0])
	var place: Dictionary = tr.get("district_place", {})
	var dirs := SettlementPlanner.dodecagon()
	var out: Array = []
	var used_dirs := {}
	for id: String in want:
		var rule: Array = place.get(id, ["ring", 0.55])
		var how := String(rule[0])
		var fr := float(rule[1]) if rule.size() > 1 else 0.55
		var at := c
		match how:
			"centre":
				at = c
			"gate", "trade_gate", "axis_head", "behind":
				var d := first
				if how == "trade_gate" and arms.size() > 1:
					var pa: PackedVector2Array = arms[1]["points"]
					d = (SettlementPlanner.poly_at(pa, 12.0)[0] - c).normalized()
				elif how == "behind" or (how == "trade_gate"):
					d = -first
				at = c + d * reach * fr
			"water":
				var best := INF
				for k in 12:
					for f in [0.3, 0.55, 0.8]:
						var p := c + dirs[k] * reach * float(f)
						var e := float(RegionPlan.river_at(design.plan, p.x, p.y)["edge_m"])
						if e < best and e > 6.0:
							best = e
							at = p
			_:
				# high, low or ring: the best of the twelve directions not yet taken by another district
				var best_v := -INF
				var best_k := 0
				for k2 in 12:
					if used_dirs.has(k2):
						continue
					var p2 := c + dirs[k2] * reach * fr
					var h := design.sample_height(p2.x, p2.y)
					var v := h if how == "high" else (-h if how == "low" else RealmRng.draw_f01(s, ent, S_DISTRICT, k2 + 37 * out.size()))
					if design.water_at(p2.x, p2.y) > RegionDesign.NO_WATER:
						v -= 1000.0
					if v > best_v:
						best_v = v
						best_k = k2
				used_dirs[best_k] = true
				used_dirs[(best_k + 1) % 12] = true
				used_dirs[(best_k + 11) % 12] = true
				at = c + dirs[best_k] * reach * fr
		out.append({"id": id, "anchor": SettlementPlanner._snap(at)})
	return out


## The district a point belongs to: the nearest anchor, the market's pull stretched by tiers.market_pull.
static func district_at(ds: Array, p: Vector2, pull := 1.0) -> String:
	var best := INF
	var id := ""
	for d: Dictionary in ds:
		var dist := p.distance_to(d["anchor"]) / (pull if String(d["id"]) == "market" else 1.0)
		if dist < best:
			best = dist
			id = String(d["id"])
	return id


## The district a structure type belongs to (settlements.json districts[].types, the "a|b" choices and "?" marks
## read as plain ids), "" when none names it.
static func district_of_type(type: String, ds: Array) -> String:
	var kd := kinds()
	var dd: Dictionary = kd.get("districts", {})
	for d: Dictionary in ds:
		var id := String(d["id"])
		for tv: Variant in (dd.get(id, {}) as Dictionary).get("types", []):
			for alt: String in String(tv).trim_suffix("?").split("|"):
				if alt.split(" ")[0] == type:
					return id
	return ""


# ------------------------------------------------------------------ walls

## The wall ring of a plan's `walls` ({type: none / palisade / curtain_wall, rings, gates}) round `rects` (what is
## built in the core: the buildings and their yards, grown by tiers.walls.margin_m; not the fields, which lie outside
## as they would). Worldgen r8's outline, on the town layer: the ring follows the built outline in segment_m steps on a
## grid centred on the place (`c`): a cell is in when something built reaches it, notches and inlets up to
## tiers.walls.close_cells wide (2) are closed, holes
## filled, and only the body round the centre is kept (an outlying farm stays outside, a suburb). Every cell edge
## between in and out is one run (the craft still turns in quarter turns), facing out. The grid is shifted (under one
## segment on each axis) so that the roads leaving the place cross the middle of a run: that run is the gate (the
## gatehouse; a palisade's way stays open), and a run beside it that the same road also crosses stays open. A run on
## wet ground leaves a gap (the river closes the ring there), as does one on ground too rough (relief_m) or on a
## blocker; `blockers` are what a run may not stand on (houses, yards, a field's rick: not the field itself). Towers
## stand on the outline's outer corners, at least tiers.walls.tower_gap_m apart (stone only). Returns [{type,
## variant, pos, rot, y, gate: bool, side, run_half}], rot facing outward.
static func wall_ring(design: RegionDesign, cx: Object, walls: Dictionary, rects: Array, streets: Array, tr: Dictionary,
		blockers: Array = [], c := Vector2(INF, INF)) -> Array:
	var wtype := String(walls.get("type", "none"))
	var wr: Dictionary = (tr.get("walls", {}) as Dictionary).get(wtype, {})
	if wtype == "none" or wr.is_empty() or rects.is_empty():
		return []
	var seg := float(wr.get("segment_m", 8.0))
	var margin := float(wr.get("margin_m", 6.0))
	var built: Array[Rect2] = []
	for rc: Rect2 in rects:
		built.append(rc.grow(margin))
	if not c.is_finite():
		var bb0: Rect2 = built[0]
		for r0: Rect2 in built:
			bb0 = bb0.merge(r0)
		c = bb0.get_center()
	built.append(Rect2(c - Vector2(seg, seg), Vector2(seg, seg) * 2.0))        # the centre (its square) is always in
	var ways: Array = streets.filter(func(st: Dictionary) -> bool: return not bool(st.get("ring_arc", false)) and not bool(st.get("ring", false)))
	# First pass unshifted: where do the roads cross? Then shift the grid so the crossings fall mid-run.
	var shift := Vector2.ZERO
	var close := int(wr.get("close_cells", 2))
	var first := _ring_edges(design, built, c, shift, seg, ways, close)
	var sx: Array = []
	var sz: Array = []
	for e: Dictionary in first:
		if e["cross"] != null:
			var dlt: Vector2 = (e["cross"] as Vector2) - (e["mid"] as Vector2)
			if absf((e["n"] as Vector2).y) > 0.5:
				sx.append(dlt.x)
			else:
				sz.append(dlt.y)
	if not sx.is_empty() or not sz.is_empty():
		shift = Vector2(_median(sx), _median(sz)).snapped(Vector2(0.5, 0.5))
	var edges := _ring_edges(design, built, c, shift, seg, ways, close) if shift != Vector2.ZERO else first
	if edges.is_empty():
		return []
	# Crossed runs in touching groups: the one the road crosses most squarely (the longest span on the road) is the gate.
	var key := func(m: Vector2) -> String: return "%d,%d" % [roundi(m.x * 2.0), roundi(m.y * 2.0)]
	var role := {}
	for e: Dictionary in edges:
		if e["cross"] == null or role.has(key.call(e["mid"])):
			continue
		var group: Array = [e]
		var q: Array = [e]
		role[key.call(e["mid"])] = "open"
		while not q.is_empty():
			var a: Dictionary = q.pop_back()
			for e2: Dictionary in edges:
				if e2["cross"] == null or role.has(key.call(e2["mid"])):
					continue
				if (e2["mid"] as Vector2).distance_to(a["mid"]) <= seg + 0.01:      # shares a corner
					role[key.call(e2["mid"])] = "open"
					group.append(e2)
					q.append(e2)
		var best: Dictionary = group[0]
		for g: Dictionary in group:
			if float(g["span"]) > float(best["span"]):
				best = g
		role[key.call(best["mid"])] = "gate"
	var out: Array = []
	var relief := float(wr.get("relief_m", 3.0))
	for e: Dictionary in edges:
		var p := SettlementPlanner._snap(e["mid"])
		var nv: Vector2 = e["n"]
		var r_of := String(role.get(key.call(e["mid"]), "run"))
		if r_of == "open":
			continue
		var gate := r_of == "gate"
		var d := Vector2(-nv.y, nv.x)
		var thin := Rect2(p - (d * seg * 0.5 + nv * 1.5).abs(), (d * seg + nv * 3.0).abs())
		var cell := Rect2(p - Vector2(seg, seg) * 0.5, Vector2(seg, seg))
		var wet := false
		for wq: Vector2 in [p - d * seg * 0.5, p + d * seg * 0.5, p]:
			if design._query_river_info(wq.x, wq.y).x < 4.0 or design.water_at(wq.x, wq.y) > RegionDesign.NO_WATER:
				wet = true
		if wet or (not gate and blockers.any(func(br: Rect2) -> bool: return br.intersects(thin))):
			continue
		var y: Variant = cx.call(&"level", thin.grow(0.5), relief)
		if y == null:
			continue
		var t := String(wr.get("gate", "")) if gate else String(wr.get("segment", ""))
		if gate and t == "":
			continue                                           # a palisade without a gatehouse: the way stays open
		if gate:
			var gr := Rect2(p - Vector2(4.5, 4.5), Vector2(9, 9))   # a gate is deeper than the run: room for it, else a gap
			if blockers.any(func(br: Rect2) -> bool: return br.intersects(gr)):
				continue
		var variant := String(wr.get("segment_variant", "")) if not gate else String(wr.get("gate_variant", ""))
		var side := "n" if nv.y < -0.5 else "s" if nv.y > 0.5 else "w" if nv.x < -0.5 else "e"
		if gate and e["cross"] != null:
			# The gate stands where the road goes out, not at its run's middle: a rider met the wall beside it. A plain run
			# set a hand inside the line closes what the shift opens.
			var off := snappedf(clampf(((e["cross"] as Vector2) - p).dot(d), -seg * 0.5, seg * 0.5), 0.5)
			if absf(off) >= 0.5:
				var p2 := p + d * off
				var gr2 := Rect2(p2 - Vector2(4.5, 4.5), Vector2(9, 9))
				if blockers.any(func(br: Rect2) -> bool: return br.intersects(gr2)):
					if absf(off) > 1.0:
						continue                                   # no room where the road goes out: the way stays open
				else:
					var fill := p2 - d * signf(off) * seg - nv * 0.25
					var fr := Rect2(fill - (d * seg * 0.5 + nv * 1.5).abs(), (d * seg + nv * 3.0).abs())
					if String(wr.get("segment", "")) != "" and absf(off) >= 1.0 and not blockers.any(func(br: Rect2) -> bool: return br.intersects(fr)):
						out.append({"type": String(wr["segment"]), "variant": String(wr.get("segment_variant", "")), "pos": fill, "rot": SitePlan.quarter(nv), "y": float(y),
							"gate": false, "side": side, "run_half": wr.get("run_half", []), "cell": cell})
					p = p2
		out.append({"type": t, "variant": variant, "pos": p, "rot": SitePlan.quarter(nv), "y": float(y), "gate": gate, "side": side,
			"run_half": wr.get("run_half", []) if variant != "" and not gate else [], "cell": cell})
	if String(wr.get("tower", "")) != "":
		var tower_gap := float(wr.get("tower_gap_m", seg * 3.0))
		var towers: Array[Vector2] = []
		for cr: Array in edges[0]["corners"]:
			var at := SettlementPlanner._snap(cr[0])
			if towers.any(func(t0: Vector2) -> bool: return t0.distance_to(at) < tower_gap):
				continue
			var tr2 := Rect2(at - Vector2(4.5, 4.5), Vector2(9, 9))
			if design.water_at(at.x, at.y) > RegionDesign.NO_WATER or blockers.any(func(br: Rect2) -> bool: return br.intersects(tr2)):
				continue
			if out.any(func(w0: Dictionary) -> bool: return bool(w0["gate"]) and (w0["pos"] as Vector2).distance_to(at) < 8.0):
				continue                                       # a tower never crowds a gatehouse
			var ty: Variant = cx.call(&"level", tr2, relief)
			if ty == null:
				continue
			out.append({"type": String(wr["tower"]), "variant": "", "pos": at, "rot": SitePlan.quarter(cr[1]), "y": float(ty), "gate": false,
				"side": "corner", "run_half": []})
			towers.append(at)
	for w1: Dictionary in out:
		w1.erase("cell")
	return out


static func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return float(s[s.size() >> 1])


## On a street of the plan (`ways`) or on a road of the region (its bed).
static func _on_road(design: RegionDesign, ways: Array, p: Vector2) -> bool:
	for st: Dictionary in ways:
		if SettlementPlanner.poly_dist(p, st["points"]) < float(st["half_width"]):
			return true
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	design._road(p.x, p.y, o)
	return o[RegionDesign.O_ROAD] < 0.5


## The ring's runs on the `seg` grid whose cell (0, 0) is centred on `c + shift`: [{mid, n (outward), cross (the middle
## of the road's span on this run, or null), span (metres of the run on a road)}], in a fixed order. The first edge
## also carries `cells` (cells inside) and `corners` ([[point, diagonal out]] of the outline's outer corners).
static func _ring_edges(design: RegionDesign, built: Array[Rect2], c: Vector2, shift: Vector2, S: float, ways: Array, close := 1) -> Array:
	var o0 := c + shift - Vector2(S, S) * 0.5
	var bb := built[0]
	for r0: Rect2 in built:
		bb = bb.merge(r0)
	var i0 := int(floor((bb.position.x - o0.x) / S)) - 1 - close
	var j0 := int(floor((bb.position.y - o0.y) / S)) - 1 - close
	var w := int(ceil((bb.end.x - o0.x) / S)) - i0 + 1 + close
	var h := int(ceil((bb.end.y - o0.y) / S)) - j0 + 1 + close
	var cell := PackedByteArray()
	cell.resize(w * h)
	for i in w:
		for j in h:
			var rc := Rect2(o0 + Vector2(i + i0, j + j0) * S, Vector2(S, S)).grow(-1.0)
			for r1: Rect2 in built:
				if r1.intersects(rc):
					cell[i + j * w] = 1
					break
	# Close notches and inlets up to `close` cells wide: grow by `close` cells (8-neighbours), then shrink by as many.
	for pass_i in close * 2:
		var grow := pass_i < close
		var nxt := cell.duplicate()
		for i in w:
			for j in h:
				var any := false
				var all := true
				for di in range(-1, 2):
					for dj in range(-1, 2):
						var ii := i + di
						var jj := j + dj
						var v: int = 0 if ii < 0 or jj < 0 or ii >= w or jj >= h else cell[ii + jj * w]
						any = any or v == 1
						all = all and v == 1
				nxt[i + j * w] = (1 if any else 0) if grow else (1 if all else 0)
		cell = nxt
	# Keep the body round the centre (cell 0,0), holes filled: what the outside cannot reach is in.
	var ci := -i0
	var cj := -j0
	var body := PackedByteArray()
	body.resize(w * h)
	var st: Array = []
	if cell[ci + cj * w] == 1:
		body[ci + cj * w] = 1
		st.append(Vector2i(ci, cj))
	while not st.is_empty():
		var q: Vector2i = st.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nq := q + d
			if nq.x >= 0 and nq.y >= 0 and nq.x < w and nq.y < h and cell[nq.x + nq.y * w] == 1 and body[nq.x + nq.y * w] == 0:
				body[nq.x + nq.y * w] = 1
				st.append(nq)
	var outside := PackedByteArray()
	outside.resize(w * h)
	for i in w:
		for j in h:
			if (i == 0 or j == 0 or i == w - 1 or j == h - 1) and body[i + j * w] == 0:
				outside[i + j * w] = 1
				st.append(Vector2i(i, j))
	while not st.is_empty():
		var q2: Vector2i = st.pop_back()
		for d2: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nq2 := q2 + d2
			if nq2.x >= 0 and nq2.y >= 0 and nq2.x < w and nq2.y < h and body[nq2.x + nq2.y * w] == 0 and outside[nq2.x + nq2.y * w] == 0:
				outside[nq2.x + nq2.y * w] = 1
				st.append(nq2)
	var is_in := func(i: int, j: int) -> bool: return i >= 0 and j >= 0 and i < w and j < h and outside[i + j * w] == 0
	var edges: Array = []
	var corners: Array = []
	var n_in := 0
	var dirs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var half := S * 0.5
	for j in h:
		for i in w:
			if not is_in.call(i, j):
				continue
			n_in += 1
			var ctr := o0 + (Vector2(i + i0, j + j0) + Vector2(0.5, 0.5)) * S
			for k in 4:
				var d3 := dirs[k]
				if is_in.call(i + d3.x, j + d3.y):
					continue
				var nv := Vector2(d3)
				var mid := ctr + nv * half
				var tan := Vector2(-nv.y, nv.x)
				var on: Array = []
				var t := -(half - 0.25)
				while t <= half - 0.24:
					if _on_road(design, ways, mid + tan * t):
						on.append(t)
					t += 0.5
				var cross: Variant = null
				if not on.is_empty():
					cross = mid + tan * (float(on[0]) + float(on[-1])) * 0.5
				edges.append({"mid": mid, "n": nv, "cross": cross, "span": on.size() * 0.5})
				# An outer corner: this edge and the next one round (k + 1) both face out of the same cell.
				var d4 := dirs[(k + 1) % 4]
				if not is_in.call(i + d4.x, j + d4.y):
					corners.append([ctr + (nv + Vector2(d4)) * half, (nv + Vector2(d4)).normalized()])
	if not edges.is_empty():
		edges[0]["cells"] = n_in
		edges[0]["corners"] = corners
	return edges
