class_name OrientationLine
extends RefCounted
## The first line of a journey, "Wilkin's Wagon", as a slot keeps it (its rules: WilkinLine). Not a second quest engine: it is one
## entry in the player's journal (PlayerQuestLog, `quest_kind = "orientation"`) that grows by a paragraph with each thing he
## learns, marked on the map (ValleySurfaces `add_map_pin`) and paid through the one purse and the slot's ItemLedger. The scene
## glue (ValleyOrientation) feeds it facts from the valley (`set_fact`). Ser Aldric's yard (`record`) is a course beside it.
## Until 31 December 2026 this was "The Road In", eight steps in a fixed order; journeys saved on it are read as before and
## go on from where they stood (`from_dict`, `settle_old`).
##
## A GameSession subsystem ("orientation", chunk PLYR, per slot), registered by ValleySession so Continue, the
## autosave ring and realm-travel snapshots carry it. Whole numbers and strings only (JSON keeps them exact; item ids
## as hex). Per player slot; no singletons; no RNG.

signal fact_set(slot: int, name: String)
signal told_him(slot: int, paragraph: String)       # a new paragraph in his journal: the pop-up says it
signal line_finished(slot: int, how: String)        # "home" | "sergeant"

const SUB_NAME := "orientation"
const SCHEMA_VERSION := 1
const DATA_PATH := "res://quests/data/orientation.json"
const FLAVOURS: Array[String] = ["blade", "bow", "staff", "hybrid"]
const QUEST_PREFIX := "orient_"
const QUEST_KIND := "orientation"
## Status values of a slot's line.
const ST_OFFERED := "offered"
const ST_ACTIVE := "active"
const ST_WAITING := "waiting"      # nothing is asked of him: the open world, or he said no. The line can still begin
const ST_COMPLETE := "complete"
const ST_SKIPPED := "skipped"      # set aside in a journey from before Wilkin
const LINE_ID := "wilkin"
const MARTA := "marta_quillfeather"
const ALDRIC := "ser_aldric"

static var _data_cache: Dictionary = {}

var _slots: Dictionary = {}         # player_slot -> state Dictionary (see _new_state)
var _session_ref: WeakRef = null
var _road_tracked: Dictionary = {}      # slot -> the step just closed was the quest he tracked (between two steps only)
## Live world positions of the line's places (id -> Vector3), set by the scene; data fallbacks otherwise.
var places: Dictionary = {}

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


## Whoever gives step `sid` is dead (somebody else may have the post by now): its `gone` words are said instead.
func giver_gone(sid: String) -> bool:
	return is_gone(String(step_def(sid).get("giver_key", "")))


func is_gone(key: String) -> bool:
	var dl: ValleyDeeds = session.get(&"deeds") as ValleyDeeds if session != null and key != "" else null
	return dl != null and TownLives.first_gone(dl.store, key)


## The slot lives the life of somebody of the town (New Journey's take-over).
func is_resident(slot: int) -> bool:
	return String((_slots.get(slot, {}) as Dictionary).get("drive", "")) == "resident"


## Slots whose state has just been read from a save (ValleyOrientation looks at them once and takes them out); not saved.
var read_anew := {}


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
	if not dd.has("line"):
		_from_the_road(st, dd)
	_slots[s] = st
	read_anew[s] = true
	return {"ok": true, "error": ""}


const LINE_FROM_ROAD := "road"         # read from an older save; its journal is still the road's (settle_old)
const ROAD_YARD := 4                   # the yard's place among the old road's eight steps

## A journey saved on "The Road In": where it stood becomes where it stands with Wilkin. One that had finished the road, or set it
## aside, keeps that and never hears of him.
static func _from_the_road(st: Dictionary, old: Dictionary) -> void:
	st["pinned"] = []                                     # they were steps; the places are marked anew as he is told of them
	if String(st["status"]) in [ST_COMPLETE, ST_SKIPPED]:
		return
	var i := int(old.get("step", 0))
	st["line"] = LINE_FROM_ROAD
	st["status"] = ST_ACTIVE
	# The road's sixth step was also passed over by who had only seen Hollowbone's door: then the men may still be on the crag
	# (a real save of 30 December). Who lies dead there the valley says itself (ValleyOrientation._poll_facts).
	st["facts"] = WilkinLine.from_the_road(i, "road" in (old.get("done", []) as Array))
	if i == ROAD_YARD:                                    # in the middle of his lessons: they go on, for the asking
		st["course"] = 1
		for k: Variant in (old.get("progress", {}) as Dictionary):
			(st["ahead"] as Dictionary)["yard." + String(k)] = int(old["progress"][k])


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
		"line": LINE_ID,          # absent in a journey from before Wilkin (from_dict)
		"facts": {},              # WilkinLine.FACTS: what is so
		"told": [],               # the paragraphs in his journal, in the order he learnt them
		"clock_tick": -1,         # when the boy's week began for him
		"course": 0,              # 1: he learns the whole of Ser Aldric's yard
		"flavour": normalize_flavour(flavour),
		"ahead": {},              # "yard.<lesson>" -> how often it is done
		"rest_base": 0,           # nights slept and things bought before the journey
		"bought_base": 0,
		"offered_tick": 0,
		"started_tick": -1,
		"arrival_tick": -1,       # when the player reached the Flagon (the night's rest is counted from it)
		"finished_tick": -1,
		"done": [],               # "yard" when its lessons are all learnt (older journeys: the road's steps)
		"set_aside": [],          # older journeys: the road's steps that were set aside
		"rewarded": [],           # what was paid: "yard", "home", with the captain's for the crag (older journeys: the road's steps)
		"items": [],              # granted item ids (hex)
		"coin_cp": 0,             # coin paid by the line, total
		"pinned": [],             # places marked on the map
		"offer_pending": true,    # New Journey's way to begin is not read yet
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


const UNTOUCHED_MIN := 7 * 1440

## He has gone his own way for a week and never spoke to Marta: the line steps back from the screen and the compass. It stays in the
## journal, and at her door it goes on.
func rests(slot: int) -> bool:
	return is_active(slot) and not WilkinLine.has(_facts(slot), "spoke") and not WilkinLine.begun(_facts(slot)) and _tick() - int(_slots[slot].get("offered_tick", 0)) >= UNTOUCHED_MIN


## Where the line stands (WilkinLine.step_of), "" when it asks nothing of him.
func current_step_id(slot: int) -> String:
	return WilkinLine.step_of(_facts(slot), is_gone(ALDRIC)) if is_active(slot) else ""



func state_hash(slot: int) -> String:
	return RealmRng.hash_variant(JSON.stringify(to_dict(slot)))


# ------------------------------------------------------------------ the session's clock and helpers

func _tick() -> int:
	var s := session
	if s != null and s.get(&"chronicle") != null:
		return int(s.get(&"chronicle").call(&"get_tick"))
	return 0


# ------------------------------------------------------------------ offer, begin, let go

## Starts the line for `slot` (a New Journey): he wants a bed for the night. Returns false when the slot already has a line.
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
	_accept(slot, WilkinLine.ENTRY_BED, bed_words(slot))
	_pin(slot, "flagon")
	return true


## New Journey has said how he wants to begin (there is no question in the valley any more): the line goes on.
func begin(slot: int) -> bool:
	if not is_active(slot) or not offer_pending(slot):
		return false
	_slots[slot]["offer_pending"] = false
	return true


## True until New Journey's way to begin has been read (ValleyOrientation._apply_journey_road).
func offer_pending(slot: int) -> bool:
	return bool((_slots.get(slot, {}) as Dictionary).get("offer_pending", false))


## The open world, and whoever takes over a life: nothing is asked of him, and nothing is taken away. The wagon still stands where it
## stands, Marta tells him when he asks her, and the line begins with one of them.
func wait_for_him(slot: int) -> bool:
	if not is_active(slot) or WilkinLine.begun(_facts(slot)):
		return false
	var st: Dictionary = _slots[slot]
	st["status"] = ST_WAITING
	st["offer_pending"] = false
	_close_bed(slot)
	return true


func first_met(slot: int) -> Dictionary:
	return ((_slots.get(slot, {}) as Dictionary).get("met", {}) as Dictionary).duplicate()


func set_first_met(slot: int, met: Dictionary) -> void:
	if _slots.has(slot):
		_slots[slot]["met"] = met.duplicate()


## Marta has spoken with him, or his first evening is behind him another way.
func is_welcomed(slot: int) -> bool:
	return not is_active(slot) or marta_knows(slot) != MARTA_NEW or fact(slot, "spoke") > 0 or fact(slot, "watch") > 0 or WilkinLine.taken_up(_facts(slot))


## He lets it go in the journal. Nothing is paid for it (the older road paid all it had), what he has stays his, and Marta can
## still be told that he will go after all.
func let_go(slot: int) -> bool:
	return is_active(slot) and WilkinLine.taken_up(_facts(slot)) and fact(slot, "sent") <= 0 and set_fact(slot, "no", 2)


## Is the first line's own business still open, so that nobody else may stop him with theirs? THE one rule for it, asked by
## the great lines (StoryEngine), what a person asks of him unbidden (ValleyTalk._regard_ask) and the residents' errands
## (ValleyErrands.asks). Why: in playtest 3 four people wanted something of a newcomer before he had a bed (Marta's coppers, her
## slate, "What You Left Behind" at her very door, a lead by the board), and he could follow none of it. One worry at a time:
## theirs come when Wilkin's matter is ended, refused or let go. What he goes and asks for himself is never held.
## Who has let it lie untouched for a week is free of it too (rests); once he takes it up again nothing new calls him till the boy is home.
## And for the evening he brought Wilkin home it is his still: a minute after her thanks another asked for him at the door.
func holds_others(slot: int) -> bool:
	var since := home_for(slot)
	return (is_active(slot) and (planted_waits_for_ever or not rests(slot)) or since >= 0 and since < JUST_HOME_MIN) and not planted_all_at_once


const JUST_HOME_MIN := 180              # so long nobody else wants anything of him
const HOME_DAY_MIN := 1440              # and so long, when somebody does, it is one of them (OneVoice.held)

## Game minutes since he brought Wilkin home, -1 when he has not.
func home_for(slot: int) -> int:
	var st: Dictionary = _slots.get(slot, {})
	if String(st.get("status", "")) != ST_COMPLETE or int(st.get("finished_tick", -1)) < 0 or not ("home" in (st.get("rewarded", []) as Array)):
		return -1
	return maxi(-1, _tick() - int(st["finished_tick"]))


## Game minutes since others may come to him, one of them on the first day (OneVoice.held): since he brought Wilkin home, or since the week
## was over in which he let it lie; -1 while it is his, or never was.
func free_for(slot: int) -> int:
	return _tick() - int(_slots[slot].get("offered_tick", 0)) - UNTOUCHED_MIN if rests(slot) and not planted_waits_for_ever else home_for(slot)


static var planted_waits_for_ever := false   # tests: as it was, a first line never touched shut every great line's mouth for good
static var planted_all_at_once := false      # tests: everybody at once, as it was


static func holds(p_session: Object, slot: int) -> bool:
	var l := of(p_session)
	return l != null and l.holds_others(slot)


# ------------------------------------------------------------------ facts

func _facts(slot: int) -> Dictionary:
	return (_slots.get(slot, {}) as Dictionary).get("facts", {}) as Dictionary


func facts(slot: int) -> Dictionary:
	return _facts(slot).duplicate()


func fact(slot: int, name: String) -> int:
	return int(_facts(slot).get(name, 0))


## Does the line still go on for him, asked for or not? (A line finished or set aside in an older journey never does.)
func is_open(slot: int) -> bool:
	return status(slot) in [ST_ACTIVE, ST_WAITING]


## `name` (WilkinLine.FACTS) is so. What it brings follows here and nowhere else: the journal's paragraph with its pop-up, the
## mark on the map, the pay, the end. False when it was so already, or the line is over (but Wilkin and the Howe are spoken of
## after the end: WilkinLine.AFTER).
func set_fact(slot: int, name: String, value: int = 1) -> bool:
	if value <= 0 or not (name in WilkinLine.FACTS) or not (is_open(slot) or (status(slot) == ST_COMPLETE and name in WilkinLine.AFTER)):
		return false
	var f := _facts(slot)
	var had := fact(slot, name)
	if had == value or (had > value and name in WilkinLine.GROWS) or (had > 0 and not (name in WilkinLine.GROWS) and not (name in WilkinLine.CHOICES)):
		return false
	var st: Dictionary = _slots[slot]
	f[name] = value
	var after_no := name in ["tally", "met"] and int(f.get("no", 0)) == 1      # the line is his again, and a card says so; he may
	if name == "yes" or after_no:                                              # let it go in the journal, and that stands (no = 2)
		f.erase("no")                                    # he thought better of it, in words or by looking into the wagon
	if name == "no":
		f.erase("yes")
	if name == "crag":
		f["gorm"] = 1
	if name == "at_flagon" and int(st["arrival_tick"]) < 0:
		st["arrival_tick"] = _tick()
	if int(st["clock_tick"]) < 0 and WilkinLine.begun(f):
		st["clock_tick"] = _tick()                       # the boy's week: from when he hears of it, or finds it
	if name in ["watch", "yes", "tally", "met", "no"]:         # (her first word finds him no bed yet)
		_close_bed(slot)
	if status(slot) == ST_WAITING and WilkinLine.taken_up(f):
		st["status"] = ST_ACTIVE
	var para := name + "_after_no" if after_no else WilkinLine.paragraph(f, name)
	if para != "":
		_tell(slot, para)
	if name == "no":
		st["status"] = ST_WAITING
		if _log() != null and _log().get_pinned_quest_id(slot) == QUEST_PREFIX + WilkinLine.ENTRY:
			_log().pin_quest(slot, "")
	if name == "howe" and value == 1:
		_open_howe(slot)
	if name in WilkinLine.ENDS:
		_finish(slot, name)
	elif is_active(slot):
		_pin(slot, current_step_id(slot))
	fact_set.emit(slot, name)
	return true


# ------------------------------------------------------------------ the Lamplit Howe, if this journey has one

const HOWE_KEEPER := "res://world/dungeons/db/howe_keeper.gd"      # DUNGEONS' own: site_of(session), buyer_known(session), ending(session)

## The keeper's script; null in a build that has no such place.
static func _keeper() -> GDScript:
	return load(HOWE_KEEPER) as GDScript if ResourceLoader.exists(HOWE_KEEPER) else null


## The id of the howe among this journey's places, "" where there is none: then the line ends with the boy at home, and nobody
## speaks of a light.
func howe_site() -> String:
	var k := _keeper()
	return String(k.call(&"site_of", session)) if k != null and session != null else ""


## Where it lies, INF where there is none.
func howe_pos() -> Vector3:
	var site := howe_site()
	var plan: Dictionary = ((session.get(&"site_dungeon_roster") as Dictionary).get("plans_by_site_id", {}) as Dictionary).get(site, {}) if site != "" else {}
	return Vector3((plan["pos"] as Vector2).x, 0.0, (plan["pos"] as Vector2).y) if plan.get("pos") is Vector2 else Vector3.INF


## The sequel's aim, with the way: the old man's light went out in a place he has never been.
func howe_aim() -> String:
	var dir := HorseStock.dir_word(place_pos("yard"), howe_pos()) if howe_pos().is_finite() else ""
	return say("aim.howe_at").replace("{dir}", dir) if dir != "" else say("aim.howe")


## Has the man who bought the oil owned to it?
func buyer_known() -> bool:
	var k := _keeper()
	return k != null and session != null and bool(k.call(&"buyer_known", session))


## Will Wilkin pour for the man who bought the oil? 1: he will, 2: he will not, 0: nobody has asked him. (For that man's own talk.)
static func wilkin_pours(p_session: Object, slot: int) -> int:
	var l := of(p_session)
	return l.fact(slot, "pours") if l != null else 0


func _open_howe(slot: int) -> void:
	var site := howe_site()
	if site == "" or _log() == null or not _log().get_entry(slot, QUEST_PREFIX + WilkinLine.ENTRY_HOWE).is_empty():
		return
	_accept(slot, WilkinLine.ENTRY_HOWE, say("para.howe"))
	if howe_pos().is_finite():
		_mark("howe", howe_pos(), slot)
	told_him.emit(slot, "howe")


## The howe is quiet, whichever way: its entry is done. The place's own journal tells how.
func see_the_howe(slot: int) -> void:
	var k := _keeper()
	var qid := QUEST_PREFIX + WilkinLine.ENTRY_HOWE
	if k != null and _log() != null and String(_log().get_entry(slot, qid).get("status", "")) == "active" and String(k.call(&"ending", session)) != "":
		_log().complete_quest(slot, qid, _tick(), "", [], true, slot)


func _finish(slot: int, how: String) -> void:
	var st: Dictionary = _slots[slot]
	if how == "home":
		_pay_reward(slot, "home")
		if fact(slot, "crag") > 0 and not ("road" in (st["rewarded"] as Array)):      # (the older road paid for them at the crag)
			pay(slot, int((data().get("captain", {}) as Dictionary).get("coin_cp", 0)))      # for the three, as she says
	st["status"] = ST_COMPLETE
	st["finished_tick"] = _tick()
	if _log() != null:
		if how == "home":
			_log().complete_quest(slot, QUEST_PREFIX + WilkinLine.ENTRY, _tick(), "", [], true, slot)
		else:
			_log().fail_quest(slot, QUEST_PREFIX + WilkinLine.ENTRY, _tick(), "")
	line_finished.emit(slot, how)


## The sergeant goes himself when the week is out (WilkinLine.sergeant_goes). `on_his_way`: the hero stands on the crag or in
## Hollowbone. True when it happened now.
func see_the_week(slot: int, now: int, on_his_way: bool) -> bool:
	return is_open(slot) and WilkinLine.sergeant_goes(_facts(slot), int(_slots[slot]["clock_tick"]), now, on_his_way) and set_fact(slot, "sergeant")


## The day the sergeant goes, -1 while the boy's week has not begun.
func term_day(slot: int) -> int:
	var t := int((_slots.get(slot, {}) as Dictionary).get("clock_tick", -1))
	return WilkinLine.term_day(t) if t >= 0 else -1


## Marta asks him for nothing for the bed: while he looks for her boy, and for good when he has brought him home.
func room_is_free(slot: int) -> bool:
	return fact(slot, "home") > 0 or (is_active(slot) and WilkinLine.taken_up(_facts(slot)))


# ------------------------------------------------------------------ Ser Aldric's yard: a course for whoever wants it

# The guided road once held him in the yard until six lessons were done. They are Ser Aldric's still, for the asking; they
# count whenever they are done, and what he gives a pupil is given once.

## Is there something left to learn there?
func yard_open(slot: int) -> bool:
	return has_slot(slot) and not ("yard" in (_slots[slot]["done"] as Array)) and not ("yard" in (_slots[slot]["set_aside"] as Array))


## Has he asked for the course?
func in_course(slot: int) -> bool:
	return yard_open(slot) and int(_slots[slot]["course"]) > 0


func take_course(slot: int, on := true) -> void:
	if yard_open(slot):
		_slots[slot]["course"] = int(on)


## How often lesson `counter` of the yard is done.
func count(slot: int, sid: String, counter: String) -> int:
	return int(((_slots.get(slot, {}) as Dictionary).get("ahead", {}) as Dictionary).get("%s.%s" % [sid, counter], 0))


## Does the yard still want `lesson`?
func wants(slot: int, lesson: String) -> bool:
	return yard_open(slot) and needs(slot, "yard").has(lesson) and count(slot, "yard", lesson) < int(needs(slot, "yard")[lesson])


## One lesson done once more. True when that was the last of them all.
func record(slot: int, lesson: String, amount: int = 1) -> bool:
	if amount <= 0 or not wants(slot, lesson):
		return false
	((_slots[slot] as Dictionary)["ahead"] as Dictionary)["yard." + lesson] = mini(count(slot, "yard", lesson) + amount, int(needs(slot, "yard")[lesson]))
	if next_lesson(slot) != "":
		return false
	(_slots[slot]["done"] as Array).append("yard")
	_slots[slot]["course"] = 0
	_pay_reward(slot, "yard")
	return true


## Ser Aldric's keepsake for the lesson against the axe: the same one the whole course gives, once.
func keepsake(slot: int) -> void:
	if has_slot(slot):
		_pay_reward(slot, "yard")


## The yard's checklist: [{counter, label, have, need}] in the flavour's order.
func checklist(slot: int) -> Array:
	var out: Array = []
	if not has_slot(slot):
		return out
	var req := needs(slot, "yard")
	for k: Variant in lessons_for(slot):
		if req.has(String(k)):
			out.append({"counter": String(k), "label": lesson_text(String(k), "label", flavour(slot)), "have": count(slot, "yard", String(k)), "need": int(req[String(k)])})
	return out


## The lessons a pupil does on the straw men, not on Ser Aldric.
const ON_STRAW := ["light", "heavy", "bow", "spell", "throw"]


## The first of his order that is not learnt yet, "" when he has them all.
func next_lesson(slot: int) -> String:
	for c: Dictionary in checklist(slot) if yard_open(slot) else []:
		if int(c["have"]) < int(c["need"]):
			return String(c["counter"])
	return ""


# ------------------------------------------------------------------ journal, pins, rewards (the existing systems)

## The names the line's words are told with ({town}: where the oil is bought), set by the valley.
var names := {}

func say(key: String, params := {}) -> String:
	var all := {"town": WilkinLine.words("some_town")}
	all.merge(names, true)
	all.merge(params, true)
	return WilkinLine.words(key, all)


## Has he paid for a room at the Flagon that he has not slept in, in a journey whose Flagon has one upstairs?
func _has_key(slot: int) -> bool:
	if not session is ValleySession or (session as ValleySession).rooms_rev < RoomsSwitch.UPPER_FLOOR:
		return false
	var sf := (session as ValleySession).surfaces
	return sf != null and sf.has_player(slot) and bool((sf.player_state(slot).get("rented_room", {}) as Dictionary).get("active", false))


## slot -> he and Ser Aldric are both in the Flagon this evening (ValleyOrientation says so each minute; not saved).
var aldric_seen_in := {}

## The aim now, one short sentence; "" when the line asks nothing.
func aim(slot: int, minute_of_day: int) -> String:
	var k := WilkinLine.aim_key(_facts(slot), current_step_id(slot), minute_of_day)
	if k.begins_with("aim.flagon") and is_resident(slot):
		k = "aim.flagon_day"                             # he has a bed of his own
	elif k == "aim.flagon" and _has_key(slot):
		k = "aim.flagon_key"
	elif k == "aim.aldric_night" and bool(aldric_seen_in.get(slot, false)):
		k = "aim.aldric_in"
	return say(k) if k != "" else ""


## The journal's entry the line stands in now.
func entry_id(slot: int) -> String:
	return QUEST_PREFIX + (WilkinLine.ENTRY_BED if ((_slots.get(slot, {}) as Dictionary).get("told", []) as Array).is_empty() else WilkinLine.ENTRY)


func _minute() -> int:
	return posmod(_tick(), 1440)


## Why he came to Belorgard, for the first entry: his own reason (the creator's lifepath), or that he lives here.
func bed_words(slot: int) -> String:
	var drive := String((_slots.get(slot, {}) as Dictionary).get("drive", ""))
	if drive == "resident":
		return say("bed.resident")
	var j: Variant = session.get(&"journey") if session != null else null
	var tie: Variant = (j as Dictionary).get("opening") if j is Dictionary else null
	if tie is Dictionary and String((tie as Dictionary).get("partner_key", "")) != "":
		return (say("bed.text") + " " + String((tie as Dictionary).get("hook", ""))).strip_edges()      # his past, in the creator's own words
	return (say("bed.text") + " " + String((data().get("drive_lines", {}) as Dictionary).get(drive, ""))).strip_edges()


func quest_dict(slot: int, entry: String, text: String) -> Dictionary:
	var s := session
	var sett := int(s.get(&"active_settlement_id")) if s != null else 0
	return {
		"quest_id": QUEST_PREFIX + entry, "quest_kind": QUEST_KIND, "situation_kind": "", "state": "active", "state_token": "open",
		"settlement_id": sett, "settlement_name": String(s.call(&"settlement_name", sett)) if s != null and s.has_method(&"settlement_name") else "Belorgard",
		"giver_name": "" if entry == WilkinLine.ENTRY_BED or is_gone(MARTA) else String(data().get("giver_default", "")),
		"template_id": String(data().get("line_id", "")),
		"surfaces": {"title": say(entry + ".title"), "objective": howe_aim() if entry == WilkinLine.ENTRY_HOWE else aim(slot, _minute()), "journal_full": text},
		"clock": {"clock_kind": "none", "days_remaining": 0, "urgency_tier": "calm", "stage": "simmer"},
	}


func _log() -> PlayerQuestLog:
	var s := session
	return s.get(&"quest_log") as PlayerQuestLog if s != null else null


## The bed is found, or no longer what he is after.
func _close_bed(slot: int) -> void:
	var qid := QUEST_PREFIX + WilkinLine.ENTRY_BED
	if _log() != null and String(_log().get_entry(slot, qid).get("status", "")) == "active":
		_road_tracked[slot] = _log().get_pinned_quest_id(slot) == qid
		_log().complete_quest(slot, qid, _tick(), "", [], true, slot)


func _accept(slot: int, entry: String, text: String) -> void:
	var ql := _log()
	if ql == null:
		return
	if ql.get_entry(slot, QUEST_PREFIX + entry).is_empty():
		ql.accept_quest(slot, quest_dict(slot, entry, text), _tick())
	var cur := ql.get_pinned_quest_id(slot)             # what he chose to follow in the journal stays chosen
	if cur == "" or cur.begins_with(QUEST_PREFIX) or bool(_road_tracked.get(slot, false)):
		ql.pin_quest(slot, QUEST_PREFIX + entry)
	_road_tracked.erase(slot)


## A new paragraph of the one entry. It is also what the pop-up says (`told_him`).
func _tell(slot: int, para: String) -> void:
	var told: Array = _slots[slot]["told"]
	var again := para in told
	if again and not (para in ["yes", "no", "let_go"]):
		return
	if not again:
		told.append(para)
	var ql := _log()
	var qid := QUEST_PREFIX + WilkinLine.ENTRY
	if ql != null:
		if ql.get_entry(slot, qid).is_empty():
			_accept(slot, WilkinLine.ENTRY, say("para." + para))
		else:
			(ql.accepted_entry(slot, qid)["notes"] as Array).append(say("para." + para))
			if not (para in ["no", "let_go", "gorm_no"]) and ql.get_pinned_quest_id(slot) == "":
				ql.pin_quest(slot, qid)
		ql.set_objective(slot, qid, say("aim.none") if fact(slot, "no") > 0 else aim(slot, _minute()))
	told_him.emit(slot, para)


## Keeps the open entry's line in the journal the same as the aim on the screen.
func sync_objective(slot: int, minute_of_day: int) -> void:
	if _log() != null and current_step_id(slot) != "":
		_log().set_objective(slot, entry_id(slot), aim(slot, minute_of_day))


## A journey from before Wilkin, once after it is read: the old road's open entry is closed in its own words, and what Marta's
## face says takes its place. What the road had given him he keeps.
func settle_old(slot: int) -> bool:
	var ql := _log()
	if ql == null or not is_active(slot) or String(_slots[slot]["line"]) != LINE_FROM_ROAD:
		return false
	_slots[slot]["line"] = LINE_ID
	for e: Dictionary in ql.get_entries(slot, "active"):
		var qid := String(e.get("quest_id", ""))
		if qid.begins_with(QUEST_PREFIX):
			_road_tracked[slot] = ql.get_pinned_quest_id(slot) == qid or bool(_road_tracked.get(slot, false))
			ql.complete_quest(slot, qid, _tick(), String(data().get("pass_outcome", "")), [], true, slot)
	if fact(slot, "watch") <= 0:
		_accept(slot, WilkinLine.ENTRY_BED, bed_words(slot))
	else:
		_tell(slot, "old_crag" if fact(slot, "crag") > 0 else "old")
	return true


func place_pos(place_id: String) -> Vector3:
	if places.get(place_id) is Vector3:
		return places[place_id]
	var p: Array = ((data().get("places", {}) as Dictionary).get(place_id, {}) as Dictionary).get("pos", [0.0, 0.0])
	return Vector3(float(p[0]), 0.0, float(p[1]))


## The mark on his map, once for each place, when he has been told of it.
func _pin(slot: int, sid: String) -> void:
	var place := String(WilkinLine.PLACE.get(sid, ""))
	if place != "":
		_mark(place, place_pos(place), slot)


func _mark(place: String, p: Vector3, slot: int) -> void:
	var st: Dictionary = _slots[slot]
	if place in (st["pinned"] as Array):
		return
	var s := session
	if s == null or s.get(&"surfaces") == null or not bool((s.get(&"surfaces") as Object).call(&"has_player", slot)):
		return
	var surf: Object = s.get(&"surfaces")
	surf.call(&"submit", slot, &"add_map_pin", {pos = Vector2i(roundi(p.x), roundi(p.z)), label = say("pin." + place), confidence = 100})
	surf.call(&"flush")
	(st["pinned"] as Array).append(place)


## What `step` pays ("yard": the pupil's keepsake; "home": Marta's coin and her latch-token), once.
func _pay_reward(slot: int, step: String) -> void:
	var st: Dictionary = _slots[slot]
	if step in (st["rewarded"] as Array):
		return
	(st["rewarded"] as Array).append(step)
	var r := step_reward(step, flavour(slot))
	pay(slot, int(r.get("coin_cp", 0)))
	var item_key := String(r.get("item", ""))
	if step == "home" and "rest" in (st["rewarded"] as Array):
		return                                          # the older road's first night has given him her token
	if item_key != "" and not giver_gone(step):         # a keepsake from the hand of the dead is none
		var iid := _grant_item(slot, item_key)
		if iid != 0:
			(st["items"] as Array).append(RealmRng.to_hex64(iid))


## `coin` coppers into the one purse.
func pay(slot: int, coin: int) -> void:
	var s := session
	if coin <= 0 or s == null or s.get(&"surfaces") == null or not bool((s.get(&"surfaces") as Object).call(&"has_player", slot)):
		return
	(s.get(&"surfaces") as Object).call(&"credit_coin", slot, coin)
	if s.get(&"purse") != null:
		(s.get(&"purse") as Object).call(&"reconcile", slot)
	if s.get(&"deeds") != null and (s.get(&"deeds") as Object).has_method(&"reconcile_purse"):
		(s.get(&"deeds") as Object).call(&"reconcile_purse", slot)   # WS5c: the people's ledger follows the purse
	_slots[slot]["coin_cp"] = int(_slots[slot]["coin_cp"]) + coin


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


## The open entry for the journal's page and the compass in the inn: {step_id, title, body, aim}. {} when nothing is asked of him.
func beat(slot: int, resolve: Callable = Callable()) -> Dictionary:
	var sid := current_step_id(slot)
	if sid == "":
		return {}
	var told: Array = _slots[slot]["told"]
	var body := say("para." + String(told[-1])) if not told.is_empty() else bed_words(slot)
	return {"quest_line": String(data().get("line_id", "")), "step_id": sid,
		"title": say((WilkinLine.ENTRY if not told.is_empty() else WilkinLine.ENTRY_BED) + ".title"),
		"body": String(resolve.call(body)) if resolve.is_valid() else body, "aim": aim(slot, _minute())}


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
