class_name QuarterNames
extends RefCounted
## What the quarters of a place are called (lead's order of 25 December, INTERFACE's proposal, MQ's form; docs/cloud/ct/UNLIKE.md 6).
## The only reader of the theme's lands/quarter_names.json; the map, the plate, a board, a goal line and a speech all ask here.
##   of(rec, quarter)        "The Market", "Thorne Row": for the map and the plate, a capital in front
##   at(rec, quarter)        "in the Market", "in Thorne Row", "under the wall": the whole phrase, for speech and goal lines
##   of_building(rec, b)     the same two for the quarter a building stands in: {name, in}, {} where it knows none
##   outlying(...)           the name a hamlet of a village's parish bears (worldgen writes it into its record)
## `rec` a settlement record as docs/cloud/QUARTERS.md has it, `quarter` one of rec["quarters"] or its id. A place without quarters has no
## names (""), a place that is one quarter goes by its own name, and so does an outlying hamlet (`of`).
## No two quarters of a place have one name, and it hangs on the plan and the seed alone, never on who lives there today: a clan row bears
## the family of the first house of the quarter (in the plan's order) whose family no other quarter took. No draws but RealmRng.hash_string.

const REL := "lands/quarter_names.json"
const SettlementPeopleT := preload("res://world/settlement/settlement_people.gd")
## The seed of the country being walked, told once by its crowd (SettlementCrowd.setup); whoever has another one passes it.
static var seed_val := 1
## Planted faults (tests): "twice" asks nobody what is taken, "today" goes by the houses that stand, "long" lets any length pass.
static var planted := ""
static var _kept := {}                # key of the record -> {quarter id: {name, in}}
static var _lock := Mutex.new()


static func doc() -> Dictionary:
	var v: Variant = ThemeData.cached_json(REL)
	return v if v is Dictionary else {}


static func use(seed_v: int) -> void:
	seed_val = seed_v


static func of(rec: Dictionary, quarter: Variant, seed_v := -1) -> String:
	var n := String(row(rec, quarter, seed_v).get("name", ""))
	return n.left(1).to_upper() + n.substr(1)


static func at(rec: Dictionary, quarter: Variant, seed_v := -1) -> String:
	return String(row(rec, quarter, seed_v).get("in", ""))


static func of_building(rec: Dictionary, b: Dictionary, seed_v := -1) -> Dictionary:
	return row(rec, String(b.get("quarter", "")), seed_v)


## {name, in} as the table has them, {} where the place has no such quarter.
static func row(rec: Dictionary, quarter: Variant, seed_v := -1) -> Dictionary:
	var id := String((quarter as Dictionary).get("id", "")) if quarter is Dictionary else str(quarter)
	return names(rec, seed_v).get(id, {})


## Every quarter of the place: {id: {name, in}}.
static func names(rec: Dictionary, seed_v := -1) -> Dictionary:
	var qs: Variant = rec.get("quarters", [])
	if not (qs is Array) or (qs as Array).is_empty():
		return {}
	var s := seed_v if seed_v >= 0 else seed_val
	var key := "%s|%s|%d|%s|%s|%d|%s" % [ThemeData.active_id(), rec.get("id", ""), int(rec.get("settlement_id", 0)), rec.get("name", ""), s, (qs as Array).size(), planted]
	_lock.lock()
	var hit: Variant = _kept.get(key)
	_lock.unlock()
	if hit is Array and is_same((hit as Array)[0], qs):
		return (hit as Array)[1]
	var got := _names(rec, qs, s)
	_lock.lock()
	if _kept.size() > 64:
		_kept.clear()
	_kept[key] = [qs, got]
	_lock.unlock()
	return got


static func _names(rec: Dictionary, qs: Array, s: int) -> Dictionary:
	var place := String(rec.get("name", ""))
	var out := {}
	if qs.size() == 1 or String(rec.get("of", "")) != "":
		for q0: Variant in qs:
			if q0 is Dictionary and place != "":
				out[String((q0 as Dictionary).get("id", ""))] = {"name": place, "in": String(doc().get("whole", "in {place}")).format({"place": place})}
		return out
	var d := doc()
	var taken := {place.to_lower(): true}
	var clans := _clans(rec, s)
	var used_clan := {}
	# Whoever is what it is called goes first, so that the market is "the Market" and not whatever a row of homes left over.
	var order: Array = range(qs.size())
	var asks: Dictionary = d.get("asks", {})
	order.sort_custom(func(a: int, b: int) -> bool:
		var pa := int(asks.has(String((qs[a] as Dictionary).get("kind", ""))))
		var pb := int(asks.has(String((qs[b] as Dictionary).get("kind", ""))))
		return pa < pb if pa != pb else a < b)
	for i: int in order:
		var q: Dictionary = qs[i]
		var got := _name(rec, q, d, s, clans, taken, used_clan)
		if planted != "twice":
			taken[String(got["name"]).to_lower()] = true
		out[String(q.get("id", ""))] = got
	return out


static func _name(rec: Dictionary, q: Dictionary, d: Dictionary, s: int, clans: Dictionary, taken: Dictionary, used_clan: Dictionary) -> Dictionary:
	var kind := String(q.get("kind", ""))
	var id := String(q.get("id", ""))
	var turn := int(RealmRng.hash_string("quarter|%s|%d|%d|%s" % [rec.get("id", ""), int(rec.get("settlement_id", 0)), s, id]) & 0x7fffffff)
	var asks: Array = (d.get("asks", {}) as Dictionary).get(kind, ["kinds"])
	for g: Variant in asks + ["kinds", "place", "clan"]:
		match String(g):
			"kinds":
				var k := _free((d.get("kinds", {}) as Dictionary).get(kind, []), 0, taken, d)      # its plain name first: a town has one market
				if not k.is_empty():
					return k
			"craft":
				var c := _free((d.get("craft", {}) as Dictionary).get(_most_craft(rec, id, d), []), turn, taken, d)
				if not c.is_empty():
					return c
			"place":
				for w: String in _lies(q, d):
					var p := _free((d.get("place", {}) as Dictionary).get(w, []), turn, taken, d)
					if not p.is_empty():
						return p
			"clan":
				for f: String in clans.get(id, []):
					if used_clan.has(f):
						continue
					var rows: Array = (d.get("clan", []) as Array).map(func(r: Dictionary) -> Dictionary: return {"name": String(r["name"]).format({"clan": f}), "in": String(r["in"]).format({"clan": f})})
					var n := _free(rows, turn, taken, d)
					if not n.is_empty():
						used_clan[f] = true
						return n
	var sp := _free(d.get("spare", []), turn, taken, d)
	if not sp.is_empty():
		return sp
	var all: Array = d.get("spare", [])                           # more quarters than words: counted, never two alike
	var base: Dictionary = all[turn % all.size()] if not all.is_empty() else {"name": kind, "in": kind}
	var k2 := 2
	while taken.has(("%s %d" % [base["name"], k2]).to_lower()):
		k2 += 1
	return {"name": "%s %d" % [base["name"], k2], "in": "%s %d" % [base["in"], k2]}


## The first of `rows` from the `turn`th on that nobody here has and that is short enough.
static func _free(rows: Variant, turn: int, taken: Dictionary, d: Dictionary) -> Dictionary:
	var list: Array = rows if rows is Array else []
	for k in list.size():
		var r: Dictionary = list[(turn + k) % list.size()]
		if not taken.has(String(r["name"]).to_lower()) and (planted == "long" or String(r["name"]).length() <= int(d.get("longest", 18))):
			return {"name": String(r["name"]), "in": String(r["in"])}
	return {}


## What the quarter lies at, in the words of the table's `place`: `by` (a word or several), else worldgen's `lies`.
static func _lies(q: Dictionary, d: Dictionary) -> Array:
	var out: Array = []
	var told: Array = []
	for key: String in ["by", "lies"]:
		var v: Variant = q.get(key, "")
		told.append_array(v if v is Array else [v])
	for w: Variant in told:
		var word := str(w)
		var g := word if (d.get("place", {}) as Dictionary).has(word) else String((d.get("lies", {}) as Dictionary).get(word, ""))
		if g != "" and not out.has(g):
			out.append(g)
	return out


## The craft most houses of the quarter are of; of two alike the first in the alphabet.
static func _most_craft(rec: Dictionary, id: String, d: Dictionary) -> String:
	var n := {}
	for b: Dictionary in rec.get("buildings", []):
		var t := String((b.get("laid", b) as Dictionary).get("type", b.get("type", "")))
		if String(b.get("quarter", "")) == id and (d.get("craft", {}) as Dictionary).has(t):
			n[t] = int(n.get(t, 0)) + 1
	var keys := n.keys()
	keys.sort()
	var best := ""
	for t2: String in keys:
		if best == "" or int(n[t2]) > int(n[best]):
			best = t2
	return best


## {quarter id: [families, in the plan's order of its houses]} by the plan and the seed: no notables, and a burnt house counts as it was laid.
static func _clans(rec: Dictionary, s: int) -> Dictionary:
	var out := {}
	var quarter := {}
	var houses: Array = []
	for b: Dictionary in rec.get("buildings", []):
		quarter[String(b.get("id", ""))] = String(b.get("quarter", ""))
		houses.append(b.merged(b["laid"], true) if b.get("laid") is Dictionary and planted != "today" else b)
	if quarter.is_empty() or not rec.has("id"):
		return out
	rec = rec.merged({"buildings": houses}, true)
	var by := {}
	for h: Dictionary in SettlementPeopleT.cast(rec, s).get("households", []):
		by[String(h.get("building", ""))] = String(h.get("family", ""))
	for id: String in quarter:
		var f := String(by.get(id, "")).trim_prefix("of ").strip_edges()
		if f != "" and quarter[id] != "":
			var l: Array = out.get_or_add(quarter[id], [])
			if not l.has(f):
				l.append(f)
	return out


## What a hamlet of the parish of `village` is called whose quarter is of `kind`: the first name no other place in `before` ([names]) has.
static func outlying(village: String, kind: String, before: Array = []) -> String:
	var d := doc()
	var all: Dictionary = d.get("outlying", {})
	var rows: Array = (all.get(kind, []) as Array) + (d.get("outlying_spare", []) as Array)
	for n: String in rows:
		var t := n.format({"village": village})
		if planted == "twice" or not before.has(t):
			return t
	return village
