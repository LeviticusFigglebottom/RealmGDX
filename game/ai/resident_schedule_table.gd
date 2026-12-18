class_name ResidentScheduleTable
extends RefCounted
## Belorgard's resident schedules (AI spec 2.3, 2.4): where each person is and what they are doing at a minute of the
## day. NpcBrain.evaluate_base_routine gives the role's 24-hour routine; `zone_map` in data/ai/belorgard_residents.json
## turns the brain's state and zone into a Belorgard zone and activity; a resident's `overrides` replace that inside
## their window. tools/ai_schedules/schedules.py does the same in Python and writes docs/ai-schedules/golden.json,
## which game/ai/tests/test_resident_schedules.gd checks this file against.

var cast: Dictionary = {}
var world_seed := 1
var jitter_min := 20
## One row per PERSON: a data row with count 2 becomes two people. {key, row_key, name, speaker, role, home, look,
## patrol_loop, shift_min, index}
var people: Array[Dictionary] = []
## Lane M: residents away from the valley (store key -> reason, e.g. "levy"): they take the road out and stay away.
## Held by reference from RealmWatch.absent_keys (AiDirector.setup), which only ever changes it in place.
var absent: Dictionary = {}
var _rows: Dictionary = {}       # row key -> data row
var _brains: Dictionary = {}     # row key -> NpcBrain
var _zone_map: Array = []
var _seated: Array = []


func _init(p_world_seed: int = 1, with_jitter: bool = true) -> void:
	world_seed = p_world_seed
	cast = AiData.load_doc("belorgard_residents")
	jitter_min = int(AiData.load_doc("valley_clock").get("schedule_jitter_min", 20))
	_zone_map = cast.get("zone_map", []) as Array
	_seated = cast.get("seated_activities", []) as Array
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
		var pool: Array = (r.get("name_pool", []) as Array).duplicate()
		for i in n:
			var pkey := key if n == 1 else "%s_%d" % [key, i]
			var full := String(r.get("name", key))
			var speaker := String(r.get("speaker", full))
			if not pool.is_empty():
				# Generated people: a real name each, no repeats, the same on every run of this world.
				var pick := RealmRng.draw_int_range(world_seed, AiData.key_id(key), RealmRng.STREAM_GEN_NAME, i, 0, 0, pool.size() - 1)
				full = String(pool[pick])
				pool.remove_at(pick)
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
			})


func row_keys() -> Array:
	return _rows.keys()


func is_seated_activity(activity: String) -> bool:
	return activity in _seated


func _map_zone(state: String, brain_zone: String, role: String) -> Array:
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
	if not absent.is_empty() and absent.has(String(person.get("key", ""))):
		return {"zone": "crossroads", "activity": "road_traffic", "source": "absent",
			"brain_state": String(absent[String(person["key"])]), "brain_zone": ""}
	return at(String(person["row_key"]), minute, market_day, int(person.get("shift_min", 0)))
