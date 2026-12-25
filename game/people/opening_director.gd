class_name OpeningArrivalDirector
extends RefCounted
## G-32 Playable First-10-Minutes Arrival Director (docs/OPENING.md §3-§4, data/quests/director.json).
##
## Tracks and orchestrates the 5 non-tutorial pre-ripened arrival pillars strictly per PlayerSlot:
##   1. showcase_notable   : First greeting + >= 2 distinct notable quirk barks/tells within 30 s.
##   2. personal_tie       : First spoken line of the Opening.apply tie partner reflects the personal tie.
##   3. boiling_situation  : Harl's caravan_missing request hook + table rumours + price-cause phrase.
##   4. dark_poi_in_sight  : Gallows Hill vista (respecting content.dark_places != 0) + MatterSim props (< 100 m).
##   5. first_deed_chain   : First deed -> sight-line witnesses -> next-day second-hand rumour -> Rusk arrest -> exit.
##
## Strictly MULTIPLAYER_READY:
##   - Every slot's arrival state is keyed by `slot: int` (ZERO player singletons).
##   - Deterministic via RealmRng (SIM_CONTRACT §4.3 QST_Director / GEN_Background streams).
##   - Lossless export_state_dict() / import_state_dict() with $i64 tagging (ZERO var_to_bytes / store_var).

const DeterministicRng := preload("res://core/rng.gd")
const PeopleEnumsT := preload("res://people/people_enums.gd")
const OpeningT := preload("res://people/opening.gd")

const SCHEMA_VERSION := 1
const MAX_SLOT := 254
const MATTER_PROP_MAX_DIST_M := 100.0
const QUIRK_WINDOW_S := 30.0
const MIN_DISTINCT_QUIRK_BARKS := 2
const SHOWCASE_KEYS: Array[StringName] = [&"marta", &"brannoc", &"wendel", &"tobble"]

## Known visible quirk presentation summaries for the Sunken Flagon regulars.
const QUIRK_TELL_LINES := {
	"marta": {"cue": "hum", "line": "*Hums a low hearth-tune while wiping a tankard*"},
	"brannoc": {"cue": "dice_rattle", "line": "*Rattles a pair of bone dice in his cup* \"Care for a throw?\""},
	"wendel": {"cue": "whittle", "line": "*Whittles curled pine shavings from an unfinished spoon*"},
	"tobble": {"cue": "whistle", "line": "*Whistles a crooked thatcher's air between sips*"},
	"pip": {"cue": "sing", "line": "*Plucks a bright chord and hums a verse*"},
	"odile": {"cue": "glance_round", "line": "*Trims a tallow candle and glances toward the dark doorway*"},
	"harl": {"cue": "flinch", "line": "*Flinches as ale splashes near his sleeve*"},
	"mags": {"cue": "stare", "line": "*Peers closely at the brass buttons on your cloak*"},
}

signal pillar_updated(slot: int, pillar_id: String, state: Dictionary)
signal arrival_exited(slot: int, reason: String)
signal horizon_changed(slot: int, prompt: Dictionary)

var store: Object = null
var world_seed: int = 0x5EED
var _slots: Dictionary = {}   # slot (int) -> Dictionary
var place := ""               # the journey's town, set by the inn (empty: the people's own)
const FULL_HEADS := 7          # so many in the room, and it is full
const FEW_HEADS := 3


func _init(p_store: Object = null, p_world_seed: int = 0x5EED) -> void:
	var zzt := Time.get_ticks_usec()
	if p_store != null:
		configure(p_store, p_world_seed)


func configure(p_store: Object, p_world_seed: int = 0x5EED) -> void:
	var zzt := Time.get_ticks_usec()
	store = p_store
	zzt = LoadTrace.zz(zzt, "opening_director.gd configure:59")
	world_seed = int(p_store.seed) if (p_store != null and p_store.get("seed") != null) else p_world_seed


## Tests only (test_opening_habits: the planted fault): habits asked for after the arrival's half minute, as before.
var planted_no_window := false


func has_slot(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _slots.has(slot)


func slot_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "opening_director.gd slot_ids:72")
	for k in _slots.keys():
		out.append(int(k))
	zzt = LoadTrace.zz(zzt, "opening_director.gd slot_ids:74")
	out.sort()
	zzt = LoadTrace.zz(zzt, "opening_director.gd slot_ids:75")
	return out


## Registers a joined player slot using the result returned by Opening.apply(...).
func register_player(slot: int, person_id: int, opening_res: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s_slot := clampi(slot, 0, MAX_SLOT)
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:81")
	var opening_hook_on := bool(store.knob("quests.opening_hook", true)) if store != null else true
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:82")
	var arrival_days := int(store.knob("quests.arrival_director_days", 2)) if store != null else 2
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:83")
	var start_day := int(store.day_of(int(store.tick))) if store != null else 0
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:84")
	var dark_places_on := (float(store.knob("content.dark_places", 1.0)) > 0.0) if store != null else true

	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:86")
	var tie_raw: Dictionary = opening_res.get("tie", {}) if opening_res.get("tie", {}) is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:87")
	var partner_id := int(tie_raw.get("partner", 0))
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:88")
	var partner_name: String = String(store.first_name(partner_id)) if (store != null and partner_id != 0) else ""
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:89")
	var partner_job := String(store.extra.get(partner_id, {}).get("job", "local")) if (store != null and partner_id != 0) else ""
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:90")
	var partner_key := String(store.extra.get(partner_id, {}).get("key", "")) if (store != null and partner_id != 0) else ""
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:91")
	var tie_kind := String(tie_raw.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:92")
	var sit_id := int(tie_raw.get("situation", 0))
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:93")
	var item_name := "your grandfather's brass compass"
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:94")
	if store != null and sit_id != 0 and store.names.has(sit_id):
		item_name = String(store.names[sit_id].get("name", item_name))

	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:97")
	var showcase := _pick_showcase_notable(s_slot, person_id, partner_id)
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:98")
	var boil_info := _inspect_boiling_situation()
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:99")
	var arrival_chk: Dictionary = OpeningT.arrival_check(store, person_id) if store != null else {}

	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:101")
	var active := opening_hook_on and arrival_days > 0
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:102")
	var exit_reason := "" if active else ("hook_disabled" if not opening_hook_on else "days_elapsed")

	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:104")
	var st := {
		"slot": s_slot,
		"person_id": person_id,
		"background": String(opening_res.get("background", "")),
		"background_name": String(opening_res.get("name", "")),
		"hook": String(opening_res.get("hook", "")),
		"tie": {
			"kind": tie_kind,
			"partner": partner_id,
			"partner_name": partner_name,
			"partner_job": partner_job,
			"partner_key": partner_key,
			"situation": sit_id,
			"secret": int(tie_raw.get("secret", 0)),
			"item": item_name,
		},
		"arrival_active": active,
		"opening_hook_enabled": opening_hook_on,
		"start_day": start_day,
		"current_day": start_day,
		"arrival_director_days": arrival_days,
		"exit_reason": exit_reason,
		"elapsed_s": 0.0,
		"showcase_notable_id": int(showcase.get("id", 0)),
		"showcase_notable_name": String(showcase.get("name", "")),
		"showcase_notable_key": String(showcase.get("key", "")),
		"showcase_greeted": false,
		"quirk_events": [],          # [{t, speaker_id, speaker_name, key, cue, text, kind}]
		"distinct_quirk_ids": [],    # Array[int]
		"tie_line_delivered": false,
		"tie_first_line": "",
		"harl_hook_seen": false,
		"harl_hook_line": "",
		"price_cause_seen": false,
		"price_cause_line": "",
		"rumour_holders_count": int(boil_info.get("holders", 0)),
		"boiling_situation_id": int(boil_info.get("situation_id", 0)),
		"boiling_situation_kind": String(boil_info.get("kind", "")),
		"dark_places_enabled": dark_places_on,
		"dark_poi_verified": false,
		"dark_poi_visible": false,
		"dark_poi_name": "Gallows Hill",
		"matter_props_verified": false,
		"matter_props": [],          # [{id, label, dist_m, within_100m, material_cells}]
		"first_deed_done": false,
		"first_deed_kind": "",
		"first_deed_victim": "",
		"first_deed_witnesses": [],  # Array[int]
		"next_day_rumour_heard": false,
		"next_day_rumour_speaker": "",
		"next_day_rumour_line": "",
		"next_day_rumour_hops": 0,
		"arrest_flow_opened": false,
		"arrest_guard_name": "",
		"arrest_line": "",
		"arrest_choices": [],
		"situation_resolved": false,
		"resolved_situation_id": 0,
		"sim_arrival_ok": bool(arrival_chk.get("loud_notable", {}).get("ok", false))
			and bool(arrival_chk.get("boiling_situation", {}).get("ok", false))
			and bool(arrival_chk.get("personal_tie", {}).get("ok", false)),
		"horizon_prompt": {},
	}
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:167")
	st["horizon_prompt"] = _build_horizon_prompt(st)
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:168")
	_slots[s_slot] = st
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:169")
	horizon_changed.emit(s_slot, (st["horizon_prompt"] as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "opening_director.gd register_player:170")
	return slot_summary(s_slot)


func _pick_showcase_notable(slot: int, person_id: int, partner_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if store == null:
		return {"id": 0, "name": "", "key": ""}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:176")
	var candidates: Array[int] = []
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:177")
	for k: StringName in SHOWCASE_KEYS:
		var nid: int = int(store.person_by_key(k))
		if nid != 0 and store.persons.has(nid):
			candidates.append(nid)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:181")
	if candidates.is_empty():
		var present: Array = Array(store.people_at(store.venue)).filter(func(i): return not store.is_player(int(i)))
		present.sort()
		for i in present:
			if (int(store.persons[int(i)].flags) & PeopleEnumsT.P_NOTABLE) != 0:
				candidates.append(int(i))
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:187")
	if candidates.is_empty():
		return {"id": 0, "name": "", "key": ""}
	# Prefer a loud notable other than the tie partner when possible so two distinct personalities stand out early,
	# using QST_Director key 0 deterministically.
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:191")
	var non_partner: Array[int] = []
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:192")
	for cid: int in candidates:
		if cid != partner_id:
			non_partner.append(cid)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:195")
	var pool: Array[int] = non_partner if not non_partner.is_empty() else candidates
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:196")
	var idx: int = DeterministicRng.draw_int_range(world_seed, person_id, DeterministicRng.STREAM_QST_DIRECTOR, 0, slot, 0, pool.size() - 1)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:197")
	var chosen: int = pool[idx]
	zzt = LoadTrace.zz(zzt, "opening_director.gd _pick_showcase_notable:198")
	return {
		"id": chosen,
		"name": store.first_name(chosen),
		"key": String(store.extra.get(chosen, {}).get("key", "")),
	}


func _inspect_boiling_situation() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if store == null:
		return {"situation_id": 0, "kind": "", "holders": 0}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _inspect_boiling_situation:208")
	var present: Array = Array(store.people_at(store.venue)).filter(func(i): return not store.is_player(int(i)))
	zzt = LoadTrace.zz(zzt, "opening_director.gd _inspect_boiling_situation:209")
	for st: Dictionary in store.open_situations():
		if int(st.ladder) < 2:
			continue
		var holders := 0
		var evs: Array = [int(st.event)] + Array(st.causes).filter(func(c): return int(c) != 0)
		for i in present:
			for ev in evs:
				if not store.info_row(int(i), int(ev)).is_empty():
					holders += 1
					break
		if holders >= 3:
			return {
				"situation_id": int(st.id),
				"kind": String(PeopleEnumsT.SITUATION_KINDS[int(st.kind)]),
				"holders": holders,
			}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _inspect_boiling_situation:225")
	return {"situation_id": 0, "kind": "", "holders": 0}


## Deterministic per-slot arrival step. Guarantees the showcase notable greeting and >= 2 distinct notable
## quirk barks/tells fire within the first 30 s (even if the player lingers at the inn doorway).
## Returns any newly emitted synthetic caption dicts: [{speaker_id, speaker_name, cue, text, kind}].
func step_slot(slot: int, dt: float, barks_obj: Object = null, _hearer_pos: Vector3 = Vector3.ZERO, speaker_positions: Dictionary = {}) -> Array:
	var zzt := Time.get_ticks_usec()
	var emitted: Array = []
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:233")
	if not _slots.has(slot) or dt < 0.0:
		return emitted
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:235")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:236")
	if not bool(st["arrival_active"]):
		return emitted
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:238")
	st["elapsed_s"] = float(st["elapsed_s"]) + dt
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:239")
	var t := float(st["elapsed_s"])

	# Beat A (~0.6 s): Showcase notable first greeting & tell.
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:242")
	if not bool(st["showcase_greeted"]) and t >= 0.6:
		var sid := int(st["showcase_notable_id"])
		if sid != 0 and (speaker_positions.is_empty() or speaker_positions.has(sid)):
			st["showcase_greeted"] = true
			var skey := String(st["showcase_notable_key"])
			var spec: Dictionary = QUIRK_TELL_LINES.get(skey, {"cue": "hum", "line": "*Nods toward the hearth*"})
			var ev := _record_quirk_event(slot, sid, String(spec["cue"]), String(spec["line"]), "showcase_quirk")
			if not ev.is_empty():
				emitted.append(ev)
				if barks_obj != null and barks_obj.has_method(&"say"):
					barks_obj.say(sid, "bark.quirk", 62, int(st["person_id"]), "quirk")

	# Beat B (~3.5 s and ~8.0 s): Ensure >= 2 distinct visible quirk barks/tells within 30 s.
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:255")
	var distinct_ids: Array = st["distinct_quirk_ids"]
	# Only inside the arrival's half minute: later habits are no longer counted (_record_quirk_event), so the same regular
	# was asked for his at every step for as long as the player stayed (SP S14: 30 lines from Wendel in 70 s).
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:258")
	var arriving := t <= QUIRK_WINDOW_S or planted_no_window
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:259")
	var need_second := arriving and distinct_ids.size() < MIN_DISTINCT_QUIRK_BARKS and t >= 3.5
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:260")
	var need_third := arriving and distinct_ids.size() < 3 and t >= 9.0
	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:261")
	if need_second or need_third:
		var next_id := _next_unseen_quirk_notable(st, speaker_positions)
		if next_id != 0:
			var nkey := String(store.extra.get(next_id, {}).get("key", "")) if store != null else ""
			var spec2: Dictionary = QUIRK_TELL_LINES.get(nkey, {"cue": "quirk", "line": "*Shows a familiar tavern habit*"})
			var ev2 := _record_quirk_event(slot, next_id, String(spec2["cue"]), String(spec2["line"]), "quirk")
			if not ev2.is_empty():
				emitted.append(ev2)
				if barks_obj != null and barks_obj.has_method(&"say"):
					barks_obj.say(next_id, "bark.quirk", 58, int(st["person_id"]), "quirk")

	zzt = LoadTrace.zz(zzt, "opening_director.gd step_slot:272")
	return emitted


func _next_unseen_quirk_notable(st: Dictionary, speaker_positions: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	if store == null:
		return 0
	zzt = LoadTrace.zz(zzt, "opening_director.gd _next_unseen_quirk_notable:278")
	var seen: Array = st["distinct_quirk_ids"]
	zzt = LoadTrace.zz(zzt, "opening_director.gd _next_unseen_quirk_notable:279")
	var pool: Array[int] = []
	zzt = LoadTrace.zz(zzt, "opening_director.gd _next_unseen_quirk_notable:280")
	for k: StringName in SHOWCASE_KEYS:
		var nid := int(store.person_by_key(k))
		if nid == 0 or nid in seen:
			continue
		if not speaker_positions.is_empty() and not speaker_positions.has(nid):
			continue
		pool.append(nid)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _next_unseen_quirk_notable:287")
	if pool.is_empty():
		var ids := speaker_positions.keys()
		ids.sort()
		for raw_id in ids:
			var nid := int(raw_id)
			if nid in seen or store.is_player(nid):
				continue
			if store.persons.has(nid) and (int(store.persons[nid].flags) & PeopleEnumsT.P_NOTABLE) != 0:
				pool.append(nid)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _next_unseen_quirk_notable:296")
	if pool.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "opening_director.gd _next_unseen_quirk_notable:298")
	var idx: int = DeterministicRng.draw_int_range(
		world_seed,
		int(st["person_id"]),
		DeterministicRng.STREAM_QST_DIRECTOR,
		1,
		seen.size() + int(st["slot"]) * 17,
		0,
		pool.size() - 1
	)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _next_unseen_quirk_notable:307")
	return pool[idx]


func observe_tell(slot: int, speaker_id: int, cue: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot) or speaker_id == 0:
		return
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_tell:313")
	var skey := String(store.extra.get(speaker_id, {}).get("key", "")) if store != null else ""
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_tell:314")
	var fallback_line := "(%s)" % cue.replace("_", " ")
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_tell:315")
	var line := String(QUIRK_TELL_LINES.get(skey, {}).get("line", fallback_line))
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_tell:316")
	_record_quirk_event(slot, speaker_id, cue, line, "tell")


func observe_bark(slot: int, speaker_id: int, text: String, kind: String = "bark", cue: String = "") -> void:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot) or speaker_id == 0 or text.strip_edges() == "":
		return
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_bark:322")
	if kind in ["quirk", "showcase_quirk", "tell"] or (store != null and store.persons.has(speaker_id) and (int(store.persons[speaker_id].flags) & PeopleEnumsT.P_NOTABLE) != 0):
		var c := cue
		if c == "" and store != null:
			var skey := String(store.extra.get(speaker_id, {}).get("key", ""))
			c = String(QUIRK_TELL_LINES.get(skey, {}).get("cue", "bark"))
		_record_quirk_event(slot, speaker_id, c, text, kind)


func _record_quirk_event(slot: int, speaker_id: int, cue: String, text: String, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:332")
	var t := float(st["elapsed_s"])
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:333")
	var sp_name: String = String(store.first_name(speaker_id)) if store != null else "Regular"
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:334")
	var sp_key := String(store.extra.get(speaker_id, {}).get("key", "")) if store != null else ""
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:335")
	var ev := {
		"t": snappedf(t, 0.01),
		"speaker_id": speaker_id,
		"speaker_name": sp_name,
		"key": sp_key,
		"cue": cue,
		"text": text,
		"kind": kind,
	}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:344")
	var qev: Array = st["quirk_events"]
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:345")
	if qev.size() < 24:
		qev.append(ev)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:347")
	var distinct: Array = st["distinct_quirk_ids"]
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:348")
	var added_new := false
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:349")
	if not (speaker_id in distinct) and t <= QUIRK_WINDOW_S:
		distinct.append(speaker_id)
		added_new = true
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:352")
	if added_new:
		_refresh_horizon(slot)
		if distinct.size() >= MIN_DISTINCT_QUIRK_BARKS:
			pillar_updated.emit(slot, "showcase_notable", {"ok": true, "count": distinct.size()})
	zzt = LoadTrace.zz(zzt, "opening_director.gd _record_quirk_event:356")
	return ev


## Enriches a DialogueService response with the Opening.apply personal-tie first line,
## and observes boiling situation hooks, price-cause phrases, next-day rumours, and Rusk's arrest flow.
func enrich_dialogue_response(slot: int, person_id: int, resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot) or resp.is_empty():
		return resp
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:364")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:365")
	if int(st["person_id"]) != person_id:
		return resp

	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:368")
	var out := resp.duplicate(true)
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:369")
	var npc_id := int(out.get("npc", 0))
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:370")
	var lines: Array = out.get("lines", [])
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:371")
	var menu: Array = out.get("menu", [])
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:372")
	var tie: Dictionary = st["tie"]
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:373")
	var partner_id := int(tie.get("partner", 0))
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:374")
	var is_arrest := _is_arrest_response(lines, menu)

	# 1. Personal-tie first spoken line (when opening conversation with the tie partner, not during arrest).
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:377")
	if npc_id != 0 and npc_id == partner_id and not is_arrest and not bool(st["tie_line_delivered"]):
		var tie_line := build_personal_tie_line(st)
		if tie_line != "":
			var insert_idx := 0
			# Replace or lead the very first spoken greeting so the partner's opening words reflect the personal tie.
			if not lines.is_empty() and String((lines[0] as Dictionary).get("kind", "")) == "greet":
				lines[0] = {"who": npc_id, "text": tie_line, "kind": "personal_tie"}
			else:
				lines.insert(insert_idx, {"who": npc_id, "text": tie_line, "kind": "personal_tie"})
			for l: Dictionary in lines:            # whoever taught him his trade does not call him new here in the same breath
				if String(l.get("to_known", "")) != "":
					l["text"] = l["to_known"]
			out["lines"] = lines
			out["personal_tie"] = {
				"kind": String(tie.get("kind", "")),
				"partner": partner_id,
				"partner_name": String(tie.get("partner_name", "")),
				"item": String(tie.get("item", "")),
				"secret": int(tie.get("secret", 0)),
				"delivered": true,
			}
			st["tie_line_delivered"] = true
			st["tie_first_line"] = tie_line
			_refresh_horizon(slot)
			pillar_updated.emit(slot, "personal_tie", {"ok": true, "line": tie_line, "kind": String(tie.get("kind", ""))})

	# 2. Boiling situation: Harl's caravan_missing request hook + price-cause phrase.
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:404")
	var npc_key := String(store.extra.get(npc_id, {}).get("key", "")) if (store != null and npc_id != 0) else ""
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:405")
	for l_v in lines:
		if not (l_v is Dictionary):
			continue
		var l: Dictionary = l_v
		var lkind := String(l.get("kind", ""))
		var ltxt := String(l.get("text", ""))
		var low := ltxt.to_lower()
		if (lkind == "hook" or lkind == "request") and (npc_key == "harl" or low.contains("caravan") or low.contains("wagon") or low.contains("east road")):
			st["harl_hook_seen"] = true
			st["harl_hook_line"] = ltxt
			_refresh_horizon(slot)
			pillar_updated.emit(slot, "boiling_situation", {"ok": true, "hook": ltxt})
		if low.contains("caravan") or low.contains("east road") or low.contains("price") or low.contains("dear"):
			if low.contains("drink") or low.contains("ale") or low.contains("crown") or low.contains("blame") or low.contains("dear") or low.contains("cost"):
				st["price_cause_seen"] = true
				st["price_cause_line"] = ltxt
		# 3. Next-day second-hand deed rumour naming a witness/source.
		if lkind == "deed":
			var cur_day := int(store.day_of(int(store.tick))) if store != null else int(st["current_day"])
			st["current_day"] = cur_day
			var hops := _memory_hops_about_player(npc_id, person_id)
			if cur_day > int(st["start_day"]) or hops >= 1:
				st["next_day_rumour_heard"] = true
				st["next_day_rumour_speaker"] = store.first_name(npc_id) if store != null else ""
				st["next_day_rumour_line"] = ltxt
				st["next_day_rumour_hops"] = maxi(1, hops)
				_refresh_horizon(slot)
				pillar_updated.emit(slot, "next_day_rumour", {"ok": true, "speaker": st["next_day_rumour_speaker"], "line": ltxt})

	# 4. Watchman Rusk arrest flow.
	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:435")
	if is_arrest:
		st["arrest_flow_opened"] = true
		st["arrest_guard_name"] = store.first_name(npc_id) if store != null else "Rusk"
		st["arrest_line"] = String((lines[0] as Dictionary).get("text", "")) if not lines.is_empty() else ""
		var choice_ids: Array = []
		for m_v in menu:
			if m_v is Dictionary:
				choice_ids.append(String((m_v as Dictionary).get("id", "")))
		st["arrest_choices"] = choice_ids
		_refresh_horizon(slot)
		pillar_updated.emit(slot, "arrest_flow", {"ok": true, "guard": st["arrest_guard_name"], "choices": choice_ids})

	zzt = LoadTrace.zz(zzt, "opening_director.gd enrich_dialogue_response:447")
	return out


func build_personal_tie_line(st: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var tie: Dictionary = st.get("tie", {})
	zzt = LoadTrace.zz(zzt, "opening_director.gd build_personal_tie_line:452")
	var kind := String(tie.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "opening_director.gd build_personal_tie_line:453")
	var pname := String(tie.get("partner_name", ""))
	zzt = LoadTrace.zz(zzt, "opening_director.gd build_personal_tie_line:454")
	var pkey := String(tie.get("partner_key", ""))
	zzt = LoadTrace.zz(zzt, "opening_director.gd build_personal_tie_line:455")
	var item := String(tie.get("item", "your grandfather's brass compass"))
	zzt = LoadTrace.zz(zzt, "opening_director.gd build_personal_tie_line:456")
	var has_secret := int(tie.get("secret", 0)) != 0
	zzt = LoadTrace.zz(zzt, "opening_director.gd build_personal_tie_line:457")
	match kind:
		"debt_owed":
			if pkey == "marta":
				return "Hold up, stranger — I know that face. A hundred and twenty coppers you still owe on my slate from last winter, and I have not rubbed a mark off."
			return "Hold on — I know your face well enough. You still owe me a hundred and twenty coppers from last we met, and I mean to collect."
		"debt_due":
			return "Easy now — I haven't forgotten the hundred and twenty coppers I owe you from the road. Sit, have a drink, and I'll square the tally."
		"kin":
			if pkey == "wendel":
				return "Well now — kin at my door after all these years! Mags was asking after you not three nights back; pull up a stool by the hearth."
			return "By the hearth — my own kin, walked in off the road! I've not seen your face since you were small; sit and tell me where the road took you."
		"mentor":
			if pkey == "odile":
				return "Bless the road that brought you here. I still remember teaching you your letters by candlelight — come sit and tell me what you made of them."
			return "Look who the road brought back. I taught you your trade once, years ago — let me see what you've made of it."
		"rival":
			if has_secret or pkey == "brannoc":
				return "Well, well — look who crawled back off the East Road. Keep your tongue quiet about my loaded dice if you want to finish your cup in peace."
			return "You again. We crossed paths on the road before and neither of us came out ahead — watch your step in %s's room." % (pname if pname != "" else "this")
		"heirloom":
			return "Keep your eyes off %s on the table, stranger. Your grandfather's or not, it sits in my hand now — name your price or try your luck." % item
	zzt = LoadTrace.zz(zzt, "opening_director.gd build_personal_tie_line:478")
	return ""


func _is_arrest_response(lines: Array, menu: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	for m_v in menu:
		if m_v is Dictionary and String((m_v as Dictionary).get("id", "")).begins_with("arrest:"):
			return true
	zzt = LoadTrace.zz(zzt, "opening_director.gd _is_arrest_response:485")
	for l_v in lines:
		if l_v is Dictionary and String((l_v as Dictionary).get("kind", "")) == "threat":
			return true
	zzt = LoadTrace.zz(zzt, "opening_director.gd _is_arrest_response:488")
	return false


func _memory_hops_about_player(npc_id: int, player_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	if store == null or npc_id == 0:
		return 0
	zzt = LoadTrace.zz(zzt, "opening_director.gd _memory_hops_about_player:494")
	for r_v in store.info_of(npc_id):
		var r: Dictionary = r_v
		var ev: Dictionary = store.events.get(int(r.get("event", 0)), {})
		var actors: Array = ev.get("actors", [])
		if not actors.is_empty() and int(actors[0][0]) == player_id:
			return int(r.get("hops", 0))
	zzt = LoadTrace.zz(zzt, "opening_director.gd _memory_hops_about_player:500")
	return 0


## Records scene-side verification for Pillar 4 (Gallows Hill dark_poi_in_sight & MatterSim props < 100 m).
func verify_scene_landmarks(slot: int, spawn_pos: Vector3, dark_poi_info: Dictionary, matter_props: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:507")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:508")
	var dark_on := bool(dark_poi_info.get("dark_places_enabled", st["dark_places_enabled"]))
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:509")
	var dark_vis := bool(dark_poi_info.get("visible", false))
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:510")
	var dark_los := bool(dark_poi_info.get("los_clear", false))
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:511")
	var dark_ok := (dark_vis and dark_los) if dark_on else (not dark_vis)

	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:513")
	var clean_props: Array = []
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:514")
	var all_within := not matter_props.is_empty()
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:515")
	for p_v in matter_props:
		if not (p_v is Dictionary):
			continue
		var p: Dictionary = p_v
		var dist := float(p.get("dist_m", -1.0))
		if dist < 0.0 and p.get("pos", null) is Vector3:
			dist = spawn_pos.distance_to(p["pos"] as Vector3)
		var within := dist >= 0.0 and dist < MATTER_PROP_MAX_DIST_M
		if not within:
			all_within = false
		clean_props.append({
			"id": String(p.get("id", "")),
			"label": String(p.get("label", "")),
			"dist_m": snappedf(dist, 0.01),
			"within_100m": within,
			"material_cells": int(p.get("material_cells", 0)),
		})

	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:533")
	st["dark_places_enabled"] = dark_on
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:534")
	st["dark_poi_verified"] = dark_ok
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:535")
	st["dark_poi_visible"] = dark_vis
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:536")
	st["dark_poi_name"] = String(dark_poi_info.get("name", "Gallows Hill"))
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:537")
	st["matter_props"] = clean_props
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:538")
	st["matter_props_verified"] = all_within
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:539")
	_refresh_horizon(slot)
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:540")
	if dark_ok and all_within:
		pillar_updated.emit(slot, "dark_poi_in_sight", {"ok": true, "dark_visible": dark_vis, "props": clean_props.size()})
	zzt = LoadTrace.zz(zzt, "opening_director.gd verify_scene_landmarks:542")
	return {"ok": dark_ok and all_within, "dark_ok": dark_ok, "props_ok": all_within, "props": clean_props}


## Records a live player deed (e.g. lifting Tobble's purse, betting, or Harl's errand) with sight-line witnesses.
func observe_deed(slot: int, deed: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		return
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:549")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:550")
	var agent := int(deed.get("agent", 0))
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:551")
	if agent != 0 and agent != int(st["person_id"]):
		return
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:553")
	var kind_name := String(deed.get("kind_name", ""))
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:554")
	if kind_name == "":
		var k_i := int(deed.get("kind", 0))
		if k_i >= 0 and k_i < PeopleEnumsT.DEED_KINDS.size():
			kind_name = String(PeopleEnumsT.DEED_KINDS[k_i])
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:558")
	var targets: Array = deed.get("targets", [])
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:559")
	var victim_id := int(targets[0]) if not targets.is_empty() else 0
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:560")
	var victim_name: String = String(store.first_name(victim_id)) if (store != null and victim_id != 0) else ""
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:561")
	var wits: Array = []
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:562")
	for w in deed.get("witnesses", []):
		wits.append(int(w))
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:564")
	st["first_deed_done"] = true
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:565")
	st["first_deed_kind"] = kind_name
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:566")
	st["first_deed_victim"] = victim_name
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:567")
	st["first_deed_witnesses"] = wits
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:568")
	_refresh_horizon(slot)
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_deed:569")
	pillar_updated.emit(slot, "first_deed", {"ok": true, "kind": kind_name, "victim": victim_name, "witnesses": wits.size()})


## Advances day tracking and cleanly exits Arrival Mode after quests.arrival_director_days.
func observe_day_advanced(slot: int, current_day: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		return
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_day_advanced:576")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_day_advanced:577")
	st["current_day"] = current_day
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_day_advanced:578")
	var elapsed_days := current_day - int(st["start_day"])
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_day_advanced:579")
	if bool(st["arrival_active"]) and elapsed_days >= int(st["arrival_director_days"]):
		_exit_arrival(slot, "days_elapsed")
	else:
		_refresh_horizon(slot)


## Exits Arrival Mode cleanly upon resolving any Situation (docs/OPENING.md §3 & director.json).
func observe_situation_resolved(slot: int, situation_id: int, _resolution: String = "resolved") -> void:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		return
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_situation_resolved:589")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_situation_resolved:590")
	st["situation_resolved"] = true
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_situation_resolved:591")
	st["resolved_situation_id"] = situation_id
	zzt = LoadTrace.zz(zzt, "opening_director.gd observe_situation_resolved:592")
	if bool(st["arrival_active"]):
		_exit_arrival(slot, "situation_resolved")


func _exit_arrival(slot: int, reason: String) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "opening_director.gd _exit_arrival:598")
	st["arrival_active"] = false
	zzt = LoadTrace.zz(zzt, "opening_director.gd _exit_arrival:599")
	st["exit_reason"] = reason
	zzt = LoadTrace.zz(zzt, "opening_director.gd _exit_arrival:600")
	st["horizon_prompt"] = _build_horizon_prompt(st)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _exit_arrival:601")
	arrival_exited.emit(slot, reason)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _exit_arrival:602")
	horizon_changed.emit(slot, (st["horizon_prompt"] as Dictionary).duplicate(true))


func _refresh_horizon(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "opening_director.gd _refresh_horizon:607")
	var next_p := _build_horizon_prompt(st)
	zzt = LoadTrace.zz(zzt, "opening_director.gd _refresh_horizon:608")
	if DeterministicRng.canonical_json(next_p) != DeterministicRng.canonical_json(st.get("horizon_prompt", {})):
		st["horizon_prompt"] = next_p
		horizon_changed.emit(slot, next_p.duplicate(true))


func _build_horizon_prompt(st: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not bool(st.get("arrival_active", false)):
		return {
			"visible": false,
			"pillar_id": "complete",
			"eyebrow": town().to_upper() + " · OPEN ROAD",
			"title": "The Evening Belongs to You",
			"text": "",
			"completed_count": 5,
			"total_count": 5,
		}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:624")
	var p1 := (st["distinct_quirk_ids"] as Array).size() >= MIN_DISTINCT_QUIRK_BARKS
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:625")
	var p2 := bool(st["tie_line_delivered"])
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:626")
	var p3 := bool(st["harl_hook_seen"]) or bool(st["price_cause_seen"])
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:627")
	var p4 := bool(st["dark_poi_verified"]) and bool(st["matter_props_verified"])
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:628")
	var p5 := bool(st["first_deed_done"])
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:629")
	var done_n := (1 if p1 else 0) + (1 if p2 else 0) + (1 if p3 else 0) + (1 if p4 else 0) + (1 if p5 else 0)

	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:631")
	var tie: Dictionary = st["tie"]
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:632")
	var pname := String(tie.get("partner_name", "a familiar face"))
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:633")
	if not p1:
		return {
			"visible": true,
			"pillar_id": "showcase_notable",
			"eyebrow": _eyebrow("I"),
			"title": "A Loud Room Before the Holiday" if _heads() >= FEW_HEADS else "A Quiet Room Before the Holiday",
			"text": "Step past the threshold and listen — the regulars show their hands before you ask.",
			"completed_count": done_n,
			"total_count": 5,
		}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:643")
	if not p2:
		return {
			"visible": true,
			"pillar_id": "personal_tie",
			"eyebrow": _eyebrow("II"),
			"title": "%s Knows Your Face" % pname,
			"text": String(st.get("hook", "Someone in this room carries a thread from your past.")),
			"completed_count": done_n,
			"total_count": 5,
		}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:653")
	if not p3:
		return {
			"visible": true,
			"pillar_id": "boiling_situation",
			"eyebrow": _eyebrow("III"),
			"title": "Dear Ale & an Overdue Caravan",
			"text": "Ask Harl by the bar about the East Road, or ask Marta why the price of drink has climbed.",
			"completed_count": done_n,
			"total_count": 5,
		}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:663")
	if not p5:
		return {
			"visible": true,
			"pillar_id": "first_deed",
			"eyebrow": _eyebrow("IV"),
			"title": "Tomorrow's Talk Begins Here",
			"text": "Answer Harl's errand, test an unguarded purse, or try flame and water on thatch and hearth — eyes are watching.",
			"completed_count": done_n,
			"total_count": 5,
		}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:673")
	if not bool(st["next_day_rumour_heard"]):
		return {
			"visible": true,
			"pillar_id": "next_day",
			"eyebrow": _eyebrow("V"),
			"title": "Word Travels by Morning",
			"text": "Rest until tomorrow evening and speak with Mags or Watchman Rusk to hear what %s says of your deed." % town(),
			"completed_count": done_n,
			"total_count": 5,
		}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _build_horizon_prompt:683")
	return {
		"visible": true,
		"pillar_id": "consequence",
		"eyebrow": town().to_upper() + " · RECKONING",
		"title": "Answer the Watch or Settle the Road",
		"text": "The tavern remembers what passed between dusk and dusk. Resolve a Situation to leave Arrival behind.",
		"completed_count": done_n,
		"total_count": 5,
	}


## The town the inn stands in: the journey's (`place`, by the door's config), else the people's own.
func town() -> String:
	var zzt := Time.get_ticks_usec()
	if place != "":
		return place
	zzt = LoadTrace.zz(zzt, "opening_director.gd town:698")
	var info: Variant = store.get("settlement_info") if store != null else null
	zzt = LoadTrace.zz(zzt, "opening_director.gd town:699")
	return String((info as Dictionary).get("name", "The town")) if info is Dictionary else "The town"


func _heads() -> int:
	var zzt := Time.get_ticks_usec()
	return Array(store.people_at(store.venue)).filter(func(i): return not store.is_player(int(i))).size() if store != null else FULL_HEADS


## The card's top line says the hour it is, not always dusk (QA AUDIT_8): he may come in at three in the afternoon.
func _eyebrow(numeral: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s AT THE SUNKEN FLAGON · %s" % [hour_word(int(store.tick) if store != null else 18 * 60).to_upper(), numeral]


static func hour_word(tick: int) -> String:
	var zzt := Time.get_ticks_usec()
	var w := DialogueContext.time_word(posmod(tick, 1440) / 60)
	zzt = LoadTrace.zz(zzt, "opening_director.gd hour_word:713")
	return "night" if w == "small_hours" else w


## The line pinned beside the hook on the way in: the hour, the date, and how full the room is (`heads`: who is in it now).
static func arrival_line(tick: int, date: String, heads: int) -> String:
	var zzt := Time.get_ticks_usec()
	var room := "The Sunken Flagon is full."
	zzt = LoadTrace.zz(zzt, "opening_director.gd arrival_line:719")
	if heads < FULL_HEADS:
		room = "The Sunken Flagon is half empty." if heads >= FEW_HEADS else "Hardly anybody is in the Sunken Flagon."
	zzt = LoadTrace.zz(zzt, "opening_director.gd arrival_line:721")
	return "%s, %s. %s" % [hour_word(tick).capitalize(), date, room]


func horizon_prompt_for(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		return {"visible": false, "pillar_id": "", "eyebrow": "", "title": "", "text": "", "completed_count": 0, "total_count": 5}
	zzt = LoadTrace.zz(zzt, "opening_director.gd horizon_prompt_for:727")
	_slots[slot]["horizon_prompt"] = _build_horizon_prompt(_slots[slot])      # the hour has moved on since it was built
	zzt = LoadTrace.zz(zzt, "opening_director.gd horizon_prompt_for:728")
	return (_slots[slot]["horizon_prompt"] as Dictionary).duplicate(true)


func distinct_quirk_speakers(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		return []
	zzt = LoadTrace.zz(zzt, "opening_director.gd distinct_quirk_speakers:734")
	return (_slots[slot]["distinct_quirk_ids"] as Array).duplicate()


func is_arrival_active(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _slots.has(slot) and bool(_slots[slot]["arrival_active"])


func slot_summary(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "opening_director.gd slot_summary:744")
	return (_slots[slot] as Dictionary).duplicate(true)


## Lossless canonical state export (JSON-safe $i64 encoding; ZERO var_to_bytes / store_var).
func export_state_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slots_out := {}
	zzt = LoadTrace.zz(zzt, "opening_director.gd export_state_dict:750")
	for s: int in slot_ids():
		slots_out[str(s)] = (_slots[s] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "opening_director.gd export_state_dict:752")
	var raw := {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"slots": slots_out,
	}
	zzt = LoadTrace.zz(zzt, "opening_director.gd export_state_dict:757")
	return DeterministicRng.encode_json_safe(raw, true) as Dictionary


## Lossless canonical state import restoring exact 64-bit person/situation/secret IDs and per-slot state.
## Accepts both $i64-encoded Dictionaries (from export_state_dict / JSON.parse_string) and already-decoded
## Dictionaries (from RealmRng.parse_json_safe).
func import_state_dict(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary):
		return {"ok": false, "error": "opening director state must be a Dictionary"}
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:766")
	var dec: Dictionary = _decode_i64_tolerant(d)
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:767")
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": String(dec.get("error", "failed to decode opening director state"))}
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:769")
	var data: Dictionary = dec["value"]
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:770")
	if int(data.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported opening director schema_version"}
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:772")
	world_seed = int(data.get("world_seed", world_seed))
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:773")
	var slots_in: Variant = data.get("slots", {})
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:774")
	if not (slots_in is Dictionary):
		return {"ok": false, "error": "opening director slots must be a Dictionary"}
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:776")
	_slots.clear()
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:777")
	for k in (slots_in as Dictionary).keys():
		var si := int(String(k))
		var row: Dictionary = ((slots_in as Dictionary)[k] as Dictionary).duplicate(true)
		row["slot"] = si
		_slots[si] = row
	zzt = LoadTrace.zz(zzt, "opening_director.gd import_state_dict:782")
	return {"ok": true, "error": ""}


static func _decode_i64_tolerant(v: Variant, depth: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if depth > 64:
		return {"ok": false, "value": null, "error": "nesting depth exceeded"}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _decode_i64_tolerant:788")
	if v == null or v is bool or v is int or v is float or v is String:
		return {"ok": true, "value": v, "error": ""}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _decode_i64_tolerant:790")
	if v is StringName:
		return {"ok": true, "value": String(v), "error": ""}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _decode_i64_tolerant:792")
	if v is Array:
		var out_a: Array = []
		for item in (v as Array):
			var r := _decode_i64_tolerant(item, depth + 1)
			if not bool(r["ok"]):
				return r
			out_a.append(r["value"])
		return {"ok": true, "value": out_a, "error": ""}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _decode_i64_tolerant:800")
	if v is Dictionary:
		var dd: Dictionary = v
		if dd.size() == 1 and dd.has(DeterministicRng.I64_TAG) and dd[DeterministicRng.I64_TAG] is String:
			var parsed := DeterministicRng.from_hex64(String(dd[DeterministicRng.I64_TAG]), true)
			if not bool(parsed["ok"]):
				return {"ok": false, "value": null, "error": String(parsed["error"])}
			return {"ok": true, "value": int(parsed["value"]), "error": ""}
		var out_d: Dictionary = {}
		for k in dd.keys():
			var rv := _decode_i64_tolerant(dd[k], depth + 1)
			if not bool(rv["ok"]):
				return rv
			out_d[String(k)] = rv["value"]
		return {"ok": true, "value": out_d, "error": ""}
	zzt = LoadTrace.zz(zzt, "opening_director.gd _decode_i64_tolerant:814")
	return {"ok": false, "value": null, "error": "unsupported value type %s" % type_string(typeof(v))}


## Deterministic SHA-256 digest of all per-slot arrival state.
func state_digest() -> String:
	var zzt := Time.get_ticks_usec()
	return DeterministicRng.hash_variant(export_state_dict())
