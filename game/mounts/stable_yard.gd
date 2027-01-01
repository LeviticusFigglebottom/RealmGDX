class_name StableYard
extends RefCounted
## Cloud WE, the horses in the stables of the country (docs/cloud/we/stables.md): pure rules, no nodes, nothing kept.
## A yard has boxes by what the house is, how large the place is and who lives there. A box holds one horse for some weeks, then
## another. Which horse is a function of the seed, the town, the box and its turn (RealmRng STREAM_TWN_LIFE, keys from SALT): her
## breed by the people and the land, her coat, name, years and fault. Her id carries all of that, so a horse he owns is the same horse
## in every save and in every world, whoever sold her: "yard-<breed>-<coat>-<name's number>-<fault or ->-<years>-<whence>".
## Numbers: data/ai/horse_goods.json `yards`. Words: the theme's realm/horses.json `yard` (the lists of names and marks only grow at
## their ends: a number in an id stands for a place in them).

const PREFIX := "yard-"
const SALT := 0x7EA0
const COATS: Array[String] = ["bramble", "chestnut", "black", "grey", "dun", "skewbald"]
const SOUND := "none"

## Planted faults for the tests: "levy" (a war leaves every box full), "one_breed" (people and land count for nothing).
static var planted := ""


static func cfg() -> Dictionary:
	return HorseStock.doc().get("yards", {}) as Dictionary


static func num(key: String, fallback := 0.0) -> float:
	return float(cfg().get(key, fallback))


static func hire(key: String) -> float:
	return float((cfg().get("hire", {}) as Dictionary).get(key, 0.0))


static func field(key: String) -> float:
	return float((cfg().get("hamlet", {}) as Dictionary).get(key, 0.0))


static func _f01(seed: int, ent: int, key: int, n: int) -> float:
	return RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT + key, n)


# ------------------------------------------------------------------ one horse, by her id

## {breed, coat, name (number), fault, age, from}, {} for an id this data does not know.
static func parts(id: String) -> Dictionary:
	var p := id.split("-")
	if p.size() != 7 or not id.begins_with(PREFIX) or not (p[2] in COATS) or not p[3].is_valid_int() or not p[5].is_valid_int() \
			or not (cfg().get("price", {}) as Dictionary).has(p[1]) or (p[4] != SOUND and not (cfg().get("faults", {}) as Dictionary).has(p[4])):
		return {}
	return {"breed": p[1], "coat": p[2], "name": int(p[3]), "fault": p[4], "age": int(p[5]), "from": p[6]}


static func make_id(breed: String, coat: String, name_i: int, fault: String, age: int, from: String) -> String:
	return "%s%s-%s-%d-%s-%d-%s" % [PREFIX, breed, coat, name_i, fault, age, from]


## The fields MountData.horse has.
static func horse(id: String) -> Dictionary:
	var p := parts(id)
	if p.is_empty():
		return {}
	return {"id": id, "breed": p["breed"], "coat": p["coat"], "price_cp": worth(p), "name": String(words_of(id)["name"]), "species": "horse",
		"tack": ["riding_tack"], "yard": true}


## What she is worth, in copper: her breed, her years, her fault.
static func worth(p: Dictionary) -> int:
	var base := float((cfg().get("price", {}) as Dictionary).get(p["breed"], 0))
	if int(p["age"]) >= int(num("old_from", 99.0)):
		base *= float((cfg().get("old", {}) as Dictionary).get("worth", 1.0))
	return roundi(base * float(_fault(p).get("worth", 1.0)))


static func _fault(p: Dictionary) -> Dictionary:
	return (cfg().get("faults", {}) as Dictionary).get(p["fault"], {}) as Dictionary


## Breed `b` as this horse has it.
static func as_she_is(id: String, b: Dictionary) -> Dictionary:
	var p := parts(id)
	var out := b.duplicate()
	if p.is_empty():
		return out
	var rows: Array = [_fault(p)]
	if int(p["age"]) >= int(num("old_from", 99.0)):
		rows.append(cfg().get("old", {}))
	for r: Dictionary in rows:
		for k: String in ["speed", "drain", "turn", "load_kg"]:
			out[k] = float(out.get(k, 1.0)) * float(r.get(k, 1.0))
		out["seat"] = float(out.get("seat", 0.0)) + float(r.get("seat", 0.0))
	return out


static func yard_words(key: String) -> Dictionary:
	return HorseStock.words("yard").get(key, {}) as Dictionary


## {name, mark} as the theme says them.
static func words_of(id: String) -> Dictionary:
	var p := parts(id)
	if p.is_empty():
		return {}
	var names: Array = yard_words("names").get(p["breed"], [])
	var marks: Array = yard_words("marks").get(p["coat"], [])
	return {"name": String(names[posmod(int(p["name"]), names.size())]) if not names.is_empty() else "",
		"mark": String(marks[posmod(int(p["name"]), marks.size())]) if not marks.is_empty() else ""}


## What her keeper knows of her: {fact, told}.
static func fault_words(id: String) -> Dictionary:
	var p := parts(id)
	if p.is_empty() or p["fault"] == SOUND:
		return yard_words("sound")
	return yard_words("faults").get(p["fault"], {}) as Dictionary


# ------------------------------------------------------------------ the yard

## How many boxes a place has: `house` "stable" or "inn", `t` {tier, people}.
static func boxes(house: String, t: Dictionary) -> int:
	var n := int(((cfg().get("boxes", {}) as Dictionary).get(house, {}) as Dictionary).get(String(t.get("tier", "")), 0))
	if n <= 0:
		return 0
	if house == "stable" and planted != "one_breed":
		n += int((cfg().get("people", {}) as Dictionary).get(String(t.get("people", "")), 0))
	return clampi(n, 1, int(num("most", 8.0)))


## The breed people `people` breed themselves, "" for who breeds none.
static func own_breed(people: String) -> String:
	var bs: Dictionary = HorseStock.doc().get("breeds", {})
	for k: String in bs:
		if bs[k] is Dictionary and String((bs[k] as Dictionary).get("culture", "")) == people and people != "":
			return k
	return ""


## The breeds the land brings: the first word of the land's name the table knows, from its end (a pine upland is an upland).
static func land_breeds(land: String) -> Array:
	var by: Dictionary = cfg().get("land", {})
	var ws := land.split("_")
	for i in range(ws.size() - 1, -1, -1):
		if by.has(ws[i]):
			return by[ws[i]] as Array
	return cfg().get("common", []) as Array


static func _breed(seed: int, ent: int, key: int, n: int, t: Dictionary) -> String:
	if planted == "one_breed":
		return "vale"
	var own := own_breed(String(t.get("people", "")))
	if own != "" and _f01(seed, ent, key, n) < num("own"):
		return own
	var from := land_breeds(String(t.get("land", "")))
	return String(from[mini(int(_f01(seed, ent, key + 1, n) * from.size()), from.size() - 1)])


## The turn of box `i` on `day`, and the day that turn began.
static func turn_of(seed: int, ent: int, i: int, day: int) -> Vector2i:
	var sd: Array = cfg().get("stay_days", [20, 30])
	var stay := int(sd[0]) + int(_f01(seed, ent, i, -1) * (int(sd[1]) - int(sd[0]) + 1))
	var off := int(_f01(seed, ent, i, -2) * stay)
	var g := floori(float(day + off) / stay)
	return Vector2i(g, g * stay - off)


## The horses of a place on `day`: [{hid, price, box, levy}]. `t`: {seed, ent, tier, people, land, season, crises}; `house` as in `boxes`.
static func on_day(house: String, t: Dictionary, day: int) -> Array:
	var seed := int(t.get("seed", 1))
	var ent := int(t.get("ent", 0))
	var crises: Array = t.get("crises", [])
	var levy := planted != "levy" and crises.any(func(c: Variant) -> bool: return String(c) in (cfg().get("levy", []) as Array))
	var lean := crises.any(func(c: Variant) -> bool: return String(c) in (cfg().get("lean", []) as Array))
	var out: Array = []
	for i in boxes(house, t):
		var g := turn_of(seed, ent, i, day).x
		if _f01(seed, ent, 16 + i, g) < num("empty_p") and i > 0:
			continue
		out.append({"hid": _horse_in(seed, ent, i, g, t), "box": i})
	if levy:                                    # the armies took the good ones: what is left is the one worth least
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return worth(parts(a["hid"])) < worth(parts(b["hid"])))
		out = out.slice(0, int(num("levy_left")))
	elif lean:
		out = out.slice(0, int(num("lean_left")))
	for r: Dictionary in out:
		r["levy"] = levy
		r["price"] = price(seed, ent, r["hid"], String(t.get("season", "")), crises)
	return out


static func _horse_in(seed: int, ent: int, i: int, g: int, t: Dictionary) -> String:
	var breed := _breed(seed, ent, 32 + i * 2, g, t)
	var ages: Array = cfg().get("age", [5, 12])
	var age := int(ages[0]) + int(_f01(seed, ent, 64 + i, g) * (int(ages[1]) - int(ages[0]) + 1))
	return make_id(breed, COATS[mini(int(_f01(seed, ent, 48 + i, g) * COATS.size()), COATS.size() - 1)], _name_i(seed, ent, i, g), _fault_of(seed, ent, 80 + i, g), age, whence(ent, i, g))


## The number of her name: no two boxes of a yard ever say the same one (boxes are at most eight, the lists sixteen or any more eights).
static func _name_i(seed: int, ent: int, i: int, g: int) -> int:
	return posmod((int(_f01(seed, ent, 15, 0) * 16.0) + i + 8 * g) * 5, 16)


static func _fault_of(seed: int, ent: int, key: int, g: int) -> String:
	if _f01(seed, ent, key, g) >= num("fault_p"):
		return SOUND
	var fs: Array = (cfg().get("faults", {}) as Dictionary).keys()
	return String(fs[mini(int(_f01(seed, ent, key + 16, g) * fs.size()), fs.size() - 1)])


static func whence(ent: int, i: int, g: int) -> String:
	return "%dx%dx%d" % [absi(ent), i, absi(g)]


## What is asked for her here and now.
static func price(seed: int, ent: int, hid: String, season: String, crises: Array) -> int:
	var bp := num("price_lo_bp") + _f01(seed, ent, 112, hid.hash()) * (num("price_hi_bp") - num("price_lo_bp"))
	bp += float((cfg().get("season", {}) as Dictionary).get(season.to_lower(), 0))
	for c: Variant in crises:
		bp += float((cfg().get("crisis", {}) as Dictionary).get(String(c), 0))
	return maxi(1, roundi(worth(parts(hid)) * bp / 10000.0))


## A loan of her: {pledge, day, days} in copper and days. `known`: how well the keeper knows him.
static func terms(hid: String, known: int) -> Dictionary:
	var w := worth(parts(hid))
	return {"pledge": 0 if known >= int(hire("friend")) else roundi(w * hire("pledge")), "day": maxi(int(hire("least_day_cp")), roundi(w * hire("day"))), "days": int(hire("days"))}


# ------------------------------------------------------------------ a hamlet's one old mare

## The mare of a hamlet on `day`: {hid, price, parts (somebody would let her go), line (a number for the words)}, {} where there is none.
static func old_mare(t: Dictionary, day: int) -> Dictionary:
	var seed := int(t.get("seed", 1))
	var ent := int(t.get("ent", 0))
	var stay := maxi(1, int(field("stay_days")))
	var g := floori(float(day + int(_f01(seed, ent, 120, 0) * stay)) / stay)
	if _f01(seed, ent, 121, 0) >= field("has"):
		return {}
	var ages: Array = (cfg().get("hamlet", {}) as Dictionary).get("age", [15, 20])
	# The mare stays; only whether they would part with her turns with the weeks.
	var hid := make_id(_breed(seed, ent, 122, 0, t), COATS[mini(int(_f01(seed, ent, 124, 0) * COATS.size()), COATS.size() - 1)], int(_f01(seed, ent, 125, 0) * 16.0),
		_fault_of(seed, ent, 126, 0), int(ages[0]) + int(_f01(seed, ent, 127, 0) * (int(ages[1]) - int(ages[0]) + 1)), whence(ent, 99, 0))
	return {"hid": hid, "price": price(seed, ent, hid, String(t.get("season", "")), t.get("crises", []) as Array),
		"parts": _f01(seed, ent, 128, g) < field("parts") or "famine" in (t.get("crises", []) as Array), "line": int(_f01(seed, ent, 129, g) * 997.0)}
