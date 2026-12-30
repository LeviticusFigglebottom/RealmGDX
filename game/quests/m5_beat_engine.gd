class_name M5BeatEngine
extends RefCounted
## M5 Multi-Beat & Multi-Resolution Quest State Machine (integrated into game/).
## Materializes ALL 12 Core v1 Situation Kinds (+ fire & opportunity) and ALL 40 Beat Templates
## (31 story + 9 dark) with 100% diegetic fantasy prose, visible clock ladders, complications,
## multi-branch resolution paths (diplomatic, violent, dark/deceptive, lawful + organic MOOT),
## deterministic SHA-256 branch hashes, terminal-state immutability, and lossless `$i64` SaveGame persistence.
## ZERO unseeded RNG (SplitMix64 via canonical RealmRng); ZERO player singletons.

const _Catalog = preload("res://quests/m5_quest_catalog.gd")
const _Rng = preload("res://core/rng.gd")
const _TextFormat = preload("res://core/chronicle_format.gd")
const _QuestNames = preload("res://quests/quest_names.gd")  # tavern/rival/given names: theme data
const _ThemeData = preload("res://themes/theme_data.gd")

const SCHEMA_VERSION := 1
const TICKS_PER_DAY := _TextFormat.TICKS_PER_DAY
const TICKS_PER_YEAR := _TextFormat.TICKS_PER_YEAR

## Resolution branch definitions per Situation kind (3+ categories each: diplomatic, violent, dark/deceptive,
## lawful/expose) are theme data: data/themes/<theme>/quests/resolution_branches.json ("kinds"), read through
## ThemeData. Rows keep their order, so seeded picks are unchanged.
const RESOLUTION_BRANCHES_REL := "quests/resolution_branches.json"

var catalog: _Catalog
var world_seed: int = 1
var clock_speed: float = 1.0
var twist_rate: float = 0.35
var dark_events_knob: float = 1.0
var gore_tier: String = "low"
var complication_rate: float = 1.0

var _quests: Dictionary = {}  # quest_id: String -> Quest Dictionary


func _init(quest_catalog: _Catalog = null, seed_val: int = 1) -> void:
	catalog = quest_catalog if quest_catalog != null else _Catalog.new()
	if not catalog.loaded:
		catalog.load_all()
	world_seed = seed_val
	clock_speed = float(catalog.get_knob_default("quests.clock_speed", 1.0))
	twist_rate = float(catalog.get_knob_default("quests.twist_rate", 0.3))
	dark_events_knob = float(catalog.get_knob_default("content.dark_events", 1.0))
	gore_tier = String(catalog.get_knob_default("content.gore", "low"))
	complication_rate = float(catalog.get_knob_default("quests.complication_rate", 1.0))


func save_chunk_tag() -> String:
	return "QDIR"


func save_shared_dict() -> Dictionary:
	return to_save_dict()


func load_shared_dict(d: Variant) -> Dictionary:
	return from_save_dict_checked(d)


static func _is_finite_num(v: Variant) -> bool:
	if (v is int or v is float) and not (v is bool):
		var fv := float(v)
		return is_finite(fv)
	return false


static func _is_valid_int(v: Variant) -> bool:
	if v is int and not (v is bool):
		return true
	if v is float:
		var fv := float(v)
		return is_finite(fv) and absf(fv) <= float(_Rng.MAX_JSON_SAFE_INT) and fv == floor(fv)
	return false


static func _parse_int64(v: Variant) -> Dictionary:
	if v is int and not (v is bool):
		return {"ok": true, "value": int(v)}
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 1 and d.has(_Rng.I64_TAG):
			return _Rng.from_hex64(d[_Rng.I64_TAG], false)
		return {"ok": false, "value": 0}
	if v is float:
		var fv := float(v)
		if is_finite(fv) and absf(fv) <= float(_Rng.MAX_JSON_SAFE_INT) and fv == floor(fv):
			return {"ok": true, "value": int(fv)}
		return {"ok": false, "value": 0}
	return {"ok": false, "value": 0}


func validate_knobs(cfg: Dictionary) -> Dictionary:
	var out := {
		"ok": true,
		"error": "",
		"clock_speed": clock_speed,
		"twist_rate": twist_rate,
		"dark_events": dark_events_knob,
		"gore_tier": gore_tier,
		"complication_rate": complication_rate,
	}
	if cfg.has("clock_speed"):
		var raw_cs: Variant = cfg["clock_speed"]
		if not _is_finite_num(raw_cs):
			return {"ok": false, "error": "invalid clock_speed"}
		var cs := float(raw_cs)
		if cs <= 0.0 or cs > 10.0:
			return {"ok": false, "error": "invalid clock_speed"}
		out["clock_speed"] = cs
	if cfg.has("twist_rate"):
		var raw_tr: Variant = cfg["twist_rate"]
		if not _is_finite_num(raw_tr):
			return {"ok": false, "error": "invalid twist_rate"}
		var tr := float(raw_tr)
		if tr < 0.0 or tr > 1.0:
			return {"ok": false, "error": "invalid twist_rate"}
		out["twist_rate"] = tr
	if cfg.has("dark_events"):
		var raw_dk: Variant = cfg["dark_events"]
		if not _is_finite_num(raw_dk):
			return {"ok": false, "error": "invalid dark_events"}
		var dk := float(raw_dk)
		if dk < 0.0 or dk > 3.0:
			return {"ok": false, "error": "invalid dark_events"}
		out["dark_events"] = dk
	if cfg.has("gore_tier"):
		var raw_gt: Variant = cfg["gore_tier"]
		if not (raw_gt is String):
			return {"ok": false, "error": "invalid gore_tier"}
		var gt := String(raw_gt)
		if not (gt in ["off", "low", "full"]):
			return {"ok": false, "error": "invalid gore_tier: %s" % gt}
		out["gore_tier"] = gt
	if cfg.has("complication_rate"):
		var raw_cr: Variant = cfg["complication_rate"]
		if not _is_finite_num(raw_cr):
			return {"ok": false, "error": "invalid complication_rate"}
		var cr := float(raw_cr)
		if cr < 0.0 or cr > 2.0:
			return {"ok": false, "error": "invalid complication_rate"}
		out["complication_rate"] = cr
	return out


func configure_knobs(cfg: Dictionary) -> Dictionary:
	var v := validate_knobs(cfg)
	if not bool(v["ok"]):
		return {"ok": false, "error": String(v["error"])}
	clock_speed = float(v["clock_speed"])
	twist_rate = float(v["twist_rate"])
	dark_events_knob = float(v["dark_events"])
	gore_tier = String(v["gore_tier"])
	complication_rate = float(v["complication_rate"])
	return {"ok": true, "error": ""}


## Materializes a Situation into a full playable multi-beat, multi-resolution M5 Quest.
func materialize_quest(sit: Dictionary, world_ctx: Dictionary, current_tick: int, options: Dictionary = {}) -> Dictionary:
	var sit_kind := String(sit.get("kind_token", ""))
	if not catalog.has_situation_kind(sit_kind):
		return {}

	var sk := catalog.get_situation_kind(sit_kind)
	var bundle := catalog.get_quest_text_bundle(sit_kind)
	var ts := catalog.get_situation_text(sit_kind)
	if sk.is_empty() or bundle.is_empty():
		return {}

	var raw_sid: Variant = sit.get("id", 0)
	if not _is_valid_int(raw_sid):
		return {}
	var sid := int(raw_sid)
	if sid <= 0:
		return {}
	var qid := "q_%d" % sid
	var qkind_id := String(bundle["quest_kind"])
	var raw_place: Variant = sit.get("place", 0)
	var place_id := int(raw_place) if _is_valid_int(raw_place) else 0
	var state_tok := String(sit.get("state_token", "open"))
	if not (state_tok in ["open", "active", "resolved", "moot", "failed"]):
		return {}
	var quest_state := "active" if state_tok == "open" else state_tok

	if sit.has("stakes"):
		var raw_stakes: Variant = sit["stakes"]
		if not _is_finite_num(raw_stakes) or float(raw_stakes) < 0.0:
			return {}

	var setl_names: Dictionary = world_ctx.get("settlement_names", {}) if world_ctx.get("settlement_names") is Dictionary else {}
	var notable_by_id: Dictionary = world_ctx.get("notables_by_id", {}) if world_ctx.get("notables_by_id") is Dictionary else {}
	var notables_by_setl: Dictionary = world_ctx.get("notables_by_settlement", {}) if world_ctx.get("notables_by_settlement") is Dictionary else {}
	var place_name := String(setl_names.get(place_id, String(sit.get("place_name", "Oakhaven"))))
	var other_town := _pick_other_settlement(setl_names, place_id, sid)

	# 1. Select Frame Template (QST_Beat) + Optional Compatible Twist (QST_Twist)
	var recent_templates: Array = options.get("recent_templates", []) if options.get("recent_templates") is Array else []
	var forced_tpl := String(options.get("forced_template_id", ""))
	var frame_id := ""
	var twist_id := String(options.get("forced_twist_id", ""))
	var is_dark := false

	if not forced_tpl.is_empty():
		if not catalog.all_templates.has(forced_tpl):
			return {}
		frame_id = forced_tpl
		is_dark = bool((catalog.all_templates[forced_tpl] as Dictionary).get("_is_dark", false))
	else:
		frame_id = _select_frame_template(sit_kind, sid, current_tick, recent_templates)
		if frame_id.is_empty():
			return {}
		is_dark = bool((catalog.all_templates[frame_id] as Dictionary).get("_is_dark", false))

	if twist_id.is_empty():
		twist_id = _select_twist_template(sit_kind, frame_id, sid, current_tick, recent_templates)
	elif not catalog.all_templates.has(twist_id) or twist_id == frame_id:
		return {}

	if not twist_id.is_empty() and bool((catalog.all_templates[twist_id] as Dictionary).get("_is_dark", false)):
		is_dark = true

	var frame_tpl := catalog.get_template(frame_id)
	var twist_tpl := catalog.get_template(twist_id) if not twist_id.is_empty() else {}

	# 2. Clock computation from clocks.json + situation_kinds.json + template clock_override
	var ladder_id := catalog.get_clock_ladder_id(sit_kind)
	var base_days_arr: Array = sk.get("base_days", [6, 10])
	if frame_tpl.has("clock_override") and frame_tpl["clock_override"] is Dictionary:
		var cov: Dictionary = frame_tpl["clock_override"]
		if cov.has("ladder"):
			ladder_id = String(cov["ladder"])
		if cov.has("base_days") and cov["base_days"] is Array:
			base_days_arr = cov["base_days"]
	var ladder_def := catalog.get_clock_ladder(ladder_id)
	var b_lo := float(base_days_arr[0]) if base_days_arr.size() >= 1 else 6.0
	var b_hi := float(base_days_arr[1]) if base_days_arr.size() >= 2 else b_lo + 4.0
	var base_days := b_lo + _Rng.draw_float01(world_seed, sid, _Rng.STREAM_QST_MOOT, current_tick, 0) * maxf(0.5, b_hi - b_lo)
	var jitter := 1.0 + _Rng.draw_bell(world_seed, sid, _Rng.STREAM_QST_MOOT, current_tick, 0.10, 1)
	var eff_days := maxf(1.0, (base_days * jitter) / maxf(0.25, clock_speed))
	var created_tick := int(sit.get("created", current_tick))
	var total_ticks := maxi(TICKS_PER_DAY, int(round(eff_days * float(TICKS_PER_DAY))))
	var due_tick := int(sit.get("due", created_tick + total_ticks))
	if due_tick <= created_tick:
		due_tick = created_tick + total_ticks
	total_ticks = maxi(TICKS_PER_DAY, due_tick - created_tick)
	var ticks_remaining := maxi(0, due_tick - current_tick)
	var days_remaining := (ticks_remaining + TICKS_PER_DAY - 1) / TICKS_PER_DAY if ticks_remaining > 0 else 0
	var elapsed_ticks := clampi(current_tick - created_tick, 0, total_ticks)
	var progress := snappedf(clampf(float(elapsed_ticks) / float(total_ticks), 0.0, 1.0), 0.0001)
	if quest_state != "active":
		ticks_remaining = 0
		days_remaining = 0
		progress = 1.0
	var stage_tok := _stage_for_progress(ladder_def, progress, String(sit.get("clock_stage_token", "")))
	var stakes := snappedf(clampf(float(sit.get("stakes", 0.5)), 0.1, 1.0), 0.0001)
	var urgency := _compute_urgency(stakes, stage_tok, float(elapsed_ticks) / float(TICKS_PER_DAY))
	var urgency_tier := compute_urgency_tier(quest_state, stage_tok, ticks_remaining, days_remaining, progress, urgency)

	var clock_info := {
		"clock_kind": ladder_id,
		"stage": stage_tok,
		"progress": progress,
		"ticks_remaining": ticks_remaining,
		"days_remaining": days_remaining,
		"total_ticks": total_ticks,
		"elapsed_ticks": elapsed_ticks,
		"created_tick": created_tick,
		"due_tick": due_tick,
		"due_day_label": _TextFormat.format_calendar_tick(due_tick),
		"strikes": int(sit.get("strikes", 0)),
		"max_strikes": int(ladder_def.get("max_strikes", 3)),
		"stakes": stakes,
		"urgency": urgency,
		"urgency_tier": urgency_tier,
	}

	# 3. Resolve actors & build complete 55-token binding table
	var bindings := _build_bindings(sit, sit_kind, place_id, place_name, other_town, current_tick, due_tick, days_remaining, stage_tok, urgency, notable_by_id, notables_by_setl)
	var giver_name := String(bindings["giver"])
	var subj0 := String(bindings["subject0"])
	var subj1 := String(bindings["subject1"])

	# 4. Render core surfaces
	var titles_arr: Array = bundle.get("titles", [qkind_id])
	var title_raw := String(_Rng.pick_from(titles_arr, world_seed, sid, _Rng.STREAM_QST_BEAT, 11, 0))
	var title_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(title_raw, bindings)["text"]))

	var obj_raw := String(bundle.get("objective", ""))
	var chosen_ov := ""
	var obj_vars: Variant = bundle.get("objective_variants", {})
	if obj_raw.is_empty() and obj_vars is Dictionary and not (obj_vars as Dictionary).is_empty():
		var okeys := (obj_vars as Dictionary).keys()
		okeys.sort()
		chosen_ov = String(_Rng.pick_from(okeys, world_seed, sid, _Rng.STREAM_QST_BEAT, 12, 0))
		obj_raw = String((obj_vars as Dictionary)[chosen_ov])
	var obj_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(obj_raw, bindings)["text"]))
	if qkind_id == "end_feud":
		if chosen_ov == "win_for_A":
			obj_txt = _match_possessive_pronoun(obj_txt, subj0)
		elif chosen_ov == "win_for_B":
			obj_txt = _match_possessive_pronoun(obj_txt, subj1)
	bindings["objective"] = obj_txt

	var stances_map: Dictionary = catalog.text_kinds.get("stances", {}) if catalog.text_kinds.get("stances") is Dictionary else {}
	var stance_key := _stance_for_stage(stage_tok, quest_state)
	var stance_pool: Array = stances_map.get(stance_key, ["If you've a moment, there's a thing that wants doing."])
	var stance_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(stance_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 13, 0)), bindings)["text"]))

	var offers_map: Dictionary = bundle.get("offers", {}) if bundle.get("offers") is Dictionary else {}
	var offer_keys := offers_map.keys()
	offer_keys.sort()
	var offer_voice := String(_Rng.pick_from(offer_keys, world_seed, sid, _Rng.STREAM_QST_BEAT, 14, 0)) if not offer_keys.is_empty() else "duty"
	var offer_pool: Array = offers_map.get(offer_voice, ["There is urgent trouble in #place# that needs a steady hand."])
	var offer_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(offer_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 15, 0)), bindings)["text"]))
	bindings["giver_quote"] = offer_txt

	var thanks_pool: Array = bundle.get("thanks", ["You have our thanks in #place#."])
	var thanks_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(thanks_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 16, 0)), bindings)["text"]))
	var moot_pool: Array = bundle.get("moot", ["Someone else settled the trouble in #place#."])
	var moot_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(moot_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 17, 0)), bindings)["text"]))
	bindings["outcome_line"] = thanks_txt
	bindings["moot_line"] = moot_txt
	bindings["fail_line"] = "The deadline passed in %s." % place_name

	var rumour_map: Dictionary = ts.get("rumour", {}) if ts.get("rumour") is Dictionary else {}
	var rumour_tier := "high" if urgency_tier in ["critical", "expired"] else ("mid" if urgency_tier == "pressing" else ("whisper" if stage_tok == "hidden" and rumour_map.has("whisper") else "low"))
	var rumour_pool: Array = rumour_map.get(rumour_tier, rumour_map.get("low", rumour_map.get("whisper", ["Word travels fast through #place#."])))
	var rumour_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(rumour_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 18, 0)), bindings)["text"]))
	var bark_pool: Array = ts.get("bark", ["Times are restless around #place#."])
	var bark_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(bark_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 19, 0)), bindings)["text"]))

	var notice_txt := ""
	if ts.has("notice") and ts["notice"] is Array and not (ts["notice"] as Array).is_empty():
		notice_txt = _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(ts["notice"], world_seed, sid, _Rng.STREAM_QST_BEAT, 20, 0)), bindings)["text"]))
	elif ts.has("proclamation") and ts["proclamation"] is Array and not (ts["proclamation"] as Array).is_empty():
		notice_txt = _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(ts["proclamation"], world_seed, sid, _Rng.STREAM_QST_BEAT, 21, 0)), bindings)["text"]))

	var jmap: Dictionary = catalog.text_kinds.get("journal", {}) if catalog.text_kinds.get("journal") is Dictionary else {}
	var j_full := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(jmap.get("hint_full", "#objective# (#place#)")), bindings)["text"]))
	var j_light := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(jmap.get("hint_light", "#objective# (#place#)")), bindings)["text"]))
	var j_none := String(_Catalog.render_text(String(jmap.get("hint_none", "\"#giver_quote#\"")), bindings)["text"])

	# 5. Materialize ordered multi-beat state list (Frame beats + optional Twist beats)
	var beats: Array[Dictionary] = []
	var beat_cursor := 0
	for b in frame_tpl.get("beats", []):
		if not (b is Dictionary):
			continue
		var bid := String(b.get("id", "beat_%d" % beat_cursor))
		var pick_idx := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_BEAT, 100 + beat_cursor, 0, 0, 999)
		var raw_line := catalog.get_template_beat_line(frame_id, bid, gore_tier, pick_idx)
		var rendered := _TextFormat.capitalize_sentences(String(_Catalog.render_text(raw_line, bindings)["text"]))
		beats.append({
			"beat_idx": beat_cursor,
			"template_id": frame_id,
			"is_twist": false,
			"id": bid,
			"trigger": String(b.get("trigger", "open")),
			"text": rendered,
			"status": "active" if beat_cursor == 0 and quest_state == "active" else "pending",
			"surfaced_tick": current_tick if beat_cursor == 0 else -1,
		})
		beat_cursor += 1

	if not twist_tpl.is_empty():
		for b in twist_tpl.get("beats", []):
			if not (b is Dictionary):
				continue
			var bid := String(b.get("id", "twist_%d" % beat_cursor))
			var pick_idx := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_TWIST, 200 + beat_cursor, 0, 0, 999)
			var raw_line := catalog.get_template_beat_line(twist_id, bid, gore_tier, pick_idx)
			var rendered := _TextFormat.capitalize_sentences(String(_Catalog.render_text(raw_line, bindings)["text"]))
			beats.append({
				"beat_idx": beat_cursor,
				"template_id": twist_id,
				"is_twist": true,
				"id": bid,
				"trigger": String(b.get("trigger", "boil")),
				"text": rendered,
				"status": "pending",
				"surfaced_tick": -1,
			})
			beat_cursor += 1

	# 6. Materialize Complications with 100% diegetic prose
	var sk_comps: Array = sk.get("complications", [])
	var complications: Array[Dictionary] = []
	var active_complication: Dictionary = {}
	var midpoint_crossed := (progress >= 0.40) or (stage_tok in ["boil", "crisis", "due", "strike"]) or (int(clock_info["strikes"]) >= 1)
	if not sk_comps.is_empty():
		var chosen_idx := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_COMPLICATION, 300, 0, 0, sk_comps.size() - 1)
		for ci in sk_comps.size():
			var comp_def: Dictionary = sk_comps[ci]
			var comp_kind := String(comp_def.get("kind", ""))
			var comp_when := String(comp_def.get("when", "boil"))
			var comp_key := "%s:%s" % [sit_kind, comp_kind]
			var comp_title := String(_Catalog.COMPLICATION_TITLES.get(comp_key, comp_kind.replace("_", " ").capitalize()))
			var comp_raw := String(_Catalog.COMPLICATION_PROSE.get(comp_key, "Fresh trouble stirs in #place# as tensions rise."))
			var comp_rendered := _TextFormat.capitalize_sentences(String(_Catalog.render_text(comp_raw, bindings)["text"]))
			var comp_active := midpoint_crossed and (ci == chosen_idx) and (complication_rate > 0.0)
			var comp_entry := {
				"id": "%s_%s_%d" % [sit_kind, comp_kind, ci],
				"kind": comp_kind,
				"trigger_stage": comp_when,
				"active": comp_active,
				"title": comp_title,
				"summary": comp_rendered,
				"surfaced_tick": current_tick if comp_active else -1,
			}
			complications.append(comp_entry)
			if comp_active:
				active_complication = comp_entry.duplicate(true)

	# 7. Materialize Multi-Branch Resolution Options
	var res_options := _build_resolution_options(sit_kind, sid, bindings, bundle)
	var job_source := String(options.get("job_source", _pick_job_source(sit_kind, is_dark, sid)))

	var quest := {
		"quest_id": qid,
		"situation_id": sid,
		"situation_kind": sit_kind,
		"quest_kind": qkind_id,
		"state": quest_state,
		"settlement_id": place_id,
		"settlement_name": place_name,
		"giver_name": giver_name,
		"giver_voice": offer_voice,
		"job_source": job_source,
		"frame_template_id": frame_id,
		"twist_template_id": twist_id,
		"is_dark": is_dark,
		"gore_tier": gore_tier,
		"clock": clock_info,
		"beats": beats,
		"current_beat_idx": 0,
		"beats_completed": 0,
		"complications": complications,
		"active_complication": active_complication,
		"resolution_options": res_options,
		"resolution": {},
		"surfaces": {
			"title": title_txt,
			"objective": obj_txt,
			"giver_stance": stance_txt,
			"giver_offer": offer_txt,
			"giver_thanks": thanks_txt,
			"giver_moot": moot_txt,
			"ambient_rumour": rumour_txt,
			"ambient_bark": bark_txt,
			"notice": notice_txt,
			"journal_full": j_full,
			"journal_light": j_light,
			"journal_none": j_none,
		},
		"player_linked": false,
		"resolved_by_slot": -1,
		"moot_cause": "",
		"materialized_tick": current_tick,
		"closed_tick": -1,
		"branch_hash": "",
	}
	quest["branch_hash"] = compute_branch_hash(quest)

	if bool(options.get("register", true)):
		_quests[qid] = quest
	return quest.duplicate(true)


## Advances the current beat of an active quest for `player_slot`, surfacing the next beat and
## triggering complications once the quest reaches midpoint.
func advance_beat(quest_id: String, player_slot: int, current_tick: int) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "invalid negative player_slot %d" % player_slot}
	if not _quests.has(quest_id):
		return {"ok": false, "error": "unknown quest_id %s" % quest_id}
	var q: Dictionary = _quests[quest_id]
	if String(q.get("state", "")) != "active":
		return {"ok": false, "error": "quest %s is already terminal (%s)" % [quest_id, String(q.get("state", ""))]}

	var beats: Array = q.get("beats", [])
	var idx := int(q.get("current_beat_idx", 0))
	if idx < 0 or idx >= beats.size():
		return {"ok": false, "error": "all beats already completed or invalid beat index for %s" % quest_id}

	var cur_beat: Dictionary = beats[idx]
	cur_beat["status"] = "completed"
	if int(cur_beat.get("surfaced_tick", -1)) < 0:
		cur_beat["surfaced_tick"] = current_tick
	beats[idx] = cur_beat

	q["beats_completed"] = int(q.get("beats_completed", 0)) + 1
	var next_idx := idx + 1
	q["current_beat_idx"] = next_idx
	if next_idx < beats.size():
		var nb: Dictionary = beats[next_idx]
		nb["status"] = "active"
		nb["surfaced_tick"] = current_tick
		beats[next_idx] = nb

	var had_comp := not (q.get("active_complication", {}) as Dictionary).is_empty()
	if q["beats_completed"] >= 1 and not had_comp and complication_rate > 0.0:
		_trigger_complication_if_ready(q, current_tick, true)
	var comp_activated := (not had_comp) and not (q.get("active_complication", {}) as Dictionary).is_empty()

	q["beats"] = beats
	q["branch_hash"] = compute_branch_hash(q)
	_quests[quest_id] = q
	return {
		"ok": true,
		"quest_id": quest_id,
		"completed_beat_id": String(cur_beat.get("id", "")),
		"beats_completed": int(q["beats_completed"]),
		"total_beats": beats.size(),
		"complication_activated": comp_activated,
		"active_complication": (q["active_complication"] as Dictionary).duplicate(true),
		"branch_hash": String(q["branch_hash"]),
	}


## Resolves an active quest down one of its explicit resolution branches for `player_slot`.
## Terminal states are strictly immutable: subsequent resolve/advance/moot calls fail cleanly!
func resolve_quest(quest_id: String, player_slot: int, choice_id: String, current_tick: int) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "invalid negative player_slot %d" % player_slot}
	if not _quests.has(quest_id):
		return {"ok": false, "error": "unknown quest_id %s" % quest_id}
	var q: Dictionary = _quests[quest_id]
	if String(q.get("state", "")) != "active":
		return {"ok": false, "error": "quest %s is already terminal (%s)" % [quest_id, String(q.get("state", ""))]}

	var chosen: Dictionary = {}
	for opt_v in q.get("resolution_options", []):
		if opt_v is Dictionary and String((opt_v as Dictionary).get("choice_id", "")) == choice_id:
			chosen = opt_v
			break
	if chosen.is_empty():
		return {"ok": false, "error": "invalid resolution choice '%s' for quest %s" % [choice_id, quest_id]}

	var beats: Array = q.get("beats", [])
	for bi in beats.size():
		var bd: Dictionary = beats[bi]
		if String(bd.get("status", "")) == "active":
			bd["status"] = "completed"
			q["beats_completed"] = int(q.get("beats_completed", 0)) + 1
		elif String(bd.get("status", "")) == "pending":
			bd["status"] = "skipped"
		beats[bi] = bd
	q["beats"] = beats

	var clock: Dictionary = q["clock"]
	clock["ticks_remaining"] = 0
	clock["days_remaining"] = 0
	clock["progress"] = 1.0
	clock["urgency_tier"] = "expired"
	q["clock"] = clock

	var res_payload := {
		"outcome_id": String(chosen["consequence_id"]),
		"choice_id": choice_id,
		"approach_id": String(chosen["approach_id"]),
		"category": String(chosen["category"]),
		"label": String(chosen["label"]),
		"deed_kind": String(chosen["deed_kind"]),
		"resolved_by_slot": player_slot,
		"resolved_tick": current_tick,
		"coin_reward": int(chosen["coin_reward"]),
		"fame_delta": float(chosen["fame_delta"]),
		"infamy_delta": float(chosen["infamy_delta"]),
		"reputation_delta": int(chosen["reputation_delta"]),
		"chronicle_line": String(chosen["chronicle_line"]),
		"worldline_hook": String(chosen["worldline_hook"]),
		"callback_days": int(chosen["callback_days"]),
		"callback_summary": String(chosen["callback_summary"]),
	}

	q["state"] = "resolved"
	q["player_linked"] = true
	q["resolved_by_slot"] = player_slot
	q["closed_tick"] = current_tick
	q["resolution"] = res_payload
	q["branch_hash"] = compute_branch_hash(q)
	res_payload["branch_hash"] = String(q["branch_hash"])
	q["resolution"] = res_payload
	_quests[quest_id] = q

	return {
		"ok": true,
		"quest_id": quest_id,
		"state": "resolved",
		"resolution": res_payload.duplicate(true),
		"branch_hash": String(q["branch_hash"]),
	}


## Organically closes an active quest as MOOT (resolved by the living world or another actor).
func resolve_moot(quest_id: String, solver_label: String, cause_summary: String, current_tick: int, resolved_by_slot: int = -1) -> Dictionary:
	if not _quests.has(quest_id):
		return {"ok": false, "error": "unknown quest_id %s" % quest_id}
	var q: Dictionary = _quests[quest_id]
	if String(q.get("state", "")) != "active":
		return {"ok": false, "error": "quest %s is already terminal (%s)" % [quest_id, String(q.get("state", ""))]}

	var clean_solver := solver_label if not solver_label.strip_edges().is_empty() else "the local watch"
	var clean_cause := cause_summary if not cause_summary.strip_edges().is_empty() else "%s settled the matter in %s before you arrived." % [clean_solver, String(q.get("settlement_name", "town"))]
	clean_cause = _TextFormat.capitalize_sentences(clean_cause)

	var clock: Dictionary = q["clock"]
	clock["ticks_remaining"] = 0
	clock["days_remaining"] = 0
	clock["progress"] = 1.0
	clock["urgency_tier"] = "expired"
	q["clock"] = clock

	var res_payload := {
		"outcome_id": "generic.moot",
		"choice_id": "moot",
		"approach_id": "world_moot",
		"category": "moot",
		"label": "Resolved Without Player (Moot)",
		"deed_kind": "SituationClosed",
		"resolved_by_slot": resolved_by_slot,
		"resolved_tick": current_tick,
		"coin_reward": 0,
		"fame_delta": 0.0,
		"infamy_delta": 0.0,
		"reputation_delta": 0,
		"chronicle_line": String((q.get("surfaces", {}) as Dictionary).get("giver_moot", clean_cause)),
		"worldline_hook": clean_cause,
		"callback_days": 5,
		"callback_summary": String(beat_prose().get("callback_summary", "%s: %s")) % [String(q.get("settlement_name", "town")), clean_solver],
	}

	q["state"] = "moot"
	q["player_linked"] = false
	q["resolved_by_slot"] = resolved_by_slot
	q["closed_tick"] = current_tick
	q["moot_cause"] = clean_cause
	q["resolution"] = res_payload
	q["branch_hash"] = compute_branch_hash(q)
	res_payload["branch_hash"] = String(q["branch_hash"])
	q["resolution"] = res_payload
	_quests[quest_id] = q

	return {
		"ok": true,
		"quest_id": quest_id,
		"state": "moot",
		"moot_cause": clean_cause,
		"resolution": res_payload.duplicate(true),
		"branch_hash": String(q["branch_hash"]),
	}


## Advances an active quest's visible clock ladder to `current_tick`, surfacing complications and
## expiring / organically mooting when the due tick is reached.
func tick_quest(quest_id: String, current_tick: int, world_stress: float = 0.0, moot_enabled: bool = true) -> Dictionary:
	if not is_finite(world_stress) or world_stress < 0.0:
		return {"ok": false, "transition": "", "error": "invalid world_stress"}
	if not _quests.has(quest_id):
		return {"ok": false, "transition": ""}
	var q: Dictionary = _quests[quest_id]
	if String(q.get("state", "")) != "active":
		return {"ok": true, "transition": "", "prev_stage": "", "stage": "", "stage_changed": false}

	var clock: Dictionary = q["clock"]
	var prev_stage := String(clock.get("stage", "simmer"))
	var created_tick := int(clock.get("created_tick", 0))
	var due_tick := int(clock.get("due_tick", created_tick + TICKS_PER_DAY))
	var total_ticks := maxi(TICKS_PER_DAY, due_tick - created_tick)
	var ticks_remaining := maxi(0, due_tick - current_tick)
	var days_remaining := (ticks_remaining + TICKS_PER_DAY - 1) / TICKS_PER_DAY if ticks_remaining > 0 else 0
	var elapsed := clampi(current_tick - created_tick, 0, total_ticks)
	var progress := snappedf(clampf(float(elapsed) / float(total_ticks), 0.0, 1.0), 0.0001)
	var ladder_id := String(clock.get("clock_kind", "standard"))
	var ladder_def := catalog.get_clock_ladder(ladder_id)
	var stage_tok := _stage_for_progress(ladder_def, progress, "")

	clock["ticks_remaining"] = ticks_remaining
	clock["days_remaining"] = days_remaining
	clock["elapsed_ticks"] = elapsed
	clock["progress"] = progress
	clock["stage"] = stage_tok
	clock["urgency"] = _compute_urgency(float(clock.get("stakes", 0.5)) + clampf(world_stress * 0.25, 0.0, 0.35), stage_tok, float(elapsed) / float(TICKS_PER_DAY))
	clock["urgency_tier"] = compute_urgency_tier("active", stage_tok, ticks_remaining, days_remaining, progress, float(clock["urgency"]))
	q["clock"] = clock

	if (progress >= 0.40 or stage_tok in ["boil", "crisis", "strike"]) and (q.get("active_complication", {}) as Dictionary).is_empty() and complication_rate > 0.0:
		_trigger_complication_if_ready(q, current_tick, false)

	if ticks_remaining <= 0:
		if ladder_id == "recurring" and int(clock.get("strikes", 0)) + 1 < int(clock.get("max_strikes", 3)):
			clock["strikes"] = int(clock.get("strikes", 0)) + 1
			clock["stakes"] = snappedf(clampf(float(clock.get("stakes", 0.5)) + 0.15, 0.1, 1.0), 0.0001)
			clock["created_tick"] = current_tick
			clock["due_tick"] = current_tick + total_ticks
			clock["ticks_remaining"] = total_ticks
			clock["days_remaining"] = (total_ticks + TICKS_PER_DAY - 1) / TICKS_PER_DAY
			clock["progress"] = 0.0
			clock["stage"] = "simmer"
			clock["urgency_tier"] = "pressing"
			q["clock"] = clock
			q["branch_hash"] = compute_branch_hash(q)
			_quests[quest_id] = q
			return {"ok": true, "transition": "strike", "prev_stage": prev_stage, "stage": "strike", "stage_changed": true}

		var sid := int(q.get("situation_id", 0))
		if moot_enabled and _Rng.draw_chance(world_seed, sid, _Rng.STREAM_QST_MOOT, current_tick, 9, 0.55):
			var solver := String(_Rng.pick_from(_prose_list("moot_solvers", ["a neighbour"]), world_seed, sid, _Rng.STREAM_QST_MOOT, current_tick, 10))
			var mres := resolve_moot(quest_id, solver, "%s resolved the trouble in %s on their own." % [solver, String(q.get("settlement_name", "town"))], current_tick)
			return {"ok": bool(mres["ok"]), "transition": "moot", "prev_stage": prev_stage, "stage": "closed", "stage_changed": true}
		else:
			q["state"] = "failed"
			q["closed_tick"] = current_tick
			clock["urgency_tier"] = "expired"
			q["clock"] = clock
			q["resolution"] = {
				"outcome_id": "expired",
				"choice_id": "expired",
				"approach_id": "none",
				"category": "expired",
				"label": "Deadline Passed",
				"deed_kind": "SituationClosed",
				"resolved_by_slot": -1,
				"resolved_tick": current_tick,
				"coin_reward": 0,
				"fame_delta": 0.0,
				"infamy_delta": 0.0,
				"reputation_delta": -5,
				"chronicle_line": "The deadline passed in %s before anyone intervened." % String(q.get("settlement_name", "town")),
				"worldline_hook": "Unchecked events ran their course in %s." % String(q.get("settlement_name", "town")),
				"callback_days": 0,
				"callback_summary": "",
			}
			q["branch_hash"] = compute_branch_hash(q)
			_quests[quest_id] = q
			return {"ok": true, "transition": "failed", "prev_stage": prev_stage, "stage": "due", "stage_changed": true}

	q["branch_hash"] = compute_branch_hash(q)
	_quests[quest_id] = q
	return {"ok": true, "transition": "", "prev_stage": prev_stage, "stage": stage_tok, "stage_changed": stage_tok != prev_stage}


func get_quest(quest_id: String) -> Dictionary:
	return (_quests[quest_id] as Dictionary).duplicate(true) if _quests.has(quest_id) else {}


func get_all_quests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids := _quests.keys()
	ids.sort()
	for qid in ids:
		out.append((_quests[qid] as Dictionary).duplicate(true))
	return out


func get_quests_by_state(state: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids := _quests.keys()
	ids.sort()
	for qid in ids:
		var q: Dictionary = _quests[qid]
		if String(q.get("state", "")) == state:
			out.append(q.duplicate(true))
	return out


## Canonical SHA-256 branch hash via RealmRng.hash_variant (lossless int64!).
func compute_branch_hash(q: Dictionary) -> String:
	var comp: Dictionary = q.get("active_complication", {}) if q.get("active_complication") is Dictionary else {}
	var res: Dictionary = q.get("resolution", {}) if q.get("resolution") is Dictionary else {}
	var payload := {
		"world_seed": world_seed,
		"situation_id": int(q.get("situation_id", 0)),
		"situation_kind": String(q.get("situation_kind", "")),
		"frame_template_id": String(q.get("frame_template_id", "")),
		"twist_template_id": String(q.get("twist_template_id", "")),
		"state": String(q.get("state", "")),
		"beats_completed": int(q.get("beats_completed", 0)),
		"complication_id": String(comp.get("id", "")),
		"choice_id": String(res.get("choice_id", "")),
		"outcome_id": String(res.get("outcome_id", "")),
		"resolved_by_slot": int(q.get("resolved_by_slot", -1)),
		"closed_tick": int(q.get("closed_tick", -1)),
	}
	return _Rng.hash_variant(payload)


func engine_hash() -> String:
	return _Rng.hash_variant(_build_raw_save_dict())


# ------------------------------------------------------------------ SaveGame Envelope Persistence (QDIR)
## Lossless `$i64` JSON-safe Dictionary (ZERO var_to_bytes / store_var).
func to_save_dict() -> Dictionary:
	return _Rng.encode_json_safe(_build_raw_save_dict(), false)


func from_save_dict(d: Dictionary) -> void:
	from_save_dict_checked(d)


func to_dict() -> Dictionary:
	return to_save_dict()


func from_dict(data: Variant) -> bool:
	return bool(from_save_dict_checked(data)["ok"])


func _build_raw_save_dict() -> Dictionary:
	var q_out: Dictionary = {}
	var ids := _quests.keys()
	ids.sort()
	for qid in ids:
		var q: Dictionary = (_quests[qid] as Dictionary).duplicate(true)
		q["situation_id"] = int(q.get("situation_id", 0))
		q["settlement_id"] = int(q.get("settlement_id", 0))
		q["resolved_by_slot"] = int(q.get("resolved_by_slot", -1))
		if q.get("resolution", {}) is Dictionary and not (q["resolution"] as Dictionary).is_empty():
			var rd: Dictionary = (q["resolution"] as Dictionary).duplicate(true)
			rd["resolved_by_slot"] = int(rd.get("resolved_by_slot", -1))
			q["resolution"] = rd
		q_out[String(qid)] = q
	return {
		"format": "realm-m5-beat-engine",
		"schema_version": SCHEMA_VERSION,
		"version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"clock_speed": clock_speed,
		"twist_rate": twist_rate,
		"dark_events_knob": dark_events_knob,
		"gore_tier": gore_tier,
		"complication_rate": complication_rate,
		"quests": q_out,
	}


func from_save_dict_checked(data: Variant) -> Dictionary:
	if not (data is Dictionary):
		return {"ok": false, "error": "beat_engine snapshot must be a Dictionary"}
	var d: Dictionary = data
	if String(d.get("format", "")) != "realm-m5-beat-engine":
		return {"ok": false, "error": "unsupported beat_engine format"}
	var ver_p := _parse_int64(d.get("schema_version", d.get("version", -1)))
	if not bool(ver_p["ok"]) or int(ver_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported beat_engine version"}

	var parsed_seed := 1
	if d.has("world_seed"):
		var sp := _parse_int64(d["world_seed"])
		if not bool(sp["ok"]):
			return {"ok": false, "error": "corrupt beat_engine world_seed"}
		parsed_seed = int(sp["value"])
	elif d.has("world_seed_hex"):
		var wh := _Rng.from_hex64(String(d["world_seed_hex"]))
		if not bool(wh["ok"]):
			return {"ok": false, "error": "corrupt beat_engine world_seed_hex"}
		parsed_seed = int(wh["value"])
	else:
		return {"ok": false, "error": "missing beat_engine world_seed"}

	var knob_check := validate_knobs({
		"clock_speed": d.get("clock_speed", 1.0),
		"twist_rate": d.get("twist_rate", 0.3),
		"dark_events": d.get("dark_events_knob", 1.0),
		"gore_tier": d.get("gore_tier", "low"),
		"complication_rate": d.get("complication_rate", 1.0),
	})
	if not bool(knob_check["ok"]):
		return {"ok": false, "error": String(knob_check["error"])}

	var raw_q: Variant = d.get("quests", null)
	if not (raw_q is Dictionary):
		return {"ok": false, "error": "missing beat_engine quests Dictionary"}
	var parsed_quests: Dictionary = {}
	for k in (raw_q as Dictionary).keys():
		var qv: Variant = (raw_q as Dictionary)[k]
		if not (qv is Dictionary):
			return {"ok": false, "error": "non-Dictionary quest entry"}
		var qd: Dictionary = (qv as Dictionary).duplicate(true)
		var qid := String(qd.get("quest_id", ""))
		if qid.is_empty() or qid != String(k):
			return {"ok": false, "error": "mismatched quest_id"}
		var sk_tok := String(qd.get("situation_kind", ""))
		if sk_tok.is_empty() or not catalog.has_situation_kind(sk_tok):
			return {"ok": false, "error": "unknown situation_kind '%s'" % sk_tok}
		if not (String(qd.get("state", "")) in ["active", "resolved", "moot", "failed"]):
			return {"ok": false, "error": "invalid quest state"}
		if not (qd.get("clock", null) is Dictionary) or not (qd.get("beats", null) is Array):
			return {"ok": false, "error": "invalid quest clock/beats"}
		if not (qd.get("complications", null) is Array) or not (qd.get("resolution_options", null) is Array):
			return {"ok": false, "error": "invalid quest complications/resolution_options"}
		if not (qd.get("surfaces", null) is Dictionary) or not (qd.get("active_complication", {}) is Dictionary) or not (qd.get("resolution", {}) is Dictionary):
			return {"ok": false, "error": "invalid quest surfaces/resolution"}

		if qd.has("situation_id"):
			var sh := _parse_int64(qd["situation_id"])
			if not bool(sh["ok"]):
				return {"ok": false, "error": "invalid situation_id"}
			qd["situation_id"] = int(sh["value"])
		elif qd.has("situation_id_hex"):
			var sh := _Rng.from_hex64(String(qd["situation_id_hex"]))
			if not bool(sh["ok"]):
				return {"ok": false, "error": "invalid situation_id_hex"}
			qd["situation_id"] = int(sh["value"])
			qd.erase("situation_id_hex")
		else:
			return {"ok": false, "error": "missing situation_id"}
		if int(qd["situation_id"]) <= 0:
			return {"ok": false, "error": "non-positive situation_id"}

		if qd.has("settlement_id"):
			var lh := _parse_int64(qd["settlement_id"])
			if not bool(lh["ok"]):
				return {"ok": false, "error": "invalid settlement_id"}
			qd["settlement_id"] = int(lh["value"])
		elif qd.has("settlement_id_hex"):
			var lh := _Rng.from_hex64(String(qd["settlement_id_hex"]))
			if not bool(lh["ok"]):
				return {"ok": false, "error": "invalid settlement_id_hex"}
			qd["settlement_id"] = int(lh["value"])
			qd.erase("settlement_id_hex")
		else:
			return {"ok": false, "error": "missing settlement_id"}

		if qd.has("resolved_by_slot"):
			var rh := _parse_int64(qd["resolved_by_slot"])
			if not bool(rh["ok"]):
				return {"ok": false, "error": "invalid resolved_by_slot"}
			qd["resolved_by_slot"] = int(rh["value"])
		elif qd.has("resolved_by_slot_hex"):
			var rh := _Rng.from_hex64(String(qd["resolved_by_slot_hex"]))
			if not bool(rh["ok"]):
				return {"ok": false, "error": "invalid resolved_by_slot_hex"}
			qd["resolved_by_slot"] = int(rh["value"])
			qd.erase("resolved_by_slot_hex")
		else:
			qd["resolved_by_slot"] = -1
		if int(qd["resolved_by_slot"]) < -1:
			return {"ok": false, "error": "invalid resolved_by_slot < -1"}

		var cbi_p := _parse_int64(qd.get("current_beat_idx", 0))
		var bcomp_p := _parse_int64(qd.get("beats_completed", 0))
		if not bool(cbi_p["ok"]) or not bool(bcomp_p["ok"]):
			return {"ok": false, "error": "invalid beat counters"}
		var norm_beats: Array = []
		for bv in (qd["beats"] as Array):
			if not (bv is Dictionary):
				return {"ok": false, "error": "non-Dictionary beat"}
			var bd: Dictionary = (bv as Dictionary).duplicate(true)
			var bi_p := _parse_int64(bd.get("beat_idx", 0))
			var st_p := _parse_int64(bd.get("surfaced_tick", -1))
			if not bool(bi_p["ok"]) or not bool(st_p["ok"]):
				return {"ok": false, "error": "invalid beat ints"}
			bd["beat_idx"] = int(bi_p["value"])
			bd["surfaced_tick"] = int(st_p["value"])
			norm_beats.append(bd)
		qd["beats"] = norm_beats
		var cbi := int(cbi_p["value"])
		var bcomp := int(bcomp_p["value"])
		if cbi < 0 or cbi > norm_beats.size() or bcomp < 0:
			return {"ok": false, "error": "beat cursor out of range"}
		qd["current_beat_idx"] = cbi
		qd["beats_completed"] = bcomp

		var mt_p := _parse_int64(qd.get("materialized_tick", 0))
		var ct_p := _parse_int64(qd.get("closed_tick", -1))
		if not bool(mt_p["ok"]) or not bool(ct_p["ok"]):
			return {"ok": false, "error": "invalid quest ticks"}
		qd["materialized_tick"] = int(mt_p["value"])
		qd["closed_tick"] = int(ct_p["value"])

		var cl: Dictionary = qd["clock"]
		for ik: String in ["ticks_remaining", "days_remaining", "total_ticks", "elapsed_ticks", "created_tick", "due_tick", "strikes", "max_strikes"]:
			if cl.has(ik):
				var ip := _parse_int64(cl[ik])
				if not bool(ip["ok"]):
					return {"ok": false, "error": "invalid clock.%s" % ik}
				cl[ik] = int(ip["value"])
		for fk: String in ["progress", "stakes", "urgency"]:
			if cl.has(fk) and not _is_finite_num(cl[fk]):
				return {"ok": false, "error": "invalid clock.%s" % fk}
		qd["clock"] = cl

		var norm_comps: Array = []
		for cv in (qd["complications"] as Array):
			if not (cv is Dictionary):
				return {"ok": false, "error": "non-Dictionary complication"}
			var cd: Dictionary = (cv as Dictionary).duplicate(true)
			var cst_p := _parse_int64(cd.get("surfaced_tick", -1))
			if not bool(cst_p["ok"]):
				return {"ok": false, "error": "invalid complication surfaced_tick"}
			cd["surfaced_tick"] = int(cst_p["value"])
			norm_comps.append(cd)
		qd["complications"] = norm_comps

		for rov in (qd["resolution_options"] as Array):
			if not (rov is Dictionary):
				return {"ok": false, "error": "non-Dictionary resolution_option"}

		if not (qd["active_complication"] as Dictionary).is_empty():
			var acd: Dictionary = qd["active_complication"]
			var ac_p := _parse_int64(acd.get("surfaced_tick", -1))
			if not bool(ac_p["ok"]):
				return {"ok": false, "error": "invalid active_complication surfaced_tick"}
			acd["surfaced_tick"] = int(ac_p["value"])
			qd["active_complication"] = acd

		if not (qd["resolution"] as Dictionary).is_empty():
			var rd: Dictionary = qd["resolution"]
			if rd.has("resolved_by_slot_hex"):
				var rsh := _Rng.from_hex64(String(rd["resolved_by_slot_hex"]))
				if not bool(rsh["ok"]):
					return {"ok": false, "error": "invalid resolution resolved_by_slot_hex"}
				rd["resolved_by_slot"] = int(rsh["value"])
				rd.erase("resolved_by_slot_hex")
			for rik: String in ["resolved_by_slot", "resolved_tick", "coin_reward", "reputation_delta", "callback_days"]:
				if rd.has(rik):
					var rp := _parse_int64(rd[rik])
					if not bool(rp["ok"]):
						return {"ok": false, "error": "invalid resolution.%s" % rik}
					rd[rik] = int(rp["value"])
			qd["resolution"] = rd
		parsed_quests[qid] = qd

	world_seed = parsed_seed
	clock_speed = float(knob_check["clock_speed"])
	twist_rate = float(knob_check["twist_rate"])
	dark_events_knob = float(knob_check["dark_events"])
	gore_tier = String(knob_check["gore_tier"])
	complication_rate = float(knob_check["complication_rate"])
	_quests = parsed_quests
	return {"ok": true, "error": ""}


# ------------------------------------------------------------------ Internal Helpers
func _select_frame_template(sit_kind: String, sid: int, tick: int, recent_templates: Array) -> String:
	var allow_dark := dark_events_knob > 0.0
	var cands := catalog.templates_for_situation(sit_kind, "frame", allow_dark)
	if cands.is_empty():
		cands = catalog.templates_for_situation(sit_kind, "", allow_dark)
	if cands.is_empty():
		return ""
	var filtered: Array[String] = []
	for tid: String in cands:
		var tpl: Dictionary = catalog.all_templates[tid]
		if not String(tpl.get("opened_by", "")).is_empty():
			continue
		filtered.append(tid)
	if not filtered.is_empty():
		cands = filtered
	var weights: Array = []
	for tid: String in cands:
		var tpl: Dictionary = catalog.all_templates[tid]
		var w := _parse_weight(tpl.get("weight", 1.0))
		if bool(tpl.get("_is_dark", false)):
			w *= dark_events_knob
		if tid in recent_templates:
			w *= 0.25
		weights.append(maxf(0.01, w))
	var chosen_idx := _Rng.pick_weighted_index(weights, world_seed, sid, _Rng.STREAM_QST_BEAT, tick, 1)
	return cands[clampi(chosen_idx, 0, cands.size() - 1)]


func _select_twist_template(sit_kind: String, frame_id: String, sid: int, tick: int, recent_templates: Array) -> String:
	if not _Rng.draw_chance(world_seed, sid, _Rng.STREAM_QST_TWIST, tick, 0, twist_rate):
		return ""
	var allow_dark := dark_events_knob > 0.0
	var raw_cands := catalog.templates_for_situation(sit_kind, "twist", allow_dark)
	var cands: Array[String] = []
	for tid: String in raw_cands:
		var tpl: Dictionary = catalog.all_templates[tid]
		if tid != frame_id and String(tpl.get("opened_by", "")).is_empty():
			cands.append(tid)
	if cands.is_empty():
		return ""
	var weights: Array = []
	for tid: String in cands:
		var tpl: Dictionary = catalog.all_templates[tid]
		var w := _parse_weight(tpl.get("weight", 0.8))
		if bool(tpl.get("_is_dark", false)):
			w *= dark_events_knob
		if tid in recent_templates:
			w *= 0.25
		weights.append(maxf(0.01, w))
	var chosen_idx := _Rng.pick_weighted_index(weights, world_seed, sid, _Rng.STREAM_QST_TWIST, tick, 1)
	return cands[clampi(chosen_idx, 0, cands.size() - 1)]


func _trigger_complication_if_ready(q: Dictionary, current_tick: int, force_pick: bool) -> void:
	var comps: Array = q.get("complications", [])
	if comps.is_empty():
		return
	var sid := int(q.get("situation_id", 0))
	var trigger_prob := clampf(0.55 * complication_rate, 0.0, 1.0)
	if not force_pick and not _Rng.draw_chance(world_seed, sid, _Rng.STREAM_QST_COMPLICATION, current_tick, 2, trigger_prob):
		return
	var chosen_idx := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_COMPLICATION, 300, 0, 0, comps.size() - 1)
	var ce: Dictionary = comps[chosen_idx]
	ce["active"] = true
	if int(ce.get("surfaced_tick", -1)) < 0:
		ce["surfaced_tick"] = current_tick
	comps[chosen_idx] = ce
	q["complications"] = comps
	q["active_complication"] = ce.duplicate(true)


## The active theme's resolution branches per situation kind (shared; do not change it).
static func resolution_branches() -> Dictionary:
	var k: Variant = _ThemeData.table(RESOLUTION_BRANCHES_REL).get("kinds", {})
	return k if k is Dictionary else {}


## The active theme's beat-engine prose beside the branches (same file, "prose"): the callback line (`%s` place,
## solver), who settles a quest left alone, contest prizes, the fallback official. Shared; do not change it.
static func beat_prose() -> Dictionary:
	var v: Variant = _ThemeData.table(RESOLUTION_BRANCHES_REL).get("prose", {})
	return v if v is Dictionary else {}


static func _prose_list(key: String, fallback: Array) -> Array:
	var v: Variant = beat_prose().get(key, fallback)
	return v if v is Array and not (v as Array).is_empty() else fallback


func _build_resolution_options(sit_kind: String, sid: int, bindings: Dictionary, bundle: Dictionary) -> Array[Dictionary]:
	var kinds: Dictionary = resolution_branches()
	var defs_v: Variant = kinds.get(sit_kind, kinds.get("shortage", []))
	var defs: Array = defs_v if defs_v is Array else []
	var app_pitches: Dictionary = bundle.get("approaches", {}) if bundle.get("approaches") is Dictionary else {}
	var out: Array[Dictionary] = []
	for bi in defs.size():
		var d: Dictionary = defs[bi]
		var app_id := String(d["approach"])
		var cons_id := String(d["consequence"])
		var raw_pitch := String(app_pitches.get(app_id, d["label"]))
		var pitch_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(raw_pitch, bindings)["text"]))
		var label_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(d["label"]), bindings)["text"]))
		var hook_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(d["hook"]), bindings)["text"]))
		var chron_raw := catalog.get_consequence_chronicle_template(cons_id)
		var chron_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(chron_raw, bindings)["text"]))
		var cb_days := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_CALLBACK, 400 + bi, 0, 3, 14)
		var cb_sum := _TextFormat.capitalize_sentences(String(_Catalog.render_text("Within %d days, folk in #place# remember how #agent# handled the matter." % cb_days, bindings)["text"]))
		out.append({
			"choice_id": String(d["choice_id"]),
			"category": String(d["category"]),
			"approach_id": app_id,
			"label": label_txt,
			"pitch": pitch_txt,
			"deed_kind": String(d["deed"]),
			"consequence_id": cons_id,
			"coin_reward": int(d["coin"]),
			"fame_delta": float(d["fame"]),
			"infamy_delta": float(d["infamy"]),
			"reputation_delta": int(d["rep"]),
			"worldline_hook": hook_txt,
			"chronicle_line": chron_txt,
			"callback_days": cb_days,
			"callback_summary": cb_sum,
		})
	return out


## Tests only: the asker may have the name of the one who stands in the way, as it was.
static var planted_namesakes := false


## Whom and what the words of quest `sid` name when its situation names nobody: the two it concerns and the lost thing
## (ValleyPleas puts the same people before the player). Drawn, not kept: the same quest always names the same.
## Nobody shares a first name with `giver` ("I've made Yvain three offers," says Yvain).
func drawn_names(sid: int, giver := "") -> Dictionary:
	var other := func(pool: Array, which: int) -> String:
		for again in 8:
			var nm := String(_Rng.pick_from(pool, world_seed, sid, _Rng.STREAM_QST_BEAT, which, again))
			if giver == "" or planted_namesakes or nm.get_slice(" ", 0) != giver.get_slice(" ", 0):
				return nm
		return String(pool[0]) if String(pool[0]) != giver.get_slice(" ", 0) else String(pool[1])
	return {
		"s0": other.call(_QuestNames.male_given_names(), 3),
		"s1": other.call(_QuestNames.female_given_names(), 4),
		"item": String(_Rng.pick_from(catalog.nouns.get("tokens", ["a tin ring"]), world_seed, sid, _Rng.STREAM_QST_BEAT, 22, 0)),
	}


## The goods quest `sid` names, by their row in the first eight.
func drawn_good(sid: int, good_idx: int) -> String:
	var id: String = _Catalog.BASIC8_GOODS[clampi(good_idx, 0, _Catalog.BASIC8_GOODS.size() - 1)]
	var by_tag: Dictionary = catalog.nouns.get("goods_by_tag", {}) if catalog.nouns.get("goods_by_tag") is Dictionary else {}
	var pool: Array = by_tag.get(String(_Catalog.GOOD_TO_TAG.get(id, "food")), [id])
	return "grain" if id == "grain" else String(_Rng.pick_from(pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 5, 0))


func _build_bindings(
	sit: Dictionary,
	sit_kind: String,
	place_id: int,
	place_name: String,
	other_town: String,
	current_tick: int,
	due_tick: int,
	days_remaining: int,
	stage_tok: String,
	urgency: float,
	notable_by_id: Dictionary,
	notables_by_setl: Dictionary
) -> Dictionary:
	var sid := int(sit.get("id", 0))
	var subkind := int(sit.get("subkind", 0))

	var giver_name := String(sit.get("giver_name", ""))
	if giver_name.is_empty():
		var wanting: Array = sit.get("wanting", [])
		if not wanting.is_empty() and notable_by_id.has(int(wanting[0])):
			giver_name = String((notable_by_id[int(wanting[0])] as Dictionary).get("name", ""))
	if giver_name.is_empty():
		var locals: Array = notables_by_setl.get(place_id, [])
		if not locals.is_empty():
			var ln: Dictionary = locals[_Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_BEAT, 1, 0, 0, locals.size() - 1)]
			giver_name = String(ln.get("name", ""))
	if giver_name.is_empty():
		giver_name = String(_Rng.pick_from(_QuestNames.rival_names(), world_seed, sid, _Rng.STREAM_QST_BEAT, 2, 0))

	var subj0 := String(sit.get("subject0_name", ""))
	var subj1 := String(sit.get("subject1_name", ""))
	if subj0.is_empty():
		subj0 = String(drawn_names(sid, giver_name)["s0"]) + " of " + place_name
	if subj1.is_empty():
		subj1 = String(drawn_names(sid, giver_name)["s1"]) + " of " + place_name

	var good_idx := clampi(subkind, 0, _Catalog.BASIC8_GOODS.size() - 1) if sit_kind in ["shortage", "caravan_missing", "siege"] else 0
	var good_theme_id: String = _Catalog.BASIC8_GOODS[good_idx]
	var good_tag := String(_Catalog.GOOD_TO_TAG.get(good_theme_id, "food"))
	var goods_by_tag: Dictionary = catalog.nouns.get("goods_by_tag", {}) if catalog.nouns.get("goods_by_tag") is Dictionary else {}
	var good_name := drawn_good(sid, good_idx)

	var roles_nouns: Dictionary = catalog.nouns.get("roles", {}) if catalog.nouns.get("roles") is Dictionary else {}
	var occ_nouns: Dictionary = catalog.nouns.get("threat_occupants", {}) if catalog.nouns.get("threat_occupants") is Dictionary else {}
	var occ_raw_pool: Array = occ_nouns.get("MonsterTribe", ["wolves"]) if (sit_kind == "threat" and subkind == 1) else occ_nouns.get("BanditCompany", ["bandits"])
	var occ_pool: Array = []
	for ov in occ_raw_pool:
		var os := String(ov)
		if not os.begins_with("a ") and not os.begins_with("an "):
			occ_pool.append(os)
	if occ_pool.is_empty():
		occ_pool = ["wolves"] if (sit_kind == "threat" and subkind == 1) else ["bandits"]
	var occupant_name := String(_Rng.pick_from(occ_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 6, 0))
	var official_name := String(_Rng.pick_from(roles_nouns.get("official", _prose_list("official_fallback", ["elder"])), world_seed, sid, _Rng.STREAM_QST_BEAT, 7, 0))
	var tavern_name := String(_Rng.pick_from(_QuestNames.meeting_house_names_bare(), world_seed, sid, _Rng.STREAM_QST_BEAT, 8, 0))
	var rival_name := String(_Rng.pick_from(_QuestNames.rival_names(), world_seed, sid, _Rng.STREAM_QST_BEAT, 9, 0))
	var cart_units: Dictionary = catalog.nouns.get("cart_unit", {}) if catalog.nouns.get("cart_unit") is Dictionary else {}
	var cart_word := String(cart_units.get(good_tag, cart_units.get("default", "cartload")))
	var clock_words: Dictionary = catalog.nouns.get("clock_words", {}) if catalog.nouns.get("clock_words") is Dictionary else {}
	var cw_key := stage_tok if clock_words.has(stage_tok) else "simmer"
	var days_word := String(_Rng.pick_from(clock_words.get(cw_key, ["in a few days"]), world_seed, sid, _Rng.STREAM_QST_BEAT, 10, 0))
	var item_token := String(drawn_names(sid)["item"])
	var bare_item := item_token
	if bare_item.begins_with("a "):
		bare_item = bare_item.substr(2)
	elif bare_item.begins_with("an "):
		bare_item = bare_item.substr(3)
	var med_name := String(_Rng.pick_from(goods_by_tag.get("medicine", ["feverfew"]), world_seed, sid, _Rng.STREAM_QST_BEAT, 23, 0))

	var cult_doctrines: Dictionary = catalog.nouns.get("cult_doctrines", {}) if catalog.nouns.get("cult_doctrines") is Dictionary else {}
	var ckeys := cult_doctrines.keys()
	ckeys.sort()
	var cult_name := "the Sheaf-Wives"
	var cult_symbol := "a knot of wheat bound in red thread"
	if not ckeys.is_empty():
		var cd: Dictionary = cult_doctrines[String(_Rng.pick_from(ckeys, world_seed, sid, _Rng.STREAM_QST_BEAT, 24, 0))]
		cult_name = String(cd.get("name", cult_name))
		cult_symbol = String(cd.get("symbol", cult_symbol))

	var site_name := (String(beat_prose().get("site_wolf_ridge", "%s")) % place_name) if (sit_kind == "threat" and subkind == 1) else (String(beat_prose().get("site_outskirts", "%s")) % place_name)
	var prize_name := String(_Rng.pick_from(_prose_list("contest_prizes", ["a prize"]), world_seed, sid, _Rng.STREAM_QST_BEAT, 25, 0))

	return {
		"place": place_name,
		"good": good_name,
		"cart": cart_word,
		"cart_count": str(maxi(2, int(round(4.0 + urgency * 4.0)))),
		"official": official_name,
		"tavern": tavern_name,
		"occupant": occupant_name,
		"site": site_name,
		"giver": giver_name,
		"subject": subj0,
		"subject0": subj0,
		"subject1": subj1,
		"debtor": subj0,
		"creditor": subj1,
		"origin": other_town,
		"goal": place_name,
		"rival": rival_name,
		"due_day": _TextFormat.format_due_day(due_tick),
		"days": days_word,
		"days_left": str(days_remaining),
		"stage": stage_tok,
		"wanting": giver_name,
		"item": bare_item,
		"token": item_token,
		"building": "granary",
		"third": "Hal",
		"other_town": other_town,
		"culprit": subj1,
		"medicine": med_name,
		"symbol": cult_symbol,
		"hierophant": subj1,
		"condemned": subj0,
		"crime": "theft",
		"kin": giver_name,
		"outsiders": "the ridge-folk",
		"year": "Year %d" % maxi(1, current_tick / TICKS_PER_YEAR),
		"agent": "the traveller",
		"solver": rival_name,
		"leader": subj1,
		"victim": subj0,
		"winner": subj0,
		"loser": subj1,
		"lover_a": subj0,
		"lover_b": subj1,
		"rite_site": "the standing stones",
		"cult": cult_name,
		"anatomist": subj1,
		"accused": subj0,
		"judge": official_name,
		"prize": prize_name,
	}


func _pick_other_settlement(setl_names: Dictionary, exclude_id: int, sid: int) -> String:
	var names: Array[String] = []
	var keys := setl_names.keys()
	keys.sort()
	for k in keys:
		if int(k) != exclude_id:
			names.append(String(setl_names[k]))
	if names.is_empty():
		return "Highford"
	return String(_Rng.pick_from(names, world_seed, sid, _Rng.STREAM_QST_BEAT, 30, 0))


func _pick_job_source(sit_kind: String, is_dark: bool, sid: int) -> String:
	if is_dark or sit_kind == "heresy":
		return "temple_duty"
	match sit_kind:
		"succession", "plot_forming", "siege":
			return "noble_commission"
		"caravan_missing", "debt":
			return "guild_contract"
		"threat":
			return "bounty_post"
		"fire":
			return "desperate_stranger"
		_:
			var pool := ["notice_board", "guild_contract", "desperate_stranger"]
			return String(_Rng.pick_from(pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 31, 0))


static func _parse_weight(v: Variant) -> float:
	if v is float or v is int:
		return maxf(0.1, float(v))
	return 0.7


static func _stage_for_progress(ladder_def: Dictionary, progress: float, override_stage: String) -> String:
	if not override_stage.is_empty():
		return override_stage
	var stages: Array = ladder_def.get("stages", [])
	if stages.is_empty():
		return "simmer"
	var chosen := String((stages[0] as Dictionary).get("id", "simmer"))
	for st_v in stages:
		if st_v is Dictionary:
			var st: Dictionary = st_v
			if progress >= float(st.get("at", 0.0)):
				chosen = String(st.get("id", chosen))
	return chosen


static func _compute_urgency(stakes: float, stage_tok: String, days_open: float) -> float:
	var mult := 0.35
	match stage_tok:
		"hidden": mult = 0.20
		"simmer": mult = 0.35
		"boil": mult = 0.60
		"crisis", "strike": mult = 0.85
		"due": mult = 1.0
	return snappedf(clampf(stakes * mult + days_open * 0.02, 0.0, 1.0), 0.0001)


static func compute_urgency_tier(state: String, stage: String, ticks_remaining: int, days_remaining: int, progress: float, urgency: float) -> String:
	if state != "active" or ticks_remaining <= 0 or stage == "due":
		return "expired"
	if stage in ["crisis", "strike"] or days_remaining <= 2 or urgency >= 0.72:
		return "critical"
	if stage == "boil" or progress >= 0.40 or urgency >= 0.45:
		return "pressing"
	return "calm"


static func _stance_for_stage(stage_tok: String, quest_state: String) -> String:
	if quest_state in ["failed", "closed"]:
		return "bitter_or_grieving"
	match stage_tok:
		"hidden": return "guarded"
		"simmer": return "calm_ask"
		"boil": return "pleading"
		"crisis": return "desperate"
		"strike": return "angry"
		"due": return "bitter_or_grieving"
		_: return "calm_ask"


static func _match_possessive_pronoun(text: String, person_name: String) -> String:
	var given := person_name.split(" ")[0]
	if given in _QuestNames.female_given_names():
		return text.replace("what is his.", "what is hers.")
	if given in _QuestNames.male_given_names():
		return text.replace("what is hers.", "what is his.")
	return text.replace("what is his.", "what is theirs.").replace("what is hers.", "what is theirs.")
