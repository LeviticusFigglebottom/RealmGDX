class_name RoadWeather
extends RefCounted
## Cloud WE: the meetings on the road that the weather makes, and who knows him again after them (docs/cloud/we/between.md). Pure rules over the
## data (data/surfacing/road_weather.json) and the slot's record; ValleyWayMeets reads the sky and the ground and offers them to WildEncounters.
##
##   which   a kind's `sky` names what must be so out there (one of them is enough): rain, storm, mud, river, fog, cold, night, ice
##   few     `per_day` of them in a day, each kind once and then not for `rest_days`, each time with another scene; they take the place of an ordinary meeting, so the road is no fuller
##   after   a choice's `bond` keeps a name: helped, wronged or shared. Whoever was helped or wronged may stand on the road again some days later,
##           once, in fair weather, to thank him or to have it back; `settles` ends it
## Record: the slot's `way` in WildEncounterLog: {day, met: [kinds of that day], came: {kind: the day it came last}, times: {kind: how often}, bonds: [{id, name, who, how, kind, where, day, last}]}. Plain ints and
## texts; absent in older saves and before the first such meeting.

const DOC_PATH := "surfacing/road_weather.json"
const THANKS := "sky_thanks"
const GRUDGE := "sky_grudge"
const HELPED := "helped"
const WRONGED := "wronged"

static var _doc_cache: Dictionary = {}


static func doc() -> Dictionary:
	if _doc_cache.is_empty():
		var d: Variant = DataRoot.load_json(DOC_PATH)
		_doc_cache = d if d is Dictionary else {}
	return _doc_cache


static func num(key: String) -> float:
	return float((doc().get("pacing", {}) as Dictionary).get(key, 0.0))


static func span(key: String) -> Vector2:
	var a: Array = (doc().get("pacing", {}) as Dictionary).get(key, [0.0, 0.0])
	return Vector2(float(a[0]), float(a[1]))


static func is_own(kind: String) -> bool:
	return (doc().get("kinds", {}) as Dictionary).has(kind)


## The kinds this sky (name -> bool) brings, sorted; without those who come again.
static func fitting(sky: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var kinds: Dictionary = doc().get("kinds", {})
	for k: String in kinds:
		if (kinds[k]["sky"] as Array).any(func(s: String) -> bool: return bool(sky.get(s, false))):
			out.append(k)
	out.sort()
	return out


## The road's own quiet stretch (`q`: WildEncounterDirector.quiet_bounds) is `quiet_s` of play and `quiet_m` for these, and a town just left holds
## them back no longer: `view` is what the director reads its stretch from.
static func shorten(view: Dictionary, q: Dictionary) -> void:
	view["hold_until_s"] = 0.0
	view["last_play_s"] = float(view["last_play_s"]) - maxf(0.0, float(q["play_s"]) - num("quiet_s"))
	view["last_m"] = float(view["last_m"]) - maxf(0.0, float(q["m"]) - num("quiet_m"))


# ------------------------------------------------------------------ the slot's record

static func blank() -> Dictionary:
	return {"day": -1, "met": [], "bonds": [], "came": {}, "times": {}}


static func record(st: Dictionary) -> Dictionary:
	if not (st.get("way") is Dictionary):
		st["way"] = blank()
	return st["way"]


## The record of a save, whole or none: what is no record of ours is dropped, a row that is none of ours too.
static func unpack(v: Variant) -> Dictionary:
	var out := blank()
	if v is Dictionary:
		out["day"] = int((v as Dictionary).get("day", -1))
		if v.get("met") is Array:
			out["met"] = (v["met"] as Array).filter(func(k: Variant) -> bool: return k is String and is_own(k))
		for part: String in ["came", "times"]:
			if v.get(part) is Dictionary:
				for k: Variant in v[part]:
					if is_own(String(k)) and v[part][k] is int:
						out[part][String(k)] = v[part][k]
		if v.get("bonds") is Array:
			for b: Variant in v["bonds"]:
				if b is Dictionary and b.has_all(["id", "name", "who", "how", "kind", "where", "day", "last"]):
					(out["bonds"] as Array).append(b)
	return out


## May `kind` still come on `day`?
static func may_come(st: Dictionary, kind: String, day: int) -> bool:
	if not (st.get("way") is Dictionary):
		return true
	var w: Dictionary = st["way"]
	var last := int((w["came"] as Dictionary).get(kind, -1000))
	if last < day and day - last < int(num("rest_days")) and not kind in [THANKS, GRUDGE]:
		return false
	if int(w["day"]) != day:
		return true
	var met: Array = w["met"]
	return met.size() < int(num("per_day")) and not met.has(kind)


## `kind` stands on the road.
static func placed(st: Dictionary, kind: String, day: int) -> void:
	var w := record(st)
	if int(w["day"]) != day:
		w["day"] = day
		w["met"] = []
	(w["met"] as Array).append(kind)
	(w["came"] as Dictionary)[kind] = day
	(w["times"] as Dictionary)[kind] = int((w["times"] as Dictionary).get(kind, 0)) + 1


## How often `kind` has stood on this slot's road: which of its scenes is next.
static func times(st: Dictionary, kind: String) -> int:
	return int((st["way"]["times"] as Dictionary).get(kind, 0)) if st.get("way") is Dictionary else 0


## Somebody will know him again.
static func bind(st: Dictionary, e: Dictionary, how: String, day: int) -> void:
	var v: Dictionary = e["vars"]
	var bonds: Array = record(st)["bonds"]
	bonds.append({"id": int(e["id"]), "name": String(v.get("name", "")), "who": String(v.get("who", "")), "how": how, "kind": String(e["kind"]),
		"where": String(v.get("road", "")), "day": day, "last": day})
	while bonds.size() > int(num("bonds_cap")):
		bonds.pop_front()


## Whoever may stand on the road again on `day`: the oldest of them, {} for nobody.
static func again(st: Dictionary, day: int) -> Dictionary:
	if not (st.get("way") is Dictionary):
		return {}
	var days := span("again_days")
	for b: Dictionary in st["way"]["bonds"]:
		var ago := day - int(b["day"])
		if String(b["how"]) in [HELPED, WRONGED] and ago >= int(days.x) and ago <= int(days.y) and int(b["last"]) < day:
			return b
	return {}


static func bond(st: Dictionary, id: int) -> Dictionary:
	if st.get("way") is Dictionary:
		for b: Dictionary in st["way"]["bonds"]:
			if int(b["id"]) == id:
				return b
	return {}


## It is even between them.
static func settle(st: Dictionary, id: int) -> void:
	var b := bond(st, id)
	if not b.is_empty():
		b["how"] = "even"


## What they say it was ("My cart was in to the axle on the highroad.").
static func deed_words(b: Dictionary) -> String:
	return String(((doc().get("deeds", {}) as Dictionary).get(String(b["kind"]), {}) as Dictionary).get(String(b["how"]), "")).replace("{where}", String(b["where"]))


# ------------------------------------------------------------------ what a choice asks for

## Whether the slot has what `need` asks beyond money: a measure of `goods`, his horse under him (`mounted`).
static func has_needs(lv: Node, slot: int, need: Dictionary) -> bool:
	var s := lv.get(&"session") as ValleySession
	if need.has("goods"):
		var inv: Dictionary = s.surfaces.player_state(slot).get("inventory", {}) if s != null and s.surfaces != null and s.surfaces.has_player(slot) else {}
		if int(inv.get(StringName(String(need["goods"])), 0)) < 1:
			return false
	if bool(need.get("mounted", false)):
		var m := ValleyMounts.of(lv)
		return m != null and m.is_mounted(slot)
	return true
