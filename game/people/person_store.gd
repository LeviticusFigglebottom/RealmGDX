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
	seed = p_seed
	knobs = D.knob_defaults()
	for k in knob_overrides:
		knobs[k] = knob_overrides[k]
	var q: Variant = D.local("quirks.json")
	quirk_reg = (q as Dictionary).get("quirks", []) if q is Dictionary else []
	var a: Variant = D.local("activities.json")
	activities = (a as Dictionary).get("activities", []) if a is Dictionary else []
	if a is Dictionary:
		_hour_noise = int((a as Dictionary).get("hour_noise", 60))


# ---------------------------------------------------------------- ids, tags, time

func new_id(type: int) -> int:
	var n := int(_serial.get(type, 0)) + 1
	_serial[type] = n
	return (type << 56) | n


static func type_of(id: int) -> int:
	return (id >> 56) & 0x7F


func tag(token: StringName) -> int:
	if _tag_index.has(token):
		return _tag_index[token]
	tags.append(token)
	_tag_index[token] = tags.size() - 1
	return tags.size() - 1


func token(t: int) -> StringName:
	return tags[t] if t >= 0 and t < tags.size() else &""


static func day_of(t: int) -> int:
	return floori(t / 1440.0)


static func minute_of_day(t: int) -> int:
	return posmod(t, 1440)


static func hour_of(t: int) -> int:
	return posmod(t, 1440) / 60


func knob(key: String, fallback: Variant = null) -> Variant:
	var v: Variant = knobs.get(key, fallback)
	return fallback if typeof(v) == TYPE_NIL else v


func get_tick() -> int:
	return tick


func get_calendar() -> Dictionary:
	var d := day_of(tick)
	return {"tick": tick, "day": d, "year": d / 360, "month": (d % 360) / 30, "day_of_month": d % 30,
		"dow": d % 6, "hour": hour_of(tick), "minute": minute_of_day(tick) % 60}


func _touch(table: String, id: int) -> void:
	rev += 1
	if not _dirty.has(table):
		_dirty[table] = {}
	_dirty[table][id] = true


func activities_noise() -> int:
	return _hour_noise


func place_by_key(key: StringName) -> int:
	var keys := places.keys()
	keys.sort()
	for k: int in keys:
		if StringName(places[k].get("key", "")) == key:
			return k
	return 0


## Whether `id` lives in another town than this store's own (ValleyLawTowns: whoever of a town of the country saw a crime,
## was robbed, keeps its watch or sits in its court). They keep to their own town: no evening here, no gossip with ours.
func is_visitor(id: int) -> bool:
	return persons.has(id) and int((persons[id] as Dictionary).get("residence", settlement_id)) != settlement_id


## Lets a person go for good, with all that is held of them (a visitor who knows nothing any more).
func remove_person(id: int) -> void:
	for t: Dictionary in [persons, names, extra, info, rels, schedule, goals]:
		t.erase(id)
	for k: Variant in rels:
		(rels[k] as Dictionary).erase(id)
	for book: Dictionary in [handled, silenced]:
		for hk: Variant in book.keys():
			if int(String(hk).get_slice(":", 0)) == id:
				book.erase(hk)
	for tb: String in ["persons", "info", "rels", "schedule", "goals"]:
		if _dirty.has(tb):
			(_dirty[tb] as Dictionary).erase(id)


func person_by_key(key: StringName) -> int:
	var keys := extra.keys()
	keys.sort()
	for k: int in keys:
		if StringName(extra[k].get("key", "")) == key:
			return k
	return 0


# ---------------------------------------------------------------- creation (seeding / genesis stand-in)

## Creates a Person row. `spec`: name, first, sex ("f"/"m"/"x"), role (token), traits[8], quirks (tokens), attributes[5],
## wealth (coin), faith (token), residence/location (place ids), flags, tier_state; extra: job, home, table, seat, look, age_band.
func add_person(spec: Dictionary) -> int:
	var id := new_id(E.T_PERSON)
	var q: Array = [0, 0, 0]
	var qi := 0
	for tok in spec.get("quirks", []):
		var idx := quirk_index(StringName(tok))
		if idx > 0 and qi < 3:
			q[qi] = idx
			qi += 1
	var tr: Array = []
	for i in 8:
		tr.append(clampi(int((spec.get("traits", [0, 0, 0, 0, 0, 0, 0, 0]) as Array)[i]), -100, 100))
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
	persons[id] = row
	names[id] = {"name": str(spec.get("name", "someone")), "first": str(spec.get("first", spec.get("name", "someone")))}
	extra[id] = {"job": StringName(spec.get("job", "")), "home": int(spec.get("home", 0)), "table": StringName(spec.get("table", "")),
		"seat": StringName(spec.get("seat", "")), "look": StringName(spec.get("look", "")), "age_band": StringName(spec.get("age_band", "adult")),
		"key": StringName(spec.get("key", ""))}
	info[id] = []
	rels[id] = {}
	_touch("persons", id)
	return id


func add_place(type: int, role: StringName, pname: String, settlement: int = 0, key: StringName = &"") -> int:
	var id := new_id(type)
	places[id] = {"id": id, "type": type, "role": role, "name": pname, "settlement": settlement, "key": key}
	_touch("places", id)
	return id


func quirk_index(tok: StringName) -> int:
	for i in quirk_reg.size():
		if StringName(quirk_reg[i].get("token", "")) == tok:
			return i
	return 0


## Effect tags of a person's quirks, e.g. ["habit(hum)", "vice(drink)"].
func quirk_effects(id: int) -> Array:
	var out: Array = []
	var p: Dictionary = persons.get(id, {})
	for qid in p.get("quirks", []):
		if int(qid) > 0 and int(qid) < quirk_reg.size():
			for e in quirk_reg[int(qid)].get("effects", []):
				out.append(String(e))
	return out


func quirk_tokens(id: int) -> Array:
	var out: Array = []
	for qid in (persons.get(id, {}) as Dictionary).get("quirks", []):
		if int(qid) > 0 and int(qid) < quirk_reg.size():
			out.append(StringName(quirk_reg[int(qid)].token))
	return out


func set_rel(from: int, to: int, opinion_pm: int, familiarity: int, bonds: int) -> void:
	if not rels.has(from):
		rels[from] = {}
	rels[from][to] = {"opinion": clampi(opinion_pm, -1000, 1000), "familiarity": clampi(familiarity, 0, 255), "bonds": bonds}
	_evict_rels(from)
	_touch("rels", from)


## Adds to an edge (creating it). Familiarity saturates at 255.
func nudge_rel(from: int, to: int, d_opinion: int, d_fam: int = 0, add_bonds: int = 0) -> void:
	if from == to or from == 0 or to == 0:
		return
	var r: Dictionary = rels.get(from, {}).get(to, {"opinion": 0, "familiarity": 0, "bonds": 0})
	set_rel(from, to, int(r.opinion) + d_opinion, int(r.familiarity) + d_fam, int(r.bonds) | add_bonds)


func _evict_rels(from: int) -> void:
	var m: Dictionary = rels[from]
	if m.size() <= REL_CAP:
		return
	var worst := 0
	var wv := 1 << 40
	var keys := m.keys()
	keys.sort()
	for to: int in keys:
		var r: Dictionary = m[to]
		if int(r.bonds) & (E.B_KIN | E.B_SPOUSE | E.B_OATH | E.B_LIFE_DEBT):
			continue
		var v := absi(int(r.opinion)) * int(r.familiarity)
		if v < wv:
			wv = v
			worst = to
	if worst != 0:
		m.erase(worst)


## Emits an Event row (APPLY-phase only). `actors` = [[id, role], ...] (≤4). Returns the EventId.
func emit_event(kind: StringName, actors: Array = [], place: int = 0, magnitude_fx: int = E.FX_ONE, subkind: StringName = &"",
		causes: Array = [0, 0], payload: Array = [0, 0], flags: int = 0, origin: int = E.O_CHRONICLE, deed_kind: int = 0, at_tick: int = -1) -> int:
	var id := new_id(E.T_EVENT)
	var acts: Array = []
	for a in actors.slice(0, 4):
		acts.append([int(a[0]), int(a[1])])
		if is_player(int(a[0])):
			flags |= E.E_PLAYER_INVOLVED
	var c: Array = [int(causes[0]) if causes.size() > 0 else 0, int(causes[1]) if causes.size() > 1 else 0]
	events[id] = {"id": id, "tick": tick if at_tick < 0 else at_tick, "kind": E.event_kind(kind), "subkind": tag(subkind),
		"place": place, "actors": acts, "causes": c, "magnitude": magnitude_fx, "base_importance": magnitude_fx,
		"payload": [int(payload[0]), int(payload[1]) if payload.size() > 1 else 0], "flags": flags, "origin": origin,
		"deed_kind": deed_kind}
	_pending_events.append(id)
	_touch("events", id)
	return id


## Inserts (or refreshes) an Info row for `holder`. Keeps one row per event per holder (the most confident).
## Applies the holder's judgement to their opinion of the agent on first arrival. Returns true if new.
func add_info(holder: int, event_id: int, hops: int, confidence: int, distortion: int = 0, source: int = 0,
		salience: int = 180, learned: int = -1) -> bool:
	if not persons.has(holder) or not events.has(event_id):
		return false
	var rows: Array = info.get(holder, [])
	var ev: Dictionary = events[event_id]
	for r: Dictionary in rows:
		if int(r.event) == event_id:
			if confidence > int(r.confidence):
				r.confidence = confidence
				r.hops = mini(int(r.hops), hops)
				_touch("info", holder)
			return false
	var subj := _subject_of(ev)
	var val := Judge.judge(self, holder, ev)
	if int(ev.kind) != E.event_kind(&"Deed"):
		val = _event_valence(holder, ev)
	var row := {"event": event_id, "subject": subj, "source": source, "confidence": clampi(confidence, 0, 255),
		"valence": clampi(val, -100, 100), "salience": clampi(salience, 0, 255), "hops": clampi(hops, 0, 255),
		"distortion": clampi(distortion, 0, 255), "learned": tick if learned < 0 else learned}
	rows.append(row)
	info[holder] = rows
	_evict_info(holder)
	_touch("info", holder)
	# Opinion of the agent moves by the canonical judgement (DIALOGUE §6, deed_surfacing judgement doc), while the deed
	# is news (OPINION_NEWS_TICKS).
	var agent := _actor(ev, E.R_AGENT)
	if agent != 0 and agent != holder and int(ev.kind) == E.event_kind(&"Deed") and is_news(ev):
		nudge_rel(holder, agent, Judge.opinion_delta(self, holder, ev, hops), 4 if hops == 0 else 1)
	return true


## Whether `ev` is still news: a deed moves the opinion of whoever hears of it only within OPINION_NEWS_TICKS of the
## deed. Old news moves no one: once memories are full, a fact pushed out of one and told again weeks later was judged
## again on every return, and the soak's helper was loved by all at the 1000 clamp within three weeks of the town's
## memories filling (docs/WORLD_VITALITY.md section P2).
func is_news(ev: Dictionary) -> bool:
	return tick - int(ev.get("tick", tick)) <= OPINION_NEWS_TICKS


func _evict_info(holder: int) -> void:
	var rows: Array = info[holder]
	var p: Dictionary = persons[holder]
	var cap := INFO_CAP_NOTABLE if (int(p.flags) & (E.P_NOTABLE | E.P_PLAYER)) else INFO_CAP_OTHER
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
	var k: StringName = E.EVENT_KINDS[int(ev.kind)]
	var base: int = {&"CaravanLost": -25, &"PriceShock": -15, &"Execution": -10, &"Birth": 30, &"Married": 30,
		&"SituationOpened": -10, &"Judgement": 0, &"Death": -30, &"AmbitionFulfilled": 20, &"AmbitionThwarted": -20}.get(k, 0)
	if _actor(ev, E.R_VICTIM) == holder or (k in [&"AmbitionFulfilled", &"AmbitionThwarted"] and _actor(ev, E.R_AGENT) == holder):
		base *= 3
	if k == &"Execution":
		base += E.pole(persons[holder].traits, &"cruel") / 4
	return base


func _subject_of(ev: Dictionary) -> int:
	var a := _actor(ev, E.R_AGENT)
	return a if a != 0 else _actor(ev, E.R_VICTIM)


static func _actor(ev: Dictionary, role: int) -> int:
	for a: Array in ev.actors:
		if int(a[1]) == role:
			return int(a[0])
	return 0


func open_situation(kind: StringName, wanting: Array, subjects: Array, place: int, urgency_fx: int, due: int,
		stakes_fx: int, causes: Array, subkind: StringName = &"", ladder: int = 0) -> int:
	var id := new_id(E.T_SITUATION)
	var w: Array = [0, 0, 0]
	var s: Array = [0, 0, 0]
	for i in mini(3, wanting.size()):
		w[i] = int(wanting[i])
	for i in mini(3, subjects.size()):
		s[i] = int(subjects[i])
	var c: Array = [int(causes[0]) if causes.size() > 0 else 0, int(causes[1]) if causes.size() > 1 else 0]
	var actors: Array = []
	if w[0] != 0:
		actors.append([w[0], E.R_BENEFICIARY])
	if s[0] != 0:
		actors.append([s[0], E.R_TARGET])
	var ev := emit_event(&"SituationOpened", actors, place, urgency_fx, StringName(kind), c)
	situations[id] = {"id": id, "kind": E.situation_kind(kind), "wanting": w, "subjects": s, "place": place,
		"urgency": urgency_fx, "due": due, "stakes": stakes_fx, "causes": c, "state": E.S_OPEN, "event": ev,
		"subkind": tag(subkind), "strikes": 0, "ladder": ladder}
	_touch("situations", id)
	return id


# ---------------------------------------------------------------- players (no singleton; §20.1)

## Creates (or adopts, if `adopt` is a Person id) the Person for `slot` and the PSLT row; emits PlayerJoined.
func player_join(slot: int, display_name: String, opts: Dictionary = {}) -> int:
	var id := int(opts.get("adopt", 0))
	if id == 0:
		id = add_person({"name": display_name, "first": display_name.split(" ")[0], "sex": opts.get("sex", "x"),
			"role": opts.get("role", "role.laborer"), "traits": [0, 0, 0, 0, 0, 0, 0, 0], "wealth": opts.get("wealth", 40),
			"flags": E.P_ALIVE | E.P_PLAYER | E.P_PERMANENT, "tier_state": TIER_PLAYER, "location": opts.get("location", 0)})
	else:
		persons[id].flags = int(persons[id].flags) | E.P_PLAYER
		persons[id].tier_state = TIER_PLAYER
	extra[id]["background"] = StringName(opts.get("background", "nobody"))
	extra[id]["look_phrase"] = str(opts.get("look_phrase", "a dusty traveller"))
	persons[id].flags = int(persons[id].flags) | E.P_IN_BUBBLE
	for i in slots.size():
		if int(slots[i].slot) == slot:
			slots.remove_at(i)
			break
	slots.append({"slot": slot, "person": id, "joined": tick, "focus_province": 0, "last_client_seq": 0, "flags": 3})
	slots.sort_custom(func(a, b): return int(a.slot) < int(b.slot))
	_touch("slots", slot)
	emit_event(&"PlayerJoined", [[id, E.R_AGENT]], int(persons[id].location), E.FX_ONE, &"", [0, 0], [slot, 0], 0, E.O_PLAYER_COMMAND)
	player_joined.emit(slot)
	return id


func player_leave(slot: int) -> void:
	for r: Dictionary in slots:
		if int(r.slot) == slot:
			r.flags = int(r.flags) & ~2
			_touch("slots", slot)
			emit_event(&"PlayerLeft", [[int(r.person), E.R_AGENT]], 0, E.FX_ONE, &"", [0, 0], [slot, 0], 0, E.O_PLAYER_COMMAND)
			player_left.emit(slot)


## Chronicle.players(): one Dictionary per PlayerSlot {slot, person, joined, focus_province, flags}.
func players() -> Array:
	var out: Array = []
	for r: Dictionary in slots:
		if int(r.flags) & 2:
			out.append(r.duplicate())
	return out


func is_player(id: int) -> bool:
	return persons.has(id) and (int(persons[id].flags) & E.P_PLAYER) != 0


func slot_of(person_id: int) -> int:
	for r: Dictionary in slots:
		if int(r.person) == person_id:
			return int(r.slot)
	return -1


# ---------------------------------------------------------------- read-only views (§17.2 shapes)

## Person view: §6.2 fields, traits as PackedInt32Array, tags as tokens, plus display name/first and stub extras.
func person(id: int) -> Dictionary:
	if not persons.has(id):
		return {}
	var p: Dictionary = persons[id].duplicate(true)
	p.traits = PackedInt32Array(p.traits)
	p.role = token(int(p.role))
	p.faith = token(int(p.faith))
	p.quirks = quirk_tokens(id)
	p.quirk_effects = quirk_effects(id)
	p.display_name = names[id].name
	p.first = names[id].first
	for k in extra.get(id, {}):
		p[k] = extra[id][k]
	return p


func display_name(id: int) -> String:
	return names[id].name if names.has(id) else "someone"


func first_name(id: int) -> String:
	return names[id].first if names.has(id) else "someone"


## info_of(person, limit): rows sorted by salience·confidence desc, then newest, then event id.
func info_of(id: int, limit: int = -1) -> Array:
	var rows: Array = (info.get(id, []) as Array).duplicate(true)
	rows.sort_custom(func(a, b):
		var va := int(a.salience) * int(a.confidence)
		var vb := int(b.salience) * int(b.confidence)
		if va != vb:
			return va > vb
		if int(a.learned) != int(b.learned):
			return int(a.learned) > int(b.learned)
		return int(a.event) < int(b.event))
	return rows if limit < 0 else rows.slice(0, limit)


func info_row(holder: int, event_id: int) -> Dictionary:
	for r: Dictionary in info.get(holder, []):
		if int(r.event) == event_id:
			return r
	return {}


func relationships(id: int) -> Array:
	var out: Array = []
	var m: Dictionary = rels.get(id, {})
	var keys := m.keys()
	keys.sort()
	for to: int in keys:
		var r: Dictionary = m[to].duplicate()
		r.to = to
		out.append(r)
	return out


func rel(from: int, to: int) -> Dictionary:
	return rels.get(from, {}).get(to, {})


## Permille −1000..1000 (0 if no edge).
func opinion(from: int, to: int) -> int:
	return int(rel(from, to).get("opinion", 0))


func bonds(from: int, to: int) -> int:
	return int(rel(from, to).get("bonds", 0))


func same_household(a: int, b: int) -> bool:
	return persons.has(a) and persons.has(b) and int(persons[a].household) != 0 and int(persons[a].household) == int(persons[b].household)


func event(id: int) -> Dictionary:
	return events.get(id, {})


func situation(id: int) -> Dictionary:
	return situations.get(id, {})


func open_situations() -> Array:
	var out: Array = []
	var keys := situations.keys()
	keys.sort()
	for k: int in keys:
		if int(situations[k].state) == E.S_OPEN:
			out.append(situations[k])
	return out


## Persons whose coarse location is `place`, ascending id.
func people_at(place: int) -> PackedInt64Array:
	var out := PackedInt64Array()
	var keys := persons.keys()
	keys.sort()
	for id: int in keys:
		if int(persons[id].location) == place and (int(persons[id].flags) & E.P_ALIVE):
			out.append(id)
	return out


## The Bubble reads this (§17.4): what the person is doing now {activity, action, place, table, seat, since, until}.
func schedule_of(id: int, _at_tick: int = -1) -> Dictionary:
	var s: Dictionary = schedule.get(id, {}).duplicate()
	if s.is_empty():
		return s
	s.seat = extra.get(id, {}).get("seat", &"")
	s.until = (tick / 60 + 1) * 60
	return s


func goals_of(id: int) -> Dictionary:
	return goals.get(id, {})


func events_since(event_id: int, filter: Dictionary = {}, limit: int = 64) -> PackedInt64Array:
	var out := PackedInt64Array()
	var keys := events.keys()
	keys.sort()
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
	return out


## Cause chain (§9.2): [event, causes[0] of it, ...] up to depth.
func why(event_id: int, depth: int = 6) -> Array:
	var out: Array = []
	var cur := event_id
	while cur != 0 and events.has(cur) and out.size() < depth:
		out.append(events[cur])
		cur = int(events[cur].causes[0])
	return out


## Worldline (§9.2): any ancestor within 12 hops PLAYER_INVOLVED with `player` as an actor (0 = any player).
func worldline(event_id: int, player: int = 0) -> int:
	var cur := event_id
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
	return 0


# ---------------------------------------------------------------- writes: commands and deeds only (§17.3)

## A PlayerCommand from the slot that owns actor_id (validated at apply). Returns the journal seq.
func submit(actor_id: int, op: StringName, args: Dictionary, client_seq: int) -> int:
	_journal_seq += 1
	var e := {"kind": "cmd", "seq": _journal_seq, "arrival": _arrival, "slot": slot_of(actor_id), "actor_id": actor_id,
		"op": op, "args": args.duplicate(true), "client_seq": client_seq}
	_journal_append(e)
	_inbox.append(e)
	_arrival += 1
	return _journal_seq


## A Deed from a Bubble's DeedResolver (§10.1): {kind (token or int), subkind, agent, targets[≤3], place, magnitude
## (float, converted here), payload[2], witnesses[≤8], trace, attribution, slot, bubble_seq}. Returns the journal seq.
func submit_deed(deed: Dictionary) -> int:
	_journal_seq += 1
	var d := deed.duplicate(true)
	if typeof(d.get("kind")) != TYPE_INT:
		d.kind = E.deed_kind(StringName(d.get("kind", "None")))
	d.magnitude_fx = floori(float(d.get("magnitude", 1.0)) * 65536.0 + 0.5)   # the float->fx boundary (§3.3)
	d.erase("magnitude")
	var w: Array = d.get("witnesses", [])
	d.witnesses = w.slice(0, 8)
	var e := {"kind": "deed", "seq": _journal_seq, "arrival": _arrival, "deed": d}
	_journal_append(e)
	_inbox.append(e)
	_arrival += 1
	return _journal_seq


func _journal_append(e: Dictionary) -> void:
	journal.append(e)
	if journal.size() >= JOURNAL_KEEP * 2:
		journal = journal.slice(journal.size() - JOURNAL_KEEP)


## Forgets the events nobody remembers (EVENT_FORGET_TICKS); run by the nightly pass. Returns how many went.
func forget_events() -> int:
	var keep := {}
	for h: Variant in info:
		for r: Dictionary in info[h]:
			keep[int(r.event)] = true
	for g: Variant in goals:
		keep[int((goals[g] as Dictionary).get("cause", 0))] = true
	for sid: Variant in situations:
		var st: Dictionary = situations[sid]
		keep[int(st.get("event", 0))] = true
		for c: Variant in st.get("causes", []):
			keep[int(c)] = true
	for id: Variant in keep.keys():
		var cur := int(id)
		for i in 12:
			if not events.has(cur):
				break
			cur = int(events[cur].causes[0])
			if cur == 0 or keep.has(cur):
				break
			keep[cur] = true
	var drop := {}
	var ids: Array = events.keys()
	ids.sort()
	for id: int in ids:
		if not keep.has(id) and tick - int(events[id].tick) > EVENT_FORGET_TICKS:
			drop[id] = true
	if drop.is_empty():
		return 0
	for id: int in drop:
		events.erase(id)
		# A forgotten row leaves no delta behind (a client's copy goes with its next keyframe), so the dirty set
		# stays bounded by the rows that live.
		if _dirty.has("events"):
			(_dirty["events"] as Dictionary).erase(id)
	var hk: Array = handled.keys()
	hk.sort()
	for k: Variant in hk:
		var parts := String(k).split(":")
		if parts.size() == 2 and drop.has(int(parts[1])):
			handled.erase(k)
	for k: Variant in silenced.keys():
		if drop.has(int(String(k).get_slice(":", 1))):
			silenced.erase(k)
	return drop.size()


## `holder` keeps what they know of `event_id` to themselves: `until` 0 for good (they took coin), else until that tick
## (they are afraid). The memory stays; only the telling stops (PeopleSim.keeps_quiet). Coin outlasts fear.
func silence(holder: int, event_id: int, until: int) -> void:
	if holder == 0 or info_row(holder, event_id).is_empty():
		return
	var k := "%d:%d" % [holder, event_id]
	if int(silenced.get(k, -1)) == 0:
		return
	silenced[k] = 0 if until <= 0 else maxi(until, int(silenced.get(k, 0)))


## RequestCompression (§20.6): granted when every active slot has a request; the smallest factor wins.
func request_compression(slot: int, factor: float) -> bool:
	_compression[slot] = factor
	var f := INF
	for r in players():
		if not _compression.has(int(r.slot)):
			return false
		f = minf(f, float(_compression[int(r.slot)]))
	granted_compression = f
	_compression.clear()
	return true


## A player learns a fact in conversation (DIALOGUE §12 request 1: the journaled `LearnFact` command).
func learn_fact(holder: int, event_id: int, source: int, confidence: int, distortion: int) -> int:
	return submit(holder, &"learn_fact", {"event": event_id, "source": source, "confidence": confidence, "distortion": distortion}, 0)


# ---------------------------------------------------------------- time

func advance_ticks(n: int) -> void:
	var end := tick + n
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
	_apply_inbox()
	_flush_events()


func advance_to(t: int) -> void:
	if t > tick:
		advance_ticks(t - tick)


## Sets the clock directly (seeding only; no passes run).
func set_tick(t: int) -> void:
	tick = t


func _flush_events() -> void:
	if _pending_events.size() > 0:
		var ids := _pending_events
		_pending_events = PackedInt64Array()
		events_emitted.emit(ids)


func _apply_inbox() -> void:
	if _inbox.is_empty():
		return
	var q := _inbox
	_inbox = []
	q.sort_custom(func(a, b):
		if int(a.arrival) != int(b.arrival):
			return int(a.arrival) < int(b.arrival)
		return int(a.seq) < int(b.seq))
	for e: Dictionary in q:
		if e.kind == "deed":
			Sim.apply_deed(self, e.deed)
		else:
			Sim.apply_command(self, e)


# ---------------------------------------------------------------- serialisation, deltas, hash (§15, §20.5)

func _row_array(row: Dictionary, fields: Array) -> Array:
	var out: Array = []
	for f in fields:
		out.append(row.get(f))
	return out


func _row_dict(arr: Array, fields: Array) -> Dictionary:
	var out := {}
	for i in fields.size():
		out[fields[i]] = arr[i]
	return out


func _table_rows(table: String, id: int) -> Variant:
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
	return null


func _set_table_row(table: String, id: int, v: Variant) -> void:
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
	var keys: Array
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
	keys.sort()
	return keys


## Full keyframe (the save keyframe and the network join snapshot use the same encoder).
func snapshot() -> PackedByteArray:
	var t := {}
	for table in TABLES:
		var rows: Array = []
		for id in _all_ids(table):
			rows.append([id, _table_rows(table, id)])
		t[table] = rows
	return var_to_bytes({"v": 1, "tick": tick, "seed": seed, "serial": _serial.duplicate(), "tags": Array(tags),
		"names": names.duplicate(true), "extra": extra.duplicate(true), "handled": handled.duplicate(), "silenced": silenced.duplicate(), "tables": t,
		"meta": {"venue": venue, "settlement_id": settlement_id, "settlement_info": settlement_info.duplicate(true),
			"town": [town_pressure, town_mood, town_reasons.duplicate(), town_story.duplicate(true), town_names.duplicate(true)],
			"lives": lives.duplicate(true)}})


func load_snapshot(b: PackedByteArray) -> void:
	var d: Dictionary = bytes_to_var(b)
	tick = int(d.tick)
	seed = int(d.seed)
	_serial = d.serial.duplicate()
	tags.clear()
	_tag_index.clear()
	for tk in d.tags:
		tags.append(StringName(tk))
		_tag_index[StringName(tk)] = tags.size() - 1
	names = d.names.duplicate(true)
	for id: int in names:       # an older save may hold a name with the rules' mark in it
		for part: String in ["name", "first"]:
			names[id][part] = HamletPeople.plain_name(str(names[id][part]))
	extra = d.extra.duplicate(true)
	handled = d.handled.duplicate()
	silenced = (d.get("silenced", {}) as Dictionary).duplicate()   # older snapshots: nobody was silenced
	var meta: Dictionary = d.get("meta", {})
	venue = int(meta.get("venue", 0))
	settlement_id = int(meta.get("settlement_id", 0))
	settlement_info = meta.get("settlement_info", {}).duplicate(true)
	var town: Array = meta.get("town", [0, 0, []])
	town_pressure = int(town[0])
	town_mood = int(town[1])
	town_reasons = (town[2] as Array).duplicate()
	# appended later (TownStory, cloud P): older snapshots carry three entries and open on a town with no story yet
	town_story = (town[3] as Dictionary).duplicate(true) if town.size() > 3 and town[3] is Dictionary else {}
	town_names = (town[4] as Dictionary).duplicate(true) if town.size() > 4 and town[4] is Dictionary else {}
	lives = (meta.get("lives", {}) as Dictionary).duplicate(true)      # TownLives; older snapshots have none
	persons.clear(); info.clear(); rels.clear(); events.clear(); situations.clear(); slots.clear(); places.clear()
	schedule.clear(); goals.clear()
	for table: String in d.tables:
		for pair: Array in d.tables[table]:
			_set_table_row(table, int(pair[0]), pair[1])
	_dirty.clear()


## Versioned delta of every row touched since the last call (keyed by id; whole-row masks in v1).
func encode_delta() -> PackedByteArray:
	var t := {}
	for table: String in _dirty:
		var ids: Array = _dirty[table].keys()
		ids.sort()
		var rows: Array = []
		for id: int in ids:
			rows.append([id, _table_rows(table, id)])
		t[table] = rows
	_dirty.clear()
	return var_to_bytes({"v": 1, "tick": tick, "serial": _serial.duplicate(), "tags": Array(tags),
		"names": names.duplicate(true), "extra": extra.duplicate(true), "handled": handled.duplicate(), "silenced": silenced.duplicate(), "tables": t})


func apply_delta(b: PackedByteArray) -> void:
	var d: Dictionary = bytes_to_var(b)
	tick = int(d.tick)
	_serial = d.serial.duplicate()
	for i in range(tags.size(), (d.tags as Array).size()):
		tags.append(StringName(d.tags[i]))
		_tag_index[StringName(d.tags[i])] = i
	names = d.names.duplicate(true)
	extra = d.extra.duplicate(true)
	handled = d.handled.duplicate()
	silenced = (d.get("silenced", {}) as Dictionary).duplicate()   # older snapshots: nobody was silenced
	for table: String in d.tables:
		for pair: Array in d.tables[table]:
			_set_table_row(table, int(pair[0]), pair[1])


## Deterministic hash of the contract tables (+ region state), ascending ids (§16 shape; FNV over var_to_bytes).
func state_hash() -> int:
	var h := -3750763034362895579
	for table in ["persons", "info", "rels", "events", "situations", "slots", "schedule", "goals"]:
		for id in _all_ids(table):
			var b := var_to_bytes([table, id, _table_rows(table, id)])
			for x in b:
				h = (h ^ x) * 1099511628211
	return h
