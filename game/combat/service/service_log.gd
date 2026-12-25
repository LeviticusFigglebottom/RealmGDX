class_name ServiceLog
extends RefCounted
## Cloud U enlist: each player slot's service in a realm's host (ValleyService). Saved as the GameSession subsystem
## `war_service` (PLYR chunk, per slot: to_dict(slot) / from_dict(slot, d)), as WarCampaignLog is.
##   status      "" | "serving" | "deserter"
##   realm       the realm served (Chronicle faction id), realm_name
##   rank, start, end, bounty (taken at signing), marks, battles, kills, missed (drums)
##   owed, accrued (the day wages are reckoned to), roll (the day last answered), late, spoke
##   call        {army, enemy, due, told} the drum has beaten and is not yet answered ({} = none); `called` pair -> tick
##   march       {army, enemy} in the host's line now ({} = none)
##   notice      {title, body} a card not yet read ({} = none)
##   fine, days_left, ev (the deed), since: a deserter's reckoning
##   told        key -> day: warnings given once; record: past terms [{realm_name, day, how, rank, battles}]
## The object lives on the session (meta), so a scene rebuild keeps it. No player singletons.

const SUB_NAME := "war_service"
const META := &"war_service_log"
const SCHEMA_VERSION := 1
const RECORD_CAP := 12
const CALLED_CAP := 16
const TOLD_CAP := 16
const TEXT_CAP := 1200
const INTS := ["realm", "rank", "start", "end", "bounty", "marks", "battles", "kills", "missed", "owed", "accrued", "roll",
	"fine", "days_left", "ev", "since"]

var _slots: Dictionary = {}
var loads := 0                     # counts from_dict: the node drops what it held from before a load


static func register(session: Object) -> ServiceLog:
	if session == null:
		return null
	var cur: ServiceLog = session.get_meta(META) as ServiceLog if session.has_meta(META) else null
	if cur == null:
		cur = ServiceLog.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> ServiceLog:
	return register(session)


static func blank() -> Dictionary:
	var d := {"status": "", "realm_name": "", "late": false, "spoke": false, "call": {}, "called": {}, "march": {}, "notice": {},
		"told": {}, "record": []}
	for k: String in INTS:
		d[k] = 0
	return d


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


## Ids are 64-bit entity ids: written as decimal strings, so no JSON reader can round them.
func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s) or _slots[s] == blank():
		return {}
	var st: Dictionary = _slots[s]
	var out := {"schema_version": SCHEMA_VERSION, "status": String(st["status"]), "realm_name": String(st["realm_name"]),
		"late": bool(st["late"]), "spoke": bool(st["spoke"]), "call": _ids_out(st["call"] as Dictionary), "march": _ids_out(st["march"] as Dictionary),
		"called": (st["called"] as Dictionary).duplicate(), "told": (st["told"] as Dictionary).duplicate(),
		"notice": (st["notice"] as Dictionary).duplicate(), "record": (st["record"] as Array).duplicate(true)}
	for k: String in INTS:
		out[k] = str(int(st[k])) if k in ["realm", "ev"] else int(st[k])
	return out


static func _ids_out(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		out[k] = str(int(d[k]))
	return out


static func _ints_in(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k: Variant in (v as Dictionary).keys():
			var x: Variant = (v as Dictionary)[k]
			out[String(k)] = (x as String).to_int() if x is String else int(x)
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.war_service needs a slot"}
	var si := int(s)
	loads += 1
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].war_service is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (String(dd.get("status", "?")) in ["", "serving", "deserter"]):
		return {"ok": false, "error": "PLYR[%d].war_service: bad schema" % si}
	var st := blank()
	st["status"] = String(dd["status"])
	st["realm_name"] = String(dd.get("realm_name", "")).left(120)
	st["late"] = bool(dd.get("late", false))
	st["spoke"] = bool(dd.get("spoke", false))
	for k: String in INTS:
		var x: Variant = dd.get(k, 0)
		if not (x is int or x is float or x is String):
			return {"ok": false, "error": "PLYR[%d].war_service: %s is not a number" % [si, k]}
		st[k] = (x as String).to_int() if x is String else int(x)
	st["rank"] = clampi(int(st["rank"]), 0, maxi(0, ServiceTerms.ranks().size() - 1))
	for k: String in ["call", "march", "called", "told"]:
		st[k] = _ints_in(dd.get(k, {}))
	var n: Variant = dd.get("notice", {})
	if n is Dictionary and not (n as Dictionary).is_empty():
		st["notice"] = {"title": String((n as Dictionary).get("title", "")).left(120), "body": String((n as Dictionary).get("body", "")).left(TEXT_CAP)}
	var r: Variant = dd.get("record", [])
	if r is Array:
		for q: Variant in r as Array:
			if q is Dictionary and (st["record"] as Array).size() < RECORD_CAP:
				(st["record"] as Array).append({"realm_name": String((q as Dictionary).get("realm_name", "")), "how": String((q as Dictionary).get("how", "")),
					"day": int((q as Dictionary).get("day", 0)), "rank": int((q as Dictionary).get("rank", 0)), "battles": int((q as Dictionary).get("battles", 0))})
	_slots[si] = st
	return {"ok": true, "error": ""}


## Keeps a tick- or day-stamped map at `cap` entries (the oldest go first).
static func trim(m: Dictionary, cap: int) -> void:
	while m.size() > cap:
		var oldest: Variant = null
		for k: Variant in m:
			if oldest == null or int(m[k]) < int(m[oldest]):
				oldest = k
		m.erase(oldest)
