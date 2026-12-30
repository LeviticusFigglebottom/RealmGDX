class_name LandDead
extends RefCounted
## Whoever of the country's hamlets, villages and towns has been killed (cloud U, docs/cloud/u/KILLING.md): the book of their dead.
## What TownLives is for Belorgard, for people who are cast anew from the country's plan each time a journey is opened
## (SettlementPeople.cast): without this book they would stand in the street again after a load.
##
## The GameSession subsystem `land_dead` (CRIM, shared by all slots; canonical JSON, all numbers as they are, ids of the Chronicle as text):
##   fallen  {key: {name, pos, yaw, day, searched}}   who still lies where they fell (the shape of TownLives' own `lives.fallen`: TownDead reads it)
##   dead    {key: {...}}                             whose place is empty: the post waits for its heir (heir_day) or for nobody (-1)
##   heirs   {key: {of, name, sex, age, gen}}         who has the place, the post and the KEY of the dead `of` now
##   graves  [{rec, sid, name, sex, age, day, culture, key, at}]     at: the plot
##   hurt    {key: day}                               who got away wounded keeps to the house until that day
##   road    {...}                                    whoever was met on the road (RoadDead; only when there is something in it)
##
## A row of the cast is only touched when it still bears the name that was written down: the Chronicle's own people move the cast's numbers.
## advance() walks by the clock and gives the same whenever it is asked; every draw is RealmRng by key.

const SUB_NAME := "land_dead"
const META := &"land_dead"
const SCHEMA_VERSION := 1
const DAY := 1440
const LATE := "late_"
const E := preload("res://people/people_enums.gd")
const POSTS: Array[String] = ["innkeep"]

static var _doc := {}
static var planted_walks_again := false     # op_lint: static ok, tests only (test_land_dead LD3): nobody reads the book, as until 30 December
static var planted_no_heir := false         # op_lint: static ok, tests only (test_land_dead LD5)

var fallen: Dictionary = {}
var dead: Dictionary = {}
var heirs: Dictionary = {}
var graves: Array = []
var hurt: Dictionary = {}
var road := RoadDead.new()                  # the same for whoever was met on the road, in the same part of the save
var rev := 0                                # counts what has changed: whoever has dressed a cast by it looks again


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json("world/killing.json")
		_doc = v if v is Dictionary else {}
	return _doc


static func register(session: Object) -> LandDead:
	if session == null:
		return null
	var cur: LandDead = session.get_meta(META) as LandDead if session.has_meta(META) else null
	if cur == null:
		cur = LandDead.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> LandDead:
	return register(session)


## Before a save is read: one from before this book must not keep the dead of the journey left behind.
static func begin_load(session: Object) -> void:
	var b := register(session)
	if b != null:
		b._clear()


func _clear() -> void:
	fallen = {}
	dead = {}
	heirs = {}
	graves = []
	hurt = {}
	road.clear()
	rev += 1


# ------------------------------------------------------------------ who is not to be met

## {key: true} of the residents (rows of a cast) nobody can meet on `day`: dead with nobody in their place, or in bed with their wounds.
func gone_of(residents: Array, day: int) -> Dictionary:
	var out := {}
	if planted_walks_again or (dead.is_empty() and hurt.is_empty()):
		return out
	for r: Dictionary in residents:
		var key := String(r["id"])
		if is_dead(r) or int(hurt.get(key, -1)) > day:
			out[key] = true
	return out


## Is the one in row `r` dead, and nobody in their place yet?
func is_dead(r: Dictionary) -> bool:
	var d: Dictionary = dead.get(String(r["id"]), {})
	return not d.is_empty() and String(d["name"]) == String(r["name"]) and not planted_walks_again


# ------------------------------------------------------------------ a death, a wound

## Resident `r` (a row of the cast of place `rec`) has been killed at `tick`. `seen`: somebody saw it, so nobody has to find them first;
## `named`: and knows who did it. The body's own row in `fallen` is TownDead's.
func enter(rec: Dictionary, cast: Dictionary, r: Dictionary, tick: int, ev: int, seen: bool, named: bool) -> Dictionary:
	var key := String(r["id"])
	@warning_ignore("integer_division")
	var day := tick / DAY
	var d := {"rec": String(rec["id"]), "place": SettlementServices.place_name(rec), "sid": str(int(rec.get("settlement_id", 0))), "name": String(r["name"]), "sex": String(r.get("sex", "m")),
		"age": int(r.get("age", 35)), "role": String(r.get("role", "")), "work": String(r.get("work", "")), "culture": String(r.get("culture", "")),
		"day": day, "tick": tick, "ev": str(ev), "found": tick if seen else -1, "named": named, "buried": false, "gen": int((heirs.get(key, {}) as Dictionary).get("gen", 0)),
		"heir_day": heir_day(rec, cast, r, day)}
	dead[key] = d
	hurt.erase(key)
	rev += 1
	return d


## The day on which somebody has the post of `r`, -1 for never (they had none, or the place has nobody for it).
static func heir_day(rec: Dictionary, cast: Dictionary, r: Dictionary, day: int) -> int:
	if planted_no_heir or not has_post(cast, r):
		return -1
	var h: Dictionary = doc()["heirs"]
	var tier := String(rec.get("tier", "village"))
	var house: Array = (cast["residents"] as Array).filter(func(x: Dictionary) -> bool:
		return x != r and not x.has("visitor") and String(x.get("household", "")) == String(r.get("household", "?")) and int(x.get("age", 0)) >= 16)
	if String(r.get("role", "")) in POSTS and house.any(func(x: Dictionary) -> bool: return String(x.get("role", "")) == String(r["role"])):
		return day + int(h["keeper_days"])
	if tier in (h["kin_only"] as Array) and (not house.any(func(x: Dictionary) -> bool: return String(x.get("work", "")) == "") \
			or RealmRng.draw_f01(int(rec.get("settlement_id", 0)), AiData.key_id(String(r["id"])), RealmRng.STREAM_DEM_DEATH, 70, 0) >= float(h["learnt_p"])):
		return -1
	var wait: Array = (h["days"] as Dictionary).get(tier, [3, 6])
	return day + RealmRng.draw_int_range(int(rec.get("settlement_id", 0)), AiData.key_id(String(r["id"])), RealmRng.STREAM_DEM_DEATH, day, 71, int(wait[0]), int(wait[1]))


static func has_post(cast: Dictionary, r: Dictionary) -> bool:
	return String(r.get("work", "")) != "" or r.has("watch") or r.has("office") \
		or (cast.get("stalls", []) as Array).any(func(s: Dictionary) -> bool: return String(s.get("seller", "")) == String(r["id"]))


## They got away with their life, and nobody sees them for some days.
func wound(key: String, day: int) -> void:
	hurt[key] = day + int(doc()["hurt_days"])
	rev += 1


# ------------------------------------------------------------------ the days after

## What the clock has brought by `now`: found at first light, taken up in the morning, buried at noon, somebody in the empty place.
## `store`: the people's own store (the dead of its rows give their key back to whoever comes after them), null without one.
## Returns what happened: [{what: "found" | "taken" | "buried" | "heir", key, d}].
func advance(now: int, seed_v: int, store: Object = null) -> Array:
	var out: Array = []
	@warning_ignore("integer_division")
	var today := now / DAY
	for key: String in hurt.keys():
		if int(hurt[key]) <= today:
			hurt.erase(key)
			rev += 1
	var keys := dead.keys()
	keys.sort()
	for key: String in keys:
		var d: Dictionary = dead[key]
		var next := (int(d["day"]) + 1) * DAY
		var light := int(d["day"]) * DAY + int(doc()["found_h"]) * 60
		if light <= int(d["tick"]):
			light += DAY
		if int(d["found"]) < 0 and now >= light:
			d["found"] = light
			out.append({"what": "found", "key": key, "d": d})
		if fallen.has(key) and now >= next + int(doc()["taken_h"]) * 60:
			fallen.erase(key)
			out.append({"what": "taken", "key": key, "d": d})
		if not bool(d["buried"]) and now >= next + int(doc()["buried_h"]) * 60:
			d["buried"] = true
			_bury(key, d)
			out.append({"what": "buried", "key": key, "d": d})
		if int(d["heir_day"]) >= 0 and bool(d["buried"]) and now >= int(d["heir_day"]) * DAY + int(doc()["found_h"]) * 60:
			heirs[key] = _heir(key, d, seed_v)
			dead.erase(key)
			_give_key_back(store, key, int(d["gen"]))
			out.append({"what": "heir", "key": key, "d": d})
	if not out.is_empty():
		rev += 1
	return out


func _bury(key: String, d: Dictionary) -> void:
	var used := graves.filter(func(g: Dictionary) -> bool: return String(g["rec"]) == String(d["rec"])).map(func(g: Dictionary) -> int: return int(g["at"]))
	var at := 0
	while used.has(at):
		at += 1
	if at >= int(doc()["graves"]):                 # the oldest plot is used again
		for g: Dictionary in graves:
			if String(g["rec"]) == String(d["rec"]):
				at = int(g["at"])
				graves.erase(g)
				break
	graves.append({"at": at, "rec": d["rec"], "sid": d["sid"], "name": d["name"], "sex": d["sex"], "age": d["age"], "day": int(d["day"]) + 1, "culture": d["culture"], "key": key})


func _heir(key: String, d: Dictionary, seed_v: int) -> Dictionary:
	var h: Dictionary = doc()["heirs"]
	var gen := int(d["gen"]) + 1
	var eid := AiData.key_id(key)
	var sex := "f" if RealmRng.draw_f01(seed_v, eid, RealmRng.STREAM_DEM_DEATH, gen, 72) < 0.5 else "m"
	var kin := RealmRng.draw_f01(seed_v, eid, RealmRng.STREAM_DEM_DEATH, gen, 73) < float(h["kin_p"])
	var ent := (eid & 0xFFFFF) + 300000 + gen * 1009
	var first := SettlementPeople._name(String(d["culture"]), "given_f" if sex == "f" else "given_m", seed_v, ent)
	var last := String(d["name"]).get_slice(" ", 1) if kin and String(d["name"]).contains(" ") else SettlementPeople._name(String(d["culture"]), "family", seed_v, ent + 7)
	return {"of": d["name"], "name": ("%s %s" % [first, last]).strip_edges(), "sex": sex, "age": RealmRng.draw_int_range(seed_v, eid, RealmRng.STREAM_DEM_DEATH, gen, 74, int(h["ages"][0]), int(h["ages"][1])),
		"gen": gen, "kin": kin}


## The dead one's row in the people's store keeps their name and what was done to them; the key is the heir's.
static func _give_key_back(store: Object, key: String, gen: int) -> void:
	var id := int(store.call(&"person_by_key", StringName(key))) if store != null else 0
	if id != 0:
		((store.get(&"extra") as Dictionary)[id] as Dictionary)["key"] = StringName("%s%d_%s" % [LATE, gen, key])
		store.call(&"_touch", "extra", id)


# ------------------------------------------------------------------ the cast

## Puts the heirs into the rows of a cast, and takes out whoever is none in this journey (one loaded from before). Returns the keys that changed.
func dress(residents: Array) -> Array:
	var out: Array = []
	for r: Dictionary in residents:
		var key := String(r["id"])
		var was: Dictionary = r.get("before", r)
		var h: Dictionary = heirs.get(key, {}) if not planted_walks_again else {}
		var mine := not h.is_empty() and (int(h["gen"]) > 1 or String(h["of"]) == String(was["name"]))
		if int(r.get("gen", 0)) == (int(h["gen"]) if mine else 0) and (not mine or String(r["name"]) == String(h["name"])):
			continue
		if not r.has("before"):
			r["before"] = {"name": r["name"], "sex": r["sex"], "age": r["age"], "age_band": r["age_band"]}
		for k: String in ["name", "sex", "age"]:
			r[k] = h[k] if mine else r["before"][k]
		r["age_band"] = "adult" if mine else String(r["before"]["age_band"])
		r["gen"] = int(h["gen"]) if mine else 0
		out.append(key)
	return out


## Why nobody serves at house `building` (or, "" , at the stall of `seller`) of the place with cast `cast`: everybody who kept it is dead. "" when
## somebody does.
func shut_line(cast: Dictionary, building: String, seller := "") -> String:
	if dead.is_empty():
		return ""
	var last := {}
	for r: Dictionary in cast["residents"]:
		if String(r["id"]) == seller if building == "" else String(r.get("work", "")) == building or String(r.get("home", "")) == building and String(r.get("role", "")) in POSTS:
			if not is_dead(r):
				return ""
			last = r
	if last.is_empty():
		return ""
	return line("shut_for_good" if int((dead[String(last["id"])] as Dictionary)["heir_day"]) < 0 else "shut", {"name": last["name"]})


## Those of place `sid` who are mourned at `now`: found, and buried today or not yet. In the form TownCity.dead_of gives the Chronicle's: [{event, text}].
func mourned(sid: int, now: int) -> Array:
	var out: Array = []
	@warning_ignore("integer_division")
	var today := now / DAY
	for key: String in dead:
		var d: Dictionary = dead[key]
		if String(d["sid"]) == str(sid) and int(d["found"]) >= 0 and today >= int(d["day"]) and today <= int(d["day"]) + 1:
			out.append({"event": -(AiData.key_id(key) & 0x7FFFFFFF) - 1, "text": line("mourned_named" if bool(d["named"]) else "mourned", {"name": d["name"]})})
	return out


static func line(key: String, with := {}) -> String:
	return preload("res://ui/kit/screen_words.gd").w("valley.land_dead." + key, with)


# ------------------------------------------------------------------ GameSession subsystem (CRIM, shared)

func save_chunk_tag() -> String:
	return "CRIM"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(_s: int) -> void:
	pass


func save_shared_dict() -> Dictionary:
	var out := {"schema_version": SCHEMA_VERSION, "fallen": fallen.duplicate(true), "dead": dead.duplicate(true), "heirs": heirs.duplicate(true),
		"graves": graves.duplicate(true), "hurt": hurt.duplicate()}
	if not road.is_empty():
		out["road"] = road.to_save()
	return out


func load_shared_dict(v: Variant) -> Dictionary:
	_clear()
	if not (v is Dictionary) or int((v as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "CRIM.land_dead: bad schema"}
	var src: Dictionary = v
	for key: Variant in _part(src, "fallen"):
		var f: Variant = src["fallen"][key]
		if f is Dictionary and (f as Dictionary).get("pos") is Array and (f["pos"] as Array).size() == 3:
			fallen[String(key)] = {"name": String(f.get("name", "")), "pos": [float(f["pos"][0]), float(f["pos"][1]), float(f["pos"][2])], "yaw": float(f.get("yaw", 0.0)),
				"day": int(f.get("day", 0)), "searched": bool(f.get("searched", false))}
	for key: Variant in _part(src, "dead"):
		var d: Variant = src["dead"][key]
		if d is Dictionary and (d as Dictionary).has("name") and (d as Dictionary).has("tick"):
			var row := {}
			for k: String in ["rec", "place", "sid", "name", "sex", "role", "work", "culture", "ev"]:
				row[k] = String(d.get(k, ""))
			for k: String in ["age", "day", "tick", "found", "gen", "heir_day"]:
				row[k] = int(d.get(k, -1))
			for k: String in ["named", "buried"]:
				row[k] = bool(d.get(k, false))
			dead[String(key)] = row
	for key: Variant in _part(src, "heirs"):
		var h: Variant = src["heirs"][key]
		if h is Dictionary and String((h as Dictionary).get("name", "")) != "":
			heirs[String(key)] = {"of": String(h.get("of", "")), "name": String(h["name"]), "sex": String(h.get("sex", "m")), "age": int(h.get("age", 30)), "gen": maxi(1, int(h.get("gen", 1))), "kin": bool(h.get("kin", false))}
	for g: Variant in (src.get("graves", []) as Array if src.get("graves") is Array else []):
		if g is Dictionary and String((g as Dictionary).get("name", "")) != "":
			graves.append({"at": maxi(0, int(g.get("at", 0))), "rec": String(g.get("rec", "")), "sid": String(g.get("sid", "0")), "name": String(g["name"]), "sex": String(g.get("sex", "m")), "age": int(g.get("age", 0)),
				"day": int(g.get("day", 0)), "culture": String(g.get("culture", "")), "key": String(g.get("key", ""))})
	for key: Variant in _part(src, "hurt"):
		hurt[String(key)] = int(src["hurt"][key])
	road.from_save(_part(src, "road"))
	return {"ok": true, "error": ""}


static func _part(d: Dictionary, k: String) -> Dictionary:
	return d[k] if d.get(k) is Dictionary else {}


func to_dict(_s: int = -1) -> Dictionary:
	return {}


func from_dict(_s: Variant, _d: Variant = null) -> Dictionary:
	return {"ok": true, "error": ""}
