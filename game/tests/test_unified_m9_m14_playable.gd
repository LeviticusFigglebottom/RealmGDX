extends SceneTree
## Unified M9–M14 Playable Game Live-Wiring Suite.
## Verifies end-to-end live integration across:
##   1. MainMenu M10 ThemeRegistry (`Fantasy` vs `Prehistoric`) live UiSkin switch & preview
##   2. RealmLauncher -> LivingValley (Prehistoric) -> ValleyPauseMenu PhotoModeButton -> Photo Mode on/off
##   3. Live M14 AdaptiveMusicDirector mood transitions (wilderness_travel / dungeon_tension /
##      dark_place_dread / combat_skirmish / victory_flourish) & headless mute hygiene
##   4. All 8 interactive DevConsole commands (photo, music, theme, accessibility, minspec,
##      livelihoods + player.needs=full, magic, depth)
##   5. ValleySession Format-3 `.rlmsav` save/load preserving `theme_id` & `player_needs_mode`
##      plus legacy Format-3 backwards compatibility (missing TRVL.theme_id defaults to "fantasy")
##   6. Full multi-scene RealmLauncher round-trip:
##      Menu -> Valley (Prehistoric) -> Menu -> Hamlet (peaceful_settlement + HamletPauseMenu PhotoMode)
##      -> Menu -> Inn (tavern_hearth + PauseMenu PhotoMode) -> Menu -> Teardown (0 orphan nodes!)
##   7. Static hygiene across all 8 owned production scripts (0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes)
##
## Run headless TWICE and confirm 100% bit-identical SHA-256 `DETERMINISTIC_DIGEST`:
##   godot --headless --path game --script res://tests/test_unified_m9_m14_playable.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

const OWNED_PROD_SCRIPTS: Array[String] = [
	"res://scenes/menu/main_menu.gd",
	"res://scenes/launcher.gd",
	"res://ui/world_hud_orchestrator.gd",
	"res://scenes/inn/pause_menu.gd",
	"res://scenes/hamlet/hamlet_pause_menu.gd",
	"res://scenes/valley/valley_pause_menu.gd",
	"res://scenes/valley/living_valley.gd",
	"res://scenes/valley/valley_session.gd",
]

var _pass := 0
var _fail := 0
var _digest: Dictionary = {}
var _temp_dirs: Array[String] = []


func _ok(cond: bool, label: String, detail: Variant = "") -> void:
	if cond:
		_pass += 1
		print("  [PASS] %s%s" % [label, "" if str(detail) == "" else " " + str(detail)])
	else:
		_fail += 1
		printerr("  [FAIL] %s%s" % [label, "" if str(detail) == "" else " " + str(detail)])


func _frames(n: int = 3) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int = 2) -> void:
	for _i in n:
		await process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _make_action_event(action_id: StringName, pressed := true) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action_id
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	return ev


func _make_temp_dir(tag: String) -> String:
	var path := OS.get_temp_dir().path_join("realm_m9_m14_%s_%d" % [tag, OS.get_process_id()])
	if DirAccess.dir_exists_absolute(path):
		_rm_tree(path)
	DirAccess.make_dir_recursive_absolute(path)
	_temp_dirs.append(path)
	return path


static func _rm_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if name != "." and name != "..":
			var full := path.path_join(name)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		name = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temp_dirs() -> void:
	for p: String in _temp_dirs:
		_rm_tree(p)
	_temp_dirs.clear()


func _find_button_named(node: Node, target_name: String) -> Button:
	if node == null:
		return null
	if node is Button and node.name == target_name:
		return node as Button
	for ch: Node in node.get_children():
		var found := _find_button_named(ch, target_name)
		if found != null:
			return found
	return null


func _is_subtree_upright(node: Node) -> bool:
	if node == null:
		return true
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch: Node in node.get_children():
		if not _is_subtree_upright(ch):
			return false
	return true


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _run() -> void:
	print("=== UNIFIED M9–M14 PLAYABLE GAME LIVE-WIRING SUITE ===")
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")
	var legacy_dir := _make_temp_dir("legacy")

	# ==========================================================================
	# 1. MainMenu M10 Multi-Theme Registry & Live UiSkin Switching
	# ==========================================================================
	print("== 1. MainMenu M10 ThemeRegistry (Fantasy vs Prehistoric) & Live UiSkin Preview")
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	_ok(packed != null, "launcher.tscn loads cleanly")
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	root.add_child(launcher)
	await _render_frames(3)

	var start_res := {"ok": launcher.active_scene_id == RealmLauncher.SCENE_MENU}
	var menu: MainMenu = launcher.menu_node
	var reg_ids: Array[String] = menu.registered_theme_ids() if menu != null else []
	_ok(
		bool(start_res.get("ok", false))
		and menu != null and menu.visible
		and reg_ids.has("fantasy") and reg_ids.has("prehistoric")
		and launcher.theme_registry != null,
		"Launcher boots into MainMenu with Fantasy & Prehistoric registered in ThemeRegistry",
		"themes=%s" % str(reg_ids)
	)

	menu.show_screen(MainMenu.SCREEN_NEW_GAME)
	await _render_frames(2)
	var btn_fant := _find_button_named(menu, "ThemeSelectButton_fantasy")
	var btn_preh := _find_button_named(menu, "ThemeSelectButton_prehistoric")
	_ok(
		btn_fant != null and btn_preh != null and _is_subtree_upright(menu),
		"New Game Wizard Theme step renders selectable Fantasy & Prehistoric cards (all upright)",
		"fantasy_btn=%s prehistoric_btn=%s" % [btn_fant != null, btn_preh != null]
	)

	var sel_pre := menu.select_theme("prehistoric")
	await _render_frames(2)
	var pre_pack: Dictionary = menu.theme_registry.get_pack("prehistoric")
	var pre_skin: Dictionary = pre_pack.get("ui_skin", {}) as Dictionary
	var pre_ground_v: Variant = pre_skin.get("ground", {})
	var pre_ground := String((pre_ground_v as Dictionary).get("hex", "")) if pre_ground_v is Dictionary else String(pre_ground_v)
	var pre_skin_id := String(sel_pre.get("ui_skin_id", pre_skin.get("id", "")))
	var pre_hash := String(sel_pre.get("registry_hash", ""))
	_ok(
		bool(sel_pre.get("ok", false))
		and menu.active_theme_id == "prehistoric"
		and launcher.active_theme_id == "prehistoric"
		and pre_skin_id == "prehistoric_ochre"
		and pre_ground == "#1e1713"
		and _is_subtree_upright(menu),
		"Selecting Prehistoric updates MainMenu live UiSkin preview and forwards theme_id to Launcher",
		"theme=%s skin=%s ground=%s hash=%s" % [menu.active_theme_id, pre_skin_id, pre_ground, pre_hash.substr(0, 12)]
	)

	var sel_fan := menu.select_theme("fantasy")
	var fan_hash := String(sel_fan.get("registry_hash", ""))
	menu.select_theme("prehistoric")
	await _render_frames(1)
	_ok(
		bool(sel_fan.get("ok", false)) and fan_hash != "" and fan_hash != pre_hash and menu.active_theme_id == "prehistoric",
		"Switching Fantasy <-> Prehistoric toggles ThemeRegistry packs cleanly with distinct deterministic hashes",
		"fan=%s pre=%s" % [fan_hash.substr(0, 10), pre_hash.substr(0, 10)]
	)
	_digest["theme_menu"] = {
		"registered": reg_ids,
		"fantasy_hash": fan_hash,
		"prehistoric_hash": pre_hash,
		"prehistoric_skin_id": String(pre_skin.get("id", "")),
		"prehistoric_ground": pre_ground,
	}

	# ==========================================================================
	# 2. Launcher -> LivingValley (Prehistoric) + ValleyPauseMenu Photo Mode
	# ==========================================================================
	print("== 2. Launcher -> LivingValley (Prehistoric) + ValleyPauseMenu PhotoModeButton + Camera Restore")
	var launch_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": "valley",
		"theme_id": "prehistoric",
		"seed": 1,
		"jump_in_year": 2,
		"slot": 0,
		"enable_autosave": false,
	})
	await _frames(6)
	await _render_frames(3)

	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	_ok(
		bool(launch_res.get("ok", false))
		and valley != null and orch != null
		and valley.active_theme_id == "prehistoric"
		and valley.session.theme_id == "prehistoric"
		and orch.active_theme_id == "prehistoric"
		and orch.music_director != null and orch.photo_mode != null,
		"LivingValley boots in Prehistoric theme with live AdaptiveMusicDirector & PhotoModeController",
		"theme=%s music=%s" % [valley.active_theme_id, String(orch.current_music_mood()) if orch != null else ""]
	)

	var init_mood := orch.current_music_mood()
	# The green is a settlement (its own mood within 55 m); the rest of this suite stands out in the country.
	var past_dwell := orch.music_director.min_state_dwell_s + 0.5
	var out := valley.world.world_pos(Vector3(valley.world.anchors.green_centre)) + Vector3(0.0, 0.0, 120.0)
	out.y = valley.world.landscape.ground_y_at(out.x, out.z) + 0.5
	valley.player_actor.global_position = out
	orch.update_music_context(valley._build_valley_music_context(), past_dwell)
	var wild_mood := orch.current_music_mood()
	_ok(
		init_mood == AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT and wild_mood == AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL,
		"LivingValley boots AdaptiveMusicDirector in peaceful_settlement on the village green and goes to wilderness_travel outside it",
		"mood=%s outside=%s" % [String(init_mood), String(wild_mood)]
	)

	# Open ValleyPauseMenu and trigger PhotoModeButton -> pause closes, Photo Mode activates!
	var v_photo_btn := _find_button_named(valley.pause_menu, "PhotoModeButton")
	valley.pause_menu.open()
	await _render_frames(2)
	var pause_was_open := valley.pause_menu.visible and paused
	if v_photo_btn != null:
		v_photo_btn.pressed.emit()
	await _render_frames(2)
	var pm_after_btn := orch.is_photo_mode_open() and orch.photo_mode.active \
		and not valley.pause_menu.visible and not paused \
		and not orch.hud_root.visible and not valley.player_ctrl.input_enabled
	_ok(
		v_photo_btn != null and pause_was_open and pm_after_btn,
		"ValleyPauseMenu PhotoModeButton closes pause menu cleanly and enters live Photo Mode",
		"btn=%s photo_active=%s paused=%s hud_hidden=%s" % [v_photo_btn != null, orch.is_photo_mode_open(), paused, not orch.hud_root.visible]
	)

	# Filter + orbit inside Photo Mode, then exit cleanly via canonical menu_back action
	var filt_ok := orch.photo_mode.set_filter_preset(&"parchment_sepia")
	orch.photo_mode.set_orbit(35.0, -14.0, 6.5)
	var pm_sum := orch.photo_mode.state_summary()
	valley.pause_menu._unhandled_input(_make_action_event(&"menu_back"))
	await _render_frames(2)
	var pm_restored := not orch.is_photo_mode_open() and not orch.photo_mode.active \
		and not valley.pause_menu.visible and orch.hud_root.visible and valley.player_ctrl.input_enabled
	_ok(
		filt_ok and String(pm_sum.get("filter_preset", "")) == "parchment_sepia" and pm_restored,
		"Photo Mode applies Parchment Sepia + orbit and exits cleanly on menu_back restoring HUD & input",
		"filter=%s restored=%s" % [String(pm_sum.get("filter_preset", "")), pm_restored]
	)

	# Canonical InputMap toggle (`debug_freecam_toggle`, zero raw keys)
	var toggled_on := orch.dispatch_input_event(_make_action_event(WorldHudOrchestrator.PHOTO_MODE_ACTION))
	await _render_frames(1)
	var was_on := orch.is_photo_mode_open()
	var toggled_off := orch.dispatch_input_event(_make_action_event(WorldHudOrchestrator.PHOTO_MODE_ACTION))
	await _render_frames(1)
	var was_off := not orch.is_photo_mode_open()
	_ok(
		toggled_on and was_on and toggled_off and was_off,
		"Canonical InputMap action (debug_freecam_toggle) toggles live Photo Mode on and off with 0 raw keys",
		"on=%s off=%s" % [was_on, was_off]
	)
	_digest["valley_photo"] = {
		"btn_ok": pm_after_btn,
		"filter": String(pm_sum.get("filter_preset", "")),
		"restored": pm_restored,
		"action_toggle": was_on and was_off,
	}

	# ==========================================================================
	# 3. Live M14 AdaptiveMusicDirector Mood Transitions
	# ==========================================================================
	print("== 3. Live M14 AdaptiveMusicDirector Mood Transitions in LivingValley")
	valley.action_toggle_dungeon()
	await _frames(3)
	var mood_dungeon := orch.current_music_mood()

	orch.update_music_context({"in_combat": true, "threat": 0.9, "in_dungeon": true}, 0.5)
	var mood_combat := orch.current_music_mood()

	orch.music_director.trigger_victory(2.0, 0.0)
	var mood_victory := orch.current_music_mood()

	valley.set_dark_dread_context(true)
	orch.set_music_mood(AdaptiveMusicDirector.STATE_DARK_PLACE_DREAD, 0.0, "test_dark_dread", false)
	var mood_dread := orch.current_music_mood()

	valley.set_dark_dread_context(false)
	valley.action_toggle_dungeon()
	await _frames(3)
	var mood_wild_back := orch.current_music_mood()

	_ok(
		mood_dungeon == AdaptiveMusicDirector.STATE_DUNGEON_TENSION
		and mood_combat == AdaptiveMusicDirector.STATE_COMBAT_SKIRMISH
		and mood_victory == AdaptiveMusicDirector.STATE_VICTORY_FLOURISH
		and mood_dread == AdaptiveMusicDirector.STATE_DARK_PLACE_DREAD
		and mood_wild_back == AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL
		and AudioServer.is_bus_mute(0),
		"AdaptiveMusicDirector transitions cleanly across wilderness -> dungeon -> combat -> victory -> dread -> wilderness (headless mute preserved)",
		"seq=[%s,%s,%s,%s,%s]" % [String(mood_dungeon), String(mood_combat), String(mood_victory), String(mood_dread), String(mood_wild_back)]
	)
	_digest["music_transitions"] = [
		String(init_mood), String(mood_dungeon), String(mood_combat),
		String(mood_victory), String(mood_dread), String(mood_wild_back),
	]

	# ==========================================================================
	# 4. All 8 Interactive DevConsole Commands (M9–M14)
	# ==========================================================================
	print("== 4. All 8 Interactive DevConsole Commands (photo, music, theme, accessibility, minspec, livelihoods, magic, depth)")
	orch.set_dev_console_open(true)
	await _render_frames(1)

	var r_theme_list := orch.dev_console.run_command("theme")
	var r_theme_fan := orch.dev_console.run_command("theme fantasy")
	var fan_applied := valley.active_theme_id == "fantasy" and valley.session.theme_id == "fantasy"
	var r_theme_pre := orch.dev_console.run_command("theme prehistoric")
	var pre_reapplied := valley.active_theme_id == "prehistoric" and valley.session.theme_id == "prehistoric"
	_ok(
		bool(r_theme_list.get("ok", false)) and bool(r_theme_fan.get("ok", false)) and fan_applied
		and bool(r_theme_pre.get("ok", false)) and pre_reapplied,
		"DevConsole `theme` lists packs and switches live Valley theme_id (prehistoric -> fantasy -> prehistoric)",
		"active=%s" % valley.active_theme_id
	)

	# The way out of the barrow leads back to the green: out to the country again, where auto must mean wilderness.
	valley.player_actor.global_position = out
	orch.update_music_context(valley._build_valley_music_context(), past_dwell)
	var r_mus_stat := orch.dev_console.run_command("music status")
	var r_mus_tav := orch.dev_console.run_command("music tavern_hearth")
	var mus_was_tav := orch.current_music_mood() == AdaptiveMusicDirector.STATE_TAVERN_HEARTH
	var r_mus_auto := orch.dev_console.run_command("music auto")
	var mus_back_wild := orch.current_music_mood() == AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL
	_ok(
		bool(r_mus_stat.get("ok", false)) and bool(r_mus_tav.get("ok", false)) and mus_was_tav
		and bool(r_mus_auto.get("ok", false)) and mus_back_wild,
		"DevConsole `music` inspects state, overrides mood to tavern_hearth, and returns cleanly to auto",
		"mood=%s" % String(orch.current_music_mood())
	)

	var r_pho_stat := orch.dev_console.run_command("photo status")
	var r_pho_on := orch.dev_console.run_command("photo on")
	var r_pho_filt := orch.dev_console.run_command("photo filter parchment_sepia")
	var pho_was_active := orch.is_photo_mode_open()
	var r_pho_off := orch.dev_console.run_command("photo off")
	var pho_was_closed := not orch.is_photo_mode_open()
	_ok(
		bool(r_pho_stat.get("ok", false)) and bool(r_pho_on.get("ok", false))
		and bool(r_pho_filt.get("ok", false)) and pho_was_active
		and bool(r_pho_off.get("ok", false)) and pho_was_closed,
		"DevConsole `photo` controls live Photo Mode (status / on / filter / off)",
		"active=%s->%s" % [pho_was_active, not pho_was_closed]
	)

	orch.set_dev_console_open(true)
	var r_acc := orch.dev_console.run_command("accessibility full")
	var acc_data: Dictionary = r_acc.get("data", {}) as Dictionary
	_ok(
		bool(r_acc.get("ok", false)) and bool(acc_data.get("ok", false)) and AudioServer.is_bus_mute(0),
		"DevConsole `accessibility full` passes all 15 skins WCAG/CVD, prefs, strings & gamepad audits",
		"digest=%s" % String(acc_data.get("digest", "")).substr(0, 12)
	)

	var r_ms := orch.dev_console.run_command("minspec")
	var ms_data: Dictionary = r_ms.get("data", {}) as Dictionary
	_ok(
		bool(r_ms.get("ok", false)) and bool(ms_data.get("ok", false)) and AudioServer.is_bus_mute(0),
		"DevConsole `minspec` passes budgets & zero-leak audit",
		"verdict=%s" % String(ms_data.get("verdict_digest", "")).substr(0, 12)
	)

	var r_liv_stat := orch.dev_console.run_command("livelihoods status")
	var r_liv_full := orch.dev_console.run_command("livelihoods needs full")
	valley.session.livelihoods.needs_disease.tick_hours(0, 4.0, {"ambient_temp_c": 10.0, "near_hearth": false})
	var nd_after := valley.session.livelihoods.needs_disease.state_of(0)
	var r_liv_day := orch.dev_console.run_command("livelihoods day")
	_ok(
		bool(r_liv_stat.get("ok", false)) and bool(r_liv_full.get("ok", false))
		and valley.session.player_needs_mode == FullNeedsDiseaseSim.MODE_FULL
		and valley.session.livelihoods.needs_disease.mode == FullNeedsDiseaseSim.MODE_FULL
		and float(nd_after.get("hunger", 0.0)) > 0.0 and float(nd_after.get("thirst", 0.0)) > 0.0
		and bool(r_liv_day.get("ok", false)),
		"DevConsole `livelihoods` activates player.needs=full (live hunger/thirst tick) and advances day",
		"mode=%s hunger=%.1f thirst=%.1f" % [String(valley.session.player_needs_mode), float(nd_after.get("hunger", 0.0)), float(nd_after.get("thirst", 0.0))]
	)

	var r_mag_stat := orch.dev_console.run_command("magic status")
	var r_mag_sty := orch.dev_console.run_command("magic style directional")
	var r_mag_cast := orch.dev_console.run_command("magic cast heat")
	var m9_cb := valley.session.m9_world.combat.get_combatant(0)
	var m9_deeds := valley.session.m9_world.caster_law_morph.get_deeds(0)
	_ok(
		bool(r_mag_stat.get("ok", false)) and bool(r_mag_sty.get("ok", false)) and bool(r_mag_cast.get("ok", false))
		and String(m9_cb.get("combat_style", "")) == "directional"
		and int(m9_deeds.get("fire_spells_cast", 0)) == 1,
		"DevConsole `magic` switches M9 combat.style to directional and records heat casting deed",
		"style=%s fire_deeds=%d hash=%s" % [String(m9_cb.get("combat_style", "")), int(m9_deeds.get("fire_spells_cast", 0)), valley.session.m9_world.slot_hash(0).substr(0, 10)]
	)

	var r_dep_stat := orch.dev_console.run_command("depth status")
	var r_dep_mnt := orch.dev_console.run_command("depth mounted")
	var r_dep_nav := orch.dev_console.run_command("depth naval")
	var r_dep_crf := orch.dev_console.run_command("depth crafts")
	var r_dep_civ := orch.dev_console.run_command("depth civic")
	_ok(
		bool(r_dep_stat.get("ok", false)) and bool(r_dep_mnt.get("ok", false))
		and bool(r_dep_nav.get("ok", false)) and bool(r_dep_crf.get("ok", false))
		and bool(r_dep_civ.get("ok", false)),
		"DevConsole `depth` reports live M13 mounted, naval, crafts & civic state",
		"m13_hash=%s" % valley.session.m13_session.slot_hash(0).substr(0, 12)
	)
	orch.set_dev_console_open(false)
	await _render_frames(1)

	_digest["console"] = {
		"acc_digest": String(acc_data.get("digest", "")),
		"minspec_verdict": String(ms_data.get("verdict_digest", "")),
		"livelihoods_mode": String(valley.session.player_needs_mode),
		"livelihoods_hunger_c": int(round(float(nd_after.get("hunger", 0.0)) * 100.0)),
		"livelihoods_thirst_c": int(round(float(nd_after.get("thirst", 0.0)) * 100.0)),
		"livelihoods_farming_digest": valley.session.livelihoods.farming_fishing.slot_digest(0),
		"livelihoods_homestead_digest": valley.session.livelihoods.homesteads.slot_digest(0),
		"livelihoods_family_digest": valley.session.livelihoods.family.slot_digest(0),
		"m9_slot_hash": valley.session.m9_world.slot_hash(0),
		"m13_slot_hash": valley.session.m13_session.slot_hash(0),
	}

	# ==========================================================================
	# 5. Format-3 `.rlmsav` Save/Load Preserving `theme_id` + Legacy Back-Compat
	# ==========================================================================
	print("== 5. ValleySession Format-3 .rlmsav Save/Load Preserving theme_id + Legacy Back-Compat")
	var save_path := tmp_saves.path_join("world_prehistoric_test").path_join("valley_prehistoric.rlmsav")
	DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	valley.quick_save_base = save_path
	var sv_res := valley.action_quick_save(true)
	var val_sv := SaveGame.validate_file(save_path)
	var sv_env: Dictionary = val_sv.get("envelope", {}) as Dictionary
	var sv_hdr: Dictionary = sv_env.get("header", {}) as Dictionary
	var sv_trvl: Dictionary = (((sv_env.get("chunks_by_tag", {}) as Dictionary).get("TRVL", {}) as Dictionary).get("decoded_sections", {}) as Dictionary).get(str(SaveGame.SHARED_SECTION), {}) as Dictionary
	var sv_vs: Dictionary = sv_trvl.get("valley_state", {}) as Dictionary
	_ok(
		bool(sv_res.get("ok", false)) and bool(val_sv.get("ok", false))
		and int(sv_env.get("format_version", 0)) == SaveGame.FORMAT_VERSION
		and String(sv_hdr.get("theme_id", "")) == "prehistoric"
		and String(sv_vs.get("theme_id", "")) == "prehistoric"
		and String(sv_vs.get("player_needs_mode", "")) == "full",
		"Format-3 .rlmsav persists theme_id='prehistoric' & player_needs_mode='full' in header + TRVL",
		"fmt=%d hdr_theme=%s trvl_theme=%s" % [int(sv_env.get("format_version", 0)), String(sv_hdr.get("theme_id", "")), String(sv_vs.get("theme_id", ""))]
	)

	# Switch live session temporarily to fantasy + wet_cold, then reload Prehistoric save
	orch.apply_active_theme("fantasy")
	valley.session.set_player_needs_mode(FullNeedsDiseaseSim.MODE_WET_COLD)
	var ql_res := valley.action_quick_load(true)
	await _frames(3)
	_ok(
		bool(ql_res.get("ok", false))
		and valley.session.theme_id == "prehistoric"
		and valley.active_theme_id == "prehistoric"
		and valley.hud_orchestrator.active_theme_id == "prehistoric"
		and valley.session.player_needs_mode == FullNeedsDiseaseSim.MODE_FULL,
		"Reloading Format-3 .rlmsav restores theme_id='prehistoric' & player_needs_mode='full' across Session, Valley & HUD",
		"theme=%s needs=%s" % [valley.active_theme_id, String(valley.session.player_needs_mode)]
	)

	# Synthesize a legacy Format-3 `.rlmsav` with NO TRVL.theme_id / TRVL.player_needs_mode and header theme="fantasy"
	var raw_bytes := FileAccess.get_file_as_bytes(save_path)
	var rd_leg := SaveGame.read_envelope(raw_bytes)
	var leg_env: Dictionary = rd_leg["envelope"]
	var leg_hdr: Dictionary = (leg_env["header"] as Dictionary).duplicate(true)
	leg_hdr["theme_id"] = "fantasy"
	var leg_chunks: Array = []
	for ch_v in leg_env["chunks"]:
		var ch: Dictionary = (ch_v as Dictionary).duplicate(true)
		if String(ch["tag"]) == "END_":
			continue
		if String(ch["tag"]) == "TRVL":
			var dsecs: Dictionary = ch.get("decoded_sections", {})
			var new_secs: Array = []
			for sk in dsecs.keys():
				var sobj: Dictionary = (dsecs[sk] as Dictionary).duplicate(true)
				if String(sk) == str(SaveGame.SHARED_SECTION) and sobj.has("valley_state"):
					var vs_leg: Dictionary = (sobj["valley_state"] as Dictionary).duplicate(true)
					vs_leg.erase("theme_id")
					vs_leg.erase("player_needs_mode")
					sobj["valley_state"] = vs_leg
				new_secs.append(SaveGame.slot_section(String(sk).to_int(), sobj))
			leg_chunks.append(SaveGame.make_sectioned_chunk("TRVL", new_secs))
		else:
			leg_chunks.append(ch)
	var built_leg := SaveGame.build_envelope(leg_hdr, leg_chunks)
	var legacy_path := legacy_dir.path_join("legacy_v3.rlmsav")
	SaveGame.atomic_write(legacy_path, built_leg["bytes"], false, "")
	var leg_load := valley.session.load_valley(legacy_path)
	var leg_ok := bool(leg_load.get("ok", false)) and valley.session.theme_id == "fantasy"
	# Restore Prehistoric save cleanly
	var re_pre := valley.session.load_valley(save_path)
	_ok(
		leg_ok and bool(re_pre.get("ok", false)) and valley.session.theme_id == "prehistoric",
		"Legacy Format-3 .rlmsav (without TRVL.theme_id) loads backwards-compatibly defaulting to 'fantasy'",
		"legacy_ok=%s restored_pre=%s" % [leg_ok, valley.session.theme_id]
	)
	_digest["save_load"] = {
		"hdr_theme": String(sv_hdr.get("theme_id", "")),
		"trvl_theme": String(sv_vs.get("theme_id", "")),
		"reloaded_theme": valley.active_theme_id,
		"reloaded_needs": String(valley.session.player_needs_mode),
		"legacy_compat_ok": leg_ok,
	}

	# ==========================================================================
	# 6. Full Multi-Scene Round-Trip: Valley -> Menu -> Hamlet -> Menu -> Inn -> Menu (0 Orphans!)
	# ==========================================================================
	print("== 6. Full Launcher Round-Trip: Valley -> Menu -> Hamlet -> Menu -> Inn -> Menu (0 Orphan Nodes)")
	var ret_v := launcher.return_to_menu()
	await _render_frames(4)
	await _frames(2)
	var menu_base_orphans := _orphan_count()
	var discovered_pre := false
	for sv_item: Dictionary in menu.discovered_saves:
		var ih: Dictionary = sv_item.get("header", {}) as Dictionary
		if String(ih.get("theme_id", "")) == "prehistoric":
			discovered_pre = true
			break
	_ok(
		bool(ret_v.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and menu_base_orphans == 0 and discovered_pre,
		"Return from LivingValley to MainMenu leaves 0 orphan nodes and discovers Prehistoric .rlmsav",
		"orphans=%d saves=%d pre_found=%s" % [menu_base_orphans, menu.discovered_saves.size(), discovered_pre]
	)

	# Launch Hamlet -> verify peaceful_settlement music & HamletPauseMenu PhotoModeButton
	var h_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": "hamlet",
		"theme_id": "prehistoric",
		"slot": 0,
	})
	await _frames(4)
	await _render_frames(3)
	var hamlet: Node = launcher.active_world
	var h_orch: WorldHudOrchestrator = hamlet.get("world_hud") as WorldHudOrchestrator if hamlet != null else null
	var h_pmenu: HamletPauseMenu = hamlet.get("pause_menu") as HamletPauseMenu if hamlet != null else null
	var h_mood := h_orch.current_music_mood() if h_orch != null else &""
	var h_pbtn := _find_button_named(h_pmenu, "PhotoModeButton")
	var h_pm_open_ok := false
	var h_pm_exit_ok := false
	if h_pmenu != null and h_pbtn != null and h_orch != null:
		h_pmenu.open()
		await _render_frames(1)
		h_pbtn.pressed.emit()
		await _render_frames(1)
		h_pm_open_ok = h_orch.is_photo_mode_open() and not h_pmenu.visible and not paused
		h_pmenu._unhandled_input(_make_action_event(&"menu_back"))
		await _render_frames(1)
		h_pm_exit_ok = not h_orch.is_photo_mode_open() and not h_pmenu.visible
	_ok(
		bool(h_res.get("ok", false)) and h_mood == AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT
		and h_pbtn != null and h_pm_open_ok and h_pm_exit_ok,
		"Hamlet runs peaceful_settlement AdaptiveMusic and HamletPauseMenu PhotoModeButton enters/exits Photo Mode cleanly",
		"mood=%s open=%s exit=%s" % [String(h_mood), h_pm_open_ok, h_pm_exit_ok]
	)

	var ret_h := launcher.return_to_menu()
	await _render_frames(4)
	await _frames(2)
	var after_hamlet_orphans := _orphan_count()
	_ok(
		bool(ret_h.get("ok", false)) and after_hamlet_orphans == 0,
		"Return from Hamlet to MainMenu leaves 0 orphan nodes",
		"orphans=%d" % after_hamlet_orphans
	)

	# Launch Inn -> verify tavern_hearth music & Inn PauseMenu PhotoModeButton
	var i_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": "inn",
		"theme_id": "prehistoric",
		"slot": 0,
	})
	await _frames(4)
	await _render_frames(3)
	var inn: Node = launcher.active_world
	var i_orch: WorldHudOrchestrator = inn.get("world_hud") as WorldHudOrchestrator if inn != null else null
	var i_pmenu: Node = inn.get("menu") if inn != null else null
	var i_mood := i_orch.current_music_mood() if i_orch != null else &""
	var i_pbtn := _find_button_named(i_pmenu, "PhotoModeButton")
	var i_pm_open_ok := false
	var i_pm_exit_ok := false
	if i_pmenu != null and i_pbtn != null and i_orch != null:
		i_pmenu.call(&"open")
		await _render_frames(1)
		i_pbtn.pressed.emit()
		await _render_frames(1)
		i_pm_open_ok = i_orch.is_photo_mode_open() and not bool(i_pmenu.get("visible")) and not paused
		i_pmenu._unhandled_input(_make_action_event(&"menu_back"))
		await _render_frames(1)
		i_pm_exit_ok = not i_orch.is_photo_mode_open() and not bool(i_pmenu.get("visible"))
	_ok(
		bool(i_res.get("ok", false)) and i_mood == AdaptiveMusicDirector.STATE_TAVERN_HEARTH
		and i_pbtn != null and i_pm_open_ok and i_pm_exit_ok,
		"Inn runs tavern_hearth AdaptiveMusic and PauseMenu PhotoModeButton enters/exits Photo Mode cleanly",
		"mood=%s open=%s exit=%s" % [String(i_mood), i_pm_open_ok, i_pm_exit_ok]
	)

	var ret_i := launcher.return_to_menu()
	await _render_frames(4)
	await _frames(2)
	var after_inn_orphans := _orphan_count()
	_ok(
		bool(ret_i.get("ok", false)) and after_inn_orphans == 0,
		"Return from Inn to MainMenu leaves 0 orphan nodes",
		"orphans=%d" % after_inn_orphans
	)

	launcher.queue_free()
	await _render_frames(4)
	await _frames(2)
	var final_orphans := _orphan_count()
	_ok(final_orphans == 0, "Full Launcher teardown leaves 0 orphan nodes", "orphans=%d" % final_orphans)

	_digest["roundtrip"] = {
		"valley_menu_orphans": menu_base_orphans,
		"hamlet_mood": String(h_mood),
		"hamlet_photo_ok": h_pm_open_ok and h_pm_exit_ok,
		"hamlet_menu_orphans": after_hamlet_orphans,
		"inn_mood": String(i_mood),
		"inn_photo_ok": i_pm_open_ok and i_pm_exit_ok,
		"inn_menu_orphans": after_inn_orphans,
		"final_orphans": final_orphans,
	}

	# ==========================================================================
	# 7. Static Hygiene Across All 8 Owned Production Scripts
	# ==========================================================================
	print("== 7. Static Hygiene Across All 8 Owned Production Scripts")
	var re_raw_key := RegEx.new()
	re_raw_key.compile("\\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\\b")
	var re_singleton := RegEx.new()
	re_singleton.compile("\\b(GlobalPlayer|PlayerSingleton|get_player\\s*\\(\\s*\\))\\b")
	var re_rng := RegEx.new()
	re_rng.compile("\\b(randi|randf|randi_range|randf_range|randomize|RandomNumberGenerator)\\b")
	var re_bin := RegEx.new()
	re_bin.compile("\\b(var_to_bytes|bytes_to_var|store_var|get_var)\\b")

	var raw_hits := 0
	var sing_hits := 0
	var rng_hits := 0
	var bin_hits := 0
	for spath: String in OWNED_PROD_SCRIPTS:
		var txt := FileAccess.get_file_as_string(spath)
		for line: String in txt.split("\n"):
			var code := line.split("#")[0]
			if re_raw_key.search(code) != null:
				raw_hits += 1
			if re_singleton.search(code) != null:
				sing_hits += 1
			if re_rng.search(code) != null:
				rng_hits += 1
			if re_bin.search(code) != null:
				bin_hits += 1

	_ok(raw_hits == 0, "0 raw KEY_*/MOUSE_BUTTON_* tokens in all 8 owned scripts", "hits=%d" % raw_hits)
	_ok(sing_hits == 0, "0 player singleton patterns in all 8 owned scripts", "hits=%d" % sing_hits)
	_ok(rng_hits == 0, "0 raw RNG calls in all 8 owned scripts", "hits=%d" % rng_hits)
	_ok(bin_hits == 0, "0 var_to_bytes/store_var calls in all 8 owned scripts", "hits=%d" % bin_hits)

	_cleanup_temp_dirs()

	var digest_hex := RealmRng.hash_variant(_digest)
	print("UNIFIED M9-M14 PLAYABLE SUITE %s %d/%d" % ["PASS" if _fail == 0 else "FAIL", _pass, _pass + _fail])
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	quit(0 if _fail == 0 else 1)
