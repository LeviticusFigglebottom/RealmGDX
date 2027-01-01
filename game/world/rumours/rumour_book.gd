class_name RumourBook
extends RefCounted
## Cloud U part 4 (docs/cloud/u/RUMOURS.md): the rumours each player slot has heard and where they stand. A
## GameSession subsystem ("rumours", chunk PLYR, per slot). Data only; RumourMill decides, ValleyRumours applies.
##
## Per slot:
##   rumours  rid -> {rid, subject, topic, name, pos [x, z], claim_topic, claim_level, intended (true | exaggerated |
##            false), teller_kind, teller_id, teller_name, day, tick, text (the claim), mark (the map's words),
##            state (open | true | exaggerated | false | faded), resolved_day}
##   told     teller id -> [day, count]: how many this teller told this slot that day (per_day bound)
##   heard    [{id, kind, pos [x, z], day, words}]: what the player saw on the road (hear_event), newest last
##   bought   ware -> day: what this slot bought from a trader (the valley's map, the traveller's book)
##   seq      the next rumour number; last_day: the last day faded rumours were looked at
## Bounds: the open count is held by RumourMill's regulation (cap_open); resolved and faded rumours keep only the
## newest resolved_keep; heard keeps heard_cap; told keeps told_keep tellers. Canonical JSON (no var_to_bytes).

const SUB_NAME := "rumours"
const META := &"rumour_log"
const SCHEMA_VERSION := 1
const STATES: Array[String] = ["open", "true", "exaggerated", "false", "faded"]
const INT_FIELDS: Array[String] = ["claim_level", "day", "tick", "resolved_day", "answered"]

var _slots: Dictionary = {}


static func blank() -> Dictionary:
	return {"rumours": {}, "told": {}, "heard": [], "bought": {}, "seq": 1, "last_day": -1}


static func of(holder: Object) -> RumourBook:
	var s: Object = holder
	if holder != null and holder.get(&"session") is Object:
		s = holder.get(&"session") as Object
	return register(s)


static func register(session: Object) -> RumourBook:
	if session == null:
		return null
	var cur: RumourBook = session.get_meta(META) as RumourBook if session.has_meta(META) else null
	if cur == null:
		cur = RumourBook.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


## Before a save is read: one from before the rumours were kept must not take over what was heard in the journey left behind.
static func begin_load(session: Object) -> void:
	var book := register(session)
	if book != null:
		book._slots = {}


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


func rumour(s: int, rid: String) -> Dictionary:
	return (slot(s)["rumours"] as Dictionary).get(rid, {})


func open_rumours(s: int) -> Array:
	var out: Array = []
	var rs: Dictionary = slot(s)["rumours"]
	var ids: Array = rs.keys()
	ids.sort()
	for rid: String in ids:
		if String((rs[rid] as Dictionary)["state"]) == "open":
			out.append(rs[rid])
	return out


func open_count(s: int) -> int:
	return open_rumours(s).size()


## The subject ids this slot holds a rumour about (open or resolved): a teller tells something new.
func known_subjects(s: int) -> Dictionary:
	var out: Dictionary = {}
	for r: Dictionary in (slot(s)["rumours"] as Dictionary).values():
		if String(r["state"]) != "faded":
			out[String(r["subject"])] = String(r["rid"])
	return out


func told_today(s: int, teller_id: String, day: int) -> int:
	var t: Array = (slot(s)["told"] as Dictionary).get(teller_id, [-1, 0])
	return int(t[1]) if int(t[0]) == day else 0


## Is the newest rumour of slot `s` the only one there has ever been?
func first_ever(s: int) -> bool:
	return int(slot(s)["seq"]) <= 2      # (the number the next one gets)


## The newest rumour of `teller_id` that he has been to see within `days`, and of which they have not heard from him yet; {}: none.
func to_answer(s: int, teller_id: String, day: int, days: int) -> Dictionary:
	var best := {}
	for r: Dictionary in (slot(s)["rumours"] as Dictionary).values():
		if String(r.get("teller_id", "")) == teller_id and String(r["state"]) in ["true", "exaggerated", "false"] and int(r.get("answered", 0)) == 0 \
				and day - int(r.get("resolved_day", day)) <= days and (best.is_empty() or int(r.get("resolved_day", 0)) >= int(best.get("resolved_day", 0))):
			best = r
	return best


func add(s: int, row: Dictionary, day: int, told_keep: int) -> String:
	var st := slot(s)
	var rid := "r%d" % int(st["seq"])
	st["seq"] = int(st["seq"]) + 1
	var r := row.duplicate(true)
	r["rid"] = rid
	r["state"] = "open"
	r["resolved_day"] = -1
	(st["rumours"] as Dictionary)[rid] = r
	var told: Dictionary = st["told"]
	var tid := String(row.get("teller_id", ""))
	told[tid] = [day, told_today(s, tid, day) + 1]
	while told.size() > told_keep:
		var oldest := ""
		var od := 1 << 62
		for k: String in told.keys():
			if int(told[k][0]) < od or (int(told[k][0]) == od and k < oldest):
				od = int(told[k][0])
				oldest = k
		told.erase(oldest)
	return rid


func resolve(s: int, rid: String, outcome: String, day: int, keep: int) -> bool:
	var r := rumour(s, rid)
	if r.is_empty() or String(r["state"]) != "open" or not (outcome in STATES):
		return false
	r["state"] = outcome
	r["resolved_day"] = day
	_trim(s, keep)
	return true


## Open rumours older than fade_days fade. Returns the rids that faded today.
func fade(s: int, today: int, fade_days: int, keep: int) -> Array:
	var out: Array = []
	var st := slot(s)
	if int(st["last_day"]) == today:
		return out
	st["last_day"] = today
	for r: Dictionary in open_rumours(s):
		if today - int(r["day"]) >= fade_days:
			r["state"] = "faded"
			r["resolved_day"] = today
			out.append(String(r["rid"]))
	_trim(s, keep)
	return out


## Keeps the newest `keep` closed rumours (resolved or faded).
func _trim(s: int, keep: int) -> void:
	var rs: Dictionary = slot(s)["rumours"]
	var closed: Array = []
	for r: Dictionary in rs.values():
		if String(r["state"]) != "open":
			closed.append(r)
	if closed.size() <= keep:
		return
	closed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [int(a["resolved_day"]), String(a["rid"])] < [int(b["resolved_day"]), String(b["rid"])])
	for i in closed.size() - keep:
		rs.erase(String((closed[i] as Dictionary)["rid"]))


func hear(s: int, ev: Dictionary, cap: int) -> bool:
	var h: Array = slot(s)["heard"]
	var id := String(ev.get("id", ""))
	for e: Dictionary in h:
		if String(e["id"]) == id:
			return false
	h.append(ev.duplicate(true))
	while h.size() > cap:
		h.remove_at(0)
	return true


func heard(s: int, today: int, fade_days: int) -> Array:
	var out: Array = []
	for e: Dictionary in slot(s)["heard"]:
		if today - int(e.get("day", 0)) < fade_days:
			out.append(e)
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
	if s < 0 or not _slots.has(s):
		return {}
	var st: Dictionary = _slots[s]
	return {"schema_version": SCHEMA_VERSION, "rumours": (st["rumours"] as Dictionary).duplicate(true), "told": (st["told"] as Dictionary).duplicate(true),
		"heard": (st["heard"] as Array).duplicate(true), "bought": (st["bought"] as Dictionary).duplicate(), "seq": int(st["seq"]), "last_day": int(st["last_day"])}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.rumours needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].rumours is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("rumours") is Dictionary) or not (dd.get("told") is Dictionary) or not (dd.get("heard") is Array):
		return {"ok": false, "error": "PLYR[%d].rumours: bad schema" % si}
	var rs: Dictionary = {}
	for k: Variant in (dd["rumours"] as Dictionary).keys():
		var r: Variant = dd["rumours"][k]
		if not (r is Dictionary) or not (String((r as Dictionary).get("state", "")) in STATES) or not ((r as Dictionary).get("pos") is Array):
			return {"ok": false, "error": "PLYR[%d].rumours: rumour %s malformed" % [si, str(k)]}
		var row: Dictionary = (r as Dictionary).duplicate(true)
		for f: String in INT_FIELDS:
			if row.has(f):
				row[f] = int(row[f])          # a save's JSON numbers come back as floats
		row["pos"] = [int(row["pos"][0]), int(row["pos"][1])]
		rs[String(k)] = row
	var told: Dictionary = {}
	for k: Variant in (dd["told"] as Dictionary).keys():
		var t: Variant = dd["told"][k]
		if not (t is Array) or (t as Array).size() != 2:
			return {"ok": false, "error": "PLYR[%d].rumours: told malformed" % si}
		told[String(k)] = [int(t[0]), int(t[1])]
	var heard_l: Array = []
	for e: Variant in dd["heard"]:
		if not (e is Dictionary) or not ((e as Dictionary).get("pos") is Array):
			return {"ok": false, "error": "PLYR[%d].rumours: heard malformed" % si}
		var ed: Dictionary = (e as Dictionary).duplicate(true)
		ed["day"] = int(ed.get("day", 0))
		ed["pos"] = [int(ed["pos"][0]), int(ed["pos"][1])]
		heard_l.append(ed)
	var bought: Dictionary = {}
	if dd.get("bought", {}) is Dictionary:
		for k: Variant in (dd.get("bought", {}) as Dictionary).keys():
			bought[String(k)] = int(dd["bought"][k])
	_slots[si] = {"rumours": rs, "told": told, "heard": heard_l, "bought": bought, "seq": maxi(1, int(dd.get("seq", 1))), "last_day": int(dd.get("last_day", -1))}
	return {"ok": true, "error": ""}


func state_hash(s: int) -> String:
	return RealmRng.hash_variant(to_dict(s))
