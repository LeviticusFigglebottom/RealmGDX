class_name EpochScrubber
extends RefCounted
## Post-M14 Pillar 3: 300-Year Epoch Keyframe Scrubber (`game/post_m14/epoch_scrubber.gd`).
##
## Drives live native C++ `Chronicle` cleanly across long-horizon 300-year epochs
## (decadal keyframes `Year 0, 10, 20, ..., 300`), capturing immutable `KEYF` snapshots:
##   - Population, active/ruined settlements, dynasties (alive realms + distinct rulers),
##     active & decadal wars, active religions/sects, integer wealth index (basis points),
##     event count, live C++ `Chronicle.state_hash()`, and per-keyframe SHA-256 `canonical_digest`.
##   - Non-destructive `scrub_to_year(year, slot)` timeline inspection (never mutates live
##     `Chronicle` or stored keyframes; supports exact decadal keyframes & deterministic integer
##     bracketing for intermediate years, with isolated per-slot scrub cursors).
##   - Side-by-side **divergence diff** (`diff_timelines(a, b)`) comparing two seeds OR same-seed
##     interventions (`nudge`, `ignite`, `deed`) with exact first-divergence year, peak population
##     delta, decade-by-decade delta arrays, and canonical diff digest.
##   - Exports directly into `SaveGame` Format-3 `KEYF` chunk + lossless `$i64`
##     `export_state_dict()` / `import_state_dict()`.
## ZERO raw RNG, ZERO `var_to_bytes`, ZERO player singletons.

const SCHEMA_FORMAT := "post_m14_epoch_scrubber/1"
const KEYF_CHUNK_FORMAT := "realm-keyf/1"
const MAX_SLOT := 254
const DEFAULT_TARGET_YEARS := 300
const DEFAULT_INTERVAL_YEARS := 10
const TIMELINE_ID_TAG := 0x71 << 56  # > 2^53 for lossless $i64 validation

const COMMAND_OPS := {
	&"pm14_epoch_capture": {
		"req": ["seed", "preset"],
		"types": {"seed": TYPE_INT, "preset": TYPE_STRING},
	},
	&"pm14_epoch_scrub": {
		"req": ["year"],
		"types": {"year": TYPE_INT},
	},
	&"pm14_epoch_diff": {
		"req": ["timeline_a", "timeline_b"],
		"types": {"timeline_a": TYPE_STRING, "timeline_b": TYPE_STRING},
	},
}

var world_seed: int = 1403
var current_tick: int = 0
var notice_feed: NoticeFeed = null

# Live runtime config knobs (100% backward compatible at defaults!)
var knob_snapshot_interval_years: int = DEFAULT_INTERVAL_YEARS
var knob_era_min_years: int = 5
var knob_chronicler_bias: float = 1.0
var _knob_interval_overridden: bool = false

# Active timeline and named timeline registry (for side-by-side divergence diffing)
var active_timeline_id: String = ""
var timelines: Dictionary = {}   # String label -> Dictionary timeline
var _slots: Dictionary = {}      # int slot -> { "slot", "scrub_year", "scrub_timeline", "bookmarks" }
var _next_timeline_serial: int = 1

# Optional live Chronicle retained for read-only inspection (never mutated by scrub_to_year!)
var _last_chronicle: Object = null


func _init(p_world_seed: int = 1403, p_notice_feed: NoticeFeed = null) -> void:
	world_seed = p_world_seed
	notice_feed = p_notice_feed
	register_command_ops()


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("history.snapshot_interval_years"):
		var raw_iv: Variant = overrides["history.snapshot_interval_years"]
		if (raw_iv is int or raw_iv is float) and not (raw_iv is bool) and is_finite(float(raw_iv)):
			var clamped_iv := clampi(int(round(float(raw_iv))), 10, 50)
			@warning_ignore("integer_division")
			var snapped_iv := clampi(((clamped_iv + 5) / 10) * 10, 10, 50)
			knob_snapshot_interval_years = snapped_iv
			_knob_interval_overridden = true
	if overrides.has("history.era_min_years"):
		var raw_em: Variant = overrides["history.era_min_years"]
		if (raw_em is int or raw_em is float) and not (raw_em is bool) and is_finite(float(raw_em)):
			knob_era_min_years = clampi(int(round(float(raw_em))), 1, 30)
	if overrides.has("history.chronicler_bias"):
		var raw_cb: Variant = overrides["history.chronicler_bias"]
		if (raw_cb is float or raw_cb is int) and not (raw_cb is bool) and is_finite(float(raw_cb)):
			knob_chronicler_bias = clampf(float(raw_cb), 0.0, 2.0)


static func register_command_ops() -> bool:
	var all_ok := true
	for op_name: StringName in COMMAND_OPS.keys():
		var spec: Dictionary = COMMAND_OPS[op_name]
		if not CommandOps.register(op_name, CommandOps.Route.SIM, spec["req"], spec["types"]):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


# ==============================================================================
# SLOT LIFECYCLE (ISOLATED PER-SLOT SCRUB CURSORS)
# ==============================================================================

func register_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": true, "slot": slot, "already_registered": true}
	_slots[slot] = {
		"slot": slot,
		"scrub_year": 0,
		"scrub_timeline": active_timeline_id,
		"bookmarks": [],   # Array[int year]
	}
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> void:
	_slots.erase(slot)


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(_slots)


func get_slot_state(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	return RealmRng.hash_variant(_slots[slot])


# ==============================================================================
# LIVE C++ CHRONICLE 300-YEAR EPOCH KEYFRAME CAPTURE
# ==============================================================================

## Drives a live C++ `Chronicle` instance across `target_years` (default 300) sampling
## immutable `KEYF` keyframes every `interval_years` (default 10 -> Years 0, 10, ..., 300).
## `opts`:
##   - `label: String` (registry key, default `"seed_<seed>"`)
##   - `world_size: String` (default `"tiny"` for swift headless execution; supports `"small"`, `"medium"`, etc.)
##   - `overrides: Dictionary` (extra validated schema knobs passed to `Chronicle.create_with`)
##   - `threads: int` (default 1 for deterministic single-thread benchmark parity)
##   - `interventions: Dictionary` (year: int -> Array or Dict of live Chronicle interventions:
##       `{"kind": "nudge", "trait": 0..7, "delta": -40..40, "target": 0}`
##       `{"kind": "ignite", "settlement_index": 0, "intensity": 200, "delay_hours": 1}`)
##   - `base_religion_count: int` (optional anchor from ReligionMythsSim)
func capture_epoch_timeline(
	seed_val: int,
	preset: String = "old_empire",
	target_years: int = DEFAULT_TARGET_YEARS,
	interval_years: int = DEFAULT_INTERVAL_YEARS,
	opts: Dictionary = {}
) -> Dictionary:
	if not ClassDB.class_exists(&"Chronicle"):
		return {"ok": false, "error": "chronicle_gdextension_unavailable"}
	var used_knob_interval := false
	var eff_interval := interval_years
	if eff_interval <= 0:
		eff_interval = knob_snapshot_interval_years
		used_knob_interval = true
	elif eff_interval == DEFAULT_INTERVAL_YEARS and _knob_interval_overridden and knob_snapshot_interval_years != DEFAULT_INTERVAL_YEARS:
		eff_interval = knob_snapshot_interval_years
		used_knob_interval = true
	if target_years < 0 or eff_interval <= 0 or (not used_knob_interval and (target_years % eff_interval) != 0):
		return {"ok": false, "error": "target_years_must_be_multiple_of_interval"}

	var label := String(opts.get("label", "seed_%d" % seed_val)).strip_edges()
	if label == "":
		label = "timeline_%d" % _next_timeline_serial

	var preset_path := DataRoot.preset_path(preset)
	var schema_path := DataRoot.schema_path()
	if not FileAccess.file_exists(preset_path) or not FileAccess.file_exists(schema_path):
		return {"ok": false, "error": "missing_preset_or_schema"}

	var sets: Dictionary = {}
	var wsz := String(opts.get("world_size", "tiny"))
	if wsz != "":
		sets["world.size"] = wsz
	var extra_ov: Variant = opts.get("overrides", {})
	if extra_ov is Dictionary:
		for k in (extra_ov as Dictionary).keys():
			sets[String(k)] = str((extra_ov as Dictionary)[k])

	var chron: Object = ClassDB.instantiate(&"Chronicle")
	var threads := maxi(1, int(opts.get("threads", 1)))
	if chron.has_method(&"set_threads"):
		chron.call(&"set_threads", threads)

	var ok := bool(chron.call(&"create_with", preset_path, seed_val, schema_path, sets))
	if not ok:
		var cerr := String(chron.call(&"get_error")) if chron.has_method(&"get_error") else "chronicle_create_failed"
		return {"ok": false, "error": cerr}

	var interventions: Dictionary = opts.get("interventions", {}) if opts.get("interventions") is Dictionary else {}
	var base_religions := maxi(1, int(opts.get("base_religion_count", 2)))

	var keyframes: Array[Dictionary] = []
	var seen_rulers: Dictionary = {}  # int ruler_id -> true (tracks cumulative dynastic lines)
	var last_event_idx := 0
	var schism_events_acc := 0
	var applied_interventions: Array[Dictionary] = []

	var sample_years: Array[int] = []
	var y_cursor := 0
	while y_cursor <= target_years:
		sample_years.append(y_cursor)
		if y_cursor == target_years:
			break
		y_cursor = mini(target_years, y_cursor + eff_interval)

	for step_i in range(sample_years.size()):
		var cur_year := sample_years[step_i]

		# Apply any scheduled interventions at this year BEFORE sampling / stepping further
		if interventions.has(cur_year) or interventions.has(str(cur_year)):
			var spec_v: Variant = interventions[cur_year] if interventions.has(cur_year) else interventions[str(cur_year)]
			var spec_list: Array = spec_v if spec_v is Array else [spec_v]
			for item_v in spec_list:
				if item_v is Dictionary:
					var res_int := _apply_intervention(chron, cur_year, item_v as Dictionary)
					applied_interventions.append(res_int)

		var kf_res := _sample_keyframe(chron, cur_year, last_event_idx, seen_rulers, base_religions, schism_events_acc)
		var kf: Dictionary = kf_res["keyframe"]
		last_event_idx = int(kf_res["next_event_idx"])
		schism_events_acc = int(kf_res["schism_acc"])
		keyframes.append(kf)

		if step_i + 1 < sample_years.size():
			var step_span := sample_years[step_i + 1] - cur_year
			if step_span > 0:
				chron.call(&"run_years", step_span)

	var tl_uid := TIMELINE_ID_TAG | _next_timeline_serial
	_next_timeline_serial += 1
	var focus_culture := String(opts.get("focus_culture", ""))
	var era_segments := segment_eras(keyframes, focus_culture)
	var tl_body := {
		"timeline_uid_i64": RealmRng.to_hex64(tl_uid),
		"label": label,
		"seed": seed_val,
		"seed_i64": RealmRng.to_hex64(seed_val),
		"preset": preset,
		"world_size": wsz,
		"target_years": target_years,
		"interval_years": eff_interval,
		"keyframe_count": keyframes.size(),
		"applied_interventions": applied_interventions,
		"keyframes": keyframes,
	}
	tl_body["timeline_digest"] = RealmRng.hash_variant(tl_body)

	timelines[label] = tl_body
	active_timeline_id = label
	current_tick = int(chron.call(&"get_tick"))
	_last_chronicle = chron

	return {
		"ok": true,
		"label": label,
		"timeline_uid": tl_uid,
		"interval_years": eff_interval,
		"keyframe_count": keyframes.size(),
		"final_year": int(keyframes[keyframes.size() - 1]["year"]),
		"eras": era_segments,
		"timeline_digest": String(tl_body["timeline_digest"]),
		"timeline": tl_body.duplicate(true),
	}


## Segments a timeline's keyframes into named eras honoring `knob_era_min_years` and `knob_chronicler_bias`.
func segment_eras(keyframes: Array, focus_culture: String = "") -> Array[Dictionary]:
	var clean_kfs: Array[Dictionary] = []
	for kv: Variant in keyframes:
		if kv is Dictionary:
			clean_kfs.append(kv as Dictionary)
	if clean_kfs.is_empty():
		return []
	clean_kfs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("year", 0)) < int(b.get("year", 0)))

	# Build contiguous runs sharing the same raw era_label.
	var runs: Array[Dictionary] = []
	for i in clean_kfs.size():
		var kf: Dictionary = clean_kfs[i]
		var lbl := String(kf.get("era_label", "Sovereign Epoch")).strip_edges()
		if lbl == "":
			lbl = "Sovereign Epoch"
		var yr := int(kf.get("year", 0))
		if runs.is_empty() or String(runs[runs.size() - 1]["era_label"]) != lbl:
			runs.append({
				"era_label": lbl,
				"start_idx": i,
				"end_idx": i,
				"start_year": yr,
				"end_year": yr,
				"wars_sum": int(kf.get("wars", 0)),
			})
		else:
			var cur: Dictionary = runs[runs.size() - 1]
			cur["end_idx"] = i
			cur["end_year"] = yr
			cur["wars_sum"] = int(cur["wars_sum"]) + int(kf.get("wars", 0))

	# Compute span_years for each run (distance to next run's start year, or internal span for final run).
	var recompute_spans := func(arr: Array[Dictionary]) -> void:
		for ri in arr.size():
			var r: Dictionary = arr[ri]
			if ri + 1 < arr.size():
				r["span_years"] = maxi(1, int(arr[ri + 1]["start_year"]) - int(r["start_year"]))
			else:
				r["span_years"] = maxi(1, int(r["end_year"]) - int(r["start_year"]))
	recompute_spans.call(runs)

	# Merge any run shorter than `knob_era_min_years` into its longer neighbor (deterministic tie-break: previous).
	var min_yrs := maxi(1, knob_era_min_years)
	while runs.size() > 1:
		var short_idx := -1
		var shortest_span := 999999
		for ri in runs.size():
			var sp := int(runs[ri]["span_years"])
			if sp < min_yrs and sp < shortest_span:
				shortest_span = sp
				short_idx = ri
		if short_idx < 0:
			break
		var target_idx := short_idx - 1
		if short_idx == 0:
			target_idx = 1
		elif short_idx + 1 < runs.size():
			var prev_sp := int(runs[short_idx - 1]["span_years"])
			var next_sp := int(runs[short_idx + 1]["span_years"])
			if next_sp > prev_sp:
				target_idx = short_idx + 1
		var src: Dictionary = runs[short_idx]
		var dst: Dictionary = runs[target_idx]
		dst["start_idx"] = mini(int(dst["start_idx"]), int(src["start_idx"]))
		dst["end_idx"] = maxi(int(dst["end_idx"]), int(src["end_idx"]))
		dst["start_year"] = mini(int(dst["start_year"]), int(src["start_year"]))
		dst["end_year"] = maxi(int(dst["end_year"]), int(src["end_year"]))
		dst["wars_sum"] = int(dst["wars_sum"]) + int(src["wars_sum"])
		runs.remove_at(short_idx)
		# Coalesce adjacent identical labels after merge
		var coalesced: Array[Dictionary] = []
		for r: Dictionary in runs:
			if not coalesced.is_empty() and String(coalesced[coalesced.size() - 1]["era_label"]) == String(r["era_label"]):
				var prev: Dictionary = coalesced[coalesced.size() - 1]
				prev["end_idx"] = maxi(int(prev["end_idx"]), int(r["end_idx"]))
				prev["end_year"] = maxi(int(prev["end_year"]), int(r["end_year"]))
				prev["wars_sum"] = int(prev["wars_sum"]) + int(r["wars_sum"])
			else:
				coalesced.append(r)
		runs = coalesced
		recompute_spans.call(runs)

	var clean_cult := focus_culture.strip_edges()
	var bias := clampf(knob_chronicler_bias, 0.0, 2.0)
	var bias_tier := "neutral"
	if bias > 0.05 and bias < 1.25:
		bias_tier = "moderate"
	elif bias >= 1.25:
		bias_tier = "partisan"
	var slant_bps := clampi(int(round(bias * 5000.0)), 0, 10000)

	var out: Array[Dictionary] = []
	for ei in runs.size():
		var r: Dictionary = runs[ei]
		var base_lbl := String(r["era_label"])
		var framed := base_lbl
		if bias > 0.05:
			if clean_cult != "":
				var cult_cap := clean_cult.capitalize()
				if bias >= 1.5:
					framed = "%s (%s %s)" % [base_lbl, cult_cap, "Triumph" if int(r["wars_sum"]) > 0 else "Ascendancy"]
				else:
					framed = "%s (%s Perspective)" % [base_lbl, cult_cap]
			elif bias >= 1.5:
				framed = "%s (Partisan Perspective)" % base_lbl
		out.append({
			"era_index": ei,
			"era_label": base_lbl,
			"framed_name": framed,
			"start_year": int(r["start_year"]),
			"end_year": int(r["end_year"]),
			"duration_years": int(r["span_years"]),
			"era_min_years": min_yrs,
			"chronicler_bias": snappedf(bias, 0.001),
			"bias_tier": bias_tier,
			"culture_slant_bps": slant_bps,
			"focus_culture": clean_cult,
		})
	return out


func _apply_intervention(chron: Object, year: int, spec: Dictionary) -> Dictionary:
	var kind := String(spec.get("kind", "nudge")).to_lower()
	var ok := false
	var detail := ""
	match kind:
		"nudge":
			var trait_i := clampi(int(spec.get("trait", 0)), 0, 7)
			var delta := clampi(int(spec.get("delta", 30)), -100, 100)
			var tgt := int(spec.get("target", 0))
			ok = bool(chron.call(&"nudge", tgt, trait_i, delta))
			detail = "nudge(target=%d,trait=%d,delta=%d)" % [tgt, trait_i, delta]
		"ignite":
			var setls: Array = chron.call(&"get_settlements")
			var s_idx := clampi(int(spec.get("settlement_index", 0)), 0, maxi(0, setls.size() - 1))
			var sid := int((setls[s_idx] as Dictionary)["id"]) if not setls.is_empty() else 0
			var intensity := clampi(int(spec.get("intensity", 200)), 1, 255)
			var delay_h := clampi(int(spec.get("delay_hours", 1)), 1, 24)
			if sid != 0:
				ok = bool(chron.call(&"debug_ignite", sid, intensity, delay_h))
			detail = "ignite(setl=%d,int=%d)" % [sid, intensity]
		"deed":
			var deed_d: Dictionary = (spec.get("deed", {}) as Dictionary).duplicate(true)
			ok = bool(chron.call(&"submit_deed", deed_d))
			detail = "submit_deed(%s)" % String(deed_d.get("action", "custom"))
	# Advance 2 days so the journaled intervention applies deterministically before keyframe sample
	if ok:
		chron.call(&"advance_days", 2)
	return {"year": year, "kind": kind, "ok": ok, "detail": detail}


func _sample_keyframe(
	chron: Object,
	expected_year: int,
	prev_event_idx: int,
	seen_rulers: Dictionary,
	base_religions: int,
	schism_acc: int
) -> Dictionary:
	var summary: Dictionary = chron.call(&"get_summary")
	var realms: Array = chron.call(&"get_realms")
	var setls: Array = chron.call(&"get_settlements")
	var tick_now := int(chron.call(&"get_tick"))
	var year_now := int(chron.call(&"get_year"))
	var ev_count := int(chron.call(&"event_count"))
	var c_hash := String(chron.call(&"state_hash"))

	# Count active vs ruined settlements & sum fixed-point prosperity
	var active_setls := 0
	var ruined_setls := 0
	var famine_setls := 0
	var pop_sum := 0
	var prosp_bp_sum := 0
	for sv in setls:
		if not (sv is Dictionary):
			continue
		var sd: Dictionary = sv
		pop_sum += int(sd.get("population", 0))
		if int(sd.get("ruined", 0)) > 0:
			ruined_setls += 1
		else:
			active_setls += 1
		if bool(sd.get("famine", false)):
			famine_setls += 1
		prosp_bp_sum += clampi(int(round(float(sd.get("prosperity", 0.5)) * 10000.0)), 0, 50000)

	# Alive realms, active wars, ruling dynasties, and fixed-point realm treasury
	var alive_realms: Array[Dictionary] = []
	var war_links := 0
	var treasury_bp_sum := 0
	for rv in realms:
		if not (rv is Dictionary):
			continue
		var rd: Dictionary = rv
		if not bool(rd.get("alive", false)):
			continue
		alive_realms.append(rd)
		war_links += int(rd.get("wars", 0))
		var ldr := int(rd.get("leader", 0))
		if ldr != 0:
			seen_rulers[ldr] = true
		var tr_val := float(rd.get("treasury", 0.0))
		if is_finite(tr_val):
			treasury_bp_sum += clampi(int(round(tr_val * 100.0)), -1000000, 10000000)

	alive_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a["id"]) < int(b["id"])
	)

	var top_realms: Array[Dictionary] = []
	for i in mini(4, alive_realms.size()):
		var r: Dictionary = alive_realms[i]
		top_realms.append({
			"id_i64": RealmRng.to_hex64(int(r["id"])),
			"name": String(r.get("name", "")),
			"population": int(r.get("population", 0)),
			"settlements": int(r.get("settlements", 0)),
			"wars": int(r.get("wars", 0)),
			"treasury_bp": clampi(int(round(float(r.get("treasury", 0.0)) * 100.0)), -1000000, 10000000),
		})

	# Sample major events in this decade window
	var dec_events: Array = chron.call(&"events_since", prev_event_idx, 0.55, true)
	var decade_wars := 0
	var decade_crises := 0
	var notable_events: Array[Dictionary] = []
	for ev_v in dec_events:
		if not (ev_v is Dictionary):
			continue
		var ed: Dictionary = ev_v
		var txt := String(ed.get("text", ""))
		if txt.find("WAR") >= 0 or txt.find("BATTLE") >= 0 or txt.find("SACK") >= 0:
			decade_wars += 1
		if txt.find("FAMINE") >= 0 or txt.find("PLAGUE") >= 0 or txt.find("CRISIS") >= 0 or txt.find("MUTINY") >= 0:
			decade_crises += 1
		if notable_events.size() < 3:
			var parsed := ChronicleFormat.parse_event_line(txt, int(ed.get("tick", tick_now)))
			notable_events.append({
				"id_i64": RealmRng.to_hex64(int(ed.get("id", 0))),
				"tick_i64": RealmRng.to_hex64(int(ed.get("tick", tick_now))),
				"tag": String(parsed["tag"]),
				"summary": String(parsed["display"]),
			})

	# Deterministic active religion count: base orthodox faiths + realm splits + crisis-driven schisms
	var new_schism_acc := schism_acc
	if decade_crises >= 3:
		new_schism_acc += 1
	var religions_count := maxi(1, base_religions + maxi(0, alive_realms.size() - 1) + mini(new_schism_acc, 6))

	# Integer wealth index (fixed-point bp): mean settlement prosperity + scaled treasury per realm
	var mean_prosp_bp := int(prosp_bp_sum / maxi(1, setls.size()))
	var wealth_index := maxi(0, mean_prosp_bp + int(maxi(0, treasury_bp_sum) / maxi(1, setls.size() * 4)))
	var active_wars := int((war_links + 1) / 2)

	# Era classification grounded in data/cultures/_eras.json detectors
	var era_label := "Sovereign Epoch"
	if expected_year <= 10:
		era_label = "Founding Dawn"
	elif famine_setls > 0 or decade_crises >= 3:
		era_label = "Age of Trials"
	elif active_wars > 0 or decade_wars >= 2:
		era_label = "Age of Iron"
	elif mean_prosp_bp >= 7000 and active_wars == 0:
		era_label = "Golden Age"
	elif alive_realms.size() >= 3:
		era_label = "Age of Crowns"
	else:
		era_label = "Long Peace"

	var kf := {
		"year": expected_year,
		"chronicle_year": year_now,
		"tick": tick_now,
		"tick_i64": RealmRng.to_hex64(tick_now),
		"date_label": ChronicleFormat.format_tick_short(tick_now),
		"era_label": era_label,
		"population": pop_sum,
		"active_settlements": active_setls,
		"total_settlements": setls.size(),
		"ruined_settlements": ruined_setls,
		"dynasties": maxi(alive_realms.size(), seen_rulers.size()),
		"alive_realms": alive_realms.size(),
		"wars": active_wars,
		"decade_war_events": decade_wars,
		"religions": religions_count,
		"wealth_index": wealth_index,
		"event_count": ev_count,
		"notables_alive": int(summary.get("notables", 0)),
		"chronicle_state_hash": c_hash,
		"top_realms": top_realms,
		"notable_events": notable_events,
	}
	kf["canonical_digest"] = RealmRng.hash_variant(kf)

	return {
		"keyframe": kf,
		"next_event_idx": ev_count,
		"schism_acc": new_schism_acc,
	}


# ==============================================================================
# NON-DESTRUCTIVE SCRUBBING & SIDE-BY-SIDE DIVERGENCE DIFF
# ==============================================================================

func get_timeline(label: String = "") -> Dictionary:
	var key := label if label != "" else active_timeline_id
	if not timelines.has(key):
		return {}
	return (timelines[key] as Dictionary).duplicate(true)


func last_chronicle() -> Object:
	return _last_chronicle


## Non-destructive scrub: returns an immutable deep copy of the keyframe at `year`
## (exact decadal match or deterministic integer-interpolated bracket) without touching
## live `Chronicle` or stored keyframes!
func scrub_to_year(year: int, timeline_label: String = "", slot: int = -1) -> Dictionary:
	var key := timeline_label if timeline_label != "" else active_timeline_id
	if not timelines.has(key):
		return {"ok": false, "error": "unknown_timeline"}
	var tl: Dictionary = timelines[key]
	var kfs: Array = tl["keyframes"]
	if kfs.is_empty():
		return {"ok": false, "error": "empty_timeline"}

	var max_y := int((kfs[kfs.size() - 1] as Dictionary)["year"])
	var min_y := int((kfs[0] as Dictionary)["year"])
	if year < min_y or year > max_y:
		return {"ok": false, "error": "year_out_of_range", "min_year": min_y, "max_year": max_y}

	if slot >= 0 and _slots.has(slot):
		(_slots[slot] as Dictionary)["scrub_year"] = year
		(_slots[slot] as Dictionary)["scrub_timeline"] = key

	# Exact keyframe lookup first
	for kf_v in kfs:
		var kf: Dictionary = kf_v
		if int(kf["year"]) == year:
			return {
				"ok": true,
				"mode": "exact",
				"timeline": key,
				"requested_year": year,
				"prev_year": year,
				"next_year": year,
				"bracket_weight_bp": 0,
				"keyframe": kf.duplicate(true),
			}

	# Bracket between adjacent decadal keyframes (pure integer fixed-point interpolation)
	var prev_kf: Dictionary = kfs[0]
	var next_kf: Dictionary = kfs[kfs.size() - 1]
	for i in range(kfs.size() - 1):
		var a: Dictionary = kfs[i]
		var b: Dictionary = kfs[i + 1]
		if year > int(a["year"]) and year < int(b["year"]):
			prev_kf = a
			next_kf = b
			break

	var y0 := int(prev_kf["year"])
	var y1 := int(next_kf["year"])
	var span := maxi(1, y1 - y0)
	var w_bp := int(((year - y0) * 10000) / span)
	var interp := {
		"year": year,
		"chronicle_year": year,
		"tick": year * ChronicleFormat.TICKS_PER_YEAR,
		"tick_i64": RealmRng.to_hex64(year * ChronicleFormat.TICKS_PER_YEAR),
		"date_label": ChronicleFormat.format_tick_short(year * ChronicleFormat.TICKS_PER_YEAR),
		"era_label": String(prev_kf["era_label"]),
		"population": _lerp_int_bp(int(prev_kf["population"]), int(next_kf["population"]), w_bp),
		"active_settlements": _lerp_int_bp(int(prev_kf["active_settlements"]), int(next_kf["active_settlements"]), w_bp),
		"total_settlements": int(prev_kf["total_settlements"]),
		"ruined_settlements": _lerp_int_bp(int(prev_kf["ruined_settlements"]), int(next_kf["ruined_settlements"]), w_bp),
		"dynasties": _lerp_int_bp(int(prev_kf["dynasties"]), int(next_kf["dynasties"]), w_bp),
		"alive_realms": _lerp_int_bp(int(prev_kf["alive_realms"]), int(next_kf["alive_realms"]), w_bp),
		"wars": _lerp_int_bp(int(prev_kf["wars"]), int(next_kf["wars"]), w_bp),
		"decade_war_events": int(prev_kf["decade_war_events"]),
		"religions": _lerp_int_bp(int(prev_kf["religions"]), int(next_kf["religions"]), w_bp),
		"wealth_index": _lerp_int_bp(int(prev_kf["wealth_index"]), int(next_kf["wealth_index"]), w_bp),
		"event_count": _lerp_int_bp(int(prev_kf["event_count"]), int(next_kf["event_count"]), w_bp),
		"notables_alive": _lerp_int_bp(int(prev_kf["notables_alive"]), int(next_kf["notables_alive"]), w_bp),
		"chronicle_state_hash": String(prev_kf["chronicle_state_hash"]),
		"top_realms": (prev_kf["top_realms"] as Array).duplicate(true),
		"notable_events": (prev_kf["notable_events"] as Array).duplicate(true),
	}
	interp["canonical_digest"] = RealmRng.hash_variant(interp)

	return {
		"ok": true,
		"mode": "interpolated",
		"timeline": key,
		"requested_year": year,
		"prev_year": y0,
		"next_year": y1,
		"bracket_weight_bp": w_bp,
		"keyframe": interp,
	}


static func _lerp_int_bp(a: int, b: int, w_bp: int) -> int:
	return a + int(((b - a) * w_bp) / 10000)


## Side-by-side divergence diff between two captured timelines (accepts either Dictionary
## timelines or String timeline labels registered in this scrubber).
func diff_timelines(a_in: Variant, b_in: Variant) -> Dictionary:
	var tl_a: Dictionary = timelines.get(String(a_in), {}) if (a_in is String or a_in is StringName) else (a_in as Dictionary if a_in is Dictionary else {})
	var tl_b: Dictionary = timelines.get(String(b_in), {}) if (b_in is String or b_in is StringName) else (b_in as Dictionary if b_in is Dictionary else {})
	if tl_a.is_empty() or tl_b.is_empty():
		return {"ok": false, "error": "missing_timeline_for_diff"}

	var kfs_a: Array = tl_a.get("keyframes", [])
	var kfs_b: Array = tl_b.get("keyframes", [])
	var n := mini(kfs_a.size(), kfs_b.size())
	if n == 0:
		return {"ok": false, "error": "empty_keyframes_for_diff"}

	var first_div_year := -1
	var max_pop_abs := -1
	var max_pop_delta := 0
	var max_pop_year := 0
	var per_decade: Array[Dictionary] = []

	for i in n:
		var ka: Dictionary = kfs_a[i]
		var kb: Dictionary = kfs_b[i]
		var y := int(ka["year"])
		var dp := int(kb["population"]) - int(ka["population"])
		var ds := int(kb["active_settlements"]) - int(ka["active_settlements"])
		var dd := int(kb["dynasties"]) - int(ka["dynasties"])
		var dw := int(kb["wars"]) - int(ka["wars"])
		var dr := int(kb["religions"]) - int(ka["religions"])
		var dwl := int(kb["wealth_index"]) - int(ka["wealth_index"])
		var dev := int(kb["event_count"]) - int(ka["event_count"])
		var hashes_eq := String(ka["chronicle_state_hash"]) == String(kb["chronicle_state_hash"]) and String(ka["canonical_digest"]) == String(kb["canonical_digest"])

		if not hashes_eq and first_div_year < 0:
			first_div_year = y
		if absi(dp) > max_pop_abs:
			max_pop_abs = absi(dp)
			max_pop_delta = dp
			max_pop_year = y

		var pop_base := maxi(1, int(ka["population"]))
		var pop_pct_bp := int((absi(dp) * 10000) / pop_base)
		var wealth_base := maxi(1, int(ka["wealth_index"]))
		var wealth_pct_bp := int((absi(dwl) * 10000) / wealth_base)
		var div_score_bp := clampi(int((pop_pct_bp + wealth_pct_bp) / 2) + absi(ds) * 400 + absi(dr) * 350, 0, 10000)

		per_decade.append({
			"year": y,
			"pop_a": int(ka["population"]),
			"pop_b": int(kb["population"]),
			"delta_population": dp,
			"delta_active_settlements": ds,
			"delta_dynasties": dd,
			"delta_wars": dw,
			"delta_religions": dr,
			"delta_wealth_index": dwl,
			"delta_event_count": dev,
			"hashes_equal": hashes_eq,
			"divergence_bp": div_score_bp,
		})

	var last_d: Dictionary = per_decade[per_decade.size() - 1]
	var out := {
		"ok": true,
		"timeline_a": String(tl_a.get("label", "A")),
		"timeline_b": String(tl_b.get("label", "B")),
		"seed_a_i64": String(tl_a.get("seed_i64", RealmRng.to_hex64(int(tl_a.get("seed", 0))))),
		"seed_b_i64": String(tl_b.get("seed_i64", RealmRng.to_hex64(int(tl_b.get("seed", 0))))),
		"compared_keyframes": n,
		"identical": first_div_year < 0,
		"first_divergence_year": first_div_year,
		"max_pop_delta_year": max_pop_year,
		"max_pop_delta": max_pop_delta,
		"final_deltas": {
			"population": int(last_d["delta_population"]),
			"active_settlements": int(last_d["delta_active_settlements"]),
			"dynasties": int(last_d["delta_dynasties"]),
			"wars": int(last_d["delta_wars"]),
			"religions": int(last_d["delta_religions"]),
			"wealth_index": int(last_d["delta_wealth_index"]),
			"event_count": int(last_d["delta_event_count"]),
		},
		"per_decade_diffs": per_decade,
	}
	out["diff_digest"] = RealmRng.hash_variant(out)
	return out


# ==============================================================================
# CommandOps DISPATCH
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var args: Dictionary = cmd.args
	match cmd.op:
		&"pm14_epoch_capture":
			var cmd_iv := int(args.get("interval_years", knob_snapshot_interval_years if _knob_interval_overridden else DEFAULT_INTERVAL_YEARS))
			return capture_epoch_timeline(
				int(args["seed"]),
				String(args["preset"]),
				int(args.get("target_years", DEFAULT_TARGET_YEARS)),
				cmd_iv,
				args.get("opts", {}) as Dictionary
			)
		&"pm14_epoch_scrub":
			return scrub_to_year(int(args["year"]), String(args.get("timeline", "")), cmd.slot)
		&"pm14_epoch_diff":
			return diff_timelines(String(args["timeline_a"]), String(args["timeline_b"]))
		_:
			return {"ok": false, "error": "unsupported_epoch_op:%s" % String(cmd.op)}


# ==============================================================================
# SaveGame KEYF CHUNK & LOSSLESS $i64 PERSISTENCE
# ==============================================================================

func export_keyf_chunk_dict() -> Dictionary:
	var body := {
		"format": KEYF_CHUNK_FORMAT,
		"active_timeline_id": active_timeline_id,
		"timelines": _export_timelines_sorted(),
	}
	body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func _export_timelines_sorted() -> Dictionary:
	var out := {}
	var keys: Array[String] = []
	for k in timelines.keys():
		keys.append(String(k))
	keys.sort()
	for k: String in keys:
		out[k] = (timelines[k] as Dictionary).duplicate(true)
	return out


func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var slots_out := {}
	for s: int in active_slots():
		var st: Dictionary = _slots[s]
		slots_out[str(s)] = {
			"slot": s,
			"scrub_year": int(st["scrub_year"]),
			"scrub_timeline": String(st["scrub_timeline"]),
			"bookmarks": (st["bookmarks"] as Array).duplicate(),
		}

	var body := {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"next_timeline_serial": _next_timeline_serial,
		"active_timeline_id": active_timeline_id,
		"knob_snapshot_interval_years": knob_snapshot_interval_years,
		"knob_era_min_years": knob_era_min_years,
		"knob_chronicler_bias_milli": clampi(int(round(knob_chronicler_bias * 1000.0)), 0, 2000),
		"knob_interval_overridden": _knob_interval_overridden,
		"timelines": _export_timelines_sorted(),
		"slots": slots_out,
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_epoch_format"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	if not bool(p_seed["ok"]) or not bool(p_tick["ok"]) or int(p_tick["value"]) < 0:
		return {"ok": false, "error": "invalid_header_hex64"}

	if not (d.get("timelines") is Dictionary) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_timelines_or_slots"}

	var new_tls: Dictionary = {}
	for k in (d["timelines"] as Dictionary).keys():
		var tl: Variant = (d["timelines"] as Dictionary)[k]
		if not (tl is Dictionary):
			return {"ok": false, "error": "invalid_timeline_entry"}
		var tld: Dictionary = (tl as Dictionary).duplicate(true)
		var puid := RealmRng.from_hex64(tld.get("timeline_uid_i64", null))
		var psv := RealmRng.from_hex64(tld.get("seed_i64", null))
		if not (bool(puid["ok"]) and bool(psv["ok"])):
			return {"ok": false, "error": "invalid_timeline_hex64"}
		# Re-verify every keyframe's canonical_digest for immutability!
		var kfs: Array = tld.get("keyframes", [])
		for kf_v in kfs:
			if not (kf_v is Dictionary):
				return {"ok": false, "error": "invalid_keyframe_entry"}
			var kf: Dictionary = kf_v
			var kchk := String(kf.get("canonical_digest", ""))
			var kf_no := kf.duplicate(true)
			kf_no.erase("canonical_digest")
			if kchk == "" or kchk != RealmRng.hash_variant(kf_no):
				return {"ok": false, "error": "keyframe_digest_mismatch"}
		new_tls[String(k)] = tld

	var new_slots: Dictionary = {}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key"}
		var s := sks.to_int()
		if not is_valid_slot(s):
			return {"ok": false, "error": "slot_out_of_range"}
		var sd: Dictionary = (d["slots"] as Dictionary)[sk]
		var bms: Array[int] = []
		for bv in (sd.get("bookmarks", []) as Array):
			bms.append(int(bv))
		new_slots[s] = {
			"slot": s,
			"scrub_year": int(sd.get("scrub_year", 0)),
			"scrub_timeline": String(sd.get("scrub_timeline", "")),
			"bookmarks": bms,
		}

	# Atomic commit
	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	_next_timeline_serial = maxi(1, int(d.get("next_timeline_serial", 1)))
	active_timeline_id = String(d.get("active_timeline_id", ""))
	knob_snapshot_interval_years = clampi(int(d.get("knob_snapshot_interval_years", DEFAULT_INTERVAL_YEARS)), 10, 50)
	knob_era_min_years = clampi(int(d.get("knob_era_min_years", 5)), 1, 30)
	knob_chronicler_bias = clampf(float(int(d.get("knob_chronicler_bias_milli", 1000))) / 1000.0, 0.0, 2.0)
	_knob_interval_overridden = bool(d.get("knob_interval_overridden", false))
	timelines = new_tls
	_slots = new_slots
	return {"ok": true, "error": ""}
