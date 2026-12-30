class_name WildEncounterLog
extends RefCounted
## Cloud Y part 1: what each player slot met on the road, and the director's pacing for that slot. Saved as the
## GameSession subsystem `wild_encounters` (PLYR chunk, per slot: to_dict(slot) / from_dict(slot, d)).
##
## Per slot:
##   log      newest last, capped at pacing.log_cap: {id, kind, tick, road, choice, outcome, trace, money_delta,
##            text, species, where ("road" | "travel")}
##   memory   the last pacing.memory kinds met (the director does not draw them again)
##   play_s   seconds this slot has played in the valley (the frames' own time, not the valley clock); recent: kind ->
##            play_s when it was last met. No kind is drawn again within pacing.repeat_window_play_min of play
##            (WildEncounterDirector.barred; docs/cloud/y/ENCOUNTERS.md "an hour of play"). Saves from before these
##            two fields load with play 0 and nothing recent.
##   walked_m metres walked outside Belorgard's streets since the journey began; last_m: at the last encounter
##   last_min game minute of the last encounter; checks: the director's check counter (its RNG key)
##   seq      the next encounter id
##   evening  the world's own meeting: owed, met, still to be told of (WildEvening); absent in older saves: nothing owed
##   night    HungryNight's record (plain ints and texts), only in a world whose roads are walked by night
##   sights   TownSights' record (plain ints and texts): what the square holds and his part in its custom
##   way      RoadWeather's record: which of the weather's meetings came today, and who knows him again after one
##   bounty_to the id of the last road fight the watch has paid for (bounty_due / bounty_settle)
##   live     (the save only) the encounter standing before the player, when one waits or is being fought: pack_live.
##            WildEncounters owns it while the valley runs (hold_live: its own Dictionary, read when the save is made)
##            and takes up what a load brings on its first tick after it (has_loaded / take_loaded). One already
##            answered is in the log and is not written; a save without the key loads with nobody on the road.
## Per player slot; the object lives on the session (meta), so a scene rebuild keeps it. No player singletons.

const SUB_NAME := "wild_encounters"
const META := &"wild_encounter_log"
const SCHEMA_VERSION := 1
const INT_FIELDS := ["id", "tick", "money_delta", "count", "town", "town_m"]

var _slots: Dictionary = {}     # slot -> Dictionary (see above)
var _live: Dictionary = {}      # slot -> live encounter: WildEncounters._live itself (hold_live), never a copy
var _loaded: Dictionary = {}    # slot -> the packed live encounter a load brought ({}: none), until it is taken up


## The session's log, created and registered with its GameSession on first use (and again after a rebuilt
## GameSession). ValleySession._register_session_subsystems calls this so a fresh session can load it.
static func register(session: Object) -> WildEncounterLog:
	if session == null:
		return null
	var cur: WildEncounterLog = session.get_meta(META) as WildEncounterLog if session.has_meta(META) else null
	if cur == null:
		cur = WildEncounterLog.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> WildEncounterLog:
	return register(session)


static func blank() -> Dictionary:
	return {"log": [], "memory": [], "walked_m": 0.0, "last_m": 0.0, "last_min": -1.0, "checks": 0, "seq": 1, "play_s": 0.0, "recent": {}, "bounty_to": 0, "evening": {}}


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


func has_slot(s: int) -> bool:
	return _slots.has(s)


## A new journey (ValleySession.boot): the slot is owed its world's own meeting. Never called for a load.
func begin_journey(s: int) -> void:
	slot(s)["evening"] = WildEvening.begin()


## Records one finished encounter: the log, the memory, the stretch restarts.
func record(s: int, entry: Dictionary, pacing: Dictionary) -> void:
	var st := slot(s)
	var lg: Array = st["log"]
	lg.append(entry.duplicate(true))
	var cap := int(pacing.get("log_cap", 48))
	if lg.size() > cap:
		st["log"] = lg.slice(lg.size() - cap)


## The slot's play clock runs on by `dt` real seconds (WildEncounters.on_valley_tick, every frame in the valley).
func add_play(s: int, dt: float) -> void:
	if dt > 0.0 and is_finite(dt):
		var st := slot(s)
		st["play_s"] = float(st.get("play_s", 0.0)) + minf(dt, 1.0)      # a hitch or a load counts as one second at most


## Nobody is met on the road before `secs` more seconds of play (a place just found, a town just left). Not saved: it
## lasts a minute at most.
func hold(s: int, secs: float) -> void:
	var st := slot(s)
	st["hold_until_s"] = maxf(float(st.get("hold_until_s", 0.0)), float(st.get("play_s", 0.0)) + secs)


func play_s(s: int) -> float:
	return float(slot(s).get("play_s", 0.0))


## The kinds the director must not draw for the slot now: the short memory and every kind met within the hour of play.
func barred(s: int, pacing: Dictionary) -> Array:
	var st := slot(s)
	return WildEncounterDirector.barred(pacing, st["memory"], st.get("recent", {}), float(st.get("play_s", 0.0)))


## A kind was met (placed or passed in travel): into the short memory, and stamped with the slot's play clock.
func remember(s: int, kind: String, pacing: Dictionary) -> void:
	var st := slot(s)
	if not (st.get("recent") is Dictionary):
		st["recent"] = {}
	(st["recent"] as Dictionary)[kind] = float(st.get("play_s", 0.0))
	var mem: Array = st["memory"]
	mem.append(kind)
	var n := maxi(1, int(pacing.get("memory", 4)))
	if mem.size() > n:
		st["memory"] = mem.slice(mem.size() - n)


## {trace: count} over the slot's last `window` encounters.
func traces(s: int, window: int) -> Dictionary:
	var out: Dictionary = {}
	var lg: Array = slot(s)["log"]
	for e: Variant in lg.slice(maxi(0, lg.size() - window)):
		var t := String((e as Dictionary).get("trace", ""))
		if t != "":
			out[t] = int(out.get(t, 0)) + 1
	return out


func entries(s: int) -> Array:
	return (slot(s)["log"] as Array).duplicate(true)


## The road fights the watch pays a bounty for: won, and against what makes a road unsafe. The log's `trace` says how a
## meeting ended ("fought" only when the last of them fell: a lost fight is "beaten", one run from is "fled"); a fight
## with the watch itself or a duel is nobody's bounty.
const BOUNTY_KINDS: Array[String] = ["highwaymen", "looters", "cultists", "beast_on_kill", "ghost", "hungry_night"]
const BOUNTY_TRACES: Array[String] = ["fought", "killed_beast", "banished"]


## The slot's won road fights the watch has not paid for yet, oldest first.
func bounty_due(s: int) -> Array:
	var from := int(slot(s).get("bounty_to", 0))
	return (slot(s)["log"] as Array).filter(func(e: Variant) -> bool:
		return e is Dictionary and int((e as Dictionary).get("id", 0)) > from \
			and String((e as Dictionary).get("kind", "")) in BOUNTY_KINDS and String((e as Dictionary).get("trace", "")) in BOUNTY_TRACES)


## The watch has paid for every fight up to now.
func bounty_settle(s: int) -> void:
	for e: Variant in slot(s)["log"]:
		slot(s)["bounty_to"] = maxi(int(slot(s).get("bounty_to", 0)), int((e as Dictionary).get("id", 0)))


# ------------------------------------------------------------------ the live encounter in a save

## The provider's live encounters, by reference: a save reads them as they stand at that moment.
func hold_live(live: Dictionary) -> void:
	_live = live


## Whether a load happened for the slot that the provider has not taken up yet (also when it brought nobody).
func has_loaded(s: int) -> bool:
	return _loaded.has(s)


## What the load brought for the slot, packed ({} for nobody); taken once.
func take_loaded(s: int) -> Dictionary:
	var row: Dictionary = _loaded.get(s, {})
	_loaded.erase(s)
	return row


## Before a load (ValleySession.load_valley): a save with no `wild_encounters` section at all must not keep the journey
## being left. A load that fails puts every slot back (GameSession.restore_subsystems).
static func begin_load(session: Object) -> void:
	var log := WildEncounterLog.of(session)
	if log == null:
		return
	for s: Variant in log._slots.keys():
		log._loaded[s] = {}
	log._slots.clear()


## A live encounter as plain JSON: {} unless it waits or is being fought. Vectors in whole millimetres, the age in
## thousandths of a game minute (the clock after a load need not be the clock of the save).
static func pack_live(e: Dictionary) -> Dictionary:
	var state := String(e.get("state", ""))
	if not (state in ["waiting", "fighting"]):
		return {}
	var out := {"id": int(e["id"]), "kind": String(e["kind"]), "state": state, "road": String(e.get("road", "")),
		"pos": _plain(e["pos"]), "age_mmin": maxi(0, roundi(float(e.get("age_min", 0.0)) * 1000.0)), "sid": int(e.get("sid", 0)),
		"met": bool(e.get("met", false)), "seen": bool(e.get("seen", false))}
	for k: String in ["cast", "hook", "facts", "vars", "ground"]:
		if e.get(k) is Dictionary:
			out[k] = _plain(e[k])
	if e.has("face"):
		out["face_mrad"] = roundi(float(e["face"]) * 1000.0)
	if state == "fighting":
		out["fight_choice"] = String(e.get("fight_choice", ""))
		out["fighters"] = []
		var dead: Dictionary = e.get("dead", {})
		var stand: Dictionary = e.get("stand", {})
		for fid: Variant in e.get("fighters", []):
			var row: Dictionary = (stand.get(fid, {}) as Dictionary).duplicate()
			if dead.has(fid):
				row = {"dead": true}
			(out["fighters"] as Array).append(_plain(row))
	return out


## The live encounter of a packed one (no bodies; the provider sets born_min); {} when it is not one.
static func unpack_live(row: Dictionary) -> Dictionary:
	var pos: Variant = _back(row.get("pos"))
	if not (pos is Vector3) or int(row.get("id", 0)) <= 0 or not (String(row.get("state", "")) in ["waiting", "fighting"]):
		return {}
	var e := {"id": int(row["id"]), "kind": String(row.get("kind", "")), "state": String(row["state"]), "road": String(row.get("road", "")),
		"pos": pos, "age_min": float(row.get("age_mmin", 0)) / 1000.0, "sid": int(row.get("sid", 0)),
		"met": bool(row.get("met", false)), "seen": bool(row.get("seen", false)), "fighters": [], "nodes": []}
	for k: String in ["cast", "hook", "facts", "vars", "ground"]:
		var v: Variant = _back(row.get(k))
		if v is Dictionary:
			e[k] = v
		elif k != "ground":
			e[k] = {}
	for k: Variant in (e["facts"] as Dictionary).keys():
		e["facts"][k] = float(e["facts"][k])
	for part: String in ["cast", "vars"]:               # the counts and sums the words are filled with: "3", never "3.0"
		for k: Variant in (e[part] as Dictionary).keys():
			var n: Variant = e[part][k]
			if n is float and is_equal_approx(n, roundf(n)):
				e[part][k] = int(roundf(n))
	if row.has("face_mrad"):
		e["face"] = float(row["face_mrad"]) / 1000.0
	if String(e["state"]) == "fighting":
		e["fight_choice"] = String(row.get("fight_choice", ""))
		e["rows"] = _back(row.get("fighters", []))
	return e


## Plain JSON of a value: dictionaries with text keys, arrays, numbers, text; a Vector3 as {"mm": [x, y, z]}; anything
## a save cannot hold (a node, an endless number) as null.
static func _plain(v: Variant) -> Variant:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return v
		TYPE_FLOAT:
			return v if is_finite(v) else null
		TYPE_STRING_NAME:
			return String(v)
		TYPE_VECTOR3:
			var p: Vector3 = v
			return {"mm": [roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0)]} if p.is_finite() else null
		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for k: Variant in (v as Dictionary).keys():
				out[String(k)] = _plain(v[k])
			return out
		TYPE_ARRAY:
			return (v as Array).map(_plain)
	return null


## Whole numbers again after JSON made floats of them.
static func _whole(v: Variant) -> Variant:
	if v is float:
		return roundi(v)
	if v is Array:
		return (v as Array).map(_whole)
	if v is Dictionary:
		var out: Dictionary = {}
		for k: Variant in (v as Dictionary).keys():
			out[String(k)] = _whole(v[k])
		return out
	return v


static func _back(v: Variant) -> Variant:
	if v is Array:
		return (v as Array).map(_back)
	if not (v is Dictionary):
		return v
	var d: Dictionary = v
	if d.size() == 1 and d.get("mm") is Array and (d["mm"] as Array).size() == 3:
		var a: Array = d["mm"]
		return Vector3(float(a[0]), float(a[1]), float(a[2])) / 1000.0
	var out: Dictionary = {}
	for k: Variant in d.keys():
		out[k] = _back(d[k])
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
	_loaded.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s):
		return {}
	var st: Dictionary = _slots[s]
	var out := {"schema_version": SCHEMA_VERSION, "log": (st["log"] as Array).duplicate(true), "memory": (st["memory"] as Array).duplicate(),
		"walked_mm": roundi(float(st["walked_m"]) * 1000.0), "last_mm": roundi(float(st["last_m"]) * 1000.0),
		"last_min": roundi(float(st["last_min"])), "checks": int(st["checks"]), "seq": int(st["seq"]), "bounty_to": int(st.get("bounty_to", 0)),
		"play_ms": roundi(float(st.get("play_s", 0.0)) * 1000.0), "recent_ms": _recent_ms(st.get("recent", {})),
		"last_play_ms": roundi(float(st.get("last_play_s", 0.0)) * 1000.0)}
	var live: Dictionary = (_loaded[s] as Dictionary).duplicate(true) if _loaded.has(s) else pack_live(_live.get(s, {}))
	if not live.is_empty():
		out["live"] = live
	var own := WildEvening.pack(st)
	if not own.is_empty():
		out["evening"] = own
	if st.get("night") is Dictionary and not (st["night"] as Dictionary).is_empty():
		out["night"] = _plain(st["night"])
	if st.get("sights") is Dictionary and not (st["sights"] as Dictionary).is_empty():
		out["sights"] = _plain(st["sights"])
	if st.get("way") is Dictionary:
		out["way"] = _plain(st["way"])
	return out


static func _recent_ms(r: Variant) -> Dictionary:
	var out: Dictionary = {}
	if r is Dictionary:
		var keys: Array = (r as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			out[String(k)] = roundi(float((r as Dictionary)[k]) * 1000.0)
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.wild_encounters needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].wild_encounters is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		_loaded[si] = {}
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("log") is Array) or not (dd.get("memory") is Array):
		return {"ok": false, "error": "PLYR[%d].wild_encounters: bad schema" % si}
	var mem: Array = []
	for k: Variant in dd["memory"]:
		mem.append(String(k))
	var lg: Array = []
	for e: Variant in dd["log"]:
		if e is Dictionary:
			var row: Dictionary = (e as Dictionary).duplicate(true)
			for k: String in INT_FIELDS:
				if row.has(k):
					row[k] = int(row[k])         # a save's JSON numbers come back as floats
			lg.append(row)
	var recent: Dictionary = {}
	var rm: Variant = dd.get("recent_ms", {})              # absent in saves from before the hour of play: nothing recent
	if rm is Dictionary:
		for k: Variant in (rm as Dictionary).keys():
			recent[String(k)] = float((rm as Dictionary)[k]) / 1000.0
	_slots[si] = {"log": lg, "memory": mem, "walked_m": float(dd.get("walked_mm", 0)) / 1000.0,
		"last_m": float(dd.get("last_mm", 0)) / 1000.0, "last_min": float(dd.get("last_min", -1)),
		"checks": int(dd.get("checks", 0)), "seq": maxi(1, int(dd.get("seq", 1))),
		"bounty_to": int(dd.get("bounty_to", 0)),          # absent in older saves: the watch has paid for nothing yet
		"play_s": float(dd.get("play_ms", 0)) / 1000.0, "recent": recent, "evening": WildEvening.unpack(dd.get("evening")),
		"last_play_s": float(dd.get("last_play_ms", 0)) / 1000.0}      # absent in older saves: the stretch counts as run
	if dd.get("night") is Dictionary:                    # absent in older saves and in worlds without such nights
		_slots[si]["night"] = _whole(dd["night"])
	if dd.get("sights") is Dictionary:                   # absent in older saves: the square is what the world makes it
		_slots[si]["sights"] = _whole(dd["sights"])
	if dd.get("way") is Dictionary:                      # absent in older saves: no such meeting yet, and nobody who knows him
		_slots[si]["way"] = RoadWeather.unpack(_whole(dd["way"]))
	var live: Variant = dd.get("live")                   # absent in older saves and when nobody stands: nobody
	_loaded[si] = (live as Dictionary).duplicate(true) if live is Dictionary else {}
	return {"ok": true, "error": ""}
