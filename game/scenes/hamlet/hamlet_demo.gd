class_name HamletDemo
extends Node3D
## Playable M3 Integrated Hamlet entry scene in game/ (`res://scenes/hamlet/hamlet_demo.tscn`).
## Stamps a Chronicle settlement (default Belorgard) via GrammarAdapter, builds full HamletWorld collision,
## visuals, warm interior/exterior lighting & atmosphere, spawns ALL Chronicle residents as physical
## HamletNpcActors (collision capsules, seated benches, road-following daily schedules, SCALE.md §10 N1
## make-way), and attaches a multiplayer-ready RigActor + PlayerController (slot 0, zero player singletons).
##
## Hotkeys: WASD move, Mouse look, Shift sprint, Space jump, C crouch, V 1st/3rd person,
##          E talk / use, F1 controls help, Esc pause menu. With `--dev-shortcuts` (debug builds) only: T cycle
##          time-of-day, F5 toggle Control vs Year-20 Fire history, H the developer status line.
##
## CLI flags (after `--`):
##   --test-sweep          Deterministic live-player tour + frame-time & safety audit (exit 0 PASS / 1 FAIL).
##   seed=<int>            Chronicle world seed (default 1).
##   ignite=<int>          Fire ignition year (-1 = CTL no fire, 20 = Year-20 Fire; default -1).
##   seconds=<int>         Sweep duration in sim seconds at 60 Hz (default 45).
##   settlement=<int>      Chronicle settlement serial (default 4 = Belorgard on seed 1).
##   shot=<path>           Windowed screenshot mode: settle, save viewport PNG to <path>, and quit(0).
##   day_t=<float>         Optional starting day fraction in [0, 1) (default 0.22).
##   view=fp|tp            Optional starting camera view (default fp).
##   nodata / legacy       Negative-control test flags (missing data / partial collision).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ProcessPriorityT := preload("res://core/process_priority.gd")
const PauseMenuT := preload("res://scenes/hamlet/hamlet_pause_menu.gd")
const PrefsT := preload("res://scenes/inn/player_prefs.gd")
const WorldHudT := preload("res://ui/world_hud_orchestrator.gd")
const SoundBankT := preload("res://audio/sound_bank.gd")
const AudioBridgeT := preload("res://audio/world_audio_bridge.gd")
const CaptionStripT := preload("res://audio/caption_strip.gd")
const HamletShadowCastersT := preload("res://world/hamlet/hamlet_shadow_casters.gd")
const ActivityStationsT := preload("res://scenes/hamlet/hamlet_activity_stations.gd")
const LivingEventsT := preload("res://scenes/hamlet/hamlet_living_events.gd")
const PlayerHudT := preload("res://ui/hud/scene_player_hud.gd")
const HeroArmsT := preload("res://scenes/hamlet/hamlet_hero_arms.gd")
const _DevGate := preload("res://core/dev_gate.gd")
const DEV_SHORTCUT_ARG := "--dev-shortcuts"
## Lane scenes: what the interact key does at each station and fair event, in the player's words.
const PROMPT_WORDS := {
	"hamlet_notice_board": "hamlet.demo.read_the_notice_board",
	"hamlet_blacksmith_anvil": "hamlet.demo.work_at_the_smithy_anvil",
	"hamlet_market_stall": "hamlet.demo.trade_at_the_market_stall",
	"hamlet_wayfarer_hearth": "hamlet.demo.warm_yourself_at_the_wayfarers",
	"village_crier": "hamlet.demo.hear_the_town_crier",
	"archery_butts": "hamlet.demo.shoot_at_the_fair_butts",
}
const HAMLET_REQUIRED_DATA := [
	"cultures/",
	"biomes/",
	"config/presets/old_empire.json",
	"cultures/_shared.json",
	"cultures/hearthfolk.json",
	"biomes/pine_upland.json",
]

const DAY_PRESETS := [0.05, 0.22, 0.35, 0.72]
const DAY_LABELS := ["Morning Home", "Morning Commute", "Work Hours", "Market Green"]  # l10n: ok (ids of the hours of the day)

@export var ignite_year := -1
@export var start_day_t := 0.22
@export var live_clock := true
@export var build_visual_meshes := true
@export var hamlet_seed := 1
@export var hamlet_settlement := 4
@export var hamlet_preset := "old_empire"
@export var hamlet_years := 40
var hamlet_overrides: Dictionary = {}   # c-config: the journey's world overrides (launcher / apply_session_config)

var world: HamletWorld
var hamlet: Dictionary = {}
var residents_info: Dictionary = {}
var nav_info: Dictionary = {}
var schedule_info: Dictionary = {}
var player_actor: RigActor
var player_ctrl: PlayerController
var local_slot := 0
var prefs_store: ClientPrefsStore
var input_binder: InputBinder
var npc_actors: Array[HamletNpcActor] = []
var settlement_name := "Belorgard"   # the Chronicle site's name: world id, save keys, the people key
## What the player reads: the travel network's hamlet name (RealmTravelSignpost.HAMLET_PLACE_NAME), or the stamped
## site's own name when a settlement was chosen explicitly (settlement=<n>).
var place_name := RealmTravelSignpost.HAMLET_PLACE_NAME
var pause_menu: CanvasLayer
var data_error_modal: CanvasLayer
var sound_bank: SoundBank
var audio_bridge: WorldAudioBridge
var caption_layer: CanvasLayer
var caption_strip: CaptionStrip
var world_hud: WorldHudOrchestrator
var hamlet_stations: HamletActivityStations
var hamlet_events: HamletLivingEvents
var notice_feed: NoticeFeed
var game_session: GameSession
## Lane scenes: the valley's sky, sun, fog and day clock (one per world scene), fed by the hamlet's own weather.
var atmosphere_rig: AtmosphereRig = null
var weather_sim: WeatherClimateSim = null
var quest_log: PlayerQuestLog
var item_ledger: ItemLedger
var crafting_data: CraftingData
var swim_controller: SwimController
var needs_sim: NeedsSim
var water_field: SwimController.WaterField
var site_data: Dictionary = {}
var active_biome_id := "pine_upland"
var active_culture_id := "hearthfolk"
var saves_root := AutosaveManager.DEFAULT_SAVES_ROOT

var _mat: StandardMaterial3D
var _glow: StandardMaterial3D
var _npc_mat: ShaderMaterial
var _npc_glow: ShaderMaterial
var _style: RigStyle
var _npc_root: Node3D
var _hud_layer: CanvasLayer
var hero_loadout: WeaponLoadoutController    # what the hero carries here, shown in the HUD's weapon sockets
var player_hud: PlayerHudT           # lane scenes: the player's HUD (ui/hud/scene_player_hud.gd)
var _dev_shortcuts := false
var _prompt_accum := 0.0
## What the interact key means (the thing looked at; InteractPick), this slot's own memory of its last choice.
var _interact_pick := InteractPick.new()
var _hud_panel: PanelContainer
var _hud_title: Label
var _hud_stats: Label
var _hud_hints: Label
var _loading_layer: CanvasLayer
var _loading_title: Label
var _loading_sub: Label
var _preset_idx := 1
var _day_t := 0.22
var _ready_done := false
var _rebuilding := false
var _hud_refresh_accum := 0.0
var _last_calendar_tick := -1
var _torn_down := false

var _sweep_mode := false
var _check_boot := false
var _sweep_seconds := 45
var _shot_path := ""
var _initial_view := &"fp"
var _settlement_explicit := false
var _control_nodata := false
var _control_legacy := false


func is_automated_mode() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_automated_mode_q44()
	ValleyLife.QE("hamlet_demo.is_automated_mode", _qt)
	return _qr


func is_automated_mode_q44() -> bool:
	return _sweep_mode or _check_boot or _shot_path != ""


func is_rebuilding() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_rebuilding_q44()
	ValleyLife.QE("hamlet_demo.is_rebuilding", _qt)
	return _qr


func is_rebuilding_q44() -> bool:
	return _rebuilding


func current_day_label() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = current_day_label_q44()
	ValleyLife.QE("hamlet_demo.current_day_label", _qt)
	return _qr


func current_day_label_q44() -> String:
	return "%s (%.2f)" % [_day_phase_name(_day_t), _day_t]


func current_camera_label() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = current_camera_label_q44()
	ValleyLife.QE("hamlet_demo.current_camera_label", _qt)
	return _qr


func current_camera_label_q44() -> String:
	if player_ctrl != null and player_ctrl.view == &"tp":
		return ScreenWords.w("hamlet.demo.n_3rd_person")
	return ScreenWords.w("hamlet.demo.n_1st_person")


static func _day_phase_name(t: float) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _day_phase_name_q44(t)
	ValleyLife.QE("hamlet_demo._day_phase_name", _qt)
	return _qr


static func _day_phase_name_q44(t: float) -> String:
	var f := fposmod(t, 1.0)
	if f < 0.14 or f >= 0.90:
		return "Morning Home"  # l10n: ok (ids of the hours of the day)
	if f < 0.28:
		return "Morning Commute"  # l10n: ok (ids of the hours of the day)
	if f < 0.56:
		return "Work Hours"  # l10n: ok (ids of the hours of the day)
	return "Market Green"  # l10n: ok (ids of the hours of the day)


func _parse_cli_args(args: PackedStringArray) -> void:
	var _qt := ValleyLife.QB()
	_parse_cli_args_q44(args)
	ValleyLife.QE("hamlet_demo._parse_cli_args", _qt)


func _parse_cli_args_q44(args: PackedStringArray) -> void:
	for raw: String in args:
		var a := raw.strip_edges()
		if a == "--test-sweep" or a == "test-sweep":
			_sweep_mode = true
		elif a == "--check-boot" or a == "check-boot":
			_check_boot = true
		elif a == "nodata" or a == "--nodata":
			_control_nodata = true
		elif a == "legacy" or a == "--legacy":
			_control_legacy = true
		elif a.begins_with("seed=") or a.begins_with("--seed="):
			hamlet_seed = int(a.get_slice("=", 1))
		elif a.begins_with("ignite=") or a.begins_with("--ignite="):
			ignite_year = int(a.get_slice("=", 1))
		elif a.begins_with("seconds=") or a.begins_with("--seconds="):
			_sweep_seconds = maxi(5, int(a.get_slice("=", 1)))
		elif a.begins_with("settlement=") or a.begins_with("--settlement="):
			hamlet_settlement = int(a.get_slice("=", 1))
			_settlement_explicit = true
		elif a.begins_with("shot=") or a.begins_with("--shot="):
			_shot_path = a.substr(a.find("=") + 1).strip_edges()
		elif a.begins_with("day_t=") or a.begins_with("--day_t="):
			start_day_t = float(a.get_slice("=", 1))
		elif a.begins_with("view=") or a.begins_with("--view="):
			var v := a.get_slice("=", 1).strip_edges().to_lower()
			_initial_view = &"tp" if v == "tp" else &"fp"


func _check_startup_prereqs() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _check_startup_prereqs_q44()
	ValleyLife.QE("hamlet_demo._check_startup_prereqs", _qt)
	return _qr


func _check_startup_prereqs_q44() -> String:
	if _control_nodata:
		DataRoot.reset(OS.get_executable_path().get_base_dir().path_join("__missing_data__"))
	var data_err := DataRoot.missing_error(HAMLET_REQUIRED_DATA)
	if data_err != "":
		return data_err
	if not ClassDB.class_exists("Chronicle"):
		return "REALM Hamlet: Chronicle GDExtension failed to load (missing bin/chronicle.windows.template_debug.x86_64.dll)."
	if not ClassDB.class_exists("VoxelVolume"):
		return "REALM Hamlet: RealmVoxel GDExtension failed to load (missing bin/realm_voxel.windows.template_debug.x86_64.dll)."
	if not ClassDB.class_exists("VoxelNav"):
		return ScreenWords.w("hamlet.demo.realm_hamlet_voxelnav_class")
	return ""


func _fail_fast(msg: String, exit_code := 2) -> void:
	var _qt := ValleyLife.QB()
	_fail_fast_q44(msg, exit_code)
	ValleyLife.QE("hamlet_demo._fail_fast", _qt)


func _fail_fast_q44(msg: String, exit_code := 2) -> void:
	printerr(msg)
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)
	if DisplayServer.get_name() == "headless" or is_automated_mode():
		get_tree().quit(exit_code)
		return
	MouseCaptureOwner.gameplay(self, false)
	_show_error_modal(ScreenWords.w("hamlet.demo.missing_game_data"), msg, exit_code)


func _show_error_modal(title_txt: String, msg: String, exit_code := 2) -> void:
	var _qt := ValleyLife.QB()
	_show_error_modal_q44(title_txt, msg, exit_code)
	ValleyLife.QE("hamlet_demo._show_error_modal", _qt)


func _show_error_modal_q44(title_txt: String, msg: String, exit_code := 2) -> void:
	if data_error_modal != null:
		data_error_modal.queue_free()
	data_error_modal = CanvasLayer.new()
	data_error_modal.name = "StartupErrorModal"
	data_error_modal.layer = 60
	data_error_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(data_error_modal)

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.045, 0.04, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	data_error_modal.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	data_error_modal.add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.07, 0.98)
	sb.border_color = Color(0.84, 0.42, 0.32, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var t := Label.new()
	t.text = title_txt
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color(0.98, 0.72, 0.54))
	v.add_child(t)

	var body := Label.new()
	body.text = msg
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(500, 0)
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86))
	v.add_child(body)

	var btn := Button.new()
	btn.text = ScreenWords.w("hamlet.demo.quit_to_desktop")
	btn.custom_minimum_size = Vector2(200, 40)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 16)
	btn.pressed.connect(func() -> void: get_tree().quit(exit_code))
	v.add_child(btn)
	btn.grab_focus()


func _ready() -> void:
	var _qt := ValleyLife.QB()
	_ready_q44()
	ValleyLife.QE("hamlet_demo._ready", _qt)


func _ready_q44() -> void:
	var args := OS.get_cmdline_user_args()
	_parse_cli_args(args)
	_dev_shortcuts = _DevGate.dev_tools_enabled() and (args.has(DEV_SHORTCUT_ARG) or OS.get_cmdline_args().has(DEV_SHORTCUT_ARG))

	var prereq_err := _check_startup_prereqs()
	if prereq_err != "":
		_fail_fast(prereq_err, 2)
		return

	if _check_boot:
		var ch: Object = ClassDB.instantiate("Chronicle")
		var vol := VoxelVolume.new()
		var nav := VoxelNav.new()
		var ok_boot := ch != null and vol != null and nav != null
		print("HAMLET_BOOT_CHECK %s data=%s chronicle=%s voxel=%s nav=%s" % [
			"PASS" if ok_boot else "FAIL", DataRoot.dir(),
			"ok" if ch != null else "missing",
			"ok" if vol != null else "missing",
			"ok" if nav != null else "missing",
		])
		get_tree().quit(0 if ok_boot else 1)
		return

	ProcessPriorityT.raise(args)
	if _sweep_mode:
		AudioServer.set_bus_mute(0, true)
		if DisplayServer.get_name() == "headless":
			build_visual_meshes = false
	elif _shot_path != "":
		AudioServer.set_bus_mute(0, true)
		build_visual_meshes = true

	_day_t = fposmod(start_day_t, 1.0)
	_sync_preset_index()
	prefs_store = ClientPrefsStore.new(true)
	input_binder = InputBinder.new(true)
	if is_automated_mode():
		input_binder.register_defaults_to_input_map()
	else:
		prefs_store.load_slot(local_slot)
		input_binder.load_slot(local_slot)
		input_binder.sync_from_client_prefs(local_slot, prefs_store)
		input_binder.apply_slot_to_input_map(local_slot)
		PrefsT.apply_audio_buses(prefs_store, local_slot)
	_ensure_screen_actions()
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.96
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_npc_mat = ShaderMaterial.new()
	_npc_mat.shader = load("res://shaders/voxel.gdshader")
	_npc_mat.set_shader_parameter(&"conditions", 0.0)
	_npc_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	_npc_glow = ShaderMaterial.new()
	_npc_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_style = load("res://rig/styles/default.tres")

	_setup_audio_stack()
	_setup_hud()
	_setup_loading_banner()
	_setup_pause_menu()
	_setup_world_hud()

	var ok := load_history(ignite_year)
	if not ok:
		_fail_fast(ScreenWords.w("hamlet.demo.realm_hamlet_failed_to_stamp", {"hamlet_settlement": int(hamlet_settlement), "hamlet_seed": int(hamlet_seed), "ignite_year": int(ignite_year)}), 1)
		return

	if _initial_view == &"tp" and player_ctrl != null:
		player_ctrl.set_view(&"tp")
		_update_hud()

	_ready_done = true
	if _sweep_mode:
		_run_test_sweep.call_deferred()
	elif _shot_path != "":
		_run_shot_capture.call_deferred()
	elif DisplayServer.get_name() != "headless":
		MouseCaptureOwner.gameplay(self, true)


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q44()
	ValleyLife.QE("hamlet_demo._exit_tree", _qt)


func _exit_tree_q44() -> void:
	prepare_for_teardown()


func prepare_for_teardown() -> void:
	var _qt := ValleyLife.QB()
	prepare_for_teardown_q44()
	ValleyLife.QE("hamlet_demo.prepare_for_teardown", _qt)


func prepare_for_teardown_q44() -> void:
	if _torn_down:
		return
	_torn_down = true
	if atmosphere_rig != null and is_instance_valid(atmosphere_rig):
		atmosphere_rig.teardown()
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.detach_all()
	if caption_strip != null and is_instance_valid(caption_strip):
		caption_strip.unbind()
		caption_strip.clear_captions()
	if sound_bank != null and is_instance_valid(sound_bank):
		sound_bank.set_ambience(&"", 0.0)
		sound_bank.set_music(&"", 0.0)
		sound_bank.unbridge_all_material_audio()
	if is_instance_valid(player_actor):
		player_actor.set_swim_controller(null)
	if hamlet_events != null and is_instance_valid(hamlet_events):
		if world_hud != null and is_instance_valid(world_hud) and hamlet_events.get_prompt_panel() != null:
			world_hud.unregister_hud_prompt(hamlet_events.get_prompt_panel())
		hamlet_events.prepare_for_teardown()
		if hamlet_events.get_parent() != null:
			hamlet_events.get_parent().remove_child(hamlet_events)
		hamlet_events.free()
	hamlet_events = null
	if hamlet_stations != null and is_instance_valid(hamlet_stations):
		if world_hud != null and is_instance_valid(world_hud) and hamlet_stations.get_prompt_panel() != null:
			world_hud.unregister_hud_prompt(hamlet_stations.get_prompt_panel())
		hamlet_stations.teardown()
		if hamlet_stations.get_parent() != null:
			hamlet_stations.get_parent().remove_child(hamlet_stations)
		hamlet_stations.free()
	hamlet_stations = null
	if world_hud != null and is_instance_valid(world_hud):
		world_hud.close_screens()
		world_hud.set_dev_console_open(false)
		if _hud_panel != null and is_instance_valid(_hud_panel):
			world_hud.unregister_hud_prompt(_hud_panel)
	if world != null and is_instance_valid(world) and world.stream != null:
		world.stream.finish()


## Lane N (spec P121): a traveller by the signpost's road comes at `road_minute` of the day (RealmLauncher): Halungard's
## sky and its people stand at that hour, its card shows the sky's, and the time he spends here goes home with him.
var road_minute := -1
## Lane N (docs/cloud/n/reach/second_plot.md): what a traveller from the valley brings for his land here, and the place of it.
var upland_ctx: Dictionary = {}
var upland_place: ValleyUplandPlace = null
var _road_run0 := -1.0                # the sky's run minutes when the place stood ready: its building is no time of his


## Minutes gone by here, by the sky (RealmLauncher asks every place this as he leaves it).
func interior_elapsed_minutes() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = interior_elapsed_minutes_q44()
	ValleyLife.QE("hamlet_demo.interior_elapsed_minutes", _qt)
	return _qr


func interior_elapsed_minutes_q44() -> int:
	return maxi(0, floori(atmosphere_rig.get_run_minutes() - _road_run0)) if _road_run0 >= 0.0 and atmosphere_rig != null and is_instance_valid(atmosphere_rig) else 0


## His land here as he leaves it (RealmLauncher asks on the road out).
func upland_out() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = upland_out_q44()
	ValleyLife.QE("hamlet_demo.upland_out", _qt)
	return _qr


func upland_out_q44() -> Dictionary:
	return upland_place.out() if upland_place != null and is_instance_valid(upland_place) else upland_ctx


## The tick the calendar shows: a traveller's by the sky he stands under, else the residents' own round.
func _shown_tick() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _shown_tick_q44()
	ValleyLife.QE("hamlet_demo._shown_tick", _qt)
	return _qr


func _shown_tick_q44() -> int:
	var t := _compute_hamlet_tick()
	if road_minute < 0 or atmosphere_rig == null or not is_instance_valid(atmosphere_rig):
		return t
	return (t / 1440) * 1440 + posmod(road_minute + interior_elapsed_minutes(), 1440)


func apply_session_config(cfg: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	apply_session_config_q44(cfg)
	ValleyLife.QE("hamlet_demo.apply_session_config", _qt)


func apply_session_config_q44(cfg: Dictionary) -> void:
	road_minute = int(cfg.get("road_minute", -1))
	upland_ctx = (cfg["upland"] as Dictionary).duplicate(true) if cfg.get("upland") is Dictionary else {}
	if road_minute >= 0:
		start_day_t = float(road_minute) / 1440.0
	if cfg.get("overrides") is Dictionary:
		hamlet_overrides = (cfg["overrides"] as Dictionary).duplicate(true)
	if cfg.has("saves_root") and String(cfg["saves_root"]).strip_edges() != "":
		saves_root = String(cfg["saves_root"]).strip_edges()


func _is_automated_test_run() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _is_automated_test_run_q44()
	ValleyLife.QE("hamlet_demo._is_automated_test_run", _qt)
	return _qr


func _is_automated_test_run_q44() -> bool:
	if DisplayServer.get_name() == "headless" or is_automated_mode():
		return true
	var cmd_args := OS.get_cmdline_args()
	return "--script" in cmd_args or "-s" in cmd_args


static func _ensure_screen_actions() -> void:
	var _qt := ValleyLife.QB()
	_ensure_screen_actions_q44()
	ValleyLife.QE("hamlet_demo._ensure_screen_actions", _qt)


static func _ensure_screen_actions_q44() -> void:
	PlayerController._ensure_actions()      # keys come from data/input/actions.json, nowhere else


func _setup_audio_stack() -> void:
	var _qt := ValleyLife.QB()
	_setup_audio_stack_q44()
	ValleyLife.QE("hamlet_demo._setup_audio_stack", _qt)


func _setup_audio_stack_q44() -> void:
	var was_muted := AudioServer.is_bus_mute(0)
	sound_bank = SoundBankT.new()
	sound_bank.name = "SoundBank"
	add_child(sound_bank)
	sound_bank.setup()
	audio_bridge = AudioBridgeT.new()
	audio_bridge.name = "WorldAudioBridge"
	add_child(audio_bridge)
	audio_bridge.setup(sound_bank, prefs_store, local_slot, hamlet_seed)

	caption_layer = CanvasLayer.new()
	caption_layer.name = "CaptionLayer"
	caption_layer.layer = 18
	add_child(caption_layer)
	caption_strip = CaptionStripT.new()
	caption_strip.name = "CaptionStrip"
	caption_strip.player_slot = local_slot
	caption_strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption_layer.add_child(caption_strip)
	audio_bridge.attach_caption_strip(caption_strip, local_slot)

	if was_muted or DisplayServer.get_name() == "headless" or is_automated_mode():
		AudioServer.set_bus_mute(0, true)


func _setup_world_hud() -> void:
	var _qt := ValleyLife.QB()
	_setup_world_hud_q44()
	ValleyLife.QE("hamlet_demo._setup_world_hud", _qt)


func _setup_world_hud_q44() -> void:
	world_hud = WorldHudT.new()
	world_hud.name = "WorldHudOrchestrator"
	world_hud.player_slot = local_slot
	world_hud.manage_mouse_mode = DisplayServer.get_name() != "headless" and not is_automated_mode()
	add_child(world_hud)
	if pause_menu != null:
		world_hud.connect_pause_menu(pause_menu)
	if _hud_panel != null:
		world_hud.register_hud_prompt(_hud_panel)
	world_hud.modal_state_changed.connect(_on_world_hud_modal_state_changed)
	if world_hud.onboarding_overlay != null:
		world_hud.onboarding_overlay.set_suppressed_reason(&"automated_test", _is_automated_test_run())


func _on_world_hud_modal_state_changed(sl: int, _state: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_world_hud_modal_state_changed_q44(sl, _state)
	ValleyLife.QE("hamlet_demo._on_world_hud_modal_state_changed", _qt)


func _on_world_hud_modal_state_changed_q44(sl: int, _state: Dictionary) -> void:
	if sl != local_slot or world_hud == null:
		return
	var any_modal := world_hud.is_any_modal_open()
	if any_modal and hamlet_stations != null and is_instance_valid(hamlet_stations) and hamlet_stations.is_modal_open():
		hamlet_stations.close_modal(false)
	if any_modal and hamlet_events != null and is_instance_valid(hamlet_events) and hamlet_events.is_modal_open():
		hamlet_events.close_modal(false)
	var station_open := hamlet_stations != null and is_instance_valid(hamlet_stations) and hamlet_stations.is_modal_open()
	var event_open := hamlet_events != null and is_instance_valid(hamlet_events) and hamlet_events.is_modal_open()
	if caption_strip != null:
		caption_strip.set_suppressed(any_modal)
	if player_ctrl != null and not _rebuilding and _shot_path == "":
		player_ctrl.input_enabled = not any_modal and not station_open and not event_open


func _on_station_modal_toggled(is_open: bool, _station_id: String, sl: int) -> void:
	var _qt := ValleyLife.QB()
	_on_station_modal_toggled_q44(is_open, _station_id, sl)
	ValleyLife.QE("hamlet_demo._on_station_modal_toggled", _qt)


func _on_station_modal_toggled_q44(is_open: bool, _station_id: String, sl: int) -> void:
	if sl != local_slot:
		return
	if is_open and hamlet_events != null and is_instance_valid(hamlet_events) and hamlet_events.is_modal_open():
		hamlet_events.close_modal(false)
	var event_open := hamlet_events != null and is_instance_valid(hamlet_events) and hamlet_events.is_modal_open()
	var any_other := (pause_menu != null and pause_menu.visible) or (world_hud != null and world_hud.is_any_modal_open()) or event_open
	if player_ctrl != null and not _rebuilding and _shot_path == "":
		player_ctrl.input_enabled = (not is_open) and (not any_other)
	_update_hud()


func _on_station_action_performed(_sl: int, _station_id: String, _action_id: String, _receipt: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_station_action_performed_q44(_sl, _station_id, _action_id, _receipt)
	ValleyLife.QE("hamlet_demo._on_station_action_performed", _qt)


func _on_station_action_performed_q44(_sl: int, _station_id: String, _action_id: String, _receipt: Dictionary) -> void:
	_update_hud()


func _on_event_modal_toggled(is_open: bool, _event_id: String, sl: int) -> void:
	var _qt := ValleyLife.QB()
	_on_event_modal_toggled_q44(is_open, _event_id, sl)
	ValleyLife.QE("hamlet_demo._on_event_modal_toggled", _qt)


func _on_event_modal_toggled_q44(is_open: bool, _event_id: String, sl: int) -> void:
	if sl != local_slot:
		return
	if is_open and hamlet_stations != null and is_instance_valid(hamlet_stations) and hamlet_stations.is_modal_open():
		hamlet_stations.close_modal(false)
	var station_open := hamlet_stations != null and is_instance_valid(hamlet_stations) and hamlet_stations.is_modal_open()
	var any_other := (pause_menu != null and pause_menu.visible) or (world_hud != null and world_hud.is_any_modal_open()) or station_open
	if player_ctrl != null and not _rebuilding and _shot_path == "":
		player_ctrl.input_enabled = (not is_open) and (not any_other)
	_update_hud()


func _on_event_action_performed(_sl: int, _event_id: String, _action_id: String, _receipt: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_event_action_performed_q44(_sl, _event_id, _action_id, _receipt)
	ValleyLife.QE("hamlet_demo._on_event_action_performed", _qt)


func _on_event_action_performed_q44(_sl: int, _event_id: String, _action_id: String, _receipt: Dictionary) -> void:
	_update_hud()


func _is_station_prompt_suppressed() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _is_station_prompt_suppressed_q44()
	ValleyLife.QE("hamlet_demo._is_station_prompt_suppressed", _qt)
	return _qr


func _is_station_prompt_suppressed_q44() -> bool:
	if _rebuilding or _sweep_mode or _shot_path != "":
		return true
	if pause_menu != null and is_instance_valid(pause_menu) and pause_menu.visible:
		return true
	if world_hud != null and is_instance_valid(world_hud) and world_hud.is_any_modal_open():
		return true
	return false


func _sync_preset_index() -> void:
	var _qt := ValleyLife.QB()
	_sync_preset_index_q44()
	ValleyLife.QE("hamlet_demo._sync_preset_index", _qt)


func _sync_preset_index_q44() -> void:
	var best_i := 0
	var best_d := 9.0
	for i in DAY_PRESETS.size():
		var d := absf(_day_t - float(DAY_PRESETS[i]))
		if d < best_d:
			best_d = d
			best_i = i
	_preset_idx = best_i


func load_history(p_ignite_year: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = load_history_q44(p_ignite_year)
	ValleyLife.QE("hamlet_demo.load_history", _qt)
	return _qr


func load_history_q44(p_ignite_year: int) -> bool:
	ignite_year = p_ignite_year
	if audio_bridge != null:
		if is_instance_valid(player_actor):
			audio_bridge.detach_actor(player_actor)
		if swim_controller != null:
			audio_bridge.detach_swim(swim_controller)
	if hamlet_events != null and is_instance_valid(hamlet_events):
		if world_hud != null and is_instance_valid(world_hud) and hamlet_events.get_prompt_panel() != null:
			world_hud.unregister_hud_prompt(hamlet_events.get_prompt_panel())
		hamlet_events.prepare_for_teardown()
		if hamlet_events.get_parent() != null:
			hamlet_events.get_parent().remove_child(hamlet_events)
		hamlet_events.free()
	hamlet_events = null
	if hamlet_stations != null and is_instance_valid(hamlet_stations):
		if world_hud != null and is_instance_valid(world_hud) and hamlet_stations.get_prompt_panel() != null:
			world_hud.unregister_hud_prompt(hamlet_stations.get_prompt_panel())
		hamlet_stations.teardown()
		if hamlet_stations.get_parent() != null:
			hamlet_stations.get_parent().remove_child(hamlet_stations)
		hamlet_stations.free()
	hamlet_stations = null
	if is_instance_valid(player_actor):
		player_actor.set_swim_controller(null)
	if world != null:
		world.queue_free()
		world = null
	if player_ctrl != null:
		player_ctrl.queue_free()
		player_ctrl = null
	npc_actors.clear()
	player_actor = null

	var cfg := {
		preset = hamlet_preset,
		seed = hamlet_seed,
		settlement = hamlet_settlement,
		years = hamlet_years,
		ignite_year = ignite_year,
		auto_hamlet = not _settlement_explicit,
		sets = {},
	}
	var tell := CultureRegistry.told(hamlet_preset, preload("res://core/journey_knobs.gd").chronicle_sets(hamlet_overrides))
	cfg["sets"] = tell["sets"]
	if CultureRegistry.is_told(tell["plan"]):
		cfg["schema"] = tell["schema"]
	if ignite_year >= 0:
		cfg["intensity"] = 200
		cfg["delay_h"] = 6
	var site := SiteSource.from_chronicle(cfg)
	if site.is_empty():
		return false
	site_data = site
	if site.has("settlement_serial"):
		hamlet_settlement = int(site.get("settlement_serial", hamlet_settlement))
	settlement_name = String(site.get("name", ScreenWords.w("hamlet.activity_stations.belorgard")))
	place_name = settlement_name if _settlement_explicit else RealmTravelSignpost.HAMLET_PLACE_NAME
	active_biome_id = _resolve_hamlet_biome_id(site)
	active_culture_id = _resolve_hamlet_culture_id(site)
	hamlet = HamletStamper.new().stamp(site)
	if hamlet.is_empty() or bool(hamlet.get("refused", false)):
		return false
	residents_info = HamletResidents.populate(hamlet, {"culture": active_culture_id})
	nav_info = HamletNav.build_for_hamlet(hamlet, 4)
	schedule_info = HamletSchedule.plan_day(hamlet, residents_info, nav_info, 4)

	world = HamletWorld.new().setup(hamlet, _control_legacy, false)
	add_child(world)
	_mount_atmosphere()
	if build_visual_meshes:
		world.build_visuals(_mat, _glow)
	world.build_lighting(20)

	# Spawn local player slot 0 on canonical clear road/green spawn point (multiplayer-ready: no singleton).
	var sp: Vector3i = hamlet.anchors.spawn_road
	var gc: Vector3i = hamlet.anchors.green_centre
	var spawn_w := world.world_pos(Vector3(float(sp.x) + 0.5, float(sp.y) + 0.3, float(sp.z) + 0.5))
	var yaw := atan2(float(gc.x - sp.x), float(gc.z - sp.z))
	player_actor = RigWorld.spawn_actor(world, spawn_w, yaw, _mat, _glow, CreatorJourney.slot_desc_or(local_slot, RigParts.villager()), &"", 1001)
	player_actor.slot = local_slot
	world.add_player_body(player_actor)
	HeroVoice.mount(player_actor, local_slot)   # P5: the character's voice for the player's barks

	# Wire SwimController + NeedsSim (wet_cold) onto the Belorgard player RigActor (ready for ponds/water volumes).
	water_field = SwimController.WaterField.new(Vector2i(world.nx, world.nz), HamletWorld.S, world.off)
	swim_controller = SwimController.new(Callable(self, &"_query_water_y"))
	swim_controller.register_slot(local_slot, 0.0)
	player_actor.set_swim_controller(swim_controller)

	needs_sim = NeedsSim.new(NeedsSim.MODE_WET_COLD)
	needs_sim.register_slot(local_slot)
	needs_sim.bark_emitted.connect(_on_needs_bark)

	if audio_bridge != null:
		audio_bridge.attach_actor(player_actor, "humanoid", "flesh", _hamlet_surface_for_actor)
		audio_bridge.attach_swim(swim_controller, player_actor)
		audio_bridge.set_biome_ambience(active_biome_id, 1.5, -6.0)

	player_ctrl = PlayerController.new()
	player_ctrl.cameras = DisplayServer.get_name() != "headless"
	add_child(player_ctrl)
	player_ctrl.attach(player_actor, null, local_slot, {
		"prefs_store": prefs_store,
		"input_binder": input_binder,
	})
	hero_loadout = HeroArmsT.arm(player_actor, player_ctrl, local_slot)
	if pause_menu != null:
		move_child(pause_menu, -1)
	if world_hud != null:
		move_child(world_hud, -1)

	# Spawn ALL Chronicle residents as physical HamletNpcActors (collision + schedules + N1 make-way).
	_npc_root = Node3D.new()
	_npc_root.name = "PhysicalResidents"
	world.add_child(_npc_root)
	var by_id := {}
	for r: Dictionary in residents_info.residents:
		by_id[String(r.resident_id)] = r
	var rate := (1.0 / HamletSchedule.DAY_SECONDS) if live_clock else 0.0
	for pl: Dictionary in schedule_info.schedules:
		var r: Dictionary = by_id.get(String(pl.resident_id), {})
		if r.is_empty():
			continue
		var npc := HamletResidents.spawn_physical_resident(world, r, pl, _npc_root, _style, _npc_mat, _npc_glow, _day_t, rate)
		npc_actors.append(npc)
	_npc_root.add_child(HamletShadowCastersT.new().setup(world, npc_actors))   # WS9b: nearest residents cast

	_bind_world_hud_to_hamlet(site)
	_mount_hamlet_stations(site)
	_mount_hamlet_events(site)
	if upland_place != null and is_instance_valid(upland_place):      # the place built again (another year): with what he did so far
		upland_ctx = upland_place.out()
		upland_place.free()
	upland_place = ValleyUplandPlace.mount(self, upland_ctx)
	stands_moved_clear = HamletSchedule.keep_clear(schedule_info, keep_out_zones(), nav_info.nav)
	_adopt_station_prompts()
	if player_hud != null and is_instance_valid(player_hud):
		player_hud.set_place(String(place_name))
	_update_hud()
	if pause_menu != null:
		pause_menu.refresh()
	return true


## Where no resident may stand (lane scenes, round ten): the forge and the wayfarer's hearth (fire), the notice
## board, the market stall and the fair's butts (hazard: arrows), as voxel circles round each. The day is planned
## before these are placed, so HamletSchedule.keep_clear moves any stand inside one (stands_moved_clear counts them).
const KEEP_OUT_VOX := {
	"hamlet_blacksmith_anvil": 34.0, "hamlet_wayfarer_hearth": 34.0,
	"hamlet_notice_board": 16.0, "hamlet_market_stall": 24.0, "archery_butts": 28.0,
}
var stands_moved_clear := 0


func keep_out_zones() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = keep_out_zones_q44()
	ValleyLife.QE("hamlet_demo.keep_out_zones", _qt)
	return _qr


func keep_out_zones_q44() -> Array:
	var recs: Array = []
	if hamlet_stations != null and is_instance_valid(hamlet_stations):
		recs.append_array(hamlet_stations.list_stations())
	if hamlet_events != null and is_instance_valid(hamlet_events):
		recs.append_array(hamlet_events.list_events())
	var zones: Array = []
	for rec: Dictionary in recs:
		var id := String(rec.get("id", ""))
		if not KEEP_OUT_VOX.has(id) or not (rec.get("voxel") is Vector3i):
			continue
		var v: Vector3i = rec["voxel"]
		zones.append({"id": id, "centre": Vector2(float(v.x) + 0.5, float(v.z) + 0.5), "r": float(KEEP_OUT_VOX[id])})
	if upland_place != null and is_instance_valid(upland_place) and upland_place.at.is_finite():
		var uv := world.vox(upland_place.at)
		zones.append({"id": "upland", "centre": Vector2(uv.x, uv.z), "r": 34.0})
	return zones


func _mount_hamlet_stations(site: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_mount_hamlet_stations_q44(site)
	ValleyLife.QE("hamlet_demo._mount_hamlet_stations", _qt)


func _mount_hamlet_stations_q44(site: Dictionary) -> void:
	hamlet_stations = ActivityStationsT.new()
	hamlet_stations.name = "HamletActivityStations"
	add_child(hamlet_stations)
	hamlet_stations.setup_for_hamlet(self, world, hamlet, site, build_visual_meshes)
	hamlet_stations.station_modal_toggled.connect(_on_station_modal_toggled)
	hamlet_stations.station_action_performed.connect(_on_station_action_performed)
	if world_hud != null and is_instance_valid(world_hud) and hamlet_stations.get_prompt_panel() != null:
		world_hud.register_hud_prompt(hamlet_stations.get_prompt_panel())
	# Mount after PauseMenu & WorldHud so canonical `menu_back` closes open station modal before PauseMenu sees Esc.
	move_child(hamlet_stations, -1)


func _mount_hamlet_events(site: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_mount_hamlet_events_q44(site)
	ValleyLife.QE("hamlet_demo._mount_hamlet_events", _qt)


func _mount_hamlet_events_q44(site: Dictionary) -> void:
	hamlet_events = LivingEventsT.new()
	hamlet_events.name = "HamletLivingEvents"
	add_child(hamlet_events)
	hamlet_events.setup_for_hamlet(self, world, hamlet, site, build_visual_meshes)
	hamlet_events.event_modal_toggled.connect(_on_event_modal_toggled)
	hamlet_events.event_action_performed.connect(_on_event_action_performed)
	if world_hud != null and is_instance_valid(world_hud) and hamlet_events.get_prompt_panel() != null:
		world_hud.register_hud_prompt(hamlet_events.get_prompt_panel())
	# Mount after PauseMenu, WorldHud & stations so canonical `menu_back` closes open fair modal before PauseMenu.
	move_child(hamlet_events, -1)


func action_open_hamlet_event(event_id: String, slot_id: int = -1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = action_open_hamlet_event_q44(event_id, slot_id)
	ValleyLife.QE("hamlet_demo.action_open_hamlet_event", _qt)
	return _qr


func action_open_hamlet_event_q44(event_id: String, slot_id: int = -1) -> Dictionary:
	if hamlet_events == null or not is_instance_valid(hamlet_events):
		return {"ok": false, "error": "hamlet_events_unmounted"}
	return hamlet_events.open_event(event_id, slot_id)


func action_close_hamlet_event(recapture_mouse: bool = true) -> void:
	var _qt := ValleyLife.QB()
	action_close_hamlet_event_q44(recapture_mouse)
	ValleyLife.QE("hamlet_demo.action_close_hamlet_event", _qt)


func action_close_hamlet_event_q44(recapture_mouse: bool = true) -> void:
	if hamlet_events != null and is_instance_valid(hamlet_events):
		hamlet_events.close_modal(recapture_mouse)


func is_hamlet_event_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_hamlet_event_open_q44()
	ValleyLife.QE("hamlet_demo.is_hamlet_event_open", _qt)
	return _qr


func is_hamlet_event_open_q44() -> bool:
	return hamlet_events != null and is_instance_valid(hamlet_events) and hamlet_events.is_modal_open()


func get_hamlet_event_positions() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = get_hamlet_event_positions_q44()
	ValleyLife.QE("hamlet_demo.get_hamlet_event_positions", _qt)
	return _qr


func get_hamlet_event_positions_q44() -> Dictionary:
	if hamlet_events == null or not is_instance_valid(hamlet_events):
		return {}
	return hamlet_events.get_event_positions()


func _resolve_hamlet_biome_id(site: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _resolve_hamlet_biome_id_q44(site)
	ValleyLife.QE("hamlet_demo._resolve_hamlet_biome_id", _qt)
	return _qr


func _resolve_hamlet_biome_id_q44(site: Dictionary) -> String:
	var raw := String(site.get("biome", "")).strip_edges().to_lower()
	if raw != "":
		if raw == "upland_pine":
			return "pine_upland"
		if raw == "temperate_broadleaf":
			return "temperate_meadow"
		return raw
	var bcls := String(site.get("biome_class", "")).strip_edges().to_lower()
	return "pine_upland" if bcls in ["upland", "mountain", "pine", "highland"] else "temperate_meadow"


func _resolve_hamlet_culture_id(site: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _resolve_hamlet_culture_id_q44(site)
	ValleyLife.QE("hamlet_demo._resolve_hamlet_culture_id", _qt)
	return _qr


func _resolve_hamlet_culture_id_q44(site: Dictionary) -> String:
	var c_v: Variant = site.get("culture_id", site.get("culture", "hearthfolk"))
	if c_v is String or c_v is StringName:
		var cs := String(c_v).strip_edges().to_lower()
		if cs != "" and not cs.is_valid_int():
			return cs
	return "hearthfolk"


## The hamlet under the valley's sky (AtmosphereRig: procedural sky, sun and moon by the hour, exponential and
## volumetric fog by the weather, the day clock), not a second, static sky. The weather is the hamlet's biome on
## its own seed. The snapshot is taken at the start of the Chronicle day, so the rig's clock starts where a
## journey's does (08:30) and runs at the game's day length, as in the valley.
func _mount_atmosphere() -> void:
	var _qt := ValleyLife.QB()
	_mount_atmosphere_q44()
	ValleyLife.QE("hamlet_demo._mount_atmosphere", _qt)


func _mount_atmosphere_q44() -> void:
	if atmosphere_rig != null and is_instance_valid(atmosphere_rig):
		return
	var tick := maxi(0, _compute_hamlet_tick())
	var day_start := (tick / 1440) * 1440
	weather_sim = WeatherClimateSim.new(hamlet_seed, String(active_biome_id) if String(active_biome_id) != "" else "temperate_meadow", day_start, true)
	var snap: Dictionary = weather_sim.advance_to_tick(day_start)
	atmosphere_rig = AtmosphereRig.new()
	atmosphere_rig.name = "AtmosphereRig"
	add_child(atmosphere_rig)
	var centre := Vector3.ZERO
	if world != null and hamlet.has("anchors"):
		var gc: Vector3i = hamlet.anchors.green_centre
		centre = world.world_pos(Vector3(gc))
	atmosphere_rig.apply_snapshot(snap, {
		"target_center": centre,
		"apply_shader_globals": DisplayServer.get_name() != "headless",
	})
	if road_minute >= 0:
		atmosphere_rig.set_hour(float(road_minute) / 60.0, false)


func _compute_hamlet_tick() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _compute_hamlet_tick_q44()
	ValleyLife.QE("hamlet_demo._compute_hamlet_tick", _qt)
	return _qr


func _compute_hamlet_tick_q44() -> int:
	var base_tick := int(site_data.get("tick", hamlet_years * 360 * 1440))
	var day_start := (base_tick / 1440) * 1440
	return day_start + int(round(fposmod(_day_t, 1.0) * 1440.0))


func _bind_world_hud_to_hamlet(site: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_bind_world_hud_to_hamlet_q44(site)
	ValleyLife.QE("hamlet_demo._bind_world_hud_to_hamlet", _qt)


func _bind_world_hud_to_hamlet_q44(site: Dictionary) -> void:
	if world_hud == null:
		return
	var setl_id := int(site.get("id", (3 << 56) | hamlet_settlement))
	var cur_tick := _shown_tick()
	var wid := AutosaveManager.sanitize_world_id("hamlet_%s_%d" % [settlement_name.to_lower(), hamlet_seed])
	game_session = GameSession.new(hamlet_seed, wid, true)
	game_session.preset_name = hamlet_preset
	game_session.join_slot(player_actor.actor_id, setl_id, local_slot)
	notice_feed = game_session.notice_feed

	quest_log = PlayerQuestLog.new()
	quest_log.attach_notice_feed(notice_feed)
	quest_log.ensure_slot(local_slot)
	quest_log.accept_quest(local_slot, {
		"quest_id": "hamlet_walk_%d" % hamlet_settlement,
		"situation_id": hamlet_settlement,
		"quest_kind": "rumour",
		"situation_kind": "settlement_visit",
		"settlement_id": setl_id,
		"settlement_name": place_name,
		"giver_name": place_name,
		"state": "active",
		"state_token": "open",
		"clock": {"clock_kind": "standard", "days_remaining": 3, "urgency_tier": "calm", "stage": "simmer", "urgency": 0.25},
		"surfaces": {
			"title": ScreenWords.w("hamlet.demo.walk_the_lanes_of", {"place_name": place_name}),
			"objective": ScreenWords.w("hamlet.demo.explore_residents_and_compare", {"place_name": place_name, "npc_actors": npc_actors.size()}),
		},
	}, cur_tick)

	crafting_data = CraftingData.new()
	item_ledger = ItemLedger.new(crafting_data, hamlet_seed, setl_id, cur_tick)
	item_ledger.join_player(local_slot, player_actor.actor_id, ScreenWords.w("hamlet.activity_stations.wayfarer"), place_name, active_culture_id, 60)

	var mode_tag := ScreenWords.w("hamlet.demo.year_20_fire") if ignite_year >= 0 else ScreenWords.w("hamlet.demo.clear")
	world_hud.bind_world({
		"player_slot": local_slot,
		"actor_id": player_actor.actor_id,
		"game_session": game_session,
		"notice_feed": notice_feed,
		"quest_log": quest_log,
		"ledger": item_ledger,
		"crafting_data": crafting_data,
		"prefs_store": prefs_store,
		"input_binder": input_binder,
		"origin_culture": active_culture_id,
		"settlement_culture": active_culture_id,
		"settlement_id": setl_id,
		"place_name": place_name,
		"sites": [{
			"id": setl_id,
			"name": place_name,
			"kind": "hamlet",
			"culture": active_culture_id,
			"x": 0.0,
			"y": 0.0,
			"discovered": true,
		}],
		"opening_hook": ScreenWords.w("hamlet.demo.stirs_under_the_upland_sky", {"place_name": place_name, "npc_actors": npc_actors.size()}),
		"tick": cur_tick,
		"weather": mode_tag,
		"save_dir": saves_root,
	})
	_last_calendar_tick = cur_tick
	HamletTalk.of(self).bind_people()  # WS3: the hamlet's own people to talk to, bound like the ledger above
	if world_hud.onboarding_overlay != null:
		world_hud.onboarding_overlay.set_suppressed_reason(&"automated_test", _is_automated_test_run())


## Registers a rectangular water volume (voxel coords) into HamletDemo's live SwimController WaterField.
func register_water_volume(x0: int, z0: int, x1: int, z1: int, surface_y_vox: float) -> void:
	var _qt := ValleyLife.QB()
	register_water_volume_q44(x0, z0, x1, z1, surface_y_vox)
	ValleyLife.QE("hamlet_demo.register_water_volume", _qt)


func register_water_volume_q44(x0: int, z0: int, x1: int, z1: int, surface_y_vox: float) -> void:
	if water_field != null:
		water_field.fill_rect(x0, z0, x1, z1, surface_y_vox)


func _query_water_y(world_pos: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _query_water_y_q44(world_pos)
	ValleyLife.QE("hamlet_demo._query_water_y", _qt)
	return _qr


func _query_water_y_q44(world_pos: Vector3) -> float:
	if water_field == null:
		return -INF
	return water_field.query_world_y(world_pos)


func _hamlet_surface_for_actor(_actor: RigActor, at: Vector3) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _hamlet_surface_for_actor_q44(_actor, at)
	ValleyLife.QE("hamlet_demo._hamlet_surface_for_actor", _qt)
	return _qr


func _hamlet_surface_for_actor_q44(_actor: RigActor, at: Vector3) -> int:
	if world == null or hamlet.is_empty():
		return VoxelPalette.Surface.GRASS
	var vf := world.vox(at)
	var vx := clampi(floori(vf.x), 0, world.nx - 1)
	var vz := clampi(floori(vf.z), 0, world.nz - 1)
	var vy := clampi(floori(vf.y - 0.5), 0, world.ny - 1)
	var id := world.volume.get_voxel(vx, vy, vz)
	if id == 0 and vy > 0:
		id = world.volume.get_voxel(vx, vy - 1, vz)
	if id != 0 and world.pal != null:
		return world.pal.surface_of(id)
	var sk_arr: PackedByteArray = hamlet.get("surface_kind", PackedByteArray())
	var idx := vz * world.nx + vx
	if idx >= 0 and idx < sk_arr.size():
		match int(sk_arr[idx]):
			1, 4:
				return VoxelPalette.Surface.STONE
			2, 3, 5, 6:
				return VoxelPalette.Surface.SOIL
	return VoxelPalette.Surface.GRASS


func _needs_env_for_player() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _needs_env_for_player_q44()
	ValleyLife.QE("hamlet_demo._needs_env_for_player", _qt)
	return _qr


func _needs_env_for_player_q44() -> Dictionary:
	var near_hearth := false
	if world != null and is_instance_valid(player_actor) and hamlet.has("anchors"):
		var lamps: Array = (hamlet["anchors"] as Dictionary).get("lamps", [])
		var ppos := player_actor.global_position
		for lp_v: Variant in lamps:
			if lp_v is Vector3i:
				var lw := world.world_pos(Vector3(lp_v as Vector3i))
				if ppos.distance_squared_to(lw) <= 9.0:
					near_hearth = true
					break
	var in_w := swim_controller != null and bool(swim_controller.state_of(local_slot).get("in_water", false))
	return {
		"ambient_temp_c": 10.0 if in_w else 18.0,
		"near_hearth": near_hearth,
		"hearth_strength": 1.0 if near_hearth else 0.0,
		"rain": 0.0,
		"wind_chill": 0.15 if active_biome_id == "pine_upland" else 0.0,
	}


func _on_needs_bark(sl: int, kind: StringName, text: String) -> void:
	var _qt := ValleyLife.QB()
	_on_needs_bark_q44(sl, kind, text)
	ValleyLife.QE("hamlet_demo._on_needs_bark", _qt)


func _on_needs_bark_q44(sl: int, kind: StringName, text: String) -> void:
	if sl != local_slot or sound_bank == null:
		return
	var hv: HeroVoice = player_actor.get_node_or_null(^"HeroVoice") as HeroVoice if is_instance_valid(player_actor) else null
	if hv != null:
		hv.speak(kind, text)   # P5: the shiver in the character's own voice (and its caption)
		return
	sound_bank.emit_bark_caption(local_slot, kind, text, "", SoundBank.BUS_VOICE)


func _physics_process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_physics_process_q44(dt)
	ValleyLife.QE("hamlet_demo._physics_process", _qt)


func _physics_process_q44(dt: float) -> void:
	if not _ready_done or _rebuilding:
		return
	if needs_sim != null and swim_controller != null and is_instance_valid(player_actor):
		needs_sim.tick_from_swim(local_slot, dt, swim_controller, _needs_env_for_player())


func request_history_toggle() -> void:
	var _qt := ValleyLife.QB()
	request_history_toggle_q44()
	ValleyLife.QE("hamlet_demo.request_history_toggle", _qt)


func request_history_toggle_q44() -> void:
	if _rebuilding:
		return
	var next_ignite := 20 if ignite_year < 0 else -1
	_rebuild_history_async(next_ignite)


func _rebuild_history_async(next_ignite: int) -> void:
	_rebuilding = true
	var prev_view := player_ctrl.view if player_ctrl != null else &"fp"
	if player_ctrl != null:
		player_ctrl.input_enabled = false
	var target_s := ScreenWords.w("hamlet.demo.year_20_fire_history_ign") if next_ignite >= 0 else ScreenWords.w("hamlet.demo.control_history_no_fire_ctl")
	_show_loading(ScreenWords.w("hamlet.demo.rebuilding", {"place_name": place_name}), ScreenWords.w("hamlet.demo.switching_to_stamping_cottages", {"target_s": target_s}))
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		await get_tree().process_frame
	load_history(next_ignite)
	if player_ctrl != null:
		player_ctrl.set_view(prev_view)
		player_ctrl.input_enabled = true
	_hide_loading()
	_update_hud()
	_rebuilding = false
	if DisplayServer.get_name() != "headless" and not is_automated_mode():
		MouseCaptureOwner.gameplay(self, true)


func set_day_time(t: float) -> void:
	var _qt := ValleyLife.QB()
	set_day_time_q44(t)
	ValleyLife.QE("hamlet_demo.set_day_time", _qt)


func set_day_time_q44(t: float) -> void:
	_day_t = fposmod(t, 1.0)
	_sync_preset_index()
	for npc: HamletNpcActor in npc_actors:
		if is_instance_valid(npc):
			npc.set_day_time(_day_t)
	_update_hud()


func cycle_time_of_day() -> void:
	var _qt := ValleyLife.QB()
	cycle_time_of_day_q44()
	ValleyLife.QE("hamlet_demo.cycle_time_of_day", _qt)


func cycle_time_of_day_q44() -> void:
	_preset_idx = (_preset_idx + 1) % DAY_PRESETS.size()
	set_day_time(DAY_PRESETS[_preset_idx])


func toggle_camera_view() -> void:
	var _qt := ValleyLife.QB()
	toggle_camera_view_q44()
	ValleyLife.QE("hamlet_demo.toggle_camera_view", _qt)


func toggle_camera_view_q44() -> void:
	if player_ctrl != null:
		player_ctrl.toggle_view()
	_update_hud()


func apply_client_prefs() -> void:
	var _qt := ValleyLife.QB()
	apply_client_prefs_q44()
	ValleyLife.QE("hamlet_demo.apply_client_prefs", _qt)


func apply_client_prefs_q44() -> void:
	if prefs_store == null:
		return
	if player_ctrl != null:
		player_ctrl.bind_prefs(prefs_store, input_binder, false)
	if input_binder != null:
		input_binder.sync_from_client_prefs(local_slot, prefs_store)
	var was_muted := AudioServer.is_bus_mute(0)
	if audio_bridge != null:
		audio_bridge.sync_prefs(prefs_store, local_slot)
	elif sound_bank != null:
		sound_bank.bind_prefs(prefs_store, local_slot)
	else:
		PrefsT.apply_audio_buses(prefs_store, local_slot)
	if was_muted or DisplayServer.get_name() == "headless" or is_automated_mode():
		AudioServer.set_bus_mute(0, true)
	if world_hud != null:
		world_hud.apply_client_prefs(prefs_store)
	if not is_automated_mode():
		prefs_store.save_slot(local_slot)


func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q44(dt)
	ValleyLife.QE("hamlet_demo._process", _qt)


func _process_q44(dt: float) -> void:
	if not _ready_done or _rebuilding:
		return
	if _road_run0 < 0.0 and atmosphere_rig != null and is_instance_valid(atmosphere_rig):
		_road_run0 = atmosphere_rig.get_run_minutes()
		if road_minute >= 0:
			atmosphere_rig.set_hour(float(road_minute) / 60.0, false)
	if live_clock and not npc_actors.is_empty() and is_instance_valid(npc_actors[0]):
		_day_t = npc_actors[0].day_t
	if hamlet_events != null and is_instance_valid(hamlet_events):
		hamlet_events.tick_events(dt)
	if is_instance_valid(player_actor):
		var base_suppressed := _is_station_prompt_suppressed()
		var st_open := hamlet_stations != null and is_instance_valid(hamlet_stations) and hamlet_stations.is_modal_open()
		var ev_open := hamlet_events != null and is_instance_valid(hamlet_events) and hamlet_events.is_modal_open()
		var st_near := hamlet_stations.find_nearest_station(player_actor.global_position) if (hamlet_stations != null and is_instance_valid(hamlet_stations)) else {}
		var ev_near := hamlet_events.find_nearest_event(player_actor.global_position) if (hamlet_events != null and is_instance_valid(hamlet_events)) else {}
		var prefer_event := (not ev_near.is_empty()) and (st_near.is_empty() or float(ev_near.get("distance_m", INF)) < float(st_near.get("distance_m", INF)))
		if hamlet_stations != null and is_instance_valid(hamlet_stations):
			hamlet_stations.update_proximity(player_actor.global_position, base_suppressed or ev_open or prefer_event)
		if hamlet_events != null and is_instance_valid(hamlet_events):
			hamlet_events.update_proximity(player_actor.global_position, base_suppressed or st_open or (not prefer_event))
	_update_player_hud(dt)
	_hud_refresh_accum += dt
	if _hud_refresh_accum >= 0.25:
		_hud_refresh_accum = 0.0
		_update_hud()
		if world_hud != null:
			var cur_tick := _shown_tick()
			if cur_tick != _last_calendar_tick:
				_last_calendar_tick = cur_tick
				var mode_tag := ScreenWords.w("hamlet.demo.year_20_fire") if ignite_year >= 0 else ScreenWords.w("hamlet.demo.clear")
				world_hud.update_calendar_from_tick(cur_tick, place_name, {"weather": mode_tag})


func _unhandled_input(event: InputEvent) -> void:
	var _qt := ValleyLife.QB()
	_unhandled_input_q44(event)
	ValleyLife.QE("hamlet_demo._unhandled_input", _qt)


func _unhandled_input_q44(event: InputEvent) -> void:
	if not _ready_done or _rebuilding or is_automated_mode():
		return
	if pause_menu != null and pause_menu.visible:
		return
	if hamlet_stations != null and is_instance_valid(hamlet_stations) and hamlet_stations.is_modal_open():
		if event.is_action_pressed(&"menu_back"):
			hamlet_stations.close_modal(true)
			get_viewport().set_input_as_handled()
		return
	if hamlet_events != null and is_instance_valid(hamlet_events) and hamlet_events.is_modal_open():
		if event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"ui_cancel"):
			hamlet_events.close_modal(true)
			get_viewport().set_input_as_handled()
		return
	if world_hud != null and world_hud.is_screens_open():
		var vp := get_viewport()
		var focus_owner := vp.gui_get_focus_owner() if vp != null else null
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return
		if event.is_action_pressed(&"toggle_style"):
			world_hud.toggle_screen(&"market")
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"crouch"):
			world_hud.toggle_screen(&"crafting")
			get_viewport().set_input_as_handled()
			return
		return
	if world_hud != null and world_hud.is_dev_console_open():
		return
	if world_hud != null and world_hud.is_dialogue_open():
		return  # WS3: the talk panel has the keys
	if event.is_action_pressed(&"interact") and is_instance_valid(player_actor):
		# The thing the player looks at (InteractPick): the same choice the HUD prompt shows, so the key does what
		# the prompt says; a resident passing in front of the notice board does not take the key from it.
		if use_interact_target(interact_target()):
			get_viewport().set_input_as_handled()
			return
	if InputMap.has_action(&"toggle_help") and event.is_action_pressed(&"toggle_help") and player_hud != null:
		player_hud.toggle_help()
		get_viewport().set_input_as_handled()
		return
	if not _dev_shortcuts:
		return       # T (time of day), F5 (fire history) and H (status line) are developer keys
	if event.is_action_pressed(&"debug_cycle_time"):
		cycle_time_of_day()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"debug_toggle_history"):
		request_history_toggle()
		get_viewport().set_input_as_handled()


# ================================================================== HUD, Pause Menu & Loading Banner

func _setup_hud() -> void:
	var _qt := ValleyLife.QB()
	_setup_hud_q44()
	ValleyLife.QE("hamlet_demo._setup_hud", _qt)


func _setup_hud_q44() -> void:
	if _sweep_mode:
		return
	# Lane scenes: the player's HUD (vitals, crosshair, prompt in player words, F1 help), as in the inn and valley.
	player_hud = PlayerHudT.new()
	player_hud.setup(&"hamlet", self, local_slot, {"place": String(place_name)})
	add_child(player_hud)
	# The developer status line (population, lots, stations...) is kept for `--dev-shortcuts` only.
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "DemoHUD"
	_hud_layer.layer = 10
	_hud_layer.visible = _dev_shortcuts
	add_child(_hud_layer)

	_hud_panel = PanelContainer.new()
	var panel := _hud_panel
	panel.position = Vector2(16, 16)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.048, 0.78)
	sb.border_color = Color(0.68, 0.56, 0.36, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	_hud_layer.add_child(panel)

	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)

	_hud_title = Label.new()
	_hud_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_title.add_theme_font_size_override("font_size", 16)
	_hud_title.add_theme_color_override("font_color", Color(0.98, 0.89, 0.68))
	v.add_child(_hud_title)

	_hud_stats = Label.new()
	_hud_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_stats.add_theme_font_size_override("font_size", 13)
	_hud_stats.add_theme_color_override("font_color", Color(0.92, 0.90, 0.85))
	v.add_child(_hud_stats)

	_hud_hints = Label.new()
	_hud_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_hints.add_theme_font_size_override("font_size", 12)
	_hud_hints.add_theme_color_override("font_color", Color(0.76, 0.73, 0.66))
	v.add_child(_hud_hints)


func _setup_loading_banner() -> void:
	var _qt := ValleyLife.QB()
	_setup_loading_banner_q44()
	ValleyLife.QE("hamlet_demo._setup_loading_banner", _qt)


func _setup_loading_banner_q44() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_loading_layer = CanvasLayer.new()
	_loading_layer.name = "LoadingBanner"
	_loading_layer.layer = 50
	_loading_layer.visible = false
	add_child(_loading_layer)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.065, 0.055, 0.95)
	sb.border_color = Color(0.72, 0.56, 0.34, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	_loading_title = Label.new()
	_loading_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_title.add_theme_font_size_override("font_size", 20)
	_loading_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.58))
	v.add_child(_loading_title)

	_loading_sub = Label.new()
	_loading_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_sub.add_theme_font_size_override("font_size", 14)
	_loading_sub.add_theme_color_override("font_color", Color(0.86, 0.84, 0.78))
	v.add_child(_loading_sub)


func _show_loading(title_txt: String, sub_txt: String) -> void:
	var _qt := ValleyLife.QB()
	_show_loading_q44(title_txt, sub_txt)
	ValleyLife.QE("hamlet_demo._show_loading", _qt)


func _show_loading_q44(title_txt: String, sub_txt: String) -> void:
	if _loading_layer == null:
		return
	_loading_title.text = title_txt
	_loading_sub.text = sub_txt
	_loading_layer.visible = true


func _hide_loading() -> void:
	var _qt := ValleyLife.QB()
	_hide_loading_q44()
	ValleyLife.QE("hamlet_demo._hide_loading", _qt)


func _hide_loading_q44() -> void:
	if _loading_layer != null:
		_loading_layer.visible = false


func _setup_pause_menu() -> void:
	var _qt := ValleyLife.QB()
	_setup_pause_menu_q44()
	ValleyLife.QE("hamlet_demo._setup_pause_menu", _qt)


func _setup_pause_menu_q44() -> void:
	if _sweep_mode:
		return
	pause_menu = PauseMenuT.new()
	pause_menu.name = "PauseMenu"
	pause_menu.demo = self
	pause_menu.bind_prefs_store(prefs_store, local_slot, input_binder)
	add_child(pause_menu)


func _update_hud() -> void:
	var _qt := ValleyLife.QB()
	_update_hud_q44()
	ValleyLife.QE("hamlet_demo._update_hud", _qt)


func _update_hud_q44() -> void:
	if _hud_title == null:
		return
	var mode_s := ScreenWords.w("hamlet.demo.ign_year_20_fire") if ignite_year >= 0 else ScreenWords.w("hamlet.demo.ctl_no_fire")
	var bldgs := (hamlet.get("placed", []) as Array).size()
	_hud_title.text = "%s  ·  %s" % [place_name, mode_s]
	var station_suffix := ""
	if hamlet_stations != null and is_instance_valid(hamlet_stations):
		station_suffix = "  |  %s" % hamlet_stations.hud_status_summary(local_slot)
	var event_suffix := ""
	if hamlet_events != null and is_instance_valid(hamlet_events):
		event_suffix = "  |  %s" % hamlet_events.hud_status_summary(local_slot)
	_hud_stats.text = ScreenWords.w("hamlet.demo.pop_lots_time_view", {"npc_actors": npc_actors.size(), "bldgs": int(bldgs), "current_day_label": current_day_label(), "current_camera_label": current_camera_label(), "station_suffix": station_suffix, "event_suffix": event_suffix})
	_hud_hints.visible = false          # Stage 3: no developer key line on screen (its toggle is gone)


## Lane scenes: vitals every frame; the prompt (what the player looks at, InteractPick, the same choice the
## interact key makes in _unhandled_input) at 15 Hz; everything steps aside under a modal, pause or dialogue.
func _update_player_hud(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_update_player_hud_q44(dt)
	ValleyLife.QE("hamlet_demo._update_player_hud", _qt)


func _update_player_hud_q44(dt: float) -> void:
	if player_hud == null or not is_instance_valid(player_hud):
		return
	player_hud.update_actor(player_actor, dt)
	player_hud.set_loadout(hero_loadout, false)
	var st_open := hamlet_stations != null and is_instance_valid(hamlet_stations) and hamlet_stations.is_modal_open()
	var ev_open := hamlet_events != null and is_instance_valid(hamlet_events) and hamlet_events.is_modal_open()
	var blocked := _is_station_prompt_suppressed() or st_open or ev_open
	if world_hud != null and is_instance_valid(world_hud):
		blocked = blocked or world_hud.is_dialogue_open() or world_hud.is_hud_suppressed() or world_hud.is_interaction_card_open()
	player_hud.set_blocked(blocked)
	if player_ctrl != null:
		player_hud.set_crosshair_wanted(player_ctrl.view != &"tp")
	_prompt_accum += dt
	if _prompt_accum < 1.0 / 15.0 or blocked:
		return
	_prompt_accum = 0.0
	player_hud.set_prompt(hamlet_prompt_pairs())


## What the interact key would do now, as [[action, words]] (empty: nothing in reach).
func hamlet_prompt_pairs() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = hamlet_prompt_pairs_q44()
	ValleyLife.QE("hamlet_demo.hamlet_prompt_pairs", _qt)
	return _qr


func hamlet_prompt_pairs_q44() -> Array:
	if not is_instance_valid(player_actor):
		return []
	if player_actor.is_down():
		return [[&"", ScreenWords.w("hamlet.demo.you_are_down")]]
	var t := interact_target()
	if t.is_empty():
		return []
	if String(t.get("kind", "")) == "talk":
		var nm := _resident_name(t)
		return [[&"interact", (ScreenWords.w("hamlet.demo.talk_to", {"nm": nm})) if nm != "" else ScreenWords.w("hamlet.demo.talk")]]
	if String(t.get("kind", "")) == ValleyUplandPlace.SPEC_KIND:
		return [[&"interact", String(t["words"])]]
	var id := String(t.get("site_id", ""))
	return [[&"interact", ScreenWords.w(PROMPT_WORDS.get(id, String(t.get("short_label", ScreenWords.w("hamlet.demo.use")))))]]


## Where the player looks, flat: the camera in third person (the hero may face elsewhere), the hero's facing in
## first person (the view turns the hero).
func interact_forward() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = interact_forward_q44()
	ValleyLife.QE("hamlet_demo.interact_forward", _qt)
	return _qr


func interact_forward_q44() -> Vector3:
	if player_ctrl != null and player_ctrl.view == &"tp" and player_ctrl.cam != null and player_ctrl.cam.is_inside_tree():
		var f := -player_ctrl.cam.global_basis.z
		if Vector2(f.x, f.z).length() > 0.01:
			return Vector3(f.x, 0.0, f.z).normalized()
	var yaw := float(player_actor.face_yaw)
	return Vector3(sin(yaw), 0.0, cos(yaw))


## Everything the interact key can reach here: residents (HamletTalk), the stations and the fair's sites.
func interact_candidates() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q44()
	ValleyLife.QE("hamlet_demo.interact_candidates", _qt)
	return _qr


func interact_candidates_q44() -> Array:
	var out: Array = HamletTalk.of(self).pick_candidates()
	if upland_place != null and is_instance_valid(upland_place):
		out = out.filter(func(c: Dictionary) -> bool: return not upland_place.is_hand(String(c.get("key", ""))))
		out.append_array(upland_place.candidates())
	if hamlet_stations != null and is_instance_valid(hamlet_stations):
		out.append_array(hamlet_stations.pick_sites())
	if hamlet_events != null and is_instance_valid(hamlet_events):
		out.append_array(hamlet_events.pick_sites(player_actor.global_position))
	return out


## What the interact key would use now ({} when nothing): kind "talk" (key, name), "station" or "event" (site_id).
func interact_target() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = interact_target_q44()
	ValleyLife.QE("hamlet_demo.interact_target", _qt)
	return _qr


func interact_target_q44() -> Dictionary:
	if not is_instance_valid(player_actor) or player_actor.is_down():
		return {}
	return _interact_pick.pick(interact_candidates(), player_actor.global_position, interact_forward())


## Uses `t` (from interact_target); true when something opened.
func use_interact_target(t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q44(t)
	ValleyLife.QE("hamlet_demo.use_interact_target", _qt)
	return _qr


func use_interact_target_q44(t: Dictionary) -> bool:
	match String(t.get("kind", "")):
		ValleyUplandPlace.SPEC_KIND:
			return upland_place.open(String(t.get("ref", "")))
		"talk":
			return HamletTalk.of(self).talk_to_key(String(t.get("key", "")))
		"station":
			return hamlet_stations != null and is_instance_valid(hamlet_stations) \
				and bool(hamlet_stations.open_station(String(t.get("site_id", "")), local_slot).get("ok", false))
		"event":
			return hamlet_events != null and is_instance_valid(hamlet_events) \
				and bool(hamlet_events.open_event(String(t.get("site_id", "")), local_slot).get("ok", false))
	return false


## The resident's own name, as the talk panel shows it (the stamped resident's "name" is a role, "House 16 Spouse").
func _resident_name(cand: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _resident_name_q44(cand)
	ValleyLife.QE("hamlet_demo._resident_name", _qt)
	return _qr


func _resident_name_q44(cand: Dictionary) -> String:
	var talk := HamletTalk.of(self)
	var pid := talk._person_for(cand)
	var st: Object = talk._store()
	if pid > 0 and st != null:
		var nm := String(st.call(&"display_name", pid)).strip_edges()
		if nm != "" and nm != "someone":
			return nm
	return ""


## Lane scenes: the stations' and the fair's own prompt cards and floating "[E] ..." signs give way to the player's
## HUD prompt (their panels keep their state for scripts; only their layers and the signs are hidden).
func _adopt_station_prompts() -> void:
	var _qt := ValleyLife.QB()
	_adopt_station_prompts_q44()
	ValleyLife.QE("hamlet_demo._adopt_station_prompts", _qt)


func _adopt_station_prompts_q44() -> void:
	if player_hud == null:
		return
	for host: Node in [hamlet_stations, hamlet_events]:
		if host == null or not is_instance_valid(host):
			continue
		for n: Node in host.find_children("*", "CanvasLayer", true, false):
			if String(n.name).ends_with("PromptLayer"):
				(n as CanvasLayer).visible = false
		for n: Node in host.find_children("*", "Label3D", true, false):
			(n as Label3D).visible = false


func get_hud_stats_text() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = get_hud_stats_text_q44()
	ValleyLife.QE("hamlet_demo.get_hud_stats_text", _qt)
	return _qr


func get_hud_stats_text_q44() -> String:
	return _hud_stats.text if _hud_stats != null and is_instance_valid(_hud_stats) else ""


# ================================================================== Windowed Screenshot Mode (`--shot=<path>`)

func _run_shot_capture() -> void:
	if player_ctrl != null:
		player_ctrl.input_enabled = false
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.gameplay(self, false)
	for _i in 12:
		await get_tree().physics_frame
	for _j in 4:
		await get_tree().process_frame
	_update_hud()
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var abs_path := _shot_path.simplify_path()
	var parent_dir := abs_path.get_base_dir()
	if parent_dir != "":
		DirAccess.make_dir_recursive_absolute(parent_dir)
	var err := img.save_png(abs_path) if img != null else ERR_CANT_CREATE
	var w := img.get_width() if img != null else 0
	var h := img.get_height() if img != null else 0
	print("HAMLET_SHOT %s path=%s size=%dx%d settlement=%s seed=%d ignite=%d pop=%d" % [
		"OK" if err == OK else "FAIL", abs_path, w, h, settlement_name, hamlet_seed, ignite_year, npc_actors.size()
	])
	get_tree().quit(0 if err == OK else 1)


# ================================================================== Exported `--test-sweep` Mode

func _run_test_sweep() -> void:
	for _s in 8:
		await get_tree().physics_frame

	var reasons: Array[String] = []
	var buildings := 0
	for rec: Dictionary in hamlet.get("placed", []):
		if not (rec.get("info", {}) as Dictionary).is_empty():
			buildings += 1
	var residents := npc_actors.size()
	if buildings <= 0:
		reasons.append("buildings=0")
	if residents <= 0:
		reasons.append("residents=0")

	var nav: VoxelNav = nav_info.nav
	var nav_agent := {open_doors = true, climb = true, door_cost = 40, smooth = true}
	var sp_v := world.vox(player_actor.global_position)
	var sn_spawn := nav.nearest_stand(sp_v, 14)
	var hub: Vector3 = schedule_info.hub
	var p_spawn := Vector3(float(sn_spawn.x) + 0.5, float(sn_spawn.y), float(sn_spawn.z) + 0.5) if sn_spawn != HamletNav.INVALID_STAND else hub

	var gc: Vector3i = hamlet.anchors.green_centre
	var sn_green := nav.nearest_stand(Vector3(float(gc.x) + 0.5, float(gc.y), float(gc.z) + 0.5), 24)
	var p_green := Vector3(float(sn_green.x) + 0.5, float(sn_green.y), float(sn_green.z) + 0.5) if sn_green != HamletNav.INVALID_STAND else hub
	if Vector2(p_green.x - p_spawn.x, p_green.z - p_spawn.z).length() < 16.0:
		p_green = hub

	# Find the closest enterable CottageGrammar dwelling with an open front doorway and valid interior path.
	var cottage_cands: Array[Dictionary] = []
	for rec: Dictionary in hamlet.get("placed", []):
		var info: Dictionary = rec.get("info", {})
		if info.is_empty():
			continue
		if String(info.get("builder_source", "")) != "CottageGrammar":
			continue
		var st: Dictionary = rec.get("state", {})
		if bool(st.get("abandoned", false)) or st.get("kind", &"standing") in [&"ruin", &"cleared"]:
			continue
		var doors: Array = info.get("anchors", {}).get(&"doors", [])
		if doors.is_empty():
			continue
		var fp: Rect2i = info.get("ground_footprint", info.get("footprint", Rect2i()))
		if fp.size == Vector2i.ZERO:
			continue
		var fc := fp.get_center()
		var dist_g := Vector2(float(fc.x) - p_green.x, float(fc.y) - p_green.z).length()
		cottage_cands.append({rec = rec, fp = fp, dist = dist_g})
	cottage_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.dist) < float(b.dist))

	var cottage_slot := -1
	var cottage_fp := Rect2i()
	var p_cottage_in := Vector3.INF
	var leg_green_to_cot: PackedVector3Array = PackedVector3Array()
	var leg_cot_to_green: PackedVector3Array = PackedVector3Array()
	for cand: Dictionary in cottage_cands:
		var rec: Dictionary = cand.rec
		var inside := HamletNav.pick_building_stand(nav, rec, 0, p_green, 0, nav_agent, [], 0.0, false)
		if inside == Vector3.INF:
			continue
		var p_in: Dictionary = nav.find_path(p_green, inside, nav_agent)
		var p_out: Dictionary = nav.find_path(inside, p_green, nav_agent)
		if bool(p_in.ok) and bool(p_out.ok):
			cottage_slot = int(rec.slot)
			cottage_fp = cand.fp
			p_cottage_in = inside
			leg_green_to_cot = p_in.points
			leg_cot_to_green = p_out.points
			break

	# Find a reachable village lane destination away from the green and cottage.
	var lane_cands: Array[Dictionary] = []
	for rec: Dictionary in hamlet.get("placed", []):
		if int(rec.slot) == cottage_slot:
			continue
		var info: Dictionary = rec.get("info", {})
		if info.is_empty() or not info.has("street"):
			continue
		var sv: Vector3i = info.street
		var dg := Vector2(float(sv.x) - p_green.x, float(sv.z) - p_green.z).length()
		if dg < 120.0:
			continue
		lane_cands.append({sv = sv, score = absf(dg - 240.0)})
	lane_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.score) < float(b.score))

	var p_lane := Vector3.INF
	var leg_green_to_lane: PackedVector3Array = PackedVector3Array()
	var leg_lane_to_green: PackedVector3Array = PackedVector3Array()
	for lc: Dictionary in lane_cands:
		var sv: Vector3i = lc.sv
		var sn := nav.nearest_stand(Vector3(float(sv.x) + 0.5, float(sv.y), float(sv.z) + 0.5), 14)
		if sn == HamletNav.INVALID_STAND:
			continue
		var pt := Vector3(float(sn.x) + 0.5, float(sn.y), float(sn.z) + 0.5)
		var p_to: Dictionary = nav.find_path(p_green, pt, nav_agent)
		var p_bk: Dictionary = nav.find_path(pt, p_green, nav_agent)
		if bool(p_to.ok) and bool(p_bk.ok):
			p_lane = pt
			leg_green_to_lane = p_to.points
			leg_lane_to_green = p_bk.points
			break

	var leg_spawn_to_green := PackedVector3Array()
	var r_sg: Dictionary = nav.find_path(p_spawn, p_green, nav_agent)
	if bool(r_sg.ok):
		leg_spawn_to_green = r_sg.points
	else:
		leg_spawn_to_green = PackedVector3Array([p_spawn, p_green])

	var tour: Array[Dictionary] = []
	tour.append({tag = "green", goal = p_green, pts = leg_spawn_to_green, sprint = true})
	if not leg_green_to_cot.is_empty():
		tour.append({tag = "cottage", goal = p_cottage_in, pts = leg_green_to_cot, sprint = false})
		tour.append({tag = "return_green", goal = p_green, pts = leg_cot_to_green, sprint = false})
	if not leg_green_to_lane.is_empty():
		tour.append({tag = "lane", goal = p_lane, pts = leg_green_to_lane, sprint = true})
		tour.append({tag = "loop_green", goal = p_green, pts = leg_lane_to_green, sprint = true})

	var total_frames := _sweep_seconds * 60
	var warmup_frames := 30
	var frame_ms := PackedFloat64Array()
	var falls := 0
	var nan_positions := 0
	var uncovered_cols := 0
	var dist_m := 0.0
	var reached_green := false
	var entered_cottage := false
	var returned_green := false
	var walked_lane := false

	var space := world.get_world_3d().direct_space_state
	var leg_i := 0
	var cur_pts: PackedVector3Array = tour[0].pts if not tour.is_empty() else PackedVector3Array()
	var wp_i := 1 if cur_pts.size() > 1 else 0
	var prev_pos := player_actor.global_position
	var stuck_anchor := prev_pos
	var stuck_frames := 0
	var replans := 0
	var prev_usec := Time.get_ticks_usec()

	for f in total_frames:
		var now_usec := Time.get_ticks_usec()
		var dt_ms := float(now_usec - prev_usec) / 1000.0
		prev_usec = now_usec
		if f >= warmup_frames:
			frame_ms.append(dt_ms)

		var pos := player_actor.global_position
		if not pos.is_finite():
			nan_positions += 1
		else:
			var step_d := Vector2(pos.x - prev_pos.x, pos.z - prev_pos.z).length()
			if step_d < 5.0:
				dist_m += step_d
			prev_pos = pos
			if world.out_of_world(pos) != "" or pos.y < world.kill_y:
				falls += 1
			var ray_from := Vector3(pos.x, pos.y + 1.5, pos.z)
			var ray_to := Vector3(pos.x, world.kill_y - 4.0, pos.z)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(ray_from, ray_to, 1)).is_empty():
				uncovered_cols += 1
			if not entered_cottage and cottage_fp.size != Vector2i.ZERO:
				var pv := world.vox(pos)
				if cottage_fp.grow(-2).has_point(Vector2i(floori(pv.x), floori(pv.z))):
					entered_cottage = true

		for npc: HamletNpcActor in npc_actors:
			if is_instance_valid(npc) and not npc.global_position.is_finite():
				nan_positions += 1

		# Drive live PlayerController along current tour leg.
		Input.action_release(&"jump")
		if not tour.is_empty() and pos.is_finite():
			var leg: Dictionary = tour[leg_i]
			while wp_i < cur_pts.size():
				var wp_w := world.world_pos(cur_pts[wp_i])
				var fl := Vector2(wp_w.x - pos.x, wp_w.z - pos.z).length()
				var dy := absf(wp_w.y - pos.y)
				if fl < 0.45 and dy < 1.3:
					wp_i += 1
				else:
					break
			if wp_i >= cur_pts.size():
				var tag := String(leg.tag)
				var goal_w := world.world_pos(leg.goal as Vector3)
				var near_goal := Vector2(pos.x - goal_w.x, pos.z - goal_w.z).length() < 2.2
				if tag == "green" and near_goal:
					reached_green = true
				elif tag == "return_green" and near_goal:
					returned_green = true
				elif tag == "lane" and near_goal:
					walked_lane = true
				leg_i += 1
				if leg_i >= tour.size():
					# Loop lane <-> green to stay continuously moving until `seconds` finishes.
					leg_i = maxi(0, tour.size() - 2)
				cur_pts = tour[leg_i].pts
				wp_i = 1 if cur_pts.size() > 1 else 0
				stuck_anchor = pos
				stuck_frames = 0
				replans = 0
			if wp_i < cur_pts.size():
				var tgt_w := world.world_pos(cur_pts[wp_i])
				var d := Vector3(tgt_w.x - pos.x, 0.0, tgt_w.z - pos.z)
				if d.length_squared() > 1e-4:
					player_ctrl.cam_yaw = atan2(-d.x, -d.z)
					player_ctrl.cam_pitch = 0.0
				Input.action_press(&"move_forward")
				var use_sprint := bool(tour[leg_i].sprint) and d.length() > 0.9
				if use_sprint:
					Input.action_press(&"sprint")
				else:
					Input.action_release(&"sprint")
				if Vector2(pos.x - stuck_anchor.x, pos.z - stuck_anchor.z).length() > 0.25:
					stuck_anchor = pos
					stuck_frames = 0
				else:
					stuck_frames += 1
					if stuck_frames == 24 or stuck_frames == 54:
						Input.action_press(&"jump")
					elif stuck_frames >= 80:
						# Replan smoothly from current physical stand if an NPC or lip temporarily deflected us.
						var cur_sn := nav.nearest_stand(world.vox(pos), 10)
						if cur_sn != HamletNav.INVALID_STAND and replans < 2:
							var repl: Dictionary = nav.find_path(Vector3(float(cur_sn.x) + 0.5, float(cur_sn.y), float(cur_sn.z) + 0.5),
									tour[leg_i].goal as Vector3, nav_agent)
							if bool(repl.ok) and (repl.points as PackedVector3Array).size() >= 2:
								cur_pts = repl.points
								wp_i = 1
								replans += 1
						elif wp_i + 1 < cur_pts.size():
							wp_i += 1
						stuck_anchor = pos
						stuck_frames = 0

		await get_tree().physics_frame

	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	Input.action_release(&"jump")

	var respawns := world.respawns
	var med_ms := 0.0
	var p99_ms := 0.0
	var worst_ms := 0.0
	if not frame_ms.is_empty():
		var sorted := frame_ms.duplicate()
		sorted.sort()
		med_ms = sorted[sorted.size() / 2]
		p99_ms = sorted[mini(sorted.size() - 1, int(ceil(float(sorted.size()) * 0.99)) - 1)]
		worst_ms = sorted[sorted.size() - 1]

	if falls > 0:
		reasons.append("falls=%d" % falls)
	if respawns > 0:
		reasons.append("respawns=%d" % respawns)
	if nan_positions > 0:
		reasons.append("nan=%d" % nan_positions)
	if uncovered_cols > 0:
		reasons.append("uncovered=%d" % uncovered_cols)
	if not reached_green:
		reasons.append("green_unreached")
	if not entered_cottage:
		reasons.append("cottage_not_entered")
	if not returned_green:
		reasons.append("return_green_unreached")
	if not walked_lane:
		reasons.append("lane_unwalked")
	if dist_m < 20.0:
		reasons.append("dist=%.1fm<20m" % dist_m)

	var ok := reasons.is_empty()
	var suffix := "" if ok else (" reasons=[%s]" % ", ".join(reasons))  # l10n: ok (a line of the log)
	print("HAMLET_SWEEP %s settlement=%s(s%d) seed=%d ignite=%d buildings=%d residents=%d frames=%d dist=%.1fm cottage_slot=%d entered=%s green=%s ret_green=%s lane=%s falls=%d respawns=%d nan=%d uncovered=%d med=%.2fms p99=%.2fms worst=%.2fms%s" % [
		"PASS" if ok else "FAIL", settlement_name, hamlet_settlement, hamlet_seed, ignite_year, buildings, residents,
		total_frames, dist_m, cottage_slot, str(entered_cottage), str(reached_green), str(returned_green),
		str(walked_lane), falls, respawns, nan_positions, uncovered_cols, med_ms, p99_ms, worst_ms, suffix
	])
	get_tree().quit(0 if ok else 1)
