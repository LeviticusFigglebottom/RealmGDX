extends RefCounted
## What one player slot knows of the country's wild places, as rows for the map and the compass, and no more than that:
##   heard  somebody spoke of it: a round of land it lies in, never the spot; a signpost or a bought map gives the spot
##   seen   he has found it (WildPlacesStore: discovered)
##   been   he has stood there (MapKnowledge `been`)
##   hint   its ground is on his chart and he has not looked at what stands there: a question mark without a name
## What none of these is true of is not in the rows at all.
##
## A row: {id, key, kind "wild", poi, family, state, at, area (metres, 0 a spot), name, known, rank, crisis, peril, said: [{words, who, open}]}.

const PlaceSign := preload("res://ui/map/place_sign.gd")
const AREA_M := 110.0                  # a rumour's round out in the country, and in Belorgard's own valley
const AREA_HOME_M := 60.0
const SHIFT := 0.72                    # of the round: how far its middle may lie from the place, so that the place is always in it
const HOME_M := 256.0
const STREAM := RealmRng.STREAM_WG_POI
const ENTITY := 0x4D4152               # "MAR"
const NEST_FAMILY := "nest"
const COMPASS_MAX := 3
const COMPASS_M := 400.0
const COMPASS_HERE_M := 12.0           # nearer than this he is there
const COMPASS_APART := 0.16            # radians: two signs of the ribbon side by side
const BEEN_WITHIN_M := 2.0             # beyond a place's own reach


## A whole number for a place's key: the same on every reading and after every load.
static func id_of(key: String) -> int:
	return (RealmRng.hash_string(key) & 0x3FFFFFFF) | 0x40000000


## The round of land a rumour marks: its middle is drawn by the world's seed and the place, so asking twice tells nothing new.
static func area_of(world_seed: int, subject: String, at: Vector2) -> Dictionary:
	var r := AREA_HOME_M if maxf(absf(at.x), absf(at.y)) < HOME_M else AREA_M
	var n := RealmRng.hash_string(subject) & 0x7FFFFFFF
	var way := RealmRng.draw_f01(world_seed, n, STREAM, ENTITY, 0) * TAU
	var far := sqrt(RealmRng.draw_f01(world_seed, n, STREAM, ENTITY, 1)) * SHIFT * r
	return {"at": at + Vector2.from_angle(way) * far, "r": r}


static func provider(lv: Node) -> ValleyPlaces:
	return ValleyRumours._provider(lv, ValleyPlaces.PROVIDER) as ValleyPlaces


## place id -> {poi, family, title, line, at} of every place, nest and hunting ground of this plan. Read once a plan.
static func _all(pl: ValleyPlaces) -> Dictionary:
	if not pl.has_meta(&"places_told") or int(pl.get_meta(&"places_told")[0]) != pl.plan_count:
		var all := {}
		for p: Dictionary in pl.plan_list:
			all[String(p["id"])] = _about(pl, p, {})
		for n: Dictionary in pl.nest_list:
			all[String(n["id"])] = _about(pl, {}, n)
		pl.set_meta(&"places_told", [pl.plan_count, all])
	return pl.get_meta(&"places_told")[1]


## Where every wild place lies, known to him or not: for the chart's lettering alone, never shown.
static func spots(lv: Node) -> PackedVector2Array:
	var pl := provider(lv)
	if pl == null:
		return PackedVector2Array()
	pl.ensure_plan(lv)
	var out := PackedVector2Array()
	for a: Dictionary in _all(pl).values():
		out.append(a["at"])
	return out


static func _about(pl: ValleyPlaces, p: Dictionary, n: Dictionary) -> Dictionary:
	if not p.is_empty():
		var poi := String(p["poi"])
		var e: Dictionary = pl.wp.places.get(poi, {})
		return {"poi": poi, "family": _family(poi, e), "title": String(e.get("title", poi)), "line": String(e.get("line", "")), "at": Vector2(p["pos"].x, p["pos"].z)}
	var id := String(n["id"])
	var v: Dictionary = pl._nwords(id)["vars"]
	return {"poi": "wolf_den" if id.contains("den") else "", "family": NEST_FAMILY, "title": String(v["name"]), "line": String(v["sign"]), "at": Vector2(n["pos"].x, n["pos"].z)}


static func _family(poi: String, e: Dictionary) -> String:
	var t := String(e.get("template", ""))
	if (ThemeData.table(PlaceSign.TABLE)["families"] as Dictionary).has(t):
		return t
	return "work" if poi.begins_with("site:") else "wonder"


static func rows(lv: Node, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pl := provider(lv)
	var s: Object = lv.get(&"session")
	if pl == null or s == null:
		return out
	pl.ensure_plan(lv)
	var mk := MapKnowledge.of(s)
	var st := pl.store(lv)
	var found: Dictionary = st.slot(slot)["discovered"] if st != null else {}
	var been: Dictionary = mk.slot(slot)["been"]
	var said := _said(lv, slot, mk)
	var all := _all(pl)
	for id: String in all:
		var a: Dictionary = all[id]
		var at: Vector2 = a["at"]
		var talk: Array = said.get(id, [])
		said.erase(id)
		var row := {"id": id_of(id), "key": id, "kind": "wild", "poi": a["poi"], "family": a["family"], "at": at, "area": 0.0, "name": WildPlaces.cap(String(a["title"])),
			"known": true, "rank": 3, "crisis": false, "peril": false, "said": talk, "line": a["line"]}
		if been.has(id):
			row["state"] = "been"
		elif found.has(id):
			row["state"] = "seen"
		elif not talk.is_empty():
			_heard(row, talk, _seed(lv), id)
		elif mk.is_revealed(slot, at.x, at.y):
			row.merge({"state": "hint", "known": false, "name": "", "line": "", "rank": 5}, true)
		else:
			continue
		out.append(row)
	for id: String in said:                         # what is spoken of and has no card: a lair, a thing that happened on a road
		var talk: Array = said[id]
		if talk.any(func(t: Dictionary) -> bool: return bool(t["open"])):
			var row := {"id": id_of(id), "key": id, "kind": "wild", "poi": "", "family": "camp" if id.begins_with("villain") else ("battle" if id.begins_with("heard") else ("entrance" if id.begins_with("chart:") else "work")), "at": talk[0]["at"], "area": 0.0,
				"name": WildPlaces.cap(String(talk[0]["name"])), "known": true, "rank": 3, "crisis": false, "peril": false, "said": talk, "line": ""}
			_heard(row, talk, _seed(lv), id)
			out.append(row)
	return out


## The few places the compass shows: the nearest he knows, no two on one bearing. A round he stands in is not among them:
## there he must look for himself.
static func near(lv: Node, slot: int, from: Vector2) -> Array[Dictionary]:
	var list: Array = rows(lv, slot).filter(func(r: Dictionary) -> bool:
		var far := from.distance_to(r["at"])
		return bool(r["known"]) and far < COMPASS_M and far > maxf(COMPASS_HERE_M, float(r["area"])))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a["at"]) < from.distance_squared_to(b["at"]))
	var out: Array[Dictionary] = []
	for r: Dictionary in list:
		var way := (r["at"] as Vector2) - from
		if out.size() < COMPASS_MAX and out.all(func(o: Dictionary) -> bool: return absf(way.angle_to((o["at"] as Vector2) - from)) > COMPASS_APART):
			out.append(r)
	return out


## All a heard row tells is what was said: a spot when a post or a map gave one, else a round of land.
static func _heard(row: Dictionary, talk: Array, world_seed: int, subject: String) -> void:
	row["state"] = "heard"
	row["line"] = ""
	row["rank"] = 2
	row["peril"] = talk.any(func(t: Dictionary) -> bool: return bool(t["peril"]))
	for t: Dictionary in talk:
		if bool(t["spot"]):
			row["at"] = t["at"]                     # where the map says, which may be wrong
			return
	var a := area_of(world_seed, subject, row["at"])
	row["at"] = a["at"]
	row["area"] = a["r"]


static func _seed(lv: Node) -> int:
	return ValleyRumours._seed(lv)


## Where a story waits for him, as the story itself words it (StoryEngine's marks): rows like a landmark's. On the sheet its name
## goes without the story's title in brackets (`short`); the column has the whole of it.
static func calls(lv: Node, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in (MapKnowledge.of(lv.get(&"session")).slot(slot)["marks"] as Dictionary).values():
		if String(m["kind"]) == "story" and String(m["state"]) == "known":
			out.append({"id": id_of(String(m["id"])), "name": String(m["words"]), "at": Vector2(float(m["pos"][0]), float(m["pos"][1])), "kind": "landmark", "sign": "", "rank": 1, "known": true, "crisis": false,
				"call": true, "short": String(m["words"]).get_slice(" (", 0)})
	return out


## place id -> what was said of it: [{words, who, open, spot, at, peril, name}], the newest first.
static func _said(lv: Node, slot: int, mk: MapKnowledge) -> Dictionary:
	var out := {}
	var ru := ValleyRumours._provider(lv, ValleyRumours.PROVIDER) as ValleyRumours
	var b := ru.book(lv) if ru != null else null
	for m: Dictionary in (mk.slot(slot)["marks"] as Dictionary).values():
		var id := String(m["id"])
		var subject := ""
		var r := {}
		if String(m["kind"]) == "story":
			continue                                # somebody waits there: calls()
		if String(m["kind"]) == "rumour":
			r = b.rumour(slot, id) if b != null else {}
			subject = String(r.get("subject", ""))
		else:
			subject = id.trim_prefix(String(m["kind"]) + ":")
		if subject == "" or String(m["state"]) in ["faded", "false"]:
			continue
		var key := subject.trim_prefix("place:").trim_prefix("nest:")
		if not out.has(key):
			out[key] = []
		(out[key] as Array).append({"words": String(r.get("text", m["words"])), "who": String(m["source"]) if not r.is_empty() else "", "open": String(m["state"]) in ["rumoured", "known"],
			"spot": r.is_empty(), "at": Vector2(float(m["pos"][0]), float(m["pos"][1])), "tick": int(m["tick"]), "name": String(r.get("name", m["words"])),
			"peril": not r.is_empty() and ru.mill.danger_weight(String(r.get("claim_topic", ""))) > 0.0})
	for key: String in out:
		(out[key] as Array).sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return int(a["tick"]) > int(c["tick"]))
	return out


## He stands here now: a place he has found and stands at is one he has been to. Called with his look round (ValleyRumours.step).
static func arrive(lv: Node, slot: int, pos: Vector3, tick: int) -> void:
	var pl := provider(lv)
	var st := pl.store(lv) if pl != null else null
	if st == null:
		return
	var mk := MapKnowledge.of(lv.get(&"session"))
	var all := _all(pl)
	for id: String in st.slot(slot)["discovered"]:
		if mk.has_been(slot, id) or not all.has(id):
			continue
		if (all[id]["at"] as Vector2).distance_to(Vector2(pos.x, pos.z)) <= pl.reach_of(id) + BEEN_WITHIN_M:
			mk.set_been(slot, id, tick)
