extends SceneTree
## Playable Live Wiring Wave 2 Integration Suite.
## Verifies end-to-end live integration across:
##   1. MainMenu 3-Theme Selection (`Fantasy`, `Prehistoric`, `Steampunk`) + Victorian Brass live UiSkin preview
##   2. Live Co-op Lobby (`CoopLobbyHud`) inside MainMenu backed by live `CoopSessionHost` + `LoopbackTransport`
##      + 2-peer lockstep tick/verify + clean Back to Title with 0 orphan nodes
##   3. Launching `Steampunk` LivingValley with live systemic `WeatherClimateSim` + `AtmosphereRig` + `CalendarHud`
##   4. Live `DevConsole` `weather` commands (`status`, `storm`, `blizzard`, `clear`, `auto`) driving
##      `WeatherClimateSim`, `AtmosphereRig`, and `CalendarHud` telemetry in real time
##   5. Format-3 `.rlmsav` save/reload persisting `Steampunk` theme + `storm` weather state/override
##      plus backwards compatibility with legacy Format-3 saves lacking `TRVL.weather_state`
##   6. Live `DevConsole` Post-M14 Chronicle Atlas commands (`atlas`, `religion`, `mind`, `epoch`, `vassalage`)
##      plus multi-slot isolation (slot 0 vs slot 1)
##   7. Full multi-scene round-trip:
##      Menu -> Coop -> Menu -> Valley (Steampunk, Storm) -> Menu -> Hamlet -> Menu -> Inn -> Menu (0 orphans!)
##   8. Static hygiene across all 5 Wave 2 production scripts (0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes)
##
## Run headless TWICE and confirm 100% bit-identical SHA-256 `DETERMINISTIC_DIGEST`:
##   godot --headless --path game --script res://tests/test_playable_wave2_wiring.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

const WAVE2_PROD_SCRIPTS: Array[String] = [
	"res://scenes/menu/main_menu.gd",
	"res://scenes/launcher.gd",
	"res://ui/world_hud_orchestrator.gd",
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


func _make_temp_dir(tag: String) -> String:
	var path := OS.get_temp_dir().path_join("realm_wave2_%s_%d" % [tag, OS.get_process_id()])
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
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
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
	print("=== PLAYABLE LIVE WIRING WAVE 2 INTEGRATION SUITE ===")
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")
	var legacy_dir := _make_temp_dir("legacy")

	# ==========================================================================
	# 1. MainMenu 3-Theme Selection (Fantasy, Prehistoric, Steampunk)
	# ==========================================================================
	print("== 1. MainMenu 3-Theme Selection (Fantasy / Prehistoric / Steampunk) & Victorian Brass Preview")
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

	var menu: MainMenu = launcher.menu_node
	var reg_ids: Array[String] = menu.registered_theme_ids() if menu != null else []
	_ok(
		menu != null and menu.visible
		and reg_ids.size() >= 3
		and reg_ids.has("fantasy") and reg_ids.has("prehistoric") and reg_ids.has("steampunk"),
		"MainMenu ThemeRegistry registers all 3 themes (fantasy, prehistoric, steampunk)",
		"themes=%s" % str(reg_ids)
	)

	menu.show_screen(MainMenu.SCREEN_NEW_GAME)
	await _render_frames(2)
	var btn_fan := _find_button_named(menu, "ThemeSelectButton_fantasy")
	var btn_pre := _find_button_named(menu, "ThemeSelectButton_prehistoric")
	var btn_stm := _find_button_named(menu, "ThemeSelectButton_steampunk")
	_ok(
		btn_fan != null and btn_pre != null and btn_stm == null and _is_subtree_upright(menu),
		"New Game Wizard Theme step offers the settings that have a world, and not the third, which has none",
		"fan=%s pre=%s stm=%s" % [btn_fan != null, btn_pre != null, btn_stm != null]
	)

	var sel_fan := menu.select_theme("fantasy")
	var sel_pre := menu.select_theme("prehistoric")
	var sel_stm := menu.select_theme("steampunk")
	await _render_frames(2)
	var stm_pack: Dictionary = menu.theme_registry.get_pack("steampunk")
	var stm_skin: Dictionary = stm_pack.get("ui_skin", {}) as Dictionary
	var stm_ground_v: Variant = stm_skin.get("ground", {})
	var stm_ground := String((stm_ground_v as Dictionary).get("hex", "")) if stm_ground_v is Dictionary else String(stm_ground_v)
	var stm_skin_id := String(sel_stm.get("ui_skin_id", stm_skin.get("id", "")))
	var fan_hash := String(sel_fan.get("registry_hash", ""))
	var pre_hash := String(sel_pre.get("registry_hash", ""))
	var stm_hash := String(sel_stm.get("registry_hash", ""))
	_ok(
		bool(sel_stm.get("ok", false))
		and menu.active_theme_id == "steampunk"
		and launcher.active_theme_id == "steampunk"
		and stm_skin_id == "steampunk_brass"
		and stm_ground == "#181512"
		and stm_hash != "" and stm_hash != fan_hash and stm_hash != pre_hash
		and _is_subtree_upright(menu),
		"Selecting Steampunk updates MainMenu live Victorian Brass preview & forwards theme_id to Launcher",
		"skin=%s ground=%s hash=%s" % [stm_skin_id, stm_ground, stm_hash.substr(0, 12)]
	)
	_digest["three_themes"] = {
		"registered": reg_ids,
		"fantasy_hash": fan_hash,
		"prehistoric_hash": pre_hash,
		"steampunk_hash": stm_hash,
		"steampunk_skin": stm_skin_id,
		"steampunk_ground": stm_ground,
	}

	# ==========================================================================
	# 2. Live Co-op Lobby inside MainMenu (CoopLobbyHud + CoopSessionHost + LoopbackTransport)
	# ==========================================================================
	print("== 2. MainMenu Embedded Co-op Lobby (CoopLobbyHud + Live 2-Peer Lockstep + 0 Orphans)")
	menu.show_screen(MainMenu.SCREEN_TITLE)
	await _render_frames(2)
	var coop_btn := _find_button_named(menu, "CoopButton")
	_ok(coop_btn != null, "MainMenu title screen exposes CoopButton")

	coop_btn.pressed.emit()
	await _render_frames(3)
	var tick_btn := _find_button_named(menu, "CoopTickButton")
	var back_btn := _find_button_named(menu, "CoopBackButton")
	var init_verify := menu.verify_coop_lobby_sync(false)
	var tick_before := int(init_verify.get("coop_tick", 0))
	var init_synced := bool(init_verify.get("synced", false))
	var init_match := bool(init_verify.get("digest_match", false))
	var init_badge := String(init_verify.get("sync_badge", ""))
	var init_invite := String(init_verify.get("invite_code", ""))
	_ok(
		menu.current_screen == MainMenu.SCREEN_COOP
		and menu.coop_lobby_hud != null and menu.coop_lobby_hud.visible
		and menu.coop_host != null and menu.coop_peer != null and menu.coop_transport != null
		and init_synced and init_match and tick_before >= 2
		and init_badge.contains("IN SYNC") and init_invite != ""
		and _is_subtree_upright(menu),
		"CoopButton enters live embedded CoopLobbyHud with 2-peer lockstep IN SYNC",
		"tick=%d badge='%s' invite=%s sha=%s" % [tick_before, init_badge, init_invite, String(init_verify.get("host_digest", "")).substr(0, 12)]
	)

	tick_btn.pressed.emit()
	await _render_frames(2)
	var after_verify := menu.verify_coop_lobby_sync(false)
	var tick_after := int(after_verify.get("coop_tick", 0))
	var after_synced := bool(after_verify.get("synced", false))
	var after_match := bool(after_verify.get("digest_match", false))
	_ok(
		tick_after == tick_before + 1
		and after_synced and after_match
		and String(after_verify.get("host_digest", "")) != String(init_verify.get("host_digest", "")),
		"CoopTickButton advances 2-peer lockstep simulation with bit-identical Host==Peer SHA-256",
		"tick=%d->%d sha=%s" % [tick_before, tick_after, String(after_verify.get("host_digest", "")).substr(0, 12)]
	)

	back_btn.pressed.emit()
	await _render_frames(3)
	await _frames(2)
	var coop_back_orphans := _orphan_count()
	_ok(
		menu.current_screen == MainMenu.SCREEN_TITLE
		and menu.coop_host == null and menu.coop_peer == null and menu.coop_transport == null
		and coop_back_orphans == 0,
		"CoopBackButton returns cleanly to Title, tears down loopback session, leaves 0 orphans",
		"screen=%s orphans=%d" % [menu.current_screen, coop_back_orphans]
	)
	_digest["coop_lobby"] = {
		"tick_before": tick_before,
		"tick_after": tick_after,
		"init_digest": String(init_verify.get("host_digest", "")),
		"after_digest": String(after_verify.get("host_digest", "")),
		"invite_code": init_invite,
		"back_orphans": coop_back_orphans,
	}

	# ==========================================================================
	# 3. Launch Steampunk LivingValley + Live WeatherClimateSim & AtmosphereRig
	# ==========================================================================
	print("== 3. Steampunk LivingValley Launch + Systemic WeatherClimateSim & AtmosphereRig")
	var launch_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": "valley",
		"theme_id": "steampunk",
		"seed": 1,
		"jump_in_year": 2,
		"slot": 0,
		"enable_autosave": false,
	})
	await _frames(6)
	await _render_frames(3)

	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	var legacy_atmo := valley.world.get_node_or_null("ValleyAtmosphere") if (valley != null and valley.world != null) else null
	var legacy_atmo_children := legacy_atmo.get_child_count() if legacy_atmo != null else 0
	var init_cal: Dictionary = orch.calendar_hud.get_snapshot() if (orch != null and orch.calendar_hud != null) else {}
	_ok(
		bool(launch_res.get("ok", false))
		and valley != null and orch != null
		and valley.active_theme_id == "steampunk"
		and valley.session.theme_id == "steampunk"
		and orch.active_theme_id == "steampunk"
		and valley.weather_sim != null and valley.atmosphere_rig != null
		and orch.weather_sim == valley.weather_sim
		and orch.atmosphere_rig == valley.atmosphere_rig
		and valley.session.post_m14 != null
		and legacy_atmo_children == 0
		and String(init_cal.get("weather", "")) != "",
		"Steampunk LivingValley boots with live WeatherClimateSim, AtmosphereRig (0 duplicate env), PostM14Session & CalendarHud weather",
		"theme=%s weather=%s cal='%s'" % [valley.active_theme_id, valley.weather_sim.weather_state, String(init_cal.get("weather", ""))]
	)

	# ==========================================================================
	# 4. Live DevConsole Weather Switching (status / storm / blizzard / clear / auto)
	# ==========================================================================
	print("== 4. Live DevConsole Weather Commands (WeatherClimateSim + AtmosphereRig + CalendarHud)")
	orch.set_dev_console_open(true)
	await _render_frames(1)
	var dc: DevConsole = orch.dev_console

	var r_w_stat := dc.run_command("weather status")
	_ok(
		bool(r_w_stat.get("ok", false)) and (r_w_stat.get("lines", []) as Array).size() >= 2,
		"DevConsole `weather status` reports live biome, temp, wind & AtmosphereRig telemetry",
		String((r_w_stat.get("lines", [""]) as Array)[0])
	)

	var r_w_storm := dc.run_command("weather storm")
	var storm_tel := valley.atmosphere_rig.get_rig_telemetry()
	var storm_pc: Dictionary = storm_tel.get("precip_counts", {}) as Dictionary
	var storm_cal := orch.calendar_hud.get_snapshot()
	_ok(
		bool(r_w_storm.get("ok", false))
		and valley.weather_sim.weather_state == "storm"
		and valley.session.weather_override_state == "storm"
		and int(storm_pc.get("rain", 0)) > 0
		and String(storm_cal.get("ui_tags_text", "")).contains("STORM"),
		"DevConsole `weather storm` updates WeatherClimateSim, AtmosphereRig rain cues & CalendarHud",
		"rain=%d fog=%.4f cal='%s'" % [int(storm_pc.get("rain", 0)), float(storm_tel.get("fog_density", 0.0)), String(storm_cal.get("ui_tags_text", ""))]
	)

	var r_w_bliz := dc.run_command("weather blizzard")
	var bliz_tel := valley.atmosphere_rig.get_rig_telemetry()
	var bliz_pc: Dictionary = bliz_tel.get("precip_counts", {}) as Dictionary
	var bliz_cal := orch.calendar_hud.get_snapshot()
	_ok(
		bool(r_w_bliz.get("ok", false))
		and valley.weather_sim.weather_state == "blizzard"
		and valley.session.weather_override_state == "blizzard"
		and int(bliz_pc.get("snow", 0)) > 0
		and String(bliz_cal.get("ui_tags_text", "")).contains("BLIZZARD"),
		"DevConsole `weather blizzard` updates WeatherClimateSim, AtmosphereRig snow cues & CalendarHud",
		"snow=%d fog=%.4f cal='%s'" % [int(bliz_pc.get("snow", 0)), float(bliz_tel.get("fog_density", 0.0)), String(bliz_cal.get("ui_tags_text", ""))]
	)

	var r_w_clear := dc.run_command("weather clear")
	var clear_tel := valley.atmosphere_rig.get_rig_telemetry()
	var clear_pc: Dictionary = clear_tel.get("precip_counts", {}) as Dictionary
	var clear_cal := orch.calendar_hud.get_snapshot()
	_ok(
		bool(r_w_clear.get("ok", false))
		and valley.weather_sim.weather_state == "clear"
		and int(clear_pc.get("rain", 0)) == 0 and int(clear_pc.get("snow", 0)) == 0
		and float(clear_tel.get("fog_density", 1.0)) < float(storm_tel.get("fog_density", 0.0))
		and String(clear_cal.get("ui_tags_text", "")).contains("CLEAR"),
		"DevConsole `weather clear` clears precipitation cues, lowers fog & updates CalendarHud",
		"fog=%.4f cal='%s'" % [float(clear_tel.get("fog_density", 0.0)), String(clear_cal.get("ui_tags_text", ""))]
	)

	var r_w_auto := dc.run_command("weather auto")
	_ok(
		bool(r_w_auto.get("ok", false))
		and valley.session.weather_override_state == ""
		and (valley.weather_sim.weather_state in WeatherClimateSim.WEATHER_STATES),
		"DevConsole `weather auto` clears manual override and resumes deterministic climate simulation",
		"auto_state=%s" % valley.weather_sim.weather_state
	)

	_digest["weather"] = {
		"storm_rain": int(storm_pc.get("rain", 0)),
		"storm_fog_milli": int(round(float(storm_tel.get("fog_density", 0.0)) * 10000.0)),
		"storm_cal": String(storm_cal.get("weather", "")),
		"blizzard_snow": int(bliz_pc.get("snow", 0)),
		"blizzard_cal": String(bliz_cal.get("weather", "")),
		"clear_fog_milli": int(round(float(clear_tel.get("fog_density", 0.0)) * 10000.0)),
		"clear_cal": String(clear_cal.get("weather", "")),
		"auto_state": valley.weather_sim.weather_state,
	}

	# ==========================================================================
	# 5. Format-3 .rlmsav Persistence (Steampunk + Storm Weather + Legacy Compat)
	# ==========================================================================
	print("== 5. Format-3 .rlmsav Save/Reload (Steampunk + Storm Weather + Legacy Compatibility)")
	dc.run_command("weather storm")
	var save_path := tmp_saves.path_join("world_steampunk_wave2").path_join("wave2_steampunk_storm.rlmsav")
	DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	valley.quick_save_base = save_path
	var sv_res := valley.action_quick_save(true)
	var val_sv := SaveGame.validate_file(save_path)
	var sv_env: Dictionary = val_sv.get("envelope", {}) as Dictionary
	var sv_hdr: Dictionary = sv_env.get("header", {}) as Dictionary
	var sv_trvl_sec: Dictionary = (((sv_env.get("chunks_by_tag", {}) as Dictionary).get("TRVL", {}) as Dictionary).get("decoded_sections", {}) as Dictionary).get(str(SaveGame.SHARED_SECTION), {}) as Dictionary
	var sv_vs: Dictionary = sv_trvl_sec.get("valley_state", {}) as Dictionary
	var sv_ws: Dictionary = sv_vs.get("weather_state", {}) as Dictionary
	_ok(
		bool(sv_res.get("ok", false)) and bool(val_sv.get("ok", false))
		and int(sv_env.get("format_version", 0)) == SaveGame.FORMAT_VERSION
		and String(sv_hdr.get("theme_id", "")) == "steampunk"
		and String(sv_vs.get("theme_id", "")) == "steampunk"
		and String(sv_vs.get("weather_override", "")) == "storm"
		and String(sv_ws.get("weather_state", "")) == "storm",
		"Format-3 .rlmsav persists theme_id='steampunk' and TRVL weather_state='storm' / override='storm'",
		"fmt=%d hdr_theme=%s trvl_override=%s" % [int(sv_env.get("format_version", 0)), String(sv_hdr.get("theme_id", "")), String(sv_vs.get("weather_override", ""))]
	)

	# Mutate live state to fantasy + clear, then reload Steampunk + Storm
	orch.apply_active_theme("fantasy")
	dc.run_command("weather clear")
	var pre_reload_theme := valley.active_theme_id
	var pre_reload_weather := valley.weather_sim.weather_state
	var ld_res := valley.action_quick_load(true)
	await _frames(3)
	await _render_frames(2)
	var rel_tel := valley.atmosphere_rig.get_rig_telemetry()
	var rel_pc: Dictionary = rel_tel.get("precip_counts", {}) as Dictionary
	var rel_cal := orch.calendar_hud.get_snapshot()
	_ok(
		bool(ld_res.get("ok", false))
		and pre_reload_theme == "fantasy" and pre_reload_weather == "clear"
		and valley.active_theme_id == "steampunk"
		and valley.session.theme_id == "steampunk"
		and valley.weather_sim.weather_state == "storm"
		and valley.session.weather_override_state == "storm"
		and int(rel_pc.get("rain", 0)) > 0
		and String(rel_cal.get("ui_tags_text", "")).contains("STORM"),
		"Reloading .rlmsav restores Steampunk theme + Storm weather across ValleySession, AtmosphereRig & CalendarHud",
		"theme=%s weather=%s rain=%d" % [valley.active_theme_id, valley.weather_sim.weather_state, int(rel_pc.get("rain", 0))]
	)

	# Legacy Format-3 backwards compatibility: strip weather_state & weather_override from TRVL
	var raw_bytes := FileAccess.get_file_as_bytes(save_path)
	var rd_leg := SaveGame.read_envelope(raw_bytes)
	var leg_env: Dictionary = rd_leg["envelope"] as Dictionary
	var leg_hdr: Dictionary = (leg_env["header"] as Dictionary).duplicate(true)
	var leg_chunks: Array = []
	for ch_v in leg_env["chunks"]:
		var ch: Dictionary = (ch_v as Dictionary).duplicate(true)
		if String(ch["tag"]) == "END_":
			continue
		if String(ch["tag"]) == "TRVL":
			var dsecs: Dictionary = ch.get("decoded_sections", {}) as Dictionary
			var new_secs: Array = []
			for sk in dsecs.keys():
				var sobj: Dictionary = (dsecs[sk] as Dictionary).duplicate(true)
				if String(sk) == str(SaveGame.SHARED_SECTION) and sobj.has("valley_state"):
					var vs_leg: Dictionary = (sobj["valley_state"] as Dictionary).duplicate(true)
					vs_leg.erase("weather_state")
					vs_leg.erase("weather_override")
					sobj["valley_state"] = vs_leg
				new_secs.append(SaveGame.slot_section(String(sk).to_int(), sobj))
			leg_chunks.append(SaveGame.make_sectioned_chunk("TRVL", new_secs))
		else:
			leg_chunks.append(ch)
	var built_leg := SaveGame.build_envelope(leg_hdr, leg_chunks)
	var legacy_path := legacy_dir.path_join("legacy_no_weather.rlmsav")
	SaveGame.atomic_write(legacy_path, built_leg["bytes"], false, "")
	var leg_load := valley.session.load_valley(legacy_path)
	valley.apply_live_weather_to_scene()
	var leg_ok := bool(leg_load.get("ok", false)) and valley.session.weather_override_state == "" and (valley.weather_sim.weather_state in WeatherClimateSim.WEATHER_STATES)
	var re_stm := valley.action_quick_load(true)
	await _frames(2)
	_ok(
		leg_ok and bool(re_stm.get("ok", false)) and valley.session.weather_override_state == "storm",
		"Legacy Format-3 .rlmsav (without TRVL.weather_state) loads backwards-compatibly & Steampunk+Storm restores cleanly",
		"legacy_ok=%s restored_weather=%s" % [leg_ok, valley.weather_sim.weather_state]
	)

	_digest["save_load"] = {
		"hdr_theme": String(sv_hdr.get("theme_id", "")),
		"trvl_override": String(sv_vs.get("weather_override", "")),
		"reloaded_theme": valley.active_theme_id,
		"reloaded_weather": valley.weather_sim.weather_state,
		"reloaded_rain": int(rel_pc.get("rain", 0)),
		"legacy_ok": leg_ok,
	}

	# ==========================================================================
	# 6. Live DevConsole Post-M14 Chronicle Atlas Commands (Per-Slot Isolated)
	# ==========================================================================
	print("== 6. Live DevConsole Post-M14 Chronicle Atlas (atlas / religion / mind / epoch / vassalage)")
	var r_atlas := dc.run_command("atlas")
	var atlas_d: Dictionary = r_atlas.get("data", {}) as Dictionary
	_ok(
		bool(r_atlas.get("ok", false))
		and int(atlas_d.get("faith_count", 0)) >= 1
		and int(atlas_d.get("myth_count", 0)) >= 1
		and int(atlas_d.get("relic_count", 0)) >= 1
		and int(atlas_d.get("epoch_keyframes", 0)) == 31
		and int(atlas_d.get("vassal_count", 0)) == 4
		and int(atlas_d.get("leaf_split_bp", 0)) == CultureDriftVassalage.BP_TOTAL,
		"DevConsole `atlas` reports all 4 live Post-M14 pillars (Religion, Mind, 300y Epoch, 3-Tier Vassalage)",
		"faiths=%d myths=%d kfs=%d vassals=%d split=%d" % [
			int(atlas_d.get("faith_count", 0)), int(atlas_d.get("myth_count", 0)),
			int(atlas_d.get("epoch_keyframes", 0)), int(atlas_d.get("vassal_count", 0)),
			int(atlas_d.get("leaf_split_bp", 0)),
		]
	)

	var r_rel := dc.run_command("religion")
	var r_rel_myths := dc.run_command("religion myths")
	var r_rel_docs := dc.run_command("religion doctrines")
	var rel_d: Dictionary = r_rel.get("data", {}) as Dictionary
	_ok(
		bool(r_rel.get("ok", false)) and bool(r_rel_myths.get("ok", false)) and bool(r_rel_docs.get("ok", false))
		and int(rel_d.get("faith_count", 0)) >= 1 and int(rel_d.get("myth_count", 0)) >= 1,
		"DevConsole `religion [status|myths|doctrines]` inspects live faiths, 5-axis doctrines & Chronicle myths",
		"hash=%s" % String(rel_d.get("state_hash", "")).substr(0, 12)
	)

	var r_mind := dc.run_command("mind")
	var r_mind_cast := dc.run_command("mind cast calm")
	var mind_d: Dictionary = r_mind.get("data", {}) as Dictionary
	var mcast_d: Dictionary = r_mind_cast.get("data", {}) as Dictionary
	_ok(
		bool(r_mind.get("ok", false)) and bool(r_mind_cast.get("ok", false))
		and (mind_d.get("spells", []) as Array).size() == 5
		and int(mcast_d.get("mental_strain", 0)) > 0,
		"DevConsole `mind` & `mind cast calm` resolve regional legality, 5 spells & deterministic willpower save",
		"law=%s strain=%d" % [String(mind_d.get("law_regime", "")), int(mcast_d.get("mental_strain", 0))]
	)

	var r_ep200 := dc.run_command("epoch 200")
	var r_ep100 := dc.run_command("epoch 100")
	var ep200_d: Dictionary = r_ep200.get("data", {}) as Dictionary
	var ep100_d: Dictionary = r_ep100.get("data", {}) as Dictionary
	var kf200: Dictionary = ep200_d.get("keyframe", {}) as Dictionary
	var kf100: Dictionary = ep100_d.get("keyframe", {}) as Dictionary
	_ok(
		bool(r_ep200.get("ok", false)) and bool(r_ep100.get("ok", false))
		and int(ep200_d.get("year", -1)) == 200
		and int(ep100_d.get("year", -1)) == 100
		and int(ep200_d.get("keyframe_count", 0)) == 31
		and String(kf200.get("canonical_digest", "")) != ""
		and String(kf200.get("canonical_digest", "")) != String(kf100.get("canonical_digest", "")),
		"DevConsole `epoch 200` / `epoch 100` scrubs 300-year KEYF timeline non-destructively",
		"y200_sha=%s y100_sha=%s" % [String(kf200.get("canonical_digest", "")).substr(0, 10), String(kf100.get("canonical_digest", "")).substr(0, 10)]
	)

	var r_vas := dc.run_command("vassalage")
	var r_vas_tx := dc.run_command("vassalage taxes")
	var r_vas_lv := dc.run_command("vassalage levies")
	var vas_d: Dictionary = r_vas.get("data", {}) as Dictionary
	var tx_d: Dictionary = r_vas_tx.get("data", {}) as Dictionary
	var lv_d: Dictionary = r_vas_lv.get("data", {}) as Dictionary
	_ok(
		bool(r_vas.get("ok", false)) and bool(r_vas_tx.get("ok", false)) and bool(r_vas_lv.get("ok", false))
		and bool(vas_d.get("conservation_exact", false))
		and int(tx_d.get("conservation_error", -1)) == 0
		and int(lv_d.get("total_levies", 0)) > 0,
		"DevConsole `vassalage [status|taxes|levies]` verifies 10000 bp split, 0-coin conservation error & levies",
		"gross=%d levies=%d" % [int(tx_d.get("total_gross_income", 0)), int(lv_d.get("total_levies", 0))]
	)

	# Multi-slot isolation check: slot 1 vs slot 0
	orch.set_player_slot(1)
	var r_s1_ep := dc.run_command("epoch 50")
	var r_s1_mind := dc.run_command("mind")
	var s1_mind_slot: Dictionary = ((r_s1_mind.get("data", {}) as Dictionary).get("slot_state", {}) as Dictionary)
	orch.set_player_slot(0)
	var r_s0_ep := dc.run_command("epoch status")
	var r_s0_mind := dc.run_command("mind")
	var s0_mind_slot: Dictionary = ((r_s0_mind.get("data", {}) as Dictionary).get("slot_state", {}) as Dictionary)
	_ok(
		bool(r_s1_ep.get("ok", false)) and int((r_s1_ep.get("data", {}) as Dictionary).get("year", -1)) == 50
		and int(s1_mind_slot.get("cast_count", -1)) == 0
		and int((r_s0_ep.get("data", {}) as Dictionary).get("year", -1)) == 100
		and int(s0_mind_slot.get("cast_count", -1)) == 1,
		"Post-M14 Epoch cursor & Mind Magic slot state are cleanly isolated per player_slot (slot 0 vs slot 1)",
		"slot1_y=50/casts=0 slot0_y=100/casts=1"
	)

	orch.set_dev_console_open(false)
	await _render_frames(2)

	_digest["post_m14_atlas"] = {
		"atlas_state_hash": String(atlas_d.get("state_hash", "")),
		"religion_hash": String(rel_d.get("state_hash", "")),
		"mind_law": String(mind_d.get("law_regime", "")),
		"mind_cast_strain": int(mcast_d.get("mental_strain", 0)),
		"epoch_200_digest": String(kf200.get("canonical_digest", "")),
		"epoch_100_digest": String(kf100.get("canonical_digest", "")),
		"vassal_tax_gross": int(tx_d.get("total_gross_income", 0)),
		"vassal_levies": int(lv_d.get("total_levies", 0)),
	}

	# ==========================================================================
	# 7. Full Multi-Scene Round-Trip (Menu -> Coop -> Menu -> Valley -> Menu -> Hamlet -> Inn -> Menu, 0 Orphans!)
	# ==========================================================================
	print("== 7. Full Round-Trip: Valley (Steampunk, Storm) -> Menu -> Coop -> Menu -> Hamlet -> Inn -> Menu (0 Orphans)")
	var ret_v := launcher.return_to_menu()
	await _render_frames(4)
	await _frames(2)
	var after_valley_orphans := _orphan_count()
	var discovered_steampunk := false
	for sv_item: Dictionary in menu.discovered_saves:
		var ih: Dictionary = sv_item.get("header", {}) as Dictionary
		if String(ih.get("theme_id", "")) == "steampunk":
			discovered_steampunk = true
			break
	_ok(
		bool(ret_v.get("ok", false))
		and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and after_valley_orphans == 0
		and discovered_steampunk,
		"Return from Steampunk Storm LivingValley to MainMenu leaves 0 orphans & discovers Steampunk .rlmsav",
		"orphans=%d saves=%d steampunk_found=%s" % [after_valley_orphans, menu.discovered_saves.size(), discovered_steampunk]
	)

	# Re-open Coop and return to Title
	menu.show_screen(MainMenu.SCREEN_COOP)
	await _render_frames(2)
	var re_coop_ok := menu.coop_host != null and bool(menu.verify_coop_lobby_sync(false).get("synced", false))
	menu.show_screen(MainMenu.SCREEN_TITLE)
	await _render_frames(3)
	await _frames(2)
	var after_re_coop_orphans := _orphan_count()
	_ok(
		re_coop_ok and after_re_coop_orphans == 0,
		"Re-entering Coop Lobby and returning to Title leaves 0 orphan nodes",
		"re_coop_ok=%s orphans=%d" % [re_coop_ok, after_re_coop_orphans]
	)

	# Hamlet round-trip in Steampunk theme
	var h_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": "hamlet",
		"theme_id": "steampunk",
		"slot": 0,
	})
	await _frames(4)
	await _render_frames(3)
	var ret_h := launcher.return_to_menu()
	await _render_frames(4)
	await _frames(2)
	var after_hamlet_orphans := _orphan_count()
	_ok(
		bool(h_res.get("ok", false)) and bool(ret_h.get("ok", false)) and after_hamlet_orphans == 0,
		"Hamlet (Steampunk) launch -> return to MainMenu leaves 0 orphan nodes",
		"orphans=%d" % after_hamlet_orphans
	)

	# Inn round-trip in Steampunk theme
	var i_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": "inn",
		"theme_id": "steampunk",
		"slot": 0,
	})
	await _frames(4)
	await _render_frames(3)
	var ret_i := launcher.return_to_menu()
	await _render_frames(4)
	await _frames(2)
	var after_inn_orphans := _orphan_count()
	_ok(
		bool(i_res.get("ok", false)) and bool(ret_i.get("ok", false)) and after_inn_orphans == 0,
		"Inn (Steampunk) launch -> return to MainMenu leaves 0 orphan nodes",
		"orphans=%d" % after_inn_orphans
	)

	launcher.queue_free()
	await _render_frames(4)
	await _frames(2)
	var final_orphans := _orphan_count()
	_ok(final_orphans == 0, "Full RealmLauncher teardown leaves 0 orphan nodes", "orphans=%d" % final_orphans)

	_digest["roundtrip"] = {
		"after_valley_orphans": after_valley_orphans,
		"discovered_steampunk": discovered_steampunk,
		"after_re_coop_orphans": after_re_coop_orphans,
		"after_hamlet_orphans": after_hamlet_orphans,
		"after_inn_orphans": after_inn_orphans,
		"final_orphans": final_orphans,
	}

	# ==========================================================================
	# 8. Static Hygiene Across All 5 Owned Wave 2 Production Scripts
	# ==========================================================================
	print("== 8. Static Hygiene Across All 5 Wave 2 Production Scripts")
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
	for spath: String in WAVE2_PROD_SCRIPTS:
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

	_ok(raw_hits == 0, "0 raw KEY_*/MOUSE_BUTTON_* tokens across all 5 Wave 2 scripts", "hits=%d" % raw_hits)
	_ok(sing_hits == 0, "0 player singleton patterns across all 5 Wave 2 scripts", "hits=%d" % sing_hits)
	_ok(rng_hits == 0, "0 raw RNG calls across all 5 Wave 2 scripts", "hits=%d" % rng_hits)
	_ok(bin_hits == 0, "0 var_to_bytes/store_var calls across all 5 Wave 2 scripts", "hits=%d" % bin_hits)

	_cleanup_temp_dirs()

	var digest_hex := RealmRng.hash_variant(_digest)
	print("PLAYABLE WAVE 2 WIRING SUITE %s %d/%d" % ["PASS" if _fail == 0 else "FAIL", _pass, _pass + _fail])
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	quit(0 if _fail == 0 else 1)
