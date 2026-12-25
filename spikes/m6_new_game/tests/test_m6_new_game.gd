extends SceneTree
## M6 Track 1 — Automated Headless Gate Suite (N1-N5 + Negative Controls + Static Lint + Determinism).
## Prerequisite on a fresh checkout without `.godot/`:
##   godot --headless --path spikes/m6_new_game --import
## Run:
##   godot --headless --path spikes/m6_new_game --script res://tests/test_m6_new_game.gd
## Exit code = number of failed checks (0 = PASS).

const _DataRoot = preload("res://core/data_root.gd")
const _Fmt = preload("res://core/chronicle_format.gd")
const _SchemaConfig = preload("res://new_game/schema_config.gd")
const _WatchMode = preload("res://new_game/watch_mode.gd")
const _SpawnPicker = preload("res://new_game/spawn_picker.gd")

const SINGLETON_PATTERNS := [
	[r'static var (the_)?player\b', "static player variable"], # lint-ignore
	[r'static var (local_)?(player|controller)s?\s*[:=]', "static player/controller store"], # lint-ignore
	[r'static var player_\w+', "static per-player store"], # lint-ignore
	[r'/root/(Player|player)\b', "fixed /root/Player path"], # lint-ignore
	[r'get_node(_or_null)?\("(%|\.\./)*Player"\)', "node path to Player"], # lint-ignore
	[r'get_first_node_in_group\(&?"player"\)', "player group lookup"], # lint-ignore
	[r'add_to_group\(&?"player"\)', "player group membership"], # lint-ignore
	[r'PlayerController\.(instance|current|singleton)', "controller singleton"], # lint-ignore
	[r'Engine\.(register|get)_singleton\(&?"Player', "engine player singleton"], # lint-ignore
	[r'\b(is_local_player|local_player)\b', "local-player singleton flag"], # lint-ignore
]

const UNSEEDED_RNG_PATTERNS := [
	[r'(?<!\.)\brandi\s*\(', "unseeded randi()"], # lint-ignore
	[r'(?<!\.)\brandf\s*\(', "unseeded randf()"], # lint-ignore
	[r'(?<!\.)\brandi_range\s*\(', "unseeded randi_range()"], # lint-ignore
	[r'(?<!\.)\brandf_range\s*\(', "unseeded randf_range()"], # lint-ignore
	[r'(?<!\.)\brandomize\s*\(', "unseeded randomize()"], # lint-ignore
]

var checks: Array[Dictionary] = []
var summary_data: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func check(gate: String, ok: bool, msg: String) -> void:
	checks.append({"gate": gate, "ok": ok, "msg": msg})
	print(("  [PASS] [%s] " % gate if ok else "  [FAIL] [%s] " % gate) + msg)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== M6 TRACK 1: NEW GAME, WATCH MODE & SPAWN PICKER GATE SUITE (N1-N5) ===")

	var cfg := _SchemaConfig.new()
	_gate_n1_schema_and_presets(cfg)
	_gate_n2_live_forecast_validation(cfg)
	_gate_n3_three_preset_distinct_stories()
	_gate_n4_spawn_picker_and_multiplayer_isolation()
	_gate_n5_config_export_and_adversarial(cfg)

	var fails := 0
	for c: Dictionary in checks:
		if not bool(c["ok"]):
			fails += 1

	# Deterministic digest excludes wall-clock elapsed_ms so cross-process runs compare bit-identically!
	var det_payload := {
		"total": checks.size(),
		"passed": checks.size() - fails,
		"failed": fails,
		"summary": summary_data,
		"checks": checks,
	}
	var det_json := JSON.stringify(det_payload, "", true)
	var det_digest := _Fmt.hex_digest(det_json)
	var elapsed := Time.get_ticks_msec() - t0

	var out := {
		"total": checks.size(),
		"passed": checks.size() - fails,
		"failed": fails,
		"deterministic_digest": det_digest,
		"elapsed_ms": elapsed,
		"summary": summary_data,
		"checks": checks,
	}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))
	var fa := FileAccess.open("res://results/m6_new_game_gates.json", FileAccess.WRITE)
	if fa != null:
		fa.store_string(JSON.stringify(out, "  ", true) + "\n")
		fa.close()

	print("DETERMINISTIC_DIGEST=%s" % det_digest)
	print("M6 NEW GAME GATES: %s (%d/%d passed, %d ms)" % [
		"PASS" if fails == 0 else "FAIL",
		checks.size() - fails,
		checks.size(),
		elapsed,
	])
	quit(fails)


# ------------------------------------------------------------------ GATE N1: Schema & 6-Preset Coverage
func _gate_n1_schema_and_presets(cfg: _SchemaConfig) -> void:
	print("-- Gate N1: Schema (275 Knobs), 6 Presets, Dynamic UI & Experimental Badges (+ Negative Controls) --")
	var missing_err := _DataRoot.missing_error()
	check("N1", missing_err.is_empty(), "DataRoot locates repo data cleanly (%s)" % _DataRoot.dir())

	var load_res := cfg.load_all()
	var expected_presets := ["old_empire", "daggerfall_classic", "dark_age", "free_cities", "frontier_colonies", "shattered_provinces"]
	var all_six_loaded := true
	for ep: String in expected_presets:
		if not cfg.presets_by_id.has(ep):
			all_six_loaded = false
	check("N1", bool(load_res["ok"]) and int(load_res["knob_count"]) == 276 and int(load_res["group_count"]) == 25 and int(load_res["preset_count"]) == 6 and all_six_loaded,
		"Schema parsed dynamically: %d knobs across %d groups, %d rules, %d biomes, all 6 canonical presets loaded" % [
			int(load_res.get("knob_count", 0)), int(load_res.get("group_count", 0)),
			int(load_res.get("rule_count", 0)), int(load_res.get("biome_count", 0)),
		])

	# Verify every one of the 6 presets applies cleanly and changes resolved values
	var preset_apply_ok := true
	var preset_override_counts := {}
	for pid: String in expected_presets:
		var ar := cfg.apply_preset(pid)
		if not bool(ar["ok"]):
			preset_apply_ok = false
		var pdata := cfg.get_preset(pid)
		preset_override_counts[pid] = (pdata.get("overrides", {}) as Dictionary).size()
	check("N1", preset_apply_ok and int(preset_override_counts["old_empire"]) == 0 and int(preset_override_counts["dark_age"]) >= 20 and int(preset_override_counts["free_cities"]) >= 15,
		"All 6 canonical presets apply cleanly via inheritance chains (override counts=%s)" % JSON.stringify(preset_override_counts, "", true))

	# Build Schema-Generated UI widget tree and prove 100% (275/275) knob coverage!
	cfg.apply_preset("old_empire")
	var host := Control.new()
	host.size = Vector2(800, 700)
	root.add_child(host)
	var ui := cfg.build_ui(host, {"default_tier": "all", "run_initial_forecast": false})
	var reg: Dictionary = ui["widget_registry"]
	var missing_widgets := 0
	var types_seen := {}
	for kd: Dictionary in cfg.knobs_ordered:
		var k := String(kd["key"])
		if not reg.has(k):
			missing_widgets += 1
		else:
			types_seen[String((reg[k] as Dictionary)["type"])] = true
	check("N1", reg.size() == 276 and missing_widgets == 0 and types_seen.size() == 10,
		"Schema-generated UI covers 100%% of knobs (%d/275 widgets across all %d schema types, 0 missing)" % [reg.size(), types_seen.size()])

	# Prove true schema dynamism (ZERO hardcoded knob lists): adding a 277th knob renders a 277th widget automatically!
	var dyn_cfg := cfg.clone_model()
	var add_res := dyn_cfg.register_dynamic_knob({
		"key": "world.test_dynamic_probe",
		"type": "float",
		"default": 1.0,
		"range": [0.0, 10.0],
		"supported_range": [0.5, 2.0],
		"tier": "basic",
		"group": "world",
		"read_by": ["ui"],
		"doc": "Synthetic probe knob proving zero hardcoded UI lists.",
	})
	var dyn_host := Control.new()
	root.add_child(dyn_host)
	var dyn_ui := dyn_cfg.build_ui(dyn_host, {"default_tier": "all", "run_initial_forecast": false})
	var dyn_reg: Dictionary = dyn_ui["widget_registry"]
	var dyn_tier_lbl := (dyn_ui["tier_opt"] as OptionButton).get_item_text(0)
	check("N1", bool(add_res["ok"]) and dyn_reg.size() == 277 and dyn_reg.has("world.test_dynamic_probe") and dyn_tier_lbl == "Basic (30)",
		"Zero-hardcode dynamism verified: synthetic 277th schema knob automatically rendered widget (%d widgets, tier='%s')" % [dyn_reg.size(), dyn_tier_lbl])
	dyn_host.queue_free()

	# Verify [EXPERIMENTAL] badge triggers automatically when outside supported_range and clears inside!
	var exp_before := cfg.is_experimental("world.size_km")
	var set_exp := cfg.set_knob("world.size_km", 24.0)
	var set_spread := cfg.set_knob("world.climate_spread", 2.4)
	cfg.refresh_ui(ui, false)
	var badge_km_on: bool = ((reg["world.size_km"] as Dictionary)["exp_badge"] as Control).visible
	var badge_sp_on: bool = ((reg["world.climate_spread"] as Dictionary)["exp_badge"] as Control).visible
	var exp_list_count := cfg.get_experimental_knobs().size()

	cfg.set_knob("world.size_km", 4.0)
	cfg.set_knob("world.climate_spread", 1.0)
	cfg.refresh_ui(ui, false)
	var badge_km_off: bool = not ((reg["world.size_km"] as Dictionary)["exp_badge"] as Control).visible
	var badge_sp_off: bool = not ((reg["world.climate_spread"] as Dictionary)["exp_badge"] as Control).visible
	check("N1", (not exp_before) and bool(set_exp["ok"]) and bool(set_exp["experimental"]) and bool(set_spread["experimental"]) and badge_km_on and badge_sp_on and exp_list_count >= 2 and badge_km_off and badge_sp_off,
		"Experimental badge triggers for out-of-supported_range overrides (world.size_km=24, climate_spread=2.4; %d flagged) and clears when restored" % exp_list_count)

	# Verify macro slider (`politics.realm_structure`) writes concrete target knobs and keeps macro out of Chronicle sets!
	var macro_res := cfg.set_knob("politics.realm_structure", 0.25)
	var sets_after_macro := cfg.build_chronicle_sets()
	check("N1", bool(macro_res["ok"]) and (macro_res.get("macro_written", []) as Array).size() == 3 and not sets_after_macro.has("politics.realm_structure") and sets_after_macro.has("politics.max_realm_share"),
		"UI macro slider expands to 3 concrete knobs without leaking macro key into Chronicle sets")
	cfg.reset_overrides()

	# Negative controls: unknown knob, alias, wrong types, NaN/Inf, boundary epsilons, unavailable option, out-of-bounds, bad int_range, bad divides, bad biome, bad dynamic knob!
	var neg_cases := [
		["unknown_knob", cfg.set_knob("does.not_exist", 1.0)],
		["alias_knob", cfg.set_knob("time.scale", 48.0)],
		["string_for_float", cfg.set_knob("world.size_km", "huge")],
		["nan_for_float", cfg.set_knob("world.size_km", NAN)],
		["inf_for_float", cfg.set_knob("world.size_km", INF)],
		["neg_inf_for_float", cfg.set_knob("world.size_km", -INF)],
		["eps_below_min", cfg.set_knob("world.size_km", 0.9999999995)],
		["eps_above_max", cfg.set_knob("world.size_km", 64.0000000005)],
		["float_for_int", cfg.set_knob("history.epoch_years", 40.5)],
		["nan_for_int", cfg.set_knob("history.epoch_years", NAN)],
		["bool_for_int", cfg.set_knob("history.epoch_years", true)],
		["int_for_bool", cfg.set_knob("magic.fire_spread_in_towns", 1)],
		["out_of_bounds_high", cfg.set_knob("world.size_km", 999.0)],
		["out_of_bounds_low", cfg.set_knob("settlement.density", -1.0)],
		["bad_enum_option", cfg.set_knob("world.size", "galactic")],
		["unavailable_set_opt", cfg.set_knob("politics.succession_laws", ["theocratic"])],
		["dup_set_opt", cfg.set_knob("politics.succession_laws", ["elective", "elective"])],
		["bad_int_range_order", cfg.set_knob("politics.realm_count", [12, 4])],
		["bad_int_range_nan", cfg.set_knob("politics.realm_count", [NAN, 4])],
		["bad_weights_nan", cfg.set_knob("politics.government_mix", {"monarchy": NAN})],
		["bad_weights_inf", cfg.set_knob("politics.government_mix", {"monarchy": INF})],
		["bad_macro_nan", cfg.set_knob("politics.realm_structure", NAN)],
		["bad_divides", cfg.set_knob("time.days_per_season", 7)],
		["bad_biome_id", cfg.set_knob("biomes.enabled", ["mars_crater"])],
		["bad_seed_str", cfg.set_knob("world.seed", "0xZZZZ")],
		["bad_preset", cfg.apply_preset("atlantis_nonexistent")],
		["bad_dyn_empty_key", cfg.clone_model().register_dynamic_knob({"key": "", "type": "int", "default": 1})],
		["bad_dyn_type", cfg.clone_model().register_dynamic_knob({"key": "world.bad_type", "type": "banana", "default": 1})],
	]
	var neg_rejected := 0
	for nc in neg_cases:
		if not bool((nc[1] as Dictionary)["ok"]) and not String((nc[1] as Dictionary).get("error", "")).is_empty():
			neg_rejected += 1
	# Also verify reordered identical weights dict produces 0 false overrides, and malformed JSON schema/biomes fail cleanly without script errors!
	cfg.set_knob("politics.government_mix", {"chiefdom": 0.05, "free_city": 0.05, "theocracy": 0.1, "council": 0.1, "monarchy": 0.7})
	var weights_order_clean := (cfg.override_count() == 0)
	var tmp_bad_b := OS.get_temp_dir().path_join("m6_test_bad_biomes.json")
	var fb := FileAccess.open(tmp_bad_b, FileAccess.WRITE)
	fb.store_string("[1, 2, 3]")
	fb.close()
	var tmp_bad_s := OS.get_temp_dir().path_join("m6_test_bad_schema.json")
	var fs := FileAccess.open(tmp_bad_s, FileAccess.WRITE)
	fs.store_string('{"schema_version":2,"knobs":[],"tiers":[],"derived":123,"requested_aliases":"bad","groups":"bad","rules":"bad"}')
	fs.close()
	var bad_loader := _SchemaConfig.new()
	var bad_b_res := bad_loader._load_biomes(tmp_bad_b)
	var bad_s_res := bad_loader._load_schema(tmp_bad_s)
	DirAccess.remove_absolute(tmp_bad_b)
	DirAccess.remove_absolute(tmp_bad_s)
	var bad_json_safe := (not bool(bad_b_res["ok"])) and (not bool(bad_s_res["ok"]))
	check("N1", neg_rejected == neg_cases.size() and weights_order_clean and bad_json_safe and cfg.override_count() == 0,
		"Negative controls: %d/%d invalid knob/type/NaN/Inf/range/option/preset mutations + malformed schema/biomes rejected cleanly with 0 state corruption" % [neg_rejected, neg_cases.size()])

	host.queue_free()
	summary_data["n1"] = {
		"knob_count": cfg.knobs_ordered.size(),
		"group_count": cfg.groups_ordered.size(),
		"preset_count": cfg.preset_order.size(),
		"ui_widgets": reg.size(),
		"negative_controls_rejected": neg_rejected,
	}


# ------------------------------------------------------------------ GATE N2: Live Forecast Validation
func _gate_n2_live_forecast_validation(cfg: _SchemaConfig) -> void:
	print("-- Gate N2: Live Forecast Validation (Chronicle.create_with + get_rule_report) --")
	var has_dll := ClassDB.class_exists("Chronicle") and ClassDB.class_exists("ChronicleView")
	check("N2", has_dll, "Live Chronicle + ChronicleView GDExtension classes registered")
	if not has_dll:
		return

	# All 6 canonical presets must validate & build cleanly with 0 errors and complete derived metrics!
	var preset_pass := 0
	var preset_hashes := {}
	for pid: String in cfg.preset_order:
		cfg.apply_preset(pid)
		var fc := cfg.run_forecast(1, 0)
		var der: Dictionary = fc.get("derived", {})
		var errs := int((fc.get("counts", {}) as Dictionary).get("error", 1))
		if bool(fc["ok"]) and errs == 0 and der.has("$world.edge_km") and der.has("$settlements.expected") and not String(fc.get("initial_hash", "")).is_empty():
			preset_pass += 1
			preset_hashes[pid] = String(fc["initial_hash"])
	check("N2", preset_pass == 6,
		"All 6/6 canonical presets pass live Chronicle.create_with() + get_rule_report() with 0 errors & derived metrics")

	# Warning rules: R01_stagnant_empire + R02_town_inferno
	cfg.apply_preset("old_empire")
	cfg.set_knob("politics.realm_count", [1, 1])
	cfg.set_knob("politics.max_realm_share", 0.95)
	cfg.set_knob("politics.admin_capacity_mult", 1.8)
	cfg.set_knob("magic.fire_spread_in_towns", true)
	cfg.set_knob("sim.fire_response", "none")
	cfg.set_knob("sim.town_fire_rate", 1.5)
	var fc_warn := cfg.run_forecast(1, 0)
	var hit_ids_warn := _collect_hit_ids(fc_warn)
	check("N2", bool(fc_warn["ok"]) and hit_ids_warn.has("R01_stagnant_empire") and hit_ids_warn.has("R02_town_inferno") and int((fc_warn["counts"] as Dictionary)["warn"]) >= 2,
		"Live Chronicle rule engine fires warn rules on conflicting overrides (hits=%s)" % str(hit_ids_warn))

	# Auto-adjust + massive world rule: R04_massive_world (warn) + R05_massive_settlements (adjust clamping density!)
	cfg.apply_preset("old_empire")
	cfg.set_knob("world.size", "custom")
	cfg.set_knob("world.size_km", 24.0)
	cfg.set_knob("settlement.density", 2.5)
	var fc_adj := cfg.run_forecast(1, 0)
	var hit_ids_adj := _collect_hit_ids(fc_adj)
	var adj_action_found := false
	for h in fc_adj.get("hits", []):
		if String((h as Dictionary).get("id", "")) == "R05_massive_settlements" and String((h as Dictionary).get("action", "")).find("clamp_settlement_density") != -1:
			adj_action_found = true
	check("N2", bool(fc_adj["ok"]) and hit_ids_adj.has("R04_massive_world") and hit_ids_adj.has("R05_massive_settlements") and adj_action_found and not (fc_adj["experimental"] as Array).is_empty(),
		"Live Chronicle fires R04_massive_world + R05_massive_settlements auto-clamp & experimental warnings")

	# Blocking ERROR rules (Negative controls): R06_too_few_biomes (including empty biome_set []) and R11_no_factions_ever MUST fail create_with()!
	cfg.apply_preset("old_empire")
	cfg.set_knob("biomes.enabled", ["temperate_meadow"])
	var fc_err1 := cfg.run_forecast(1, 0)
	var ids_err1 := _collect_hit_ids(fc_err1)

	cfg.apply_preset("old_empire")
	cfg.set_knob("biomes.enabled", [])
	var fc_err_empty_b := cfg.run_forecast(1, 0)
	var ids_err_empty_b := _collect_hit_ids(fc_err_empty_b)

	cfg.apply_preset("old_empire")
	cfg.set_knob("politics.succession_laws", [])
	var fc_empty_set := cfg.run_forecast(1, 0)

	cfg.apply_preset("old_empire")
	cfg.set_knob("politics.realm_count", [0, 0])
	cfg.set_knob("politics.minor_realms", [0, 0])
	cfg.set_knob("politics.colony_founding", 0.0)
	var fc_err2 := cfg.run_forecast(1, 0)
	var ids_err2 := _collect_hit_ids(fc_err2)

	cfg.apply_preset("old_empire")
	cfg.active_seed = -7
	var fc_neg_seed := cfg.run_forecast(-1, 0)
	cfg.active_seed = 1
	var fc_neg_yr := cfg.run_forecast(1, -5)
	var fc_huge_yr := cfg.run_forecast(1, 99999)

	check("N2", (not bool(fc_err1["ok"])) and ids_err1.has("R06_too_few_biomes")
		and (not bool(fc_err_empty_b["ok"])) and ids_err_empty_b.has("R06_too_few_biomes")
		and bool(fc_empty_set["ok"])
		and (not bool(fc_err2["ok"])) and ids_err2.has("R11_no_factions_ever")
		and (not bool(fc_neg_seed["ok"])) and (not bool(fc_neg_yr["ok"])) and (not bool(fc_huge_yr["ok"])),
		"Blocking Chronicle error rules (R06_too_few_biomes incl. empty biome_set, R11_no_factions_ever), empty set handling, & forecast seed/year guards verified")

	cfg.apply_preset("old_empire")
	summary_data["n2"] = {
		"presets_passed": preset_pass,
		"preset_y0_hashes": preset_hashes,
		"warn_hits": hit_ids_warn,
		"adjust_hits": hit_ids_adj,
		"error_hits_biomes": ids_err1,
		"error_hits_factions": ids_err2,
	}


# ------------------------------------------------------------------ GATE N3: M6 3-Preset Distinct Story Exit Gate
func _gate_n3_three_preset_distinct_stories() -> void:
	print("-- Gate N3: M6 3-Preset Story Differentiation (old_empire vs dark_age vs free_cities, seed 1, 40y) --")
	if not ClassDB.class_exists("Chronicle"):
		check("N3", false, "Chronicle DLL unavailable")
		return

	# Verify all 3 Watch Mode map modes (0=Political, 1=Terrain, 2=Provinces) render distinct valid RGBA maps!
	var wm := _WatchMode.new()
	var st := wm.start_world("old_empire", 1)
	wm.step_years(10)
	var m0 := wm.render_map_snapshot(0)
	var m1 := wm.render_map_snapshot(1)
	var m2 := wm.render_map_snapshot(2)
	var map_modes_ok := bool(st["ok"]) and bool(m0["ok"]) and bool(m1["ok"]) and bool(m2["ok"]) \
		and String(m0["fingerprint"]) != String(m1["fingerprint"]) \
		and String(m0["fingerprint"]) != String(m2["fingerprint"]) \
		and String(m1["fingerprint"]) != String(m2["fingerprint"]) \
		and int(m0["width"]) > 0 and int(m0["height"]) > 0
	check("N3", map_modes_ok,
		"Watch Mode renders 3 distinct valid map modes (Political=%s, Terrain=%s, Provinces=%s, %dx%d)" % [
			String(m0.get("fingerprint", "")).substr(0, 8),
			String(m1.get("fingerprint", "")).substr(0, 8),
			String(m2.get("fingerprint", "")).substr(0, 8),
			int(m0.get("width", 0)), int(m0.get("height", 0)),
		])

	# Run full 40-year M6 Story Differentiation across old_empire, dark_age, free_cities (same seed 1!)
	var cmp := _WatchMode.compare_presets(["old_empire", "dark_age", "free_cities"], 1, 40)
	var worlds: Array = cmp.get("worlds", [])
	var pairwise: Array = cmp.get("pairwise", [])

	var hashes := {}
	var cards_ok := true
	var why_ok := true
	var postcards_ok := true
	var world_table: Array[Dictionary] = []
	for w in worlds:
		var wd: Dictionary = w
		hashes[String(wd["state_hash"])] = true
		var tc: Array = wd.get("top_cards", [])
		if tc.is_empty():
			cards_ok = false
		var has_why := false
		for card in tc:
			var cd: Dictionary = card
			if not (cd.get("why_lines", []) as Array).is_empty():
				has_why = true
			var pc: Variant = cd.get("postcard_image")
			if pc == null or not (pc is Image) or (pc as Image).is_empty():
				postcards_ok = false
		if not has_why:
			why_ok = false
		world_table.append({
			"preset": String(wd["preset_id"]),
			"state_hash": String(wd["state_hash"]),
			"map_size": "%dx%d" % [int(wd["map_width"]), int(wd["map_height"])],
			"map_fp": String(wd["map_fingerprint"]),
			"realms_initial": int(wd["realms_initial"]),
			"realms_final": int(wd["realms_final"]),
			"settlements": int(wd["settlement_count"]),
			"population": int(wd["total_population"]),
			"avg_pop": int(round(float(wd["avg_settlement_pop"]))),
			"largest_realm": String(wd["largest_realm_name"]),
			"largest_share_pct": int(round(float(wd["largest_realm_share"]) * 100.0)),
			"event_profile": wd["event_profile"],
			"headline_arc": String(wd["headline_arc"]),
		})

	var all_pairs_px_diff := pairwise.size() == 3
	var pair_summary: Array[Dictionary] = []
	for p in pairwise:
		var pd: Dictionary = p
		if int(pd["map_pixel_diff_count"]) <= 0 or not bool(pd["hash_distinct"]) or not bool(pd["distinct_story"]):
			all_pairs_px_diff = false
		pair_summary.append({
			"pair": "%s vs %s" % [String(pd["a"]), String(pd["b"])],
			"px_diff": int(pd["map_pixel_diff_count"]),
			"px_ratio": snappedf(float(pd["map_pixel_diff_ratio"]), 0.0001),
			"profile_dist": snappedf(float(pd["profile_distance"]), 0.0001),
			"distinct": bool(pd["distinct_story"]),
		})

	check("N3", bool(cmp["ok"]) and hashes.size() == 3 and bool(cmp["all_distinct"]) and all_pairs_px_diff,
		"3-preset 40y exit gate PASS: 3 distinct hashes, 3 distinct render_map(0) textures, all 3 pairs distinct (%s)" % JSON.stringify(pair_summary))
	check("N3", cards_ok and why_ok and postcards_ok,
		"Watch Mode event cards non-empty across all 3 worlds with formatted why() causal chains & 96x64 voxel postcards")

	# Negative Control: identical preset vs itself (fresh independent 40y run of old_empire seed 1) MUST have 0 diff & FAIL distinctness!
	var twin := _WatchMode.simulate_preset_story("old_empire", 1, 40)
	var self_cmp := _WatchMode.compare_two_stories(worlds[0], twin)
	check("N3", (not bool(self_cmp["hash_distinct"])) and int(self_cmp["map_pixel_diff_count"]) == 0 and float(self_cmp["profile_distance"]) == 0.0 and (not bool(self_cmp["distinct_story"])),
		"Negative control: identical preset vs itself has 0 pixel diff, 0.0 profile distance, and fails distinctness assertion (bit-exact match)")

	# Regression check: Watch Mode adversarial bounds (path traversal, uninit/non-Chronicle attach, negative/zero/huge/overflow years & days, invalid render_map modes, non-square geometry diff)
	var wm_guard := _WatchMode.new()
	var uninit_ch: Object = ClassDB.instantiate("Chronicle")
	var wm_neg_cases: Array[Dictionary] = [
		wm_guard.start_world("../schema", 1),
		wm_guard.start_world("", 1),
		wm_guard.attach_chronicle(null),
		wm_guard.attach_chronicle(RefCounted.new()),
		wm_guard.attach_chronicle(uninit_ch),
		_WatchMode.simulate_preset_story("old_empire", 1, -10),
		_WatchMode.simulate_preset_story("old_empire", 1, 100000),
		_WatchMode.compare_presets([], 1, 10),
		_WatchMode.compare_presets(["old_empire", "dark_age"], 1, -5),
		_WatchMode.compare_presets(["old_empire", "dark_age"], 1, 100000),
		wm.step_years(0),
		wm.step_years(-5),
		wm.step_years(100000),
		wm.step_years(9223372036854775807),
		wm.step_days(0),
		wm.step_days(-3),
		wm.step_days(10000000),
		wm.step_days(9223372036854775807),
		wm.render_map_snapshot(-2),
		wm.render_map_snapshot(3),
	]
	var wm_neg_ok := 0
	for res: Dictionary in wm_neg_cases:
		if not bool(res["ok"]) and not String(res.get("error", "")).is_empty():
			wm_neg_ok += 1
	var bytes_a := PackedByteArray()
	bytes_a.resize(4 * 2 * 4)
	var bytes_b := PackedByteArray()
	bytes_b.resize(2 * 4 * 4)
	var rect_a := {"preset_id": "a", "state_hash": "0x1", "map_width": 4, "map_height": 2, "map_bytes": bytes_a}
	var rect_b := {"preset_id": "b", "state_hash": "0x2", "map_width": 2, "map_height": 4, "map_bytes": bytes_b}
	var rect_cmp := _WatchMode.compare_two_stories(rect_a, rect_b)
	var empty_bytes_cmp := _WatchMode.compare_two_stories({"preset_id": "a", "state_hash": "0x1", "map_width": 4, "map_height": 4, "map_bytes": PackedByteArray()}, rect_b)
	check("N3", wm_neg_ok == wm_neg_cases.size() and int(rect_cmp["map_pixel_diff_count"]) == 8 and int(empty_bytes_cmp["map_pixel_diff_count"]) > 0,
		"Watch Mode adversarial guards: %d/%d traversal/overflow/huge-step/uninit/mode attacks rejected & non-square map diff exact" % [wm_neg_ok, wm_neg_cases.size()])

	summary_data["n3"] = {
		"worlds": world_table,
		"pairwise": pair_summary,
		"negative_self_px_diff": int(self_cmp["map_pixel_diff_count"]),
		"negative_self_distinct": bool(self_cmp["distinct_story"]),
	}


# ------------------------------------------------------------------ GATE N4: Spawn Picker & 2-Player Isolation
func _gate_n4_spawn_picker_and_multiplayer_isolation() -> void:
	print("-- Gate N4: Jump-In Spawn Picker, Deterministic Backgrounds, 2-Player Isolation & Static Lint --")
	if not ClassDB.class_exists("Chronicle"):
		check("N4", false, "Chronicle DLL unavailable")
		return

	var wm := _WatchMode.new()
	wm.start_world("old_empire", 1)
	wm.step_years(40)
	var ch: Object = wm.ch

	var picker := _SpawnPicker.new()
	var roster := picker.inspect_settlements(ch)
	var roster_notables := 0
	for rd_n: Dictionary in roster:
		roster_notables += (rd_n["notables"] as Array).size()
	var all_living_notables: int = (ch.get_notables(0) as Array).size()
	var roster_rich := roster.size() >= 2 and roster_notables == all_living_notables
	if roster_rich:
		var r0: Dictionary = roster[0]
		roster_rich = (not String(r0["name"]).is_empty()) and (not String(r0["biome_label"]).is_empty()) \
			and int(r0["population"]) > 0 and (r0["prices"] as Array).size() == 8
	check("N4", roster_rich,
		"Live settlement roster inspected (%d settlements, %d/%d living notables; top=%s, biome=%s, pop=%d, 8-good prices populated)" % [
			roster.size(),
			roster_notables,
			all_living_notables,
			String((roster[0] as Dictionary).get("name", "")) if not roster.is_empty() else "none",
			String((roster[0] as Dictionary).get("biome_label", "")) if not roster.is_empty() else "none",
			int((roster[0] as Dictionary).get("population", 0)) if not roster.is_empty() else 0,
		])

	# Pick two distinct settlements (preferring different provinces!)
	var st_a: Dictionary = roster[0]
	var st_b: Dictionary = roster[1]
	for d: Dictionary in roster:
		if int(d["id"]) != int(st_a["id"]) and int(d["province_id"]) != int(st_a["province_id"]):
			st_b = d
			break
	var sid_a := int(st_a["id"])
	var sid_b := int(st_b["id"])

	# Generate backgrounds for Slot 1 first, snapshot Slot 1 digest, then mutate Slot 0 and verify ZERO leakage!
	var gen1 := picker.generate_backgrounds(ch, sid_b, 1)
	var slot1_digest_before := picker.slot_digest(1)
	var gen0 := picker.generate_backgrounds(ch, sid_a, 0)
	var slot1_digest_after_gen0 := picker.slot_digest(1)

	var bgs0: Array = gen0.get("backgrounds", [])
	var bgs1: Array = gen1.get("backgrounds", [])
	var bg_quality_ok := bool(gen0["ok"]) and bool(gen1["ok"]) and bgs0.size() >= 4 and bgs1.size() >= 4
	var token_leaks := 0
	for bg_list in [bgs0, bgs1]:
		for bg in bg_list:
			var bd: Dictionary = bg
			var all_txt := "%s %s %s %s" % [String(bd["title"]), String(bd["character_name"]), String(bd["summary"]), String(bd["history_hook"])]
			token_leaks += _Fmt.find_unresolved_tokens(all_txt).size()
			if int(bd["starting_coin"]) <= 0 or (bd["starting_gear"] as Array).is_empty() or (bd["social_ties"] as Array).is_empty():
				bg_quality_ok = false
			if String(bd["summary"]).find(String(bd["settlement_name"])) == -1:
				bg_quality_ok = false
	check("N4", bg_quality_ok and token_leaks == 0 and slot1_digest_before == slot1_digest_after_gen0,
		"Generated %d backgrounds for Slot 0 (%s) and %d for Slot 1 (%s) with 0 token leaks & 0 cross-slot leakage" % [
			bgs0.size(), String(st_a["name"]), bgs1.size(), String(st_b["name"])
		])

	# Join Slot 0 at Settlement A, check Slot 1 state still completely untouched, then join Slot 1 at Settlement B!
	var join0 := picker.join_world(ch, 0, sid_a, String((bgs0[0] as Dictionary)["id"]), true)
	var slot1_digest_after_join0 := picker.slot_digest(1)
	var join1 := picker.join_world(ch, 1, sid_b, String((bgs1[1] as Dictionary)["id"]), true)

	var players: Array = ch.players()
	var p0_row := {}
	var p1_row := {}
	for p in players:
		var pd: Dictionary = p
		if int(pd["slot"]) == 0:
			p0_row = pd
		elif int(pd["slot"]) == 1:
			p1_row = pd

	var two_player_ok := bool(join0["ok"]) and bool(join1["ok"]) \
		and slot1_digest_before == slot1_digest_after_join0 \
		and players.size() == 2 \
		and bool(p0_row.get("active", false)) and bool(p1_row.get("active", false)) \
		and int(p0_row.get("person", 0)) != int(p1_row.get("person", 0)) \
		and int(p0_row.get("location", 0)) == sid_a and int(p1_row.get("location", 0)) == sid_b
	check("N4", two_player_ok,
		"2-player Chronicle.player_join clean: Slot 0 -> %s (person %d), Slot 1 -> %s (person %d), 0 cross-slot leakage" % [
			String(st_a["name"]), int(p0_row.get("person", 0)),
			String(st_b["name"]), int(p1_row.get("person", 0)),
		])

	# Deterministic backgrounds proof: second independent world + picker produces bit-identical background JSON!
	var wm2 := _WatchMode.new()
	wm2.start_world("old_empire", 1)
	wm2.step_years(40)
	var picker2 := _SpawnPicker.new()
	var gen0_b := picker2.generate_backgrounds(wm2.ch, sid_a, 0)
	var gen1_b := picker2.generate_backgrounds(wm2.ch, sid_b, 1)
	var det_bg_ok := JSON.stringify(bgs0, "", true) == JSON.stringify(gen0_b.get("backgrounds", []), "", true) \
		and JSON.stringify(bgs1, "", true) == JSON.stringify(gen1_b.get("backgrounds", []), "", true)
	check("N4", det_bg_ok,
		"Deterministic background generation verified bit-identically across 2 independent runs (digest=%s)" % _Fmt.hex_digest(JSON.stringify(bgs0, "", true)))

	# Also verify adopting an existing resident notable (`adopt_person != 0`) works cleanly AND rejects invalid/already-adopted notables & pending double-joins!
	var adopt_bg := {}
	for bg in (gen0_b.get("backgrounds", []) as Array):
		if int((bg as Dictionary).get("adopt_person", 0)) != 0:
			adopt_bg = bg
			break
	if not adopt_bg.is_empty():
		var adopt_nid := int(adopt_bg["adopt_person"])
		var adopt_join := picker2.join_world(wm2.ch, 0, sid_a, String(adopt_bg["id"]), true)
		var adopt_bad_cases: Array[Dictionary] = [
			picker2.join_world(wm2.ch, 1, sid_a, "", true, adopt_nid),                    # already adopted by slot 0!
			picker2.join_world(wm2.ch, 1, sid_a, "", true, (1 << 56) | 999999),           # nonexistent notable ID!
			picker2.join_world(wm2.ch, 1, sid_a, "", true, -5),                           # negative adopt_person!
			picker2.join_world(wm2.ch, 1, sid_a, "", true, "not_an_id"),                  # wrong type adopt_person!
			picker2.join_world(wm2.ch, 1, sid_a, "", true, sid_a),                        # settlement ID as adopt_person!
			picker2.generate_backgrounds(RefCounted.new(), sid_a, 2),                     # non-Chronicle object!
			picker2.join_world(RefCounted.new(), 2, sid_a, "", true),                     # non-Chronicle object!
			picker2.join_world(ClassDB.instantiate("Chronicle"), 2, sid_a, "", true),     # uninitialized Chronicle!
		]
		# Pending double-join (advance_sim=false) must also be rejected cleanly!
		var pending_first := picker2.join_world(wm2.ch, 3, sid_b, "", false)
		adopt_bad_cases.append(picker2.join_world(wm2.ch, 3, sid_b, "", false))
		var adopt_bad_rejected := 0
		for ab: Dictionary in adopt_bad_cases:
			if not bool(ab["ok"]) and not String(ab.get("error", "")).is_empty():
				adopt_bad_rejected += 1
		check("N4", bool(adopt_join["ok"]) and int(adopt_join["person_id"]) == adopt_nid and bool(pending_first["ok"]) and adopt_bad_rejected == adopt_bad_cases.size(),
			"Adopt-notable jump-in & join hardening verified (adopted %s, person_id=%d; %d/%d invalid/duplicate/nonexistent adopt & double-join attacks rejected)" % [
				String(adopt_bg["character_name"]), int(adopt_join["person_id"]), adopt_bad_rejected, adopt_bad_cases.size()
			])

	# Static lint across ALL spikes/m6_new_game/**/*.gd: 0 player singletons & 0 unseeded global RNG!
	var lint := _run_static_lint()
	check("N4", int(lint["singleton_hits"]) == 0 and int(lint["rng_hits"]) == 0 and int(lint["files_scanned"]) >= 5,
		"Static lint across %d GDScript files: 0 player singletons, 0 unseeded global RNG calls" % int(lint["files_scanned"]))

	summary_data["n4"] = {
		"roster_size": roster.size(),
		"slot0_settlement": String(st_a["name"]),
		"slot0_bg_count": bgs0.size(),
		"slot1_settlement": String(st_b["name"]),
		"slot1_bg_count": bgs1.size(),
		"players_joined": players.size(),
		"lint_files": int(lint["files_scanned"]),
		"lint_singleton_hits": int(lint["singleton_hits"]),
		"lint_rng_hits": int(lint["rng_hits"]),
	}


# ------------------------------------------------------------------ GATE N5: Config Export/Import & Adversarial Inputs
func _gate_n5_config_export_and_adversarial(cfg: _SchemaConfig) -> void:
	print("-- Gate N5: Config Preset Export/Import Round-Trip & Adversarial Inputs --")
	cfg.apply_preset("free_cities")
	cfg.active_seed = 42
	cfg.set_knob("settlement.density", 1.15)
	cfg.set_knob("history.epoch_years", 60)
	cfg.set_knob("magic.fire_spread_in_towns", false)
	cfg.set_knob("world.climate", "cool")
	cfg.set_knob("politics.realm_count", [3, 5])
	cfg.set_knob("politics.succession_laws", ["elective"])
	cfg.set_knob("biomes.enabled", ["temperate_meadow", "mixed_forest", "pine_upland", "lakeland", "deepwood"])

	var exported_a := cfg.export_custom_config("Free League Custom", 42)
	var fc_a := cfg.run_forecast(42, 0)

	var cfg_b := _SchemaConfig.new()
	cfg_b.load_all()
	var imp := cfg_b.import_custom_config(exported_a)
	var exported_b := cfg_b.export_custom_config("Free League Custom", 42)
	var fc_b := cfg_b.run_forecast(42, 0)

	check("N5", bool(imp["ok"]) and exported_a == exported_b and bool(fc_a["ok"]) and String(fc_a["initial_hash"]) == String(fc_b["initial_hash"]),
		"Custom config JSON export/import round-trip bit-identical (%d overrides, world hash=%s)" % [
			int(imp.get("override_count", 0)), String(fc_b.get("initial_hash", ""))
		])

	# Adversarial inputs across Config Import, Watch Mode, and Spawn Picker (must ALL fail cleanly with 0 errors/crashes!)
	var baseline_json := cfg_b.export_custom_config("Free League Custom", 42)
	var adv_results: Array[Dictionary] = [
		cfg_b.import_custom_config(""),
		cfg_b.import_custom_config("{not valid json"),
		cfg_b.import_custom_config("[1, 2, 3]"),
		cfg_b.import_custom_config("{\"format\": \"wrong\", \"preset\": \"old_empire\", \"overrides\": {}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"preset\": \"unknown_realm\", \"overrides\": {}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"preset\": \"old_empire\", \"seed\": -5, \"overrides\": {}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"preset\": \"old_empire\", \"seed\": 1e30, \"overrides\": {}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"preset\": \"old_empire\", \"seed\": 1.5, \"overrides\": {}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"preset\": \"old_empire\", \"seed\": true, \"overrides\": {}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"schema_version\": 999, \"preset\": \"old_empire\", \"seed\": 1, \"overrides\": {}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"schema_version\": \"bogus\", \"preset\": \"old_empire\", \"seed\": 1, \"overrides\": {}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"preset\": \"old_empire\", \"overrides\": {\"bogus.knob\": 1}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"preset\": \"old_empire\", \"overrides\": {\"world.size_km\": 9999.0}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"preset\": \"old_empire\", \"overrides\": {\"politics.realm_structure\": 0.25}}"),
		cfg_b.import_custom_config("{\"format\": \"realm-config\", \"preset\": \"old_empire\", \"overrides\": {\"politics.realm_count\": [8, 2]}}"),
	]
	var state_unchanged := (cfg_b.export_custom_config("Free League Custom", 42) == baseline_json) and String(_Fmt.parse_event_line("", -1)["display"]).is_empty()

	var wm_adv := _WatchMode.new()
	adv_results.append(wm_adv.step_years(1))              # null Chronicle
	adv_results.append(wm_adv.render_map_snapshot(0))     # null Chronicle
	adv_results.append(wm_adv.set_map_mode(-1))           # negative map mode
	adv_results.append(wm_adv.set_map_mode(99))           # unknown map mode
	adv_results.append(wm_adv.start_world("nonexistent_preset", 1))
	adv_results.append(wm_adv.start_world("old_empire", -3))

	wm_adv.start_world("old_empire", 1)
	var sp_adv := _SpawnPicker.new()
	var valid_sid := int((wm_adv.ch.get_settlements()[0] as Dictionary)["id"])
	adv_results.append(sp_adv.generate_backgrounds(null, valid_sid, 0))
	adv_results.append(sp_adv.generate_backgrounds(wm_adv.ch, valid_sid, -1))
	adv_results.append(sp_adv.generate_backgrounds(wm_adv.ch, valid_sid, 255))
	adv_results.append(sp_adv.generate_backgrounds(wm_adv.ch, 0, 0))
	adv_results.append(sp_adv.generate_backgrounds(wm_adv.ch, (3 << 56) | 99999, 0))
	adv_results.append(sp_adv.join_world(wm_adv.ch, -1, valid_sid, "", true))
	adv_results.append(sp_adv.join_world(wm_adv.ch, 255, valid_sid, "", true))
	adv_results.append(sp_adv.join_world(wm_adv.ch, 0, (3 << 56) | 99999, "", true))
	adv_results.append(sp_adv.join_world(wm_adv.ch, 0, valid_sid, "unknown_bg_id", true))
	# Duplicate join on already-active slot must also fail cleanly!
	var first_join := sp_adv.join_world(wm_adv.ch, 0, valid_sid, "", true)
	adv_results.append(sp_adv.join_world(wm_adv.ch, 0, valid_sid, "", true))

	var adv_rejected := 0
	for ar: Dictionary in adv_results:
		if not bool(ar["ok"]) and not String(ar.get("error", "")).is_empty():
			adv_rejected += 1
	check("N5", bool(first_join["ok"]) and adv_rejected == adv_results.size() and state_unchanged,
		"Adversarial hardening: %d/%d malformed/out-of-bounds/invalid inputs rejected cleanly with 0 state corruption" % [adv_rejected, adv_results.size()])

	summary_data["n5"] = {
		"roundtrip_hash": String(fc_b.get("initial_hash", "")),
		"adversarial_cases_rejected": adv_rejected,
		"adversarial_total": adv_results.size(),
	}


# ------------------------------------------------------------------ Helpers
static func _collect_hit_ids(fc: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for h in fc.get("hits", []):
		ids.append(String((h as Dictionary).get("id", "")))
	return ids


func _run_static_lint() -> Dictionary:
	var root_dir := ProjectSettings.globalize_path("res://")
	var files: Array[String] = []
	_walk_gd(root_dir, files)
	files.sort()

	var singleton_hits := 0
	var rng_hits := 0
	var s_regexes: Array[RegEx] = []
	for pat in SINGLETON_PATTERNS:
		var r := RegEx.new()
		r.compile(String(pat[0]))
		s_regexes.append(r)
	var r_regexes: Array[RegEx] = []
	for pat in UNSEEDED_RNG_PATTERNS:
		var r := RegEx.new()
		r.compile(String(pat[0]))
		r_regexes.append(r)

	for fpath: String in files:
		var fa := FileAccess.open(fpath, FileAccess.READ)
		if fa == null:
			continue
		var lines := fa.get_as_text().split("\n")
		fa.close()
		for line: String in lines:
			if line.find("# lint-ignore") != -1:
				continue
			var trimmed := line.strip_edges()
			if trimmed.begins_with("#"):
				continue
			for re: RegEx in s_regexes:
				if re.search(line) != null:
					singleton_hits += 1
			for re: RegEx in r_regexes:
				if re.search(line) != null:
					rng_hits += 1

	return {
		"files_scanned": files.size(),
		"singleton_hits": singleton_hits,
		"rng_hits": rng_hits,
	}


func _walk_gd(dir_path: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while not nm.is_empty():
		if nm.begins_with("."):
			nm = d.get_next()
			continue
		var full := dir_path.path_join(nm)
		if d.current_is_dir():
			_walk_gd(full, out)
		elif nm.ends_with(".gd"):
			out.append(full)
		nm = d.get_next()
	d.list_dir_end()
