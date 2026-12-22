class_name LineMemory
extends RefCounted
## What the player has heard today (docs/cloud/x/VOICE.md sections 5 and 6): no one says the same line to the player
## twice in one game day, and the line said fits the moment.
##
## One memory for the walked valley's spoken pools that are not the dialogue grammar: companions (their talk, their
## word after a deed, at camp, in the rain, at night, after a fight), the valley's residents and the people on its
## roads (AmbientBarkGate), and the town barks (ValleyDeeds.town_bark_line). The grammar's own pools (greetings, the
## BarkDirector's barks, TownTalk) keep the same rule through DialogueMemory.heard_today, which the grammar asks before
## it picks a fragment.
##
## A line is remembered by its pool and the hash of its text as written (before names are filled in), with the game
## day it was heard. pick() takes the lines of one pool, the moment's context tags and the speaker, and returns one
## line the player has not heard today, chosen by weight:
##   - a line tagged with a weather (rain, snow, storm, fog, dry), a time of day (dawn, day, dusk, night) or a mood
##     (warm, loyal, strained) is said only when the moment has one of its tags in that group, and is preferred then
##     (MATCH);
##   - any other tag (a mood, a station, a companion's nature, the last thing that happened) that the moment carries
##     multiplies the line's weight by MATCH;
##   - when every line that fits has been heard today, a passer-by says nothing (quiet_when_spent) and anyone asked
##     says the one heard longest ago (a pool too small for the day: the test and the voice lint catch it).
## The draw is RealmRng (STREAM_CNT_TEXT, keyed by the day and the slot's own count of lines heard): the same save
## hears the same lines. No raw randomness.
##
## A GameSession subsystem ("line_memory", PLYR chunk, per slot): the lines heard today and yesterday, and the count.
## Without a session (an inn scene, a headless model test) it remembers for as long as it lives, on `day`.

const SUB_NAME := "line_memory"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const KEEP_DAYS := 1                 # yesterday's lines are kept too (a load at 23:59 still knows them), older go
const MAX_PER_SLOT := 2048
const MATCH := 3.0
const GROUPS := {
	"weather": ["rain", "snow", "storm", "fog", "dry"],
	"time": ["dawn", "day", "dusk", "night"],
	"mood": ["warm", "loyal", "strained"],
}
## Tests only (test_voice_lines, the planted fault): true forgets everything, as before the memory.
static var planted_off := false

var session: Object = null           # ValleySession (duck-typed): the day comes from its Chronicle
var day := 0                         # the day when there is no session
var world_seed := 1
var _slots: Dictionary = {}          # slot -> {heard: {key: day * SEQ + seq}, seq: int}
const SEQ := 1000000


static func register(p_session: Object) -> LineMemory:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is LineMemory:
		(cur as LineMemory).session = p_session
		return cur as LineMemory
	var m := LineMemory.new()
	m.session = p_session
	gs.register_subsystem(SUB_NAME, m)
	return m


static func of(p_session: Object) -> LineMemory:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null and is_instance_valid(p_session) else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is LineMemory:
		return cur as LineMemory
	return register(p_session)


## The game day now: the session's Chronicle, else `day`.
func today() -> int:
	var ch: Object = session.get(&"chronicle") as Object if session != null and is_instance_valid(session) else null
	if ch != null and ch.has_method(&"get_tick"):
		return maxi(0, int(ch.call(&"get_tick"))) / TICKS_PER_DAY
	return day


func _seed() -> int:
	var gs: Object = session.get(&"game_session") as Object if session != null and is_instance_valid(session) else null
	return int(gs.get(&"world_seed")) if gs != null else world_seed


## The key a line is remembered by: its pool and the hash of its text as written.
static func key_of(pool: String, text: String) -> String:
	return "%s#%08x" % [pool, text.hash() & 0xFFFFFFFF]


## A line of a pool as {t, tags, w}: a String, or {"t": ..., "tags": [...], "w": ...}.
static func norm(line: Variant) -> Dictionary:
	if line is Dictionary:
		var d: Dictionary = line
		return {"t": String(d.get("t", "")), "tags": d.get("tags", []) if d.get("tags", []) is Array else [], "w": float(d.get("w", 1.0))}
	return {"t": String(line), "tags": [], "w": 1.0}


## The weight of a line for the moment's tags: 0 when a weather or time tag of the line does not hold now.
static func weight(line: Dictionary, tags: Array) -> float:
	var w := float(line.get("w", 1.0))
	var lt: Array = line.get("tags", [])
	if lt.is_empty():
		return w
	for g: String in GROUPS:
		var grp: Array = GROUPS[g]
		var wants := false
		var hit := false
		for t_v: Variant in lt:
			if String(t_v) in grp:
				wants = true
				if t_v in tags:
					hit = true
		if wants and not hit:
			return 0.0
		if hit:
			w *= MATCH
	for t_v: Variant in lt:
		var t := String(t_v)
		if t in GROUPS["weather"] or t in GROUPS["time"] or t in GROUPS["mood"]:
			continue
		if t in tags:
			w *= MATCH
	return w


func _st(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {"heard": {}, "seq": 0}
	return _slots[slot]


## Whether `slot`'s player heard the line `key` on day `on_day` (today by default).
func heard_today(slot: int, key: String, on_day: int = -1) -> bool:
	if planted_off:
		return false
	var d := today() if on_day < 0 else on_day
	var h: Dictionary = (_st(slot)["heard"] as Dictionary)
	return h.has(key) and int(h[key]) / SEQ == d


## Notes that `slot`'s player heard the line `key` today.
func hear(slot: int, key: String, on_day: int = -1) -> void:
	if planted_off:
		return
	var d := today() if on_day < 0 else on_day
	var st := _st(slot)
	st["seq"] = (int(st["seq"]) + 1) % SEQ
	var h: Dictionary = st["heard"]
	h[key] = d * SEQ + int(st["seq"])
	if h.size() > MAX_PER_SLOT:
		_prune(slot, d)


func _prune(slot: int, d: int) -> void:
	var h: Dictionary = _st(slot)["heard"]
	for k: String in h.keys():
		if int(h[k]) / SEQ < d - KEEP_DAYS:
			h.erase(k)


## One line of `pool` for `slot`'s player. ctx: tags (Array of the moment's tags), speaker (int, whose voice: keys
## the draw), day (int, default today()), quiet_when_spent (bool: {} instead of a repeat, for a passer-by who has
## nothing new to say). Returns {text, index, key, repeat} ({} for an empty pool); `text` is the line as written
## (fill its names after). `repeat` is true when every line that fits was heard today already.
func pick(slot: int, pool: String, lines: Array, ctx: Dictionary = {}) -> Dictionary:
	if lines.is_empty():
		return {}
	var d := int(ctx.get("day", today()))
	var tags: Array = ctx.get("tags", [])
	var idx: Array = []
	var w: Array = []
	for i in lines.size():
		var ln := norm(lines[i])
		if String(ln["t"]) == "":
			continue
		var wt := weight(ln, tags)
		if wt > 0.0:
			idx.append(i)
			w.append(wt)
	if idx.is_empty():                       # nothing fits the moment: any line, as written
		for i in lines.size():
			if String(norm(lines[i])["t"]) != "":
				idx.append(i)
				w.append(1.0)
	if idx.is_empty():
		return {}
	var h: Dictionary = _st(slot)["heard"]
	var fresh: Array = []
	var fw: Array = []
	for k in idx.size():
		var key := key_of(pool, String(norm(lines[int(idx[k])])["t"]))
		if not heard_today(slot, key, d):
			fresh.append(idx[k])
			fw.append(w[k])
	var chosen := -1
	var repeat := false
	var st := _st(slot)
	if fresh.is_empty():
		if bool(ctx.get("quiet_when_spent", false)):
			return {}
		repeat = true
		var oldest := 1 << 62
		for i_v: Variant in idx:
			var v := int(h.get(key_of(pool, String(norm(lines[int(i_v)])["t"])), 0))
			if v < oldest:
				oldest = v
				chosen = int(i_v)
	else:
		var ent := int(ctx.get("speaker", 0)) ^ (pool.hash() << 8) ^ slot
		var at := RealmRng.pick_weighted(fw, _seed(), ent, RealmRng.STREAM_CNT_TEXT, d, int(st["seq"]))
		chosen = int(fresh[maxi(0, at)])
	var text := String(norm(lines[chosen])["t"])
	var key := key_of(pool, text)
	hear(slot, key, d)
	return {"text": text, "index": chosen, "key": key, "repeat": repeat}


## The moment's tags from the walked valley: the weather ("rain", "snow", "storm", "fog" or "dry") and the time of
## day ("dawn", "day", "dusk", "night") at `minute` of the day.
static func moment_tags(weather_state: String, minute: int) -> Array:
	var out: Array = []
	match weather_state:
		"rain", "storm", "thunderstorm", "drizzle":
			out.append("rain")
			if weather_state != "rain" and weather_state != "drizzle":
				out.append("storm")
		"snow", "blizzard":
			out.append("snow")
		"fog":
			out.append("fog")
			out.append("dry")
		_:
			out.append("dry")
	out.append(time_band(minute))
	return out


## dawn 05:30-08:00, day to 17:30, dusk to 20:30, night after.
static func time_band(minute: int) -> String:
	var m := posmod(minute, TICKS_PER_DAY)
	if m < 330 or m >= 1230:
		return "night"
	if m < 480:
		return "dawn"
	if m >= 1050:
		return "dusk"
	return "day"


## The moment's tags for a walked valley node (its session's weather, its clock).
static func moment_of(lv: Node) -> Array:
	var ws := "clear"
	var s: Variant = lv.get(&"session") if lv != null else null
	if s != null and is_instance_valid(s):
		var w: Variant = (s as Object).get(&"weather_sim")
		if w != null and is_instance_valid(w):
			ws = String((w as Object).get(&"weather_state"))
	return moment_tags(ws, FlagonDoor.valley_minute_of_day(lv) if lv != null else 720)


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(slot: int) -> void:
	_slots.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0 or not _slots.has(slot):
		return {}
	var st: Dictionary = _slots[slot]
	var h: Dictionary = st["heard"]
	if h.is_empty():
		return {}
	var d := today()
	var keys: Array = h.keys()
	keys.sort()
	var out := {}
	for k: String in keys:
		if int(h[k]) / SEQ >= d - KEEP_DAYS:
			out[k] = int(h[k])
	return {"schema_version": SCHEMA_VERSION, "heard": out, "seq": int(st["seq"])}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PLYR.line_memory needs a slot"}
	var s := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].line_memory is not a Dictionary" % s}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].line_memory: bad schema" % s}
	var h := {}
	var hi: Variant = dd.get("heard", {})
	if hi is Dictionary:
		for k_v: Variant in (hi as Dictionary):
			var v: Variant = (hi as Dictionary)[k_v]
			if (v is int or v is float) and int(v) >= 0:
				h[String(k_v)] = int(v)
	_slots[s] = {"heard": h, "seq": clampi(int(dd.get("seq", 0)), 0, SEQ - 1)}
	return {"ok": true, "error": ""}
