class_name PlaceCharacter
extends RefCounted
## Cloud CT (the lead's order of 30 December, docs/cloud/ct/UNLIKE.md): what makes THIS place unlike the last one of its size, pure. Six
## things, all of them there already, read and never replaced: its niche (TownNiches, on the record), its form (VillageShape or the
## pattern it was laid by), its landmark (TownPride's thing on the square), one custom of its people (towns/characters.json, kept live by
## parts/town_character.gd), one person (a keeper there and the quirk they have in talk, HamletPeople.quirk_of) and one sight (the
## nearest place of the country, ValleyPlaces). Here the repeats are settled: no two places of a country have one landmark, custom, trait
## or sight, and no two of a size have niche and form alike. One sentence is made of it (line).
## The places are gone through by their settlement's number, so that whoever asks first changes nothing. What a journey had is kept
## (`kept`, TownCharacter.kept): only what is no longer there is chosen anew. Nothing here moves a house, a road or a person.
## RNG: RealmRng STREAM_TWN_LIFE, keys 0x7B40.. (this file's own).

const SUB := "towns/characters.json"
const SLOTS: Array[String] = ["niche", "form", "landmark", "custom", "trait", "sight"]
const K_CUSTOM := 0x7B40
const K_WHO := 0x7B41

## Planted faults (tests): "alike" asks nobody what is taken; "bare" gives no place a custom; "far" asks
## nobody where they live.
static var planted := ""


static func doc() -> Dictionary:
	return ThemeData.int_table(SUB)


static func word(key: String, args: Dictionary = {}) -> String:
	return TownModel.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


static func rule(key: String) -> float:
	return float((doc().get("rules", {}) as Dictionary).get(key, 0.0))


static func custom_row(id: String) -> Dictionary:
	for r: Dictionary in doc().get("customs", []):
		if String(r["id"]) == id:
			return r
	return {}


## The six things for each of `places`: [{sid, rec (the settlement's record), town (TownLife's, decorated by TownIdentity), businesses,
## cast}]. `wild`: the country's places [{id, poi, title, pos: Vector2}]. `seed_v` the world's, `design_seed` the design's (its people's).
## {sid: {tier, niche, form, middle, landmark, custom, who, key, house, trait, sight, sight_title, dir}}; "" where a thing is not to be had.
static func compose(places: Array, wild: Array, seed_v: int, design_seed: int, kept: Dictionary = {}) -> Dictionary:
	var out := {}
	var order := places.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["sid"]).naturalnocasecmp_to(String(b["sid"])) < 0)
	var used := {"looks": {}, "custom": {}, "trait": {}, "sight": {}, "poi": {}}
	for p: Dictionary in order:
		out[p["sid"]] = _look(p, used)
	# First what was kept, for everybody, so that nobody takes what is another's.
	for p2: Dictionary in order:
		_keep(p2, wild, design_seed, out[p2["sid"]], kept.get(p2["sid"], {}), used)
	for p3: Dictionary in order:
		var c: Dictionary = out[p3["sid"]]
		if c["custom"] == "":
			_custom(p3, seed_v, c, used)
		if c["trait"] == "":
			_who(p3, seed_v, design_seed, c, used)
		if c["sight"] == "":
			_sight(p3, wild, c, used)
	return out


# ------------------------------------------------------------------ niche, form, landmark: as the place was laid

static func _look(p: Dictionary, used: Dictionary) -> Dictionary:
	var rec: Dictionary = p["rec"]
	var tier := String((p["town"] as Dictionary).get("tier", rec.get("tier", "hamlet")))
	var c := {"tier": tier, "niche": String(rec.get("niche", "")), "form": form_of(rec), "middle": "", "landmark": String(((p["town"] as Dictionary).get("identity", {}) as Dictionary).get("pride", "")),
		"custom": "", "who": "", "key": "", "house": "", "trait": "", "sight": "", "poi": "", "sight_title": "", "dir": ""}
	# The same trade in the same shape as one before it: something that stands in its middle, and not in the other's, tells them apart.
	var rivals: Array = (used["looks"] as Dictionary).get_or_add("%s|%s|%s" % [size_of(tier), c["niche"], c["form"]], [])
	var mine := marks_of(rec)
	if not rivals.is_empty() and planted != "alike":
		for m: String in mine:
			if c["middle"] == "" and not rivals.any(func(o: Array) -> bool: return o.has(m)):
				c["middle"] = m
	rivals.append(mine)
	return c


static func size_of(tier: String) -> String:
	return String((doc().get("sizes", {}) as Dictionary).get(tier, tier))


## The shape a village was given, else the net its streets were drawn in, else (a place of the older planner) the pattern it was laid by;
## "" where the table has no words for it.
static func form_of(rec: Dictionary) -> String:
	var f := String(rec.get("shape", ""))
	if f == "":
		f = String(rec.get("net" if String(rec.get("net", "")) != "" else "pattern", ""))
	return f if (doc().get("forms", {}) as Dictionary).has(f) else ""


## What of the table's `middles` this place has, in the table's order: a wall round it, a thing on its square.
static func marks_of(rec: Dictionary) -> Array:
	var have := {}
	for pc: Dictionary in rec.get("centre_pieces", []):
		have[String(pc["type"])] = true
	if rec.has("walls") and rec["walls"] != null and not rec["walls"].is_empty():
		have["walls"] = true
	return (doc().get("middles", {}) as Dictionary).keys().filter(func(k: String) -> bool: return have.has(k))


# ------------------------------------------------------------------ what a journey had

static func _keep(p: Dictionary, wild: Array, design_seed: int, c: Dictionary, had: Dictionary, used: Dictionary) -> void:
	var row := custom_row(String(had.get("custom", "")))
	if not row.is_empty() and can(row, p["rec"]) and not (used["custom"] as Dictionary).has(row["id"]):
		_take(c, used, "custom", String(row["id"]))
	if String(had.get("who", "")) != "":
		for q: Dictionary in people(p, design_seed):
			if q["name"] == had["who"] and c["trait"] == "" and not (used["trait"] as Dictionary).has(q["trait"]):
				_person(c, q, used)
	if String(had.get("sight", "")) != "":
		for w: Dictionary in wild:
			if String(w["id"]) == String(had["sight"]) and c["sight"] == "" and not (used["poi"] as Dictionary).has(w["poi"]):
				_place(p, c, w, used)


static func _take(c: Dictionary, used: Dictionary, slot: String, v: String) -> void:
	c[slot] = v
	if planted != "alike":
		used[slot][v] = true


# ------------------------------------------------------------------ the custom

## Whether a place like `rec` can keep it.
static func can(row: Dictionary, rec: Dictionary) -> bool:
	return not bool(row.get("needs_piece", false)) or not piece(row, rec).is_empty()


## The piece of the square they gather at, {} for its middle.
static func piece(row: Dictionary, rec: Dictionary) -> Dictionary:
	for t: Variant in row.get("at", []):
		for pc: Dictionary in rec.get("centre_pieces", []):
			if String(pc["type"]) == String(t):
				return pc
	return {}


static func _custom(p: Dictionary, seed_v: int, c: Dictionary, used: Dictionary) -> void:
	if planted == "bare":
		return
	var best := ""
	var most := -1.0
	for row: Dictionary in doc().get("customs", []):
		if (used["custom"] as Dictionary).has(row["id"]) or not can(row, p["rec"]):
			continue
		var f := RealmRng.draw_f01(seed_v, int((p["town"] as Dictionary).get("entity", 0)), RealmRng.STREAM_TWN_LIFE, K_CUSTOM, String(row["id"]).hash() & 0xFFFF) if planted != "alike" else 0.0
		if f > most:
			most = f
			best = String(row["id"])
	if best != "":
		_take(c, used, "custom", best)


## Who keeps it: at most `crowd` residents of the cast who mind no house of business and live within `close_m` of where they come together
## (the clock runs on while they walk: from the edge of a city nobody is there within the hour), whoever has work elsewhere, and the
## children, after the others; no keeper ever. The same ones every day.
static func keepers_of(row: Dictionary, p: Dictionary, seed_v: int) -> Array:
	var busy := {}                            # name -> does he keep the house, or lend a hand there
	for b: Dictionary in p["businesses"]:
		for s: Variant in b.get("staff", []):
			busy.get_or_add(String((s as Dictionary).get("name", "")), false)
		busy[String(b.get("keeper", ""))] = true
	var at := spot(row, p["rec"])
	var homes := {}
	for hb: Dictionary in p["rec"].get("buildings", []):
		homes[String(hb["id"])] = (hb.get("door", hb["pos"]) as Vector2).distance_to(at)
	var free: Array = []
	var hands: Array = []
	for r: Dictionary in (p["cast"] as Dictionary).get("residents", []):
		var n := String(r["name"])
		if not String(r.get("age_band", "")) in (row["who"] as Array) or r.has("watch") or r.has("visitor") or bool(busy.get(n, false)):
			continue
		var far := float(homes.get(String(r.get("home", "")), 999.0)) + (rule("works_m") if String(r.get("work", "")) != "" or String(r["age_band"]) == "child" else 0.0)
		(hands if busy.has(n) else free).append([int(far / 10.0) if planted != "far" else -int(far / 10.0), int(RealmRng.hash_string("custom|%d|%s" % [seed_v, r["id"]]) & 0x7fffffff), String(r["id"])])
	free.sort()
	hands.sort()
	var close := func(x: Array) -> bool: return int(x[0]) * 10 < int(rule("close_m"))
	var out: Array = free.filter(close).slice(0, int(rule("crowd")))
	if out.size() < int(rule("few")):              # a small place where nearly everybody serves a house, or a long one: the hands who live near come
		out.append_array(hands.filter(close).slice(0, int(rule("few")) - out.size()))
	for x: Array in free + hands.slice(0, int(rule("few"))):
		if out.size() < int(rule("few")) and not out.has(x):
			out.append(x)
	return out.map(func(x: Array) -> String: return x[2])


## Their hour as SettlementCrowd.keep_customs takes it: {resident id: [[from, until, kind, id]]}.
static func hours_of(row: Dictionary, p: Dictionary, seed_v: int) -> Dictionary:
	var out := {}
	var pc := piece(row, p["rec"])
	var at: Array = ["centre", String(pc["type"])] if not pc.is_empty() and not bool(row.get("rite", false)) else ["rite", ""]
	for id: String in keepers_of(row, p, seed_v):
		out[id] = [[int(row["hour"]), int(row["hour"]) + int(rule("hours")), at[0], at[1]]]
	return out


## Where they stand together, for the key.
static func spot(row: Dictionary, rec: Dictionary) -> Vector2:
	var pc := piece(row, rec)
	return pc["pos"] if not pc.is_empty() and not bool(row.get("rite", false)) else rec["pos"]


# ------------------------------------------------------------------ the person

## The keepers of the place who live there, each with their quirk: [{name, key, house, trait}], the first houses first.
static func people(p: Dictionary, design_seed: int) -> Array:
	var out: Array = []
	var by := {}
	for r: Dictionary in (p["cast"] as Dictionary).get("residents", []):
		if not by.has(String(r["name"])):
			by[String(r["name"])] = r
	var seen := {}
	for b: Dictionary in p["businesses"]:
		var n := String(b.get("keeper", ""))
		if not by.has(n) or seen.has(n):
			continue
		seen[n] = true
		var r2: Dictionary = by[n]
		var q := HamletPeople.quirk_of(SettlementTalk.people_seed(design_seed, String(p["rec"]["id"])), String(r2["id"]), String(r2.get("age_band", "adult")))
		if (doc().get("traits", {}) as Dictionary).has(q):
			out.append({"name": n, "key": String(r2["id"]), "house": String(b["name"]), "trait": q})
	return out


static func _who(p: Dictionary, seed_v: int, design_seed: int, c: Dictionary, used: Dictionary) -> void:
	var best := {}
	var least := 1 << 62
	for q: Dictionary in people(p, design_seed):
		var h := int(RealmRng.hash_string("who|%d|%s|%d" % [seed_v, q["key"], K_WHO]) & 0x7fffffff)
		if not (used["trait"] as Dictionary).has(q["trait"]) and h < least:
			least = h
			best = q
	if not best.is_empty():
		_person(c, best, used)


static func _person(c: Dictionary, q: Dictionary, used: Dictionary) -> void:
	_take(c, used, "trait", String(q["trait"]))
	c["who"] = q["name"]
	c["key"] = q["key"]
	c["house"] = q["house"]


# ------------------------------------------------------------------ the sight

static func _sight(p: Dictionary, wild: Array, c: Dictionary, used: Dictionary) -> void:
	var at: Vector2 = p["rec"]["pos"]
	var not_these: Array = doc().get("sight_not", [])
	var best := {}
	var least := rule("near_m")
	for w: Dictionary in wild:
		var d := (w["pos"] as Vector2).distance_to(at)
		if d < least and not not_these.has(String(w["poi"])) and not (used["poi"] as Dictionary).has(w["poi"]):
			least = d
			best = w
	if not best.is_empty():
		_place(p, c, best, used)


static func _place(p: Dictionary, c: Dictionary, w: Dictionary, used: Dictionary) -> void:
	_take(c, used, "sight", String(w["id"]))
	if planted != "alike":
		used["poi"][w["poi"]] = true                       # two hillforts are one sight to who is told of them
	c["poi"] = w["poi"]
	c["sight_title"] = w["title"]
	c["dir"] = SettlementVoice._dir((w["pos"] as Vector2) - (p["rec"]["pos"] as Vector2))


# ------------------------------------------------------------------ in words

## The one sentence of a place, "" where it has no headline of its own to say it with.
static func line(c: Dictionary, town: Dictionary) -> String:
	var known := String((town.get("identity", {}) as Dictionary).get("headline", ""))
	if c.is_empty() or known == "" or String(c["niche"]) == "":
		return ""
	var d := doc()
	var label := TownNiches.label(String(c["niche"]), String(c["tier"]))
	var form := String((d["forms"] as Dictionary).get(c["form"], ""))
	if String(c["middle"]) != "":
		form += (" " if form != "" else "") + String((d["middles"] as Dictionary).get(c["middle"], ""))
	var parts: Array = []
	var row := custom_row(String(c["custom"]))
	if not row.is_empty():
		parts.append(String(row["clause"]))
	if String(c["trait"]) != "":
		parts.append(word("person", {"who": c["who"], "house": SettlementVoice._the(String(c["house"])), "trait": (d["traits"] as Dictionary)[c["trait"]]}))
	if String(c["sight"]) != "":
		parts.append(word("sight", {"title": c["sight_title"], "dir": c["dir"]}))
	var told := ", ".join(PackedStringArray(parts.slice(0, -1)))
	told = told + word("and") + String(parts[-1]) if parts.size() > 1 else ("" if parts.is_empty() else String(parts[0]))
	return word("sentence" if told != "" else "sentence_short", {"town": town.get("name", ""), "a": word("an") if label.left(1).to_lower() in ["a", "e", "i", "o", "u"] else word("a"), "niche": label,
		"form": (" " + form if form != "" else "").strip_edges(), "known": known, "told": told})


## Where two places of a country are alike, or have nothing: [[what, sid, other sid], ...]. For the checker and the table.
static func faults(all: Dictionary) -> Array:
	var out: Array = []
	var sids := all.keys()
	sids.sort()
	for i in sids.size():
		var a: Dictionary = all[sids[i]]
		for s: String in SLOTS:
			if String(a[s]) == "":
				out.append(["no " + s, sids[i], ""])
		for j in range(i + 1, sids.size()):
			var b: Dictionary = all[sids[j]]
			for s2: String in ["landmark", "custom", "trait", "poi"]:
				if String(a[s2]) != "" and a[s2] == b[s2]:
					out.append(["one " + s2, sids[i], sids[j]])
			if size_of(a["tier"]) == size_of(b["tier"]) and a["niche"] == b["niche"] and a["form"] == b["form"] and a["middle"] == b["middle"]:
				out.append(["one niche and form", sids[i], sids[j]])
	return out
