class_name SavedFor
extends RefCounted
## Cloud W (the lead, 25 December: "things worth wanting, by place and trade"; docs/cloud/w/WORTH_WANTING.md): which place of a country
## has which thing one can see, name and save for, and what such a thing is. Pure: the same places give the same things on every machine
## (no draw at all; the order of the file decides). The card, the purse and the save are TownSavedFor's.
##
##   SavedFor.of_country([{sid, niches: [ids, the first first], tier, pos, kinds: [house kinds]}, ...], kept) -> {sid: [thing ids]}
## Everything with a name or a number is data: data/themes/<theme>/towns/saved_for.json.

const REL := "towns/saved_for.json"
const KEY := "saved_for"                 # craft_spec: which thing (or gift) of the file an item is
const BIG: Array[String] = ["town", "city", "metropolis", "capital"]
const _ThemeData := preload("res://themes/theme_data.gd")

static var planted := ""                 # tests: "alike", nobody looks at what a neighbour has


static func doc() -> Dictionary:
	return _ThemeData.int_table(REL)


static func rule(k: String) -> float:
	return float((doc().get("rule", {}) as Dictionary).get(k, 0))


static func word(k: String, v: Dictionary = {}) -> String:
	return TownModel.fill(String((doc().get("words", {}) as Dictionary).get(k, "")), v)


static func things() -> Array:
	return doc().get("things", [])


## A thing or a gift by its id, {} for none.
static func thing(id: String) -> Dictionary:
	for list: String in ["things", "gifts"]:
		for t: Dictionary in doc().get(list, []):
			if String(t["id"]) == id:
				return t
	return {}


# ------------------------------------------------------------------ which place has which

## `kept`: what a place was found to have before stays its own.
static func of_country(places: Array, kept: Dictionary = {}) -> Dictionary:
	var rows := places.duplicate()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["sid"]).naturalnocasecmp_to(String(b["sid"])) < 0)
	var out := {}
	for p: Dictionary in rows:
		out[p["sid"]] = (kept.get(p["sid"], []) as Array).filter(func(id: Variant) -> bool: return not thing(String(id)).is_empty())
	# One each first; then something to put on or carry where there is only a share to be had; then the big places a second, by what else they
	# live by; then whoever has one more to give, until there are enough.
	for p: Dictionary in rows:
		if (out[p["sid"]] as Array).is_empty():
			_add(p, rows, out)
	for p: Dictionary in rows:
		if (out[p["sid"]] as Array).size() < 2 and (out[p["sid"]] as Array).all(is_share) and _round(p, rows, out) < int(rule("country_most")):
			_add(p, rows, out, true)
	for p: Dictionary in rows:
		if String(p.get("tier", "")) in BIG and (out[p["sid"]] as Array).size() < 2 and _round(p, rows, out) < int(rule("country_most")):
			_add(p, rows, out)
	for p: Dictionary in rows:
		if _round(p, rows, out) < int(rule("country_least")) and (out[p["sid"]] as Array).size() < 2:
			_add(p, rows, out)
	return out


## The places near enough to `p` to be asked about over a table, itself with them.
static func near(p: Dictionary, rows: Array) -> Array:
	return rows.filter(func(o: Dictionary) -> bool: return (o["pos"] as Vector2).distance_to(p["pos"]) <= rule("owner_near_m"))


static func _round(p: Dictionary, rows: Array, out: Dictionary) -> int:
	return near(p, rows).reduce(func(n: int, o: Dictionary) -> int: return n + (out[o["sid"]] as Array).size(), 0)


static func is_share(id: Variant) -> bool:
	return (thing(String(id)).get("gives", {}) as Dictionary).has("share")


static func _add(p: Dictionary, rows: Array, out: Dictionary, no_share := false) -> void:
	var here: Array = out[p["sid"]]
	var round: Array = []
	for o: Dictionary in (near(p, rows) if planted != "alike" else []):
		round.append_array(out[o["sid"]])
	var best := ""
	var least := 1 << 30
	var all := things()
	for i in all.size():
		var t: Dictionary = all[i]
		if here.has(t["id"]) or round.has(t["id"]) or house_in(p.get("kinds", []), t) == "" or no_share and is_share(t["id"]):
			continue
		var n := (p.get("niches", []) as Array).find_custom(func(x: Variant) -> bool: return (t["niches"] as Array).has(x))
		if n < 0:
			continue
		var at := n * 100 + (t["niches"] as Array).find(p["niches"][n]) * 10
		if at < least:
			least = at
			best = String(t["id"])
	if best != "":
		here.append(best)


## The kind of house a thing hangs in among `kinds`, "" when none of its houses stands there.
static func house_in(kinds: Array, t: Dictionary) -> String:
	for k: String in t["houses"]:
		if kinds.has(k):
			return k
	return ""


# ------------------------------------------------------------------ what it is

## About so many good days' work.
static func days(price: int) -> int:
	return maxi(1, roundi(float(price) / maxf(1.0, rule("honest_day"))))


## The gifts a village of this niche may put into somebody's hand, for lane MQ: [{id, worth, a}].
static func gifts_of(niche: String) -> Array:
	return (doc().get("gifts", []) as Array).filter(func(g: Dictionary) -> bool: return (g["niches"] as Array).has(niche))


## The item of thing or gift `id`, made in the settlement `sid_n`; null when it is no item.
static func make(session: ValleySession, id: String, sid_n: int) -> ItemModel:
	var t := thing(id)
	var g: Dictionary = (t.get("gives", {}) as Dictionary).get("item", t if t.has("base") else {})
	if g.is_empty() or session == null:
		return null
	var town := session.recorded_name(sid_n)
	var ctx := GearMaker.context(session, sid_n & 0x7FFFFFFF, String((doc()["rule"] as Dictionary)["made_for"]), 40 + absi(hash(id)) % 50)
	ctx["place"] = town
	var it := GearMaker.make(session.m9_world.item_ledger.data, String(g["base"]), ctx, g.get("opts", {}))
	if it == null:
		return null
	it.display_name = TownModel.fill(String(t["name"]), {"town": town})
	it.craft_spec[KEY] = id
	if g.has("band"):
		var st: Dictionary = it.craft_profile.get("stats", {})
		st["band"] = String(g["band"])
		it.craft_profile["stats"] = st
	return it


## Whether `it` does `what` (a key of ValleyPlaces.FELT) for whoever has it: a garment while it is worn, else on him.
static func does(it: ItemModel, what: String, worn: bool) -> bool:
	if it == null or not it.craft_spec.has(KEY):
		return false
	var t := thing(String(it.craft_spec[KEY]))
	return (t.get("felt", []) as Array).has(what) and (worn or bool(t.get("carried", false)))
