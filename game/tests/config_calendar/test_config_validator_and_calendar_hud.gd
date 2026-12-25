extends SceneTree
## Comprehensive 28-Gate Headless Verification Suite for:
##   - Gap #10: `ConfigOverrideValidator` (`game/core/config_override_validator.gd`)
##   - Gap #11: `CalendarSeasonHud` (`game/ui/hud/calendar_season_hud.gd`)
##
## Run twice consecutively to verify bit-identical `CONFIG_CALENDAR_DIGEST`:
##   Godot --headless --path game -s res://tests/config_calendar/test_config_validator_and_calendar_hud.gd

const TEST_SEED := 0x1A2B3C4D5E6F7788 # > 2^53 to prove lossless $i64 JSON export/import!

var _passed: int = 0
var _failed: int = 0
var _temp_files: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(id: String, desc: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s: %s%s" % [id, desc, (" (%s)" % detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("[FAIL] %s: %s%s" % [id, desc, (" (%s)" % detail) if detail != "" else ""])


func _has_diag_code(diags: Array, code: String, key_match: String = "") -> bool:
	for dv: Variant in diags:
		if not (dv is Dictionary):
			continue
		var d: Dictionary = dv as Dictionary
		if String(d.get("code", "")) != code:
			continue
		if key_match == "" or String(d.get("key", "")) == key_match:
			if d.has("code") and d.has("key") and d.has("reason") and d.has("clamped_or_fallback"):
				return true
	return false


func _write_temp_file(name_tag: String, content: String) -> String:
	var p := OS.get_temp_dir().path_join("realm_cfg_val_%s_%d.json" % [name_tag, OS.get_process_id()])
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f != null:
		f.store_string(content)
		f.close()
		_temp_files.append(p)
	return p


func _cleanup_temp_files() -> void:
	for p: String in _temp_files:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	_temp_files.clear()


func _flush_frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	print("=== REALMGDX CONFIG OVERRIDE VALIDATOR & CALENDAR SEASON HUD SUITE ===")
	var digest_payload: Dictionary = {}

	# ==========================================================================
	# PART A: ConfigOverrideValidator Gates (G01 - G14)
	# ==========================================================================
	var val := ConfigOverrideValidator.new(true)
	var slots := PlayerSlots.new()
	slots.join(1001, 0, 0) # Slot 0 = Host
	slots.join(1002, 0, 1) # Slot 1 = Remote Client
	val.bind_player_slots(slots)

	# G01: Live schema load
	var w_cnt := val.world_knob_count()
	var cp_cnt := val.client_pref_count()
	var pp_cnt := val.per_player_pref_count()
	var hp_cnt := val.host_pref_count()
	_gate(
		"G01", "Live schema.json & client_prefs.json loaded cleanly via DataRoot",
		val.is_ready() and val.schema_load_errors.is_empty() and w_cnt >= 250 and cp_cnt == 45 and pp_cnt == 39 and hp_cnt == 6 and val.known_biomes.size() >= 30,
		"world_knobs=%d client_prefs=%d (per_player=%d host=%d) biomes=%d" % [w_cnt, cp_cnt, pp_cnt, hp_cnt, val.known_biomes.size()]
	)

	# G02: Cross-schema collision guard
	var col := val.check_schema_collisions()
	_gate(
		"G02", "Zero key collisions between schema.json and client_prefs.json",
		bool(col["ok"]) and (col["collisions"] as Array).is_empty(),
		"collisions=%d" % (col["collisions"] as Array).size()
	)

	# G03: Valid world overrides accepted cleanly
	var valid_world := {
		"world.climate": "cold",
		"world.size_km": 6.5,
		"biomes.target_count": 12,
		"biomes.dynamic_overlays": true,
		"world.seed": "0x1234abcd",
		"biomes.enabled": ["temperate_meadow", "alpine"],
		"biomes.weights": {"alpine": 2.5, "temperate_meadow": 1.25},
		"politics.realm_count": [2, 6],
		"magic.schools": ["heat", "cold"],
	}
	var r_valid := val.apply_world_overrides(valid_world, 0)
	_gate(
		"G03", "Valid world overrides across all schema types accepted cleanly",
		bool(r_valid["ok"])
		and String(val.get_world_value("world.climate")) == "cold"
		and is_equal_approx(float(val.get_world_value("world.size_km")), 6.5)
		and int(val.get_world_value("biomes.target_count")) == 12
		and bool(val.get_world_value("biomes.dynamic_overlays")) == true
		and String(val.get_world_value("world.seed")) == "0x1234abcd"
		and (val.get_world_value("biomes.enabled") as Array) == ["temperate_meadow", "alpine"]
		and (val.get_world_value("politics.realm_count") as Array) == [2, 6],
		"applied=%d" % valid_world.size()
	)

	# G04: Type mismatch rejection & schema default fallback (bool, int, float, enum, string)
	var bad_types := {
		"biomes.dynamic_overlays": "yes_please",
		"biomes.target_count": 12.5,
		"world.mountainousness": true,
		"world.climate": 42,
	}
	var r_bad_t := val.validate_world_overrides(bad_types, 0)
	var d_bad_t: Array = r_bad_t["diagnostics"] as Array
	var str_def := {"key": "custom.motd", "type": "string", "default": "Welcome"}
	var r_str_bad := val.validate_definition_value(str_def, 999)
	var r_str_ok := val.validate_definition_value(str_def, "Hail Realm")
	_gate(
		"G04", "Type mismatches rejected with structured diagnostics & schema default fallback",
		(not bool(r_bad_t["ok"]))
		and _has_diag_code(d_bad_t, ConfigOverrideValidator.DIAG_TYPE_MISMATCH, "biomes.dynamic_overlays")
		and _has_diag_code(d_bad_t, ConfigOverrideValidator.DIAG_TYPE_MISMATCH, "biomes.target_count")
		and _has_diag_code(d_bad_t, ConfigOverrideValidator.DIAG_TYPE_MISMATCH, "world.mountainousness")
		and _has_diag_code(d_bad_t, ConfigOverrideValidator.DIAG_TYPE_MISMATCH, "world.climate")
		and bool((r_bad_t["validated_overrides"] as Dictionary)["biomes.dynamic_overlays"]) == false
		and int((r_bad_t["validated_overrides"] as Dictionary)["biomes.target_count"]) == 0
		and String((r_bad_t["validated_overrides"] as Dictionary)["world.climate"]) == "temperate"
		and (not bool(r_str_bad["ok"])) and String(r_str_bad["value"]) == "Welcome"
		and bool(r_str_ok["ok"]) and String(r_str_ok["value"]) == "Hail Realm",
		"type_rejects=5"
	)

	# G05: Numeric range clamping (mouse_sensitivity [0.2, 4.0], legacy key, world knobs)
	var r_clamp_hi := val.apply_client_prefs(0, {"input.mouse_sensitivity": 9.9, "display.render_distance": 9999})
	var r_clamp_lo := val.validate_client_prefs(0, {"mouse_sensitivity": 0.01})
	var r_clamp_w := val.validate_world_overrides({"world.mountainousness": 99.0, "biomes.target_count": -5}, 0)
	_gate(
		"G05", "Out-of-range numeric overrides clamped cleanly with explicit warning records",
		bool(r_clamp_hi["ok"])
		and is_equal_approx(float(val.get_slot_pref_value(0, "input.mouse_sensitivity")), 4.0)
		and int(val.get_slot_pref_value(0, "display.render_distance")) == 512
		and _has_diag_code(r_clamp_hi["diagnostics"] as Array, ConfigOverrideValidator.DIAG_RANGE_CLAMPED, "input.mouse_sensitivity")
		and _has_diag_code(r_clamp_hi["diagnostics"] as Array, ConfigOverrideValidator.DIAG_RANGE_CLAMPED, "display.render_distance")
		and is_equal_approx(float((r_clamp_lo["validated_per_player"] as Dictionary)["input.mouse_sensitivity"]), 0.2)
		and _has_diag_code(r_clamp_lo["diagnostics"] as Array, ConfigOverrideValidator.DIAG_LEGACY_MIGRATED, "input.mouse_sensitivity")
		and _has_diag_code(r_clamp_lo["diagnostics"] as Array, ConfigOverrideValidator.DIAG_RANGE_CLAMPED, "input.mouse_sensitivity")
		and is_equal_approx(float((r_clamp_w["validated_overrides"] as Dictionary)["world.mountainousness"]), 3.0)
		and int((r_clamp_w["validated_overrides"] as Dictionary)["biomes.target_count"]) == 0,
		"9.9->4.0, 0.01->0.2, 9999->512, 99.0->3.0"
	)

	# G06: Non-finite float (NaN / Inf) rejection
	var r_nan := val.validate_client_prefs(0, {"camera.fov_deg": NAN, "audio.master_volume": INF})
	_gate(
		"G06", "NaN and Inf numeric values rejected cleanly and restored to schema defaults",
		(not bool(r_nan["ok"]))
		and _has_diag_code(r_nan["diagnostics"] as Array, ConfigOverrideValidator.DIAG_NON_FINITE, "camera.fov_deg")
		and _has_diag_code(r_nan["diagnostics"] as Array, ConfigOverrideValidator.DIAG_NON_FINITE, "audio.master_volume")
		and is_equal_approx(float((r_nan["validated_per_player"] as Dictionary)["camera.fov_deg"]), 62.0)
		and is_equal_approx(float((r_nan["validated_per_player"] as Dictionary)["audio.master_volume"]), 1.0),
		"NaN->62.0, Inf->1.0"
	)

	# G07: Invalid enum choice rejection + deprecated option migration
	var r_enum_w := val.validate_world_overrides({"world.climate": "lava_dimension", "magic.schools": ["pyre", "rime"]}, 0)
	var r_enum_c := val.validate_client_prefs(0, {"camera.perspective": "fourth_person"})
	_gate(
		"G07", "Unknown enum choices rejected -> default restored; deprecated options migrated",
		(not bool(r_enum_w["ok"]))
		and _has_diag_code(r_enum_w["diagnostics"] as Array, ConfigOverrideValidator.DIAG_INVALID_ENUM, "world.climate")
		and String((r_enum_w["validated_overrides"] as Dictionary)["world.climate"]) == "temperate"
		and (r_enum_w["validated_overrides"] as Dictionary)["magic.schools"] == ["heat", "cold"]
		and _has_diag_code(r_enum_w["diagnostics"] as Array, ConfigOverrideValidator.DIAG_OPTION_MIGRATED, "magic.schools")
		and (not bool(r_enum_c["ok"]))
		and _has_diag_code(r_enum_c["diagnostics"] as Array, ConfigOverrideValidator.DIAG_INVALID_ENUM, "camera.perspective")
		and String((r_enum_c["validated_per_player"] as Dictionary)["camera.perspective"]) == "third_person",
		"enum_default_restored + pyre->heat"
	)

	# G08: Divisibility, biome_set, weights, int_range & seed constraints
	var r_const := val.validate_world_overrides({
		"time.days_per_season": 77,               # does not divide 360
		"biomes.enabled": ["nonexistent_biome"],
		"biomes.weights": {"fake_biome": 2.0},
		"politics.realm_count": [10, 2],          # min > max
		"world.seed": "not-a-valid-seed!",
	}, 0)
	var d_const: Array = r_const["diagnostics"] as Array
	_gate(
		"G08", "Divisibility, biome_set, weights domain, int_range & seed constraints enforced",
		(not bool(r_const["ok"]))
		and _has_diag_code(d_const, ConfigOverrideValidator.DIAG_DIVISIBILITY, "time.days_per_season")
		and int((r_const["validated_overrides"] as Dictionary)["time.days_per_season"]) == 90
		and _has_diag_code(d_const, ConfigOverrideValidator.DIAG_INVALID_BIOME_SET, "biomes.enabled")
		and _has_diag_code(d_const, ConfigOverrideValidator.DIAG_INVALID_WEIGHTS, "biomes.weights")
		and _has_diag_code(d_const, ConfigOverrideValidator.DIAG_INVALID_INT_RANGE, "politics.realm_count")
		and _has_diag_code(d_const, ConfigOverrideValidator.DIAG_INVALID_SEED, "world.seed"),
		"all 5 domain constraints rejected -> defaults"
	)

	# G09: Unknown-key detection & alias hints without crashing
	var r_unk_w := val.validate_world_overrides({"typo.not_a_knob": 123, "start.season": "winter"}, 0)
	var r_unk_c := val.validate_client_prefs(0, {"audio.turbo_bass": 1.0})
	var start_reason := ""
	for dv: Variant in (r_unk_w["diagnostics"] as Array):
		if dv is Dictionary and String((dv as Dictionary).get("key", "")) == "start.season":
			start_reason = String((dv as Dictionary).get("reason", ""))
	_gate(
		"G09", "Unknown keys flagged cleanly (`unknown_key_ignored`) with alias hints & zero crash",
		bool(r_unk_w["ok"]) and bool(r_unk_c["ok"])
		and _has_diag_code(r_unk_w["diagnostics"] as Array, ConfigOverrideValidator.DIAG_UNKNOWN_KEY, "typo.not_a_knob")
		and _has_diag_code(r_unk_w["diagnostics"] as Array, ConfigOverrideValidator.DIAG_UNKNOWN_KEY, "start.season")
		and start_reason.contains("time.start_season")
		and _has_diag_code(r_unk_c["diagnostics"] as Array, ConfigOverrideValidator.DIAG_UNKNOWN_KEY, "audio.turbo_bass")
		and not (r_unk_w["resolved"] as Dictionary).has("typo.not_a_knob"),
		"unknown_world=2 unknown_client=1"
	)

	# G10: MULTIPLAYER_READY rule 10 — Slot 1 non-host blocked from mutating host world config
	var fp_before_slot1 := val.compute_world_fingerprint()
	var r_nonhost_w := val.apply_world_overrides({"world.climate": "frozen", "combat.permadeath": true}, 1)
	var fp_after_slot1 := val.compute_world_fingerprint()
	_gate(
		"G10", "MULTIPLAYER_READY rule 10: Slot 1 non-host blocked from mutating world config",
		(not bool(r_nonhost_w["ok"]))
		and _has_diag_code(r_nonhost_w["diagnostics"] as Array, ConfigOverrideValidator.DIAG_HOST_REQUIRED, "world.climate")
		and _has_diag_code(r_nonhost_w["diagnostics"] as Array, ConfigOverrideValidator.DIAG_HOST_REQUIRED, "combat.permadeath")
		and String(val.get_world_value("world.climate")) == "cold"
		and bool(val.get_world_value("combat.permadeath")) == false
		and fp_before_slot1 == fp_after_slot1,
		"world_fp_unchanged=true"
	)

	# G11: Non-host Slot 1 blocked from host-scoped prefs & smuggled world knobs inside client_prefs
	var r_nonhost_cp := val.apply_client_prefs(1, {
		"save.autosave_slots": 9,
		"world.climate": "hot",
		"input.mouse_sensitivity": 2.4,
	})
	_gate(
		"G11", "Slot 1 blocked from host save-policy & smuggled world knobs while keeping valid client prefs",
		(not bool(r_nonhost_cp["ok"]))
		and _has_diag_code(r_nonhost_cp["diagnostics"] as Array, ConfigOverrideValidator.DIAG_HOST_REQUIRED, "save.autosave_slots")
		and _has_diag_code(r_nonhost_cp["diagnostics"] as Array, ConfigOverrideValidator.DIAG_HOST_REQUIRED, "world.climate")
		and int(val.get_host_pref_value("save.autosave_slots")) == 3
		and is_equal_approx(float(val.get_slot_pref_value(1, "input.mouse_sensitivity")), 2.4),
		"host_autosave_locked=3 slot1_sens=2.4"
	)

	# G12: Strict per-player ClientPrefs isolation between Slot 0 and Slot 1 (0 cross-slot bleed!)
	var fp_world_pre_prefs := val.compute_world_fingerprint()
	var r_s0 := val.apply_client_prefs(0, {
		"input.mouse_sensitivity": 0.85,
		"display.ui_scale": 1.25,
		"accessibility.text_size": 1.35,
		"accessibility.colour_blind_cues": "high_contrast_symbols",
		"gameplay.combat_style": "directional",
		"save.autosave_slots": 5, # Slot 0 IS host -> allowed!
	})
	var r_s1 := val.apply_client_prefs(1, {
		"input.mouse_sensitivity": 2.65,
		"display.ui_scale": 0.85,
		"accessibility.text_size": 0.95,
		"accessibility.colour_blind_cues": "off",
		"gameplay.combat_style": "simple",
	})
	var fp_world_post_prefs := val.compute_world_fingerprint()
	_gate(
		"G12", "Slot 0 & Slot 1 maintain strictly isolated per-player ClientPrefs (0 bleed, world hash invariant)",
		bool(r_s0["ok"]) and bool(r_s1["ok"])
		and is_equal_approx(float(val.get_slot_pref_value(0, "input.mouse_sensitivity")), 0.85)
		and is_equal_approx(float(val.get_slot_pref_value(1, "input.mouse_sensitivity")), 2.65)
		and is_equal_approx(float(val.get_slot_pref_value(0, "display.ui_scale")), 1.25)
		and is_equal_approx(float(val.get_slot_pref_value(1, "display.ui_scale")), 0.85)
		and String(val.get_slot_pref_value(0, "gameplay.combat_style")) == "directional"
		and String(val.get_slot_pref_value(1, "gameplay.combat_style")) == "simple"
		and int(val.get_host_pref_value("save.autosave_slots")) == 5
		and val.compute_slot_prefs_fingerprint(0) != val.compute_slot_prefs_fingerprint(1)
		and fp_world_pre_prefs == fp_world_post_prefs,
		"slot0_vs_slot1_isolated=true"
	)

	# G13: Valid & Corrupt / Malformed JSON override files caught gracefully without crash
	var p_good := _write_temp_file("good", '{"world.rainfall": 1.75, "world.sea_level": 0.25}')
	var p_corrupt := _write_temp_file("corrupt", '{"world.rainfall": 1.75, "broken": ')
	var p_arr := _write_temp_file("array", '[1, 2, 3]')
	var p_missing := OS.get_temp_dir().path_join("realm_definitely_missing_cfg_file_9999.json")
	var rf_good := val.apply_world_override_file(p_good, 0)
	var rf_corrupt := val.validate_world_override_file(p_corrupt, 0)
	var rf_arr := val.validate_client_prefs_file(1, p_arr)
	var rf_missing := val.validate_world_override_file(p_missing, 0)
	_cleanup_temp_files()
	_gate(
		"G13", "Valid JSON file applied; corrupt/non-object/missing JSON files caught gracefully",
		bool(rf_good["ok"]) and (not bool(rf_good["parse_error"]))
		and is_equal_approx(float(val.get_world_value("world.rainfall")), 1.75)
		and (not bool(rf_corrupt["ok"])) and bool(rf_corrupt["parse_error"])
		and _has_diag_code(rf_corrupt["diagnostics"] as Array, ConfigOverrideValidator.DIAG_MALFORMED_JSON)
		and (not bool(rf_arr["ok"])) and bool(rf_arr["parse_error"])
		and _has_diag_code(rf_arr["diagnostics"] as Array, ConfigOverrideValidator.DIAG_MALFORMED_JSON)
		and (not bool(rf_missing["ok"])) and bool(rf_missing["parse_error"])
		and _has_diag_code(rf_missing["diagnostics"] as Array, ConfigOverrideValidator.DIAG_FILE_NOT_FOUND),
		"corrupt_and_missing_safe=true"
	)

	# G14: Lossless export_state_dict() / import_state_dict() round-trip with int64 seed & SHA-256 fingerprint
	val.apply_world_overrides({"world.seed": TEST_SEED}, 0)
	var exported_val := val.export_state_dict()
	var fp_orig := val.compute_config_fingerprint()
	var wfp_orig := val.compute_world_fingerprint()
	var val2 := ConfigOverrideValidator.new(true)
	var imp_res := val2.import_state_dict(exported_val)
	_gate(
		"G14", "ConfigOverrideValidator lossless export_state_dict/import_state_dict & SHA-256 round-trip",
		bool(imp_res["ok"])
		and int(val2.get_world_value("world.seed")) == TEST_SEED
		and String(val2.get_world_value("world.climate")) == "cold"
		and is_equal_approx(float(val2.get_slot_pref_value(0, "display.ui_scale")), 1.25)
		and is_equal_approx(float(val2.get_slot_pref_value(1, "input.mouse_sensitivity")), 2.65)
		and val2.compute_config_fingerprint() == fp_orig
		and val2.compute_world_fingerprint() == wfp_orig,
		"fp=%s" % fp_orig.substr(0, 16)
	)
	digest_payload["validator_fp"] = fp_orig
	digest_payload["world_fp"] = wfp_orig
	digest_payload["slot0_fp"] = val.compute_slot_prefs_fingerprint(0)
	digest_payload["slot1_fp"] = val.compute_slot_prefs_fingerprint(1)

	# ==========================================================================
	# PART B: CalendarSeasonHud Gates (G15 - G28)
	# ==========================================================================
	await _flush_frames(2)
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var weather := WeatherClimateSim.new(TEST_SEED, "temperate_meadow", 10 * 1440 + 12 * 60)
	var astro := AstronomyOmensSim.new(TEST_SEED, 10 * 1440 + 12 * 60, "clear")

	var hud := CalendarSeasonHud.new(0, "hearthfolk", "hearthfolk", TEST_SEED, 7)
	root.add_child(hud)
	await _flush_frames(2)
	hud.bind_systems(weather, astro, "hearthfolk", "Alderbrook", 7, TEST_SEED, 0)

	# G15: Live 4-Season Sweep (Spring, Summer, Autumn, Winter) bound to WeatherClimateSim & AstronomyOmensSim
	var season_checks := true
	var season_records: Dictionary = {}
	var season_specs := [
		{"name": "Spring", "day": 15,  "hour": 9,  "state": "rain",     "temp": 115},
		{"name": "Summer", "day": 120, "hour": 14, "state": "clear",    "temp": 265},
		{"name": "Autumn", "day": 205, "hour": 18, "state": "fog",      "temp": 95},
		{"name": "Winter", "day": 310, "hour": 23, "state": "blizzard", "temp": -95},
	]
	for sp: Dictionary in season_specs:
		var t_tick := int(sp["day"]) * 1440 + int(sp["hour"]) * 60
		weather.set_weather_override(String(sp["state"]), null, -1, 140, 240, int(sp["temp"]))
		weather.current_tick = t_tick
		weather._sync_calendar_from_tick()
		astro.set_time(t_tick, String(sp["state"]))
		var st := hud.refresh()
		var ok_s := (
			String(st["season"]) == String(sp["name"])
			and String(st["ui_season_text"]).contains(String(sp["name"]).to_upper())
			and String(st["ui_weather_text"]).contains("°C")
			and String(st["ui_impact_text"]).contains("Crops:")
			and String(st["ui_impact_text"]).contains("Travel:")
			and String(st["ui_lunar_text"]).contains("Lunar Day")
			and bool(st["upright"])
		)
		if not ok_s:
			season_checks = false
		season_records[String(sp["name"])] = {
			"date": String(st["ui_date_text"]),
			"clock": String(st["ui_clock_phase_text"]),
			"weather": String(st["ui_weather_text"]),
			"impact": String(st["ui_impact_text"]),
			"lunar": String(st["ui_lunar_text"]),
		}
	_gate(
		"G15", "CalendarSeasonHud binds live WeatherClimateSim & AstronomyOmensSim across all 4 seasons",
		season_checks and season_records.size() == 4,
		"4/4 seasons verified"
	)
	digest_payload["seasons"] = season_records

	# G16: Clock & Day-Phase labels (Dawn / Morning / Noon / Dusk / Night / Midnight)
	var phase_map := {6: "Dawn", 9: "Morning", 12: "Noon", 18: "Dusk", 21: "Night", 0: "Midnight"}
	var phases_ok := true
	for h_k: int in phase_map.keys():
		var want_p := String(phase_map[h_k])
		var got_p := CalendarSeasonHud.day_phase_for_hour(h_k)
		if got_p != want_p:
			phases_ok = false
	weather.current_tick = 12 * 1440 + 6 * 60
	weather._sync_calendar_from_tick()
	var st_dawn := hud.refresh()
	weather.current_tick = 12 * 1440 + 0 * 60
	weather._sync_calendar_from_tick()
	var st_mid := hud.refresh()
	_gate(
		"G16", "24h clock & Day-Phase decomposition covers Dawn, Morning, Noon, Dusk, Night, Midnight",
		phases_ok
		and String(st_dawn["day_phase"]) == "Dawn" and String(st_dawn["ui_clock_phase_text"]) == "06:00 · Dawn"
		and String(st_mid["day_phase"]) == "Midnight" and String(st_mid["ui_clock_phase_text"]) == "00:00 · Midnight",
		"6/6 phases exact"
	)

	# G17: AstronomyOmensSim Lunar Phase Disc + Blood Moon / Solar Eclipse / Comet Omen Tags
	var scan_ev := astro.scan_celestial_events(0, 720)
	var bms: Array = scan_ev.get("blood_moons", []) as Array
	var ses: Array = scan_ev.get("solar_eclipses", []) as Array
	var cms: Array = scan_ev.get("comets", []) as Array
	var bm_day := int((bms[0] as Dictionary)["total_days"]) if not bms.is_empty() else 14
	var se_day := int((ses[0] as Dictionary)["total_days"]) if not ses.is_empty() else 0
	var cm_day := int((cms[0] as Dictionary)["total_days"]) if not cms.is_empty() else 25

	weather.set_weather_override("clear")
	weather.current_tick = bm_day * 1440 + 22 * 60
	weather._sync_calendar_from_tick()
	astro.set_time(weather.current_tick, "clear")
	var st_bm := hud.refresh()

	weather.current_tick = se_day * 1440 + 12 * 60
	weather._sync_calendar_from_tick()
	astro.set_time(weather.current_tick, "clear")
	var st_se := hud.refresh()

	weather.current_tick = cm_day * 1440 + 22 * 60
	weather._sync_calendar_from_tick()
	astro.set_time(weather.current_tick, "clear")
	var st_cm := hud.refresh()

	var disc_full := CalendarSeasonHud.render_lunar_disc_image(14, false, false, false)
	var disc_blood := CalendarSeasonHud.render_lunar_disc_image(14, true, false, false)
	var disc_new := CalendarSeasonHud.render_lunar_disc_image(0, false, false, false)
	_gate(
		"G17", "Live AstronomyOmensSim Blood Moon, Solar Eclipse, Comet Watch tags & procedural lunar discs",
		(not bms.is_empty()) and (not ses.is_empty()) and (not cms.is_empty())
		and bool(st_bm["is_blood_moon"]) and String(st_bm["ui_omen_text"]).contains("BLOOD MOON")
		and bool(st_se["is_solar_eclipse"]) and String(st_se["ui_omen_text"]).contains("SOLAR ECLIPSE")
		and bool(st_cm["is_comet_passage"]) and String(st_cm["ui_omen_text"]).contains("COMET WATCH")
		and disc_full.get_data() != disc_blood.get_data()
		and disc_full.get_data() != disc_new.get_data(),
		"bm_d=%d se_d=%d cm_d=%d" % [bm_day, se_day, cm_day]
	)
	digest_payload["omen_days"] = {"blood_moon": bm_day, "solar_eclipse": se_day, "comet": cm_day}

	# G18: Live `data/cultures/_observances.json` & Culture Holidays Loading
	var obs_cat := hud.get_observances_catalog()
	var obs_kinds: Dictionary = obs_cat.get("kinds", {}) as Dictionary
	var obs_cw: Dictionary = obs_cat.get("culture_weights", {}) as Dictionary
	var h_check := hud.evaluate_holiday_tracker(0, 1, "hearthfolk")
	_gate(
		"G18", "data/cultures/_observances.json & cultural holidays loaded live via DataRoot",
		obs_kinds.size() == 6 and obs_cw.size() == 11
		and (h_check["all_holidays"] as Array).size() == 5
		and (h_check["settlement_observances"] as Array).size() == 3,
		"obs_kinds=%d cultures=%d hearthfolk_holidays=%d" % [obs_kinds.size(), obs_cw.size(), (h_check["all_holidays"] as Array).size()]
	)

	# G19: Exact Cultural Holiday Countdown & Active TODAY Banner + Year Wrap
	# Hearthfolk Harvest Home: year_frac 0.55 -> doy = round(0.55 * 360) + 1 = 199 (duration 2 days: 199, 200)
	# Hearthfolk Plough Monday: year_frac 0.02 -> doy = round(0.02 * 360) + 1 = 8
	var hol_2before := hud.evaluate_holiday_tracker(196, 197, "hearthfolk")
	var hol_1before := hud.evaluate_holiday_tracker(197, 198, "hearthfolk")
	var hol_day1 := hud.evaluate_holiday_tracker(198, 199, "hearthfolk")
	var hol_day2 := hud.evaluate_holiday_tracker(199, 200, "hearthfolk")
	var hol_wrap := hud.evaluate_holiday_tracker(358, 359, "hearthfolk") # 359 -> 8 next year = 9 days!
	_gate(
		"G19", "Exact holiday countdown math (In 2 days / In 1 day / TODAY Day 1-2 / Year-Wrap)",
		int(hol_2before["days_until_next_major"]) == 2
		and String(hol_2before["primary_banner"]).begins_with("In 2 days: Harvest Home")
		and int(hol_1before["days_until_next_major"]) == 1
		and String(hol_1before["primary_banner"]).begins_with("In 1 day: Harvest Home")
		and bool(hol_day1["is_holiday_today"])
		and String(hol_day1["primary_banner"]).contains("TODAY: Harvest Home")
		and String(hol_day1["primary_banner"]).contains("Day 1/2")
		and bool(hol_day2["is_holiday_today"])
		and String(hol_day2["primary_banner"]).contains("Day 2/2")
		and int(hol_wrap["days_until_next_major"]) == 9
		and String(hol_wrap["primary_banner"]).begins_with("In 9 days: Plough Monday"),
		"2d/1d/TODAY(1-2)/wrap(9d) exact"
	)
	digest_payload["holiday_checks"] = {
		"d197": String(hol_2before["primary_banner"]),
		"d199": String(hol_day1["primary_banner"]),
		"d359": String(hol_wrap["primary_banner"]),
	}

	# G20: Multi-Culture Localized Observances (`_observances.json` + theme names)
	var imp_obs := hud.get_settlement_observances("imperial", 11)
	var fjo_obs := hud.get_settlement_observances("fjordfolk", 12)
	var frg_obs := hud.get_settlement_observances("forgefolk", 13)
	var imp_names: Array[String] = []
	for o: Dictionary in imp_obs:
		imp_names.append(String(o["name"]))
	var fjo_names: Array[String] = []
	for o: Dictionary in fjo_obs:
		fjo_names.append(String(o["name"]))
	var frg_names: Array[String] = []
	for o: Dictionary in frg_obs:
		frg_names.append(String(o["name"]))
	_gate(
		"G20", "Culture-localized minor observances resolved from _observances.json & fantasy theme",
		imp_obs.size() == 3 and fjo_obs.size() == 3 and frg_obs.size() == 3
		and ("Nundinae" in imp_names or "Collegium Day" in imp_names)
		and ("Strand-Day" in fjo_names or "Hall-Blot" in fjo_names or "Spear-Night" in fjo_names or "the Fortnight Fair" in fjo_names)
		and ("Hammer-Day" in frg_names),
		"imperial=%s forgefolk=%s" % [",".join(imp_names), ",".join(frg_names)]
	)

	# G21: Full UiSkin Culture Switching & WCAG >= 4.5:1 Contrast Across ALL 13 Skins + dark_rot
	var all_skins: Array[String] = []
	for sid: String in UiSkin.known_skin_ids():
		all_skins.append(sid)
	all_skins.append("dark_rot")
	var skins_ok := true
	var min_wcag_seen := 99.0
	for sid: String in all_skins:
		hud.apply_skin(sid)
		var rep := hud.get_contrast_report()
		var rmin := float(rep["min_contrast"])
		min_wcag_seen = minf(min_wcag_seen, rmin)
		if not bool(rep["passes_wcag_aa"]) or not hud.is_all_upright():
			skins_ok = false
	_gate(
		"G21", "All 14 UiSkin variants (neutral, dark, dark_rot + 11 cultures) upright & WCAG >= 4.5:1",
		skins_ok and min_wcag_seen >= 4.5,
		"skins=%d min_contrast=%.2f:1" % [all_skins.size(), min_wcag_seen]
	)

	# G22: Expandable 4-Season Festival Almanac Drawer
	hud.set_culture("hearthfolk", true)
	hud.set_almanac_expanded(true)
	var st_exp := hud.refresh()
	var drawer_vis_on := hud._drawer_panel.visible
	var cards_populated := true
	for sname: String in CalendarSeasonHud.SEASONS:
		var card: Dictionary = hud._season_cards[sname] as Dictionary
		if String((card["climate"] as Label).text) == "" or String((card["holidays"] as Label).text) == "":
			cards_populated = false
	hud.set_almanac_expanded(false)
	var drawer_vis_off := hud._drawer_panel.visible
	_gate(
		"G22", "Expandable 4-Season Festival Almanac drawer toggles cleanly with live climate & holidays",
		drawer_vis_on and (not drawer_vis_off) and cards_populated
		and bool(st_exp["almanac_expanded"])
		and String(hud._observances_body_lbl.text) != ""
		and String(hud._ephemeris_body_lbl.text).contains("Tide:"),
		"4_season_cards=ok"
	)

	# G23: PhotoMode & Pause visibility suppression
	hud.set_photo_mode_hidden(true)
	var vis_photo := hud.visible
	hud.set_paused_hidden(true)
	hud.set_photo_mode_hidden(false)
	var vis_still_paused := hud.visible
	hud.set_paused_hidden(false)
	var vis_restored := hud.visible
	_gate(
		"G23", "PhotoMode & Pause visibility suppression hides & restores HUD cleanly",
		(not vis_photo) and (not vis_still_paused) and vis_restored and (not hud.is_suppressed()),
		"photo=hidden paused=hidden restored=visible"
	)

	# G24: ClientPrefs integration (`ui_scale`, `text_size`, `colour_blind_cues`) from ConfigOverrideValidator
	hud.apply_client_prefs(val, 0)
	var st_cb := hud.refresh()
	var hud_s1 := CalendarSeasonHud.new(1, "fjordfolk", "fjordfolk", TEST_SEED, 9)
	root.add_child(hud_s1)
	await _flush_frames(2)
	hud_s1.bind_systems(weather, astro, "fjordfolk", "Skagvik", 9, TEST_SEED, 1)
	hud_s1.apply_client_prefs(val, 1)
	var st_s1 := hud_s1.refresh()
	_gate(
		"G24", "Validated ClientPrefs (`ui_scale`, `text_size`, `colour_blind_cues`) drive per-slot HUD scaling",
		is_equal_approx(hud.ui_scale, 1.25) and is_equal_approx(hud.text_scale, 1.35)
		and String(st_cb["ui_season_text"]).begins_with("[")
		and is_equal_approx(hud_s1.ui_scale, 0.85) and is_equal_approx(hud_s1.text_scale, 0.95)
		and not String(st_s1["ui_season_text"]).begins_with("["),
		"slot0_scale=1.25/1.35+cb slot1_scale=0.85/0.95"
	)

	# G25: CalendarSeasonHud lossless export_state_dict / import_state_dict round-trip
	hud.set_almanac_expanded(true)
	var hud_exp := hud.export_state_dict()
	var hud_clone := CalendarSeasonHud.new()
	root.add_child(hud_clone)
	await _flush_frames(1)
	var hud_imp := hud_clone.import_state_dict(hud_exp)
	_gate(
		"G25", "CalendarSeasonHud lossless export_state_dict/import_state_dict round-trip",
		bool(hud_imp["ok"])
		and hud_clone.world_seed == TEST_SEED
		and hud_clone.culture_id == hud.culture_id
		and hud_clone.active_skin_id == hud.active_skin_id
		and hud_clone.almanac_expanded == true
		and is_equal_approx(hud_clone.ui_scale, hud.ui_scale)
		and RealmRng.hash_variant(hud_clone.export_state_dict()) == RealmRng.hash_variant(hud_exp),
		"hud_state_hash_match=true"
	)
	digest_payload["hud_state_fp"] = RealmRng.hash_variant(hud_exp)

	# G26: Multi-Slot Simultaneous CalendarSeasonHud Independence (Slot 0 vs Slot 1, zero bleed!)
	hud.set_culture("imperial", true)
	hud_s1.set_culture("wellfolk", true)
	hud.set_paused_hidden(true)
	var s0_st := hud.get_almanac_state()
	var s1_st := hud_s1.get_almanac_state()
	hud.set_paused_hidden(false)
	_gate(
		"G26", "Simultaneous multi-slot CalendarSeasonHud instances run with 0 cross-slot bleed",
		int(s0_st["player_slot"]) == 0 and int(s1_st["player_slot"]) == 1
		and String(s0_st["culture_id"]) == "imperial" and String(s1_st["culture_id"]) == "wellfolk"
		and String(s0_st["skin_id"]) == "imperial" and String(s1_st["skin_id"]) == "wellfolk"
		and (not bool(s0_st["ui_visible"])) and bool(s1_st["ui_visible"]),
		"slot0=imperial(paused) slot1=wellfolk(visible)"
	)

	# G27: Zero Leaked Orphan Nodes after Teardown
	hud.teardown()
	hud_s1.teardown()
	hud_clone.teardown()
	hud.queue_free()
	hud_s1.queue_free()
	hud_clone.queue_free()
	await _flush_frames(4)
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := orphans_after - orphans_before
	_gate(
		"G27", "Zero leaked orphan nodes after CalendarSeasonHud teardown & free",
		orphan_delta == 0,
		"before=%d after=%d delta=%d" % [orphans_before, orphans_after, orphan_delta]
	)

	# G28: Bit-identical deterministic CONFIG_CALENDAR_DIGEST
	var digest := RealmRng.hash_variant(digest_payload)
	_gate(
		"G28", "Deterministic SHA-256 CONFIG_CALENDAR_DIGEST generated cleanly",
		digest.length() == 64,
		"len=%d" % digest.length()
	)
	print("CONFIG_CALENDAR_DIGEST=%s" % digest)
	print("=== SUMMARY: %d passed, %d failed (total %d gates) ===" % [_passed, _failed, _passed + _failed])

	quit(0 if _failed == 0 else 1)
