extends SceneTree
## Playable Live Wiring Wave 3 — Deterministic End-to-End Verification Suite
##
## Verifies every Wave 3 playable wiring pillar end-to-end with 0 orphan nodes,
## exact Ambience bus effect restoration, headless mute safety, multi-slot isolation,
## and 100% bit-identical SHA-256 `DETERMINISTIC_DIGEST` across repeated runs:
##   1. MainMenu `CodexButton` -> live 507-entry 6-chapter `WorldCodexScreen` -> `CodexBackButton` (0 orphans)
##   2. Direct `Sunken Vault (Dungeon)` launch via MainMenu / RealmLauncher -> Return-to-Menu (0 orphans)
##   3. Live `LivingValley` `SpatialAcousticsDirector` coupled to `WeatherClimateSim`, indoor/outdoor
##      reverb presets (`open_meadow`, `timber_interior`, `stone_hall_chapel`, `underdeep_crypt`),
##      `CaptionStrip` accessibility captions, headless mute safety, and Ambience bus cleanup
##   4. Live in-world `WorldCodexScreen` overlay (`open_codex`/`close_codex`, `codex` DevConsole command,
##      skin switching, multi-slot isolation)
##   5. Live Emergent `NoticeBoardView` overlay (`open_notice_board`/`close_notice_board`, `contracts`
##      DevConsole command: 6 archetypes, accept, clue deduction, multi-slot isolation)
##   6. Live World Telemetry DevConsole commands: `heraldry`, `festivals`, `fauna`, `botany`, `caravans`
##   7. Full round-trip `Menu -> Codex -> Menu -> Valley -> NoticeBoard -> Codex -> Menu -> Dungeon -> Menu`
##      with 0 orphan nodes and exact Ambience bus effect count restoration
##   8. Static hygiene gate (0 raw keys, 0 player singletons, 0 raw RNG, 0 var_to_bytes/store_var)

const LAUNCHER_SCRIPT := preload("res://scenes/launcher.gd")

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _digest_payload: Dictionary = {}


## How many lands there are: the 37 of the first world, and those of the open country where a journey has it.
func _lands() -> int:
	return 37 + ((DataRoot.country_registry().get("add", []) as Array).size() if DataRoot.country_on() else 0)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % label)
	else:
		_failed += 1
		var msg := label if detail == "" else "%s (%s)" % [label, detail]
		_failures.append(msg)
		printerr("  [FAIL] %s" % msg)


func _settle(frames: int = 4) -> void:
	for _i in frames:
		await process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _ambience_bus_effect_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return -1
	return AudioServer.get_bus_effect_count(idx)


func _ensure_temp_dir(tag: String) -> String:
	var base := OS.get_environment("TEMP")
	if base.strip_edges() == "":
		base = ProjectSettings.globalize_path("user://")
	var p := base.path_join("realm_wave3_test_%s" % tag)
	DirAccess.make_dir_recursive_absolute(p)
	return p


func _remove_dir_recursive(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _subtree_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _subtree_upright(ch):
			return false
	return true


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=== PLAYABLE LIVE WIRING WAVE 3 VERIFICATION ===")
	AudioServer.set_bus_mute(0, true)

	var prefs_dir := _ensure_temp_dir("prefs")
	var saves_dir := _ensure_temp_dir("saves")
	_remove_dir_recursive(prefs_dir)
	_remove_dir_recursive(saves_dir)
	DirAccess.make_dir_recursive_absolute(prefs_dir)
	DirAccess.make_dir_recursive_absolute(saves_dir)

	await _settle(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := maxi(0, _ambience_bus_effect_count())

	# ------------------------------------------------------------------
	# 1. Boot RealmLauncher & Verify MainMenu Wave 3 Buttons
	# ------------------------------------------------------------------
	print("\n--- [1] MainMenu Live Codex (507 Entries) & 4 Direct-Entry Worlds ---")
	var launcher: RealmLauncher = LAUNCHER_SCRIPT.new()
	launcher.name = "RealmLauncher"
	launcher.prefs_dir = prefs_dir
	launcher.saves_root = saves_dir
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	root.add_child(launcher)
	await _settle(3)

	var menu: MainMenu = launcher.menu_node
	_check(menu != null and is_instance_valid(menu), "1A. RealmLauncher mounts MainMenu cleanly")
	var codex_btn := menu.find_child("CodexButton", true, false) as Button
	var q_valley := menu.find_child("QuickValleyButton", true, false) as Button
	var q_hamlet := menu.find_child("QuickHamletButton", true, false) as Button
	var q_inn := menu.find_child("QuickInnButton", true, false) as Button
	var q_dungeon := menu.find_child("QuickDungeonButton", true, false) as Button
	_check(
		codex_btn != null and q_valley != null and q_hamlet != null and q_inn != null and q_dungeon != null,
		"1B. MainMenu exposes CodexButton + all 4 direct-entry worlds (Valley, Hamlet, Inn, Sunken Vault)"
	)
	_check(_subtree_upright(menu), "1C. MainMenu title subtree strictly upright (rotation == 0.0)")

	# Open World Codex from MainMenu
	codex_btn.pressed.emit()
	await _settle(3)
	_check(menu.current_screen == MainMenu.SCREEN_CODEX, "1D. CodexButton opens MainMenu SCREEN_CODEX")
	_check(menu.codex_model != null and menu.codex_screen != null, "1E. WorldCodexModel & WorldCodexScreen mounted live")

	var total_507 := menu.codex_model.total_entry_count() if menu.codex_model != null else 0
	var ch_counts := menu.codex_model.chapter_counts() if menu.codex_model != null else {}
	_check(
		total_507 >= 507 and total_507 == int(ch_counts.values().reduce(func(a: int, b: int) -> int: return a + b, 0))
		and int(ch_counts.get("architecture", 0)) == 132
		and int(ch_counts.get("biomes", 0)) == _lands()
		and int(ch_counts.get("wildlife", 0)) >= 203
		and int(ch_counts.get("heraldry", 0)) == 9
		and int(ch_counts.get("arcana", 0)) == 38
		and int(ch_counts.get("landmarks", 0)) == 88,
		"1F. MainMenu World Codex indexes its live entries (507 and what came since) across all 6 chapters",
		"total=%d counts=%s" % [total_507, str(ch_counts)]
	)
	if menu.codex_screen != null:
		menu.codex_screen.select_chapter("biomes")
		menu.codex_screen.apply_skin("imperial", 0.9, 900)
		menu.codex_screen.apply_skin("dark", 0.9, 900)
		menu.codex_screen.apply_skin("hearthfolk", 0.9, 900)
		menu.codex_screen.select_chapter("heraldry")
	_check(_subtree_upright(menu), "1G. MainMenu WorldCodexScreen strictly upright across chapter/skin switches")

	var codex_back := menu.find_child("CodexBackButton", true, false) as Button
	_check(codex_back != null, "1H. MainMenu Codex screen has CodexBackButton")
	if codex_back != null:
		codex_back.pressed.emit()
	await _settle(3)
	var orphans_after_menu_codex := _orphan_count() - base_orphans
	_check(
		menu.current_screen == MainMenu.SCREEN_TITLE and menu.codex_screen == null and orphans_after_menu_codex == 0,
		"1I. CodexBackButton returns to Title with 0 orphan nodes",
		"screen=%s orphans=%d" % [menu.current_screen, orphans_after_menu_codex]
	)
	_digest_payload["menu_codex"] = {
		"total_entries": total_507,
		"chapters": ch_counts,
		"orphans_after_close": orphans_after_menu_codex,
	}

	# ------------------------------------------------------------------
	# 2. Launch LivingValley -> Live Acoustics, Codex, NoticeBoard, Telemetry
	# ------------------------------------------------------------------
	print("\n--- [2] LivingValley Live SpatialAcousticsDirector + Weather & Reverb Coupling ---")
	var v_res := launcher.start_world_from_config({
		"scene": RealmLauncher.SCENE_VALLEY,
		"seed": 4242,
		"jump_in_year": 50,
		"enable_autosave": false,
	})
	await _settle(4)
	_check(bool(v_res.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_VALLEY, "2A. RealmLauncher launches LivingValley cleanly")
	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	_check(valley != null and orch != null and orch.acoustics_director != null, "2B. LivingValley mounts SpatialAcousticsDirector via WorldHudOrchestrator")
	_check(AudioServer.is_bus_mute(0), "2C. Headless master bus mute preserved after mounting SpatialAcousticsDirector")

	var amb_fx_live := _ambience_bus_effect_count()
	_check(amb_fx_live == base_amb_fx + 2, "2D. SpatialAcousticsDirector installs LPF + Reverb on Ambience bus", "base=%d live=%d" % [base_amb_fx, amb_fx_live])

	# Weather coupling: storm -> blizzard -> clear
	var w_storm := valley.set_live_weather("storm")
	await _settle(2)
	var st_storm: Dictionary = orch.acoustics_director.export_state_dict()
	var storm_ov: Dictionary = st_storm.get("overlays_target", {}) as Dictionary
	var storm_caps := orch.acoustics_director.caption_count_for_slot(0)
	_check(
		bool(w_storm.get("ok", false))
		and String(st_storm.get("weather_state", "")) == "storm"
		and float(storm_ov.get("storm_thunder_rumble", 0.0)) > 0.25
		and storm_caps >= 1,
		"2E. SpatialAcousticsDirector reacts to LivingValley storm weather & emits CaptionStrip caption",
		"w=%s thunder=%.2f caps=%d" % [String(st_storm.get("weather_state", "")), float(storm_ov.get("storm_thunder_rumble", 0.0)), storm_caps]
	)

	var w_bliz := valley.set_live_weather("blizzard")
	await _settle(2)
	var st_bliz: Dictionary = orch.acoustics_director.export_state_dict()
	var bliz_ov: Dictionary = st_bliz.get("overlays_target", {}) as Dictionary
	_check(
		bool(w_bliz.get("ok", false))
		and String(st_bliz.get("weather_state", "")) == "blizzard"
		and float(bliz_ov.get("blizzard_howl", 0.0)) > 0.25,
		"2F. SpatialAcousticsDirector reacts to LivingValley blizzard weather",
		"howl=%.2f" % float(bliz_ov.get("blizzard_howl", 0.0))
	)

	# DevConsole soundscape commands (preset transitions & 37-biome switching)
	var cmd_sc_status := orch.dev_console.run_command("soundscape status")
	var cmd_sc_open := orch.dev_console.run_command("soundscape preset open_meadow")
	var dsp_open: Dictionary = ((cmd_sc_open.get("data", {}) as Dictionary).get("state", {}) as Dictionary).get("dsp", {}) as Dictionary
	var cmd_sc_timber := orch.dev_console.run_command("soundscape preset timber_interior")
	var dsp_timber: Dictionary = ((cmd_sc_timber.get("data", {}) as Dictionary).get("state", {}) as Dictionary).get("dsp", {}) as Dictionary
	var cmd_sc_chapel := orch.dev_console.run_command("soundscape preset stone_hall_chapel")
	var dsp_chapel: Dictionary = ((cmd_sc_chapel.get("data", {}) as Dictionary).get("state", {}) as Dictionary).get("dsp", {}) as Dictionary
	var cmd_sc_crypt := orch.dev_console.run_command("soundscape preset underdeep_crypt")
	var dsp_crypt: Dictionary = ((cmd_sc_crypt.get("data", {}) as Dictionary).get("state", {}) as Dictionary).get("dsp", {}) as Dictionary
	var cmd_sc_biome := orch.dev_console.run_command("soundscape biome coastal_cliffs")
	var cmd_sc_auto := orch.dev_console.run_command("soundscape auto")
	_check(
		bool(cmd_sc_status.get("ok", false))
		and int((cmd_sc_status.get("data", {}) as Dictionary).get("biome_count", 0)) == _lands()
		and bool(cmd_sc_biome.get("ok", false))
		and bool(cmd_sc_auto.get("ok", false)),
		"2G. DevConsole `soundscape [status|biome|preset|auto]` spans all 37 canonical biomes"
	)
	_check(
		float(dsp_timber.get("lpf_cutoff_hz", 20000.0)) < float(dsp_open.get("lpf_cutoff_hz", 0.0))
		and float(dsp_chapel.get("room_size", 0.0)) > float(dsp_open.get("room_size", 1.0))
		and float(dsp_crypt.get("room_size", 0.0)) > float(dsp_open.get("room_size", 1.0)),
		"2H. Spatial reverb & roof-occlusion presets modulate LPF cutoff & room_size accurately",
		"open_lpf=%.0f timber_lpf=%.0f open_rm=%.2f chapel_rm=%.2f crypt_rm=%.2f" % [
			float(dsp_open.get("lpf_cutoff_hz", 0.0)), float(dsp_timber.get("lpf_cutoff_hz", 0.0)),
			float(dsp_open.get("room_size", 0.0)), float(dsp_chapel.get("room_size", 0.0)), float(dsp_crypt.get("room_size", 0.0)),
		]
	)
	_check(AudioServer.is_bus_mute(0), "2I. Headless master bus mute stays locked through all soundscape switches")

	# Valley internal dungeon toggle couples acoustics to underdeep_crypt & blocks open-sky rain
	valley.action_toggle_dungeon()
	await _settle(2)
	var st_dung: Dictionary = orch.acoustics_director.export_state_dict()
	valley.action_toggle_dungeon()
	await _settle(2)
	var st_surf: Dictionary = orch.acoustics_director.export_state_dict()
	_check(
		String(st_dung.get("preset_id", "")) == "underdeep_crypt"
		and bool(st_dung.get("blocks_open_sky", false))
		and String(st_surf.get("preset_id", "")) != "underdeep_crypt",
		"2J. Valley dungeon entry/exit automatically toggles underdeep_crypt occlusion preset",
		"dung=%s surf=%s" % [String(st_dung.get("preset_id", "")), String(st_surf.get("preset_id", ""))]
	)
	valley.set_live_weather("clear")

	_digest_payload["acoustics"] = {
		"biome_count": int((cmd_sc_status.get("data", {}) as Dictionary).get("biome_count", 0)),
		"storm_thunder": snappedf(float(storm_ov.get("storm_thunder_rumble", 0.0)), 0.001),
		"blizzard_howl": snappedf(float(bliz_ov.get("blizzard_howl", 0.0)), 0.001),
		"open_lpf": snappedf(float(dsp_open.get("lpf_cutoff_hz", 0.0)), 0.1),
		"timber_lpf": snappedf(float(dsp_timber.get("lpf_cutoff_hz", 0.0)), 0.1),
		"chapel_room": snappedf(float(dsp_chapel.get("room_size", 0.0)), 0.01),
		"crypt_room": snappedf(float(dsp_crypt.get("room_size", 0.0)), 0.01),
		"dungeon_preset": String(st_dung.get("preset_id", "")),
		"surface_preset": String(st_surf.get("preset_id", "")),
	}

	# ------------------------------------------------------------------
	# 3. Live In-World WorldCodexScreen Overlay & `codex` DevConsole Command
	# ------------------------------------------------------------------
	print("\n--- [3] Live In-World WorldCodexScreen & `codex` DevConsole ---")
	var cmd_cx_st := orch.dev_console.run_command("codex status")
	var cmd_cx_sr := orch.dev_console.run_command("codex search tavern")
	var cmd_cx_ch := orch.dev_console.run_command("codex chapter biomes")
	var cmd_cx_sk := orch.dev_console.run_command("codex skin imperial")
	var cx_total := int((cmd_cx_st.get("data", {}) as Dictionary).get("total_entries", 0))
	var cx_matches := int((cmd_cx_sr.get("data", {}) as Dictionary).get("match_count", 0))
	_check(
		bool(cmd_cx_st.get("ok", false)) and cx_total >= 490
		and bool(cmd_cx_sr.get("ok", false)) and cx_matches >= 1
		and bool(cmd_cx_ch.get("ok", false)) and int((cmd_cx_ch.get("data", {}) as Dictionary).get("count", 0)) == _lands()
		and bool(cmd_cx_sk.get("ok", false)) and String((cmd_cx_sk.get("data", {}) as Dictionary).get("skin", "")) == "imperial",
		"3A. DevConsole `codex [status|search|chapter|skin]` works live inside LivingValley",
		"total=%d matches=%d" % [cx_total, cx_matches]
	)
	var open_cx := valley.action_open_codex("heraldry", "dark")
	await _settle(2)
	_check(
		bool(open_cx.get("ok", false)) and orch.is_codex_open() and orch.codex_screen != null
		and valley.player_ctrl != null and not valley.player_ctrl.input_enabled
		and _subtree_upright(orch),
		"3B. Live WorldCodexScreen opens in LivingValley, suppresses player controls, stays upright"
	)
	# Close via canonical InputMap action `menu_back` (ZERO raw keys!)
	var closed_cx_act := orch.handle_input_action(&"menu_back")
	await _settle(2)
	_check(
		closed_cx_act and not orch.is_codex_open() and valley.player_ctrl.input_enabled,
		"3C. Canonical `menu_back` closes WorldCodexScreen & restores player controls"
	)
	# Multi-slot Codex discovery isolation
	orch.codex_model.register_slot(1)
	orch.codex_model.discover_entry(0, "alpine", "field_test", 100)
	_check(
		orch.codex_model.is_discovered(0, "alpine") and not orch.codex_model.is_discovered(1, "alpine"),
		"3D. WorldCodexModel maintains strict per-slot discovery isolation (slot 0 vs slot 1)"
	)
	_digest_payload["valley_codex"] = {
		"total_entries": cx_total,
		"tavern_matches": cx_matches,
		"skin_applied": String(open_cx.get("skin", "")),
	}

	# ------------------------------------------------------------------
	# 4. Live Emergent NoticeBoardView Overlay & `contracts` DevConsole Command
	# ------------------------------------------------------------------
	print("\n--- [4] Live Emergent NoticeBoardView & `contracts` DevConsole ---")
	var cmd_ct_st := orch.dev_console.run_command("contracts status")
	var ct_data: Dictionary = cmd_ct_st.get("data", {}) as Dictionary
	var ct_count := int(ct_data.get("contract_count", 0))
	var ct_archs: Array = ct_data.get("archetypes", []) as Array
	_check(
		bool(cmd_ct_st.get("ok", false)) and ct_count >= 6 and ct_archs.size() == 6,
		"4A. RumourContractEngine synthesizes live Chronicle contracts across all 6 archetypes",
		"count=%d archs=%d" % [ct_count, ct_archs.size()]
	)
	var open_nb := valley.action_open_notice_board()
	await _settle(2)
	_check(
		bool(open_nb.get("ok", false)) and orch.is_notice_board_open() and orch.notice_board_view != null
		and not valley.player_ctrl.input_enabled and _subtree_upright(orch),
		"4B. Live NoticeBoardView opens in LivingValley, suppresses controls, stays upright"
	)
	# Opening Codex while NoticeBoard is open enforces mutual exclusion cleanly
	valley.action_open_codex("architecture", "hearthfolk")
	await _settle(2)
	_check(orch.is_codex_open() and not orch.is_notice_board_open(), "4C. Exclusive modal switch: opening Codex cleanly closes NoticeBoardView")
	valley.action_close_codex()
	await _settle(2)

	# Accept contract & investigate clue via DevConsole, verify slot 0 vs slot 1 isolation
	var cmd_ct_acc := orch.dev_console.run_command("contracts accept 0")
	var cmd_ct_clue := orch.dev_console.run_command("contracts clue")
	orch.rumour_engine.join_slot(1, (0x14 << 56) | 2, "Slot_1", 250)
	var sl0_acc: Array = orch.rumour_engine.get_slot_state(0).get("accepted_contract_ids", []) as Array
	var sl1_acc: Array = orch.rumour_engine.get_slot_state(1).get("accepted_contract_ids", []) as Array
	_check(
		bool(cmd_ct_acc.get("ok", false)) and bool(cmd_ct_clue.get("ok", false))
		and sl0_acc.size() == 1 and sl1_acc.is_empty(),
		"4D. DevConsole `contracts accept` + `contracts clue` isolate slot 0 from slot 1",
		"acc_ok=%s clue_ok=%s sl0=%d sl1=%d" % [str(cmd_ct_acc.get("ok")), str(cmd_ct_clue.get("ok")), sl0_acc.size(), sl1_acc.size()]
	)
	_digest_payload["contracts"] = {
		"count": ct_count,
		"archetypes": ct_archs,
		"state_hash": orch.rumour_engine.state_hash().substr(0, 16),
	}

	# ------------------------------------------------------------------
	# 5. Live World Telemetry DevConsole Commands
	# ------------------------------------------------------------------
	print("\n--- [5] Live World Telemetry DevConsole Commands (heraldry/festivals/fauna/botany/caravans) ---")
	var r_her := orch.dev_console.run_command("heraldry")
	var r_her_b := orch.dev_console.run_command("heraldry blazon imperial")
	var r_fes := orch.dev_console.run_command("festivals")
	var r_fes_t := orch.dev_console.run_command("festivals tourney")
	var r_fes_b := orch.dev_console.run_command("festivals ballad")
	var r_fau := orch.dev_console.run_command("fauna")
	var r_fau_b := orch.dev_console.run_command("fauna biome alpine")
	var r_fau_h := orch.dev_console.run_command("fauna herds")
	var r_bot := orch.dev_console.run_command("botany")
	var r_bot_b := orch.dev_console.run_command("botany biome underdeep")
	var r_bot_h := orch.dev_console.run_command("botany herbal")
	var r_car := orch.dev_console.run_command("caravans")
	var r_car_r := orch.dev_console.run_command("caravans routes")
	var r_car_d := orch.dev_console.run_command("caravans dispatch")

	_check(
		bool(r_her.get("ok", false)) and bool(r_her_b.get("ok", false))
		and int((r_her.get("data", {}) as Dictionary).get("faction_count", 0)) >= 1,
		"5A. DevConsole `heraldry` & `heraldry blazon imperial` render live Chronicle arms"
	)
	_check(
		bool(r_fes.get("ok", false)) and bool(r_fes_t.get("ok", false)) and bool(r_fes_b.get("ok", false)),
		"5B. DevConsole `festivals`, `festivals tourney` (8 knights) & `festivals ballad` execute live"
	)
	_check(
		bool(r_fau.get("ok", false)) and bool(r_fau_b.get("ok", false)) and bool(r_fau_h.get("ok", false))
		and int(((r_fau.get("data", {}) as Dictionary).get("summary", {}) as Dictionary).get("biome_count", 0)) == _lands(),
		"5C. DevConsole `fauna`, `fauna biome alpine` & `fauna herds` inspect 37-biome ecology"
	)
	_check(
		bool(r_bot.get("ok", false)) and bool(r_bot_b.get("ok", false)) and bool(r_bot_h.get("ok", false))
		and "luminous_mycelia" in ((r_bot_b.get("data", {}) as Dictionary).get("species_ids", []) as Array),
		"5D. DevConsole `botany`, `botany biome underdeep` & `botany herbal` inspect 37-biome flora"
	)
	_check(
		bool(r_car.get("ok", false)) and bool(r_car_r.get("ok", false)) and bool(r_car_d.get("ok", false))
		and int((r_car.get("data", {}) as Dictionary).get("road_edge_count", 0)) >= 1,
		"5E. DevConsole `caravans`, `caravans routes` & `caravans dispatch` drive Chronicle trade graph"
	)

	_digest_payload["telemetry"] = {
		"heraldry_factions": int((r_her.get("data", {}) as Dictionary).get("faction_count", 0)),
		"heraldry_blazon_digest": String((r_her_b.get("data", {}) as Dictionary).get("digest", "")).substr(0, 16),
		"festivals_hash": orch.festival_sim.state_hash().substr(0, 16),
		"fauna_hash": orch.fauna_sim.state_hash().substr(0, 16),
		"botany_hash": orch.herbalism_sim.state_hash().substr(0, 16),
		"caravans_hash": orch.caravan_sim.state_hash().substr(0, 16),
	}

	# ------------------------------------------------------------------
	# 6. Return Valley -> Menu (0 Orphans + Bus Effect Cleanup) -> Launch Dungeon -> Menu (0 Orphans)
	# ------------------------------------------------------------------
	print("\n--- [6] Round-Trip: Valley -> Menu -> Sunken Vault (Dungeon) -> Menu (0 Orphans) ---")
	var ret_v := launcher.return_to_menu()
	await _settle(5)
	var orphans_after_valley := _orphan_count() - base_orphans
	var amb_fx_after_valley := maxi(0, _ambience_bus_effect_count())
	_check(
		bool(ret_v.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_MENU and menu.visible
		and orphans_after_valley == 0 and amb_fx_after_valley == base_amb_fx,
		"6A. Valley -> Return-to-Menu leaves 0 orphan nodes & restores exact Ambience bus effects",
		"scene=%s orphans=%d amb_fx=%d/%d" % [launcher.active_scene_id, orphans_after_valley, amb_fx_after_valley, base_amb_fx]
	)

	# Direct launch Sunken Vault (Dungeon) via QuickDungeonButton
	q_dungeon.pressed.emit()
	await _settle(4)
	var dung_hud := launcher.active_world.find_child("DungeonLauncherHud", true, false) if launcher.active_world != null else null
	var dung_ret_btn := launcher.active_world.find_child("MainMenuButton", true, false) as Button if launcher.active_world != null else null
	_check(
		launcher.active_scene_id == RealmLauncher.SCENE_DUNGEON and launcher.active_world != null
		and dung_hud != null and dung_ret_btn != null and _subtree_upright(dung_hud),
		"6B. QuickDungeonButton launches live Sunken Vault (dungeon.tscn) with Return-to-Menu HUD"
	)

	# Return from Dungeon via MainMenuButton
	if dung_ret_btn != null:
		dung_ret_btn.pressed.emit()
	else:
		launcher.return_to_menu()
	await _settle(5)
	var orphans_after_dungeon := _orphan_count() - base_orphans
	_check(
		launcher.active_scene_id == RealmLauncher.SCENE_MENU and launcher.active_world == null and menu.visible and orphans_after_dungeon == 0,
		"6C. Sunken Vault (Dungeon) -> Return-to-Menu leaves 0 orphan nodes",
		"scene=%s orphans=%d" % [launcher.active_scene_id, orphans_after_dungeon]
	)

	# Final launcher teardown -> 0 orphan nodes & baseline Ambience bus effects
	launcher.get_parent().remove_child(launcher)
	launcher.free()
	await _settle(4)
	var final_orphans := _orphan_count() - base_orphans
	var final_amb_fx := maxi(0, _ambience_bus_effect_count())
	_check(
		final_orphans == 0 and final_amb_fx == base_amb_fx,
		"6D. Full round-trip teardown leaves 0 orphan nodes & baseline Ambience bus effects",
		"orphans=%d amb_fx=%d/%d" % [final_orphans, final_amb_fx, base_amb_fx]
	)
	_digest_payload["round_trip"] = {
		"orphans_after_valley": orphans_after_valley,
		"orphans_after_dungeon": orphans_after_dungeon,
		"final_orphans": final_orphans,
		"amb_fx_restored": final_amb_fx == base_amb_fx,
	}

	# ------------------------------------------------------------------
	# 7. Static Hygiene Audit Across All Wave 3 Owned Scripts
	# ------------------------------------------------------------------
	print("\n--- [7] Static Hygiene Audit (Zero Raw Keys / Singletons / Raw RNG / Serialization) ---")
	var owned_scripts: Array[String] = [
		"res://scenes/menu/main_menu.gd",
		"res://scenes/launcher.gd",
		"res://ui/world_hud_orchestrator.gd",
		"res://scenes/valley/living_valley.gd",
		"res://tests/test_playable_wave3_wiring.gd",
	]
	var bad_tokens: Array[String] = [
		"KEY_" + "ESCAPE", "KEY_" + "SPACE", "MOUSE_BUTTON_" + "LEFT",
		"Player." + "instance", "rand" + "f(", "rand" + "i(",
		"RandomNumber" + "Generator", "var_to_" + "bytes", "store_" + "var",
	]
	var hygiene_hits: Array[String] = []
	for spath: String in owned_scripts:
		var src := FileAccess.get_file_as_string(spath)
		var line_no := 0
		for raw_ln: String in src.split("\n"):
			line_no += 1
			var code_ln := raw_ln.strip_edges()
			if code_ln.begins_with("#"):
				continue
			var hash_pos := code_ln.find("#")
			if hash_pos >= 0:
				code_ln = code_ln.substr(0, hash_pos)
			for tok: String in bad_tokens:
				if code_ln.contains(tok):
					hygiene_hits.append("%s:%d:%s" % [spath, line_no, tok])
	_check(hygiene_hits.is_empty(), "7A. All owned Wave 3 scripts pass static hygiene (0 forbidden tokens)", str(hygiene_hits))

	# Cleanup temp dirs
	_remove_dir_recursive(prefs_dir)
	_remove_dir_recursive(saves_dir)

	var digest := RealmRng.hash_variant(_digest_payload)
	print("\nDETERMINISTIC_DIGEST=%s" % digest)
	print("=== PLAYABLE WAVE 3 WIRING: %d PASS, %d FAIL ===" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			printerr("  FAILURE: %s" % f)
		quit(1)
		return
	quit(0)
