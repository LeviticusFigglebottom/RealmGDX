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
const INT_FIELDS: Array[String] = ["claim_level", "day", "tick", "resolved_day"]

var _slots: Dictionary = {}


static func blank() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"rumours": {}, "told": {}, "heard": [], "bought": {}, "seq": 1, "last_day": -1}


static func of(holder: Object) -> RumourBook:
	var zzt := Time.get_ticks_usec()
	var s: Object = holder
	zzt = LoadTrace.zz(zzt, "rumour_book.gd of:32")
	if holder != null and holder.get(&"session") is Object:
		s = holder.get(&"session") as Object
	zzt = LoadTrace.zz(zzt, "rumour_book.gd of:34")
	return register(s)


static func register(session: Object) -> RumourBook:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "rumour_book.gd register:40")
	var cur: RumourBook = session.get_meta(META) as RumourBook if session.has_meta(META) else null
	zzt = LoadTrace.zz(zzt, "rumour_book.gd register:41")
	if cur == null:
		cur = RumourBook.new()
		session.set_meta(META, cur)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd register:44")
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "rumour_book.gd register:45")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd register:47")
	return cur


func slot(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(s):
		_slots[s] = blank()
	zzt = LoadTrace.zz(zzt, "rumour_book.gd slot:53")
	return _slots[s]


func rumour(s: int, rid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (slot(s)["rumours"] as Dictionary).get(rid, {})


func open_rumours(s: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "rumour_book.gd open_rumours:62")
	var rs: Dictionary = slot(s)["rumours"]
	zzt = LoadTrace.zz(zzt, "rumour_book.gd open_rumours:63")
	var ids: Array = rs.keys()
	zzt = LoadTrace.zz(zzt, "rumour_book.gd open_rumours:64")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "rumour_book.gd open_rumours:65")
	for rid: String in ids:
		if String((rs[rid] as Dictionary)["state"]) == "open":
			out.append(rs[rid])
	zzt = LoadTrace.zz(zzt, "rumour_book.gd open_rumours:68")
	return out


func open_count(s: int) -> int:
	var zzt := Time.get_ticks_usec()
	return open_rumours(s).size()


## The subject ids this slot holds a rumour about (open or resolved): a teller tells something new.
func known_subjects(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd known_subjects:78")
	for r: Dictionary in (slot(s)["rumours"] as Dictionary).values():
		if String(r["state"]) != "faded":
			out[String(r["subject"])] = String(r["rid"])
	zzt = LoadTrace.zz(zzt, "rumour_book.gd known_subjects:81")
	return out


func told_today(s: int, teller_id: String, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	var t: Array = (slot(s)["told"] as Dictionary).get(teller_id, [-1, 0])
	zzt = LoadTrace.zz(zzt, "rumour_book.gd told_today:86")
	return int(t[1]) if int(t[0]) == day else 0


func add(s: int, row: Dictionary, day: int, told_keep: int) -> String:
	var zzt := Time.get_ticks_usec()
	var st := slot(s)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:91")
	var rid := "r%d" % int(st["seq"])
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:92")
	st["seq"] = int(st["seq"]) + 1
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:93")
	var r := row.duplicate(true)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:94")
	r["rid"] = rid
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:95")
	r["state"] = "open"
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:96")
	r["resolved_day"] = -1
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:97")
	(st["rumours"] as Dictionary)[rid] = r
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:98")
	var told: Dictionary = st["told"]
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:99")
	var tid := String(row.get("teller_id", ""))
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:100")
	told[tid] = [day, told_today(s, tid, day) + 1]
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:101")
	while told.size() > told_keep:
		var oldest := ""
		var od := 1 << 62
		for k: String in told.keys():
			if int(told[k][0]) < od or (int(told[k][0]) == od and k < oldest):
				od = int(told[k][0])
				oldest = k
		told.erase(oldest)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd add:109")
	return rid


func resolve(s: int, rid: String, outcome: String, day: int, keep: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var r := rumour(s, rid)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd resolve:114")
	if r.is_empty() or String(r["state"]) != "open" or not (outcome in STATES):
		return false
	zzt = LoadTrace.zz(zzt, "rumour_book.gd resolve:116")
	r["state"] = outcome
	zzt = LoadTrace.zz(zzt, "rumour_book.gd resolve:117")
	r["resolved_day"] = day
	zzt = LoadTrace.zz(zzt, "rumour_book.gd resolve:118")
	_trim(s, keep)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd resolve:119")
	return true


## Open rumours older than fade_days fade. Returns the rids that faded today.
func fade(s: int, today: int, fade_days: int, keep: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "rumour_book.gd fade:125")
	var st := slot(s)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd fade:126")
	if int(st["last_day"]) == today:
		return out
	zzt = LoadTrace.zz(zzt, "rumour_book.gd fade:128")
	st["last_day"] = today
	zzt = LoadTrace.zz(zzt, "rumour_book.gd fade:129")
	for r: Dictionary in open_rumours(s):
		if today - int(r["day"]) >= fade_days:
			r["state"] = "faded"
			r["resolved_day"] = today
			out.append(String(r["rid"]))
	zzt = LoadTrace.zz(zzt, "rumour_book.gd fade:134")
	_trim(s, keep)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd fade:135")
	return out


## Keeps the newest `keep` closed rumours (resolved or faded).
func _trim(s: int, keep: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rs: Dictionary = slot(s)["rumours"]
	zzt = LoadTrace.zz(zzt, "rumour_book.gd _trim:141")
	var closed: Array = []
	zzt = LoadTrace.zz(zzt, "rumour_book.gd _trim:142")
	for r: Dictionary in rs.values():
		if String(r["state"]) != "open":
			closed.append(r)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd _trim:145")
	if closed.size() <= keep:
		return
	zzt = LoadTrace.zz(zzt, "rumour_book.gd _trim:147")
	closed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [int(a["resolved_day"]), String(a["rid"])] < [int(b["resolved_day"]), String(b["rid"])])
	zzt = LoadTrace.zz(zzt, "rumour_book.gd _trim:149")
	for i in closed.size() - keep:
		rs.erase(String((closed[i] as Dictionary)["rid"]))


func hear(s: int, ev: Dictionary, cap: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var h: Array = slot(s)["heard"]
	zzt = LoadTrace.zz(zzt, "rumour_book.gd hear:155")
	var id := String(ev.get("id", ""))
	zzt = LoadTrace.zz(zzt, "rumour_book.gd hear:156")
	for e: Dictionary in h:
		if String(e["id"]) == id:
			return false
	zzt = LoadTrace.zz(zzt, "rumour_book.gd hear:159")
	h.append(ev.duplicate(true))
	zzt = LoadTrace.zz(zzt, "rumour_book.gd hear:160")
	while h.size() > cap:
		h.remove_at(0)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd hear:162")
	return true


func heard(s: int, today: int, fade_days: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "rumour_book.gd heard:167")
	for e: Dictionary in slot(s)["heard"]:
		if today - int(e.get("day", 0)) < fade_days:
			out.append(e)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd heard:170")
	return out


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PLYR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(s: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if s < 0 or not _slots.has(s):
		return {}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd to_dict:194")
	var st: Dictionary = _slots[s]
	zzt = LoadTrace.zz(zzt, "rumour_book.gd to_dict:195")
	return {"schema_version": SCHEMA_VERSION, "rumours": (st["rumours"] as Dictionary).duplicate(true), "told": (st["told"] as Dictionary).duplicate(true),
		"heard": (st["heard"] as Array).duplicate(true), "bought": (st["bought"] as Dictionary).duplicate(), "seq": int(st["seq"]), "last_day": int(st["last_day"])}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "PLYR.rumours needs a slot"}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:202")
	var si := int(s)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:203")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].rumours is not a Dictionary" % si}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:205")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:206")
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:209")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("rumours") is Dictionary) or not (dd.get("told") is Dictionary) or not (dd.get("heard") is Array):
		return {"ok": false, "error": "PLYR[%d].rumours: bad schema" % si}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:211")
	var rs: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:212")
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
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:222")
	var told: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:223")
	for k: Variant in (dd["told"] as Dictionary).keys():
		var t: Variant = dd["told"][k]
		if not (t is Array) or (t as Array).size() != 2:
			return {"ok": false, "error": "PLYR[%d].rumours: told malformed" % si}
		told[String(k)] = [int(t[0]), int(t[1])]
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:228")
	var heard_l: Array = []
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:229")
	for e: Variant in dd["heard"]:
		if not (e is Dictionary) or not ((e as Dictionary).get("pos") is Array):
			return {"ok": false, "error": "PLYR[%d].rumours: heard malformed" % si}
		var ed: Dictionary = (e as Dictionary).duplicate(true)
		ed["day"] = int(ed.get("day", 0))
		ed["pos"] = [int(ed["pos"][0]), int(ed["pos"][1])]
		heard_l.append(ed)
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:236")
	var bought: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:237")
	if dd.get("bought", {}) is Dictionary:
		for k: Variant in (dd.get("bought", {}) as Dictionary).keys():
			bought[String(k)] = int(dd["bought"][k])
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:240")
	_slots[si] = {"rumours": rs, "told": told, "heard": heard_l, "bought": bought, "seq": maxi(1, int(dd.get("seq", 1))), "last_day": int(dd.get("last_day", -1))}
	zzt = LoadTrace.zz(zzt, "rumour_book.gd from_dict:241")
	return {"ok": true, "error": ""}


func state_hash(s: int) -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(to_dict(s))
