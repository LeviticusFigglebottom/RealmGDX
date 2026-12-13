class_name LivingValley
extends Node3D
## Playable Entry Scene for Step 2 & Step 6g — "The Living Valley" ("The Village Remembers").
## 100% canonical game/ modules: DataRoot, GameSession, SaveGame Format-3 (.rlmsav), AutosaveManager,
## CommandOps, ClientPrefsStore, InputBinder, SoundBank, WorldAudioBridge, CaptionStrip,
## WorldHudOrchestrator (10-screen PlayerScreensHost + CalendarHud + NoticeToastBar + OnboardingOverlay
## + DevConsole), ValleySurfaces, SwimController, NeedsSim, DungeonGrammar, M4StructureBuilder,
## QuestDirector, PlayerQuestLog, ChronicleBook, WorldlineView, NoticeFeed, UiSkin.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw input key checks, ZERO raw RNG,
## ZERO var_to_bytes/store_var, and 0-orphan clean teardown on return_to_menu().
##
## CLI automation flags (passed after `--`):
##   --check-boot               Verify Chronicle, ChronicleView, VoxelWorld, MatterSim, TerrainStreamer, VoxelNav (exit 0/1).
##   --test-sweep               Live-player tour across hamlet green -> market board -> tavern -> granary -> road -> dungeon threshold.
##   --nodata / nodata          Negative control: force missing data/ folder (exit 2, 0 SCRIPT ERROR).
##   seed=<int>                 Chronicle world seed (default 1).
##   year=<int>                 Chronicle jump-in year (default 2).
##   seconds=<int>              Minimum sweep soak in sim seconds at 60 Hz (default 30, min 5); tour runs until all 7 waypoints visited.
##   deed=<name>                Optional deed before sweep: none | burn_granary | deliver_grain | kill_bandit_captain.
##   legacy=1                   Negative control: omit collision in sweep (must fail!).

signal return_to_menu_requested

const _DataRoot = preload("res://core/data_root.gd")
const _ProcessPriority = preload("res://core/process_priority.gd")
const _ValleyHUD = preload("res://scenes/valley/valley_hud.gd")
const _ValleyPauseMenu = preload("res://scenes/valley/valley_pause_menu.gd")
const _ValleyPillarHub = preload("res://scenes/valley/valley_pillar_hub.gd")
const _ValleyActivityStations = preload("res://scenes/valley/valley_activity_stations.gd")
const _ValleyRoadEncounters = preload("res://scenes/valley/valley_road_encounters.gd")
const _ValleyWildernessSites = preload("res://scenes/valley/valley_wilderness_sites.gd")
const _ConfigValidator = preload("res://core/config_override_validator.gd")
const SWEEP_HARD_CAP_SECONDS := 90

## Valley-specific shortcut actions registered lazily via OS.find_keycode_from_string()
## whenever not already defined in Godot's InputMap (zero hardcoded key enums).
const _VALLEY_SHORTCUT_SPECS: Array[Dictionary] = [
	{"action": &"valley_chronicle_book", "keys": [{"name": "B"}]},
	{"action": &"valley_worldline", "keys": [
		{"name": "F8"},
		{"name": "W", "shift": true},
		{"name": "W", "ctrl": true},
	]},
	{"action": &"valley_deed_burn", "keys": [{"name": "F1"}]},
	{"action": &"valley_deed_grain", "keys": [{"name": "F2"}]},
	{"action": &"valley_deed_raiders", "keys": [{"name": "F3"}]},
	{"action": &"valley_toggle_dungeon", "keys": [{"name": "F4"}]},
	{"action": &"valley_cycle_hamlet", "keys": [{"name": "F5"}]},
	{"action": &"valley_quick_save", "keys": [{"name": "F6"}]},
]

@export var valley_seed := 1
@export var jump_in_year := 2
@export var local_slot := 0
## Optional quick-save path override (tests / tools); empty = AutosaveManager quick.rlmsav slot.
@export var quick_save_base := ""
## Optional saves root override for AutosaveManager; empty = launcher saves_root or user://saves.
@export var autosave_root := ""
## Optional prefs/keybind storage directory override; empty = launcher prefs_dir or user://.
@export var prefs_dir := ""
## Enable host AutosaveManager rotating ring (disabled automatically in --test-sweep / --check-boot).
@export var enable_autosave := true

var return_to_menu_callback: Callable = Callable()
var session_config: Dictionary = {}
var active_theme_id: String = "fantasy"
var theme_registry: ThemeRegistry = null

var prefs_store: ClientPrefsStore
var input_binder: InputBinder
var config_validator: ConfigOverrideValidator = null
var last_config_validation: Dictionary = {}
var session: ValleySession
var world: ValleyWorld
var pillar_hub: ValleyPillarHub = null
var last_waystone_receipt: Dictionary = {}
var activity_stations: ValleyActivityStations = null
var last_station_receipt: Dictionary = {}
var road_encounters: ValleyRoadEncounters = null
var last_encounter_receipt: Dictionary = {}
var wilderness_sites: ValleyWildernessSites = null
var last_wilderness_receipt: Dictionary = {}
var player_actor: RigActor
var player_ctrl: PlayerController

var sound_bank: SoundBank
var audio_bridge: WorldAudioBridge
var caption_layer: CanvasLayer
var caption_strip: CaptionStrip

var hud: _ValleyHUD
var hud_orchestrator: WorldHudOrchestrator
var pause_menu: _ValleyPauseMenu
var autosave_manager: AutosaveManager
var last_autosave_result: Dictionary = {}
var weather_sim: WeatherClimateSim = null
var atmosphere_rig: AtmosphereRig = null

var _hamlet_idx := 0
var _in_dungeon := false
var _dark_dread_override := false
var _last_near_hearth := false
var _last_deed := "burn_granary"
var _ready_done := false
var _torn_down := false
var _hud_accum := 0.0
var _initial_load_path := ""

var _check_boot := false
var _sweep_mode := false
var _sweep_seconds := 30
var _sweep_deed := "none"
var _control_nodata := false
var _control_legacy := false


func is_automated_mode() -> bool:
	return _check_boot or _sweep_mode


func can_return_to_menu() -> bool:
	return return_to_menu_callback.is_valid() or not get_signal_connection_list(&"return_to_menu_requested").is_empty()


func request_return_to_menu() -> void:
	if return_to_menu_callback.is_valid():
		return_to_menu_callback.call()
	else:
		return_to_menu_requested.emit()


func apply_session_config(cfg: Dictionary) -> void:
	session_config = cfg.duplicate(true)
	if cfg.has("seed") and int(cfg["seed"]) > 0:
		valley_seed = int(cfg["seed"])
	if cfg.has("jump_in_year"):
		jump_in_year = maxi(0, int(cfg["jump_in_year"]))
	if cfg.has("slot") and InputBinder.is_valid_slot(int(cfg["slot"])):
		local_slot = int(cfg["slot"])
	var cfg_saves := String(cfg.get("saves_root", "")).strip_edges()
	if cfg_saves != "":
		autosave_root = cfg_saves
	var cfg_prefs := String(cfg.get("prefs_dir", "")).strip_edges()
	if cfg_prefs != "":
		prefs_dir = cfg_prefs
	var cfg_load := String(cfg.get("save_path", "")).strip_edges()
	if cfg_load != "":
		_initial_load_path = cfg_load
	if cfg.has("enable_autosave"):
		enable_autosave = bool(cfg["enable_autosave"])
	var cfg_theme := String(cfg.get("theme_id", "")).strip_edges().to_lower()
	if cfg_theme != "":
		active_theme_id = cfg_theme
	if cfg.get("theme_registry") is ThemeRegistry:
		theme_registry = cfg["theme_registry"] as ThemeRegistry


func current_camera_label() -> String:
	if player_ctrl != null and player_ctrl.view == &"tp":
		return "3rd Person"
	return "1st Person"


func _parse_cli_args(args: PackedStringArray) -> void:
	for raw: String in args:
		var a := raw.strip_edges()
		if a == "--check-boot" or a == "check-boot":
			_check_boot = true
		elif a == "--test-sweep" or a == "test-sweep":
			_sweep_mode = true
		elif a == "--nodata" or a == "nodata":
			_control_nodata = true
		elif a == "--legacy" or a == "legacy" or a == "legacy=1":
			_control_legacy = true
		elif a.begins_with("seed=") or a.begins_with("--seed="):
			valley_seed = int(a.get_slice("=", 1))
		elif a.begins_with("year=") or a.begins_with("--year="):
			jump_in_year = int(a.get_slice("=", 1))
		elif a.begins_with("seconds=") or a.begins_with("--seconds="):
			_sweep_seconds = maxi(5, int(a.get_slice("=", 1)))
		elif a.begins_with("deed=") or a.begins_with("--deed="):
			_sweep_deed = a.get_slice("=", 1).strip_edges().to_lower()


func _check_startup_prereqs() -> String:
	if _control_nodata:
		_DataRoot.reset(OS.get_executable_path().get_base_dir().path_join("__missing_valley_data__"))
	var data_err := _DataRoot.missing_error()
	if data_err != "":
		return data_err
	for cname: String in ["Chronicle", "ChronicleView", "VoxelWorld", "MatterSim", "TerrainStreamer", "VoxelNav", "VoxelVolume", "VoxelLiquid"]:
		if not ClassDB.class_exists(cname):
			return "REALM Living Valley: native GDExtension class '%s' failed to load (check bin/*.dll)." % cname
	return ""


func _fail_fast(msg: String, exit_code := 2) -> void:
	printerr(msg)
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)
	get_tree().quit(exit_code)


func _ensure_valley_actions() -> void:
	for spec: Dictionary in _VALLEY_SHORTCUT_SPECS:
		var action_id: StringName = spec["action"]
		if InputMap.has_action(action_id):
			continue
		InputMap.add_action(action_id, InputBinder.DEFAULT_DEADZONE)
		var keys: Array = spec.get("keys", [])
		for kd_v: Variant in keys:
			if not (kd_v is Dictionary):
				continue
			var kd: Dictionary = kd_v
			var kc: Key = OS.find_keycode_from_string(String(kd.get("name", "")))
			if kc == 0:
				continue
			var ev := InputEventKey.new()
			ev.keycode = kc
			ev.physical_keycode = kc
			ev.shift_pressed = bool(kd.get("shift", false))
			ev.ctrl_pressed = bool(kd.get("ctrl", false))
			ev.alt_pressed = bool(kd.get("alt", false))
			InputMap.action_add_event(action_id, ev)


func _init_input_and_prefs() -> void:
	if return_to_menu_callback.is_valid():
		var host_obj: Object = return_to_menu_callback.get_object()
		if host_obj != null:
			if autosave_root == "" and host_obj.get("saves_root") is String:
				var hs := String(host_obj.get("saves_root")).strip_edges()
				if hs != "":
					autosave_root = hs
			if prefs_dir == "" and host_obj.get("prefs_dir") is String:
				var hp := String(host_obj.get("prefs_dir")).strip_edges()
				if hp != "":
					prefs_dir = hp
			if prefs_store == null and host_obj.get("prefs_store") is ClientPrefsStore:
				prefs_store = host_obj.get("prefs_store") as ClientPrefsStore
			if input_binder == null and host_obj.get("input_binder") is InputBinder:
				input_binder = host_obj.get("input_binder") as InputBinder

	if not InputBinder.is_valid_slot(local_slot):
		local_slot = 0

	if prefs_store == null:
		prefs_store = ClientPrefsStore.new(true, "", prefs_dir)
		if not is_automated_mode():
			prefs_store.load_slot(local_slot)
			prefs_store.load_host()

	if input_binder == null:
		input_binder = InputBinder.new(true, "", prefs_dir)
		if is_automated_mode():
			input_binder.register_defaults_to_input_map()
		else:
			input_binder.load_slot(local_slot)
			input_binder.sync_from_client_prefs(local_slot, prefs_store)
			input_binder.apply_slot_to_input_map(local_slot)
	else:
		PlayerController._ensure_actions(input_binder, local_slot, false)

	_ensure_valley_actions()

	if config_validator == null:
		config_validator = _ConfigValidator.new(true)
	if prefs_store != null and config_validator != null:
		var slot_prefs_raw := prefs_store.get_slot_prefs(local_slot)
		config_validator.apply_client_prefs(local_slot, slot_prefs_raw, true)


## Authoritatively validates world & client config overrides via Gap #10 ConfigOverrideValidator.
## Clamps out-of-range numbers, restores schema defaults on invalid types/enums, and logs diagnostics.
func validate_runtime_overrides(
	world_overrides: Dictionary = {},
	client_overrides: Dictionary = {},
	slot: int = -1
) -> Dictionary:
	if config_validator == null:
		config_validator = _ConfigValidator.new(true)
	var eff_slot := slot if slot >= 0 else local_slot
	var w_res := config_validator.apply_world_overrides(world_overrides, eff_slot, true)
	var c_res: Dictionary = {}
	if not client_overrides.is_empty():
		c_res = config_validator.apply_client_prefs(eff_slot, client_overrides, true)
	var diag_list: Array = []
	for d_v: Variant in (w_res.get("diagnostics", []) as Array):
		diag_list.append(d_v)
	for d_v2: Variant in (c_res.get("diagnostics", []) as Array):
		diag_list.append(d_v2)
	if not diag_list.is_empty():
		for dg_v: Variant in diag_list:
			if dg_v is Dictionary:
				var dg := dg_v as Dictionary
				var sev := String(dg.get("severity", "info"))
				if sev == "warning" or sev == "error":
					push_warning("REALM ConfigOverrideValidator [%s]: %s (%s)" % [
						String(dg.get("code", "")),
						String(dg.get("key", "")),
						String(dg.get("reason", "")),
					])
	if hud_orchestrator != null and hud_orchestrator.calendar_season_hud != null and is_instance_valid(hud_orchestrator.calendar_season_hud):
		hud_orchestrator.calendar_season_hud.apply_client_prefs(config_validator, eff_slot)
	last_config_validation = {
		"ok": bool(w_res.get("ok", true)) and (c_res.is_empty() or bool(c_res.get("ok", true))),
		"slot": eff_slot,
		"world_result": w_res,
		"client_result": c_res,
		"validated_world_overrides": (w_res.get("validated_overrides", {}) as Dictionary).duplicate(true),
		"diagnostics": diag_list,
		"world_fingerprint": config_validator.compute_world_fingerprint(),
		"slot_fingerprint": config_validator.compute_slot_prefs_fingerprint(eff_slot),
	}
	return last_config_validation


func _effective_saves_root() -> String:
	var s := autosave_root.strip_edges()
	if s != "":
		return s
	return AutosaveManager.DEFAULT_SAVES_ROOT


func _ready() -> void:
	var launched_from_menu := return_to_menu_callback.is_valid() or not session_config.is_empty()
	var args := OS.get_cmdline_user_args()
	if not launched_from_menu:
		_parse_cli_args(args)

	var prereq_err := _check_startup_prereqs()
	if prereq_err != "":
		_fail_fast(prereq_err, 2)
		return

	if _check_boot:
		_run_boot_check()
		return

	_ProcessPriority.raise(args)
	_init_input_and_prefs()

	var raw_world_ov: Dictionary = session_config.get("overrides", {}) as Dictionary if session_config.get("overrides") is Dictionary else {}
	var raw_client_ov: Dictionary = session_config.get("client_prefs", {}) as Dictionary if session_config.get("client_prefs") is Dictionary else {}
	var cfg_val := validate_runtime_overrides(raw_world_ov, raw_client_ov, local_slot)
	var safe_world_ov: Dictionary = cfg_val.get("validated_world_overrides", {}) as Dictionary

	session = ValleySession.new()
	var boot_res := session.boot({
		preset = String(session_config.get("preset", "old_empire")),
		seed = valley_seed,
		jump_in_year = jump_in_year,
		theme_id = active_theme_id,
		config_overrides = safe_world_ov,
		player_slots = [local_slot],
	})
	if not bool(boot_res.get("ok", false)):
		_fail_fast("REALM Living Valley: session boot failed: " + String(boot_res.get("error", "")), 1)
		return

	if _initial_load_path != "" and FileAccess.file_exists(_initial_load_path):
		var init_ld := session.load_valley(_initial_load_path)
		if bool(init_ld.get("ok", false)):
			var loaded_idx := hamlet_index_for(session.active_settlement_id)
			if loaded_idx >= 0:
				_hamlet_idx = loaded_idx
			session.slot_locations[local_slot] = session.active_settlement_id
			active_theme_id = session.theme_id

	weather_sim = session.weather_sim

	if _sweep_mode and _sweep_deed != "none" and _sweep_deed != "":
		session.perform_deed(local_slot, _sweep_deed, {advance_days = 3})

	world = ValleyWorld.new()
	add_child(world)
	world.build_valley(session, _hamlet_idx, {
		build_visuals = DisplayServer.get_name() != "headless",
		enable_streamer = not _sweep_mode or DisplayServer.get_name() != "headless",
		legacy_no_collision = _control_legacy,
		build_dungeon = true,
	})

	pillar_hub = _ValleyPillarHub.new()
	pillar_hub.name = "ValleyPillarHub"
	add_child(pillar_hub)
	pillar_hub.build_waystones(world, DisplayServer.get_name() != "headless")

	activity_stations = _ValleyActivityStations.new(valley_seed)
	activity_stations.name = "ValleyActivityStations"
	add_child(activity_stations)
	activity_stations.build_stations(world, DisplayServer.get_name() != "headless")

	road_encounters = _ValleyRoadEncounters.new(valley_seed)
	road_encounters.name = "ValleyRoadEncounters"
	add_child(road_encounters)
	road_encounters.build_encounters(world, DisplayServer.get_name() != "headless")

	wilderness_sites = _ValleyWildernessSites.new(valley_seed)
	wilderness_sites.name = "ValleyWildernessSites"
	add_child(wilderness_sites)
	wilderness_sites.build_sites(world, DisplayServer.get_name() != "headless")

	_mount_atmosphere_rig()
	_mount_audio_stack()
	_spawn_local_player()
	_mount_autosave()
	_mount_hud_and_pause()
	_bind_activity_stations()
	_bind_road_encounters()
	_bind_wilderness_sites()
	if session != null and session.last_voxel_state_summary.get("road_encounters_state") is Dictionary:
		var init_enc_st: Dictionary = session.last_voxel_state_summary["road_encounters_state"] as Dictionary
		if not init_enc_st.is_empty():
			road_encounters.import_state_dict(init_enc_st)
	if session != null and session.last_voxel_state_summary.get("wilderness_sites_state") is Dictionary:
		var init_wild_st: Dictionary = session.last_voxel_state_summary["wilderness_sites_state"] as Dictionary
		if not init_wild_st.is_empty():
			wilderness_sites.import_state_dict(init_wild_st)
	apply_live_weather_to_scene()

	if _sweep_mode:
		AudioServer.set_bus_mute(0, true)

	_ready_done = true
	if _sweep_mode:
		_run_test_sweep.call_deferred()
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	prepare_for_teardown()


## Clean idempotent teardown hook called both by RealmLauncher.return_to_menu() and _exit_tree().
## Disconnects all audio/HUD/autosave hooks and drains background workers -> 0 orphan nodes / 0 leaks.
func prepare_for_teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	_ready_done = false
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)

	if is_inside_tree() and get_tree() != null and get_tree().paused:
		get_tree().paused = false

	if autosave_manager != null and autosave_manager.autosave_completed.is_connected(_on_autosave_completed):
		autosave_manager.autosave_completed.disconnect(_on_autosave_completed)

	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.detach_all()
	if session != null:
		session.detach_m9_m11_m13_audio()
	if caption_strip != null and is_instance_valid(caption_strip):
		caption_strip.unbind()
		caption_strip.clear_captions()
	if sound_bank != null and is_instance_valid(sound_bank):
		sound_bank.unbridge_all_material_audio()

	if hud_orchestrator != null and is_instance_valid(hud_orchestrator):
		if hud_orchestrator.modal_state_changed.is_connected(_on_orchestrator_modal_state_changed):
			hud_orchestrator.modal_state_changed.disconnect(_on_orchestrator_modal_state_changed)
		if hud_orchestrator.suppression_changed.is_connected(_on_orchestrator_suppression_changed):
			hud_orchestrator.suppression_changed.disconnect(_on_orchestrator_suppression_changed)
		if hud_orchestrator.photo_mode_toggled.is_connected(_on_orchestrator_photo_mode_toggled):
			hud_orchestrator.photo_mode_toggled.disconnect(_on_orchestrator_photo_mode_toggled)
		if hud_orchestrator.screens_host != null and hud_orchestrator.screens_host.map_screen != null:
			hud_orchestrator.screens_host.map_screen.set_travel_callback(Callable())
		hud_orchestrator.prepare_for_teardown()

	if atmosphere_rig != null and is_instance_valid(atmosphere_rig):
		atmosphere_rig.teardown()
		if atmosphere_rig.get_parent() != null:
			atmosphere_rig.get_parent().remove_child(atmosphere_rig)
		atmosphere_rig.free()
	atmosphere_rig = null
	weather_sim = null

	if pause_menu != null and is_instance_valid(pause_menu) and pause_menu.visibility_changed.is_connected(_on_pause_menu_visibility_changed):
		pause_menu.visibility_changed.disconnect(_on_pause_menu_visibility_changed)

	if wilderness_sites != null and is_instance_valid(wilderness_sites):
		if wilderness_sites.site_opened.is_connected(_on_wilderness_site_opened):
			wilderness_sites.site_opened.disconnect(_on_wilderness_site_opened)
		if wilderness_sites.site_closed.is_connected(_on_wilderness_site_closed):
			wilderness_sites.site_closed.disconnect(_on_wilderness_site_closed)
		if wilderness_sites.site_action_executed.is_connected(_on_wilderness_site_action):
			wilderness_sites.site_action_executed.disconnect(_on_wilderness_site_action)
		wilderness_sites.prepare_for_teardown()
		if wilderness_sites.get_parent() != null:
			wilderness_sites.get_parent().remove_child(wilderness_sites)
		wilderness_sites.free()
	wilderness_sites = null
	last_wilderness_receipt.clear()

	if road_encounters != null and is_instance_valid(road_encounters):
		if road_encounters.encounter_opened.is_connected(_on_road_encounter_opened):
			road_encounters.encounter_opened.disconnect(_on_road_encounter_opened)
		if road_encounters.encounter_closed.is_connected(_on_road_encounter_closed):
			road_encounters.encounter_closed.disconnect(_on_road_encounter_closed)
		if road_encounters.encounter_action_executed.is_connected(_on_road_encounter_action):
			road_encounters.encounter_action_executed.disconnect(_on_road_encounter_action)
		road_encounters.prepare_for_teardown()
		if road_encounters.get_parent() != null:
			road_encounters.get_parent().remove_child(road_encounters)
		road_encounters.free()
	road_encounters = null
	last_encounter_receipt.clear()

	if activity_stations != null and is_instance_valid(activity_stations):
		if activity_stations.station_opened.is_connected(_on_activity_station_opened):
			activity_stations.station_opened.disconnect(_on_activity_station_opened)
		if activity_stations.station_closed.is_connected(_on_activity_station_closed):
			activity_stations.station_closed.disconnect(_on_activity_station_closed)
		if activity_stations.station_action_executed.is_connected(_on_activity_station_action):
			activity_stations.station_action_executed.disconnect(_on_activity_station_action)
		activity_stations.clear_stations()
		if activity_stations.get_parent() != null:
			activity_stations.get_parent().remove_child(activity_stations)
		activity_stations.free()
	activity_stations = null
	last_station_receipt.clear()

	if pillar_hub != null and is_instance_valid(pillar_hub):
		pillar_hub.teardown()
		if pillar_hub.get_parent() != null:
			pillar_hub.get_parent().remove_child(pillar_hub)
		pillar_hub.free()
	pillar_hub = null
	config_validator = null
	last_config_validation.clear()
	last_waystone_receipt.clear()

	if world != null and is_instance_valid(world):
		if world.terrain_streamer != null:
			world.terrain_streamer.clear()
		if world.stream_col != null:
			world.stream_col.finish()
		world.session = null

	if session != null and session.swim != null:
		session.swim.water_query = Callable()


func _disable_world_static_atmosphere() -> void:
	if world == null or not is_instance_valid(world):
		return
	var old_env := world.get_node_or_null("ValleyAtmosphere")
	if old_env != null and is_instance_valid(old_env):
		for c in old_env.get_children():
			old_env.remove_child(c)
			c.free()


func _mount_atmosphere_rig() -> void:
	_disable_world_static_atmosphere()
	if session != null:
		weather_sim = session.weather_sim
	if atmosphere_rig == null or not is_instance_valid(atmosphere_rig):
		atmosphere_rig = AtmosphereRig.new()
		atmosphere_rig.name = "AtmosphereRig"
		add_child(atmosphere_rig)
	apply_live_weather_to_scene()


func _current_calendar_weather_extra() -> Dictionary:
	if session != null and session.weather_sim != null:
		return session.weather_sim.to_calendar_extra()
	return {}


## Synchronizes WeatherClimateSim to the live valley biome/dungeon & applies AtmosphereRig + CalendarHud cues.
func apply_live_weather_to_scene(opts: Dictionary = {}) -> Dictionary:
	if session == null:
		return {"ok": false, "error": "session unavailable"}
	weather_sim = session.weather_sim
	var target_biome := "underdeep" if _in_dungeon else (String(world.biome_id) if world != null else session.active_hamlet_biome())
	var snap := session.sync_weather_to_world(target_biome, -1, true)
	weather_sim = session.weather_sim

	var center := Vector3.ZERO
	if player_actor != null and is_instance_valid(player_actor):
		center = player_actor.global_position
	elif world != null and world.anchors.has("green_centre"):
		center = world.world_pos(Vector3(world.anchors.green_centre))

	var base_y := maxf(center.y - 1.2, float(ValleyWorld.GROUND_Y) * ValleyWorld.S - 1.0)
	var rig_opts := {
		"target_center": Vector3(center.x, base_y, center.z),
		"volume_radius": float(opts.get("volume_radius", 18.0)),
		"volume_height": float(opts.get("volume_height", 13.0)),
		"apply_shader_globals": DisplayServer.get_name() != "headless",
		"precip_density_scale": float(opts.get("precip_density_scale", 1.0)),
	}
	for k in opts.keys():
		if not rig_opts.has(k):
			rig_opts[k] = opts[k]

	var tel: Dictionary = {}
	if atmosphere_rig != null and is_instance_valid(atmosphere_rig):
		tel = atmosphere_rig.apply_snapshot(snap, rig_opts)

	var cal_extra := _current_calendar_weather_extra()
	var ac_state: Dictionary = {}
	if hud_orchestrator != null:
		if session.chronicle != null:
			hud_orchestrator.update_calendar_from_chronicle(
				session.chronicle,
				"Hollowbone Barrow" if _in_dungeon else session.settlement_name(),
				cal_extra
			)
		var near_h := false
		if (not _in_dungeon) and player_actor != null and is_instance_valid(player_actor) and world != null:
			var hearth_w := world.world_pos(Vector3(ValleyWorld.SWIM_HEARTH_VOX))
			near_h = player_actor.global_position.distance_to(hearth_w) < 4.5
		_last_near_hearth = near_h
		var ac_preset: StringName = SpatialAcousticsDirector.PRESET_UNDERDEEP_CRYPT if _in_dungeon else (
			SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR if near_h else &""
		)
		var ac_res := hud_orchestrator.sync_soundscape_from_weather(target_biome, ac_preset, near_h, _ready_done)
		ac_state = ac_res.get("state", {}) as Dictionary
		hud_orchestrator.sync_atlas_and_astronomy(hud_orchestrator.is_atlas_open())
	return {
		"ok": true,
		"snapshot": snap,
		"rig_telemetry": tel,
		"calendar_extra": cal_extra,
		"soundscape_state": ac_state,
	}


## Switches live valley weather (`auto` or any of the 9 canonical states) across WeatherClimateSim, AtmosphereRig & CalendarHud.
func set_live_weather(mode_raw: String) -> Dictionary:
	if session == null:
		return {"ok": false, "error": "session unavailable"}
	var res := session.set_weather_mode(mode_raw)
	if not bool(res.get("ok", false)):
		return res
	var applied := apply_live_weather_to_scene()
	res["rig_telemetry"] = applied.get("rig_telemetry", {})
	res["calendar_extra"] = applied.get("calendar_extra", {})
	res["soundscape_state"] = applied.get("soundscape_state", {})
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)
	return res


func _on_orchestrator_weather_changed(_mode: String, _snap: Dictionary) -> void:
	apply_live_weather_to_scene()
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func _mount_audio_stack() -> void:
	sound_bank = SoundBank.new()
	sound_bank.name = "SoundBank"
	add_child(sound_bank)
	sound_bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs_store, local_slot)

	audio_bridge = WorldAudioBridge.new()
	audio_bridge.name = "WorldAudioBridge"
	add_child(audio_bridge)
	audio_bridge.setup(sound_bank, prefs_store, local_slot, valley_seed)

	caption_layer = CanvasLayer.new()
	caption_layer.name = "CaptionLayer"
	caption_layer.layer = 25
	add_child(caption_layer)

	caption_strip = CaptionStrip.new()
	caption_strip.name = "CaptionStrip"
	caption_strip.player_slot = local_slot
	caption_strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption_layer.add_child(caption_strip)

	audio_bridge.attach_caption_strip(caption_strip, local_slot)
	if session != null and session.audio != null:
		audio_bridge.attach_material_audio(session.audio)
	if session != null:
		session.attach_m9_m11_m13_audio(sound_bank, audio_bridge)

	var init_biome := String(world.biome_id) if world != null else "temperate_meadow"
	audio_bridge.set_biome_ambience(init_biome, 0.0 if is_automated_mode() else 1.5)


func _mount_autosave() -> void:
	autosave_manager = AutosaveManager.new(prefs_store, _effective_saves_root(), true)
	autosave_manager.autosave_completed.connect(_on_autosave_completed)


func _mount_hud_and_pause() -> void:
	hud = _ValleyHUD.new()
	hud.name = "ValleyHUD"
	hud.active_slot = local_slot
	add_child(hud)

	hud_orchestrator = WorldHudOrchestrator.new()
	hud_orchestrator.name = "WorldHudOrchestrator"
	hud_orchestrator.player_slot = local_slot
	hud_orchestrator.manage_mouse_mode = false
	add_child(hud_orchestrator)

	# WorldHudOrchestrator owns the single NoticeToastBar (strictly below CalendarHud)
	# while ValleyHUD stacks its Draidor Market Slate cleanly below the top-left Status Card.
	hud.set_external_orchestrator_active(true)

	pause_menu = _ValleyPauseMenu.new()
	pause_menu.name = "ValleyPauseMenu"
	pause_menu.scene = self
	add_child(pause_menu)

	_bind_hud_orchestrator()
	hud_orchestrator.connect_pause_menu(pause_menu)
	if not pause_menu.visibility_changed.is_connected(_on_pause_menu_visibility_changed):
		pause_menu.visibility_changed.connect(_on_pause_menu_visibility_changed)
	hud_orchestrator.modal_state_changed.connect(_on_orchestrator_modal_state_changed)
	hud_orchestrator.suppression_changed.connect(_on_orchestrator_suppression_changed)
	hud_orchestrator.photo_mode_toggled.connect(_on_orchestrator_photo_mode_toggled)

	hud.refresh(session, world, current_camera_label(), _in_dungeon)


func _bind_activity_stations() -> void:
	if activity_stations == null or not is_instance_valid(activity_stations):
		return
	activity_stations.bind_context({
		"world_seed": valley_seed,
		"local_slot": local_slot,
		"session": session,
		"sound_bank": sound_bank,
		"audio_bridge": audio_bridge,
		"caption_strip": caption_strip,
		"hud_orchestrator": hud_orchestrator,
		"skin_id": session.settlement_culture(session.active_settlement_id) if session != null else "hearthfolk",
	})
	if not activity_stations.station_opened.is_connected(_on_activity_station_opened):
		activity_stations.station_opened.connect(_on_activity_station_opened)
	if not activity_stations.station_closed.is_connected(_on_activity_station_closed):
		activity_stations.station_closed.connect(_on_activity_station_closed)
	if not activity_stations.station_action_executed.is_connected(_on_activity_station_action):
		activity_stations.station_action_executed.connect(_on_activity_station_action)
	move_child(activity_stations, -1)


func _bind_road_encounters() -> void:
	if road_encounters == null or not is_instance_valid(road_encounters):
		return
	road_encounters.bind_context({
		"world_seed": valley_seed,
		"local_slot": local_slot,
		"world": world,
		"session": session,
		"item_ledger": session.m9_world.item_ledger if (session != null and session.m9_world != null) else null,
		"sound_bank": sound_bank,
		"audio_bridge": audio_bridge,
		"caption_strip": caption_strip,
		"hud_orchestrator": hud_orchestrator,
		"skin_id": session.settlement_culture(session.active_settlement_id) if session != null else "hearthfolk",
	})
	if not road_encounters.encounter_opened.is_connected(_on_road_encounter_opened):
		road_encounters.encounter_opened.connect(_on_road_encounter_opened)
	if not road_encounters.encounter_closed.is_connected(_on_road_encounter_closed):
		road_encounters.encounter_closed.connect(_on_road_encounter_closed)
	if not road_encounters.encounter_action_executed.is_connected(_on_road_encounter_action):
		road_encounters.encounter_action_executed.connect(_on_road_encounter_action)
	move_child(road_encounters, -1)


func _bind_wilderness_sites() -> void:
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return
	wilderness_sites.bind_context({
		"world_seed": valley_seed,
		"local_slot": local_slot,
		"world": world,
		"session": session,
		"item_ledger": session.m9_world.item_ledger if (session != null and session.m9_world != null) else null,
		"sound_bank": sound_bank,
		"audio_bridge": audio_bridge,
		"caption_strip": caption_strip,
		"hud_orchestrator": hud_orchestrator,
		"skin_id": session.settlement_culture(session.active_settlement_id) if session != null else "hearthfolk",
	})
	if not wilderness_sites.site_opened.is_connected(_on_wilderness_site_opened):
		wilderness_sites.site_opened.connect(_on_wilderness_site_opened)
	if not wilderness_sites.site_closed.is_connected(_on_wilderness_site_closed):
		wilderness_sites.site_closed.connect(_on_wilderness_site_closed)
	if not wilderness_sites.site_action_executed.is_connected(_on_wilderness_site_action):
		wilderness_sites.site_action_executed.connect(_on_wilderness_site_action)
	move_child(wilderness_sites, -1)


func _build_orchestrator_sites() -> Array:
	var out: Array = []
	if session == null or session.valley_map == null:
		return out
	var all_hids: Array[int] = []
	for h: Dictionary in session.valley_map.hamlets:
		all_hids.append(int(h["settlement_id"]))
	for h: Dictionary in session.valley_map.hamlets:
		var sid := int(h["settlement_id"])
		var pos_m: Vector2 = h.get("pos_m", Vector2.ZERO)
		var norm_p := Vector2(
			clampf((pos_m.x + 1000.0) / 2000.0, 0.08, 0.92),
			clampf((pos_m.y + 1000.0) / 2000.0, 0.08, 0.92)
		)
		var neighbors: Array[int] = []
		for other_id: int in all_hids:
			if other_id != sid:
				neighbors.append(other_id)
		out.append({
			"id": sid,
			"name": String(h.get("name", "Hamlet")),
			"kind": "settlement",
			"biome": String(h.get("biome", "temperate_meadow")).replace("_", " ").capitalize(),
			"culture": String(h.get("culture", "hearthfolk")),
			"pos": norm_p,
			"roads": neighbors,
			"population": int(h.get("population", 180)),
			"is_current": (not _in_dungeon) and (sid == session.active_settlement_id),
			"reachable": true,
		})
	for z: Dictionary in session.valley_map.zones:
		var zpos: Vector2 = z.get("pos_m", Vector2.ZERO)
		var znorm := Vector2(
			clampf((zpos.x + 1000.0) / 2000.0, 0.08, 0.92),
			clampf((zpos.y + 1000.0) / 2000.0, 0.08, 0.92)
		)
		var is_dung := String(z.get("kind", "")) == "dungeon"
		out.append({
			"id": 9900 + out.size(),
			"name": String(z.get("name", "Zone")),
			"kind": "dungeon" if is_dung else "landmark",
			"biome": String(z.get("biome", "lakeland")).replace("_", " ").capitalize(),
			"culture": "dark" if is_dung else "hearthfolk",
			"pos": znorm,
			"roads": [session.active_settlement_id],
			"population": 0,
			"is_current": is_dung and _in_dungeon,
			"reachable": true,
			"status": "Flooded Reliquary" if is_dung else "Wild",
		})
	return out


func _build_orchestrator_market_state() -> Dictionary:
	if session == null:
		return {}
	var sid := session.active_settlement_id
	var pb := session.price_board(sid)
	var goods: Array = []
	for r: Dictionary in pb.get("goods", []):
		var gsn := StringName(String(r.get("theme_id", "grain")))
		goods.append({
			"id": String(r.get("theme_id", "grain")),
			"label": String(r.get("label", "Grain")),
			"base_cp": int(ValleySurfaces.BASE_PRICES.get(gsn, 12)),
			"price_cp": int(r.get("shop_buy_cp", 12)),
			"index_ratio": float(r.get("index_ratio", 1.0)),
			"stock": maxi(1, int(round(float(r.get("stock", 20.0)) / 50.0))),
			"cause": String(r.get("band", "fair")),
		})
	return {
		"settlement_id": sid,
		"merchant_id": 3001 + _hamlet_idx,
		"market_name": "%s Market Slate" % session.settlement_name(sid),
		"merchant_name": "%s Factor" % session.settlement_name(sid),
		"culture": session.settlement_culture(sid),
		"licence": "Valley Charter · %s" % session.settlement_name(sid),
		"is_market_day": true,
		"is_fence": false,
		"closed": false,
		"merchant_coin": 420,
		"goods": goods,
	}


func _photo_mode_anchor() -> Dictionary:
	if player_actor != null and is_instance_valid(player_actor):
		var ap := player_actor.global_position
		return {"anchor": ap + Vector3(0.0, 1.35, 0.0), "floor_y": ap.y}
	return {"anchor": Vector3(0.0, 1.8, 0.0), "floor_y": 0.0}


func _player_atlas_grid_coords() -> Vector2i:
	var base_gx := clampi(28 + _hamlet_idx * 4, 4, CartographySim.GRID_W - 5)
	var base_gz := clampi(30 + (_hamlet_idx % 2) * 4, 4, CartographySim.GRID_H - 5)
	if player_actor != null and is_instance_valid(player_actor) and world != null:
		var vp := world.vox(player_actor.global_position)
		var dx := clampi(int(round((vp.x - float(ValleyWorld.NX) * 0.5) / 64.0)), -8, 8)
		var dz := clampi(int(round((vp.z - float(ValleyWorld.NZ) * 0.5) / 64.0)), -8, 8)
		return Vector2i(clampi(base_gx + dx, 1, CartographySim.GRID_W - 2), clampi(base_gz + dz, 1, CartographySim.GRID_H - 2))
	return Vector2i(base_gx, base_gz)


func _build_valley_music_context() -> Dictionary:
	var in_combat := player_actor != null and is_instance_valid(player_actor) \
		and player_actor.fsm != null and player_actor.fsm.is_attack()
	return {
		"in_combat": in_combat,
		"threat": 0.85 if in_combat else (0.45 if _in_dungeon else 0.05),
		"in_dungeon": _in_dungeon,
		"in_dark_place": _dark_dread_override,
		"in_tavern": false,
		"in_settlement": false,
	}


func set_dark_dread_context(enabled: bool) -> void:
	_dark_dread_override = enabled
	if hud_orchestrator != null:
		hud_orchestrator.update_music_context(_build_valley_music_context(), 0.0)


func _on_orchestrator_theme_changed(new_theme_id: String, _pack: Dictionary) -> void:
	active_theme_id = new_theme_id
	if session != null:
		session.set_theme_id(new_theme_id)
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func _on_orchestrator_needs_mode(mode: StringName) -> void:
	if session != null:
		session.set_player_needs_mode(mode)
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func _bind_hud_orchestrator() -> void:
	if hud_orchestrator == null or session == null:
		return
	var sid := session.active_settlement_id
	var sname := session.settlement_name(sid)
	var cult := session.settlement_culture(sid)
	var actor_id := int(session.game_session.slots.person_of(local_slot)) if session.game_session != null else (1001 + local_slot)
	var ctx := {
		"player_slot": local_slot,
		"actor_id": actor_id,
		"game_session": session.game_session,
		"chronicle": session.chronicle,
		"notice_feed": session.notice_feed,
		"quest_log": session.quest_log,
		"command_bus": session.game_session.bus if session.game_session != null else null,
		"prefs_store": prefs_store,
		"input_binder": input_binder,
		"config_validator": config_validator,
		"sound_bank": sound_bank,
		"audio_bridge": audio_bridge,
		"caption_strip": caption_strip,
		"biome_id": "underdeep" if _in_dungeon else (String(world.biome_id) if world != null else session.active_hamlet_biome()),
		"has_hearth": _last_near_hearth,
		"theme_id": active_theme_id,
		"theme_registry": theme_registry,
		"m9_world": session.m9_world,
		"livelihoods": session.livelihoods,
		"m13_session": session.m13_session,
		"weather_sim": session.weather_sim,
		"atmosphere_rig": atmosphere_rig,
		"post_m14": session.post_m14,
		"valley_session": session,
		"weather": String(_current_calendar_weather_extra().get("weather", "")),
		"in_dungeon": _in_dungeon,
		"music_context": _build_valley_music_context(),
		"photo_anchor_provider": Callable(self, &"_photo_mode_anchor"),
		"player_grid_provider": Callable(self, &"_player_atlas_grid_coords"),
		"route_open_map_to_atlas": true,
		"show_atlas_pill": true,
		"show_season_calendar_hud": true,
		"on_theme_changed": Callable(self, &"_on_orchestrator_theme_changed"),
		"on_needs_mode": Callable(self, &"_on_orchestrator_needs_mode"),
		"on_weather_changed": Callable(self, &"_on_orchestrator_weather_changed"),
		"settlement_id": sid,
		"place_name": "Hollowbone Barrow" if _in_dungeon else sname,
		"origin_culture": cult,
		"settlement_culture": cult,
		"is_dark_place": _in_dungeon,
		"is_rot_site": false,
		"sites": _build_orchestrator_sites(),
		"market_state": _build_orchestrator_market_state(),
		"travel_callback": Callable(self, &"_on_map_travel_requested"),
		"opening_hook": "Every deed in %s ripples across prices, rumours, the Chronicle, and the square." % sname,
		"storage_dir": prefs_dir,
		"save_dir": _effective_saves_root(),
		"manage_mouse_mode": false,
	}
	hud_orchestrator.bind_world(ctx)
	if hud_orchestrator.dev_console != null:
		hud_orchestrator.dev_console.register_callback("on_tick", func(_delta: int, new_tick: int) -> void:
			if session != null:
				session.sync_weather_to_world("underdeep" if _in_dungeon else "", new_tick, true)
				apply_live_weather_to_scene()
			if hud_orchestrator != null:
				hud_orchestrator.update_calendar_from_tick(new_tick, "Hollowbone Barrow" if _in_dungeon else session.settlement_name(), _current_calendar_weather_extra())
			if hud != null:
				hud.refresh(session, world, current_camera_label(), _in_dungeon)
		)
		hud_orchestrator.dev_console.register_callback("on_deed", func(sl: int, dk: String, _dctx: Dictionary) -> void:
			if sl == local_slot and hud_orchestrator != null and hud_orchestrator.notice_toast_bar != null:
				hud_orchestrator.notice_toast_bar.poll()
			if world != null and dk != "":
				world.apply_deed_voxel_update(dk)
			if hud != null:
				hud.refresh(session, world, current_camera_label(), _in_dungeon)
		)


func _refresh_orchestrator_context() -> void:
	if hud_orchestrator == null or session == null:
		return
	var sid := session.active_settlement_id
	var sname := "Hollowbone Barrow" if _in_dungeon else session.settlement_name(sid)
	var cult := session.settlement_culture(sid)
	hud_orchestrator.set_culture_context(cult, cult, _in_dungeon, false)
	if session.chronicle != null:
		hud_orchestrator.update_calendar_from_chronicle(session.chronicle, sname, _current_calendar_weather_extra())
	if hud_orchestrator.screens_host != null:
		if hud_orchestrator.screens_host.map_screen != null:
			hud_orchestrator.screens_host.map_screen.set_sites(_build_orchestrator_sites())
		if hud_orchestrator.screens_host.chronicle_screen != null:
			hud_orchestrator.screens_host.chronicle_screen.set_settlement(sid)
		if hud_orchestrator.screens_host.market_screen != null:
			var actor_id := int(session.game_session.slots.person_of(local_slot)) if session.game_session != null else (1001 + local_slot)
			hud_orchestrator.screens_host.market_screen.bind(
				local_slot, null, _build_orchestrator_market_state(),
				session.chronicle, session.notice_feed,
				session.game_session.bus if session.game_session != null else null,
				actor_id, cult, _in_dungeon, false
			)


func _on_map_travel_requested(target_site_id: int) -> void:
	if session == null:
		return
	var idx := hamlet_index_for(target_site_id)
	if idx >= 0 and idx != _hamlet_idx:
		if hud_orchestrator != null:
			hud_orchestrator.close_screens()
		_travel_to_hamlet(idx)
	elif target_site_id >= 9900:
		if hud_orchestrator != null:
			hud_orchestrator.close_screens()
		if not _in_dungeon:
			action_toggle_dungeon()


func _run_boot_check() -> void:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	var v: Object = ch.call(&"view") if ch != null else null
	var vw := VoxelWorld.new()
	var ms := MatterSim.new()
	var ts := TerrainStreamer.new()
	var nav := VoxelNav.new()
	var vol := VoxelVolume.new()
	var liq := VoxelLiquid.new()
	var ok := ch != null and v != null and vw != null and ms != null and ts != null and nav != null and vol != null and liq != null
	print("VALLEY_BOOT_CHECK %s data=%s chronicle=%s view=%s voxel_world=%s matter=%s streamer=%s nav=%s" % [
		"PASS" if ok else "FAIL", _DataRoot.dir(),
		"ok" if ch != null else "missing",
		"ok" if v != null else "missing",
		"ok" if vw != null else "missing",
		"ok" if ms != null else "missing",
		"ok" if ts != null else "missing",
		"ok" if nav != null else "missing",
	])
	get_tree().quit(0 if ok else 1)


func _resolve_valley_surface(actor: RigActor, at: Vector3) -> int:
	if actor != null and actor.in_water:
		return VoxelPalette.Surface.SEEP
	if _in_dungeon:
		return VoxelPalette.Surface.STONE
	if world == null or world.volume == null or world.pal == null:
		return VoxelPalette.Surface.SOIL
	var vp := world.vox(at)
	var vx := clampi(floori(vp.x), 0, ValleyWorld.NX - 1)
	var vz := clampi(floori(vp.z), 0, ValleyWorld.NZ - 1)
	var vy := clampi(floori(vp.y) - 1, 0, ValleyWorld.NY - 1)
	var vid := world.volume.get_voxel(vx, vy, vz)
	if vid == 0 and vy > 0:
		vid = world.volume.get_voxel(vx, vy - 1, vz)
	if vid > 0 and vid < world.pal._entries.size():
		var entry: Array = world.pal._entries[vid]
		if entry.size() > 3:
			return int(entry[3])
	return VoxelPalette.Surface.SOIL


func _spawn_local_player() -> void:
	if player_ctrl != null and is_instance_valid(player_ctrl):
		player_ctrl.queue_free()
	if player_actor != null and is_instance_valid(player_actor):
		if audio_bridge != null and is_instance_valid(audio_bridge):
			audio_bridge.detach_actor(player_actor)
			if session != null and session.swim != null:
				audio_bridge.detach_swim(session.swim)
		if world != null:
			world.remove_player_body(player_actor)
		player_actor.queue_free()

	var sp: Vector3i = world.anchors.spawn_road
	var spawn_w := world.world_pos(Vector3(float(sp.x) + 0.5, float(sp.y) + 0.35, float(sp.z) + 0.5))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.94
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	player_actor = RigWorld.spawn_actor(world, spawn_w, PI, mat, glow, RigParts.villager(), &"", 1001 + local_slot)
	player_actor.slot = local_slot
	world.add_player_body(player_actor)

	player_ctrl = PlayerController.new()
	player_ctrl.cameras = DisplayServer.get_name() != "headless"
	add_child(player_ctrl)
	player_ctrl.attach(player_actor, null, local_slot, {
		"prefs_store": prefs_store,
		"input_binder": input_binder,
	})

	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.attach_actor(player_actor, "humanoid", "flesh", Callable(self, &"_resolve_valley_surface"))
		if session != null and session.swim != null:
			audio_bridge.attach_swim(session.swim, player_actor)

	# Keep HUD orchestrator, pause menu & activity stations at the end of the tree so modal _unhandled_input runs first.
	if hud_orchestrator != null and is_instance_valid(hud_orchestrator):
		move_child(hud_orchestrator, -1)
	if pause_menu != null and is_instance_valid(pause_menu):
		move_child(pause_menu, -1)
	if activity_stations != null and is_instance_valid(activity_stations):
		move_child(activity_stations, -1)
	if road_encounters != null and is_instance_valid(road_encounters):
		move_child(road_encounters, -1)
	if wilderness_sites != null and is_instance_valid(wilderness_sites):
		move_child(wilderness_sites, -1)


func _process(dt: float) -> void:
	if not _ready_done or session == null or world == null:
		return
	if player_actor != null and is_instance_valid(player_actor):
		var sst: Dictionary = session.swim.state_of(local_slot)
		var hearth_w := world.world_pos(Vector3(ValleyWorld.SWIM_HEARTH_VOX))
		var near_h := (not _in_dungeon) and player_actor.global_position.distance_to(hearth_w) < 4.5
		var amb_temp := 8.0 if _in_dungeon else (float(session.weather_sim.ambient_temp_dc) / 10.0 if session.weather_sim != null else 10.0)
		var rain_lvl := 0.0
		if (not _in_dungeon) and session.weather_sim != null and (session.weather_sim.weather_state in ["rain", "storm"]):
			rain_lvl = clampf(float(session.weather_sim.precipitation_bps) / 10000.0, 0.0, 1.0)
		session.needs.tick_slot(local_slot, dt, {
			in_water = bool(sst.get("in_water", false)),
			submersion = float(sst.get("submersion", 0.0)),
			rain = rain_lvl,
			ambient_temp_c = amb_temp,
			near_hearth = near_h,
			hearth_strength = 1.5 if near_h else 0.0,
		})
		if session.player_needs_mode == FullNeedsDiseaseSim.MODE_FULL and session.livelihoods != null:
			session.livelihoods.needs_disease.tick_hours(local_slot, dt / 60.0, {
				"in_water": bool(sst.get("in_water", false)),
				"submersion": float(sst.get("submersion", 0.0)),
				"ambient_temp_c": amb_temp,
				"near_hearth": near_h,
			})
		if near_h != _last_near_hearth:
			_last_near_hearth = near_h
			if hud_orchestrator != null:
				hud_orchestrator.sync_soundscape_from_weather(
					"",
					SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR if near_h else &"",
					near_h,
					true
				)
	world.pump_streamer(1, 2000)
	if not _in_dungeon and road_encounters != null and is_instance_valid(road_encounters) and road_encounters.auto_tick_enabled:
		road_encounters.tick_encounters(dt)

	# Advance host AutosaveManager timer & flush any pending autosave cleanly at tick boundary.
	if autosave_manager != null and enable_autosave and not is_automated_mode() and session.game_session != null:
		var combat_busy := player_actor != null and is_instance_valid(player_actor) \
			and player_actor.fsm != null and player_actor.fsm.is_attack()
		autosave_manager.set_slot_blocked(local_slot, AutosaveManager.BLOCK_COMBAT, combat_busy)
		autosave_manager.tick_timer(dt, session.game_session)
		if autosave_manager.has_pending() and autosave_manager.can_trigger_now():
			autosave_manager.flush_pending(session.game_session, {
				"label": "%s (Autosave)" % session.settlement_name(),
			})

	_hud_accum += dt
	if _hud_accum >= 0.25:
		_hud_accum = 0.0
		if hud != null:
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
		if hud_orchestrator != null and session.chronicle != null:
			hud_orchestrator.update_calendar_from_chronicle(
				session.chronicle,
				"Hollowbone Barrow" if _in_dungeon else session.settlement_name(),
				_current_calendar_weather_extra()
			)
			hud_orchestrator.update_music_context(_build_valley_music_context(), 0.25)
			if hud_orchestrator.acoustics_director != null and is_instance_valid(hud_orchestrator.acoustics_director):
				var was_m := AudioServer.is_bus_mute(0)
				hud_orchestrator.acoustics_director.tick(0.25)
				if was_m or DisplayServer.get_name() == "headless":
					AudioServer.set_bus_mute(0, true)


func toggle_camera_view() -> void:
	if player_ctrl != null:
		player_ctrl.toggle_view()
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


# ================================================================== Modal & Mutual Suppression Sync

func _is_any_modal_open() -> bool:
	var p_open := pause_menu != null and pause_menu.visible
	var h_open := hud != null and hud.is_any_overlay_open()
	var s_open := activity_stations != null and is_instance_valid(activity_stations) and activity_stations.is_modal_open()
	var e_open := is_road_encounter_open()
	var w_open := is_wilderness_site_open()
	var o_open := hud_orchestrator != null and hud_orchestrator.is_any_modal_open()
	return p_open or h_open or s_open or e_open or w_open or o_open


func sync_modal_input_state(recapture_mouse := true) -> void:
	var pause_open := pause_menu != null and pause_menu.visible
	var valley_overlay_open := hud != null and hud.is_any_overlay_open()
	var station_open := activity_stations != null and is_instance_valid(activity_stations) and activity_stations.is_modal_open()
	var encounter_open := is_road_encounter_open()
	var wild_open := is_wilderness_site_open()
	var photo_open := hud_orchestrator != null and hud_orchestrator.is_photo_mode_open()
	var codex_open := hud_orchestrator != null and hud_orchestrator.is_codex_open()
	var notice_open := hud_orchestrator != null and hud_orchestrator.is_notice_board_open()
	var atlas_open := hud_orchestrator != null and hud_orchestrator.is_atlas_open()
	var orch_modal_open := hud_orchestrator != null and (
		hud_orchestrator.is_screens_open() or hud_orchestrator.is_dev_console_open()
		or photo_open or codex_open or notice_open or atlas_open
	)
	var any_modal := pause_open or valley_overlay_open or station_open or encounter_open or wild_open or orch_modal_open

	if hud != null:
		hud.set_suppressed(pause_open or orch_modal_open or station_open or encounter_open or wild_open)

	if hud_orchestrator != null:
		if hud_orchestrator.onboarding_overlay != null:
			hud_orchestrator.onboarding_overlay.set_suppressed_reason(&"valley_overlay", valley_overlay_open or station_open or encounter_open or wild_open)
		if hud_orchestrator.notice_toast_bar != null:
			hud_orchestrator.notice_toast_bar.set_suppressed(valley_overlay_open or hud_orchestrator.is_hud_suppressed())
		if hud_orchestrator.screens_host != null:
			hud_orchestrator.screens_host.input_enabled = (
				(not pause_open) and (not valley_overlay_open) and (not station_open) and (not encounter_open) and (not wild_open)
				and (not hud_orchestrator.is_dev_console_open())
				and (not photo_open) and (not codex_open) and (not notice_open) and (not atlas_open)
			)

	if caption_strip != null:
		caption_strip.set_suppressed(pause_open or photo_open or atlas_open or codex_open or notice_open or station_open or encounter_open or wild_open)

	if player_ctrl != null:
		player_ctrl.input_enabled = not any_modal

	if DisplayServer.get_name() != "headless" and not is_automated_mode():
		if any_modal:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif recapture_mouse:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _close_activity_station_if_open() -> void:
	if activity_stations != null and is_instance_valid(activity_stations) and activity_stations.is_modal_open():
		activity_stations.close_station(false)


func _close_road_encounter_if_open() -> void:
	if road_encounters != null and is_instance_valid(road_encounters) and road_encounters.is_modal_open():
		road_encounters.close_encounter(false)


func _close_wilderness_site_if_open() -> void:
	if wilderness_sites != null and is_instance_valid(wilderness_sites) and wilderness_sites.is_modal_open():
		wilderness_sites.close_site(false)


func _on_pause_menu_visibility_changed() -> void:
	if pause_menu != null and pause_menu.visible:
		_close_activity_station_if_open()
		_close_road_encounter_if_open()
		_close_wilderness_site_if_open()
		sync_modal_input_state(false)


func _on_activity_station_opened(slot_id: int, _station_id: String) -> void:
	if slot_id != local_slot:
		return
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
		if hud_orchestrator.is_photo_mode_open():
			hud_orchestrator.exit_photo_mode()
	sync_modal_input_state(true)


func _on_activity_station_closed(slot_id: int, _station_id: String) -> void:
	if slot_id != local_slot:
		return
	sync_modal_input_state(true)


func _on_activity_station_action(_slot_id: int, _station_id: String, _action_id: String, receipt: Dictionary) -> void:
	last_station_receipt = receipt.duplicate(true)
	if hud != null and bool(receipt.get("ok", false)):
		hud.show_toast(String(receipt.get("notice_line", "Activity Station Updated")))


func _on_road_encounter_opened(slot_id: int, _encounter_id: String) -> void:
	if slot_id != local_slot:
		return
	_close_activity_station_if_open()
	_close_wilderness_site_if_open()
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
		if hud_orchestrator.is_photo_mode_open():
			hud_orchestrator.exit_photo_mode()
	sync_modal_input_state(true)


func _on_road_encounter_closed(slot_id: int, _encounter_id: String) -> void:
	if slot_id != local_slot:
		return
	sync_modal_input_state(true)


func _on_road_encounter_action(_slot_id: int, _encounter_id: String, _action_id: String, receipt: Dictionary) -> void:
	last_encounter_receipt = receipt.duplicate(true)
	if hud != null and bool(receipt.get("ok", false)):
		hud.show_toast(String(receipt.get("notice_line", "Road Encounter Updated")))


func _on_wilderness_site_opened(slot_id: int, _site_id: String) -> void:
	if slot_id != local_slot:
		return
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
		if hud_orchestrator.is_photo_mode_open():
			hud_orchestrator.exit_photo_mode()
	sync_modal_input_state(true)


func _on_wilderness_site_closed(slot_id: int, _site_id: String) -> void:
	if slot_id != local_slot:
		return
	sync_modal_input_state(true)


func _on_wilderness_site_action(_slot_id: int, _site_id: String, _action_id: String, receipt: Dictionary) -> void:
	last_wilderness_receipt = receipt.duplicate(true)
	if hud != null and bool(receipt.get("ok", false)):
		hud.show_toast(String(receipt.get("notice_line", "Wilderness Landmark Updated")))


func _on_orchestrator_modal_state_changed(sl: int, _state: Dictionary) -> void:
	if sl != local_slot:
		return
	if hud_orchestrator != null and (
		hud_orchestrator.is_screens_open() or hud_orchestrator.is_dev_console_open()
		or hud_orchestrator.is_photo_mode_open() or hud_orchestrator.is_codex_open()
		or hud_orchestrator.is_notice_board_open() or hud_orchestrator.is_atlas_open()
	):
		if hud != null and hud.is_any_overlay_open():
			hud.close_all_overlays()
		_close_activity_station_if_open()
		_close_road_encounter_if_open()
		_close_wilderness_site_if_open()
	sync_modal_input_state(true)


func _on_orchestrator_photo_mode_toggled(sl: int, active_now: bool) -> void:
	if sl != local_slot:
		return
	if active_now:
		if hud != null and hud.is_any_overlay_open():
			hud.close_all_overlays()
		_close_activity_station_if_open()
		_close_road_encounter_if_open()
		_close_wilderness_site_if_open()
	sync_modal_input_state(true)


func action_toggle_photo_mode(force_open: Variant = null) -> Dictionary:
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	var res: Dictionary
	if force_open is bool:
		res = hud_orchestrator.enter_photo_mode() if bool(force_open) else hud_orchestrator.exit_photo_mode()
	else:
		res = hud_orchestrator.toggle_photo_mode()
	sync_modal_input_state(true)
	return res


func _on_orchestrator_suppression_changed(sl: int, _suppressed: bool, _reasons: Array[StringName]) -> void:
	if sl != local_slot:
		return
	sync_modal_input_state(true)


func action_open_realm_hub(screen_id: StringName = &"journal") -> bool:
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	if hud_orchestrator == null:
		return false
	var ok := hud_orchestrator.open_screen(screen_id)
	sync_modal_input_state(true)
	return ok


func action_open_codex(chapter_id: String = "", skin_id: String = "") -> Dictionary:
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	var res := hud_orchestrator.open_codex(chapter_id, skin_id)
	sync_modal_input_state(true)
	return res


func action_close_codex() -> Dictionary:
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	var res := hud_orchestrator.close_codex()
	sync_modal_input_state(true)
	return res


func action_open_notice_board(contract_id: int = 0) -> Dictionary:
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	var res := hud_orchestrator.open_notice_board(contract_id)
	sync_modal_input_state(true)
	return res


func action_close_notice_board() -> Dictionary:
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	var res := hud_orchestrator.close_notice_board()
	sync_modal_input_state(true)
	return res


func action_open_atlas() -> Dictionary:
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	var res := hud_orchestrator.open_atlas()
	sync_modal_input_state(true)
	return res


func action_close_atlas() -> Dictionary:
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	var res := hud_orchestrator.close_atlas()
	sync_modal_input_state(true)
	return res


func action_toggle_atlas() -> Dictionary:
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	if hud_orchestrator.is_atlas_open():
		return action_close_atlas()
	return action_open_atlas()


func action_survey_here(gx: int = -1, gz: int = -1) -> Dictionary:
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	return hud_orchestrator.survey_area_for_slot(gx, gz)


func action_toggle_book() -> void:
	if hud == null:
		return
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
	hud.toggle_chronicle_book(session)
	sync_modal_input_state(true)


func action_toggle_worldline() -> void:
	if hud == null:
		return
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
	hud.toggle_worldline(session, _last_deed)
	sync_modal_input_state(true)


func action_toggle_map() -> void:
	if hud == null:
		return
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
	hud.toggle_local_map(session)
	sync_modal_input_state(true)


# ================================================================== Gameplay Actions & Autosave

func _on_autosave_completed(result: Dictionary) -> void:
	last_autosave_result = result.duplicate(false)


func request_valley_autosave(trigger: String, label: String = "", flush_now: bool = true, opts: Dictionary = {}) -> Dictionary:
	if autosave_manager == null or session == null or session.game_session == null or not enable_autosave or is_automated_mode():
		return {"ok": false, "saved": false, "reason": "disabled"}
	var eff_label := label if label != "" else "%s (%s)" % [session.settlement_name(), trigger]
	var req_opts := {
		"session": session.game_session,
		"label": eff_label,
	}
	if opts.has("force"):
		req_opts["force"] = bool(opts["force"])
	if opts.has("now_s"):
		req_opts["now_s"] = float(opts["now_s"])
	var req := autosave_manager.request_autosave(trigger, req_opts)
	if not flush_now or not bool(req.get("queued", false)):
		return req
	return flush_valley_autosave(eff_label, opts)


func flush_valley_autosave(label: String = "", opts: Dictionary = {}) -> Dictionary:
	if autosave_manager == null or session == null or session.game_session == null or not enable_autosave or is_automated_mode():
		return {"ok": false, "saved": false, "reason": "disabled"}
	var fl_opts := opts.duplicate(true)
	if label != "":
		fl_opts["label"] = label
	return autosave_manager.flush_pending(session.game_session, fl_opts)


func _poll_active_notice_bar(now_ms: int = -1) -> int:
	if hud_orchestrator != null and hud_orchestrator.notice_toast_bar != null:
		return hud_orchestrator.notice_toast_bar.poll(now_ms)
	if hud != null:
		return hud.poll_notices(now_ms)
	return 0


func _show_active_arrival_digest(items: Array, settlement_name: String, settlement_culture: String) -> void:
	if hud_orchestrator != null and hud_orchestrator.notice_toast_bar != null:
		hud_orchestrator.notice_toast_bar.show_arrival_digest(items, settlement_name, settlement_culture)
	elif hud != null:
		hud.show_arrival_digest(items, settlement_name, settlement_culture)


func action_perform_deed(deed_kind: String) -> void:
	_last_deed = deed_kind
	var res := session.perform_deed(local_slot, deed_kind, {advance_days = 3})
	if bool(res.get("ok", false)):
		world.apply_deed_voxel_update(deed_kind)
		if deed_kind == "burn_granary" and audio_bridge != null and is_instance_valid(audio_bridge):
			var g_pos := world.world_pos(Vector3(world.anchors.get("granary_yard", Vector3i(576, ValleyWorld.GROUND_Y + 1, 294))))
			audio_bridge.on_fire_event(&"ignite", g_pos, local_slot)
		_poll_active_notice_bar(int(session.chronicle.call(&"get_tick")) * 1000)
		_refresh_orchestrator_context()
		if hud_orchestrator != null and hud_orchestrator.onboarding_overlay != null:
			hud_orchestrator.onboarding_overlay.record_action(local_slot, "submit_deed")
		if hud != null:
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
			hud.show_toast("Deed Applied: %s — Prices, Chronicle, Map & Voxels updated!" % deed_kind.replace("_", " ").capitalize())
		if deed_kind != "none":
			request_valley_autosave(AutosaveManager.TRIGGER_DEED_MAJOR, "Deed: %s @ %s" % [deed_kind, session.settlement_name()], false)
	elif hud != null:
		hud.show_toast("Deed skipped: " + String(res.get("error", "")))


func action_toggle_dungeon() -> void:
	if player_actor == null or world == null:
		return
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	_in_dungeon = not _in_dungeon
	if _in_dungeon:
		world.teleport_player(player_actor, world.dungeon_entrance_world())
		if audio_bridge != null and is_instance_valid(audio_bridge):
			audio_bridge.set_biome_ambience("dungeon", 0.0 if is_automated_mode() else 1.0)
		if caption_strip != null and is_instance_valid(caption_strip):
			caption_strip.set_dark_override(true, false)
		apply_live_weather_to_scene()
		_refresh_orchestrator_context()
		if hud_orchestrator != null:
			hud_orchestrator.update_music_context(_build_valley_music_context(), 0.0)
			hud_orchestrator.set_music_mood(AdaptiveMusicDirector.STATE_DUNGEON_TENSION, 0.0 if is_automated_mode() else 1.2, "valley_dungeon_enter", false)
		if hud != null:
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
			hud.show_toast("Entered Hollowbone Barrow (Flooded Reliquary Dungeon)")
		request_valley_autosave(AutosaveManager.TRIGGER_DUNGEON_ENTRY, "Entered Hollowbone Barrow", true)
	else:
		var p := world.world_pos(Vector3(world.anchors.dungeon_portal))
		world.teleport_player(player_actor, p + Vector3(-1.5, 0.3, 0.0))
		if audio_bridge != null and is_instance_valid(audio_bridge):
			audio_bridge.set_biome_ambience(String(world.biome_id), 0.0 if is_automated_mode() else 1.0)
		if caption_strip != null and is_instance_valid(caption_strip):
			caption_strip.set_dark_override(false, false)
		apply_live_weather_to_scene()
		_refresh_orchestrator_context()
		if hud_orchestrator != null:
			hud_orchestrator.update_music_context(_build_valley_music_context(), 0.0)
			hud_orchestrator.set_music_mood(AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL, 0.0 if is_automated_mode() else 1.2, "valley_dungeon_exit", false)
		if hud != null:
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
			hud.show_toast("Returned to %s Valley Hamlet" % session.settlement_name())


func _travel_to_hamlet(next_idx: int) -> void:
	_hamlet_idx = clampi(next_idx, 0, session.valley_map.hamlets.size() - 1)
	var h: Dictionary = session.valley_map.hamlets[_hamlet_idx]
	session.active_settlement_id = int(h["settlement_id"])
	var arrival_items := session.arrive_at_settlement(local_slot, session.active_settlement_id)
	session.sync_all()
	_rebuild_world_for_hamlet(_hamlet_idx)
	if not arrival_items.is_empty():
		_show_active_arrival_digest(arrival_items, String(h["name"]), String(h.get("culture", "hearthfolk")))
	if hud != null:
		hud.show_toast("Travelled to %s (%s)" % [String(h["name"]), String(h["biome"])])
	request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, "Travelled to %s" % String(h["name"]), true)


func action_cycle_hamlet() -> void:
	var next_idx := (_hamlet_idx + 1) % session.valley_map.hamlets.size()
	_travel_to_hamlet(next_idx)


func _rebuild_world_for_hamlet(idx: int) -> void:
	_hamlet_idx = idx
	_in_dungeon = false
	world.build_valley(session, _hamlet_idx, {
		build_visuals = DisplayServer.get_name() != "headless",
		enable_streamer = true,
		build_dungeon = true,
	})
	_spawn_local_player()
	if pillar_hub != null and is_instance_valid(pillar_hub):
		pillar_hub.build_waystones(world, DisplayServer.get_name() != "headless")
	if activity_stations != null and is_instance_valid(activity_stations):
		activity_stations.close_station(false)
		activity_stations.build_stations(world, DisplayServer.get_name() != "headless")
		_bind_activity_stations()
	if road_encounters != null and is_instance_valid(road_encounters):
		road_encounters.close_encounter(false)
		road_encounters.build_encounters(world, DisplayServer.get_name() != "headless")
		_bind_road_encounters()
	if wilderness_sites != null and is_instance_valid(wilderness_sites):
		wilderness_sites.close_site(false)
		wilderness_sites.build_sites(world, DisplayServer.get_name() != "headless")
		_bind_wilderness_sites()
	_disable_world_static_atmosphere()
	apply_live_weather_to_scene()
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.set_biome_ambience(String(world.biome_id), 0.0 if is_automated_mode() else 1.2)
	if caption_strip != null and is_instance_valid(caption_strip):
		caption_strip.set_dark_override(false, false)
	_refresh_orchestrator_context()
	if hud_orchestrator != null:
		hud_orchestrator.update_music_context(_build_valley_music_context(), 0.0)
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func hamlet_index_for(settlement_id: int) -> int:
	for i in session.valley_map.hamlets.size():
		if int(session.valley_map.hamlets[i]["settlement_id"]) == settlement_id:
			return i
	return -1


func action_rest_tavern() -> Dictionary:
	if session == null:
		return {"ok": false}
	session.surfaces.submit(local_slot, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	session.surfaces.submit(local_slot, &"rest", {kind = &"sleep", hours = 8})
	session.surfaces.flush()
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)
		hud.show_toast("Rented Tavern Room & Rested 8h — Warm, Dry & Restored!")
	return request_valley_autosave(AutosaveManager.TRIGGER_SLEEP, "%s — Tavern Rest" % session.settlement_name(), true)


func action_interact_waystone(ws_id: String, open_codex_overlay: bool = true) -> Dictionary:
	if pillar_hub == null or not is_instance_valid(pillar_hub):
		return {"ok": false, "error": "ValleyPillarHub unavailable"}
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	_close_activity_station_if_open()
	_close_road_encounter_if_open()
	_close_wilderness_site_if_open()
	var res := pillar_hub.interact_waystone(ws_id, local_slot, hud_orchestrator, session, audio_bridge, open_codex_overlay)
	last_waystone_receipt = res.duplicate(true)
	if bool(res.get("ok", false)) and hud != null:
		hud.show_toast(String(res.get("status_line", "Inspected Waystone")))
	sync_modal_input_state(true)
	return res


func action_open_activity_station(station_id: String, slot_override: int = -1) -> Dictionary:
	if activity_stations == null or not is_instance_valid(activity_stations):
		return {"ok": false, "error": "ValleyActivityStations unavailable"}
	var eff_slot := local_slot if slot_override < 0 else slot_override
	var res := activity_stations.open_station(station_id, eff_slot)
	sync_modal_input_state(true)
	return res


func action_close_activity_station(play_foley: bool = false) -> Dictionary:
	if activity_stations == null or not is_instance_valid(activity_stations):
		return {"ok": true, "was_open": false}
	var res := activity_stations.close_station(play_foley)
	sync_modal_input_state(true)
	return res


func action_open_road_encounter(encounter_id: String, slot_id: int = -1) -> Dictionary:
	if road_encounters == null or not is_instance_valid(road_encounters):
		return {"ok": false, "error": "ValleyRoadEncounters unavailable"}
	var eff_slot := local_slot if slot_id < 0 else slot_id
	var res := road_encounters.open_encounter(encounter_id, eff_slot)
	sync_modal_input_state(true)
	return res


func action_close_road_encounter(play_foley: bool = false) -> Dictionary:
	if road_encounters == null or not is_instance_valid(road_encounters):
		return {"ok": true, "was_open": false}
	var res := road_encounters.close_encounter(play_foley)
	sync_modal_input_state(true)
	return res


func is_road_encounter_open() -> bool:
	return road_encounters != null and is_instance_valid(road_encounters) and road_encounters.is_modal_open()


func get_road_encounter_positions() -> Dictionary:
	if road_encounters == null or not is_instance_valid(road_encounters):
		return {}
	return road_encounters.get_encounter_positions()


func export_road_encounters_state() -> Dictionary:
	if road_encounters == null or not is_instance_valid(road_encounters):
		return {}
	return road_encounters.export_state_dict()


func import_road_encounters_state(state: Dictionary) -> bool:
	if road_encounters == null or not is_instance_valid(road_encounters):
		return false
	return road_encounters.import_state_dict(state)


func action_open_wilderness_site(site_id: String, slot_id: int = -1) -> Dictionary:
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return {"ok": false, "error": "ValleyWildernessSites unavailable"}
	var eff_slot := local_slot if slot_id < 0 else slot_id
	var res := wilderness_sites.open_site(site_id, eff_slot)
	sync_modal_input_state(true)
	return res


func action_close_wilderness_site(play_foley: bool = false) -> Dictionary:
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return {"ok": true, "was_open": false}
	var res := wilderness_sites.close_site(play_foley)
	sync_modal_input_state(true)
	return res


func is_wilderness_site_open() -> bool:
	return wilderness_sites != null and is_instance_valid(wilderness_sites) and wilderness_sites.is_modal_open()


func get_wilderness_site_positions() -> Dictionary:
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return {}
	return wilderness_sites.get_site_positions()


func export_wilderness_sites_state() -> Dictionary:
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return {}
	return wilderness_sites.export_state_dict()


func import_wilderness_sites_state(state: Dictionary) -> bool:
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return false
	return wilderness_sites.import_state_dict(state)


func action_toggle_season_almanac(force_state: Variant = null) -> Dictionary:
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	return hud_orchestrator.toggle_season_almanac(force_state)


func action_context_interact() -> void:
	if player_actor == null or world == null:
		return
	var pos := player_actor.global_position
	if not _in_dungeon:
		var near_ws: Dictionary = pillar_hub.find_nearest_waystone(pos) if (pillar_hub != null and is_instance_valid(pillar_hub)) else {}
		var near_st: Dictionary = activity_stations.find_nearest_station(pos) if (activity_stations != null and is_instance_valid(activity_stations)) else {}
		var near_enc: Dictionary = road_encounters.find_nearest_encounter(pos, ValleyRoadEncounters.INTERACT_RADIUS_M) if (road_encounters != null and is_instance_valid(road_encounters)) else {}
		var near_wild: Dictionary = wilderness_sites.find_nearest_site(pos, ValleyWildernessSites.INTERACT_RADIUS_M) if (wilderness_sites != null and is_instance_valid(wilderness_sites)) else {}
		var best_kind := ""
		var best_id := ""
		var best_dist := 9999.0
		if not near_st.is_empty():
			var d_st := float(near_st.get("distance_m", 999.0))
			if d_st < best_dist:
				best_dist = d_st
				best_kind = "station"
				best_id = String(near_st["id"])
		if not near_ws.is_empty():
			var d_ws := float(near_ws.get("distance_m", 999.0))
			if d_ws < best_dist:
				best_dist = d_ws
				best_kind = "waystone"
				best_id = String(near_ws["id"])
		if not near_enc.is_empty():
			var d_enc := float(near_enc.get("distance_m", 999.0))
			if d_enc < best_dist:
				best_dist = d_enc
				best_kind = "road_encounter"
				best_id = String(near_enc["id"])
		if not near_wild.is_empty():
			var d_wild := float(near_wild.get("distance_m", 999.0))
			if d_wild < best_dist:
				best_dist = d_wild
				best_kind = "wilderness_site"
				best_id = String(near_wild["id"])
		if best_kind == "station":
			action_open_activity_station(best_id)
			return
		if best_kind == "waystone":
			action_interact_waystone(best_id, true)
			return
		if best_kind == "road_encounter":
			action_open_road_encounter(best_id)
			return
		if best_kind == "wilderness_site":
			action_open_wilderness_site(best_id)
			return
	var tavern_w := world.world_pos(Vector3(world.anchors.tavern_door))
	var smithy_w := world.world_pos(Vector3(world.anchors.smithy_yard))
	var portal_w := world.world_pos(Vector3(world.anchors.dungeon_portal))
	if pos.distance_to(portal_w) < 6.0 or _in_dungeon:
		action_toggle_dungeon()
	elif pos.distance_to(tavern_w) < 8.0:
		action_rest_tavern()
	elif pos.distance_to(smithy_w) < 8.0:
		session.surfaces.submit(local_slot, &"day_labour", {workplace = &"smithy"})
		session.surfaces.flush()
		if hud_orchestrator != null:
			hud_orchestrator.play_ui_foley(&"coin_clink")
		if hud != null:
			hud.show_toast("Worked a Smithy Shift (+24 cp, tools_weapons supplied to market)")
	else:
		session.surfaces.submit(local_slot, &"buy", {source = &"market", good = &"grain", qty = 1})
		session.surfaces.flush()
		if hud_orchestrator != null:
			hud_orchestrator.play_ui_foley(&"coin_clink")
		if hud != null:
			hud.show_toast("Bought 1 Grain at live Chronicle price (%d cp)" % session.surfaces.buy_price(&"grain"))


func quick_save_path() -> String:
	if quick_save_base != "":
		return ValleySession.normalize_save_path(quick_save_base)
	if autosave_manager != null and session != null and session.game_session != null:
		var qm := autosave_manager.quicksave_slot_path(session.game_session.world_id)
		if bool(qm.get("ok", false)):
			return String(qm["path"])
	return ProjectSettings.globalize_path("user://realm_valley_quicksave.rlmsav")


func action_quick_save(quiet := false) -> Dictionary:
	if session != null and session.game_session != null and AutosaveManager.is_ironman_session(session.game_session):
		var err_res := {"ok": false, "code": "ironman", "error": "quicksave is disabled in ironman mode"}
		if hud != null:
			hud.show_toast("Quick Save disabled in Ironman mode")
		return err_res
	var save_summary := session.last_voxel_state_summary.duplicate(true)
	if road_encounters != null and is_instance_valid(road_encounters):
		save_summary["road_encounters_state"] = road_encounters.export_state_dict()
	if wilderness_sites != null and is_instance_valid(wilderness_sites):
		save_summary["wilderness_sites_state"] = wilderness_sites.export_state_dict()
	var res := session.save_valley(quick_save_path(), save_summary, {save_kind = SaveGame.SAVE_KIND_QUICK})
	if not bool(res.get("ok", false)) and not quiet:
		push_warning("REALM Living Valley: quick save failed: " + String(res.get("error", "")))
	if hud != null:
		hud.show_toast("Quick Saved (.rlmsav v%d, hash %s)" % [
			int(res.get("format_version", 3)),
			String(res.get("chronicle_state_hash", "")).substr(0, 12),
		] if bool(res.get("ok", false)) else "Save failed: " + String(res.get("error", "")))
	return res


func action_quick_load(quiet := false) -> Dictionary:
	var res := session.load_valley(quick_save_path())
	if bool(res.get("ok", false)):
		var idx := hamlet_index_for(session.active_settlement_id)
		if idx < 0:
			idx = clampi(_hamlet_idx, 0, session.valley_map.hamlets.size() - 1)
			session.active_settlement_id = int(session.valley_map.hamlets[idx]["settlement_id"])
		session.slot_locations[local_slot] = session.active_settlement_id
		active_theme_id = session.theme_id
		weather_sim = session.weather_sim
		var reload_ov: Dictionary = session.game_session.config_overrides if (session.game_session != null and session.game_session.config_overrides is Dictionary) else {}
		var reload_prefs: Dictionary = prefs_store.get_slot_prefs(local_slot) if prefs_store != null else {}
		validate_runtime_overrides(reload_ov, reload_prefs, local_slot)
		if hud != null:
			hud.bind_notice_feed(session.notice_feed, local_slot)
		var loaded_enc_state: Variant = session.last_voxel_state_summary.get("road_encounters_state", null)
		var loaded_wild_state: Variant = session.last_voxel_state_summary.get("wilderness_sites_state", null)
		_rebuild_world_for_hamlet(idx)
		if loaded_enc_state is Dictionary and not (loaded_enc_state as Dictionary).is_empty() and road_encounters != null and is_instance_valid(road_encounters):
			road_encounters.import_state_dict(loaded_enc_state as Dictionary)
		if loaded_wild_state is Dictionary and not (loaded_wild_state as Dictionary).is_empty() and wilderness_sites != null and is_instance_valid(wilderness_sites):
			wilderness_sites.import_state_dict(loaded_wild_state as Dictionary)
		_bind_hud_orchestrator()
		apply_live_weather_to_scene()
		if hud != null:
			hud.show_toast("Loaded (.rlmsav v%d, hash %s)" % [
				int(res.get("format_version", 3)),
				String(res.get("chronicle_state_hash", "")).substr(0, 12),
			])
	else:
		if not quiet:
			push_warning("REALM Living Valley: quick load failed: " + String(res.get("error", "")))
		if hud != null:
			hud.show_toast("Load failed: " + String(res.get("error", "")))
	return res


static func _action_pressed(event: InputEvent, action_id: StringName, exact_match := false) -> bool:
	return InputMap.has_action(action_id) and event.is_action_pressed(action_id, false, exact_match)


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_done or is_automated_mode():
		return
	if pause_menu != null and pause_menu.visible:
		return
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		return
	if is_wilderness_site_open():
		if _action_pressed(event, &"menu_back") or _action_pressed(event, &"pause") or _action_pressed(event, &"ui_cancel"):
			action_close_wilderness_site(true)
			get_viewport().set_input_as_handled()
		return
	if is_road_encounter_open():
		if _action_pressed(event, &"menu_back") or _action_pressed(event, &"pause") or _action_pressed(event, &"ui_cancel"):
			action_close_road_encounter(true)
			get_viewport().set_input_as_handled()
		return
	if activity_stations != null and is_instance_valid(activity_stations) and activity_stations.is_modal_open():
		if _action_pressed(event, &"menu_back") or _action_pressed(event, &"pause"):
			action_close_activity_station(true)
			get_viewport().set_input_as_handled()
		return

	if _action_pressed(event, &"valley_chronicle_book"):
		action_toggle_book()
		get_viewport().set_input_as_handled()
		return
	if _action_pressed(event, &"valley_worldline", true):
		action_toggle_worldline()
		get_viewport().set_input_as_handled()
		return

	if hud != null and hud.is_any_overlay_open():
		if hud_orchestrator == null and _action_pressed(event, &"open_map"):
			action_toggle_map()
			get_viewport().set_input_as_handled()
		return

	if hud_orchestrator == null and _action_pressed(event, &"open_map"):
		action_toggle_map()
	elif _action_pressed(event, &"interact"):
		action_context_interact()
	elif _action_pressed(event, &"valley_deed_burn"):
		action_perform_deed("burn_granary")
	elif _action_pressed(event, &"valley_deed_grain"):
		action_perform_deed("deliver_grain")
	elif _action_pressed(event, &"valley_deed_raiders"):
		action_perform_deed("kill_bandit_captain")
	elif _action_pressed(event, &"valley_toggle_dungeon"):
		action_toggle_dungeon()
	elif _action_pressed(event, &"valley_cycle_hamlet"):
		action_cycle_hamlet()
	elif _action_pressed(event, &"valley_quick_save") or _action_pressed(event, &"quick_save"):
		action_quick_save()
	elif _action_pressed(event, &"quick_load"):
		action_quick_load()
	elif _action_pressed(event, &"debug_toggle_hints"):
		if hud != null:
			hud.show_hints = not hud.show_hints
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
	else:
		return
	get_viewport().set_input_as_handled()


# ================================================================== Automated `--test-sweep` Tour

func _run_test_sweep() -> void:
	for _s in 6:
		await get_tree().physics_frame

	var waypoints: Array[Dictionary] = [
		{name = "green_centre", pos = world.world_pos(Vector3(world.anchors.green_centre))},
		{name = "market_board", pos = world.world_pos(Vector3(world.anchors.market_board))},
		{name = "tavern_door", pos = world.world_pos(Vector3(world.anchors.tavern_door))},
		{name = "granary_yard", pos = world.world_pos(Vector3(world.anchors.granary_yard))},
		{name = "caravan_road", pos = world.world_pos(Vector3(484.0, float(ValleyWorld.GROUND_Y + 1), 384.0))},
		{name = "east_lane_south", pos = world.world_pos(Vector3(484.0, float(ValleyWorld.GROUND_Y + 1), 664.0))},
		{name = "dungeon_portal", pos = world.world_pos(Vector3(world.anchors.dungeon_portal))},
	]

	var total_frames := _sweep_seconds * 60
	var hard_cap_frames := maxi(total_frames, SWEEP_HARD_CAP_SECONDS * 60)
	var falls := 0
	var uncovered := 0
	var nan_pos := 0
	var wp_i := 0
	var visited: Array[String] = []
	var space := world.get_world_3d().direct_space_state
	var dist_m := 0.0
	var prev_pos := player_actor.global_position

	var f := 0
	while f < total_frames or (wp_i < waypoints.size() and f < hard_cap_frames):
		f += 1
		var pos := player_actor.global_position
		if not pos.is_finite():
			nan_pos += 1
		else:
			var step_d := Vector2(pos.x - prev_pos.x, pos.z - prev_pos.z).length()
			if step_d < 4.0:
				dist_m += step_d
			prev_pos = pos
			if world.out_of_world(pos) != "" or pos.y < world.kill_y:
				falls += 1
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(pos.x, pos.y + 1.5, pos.z), Vector3(pos.x, world.kill_y - 4.0, pos.z), 1))
			if hit.is_empty():
				uncovered += 1

		if wp_i < waypoints.size() and pos.is_finite():
			var tgt: Vector3 = waypoints[wp_i]["pos"]
			var to := Vector2(tgt.x - pos.x, tgt.z - pos.z)
			if to.length() < 1.35:
				visited.append(String(waypoints[wp_i]["name"]))
				wp_i += 1
			else:
				var dir := to.normalized()
				var yaw := atan2(dir.x, dir.y)
				player_actor.command(&"move", {dir = Vector3(dir.x, 0.0, dir.y), speed = 5.4, sprint = true, yaw = yaw})
		else:
			player_actor.command(&"move", {dir = Vector3.ZERO, speed = 0.0, sprint = false, yaw = player_actor.face_yaw})
		await get_tree().physics_frame

	var pass_ok := falls == 0 and world.respawns == 0 and uncovered == 0 and nan_pos == 0 and visited.size() == waypoints.size()
	print("VALLEY_SWEEP %s deed=%s visited=%d/%d dist_m=%.1f falls=%d respawns=%d uncovered=%d nan=%d frames=%d hash=%s" % [
		"PASS" if pass_ok else "FAIL", _sweep_deed, visited.size(), waypoints.size(), dist_m,
		falls, world.respawns, uncovered, nan_pos, f, String(session.chronicle.call(&"state_hash")).substr(0, 12),
	])
	get_tree().quit(0 if pass_ok else 1)
