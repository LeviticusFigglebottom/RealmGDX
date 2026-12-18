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

## The wall ring of a plan's `walls` ({type: none / palisade / curtain_wall, rings, gates}) round `rects` (the
## buildings' grown footprints): an axis-aligned ring (the craft turns in quarter turns), segment by segment along
## each side; a gatehouse where a street goes out, towers at the corners (and every tiers.walls.tower_every
## segments for stone). A segment over water, on ground too rough, or on a plot is left out (a gap the river or
## the slope closes); `blockers` are what a run may not stand on (houses, yards, a field's rick: not the field
## itself, which the wall crosses). Returns [{type, variant, pos, rot, y, gate: bool, side}], rot facing outward.
static func wall_ring(design: RegionDesign, cx: Object, walls: Dictionary, rects: Array, streets: Array, tr: Dictionary,
		blockers: Array = []) -> Array:
	var wtype := String(walls.get("type", "none"))
	var wr: Dictionary = (tr.get("walls", {}) as Dictionary).get(wtype, {})
	if wtype == "none" or wr.is_empty() or rects.is_empty():
		return []
	var bb: Rect2 = rects[0]
	for rc: Rect2 in rects:
		bb = bb.merge(rc)
	bb = bb.grow(float(wr.get("margin_m", 6.0)))
	var seg := float(wr.get("segment_m", 8.0))
	# Whole segments: the ring's sides are multiples of the segment.
	var nx := maxi(2, int(ceil(bb.size.x / seg)))
	var nz := maxi(2, int(ceil(bb.size.y / seg)))
	var cen := bb.get_center()
	bb = Rect2(SettlementPlanner._snap(cen - Vector2(nx, nz) * seg * 0.5), Vector2(nx, nz) * seg)
	var out: Array = []
	var tower_every := int(wr.get("tower_every", 0))
	# sides: north (z min, outward -z), south (z max, +z), west (x min, -x), east (x max, +x); local +Z faces out
	var sides := [
		{"a": bb.position, "d": Vector2(1, 0), "n": nx, "rot": SitePlan.quarter(Vector2(0, -1)), "id": "n"},
		{"a": Vector2(bb.position.x, bb.end.y), "d": Vector2(1, 0), "n": nx, "rot": SitePlan.quarter(Vector2(0, 1)), "id": "s"},
		{"a": bb.position, "d": Vector2(0, 1), "n": nz, "rot": SitePlan.quarter(Vector2(-1, 0)), "id": "w"},
		{"a": Vector2(bb.end.x, bb.position.y), "d": Vector2(0, 1), "n": nz, "rot": SitePlan.quarter(Vector2(1, 0)), "id": "e"}]
	for sd: Dictionary in sides:
		var a: Vector2 = sd["a"]
		var d: Vector2 = sd["d"]
		for k in int(sd["n"]):
			var p := SettlementPlanner._snap(a + d * (float(k) + 0.5) * seg)
			var cell := Rect2(p - Vector2(seg, seg) * 0.5, Vector2(seg, seg))
			var thin := Rect2(p - (d * seg * 0.5 + Vector2(-d.y, d.x) * 1.5).abs(), (d * seg + Vector2(-d.y, d.x) * 3.0).abs())
			var gate := false
			for st: Dictionary in streets:
				if bool(st.get("ring_arc", false)) or bool(st["ring"]):
					continue
				var pts: PackedVector2Array = st["points"]
				for i in range(1, pts.size()):
					if SettlementPlanner._crosses(thin, pts[i - 1], pts[i]):
						gate = true
						break
				if gate:
					break
			var wet := false
			for q: Vector2 in [cell.position, cell.end, p]:
				if design._query_river_info(q.x, q.y).x < 4.0 or design.water_at(q.x, q.y) > RegionDesign.NO_WATER:
					wet = true
			if wet or blockers.any(func(br: Rect2) -> bool: return br.intersects(thin)):
				continue
			var y: Variant = cx.call(&"level", thin.grow(0.5), float(wr.get("relief_m", 3.0)))
			if y == null:
				continue
			var t := String(wr.get("gate", "")) if gate else String(wr.get("segment", ""))
			if gate and t == "":
				continue                                           # a palisade without a gatehouse: the way stays open
			if gate:
				var gr := Rect2(p - Vector2(4.5, 4.5), Vector2(9, 9))   # a gate is deeper than the run: room for it, else a gap
				if blockers.any(func(br: Rect2) -> bool: return br.intersects(gr)):
					continue
			if not gate and tower_every > 0 and k % tower_every == tower_every - 1 and String(wr.get("tower", "")) != "":
				var tr2 := Rect2(p - Vector2(4.5, 4.5), Vector2(9, 9))    # a tower is deeper than the run: room for it, else a run
				if not blockers.any(func(br: Rect2) -> bool: return br.intersects(tr2)):
					t = String(wr["tower"])
			var variant := String(wr.get("segment_variant", "")) if t == String(wr.get("segment", "")) and not gate else ""
			out.append({"type": t, "variant": variant, "pos": p, "rot": int(sd["rot"]), "y": float(y), "gate": gate, "side": String(sd["id"]),
				"run_half": wr.get("run_half", []) if variant != "" else []})
	if String(wr.get("tower", "")) != "":
		for corner: Vector2 in [bb.position, bb.end, Vector2(bb.position.x, bb.end.y), Vector2(bb.end.x, bb.position.y)]:
			var cr := Rect2(corner - Vector2(4.5, 4.5), Vector2(9, 9))
			if design.water_at(corner.x, corner.y) > RegionDesign.NO_WATER or blockers.any(func(br: Rect2) -> bool: return br.intersects(cr)):
				continue
			var cy: Variant = cx.call(&"level", cr, float(wr.get("relief_m", 3.0)))
			if cy != null:
				out.append({"type": String(wr["tower"]), "pos": SettlementPlanner._snap(corner), "rot": 0, "y": float(cy), "gate": false, "side": "corner", "variant": "", "run_half": []})
	return out
