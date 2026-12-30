class_name HomePen
extends RefCounted
## Lane N, the pen by his own house (docs/cloud/n/reach/heirs.md, "The pen"): once his homestead stands he puts one up there and has his hens and
## goats driven over from the farm. It is a second pen of ValleyLand and no more: what they eat, lay and give, the basket, the card's rows and the
## most he may keep (of both pens together) are data/ai/land.json "pen" and ValleyLand's own functions, asked with this record in place of the
## strip's. New here: the ground, the driving, and that armed men or the outlaws of the crag take a beast. They are seen the day before, so he
## can drive his animals back to the farm, which is watched.
##
## State: slots[slot].home_pen {hens, goats, fed_day, eggs, milk, warn, at [x, z in mm]} (ValleyLandSave), absent until it is built.

const PLACE := "home_pen"
const INTS := ["hens", "goats", "fed_day", "eggs", "milk", "warn"]

## Tests only: "barren" (what is kept here gives nothing), "guarded" (nobody ever takes a beast), "forgets" (the save leaves it out).
static var planted := ""

var land: ValleyLand = null
var _spot := Vector2.INF              # where it would be put up, asked of the ground once
var _shown := {}                      # species -> the beasts drawn


func _init(p_land: ValleyLand) -> void:
	land = p_land


static func cfg() -> Dictionary:
	return ValleyLand.cfg(PLACE)


static func word(key: String, args := {}) -> String:
	return VoiceWords.fill(String((cfg()["words"] as Dictionary)[key]), args)


func rec(slot: int) -> Dictionary:
	return (land.slots.get(slot, {}) as Dictionary).get(PLACE, {})


static func beasts(r: Dictionary) -> int:
	return int(r.get("hens", 0)) + int(r.get("goats", 0))


func _homestead() -> ValleyHomestead:
	return land.host.get_node_or_null(ValleyHomestead.NODE_NAME) as ValleyHomestead if land.host != null else null


# ------------------------------------------------------------------ where it stands

## The place of the pen among ValleyLand's, as long as his house stands in the valley he is in.
func sync(slot: int) -> void:
	var hm := _homestead()
	if hm == null or land.world == null or not hm.here(slot) or hm.phase(slot) != "home" or (hm.sites.get(hm.site_of(slot), {}) as Dictionary).is_empty():
		land.places.erase(PLACE)
		_draw(slot, false)
		return
	var r := rec(slot)
	var built := not r.is_empty()
	var have: Dictionary = land.places.get(PLACE, {})
	if have.is_empty() or (String(have["kind"]) == "pen") != built:
		var p := Vector2(float(r["at"][0]), float(r["at"][1])) / 1000.0 if built else _find(hm.sites[hm.site_of(slot)])
		land.places[PLACE] = {"id": PLACE, "kind": "pen" if built else PLACE, "label": word("label" if built else "label_site"), "pos": Vector3(p.x, land.world.ground_y_at(p.x, p.y), p.y),
			"reach": float(cfg()["reach_m"]), "row": {"prompt": {"own": word("prompt_own"), "shut": word("prompt_empty"), "trade": word("prompt_empty" if built else "prompt_site")}, "doc": word("doc" if built else "doc_site")}}
	_draw(slot, built)


func _find(site: Dictionary) -> Vector2:
	if not _spot.is_finite():
		var o: Array = cfg()["offset"]
		var p := (site["xf"] as Transform3D) * Vector3(float(o[0]), 0.0, float(o[1]))
		_spot = land._find_ground(Vector2(p.x, p.z), false)
	return _spot


func _draw(slot: int, on: bool) -> void:
	if not land.visuals or not StandIns.shown() or (not on and _shown.is_empty()):
		return
	var r := rec(slot)
	var at := land.place_pos(PLACE)
	if on and not _shown.has("rail"):
		var rails: Array = []
		for w: Array in cfg()["rails"]:
			rails.append([String(w[0]), Vector3(float(w[1]), 0.0, float(w[2])), float(w[3]) * PI * 0.5])
		_shown["rail"] = land.keepers().prop(rails, at, 0.0)
	elif not on and _shown.get("rail") is Node:
		(_shown["rail"] as Node).queue_free()
		_shown.erase("rail")
	for sp: String in ["hen", "goat"]:
		var list: Array = _shown.get_or_add(sp, [])
		var n := int(r.get(sp + "s", 0)) if on else 0
		while list.size() < n:
			var a := TAU * float(list.size()) / 5.0 + (0.6 if sp == "goat" else 0.0)
			list.append(land.keepers().beast(sp, StandIns.low_ground(land.world, at + Vector3(cos(a), 0.0, sin(a)) * (1.7 if sp == "goat" else 1.1)), a, "stand", list.size() % 2))
		for i in list.size():
			if not (list[i] as Dictionary).is_empty():
				list[i]["shown"] = i < n


# ------------------------------------------------------------------ the card

## The rows that are this pen's own: to put it up; and at either pen, to drive the animals to the other.
func rows(slot: int, place_id: String) -> Array:
	var here := rec(slot)
	if place_id == PLACE and here.is_empty():
		var need := int(cfg()["timber"])
		var can := land._goods(slot, &"timber") >= need
		return [{"id": "pen:build", "text": word("build", {"n": need}), "enabled": can, "hint": word("build_hint" if can else "build_short", {"n": need})}]
	if here.is_empty() or not land.places.has(PLACE):
		return []
	var from := here if place_id == PLACE else land._ensure_slot(slot)
	if beasts(from) <= 0:
		return []
	return [{"id": "pen:drive", "text": word("drive_farm" if place_id == PLACE else "drive_home"), "enabled": true, "hint": word("drive_farm_hint") if place_id == PLACE else ""}]


func body(slot: int) -> String:
	var r := rec(slot)
	return word("warned") if int(r.get("warn", 0)) > 0 and beasts(r) > 0 else word("doc" if beasts(r) > 0 else "empty")


static func minutes_of(choice_id: String) -> int:
	return int(cfg()["build_min" if choice_id == "pen:build" else "drive_min"])


func choose(slot: int, place_id: String, choice_id: String) -> Dictionary:
	var row := rows(slot, place_id).filter(func(c: Dictionary) -> bool: return String(c["id"]) == choice_id)
	if row.is_empty() or not bool((row[0] as Dictionary)["enabled"]):
		return {"ok": false, "line": word("build_short", {"n": int(cfg()["timber"])}) if choice_id == "pen:build" else ""}
	var mine := land._ensure_slot(slot)
	if choice_id == "pen:build":
		var p := land.place_pos(PLACE)
		land._give(slot, &"timber", -int(cfg()["timber"]))
		mine[PLACE] = {"hens": 0, "goats": 0, "fed_day": -1, "eggs": 0, "milk": 0, "warn": 0, "at": [roundi(p.x * 1000.0), roundi(p.z * 1000.0)]}
		sync(slot)
		land.pass_time(minutes_of(choice_id))
		return {"ok": true, "line": word("built")}
	var from: Dictionary = mine[PLACE] if place_id == PLACE else mine
	var to: Dictionary = mine if place_id == PLACE else mine[PLACE]
	to["fed_day"] = int(from["fed_day"]) if beasts(to) == 0 else mini(int(to["fed_day"]), int(from["fed_day"]))      # the hungrier of the two
	for k: String in ["hens", "goats", "eggs", "milk"]:
		to[k] = int(to[k]) + int(from[k])
		from[k] = 0
	(mine[PLACE] as Dictionary)["warn"] = 0
	sync(slot)
	land.pass_time(minutes_of(choice_id))
	return {"ok": true, "line": word("driven_farm" if place_id == PLACE else "driven_home")}


# ------------------------------------------------------------------ the danger

## The day's danger, by the rules of the hands' shed (ValleyHands: a host about the town, or the outlaws while their captain lives): seen one day,
## come the next, and one beast is gone.
func day(slot: int, d: int) -> void:
	var r := rec(slot)
	if r.is_empty() or planted == "guarded":
		return
	var hosts := land.hands.armed_men(slot) > 0
	var outlaws := (land._session().deeds as ValleyDeeds).captain_alive()
	var was := int(r["warn"])
	if beasts(r) <= 0 or not (hosts or outlaws):
		r["warn"] = 0
	elif was == 0:
		if hosts or _chance(slot, d, 1, float(ValleyHands.rule("outlaws_chance"))):
			r["warn"] = 1
			land.hands._tell(slot, word("news_host" if hosts else "news_outlaws"))
	else:
		if not hosts:
			r["warn"] = 0                        # they come once, or not at all
		if _chance(slot, d, 2, float(ValleyHands.rule("raid_chance"))):
			take_one(slot, d)


func take_one(slot: int, d: int) -> String:
	var r := rec(slot)
	var n := beasts(r)
	if n <= 0:
		return ""
	var goat := RealmRng.draw_int_range(land._seed(), ValleyHands.EID + slot, ValleyLand.STREAM, d, 9203, 0, n - 1) < int(r["goats"])
	var k := "goats" if goat else "hens"
	r[k] = int(r[k]) - 1
	land.hands._tell(slot, word("news_goat" if goat else "news_hen"))
	return k


func _chance(slot: int, d: int, salt: int, p: float) -> bool:
	return RealmRng.draw_chance(land._seed(), ValleyHands.EID + slot, ValleyLand.STREAM, d, 9200 + salt, p)


# ------------------------------------------------------------------ the save

static func put(out: Dictionary, r: Dictionary) -> void:
	var p: Dictionary = r.get(PLACE, {})
	if p.is_empty() or planted == "forgets":
		return
	var o := {"at": [int(p["at"][0]), int(p["at"][1])]}
	for k: String in INTS:
		o[k] = int(p[k])
	out[PLACE] = o


static func take(out: Dictionary, d: Dictionary) -> void:
	put(out, d)


static func validate(d: Dictionary) -> String:
	if not d.has(PLACE):
		return ""
	var p: Variant = d[PLACE]
	if not (p is Dictionary) or not INTS.all(func(k: String) -> bool: return ValleyLandSave._whole((p as Dictionary).get(k))):
		return "home_pen must hold whole numbers"  # l10n: ok (a save's fault, for the log)
	var at: Variant = (p as Dictionary).get("at")
	return "" if at is Array and (at as Array).size() == 2 and (at as Array).all(ValleyLandSave._whole) else "home_pen.at must be two whole numbers"  # l10n: ok (a save's fault, for the log)
