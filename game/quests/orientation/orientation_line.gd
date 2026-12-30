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
	if _data_cache.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data_cache = parsed
	return _data_cache


static func steps() -> Array:
	return data().get("steps", []) as Array


static func step_count() -> int:
	return steps().size()


static func step_ids() -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in steps():
		out.append(String(s.get("id", "")))
	return out


static func step_index(step_id: String) -> int:
	var ids := step_ids()
	return ids.find(step_id)


static func step_def(step_id: String) -> Dictionary:
	for s: Dictionary in steps():
		if String(s.get("id", "")) == step_id:
			return s
	return {}


static func normalize_flavour(f: String) -> String:
	var v := f.strip_edges().to_lower()
	return v if v in FLAVOURS else "blade"


## A flavoured field: `field` is a Dictionary keyed by flavour with a "default", or a plain value.
static func flavoured(v: Variant, flavour: String) -> Variant:
	if v is Dictionary:
		var d: Dictionary = v
		if d.has(flavour):
			return d[flavour]
		return d.get("default", null)
	return v


static func step_text(step_id: String, field: String, flavour: String) -> String:
	var v: Variant = flavoured(step_def(step_id).get(field, ""), flavour)
	return hours_words(String(v)) if v != null else ""


## Full dark, by the hours the sun has (DayLight; AtmosphereRig: the blue of dusk is gone by its 20:30, first light is at its five).
const DARK_FROM_MIN := 20 * 60 + 30
const DARK_UNTIL_MIN := 5 * 60


## Whether it is dark at minute `minute_of_day`: the valley's one idea of dark. The goal's words here and every place that
## opens or shuts with the light (WildPlaces.in_hours) ask this (QA audit 4 #7: at 20:16 nobody worked "in the dark" at
## the weir, and at 20:43 the sky over the shrine was "too bright to read").
static func is_dark(minute_of_day: int) -> bool:
	var m := floori(DayLight.sun_hour(float(minute_of_day) / 60.0) * 60.0 + 0.001)
	return m >= DARK_FROM_MIN or m < DARK_UNTIL_MIN


## The step's objective at minute `minute_of_day`: after dark its `objective_after_dark` when it has one, so a goal that
## says "before full dark" is never still asked for at night (QA audit 2 #5). `now` (ValleyOrientation.step_now): what
## stands in the step's way at this hour, or which part of it is on; the step's `objective_<now>` when it has one.
static func objective_at(step_id: String, flavour: String, minute_of_day: int, now := "") -> String:
	var held := step_text(step_id, "objective_" + now, flavour) if now != "" else ""
	if held != "":
		return held
	if is_dark(minute_of_day):
		var late := step_text(step_id, "objective_after_dark", flavour)
		if late != "":
			return late
	return step_text(step_id, "objective", flavour)


## Is the good the step sends the player to buy dear today (cloud W: a world that opens in a dearth)? Then the step's
## "dear" words are said instead (dear_good, dear_at_bp of its base price), and who sent him pays what it cost.
func is_dear(sid: String) -> bool:
	var good := String(step_def(sid).get("dear_good", ""))
	var surf: Object = session.get(&"surfaces") as Object if session != null else null
	if good == "" or surf == null:
		return false
	var mult: Dictionary = (surf.get(&"market") as Dictionary).get("price_mult_bp", {})
	return int(mult.get(StringName(good), 0)) >= int(step_def(sid).get("dear_at_bp", 25000))


## The key the step's words are picked by: the player's own flavour, or "dear" on a step whose errand is dear today
## (a field without a "dear" line falls back to its default).
## One who lives here already is not spoken to as one off the road, on the steps that have words for it (`resident`).
func words_key(slot: int, sid: String) -> String:
	if is_dear(sid):
		return "dear"
	var body: Variant = step_def(sid).get("body")
	if body is Dictionary and (body as Dictionary).has("gone") and giver_gone(sid):
		return "gone"
	return "resident" if is_resident(slot) and body is Dictionary and (body as Dictionary).has("resident") else flavour(slot)


## Whoever gives step `sid` is dead (somebody else may have the post by now): its `gone` words are said instead.
func giver_gone(sid: String) -> bool:
	return is_gone(String(step_def(sid).get("giver_key", "")))


func is_gone(key: String) -> bool:
	var dl: ValleyDeeds = session.get(&"deeds") as ValleyDeeds if session != null and key != "" else null
	return dl != null and TownLives.first_gone(dl.store, key)


## The slot lives the life of somebody of the town (New Journey's take-over).
func is_resident(slot: int) -> bool:
	return String((_slots.get(slot, {}) as Dictionary).get("drive", "")) == "resident"


## slot -> {title, body} of the start choice for one who lives here (ValleyOrientation.road_offer); not saved.
var resident_offer: Dictionary = {}


## The dear good itself is in the player's pack: only then is it paid for, and thanked for.
func brought_dear(slot: int, sid: String) -> bool:
	return is_dear(sid) and int((session.get(&"surfaces") as Object).call(&"goods_of", slot, StringName(String(step_def(sid).get("dear_good", ""))))) > 0


func done_words(slot: int, sid: String) -> String:
	var done: Variant = step_def(sid).get("done")
	var home := is_resident(slot) and done is Dictionary and (done as Dictionary).has("resident")
	return step_text(sid, "done", "dear" if brought_dear(slot, sid) else ("resident" if home else flavour(slot)))


## Slot -> the present part of its step (ValleyOrientation.step_now), set by the valley every tick; not saved.
var step_now := {}
## Slots whose state has just been read from a save (ValleyOrientation looks at them once and takes them out); not saved.
var read_anew := {}


## Keeps the open step's line in the journal the same as the goal on the screen.
func sync_objective(slot: int, minute_of_day: int) -> void:
	var sid := current_step_id(slot)
	var s := session
	if sid == "" or s == null or s.get(&"quest_log") == null:
		return
	(s.get(&"quest_log") as PlayerQuestLog).set_objective(slot, QUEST_PREFIX + sid, objective_at(sid, flavour(slot), minute_of_day, String(step_now.get(slot, ""))))


static var _hours_cache := {}

## `{hours:<resident key>:<activity>}` in a step's words: when that resident is at it, read from his schedule
## (data/ai/belorgard_residents.json through ResidentScheduleTable) and said in the calendar's own words
## (CalendarHud.phase_for_hour): "from Morning into Noon, 08:00 to 13:00". So the card never names hours the
## schedule does not keep.
static func hours_words(t: String) -> String:
	if not t.contains("{hours:"):
		return t
	var re := RegEx.create_from_string("\\{hours:([a-z0-9_]+):([a-z0-9_]+)\\}")
	var out := t
	for m: RegExMatch in re.search_all(t):
		var tok := m.get_string()
		if not _hours_cache.has(tok):
			_hours_cache[tok] = _span_words(m.get_string(1), m.get_string(2))
		out = out.replace(tok, String(_hours_cache[tok]))
	return out


@warning_ignore("integer_division")
static func _span_words(key: String, activity: String) -> String:
	var table := ResidentScheduleTable.new(1, false)
	var best := Vector2i(-1, -1)
	var start := -1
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
	if best.x < 0:
		return ""
	var a := best.x * 30
	var b := best.y * 30
	var p0 := CalendarHud.phase_for_hour(a / 60)
	var p1 := CalendarHud.phase_for_hour((b - 1) / 60)
	var when := ("through the %s" % p0) if p0 == p1 else ("from %s into %s" % [p0, p1])
	return "%s, %02d:%02d to %02d:%02d" % [when, a / 60, a % 60, (b / 60) % 24, b % 60]


## The step's requirements for `flavour`: counter -> amount.
static func requirements(step_id: String, flavour: String) -> Dictionary:
	var v: Variant = flavoured(step_def(step_id).get("requires", {}), flavour)
	return (v as Dictionary).duplicate() if v is Dictionary else {}


static func lesson_order(flavour: String) -> Array:
	var v: Variant = flavoured(step_def("yard").get("lesson_order", {}), flavour)
	return (v as Array).duplicate() if v is Array else []


## The lesson that stands in this world where the data's `lesson` has no place: where the town forbids the lesson's spell (Dark
## Age: MagicLaw), its own teacher does not order it. {lesson, most} of the step's `instead`, {} where the lesson stands.
## Asked of the law every time, so a people, a preset or a pack that forbids it needs no row here. A lesson he has already
## learnt stays learnt.
func instead(slot: int, sid: String, lesson: String) -> Dictionary:
	var row: Variant = (step_def(sid).get("instead", {}) as Dictionary).get(lesson)
	if not (row is Dictionary) or session == null or planted_blind_teacher:
		return {}
	if count(slot, sid, lesson) >= int(requirements(sid, flavour(slot)).get(lesson, 1)):
		return {}
	return row as Dictionary if MagicLaw.forbids(session, (row as Dictionary).get("where_forbidden", {})) else {}


static var planted_blind_teacher := false      # tests: the teacher who does not know his realm's law


## What `slot` needs for step `sid` in this world: `requirements` with the lessons that stand `instead`.
func needs(slot: int, sid: String) -> Dictionary:
	var out := {}
	var req := requirements(sid, flavour(slot))
	for k: String in req:
		var other := instead(slot, sid, k)
		if other.is_empty():
			out[k] = req[k]
		else:
			out[String(other["lesson"])] = mini(int(req[k]), int(other["most"]))
	return out


## The order the yard teaches `slot` in, in this world.
func lessons_for(slot: int) -> Array:
	return lesson_order(flavour(slot)).map(func(k: String) -> String: return String(instead(slot, "yard", k).get("lesson", k)))


static func lesson_text(lesson: String, field: String, flavour: String) -> String:
	var l: Dictionary = (data().get("lessons", {}) as Dictionary).get(lesson, {})
	var v: Variant = flavoured(l.get(field, ""), flavour)
	return String(v) if v != null else ""


## Talk lines the dialogue system shows for `speaker_key` while `step_id` is active (data for ValleyTalk; WS3).
static func talk_lines(speaker_key: String, step_id: String, flavour: String) -> Array:
	var sp: Dictionary = (data().get("talk", {}) as Dictionary).get(speaker_key, {})
	var v: Variant = flavoured(sp.get(step_id, {}), flavour)
	return (v as Array).duplicate() if v is Array else []


static func place_label(place_id: String) -> String:
	return String(((data().get("places", {}) as Dictionary).get(place_id, {}) as Dictionary).get("label", place_id))


static func step_reward(step_id: String, flavour: String) -> Dictionary:
	var r: Dictionary = (step_def(step_id).get("reward", {}) as Dictionary).duplicate(true)
	if r.has("item_by_flavour"):
		r["item"] = String(flavoured(r["item_by_flavour"], flavour))
		r.erase("item_by_flavour")
	return r


# ------------------------------------------------------------------ GameSession subsystem

## Registers the line on `session.game_session` (ValleySession._register_session_subsystems); idempotent.
static func register(p_session: Object) -> OrientationLine:
	var gs: GameSession = p_session.get("game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is OrientationLine:
		(cur as OrientationLine).session = p_session
		return cur as OrientationLine
	var l := OrientationLine.new()
	l.session = p_session
	gs.register_subsystem(SUB_NAME, l)
	return l


static func of(p_session: Object) -> OrientationLine:
	var gs: GameSession = p_session.get("game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is OrientationLine:
		if (cur as OrientationLine).session == null:
			(cur as OrientationLine).session = p_session
		return cur as OrientationLine
	return register(p_session)


func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(_slot: int) -> void:
	pass


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0 or not _slots.has(slot):
		return {}
	return _canonical(_slots[slot])


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PLYR.orientation needs a slot"}
	var s := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].orientation is not a Dictionary" % s}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].orientation schema_version %s" % [s, str(dd.get("schema_version", "?"))]}
	var st := _new_state(String(dd.get("flavour", "blade")))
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
	st["flavour"] = normalize_flavour(String(st["flavour"]))
	_slots[s] = st
	read_anew[s] = true
	return {"ok": true, "error": ""}


static func _canonical(st: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var keys := st.keys()
	keys.sort()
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
	return out


## What Marta Quillfeather knows of him: nothing yet, that he slept in her house (she has not spoken with him), or they spoke.
const MARTA_NEW := 0
const MARTA_GUEST := 1
const MARTA_KNOWS := 2

func marta_knows(slot: int) -> int:
	return int((_slots.get(slot, {}) as Dictionary).get("marta", MARTA_NEW))


## She learns, and does not forget.
func marta_learns(slot: int, what: int) -> void:
	if _slots.has(slot):
		_slots[slot]["marta"] = maxi(marta_knows(slot), what)


## Her first words to one she knows of already (`knows`), in the place of a stranger's greeting; `tie` is what is between them
## ("" for nothing). "" when there are none.
static func marta_words(knows: int, tie: String, item: String) -> String:
	var d: Dictionary = data().get("marta_first_words", {})
	var set_v: Dictionary = d.get("guest" if knows == MARTA_GUEST else "spoken", {})
	return String(set_v.get(tie, set_v.get("default", ""))).format({"item": item})


func _new_state(flavour: String) -> Dictionary:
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
	return _slots.has(slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func state(slot: int) -> Dictionary:
	return (_slots.get(slot, {}) as Dictionary).duplicate(true)


func status(slot: int) -> String:
	return String((_slots.get(slot, {}) as Dictionary).get("status", ""))


func flavour(slot: int) -> String:
	return String((_slots.get(slot, {}) as Dictionary).get("flavour", "blade"))


func is_active(slot: int) -> bool:
	return status(slot) == ST_ACTIVE


func is_finished(slot: int) -> bool:
	return status(slot) in [ST_COMPLETE, ST_SKIPPED]


func current_step_id(slot: int) -> String:
	if not is_active(slot):
		return ""
	var i := int(_slots[slot]["step"])
	var ids := step_ids()
	return ids[i] if i >= 0 and i < ids.size() else ""


func state_hash(slot: int) -> String:
	return RealmRng.hash_variant(JSON.stringify(to_dict(slot)))


# ------------------------------------------------------------------ the session's clock and helpers

func _tick() -> int:
	var s := session
	if s != null and s.get(&"chronicle") != null:
		return int(s.get(&"chronicle").call(&"get_tick"))
	return 0


# ------------------------------------------------------------------ offer, begin, skip

## Starts the line for `slot` (a New Journey) with the start choice on the card: the first step is already live, so
## walking to the Flagon is the same as "Show me the valley". Returns false when the slot already has a line.
func offer(slot: int, p_flavour: String, drive: String = "", rest_base: int = 0, bought_base: int = 0) -> bool:
	if slot < 0 or _slots.has(slot):
		return false
	var st := _new_state(p_flavour)
	st["drive"] = drive if (data().get("drive_lines", {}) as Dictionary).has(drive) else ""
	st["offered_tick"] = _tick()
	st["status"] = ST_ACTIVE
	st["started_tick"] = st["offered_tick"]
	st["rest_base"] = rest_base
	st["bought_base"] = bought_base
	_slots[slot] = st
	_start_step(slot, 0)
	return true


## "Show me the valley": the start choice leaves the card; the line goes on.
func begin(slot: int) -> bool:
	if not is_active(slot) or not offer_pending(slot):
		return false
	_slots[slot]["offer_pending"] = false
	return true


func offer_pending(slot: int) -> bool:
	return bool((_slots.get(slot, {}) as Dictionary).get("offer_pending", false))


func first_met(slot: int) -> Dictionary:
	return ((_slots.get(slot, {}) as Dictionary).get("met", {}) as Dictionary).duplicate()


func set_first_met(slot: int, met: Dictionary) -> void:
	if _slots.has(slot):
		_slots[slot]["met"] = met.duplicate()


## Marta's welcome is behind him: had, passed over with the evening, or set aside with the road.
func is_welcomed(slot: int) -> bool:
	if not is_active(slot) or marta_knows(slot) != MARTA_NEW:
		return true
	var st: Dictionary = _slots[slot]
	return "welcome" in (st["done"] as Array) or "welcome" in (st["set_aside"] as Array) or int(st["night_over"]) > 0 or count(slot, "welcome", "welcomed") > 0


## "I know these roads" (at the start), or "Set the guided road aside" (in the journal): every step not yet done is
## closed as set aside, every reward not yet paid is paid, the horse is granted, and the line ends in the same end
## state a full run reaches.
func skip(slot: int) -> bool:
	if not _slots.has(slot) or is_finished(slot):
		return false
	var st: Dictionary = _slots[slot]
	var tick := _tick()
	if st["started_tick"] < 0:
		st["started_tick"] = tick
	var ids := step_ids()
	var outcome := String(data().get("skip_outcome", "Set aside."))
	for i in ids.size():
		var sid := ids[i]
		if sid in (st["done"] as Array) or sid in (st["set_aside"] as Array):
			continue
		_journal_accept(slot, sid, tick)
		_journal_complete(slot, sid, tick, outcome)
		_pin(slot, sid)
		(st["set_aside"] as Array).append(sid)
		_pay_reward(slot, sid)
	if grant_horse.is_valid():
		grant_horse.call(slot)
	st["status"] = ST_SKIPPED
	st["offer_pending"] = false
	st["step"] = ids.size()
	st["progress"] = {}
	st["finished_tick"] = tick
	line_finished.emit(slot, ST_SKIPPED)
	return true


func set_card_hidden(slot: int, hidden: bool) -> void:
	if _slots.has(slot):
		_slots[slot]["card_hidden"] = hidden


func card_hidden(slot: int) -> bool:
	return bool((_slots.get(slot, {}) as Dictionary).get("card_hidden", false))


# ------------------------------------------------------------------ events

# The card must never stick (QA AUDIT_PLAYTEST_2, row 4): a deed counts whenever it is done. What a later step asks for is
# remembered (`ahead`) and is there when that step comes; the steps of the first evening ("evening" in the data: reach the
# Flagon, be welcomed, sleep) are passed over once their evening is behind him, and a step a later deed makes idle with
# that deed ("past_with"). What is left can be done on any day.

## The first step from the current one on that still needs `counter`, "" when none does.
func _step_wanting(slot: int, counter: String) -> String:
	if not is_active(slot):
		return ""
	var st: Dictionary = _slots[slot]
	var ids := step_ids()
	for i in range(int(st["step"]), ids.size()):
		var req := needs(slot, ids[i])
		if req.has(counter) and count(slot, ids[i], counter) < int(req[counter]):
			return ids[i]
	return ""


## How often `counter` of step `sid` is done so far, on the card or ahead of it.
func count(slot: int, sid: String, counter: String) -> int:
	var st: Dictionary = _slots.get(slot, {})
	if st.is_empty():
		return 0
	return int((st["progress"] as Dictionary).get(counter, 0)) if sid == current_step_id(slot) else int((st["ahead"] as Dictionary).get("%s.%s" % [sid, counter], 0))


## Is `sid` the current step or one still to come?
func is_open(slot: int, sid: String) -> bool:
	return is_active(slot) and step_index(sid) >= int(_slots[slot]["step"])


func _set_count(slot: int, sid: String, counter: String, value: int) -> void:
	var st: Dictionary = _slots[slot]
	if sid == current_step_id(slot):
		(st["progress"] as Dictionary)[counter] = value
	else:
		(st["ahead"] as Dictionary)["%s.%s" % [sid, counter]] = value


## The first morning is well up: whatever of the evening's steps is still open is behind him.
func night_is_over(slot: int) -> Array[String]:
	var none: Array[String] = []
	if not is_active(slot) or int(_slots[slot]["night_over"]) != 0:
		return none
	_slots[slot]["night_over"] = 1
	return _advance_while_done(slot)


## A step whose purpose is past: an evening step once he has slept or the night went by without him in a bed; any other
## once a later deed that makes it idle ("past_with" in the data: who cleared the crag needs no yard) is done in full.
func _is_past(slot: int, sid: String) -> bool:
	for later: Variant in step_def(sid).get("past_with", []):
		var req := needs(slot, String(later))
		var all := not req.is_empty()
		for c: String in req:
			all = all and count(slot, String(later), c) >= int(req[c])
		if all:
			return true
	if not bool(step_def(sid).get("evening", false)):
		return false
	return int(_slots[slot]["night_over"]) != 0 or (sid != "rest" and count(slot, "rest", "rested") > 0)


## Counts one game event toward the first step that still needs it, the current one or a later one. Returns the ids of
## the steps that completed (a step that is already satisfied on entry completes too).
func record(slot: int, counter: String, amount: int = 1) -> Array[String]:
	var done: Array[String] = []
	if not is_active(slot) or amount <= 0:
		return done
	var sid := _step_wanting(slot, counter)
	if sid == "":
		return done
	_set_count(slot, sid, counter, mini(count(slot, sid, counter) + amount, int(needs(slot, sid)[counter])))
	return _advance_while_done(slot)


## Sets a world fact (`crag_clear`, `horse`, `morning`) for the first step that needs it: the counter is the value, capped.
func set_fact(slot: int, counter: String, value: int) -> Array[String]:
	var done: Array[String] = []
	if not is_active(slot):
		return done
	var sid := _step_wanting(slot, counter)
	if sid == "":
		return done
	var v := clampi(value, 0, int(needs(slot, sid)[counter]))
	if count(slot, sid, counter) >= v:
		return done
	_set_count(slot, sid, counter, v)
	return _advance_while_done(slot)


## Whether the current step or a later one needs `counter` still (the scene asks before it reads an expensive fact).
func wants(slot: int, counter: String) -> bool:
	return _step_wanting(slot, counter) != ""


## The current step's checklist: [{counter, label, have, need}] in data order (lessons in the flavour's order).
func checklist(slot: int) -> Array:
	var out: Array = []
	if not is_active(slot):
		return out
	var sid := current_step_id(slot)
	var fl := flavour(slot)
	var req := needs(slot, sid)
	var prog: Dictionary = _slots[slot]["progress"]
	var keys: Array = lessons_for(slot) if bool(step_def(sid).get("lessons", false)) else req.keys()
	var labels: Dictionary = step_def(sid).get("checklist", {})
	for k: Variant in keys:
		var key := String(k)
		if not req.has(key):
			continue
		var label := lesson_text(key, "label", fl) if bool(step_def(sid).get("lessons", false)) else String(labels.get(key, key))
		out.append({"counter": key, "label": label, "have": int(prog.get(key, 0)), "need": int(req[key])})
	return out


## The lessons a pupil does on the straw men, not on Ser Aldric.
const ON_STRAW := ["light", "heavy", "bow", "spell", "throw"]


## The lesson the yard teaches now: the first of his order that is not learnt yet; "" outside the yard's step.
func next_lesson(slot: int) -> String:
	if not is_active(slot) or not bool(step_def(current_step_id(slot)).get("lessons", false)):
		return ""
	for c: Dictionary in checklist(slot):
		if int(c["have"]) < int(c["need"]):
			return String(c["counter"])
	return ""


func _step_done(slot: int) -> bool:
	var sid := current_step_id(slot)
	if sid == "":
		return false
	var req := needs(slot, sid)
	var prog: Dictionary = _slots[slot]["progress"]
	for k: Variant in req.keys():
		if int(prog.get(k, 0)) < int(req[k]):
			return false
	return true


func _advance_while_done(slot: int) -> Array[String]:
	var done: Array[String] = []
	var guard := 0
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
	return done


## Closes a step whose hour is past, as setting the road aside does: the journal says so, what it would have given is given.
func _pass_step(slot: int, sid: String) -> void:
	var st: Dictionary = _slots[slot]
	if sid == "arrival" and int(st["arrival_tick"]) < 0:
		st["arrival_tick"] = maxi(int(st["started_tick"]), int(st["offered_tick"]))      # the night is counted from the evening he came
	st["offer_pending"] = false
	_journal_complete(slot, sid, _tick(), String(data().get("pass_outcome", "")))
	(st["set_aside"] as Array).append(sid)
	_pay_reward(slot, sid)
	_start_step(slot, int(st["step"]) + 1)


func _start_step(slot: int, i: int) -> void:
	var st: Dictionary = _slots[slot]
	var ids := step_ids()
	if i >= ids.size():
		st["status"] = ST_COMPLETE
		st["step"] = ids.size()
		st["progress"] = {}
		st["finished_tick"] = _tick()
		line_finished.emit(slot, ST_COMPLETE)
		return
	st["step"] = i
	st["progress"] = {}
	for k: String in (st["ahead"] as Dictionary).keys():
		if k.begins_with(ids[i] + "."):
			(st["progress"] as Dictionary)[k.trim_prefix(ids[i] + ".")] = int(st["ahead"][k])
			(st["ahead"] as Dictionary).erase(k)
	st["step_tick"] = _tick()
	st["card_hidden"] = false
	var sid := ids[i]
	_journal_accept(slot, sid, int(st["step_tick"]))
	_pin(slot, sid)
	step_started.emit(slot, sid)


func _complete_step(slot: int, sid: String) -> void:
	var st: Dictionary = _slots[slot]
	var tick := _tick()
	if sid == "arrival":
		st["arrival_tick"] = tick
	st["offer_pending"] = false
	_journal_complete(slot, sid, tick, done_words(slot, sid))
	(st["done"] as Array).append(sid)
	_pay_reward(slot, sid, true)
	step_completed.emit(slot, sid)
	_start_step(slot, int(st["step"]) + 1)


# ------------------------------------------------------------------ journal, pins, rewards (the existing systems)

## A step's text for `slot`: its flavour's body, and on the arrival the line for why the player came (the creator's
## lifepath drive).
func step_body(slot: int, sid: String) -> String:
	var body := step_text(sid, "body", words_key(slot, sid))
	var drive := String((_slots.get(slot, {}) as Dictionary).get("drive", ""))
	if sid == "arrival" and drive == "resident":       # a life taken over: nobody's road brought them here
		body = step_text(sid, "body", "resident")
	elif sid == "arrival" and drive != "":
		body += " " + String((data().get("drive_lines", {}) as Dictionary).get(drive, ""))
	return body.strip_edges()


func quest_dict(slot: int, sid: String) -> Dictionary:
	var s := session
	var fl := flavour(slot)
	var sett := int(s.get(&"active_settlement_id")) if s != null else 0
	var sname := String(s.call(&"settlement_name", sett)) if s != null and s.has_method(&"settlement_name") else "Belorgard"
	var body := step_body(slot, sid)
	return {
		"quest_id": QUEST_PREFIX + sid,
		"quest_kind": QUEST_KIND,
		"situation_kind": "",
		"state": "active",
		"state_token": "open",
		"settlement_id": sett,
		"settlement_name": sname,
		"giver_name": "" if giver_gone(sid) else String(step_def(sid).get("giver", data().get("giver_default", ""))),
		"template_id": String(data().get("line_id", "the_road_in")),
		"surfaces": {"title": step_text(sid, "title", fl), "objective": step_text(sid, "objective", fl), "journal_full": body},
		"clock": {"clock_kind": "none", "days_remaining": 0, "urgency_tier": "calm", "stage": "simmer"},
	}


func _journal_accept(slot: int, sid: String, tick: int) -> void:
	var s := session
	if s == null or s.get(&"quest_log") == null:
		return
	var ql: PlayerQuestLog = s.get(&"quest_log")
	if ql.get_entry(slot, QUEST_PREFIX + sid).is_empty():
		ql.accept_quest(slot, quest_dict(slot, sid), tick)
	# The road's next step is tracked while the road is; a quest he chose to follow in the journal stays chosen.
	var cur := ql.get_pinned_quest_id(slot)
	if cur == "" or cur.begins_with(QUEST_PREFIX) or bool(_road_tracked.get(slot, false)):
		ql.pin_quest(slot, QUEST_PREFIX + sid)
	_road_tracked.erase(slot)


func _journal_complete(slot: int, sid: String, tick: int, outcome: String) -> void:
	var s := session
	if s == null or s.get(&"quest_log") == null:
		return
	var ql: PlayerQuestLog = s.get(&"quest_log")
	_road_tracked[slot] = ql.get_pinned_quest_id(slot) == QUEST_PREFIX + sid
	ql.complete_quest(slot, QUEST_PREFIX + sid, tick, outcome, [], true, slot)


func place_pos(place_id: String) -> Vector3:
	if places.get(place_id) is Vector3:
		return places[place_id]
	var p: Array = ((data().get("places", {}) as Dictionary).get(place_id, {}) as Dictionary).get("pos", [0.0, 0.0])
	return Vector3(float(p[0]), 0.0, float(p[1]))


static func pin_label(sid: String, flavour_id: String = "default") -> String:
	return "%s: %s" % [String(data().get("line_title", "The Road In")), step_text(sid, "title", flavour_id)]


func _pin(slot: int, sid: String) -> void:
	var st: Dictionary = _slots[slot]
	if sid in (st["pinned"] as Array):
		return
	var s := session
	if s == null or s.get(&"surfaces") == null or not (s.get(&"surfaces") as Object).call(&"has_player", slot):
		return
	var p := place_pos(String(step_def(sid).get("place", "")))
	var surf: Object = s.get(&"surfaces")
	surf.call(&"submit", slot, &"add_map_pin", {pos = Vector2i(roundi(p.x), roundi(p.z)),
		label = pin_label(sid, flavour(slot)), confidence = 100})
	surf.call(&"flush")
	(st["pinned"] as Array).append(sid)


## `done`: the step was carried out, not set aside or passed by.
func _pay_reward(slot: int, sid: String, done := false) -> void:
	var st: Dictionary = _slots[slot]
	if sid in (st["rewarded"] as Array):
		return
	(st["rewarded"] as Array).append(sid)
	var r := step_reward(sid, flavour(slot))
	var s := session
	if s == null:
		return
	var coin := int(r.get("coin_cp", 0))
	if done and bool(r.get("dear_covers", false)) and brought_dear(slot, sid):       # she asked for it at such a price, so she pays it
		coin += int((s.get(&"surfaces") as Object).call(&"buy_price_for", slot, StringName(String(step_def(sid).get("dear_good", "")))))
	if coin > 0 and s.get(&"surfaces") != null and (s.get(&"surfaces") as Object).call(&"has_player", slot):
		(s.get(&"surfaces") as Object).call(&"credit_coin", slot, coin)
		if s.get(&"purse") != null:
			(s.get(&"purse") as Object).call(&"reconcile", slot)
		if s.get(&"deeds") != null and (s.get(&"deeds") as Object).has_method(&"reconcile_purse"):
			(s.get(&"deeds") as Object).call(&"reconcile_purse", slot)   # WS5c: the people's ledger follows the purse
		st["coin_cp"] = int(st["coin_cp"]) + coin
	var item_key := String(r.get("item", ""))
	if item_key != "" and not giver_gone(sid):         # a keepsake from the hand of the dead is none
		var iid := _grant_item(slot, item_key)
		if iid != 0:
			(st["items"] as Array).append(RealmRng.to_hex64(iid))


func _grant_item(slot: int, item_key: String) -> int:
	var s := session
	var m9: Object = s.get(&"m9_world") if s != null else null
	var led: ItemLedger = m9.get(&"item_ledger") as ItemLedger if m9 != null else null
	if led == null or not led.is_slot_active(slot):
		return 0
	var row: Dictionary = (data().get("items", {}) as Dictionary).get(item_key, {})
	if row.is_empty():
		return 0
	var tick := _tick()
	var year := int(s.get(&"chronicle").call(&"get_year")) if s.get(&"chronicle") != null and s.get(&"chronicle").has_method(&"get_year") else 100
	var sname := String(s.call(&"settlement_name", int(s.get(&"active_settlement_id")))) if s.has_method(&"settlement_name") else "Belorgard"
	var it := ItemModel.create_loot_unique(0, item_key, {"doc": String(row.get("doc", "")), "tags": row.get("tags", []),
		"uses": [], "value": float(row.get("value", 1.0))}, {
		"world_seed": int(s.get(&"world_seed")), "maker_name": String(row.get("giver", "")), "origin_settlement": sname,
		"year": year, "tick": tick, "display_name": String(row.get("name", item_key)), "weight_kg": 0.2, "volume_l": 0.2})
	# Given, not looted: the item's history says who gave it and where.
	it.history.clear()
	it.record_event("traded", tick, year, 0, String(row.get("giver", "")), String(row.get("place", sname)),
		"Given by %s at %s" % [String(row.get("giver", "")), String(row.get("place", sname))])
	var res := led.add_item(slot, it)
	return int(res.get("item_id", 0)) if bool(res.get("ok", false)) else 0


## What the line leaves behind for `slot`, for comparing a full run with a skip: the journal's closed steps, the
## rewards paid (coin and item kinds), the pins and the status class.
func end_state(slot: int) -> Dictionary:
	var st: Dictionary = _slots.get(slot, {})
	var out := {"finished": is_finished(slot), "rewarded": [], "coin_cp": int(st.get("coin_cp", 0)), "item_kinds": [],
		"journal_closed": [], "pinned": []}
	var rew: Array = (st.get("rewarded", []) as Array).duplicate()
	rew.sort()
	out["rewarded"] = rew
	var pins: Array = (st.get("pinned", []) as Array).duplicate()
	pins.sort()
	out["pinned"] = pins
	var s := session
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
	return out


# ------------------------------------------------------------------ the card

## What the orientation card shows for `slot` (OnboardingOverlay.set_quest_beat): eyebrow, title, body, a hint with
## its key tokens resolved by `resolve` (Callable(String) -> String), the checklist lines, step n of N. {} when the
## line has nothing to show.
func beat(slot: int, resolve: Callable = Callable()) -> Dictionary:
	if not is_active(slot):
		return {}
	var sid := current_step_id(slot)
	var fl := flavour(slot)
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
	var held := String(step_now.get(slot, ""))
	var hint := step_text(sid, "hint_" + held, fl) if held != "" else ""
	if hint == "" and FlagonDoor.marked(session):
		hint = step_text(sid, "hint_hall", fl)      # the journey's Flagon is the hall in the town: nothing to press at its door
	if hint == "":
		hint = step_text(sid, "hint", fl)
	var body := step_body(slot, sid)
	var lessons := bool(step_def(sid).get("lessons", false))
	var parts: Array[String] = []
	var next_teach := ""
	var lesson := ""
	var note := ""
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
	if next_teach != "":
		# The yard teaches on the card: the next lesson is the body, the step's own words stay in the journal.
		body = next_teach if giver_gone(sid) else "Ser Aldric: " + next_teach
	# The card is small (OnboardingOverlay.TEXT_LINES): its own short words where the step has them, the line that says why he
	# came on the first one; the yard names the lesson in its title, and one thing to do needs no checklist beside its hint.
	var card := body if lessons else step_text(sid, "card", words_key(slot, sid))
	var drive := String((_slots[slot] as Dictionary).get("drive", ""))
	if sid == "arrival" and drive == "resident":
		card = body
	elif sid == "arrival" and drive != "":
		card = String((data().get("drive_lines", {}) as Dictionary).get(drive, ""))
	if card == "":
		card = body
	if resolve.is_valid():
		hint = String(resolve.call(hint))
		body = String(resolve.call(body))
		card = String(resolve.call(card))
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
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var rec: Dictionary = SaveGame.load_file_with_recovery(path, "")
	if not bool(rec.get("ok", false)):
		return {}
	var env: Dictionary = rec.get("envelope", {})
	var plyr: Dictionary = (env.get("chunks_by_tag", {}) as Dictionary).get("PLYR", {})
	var sec: Variant = (plyr.get("decoded_sections", {}) as Dictionary).get(str(slot), (plyr.get("decoded_sections", {}) as Dictionary).get(slot, {}))
	if not (sec is Dictionary):
		return {}
	var d: Variant = (sec as Dictionary).get(SUB_NAME, {})
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}
