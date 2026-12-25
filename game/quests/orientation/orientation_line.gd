class_name OrientationLine
extends RefCounted
## The orientation questline "The Road In" (lane prod-quest; docs/slice/prod-quest/README.md): eight authored steps
## from the meadow road to the barrow mouth. Not a second quest engine: each step is written into the
## player's journal (PlayerQuestLog, the journal screen's source, `quest_kind = "orientation"`), pinned on the map the
## way ValleyQuestBoard pins (ValleySurfaces `add_map_pin`), and pays through the one purse (ValleySurfaces +
## ValleyPurse) and the slot's ItemLedger. This class holds the line's per-slot progress and its rules; the scene
## glue (ValleyOrientation) feeds it counters from real game events (`record`, `set_fact`).
##
## A GameSession subsystem ("orientation", chunk PLYR, per slot), registered by ValleySession so Continue, the
## autosave ring and realm-travel snapshots carry it. Whole numbers and strings only (JSON keeps them exact; item ids
## as hex). Per player slot; no singletons; no RNG.

signal step_started(slot: int, step_id: String)
signal step_completed(slot: int, step_id: String)
signal line_finished(slot: int, how: String)

const SUB_NAME := "orientation"
const SCHEMA_VERSION := 1
const DATA_PATH := "res://quests/data/orientation.json"
const FLAVOURS: Array[String] = ["blade", "bow", "staff", "hybrid"]
const QUEST_PREFIX := "orient_"
const QUEST_KIND := "orientation"
## Status values of a slot's line.
const ST_OFFERED := "offered"      # the start card is up (Show me / I know these roads)
const ST_ACTIVE := "active"
const ST_COMPLETE := "complete"
const ST_SKIPPED := "skipped"

static var _data_cache: Dictionary = {}

var _slots: Dictionary = {}         # player_slot -> state Dictionary (see _new_state)
var _session_ref: WeakRef = null
var _road_tracked: Dictionary = {}      # slot -> the step just closed was the quest he tracked (between two steps only)
## Live world positions of the line's places (id -> Vector3), set by the scene; data fallbacks otherwise.
var places: Dictionary = {}
## A horse grant for the skip and the earn path: Callable(slot) -> bool (ValleyOrientation wires prod-mount's API).
var grant_horse: Callable = Callable()

var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null


# ------------------------------------------------------------------ data

static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _data_cache.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data_cache = parsed
	zzt = LoadTrace.zz(zzt, "orientation_line.gd data:56")
	return _data_cache


static func steps() -> Array:
	var zzt := Time.get_ticks_usec()
	return data().get("steps", []) as Array


static func step_count() -> int:
	var zzt := Time.get_ticks_usec()
	return steps().size()


static func step_ids() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_ids:69")
	for s: Dictionary in steps():
		out.append(String(s.get("id", "")))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_ids:71")
	return out


static func step_index(step_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	var ids := step_ids()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_index:76")
	return ids.find(step_id)


static func step_def(step_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for s: Dictionary in steps():
		if String(s.get("id", "")) == step_id:
			return s
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_def:83")
	return {}


static func normalize_flavour(f: String) -> String:
	var zzt := Time.get_ticks_usec()
	var v := f.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd normalize_flavour:88")
	return v if v in FLAVOURS else "blade"


## A flavoured field: `field` is a Dictionary keyed by flavour with a "default", or a plain value.
static func flavoured(v: Variant, flavour: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v is Dictionary:
		var d: Dictionary = v
		if d.has(flavour):
			return d[flavour]
		return d.get("default", null)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd flavoured:98")
	return v


static func step_text(step_id: String, field: String, flavour: String) -> String:
	var zzt := Time.get_ticks_usec()
	var v: Variant = flavoured(step_def(step_id).get(field, ""), flavour)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_text:103")
	return hours_words(String(v)) if v != null else ""


## Full dark, by the clock (AtmosphereRig: the blue of dusk is gone by 20:30, first light is at five).
const DARK_FROM_MIN := 20 * 60 + 30
const DARK_UNTIL_MIN := 5 * 60


## Whether it is dark at minute `minute_of_day`: the valley's one idea of dark. The goal's words here and every place that
## opens or shuts with the light (WildPlaces.in_hours) ask this (QA audit 4 #7: at 20:16 nobody worked "in the dark" at
## the weir, and at 20:43 the sky over the shrine was "too bright to read").
static func is_dark(minute_of_day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var m := posmod(minute_of_day, 1440)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd is_dark:116")
	return m >= DARK_FROM_MIN or m < DARK_UNTIL_MIN


## The step's objective at minute `minute_of_day`: after dark its `objective_after_dark` when it has one, so a goal that
## says "before full dark" is never still asked for at night (QA audit 2 #5). `now` (ValleyOrientation.step_now): what
## stands in the step's way at this hour, or which part of it is on; the step's `objective_<now>` when it has one.
static func objective_at(step_id: String, flavour: String, minute_of_day: int, now := "") -> String:
	var zzt := Time.get_ticks_usec()
	var held := step_text(step_id, "objective_" + now, flavour) if now != "" else ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd objective_at:124")
	if held != "":
		return held
	zzt = LoadTrace.zz(zzt, "orientation_line.gd objective_at:126")
	if is_dark(minute_of_day):
		var late := step_text(step_id, "objective_after_dark", flavour)
		if late != "":
			return late
	zzt = LoadTrace.zz(zzt, "orientation_line.gd objective_at:130")
	return step_text(step_id, "objective", flavour)


## Is the good the step sends the player to buy dear today (cloud W: a world that opens in a dearth)? Then the step's
## "dear" words are said instead (dear_good, dear_at_bp of its base price), and who sent him pays what it cost.
func is_dear(sid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var good := String(step_def(sid).get("dear_good", ""))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd is_dear:137")
	var surf: Object = session.get(&"surfaces") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "orientation_line.gd is_dear:138")
	if good == "" or surf == null:
		return false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd is_dear:140")
	var mult: Dictionary = (surf.get(&"market") as Dictionary).get("price_mult_bp", {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd is_dear:141")
	return int(mult.get(StringName(good), 0)) >= int(step_def(sid).get("dear_at_bp", 25000))


## The key the step's words are picked by: the player's own flavour, or "dear" on a step whose errand is dear today
## (a field without a "dear" line falls back to its default).
## One who lives here already is not spoken to as one off the road, on the steps that have words for it (`resident`).
func words_key(slot: int, sid: String) -> String:
	var zzt := Time.get_ticks_usec()
	if is_dear(sid):
		return "dear"
	zzt = LoadTrace.zz(zzt, "orientation_line.gd words_key:150")
	var body: Variant = step_def(sid).get("body")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd words_key:151")
	return "resident" if is_resident(slot) and body is Dictionary and (body as Dictionary).has("resident") else flavour(slot)


## The slot lives the life of somebody of the town (New Journey's take-over).
func is_resident(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return String((_slots.get(slot, {}) as Dictionary).get("drive", "")) == "resident"


## slot -> {title, body} of the start choice for one who lives here (ValleyOrientation.road_offer); not saved.
var resident_offer: Dictionary = {}


## The dear good itself is in the player's pack: only then is it paid for, and thanked for.
func brought_dear(slot: int, sid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return is_dear(sid) and int((session.get(&"surfaces") as Object).call(&"goods_of", slot, StringName(String(step_def(sid).get("dear_good", ""))))) > 0


func done_words(slot: int, sid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var done: Variant = step_def(sid).get("done")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd done_words:170")
	var home := is_resident(slot) and done is Dictionary and (done as Dictionary).has("resident")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd done_words:171")
	return step_text(sid, "done", "dear" if brought_dear(slot, sid) else ("resident" if home else flavour(slot)))


## Slot -> the present part of its step (ValleyOrientation.step_now), set by the valley every tick; not saved.
var step_now := {}


## Keeps the open step's line in the journal the same as the goal on the screen.
func sync_objective(slot: int, minute_of_day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sid := current_step_id(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd sync_objective:181")
	var s := session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd sync_objective:182")
	if sid == "" or s == null or s.get(&"quest_log") == null:
		return
	zzt = LoadTrace.zz(zzt, "orientation_line.gd sync_objective:184")
	(s.get(&"quest_log") as PlayerQuestLog).set_objective(slot, QUEST_PREFIX + sid, objective_at(sid, flavour(slot), minute_of_day, String(step_now.get(slot, ""))))


static var _hours_cache := {}

## `{hours:<resident key>:<activity>}` in a step's words: when that resident is at it, read from his schedule
## (data/ai/belorgard_residents.json through ResidentScheduleTable) and said in the calendar's own words
## (CalendarHud.phase_for_hour): "from Morning into Noon, 08:00 to 13:00". So the card never names hours the
## schedule does not keep.
static func hours_words(t: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not t.contains("{hours:"):
		return t
	zzt = LoadTrace.zz(zzt, "orientation_line.gd hours_words:196")
	var re := RegEx.create_from_string("\\{hours:([a-z0-9_]+):([a-z0-9_]+)\\}")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd hours_words:197")
	var out := t
	zzt = LoadTrace.zz(zzt, "orientation_line.gd hours_words:198")
	for m: RegExMatch in re.search_all(t):
		var tok := m.get_string()
		if not _hours_cache.has(tok):
			_hours_cache[tok] = _span_words(m.get_string(1), m.get_string(2))
		out = out.replace(tok, String(_hours_cache[tok]))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd hours_words:203")
	return out


@warning_ignore("integer_division")
static func _span_words(key: String, activity: String) -> String:
	var zzt := Time.get_ticks_usec()
	var table := ResidentScheduleTable.new(1, false)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:209")
	var best := Vector2i(-1, -1)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:210")
	var start := -1
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:211")
	for i in 49:                           # half hours over the day; 48 closes a span that runs to midnight
		var on := false
		if i < 48:
			on = String(table.at(key, i * 30).get("activity", "")) == activity
		if on and start < 0:
			start = i
		elif not on and start >= 0:
			if best.x < 0 or i - start > best.y - best.x:
				best = Vector2i(start, i)
			start = -1
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:221")
	if best.x < 0:
		return ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:223")
	var a := best.x * 30
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:224")
	var b := best.y * 30
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:225")
	var p0 := CalendarHud.phase_for_hour(a / 60)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:226")
	var p1 := CalendarHud.phase_for_hour((b - 1) / 60)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:227")
	var when := ("through the %s" % p0) if p0 == p1 else ("from %s into %s" % [p0, p1])
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _span_words:228")
	return "%s, %02d:%02d to %02d:%02d" % [when, a / 60, a % 60, (b / 60) % 24, b % 60]


## The step's requirements for `flavour`: counter -> amount.
static func requirements(step_id: String, flavour: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = flavoured(step_def(step_id).get("requires", {}), flavour)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd requirements:234")
	return (v as Dictionary).duplicate() if v is Dictionary else {}


static func lesson_order(flavour: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var v: Variant = flavoured(step_def("yard").get("lesson_order", {}), flavour)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd lesson_order:239")
	return (v as Array).duplicate() if v is Array else []


## The lesson that stands in this world where the data's `lesson` has no place: where the town forbids the lesson's spell (Dark
## Age: MagicLaw), its own teacher does not order it. {lesson, most} of the step's `instead`, {} where the lesson stands.
## Asked of the law every time, so a people, a preset or a pack that forbids it needs no row here. A lesson he has already
## learnt stays learnt.
func instead(slot: int, sid: String, lesson: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row: Variant = (step_def(sid).get("instead", {}) as Dictionary).get(lesson)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd instead:248")
	if not (row is Dictionary) or session == null or planted_blind_teacher:
		return {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd instead:250")
	if count(slot, sid, lesson) >= int(requirements(sid, flavour(slot)).get(lesson, 1)):
		return {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd instead:252")
	return row as Dictionary if MagicLaw.forbids(session, (row as Dictionary).get("where_forbidden", {})) else {}


static var planted_blind_teacher := false      # tests: the teacher who does not know his realm's law


## What `slot` needs for step `sid` in this world: `requirements` with the lessons that stand `instead`.
func needs(slot: int, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd needs:261")
	var req := requirements(sid, flavour(slot))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd needs:262")
	for k: String in req:
		var other := instead(slot, sid, k)
		if other.is_empty():
			out[k] = req[k]
		else:
			out[String(other["lesson"])] = mini(int(req[k]), int(other["most"]))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd needs:268")
	return out


## The order the yard teaches `slot` in, in this world.
func lessons_for(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return lesson_order(flavour(slot)).map(func(k: String) -> String: return String(instead(slot, "yard", k).get("lesson", k)))


static func lesson_text(lesson: String, field: String, flavour: String) -> String:
	var zzt := Time.get_ticks_usec()
	var l: Dictionary = (data().get("lessons", {}) as Dictionary).get(lesson, {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd lesson_text:278")
	var v: Variant = flavoured(l.get(field, ""), flavour)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd lesson_text:279")
	return String(v) if v != null else ""


## Talk lines the dialogue system shows for `speaker_key` while `step_id` is active (data for ValleyTalk; WS3).
static func talk_lines(speaker_key: String, step_id: String, flavour: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var sp: Dictionary = (data().get("talk", {}) as Dictionary).get(speaker_key, {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd talk_lines:285")
	var v: Variant = flavoured(sp.get(step_id, {}), flavour)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd talk_lines:286")
	return (v as Array).duplicate() if v is Array else []


static func place_label(place_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((data().get("places", {}) as Dictionary).get(place_id, {}) as Dictionary).get("label", place_id))


static func step_reward(step_id: String, flavour: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = (step_def(step_id).get("reward", {}) as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_reward:295")
	if r.has("item_by_flavour"):
		r["item"] = String(flavoured(r["item_by_flavour"], flavour))
		r.erase("item_by_flavour")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_reward:298")
	return r


# ------------------------------------------------------------------ GameSession subsystem

## Registers the line on `session.game_session` (ValleySession._register_session_subsystems); idempotent.
static func register(p_session: Object) -> OrientationLine:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get("game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "orientation_line.gd register:306")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "orientation_line.gd register:308")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd register:309")
	if cur is OrientationLine:
		(cur as OrientationLine).session = p_session
		return cur as OrientationLine
	zzt = LoadTrace.zz(zzt, "orientation_line.gd register:312")
	var l := OrientationLine.new()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd register:313")
	l.session = p_session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd register:314")
	gs.register_subsystem(SUB_NAME, l)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd register:315")
	return l


static func of(p_session: Object) -> OrientationLine:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get("game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "orientation_line.gd of:320")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "orientation_line.gd of:322")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd of:323")
	if cur is OrientationLine:
		if (cur as OrientationLine).session == null:
			(cur as OrientationLine).session = p_session
		return cur as OrientationLine
	zzt = LoadTrace.zz(zzt, "orientation_line.gd of:327")
	return register(p_session)


func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PLYR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(_slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func to_dict(slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or not _slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd to_dict:349")
	return _canonical(_slots[slot])


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot is int):
		return {"ok": false, "error": "PLYR.orientation needs a slot"}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:355")
	var s := int(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:356")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].orientation is not a Dictionary" % s}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:358")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:359")
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:362")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].orientation schema_version %s" % [s, str(dd.get("schema_version", "?"))]}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:364")
	var st := _new_state(String(dd.get("flavour", "blade")))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:365")
	for k: String in st.keys():
		if not dd.has(k):
			continue
		var v: Variant = dd[k]
		match typeof(st[k]):
			TYPE_INT:
				st[k] = int(v)
			TYPE_BOOL:
				st[k] = bool(v)
			TYPE_STRING:
				st[k] = String(v)
			TYPE_ARRAY:
				var arr: Array = []
				if v is Array:
					for e: Variant in v:
						arr.append(String(e))
				st[k] = arr
			TYPE_DICTIONARY:
				var dc: Dictionary = {}
				if v is Dictionary:
					for kk: Variant in (v as Dictionary).keys():
						dc[String(kk)] = int((v as Dictionary)[kk])
				st[k] = dc
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:388")
	st["flavour"] = normalize_flavour(String(st["flavour"]))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:389")
	_slots[s] = st
	zzt = LoadTrace.zz(zzt, "orientation_line.gd from_dict:390")
	return {"ok": true, "error": ""}


static func _canonical(st: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _canonical:395")
	var keys := st.keys()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _canonical:396")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _canonical:397")
	for k: Variant in keys:
		var v: Variant = st[k]
		if v is Dictionary:
			var dk := (v as Dictionary).keys()
			dk.sort()
			var dc: Dictionary = {}
			for kk: Variant in dk:
				dc[String(kk)] = int((v as Dictionary)[kk])
			out[String(k)] = dc
		elif v is Array:
			out[String(k)] = (v as Array).duplicate()
		else:
			out[String(k)] = v
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _canonical:410")
	return out


## What Marta Quillfeather knows of him: nothing yet, that he slept in her house (she has not spoken with him), or they spoke.
const MARTA_NEW := 0
const MARTA_GUEST := 1
const MARTA_KNOWS := 2

func marta_knows(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int((_slots.get(slot, {}) as Dictionary).get("marta", MARTA_NEW))


## She learns, and does not forget.
func marta_learns(slot: int, what: int) -> void:
	var zzt := Time.get_ticks_usec()
	if _slots.has(slot):
		_slots[slot]["marta"] = maxi(marta_knows(slot), what)


## Her first words to one she knows of already (`knows`), in the place of a stranger's greeting; `tie` is what is between them
## ("" for nothing). "" when there are none.
static func marta_words(knows: int, tie: String, item: String) -> String:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = data().get("marta_first_words", {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd marta_words:432")
	var set_v: Dictionary = d.get("guest" if knows == MARTA_GUEST else "spoken", {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd marta_words:433")
	return String(set_v.get(tie, set_v.get("default", ""))).format({"item": item})


func _new_state(flavour: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {
		"schema_version": SCHEMA_VERSION,
		"status": ST_OFFERED,
		"flavour": normalize_flavour(flavour),
		"step": 0,
		"progress": {},           # counters of the current step
		"ahead": {},              # "step.counter" -> amount: what was done before its step was on the card
		"rest_base": 0,           # nights slept and things bought before the line began (what comes after counts)
		"bought_base": 0,
		"night_over": 0,          # 1 once the first morning is well up: the evening's steps are behind him
		"offered_tick": 0,
		"started_tick": -1,
		"step_tick": -1,
		"arrival_tick": -1,       # when the player reached the Flagon (the night's rest is counted from it)
		"finished_tick": -1,
		"done": [],               # step ids completed by play
		"set_aside": [],          # step ids closed by the skip
		"rewarded": [],           # step ids whose reward was paid
		"items": [],              # granted item ids (hex)
		"coin_cp": 0,             # coin paid by the line, total
		"pinned": [],             # step ids pinned on the map
		"card_hidden": false,
		"offer_pending": true,    # the start choice is still on the card (Show me the valley / I know these roads)
		"drive": "",              # the creator's lifepath drive (why you came), for the arrival's line
		"marta": MARTA_NEW,       # what Marta knows of him
		"met": {},                # the first hour's new systems he has met -> played minute (ValleyFirstHour); absent in older saves
	}


func has_slot(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _slots.has(slot)


func slot_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "orientation_line.gd slot_ids:472")
	for k: Variant in _slots.keys():
		out.append(int(k))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd slot_ids:474")
	out.sort()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd slot_ids:475")
	return out


func state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_slots.get(slot, {}) as Dictionary).duplicate(true)


func status(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String((_slots.get(slot, {}) as Dictionary).get("status", ""))


func flavour(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String((_slots.get(slot, {}) as Dictionary).get("flavour", "blade"))


func is_active(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return status(slot) == ST_ACTIVE


func is_finished(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return status(slot) in [ST_COMPLETE, ST_SKIPPED]


func current_step_id(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not is_active(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd current_step_id:501")
	var i := int(_slots[slot]["step"])
	zzt = LoadTrace.zz(zzt, "orientation_line.gd current_step_id:502")
	var ids := step_ids()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd current_step_id:503")
	return ids[i] if i >= 0 and i < ids.size() else ""


func state_hash(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(JSON.stringify(to_dict(slot)))


# ------------------------------------------------------------------ the session's clock and helpers

func _tick() -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _tick:514")
	if s != null and s.get(&"chronicle") != null:
		return int(s.get(&"chronicle").call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _tick:516")
	return 0


# ------------------------------------------------------------------ offer, begin, skip

## Starts the line for `slot` (a New Journey) with the start choice on the card: the first step is already live, so
## walking to the Flagon is the same as "Show me the valley". Returns false when the slot already has a line.
func offer(slot: int, p_flavour: String, drive: String = "", rest_base: int = 0, bought_base: int = 0) -> bool:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or _slots.has(slot):
		return false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:526")
	var st := _new_state(p_flavour)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:527")
	st["drive"] = drive if (data().get("drive_lines", {}) as Dictionary).has(drive) else ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:528")
	st["offered_tick"] = _tick()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:529")
	st["status"] = ST_ACTIVE
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:530")
	st["started_tick"] = st["offered_tick"]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:531")
	st["rest_base"] = rest_base
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:532")
	st["bought_base"] = bought_base
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:533")
	_slots[slot] = st
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:534")
	_start_step(slot, 0)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd offer:535")
	return true


## "Show me the valley": the start choice leaves the card; the line goes on.
func begin(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if not is_active(slot) or not offer_pending(slot):
		return false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd begin:542")
	_slots[slot]["offer_pending"] = false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd begin:543")
	return true


func offer_pending(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool((_slots.get(slot, {}) as Dictionary).get("offer_pending", false))


func first_met(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ((_slots.get(slot, {}) as Dictionary).get("met", {}) as Dictionary).duplicate()


func set_first_met(slot: int, met: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if _slots.has(slot):
		_slots[slot]["met"] = met.duplicate()


## Marta's welcome is behind him: had, passed over with the evening, or set aside with the road.
func is_welcomed(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if not is_active(slot) or marta_knows(slot) != MARTA_NEW:
		return true
	zzt = LoadTrace.zz(zzt, "orientation_line.gd is_welcomed:563")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd is_welcomed:564")
	return "welcome" in (st["done"] as Array) or "welcome" in (st["set_aside"] as Array) or int(st["night_over"]) > 0 or count(slot, "welcome", "welcomed") > 0


## "I know these roads" (at the start), or "Set the guided road aside" (in the journal): every step not yet done is
## closed as set aside, every reward not yet paid is paid, the horse is granted, and the line ends in the same end
## state a full run reaches.
func skip(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot) or is_finished(slot):
		return false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:573")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:574")
	var tick := _tick()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:575")
	if st["started_tick"] < 0:
		st["started_tick"] = tick
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:577")
	var ids := step_ids()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:578")
	var outcome := String(data().get("skip_outcome", "Set aside."))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:579")
	for i in ids.size():
		var sid := ids[i]
		if sid in (st["done"] as Array) or sid in (st["set_aside"] as Array):
			continue
		_journal_accept(slot, sid, tick)
		_journal_complete(slot, sid, tick, outcome)
		_pin(slot, sid)
		(st["set_aside"] as Array).append(sid)
		_pay_reward(slot, sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:588")
	if grant_horse.is_valid():
		grant_horse.call(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:590")
	st["status"] = ST_SKIPPED
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:591")
	st["offer_pending"] = false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:592")
	st["step"] = ids.size()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:593")
	st["progress"] = {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:594")
	st["finished_tick"] = tick
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:595")
	line_finished.emit(slot, ST_SKIPPED)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd skip:596")
	return true


func set_card_hidden(slot: int, hidden: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if _slots.has(slot):
		_slots[slot]["card_hidden"] = hidden


func card_hidden(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool((_slots.get(slot, {}) as Dictionary).get("card_hidden", false))


# ------------------------------------------------------------------ events

# The card must never stick (QA AUDIT_PLAYTEST_2, row 4): a deed counts whenever it is done. What a later step asks for is
# remembered (`ahead`) and is there when that step comes; the steps of the first evening ("evening" in the data: reach the
# Flagon, be welcomed, sleep) are passed over once their evening is behind him, and a step a later deed makes idle with
# that deed ("past_with"). What is left can be done on any day.

## The first step from the current one on that still needs `counter`, "" when none does.
func _step_wanting(slot: int, counter: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not is_active(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _step_wanting:619")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _step_wanting:620")
	var ids := step_ids()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _step_wanting:621")
	for i in range(int(st["step"]), ids.size()):
		var req := needs(slot, ids[i])
		if req.has(counter) and count(slot, ids[i], counter) < int(req[counter]):
			return ids[i]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _step_wanting:625")
	return ""


## How often `counter` of step `sid` is done so far, on the card or ahead of it.
func count(slot: int, sid: String, counter: String) -> int:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots.get(slot, {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd count:631")
	if st.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "orientation_line.gd count:633")
	return int((st["progress"] as Dictionary).get(counter, 0)) if sid == current_step_id(slot) else int((st["ahead"] as Dictionary).get("%s.%s" % [sid, counter], 0))


## Is `sid` the current step or one still to come?
func is_open(slot: int, sid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return is_active(slot) and step_index(sid) >= int(_slots[slot]["step"])


func _set_count(slot: int, sid: String, counter: String, value: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _set_count:643")
	if sid == current_step_id(slot):
		(st["progress"] as Dictionary)[counter] = value
	else:
		(st["ahead"] as Dictionary)["%s.%s" % [sid, counter]] = value


## The first morning is well up: whatever of the evening's steps is still open is behind him.
func night_is_over(slot: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var none: Array[String] = []
	zzt = LoadTrace.zz(zzt, "orientation_line.gd night_is_over:652")
	if not is_active(slot) or int(_slots[slot]["night_over"]) != 0:
		return none
	zzt = LoadTrace.zz(zzt, "orientation_line.gd night_is_over:654")
	_slots[slot]["night_over"] = 1
	zzt = LoadTrace.zz(zzt, "orientation_line.gd night_is_over:655")
	return _advance_while_done(slot)


## A step whose purpose is past: an evening step once he has slept or the night went by without him in a bed; any other
## once a later deed that makes it idle ("past_with" in the data: who cleared the crag needs no yard) is done in full.
func _is_past(slot: int, sid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	for later: Variant in step_def(sid).get("past_with", []):
		var req := needs(slot, String(later))
		var all := not req.is_empty()
		for c: String in req:
			all = all and count(slot, String(later), c) >= int(req[c])
		if all:
			return true
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _is_past:668")
	if not bool(step_def(sid).get("evening", false)):
		return false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _is_past:670")
	return int(_slots[slot]["night_over"]) != 0 or (sid != "rest" and count(slot, "rest", "rested") > 0)


## Counts one game event toward the first step that still needs it, the current one or a later one. Returns the ids of
## the steps that completed (a step that is already satisfied on entry completes too).
func record(slot: int, counter: String, amount: int = 1) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var done: Array[String] = []
	zzt = LoadTrace.zz(zzt, "orientation_line.gd record:677")
	if not is_active(slot) or amount <= 0:
		return done
	zzt = LoadTrace.zz(zzt, "orientation_line.gd record:679")
	var sid := _step_wanting(slot, counter)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd record:680")
	if sid == "":
		return done
	zzt = LoadTrace.zz(zzt, "orientation_line.gd record:682")
	_set_count(slot, sid, counter, mini(count(slot, sid, counter) + amount, int(needs(slot, sid)[counter])))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd record:683")
	return _advance_while_done(slot)


## Sets a world fact (`crag_clear`, `horse`, `morning`) for the first step that needs it: the counter is the value, capped.
func set_fact(slot: int, counter: String, value: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var done: Array[String] = []
	zzt = LoadTrace.zz(zzt, "orientation_line.gd set_fact:689")
	if not is_active(slot):
		return done
	zzt = LoadTrace.zz(zzt, "orientation_line.gd set_fact:691")
	var sid := _step_wanting(slot, counter)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd set_fact:692")
	if sid == "":
		return done
	zzt = LoadTrace.zz(zzt, "orientation_line.gd set_fact:694")
	var v := clampi(value, 0, int(needs(slot, sid)[counter]))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd set_fact:695")
	if count(slot, sid, counter) >= v:
		return done
	zzt = LoadTrace.zz(zzt, "orientation_line.gd set_fact:697")
	_set_count(slot, sid, counter, v)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd set_fact:698")
	return _advance_while_done(slot)


## Whether the current step or a later one needs `counter` still (the scene asks before it reads an expensive fact).
func wants(slot: int, counter: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return _step_wanting(slot, counter) != ""


## The current step's checklist: [{counter, label, have, need}] in data order (lessons in the flavour's order).
func checklist(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "orientation_line.gd checklist:709")
	if not is_active(slot):
		return out
	zzt = LoadTrace.zz(zzt, "orientation_line.gd checklist:711")
	var sid := current_step_id(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd checklist:712")
	var fl := flavour(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd checklist:713")
	var req := needs(slot, sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd checklist:714")
	var prog: Dictionary = _slots[slot]["progress"]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd checklist:715")
	var keys: Array = lessons_for(slot) if bool(step_def(sid).get("lessons", false)) else req.keys()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd checklist:716")
	var labels: Dictionary = step_def(sid).get("checklist", {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd checklist:717")
	for k: Variant in keys:
		var key := String(k)
		if not req.has(key):
			continue
		var label := lesson_text(key, "label", fl) if bool(step_def(sid).get("lessons", false)) else String(labels.get(key, key))
		out.append({"counter": key, "label": label, "have": int(prog.get(key, 0)), "need": int(req[key])})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd checklist:723")
	return out


## The lessons a pupil does on the straw men, not on Ser Aldric.
const ON_STRAW := ["light", "heavy", "bow", "spell", "throw"]


## The lesson the yard teaches now: the first of his order that is not learnt yet; "" outside the yard's step.
func next_lesson(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not is_active(slot) or not bool(step_def(current_step_id(slot)).get("lessons", false)):
		return ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd next_lesson:734")
	for c: Dictionary in checklist(slot):
		if int(c["have"]) < int(c["need"]):
			return String(c["counter"])
	zzt = LoadTrace.zz(zzt, "orientation_line.gd next_lesson:737")
	return ""


func _step_done(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var sid := current_step_id(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _step_done:742")
	if sid == "":
		return false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _step_done:744")
	var req := needs(slot, sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _step_done:745")
	var prog: Dictionary = _slots[slot]["progress"]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _step_done:746")
	for k: Variant in req.keys():
		if int(prog.get(k, 0)) < int(req[k]):
			return false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _step_done:749")
	return true


func _advance_while_done(slot: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var done: Array[String] = []
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _advance_while_done:754")
	var guard := 0
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _advance_while_done:755")
	while is_active(slot) and guard < 16:
		guard += 1
		var sid := current_step_id(slot)
		if _step_done(slot) or (sid == "arrival" and count(slot, "welcome", "welcomed") > 0):    # who is welcomed there has arrived
			_complete_step(slot, sid)
			done.append(sid)
		elif _is_past(slot, sid):
			_pass_step(slot, sid)
		else:
			break
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _advance_while_done:765")
	return done


## Closes a step whose hour is past, as setting the road aside does: the journal says so, what it would have given is given.
func _pass_step(slot: int, sid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pass_step:771")
	if sid == "arrival" and int(st["arrival_tick"]) < 0:
		st["arrival_tick"] = maxi(int(st["started_tick"]), int(st["offered_tick"]))      # the night is counted from the evening he came
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pass_step:773")
	st["offer_pending"] = false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pass_step:774")
	_journal_complete(slot, sid, _tick(), String(data().get("pass_outcome", "")))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pass_step:775")
	(st["set_aside"] as Array).append(sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pass_step:776")
	_pay_reward(slot, sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pass_step:777")
	_start_step(slot, int(st["step"]) + 1)


func _start_step(slot: int, i: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:782")
	var ids := step_ids()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:783")
	if i >= ids.size():
		st["status"] = ST_COMPLETE
		st["step"] = ids.size()
		st["progress"] = {}
		st["finished_tick"] = _tick()
		line_finished.emit(slot, ST_COMPLETE)
		return
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:790")
	st["step"] = i
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:791")
	st["progress"] = {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:792")
	for k: String in (st["ahead"] as Dictionary).keys():
		if k.begins_with(ids[i] + "."):
			(st["progress"] as Dictionary)[k.trim_prefix(ids[i] + ".")] = int(st["ahead"][k])
			(st["ahead"] as Dictionary).erase(k)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:796")
	st["step_tick"] = _tick()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:797")
	st["card_hidden"] = false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:798")
	var sid := ids[i]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:799")
	_journal_accept(slot, sid, int(st["step_tick"]))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:800")
	_pin(slot, sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _start_step:801")
	step_started.emit(slot, sid)


func _complete_step(slot: int, sid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _complete_step:806")
	var tick := _tick()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _complete_step:807")
	if sid == "arrival":
		st["arrival_tick"] = tick
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _complete_step:809")
	st["offer_pending"] = false
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _complete_step:810")
	_journal_complete(slot, sid, tick, done_words(slot, sid))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _complete_step:811")
	(st["done"] as Array).append(sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _complete_step:812")
	_pay_reward(slot, sid, true)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _complete_step:813")
	step_completed.emit(slot, sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _complete_step:814")
	_start_step(slot, int(st["step"]) + 1)


# ------------------------------------------------------------------ journal, pins, rewards (the existing systems)

## A step's text for `slot`: its flavour's body, and on the arrival the line for why the player came (the creator's
## lifepath drive).
func step_body(slot: int, sid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var body := step_text(sid, "body", words_key(slot, sid))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_body:823")
	var drive := String((_slots.get(slot, {}) as Dictionary).get("drive", ""))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_body:824")
	if sid == "arrival" and drive == "resident":       # a life taken over: nobody's road brought them here
		body = step_text(sid, "body", "resident")
	elif sid == "arrival" and drive != "":
		body += " " + String((data().get("drive_lines", {}) as Dictionary).get(drive, ""))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd step_body:828")
	return body.strip_edges()


func quest_dict(slot: int, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd quest_dict:833")
	var fl := flavour(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd quest_dict:834")
	var sett := int(s.get(&"active_settlement_id")) if s != null else 0
	zzt = LoadTrace.zz(zzt, "orientation_line.gd quest_dict:835")
	var sname := String(s.call(&"settlement_name", sett)) if s != null and s.has_method(&"settlement_name") else "Belorgard"
	zzt = LoadTrace.zz(zzt, "orientation_line.gd quest_dict:836")
	var body := step_body(slot, sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd quest_dict:837")
	return {
		"quest_id": QUEST_PREFIX + sid,
		"quest_kind": QUEST_KIND,
		"situation_kind": "",
		"state": "active",
		"state_token": "open",
		"settlement_id": sett,
		"settlement_name": sname,
		"giver_name": String(step_def(sid).get("giver", data().get("giver_default", ""))),
		"template_id": String(data().get("line_id", "the_road_in")),
		"surfaces": {"title": step_text(sid, "title", fl), "objective": step_text(sid, "objective", fl), "journal_full": body},
		"clock": {"clock_kind": "none", "days_remaining": 0, "urgency_tier": "calm", "stage": "simmer"},
	}


func _journal_accept(slot: int, sid: String, tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_accept:854")
	if s == null or s.get(&"quest_log") == null:
		return
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_accept:856")
	var ql: PlayerQuestLog = s.get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_accept:857")
	if ql.get_entry(slot, QUEST_PREFIX + sid).is_empty():
		ql.accept_quest(slot, quest_dict(slot, sid), tick)
	# The road's next step is tracked while the road is; a quest he chose to follow in the journal stays chosen.
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_accept:860")
	var cur := ql.get_pinned_quest_id(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_accept:861")
	if cur == "" or cur.begins_with(QUEST_PREFIX) or bool(_road_tracked.get(slot, false)):
		ql.pin_quest(slot, QUEST_PREFIX + sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_accept:863")
	_road_tracked.erase(slot)


func _journal_complete(slot: int, sid: String, tick: int, outcome: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_complete:868")
	if s == null or s.get(&"quest_log") == null:
		return
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_complete:870")
	var ql: PlayerQuestLog = s.get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_complete:871")
	_road_tracked[slot] = ql.get_pinned_quest_id(slot) == QUEST_PREFIX + sid
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _journal_complete:872")
	ql.complete_quest(slot, QUEST_PREFIX + sid, tick, outcome, [], true, slot)


func place_pos(place_id: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if places.get(place_id) is Vector3:
		return places[place_id]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd place_pos:878")
	var p: Array = ((data().get("places", {}) as Dictionary).get(place_id, {}) as Dictionary).get("pos", [0.0, 0.0])
	zzt = LoadTrace.zz(zzt, "orientation_line.gd place_pos:879")
	return Vector3(float(p[0]), 0.0, float(p[1]))


static func pin_label(sid: String, flavour_id: String = "default") -> String:
	var zzt := Time.get_ticks_usec()
	return "%s: %s" % [String(data().get("line_title", "The Road In")), step_text(sid, "title", flavour_id)]


func _pin(slot: int, sid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pin:888")
	if sid in (st["pinned"] as Array):
		return
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pin:890")
	var s := session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pin:891")
	if s == null or s.get(&"surfaces") == null or not (s.get(&"surfaces") as Object).call(&"has_player", slot):
		return
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pin:893")
	var p := place_pos(String(step_def(sid).get("place", "")))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pin:894")
	var surf: Object = s.get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pin:895")
	surf.call(&"submit", slot, &"add_map_pin", {pos = Vector2i(roundi(p.x), roundi(p.z)),
		label = pin_label(sid, flavour(slot)), confidence = 100})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pin:897")
	surf.call(&"flush")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pin:898")
	(st["pinned"] as Array).append(sid)


## `done`: the step was carried out, not set aside or passed by.
func _pay_reward(slot: int, sid: String, done := false) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:904")
	if sid in (st["rewarded"] as Array):
		return
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:906")
	(st["rewarded"] as Array).append(sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:907")
	var r := step_reward(sid, flavour(slot))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:908")
	var s := session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:909")
	if s == null:
		return
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:911")
	var coin := int(r.get("coin_cp", 0))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:912")
	if done and bool(r.get("dear_covers", false)) and brought_dear(slot, sid):       # she asked for it at such a price, so she pays it
		coin += int((s.get(&"surfaces") as Object).call(&"buy_price_for", slot, StringName(String(step_def(sid).get("dear_good", "")))))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:914")
	if coin > 0 and s.get(&"surfaces") != null and (s.get(&"surfaces") as Object).call(&"has_player", slot):
		(s.get(&"surfaces") as Object).call(&"credit_coin", slot, coin)
		if s.get(&"purse") != null:
			(s.get(&"purse") as Object).call(&"reconcile", slot)
		if s.get(&"deeds") != null and (s.get(&"deeds") as Object).has_method(&"reconcile_purse"):
			(s.get(&"deeds") as Object).call(&"reconcile_purse", slot)   # WS5c: the people's ledger follows the purse
		st["coin_cp"] = int(st["coin_cp"]) + coin
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:921")
	var item_key := String(r.get("item", ""))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _pay_reward:922")
	if item_key != "":
		var iid := _grant_item(slot, item_key)
		if iid != 0:
			(st["items"] as Array).append(RealmRng.to_hex64(iid))


func _grant_item(slot: int, item_key: String) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:930")
	var m9: Object = s.get(&"m9_world") if s != null else null
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:931")
	var led: ItemLedger = m9.get(&"item_ledger") as ItemLedger if m9 != null else null
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:932")
	if led == null or not led.is_slot_active(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:934")
	var row: Dictionary = (data().get("items", {}) as Dictionary).get(item_key, {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:935")
	if row.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:937")
	var tick := _tick()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:938")
	var year := int(s.get(&"chronicle").call(&"get_year")) if s.get(&"chronicle") != null and s.get(&"chronicle").has_method(&"get_year") else 100
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:939")
	var sname := String(s.call(&"settlement_name", int(s.get(&"active_settlement_id")))) if s.has_method(&"settlement_name") else "Belorgard"
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:940")
	var it := ItemModel.create_loot_unique(0, item_key, {"doc": String(row.get("doc", "")), "tags": row.get("tags", []),
		"uses": [], "value": float(row.get("value", 1.0))}, {
		"world_seed": int(s.get(&"world_seed")), "maker_name": String(row.get("giver", "")), "origin_settlement": sname,
		"year": year, "tick": tick, "display_name": String(row.get("name", item_key)), "weight_kg": 0.2, "volume_l": 0.2})
	# Given, not looted: the item's history says who gave it and where.
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:945")
	it.history.clear()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:946")
	it.record_event("traded", tick, year, 0, String(row.get("giver", "")), String(row.get("place", sname)),
		"Given by %s at %s" % [String(row.get("giver", "")), String(row.get("place", sname))])
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:948")
	var res := led.add_item(slot, it)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd _grant_item:949")
	return int(res.get("item_id", 0)) if bool(res.get("ok", false)) else 0


## What the line leaves behind for `slot`, for comparing a full run with a skip: the journal's closed steps, the
## rewards paid (coin and item kinds), the pins and the status class.
func end_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots.get(slot, {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:956")
	var out := {"finished": is_finished(slot), "rewarded": [], "coin_cp": int(st.get("coin_cp", 0)), "item_kinds": [],
		"journal_closed": [], "pinned": []}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:958")
	var rew: Array = (st.get("rewarded", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:959")
	rew.sort()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:960")
	out["rewarded"] = rew
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:961")
	var pins: Array = (st.get("pinned", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:962")
	pins.sort()
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:963")
	out["pinned"] = pins
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:964")
	var s := session
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:965")
	if s != null and s.get(&"quest_log") != null:
		var closed: Array = []
		for sid in step_ids():
			if String((s.get(&"quest_log") as PlayerQuestLog).get_entry(slot, QUEST_PREFIX + sid).get("status", "")) == "completed":
				closed.append(sid)
		out["journal_closed"] = closed
		var m9: Object = s.get(&"m9_world")
		var led: ItemLedger = m9.get(&"item_ledger") as ItemLedger if m9 != null else null
		var kinds: Array = []
		if led != null and led.is_slot_active(slot):
			for h: Variant in st.get("items", []):
				var it := led.get_item(slot, int(RealmRng.from_hex64(String(h)).get("value", 0)))
				if it != null:
					kinds.append(it.base_id)
		kinds.sort()
		out["item_kinds"] = kinds
	zzt = LoadTrace.zz(zzt, "orientation_line.gd end_state:981")
	return out


# ------------------------------------------------------------------ the card

## What the orientation card shows for `slot` (OnboardingOverlay.set_quest_beat): eyebrow, title, body, a hint with
## its key tokens resolved by `resolve` (Callable(String) -> String), the checklist lines, step n of N. {} when the
## line has nothing to show.
func beat(slot: int, resolve: Callable = Callable()) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_active(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:992")
	var sid := current_step_id(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:993")
	var fl := flavour(slot)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:994")
	if offer_pending(slot):
		var o: Dictionary = data().get("offer", {})
		if is_resident(slot):              # the card and the journal say it as the arrival's panel does
			var tk: Dictionary = data().get("offer_takeover", {})
			o = o.merged({"title": tk.get("title", ""), "body": tk.get("question", ""), "card": tk.get("question", ""), "begin": tk.get("begin", ""), "skip": tk.get("skip", "")}, true)
			o.merge(resident_offer.get(slot, {}) as Dictionary, true)
		var oh := String(o.get("choose_hint", ""))
		return {
			"quest_line": String(data().get("line_id", "the_road_in")), "step_id": "offer",
			"eyebrow": step_text(sid, "eyebrow", fl), "title": String(o.get("title", "")),
			"body": String(o.get("body", "")), "card": String(o.get("card", "")) if is_resident(slot) else String(o.get("body", "")), "checklist": "",
			"hint_resolved": "◆ " + (String(resolve.call(oh)) if resolve.is_valid() else oh),
			"next_label": String(o.get("begin", "")), "next_action": "begin",
			"dismiss_label": String(o.get("skip", "")), "dismiss_action": "skip",
			"step_index": 0, "step_count": step_count(),
		}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1010")
	var held := String(step_now.get(slot, ""))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1011")
	var hint := step_text(sid, "hint_" + held, fl) if held != "" else ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1012")
	if hint == "":
		hint = step_text(sid, "hint", fl)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1014")
	var body := step_body(slot, sid)
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1015")
	var lessons := bool(step_def(sid).get("lessons", false))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1016")
	var parts: Array[String] = []
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1017")
	var next_teach := ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1018")
	var lesson := ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1019")
	var note := ""
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1020")
	for c: Dictionary in checklist(slot):
		var have := int(c.have)
		var need := int(c.need)
		var label := lesson_text(String(c.counter), "short", fl) if lessons else String(c.label)
		var count := (" %d/%d" % [mini(have, need), need]) if need > 1 and have < need else ""
		parts.append("%s %s%s" % ["✓" if have >= need else "◇", label, count])
		if next_teach == "" and lessons and have < need:
			next_teach = lesson_text(String(c.counter), "teach", fl)
			lesson = String(c.counter)
			note = label + count
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1030")
	if next_teach != "":
		# The yard teaches on the card: the next lesson is the body, the step's own words stay in the journal.
		body = "Ser Aldric: " + next_teach
	# The card is small (OnboardingOverlay.TEXT_LINES): its own short words where the step has them, the line that says why he
	# came on the first one; the yard names the lesson in its title, and one thing to do needs no checklist beside its hint.
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1035")
	var card := body if lessons else step_text(sid, "card", words_key(slot, sid))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1036")
	var drive := String((_slots[slot] as Dictionary).get("drive", ""))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1037")
	if sid == "arrival" and drive == "resident":
		card = body
	elif sid == "arrival" and drive != "":
		card = String((data().get("drive_lines", {}) as Dictionary).get(drive, ""))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1041")
	if card == "":
		card = body
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1043")
	if resolve.is_valid():
		hint = String(resolve.call(hint))
		body = String(resolve.call(body))
		card = String(resolve.call(card))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd beat:1047")
	return {
		"quest_line": String(data().get("line_id", "the_road_in")),
		"step_id": sid,
		"eyebrow": step_text(sid, "eyebrow", fl),
		"title": step_text(sid, "title", fl),
		"body": body,
		"card": card,
		"lesson": lesson,
		"title_note": note,
		"checklist": "" if lessons or parts.size() < 2 else "  ·  ".join(PackedStringArray(parts)),
		"hint_resolved": "◆ " + hint,
		"next_label": "Journal", "next_action": "journal",
		"dismiss_label": "Hide", "dismiss_action": "hide",
		"step_index": int(_slots[slot]["step"]),
		"step_count": step_count(),
	}


## The line's state for `slot` as saved in an envelope file (a save, or the valley's realm-travel snapshot), {} when
## there is none. Interiors (the Sunken Flagon's inn scene) read it to put the current step on their card.
static func read_slot_from_save(path: String, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if path == "" or not FileAccess.file_exists(path):
		return {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd read_slot_from_save:1070")
	var rec: Dictionary = SaveGame.load_file_with_recovery(path, "")
	zzt = LoadTrace.zz(zzt, "orientation_line.gd read_slot_from_save:1071")
	if not bool(rec.get("ok", false)):
		return {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd read_slot_from_save:1073")
	var env: Dictionary = rec.get("envelope", {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd read_slot_from_save:1074")
	var plyr: Dictionary = (env.get("chunks_by_tag", {}) as Dictionary).get("PLYR", {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd read_slot_from_save:1075")
	var sec: Variant = (plyr.get("decoded_sections", {}) as Dictionary).get(str(slot), (plyr.get("decoded_sections", {}) as Dictionary).get(slot, {}))
	zzt = LoadTrace.zz(zzt, "orientation_line.gd read_slot_from_save:1076")
	if not (sec is Dictionary):
		return {}
	zzt = LoadTrace.zz(zzt, "orientation_line.gd read_slot_from_save:1078")
	var d: Variant = (sec as Dictionary).get(SUB_NAME, {})
	zzt = LoadTrace.zz(zzt, "orientation_line.gd read_slot_from_save:1079")
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}
