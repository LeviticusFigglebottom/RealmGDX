class_name TalkFirst
extends RefCounted
## Whoever has something on their mind speaks first when the hero comes near (TalkScenes' `speaks_first`). At about five metres they
## turn and say their first sentence aloud, and the prompt reads "Answer ..."; the talk opens by itself only when he then walks up to
## them, faces them and stands, so no view is torn from somebody who crosses the room or climbs the stair past them. Once a visit: whoever leaves the talk, or walks by, is
## let be until he has been AWAY_M off. Never in a fight, over a page, from the saddle, through a wall, or in the first second after a door.
##
## `host` gives: first_hero() -> {pos, fwd} ({} when he is not to be spoken to now), first_folk() -> [{key, name, pos}],
## first_sees(pos) -> bool, first_call(who, text), first_open(who).

const EVERY_S := 0.15
const QUIET_S := 1.0
const AWAY_M := 14.0
const CALL_S := 1.2                 # so long the call is heard before the talk may open
const STANDS := 0.6                 # metres a second: slower than this he has come to a stand
const SAME_FLOOR := 0.6             # metres: nobody begins a talk with one who is halfway up a stair
const FACES := 0.5                  # within 60 degrees of straight ahead

var _acc := 0.0
var _quiet := 0.0
static var planted_in_passing := false      # tests only: as it was, it opened on one who walked by
var _was := Vector3.INF
var _visit: Dictionary = {}         # person key -> {call, opened, s, pos}


func tick(scenes: TalkScenes, slot: int, host: Object, dt: float) -> void:
	if scenes != null:
		scenes.here = self
	_acc += dt
	if _acc < EVERY_S:
		return
	var step := _acc
	_acc = 0.0
	var hero: Dictionary = host.call(&"first_hero") if scenes != null else {}
	if hero.is_empty():
		_quiet = 0.0
		return
	_quiet += step
	var at: Vector3 = hero["pos"]
	var stands := planted_in_passing or (_was.is_finite() and at.distance_to(_was) <= STANDS * step)
	_was = at
	for k: String in _visit.keys():
		(_visit[k] as Dictionary)["s"] = float(_visit[k]["s"]) + step
		if at.distance_to(_visit[k]["pos"]) > AWAY_M:
			_visit.erase(k)
	if _quiet < QUIET_S:
		return
	var keys := scenes.first_keys(slot)
	if keys.is_empty():
		return
	for who: Dictionary in host.call(&"first_folk"):
		var key := String(who["key"])
		if not keys.has(key):
			continue
		var pos: Vector3 = who["pos"]
		var to := Vector2(pos.x - at.x, pos.z - at.z)
		if to.length() > AWAY_M or absf(pos.y - at.y) > 2.5:
			continue
		var f := scenes.first_words(slot, key)
		if not _visit.has(key):
			if to.length() > float(f["within_m"]) or not bool(host.call(&"first_sees", pos)):
				continue
			_visit[key] = {"call": String(f["call"]), "opened": false, "s": 0.0, "pos": pos}
			host.call(&"first_call", who, String(f["call"]))
			return
		var v: Dictionary = _visit[key]
		v["pos"] = pos
		var fwd := Vector2((hero["fwd"] as Vector3).x, (hero["fwd"] as Vector3).z)
		if stands and (planted_in_passing or absf(pos.y - at.y) <= SAME_FLOOR) and not bool(v["opened"]) and String(f["how"]) == "calls_then_opens" and float(v["s"]) >= CALL_S and to.length() <= float(f["opens_m"]) \
				and fwd.length() > 0.01 and (to.length() < 0.05 or to.normalized().dot(fwd.normalized()) >= FACES) and bool(host.call(&"first_sees", pos)):
			host.call(&"first_open", who)
			return


## What they have called to him and he has not yet answered, "" for nothing: the prompt's "Answer ...".
func calling(key: String) -> String:
	var v: Dictionary = _visit.get(key, {})
	return String(v["call"]) if not v.is_empty() and not bool(v["opened"]) else ""


## He has spoken with them, or been called, and has not been away since.
func visiting(key: String) -> bool:
	return _visit.has(key)


## The talk is open: it does not open by itself again in this visit.
func opened(key: String, pos := Vector3.ZERO) -> void:
	if not _visit.has(key):
		_visit[key] = {"call": "", "opened": true, "s": 0.0, "pos": pos}
	_visit[key]["opened"] = true
