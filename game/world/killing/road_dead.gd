class_name RoadDead
extends RefCounted
## Whoever was struck down on the roads (cloud U, docs/cloud/u/KILLING.md): the book of the road's dead. Pure: no scene, asked by the clock.
##
## The parties of RoadLife are worked out anew from the clock at every look (RoadParties), so without this book the dead walk again. It is
## one part (`road`) of the country's book, LandDead, and is saved with it:
##   broken  {sid: {road, tick, kind, to, town, slot, away: {who: name}, dead: [names], evs: [[event, named]], due, told}}
##           a party that was struck and scattered: it is on no road any more. `away`: the grown ones who live and saw it; `due`: when the
##           first of them has got to `town` (a settlement id as text, "0" for home) with it; `told`: and has told it there
##   fallen  {key: {name, pos, yaw, day, searched, sid, i, id, role, kind, to, tick}}     who still lies there (the shape TownDead reads, and
##           what their face is made from)
##   turns   {"<whose>:<group>": n}    Belorgard's own carts and walkers (RoadTraffic, "valley") and the pilgrims, drovers and patrols of the
##           country's roads (RoadsideTravellers, "wayside") go the same way every day: how often others have come in place of those who were
##           struck down there. Their parties are "<whose>:<group>:<turn>".
##   graves  [{name, to, pos, yaw, tick}]                                      the cairns by the wayside

const DAY := 1440
const HOUR := 60

static var planted_walk_again := false      # op_lint: static ok, tests only (test_road_dead RD2, test_road_killed RK6): nobody reads the book

var broken: Dictionary = {}
var fallen: Dictionary = {}
var graves: Array = []
var turns: Dictionary = {}


static func rules() -> Dictionary:
	return LandDead.doc().get("road", {})


func clear() -> void:
	broken = {}
	fallen = {}
	graves = []
	turns = {}


func is_empty() -> bool:
	return broken.is_empty() and fallen.is_empty() and graves.is_empty() and turns.is_empty()


# ------------------------------------------------------------------ Belorgard's own road folk

const VALLEY := "valley:"
const WAYSIDE := "wayside:"


## Is `sid` one of those who go the same way every day, and no party of RoadLife's?
static func daily(sid: String) -> bool:
	return sid.begins_with(VALLEY) or sid.begins_with(WAYSIDE)


func daily_sid(whose: String, group: String) -> String:
	return "%s%s:%d" % [whose, group, int(turns.get(whose + group, 0))]


## Groups of `whose` that are struck down or scattered, and not yet followed by others at `now`: {group: true}.
func daily_gone(whose: String, now: int) -> Dictionary:
	var out := {}
	for sid: String in broken:
		if not sid.begins_with(whose) or not has(sid):
			continue
		var group := sid.get_slice(":", 1)
		if sid != daily_sid(whose, group):
			continue
		if now - int((broken[sid] as Dictionary)["tick"]) >= int(rules()["others_days"]) * DAY:
			turns[whose + group] = int(turns.get(whose + group, 0)) + 1
		else:
			out[group] = true
	return out


## Is party `sid` no party any more?
func has(sid: String) -> bool:
	return broken.has(sid) and not planted_walk_again


# ------------------------------------------------------------------ what happened

## Party `p` (a RoadParties record) is struck at `tick`. `saw`: {who: name} of its grown people, and of others who saw it and live.
## `due`: when word of it is in `town`.
func break_up(p: Dictionary, tick: int, slot: int, saw: Dictionary, town: int, due: int) -> Dictionary:
	var row := {"road": String(p.get("road", "")), "tick": tick, "kind": String(p.get("kind", "")), "to": String(p.get("to", "")), "town": str(town), "slot": slot,
		"away": saw.duplicate(), "dead": [], "evs": [], "due": due, "told": false}
	broken[String(p["sid"])] = row
	return row


## One of `sid` has died: they tell nobody. The body's row in `fallen` is made by whoever lays it down (TownDead.died); `more` goes with it.
func died(sid: String, who: String, key: String, name: String, more: Dictionary) -> void:
	var row: Dictionary = broken[sid]
	(row["away"] as Dictionary).erase(who)
	(row["dead"] as Array).append(name)
	if fallen.has(key):
		(fallen[key] as Dictionary).merge(more, true)


func deed(sid: String, ev: int, named: bool) -> void:
	if ev != 0 and broken.has(sid):
		((broken[sid] as Dictionary)["evs"] as Array).append([str(ev), named])


# ------------------------------------------------------------------ the days after

## What the clock has brought by `now`: [{what: "taken", key, pos} | {what: "word", sid, d}]. A word is given again until told() has said it arrived.
func advance(now: int) -> Array:
	var out: Array = []
	var ru := rules()
	var keys := fallen.keys()
	keys.sort()
	for key: String in keys:
		var f: Dictionary = fallen[key]
		var lone := (broken.get(String(f["sid"]), {"away": {}})["away"] as Dictionary).is_empty()
		@warning_ignore("integer_division")
		var day := int(f["tick"]) / DAY + int(ru["alone_days"] if lone else ru["lies_days"])
		if now < day * DAY + int(ru["taken_h"]) * HOUR:
			continue
		fallen.erase(key)
		graves.append({"name": String(f["name"]), "to": String(f["to"]), "pos": (f["pos"] as Array).duplicate(), "yaw": float(f["yaw"]), "tick": int(f["tick"])})
		if graves.size() > int(ru["graves"]):
			graves.pop_front()
		out.append({"what": "taken", "key": key, "pos": f["pos"]})
	var sids := broken.keys()
	sids.sort()
	for sid: String in sids:
		var d: Dictionary = broken[sid]
		if now - int(d["tick"]) > int(ru["keep_days"]) * DAY:
			broken.erase(sid)
		elif not bool(d["told"]) and now >= int(d["due"]) and not (d["away"] as Dictionary).is_empty():
			out.append({"what": "word", "sid": sid, "d": d})
	return out


# ------------------------------------------------------------------ what the road says

## What a traveller of party `who` on road `road` has to tell of the newest killing on the roads, "" for nothing: everybody on that very road,
## every second one elsewhere. Where somebody got away it is known by the hour, else only when the next day's people have found the body.
func told(who: String, road: String, now: int) -> String:
	var best: Dictionary = {}
	for sid: String in broken:
		var d: Dictionary = broken[sid]
		@warning_ignore("integer_division")
		var known := int(d["tick"]) + HOUR if not (d["away"] as Dictionary).is_empty() else (int(d["tick"]) / DAY + 1) * DAY + 7 * HOUR
		if sid == who or (d["dead"] as Array).is_empty() or now < known or now - int(d["tick"]) > int(rules()["tell_days"]) * DAY:
			continue
		if String(d["road"]) != road and (RealmRng.hash_string(who) & 1) == 1:
			continue
		if best.is_empty() or int(d["tick"]) > int(best["tick"]):
			best = d
	if best.is_empty():
		return ""
	var saw := not (best["away"] as Dictionary).is_empty()
	return words("%s_%d" % ["told" if saw else "found", 1 + ((RealmRng.hash_string(who) >> 1) & 1)], {"name": best["dead"][0], "to": best["to"]})


static func words(key: String, with := {}) -> String:
	return preload("res://ui/kit/screen_words.gd").w("valley.road_dead." + key, with)


# ------------------------------------------------------------------ the save (LandDead's `road`)

func to_save() -> Dictionary:
	return {"broken": broken.duplicate(true), "fallen": fallen.duplicate(true), "graves": graves.duplicate(true), "turns": turns.duplicate()}


## A row that is no row is left out.
func from_save(src: Dictionary) -> void:
	clear()
	for sid: Variant in _dict(src, "broken"):
		var d: Variant = src["broken"][sid]
		if not (d is Dictionary) or not (d as Dictionary).has("tick"):
			continue
		var away := {}
		for w: Variant in _dict(d, "away"):
			away[String(w)] = String(d["away"][w])
		var evs: Array = []
		for e: Variant in _list(d, "evs"):
			if e is Array and (e as Array).size() == 2:
				evs.append([str(e[0]), bool(e[1])])
		broken[String(sid)] = {"road": String(d.get("road", "")), "tick": int(d["tick"]), "kind": String(d.get("kind", "")), "to": String(d.get("to", "")), "town": str(d.get("town", "0")),
			"slot": int(d.get("slot", 0)), "away": away, "dead": _list(d, "dead").map(func(n: Variant) -> String: return str(n)), "evs": evs,
			"due": int(d.get("due", 0)), "told": bool(d.get("told", false))}
	for key: Variant in _dict(src, "fallen"):
		var f: Variant = src["fallen"][key]
		if f is Dictionary and _pos((f as Dictionary).get("pos")).size() == 3 and String((f as Dictionary).get("sid", "")) != "":
			fallen[String(key)] = {"name": String(f.get("name", "")), "pos": _pos(f["pos"]), "yaw": float(f.get("yaw", 0.0)), "day": int(f.get("day", 0)), "searched": bool(f.get("searched", false)),
				"sid": String(f["sid"]), "i": int(f.get("i", 0)), "id": str(f.get("id", "0")), "role": String(f.get("role", "commoner")), "kind": String(f.get("kind", "")),
				"to": String(f.get("to", "")), "tick": int(f.get("tick", 0))}
	for k: Variant in _dict(src, "turns"):
		turns[str(k)] = int(src["turns"][k])
	for g: Variant in _list(src, "graves"):
		if g is Dictionary and _pos((g as Dictionary).get("pos")).size() == 3:
			graves.append({"name": String(g.get("name", "")), "to": String(g.get("to", "")), "pos": _pos(g["pos"]), "yaw": float(g.get("yaw", 0.0)), "tick": int(g.get("tick", 0))})


static func _pos(v: Variant) -> Array:
	return (v as Array).map(func(x: Variant) -> float: return float(x)) if v is Array and (v as Array).all(func(x: Variant) -> bool: return x is float or x is int) else []


static func _dict(d: Dictionary, k: String) -> Dictionary:
	return d[k] if d.get(k) is Dictionary else {}


static func _list(d: Dictionary, k: String) -> Array:
	return d[k] if d.get(k) is Array else []
