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
	var zzt := Time.get_ticks_usec()
	catalog = quest_catalog if quest_catalog != null else _Catalog.new()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _init:38")
	if not catalog.loaded:
		catalog.load_all()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _init:40")
	world_seed = seed_val
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _init:41")
	clock_speed = float(catalog.get_knob_default("quests.clock_speed", 1.0))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _init:42")
	twist_rate = float(catalog.get_knob_default("quests.twist_rate", 0.3))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _init:43")
	dark_events_knob = float(catalog.get_knob_default("content.dark_events", 1.0))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _init:44")
	gore_tier = String(catalog.get_knob_default("content.gore", "low"))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _init:45")
	complication_rate = float(catalog.get_knob_default("quests.complication_rate", 1.0))


func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "QDIR"


func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return to_save_dict()


func load_shared_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return from_save_dict_checked(d)


static func _is_finite_num(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	if (v is int or v is float) and not (v is bool):
		var fv := float(v)
		return is_finite(fv)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _is_finite_num:64")
	return false


static func _is_valid_int(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	if v is int and not (v is bool):
		return true
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _is_valid_int:70")
	if v is float:
		var fv := float(v)
		return is_finite(fv) and absf(fv) <= float(_Rng.MAX_JSON_SAFE_INT) and fv == floor(fv)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _is_valid_int:73")
	return false


static func _parse_int64(v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if v is int and not (v is bool):
		return {"ok": true, "value": int(v)}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _parse_int64:79")
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 1 and d.has(_Rng.I64_TAG):
			return _Rng.from_hex64(d[_Rng.I64_TAG], false)
		return {"ok": false, "value": 0}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _parse_int64:84")
	if v is float:
		var fv := float(v)
		if is_finite(fv) and absf(fv) <= float(_Rng.MAX_JSON_SAFE_INT) and fv == floor(fv):
			return {"ok": true, "value": int(fv)}
		return {"ok": false, "value": 0}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _parse_int64:89")
	return {"ok": false, "value": 0}


func validate_knobs(cfg: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {
		"ok": true,
		"error": "",
		"clock_speed": clock_speed,
		"twist_rate": twist_rate,
		"dark_events": dark_events_knob,
		"gore_tier": gore_tier,
		"complication_rate": complication_rate,
	}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd validate_knobs:102")
	if cfg.has("clock_speed"):
		var raw_cs: Variant = cfg["clock_speed"]
		if not _is_finite_num(raw_cs):
			return {"ok": false, "error": "invalid clock_speed"}
		var cs := float(raw_cs)
		if cs <= 0.0 or cs > 10.0:
			return {"ok": false, "error": "invalid clock_speed"}
		out["clock_speed"] = cs
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd validate_knobs:110")
	if cfg.has("twist_rate"):
		var raw_tr: Variant = cfg["twist_rate"]
		if not _is_finite_num(raw_tr):
			return {"ok": false, "error": "invalid twist_rate"}
		var tr := float(raw_tr)
		if tr < 0.0 or tr > 1.0:
			return {"ok": false, "error": "invalid twist_rate"}
		out["twist_rate"] = tr
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd validate_knobs:118")
	if cfg.has("dark_events"):
		var raw_dk: Variant = cfg["dark_events"]
		if not _is_finite_num(raw_dk):
			return {"ok": false, "error": "invalid dark_events"}
		var dk := float(raw_dk)
		if dk < 0.0 or dk > 3.0:
			return {"ok": false, "error": "invalid dark_events"}
		out["dark_events"] = dk
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd validate_knobs:126")
	if cfg.has("gore_tier"):
		var raw_gt: Variant = cfg["gore_tier"]
		if not (raw_gt is String):
			return {"ok": false, "error": "invalid gore_tier"}
		var gt := String(raw_gt)
		if not (gt in ["off", "low", "full"]):
			return {"ok": false, "error": "invalid gore_tier: %s" % gt}
		out["gore_tier"] = gt
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd validate_knobs:134")
	if cfg.has("complication_rate"):
		var raw_cr: Variant = cfg["complication_rate"]
		if not _is_finite_num(raw_cr):
			return {"ok": false, "error": "invalid complication_rate"}
		var cr := float(raw_cr)
		if cr < 0.0 or cr > 2.0:
			return {"ok": false, "error": "invalid complication_rate"}
		out["complication_rate"] = cr
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd validate_knobs:142")
	return out


func configure_knobs(cfg: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v := validate_knobs(cfg)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd configure_knobs:147")
	if not bool(v["ok"]):
		return {"ok": false, "error": String(v["error"])}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd configure_knobs:149")
	clock_speed = float(v["clock_speed"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd configure_knobs:150")
	twist_rate = float(v["twist_rate"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd configure_knobs:151")
	dark_events_knob = float(v["dark_events"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd configure_knobs:152")
	gore_tier = String(v["gore_tier"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd configure_knobs:153")
	complication_rate = float(v["complication_rate"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd configure_knobs:154")
	return {"ok": true, "error": ""}


## Materializes a Situation into a full playable multi-beat, multi-resolution M5 Quest.
func materialize_quest(sit: Dictionary, world_ctx: Dictionary, current_tick: int, options: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sit_kind := String(sit.get("kind_token", ""))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:160")
	if not catalog.has_situation_kind(sit_kind):
		return {}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:163")
	var sk := catalog.get_situation_kind(sit_kind)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:164")
	var bundle := catalog.get_quest_text_bundle(sit_kind)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:165")
	var ts := catalog.get_situation_text(sit_kind)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:166")
	if sk.is_empty() or bundle.is_empty():
		return {}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:169")
	var raw_sid: Variant = sit.get("id", 0)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:170")
	if not _is_valid_int(raw_sid):
		return {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:172")
	var sid := int(raw_sid)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:173")
	if sid <= 0:
		return {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:175")
	var qid := "q_%d" % sid
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:176")
	var qkind_id := String(bundle["quest_kind"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:177")
	var raw_place: Variant = sit.get("place", 0)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:178")
	var place_id := int(raw_place) if _is_valid_int(raw_place) else 0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:179")
	var state_tok := String(sit.get("state_token", "open"))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:180")
	if not (state_tok in ["open", "active", "resolved", "moot", "failed"]):
		return {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:182")
	var quest_state := "active" if state_tok == "open" else state_tok

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:184")
	if sit.has("stakes"):
		var raw_stakes: Variant = sit["stakes"]
		if not _is_finite_num(raw_stakes) or float(raw_stakes) < 0.0:
			return {}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:189")
	var setl_names: Dictionary = world_ctx.get("settlement_names", {}) if world_ctx.get("settlement_names") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:190")
	var notable_by_id: Dictionary = world_ctx.get("notables_by_id", {}) if world_ctx.get("notables_by_id") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:191")
	var notables_by_setl: Dictionary = world_ctx.get("notables_by_settlement", {}) if world_ctx.get("notables_by_settlement") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:192")
	var place_name := String(setl_names.get(place_id, String(sit.get("place_name", "Oakhaven"))))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:193")
	var other_town := _pick_other_settlement(setl_names, place_id, sid)

	# 1. Select Frame Template (QST_Beat) + Optional Compatible Twist (QST_Twist)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:196")
	var recent_templates: Array = options.get("recent_templates", []) if options.get("recent_templates") is Array else []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:197")
	var forced_tpl := String(options.get("forced_template_id", ""))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:198")
	var frame_id := ""
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:199")
	var twist_id := String(options.get("forced_twist_id", ""))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:200")
	var is_dark := false

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:202")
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

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:213")
	if twist_id.is_empty():
		twist_id = _select_twist_template(sit_kind, frame_id, sid, current_tick, recent_templates)
	elif not catalog.all_templates.has(twist_id) or twist_id == frame_id:
		return {}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:218")
	if not twist_id.is_empty() and bool((catalog.all_templates[twist_id] as Dictionary).get("_is_dark", false)):
		is_dark = true

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:221")
	var frame_tpl := catalog.get_template(frame_id)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:222")
	var twist_tpl := catalog.get_template(twist_id) if not twist_id.is_empty() else {}

	# 2. Clock computation from clocks.json + situation_kinds.json + template clock_override
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:225")
	var ladder_id := catalog.get_clock_ladder_id(sit_kind)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:226")
	var base_days_arr: Array = sk.get("base_days", [6, 10])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:227")
	if frame_tpl.has("clock_override") and frame_tpl["clock_override"] is Dictionary:
		var cov: Dictionary = frame_tpl["clock_override"]
		if cov.has("ladder"):
			ladder_id = String(cov["ladder"])
		if cov.has("base_days") and cov["base_days"] is Array:
			base_days_arr = cov["base_days"]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:233")
	var ladder_def := catalog.get_clock_ladder(ladder_id)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:234")
	var b_lo := float(base_days_arr[0]) if base_days_arr.size() >= 1 else 6.0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:235")
	var b_hi := float(base_days_arr[1]) if base_days_arr.size() >= 2 else b_lo + 4.0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:236")
	var base_days := b_lo + _Rng.draw_float01(world_seed, sid, _Rng.STREAM_QST_MOOT, current_tick, 0) * maxf(0.5, b_hi - b_lo)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:237")
	var jitter := 1.0 + _Rng.draw_bell(world_seed, sid, _Rng.STREAM_QST_MOOT, current_tick, 0.10, 1)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:238")
	var eff_days := maxf(1.0, (base_days * jitter) / maxf(0.25, clock_speed))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:239")
	var created_tick := int(sit.get("created", current_tick))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:240")
	var total_ticks := maxi(TICKS_PER_DAY, int(round(eff_days * float(TICKS_PER_DAY))))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:241")
	var due_tick := int(sit.get("due", created_tick + total_ticks))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:242")
	if due_tick <= created_tick:
		due_tick = created_tick + total_ticks
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:244")
	total_ticks = maxi(TICKS_PER_DAY, due_tick - created_tick)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:245")
	var ticks_remaining := maxi(0, due_tick - current_tick)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:246")
	var days_remaining := (ticks_remaining + TICKS_PER_DAY - 1) / TICKS_PER_DAY if ticks_remaining > 0 else 0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:247")
	var elapsed_ticks := clampi(current_tick - created_tick, 0, total_ticks)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:248")
	var progress := snappedf(clampf(float(elapsed_ticks) / float(total_ticks), 0.0, 1.0), 0.0001)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:249")
	if quest_state != "active":
		ticks_remaining = 0
		days_remaining = 0
		progress = 1.0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:253")
	var stage_tok := _stage_for_progress(ladder_def, progress, String(sit.get("clock_stage_token", "")))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:254")
	var stakes := snappedf(clampf(float(sit.get("stakes", 0.5)), 0.1, 1.0), 0.0001)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:255")
	var urgency := _compute_urgency(stakes, stage_tok, float(elapsed_ticks) / float(TICKS_PER_DAY))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:256")
	var urgency_tier := compute_urgency_tier(quest_state, stage_tok, ticks_remaining, days_remaining, progress, urgency)

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:258")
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
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:277")
	var bindings := _build_bindings(sit, sit_kind, place_id, place_name, other_town, current_tick, due_tick, days_remaining, stage_tok, urgency, notable_by_id, notables_by_setl)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:278")
	var giver_name := String(bindings["giver"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:279")
	var subj0 := String(bindings["subject0"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:280")
	var subj1 := String(bindings["subject1"])

	# 4. Render core surfaces
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:283")
	var titles_arr: Array = bundle.get("titles", [qkind_id])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:284")
	var title_raw := String(_Rng.pick_from(titles_arr, world_seed, sid, _Rng.STREAM_QST_BEAT, 11, 0))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:285")
	var title_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(title_raw, bindings)["text"]))

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:287")
	var obj_raw := String(bundle.get("objective", ""))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:288")
	var chosen_ov := ""
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:289")
	var obj_vars: Variant = bundle.get("objective_variants", {})
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:290")
	if obj_raw.is_empty() and obj_vars is Dictionary and not (obj_vars as Dictionary).is_empty():
		var okeys := (obj_vars as Dictionary).keys()
		okeys.sort()
		chosen_ov = String(_Rng.pick_from(okeys, world_seed, sid, _Rng.STREAM_QST_BEAT, 12, 0))
		obj_raw = String((obj_vars as Dictionary)[chosen_ov])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:295")
	var obj_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(obj_raw, bindings)["text"]))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:296")
	if qkind_id == "end_feud":
		if chosen_ov == "win_for_A":
			obj_txt = _match_possessive_pronoun(obj_txt, subj0)
		elif chosen_ov == "win_for_B":
			obj_txt = _match_possessive_pronoun(obj_txt, subj1)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:301")
	bindings["objective"] = obj_txt

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:303")
	var stances_map: Dictionary = catalog.text_kinds.get("stances", {}) if catalog.text_kinds.get("stances") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:304")
	var stance_key := _stance_for_stage(stage_tok, quest_state)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:305")
	var stance_pool: Array = stances_map.get(stance_key, ["If you've a moment, there's a thing that wants doing."])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:306")
	var stance_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(stance_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 13, 0)), bindings)["text"]))

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:308")
	var offers_map: Dictionary = bundle.get("offers", {}) if bundle.get("offers") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:309")
	var offer_keys := offers_map.keys()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:310")
	offer_keys.sort()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:311")
	var offer_voice := String(_Rng.pick_from(offer_keys, world_seed, sid, _Rng.STREAM_QST_BEAT, 14, 0)) if not offer_keys.is_empty() else "duty"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:312")
	var offer_pool: Array = offers_map.get(offer_voice, ["There is urgent trouble in #place# that needs a steady hand."])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:313")
	var offer_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(offer_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 15, 0)), bindings)["text"]))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:314")
	bindings["giver_quote"] = offer_txt

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:316")
	var thanks_pool: Array = bundle.get("thanks", ["You have our thanks in #place#."])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:317")
	var thanks_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(thanks_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 16, 0)), bindings)["text"]))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:318")
	var moot_pool: Array = bundle.get("moot", ["Someone else settled the trouble in #place#."])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:319")
	var moot_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(moot_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 17, 0)), bindings)["text"]))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:320")
	bindings["outcome_line"] = thanks_txt
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:321")
	bindings["moot_line"] = moot_txt
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:322")
	bindings["fail_line"] = "The deadline passed in %s." % place_name

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:324")
	var rumour_map: Dictionary = ts.get("rumour", {}) if ts.get("rumour") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:325")
	var rumour_tier := "high" if urgency_tier in ["critical", "expired"] else ("mid" if urgency_tier == "pressing" else ("whisper" if stage_tok == "hidden" and rumour_map.has("whisper") else "low"))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:326")
	var rumour_pool: Array = rumour_map.get(rumour_tier, rumour_map.get("low", rumour_map.get("whisper", ["Word travels fast through #place#."])))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:327")
	var rumour_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(rumour_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 18, 0)), bindings)["text"]))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:328")
	var bark_pool: Array = ts.get("bark", ["Times are restless around #place#."])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:329")
	var bark_txt := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(bark_pool, world_seed, sid, _Rng.STREAM_QST_BEAT, 19, 0)), bindings)["text"]))

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:331")
	var notice_txt := ""
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:332")
	if ts.has("notice") and ts["notice"] is Array and not (ts["notice"] as Array).is_empty():
		notice_txt = _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(ts["notice"], world_seed, sid, _Rng.STREAM_QST_BEAT, 20, 0)), bindings)["text"]))
	elif ts.has("proclamation") and ts["proclamation"] is Array and not (ts["proclamation"] as Array).is_empty():
		notice_txt = _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(_Rng.pick_from(ts["proclamation"], world_seed, sid, _Rng.STREAM_QST_BEAT, 21, 0)), bindings)["text"]))

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:337")
	var jmap: Dictionary = catalog.text_kinds.get("journal", {}) if catalog.text_kinds.get("journal") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:338")
	var j_full := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(jmap.get("hint_full", "#objective# (#place#)")), bindings)["text"]))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:339")
	var j_light := _TextFormat.capitalize_sentences(String(_Catalog.render_text(String(jmap.get("hint_light", "#objective# (#place#)")), bindings)["text"]))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:340")
	var j_none := String(_Catalog.render_text(String(jmap.get("hint_none", "\"#giver_quote#\"")), bindings)["text"])

	# 5. Materialize ordered multi-beat state list (Frame beats + optional Twist beats)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:343")
	var beats: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:344")
	var beat_cursor := 0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:345")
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

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:364")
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
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:385")
	var sk_comps: Array = sk.get("complications", [])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:386")
	var complications: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:387")
	var active_complication: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:388")
	var midpoint_crossed := (progress >= 0.40) or (stage_tok in ["boil", "crisis", "due", "strike"]) or (int(clock_info["strikes"]) >= 1)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:389")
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
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:414")
	var res_options := _build_resolution_options(sit_kind, sid, bindings, bundle)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:415")
	var job_source := String(options.get("job_source", _pick_job_source(sit_kind, is_dark, sid)))

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:417")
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
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:461")
	quest["branch_hash"] = compute_branch_hash(quest)

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:463")
	if bool(options.get("register", true)):
		_quests[qid] = quest
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd materialize_quest:465")
	return quest.duplicate(true)


## Advances the current beat of an active quest for `player_slot`, surfacing the next beat and
## triggering complications once the quest reaches midpoint.
func advance_beat(quest_id: String, player_slot: int, current_tick: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_slot < 0:
		return {"ok": false, "error": "invalid negative player_slot %d" % player_slot}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:473")
	if not _quests.has(quest_id):
		return {"ok": false, "error": "unknown quest_id %s" % quest_id}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:475")
	var q: Dictionary = _quests[quest_id]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:476")
	if String(q.get("state", "")) != "active":
		return {"ok": false, "error": "quest %s is already terminal (%s)" % [quest_id, String(q.get("state", ""))]}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:479")
	var beats: Array = q.get("beats", [])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:480")
	var idx := int(q.get("current_beat_idx", 0))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:481")
	if idx < 0 or idx >= beats.size():
		return {"ok": false, "error": "all beats already completed or invalid beat index for %s" % quest_id}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:484")
	var cur_beat: Dictionary = beats[idx]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:485")
	cur_beat["status"] = "completed"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:486")
	if int(cur_beat.get("surfaced_tick", -1)) < 0:
		cur_beat["surfaced_tick"] = current_tick
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:488")
	beats[idx] = cur_beat

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:490")
	q["beats_completed"] = int(q.get("beats_completed", 0)) + 1
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:491")
	var next_idx := idx + 1
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:492")
	q["current_beat_idx"] = next_idx
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:493")
	if next_idx < beats.size():
		var nb: Dictionary = beats[next_idx]
		nb["status"] = "active"
		nb["surfaced_tick"] = current_tick
		beats[next_idx] = nb

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:499")
	var had_comp := not (q.get("active_complication", {}) as Dictionary).is_empty()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:500")
	if q["beats_completed"] >= 1 and not had_comp and complication_rate > 0.0:
		_trigger_complication_if_ready(q, current_tick, true)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:502")
	var comp_activated := (not had_comp) and not (q.get("active_complication", {}) as Dictionary).is_empty()

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:504")
	q["beats"] = beats
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:505")
	q["branch_hash"] = compute_branch_hash(q)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:506")
	_quests[quest_id] = q
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd advance_beat:507")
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
	var zzt := Time.get_ticks_usec()
	if player_slot < 0:
		return {"ok": false, "error": "invalid negative player_slot %d" % player_slot}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:524")
	if not _quests.has(quest_id):
		return {"ok": false, "error": "unknown quest_id %s" % quest_id}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:526")
	var q: Dictionary = _quests[quest_id]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:527")
	if String(q.get("state", "")) != "active":
		return {"ok": false, "error": "quest %s is already terminal (%s)" % [quest_id, String(q.get("state", ""))]}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:530")
	var chosen: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:531")
	for opt_v in q.get("resolution_options", []):
		if opt_v is Dictionary and String((opt_v as Dictionary).get("choice_id", "")) == choice_id:
			chosen = opt_v
			break
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:535")
	if chosen.is_empty():
		return {"ok": false, "error": "invalid resolution choice '%s' for quest %s" % [choice_id, quest_id]}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:538")
	var beats: Array = q.get("beats", [])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:539")
	for bi in beats.size():
		var bd: Dictionary = beats[bi]
		if String(bd.get("status", "")) == "active":
			bd["status"] = "completed"
			q["beats_completed"] = int(q.get("beats_completed", 0)) + 1
		elif String(bd.get("status", "")) == "pending":
			bd["status"] = "skipped"
		beats[bi] = bd
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:547")
	q["beats"] = beats

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:549")
	var clock: Dictionary = q["clock"]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:550")
	clock["ticks_remaining"] = 0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:551")
	clock["days_remaining"] = 0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:552")
	clock["progress"] = 1.0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:553")
	clock["urgency_tier"] = "expired"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:554")
	q["clock"] = clock

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:556")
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

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:575")
	q["state"] = "resolved"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:576")
	q["player_linked"] = true
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:577")
	q["resolved_by_slot"] = player_slot
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:578")
	q["closed_tick"] = current_tick
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:579")
	q["resolution"] = res_payload
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:580")
	q["branch_hash"] = compute_branch_hash(q)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:581")
	res_payload["branch_hash"] = String(q["branch_hash"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:582")
	q["resolution"] = res_payload
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:583")
	_quests[quest_id] = q

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_quest:585")
	return {
		"ok": true,
		"quest_id": quest_id,
		"state": "resolved",
		"resolution": res_payload.duplicate(true),
		"branch_hash": String(q["branch_hash"]),
	}


## Organically closes an active quest as MOOT (resolved by the living world or another actor).
func resolve_moot(quest_id: String, solver_label: String, cause_summary: String, current_tick: int, resolved_by_slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _quests.has(quest_id):
		return {"ok": false, "error": "unknown quest_id %s" % quest_id}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:598")
	var q: Dictionary = _quests[quest_id]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:599")
	if String(q.get("state", "")) != "active":
		return {"ok": false, "error": "quest %s is already terminal (%s)" % [quest_id, String(q.get("state", ""))]}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:602")
	var clean_solver := solver_label if not solver_label.strip_edges().is_empty() else "the local watch"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:603")
	var clean_cause := cause_summary if not cause_summary.strip_edges().is_empty() else "%s settled the matter in %s before you arrived." % [clean_solver, String(q.get("settlement_name", "town"))]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:604")
	clean_cause = _TextFormat.capitalize_sentences(clean_cause)

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:606")
	var clock: Dictionary = q["clock"]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:607")
	clock["ticks_remaining"] = 0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:608")
	clock["days_remaining"] = 0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:609")
	clock["progress"] = 1.0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:610")
	clock["urgency_tier"] = "expired"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:611")
	q["clock"] = clock

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:613")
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

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:632")
	q["state"] = "moot"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:633")
	q["player_linked"] = false
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:634")
	q["resolved_by_slot"] = resolved_by_slot
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:635")
	q["closed_tick"] = current_tick
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:636")
	q["moot_cause"] = clean_cause
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:637")
	q["resolution"] = res_payload
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:638")
	q["branch_hash"] = compute_branch_hash(q)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:639")
	res_payload["branch_hash"] = String(q["branch_hash"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:640")
	q["resolution"] = res_payload
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:641")
	_quests[quest_id] = q

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolve_moot:643")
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
	var zzt := Time.get_ticks_usec()
	if not is_finite(world_stress) or world_stress < 0.0:
		return {"ok": false, "transition": "", "error": "invalid world_stress"}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:658")
	if not _quests.has(quest_id):
		return {"ok": false, "transition": ""}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:660")
	var q: Dictionary = _quests[quest_id]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:661")
	if String(q.get("state", "")) != "active":
		return {"ok": true, "transition": "", "prev_stage": "", "stage": "", "stage_changed": false}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:664")
	var clock: Dictionary = q["clock"]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:665")
	var prev_stage := String(clock.get("stage", "simmer"))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:666")
	var created_tick := int(clock.get("created_tick", 0))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:667")
	var due_tick := int(clock.get("due_tick", created_tick + TICKS_PER_DAY))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:668")
	var total_ticks := maxi(TICKS_PER_DAY, due_tick - created_tick)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:669")
	var ticks_remaining := maxi(0, due_tick - current_tick)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:670")
	var days_remaining := (ticks_remaining + TICKS_PER_DAY - 1) / TICKS_PER_DAY if ticks_remaining > 0 else 0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:671")
	var elapsed := clampi(current_tick - created_tick, 0, total_ticks)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:672")
	var progress := snappedf(clampf(float(elapsed) / float(total_ticks), 0.0, 1.0), 0.0001)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:673")
	var ladder_id := String(clock.get("clock_kind", "standard"))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:674")
	var ladder_def := catalog.get_clock_ladder(ladder_id)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:675")
	var stage_tok := _stage_for_progress(ladder_def, progress, "")

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:677")
	clock["ticks_remaining"] = ticks_remaining
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:678")
	clock["days_remaining"] = days_remaining
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:679")
	clock["elapsed_ticks"] = elapsed
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:680")
	clock["progress"] = progress
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:681")
	clock["stage"] = stage_tok
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:682")
	clock["urgency"] = _compute_urgency(float(clock.get("stakes", 0.5)) + clampf(world_stress * 0.25, 0.0, 0.35), stage_tok, float(elapsed) / float(TICKS_PER_DAY))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:683")
	clock["urgency_tier"] = compute_urgency_tier("active", stage_tok, ticks_remaining, days_remaining, progress, float(clock["urgency"]))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:684")
	q["clock"] = clock

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:686")
	if (progress >= 0.40 or stage_tok in ["boil", "crisis", "strike"]) and (q.get("active_complication", {}) as Dictionary).is_empty() and complication_rate > 0.0:
		_trigger_complication_if_ready(q, current_tick, false)

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:689")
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

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:737")
	q["branch_hash"] = compute_branch_hash(q)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:738")
	_quests[quest_id] = q
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd tick_quest:739")
	return {"ok": true, "transition": "", "prev_stage": prev_stage, "stage": stage_tok, "stage_changed": stage_tok != prev_stage}


func get_quest(quest_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_quests[quest_id] as Dictionary).duplicate(true) if _quests.has(quest_id) else {}


func get_all_quests() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd get_all_quests:748")
	var ids := _quests.keys()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd get_all_quests:749")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd get_all_quests:750")
	for qid in ids:
		out.append((_quests[qid] as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd get_all_quests:752")
	return out


func get_quests_by_state(state: String) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd get_quests_by_state:757")
	var ids := _quests.keys()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd get_quests_by_state:758")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd get_quests_by_state:759")
	for qid in ids:
		var q: Dictionary = _quests[qid]
		if String(q.get("state", "")) == state:
			out.append(q.duplicate(true))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd get_quests_by_state:763")
	return out


## Canonical SHA-256 branch hash via RealmRng.hash_variant (lossless int64!).
func compute_branch_hash(q: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var comp: Dictionary = q.get("active_complication", {}) if q.get("active_complication") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd compute_branch_hash:769")
	var res: Dictionary = q.get("resolution", {}) if q.get("resolution") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd compute_branch_hash:770")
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
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd compute_branch_hash:784")
	return _Rng.hash_variant(payload)


func engine_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return _Rng.hash_variant(_build_raw_save_dict())


# ------------------------------------------------------------------ SaveGame Envelope Persistence (QDIR)
## Lossless `$i64` JSON-safe Dictionary (ZERO var_to_bytes / store_var).
func to_save_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _Rng.encode_json_safe(_build_raw_save_dict(), false)


func from_save_dict(d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	from_save_dict_checked(d)


func to_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return to_save_dict()


func from_dict(data: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(from_save_dict_checked(data)["ok"])


func _build_raw_save_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var q_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_raw_save_dict:811")
	var ids := _quests.keys()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_raw_save_dict:812")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_raw_save_dict:813")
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
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_raw_save_dict:823")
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
	var zzt := Time.get_ticks_usec()
	if not (data is Dictionary):
		return {"ok": false, "error": "beat_engine snapshot must be a Dictionary"}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:840")
	var d: Dictionary = data
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:841")
	if String(d.get("format", "")) != "realm-m5-beat-engine":
		return {"ok": false, "error": "unsupported beat_engine format"}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:843")
	var ver_p := _parse_int64(d.get("schema_version", d.get("version", -1)))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:844")
	if not bool(ver_p["ok"]) or int(ver_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported beat_engine version"}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:847")
	var parsed_seed := 1
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:848")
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

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:861")
	var knob_check := validate_knobs({
		"clock_speed": d.get("clock_speed", 1.0),
		"twist_rate": d.get("twist_rate", 0.3),
		"dark_events": d.get("dark_events_knob", 1.0),
		"gore_tier": d.get("gore_tier", "low"),
		"complication_rate": d.get("complication_rate", 1.0),
	})
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:868")
	if not bool(knob_check["ok"]):
		return {"ok": false, "error": String(knob_check["error"])}

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:871")
	var raw_q: Variant = d.get("quests", null)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:872")
	if not (raw_q is Dictionary):
		return {"ok": false, "error": "missing beat_engine quests Dictionary"}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:874")
	var parsed_quests: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:875")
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

	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:1025")
	world_seed = parsed_seed
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:1026")
	clock_speed = float(knob_check["clock_speed"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:1027")
	twist_rate = float(knob_check["twist_rate"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:1028")
	dark_events_knob = float(knob_check["dark_events"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:1029")
	gore_tier = String(knob_check["gore_tier"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:1030")
	complication_rate = float(knob_check["complication_rate"])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:1031")
	_quests = parsed_quests
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd from_save_dict_checked:1032")
	return {"ok": true, "error": ""}


# ------------------------------------------------------------------ Internal Helpers
func _select_frame_template(sit_kind: String, sid: int, tick: int, recent_templates: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var allow_dark := dark_events_knob > 0.0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1038")
	var cands := catalog.templates_for_situation(sit_kind, "frame", allow_dark)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1039")
	if cands.is_empty():
		cands = catalog.templates_for_situation(sit_kind, "", allow_dark)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1041")
	if cands.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1043")
	var filtered: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1044")
	for tid: String in cands:
		var tpl: Dictionary = catalog.all_templates[tid]
		if not String(tpl.get("opened_by", "")).is_empty():
			continue
		filtered.append(tid)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1049")
	if not filtered.is_empty():
		cands = filtered
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1051")
	var weights: Array = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1052")
	for tid: String in cands:
		var tpl: Dictionary = catalog.all_templates[tid]
		var w := _parse_weight(tpl.get("weight", 1.0))
		if bool(tpl.get("_is_dark", false)):
			w *= dark_events_knob
		if tid in recent_templates:
			w *= 0.25
		weights.append(maxf(0.01, w))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1060")
	var chosen_idx := _Rng.pick_weighted_index(weights, world_seed, sid, _Rng.STREAM_QST_BEAT, tick, 1)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_frame_template:1061")
	return cands[clampi(chosen_idx, 0, cands.size() - 1)]


func _select_twist_template(sit_kind: String, frame_id: String, sid: int, tick: int, recent_templates: Array) -> String:
	var zzt := Time.get_ticks_usec()
	if not _Rng.draw_chance(world_seed, sid, _Rng.STREAM_QST_TWIST, tick, 0, twist_rate):
		return ""
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_twist_template:1067")
	var allow_dark := dark_events_knob > 0.0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_twist_template:1068")
	var raw_cands := catalog.templates_for_situation(sit_kind, "twist", allow_dark)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_twist_template:1069")
	var cands: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_twist_template:1070")
	for tid: String in raw_cands:
		var tpl: Dictionary = catalog.all_templates[tid]
		if tid != frame_id and String(tpl.get("opened_by", "")).is_empty():
			cands.append(tid)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_twist_template:1074")
	if cands.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_twist_template:1076")
	var weights: Array = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_twist_template:1077")
	for tid: String in cands:
		var tpl: Dictionary = catalog.all_templates[tid]
		var w := _parse_weight(tpl.get("weight", 0.8))
		if bool(tpl.get("_is_dark", false)):
			w *= dark_events_knob
		if tid in recent_templates:
			w *= 0.25
		weights.append(maxf(0.01, w))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_twist_template:1085")
	var chosen_idx := _Rng.pick_weighted_index(weights, world_seed, sid, _Rng.STREAM_QST_TWIST, tick, 1)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _select_twist_template:1086")
	return cands[clampi(chosen_idx, 0, cands.size() - 1)]


func _trigger_complication_if_ready(q: Dictionary, current_tick: int, force_pick: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var comps: Array = q.get("complications", [])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1091")
	if comps.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1093")
	var sid := int(q.get("situation_id", 0))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1094")
	var trigger_prob := clampf(0.55 * complication_rate, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1095")
	if not force_pick and not _Rng.draw_chance(world_seed, sid, _Rng.STREAM_QST_COMPLICATION, current_tick, 2, trigger_prob):
		return
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1097")
	var chosen_idx := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_COMPLICATION, 300, 0, 0, comps.size() - 1)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1098")
	var ce: Dictionary = comps[chosen_idx]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1099")
	ce["active"] = true
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1100")
	if int(ce.get("surfaced_tick", -1)) < 0:
		ce["surfaced_tick"] = current_tick
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1102")
	comps[chosen_idx] = ce
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1103")
	q["complications"] = comps
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _trigger_complication_if_ready:1104")
	q["active_complication"] = ce.duplicate(true)


## The active theme's resolution branches per situation kind (shared; do not change it).
static func resolution_branches() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k: Variant = _ThemeData.table(RESOLUTION_BRANCHES_REL).get("kinds", {})
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd resolution_branches:1110")
	return k if k is Dictionary else {}


## The active theme's beat-engine prose beside the branches (same file, "prose"): the callback line (`%s` place,
## solver), who settles a quest left alone, contest prizes, the fallback official. Shared; do not change it.
static func beat_prose() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = _ThemeData.table(RESOLUTION_BRANCHES_REL).get("prose", {})
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd beat_prose:1117")
	return v if v is Dictionary else {}


static func _prose_list(key: String, fallback: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var v: Variant = beat_prose().get(key, fallback)
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _prose_list:1122")
	return v if v is Array and not (v as Array).is_empty() else fallback


func _build_resolution_options(sit_kind: String, sid: int, bindings: Dictionary, bundle: Dictionary) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var kinds: Dictionary = resolution_branches()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_resolution_options:1127")
	var defs_v: Variant = kinds.get(sit_kind, kinds.get("shortage", []))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_resolution_options:1128")
	var defs: Array = defs_v if defs_v is Array else []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_resolution_options:1129")
	var app_pitches: Dictionary = bundle.get("approaches", {}) if bundle.get("approaches") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_resolution_options:1130")
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_resolution_options:1131")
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
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _build_resolution_options:1160")
	return out


## Whom and what the words of quest `sid` name when its situation names nobody: the two it concerns and the lost thing
## (ValleyPleas puts the same people before the player). Drawn, not kept: the same quest always names the same.
func drawn_names(sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {
		"s0": String(_Rng.pick_from(_QuestNames.male_given_names(), world_seed, sid, _Rng.STREAM_QST_BEAT, 3, 0)),
		"s1": String(_Rng.pick_from(_QuestNames.female_given_names(), world_seed, sid, _Rng.STREAM_QST_BEAT, 4, 0)),
		"item": String(_Rng.pick_from(catalog.nouns.get("tokens", ["a tin ring"]), world_seed, sid, _Rng.STREAM_QST_BEAT, 22, 0)),
	}


## The goods quest `sid` names, by their row in the first eight.
func drawn_good(sid: int, good_idx: int) -> String:
	var zzt := Time.get_ticks_usec()
	var id: String = _Catalog.BASIC8_GOODS[clampi(good_idx, 0, _Catalog.BASIC8_GOODS.size() - 1)]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd drawn_good:1176")
	var by_tag: Dictionary = catalog.nouns.get("goods_by_tag", {}) if catalog.nouns.get("goods_by_tag") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd drawn_good:1177")
	var pool: Array = by_tag.get(String(_Catalog.GOOD_TO_TAG.get(id, "food")), [id])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd drawn_good:1178")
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
		subj0 = String(drawn_names(sid)["s0"]) + " of " + place_name
	if subj1.is_empty():
		subj1 = String(drawn_names(sid)["s1"]) + " of " + place_name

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
	var zzt := Time.get_ticks_usec()
	var names: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _pick_other_settlement:1320")
	var keys := setl_names.keys()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _pick_other_settlement:1321")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _pick_other_settlement:1322")
	for k in keys:
		if int(k) != exclude_id:
			names.append(String(setl_names[k]))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _pick_other_settlement:1325")
	if names.is_empty():
		return "Highford"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _pick_other_settlement:1327")
	return String(_Rng.pick_from(names, world_seed, sid, _Rng.STREAM_QST_BEAT, 30, 0))


func _pick_job_source(sit_kind: String, is_dark: bool, sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	if is_dark or sit_kind == "heresy":
		return "temple_duty"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _pick_job_source:1333")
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
	var zzt := Time.get_ticks_usec()
	if v is float or v is int:
		return maxf(0.1, float(v))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _parse_weight:1350")
	return 0.7


static func _stage_for_progress(ladder_def: Dictionary, progress: float, override_stage: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not override_stage.is_empty():
		return override_stage
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _stage_for_progress:1356")
	var stages: Array = ladder_def.get("stages", [])
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _stage_for_progress:1357")
	if stages.is_empty():
		return "simmer"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _stage_for_progress:1359")
	var chosen := String((stages[0] as Dictionary).get("id", "simmer"))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _stage_for_progress:1360")
	for st_v in stages:
		if st_v is Dictionary:
			var st: Dictionary = st_v
			if progress >= float(st.get("at", 0.0)):
				chosen = String(st.get("id", chosen))
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _stage_for_progress:1365")
	return chosen


static func _compute_urgency(stakes: float, stage_tok: String, days_open: float) -> float:
	var zzt := Time.get_ticks_usec()
	var mult := 0.35
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _compute_urgency:1370")
	match stage_tok:
		"hidden": mult = 0.20
		"simmer": mult = 0.35
		"boil": mult = 0.60
		"crisis", "strike": mult = 0.85
		"due": mult = 1.0
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _compute_urgency:1376")
	return snappedf(clampf(stakes * mult + days_open * 0.02, 0.0, 1.0), 0.0001)


static func compute_urgency_tier(state: String, stage: String, ticks_remaining: int, days_remaining: int, progress: float, urgency: float) -> String:
	var zzt := Time.get_ticks_usec()
	if state != "active" or ticks_remaining <= 0 or stage == "due":
		return "expired"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd compute_urgency_tier:1382")
	if stage in ["crisis", "strike"] or days_remaining <= 2 or urgency >= 0.72:
		return "critical"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd compute_urgency_tier:1384")
	if stage == "boil" or progress >= 0.40 or urgency >= 0.45:
		return "pressing"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd compute_urgency_tier:1386")
	return "calm"


static func _stance_for_stage(stage_tok: String, quest_state: String) -> String:
	var zzt := Time.get_ticks_usec()
	if quest_state in ["failed", "closed"]:
		return "bitter_or_grieving"
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _stance_for_stage:1392")
	match stage_tok:
		"hidden": return "guarded"
		"simmer": return "calm_ask"
		"boil": return "pleading"
		"crisis": return "desperate"
		"strike": return "angry"
		"due": return "bitter_or_grieving"
		_: return "calm_ask"


static func _match_possessive_pronoun(text: String, person_name: String) -> String:
	var zzt := Time.get_ticks_usec()
	var given := person_name.split(" ")[0]
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _match_possessive_pronoun:1404")
	if given in _QuestNames.female_given_names():
		return text.replace("what is his.", "what is hers.")
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _match_possessive_pronoun:1406")
	if given in _QuestNames.male_given_names():
		return text.replace("what is hers.", "what is his.")
	zzt = LoadTrace.zz(zzt, "m5_beat_engine.gd _match_possessive_pronoun:1408")
	return text.replace("what is his.", "what is theirs.").replace("what is hers.", "what is theirs.")
