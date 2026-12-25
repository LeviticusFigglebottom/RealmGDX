class_name ResidentScheduleTable
extends RefCounted
## Belorgard's resident schedules (AI spec 2.3, 2.4): where each person is and what they are doing at a minute of the
## day. NpcBrain.evaluate_base_routine gives the role's 24-hour routine; `zone_map` in data/ai/belorgard_residents.json
## turns the brain's state and zone into a Belorgard zone and activity; a resident's `overrides` replace that inside
## their window. tools/ai_schedules/schedules.py does the same in Python and writes docs/ai-schedules/golden.json,
## which game/ai/tests/test_resident_schedules.gd checks this file against.

const ValleyNames := preload("res://people/valley_names.gd")

var cast: Dictionary = {}
var world_seed := 1
var jitter_min := 20
## One row per PERSON: a data row with count 2 becomes two people. {key, row_key, name, speaker, role, home, look,
## patrol_loop, shift_min, index}
var people: Array[Dictionary] = []
## Lane M: residents away from the valley (store key -> reason, e.g. "levy"): they take the road out and stay away.
## Held by reference from RealmWatch.absent_keys (AiDirector.setup), which only ever changes it in place.
var absent: Dictionary = {}
## Residents asked to stand elsewhere for some hours (store key -> {zone, activity}): the hustings and its crowd on an election
## day (TownElection sets it, and clears it when the town has other cares). Those away with the levy stay away.
var posted: Dictionary = {}
## Cloud WE: who is sick today (key -> the day they are well again). Held by reference from ValleySickness, like `absent`:
## the town_acts rules of the reason "sick" send them home for the worse part of the day; nobody else ever sees them.
var sick: Dictionary = {}
const SICK := "sick"
const SICK_IN := "sick_in"         # and in foul weather
## B5: people of the active theme who are not here now (their row's `when`, ThemeLife): key -> true, kept by ThemeSites.
var hidden: Dictionary = {}
## The town's TownPressure reason tokens (PersonStore.town_reasons, worst first). `town_acts` in the residents data
## turns them into small changes of where people are (a siege keeps them in, a famine queues them at the granary...).
## Set directly (tests), or read through `town_source` when one is bound (AiDirector: the valley's ValleyDeeds).
var town_reasons: Array = []
## Weak ref to a ValleySession (through its `deeds`) or a ValleyDeeds, whose `store` (a PersonStore, or null before
## the people are built) carries `town_reasons`; when bound it wins over `town_reasons`.
var town_source: WeakRef = null
## Cloud WE: what the weather asks of the town (town_acts reasons "weather_wet", "weather_hard"; WeWeatherLife sets it
## when the weather turns and only then). People answer one after another within SKY_SPREAD_MIN minutes of the turn.
const SKY_SPREAD_MIN := 6
## A town in these throes acts on them before the weather.
const BEFORE_SKY := ["siege_shut", "siege", "fire"]
var _sky: Array = []
var _sky_was: Array = []
var _sky_at := -1                # the minute of the day it turned, -1 once everybody has answered
var _town_rules: Array = []
var _ruin_lot := ""
var _rows: Dictionary = {}       # row key -> data row
var _brains: Dictionary = {}     # row key -> NpcBrain
var _zone_map: Array = []
var _seated: Array = []
var _taken_first: Dictionary = {}   # first names the name pools have given out (no two generated residents share one)


func _init(p_world_seed: int = 1, with_jitter: bool = true) -> void:
	world_seed = p_world_seed
	cast = AiData.load_doc("belorgard_residents")
	jitter_min = int(AiData.load_doc("valley_clock").get("schedule_jitter_min", 20))
	_zone_map = cast.get("zone_map", []) as Array
	_seated = cast.get("seated_activities", []) as Array
	var ta: Dictionary = cast.get("town_acts", {}) as Dictionary
	_town_rules = ta.get("rules", []) as Array
	_ruin_lot = String(ta.get("ruin_lot", ""))
	for r_v: Variant in (cast.get("residents", []) as Array):
		var r := r_v as Dictionary
		var key := String(r["key"])
		_rows[key] = r
		var spec := {
			"actor_id": AiData.key_id(key),
			"name": String(r.get("name", key)),
			"role": String(r["role"]),
			"shift_parity": int(r.get("shift_parity", 0)),
			"traits": {"pious": int(r.get("pious", 0))},
		}
		if r.has("work_zone"):
			spec["work_zone"] = String(r["work_zone"])
		var brain := NpcBrain.new(spec)
		# The data's role is the one the routine is written for; keep it even where NpcBrain would fold it into another.
		brain.role = String(r["role"])
		if not r.has("work_zone"):
			brain.work_zone = NpcBrain.default_work_zone_for(brain.role)
		brain.home_zone = NpcBrain.default_home_zone_for(brain.role)
		_brains[key] = brain
		var n := maxi(1, int(r.get("count", 1)))
		var pool: Array = r.get("name_pool", []) as Array
		for i in n:
			var pkey := key if n == 1 else "%s_%d" % [key, i]
			var full := String(r.get("name", key))
			var speaker := String(r.get("speaker", full))
			if not pool.is_empty():
				# Generated people: a real name each, the same on every run of this world, never a hand-written
				# person's first name nor one another generated resident already has (ValleyNames, VOICE.md 6).
				var pick := RealmRng.draw_int_range(world_seed, AiData.key_id(key), RealmRng.STREAM_GEN_NAME, i, 0, 0, pool.size() - 1)
				full = ValleyNames.pick(pool, pick, _taken_first)
				speaker = full
			var shift := 0
			if with_jitter and jitter_min > 0:
				shift = RealmRng.draw_int_range(world_seed, AiData.key_id(pkey), RealmRng.STREAM_PPL_SCHEDULE, 0, 0, 0, jitter_min)
			people.append({
				"key": pkey,
				"row_key": key,
				"index": i,
				"name": full,
				"speaker": speaker,
				"role": String(r["role"]),
				"home": String(r.get("home", "")),
				"look": (r.get("look", {}) as Dictionary),
				"patrol_loop": String(r.get("patrol_loop", "")),
				"shift_min": shift,
				"when": r.get("when"),
			})


## The weather turned at `minute` of the day: `reasons` hold from now. `at_once`: as if it had long been so.
func sky_turned(reasons: Array, minute: int, at_once := false) -> void:
	var _qt := ValleyLife.QB()
	sky_turned_q23(reasons, minute, at_once)
	ValleyLife.QE("resident_schedule_table.sky_turned", _qt)


func sky_turned_q23(reasons: Array, minute: int, at_once := false) -> void:
	_sky_was = reasons if at_once else _sky
	_sky = reasons
	_sky_at = -1 if at_once else minute


func sky_hard() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = sky_hard_q23()
	ValleyLife.QE("resident_schedule_table.sky_hard", _qt)
	return _qr


func sky_hard_q23() -> bool:
	return "weather_hard" in _sky


## What the weather asks of this person now: the last weather's until they have taken in the turn.
func _sky_for(person: Dictionary, minute: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _sky_for_q23(person, minute)
	ValleyLife.QE("resident_schedule_table._sky_for", _qt)
	return _qr


func _sky_for_q23(person: Dictionary, minute: int) -> Array:
	if _sky_at < 0:
		return _sky
	var since := posmod(minute - _sky_at, 1440)
	if since > SKY_SPREAD_MIN:
		_sky_at = -1
		return _sky
	return _sky if since >= posmod(AiData.key_id(String(person.get("key", ""))), SKY_SPREAD_MIN) else _sky_was


func row_keys() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = row_keys_q23()
	ValleyLife.QE("resident_schedule_table.row_keys", _qt)
	return _qr


func row_keys_q23() -> Array:
	return _rows.keys()


func is_seated_activity(activity: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_seated_activity_q23(activity)
	ValleyLife.QE("resident_schedule_table.is_seated_activity", _qt)
	return _qr


func is_seated_activity_q23(activity: String) -> bool:
	return activity in _seated


func _map_zone(state: String, brain_zone: String, role: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _map_zone_q23(state, brain_zone, role)
	ValleyLife.QE("resident_schedule_table._map_zone", _qt)
	return _qr


func _map_zone_q23(state: String, brain_zone: String, role: String) -> Array:
	for rule_v: Variant in _zone_map:
		var rule := rule_v as Dictionary
		if rule.has("role") and String(rule["role"]) != role:
			continue
		if rule.has("state") and String(rule["state"]) != state:
			continue
		if rule.has("brain_zone") and String(rule["brain_zone"]) != brain_zone:
			continue
		return [String(rule["zone"]), String(rule["activity"])]
	return ["", ""]


## Zone and activity of a data row at a minute of the day. `shift_min` moves the whole day LATER by that many minutes
## (a resident with shift 12 does at 06:12 what the table says for 06:00), so people do not move in lockstep.
func at(row_key: String, minute: int, market_day: bool = false, shift_min: int = 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = at_q23(row_key, minute, market_day, shift_min)
	ValleyLife.QE("resident_schedule_table.at", _qt)
	return _qr


func at_q23(row_key: String, minute: int, market_day: bool = false, shift_min: int = 0) -> Dictionary:
	var r: Dictionary = _rows.get(row_key, {}) as Dictionary
	if r.is_empty():
		return {}
	var m := posmod(minute - shift_min, 1440)
	var brain: NpcBrain = _brains[row_key]
	brain.shift_min = 0
	var out := brain.evaluate_base_routine(m, market_day)
	var state := NpcBrain.state_name_of(int(out["state"]))
	var mapped := _map_zone(state, String(out["zone"]), String(r["role"]))
	var res := {
		"zone": mapped[0],
		"activity": mapped[1],
		"source": "brain",
		"brain_state": state,
		"brain_zone": String(out["zone"]),
	}
	for ov_v: Variant in (r.get("overrides", []) as Array):
		var ov := ov_v as Dictionary
		var day := String(ov.get("day", "any"))
		if (day == "market" and not market_day) or (day == "ordinary" and market_day):
			continue
		if AiData.in_window(m, AiData.parse_hm(String(ov["from"])), AiData.parse_hm(String(ov["to"]))):
			res["zone"] = String(ov["zone"])
			res["activity"] = String(ov["activity"])
			res["source"] = "override"
			break
	if String(res["zone"]) == "patrol":
		res["loop"] = String(r.get("patrol_loop", ""))
	return res


## The same for one person (their own jitter applied).
func at_person(person: Dictionary, minute: int, market_day: bool = false) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = at_person_q23(person, minute, market_day)
	ValleyLife.QE("resident_schedule_table.at_person", _qt)
	return _qr


func at_person_q23(person: Dictionary, minute: int, market_day: bool = false) -> Dictionary:
	if not hidden.is_empty() and hidden.has(String(person.get("key", ""))):
		return {"zone": "homes", "activity": "asleep", "source": "hidden", "brain_state": "", "brain_zone": ""}
	if not absent.is_empty() and absent.has(String(person.get("key", ""))):
		return {"zone": "crossroads", "activity": "road_traffic", "source": "absent",
			"brain_state": String(absent[String(person["key"])]), "brain_zone": ""}
	var other := _lives_plan(person, minute, market_day)
	if not other.is_empty():
		return other
	var res := at(String(person["row_key"]), minute, market_day, int(person.get("shift_min", 0)))
	if posted.has(String(person.get("key", ""))):
		res.merge(posted[String(person["key"])] as Dictionary, true)
		res["source"] = "posted"
		return res
	if _town_rules.is_empty():
		return res
	var reasons := current_town_reasons()
	var sky := _sky_for(person, minute)
	if not sky.is_empty():
		var first := reasons.filter(func(r: Variant) -> bool: return String(r) in BEFORE_SKY)
		# In hard weather nothing else calls people out of doors (a time of plenty filled the square in a storm).
		reasons = first + sky + ([] if "weather_hard" in sky else reasons.filter(func(r: Variant) -> bool: return not String(r) in BEFORE_SKY))
	if sick.has(String(person.get("key", ""))):
		reasons = reasons.filter(func(r: Variant) -> bool: return String(r) in BEFORE_SKY) + ([SICK] if sky.is_empty() else [SICK_IN] + sky)
	if reasons.is_empty():
		return res
	return _town_act(person, res, reasons, posmod(minute - int(person.get("shift_min", 0)), 1440))


## The town's births and deaths (TownLives.plan): a post whose keeper died stands empty, the bereaved stand at the
## graveside, a new parent keeps to the house and somebody minds the post. {} on any other day.
func _lives_plan(person: Dictionary, minute: int, market_day: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _lives_plan_q23(person, minute, market_day)
	ValleyLife.QE("resident_schedule_table._lives_plan", _qt)
	return _qr


func _lives_plan_q23(person: Dictionary, minute: int, market_day: bool) -> Dictionary:
	var st := _town_store()
	if st == null or (st.get(&"lives") as Dictionary).is_empty():
		return {}
	var out := TownLives.plan(st.get(&"lives"), String(person.get("key", "")), int(st.get(&"tick")) / 1440, minute)
	if String(out.get("source", "")) == "lives:burial" and "siege" in current_town_reasons():
		return {}                                 # nobody walks out to the shrine past a host
	if not out.has("as"):
		return out
	var res := at(String(out["as"]), minute, market_day, int(person.get("shift_min", 0)))
	var work: Array = (TownLives.cfg()["stand_in"] as Dictionary)["work"]
	if not (String(res.get("activity", "")) in work):
		return {}
	res["source"] = "lives:minds"
	return res


## The people's store of the bound town (AiDirector), null when none is bound or it is not built yet.
func _town_store() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _town_store_q23()
	ValleyLife.QE("resident_schedule_table._town_store", _qt)
	return _qr


func _town_store_q23() -> Object:
	var src: Variant = town_source.get_ref() if town_source != null else null
	if src is Object and is_instance_valid(src):
		var dd: Variant = (src as Object).get(&"deeds")      # a ValleySession: its ValleyDeeds
		if dd is Object and is_instance_valid(dd):
			src = dd
		var st: Variant = (src as Object).get(&"store")
		if st is Object and is_instance_valid(st):
			return st as Object
	return null


## The town's reason tokens now: the bound source's store if there is one, else `town_reasons`.
func current_town_reasons() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = current_town_reasons_q23()
	ValleyLife.QE("resident_schedule_table.current_town_reasons", _qt)
	return _qr


func current_town_reasons_q23() -> Array:
	if town_source != null:
		var st := _town_store()
		return st.get(&"town_reasons") as Array if st != null else []
	return town_reasons


## The crisis layer (town_acts in belorgard_residents.json): for each reason the town feels, worst first, the first rule
## of that reason whose window holds `m` and whose `when` lists the person's planned activity takes a fixed share of the
## people (share_pm per mille, one counter draw per person and rule: the same people every day, no state) to the rule's
## zone and activity; a rule's `not_roles` (the watch, children) and `not_keys` (one stall keeper) are never taken. The ruin rules (`at_ruin`) carry
## `lot`, the burned home they gather at. Away residents (the levy) never reach here.
func _town_act(person: Dictionary, res: Dictionary, reasons: Array, m: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _town_act_q23(person, res, reasons, m)
	ValleyLife.QE("resident_schedule_table._town_act", _qt)
	return _qr


func _town_act_q23(person: Dictionary, res: Dictionary, reasons: Array, m: int) -> Dictionary:
	var act := String(res.get("activity", ""))
	for r_v: Variant in reasons:
		var reason := String(r_v)
		for i in _town_rules.size():
			var rule := _town_rules[i] as Dictionary
			if String(rule.get("reason", "")) != reason or not (act in (rule.get("when", []) as Array)):
				continue
			if String(person.get("role", "")) in (rule.get("not_roles", []) as Array):
				continue
			if rule.has("who") and not String(person.get("key", "")) in (rule["who"] as Array):
				continue
			if String(person.get("key", "")) in (rule.get("not_keys", []) as Array):
				continue
			if not AiData.in_window(m, AiData.parse_hm(String(rule["from"])), AiData.parse_hm(String(rule["to"]))):
				continue
			var roll := RealmRng.draw_int_range(world_seed, AiData.key_id(String(person.get("key", ""))),
				RealmRng.STREAM_PPL_SCHEDULE, 0x7A00 + i, 1, 0, 999)
			if roll >= int(rule.get("share_pm", 0)):
				continue
			var out := res.duplicate()
			out["zone"] = String(rule["zone"])
			out["activity"] = String(rule["activity"])
			out["source"] = "town:" + reason
			out["was"] = act
			if bool(rule.get("at_ruin", false)):
				out["lot"] = _ruin_lot
			return out
	return res
