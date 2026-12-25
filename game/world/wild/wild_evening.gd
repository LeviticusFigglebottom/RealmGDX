class_name WildEvening
extends RefCounted
## Cloud Y: the one meeting on the road that only this kind of world has (docs/cloud/y/EVENINGS.md). A journey begun with
## New Journey owes its player the world's own meeting; it takes the place of the first ordinary one, never comes beside it.
##
##   which   the journey's rules decide (data/surfacing/wild_evenings.json `kinds.*.world.when`), never a preset's name.
##   when    the director's own pacing (quiet stretch, play seconds, holds) stands. Past the quiet, the road's roll has an
##           even chance p a check, 1/p checks in the mean; for this one meeting the roll is replaced by that mean, so it
##           is sure to come and the road holds as many meetings as before.
##   once    met (spoken with) it is over for good. Left standing unspoken-to it may come again after the no-repeat hour.
##   bounds  kept window_days after the journey began. A save from before has no such state and is never owed one.
##
## State: the slot's `evening` in WildEncounterLog: {} (nothing owed, nothing to tell) or {due, from_min, wait, kind, echo}.
## Pure and deterministic but for the state it is handed: RealmRng only, no scene.

const JK := preload("res://core/journey_knobs.gd")
const DOC_PATH := "surfacing/wild_evenings.json"
const SALT_WHICH := 0x45564E47      # "EVNG"

static var _doc_cache: Dictionary = {}


static func doc() -> Dictionary:
	if _doc_cache.is_empty():
		var d: Variant = DataRoot.load_json(DOC_PATH)
		_doc_cache = d if d is Dictionary else {}
	return _doc_cache


## A new journey's state: the meeting is owed.
static func begin() -> Dictionary:
	return {"due": true, "from_min": -1, "wait": 0, "kind": "", "echo": ""}


static func is_own(kind: String) -> bool:
	return (doc().get("kinds", {}) as Dictionary).has(kind)


# ------------------------------------------------------------------ which meeting is this world's

## The kinds whose every term holds in the rules `ov` (JourneyKnobs.overrides_of), sorted.
static func fitting(ov: Dictionary, d: Dictionary = {}) -> Array:
	var kinds: Dictionary = (doc() if d.is_empty() else d).get("kinds", {})
	var out: Array = []
	for k: String in kinds.keys():
		var terms: Array = ((kinds[k] as Dictionary).get("world", {}) as Dictionary).get("when", [])
		if not terms.is_empty() and terms.all(func(t: Array) -> bool: return holds(t, ov)):
			out.append(k)
	out.sort()
	return out


## The world's own meeting ("" when its rules fit none; one of them by the seed when they fit several).
static func kind_for(ov: Dictionary, world_seed: int, d: Dictionary = {}) -> String:
	var fit := fitting(ov, d)
	if fit.is_empty():
		return ""
	return String(fit[RealmRng.draw_int_range(world_seed, SALT_WHICH, RealmRng.STREAM_TRV_ENCOUNTER, 0, 0, 0, fit.size() - 1)])


## One term [rule, op, value] against the rules; a rule left alone counts at the schema's default. False for a rule or an
## option that does not exist.
static func holds(term: Array, ov: Dictionary) -> bool:
	var def: Dictionary = JK._knob_defs().get(String(term[0]), {})
	if def.is_empty():
		return false
	var v: Variant = ov.get(String(term[0]), def.get("default"))
	match String(term[1]):
		"is":
			return RealmRng.canonical_json(v) == RealmRng.canonical_json(term[2])
		"has":
			return v is Array and (v as Array).has(term[2])
		"at_least":
			return _low_high(v, def)[0] >= _low_high(term[2], def)[0]
		"at_most":
			return _low_high(v, def)[1] <= _low_high(term[2], def)[1]
	return false


## A rule's value as [low, high]: an option by its place in the schema's list, a range by its ends. [NAN, NAN] (compares
## false both ways) for what is none of them.
static func _low_high(v: Variant, def: Dictionary) -> Array:
	if v is String or v is StringName:
		var i := (def.get("options", []) as Array).find(String(v))
		return [float(i), float(i)] if i >= 0 else [NAN, NAN]
	if v is Array and (v as Array).size() == 2:
		return [minf(float(v[0]), float(v[1])), maxf(float(v[0]), float(v[1]))]
	if v is int or v is float:
		return [float(v), float(v)]
	return [NAN, NAN]


# ------------------------------------------------------------------ when it comes

## Each tick in the valley: the first starts the window; past it nothing is owed any more.
static func seen(st: Dictionary, now: float) -> void:
	var e: Dictionary = st.get("evening", {})
	if not bool(e.get("due", false)):
		return
	if int(e.get("from_min", -1)) < 0:
		e["from_min"] = roundi(now)
	elif now - float(e["from_min"]) > float((doc().get("pacing", {}) as Dictionary).get("window_days", 3)) * 1440.0:
		e["due"] = false


## The meeting has never stood on the road yet, and he has walked pacing.late_m outside the towns: words he passed and a town
## ahead keep it away no longer (a short road with a place halfway was all holds, and nobody ever came).
static func late(st: Dictionary) -> bool:
	var e: Dictionary = st.get("evening", {})
	return bool(e.get("due", false)) and String(e.get("kind", "")) == "" \
			and float(st.get("walked_m", 0.0)) - float(st.get("last_m", 0.0)) >= float((doc().get("pacing", {}) as Dictionary).get("late_m", INF))


## How many checks past the quiet stretch the owed meeting waits: the mean of the road's own roll at `p`.
static func wait_checks(p: float) -> int:
	return maxi(1, roundi(1.0 / maxf(p, 0.0001)))


## The road's check `du` (WildEncounterDirector.due) for a slot that may be owed the world's own meeting. Returns
## {due, reason, kind}: `du` as it was and kind "" when nothing is owed; else the roll gives way to the mean wait.
## Counts the wait in the slot's state.
static func turn(st: Dictionary, du: Dictionary, p: float, ov: Dictionary, world_seed: int, barred: Array) -> Dictionary:
	var out := {"due": bool(du["due"]), "reason": String(du["reason"]), "kind": ""}
	var e: Dictionary = st.get("evening", {})
	if not bool(e.get("due", false)) or String(du["reason"]) in ["quiet", "rate_zero"]:
		return out
	var kind := kind_for(ov, world_seed)
	if kind == "":
		e["due"] = false                  # a world of his own making that none of them is about
		return out
	if kind in barred:
		return out                        # passed unspoken-to within the hour: the road goes on as it does
	e["wait"] = int(e.get("wait", 0)) + 1
	out["due"] = int(e["wait"]) >= wait_checks(p)
	out["reason"] = "due" if out["due"] else "no_roll"
	out["kind"] = kind if out["due"] else ""
	return out


## The meeting stands on the road.
static func placed(st: Dictionary, kind: String) -> void:
	if is_own(kind) and not (st.get("evening", {}) as Dictionary).is_empty():
		(st["evening"] as Dictionary).merge({"due": false, "wait": 0, "kind": kind}, true)


## The ordinary meeting the road would have brought here instead: its place is taken, so it counts as met and does not come
## within the no-repeat hour either. Without this an hour of play held one meeting more (a road brings each fitting kind
## once an hour, and this is one kind more).
static func stands_for(st: Dictionary, ordinary: String) -> void:
	if ordinary != "":
		(st["recent"] as Dictionary)[ordinary] = float(st.get("play_s", 0.0))


## They went their way. Never spoken with: still owed.
static func left(st: Dictionary, e: Dictionary) -> void:
	if is_own(String(e.get("kind", ""))) and not bool(e.get("met", false)) and not (st.get("evening", {}) as Dictionary).is_empty():
		(st["evening"] as Dictionary)["due"] = true


# ------------------------------------------------------------------ who tells of it later

## What the next people met on the road tell of it ("" when there is nothing, or it has been told).
static func echo_of(st: Dictionary) -> String:
	return String((st.get("evening", {}) as Dictionary).get("echo", ""))


static func set_echo(st: Dictionary, text: String) -> void:
	if not (st.get("evening", {}) as Dictionary).is_empty():
		(st["evening"] as Dictionary)["echo"] = text


# ------------------------------------------------------------------ the save (WildEncounterLog, key `evening`)

static func pack(st: Dictionary) -> Dictionary:
	var e: Dictionary = st.get("evening", {})
	if e.is_empty():
		return {}
	return {"due": bool(e["due"]), "from_min": int(e["from_min"]), "wait": int(e["wait"]), "kind": String(e["kind"]), "echo": String(e["echo"])}


static func unpack(v: Variant) -> Dictionary:
	if not (v is Dictionary) or not (v as Dictionary).has("due"):
		return {}
	var d: Dictionary = v
	return {"due": bool(d["due"]), "from_min": int(d.get("from_min", -1)), "wait": int(d.get("wait", 0)), "kind": String(d.get("kind", "")),
		"echo": String(d.get("echo", ""))}
