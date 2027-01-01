class_name HorseStock
extends RefCounted
## Horses as goods (cloud WE, docs/cloud/we/horse.md): the breeds, the horses that can be bought or that belong to
## somebody, and the rules of taking, losing and lading one. Numbers: data/ai/horse_goods.json. Names and every line:
## the theme's realm/horses.json. Read-only; nothing here is kept.

const FILE := "horse_goods"
const WORDS := "realm/horses.json"


static func doc() -> Dictionary:
	return AiData.load_doc(FILE)


static func rule(group: String, key: String, fallback := 0.0) -> float:
	return float((doc().get(group, {}) as Dictionary).get(key, fallback))


static func rule_v(group: String, key: String, fallback: Variant = null) -> Variant:
	return (doc().get(group, {}) as Dictionary).get(key, fallback)


static func words(group: String) -> Dictionary:
	var v: Variant = ThemeData.table(WORDS).get(group, {})
	return v if v is Dictionary else {}


## The line `key` of `group`, its {marks} filled from `vars`.
static func word(group: String, key: String, vars: Dictionary = {}) -> String:
	return String(words(group).get(key, "")).format(vars)


## A horse sold here or belonging to somebody, with the fields MountData.horse has ({} for one nobody knows). The
## stable's own first horse (mounts.json) is not here.
static func horse(id: String) -> Dictionary:
	if id.begins_with(StableYard.PREFIX):          # one of a country stable's: her id says what she is
		return StableYard.horse(id)
	for h_v: Variant in (doc().get("horses", []) as Array):
		var h: Dictionary = h_v
		if String(h.get("id", "")) == id:
			var out := h.duplicate()
			out["name"] = String((words("horses").get(id, {}) as Dictionary).get("name", id))
			out["species"] = String(h.get("species", "horse"))
			out["tack"] = h.get("tack", ["riding_tack"])
			return out
	return {}


static func ids(which: String) -> Array[String]:
	var out: Array[String] = []
	for h_v: Variant in (doc().get("horses", []) as Array):
		var h: Dictionary = h_v
		if which == "" or (which == "sale" and bool(h.get("for_sale", false))) or (which == "market" and bool(h.get("market", false))) or (which == "owned" and String(h.get("owner", "")) != ""):
			out.append(String(h["id"]))
	return out


static func breed_of(id: String) -> String:
	return String(horse(id).get("breed", "vale"))


static func breed(id: String) -> Dictionary:
	var b: Variant = (doc().get("breeds", {}) as Dictionary).get(breed_of(id), {})
	if id.begins_with(StableYard.PREFIX) and b is Dictionary:
		return StableYard.as_she_is(id, b)         # her breed, less her years and her fault
	return b if b is Dictionary else {}


static func load_kg(id: String) -> float:
	return float(breed(id).get("load_kg", 30.0))


## The marks a line about horse `id` may use: {name, mark, mark_cap, breed, of, told}.
static func vars_of(id: String) -> Dictionary:
	var h: Dictionary = StableYard.words_of(id) if id.begins_with(StableYard.PREFIX) else words("horses").get(id, {})
	var b: Dictionary = words("breeds").get(breed_of(id), {})
	var mark := String(h.get("mark", ""))
	return {"name": String(h.get("name", id)), "mark": mark, "mark_cap": mark.substr(0, 1).to_upper() + mark.substr(1),
		"breed": String(b.get("name", "")), "of": String(b.get("of", "")), "told": String(b.get("told", ""))}


## What a buyer is told of her, as card facts: pace, wind, nerve and load, in words.
static func facts(id: String) -> Array:
	var b := breed(id)
	var sp := float(b.get("speed", 1.0))
	var dr := float(b.get("drain", 1.0))
	var se := float(b.get("seat", 0.0))
	return [
		{"k": word("traits", "pace"), "v": word("traits", "pace_high" if sp > 1.03 else ("pace_low" if sp < 0.97 else "pace_mid"))},
		{"k": word("traits", "wind"), "v": word("traits", "wind_low" if dr > 1.05 else ("wind_high" if dr < 0.9 else "wind_mid"))},
		{"k": word("traits", "nerve"), "v": word("traits", "nerve_low" if se < -2.0 else ("nerve_high" if se > 5.0 else "nerve_mid"))},
		{"k": word("traits", "load"), "v": word("traits", "load_v", {"n": roundi(load_kg(id))})},
	]


## The eight winds' word for the way from `a` to `b` (x east, z south).
static func dir_word(a: Vector3, b: Vector3) -> String:
	var d: Variant = ThemeData.table(WORDS).get("dirs", [])
	if not (d is Array) or (d as Array).size() != 8:
		return ""
	var ang := atan2(b.x - a.x, -(b.z - a.z))
	return String((d as Array)[posmod(roundi(ang / (PI / 4.0)), 8)])
