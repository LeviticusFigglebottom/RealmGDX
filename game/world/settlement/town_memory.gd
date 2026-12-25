class_name TownMemory
extends RefCounted
## What the people of the country's towns remember of a player: who sold him bread, whose bed he slept in, whom he sold to, cheated
## or helped, and what the whole place knows (`ALL`: the house or the mount he bought, a trouble he saw to). The next greeting says it
## (SettlementTalk; the words: voices.json "remember"). docs/cloud/x/voices.md.
##
## The GameSession subsystem `town_memory` (PLYR chunk, per slot, canonical JSON): settlement id (as text) -> person's name (or ALL) ->
## kind -> [times, last tick, what (words), day it was last told, times told]. At most TOWNS towns and FOLK people of each, who had to do with him
## last. Thefts seen are not kept here: ValleyLawTowns.what_saw reads them from the people's own store.

const SUB_NAME := "town_memory"
const META := &"town_memory"
const SCHEMA_VERSION := 1
const ALL := "*"
const KINDS: Array[String] = ["met", "bought", "sold", "slept", "paid", "caught", "helped", "mount", "house"]
const TOWNS := 24
const FOLK := 40
const DAY := 1440

var _slots: Dictionary = {}


static func register(session: Object) -> TownMemory:
	if session == null:
		return null
	var cur: TownMemory = session.get_meta(META) as TownMemory if session.has_meta(META) else null
	if cur == null:
		cur = TownMemory.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> TownMemory:
	return register(session)


## `who` (a name, ALL for the whole place) of settlement `sid` keeps this in mind: `kind` of KINDS, `what` in words that stand in a sentence.
## Nothing for the home valley (sid 0) nor for a counter without a keeper.
static func note(session: Object, slot: int, sid: int, who: String, kind: String, what := "") -> void:
	var m := of(session)
	if m == null or sid == 0 or who == "" or not KINDS.has(kind):
		return
	var town := m.town(slot, sid, true)
	if not town.has(who):
		town[who] = {}
	var was: Array = (town[who] as Dictionary).get(kind, [0, 0, "", -1, 0])
	(town[who] as Dictionary)[kind] = [int(was[0]) + 1, tick_of(session), what, int(was[3]), int(was[4]) if kind == "met" else 0]      # another deal is worth another word; another meeting is not
	_thin(town, FOLK, who)
	_thin(m._slots[slot], TOWNS, str(sid))


static func tick_of(session: Object) -> int:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	return int((ch as Object).call(&"get_tick")) if ch is Object and (ch as Object).has_method(&"get_tick") else 0


## What `who` has to say of him today, the weightiest first: [{kind, n, days, what, all}]. What they have said today, or often enough, is out.
## `most`: so often a thing is told before it is let be.
func to_tell(slot: int, sid: int, who: String, now: int, most := 3) -> Array:
	var out: Array = []
	var town := town(slot, sid)
	@warning_ignore("integer_division")
	var day := now / DAY
	for name: String in [who, ALL]:
		for kind: String in (town.get(name, {}) as Dictionary):
			var r: Array = town[name][kind]
			var told: Array = _told(town, who, kind) if name == ALL else [r[3], r[4]]
			@warning_ignore("integer_division")
			if int(told[0]) != day and int(told[1]) < most:
				out.append({"kind": kind, "n": int(r[0]), "days": day - int(r[1]) / DAY, "what": String(r[2]), "all": name == ALL})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return KINDS.find(a["kind"]) > KINDS.find(b["kind"]) if a["kind"] != b["kind"] else int(a["days"]) < int(b["days"]))
	return out


## `who` has said it today.
func tell(slot: int, sid: int, who: String, row: Dictionary, now: int) -> void:
	var town := town(slot, sid, true)
	@warning_ignore("integer_division")
	var day := now / DAY
	if bool(row["all"]):              # the place knows it; who has said it is their own
		if not town.has(who):
			town[who] = {}
		var t := _told(town, who, String(row["kind"]))
		(town[who] as Dictionary)["said:" + String(row["kind"])] = [0, now, "", day, int(t[1]) + 1]
		return
	var r: Array = town[who][row["kind"]]
	r[3] = day
	r[4] = int(r[4]) + 1


static func _told(town: Dictionary, who: String, kind: String) -> Array:
	var r: Array = (town.get(who, {}) as Dictionary).get("said:" + kind, [0, 0, "", -1, 0])
	return [r[3], r[4]]


func town(slot: int, sid: int, make := false) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {}
	var ts: Dictionary = _slots[slot]
	if not ts.has(str(sid)) and make:
		ts[str(sid)] = {}
	return ts.get(str(sid), {})


## Goods as they stand in a sentence: "a loaf of rye, still warm" is "the loaf of rye".
static func thing(words: String) -> String:
	var w := words.get_slice(",", 0).strip_edges()
	for a: String in ["a ", "an ", "some ", "the "]:
		if w.to_lower().begins_with(a):
			w = w.substr(a.length())
			break
	return "the " + w if w != "" else ""


## Past `cap` whoever he only talked with goes first, then whoever had to do with him longest ago; never `keep` nor what the whole place knows.
static func _thin(d: Dictionary, cap: int, keep: String) -> void:
	while d.size() > cap:
		var old := ""
		var at := 0.0
		for k: String in d:
			if k == keep or k == ALL:
				continue
			var last := float(_last(d[k])) + (0.0 if (d[k] as Dictionary).keys() == ["met"] else 1.0e12)
			if old == "" or last < at:
				old = k
				at = last
		if old == "":
			return
		d.erase(old)


static func _last(d: Dictionary) -> int:
	var out := 0
	for v: Variant in d.values():
		out = maxi(out, int((v as Array)[1]) if v is Array else _last(v as Dictionary))
	return out


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if s < 0:
		return {}
	return {"schema_version": SCHEMA_VERSION, "towns": (_slots.get(s, {}) as Dictionary).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.town_memory needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].town_memory is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("towns") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].town_memory: bad schema" % si}
	var out := {}
	for k: Variant in (dd["towns"] as Dictionary):
		if not String(k).is_valid_int() or not (dd["towns"][k] is Dictionary):
			continue
		var town := {}
		for who: Variant in (dd["towns"][k] as Dictionary):
			var folk: Variant = dd["towns"][k][who]
			var mind := {}
			for kind: Variant in (folk as Dictionary if folk is Dictionary else {}):
				var r: Variant = folk[kind]
				if KINDS.has(String(kind).trim_prefix("said:")) and r is Array and (r as Array).size() == 5:
					mind[String(kind)] = [maxi(0, int(r[0])), int(r[1]), String(r[2]), int(r[3]), maxi(0, int(r[4]))]
			if not mind.is_empty():
				town[String(who)] = mind
		if not town.is_empty():
			out[String(k)] = town
	_slots[si] = out
	return {"ok": true, "error": ""}
