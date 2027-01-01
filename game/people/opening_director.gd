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
	if p_store != null:
		configure(p_store, p_world_seed)


func configure(p_store: Object, p_world_seed: int = 0x5EED) -> void:
	store = p_store
	world_seed = int(p_store.seed) if (p_store != null and p_store.get("seed") != null) else p_world_seed


## Tests only (test_opening_habits: the planted fault): habits asked for after the arrival's half minute, as before.
var planted_no_window := false


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


## Registers a joined player slot using the result returned by Opening.apply(...).
func register_player(slot: int, person_id: int, opening_res: Dictionary) -> Dictionary:
	var s_slot := clampi(slot, 0, MAX_SLOT)
	var opening_hook_on := bool(store.knob("quests.opening_hook", true)) if store != null else true
	var arrival_days := int(store.knob("quests.arrival_director_days", 2)) if store != null else 2
	var start_day := int(store.day_of(int(store.tick))) if store != null else 0
	var dark_places_on := (float(store.knob("content.dark_places", 1.0)) > 0.0) if store != null else true

	var tie_raw: Dictionary = opening_res.get("tie", {}) if opening_res.get("tie", {}) is Dictionary else {}
	var partner_id := int(tie_raw.get("partner", 0))
	var partner_name: String = String(store.first_name(partner_id)) if (store != null and partner_id != 0) else ""
	var partner_job := String(store.extra.get(partner_id, {}).get("job", "local")) if (store != null and partner_id != 0) else ""
	var partner_key := String(store.extra.get(partner_id, {}).get("key", "")) if (store != null and partner_id != 0) else ""
	var tie_kind := String(tie_raw.get("kind", ""))
	var sit_id := int(tie_raw.get("situation", 0))
	var item_name := "your grandfather's brass compass"
	if store != null and sit_id != 0 and store.names.has(sit_id):
		item_name = String(store.names[sit_id].get("name", item_name))

	var showcase := _pick_showcase_notable(s_slot, person_id, partner_id)
	var boil_info := _inspect_boiling_situation()
	var arrival_chk: Dictionary = OpeningT.arrival_check(store, person_id) if store != null else {}

	var active := opening_hook_on and arrival_days > 0
	var exit_reason := "" if active else ("hook_disabled" if not opening_hook_on else "days_elapsed")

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
		"tie_line_delivered": partner_id == 0,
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
	st["horizon_prompt"] = _build_horizon_prompt(st)
	_slots[s_slot] = st
	horizon_changed.emit(s_slot, (st["horizon_prompt"] as Dictionary).duplicate(true))
	return slot_summary(s_slot)


func _pick_showcase_notable(slot: int, person_id: int, partner_id: int) -> Dictionary:
	if store == null:
		return {"id": 0, "name": "", "key": ""}
	var candidates: Array[int] = []
	for k: StringName in SHOWCASE_KEYS:
		var nid: int = int(store.person_by_key(k))
		if nid != 0 and store.persons.has(nid):
			candidates.append(nid)
	if candidates.is_empty():
		var present: Array = Array(store.people_at(store.venue)).filter(func(i): return not store.is_player(int(i)))
		present.sort()
		for i in present:
			if (int(store.persons[int(i)].flags) & PeopleEnumsT.P_NOTABLE) != 0:
				candidates.append(int(i))
	if candidates.is_empty():
		return {"id": 0, "name": "", "key": ""}
	# Prefer a loud notable other than the tie partner when possible so two distinct personalities stand out early,
	# using QST_Director key 0 deterministically.
	var non_partner: Array[int] = []
	for cid: int in candidates:
		if cid != partner_id:
			non_partner.append(cid)
	var pool: Array[int] = non_partner if not non_partner.is_empty() else candidates
	var idx: int = DeterministicRng.draw_int_range(world_seed, person_id, DeterministicRng.STREAM_QST_DIRECTOR, 0, slot, 0, pool.size() - 1)
	var chosen: int = pool[idx]
	return {
		"id": chosen,
		"name": store.first_name(chosen),
		"key": String(store.extra.get(chosen, {}).get("key", "")),
	}


func _inspect_boiling_situation() -> Dictionary:
	if store == null:
		return {"situation_id": 0, "kind": "", "holders": 0}
	var present: Array = Array(store.people_at(store.venue)).filter(func(i): return not store.is_player(int(i)))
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
	return {"situation_id": 0, "kind": "", "holders": 0}


## Deterministic per-slot arrival step. Guarantees the showcase notable greeting and >= 2 distinct notable
## quirk barks/tells fire within the first 30 s (even if the player lingers at the inn doorway).
## Returns any newly emitted synthetic caption dicts: [{speaker_id, speaker_name, cue, text, kind}].
func step_slot(slot: int, dt: float, barks_obj: Object = null, _hearer_pos: Vector3 = Vector3.ZERO, speaker_positions: Dictionary = {}) -> Array:
	var emitted: Array = []
	if not _slots.has(slot) or dt < 0.0:
		return emitted
	var st: Dictionary = _slots[slot]
	if not bool(st["arrival_active"]):
		return emitted
	st["elapsed_s"] = float(st["elapsed_s"]) + dt
	var t := float(st["elapsed_s"])
	if t > QUIRK_WINDOW_S and t - dt <= QUIRK_WINDOW_S:
		_refresh_horizon(slot)                  # the half minute of habits is over: the card goes on to the next step

	# Beat A (~0.6 s): Showcase notable first greeting & tell.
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
	var distinct_ids: Array = st["distinct_quirk_ids"]
	# Only inside the arrival's half minute: later habits are no longer counted (_record_quirk_event), so the same regular
	# was asked for his at every step for as long as the player stayed (SP S14: 30 lines from Wendel in 70 s).
	var arriving := t <= QUIRK_WINDOW_S or planted_no_window
	var need_second := arriving and distinct_ids.size() < MIN_DISTINCT_QUIRK_BARKS and t >= 3.5
	var need_third := arriving and distinct_ids.size() < 3 and t >= 9.0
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

	return emitted


func _next_unseen_quirk_notable(st: Dictionary, speaker_positions: Dictionary) -> int:
	if store == null:
		return 0
	var seen: Array = st["distinct_quirk_ids"]
	var pool: Array[int] = []
	for k: StringName in SHOWCASE_KEYS:
		var nid := int(store.person_by_key(k))
		if nid == 0 or nid in seen:
			continue
		if not speaker_positions.is_empty() and not speaker_positions.has(nid):
			continue
		pool.append(nid)
	if pool.is_empty():
		var ids := speaker_positions.keys()
		ids.sort()
		for raw_id in ids:
			var nid := int(raw_id)
			if nid in seen or store.is_player(nid):
				continue
			if store.persons.has(nid) and (int(store.persons[nid].flags) & PeopleEnumsT.P_NOTABLE) != 0:
				pool.append(nid)
	if pool.is_empty():
		return 0
	var idx: int = DeterministicRng.draw_int_range(
		world_seed,
		int(st["person_id"]),
		DeterministicRng.STREAM_QST_DIRECTOR,
		1,
		seen.size() + int(st["slot"]) * 17,
		0,
		pool.size() - 1
	)
	return pool[idx]


func observe_tell(slot: int, speaker_id: int, cue: String) -> void:
	if not _slots.has(slot) or speaker_id == 0:
		return
	var skey := String(store.extra.get(speaker_id, {}).get("key", "")) if store != null else ""
	var fallback_line := "(%s)" % cue.replace("_", " ")
	var line := String(QUIRK_TELL_LINES.get(skey, {}).get("line", fallback_line))
	_record_quirk_event(slot, speaker_id, cue, line, "tell")


func observe_bark(slot: int, speaker_id: int, text: String, kind: String = "bark", cue: String = "") -> void:
	if not _slots.has(slot) or speaker_id == 0 or text.strip_edges() == "":
		return
	if kind in ["quirk", "showcase_quirk", "tell"] or (store != null and store.persons.has(speaker_id) and (int(store.persons[speaker_id].flags) & PeopleEnumsT.P_NOTABLE) != 0):
		var c := cue
		if c == "" and store != null:
			var skey := String(store.extra.get(speaker_id, {}).get("key", ""))
			c = String(QUIRK_TELL_LINES.get(skey, {}).get("cue", "bark"))
		_record_quirk_event(slot, speaker_id, c, text, kind)


func _record_quirk_event(slot: int, speaker_id: int, cue: String, text: String, kind: String) -> Dictionary:
	var st: Dictionary = _slots[slot]
	var t := float(st["elapsed_s"])
	var sp_name: String = String(store.first_name(speaker_id)) if store != null else "Regular"
	var sp_key := String(store.extra.get(speaker_id, {}).get("key", "")) if store != null else ""
	var ev := {
		"t": snappedf(t, 0.01),
		"speaker_id": speaker_id,
		"speaker_name": sp_name,
		"key": sp_key,
		"cue": cue,
		"text": text,
		"kind": kind,
	}
	var qev: Array = st["quirk_events"]
	if qev.size() < 24:
		qev.append(ev)
	var distinct: Array = st["distinct_quirk_ids"]
	var added_new := false
	if not (speaker_id in distinct) and t <= QUIRK_WINDOW_S:
		distinct.append(speaker_id)
		added_new = true
	if added_new:
		_refresh_horizon(slot)
		if distinct.size() >= MIN_DISTINCT_QUIRK_BARKS:
			pillar_updated.emit(slot, "showcase_notable", {"ok": true, "count": distinct.size()})
	return ev


## Enriches a DialogueService response with the Opening.apply personal-tie first line,
## and observes boiling situation hooks, price-cause phrases, next-day rumours, and Rusk's arrest flow.
func enrich_dialogue_response(slot: int, person_id: int, resp: Dictionary) -> Dictionary:
	if not _slots.has(slot) or resp.is_empty():
		return resp
	var st: Dictionary = _slots[slot]
	if int(st["person_id"]) != person_id:
		return resp

	var out := resp.duplicate(true)
	var npc_id := int(out.get("npc", 0))
	var lines: Array = out.get("lines", [])
	var menu: Array = out.get("menu", [])
	var tie: Dictionary = st["tie"]
	var partner_id := int(tie.get("partner", 0))
	var is_arrest := _is_arrest_response(lines, menu)

	# 1. Personal-tie first spoken line (when opening conversation with the tie partner, not during arrest).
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
	var npc_key := String(store.extra.get(npc_id, {}).get("key", "")) if (store != null and npc_id != 0) else ""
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

	return out


func build_personal_tie_line(st: Dictionary) -> String:
	var tie: Dictionary = st.get("tie", {})
	var kind := String(tie.get("kind", ""))
	var pname := String(tie.get("partner_name", ""))
	var pkey := String(tie.get("partner_key", ""))
	var item := String(tie.get("item", "your grandfather's brass compass"))
	var has_secret := int(tie.get("secret", 0)) != 0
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
	return ""


func _is_arrest_response(lines: Array, menu: Array) -> bool:
	for m_v in menu:
		if m_v is Dictionary and String((m_v as Dictionary).get("id", "")).begins_with("arrest:"):
			return true
	for l_v in lines:
		if l_v is Dictionary and String((l_v as Dictionary).get("kind", "")) == "threat":
			return true
	return false


func _memory_hops_about_player(npc_id: int, player_id: int) -> int:
	if store == null or npc_id == 0:
		return 0
	for r_v in store.info_of(npc_id):
		var r: Dictionary = r_v
		var ev: Dictionary = store.events.get(int(r.get("event", 0)), {})
		var actors: Array = ev.get("actors", [])
		if not actors.is_empty() and int(actors[0][0]) == player_id:
			return int(r.get("hops", 0))
	return 0


## Records scene-side verification for Pillar 4 (Gallows Hill dark_poi_in_sight & MatterSim props < 100 m).
func verify_scene_landmarks(slot: int, spawn_pos: Vector3, dark_poi_info: Dictionary, matter_props: Array) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false}
	var st: Dictionary = _slots[slot]
	var dark_on := bool(dark_poi_info.get("dark_places_enabled", st["dark_places_enabled"]))
	var dark_vis := bool(dark_poi_info.get("visible", false))
	var dark_los := bool(dark_poi_info.get("los_clear", false))
	var dark_ok := (dark_vis and dark_los) if dark_on else (not dark_vis)

	var clean_props: Array = []
	var all_within := not matter_props.is_empty()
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

	st["dark_places_enabled"] = dark_on
	st["dark_poi_verified"] = dark_ok
	st["dark_poi_visible"] = dark_vis
	st["dark_poi_name"] = String(dark_poi_info.get("name", "Gallows Hill"))
	st["matter_props"] = clean_props
	st["matter_props_verified"] = all_within
	_refresh_horizon(slot)
	if dark_ok and all_within:
		pillar_updated.emit(slot, "dark_poi_in_sight", {"ok": true, "dark_visible": dark_vis, "props": clean_props.size()})
	return {"ok": dark_ok and all_within, "dark_ok": dark_ok, "props_ok": all_within, "props": clean_props}


## Records a live player deed (e.g. lifting Tobble's purse, betting, or Harl's errand) with sight-line witnesses.
func observe_deed(slot: int, deed: Dictionary) -> void:
	if not _slots.has(slot):
		return
	var st: Dictionary = _slots[slot]
	var agent := int(deed.get("agent", 0))
	if agent != 0 and agent != int(st["person_id"]):
		return
	var kind_name := String(deed.get("kind_name", ""))
	if kind_name == "":
		var k_i := int(deed.get("kind", 0))
		if k_i >= 0 and k_i < PeopleEnumsT.DEED_KINDS.size():
			kind_name = String(PeopleEnumsT.DEED_KINDS[k_i])
	var targets: Array = deed.get("targets", [])
	var victim_id := int(targets[0]) if not targets.is_empty() else 0
	var victim_name: String = String(store.first_name(victim_id)) if (store != null and victim_id != 0) else ""
	var wits: Array = []
	for w in deed.get("witnesses", []):
		wits.append(int(w))
	st["first_deed_done"] = true
	st["first_deed_kind"] = kind_name
	st["first_deed_victim"] = victim_name
	st["first_deed_witnesses"] = wits
	_refresh_horizon(slot)
	pillar_updated.emit(slot, "first_deed", {"ok": true, "kind": kind_name, "victim": victim_name, "witnesses": wits.size()})


## Advances day tracking and cleanly exits Arrival Mode after quests.arrival_director_days.
func observe_day_advanced(slot: int, current_day: int) -> void:
	if not _slots.has(slot):
		return
	var st: Dictionary = _slots[slot]
	st["current_day"] = current_day
	var elapsed_days := current_day - int(st["start_day"])
	if bool(st["arrival_active"]) and elapsed_days >= int(st["arrival_director_days"]):
		_exit_arrival(slot, "days_elapsed")
	else:
		_refresh_horizon(slot)


## Exits Arrival Mode cleanly upon resolving any Situation (docs/OPENING.md §3 & director.json).
func observe_situation_resolved(slot: int, situation_id: int, _resolution: String = "resolved") -> void:
	if not _slots.has(slot):
		return
	var st: Dictionary = _slots[slot]
	st["situation_resolved"] = true
	st["resolved_situation_id"] = situation_id
	if bool(st["arrival_active"]):
		_exit_arrival(slot, "situation_resolved")


func _exit_arrival(slot: int, reason: String) -> void:
	var st: Dictionary = _slots[slot]
	st["arrival_active"] = false
	st["exit_reason"] = reason
	st["horizon_prompt"] = _build_horizon_prompt(st)
	arrival_exited.emit(slot, reason)
	horizon_changed.emit(slot, (st["horizon_prompt"] as Dictionary).duplicate(true))


func _refresh_horizon(slot: int) -> void:
	var st: Dictionary = _slots[slot]
	var next_p := _build_horizon_prompt(st)
	if DeterministicRng.canonical_json(next_p) != DeterministicRng.canonical_json(st.get("horizon_prompt", {})):
		st["horizon_prompt"] = next_p
		horizon_changed.emit(slot, next_p.duplicate(true))


func _build_horizon_prompt(st: Dictionary) -> Dictionary:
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
	var tie: Dictionary = st["tie"]
	# A step asks only for who can still be asked: the dead and those gone for good let go of theirs (29 December: with the
	# old teacher or the carter killed, or nobody in the room, the card asked for them for ever).
	var harl := _may_be_asked(&"harl")
	var marta := _may_be_asked(&"marta")
	var p1 := (st["distinct_quirk_ids"] as Array).size() >= MIN_DISTINCT_QUIRK_BARKS or float(st["elapsed_s"]) > QUIRK_WINDOW_S
	var p2 := bool(st["tie_line_delivered"]) or not _lives(int(tie.get("partner", 0)))
	var p3 := bool(st["harl_hook_seen"]) or bool(st["price_cause_seen"]) or not (harl or marta)
	var p4 := bool(st["dark_poi_verified"]) and bool(st["matter_props_verified"])
	var p5 := bool(st["first_deed_done"])
	var done_n := (1 if p1 else 0) + (1 if p2 else 0) + (1 if p3 else 0) + (1 if p4 else 0) + (1 if p5 else 0)

	var pname := String(store.first_name(int(tie["partner"]))) if not p2 else ""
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
	if not p3:
		return {
			"visible": true,
			"pillar_id": "boiling_situation",
			"eyebrow": _eyebrow("III"),
			"title": "Dear Ale & an Overdue Caravan",
			"text": "Ask Harl by the bar about the East Road, or ask Marta why the price of drink has climbed." if harl and marta \
				else ("Ask Harl by the bar about the East Road." if harl else "Ask Marta why the price of drink has climbed."),
			"completed_count": done_n,
			"total_count": 5,
		}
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
	return {
		"visible": true,
		"pillar_id": "consequence",
		"eyebrow": town().to_upper() + " · RECKONING",
		"title": "Answer the Watch or Settle the Road",
		"text": "The tavern remembers what passed between dusk and dusk. Resolve a Situation to leave Arrival behind.",
		"completed_count": done_n,
		"total_count": 5,
	}


func _may_be_asked(key: StringName) -> bool:
	return store == null or _lives(int(store.person_by_key(key)))


func _lives(id: int) -> bool:
	if id == 0 or store == null or not store.persons.has(id):
		return false
	var f := int(store.persons[id].flags)
	return (f & PeopleEnumsT.P_ALIVE) != 0 and (f & PeopleEnumsT.P_CAPTIVE) == 0


## The town the inn stands in: the journey's (`place`, by the door's config), else the people's own.
func town() -> String:
	if place != "":
		return place
	var info: Variant = store.get("settlement_info") if store != null else null
	return String((info as Dictionary).get("name", "The town")) if info is Dictionary else "The town"


func _heads() -> int:
	return Array(store.people_at(store.venue)).filter(func(i): return not store.is_player(int(i))).size() if store != null else FULL_HEADS


## The card's top line says the hour it is, not always dusk (QA AUDIT_8): he may come in at three in the afternoon.
func _eyebrow(numeral: String) -> String:
	return HomeCast.told("%s AT THE SUNKEN FLAGON · %s") % [hour_word(int(store.tick) if store != null else 18 * 60).to_upper(), numeral]


static func hour_word(tick: int) -> String:
	var w := DialogueContext.time_word(posmod(tick, 1440) / 60)
	return "night" if w == "small_hours" else w


## The line pinned beside the hook on the way in: the hour, the date, and how full the room is (`heads`: who is in it now).
static func arrival_line(tick: int, date: String, heads: int) -> String:
	var room := "The Sunken Flagon is full."
	if heads < FULL_HEADS:
		room = "The Sunken Flagon is half empty." if heads >= FEW_HEADS else "Hardly anybody is in the Sunken Flagon."
	return "%s, %s. %s" % [hour_word(tick).capitalize(), date, room]


func horizon_prompt_for(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"visible": false, "pillar_id": "", "eyebrow": "", "title": "", "text": "", "completed_count": 0, "total_count": 5}
	_slots[slot]["horizon_prompt"] = _build_horizon_prompt(_slots[slot])      # the hour has moved on since it was built
	return (_slots[slot]["horizon_prompt"] as Dictionary).duplicate(true)


func distinct_quirk_speakers(slot: int) -> Array:
	if not _slots.has(slot):
		return []
	return (_slots[slot]["distinct_quirk_ids"] as Array).duplicate()


func is_arrival_active(slot: int) -> bool:
	return _slots.has(slot) and bool(_slots[slot]["arrival_active"])


func slot_summary(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


## Lossless canonical state export (JSON-safe $i64 encoding; ZERO var_to_bytes / store_var).
func export_state_dict() -> Dictionary:
	var slots_out := {}
	for s: int in slot_ids():
		slots_out[str(s)] = (_slots[s] as Dictionary).duplicate(true)
	var raw := {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"slots": slots_out,
	}
	return DeterministicRng.encode_json_safe(raw, true) as Dictionary


## Lossless canonical state import restoring exact 64-bit person/situation/secret IDs and per-slot state.
## Accepts both $i64-encoded Dictionaries (from export_state_dict / JSON.parse_string) and already-decoded
## Dictionaries (from RealmRng.parse_json_safe).
func import_state_dict(d: Dictionary) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "opening director state must be a Dictionary"}
	var dec: Dictionary = _decode_i64_tolerant(d)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": String(dec.get("error", "failed to decode opening director state"))}
	var data: Dictionary = dec["value"]
	if int(data.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported opening director schema_version"}
	world_seed = int(data.get("world_seed", world_seed))
	var slots_in: Variant = data.get("slots", {})
	if not (slots_in is Dictionary):
		return {"ok": false, "error": "opening director slots must be a Dictionary"}
	_slots.clear()
	for k in (slots_in as Dictionary).keys():
		var si := int(String(k))
		var row: Dictionary = ((slots_in as Dictionary)[k] as Dictionary).duplicate(true)
		row["slot"] = si
		_slots[si] = row
	return {"ok": true, "error": ""}


static func _decode_i64_tolerant(v: Variant, depth: int = 0) -> Dictionary:
	if depth > 64:
		return {"ok": false, "value": null, "error": "nesting depth exceeded"}
	if v == null or v is bool or v is int or v is float or v is String:
		return {"ok": true, "value": v, "error": ""}
	if v is StringName:
		return {"ok": true, "value": String(v), "error": ""}
	if v is Array:
		var out_a: Array = []
		for item in (v as Array):
			var r := _decode_i64_tolerant(item, depth + 1)
			if not bool(r["ok"]):
				return r
			out_a.append(r["value"])
		return {"ok": true, "value": out_a, "error": ""}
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
	return {"ok": false, "value": null, "error": "unsupported value type %s" % type_string(typeof(v))}


## Deterministic SHA-256 digest of all per-slot arrival state.
func state_digest() -> String:
	return DeterministicRng.hash_variant(export_state_dict())
