class_name PlaceWorks
extends RefCounted
## Which public houses a place of the country has (cloud CT, docs/cloud/ct/BUILDINGS.md; the owner: "are there enough kinds of building
## in every size of settlement?"). Until now every people had one list for each size. Now a place's list is made of what no place of
## its size is without, what its people alone has, its trade, and what it can pay for; so no two villages of a country are the same.
## Pure: takes SettlementCity._works' rows, gives them back changed. Rules: "place_works", laid over settlement_rules.json for a country with
## grounded places (RegionSwitch.GROUNDED) from the theme's lands/place_works.json; without them nothing here is asked.
## RNG: RealmRng.draw_f01 on the caller's seed and entity, key K_WORKS.

const OVER_REL := "lands/place_works.json"
const K_WORKS := 82


static func over() -> Dictionary:
	var v: Variant = ThemeData.load_json(OVER_REL)
	return v if v is Dictionary else {}


## Have these rules lists of a place's own? One begun before keeps the old ones.
static func on(r: Dictionary) -> bool:
	return r.has("place_works")


## Every type the lists may ask for (they need a footprint).
static func types(r: Dictionary) -> Array:
	var out := {}
	if on(r):
		_strings(r["place_works"], out)
	return out.keys()


static func _strings(v: Variant, out: Dictionary) -> void:
	if v is Dictionary:
		for k: Variant in v:
			_strings(v[k], out)
	elif v is Array:
		for x: Variant in v:
			_strings(x, out)
	elif v is String and v != "":
		out[v] = true


## `rows` [{type, role, ...}] as the old lists made them, now this people's, this trade's and this purse's.
static func apply(rows: Array, r: Dictionary, culture: String, tier: String, trade: String, wealth: int, s: int, ent: int) -> Array:
	var pw: Dictionary = r["place_works"]
	if not (pw["must"] as Dictionary).has(tier):             # a hamlet, a farm: as they were, until quarters make them
		return rows
	var fps: Dictionary = r["footprints"]
	var own: Dictionary = (pw["peoples"] as Dictionary).get(culture, {})
	var order: Array = r["tiers"]["order"]
	var instead: Dictionary = own.get("instead", {})
	var only: Dictionary = own.get("only_from", {})
	var out: Array = []
	var had := {}
	var ask := func(t: String) -> String:                    # this people's house for it, "" where it has none
		t = String(instead.get(t, t))
		return "" if not fps.has(t) or (only.has(t) and order.find(tier) < order.find(only[t])) else t
	for w: Dictionary in rows:
		if String(w["role"]) != "work":                      # its landmark and its inn stay  # theme-lint: ok (the building role every planner writes)
			out.append(w)
			had[w["type"]] = true
			continue
		var t := String(ask.call(String(w["type"])))
		if t == "" or (had.has(t) and t != String(w["type"])):      # its own house for two things stands once
			continue
		var x := w.duplicate()
		x["type"] = t
		out.append(x)
		had[t] = true
	var put := func(t: String) -> bool:
		t = String(ask.call(t))
		if t == "" or had.has(t):
			return false
		out.append({"type": t, "role": "work", "own": true})
		had[t] = true
		return true
	for list: Dictionary in [own.get("must", {}), pw["must"]]:
		for row: Array in list.get(tier, []):
			if not row.any(func(a: Variant) -> bool: return had.has(a)):
				for a: Variant in row:
					if put.call(String(a)):
						break
	# A country of quarters: what no city is without, whatever its people (quarters.json sizes: its academy).
	var size := String({"city": "city", "metropolis": "city", "capital": "seat"}.get(tier, ""))
	for row2: Array in (((r.get("quarters", {}) as Dictionary).get("sizes", {}) as Dictionary).get(size, {}) as Dictionary).get("must", []):
		if not row2.any(func(a: Variant) -> bool: return had.has(a)):
			put.call(String(row2[0]))
	_some(put, (own.get("some", {}) as Dictionary).get(tier, []), 1, s, ent, 0)
	_some(put, ((pw["trade"] as Dictionary).get(trade, {}) as Dictionary).get(tier, []), int((pw["trade_n"] as Dictionary).get(tier, 0)), s, ent, 20)
	var by_wealth: Array = (pw["wealth"] as Dictionary).get(tier, [])
	if not by_wealth.is_empty():
		_some(put, by_wealth[clampi(wealth, 0, by_wealth.size() - 1)], int((pw["wealth_n"] as Dictionary).get(tier, 0)), s, ent, 40)
	return out


## `n` of `list` that are not there yet, in an order of the seed's.
static func _some(put: Callable, list: Array, n: int, s: int, ent: int, salt: int) -> void:
	var ranked: Array = []
	for i in list.size():
		ranked.append([RealmRng.draw_f01(s, ent, K_WORKS, salt + i), String(list[i])])
	ranked.sort()
	for q: Array in ranked:
		if n > 0 and put.call(q[1]):
			n -= 1
