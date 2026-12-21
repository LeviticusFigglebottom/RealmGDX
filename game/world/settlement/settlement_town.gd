class_name SettlementTown
extends RefCounted
## What makes a settlement above the hamlet a town (SETTLEMENTS.md 20 and 21): which tier it is and that tier's rules, its
## layout (the Chronicle plan's own, else the kind's weights times the culture's), and its districts: an anchor each by
## settlements.json's place rules (high ground, the waterfront, the main gate, the head of the axis), every plot belonging to
## its nearest anchor. The streets, blocks, plots and walls are SettlementCity's.
## Pure: reads the design, the data and the content seed; only + - * / sqrt floor, so Linux and Windows agree.

const RegionPlan := preload("res://world/region/region_plan.gd")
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
