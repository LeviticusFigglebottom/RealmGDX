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

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const OldDeeds := preload("res://people/old_deeds.gd")
const _DataRoot = preload("res://core/data_root.gd")
const LandOf := preload("res://world/region/land_of.gd")
const _ProcessPriority = preload("res://core/process_priority.gd")
const _ValleyHUD = preload("res://scenes/valley/valley_hud.gd")
const _ValleyPauseMenu = preload("res://scenes/valley/valley_pause_menu.gd")
const _TownName = preload("res://scenes/valley/town_name.gd")
const _ValleyPillarHub = preload("res://scenes/valley/valley_pillar_hub.gd")
const _ValleyActivityStations = preload("res://scenes/valley/valley_activity_stations.gd")
const _ValleyRoadEncounters = preload("res://scenes/valley/valley_road_encounters.gd")
const _ValleyWildernessSites = preload("res://scenes/valley/valley_wilderness_sites.gd")
const _ValleyCombatEncounters = preload("res://scenes/valley/valley_combat_encounters.gd")
const _GraphicsQuality = preload("res://polish/graphics_quality.gd")
const _ConfigValidator = preload("res://core/config_override_validator.gd")
const _DevGate = preload("res://core/dev_gate.gd")
const _JourneyStart = preload("res://scenes/valley/journey_start.gd")
const _ValleyClockHooks = preload("res://world/clock/valley_clock_hooks.gd")
const _ValleyDefeat = preload("res://scenes/valley/valley_defeat.gd")
const SWEEP_HARD_CAP_SECONDS := 90
const PARRY_WINDOW_SEC := 0.22      # legacy: the live window comes from CombatProfiles.parry_window_sec

## Developer shortcuts (deeds, dungeon, hamlet cycle, worldline) are `debug_*` actions in
## data/input/actions.json and are read only when the valley runs with `--dev-shortcuts`, so no player key
## (F1 help, F5 quick save) is ever shadowed by one.
const DEV_SHORTCUT_ARG := "--dev-shortcuts"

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
## P1 perf: an autosave is read off the session at once and written on a worker, so play does not stop for it. Off in
## headless runs: their checks read the file the moment the call returns (test_autosave_background covers the worker).
var autosave_behind_play := DisplayServer.get_name() != "headless"
## Cloud X: the hours of a sleep or a long wait pass a little a frame behind the loading card (ValleyOrientation.pass_then).
## Off headless for the same reason; test_sleep_frame turns it on and holds both ways to the same world.
var hours_behind_card := DisplayServer.get_name() != "headless"
## Opt-in toggle for legacy village-square booth props (false by default for a clean Belorgard Village Green).
@export var show_legacy_kiosk_props := false

var return_to_menu_callback: Callable = Callable()
var session_config: Dictionary = {}
var active_theme_id: String = ThemeData.DEFAULT_ID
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
var combat_encounters: ValleyCombatEncounters = null
var weapon_loadout: WeaponLoadoutController = null
var valley_gear: ValleyGear = null   # items lane: the slot's things in this scene (ledger -> hands, body, quick bar)
var weapon_trail_vfx: WeaponTrailVfx = null
var player_projectiles_root: Node3D = null
var graphics_quality_summary: Dictionary = {}
var last_combat_hit: Dictionary = {}
var last_parry_event: Dictionary = {}
var last_projectile_fired: Dictionary = {}
var last_combat_interact_receipt: Dictionary = {}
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
## WS4 LivingClock (world/clock/living_clock.gd): the Chronicle follows the sky clock. Hook its signals here.
var living_clock: Node = null
## AI track: residents on their daily schedule, road traffic, wildlife and the one-caption bark gate (game/ai/).
var ai_director: AiDirector = null
## WS5: deeds, crime and the notice board in the valley (docs/slice/ws5-deeds/README.md). See _deeds_presenter().
var deeds_presenter: ValleyDeedsPresenter = null

var _hamlet_idx := 0
var _in_dungeon := false
## Site dungeons (WIRING.md item 5): the room the banner last named in the site level the player is in, and a clock.
var _site_room := ""
const LOAD_GRACE_S := 1.5             # so long the foes stand still when a load has set him down among them (cloud DB)
var _load_grace_t := 0.0              # what is left of it; his own blow ends it
var _site_lines := {}                  # what the rooms of this visit have said: each says a thing once (cloud DB)
var _site_room_t := 0.0
var _site_told := ""                   # the place under ground the last room line was of
var _dark_dread_override := false
var _last_near_hearth := false
var _look_key := ""                  # cloud L looks: the region biome blend last applied to the sky
var _look_t := 0.0
var _weather_carry: RegionWeatherCarry = null   # cloud L fauna: weather continuity across region biome borders
var _carry_ms := -1
var _carry_at := Vector3.INF           # where the carry last looked (INF: a journey just opened, nobody was set down)
var _last_deed := "burn_granary"
var _ready_done := false
var _load_timings := {}   # b-load: _ready part -> ms (tools/visual_audit/load_phases.gd prints it)
var _load_t := 0
var _torn_down := false
var _bout_lost := false            # he lies on the ground of a friendly bout (Ser Aldric)
var _hud_accum := 0.0
var _hud_last_sig := ""
var _hud_skipped_refreshes := 0
var _last_district_name := ""
var _initial_load_path := ""
## Why the save this valley was to open could not be opened ("" when it was, or when none was asked for). The valley then
## stops before it builds or saves anything, and the launcher goes back to the title: it must never go on as a new journey.
var load_failed := ""

var _active_projectiles: Array[RangedArrowProjectile] = []
var _equipped_world_weapon: Node3D = null
var _equipped_world_shield: Node3D = null
var hands_stowed_by: Dictionary = {}   # asker -> true: weapon and shield put away (set_hands_stowed)
var _equipped_vm_weapon: Node3D = null
var _parry_window_t := 0.0
var _was_blocking := false
## b-combat-sys: the combat systems logic and its hooks (parry_success, stagger_*, telegraph_*, combo_step, ...)
## for the feel and animation lanes; fed each frame by CombatSysLiveBridge (docs/slice/b-combat-sys/README.md).
var combat_sys: CombatSys = null
var _combat_sys_accum := 0.0
var _hitstop_t := 0.0
var _bow_draw_t := 0.0
var _staff_charge_t := 0.0
var _slot_swap_frame := -100
var _dev_shortcuts := false
var aim_hud: AimHudAdapter = null
var combat_feedback_vfx: CombatFeedbackVfx = null
## P3 combat-feel: hit-stop, camera kick and shake, impact VFX and layered audio for every blow (combat_feel_hooks.gd).
var combat_feel: CombatFeelHooks = null
## The last melee swing's report (DungeonFight keeps it per slot; this is the local slot's).
var last_melee_swing: Dictionary:
	get:
		return dungeon_fight().last_of(local_slot)
	set(v):
		dungeon_fight().set_last(local_slot, v)
var _dungeon_fight: DungeonFight = null
## The swing id last resolved (the bow and the staff share it with the melee strike): DungeonFight's, per slot.
var _last_swing_id_resolved: int:
	get:
		return dungeon_fight().last_swing_id_resolved(local_slot)
	set(v):
		dungeon_fight().set_last_swing_id_resolved(local_slot, v)
var last_enemy_attack_event: Dictionary = {}
var _downed_t := -1.0
const UP_AFTER_FALL := 0.4       # his health when he is back on his feet
var _revive_grace_t := 0.0
## Cloud T config: what the hero wakes to after being downed (ValleyDefeat; the journey's defeat rules).
var defeat_plan: Dictionary = {}
var last_defeat: Dictionary = {}
## The defeat's hours pass a little a frame behind the loading card (ValleyPassage); false: in one call (tests compare).
var defeat_behind_fade := true
var _rising := false
var _down_info: Dictionary = {}
var _defeat_seq := 0
var _target_bar_t := 0.0
var _telegraph_cued: Dictionary = {}
var _lock_plate_on := false

var _check_boot := false
var _sweep_mode := false
var _sweep_seconds := 30
var _sweep_deed := "none"
var _control_nodata := false
var _control_legacy := false


func is_automated_mode() -> bool:
	var zzt := Time.get_ticks_usec()
	return _check_boot or _sweep_mode


func can_return_to_menu() -> bool:
	var zzt := Time.get_ticks_usec()
	return return_to_menu_callback.is_valid() or not get_signal_connection_list(&"return_to_menu_requested").is_empty()


# ---- leaving asks (LeaveQuestion): play since the journey was last written or opened, paused time not counted
var _unsaved_s := 0.0
var _unsaved_when_taken := 0.0       # `_unsaved_s` when the autosave now being written was read off

func unsaved_play_s() -> float:
	var zzt := Time.get_ticks_usec()
	return _unsaved_s


## "Save and leave": the quick save, or in an Ironman journey, which has none, its one own save.
func save_before_leaving() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	settle_fall()
	zzt = LoadTrace.zz(zzt, "living_valley.gd save_before_leaving:230")
	if session != null and session.game_session != null and AutosaveManager.is_ironman_session(session.game_session):
		return request_valley_autosave(AutosaveManager.TRIGGER_EXIT, ScreenWords.w("valley.living.exit", {"session": session.settlement_name()}), true, {"force": true, "background": false})
	zzt = LoadTrace.zz(zzt, "living_valley.gd save_before_leaving:232")
	return action_quick_save(true)


## A foe is on him, above ground or below, or he strikes.
func is_in_fight() -> bool:
	var zzt := Time.get_ticks_usec()
	if _dungeon_foes() != null and _in_dungeon:
		return _dungeon_foes().is_player_in_combat(local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd is_in_fight:239")
	return (combat_encounters != null and is_instance_valid(combat_encounters) and combat_encounters.is_player_in_combat(local_slot)) \
		or (_wild_foes() != null and _wild_foes().is_player_in_combat(local_slot))


func request_return_to_menu() -> void:
	var zzt := Time.get_ticks_usec()
	if _downed_t >= 0.0 and ValleyJourneysEnd.takes(self, defeat_plan):
		settle_fall()                      # Ironman: nobody walks out of his own death
	zzt = LoadTrace.zz(zzt, "living_valley.gd request_return_to_menu:246")
	if return_to_menu_callback.is_valid():
		return_to_menu_callback.call()
	else:
		return_to_menu_requested.emit()


func apply_session_config(cfg: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	session_config = cfg.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:254")
	if cfg.has("seed") and int(cfg["seed"]) > 0:
		valley_seed = int(cfg["seed"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:256")
	if cfg.has("jump_in_year"):
		jump_in_year = maxi(0, int(cfg["jump_in_year"]))
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:258")
	if cfg.has("slot") and InputBinder.is_valid_slot(int(cfg["slot"])):
		local_slot = int(cfg["slot"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:260")
	var cfg_saves := String(cfg.get("saves_root", "")).strip_edges()
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:261")
	if cfg_saves != "":
		autosave_root = cfg_saves
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:263")
	var cfg_prefs := String(cfg.get("prefs_dir", "")).strip_edges()
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:264")
	if cfg_prefs != "":
		prefs_dir = cfg_prefs
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:266")
	var cfg_load := String(cfg.get("save_path", "")).strip_edges()
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:267")
	if cfg_load != "":
		_initial_load_path = cfg_load
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:269")
	if cfg.has("enable_autosave"):
		enable_autosave = bool(cfg["enable_autosave"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:271")
	if cfg.has("show_legacy_kiosk_props"):
		show_legacy_kiosk_props = bool(cfg["show_legacy_kiosk_props"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:273")
	var cfg_theme := String(cfg.get("theme_id", "")).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:274")
	if cfg_theme != "":
		active_theme_id = cfg_theme
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_session_config:276")
	if cfg.get("theme_registry") is ThemeRegistry:
		theme_registry = cfg["theme_registry"] as ThemeRegistry


## Adds what a New Journey or a realm-travel return hands the valley (WS1) to the session boot options:
## the wizard's world, start settlement, background and adopted person, and the OPENING start (15:00).
func _journey_boot_opts(base: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var opts := base.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:284")
	if session_config.has(LiveCadence.OPT_KEY):  # lane M: a session may turn the live politics cadence on/off
		opts[LiveCadence.OPT_KEY] = bool(session_config[LiveCadence.OPT_KEY])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:286")
	var mode := String(session_config.get("mode", ""))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:287")
	var travel_back := mode == "realm_travel" and _initial_load_path != "" and FileAccess.file_exists(_initial_load_path)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:288")
	if int(session_config.get("home_land_seed", 0)) > 0:      # back from another scene: the ground this journey stands on
		opts["home_land_seed"] = int(session_config["home_land_seed"])
		opts["home_land_rev"] = int(session_config.get("home_land_rev", ValleySession.GROUND_REV))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:291")
	if session_config.has(RegionSwitch.KEY):
		opts[RegionSwitch.KEY] = int(session_config[RegionSwitch.KEY])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:293")
	if session_config.get("country_rows") is Array and mode == "new_game":
		opts["country_rows"] = session_config["country_rows"]
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:295")
	if session_config.has("home_land"):
		opts["home_land"] = String(session_config["home_land"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:297")
	if travel_back:
		# The travel snapshot replaces the whole session right after boot, so boot the cheapest world.
		opts["jump_in_year"] = 0
		opts["advance_join_day"] = false
		return opts
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:302")
	if int(session_config.get("settlement_id", 0)) != 0:
		opts["settlement_id"] = int(session_config["settlement_id"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:304")
	if session_config.get("background") is Dictionary and not (session_config["background"] as Dictionary).is_empty():
		opts["background"] = (session_config["background"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:306")
	if int(session_config.get("adopt_person", 0)) > 0:
		opts["adopt_person"] = int(session_config["adopt_person"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:308")
	if session_config.get("chronicle") is Object:
		opts["chronicle"] = session_config["chronicle"]
		opts["chronicle_state_hash"] = String(session_config.get("state_hash", ""))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:311")
	if session_config.has("history_years"):
		opts["history_years"] = maxi(0, int(session_config["history_years"]))
	# P5 creator: the character rides into the session's journey. Its purse and kit ride the background record
	# (starting_coin crowns, starting_gear) into JourneyPurse.apply_background_start, the one start-coin path.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:315")
	var creator := CreatorJourney.creator_from(session_config)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:316")
	if not creator.is_empty():
		opts["creator"] = creator.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:318")
	if session_config.get("experience") is Dictionary:
		opts["experience"] = (session_config["experience"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:320")
	if mode == "new_game":
		opts["opening_start"] = true
		opts["journey_mode"] = mode
		# WS1 sets the OPENING date; WS4's living clock (ValleyClockHooks.mount, below in _ready) sets the hour from
		# the same session_config["start_hour"]. The key is passed so the session can fall back to it.
		opts[_JourneyStart.START_HOUR_KEY] = _JourneyStart.start_hour_from_config(session_config)
		opts["start_hour_by_clock"] = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _journey_boot_opts:327")
	return opts


## The journey as realm travel carries it (WS1): seed, preset, overrides, start settlement, background, the OPENING
## preset for the inn, and the theme. The launcher merges this into every hop so no realm boots seed 1 by default.
func journey_state() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ValleyPassage.finish(self)             # a defeat's hours are whole before anything is carried on
	zzt = LoadTrace.zz(zzt, "living_valley.gd journey_state:334")
	var out := {
		"seed": valley_seed,
		"preset": String(session_config.get("preset", "old_empire")),
		"theme_id": active_theme_id,
	}
	zzt = LoadTrace.zz(zzt, "living_valley.gd journey_state:339")
	if session_config.get("overrides") is Dictionary:
		out["overrides"] = (session_config["overrides"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd journey_state:341")
	if session != null:
		out["seed"] = session.world_seed
		out["home_land_seed"] = session.home_land_seed
		out["home_land"] = session.home_land if session.lands_told else "?"
		out["home_land_rev"] = session.home_land_rev
		out[RegionSwitch.KEY] = session.country_rev
		out["preset"] = session.preset_name
		out["theme_id"] = session.theme_id
		out["settlement_id"] = session.active_settlement_id
		out["settlement_name"] = session.settlement_name(session.active_settlement_id)
		if session.game_session != null and not session.game_session.config_overrides.is_empty():
			out["overrides"] = session.game_session.config_overrides.duplicate(true)
		if session.chronicle != null:
			out["chronicle_state_hash"] = String(session.chronicle.call(&"state_hash"))
		var bg: Variant = session.journey.get("background", {})
		if bg is Dictionary and not (bg as Dictionary).is_empty():
			out["background"] = (bg as Dictionary).duplicate(true)
		if int(session.journey.get("adopt_person", 0)) > 0:
			out["adopt_person"] = int(session.journey["adopt_person"])
		var op_preset := session.opening_preset_id()
		if op_preset != "":
			out["opening_preset"] = op_preset
		if valley_gear != null and is_instance_valid(valley_gear) and valley_gear.ledger() != null:
			SceneGear.remember(local_slot, valley_gear.ledger().to_slot_save_dict(local_slot))
		if session.journey.get("creator") is Dictionary:
			out["creator"] = (session.journey["creator"] as Dictionary).duplicate(true)
		if session.journey.get("experience") is Dictionary:
			out["experience"] = (session.journey["experience"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd journey_state:369")
	return out


## prod-ui: pages show the hero's name, never the simulations' "Slot_0" handle (PlayerWords).
func _register_hero_name() -> void:
	var zzt := Time.get_ticks_usec()
	var nm := ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _register_hero_name:375")
	if session != null:
		var cr: Variant = session.journey.get("creator", {})
		if cr is Dictionary and (cr as Dictionary).get("name") is String:
			nm = String((cr as Dictionary)["name"]).strip_edges()
		var bg: Variant = session.journey.get("background", {})
		if nm == "" and bg is Dictionary:
			nm = String((bg as Dictionary).get("character_name", "")).strip_edges()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _register_hero_name:382")
	preload("res://ui/kit/player_words.gd").set_hero_name(local_slot, nm)


## Writes the whole live session (Chronicle included) to `path` so a realm-travel return resumes it exactly.
func export_travel_snapshot(path: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null or session.chronicle == null:
		return {"ok": false, "error": "session not booted"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd export_travel_snapshot:389")
	ValleyPassage.finish(self)
	zzt = LoadTrace.zz(zzt, "living_valley.gd export_travel_snapshot:390")
	var summary := session.last_voxel_state_summary.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd export_travel_snapshot:391")
	if road_encounters != null and is_instance_valid(road_encounters):
		summary["road_encounters_state"] = road_encounters.export_state_dict()
	zzt = LoadTrace.zz(zzt, "living_valley.gd export_travel_snapshot:393")
	if wilderness_sites != null and is_instance_valid(wilderness_sites):
		summary["wilderness_sites_state"] = wilderness_sites.export_state_dict()
	zzt = LoadTrace.zz(zzt, "living_valley.gd export_travel_snapshot:395")
	return session.save_valley(path, summary, {save_kind = SaveGame.SAVE_KIND_AUTO, keep_backup = false, label = ScreenWords.w("valley.living.realm_travel")})


func current_camera_label() -> String:
	var zzt := Time.get_ticks_usec()
	if player_ctrl != null and player_ctrl.view == &"tp":
		return ScreenWords.w("valley.living.n_3rd_person")
	zzt = LoadTrace.zz(zzt, "living_valley.gd current_camera_label:401")
	return ScreenWords.w("valley.living.n_1st_person")


func _parse_cli_args(args: PackedStringArray) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	if _control_nodata:
		_DataRoot.reset(OS.get_executable_path().get_base_dir().path_join("__missing_valley_data__"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _check_startup_prereqs:428")
	var data_err := _DataRoot.missing_error()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _check_startup_prereqs:429")
	if data_err != "":
		return data_err
	zzt = LoadTrace.zz(zzt, "living_valley.gd _check_startup_prereqs:431")
	for cname: String in ["Chronicle", "ChronicleView", "VoxelWorld", "MatterSim", "TerrainStreamer", "VoxelNav", "VoxelVolume", "VoxelLiquid"]:  # l10n: ok (names of classes)
		if not ClassDB.class_exists(cname):
			return ScreenWords.w("valley.living.realm_living_valley_native", {"cname": cname})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _check_startup_prereqs:434")
	return ""


func _fail_fast(msg: String, exit_code := 2) -> void:
	var zzt := Time.get_ticks_usec()
	printerr(msg)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fail_fast:439")
	set_process(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fail_fast:440")
	set_physics_process(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fail_fast:441")
	set_process_unhandled_input(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fail_fast:442")
	get_tree().quit(exit_code)


func _ensure_valley_actions() -> void:
	# Every action, the valley's included, comes from data/input/actions.json.
	var zzt := Time.get_ticks_usec()
	PlayerController._ensure_actions(input_binder, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ensure_valley_actions:448")
	_dev_shortcuts = _DevGate.dev_tools_enabled() and (OS.get_cmdline_user_args().has(DEV_SHORTCUT_ARG) or OS.get_cmdline_args().has(DEV_SHORTCUT_ARG))


func _init_input_and_prefs() -> void:
	var zzt := Time.get_ticks_usec()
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

	zzt = LoadTrace.zz(zzt, "living_valley.gd _init_input_and_prefs:468")
	if not InputBinder.is_valid_slot(local_slot):
		local_slot = 0

	zzt = LoadTrace.zz(zzt, "living_valley.gd _init_input_and_prefs:471")
	if prefs_store == null:
		prefs_store = ClientPrefsStore.new(true, "", prefs_dir)
		if not is_automated_mode():
			prefs_store.load_slot(local_slot)
			prefs_store.load_host()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _init_input_and_prefs:476")
	AccessibilityLive.apply_ui_scale(self, prefs_store, local_slot)   # B9: display.ui_scale, live and at start

	zzt = LoadTrace.zz(zzt, "living_valley.gd _init_input_and_prefs:478")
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

	zzt = LoadTrace.zz(zzt, "living_valley.gd _init_input_and_prefs:489")
	_ensure_valley_actions()

	zzt = LoadTrace.zz(zzt, "living_valley.gd _init_input_and_prefs:491")
	if config_validator == null:
		config_validator = _ConfigValidator.new(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _init_input_and_prefs:493")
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
	var zzt := Time.get_ticks_usec()
	var s := autosave_root.strip_edges()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _effective_saves_root:545")
	if s != "":
		return s
	zzt = LoadTrace.zz(zzt, "living_valley.gd _effective_saves_root:547")
	return AutosaveManager.DEFAULT_SAVES_ROOT


## P1 perf: the wall time of each _ready phase (ms), read by tools/visual_audit/door_perf.gd and load_phases.gd.
var ready_timings: Dictionary = {}
var _rt_last_us := 0


func _rt_mark(phase: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	var now := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rt_mark:557")
	if phase != &"":
		ready_timings[phase] = (now - _rt_last_us) / 1000
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rt_mark:559")
	_rt_last_us = now
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rt_mark:560")
	LoadTrace.tick()   # P1 perf: the loading card may draw here


func _ready() -> void:
	var zzt := Time.get_ticks_usec()
	_rt_mark(&"")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:565")
	var launched_from_menu := return_to_menu_callback.is_valid() or not session_config.is_empty()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:566")
	var args := OS.get_cmdline_user_args()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:567")
	if not launched_from_menu:
		_parse_cli_args(args)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:570")
	var prereq_err := _check_startup_prereqs()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:571")
	if prereq_err != "":
		_fail_fast(prereq_err, 2)
		return

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:575")
	if _check_boot:
		_run_boot_check()
		return

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:579")
	_ProcessPriority.raise(args)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:580")
	_load_t = Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:581")
	_init_input_and_prefs()

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:583")
	var raw_world_ov: Dictionary = session_config.get("overrides", {}) as Dictionary if session_config.get("overrides") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:584")
	var raw_client_ov: Dictionary = session_config.get("client_prefs", {}) as Dictionary if session_config.get("client_prefs") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:585")
	var cfg_val := validate_runtime_overrides(raw_world_ov, raw_client_ov, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:586")
	var safe_world_ov: Dictionary = cfg_val.get("validated_world_overrides", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:587")
	preload("res://core/journey_knobs.gd").apply_player_prefs(prefs_store, local_slot, safe_world_ov)   # c-config: New Journey's combat style, gore and view

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:589")
	_rt_mark(&"boot_begin")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:590")
	session = ValleySession.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:591")
	var lt_boot := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:592")
	var boot_res := session.boot(_journey_boot_opts({
		preset = String(session_config.get("preset", "old_empire")),
		seed = valley_seed,
		jump_in_year = jump_in_year,
		theme_id = active_theme_id,
		config_overrides = safe_world_ov,
		player_slots = [local_slot],
	}))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:600")
	if not bool(boot_res.get("ok", false)):
		_fail_fast(ScreenWords.w("valley.living.realm_living_valley_session") + String(boot_res.get("error", "")), 1)
		return

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:604")
	LoadTrace.add("session.boot", lt_boot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:605")
	if _initial_load_path != "" and FileAccess.file_exists(_initial_load_path):
		lt_boot = Time.get_ticks_usec()
		var init_ld := session.load_valley(_initial_load_path)
		LoadTrace.add("session.load_valley", lt_boot)
		if bool(init_ld.get("ok", false)):
			var loaded_idx := hamlet_index_for(session.active_settlement_id)
			if loaded_idx >= 0:
				_hamlet_idx = loaded_idx
			session.slot_locations[local_slot] = session.active_settlement_id
			active_theme_id = session.theme_id
		else:
			load_failed = String(init_ld.get("error", ScreenWords.w("valley.living.the_save_could_not_be_restored")))
	elif _initial_load_path != "" and String(session_config.get("mode", "")) == "load_game":
		load_failed = ScreenWords.w("valley.living.the_save_is_not_there_any_more")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:619")
	if load_failed != "":
		printerr("REALM Living Valley: the saved journey could not be opened: ", load_failed)
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:622")
	session_config.erase("chronicle")     # the session has it now; kept here it would outlive the first loaded save
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:623")
	SaveGame.forget_read()                # a new journey: the save the title read last is not wanted (hundreds of MB)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:625")
	_town_name = _TownName.swap(_town_name, session.recorded_name(session.valley_map.hub_settlement_id()))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:626")
	ThemeWording.bind_places(session)      # B5: the active theme's own names for the settlements (none by default)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:627")
	_rt_mark(&"session_boot_and_load")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:628")
	weather_sim = session.weather_sim
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:629")
	_load_mark("input_prefs_session_boot")

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:631")
	if _sweep_mode and _sweep_deed != "none" and _sweep_deed != "":
		session.perform_deed(local_slot, _sweep_deed, {advance_days = 3})

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:634")
	living_clock = _ValleyClockHooks.mount(self)  # WS4: a new journey starts at dusk (Q4) before the world is built
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:635")
	session.deeds.bind_clock(living_clock)  # WS5: Belorgard's people and the notice board follow the living clock
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:636")
	session.bind_p5_clock(living_clock)  # P5: ledger refresh from the Chronicle and the estate's days
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:637")
	_load_mark("living_clock")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:638")
	world = ValleyWorld.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:639")
	add_child(world)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:640")
	world.build_valley(session, _hamlet_idx, {
		build_visuals = DisplayServer.get_name() != "headless",
		enable_streamer = not _sweep_mode or DisplayServer.get_name() != "headless",
		legacy_no_collision = _control_legacy,
		build_dungeon = true,
	})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:646")
	_load_mark("world_build")

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:648")
	_rt_mark(&"world_build")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:649")
	var build_legacy_vis := show_legacy_kiosk_props and DisplayServer.get_name() != "headless"

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:651")
	pillar_hub = _ValleyPillarHub.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:652")
	pillar_hub.name = "ValleyPillarHub"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:653")
	pillar_hub.visible = show_legacy_kiosk_props
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:654")
	add_child(pillar_hub)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:655")
	pillar_hub.build_waystones(world, build_legacy_vis)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:657")
	activity_stations = _ValleyActivityStations.new(valley_seed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:658")
	activity_stations.name = "ValleyActivityStations"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:659")
	activity_stations.visible = show_legacy_kiosk_props
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:660")
	add_child(activity_stations)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:661")
	activity_stations.build_stations(world, build_legacy_vis)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:663")
	road_encounters = _ValleyRoadEncounters.new(valley_seed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:664")
	road_encounters.name = "ValleyRoadEncounters"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:665")
	road_encounters.visible = show_legacy_kiosk_props
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:666")
	add_child(road_encounters)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:667")
	road_encounters.build_encounters(world, build_legacy_vis)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:669")
	wilderness_sites = _ValleyWildernessSites.new(valley_seed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:670")
	wilderness_sites.name = "ValleyWildernessSites"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:671")
	wilderness_sites.visible = show_legacy_kiosk_props
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:672")
	add_child(wilderness_sites)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:673")
	wilderness_sites.build_sites(world, build_legacy_vis)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:674")
	_load_mark("hub_stations_encounters_sites")

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:676")
	_rt_mark(&"legacy_stations")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:677")
	_mount_combat_stack()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:678")
	_rt_mark(&"combat_stack")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:679")
	_load_mark("combat_stack")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:680")
	_mount_atmosphere_rig()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:681")
	_ValleyClockHooks.bind_rig(self, living_clock)  # WS4: Chronicle ticks follow the sky clock
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:682")
	_rt_mark(&"atmosphere")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:683")
	_load_mark("atmosphere_rig")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:684")
	_mount_audio_stack()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:685")
	_rt_mark(&"audio")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:686")
	_load_mark("audio_stack")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:687")
	_spawn_local_player()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:688")
	if _initial_load_path == "" and world.region != null:      # cloud F: New Journey's start.place (region on only)
		var start_at := world.start_place()
		if start_at.is_finite():
			world.arrive(player_actor, start_at)
		var sp_ov: Variant = session.game_session.config_overrides.get("start.place", "") if session != null and session.game_session != null else ""
		if String(sp_ov) != "":
			print("journey start.place %s -> %s, player at %s" % [String(sp_ov), str(start_at), str(player_actor.global_position)])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:695")
	_rt_mark(&"player")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:696")
	_load_mark("player")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:697")
	_mount_autosave()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:698")
	_rt_mark(&"autosave")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:699")
	_mount_hud_and_pause()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:700")
	_rt_mark(&"hud_and_pause")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:701")
	_load_mark("autosave_hud_pause")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:702")
	_bind_activity_stations()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:703")
	_bind_road_encounters()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:704")
	_bind_wilderness_sites()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:705")
	ThemeKeyGate.mount(self)   # B5: the keys a theme's town answers (nothing for the default theme)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:706")
	ThemeSites.of(self)   # B5: the active theme's own places (none for a theme that ships no structures/world_sites.json)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:707")
	_rt_mark(&"binds")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:708")
	_mount_ai_stack()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:709")
	_rt_mark(&"ai_stack")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:710")
	_load_mark("binds_ai_stack")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:711")
	if session != null and session.last_voxel_state_summary.get("road_encounters_state") is Dictionary:
		var init_enc_st: Dictionary = session.last_voxel_state_summary["road_encounters_state"] as Dictionary
		if not init_enc_st.is_empty():
			road_encounters.import_state_dict(init_enc_st)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:715")
	if session != null and session.last_voxel_state_summary.get("wilderness_sites_state") is Dictionary:
		var init_wild_st: Dictionary = session.last_voxel_state_summary["wilderness_sites_state"] as Dictionary
		if not init_wild_st.is_empty():
			wilderness_sites.import_state_dict(init_wild_st)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:719")
	_rt_mark(&"restore_states")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:720")
	ValleyWeIce.of(self)  # cloud WE: the frozen millpond, there before a load sets anybody down on it
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:721")
	ValleyWeWater.of(self)  # cloud WE: the country's river at the height the weather has it, before anybody stands in it
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:722")
	ValleyEconomyBinding.of(self).after_world_ready()  # WS7: combat hooks, restored position/loadout/roadside state
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:723")
	ValleyRoadTravel.of(self)  # W travel: fast travel, the road, news on arrival, counting house, ferry
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:724")
	ValleyWeRoads.of(self)  # cloud WE: mud and snow under foot, hoof and wheel; the Chronicle hears what lies on the roads
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:725")
	ValleySickness.of(self)  # cloud WE: the Chronicle's plague in the town, a sick hero seen as one
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:726")
	ValleyLordWorks.of(self)  # W lord play: a decree's results in the town (tax notice and stall prices, levy, wall works)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:727")
	_rt_mark(&"economy_binding")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:728")
	FlagonDoor.of(self).after_world_ready()  # WS2: the valley's OPENING tie; back out of the Flagon's door
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:729")
	ValleyArrival.of(self).after_world_ready()  # prod-first-look: a new journey's first frame
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:730")
	_rt_mark(&"flagon_door_opening")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:731")
	apply_live_weather_to_scene()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:732")
	_apply_initial_graphics_quality()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:733")
	_sync_district_banner(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:734")
	_sync_hud_weapon_bar()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:735")
	_load_mark("economy_weather_quality")

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:737")
	if _sweep_mode:
		AudioServer.set_bus_mute(0, true)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:740")
	_rt_mark(&"weather_quality_hud")  # P1 perf: _ready phases
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:741")
	_ready_done = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:742")
	_say_pack_preset_off()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:743")
	_warm_spell_looks()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ready:744")
	if _sweep_mode:
		_run_test_sweep.call_deferred()
	else:
		MouseCaptureOwner.gameplay(self, true, local_slot)
		call_deferred(&"_ensure_live_mouse_captured")


## b-load: closes one part of _ready (milliseconds since the last mark).
func _load_mark(tag: String) -> void:
	var zzt := Time.get_ticks_usec()
	var now := Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _load_mark:754")
	_load_timings[tag] = now - _load_t
	zzt = LoadTrace.zz(zzt, "living_valley.gd _load_mark:755")
	_load_t = now


## Milliseconds per part of _ready (input/session boot, clock, world build, mounts...), for load_phases.gd.
func get_load_timings() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _load_timings.duplicate()


func _ensure_live_mouse_captured() -> void:
	var zzt := Time.get_ticks_usec()
	if _torn_down or not _ready_done or _sweep_mode:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ensure_live_mouse_captured:766")
	if player_ctrl != null and is_instance_valid(player_ctrl) and player_ctrl.cam != null and is_instance_valid(player_ctrl.cam) and player_ctrl.cam.is_inside_tree():
		player_ctrl.cam.make_current()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ensure_live_mouse_captured:768")
	sync_modal_input_state(true)


func _can_recapture_live_mouse() -> bool:
	var zzt := Time.get_ticks_usec()
	return not _is_any_modal_open()


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	prepare_for_teardown()


func _notification(what: int) -> void:
	# P1 perf (round five, wave7 P24): the session's subsystems refer to each other in cycles; break them when the
	# valley itself goes (not at teardown: a parked valley keeps its session).
	var zzt := Time.get_ticks_usec()
	if what == NOTIFICATION_PREDELETE and session != null:
		session.release()


## Clean idempotent teardown hook called both by RealmLauncher.return_to_menu() and _exit_tree().
## Disconnects all audio/HUD/autosave hooks and drains background workers -> 0 orphan nodes / 0 leaks.
func prepare_for_teardown() -> void:
	var zzt := Time.get_ticks_usec()
	if _torn_down:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:791")
	ValleyPassage.drop(self)              # a defeat's hours half passed go with the journey being left
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:792")
	if autosave_manager != null:
		ValleyPlayLog.of(self).finish()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:794")
	_torn_down = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:795")
	_ready_done = false
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:796")
	_town_name = _TownName.swap(_town_name, "")
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:797")
	set_process(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:798")
	set_physics_process(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:799")
	set_process_unhandled_input(false)

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:801")
	if is_inside_tree() and get_tree() != null and get_tree().paused:
		get_tree().paused = false

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:804")
	AutosaveManager.settle_all()          # P1 perf: a save being written behind play is on disk before this valley goes
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:805")
	if autosave_manager != null and autosave_manager.autosave_completed.is_connected(_on_autosave_completed):
		autosave_manager.autosave_completed.disconnect(_on_autosave_completed)

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:808")
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.detach_all()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:810")
	if session != null:
		session.detach_m9_m11_m13_audio()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:812")
	if caption_strip != null and is_instance_valid(caption_strip):
		caption_strip.unbind()
		caption_strip.clear_captions()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:815")
	if sound_bank != null and is_instance_valid(sound_bank):
		sound_bank.unbridge_all_material_audio()

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:818")
	if hud_orchestrator != null and is_instance_valid(hud_orchestrator):
		if hud_orchestrator.modal_state_changed.is_connected(_on_orchestrator_modal_state_changed):
			hud_orchestrator.modal_state_changed.disconnect(_on_orchestrator_modal_state_changed)
		if hud_orchestrator.suppression_changed.is_connected(_on_orchestrator_suppression_changed):
			hud_orchestrator.suppression_changed.disconnect(_on_orchestrator_suppression_changed)
		if hud_orchestrator.photo_mode_toggled.is_connected(_on_orchestrator_photo_mode_toggled):
			hud_orchestrator.photo_mode_toggled.disconnect(_on_orchestrator_photo_mode_toggled)
		if hud_orchestrator.screens_host != null and hud_orchestrator.screens_host.is_screen_built(&"map"):
			hud_orchestrator.screens_host.map_screen.set_travel_callback(Callable())
		hud_orchestrator.prepare_for_teardown()

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:829")
	if atmosphere_rig != null and is_instance_valid(atmosphere_rig):
		atmosphere_rig.teardown()
		if atmosphere_rig.get_parent() != null:
			atmosphere_rig.get_parent().remove_child(atmosphere_rig)
		atmosphere_rig.free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:834")
	atmosphere_rig = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:835")
	weather_sim = null

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:837")
	if pause_menu != null and is_instance_valid(pause_menu) and pause_menu.visibility_changed.is_connected(_on_pause_menu_visibility_changed):
		pause_menu.visibility_changed.disconnect(_on_pause_menu_visibility_changed)

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:840")
	if player_ctrl != null and is_instance_valid(player_ctrl):
		player_ctrl.can_recapture_mouse = Callable()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:842")
	if is_inside_tree():
		var mo_td := MouseCaptureOwner.of(self, local_slot)
		if mo_td != null:
			mo_td.pop_all_for(self)
			mo_td.set_gameplay_capture(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:847")
	if player_actor != null and is_instance_valid(player_actor) and player_actor.executed.is_connected(_on_player_actor_executed):
		player_actor.executed.disconnect(_on_player_actor_executed)

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:850")
	for proj: RangedArrowProjectile in _active_projectiles:
		if proj != null and is_instance_valid(proj):
			if proj.impacted.is_connected(_on_player_projectile_impacted):
				proj.impacted.disconnect(_on_player_projectile_impacted)
			if proj.get_parent() != null:
				proj.get_parent().remove_child(proj)
			proj.free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:857")
	_active_projectiles.clear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:858")
	RangedArrowProjectile.clear_lodged_pool(true)

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:860")
	if player_projectiles_root != null and is_instance_valid(player_projectiles_root):
		if player_projectiles_root.get_parent() != null:
			player_projectiles_root.get_parent().remove_child(player_projectiles_root)
		player_projectiles_root.free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:864")
	player_projectiles_root = null

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:866")
	if weapon_trail_vfx != null and is_instance_valid(weapon_trail_vfx):
		if weapon_trail_vfx.get_parent() != null:
			weapon_trail_vfx.get_parent().remove_child(weapon_trail_vfx)
		weapon_trail_vfx.free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:870")
	weapon_trail_vfx = null

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:872")
	if combat_encounters != null and is_instance_valid(combat_encounters):
		if combat_encounters.combat_hit.is_connected(_on_combat_hit):
			combat_encounters.combat_hit.disconnect(_on_combat_hit)
		if combat_encounters.parry_triggered.is_connected(_on_parry_triggered):
			combat_encounters.parry_triggered.disconnect(_on_parry_triggered)
		if combat_encounters.loot_dropped.is_connected(_on_loot_dropped):
			combat_encounters.loot_dropped.disconnect(_on_loot_dropped)
		if combat_encounters.spar_completed.is_connected(_on_spar_completed):
			combat_encounters.spar_completed.disconnect(_on_spar_completed)
		if combat_encounters.enemy_attack_resolved.is_connected(_on_enemy_attack_resolved):
			combat_encounters.enemy_attack_resolved.disconnect(_on_enemy_attack_resolved)
		combat_encounters.prepare_for_teardown()
		if combat_encounters.get_parent() != null:
			combat_encounters.get_parent().remove_child(combat_encounters)
		combat_encounters.free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:887")
	combat_encounters = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:888")
	combat_sys = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:889")
	weapon_loadout = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:890")
	if valley_gear != null and is_instance_valid(valley_gear):
		valley_gear.free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:892")
	valley_gear = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:893")
	_equipped_world_weapon = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:894")
	_equipped_world_shield = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:895")
	_equipped_vm_weapon = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:896")
	last_combat_hit.clear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:897")
	last_parry_event.clear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:898")
	last_projectile_fired.clear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:899")
	last_combat_interact_receipt.clear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:900")
	graphics_quality_summary.clear()

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:902")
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
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:913")
	wilderness_sites = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:914")
	_unmount_ai_stack()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:915")
	last_wilderness_receipt.clear()

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:917")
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
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:928")
	road_encounters = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:929")
	last_encounter_receipt.clear()

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:931")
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
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:942")
	activity_stations = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:943")
	last_station_receipt.clear()

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:945")
	if pillar_hub != null and is_instance_valid(pillar_hub):
		pillar_hub.teardown()
		if pillar_hub.get_parent() != null:
			pillar_hub.get_parent().remove_child(pillar_hub)
		pillar_hub.free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:950")
	pillar_hub = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:951")
	config_validator = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:952")
	last_config_validation.clear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:953")
	last_waystone_receipt.clear()

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:955")
	if world != null and is_instance_valid(world):
		if world.terrain_streamer != null:
			world.terrain_streamer.clear()
		if world.stream_col != null:
			world.stream_col.finish()
		world.session = null

	zzt = LoadTrace.zz(zzt, "living_valley.gd prepare_for_teardown:962")
	if session != null and session.swim != null:
		session.swim.water_query = Callable()
		session.swim.current_query = Callable()


func _disable_world_static_atmosphere() -> void:
	var zzt := Time.get_ticks_usec()
	if world == null or not is_instance_valid(world):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _disable_world_static_atmosphere:970")
	var old_env := world.get_node_or_null("ValleyAtmosphere")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _disable_world_static_atmosphere:971")
	if old_env != null and is_instance_valid(old_env):
		for c in old_env.get_children():
			old_env.remove_child(c)
			c.free()


func _mount_atmosphere_rig() -> void:
	var zzt := Time.get_ticks_usec()
	_disable_world_static_atmosphere()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_atmosphere_rig:979")
	if session != null:
		weather_sim = session.weather_sim
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_atmosphere_rig:981")
	if atmosphere_rig == null or not is_instance_valid(atmosphere_rig):
		atmosphere_rig = AtmosphereRig.new()
		atmosphere_rig.name = "AtmosphereRig"
		add_child(atmosphere_rig)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_atmosphere_rig:985")
	apply_live_weather_to_scene()


func _current_calendar_weather_extra() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session != null and session.weather_sim != null:
		return session.weather_sim.to_calendar_extra()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _current_calendar_weather_extra:991")
	return {}


## Synchronizes WeatherClimateSim to the live valley biome/dungeon & applies AtmosphereRig + CalendarHud cues.
func apply_live_weather_to_scene(opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {"ok": false, "error": "session unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:998")
	if living_clock is LivingClock and is_instance_valid(living_clock):
		(living_clock as LivingClock).take_external()          # an order's minutes are owed, not jumped: before the rig reads the tick
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1000")
	weather_sim = session.weather_sim
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1001")
	var target_biome := "underdeep" if _in_dungeon else (String(world.biome_id) if world != null else session.active_hamlet_biome())
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1002")
	var rlook: RegionBiomeLook = world.region.look if (not _in_dungeon and world != null and world.region != null) else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1003")
	if rlook == null and not _in_dungeon and world != null and is_instance_valid(world.overworld):
		rlook = world.overworld.home_look()       # the home valley alone, in another climate than its own: null in the temperate one
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1005")
	var look_at := player_actor.global_position if (player_actor != null and is_instance_valid(player_actor)) else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1006")
	var weather_biome := target_biome
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1007")
	if rlook != null:                      # cloud L looks: the region's biome where this viewer stands
		target_biome = rlook.biome_at(look_at)
		_look_key = rlook.viewer_key(look_at)
		weather_biome = _carry_weather_biome(rlook, look_at, target_biome)
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1011")
	var snap := session.sync_weather_to_world(weather_biome, -1, true, rlook != null and session.lands_told)
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1012")
	if rlook != null:
		snap = rlook.tint_snapshot(snap, look_at)
		snap["tint_fade_s"] = _weather_carry.fade_s()
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1015")
	weather_sim = session.weather_sim

	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1017")
	var center := Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1018")
	if player_actor != null and is_instance_valid(player_actor):
		center = player_actor.global_position
	elif world != null and world.anchors.has("green_centre"):
		center = world.world_pos(Vector3(world.anchors.green_centre))

	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1023")
	var base_y := maxf(center.y - 1.2, float(ValleyWorld.GROUND_Y) * ValleyWorld.S - 1.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1024")
	var rig_opts := {
		"target_center": Vector3(center.x, base_y, center.z),
		"volume_radius": float(opts.get("volume_radius", 18.0)),
		"volume_height": float(opts.get("volume_height", 13.0)),
		"apply_shader_globals": DisplayServer.get_name() != "headless",
		"precip_density_scale": float(opts.get("precip_density_scale", 1.0)),
		"shelter_aabb": ValleyHouseInside.roof_box(self),     # lane N V118: it does not rain in his house
	}
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1032")
	for k in opts.keys():
		if not rig_opts.has(k):
			rig_opts[k] = opts[k]

	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1036")
	var tel: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1037")
	if atmosphere_rig != null and is_instance_valid(atmosphere_rig):
		tel = atmosphere_rig.apply_snapshot(snap, rig_opts)

	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1040")
	var cal_extra := _current_calendar_weather_extra()
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1041")
	var ac_state: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1042")
	if hud_orchestrator != null:
		if session.chronicle != null:
			hud_orchestrator.update_calendar_from_chronicle(
				session.chronicle,
				dungeon_place_name() if _in_dungeon else session.settlement_name(),
				cal_extra
			)
		var near_h := false
		if (not _in_dungeon) and player_actor != null and is_instance_valid(player_actor) and world != null:
			var hearth_w := ValleyGround.on_ground(world, ValleyWorld.SWIM_HEARTH_VOX)   # B1 readers: on the ground, not at GROUND_Y
			near_h = player_actor.global_position.distance_to(hearth_w) < 4.5
		_last_near_hearth = near_h
		var ac_preset: StringName = SpatialAcousticsDirector.PRESET_UNDERDEEP_CRYPT if _in_dungeon else (
			SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR if near_h else &""
		)
		var ac_res := hud_orchestrator.sync_soundscape_from_weather(target_biome, ac_preset, near_h, _ready_done)
		ac_state = ac_res.get("state", {}) as Dictionary
		hud_orchestrator.sync_atlas_and_astronomy(hud_orchestrator.is_atlas_open())
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_live_weather_to_scene:1060")
	return {
		"ok": true,
		"snapshot": snap,
		"rig_telemetry": tel,
		"calendar_extra": cal_extra,
		"soundscape_state": ac_state,
	}


## Cloud L fauna (docs/cloud/l/FAUNA.md section 6): the biome the weather sim follows for this viewer. The front
## carries on over a border when the new biome has odds for it, else holds a while; never re-rolled on the seam.
func _carry_weather_biome(rlook: RegionBiomeLook, at: Vector3, dominant: String) -> String:
	var zzt := Time.get_ticks_usec()
	if _weather_carry == null:
		_weather_carry = RegionWeatherCarry.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1074")
	var now := Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1075")
	var dt := float(now - _carry_ms) / 1000.0 if _carry_ms >= 0 else 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1076")
	_carry_ms = now
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1077")
	var ws := session.weather_sim
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1078")
	if ws != null and _weather_carry.weather_biome != ws.surface_land():
		_weather_carry.adopt(ws.surface_land())            # a journey opened (or begun): the land its weather had come to
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1080")
	var share := float(rlook.weights_at(at).get(dominant, 1.0))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1081")
	if world != null and dominant == String(world.biome_id):       # home lives under the journey's climate, as it does without the country
		dominant = session.surface_biome(dominant)          # its own land where lands are told, else the realm's climate
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1083")
	var allowed := func(b: String, st: String) -> bool:
		return ws == null or int((ws.get_biome_seasonal_profile(b, ws.season_index)["state_weights_bps"] as Dictionary).get(st, 0)) > 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1085")
	var was_at := _carry_at
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1086")
	_carry_at = at
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1087")
	if ws != null and session.weather_override_state == "" and _weather_carry.set_down(dominant, share, was_at, at, dt):
		return dominant                    # no border was walked over: the caller gives him that land's own weather
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1089")
	var dec := _weather_carry.decide(dominant, share, ws.weather_state if ws != null else "", allowed, dt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1090")
	var wb := String(dec["biome"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1091")
	if ws != null and not bool(dec["resync"]) and ws.biome_id != wb and not ws.surface_precipitation_blocked:
		ws.set_biome(wb, false)            # the front carries on into the new biome; its odds take the next turn
	zzt = LoadTrace.zz(zzt, "living_valley.gd _carry_weather_biome:1093")
	return wb


## Switches live valley weather (`auto` or any of the 9 canonical states) across WeatherClimateSim, AtmosphereRig & CalendarHud.
func set_live_weather(mode_raw: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {"ok": false, "error": "session unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_live_weather:1100")
	var res := session.set_weather_mode(mode_raw)
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_live_weather:1101")
	if not bool(res.get("ok", false)):
		return res
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_live_weather:1103")
	var applied := apply_live_weather_to_scene()
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_live_weather:1104")
	res["rig_telemetry"] = applied.get("rig_telemetry", {})
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_live_weather:1105")
	res["calendar_extra"] = applied.get("calendar_extra", {})
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_live_weather:1106")
	res["soundscape_state"] = applied.get("soundscape_state", {})
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_live_weather:1107")
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_live_weather:1109")
	return res


func _on_orchestrator_weather_changed(_mode: String, _snap: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	apply_live_weather_to_scene()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_orchestrator_weather_changed:1114")
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func _mount_audio_stack() -> void:
	var zzt := Time.get_ticks_usec()
	sound_bank = SoundBank.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1120")
	sound_bank.name = "SoundBank"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1121")
	add_child(sound_bank)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1122")
	sound_bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs_store, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1123")
	sound_bank.add_manifest("res://audio/moment_sounds.json")      # cloud AU: the dungeon kinds' moments, by their base names too
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1124")
	for beasts: String in ["creature_sounds", "mount_sounds", "deed_sounds"]:      # read by warm()'s thread, not in the frame that needs the first growl
		sound_bank.add_manifest("res://audio/%s.json" % beasts)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1126")
	if OS.get_environment("REALM_COLD_COMBAT") != "1":      # (first_blow_perf measures without)
		sound_bank.warm()

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1129")
	audio_bridge = WorldAudioBridge.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1130")
	audio_bridge.name = "WorldAudioBridge"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1131")
	add_child(audio_bridge)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1132")
	audio_bridge.setup(sound_bank, prefs_store, local_slot, valley_seed)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1134")
	caption_layer = CanvasLayer.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1135")
	caption_layer.name = "CaptionLayer"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1136")
	caption_layer.layer = 14   # UI spec layer table: captions sit under windows (30) and above the HUD
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1137")
	add_child(caption_layer)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1139")
	caption_strip = CaptionStrip.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1140")
	caption_strip.name = "CaptionStrip"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1141")
	caption_strip.player_slot = local_slot
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1142")
	caption_strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1143")
	caption_layer.add_child(caption_strip)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1145")
	audio_bridge.attach_caption_strip(caption_strip, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1146")
	if session != null and session.audio != null:
		audio_bridge.attach_material_audio(session.audio)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1148")
	if session != null:
		session.attach_m9_m11_m13_audio(sound_bank, audio_bridge)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1151")
	var init_biome := String(world.biome_id) if world != null else "temperate_meadow"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1152")
	audio_bridge.set_biome_ambience(init_biome, 0.0 if is_automated_mode() else 1.5, SoundBank.DEFAULT_AMBIENCE_DB)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_audio_stack:1153")
	WorldSound.mount(self, sound_bank, audio_bridge, valley_seed, local_slot)  # cloud AU: places, people, music, mix (game/audio/world)


func _mount_autosave() -> void:
	var zzt := Time.get_ticks_usec()
	autosave_manager = AutosaveManager.new(prefs_store, _effective_saves_root(), true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_autosave:1158")
	autosave_manager.autosave_completed.connect(_on_autosave_completed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_autosave:1159")
	_name_new_journey()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_autosave:1160")
	ValleyPlayLog.of(self)                # cloud T: the play log, kept only when he switched it on in Settings


## A journey's folder was named by its seed alone, and every player is offered the same seed first: his second New Journey
## saved over his first. A new journey takes the next free name; the name goes with it in every save's header.
func _name_new_journey() -> void:
	var zzt := Time.get_ticks_usec()
	if String(session_config.get("mode", "")) != "new_game" or _initial_load_path != "" or session == null or session.game_session == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _name_new_journey:1168")
	var named := session.game_session.world_id
	zzt = LoadTrace.zz(zzt, "living_valley.gd _name_new_journey:1169")
	var n := 2
	zzt = LoadTrace.zz(zzt, "living_valley.gd _name_new_journey:1170")
	while DirAccess.dir_exists_absolute(String(autosave_manager.resolve_world_dir(session.game_session.world_id).get("path", ""))):
		session.game_session.world_id = "%s-%d" % [named, n]
		n += 1


func _mount_hud_and_pause() -> void:
	var zzt := Time.get_ticks_usec()
	var lt := Time.get_ticks_usec()       # P1 perf: load-trace spans for the parts of this phase
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1177")
	hud = _ValleyHUD.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1178")
	hud.name = "ValleyHUD"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1179")
	hud.active_slot = local_slot
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1180")
	add_child(hud)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1181")
	LoadTrace.add("hud.valley_hud", lt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1182")
	lt = Time.get_ticks_usec()

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1184")
	hud_orchestrator = WorldHudOrchestrator.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1185")
	hud_orchestrator.name = "WorldHudOrchestrator"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1186")
	hud_orchestrator.player_slot = local_slot
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1187")
	hud_orchestrator.manage_mouse_mode = false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1188")
	add_child(hud_orchestrator)

	# WorldHudOrchestrator owns the single NoticeToastBar (strictly below CalendarHud)
	# while ValleyHUD stacks its Draidor Market Slate cleanly below the top-left Status Card.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1192")
	hud.set_external_orchestrator_active(true)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1194")
	LoadTrace.add("hud.orchestrator_built", lt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1195")
	lt = Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1196")
	pause_menu = _ValleyPauseMenu.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1197")
	pause_menu.name = "ValleyPauseMenu"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1198")
	pause_menu.scene = self
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1199")
	add_child(pause_menu)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1200")
	LoadTrace.add("hud.pause_menu", lt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1201")
	lt = Time.get_ticks_usec()

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1203")
	_bind_hud_orchestrator()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1204")
	LoadTrace.add("hud.orchestrator_bind", lt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1205")
	lt = Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1206")
	hud_orchestrator.connect_pause_menu(pause_menu)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1207")
	if not pause_menu.visibility_changed.is_connected(_on_pause_menu_visibility_changed):
		pause_menu.visibility_changed.connect(_on_pause_menu_visibility_changed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1209")
	hud_orchestrator.modal_state_changed.connect(_on_orchestrator_modal_state_changed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1210")
	hud_orchestrator.suppression_changed.connect(_on_orchestrator_suppression_changed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1211")
	hud_orchestrator.photo_mode_toggled.connect(_on_orchestrator_photo_mode_toggled)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1212")
	hud_orchestrator.season_almanac_toggled.connect(_on_season_almanac_toggled)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1213")
	_mount_spell_hud(_spells)  # ws6b: the spell HUD (shown while the staff is in hand)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1215")
	hud.refresh(session, world, current_camera_label(), _in_dungeon)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1216")
	LoadTrace.add("hud.spell_refresh", lt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_hud_and_pause:1217")
	hud_orchestrator.screens_host.build_first()          # journal, pack and map stand ready before the card lifts


func _bind_activity_stations() -> void:
	var zzt := Time.get_ticks_usec()
	if activity_stations == null or not is_instance_valid(activity_stations):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_activity_stations:1223")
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
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_activity_stations:1233")
	if not activity_stations.station_opened.is_connected(_on_activity_station_opened):
		activity_stations.station_opened.connect(_on_activity_station_opened)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_activity_stations:1235")
	if not activity_stations.station_closed.is_connected(_on_activity_station_closed):
		activity_stations.station_closed.connect(_on_activity_station_closed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_activity_stations:1237")
	if not activity_stations.station_action_executed.is_connected(_on_activity_station_action):
		activity_stations.station_action_executed.connect(_on_activity_station_action)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_activity_stations:1239")
	move_child(activity_stations, -1)


func _bind_road_encounters() -> void:
	var zzt := Time.get_ticks_usec()
	if road_encounters == null or not is_instance_valid(road_encounters):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_road_encounters:1245")
	road_encounters.bind_context({
		"world_seed": valley_seed,
		"local_slot": local_slot,
		"world": world,
		"session": session,
		"item_ledger": session.m9_world.item_ledger if (session != null and session.m9_world != null) else null,
		"gear_host": valley_gear,
		"sound_bank": sound_bank,
		"audio_bridge": audio_bridge,
		"caption_strip": caption_strip,
		"hud_orchestrator": hud_orchestrator,
		"skin_id": session.settlement_culture(session.active_settlement_id) if session != null else "hearthfolk",
	})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_road_encounters:1258")
	if not road_encounters.encounter_opened.is_connected(_on_road_encounter_opened):
		road_encounters.encounter_opened.connect(_on_road_encounter_opened)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_road_encounters:1260")
	if not road_encounters.encounter_closed.is_connected(_on_road_encounter_closed):
		road_encounters.encounter_closed.connect(_on_road_encounter_closed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_road_encounters:1262")
	if not road_encounters.encounter_action_executed.is_connected(_on_road_encounter_action):
		road_encounters.encounter_action_executed.connect(_on_road_encounter_action)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_road_encounters:1264")
	move_child(road_encounters, -1)


func _bind_wilderness_sites() -> void:
	var zzt := Time.get_ticks_usec()
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_wilderness_sites:1270")
	wilderness_sites.bind_context({
		"world_seed": valley_seed,
		"local_slot": local_slot,
		"world": world,
		"session": session,
		"item_ledger": session.m9_world.item_ledger if (session != null and session.m9_world != null) else null,
		"gear_host": valley_gear,
		"sound_bank": sound_bank,
		"audio_bridge": audio_bridge,
		"caption_strip": caption_strip,
		"hud_orchestrator": hud_orchestrator,
		"skin_id": session.settlement_culture(session.active_settlement_id) if session != null else "hearthfolk",
	})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_wilderness_sites:1283")
	if not wilderness_sites.site_opened.is_connected(_on_wilderness_site_opened):
		wilderness_sites.site_opened.connect(_on_wilderness_site_opened)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_wilderness_sites:1285")
	if not wilderness_sites.site_closed.is_connected(_on_wilderness_site_closed):
		wilderness_sites.site_closed.connect(_on_wilderness_site_closed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_wilderness_sites:1287")
	if not wilderness_sites.site_action_executed.is_connected(_on_wilderness_site_action):
		wilderness_sites.site_action_executed.connect(_on_wilderness_site_action)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_wilderness_sites:1289")
	move_child(wilderness_sites, -1)


func _build_orchestrator_sites() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_sites:1294")
	if session == null or session.valley_map == null:
		return out
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_sites:1296")
	var shut := ValleyRoadTravel.of(self).roads_shut()     # no trip to a town that is not there (the country off)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_sites:1297")
	var all_hids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_sites:1298")
	for h: Dictionary in session.valley_map.hamlets:
		all_hids.append(int(h["settlement_id"]))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_sites:1300")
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
			"name": String(h.get("name", ScreenWords.w("valley.living.hamlet"))),
			"kind": "settlement",
			"biome": LandOf.name_of(LandOf.of_settlement(session, sid)),
			"culture": String(h.get("culture", "hearthfolk")),
			"pos": norm_p, "pos_m": pos_m,
			"roads": neighbors,
			"population": int(h.get("population", 180)),
			"is_current": (not _in_dungeon) and (sid == session.active_settlement_id),
			"reachable": true,
			"no_road": shut if shut != "" or sid == session.active_settlement_id else ValleyRoadTravel.of(self).way_said(local_slot, sid).get("shut", ""),
			"way": "" if shut != "" or sid == session.active_settlement_id else ValleyRoadTravel.of(self).way_said(local_slot, sid).get("slow", ""),
			"badges": (h.get("alert_badges", []) as Array).duplicate(),  # cloud M part 4: what deeds did here
			"status": ValleyDeedConsequences._badge_text(h.get("alert_badges", [])).capitalize() if not (h.get("alert_badges", []) as Array).is_empty() else "",
		})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_sites:1327")
	for z: Dictionary in session.valley_map.zones:
		var zpos: Vector2 = z.get("pos_m", Vector2.ZERO)
		var znorm := Vector2(
			clampf((zpos.x + 1000.0) / 2000.0, 0.08, 0.92),
			clampf((zpos.y + 1000.0) / 2000.0, 0.08, 0.92)
		)
		var is_dung := String(z.get("kind", "")) == "dungeon"
		out.append({
			"id": 9900 + out.size(),
			"name": String(z.get("name", ScreenWords.w("valley.living.zone"))),
			"kind": "dungeon" if is_dung else "landmark",
			"biome": String(z.get("biome", "lakeland")).replace("_", " ").capitalize(),
			"culture": "dark" if is_dung else "hearthfolk",
			"pos": znorm, "pos_m": zpos,
			"roads": [session.active_settlement_id],
			"population": 0,
			"is_current": is_dung and _in_dungeon,
			"reachable": is_dung,             # the sanctuary is a name on the chart: no ground of this world is it yet
			"no_road": ValleyRoadTravel.word("map_near"),
			"status": ScreenWords.w("valley.living.flooded_reliquary") if is_dung else ScreenWords.w("valley.living.wild"),
		})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_sites:1348")
	return out


func _build_orchestrator_market_state() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_market_state:1354")
	var sid := session.active_settlement_id
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_market_state:1355")
	var pb := session.price_board(sid)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_market_state:1356")
	var goods: Array = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_market_state:1357")
	for r: Dictionary in pb.get("goods", []):
		var gsn := StringName(String(r.get("theme_id", "grain")))
		goods.append({
			"id": String(r.get("theme_id", "grain")),
			"label": String(r.get("label", ScreenWords.w("valley.living.grain"))),
			"base_cp": int(ValleySurfaces.BASE_PRICES.get(gsn, 12)),
			"price_cp": int(r.get("shop_buy_cp", 12)),
			"index_ratio": float(r.get("index_ratio", 1.0)),
			"stock": maxi(1, int(round(float(r.get("stock", 20.0)) / 50.0))),
			"cause": String(r.get("band", "fair")),
		})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_orchestrator_market_state:1368")
	return {
		"settlement_id": sid,
		"merchant_id": 3001 + _hamlet_idx,
		"market_name": ScreenWords.w("valley.living.market_slate", {"session": session.settlement_name(sid)}),
		"merchant_name": ScreenWords.w("valley.living.factor", {"session": session.settlement_name(sid)}),
		"culture": session.settlement_culture(sid),
		"licence": ScreenWords.w("valley.living.valley_charter", {"session": session.settlement_name(sid)}),
		"is_market_day": true,
		"is_fence": false,
		"closed": false,
		"merchant_coin": 420,
		"goods": goods,
	}


func _photo_mode_anchor() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_actor != null and is_instance_valid(player_actor):
		var ap := player_actor.global_position
		return {"anchor": ap + Vector3(0.0, 1.35, 0.0), "floor_y": ap.y}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _photo_mode_anchor:1387")
	return {"anchor": Vector3(0.0, 1.8, 0.0), "floor_y": 0.0}


func _player_atlas_grid_coords() -> Vector2i:
	var zzt := Time.get_ticks_usec()
	var base_gx := clampi(28 + _hamlet_idx * 4, 4, CartographySim.GRID_W - 5)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _player_atlas_grid_coords:1392")
	var base_gz := clampi(30 + (_hamlet_idx % 2) * 4, 4, CartographySim.GRID_H - 5)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _player_atlas_grid_coords:1393")
	if player_actor != null and is_instance_valid(player_actor) and world != null:
		var vp := world.vox(player_actor.global_position)
		var dx := clampi(int(round((vp.x - float(ValleyWorld.NX) * 0.5) / 64.0)), -8, 8)
		var dz := clampi(int(round((vp.z - float(ValleyWorld.NZ) * 0.5) / 64.0)), -8, 8)
		return Vector2i(clampi(base_gx + dx, 1, CartographySim.GRID_W - 2), clampi(base_gz + dz, 1, CartographySim.GRID_H - 2))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _player_atlas_grid_coords:1398")
	return Vector2i(base_gx, base_gz)


func _build_valley_music_context() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var in_combat := player_actor != null and is_instance_valid(player_actor) \
		and player_actor.fsm != null and player_actor.fsm.is_attack()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_valley_music_context:1404")
	var in_settlement := false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_valley_music_context:1405")
	if not _in_dungeon:
		if player_actor != null and is_instance_valid(player_actor) and world != null and world.anchors.has("green_centre"):
			var centre_w := world.world_pos(Vector3(world.anchors.green_centre))
			in_settlement = Vector2(player_actor.global_position.x - centre_w.x, player_actor.global_position.z - centre_w.z).length() <= 55.0
		else:
			in_settlement = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _build_valley_music_context:1411")
	return {
		"in_combat": in_combat,
		"threat": 0.85 if in_combat else (0.45 if _in_dungeon else 0.05),
		"in_dungeon": _in_dungeon,
		"in_dark_place": _dark_dread_override,
		"in_tavern": false,
		"in_settlement": in_settlement,
	}


func set_dark_dread_context(enabled: bool) -> void:
	var zzt := Time.get_ticks_usec()
	_dark_dread_override = enabled
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_dark_dread_context:1423")
	if hud_orchestrator != null:
		hud_orchestrator.update_music_context(_build_valley_music_context(), 0.0)


func _on_orchestrator_theme_changed(new_theme_id: String, _pack: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	active_theme_id = new_theme_id
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_orchestrator_theme_changed:1429")
	if session != null:
		session.set_theme_id(new_theme_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_orchestrator_theme_changed:1431")
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func _on_orchestrator_needs_mode(mode: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	if session != null:
		session.set_player_needs_mode(mode)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_orchestrator_needs_mode:1438")
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func _bind_hud_orchestrator() -> void:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null or session == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1445")
	var sid := session.active_settlement_id
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1446")
	var sname := session.settlement_name(sid)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1447")
	var cult := session.settlement_culture(sid)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1448")
	var actor_id := int(session.game_session.slots.person_of(local_slot)) if session.game_session != null else (1001 + local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1449")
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
		"biome_id": "underdeep" if _in_dungeon else (session.surface_biome(String(world.biome_id)) if world != null else session.active_hamlet_biome()),   # c-config: the journey's climate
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
		"defer_acoustics": "auto" if not _ready_done else false,  # P1 perf: the soundscape a few frames after load
		"music_context": _build_valley_music_context(),
		"photo_anchor_provider": Callable(self, &"_photo_mode_anchor"),
		"player_grid_provider": Callable(self, &"_player_atlas_grid_coords"),
		"route_open_map_to_atlas": false,      # one map: the key opens the drawn chart (ui/map); the old sheet of survey and sky is reached from it
		"on_theme_changed": Callable(self, &"_on_orchestrator_theme_changed"),
		"on_needs_mode": Callable(self, &"_on_orchestrator_needs_mode"),
		"on_weather_changed": Callable(self, &"_on_orchestrator_weather_changed"),
		"settlement_id": sid,
		"place_name": dungeon_place_name() if _in_dungeon else sname,
		"origin_culture": cult,
		"settlement_culture": cult,
		"is_dark_place": _in_dungeon,
		"is_rot_site": false,
		"sites": _build_orchestrator_sites(),
		"market_state": _build_orchestrator_market_state(),
		"travel_callback": Callable(self, &"_on_map_travel"),
		"opening_hook": ScreenWords.w("valley.living.every_deed_in_ripples_across", {"sname": sname}),
		"storage_dir": prefs_dir,
		"save_dir": _effective_saves_root(),
		"manage_mouse_mode": false,
		"gear_host": valley_gear,     # the pack's page: eating, reading and laying down act on this body (it had no host here)
	}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1499")
	ctx.merge(ValleyEconomyBinding.of(self).hub_ctx(), true)  # WS7: ledger, crafting, progression, one purse
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1500")
	if hud_orchestrator.acoustics_director != null and is_instance_valid(hud_orchestrator.acoustics_director):
		hud_orchestrator.acoustics_director.suppress_procedural_audio_in_live_play = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1502")
	if hud_orchestrator.music_director != null and is_instance_valid(hud_orchestrator.music_director):
		hud_orchestrator.music_director.suppress_procedural_stems_in_live_play = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1504")
	_register_hero_name()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1505")
	ValleyFirstHour.of(self).bind()  # cloud Z first hour: the goal line and the notices' gate, before the feed's first poll
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1506")
	hud_orchestrator.bind_world(ctx)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1507")
	_fill_map_page()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1508")
	_bind_pad_pages()
	# One map: the drawn chart of the interface lane (ui/map/chart_canvas.gd), on MapKnowledge. Cloud U's sheet of what the slot
	# knows (world/mapknow/known_land_page.gd) stands on the same page and is not bound (docs/cloud/z/OWNERS.md).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1511")
	if hud_orchestrator.acoustics_director != null and is_instance_valid(hud_orchestrator.acoustics_director):
		hud_orchestrator.acoustics_director.suppress_procedural_audio_in_live_play = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1513")
	if hud_orchestrator.music_director != null and is_instance_valid(hud_orchestrator.music_director):
		hud_orchestrator.music_director.suppress_procedural_stems_in_live_play = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1515")
	if hud_orchestrator.onboarding_overlay != null and is_instance_valid(hud_orchestrator.onboarding_overlay):
		hud_orchestrator.onboarding_overlay.set_suppressed_reason(&"live_clean_start", true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_hud_orchestrator:1517")
	if hud_orchestrator.dev_console != null:
		hud_orchestrator.dev_console.register_callback("on_tick", func(_delta: int, new_tick: int) -> void:
			if session != null:
				session.sync_weather_to_world("underdeep" if _in_dungeon else "", new_tick, true)
				apply_live_weather_to_scene()
			if hud_orchestrator != null:
				hud_orchestrator.update_calendar_from_tick(new_tick, dungeon_place_name() if _in_dungeon else session.settlement_name(), _current_calendar_weather_extra())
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


## Lane b-pad: the hub's header buttons and its X / Y (R / F) keys open this slot's Chronicle Book and Worldline,
## the gamepad's way to the pages F11 and F8 open.
func _bind_pad_pages() -> void:
	var zzt := Time.get_ticks_usec()
	var host: PlayerScreensHost = hud_orchestrator.screens_host if hud_orchestrator != null else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_pad_pages:1541")
	if host == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_pad_pages:1543")
	if ThemeTown.offers("page:book") and not host.chronicle_book_requested.is_connected(_on_hub_book_requested):
		host.chronicle_book_requested.connect(_on_hub_book_requested)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_pad_pages:1545")
	if ThemeTown.offers("page:worldline") and not host.worldline_requested.is_connected(_on_hub_worldline_requested):
		host.worldline_requested.connect(_on_hub_worldline_requested)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_pad_pages:1547")
	if ThemeTown.offers("page:ledger") and not host.ledger_requested.is_connected(_on_hub_ledger_requested):
		host.ledger_requested.connect(_on_hub_ledger_requested)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_pad_pages:1549")
	if ThemeTown.offers("page:codex") and not host.codex_requested.is_connected(_on_hub_codex_requested):
		host.codex_requested.connect(_on_hub_codex_requested)


func _on_hub_book_requested(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if slot == local_slot:
		action_toggle_book()


func _on_hub_worldline_requested(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if slot == local_slot:
		action_toggle_worldline_ledger()


func _on_hub_codex_requested(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if slot == local_slot:
		action_open_codex()


func _on_hub_ledger_requested(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if slot == local_slot:
		action_toggle_realm_ledger()


var _town_name: Translation = null   # the home town under the name players know (town_name.gd)


func _refresh_orchestrator_context() -> void:
	var zzt := Time.get_ticks_usec()
	_dress_orchestrator(0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _refresh_orchestrator_context:1578")
	_dress_orchestrator(1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _refresh_orchestrator_context:1579")
	_fill_orchestrator_pages()


## The pages' dress: the culture of the place, or the dark. `half` 0 the screens, 1 the HUD (each some 25 ms).
func _dress_orchestrator(half: int) -> void:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null or session == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dress_orchestrator:1586")
	var cult := session.settlement_culture(session.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dress_orchestrator:1587")
	if half == 0:
		hud_orchestrator.dress_screens(cult, cult, _in_dungeon, false)
	else:
		hud_orchestrator.dress_hud(cult, cult, _in_dungeon, false)


## What the pages show.
func _fill_orchestrator_pages() -> void:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null or session == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_orchestrator_pages:1597")
	var sid := session.active_settlement_id
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_orchestrator_pages:1598")
	var sname := dungeon_place_name() if _in_dungeon else session.settlement_name(sid)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_orchestrator_pages:1599")
	var cult := session.settlement_culture(sid)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_orchestrator_pages:1600")
	if session.chronicle != null:
		hud_orchestrator.update_calendar_from_chronicle(session.chronicle, sname, _current_calendar_weather_extra())
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_orchestrator_pages:1602")
	if hud_orchestrator.screens_host != null:
		# P1 perf: the pages are built on first open; these reach them then (or now, if built).
		var host := hud_orchestrator.screens_host
		var sites := _build_orchestrator_sites()
		host.with_screen(&"map", func(s: Control) -> void: (s as MapScreen).set_sites(sites), "sites")
		_fill_map_page()
		host.with_screen(&"chronicle", func(s: Control) -> void: (s as ChronicleViewerScreen).set_settlement(sid), "settlement")
		var actor_id := int(session.game_session.slots.person_of(local_slot)) if session.game_session != null else (1001 + local_slot)
		var ledger: Variant = ValleyEconomyBinding.of(self).ledger()
		var mstate: Variant = ValleyEconomyBinding.of(self).market_state()
		var chron: Variant = session.chronicle
		var nfeed: Variant = session.notice_feed
		var bus: Variant = session.game_session.bus if session.game_session != null else null
		var slot := local_slot
		var dk := _in_dungeon
		host.with_screen(&"market", func(s: Control) -> void: (s as MarketScreen).bind(
			slot, ledger, mstate, chron, nfeed, bus, actor_id, cult, dk, false), "bind")


const ChartSource := preload("res://ui/map/chart_source.gd")


## The map page's share of the world. At the journey's start as well as at each change of scene: it came with the first
## change only, and until then the page knew neither the journey's pins nor the ground.
func _fill_map_page() -> void:
	var zzt := Time.get_ticks_usec()
	if world == null or hud_orchestrator == null or hud_orchestrator.screens_host == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_map_page:1629")
	var host := hud_orchestrator.screens_host
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_map_page:1630")
	hud_orchestrator.chart_says = _chart_says
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_map_page:1631")
	var wpins := _map_world_pins()      # PLACES.md: the journey's pins and the waypoint (cloud U part 5: and the map's knowledge, region on or off)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_map_page:1632")
	host.with_screen(&"map", func(s: Control) -> void: (s as MapScreen).set_world_pins(wpins), "pins")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_map_page:1633")
	var home := ChartSource.Ground.of(world, "valley")      # home first: the page opens on it
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_map_page:1634")
	var country := func() -> void: ChartSource.Ground.of(world, "country")      # null with the region off; begun long before he opens the page
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_map_page:1635")
	if home == null or home.get(&"ready"):
		country.call()
	elif not home.has_meta(&"then_country"):
		home.set_meta(&"then_country", true)
		home.connect(&"drawn", country, CONNECT_ONE_SHOT)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _fill_map_page:1640")
	host.with_screen(&"map", func(s: Control) -> void: _bind_chart(s as MapScreen), "chart")


## What the atlas of the builders' console may say of the ground: the chart's words, the towns on its roads, a sea if there is one.
func _chart_says() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if world == null or session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _chart_says:1647")
	var sites := _build_orchestrator_sites()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _chart_says:1648")
	var towns: Array[String] = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _chart_says:1649")
	for s: Dictionary in sites:
		if String(s["kind"]) == "settlement":
			towns.append(String(s["name"]))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _chart_says:1652")
	return {"where": MapScreen.where_of(ChartSource.read(self, local_slot, sites)), "towns": towns, "sea": ChartSource.has_sea(world)}


## The map page draws the ground he walks, himself on it, the goal and his pin (ui/map/chart_source.gd).
func _bind_chart(page: MapScreen) -> void:
	var zzt := Time.get_ticks_usec()
	page.set_chart_source(func(sites: Array) -> Dictionary: return ChartSource.read(self, local_slot, sites) if world != null and session != null else {})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_chart:1658")
	if not page.has_meta(&"chart_bound"):
		page.set_meta(&"chart_bound", true)
		page.set_zoom_mode(MapScreen.ZOOM_LOCAL)          # it opens on the ground about him; the whole valley is one press away
		page.land_pinned.connect(func(slot: int, at: Vector2, label: String) -> void: ChartSource.set_pin(self, slot, at, label))
		page.land_unpinned.connect(func(slot: int) -> void: ChartSource.clear_pin(self, slot))
		page.land_surveyed.connect(func(slot: int) -> void: ChartSource.survey(self, slot))
		page.land_marked.connect(func(slot: int, kind: String) -> void: ChartSource.set_mark(self, slot, kind))
		page.land_unmarked.connect(func(slot: int, id: int) -> void: ChartSource.clear_mark(self, slot, id))


## Region on (PLACES.md): the local slot's map pins (world x, z in metres, as SettlementReasons lays them) and where
## its pinned quest leads now, on the map's 0..1 chart (the frame `_build_orchestrator_sites` uses).
func _map_world_pins() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _map_world_pins:1672")
	if session == null:
		return out
	zzt = LoadTrace.zz(zzt, "living_valley.gd _map_world_pins:1674")
	var to_chart := func(x: float, z: float) -> Vector2:
		return Vector2(clampf((x + 1000.0) / 2000.0, 0.02, 0.98), clampf((z + 1000.0) / 2000.0, 0.02, 0.98))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _map_world_pins:1676")
	if session.surfaces != null and session.surfaces.has_player(local_slot):
		for pin: Dictionary in (session.surfaces.player_state(local_slot).get("map_pins", []) as Array):
			var pv: Vector2i = pin.get("pos", Vector2i.ZERO)
			out.append({"label": String(pin.get("label", "")), "pos": to_chart.call(float(pv.x), float(pv.y)), "at": Vector2(pv), "kind": "pin"})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _map_world_pins:1680")
	for mp: Dictionary in MapKnowledge.of(session).world_pins(local_slot, int(session.chronicle.call(&"get_tick")) if session.chronicle != null else 0):  # cloud U part 5
		out.append({"label": String(mp["label"]), "pos": to_chart.call(float(mp["x"]), float(mp["z"])), "at": Vector2(float(mp["x"]), float(mp["z"])), "kind": String(mp["kind"])})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _map_world_pins:1682")
	var wp := SettlementReasons.waypoint(session, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _map_world_pins:1683")
	if not wp.is_empty():
		var p: Vector3 = wp["pos"]
		out.append({"label": String(wp.get("title", wp.get("label", ""))), "pos": to_chart.call(p.x, p.z), "at": Vector2(p.x, p.z), "kind": "waypoint"})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _map_world_pins:1686")
	return out


## The map page's "Travel here": the wayfarers' waystone's trip (its hours, its road, the town at its end), or why not.
func _on_map_travel(slot: int, site_id: int, _site: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyRoadTravel.of(self).trip_to(slot, site_id)


## Sets the player down at a hamlet of the roster, no hours spent (tests and tools), behind the card while it is built.
func _on_map_travel_requested(target_site_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_map_travel_requested:1698")
	var idx := hamlet_index_for(target_site_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_map_travel_requested:1699")
	if idx >= 0 and idx != _hamlet_idx:
		if hud_orchestrator != null:
			hud_orchestrator.close_screens()
		var h: Dictionary = session.valley_map.hamlets[idx]
		if world != null and world.region != null:
			_travel_to_hamlet(idx)             # the country is one world: the travel card is the pager's
		else:
			_behind_card(String(h["name"]), _road_words(idx), ScreenWords.w("valley.living.on_the_road"), _travel_to_hamlet.bind(idx))
	elif idx >= 0 and _in_dungeon:                # the village above the barrow he is in: up the stair again
		if hud_orchestrator != null:
			hud_orchestrator.close_screens()
		action_toggle_dungeon()
	elif target_site_id >= 9900:
		if hud_orchestrator != null:
			hud_orchestrator.close_screens()
		if not _in_dungeon:
			action_toggle_dungeon()


## Behind the launcher's card: the next village is being built (country off: 14 s in one call). Keys do nothing, blows pass
## through him, and nothing else is set out for.
var on_the_road := false


## Runs `job`, which builds the valley anew, behind the launcher's loading card. Without a launcher (tests, tools) at once.
func _behind_card(title: String, line: String, place: String, job: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	if on_the_road:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _behind_card:1727")
	var launcher := FlagonDoor.launcher_of(self)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _behind_card:1728")
	if launcher == null or not launcher.has_method(&"build_veiled"):
		job.call()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _behind_card:1731")
	if bool(launcher.call(&"is_veiled")):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _behind_card:1733")
	on_the_road = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _behind_card:1734")
	_revive_grace_t = maxf(_revive_grace_t, 0.5)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _behind_card:1735")
	sync_modal_input_state()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _behind_card:1736")
	launcher.call(&"build_veiled", title, line, place, _road_job.bind(job), _road_done)


func _road_job(job: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	job.call()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _road_job:1741")
	sync_modal_input_state()              # his body and his controls are new ones


func _road_done() -> void:
	var zzt := Time.get_ticks_usec()
	on_the_road = false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _road_done:1746")
	sync_modal_input_state()


## "Half a day on foot, and Draidor at the end of it."
func _road_words(idx: int) -> String:
	var zzt := Time.get_ticks_usec()
	var hs: Array[Dictionary] = session.valley_map.hamlets
	zzt = LoadTrace.zz(zzt, "living_valley.gd _road_words:1752")
	var here: Dictionary = hs[clampi(_hamlet_idx, 0, hs.size() - 1)]
	zzt = LoadTrace.zz(zzt, "living_valley.gd _road_words:1753")
	var far := (here["pos_m"] as Vector2).distance_to(hs[idx]["pos_m"] as Vector2)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _road_words:1754")
	var how := ScreenWords.w("valley.living.a_long_days_walk") if far > 1200.0 else (ScreenWords.w("valley.living.half_a_day_on_foot") if far > 500.0 else ScreenWords.w("valley.living.a_short_road"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _road_words:1755")
	return ScreenWords.w("valley.living.and_at_the_end_of_it", {"how": how, "name": String(hs[idx]["name"])})


func _run_boot_check() -> void:
	var zzt := Time.get_ticks_usec()
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1760")
	var v: Object = ch.call(&"view") if ch != null else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1761")
	var vw := VoxelWorld.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1762")
	var ms := MatterSim.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1763")
	var ts := TerrainStreamer.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1764")
	var nav := VoxelNav.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1765")
	var vol := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1766")
	var liq := VoxelLiquid.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1767")
	var ok := ch != null and v != null and vw != null and ms != null and ts != null and nav != null and vol != null and liq != null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1768")
	print("VALLEY_BOOT_CHECK %s data=%s chronicle=%s view=%s voxel_world=%s matter=%s streamer=%s nav=%s" % [
		"PASS" if ok else "FAIL", _DataRoot.dir(),
		"ok" if ch != null else "missing",
		"ok" if v != null else "missing",
		"ok" if vw != null else "missing",
		"ok" if ms != null else "missing",
		"ok" if ts != null else "missing",
		"ok" if nav != null else "missing",
	])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_boot_check:1777")
	get_tree().quit(0 if ok else 1)


func _resolve_valley_surface(actor: RigActor, at: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	if actor != null and actor.in_water:
		return VoxelPalette.Surface.SEEP
	zzt = LoadTrace.zz(zzt, "living_valley.gd _resolve_valley_surface:1783")
	if _in_dungeon:
		return VoxelPalette.Surface.STONE
	# B1 readers: the ground's material at the foot's world position, any page (docs/slice/b1/READERS.md item 1).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _resolve_valley_surface:1786")
	var ice := get_node_or_null(ValleyWeIce.NODE_NAME) as ValleyWeIce
	zzt = LoadTrace.zz(zzt, "living_valley.gd _resolve_valley_surface:1787")
	if ice != null and ice.carries(at):
		return VoxelPalette.Surface.GLASS
	zzt = LoadTrace.zz(zzt, "living_valley.gd _resolve_valley_surface:1789")
	var under := ValleyGround.surface_at(world, at)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _resolve_valley_surface:1790")
	if under in [int(VoxelPalette.Surface.SOIL), int(VoxelPalette.Surface.GRASS)]:      # cloud WE: what the weather left on it
		if WeatherActs.snow01(session) >= ValleyWeRoads.SNOW_FELT:
			return VoxelPalette.Surface.GRASS
		if WeatherActs.mud01(session) >= ValleyWeRoads.MUD_FELT and under == int(VoxelPalette.Surface.SOIL):
			return VoxelPalette.Surface.MUD
	zzt = LoadTrace.zz(zzt, "living_valley.gd _resolve_valley_surface:1795")
	return under


func _spawn_local_player() -> void:
	var zzt := Time.get_ticks_usec()
	if player_ctrl != null and is_instance_valid(player_ctrl):
		player_ctrl.queue_free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1801")
	if player_actor != null and is_instance_valid(player_actor):
		if audio_bridge != null and is_instance_valid(audio_bridge):
			audio_bridge.detach_actor(player_actor)
			if session != null and session.swim != null:
				audio_bridge.detach_swim(session.swim)
		if world != null:
			world.remove_player_body(player_actor)
		player_actor.queue_free()

	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1810")
	var sp: Vector3i = world.anchors.spawn_road
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1811")
	var spawn_w := world.world_pos(Vector3(float(sp.x) + 0.5, float(sp.y) + 0.35, float(sp.z) + 0.5))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1812")
	var mat := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1813")
	mat.vertex_color_use_as_albedo = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1814")
	mat.roughness = 0.94
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1815")
	var glow := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1816")
	glow.vertex_color_use_as_albedo = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1817")
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# The hero is the villagers' body at the villagers' size (scale 1.0), dressed in voxels (GearLayers).
	# P5: the character the player made (journey.creator; today's soldier hero without one).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1820")
	_ensure_gear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1821")
	var hero_desc: Dictionary = BodyMarks.spawn_desc(self, valley_gear.spawn_desc(CreatorJourney.hero_desc(session_config, local_slot, session)))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1822")
	player_actor = RigWorld.spawn_actor(world, spawn_w, PI, mat, glow, hero_desc, &"", 1001 + local_slot)
	# cloud SK magic: a new body counts its swings from one. The numbers kept from the body before a load would read its
	# first shot or spell as one already loosed, and swallow it (test_sk_magic_core MC7b).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1825")
	_last_swing_id_resolved = -1
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1826")
	_staff_blow_id = -1
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1827")
	_cast_press_id = -1
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1828")
	player_actor.slot = local_slot
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1829")
	player_actor.spared = PlaceMagic.spare.bind(weakref(self))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1830")
	_downed_t = -1.0                # a new body stands: a fall before the load is not this one's
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1831")
	world.add_player_body(player_actor)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1832")
	player_actor.downed.connect(func(info: Dictionary) -> void: _down_info = info)   # cloud T config: who downed him
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1833")
	_ValleyDefeat.reapply_wounds(player_actor, session.journey if session != null else {}, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1834")
	HeroVoice.mount(player_actor, local_slot)   # P5: the character's voice for the player's barks

	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1836")
	player_ctrl = PlayerController.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1837")
	player_ctrl.cameras = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1838")
	add_child(player_ctrl)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1839")
	player_ctrl.attach(player_actor, null, local_slot, {
		"prefs_store": prefs_store,
		"input_binder": input_binder,
	})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1843")
	player_ctrl.can_recapture_mouse = Callable(self, &"_can_recapture_live_mouse")
	# Camera numbers are PlayerController's own now (framed for a scale-1.0 hero); the valley adds nothing.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1845")
	player_ctrl.host_owns_weapon_swap = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1846")
	world.fight_ctrl_fn = _fighting_controller
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1847")
	player_ctrl.cam_pitch = PlayerController.TP_INITIAL_PITCH
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1848")
	player_ctrl.set_view(_starting_view())
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1849")
	player_ctrl.view_chosen = _keep_view
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1850")
	_bind_lock_on_and_aim_hud()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1851")
	if player_ctrl.cam != null and player_ctrl.cam.is_inside_tree():
		player_ctrl.cam.make_current()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1853")
	if not player_actor.executed.is_connected(_on_player_actor_executed):
		player_actor.executed.connect(_on_player_actor_executed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1855")
	if not player_actor.noise.is_connected(_on_player_actor_noise):
		player_actor.noise.connect(_on_player_actor_noise)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1857")
	_apply_active_weapon_loadout_to_player(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1858")
	call_deferred(&"_ensure_live_mouse_captured")

	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1860")
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.attach_actor(player_actor, "humanoid", "flesh", Callable(self, &"_resolve_valley_surface"))
		if session != null and session.swim != null:
			audio_bridge.attach_swim(session.swim, player_actor)

	# Keep HUD orchestrator, pause menu & activity stations at the end of the tree so modal _unhandled_input runs first.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1866")
	if hud_orchestrator != null and is_instance_valid(hud_orchestrator):
		move_child(hud_orchestrator, -1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1868")
	if pause_menu != null and is_instance_valid(pause_menu):
		move_child(pause_menu, -1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1870")
	if activity_stations != null and is_instance_valid(activity_stations):
		move_child(activity_stations, -1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1872")
	if road_encounters != null and is_instance_valid(road_encounters):
		move_child(road_encounters, -1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _spawn_local_player:1874")
	if wilderness_sites != null and is_instance_valid(wilderness_sites):
		move_child(wilderness_sites, -1)


## Cloud T config: the hero just went down; draw what he wakes to from the journey's defeat rules.
func _plan_defeat() -> void:
	var zzt := Time.get_ticks_usec()
	if player_actor == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1882")
	_defeat_seq += 1
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1883")
	var ov := preload("res://core/journey_knobs.gd").overrides_of(session) if session != null else {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1884")
	var coin := int(session.surfaces.coin_of(local_slot)) if session != null and session.surfaces != null else 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1885")
	var attacker: Variant = player_actor.find_actor(int(_down_info.get("attacker_id", 0))) if _down_info.has("attacker_id") else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1886")
	var traits: Dictionary = (attacker as RigActor).traits if attacker is RigActor else {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1887")
	var vk := StringName(_down_info.get("victor_kind", &"bandit"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1888")
	defeat_plan = _ValleyDefeat.resolve(vk, traits, ov, maxi(coin, 0), hash([valley_seed, local_slot, _defeat_seq]))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1889")
	defeat_plan = ValleyCaptive.plan(self, defeat_plan)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1890")
	_down_info = {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _plan_defeat:1891")
	if session != null and session.game_session != null:
		session.game_session.before_save = _settle_in_save


var _in_save := false                    # a save is being taken: what the fall brings asks for none of its own

func _settle_in_save() -> void:
	var zzt := Time.get_ticks_usec()
	_in_save = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _settle_in_save:1899")
	settle_fall()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _settle_in_save:1900")
	_in_save = false


## Cloud X: whoever saves or leaves while the hero lies there takes the fall with him. The save used to hold a man beaten
## and unpaid: loaded, he stood up where he had fallen. True when there was a fall to settle.
func settle_fall() -> bool:
	var zzt := Time.get_ticks_usec()
	if session != null and session.game_session != null and session.game_session.before_save == _settle_in_save:
		session.game_session.before_save = Callable()
	zzt = LoadTrace.zz(zzt, "living_valley.gd settle_fall:1908")
	if _downed_t < 0.0 and player_actor != null and is_instance_valid(player_actor) and player_actor.is_down():
		_downed_t = 0.0                    # he fell in this very tick, and nothing has counted it yet
		_plan_defeat()
	zzt = LoadTrace.zz(zzt, "living_valley.gd settle_fall:1911")
	if _downed_t < 0.0 or _bout_lost or ValleyPassage.is_running(self):
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd settle_fall:1913")
	_wake_from_defeat()
	zzt = LoadTrace.zz(zzt, "living_valley.gd settle_fall:1914")
	ValleyPassage.finish(self)
	zzt = LoadTrace.zz(zzt, "living_valley.gd settle_fall:1915")
	return true


## Cloud T config: the down is over; carry out the plan (purse, clock, wound) and say what happened. The plan's hours
## pass on the sky too (lane N time), behind the loading card: he stays down (_downed_t) until `_rise_from_defeat`.
func _wake_from_defeat() -> void:
	var zzt := Time.get_ticks_usec()
	if ValleyPassage.is_running(self):
		return                                 # one defeat, one consequence
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1923")
	if defeat_plan.is_empty():
		_plan_defeat()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1925")
	if ValleyJourneysEnd.wake(self, defeat_plan):
		return                                 # Ironman: a fall is a death; an heir takes up the road, or the journey is over
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1927")
	var fall := DelveLive.fall_story(self, defeat_plan)   # cloud DB: a fall in a site dungeon becomes the place's story
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1928")
	if not fall.is_empty():
		defeat_plan = fall
	elif not _in_dungeon:
		defeat_plan = ValleyWater.rescue(self, defeat_plan)   # lane N: beaten by the water: pulled out, at a price
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1932")
	var plan := defeat_plan
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1933")
	_ValleyDefeat.pay(plan, session, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1934")
	var minutes := int(plan.get("hours", 0)) * 60
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1935")
	if minutes > 0 and defeat_behind_fade:
		ValleyPassage.go(self, minutes, ScreenWords.w(_ValleyDefeat.HOURS_TITLE), ScreenWords.w(_ValleyDefeat.HOURS_LINE), _rise_from_defeat.bind(plan))
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1938")
	ValleyOrientation.pass_minutes(self, minutes)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_from_defeat:1939")
	_rise_from_defeat(plan)


## An Ironman journey's hero was struck down in a place that is no part of the valley (the Sunken Vault): he is brought here
## to what that means (ValleyJourneysEnd).
func fell_elsewhere(victor: StringName, where: String) -> void:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or _downed_t >= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd fell_elsewhere:1947")
	player_actor._down()
	zzt = LoadTrace.zz(zzt, "living_valley.gd fell_elsewhere:1948")
	_down_info = {"victor_kind": victor}
	zzt = LoadTrace.zz(zzt, "living_valley.gd fell_elsewhere:1949")
	_downed_t = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd fell_elsewhere:1950")
	_plan_defeat()
	zzt = LoadTrace.zz(zzt, "living_valley.gd fell_elsewhere:1951")
	defeat_plan["place"] = where


## The dead leave the road (ValleyJourneysEnd): out from below, whoever fought him back at his post, then `heir` puts the
## next of the family on their feet at home.
func rise_from_death(heir: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	_downed_t = -1.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd rise_from_death:1958")
	defeat_plan = {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd rise_from_death:1959")
	_foes_stand_down()
	zzt = LoadTrace.zz(zzt, "living_valley.gd rise_from_death:1960")
	if _in_dungeon:
		action_toggle_dungeon(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd rise_from_death:1962")
	heir.call()
	zzt = LoadTrace.zz(zzt, "living_valley.gd rise_from_death:1963")
	_revive_grace_t = DEFEAT_WAKE_GRACE_S
	zzt = LoadTrace.zz(zzt, "living_valley.gd rise_from_death:1964")
	_hud_last_sig = ""


## Whoever felled him lets him be: below ground each goes back to its post (the dead stay dead, what he opened stays open),
## in the open the camp, the pack and a lair's beasts walk home.
func _foes_stand_down() -> void:
	var zzt := Time.get_ticks_usec()
	var df := _dungeon_foes()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _foes_stand_down:1971")
	if df == null:
		df = _wild_foes()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _foes_stand_down:1973")
	if df != null:
		df.stand_down(local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _foes_stand_down:1975")
	if combat_encounters != null and is_instance_valid(combat_encounters):
		combat_encounters.stand_down()


func _rise_from_defeat(plan: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_foes_stand_down()                     # while he is still among them: they are asked for by where he stands
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1981")
	_downed_t = -1.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1982")
	_hud_last_sig = ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1983")
	last_defeat = _ValleyDefeat.rise(plan, player_actor, session, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1984")
	defeat_plan = {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1985")
	DelveLive.after_fall(self, last_defeat)   # cloud DB: out by the mouth, remembered
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1986")
	DbBossLive.forget(session)                # and the boss he fell to rests
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1987")
	if hud != null:
		hud.show_toast(String(last_defeat.get("text", ScreenWords.w("valley.living.you_get_back_on_your_feet"))))
		if String(last_defeat.get("wound_text", "")) != "":
			hud.show_toast(String(last_defeat["wound_text"]))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1991")
	_rising = defeat_behind_fade
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1992")
	if bool(last_defeat.get("held", false)):
		ValleyCaptive.of(self).begin(self)     # tied up in the camp of those who felled him (valley_captive.gd)
		_revive_grace_t = DEFEAT_WAKE_GRACE_S
		last_defeat["woke"] = "held"
		last_defeat["woke_at"] = player_actor.global_position
	else:
		_wake_clear_of_foes()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rise_from_defeat:1999")
	_rising = false


## Cloud X (QA audit 1 round 2 #2): one defeat is one consequence. The hero does not wake among the foes that downed
## him (he went down again within seconds: rescued, then downed on the barrow stair; robbed twice): below ground he is
## carried up the stair; in the open the one who rescued him or patched him up brings him to the town's green, any
## other outcome leaves him at least DEFEAT_SAFE_M from every foe in sight on the way home; the valley's own camp and
## pack stand down and walk home. The grace after the wake is DEFEAT_WAKE_GRACE_S. Where he woke is in last_defeat.
const DEFEAT_SAFE_M := 45.0
const DEFEAT_WAKE_GRACE_S := 8.0


func _wake_clear_of_foes() -> void:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or world == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_clear_of_foes:2014")
	var woke := "where_fell"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_clear_of_foes:2015")
	if not (last_defeat.get("delve", {}) as Dictionary).is_empty():
		woke = "delve_mouth"          # cloud DB: the fall's story set him down at the site's mouth, clear of those below
	elif _in_dungeon:
		action_toggle_dungeon()
		woke = "barrow_stair"
	else:
		var p := player_actor.global_position
		var town: Vector3 = world.player_spawn
		var foe_at: Array = []
		for r: Variant in _lock_on_candidates(local_slot):
			if r is Dictionary and (r as Dictionary).get("pos") is Vector3 and bool((r as Dictionary).get("valid", true)) \
					and ((r as Dictionary)["pos"] as Vector3).distance_to(p) < DEFEAT_SAFE_M * 2.0:
				foe_at.append((r as Dictionary)["pos"])
		var to := Vector3.INF
		# One owner of where he wakes: a fall in a site dungeon is that place's story (cloud DB, DelveLive.after_fall
		# brought him out by the mouth he went in by); only foes in sight still move him on.
		var delve := not (last_defeat.get("delve", {}) as Dictionary).is_empty()
		if delve:
			woke = "site_mouth"
		if last_defeat.get("wake_at") is Vector3:                # lane N: where his rescuer laid him down
			to = last_defeat["wake_at"]
			woke = "bank"
		elif String(last_defeat.get("outcome", "")) in ["rescued", "debt"] and not delve:
			to = town
			woke = "town"
		elif not foe_at.is_empty():
			var flat := Vector2(town.x - p.x, town.z - p.z)
			var dir := flat.normalized() if flat.length() > 1.0 else Vector2(0.0, 1.0)
			var d := 4.0
			while d < flat.length() and d < 240.0:
				var q := Vector3(p.x + dir.x * d, 0.0, p.z + dir.y * d)
				var clear := true
				for fp: Vector3 in foe_at:
					if Vector2(fp.x - q.x, fp.z - q.z).length() < DEFEAT_SAFE_M:
						clear = false
						break
				if clear:
					to = q
					break
				d += 4.0
			woke = "away"
			if to == Vector3.INF:
				to = town
				woke = "town"
		if to != Vector3.INF:
			to.y = float(world.ground_y_at(to.x, to.z)) + 0.1
			world.teleport_player(player_actor, to)
			player_actor.velocity = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_clear_of_foes:2063")
	_revive_grace_t = DEFEAT_WAKE_GRACE_S
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_clear_of_foes:2064")
	last_defeat["woke"] = woke
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_clear_of_foes:2065")
	last_defeat["woke_at"] = player_actor.global_position


## The view he chose by the key is his Camera View setting from then on: quit and Continue, and a quick load, open in it (QA, V189).
func _keep_view(view: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	if prefs_store == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _keep_view:2072")
	prefs_store.set_pref(local_slot, "camera.perspective", "first_person" if view == &"fp" else "third_person")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _keep_view:2073")
	prefs_store.save_slot(local_slot)


## The player's `camera.perspective` pref: third person by default, first person when he chose it.
func _starting_view() -> StringName:
	var zzt := Time.get_ticks_usec()
	if prefs_store != null and prefs_store.has_pref("camera.perspective") \
			and String(prefs_store.get_pref(local_slot, "camera.perspective")) == "first_person":
		return &"fp"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _starting_view:2081")
	return &"tp"


## Whose fight opens the crowns before the lens (ValleyWorld._clear_fight).
func _fighting_controller() -> PlayerController:
	var zzt := Time.get_ticks_usec()
	return player_ctrl if is_instance_valid(player_ctrl) else null


func _lock_on_candidates(p_slot: int = 0) -> Array:
	var zzt := Time.get_ticks_usec()
	if _in_dungeon:
		var df := _dungeon_foes()
		return df.get_lock_on_candidates(p_slot) if df != null else []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _lock_on_candidates:2093")
	if combat_encounters == null or not is_instance_valid(combat_encounters):
		return []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _lock_on_candidates:2095")
	var rows := combat_encounters.get_lock_on_candidates(p_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _lock_on_candidates:2096")
	var wf := _wild_foes()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _lock_on_candidates:2097")
	if wf != null:
		rows = rows + wf.get_lock_on_candidates(p_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _lock_on_candidates:2099")
	return rows


## WS8: the barrow's occupants while the player is inside the dungeon, else null.
func _dungeon_foes() -> DungeonBestiary:
	var zzt := Time.get_ticks_usec()
	if not _in_dungeon or world == null or player_actor == null:
		return null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_foes:2106")
	return world.bestiary_at(player_actor.global_position)   # a site level's own occupants in its slot, else the barrow's


## The monsters' lair of the open country the player has to do with (WildMonsters), or null.
func _wild_foes() -> WildBestiary:
	var zzt := Time.get_ticks_usec()
	if _in_dungeon or world == null or player_actor == null or world.wild_monsters == null or not is_instance_valid(world.wild_monsters):
		return null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wild_foes:2113")
	return world.wild_monsters.foes_at(player_actor.global_position)


## WS8: what the player's blows resolve against: the barrow's occupants inside the dungeon, the valley's
## encounters outside. Both answer get_lock_on_candidates and apply_player_melee_hit the same way.
func _melee_foes() -> Variant:
	var zzt := Time.get_ticks_usec()
	if _in_dungeon:
		return _dungeon_foes()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _melee_foes:2121")
	var ce_ok := combat_encounters != null and is_instance_valid(combat_encounters)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _melee_foes:2122")
	var wf := _wild_foes()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _melee_foes:2123")
	if wf != null and not (ce_ok and combat_encounters.is_player_in_combat(local_slot) and not wf.is_player_in_combat(local_slot)):
		return wf
	zzt = LoadTrace.zz(zzt, "living_valley.gd _melee_foes:2125")
	return combat_encounters if ce_ok else null


## WS8: one combat frame inside the dungeon (the valley's frame is in _tick_live_combat). The occupants' blows land
## through RigActor.receive_hit, as the bandits' do; their hits and the hero's report to the same HUD handlers.
func _tick_dungeon_foes(dt: float, frozen: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var df := _dungeon_foes()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_dungeon_foes:2132")
	if df != null:
		_tick_foes(df, dt, frozen)


## One combat frame of one set of occupants: a dungeon's, or a lair's in the open country.
func _tick_foes(df: DungeonBestiary, dt: float, frozen: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if not df.combat_hit.is_connected(_on_combat_hit):
		df.combat_hit.connect(_on_combat_hit)
		df.enemy_attack_resolved.connect(_on_enemy_attack_resolved)
		df.stirring.connect(_on_foe_stirring)
		df.notice.connect(func(t: String) -> void:
			if hud != null:
				hud.show_toast(t))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_foes:2145")
	if _load_grace_t > 0.0 and not world.is_held(player_actor):
		_load_grace_t = 0.0 if player_actor.fsm != null and player_actor.fsm.is_attack() else _load_grace_t - dt
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_foes:2147")
	var we := WeWeatherLife.on(self) if df is WildBestiary else null      # under the ground there is no weather
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_foes:2148")
	var res := df.tick_combat(dt, [{
		"scent": we.scent() if we != null else 1.0,
		"slot": local_slot, "actor": player_actor,
		"untouchable": _downed_t >= 0.0 or _revive_grace_t > 0.0 or card_hold(), "gait": WildlifeHerds.gait_of(player_actor),
	}], frozen or SiteDescent.is_waiting(self) or _load_grace_t > 0.0)     # cloud DB: behind the loading card of a stair nobody strikes him, nor in the moment after a load
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_foes:2153")
	if float(res.get("player_damage_applied", 0.0)) > 0.0:
		_hud_last_sig = ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_foes:2155")
	if _downed_t < 0.0 and player_actor.is_down():
		_downed_t = 0.0
		_plan_defeat()
		if player_ctrl != null and player_ctrl.lock != null:
			player_ctrl.lock.clear()
		_hud_last_sig = ""


## A spider moves on its web above him: he hears it from where it hangs, and a caption says it.
func _on_foe_stirring(id: String, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var df := _dungeon_foes()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_foe_stirring:2166")
	if df == null or ai_director == null or ai_director.voices == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_foe_stirring:2168")
	for rec: Dictionary in df.occupants:
		if String(rec.id) == id:
			ai_director.voices.cry("hoard_keeper" if float(rec.get("rouse_t", -1.0)) >= 0.0 else String(rec.species), "stir", at)
			return


func _bind_lock_on_and_aim_hud() -> void:
	var zzt := Time.get_ticks_usec()
	if player_ctrl != null and player_ctrl.lock != null:
		player_ctrl.lock.add_provider(Callable(self, &"_lock_on_candidates"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_lock_on_and_aim_hud:2177")
	if aim_hud == null or not is_instance_valid(aim_hud):
		aim_hud = AimHudAdapter.new(local_slot)
		add_child(aim_hud)
		# The UI track's HUD widget takes over as soon as the HUD offers one.
		if hud != null:
			aim_hud.bind_widget(hud)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_lock_on_and_aim_hud:2183")
	if combat_feedback_vfx == null or not is_instance_valid(combat_feedback_vfx):
		combat_feedback_vfx = CombatFeedbackVfx.new()
		add_child(combat_feedback_vfx)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_lock_on_and_aim_hud:2186")
	if combat_feel == null:
		combat_feel = CombatFeelHooks.new().bind(self, local_slot)


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not _ready_done or session == null or world == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2193")
	_unsaved_s += dt
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2194")
	if _in_dungeon:
		site_dungeon_room_tick(dt)
		site_dungeon_trap_tick()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2197")
	_dungeon_ahead_tick(dt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2198")
	_sync_form_vfx(dt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2199")
	if player_actor != null and is_instance_valid(player_actor):
		var sst: Dictionary = session.swim.state_of(local_slot)
		var hearth_w := ValleyGround.on_ground(world, ValleyWorld.SWIM_HEARTH_VOX)   # B1 readers: on the ground, not at GROUND_Y
		var near_h := (not _in_dungeon) and (player_actor.global_position.distance_to(hearth_w) < 4.5 or ValleyWorks.of(self).near_hearth(player_actor.global_position))  # lane DG: or a fire he built
		var amb_temp := 8.0 if _in_dungeon else WeatherActs.air_c(session)
		var rain_lvl := 0.0
		if (not _in_dungeon) and session.weather_sim != null and (session.weather_sim.weather_state in ["rain", "storm"]):
			rain_lvl = clampf(float(session.weather_sim.precipitation_bps) / 10000.0, 0.0, 1.0)
		if ValleyHouseInside.sheltered(self):       # lane N V118: under his own roof
			rain_lvl = 0.0
			near_h = near_h or ValleyHouseInside.by_fire(self)
			amb_temp = maxf(amb_temp, 13.0)      # walls keep the frost out; the fire does the rest
		session.needs.tick_slot(local_slot, dt, ValleyNeeds.body_env(self, local_slot, {      # lane N cold: at the body's pace
			in_water = bool(sst.get("in_water", false)),
			submersion = float(sst.get("submersion", 0.0)),
			rain = rain_lvl,
			ambient_temp_c = amb_temp,
			insulation = ValleyWeRoads.insulation_of(self, local_slot) + ValleyNeeds.of(self).meal_warmth,      # cloud WE: what he wears; cloud W: a hot meal
			near_hearth = near_h,
			hearth_strength = 1.5 if near_h else 0.0,
			heat_load = ValleyOpenSky.load_of(self),      # cloud WE: the open country's sun
		}))
		# lane N needs: player.needs = full drains on the game clock in ValleyNeeds (scenes/valley/n/valley_needs.gd)
		if near_h != _last_near_hearth:
			_last_near_hearth = near_h
			if hud_orchestrator != null:
				hud_orchestrator.sync_soundscape_from_weather(
					"",
					SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR if near_h else &"",
					near_h,
					true
				)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2231")
	world.pump_streamer(1, 2000)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2232")
	_look_t += dt
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2233")
	if _look_t > 2.0 and not _in_dungeon and world.region != null and world.region.look != null and player_actor != null and is_instance_valid(player_actor):
		_look_t = 0.0                      # cloud L looks: re-apply sky, weather and sound when the biome blend moves
		if world.region.look.viewer_key(player_actor.global_position) != _look_key or (_weather_carry != null and _weather_carry.pending != ""):
			apply_live_weather_to_scene()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2237")
	if not _in_dungeon and road_encounters != null and is_instance_valid(road_encounters) and road_encounters.auto_tick_enabled:
		road_encounters.tick_encounters(dt)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2240")
	_tick_live_combat(dt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2241")
	ValleyWarBand.of(self).frame(dt)  # P5 war band: the band's bodies, orders and fights (game/combat/warband)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2242")
	if ThemeTown.runs("siege"):
		ValleySiege.of(self).frame(dt)  # a Chronicle siege of the walked town: camp, shortage, the four answers
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2244")
	if not _in_dungeon:
		ValleyLife.of(self).tick(self, dt)  # B2 cloud X: the life systems' own frame (skills, factions, companions, property, law)
		ValleyWeatherFire.of(self).tick(dt)  # cloud WE: lightning, and sparks carried from roof to roof
	else:
		ValleyMagicLife.of(self).on_valley_tick(self, dt)  # cloud SK magic: spells on bodies run on underground too
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2249")
	if ai_director != null and is_instance_valid(ai_director):
		ai_director.tick(dt, _in_dungeon)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2251")
	if not _in_dungeon:
		_deeds_presenter().tick(dt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2253")
	ValleyOrientation.of(self).tick(dt)  # prod-quest: the orientation questline (card, journal, events)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2254")
	ValleyAwareness.of(self).tick(dt)  # cloud T: the awareness eye
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2255")
	ValleyFirstHour.of(self).tick(dt)  # cloud Z first hour: one goal on screen, notices paced (data/ui/first_hour.json)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2256")
	_sync_district_banner(false)

	# Advance host AutosaveManager timer & flush any pending autosave cleanly at tick boundary.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2259")
	if autosave_manager != null and enable_autosave and not is_automated_mode() and session.game_session != null:
		# A save falls neither in a defeat nor in its wake: it waits out the grace (ValleyPassage).
		var combat_busy := _downed_t >= 0.0 or _revive_grace_t > 0.0 or (player_actor != null and is_instance_valid(player_actor) \
			and player_actor.fsm != null and player_actor.fsm.is_attack()) \
			or (combat_encounters != null and is_instance_valid(combat_encounters) and combat_encounters.is_player_in_combat(local_slot)) \
			or (_wild_foes() != null and _wild_foes().is_player_in_combat(local_slot))
		autosave_manager.set_slot_blocked(local_slot, AutosaveManager.BLOCK_COMBAT, combat_busy)
		autosave_manager.tick_timer(dt, session.game_session)
		if autosave_manager.has_pending() and autosave_manager.can_trigger_now() and not _save_may_wait():
			_unsaved_when_taken = _unsaved_s
			autosave_manager.flush_pending(session.game_session, {
				"label": ScreenWords.w("valley.living.autosave", {"session": session.settlement_name()}),
				"background": autosave_behind_play,
			})

	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2274")
	_hud_accum += dt
	zzt = LoadTrace.zz(zzt, "living_valley.gd _process:2275")
	if _hud_accum >= 0.25:
		_hud_accum = 0.0
		_refresh_hud_if_dirty()
		if hud_orchestrator != null and session.chronicle != null:
			hud_orchestrator.update_calendar_from_chronicle(
				session.chronicle,
				dungeon_place_name() if _in_dungeon else session.settlement_name(),
				_current_calendar_weather_extra()
			)
			hud_orchestrator.update_music_context(_build_valley_music_context(), 0.25)
			if hud_orchestrator.acoustics_director != null and is_instance_valid(hud_orchestrator.acoustics_director):
				var was_m := AudioServer.is_bus_mute(0)
				hud_orchestrator.acoustics_director.tick(0.25)
				if was_m or DisplayServer.get_name() == "headless":
					AudioServer.set_bus_mute(0, true)


func toggle_camera_view() -> void:
	var zzt := Time.get_ticks_usec()
	if player_ctrl != null:
		player_ctrl.toggle_view()
	zzt = LoadTrace.zz(zzt, "living_valley.gd toggle_camera_view:2295")
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


# ================================================================== Modal & Mutual Suppression Sync

func _is_any_modal_open() -> bool:
	var zzt := Time.get_ticks_usec()
	var p_open := pause_menu != null and pause_menu.visible
	zzt = LoadTrace.zz(zzt, "living_valley.gd _is_any_modal_open:2303")
	var h_open := hud != null and hud.is_any_overlay_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _is_any_modal_open:2304")
	var s_open := activity_stations != null and is_instance_valid(activity_stations) and activity_stations.is_modal_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _is_any_modal_open:2305")
	var e_open := is_road_encounter_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _is_any_modal_open:2306")
	var w_open := is_wilderness_site_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _is_any_modal_open:2307")
	var o_open := hud_orchestrator != null and hud_orchestrator.is_any_modal_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _is_any_modal_open:2308")
	return p_open or h_open or s_open or e_open or w_open or o_open or _exchange_open() or ValleyOrientation.is_asking(self) or on_the_road or ValleyAnvil.is_on(self)


## True while something open closes itself on the back key: a talk, a card, a station, an encounter, a trade window,
## the road's question. The pause menu asks this before it opens, so it never comes up over them, whatever the order
## of the nodes in the tree.
func back_is_taken() -> bool:
	var zzt := Time.get_ticks_usec()
	return is_road_encounter_open() or is_wilderness_site_open() or _exchange_open() or ValleyOrientation.is_asking(self) or ValleyAnvil.is_on(self) \
		or (activity_stations != null and is_instance_valid(activity_stations) and activity_stations.is_modal_open()) \
		or (pillar_hub != null and is_instance_valid(pillar_hub) and pillar_hub.is_card_open()) \
		or (hud_orchestrator != null and (hud_orchestrator.is_dialogue_open() or hud_orchestrator.is_interaction_card_open()))


## Play review 7 (lane N fights): a card, the talk panel, a road encounter's or a wild site's card, or the start
## choice is open. While it is, nobody strikes the player: hostile brains hold (no new blow, no noticing him) and a
## blow already in the air passes through (ValleyCombatEncounters row "held"; a lair's beasts take him as untouchable).
## So too under the loading card (a load, an arrival), until his ground is live: a caster began his spell at him meanwhile.
func card_hold() -> bool:
	var zzt := Time.get_ticks_usec()
	return (world != null and is_instance_valid(world) and player_actor != null and world.is_held(player_actor)) \
		or (hud_orchestrator != null and (hud_orchestrator.is_interaction_card_open() or hud_orchestrator.is_dialogue_open())) \
		or is_road_encounter_open() or is_wilderness_site_open() or ValleyOrientation.is_asking(self) or ValleyAnvil.is_on(self)


## Items lane: a body, a chest or a keeper's boards are open.
func _exchange_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return valley_gear != null and is_instance_valid(valley_gear) and valley_gear.is_exchange_open()


func sync_modal_input_state(recapture_mouse := true) -> void:
	var zzt := Time.get_ticks_usec()
	var pause_open := pause_menu != null and pause_menu.visible
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2338")
	var valley_overlay_open := hud != null and hud.is_any_overlay_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2339")
	var station_open := activity_stations != null and is_instance_valid(activity_stations) and activity_stations.is_modal_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2340")
	var encounter_open := is_road_encounter_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2341")
	var wild_open := is_wilderness_site_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2342")
	var photo_open := hud_orchestrator != null and hud_orchestrator.is_photo_mode_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2343")
	var codex_open := hud_orchestrator != null and hud_orchestrator.is_codex_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2344")
	var notice_open := hud_orchestrator != null and hud_orchestrator.is_notice_board_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2345")
	var atlas_open := hud_orchestrator != null and hud_orchestrator.is_atlas_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2346")
	var orch_modal_open := hud_orchestrator != null and (
		hud_orchestrator.is_screens_open() or hud_orchestrator.is_dev_console_open()
		or photo_open or codex_open or notice_open or atlas_open
		or hud_orchestrator.is_interaction_card_open()
	)
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2351")
	var talk_open := hud_orchestrator != null and hud_orchestrator.is_dialogue_open()  # WS3: the talk panel
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2352")
	var choice_open := ValleyOrientation.is_asking(self)  # prod-first-look: the start choice
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2353")
	var exchange_open := _exchange_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2354")
	var anvil_on := ValleyAnvil.is_on(self)               # cloud W: at the anvil his keys are the work's
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2355")
	var any_modal := anvil_on or on_the_road or exchange_open or pause_open or valley_overlay_open or station_open or encounter_open or wild_open or orch_modal_open or talk_open or choice_open

	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2357")
	if hud != null:
		hud.set_suppressed(anvil_on or exchange_open or pause_open or orch_modal_open or station_open or encounter_open or wild_open or choice_open)
		hud.set_dialogue_open(talk_open)   # P4: the talk panel takes the layout's dialogue region

	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2361")
	if hud_orchestrator != null:
		if hud_orchestrator.onboarding_overlay != null:
			hud_orchestrator.onboarding_overlay.set_suppressed_reason(&"valley_overlay", valley_overlay_open or station_open or encounter_open or wild_open or choice_open)
		if hud_orchestrator.notice_toast_bar != null:
			hud_orchestrator.notice_toast_bar.set_suppressed(valley_overlay_open or hud_orchestrator.is_hud_suppressed())
		if hud_orchestrator.screens_host != null:
			hud_orchestrator.screens_host.input_enabled = (
				(not anvil_on) and (not pause_open) and (not valley_overlay_open) and (not station_open) and (not encounter_open) and (not wild_open)
				and (not hud_orchestrator.is_dev_console_open())
				and (not photo_open) and (not codex_open) and (not notice_open) and (not atlas_open) and (not choice_open) and (not exchange_open)
			)

	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2373")
	if caption_strip != null:
		caption_strip.set_suppressed(pause_open or photo_open or atlas_open or codex_open or notice_open or station_open or encounter_open or wild_open)

	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2376")
	if player_ctrl != null:
		player_ctrl.input_enabled = not any_modal
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2378")
	if aim_hud != null and is_instance_valid(aim_hud):
		aim_hud.set_suppressed(any_modal or (hud_orchestrator != null and hud_orchestrator.is_hud_suppressed()))

	# The cursor: one reason per open modal, held on the slot's MouseCaptureOwner. It is the only thing
	# that writes the OS cursor; `recapture_mouse` is kept for callers and no longer needed (closing the
	# last modal recaptures by itself).
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2384")
	var mo := MouseCaptureOwner.of(self, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd sync_modal_input_state:2385")
	if mo != null:
		mo.os_writes_enabled = not is_automated_mode()
		mo.set_reason(&"pause", self, pause_open)
		mo.set_reason(&"exchange", self, exchange_open)
		mo.set_reason(&"valley_overlay", self, valley_overlay_open)
		mo.set_reason(&"station", self, station_open)
		mo.set_reason(&"road_encounter", self, encounter_open)
		mo.set_reason(&"wilderness_site", self, wild_open)
		mo.set_reason(&"photo", self, photo_open)
		mo.set_reason(&"codex", self, codex_open)
		mo.set_reason(&"notice_board", self, notice_open)
		mo.set_reason(&"atlas", self, atlas_open)
		mo.set_reason(&"screen", self, hud_orchestrator != null and hud_orchestrator.is_screens_open())
		mo.set_reason(&"console", self, hud_orchestrator != null and hud_orchestrator.is_dev_console_open())
		mo.set_reason(&"dialogue", self, talk_open)
		mo.set_reason(&"road_choice", self, choice_open)


func _close_activity_station_if_open() -> void:
	var zzt := Time.get_ticks_usec()
	if activity_stations != null and is_instance_valid(activity_stations) and activity_stations.is_modal_open():
		activity_stations.close_station(false)


func _close_road_encounter_if_open() -> void:
	var zzt := Time.get_ticks_usec()
	if road_encounters != null and is_instance_valid(road_encounters) and road_encounters.is_modal_open():
		road_encounters.close_encounter(false)


func _close_wilderness_site_if_open() -> void:
	var zzt := Time.get_ticks_usec()
	if wilderness_sites != null and is_instance_valid(wilderness_sites) and wilderness_sites.is_modal_open():
		wilderness_sites.close_site(false)


func _on_pause_menu_visibility_changed() -> void:
	var zzt := Time.get_ticks_usec()
	if pause_menu != null and pause_menu.visible:
		_close_activity_station_if_open()
		_close_road_encounter_if_open()
		_close_wilderness_site_if_open()
		sync_modal_input_state(false)


func _on_activity_station_opened(slot_id: int, _station_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if slot_id != local_slot:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_activity_station_opened:2429")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_activity_station_opened:2430")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_activity_station_opened:2431")
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_activity_station_opened:2433")
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
		if hud_orchestrator.is_photo_mode_open():
			hud_orchestrator.exit_photo_mode()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_activity_station_opened:2441")
	sync_modal_input_state(true)


func _on_activity_station_closed(slot_id: int, _station_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if slot_id != local_slot:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_activity_station_closed:2447")
	sync_modal_input_state(true)


func _on_activity_station_action(_slot_id: int, _station_id: String, _action_id: String, receipt: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	last_station_receipt = receipt.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_activity_station_action:2452")
	if hud != null and bool(receipt.get("ok", false)):
		hud.show_toast(String(receipt.get("notice_line", ScreenWords.w("valley.living.you_finish_your_work_there"))))


func _on_road_encounter_opened(slot_id: int, _encounter_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if slot_id != local_slot:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_road_encounter_opened:2459")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_road_encounter_opened:2460")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_road_encounter_opened:2461")
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_road_encounter_opened:2463")
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
		if hud_orchestrator.is_photo_mode_open():
			hud_orchestrator.exit_photo_mode()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_road_encounter_opened:2471")
	sync_modal_input_state(true)


func _on_road_encounter_closed(slot_id: int, _encounter_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if slot_id != local_slot:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_road_encounter_closed:2477")
	sync_modal_input_state(true)


func _on_road_encounter_action(_slot_id: int, _encounter_id: String, _action_id: String, receipt: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	last_encounter_receipt = receipt.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_road_encounter_action:2482")
	if hud != null and bool(receipt.get("ok", false)):
		hud.show_toast(String(receipt.get("notice_line", ScreenWords.w("valley.living.you_part_ways_on_the_road"))))


func _on_wilderness_site_opened(slot_id: int, _site_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if slot_id != local_slot:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_wilderness_site_opened:2489")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_wilderness_site_opened:2490")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_wilderness_site_opened:2491")
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_wilderness_site_opened:2493")
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
		if hud_orchestrator.is_photo_mode_open():
			hud_orchestrator.exit_photo_mode()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_wilderness_site_opened:2501")
	sync_modal_input_state(true)


func _on_wilderness_site_closed(slot_id: int, _site_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if slot_id != local_slot:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_wilderness_site_closed:2507")
	sync_modal_input_state(true)


func _on_wilderness_site_action(_slot_id: int, _site_id: String, _action_id: String, receipt: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	last_wilderness_receipt = receipt.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_wilderness_site_action:2512")
	if hud != null and bool(receipt.get("ok", false)):
		hud.show_toast(String(receipt.get("notice_line", ScreenWords.w("valley.living.you_leave_the_place_behind"))))


func _on_orchestrator_modal_state_changed(sl: int, _state: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if sl != local_slot:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_orchestrator_modal_state_changed:2519")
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
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_orchestrator_modal_state_changed:2529")
	sync_modal_input_state(true)


func _on_orchestrator_photo_mode_toggled(sl: int, active_now: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if sl != local_slot:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_orchestrator_photo_mode_toggled:2535")
	if active_now:
		if hud != null and hud.is_any_overlay_open():
			hud.close_all_overlays()
		_close_activity_station_if_open()
		_close_road_encounter_if_open()
		_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_orchestrator_photo_mode_toggled:2541")
	sync_modal_input_state(true)


func action_toggle_photo_mode(force_open: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_photo_mode:2547")
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_photo_mode:2549")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_photo_mode:2550")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_photo_mode:2551")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_photo_mode:2552")
	var res: Dictionary
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_photo_mode:2553")
	if force_open is bool:
		res = hud_orchestrator.enter_photo_mode() if bool(force_open) else hud_orchestrator.exit_photo_mode()
	else:
		res = hud_orchestrator.toggle_photo_mode()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_photo_mode:2557")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_photo_mode:2558")
	return res


func _on_season_almanac_toggled(sl: int, open: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if sl == local_slot and hud != null:
		hud.set_almanac_open(open)


func _on_orchestrator_suppression_changed(sl: int, _suppressed: bool, _reasons: Array[StringName]) -> void:
	var zzt := Time.get_ticks_usec()
	if sl != local_slot:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_orchestrator_suppression_changed:2569")
	sync_modal_input_state(true)


func action_open_realm_hub(screen_id: StringName = &"journal") -> bool:
	var zzt := Time.get_ticks_usec()
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_realm_hub:2575")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_realm_hub:2576")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_realm_hub:2577")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_realm_hub:2578")
	if hud_orchestrator == null:
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_realm_hub:2580")
	var ok := hud_orchestrator.open_screen(screen_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_realm_hub:2581")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_realm_hub:2582")
	return ok


func action_open_codex(chapter_id: String = "", skin_id: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_codex:2588")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_codex:2589")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_codex:2590")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_codex:2591")
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_codex:2593")
	var res := hud_orchestrator.open_codex(chapter_id, skin_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_codex:2594")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_codex:2595")
	return res


func action_close_codex() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_codex:2601")
	var res := hud_orchestrator.close_codex()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_codex:2602")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_codex:2603")
	return res


func action_open_notice_board(contract_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_notice_board:2609")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_notice_board:2610")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_notice_board:2611")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_notice_board:2612")
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_notice_board:2614")
	var res := hud_orchestrator.open_notice_board(contract_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_notice_board:2615")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_notice_board:2616")
	return res


func action_close_notice_board() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_notice_board:2622")
	var res := hud_orchestrator.close_notice_board()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_notice_board:2623")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_notice_board:2624")
	return res


func action_open_atlas() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_atlas:2630")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_atlas:2631")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_atlas:2632")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_atlas:2633")
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_atlas:2635")
	var res := hud_orchestrator.open_atlas()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_atlas:2636")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_atlas:2637")
	return res


func action_close_atlas() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_atlas:2643")
	var res := hud_orchestrator.close_atlas()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_atlas:2644")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_atlas:2645")
	return res


func action_toggle_atlas() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_atlas:2651")
	if hud_orchestrator.is_atlas_open():
		return action_close_atlas()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_atlas:2653")
	return action_open_atlas()


func action_survey_here(gx: int = -1, gz: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_survey_here:2659")
	return hud_orchestrator.survey_area_for_slot(gx, gz)


func action_toggle_book() -> void:
	var zzt := Time.get_ticks_usec()
	if hud == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_book:2665")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_book:2666")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_book:2667")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_book:2668")
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_book:2674")
	hud.toggle_chronicle_book(session)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_book:2675")
	sync_modal_input_state(true)


func action_toggle_worldline() -> void:
	var zzt := Time.get_ticks_usec()
	if hud == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline:2681")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline:2682")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline:2683")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline:2684")
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline:2690")
	hud.toggle_worldline(session, _last_deed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline:2691")
	sync_modal_input_state(true)


## The player's Worldline (WS4): deeds and what the live Chronicle traced back to them.
func action_toggle_worldline_ledger() -> void:
	var zzt := Time.get_ticks_usec()
	if hud == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline_ledger:2698")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline_ledger:2699")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline_ledger:2700")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline_ledger:2701")
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline_ledger:2707")
	hud.toggle_worldline_ledger(session)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_worldline_ledger:2708")
	sync_modal_input_state(true)


## The Realm Ledger (game/ui/ledger/): every panel model's page for this slot, its verbs over the CommandBus.
func action_toggle_realm_ledger(page_id: StringName = &"") -> void:
	var zzt := Time.get_ticks_usec()
	if hud == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_realm_ledger:2715")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_realm_ledger:2716")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_realm_ledger:2717")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_realm_ledger:2718")
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_realm_ledger:2724")
	if hud_orchestrator != null:
		hud.set_text_scale(hud_orchestrator.text_scale)      # the player's text size reaches the valley's own windows here
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_realm_ledger:2726")
	hud.toggle_realm_ledger(session, page_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_realm_ledger:2727")
	sync_modal_input_state(true)


func action_toggle_map() -> void:
	var zzt := Time.get_ticks_usec()
	if hud == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_map:2733")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_map:2734")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_map:2735")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_map:2736")
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		hud_orchestrator.close_screens()
		hud_orchestrator.set_dev_console_open(false)
		hud_orchestrator.close_codex()
		hud_orchestrator.close_notice_board()
		hud_orchestrator.close_atlas()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_map:2742")
	hud.toggle_local_map(session)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_map:2743")
	sync_modal_input_state(true)


# ================================================================== Gameplay Actions & Autosave

func _on_autosave_completed(result: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	last_autosave_result = result.duplicate(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_autosave_completed:2750")
	_unsaved_s = maxf(0.0, _unsaved_s - _unsaved_when_taken)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_autosave_completed:2751")
	_unsaved_when_taken = 0.0


## A save asked for by the clock or a deed waits for him to stand still (reading the session takes about a tenth of a second,
## which shows in a ride), a minute and a half at most. Fights hold every save already (BLOCK_COMBAT). What he does himself
## (a journey, a night's sleep, a dungeon's door, a quicksave) is written there and then.
const SAVE_WAITS_S := 90.0
var _rest_at := Vector3.INF
var _rest_since := 0.0

func _save_may_wait() -> bool:
	var zzt := Time.get_ticks_usec()
	if not autosave_behind_play or player_actor == null or not is_instance_valid(player_actor):
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _save_may_wait:2764")
	var asked := autosave_manager.pending_info()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _save_may_wait:2765")
	if bool(asked.get("force_bypass_gap", false)) or autosave_manager.get_clock_s() - float(asked.get("requested_at_s", 0.0)) > SAVE_WAITS_S:
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _save_may_wait:2767")
	var now := autosave_manager.get_clock_s()       # by where he is, not by his velocity: in the saddle that is nothing
	zzt = LoadTrace.zz(zzt, "living_valley.gd _save_may_wait:2768")
	if player_actor.global_position.distance_to(_rest_at) > 0.4:
		_rest_at = player_actor.global_position
		_rest_since = now
	zzt = LoadTrace.zz(zzt, "living_valley.gd _save_may_wait:2771")
	return now - _rest_since < 1.0


func request_valley_autosave(trigger: String, label: String = "", flush_now: bool = true, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if autosave_manager == null or session == null or session.game_session == null or not enable_autosave or is_automated_mode():
		return {"ok": false, "saved": false, "reason": "disabled"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd request_valley_autosave:2777")
	var eff_label := label if label != "" else "%s (%s)" % [session.settlement_name(), trigger]
	zzt = LoadTrace.zz(zzt, "living_valley.gd request_valley_autosave:2778")
	var req_opts := {
		"session": session.game_session,
		"label": eff_label,
	}
	zzt = LoadTrace.zz(zzt, "living_valley.gd request_valley_autosave:2782")
	if opts.has("force"):
		req_opts["force"] = bool(opts["force"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd request_valley_autosave:2784")
	if opts.has("now_s"):
		req_opts["now_s"] = float(opts["now_s"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd request_valley_autosave:2786")
	var req := autosave_manager.request_autosave(trigger, req_opts)
	zzt = LoadTrace.zz(zzt, "living_valley.gd request_valley_autosave:2787")
	if not flush_now or not bool(req.get("queued", false)):
		return req
	zzt = LoadTrace.zz(zzt, "living_valley.gd request_valley_autosave:2789")
	return flush_valley_autosave(eff_label, opts)


func flush_valley_autosave(label: String = "", opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if autosave_manager == null or session == null or session.game_session == null or not enable_autosave or is_automated_mode():
		return {"ok": false, "saved": false, "reason": "disabled"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd flush_valley_autosave:2795")
	var fl_opts := opts.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd flush_valley_autosave:2796")
	fl_opts["background"] = bool(opts.get("background", autosave_behind_play))
	zzt = LoadTrace.zz(zzt, "living_valley.gd flush_valley_autosave:2797")
	if label != "":
		fl_opts["label"] = label
	zzt = LoadTrace.zz(zzt, "living_valley.gd flush_valley_autosave:2799")
	if bool(fl_opts["background"]) and (bool(fl_opts.get("force", false)) or autosave_manager.can_trigger_now()):   # a sleep's save is read behind its card
		var held := session.game_session
		if ValleyPassage.hold_save(self, func() -> void: _flush_autosave(held, fl_opts)):
			return {"ok": true, "code": "", "saved": false, "deferred": false, "started": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "living_valley.gd flush_valley_autosave:2803")
	return _flush_autosave(session.game_session, fl_opts)


func _flush_autosave(gs: GameSession, fl_opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if autosave_manager.has_pending() and autosave_manager.poll():
		_unsaved_when_taken = _unsaved_s
	zzt = LoadTrace.zz(zzt, "living_valley.gd _flush_autosave:2809")
	return autosave_manager.flush_pending(gs, fl_opts)


func _poll_active_notice_bar(now_ms: int = -1) -> int:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator != null and hud_orchestrator.notice_toast_bar != null:
		return hud_orchestrator.notice_toast_bar.poll(now_ms)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _poll_active_notice_bar:2815")
	if hud != null:
		return hud.poll_notices(now_ms)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _poll_active_notice_bar:2817")
	return 0


func _show_active_arrival_digest(items: Array, settlement_name: String, settlement_culture: String) -> void:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator != null and hud_orchestrator.notice_toast_bar != null:
		hud_orchestrator.notice_toast_bar.show_arrival_digest(items, settlement_name, settlement_culture)
	elif hud != null:
		hud.show_arrival_digest(items, settlement_name, settlement_culture)


func action_perform_deed(deed_kind: String) -> void:
	var zzt := Time.get_ticks_usec()
	_last_deed = deed_kind
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_perform_deed:2829")
	var res := session.perform_deed(local_slot, deed_kind, {advance_days = 3})
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_perform_deed:2830")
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
			hud.show_toast(ScreenWords.w("valley.living.deed_applied_prices_chronicle", {"deed_kind": deed_kind.replace("_", " ").capitalize()}))
		if deed_kind != "none":
			request_valley_autosave(AutosaveManager.TRIGGER_DEED_MAJOR, ScreenWords.w("valley.living.deed", {"deed_kind": deed_kind, "session": session.settlement_name()}), false)
	elif hud != null:
		hud.show_toast(ScreenWords.w("valley.living.deed_skipped") + String(res.get("error", "")))


## `restoring`: a load puts the player back where the save was made, on the other side of the barrow's door; the
## state changes as it does at the door, without the toast and without an autosave of the load itself.
func action_toggle_dungeon(restoring := false) -> void:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or world == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_dungeon:2853")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_dungeon:2854")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_dungeon:2855")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_dungeon:2856")
	_in_dungeon = not _in_dungeon
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_dungeon:2857")
	if not restoring:
		DbBossLive.forget(session)            # cloud DB: in or out by the door: a boss left in mid-fight has rested
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_dungeon:2859")
	var lt := Time.get_ticks_usec()         # P1 perf: the way in by its parts (LoadTrace, tools/perf/descent_perf.gd)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_dungeon:2860")
	if player_ctrl != null:
		player_ctrl.enter_interior(world.dungeon_view if _in_dungeon else null)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_dungeon:2862")
	var by_mouth := SettlementEntrances.bound_for(self) if _in_dungeon else SettlementEntrances.leave(self)   # B1: a mouth's own dungeon
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_dungeon:2863")
	if _in_dungeon:
		world.teleport_player(player_actor, SettlementEntrances.way_in(self, world.dungeon_entrance_world()))
		LoadTrace.add("enter.place", lt)
		lt = Time.get_ticks_usec()
		if audio_bridge != null and is_instance_valid(audio_bridge):
			audio_bridge.set_biome_ambience("dungeon", 0.0 if is_automated_mode() else 1.0, SoundBank.DEFAULT_AMBIENCE_DB)
		if caption_strip != null and is_instance_valid(caption_strip):
			caption_strip.set_dark_override(true, false)
		LoadTrace.add("enter.sound", lt)
		lt = Time.get_ticks_usec()
		apply_site_mood(false)
		LoadTrace.add("enter.mood", lt)
		lt = Time.get_ticks_usec()
		apply_live_weather_to_scene()
		LoadTrace.add("enter.weather", lt)
		lt = Time.get_ticks_usec()
		_pages_and_music(AdaptiveMusicDirector.STATE_DUNGEON_TENSION, "valley_dungeon_enter")
		LoadTrace.add("enter.pages", lt)
		lt = Time.get_ticks_usec()
		if hud != null:
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
			if not restoring:
				hud.show_toast(SettlementEntrances.enter_line(self, String(BarrowEnd.text()["going_in"])))  # B1: the site gone in by
		_site_room = ""
		_site_lines.clear()
		_site_level_visited()
		LoadTrace.add("enter.hud", lt)
		lt = Time.get_ticks_usec()
		if not restoring:
			request_valley_autosave(AutosaveManager.TRIGGER_DUNGEON_ENTRY, ScreenWords.w("valley.living.entered", {"dungeon_place_name": dungeon_place_name()}), true)
		LoadTrace.add("enter.save", lt)
	else:
		if by_mouth.is_empty():
			by_mouth = world.barrow_way_up()
		world.teleport_player(player_actor, by_mouth["pos"])  # B1: out by the mouth gone in by, facing out
		if not restoring and world.site_dungeons != null:
			world.site_dungeons.left(int(by_mouth.get("slot", 0)))      # cloud DB: the mouth leads to the first level again
		if by_mouth.has("yaw"):
			player_actor.face_yaw = float(by_mouth["yaw"])
			player_actor.rotation.y = player_actor.face_yaw
			if player_ctrl != null and player_ctrl.get("cam_yaw") != null:
				player_ctrl.set("cam_yaw", wrapf(player_actor.face_yaw + PI, -PI, PI))
		if audio_bridge != null and is_instance_valid(audio_bridge):
			audio_bridge.set_biome_ambience(String(world.biome_id), 0.0 if is_automated_mode() else 1.0, SoundBank.DEFAULT_AMBIENCE_DB)
		if caption_strip != null and is_instance_valid(caption_strip):
			caption_strip.set_dark_override(false, false)
		apply_site_mood(false)
		apply_live_weather_to_scene()
		_pages_and_music(AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL, "valley_dungeon_exit")
		if hud != null:
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
			if not restoring:
				hud.show_toast(SettlementEntrances.out_line(self, String(BarrowEnd.text()["coming_out"])), 3.5, true)  # B1: the mouth come out by


## The pages' dress for where he is now, then the music's mood: some 50 and 100 ms, so in play each has a frame of its own
## after the one that carries him through the door, and always in a wake from a defeat (`_rising`). Else, headless, they are
## done when this returns.
func _pages_and_music(mood: StringName, why: String) -> void:
	var zzt := Time.get_ticks_usec()
	var here := _in_dungeon
	zzt = LoadTrace.zz(zzt, "living_valley.gd _pages_and_music:2923")
	var spread := (autosave_behind_play or _rising) and not is_automated_mode() and is_inside_tree()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _pages_and_music:2924")
	for part: Callable in [_dress_orchestrator.bind(0), _dress_orchestrator.bind(1), _fill_orchestrator_pages, _door_music.bind(mood, why)]:
		if spread:
			await get_tree().process_frame
			if _torn_down or not is_inside_tree() or _in_dungeon != here:
				return
		part.call()


func _door_music(mood: StringName, why: String) -> void:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator != null:
		hud_orchestrator.update_music_context(_build_valley_music_context(), 0.0)
		hud_orchestrator.set_music_mood(mood, 0.0 if is_automated_mode() else 1.2, why, false)


# ===================================================================== Site dungeons in the valley (WIRING.md 5-6)

## The dungeon slot the local player is in when it stands as a site level (region on), else -1.
func site_dungeon_slot_here() -> int:
	var zzt := Time.get_ticks_usec()
	if not _in_dungeon or player_actor == null or world == null or world.site_dungeons == null:
		return -1
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_slot_here:2944")
	var slot := ValleyWorld.dungeon_slot_at(player_actor.global_position)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_slot_here:2945")
	return slot if world.site_dungeons.has_site(slot) else -1


## The name of the place under ground the player is in: the site's own, else the barrow's.
func dungeon_place_name() -> String:
	var zzt := Time.get_ticks_usec()
	var slot := site_dungeon_slot_here()
	zzt = LoadTrace.zz(zzt, "living_valley.gd dungeon_place_name:2951")
	var t := world.site_dungeons.title(slot) if slot >= 0 else ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd dungeon_place_name:2952")
	return t if t != "" else String(BarrowEnd.text()["name"])


## Puts the light and air of the site level the player stands in into the atmosphere (none: the common underground).
func apply_site_mood(relight := true) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := site_dungeon_slot_here()
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_site_mood:2958")
	if hud != null:
		hud.dungeon_name = dungeon_place_name() if _in_dungeon else ""
		hud.dungeon_line = String(world.site_dungeons.mood(slot).get("line", "")) if slot >= 0 else ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_site_mood:2961")
	if atmosphere_rig == null or not is_instance_valid(atmosphere_rig):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_site_mood:2963")
	atmosphere_rig.interior_mood = world.site_dungeons.mood(slot) if slot >= 0 else {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd apply_site_mood:2964")
	if relight:
		apply_live_weather_to_scene()


## What a sprung trap does to the one who trod on it: [hp, the school whose look it has, the form, the line]. No trap
## kills: like the barrow's fires it leaves at least a breath.
const SITE_TRAPS := {
	"dart_wall": [14.0, "earth", "burst", "valley.living.darts_spit_from_the_wall_and"],
	"pit": [10.0, "earth", "burst", "valley.living.the_floor_gives_you_catch_the"],
	"falling_stone": [18.0, "earth", "fall", "valley.living.a_stone_comes_down_out_of_the"],
	"rockfall": [18.0, "earth", "fall", "valley.living.the_roof_lets_go_above_you"],
	"gas": [9.0, "rot", "cloud", "valley.living.the_plate_hisses_the_air_turns"],
	"fire_vent": [16.0, "heat", "vent", "valley.living.fire_stands_up_out_of_the_floor"],
	"flood": [6.0, "water", "vent", "valley.living.black_water_bursts_up_through"],
	"spirit_ward": [12.0, "cold", "burst", "valley.living.something_cold_passes_through"],
	"rune_ward": [15.0, "charge", "burst", "valley.living.the_rune_under_your_foot_goes"],
	"snare": [5.0, "earth", "burst", "valley.living.a_noose_snaps_shut_on_your"],
	"tripwire": [8.0, "earth", "fall", "valley.living.a_wire_parts_at_your_shin_and"],
	"alarm_bell": [0.0, "", "", "valley.living.a_bell_clatters_in_the_dark"],
}


var _site_burn_t := 0.0


## Molten rock underfoot burns: twice a second, never the last breath.
func _site_burn_tick(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_site_burn_t -= get_process_delta_time()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_burn_tick:2992")
	if _site_burn_t > 0.0 or player_actor.vitals == null or not world.site_dungeons.on_fire_floor(slot, player_actor.global_position):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_burn_tick:2994")
	_site_burn_t = 0.5
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_burn_tick:2995")
	player_actor.vitals.hp = maxf(1.0, player_actor.vitals.hp - 7.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_burn_tick:2996")
	spell_form_vfx().play("heat", "touch", player_actor.global_position + Vector3(0.0, 0.6, 0.0), player_actor.global_position, {scale = 1.2})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_burn_tick:2997")
	_hud_last_sig = ""


## A dungeon's first level is built on a worker long before he is at its mouth: from MOUTH_AHEAD_M off (a horse at a run
## needs some 15 s for it). Twice a second. Inside, ValleySiteDungeons.prefetch_links does the same for the stairs.
const MOUTH_AHEAD_M := 180.0
const MOUTH_LET_GO_M := 240.0         # cloud DB: so far from its mouth a dungeon he has been in is put away (what he did is in the save)
var _ahead_t := 0.0


func _dungeon_ahead_tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_ahead_t -= dt
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3009")
	if _ahead_t > 0.0 or world == null or world.region == null or player_actor == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3011")
	_ahead_t = 0.5
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3012")
	var pos := player_actor.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3013")
	if ValleyWorld.in_dungeon(pos):
		return                                    # below, the stairs see to it (prefetch_links in the trap tick)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3015")
	SiteMouthSigns.tick(self, pos)                # cloud DB: what has become of a place is seen at its mouth
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3016")
	var best := -1
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3017")
	var bd := MOUTH_AHEAD_M
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3018")
	var near := {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3019")
	for e: Dictionary in SettlementEntrances.entrances_of(self):
		var d := Vector2(pos.x, pos.z).distance_to(e["mouth"] as Vector2)
		if d < MOUTH_LET_GO_M:
			near[int(e.get("slot", 0))] = true
		if d < bd and int(e.get("slot", 0)) > 0:
			bd = d
			best = int(e["slot"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3026")
	if best > 0:
		world.prefetch_site_dungeon(best)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _dungeon_ahead_tick:3028")
	if world.site_dungeons != null:
		world.site_dungeons.keep_only(best)
		world.site_dungeons.let_go(near)


## Springs the trap whose plate the player treads on: marked sprung for everyone over the bus, then its hurt, its look
## and its line. Returns the trap's kind, "" when none went off.
func site_dungeon_trap_tick() -> String:
	var zzt := Time.get_ticks_usec()
	var slot := site_dungeon_slot_here()
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3037")
	if slot < 0 or world.is_held(player_actor):
		return ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3039")
	_site_burn_tick(slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3040")
	var t := world.site_dungeons.trap_underfoot(slot, player_actor.global_position)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3041")
	if t.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3043")
	var res := world.site_dungeons.use_point(slot, String(t.id), local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3044")
	if not bool(res.ok):
		return ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3046")
	var row: Array = ScreenWords.said(SITE_TRAPS.get(String(t.trap), ScreenWords.said(SITE_TRAPS["dart_wall"])))
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3047")
	if player_actor.vitals != null and float(row[0]) > 0.0:
		player_actor.vitals.hp = maxf(1.0, player_actor.vitals.hp - float(row[0]))
		if player_actor.anim != null:
			player_actor.anim.hit_react(Vector3(0.0, 0.0, -0.2), 0.35)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3051")
	var at := t.pos as Vector3
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3052")
	if String(row[1]) != "":
		var fx := spell_form_vfx()
		match String(row[2]):
			"fall": fx.play(String(row[1]), "bolt", at + Vector3(0.1, 2.6, 0.0), at, {speed = 9.0, scale = 1.3})
			"vent": fx.play(String(row[1]), "cone", at, at + Vector3(0.0, 2.4, 0.0), {scale = 1.2})
			"cloud": fx.play(String(row[1]), "aura", at, at, {life = 4.0})
			_: fx.play(String(row[1]), "touch", at + Vector3(0.0, 1.0, 0.0), at + Vector3(0.0, 0.1, 0.0), {scale = 2.2})
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3059")
	if hud != null:
		hud.show_toast(String(row[3]))
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3061")
	_hud_last_sig = ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_trap_tick:3062")
	return String(t.trap)


const WAY_OUT_WORDS := "valley.living.climb_back_up"


## The interact prompt under ground ("" when nothing is in reach: the key then does nothing). The way out is where he came in.
func site_dungeon_prompt() -> String:
	var zzt := Time.get_ticks_usec()
	var slot := site_dungeon_slot_here()
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_prompt:3071")
	if slot < 0:                    # the barrow is no roster site: its lord's things first (cloud DB), then its end and its way out
		if not _in_dungeon or world == null or player_actor == null:
			return ""
		var below := ValleyWaysDown.below_prompt(self)      # cloud PR: what somebody above asked him to bring
		if below != "":
			return below
		var lords: String = world.barrow.words_at(player_actor.global_position) if world.barrow != null else ""
		return lords if lords != "" or world.barrow_end == null else world.barrow_end.prompt(player_actor.global_position)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_prompt:3079")
	if world.site_dungeons.at_mouth(slot, player_actor.global_position):
		return ScreenWords.raw(WAY_OUT_WORDS)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_prompt:3081")
	return world.site_dungeons.use_prompt(slot, world.site_dungeons.nearest_use(slot, player_actor.global_position, local_slot, ValleyKeyGate.fight_on(self) != &""))


## Where the key is the way up: at the foot of the way he came down, and nowhere else.
func at_way_out(pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var slot := site_dungeon_slot_here()
	zzt = LoadTrace.zz(zzt, "living_valley.gd at_way_out:3087")
	if slot >= 0:
		return world.site_dungeons.at_mouth(slot, pos)
	zzt = LoadTrace.zz(zzt, "living_valley.gd at_way_out:3089")
	return world.barrow_end == null or world.barrow_end.use_at(pos) == "way_out"


## Uses the key, lock, lever, secret, door, reward or stair in reach in a site level (its effect over the CommandBus).
## True when something was in reach.
func site_dungeon_interact() -> bool:
	var zzt := Time.get_ticks_usec()
	var slot := site_dungeon_slot_here()
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3096")
	if slot < 0 and ValleyWaysDown.below_use(self):
		return true
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3098")
	if slot < 0:
		if world.barrow != null and world.barrow.interact(self, player_actor.global_position, local_slot):
			return true                # cloud DB: the lord's things
		return world.barrow_end != null and world.barrow_end.use(self, player_actor.global_position)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3102")
	var sd: ValleySiteDungeons = world.site_dungeons
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3103")
	var pos := player_actor.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3104")
	if sd.at_mouth(slot, pos):
		return false                # where the mouth set them down, the key is the way out (B1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3106")
	var u := sd.nearest_use(slot, pos, local_slot, ValleyKeyGate.fight_on(self) != &"")
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3107")
	if u.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3109")
	if String(u.kind) == "link":
		var link := String(u.id)
		SiteDescent.go(self, slot, int(sd.link_target(slot, link).get("level", -1)), String(sd.banner(slot, sd.room_at(slot, pos), local_slot).get("title", "")), func() -> void:
			var r := sd.take_link(slot, link, local_slot)
			if bool(r.ok) and (r.at as Vector3).is_finite():
				world.teleport_player(player_actor, r.at as Vector3)
				_site_room = ""
				apply_site_mood()
				_site_level_visited())
		return true
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3119")
	var res := sd.use_point(slot, String(u.id), local_slot, sd.room_at(slot, pos))
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3120")
	if SitePostsLive.after_use(self, slot, String(u.id), res):
		return true                # cloud DB: a price paid, a crawl, a rest by the fire: said and done there
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3122")
	var st: Dictionary = sd.slots[slot]
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3123")
	var chest := "%s|%s" % [String(st.site_id), String(u.id)]
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3124")
	if String(u.id).begins_with("reward:") and bool(res.get("ok", false)) and SiteLoot.on_reward(self, slot, res):
		return true                # cloud DB loot: the find said, a chart's site on the map; no old chest
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3126")
	if String(u.id).begins_with("reward:") and (bool(res.get("ok", false)) or valley_gear.has_found("find.%s" % chest)):
		valley_gear.open_find(chest, int(((st.built.mission_points as Dictionary).get(String(u.id), {}) as Dictionary).get("tier", 1)))
		return true
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3129")
	var by_hand: bool = String(u.id).begins_with("h|") and bool(res.get("ok", false)) and String(res.get("text", "")) == ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3130")
	if hud != null and not by_hand:                    # a thing worked by hand shows it itself: nothing to say, nothing said
		hud.show_toast(_site_use_line(res))
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_interact:3132")
	return true


static func _site_use_line(res: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if String(res.get("text", "")) != "":
		return String(res.text)   # cloud S: a clue, lore note, mark or puzzle speaks for itself
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_use_line:3138")
	for ev: Variant in res.get("events", []):
		if ev is Dictionary and String((ev as Dictionary).get("kind", "")) == "strain":
			return ScreenWords.w("valley.living.it_shifts_a_little_under_the", {"ev": int(ev.hits), "ev2": int(ev.of)})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_use_line:3141")
	if not (res.get("opened", []) as Array).is_empty():
		return ScreenWords.w("valley.living.something_gives_way")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_use_line:3143")
	match String(res.get("why", "")):
		"no_key": return "It is locked. The key must be somewhere below."
		"barred_from_this_side": return "It is barred from the other side."
		"the_mechanism_holds_it": return "It will not move. The mechanism in this room holds it."
		"already_open": return "It already stands open."
		"already_held": return "You already carry that key."
		"": return "Done." if bool(res.get("ok", false)) else "Nothing happens."
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_use_line:3150")
	if String(res.get("why", "")).begins_with("use_the_"):
		return ScreenWords.w("valley.living.that_needs_the", {"res": String(res.why).trim_prefix("use_the_").replace("_", " ")})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_use_line:3152")
	return ScreenWords.w("valley.living.nothing_happens")


## Records the level the player now stands at (SiteDungeonSave.visit_level, over the bus) and names its first room.
func _site_level_visited() -> void:
	var zzt := Time.get_ticks_usec()
	var slot := site_dungeon_slot_here()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_level_visited:3158")
	if slot < 0:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_level_visited:3160")
	var st := world.site_dungeons.state(slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_level_visited:3161")
	session.submit_sim_command(local_slot, &"site_dungeon_progress", {site_id = String(st.site_id), action = "visit_level", arg = int(st.level)})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_level_visited:3162")
	DelveLive.on_level(self)   # cloud DB: the delve setting's supplies on a level reached first
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_level_visited:3163")
	var lantern := SiteLoot.lantern_line(session, local_slot, st.plan, int(st.level))   # cloud DB loot: the lantern's tell
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_level_visited:3164")
	if lantern != "" and hud != null:
		hud.show_toast(lantern)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _site_level_visited:3166")
	site_dungeon_room_tick(1.0)


static func _full_stop(line: String) -> String:
	var zzt := Time.get_ticks_usec()
	return line if line == "" or line.right(1) in [".", "!", "?", ":"] else line + "."


## Names the room the player has walked into (SiteDungeonModel.room_banner), at most four times a second.
func site_dungeon_room_tick(dt: float) -> String:
	var zzt := Time.get_ticks_usec()
	_site_room_t += dt
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3176")
	if _site_room_t < 0.25:
		return _site_room
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3178")
	_site_room_t = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3179")
	var slot := site_dungeon_slot_here()
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3180")
	if slot < 0:
		return ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3182")
	world.site_dungeons.prefetch_links(slot, player_actor.global_position)   # the next level builds while they near its stair
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3183")
	var rid := world.site_dungeons.room_at(slot, player_actor.global_position)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3184")
	if rid == "" or rid == _site_room:
		return _site_room
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3186")
	_site_room = rid
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3187")
	var b := world.site_dungeons.banner(slot, rid, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3188")
	if hud != null and not b.is_empty():
		var told := "%s|%s" % [String(b.get("site_id", "")), String(b.get("title", ""))]
		if _site_told != "" and _site_told != told:
			hud.toasts_anew()                       # the words of the place he has left do not stand in this one
		_site_told = told
		var line := "%s: %s" % [String(b.get("title", "")), String(b.get("room_label", ""))]
		if String(b.get("era_line", "")) != "":
			line += ". " + String(b.era_line)
			if String(b.get("kind_label", "")) != "" and int(b.get("level", -1)) == 0:
				line = line.trim_suffix(".") + ". " + String(b.kind_label) + "."   # cloud DB: the kind and its size, once, at the way in
		if String(b.get("after_line", "")) != "":
			line = _full_stop(line) + " " + String(b.after_line)   # cloud DB life after: what the place has become since
		if String(b.get("moment_line", "")) != "":
			line = _full_stop(line) + " " + String(b.moment_line)   # cloud DB judge: the moment to tell about (JUDGE.md)
		var once := "%d|%s|%s" % [int(b.get("level", -1)), rid, line]
		if not _site_lines.has(once):               # crossing a threshold again says nothing, unless there is something new
			_site_lines[once] = true
			hud.show_toast(line)
	zzt = LoadTrace.zz(zzt, "living_valley.gd site_dungeon_room_tick:3206")
	return rid


## `save`: false when the caller sets him down elsewhere yet (a trip by road) and saves itself with `save_the_arrival`.
func _travel_to_hamlet(next_idx: int, save := true) -> void:
	# PLACES.md: with the region on every hamlet of the roster is a place of this one world; one that is not (no open
	# ground there) is not gone to at all, rather than built as a world of its own.
	var zzt := Time.get_ticks_usec()
	if world != null and world.region != null and not world.hamlet_in_country(clampi(next_idx, 0, session.valley_map.hamlets.size() - 1)):
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.no_road_leads_there"))
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3217")
	_hamlet_idx = clampi(next_idx, 0, session.valley_map.hamlets.size() - 1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3218")
	var h: Dictionary = session.valley_map.hamlets[_hamlet_idx]
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3219")
	session.active_settlement_id = int(h["settlement_id"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3220")
	var arrival_items := session.arrive_at_settlement(local_slot, session.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3221")
	session.sync_place()      # sync_all stood still for 2 s here; the other places follow from the next frame, a few at a time
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3222")
	if living_clock is LivingClock:
		(living_clock as LivingClock).refresh_quests()
	# b1 safety: in the paged country a hamlet is a place, not a world of its own. Going there is an arrival (the
	# world holds the player until the ground is live); only a hamlet outside the open country rebuilds the world.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3226")
	if world != null and world.region != null and world.hamlet_in_country(_hamlet_idx) and player_actor != null and is_instance_valid(player_actor):
		if _in_dungeon:
			action_toggle_dungeon(true)
		world.arrive(player_actor, world.hamlet_arrival(_hamlet_idx))
		_refresh_orchestrator_context()
	else:
		_rebuild_world_for_hamlet(_hamlet_idx)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3233")
	if not arrival_items.is_empty():
		_show_active_arrival_digest(arrival_items, String(h["name"]), String(h.get("culture", "hearthfolk")))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3235")
	if hud != null:
		hud.show_toast(ScreenWords.w("valley.living.you_reach", {"name": String(h["name"])}))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _travel_to_hamlet:3237")
	if save:
		save_the_arrival()


func save_the_arrival() -> void:
	var zzt := Time.get_ticks_usec()
	request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, ScreenWords.w("valley.living.travelled_to", {"name": String(session.valley_map.hamlets[_hamlet_idx]["name"])}), true)


func action_cycle_hamlet() -> void:
	var zzt := Time.get_ticks_usec()
	var next_idx := (_hamlet_idx + 1) % session.valley_map.hamlets.size()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cycle_hamlet:3247")
	_travel_to_hamlet(next_idx)


func _rebuild_world_for_hamlet(idx: int) -> void:
	var zzt := Time.get_ticks_usec()
	_drop_valley_spells()  # review F4: the caster is rebuilt lazily against the new world, body and residents
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3252")
	_hamlet_idx = idx
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3253")
	_in_dungeon = false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3254")
	if player_ctrl != null:
		player_ctrl.enter_interior(null)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3256")
	world.build_valley(session, _hamlet_idx, {
		build_visuals = DisplayServer.get_name() != "headless",
		enable_streamer = true,
		build_dungeon = true,
	})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3261")
	_spawn_local_player()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3262")
	var old_tsites := get_node_or_null(ThemeSites.NODE_NAME)   # B5: the theme's places are rebuilt for the new hamlet
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3263")
	if old_tsites != null:
		remove_child(old_tsites)
		old_tsites.queue_free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3266")
	ThemeSites.of(self)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3267")
	var build_legacy_vis := show_legacy_kiosk_props and DisplayServer.get_name() != "headless"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3268")
	if pillar_hub != null and is_instance_valid(pillar_hub):
		pillar_hub.visible = show_legacy_kiosk_props
		pillar_hub.build_waystones(world, build_legacy_vis)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3271")
	if activity_stations != null and is_instance_valid(activity_stations):
		activity_stations.close_station(false)
		activity_stations.visible = show_legacy_kiosk_props
		activity_stations.build_stations(world, build_legacy_vis)
		_bind_activity_stations()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3276")
	if road_encounters != null and is_instance_valid(road_encounters):
		road_encounters.close_encounter(false)
		road_encounters.visible = show_legacy_kiosk_props
		road_encounters.build_encounters(world, build_legacy_vis)
		_bind_road_encounters()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3281")
	if wilderness_sites != null and is_instance_valid(wilderness_sites):
		wilderness_sites.close_site(false)
		wilderness_sites.visible = show_legacy_kiosk_props
		wilderness_sites.build_sites(world, build_legacy_vis)
		_bind_wilderness_sites()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3286")
	if combat_encounters != null and is_instance_valid(combat_encounters):
		combat_encounters.build_encounters(world, valley_seed + _hamlet_idx * 97, DisplayServer.get_name() != "headless")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3288")
	_mount_ai_stack()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3289")
	_disable_world_static_atmosphere()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3290")
	apply_live_weather_to_scene()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3291")
	_apply_initial_graphics_quality()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3292")
	_last_district_name = ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3293")
	_sync_district_banner(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3294")
	_sync_hud_weapon_bar()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3295")
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.set_biome_ambience(String(world.biome_id), 0.0 if is_automated_mode() else 1.2, SoundBank.DEFAULT_AMBIENCE_DB)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3297")
	if caption_strip != null and is_instance_valid(caption_strip):
		caption_strip.set_dark_override(false, false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3299")
	_refresh_orchestrator_context()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3300")
	if hud_orchestrator != null:
		hud_orchestrator.update_music_context(_build_valley_music_context(), 0.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _rebuild_world_for_hamlet:3302")
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func hamlet_index_for(settlement_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	for i in session.valley_map.hamlets.size():
		if int(session.valley_map.hamlets[i]["settlement_id"]) == settlement_id:
			return i
	zzt = LoadTrace.zz(zzt, "living_valley.gd hamlet_index_for:3310")
	return -1


func action_rest_tavern() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3316")
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3317")
	if law != null and law.refuses_rest(local_slot):  # AUDIT_1 item 9: no quiet night while the watch holds a warrant
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.the_innkeeper_looks_past_you_to"))
		return {"ok": false, "error": "wanted"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3321")
	var fighting := ValleyRest.fight_refusal(self, local_slot)  # lane N: no room is let in a fight or while a battle is open
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3322")
	if fighting != "":
		if hud != null:
			hud.show_toast(fighting)
		return {"ok": false, "error": "fight"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3326")
	var rests_before := int(session.surfaces.player_state(local_slot).get("rest_count", 0)) if session.surfaces.has_player(local_slot) else 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3327")
	session.surfaces.submit(local_slot, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3328")
	session.surfaces.submit(local_slot, &"rest", {kind = &"sleep", hours = 8})
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3329")
	session.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3330")
	var rests_after := int(session.surfaces.player_state(local_slot).get("rest_count", 0)) if session.surfaces.has_player(local_slot) else 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3331")
	if rests_after <= rests_before:  # cloud X: no room was paid for, so no night passed; say so instead of a sleep
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.the_innkeeper_shakes_their_head", {"money": VoiceWords.money(session.surfaces.room_rate(&"sunken_flagon", local_slot))}))
		return {"ok": false, "error": "no_room"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3335")
	var out := {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3336")
	var moved := ValleyOrientation.after_rest(self, rests_before, _wake_at_tavern.bind(rests_before, out), true)  # prod-quest: a night's rest runs the living clock to first light
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_rest_tavern:3337")
	return out if not out.is_empty() else moved


func _wake_at_tavern(rests_before: int, out: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	ValleyNeeds.of(self).after_sleep(local_slot, rests_before)  # lane N needs: the night drained as sleep, then rested
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_at_tavern:3342")
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)
		var bed := RealmLawLife.bed_line(self)   # cloud U laws: guest right, by name
		hud.show_toast(ScreenWords.w("valley.living.you_take_a_room_for_the_night") + (" " + bed if bed != "" else ""))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _wake_at_tavern:3346")
	out.merge(request_valley_autosave(AutosaveManager.TRIGGER_SLEEP, ScreenWords.w("valley.living.tavern_rest", {"session": session.settlement_name()}), true))


## The waystone speaks on the interaction card. `open_codex_overlay` true opens the codex at its chapter instead
## (tools and tests ask for that; the player's interact key never does).
func action_interact_waystone(ws_id: String, open_codex_overlay: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if pillar_hub == null or not is_instance_valid(pillar_hub):
		return {"ok": false, "error": "ValleyPillarHub unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_interact_waystone:3354")
	if hud != null and hud.is_any_overlay_open():
		hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_interact_waystone:3356")
	_close_activity_station_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_interact_waystone:3357")
	_close_road_encounter_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_interact_waystone:3358")
	_close_wilderness_site_if_open()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_interact_waystone:3359")
	var res := pillar_hub.interact_waystone(ws_id, local_slot, hud_orchestrator, session, audio_bridge, open_codex_overlay)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_interact_waystone:3360")
	last_waystone_receipt = res.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_interact_waystone:3361")
	if bool(res.get("ok", false)) and hud != null:
		hud.show_toast(String(res.get("status_line", ScreenWords.w("valley.living.inspected_waystone"))))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_interact_waystone:3363")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_interact_waystone:3364")
	return res


func action_open_activity_station(station_id: String, slot_override: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if activity_stations == null or not is_instance_valid(activity_stations):
		return {"ok": false, "error": "ValleyActivityStations unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_activity_station:3370")
	var eff_slot := local_slot if slot_override < 0 else slot_override
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_activity_station:3371")
	var res := activity_stations.open_station(station_id, eff_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_activity_station:3372")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_activity_station:3373")
	return res


func action_close_activity_station(play_foley: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if activity_stations == null or not is_instance_valid(activity_stations):
		return {"ok": true, "was_open": false}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_activity_station:3379")
	var res := activity_stations.close_station(play_foley)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_activity_station:3380")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_activity_station:3381")
	return res


func action_open_road_encounter(encounter_id: String, slot_id: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if road_encounters == null or not is_instance_valid(road_encounters):
		return {"ok": false, "error": "ValleyRoadEncounters unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_road_encounter:3387")
	var eff_slot := local_slot if slot_id < 0 else slot_id
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_road_encounter:3388")
	var res := road_encounters.open_encounter(encounter_id, eff_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_road_encounter:3389")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_road_encounter:3390")
	return res


func action_close_road_encounter(play_foley: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if road_encounters == null or not is_instance_valid(road_encounters):
		return {"ok": true, "was_open": false}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_road_encounter:3396")
	var res := road_encounters.close_encounter(play_foley)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_road_encounter:3397")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_road_encounter:3398")
	return res


func is_road_encounter_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return road_encounters != null and is_instance_valid(road_encounters) and road_encounters.is_modal_open()


func get_road_encounter_positions() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if road_encounters == null or not is_instance_valid(road_encounters):
		return {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd get_road_encounter_positions:3408")
	return road_encounters.get_encounter_positions()


func export_road_encounters_state() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if road_encounters == null or not is_instance_valid(road_encounters):
		return {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd export_road_encounters_state:3414")
	return road_encounters.export_state_dict()


func import_road_encounters_state(state: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if road_encounters == null or not is_instance_valid(road_encounters):
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd import_road_encounters_state:3420")
	return road_encounters.import_state_dict(state)


func action_open_wilderness_site(site_id: String, slot_id: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return {"ok": false, "error": "ValleyWildernessSites unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_wilderness_site:3426")
	var eff_slot := local_slot if slot_id < 0 else slot_id
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_wilderness_site:3427")
	var res := wilderness_sites.open_site(site_id, eff_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_wilderness_site:3428")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_open_wilderness_site:3429")
	return res


func action_close_wilderness_site(play_foley: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return {"ok": true, "was_open": false}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_wilderness_site:3435")
	var res := wilderness_sites.close_site(play_foley)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_wilderness_site:3436")
	sync_modal_input_state(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_close_wilderness_site:3437")
	return res


func is_wilderness_site_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return wilderness_sites != null and is_instance_valid(wilderness_sites) and wilderness_sites.is_modal_open()


func get_wilderness_site_positions() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd get_wilderness_site_positions:3447")
	return wilderness_sites.get_site_positions()


func export_wilderness_sites_state() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd export_wilderness_sites_state:3453")
	return wilderness_sites.export_state_dict()


func import_wilderness_sites_state(state: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if wilderness_sites == null or not is_instance_valid(wilderness_sites):
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd import_wilderness_sites_state:3459")
	return wilderness_sites.import_state_dict(state)


func action_toggle_season_almanac(force_state: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null:
		return {"ok": false, "error": "hud_orchestrator unavailable"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_toggle_season_almanac:3465")
	return hud_orchestrator.toggle_season_almanac(force_state)


## Distance on the ground plane to the nearest legacy kiosk interactable (station, waystone, road encounter or
## wilderness site), or INF.
func _nearest_legacy_kiosk_m(pos: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var best := INF
	zzt = LoadTrace.zz(zzt, "living_valley.gd _nearest_legacy_kiosk_m:3472")
	var finds: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _nearest_legacy_kiosk_m:3473")
	if pillar_hub != null and is_instance_valid(pillar_hub):
		finds.append(pillar_hub.find_nearest_waystone(pos))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _nearest_legacy_kiosk_m:3475")
	if activity_stations != null and is_instance_valid(activity_stations):
		finds.append(activity_stations.find_nearest_station(pos))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _nearest_legacy_kiosk_m:3477")
	if road_encounters != null and is_instance_valid(road_encounters):
		finds.append(road_encounters.find_nearest_encounter(pos, ValleyRoadEncounters.INTERACT_RADIUS_M))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _nearest_legacy_kiosk_m:3479")
	if wilderness_sites != null and is_instance_valid(wilderness_sites):
		finds.append(wilderness_sites.find_nearest_site(pos, ValleyWildernessSites.INTERACT_RADIUS_M))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _nearest_legacy_kiosk_m:3481")
	for f: Dictionary in finds:
		if not f.is_empty():
			best = minf(best, float(f.get("distance_m", INF)))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _nearest_legacy_kiosk_m:3484")
	return best


## The interact rule (InteractPick), held for this scene's player slot: the prompt and the key ask the same pick.
var _interact_pick := InteractPick.new()


## Which way the player looks for the interact rule: the body's facing.
func interact_forward() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(sin(player_actor.face_yaw), 0.0, cos(player_actor.face_yaw)) if player_actor != null else Vector3.FORWARD


## Everything the interact key can use from where the player stands, as InteractPick candidates (one rule for the
## whole game, lane scenes round seven). The combat props in the cone keep their hard priority (bias_deg).
func interact_candidates() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3500")
	if player_actor == null or world == null or _in_dungeon:
		return out
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3502")
	var pos := player_actor.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3503")
	var fwd := interact_forward()
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3504")
	if ValleyLife.of(self).room_of(self, pos) != "":        # cloud CT: in a room under the town only what is in it answers
		return ValleyLife.of(self).candidates(self, pos, fwd)
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3506")
	if combat_encounters != null and is_instance_valid(combat_encounters):
		var ce := combat_encounters.get_nearest_interactable(pos, fwd, 3.2)
		if not ce.is_empty():
			out.append({"id": "combat:" + String(ce["id"]), "kind": "combat", "ref": String(ce["id"]), "pos": _flat_at(ce.get("pos", pos), pos),
				"reach": 3.4, "fixed": true, "bias_deg": InteractPick.PRIORITY_DEG, "prompt": String(ce.get("prompt", ""))})
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3511")
	var eco := ValleyEconomyBinding.of(self)
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3512")
	if eco != null and eco.session != null:
		if eco.caravans != null:
			var cv := eco.caravans.nearest(pos, ValleyCaravanParties.MEET_RADIUS_M)
			if not cv.is_empty():
				ValleyLife.of(self).quiet.also({"id": "caravan:%d" % int(cv["traffic_id"]), "kind": "caravan", "ref": int(cv["traffic_id"]),   # cloud Y: the road's everyday life
					"pos": _flat_at(cv.get("pos", pos), pos), "reach": ValleyCaravanParties.MEET_RADIUS_M, "fixed": false})
		for rh: Dictionary in eco.rehost_points(pos):
			out.append({"id": "rehost:" + String(rh.get("anchor", "")), "kind": "rehost", "rec": rh, "pos": _flat_at(rh["pos"], pos),
				"reach": ValleyEconomyBinding.REHOST_RADIUS_M, "fixed": true})
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3521")
	if show_legacy_kiosk_props:
		var finds := [
			["station", activity_stations.find_nearest_station(pos) if (activity_stations != null and is_instance_valid(activity_stations)) else {}],
			["waystone", pillar_hub.find_nearest_waystone(pos) if (pillar_hub != null and is_instance_valid(pillar_hub)) else {}],
			["road_encounter", road_encounters.find_nearest_encounter(pos, ValleyRoadEncounters.INTERACT_RADIUS_M) if (road_encounters != null and is_instance_valid(road_encounters)) else {}],
			["wilderness_site", wilderness_sites.find_nearest_site(pos, ValleyWildernessSites.INTERACT_RADIUS_M) if (wilderness_sites != null and is_instance_valid(wilderness_sites)) else {}],
		]
		for f: Array in finds:
			var d: Dictionary = f[1]
			if not d.is_empty():
				# Each list already holds its thing to its own radius; the rule only weighs which is looked at.
				out.append({"id": "%s:%s" % [f[0], String(d["id"])], "kind": String(f[0]), "ref": String(d["id"]),
					"pos": _flat_at(d.get("world_pos", pos), pos), "reach": INF, "fixed": f[0] != "road_encounter"})
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3534")
	var tsites := get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites   # B5: the active theme's own places
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3535")
	if tsites != null:
		out.append_array(tsites.interact_candidates(pos))
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3537")
	var poi := PoiHooks.find(PoiHooks.design_of(self), pos)      # cloud L pois: a place's chest, clue or person (region on only)
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3538")
	if not poi.is_empty():
		var hp: Vector2 = (poi["poi"] as Dictionary)["hook_pos"]
		out.append({"id": "poi:" + String(poi["id"]), "kind": "poi_hook", "hook": String((poi["poi"] as Dictionary)["hook"]),
			"pos": Vector3(hp.x, pos.y, hp.y), "reach": INF, "fixed": true})
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3542")
	if valley_gear != null:
		out.append_array(valley_gear.candidates(pos))
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3544")
	var door := FlagonDoor.of(self)
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3545")
	if door.on_step(pos):
		var e := door.entry()
		out.append({"id": "door:flagon", "kind": "flagon_door", "pos": _flat_at(e.get("door", pos), pos), "reach": INF, "fixed": true,
			"bias_deg": FlagonDoor.STEP_BIAS_DEG})
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3549")
	var mouth := SettlementEntrances.nearest(SettlementEntrances.entrances_of(self), pos)     # region on: a dungeon's mouth
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3550")
	if not mouth.is_empty():
		world.prefetch_site_dungeon(int(mouth.get("slot", 0)))   # WIRING.md item 6: its level builds while they walk up
		out.append({"id": "mouth:" + String(mouth["id"]), "kind": "dungeon_mouth", "rec": mouth, "pos": _flat_at(Vector3((mouth["mouth"] as Vector2).x, 0.0, (mouth["mouth"] as Vector2).y), pos),
			"reach": SettlementEntrances.REACH_M, "fixed": true, "name": SettlementEntrances.place_name(self, mouth)})
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3554")
	var arrivals := get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView   # lane M: collector, warden, refugees
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3555")
	if arrivals != null:
		out.append_array(arrivals.interact_candidates(pos))
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3557")
	out.append_array(ValleyRoadTravel.of(self).interact_candidates(pos))   # W travel: counting house, ferry, the road's party
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3558")
	out.append_array(ValleyLordWorks.of(self).interact_candidates(pos))   # W lord play: tax notice, levy, wall works
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3559")
	out.append_array(ValleyLand.of(self).interact_candidates(pos))  # lane N land: the strip, the race, the quarry, the wood, the pen, the buyer
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3560")
	out.append_array(ValleyEarth.of(self).interact_candidates(pos))  # lane DG: out of a pit too deep to climb
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3561")
	out.append_array(ValleyWorks.of(self).interact_candidates(pos))  # lane DG: the doors, beds and fires players built
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3562")
	out.append_array(ValleyNeeds.of(self).interact_candidates(pos))  # lane N needs: the well, the river, the hatch, the healer
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3563")
	out.append_array(ValleyHamlet.of(self).interact_candidates(pos))  # lane DG: the hearth of the player's place
	# A region settlement's inn bed or stall (region on only; worldgen: the start settlement's inn shows its prompt).
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3565")
	if SettlementServices.design_of(self) != null:
		var sp := SettlementServices.of(self).point_near(pos)
		if not sp.is_empty():
			out.append({"id": "settlement:%s:%s" % [String(sp["kind"]), String(sp["id"])], "kind": "settlement_service", "pt": sp,
				"pos": _flat_at(sp["pos"], pos), "reach": INF, "fixed": true})
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3570")
	out.append_array(ValleyLife.of(self).candidates(self, pos, fwd))  # B2 cloud X: life stations (valley_life.gd)
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3571")
	var talk := ValleyTalk.of(self).nearest(pos, fwd)
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3572")
	if not talk.is_empty():
		out.append({"id": "talk:" + String(talk.key), "kind": "talk", "key": String(talk.key), "name": String(talk.get("name", "")),
			"pos": talk.pos, "reach": ResidentTalk.TALK_REACH_M, "fixed": false})
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3575")
	var crowd := SettlementTalk.crowd_of(self)      # B1: a region settlement's resident in front (region on only)
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3576")
	if crowd != null and not crowd.drawn_agents().is_empty():
		var st := SettlementTalk.of(self).nearest(pos, fwd)
		if not st.is_empty():
			out.append({"id": "settlement_talk:" + String(st.key), "kind": "settlement_talk", "key": String(st.key),
				"name": String(st.get("name", "")), "pos": st.pos, "reach": ResidentTalk.TALK_REACH_M, "fixed": false})
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3581")
	var deeds_v: Variant = session.get(&"deeds") if session != null else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3582")
	if deeds_v != null:
		var dp := _deeds_presenter()
		out.append({"id": "deeds:board", "kind": "deeds_board", "pos": _flat_at(ValleyDeeds.NOTICE_BOARD_POS, pos),
			"reach": ValleyDeedsPresenter.BOARD_REACH_M, "fixed": true})
		out.append({"id": "deeds:granary", "kind": "deeds_granary", "pos": _flat_at(ValleyDeeds.GRANARY_POS, pos),
			"reach": ValleyDeedsPresenter.GRANARY_REACH_M, "fixed": true})
		var obs := dp.observers()
		var keeper: int = ValleyPeople.stall_keeper_near(deeds_v.ensure(), obs, pos, ValleyDeedsPresenter.KEEPER_REACH_M)
		if ValleySiegeLook.stalls_shut(session):
			keeper = 0          # lane N item 26: the stalls are packed away for the siege; the shut stall says so
		for o: Dictionary in obs:
			if keeper != 0 and int(o.id) == keeper:
				out.append({"id": "deeds:stall:%d" % keeper, "kind": "deeds_stall", "ref": keeper,
					"pos": _flat_at(o.pos, pos), "reach": ValleyDeedsPresenter.KEEPER_REACH_M, "fixed": true})
		if keeper == 0:
			# Round ten: a stall nobody keeps (night, the evening at the Flagon, its keeper about the square) says so.
			var shut := dp.shut_stall_near(pos)
			if shut >= 0:
				out.append({"id": "deeds:stall_shut:%d" % shut, "kind": "deeds_stall_shut", "ref": shut,
					"pos": dp.stall_front_at(shut, pos.y), "reach": ValleyDeedsPresenter.STALL_REACH_M, "fixed": true,
					"bias_deg": -InteractPick.PRIORITY_DEG})     # it only says "closed": anything that answers goes first
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3603")
	if ThemeTown.on():                               # B5: a theme with a town of its own names what is offered in it
		out = out.filter(func(c: Dictionary) -> bool: return ThemeTown.offers(String(c["id"])) \
			and not (tsites != null and String(c["kind"]) == "talk" and tsites.keeps(String(c.get("key", "")))))
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_candidates:3606")
	return out


## What E would do is worked out afresh once a day (the first asking after a midnight takes some 60 ms, the next 1):
## asked here ahead of time, and as above ground when he is below it, because he wakes up the stair. It changes nothing.
func warm_interact() -> void:
	var zzt := Time.get_ticks_usec()
	var below := _in_dungeon
	zzt = LoadTrace.zz(zzt, "living_valley.gd warm_interact:3613")
	_in_dungeon = false
	zzt = LoadTrace.zz(zzt, "living_valley.gd warm_interact:3614")
	interact_candidates()
	zzt = LoadTrace.zz(zzt, "living_valley.gd warm_interact:3615")
	_in_dungeon = below


## A thing's place at the player's height: the old checks were all flat, and some anchors carry no height.
static func _flat_at(at: Variant, pos: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var v: Vector3 = at if at is Vector3 else pos
	zzt = LoadTrace.zz(zzt, "living_valley.gd _flat_at:3621")
	return Vector3(v.x, pos.y, v.z)


## What the interact key would use now ({} when nothing is in reach); the prompt asks the same.
func interact_target() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cands := interact_candidates()
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_target:3627")
	if ValleyKeyGate.fight_on(self) != &"":      # in a fight only what belongs to it is there to be picked (ValleyKeyGate)
		cands = cands.filter(func(t: Dictionary) -> bool: return ValleyKeyGate.fight_keeps(self, t))
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_target:3629")
	last_interact_target = {} if player_actor == null else ValleyFirstHour.of(self).pick(_interact_pick, cands, player_actor.global_position, interact_forward())
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_target:3630")
	return last_interact_target


## What interact_target() answered last: the thing the words of interact_prompt() are about.
var last_interact_target := {}


## The prompt for what the key would use now ("" when nothing): the words the HUD shows (ValleyHUD reads this for
## the player's own spot), from the one rule the key acts by (key_use).
func interact_prompt() -> String:
	var zzt := Time.get_ticks_usec()
	if _in_dungeon:
		var lying := valley_gear.candidate(player_actor.global_position) if valley_gear != null and player_actor != null else {}
		return ScreenWords.raw("valley.living.take_up", {"name": String(lying["name"])}) if not lying.is_empty() else site_dungeon_prompt()
	zzt = LoadTrace.zz(zzt, "living_valley.gd interact_prompt:3643")
	return ValleyThiefLife.with_steal(self, String(key_use().get("words", "")))      # cloud X stealth: "[T] Lift something" beside it


## The interact key's one rule above ground (QA audit 1 item 3): what E does and the words the HUD shows for it, read
## from here by both. The pick (InteractPick) when it has words; else the old uses' table (legacy_use), which acts
## only as far as its words are shown; else nothing. {} when E does nothing: no words, no act.
##   {"words": String, "pick": Dictionary}   E uses the pick (use_interact_target)
##   {"words": String, "act": StringName}    E does an old use (&"rest", &"forge", &"barrow")
func key_use() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or world == null or _in_dungeon:
		return {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd key_use:3654")
	var t := interact_target()
	zzt = LoadTrace.zz(zzt, "living_valley.gd key_use:3655")
	var w := pick_words(t)
	zzt = LoadTrace.zz(zzt, "living_valley.gd key_use:3656")
	if w != "":
		return {"words": w, "pick": t}
	zzt = LoadTrace.zz(zzt, "living_valley.gd key_use:3658")
	var pos := player_actor.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd key_use:3659")
	var act := legacy_key_action(pos)
	zzt = LoadTrace.zz(zzt, "living_valley.gd key_use:3660")
	if act != &"" and (ValleyKeyGate.fight_on(self) == &"" or act == &"barrow" and ValleyKeyGate.fight_on(self) != &"bout"):
		return {"words": String(legacy_use(pos).get("words", "")), "act": act}
	zzt = LoadTrace.zz(zzt, "living_valley.gd key_use:3662")
	return {}


## The words for the pick `t` ("" when it has none, and then the key does not use it).
func pick_words(t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	match String(t.get("kind", "")):
		"combat":
			return String(t.get("prompt", ""))
		"caravan":
			return ScreenWords.raw("valley.living.meet_the_caravan")
		"rehost":
			return "[@interact] %s" % String((t.rec as Dictionary).get("prompt", (t.rec as Dictionary).get("label", ScreenWords.w("valley.land.look"))))
		"station":
			return ScreenWords.raw("valley.living.use", {"short_label": String(activity_stations.find_nearest_station(player_actor.global_position).get("short_label", ScreenWords.w("valley.living.station")))})
		"waystone":
			return ScreenWords.raw("valley.living.inspect", {"short_label": String(pillar_hub.find_nearest_waystone(player_actor.global_position).get("short_label", ScreenWords.w("valley.living.notice_post")))})
		"road_encounter":
			return ScreenWords.raw("valley.living.speak_with", {"short_label": String(road_encounters.find_nearest_encounter(player_actor.global_position, ValleyRoadEncounters.INTERACT_RADIUS_M).get("short_label", ScreenWords.w("valley.living.traveller")))})
		"wilderness_site":
			return ScreenWords.raw("valley.living.inspect", {"short_label": String(wilderness_sites.find_nearest_site(player_actor.global_position, ValleyWildernessSites.INTERACT_RADIUS_M).get("short_label", ScreenWords.w("valley.living.landmark")))})
		"flagon_door":
			return "[@interact] %s" % ThemeData.word("prompt.flagon_door", ScreenWords.w("valley.living.enter_the_sunken_flagon"))
		"settlement_service":
			var sp: Dictionary = t.get("pt", {})
			if String(sp.get("kind", "")) == "bed":
				return ScreenWords.raw("valley.living.take_a_bed_at_the_inn") if String(sp.get("seller", "")) == "" else ScreenWords.raw("valley.living.ask_for_a_bed", {"seller": String(sp["seller"])})
			return ScreenWords.raw("valley.living.trade") if String(sp.get("seller", "")) == "" else ScreenWords.raw("valley.living.trade_with", {"seller": String(sp["seller"])})
		"talk", "settlement_talk":
			return ScreenWords.raw("valley.living.talk_to", {"name": String(t.get("name", "them"))})
		"gear_heap":
			return ScreenWords.raw("valley.living.take_up", {"name": String(t.get("name", ScreenWords.w("valley.living.your_things")))})
		"home_chest":
			return ScreenWords.raw("valley.living.open_your_chest")
		"deeds_board":
			return "[@interact] %s" % ThemeData.word("prompt.board", ScreenWords.w("valley.living.read_the_notice_board"))
		"deeds_granary":
			var mark := OldDeeds.granary(session.chronicle, session.active_settlement_id, local_slot)   # cloud PR: named for an old deed
			return "[@interact] %s" % String(mark.get("title", ThemeData.word("prompt.granary", ScreenWords.w("valley.living.the_tithe_granary"))))
		"deeds_stall":
			return "[@interact] %s" % ThemeData.word("prompt.stall", ScreenWords.w("valley.living.trade_at_the_stall"))
		"dungeon_mouth":
			var dm_rec: Dictionary = t.get("rec", {}) as Dictionary
			var dm: Dictionary = world.site_dungeons.site_for_slot(int(dm_rec.get("slot", 0))) if world.site_dungeons != null else {}
			var dm_site := String(dm.get("site_id", ""))
			# cloud DB: one place, one name (the plan's title, as the banner has it; the POI's name only when there is no
			# plan); life after (what became of the place); the reading (signs; kind and size band from SiteSize; danger)
			var dm_go := ScreenWords.raw("valley.living.go_down_into", {"near": SiteDungeonStory.title_name(dm.plan, dm.get("near", {}))}) if not dm.is_empty() \
				else ScreenWords.raw("valley.living.go_down_into_the", {"name": String(t.get("name", "dark"))})
			return SiteAfterLive.mouth_prompt(session, dm_site, dm_go) + DelveLive.mouth_line(self, dm_rec)
		"deeds_stall_shut":
			return "[@interact] %s" % ThemeData.word("prompt.stall_shut", ScreenWords.w("valley.living.look_over_the_stall"))
		"realm_arrival":
			return RealmArrivalsView.prompt_for(t)
		ValleyLife.KIND:
			return ValleyLife.of(self).prompt(self, t)
		"w_travel", "w_lord", "works":  # lane DG: works
			return String(t.get("prompt", ""))
		"land":  # lane N land
			return ValleyLand.prompt_for(t)
		"earth_out":                                # lane DG
			return ValleyEarth.of(self).prompt_for(t)
		"needs":  # lane N needs
			return ValleyNeeds.of(self).healer_said(ValleyNeeds.of(self).prompt_of(String(t.get("ref", "")))) + (RealmLawLife.well_suffix(self) if String(t.get("ref", "")) == "well" else "")
		ValleyHamlet.KIND:  # lane DG
			return ValleyHamlet.of(self).prompt()
		"theme_site":
			var tsp := get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites
			return tsp.prompt_for(t) if tsp != null else ""
		"poi_hook":
			return String({"loot": ScreenWords.raw("valley.living.open_the_chest"), "person": ScreenWords.raw("valley.living.talk")}.get(String(t.get("hook", "")), ScreenWords.raw("valley.living.look_closer")))
	zzt = LoadTrace.zz(zzt, "living_valley.gd pick_words:3732")
	return ""


## Uses the chosen thing. True when the key was used.
func use_interact_target(t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var kind := String(t.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "living_valley.gd use_interact_target:3738")
	var pos := player_actor.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd use_interact_target:3739")
	match kind:
		"combat":
			var rec := combat_encounters.loot_record(String(t.ref))
			if not rec.is_empty():
				last_combat_interact_receipt = valley_gear.search_body(rec)
				return true
			var ce_res := combat_encounters.interact_with(String(t.ref), weapon_loadout)
			last_combat_interact_receipt = ce_res.duplicate(true)
			if bool(ce_res.get("ok", false)):
				var ce_kind := String(ce_res.get("kind", ""))
				if ce_kind == "armory_rack":
					valley_gear.open_shop(String(ce_res.get("keeper", "smith")))
				if hud_orchestrator != null:
					hud_orchestrator.play_ui_foley(&"button_click")
				if hud != null and not String(ce_res.get("notice", "")).is_empty():
					hud.show_toast(String(ce_res["notice"]))
				_hud_last_sig = ""
				_refresh_hud_if_dirty()
			return true
		"caravan":
			ValleyEconomyBinding.of(self).open_caravan_card(int(t.ref))
			return true
		"rehost":
			return ValleyEconomyBinding.of(self).open_rehost(t.rec as Dictionary)
		"station":
			action_open_activity_station(String(t.ref))
			return true
		"waystone":
			action_interact_waystone(String(t.ref), false)
			return true
		"road_encounter":
			action_open_road_encounter(String(t.ref))
			return true
		"wilderness_site":
			action_open_wilderness_site(String(t.ref))
			return true
		"flagon_door":
			return FlagonDoor.of(self).try_interact(pos)
		"settlement_service":
			return SettlementServices.of(self).use_point(t.get("pt", {}) as Dictionary)
		"gear_heap":
			return valley_gear.take_heap(String(t.ref)) > 0
		"home_chest":
			return valley_gear.open_chest(session.active_settlement_id) != null
		"talk":
			return ValleyTalk.of(self).interact_from_player()     # the same resident: the candidate came from its nearest()
		"settlement_talk":   # B1: a region settlement's resident (region on)
			return not SettlementTalk.of(self).talk_to_key(String(t.get("key", ""))).is_empty()
		"dungeon_mouth":
			return SettlementEntrances.of(self).enter(t.rec as Dictionary)
		"deeds_board":
			_deeds_presenter().open_board()
			return true
		"deeds_granary":
			_deeds_presenter().open_granary()
			return true
		"deeds_stall":
			_deeds_presenter().open_stall(int(t.ref))
			return true
		"deeds_stall_shut":
			var dp := _deeds_presenter()
			dp._toast(dp.closed_stall_line())
			return true
		"realm_arrival":
			var arr := get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
			return arr != null and arr.interact(String(t.ref))
		ValleyLife.KIND:
			return ValleyLife.of(self).use(self, t)
		"w_travel":
			return ValleyRoadTravel.of(self).interact(t)
		"w_lord":
			return ValleyLordWorks.of(self).interact(t)
		"works":  # lane DG: a door, a bed or a fire somebody built
			return ValleyWorks.of(self).interact(t)
		"land":  # lane N land
			return ValleyLand.of(self).interact(t)
		"earth_out":                                # lane DG
			return ValleyEarth.of(self).interact(local_slot, t)
		"needs":  # lane N needs
			return ValleyNeeds.of(self).interact(t)
		ValleyHamlet.KIND:  # lane DG
			return ValleyHamlet.of(self).interact(t)
		"theme_site":
			var tsu := get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites
			return tsu != null and tsu.interact(String(t.ref))
		"poi_hook":
			return PoiHooks.interact(self, player_actor.global_position)
	zzt = LoadTrace.zz(zzt, "living_valley.gd use_interact_target:3826")
	return false


func action_context_interact() -> void:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or world == null or player_actor.is_down():     # (the HUD shows no prompt then)
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_context_interact:3832")
	var pos := player_actor.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_context_interact:3833")
	if hud != null:
		hud.ask_prompt_now()               # the words asked anew in the moment of the key
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_context_interact:3835")
	if _in_dungeon:
		if valley_gear != null and not valley_gear.candidate(pos).is_empty():   # what he laid down below
			valley_gear.take_heap(String(valley_gear.candidate(pos)["ref"]))
		elif not site_dungeon_interact() and at_way_out(pos):  # WIRING.md item 6: a site level's key, lock, lever, secret or stair
			action_toggle_dungeon()        # the way out is where he came down; elsewhere no words and no act (dungeon_prompt)
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_context_interact:3841")
	if ValleyTalk.of(self).is_open():
		return
	# One rule (key_use): E does what the HUD's words say, and nothing where it shows none. Another system's words on
	# the HUD (lane N's family, the war band, horses: their own key handler had the press) are not ours to act on.
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_context_interact:3845")
	var u := key_use()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_context_interact:3846")
	if u.is_empty() or (hud != null and hud.prompt_is_manual() and hud.prompt_text() != String(u["words"])):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_context_interact:3848")
	if u.has("pick"):
		use_interact_target(u["pick"] as Dictionary)
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_context_interact:3851")
	match u["act"] as StringName:
		&"barrow":
			SettlementEntrances.from_save(self, null)   # Belorgard's own stair: no region mouth's way back is kept
			action_toggle_dungeon()
		&"rest":
			ValleyRest.of(self).ask_inn()  # lane N time (QA audit 1 item 8): the room is asked for on a card, by night only
		&"forge":
			action_forge_ask()     # lane X: once a day; the hours and the pay are asked on a card (SP S16)


## E at the forge: six hours are never taken unasked. A card says the hours, the pay and when he is done; the yes is
## action_forge_shift. Worked already today: the old toast says when again.
func action_forge_ask() -> void:
	var zzt := Time.get_ticks_usec()
	var dl := session.deeds if session != null else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_forge_ask:3865")
	if dl != null and ValleyRegard.keeper_manner(session, local_slot, dl.store, dl.person_by_key("orin_forge")) != "":      # SP S26
		if hud != null:
			hud.show_toast(ValleyRegard.keeper_line("smith", ""))
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_forge_ask:3869")
	var life := ValleyLife.of(self).provider("skills") as ValleySkillsLife
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_forge_ask:3870")
	if life == null or not life.ask_shift(self):
		action_forge_shift()


## A shift at the smithy's forge, as the HUD's "Work at the Smithy" offers it. The session's router holds the one
## rule (ValleySkillLessons "shift": once, then not until the dawn after it ends); taken, the wage is paid once and
## the skills provider runs the clock on by the shift's hours; refused, the toast says why and when.
func action_forge_shift() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_forge_shift:3880")
	var r := session.submit_sim_command(local_slot, &"day_labour", {workplace = &"smithy"})
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_forge_shift:3881")
	var res: Dictionary = r.get("result", {}) if r.get("result") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_forge_shift:3882")
	if not bool(r.get("ok", false)):
		if hud != null:
			hud.show_toast(String(res.get("text", ScreenWords.w("valley.living.the_smith_has_no_work_for_you"))))
		return r
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_forge_shift:3886")
	if hud_orchestrator != null:
		hud_orchestrator.play_ui_foley(&"coin_clink")
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_forge_shift:3888")
	if hud != null:
		var hrs := int((ValleySurfaces.WORKPLACES[&"smithy"] as Dictionary)["hours"])
		hud.show_toast(ScreenWords.w("valley.living.you_put_in_a_hour_shift_at_the", {"hrs": hrs}))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_forge_shift:3891")
	return r


## The old uses of the interact key from before InteractPick: the barrow's stair, a room at the Flagon, a shift at the
## smithy. One table for the HUD's words and the key's act: each acts only where its words are shown, within
## ValleyHUD.PROXIMITY_PROMPT_RADIUS_M of its point (the smithy along its front, SMITHY_REACH_M from the forge). They
## used to act 6-8 m out with words at 3 m (QA audit 1: E at a quest's door, nothing on the HUD, slept 13 hours).
## On a tie the earlier row wins (the forge before the barrow's stair 8 m off: "Work at the Smithy" never takes
## anybody underground, PC play review).
const LEGACY_USES := [
	{"act": &"forge", "anchor": "smithy_yard", "words": "valley.living.work_at_the_smithy"},
	{"act": &"barrow", "anchor": "barrow_mouth", "words": ""},      # its theme's words (hollowbone.json)
	{"act": &"rest", "anchor": "tavern_door", "words": "valley.living.rest_at_the_tavern"},
]
## Tests only (test_z_belorgard_fit FIT8, test_z_e_rule: the planted fault): the old uses act at their old reach
## (barrow 6 m, Flagon 8 m, forge 7 m) with words only at the prompt's, as before this rule.
var planted_old_reach := false


## The old use at `pos`, {act, words, distance_m}, the nearest of LEGACY_USES; {} when none is within
## ValleyHUD.PROXIMITY_PROMPT_RADIUS_M (the smithy along its front, SMITHY_REACH_M from the forge; the barrow all the way
## from before its arch to the foot of its stair).
func legacy_use(pos: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if world == null or _in_dungeon:
		return {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd legacy_use:3916")
	var ad: Dictionary = world.anchors
	zzt = LoadTrace.zz(zzt, "living_valley.gd legacy_use:3917")
	var best := {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd legacy_use:3918")
	var best_d := ValleyHUD.PROXIMITY_PROMPT_RADIUS_M
	zzt = LoadTrace.zz(zzt, "living_valley.gd legacy_use:3919")
	for row: Dictionary in ScreenWords.said(LEGACY_USES):
		var k := String(row["anchor"])
		if not ad.has(k) or not ThemeTown.offers("act:" + String(row["act"])):
			continue
		var wp: Vector3 = ValleyHUD._anchor_point(world, ad, k)
		if k == "tavern_door":
			wp = FlagonDoor.rest_point_for(self, wp)  # WS2: the rest is offered at the Flagon's door
		var d := Vector2(pos.x - wp.x, pos.z - wp.z).length()
		if k == "smithy_yard":    # the smithy is a building: its work is offered along its front, not at one point
			d = maxf(0.0, d - (ValleyHUD.SMITHY_REACH_M - ValleyHUD.PROXIMITY_PROMPT_RADIUS_M))
		var words := String(row["words"])
		if k == "barrow_mouth":
			d = world.barrow_mouth_m(pos)
			words = "[@interact] " + String((BarrowEnd.text()["prompts"] as Dictionary)["mouth"])
		if d <= best_d and (best.is_empty() or d < float(best["distance_m"])):
			best_d = d
			best = {"act": row["act"], "words": words, "distance_m": d}
	zzt = LoadTrace.zz(zzt, "living_valley.gd legacy_use:3936")
	if not best.is_empty() and best["act"] == &"forge":
		best["words"] = ValleyHUD._smithy_prompt(self, String(best["words"]))   # lane X: "worked today, again after dawn"
	zzt = LoadTrace.zz(zzt, "living_valley.gd legacy_use:3938")
	return best


## What the interact key does at `pos` when nothing with words is picked: the act of legacy_use (&"" for nothing).
## With planted_old_reach the old wider reach comes back, acting where no words are shown (the planted fault).
func legacy_key_action(pos: Vector3) -> StringName:
	var zzt := Time.get_ticks_usec()
	if planted_old_reach and world != null:
		var tavern_w := FlagonDoor.of(self).rest_point(world.world_pos(Vector3(world.anchors.tavern_door)))
		var smithy_w: Vector3 = world.smithy_pos if world.smithy_pos != Vector3.ZERO else world.world_pos(Vector3(world.anchors.smithy_yard))
		var portal_w := world.world_pos(Vector3(world.anchors.dungeon_portal))
		var smithy_d := Vector2(pos.x - smithy_w.x, pos.z - smithy_w.z).length()
		var forge_first := smithy_d < ValleyHUD.SMITHY_REACH_M + 0.5 \
			and maxf(0.0, smithy_d - (ValleyHUD.SMITHY_REACH_M - ValleyHUD.PROXIMITY_PROMPT_RADIUS_M)) <= Vector2(pos.x - portal_w.x, pos.z - portal_w.z).length()
		if pos.distance_to(portal_w) < 6.0 and not forge_first:
			return &"barrow"
		if pos.distance_to(tavern_w) < 8.0:
			return &"rest"
		if smithy_d < ValleyHUD.SMITHY_REACH_M + 0.5:
			return &"forge"
		return &""
	zzt = LoadTrace.zz(zzt, "living_valley.gd legacy_key_action:3958")
	var lu := legacy_use(pos)
	zzt = LoadTrace.zz(zzt, "living_valley.gd legacy_key_action:3959")
	return lu["act"] if not lu.is_empty() else &""


## The words for the key below ground: what lies or stands in reach, or the way out where he came down; else none.
func dungeon_prompt() -> String:
	var zzt := Time.get_ticks_usec()
	return interact_prompt()


func quick_save_path() -> String:
	var zzt := Time.get_ticks_usec()
	if quick_save_base != "":
		return ValleySession.normalize_save_path(quick_save_base)
	zzt = LoadTrace.zz(zzt, "living_valley.gd quick_save_path:3970")
	if autosave_manager != null and session != null and session.game_session != null:
		var qm := autosave_manager.quicksave_slot_path(session.game_session.world_id)
		if bool(qm.get("ok", false)):
			return String(qm["path"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd quick_save_path:3974")
	return ProjectSettings.globalize_path("user://realm_valley_quicksave.rlmsav")


func action_quick_save(quiet := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session != null and session.game_session != null and AutosaveManager.is_ironman_session(session.game_session):
		var err_res := {"ok": false, "code": "ironman", "error": "quicksave is disabled in ironman mode"}
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.this_journey_keeps_itself_there"))
		return err_res
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3983")
	settle_fall()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3984")
	ValleyPassage.finish(self)             # a defeat's hours are whole before they are written
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3985")
	var save_summary := session.last_voxel_state_summary.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3986")
	if road_encounters != null and is_instance_valid(road_encounters):
		save_summary["road_encounters_state"] = road_encounters.export_state_dict()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3988")
	if wilderness_sites != null and is_instance_valid(wilderness_sites):
		save_summary["wilderness_sites_state"] = wilderness_sites.export_state_dict()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3990")
	var res := session.save_valley(quick_save_path(), save_summary, {save_kind = SaveGame.SAVE_KIND_QUICK})
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3991")
	if bool(res.get("ok", false)):
		_unsaved_s = 0.0
		_unsaved_when_taken = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3994")
	if not bool(res.get("ok", false)) and not quiet:
		push_warning("REALM Living Valley: quick save failed: " + String(res.get("error", "")))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3996")
	if hud != null:
		hud.show_toast(ScreenWords.w("valley.living.journey_saved") if bool(res.get("ok", false)) else ScreenWords.w("valley.pause_menu.the_journey_could_not_be_saved"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_save:3998")
	return res


func action_quick_load(quiet := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var res := session.load_valley(quick_save_path())
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_load:4003")
	_town_name = _TownName.swap(_town_name, session.recorded_name(session.valley_map.hub_settlement_id()))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_load:4004")
	if bool(res.get("ok", false)):
		_forget_defeat()
		ValleyWarBand.of(self).forget_bodies()
		_unsaved_s = 0.0
		_unsaved_when_taken = 0.0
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
		ValleyOrientation.sky_to_chronicle(self)  # lane N time (QA audit 1 round 2): the sky is the saved hour again ...
		ValleyEconomyBinding.of(self).after_world_ready()  # WS7: restored position/loadout/roadside state (... and the saved minute, LivingClock.restore_minutes)
		_bind_hud_orchestrator()
		apply_live_weather_to_scene()
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.journey_restored"))
	else:
		if not quiet:
			push_warning("REALM Living Valley: quick load failed: " + String(res.get("error", "")))
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.there_is_no_quick_save_to_go") if not FileAccess.file_exists(quick_save_path()) else ScreenWords.w("valley.living.the_saved_journey_could_not_be"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_quick_load:4039")
	return res


## V173: a journey begun in a mod's world goes on without the mod, and says so when it is opened.
func _say_pack_preset_off() -> void:
	var zzt := Time.get_ticks_usec()
	var said := PackPresets.off_words(session.preset_name, session.pack_preset) if session != null else ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _say_pack_preset_off:4045")
	var more := CultureRegistry.off_words() if session != null else ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _say_pack_preset_off:4046")
	if more != "":
		said = said + "\n" + more if said != "" else more
	zzt = LoadTrace.zz(zzt, "living_valley.gd _say_pack_preset_off:4048")
	if said != "" and hud != null:
		hud.show_toast(said, 8.0)


## A journey was loaded over a down or its lost hours: that defeat belongs to the journey left behind. The hero stands
## in the loaded one, owing it nothing.
func _forget_defeat() -> void:
	var zzt := Time.get_ticks_usec()
	ValleyPassage.drop(self)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _forget_defeat:4056")
	defeat_plan = {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _forget_defeat:4057")
	_downed_t = -1.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _forget_defeat:4058")
	if player_actor != null and is_instance_valid(player_actor) and player_actor.downed_t >= 0.0:
		player_actor.get_up(1.0)


## The save and load keys while a talk, a card or a page is open: they used to do nothing and say nothing. The save is made
## (what is open changes nothing in it); going back to a save waits until it is closed. Both are said over the page.
func _quick_key_over_a_page(event: InputEvent) -> bool:
	var zzt := Time.get_ticks_usec()
	var saves := _action_pressed(event, &"quick_save")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _quick_key_over_a_page:4066")
	if not saves and not _action_pressed(event, &"quick_load"):
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _quick_key_over_a_page:4068")
	if not (_is_any_modal_open() or back_is_taken()):
		return false                 # nothing open: the keys work as they do in play, below
	zzt = LoadTrace.zz(zzt, "living_valley.gd _quick_key_over_a_page:4070")
	if hud_orchestrator != null and hud_orchestrator.is_dev_console_open():
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _quick_key_over_a_page:4072")
	var caps := preload("res://ui/kit/ui_keycap.gd")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _quick_key_over_a_page:4073")
	if saves:
		var r := action_quick_save()
		say_over_page(ScreenWords.w("valley.living.journey_saved") if bool(r.get("ok", false)) else (ScreenWords.w("valley.living.this_journey_keeps_itself_there") \
			if String(r.get("code", "")) == "ironman" else ScreenWords.w("valley.pause_menu.the_journey_could_not_be_saved")))
	else:
		say_over_page(ScreenWords.w("valley.living.close_this_first_then_takes_you", {"caps": caps.action_text(&"quick_load", caps.pad_connected())}))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _quick_key_over_a_page:4079")
	get_viewport().set_input_as_handled()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _quick_key_over_a_page:4080")
	return true


var _over_page: OverPageLine = null

func say_over_page(text: String, seconds: float = OverPageLine.SECONDS) -> void:
	var zzt := Time.get_ticks_usec()
	if _over_page == null or not is_instance_valid(_over_page):
		_over_page = OverPageLine.new()
		add_child(_over_page)
	zzt = LoadTrace.zz(zzt, "living_valley.gd say_over_page:4089")
	_over_page.say(text, hud_orchestrator.text_scale if hud_orchestrator != null else 1.0, seconds)


static func _action_pressed(event: InputEvent, action_id: StringName, exact_match := false) -> bool:
	var zzt := Time.get_ticks_usec()
	return InputMap.has_action(action_id) and event.is_action_pressed(action_id, false, exact_match)


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if not _ready_done or is_automated_mode():
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4099")
	if pause_menu != null and pause_menu.visible:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4101")
	if _quick_key_over_a_page(event) or _exchange_open():
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4103")
	if ValleyAnvil.is_on(self):
		return
	# A station, road encounter, wilderness site or waystone is on the interaction card: the back keys leave it.
	# (These come before the orchestrator check below because the card counts as one of its modals.)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4107")
	if is_wilderness_site_open():
		if _action_pressed(event, &"menu_back") or _action_pressed(event, &"pause") or _action_pressed(event, &"ui_cancel"):
			action_close_wilderness_site(true)
			get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4112")
	if is_road_encounter_open():
		if _action_pressed(event, &"menu_back") or _action_pressed(event, &"pause") or _action_pressed(event, &"ui_cancel"):
			action_close_road_encounter(true)
			get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4117")
	if activity_stations != null and is_instance_valid(activity_stations) and activity_stations.is_modal_open():
		if _action_pressed(event, &"menu_back") or _action_pressed(event, &"pause") or _action_pressed(event, &"ui_cancel"):
			action_close_activity_station(true)
			get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4122")
	if pillar_hub != null and is_instance_valid(pillar_hub) and pillar_hub.is_card_open():
		if _action_pressed(event, &"menu_back") or _action_pressed(event, &"pause") or _action_pressed(event, &"ui_cancel"):
			pillar_hub.close_card()
			sync_modal_input_state(true)
			get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4128")
	if hud_orchestrator != null and hud_orchestrator.is_any_modal_open():
		return

	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4131")
	if _dev_shortcuts and OS.is_debug_build() and _action_pressed(event, &"debug_worldline"):
		action_toggle_worldline()
		get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4135")
	if _action_pressed(event, &"open_worldline"):
		action_toggle_worldline_ledger()
		get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4139")
	if _action_pressed(event, &"open_ledger"):
		action_toggle_realm_ledger()
		get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4143")
	if _action_pressed(event, &"open_chronicle_book"):
		action_toggle_book()
		get_viewport().set_input_as_handled()
		return

	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4148")
	if hud != null and hud.is_any_overlay_open():
		if hud_orchestrator == null and _action_pressed(event, &"open_map"):
			action_toggle_map()
			get_viewport().set_input_as_handled()
		return

	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4154")
	if hud_orchestrator == null and _action_pressed(event, &"open_map"):
		action_toggle_map()
	elif _action_pressed(event, &"toggle_help"):
		if hud != null:
			hud.toggle_help()
	elif _action_pressed(event, &"interact"):
		action_context_interact()
	elif _action_pressed(event, &"steal"):
		ValleyThiefLife.of(self).steal_key(self)      # cloud X stealth
	elif _action_pressed(event, &"swap_weapon"):
		action_cycle_weapon_slot(1)
	elif _action_pressed(event, &"use_quick_item"):
		valley_gear.use_first()
	elif QuickBar.cell_of_event(event) != 0:
		action_press_quick(QuickBar.cell_of_event(event))
	elif _action_pressed(event, &"cast_bolt"):
		# The cast key (G, pad LB), like the staff's own attack: the readied spell, a touch up close, a bolt further off.
		action_press_cast()
	elif _action_pressed(event, &"spell_radial"):
		action_select_spell(-1)
	elif _dev_shortcuts and _action_pressed(event, &"debug_deed_burn"):
		action_perform_deed("burn_granary")
	elif _dev_shortcuts and _action_pressed(event, &"debug_deed_grain"):
		action_perform_deed("deliver_grain")
	elif _dev_shortcuts and _action_pressed(event, &"debug_deed_raiders"):
		action_perform_deed("kill_bandit_captain")
	elif _dev_shortcuts and _action_pressed(event, &"debug_toggle_dungeon"):
		action_toggle_dungeon()
	elif _dev_shortcuts and _action_pressed(event, &"debug_cycle_hamlet"):
		action_cycle_hamlet()
	elif _action_pressed(event, &"quick_save"):
		action_quick_save()
	elif _action_pressed(event, &"quick_load"):
		if FileAccess.file_exists(quick_save_path()):
			_behind_card(ScreenWords.w("valley.pause_menu.the_living_valley"), "", ScreenWords.w("valley.living.the_journey_goes_on"), action_quick_load)
		else:
			action_quick_load()
	else:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unhandled_input:4193")
	get_viewport().set_input_as_handled()


# ================================================================== Phase 6B Live Combat, 4-Slot Loadout, Dirty-Flag HUD & GraphicsQuality

func _mount_combat_stack() -> void:
	var zzt := Time.get_ticks_usec()
	_ensure_gear()
	# P5 creator: the purse, the skills and the tie of a new journey's character (what he owns, StartGear gave at boot).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4201")
	if String(session_config.get("mode", "")) == "new_game" and _initial_load_path == "":
		var cr := CreatorJourney.creator_from(session_config, session)
		if not cr.is_empty():
			CreatorRules.apply_to_session(session, local_slot, cr)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4206")
	player_projectiles_root = Node3D.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4207")
	player_projectiles_root.name = "PlayerProjectiles"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4208")
	add_child(player_projectiles_root)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4210")
	weapon_trail_vfx = WeaponTrailVfx.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4211")
	weapon_trail_vfx.name = "PlayerWeaponTrail"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4212")
	add_child(weapon_trail_vfx)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4213")
	if weapon_trail_vfx.get_sparks_multimesh() != null:
		weapon_trail_vfx.get_sparks_multimesh().visible = false

	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4216")
	combat_sys = CombatSys.new(valley_seed)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4217")
	combat_encounters = _ValleyCombatEncounters.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4218")
	combat_encounters.name = "ValleyCombatEncounters"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4219")
	add_child(combat_encounters)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4220")
	combat_encounters.build_encounters(world, valley_seed, DisplayServer.get_name() != "headless")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4221")
	if not combat_encounters.combat_hit.is_connected(_on_combat_hit):
		combat_encounters.combat_hit.connect(_on_combat_hit)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4223")
	if not combat_encounters.parry_triggered.is_connected(_on_parry_triggered):
		combat_encounters.parry_triggered.connect(_on_parry_triggered)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4225")
	if not combat_encounters.loot_dropped.is_connected(_on_loot_dropped):
		combat_encounters.loot_dropped.connect(_on_loot_dropped)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4227")
	if not combat_encounters.spar_completed.is_connected(_on_spar_completed):
		combat_encounters.spar_completed.connect(_on_spar_completed)
		combat_encounters.duelist_said.connect(func(t: String, call_watch: bool) -> void:
			if hud != null:
				hud.show_toast(t)
			if call_watch:
				_deeds_presenter().struck_aldric())
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_combat_stack:4234")
	if not combat_encounters.enemy_attack_resolved.is_connected(_on_enemy_attack_resolved):
		combat_encounters.enemy_attack_resolved.connect(_on_enemy_attack_resolved)


## What a resident says in passing of the town: its quarrel (cloud MQ), else its troubles (ValleyDeeds.town_bark).
func _town_line(key: String, max_chars: int) -> String:
	var zzt := Time.get_ticks_usec()
	var own := ThemeLife.bark(session, local_slot, key, max_chars)      # B5: the theme's people on what the player did for them
	zzt = LoadTrace.zz(zzt, "living_valley.gd _town_line:4241")
	if own != "" or not ThemeTown.runs("town_talk"):
		return own
	zzt = LoadTrace.zz(zzt, "living_valley.gd _town_line:4243")
	var quarrel := ValleyMatters.town_bark(self, key, max_chars)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _town_line:4244")
	return quarrel if quarrel != "" else session.deeds.town_bark(local_slot, key, max_chars)


## A line of _town_line was heard by the player (B5: the theme's people do not say it again today).
func _town_said(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	ThemeLife.bark_said(session, local_slot, line)


## AI track. `session_config.ai_stack = false` leaves the valley without residents, traffic and wildlife.
func _ai_stack_enabled() -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(session_config.get("ai_stack", true))


func _mount_ai_stack(force_visuals: bool = false) -> void:
	var zzt := Time.get_ticks_usec()
	_unmount_ai_stack()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_ai_stack:4259")
	if not _ai_stack_enabled() or world == null or not is_instance_valid(world):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_ai_stack:4261")
	var st: Dictionary = session.get_structure_state(world.settlement_id) if session != null else {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_ai_stack:4262")
	ai_director = AiDirector.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_ai_stack:4263")
	add_child(ai_director)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_ai_stack:4264")
	ai_director.setup(self, world, {
		"world_seed": valley_seed + _hamlet_idx * 97,
		"visuals": force_visuals or DisplayServer.get_name() != "headless",
		"local_slot": local_slot,
		"combat": combat_encounters,
		"caption_strip": caption_strip,
		"ai_clock": String(session_config.get("ai_clock", "follow")),
		"ai_residents": bool(session_config.get("ai_residents", true)),
		"ai_traffic": bool(session_config.get("ai_traffic", true)) and ThemeTown.runs("traffic"),
		"ai_wildlife": bool(session_config.get("ai_wildlife", true)),
		"ai_yard": bool(session_config.get("ai_wildlife", true)) and ThemeTown.runs("yard_animals"),
		"ai_bark_labels": bool(session_config.get("ai_bark_labels", true)),
		"bandits_cleared": bool(st.get("bandits_cleared", false)),
	})
	# Cloud P: the residents' barks name the town's troubles (ValleyDeeds.town_bark through TownTalk).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_ai_stack:4279")
	if ai_director.residents != null and session != null and session.deeds != null:
		ai_director.residents.town_line_fn = _town_line
		ai_director.residents.town_said_fn = _town_said
	# Cloud X voice: the residents and road people speak through the session's LineMemory (no line twice in a day),
	# by the weather.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_ai_stack:4284")
	if ai_director.gate != null and session != null:
		ai_director.gate.memory = LineMemory.of(session)
		ai_director.gate.memory_slot = local_slot
		var ss: ValleySession = session
		ai_director.gate.weather_fn = func() -> String: return WeatherActs.state(ss)
		# Cloud X rank: whom they greet (ValleyRegard): by his rank and standing, and by what they think of him themselves.
		var rl := local_slot
		ai_director.gate.regard_line_fn = func(key: String, who: int, role: String, age: String, max_chars: int, tags: Array, to: String) -> String:
			var dd: ValleyDeeds = ss.deeds
			var me := dd.person_of(rl) if dd != null else 0
			var npc := dd.person_by_key(key) if me != 0 and key != "" else 0
			var op := int(dd.store.opinion(npc, me)) / 10 if npc != 0 else 0
			return ValleyRegard.street_line(ss, rl, who, ValleyRegard.kind_of(role, age), op, max_chars, tags, key == "", to)


## WS5: the valley's deeds and notice board for this slot, built on first use (a child: it goes with the scene).
func _deeds_presenter() -> ValleyDeedsPresenter:
	var zzt := Time.get_ticks_usec()
	if deeds_presenter == null or not is_instance_valid(deeds_presenter):
		deeds_presenter = ValleyDeedsPresenter.new()
		deeds_presenter.name = "ValleyDeeds"
		add_child(deeds_presenter)
		deeds_presenter.bind(self, local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _deeds_presenter:4306")
	return deeds_presenter


func _unmount_ai_stack() -> void:
	var zzt := Time.get_ticks_usec()
	if ai_director != null and is_instance_valid(ai_director):
		ai_director.teardown()
		if ai_director.get_parent() != null:
			ai_director.get_parent().remove_child(ai_director)
		ai_director.free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _unmount_ai_stack:4315")
	ai_director = null


func rebuild_combat_encounters(build_visuals: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if combat_encounters == null or not is_instance_valid(combat_encounters):
		_mount_combat_stack()
	zzt = LoadTrace.zz(zzt, "living_valley.gd rebuild_combat_encounters:4321")
	var res := combat_encounters.build_encounters(world, valley_seed + _hamlet_idx * 97, build_visuals)
	zzt = LoadTrace.zz(zzt, "living_valley.gd rebuild_combat_encounters:4322")
	_GraphicsQuality.optimize_lights(self, 24.0, 12.0, 2)
	zzt = LoadTrace.zz(zzt, "living_valley.gd rebuild_combat_encounters:4323")
	return res


func _apply_initial_graphics_quality() -> void:
	var zzt := Time.get_ticks_usec()
	var target_preset := _GraphicsQuality.current_preset
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_initial_graphics_quality:4328")
	if prefs_store != null and prefs_store.has_pref("display.render_distance"):
		var rd := int(prefs_store.get_pref(local_slot, "display.render_distance"))
		if rd <= 140:
			target_preset = _GraphicsQuality.LOW
		elif rd <= 200:
			target_preset = _GraphicsQuality.MEDIUM
		elif rd >= 340:
			target_preset = _GraphicsQuality.ULTRA
		else:
			target_preset = _GraphicsQuality.HIGH
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_initial_graphics_quality:4338")
	graphics_quality_summary = _GraphicsQuality.apply_to_scene(self, target_preset, get_viewport())


## The hero's own noises the HUD answers: `winded` (an action refused for stamina) flashes the stamina groove.
func _on_player_actor_noise(kind: StringName, _at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	if kind == &"winded" and hud != null:
		hud.refuse_stamina()
	elif kind == &"disarm" and valley_gear != null:
		valley_gear.disarmed.call_deferred()


func _on_player_actor_executed(cmd: GameCommand) -> void:
	var zzt := Time.get_ticks_usec()
	if cmd == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_player_actor_executed:4352")
	if cmd.op == &"equip" and cmd.args.has("item_id"):
		# The inventory page put a thing on or took it off: the ledger has it, and the hands show the ledger, whatever the
		# body made of the command's family.
		if valley_gear != null and is_instance_valid(valley_gear):
			valley_gear.show_again()
	elif cmd.op == &"equip":
		if Engine.get_physics_frames() - _slot_swap_frame > 1:
			action_cycle_weapon_slot(1)
		elif player_actor != null and player_actor.weapon != _equipped_world_weapon:
			_apply_active_weapon_loadout_to_player(false)


func ensure_viewmodel_attached() -> ViewModel:
	var zzt := Time.get_ticks_usec()
	if player_ctrl == null or player_actor == null or player_actor.rig == null:
		return null
	zzt = LoadTrace.zz(zzt, "living_valley.gd ensure_viewmodel_attached:4367")
	if player_ctrl.vm == null:
		player_ctrl.vm = ViewModel.new(player_actor, player_actor.rig.desc, player_actor._mat, player_actor._glow)
		player_ctrl.add_child(player_ctrl.vm)
	zzt = LoadTrace.zz(zzt, "living_valley.gd ensure_viewmodel_attached:4370")
	_apply_active_weapon_loadout_to_player(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd ensure_viewmodel_attached:4371")
	return player_ctrl.vm


func action_select_weapon_slot(slot_num: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_gear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_select_weapon_slot:4376")
	_slot_swap_frame = Engine.get_physics_frames()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_select_weapon_slot:4377")
	var v := valley_gear.gear.quick_verb(slot_num)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_select_weapon_slot:4378")
	if String(v["do"]) in ["hold", "wear"]:
		valley_gear.press(slot_num)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_select_weapon_slot:4380")
	return weapon_loadout.get_active_loadout()


## Items lane: a quick key (1 to 7), whatever the player put there: a weapon to hold or put away, a shield, bread, a spell.
func action_press_quick(cell: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_gear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_press_quick:4386")
	_slot_swap_frame = Engine.get_physics_frames()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_press_quick:4387")
	return valley_gear.press(cell)


func _ensure_gear() -> void:
	var zzt := Time.get_ticks_usec()
	if weapon_loadout == null:
		weapon_loadout = WeaponLoadoutController.new(local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ensure_gear:4393")
	if valley_gear == null or not is_instance_valid(valley_gear):
		valley_gear = ValleyGear.new()
		add_child(valley_gear)
		valley_gear.bind(self, local_slot)
		if hud_orchestrator != null and is_instance_valid(hud_orchestrator) and hud_orchestrator.screens_host != null:      # made after the hub was bound
			var host_gear := valley_gear
			hud_orchestrator.screens_host.with_screen(&"inventory", func(s: Control) -> void: (s as InventoryScreen).gear_host = host_gear, "gear_host")


func action_cycle_weapon_slot(delta: int = 1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_gear()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cycle_weapon_slot:4404")
	_slot_swap_frame = Engine.get_physics_frames()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cycle_weapon_slot:4405")
	if valley_gear.gear.cycle(delta) != 0:
		valley_gear.sync(true, true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cycle_weapon_slot:4407")
	return weapon_loadout.get_active_loadout()


## Tests, films and tools: makes a weapon (and shield) real in the ledger and puts it on quick cell `slot_num`, replacing
## what an earlier call put there. Play gives things through StartGear, ItemTrade and LootBody.
func action_equip_weapon_in_slot(
	slot_num: int,
	archetype_or_id: String,
	material_tier: String = "steel",
	shield_kind: String = ""
) -> Dictionary:
	_ensure_gear()
	var g := valley_gear.gear
	var wid := String(WeaponLoadoutController.ARCHETYPE_DEFAULT_WEAPON_ID.get(archetype_or_id, archetype_or_id))
	var ctx := GearMaker.context(session, int(g.ledger.slot_state(local_slot).get("person_id", 0)), "middling", g.ledger.revision)
	var it := GearMaker.make(g.ledger.data, wid, ctx, {"tier": material_tier, "focus": archetype_or_id == "spell_staff"})
	if it == null:
		return {}
	it.craft_spec["given"] = true
	var cell := clampi(slot_num, 1, WeaponLoadoutController.SLOT_COUNT)
	var held := g.in_hand() == null or g.quick_cell_of(g.in_hand().item_id) == cell
	for old: ItemModel in [g.item(int(g.quick(cell).get("item_id", 0))), g.worn("off_hand")]:
		if old != null and bool(old.craft_spec.get("given", false)) and (old != g.worn("off_hand") or GearCatalog.hands_of(it) == 1):
			g.ledger.remove_item(local_slot, old.item_id)
	var iid := int(g.ledger.add_item(local_slot, it).get("item_id", 0))
	g.set_quick(cell, {"kind": "item", "item_id": iid})
	if shield_kind != "":
		var sh := GearMaker.make(g.ledger.data, String(WeaponLoadoutController.SHIELD_KIND_DEFAULT_ID.get(shield_kind, shield_kind)), ctx, {"tier": material_tier})
		if sh != null:
			sh.craft_spec["given"] = true
			g.ledger.add_item(local_slot, sh, "off_hand")
	if held:
		g.equip(iid, "main_hand")
	valley_gear.sync(true, true)
	return weapon_loadout.get_slot(cell)


func _apply_active_weapon_loadout_to_player(play_sfx: bool = false) -> void:
	var zzt := Time.get_ticks_usec()
	if weapon_loadout == null or player_actor == null or not is_instance_valid(player_actor):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4447")
	var digger := ValleyEarth.of(self).hand(local_slot)      # lane DG: a spade or a pick in hand
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4448")
	var tool_load := digger.loadout() if digger != null else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4449")
	var st := weapon_loadout.get_active_loadout() if tool_load == null else tool_load.get_active_loadout()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4450")
	var mv := weapon_loadout.get_active_moveset() if tool_load == null else tool_load.get_active_moveset()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4451")
	var hands := int(mv.get("hands", 1))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4452")
	var stowed := not hands_stowed_by.is_empty()   # lane N cards (review item 29): aboard a boat, in the lock-up
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4453")
	var rig_fam: StringName = &"" if stowed else (&"heavy" if hands >= 2 else (&"blade" if weapon_loadout.is_armed() else &""))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4454")
	if tool_load != null and not stowed:
		rig_fam = &"heavy"

	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4457")
	player_actor.family = rig_fam
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4458")
	if player_actor.fsm != null:
		player_actor.fsm.family = rig_fam if rig_fam != &"" else &"blade"     # (as RigActor.set_family)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4460")
	if player_actor.anim != null:
		player_actor.anim.family = rig_fam
		player_actor.anim.shield_raised = false
		player_actor.anim.bow_draw_weight = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4464")
	player_actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))

	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4466")
	var world_wpn := (digger.tool_node() if tool_load != null else weapon_loadout.build_active_weapon_node()) if not stowed else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4467")
	var world_sh := weapon_loadout.build_active_shield_node() if not stowed and tool_load == null else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4468")
	if player_actor.rig != null:
		player_actor.rig.hold(&"weapon_r", world_wpn)
		player_actor.rig.hold(&"weapon_l", world_sh)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4471")
	player_actor.weapon = world_wpn
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4472")
	_equipped_world_weapon = world_wpn
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4473")
	_equipped_world_shield = world_sh
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4474")
	_bow_draw_t = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4475")
	_staff_charge_t = 0.0

	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4477")
	var vm_wpn: Node3D = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4478")
	if player_ctrl != null and is_instance_valid(player_ctrl):
		if player_ctrl.cameras and world_wpn != null:
			PlayerController._layer_all(world_wpn, PlayerController.FP_HIDE_LAYER)
		if player_ctrl.cameras and world_sh != null:
			PlayerController._layer_all(world_sh, PlayerController.FP_HIDE_LAYER)
		player_ctrl._weapon_seen = world_wpn
		if player_ctrl.vm != null and is_instance_valid(player_ctrl.vm):
			vm_wpn = (digger.tool_node() if tool_load != null else weapon_loadout.build_active_weapon_node()) if not stowed else null
			player_ctrl.vm.set_weapon(vm_wpn, rig_fam)
			# First person carries what the body carries: the shield rides the view model's left forearm.
			player_ctrl.vm.set_shield(weapon_loadout.build_active_shield_node() if not stowed and tool_load == null else null)
			_equipped_vm_weapon = vm_wpn
		else:
			_equipped_vm_weapon = null

	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4493")
	if weapon_trail_vfx != null and is_instance_valid(weapon_trail_vfx):
		var trail_target := vm_wpn if (vm_wpn != null and player_ctrl != null and player_ctrl.view == &"fp") else world_wpn
		weapon_trail_vfx.end_swing()
		if trail_target != null:
			weapon_trail_vfx.attach_to_weapon(trail_target)
		weapon_trail_vfx.set_trail_color(mv.get("trail_color", WeaponTrailVfx.TRAIL_PRESETS["steel"]) as Color)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4500")
	if play_sfx and hud_orchestrator != null:
		hud_orchestrator.play_ui_foley(&"button_click")

	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4503")
	_sync_hud_weapon_bar()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4504")
	_hud_last_sig = ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _apply_active_weapon_loadout_to_player:4505")
	_refresh_hud_if_dirty()


## Lane N cards (play review item 29): the hero's weapon and shield put away while `asker` wants his hands free (the
## rower at his oars: ValleyWater; the prisoner in the lock-up: ValleyLawLife), and taken up again when no one asks.
## The rig's hand sockets hold nothing while stowed (rig.held(&"weapon_r") == null); the loadout itself is untouched.
func set_hands_stowed(asker: StringName, on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if on == hands_stowed_by.has(asker):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_hands_stowed:4514")
	if on:
		hands_stowed_by[asker] = true
	else:
		hands_stowed_by.erase(asker)
	zzt = LoadTrace.zz(zzt, "living_valley.gd set_hands_stowed:4518")
	_apply_active_weapon_loadout_to_player(false)


func _sync_hud_weapon_bar() -> void:
	var zzt := Time.get_ticks_usec()
	if hud == null or weapon_loadout == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_hud_weapon_bar:4524")
	hud.set_quick_bar(QuickBar.cells(valley_gear.gear if valley_gear != null else null), HeroPlates.title_of(weapon_loadout.get_active_loadout()))


## The ray under the crosshair (the lens through the screen centre, either view). With no camera (headless
## input-only runs) it falls back to the hero's facing.
func _player_aim_ray() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_ctrl != null and is_instance_valid(player_ctrl) and player_ctrl.actor != null:
		return player_ctrl.aim_ray()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _player_aim_ray:4532")
	if player_actor != null and is_instance_valid(player_actor):
		var fy := player_actor.face_yaw
		var pitch := player_actor.aim_pitch
		var fwd := Vector3(sin(fy) * cos(pitch), sin(pitch), cos(fy) * cos(pitch)).normalized()
		return {
			"origin": player_actor.global_position + Vector3(0.0, 1.34, 0.0),
			"forward": fwd,
		}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _player_aim_ray:4540")
	return {"origin": Vector3(0.0, 1.4, 0.0), "forward": Vector3(0.0, 0.0, -1.0)}


func _active_combat_profile() -> String:
	var zzt := Time.get_ticks_usec()
	return CombatProfiles.view_profile(player_ctrl.view if (player_ctrl != null and is_instance_valid(player_ctrl)) else &"tp")


var _reload_s := 0.0             # ... and how long winding it takes
var _reload_t := 0.0             # s until the crossbow in hand is wound again


func _active_archetype() -> String:
	var zzt := Time.get_ticks_usec()
	if weapon_loadout == null:
		return WeaponLoadoutController.UNARMED
	zzt = LoadTrace.zz(zzt, "living_valley.gd _active_archetype:4554")
	return String(weapon_loadout.get_active_loadout().get("archetype", WeaponLoadoutController.UNARMED))


## The staff is also a stick (combat-feel round seven). Its attack is a blow, not a cast, when the Will is too short for
## the readied spell, or when the attack is a light one and a foe stands inside the staff's own thrust (a spell is
## readied by holding the attack, or by having the room to loose it). The spell HUD's word says which it will be.
var _staff_blow_id := -1
var _staff_blow := false
const STAFF_BLOW_HALF_ARC_COS := 0.7071


func staff_blow_wanted(heavy: bool) -> bool:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or _active_archetype() != "spell_staff":
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd staff_blow_wanted:4568")
	if _valley_spells().will_short(local_slot):
		return true
	zzt = LoadTrace.zz(zzt, "living_valley.gd staff_blow_wanted:4570")
	if heavy:
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd staff_blow_wanted:4572")
	var tuned := CombatProfiles.resolve("spell_staff", _active_combat_profile())
	zzt = LoadTrace.zz(zzt, "living_valley.gd staff_blow_wanted:4573")
	var reach := float(tuned.get("thrust_reach_m", tuned.get("reach_m", 1.3)))
	zzt = LoadTrace.zz(zzt, "living_valley.gd staff_blow_wanted:4574")
	return not _pick_melee_target(reach, STAFF_BLOW_HALF_ARC_COS).is_empty()


## Decided once a swing, when it comes to its strike (a tap may have become a hold by then).
func _staff_strikes(fsm: ActionFSM) -> bool:
	var zzt := Time.get_ticks_usec()
	if fsm == null or _active_archetype() != "spell_staff":
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _staff_strikes:4581")
	if fsm.swing_id != _staff_blow_id:
		_staff_blow_id = fsm.swing_id
		_staff_blow = staff_blow_wanted(fsm.heavy) and fsm.swing_id != _cast_press_id
	zzt = LoadTrace.zz(zzt, "living_valley.gd _staff_strikes:4584")
	return _staff_blow


## Everything a shot from the player must pass through: his body and his own hurtboxes.
func _player_shot_exclude() -> Array[RID]:
	var zzt := Time.get_ticks_usec()
	var out: Array[RID] = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _player_shot_exclude:4590")
	if player_actor == null or not is_instance_valid(player_actor):
		return out
	zzt = LoadTrace.zz(zzt, "living_valley.gd _player_shot_exclude:4592")
	out.append(player_actor.get_rid())
	zzt = LoadTrace.zz(zzt, "living_valley.gd _player_shot_exclude:4593")
	for hb_v: Variant in player_actor._hurt_areas():
		if hb_v is CollisionObject3D:
			out.append((hb_v as CollisionObject3D).get_rid())
	zzt = LoadTrace.zz(zzt, "living_valley.gd _player_shot_exclude:4596")
	return out


func _toward_camera(from: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if player_ctrl != null and player_ctrl.cam != null and is_instance_valid(player_ctrl.cam) and player_ctrl.cam.is_inside_tree():
		var d := player_ctrl.cam.global_position - from
		if d.length_squared() > 0.0001:
			return d.normalized()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _toward_camera:4604")
	return Vector3.UP


## In third person the lens slides out over his shoulder as he draws or casts. A shot that is let go at once leaves before
## the player can lay the crosshair on again, and went 0.8 m past what he had it on. When the crosshair rests on nobody
## at the release and he has not turned, such a shot goes from where the lens stood at the press. Every other shot (held,
## turned, or on somebody as it leaves) goes where the crosshair is.
const QUICK_SHOT_S := 0.5
const QUICK_SHOT_TURN_DEG := 3.0
var _press_id := -1
var _press_t := 0.0
var _press_lens := Vector3.ZERO     # the lens from his feet
var _press_fwd := Vector3.FORWARD
var _press_hand := Vector2.ZERO     # where his hand had turned the lens (yaw, pitch); the lens also sways by itself


func _note_press(fsm: ActionFSM, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if fsm.state != ActionFSM.State.WINDUP:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _note_press:4623")
	if fsm.swing_id != _press_id:
		_press_id = fsm.swing_id
		_press_t = 0.0
		var ray := _player_aim_ray()
		_press_lens = (ray["origin"] as Vector3) - player_actor.global_position
		_press_fwd = (ray["forward"] as Vector3).normalized()
		_press_hand = _hand_turn()
	elif fsm.charging and _throwing_now() and (_press_t >= QUICK_SHOT_S or player_ctrl == null or player_ctrl.view == &"fp"):
		var now := _player_aim_ray()
		_press_lens = (now["origin"] as Vector3) - player_actor.global_position
		_press_fwd = (now["forward"] as Vector3).normalized()
		_press_hand = _hand_turn()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _note_press:4635")
	_press_t += dt


func _throwing_now() -> bool:
	var zzt := Time.get_ticks_usec()
	return player_actor.throwing == player_actor.fsm.swing_id and player_actor.fsm.is_attack()


## A throw leaves a good while after the button: the arm has to come round, the lens over his shoulder goes home meanwhile and
## his own eyes nod with the blow, and it went up to 4 degrees beside what he had let go at. It goes by his look as he let go
## (_note_press keeps it while he holds back), and by what his hand turns after that.
static var throws_by_last_look := true      # (off = a planted fault: test_throwing FAR)


func _held_throw() -> bool:
	var zzt := Time.get_ticks_usec()
	return throws_by_last_look and _throwing_now() and not player_actor.fsm.charging and player_actor.fsm.swing_id == _press_id \
		and (_press_t >= QUICK_SHOT_S or player_ctrl == null or player_ctrl.view == &"fp")


func _quick_shot() -> bool:
	var zzt := Time.get_ticks_usec()
	var fsm := player_actor.fsm
	zzt = LoadTrace.zz(zzt, "living_valley.gd _quick_shot:4655")
	return fsm != null and fsm.swing_id == _press_id and _press_t < QUICK_SHOT_S \
		and fsm.state in [ActionFSM.State.WINDUP, ActionFSM.State.ACTIVE] and player_ctrl != null and player_ctrl.view == &"tp" \
		and rad_to_deg((_hand_turn() - _press_hand).length()) < QUICK_SHOT_TURN_DEG


func _hand_turn() -> Vector2:
	var zzt := Time.get_ticks_usec()
	return Vector2(player_ctrl.cam_yaw, player_ctrl.cam_pitch) if player_ctrl != null else Vector2.ZERO


## Where a shot should leave from and how fast, so that it lands under the crosshair (AimSolver, spec 5.2):
## {muzzle, velocity, aim_point, aim_hit, soft_locked, on_body}.
func _solve_shot(speed: float, gravity: float, muzzle_forward := 0.55, hasty := true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var aim := _player_aim_ray()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot:4668")
	var shot := _solve_shot_from(aim, speed, gravity, muzzle_forward)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot:4669")
	if hasty and (_held_throw() or (not bool(shot["on_body"]) and _quick_shot())):
		var turn := _hand_turn() - _press_hand           # (the little he did turn counts)
		var fwd := _press_fwd.rotated(Vector3.UP, turn.x)
		aim["origin"] = player_actor.global_position + _press_lens
		aim["forward"] = fwd.rotated(fwd.cross(Vector3.UP).normalized(), turn.y)
		return _solve_shot_from(aim, speed, gravity, muzzle_forward)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot:4675")
	return shot


func _solve_shot_from(aim: Dictionary, speed: float, gravity: float, muzzle_forward: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var origin: Vector3 = aim["origin"]
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4680")
	var fwd: Vector3 = (aim["forward"] as Vector3).normalized()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4681")
	var space: PhysicsDirectSpaceState3D = player_actor.get_world_3d().direct_space_state if player_actor.is_inside_tree() else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4682")
	var exclude := _player_shot_exclude()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4683")
	var chest := player_actor.global_position + Vector3(0.0, 1.20, 0.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4684")
	var ap := AimSolver.aim_point(space, origin, fwd, exclude, chest)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4685")
	var aim_pt: Vector3 = ap["point"]
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4686")
	var bare := _bare_body_on(origin + fwd * maxf(0.0, (chest - origin).dot(fwd)), aim_pt)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4687")
	if not bare.is_empty():
		aim_pt = bare["position"]
		if (aim_pt - chest).dot(fwd) < BARE_NEAR_M:      # his skin may lie abreast of the hand: the shot would leave sideways
			aim_pt -= (bare["normal"] as Vector3) * BARE_IN_M
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4691")
	var soft := false
	# Soft-lock (spec 5.3): locked in third person the shot goes to the lock point; otherwise a target within
	# 2.5 degrees of the crosshair pulls the aim point onto itself. The camera never turns.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4694")
	if player_ctrl != null and player_ctrl.lock != null and player_ctrl.aim_assist > 0.0:
		if player_ctrl.is_locked() and player_ctrl.view == &"tp":
			aim_pt = player_ctrl.lock.target_point()
			soft = true
		else:
			var soft_excl := exclude.duplicate()
			soft_excl.append_array(player_ctrl.probe_exclude)
			var row := player_ctrl.lock.soft_lock(get_tree(), origin, fwd, space, soft_excl, LockOnTargeter.SOFT_LOCK_DEG * player_ctrl.aim_assist)
			if not row.is_empty():
				aim_pt = row["point"]
				soft = true
	# With nobody under it, a beast or foe near the crosshair says how far the shot is meant (ShotDepth). The land, the sky and the
	# trees behind it do not: a trunk 100 m off beside a deer sent the arrow metres over its back as the sky did.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4707")
	if gravity > 0.0 and not soft and bare.is_empty() and not _is_body(ap["collider"]):
		var far := (aim_pt - origin).dot(fwd)
		var meant := shot_depth.along(origin, fwd, chest, speed, far, _shot_marks(), func(mid: Vector3) -> bool: return LockOnTargeter._shot_reaches(space, origin, mid, exclude))
		if meant < far:
			aim_pt = origin + fwd * meant
	# Muzzle: the weapon hand, a little forward of the chest along the hero's facing; the chest itself if a
	# wall stands between.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4714")
	var faces := player_actor.face_yaw if player_actor.saddle == null else player_actor.saddle.look_yaw      # (a rider looks one way and is carried another)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4715")
	var face := Vector3(sin(faces), 0.0, cos(faces))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4716")
	var on_body := soft or not bare.is_empty() or _is_body(ap["collider"])
	# Something at his very breast: the lens over his shoulder looks across him there (54 degrees at 0.8 m), and a hand held out
	# that way stood beside the foe and shot past him. It goes straight at him, from as far out as there is room.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4719")
	var there := Vector3(aim_pt.x - chest.x, 0.0, aim_pt.z - chest.z)
	# (his post or his shield may be what the crosshair is on: the same, but a corner abreast of him is looked round)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4721")
	var before := there.normalized().dot(Vector3(fwd.x, 0.0, fwd.z).normalized())
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4722")
	var close := there.length() < BODY_CLOSE_M and there.length() > 0.05 and before > (0.0 if on_body else 0.25)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4723")
	if close:
		face = there.normalized()
		muzzle_forward = clampf(there.length() - 0.3, 0.0, muzzle_forward)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4726")
	var wanted := chest + face * muzzle_forward + Vector3(0.0, 0.12, 0.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4727")
	var muzzle := AimSolver.clear_muzzle(space, chest, wanted, exclude)
	# What lies under the crosshair may stand abreast of his hand or behind it (the corner he looks round): the shot goes out
	# before him through the crosshair's line, never sideways or back.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4730")
	var ahead := (aim_pt - muzzle).dot(fwd) if not close else INF
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4731")
	var vel := AimSolver.launch_velocity(muzzle, aim_pt + fwd * maxf(0.0, (BODY_AHEAD_M if on_body else WALL_AHEAD_M) - ahead), speed, gravity)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _solve_shot_from:4732")
	return {"muzzle": muzzle, "velocity": vel, "look": fwd, "aim_point": aim_pt, "aim_hit": bool(ap["hit"]), "soft_locked": soft,
		"on_body": on_body, "on_ground": not soft and bare.is_empty() and not _is_body(ap["collider"]) and (ap.get("normal", Vector3.ZERO) as Vector3).y >= 0.7}


var shot_depth := ShotDepth.new()


## The beasts and foes by which a shot's distance is reckoned: [{id, mid, half}].
func _shot_marks() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _shot_marks:4742")
	if not is_inside_tree():
		return out
	zzt = LoadTrace.zz(zzt, "living_valley.gd _shot_marks:4744")
	for n: Node in get_tree().get_nodes_in_group(DungeonBestiary.PROJECTILE_GROUP):
		if n.has_method(&"shot_marks"):                  # signal_fit: ok the hunt's beasts answer here as they do projectile_sweep
			out.append_array(n.call(&"shot_marks", player_actor.global_position, ShotDepth.REACH_M) as Array)      # signal_fit: ok as above
	zzt = LoadTrace.zz(zzt, "living_valley.gd _shot_marks:4747")
	var foes: Array = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _shot_marks:4748")
	if _in_dungeon:
		var df := _dungeon_foes()
		foes = df.get_lock_on_candidates(local_slot) if df != null else []
	else:
		if combat_encounters != null and is_instance_valid(combat_encounters):
			foes = combat_encounters.get_lock_on_candidates(local_slot, false)
		var wf := _wild_foes()
		if wf != null:
			foes = foes + wf.get_lock_on_candidates(local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _shot_marks:4757")
	for r: Dictionary in foes:
		if _is_shot_mark(r):
			var high := float(r.get("height", 1.6))
			out.append({"id": r["id"], "mid": (r["feet"] as Vector3) + Vector3(0.0, high * 0.5, 0.0), "half": high * 0.5})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _shot_marks:4761")
	return out


static func _is_shot_mark(row: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if not bool(row.get("valid", false)) or bool(row.get("friendly", false)):
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _is_shot_mark:4767")
	var kind := String(row.get("kind", ""))
	# (a bestiary's rows say nothing of friends: whoever is in one is a foe)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _is_shot_mark:4769")
	return not row.has("friendly") or kind in ["wolf", "stag", "bandit"] or bool(row.get("hostile", false))


## The barrow's and the wild's foes have no collider (a missile is told of them by projectile_sweep, WS8b), so the
## crosshair passed through them onto the wall behind: a cast at one before a wall was the harmless touch, and in third
## person a shot at one near by went past him. The first of them on the crosshair's way, or {}. One whose body the way
## begins in counts when he is before the hero, not when he is at his back.
const WALL_AHEAD_M := 1.2
const BODY_AHEAD_M := 0.5
const BODY_CLOSE_M := 0.85
const BARE_NEAR_M := 1.2
const BARE_IN_M := 0.4
func _bare_body_on(from: Vector3, to: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best := {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bare_body_on:4783")
	if not is_inside_tree():
		return best
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bare_body_on:4785")
	for n: Node in get_tree().get_nodes_in_group(DungeonBestiary.PROJECTILE_GROUP):
		if n.has_method(&"projectile_sweep"):
			var sw: Dictionary = n.call(&"projectile_sweep", from, to, null)
			if not sw.is_empty() and (float(sw["t"]) > 0.0 or (sw["normal"] as Vector3).dot(to - from) < 0.0) and (best.is_empty() or float(sw["t"]) < float(best["t"])):
				best = sw
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bare_body_on:4790")
	return best


## Where the staff's head is seen, for what is drawn of a cast; the shot itself leaves from _solve_shot's muzzle.
## In first person it lies on the eye's line through the head he sees, SEEN_HEAD_M off: at the head's own place, a hand
## before the lens, a stroke filled the picture.
const SEEN_HEAD_M := 1.4
func _staff_head(else_at: Vector3, aim_at: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var in_view := player_ctrl != null and is_instance_valid(player_ctrl) and player_ctrl.view == &"fp" and is_instance_valid(_equipped_vm_weapon)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _staff_head:4799")
	var staff := _equipped_vm_weapon if in_view else _equipped_world_weapon
	zzt = LoadTrace.zz(zzt, "living_valley.gd _staff_head:4800")
	var tip := staff.get_node_or_null(^"Tip") as Node3D if is_instance_valid(staff) and staff.is_inside_tree() else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _staff_head:4801")
	if tip == null:
		return else_at
	zzt = LoadTrace.zz(zzt, "living_valley.gd _staff_head:4803")
	if not in_view:
		return tip.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd _staff_head:4805")
	var eye := player_ctrl.cam.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd _staff_head:4806")
	return eye + (ViewModel.seen_at(player_ctrl.cam, tip.global_position) - eye).normalized() * minf(SEEN_HEAD_M, eye.distance_to(aim_at) * 0.6)


## Something a missile wounds: a combat target's hit body (a straw man too) or somebody's own.
static func _is_body(collider: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	return is_instance_valid(collider) and (collider is Hurtbox or collider is RigActor or (collider is Node and (collider as Node).has_meta(&"combat_target_id")))


## The hero's melee swing (DungeonFight, lane scenes round seven: one component for the valley, its barrow and the
## Sunken Vault). This scene is its host: the fight_* calls below answer for the local slot.
func dungeon_fight() -> DungeonFight:
	var zzt := Time.get_ticks_usec()
	if _dungeon_fight == null:
		_dungeon_fight = DungeonFight.new(self)
	zzt = LoadTrace.zz(zzt, "living_valley.gd dungeon_fight:4819")
	return _dungeon_fight


func fight_actor(_slot: int) -> RigActor:
	var zzt := Time.get_ticks_usec()
	return player_actor


func fight_ctrl(_slot: int) -> PlayerController:
	var zzt := Time.get_ticks_usec()
	return player_ctrl


func fight_loadout(_slot: int) -> WeaponLoadoutController:
	var zzt := Time.get_ticks_usec()
	return weapon_loadout


func fight_foes(_slot: int) -> Variant:
	var zzt := Time.get_ticks_usec()
	return _melee_foes()


func fight_profile(_slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return _active_combat_profile()


## The weapon in hand as CombatProfiles knows it: its archetype, and which weapon of that kind (held_key).
func fight_weapon_key(_slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return CombatProfiles.held_key(_active_archetype(), String(weapon_loadout.get_active_moveset().get("weapon_id", "")) if weapon_loadout != null else "")


func fight_archetype(_slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return _active_archetype()


func fight_aim_ray(_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _player_aim_ray()


func fight_shot_exclude(_slot: int) -> Array[RID]:
	var zzt := Time.get_ticks_usec()
	return _player_shot_exclude()


func fight_feel(slot: int) -> CombatFeelHooks:
	var zzt := Time.get_ticks_usec()
	return combat_feel if slot == local_slot else null    # one per scene: the owning slot's


func fight_trail(_slot: int) -> WeaponTrailVfx:
	var zzt := Time.get_ticks_usec()
	return weapon_trail_vfx


func fight_weapons(_slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return [_equipped_vm_weapon, _equipped_world_weapon]


func fight_combat_sys() -> CombatSys:
	var zzt := Time.get_ticks_usec()
	return combat_sys


func fight_audio(_slot: int) -> WorldAudioBridge:
	var zzt := Time.get_ticks_usec()
	return audio_bridge


func fight_hitstop(_slot: int, seconds: float) -> void:
	var zzt := Time.get_ticks_usec()
	_hitstop_t = seconds


## Which encounter target a swing reaches (DungeonFight.pick_target). {} = the swing hits air.
func _pick_melee_target(reach: float, arc_cos: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return dungeon_fight().pick_target(local_slot, reach, arc_cos)


## One melee swing against the valley's encounter targets, begun and landed in one call (tools and tests that have no
## swing playing). In play the two halves are apart (DungeonFight.on_strike).
func action_perform_melee_swing(heavy: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return dungeon_fight().perform_swing(local_slot, heavy)


## RigActor.strike_host: one physics tick of the hero's strike, to DungeonFight (bows and staves do not strike).
func _on_hero_strike(actor: RigActor, t0: float, t1: float, a1: float) -> void:
	var zzt := Time.get_ticks_usec()
	if actor != player_actor or weapon_loadout == null or _active_archetype() == "recurve_bow":
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_hero_strike:4898")
	if actor.throwing == actor.fsm.swing_id:
		return                          # it leaves his hand (_tick_live_combat): nothing is struck with it
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_hero_strike:4900")
	if _active_archetype() == "spell_staff" and not _staff_strikes(actor.fsm):
		return                          # the staff casts; it strikes only at arm's length or with the Will gone
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_hero_strike:4902")
	dungeon_fight().on_strike(local_slot, actor, t0, t1, a1)


func _begin_melee_swing(heavy: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return dungeon_fight().begin_swing(local_slot, heavy)


func _land_melee_swing(sw: Dictionary, row: Dictionary, contact: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return dungeon_fight().land_swing(local_slot, sw, row, contact)


## What the bow (sling, crossbow) in his hand looses at `draw`: {speed (m/s), variant}. The shot and the feather that
## shows where the wind will put it (ValleyWindAim) both ask here.
func _bow_shot(draw: float, arrow_variant := "arrow") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var from_hand := GearHolds.model(_equipped_world_weapon)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bow_shot:4917")
	if from_hand == "sling":
		return {"speed": lerpf(16.0, 35.0, draw), "variant": "sling_stone"}      # (it loosed an arrow)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bow_shot:4919")
	var top := maxf(46.0, float(weapon_loadout.get_active_moveset().get("projectile_speed_mps", 58.0)))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bow_shot:4920")
	var bk := SkillBook.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bow_shot:4921")
	return {"speed": lerpf(28.0, top, draw) * (bk.fx(local_slot, "ranged.arrow_speed_mult") if bk != null else 1.0),
		"variant": "bolt" if from_hand == "crossbow" else arrow_variant}


## The wind's mark at the crosshair while a shot is drawn or a throw held back (cloud WE).
var wind_aim := ValleyWindAim.new()
func _shot_in_hand(drawing: bool, arch: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not drawing or _in_dungeon:
		return {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _shot_in_hand:4930")
	if arch == "recurve_bow":
		return _bow_shot(clampf(maxf(0.45, _bow_draw_t), 0.25, 1.0))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _shot_in_hand:4932")
	if player_actor.fsm != null and player_actor.throwing == player_actor.fsm.swing_id:
		return {"speed": float(Throwing.force(_throws_hard()).get("speed_mps", 20.0)), "variant": Throwing.model(_equipped_world_weapon), "thrown": true}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _shot_in_hand:4934")
	return {}


## How fast what he shoots with sends its shot at this draw (m/s).
func _bow_speed(draw: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float(_bow_shot(clampf(draw, 0.25, 1.0))["speed"])


const LET_DOWN := 4.0             # draws a second

## The way his shot, his cast or his throw would leave now: his body draws, casts and throws along it (RigActor.shot_way, RigAim).
func _hero_shot_way() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var speed := 34.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _hero_shot_way:4947")
	var grav := 1.2
	zzt = LoadTrace.zz(zzt, "living_valley.gd _hero_shot_way:4948")
	var throws := _throwing_now()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _hero_shot_way:4949")
	if throws:
		speed = float(Throwing.force(_throws_hard()).get("speed_mps", 20.0))
		grav = RangedArrowProjectile.GRAVITY
	elif _active_archetype() == "recurve_bow":
		speed = _bow_speed(maxf(0.45, _bow_draw_t))
		grav = RangedArrowProjectile.GRAVITY
	# (while the button is down he follows the lens; let go at once, the shot goes where he looked at the press)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _hero_shot_way:4956")
	var shot := _solve_shot(speed, grav, 0.55, not player_actor.fsm.charging)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _hero_shot_way:4957")
	return Throwing.lofted(shot["velocity"], shot["look"], Throwing.model(_equipped_world_weapon)) if throws else shot["velocity"]


## Looses an arrow that lands under the crosshair in still air (ballistic solve from the bow hand); the wind carries it
## from there.
func action_fire_recurve_bow(draw_amount: float = 1.0, arrow_variant: String = "arrow") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or weapon_loadout == null or player_projectiles_root == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4965")
	var clamped_draw := clampf(draw_amount, 0.25, 1.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4966")
	_set_bow_rig_draw(clamped_draw)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4967")
	var mv := weapon_loadout.get_active_moveset()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4968")
	var tier := String(weapon_loadout.get_active_loadout().get("material_tier", "steel"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4969")
	var loosed := _bow_shot(clamped_draw, arrow_variant)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4970")
	var speed := float(loosed["speed"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4971")
	arrow_variant = String(loosed["variant"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4972")
	var dmg := snappedf(float(mv.get("base_damage", 28.0)) * lerpf(0.65, 1.25, clamped_draw), 0.1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4973")
	var ap := 0.35 if arrow_variant == "bodkin" else float(mv.get("armor_pierce", 0.25))
	# cloud SK: the bow tree. A faster arrow, a short draw that still bites, a sharper head shot; and the felt armour
	# pierce of the bow in hand (RigActor.skill_mods, bounded by FELT_CAPS) is now carried by the arrow itself.
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4976")
	var bk := SkillBook.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4977")
	var sk_snap := bk.fx(local_slot, "ranged.snap_add") if bk != null else 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4978")
	var sk_head := bk.fx(local_slot, "ranged.headshot_mult") if bk != null else 1.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4979")
	if sk_snap > 0.0:
		dmg = snappedf(float(mv.get("base_damage", 28.0)) * lerpf(minf(1.25, 0.65 + sk_snap), 1.25, clamped_draw), 0.1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4981")
	if String(player_actor.skill_mods.get("family", "")) == "ranged":
		ap = clampf(ap + float(player_actor.skill_mods.get("pierce_add", 0.0)), 0.0, 0.9)

	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4984")
	if player_actor.saddle != null and not player_actor.saddle.bears():
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.you_cannot_bring_it_round_to"))
		_set_bow_rig_draw(0.0)
		_bow_draw_t = 0.0
		player_actor.anim.bow_draw_weight = 0.0
		return {"ok": false, "why": "side"}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4991")
	var shot := _solve_shot(speed, RangedArrowProjectile.GRAVITY)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:4992")
	var proj := RangedArrowProjectile.create_launched(
		shot["muzzle"] as Vector3,
		shot["velocity"] as Vector3,
		arrow_variant,
		tier,
		dmg,
		ap,
		player_actor.actor_id
	)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5001")
	proj.headshot_mult = 1.5 * sk_head
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5002")
	proj.wind = ValleyWindAim.push(self, arrow_variant)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5003")
	for rid: RID in _player_shot_exclude():
		proj.exclude_rids.append(rid)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5005")
	proj.impacted.connect(_on_player_projectile_impacted)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5006")
	var sk_pin := SkActs.of(self).nock_pin(proj, clamped_draw)      # cloud SK act: ranged.act_pin
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5007")
	player_projectiles_root.add_child(proj)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5008")
	_active_projectiles.append(proj)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5009")
	var shooter := valley_gear.gear.in_hand() if valley_gear != null and valley_gear.gear != null else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5010")
	_reload_t = float(WeaponLoadoutController.get_weapon_entry(shooter.base_id).get("reload", 0.0)) if shooter != null else 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5011")
	_reload_s = _reload_t
	# Drawn from the bow, not from the chest the shot is solved from: in first person from where the bow is seen, a
	# little way out along that sight line (the bow in the view is drawn small and near).
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5014")
	var fp_bow := player_ctrl != null and is_instance_valid(player_ctrl) and player_ctrl.view == &"fp" and is_instance_valid(_equipped_vm_weapon)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5015")
	if fp_bow:
		var eye: Vector3 = player_ctrl.cam.global_position
		proj.show_from(eye + (ViewModel.seen_at(player_ctrl.cam, _equipped_vm_weapon.global_position) - eye).normalized() * 1.1)
	elif is_instance_valid(_equipped_world_weapon):
		proj.show_from(_equipped_world_weapon.global_position)

	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5021")
	_set_bow_rig_draw(0.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5022")
	_bow_draw_t = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5023")
	if player_actor.anim != null:
		player_actor.anim.bow_draw_weight = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5025")
	if player_ctrl != null and player_ctrl.vm != null and is_instance_valid(player_ctrl.vm):
		player_ctrl.vm.trigger_swing_impulse(&"thrust", false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5027")
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.on_weapon_swing(&"ranged", player_actor.global_position, false, local_slot, player_actor.actor_id)

	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5030")
	last_projectile_fired = {
		"ok": true,
		"variant": arrow_variant,
		"speed_mps": speed,
		"velocity": shot["velocity"],
		"damage": dmg,
		"armor_pierce": ap,
		"draw": clamped_draw,
		"headshot_mult": proj.headshot_mult,
		"sk_pin": sk_pin,
		"projectile": proj,
		"aim_point": shot["aim_point"],
		"muzzle": shot["muzzle"],
	}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_fire_recurve_bow:5044")
	return last_projectile_fired


## The look of spells by form and school (magic/fx/spell_form_vfx.gd): the composed spells, the valley's three, traps.
var _form_vfx: SpellFormVfx = null
var _form_sync_t := 0.0


func spell_form_vfx() -> SpellFormVfx:
	var zzt := Time.get_ticks_usec()
	if _form_vfx == null or not is_instance_valid(_form_vfx):
		_form_vfx = SpellFormVfx.new()
		_form_vfx.name = "SpellFormVfx"
		add_child(_form_vfx)
		_form_vfx.staged.connect(_on_spell_staged)
	zzt = LoadTrace.zz(zzt, "living_valley.gd spell_form_vfx:5058")
	return _form_vfx


## Fire, smoke, steam and the spell cubes are drawn once, a pixel wide, while the loading cover is up: their pipelines
## are then built, and the first cast in anger does not stop the game for a second and a half (S10 measured 1.52 s).
func _warm_spell_looks() -> void:
	var zzt := Time.get_ticks_usec()
	if DisplayServer.get_name() == "headless" or player_ctrl == null or player_ctrl.cam == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5066")
	spell_form_vfx()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5067")
	var hold := Node3D.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5068")
	hold.name = "SpellWarm"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5069")
	player_ctrl.cam.add_child(hold)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5070")
	hold.position = Vector3(0.0, 0.0, -1.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5071")
	var arr := []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5072")
	arr.resize(Mesh.ARRAY_MAX)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5073")
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5074")
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5075")
	arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5076")
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5077")
	arr[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.002, 0.0), Vector2(0.002, 0.0), Vector2(0.002, 0.0)])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5078")
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5079")
	for path: String in ["res://matter/shaders/matter_gas.gdshader", "res://matter/shaders/matter_gas_add.gdshader", "res://matter/shaders/matter_liquid.gdshader"]:
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := ShaderMaterial.new()
		m.shader = load(path)
		am.surface_set_material(0, m)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.custom_aabb = AABB(-Vector3.ONE * 0.2, Vector3.ONE * 0.4)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hold.add_child(mi)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5090")
	var lamp := OmniLight3D.new()                   # a shadowed fire light, as the first burning site makes
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5091")
	lamp.light_energy = 0.001
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5092")
	lamp.omni_range = 1.5
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5093")
	lamp.shadow_enabled = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5094")
	hold.add_child(lamp)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _warm_spell_looks:5095")
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if is_instance_valid(hold):
			hold.queue_free())


## The sound of each stage of a form (SpellFormVfx.staged), through the audio bridge's spell cues.
func _on_spell_staged(school: String, form: String, stage: String, pos: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	if audio_bridge == null or not is_instance_valid(audio_bridge) or stage == "end":
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_spell_staged:5104")
	var was_m := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_spell_staged:5105")
	audio_bridge.on_spell_event(school, "impact" if stage in ["impact", "spring", "turn"] else "cast", pos, local_slot, "%s_%s" % [school, form])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_spell_staged:5106")
	if was_m or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)


## A composed spell leaves a player's hand (ValleySpellCaster.form_cast). Runes and wards are drawn from
## the bridge's own records instead (sync_standing), so they are what a loaded game shows too.
func _on_form_cast(_ps: int, school: String, form: String, origin: Vector3, point: Vector3, res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if form in ["rune", "ward"] and bool(res.get("ok", false)):   # cloud SK magic: on open ground too (SpellField keeps them)
		_form_sync_t = 0.0
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_form_cast:5116")
	var who: Node3D = player_actor if form == "aura" and _ps == local_slot else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_form_cast:5117")
	spell_form_vfx().play(school, form, origin, (who.global_position if who != null else point), {follow = who, life = 6.0})


func _sync_form_vfx(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_form_sync_t -= dt
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_form_vfx:5122")
	if _form_sync_t > 0.0 or _spells == null or not is_instance_valid(_spells) or _spells.m9_bridge == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_form_vfx:5124")
	_form_sync_t = 0.2
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_form_vfx:5125")
	var xf := {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_form_vfx:5126")
	for s: ValleyMatterSite in _spells.sites:
		xf[s.site_id] = s.xf
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_form_vfx:5128")
	xf[ValleyM9SpellBridge.WORLD_SITE] = Transform3D.IDENTITY   # cloud SK magic
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_form_vfx:5129")
	spell_form_vfx().sync_standing(_spells.m9_bridge, xf)


## Casts the slot's selected composed spell (its spellbook, ValleySpellCaster.spellbook_of) where the crosshair rests: at
## arm's length for a touch, on the ground before him for a rune or ward, about him for an aura, else as far as it carries.
func action_cast_composed(index: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or weapon_loadout == null or _active_archetype() != "spell_staff":
		return {"ok": false, "why": ScreenWords.w("valley.living.no_staff_in_hand")}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5137")
	var sp := _valley_spells()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5138")
	var recipe := sp.select_composed_spell(local_slot, index) if index >= 0 else (sp.m9_bridge.selected_composed_of(local_slot) if sp.m9_bridge != null else {})
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5139")
	if recipe.is_empty():
		return {"ok": false, "why": ScreenWords.w("valley.living.no_composed_spell")}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5141")
	recipe = ValleyMagicLife.feed(self, local_slot, recipe)      # cloud SK: what the reagent pouch adds
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5142")
	var shot := _solve_shot(34.0, 0.0, 0.4)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5143")
	var from: Vector3 = shot["muzzle"]
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5144")
	var to: Vector3 = shot["aim_point"]
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5145")
	var feet := player_actor.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5146")
	var way := Vector3(to.x - feet.x, 0.0, to.z - feet.z).normalized()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5147")
	match String(recipe.get("form", "")):
		"touch": to = from + (to - from).limit_length(1.5)
		"cone": to = from + (to - from).normalized() * 4.0
		"wave":
			from = _ground_under(feet + way * 0.6)
			to = _ground_under(feet + way * 8.0)
		"rune", "ward":
			to = _ground_under(feet + way * clampf(Vector2(to.x - feet.x, to.z - feet.z).length(), 1.2, 2.4))
			from = _ground_under(feet)
		"aura": to = feet
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5157")
	var res := sp.cast_composed(local_slot, from, to, recipe)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5158")
	_set_staff_rig_charge(0.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5159")
	_staff_charge_t = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5160")
	if bool(res.get("ok", false)):
		ValleyMagicLife.left_hand(self, local_slot, recipe, from, to, res)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5162")
	if player_ctrl != null and player_ctrl.vm != null and is_instance_valid(player_ctrl.vm):
		player_ctrl.vm.trigger_swing_impulse(&"thrust", false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_composed:5164")
	return res


func _ground_under(p: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 1.6, 0.0), p - Vector3(0.0, 3.0, 0.0), 1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ground_under:5169")
	q.exclude = _player_shot_exclude()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ground_under:5170")
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _ground_under:5171")
	return hit.position if not hit.is_empty() else p


## WS6 (R15): the valley's Flame, Tide and Storm on MatterSim. Built on first use; see valley_spell_caster.gd.
var _spells: ValleySpellCaster = null
var _fire_crew: ValleyFireCrew = null
var _spells_selection: Dictionary = {}   # player_slot -> spell index, kept across a world rebuild


## Frees the spell caster (its matter sites, views and fire crew belong to the world being replaced); the next
## _valley_spells() builds a fresh one for the new world. Each slot keeps its chosen spell.
func _drop_valley_spells() -> void:
	var zzt := Time.get_ticks_usec()
	if _spells != null and is_instance_valid(_spells):
		_spells_selection = _spells.selection.duplicate()
		for v: Variant in _spells.views.values():
			if v is Node and is_instance_valid(v):
				(v as Node).queue_free()   # the sites' views hang under the world, not the caster
		_spells.views.clear()
		remove_child(_spells)
		_spells.queue_free()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _drop_valley_spells:5191")
	_spells = null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _drop_valley_spells:5192")
	_fire_crew = null


func _valley_spells() -> ValleySpellCaster:
	var zzt := Time.get_ticks_usec()
	if _spells != null and is_instance_valid(_spells):
		return _spells
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5198")
	_spells = ValleySpellCaster.new().setup({visuals = DisplayServer.get_name() != "headless", async_step = true})
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5199")
	_spells.name = "ValleySpells"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5200")
	for ps_v: Variant in _spells_selection:
		_spells.selection[ps_v] = _spells_selection[ps_v]
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5202")
	add_child(_spells)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5203")
	_spells.bind_session(session)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5204")
	_bind_spells_ws6b(_spells)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5205")
	_spells.form_cast.connect(_on_form_cast)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5206")
	_spells.ward_turned.connect(func(wid: int, at: Vector3, _res: Dictionary) -> void:
		var fx := spell_form_vfx()
		fx.turn_blow(fx.standing_id("ward", wid), at))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5209")
	if world != null and world.landscape != null and world.landscape.site_plan != null:
		_spells.plan_sites = world.landscape.site_plan.sites
		_spells.view_parent = world
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5212")
	if world != null and world.overworld != null and world.overworld.field != null:
		var fld: Variant = world.overworld.field
		_spells.ground_fn = func(x: float, z: float) -> float: return float(fld.surface_at(x, z))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5215")
	if player_actor != null:
		var person := int(session.game_session.slots.person_of(local_slot)) if (session != null and session.game_session != null) else 0
		var pa := player_actor
		_spells.register_player(local_slot, player_actor.actor_id, person, func() -> Vector3: return pa.global_position if is_instance_valid(pa) else Vector3.ZERO)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5219")
	if ai_director != null and is_instance_valid(ai_director) and ai_director.residents != null:
		_fire_crew = ValleyFireCrew.new()
		_fire_crew.bind(_spells, ai_director.residents)
		_fire_crew.thrown.connect(func(from: Vector3, to: Vector3) -> void:
			spell_form_vfx().play("water", "cone", from, from + (to - from).limit_length(4.0), {}))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5224")
	ValleyWorks.of(self).fire.bind(_spells)      # lane DG: what a player raised burns as a cottage does
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5225")
	_spells.spell_selected.connect(func(_ps: int, _i: int, spell_name: String) -> void:
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.is_ready", {"spell_name": spell_name})))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5228")
	_spells.cast_refused.connect(func(_ps: int, _sp: String, why: String) -> void:
		if hud != null:
			hud.show_toast(ValleySpellCaster.refusal_line(why)))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _valley_spells:5231")
	return _spells


## ws6b: the caster's live wiring (docs/slice/ws6b/README.md). ws5's deed presenter hears every matter deed (a fire at
## the tithe granary is the granary's arson), the town chunk stops drawing a building while its MatterSim site is live,
## the matter steps on a worker thread with the budgets.json degrade ladder, and the spell HUD goes on this slot's
## WorldHudOrchestrator.
func _bind_spells_ws6b(sp: ValleySpellCaster) -> void:
	var zzt := Time.get_ticks_usec()
	sp.deed_sink = _deeds_presenter().on_matter_deed
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_spells_ws6b:5240")
	sp.eye_fn = func() -> Vector3:
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		return cam.global_position if cam != null else (player_actor.global_position if player_actor != null else Vector3.ZERO)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_spells_ws6b:5243")
	if world != null and world.overworld != null:
		var draw := ValleySiteDraw.new()
		draw.name = "ValleySiteDraw"
		sp.add_child(draw)
		draw.bind(world.overworld, sp)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_spells_ws6b:5248")
	sp.ladder_changed.connect(func(rung_id: String, _info: Dictionary) -> void:
		if hud != null and rung_id == "overload":
			hud.show_toast(ScreenWords.w("valley.living.the_air_is_thick_with_fire_new")))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_spells_ws6b:5251")
	ValleyWeatherFire.of(self).bind_caster(sp)          # cloud WE: sparks on the wind, told and drawn
	zzt = LoadTrace.zz(zzt, "living_valley.gd _bind_spells_ws6b:5252")
	_mount_spell_hud(sp)


## ws6b: the spell HUD for this slot (selected substance, cast keys from the input map), on the HUD orchestrator.
var spell_hud: ValleySpellHud = null


func _mount_spell_hud(sp: ValleySpellCaster) -> ValleySpellHud:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null or not is_instance_valid(hud_orchestrator):
		return null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_spell_hud:5262")
	if spell_hud == null or not is_instance_valid(spell_hud):
		spell_hud = ValleySpellHud.new()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_spell_hud:5264")
	spell_hud.bind(sp, local_slot, input_binder, func() -> bool:
		return weapon_loadout != null and String(weapon_loadout.get_active_loadout().get("archetype", "")) == "spell_staff")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_spell_hud:5266")
	spell_hud.blow_fn = func() -> bool: return staff_blow_wanted(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_spell_hud:5267")
	spell_hud.touch_fn = spell_touch_wanted
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_spell_hud:5268")
	spell_hud.mount_on(hud_orchestrator)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _mount_spell_hud:5269")
	return spell_hud


## Casts the slot's touch spell (kindle, douse, spark) at arm's reach toward the crosshair, staff in hand.
## Reach of the touch form: what the crosshair rests on within this many metres of the staff takes the touch (kindle,
## douse, spark); anything further off takes the bolt. One cast input, no separate touch key (Stage 3).
const SPELL_TOUCH_REACH_M := 1.8
## In third person the same reach asked him to look almost straight down (55 degrees) at a fire before his feet: the lens
## stands behind and above him. Half a metre more, and what lies one step ahead of him takes the touch.
const SPELL_TOUCH_REACH_TP_M := 2.3


func spell_touch_reach() -> float:
	var zzt := Time.get_ticks_usec()
	return SPELL_TOUCH_REACH_TP_M if player_ctrl != null and is_instance_valid(player_ctrl) and player_ctrl.view == &"tp" else SPELL_TOUCH_REACH_M


## True when the readied spell should be the touch form: the crosshair rests on some thing within SPELL_TOUCH_REACH_M.
## A touch hurts nobody, so a foe or a straw man takes the bolt however near he stands.
func spell_touch_wanted() -> bool:
	var zzt := Time.get_ticks_usec()
	if player_actor == null:
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd spell_touch_wanted:5290")
	var shot := _solve_shot(34.0, 0.0, 0.4)
	zzt = LoadTrace.zz(zzt, "living_valley.gd spell_touch_wanted:5291")
	return not bool(shot["on_body"]) and (shot["muzzle"] as Vector3).distance_to(shot["aim_point"] as Vector3) <= spell_touch_reach()


## The one cast: with the staff in hand, the readied spell as a touch up close or a bolt further off; without it, the
## body's short "no focus" shake (spec 4.3 F).
func action_cast_spell(charge_amount: float = 1.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if weapon_loadout == null or String(weapon_loadout.get_active_loadout().get("archetype", "")) != "spell_staff":
		if player_actor != null and player_actor.anim != null:
			player_actor.anim.hit_react(Vector3(0.0, 0.0, -0.15), 0.2)
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.a_spell_needs_a_staff_in_your"))
		return {"ok": false, "why": ScreenWords.w("valley.living.no_staff_in_hand")}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell:5303")
	var readied := _valley_spells().spell_of(local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell:5304")
	if readied.has("composed"):                # cloud SK magic: a spell out of his own book, in its own shape
		return action_cast_composed(int(readied.composed))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell:5306")
	if spell_touch_wanted():
		return action_cast_spell_touch()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell:5308")
	return action_cast_spell_bolt(charge_amount, _valley_spells().element_of(local_slot))


## The cast key pressed: the hero makes the spell's gesture (the staff's own swing, whatever stands before him) and the
## spell leaves the staff as the gesture lands (_tick_live_combat). Before, the spell went off at once from a still body.
## Without the staff, or with no body to move, it is the plain cast.
var _cast_press_id := -1


## cloud SK act (mysteries.act_open_hand): with no staff in hand, a readied spell of the mysteries' schools still goes from
## the open palm: its touch alone, at arm's length, for half as much Will again.
const OPEN_HAND_WILL := 1.5

func open_hand() -> bool:
	var zzt := Time.get_ticks_usec()
	if weapon_loadout == null or player_actor == null or _active_archetype() == "spell_staff" or not SkActs.has_act(session, local_slot, "mysteries.act_open_hand"):
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd open_hand:5324")
	var sp := _valley_spells().spell_of(local_slot)
	zzt = LoadTrace.zz(zzt, "living_valley.gd open_hand:5325")
	return not sp.has("composed") and ValleySpellCaster.sk_skill_of(SkillBook.of(session), String(sp.get("school", ""))) == "mysteries"


func action_press_cast() -> void:
	var zzt := Time.get_ticks_usec()
	if open_hand() and not player_actor.is_down() and not player_actor.is_riding():
		action_cast_spell_touch()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_press_cast:5332")
	if player_actor == null or player_actor.fsm == null or _active_archetype() != "spell_staff":
		action_cast_spell()
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_press_cast:5335")
	if _valley_spells().will_short(local_slot):
		action_cast_spell()                    # refused, and said so
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_press_cast:5338")
	if player_actor.fsm.begin_attack(&"thrust", false, false):
		_cast_press_id = player_actor.fsm.swing_id


func action_cast_spell_touch() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or weapon_loadout == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5345")
	var bare := open_hand()                    # cloud SK act
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5346")
	if String(weapon_loadout.get_active_loadout().get("archetype", "")) != "spell_staff" and not bare:
		if player_actor.anim != null:
			player_actor.anim.hit_react(Vector3(0.0, 0.0, -0.15), 0.2)
		return {"ok": false, "why": ScreenWords.w("valley.living.no_staff_in_hand")}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5350")
	var shot := _solve_shot(34.0, 0.0, 0.4)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5351")
	var from: Vector3 = shot["muzzle"]
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5352")
	var to: Vector3 = shot["aim_point"]
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5353")
	var reach := minf(from.distance_to(to), spell_touch_reach())     # onto the thing itself (it stopped at 1.5 m, short of what it was aimed at)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5354")
	var at := from + (to - from).normalized() * reach
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5355")
	_valley_spells().hand_mult = OPEN_HAND_WILL if bare else 1.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5356")
	var res := _valley_spells().cast(local_slot, from, at, true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5357")
	_valley_spells().hand_mult = 1.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5358")
	res["open_hand"] = bare
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5359")
	_set_staff_rig_charge(0.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5360")
	_staff_charge_t = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5361")
	if bool(res.get("ok", false)):
		ValleyMagicLife.left_hand(self, local_slot, ValleyMagicLife.plain_recipe(String(res.get("school", "heat")), "touch"), from, at, res)
		# Seen and heard where it touches, also on bare stone that does not burn.
		var el := String(res.get("element", "fire"))
		spell_form_vfx().play(el, "touch", from, at, {quiet = true, seen_from = _staff_head.bind(from, at), marks = bool(shot["on_ground"])})
		if audio_bridge != null and is_instance_valid(audio_bridge) and DisplayServer.get_name() != "headless":
			audio_bridge.on_spell_event(String(res.get("school", el)), "cast", at, local_slot, String(res.get("spell", "")), player_actor.actor_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5368")
	if player_ctrl != null and player_ctrl.vm != null and is_instance_valid(player_ctrl.vm):
		player_ctrl.vm.trigger_swing_impulse(&"thrust", false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_touch:5370")
	return res


## Selects the slot's spell: 0 Flame, 1 Tide, 2 Storm; -1 cycles to the next.
func action_select_spell(index: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if index < 0:
		return _valley_spells().cycle_spell(local_slot, 1)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_select_spell:5377")
	return _valley_spells().select_spell(local_slot, index)


## Casts a staff bolt that lands under the crosshair.
func action_cast_spell_bolt(charge_amount: float = 1.0, element: String = "arcane") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or weapon_loadout == null or player_projectiles_root == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5384")
	if element == "arcane":
		element = _valley_spells().element_of(local_slot)
	# A journey begun without magic: the staff is a stick, no bolt flies. Nor does one from a caster whose Will is spent (it did, at
	# once and for nothing: the shot was let go before his Will was asked for); `cast` refuses and says why.
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5388")
	if _valley_spells().magic_silent() or _valley_spells().will_short(local_slot):
		_set_staff_rig_charge(0.0)
		_staff_charge_t = 0.0
		return {"ok": false, "spell": _valley_spells().cast(local_slot, player_actor.global_position, player_actor.global_position)}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5392")
	var clamped_c := clampf(charge_amount, 0.3, 1.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5393")
	_set_staff_rig_charge(clamped_c)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5394")
	var mv := weapon_loadout.get_active_moveset()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5395")
	var tier := String(weapon_loadout.get_active_loadout().get("material_tier", "masterwork_gilt"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5396")
	var bolt: Dictionary = CombatProfiles.family_extras("spell_staff", _active_combat_profile()).get("bolt", {})
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5397")
	var speed := float(bolt.get("speed_mps", 34.0))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5398")
	var grav := float(bolt.get("gravity_scale", 1.2))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5399")
	var dmg := snappedf(float(mv.get("base_damage", 24.0)) * lerpf(0.8, 1.3, clamped_c), 0.1)
	# cloud SK: the readied spell's school group (elements) hits harder with the tree's elements.bolt_damage_mult.
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5401")
	var sk_sp := _valley_spells()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5402")
	dmg = snappedf(dmg * ValleySpellCaster.sk_school_fx(sk_sp.sk_book(), local_slot, String(sk_sp.spell_of(local_slot).school), ".bolt_damage_mult", 1.0)
		* float(SpellCraft.known_bolt("damage_mult", 1.0)), 0.1)   # cloud SK magic

	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5405")
	var shot := _solve_shot(speed, grav, 0.65)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5406")
	var proj := RangedArrowProjectile.create_launched(
		shot["muzzle"] as Vector3,
		shot["velocity"] as Vector3,
		"spell_bolt",
		tier,
		dmg,
		0.30,
		player_actor.actor_id,
		element
	)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5416")
	proj.gravity = grav
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5417")
	for rid: RID in _player_shot_exclude():
		proj.exclude_rids.append(rid)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5419")
	proj.impacted.connect(_on_player_projectile_impacted)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5420")
	player_projectiles_root.add_child(proj)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5421")
	_active_projectiles.append(proj)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5422")
	var head := _staff_head.bind(shot["muzzle"], shot["aim_point"])
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5423")
	proj.show_from(head.call() as Vector3, 1.8)
	# The spell itself: a cast command for this slot onto the MatterSim site the bolt lands on (if any).
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5425")
	var spell_res := _valley_spells().cast(local_slot, shot["muzzle"] as Vector3, shot["aim_point"] as Vector3)

	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5427")
	if bool(spell_res.get("ok", false)):
		ValleyMagicLife.left_hand(self, local_slot, ValleyMagicLife.plain_recipe(String(spell_res.get("school", element)), "bolt"),
			shot["muzzle"], shot["aim_point"], spell_res)
		spell_form_vfx().play(element, "bolt", shot["muzzle"], shot["aim_point"], {speed = speed, quiet = true, seen_from = head, marks = bool(shot["on_ground"])})
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5431")
	_set_staff_rig_charge(0.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5432")
	_staff_charge_t = 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5433")
	if player_ctrl != null and player_ctrl.vm != null and is_instance_valid(player_ctrl.vm):
		player_ctrl.vm.trigger_swing_impulse(&"thrust", false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5435")
	if audio_bridge != null and is_instance_valid(audio_bridge):
		var was_m := AudioServer.is_bus_mute(0)
		audio_bridge.on_spell_event(String(spell_res.get("school", element)), "cast", player_actor.global_position, local_slot, String(spell_res.get("spell", "spell_bolt")), player_actor.actor_id)
		if was_m or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)

	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5441")
	last_projectile_fired = {
		"ok": true,
		"variant": "spell_bolt",
		"element": element,
		"spell": spell_res,
		"speed_mps": speed,
		"damage": dmg,
		"projectile": proj,
		"velocity": shot["velocity"],
		"aim_point": shot["aim_point"],
		"muzzle": shot["muzzle"],
	}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_cast_spell_bolt:5453")
	return last_projectile_fired


## The sling is heard going round, quicker and higher as it is drawn: it tells him when to let go, and others that he is there.
func _on_hero_beat(kind: StringName, info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if kind == &"whirl" and audio_bridge != null and is_instance_valid(audio_bridge):
		var d := float(info.get("draw", 0.0))
		audio_bridge.play_layer(audio_bridge.weapon_swing_cue(&"ranged"), player_actor.global_position + Vector3.UP * 1.9, local_slot, 0.75 + 0.6 * d, -8.0 + 4.0 * d)


## What is in his hand can be thrown, and this press throws it: unless somebody stands near enough to be struck with it.
func _throw_wanted() -> bool:
	var zzt := Time.get_ticks_usec()
	if weapon_loadout == null or Throwing.model(_equipped_world_weapon) == "" or not _equipped_world_weapon.visible:
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _throw_wanted:5467")
	return dungeon_fight().pick_target(local_slot, Throwing.NEAR_M, 0.5).is_empty()


## Will what he holds back go hard? The fight calls it heavy only as the button is let go (ActionFSM.release_attack): asked
## before that, his body and the feather reckoned with a flick, and the hard throw then went half as far again.
func _throws_hard() -> bool:
	var zzt := Time.get_ticks_usec()
	var f := player_actor.fsm
	zzt = LoadTrace.zz(zzt, "living_valley.gd _throws_hard:5474")
	return f.heavy or (f.charging and f.hold >= ActionFSM.HOLD_T)


## How a throw leaves for `shot`'s mark (_solve_shot): never steeper than its loft. The feather asks here too.
func _throw_velocity(shot: Dictionary, name: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var vel := Throwing.lofted(shot["velocity"], shot["look"], name)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _throw_velocity:5480")
	if player_actor.is_riding():
		vel += player_actor.velocity * 0.5            # her way goes with it, half: he aims for the rest
	zzt = LoadTrace.zz(zzt, "living_valley.gd _throw_velocity:5482")
	return vel


## It leaves his hand toward the crosshair. The thing itself lies where it comes to rest until somebody takes it up
## (ValleyGear), and the next like it in his pack comes to hand.
func action_throw(hard: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var name := Throwing.model(_equipped_world_weapon)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5489")
	if name == "" or player_actor == null or player_projectiles_root == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5491")
	var f := Throwing.force(hard)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5492")
	var mv := weapon_loadout.get_active_moveset()
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5493")
	var tier := String(weapon_loadout.get_active_loadout().get("material_tier", "steel"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5494")
	var shot := _solve_shot(float(f.get("speed_mps", 20.0)), RangedArrowProjectile.GRAVITY)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5495")
	var vel := _throw_velocity(shot, name)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5496")
	var proj := RangedArrowProjectile.create_launched(shot["muzzle"], vel, name, tier,
		snappedf(float(mv.get("base_damage", 18.0)) * float(f.get("dmg", 1.0)), 0.1), float(mv.get("armor_pierce", 0.1)), player_actor.actor_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5498")
	proj.wind = ValleyWindAim.push(self, name)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5499")
	for rid: RID in _player_shot_exclude():
		proj.exclude_rids.append(rid)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5501")
	proj.impacted.connect(_on_player_projectile_impacted)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5502")
	var lies := valley_gear.throw_in_hand() if valley_gear != null else ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5503")
	if lies != "":
		proj.keeps = true
		proj.rested.connect(func(at: Vector3, turn: Basis, stuck: bool) -> void: valley_gear.thrown_rests(lies, at, turn, stuck))
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5506")
	player_projectiles_root.add_child(proj)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5507")
	_active_projectiles.append(proj)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5508")
	var in_view := player_ctrl != null and is_instance_valid(player_ctrl) and player_ctrl.view == &"fp" and is_instance_valid(_equipped_vm_weapon)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5509")
	if in_view:
		var eye: Vector3 = player_ctrl.cam.global_position
		proj.show_from(eye + (ViewModel.seen_at(player_ctrl.cam, _equipped_vm_weapon.global_position) - eye).normalized() * 0.9)
	elif is_instance_valid(_equipped_world_weapon):
		proj.show_from(_equipped_world_weapon.global_position)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5514")
	for w: Node3D in [_equipped_world_weapon, _equipped_vm_weapon]:
		if w != null and is_instance_valid(w):
			w.visible = false                         # the hand is empty through the follow-through
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5517")
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.on_weapon_swing(&"ranged", player_actor.global_position, hard, local_slot, player_actor.actor_id)
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5519")
	last_projectile_fired = {"ok": true, "variant": name, "speed_mps": vel.length(), "damage": proj.base_damage, "projectile": proj, "velocity": vel,
		"aim_point": shot["aim_point"], "muzzle": shot["muzzle"], "hard": hard}
	zzt = LoadTrace.zz(zzt, "living_valley.gd action_throw:5521")
	return last_projectile_fired


## The bow in his own view. The one others see is drawn by the hand that draws it (VoxelRig._gear_ik): told the draw from
## here as well, it showed an arrow lying across him while the hand was still at the quiver.
func _set_bow_rig_draw(amount: float) -> void:
	var zzt := Time.get_ticks_usec()
	var w := _equipped_vm_weapon
	zzt = LoadTrace.zz(zzt, "living_valley.gd _set_bow_rig_draw:5528")
	if w != null and is_instance_valid(w) and w.has_method(&"set_draw_amount"):
		w.call(&"set_draw_amount", amount)


const SPELL_GESTURES := {"fire": &"flame", "water": &"tide", "charge": &"storm"}


func _set_staff_rig_charge(amount: float) -> void:
	var zzt := Time.get_ticks_usec()
	for w: Node3D in [_equipped_world_weapon, _equipped_vm_weapon]:
		if w != null and is_instance_valid(w) and w.has_method(&"set_charge_amount"):
			w.call(&"set_charge_amount", amount)
	# combat-anim: the body's charge and the selected spell's gesture (Flame thrust, Tide sweep, Storm raise).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _set_staff_rig_charge:5540")
	if player_actor != null and is_instance_valid(player_actor) and player_actor.anim != null:
		player_actor.anim.cast_charge = amount
		if amount > 0.0:
			player_actor.anim.spell_gesture = SPELL_GESTURES.get(_valley_spells().element_of(local_slot), &"flame")


func _on_player_projectile_impacted(hit_info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if combat_encounters != null and is_instance_valid(combat_encounters):
		combat_encounters.register_projectile_hit(SpellField.of(self).bolt_meets(hit_info)   # cloud SK magic: water and metal on him
			if String(hit_info.get("variant", "")) == "spell_bolt" else hit_info)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_player_projectile_impacted:5550")
	if String(hit_info.get("variant", "")) == "spell_bolt":
		SpellField.of(self).bolt_landed(local_slot, hit_info)   # cloud SK magic: what the known bolts lay on a body
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_player_projectile_impacted:5552")
	var below := site_dungeon_slot_here() if _in_dungeon else -1
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_player_projectile_impacted:5553")
	var works := world.site_dungeons.puzzle_stage(below) if below >= 0 else null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_player_projectile_impacted:5554")
	if works != null and hit_info.get("position", null) is Vector3:
		var el := String(hit_info.get("element", "")) if String(hit_info.get("variant", "")) == "spell_bolt" else ""
		works.struck_at(hit_info["position"] as Vector3, local_slot, "fire" if el == "fire" or String(hit_info.get("variant", "")) == "fire_arrow" else ("water" if el == "water" or el == "frost" else ""))   # an arrow rings a bell


func _tick_live_combat(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or not is_instance_valid(player_actor) or weapon_loadout == null:
		return

	# Hit-stop freezes the fighters (ActionFSM.hitstop and the encounter tick below), never this function:
	# the trail, the sparks, the telegraphs and the HUD keep running through it.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5565")
	var frozen := _hitstop_t > 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5566")
	if frozen:
		_hitstop_t = maxf(0.0, _hitstop_t - dt)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5569")
	var fsm := player_actor.fsm
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5570")
	var active_arch := _active_archetype()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5571")
	var prof := _active_combat_profile()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5572")
	var has_shield := bool(weapon_loadout.get_active_loadout().get("has_shield", false))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5573")
	var view: StringName = player_ctrl.view if (player_ctrl != null and is_instance_valid(player_ctrl)) else &"tp"
	# One FSM, tuned per weapon and per view from data/combat/profiles.json (a change waits for the swing to end).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5575")
	if fsm != null and CombatProfiles.has_archetype(active_arch):
		CombatProfiles.bind(fsm, fight_weapon_key(local_slot), view)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5577")
	var is_blocking := fsm != null and fsm.state == ActionFSM.State.BLOCK

	# The parry window (profiles.json frames x stance, no re-raise mashing) is CombatSys's, in 60 Hz ticks.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5580")
	_combat_sys_accum = CombatSysLiveBridge.feed(combat_sys, local_slot, player_actor, fight_weapon_key(local_slot), prof, dt, _combat_sys_accum)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5581")
	_parry_window_t = CombatSysLiveBridge.parry_left_sec(combat_sys, local_slot) if is_blocking else 0.0
	# P3 ruling: that window is the only one; the hero's body asks it when a blow meets his guard (RigActor.parry_judge).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5583")
	player_actor.parry_judge = _player_parry_open if combat_sys != null else Callable()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5584")
	player_actor.strike_host = _on_hero_strike
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5585")
	player_actor.throw_judge = _throw_wanted
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5586")
	player_actor.shot_way = _hero_shot_way
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5587")
	if player_actor.anim != null and fsm != null:
		player_actor.anim.casting = active_arch == "spell_staff" and fsm.is_attack() and not _staff_strikes(fsm)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5589")
	if not player_actor.anim_event.is_connected(_on_hero_beat):
		player_actor.anim_event.connect(_on_hero_beat)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5591")
	_was_blocking = is_blocking

	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5593")
	if player_actor.anim != null:
		player_actor.anim.shield_raised = is_blocking and has_shield

	# Bow draw, staff charge and melee swings follow the FSM.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5597")
	var ranged := active_arch == "recurve_bow" or active_arch == "spell_staff"
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5598")
	var drawing := false
	# A crossbow is wound between shots (weapons.json `reload`): the trigger does nothing until it is, and says so once.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5600")
	_reload_t = maxf(0.0, _reload_t - dt) if active_arch == "recurve_bow" and GearHolds.model(_equipped_world_weapon) == "crossbow" else 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5601")
	if player_actor.anim != null:
		player_actor.anim.wind_w = 1.0 - _reload_t / _reload_s if _reload_t > 0.0 and _reload_s > 0.0 else 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5603")
	if _reload_t > 0.0 and fsm != null and fsm.state == ActionFSM.State.WINDUP and fsm.feint():
		fsm.set_block(false)
		if hud != null:
			hud.show_toast(ScreenWords.w("valley.living.you_are_still_winding_the"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5607")
	if fsm != null and not frozen:
		_note_press(fsm, dt)             # (a thrown thing is aimed the same way)
		if active_arch == "recurve_bow" and fsm.state == ActionFSM.State.WINDUP:
			drawing = true
			var drawn := fsm.draw_amount() if not fsm.tuning.is_empty() else clampf(_bow_draw_t + dt * 1.4, 0.0, 1.0)
			if player_actor.saddle != null and not player_actor.saddle.bears():
				drawn = move_toward(_bow_draw_t, 0.0, dt * LET_DOWN)      # where no rider can bring it round he lets it down
			elif drawn > _bow_draw_t and player_actor.saddle != null:
				drawn = minf(drawn, _bow_draw_t + dt * LET_DOWN)
			_bow_draw_t = drawn
			_set_bow_rig_draw(_bow_draw_t)
			if player_actor.anim != null:
				player_actor.anim.bow_draw_weight = _bow_draw_t
		elif active_arch == "spell_staff" and fsm.state == ActionFSM.State.WINDUP:
			drawing = true
			_staff_charge_t = clampf(_staff_charge_t + dt * 2.2, 0.0, 1.0)
			_set_staff_rig_charge(_staff_charge_t)

		if player_actor.throwing == fsm.swing_id and fsm.is_attack():
			if fsm.state == ActionFSM.State.WINDUP:
				drawing = true
			elif fsm.swing_id != _last_swing_id_resolved and player_actor.anim.let_go():
				_last_swing_id_resolved = fsm.swing_id
				action_throw(fsm.heavy)
		# (a slow frame may step over the whole of the loose: what he let go flies all the same)
		if ranged and fsm.state in [ActionFSM.State.ACTIVE, ActionFSM.State.RECOVER] and fsm.swing_id != _last_swing_id_resolved:
			# (a melee strike is the body's own physics ticks': _on_hero_strike)
			if active_arch == "recurve_bow":
				_last_swing_id_resolved = fsm.swing_id
				action_fire_recurve_bow(maxf(0.45, _bow_draw_t))
			elif not _staff_strikes(fsm):
				_last_swing_id_resolved = fsm.swing_id
				action_cast_spell(maxf(0.5, _staff_charge_t))     # a touch up close, else the bolt
			else:                                  # the blow is the body's own physics ticks': _on_hero_strike
				_set_staff_rig_charge(0.0)
				_staff_charge_t = 0.0
		elif fsm.state != ActionFSM.State.ACTIVE and weapon_trail_vfx != null and weapon_trail_vfx.emitting:
			weapon_trail_vfx.end_swing()
	elif fsm != null and frozen and fsm.state == ActionFSM.State.WINDUP and ranged:
		drawing = true
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5647")
	if active_arch == "recurve_bow" or Throwing.model(_equipped_world_weapon) != "":
		shot_depth.watch(dt, _shot_marks)
	else:
		shot_depth.forget()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5651")
	wind_aim.tick(self, dt, _shot_in_hand(drawing, active_arch))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5652")
	if player_ctrl != null and is_instance_valid(player_ctrl):
		player_ctrl.ranged_aiming = drawing
		player_ctrl.ranged_draw = (_bow_draw_t if active_arch == "recurve_bow" else _staff_charge_t if active_arch == "spell_staff" else clampf(fsm.hold / 0.5, 0.0, 1.0)) if drawing else 0.0

	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5656")
	if weapon_trail_vfx != null and is_instance_valid(weapon_trail_vfx):
		weapon_trail_vfx.step_trail(dt)
		var sm := weapon_trail_vfx.get_sparks_multimesh()
		if sm != null:
			sm.visible = weapon_trail_vfx.get_active_spark_count() > 0

	# Prune expired player projectiles cleanly
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5663")
	if not _active_projectiles.is_empty():
		var live_p: Array[RangedArrowProjectile] = []
		for p: RangedArrowProjectile in _active_projectiles:
			if p != null and is_instance_valid(p) and not p.is_queued_for_deletion():
				live_p.append(p)
		_active_projectiles = live_p

	# Downed: 0 HP puts the hero on the ground; after 2.5 s he wakes to what the journey's defeat rules drew
	# (ValleyDefeat: robbed, captured, in debt, rescued, left; hours pass; maybe a wound), clear of the foes, with grace.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5672")
	if _downed_t >= 0.0:
		_downed_t += dt
		if not _bout_lost:
			ValleyJourneysEnd.seal(self, defeat_plan, _downed_t)
		if _downed_t >= 2.5:
			if _bout_lost:
				_downed_t = -1.0
				defeat_plan = {}             # a friendly bout costs him nothing, won or lost: no defeat, no hours, no wound
				_down_info = {}
				_revive_grace_t = 1.0
				player_actor.get_up(1.0)
				if hud != null:
					hud.show_toast(ScreenWords.w("valley.living.you_get_up_bruised_and_whole"))
				_bout_lost = false
				_hud_last_sig = ""
			else:
				_wake_from_defeat()   # _rise_from_defeat ends the down and sets the grace (DEFEAT_WAKE_GRACE_S), clear of the foes
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5689")
	if on_the_road:
		_revive_grace_t = 0.5                 # nobody strikes a hero who cannot see him for the card
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5691")
	if _revive_grace_t > 0.0:
		_revive_grace_t = maxf(0.0, _revive_grace_t - dt)

	# Tick the encounters (frozen during hit-stop: both sides hold the frame).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_live_combat:5695")
	if not _in_dungeon and combat_encounters != null and is_instance_valid(combat_encounters):
		if not frozen:
			# The enemies fight the hero's own body: their swings are swept against his hurtboxes and land through
			# RigActor.receive_hit, which is where his block, parry and dodge i-frames answer, where the health and
			# stamina come off, and where he staggers or goes down. Nothing is applied a second time here.
			last_enemy_attack_event = {}
			var we := WeWeatherLife.on(self)
			combat_encounters.set_player_targets([{
				"eyes": (we.eyes() if we != null else 1.0) * ValleyStealth.share(self), "scent": we.scent() if we != null else 1.0,
				"slot": local_slot, "actor": player_actor, "sprinting": player_actor.sprint,
				"gait": WildlifeHerds.gait_of(player_actor),
				"untouchable": _downed_t >= 0.0 or _revive_grace_t > 0.0 or ValleyCaptive.holds(self),
				"held": card_hold(),
			}])
			var c_res := combat_encounters.tick_encounters(
				dt,
				player_actor.global_position,
				is_blocking,
				_parry_window_t > 0.0,
				player_actor.sprint
			)
			if float(c_res.get("player_damage_applied", 0.0)) > 0.0:
				_hud_last_sig = ""
			if _downed_t < 0.0 and player_actor.is_down():
				_downed_t = 0.0
				_plan_defeat()
				if player_ctrl != null and player_ctrl.lock != null:
					player_ctrl.lock.clear()
				_hud_last_sig = ""
		if world != null and world.wild_monsters != null and is_instance_valid(world.wild_monsters):
			for w: Variant in world.wild_monsters.all():
				_tick_foes(w as WildBestiary, dt, frozen)
		_tick_combat_feedback(dt)
	elif _in_dungeon and _dungeon_foes() != null:
		_tick_dungeon_foes(dt, frozen)
		_tick_combat_feedback(dt)


## Where an enemy blow meets the hero's raised guard: the shield arm (or the sword hand), a little toward the
## attacker, kept below the hero's chin. `fallback` when the rig has no such bones.
func _guard_contact_point(to_att: Vector3, fallback: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if player_actor == null or player_actor.rig == null:
		return fallback
	zzt = LoadTrace.zz(zzt, "living_valley.gd _guard_contact_point:5738")
	var sh := weapon_loadout != null and bool(weapon_loadout.get_active_loadout().get("has_shield", false))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _guard_contact_point:5739")
	var bones: Dictionary = player_actor.rig.bones
	zzt = LoadTrace.zz(zzt, "living_valley.gd _guard_contact_point:5740")
	var b: Node3D = bones.get(&"lower_arm_l" if sh else &"hand_r", null) as Node3D
	zzt = LoadTrace.zz(zzt, "living_valley.gd _guard_contact_point:5741")
	if b == null or not is_instance_valid(b):
		return fallback
	zzt = LoadTrace.zz(zzt, "living_valley.gd _guard_contact_point:5743")
	var p := b.global_position + to_att * 0.18
	zzt = LoadTrace.zz(zzt, "living_valley.gd _guard_contact_point:5744")
	var chin := player_actor.global_position.y + 1.25 * absf(player_actor.rig.scale.y)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _guard_contact_point:5745")
	p.y = minf(p.y, chin)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _guard_contact_point:5746")
	return p


## RigActor.parry_judge for the local hero: is this slot's CombatSys parry window open (one authority, P3)?
func _player_parry_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return combat_sys != null and combat_sys.parry_open(local_slot)


## Telegraphs, the lock marker, the crosshair and the target bar, every frame.
func _tick_combat_feedback(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var rows: Array = _melee_foes().get_lock_on_candidates(local_slot, false)
	# P3: notices that can wait do, while this player fights (NoticeToastBar.held).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5758")
	var fighting := bool(_melee_foes().is_player_in_combat(local_slot))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5759")
	for bar: Variant in [hud_orchestrator.notice_toast_bar if hud_orchestrator != null else null, hud.toast_bar if hud != null else null]:
		if bar is NoticeToastBar and is_instance_valid(bar) and (bar as NoticeToastBar).held != fighting:
			(bar as NoticeToastBar).set_held(fighting)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5762")
	var hero := player_actor.global_position
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5763")
	if combat_feedback_vfx != null and is_instance_valid(combat_feedback_vfx):
		var winding: Dictionary = {}
		for row_v: Variant in rows:
			var row: Dictionary = row_v
			if not DungeonBestiary.telegraph_shown(row):   # WS8c: valid and winding up, or a lurking spider's drop
				continue
			var feet: Vector3 = row.get("feet", row["point"])
			if feet.distance_squared_to(hero) > 30.0 * 30.0:
				continue
			var id := String(row["id"])
			winding[id] = true
			combat_feedback_vfx.set_telegraph(id, feet, float(row.get("windup_frac", 0.0)), bool(row.get("heavy", false)),
				float(row.get("height", 1.7)), row.get("node", null) as Node3D)
			# One audio tell at the start of each windup (P3: CombatFeelHooks plays it, by the attack's weight).
			if not _telegraph_cued.has(id):
				CombatSysLiveBridge.telegraph(combat_sys, local_slot, row)
				_telegraph_cued[id] = true
				if combat_feel == null and audio_bridge != null and is_instance_valid(audio_bridge):
					audio_bridge.on_weapon_swing(&"blade", feet, bool(row.get("heavy", false)), local_slot, 0)
		for id_v: Variant in _telegraph_cued.keys():
			if not winding.has(id_v):
				_telegraph_cued.erase(id_v)
		if prefs_store != null:
			combat_feedback_vfx.set_colour_blind_mode(String(prefs_store.get_pref(local_slot, "accessibility.colour_blind_cues")))
		if combat_feel != null:
			combat_feel.tick(dt, rows, _hitstop_t > 0.0)
		combat_feedback_vfx.step(dt)

	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5791")
	if player_ctrl == null or not is_instance_valid(player_ctrl):
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5793")
	var locked := player_ctrl.is_locked()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5794")
	if aim_hud != null and is_instance_valid(aim_hud):
		var arch := _active_archetype()
		var ranged := arch == "recurve_bow" or arch == "spell_staff"
		var fp := player_ctrl.first_person_picture()      # (his own view indoors is first person too)
		# (The HUD is made after the hero is bound, so the widget is taken here the first time it is there: bound once at the
		# start it never was, and the valley had no crosshair and no lock marker.)
		if not aim_hud.is_forwarding() and hud != null:
			aim_hud.bind_widget(hud)
		# Crosshair: always in first person, in third person with a ranged weapon out or while aiming.
		aim_hud.set_crosshair(fp or ranged or player_ctrl.ranged_aiming, player_ctrl.ranged_draw, not fp)
		_show_combat_sides(rows, ranged)
		aim_hud.set_lock_marker(locked, player_ctrl.lock.target_point() if locked else Vector3.ZERO, player_ctrl.cam)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5806")
	if hud != null and hud.steady_cues != bool(player_ctrl.motion_reduction):
		hud.steady_cues = bool(player_ctrl.motion_reduction)   # P4: HUD warnings hold steady under reduced motion
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5808")
	if hud != null and player_actor != null and is_instance_valid(player_actor) and player_actor.vitals != null:
		hud.set_combat_stamina(float(player_actor.vitals.stamina) / maxf(1.0, float(player_actor.vitals.max_stamina)))
	# Target bar: the locked target's name and health stay up for as long as the lock holds.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5811")
	if locked and hud != null:
		_target_bar_t -= dt
		if _target_bar_t <= 0.0:
			_target_bar_t = 0.25
			var cur := player_ctrl.lock.current()
			if not cur.is_empty():
				var sub := ScreenWords.w("valley.living.winding_up") if String(cur.get("state", "")) == "windup" else ScreenWords.w("valley.living.locked")
				var hp_r := float(cur.get("hp", 0.0)) / maxf(float(cur.get("max_hp", 1.0)), 1.0)
				# P3: the poise bar (how near the target is to breaking) next to its health.
				var mp := float(cur.get("max_poise", 0.0))
				var po_r := clampf(float(cur.get("poise", 0.0)) / mp, 0.0, 1.0) if mp > 0.0 else -1.0
				if String(cur.get("state", "")) == "staggered":
					sub = ScreenWords.w("valley.living.reeling_strike_now")
					po_r = 0.0 if mp > 0.0 else -1.0
				if aim_hud == null or not aim_hud.set_lock_target(true, String(cur.get("name", ScreenWords.w("valley.living.target"))), hp_r, po_r, sub):
					hud.show_combat_target(String(cur.get("name", ScreenWords.w("valley.living.target"))), hp_r, sub, 0.6)
	elif _lock_plate_on and aim_hud != null and is_instance_valid(aim_hud):
		aim_hud.set_lock_target(false)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _tick_combat_feedback:5829")
	_lock_plate_on = locked


## combat.style = directional: which side the next blow or the raised guard is on, and where the nearest wound-up blow is
## coming from, round the screen centre while a fight is on.
func _show_combat_sides(rows: Array, ranged: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var on := player_ctrl.combat != null and player_ctrl.combat.style == &"directional" and not ranged \
			and (player_ctrl.is_locked() or player_actor.fsm.is_attack() or player_actor.fsm.state == ActionFSM.State.BLOCK
				or bool(_melee_foes().is_player_in_combat(local_slot)))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _show_combat_sides:5838")
	if not on:
		aim_hud.set_combat_sides(false)
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _show_combat_sides:5841")
	var guarding := player_actor.fsm.state == ActionFSM.State.BLOCK
	zzt = LoadTrace.zz(zzt, "living_valley.gd _show_combat_sides:5842")
	var mine: StringName = player_actor.block_dir if guarding else (player_actor.fsm.dir if player_actor.fsm.is_attack() else player_ctrl.combat.pick_dir())
	zzt = LoadTrace.zz(zzt, "living_valley.gd _show_combat_sides:5843")
	var theirs := &""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _show_combat_sides:5844")
	var near := 5.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _show_combat_sides:5845")
	for row: Dictionary in rows:
		var foe: Variant = row.get("node", null)
		if String(row.get("state", "")) != "windup":
			continue
		if String(row.get("swing", "")) != "":           # the barrow's bones and goblins: no body of their own
			var gap := (row.get("feet", row.get("point", Vector3.INF)) as Vector3).distance_to(player_actor.global_position)
			if gap < near:
				near = gap
				theirs = CombatRules.guard_side(StringName(String(row["swing"])))
			continue
		if not (foe is RigActor) or not is_instance_valid(foe):
			continue
		var d := (foe as RigActor).global_position.distance_to(player_actor.global_position)
		if d < near and (foe as RigActor).fsm.is_attack():
			near = d
			theirs = CombatRules.guard_side((foe as RigActor).fsm.dir)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _show_combat_sides:5861")
	aim_hud.set_combat_sides(true, mine, guarding, theirs)


func _on_combat_hit(hit_info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	last_combat_hit = hit_info.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5866")
	BodyMarks.on_blow(self, hit_info)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5867")
	PlaceMagic.on_hit(self, hit_info)
	# cloud SK magic: the second and later bodies of one spell do not wear the staff again, and what burns on in a
	# body is no blow of the hero's: no wear, no freeze, no kick (a death by it is still his).
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5870")
	var sk_src := String(hit_info.get("source", "melee"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5871")
	if sk_src == SpellField.SRC_TICK:
		_deeds_presenter().on_combat_hit(hit_info)
		_hud_last_sig = ""
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5875")
	if valley_gear != null and String(hit_info.get("target_kind", "")) != "dummy" and sk_src != SpellField.SRC_SPREAD:
		valley_gear.on_blow_landed()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5877")
	_deeds_presenter().on_combat_hit(hit_info)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5878")
	if combat_feel != null:
		# P3: a melee blow's feel is applied by action_perform_melee_swing (it knows the swing); an arrow's or a
		# bolt's here. Either way the HUD line is the hooks' word, not a number.
		if String(hit_info.get("source", "melee")) != "melee":
			combat_feel.on_player_hit(hit_info, {"archetype": "spell_staff" if sk_src in ["spell_bolt", SpellField.SRC_SPREAD] else "recurve_bow",
				"dir": hit_info.get("hit_dir", Vector3.FORWARD)})
		_hud_last_sig = ""
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5886")
	if combat_feedback_vfx != null and is_instance_valid(combat_feedback_vfx) and player_actor != null:
		var h_at: Vector3 = hit_info.get("spark_pos", player_actor.global_position + Vector3(0.0, 1.2, 0.0))
		var h_src := "player:" + String(hit_info.get("target_id", ""))
		if bool(hit_info.get("guard_broken", false)):
			combat_feedback_vfx.spawn_guard_break(h_at, h_src)
		elif bool(hit_info.get("blocked", false)):
			combat_feedback_vfx.spawn_block_spark(h_at, _toward_camera(h_at), false, h_src)
		else:
			combat_feedback_vfx.spawn_hit(h_at, _toward_camera(h_at), String(hit_info.get("impact_material", "flesh")), h_src)
			for row_v: Variant in combat_encounters.get_lock_on_candidates(local_slot, false):
				if row_v is Dictionary and String((row_v as Dictionary).get("id", "")) == String(hit_info.get("target_id", "")):
					var tn: Variant = (row_v as Dictionary).get("node", null)
					if tn is Node:
						combat_feedback_vfx.flash_target(tn as Node)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5900")
	if hud != null:
		var tname := String(hit_info.get("target_name", ""))
		var hp_val := float(hit_info.get("hp", 0.0))
		var mhp_val := maxf(1.0, float(hit_info.get("max_hp", 100.0)))
		var dmg := float(hit_info.get("damage", 0.0))
		var armor_t := String(hit_info.get("armor_type", ""))
		var tag := "-%.0f%s" % [dmg, (" · " + armor_t.capitalize()) if armor_t != "" and armor_t != "none" else ""]
		if bool(hit_info.get("blocked", false)):
			tag = ScreenWords.w("valley.living.blocked", {"dmg": "%.0f" % [dmg]})
		elif bool(hit_info.get("guard_broken", false)):
			tag = ScreenWords.w("valley.living.guard_broken", {"dmg": "%.0f" % [dmg]})
		elif bool(hit_info.get("is_headshot", false)):
			tag = ScreenWords.w("valley.living.a_telling_blow", {"dmg": "%.0f" % [dmg]})
		hud.show_combat_target(tname, hp_val / mhp_val, tag, 3.2)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_combat_hit:5914")
	_hud_last_sig = ""


func _on_parry_triggered(parry_info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	last_parry_event = parry_info.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_parry_triggered:5919")
	var p_at: Vector3 = parry_info.get("spark_pos", player_actor.global_position + Vector3(0.0, 1.2, 0.0)) if player_actor != null else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_parry_triggered:5920")
	if combat_feedback_vfx != null and is_instance_valid(combat_feedback_vfx) and player_actor != null:
		combat_feedback_vfx.spawn_parry_spark(p_at, _toward_camera(p_at), String(parry_info.get("attacker_id", "enemy")))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_parry_triggered:5922")
	if player_ctrl != null and player_ctrl.vm != null and is_instance_valid(player_ctrl.vm):
		player_ctrl.vm.trigger_block_impact(1.4)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_parry_triggered:5924")
	if combat_feel != null:
		# P3: the perfect block. The longest freeze, a crisp kick and FOV punch, a ring, steel ringing, the
		# attacker's riposte opening and the word "Parried - strike now!".
		var pi := parry_info.duplicate()
		pi["result"] = "parry"
		combat_feel.on_enemy_blow(pi, p_at, "metal")
		_hud_last_sig = ""
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_parry_triggered:5932")
	_hitstop_t = clampf(float(parry_info.get("hit_stop_ms", 85)) / 1000.0, 0.045, 0.130)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_parry_triggered:5933")
	if player_actor != null and player_actor.fsm != null:
		player_actor.fsm.hitstop = _hitstop_t          # both sides freeze (spec 4.4 item 4)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_parry_triggered:5935")
	if audio_bridge != null and is_instance_valid(audio_bridge) and player_actor != null:
		var was_m := AudioServer.is_bus_mute(0)
		audio_bridge.on_combat_parry(player_actor.family, player_actor.global_position, local_slot, player_actor.actor_id)
		if was_m or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_parry_triggered:5940")
	if hud != null:
		hud.show_combat_target(String(parry_info.get("attacker_name", ScreenWords.w("valley.living.opponent"))), 1.0, ScreenWords.w("valley.living.parried"), 2.4)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_parry_triggered:5942")
	_hud_last_sig = ""


## A weapon has fallen: told by whose it was. The hero's own names the key that takes it up; a foe's (`source_id`) is only
## said to lie there, briefly (by the body the prompt says "Search").
func _on_loot_dropped(drop_info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if hud != null:
		var arch := String(drop_info.get("archetype", "weapon")).replace("_", " ").to_lower()
		var tier := String(drop_info.get("material_tier", "steel")).replace("_", " ").to_lower()
		if String(drop_info.get("source_id", "")) != "":
			hud.show_toast(ScreenWords.w("valley.living.lies_on_the_ground", {"tier": ScreenWords.w("valley.living.an") if tier.left(1) in ["a", "e", "i", "o", "u"] else "A", "tier2": tier, "arch": arch}), 2.0)
			return
		hud.show_toast(ScreenWords.w("valley.living.you_let_the_fall_press_to_take", {"tier": tier, "arch": arch, "preload": preload("res://ui/kit/ui_keycap.gd").action_text(&"interact", preload("res://ui/kit/ui_keycap.gd").pad_connected())}))


func _on_spar_completed(spar_info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var how := String(spar_info.get("result", "player_victory"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_spar_completed:5959")
	if how != "player_victory":
		_bout_lost = how == "hero_down"
		if hud != null:
			hud.show_toast({"hero_down": ScreenWords.w("valley.living.ser_aldric_steps_back_and"),
				"time": ScreenWords.w("valley.living.ser_aldric_lowers_his_blade"),
				"left": ScreenWords.w("valley.living.ser_aldric_lets_you_go_another")}.get(how, ""))
		_hud_last_sig = ""
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_spar_completed:5967")
	if player_actor != null and player_actor.vitals != null:
		player_actor.vitals.hp = player_actor.vitals.max_hp
		player_actor.vitals.stamina = player_actor.vitals.max_stamina
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_spar_completed:5970")
	if hud != null:
		hud.show_toast(ScreenWords.w("valley.living.ser_aldric_yields_with_a_salute"))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_spar_completed:5972")
	_hud_last_sig = ""


func _on_enemy_attack_resolved(event_info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	last_enemy_attack_event = event_info.duplicate(true)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:5977")
	CombatSysLiveBridge.report(combat_sys, local_slot, event_info)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:5978")
	var res := String(event_info.get("result", ""))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:5979")
	var at: Vector3 = event_info.get("spark_pos", event_info.get("hit_pos", Vector3.ZERO))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:5980")
	if at == Vector3.ZERO and player_actor != null:
		at = player_actor.global_position + Vector3(0.0, 1.2, 0.0)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:5982")
	var src := String(event_info.get("attacker_id", "enemy"))
	# The blow lands on the guard, on the attacker's side of the hero, not in the middle of his chest.
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:5984")
	if player_actor != null and combat_encounters != null and is_instance_valid(combat_encounters):
		for row_v: Variant in combat_encounters.get_lock_on_candidates(local_slot, false):
			if row_v is Dictionary and String((row_v as Dictionary).get("id", "")) == src and (row_v as Dictionary).has("pos"):
				var to_att: Vector3 = ((row_v as Dictionary)["pos"] as Vector3) - player_actor.global_position
				to_att.y = 0.0
				if to_att.length_squared() > 0.01:
					# Shoulder height and well out in front: lower or closer and the hero's own back hides it
					# from a camera behind him (seen in the first capture passes).
					var k_body := absf(player_actor.rig.scale.y) if player_actor.rig != null else 1.0
					# In first person the same spot would be at the eye: there it sits at guard height instead.
					var fp_view := player_ctrl != null and is_instance_valid(player_ctrl) and player_ctrl.first_person_picture()
					at = player_actor.global_position + Vector3(0.0, (1.05 if fp_view else 1.45) * k_body, 0.0) + to_att.normalized() * minf(to_att.length() * 0.5, 0.9)
					# P3 (lead review: block sparks over both heads): a blocked or parried blow sparks where it met,
					# on the shield or the blade, a hand in front of the guard: under the faces, never over them.
					if not fp_view and res in ["blocked", "guard_broken", "parry", "parried"]:
						at = _guard_contact_point(to_att.normalized(), at)
				break
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:6001")
	var vfx_ok := combat_feedback_vfx != null and is_instance_valid(combat_feedback_vfx)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:6002")
	if (res == "parried" or res == "parry") and _in_dungeon:
		# The barrow reports a parry only here (the valley also sends parry_triggered).
		var pinfo := event_info.duplicate()
		pinfo["spark_pos"] = at
		_on_parry_triggered(pinfo)
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:6008")
	var feel_on := combat_feel != null
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:6009")
	if feel_on and res in ["blocked", "guard_broken", "hit"]:
		var dodged0 := res == "hit" and player_actor != null and player_actor.fsm != null and player_actor.fsm.invulnerable()
		if not dodged0 and _downed_t < 0.0 and _revive_grace_t <= 0.0:
			var sh := weapon_loadout != null and bool(weapon_loadout.get_active_loadout().get("has_shield", false))
			combat_feel.on_enemy_blow(event_info, at, "wood" if sh else "metal")
	zzt = LoadTrace.zz(zzt, "living_valley.gd _on_enemy_attack_resolved:6014")
	if res == "blocked" or res == "guard_broken":
		var has_shield := weapon_loadout != null and bool(weapon_loadout.get_active_loadout().get("has_shield", false))
		# receive_hit has already charged the guard its stamina and staggered a broken one.
		if not feel_on:
			_hitstop_t = clampf(float(event_info.get("hit_stop_ms", 45)) / 1000.0, 0.02, 0.10)
			if player_actor != null and player_actor.fsm != null:
				player_actor.fsm.hitstop = _hitstop_t
		if vfx_ok:
			if res == "guard_broken":
				combat_feedback_vfx.spawn_guard_break(at, src)
			else:
				# Up and toward a camera behind the hero; in first person up and away, never into the eye.
				var spark_n := _toward_camera(at) * (-0.6 if (player_ctrl != null and is_instance_valid(player_ctrl) and player_ctrl.first_person_picture()) else 0.6)
				combat_feedback_vfx.spawn_block_spark(at, (spark_n + Vector3.UP).normalized(), has_shield, src)
		if player_ctrl != null and is_instance_valid(player_ctrl):
			if not feel_on:
				player_ctrl.add_shake(0.30 if res == "guard_broken" else 0.12)
			if player_ctrl.vm != null and is_instance_valid(player_ctrl.vm):
				player_ctrl.vm.trigger_block_impact(1.6 if res == "guard_broken" else 0.9)
		if not feel_on and audio_bridge != null and is_instance_valid(audio_bridge) and player_actor != null:
			var was_m := AudioServer.is_bus_mute(0)
			audio_bridge.on_combat_block("timber" if has_shield else "metal", player_actor.global_position, res == "guard_broken", local_slot, player_actor.actor_id)
			if was_m or DisplayServer.get_name() == "headless":
				AudioServer.set_bus_mute(0, true)
	elif res == "hit":
		var dodged := player_actor != null and player_actor.fsm != null and player_actor.fsm.invulnerable()
		if not dodged and _downed_t < 0.0 and _revive_grace_t <= 0.0:
			if feel_on:
				if vfx_ok and player_actor != null:
					combat_feedback_vfx.flash_target(player_actor.rig)
				return
			if player_ctrl != null and is_instance_valid(player_ctrl):
				player_ctrl.add_shake(clampf(float(event_info.get("damage_applied", 0.0)) / 40.0, 0.12, 0.45))
			if vfx_ok:
				combat_feedback_vfx.spawn_hit(at, _toward_camera(at), "flesh", src)
				if player_actor != null:
					combat_feedback_vfx.flash_target(player_actor.rig)
			if audio_bridge != null and is_instance_valid(audio_bridge) and player_actor != null:
				var was_m2 := AudioServer.is_bus_mute(0)
				audio_bridge.on_combat_hit("leather", at, local_slot)
				if was_m2 or DisplayServer.get_name() == "headless":
					AudioServer.set_bus_mute(0, true)


func _sync_district_banner(force: bool = false) -> bool:
	var zzt := Time.get_ticks_usec()
	if world == null or hud == null or player_actor == null or not is_instance_valid(player_actor):
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_district_banner:6061")
	var dist_name := dungeon_place_name() if _in_dungeon else world.get_district_at(player_actor.global_position, _last_district_name)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_district_banner:6062")
	if AwayTown.is_away(session):   # cloud Y: the same ground, another town's name on it
		dist_name = dist_name.replace(ValleyMap.HOME_NAME, session.settlement_name())
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_district_banner:6064")
	if not force and dist_name == _last_district_name:
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_district_banner:6066")
	_last_district_name = dist_name
	zzt = LoadTrace.zz(zzt, "living_valley.gd _sync_district_banner:6067")
	return hud.notify_district_change(dist_name, session.chronicle if session != null else null, _in_dungeon)


func _compute_hud_dirty_signature() -> String:
	var zzt := Time.get_ticks_usec()
	var hp_i := 100
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6072")
	var st_i := 100
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6073")
	var sp_b := 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6074")
	var atk_b := 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6075")
	if player_actor != null and is_instance_valid(player_actor):
		if player_actor.vitals != null:
			hp_i = int(roundf(player_actor.vitals.hp))
			st_i = int(roundf(player_actor.vitals.stamina))
		sp_b = 1 if player_actor.sprint else 0
		if player_actor.fsm != null and player_actor.fsm.is_attack():
			atk_b = 1
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6082")
	var w_slot := weapon_loadout.get_active_slot() if weapon_loadout != null else 1
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6083")
	var w_arch := String(weapon_loadout.get_active_loadout().get("archetype", "")) if weapon_loadout != null else ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6084")
	var w_tier := String(weapon_loadout.get_active_loadout().get("material_tier", "")) if weapon_loadout != null else ""
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6085")
	var in_c := 1 if (atk_b == 1 or (combat_encounters != null and combat_encounters.is_player_in_combat(local_slot))) else 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6086")
	var sst: Dictionary = session.swim.state_of(local_slot) if (session != null and session.swim != null) else {}
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6087")
	var br_i := int(roundf(float(sst.get("breath", 100.0))))
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6088")
	var wat_b := 1 if bool(sst.get("in_water", false)) else 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6089")
	var sid := session.active_settlement_id if session != null else 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _compute_hud_dirty_signature:6090")
	return "%d|%d|%d|%d|%d|%d|%s|%s|%s|%s|%d|%d|%s" % [
		hp_i, st_i, br_i, sp_b, in_c, wat_b,
		_last_district_name, current_camera_label(),
		w_arch, w_tier, w_slot, sid, "1" if _in_dungeon else "0",
	]


func _refresh_hud_if_dirty() -> bool:
	var zzt := Time.get_ticks_usec()
	if hud == null or session == null:
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _refresh_hud_if_dirty:6100")
	var sig := _compute_hud_dirty_signature()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _refresh_hud_if_dirty:6101")
	if sig == _hud_last_sig:
		_hud_skipped_refreshes += 1
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd _refresh_hud_if_dirty:6104")
	_hud_last_sig = sig
	zzt = LoadTrace.zz(zzt, "living_valley.gd _refresh_hud_if_dirty:6105")
	hud.refresh(session, world, current_camera_label(), _in_dungeon)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _refresh_hud_if_dirty:6106")
	return true


func get_total_draw_call_estimate() -> int:
	var zzt := Time.get_ticks_usec()
	var total := 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd get_total_draw_call_estimate:6111")
	var stack: Array[Node] = [self]
	zzt = LoadTrace.zz(zzt, "living_valley.gd get_total_draw_call_estimate:6112")
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is Node3D and not (cur as Node3D).visible:
			continue
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				total += mi.mesh.get_surface_count()
		elif cur is MultiMeshInstance3D:
			var mmi := cur as MultiMeshInstance3D
			if mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.instance_count > 0:
				total += mmi.multimesh.mesh.get_surface_count()
		for ch in cur.get_children():
			stack.append(ch)
	zzt = LoadTrace.zz(zzt, "living_valley.gd get_total_draw_call_estimate:6126")
	return total


# ================================================================== Automated `--test-sweep` Tour

func _run_test_sweep() -> void:
	var zzt := Time.get_ticks_usec()
	for _s in 6:
		await get_tree().physics_frame

	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6135")
	var waypoints: Array[Dictionary] = [
		{name = "green_centre", pos = world.world_pos(Vector3(world.anchors.green_centre))},
		{name = "market_board", pos = world.world_pos(Vector3(world.anchors.market_board))},
		{name = "tavern_door", pos = world.world_pos(Vector3(world.anchors.tavern_door))},
		{name = "granary_yard", pos = world.world_pos(Vector3(world.anchors.granary_yard))},
		{name = "caravan_road", pos = ValleyGround.on_ground(world, Vector3i(484, 0, 384))},
		{name = "east_lane_south", pos = ValleyGround.on_ground(world, Vector3i(484, 0, 664))},
		{name = "dungeon_portal", pos = world.world_pos(Vector3(world.anchors.dungeon_portal))},
	]

	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6145")
	var total_frames := _sweep_seconds * 60
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6146")
	var hard_cap_frames := maxi(total_frames, SWEEP_HARD_CAP_SECONDS * 60)
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6147")
	var falls := 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6148")
	var uncovered := 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6149")
	var nan_pos := 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6150")
	var wp_i := 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6151")
	var visited: Array[String] = []
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6152")
	var space := world.get_world_3d().direct_space_state
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6153")
	var dist_m := 0.0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6154")
	var prev_pos := player_actor.global_position

	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6156")
	var f := 0
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6157")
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

	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6188")
	var pass_ok := falls == 0 and world.respawns == 0 and uncovered == 0 and nan_pos == 0 and visited.size() == waypoints.size()
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6189")
	print("VALLEY_SWEEP %s deed=%s visited=%d/%d dist_m=%.1f falls=%d respawns=%d uncovered=%d nan=%d frames=%d hash=%s" % [
		"PASS" if pass_ok else "FAIL", _sweep_deed, visited.size(), waypoints.size(), dist_m,
		falls, world.respawns, uncovered, nan_pos, f, String(session.chronicle.call(&"state_hash")).substr(0, 12),
	])
	zzt = LoadTrace.zz(zzt, "living_valley.gd _run_test_sweep:6193")
	get_tree().quit(0 if pass_ok else 1)


# ------------------------------------------------------------------------------
# UI layout probe hooks (game/tests/overhaul_checks/ui_layout_probe.gd)
# ------------------------------------------------------------------------------

## Screens the layout probe may open by name besides the hub pages.
func overhaul_probe_screens() -> PackedStringArray:
	var zzt := Time.get_ticks_usec()
	return PackedStringArray(["codex", "atlas", "notice_board", "station", "road_encounter", "wilderness_site", "waystone", "talk"])


func overhaul_probe_open(screen_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null:
		return false
	zzt = LoadTrace.zz(zzt, "living_valley.gd overhaul_probe_open:6208")
	match screen_id:
		"codex":
			return bool(hud_orchestrator.open_codex().get("ok", false))
		"atlas":
			return bool(hud_orchestrator.open_atlas().get("ok", false))
		"notice_board":
			return bool(hud_orchestrator.open_notice_board().get("ok", false))
		"station":
			var st := activity_stations.list_stations() if activity_stations != null else []
			return not st.is_empty() and bool(action_open_activity_station(String(st[0].get("id", ""))).get("ok", false))
		"road_encounter":
			var en := road_encounters.list_encounters() if road_encounters != null else []
			return not en.is_empty() and bool(action_open_road_encounter(String(en[0].get("id", ""))).get("ok", false))
		"wilderness_site":
			var ws := wilderness_sites.list_sites() if wilderness_sites != null else []
			return not ws.is_empty() and bool(action_open_wilderness_site(String(ws[0].get("id", ""))).get("ok", false))
		"waystone":
			var wl := pillar_hub.list_waystones() if pillar_hub != null else []
			return not wl.is_empty() and bool(action_interact_waystone(String(wl[0].get("id", "")), false).get("ok", false))
		"talk":
			return not ValleyTalk.of(self).talk_to(session.deeds.person_by_key("marta_quillfeather")).is_empty()
	zzt = LoadTrace.zz(zzt, "living_valley.gd overhaul_probe_open:6229")
	return false


func overhaul_probe_close(screen_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if hud_orchestrator == null:
		return
	zzt = LoadTrace.zz(zzt, "living_valley.gd overhaul_probe_close:6235")
	match screen_id:
		"codex":
			hud_orchestrator.close_codex()
		"atlas":
			hud_orchestrator.close_atlas()
		"notice_board":
			hud_orchestrator.close_notice_board()
		"station":
			action_close_activity_station(false)
		"road_encounter":
			action_close_road_encounter(false)
		"wilderness_site":
			action_close_wilderness_site(false)
		"waystone":
			if pillar_hub != null:
				pillar_hub.close_card()
		"talk":
			ValleyTalk.of(self).close()
	zzt = LoadTrace.zz(zzt, "living_valley.gd overhaul_probe_close:6253")
	sync_modal_input_state(true)
