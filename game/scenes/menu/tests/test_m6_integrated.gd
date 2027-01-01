extends SceneTree
## Integrated Headless Test Suite for Step 4a:
##   - InputBinder (136 actions, 6 toggleable hold actions, rebinding, conflicts, 2-slot isolation)
##   - ClientPrefsStore (49 prefs: 43 per_player + 6 host, ranges, enums, persistence, PLYR mirror)
##   - M6SchemaConfig (276 knobs, 25 groups, 6 presets, dynamic knob, GameSession parity, live forecast)
##   - M6WatchMode & M6SpawnPicker (3 map modes, 3-preset distinct stories, why() + postcards, 2-slot spawn)
##   - MainMenu scene (UiSkin neutral + hearthfolk, Continue/Load .rlmsav, New Game wizard -> start_world,
##     Settings data-driven UI, live CREDITS.md, Quit)
##
## Run twice and compare DETERMINISM_DIGEST:
##   Godot --headless --path game --script res://scenes/menu/tests/test_m6_integrated.gd

var _passed := 0
var _failed := 0
var _digest_items: Dictionary = {}
var _tmp_dirs: Array[String] = []


func _check(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, "" if detail.is_empty() else (": " + detail)])


func _make_temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_m6_integ_" + tag)
	_remove_dir_recursive(base)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp_dirs.append(base)
	return base


static func _remove_dir_recursive(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item != "." and item != "..":
			var full := path.path_join(item)
			if d.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temps() -> void:
	for d: String in _tmp_dirs:
		_remove_dir_recursive(d)
	_tmp_dirs.clear()


func _initialize() -> void:
	print("=== STEP 4A M6 MENU / INPUT / PREFS INTEGRATED SUITE ===")
	_test_input_binder()
	_test_client_prefs_store()
	_test_schema_config()
	_test_watch_and_spawn()
	_test_main_menu_scene()
	_test_static_hygiene()
	_cleanup_temps()

	var digest := RealmRng.hash_variant(_digest_items)
	print("PASSED=%d FAILED=%d" % [_passed, _failed])
	print("DETERMINISM_DIGEST=%s" % digest)
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------------------
# T1: InputBinder (136 actions, 6 toggleable hold, rebinding, 2-slot isolation)
# ------------------------------------------------------------------------------

func _test_input_binder() -> void:
	var tmp := _make_temp_dir("input")
	var ib := InputBinder.new(true, "", tmp)
	_check(ib.action_count() == 136, "input_136_actions", "got %d" % ib.action_count())

	var toggles := ib.get_toggleable_hold_actions()
	_check(toggles.size() == 6, "input_6_toggleable_hold", "got %s" % str(toggles))
	for expected: String in ["attack", "block", "crouch", "spell_radial", "sprint", "yield"]:
		_check(expected in toggles, "input_toggleable_%s" % expected)

	var reg := ib.apply_slot_to_input_map(0)
	_check(bool(reg["ok"]) and int(reg["registered"]) == 136, "input_register_all_136", str(reg))
	for rec: Dictionary in ib.actions_ordered:
		var aid := String(rec["id"])
		_check(InputMap.has_action(StringName(aid)), "inputmap_has_%s" % aid)
		var evs := InputMap.action_get_events(StringName(aid))
		_check(not evs.is_empty(), "inputmap_events_%s" % aid)

	# Hold vs Toggle state machine + 2-slot isolation
	_check(not ib.is_toggle_mode(0, "sprint"), "sprint_default_hold_slot0")
	_check(ib.on_action_press(0, "sprint") == true, "sprint_hold_press")
	_check(ib.is_action_active(0, "sprint") == true, "sprint_hold_active")
	_check(ib.is_action_active(1, "sprint") == false, "sprint_slot1_isolated")
	_check(ib.on_action_release(0, "sprint") == false, "sprint_hold_release")

	var tm := ib.set_hold_toggle_mode(0, "sprint", true)
	_check(bool(tm["ok"]) and ib.is_toggle_mode(0, "sprint"), "sprint_toggle_mode_on")
	_check(not ib.is_toggle_mode(1, "sprint"), "sprint_toggle_mode_slot1_untouched")
	_check(ib.on_action_press(0, "sprint") == true, "sprint_toggle_press1_latches")
	_check(ib.on_action_release(0, "sprint") == true, "sprint_toggle_release1_stays_on")
	_check(ib.on_action_press(0, "sprint") == false, "sprint_toggle_press2_unlatches")

	# Rebinding, conflict rejection, swap, non-remappable rejection, persistence
	var bad_non_remap := ib.rebind_keys(0, "pause", ["KEY_P"])
	_check(not bool(bad_non_remap["ok"]) and String(bad_non_remap["code"]) == "not_remappable", "input_non_remappable_rejected")

	var conflict := ib.rebind_keys(0, "jump", ["KEY_W"], false)
	_check(not bool(conflict["ok"]) and String(conflict["code"]) == "conflict" and String(conflict["conflict_action"]) == "move_forward", "input_conflict_rejected")

	var swapped := ib.rebind_keys(0, "jump", ["KEY_W"], true)
	_check(bool(swapped["ok"]) and String(swapped["swapped_with"]) == "move_forward", "input_conflict_swap_ok")
	_check(ib.get_effective_binding(0, "jump")["keys"] == ["KEY_W"], "input_jump_swapped_slot0")
	_check(ib.get_effective_binding(0, "move_forward")["keys"] == ["KEY_SPACE"], "input_forward_swapped_slot0")
	_check(ib.get_effective_binding(1, "jump")["keys"] == ["KEY_SPACE"], "input_rebind_slot1_isolated")

	var sv := ib.save_slot(0)
	_check(bool(sv["ok"]), "input_save_slot0")
	var ib2 := InputBinder.new(true, "", tmp)
	var ld := ib2.load_slot(0)
	_check(bool(ld["ok"]) and bool(ld["loaded"]), "input_load_slot0")
	_check(ib2.get_effective_binding(0, "jump")["keys"] == ["KEY_W"], "input_persist_jump_w")

	# Sync from ClientPrefsStore
	var ps := ClientPrefsStore.new(true, "", tmp)
	ps.set_pref(0, "input.toggle_crouch", true)
	ps.set_pref(0, "input.toggle_block", true)
	ps.set_pref(0, "input.gamepad_deadzone", 0.25)
	var syn := ib2.sync_from_client_prefs(0, ps)
	_check(bool(syn["ok"]) and int(syn["synced_toggle_actions"]) == 6, "input_sync_6_toggles")
	_check(ib2.is_toggle_mode(0, "crouch") and ib2.is_toggle_mode(0, "block"), "input_sync_crouch_block_on")
	_check(not ib2.is_toggle_mode(1, "crouch"), "input_sync_slot1_isolated")

	_digest_items["input_binder"] = {
		"count": ib.action_count(),
		"toggles": toggles,
		"slot0_jump": ib2.get_effective_binding(0, "jump"),
		"slot1_jump": ib2.get_effective_binding(1, "jump"),
		"slot0_crouch_toggle": ib2.is_toggle_mode(0, "crouch"),
	}


# ------------------------------------------------------------------------------
# T2: ClientPrefsStore (49 prefs: audio.passing_voices, graphics.quality, records.play_log in its own group (ledger A88), the quest mark on the compass, camera.fp_weapon_distance, gameplay.directional_assist, gameplay.always_on_guard and gameplay.guard_linger_s joined the 40, clamping, host guard, legacy migration, PLYR)
# ------------------------------------------------------------------------------

func _test_client_prefs_store() -> void:
	var tmp := _make_temp_dir("prefs")
	var ps := ClientPrefsStore.new(true, "", tmp)
	var data_rows: Array = (DataRoot.load_json("config/client_prefs.json") as Dictionary)["prefs"]
	var of_a_player := data_rows.filter(func(r: Dictionary) -> bool: return String(r.get("scope", "per_player")) != "host").size()
	_check(data_rows.size() > 0 and ps.pref_count() == data_rows.size(), "prefs_all_of_the_data", "got %d of %d" % [ps.pref_count(), data_rows.size()])
	_check(of_a_player > 0 and ps.per_player_count() == of_a_player, "prefs_per_player", "got %d of %d" % [ps.per_player_count(), of_a_player])
	_check(ps.host_count() == 6, "prefs_6_host", "got %d" % ps.host_count())
	_check(ps.groups_ordered.size() == 9, "prefs_9_groups", "got %d" % ps.groups_ordered.size())

	# Range clamping + strict rejection + NaN/Inf + bad enum + host-only guard
	var c_res := ps.set_pref(0, "audio.master_volume", 5.0, true)
	_check(bool(c_res["ok"]) and bool(c_res["clamped"]) and absf(float(c_res["value"]) - 1.0) < 1e-4, "prefs_clamp_high")
	var s_rej := ps.set_pref(0, "audio.master_volume", 5.0, false)
	_check(not bool(s_rej["ok"]), "prefs_strict_reject_oob")
	_check(not bool(ps.set_pref(0, "audio.master_volume", NAN)["ok"]), "prefs_reject_nan")
	_check(not bool(ps.set_pref(0, "audio.master_volume", INF)["ok"]), "prefs_reject_inf")
	_check(not bool(ps.set_pref(0, "gameplay.combat_style", "laser_swords")["ok"]), "prefs_reject_bad_enum")
	_check(not bool(ps.set_pref(1, "save.autosave_interval_min", 10, true, false)["ok"]), "prefs_host_only_reject_remote")
	_check(bool(ps.set_pref(0, "save.autosave_interval_min", 10, true, true)["ok"]), "prefs_host_write_ok")

	# Motion reduction overrides effective_head_bob -> 0.0
	ps.set_pref(0, "camera.head_bob", 0.8)
	_check(absf(ps.effective_head_bob(0) - 0.8) < 1e-4, "prefs_head_bob_normal")
	ps.set_pref(0, "accessibility.motion_reduction", true)
	_check(ps.effective_head_bob(0) == 0.0, "prefs_motion_reduction_zeroes_bob")

	# 2-slot isolation
	ps.set_pref(0, "gameplay.combat_style", "directional")
	ps.set_pref(1, "gameplay.combat_style", "simple")
	ps.set_pref(0, "accessibility.text_size", 1.25)
	_check(String(ps.get_pref(0, "gameplay.combat_style")) == "directional", "prefs_slot0_directional")
	_check(String(ps.get_pref(1, "gameplay.combat_style")) == "simple", "prefs_slot1_simple")
	_check(absf(float(ps.get_pref(1, "accessibility.text_size")) - 1.0) < 1e-4, "prefs_slot1_text_size_isolated")

	# Persistence outside world saves (prefs_<slot>.cfg & host_prefs.cfg)
	_check(bool(ps.save_slot(0)["ok"]), "prefs_save_slot0")
	_check(bool(ps.save_slot(1)["ok"]), "prefs_save_slot1")
	_check(bool(ps.save_host()["ok"]), "prefs_save_host")

	var ps2 := ClientPrefsStore.new(true, "", tmp)
	_check(bool(ps2.load_slot(0)["loaded"]), "prefs_reload_slot0")
	_check(bool(ps2.load_host()["loaded"]), "prefs_reload_host")
	_check(String(ps2.get_pref(0, "gameplay.combat_style")) == "directional", "prefs_reloaded_combat_style")
	_check(int(ps2.get_pref(0, "save.autosave_interval_min")) == 10, "prefs_reloaded_host_autosave")

	# Legacy m2_prefs_<slot>.cfg migration
	var leg_cf := ConfigFile.new()
	leg_cf.set_value("prefs", "combat.style", "directional")
	leg_cf.set_value("prefs", "mouse_sensitivity", 2.2)
	leg_cf.set_value("prefs", "content.gore", "off")
	leg_cf.save(ps2.legacy_slot_prefs_path(2))
	var mig := ps2.load_slot(2)
	_check(bool(mig["loaded"]) and bool(mig["migrated_legacy"]), "prefs_legacy_migration")
	_check(String(ps2.get_pref(2, "gameplay.combat_style")) == "directional", "prefs_legacy_combat_style")
	_check(absf(float(ps2.get_pref(2, "input.mouse_sensitivity")) - 2.2) < 1e-4, "prefs_legacy_mouse_sens")
	_check(String(ps2.get_pref(2, "gameplay.gore")) == "off", "prefs_legacy_gore")

	# Corrupt file safe reset
	var bad_fa := FileAccess.open(ps2.slot_prefs_path(3), FileAccess.WRITE)
	bad_fa.store_string("[[[CORRUPT CFG")
	bad_fa.close()
	var cr := ps2.load_slot(3)
	_check(bool(cr["ok"]) and bool(cr["reset_to_defaults"]), "prefs_corrupt_resets_cleanly")

	# PLYR chunk mirroring round-trip via real SaveGame Format-3 envelope
	var knobs0 := ps2.player_scope_knobs(0)
	_check(String(knobs0["combat.style"]) == "directional", "plyr_knobs_combat_style")
	var plyr_chunk := SaveGame.make_sectioned_chunk("PLYR", [SaveGame.slot_section(0, {"client_prefs": knobs0})])
	var hdr := {
		"world_seed": 77,
		"tick": 1440,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "test-m6",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": 1,
	}
	var env_res := SaveGame.build_envelope(hdr, [
		SaveGame.make_chunk("KNOB", "{}".to_utf8_buffer()),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0])),
		plyr_chunk,
	])
	_check(bool(env_res["ok"]), "plyr_build_envelope", String(env_res.get("error", "")))
	var sav_path := tmp.path_join("plyr_mirror.rlmsav")
	_check(bool(SaveGame.atomic_write(sav_path, env_res["bytes"], false)["ok"]), "plyr_save_write")
	var val_f := SaveGame.validate_file(sav_path)
	_check(bool(val_f["ok"]), "plyr_save_validate")
	var ps3 := ClientPrefsStore.new(true, "", tmp)
	var plyr_sec: Dictionary = val_f["envelope"]["chunks_by_tag"]["PLYR"]["decoded_sections"]["0"]["client_prefs"]
	_check(bool(ps3.from_dict(0, plyr_sec)["ok"]), "plyr_restore_ok")
	_check(String(ps3.get_pref(0, "gameplay.combat_style")) == "directional", "plyr_restored_combat_style")

	_digest_items["client_prefs"] = {
		"slot0_digest": ps2.slot_digest(0),
		"slot1_digest": ps2.slot_digest(1),
		"slot2_legacy_digest": ps2.slot_digest(2),
		"plyr_knobs0": knobs0,
	}


# ------------------------------------------------------------------------------
# T3: M6SchemaConfig (276 knobs, 6 presets, dynamic knob, GameSession parity, Forecast)
# ------------------------------------------------------------------------------

func _schema_file_knob_count() -> int:
	var path := ProjectSettings.globalize_path("res://").path_join("../data/config/schema.json").simplify_path()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary and (parsed as Dictionary).get("knobs") is Array:
		return ((parsed as Dictionary)["knobs"] as Array).size()
	return -1


func _test_schema_config() -> void:
	var cfg := M6SchemaConfig.new()
	var lr := cfg.load_all()
	_check(bool(lr["ok"]), "schema_load_ok", String(lr.get("error", "")))
	# Lane M: the count follows data/config/schema.json (275 at the M6 pin, lanes add knobs) instead of a fixed number.
	var file_knobs := _schema_file_knob_count()
	_check(file_knobs >= 275 and int(lr["knob_count"]) == file_knobs, "schema_275_knobs", "got %d of %d" % [int(lr["knob_count"]), file_knobs])
	_check(int(lr["group_count"]) == 26, "schema_26_groups", "got %d" % int(lr["group_count"]))
	_check(int(lr["preset_count"]) == 6, "schema_6_presets", "got %d" % int(lr["preset_count"]))

	# Dynamic UI widget coverage: 276/276 + 277th dynamic knob
	var host := Control.new()
	root.add_child(host)
	var ui := cfg.build_ui(host, {"default_tier": "basic"})
	var reg: Dictionary = ui["widget_registry"]
	# c-config: every rule the menu offers (schema `reach` live / chronicle, not hidden) has a widget, and no other.
	var offered := cfg.offered_keys()
	_check(reg.size() == offered.size() and offered.all(func(k: String) -> bool: return reg.has(k)) and offered.size() >= 80,
		"schema_ui_offered_widgets", "got %d of %d offered" % [reg.size(), offered.size()])
	host.queue_free()

	var dyn_cfg := cfg.clone_model()
	var dyn_res := dyn_cfg.register_dynamic_knob({
		"key": "custom.test_knob",
		"type": "float",
		"group": "world",
		"tier": "basic",
		"default": 1.5,
		"range": [0.5, 4.0],
		"doc": "Dynamic integration verification knob.",
	})
	_check(bool(dyn_res["ok"]) and dyn_cfg.knobs_ordered.size() == file_knobs + 1, "schema_276th_dynamic_knob")

	# Macro slider + Experimental detection + GameSession.validate_config_overrides parity
	_check(bool(cfg.apply_preset("old_empire")["ok"]), "schema_apply_old_empire")
	var mres := cfg.set_knob("politics.realm_structure", 0.20)
	_check(bool(mres["ok"]) and not (mres["macro_written"] as Array).is_empty(), "schema_macro_writes_targets")
	_check(bool(cfg.set_knob("world.size", "custom")["ok"]), "schema_set_custom_size")
	_check(bool(cfg.set_knob("world.size_km", 16)["ok"]), "schema_set_experimental_km")
	_check(cfg.is_experimental("world.size_km") and cfg.is_experimental("world.size"), "schema_experimental_flagged")

	var sess_val := cfg.validate_overrides_with_session()
	_check(bool(sess_val["ok"]), "schema_gamesession_validate_parity", str(sess_val))
	var bad_sess := cfg.validate_overrides_with_session(null, {"nonexistent.fake_knob": 42})
	_check(not bool(bad_sess["ok"]), "schema_gamesession_rejects_unknown")

	# Live Chronicle Forecast: healthy vs adjusted vs rejected
	cfg.reset_overrides()
	var fc_ok := cfg.run_forecast(1, 0)
	_check(bool(fc_ok["ok"]) and String(fc_ok["status"]) == "healthy", "forecast_healthy", str(fc_ok.get("status")))

	var fc_err := cfg.run_forecast(1, 0, {"biomes.enabled": ["temperate_meadow"], "biomes.disabled": ["temperate_meadow"]})
	_check(not bool(fc_err["ok"]) and String(fc_err["status"]) == "rejected", "forecast_rejected_contradiction")

	# Export / Import atomic round-trip
	_check(bool(cfg.set_knob("economy.caravan_density", 1.6)["ok"]), "schema_set_caravan_density")
	var exported := cfg.export_custom_config("Integ Custom", 42)
	var cfg2 := M6SchemaConfig.new()
	cfg2.load_all()
	_check(bool(cfg2.import_custom_config(exported)["ok"]), "schema_import_roundtrip")
	_check(cfg2.active_seed == 42 and absf(float(cfg2.get_value("economy.caravan_density")) - 1.6) < 1e-4, "schema_import_values_match")
	_check(not bool(cfg2.import_custom_config("{bad json")["ok"]), "schema_import_rejects_malformed")
	_check(cfg2.active_seed == 42, "schema_import_atomic_no_mutation")

	_digest_items["schema_config"] = {
		"knobs": cfg.knobs_ordered.size(),
		"groups": cfg.groups_ordered.size(),
		"presets": cfg.preset_order,
		"healthy_hash": String(fc_ok["initial_hash"]),
		"exported_sha": RealmRng.hash_variant(exported),
	}


# ------------------------------------------------------------------------------
# T4: M6WatchMode & M6SpawnPicker (live Chronicle DLL, 3 map modes, 2-slot spawn)
# ------------------------------------------------------------------------------

func _test_watch_and_spawn() -> void:
	var wm := M6WatchMode.new()
	var st := wm.start_world("old_empire", 1)
	_check(bool(st["ok"]), "watch_start_world", String(st.get("error", "")))
	var step := wm.step_years(10)
	_check(bool(step["ok"]) and int(step["year"]) >= 10, "watch_step_10y")

	var m0 := wm.render_map_snapshot(M6WatchMode.MAP_MODE_POLITICAL)
	var m1 := wm.render_map_snapshot(M6WatchMode.MAP_MODE_TERRAIN)
	var m2 := wm.render_map_snapshot(M6WatchMode.MAP_MODE_PROVINCES)
	_check(bool(m0["ok"]) and bool(m1["ok"]) and bool(m2["ok"]), "watch_3_map_modes_ok")
	_check(String(m0["fingerprint"]) != String(m1["fingerprint"]) and String(m0["fingerprint"]) != String(m2["fingerprint"]), "watch_map_modes_distinct")

	var cards := wm.collect_event_cards(0.35, false, 6)
	_check(not cards.is_empty(), "watch_event_cards_populated")
	if not cards.is_empty():
		var c0: Dictionary = cards[0]
		_check(c0["postcard_image"] is Image and not (c0["postcard_image"] as Image).is_empty(), "watch_postcard_image_valid")

	# 3-preset story differentiation (same seed=1, 20 years)
	var cmp := M6WatchMode.compare_presets(["old_empire", "dark_age", "free_cities"], 1, 20)
	_check(bool(cmp["ok"]) and bool(cmp["all_distinct"]), "watch_3_presets_distinct", str(cmp.get("error", "")))

	# 2-slot multiplayer Spawn Picker isolation
	var sp := M6SpawnPicker.new()
	var roster := sp.inspect_settlements(wm.ch)
	_check(roster.size() >= 2, "spawn_roster_ge_2", "got %d" % roster.size())
	var s0_id := int(roster[0]["id"])
	var s1_id := int(roster[1]["id"])
	var g0 := sp.generate_backgrounds(wm.ch, s0_id, 0)
	var g1 := sp.generate_backgrounds(wm.ch, s1_id, 1)
	_check(bool(g0["ok"]) and (g0["backgrounds"] as Array).size() >= 4, "spawn_slot0_4_bgs")
	_check(bool(g1["ok"]) and (g1["backgrounds"] as Array).size() >= 4, "spawn_slot1_4_bgs")
	var d1_before := sp.slot_digest(1)
	var j0 := sp.join_world(wm.ch, 0, s0_id, "", true)
	_check(bool(j0["ok"]) and bool(j0["active"]), "spawn_slot0_join_ok", String(j0.get("error", "")))
	_check(sp.slot_digest(1) == d1_before, "spawn_slot0_join_does_not_touch_slot1")
	var j1 := sp.join_world(wm.ch, 1, s1_id, "", true)
	_check(bool(j1["ok"]) and bool(j1["active"]), "spawn_slot1_join_ok", String(j1.get("error", "")))
	_check(not bool(sp.join_world(wm.ch, 0, s0_id)["ok"]), "spawn_duplicate_slot0_rejected")
	_check(not bool(sp.join_world(wm.ch, 2, 99999999)["ok"]), "spawn_bad_settlement_rejected")

	var cmp_hashes: Array[String] = []
	for w in cmp.get("worlds", []):
		cmp_hashes.append(String((w as Dictionary)["state_hash"]))
	_digest_items["watch_spawn"] = {
		"watch_hash_10y": String(step["state_hash"]),
		"map_fps": [String(m0["fingerprint"]), String(m1["fingerprint"]), String(m2["fingerprint"])],
		"preset_hashes_20y": cmp_hashes,
		"slot0_digest": sp.slot_digest(0),
		"slot1_digest": sp.slot_digest(1),
	}


# ------------------------------------------------------------------------------
# T5: MainMenu Scene (UiSkin, Save discovery, New Game -> start_world, Settings, Credits)
# ------------------------------------------------------------------------------

func _test_main_menu_scene() -> void:
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("menu_prefs")

	# Write 2 valid Format-3 saves + 1 corrupt save in tmp_saves
	var wdir := tmp_saves.path_join("world-demo")
	DirAccess.make_dir_recursive_absolute(wdir)
	var pslt_bytes := SaveGame.pslt_payload([0])
	var knob_bytes := "{}".to_utf8_buffer()

	var sav_old := wdir.path_join("auto.0.rlmsav")
	var env_old := SaveGame.build_envelope({
		"world_seed": 11, "tick": 518400 * 3, "theme_id": "fantasy", "registry_hash": 0,
		"game_build": "test", "schema_version": 2, "knob_table": "", "journal_cursor": 0,
		"player_slot_count": 1, "save_serial": 1, "save_kind": SaveGame.SAVE_KIND_AUTO,
		"label": "Autumn at Valenford", "world_id": "world-demo",
	}, [
		SaveGame.make_chunk("KNOB", knob_bytes),
		SaveGame.make_chunk("PSLT", pslt_bytes),
	])
	SaveGame.atomic_write(sav_old, env_old["bytes"], false)

	var sav_new := wdir.path_join("manual.rlmsav")
	var env_new := SaveGame.build_envelope({
		"world_seed": 22, "tick": 518400 * 8, "theme_id": "fantasy", "registry_hash": 0,
		"game_build": "test", "schema_version": 2, "knob_table": "", "journal_cursor": 0,
		"player_slot_count": 1, "save_serial": 2, "save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "Siege of Highgate", "world_id": "world-demo",
	}, [
		SaveGame.make_chunk("KNOB", knob_bytes),
		SaveGame.make_chunk("PSLT", pslt_bytes),
	])
	SaveGame.atomic_write(sav_new, env_new["bytes"], false)

	var sav_bad := wdir.path_join("corrupt.rlmsav")
	var fa := FileAccess.open(sav_bad, FileAccess.WRITE)
	fa.store_string("NOT_A_VALID_RLMSAV")
	fa.close()

	# Instantiate MainMenu scene
	var packed: PackedScene = ResourceLoader.load("res://scenes/menu/main_menu.tscn")
	_check(packed != null, "main_menu_tscn_loads")
	var menu: MainMenu = packed.instantiate()
	menu.player_slot = 0
	menu.saves_root = tmp_saves
	menu.prefs_dir = tmp_prefs
	menu.auto_quit_on_exit = false
	root.add_child(menu)
	menu.ensure_initialized()

	# Verify UI_STYLE.md hard rules: neutral & hearthfolk UiSkin themes, margin >= 26, upright text, WCAG >= 4.5:1
	var nav_panel: PanelContainer = menu.find_child("NavPanel", true, false)
	var promo_card: PanelContainer = menu.find_child("WorldPreviewCard", true, false)
	var load_panel: PanelContainer = menu.find_child("LoadGameView", true, false)
	_check(nav_panel != null and promo_card == null, "menu_title_panels_clean")
	if nav_panel != null:
		var sb := nav_panel.get_theme_stylebox(&"panel", &"PanelContainer")
		_check(sb != null and sb.content_margin_left >= 26.0 and sb.content_margin_top >= 26.0, "menu_neutral_margin_ge_26", "left=%s top=%s" % [str(sb.content_margin_left), str(sb.content_margin_top)])
		var fg := nav_panel.get_theme_color(&"font_color", &"Label")
		_check(UiSkin.passes_wcag_aa(fg, Color.html("#120e0b")), "menu_neutral_wcag_aa")
	var vellum_th: Theme = menu._vellum_theme
	_check(vellum_th != null, "menu_vellum_theme_built")
	if vellum_th != null:
		var sb_v := vellum_th.get_stylebox(&"panel", &"PanelContainer")
		_check(sb_v != null and sb_v.content_margin_left >= 26.0, "menu_vellum_margin_ge_26")
		var fg_v := vellum_th.get_color(&"font_color", &"Label")
		_check(UiSkin.passes_wcag_aa(fg_v, Color.html("#efe4cc")), "menu_vellum_wcag_aa")

	var tilted_nodes := _count_rotated_controls(menu)
	_check(tilted_nodes == 0, "menu_upright_text_only", "found %d rotated controls" % tilted_nodes)

	# Verify save discovery + Continue + Load Game signal
	_check(menu.discovered_saves.size() == 3, "menu_discovers_3_saves", "got %d" % menu.discovered_saves.size())
	_check(not menu.latest_valid_save.is_empty(), "menu_has_latest_valid_save")
	_check(String(menu.latest_valid_save["label"]) == "Siege of Highgate", "menu_continue_picks_newest_serial", String(menu.latest_valid_save.get("label", "")))

	var loaded_events := []
	menu.load_world.connect(func(p: String, h: Dictionary) -> void: loaded_events.append({"path": p, "label": String(h.get("label", ""))}))
	var cont_res := menu.trigger_continue()
	_check(bool(cont_res["ok"]) and loaded_events.size() == 1, "menu_continue_emits_load_world")
	_check(not bool(menu.trigger_load_save(sav_bad)["ok"]), "menu_corrupt_save_refused")

	# Verify Settings panel (every pref of the data generated, live update & persistence outside world saves)
	menu.show_screen(MainMenu.SCREEN_SETTINGS)
	# (the data says which: a count written here was red at every new setting)
	var pref_rows: Array = (DataRoot.load_json("config/client_prefs.json") as Dictionary)["prefs"]
	var no_row: Array = (load(MainMenu.SETTINGS_WINDOW_PATH) as GDScript).get_script_constant_map()["NO_ROW"]      # (told by the window itself: rows of their own, or none)
	var without_row := pref_rows.filter(func(r: Dictionary) -> bool:
		return not (String(r["key"]) in no_row) and String((menu.settings_widget_registry.get(String(r["key"]), {}) as Dictionary).get("tab", "")) == "")
	_check(not pref_rows.is_empty() and without_row.is_empty() and menu.settings_widget_registry.size() == pref_rows.size(), "menu_settings_all_widgets",
		"%d of %d, without a row: %s" % [menu.settings_widget_registry.size(), pref_rows.size(), str(without_row.map(func(r: Dictionary) -> String: return String(r["key"])))])
	menu.select_settings_tab("accessibility")
	menu.prefs_store.set_pref(0, "accessibility.text_size", 1.15)
	var sv_res := menu.apply_and_save_settings()
	_check(bool(sv_res["ok"]), "menu_settings_apply_save_ok")

	# Verify Credits panel reads live CREDITS.md
	menu.show_screen(MainMenu.SCREEN_CREDITS)
	_check(menu.credits_text_loaded.find("Original REALM Creator") != -1, "menu_credits_has_original_creator")
	_check(menu.credits_text_loaded.find("Cinzel") != -1 and menu.credits_text_loaded.find("EB Garamond") != -1, "menu_credits_has_ofl_fonts")

	# Verify full M6 New Game Wizard -> start_world signal emission
	var started_payloads := []
	menu.start_world.connect(func(cfg_d: Dictionary) -> void: started_payloads.append(cfg_d))
	menu.start_new_game_flow(0)
	menu.set_wizard_step(1)
	menu.select_preset("free_cities")
	menu.set_world_seed(7)
	menu.set_wizard_step(2)
	_check(menu.schema_ui_handle.has("widget_registry") and (menu.schema_ui_handle["widget_registry"] as Dictionary).size() == menu.schema_config.offered_keys().size(), "menu_wizard_offered_knobs")
	menu.set_wizard_step(3)
	_check(M6WatchMode._is_live_chronicle(menu.watch_mode.ch), "menu_wizard_watch_live")
	menu.set_wizard_step(4)
	var launch := menu.launch_new_world()
	_check(bool(launch["ok"]) and started_payloads.size() == 1, "menu_wizard_emits_start_world", String(launch.get("error", "")))
	if not started_payloads.is_empty():
		var sc: Dictionary = started_payloads[0]
		_check(String(sc["preset"]) == "free_cities" and int(sc["seed"]) == 7, "menu_start_world_config_match")
		_check(int(sc["slot"]) == 0 and int(sc["settlement_id"]) > 0, "menu_start_world_spawn_valid")

	# Verify Quit signal
	var quits := [0]
	menu.quit_requested.connect(func() -> void: quits[0] += 1)
	menu.trigger_quit()
	_check(quits[0] == 1, "menu_quit_emits_signal")

	_digest_items["main_menu"] = {
		"saves_discovered": menu.discovered_saves.size(),
		"latest_label": String(menu.latest_valid_save.get("label", "")),
		"settings_widgets": menu.settings_widget_registry.size(),
		"launched_preset": String(launch.get("preset", "")),
		"launched_hash": String(launch.get("state_hash", "")),
		"launched_settlement": String(launch.get("settlement_name", "")),
	}
	menu.queue_free()


static func _count_rotated_controls(node: Node) -> int:
	var n := 0
	if node is Control and absf((node as Control).rotation) > 1e-5:
		n += 1
	for c in node.get_children():
		n += _count_rotated_controls(c)
	return n


# ------------------------------------------------------------------------------
# T6: Static Hygiene Audit across all owned Step 4a Menu/Core files
# ------------------------------------------------------------------------------

func _test_static_hygiene() -> void:
	var files: Array[String] = [
		"res://core/input_binder.gd",
		"res://core/client_prefs_store.gd",
		"res://scenes/menu/menu_format.gd",
		"res://scenes/menu/schema_config.gd",
		"res://scenes/menu/spawn_picker.gd",
		"res://scenes/menu/watch_mode.gd",
		"res://scenes/menu/main_menu.gd",
	]
	var re_rng := RegEx.new()
	re_rng.compile(r"\b(randf|randi|randf_range|randi_range|randomize)\s*\(")
	var re_ser := RegEx.new()
	re_ser.compile(r"\b(var_to_bytes|bytes_to_var|store_var|get_var)\s*\(")

	for f: String in files:
		var abs_p := ProjectSettings.globalize_path(f)
		_check(FileAccess.file_exists(abs_p), "hygiene_exists_" + f.get_file())
		var txt := FileAccess.get_file_as_string(abs_p)
		for line: String in txt.split("\n"):
			var tr := line.strip_edges()
			if tr.begins_with("#"):
				continue
			_check(re_rng.search(tr) == null, "hygiene_no_raw_rng_" + f.get_file(), tr)
			_check(re_ser.search(tr) == null, "hygiene_no_var_to_bytes_" + f.get_file(), tr)
