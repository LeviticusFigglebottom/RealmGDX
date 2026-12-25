class_name PersonStore
extends RefCounted
## Local stub of the Chronicle's people tables for M2, shaped exactly like SIM_CONTRACT v0.3 so it can later be
## replaced by (or backed by) the Chronicle DLL's `ChronicleView`:
##   Person (§6.2), Info (facts/memories/rumours, §6.11), Relationship (§6.11), Event (§6.12), Situation (§6.11),
##   PlayerSlot (§20.1). Fixed point: opinion permille i16, Lvl u8, fx Q16.16 ints, Tick i64 minutes.
##
## Reading = the §17.2 view methods (person, info_of, relationships, opinion, event, situation, people_at,
## schedule_of, events_since, why, players, knob). Writing = only `submit(actor_id, op, args, client_seq)` (player
## commands, journaled) and `submit_deed(deed)` (the Bubble's DeedResolver); both apply at the next tick boundary
## (P0 / Inbox). There is no player singleton: players are Persons with a PlayerSlot row (`player_join`).
##
## The systems that run on the tables (needs, mood, schedules, rumour spread, witnesses' memories, guard response,
## defeat outcomes) are in people_sim.gd and run in `advance_ticks` as two-phase passes (intents read-only ->
## sorted commands -> serial apply), with every draw from the counter RNG (people_rng.gd).

signal events_emitted(ids: PackedInt64Array)
signal ticked(tick: int)
signal player_joined(slot: int)
signal player_left(slot: int)

const E := preload("res://people/people_enums.gd")
const R := preload("res://people/people_rng.gd")
const D := preload("res://people/people_data.gd")
const Judge := preload("res://people/deed_judge.gd")
const Sim := preload("res://people/people_sim.gd")

const TIER_PLAYER := 4
const TIER_NOTABLE := 3
const INFO_CAP_NOTABLE := 32
const INFO_CAP_OTHER := 12
const REL_CAP := 30
## Bounded memory (docs/WORLD_VITALITY.md section P2, the walked valley's soak): an Event nobody holds a memory of any
## more (no Info row, no warrant, no open Situation, and not a cause of one of those, up to the 12 hops of `why` and
## `worldline`) is forgotten once it is this old, with the watch's "dealt with" marks for it. Without this the event
## table grew with every deed for as long as the game ran.
const EVENT_FORGET_TICKS := 60 * 1440
## The journal (the replay source since the last keyframe) keeps the newest JOURNAL_KEEP entries; it is trimmed when it
## reaches twice that. A save is a keyframe, so older entries are never replayed. Nothing else reads it.
const JOURNAL_KEEP := 64
## A deed is news for a month: heard of later, it no longer moves an opinion or holds off its fading (is_news).
const OPINION_NEWS_TICKS := 30 * 1440

# Serialisation / hash order of each table (§6.1: the field list is the order).
const PERSON_FIELDS := ["id", "flags", "created", "origin_settlement", "origin_household_slot", "birth_tick", "twin_index",
	"death_tick", "sex", "body", "name", "culture", "faith", "household", "residence", "location", "party", "role",
	"employer", "liege", "traits", "quirks", "attributes", "health", "wounds", "fame", "infamy", "wealth", "needs",
	"mood", "ambitions", "schedule_phase", "last_local_tick", "look_rev", "tier_state", "office", "plot", "spouse", "parent"]
const INFO_FIELDS := ["event", "subject", "source", "confidence", "valence", "salience", "hops", "distortion", "learned"]
const EVENT_FIELDS := ["id", "tick", "kind", "subkind", "place", "actors", "causes", "magnitude", "base_importance",
	"payload", "flags", "origin", "deed_kind"]
const SITUATION_FIELDS := ["id", "kind", "wanting", "subjects", "place", "urgency", "due", "stakes", "causes", "state",
	"event", "subkind", "strikes", "ladder"]
const SLOT_FIELDS := ["slot", "person", "joined", "focus_province", "last_client_seq", "flags"]

var seed := 0x5EED
var tick := 0
var knobs: Dictionary = {}

var persons: Dictionary = {}       # id -> row (PERSON_FIELDS)
var info: Dictionary = {}          # holder -> Array[row (INFO_FIELDS)]
var rels: Dictionary = {}          # from -> {to -> {opinion, familiarity, bonds}}
var events: Dictionary = {}        # id -> row
var situations: Dictionary = {}    # id -> row
var places: Dictionary = {}        # id -> {id, type, role, name, settlement}   (stub Settlement/Building/Site rows)
var slots: Array = []              # PSLT rows sorted by slot
var names: Dictionary = {}         # id -> {name, first}  [derived] realised NameRef text (theme grammar output)
var extra: Dictionary = {}         # id -> {job, home, table, seat, look, age_band}  stub data the Bubble/presenter uses
var schedule: Dictionary = {}      # person -> {activity, action, place, table, since}  [region]
var goals: Dictionary = {}         # person -> {goal, target, cause, since}  [region] (ProposeGoal to the Bubble)
var handled: Dictionary = {}       # "guard:event" -> true  [region] (a guard acts on a crime once)
var silenced: Dictionary = {}      # "person:event" -> 0 (paid: for good) or the tick the fear of speaking wears off [region]
var settlement_id := 0
var venue := 0                     # the inn's Building id (where the evening happens)
var _hour_noise := 60
var settlement_info: Dictionary = {}
var land := ""                     # the land the town stands in, told by the valley (LandOf); never saved here
var town_pressure := 0             # TownPressure target the valley sets from the Chronicle settlement (crisis < 0)
var town_mood := 0                 # the felt town mood in tenths, eased hourly toward town_pressure x 10 (PeopleSim)
var season_shift := 0              # days this journey's calendar runs ahead of a year that begins with spring (ValleyDeeds; read by talk)
var season_fixed := ""             # the one season of a journey without seasons ("": they turn)
var town_reasons: Array = []       # TownPressure reason tokens behind town_pressure, worst first
var town_story: Dictionary = {}    # TownStory: each matter's stage (coming, here, easing, over) and who left (presentation)
var town_names: Dictionary = {}    # what the town's talk names: settlement, realm, ruler, enemy, building (Chronicle words)
var lives: Dictionary = {}         # TownLives: the town's births, deaths and heirs ({}: not begun; old saves begin on the day they load)
var quirk_reg: Array = []          # u16 quirk id -> registry entry (people/data/quirks.json)
var activities: Array = []         # people/data/activities.json activities

var tags: Array[StringName] = [&""]   # TagId interning (0 = none)
var _tag_index: Dictionary = {&"": 0}
var _serial: Dictionary = {}       # type -> last serial
var _inbox: Array = []             # [{kind: "cmd"|"deed", ...}] applied at the next tick boundary
var journal: Array = []            # every accepted command and deed, in arrival order (replay source)
var _journal_seq := 0
var _arrival := 0
var _pending_events := PackedInt64Array()
var rev := 0
var _dirty: Dictionary = {}        # table -> {id: true}
var _compression: Dictionary = {}  # slot -> factor (RequestCompression)
var granted_compression := 0.0


func _init(p_seed: int = 0x5EED, knob_overrides: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	seed = p_seed
	zzt = LoadTrace.zz(zzt, "person_store.gd _init:105")
	knobs = D.knob_defaults()
	zzt = LoadTrace.zz(zzt, "person_store.gd _init:106")
	for k in knob_overrides:
		knobs[k] = knob_overrides[k]
	zzt = LoadTrace.zz(zzt, "person_store.gd _init:108")
	var q: Variant = D.local("quirks.json")
	zzt = LoadTrace.zz(zzt, "person_store.gd _init:109")
	quirk_reg = (q as Dictionary).get("quirks", []) if q is Dictionary else []
	zzt = LoadTrace.zz(zzt, "person_store.gd _init:110")
	var a: Variant = D.local("activities.json")
	zzt = LoadTrace.zz(zzt, "person_store.gd _init:111")
	activities = (a as Dictionary).get("activities", []) if a is Dictionary else []
	zzt = LoadTrace.zz(zzt, "person_store.gd _init:112")
	if a is Dictionary:
		_hour_noise = int((a as Dictionary).get("hour_noise", 60))


# ---------------------------------------------------------------- ids, tags, time

func new_id(type: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := int(_serial.get(type, 0)) + 1
	zzt = LoadTrace.zz(zzt, "person_store.gd new_id:120")
	_serial[type] = n
	zzt = LoadTrace.zz(zzt, "person_store.gd new_id:121")
	return (type << 56) | n


static func type_of(id: int) -> int:
	var zzt := Time.get_ticks_usec()
	return (id >> 56) & 0x7F


func tag(token: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	if _tag_index.has(token):
		return _tag_index[token]
	zzt = LoadTrace.zz(zzt, "person_store.gd tag:131")
	tags.append(token)
	zzt = LoadTrace.zz(zzt, "person_store.gd tag:132")
	_tag_index[token] = tags.size() - 1
	zzt = LoadTrace.zz(zzt, "person_store.gd tag:133")
	return tags.size() - 1


func token(t: int) -> StringName:
	var zzt := Time.get_ticks_usec()
	return tags[t] if t >= 0 and t < tags.size() else &""


static func day_of(t: int) -> int:
	var zzt := Time.get_ticks_usec()
	return floori(t / 1440.0)


static func minute_of_day(t: int) -> int:
	var zzt := Time.get_ticks_usec()
	return posmod(t, 1440)


static func hour_of(t: int) -> int:
	var zzt := Time.get_ticks_usec()
	return posmod(t, 1440) / 60


func knob(key: String, fallback: Variant = null) -> Variant:
	var zzt := Time.get_ticks_usec()
	var v: Variant = knobs.get(key, fallback)
	zzt = LoadTrace.zz(zzt, "person_store.gd knob:154")
	return fallback if typeof(v) == TYPE_NIL else v


func get_tick() -> int:
	var zzt := Time.get_ticks_usec()
	return tick


func get_calendar() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := day_of(tick)
	zzt = LoadTrace.zz(zzt, "person_store.gd get_calendar:163")
	return {"tick": tick, "day": d, "year": d / 360, "month": (d % 360) / 30, "day_of_month": d % 30,
		"dow": d % 6, "hour": hour_of(tick), "minute": minute_of_day(tick) % 60}


func _touch(table: String, id: int) -> void:
	var zzt := Time.get_ticks_usec()
	rev += 1
	zzt = LoadTrace.zz(zzt, "person_store.gd _touch:169")
	if not _dirty.has(table):
		_dirty[table] = {}
	zzt = LoadTrace.zz(zzt, "person_store.gd _touch:171")
	_dirty[table][id] = true


func activities_noise() -> int:
	var zzt := Time.get_ticks_usec()
	return _hour_noise


func place_by_key(key: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	var keys := places.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd place_by_key:180")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd place_by_key:181")
	for k: int in keys:
		if StringName(places[k].get("key", "")) == key:
			return k
	zzt = LoadTrace.zz(zzt, "person_store.gd place_by_key:184")
	return 0


## Whether `id` lives in another town than this store's own (ValleyLawTowns: whoever of a town of the country saw a crime,
## was robbed, keeps its watch or sits in its court). They keep to their own town: no evening here, no gossip with ours.
func is_visitor(id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return persons.has(id) and int((persons[id] as Dictionary).get("residence", settlement_id)) != settlement_id


## Lets a person go for good, with all that is held of them (a visitor who knows nothing any more).
func remove_person(id: int) -> void:
	var zzt := Time.get_ticks_usec()
	for t: Dictionary in [persons, names, extra, info, rels, schedule, goals]:
		t.erase(id)
	zzt = LoadTrace.zz(zzt, "person_store.gd remove_person:197")
	for k: Variant in rels:
		(rels[k] as Dictionary).erase(id)
	zzt = LoadTrace.zz(zzt, "person_store.gd remove_person:199")
	for book: Dictionary in [handled, silenced]:
		for hk: Variant in book.keys():
			if int(String(hk).get_slice(":", 0)) == id:
				book.erase(hk)
	zzt = LoadTrace.zz(zzt, "person_store.gd remove_person:203")
	for tb: String in ["persons", "info", "rels", "schedule", "goals"]:
		if _dirty.has(tb):
			(_dirty[tb] as Dictionary).erase(id)


func person_by_key(key: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	var keys := extra.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd person_by_key:210")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd person_by_key:211")
	for k: int in keys:
		if StringName(extra[k].get("key", "")) == key:
			return k
	zzt = LoadTrace.zz(zzt, "person_store.gd person_by_key:214")
	return 0


# ---------------------------------------------------------------- creation (seeding / genesis stand-in)

## Creates a Person row. `spec`: name, first, sex ("f"/"m"/"x"), role (token), traits[8], quirks (tokens), attributes[5],
## wealth (coin), faith (token), residence/location (place ids), flags, tier_state; extra: job, home, table, seat, look, age_band.
func add_person(spec: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var id := new_id(E.T_PERSON)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:223")
	var q: Array = [0, 0, 0]
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:224")
	var qi := 0
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:225")
	for tok in spec.get("quirks", []):
		var idx := quirk_index(StringName(tok))
		if idx > 0 and qi < 3:
			q[qi] = idx
			qi += 1
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:230")
	var tr: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:231")
	for i in 8:
		tr.append(clampi(int((spec.get("traits", [0, 0, 0, 0, 0, 0, 0, 0]) as Array)[i]), -100, 100))
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:233")
	var row := {
		"id": id, "flags": int(spec.get("flags", E.P_ALIVE | E.P_NOTABLE | E.P_PERMANENT)), "created": tick,
		"origin_settlement": settlement_id, "origin_household_slot": 0, "birth_tick": tick - 518400 * 30, "twin_index": 0,
		"death_tick": -1, "sex": {"f": 0, "m": 1}.get(spec.get("sex", "x"), 2), "body": 0,
		"name": {"culture": 0, "name_seed": R.u32(R.hash_str(str(spec.get("name", "")))), "epithet": 0, "lineage_seed": 0, "parent_seed": 0},
		"culture": 0, "faith": tag(StringName(spec.get("faith", ""))), "household": 0, "residence": settlement_id,
		"location": int(spec.get("location", 0)), "party": 0, "role": tag(StringName(spec.get("role", "role.laborer"))),
		"employer": 0, "liege": 0, "traits": tr, "quirks": q, "attributes": spec.get("attributes", [50, 50, 50, 50, 50]).duplicate(),
		"health": 255, "wounds": 0, "fame": 0, "infamy": 0, "wealth": int(spec.get("wealth", 10)) * E.FX_ONE,
		"needs": [200, 200, 180, 150, 150, 160], "mood": 0,
		"ambitions": [{"template": 0, "target": 0, "progress": 0, "since": 0}, {"template": 0, "target": 0, "progress": 0, "since": 0}],
		"schedule_phase": 0, "last_local_tick": tick, "look_rev": 0, "tier_state": int(spec.get("tier_state", TIER_NOTABLE)),
		"office": 0, "plot": 0, "spouse": 0, "parent": 0,
	}
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:247")
	persons[id] = row
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:248")
	names[id] = {"name": str(spec.get("name", "someone")), "first": str(spec.get("first", spec.get("name", "someone")))}
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:249")
	extra[id] = {"job": StringName(spec.get("job", "")), "home": int(spec.get("home", 0)), "table": StringName(spec.get("table", "")),
		"seat": StringName(spec.get("seat", "")), "look": StringName(spec.get("look", "")), "age_band": StringName(spec.get("age_band", "adult")),
		"key": StringName(spec.get("key", ""))}
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:252")
	info[id] = []
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:253")
	rels[id] = {}
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:254")
	_touch("persons", id)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_person:255")
	return id


func add_place(type: int, role: StringName, pname: String, settlement: int = 0, key: StringName = &"") -> int:
	var zzt := Time.get_ticks_usec()
	var id := new_id(type)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_place:260")
	places[id] = {"id": id, "type": type, "role": role, "name": pname, "settlement": settlement, "key": key}
	zzt = LoadTrace.zz(zzt, "person_store.gd add_place:261")
	_touch("places", id)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_place:262")
	return id


func quirk_index(tok: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	for i in quirk_reg.size():
		if StringName(quirk_reg[i].get("token", "")) == tok:
			return i
	zzt = LoadTrace.zz(zzt, "person_store.gd quirk_index:269")
	return 0


## Effect tags of a person's quirks, e.g. ["habit(hum)", "vice(drink)"].
func quirk_effects(id: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd quirk_effects:275")
	var p: Dictionary = persons.get(id, {})
	zzt = LoadTrace.zz(zzt, "person_store.gd quirk_effects:276")
	for qid in p.get("quirks", []):
		if int(qid) > 0 and int(qid) < quirk_reg.size():
			for e in quirk_reg[int(qid)].get("effects", []):
				out.append(String(e))
	zzt = LoadTrace.zz(zzt, "person_store.gd quirk_effects:280")
	return out


func quirk_tokens(id: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd quirk_tokens:285")
	for qid in (persons.get(id, {}) as Dictionary).get("quirks", []):
		if int(qid) > 0 and int(qid) < quirk_reg.size():
			out.append(StringName(quirk_reg[int(qid)].token))
	zzt = LoadTrace.zz(zzt, "person_store.gd quirk_tokens:288")
	return out


func set_rel(from: int, to: int, opinion_pm: int, familiarity: int, bonds: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not rels.has(from):
		rels[from] = {}
	zzt = LoadTrace.zz(zzt, "person_store.gd set_rel:294")
	rels[from][to] = {"opinion": clampi(opinion_pm, -1000, 1000), "familiarity": clampi(familiarity, 0, 255), "bonds": bonds}
	zzt = LoadTrace.zz(zzt, "person_store.gd set_rel:295")
	_evict_rels(from)
	zzt = LoadTrace.zz(zzt, "person_store.gd set_rel:296")
	_touch("rels", from)


## Adds to an edge (creating it). Familiarity saturates at 255.
func nudge_rel(from: int, to: int, d_opinion: int, d_fam: int = 0, add_bonds: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	if from == to or from == 0 or to == 0:
		return
	zzt = LoadTrace.zz(zzt, "person_store.gd nudge_rel:303")
	var r: Dictionary = rels.get(from, {}).get(to, {"opinion": 0, "familiarity": 0, "bonds": 0})
	zzt = LoadTrace.zz(zzt, "person_store.gd nudge_rel:304")
	set_rel(from, to, int(r.opinion) + d_opinion, int(r.familiarity) + d_fam, int(r.bonds) | add_bonds)


func _evict_rels(from: int) -> void:
	var zzt := Time.get_ticks_usec()
	var m: Dictionary = rels[from]
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_rels:309")
	if m.size() <= REL_CAP:
		return
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_rels:311")
	var worst := 0
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_rels:312")
	var wv := 1 << 40
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_rels:313")
	var keys := m.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_rels:314")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_rels:315")
	for to: int in keys:
		var r: Dictionary = m[to]
		if int(r.bonds) & (E.B_KIN | E.B_SPOUSE | E.B_OATH | E.B_LIFE_DEBT):
			continue
		var v := absi(int(r.opinion)) * int(r.familiarity)
		if v < wv:
			wv = v
			worst = to
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_rels:323")
	if worst != 0:
		m.erase(worst)


## Emits an Event row (APPLY-phase only). `actors` = [[id, role], ...] (≤4). Returns the EventId.
func emit_event(kind: StringName, actors: Array = [], place: int = 0, magnitude_fx: int = E.FX_ONE, subkind: StringName = &"",
		causes: Array = [0, 0], payload: Array = [0, 0], flags: int = 0, origin: int = E.O_CHRONICLE, deed_kind: int = 0, at_tick: int = -1) -> int:
	var zzt := Time.get_ticks_usec()
	var id := new_id(E.T_EVENT)
	zzt = LoadTrace.zz(zzt, "person_store.gd emit_event:331")
	var acts: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd emit_event:332")
	for a in actors.slice(0, 4):
		acts.append([int(a[0]), int(a[1])])
		if is_player(int(a[0])):
			flags |= E.E_PLAYER_INVOLVED
	zzt = LoadTrace.zz(zzt, "person_store.gd emit_event:336")
	var c: Array = [int(causes[0]) if causes.size() > 0 else 0, int(causes[1]) if causes.size() > 1 else 0]
	zzt = LoadTrace.zz(zzt, "person_store.gd emit_event:337")
	events[id] = {"id": id, "tick": tick if at_tick < 0 else at_tick, "kind": E.event_kind(kind), "subkind": tag(subkind),
		"place": place, "actors": acts, "causes": c, "magnitude": magnitude_fx, "base_importance": magnitude_fx,
		"payload": [int(payload[0]), int(payload[1]) if payload.size() > 1 else 0], "flags": flags, "origin": origin,
		"deed_kind": deed_kind}
	zzt = LoadTrace.zz(zzt, "person_store.gd emit_event:341")
	_pending_events.append(id)
	zzt = LoadTrace.zz(zzt, "person_store.gd emit_event:342")
	_touch("events", id)
	zzt = LoadTrace.zz(zzt, "person_store.gd emit_event:343")
	return id


## Inserts (or refreshes) an Info row for `holder`. Keeps one row per event per holder (the most confident).
## Applies the holder's judgement to their opinion of the agent on first arrival. Returns true if new.
func add_info(holder: int, event_id: int, hops: int, confidence: int, distortion: int = 0, source: int = 0,
		salience: int = 180, learned: int = -1) -> bool:
	var zzt := Time.get_ticks_usec()
	if not persons.has(holder) or not events.has(event_id):
		return false
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:352")
	var rows: Array = info.get(holder, [])
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:353")
	var ev: Dictionary = events[event_id]
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:354")
	for r: Dictionary in rows:
		if int(r.event) == event_id:
			if confidence > int(r.confidence):
				r.confidence = confidence
				r.hops = mini(int(r.hops), hops)
				_touch("info", holder)
			return false
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:361")
	var subj := _subject_of(ev)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:362")
	var val := Judge.judge(self, holder, ev)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:363")
	if int(ev.kind) != E.event_kind(&"Deed"):
		val = _event_valence(holder, ev)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:365")
	var row := {"event": event_id, "subject": subj, "source": source, "confidence": clampi(confidence, 0, 255),
		"valence": clampi(val, -100, 100), "salience": clampi(salience, 0, 255), "hops": clampi(hops, 0, 255),
		"distortion": clampi(distortion, 0, 255), "learned": tick if learned < 0 else learned}
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:368")
	rows.append(row)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:369")
	info[holder] = rows
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:370")
	_evict_info(holder)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:371")
	_touch("info", holder)
	# Opinion of the agent moves by the canonical judgement (DIALOGUE §6, deed_surfacing judgement doc), while the deed
	# is news (OPINION_NEWS_TICKS).
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:374")
	var agent := _actor(ev, E.R_AGENT)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:375")
	if agent != 0 and agent != holder and int(ev.kind) == E.event_kind(&"Deed") and is_news(ev):
		nudge_rel(holder, agent, Judge.opinion_delta(self, holder, ev, hops), 4 if hops == 0 else 1)
	zzt = LoadTrace.zz(zzt, "person_store.gd add_info:377")
	return true


## Whether `ev` is still news: a deed moves the opinion of whoever hears of it only within OPINION_NEWS_TICKS of the
## deed. Old news moves no one: once memories are full, a fact pushed out of one and told again weeks later was judged
## again on every return, and the soak's helper was loved by all at the 1000 clamp within three weeks of the town's
## memories filling (docs/WORLD_VITALITY.md section P2).
func is_news(ev: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return tick - int(ev.get("tick", tick)) <= OPINION_NEWS_TICKS


func _evict_info(holder: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rows: Array = info[holder]
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_info:390")
	var p: Dictionary = persons[holder]
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_info:391")
	var cap := INFO_CAP_NOTABLE if (int(p.flags) & (E.P_NOTABLE | E.P_PLAYER)) else INFO_CAP_OTHER
	zzt = LoadTrace.zz(zzt, "person_store.gd _evict_info:392")
	while rows.size() > cap:
		var wi := 0
		for i in range(1, rows.size()):
			var a: Dictionary = rows[i]
			var b: Dictionary = rows[wi]
			var va := int(a.salience) * int(a.confidence)
			var vb := int(b.salience) * int(b.confidence)
			if va < vb or (va == vb and (int(a.learned) < int(b.learned) or (int(a.learned) == int(b.learned) and int(a.event) < int(b.event)))):
				wi = i
		rows.remove_at(wi)


func _event_valence(holder: int, ev: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var k: StringName = E.EVENT_KINDS[int(ev.kind)]
	zzt = LoadTrace.zz(zzt, "person_store.gd _event_valence:406")
	var base: int = {&"CaravanLost": -25, &"PriceShock": -15, &"Execution": -10, &"Birth": 30, &"Married": 30,
		&"SituationOpened": -10, &"Judgement": 0, &"Death": -30}.get(k, 0)
	zzt = LoadTrace.zz(zzt, "person_store.gd _event_valence:408")
	if _actor(ev, E.R_VICTIM) == holder:
		base *= 3
	zzt = LoadTrace.zz(zzt, "person_store.gd _event_valence:410")
	if k == &"Execution":
		base += E.pole(persons[holder].traits, &"cruel") / 4
	zzt = LoadTrace.zz(zzt, "person_store.gd _event_valence:412")
	return base


func _subject_of(ev: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var a := _actor(ev, E.R_AGENT)
	zzt = LoadTrace.zz(zzt, "person_store.gd _subject_of:417")
	return a if a != 0 else _actor(ev, E.R_VICTIM)


static func _actor(ev: Dictionary, role: int) -> int:
	var zzt := Time.get_ticks_usec()
	for a: Array in ev.actors:
		if int(a[1]) == role:
			return int(a[0])
	zzt = LoadTrace.zz(zzt, "person_store.gd _actor:424")
	return 0


func open_situation(kind: StringName, wanting: Array, subjects: Array, place: int, urgency_fx: int, due: int,
		stakes_fx: int, causes: Array, subkind: StringName = &"", ladder: int = 0) -> int:
	var zzt := Time.get_ticks_usec()
	var id := new_id(E.T_SITUATION)
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:430")
	var w: Array = [0, 0, 0]
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:431")
	var s: Array = [0, 0, 0]
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:432")
	for i in mini(3, wanting.size()):
		w[i] = int(wanting[i])
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:434")
	for i in mini(3, subjects.size()):
		s[i] = int(subjects[i])
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:436")
	var c: Array = [int(causes[0]) if causes.size() > 0 else 0, int(causes[1]) if causes.size() > 1 else 0]
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:437")
	var actors: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:438")
	if w[0] != 0:
		actors.append([w[0], E.R_BENEFICIARY])
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:440")
	if s[0] != 0:
		actors.append([s[0], E.R_TARGET])
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:442")
	var ev := emit_event(&"SituationOpened", actors, place, urgency_fx, StringName(kind), c)
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:443")
	situations[id] = {"id": id, "kind": E.situation_kind(kind), "wanting": w, "subjects": s, "place": place,
		"urgency": urgency_fx, "due": due, "stakes": stakes_fx, "causes": c, "state": E.S_OPEN, "event": ev,
		"subkind": tag(subkind), "strikes": 0, "ladder": ladder}
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:446")
	_touch("situations", id)
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situation:447")
	return id


# ---------------------------------------------------------------- players (no singleton; §20.1)

## Creates (or adopts, if `adopt` is a Person id) the Person for `slot` and the PSLT row; emits PlayerJoined.
func player_join(slot: int, display_name: String, opts: Dictionary = {}) -> int:
	var zzt := Time.get_ticks_usec()
	var id := int(opts.get("adopt", 0))
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:455")
	if id == 0:
		id = add_person({"name": display_name, "first": display_name.split(" ")[0], "sex": opts.get("sex", "x"),
			"role": opts.get("role", "role.laborer"), "traits": [0, 0, 0, 0, 0, 0, 0, 0], "wealth": opts.get("wealth", 40),
			"flags": E.P_ALIVE | E.P_PLAYER | E.P_PERMANENT, "tier_state": TIER_PLAYER, "location": opts.get("location", 0)})
	else:
		persons[id].flags = int(persons[id].flags) | E.P_PLAYER
		persons[id].tier_state = TIER_PLAYER
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:462")
	extra[id]["background"] = StringName(opts.get("background", "nobody"))
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:463")
	extra[id]["look_phrase"] = str(opts.get("look_phrase", "a dusty traveller"))
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:464")
	persons[id].flags = int(persons[id].flags) | E.P_IN_BUBBLE
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:465")
	for i in slots.size():
		if int(slots[i].slot) == slot:
			slots.remove_at(i)
			break
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:469")
	slots.append({"slot": slot, "person": id, "joined": tick, "focus_province": 0, "last_client_seq": 0, "flags": 3})
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:470")
	slots.sort_custom(func(a, b): return int(a.slot) < int(b.slot))
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:471")
	_touch("slots", slot)
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:472")
	emit_event(&"PlayerJoined", [[id, E.R_AGENT]], int(persons[id].location), E.FX_ONE, &"", [0, 0], [slot, 0], 0, E.O_PLAYER_COMMAND)
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:473")
	player_joined.emit(slot)
	zzt = LoadTrace.zz(zzt, "person_store.gd player_join:474")
	return id


func player_leave(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in slots:
		if int(r.slot) == slot:
			r.flags = int(r.flags) & ~2
			_touch("slots", slot)
			emit_event(&"PlayerLeft", [[int(r.person), E.R_AGENT]], 0, E.FX_ONE, &"", [0, 0], [slot, 0], 0, E.O_PLAYER_COMMAND)
			player_left.emit(slot)


## Chronicle.players(): one Dictionary per PlayerSlot {slot, person, joined, focus_province, flags}.
func players() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd players:489")
	for r: Dictionary in slots:
		if int(r.flags) & 2:
			out.append(r.duplicate())
	zzt = LoadTrace.zz(zzt, "person_store.gd players:492")
	return out


func is_player(id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return persons.has(id) and (int(persons[id].flags) & E.P_PLAYER) != 0


func slot_of(person_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in slots:
		if int(r.person) == person_id:
			return int(r.slot)
	zzt = LoadTrace.zz(zzt, "person_store.gd slot_of:503")
	return -1


# ---------------------------------------------------------------- read-only views (§17.2 shapes)

## Person view: §6.2 fields, traits as PackedInt32Array, tags as tokens, plus display name/first and stub extras.
func person(id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not persons.has(id):
		return {}
	zzt = LoadTrace.zz(zzt, "person_store.gd person:512")
	var p: Dictionary = persons[id].duplicate(true)
	zzt = LoadTrace.zz(zzt, "person_store.gd person:513")
	p.traits = PackedInt32Array(p.traits)
	zzt = LoadTrace.zz(zzt, "person_store.gd person:514")
	p.role = token(int(p.role))
	zzt = LoadTrace.zz(zzt, "person_store.gd person:515")
	p.faith = token(int(p.faith))
	zzt = LoadTrace.zz(zzt, "person_store.gd person:516")
	p.quirks = quirk_tokens(id)
	zzt = LoadTrace.zz(zzt, "person_store.gd person:517")
	p.quirk_effects = quirk_effects(id)
	zzt = LoadTrace.zz(zzt, "person_store.gd person:518")
	p.display_name = names[id].name
	zzt = LoadTrace.zz(zzt, "person_store.gd person:519")
	p.first = names[id].first
	zzt = LoadTrace.zz(zzt, "person_store.gd person:520")
	for k in extra.get(id, {}):
		p[k] = extra[id][k]
	zzt = LoadTrace.zz(zzt, "person_store.gd person:522")
	return p


func display_name(id: int) -> String:
	var zzt := Time.get_ticks_usec()
	return names[id].name if names.has(id) else "someone"


func first_name(id: int) -> String:
	var zzt := Time.get_ticks_usec()
	return names[id].first if names.has(id) else "someone"


## info_of(person, limit): rows sorted by salience·confidence desc, then newest, then event id.
func info_of(id: int, limit: int = -1) -> Array:
	var zzt := Time.get_ticks_usec()
	var rows: Array = (info.get(id, []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "person_store.gd info_of:536")
	rows.sort_custom(func(a, b):
		var va := int(a.salience) * int(a.confidence)
		var vb := int(b.salience) * int(b.confidence)
		if va != vb:
			return va > vb
		if int(a.learned) != int(b.learned):
			return int(a.learned) > int(b.learned)
		return int(a.event) < int(b.event))
	zzt = LoadTrace.zz(zzt, "person_store.gd info_of:544")
	return rows if limit < 0 else rows.slice(0, limit)


func info_row(holder: int, event_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in info.get(holder, []):
		if int(r.event) == event_id:
			return r
	zzt = LoadTrace.zz(zzt, "person_store.gd info_row:551")
	return {}


func relationships(id: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd relationships:556")
	var m: Dictionary = rels.get(id, {})
	zzt = LoadTrace.zz(zzt, "person_store.gd relationships:557")
	var keys := m.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd relationships:558")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd relationships:559")
	for to: int in keys:
		var r: Dictionary = m[to].duplicate()
		r.to = to
		out.append(r)
	zzt = LoadTrace.zz(zzt, "person_store.gd relationships:563")
	return out


func rel(from: int, to: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return rels.get(from, {}).get(to, {})


## Permille −1000..1000 (0 if no edge).
func opinion(from: int, to: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(rel(from, to).get("opinion", 0))


func bonds(from: int, to: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(rel(from, to).get("bonds", 0))


func same_household(a: int, b: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return persons.has(a) and persons.has(b) and int(persons[a].household) != 0 and int(persons[a].household) == int(persons[b].household)


func event(id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return events.get(id, {})


func situation(id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return situations.get(id, {})


func open_situations() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situations:593")
	var keys := situations.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situations:594")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situations:595")
	for k: int in keys:
		if int(situations[k].state) == E.S_OPEN:
			out.append(situations[k])
	zzt = LoadTrace.zz(zzt, "person_store.gd open_situations:598")
	return out


## Persons whose coarse location is `place`, ascending id.
func people_at(place: int) -> PackedInt64Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedInt64Array()
	zzt = LoadTrace.zz(zzt, "person_store.gd people_at:604")
	var keys := persons.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd people_at:605")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd people_at:606")
	for id: int in keys:
		if int(persons[id].location) == place and (int(persons[id].flags) & E.P_ALIVE):
			out.append(id)
	zzt = LoadTrace.zz(zzt, "person_store.gd people_at:609")
	return out


## The Bubble reads this (§17.4): what the person is doing now {activity, action, place, table, seat, since, until}.
func schedule_of(id: int, _at_tick: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Dictionary = schedule.get(id, {}).duplicate()
	zzt = LoadTrace.zz(zzt, "person_store.gd schedule_of:615")
	if s.is_empty():
		return s
	zzt = LoadTrace.zz(zzt, "person_store.gd schedule_of:617")
	s.seat = extra.get(id, {}).get("seat", &"")
	zzt = LoadTrace.zz(zzt, "person_store.gd schedule_of:618")
	s.until = (tick / 60 + 1) * 60
	zzt = LoadTrace.zz(zzt, "person_store.gd schedule_of:619")
	return s


func goals_of(id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return goals.get(id, {})


func events_since(event_id: int, filter: Dictionary = {}, limit: int = 64) -> PackedInt64Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedInt64Array()
	zzt = LoadTrace.zz(zzt, "person_store.gd events_since:628")
	var keys := events.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd events_since:629")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd events_since:630")
	for k: int in keys:
		if k <= event_id:
			continue
		var ev: Dictionary = events[k]
		if filter.has("kind") and int(ev.kind) != E.event_kind(StringName(filter.kind)):
			continue
		if filter.has("place") and int(ev.place) != int(filter.place):
			continue
		out.append(k)
		if out.size() >= limit:
			break
	zzt = LoadTrace.zz(zzt, "person_store.gd events_since:641")
	return out


## Cause chain (§9.2): [event, causes[0] of it, ...] up to depth.
func why(event_id: int, depth: int = 6) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd why:647")
	var cur := event_id
	zzt = LoadTrace.zz(zzt, "person_store.gd why:648")
	while cur != 0 and events.has(cur) and out.size() < depth:
		out.append(events[cur])
		cur = int(events[cur].causes[0])
	zzt = LoadTrace.zz(zzt, "person_store.gd why:651")
	return out


## Worldline (§9.2): any ancestor within 12 hops PLAYER_INVOLVED with `player` as an actor (0 = any player).
func worldline(event_id: int, player: int = 0) -> int:
	var zzt := Time.get_ticks_usec()
	var cur := event_id
	zzt = LoadTrace.zz(zzt, "person_store.gd worldline:657")
	for i in 12:
		if cur == 0 or not events.has(cur):
			return 0
		var ev: Dictionary = events[cur]
		if int(ev.flags) & E.E_PLAYER_INVOLVED:
			if player == 0:
				return cur
			for a: Array in ev.actors:
				if int(a[0]) == player:
					return cur
		cur = int(ev.causes[0])
	zzt = LoadTrace.zz(zzt, "person_store.gd worldline:668")
	return 0


# ---------------------------------------------------------------- writes: commands and deeds only (§17.3)

## A PlayerCommand from the slot that owns actor_id (validated at apply). Returns the journal seq.
func submit(actor_id: int, op: StringName, args: Dictionary, client_seq: int) -> int:
	var zzt := Time.get_ticks_usec()
	_journal_seq += 1
	zzt = LoadTrace.zz(zzt, "person_store.gd submit:676")
	var e := {"kind": "cmd", "seq": _journal_seq, "arrival": _arrival, "slot": slot_of(actor_id), "actor_id": actor_id,
		"op": op, "args": args.duplicate(true), "client_seq": client_seq}
	zzt = LoadTrace.zz(zzt, "person_store.gd submit:678")
	_journal_append(e)
	zzt = LoadTrace.zz(zzt, "person_store.gd submit:679")
	_inbox.append(e)
	zzt = LoadTrace.zz(zzt, "person_store.gd submit:680")
	_arrival += 1
	zzt = LoadTrace.zz(zzt, "person_store.gd submit:681")
	return _journal_seq


## A Deed from a Bubble's DeedResolver (§10.1): {kind (token or int), subkind, agent, targets[≤3], place, magnitude
## (float, converted here), payload[2], witnesses[≤8], trace, attribution, slot, bubble_seq}. Returns the journal seq.
func submit_deed(deed: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	_journal_seq += 1
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:688")
	var d := deed.duplicate(true)
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:689")
	if typeof(d.get("kind")) != TYPE_INT:
		d.kind = E.deed_kind(StringName(d.get("kind", "None")))
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:691")
	d.magnitude_fx = floori(float(d.get("magnitude", 1.0)) * 65536.0 + 0.5)   # the float->fx boundary (§3.3)
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:692")
	d.erase("magnitude")
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:693")
	var w: Array = d.get("witnesses", [])
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:694")
	d.witnesses = w.slice(0, 8)
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:695")
	var e := {"kind": "deed", "seq": _journal_seq, "arrival": _arrival, "deed": d}
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:696")
	_journal_append(e)
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:697")
	_inbox.append(e)
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:698")
	_arrival += 1
	zzt = LoadTrace.zz(zzt, "person_store.gd submit_deed:699")
	return _journal_seq


func _journal_append(e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	journal.append(e)
	zzt = LoadTrace.zz(zzt, "person_store.gd _journal_append:704")
	if journal.size() >= JOURNAL_KEEP * 2:
		journal = journal.slice(journal.size() - JOURNAL_KEEP)


## Forgets the events nobody remembers (EVENT_FORGET_TICKS); run by the nightly pass. Returns how many went.
func forget_events() -> int:
	var zzt := Time.get_ticks_usec()
	var keep := {}
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:711")
	for h: Variant in info:
		for r: Dictionary in info[h]:
			keep[int(r.event)] = true
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:714")
	for g: Variant in goals:
		keep[int((goals[g] as Dictionary).get("cause", 0))] = true
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:716")
	for sid: Variant in situations:
		var st: Dictionary = situations[sid]
		keep[int(st.get("event", 0))] = true
		for c: Variant in st.get("causes", []):
			keep[int(c)] = true
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:721")
	for id: Variant in keep.keys():
		var cur := int(id)
		for i in 12:
			if not events.has(cur):
				break
			cur = int(events[cur].causes[0])
			if cur == 0 or keep.has(cur):
				break
			keep[cur] = true
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:730")
	var drop := {}
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:731")
	var ids: Array = events.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:732")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:733")
	for id: int in ids:
		if not keep.has(id) and tick - int(events[id].tick) > EVENT_FORGET_TICKS:
			drop[id] = true
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:736")
	if drop.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:738")
	for id: int in drop:
		events.erase(id)
		# A forgotten row leaves no delta behind (a client's copy goes with its next keyframe), so the dirty set
		# stays bounded by the rows that live.
		if _dirty.has("events"):
			(_dirty["events"] as Dictionary).erase(id)
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:744")
	var hk: Array = handled.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:745")
	hk.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:746")
	for k: Variant in hk:
		var parts := String(k).split(":")
		if parts.size() == 2 and drop.has(int(parts[1])):
			handled.erase(k)
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:750")
	for k: Variant in silenced.keys():
		if drop.has(int(String(k).get_slice(":", 1))):
			silenced.erase(k)
	zzt = LoadTrace.zz(zzt, "person_store.gd forget_events:753")
	return drop.size()


## `holder` keeps what they know of `event_id` to themselves: `until` 0 for good (they took coin), else until that tick
## (they are afraid). The memory stays; only the telling stops (PeopleSim.keeps_quiet). Coin outlasts fear.
func silence(holder: int, event_id: int, until: int) -> void:
	var zzt := Time.get_ticks_usec()
	if holder == 0 or info_row(holder, event_id).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "person_store.gd silence:761")
	var k := "%d:%d" % [holder, event_id]
	zzt = LoadTrace.zz(zzt, "person_store.gd silence:762")
	if int(silenced.get(k, -1)) == 0:
		return
	zzt = LoadTrace.zz(zzt, "person_store.gd silence:764")
	silenced[k] = 0 if until <= 0 else maxi(until, int(silenced.get(k, 0)))


## RequestCompression (§20.6): granted when every active slot has a request; the smallest factor wins.
func request_compression(slot: int, factor: float) -> bool:
	var zzt := Time.get_ticks_usec()
	_compression[slot] = factor
	zzt = LoadTrace.zz(zzt, "person_store.gd request_compression:770")
	var f := INF
	zzt = LoadTrace.zz(zzt, "person_store.gd request_compression:771")
	for r in players():
		if not _compression.has(int(r.slot)):
			return false
		f = minf(f, float(_compression[int(r.slot)]))
	zzt = LoadTrace.zz(zzt, "person_store.gd request_compression:775")
	granted_compression = f
	zzt = LoadTrace.zz(zzt, "person_store.gd request_compression:776")
	_compression.clear()
	zzt = LoadTrace.zz(zzt, "person_store.gd request_compression:777")
	return true


## A player learns a fact in conversation (DIALOGUE §12 request 1: the journaled `LearnFact` command).
func learn_fact(holder: int, event_id: int, source: int, confidence: int, distortion: int) -> int:
	var zzt := Time.get_ticks_usec()
	return submit(holder, &"learn_fact", {"event": event_id, "source": source, "confidence": confidence, "distortion": distortion}, 0)


# ---------------------------------------------------------------- time

func advance_ticks(n: int) -> void:
	var zzt := Time.get_ticks_usec()
	var end := tick + n
	zzt = LoadTrace.zz(zzt, "person_store.gd advance_ticks:789")
	while tick < end:
		_apply_inbox()
		var next_hour := (tick / 60 + 1) * 60
		tick = mini(next_hour, end)
		if tick % 60 == 0:
			Sim.hourly(self)
		if minute_of_day(tick) == 180:
			Sim.nightly(self)
		ticked.emit(tick)
		_flush_events()
	zzt = LoadTrace.zz(zzt, "person_store.gd advance_ticks:799")
	_apply_inbox()
	zzt = LoadTrace.zz(zzt, "person_store.gd advance_ticks:800")
	_flush_events()


func advance_to(t: int) -> void:
	var zzt := Time.get_ticks_usec()
	if t > tick:
		advance_ticks(t - tick)


## Sets the clock directly (seeding only; no passes run).
func set_tick(t: int) -> void:
	var zzt := Time.get_ticks_usec()
	tick = t


func _flush_events() -> void:
	var zzt := Time.get_ticks_usec()
	if _pending_events.size() > 0:
		var ids := _pending_events
		_pending_events = PackedInt64Array()
		events_emitted.emit(ids)


func _apply_inbox() -> void:
	var zzt := Time.get_ticks_usec()
	if _inbox.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "person_store.gd _apply_inbox:823")
	var q := _inbox
	zzt = LoadTrace.zz(zzt, "person_store.gd _apply_inbox:824")
	_inbox = []
	zzt = LoadTrace.zz(zzt, "person_store.gd _apply_inbox:825")
	q.sort_custom(func(a, b):
		if int(a.arrival) != int(b.arrival):
			return int(a.arrival) < int(b.arrival)
		return int(a.seq) < int(b.seq))
	zzt = LoadTrace.zz(zzt, "person_store.gd _apply_inbox:829")
	for e: Dictionary in q:
		if e.kind == "deed":
			Sim.apply_deed(self, e.deed)
		else:
			Sim.apply_command(self, e)


# ---------------------------------------------------------------- serialisation, deltas, hash (§15, §20.5)

func _row_array(row: Dictionary, fields: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "person_store.gd _row_array:840")
	for f in fields:
		out.append(row.get(f))
	zzt = LoadTrace.zz(zzt, "person_store.gd _row_array:842")
	return out


func _row_dict(arr: Array, fields: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "person_store.gd _row_dict:847")
	for i in fields.size():
		out[fields[i]] = arr[i]
	zzt = LoadTrace.zz(zzt, "person_store.gd _row_dict:849")
	return out


func _table_rows(table: String, id: int) -> Variant:
	var zzt := Time.get_ticks_usec()
	match table:
		"persons":
			return _row_array(persons[id], PERSON_FIELDS) if persons.has(id) else null
		"info":
			if not info.has(id):
				return null
			var a: Array = []
			for r in info[id]:
				a.append(_row_array(r, INFO_FIELDS))
			return a
		"rels":
			if not rels.has(id):
				return null
			var a2: Array = []
			var keys: Array = rels[id].keys()
			keys.sort()
			for to: int in keys:
				var r: Dictionary = rels[id][to]
				a2.append([to, r.opinion, r.familiarity, r.bonds])
			return a2
		"events":
			return _row_array(events[id], EVENT_FIELDS) if events.has(id) else null
		"situations":
			return _row_array(situations[id], SITUATION_FIELDS) if situations.has(id) else null
		"slots":
			for r: Dictionary in slots:
				if int(r.slot) == id:
					return _row_array(r, SLOT_FIELDS)
			return null
		"places":
			return places.get(id)
		"schedule":
			return schedule.get(id)
		"goals":
			return goals.get(id)
	zzt = LoadTrace.zz(zzt, "person_store.gd _table_rows:888")
	return null


func _set_table_row(table: String, id: int, v: Variant) -> void:
	var zzt := Time.get_ticks_usec()
	match table:
		"persons":
			if v == null:
				persons.erase(id)
			else:
				persons[id] = _row_dict(v, PERSON_FIELDS)
		"info":
			if v == null:
				info.erase(id)
			else:
				var rows: Array = []
				for a in v:
					rows.append(_row_dict(a, INFO_FIELDS))
				info[id] = rows
		"rels":
			if v == null:
				rels.erase(id)
			else:
				var m := {}
				for a in v:
					m[int(a[0])] = {"opinion": a[1], "familiarity": a[2], "bonds": a[3]}
				rels[id] = m
		"events":
			if v == null:
				events.erase(id)
			else:
				events[id] = _row_dict(v, EVENT_FIELDS)
		"situations":
			if v == null:
				situations.erase(id)
			else:
				situations[id] = _row_dict(v, SITUATION_FIELDS)
		"slots":
			for i in slots.size():
				if int(slots[i].slot) == id:
					slots.remove_at(i)
					break
			if v != null:
				slots.append(_row_dict(v, SLOT_FIELDS))
				slots.sort_custom(func(a, b): return int(a.slot) < int(b.slot))
		"places":
			if v == null:
				places.erase(id)
			else:
				places[id] = v
		"schedule":
			if v == null:
				schedule.erase(id)
			else:
				schedule[id] = v
		"goals":
			if v == null:
				goals.erase(id)
			else:
				goals[id] = v


const TABLES := ["persons", "info", "rels", "events", "situations", "slots", "places", "schedule", "goals"]


func _all_ids(table: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var keys: Array
	zzt = LoadTrace.zz(zzt, "person_store.gd _all_ids:954")
	match table:
		"persons": keys = persons.keys()
		"info": keys = info.keys()
		"rels": keys = rels.keys()
		"events": keys = events.keys()
		"situations": keys = situations.keys()
		"slots":
			keys = []
			for r in slots:
				keys.append(int(r.slot))
		"places": keys = places.keys()
		"schedule": keys = schedule.keys()
		"goals": keys = goals.keys()
	zzt = LoadTrace.zz(zzt, "person_store.gd _all_ids:967")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "person_store.gd _all_ids:968")
	return keys


## Full keyframe (the save keyframe and the network join snapshot use the same encoder).
func snapshot() -> PackedByteArray:
	var zzt := Time.get_ticks_usec()
	var t := {}
	zzt = LoadTrace.zz(zzt, "person_store.gd snapshot:974")
	for table in TABLES:
		var rows: Array = []
		for id in _all_ids(table):
			rows.append([id, _table_rows(table, id)])
		t[table] = rows
	zzt = LoadTrace.zz(zzt, "person_store.gd snapshot:979")
	return var_to_bytes({"v": 1, "tick": tick, "seed": seed, "serial": _serial.duplicate(), "tags": Array(tags),
		"names": names.duplicate(true), "extra": extra.duplicate(true), "handled": handled.duplicate(), "silenced": silenced.duplicate(), "tables": t,
		"meta": {"venue": venue, "settlement_id": settlement_id, "settlement_info": settlement_info.duplicate(true),
			"town": [town_pressure, town_mood, town_reasons.duplicate(), town_story.duplicate(true), town_names.duplicate(true)],
			"lives": lives.duplicate(true)}})


func load_snapshot(b: PackedByteArray) -> void:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = bytes_to_var(b)
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:988")
	tick = int(d.tick)
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:989")
	seed = int(d.seed)
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:990")
	_serial = d.serial.duplicate()
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:991")
	tags.clear()
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:992")
	_tag_index.clear()
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:993")
	for tk in d.tags:
		tags.append(StringName(tk))
		_tag_index[StringName(tk)] = tags.size() - 1
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:996")
	names = d.names.duplicate(true)
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:997")
	for id: int in names:       # an older save may hold a name with the rules' mark in it
		for part: String in ["name", "first"]:
			names[id][part] = HamletPeople.plain_name(str(names[id][part]))
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1000")
	extra = d.extra.duplicate(true)
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1001")
	handled = d.handled.duplicate()
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1002")
	silenced = (d.get("silenced", {}) as Dictionary).duplicate()   # older snapshots: nobody was silenced
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1003")
	var meta: Dictionary = d.get("meta", {})
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1004")
	venue = int(meta.get("venue", 0))
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1005")
	settlement_id = int(meta.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1006")
	settlement_info = meta.get("settlement_info", {}).duplicate(true)
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1007")
	var town: Array = meta.get("town", [0, 0, []])
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1008")
	town_pressure = int(town[0])
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1009")
	town_mood = int(town[1])
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1010")
	town_reasons = (town[2] as Array).duplicate()
	# appended later (TownStory, cloud P): older snapshots carry three entries and open on a town with no story yet
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1012")
	town_story = (town[3] as Dictionary).duplicate(true) if town.size() > 3 and town[3] is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1013")
	town_names = (town[4] as Dictionary).duplicate(true) if town.size() > 4 and town[4] is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1014")
	lives = (meta.get("lives", {}) as Dictionary).duplicate(true)      # TownLives; older snapshots have none
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1015")
	persons.clear(); info.clear(); rels.clear(); events.clear(); situations.clear(); slots.clear(); places.clear()
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1016")
	schedule.clear(); goals.clear()
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1017")
	for table: String in d.tables:
		for pair: Array in d.tables[table]:
			_set_table_row(table, int(pair[0]), pair[1])
	zzt = LoadTrace.zz(zzt, "person_store.gd load_snapshot:1020")
	_dirty.clear()


## Versioned delta of every row touched since the last call (keyed by id; whole-row masks in v1).
func encode_delta() -> PackedByteArray:
	var zzt := Time.get_ticks_usec()
	var t := {}
	zzt = LoadTrace.zz(zzt, "person_store.gd encode_delta:1026")
	for table: String in _dirty:
		var ids: Array = _dirty[table].keys()
		ids.sort()
		var rows: Array = []
		for id: int in ids:
			rows.append([id, _table_rows(table, id)])
		t[table] = rows
	zzt = LoadTrace.zz(zzt, "person_store.gd encode_delta:1033")
	_dirty.clear()
	zzt = LoadTrace.zz(zzt, "person_store.gd encode_delta:1034")
	return var_to_bytes({"v": 1, "tick": tick, "serial": _serial.duplicate(), "tags": Array(tags),
		"names": names.duplicate(true), "extra": extra.duplicate(true), "handled": handled.duplicate(), "silenced": silenced.duplicate(), "tables": t})


func apply_delta(b: PackedByteArray) -> void:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = bytes_to_var(b)
	zzt = LoadTrace.zz(zzt, "person_store.gd apply_delta:1040")
	tick = int(d.tick)
	zzt = LoadTrace.zz(zzt, "person_store.gd apply_delta:1041")
	_serial = d.serial.duplicate()
	zzt = LoadTrace.zz(zzt, "person_store.gd apply_delta:1042")
	for i in range(tags.size(), (d.tags as Array).size()):
		tags.append(StringName(d.tags[i]))
		_tag_index[StringName(d.tags[i])] = i
	zzt = LoadTrace.zz(zzt, "person_store.gd apply_delta:1045")
	names = d.names.duplicate(true)
	zzt = LoadTrace.zz(zzt, "person_store.gd apply_delta:1046")
	extra = d.extra.duplicate(true)
	zzt = LoadTrace.zz(zzt, "person_store.gd apply_delta:1047")
	handled = d.handled.duplicate()
	zzt = LoadTrace.zz(zzt, "person_store.gd apply_delta:1048")
	silenced = (d.get("silenced", {}) as Dictionary).duplicate()   # older snapshots: nobody was silenced
	zzt = LoadTrace.zz(zzt, "person_store.gd apply_delta:1049")
	for table: String in d.tables:
		for pair: Array in d.tables[table]:
			_set_table_row(table, int(pair[0]), pair[1])


## Deterministic hash of the contract tables (+ region state), ascending ids (§16 shape; FNV over var_to_bytes).
func state_hash() -> int:
	var zzt := Time.get_ticks_usec()
	var h := -3750763034362895579
	zzt = LoadTrace.zz(zzt, "person_store.gd state_hash:1057")
	for table in ["persons", "info", "rels", "events", "situations", "slots", "schedule", "goals"]:
		for id in _all_ids(table):
			var b := var_to_bytes([table, id, _table_rows(table, id)])
			for x in b:
				h = (h ^ x) * 1099511628211
	zzt = LoadTrace.zz(zzt, "person_store.gd state_hash:1062")
	return h
