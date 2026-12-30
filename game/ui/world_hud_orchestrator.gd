class_name WorldHudOrchestrator
extends CanvasLayer
## Reusable Per-Slot World HUD Orchestrator (docs/UI_STYLE.md §9, docs/UI_SCREENS.md).
##
## Drop-in HUD shell for ANY playable RealmGDX world scene (Inn, Hamlet, Living Valley, Open World):
##   - CalendarHud       (top-right canonical Realm clock, season, place, festival & weather)
##   - NoticeToastBar    (top-right strictly underneath CalendarHud; live toasts + arrival digest)
##   - OnboardingOverlay (bottom-left non-blocking literary arrival beats & one-shot hints)
##   - PlayerScreensHost (center modal 10-screen unified host with 2-tier Cinzel tab bar)
##   - DevConsole        (top-center drop-down toggled by canonical `dev_console` InputMap action)
##
## Guarantees:
##   - Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int` with ZERO player singletons.
##     Slot 0 and Slot 1 can run independent WorldHudOrchestrator trees simultaneously with zero bleed.
##   - Automatic mutual suppression: opening Dialogue, PauseMenu, DevConsole, or any of the 10
##     PlayerScreens cleanly suppresses OnboardingOverlay, NoticeToastBar, and registered HUD prompts,
##     and restores them the instant all blocking modals close.
##   - Strictly InputMap / InputBinder action routing (ZERO raw KEY_* / MOUSE_BUTTON_* checks).
##   - Strictly upright Controls (rotation == 0.0) and zero overlap between CalendarHud & NoticeToastBar.

signal modal_state_changed(player_slot: int, state: Dictionary)
signal screen_opened(player_slot: int, screen_id: StringName)
signal screen_closed(player_slot: int, prev_screen_id: StringName)
signal dev_console_toggled(player_slot: int, is_open: bool)
signal suppression_changed(player_slot: int, hud_suppressed: bool, reasons: Array[StringName])
signal photo_mode_toggled(player_slot: int, is_active: bool)
signal music_mood_changed(player_slot: int, prev_mood: StringName, next_mood: StringName)
signal theme_changed(player_slot: int, theme_id: String, pack: Dictionary)
signal weather_changed(player_slot: int, weather_state: String, snapshot: Dictionary)
signal codex_toggled(player_slot: int, is_open: bool)
signal notice_board_toggled(player_slot: int, is_open: bool)
signal atlas_toggled(player_slot: int, is_open: bool)
signal soundscape_changed(player_slot: int, state: Dictionary)
signal season_almanac_toggled(player_slot: int, expanded: bool)
signal ui_audio_played(player_slot: int, action: StringName, receipt: Dictionary)
signal perf_telemetry_toggled(player_slot: int, enabled: bool)
signal locale_changed(player_slot: int, locale: String, rebound_count: int)
signal interaction_card_toggled(player_slot: int, is_open: bool)
signal interaction_card_choice(player_slot: int, choice_id: String)
## The card was handed from one presenter to another without closing (previous may be null).
signal interaction_card_owner_changed(player_slot: int, previous_owner: Object, new_owner: Object)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const CalendarHudT := preload("res://ui/calendar_hud.gd")
const LandOf := preload("res://world/region/land_of.gd")
const CalendarSeasonHudT := preload("res://ui/hud/calendar_season_hud.gd")
const ConfigOverrideValidatorT := preload("res://core/config_override_validator.gd")
const NoticeToastBarT := preload("res://ui/notice_toast_bar.gd")
const OnboardingOverlayT := preload("res://ui/screens/onboarding_overlay.gd")
const OurWorldNamesT := preload("res://ui/kit/our_world_names.gd")
const PlayerScreensHostT := preload("res://ui/screens/player_screens_host.gd")
const DevConsoleT := preload("res://ui/dev_console.gd")
const DevGateT := preload("res://core/dev_gate.gd")
const AdaptiveMusicT := preload("res://polish/adaptive_music.gd")
const PhotoModeT := preload("res://polish/photo_mode.gd")
const AccessibilityVerifierT := preload("res://polish/accessibility_verifier.gd")
const MinSpecSignoffT := preload("res://polish/min_spec_signoff.gd")
const SpatialAcousticsT := preload("res://audio/soundscape/spatial_acoustics_director.gd")
const WorldCodexModelT := preload("res://ui/codex/world_codex_model.gd")
const WorldCodexScreenT := preload("res://ui/codex/world_codex_screen.gd")
const RumourContractEngineT := preload("res://quests/emergent/rumour_contract_engine.gd")
const NoticeBoardViewT := preload("res://quests/emergent/notice_board_view.gd")
const AtlasCompassOverlayT := preload("res://ui/hud/atlas_compass_overlay.gd")
const PerfTelemetryHudT := preload("res://polish/perf_telemetry_hud.gd")
const L10nRuntimeBridgeT := preload("res://ui/l10n_runtime_bridge.gd")
const UiWindowT := preload("res://ui/kit/ui_window.gd")
const UiArtT := preload("res://ui/kit/ui_art.gd")
const PadNavT := preload("res://ui/kit/pad_nav.gd")
const UiMetricsT := preload("res://ui/kit/ui_metrics.gd")
const HudLayoutT := preload("res://ui/kit/hud_layout.gd")
const InteractionCardT := preload("res://ui/interaction_card.gd")
## Codex, atlas and notice board share one window size (docs/UI_GODOT_AUDIT_SPEC.md 3.7): the world stays visible round it.
const SURFACE_WINDOW_MAX := Vector2(1180.0, 780.0)
const SURFACE_WINDOW_MATERIAL := "forge_iron"   # the hub's frame (PlayerScreensHost.WINDOW_MATERIAL)
const SURFACE_SCRIM_ALPHA := 0.45

const DEV_CONSOLE_ACTION := &"dev_console"
const PHOTO_MODE_ACTION := &"debug_freecam_toggle"
const PERF_TELEMETRY_ACTION := &"debug_render_overlay"
const ATLAS_MAP_ACTION := &"open_map"
const CLOSE_ACTIONS: Array[StringName] = [&"menu_back", &"ui_cancel"]

var player_slot: int = 0
## The dev console exists for debug builds only (DevGate; slice plan Q8). A release export can never open it.
var allow_dev_console: bool = DevGateT.dev_tools_enabled()
var allow_photo_mode: bool = true
var allow_perf_telemetry: bool = DevGateT.dev_tools_enabled()   # the frame-time readout is a developer tool
var exclusive_modals: bool = true
var manage_mouse_mode: bool = true
var hide_calendar_in_modals: bool = false
var show_ambient_calendar_hud: bool = false
var route_open_map_to_atlas: bool = false
var chart_says := Callable()              # what the drawn chart says of the ground underfoot (AtlasCompassOverlay.chart_says)
var show_atlas_pill: bool = false
var show_season_calendar_hud: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0

var hud_root: Control
var calendar_hud: CalendarHud
var calendar_season_hud: CalendarSeasonHud = null
var config_validator: ConfigOverrideValidator = null
var audio_bridge: WorldAudioBridge = null
var notice_toast_bar: NoticeToastBar
var onboarding_overlay: OnboardingOverlay
var screens_host: PlayerScreensHost
var dev_console: DevConsole
var music_director: AdaptiveMusicDirector
var acoustics_director: SpatialAcousticsDirector
var photo_mode: PhotoModeController
var perf_telemetry_hud: PerfTelemetryHud = null
var l10n_bridge: L10nRuntimeBridge = null
var codex_model: WorldCodexModel = null
var codex_screen: WorldCodexScreen = null
var rumour_engine: RumourContractEngine = null
var notice_board_view: NoticeBoardView = null
var atlas_overlay: AtlasCompassOverlay = null
var atlas_status_pill: PanelContainer = null
var festival_sim: FestivalTourneySim = null
var fauna_sim: FaunaEcologySim = null
var herbalism_sim: HerbalismSim = null
var caravan_sim: CaravanRouteSim = null

# Wave 4 live living-world subsystems (lazily instantiated per world, freed cleanly on teardown)
var cartography_sim: CartographySim = null
var astronomy_sim: AstronomyOmensSim = null
var craft_guild_sim: CraftGuildSim = null
var mercenary_sim: MercenaryCompanySim = null
var library_sim: LibraryPressSim = null
var auction_sim: MarketAuctionSim = null
var estate_sim: ManorEstateSim = null
var stables_sim: StablesFalconrySim = null
var underworld_sim: UnderworldHeistSim = null
var academy_sim: ArcaneAcademySim = null
var mining_sim: MiningFoundrySim = null
var dynasty_sim: NobleDynastySim = null
var road_director: RoadEncounterDirector = null

var theme_registry: ThemeRegistry = null
var active_theme_id: String = ThemeData.DEFAULT_ID
var m9_world: M9WorldState = null
var livelihoods: LivelihoodsSession = null
var m13_session: M13Session = null
var weather_sim: WeatherClimateSim = null
var atmosphere_rig: AtmosphereRig = null
var post_m14: PostM14Session = null

var _built: bool = false
var _dialogue_open: bool = false
var _pause_open: bool = false
var _dev_console_open: bool = false
var _photo_mode_open: bool = false
var _codex_open: bool = false
var _notice_board_open: bool = false
var _atlas_open: bool = false
var _hud_suppressed: bool = false
var _syncing_modals: bool = false
var _prev_console_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _photo_prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _photo_prev_ctrl_enabled: bool = true
var _photo_ctrl_touched: bool = false
var _photo_hidden_layers: Array[CanvasLayer] = []
var _photo_hidden_saved: Dictionary = {}

var _input_binder: InputBinder = null
var _prefs_store: ClientPrefsStore = null
var _notice_feed: NoticeFeed = null
var _sound_bank: SoundBank = null
var _caption_strip: CaptionStrip = null
var _codex_overlay: Control = null
var _codex_skin_id: String = "hearthfolk"
var _notice_board_overlay: Control = null
var _atlas_pill_btn: Button = null
var _atlas_action_catcher: Node = null
var _atlas_scout_step: int = 0
var _astro_preview_tick: int = -1
var _last_atlas_pill_sig: String = ""
var _player_grid_provider: Callable = Callable()
var _active_biome_id: String = "temperate_meadow"
var _soundscape_biome_override: String = ""
var _soundscape_preset_override: StringName = &""
var _soundscape_has_hearth: bool = false
var _last_place_name: String = ""
var _last_calendar_extra: Dictionary = {}
var _last_music_context: Dictionary = {}
var _music_manual_override: bool = false
var _photo_anchor_provider: Callable = Callable()
var _on_theme_changed_cb: Callable = Callable()
var _on_needs_mode_cb: Callable = Callable()
var _on_weather_changed_cb: Callable = Callable()
var _valley_session_ref: ValleySession = null
var _chronicle_ref: Object = null
var _settlement_id_ref: int = 1
var _post_m14_seeded: bool = false
var _post_m14_epoch_captured: bool = false
var _pillar_sims: Dictionary = {}
var _last_ui_audio_receipt: Dictionary = {}
var _ui_audio_play_count: int = 0
var _season_hud_culture_override: String = ""
var _season_hud_host: VBoxContainer = null

var _prompt_nodes: Array[Control] = []
var _prompt_saved_visible: Dictionary = {}    # instance_id (int) -> bool
var _connected_dialogue: Node = null
var _talk_panels: Array = []           # every panel a talk of this HUD may open in: the town's and the country's have one each
var _connected_pause: Node = null
var _window_layer: CanvasLayer = null    # layer 30: codex, atlas, notice board, interaction card
var _dev_layer: CanvasLayer = null       # layer 60: dev console (developer toggle only)
var _atlas_window: Control = null
var interaction_card: Control = null
var _card_open: bool = false
## Who is showing something on the card (the `owner` given in the spec), so several world systems can share it.
var interaction_card_owner: Object = null
var _caption_suppressed_by_window: bool = false
var _text_floor_pending: bool = false
var _tree_hooked: bool = false


func _init() -> void:
	layer = 20


## P1 perf: where _ensure_built and bind_world spend their time (ms per part, last call). _pm() marks a part's end.
var build_ms := {}
var _pm_t := 0


func _pm(tag: String) -> void:
	var now := Time.get_ticks_usec()
	if _pm_t > 0 and tag != "":
		build_ms[tag] = float(build_ms.get(tag, 0.0)) + (now - _pm_t) / 1000.0
	_pm_t = now


func _ready() -> void:
	name = "WorldHudOrchestrator"
	if not staged_build:
		_ensure_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	_layout_hud()
	_sync_suppression()


func _exit_tree() -> void:
	if not _loop_prewarm.is_empty():          # P1 perf: never leave the soundscape worker running past us
		WorkerThreadPool.wait_for_task_completion(int(_loop_prewarm["task"]))
		_loop_prewarm = {}
	prepare_for_teardown()


## Clean zero-leak teardown hook (stops AdaptiveMusic, tears down PhotoMode, releases refs -> 0 orphans).
func prepare_for_teardown() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)
	if photo_mode != null and is_instance_valid(photo_mode):
		if photo_mode.active:
			photo_mode.deactivate()
		photo_mode.teardown()
	_photo_mode_open = false
	_restore_photo_hidden_layers()
	_photo_hidden_layers.clear()
	_photo_hidden_saved.clear()
	if perf_telemetry_hud != null and is_instance_valid(perf_telemetry_hud):
		if perf_telemetry_hud.hud_toggled.is_connected(_on_perf_telemetry_hud_toggled):
			perf_telemetry_hud.hud_toggled.disconnect(_on_perf_telemetry_hud_toggled)
		perf_telemetry_hud.teardown()
	if l10n_bridge != null:
		if l10n_bridge.locale_changed.is_connected(_on_l10n_bridge_locale_changed):
			l10n_bridge.locale_changed.disconnect(_on_l10n_bridge_locale_changed)
		l10n_bridge.unbind_subtree(self)
		l10n_bridge.unbind_slot(player_slot)
		l10n_bridge.prune_dead_bindings()
		l10n_bridge = null
	if music_director != null and is_instance_valid(music_director):
		music_director.teardown(false)
	if acoustics_director != null and is_instance_valid(acoustics_director):
		acoustics_director.teardown(false)
	_teardown_codex_overlay()
	_teardown_notice_board_overlay()
	_teardown_atlas_overlay()
	_teardown_interaction_card()
	_unhook_tree_for_text_floor()
	_text_floor_pending = false
	if calendar_season_hud != null and is_instance_valid(calendar_season_hud):
		calendar_season_hud.teardown()
	_season_hud_host = null
	if dev_console != null and is_instance_valid(dev_console):
		dev_console.clear_subsystems()
	for psim_v: Variant in _pillar_sims.values():
		if psim_v is Object and (psim_v as Object).has_method(&"detach_audio"):
			(psim_v as Object).call(&"detach_audio")
	_pillar_sims.clear()
	_last_ui_audio_receipt.clear()
	_ui_audio_play_count = 0
	_season_hud_culture_override = ""
	audio_bridge = null
	config_validator = null
	codex_model = null
	rumour_engine = null
	festival_sim = null
	fauna_sim = null
	herbalism_sim = null
	caravan_sim = null
	cartography_sim = null
	astronomy_sim = null
	craft_guild_sim = null
	mercenary_sim = null
	library_sim = null
	auction_sim = null
	estate_sim = null
	stables_sim = null
	underworld_sim = null
	academy_sim = null
	mining_sim = null
	dynasty_sim = null
	road_director = null
	_player_grid_provider = Callable()
	_astro_preview_tick = -1
	_atlas_scout_step = 0
	_last_atlas_pill_sig = ""
	_sound_bank = null
	_caption_strip = null
	_connected_dialogue = null
	_talk_panels.clear()
	_connected_pause = null
	_photo_anchor_provider = Callable()
	_on_theme_changed_cb = Callable()
	_on_needs_mode_cb = Callable()
	_on_weather_changed_cb = Callable()
	_valley_session_ref = null
	_chronicle_ref = null
	m9_world = null
	livelihoods = null
	m13_session = null
	weather_sim = null
	atmosphere_rig = null
	post_m14 = null
	_post_m14_seeded = false
	_post_m14_epoch_captured = false


## P1 perf (first-look, round six): the HUD's parts in order, one a call of `build_step()` when a scene builds it
## behind play (`staged_build`: the inn's step inn.people_whud_node was 72-107 ms in one frame). `_ensure_built()`
## still builds whatever is left at once, so every caller that needs the HUD gets all of it.
const _EB_PARTS: Array[StringName] = [&"_eb_frame", &"_eb_calendar_toasts", &"_eb_screens_host", &"_eb_dev_console",
	&"_eb_pill", &"_eb_season", &"_eb_wiring_music", &"_eb_acoustics", &"_eb_photo", &"_eb_perf_l10n", &"_eb_console"]

## Set before the node enters the tree: `_ready` leaves the parts to `build_step()`.
var staged_build := false
var _eb_next := 0
var _eb_running := false


func _ensure_built() -> void:
	if _built or _eb_running:
		return
	while not build_step():
		pass


## Builds the HUD's next part. True once all are built (then the layout and the suppression are applied).
func build_step() -> bool:
	if _built:
		return true
	if _eb_running:
		return false
	_eb_running = true
	OurWorldNamesT.ensure()
	var part: StringName = _EB_PARTS[_eb_next]
	_eb_next += 1
	_pm("")
	call(part)
	_eb_running = false
	if _eb_next < _EB_PARTS.size():
		return false
	_built = true
	if is_inside_tree() and staged_build:
		_layout_hud()
		_sync_suppression()
	return true


func _eb_frame() -> void:
	hud_root = Control.new()
	hud_root.name = "HudRoot"
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.focus_mode = Control.FOCUS_NONE
	hud_root.rotation = 0.0
	add_child(hud_root)

	# Windows draw above the HUD and the dialogue panel, developer surfaces above everything (UiMetrics layers).
	_window_layer = CanvasLayer.new()
	_window_layer.name = "WindowLayer"
	_window_layer.layer = UiMetricsT.LAYER_WINDOW
	add_child(_window_layer)
	_dev_layer = CanvasLayer.new()
	_dev_layer.name = "DevLayer"
	_dev_layer.layer = UiMetricsT.LAYER_DEV
	add_child(_dev_layer)
	if not visibility_changed.is_connected(_on_self_visibility_changed):
		visibility_changed.connect(_on_self_visibility_changed)

	# 1. Non-blocking OnboardingOverlay (bottom-left)
	onboarding_overlay = OnboardingOverlayT.new()
	onboarding_overlay.name = "OnboardingOverlay"
	onboarding_overlay.player_slot = player_slot
	onboarding_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	onboarding_overlay.rotation = 0.0
	hud_root.add_child(onboarding_overlay)
	_pm("eb.onboarding")


func _eb_calendar_toasts() -> void:
	# 2. CalendarHud (hidden by default during ambient play; dates/season/weather live in Journal/Almanac modals)
	calendar_hud = CalendarHudT.new()
	calendar_hud.name = "CalendarHud"
	calendar_hud.player_slot = player_slot
	calendar_hud.rotation = 0.0
	calendar_hud.visible = show_ambient_calendar_hud
	hud_root.add_child(calendar_hud)

	# 3. NoticeToastBar (positioned cleanly underneath CalendarHud)
	notice_toast_bar = NoticeToastBarT.new()
	notice_toast_bar.name = "NoticeToastBar"
	notice_toast_bar.player_slot = player_slot
	notice_toast_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	notice_toast_bar.rotation = 0.0
	hud_root.add_child(notice_toast_bar)
	_pm("eb.calendar_toasts")


func _eb_screens_host() -> void:
	# 4. Unified 10-Screen PlayerScreensHost (modal center)
	screens_host = PlayerScreensHostT.new()
	screens_host.name = "PlayerScreensHost"
	screens_host.player_slot = player_slot
	screens_host.manage_mouse_mode = manage_mouse_mode
	screens_host.set_m7_tabs_enabled(true)
	screens_host.rotation = 0.0
	hud_root.add_child(screens_host)
	_pm("eb.screens_host")


func _eb_dev_console() -> void:
	# 5. Drop-down DevConsole (top-center, hidden by default)
	dev_console = DevConsoleT.new()
	dev_console.name = "DevConsole"
	dev_console.player_slot = player_slot
	dev_console.visible = false
	dev_console.rotation = 0.0
	_dev_layer.add_child(dev_console)
	_pm("eb.dev_console")


func _eb_pill() -> void:
	# 5B. Subtle top-center Astronomy Moon/Weather & Cartography Coords Pill (hidden unless enabled)
	atlas_status_pill = PanelContainer.new()
	atlas_status_pill.name = "AstronomyCartographyPill"
	atlas_status_pill.visible = false
	atlas_status_pill.rotation = 0.0
	atlas_status_pill.mouse_filter = Control.MOUSE_FILTER_PASS
	atlas_status_pill.theme = UiArtT.theme("hud_iron", text_scale)
	atlas_status_pill.add_theme_stylebox_override(&"panel", _atlas_pill_stylebox(Color.WHITE))
	hud_root.add_child(atlas_status_pill)

	_atlas_pill_btn = Button.new()
	_atlas_pill_btn.name = "AtlasPillButton"
	_atlas_pill_btn.flat = true
	_atlas_pill_btn.focus_mode = Control.FOCUS_NONE
	_atlas_pill_btn.text = ScreenWords.w("hud.full_moon_clear")
	_atlas_pill_btn.clip_text = true
	_atlas_pill_btn.add_theme_font_size_override(&"font_size", UiMetricsT.font(14.0, UiMetricsT.hud_text_scale(text_scale), UiMetricsT.FLOOR_HUD_NUMBER))
	_atlas_pill_btn.add_theme_color_override(&"font_color", UiArtT.ink("hud_iron"))
	_atlas_pill_btn.add_theme_color_override(&"font_hover_color", UiArtT.accent("hud_iron"))
	_atlas_pill_btn.add_theme_color_override(&"font_pressed_color", UiArtT.accent("hud_iron"))
	for sb_name: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		_atlas_pill_btn.add_theme_stylebox_override(sb_name, StyleBoxEmpty.new())
	UiArtT.outline_label(_atlas_pill_btn, 4)
	_atlas_pill_btn.rotation = 0.0
	_atlas_pill_btn.pressed.connect(func() -> void: toggle_atlas())
	atlas_status_pill.add_child(_atlas_pill_btn)
	_pm("eb.pill")


func _eb_season() -> void:
	# 5B2. Live G-48 Culture-Skinned Seasonal Calendar, Lunar & Holiday HUD Ribbon (mounted inside a VBoxContainer host)
	_season_hud_host = VBoxContainer.new()
	_season_hud_host.name = "CalendarSeasonHudHost"
	_season_hud_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_season_hud_host.rotation = 0.0
	_season_hud_host.visible = false
	hud_root.add_child(_season_hud_host)

	calendar_season_hud = CalendarSeasonHudT.new(player_slot, "hearthfolk", "hearthfolk", 4242, 1)
	calendar_season_hud.name = "CalendarSeasonHud"
	calendar_season_hud.ui_scale = 0.85
	calendar_season_hud.text_scale = 0.85
	calendar_season_hud.rotation = 0.0
	calendar_season_hud.visible = false
	calendar_season_hud.almanac_toggled.connect(_on_season_almanac_toggled)
	_season_hud_host.add_child(calendar_season_hud)
	_pm("eb.season")


func _eb_wiring_music() -> void:
	# 5C. Canonical InputMap action catcher mounted after PlayerScreensHost so `open_map` routes
	# cleanly to AtlasCompassOverlay when `route_open_map_to_atlas == true` (ZERO raw keys!).
	_atlas_action_catcher = _AtlasActionCatcher.new(self)
	_atlas_action_catcher.name = "AtlasActionCatcher"
	hud_root.add_child(_atlas_action_catcher)

	# Wire internal cross-widget coordination
	screens_host.screen_opened.connect(_on_screens_host_opened)
	screens_host.screen_closed.connect(_on_screens_host_closed)
	dev_console.console_toggled.connect(_on_dev_console_toggled)

	dev_console.register_callback("on_skin", func(skin_id: String, rot: bool) -> void:
		var is_dark: bool = (skin_id == "dark")
		set_culture_context(skin_id, skin_id, is_dark, rot)
	)
	dev_console.register_callback("on_tick", func(_delta: int, new_tick: int) -> void:
		update_calendar_from_tick(new_tick, _last_place_name, _last_calendar_extra)
	)
	dev_console.register_callback("on_deed", func(sl: int, _dk: String, _ctx: Dictionary) -> void:
		if sl == player_slot and notice_toast_bar != null:
			notice_toast_bar.poll()
	)
	dev_console.register_callback("on_notice", func(sl: int, _nk: String, _ctx: Dictionary) -> void:
		if sl == player_slot and notice_toast_bar != null:
			notice_toast_bar.poll()
	)

	# 6. Live M14 AdaptiveMusicDirector (per-slot SoundBank + ClientPrefsStore bound)
	music_director = AdaptiveMusicT.new()
	music_director.name = "AdaptiveMusicDirector"
	add_child(music_director)
	music_director.state_changed.connect(_on_music_state_changed)
	_pm("eb.callbacks_music")


func _eb_acoustics() -> void:
	# 7. Live 37-Biome SpatialAcousticsDirector (reverb/LPF bus effects + CaptionStrip + Weather coupling)
	var was_muted_ac := AudioServer.is_bus_mute(0)
	acoustics_director = SpatialAcousticsT.new()
	acoustics_director.name = "SpatialAcousticsDirector"
	acoustics_director.auto_tick = true
	add_child(acoustics_director)
	if was_muted_ac or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	_pm("eb.acoustics")


func _eb_photo() -> void:
	# 8. Live M14 PhotoModeController (UiSkin neutral HUD + bounded free-orbit camera)
	photo_mode = PhotoModeT.new()
	photo_mode.name = "PhotoModeController"
	photo_mode.player_slot = player_slot
	add_child(photo_mode)
	photo_mode.mode_toggled.connect(_on_photo_mode_toggled)
	_pm("eb.photo")


func _eb_perf_l10n() -> void:
	# 8B. Live Wave 7/8 PerfTelemetryHud (hidden by default; toggled via canonical `debug_render_overlay` or `perf`)
	perf_telemetry_hud = PerfTelemetryHudT.new(player_slot)
	perf_telemetry_hud.name = "PerfTelemetryHud"
	perf_telemetry_hud.set_process_unhandled_input(false)
	perf_telemetry_hud.set_hud_enabled(false, player_slot)
	perf_telemetry_hud.visible = false
	add_child(perf_telemetry_hud)
	if not perf_telemetry_hud.hud_toggled.is_connected(_on_perf_telemetry_hud_toggled):
		perf_telemetry_hud.hud_toggled.connect(_on_perf_telemetry_hud_toggled)

	# 8C. Live Wave 7/8 L10nRuntimeBridge (per-slot isolated locale hot-swapper, default `en`)
	l10n_bridge = L10nRuntimeBridgeT.new(null, true)
	if not l10n_bridge.locale_changed.is_connected(_on_l10n_bridge_locale_changed):
		l10n_bridge.locale_changed.connect(_on_l10n_bridge_locale_changed)
	_pm("eb.perf_l10n")


func _eb_console() -> void:
	# 9. Register interactive M9-M14, Wave 3, Wave 4, Wave 5, Wave 6 & Wave 8 DevConsole commands & live subsystems
	_register_m9_m14_console_commands()
	_register_wave3_console_commands()
	_register_wave4_console_commands()
	_register_wave5_console_commands()
	_register_wave6_console_commands()
	_register_wave8_console_commands()
	_pm("eb.console_commands")


# ------------------------------------------------------------------------------
# World Binding & Per-Slot Configuration (ZERO player singletons)
# ------------------------------------------------------------------------------

## Binds all 5 HUD layers for one `player_slot` from a unified scene context Dictionary.
func bind_world(ctx: Dictionary) -> void:
	_ensure_built()
	_pm("")
	player_slot = int(ctx.get("player_slot", player_slot))
	if ctx.has("allow_dev_console"):
		allow_dev_console = bool(ctx["allow_dev_console"])
	allow_dev_console = allow_dev_console and DevGateT.dev_tools_enabled()
	if ctx.has("allow_photo_mode"):
		allow_photo_mode = bool(ctx["allow_photo_mode"])
	if ctx.has("allow_perf_telemetry"):
		allow_perf_telemetry = bool(ctx["allow_perf_telemetry"])
	allow_perf_telemetry = allow_perf_telemetry and DevGateT.dev_tools_enabled()
	if ctx.has("manage_mouse_mode"):
		manage_mouse_mode = bool(ctx["manage_mouse_mode"])
	if ctx.has("route_open_map_to_atlas"):
		route_open_map_to_atlas = bool(ctx["route_open_map_to_atlas"])
	# Diegetic HUD Detox: ambient atlas pill, seasonal banner, and corner calendar card stay hidden
	# during ambient walking (even when legacy scenes pass show_atlas_pill / show_season_calendar_hud).
	# Date, season, weather, atlas, codex & notices open cleanly inside on-demand modals.
	show_atlas_pill = bool(ctx.get("force_ambient_atlas_pill", false))
	show_season_calendar_hud = bool(ctx.get("force_ambient_season_hud", false))
	show_ambient_calendar_hud = bool(ctx.get("show_ambient_calendar_hud", false))
	if ctx.get("config_validator") is ConfigOverrideValidator:
		config_validator = ctx["config_validator"] as ConfigOverrideValidator
	elif config_validator == null and get_parent() != null and get_parent().get("config_validator") is ConfigOverrideValidator:
		config_validator = get_parent().get("config_validator") as ConfigOverrideValidator
	if ctx.get("audio_bridge") is WorldAudioBridge:
		audio_bridge = ctx["audio_bridge"] as WorldAudioBridge
	elif audio_bridge == null and get_parent() != null and get_parent().get("audio_bridge") is WorldAudioBridge:
		audio_bridge = get_parent().get("audio_bridge") as WorldAudioBridge
	if ctx.get("player_grid_provider") is Callable:
		_player_grid_provider = ctx["player_grid_provider"] as Callable
		screens_host.manage_mouse_mode = manage_mouse_mode
	if ctx.has("hide_calendar_in_modals"):
		hide_calendar_in_modals = bool(ctx["hide_calendar_in_modals"])
	if ctx.has("text_scale"):
		text_scale = clampf(float(ctx["text_scale"]), 0.75, 1.75)
	if ctx.has("viewport_h"):
		viewport_h_override = int(ctx["viewport_h"])

	var gs: GameSession = ctx.get("game_session", null) as GameSession
	var chronicle: Object = ctx.get("chronicle", null)
	if chronicle == null and gs != null and gs.is_chronicle_ready():
		chronicle = gs.chronicle
	var nf: NoticeFeed = ctx.get("notice_feed", null) as NoticeFeed
	if nf == null and gs != null:
		nf = gs.notice_feed
	_notice_feed = nf

	var prefs: ClientPrefsStore = ctx.get("prefs_store", null) as ClientPrefsStore
	if prefs != null:
		_prefs_store = prefs
		apply_client_prefs(prefs)
	var binder: InputBinder = ctx.get("input_binder", null) as InputBinder
	if binder != null:
		_input_binder = binder
		screens_host.set_input_binder(binder)
		if bool(ctx.get("apply_input_map", false)):
			binder.apply_slot_to_input_map(player_slot)

	var origin_c: String = String(ctx.get("origin_culture", screens_host.origin_culture))
	var setl_c: String = String(ctx.get("settlement_culture", ctx.get("merchant_culture", screens_host.settlement_culture)))
	var dark_on: bool = bool(ctx.get("is_dark_place", ctx.get("dark_place", false)))
	var rot_on: bool = bool(ctx.get("is_rot_site", ctx.get("rot_site", false)))
	var place_kind: String = String(ctx.get("place_kind", ""))
	if place_kind != "" and not dark_on:
		var skin_ctx := {"place_kind": place_kind, "rot_site": rot_on}
		dark_on = UiSkin.resolve_skin_id("hud", skin_ctx) == "dark"
		rot_on = rot_on or UiSkin.is_rot_ground_context("hud", skin_ctx)

	# 1. PlayerScreensHost (always all 10 tabs in WorldHudOrchestrator)
	var host_ctx: Dictionary = ctx.duplicate(false)
	host_ctx["player_slot"] = player_slot
	host_ctx["chronicle"] = chronicle
	host_ctx["notice_feed"] = nf
	host_ctx["origin_culture"] = origin_c
	host_ctx["settlement_culture"] = setl_c
	host_ctx["is_dark_place"] = dark_on
	host_ctx["is_rot_site"] = rot_on
	host_ctx["text_scale"] = text_scale
	if viewport_h_override > 0:
		host_ctx["viewport_h"] = viewport_h_override
	host_ctx["enable_m7_tabs"] = true
	screens_host.set_m7_tabs_enabled(true)
	_pm("bw.prefs_binder")
	screens_host.bind_all(host_ctx)
	_pm("bw.screens_bind_all")

	# 2. CalendarHud
	calendar_hud.player_slot = player_slot
	calendar_hud.set_text_scale(text_scale)
	if ctx.has("days_per_season") or ctx.has("leap_interval_years"):
		calendar_hud.set_calendar_rules(
			int(ctx.get("days_per_season", CalendarHud.DEFAULT_DAYS_PER_SEASON)),
			int(ctx.get("leap_interval_years", 0))
		)
	calendar_hud.set_dark_override(dark_on, rot_on)
	var place_name: String = String(ctx.get("place_name", ""))
	_chronicle_ref = chronicle
	_settlement_id_ref = int(ctx.get("settlement_id", _settlement_id_ref))
	if ctx.get("valley_session") is ValleySession:
		_valley_session_ref = ctx["valley_session"] as ValleySession
	if ctx.get("weather_sim") is WeatherClimateSim:
		weather_sim = ctx["weather_sim"] as WeatherClimateSim
	if ctx.get("atmosphere_rig") is AtmosphereRig:
		atmosphere_rig = ctx["atmosphere_rig"] as AtmosphereRig
	if ctx.get("post_m14") is PostM14Session:
		post_m14 = ctx["post_m14"] as PostM14Session
	if ctx.get("on_weather_changed") is Callable:
		_on_weather_changed_cb = ctx["on_weather_changed"] as Callable
	var cal_extra: Dictionary = {}
	if ctx.has("festival"):
		cal_extra["festival"] = String(ctx["festival"])
	if ctx.has("weather") and String(ctx["weather"]).strip_edges() != "":
		cal_extra["weather"] = String(ctx["weather"])
	elif weather_sim != null:
		var w_ex := weather_sim.to_calendar_extra()
		for wk in w_ex.keys():
			cal_extra[wk] = w_ex[wk]
	if place_kind != "":
		cal_extra["place_kind"] = place_kind
	if ctx.has("tick"):
		update_calendar_from_tick(int(ctx["tick"]), place_name, cal_extra)
	elif chronicle != null:
		update_calendar_from_chronicle(chronicle, place_name, cal_extra)
	else:
		update_calendar_from_tick(0, place_name, cal_extra)

	# 3. NoticeToastBar
	notice_toast_bar.text_scale = text_scale
	notice_toast_bar.set_dark_override(dark_on, rot_on)
	notice_toast_bar.bind_feed(nf, player_slot)

	# 4. OnboardingOverlay
	var hook: String = String(ctx.get("opening_hook", ""))
	var storage_dir: String = String(ctx.get("storage_dir", ""))
	onboarding_overlay.viewport_h_override = viewport_h_override
	onboarding_overlay.text_scale = text_scale
	onboarding_overlay.set_dark_override(dark_on, rot_on)
	_pm("bw.calendar_toasts")
	onboarding_overlay.bind_slot(player_slot, _prefs_store, _input_binder, hook, storage_dir)
	_pm("bw.onboarding")

	# 5. DevConsole
	var save_dir: String = String(ctx.get("save_dir", storage_dir))
	dev_console.text_scale = text_scale
	if gs != null:
		dev_console.bind_session(gs, player_slot, save_dir)
	else:
		dev_console.bind_notice_feed(nf, player_slot)
		if save_dir != "":
			dev_console.set_save_dir(save_dir)

	# 6. M10 ThemeRegistry + active theme_id
	if ctx.get("theme_registry") is ThemeRegistry:
		theme_registry = ctx["theme_registry"] as ThemeRegistry
	var req_theme := String(ctx.get("theme_id", active_theme_id)).strip_edges().to_lower()
	if req_theme == "":
		req_theme = ThemeData.DEFAULT_ID
	_pm("bw.dev_console")
	# P1 perf: ctx "defer_acoustics" true leaves the theme, the soundscape and the season ribbon to
	# finish_deferred_bind() (the caller runs them, one a call); "auto" leaves only the soundscape, run by our own
	# _process a few frames on (nothing the player sees waits on it).
	var defer_mode: Variant = ctx.get("defer_acoustics", false)
	var auto_defer := defer_mode is String and String(defer_mode) == "auto"
	var defer_parts := defer_mode is bool and bool(defer_mode)
	_deferred_parts = []
	_deferred_auto = 0
	if defer_parts:
		var reg := theme_registry
		_deferred_parts.append(["theme", func() -> void: bind_theme_registry(reg, req_theme)])
	else:
		bind_theme_registry(theme_registry, req_theme)
	_pm("bw.theme")

	# 7. M9 / M11 / M13 live coordinators & hooks
	if ctx.get("m9_world") is M9WorldState:
		m9_world = ctx["m9_world"] as M9WorldState
	if ctx.get("livelihoods") is LivelihoodsSession:
		livelihoods = ctx["livelihoods"] as LivelihoodsSession
	if ctx.get("m13_session") is M13Session:
		m13_session = ctx["m13_session"] as M13Session
	if ctx.get("photo_anchor_provider") is Callable:
		_photo_anchor_provider = ctx["photo_anchor_provider"] as Callable
	if ctx.get("on_theme_changed") is Callable:
		_on_theme_changed_cb = ctx["on_theme_changed"] as Callable
	if ctx.get("on_needs_mode") is Callable:
		_on_needs_mode_cb = ctx["on_needs_mode"] as Callable

	# 8. M14 AdaptiveMusicDirector (bound to SoundBank + ClientPrefsStore, auto scene context)
	var sb: SoundBank = ctx.get("sound_bank", null) as SoundBank
	if sb == null and get_parent() != null and get_parent().get("sound_bank") is SoundBank:
		sb = get_parent().get("sound_bank") as SoundBank
	_sound_bank = sb
	var music_seed := int(ctx.get("music_seed", 14014 + player_slot))
	_setup_music_preserving_mute(sb, _prefs_store, player_slot, music_seed)
	var mctx: Dictionary = {}
	if ctx.get("music_context") is Dictionary and not (ctx["music_context"] as Dictionary).is_empty():
		mctx = (ctx["music_context"] as Dictionary).duplicate(true)
	else:
		mctx = _infer_music_context_from_bind(ctx, dark_on, place_name, place_kind)
	_last_music_context = mctx.duplicate(true)
	if not _music_manual_override and music_director != null and is_instance_valid(music_director):
		music_director.evaluate_context(mctx, 0.0)
	_pm("bw.music")

	# 9. Live 37-Biome SpatialAcousticsDirector (bound to ClientPrefsStore + CaptionStrip + WeatherClimateSim)
	# P1 perf: the soundscape (about 0.16 s) can follow a frame later: ctx "defer_acoustics" leaves it to
	# finish_deferred_bind() (InnEvening's staged build runs it as a step of its own).
	if defer_parts or auto_defer:
		_deferred_parts.append(["acoustics_setup", func() -> void:
			_bind_acoustics_setup(ctx, sb)
			_start_loop_prewarm(ctx, dark_on, place_name, place_kind)])
		_deferred_parts.append(["acoustics_sync", func() -> Variant:
			if not _take_loop_prewarm():
				return false
			_bind_acoustics_sync(ctx, dark_on, place_name, place_kind)
			return true])
	else:
		_bind_acoustics(ctx, dark_on, place_name, place_kind, sb)
	# Update preferred Codex skin from world culture / dark-place context
	_pm("bw.acoustics")
	_codex_skin_id = _resolve_codex_skin(origin_c, dark_on)
	if codex_model != null and chronicle != null:
		codex_model.sync_from_chronicle(chronicle)
	_pm("bw.codex_sync")   # P1 perf round nine: finer marks inside what was bw.codex_photo_atlas

	# 10. M14 PhotoModeController binding
	if photo_mode != null and is_instance_valid(photo_mode):
		photo_mode.player_slot = player_slot
		if _input_binder != null:
			photo_mode.bind_input_binder(_input_binder, player_slot)

	_pm("bw.photo")
	# 11. Wave 4 Cartography & Astronomy HUD Pill sync
	if show_atlas_pill or route_open_map_to_atlas:
		sync_atlas_and_astronomy(false)

	# 12. Wave 5 Live G-48 CalendarSeasonHud binding & refresh
	_pm("bw.codex_photo_atlas")
	if defer_parts:
		_deferred_parts.append(["season_hud", func() -> void: sync_season_calendar_hud(true)])
	else:
		sync_season_calendar_hud(true)
	_pm("bw.season_hud")
	if auto_defer and not _deferred_parts.is_empty():
		_deferred_auto = 10

	# 13. Wave 7/8 Live PerfTelemetryHud per-slot binding & realm tags (hidden by default)
	if perf_telemetry_hud != null and is_instance_valid(perf_telemetry_hud):
		perf_telemetry_hud.ensure_slot(player_slot, false)
		perf_telemetry_hud.set_active_slot(player_slot)
		var realm_tag := String(ctx.get("realm_id", "")).strip_edges()
		if realm_tag == "":
			realm_tag = place_name.strip_edges() if place_name.strip_edges() != "" else (place_kind.strip_edges() if place_kind.strip_edges() != "" else "living_realm")
		var chunk_cnt := int(ctx.get("chunk_count", 0))
		var pillar_cnt := int(ctx.get("active_sim_pillars", dev_console.subsystem_count() if dev_console != null else 0))
		perf_telemetry_hud.set_realm_tags(realm_tag, chunk_cnt, pillar_cnt, player_slot)
		perf_telemetry_hud.set_text_scale(clampf(text_scale * 0.88, 0.75, 1.35), int(_effective_viewport_size().y))
		if ctx.has("perf_telemetry_visible"):
			perf_telemetry_hud.set_hud_enabled(bool(ctx["perf_telemetry_visible"]), player_slot)

	# 14. Wave 7/8 Live L10nRuntimeBridge per-slot binding (`en` default)
	if l10n_bridge != null:
		if calendar_hud != null and is_instance_valid(calendar_hud):
			l10n_bridge.bind_tooltip(player_slot, calendar_hud, "pause.slot_indicator", {"slot": player_slot + 1})
		var req_locale := String(ctx.get("locale", "")).strip_edges().to_lower()
		if req_locale != "":
			l10n_bridge.set_slot_locale(player_slot, req_locale)
		else:
			l10n_bridge.rebind_slot(player_slot)

	_pm("bw.perf_l10n")
	_layout_hud()
	_sync_suppression()
	_pm("bw.layout")


## The parts of bind_world that a "defer_acoustics" bind leaves for later (the theme, the soundscape, the season
## ribbon: 40-160 ms each), one per call. True while more are left.
func finish_deferred_bind() -> bool:
	if not _deferred_parts.is_empty():
		var part: Array = _deferred_parts[0]
		var t := Time.get_ticks_usec()
		var r: Variant = (part[1] as Callable).call()
		if not (r is bool and not bool(r)):     # false: not ready yet (a worker is still on it), call again
			_deferred_parts.pop_front()
			var k := "dp." + String(part[0])
			build_ms[k] = maxf(float(build_ms.get(k, 0.0)), (Time.get_ticks_usec() - t) / 1000.0)
	return not _deferred_parts.is_empty()


## All of them at once (a door's card, a test).
func finish_deferred_bind_all() -> void:
	_deferred_flush = true
	while finish_deferred_bind():
		pass
	_deferred_flush = false


var _deferred_parts: Array = []


func _bind_acoustics(ctx: Dictionary, dark_on: bool, place_name: String, place_kind: String, sb: SoundBank) -> void:
	_bind_acoustics_setup(ctx, sb)
	_bind_acoustics_sync(ctx, dark_on, place_name, place_kind)


func _bind_acoustics_setup(ctx: Dictionary, sb: SoundBank) -> void:
	var cstrip: CaptionStrip = ctx.get("caption_strip", null) as CaptionStrip
	if cstrip == null and get_parent() != null and get_parent().get("caption_strip") is CaptionStrip:
		cstrip = get_parent().get("caption_strip") as CaptionStrip
	_caption_strip = cstrip
	var snd_seed := int(ctx.get("soundscape_seed", BiomeSoundscapeSynth.DEFAULT_SEED + player_slot))
	_setup_acoustics_preserving_mute(sb, _prefs_store, player_slot, snd_seed)
	if _caption_strip != null and is_instance_valid(_caption_strip) and acoustics_director != null and is_instance_valid(acoustics_director):
		acoustics_director.attach_caption_strip(_caption_strip, player_slot)


func _bind_acoustics_sync(ctx: Dictionary, dark_on: bool, place_name: String, place_kind: String) -> void:
	var init_biome := _acoustics_init_biome(ctx, dark_on)
	_active_biome_id = init_biome
	_soundscape_biome_override = ""
	_soundscape_preset_override = &""
	var init_ac := _infer_acoustics_context_from_bind(ctx, dark_on, place_name, place_kind, init_biome)
	_soundscape_has_hearth = bool(init_ac.get("has_hearth", false))
	sync_soundscape_from_weather(
		String(init_ac.get("biome_id", init_biome)),
		init_ac.get("preset_id", &"") as StringName,
		_soundscape_has_hearth,
		false
	)


func _acoustics_init_biome(ctx: Dictionary, dark_on: bool) -> String:
	var init_biome := String(ctx.get("biome_id", "")).strip_edges().to_lower()
	if init_biome == "":
		if weather_sim != null:
			init_biome = weather_sim.biome_id
		elif dark_on or bool(ctx.get("in_dungeon", false)):
			init_biome = "underdeep"
		else:
			init_biome = "temperate_meadow"
	return init_biome


## P1 perf: a deferred bind makes the soundscape's procedural loops (the bed and the overlays, 20-40 ms each in
## GDScript) on a worker, then hands them to the synth's cache, so its first sync does not make them in a frame.
func _start_loop_prewarm(ctx: Dictionary, dark_on: bool, place_name: String, place_kind: String) -> void:
	if not _loop_prewarm.is_empty():
		WorkerThreadPool.wait_for_task_completion(int(_loop_prewarm["task"]))
	_loop_prewarm = {}
	if acoustics_director == null or not is_instance_valid(acoustics_director) or not acoustics_director.prefer_procedural:
		return
	var biome := _acoustics_init_biome(ctx, dark_on)
	var ac := _infer_acoustics_context_from_bind(ctx, dark_on, place_name, place_kind, biome)
	biome = String(ac.get("biome_id", biome))
	var layers: Array[StringName] = [BiomeSoundscapeSynth.BIOME_TO_BED_FAMILY.get(biome, &"meadow_breeze_birds") as StringName]
	layers.append_array(BiomeSoundscapeSynth.WEATHER_OVERLAYS)
	layers.append_array(BiomeSoundscapeSynth.DIURNAL_OVERLAYS)
	var seed_v := acoustics_director.soundscape_seed
	var out := {}
	var task := WorkerThreadPool.add_task(func() -> void:
		for lid: StringName in layers:
			out[lid] = BiomeSoundscapeSynth.synthesize_layer(lid, seed_v, BiomeSoundscapeSynth.DEFAULT_LOOP_SEC), false,
		ScreenWords.w("hud.soundscape_loops"))
	_loop_prewarm = {"task": task, "out": out, "seed": seed_v}


## True once the worker's loops are in the synth (or there were none); false while it is still making them.
func _take_loop_prewarm() -> bool:
	if _loop_prewarm.is_empty():
		return true
	var task := int(_loop_prewarm["task"])
	if not WorkerThreadPool.is_task_completed(task) and not _deferred_flush:
		return false
	WorkerThreadPool.wait_for_task_completion(task)
	var lp := _loop_prewarm
	_loop_prewarm = {}
	if acoustics_director != null and is_instance_valid(acoustics_director):
		var synth := acoustics_director.get_synth()
		var out: Dictionary = lp["out"]
		for lid: StringName in out:
			synth.adopt_procedural(lid, int(lp["seed"]), out[lid] as AudioStreamWAV)
	return true


var _loop_prewarm := {}
var _deferred_flush := false
var _deferred_auto := 0      # frames to wait before _process runs the deferred parts (0: the caller runs them)


func _process(_dt: float) -> void:
	if _deferred_auto <= 0:
		return
	_deferred_auto -= 1
	if _deferred_auto == 0 and finish_deferred_bind():
		_deferred_auto = 1


## Convenience passthrough to wire M9/M11/M13 live coordinators into WorldHudOrchestrator.
func bind_m9_m11_m13(
	p_m9: M9WorldState = null,
	p_livelihoods: LivelihoodsSession = null,
	p_m13: M13Session = null
) -> void:
	_ensure_built()
	if p_m9 != null:
		m9_world = p_m9
	if p_livelihoods != null:
		livelihoods = p_livelihoods
	if p_m13 != null:
		m13_session = p_m13


func bind_sound_bank(sb: SoundBank) -> void:
	_ensure_built()
	_sound_bank = sb
	if music_director != null and is_instance_valid(music_director) and sb != null:
		var was_muted := AudioServer.is_bus_mute(0)
		music_director.bind_sound_bank(sb)
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
	if acoustics_director != null and is_instance_valid(acoustics_director) and sb != null:
		_setup_acoustics_preserving_mute(sb, _prefs_store, player_slot, acoustics_director.soundscape_seed)
		if _caption_strip != null and is_instance_valid(_caption_strip):
			acoustics_director.attach_caption_strip(_caption_strip, player_slot)


func _ensure_theme_registry() -> ThemeRegistry:
	if theme_registry != null:
		return theme_registry
	theme_registry = ThemeRegistry.build_default()
	return theme_registry


func bind_theme_registry(p_reg: ThemeRegistry, p_theme_id: String = "") -> Dictionary:
	_ensure_built()
	if p_reg != null:
		theme_registry = p_reg
	else:
		_ensure_theme_registry()
	var tid := p_theme_id.strip_edges().to_lower()
	if tid == "":
		tid = active_theme_id if active_theme_id != "" else ThemeData.DEFAULT_ID
	if theme_registry != null and theme_registry.has_pack(tid):
		theme_registry.switch_theme(tid)
		active_theme_id = tid
	return {
		"ok": theme_registry != null and theme_registry.has_pack(active_theme_id),
		"theme_id": active_theme_id,
		"available": theme_registry.list_pack_ids() if theme_registry != null else [],
	}


func apply_active_theme(p_theme_id: String) -> Dictionary:
	_ensure_built()
	var reg := _ensure_theme_registry()
	var norm := p_theme_id.strip_edges().to_lower()
	if not reg.has_pack(norm):
		return {"ok": false, "error": "unknown theme '%s' (available: %s)" % [norm, ", ".join(reg.list_pack_ids())]}
	reg.switch_theme(norm)
	active_theme_id = norm
	var pack := reg.get_pack(norm)
	if _on_theme_changed_cb.is_valid():
		_on_theme_changed_cb.call(norm, pack)
	theme_changed.emit(player_slot, norm, pack)
	return {
		"ok": true,
		"theme_id": norm,
		"name": String(pack.get("name", norm)),
		"registry_hash": String(pack.get("registry_hash", "")),
		"pack": pack,
	}


func _setup_music_preserving_mute(sb: SoundBank, prefs: ClientPrefsStore, p_slot: int, p_seed: int) -> void:
	if music_director == null or not is_instance_valid(music_director):
		return
	var was_muted := AudioServer.is_bus_mute(0)
	music_director.setup(sb, prefs, p_slot, p_seed)
	# Build every music stem on worker threads now, while the scene loads, not when the player first crosses into
	# a district whose mood needs a new one. Headless runs (CI) keep the old lazy path so cache tests stay exact.
	if DisplayServer.get_name() != "headless" and music_director.has_method(&"prewarm_stems"):
		music_director.prewarm_stems()
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)


func _setup_acoustics_preserving_mute(sb: SoundBank, prefs: ClientPrefsStore, p_slot: int, p_seed: int) -> void:
	if acoustics_director == null or not is_instance_valid(acoustics_director):
		return
	var was_muted := AudioServer.is_bus_mute(0)
	acoustics_director.setup(sb, prefs, p_slot, p_seed)
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)


static func _infer_acoustics_context_from_bind(
	ctx: Dictionary,
	dark_on: bool,
	place_name: String,
	place_kind: String,
	default_biome: String
) -> Dictionary:
	var in_dung := bool(ctx.get("in_dungeon", false)) or place_kind.strip_edges().to_lower() == "dungeon"
	var pk := place_kind.strip_edges().to_lower()
	var pn := place_name.strip_edges().to_lower()
	if in_dung or dark_on or default_biome == "underdeep":
		return {
			"biome_id": "underdeep",
			"preset_id": SpatialAcousticsDirector.PRESET_UNDERDEEP_CRYPT,
			"has_hearth": false,
		}
	if pk in ["inn", "tavern"] or pn.contains("flagon") or pn.contains("tavern") or pn.contains("inn"):
		return {
			"biome_id": default_biome,
			"preset_id": SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR,
			"has_hearth": true,
		}
	if pk in ["chapel", "cathedral", "keep", "stone_hall"]:
		return {
			"biome_id": default_biome,
			"preset_id": SpatialAcousticsDirector.PRESET_STONE_HALL_CHAPEL,
			"has_hearth": true,
		}
	return {
		"biome_id": default_biome,
		"preset_id": &"",
		"has_hearth": bool(ctx.get("has_hearth", false)),
	}


## Synchronizes live SpatialAcousticsDirector to WeatherClimateSim, active biome, and spatial reverb/occlusion preset.
func sync_soundscape_from_weather(
	biome_override: String = "",
	preset_override: StringName = &"",
	has_hearth: bool = false,
	emit_captions: bool = true
) -> Dictionary:
	_ensure_built()
	if acoustics_director == null or not is_instance_valid(acoustics_director):
		return {"ok": false, "error": "acoustics_director unavailable"}
	var was_muted := AudioServer.is_bus_mute(0)
	var req_biome := biome_override.strip_edges().to_lower()
	var eff_biome := req_biome if req_biome != "" else (
		_soundscape_biome_override if _soundscape_biome_override != "" else (
			weather_sim.biome_id if weather_sim != null else _active_biome_id
		)
	)
	if eff_biome == "":
		eff_biome = "temperate_meadow"
	_active_biome_id = eff_biome

	var eff_preset: StringName = preset_override if preset_override != &"" else _soundscape_preset_override
	var eff_hearth := has_hearth or _soundscape_has_hearth or (eff_preset == SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR)

	var res: Dictionary
	if weather_sim != null and _soundscape_biome_override == "" and (req_biome == "" or req_biome == weather_sim.biome_id):
		res = acoustics_director.sync_from_weather(weather_sim, eff_preset, eff_hearth, player_slot, emit_captions)
	else:
		var wstate := WeatherActs.state(weather_sim)
		var snap := weather_sim.get_snapshot() if weather_sim != null else {}
		var hr := int(snap.get("hour", 12))
		var wind_kt := float(snap.get("wind_speed_dkts", 80)) / 10.0
		var precip_01 := clampf(float(snap.get("precipitation_bps", 0)) / 10000.0, 0.0, 1.0)
		var light_01 := clampf(float(snap.get("lightning_risk_bps", 0)) / 10000.0, 0.0, 1.0)
		var roof_f := clampf(float(weather_sim.get_slot_shelter(player_slot)) / 10000.0, 0.0, 1.0) if weather_sim != null else -1.0
		res = acoustics_director.set_environment(
			eff_biome, wstate, eff_preset, hr, wind_kt, precip_01, roof_f, eff_hearth, light_01, player_slot, emit_captions
		)
	acoustics_director.tick(0.5)
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	var state := acoustics_director.export_state_dict()
	soundscape_changed.emit(player_slot, state)
	res["state"] = state
	return res


static func _resolve_codex_skin(culture_id: String, dark_on: bool) -> String:
	if dark_on:
		return "dark"
	var c := culture_id.strip_edges().to_lower()
	if c == "imperial":
		return "imperial"
	return "hearthfolk"


static func _infer_music_context_from_bind(
	ctx: Dictionary,
	dark_on: bool,
	place_name: String,
	place_kind: String
) -> Dictionary:
	var in_dung := bool(ctx.get("in_dungeon", false)) or place_kind.to_lower() == "dungeon"
	if dark_on:
		return {"in_dark_place": true, "in_dungeon": in_dung, "in_tavern": false, "in_settlement": false, "threat": 0.0}
	if in_dung:
		return {"in_dark_place": false, "in_dungeon": true, "in_tavern": false, "in_settlement": false, "threat": 0.35}
	var pk := place_kind.strip_edges().to_lower()
	var pn := place_name.strip_edges().to_lower()
	var sites_arr: Array = ctx.get("sites", []) as Array
	var single_kind := ""
	if sites_arr.size() == 1 and sites_arr[0] is Dictionary:
		single_kind = String((sites_arr[0] as Dictionary).get("kind", "")).strip_edges().to_lower()
	if pk in ["inn", "tavern"] or single_kind in ["inn", "tavern"] or pn.contains("flagon") or pn.contains("tavern") or pn.contains("inn"):
		return {"in_dark_place": false, "in_dungeon": false, "in_tavern": true, "in_settlement": true, "threat": 0.0}
	if pk == "hamlet" or single_kind == "hamlet":
		return {"in_dark_place": false, "in_dungeon": false, "in_tavern": false, "in_settlement": true, "threat": 0.0}
	return {"in_dark_place": false, "in_dungeon": false, "in_tavern": false, "in_settlement": false, "threat": 0.0}


func update_music_context(music_ctx: Dictionary, delta: float = 0.0) -> Dictionary:
	_ensure_built()
	_last_music_context = music_ctx.duplicate(true)
	if music_director == null or not is_instance_valid(music_director):
		return {"ok": false, "error": "music_director unavailable"}
	if _music_manual_override:
		return {"ok": true, "changed": false, "state": music_director.current_state(), "manual_override": true}
	return music_director.evaluate_context(music_ctx, delta)


func set_music_mood(mood: StringName, fade_sec: float = -1.0, reason: String = "scene_context", lock_manual: bool = false) -> Dictionary:
	_ensure_built()
	if music_director == null or not is_instance_valid(music_director):
		return {"ok": false, "error": "music_director unavailable"}
	if not AdaptiveMusicDirector.is_valid_state(mood):
		return {"ok": false, "error": "unknown music mood '%s'" % String(mood)}
	_music_manual_override = lock_manual
	if mood == AdaptiveMusicDirector.STATE_VICTORY_FLOURISH:
		return music_director.trigger_victory(-1.0, fade_sec if fade_sec >= 0.0 else 0.6)
	return music_director.set_state(mood, fade_sec, AdaptiveMusicDirector.DEFAULT_TARGET_DB, reason)


func current_music_mood() -> StringName:
	if music_director != null and is_instance_valid(music_director):
		return music_director.current_state()
	return &""


func _on_music_state_changed(prev_state: StringName, next_state: StringName, _meta: Dictionary) -> void:
	music_mood_changed.emit(player_slot, prev_state, next_state)


## Convenience passthrough to wire M7/M8 systems into the mounted 10-screen PlayerScreensHost.
func bind_m7_m8(
	progression_world: ProgressionWorld = null,
	cc_session: CcSession = null,
	m8_econ: Variant = null,
	political_actions: PoliticalActions = null,
	notables_sim: NotablesV2Sim = null,
	extra_ctx: Dictionary = {}
) -> void:
	_ensure_built()
	screens_host.bind_m7_m8(progression_world, cc_session, m8_econ, political_actions, notables_sim, extra_ctx)


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	_ensure_built()
	player_slot = p_slot
	calendar_hud.player_slot = p_slot
	if _notice_feed != null:
		notice_toast_bar.bind_feed(_notice_feed, p_slot)
	else:
		notice_toast_bar.player_slot = p_slot
	onboarding_overlay.set_display_slot(p_slot)
	screens_host.set_player_slot(p_slot, p_actor_id)
	dev_console.set_player_slot(p_slot)
	if music_director != null and is_instance_valid(music_director):
		var was_muted := AudioServer.is_bus_mute(0)
		music_director.set_listener_slot(p_slot)
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
	if acoustics_director != null and is_instance_valid(acoustics_director):
		var was_muted_a := AudioServer.is_bus_mute(0)
		acoustics_director.set_listener_slot(p_slot)
		if was_muted_a or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
	if codex_model != null:
		codex_model.register_slot(p_slot)
	if codex_screen != null and is_instance_valid(codex_screen):
		codex_screen.set_viewer_slot(p_slot)
	if rumour_engine != null and not rumour_engine.is_slot_active(p_slot):
		rumour_engine.join_slot(p_slot, p_actor_id if p_actor_id > 0 else (3000 + p_slot), "Slot_%d" % p_slot)
	if notice_board_view != null and is_instance_valid(notice_board_view):
		notice_board_view.viewer_slot = p_slot
		notice_board_view.refresh()
	if photo_mode != null and is_instance_valid(photo_mode):
		photo_mode.player_slot = p_slot
		if _input_binder != null:
			photo_mode.bind_input_binder(_input_binder, p_slot)
	if perf_telemetry_hud != null and is_instance_valid(perf_telemetry_hud):
		perf_telemetry_hud.ensure_slot(p_slot, false)
		perf_telemetry_hud.set_active_slot(p_slot)
	if l10n_bridge != null:
		if calendar_hud != null and is_instance_valid(calendar_hud):
			l10n_bridge.bind_tooltip(p_slot, calendar_hud, "pause.slot_indicator", {"slot": p_slot + 1})
		l10n_bridge.rebind_slot(p_slot)
	if post_m14 != null and not (p_slot in post_m14.active_slots()):
		post_m14.join_player(p_slot, "Slot_%d" % p_slot, {"person_id": p_actor_id if p_actor_id > 0 else ((0x14 << 56) | (p_slot + 1))})
	if cartography_sim != null and not cartography_sim.is_slot_active(p_slot):
		cartography_sim.join_slot(p_slot, p_actor_id if p_actor_id > 0 else (4000 + p_slot), "Slot_%d" % p_slot)
	if astronomy_sim != null and not astronomy_sim.has_slot(p_slot):
		astronomy_sim.register_slot(p_slot, "Slot_%d" % p_slot, _codex_skin_id if _codex_skin_id != "dark" else "hearthfolk")
	if atlas_overlay != null and is_instance_valid(atlas_overlay):
		atlas_overlay.set_viewer_slot(p_slot)
	if calendar_season_hud != null and is_instance_valid(calendar_season_hud):
		calendar_season_hud.player_slot = p_slot
		if config_validator != null:
			calendar_season_hud.apply_client_prefs(config_validator, p_slot)
		elif _prefs_store != null:
			calendar_season_hud.apply_client_prefs(_prefs_store, p_slot)
		sync_season_calendar_hud(false)
	if show_atlas_pill:
		refresh_atlas_pill()
	_sync_suppression()


func set_culture_context(
	p_origin_culture: String,
	p_settlement_culture: String = "",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0
) -> void:
	_ensure_built()
	if p_text_scale > 0.0:
		text_scale = clampf(p_text_scale, 0.75, 1.75)
	dress_screens(p_origin_culture, p_settlement_culture, p_dark_place, p_rot_site)
	dress_hud(p_origin_culture, p_settlement_culture, p_dark_place, p_rot_site)


## set_culture_context in two halves of some 25 ms each, for a caller that gives each a frame of its own (the valley's
## doors): the ten screens, then what stands on the HUD.
func dress_screens(p_origin_culture: String, p_settlement_culture: String, p_dark_place: bool, p_rot_site: bool) -> void:
	_ensure_built()
	screens_host.set_culture_context(p_origin_culture, p_settlement_culture, p_dark_place, p_dark_place and p_rot_site, text_scale)


func dress_hud(p_origin_culture: String, p_settlement_culture: String, p_dark_place: bool, p_rot_site: bool) -> void:
	var _pt := Time.get_ticks_usec()
	_ensure_built()
	LoadTrace.add("H.1342", _pt)
	_pt = Time.get_ticks_usec()
	var rot_eff: bool = p_dark_place and p_rot_site
	LoadTrace.add("H.1343", _pt)
	_pt = Time.get_ticks_usec()
	calendar_hud.set_text_scale(text_scale)
	LoadTrace.add("H.1344", _pt)
	_pt = Time.get_ticks_usec()
	calendar_hud.set_dark_override(p_dark_place, rot_eff)
	LoadTrace.add("H.1345", _pt)
	_pt = Time.get_ticks_usec()
	notice_toast_bar.text_scale = text_scale
	LoadTrace.add("H.1346", _pt)
	_pt = Time.get_ticks_usec()
	notice_toast_bar.set_dark_override(p_dark_place, rot_eff)
	LoadTrace.add("H.1347", _pt)
	_pt = Time.get_ticks_usec()
	onboarding_overlay.text_scale = text_scale
	LoadTrace.add("H.1348", _pt)
	_pt = Time.get_ticks_usec()
	onboarding_overlay.set_dark_override(p_dark_place, rot_eff)
	LoadTrace.add("H.1349", _pt)
	_pt = Time.get_ticks_usec()
	_codex_skin_id = _resolve_codex_skin(p_origin_culture, p_dark_place)
	LoadTrace.add("H.1350", _pt)
	_pt = Time.get_ticks_usec()
	if codex_screen != null and is_instance_valid(codex_screen):
		codex_screen.apply_skin(_codex_skin_id, clampf(text_scale, 0.9, 1.30), int(_effective_viewport_size().y))
	LoadTrace.add("H.1351", _pt)
	_pt = Time.get_ticks_usec()
	if atlas_overlay != null and is_instance_valid(atlas_overlay):
		atlas_overlay.apply_skin(_codex_skin_id, _surface_text_scale(), int(_effective_viewport_size().y))
	LoadTrace.add("H.1353", _pt)
	_pt = Time.get_ticks_usec()
	if calendar_season_hud != null and is_instance_valid(calendar_season_hud):
		_season_hud_culture_override = ""
		var csh_cult := p_settlement_culture if p_settlement_culture.strip_edges() != "" else p_origin_culture
		var csh_skin := "dark" if p_dark_place else (csh_cult if csh_cult.strip_edges() != "" else "hearthfolk")
		calendar_season_hud.set_culture(csh_cult if csh_cult.strip_edges() != "" else "hearthfolk", false)
		calendar_season_hud.apply_skin(csh_skin, clampf(text_scale * 0.85, 0.85, 1.45), clampf(calendar_season_hud.ui_scale, 0.75, 1.5), int(_effective_viewport_size().y), rot_eff)
	LoadTrace.add("H.1355", _pt)
	_pt = Time.get_ticks_usec()
	if perf_telemetry_hud != null and is_instance_valid(perf_telemetry_hud):
		perf_telemetry_hud.set_text_scale(clampf(text_scale * 0.88, 0.75, 1.35), int(_effective_viewport_size().y))
	LoadTrace.add("H.1361", _pt)
	_pt = Time.get_ticks_usec()
	_layout_hud()
	LoadTrace.add("H.1363", _pt)


func apply_client_prefs(prefs_store: ClientPrefsStore) -> void:
	if prefs_store == null:
		return
	_prefs_store = prefs_store
	var ts_v: Variant = prefs_store.get_pref(player_slot, "accessibility.text_size")
	if (ts_v is float or ts_v is int) and not (ts_v is bool):
		text_scale = clampf(float(ts_v), 0.75, 1.75)
		if _built:
			calendar_hud.set_text_scale(text_scale)
			notice_toast_bar.text_scale = text_scale
			onboarding_overlay.text_scale = text_scale
			screens_host.set_culture_context(
				screens_host.origin_culture,
				screens_host.settlement_culture,
				screens_host.is_dark_place,
				screens_host.is_rot_site,
				text_scale
			)
			if calendar_season_hud != null and is_instance_valid(calendar_season_hud):
				calendar_season_hud.apply_client_prefs(prefs_store, player_slot)
			if perf_telemetry_hud != null and is_instance_valid(perf_telemetry_hud):
				perf_telemetry_hud.set_text_scale(clampf(text_scale * 0.88, 0.75, 1.35), int(_effective_viewport_size().y))
			for surface_win: Control in [_codex_overlay, _notice_board_overlay, _atlas_window]:
				if surface_win != null and is_instance_valid(surface_win):
					surface_win.call(&"configure", {text_scale = text_scale})
			if interaction_card != null and is_instance_valid(interaction_card):
				interaction_card.set(&"text_scale", text_scale)
			if atlas_status_pill != null and is_instance_valid(atlas_status_pill):
				atlas_status_pill.theme = UiArtT.theme("hud_iron", text_scale)
				_atlas_pill_btn.add_theme_font_size_override(&"font_size", UiMetricsT.font(14.0, UiMetricsT.hud_text_scale(text_scale), UiMetricsT.FLOOR_HUD_NUMBER))
			_layout_hud()
	if _built and music_director != null and is_instance_valid(music_director):
		var was_muted := AudioServer.is_bus_mute(0)
		music_director.bind_prefs(prefs_store, player_slot)
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
	if _built and acoustics_director != null and is_instance_valid(acoustics_director):
		var was_muted_ac := AudioServer.is_bus_mute(0)
		acoustics_director.bind_prefs(prefs_store, player_slot)
		if was_muted_ac or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)


func update_calendar_from_tick(tick: int, place_name: String = "", extra: Dictionary = {}) -> Dictionary:
	_ensure_built()
	_last_place_name = place_name
	_last_calendar_extra = extra.duplicate(true)
	var snap: Dictionary = calendar_hud.update_from_tick(tick, place_name, extra)
	if show_atlas_pill:
		_sync_atlas_pill_if_changed()
	if show_season_calendar_hud and calendar_season_hud != null and is_instance_valid(calendar_season_hud):
		sync_season_calendar_hud(false, tick)
	_layout_hud()
	return snap


func update_calendar_from_chronicle(chronicle: Object, place_name: String = "", extra: Dictionary = {}) -> Dictionary:
	_ensure_built()
	_last_place_name = place_name
	_last_calendar_extra = extra.duplicate(true)
	var snap: Dictionary = calendar_hud.update_from_chronicle(chronicle, place_name, extra)
	if show_atlas_pill:
		_sync_atlas_pill_if_changed()
	if show_season_calendar_hud and calendar_season_hud != null and is_instance_valid(calendar_season_hud):
		var ctick := int(chronicle.call(&"get_tick")) if (chronicle != null and chronicle.has_method(&"get_tick")) else _current_tick_for_sims()
		sync_season_calendar_hud(false, ctick)
	_layout_hud()
	return snap


# ------------------------------------------------------------------------------
# Scene Prompt Registration & Dialogue / Pause Connections
# ------------------------------------------------------------------------------

## Registers a scene-specific HUD prompt/widget (interact prompt, crosshair, etc.)
## so it automatically hides during Dialogue, Pause, DevConsole, or PlayerScreens and restores on close.
func register_hud_prompt(prompt: Control) -> void:
	if prompt == null or prompt in _prompt_nodes:
		return
	_prompt_nodes.append(prompt)
	var iid: int = prompt.get_instance_id()
	_prompt_saved_visible[iid] = prompt.visible
	if _hud_suppressed:
		prompt.visible = false


func unregister_hud_prompt(prompt: Control) -> void:
	if prompt == null:
		return
	var idx: int = _prompt_nodes.find(prompt)
	if idx >= 0:
		_prompt_nodes.remove_at(idx)
	_prompt_saved_visible.erase(prompt.get_instance_id())


## Connects a scene DialoguePanel (CanvasLayer or Control) to automatically drive dialogue suppression.
func connect_dialogue_panel(panel: Node) -> void:
	if panel == null or panel in _talk_panels:
		return
	_connected_dialogue = panel
	_talk_panels.append(panel)
	if panel.has_signal(&"visibility_changed"):
		panel.connect(&"visibility_changed", func() -> void:
			if is_instance_valid(panel) and panel.get("visible") is bool:
				set_dialogue_open(_talk_stands())
		)
	panel.tree_exiting.connect(_talk_gone, CONNECT_DEFERRED)       # a panel freed while it was open says nothing else
	if panel.get("visible") is bool:
		set_dialogue_open(_talk_stands())


## Whether a talk stands on the screen, in whichever of the panels: asked of the last one alone, KeysOwner took the flag of a talk in
## another down after a second and a half, and Esc no longer ended it.
func _talk_stands() -> bool:
	_talk_panels = _talk_panels.filter(func(p: Variant) -> bool: return is_instance_valid(p))
	return _talk_panels.any(_shows)


func _talk_gone() -> void:
	if is_inside_tree() and _dialogue_open and not _talk_stands():
		set_dialogue_open(false)


func _pause_gone() -> void:
	if is_inside_tree() and _pause_open and not _shows(_connected_pause):
		set_pause_open(false)


## Connects a scene PauseMenu (CanvasLayer or Control) to automatically drive pause suppression.
func connect_pause_menu(menu: Node) -> void:
	if menu == null or _connected_pause == menu:
		return
	_connected_pause = menu
	if menu.has_signal(&"visibility_changed"):
		menu.connect(&"visibility_changed", func() -> void:
			if is_instance_valid(menu) and menu.get("visible") is bool:
				set_pause_open(bool(menu.get("visible")))
		)
	menu.tree_exiting.connect(_pause_gone, CONNECT_DEFERRED)
	if menu.get("visible") is bool:
		set_pause_open(bool(menu.get("visible")))


# ------------------------------------------------------------------------------
# Mutual Suppression & Modal Lifecycle Coordination
# ------------------------------------------------------------------------------

func set_dialogue_open(open_now: bool) -> void:
	_ensure_built()
	if _dialogue_open == open_now:
		return
	_dialogue_open = open_now
	if open_now and exclusive_modals:
		_close_screens_and_console()
	_sync_suppression()


func set_pause_open(open_now: bool) -> void:
	_ensure_built()
	if _pause_open == open_now:
		return
	_pause_open = open_now
	if open_now and exclusive_modals:
		_close_screens_and_console()
	_sync_suppression()


func open_screen(screen_id: StringName) -> bool:
	_ensure_built()
	if exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open):
		return false
	if exclusive_modals:
		if _dev_console_open:
			set_dev_console_open(false)
		if _codex_open:
			close_codex()
		if _notice_board_open:
			close_notice_board()
	return screens_host.open_screen(screen_id)


func toggle_screen(screen_id: StringName) -> bool:
	_ensure_built()
	if screens_host.is_open() and screens_host.active_screen_id() == screen_id:
		screens_host.close()
		return false
	return open_screen(screen_id)


func close_screens() -> void:
	_ensure_built()
	screens_host.close()


func set_dev_console_open(open_now: bool) -> bool:
	_ensure_built()
	if open_now and not (allow_dev_console and DevGateT.dev_tools_enabled()):
		return false
	if open_now and exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open):
		return false
	if _dev_console_open == open_now and dev_console.visible == open_now:
		return _dev_console_open
	if open_now and exclusive_modals:
		_syncing_modals = true
		if screens_host.is_open():
			screens_host.close()
		if _codex_open:
			_set_codex_visible_internal(false)
		if _notice_board_open:
			_set_notice_board_visible_internal(false)
		_syncing_modals = false
	_dev_console_open = open_now
	dev_console.set_open(open_now)
	play_ui_foley(&"click" if open_now else &"panel_close")
	_layout_hud()
	_sync_console_mouse_mode(open_now)
	_sync_suppression()
	return _dev_console_open


func toggle_dev_console() -> bool:
	return set_dev_console_open(not _dev_console_open)


func is_dialogue_open() -> bool:
	return _dialogue_open


func is_pause_open() -> bool:
	return _pause_open


func is_screens_open() -> bool:
	return screens_host != null and screens_host.is_open()


func is_dev_console_open() -> bool:
	return _dev_console_open


func is_photo_mode_open() -> bool:
	return _photo_mode_open or (photo_mode != null and is_instance_valid(photo_mode) and photo_mode.active)


func is_codex_open() -> bool:
	return _codex_open


func is_notice_board_open() -> bool:
	return _notice_board_open


func is_atlas_open() -> bool:
	return _atlas_open


func is_any_modal_open() -> bool:
	return _dialogue_open or _pause_open or is_screens_open() or _dev_console_open or _photo_mode_open or _codex_open or _notice_board_open or _atlas_open or _card_open


## Each page of this HUD by name, and whether it is open (KeysOwner's list).
func pages_open() -> Dictionary:
	return {&"talk panel": _dialogue_open, &"screens": is_screens_open(), &"console": _dev_console_open, &"photo": is_photo_mode_open(),
		&"codex": _codex_open, &"notices": _notice_board_open, &"atlas": _atlas_open, &"card": _card_open}


## Whether the page whose flag is up is really there. A name this HUD does not know is somebody else's: believed.
func page_stands(what: StringName) -> bool:
	match what:
		&"talk panel":
			return not is_instance_valid(_connected_dialogue) or _talk_stands()
		&"console":
			return _shows(dev_console)
		&"photo":
			return photo_mode != null and is_instance_valid(photo_mode) and photo_mode.active
		&"codex":
			return _shows(_codex_overlay)
		&"notices":
			return _shows(_notice_board_overlay)
		&"atlas":
			return _shows(atlas_overlay) or _shows(_atlas_window)
		&"card":
			return _shows(interaction_card)
	return true


func _shows(page: Variant) -> bool:
	return is_instance_valid(page) and bool((page as Node).get(&"visible"))


## Takes the flag of a page down that is not there any more.
func forget_page(what: StringName) -> void:
	match what:
		&"talk panel":
			set_dialogue_open(false)
		&"console":
			set_dev_console_open(false)
		&"photo":
			exit_photo_mode()
			_photo_mode_open = false
		&"codex":
			close_codex()
			_codex_open = false
		&"notices":
			close_notice_board()
			_notice_board_open = false
		&"atlas":
			close_atlas()
			_atlas_open = false
		&"card":
			close_interaction_card()
	_sync_suppression()


func is_hud_suppressed() -> bool:
	return _hud_suppressed


func get_active_suppression_reasons() -> Array[StringName]:
	var out: Array[StringName] = []
	if _dialogue_open:
		out.append(&"dialogue")
	if _pause_open:
		out.append(&"pause")
	if is_screens_open():
		out.append(&"modal")
	if _dev_console_open:
		out.append(&"dev_console")
	if _photo_mode_open:
		out.append(&"photo_mode")
	if _codex_open:
		out.append(&"codex")
	if _notice_board_open:
		out.append(&"notice_board")
	if _atlas_open:
		out.append(&"atlas")
	if _card_open:
		out.append(&"interaction_card")
	return out


func get_suppression_state() -> Dictionary:
	return {
		"player_slot": player_slot,
		"dialogue_open": _dialogue_open,
		"pause_open": _pause_open,
		"screens_open": is_screens_open(),
		"active_screen": screens_host.active_screen_id() if screens_host != null else &"",
		"dev_console_open": _dev_console_open,
		"photo_mode_open": _photo_mode_open,
		"codex_open": _codex_open,
		"notice_board_open": _notice_board_open,
		"atlas_open": _atlas_open,
		"interaction_card_open": _card_open,
		"hud_suppressed": _hud_suppressed,
		"reasons": get_active_suppression_reasons(),
		"onboarding_visible": onboarding_overlay.is_effectively_visible(player_slot) if onboarding_overlay != null else false,
		"toasts_suppressed": notice_toast_bar.suppressed if notice_toast_bar != null else false,
		"perf_telemetry_enabled": is_perf_telemetry_enabled(),
		"perf_telemetry_visible": is_perf_telemetry_visible(),
		"active_locale": get_active_locale(),
	}


func _close_screens_and_console(keep_card: bool = false) -> void:
	_syncing_modals = true
	if screens_host != null and screens_host.is_open():
		screens_host.close()
	if _dev_console_open:
		_dev_console_open = false
		if dev_console != null:
			dev_console.set_open(false)
	if _codex_open:
		_set_codex_visible_internal(false)
	if _notice_board_open:
		_set_notice_board_visible_internal(false)
	if _atlas_open:
		_set_atlas_visible_internal(false)
	if _card_open and not keep_card:
		_card_open = false
		interaction_card_owner = null
		if interaction_card != null and is_instance_valid(interaction_card):
			interaction_card.call(&"close")
		interaction_card_toggled.emit(player_slot, false)
	if _photo_mode_open and photo_mode != null and is_instance_valid(photo_mode) and photo_mode.active:
		photo_mode.deactivate()
	_syncing_modals = false


# ------------------------------------------------------------------------------
# Live Illustrated World Codex & Emergent Notice-Board Modal Overlays (Lazy, 0 Leaks)
# ------------------------------------------------------------------------------

# ------------------------------------------------------------------------------
# Shared window shell for codex / atlas / notice board, text floors, interaction card
# ------------------------------------------------------------------------------

func _on_self_visibility_changed() -> void:
	if _window_layer != null and is_instance_valid(_window_layer):
		_window_layer.visible = visible
	if _dev_layer != null and is_instance_valid(_dev_layer):
		_dev_layer.visible = visible


## Text scale handed to the views a surface window hosts. They were built for a full screen at 0.86 and
## were shown at 0.9, which left the codex index, the notice board's lead cards and the atlas ledger under
## 16 px at 1080p; they are shown at the player's own scale now and the slot scrolls where a view needs it.
func _surface_text_scale() -> float:
	return clampf(text_scale, 0.9, 1.30)


## One window, placed by the hub's rule (PlayerScreensHost): the same iron frame, the same size, centred in the
## safe frame over a dimmed world, the header the same height. What it holds is a written thing, so its page
## area is the manuscript leaf (see _make_surface_wrap). Hidden until its surface opens.
func _make_surface_window(node_name: String, title: String, on_close: Callable) -> Control:
	var win := UiWindowT.new()
	win.name = node_name
	win.configure({
		realm_material = SURFACE_WINDOW_MATERIAL, max_size = SURFACE_WINDOW_MAX, dock = UiWindowT.DOCK_CENTER,
		scrim_alpha = SURFACE_SCRIM_ALPHA, text_scale = text_scale, show_close = true, close_text = ScreenWords.w("hud.close"),
		reserve_subtitle = true, title_lines = 1,
	})
	win.visible = false
	win.rotation = 0.0
	_window_layer.add_child(win)
	win.set_title(title)
	win.close_requested.connect(on_close)
	return win


## The slot a hosted view fills (the views anchor themselves full-rect to their parent). The views were laid out
## for a full screen and some need more room than the window has: the slot scrolls rather than cut them off.
func _make_surface_wrap(win: Control, node_name: String) -> Control:
	# The page area: a manuscript leaf inside the iron frame, with the manuscript Theme for everything on it.
	var ground := PanelContainer.new()
	ground.name = node_name + ScreenWords.w("hud.ground")
	ground.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ground.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ground.mouse_filter = Control.MOUSE_FILTER_PASS
	ground.clip_contents = true
	ground.theme = UiArtT.theme("manuscript", text_scale)
	ground.add_theme_stylebox_override(&"panel", UiArtT.slice("manuscript/page"))
	(win.call(&"content") as VBoxContainer).add_child(ground)
	var scroll := ScrollContainer.new()
	scroll.name = node_name + ScreenWords.w("hud.scroll")
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.rotation = 0.0
	ground.add_child(scroll)
	var wrap := Control.new()
	wrap.name = node_name
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrap.mouse_filter = Control.MOUSE_FILTER_PASS
	wrap.rotation = 0.0
	scroll.add_child(wrap)
	return wrap


## Smallest size a hosted view can be drawn at without its own containers spilling out of it.
static func _hosted_min_size(node: Control) -> Vector2:
	if node is Container:
		return node.get_combined_minimum_size()
	var out := node.get_combined_minimum_size()
	for ch in node.get_children():
		var cc := ch as Control
		if cc != null and cc.visible:
			var m := _hosted_min_size(cc)
			out = Vector2(maxf(out.x, m.x), maxf(out.y, m.y))
	return out


## Developer wording the hosted views print on their own pages (build names, slot numbers, hashes, engine notes).
const _DEV_TEXT_PATTERN := "REALMGDX|UISKIN|UiSkin|SPLITMIX|\\$i64|SINGLETON|RAW KEYS|Chronicle Seed|SLOT ISOLATION|^ID 0x|\\bSLOT \\d|\\(Slot_\\d|Claim Guard|C\\+\\+ Chronicle"  # l10n: ok (a pattern to match, not words)
static var _dev_text_re: RegEx = null


static func _is_dev_text(txt: String) -> bool:
	if _dev_text_re == null:
		_dev_text_re = RegEx.new()
		_dev_text_re.compile(_DEV_TEXT_PATTERN)
	return txt != "" and _dev_text_re.search(txt) != null


func _hide_dev_text_in(node: Node) -> void:
	var lbl := node as Label
	if lbl != null and lbl.visible and _is_dev_text(lbl.text):
		lbl.visible = false
	for ch in node.get_children():
		_hide_dev_text_in(ch)


## The hosted views were built as full-screen pages with their own backdrop, frame and masthead. Inside a window
## the window is the frame: drop the views' outer chrome and their developer wording (they keep their content).
func _dress_hosted_views() -> void:
	if codex_screen != null and is_instance_valid(codex_screen) and codex_screen.is_visible_in_tree():
		# The codex is a whole book with its own cover and pages: no second leaf round it.
		var leaf := _codex_overlay.find_child("*Ground", true, false) as PanelContainer if _codex_overlay != null else null
		if leaf != null:
			leaf.add_theme_stylebox_override(&"panel", _bare_stylebox(0.0))
		_hide_dev_text_in(codex_screen)
	if atlas_overlay != null and is_instance_valid(atlas_overlay) and atlas_overlay.is_visible_in_tree():
		var backdrop := atlas_overlay.get_node_or_null("AtlasBackdrop") as Control
		if backdrop != null:
			backdrop.visible = false   # the window's scrim already dims the world
		var margin := atlas_overlay.get_node_or_null("AtlasMargin") as MarginContainer
		if margin != null:
			for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
				margin.add_theme_constant_override(side, 0)
			var folio_a := margin.get_node_or_null("AtlasFolioPanel") as PanelContainer
			if folio_a != null and _skin_is_light(_codex_skin_id):
				folio_a.add_theme_stylebox_override(&"panel", _bare_stylebox(2.0))
		# The window header already carries the title and the close button (M / Esc still close it).
		for dup_name: String in ["AtlasTitle", "CloseAtlasBtn"]:
			var dup := atlas_overlay.find_child(dup_name, true, false) as Control
			if dup != null:
				dup.visible = false
		# The sky lines are one long sentence each: let them wrap instead of forcing the page wider than the window.
		for long_name: String in ["LunarPhaseLabel", "TideStateLabel", "ZenithConstellationLabel"]:
			var long_lbl := atlas_overlay.find_child(long_name, true, false) as Label
			if long_lbl != null and long_lbl.autowrap_mode == TextServer.AUTOWRAP_OFF:
				long_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				long_lbl.custom_minimum_size = Vector2(maxf(long_lbl.custom_minimum_size.x, 360.0), 0.0)
				long_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hide_dev_text_in(atlas_overlay)
	if notice_board_view != null and is_instance_valid(notice_board_view) and notice_board_view.is_visible_in_tree():
		_hide_dev_text_in(notice_board_view)


static func _bare_stylebox(pad: float) -> StyleBoxEmpty:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


## True when a culture skin writes dark ink on a light ground (it can sit straight on the vellum page).
static func _skin_is_light(skin_id: String) -> bool:
	var spec: Dictionary = UiSkin.get_skin_spec(skin_id)
	var ground: Color = spec.get("ground_color", Color.html("#e9dcb9"))
	var ink: Color = spec.get("ink_color", Color.html("#2a1c10"))
	return ground.get_luminance() > ink.get_luminance()


func _fit_surface_wraps() -> void:
	for view: Control in [codex_screen, notice_board_view, atlas_overlay]:
		if view == null or not is_instance_valid(view) or not view.is_visible_in_tree():
			continue
		var wrap := view.get_parent() as Control
		if wrap != null and wrap.get_parent() is ScrollContainer:
			var need := _hosted_min_size(view).ceil()
			if not wrap.custom_minimum_size.is_equal_approx(need):
				wrap.custom_minimum_size = need


func _on_surface_content_changed() -> void:
	_queue_text_floor_pass()


func _hook_tree_for_text_floor() -> void:
	if _tree_hooked or not is_inside_tree():
		return
	_tree_hooked = true
	get_tree().node_added.connect(_on_tree_node_added)


func _unhook_tree_for_text_floor() -> void:
	if not _tree_hooked:
		return
	_tree_hooked = false
	var tr := get_tree()
	if tr != null and tr.node_added.is_connected(_on_tree_node_added):
		tr.node_added.disconnect(_on_tree_node_added)


func _on_tree_node_added(n: Node) -> void:
	if _text_floor_pending or not (n is Control):
		return
	if not (_codex_open or _notice_board_open or _atlas_open):
		return
	if _window_layer != null and _window_layer.is_ancestor_of(n):
		_queue_text_floor_pass()


func _queue_text_floor_pass() -> void:
	_hook_tree_for_text_floor()
	if _text_floor_pending or not is_inside_tree():
		return
	_text_floor_pending = true
	_apply_text_floors.call_deferred()


## The hosted codex / atlas / notice board views set their own font sizes (some under 10 du). Until those views
## are rebuilt on the kit this keeps every piece of text they show at the floors: SURFACE_FLOOR_LABEL for labels
## and buttons, 16 du for reading text. The label floor is 14 du here, not the kit's 12: these three windows are
## lists of names to read (index rows, lead cards, ledger lines), and at 12 du they were 14 px tall at 1080p.
const SURFACE_FLOOR_LABEL := 14
func _apply_text_floors() -> void:
	_text_floor_pending = false
	for win: Control in [_codex_overlay, _notice_board_overlay, _atlas_window]:
		if win != null and is_instance_valid(win) and win.visible:
			_floor_text_in(win)
	_dress_hosted_views()
	_fit_surface_wraps()


func _floor_text_in(node: Node) -> void:
	if node is RichTextLabel:
		var rtl := node as RichTextLabel
		for fs_name: StringName in [&"normal_font_size", &"bold_font_size", &"italics_font_size", &"bold_italics_font_size", &"mono_font_size"]:
			if rtl.get_theme_font_size(fs_name) < UiMetricsT.FLOOR_BODY:
				rtl.add_theme_font_size_override(fs_name, UiMetricsT.FLOOR_BODY)
	elif node is Label:
		var lbl := node as Label
		var floor_px := UiMetricsT.FLOOR_BODY if lbl.autowrap_mode != TextServer.AUTOWRAP_OFF else SURFACE_FLOOR_LABEL
		if lbl.get_theme_font_size(&"font_size") < floor_px:
			lbl.add_theme_font_size_override(&"font_size", floor_px)
	elif node is Button or node is LineEdit:
		var ctl := node as Control
		if ctl.get_theme_font_size(&"font_size") < SURFACE_FLOOR_LABEL:
			ctl.add_theme_font_size_override(&"font_size", SURFACE_FLOOR_LABEL)
	for ch in node.get_children():
		_floor_text_in(ch)


## The shared right-side interaction card (res://ui/interaction_card.gd), hosted on the window layer for this slot.
func ensure_interaction_card() -> Control:
	_ensure_built()
	if interaction_card != null and is_instance_valid(interaction_card):
		return interaction_card
	var card := InteractionCardT.new()
	card.name = "InteractionCard"
	card.text_scale = text_scale
	card.handle_cancel_action = false   # the orchestrator routes the close actions
	_window_layer.add_child(card)
	card.choice_selected.connect(_on_card_chosen)
	card.dismissed.connect(func() -> void: close_interaction_card())
	interaction_card = card
	return card


## Whose card was clicked, while the choice is told: a card opened by the answer is not asked the same question again (cloud U,
## 2026-12-23: the notice board's laws opened once a session, for the second page took the click that had opened it and closed).
var interaction_card_chosen_from: Object = null


func _on_card_chosen(id: String) -> void:
	interaction_card_chosen_from = interaction_card_owner
	interaction_card_choice.emit(player_slot, id)
	interaction_card_chosen_from = null


## Opens the card with `spec` (see InteractionCard.configure_card). Other modals of this slot close first.
func open_interaction_card(spec: Dictionary) -> Dictionary:
	_ensure_built()
	if exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open):
		return {"ok": false, "error": "blocked by active dialogue, pause menu, or photo mode"}
	var was_open := _card_open
	if exclusive_modals:
		_close_screens_and_console(true)   # the card itself stays: this call refreshes it or hands it to a new owner
	var card := ensure_interaction_card()
	var card_spec := spec
	var new_owner: Object = null
	if spec.has("owner"):
		new_owner = spec["owner"] as Object
		card_spec = spec.duplicate()
		card_spec.erase("owner")
	var prev_owner := interaction_card_owner if (interaction_card_owner != null and is_instance_valid(interaction_card_owner)) else null
	interaction_card_owner = new_owner
	# This slot's text size, whatever scale the system that asks was built with (most never hear of a change).
	if card_spec.has("text_scale"):
		card_spec = card_spec.duplicate()
		card_spec.erase("text_scale")
	card.set(&"text_scale", text_scale)
	card.call(&"configure_card", card_spec)
	card.call(&"open")
	_card_open = true
	if was_open and prev_owner != new_owner:
		interaction_card_owner_changed.emit(player_slot, prev_owner, new_owner)
	if not was_open:
		play_ui_foley(&"panel_open")
		_sync_console_mouse_mode(true)
	_sync_suppression()
	if not was_open:
		interaction_card_toggled.emit(player_slot, true)
	return {"ok": true, "open": true, "rect": card.call(&"card_rect")}


func close_interaction_card() -> Dictionary:
	_ensure_built()
	if not _card_open:
		return {"ok": true, "open": false}
	_card_open = false
	interaction_card_owner = null
	if interaction_card != null and is_instance_valid(interaction_card):
		interaction_card.call(&"close")
	play_ui_foley(&"panel_close")
	_sync_console_mouse_mode(false)
	_sync_suppression()
	interaction_card_toggled.emit(player_slot, false)
	return {"ok": true, "open": false}


func is_interaction_card_open() -> bool:
	return _card_open


func _teardown_interaction_card() -> void:
	_card_open = false
	if interaction_card != null and is_instance_valid(interaction_card):
		if interaction_card.get_parent() != null:
			interaction_card.get_parent().remove_child(interaction_card)
		interaction_card.free()
	interaction_card = null


func _world_seed_for_sims() -> int:
	if _valley_session_ref != null:
		return maxi(1, _valley_session_ref.world_seed)
	if _chronicle_ref != null and _chronicle_ref.has_method(&"get_seed"):
		return maxi(1, int(_chronicle_ref.call(&"get_seed")))
	return 424242 + player_slot


func _current_tick_for_sims() -> int:
	if _chronicle_ref != null and _chronicle_ref.has_method(&"get_tick"):
		return maxi(0, int(_chronicle_ref.call(&"get_tick")))
	if weather_sim != null:
		return maxi(0, weather_sim.current_tick)
	return 1440


## Lazily builds and caches the live 10-chapter WorldCodexModel (850+ entries incl. Institutions, Craftworks, Civic, Almanac & Wave 6 Pillars).
func ensure_codex_model() -> WorldCodexModel:
	_ensure_built()
	if codex_model == null:
		codex_model = WorldCodexModelT.new(_world_seed_for_sims(), _chronicle_ref, true, "", true, true)
		codex_model.attach_notice_feed(_notice_feed)
	codex_model.register_slot(player_slot)
	# Auto-discover the player's local biome & starter world architecture for living field-note discovery.
	if codex_model.get_slot_discovered_ids(player_slot).is_empty():
		var starter_ids: Array[String] = [_active_biome_id, "tavern", "smithy", "granary", "mill"]
		for cid: String in codex_model.get_chapter_order():
			var cids := codex_model.get_chapter_entry_ids(cid)
			if not cids.is_empty():
				starter_ids.append(cids[0])
		codex_model.discover_batch(player_slot, starter_ids, "world_arrival", _current_tick_for_sims())
	return codex_model


func _ensure_codex_overlay() -> WorldCodexScreen:
	_ensure_built()
	var model := ensure_codex_model()
	if _codex_overlay != null and is_instance_valid(_codex_overlay) and codex_screen != null and is_instance_valid(codex_screen):
		codex_screen.bind_model(model, player_slot)
		return codex_screen

	_teardown_codex_overlay()
	var codex_win := _make_surface_window("CodexWindow", ScreenWords.w("hud.codex"), func() -> void: close_codex())
	_codex_overlay = codex_win
	var screen_wrap := _make_surface_wrap(codex_win, "CodexScreenWrap")

	var eff_h := int(_effective_viewport_size().y)
	var eff_sc := _surface_text_scale()
	codex_screen = WorldCodexScreenT.new(model, player_slot, _codex_skin_id, false)
	codex_screen.name = "WorldCodexScreen"
	codex_screen.active_text_scale = eff_sc
	codex_screen.active_viewport_h = eff_h
	codex_screen.rotation = 0.0
	screen_wrap.add_child(codex_screen)
	codex_screen.apply_skin(_codex_skin_id, eff_sc, eff_h)
	codex_screen.refresh_all()
	for sig: StringName in [&"entry_selected", &"chapter_changed", &"skin_changed"]:
		codex_screen.connect(sig, _on_surface_content_changed.unbind(1))
	# The focus stands on the book when it opens: without it a pad could turn no page here, only close it. The back keys
	# stay with this orchestrator, as for every window of its slot.
	PadNavT.attach(codex_win, {"preferred": func() -> Control: return PadNavT.first_focusable(codex_screen)})
	_refresh_codex_window_title()
	return codex_screen


func _refresh_codex_window_title() -> void:
	if _codex_overlay == null or not is_instance_valid(_codex_overlay) or codex_model == null:
		return
	_codex_overlay.call(&"set_title", ScreenWords.w("hud.codex"), codex_screen.pages_line() if codex_screen != null else "")


func _set_codex_visible_internal(open_now: bool) -> void:
	_codex_open = open_now
	if _codex_overlay != null and is_instance_valid(_codex_overlay):
		_codex_overlay.visible = open_now


func _teardown_codex_overlay() -> void:
	_codex_open = false
	if codex_screen != null and is_instance_valid(codex_screen):
		codex_screen.teardown()
	if _codex_overlay != null and is_instance_valid(_codex_overlay):
		if _codex_overlay.get_parent() != null:
			_codex_overlay.get_parent().remove_child(_codex_overlay)
		_codex_overlay.free()
	_codex_overlay = null
	codex_screen = null


## Opens the live Illustrated World Codex overlay cleanly inside the running world.
func open_codex(chapter_id: String = "", skin_id: String = "") -> Dictionary:
	_ensure_built()
	if exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open):
		return {"ok": false, "error": "blocked by active dialogue, pause menu, or photo mode"}
	if exclusive_modals:
		_syncing_modals = true
		if screens_host != null and screens_host.is_open():
			screens_host.close()
		if _dev_console_open:
			_dev_console_open = false
			if dev_console != null:
				dev_console.set_open(false)
		if _notice_board_open:
			_set_notice_board_visible_internal(false)
		if _atlas_open:
			_set_atlas_visible_internal(false)
		_syncing_modals = false

	var scr := _ensure_codex_overlay()
	var norm_skin := skin_id.strip_edges().to_lower()
	if norm_skin in WorldCodexScreen.SUPPORTED_QUICK_SKINS:
		_codex_skin_id = norm_skin
		scr.apply_skin(norm_skin, _surface_text_scale(), int(_effective_viewport_size().y))
	var norm_ch := chapter_id.strip_edges().to_lower()
	var valid_chapters: Array[String] = codex_model.get_chapter_order() if codex_model != null else WorldCodexModel.CHAPTER_ORDER_ALL
	if norm_ch in valid_chapters:
		scr.select_chapter(norm_ch)
	_refresh_codex_window_title()
	_set_codex_visible_internal(true)
	_queue_text_floor_pass()
	play_ui_foley(&"parchment_turn")
	_sync_console_mouse_mode(true)
	_sync_suppression()
	codex_toggled.emit(player_slot, true)
	return {
		"ok": true,
		"open": true,
		"total_entries": codex_model.total_entry_count() if codex_model != null else 0,
		"chapter": scr.active_chapter,
		"skin": scr.get_active_skin_id(),
	}


## Closes the live Illustrated World Codex overlay and restores world HUD / player controls.
func close_codex() -> Dictionary:
	_ensure_built()
	if not _codex_open:
		return {"ok": true, "open": false}
	_set_codex_visible_internal(false)
	play_ui_foley(&"panel_close")
	_sync_console_mouse_mode(false)
	_sync_suppression()
	codex_toggled.emit(player_slot, false)
	return {"ok": true, "open": false}


func toggle_codex() -> Dictionary:
	if _codex_open:
		return close_codex()
	return open_codex()


## Lazily builds and synthesizes RumourContractEngine from the live Chronicle for the active slot.
func ensure_rumour_engine() -> RumourContractEngine:
	_ensure_built()
	if rumour_engine == null:
		rumour_engine = RumourContractEngineT.new(_world_seed_for_sims(), _current_tick_for_sims())
		rumour_engine.attach_notice_feed(_notice_feed)
		rumour_engine.apply_knobs(preload("res://core/journey_knobs.gd").overrides_of(_valley_session_ref))   # cloud T config: systems.rumor_delay
	if not rumour_engine.is_slot_active(player_slot):
		var pid := (0x14 << 56) | (player_slot + 1)
		rumour_engine.join_slot(player_slot, pid, "Slot_%d" % player_slot, 250)
	if rumour_engine.list_contracts().is_empty() and _chronicle_ref != null:
		rumour_engine.synthesize_from_chronicle(_chronicle_ref)
	return rumour_engine


func _ensure_notice_board_overlay() -> NoticeBoardView:
	_ensure_built()
	var eng := ensure_rumour_engine()
	var ledger: ItemLedger = m9_world.item_ledger if m9_world != null else null
	var skin_id := screens_host.settlement_culture if (screens_host != null and screens_host.settlement_culture != "") else "hearthfolk"
	if _notice_board_overlay != null and is_instance_valid(_notice_board_overlay) and notice_board_view != null and is_instance_valid(notice_board_view):
		notice_board_view.bind_engine(eng, player_slot, skin_id, ledger, _notice_feed, int(_effective_viewport_size().y))
		return notice_board_view

	_teardown_notice_board_overlay()
	var board_win := _make_surface_window("NoticeBoardWindow", ScreenWords.w("hud.notice_board"), func() -> void: close_notice_board())
	_notice_board_overlay = board_win
	var view_wrap := _make_surface_wrap(board_win, "NoticeBoardViewWrap")

	notice_board_view = NoticeBoardViewT.new()
	notice_board_view.name = "NoticeBoardView"
	notice_board_view.rotation = 0.0
	notice_board_view.command_requested.connect(_on_notice_board_command_requested)
	view_wrap.add_child(notice_board_view)
	notice_board_view.bind_engine(eng, player_slot, skin_id, ledger, _notice_feed, int(_effective_viewport_size().y))
	notice_board_view.contract_selected.connect(_on_surface_content_changed.unbind(1))
	_refresh_notice_board_window_title()
	return notice_board_view


func _refresh_notice_board_window_title() -> void:
	if _notice_board_overlay == null or not is_instance_valid(_notice_board_overlay):
		return
	var writs := rumour_engine.list_contracts().size() if rumour_engine != null else 0
	var where := _last_place_name.strip_edges()
	var sub := (ScreenWords.w("hud.writs_posted", {"writs": int(writs)})) if writs != 1 else ScreenWords.w("hud.n_1_writ_posted")
	_notice_board_overlay.call(&"set_title", ScreenWords.w("hud.notice_board"), ("%s · %s" % [where, sub]) if where != "" else sub)


func _on_notice_board_command_requested(op_name: StringName, args: Dictionary, req_slot: int) -> void:
	if rumour_engine == null:
		return
	var sl := req_slot if req_slot >= 0 else player_slot
	var cid := int(args.get("contract_id", 0))
	var ledger: ItemLedger = m9_world.item_ledger if m9_world != null else null
	match op_name:
		&"emergent_accept_contract":
			rumour_engine.accept_contract(sl, cid)
		&"emergent_investigate_clue":
			rumour_engine.investigate_clue(sl, cid, String(args.get("clue_id", "")))
		&"emergent_deduce_culprit":
			rumour_engine.deduce_culprit(sl, cid, int(args.get("accused_suspect_id", 0)), _chronicle_ref)
		&"emergent_cover_up":
			rumour_engine.cover_up(sl, cid, _chronicle_ref)
		&"emergent_claim_bounty":
			rumour_engine.claim_bounty(sl, cid, ledger)
	SettlementReasons.on_contract(_valley_session_ref, sl, rumour_engine, op_name, cid)  # B1: region on, pinned where it is
	if notice_board_view != null and is_instance_valid(notice_board_view):
		notice_board_view.refresh()
	_queue_text_floor_pass()


func _set_notice_board_visible_internal(open_now: bool) -> void:
	_notice_board_open = open_now
	if _notice_board_overlay != null and is_instance_valid(_notice_board_overlay):
		_notice_board_overlay.visible = open_now


func _teardown_notice_board_overlay() -> void:
	_notice_board_open = false
	if notice_board_view != null and is_instance_valid(notice_board_view):
		if notice_board_view.command_requested.is_connected(_on_notice_board_command_requested):
			notice_board_view.command_requested.disconnect(_on_notice_board_command_requested)
		notice_board_view.engine = null
		notice_board_view.ledger = null
		notice_board_view.notice_feed = null
	if _notice_board_overlay != null and is_instance_valid(_notice_board_overlay):
		if _notice_board_overlay.get_parent() != null:
			_notice_board_overlay.get_parent().remove_child(_notice_board_overlay)
		_notice_board_overlay.free()
	_notice_board_overlay = null
	notice_board_view = null


## Opens the live Emergent Notice-Board & Investigation Clue Web overlay inside the running world.
func open_notice_board(contract_id: int = 0) -> Dictionary:
	_ensure_built()
	if exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open):
		return {"ok": false, "error": "blocked by active dialogue, pause menu, or photo mode"}
	if exclusive_modals:
		_syncing_modals = true
		if screens_host != null and screens_host.is_open():
			screens_host.close()
		if _dev_console_open:
			_dev_console_open = false
			if dev_console != null:
				dev_console.set_open(false)
		if _codex_open:
			_set_codex_visible_internal(false)
		if _atlas_open:
			_set_atlas_visible_internal(false)
		_syncing_modals = false

	var nb := _ensure_notice_board_overlay()
	if contract_id != 0:
		nb.select_contract(contract_id)
	_refresh_notice_board_window_title()
	_set_notice_board_visible_internal(true)
	_queue_text_floor_pass()
	play_ui_foley(&"panel_open")
	_sync_console_mouse_mode(true)
	_sync_suppression()
	notice_board_toggled.emit(player_slot, true)
	return {
		"ok": true,
		"open": true,
		"contract_count": rumour_engine.list_contracts().size() if rumour_engine != null else 0,
		"archetypes": rumour_engine.list_archetypes_present() if rumour_engine != null else [],
		"selected_contract_id": nb.selected_contract_id,
	}


## Closes the live Emergent Notice-Board overlay and restores world HUD / player controls.
func close_notice_board() -> Dictionary:
	_ensure_built()
	if not _notice_board_open:
		return {"ok": true, "open": false}
	_set_notice_board_visible_internal(false)
	play_ui_foley(&"panel_close")
	_sync_console_mouse_mode(false)
	_sync_suppression()
	notice_board_toggled.emit(player_slot, false)
	return {"ok": true, "open": false}


func toggle_notice_board() -> Dictionary:
	if _notice_board_open:
		return close_notice_board()
	return open_notice_board()


# ------------------------------------------------------------------------------
# Live M14 Photo Mode Integration (Pause Menus + InputMap + DevConsole)
# ------------------------------------------------------------------------------

func _resolve_photo_anchor_and_floor(anchor_override: Variant = null) -> Dictionary:
	if anchor_override is Vector3:
		var av := anchor_override as Vector3
		return {"anchor": av, "floor_y": av.y - 1.35}
	if _photo_anchor_provider.is_valid():
		var pv: Variant = _photo_anchor_provider.call()
		if pv is Dictionary:
			var pd: Dictionary = pv as Dictionary
			if pd.get("anchor") is Vector3:
				return {
					"anchor": pd["anchor"] as Vector3,
					"floor_y": float(pd.get("floor_y", (pd["anchor"] as Vector3).y - 1.35)),
				}
		elif pv is Vector3:
			var pv3 := pv as Vector3
			return {"anchor": pv3, "floor_y": pv3.y - 1.35}
	var parent_n := get_parent()
	if parent_n != null:
		var actor_v: Variant = parent_n.get("player_actor")
		if actor_v == null and parent_n.get("pc") != null:
			var pc_v: Variant = parent_n.get("pc")
			if pc_v is Object:
				actor_v = (pc_v as Object).get("actor")
		if actor_v is Node3D and is_instance_valid(actor_v):
			var ap := (actor_v as Node3D).global_position
			return {"anchor": ap + Vector3(0.0, 1.35, 0.0), "floor_y": ap.y}
	var vp := get_viewport()
	if vp != null and vp.get_camera_3d() != null:
		var cp := vp.get_camera_3d().global_position
		return {"anchor": cp, "floor_y": cp.y - 1.35}
	return {"anchor": Vector3(0.0, 1.5, 0.0), "floor_y": 0.0}


func _find_parent_player_controller() -> Object:
	var parent_n := get_parent()
	if parent_n == null:
		return null
	var ctrl_v: Variant = parent_n.get("player_ctrl")
	if ctrl_v is Object and is_instance_valid(ctrl_v):
		return ctrl_v as Object
	var pc_v: Variant = parent_n.get("pc")
	if pc_v is Object and is_instance_valid(pc_v):
		return pc_v as Object
	return null


func _hide_photo_parent_huds() -> void:
	_restore_photo_hidden_layers()
	var parent_n := get_parent()
	if parent_n == null:
		return
	for prop_name: String in ["_hud_layer", "hud"]:
		var hv: Variant = parent_n.get(prop_name)
		if hv is CanvasLayer and is_instance_valid(hv):
			var cl := hv as CanvasLayer
			if cl == self:
				continue
			# ValleyHUD is already suppressed smoothly by LivingValley.sync_modal_input_state().
			if cl is ValleyHUD:
				continue
			var iid := cl.get_instance_id()
			_photo_hidden_layers.append(cl)
			_photo_hidden_saved[iid] = cl.visible
			cl.visible = false


func _restore_photo_hidden_layers() -> void:
	for cl: CanvasLayer in _photo_hidden_layers:
		if is_instance_valid(cl):
			var iid := cl.get_instance_id()
			cl.visible = bool(_photo_hidden_saved.get(iid, true))
	_photo_hidden_layers.clear()
	_photo_hidden_saved.clear()


## Enters live M14 Photo Mode, closing modals, suppressing world HUD chrome, and activating free-orbit camera.
func enter_photo_mode(anchor_override: Variant = null, opts: Dictionary = {}) -> Dictionary:
	_ensure_built()
	if not allow_photo_mode or photo_mode == null or not is_instance_valid(photo_mode):
		return {"ok": false, "error": "photo mode unavailable"}
	if exclusive_modals and (_dialogue_open or _pause_open):
		return {"ok": false, "error": "blocked by active dialogue or pause menu"}
	if is_photo_mode_open():
		return {"ok": true, "active": true, "already_active": true, "summary": photo_mode.state_summary()}

	if screens_host != null and screens_host.is_open():
		_syncing_modals = true
		screens_host.close()
		_syncing_modals = false
	if _dev_console_open:
		_syncing_modals = true
		_dev_console_open = false
		if dev_console != null:
			dev_console.set_open(false)
		_syncing_modals = false
	if _codex_open or _notice_board_open or _atlas_open:
		_syncing_modals = true
		if _codex_open:
			_set_codex_visible_internal(false)
		if _notice_board_open:
			_set_notice_board_visible_internal(false)
		if _atlas_open:
			_set_atlas_visible_internal(false)
		_syncing_modals = false

	var resolved := _resolve_photo_anchor_and_floor(anchor_override)
	var anchor: Vector3 = resolved["anchor"] as Vector3
	photo_mode.default_floor_y = float(resolved["floor_y"])
	photo_mode.voxel_volume = null
	if _input_binder != null:
		photo_mode.bind_input_binder(_input_binder, player_slot)

	var pctrl := _find_parent_player_controller()
	if pctrl != null and pctrl.get("input_enabled") is bool:
		_photo_prev_ctrl_enabled = bool(pctrl.get("input_enabled"))
		_photo_ctrl_touched = true
		pctrl.set("input_enabled", false)
	else:
		_photo_ctrl_touched = false

	if not DisplayServer.get_name().to_lower().contains("headless"):
		MouseCaptureOwner.hold(self, &"photo", true, player_slot)

	_hide_photo_parent_huds()
	if perf_telemetry_hud != null and is_instance_valid(perf_telemetry_hud):
		perf_telemetry_hud.set_suppressed(true, &"photo_mode")
	if hud_root != null:
		hud_root.visible = false

	photo_mode.activate(anchor, null, player_slot, true)
	if opts.has("filter_preset"):
		photo_mode.set_filter_preset(StringName(String(opts["filter_preset"])))
	if opts.has("yaw_deg") or opts.has("pitch_deg") or opts.has("orbit_radius_m"):
		photo_mode.set_orbit(
			float(opts.get("yaw_deg", photo_mode.yaw_deg)),
			float(opts.get("pitch_deg", photo_mode.pitch_deg)),
			float(opts.get("orbit_radius_m", photo_mode.orbit_radius_m))
		)
	if opts.has("fov_deg"):
		photo_mode.set_fov(float(opts["fov_deg"]))
	if opts.has("exposure"):
		photo_mode.set_exposure(float(opts["exposure"]))
	if opts.has("vignette"):
		photo_mode.set_vignette(float(opts["vignette"]))
	return {"ok": true, "active": true, "summary": photo_mode.state_summary()}


## Exits live Photo Mode cleanly, restoring active player camera, HUD chrome, and controls with 0 leaks.
func exit_photo_mode() -> Dictionary:
	_ensure_built()
	if photo_mode == null or not is_instance_valid(photo_mode):
		_photo_mode_open = false
		return {"ok": true, "active": false}
	if not photo_mode.active and not _photo_mode_open:
		return {"ok": true, "active": false, "already_inactive": true}
	photo_mode.deactivate()
	return {"ok": true, "active": false, "summary": photo_mode.state_summary()}


func toggle_photo_mode(anchor_override: Variant = null, opts: Dictionary = {}) -> Dictionary:
	if is_photo_mode_open():
		return exit_photo_mode()
	return enter_photo_mode(anchor_override, opts)


func _on_photo_mode_toggled(sl: int, active_now: bool) -> void:
	if sl != player_slot:
		return
	_photo_mode_open = active_now
	if not active_now:
		if hud_root != null and is_instance_valid(hud_root):
			hud_root.visible = true
		_restore_photo_hidden_layers()
		if _photo_ctrl_touched:
			var pctrl := _find_parent_player_controller()
			if pctrl != null and is_instance_valid(pctrl) and not is_any_modal_open():
				# Never leave gameplay input stuck false when no modal remains open (A9: opening Photo Mode from Pause Menu).
				pctrl.set("input_enabled", true)
			_photo_ctrl_touched = false
		var vp_pm_exit := get_viewport() if is_inside_tree() else null
		if vp_pm_exit != null:
			vp_pm_exit.gui_release_focus()
		MouseCaptureOwner.hold(self, &"photo", false, player_slot)
	_sync_suppression()
	photo_mode_toggled.emit(player_slot, active_now)


func _on_screens_host_opened(sl: int, sid: StringName) -> void:
	if sl != player_slot:
		return
	if exclusive_modals and not _syncing_modals:
		if _dev_console_open:
			_dev_console_open = false
			if dev_console != null:
				dev_console.set_open(false)
		if _codex_open:
			_set_codex_visible_internal(false)
		if _notice_board_open:
			_set_notice_board_visible_internal(false)
		if _atlas_open:
			_set_atlas_visible_internal(false)
	_sync_suppression()
	play_ui_foley(&"panel_open")
	screen_opened.emit(sl, sid)


func _on_screens_host_closed(sl: int, prev: StringName) -> void:
	if sl != player_slot:
		return
	_sync_suppression()
	play_ui_foley(&"panel_close")
	screen_closed.emit(sl, prev)


func _on_dev_console_toggled(open_now: bool) -> void:
	if _dev_console_open != open_now:
		_dev_console_open = open_now
		if open_now and exclusive_modals and not _syncing_modals:
			_syncing_modals = true
			if screens_host != null and screens_host.is_open():
				screens_host.close()
			if _codex_open:
				_set_codex_visible_internal(false)
			if _notice_board_open:
				_set_notice_board_visible_internal(false)
			if _atlas_open:
				_set_atlas_visible_internal(false)
			_syncing_modals = false
		_sync_suppression()
	dev_console_toggled.emit(player_slot, open_now)


func _sync_console_mouse_mode(open_now: bool) -> void:
	if not manage_mouse_mode:
		return
	MouseCaptureOwner.hold(self, &"console", open_now, player_slot)


func _sync_suppression() -> void:
	if not _built:
		return
	var scr_open: bool = screens_host != null and screens_host.is_open()
	var prev_suppressed: bool = _hud_suppressed
	_hud_suppressed = _dialogue_open or _pause_open or scr_open or _dev_console_open or _photo_mode_open or _codex_open or _notice_board_open or _atlas_open or _card_open

	# 1. OnboardingOverlay suppression reasons
	if onboarding_overlay != null:
		onboarding_overlay.set_suppressed_reason(&"dialogue", _dialogue_open)
		onboarding_overlay.set_suppressed_reason(&"pause", _pause_open)
		onboarding_overlay.set_suppressed_reason(&"modal", scr_open)
		onboarding_overlay.set_suppressed_reason(&"dev_console", _dev_console_open)
		onboarding_overlay.set_suppressed_reason(&"photo_mode", _photo_mode_open)
		onboarding_overlay.set_suppressed_reason(&"almanac", calendar_season_hud != null and is_instance_valid(calendar_season_hud) and calendar_season_hud.almanac_expanded)
		onboarding_overlay.set_suppressed_reason(&"codex", _codex_open)
		onboarding_overlay.set_suppressed_reason(&"notice_board", _notice_board_open)
		onboarding_overlay.set_suppressed_reason(&"atlas", _atlas_open)
		onboarding_overlay.set_suppressed_reason(&"interaction_card", _card_open)

	# 2. NoticeToastBar suppression
	if notice_toast_bar != null:
		notice_toast_bar.set_suppressed(_hud_suppressed)

	# 3. Ambient CalendarHud (hidden by default) + Atlas Pill (hidden by default) + Seasonal Almanac (on-demand)
	if calendar_hud != null:
		if show_ambient_calendar_hud:
			# Any window, card or dialogue of this slot hides the ambient calendar (it would sit under the scrim).
			calendar_hud.visible = not _hud_suppressed
		else:
			calendar_hud.visible = false
	if atlas_status_pill != null and is_instance_valid(atlas_status_pill):
		atlas_status_pill.visible = show_atlas_pill and (not _hud_suppressed) and (not _photo_mode_open) and (not _atlas_open)
	if calendar_season_hud != null and is_instance_valid(calendar_season_hud):
		calendar_season_hud.set_paused_hidden(_pause_open)
		calendar_season_hud.set_photo_mode_hidden(_photo_mode_open)
		var want_season_hud_vis := show_season_calendar_hud or calendar_season_hud.almanac_expanded
		var modal_hide_csh := (not want_season_hud_vis) or _dialogue_open or scr_open or _dev_console_open or _codex_open or _notice_board_open or _atlas_open or _card_open
		calendar_season_hud.set_modal_hidden(modal_hide_csh)
		if _season_hud_host != null and is_instance_valid(_season_hud_host):
			_season_hud_host.visible = calendar_season_hud.visible
	if perf_telemetry_hud != null and is_instance_valid(perf_telemetry_hud):
		perf_telemetry_hud.set_suppressed(_photo_mode_open, &"photo_mode")
		perf_telemetry_hud.set_suppressed(_pause_open, &"pause")
		perf_telemetry_hud.set_suppressed(_dialogue_open, &"dialogue")
		perf_telemetry_hud.set_suppressed(scr_open, &"modal")
		perf_telemetry_hud.set_suppressed(_codex_open, &"codex")
		perf_telemetry_hud.set_suppressed(_notice_board_open, &"notice_board")
		perf_telemetry_hud.set_suppressed(_atlas_open, &"atlas")
		perf_telemetry_hud.set_suppressed(_card_open, &"interaction_card")

	# 4. Registered world HUD prompts
	if _hud_suppressed != prev_suppressed:
		_apply_prompts_suppression(_hud_suppressed)
	elif _hud_suppressed:
		for p: Control in _prompt_nodes:
			if is_instance_valid(p):
				p.visible = false

	# 5. Disable PlayerScreensHost hotkeys while Dialogue, PauseMenu, DevConsole, Codex, Notice-Board, Atlas, or Photo Mode owns input
	if screens_host != null:
		screens_host.input_enabled = (not _dialogue_open) and (not _pause_open) and (not _dev_console_open) and (not _photo_mode_open) and (not _codex_open) and (not _notice_board_open) and (not _atlas_open) and (not _card_open)

	var reasons: Array[StringName] = get_active_suppression_reasons()
	if _hud_suppressed != prev_suppressed:
		suppression_changed.emit(player_slot, _hud_suppressed, reasons)
	modal_state_changed.emit(player_slot, get_suppression_state())

	# 6. Captions: a window, card or dialogue of this slot covers the caption pill's place, so the strip rests
	#    while one is open. Done after the signals so a scene that also drives the strip hears the final word here.
	if _caption_strip != null and is_instance_valid(_caption_strip):
		var cover_open := scr_open or _codex_open or _notice_board_open or _atlas_open or _card_open or _photo_mode_open
		if cover_open:
			_caption_strip.set_suppressed(true)
			_caption_suppressed_by_window = true
		elif _caption_suppressed_by_window:
			_caption_suppressed_by_window = false
			if not _hud_suppressed:
				_caption_strip.set_suppressed(false)


func _apply_prompts_suppression(suppress_now: bool) -> void:
	for i in range(_prompt_nodes.size() - 1, -1, -1):
		var p: Control = _prompt_nodes[i]
		if not is_instance_valid(p):
			_prompt_nodes.remove_at(i)
			continue
		var iid: int = p.get_instance_id()
		if suppress_now:
			_prompt_saved_visible[iid] = p.visible
			p.visible = false
		else:
			p.visible = bool(_prompt_saved_visible.get(iid, true))


# ------------------------------------------------------------------------------
# InputMap / InputBinder Action Routing (ZERO raw KEY_* / MOUSE_BUTTON_*)
# ------------------------------------------------------------------------------

## Programmatic & test-friendly canonical action router (accepts InputMap action IDs).
func handle_input_action(action_id: StringName) -> bool:
	_ensure_built()
	if action_id == PHOTO_MODE_ACTION:
		if allow_photo_mode:
			if _photo_mode_open:
				exit_photo_mode()
				return true
			if not (exclusive_modals and is_any_modal_open()):
				return bool(enter_photo_mode().get("ok", false))
		return false
	if _photo_mode_open:
		if action_id in CLOSE_ACTIONS:
			exit_photo_mode()
			return true
		return false
	if action_id == PERF_TELEMETRY_ACTION:
		if allow_perf_telemetry and not (_dialogue_open or _pause_open):
			toggle_perf_telemetry()
			return true
		return false
	if action_id == DEV_CONSOLE_ACTION:
		if allow_dev_console and not (exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open)):
			toggle_dev_console()
			return true
		return false
	if _dev_console_open:
		if action_id in CLOSE_ACTIONS:
			set_dev_console_open(false)
			return true
		return false
	if _codex_open:
		if action_id in CLOSE_ACTIONS:
			close_codex()
			return true
		return false
	if _notice_board_open:
		if action_id in CLOSE_ACTIONS:
			close_notice_board()
			return true
		return false
	if _atlas_open:
		if action_id == ATLAS_MAP_ACTION or action_id in CLOSE_ACTIONS:
			close_atlas()
			return true
		return false
	if _card_open:
		if action_id in CLOSE_ACTIONS:
			close_interaction_card()
			return true
		return false
	if _dialogue_open or _pause_open:
		return false
	if route_open_map_to_atlas and action_id == ATLAS_MAP_ACTION:
		if not is_screens_open():
			toggle_atlas()
			return true
	return screens_host.handle_hotkey(action_id)


func dispatch_input_event(event: InputEvent) -> bool:
	if event == null or not _built:
		return false
	if allow_photo_mode and InputMap.has_action(PHOTO_MODE_ACTION) and event.is_action_pressed(PHOTO_MODE_ACTION):
		if _photo_mode_open:
			exit_photo_mode()
			return true
		if not (exclusive_modals and is_any_modal_open()):
			return bool(enter_photo_mode().get("ok", false))
		return false
	if _photo_mode_open:
		if photo_mode != null and is_instance_valid(photo_mode) and photo_mode.handle_input_event(event):
			return true
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				exit_photo_mode()
				return true
		return false
	if allow_perf_telemetry and InputMap.has_action(PERF_TELEMETRY_ACTION) and event.is_action_pressed(PERF_TELEMETRY_ACTION):
		if not (_dialogue_open or _pause_open):
			toggle_perf_telemetry()
			return true
		return false
	if allow_dev_console and InputMap.has_action(DEV_CONSOLE_ACTION) and event.is_action_pressed(DEV_CONSOLE_ACTION):
		if not (exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open)):
			toggle_dev_console()
			return true
		return false
	if _dev_console_open:
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				set_dev_console_open(false)
				return true
		return false
	if _codex_open:
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				close_codex()
				return true
		return false
	if _notice_board_open:
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				close_notice_board()
				return true
		return false
	if _atlas_open:
		if InputMap.has_action(ATLAS_MAP_ACTION) and event.is_action_pressed(ATLAS_MAP_ACTION):
			close_atlas()
			return true
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				close_atlas()
				return true
		return false
	if _card_open:
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				close_interaction_card()
				return true
		return false
	if _dialogue_open or _pause_open:
		return false
	if route_open_map_to_atlas and InputMap.has_action(ATLAS_MAP_ACTION) and event.is_action_pressed(ATLAS_MAP_ACTION):
		if not is_screens_open():
			toggle_atlas()
			return true
	return screens_host.dispatch_input_event(event)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_inside_tree() or not _built:
		return
	if allow_photo_mode and InputMap.has_action(PHOTO_MODE_ACTION) and event.is_action_pressed(PHOTO_MODE_ACTION):
		if _photo_mode_open:
			exit_photo_mode()
			var vp_pm := get_viewport()
			if vp_pm != null:
				vp_pm.set_input_as_handled()
			return
		if not (exclusive_modals and is_any_modal_open()):
			enter_photo_mode()
			var vp_pm2 := get_viewport()
			if vp_pm2 != null:
				vp_pm2.set_input_as_handled()
			return
	if _photo_mode_open:
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				exit_photo_mode()
				var vp_pm3 := get_viewport()
				if vp_pm3 != null:
					vp_pm3.set_input_as_handled()
				return
		return
	if allow_perf_telemetry and InputMap.has_action(PERF_TELEMETRY_ACTION) and event.is_action_pressed(PERF_TELEMETRY_ACTION):
		if not (_dialogue_open or _pause_open):
			toggle_perf_telemetry()
			var vp_pf := get_viewport()
			if vp_pf != null:
				vp_pf.set_input_as_handled()
		return
	if allow_dev_console and InputMap.has_action(DEV_CONSOLE_ACTION) and event.is_action_pressed(DEV_CONSOLE_ACTION):
		if not (exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open)):
			toggle_dev_console()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
		return
	if _dev_console_open:
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				set_dev_console_open(false)
				var vp2 := get_viewport()
				if vp2 != null:
					vp2.set_input_as_handled()
				return
	if _codex_open:
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				close_codex()
				var vp3 := get_viewport()
				if vp3 != null:
					vp3.set_input_as_handled()
				return
	if _notice_board_open:
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				close_notice_board()
				var vp4 := get_viewport()
				if vp4 != null:
					vp4.set_input_as_handled()
				return
	if _atlas_open:
		if InputMap.has_action(ATLAS_MAP_ACTION) and event.is_action_pressed(ATLAS_MAP_ACTION):
			close_atlas()
			var vp5 := get_viewport()
			if vp5 != null:
				vp5.set_input_as_handled()
			return
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				close_atlas()
				var vp6 := get_viewport()
				if vp6 != null:
					vp6.set_input_as_handled()
				return
	if _card_open:
		for c_act: StringName in CLOSE_ACTIONS:
			if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
				close_interaction_card()
				var vp7 := get_viewport()
				if vp7 != null:
					vp7.set_input_as_handled()
				return


# ------------------------------------------------------------------------------
# Viewport Layout (Calendar top-right, Toasts strictly under Calendar, Console top-center)
# ------------------------------------------------------------------------------

func _effective_viewport_size() -> Vector2:
	if viewport_h_override > 0:
		return Vector2(float(viewport_h_override) * (16.0 / 9.0), float(viewport_h_override))
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x >= 320.0 and sz.y >= 240.0:
			return sz
	return Vector2(1600.0, 900.0)


func _on_viewport_resized() -> void:
	_layout_hud()


func _layout_hud() -> void:
	var _pt := Time.get_ticks_usec()
	if not _built:
		return
	LoadTrace.add("HL.2994", _pt)
	_pt = Time.get_ticks_usec()
	var vs: Vector2 = _effective_viewport_size()
	# Ambient HUD pieces live inside the 16:9 HUD frame (UiMetrics.hud_frame), 32 du from every canvas edge.
	# The valley HUD owns: compass top centre (420x30), vitals bottom-left, weapon strip bottom-right, caption
	# pill bottom centre; notice toasts hang top-right from the frame's top edge.
	LoadTrace.add("HL.2996", _pt)
	_pt = Time.get_ticks_usec()
	var frame: Rect2 = UiMetricsT.hud_frame(vs, false)
	LoadTrace.add("HL.3000", _pt)
	_pt = Time.get_ticks_usec()
	var compass_bottom: float = frame.position.y + 30.0

	# 1. CalendarHud top-right of the HUD frame (only shown when the scene asks for the ambient calendar)
	LoadTrace.add("HL.3001", _pt)
	_pt = Time.get_ticks_usec()
	var cal_bottom: float = frame.position.y
	LoadTrace.add("HL.3004", _pt)
	_pt = Time.get_ticks_usec()
	var cal_visible: bool = calendar_hud != null and calendar_hud.visible
	LoadTrace.add("HL.3005", _pt)
	_pt = Time.get_ticks_usec()
	if calendar_hud != null:
		var cal_min: Vector2 = calendar_hud.get_combined_minimum_size()
		# The clock slot of the one HUD layout (HudLayout `clock`, top of the right column).
		var clock_r: Rect2 = HudLayoutT.region(HudLayoutT.CLOCK, vs)
		var cal_w: float = minf(maxf(cal_min.x, clampf(vs.x * 0.2, 260.0, 320.0)), clock_r.size.x)
		var cal_h: float = minf(maxf(cal_min.y, 96.0), clock_r.size.y)
		calendar_hud.position = Vector2(clock_r.end.x - cal_w, clock_r.position.y)
		calendar_hud.size = Vector2(cal_w, cal_h)
		calendar_hud.rotation = 0.0
		HudLayoutT.tag(calendar_hud, HudLayoutT.CLOCK)
		if cal_visible:
			cal_bottom = calendar_hud.position.y + cal_h

	# 1B. PerfTelemetryHud (developer toggle) under the calendar
	LoadTrace.add("HL.3006", _pt)
	_pt = Time.get_ticks_usec()
	var right_col_bottom: float = cal_bottom
	LoadTrace.add("HL.3020", _pt)
	_pt = Time.get_ticks_usec()
	if perf_telemetry_hud != null and is_instance_valid(perf_telemetry_hud):
		perf_telemetry_hud.apply_viewport_size(vs)
		var ph_root := perf_telemetry_hud.get_hud_root()
		var ph_margin := ph_root.get_node_or_null("PerfTelemetryMargin") as MarginContainer if ph_root != null else null
		# Developer readout: it always keeps clear of the calendar's slot, shown or not.
		var perf_top: float = (calendar_hud.position.y + calendar_hud.size.y + 14.0) if calendar_hud != null else frame.position.y
		if ph_margin != null:
			ph_margin.add_theme_constant_override(&"margin_top", int(round(perf_top)))
			ph_margin.add_theme_constant_override(&"margin_right", int(round(vs.x - frame.end.x)))
			ph_margin.reset_size()
		if perf_telemetry_hud.is_hud_visible():
			var ph_panel := perf_telemetry_hud.get_hud_panel()
			var ph_h: float = 210.0
			if ph_panel != null and is_instance_valid(ph_panel):
				ph_h = maxf(ph_panel.size.y, ph_panel.get_combined_minimum_size().y)
			right_col_bottom = perf_top + ph_h

	# 2. NoticeToastBar: its own layout hangs it from the frame's top-right; push it under the calendar / perf
	#    readout only when one of them is showing.
	# The toasts have their own region under the clock (HudLayout `toasts`); the bar places its stack there itself.
	# A developer readout (perf telemetry) may push them down; nothing a player sees does.
	LoadTrace.add("HL.3021", _pt)
	_pt = Time.get_ticks_usec()
	if notice_toast_bar != null:
		var y_offset: float = 0.0
		var toasts_top: float = HudLayoutT.region(HudLayoutT.TOASTS, vs).position.y
		if right_col_bottom > toasts_top and perf_telemetry_hud != null and perf_telemetry_hud.is_hud_visible():
			y_offset = right_col_bottom + 12.0 - toasts_top
		notice_toast_bar.position = Vector2(0.0, y_offset)
		notice_toast_bar.rotation = 0.0

	# 3. DevConsole (developer layer): top centre, inside the safe frame
	LoadTrace.add("HL.3042", _pt)
	_pt = Time.get_ticks_usec()
	if dev_console != null:
		var safe: Rect2 = UiMetricsT.safe_rect(vs)
		var con_w: float = minf(clampf(vs.x * 0.56, 560.0, 960.0), safe.size.x)
		var con_h: float = minf(clampf(vs.y * 0.44, 340.0, 520.0), safe.size.y)
		dev_console.position = Vector2((vs.x - con_w) * 0.5, safe.position.y)
		dev_console.size = Vector2(con_w, con_h)
		dev_console.rotation = 0.0

	# 4. Sky line (moon phase and weather) under the compass, top centre
	LoadTrace.add("HL.3051", _pt)
	_pt = Time.get_ticks_usec()
	var pill_bottom: float = compass_bottom
	LoadTrace.add("HL.3060", _pt)
	_pt = Time.get_ticks_usec()
	if atlas_status_pill != null and is_instance_valid(atlas_status_pill):
		var pill_w: float = minf(360.0, frame.size.x)
		var pill_h: float = 32.0
		atlas_status_pill.position = Vector2(frame.position.x + (frame.size.x - pill_w) * 0.5, compass_bottom + 8.0)
		atlas_status_pill.size = Vector2(pill_w, pill_h)
		atlas_status_pill.rotation = 0.0
		pill_bottom = atlas_status_pill.position.y + pill_h   # the ribbon keeps clear of the sky line's slot

	# 5. Seasonal calendar ribbon: centre column, under the compass and the sky line
	LoadTrace.add("HL.3061", _pt)
	_pt = Time.get_ticks_usec()
	if _season_hud_host != null and is_instance_valid(_season_hud_host) and calendar_season_hud != null and is_instance_valid(calendar_season_hud):
		var side_clear: float = 320.0 + 16.0   # toast / calendar column on the right, mirrored on the left
		var avail_w: float = maxf(420.0, frame.size.x - 2.0 * side_clear)
		var csh_w: float = minf(avail_w, 700.0)
		var csh_x: float = frame.position.x + (frame.size.x - csh_w) * 0.5
		var csh_y: float = pill_bottom + 8.0
		_season_hud_host.position = Vector2(csh_x, csh_y)
		_season_hud_host.custom_minimum_size = Vector2(csh_w, 0.0)
		_season_hud_host.size = Vector2(csh_w, 0.0)
		_season_hud_host.rotation = 0.0
		calendar_season_hud.rotation = 0.0

	# 6. The onboarding card lays itself out in its HudLayout region (left column, above the vitals).
	LoadTrace.add("HL.3070", _pt)


## The sky line's ground: the HUD wash, tinted for an omen. Art, not a bordered panel.
func _atlas_pill_stylebox(tint: Color) -> StyleBox:
	return UiArtT.slice("hud_iron/wash", {modulate = tint, content = Vector4(22.0, 4.0, 22.0, 6.0)})


func is_all_upright() -> bool:
	return _subtree_upright(self)


static func _subtree_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _subtree_upright(ch):
			return false
	return true


# ------------------------------------------------------------------------------
# Interactive M9-M14 DevConsole Commands (Per-Slot, Deterministic, Zero Raw Keys)
# ------------------------------------------------------------------------------

func _register_m9_m14_console_commands() -> void:
	if dev_console == null:
		return
	dev_console.register_command(
		"photo",
		"photo [on|off|toggle|filter <preset>|hud|reset|status]",
		"Launch or control live M14 Photo Mode.",
		_cmd_photo
	)
	dev_console.register_command(
		"music",
		"music [mood|auto|status]",
		"Inspect or switch live M14 AdaptiveMusicDirector mood.",
		_cmd_music
	)
	dev_console.register_command(
		"theme",
		"theme [id|list]",
		"Inspect registered M10 ThemeRegistry packs or switch active theme.",
		_cmd_theme
	)
	dev_console.register_command(
		"accessibility",
		"accessibility [full|skins|cvd|prefs|strings|gamepad]",
		"Run M14 AccessibilityVerifier (15 skins WCAG/CVD, prefs, strings, gamepad).",
		_cmd_accessibility
	)
	dev_console.register_command(
		"minspec",
		"minspec [full]",
		"Run M14 MinSpecSignoff budgets & zero-leak audit.",
		_cmd_minspec
	)
	dev_console.register_command(
		"livelihoods",
		"livelihoods [status|needs <off|wet_cold|full>|day]",
		"Inspect M11 LivelihoodsSession & toggle player.needs = full.",
		_cmd_livelihoods
	)
	dev_console.register_command(
		"magic",
		"magic [status|style <simple|directional>|cast <substance>]",
		"Inspect live M9 Magic, Directional Combat, Armour & Morphology state.",
		_cmd_magic
	)
	dev_console.register_command(
		"depth",
		"depth [status|mounted|naval|crafts|civic]",
		"Inspect live M13 Depth & Breadth (mounted, naval, enchanting/crafts, lord/mods).",
		_cmd_depth
	)
	dev_console.register_command(
		"weather",
		"weather [status|clear|overcast|fog|rain|storm|snow|blizzard|sandstorm|heatwave|auto]",
		"Query or switch live 3D WeatherClimateSim + AtmosphereRig + CalendarHud weather.",
		_cmd_weather
	)
	dev_console.register_command(
		"atlas",
		"atlas [toggle|open|close|status|survey [gx gz]|pin <type> <label>]",
		"Toggle Fog-of-War Cartography & Astronomy Atlas overlay + inspect Post-M14 Chronicle Atlas.",
		_cmd_atlas
	)
	dev_console.register_command(
		"religion",
		"religion [status|myths|doctrines]",
		"Inspect live Post-M14 Religion 5-axis doctrines, relics & Chronicle myths/legends.",
		_cmd_religion
	)
	dev_console.register_command(
		"mind",
		"mind [status|law|spells|cast <spell>]",
		"Inspect live Post-M14 Mind Magic legality, 5 mental spells, willpower & per-slot strain.",
		_cmd_mind
	)
	dev_console.register_command(
		"epoch",
		"epoch [year|status]",
		"Scrub the 300-Year Epoch Keyframe Scrubber non-destructively for the active slot.",
		_cmd_epoch
	)
	dev_console.register_command(
		"vassalage",
		"vassalage [status|taxes|levies|drift]",
		"Inspect 3-Tier Feudal Vassalage (Crown->Duke->Baron->Reeve) & multi-gen Culture Drift.",
		_cmd_vassalage
	)


func _ensure_m9_for_console() -> M9WorldState:
	if m9_world == null:
		m9_world = M9WorldState.new(909 + player_slot)
	if not (player_slot in m9_world.active_slots()):
		m9_world.join_player(player_slot, "Slot_%d" % player_slot, {"person_id": 1000 + player_slot})
	return m9_world


func _ensure_livelihoods_for_console() -> LivelihoodsSession:
	if livelihoods == null:
		livelihoods = LivelihoodsSession.new(1101 + player_slot, FullNeedsDiseaseSim.MODE_WET_COLD, _notice_feed, _sound_bank, null)
	if not livelihoods.has_slot(player_slot):
		livelihoods.register_slot(player_slot, 10000 + player_slot)
	return livelihoods


func _ensure_m13_for_console() -> M13Session:
	if m13_session == null:
		var deps := {"notice_feed": _notice_feed, "sound_bank": _sound_bank}
		if m9_world != null:
			deps["craft_data"] = m9_world.craft_data
			deps["item_ledger"] = m9_world.item_ledger
			deps["armour"] = m9_world.armour
			deps["combat"] = m9_world.combat
			deps["spell_composer"] = m9_world.spell_composer
		m13_session = M13Session.new(1313 + player_slot, deps)
	if not (player_slot in m13_session.active_slots()):
		m13_session.join_player(player_slot, "Slot_%d" % player_slot, {"person_id": 13000 + player_slot})
	return m13_session


func _cmd_photo(args: Array[String], _c: DevConsole) -> Dictionary:
	var sub := args[0].to_lower() if not args.is_empty() else "toggle"
	match sub:
		"on", "enter", "start":
			var r := enter_photo_mode()
			if not bool(r.get("ok", false)):
				return r
			var sum: Dictionary = r.get("summary", {}) as Dictionary
			return {
				"ok": true,
				"lines": [
					"Photo Mode: ACTIVE (slot %d | filter=%s | orbit=%.1fm | FOV=%.0f°)" % [
						player_slot, String(sum.get("filter_preset", "natural")),
						float(sum.get("orbit_radius_m", 7.5)), float(sum.get("fov_deg", 55.0)),
					],
				],
				"data": sum,
			}
		"off", "exit", "stop":
			var r2 := exit_photo_mode()
			return {
				"ok": true,
				"lines": ["Photo Mode: INACTIVE (player camera restored, slot %d)" % player_slot],
				"data": r2,
			}
		"toggle":
			var r3 := toggle_photo_mode()
			if not bool(r3.get("ok", false)):
				return r3
			var act := bool(r3.get("active", false))
			return {
				"ok": true,
				"lines": ["Photo Mode: %s (slot %d)" % ["ACTIVE" if act else "INACTIVE", player_slot]],
				"data": r3,
			}
		"filter":
			if args.size() < 2:
				var valid_p: Array[String] = []
				for fp: StringName in PhotoModeController.FILTER_PRESETS:
					valid_p.append(String(fp))
				return {"ok": false, "error": "usage: photo filter <%s>" % "|".join(valid_p)}
			var pid := StringName(args[1].to_lower())
			if photo_mode == null or not photo_mode.set_filter_preset(pid):
				return {"ok": false, "error": "unknown photo filter '%s'" % args[1]}
			return {
				"ok": true,
				"lines": ["Photo Mode filter set to '%s'" % String(photo_mode.filter_preset)],
				"data": photo_mode.state_summary(),
			}
		"hud":
			if photo_mode == null:
				return {"ok": false, "error": "photo_mode unavailable"}
			var hidden := photo_mode.toggle_hud()
			return {
				"ok": true,
				"lines": ["Photo Mode HUD: %s" % ("HIDDEN" if hidden else "VISIBLE")],
				"data": photo_mode.state_summary(),
			}
		"reset":
			if photo_mode == null:
				return {"ok": false, "error": "photo_mode unavailable"}
			var rs := photo_mode.reset_camera()
			return {
				"ok": true,
				"lines": ["Photo Mode camera reset (orbit=%.1fm FOV=%.0f°)" % [float(rs.get("orbit_radius_m", 7.5)), float(rs.get("fov_deg", 55.0))]],
				"data": rs,
			}
		"status":
			var st := photo_mode.state_summary() if photo_mode != null else {}
			return {
				"ok": true,
				"lines": [
					"Photo Mode [slot %d]: active=%s | filter=%s | orbit=%.1fm | FOV=%.0f° | HUD=%s" % [
						player_slot,
						"true" if bool(st.get("active", false)) else "false",
						String(st.get("filter_preset", "natural")),
						float(st.get("orbit_radius_m", 7.5)),
						float(st.get("fov_deg", 55.0)),
						"HIDDEN" if bool(st.get("hud_hidden", false)) else "VISIBLE",
					],
				],
				"data": st,
			}
		_:
			return {"ok": false, "error": "usage: photo [on|off|toggle|filter <preset>|hud|reset|status]"}


func _cmd_music(args: Array[String], _c: DevConsole) -> Dictionary:
	if music_director == null or not is_instance_valid(music_director):
		return {"ok": false, "error": "AdaptiveMusicDirector unavailable"}
	var valid_moods: Array[String] = []
	for ms: StringName in AdaptiveMusicDirector.ALL_STATES:
		valid_moods.append(String(ms))
	if args.is_empty() or args[0].to_lower() == "status":
		var snap := music_director.mixer_snapshot()
		var sg: Dictionary = snap.get("slot_gains", {}) as Dictionary
		return {
			"ok": true,
			"lines": [
				"AdaptiveMusic [slot %d]: state=%s | transitions=%d | flaps_suppressed=%d | override=%s" % [
					player_slot,
					String(snap.get("current_state", "")),
					int(snap.get("transition_count", 0)),
					int(snap.get("suppressed_flap_count", 0)),
					"manual" if _music_manual_override else "auto",
				],
				"Mixer gains: master=%.2f music=%.2f effective=%.2f | moods: %s" % [
					float(sg.get("master", 1.0)),
					float(sg.get("music", 0.7)),
					float(sg.get("effective", 0.7)),
					", ".join(valid_moods),
				],
			],
			"data": snap,
		}
	var target := args[0].strip_edges().to_lower()
	if target == "auto":
		_music_manual_override = false
		var clear_dt := music_director.min_state_dwell_s + music_director.combat_release_hold_s + 0.5
		var eval_r := music_director.evaluate_context(_last_music_context, clear_dt)
		var snap_a := music_director.mixer_snapshot()
		return {
			"ok": true,
			"lines": ["AdaptiveMusic returned to auto context -> state=%s" % String(snap_a.get("current_state", ""))],
			"data": {"eval": eval_r, "snapshot": snap_a},
		}
	var mood_sn := StringName(target)
	if not AdaptiveMusicDirector.is_valid_state(mood_sn):
		return {"ok": false, "error": "unknown mood '%s' (valid: %s)" % [target, ", ".join(valid_moods)]}
	var res := set_music_mood(mood_sn, 0.6, "dev_console", true)
	var snap_m := music_director.mixer_snapshot()
	return {
		"ok": bool(res.get("ok", false)),
		"lines": [
			"AdaptiveMusic -> %s (source=%s | transitions=%d | slot=%d)" % [
				String(snap_m.get("current_state", target)),
				String(res.get("source", "procedural")),
				int(snap_m.get("transition_count", 0)),
				player_slot,
			],
		],
		"data": snap_m,
	}


func _cmd_theme(args: Array[String], _c: DevConsole) -> Dictionary:
	var reg := _ensure_theme_registry()
	var ids := reg.list_pack_ids()
	if args.is_empty() or args[0].to_lower() == "list":
		var pack := reg.get_pack(active_theme_id)
		var ui_skin_d: Dictionary = pack.get("ui_skin", {}) as Dictionary
		var cur_d: Dictionary = pack.get("currency", {}) as Dictionary
		return {
			"ok": true,
			"lines": [
				"Active Theme: %s (%s) | skin=%s | exchange=%s | hash=%s" % [
					active_theme_id,
					String(pack.get("name", active_theme_id)),
					String(ui_skin_d.get("id", "neutral")),
					String(cur_d.get("mode", "coin")),
					String(pack.get("registry_hash", "")).substr(0, 12),
				],
				"Registered Themes (%d): %s" % [ids.size(), ", ".join(ids)],
			],
			"data": {
				"active_theme_id": active_theme_id,
				"registered": ids,
				"registry_hash": String(pack.get("registry_hash", "")),
			},
		}
	var sw := apply_active_theme(args[0])
	if not bool(sw.get("ok", false)):
		return sw
	var spack: Dictionary = sw.get("pack", {}) as Dictionary
	var s_ui: Dictionary = spack.get("ui_skin", {}) as Dictionary
	return {
		"ok": true,
		"lines": [
			"Switched Theme -> %s (%s | skin=%s | hash=%s)" % [
				String(sw["theme_id"]),
				String(sw["name"]),
				String(s_ui.get("id", "")),
				String(sw["registry_hash"]).substr(0, 12),
			],
		],
		"data": {
			"active_theme_id": String(sw["theme_id"]),
			"name": String(sw["name"]),
			"registry_hash": String(sw["registry_hash"]),
		},
	}


func _cmd_accessibility(args: Array[String], _c: DevConsole) -> Dictionary:
	var mode := args[0].to_lower() if not args.is_empty() else "full"
	var was_muted := AudioServer.is_bus_mute(0)
	var rep: Dictionary = {}
	var lines: Array[String] = []
	match mode:
		"skins":
			rep = AccessibilityVerifierT.audit_all_skins(1080, 1.0)
			lines.append("Accessibility Skins: %s (%d/%d PASS, AAA body=%d, min body=%.2f:1)" % [
				"PASS" if bool(rep["ok"]) else "FAIL",
				int(rep["passed_count"]), int(rep["skin_count"]),
				int(rep["aaa_body_count"]), float(rep["min_body_contrast"]),
			])
		"cvd":
			rep = AccessibilityVerifierT.audit_all_semantic_indicators()
			lines.append("Accessibility CVD Semantics: %s (%d groups, Machado 2009 deut/prot/trit)" % [
				"PASS" if bool(rep["ok"]) else "FAIL", int(rep["group_count"]),
			])
		"prefs":
			rep = AccessibilityVerifierT.audit_client_prefs_and_captions()
			lines.append("Accessibility Prefs & Captions: %s (%d text scales, motion_bob_zero=%s, %d CVD modes)" % [
				"PASS" if bool(rep["ok"]) else "FAIL",
				int(rep["text_scales_tested"]), str(rep["motion_reduction_bob_zero"]),
				int(rep["colour_blind_modes_count"]),
			])
		"strings":
			rep = AccessibilityVerifierT.audit_ui_strings_pseudo_loc()
			lines.append("Accessibility UiStrings: %s (%d/%d keys pseudo-loc expanded)" % [
				"PASS" if bool(rep["ok"]) else "FAIL",
				int(rep["expanded_count"]), int(rep["key_count"]),
			])
		"gamepad":
			rep = AccessibilityVerifierT.audit_gamepad_coverage()
			lines.append("Accessibility Gamepad: %s (%d actions, menu=%s, conflicts=%d)" % [
				"PASS" if bool(rep["ok"]) else "FAIL",
				int(rep["total_actions"]), String(rep["menu_direct_coverage"]),
				int(rep["conflict_count"]),
			])
		"full":
			rep = AccessibilityVerifierT.run_full_audit(1080, 1.0)
			var sk: Dictionary = rep["skins"]
			var sem: Dictionary = rep["semantics"]
			var st: Dictionary = rep["ui_strings"]
			var gp: Dictionary = rep["gamepad"]
			lines.append("Accessibility Full Audit: %s | digest=%s" % [
				"PASS" if bool(rep["ok"]) else "FAIL",
				String(rep.get("digest", "")).substr(0, 12),
			])
			lines.append("  Skins: %d/%d PASS (AAA=%d, min CR=%.2f:1) | CVD: %d groups PASS" % [
				int(sk["passed_count"]), int(sk["skin_count"]), int(sk["aaa_body_count"]),
				float(sk["min_body_contrast"]), int(sem["group_count"]),
			])
			lines.append("  UiStrings: %d keys PASS | Gamepad: %d actions, menu=%s, conflicts=%d" % [
				int(st["key_count"]), int(gp["total_actions"]),
				String(gp["menu_direct_coverage"]), int(gp["conflict_count"]),
			])
		_:
			if was_muted or DisplayServer.get_name() == "headless":
				AudioServer.set_bus_mute(0, true)
			return {"ok": false, "error": "usage: accessibility [full|skins|cvd|prefs|strings|gamepad]"}
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	return {"ok": bool(rep.get("ok", false)), "lines": lines, "data": rep}


func _cmd_minspec(args: Array[String], _c: DevConsole) -> Dictionary:
	if args.size() > 1:
		return {"ok": false, "error": "usage: minspec [full]"}
	var was_muted := AudioServer.is_bus_mute(0)
	var rep := MinSpecSignoffT.run_full_signoff()
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	var ch: Dictionary = rep.get("chronicle", {}) as Dictionary
	var vx: Dictionary = rep.get("voxel_volume", {}) as Dictionary
	var sc: Dictionary = rep.get("region_schedules", {}) as Dictionary
	var lk: Dictionary = rep.get("leaks", {}) as Dictionary
	var lines: Array[String] = [
		"MinSpec Sign-Off: %s | verdict=%s" % [
			"PASS" if bool(rep.get("ok", false)) else "FAIL",
			String(rep.get("verdict_digest", "")).substr(0, 12),
		],
		"  Chronicle: %.2f ms/day (<=%.0f) | Voxel 64³: mesh=%.2f ms col=%.2f ms (<=%.0f)" % [
			float(ch.get("ms_per_day", 0.0)), float(ch.get("budget_ms_per_day", 15.0)),
			float(vx.get("mesh_ms", 0.0)), float(vx.get("collision_ms", 0.0)),
			float(vx.get("budget_mesh_ms", 45.0)),
		],
		"  Schedules (%d actors): %.3f ms (<%.0f) | Leaks: orphans=%d phys=%d rid=%d" % [
			int(sc.get("actor_count", 0)), float(sc.get("avg_step_ms", 0.0)),
			float(sc.get("budget_ms", 5.0)),
			int(lk.get("orphan_delta", 0)), int(lk.get("physics_objects_delta", 0)),
			int(lk.get("custom_rid_delta", 0)),
		],
	]
	return {"ok": bool(rep.get("ok", false)), "lines": lines, "data": rep}


func _cmd_livelihoods(args: Array[String], _c: DevConsole) -> Dictionary:
	var lv := _ensure_livelihoods_for_console()
	var sub := args[0].to_lower() if not args.is_empty() else "status"
	match sub:
		"needs":
			if args.size() < 2:
				return {"ok": false, "error": "usage: livelihoods needs <off|wet_cold|full>"}
			var mode_s := args[1].strip_edges().to_lower()
			var mode_sn := FullNeedsDiseaseSim.MODE_WET_COLD
			if mode_s == "off":
				mode_sn = FullNeedsDiseaseSim.MODE_OFF
			elif mode_s == "wet_cold":
				mode_sn = FullNeedsDiseaseSim.MODE_WET_COLD
			elif mode_s == "full":
				mode_sn = FullNeedsDiseaseSim.MODE_FULL
			else:
				return {"ok": false, "error": "unknown player.needs mode '%s' (off|wet_cold|full)" % mode_s}
			lv.needs_disease.set_mode(mode_sn)
			if _on_needs_mode_cb.is_valid():
				_on_needs_mode_cb.call(mode_sn)
			return {
				"ok": true,
				"lines": ["Livelihoods [slot %d]: player.needs set to '%s'" % [player_slot, String(lv.needs_disease.mode)]],
				"data": {"player_slot": player_slot, "needs_mode": String(lv.needs_disease.mode)},
			}
		"day":
			var dres := lv.advance_slot_day(player_slot)
			return {
				"ok": bool(dres.get("ok", false)),
				"lines": [
					"Livelihoods [slot %d]: advanced Day %d (%s) | digest=%s" % [
						player_slot, int(dres.get("day", lv.current_day)),
						String(dres.get("season", lv.season_now())),
						lv.slot_digest(player_slot).substr(0, 12),
					],
				],
				"data": dres,
			}
		"status":
			var nd := lv.needs_disease.state_of(player_slot)
			var fm := lv.farming_fishing.state_of(player_slot)
			var hm := lv.homesteads.state_of(player_slot)
			var fam := lv.family.state_of(player_slot)
			var plots_n := (fm.get("plots", {}) as Dictionary).size()
			var homes_n := (hm.get("homesteads", {}) as Dictionary).size()
			var biz_n := (hm.get("businesses", {}) as Dictionary).size()
			var dis_n := (nd.get("diseases", {}) as Dictionary).size()
			var gen := int((fam.get("lineage", {}) as Dictionary).get("generation", 1))
			return {
				"ok": true,
				"lines": [
					"M11 Livelihoods [slot %d]: player.needs=%s | season=%s day=%d | ops=%d" % [
						player_slot, String(lv.needs_disease.mode), lv.season_now(),
						lv.current_day, LivelihoodsSession.M11_OP_SPECS.size(),
					],
					"  Needs: hunger=%.0f thirst=%.0f fatigue=%.0f warmth=%.0f diseases=%d | Plots=%d Homes=%d Biz=%d Gen=%d" % [
						float(nd.get("hunger", 0.0)), float(nd.get("thirst", 0.0)),
						float(nd.get("fatigue", 0.0)), float(nd.get("warmth", 100.0)),
						dis_n, plots_n, homes_n, biz_n, gen,
					],
				],
				"data": {
					"player_slot": player_slot,
					"needs_mode": String(lv.needs_disease.mode),
					"season": lv.season_now(),
					"day": lv.current_day,
					"ops_count": LivelihoodsSession.M11_OP_SPECS.size(),
					"digest": lv.slot_digest(player_slot),
				},
			}
		_:
			return {"ok": false, "error": "usage: livelihoods [status|needs <off|wet_cold|full>|day]"}


func _cmd_magic(args: Array[String], _c: DevConsole) -> Dictionary:
	var m9 := _ensure_m9_for_console()
	var sub := args[0].to_lower() if not args.is_empty() else "status"
	match sub:
		"style":
			if args.size() < 2:
				return {"ok": false, "error": "usage: magic style <simple|directional>"}
			var sr := m9.combat.set_combat_style(player_slot, args[1])
			if not bool(sr.get("ok", false)):
				return sr
			return {
				"ok": true,
				"lines": ["M9 Combat [slot %d]: combat.style -> %s" % [player_slot, String(sr.get("combat_style", args[1]))]],
				"data": sr,
			}
		"cast":
			if args.size() < 2:
				return {"ok": false, "error": "usage: magic cast <heat|cold|charge|water|earth|sanctity|mind>"}
			var subst := args[1].strip_edges().to_lower()
			var rec := m9.caster_law_morph.record_spell_deed(player_slot, subst, false, 1)
			if not bool(rec.get("ok", false)):
				return rec
			var morph: Dictionary = rec.get("morphology", {}) as Dictionary
			return {
				"ok": true,
				"lines": [
					"M9 Magic [slot %d]: recorded %s casting deed | look_rev=%d | hash=%s" % [
						player_slot, subst, int(morph.get("look_rev", 0)),
						m9.slot_hash(player_slot).substr(0, 12),
					],
				],
				"data": rec,
			}
		"status":
			var sp := m9.spell_composer.get_slot_state(player_slot)
			var cb := m9.combat.get_combatant(player_slot)
			var arm := m9.armour.get_slot_armour(player_slot)
			var morph := m9.caster_law_morph.evaluate_morphology(player_slot)
			var deeds_dict := m9.caster_law_morph.get_deeds(player_slot)
			var deeds_cnt := 0
			for dv in deeds_dict.values():
				deeds_cnt += int(dv)
			var sh := m9.slot_hash(player_slot)
			return {
				"ok": true,
				"lines": [
					"M9 Magic & Combat [slot %d]: style=%s | weapon=%s | will=%.0f/%.0f" % [
						player_slot,
						String(cb.get("combat_style", "simple")),
						String(cb.get("weapon_id", "wpn.blade.arming")),
						float(sp.get("will", 0.0)), float(sp.get("max_will", 0.0)),
					],
					"  Armour pieces=%d | Morph markers=%d (deeds=%d) | slot_hash=%s" % [
						(arm.get("equipped", {}) as Dictionary).size(),
						(morph.get("marker_ids", []) as Array).size(),
						deeds_cnt,
						sh.substr(0, 12),
					],
				],
				"data": {
					"player_slot": player_slot,
					"combat_style": String(cb.get("combat_style", "simple")),
					"weapon_id": String(cb.get("weapon_id", "")),
					"will": float(sp.get("will", 0.0)),
					"max_will": float(sp.get("max_will", 0.0)),
					"slot_hash": sh,
				},
			}
		_:
			return {"ok": false, "error": "usage: magic [status|style <simple|directional>|cast <substance>]"}


func _cmd_depth(args: Array[String], _c: DevConsole) -> Dictionary:
	var m13 := _ensure_m13_for_console()
	var sub := args[0].to_lower() if not args.is_empty() else "status"
	var mnt := m13.mounted.get_slot_state(player_slot)
	var crf := m13.crafts.get_slot_state(player_slot)
	var civ := m13.civic_mod.get_slot_state(player_slot)
	var sh := m13.slot_hash(player_slot)
	var mounts_n := (mnt.get("mounts", {}) as Dictionary).size()
	var comm_n := (crf.get("commissions", {}) as Dictionary).size()
	var mods_n := (civ.get("mods", {}) as Dictionary).size()
	var vox_n := (civ.get("voxel_blueprints", {}) as Dictionary).size()
	match sub:
		"mounted":
			return {
				"ok": true,
				"lines": ["M13 Mounted [slot %d]: mounts=%d | active_mount=%d | hash=%s" % [
					player_slot, mounts_n, int(mnt.get("active_mount_id", 0)),
					m13.mounted.slot_hash(player_slot).substr(0, 12),
				]],
				"data": mnt,
			}
		"naval":
			return {
				"ok": true,
				"lines": ["M13 Sailing/Naval [slot %d]: state_hash=%s" % [
					player_slot, m13.naval.slot_hash(player_slot).substr(0, 12),
				]],
				"data": {"slot_hash": m13.naval.slot_hash(player_slot)},
			}
		"crafts":
			return {
				"ok": true,
				"lines": ["M13 Enchanting & Reserved Crafts [slot %d]: commissions=%d | reagents=%d | hash=%s" % [
					player_slot, comm_n, (crf.get("reagents", {}) as Dictionary).size(),
					m13.crafts.slot_hash(player_slot).substr(0, 12),
				]],
				"data": crf,
			}
		"civic":
			return {
				"ok": true,
				"lines": ["M13 Lord/Elections/VOXD/Mods [slot %d]: blueprints=%d | mods=%d | hash=%s" % [
					player_slot, vox_n, mods_n,
					m13.civic_mod.slot_hash(player_slot).substr(0, 12),
				]],
				"data": civ,
			}
		"status":
			return {
				"ok": true,
				"lines": [
					"M13 Depth & Breadth [slot %d]: Mounted(mounts=%d) | Naval(ready) | Crafts(comm=%d) | Civic(bp=%d, mods=%d)" % [
						player_slot, mounts_n, comm_n, vox_n, mods_n,
					],
					"  M13 slot_hash=%s | state_hash=%s" % [sh.substr(0, 12), m13.state_hash().substr(0, 12)],
				],
				"data": {
					"player_slot": player_slot,
					"mounts": mounts_n,
					"commissions": comm_n,
					"blueprints": vox_n,
					"mods": mods_n,
					"slot_hash": sh,
				},
			}
		_:
			return {"ok": false, "error": "usage: depth [status|mounted|naval|crafts|civic]"}


# ------------------------------------------------------------------------------
# Live Weather & Post-M14 Chronicle Atlas DevConsole Commands (Per-Slot)
# ------------------------------------------------------------------------------

func _ensure_weather_for_console() -> WeatherClimateSim:
	if weather_sim == null and _valley_session_ref != null and _valley_session_ref.weather_sim != null:
		weather_sim = _valley_session_ref.weather_sim
	if weather_sim == null:
		var init_tick := int(_chronicle_ref.call(&"get_tick")) if (_chronicle_ref != null and _chronicle_ref.has_method(&"get_tick")) else 720
		weather_sim = WeatherClimateSim.new(1400 + player_slot, "temperate_meadow", init_tick, true)
	return weather_sim


func _ensure_post_m14_for_console(need_epoch: bool = false) -> PostM14Session:
	if _valley_session_ref != null:
		post_m14 = _valley_session_ref.ensure_post_m14_seeded(player_slot, need_epoch)
		_post_m14_seeded = true
		if need_epoch:
			_post_m14_epoch_captured = true
		return post_m14

	if post_m14 == null:
		post_m14 = PostM14Session.new(1414 + player_slot, {
			"notice_feed": _notice_feed,
			"law_morph": m9_world.caster_law_morph if m9_world != null else null,
		})
		_post_m14_seeded = false
		_post_m14_epoch_captured = false
	if not (player_slot in post_m14.active_slots()):
		post_m14.join_player(player_slot, "Slot_%d" % player_slot, {"person_id": (0x14 << 56) | (player_slot + 1)})

	if not _post_m14_seeded or post_m14.religion.faiths.is_empty():
		var sid := _settlement_id_ref if _settlement_id_ref != 0 else 1
		var sname := _last_place_name if _last_place_name != "" else ScreenWords.w("hud.belorgard")
		var scult := screens_host.settlement_culture if (screens_host != null and screens_host.settlement_culture != "") else "hearthfolk"
		if _chronicle_ref != null:
			post_m14.religion.seed_from_chronicle(_chronicle_ref)
		if post_m14.religion.faiths.is_empty():
			var f1 := post_m14.religion.found_faith(ScreenWords.w("hud.vigil_of_the_hearth_flame"), scult, {
				"asceticism": -15, "charity": 65, "zeal": 45, "iconoclasm": -50, "afterlife": 55,
			}, {"structure": "monolatry", "settlement_ids": [sid]})
			if bool(f1.get("ok", false)):
				post_m14.religion.generate_creation_myth(int(f1["faith_id"]), _chronicle_ref)
		var fkeys := post_m14.religion.faiths.keys()
		fkeys.sort()
		if not fkeys.is_empty():
			var lead_fid := int(fkeys[0])
			if _chronicle_ref != null and post_m14.religion.get_myths_for_faith(lead_fid).size() < 2:
				post_m14.religion.ingest_chronicle_legends(_chronicle_ref, lead_fid, 3)
			if post_m14.religion.relics.is_empty():
				post_m14.religion.enshrine_relic(lead_fid, sid, ScreenWords.w("hud.lantern_of", {"sname": sname}), 0, 0, 2, -1)

		post_m14.mind_magic.set_region_law(sid, MindMagicSim.culture_mind_law(scult))
		post_m14.mind_magic.set_region_law(10, "legal")
		post_m14.mind_magic.set_region_law(20, "licensed")
		post_m14.mind_magic.set_region_law(30, "banned")

		if post_m14.culture_feudal.settlements.is_empty():
			var core_c := scult if post_m14.culture_feudal.culture_specs.has(scult) else "hearthfolk"
			var drift_src := "imperial" if core_c != "imperial" else "hearthfolk"
			post_m14.culture_feudal.register_settlement_culture(sid, sname, core_c)
			post_m14.culture_feudal.step_culture_generation(sid, [
				{"source_culture": drift_src, "kind": "trade_route", "intensity_bp": 4200},
			], -1)
			post_m14.culture_feudal.step_culture_generation(sid, [
				{"source_culture": drift_src, "kind": "trade_route", "intensity_bp": 3600},
			], -1)

		if post_m14.culture_feudal.vassals.is_empty():
			var r_c := post_m14.culture_feudal.create_feudal_node(ScreenWords.w("hud.high_crown_of_the_realm"), CultureDriftVassalage.TIER_CROWN, 2000, 800, {"title": ScreenWords.w("hud.crown")})
			var r_d := post_m14.culture_feudal.create_feudal_node(ScreenWords.w("hud.duchy_of_the_old_marches"), CultureDriftVassalage.TIER_DUKE, 1200, 500, {"title": ScreenWords.w("hud.duke")})
			var r_b := post_m14.culture_feudal.create_feudal_node(ScreenWords.w("hud.barony_of", {"sname": sname}), CultureDriftVassalage.TIER_BARON, 600, 260, {"title": ScreenWords.w("hud.baron"), "settlement_ids": [sid]})
			var r_r := post_m14.culture_feudal.create_feudal_node(ScreenWords.w("hud.reeve_of_square", {"sname": sname}), CultureDriftVassalage.TIER_REEVE, 320, 120, {"title": ScreenWords.w("hud.reeve"), "settlement_ids": [sid]})
			if bool(r_c.get("ok", false)) and bool(r_d.get("ok", false)) and bool(r_b.get("ok", false)) and bool(r_r.get("ok", false)):
				post_m14.culture_feudal.swear_homage(int(r_d["vassal_id"]), int(r_c["vassal_id"]), 2000, 2500, -1)
				post_m14.culture_feudal.swear_homage(int(r_b["vassal_id"]), int(r_d["vassal_id"]), 2000, 3000, -1)
				post_m14.culture_feudal.swear_homage(int(r_r["vassal_id"]), int(r_b["vassal_id"]), 2500, 2500, -1)
				post_m14.culture_feudal.collect_tax_cascade(int(r_c["vassal_id"]), -1)
		_post_m14_seeded = true

	if need_epoch and (not _post_m14_epoch_captured or post_m14.epoch.timelines.is_empty()):
		post_m14.epoch.capture_epoch_timeline(post_m14.world_seed, "old_empire", 300, 10, {
			"label": "chronicle_300y",
			"world_size": "tiny",
			"threads": 1,
			"base_religion_count": maxi(2, post_m14.religion.faiths.size()),
		})
		_post_m14_epoch_captured = true

	return post_m14


static func _format_temp_dc(dc: int) -> String:
	var whole := dc / 10
	var frac := absi(dc % 10)
	var sign_s := "-" if (dc < 0 and whole == 0) else ""
	return "%s%d.%d°C" % [sign_s, whole, frac]


func _cmd_weather(args: Array[String], _c: DevConsole) -> Dictionary:
	var wsim := _ensure_weather_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if sub == "status":
		var snap := wsim.get_snapshot()
		var rig_tel := atmosphere_rig.get_rig_telemetry() if (atmosphere_rig != null and is_instance_valid(atmosphere_rig)) else {}
		var mode_s := "override" if (_valley_session_ref != null and _valley_session_ref.weather_override_state != "") else ("override" if wsim._manual_override_active else "auto")
		var pc: Dictionary = rig_tel.get("precip_counts", {}) as Dictionary
		return {
			"ok": true,
			"lines": [
				"Weather [slot %d]: %s (%s) | Biome=%s | Season=%s | Temp=%s | Wind=%.1f kt @ %d°" % [
					player_slot,
					String(snap.get("weather_label", wsim.weather_state)),
					mode_s,
					String(snap.get("biome_id", "")),
					String(snap.get("season", "Spring")),
					_format_temp_dc(int(snap.get("ambient_temp_dc", 120))),
					float(int(snap.get("wind_speed_dkts", 0))) / 10.0,
					int(snap.get("wind_azimuth_deg", 0)),
				],
				"  Precip=%d%% | Vis=%dm | Fog=%.4f | Rig cues(rain=%d snow=%d sand=%d mist=%d)" % [
					int(snap.get("precipitation_bps", 0)) / 100,
					int(snap.get("visibility_m", 800)),
					float(rig_tel.get("fog_density", 0.0)),
					int(pc.get("rain", 0)), int(pc.get("snow", 0)),
					int(pc.get("sand", 0)), int(pc.get("mist", 0)),
				],
			],
			"data": {
				"weather_state": wsim.weather_state,
				"mode": mode_s,
				"snapshot": snap,
				"rig_telemetry": rig_tel,
				"calendar_extra": wsim.to_calendar_extra(),
			},
		}

	var sw_res: Dictionary = {}
	if _valley_session_ref != null:
		sw_res = _valley_session_ref.set_weather_mode(sub)
		weather_sim = _valley_session_ref.weather_sim
		wsim = weather_sim
	elif sub == "auto":
		wsim.set_biome(wsim.biome_id, true)
		var cur_t := int(_chronicle_ref.call(&"get_tick")) if (_chronicle_ref != null and _chronicle_ref.has_method(&"get_tick")) else wsim.current_tick
		sw_res = wsim.advance_to_tick(cur_t)
		sw_res["ok"] = true
		sw_res["mode"] = "auto"
	else:
		sw_res = wsim.set_weather_override(sub)
		if bool(sw_res.get("ok", false)):
			sw_res["mode"] = "override"

	if not bool(sw_res.get("ok", false)):
		return sw_res

	var snap2 := wsim.get_snapshot()
	if _on_weather_changed_cb.is_valid():
		_on_weather_changed_cb.call(sub, snap2)
	else:
		if atmosphere_rig != null and is_instance_valid(atmosphere_rig):
			atmosphere_rig.apply_snapshot(snap2, {"apply_shader_globals": DisplayServer.get_name() != "headless"})
		var extra_cal := wsim.to_calendar_extra()
		if _chronicle_ref != null:
			update_calendar_from_chronicle(_chronicle_ref, _last_place_name, extra_cal)
		else:
			update_calendar_from_tick(wsim.current_tick, _last_place_name, extra_cal)
		sync_soundscape_from_weather("", &"", _soundscape_has_hearth, true)

	var rig_tel2 := atmosphere_rig.get_rig_telemetry() if (atmosphere_rig != null and is_instance_valid(atmosphere_rig)) else {}
	var pc2: Dictionary = rig_tel2.get("precip_counts", {}) as Dictionary
	var cal_ex := wsim.to_calendar_extra()
	weather_changed.emit(player_slot, wsim.weather_state, snap2)
	return {
		"ok": true,
		"lines": [
			"Weather -> %s (%s) | Temp=%s | Wind=%.1f kt @ %d° | Vis=%dm | Calendar='%s'" % [
				String(snap2.get("weather_label", wsim.weather_state)),
				String(sw_res.get("mode", "override")),
				_format_temp_dc(int(snap2.get("ambient_temp_dc", 120))),
				float(int(snap2.get("wind_speed_dkts", 0))) / 10.0,
				int(snap2.get("wind_azimuth_deg", 0)),
				int(snap2.get("visibility_m", 800)),
				String(cal_ex.get("weather", "")),
			],
			"  AtmosphereRig: sky=%s->%s | fog=%.4f | sun=%.2f | cues(rain=%d snow=%d sand=%d mist=%d)" % [
				String(rig_tel2.get("sky_top_hex", "-")),
				String(rig_tel2.get("sky_horizon_hex", "-")),
				float(rig_tel2.get("fog_density", 0.0)),
				float(rig_tel2.get("sun_energy", 0.0)),
				int(pc2.get("rain", 0)), int(pc2.get("snow", 0)),
				int(pc2.get("sand", 0)), int(pc2.get("mist", 0)),
			],
		],
		"data": {
			"weather_state": wsim.weather_state,
			"mode": String(sw_res.get("mode", "override")),
			"snapshot": snap2,
			"rig_telemetry": rig_tel2,
			"calendar_extra": cal_ex,
		},
	}


func _find_feudal_crown_and_reeve(cf: CultureDriftVassalage) -> Dictionary:
	var crown_id := 0
	var reeve_id := 0
	var vkeys := cf.vassals.keys()
	vkeys.sort()
	for vk in vkeys:
		var vid := int(vk)
		var v: Dictionary = cf.vassals[vid]
		var t := int(v.get("tier", -1))
		if t == CultureDriftVassalage.TIER_CROWN and crown_id == 0:
			crown_id = vid
		elif t == CultureDriftVassalage.TIER_REEVE and reeve_id == 0:
			reeve_id = vid
	return {"crown_id": crown_id, "reeve_id": reeve_id}


func _cmd_atlas(args: Array[String], _c: DevConsole) -> Dictionary:
	var pm := _ensure_post_m14_for_console(true)
	var rel := pm.religion
	var mm := pm.mind_magic
	var ep := pm.epoch
	var cf := pm.culture_feudal

	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "toggle"
	if sub == "survey":
		return _cmd_survey(args.slice(1), _c)
	if sub == "pin":
		if args.size() < 3:
			return {"ok": false, "error": "usage: atlas pin <%s> <label>" % "|".join(CartographySim.PIN_TYPES)}
		var pt := args[1].strip_edges().to_lower()
		var plbl := " ".join(args.slice(2)).strip_edges()
		var pres := place_atlas_pin(pt, plbl)
		if not bool(pres.get("ok", false)):
			return pres
		var pd: Dictionary = pres.get("pin", {}) as Dictionary
		return {
			"ok": true,
			"lines": [
				"Cartography Pin [slot %d]: PLACED [%s] '%s' at (%d, %d)" % [
					player_slot, pt.to_upper(), plbl, int(pd.get("x", 0)), int(pd.get("z", 0)),
				],
			],
			"data": pres,
		}
	if sub == "open":
		var ro := open_atlas()
		if not bool(ro.get("ok", false)):
			return ro
	elif sub == "close":
		close_atlas()
	elif sub == "toggle":
		toggle_atlas()
	elif sub != "status":
		return {"ok": false, "error": "usage: atlas [toggle|open|close|status|survey [gx gz]|pin <type> <label>]"}

	var csim := ensure_cartography_sim()
	var asim := ensure_astronomy_sim()
	var csl := csim.get_slot_state(player_slot)
	var eph := asim.get_current_ephemeris()
	var aev: Dictionary = eph.get("events", {}) as Dictionary
	var sight := csim.compute_sight_radius_tenths(int(csl.get("pos_x", 32)), int(csl.get("pos_z", 32)))

	var fkeys := rel.faiths.keys()
	fkeys.sort()
	var lead_faith_name := String((rel.faiths[int(fkeys[0])] as Dictionary).get("name", "None")) if not fkeys.is_empty() else "None"
	var sid := _settlement_id_ref if _settlement_id_ref != 0 else 1
	var local_law := mm.get_region_law(sid)
	var m_slot := mm.get_slot_state(player_slot)

	var tl := ep.get_timeline()
	var kf_count := (tl.get("keyframes", []) as Array).size()
	var ep_slot := ep.get_slot_state(player_slot)
	var cur_scrub_y := int(ep_slot.get("scrub_year", 0))

	var cr := _find_feudal_crown_and_reeve(cf)
	var split := cf.compute_effective_tier_split_bp(int(cr["reeve_id"])) if int(cr["reeve_id"]) != 0 else {}
	var sh := pm.state_hash()
	var slh := pm.slot_hash(player_slot)
	var csh := csim.state_hash()
	var ash := asim.state_hash()
	var omen_s := String(aev.get("primary_omen", ""))
	if omen_s == "":
		omen_s = "clear_heavens"
	return {
		"ok": true,
		"lines": [
			"Cartographer's Fog-of-War Atlas [slot %d]: %s | Grid (%d,%d) | Charted=%d/%d (%.1f%%) | Sight=%.1f tiles" % [
				player_slot, "OPEN" if _atlas_open else "CLOSED",
				int(csl.get("pos_x", 32)), int(csl.get("pos_z", 32)),
				int(csl.get("charted_cells", 0)), CartographySim.TOTAL_CELLS, float(csl.get("coverage_pct", 0.0)),
				float(int(sight.get("sight_radius_tenths", 50))) / 10.0,
			],
			"  Celestial Compass: Moon=%s (%d%%) | Tide=%s (%.2fm) | Omen=%s" % [
				String(eph.get("lunar_phase", "full_moon")), int(eph.get("lunar_illumination_bps", 0)) / 100,
				String(eph.get("tide_regime", "moderate_tide")), float(int(eph.get("tide_level_mm", 1500))) / 1000.0,
				omen_s,
			],
			"Post-M14 Chronicle Atlas [slot %d]: seed=%d | state=%s | slot=%s" % [
				player_slot, pm.world_seed, sh.substr(0, 12), slh.substr(0, 12),
			],
			"  1. Religion: %d faiths, %d Chronicle myths, %d relics (Lead: %s)" % [
				rel.faiths.size(), rel.myths.size(), rel.relics.size(), lead_faith_name,
			],
			"  2. Mind Magic: %d spells | local law=%s | slot strain=%d casts=%d" % [
				MindMagicSim.SPELL_ORDER.size(), local_law, int(m_slot.get("mental_strain", 0)), int(m_slot.get("cast_count", 0)),
			],
			"  3. 300y Epoch Scrubber: timeline='%s' (%d KEYF keyframes, 0..300y) | cursor=Y%d" % [
				ep.active_timeline_id, kf_count, cur_scrub_y,
			],
			"  4. Vassalage & Drift: %d feudal tiers (split=%d bp exact) | %d drifted settlements" % [
				cf.vassals.size(), int(split.get("sum_bp", 0)), cf.settlements.size(),
			],
		],
		"data": {
			"player_slot": player_slot,
			"state_hash": sh,
			"slot_hash": slh,
			"faith_count": rel.faiths.size(),
			"myth_count": rel.myths.size(),
			"relic_count": rel.relics.size(),
			"mind_law": local_law,
			"epoch_keyframes": kf_count,
			"vassal_count": cf.vassals.size(),
			"leaf_split_bp": int(split.get("sum_bp", 0)),
			"atlas_open": _atlas_open,
			"pos_x": int(csl.get("pos_x", 32)),
			"pos_z": int(csl.get("pos_z", 32)),
			"revealed_cells": int(csl.get("charted_cells", 0)),
			"rumored_cells": int(csl.get("rumored_cells", 0)),
			"total_cells": CartographySim.TOTAL_CELLS,
			"coverage_bps": int(csl.get("coverage_bps", 0)),
			"sight_radius_tenths": int(sight.get("sight_radius_tenths", 50)),
			"pin_count": csim.list_pins(player_slot).size(),
			"moon_phase": String(eph.get("lunar_phase", "")),
			"tide_regime": String(eph.get("tide_regime", "")),
			"primary_omen": omen_s,
			"cartography_state_hash": csh,
			"astronomy_state_hash": ash,
		},
	}


func _cmd_religion(args: Array[String], _c: DevConsole) -> Dictionary:
	var pm := _ensure_post_m14_for_console(false)
	var rel := pm.religion
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "myths", "doctrines"]):
		return {"ok": false, "error": "usage: religion [status|myths|doctrines]"}

	var fkeys := rel.faiths.keys()
	fkeys.sort()
	var lines: Array[String] = [
		"Post-M14 Religion & Chronicle Myths [slot %d]: %d faiths | %d myths | %d relics | hash=%s" % [
			player_slot, rel.faiths.size(), rel.myths.size(), rel.relics.size(), rel.state_hash().substr(0, 12),
		],
	]
	var faiths_out: Array[Dictionary] = []
	for i in mini(3, fkeys.size()):
		var fid := int(fkeys[i])
		var f: Dictionary = rel.faiths[fid]
		var docs: Dictionary = f.get("doctrines", {}) as Dictionary
		var f_myths := rel.get_myths_for_faith(fid)
		faiths_out.append({
			"name": String(f.get("name", "")),
			"structure": String(f.get("structure", "")),
			"doctrines": docs.duplicate(true),
			"myths": f_myths.size(),
		})
		if sub != "myths":
			lines.append("  Faith: %s (%s/%s) | asc=%d cha=%d zea=%d ico=%d aft=%d | myths=%d" % [
				String(f.get("name", "")), String(f.get("culture_id", "")), String(f.get("structure", "")),
				int(docs.get("asceticism", 0)), int(docs.get("charity", 0)), int(docs.get("zeal", 0)),
				int(docs.get("iconoclasm", 0)), int(docs.get("afterlife", 0)), f_myths.size(),
			])
	if sub != "doctrines" and not fkeys.is_empty():
		var lead_myths := rel.get_myths_for_faith(int(fkeys[0]))
		for mi in mini(2, lead_myths.size()):
			var m: Dictionary = lead_myths[mi]
			var txt := String(m.get("chronicle_text", ""))
			if txt.length() > 96:
				txt = txt.substr(0, 93) + "..."
			lines.append("  Myth [%s]: %s — %s" % [String(m.get("kind", "")), String(m.get("title", "")), txt])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"faith_count": rel.faiths.size(),
			"myth_count": rel.myths.size(),
			"relic_count": rel.relics.size(),
			"state_hash": rel.state_hash(),
			"faiths": faiths_out,
		},
	}


func _cmd_mind(args: Array[String], _c: DevConsole) -> Dictionary:
	var pm := _ensure_post_m14_for_console(false)
	var mm := pm.mind_magic
	var sid := _settlement_id_ref if _settlement_id_ref != 0 else 1
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"

	if sub == "cast":
		if args.size() < 2:
			return {"ok": false, "error": "usage: mind cast <%s>" % "|".join(MindMagicSim.SPELL_ORDER)}
		var sp := args[1].strip_edges().to_lower()
		if not (sp in MindMagicSim.SPELL_ORDER):
			return {"ok": false, "error": "unknown mind spell '%s' (valid: %s)" % [sp, ", ".join(MindMagicSim.SPELL_ORDER)]}
		var target := {
			"id": 40100 + player_slot,
			"name": "Market Watchman",
			"rank": 1,
			"traits": {"bold": 10, "kind": 15, "honest": 20, "greedy": 0, "pious": 10, "ambitious": 0, "loyal": 25, "hot": 30},
		}
		var cres := mm.cast_mind_spell(player_slot, sp, target, sid, {"settlement_id": sid, "witness_count": 0})
		if not bool(cres.get("ok", false)):
			return cres
		return {
			"ok": true,
			"lines": [
				"Post-M14 Mind Magic [slot %d]: cast %s -> %s (law=%s unlawful=%s | save=%d vs power=%d | strain=%d)" % [
					player_slot, sp,
					"SWAYED" if bool(cres.get("succeeded", false)) else "RESISTED",
					String(cres.get("law_regime", "")),
					"true" if bool(cres.get("is_unlawful", false)) else "false",
					int(cres.get("save_total", 0)),
					int(cres.get("caster_power", 0)),
					int(cres.get("mental_strain", 0)),
				],
			],
			"data": cres,
		}

	if not (sub in ["status", "law", "spells"]):
		return {"ok": false, "error": "usage: mind [status|law|spells|cast <spell>]"}

	var local_law := mm.get_region_law(sid)
	var lic := mm.has_licence(player_slot, sid)
	var eval_calm := mm.evaluate_legality("calm", sid, lic)
	var eval_truth := mm.evaluate_legality("truth_compel", sid, lic)
	var sst := mm.get_slot_state(player_slot)
	var spell_summaries: Array[String] = []
	for sp_id: String in MindMagicSim.SPELL_ORDER:
		var spec: Dictionary = MindMagicSim.SPELL_SPECS[sp_id]
		spell_summaries.append("%s(%s,strain=%d)" % [sp_id, String(spec["legality_class"]), int(spec["strain_cost"])])
	return {
		"ok": true,
		"lines": [
			"Post-M14 Mind Magic [slot %d]: region=%d law=%s (licensed=%s) | skill=%d strain=%d casts=%d backlash=%d" % [
				player_slot, sid, local_law, "yes" if lic else "no",
				int(sst.get("mind_skill", 24)), int(sst.get("mental_strain", 0)),
				int(sst.get("cast_count", 0)), int(sst.get("backlash_count", 0)),
			],
			"  Legality: calm=%s (%s) | truth_compel=%s (%s)" % [
				"unlawful" if bool(eval_calm.get("is_unlawful", false)) else "lawful",
				String(eval_calm.get("reason", "")),
				"unlawful" if bool(eval_truth.get("is_unlawful", false)) else "lawful",
				String(eval_truth.get("reason", "")),
			],
			"  Spells (5): %s" % ", ".join(spell_summaries),
		],
		"data": {
			"player_slot": player_slot,
			"region_id": sid,
			"law_regime": local_law,
			"licensed": lic,
			"calm_legality": eval_calm,
			"truth_compel_legality": eval_truth,
			"spells": MindMagicSim.SPELL_ORDER.duplicate(),
			"slot_state": sst,
			"state_hash": mm.state_hash(),
		},
	}


func _cmd_epoch(args: Array[String], _c: DevConsole) -> Dictionary:
	var pm := _ensure_post_m14_for_console(true)
	var ep := pm.epoch
	var tl := ep.get_timeline()
	var kfs: Array = tl.get("keyframes", []) as Array
	var max_y := int((kfs[kfs.size() - 1] as Dictionary).get("year", 300)) if not kfs.is_empty() else 300

	var target_year := -1
	if args.is_empty() or args[0].strip_edges().to_lower() == "status":
		var es := ep.get_slot_state(player_slot)
		target_year = int(es.get("scrub_year", 0))
	elif args[0].strip_edges().is_valid_int():
		target_year = args[0].strip_edges().to_int()
	else:
		return {"ok": false, "error": "usage: epoch [year (0..%d)|status]" % max_y}

	var scr := ep.scrub_to_year(target_year, "", player_slot)
	if not bool(scr.get("ok", false)):
		return scr
	var kf: Dictionary = scr.get("keyframe", {}) as Dictionary
	return {
		"ok": true,
		"lines": [
			"Post-M14 300-Year Epoch Scrubber [slot %d]: Year %d (%s | %s) | %d KEYF keyframes (0..%dy)" % [
				player_slot,
				int(kf.get("year", target_year)),
				String(kf.get("era_label", "")),
				String(scr.get("mode", "exact")),
				kfs.size(),
				max_y,
			],
			"  Pop=%d | Settlements=%d active (%d ruined) | Realms=%d | Dynasties=%d | Wars=%d | Faiths=%d | Wealth=%d | Events=%d" % [
				int(kf.get("population", 0)),
				int(kf.get("active_settlements", 0)),
				int(kf.get("ruined_settlements", 0)),
				int(kf.get("alive_realms", 0)),
				int(kf.get("dynasties", 0)),
				int(kf.get("wars", 0)),
				int(kf.get("religions", 0)),
				int(kf.get("wealth_index", 0)),
				int(kf.get("event_count", 0)),
			],
			"  Chronicle=%s | Keyframe SHA=%s" % [
				String(kf.get("chronicle_state_hash", "")).substr(0, 14),
				String(kf.get("canonical_digest", "")).substr(0, 12),
			],
		],
		"data": {
			"player_slot": player_slot,
			"year": int(kf.get("year", target_year)),
			"mode": String(scr.get("mode", "exact")),
			"keyframe_count": kfs.size(),
			"keyframe": kf,
			"state_hash": ep.state_hash(),
		},
	}


func _cmd_vassalage(args: Array[String], _c: DevConsole) -> Dictionary:
	var pm := _ensure_post_m14_for_console(false)
	var cf := pm.culture_feudal
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "taxes", "levies", "drift"]):
		return {"ok": false, "error": "usage: vassalage [status|taxes|levies|drift]"}

	var cr := _find_feudal_crown_and_reeve(cf)
	var crown_id := int(cr["crown_id"])
	var reeve_id := int(cr["reeve_id"])
	var split := cf.compute_effective_tier_split_bp(reeve_id) if reeve_id != 0 else {}

	if sub == "taxes" and crown_id != 0:
		var tx := cf.collect_tax_cascade(crown_id, player_slot)
		var bt: Dictionary = tx.get("by_tier_retained", {}) as Dictionary
		return {
			"ok": bool(tx.get("ok", false)),
			"lines": [
				"Post-M14 Feudal Tax Cascade [slot %d]: gross=%d retained=%d (err=%d) | Crown=%d Duke=%d Baron=%d Reeve=%d" % [
					player_slot, int(tx.get("total_gross_income", 0)), int(tx.get("total_net_retained", 0)),
					int(tx.get("conservation_error", 0)),
					int(bt.get("crown", 0)), int(bt.get("duke", 0)), int(bt.get("baron", 0)), int(bt.get("reeve", 0)),
				],
			],
			"data": tx,
		}
	if sub == "levies" and crown_id != 0:
		var lv := cf.muster_liege_levies(crown_id, player_slot)
		return {
			"ok": bool(lv.get("ok", false)),
			"lines": [
				"Post-M14 Liege-Levy Muster [slot %d]: total_levies=%d across %d feudal contributors" % [
					player_slot, int(lv.get("total_levies", 0)), (lv.get("contributors", []) as Array).size(),
				],
			],
			"data": lv,
		}

	var skeys := cf.settlements.keys()
	skeys.sort()
	var drift_line := "  Culture Drift: no settlements registered"
	var drift_rec: Dictionary = {}
	if not skeys.is_empty():
		drift_rec = (cf.settlements[int(skeys[0])] as Dictionary).duplicate(true)
		var lws: Array = drift_rec.get("loanwords", []) as Array
		drift_line = "  Culture Drift (%s): core=%s dom=%s gen=%d | loanwords=%d (%s)" % [
			String(drift_rec.get("name", "")),
			String(drift_rec.get("core_lineage", "")),
			String(drift_rec.get("dominant_culture", "")),
			int(drift_rec.get("generations_elapsed", 0)),
			lws.size(),
			", ".join(lws.slice(0, 3)),
		]
	var lines: Array[String] = [
		"Post-M14 3-Tier Feudal Vassalage [slot %d]: Crown -> Duke -> Baron -> Reeve (%d nodes) | hash=%s" % [
			player_slot, cf.vassals.size(), cf.state_hash().substr(0, 12),
		],
		"  Leaf Split (10000 bp exact=%s): Reeve=%d bp | Baron=%d bp | Duke=%d bp | Crown=%d bp (sum=%d)" % [
			"YES" if int(split.get("sum_bp", 0)) == CultureDriftVassalage.BP_TOTAL else "NO",
			int(split.get("reeve_bp", 0)), int(split.get("baron_bp", 0)),
			int(split.get("duke_bp", 0)), int(split.get("crown_bp", 0)),
			int(split.get("sum_bp", 0)),
		],
		drift_line,
	]
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"vassal_count": cf.vassals.size(),
			"tier_split": split,
			"conservation_exact": int(split.get("sum_bp", 0)) == CultureDriftVassalage.BP_TOTAL,
			"settlement_drift": drift_rec,
			"state_hash": cf.state_hash(),
		},
	}


# ------------------------------------------------------------------------------
# Playable Wave 3 Live DevConsole Commands
# (codex, contracts, soundscape, heraldry, festivals, fauna, botany, caravans)
# ------------------------------------------------------------------------------

func _register_wave3_console_commands() -> void:
	if dev_console == null:
		return
	dev_console.register_command(
		"codex",
		"codex [status|open|close|search <query>|chapter <id>|skin <hearthfolk|imperial|dark>]",
		"Inspect or open the live Illustrated World Codex (6 chapters, 37 biomes, 203 wildlife, heraldry).",
		_cmd_codex
	)
	dev_console.register_command(
		"contracts",
		"contracts [status|open|close|accept [index|id]|clue]",
		"Inspect or open the live Chronicle-driven Emergent Notice-Board & Clue Deduction Web.",
		_cmd_contracts
	)
	dev_console.register_command(
		"soundscape",
		"soundscape [status|biome <id>|preset <open_meadow|dense_forest|timber_interior|stone_hall_chapel|underdeep_crypt>|auto]",
		"Inspect or switch the live 37-biome SpatialAcousticsDirector & spatial reverb presets.",
		_cmd_soundscape
	)
	dev_console.register_command(
		"heraldry",
		"heraldry [status|blazon [culture]|realms]",
		"Inspect live Chronicle realm & noble coats of arms generated by HeraldryGenerator.",
		_cmd_heraldry
	)
	dev_console.register_command(
		"festivals",
		"festivals [status|tourney|ballad]",
		"Inspect seasonal festivals, 8-knight jousting tourneys & Chronicle Bardic Ballads.",
		_cmd_festivals
	)
	dev_console.register_command(
		"fauna",
		"fauna [status|biome <id>|herds]",
		"Inspect 37-biome FaunaEcologySim habitats, herds, and diurnal/weather behavior.",
		_cmd_fauna
	)
	dev_console.register_command(
		"botany",
		"botany [status|biome <id>|herbal]",
		"Inspect 37-biome HerbalismSim medicinal flora, seasonal bloom & rain-flush patches.",
		_cmd_botany
	)
	dev_console.register_command(
		"caravans",
		"caravans [status|routes|dispatch]",
		"Inspect live Chronicle road-graph CaravanRouteSim trade caravans & commodity arbitrage.",
		_cmd_caravans
	)


func _ensure_festivals_for_console() -> FestivalTourneySim:
	var sid := _settlement_id_ref if _settlement_id_ref != 0 else 1001
	var sname := _last_place_name if _last_place_name != "" else ScreenWords.w("hud.belorgard")
	var scult := screens_host.settlement_culture if (screens_host != null and screens_host.settlement_culture != "") else "hearthfolk"
	if festival_sim == null:
		festival_sim = FestivalTourneySim.new(_world_seed_for_sims(), _current_tick_for_sims())
		festival_sim.attach_notice_feed(_notice_feed)
		if _chronicle_ref != null:
			festival_sim.ingest_chronicle_lore(_chronicle_ref)
	if not festival_sim.is_slot_active(player_slot):
		festival_sim.join_slot(player_slot, (0x15 << 56) | (player_slot + 1), "Slot_%d" % player_slot, 500, scult)
	if festival_sim.get_active_festival(sid).is_empty():
		festival_sim.sync_season_from_tick(_current_tick_for_sims(), sid, sname, _chronicle_ref)
	return festival_sim


func _ensure_fauna_for_console() -> FaunaEcologySim:
	var sid := _settlement_id_ref if _settlement_id_ref != 0 else 1
	var bid := _active_biome_id if _active_biome_id != "" else "temperate_meadow"
	if fauna_sim == null:
		fauna_sim = FaunaEcologySim.new(_world_seed_for_sims(), _current_tick_for_sims(), true)
		fauna_sim.attach_notice_feed(_notice_feed)
		fauna_sim.spawn_biome_ecosystem(bid, sid)
	if not fauna_sim.is_slot_active(player_slot):
		fauna_sim.join_slot(player_slot, (0x16 << 56) | (player_slot + 1), "Ranger_%d" % player_slot, 120)
	if weather_sim != null:
		fauna_sim.sync_weather_from_sim(weather_sim)
	return fauna_sim


func _ensure_botany_for_console() -> HerbalismSim:
	var sid := _settlement_id_ref if _settlement_id_ref != 0 else 1
	var bid := _active_biome_id if _active_biome_id != "" else "temperate_meadow"
	if herbalism_sim == null:
		herbalism_sim = HerbalismSim.new(_world_seed_for_sims(), _current_tick_for_sims(), true)
		herbalism_sim.attach_notice_feed(_notice_feed)
		var btbl := herbalism_sim.get_biome_flora_table(bid)
		var sp_ids: Array = btbl.get("species_ids", []) as Array
		for i in mini(3, sp_ids.size()):
			herbalism_sim.spawn_patch(String(sp_ids[i]), String(btbl.get("biome_id", bid)), i * 25, -i * 15, sid)
	if not herbalism_sim.is_slot_active(player_slot):
		herbalism_sim.join_slot(player_slot, (0x17 << 56) | (player_slot + 1), "Herbalist_%d" % player_slot)
	if weather_sim != null:
		herbalism_sim.sync_weather_from_sim(weather_sim)
	return herbalism_sim


func _ensure_caravans_for_console() -> CaravanRouteSim:
	if caravan_sim == null:
		caravan_sim = CaravanRouteSim.new(_world_seed_for_sims(), _current_tick_for_sims())
		caravan_sim.attach_notice_feed(_notice_feed)
		if _chronicle_ref != null:
			caravan_sim.sync_from_chronicle(_chronicle_ref)
		if caravan_sim.settlements.size() < 2:
			caravan_sim.settlements[1] = {
				"id": 1, "name": _last_place_name if _last_place_name != "" else ScreenWords.w("hud.belorgard"),
				"x_m": 0, "z_m": 0, "tier": 2, "population": 240, "owner_faction": 1,
				"merchant_wealth_cp": 2600, "deliveries_received": 0, "caravans_lost_inbound": 0,
				"stock": {"grain": 60, "timber": 50, "iron": 40, "wool": 45, "salt": 35, "spice": 25},
				"price_bps": {"grain": 9200, "timber": 9600, "iron": 10800, "wool": 9800, "salt": 10600, "spice": 11400},
			}
			caravan_sim.settlements[2] = {
				"id": 2, "name": ScreenWords.w("hud.harrow_ford"),
				"x_m": 620, "z_m": 240, "tier": 2, "population": 310, "owner_faction": 1,
				"merchant_wealth_cp": 3100, "deliveries_received": 0, "caravans_lost_inbound": 0,
				"stock": {"grain": 32, "timber": 64, "iron": 58, "wool": 30, "salt": 52, "spice": 18},
				"price_bps": {"grain": 11200, "timber": 9000, "iron": 9300, "wool": 10900, "salt": 9400, "spice": 12200},
			}
			caravan_sim.adjacency[1] = []
			caravan_sim.adjacency[2] = []
			caravan_sim._add_road_edge(1, 2, false)
	if not caravan_sim.is_slot_active(player_slot):
		caravan_sim.join_slot(player_slot, (0x18 << 56) | (player_slot + 1), "Wayfarer_%d" % player_slot, 300)
	return caravan_sim


func _cmd_codex(args: Array[String], _c: DevConsole) -> Dictionary:
	var model := ensure_codex_model()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	match sub:
		"open":
			var ch_arg := args[1].strip_edges().to_lower() if args.size() >= 2 else ""
			var r_open := open_codex(ch_arg)
			if not bool(r_open.get("ok", false)):
				return r_open
			return {
				"ok": true,
				"lines": [
					"World Codex [slot %d]: OPEN (%d live entries | chapter=%s | skin=%s)" % [
						player_slot, int(r_open.get("total_entries", 0)),
						String(r_open.get("chapter", "")), String(r_open.get("skin", _codex_skin_id)),
					],
				],
				"data": r_open,
			}
		"close":
			var r_cl := close_codex()
			return {"ok": true, "lines": ["World Codex [slot %d]: CLOSED" % player_slot], "data": r_cl}
		"skin":
			if args.size() < 2:
				return {"ok": false, "error": "usage: codex skin <%s>" % "|".join(WorldCodexScreen.SUPPORTED_QUICK_SKINS)}
			var sk := args[1].strip_edges().to_lower()
			if not (sk in WorldCodexScreen.SUPPORTED_QUICK_SKINS):
				return {"ok": false, "error": "unknown codex skin '%s' (valid: %s)" % [sk, ", ".join(WorldCodexScreen.SUPPORTED_QUICK_SKINS)]}
			_codex_skin_id = sk
			if codex_screen != null and is_instance_valid(codex_screen):
				codex_screen.apply_skin(sk, clampf(text_scale, 0.9, 1.30), int(_effective_viewport_size().y))
			return {
				"ok": true,
				"lines": ["World Codex [slot %d]: skin -> '%s'" % [player_slot, _codex_skin_id]],
				"data": {"player_slot": player_slot, "skin": _codex_skin_id},
			}
		"chapter":
			var valid_ch: Array[String] = model.get_chapter_order()
			if args.size() < 2:
				return {"ok": false, "error": "usage: codex chapter <%s>" % "|".join(valid_ch)}
			var cid := args[1].strip_edges().to_lower()
			if not (cid in valid_ch):
				return {"ok": false, "error": "unknown codex chapter '%s' (valid: %s)" % [cid, ", ".join(valid_ch)]}
			if codex_screen != null and is_instance_valid(codex_screen):
				codex_screen.select_chapter(cid)
			var cids := model.get_chapter_entry_ids(cid)
			var sample_names: Array[String] = []
			for i in mini(4, cids.size()):
				var ed := model.get_entry(cids[i])
				sample_names.append(String(ed.get("title", cids[i])))
			return {
				"ok": true,
				"lines": [
					"World Codex Chapter '%s': %d entries | samples: %s" % [cid, cids.size(), ", ".join(sample_names)],
				],
				"data": {"chapter": cid, "count": cids.size(), "entry_ids": cids.slice(0, 12)},
			}
		"search":
			if args.size() < 2:
				return {"ok": false, "error": "usage: codex search <query>"}
			var query := " ".join(args.slice(1)).strip_edges()
			var hits: Array[Dictionary] = model.search(query, {"slot": player_slot})
			if codex_screen != null and is_instance_valid(codex_screen):
				codex_screen.set_search_query(query)
			var lines: Array[String] = [
				"World Codex Search '%s' [slot %d]: %d matches (of %d live entries)" % [
					query, player_slot, hits.size(), model.total_entry_count(),
				],
			]
			var out_ids: Array[String] = []
			for i in mini(5, hits.size()):
				var h: Dictionary = hits[i]
				out_ids.append(String(h.get("id", "")))
				lines.append("  [%s] %s (%s)" % [
					String(h.get("chapter", "")), String(h.get("title", "")), String(h.get("id", "")),
				])
			return {
				"ok": true,
				"lines": lines,
				"data": {"query": query, "match_count": hits.size(), "matches": out_ids},
			}
		"status":
			var counts := model.chapter_counts()
			var disc := model.get_slot_discovered_ids(player_slot)
			var ch_order := model.get_chapter_order()
			var parts: Array[String] = []
			for cid: String in ch_order:
				parts.append("%s=%d" % [cid, int(counts.get(cid, 0))])
			return {
				"ok": true,
				"lines": [
					"World Codex [slot %d]: %d live entries across %d chapters | discovered=%d | skin=%s | open=%s" % [
						player_slot, model.total_entry_count(), ch_order.size(),
						disc.size(), _codex_skin_id, "yes" if _codex_open else "no",
					],
					"  Chapters: %s" % " | ".join(parts),
				],
				"data": {
					"player_slot": player_slot,
					"total_entries": model.total_entry_count(),
					"chapter_count": ch_order.size(),
					"chapters": counts,
					"discovered_count": disc.size(),
					"skin": _codex_skin_id,
					"open": _codex_open,
				},
			}
		_:
			return {"ok": false, "error": "usage: codex [status|open|close|search <query>|chapter <id>|skin <hearthfolk|imperial|dark>]"}


func _cmd_contracts(args: Array[String], _c: DevConsole) -> Dictionary:
	var eng := ensure_rumour_engine()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	match sub:
		"open":
			var cid_arg := args[1].to_int() if (args.size() >= 2 and args[1].is_valid_int()) else 0
			var ro := open_notice_board(cid_arg)
			if not bool(ro.get("ok", false)):
				return ro
			return {
				"ok": true,
				"lines": [
					"Emergent Notice-Board [slot %d]: OPEN (%d contracts | archetypes=%d)" % [
						player_slot, int(ro.get("contract_count", 0)), (ro.get("archetypes", []) as Array).size(),
					],
				],
				"data": ro,
			}
		"close":
			var rc := close_notice_board()
			return {"ok": true, "lines": ["Emergent Notice-Board [slot %d]: CLOSED" % player_slot], "data": rc}
		"accept":
			var all_c := eng.list_contracts()
			if all_c.is_empty():
				return {"ok": false, "error": "no contracts posted on notice board"}
			var sl_st := eng.get_slot_state(player_slot)
			var already_acc: Array = sl_st.get("accepted_contract_ids", []) as Array
			var target_cid := 0
			if args.size() >= 2 and args[1].is_valid_int():
				var raw_n := args[1].to_int()
				if raw_n >= 0 and raw_n < all_c.size():
					target_cid = int((all_c[raw_n] as Dictionary).get("contract_id", 0))
				else:
					target_cid = raw_n
			else:
				for c: Dictionary in all_c:
					var cid_cand := int(c.get("contract_id", 0))
					if String(c.get("status", "")) == "open" and not (cid_cand in already_acc):
						target_cid = cid_cand
						break
				if target_cid == 0:
					target_cid = int((all_c[0] as Dictionary).get("contract_id", 0))
			var ares := eng.accept_contract(player_slot, target_cid)
			if not bool(ares.get("ok", false)):
				return ares
			if notice_board_view != null and is_instance_valid(notice_board_view):
				notice_board_view.select_contract(target_cid)
				notice_board_view.refresh()
			var cdict := eng.get_contract(target_cid)
			return {
				"ok": true,
				"lines": [
					"Notice-Board [slot %d]: ACCEPTED '%s' (%s | bounty=%d cp | clues=%d)" % [
						player_slot, String(cdict.get("title", "")), String(cdict.get("archetype", "")),
						int(cdict.get("bounty_cp", 0)), int(cdict.get("clue_count", 0)),
					],
				],
				"data": {"accept": ares, "contract": cdict},
			}
		"clue":
			var sl_st_c := eng.get_slot_state(player_slot)
			var acc_ids: Array = sl_st_c.get("accepted_contract_ids", []) as Array
			var chosen_cid := 0
			var next_clue_id := ""
			for cid_v in acc_ids:
				var cid := int(cid_v)
				var cdict_c := eng.get_contract(cid)
				if String(cdict_c.get("status", "")) != "open":
					continue
				var ic := eng.get_case(cid)
				if ic == null:
					continue
				var note := eng.get_slot_notes(player_slot, cid)
				var gathered: Array = note.get("gathered_clue_ids", []) as Array
				for cl_v in ic.clues:
					var cl: Dictionary = cl_v
					var cl_id := String(cl.get("clue_id", ""))
					if cl_id != "" and not (cl_id in gathered):
						chosen_cid = cid
						next_clue_id = cl_id
						break
				if chosen_cid != 0:
					break
			if chosen_cid == 0 or next_clue_id == "":
				return {"ok": false, "error": "no undiscovered clue on an active contract for slot %d (accept one first)" % player_slot}
			var ires := eng.investigate_clue(player_slot, chosen_cid, next_clue_id)
			if not bool(ires.get("ok", false)):
				return ires
			if notice_board_view != null and is_instance_valid(notice_board_view):
				notice_board_view.select_contract(chosen_cid)
				notice_board_view.refresh()
			var clue_d: Dictionary = ires.get("clue", {}) as Dictionary
			var ded_d: Dictionary = ires.get("deduction", {}) as Dictionary
			return {
				"ok": true,
				"lines": [
					"Clue Deduction [slot %d]: %s (%s) | clues=%d/%d certainty=%d%%" % [
						player_slot,
						String(clue_d.get("title", next_clue_id)),
						String(clue_d.get("kind", "evidence")),
						(ded_d.get("gathered_clue_ids", []) as Array).size(),
						int(ded_d.get("total_clues", 0)),
						int(ded_d.get("confidence_bps", 0)) / 100,
					],
				],
				"data": ires,
			}
		"status":
			var all_cs := eng.list_contracts()
			var archs := eng.list_archetypes_present()
			var sl_st_s := eng.get_slot_state(player_slot)
			var acc_list: Array = sl_st_s.get("accepted_contract_ids", []) as Array
			var lines: Array[String] = [
				"Emergent Notice-Board [slot %d]: %d live contracts | %d archetypes (%s) | accepted=%d | open=%s | hash=%s" % [
					player_slot, all_cs.size(), archs.size(), ", ".join(archs),
					acc_list.size(), "yes" if _notice_board_open else "no", eng.state_hash().substr(0, 12),
				],
			]
			for i in mini(4, all_cs.size()):
				var c: Dictionary = all_cs[i]
				lines.append("  [%d] %s | %s | status=%s | bounty=%d cp" % [
					i, String(c.get("title", "")), String(c.get("archetype", "")),
					String(c.get("status", "")), int(c.get("bounty_cp", 0)),
				])
			return {
				"ok": true,
				"lines": lines,
				"data": {
					"player_slot": player_slot,
					"contract_count": all_cs.size(),
					"archetypes": archs,
					"slot_accepted_count": acc_list.size(),
					"open": _notice_board_open,
					"state_hash": eng.state_hash(),
				},
			}
		_:
			return {"ok": false, "error": "usage: contracts [status|open|close|accept [index|id]|clue]"}


func _cmd_soundscape(args: Array[String], _c: DevConsole) -> Dictionary:
	_ensure_built()
	if acoustics_director == null or not is_instance_valid(acoustics_director):
		return {"ok": false, "error": "SpatialAcousticsDirector unavailable"}
	var synth := acoustics_director.get_synth()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	match sub:
		"biome":
			if args.size() < 2:
				return {"ok": false, "error": "usage: soundscape biome <biome_id> (%d biomes)" % synth.all_biome_ids().size()}
			var bid := args[1].strip_edges().to_lower()
			if not synth.has_biome(bid):
				return {"ok": false, "error": "unknown biome '%s' (%d canonical biomes loaded)" % [bid, synth.all_biome_ids().size()]}
			_soundscape_biome_override = bid
			var r_b := sync_soundscape_from_weather(bid, _soundscape_preset_override, _soundscape_has_hearth, true)
			var st_b: Dictionary = r_b.get("state", acoustics_director.export_state_dict()) as Dictionary
			var caps_b: Array = r_b.get("captions_emitted", []) as Array
			if caps_b.is_empty():
				var was_m := AudioServer.is_bus_mute(0)
				var cap_r := acoustics_director.emit_environmental_caption(
					player_slot, &"soundscape_biome",
					"[Ambience: %s · %s]" % [String(st_b.get("biome_id", bid)), String(st_b.get("preset_id", ""))],
					SoundBank.BUS_AMBIENCE, true
				)
				if was_m or DisplayServer.get_name() == "headless":
					AudioServer.set_bus_mute(0, true)
				if bool(cap_r.get("emitted", false)):
					caps_b.append(cap_r)
			var dsp_b: Dictionary = st_b.get("dsp", {}) as Dictionary
			return {
				"ok": true,
				"lines": [
					"SpatialAcoustics [slot %d]: biome -> %s (bed=%s | preset=%s | LPF=%.0fHz | wet=%.2f)" % [
						player_slot, String(st_b.get("biome_id", bid)), String(st_b.get("bed_family", "")),
						String(st_b.get("preset_id", "")), float(dsp_b.get("lpf_cutoff_hz", 18000.0)),
						float(dsp_b.get("wet", 0.0)),
					],
				],
				"data": {"state": st_b, "captions_emitted": caps_b},
			}
		"preset":
			var valid_p: Array[String] = []
			for pn: StringName in SpatialAcousticsDirector.ALL_PRESETS:
				valid_p.append(String(pn))
			if args.size() < 2:
				return {"ok": false, "error": "usage: soundscape preset <%s>" % "|".join(valid_p)}
			var pid := StringName(args[1].strip_edges().to_lower())
			if not SpatialAcousticsDirector.is_valid_preset(pid):
				return {"ok": false, "error": "unknown preset '%s' (valid: %s)" % [args[1], ", ".join(valid_p)]}
			_soundscape_preset_override = pid
			var hearth_on := (pid == SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR) or _soundscape_has_hearth
			var r_p := sync_soundscape_from_weather(_soundscape_biome_override, pid, hearth_on, true)
			var st_p: Dictionary = r_p.get("state", acoustics_director.export_state_dict()) as Dictionary
			var caps_p: Array = r_p.get("captions_emitted", []) as Array
			if caps_p.is_empty():
				var was_mp := AudioServer.is_bus_mute(0)
				var pspec := SpatialAcousticsDirector.get_preset_spec(pid)
				var cap_rp := acoustics_director.emit_environmental_caption(
					player_slot, &"soundscape_preset",
					"[Acoustics: %s · LPF %.0f Hz]" % [String(pspec.get("display_name", String(pid))), float((st_p.get("dsp", {}) as Dictionary).get("lpf_cutoff_hz", 18000.0))],
					SoundBank.BUS_AMBIENCE, true
				)
				if was_mp or DisplayServer.get_name() == "headless":
					AudioServer.set_bus_mute(0, true)
				if bool(cap_rp.get("emitted", false)):
					caps_p.append(cap_rp)
			var dsp_p: Dictionary = st_p.get("dsp", {}) as Dictionary
			return {
				"ok": true,
				"lines": [
					"SpatialAcoustics [slot %d]: preset -> %s (room=%.2f wet=%.2f occ=%.2f LPF=%.0fHz)" % [
						player_slot, String(st_p.get("preset_id", String(pid))),
						float(dsp_p.get("room_size", 0.0)), float(dsp_p.get("wet", 0.0)),
						float(dsp_p.get("occlusion", 0.0)), float(dsp_p.get("lpf_cutoff_hz", 18000.0)),
					],
				],
				"data": {"state": st_p, "captions_emitted": caps_p},
			}
		"auto":
			_soundscape_biome_override = ""
			_soundscape_preset_override = &""
			var r_a := sync_soundscape_from_weather("", &"", _soundscape_has_hearth, true)
			var st_a: Dictionary = r_a.get("state", acoustics_director.export_state_dict()) as Dictionary
			return {
				"ok": true,
				"lines": [
					"SpatialAcoustics [slot %d]: returned to AUTO -> biome=%s preset=%s weather=%s" % [
						player_slot, String(st_a.get("biome_id", "")),
						String(st_a.get("preset_id", "")), String(st_a.get("weather_state", "")),
					],
				],
				"data": st_a,
			}
		"status":
			var st := acoustics_director.export_state_dict()
			var dsp: Dictionary = st.get("dsp", {}) as Dictionary
			var sg: Dictionary = st.get("slot_gains", {}) as Dictionary
			return {
				"ok": true,
				"lines": [
					"SpatialAcoustics [slot %d]: biome=%s (%d total) | bed=%s | weather=%s | preset=%s" % [
						player_slot, String(st.get("biome_id", "")), synth.all_biome_ids().size(),
						String(st.get("bed_family", "")), String(st.get("weather_state", "")),
						String(st.get("preset_id", "")),
					],
					"  DSP: room=%.2f wet=%.2f occ=%.2f LPF=%.0fHz | hearth=%s | amb_gain=%.2f | captions=%d" % [
						float(dsp.get("room_size", 0.0)), float(dsp.get("wet", 0.0)),
						float(dsp.get("occlusion", 0.0)), float(dsp.get("lpf_cutoff_hz", 18000.0)),
						"on" if bool(st.get("has_hearth", false)) else "off",
						float(sg.get("effective", 0.8)),
						acoustics_director.caption_count_for_slot(player_slot),
					],
				],
				"data": {
					"state": st,
					"biome_count": synth.all_biome_ids().size(),
					"caption_count": acoustics_director.caption_count_for_slot(player_slot),
				},
			}
		_:
			return {"ok": false, "error": "usage: soundscape [status|biome <id>|preset <name>|auto]"}


func _cmd_heraldry(args: Array[String], _c: DevConsole) -> Dictionary:
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	var scult := screens_host.settlement_culture if (screens_host != null and screens_host.settlement_culture != "") else "hearthfolk"
	if sub == "blazon":
		var cult := args[1].strip_edges().to_lower() if args.size() >= 2 else scult
		var arms: Dictionary = HeraldryGenerator.generate_arms(_world_seed_for_sims(), (0x19 << 56) | (player_slot + 1), cult, {
			"entity_kind": "player", "entity_name": "Slot_%d" % player_slot,
		})
		var dig: String = HeraldryGenerator.arms_digest(arms)
		return {
			"ok": true,
			"lines": [
				"Heraldry Blazon [slot %d | %s]: \"%s\"" % [player_slot, String(arms.get("culture_id", cult)), String(arms.get("blazon", ""))],
				"  Division=%s | Charge=%s | Field=%s | Digest=%s" % [
					String(arms.get("division", "")), String(arms.get("charge", "")),
					String(arms.get("field_tincture", "")), dig.substr(0, 12),
				],
			],
			"data": {"arms": arms, "digest": dig},
		}
	if not (sub in ["status", "realms"]):
		return {"ok": false, "error": "usage: heraldry [status|blazon [culture]|realms]"}

	var pack: Dictionary = {}
	if _chronicle_ref != null:
		pack = HeraldryGenerator.generate_for_chronicle_entities(_chronicle_ref, 8)
	var facs: Array = pack.get("factions", []) as Array
	var dyns: Array = pack.get("dynasties", []) as Array
	var sample_arms: Array[Dictionary] = []
	for i in mini(3, facs.size()):
		sample_arms.append(facs[i] as Dictionary)
	if sample_arms.is_empty():
		sample_arms.append(HeraldryGenerator.generate_arms(_world_seed_for_sims(), 101 + player_slot, scult, {
			"entity_kind": "realm", "entity_name": _last_place_name if _last_place_name != "" else "Belorgard",
		}))
	var lines: Array[String] = [
		"Heraldry [slot %d]: %d Chronicle realms | %d noble dynasties | local culture=%s" % [
			player_slot, facs.size(), dyns.size(), scult,
		],
	]
	for a: Dictionary in sample_arms:
		lines.append("  %s (%s): %s" % [
			String(a.get("entity_name", "Realm")), String(a.get("culture_id", scult)), String(a.get("blazon", "")),
		])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"faction_count": facs.size(),
			"dynasty_count": dyns.size(),
			"sample_arms": sample_arms,
		},
	}


func _cmd_festivals(args: Array[String], _c: DevConsole) -> Dictionary:
	var fsim := _ensure_festivals_for_console()
	var sid := _settlement_id_ref if _settlement_id_ref != 0 else 1001
	var sname := _last_place_name if _last_place_name != "" else "Belorgard"
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	match sub:
		"tourney":
			var tr := fsim.create_tournament(sid, _chronicle_ref, {"settlement_name": sname})
			if not bool(tr.get("ok", false)):
				return tr
			var td: Dictionary = tr.get("tournament", {}) as Dictionary
			return {
				"ok": true,
				"lines": [
					"Festival Tourney [slot %d]: %s | %d knights | purse=%d cp" % [
						player_slot, String(td.get("title", "Grand Tourney")),
						(td.get("competitors", []) as Array).size(), int(td.get("escrow_purse_cp", 0)),
					],
				],
				"data": td,
			}
		"ballad":
			var br := fsim.commission_ballad(player_slot, "grand_chronicle", {"settlement_id": sid, "settlement_name": sname}, _chronicle_ref)
			if not bool(br.get("ok", false)):
				return br
			var bd: Dictionary = br.get("ballad", {}) as Dictionary
			var stanzas: Array = bd.get("stanzas", []) as Array
			var first_line := ""
			if not stanzas.is_empty():
				var st0: Variant = stanzas[0]
				if st0 is Array and not (st0 as Array).is_empty():
					first_line = String((st0 as Array)[0])
				elif st0 is String:
					first_line = (st0 as String).split("\n")[0]
			if first_line == "":
				first_line = String(bd.get("full_text", "")).split("\n")[0]
			return {
				"ok": true,
				"lines": [
					"Bardic Ballad [slot %d]: \"%s\" (%d stanzas)" % [player_slot, String(bd.get("title", "")), stanzas.size()],
					"  \"%s\"" % first_line,
				],
				"data": bd,
			}
		"status":
			var fest := fsim.get_active_festival(sid)
			var sh := fsim.state_hash()
			return {
				"ok": true,
				"lines": [
					"Festivals & Tourneys [slot %d]: %s (%s Y%d @ %s) | tavern+%d%% market+%d%%" % [
						player_slot, String(fest.get("festival_name", "Seasonal Fair")),
						String(fest.get("season", fsim.current_season)), int(fest.get("year", fsim.current_year)),
						String(fest.get("settlement_name", sname)),
						int(fest.get("tavern_surge_pct", 0)), int(fest.get("market_surge_pct", 0)),
					],
					"  Active tourneys=%d | Ballads=%d | hash=%s" % [
						fsim.tournaments.size(), fsim.ballads.size(), sh.substr(0, 12),
					],
				],
				"data": {
					"player_slot": player_slot,
					"festival": fest,
					"tournament_count": fsim.tournaments.size(),
					"ballad_count": fsim.ballads.size(),
					"state_hash": sh,
				},
			}
		_:
			return {"ok": false, "error": "usage: festivals [status|tourney|ballad]"}


func _cmd_fauna(args: Array[String], _c: DevConsole) -> Dictionary:
	var fsim := _ensure_fauna_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if sub == "biome":
		var bid := args[1].strip_edges().to_lower() if args.size() >= 2 else _active_biome_id
		var tbl := fsim.get_biome_species_table(bid)
		var sp_ids: Array = tbl.get("species_ids", []) as Array
		return {
			"ok": true,
			"lines": [
				"Fauna Habitat '%s' (%s): %d species -> %s" % [
					String(tbl.get("biome_id", bid)), String(tbl.get("biome_name", bid)),
					sp_ids.size(), ", ".join(sp_ids),
				],
			],
			"data": tbl,
		}
	if sub == "herds":
		var hids := fsim.herd_ids()
		var lines: Array[String] = ["Fauna Herds [slot %d]: %d active herds" % [player_slot, hids.size()]]
		for i in mini(4, hids.size()):
			var h := fsim.get_herd(hids[i])
			lines.append("  %s (%s): pop=%d/%d | state=%s | zone=%s" % [
				String(h.get("display_name", "")), String(h.get("role", "")),
				int(h.get("population", 0)), int(h.get("carrying_capacity", 0)),
				String(h.get("behavior_state", "")), String(h.get("habitat_zone", "")),
			])
		return {"ok": true, "lines": lines, "data": {"herd_count": hids.size(), "summary": fsim.get_summary()}}
	if sub != "status":
		return {"ok": false, "error": "usage: fauna [status|biome <id>|herds]"}

	var sm := fsim.get_summary()
	var tbl_cur := fsim.get_biome_species_table(_active_biome_id)
	var sp_cur: Array = tbl_cur.get("species_ids", []) as Array
	var sh := fsim.state_hash()
	return {
		"ok": true,
		"lines": [
			"Fauna Ecology [slot %d]: %d biomes | %d herds (pop=%d: prey=%d pred=%d aqua=%d) | phase=%s weather=%s" % [
				player_slot, int(sm.get("biome_count", 37)), int(sm.get("herd_count", 0)),
				int(sm.get("total_population", 0)), int(sm.get("prey_population", 0)),
				int(sm.get("predator_population", 0)), int(sm.get("aquatic_population", 0)),
				String(sm.get("day_phase", "day")), String(sm.get("weather_state", "clear")),
			],
			"  Local '%s' fauna: %s | hash=%s" % [
				String(tbl_cur.get("biome_id", _active_biome_id)), ", ".join(sp_cur), sh.substr(0, 12),
			],
		],
		"data": {"summary": sm, "local_biome": tbl_cur, "state_hash": sh},
	}


func _cmd_botany(args: Array[String], _c: DevConsole) -> Dictionary:
	var bsim := _ensure_botany_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if sub == "biome":
		var bid := args[1].strip_edges().to_lower() if args.size() >= 2 else _active_biome_id
		var tbl := bsim.get_biome_flora_table(bid)
		var sp_ids: Array = tbl.get("species_ids", []) as Array
		return {
			"ok": true,
			"lines": [
				"Botany Habitat '%s' (%s): %d flora -> %s" % [
					String(tbl.get("biome_id", bid)), String(tbl.get("biome_name", bid)),
					sp_ids.size(), ", ".join(sp_ids),
				],
			],
			"data": tbl,
		}
	if sub == "herbal":
		var cat := bsim.get_herbal_catalog(player_slot)
		var sm_h := bsim.get_summary()
		return {
			"ok": true,
			"lines": [
				"Illustrated Herbal [slot %d]: %d catalogued | %d species in world | %d poultice recipes | rain_flush=%s" % [
					player_slot, cat.size(), int(sm_h.get("species_count", 0)),
					int(sm_h.get("poultice_recipes", 0)), "ACTIVE" if bsim.is_fungal_rain_flush_active() else "off",
				],
			],
			"data": {"catalog": cat, "summary": sm_h},
		}
	if sub != "status":
		return {"ok": false, "error": "usage: botany [status|biome <id>|herbal]"}

	var sm := bsim.get_summary()
	var tbl_cur := bsim.get_biome_flora_table(_active_biome_id)
	var sp_cur: Array = tbl_cur.get("species_ids", []) as Array
	var sh := bsim.state_hash()
	return {
		"ok": true,
		"lines": [
			"Botany & Herbalism [slot %d]: %d biomes | %d flora species | patches=%d (harvestable=%d dormant=%d flushed=%d)" % [
				player_slot, int(sm.get("biome_count", 37)), int(sm.get("species_count", 0)),
				int(sm.get("patch_count", 0)), int(sm.get("harvestable_patches", 0)),
				int(sm.get("dormant_patches", 0)), int(sm.get("rain_flushed_patches", 0)),
			],
			"  Season=%s weather=%s | Local '%s': %s | hash=%s" % [
				String(sm.get("season", "Spring")), String(sm.get("weather_state", "clear")),
				String(tbl_cur.get("biome_id", _active_biome_id)), ", ".join(sp_cur), sh.substr(0, 12),
			],
		],
		"data": {"summary": sm, "local_biome": tbl_cur, "state_hash": sh},
	}


func _cmd_caravans(args: Array[String], _c: DevConsole) -> Dictionary:
	var csim := _ensure_caravans_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	var sids: Array[int] = []
	for k in csim.settlements.keys():
		sids.append(int(k))
	sids.sort()
	match sub:
		"dispatch":
			if sids.size() < 2:
				return {"ok": false, "error": "need at least 2 settlements to dispatch a caravan"}
			var dres := csim.dispatch_caravan(sids[0], sids[1], "covered_trade_wagon")
			if not bool(dres.get("ok", false)):
				return dres
			var cd: Dictionary = dres.get("caravan", {}) as Dictionary
			return {
				"ok": true,
				"lines": [
					"Caravans [slot %d]: DISPATCHED %s -> %s (%s | cargo=%d cp | guards=%d)" % [
						player_slot, String(cd.get("origin_name", "")), String(cd.get("dest_name", "")),
						String(cd.get("assembly_kind", "")), int(cd.get("cargo_value_cp", 0)),
						int(cd.get("escort_strength", 0)),
					],
				],
				"data": dres,
			}
		"routes":
			var lines_r: Array[String] = [
				"Caravan Road Graph [slot %d]: %d settlements | %d road edges | chronicle_bound=%s" % [
					player_slot, csim.settlements.size(), csim.road_edges.size(),
					"yes" if csim.chronicle_bound else "fallback",
				],
			]
			var ekeys: Array[String] = []
			for ek in csim.road_edges.keys():
				ekeys.append(String(ek))
			ekeys.sort()
			for i in mini(4, ekeys.size()):
				var e: Dictionary = csim.road_edges[ekeys[i]]
				var fn := String((csim.settlements.get(int(e["from_id"]), {}) as Dictionary).get("name", str(e["from_id"])))
				var tn := String((csim.settlements.get(int(e["to_id"]), {}) as Dictionary).get("name", str(e["to_id"])))
				lines_r.append("  %s <-> %s: %dm | safety=%d | toll=%s" % [
					fn, tn, int(e.get("distance_m", 0)), int(e.get("patrol_safety", 50)),
					("%d cp" % int(e.get("toll_cp", 0))) if bool(e.get("has_toll_house", false)) else "free",
				])
			return {
				"ok": true,
				"lines": lines_r,
				"data": {"settlement_count": csim.settlements.size(), "road_edge_count": csim.road_edges.size()},
			}
		"status":
			var clist := csim.list_caravans()
			if clist.is_empty() and sids.size() >= 2:
				csim.dispatch_caravan(sids[0], sids[1], "covered_trade_wagon")
				clist = csim.list_caravans()
			var sh := csim.state_hash()
			var lines_s: Array[String] = [
				"Caravan Trade Routes [slot %d]: %d settlements | %d roads | %d active caravans | hash=%s" % [
					player_slot, csim.settlements.size(), csim.road_edges.size(), clist.size(), sh.substr(0, 12),
				],
			]
			for i in mini(3, clist.size()):
				var c: Dictionary = clist[i]
				lines_s.append("  %s -> %s (%s | %s | cargo=%d cp)" % [
					String(c.get("origin_name", "")), String(c.get("dest_name", "")),
					String(c.get("assembly_kind", "")), String(c.get("status", "")),
					int(c.get("cargo_value_cp", 0)),
				])
			return {
				"ok": true,
				"lines": lines_s,
				"data": {
					"player_slot": player_slot,
					"settlement_count": csim.settlements.size(),
					"road_edge_count": csim.road_edges.size(),
					"caravan_count": clist.size(),
					"state_hash": sh,
				},
			}
		_:
			return {"ok": false, "error": "usage: caravans [status|routes|dispatch]"}


# ==============================================================================
# Wave 4: Live Fog-of-War Atlas Overlay, Astronomy Pill & 13 Living-World Subsystems
# ==============================================================================

class _AtlasActionCatcher:
	extends Node
	var _orch: WorldHudOrchestrator = null

	func _init(p_orch: WorldHudOrchestrator) -> void:
		_orch = p_orch

	func _unhandled_input(event: InputEvent) -> void:
		if _orch == null or not is_instance_valid(_orch) or not _orch.visible:
			return
		if _orch.is_atlas_open():
			if InputMap.has_action(WorldHudOrchestrator.ATLAS_MAP_ACTION) and event.is_action_pressed(WorldHudOrchestrator.ATLAS_MAP_ACTION):
				_orch.close_atlas()
				var vp_c := get_viewport()
				if vp_c != null:
					vp_c.set_input_as_handled()
				return
			for c_act: StringName in WorldHudOrchestrator.CLOSE_ACTIONS:
				if InputMap.has_action(c_act) and event.is_action_pressed(c_act):
					_orch.close_atlas()
					var vp_e := get_viewport()
					if vp_e != null:
						vp_e.set_input_as_handled()
					return
			return
		if not _orch.route_open_map_to_atlas:
			return
		if InputMap.has_action(WorldHudOrchestrator.ATLAS_MAP_ACTION) and event.is_action_pressed(WorldHudOrchestrator.ATLAS_MAP_ACTION):
			if _orch.is_any_modal_open():
				return
			_orch.open_atlas()
			var vp_o := get_viewport()
			if vp_o != null:
				vp_o.set_input_as_handled()


func _resolve_player_grid_coords() -> Vector2i:
	if _player_grid_provider.is_valid():
		var v: Variant = _player_grid_provider.call()
		if v is Vector2i:
			var g := v as Vector2i
			return Vector2i(clampi(g.x, 0, CartographySim.GRID_W - 1), clampi(g.y, 0, CartographySim.GRID_H - 1))
	return Vector2i(CartographySim.GRID_W / 2, CartographySim.GRID_H / 2)


func _current_weather_state_for_sims() -> String:
	if weather_sim != null and weather_sim.weather_state != "":
		return weather_sim.weather_state
	return "clear"


func _current_culture_for_sims() -> String:
	if screens_host != null and screens_host.settlement_culture != "":
		return screens_host.settlement_culture
	return "hearthfolk"


func ensure_cartography_sim() -> CartographySim:
	_ensure_built()
	var cult := _current_culture_for_sims()
	if cartography_sim == null:
		var yr := int(_chronicle_ref.call(&"get_year")) if (_chronicle_ref != null and _chronicle_ref.has_method(&"get_year")) else 310
		cartography_sim = CartographySim.new(_world_seed_for_sims(), _current_tick_for_sims(), maxi(1, yr))
		cartography_sim.attach_notice_feed(_notice_feed)
		if codex_model != null:
			cartography_sim.attach_codex(codex_model)
		cartography_sim.sync_from_chronicle(_chronicle_ref, LandOf.told(_valley_session_ref))
	if weather_sim != null:
		cartography_sim.sync_from_weather(weather_sim)
	if not cartography_sim.is_slot_active(player_slot):
		var pid := (0x41 << 56) | (player_slot + 1)
		cartography_sim.join_slot(player_slot, pid, "Surveyor_%d" % player_slot, 180, cult)
		var start_g := _resolve_player_grid_coords()
		cartography_sim.explore_step(player_slot, start_g.x, start_g.y, {"vantage": "valley", "quiet": true})
		var p_name := _last_place_name if _last_place_name != "" else ScreenWords.w("hud.valley_hamlet")
		cartography_sim.place_pin(player_slot, start_g.x, start_g.y, "shelter", ScreenWords.w("hud.camp", {"p_name": p_name}), ScreenWords.w("hud.arrival_beacon"))
	return cartography_sim


func ensure_astronomy_sim() -> AstronomyOmensSim:
	_ensure_built()
	var cult := _current_culture_for_sims()
	var eff_tick := _astro_preview_tick if _astro_preview_tick >= 0 else _current_tick_for_sims()
	var eff_weather := _current_weather_state_for_sims()
	if astronomy_sim == null:
		astronomy_sim = AstronomyOmensSim.new(_world_seed_for_sims(), eff_tick, eff_weather)
		astronomy_sim.attach_notice_feed(_notice_feed)
	else:
		astronomy_sim.set_time(eff_tick, eff_weather)
	if not astronomy_sim.has_slot(player_slot):
		astronomy_sim.register_slot(player_slot, "Astronomer_%d" % player_slot, cult)
	return astronomy_sim


func _sync_atlas_pill_if_changed() -> void:
	var eff_tick := _astro_preview_tick if _astro_preview_tick >= 0 else _current_tick_for_sims()
	var w_st := _current_weather_state_for_sims()
	var g := _resolve_player_grid_coords()
	var sig := "%d|%d|%s|%d,%d" % [player_slot, eff_tick / 60, w_st, g.x, g.y]
	if sig == _last_atlas_pill_sig:
		return
	_last_atlas_pill_sig = sig
	sync_atlas_and_astronomy(false)


func sync_atlas_and_astronomy(refresh_overlay: bool = true) -> void:
	var csim := ensure_cartography_sim()
	ensure_astronomy_sim()
	if weather_sim != null:
		csim.sync_from_weather(weather_sim)
	if _atlas_open and refresh_overlay and atlas_overlay != null and is_instance_valid(atlas_overlay):
		atlas_overlay.set_place_name(_last_place_name)
		atlas_overlay.refresh()
	if show_atlas_pill:
		refresh_atlas_pill()


func refresh_atlas_pill() -> void:
	if atlas_status_pill == null or not is_instance_valid(atlas_status_pill) or _atlas_pill_btn == null:
		return
	var csim := ensure_cartography_sim()
	var asim := ensure_astronomy_sim()
	var sl := csim.get_slot_state(player_slot)
	var eph := asim.get_current_ephemeris()
	var ev: Dictionary = eph.get("events", {}) as Dictionary
	var gx := int(sl.get("pos_x", 32))
	var gz := int(sl.get("pos_z", 32))
	var phase_lbl := String(eph.get("lunar_phase", "full_moon")).replace("_", " ").capitalize()
	var illum_pct := int(eph.get("lunar_illumination_bps", 5000)) / 100
	var weather_lbl := String(eph.get("weather", "clear")).capitalize()
	var is_blood := bool(ev.get("is_blood_moon", false))
	var is_eclipse := bool(ev.get("is_solar_eclipse", false))
	var is_comet := bool(ev.get("is_comet_passage", false))

	# Player-facing words only: the moon and the weather. Grid coordinates stay on the developer console.
	var sky_tag := phase_lbl
	var tint := Color.WHITE
	var ink_col: Color = UiArtT.ink("hud_iron")
	if is_blood:
		sky_tag = ScreenWords.w("hud.blood_moon")
		tint = Color(1.0, 0.55, 0.5, 1.0)
		ink_col = Color(1.0, 0.84, 0.8)
	elif is_eclipse:
		sky_tag = ScreenWords.w("hud.solar_eclipse")
		tint = Color(1.0, 0.86, 0.6, 1.0)
		ink_col = Color(1.0, 0.92, 0.72)
	elif is_comet:
		sky_tag = ScreenWords.w("hud.comet_omen")
		tint = Color(0.7, 0.88, 1.0, 1.0)
		ink_col = Color(0.86, 0.94, 1.0)
	atlas_status_pill.add_theme_stylebox_override(&"panel", _atlas_pill_stylebox(tint))
	_atlas_pill_btn.add_theme_color_override(&"font_color", ink_col)
	_atlas_pill_btn.text = "%s · %s" % [sky_tag, weather_lbl]
	_atlas_pill_btn.tooltip_text = ScreenWords.w("hud.open_the_atlas")


func _ensure_atlas_overlay() -> AtlasCompassOverlay:
	_ensure_built()
	var csim := ensure_cartography_sim()
	var asim := ensure_astronomy_sim()
	if atlas_overlay != null and is_instance_valid(atlas_overlay):
		atlas_overlay.cartography_sim = csim
		atlas_overlay.astronomy_sim = asim
		atlas_overlay.viewer_slot = player_slot
		atlas_overlay.place_name = _last_place_name
		atlas_overlay.apply_skin(_codex_skin_id, _surface_text_scale(), int(_effective_viewport_size().y))
		return atlas_overlay

	var atlas_win := _make_surface_window("AtlasWindow", ScreenWords.w("hud.atlas"), func() -> void: close_atlas())
	_atlas_window = atlas_win
	var atlas_wrap := _make_surface_wrap(atlas_win, "AtlasWrap")
	atlas_overlay = AtlasCompassOverlayT.new(null, null, player_slot, _codex_skin_id)
	atlas_overlay.name = "AtlasCompassOverlay"
	atlas_overlay.rotation = 0.0
	atlas_overlay.close_requested.connect(func() -> void: close_atlas())
	atlas_overlay.survey_requested.connect(func(_sl: int, _gx: int, _gz: int) -> void: survey_area_for_slot())
	atlas_overlay.pin_requested.connect(func(_sl: int, gx: int, gz: int, pt: String, lbl: String) -> void: place_atlas_pin(pt, lbl, gx, gz))
	atlas_wrap.add_child(atlas_overlay)
	# Pins and sky lines are written after the page is laid out: the leaf grows with them, or its foot is cut off.
	var leaf := atlas_overlay.get_node(^"AtlasMargin") as Control
	leaf.minimum_size_changed.connect(func() -> void: _fit_atlas_leaf.call_deferred())
	leaf.resized.connect(func() -> void: _fit_atlas_leaf.call_deferred())
	PadNavT.attach(atlas_win, {"preferred": func() -> Control: return PadNavT.first_focusable(atlas_overlay)})
	# Keep canonical InputMap action catcher last in hud_root so `open_map`/`menu_back` stay authoritative.
	if _atlas_action_catcher != null and is_instance_valid(_atlas_action_catcher):
		hud_root.move_child(_atlas_action_catcher, hud_root.get_child_count() - 1)
	atlas_overlay.cartography_sim = csim
	atlas_overlay.astronomy_sim = asim
	atlas_overlay.place_name = _last_place_name
	atlas_overlay.apply_skin(_codex_skin_id, _surface_text_scale(), int(_effective_viewport_size().y))
	return atlas_overlay


## The atlas's leaf and the page it stands on, as tall as each other. Rows written again are tall for one moment (a
## wrapping line without a width), and a leaf that grew for them does not shrink back by itself.
func _fit_atlas_leaf() -> void:
	if atlas_overlay == null or not is_instance_valid(atlas_overlay) or not atlas_overlay.is_visible_in_tree():
		return
	_fit_surface_wraps()
	var leaf := atlas_overlay.get_node_or_null(^"AtlasMargin") as Control
	if leaf != null:
		var want := leaf.get_combined_minimum_size().max(atlas_overlay.size)
		if leaf.size.y > want.y + 0.5:
			leaf.size = want


func _set_atlas_visible_internal(open_now: bool) -> void:
	_atlas_open = open_now
	if atlas_overlay != null and is_instance_valid(atlas_overlay):
		atlas_overlay.visible = open_now
	if _atlas_window != null and is_instance_valid(_atlas_window):
		_atlas_window.visible = open_now


func _teardown_atlas_overlay() -> void:
	_atlas_open = false
	if atlas_overlay != null and is_instance_valid(atlas_overlay):
		atlas_overlay.teardown()
		if atlas_overlay.get_parent() != null:
			atlas_overlay.get_parent().remove_child(atlas_overlay)
		atlas_overlay.free()
	atlas_overlay = null
	if _atlas_window != null and is_instance_valid(_atlas_window):
		if _atlas_window.get_parent() != null:
			_atlas_window.get_parent().remove_child(_atlas_window)
		_atlas_window.free()
	_atlas_window = null


func open_atlas() -> Dictionary:
	_ensure_built()
	if exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open):
		return {"ok": false, "error": "blocked by active dialogue, pause menu, or photo mode"}
	if exclusive_modals:
		_syncing_modals = true
		if screens_host != null and screens_host.is_open():
			screens_host.close()
		if _dev_console_open:
			_dev_console_open = false
			if dev_console != null:
				dev_console.set_open(false)
		if _codex_open:
			_set_codex_visible_internal(false)
		if _notice_board_open:
			_set_notice_board_visible_internal(false)
		_syncing_modals = false

	var ov := _ensure_atlas_overlay()
	ov.chart_says = chart_says
	ov.set_place_name(_last_place_name)
	ov.refresh()
	if _atlas_window != null and is_instance_valid(_atlas_window):
		_atlas_window.call(&"set_title", ScreenWords.w("hud.atlas"), _last_place_name.strip_edges())
	_set_atlas_visible_internal(true)
	_queue_text_floor_pass()
	play_ui_foley(&"panel_open")
	_sync_console_mouse_mode(true)
	_sync_suppression()
	atlas_toggled.emit(player_slot, true)
	return {
		"ok": true,
		"open": true,
		"survey": ov.get_survey_summary(),
		"celestial": ov.get_celestial_summary(),
	}


func close_atlas() -> Dictionary:
	_ensure_built()
	if not _atlas_open:
		return {"ok": true, "open": false}
	_set_atlas_visible_internal(false)
	play_ui_foley(&"panel_close")
	_sync_console_mouse_mode(false)
	_sync_suppression()
	if show_atlas_pill:
		refresh_atlas_pill()
	atlas_toggled.emit(player_slot, false)
	return {"ok": true, "open": false}


func toggle_atlas() -> Dictionary:
	if _atlas_open:
		return close_atlas()
	return open_atlas()


func survey_area_for_slot(gx_override: int = -1, gz_override: int = -1) -> Dictionary:
	var csim := ensure_cartography_sim()
	var sl_before := csim.get_slot_state(player_slot)
	var before_cells := int(sl_before.get("charted_cells", 0))
	var tx := gx_override if gx_override >= 0 else int(sl_before.get("pos_x", _resolve_player_grid_coords().x))
	var tz := gz_override if gz_override >= 0 else int(sl_before.get("pos_z", _resolve_player_grid_coords().y))
	tx = clampi(tx, 0, CartographySim.GRID_W - 1)
	tz = clampi(tz, 0, CartographySim.GRID_H - 1)

	var res := csim.explore_step(player_slot, tx, tz, {"vantage": "watchtower"})
	if gx_override < 0 and gz_override < 0 and int(res.get("newly_charted", 0)) == 0:
		const SCOUT_DIRS := [
			Vector2i(5, 0), Vector2i(0, -5), Vector2i(-5, 0), Vector2i(0, 5),
			Vector2i(6, -4), Vector2i(-6, -4), Vector2i(-6, 4), Vector2i(6, 4),
		]
		var step_v: Vector2i = SCOUT_DIRS[_atlas_scout_step % SCOUT_DIRS.size()]
		_atlas_scout_step += 1
		tx = clampi(tx + step_v.x, 1, CartographySim.GRID_W - 2)
		tz = clampi(tz + step_v.y, 1, CartographySim.GRID_H - 2)
		res = csim.explore_step(player_slot, tx, tz, {"vantage": "watchtower"})

	var sl_after := csim.get_slot_state(player_slot)
	if _atlas_open and atlas_overlay != null and is_instance_valid(atlas_overlay):
		atlas_overlay.refresh()
	if show_atlas_pill:
		refresh_atlas_pill()
	if show_season_calendar_hud and calendar_season_hud != null and is_instance_valid(calendar_season_hud):
		sync_season_calendar_hud(false, _astro_preview_tick if _astro_preview_tick >= 0 else _current_tick_for_sims())
	return {
		"ok": bool(res.get("ok", false)),
		"player_slot": player_slot,
		"gx": tx,
		"gz": tz,
		"revealed_before": before_cells,
		"revealed_after": int(sl_after.get("charted_cells", 0)),
		"newly_charted": int(res.get("newly_charted", 0)),
		"coverage_bps": int(sl_after.get("coverage_bps", 0)),
		"sight_radius_tenths": int(sl_after.get("last_sight_radius_tenths", 50)),
		"state_hash": csim.state_hash(),
	}


func place_atlas_pin(pin_type: String, label: String, gx_override: int = -1, gz_override: int = -1) -> Dictionary:
	var csim := ensure_cartography_sim()
	var sl := csim.get_slot_state(player_slot)
	var px := gx_override if gx_override >= 0 else int(sl.get("pos_x", 32))
	var pz := gz_override if gz_override >= 0 else int(sl.get("pos_z", 32))
	var res := csim.place_pin(player_slot, clampi(px, 0, CartographySim.GRID_W - 1), clampi(pz, 0, CartographySim.GRID_H - 1), pin_type, label)
	if bool(res.get("ok", false)) and atlas_overlay != null and is_instance_valid(atlas_overlay):
		atlas_overlay.refresh()
	return res


func _register_wave4_console_commands() -> void:
	if dev_console == null:
		return
	dev_console.register_command("survey", "survey [gx gz]", "Survey Fog-of-War cells around player position from vantage.", _cmd_survey)
	dev_console.register_command("sky", "sky [status|blood_moon|eclipse|comet|clear|tides|scan]", "Inspect live AstronomyOmensSim moon, tides, constellations & omens.", _cmd_sky)
	dev_console.register_command("omen", "omen [status|blood_moon|eclipse|comet|clear]", "Inspect or preview celestial omens (alias for `sky`).", _cmd_sky)
	dev_console.register_command("guilds", "guilds [status|charters|enroll <slug>]", "Inspect live CraftGuildSim Chronicle guild charters, hallmarks & tariffs.", _cmd_guilds)
	dev_console.register_command("mercs", "mercs [status|contracts|charter]", "Inspect live MercenaryCompanySim war contracts, morale & payroll.", _cmd_mercs)
	dev_console.register_command("library", "library [status|books|index|print]", "Inspect live LibraryPressSim printed treatises & Index of Forbidden Books.", _cmd_library)
	dev_console.register_command("auctions", "auctions [status|spot|lots|cartels|shock <bps>]", "Inspect live MarketAuctionSim futures spot prices, cartels & estate lots.", _cmd_auctions)
	dev_console.register_command("estate", "estate [status|hearth|weekly]", "Inspect live ManorEstateSim deed, hearth thermal & weekly rent surplus.", _cmd_estate)
	dev_console.register_command("stables", "stables [status|breeds|perks]", "Inspect live StablesFalconrySim champion bloodlines & hawking/charge perks.", _cmd_stables)
	dev_console.register_command("underworld", "underworld [status|syndicates|vaults]", "Inspect live UnderworldHeistSim syndicate heat, coves & vault casing intel.", _cmd_underworld)
	dev_console.register_command("academy", "academy [status|colleges|leys]", "Inspect live ArcaneAcademySim collegium ley-line flux & dead-zone status.", _cmd_academy)
	dev_console.register_command("mining", "mining [status|strata|prospect [ore]]", "Inspect live MiningFoundrySim geological strata, ores & Silver Rush status.", _cmd_mining)
	dev_console.register_command("dynasties", "dynasties [status|houses|laws|succession]", "Inspect live NobleDynastySim royal houses, arms & succession laws.", _cmd_dynasties)
	dev_console.register_command("roads", "roads [status|weights [biome]|corridors]", "Inspect live RoadEncounterDirector biome/weather encounter table weights.", _cmd_roads)


func _ensure_guilds_for_console() -> CraftGuildSim:
	if craft_guild_sim == null:
		craft_guild_sim = CraftGuildSim.new(_world_seed_for_sims(), _current_tick_for_sims(), 310)
		craft_guild_sim.attach_notice_feed(_notice_feed)
		craft_guild_sim.anchor_guilds_to_chronicle(_chronicle_ref)
	if not craft_guild_sim.is_slot_active(player_slot):
		craft_guild_sim.join_slot(player_slot, (0x42 << 56) | (player_slot + 1), "Craftsman_%d" % player_slot, 600, _current_culture_for_sims())
	return craft_guild_sim


func _ensure_mercs_for_console() -> MercenaryCompanySim:
	if mercenary_sim == null:
		mercenary_sim = MercenaryCompanySim.new(_world_seed_for_sims(), _current_tick_for_sims())
		mercenary_sim.attach_subsystems(_notice_feed, weather_sim)
		mercenary_sim.sync_from_chronicle(_chronicle_ref)
	if not mercenary_sim.is_slot_active(player_slot):
		mercenary_sim.join_slot(player_slot, (0x43 << 56) | (player_slot + 1), "Captain_%d" % player_slot, 3600)
	if mercenary_sim.list_companies_for_slot(player_slot).is_empty():
		mercenary_sim.charter_company(player_slot, {
			"company_name": ScreenWords.w("hud.iron_vale_free_company"),
			"culture_id": _current_culture_for_sims(),
			"pikemen": 12,
			"crossbowmen": 8,
			"heavy_lancers": 4,
			"sappers": 4,
		})
	return mercenary_sim


func _ensure_library_for_console() -> LibraryPressSim:
	if library_sim == null:
		library_sim = LibraryPressSim.new(_world_seed_for_sims(), _current_tick_for_sims(), 310)
		library_sim.attach_notice_feed(_notice_feed)
		if codex_model != null:
			library_sim.attach_codex_model(codex_model)
		var rel_ref: ReligionMythsSim = post_m14.religion if post_m14 != null else null
		library_sim.sync_from_chronicle(_chronicle_ref, rel_ref)
	if not library_sim.has_slot(player_slot):
		var sids := library_sim.settlements.keys()
		sids.sort()
		var hsid := int(sids[0]) if not sids.is_empty() else 1
		library_sim.register_slot(player_slot, "Scholar_%d" % player_slot, ScreenWords.w("hud.chronicler"), _current_culture_for_sims(), 5000, (0x44 << 56) | (player_slot + 1), hsid)
	if library_sim.list_books().is_empty():
		var comp := library_sim.compose_treatise(player_slot, "chronicle_history", ScreenWords.w("hud.annals_of_the_living_valley"))
		if bool(comp.get("ok", false)):
			library_sim.print_edition(player_slot, int(comp.get("book_id", 0)), 120)
		var pam := library_sim.compose_treatise(player_slot, "satirical_pamphlet", ScreenWords.w("hud.broadsheet_of_the_unlicensed"))
		if bool(pam.get("ok", false)):
			library_sim.ban_pamphlet(player_slot, int(pam.get("book_id", 0)), ScreenWords.w("hud.seditious_guild_lampoon"))
	return library_sim


func _ensure_auctions_for_console() -> MarketAuctionSim:
	if auction_sim == null:
		auction_sim = MarketAuctionSim.new(_world_seed_for_sims(), _current_tick_for_sims(), 314)
		auction_sim.attach_notice_feed(_notice_feed)
		if weather_sim != null:
			auction_sim.attach_weather_sim(weather_sim)
		if caravan_sim != null:
			auction_sim.attach_caravan_sim(caravan_sim)
		auction_sim.sync_from_chronicle(_chronicle_ref)
	if not auction_sim.is_slot_active(player_slot):
		var sids := auction_sim.list_settlement_ids()
		var hsid := sids[0] if not sids.is_empty() else 1
		auction_sim.join_slot(player_slot, (0x45 << 56) | (player_slot + 1), "Factor_%d" % player_slot, hsid, 1800, _current_culture_for_sims())
	if auction_sim.list_lot_ids().is_empty():
		var sids := auction_sim.list_settlement_ids()
		var hsid := sids[0] if not sids.is_empty() else 1
		var auc := auction_sim.open_estate_auction(hsid, ScreenWords.w("hud.valley_autumn_estate_sale"), 3)
		if bool(auc.get("ok", false)):
			auction_sim.list_estate_curated_lot(int(auc.get("auction_id", 0)), {
				"title": ScreenWords.w("hud.gilded_chronicle_astrolabe"),
				"item_kind": "heirloom",
				"reserve_cp": 240,
				"appraisal_cp": 380,
				"mode": "english",
			})
	return auction_sim


func _ensure_estate_for_console() -> ManorEstateSim:
	if estate_sim == null:
		estate_sim = ManorEstateSim.new(_world_seed_for_sims(), _current_tick_for_sims(), 312)
		estate_sim.attach_notice_feed(_notice_feed)
		estate_sim.bind_chronicle(_chronicle_ref)
	if not estate_sim.is_slot_active(player_slot):
		estate_sim.join_slot(player_slot, (0x46 << 56) | (player_slot + 1), "Freeholder_%d" % player_slot, 2400, _current_culture_for_sims())
	var my_estates: Array = (estate_sim.get_slot_state(player_slot).get("owned_estate_ids", []) as Array)
	if my_estates.is_empty():
		var p_name := _last_place_name if _last_place_name != "" else ScreenWords.w("hud.belorgard")
		var deed := estate_sim.purchase_deed(player_slot, "rustic_cottage", 0, ScreenWords.w("hud.hearthstead", {"p_name": p_name}))
		if bool(deed.get("ok", false)):
			var eid := int(deed.get("estate_id", 0))
			estate_sim.stoke_hearth(player_slot, eid, 6)
			estate_sim.set_hearth_lit(player_slot, eid, true)
	return estate_sim


func _ensure_stables_for_console() -> StablesFalconrySim:
	if stables_sim == null:
		stables_sim = StablesFalconrySim.new(_world_seed_for_sims(), _current_tick_for_sims(), 310)
		stables_sim.attach_subsystems(_notice_feed, null, null, fauna_sim, weather_sim)
		stables_sim.sync_from_chronicle(_chronicle_ref)
	if not stables_sim.has_slot(player_slot):
		stables_sim.register_slot(player_slot, "Master_%d" % player_slot, ScreenWords.w("hud.valley_stud"), _current_culture_for_sims(), 4200, (0x47 << 56) | (player_slot + 1))
	if stables_sim.list_companions_for_slot(player_slot).is_empty():
		stables_sim.acquire_foundation_companion(player_slot, "destrier", "male", ScreenWords.w("hud.vanguard_grey"))
		stables_sim.acquire_foundation_companion(player_slot, "gyrfalcon", "female", ScreenWords.w("hud.frostwing"))
	return stables_sim


func _ensure_underworld_for_console() -> UnderworldHeistSim:
	var asim := ensure_astronomy_sim()
	if underworld_sim == null:
		underworld_sim = UnderworldHeistSim.new(_world_seed_for_sims(), asim.current_tick, 310)
		underworld_sim.attach_notice_feed(_notice_feed)
		underworld_sim.attach_astronomy_sim(asim)
		if weather_sim != null:
			underworld_sim.attach_weather_sim(weather_sim)
		underworld_sim.sync_from_chronicle(_chronicle_ref)
	else:
		underworld_sim.set_tick(asim.current_tick)
	if not underworld_sim.has_slot(player_slot):
		underworld_sim.join_slot(player_slot, (0x48 << 56) | (player_slot + 1), "Shadow_%d" % player_slot, 1200, 62, 60)
	return underworld_sim


func _ensure_academy_for_console() -> ArcaneAcademySim:
	var asim := ensure_astronomy_sim()
	if academy_sim == null:
		academy_sim = ArcaneAcademySim.new(_world_seed_for_sims(), asim.current_tick, 310)
		academy_sim.attach_notice_feed(_notice_feed)
		academy_sim.attach_astronomy_sim(asim)
		if weather_sim != null:
			academy_sim.attach_weather_sim(weather_sim)
		var rel_ref: ReligionMythsSim = post_m14.religion if post_m14 != null else null
		academy_sim.sync_from_chronicle(_chronicle_ref, rel_ref)
	if not academy_sim.has_slot(player_slot):
		academy_sim.register_slot(player_slot, "Magister_%d" % player_slot, "order_brass_orrery", 2400, (0x49 << 56) | (player_slot + 1))
	return academy_sim


func _ensure_mining_for_console() -> MiningFoundrySim:
	if mining_sim == null:
		mining_sim = MiningFoundrySim.new(_world_seed_for_sims(), _current_tick_for_sims(), 314)
		mining_sim.attach_notice_feed(_notice_feed)
		mining_sim.bind_chronicle(_chronicle_ref)
	if not mining_sim.is_slot_active(player_slot):
		mining_sim.join_slot(player_slot, (0x4A << 56) | (player_slot + 1), "Assayer_%d" % player_slot, 2500, "forgefolk")
	return mining_sim


func _ensure_dynasties_for_console() -> NobleDynastySim:
	if dynasty_sim == null:
		dynasty_sim = NobleDynastySim.new(_world_seed_for_sims(), _current_tick_for_sims(), 312)
		dynasty_sim.attach_notice_feed(_notice_feed)
		dynasty_sim.sync_from_chronicle(_chronicle_ref)
	if not dynasty_sim.is_slot_active(player_slot):
		dynasty_sim.join_slot(player_slot, (0x4B << 56) | (player_slot + 1), "Herald_%d" % player_slot, 5000, "imperial")
	return dynasty_sim


func _ensure_roads_for_console() -> RoadEncounterDirector:
	var asim := ensure_astronomy_sim()
	var csim := ensure_cartography_sim()
	if road_director == null:
		road_director = RoadEncounterDirector.new(_world_seed_for_sims(), asim.current_tick, 310, true)
		road_director.attach_subsystems(weather_sim, asim, mercenary_sim, caravan_sim, fauna_sim, null, csim)
		road_director.land_of = LandOf.told(_valley_session_ref).get("land_of", Callable())
		road_director.sync_from_chronicle(_chronicle_ref)
	if not road_director.is_slot_active(player_slot):
		road_director.join_slot(player_slot, (0x4C << 56) | (player_slot + 1), "Wayfarer_%d" % player_slot, 600)
	return road_director


func _cmd_survey(args: Array[String], _c: DevConsole) -> Dictionary:
	var gx := -1
	var gz := -1
	if args.size() >= 2 and args[0].is_valid_int() and args[1].is_valid_int():
		gx = args[0].to_int()
		gz = args[1].to_int()
	var res := survey_area_for_slot(gx, gz)
	if not bool(res.get("ok", false)):
		return res
	return {
		"ok": true,
		"lines": [
			"Cartography Survey [slot %d]: Grid (%d, %d) | +%d newly charted -> %d / %d (%.1f%%) | Sight=%.1f tiles" % [
				player_slot, int(res["gx"]), int(res["gz"]), int(res["newly_charted"]),
				int(res["revealed_after"]), CartographySim.TOTAL_CELLS, float(int(res["coverage_bps"])) / 100.0,
				float(int(res["sight_radius_tenths"])) / 10.0,
			],
		],
		"data": res,
	}


func _cmd_sky(args: Array[String], _c: DevConsole) -> Dictionary:
	var asim := ensure_astronomy_sim()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if sub == "clear":
		_astro_preview_tick = -1
		asim.set_time(_current_tick_for_sims(), _current_weather_state_for_sims())
	elif sub in ["blood_moon", "eclipse", "comet"]:
		var start_d := maxi(0, _current_tick_for_sims() / AstronomyOmensSim.TICKS_PER_DAY)
		var scan := asim.scan_celestial_events(start_d, 1440)
		var bucket_key := "blood_moons" if sub == "blood_moon" else ("solar_eclipses" if sub == "eclipse" else "comets")
		var arr: Array = scan.get(bucket_key, []) as Array
		if arr.is_empty():
			return {"ok": false, "error": "no %s found in 4-year ephemeris scan" % sub}
		var first_ev: Dictionary = arr[0] as Dictionary
		var target_day := int(first_ev.get("total_days", start_d))
		var hour_of_day := 12 if sub == "eclipse" else 22
		_astro_preview_tick = target_day * AstronomyOmensSim.TICKS_PER_DAY + hour_of_day * AstronomyOmensSim.TICKS_PER_HOUR
		asim.set_time(_astro_preview_tick, _current_weather_state_for_sims())
	elif not (sub in ["status", "tides", "scan"]):
		return {"ok": false, "error": "usage: sky [status|blood_moon|eclipse|comet|clear|tides|scan]"}

	if _atlas_open and atlas_overlay != null and is_instance_valid(atlas_overlay):
		atlas_overlay.refresh()
	if show_atlas_pill:
		refresh_atlas_pill()
	if show_season_calendar_hud and calendar_season_hud != null and is_instance_valid(calendar_season_hud):
		sync_season_calendar_hud(false, _astro_preview_tick if _astro_preview_tick >= 0 else _current_tick_for_sims())

	var eph := asim.get_current_ephemeris()
	var ev: Dictionary = eph.get("events", {}) as Dictionary
	var tide: Dictionary = eph.get("tide", {}) as Dictionary
	var z_ids: Array = eph.get("zenith_constellations", []) as Array
	var cult := _current_culture_for_sims()
	var z_names: Array[String] = []
	for zid_v in z_ids:
		z_names.append(asim.get_constellation_cultural_name(String(zid_v), cult))
	var primary_omen := String(ev.get("primary_omen", ""))
	if primary_omen == "":
		primary_omen = "clear_heavens"
	var sh := asim.state_hash()
	var lines: Array[String] = [
		"Astronomy & Celestial Omens [slot %d]: Moon=%s (%d%%, Day %d/28) | Omen=%s | Sky=%s" % [
			player_slot, String(eph.get("lunar_phase", "")), int(eph.get("lunar_illumination_bps", 0)) / 100,
			int(eph.get("lunar_day", 0)) + 1, primary_omen, String(eph.get("weather", "clear")),
		],
		"  Tide: %s (%.2fm, range %.2f..%.2fm) | Sea Cave=%s | Shoal Bar=%s | Zenith: %s" % [
			String(eph.get("tide_regime", "")), float(int(eph.get("tide_level_mm", 1500))) / 1000.0,
			float(int(tide.get("daily_low_mm", 900))) / 1000.0, float(int(tide.get("daily_high_mm", 2100))) / 1000.0,
			"OPEN" if bool(tide.get("sea_cave_accessible", false)) else "flooded",
			"PASSABLE" if bool(tide.get("shallow_bar_passable", false)) else "low",
			", ".join(z_names) if not z_names.is_empty() else "Circumpolar Crown",
		],
	]
	if sub == "scan":
		var sc := asim.scan_celestial_events(int(eph.get("total_days", 0)), 720)
		lines.append("  2-Year Forecast: %d Blood Moons | %d Solar Eclipses | %d Comet Passages" % [
			(sc.get("blood_moons", []) as Array).size(),
			(sc.get("solar_eclipses", []) as Array).size(),
			(sc.get("comets", []) as Array).size(),
		])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"ephemeris": eph,
			"lunar_phase": String(eph.get("lunar_phase", "")),
			"tide_regime": String(eph.get("tide_regime", "")),
			"primary_omen": primary_omen,
			"zenith_constellations": z_names,
			"is_blood_moon": bool(ev.get("is_blood_moon", false)),
			"is_solar_eclipse": bool(ev.get("is_solar_eclipse", false)),
			"state_hash": sh,
		},
	}


func _cmd_guilds(args: Array[String], _c: DevConsole) -> Dictionary:
	var gsim := _ensure_guilds_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if sub == "enroll" and args.size() >= 2:
		var slug := args[1].strip_edges().to_lower()
		var gid := gsim.get_guild_id_by_slug(slug)
		if gid == 0:
			return {"ok": false, "error": "unknown guild slug '%s'" % slug}
		var er := gsim.enroll_apprentice(player_slot, gid)
		if not bool(er.get("ok", false)):
			return er
		return {
			"ok": true,
			"lines": ["Craft Guilds [slot %d]: Enrolled as Apprentice in '%s'" % [player_slot, slug]],
			"data": er,
		}
	if not (sub in ["status", "charters"]):
		return {"ok": false, "error": "usage: guilds [status|charters|enroll <slug>]"}

	var gids := gsim.list_guild_ids()
	var sh := gsim.state_hash()
	var lines: Array[String] = [
		"Craft Guilds [slot %d]: %d Chronicle guilds | %d hallmarks | %d charters | hash=%s" % [
			player_slot, gids.size(), gsim.hallmarked_works.size(), gsim.charters.size(), sh.substr(0, 12),
		],
	]
	var summaries: Array[Dictionary] = []
	for gid: int in gids:
		var g := gsim.get_guild(gid)
		summaries.append({
			"slug": String(g.get("slug", "")),
			"name": String(g.get("name", "")),
			"hallmark_prefix": String(g.get("hallmark_prefix", "")),
			"tariff_fine_cp": int(g.get("tariff_fine_cp", 0)),
			"settlement_name": String(g.get("settlement_name", "")),
		})
		lines.append("  [%s] %s @ %s | good=%s | dues=%d cp | tariff=%d cp" % [
			String(g.get("hallmark_prefix", "")), String(g.get("name", "")),
			String(g.get("settlement_name", "Hamlet")), String(g.get("base_good_label", "")),
			int(g.get("weekly_dues_cp", 0)), int(g.get("tariff_fine_cp", 0)),
		])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"guild_count": gids.size(),
			"charter_count": gsim.charters.size(),
			"guilds": summaries,
			"state_hash": sh,
		},
	}


func _cmd_mercs(args: Array[String], _c: DevConsole) -> Dictionary:
	var msim := _ensure_mercs_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "contracts", "charter"]):
		return {"ok": false, "error": "usage: mercs [status|contracts|charter]"}
	var comps := msim.list_companies_for_slot(player_slot)
	var contracts := msim.list_contracts()
	var sh := msim.state_hash()
	var lines: Array[String] = [
		"Mercenary Companies [slot %d]: %d chartered companies | %d Chronicle war contracts | hash=%s" % [
			player_slot, comps.size(), contracts.size(), sh.substr(0, 12),
		],
	]
	for c: Dictionary in comps.slice(0, 2):
		lines.append("  Company '%s': headcount=%d | morale=%d%% | rations=%d | daily_wage=%d cp" % [
			String(c.get("company_name", "")), int(c.get("headcount", 0)),
			int(c.get("morale_bp", 0)) / 100, int(c.get("rations", 0)), int(c.get("daily_wage_cp", 0)),
		])
	for ct: Dictionary in contracts.slice(0, 3):
		lines.append("  Contract [%s]: %s | pay=%d cp/wk | status=%s" % [
			String(ct.get("contract_type", "")), String(ct.get("title", "")),
			int(ct.get("weekly_pay_cp", 0)), String(ct.get("status", "")),
		])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"company_count": comps.size(),
			"contract_count": contracts.size(),
			"companies": comps,
			"state_hash": sh,
		},
	}


func _cmd_library(args: Array[String], _c: DevConsole) -> Dictionary:
	var lsim := _ensure_library_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if sub == "print":
		var books_p := lsim.list_books()
		if books_p.is_empty():
			return {"ok": false, "error": "no manuscript available to print"}
		var bid := int((books_p[0] as Dictionary).get("book_id", 0))
		var pr := lsim.print_edition(player_slot, bid, 100)
		return {"ok": bool(pr.get("ok", false)), "lines": ["Library Press: Printed 100 copies of treatise #%d" % bid], "data": pr}
	if not (sub in ["status", "books", "index"]):
		return {"ok": false, "error": "usage: library [status|books|index|print]"}
	var books := lsim.list_books()
	var eds := lsim.list_editions()
	var forb := lsim.list_forbidden_books()
	var sh := lsim.state_hash()
	var lines: Array[String] = [
		"Libraries & Printing Press [slot %d]: %d treatises | %d print editions | %d Index of Forbidden Books | hash=%s" % [
			player_slot, books.size(), eds.size(), forb.size(), sh.substr(0, 12),
		],
	]
	for b: Dictionary in books.slice(0, 3):
		lines.append("  Treatise: \"%s\" (%s) | forbidden=%s" % [
			String(b.get("title", "")), String(b.get("genre", "")),
			"BANNED" if bool(b.get("forbidden", false)) else "licensed",
		])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"book_count": books.size(),
			"edition_count": eds.size(),
			"forbidden_count": forb.size(),
			"state_hash": sh,
		},
	}


func _cmd_auctions(args: Array[String], _c: DevConsole) -> Dictionary:
	var asim := _ensure_auctions_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	var sids := asim.list_settlement_ids()
	var hsid := sids[0] if not sids.is_empty() else 1
	if sub == "shock" and args.size() >= 2 and args[1].is_valid_int():
		var sr := asim.apply_harvest_or_supply_shock(hsid, args[1].to_int(), "grain")
		return {"ok": bool(sr.get("ok", false)), "lines": ["Market Auctions: Applied supply shock %d bps on grain" % args[1].to_int()], "data": sr}
	if not (sub in ["status", "spot", "lots", "cartels"]):
		return {"ok": false, "error": "usage: auctions [status|spot|lots|cartels|shock <delta_bps>]"}

	var spot_parts: Array[String] = []
	var spot_map: Dictionary = {}
	for comm: String in MarketAuctionSim.COMMODITY_ORDER:
		var q := asim.get_spot_quote(hsid, comm)
		var cp := int(q.get("spot_cp", 0))
		spot_map[comm] = cp
		spot_parts.append("%s=%dcp" % [comm, cp])
	var lot_ids := asim.list_lot_ids()
	var cartel_ids := asim.list_cartel_ids()
	var sh := asim.state_hash()
	var lines: Array[String] = [
		"Market Auctions & Futures [slot %d]: %d lots | %d cartels | %d settlements | hash=%s" % [
			player_slot, lot_ids.size(), cartel_ids.size(), sids.size(), sh.substr(0, 12),
		],
		"  Spot Futures Quotes: %s" % " | ".join(spot_parts),
	]
	if not lot_ids.is_empty():
		var lot := asim.get_lot(lot_ids[0])
		lines.append("  Active Lot: '%s' (%s) | reserve=%d cp | status=%s" % [
			String(lot.get("title", "")), String(lot.get("mode", "english")),
			int(lot.get("reserve_cp", 0)), String(lot.get("status", "")),
		])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"lot_count": lot_ids.size(),
			"cartel_count": cartel_ids.size(),
			"spot_quotes": spot_map,
			"state_hash": sh,
		},
	}


func _cmd_estate(args: Array[String], _c: DevConsole) -> Dictionary:
	var esim := _ensure_estate_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "hearth", "weekly"]):
		return {"ok": false, "error": "usage: estate [status|hearth|weekly]"}
	var eids := esim.list_estate_ids()
	var sh := esim.state_hash()
	if eids.is_empty():
		return {"ok": false, "error": "no manor estates registered"}
	var est := esim.get_estate(eids[0])
	var amb_dc := int(weather_sim.get_snapshot().get("temperature_dc", 120)) if weather_sim != null else 120
	var w_st := _current_weather_state_for_sims()
	var indoor_dc := esim.compute_indoor_temp_dc(est, amb_dc, w_st)
	var weekly_res := {}
	if sub == "weekly":
		weekly_res = esim.tick_weekly(eids[0], weather_sim)
		est = esim.get_estate(eids[0])
		sh = esim.state_hash()
	var net_cp := int(weekly_res.get("net_surplus_cp", int(est.get("weekly_rent_base_cp", 40)) - int(est.get("weekly_upkeep_cp", 18))))
	var lines: Array[String] = [
		"Manor Estates [slot %d]: '%s' (%s) | Deeds=%d | Hearth=%s (%.1f°C indoors vs %.1f°C %s)" % [
			player_slot, String(est.get("name", "Estate")), String(est.get("tier_id", "rustic_cottage")),
			eids.size(), "LIT" if bool(est.get("hearth_lit", false)) else "cold",
			float(indoor_dc) / 10.0, float(amb_dc) / 10.0, w_st,
		],
		"  Weekly Net Surplus=%+d cp | Fuel=%d | Integrity=%d%% | hash=%s" % [
			net_cp, int(est.get("firewood_stock", 0)), int(est.get("structural_integrity_bp", 10000)) / 100,
			sh.substr(0, 12),
		],
	]
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"estate_count": eids.size(),
			"estate_name": String(est.get("name", "")),
			"tier_id": String(est.get("tier_id", "")),
			"indoor_temp_dc": indoor_dc,
			"ambient_temp_dc": amb_dc,
			"net_surplus_cp": net_cp,
			"state_hash": sh,
		},
	}


func _cmd_stables(args: Array[String], _c: DevConsole) -> Dictionary:
	var ssim := _ensure_stables_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "breeds", "perks"]):
		return {"ok": false, "error": "usage: stables [status|breeds|perks]"}
	var comps := ssim.list_companions_for_slot(player_slot)
	var sh := ssim.state_hash()
	var lines: Array[String] = [
		"Stables & Falconry [slot %d]: %d bloodline species | %d active companions | %d stud estates | hash=%s" % [
			player_slot, StablesFalconrySim.VALID_SPECIES.size(), comps.size(),
			ssim.stud_estates.size(), sh.substr(0, 12),
		],
	]
	var perks_out: Array[Dictionary] = []
	for c: Dictionary in comps.slice(0, 3):
		var pk := StablesFalconrySim.compute_companion_perks(c)
		perks_out.append(pk)
		lines.append("  %s (%s, %s): mean_trait=%d%% | bond=%d%% | charge_bonus=%d bp | hawk_spot=%d bp" % [
			String(c.get("name", "")), String(c.get("species", "")), String(c.get("coat_phenotype", "")),
			StablesFalconrySim.companion_mean_trait_bp(c) / 100, int(c.get("bond_bp", 0)) / 100,
			int(pk.get("lance_charge_bonus_bp", 0)), int(pk.get("hawking_scout_bonus_bp", 0)),
		])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"species_count": StablesFalconrySim.VALID_SPECIES.size(),
			"companion_count": comps.size(),
			"perks": perks_out,
			"state_hash": sh,
		},
	}


func _cmd_underworld(args: Array[String], _c: DevConsole) -> Dictionary:
	var usim := _ensure_underworld_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "syndicates", "vaults"]):
		return {"ok": false, "error": "usage: underworld [status|syndicates|vaults]"}
	var syns := usim.list_syndicates()
	var vids := usim.list_vault_ids()
	var cids := usim.list_cove_ids()
	var sl := usim.get_slot_state(player_slot)
	var env_eval := usim.evaluate_heist_environment(player_slot, vids[0]) if not vids.is_empty() else {}
	var sh := usim.state_hash()
	var lines: Array[String] = [
		"Underworld & Heists [slot %d]: %d syndicates | %d vaults | %d smuggler coves | heat=%d%% | hash=%s" % [
			player_slot, syns.size(), vids.size(), cids.size(), int(sl.get("watch_heat_bp", 0)) / 100, sh.substr(0, 12),
		],
	]
	if not vids.is_empty():
		var v0 := usim.get_vault(vids[0])
		lines.append("  Casing Target: '%s' (Lock Grade %d) | Sky=%s | Stealth Shadow Bonus=+%d bp" % [
			String(v0.get("name", "Vault")), int(v0.get("lock_grade", 2)),
			String(env_eval.get("lunar_phase", "night")), int(env_eval.get("stealth_shadow_bonus_bps", 0)),
		])
	for s: Dictionary in syns:
		lines.append("  Syndicate: %s | cant='%s' | fence_cut=%d%%" % [
			String(s.get("name", "")), String(s.get("cant_mark", "")), int(s.get("base_fence_cut_bp", 0)) / 100,
		])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"syndicate_count": syns.size(),
			"vault_count": vids.size(),
			"cove_count": cids.size(),
			"watch_heat_bp": int(sl.get("watch_heat_bp", 0)),
			"casing_intel": env_eval,
			"state_hash": sh,
		},
	}


func _cmd_academy(args: Array[String], _c: DevConsole) -> Dictionary:
	var acsim := _ensure_academy_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "colleges", "leys"]):
		return {"ok": false, "error": "usage: academy [status|colleges|leys]"}
	var cols := acsim.list_colleges()
	var leys := acsim.list_ley_nodes()
	var res := acsim.compute_celestial_resonance()
	var dead_cnt := 0
	for l: Dictionary in leys:
		if bool(l.get("dead_zone", false)):
			dead_cnt += 1
	var sh := acsim.state_hash()
	var lines: Array[String] = [
		"Arcane Academy [slot %d]: %d collegium colleges | %d ley-line nodes (%d dead-zones) | hash=%s" % [
			player_slot, cols.size(), leys.size(), dead_cnt, sh.substr(0, 12),
		],
		"  Celestial Resonance: potency=+%d bp | backlash=+%d bp | moon=%s" % [
			int(res.get("potency_bonus_bps", 0)), int(res.get("backlash_bonus_bps", 0)),
			String(res.get("lunar_phase", "clear")),
		],
	]
	for l: Dictionary in leys.slice(0, 3):
		lines.append("  Ley Node @ %s: flux=%d%% | state=%s" % [
			String(l.get("settlement_name", "Seat")), int(l.get("flux_bps", 0)) / 100,
			"DEAD-ZONE" if bool(l.get("dead_zone", false)) else "flowing",
		])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"college_count": cols.size(),
			"ley_node_count": leys.size(),
			"dead_zone_count": dead_cnt,
			"resonance": res,
			"state_hash": sh,
		},
	}


func _cmd_mining(args: Array[String], _c: DevConsole) -> Dictionary:
	var msim := _ensure_mining_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "strata", "prospect"]):
		return {"ok": false, "error": "usage: mining [status|strata|prospect [ore]]"}
	var ore_id := args[1].strip_edges().to_lower() if (sub == "prospect" and args.size() >= 2) else "silver_galena"
	if not (ore_id in MiningFoundrySim.ORE_ORDER):
		ore_id = "silver_galena"
	var prospect := msim.survey_ore_prospect(0, "deep_seam", ore_id)
	var silver_rush_ready := int(prospect.get("purity_bp", 0)) >= MiningFoundrySim.SILVER_RUSH_MIN_PURITY_BP and ore_id == "silver_galena"
	var sh := msim.state_hash()
	var lines: Array[String] = [
		"Mining & Foundry [slot %d]: %d geological strata x %d ore seams | claims=%d | bullion=%d | hash=%s" % [
			player_slot, MiningFoundrySim.STRATA_ORDER.size(), MiningFoundrySim.ORE_ORDER.size(),
			msim.list_claim_ids().size(), msim.bullion_ledger.size(), sh.substr(0, 12),
		],
		"  Assay Survey (%s @ Deep Seam 160m): purity=%d%% | reserve=%d tons | Silver Rush=%s" % [
			ore_id, int(prospect.get("purity_bp", 0)) / 100, int(prospect.get("reserve_tons", 0)),
			"ELIGIBLE (+65%% boom)" if silver_rush_ready else "dormant",
		],
	]
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"strata_count": MiningFoundrySim.STRATA_ORDER.size(),
			"ore_count": MiningFoundrySim.ORE_ORDER.size(),
			"prospect": prospect,
			"silver_rush_eligible": silver_rush_ready,
			"state_hash": sh,
		},
	}


func _cmd_dynasties(args: Array[String], _c: DevConsole) -> Dictionary:
	var dsim := _ensure_dynasties_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "houses", "laws", "succession"]):
		return {"ok": false, "error": "usage: dynasties [status|houses|laws|succession]"}
	var rids := dsim.list_realm_ids()
	var hids := dsim.list_house_ids()
	var nids := dsim.list_noble_ids()
	var succ := dsim.evaluate_succession(rids[0]) if not rids.is_empty() else {}
	var sh := dsim.state_hash()
	var lines: Array[String] = [
		"Noble Dynasties [slot %d]: %d realms | %d royal houses | %d nobles | %d succession laws | hash=%s" % [
			player_slot, rids.size(), hids.size(), nids.size(), NobleDynastySim.VALID_SUCCESSION_LAWS.size(), sh.substr(0, 12),
		],
	]
	if not rids.is_empty():
		var r0 := dsim.get_realm(rids[0])
		lines.append("  Realm '%s': law=%s | heir_id=%d | contested=%s" % [
			String(r0.get("name", "Realm")), String(r0.get("succession_law", "agnatic_primogeniture")),
			int(succ.get("heir_id", 0)), "YES" if bool(succ.get("contested", false)) else "secure",
		])
	for hid: int in hids.slice(0, 3):
		var h := dsim.get_house(hid)
		var arms: Dictionary = h.get("arms", {}) as Dictionary
		lines.append("  House %s: \"%s\"" % [String(h.get("name", "")), String(arms.get("blazon", "Quarterly arms"))])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"realm_count": rids.size(),
			"house_count": hids.size(),
			"noble_count": nids.size(),
			"law_count": NobleDynastySim.VALID_SUCCESSION_LAWS.size(),
			"succession": succ,
			"state_hash": sh,
		},
	}


func _cmd_roads(args: Array[String], _c: DevConsole) -> Dictionary:
	var rdir := _ensure_roads_for_console()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "weights", "corridors"]):
		return {"ok": false, "error": "usage: roads [status|weights [biome]|corridors]"}
	var corrs := rdir.list_corridors()
	var ckey := String((corrs[0] as Dictionary).get("corridor_key", "")) if not corrs.is_empty() else ""
	var biome_arg := args[1].strip_edges().to_lower() if (sub == "weights" and args.size() >= 2) else _active_biome_id
	var wt := rdir.compute_encounter_weights(ckey, biome_arg)
	var weights: Dictionary = wt.get("weights_bp", wt.get("raw_weights", {})) as Dictionary
	var sh := rdir.state_hash()
	var w_parts: Array[String] = []
	for aid: String in RoadEncounterDirector.ARCHETYPE_ORDER:
		w_parts.append("%s=%d" % [aid.get_slice("_", 0), int(weights.get(aid, 0))])
	var lines: Array[String] = [
		"Road Encounter Director [slot %d]: %d archetypes | %d biomes | %d corridors | biome=%s weather=%s" % [
			player_slot, RoadEncounterDirector.ARCHETYPE_ORDER.size(), rdir.biome_order.size(),
			corrs.size(), String(wt.get("biome_id", biome_arg)), String(wt.get("weather_state", _current_weather_state_for_sims())),
		],
		"  Weights: %s | hash=%s" % [" ".join(w_parts), sh.substr(0, 12)],
	]
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"archetype_count": RoadEncounterDirector.ARCHETYPE_ORDER.size(),
			"biome_count": rdir.biome_order.size(),
			"corridor_count": corrs.size(),
			"biome_id": String(wt.get("biome_id", biome_arg)),
			"weights": weights,
			"state_hash": sh,
		},
	}


# ------------------------------------------------------------------------------
# Wave 5 Live Integration: CalendarSeasonHud (G-48), ConfigOverrideValidator
# (Gap #10), 146/146 SoundBank/WorldAudioBridge UI Foley & 70 Live Subsystems
# ------------------------------------------------------------------------------

const _WAVE5_PILLAR_DEFS: Array[Dictionary] = [  # l10n: ok (the developers' console names its commands with these)
	# Craftworks & Arts (14)
	{"id": "horology", "title": "Horology & Bellfounding", "domain": "craftworks", "chapter": "craftworks", "sim_class": "HorologyBellSim", "script": "res://crafting/horology/horology_bell_sim.gd"},
	{"id": "armoury", "title": "Royal Armoury & Plate", "domain": "craftworks", "chapter": "craftworks", "sim_class": "RoyalArmourySim", "script": "res://crafting/armoury/royal_armoury_sim.gd"},
	{"id": "ceramics", "title": "Ceramics & Majolica", "domain": "craftworks", "chapter": "craftworks", "sim_class": "CeramicsMajolicaSim", "script": "res://crafting/ceramics/ceramics_majolica_sim.gd"},
	{"id": "papermill", "title": "Papermills & Vellum", "domain": "craftworks", "chapter": "craftworks", "sim_class": "PapermillVellumSim", "script": "res://crafting/papermills/papermill_vellum_sim.gd"},
	{"id": "luthiers", "title": "Luthiers & Pipe Organs", "domain": "craftworks", "chapter": "craftworks", "sim_class": "LuthierOrganSim", "script": "res://crafting/luthiers/luthier_organ_sim.gd"},
	{"id": "optics", "title": "Optics & Lighthouses", "domain": "craftworks", "chapter": "craftworks", "sim_class": "OpticsLensSim", "script": "res://crafting/optics/optics_sim.gd"},
	{"id": "tannery", "title": "Tannery & Saddlery", "domain": "craftworks", "chapter": "craftworks", "sim_class": "TannerySaddlerySim", "script": "res://crafting/tannery/tannery_saddlery_sim.gd"},
	{"id": "wheelwright", "title": "Wheelwrights & Coaches", "domain": "craftworks", "chapter": "craftworks", "sim_class": "WheelwrightCarriageSim", "script": "res://crafting/wheelwrights/wheelwright_sim.gd"},
	{"id": "chandlers", "title": "Wax Chandlers & Perfumery", "domain": "craftworks", "chapter": "craftworks", "sim_class": "ChandlersPerfumerySim", "script": "res://crafting/chandlers/chandlers_perfumery_sim.gd"},
	{"id": "goldsmiths", "title": "Goldsmiths & Lapidary", "domain": "craftworks", "chapter": "craftworks", "sim_class": "GoldsmithLapidarySim", "script": "res://crafting/goldsmiths/goldsmith_lapidary_sim.gd"},
	{"id": "sculptors", "title": "Marble Sculptors & Bronze", "domain": "craftworks", "chapter": "craftworks", "sim_class": "SculptorFoundrySim", "script": "res://crafting/sculptors/sculptor_foundry_sim.gd"},
	{"id": "fresco", "title": "Buon Fresco & Illumination", "domain": "craftworks", "chapter": "craftworks", "sim_class": "BuonFrescoSim", "script": "res://crafting/frescoes/buon_fresco_sim.gd"},
	{"id": "glassworks", "title": "Forestry & Crown Glassworks", "domain": "craftworks", "chapter": "craftworks", "sim_class": "ForestryGlassworksSim", "script": "res://livelihoods/forestry/forestry_glassworks_sim.gd"},
	{"id": "textiles", "title": "Textiles & Sericulture", "domain": "craftworks", "chapter": "craftworks", "sim_class": "TextileSumptuarySim", "script": "res://livelihoods/textiles/textile_sumptuary_sim.gd"},
	# Civic, Governance, Medicine, Faith & Agrarian Livelihoods (22)
	{"id": "monasteries", "title": "Monastic Abbeys & Cloisters", "domain": "civic", "chapter": "livelihoods", "sim_class": "MonasticAbbeySim", "script": "res://world/monasteries/monastic_abbey_sim.gd"},
	{"id": "medicine", "title": "Plague Medicine & Physick", "domain": "civic", "chapter": "livelihoods", "sim_class": "PlagueMedicineSim", "script": "res://people/medicine/plague_medicine_sim.gd"},
	{"id": "mills", "title": "Hydropower Mills & Weirs", "domain": "civic", "chapter": "livelihoods", "sim_class": "HydropowerMillsSim", "script": "res://livelihoods/mills/hydropower_mills_sim.gd"},
	{"id": "mint", "title": "Royal Mint & Coinage", "domain": "civic", "chapter": "livelihoods", "sim_class": "RoyalMintSim", "script": "res://economy/mint/royal_mint_sim.gd"},
	{"id": "saltworks", "title": "Saltworks & Coastal Fisheries", "domain": "civic", "chapter": "livelihoods", "sim_class": "SaltworksFisherySim", "script": "res://livelihoods/saltworks/saltworks_fishery_sim.gd"},
	{"id": "universities", "title": "Scholastic Universities", "domain": "civic", "chapter": "livelihoods", "sim_class": "UniversityScholasticSim", "script": "res://world/universities/university_scholastic_sim.gd"},
	{"id": "cathedrals", "title": "Cathedral Megaprojects", "domain": "civic", "chapter": "livelihoods", "sim_class": "CathedralMegaprojectSim", "script": "res://world/cathedrals/cathedral_megaproject_sim.gd"},
	{"id": "judiciary", "title": "Royal Assize Judiciary", "domain": "civic", "chapter": "livelihoods", "sim_class": "RoyalAssizeSim", "script": "res://politics/judiciary/royal_assize_sim.gd"},
	{"id": "viticulture", "title": "Viticulture & Estates", "domain": "civic", "chapter": "livelihoods", "sim_class": "ViticultureSim", "script": "res://livelihoods/viticulture/viticulture_sim.gd"},
	{"id": "archery", "title": "Shire Archery Militia", "domain": "civic", "chapter": "livelihoods", "sim_class": "ArcheryMilitiaSim", "script": "res://combat/archery/archery_militia_sim.gd"},
	{"id": "chivalric", "title": "Chivalric Orders", "domain": "civic", "chapter": "livelihoods", "sim_class": "ChivalricOrderSim", "script": "res://combat/chivalry/chivalric_order_sim.gd"},
	{"id": "tournaments", "title": "Grand Tournaments & Jousts", "domain": "civic", "chapter": "livelihoods", "sim_class": "GrandTournamentSim", "script": "res://combat/tournaments/grand_tournament_sim.gd"},
	{"id": "cadastral", "title": "Cadastral Domesday Rolls", "domain": "civic", "chapter": "livelihoods", "sim_class": "CadastralDomesdaySim", "script": "res://politics/cadastral/cadastral_domesday_sim.gd"},
	{"id": "siege", "title": "Siege Fortifications", "domain": "civic", "chapter": "livelihoods", "sim_class": "SiegeFortificationSim", "script": "res://combat/fortifications/siege_fortification_sim.gd"},
	{"id": "banquets", "title": "Royal Banquets & Courts", "domain": "civic", "chapter": "livelihoods", "sim_class": "RoyalBanquetSim", "script": "res://livelihoods/banquets/royal_banquet_sim.gd"},
	{"id": "apiaries", "title": "Royal Apiaries & Mead", "domain": "civic", "chapter": "livelihoods", "sim_class": "RoyalApiarySim", "script": "res://livelihoods/apiaries/royal_apiary_sim.gd"},
	{"id": "icehouses", "title": "Royal Icehouses & Cellars", "domain": "civic", "chapter": "livelihoods", "sim_class": "RoyalIcehouseSim", "script": "res://livelihoods/icehouses/royal_icehouse_sim.gd"},
	{"id": "distilleries", "title": "Highland Distilleries", "domain": "civic", "chapter": "livelihoods", "sim_class": "DistilleryAquavitaeSim", "script": "res://livelihoods/distilleries/distillery_aquavitae_sim.gd"},
	{"id": "orangeries", "title": "Botanical Orangeries", "domain": "civic", "chapter": "livelihoods", "sim_class": "BotanicalOrangerySim", "script": "res://livelihoods/orangeries/botanical_orangery_sim.gd"},
	{"id": "polders", "title": "Coastal Polders & Dykes", "domain": "civic", "chapter": "livelihoods", "sim_class": "PolderDykeSim", "script": "res://livelihoods/polders/polder_dyke_sim.gd"},
	{"id": "bathhouses", "title": "Thermal Bathhouses", "domain": "civic", "chapter": "livelihoods", "sim_class": "ThermalBathhouseSim", "script": "res://world/baths/thermal_bathhouse_sim.gd"},
	{"id": "amber", "title": "Baltic Amber & Red Coral", "domain": "civic", "chapter": "livelihoods", "sim_class": "AmberCoralSim", "script": "res://livelihoods/amber/amber_coral_sim.gd"},
	# Wayfaring, Seas, Trade & Spectacle (12)
	{"id": "shipyards", "title": "Shipyards & Armadas", "domain": "wayfaring", "chapter": "almanac", "sim_class": "ShipyardArmadaSim", "script": "res://world/shipyards/shipyard_armada_sim.gd"},
	{"id": "salvage", "title": "Shipwreck Salvage & Bells", "domain": "wayfaring", "chapter": "almanac", "sim_class": "ShipwreckSalvageSim", "script": "res://world/salvage/shipwreck_salvage_sim.gd"},
	{"id": "troupes", "title": "Travelling Troupes & Players", "domain": "wayfaring", "chapter": "almanac", "sim_class": "TravellingTroupeSim", "script": "res://world/troupes/travelling_troupe_sim.gd"},
	{"id": "postroads", "title": "Royal Post-Roads & Relays", "domain": "wayfaring", "chapter": "almanac", "sim_class": "PostRoadsSim", "script": "res://travel/postroads/post_roads_sim.gd"},
	{"id": "expeditions", "title": "Wilderness Expeditions", "domain": "wayfaring", "chapter": "almanac", "sim_class": "WildernessExpeditionSim", "script": "res://travel/expeditions/wilderness_expedition_sim.gd"},
	{"id": "menageries", "title": "Royal Menageries", "domain": "wayfaring", "chapter": "almanac", "sim_class": "RoyalMenagerieSim", "script": "res://world/menagerie/royal_menagerie_sim.gd"},
	{"id": "beacons", "title": "Signal Beacons & Semaphores", "domain": "wayfaring", "chapter": "almanac", "sim_class": "SignalRelaySim", "script": "res://travel/signals/signal_relay_sim.gd"},
	{"id": "caravanserais", "title": "Caravanserais & Waystations", "domain": "wayfaring", "chapter": "almanac", "sim_class": "CaravanseraiSim", "script": "res://travel/caravanserai/caravanserai_sim.gd"},
	{"id": "canals", "title": "Pound-Lock Canals & Barges", "domain": "wayfaring", "chapter": "almanac", "sim_class": "CanalLocksSim", "script": "res://travel/canals/canal_locks_sim.gd"},
	{"id": "pageants", "title": "Royal Pageants & Pyrotechnics", "domain": "wayfaring", "chapter": "almanac", "sim_class": "PageantFireworksSim", "script": "res://world/pageants/pageant_fireworks_sim.gd"},
	{"id": "bridges", "title": "Stone Bridges & Tolls", "domain": "wayfaring", "chapter": "almanac", "sim_class": "StoneBridgeSim", "script": "res://world/bridges/stone_bridge_sim.gd"},
	{"id": "hospices", "title": "Alpine Hospices & Mountain Passes", "domain": "wayfaring", "chapter": "almanac", "sim_class": "AlpineHospiceSim", "script": "res://travel/alpine/alpine_hospice_sim.gd"},
]


func bind_audio_bridge(p_bridge: WorldAudioBridge) -> void:
	_ensure_built()
	audio_bridge = p_bridge
	if p_bridge != null and _sound_bank == null and p_bridge.sound_bank != null:
		_sound_bank = p_bridge.sound_bank


func bind_config_validator(p_validator: ConfigOverrideValidator) -> void:
	_ensure_built()
	config_validator = p_validator
	if calendar_season_hud != null and is_instance_valid(calendar_season_hud) and config_validator != null:
		calendar_season_hud.apply_client_prefs(config_validator, player_slot)


func ensure_config_validator() -> ConfigOverrideValidator:
	if config_validator == null:
		config_validator = ConfigOverrideValidatorT.new(true)
	return config_validator


## Dispatches real on-disk .mp3 UI foley via WorldAudioBridge / SoundBank while preserving headless mute.
func play_ui_foley(action: StringName, volume_db: float = 0.0) -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var receipt: Dictionary = {"ok": false, "action": String(action), "source": "none"}
	if audio_bridge != null and is_instance_valid(audio_bridge):
		receipt = audio_bridge.on_ui_event(action, player_slot, volume_db)
	elif _sound_bank != null and is_instance_valid(_sound_bank):
		receipt = _sound_bank.play_ui(action, _world_seed_for_sims(), player_slot, SoundBank.BUS_SFX, volume_db, 1.0)
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	if bool(receipt.get("ok", false)) or receipt.has("resolved_name"):
		_ui_audio_play_count += 1
		_last_ui_audio_receipt = receipt.duplicate(true)
		ui_audio_played.emit(player_slot, action, _last_ui_audio_receipt)
	return receipt


func get_ui_audio_stats() -> Dictionary:
	return {
		"play_count": _ui_audio_play_count,
		"last_receipt": _last_ui_audio_receipt.duplicate(true),
		"has_audio_bridge": audio_bridge != null and is_instance_valid(audio_bridge),
		"has_sound_bank": _sound_bank != null and is_instance_valid(_sound_bank),
	}


## Audits all 146/146 canonical cues in SoundBank to confirm every .mp3 loads cleanly from disk.
func audit_sound_bank_pack() -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var bank: SoundBank = _sound_bank
	if bank == null and audio_bridge != null and is_instance_valid(audio_bridge):
		bank = audio_bridge.sound_bank
	if bank == null or not is_instance_valid(bank):
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
		return {"ok": false, "error": "SoundBank not bound", "total_cues": 0, "disk_cues": 0, "missing_cues": []}
	var cues := bank.existing_cues()
	var disk_count := 0
	var proc_count := 0
	var missing_cues: Array[String] = []
	var by_kind: Dictionary = {}
	for cue: StringName in cues:
		var info := bank.resolve_stream_info(cue, _world_seed_for_sims(), player_slot, 0)
		var src := String(info.get("source", ""))
		var st: Variant = info.get("stream", null)
		var kd := String(info.get("kind", "sfx"))
		by_kind[kd] = int(by_kind.get(kd, 0)) + 1
		if src == "disk" and st != null:
			disk_count += 1
		elif st != null:
			proc_count += 1
			missing_cues.append(String(cue))
		else:
			missing_cues.append(String(cue))
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	return {
		"ok": cues.size() >= 146 and disk_count == cues.size() and missing_cues.is_empty(),
		"total_cues": cues.size(),
		"disk_cues": disk_count,
		"procedural_fallbacks": proc_count,
		"missing_cues": missing_cues,
		"by_kind": by_kind,
		"ui_foley_plays": _ui_audio_play_count,
		"bus_status": bank.bus_status(),
	}


func _on_season_almanac_toggled(expanded: bool) -> void:
	play_ui_foley(&"parchment_turn")
	_sync_suppression()
	_layout_hud()
	season_almanac_toggled.emit(player_slot, expanded)


## Synchronizes the mounted G-48 CalendarSeasonHud ribbon & 4-season almanac with live world sims.
func sync_season_calendar_hud(rebind_skin: bool = false, tick_override: int = -1) -> Dictionary:
	_ensure_built()
	if calendar_season_hud == null or not is_instance_valid(calendar_season_hud):
		return {"ok": false, "error": "CalendarSeasonHud unavailable"}
	var asim := ensure_astronomy_sim()
	var cult := _season_hud_culture_override if _season_hud_culture_override != "" else _current_culture_for_sims()
	var pname := _last_place_name if _last_place_name != "" else ScreenWords.w("hud.alderbrook")
	var eff_tick := tick_override if tick_override >= 0 else (_astro_preview_tick if _astro_preview_tick >= 0 else _current_tick_for_sims())
	if tick_override >= 0 and _astro_preview_tick < 0:
		asim.set_time(eff_tick, _current_weather_state_for_sims())
	var saved_w_tick := -1
	if weather_sim != null and _astro_preview_tick >= 0 and weather_sim.current_tick != eff_tick:
		saved_w_tick = weather_sim.current_tick
		weather_sim.current_tick = eff_tick
	calendar_season_hud.bind_systems(
		weather_sim,
		asim,
		cult,
		pname,
		_settlement_id_ref,
		_world_seed_for_sims(),
		player_slot
	)
	calendar_season_hud.current_tick = maxi(0, eff_tick)
	if rebind_skin:
		var dark_on := screens_host != null and screens_host.is_dark_place
		var rot_on := screens_host != null and screens_host.is_rot_site
		var skin_id := "dark" if dark_on else (cult if cult != "" else "hearthfolk")
		if config_validator != null:
			calendar_season_hud.apply_client_prefs(config_validator, player_slot)
		elif _prefs_store != null:
			calendar_season_hud.apply_client_prefs(_prefs_store, player_slot)
		calendar_season_hud.apply_skin(skin_id, clampf(text_scale * 0.85, 0.85, 1.45), 0.85, int(_effective_viewport_size().y), rot_on)
	var st := calendar_season_hud.refresh()
	if saved_w_tick >= 0 and weather_sim != null:
		weather_sim.current_tick = saved_w_tick
	_layout_hud()
	return st


func toggle_season_almanac(force_state: Variant = null) -> Dictionary:
	_ensure_built()
	if calendar_season_hud == null or not is_instance_valid(calendar_season_hud):
		return {"ok": false, "error": "CalendarSeasonHud unavailable"}
	if force_state is bool:
		calendar_season_hud.set_almanac_expanded(bool(force_state))
	else:
		calendar_season_hud.toggle_almanac()
	var st := calendar_season_hud.refresh()
	_sync_suppression()
	_layout_hud()
	return {"ok": true, "expanded": calendar_season_hud.almanac_expanded, "state": st}


func _find_wave5_pillar_def(pillar_id: String) -> Dictionary:
	var key := pillar_id.strip_edges().to_lower()
	for d: Dictionary in _WAVE5_PILLAR_DEFS:
		if String(d["id"]) == key:
			return d
	return {}


const _WAVE6_HORSEMANSHIP_SCRIPT := "res://travel/horsemanship/horsemanship_stables_sim.gd"

const _WAVE6_PILLAR_DEFS: Array[Dictionary] = [  # l10n: ok (the developers' console names its commands with these)
	{"id": "combat_feel", "title": "Tactile Combat Feel & Telegraphed Duels", "domain": "gameplay", "chapter": "livelihoods", "sim_class": "CombatFeelDirector", "script": "res://combat/feel/combat_feel_director.gd"},
	{"id": "wildlife_ecology", "title": "Living Wildlife Ecology & G-33 Spoor", "domain": "gameplay", "chapter": "almanac", "sim_class": "WildlifeEcologySim", "script": "res://monsters/ecology/wildlife_ecology_sim.gd"},
	{"id": "campcraft", "title": "Wilderness Campcraft, Hearth & Nightwatch", "domain": "gameplay", "chapter": "livelihoods", "sim_class": "CampcraftHearthSim", "script": "res://travel/campcraft/campcraft_hearth_sim.gd"},
	{"id": "companion_retinue", "title": "Sworn Companion Retinue & Formations", "domain": "gameplay", "chapter": "livelihoods", "sim_class": "CompanionRetinueSim", "script": "res://people/retinue/companion_retinue_sim.gd"},
	{"id": "stealth_heists", "title": "Lockpicking, Trap Disarming & Heist Stealth", "domain": "gameplay", "chapter": "craftworks", "sim_class": "LockpickTrapStealthSim", "script": "res://stealth/heists/lockpick_trap_stealth_sim.gd"},
	{"id": "dungeon_puzzles", "title": "Dungeon Environmental Puzzles & Reliquary Vaults", "domain": "gameplay", "chapter": "craftworks", "sim_class": "DungeonPuzzleEngine", "script": "res://scenes/dungeon/puzzles/dungeon_puzzle_engine.gd"},
]


func _find_wave6_pillar_def(pillar_id: String) -> Dictionary:
	var key := pillar_id.strip_edges().to_lower()
	for d: Dictionary in _WAVE6_PILLAR_DEFS:
		if String(d["id"]) == key:
			return d
	if key == "horsemanship" and ResourceLoader.exists(_WAVE6_HORSEMANSHIP_SCRIPT):
		return {
			"id": "horsemanship",
			"title": ScreenWords.w("hud.horsemanship_riding_stables"),
			"domain": "gameplay",
			"chapter": "almanac",
			"sim_class": "HorsemanshipStablesSim",
			"script": _WAVE6_HORSEMANSHIP_SCRIPT,
		}
	return {}


## Lazily instantiates and binds any of the Wave 5 living-world or Wave 6 interactive gameplay pillar simulators.
func ensure_pillar_sim(pillar_id: String) -> Object:
	var key := pillar_id.strip_edges().to_lower()
	if _pillar_sims.has(key) and _pillar_sims[key] != null:
		return _pillar_sims[key] as Object
	var is_wave6 := false
	var pdef := _find_wave5_pillar_def(key)
	if pdef.is_empty():
		pdef = _find_wave6_pillar_def(key)
		is_wave6 = not pdef.is_empty()
	if pdef.is_empty():
		return null
	var spath := String(pdef["script"])
	if not ResourceLoader.exists(spath):
		return null
	var scr: Variant = ResourceLoader.load(spath)
	if not (scr is Script):
		return null
	var sim_obj: Object = null
	if is_wave6:
		sim_obj = (scr as Script).call(&"new", _world_seed_for_sims())
	else:
		var sim_yr := int(_chronicle_ref.call(&"get_year")) if (_chronicle_ref != null and _chronicle_ref.has_method(&"get_year")) else 118
		sim_obj = (scr as Script).call(&"new", _world_seed_for_sims(), _current_tick_for_sims(), maxi(1, sim_yr))
	if sim_obj == null:
		return null
	if is_wave6:
		if sim_obj.has_method(&"register_slot"):
			sim_obj.call(&"register_slot", player_slot)
		if _sound_bank != null and is_instance_valid(_sound_bank) and sim_obj.has_method(&"attach_sound_bank"):
			sim_obj.call(&"attach_sound_bank", _sound_bank)
	if _notice_feed != null and sim_obj.has_method(&"attach_notice_feed"):
		sim_obj.call(&"attach_notice_feed", _notice_feed)
	if _chronicle_ref != null:
		if sim_obj.has_method(&"sync_from_chronicle"):
			sim_obj.call(&"sync_from_chronicle", _chronicle_ref)
		elif sim_obj.has_method(&"bind_chronicle"):
			sim_obj.call(&"bind_chronicle", _chronicle_ref)
	_pillar_sims[key] = sim_obj
	return sim_obj


func _summarize_pillar_sim(pillar_id: String, pdef: Dictionary, sim_obj: Object) -> Dictionary:
	var sh := ""
	if sim_obj.has_method(&"state_hash"):
		sh = String(sim_obj.call(&"state_hash"))
	elif sim_obj.has_method(&"state_digest"):
		sh = String(sim_obj.call(&"state_digest"))
	var metrics: Array[String] = []
	match pillar_id:
		"combat_feel":
			metrics.append("telegraphs=%d" % CombatFeelDirector.TELEGRAPH_ARCS.size())
			metrics.append("weapons=%d" % CombatFeelDirector.WEAPON_FAMILIES.size())
			metrics.append("armours=%d" % CombatFeelDirector.ARMOUR_MATERIALS.size())
		"wildlife_ecology":
			metrics.append("biome_foodwebs=%d" % WildlifeEcologySim.BIOME_ORDER.size())
			metrics.append("spoor_glyphs=%d" % WildlifeEcologySim.SPOOR_GLYPHS.size())
			metrics.append("species=%d" % WildlifeEcologySim.SPECIES_DEFS.size())
		"campcraft":
			metrics.append("recipes=%d" % CampcraftHearthSim.RECIPES.size())
			metrics.append("shelters=%d" % CampcraftHearthSim.SHELTER_TIERS.size())
			metrics.append("watches=%d" % CampcraftHearthSim.WATCH_SLOTS.size())
		"companion_retinue":
			metrics.append("archetypes=%d" % CompanionRetinueSim.ARCHETYPE_ORDER.size())
			metrics.append("formations=%d" % CompanionRetinueSim.FORMATION_ORDER.size())
			metrics.append("loyalty_tiers=%d" % CompanionRetinueSim.LOYALTY_TIERS.size())
		"stealth_heists":
			metrics.append("lock_tiers=%d" % LockpickTrapStealthSim.LOCK_TIER_ORDER.size())
			metrics.append("traps=%d" % LockpickTrapStealthSim.TRAP_TYPE_ORDER.size())
			metrics.append("surfaces=%d" % LockpickTrapStealthSim.SURFACE_ORDER.size())
		"dungeon_puzzles":
			metrics.append("mechanisms=%d" % DungeonPuzzleEngine.MECHANISM_IDS.size())
			metrics.append("runes=%d" % DungeonPuzzleEngine.RUNE_SYMBOLS.size())
			metrics.append("treasures=%d" % DungeonPuzzleEngine.VAULT_TREASURE_TABLE.size())
	if metrics.is_empty() and sim_obj.has_method(&"export_state_dict"):
		var raw_s: Variant = sim_obj.call(&"export_state_dict")
		if raw_s is Dictionary:
			var sd: Dictionary = raw_s as Dictionary
			var skeys: Array[String] = []
			for k_v: Variant in sd.keys():
				skeys.append(String(k_v))
			skeys.sort()
			for sk: String in skeys:
				if sk in ["format", "version", "world_seed", "seed", "tick", "current_tick", "year", "current_year", "checksum", "state_hash"]:
					continue
				var v: Variant = sd[sk]
				if v is Dictionary and not (v as Dictionary).is_empty():
					metrics.append("%s=%d" % [sk, (v as Dictionary).size()])
				elif v is Array and not (v as Array).is_empty():
					metrics.append("%s=%d" % [sk, (v as Array).size()])
				if metrics.size() >= 4:
					break
	var metric_str := " | ".join(metrics) if not metrics.is_empty() else "chronicle_bound=true"
	var title := String(pdef.get("title", pillar_id))
	var cls := String(pdef.get("sim_class", ""))
	var chapter := String(pdef.get("chapter", "craftworks"))
	return {
		"ok": true,
		"lines": [
			ScreenWords.w("hud.slot_hash", {"title": title, "cls": cls, "player_slot": player_slot, "metric_str": metric_str, "sh": sh.substr(0, 12)}),
		],
		"data": {
			"id": pillar_id,
			"title": title,
			"domain": String(pdef.get("domain", "world")),
			"chapter": chapter,
			"sim_class": cls,
			"player_slot": player_slot,
			"metrics": metrics,
			"state_hash": sh,
		},
	}


func _inspect_wave5_pillar(pillar_id: String, _args: Array[String], _c: DevConsole) -> Dictionary:
	var pdef := _find_wave5_pillar_def(pillar_id)
	if pdef.is_empty():
		return {"ok": false, "error": "unknown living-world pillar '%s'" % pillar_id}
	var sim_obj := ensure_pillar_sim(pillar_id)
	if sim_obj == null:
		return {"ok": false, "error": "failed to instantiate pillar '%s' (%s)" % [pillar_id, String(pdef.get("sim_class", ""))]}
	return _summarize_pillar_sim(pillar_id, pdef, sim_obj)


func _inspect_wave6_pillar(pillar_id: String, _args: Array[String], _c: DevConsole) -> Dictionary:
	var pdef := _find_wave6_pillar_def(pillar_id)
	if pdef.is_empty():
		return {"ok": false, "error": "unknown interactive gameplay pillar '%s'" % pillar_id}
	var sim_obj := ensure_pillar_sim(pillar_id)
	if sim_obj == null:
		return {"ok": false, "error": "failed to instantiate pillar '%s' (%s)" % [pillar_id, String(pdef.get("sim_class", ""))]}
	return _summarize_pillar_sim(pillar_id, pdef, sim_obj)


func _register_wave6_console_commands() -> void:
	if dev_console == null:
		return
	for pdef: Dictionary in _WAVE6_PILLAR_DEFS:
		var pid := String(pdef["id"])
		dev_console.register_subsystem(pid, {
			"title": String(pdef["title"]),
			"domain": String(pdef["domain"]),
			"chapter": String(pdef["chapter"]),
			"sim_class": String(pdef["sim_class"]),
			"command": "pillar " + pid,
			"inspector": Callable(self, &"_inspect_wave6_pillar"),
		})
	if ResourceLoader.exists(_WAVE6_HORSEMANSHIP_SCRIPT):
		dev_console.register_subsystem("horsemanship", {
			"title": "Horsemanship, Riding & Stables",
			"domain": "gameplay",
			"chapter": "almanac",
			"sim_class": "HorsemanshipStablesSim",
			"command": "pillar horsemanship",
			"inspector": Callable(self, &"_inspect_wave6_pillar"),
		})


func _register_wave5_console_commands() -> void:
	if dev_console == null:
		return

	dev_console.register_command(
		"pillars",
		"pillars [domain|query]",
		"List all 76+ live registered world & interactive gameplay subsystems grouped by domain.",
		_cmd_pillars
	)
	dev_console.register_command(
		"pillar",
		"pillar <id> [args...]",
		"Inspect or trigger any live registered subsystem (76+ pillars).",
		_cmd_pillar
	)
	dev_console.register_command(
		"calendar",
		"calendar [status|almanac|open|close|spring|summer|autumn|winter|culture <id>]",
		"Inspect & drive the live G-48 CalendarSeasonHud ribbon & 4-Season Almanac.",
		_cmd_calendar
	)
	dev_console.register_command(
		"config_audit",
		"config_audit [status|test_clamp]",
		"Inspect live Gap #10 ConfigOverrideValidator schemas, overrides & clamping diagnostics.",
		_cmd_config_audit
	)
	dev_console.register_command(
		"audio_audit",
		"audio_audit [status|verify]",
		"Audit all 146/146 on-disk MP3 SoundBank cues & WorldAudioBridge UI foley telemetry.",
		_cmd_audio_audit
	)
	dev_console.register_command(
		"codex_stats",
		"codex_stats",
		"Show complete 10-chapter (850+ entries) Illustrated World Codex breakdown.",
		_cmd_codex_stats
	)

	# 1. Core Wave 5 Subsystems (4)
	dev_console.register_subsystem("calendar_hud", {
		"title": "Seasonal Calendar & Lunar Almanac (G-48)", "domain": "core", "chapter": "almanac",
		"sim_class": "CalendarSeasonHud", "command": "calendar",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_calendar(a, c),
	})
	dev_console.register_subsystem("config_validator", {
		"title": "Runtime Config Override Validator (Gap #10)", "domain": "core", "chapter": "almanac",
		"sim_class": "ConfigOverrideValidator", "command": "config_audit",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_config_audit(a, c),
	})
	dev_console.register_subsystem("audio_bank", {
		"title": "Unified SoundBank & WorldAudioBridge (146/146)", "domain": "core", "chapter": "almanac",
		"sim_class": "SoundBank", "command": "audio_audit",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_audio_audit(a, c),
	})
	dev_console.register_subsystem("world_codex", {
		"title": "Illustrated World Codex (10 Chapters / 850+)", "domain": "core", "chapter": "architecture",
		"sim_class": "WorldCodexModel", "command": "codex_stats",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_codex_stats(a, c),
	})

	# 2. Wave 3 & Spatial Acoustics Subsystems (5)
	dev_console.register_subsystem("acoustics", {
		"title": "37-Biome Spatial Acoustics Director", "domain": "world", "chapter": "biomes",
		"sim_class": "SpatialAcousticsDirector", "command": "soundscape",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_soundscape(a, c),
	})
	dev_console.register_subsystem("festivals", {
		"title": "Festivals, Tourneys & Bardic Ballads", "domain": "world", "chapter": "almanac",
		"sim_class": "FestivalTourneySim", "command": "festivals",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_festivals(a, c),
	})
	dev_console.register_subsystem("fauna", {
		"title": "37-Biome Wildlife & Fauna Ecology", "domain": "world", "chapter": "wildlife",
		"sim_class": "FaunaEcologySim", "command": "fauna",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_fauna(a, c),
	})
	dev_console.register_subsystem("botany", {
		"title": "37-Biome Botany & Herbalism", "domain": "world", "chapter": "arcana",
		"sim_class": "HerbalismSim", "command": "botany",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_botany(a, c),
	})
	dev_console.register_subsystem("caravans", {
		"title": "Chronicle Trade Caravans & Toll Roads", "domain": "world", "chapter": "landmarks",
		"sim_class": "CaravanRouteSim", "command": "caravans",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_caravans(a, c),
	})

	# 3. Wave 4 Institutions & Realms Subsystems (13)
	var w4_specs: Array[Dictionary] = [
		{"id": "cartography", "title": ScreenWords.w("hud.fog_of_war_cartography"), "cls": "CartographySim", "cmd": ScreenWords.w("hud.atlas_status"), "fn": Callable(self, &"_cmd_atlas_inspect_only")},
		{"id": "astronomy", "title": ScreenWords.w("hud.astronomy_lunar_tides_celestial"), "cls": "AstronomyOmensSim", "cmd": "sky", "fn": Callable(self, &"_cmd_sky")},
		{"id": "guilds", "title": ScreenWords.w("hud.craft_guilds_hallmarks"), "cls": "CraftGuildSim", "cmd": "guilds", "fn": Callable(self, &"_cmd_guilds")},
		{"id": "mercs", "title": ScreenWords.w("hud.mercenary_companies_war"), "cls": "MercenaryCompanySim", "cmd": "mercs", "fn": Callable(self, &"_cmd_mercs")},
		{"id": "library", "title": ScreenWords.w("hud.libraries_printing_press"), "cls": "LibraryPressSim", "cmd": "library", "fn": Callable(self, &"_cmd_library")},
		{"id": "auctions", "title": ScreenWords.w("hud.market_auctions_cartels_futures"), "cls": "MarketAuctionSim", "cmd": "auctions", "fn": Callable(self, &"_cmd_auctions")},
		{"id": "estate", "title": ScreenWords.w("hud.manor_estates_hearths"), "cls": "ManorEstateSim", "cmd": "estate", "fn": Callable(self, &"_cmd_estate")},
		{"id": "stables", "title": ScreenWords.w("hud.stables_steeds_falconry"), "cls": "StablesFalconrySim", "cmd": "stables", "fn": Callable(self, &"_cmd_stables")},
		{"id": "underworld", "title": ScreenWords.w("hud.underworld_syndicates_vault"), "cls": "UnderworldHeistSim", "cmd": "underworld", "fn": Callable(self, &"_cmd_underworld")},
		{"id": "academy", "title": ScreenWords.w("hud.arcane_academies_ley_nodes"), "cls": "ArcaneAcademySim", "cmd": "academy", "fn": Callable(self, &"_cmd_academy")},
		{"id": "mining", "title": ScreenWords.w("hud.mining_geological_strata"), "cls": "MiningFoundrySim", "cmd": "mining", "fn": Callable(self, &"_cmd_mining")},
		{"id": "dynasties", "title": ScreenWords.w("hud.noble_dynasties_succession_laws"), "cls": "NobleDynastySim", "cmd": "dynasties", "fn": Callable(self, &"_cmd_dynasties")},
		{"id": "roads", "title": ScreenWords.w("hud.road_encounter_director_37"), "cls": "RoadEncounterDirector", "cmd": "roads", "fn": Callable(self, &"_cmd_roads")},
	]
	for sp: Dictionary in w4_specs:
		var fn_cb: Callable = sp["fn"] as Callable
		dev_console.register_subsystem(String(sp["id"]), {
			"title": String(sp["title"]),
			"domain": "institutions",
			"chapter": "institutions",
			"sim_class": String(sp["cls"]),
			"command": String(sp["cmd"]),
			"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return fn_cb.call(a, c) as Dictionary,
		})

	# 4. All 48 Post-Wave-4 Living-World Pillars (Craftworks 14 + Civic 22 + Wayfaring 12)
	for pdef: Dictionary in _WAVE5_PILLAR_DEFS:
		var pid := String(pdef["id"])
		dev_console.register_subsystem(pid, {
			"title": String(pdef["title"]),
			"domain": String(pdef["domain"]),
			"chapter": String(pdef["chapter"]),
			"sim_class": String(pdef["sim_class"]),
			"command": "pillar " + pid,
			"inspector": Callable(self, &"_inspect_wave5_pillar"),
		})


func _cmd_atlas_inspect_only(args: Array[String], c: DevConsole) -> Dictionary:
	var eff_args: Array[String] = args if not args.is_empty() else (["status"] as Array[String])
	return _cmd_atlas(eff_args, c)


func get_season_calendar_screen_rect() -> Rect2:
	if calendar_season_hud == null or not is_instance_valid(calendar_season_hud):
		return Rect2()
	return calendar_season_hud.get_global_rect()


func _cmd_pillars(args: Array[String], c: DevConsole) -> Dictionary:
	var filt := args[0].strip_edges().to_lower() if not args.is_empty() else ""
	var ids := c.list_subsystem_ids(filt)
	var by_domain: Dictionary = {}
	for sid: String in ids:
		var meta := c.get_subsystem_meta(sid)
		var dom := String(meta.get("domain", "world"))
		if not by_domain.has(dom):
			by_domain[dom] = [] as Array[String]
		(by_domain[dom] as Array).append(sid)
	var dkeys: Array[String] = []
	for dk: Variant in by_domain.keys():
		dkeys.append(String(dk))
	dkeys.sort()
	var lines: Array[String] = [
		"Live World Subsystems [slot %d]: %d matching (%d total registered across %d domains)" % [
			player_slot, ids.size(), c.subsystem_count(), c.list_subsystem_domains().size(),
		],
	]
	for dk: String in dkeys:
		var arr: Array = by_domain[dk] as Array
		lines.append("  [%s] (%d): %s" % [dk.to_upper(), arr.size(), ", ".join(arr)])
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"total_subsystems": c.subsystem_count(),
			"matched_count": ids.size(),
			"domains": dkeys,
			"subsystem_ids": ids,
			"by_domain": by_domain,
		},
	}


func _cmd_pillar(args: Array[String], c: DevConsole) -> Dictionary:
	if args.is_empty():
		return _cmd_pillars([], c)
	var pid := args[0].strip_edges().to_lower()
	var rest: Array[String] = []
	for i in range(1, args.size()):
		rest.append(args[i])
	return c.inspect_subsystem(pid, rest)


func _cmd_calendar(args: Array[String], _c: DevConsole) -> Dictionary:
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if calendar_season_hud == null or not is_instance_valid(calendar_season_hud):
		return {"ok": false, "error": "CalendarSeasonHud not mounted"}
	if sub == "almanac":
		toggle_season_almanac()
	elif sub == "open":
		toggle_season_almanac(true)
	elif sub == "close":
		toggle_season_almanac(false)
	elif sub in ["spring", "summer", "autumn", "winter"]:
		var season_day_map := {"spring": 14, "summer": 104, "autumn": 194, "winter": 284}
		var base_year := maxi(0, _current_tick_for_sims() / (CalendarSeasonHud.DAYS_PER_YEAR * CalendarSeasonHud.TICKS_PER_DAY))
		var target_tick := (base_year * CalendarSeasonHud.DAYS_PER_YEAR + int(season_day_map[sub])) * CalendarSeasonHud.TICKS_PER_DAY + 12 * CalendarSeasonHud.TICKS_PER_HOUR
		if weather_sim != null:
			weather_sim.advance_to_tick(target_tick)
		_astro_preview_tick = target_tick
		sync_season_calendar_hud(false, target_tick)
	elif sub == "culture" and args.size() >= 2:
		var cid := args[1].strip_edges().to_lower()
		_season_hud_culture_override = cid
		calendar_season_hud.set_culture(cid, true)
	elif sub != "status":
		return {"ok": false, "error": "usage: calendar [status|almanac|open|close|spring|summer|autumn|winter|culture <id>]"}

	var st := sync_season_calendar_hud(false)
	var hol: Dictionary = st.get("holiday_tracker", {}) as Dictionary
	var next_hol := String(hol.get("primary_banner", "No Holiday"))
	var omen_lbl := String(st.get("primary_omen", ""))
	if omen_lbl == "":
		omen_lbl = "Clear Heavens"
	var lines: Array[String] = [
		"CalendarSeasonHud (G-48) [slot %d]: %s %d %s Y%d · %s (%s) | Culture=%s | Almanac=%s" % [
			player_slot,
			String(st.get("season", "Spring")),
			int(st.get("day", 1)),
			String(st.get("month_name", "")),
			int(st.get("year", 1)),
			String(st.get("time_24h", "12:00")),
			String(st.get("day_phase", "Noon")),
			String(st.get("culture_id", calendar_season_hud.culture_id)),
			"OPEN" if calendar_season_hud.almanac_expanded else "compact",
		],
		"  Weather=%s (%s) | Moon=%s (%d%%) | Omen=%s | Holiday=%s" % [
			String(st.get("weather_label", st.get("weather_state", "Clear"))),
			String(st.get("temp_str", "12.0°C")),
			String(st.get("lunar_phase", "")).replace("_", " ").capitalize(),
			int(st.get("lunar_illumination_pct", 0)),
			omen_lbl,
			next_hol,
		],
	]
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"visible": calendar_season_hud.visible,
			"almanac_expanded": calendar_season_hud.almanac_expanded,
			"season": String(st.get("season", "")),
			"culture_id": String(st.get("culture_id", calendar_season_hud.culture_id)),
			"weather_state": String(st.get("weather_state", "")),
			"lunar_phase": String(st.get("lunar_phase", "")),
			"primary_omen": omen_lbl,
			"state": st,
			"state_hash": RealmRng.hash_variant(st),
		},
	}


func _cmd_config_audit(args: Array[String], _c: DevConsole) -> Dictionary:
	var val := ensure_config_validator()
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	var clamp_probe: Dictionary = {}
	if sub == "test_clamp":
		clamp_probe = val.validate_client_prefs(player_slot, {
			"display.ui_scale": 9.9,
			"accessibility.text_size": 0.1,
			"unknown_probe_knob": 123,
		}, true)
	elif sub != "status":
		return {"ok": false, "error": "usage: config_audit [status|test_clamp]"}
	var summary := val.get_audit_summary()
	var diags := val.get_last_diagnostics()
	var lines: Array[String] = [
		"ConfigOverrideValidator (Gap #10) [slot %d]: %d world knobs | %d client prefs (%d per-player, %d host) | collisions=%d" % [
			player_slot,
			int(summary.get("world_knob_count", 0)),
			int(summary.get("client_pref_count", 0)),
			int(summary.get("per_player_pref_count", 0)),
			int(summary.get("host_pref_count", 0)),
			int(summary.get("schema_collisions", 0)),
		],
		"  Active overrides=%d | Last diagnostics=%d | WorldFP=%s" % [
			int(summary.get("active_world_overrides", 0)),
			diags.size(),
			String(summary.get("world_fingerprint", "")).substr(0, 12),
		],
	]
	if not clamp_probe.is_empty():
		lines.append("  Clamp probe: clamped=%s | unknown=%s" % [
			str(clamp_probe.get("clamped_keys", [])),
			str(clamp_probe.get("unknown_keys", [])),
		])
	return {
		"ok": val.is_ready(),
		"lines": lines,
		"data": {
			"ready": val.is_ready(),
			"summary": summary,
			"diagnostics_count": diags.size(),
			"clamp_probe": clamp_probe,
			"state_hash": String(summary.get("config_fingerprint", "")),
		},
	}


func _cmd_audio_audit(args: Array[String], _c: DevConsole) -> Dictionary:
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	if not (sub in ["status", "verify"]):
		return {"ok": false, "error": "usage: audio_audit [status|verify]"}
	var audit := audit_sound_bank_pack()
	var foley_test := {}
	if sub == "verify":
		foley_test = play_ui_foley(&"notice")
		audit["ui_foley_plays"] = _ui_audio_play_count
	var lines: Array[String] = [
		"Audio Pack Audit (JOB-034) [slot %d]: %d/%d on-disk MP3 cues | missing=%d | UI foley dispatches=%d" % [
			player_slot,
			int(audit.get("disk_cues", 0)),
			int(audit.get("total_cues", 0)),
			(audit.get("missing_cues", []) as Array).size(),
			int(audit.get("ui_foley_plays", 0)),
		],
		"  By kind: %s" % str(audit.get("by_kind", {})),
	]
	audit["foley_test"] = foley_test
	audit["state_hash"] = RealmRng.hash_variant({
		"total_cues": int(audit.get("total_cues", 0)),
		"disk_cues": int(audit.get("disk_cues", 0)),
		"missing": audit.get("missing_cues", []),
		"by_kind": audit.get("by_kind", {}),
	})
	return {
		"ok": bool(audit.get("ok", false)),
		"lines": lines,
		"data": audit,
	}


func _cmd_codex_stats(args: Array[String], _c: DevConsole) -> Dictionary:
	if not args.is_empty():
		return {"ok": false, "error": "usage: codex_stats"}
	var model := ensure_codex_model()
	var counts := model.chapter_counts()
	var order := model.get_chapter_order()
	var stats := model.get_stats()
	var parts: Array[String] = []
	for cid: String in order:
		parts.append("%s=%d" % [cid, int(counts.get(cid, 0))])
	return {
		"ok": true,
		"lines": [
			"Illustrated World Codex [slot %d]: %d live entries across %d chapters (SoundBank=%d cues)" % [
				player_slot, model.total_entry_count(), order.size(), int(stats.get("soundbank_indexed_cues", 0)),
			],
			"  Breakdown: %s" % " | ".join(parts),
		],
		"data": {
			"player_slot": player_slot,
			"total_entries": model.total_entry_count(),
			"chapter_count": order.size(),
			"chapters": counts,
			"stats": stats,
			"state_hash": model.state_hash(),
		},
	}


# ------------------------------------------------------------------------------
# Wave 8 Live PerfTelemetryHud & L10nRuntimeBridge Public API & DevConsole Commands
# ------------------------------------------------------------------------------

func _on_perf_telemetry_hud_toggled(slot_id: int, enabled: bool) -> void:
	if slot_id != player_slot:
		return
	_layout_hud()
	perf_telemetry_toggled.emit(player_slot, enabled)


func _on_l10n_bridge_locale_changed(slot_id: int, locale: String, rebound_count: int) -> void:
	if slot_id != player_slot:
		return
	locale_changed.emit(player_slot, locale, rebound_count)


## Shows or hides the mounted live PerfTelemetryHud for this player_slot.
func set_perf_telemetry_visible(on: bool) -> bool:
	_ensure_built()
	if not allow_perf_telemetry and on:
		return false
	if perf_telemetry_hud == null or not is_instance_valid(perf_telemetry_hud):
		return false
	perf_telemetry_hud.ensure_slot(player_slot, false)
	perf_telemetry_hud.set_active_slot(player_slot)
	perf_telemetry_hud.set_hud_enabled(on, player_slot)
	if on:
		perf_telemetry_hud.refresh_hud()
	play_ui_foley(&"click" if on else &"panel_close")
	_layout_hud()
	return perf_telemetry_hud.is_hud_visible()


## Toggles the live PerfTelemetryHud for this player_slot and returns the new enabled state.
func toggle_perf_telemetry() -> bool:
	_ensure_built()
	if not allow_perf_telemetry or perf_telemetry_hud == null or not is_instance_valid(perf_telemetry_hud):
		return false
	var next_on := not is_perf_telemetry_enabled()
	set_perf_telemetry_visible(next_on)
	return next_on


func is_perf_telemetry_enabled() -> bool:
	if perf_telemetry_hud == null or not is_instance_valid(perf_telemetry_hud):
		return false
	return perf_telemetry_hud.is_hud_enabled(player_slot)


func is_perf_telemetry_visible() -> bool:
	if perf_telemetry_hud == null or not is_instance_valid(perf_telemetry_hud):
		return false
	return perf_telemetry_hud.is_hud_visible()


func set_perf_realm_tags(realm_id: String, chunk_count: int = 0, active_sim_pillars: int = -1) -> bool:
	_ensure_built()
	if perf_telemetry_hud == null or not is_instance_valid(perf_telemetry_hud):
		return false
	var eff_pillars := active_sim_pillars if active_sim_pillars >= 0 else (dev_console.subsystem_count() if dev_console != null else 0)
	return perf_telemetry_hud.set_realm_tags(realm_id, chunk_count, eff_pillars, player_slot)


func get_perf_telemetry_summary() -> Dictionary:
	_ensure_built()
	if perf_telemetry_hud == null or not is_instance_valid(perf_telemetry_hud):
		return {"ok": false, "error": "PerfTelemetryHud unavailable"}
	var stats := perf_telemetry_hud.get_slot_stats(player_slot)
	var mons := perf_telemetry_hud.sample_performance_monitors()
	return {
		"ok": true,
		"player_slot": player_slot,
		"enabled": perf_telemetry_hud.is_hud_enabled(player_slot),
		"visible": perf_telemetry_hud.is_hud_visible(),
		"suppressed": perf_telemetry_hud.is_suppressed(),
		"suppression_reasons": Array(perf_telemetry_hud.get_suppression_reasons()),
		"stats": stats,
		"monitors": mons,
		"realm_tags": perf_telemetry_hud.get_realm_tags(player_slot),
		"state_digest": perf_telemetry_hud.state_digest(),
	}


func get_active_locale() -> String:
	if l10n_bridge == null:
		return L10nRuntimeBridgeT.DEFAULT_LOCALE
	return l10n_bridge.get_slot_locale(player_slot)


## Switches the active slot's live UI locale via L10nRuntimeBridge (`en` | `pseudo`).
func set_active_locale(locale_id: String) -> Dictionary:
	_ensure_built()
	if l10n_bridge == null:
		return {"ok": false, "slot_id": player_slot, "locale": "", "error": "L10nRuntimeBridge unavailable"}
	var res := l10n_bridge.set_slot_locale(player_slot, locale_id)
	if bool(res.get("ok", false)):
		play_ui_foley(&"click")
	return res


func toggle_active_locale() -> Dictionary:
	_ensure_built()
	if l10n_bridge == null:
		return {"ok": false, "slot_id": player_slot, "locale": "", "error": "L10nRuntimeBridge unavailable"}
	var res := l10n_bridge.toggle_slot_locale(player_slot)
	if bool(res.get("ok", false)):
		play_ui_foley(&"click")
	return res


func bind_l10n_control(
	control: Control,
	key: String,
	params: Dictionary = {},
	options: Dictionary = {}
) -> Dictionary:
	_ensure_built()
	if l10n_bridge == null:
		return {"ok": false, "binding_id": -1, "error": "L10nRuntimeBridge unavailable"}
	return l10n_bridge.bind_control(player_slot, control, key, params, options)


func unbind_l10n_control(control: Control, target: String = "") -> int:
	if l10n_bridge == null:
		return 0
	return l10n_bridge.unbind_control(control, target)


func tr_l10n(key: String, params: Dictionary = {}) -> String:
	_ensure_built()
	if l10n_bridge == null or l10n_bridge.table == null:
		return key
	return l10n_bridge.table.tr_slot(player_slot, key, params)


func _register_wave8_console_commands() -> void:
	if dev_console == null:
		return
	dev_console.register_command(
		"perf",
		"perf [on|off|toggle|status]",
		"Toggle or inspect the live PerfTelemetryHud (FPS, p50/p95/p99, budget grade, memory, orphans).",
		_cmd_perf
	)
	dev_console.register_command(
		"l10n",
		"l10n [status|en|pseudo|toggle]",
		"Inspect or live-switch L10nRuntimeBridge locale for this slot (en / pseudo +35%).",
		_cmd_l10n
	)
	dev_console.register_subsystem("perf_telemetry", {
		"title": "Perf Telemetry & Frame-Budget HUD (Wave 7/8)",
		"domain": "core",
		"chapter": "almanac",
		"sim_class": "PerfTelemetryHud",
		"command": "perf status",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_perf(a, c),
	})
	dev_console.register_subsystem("l10n_bridge", {
		"title": "Live L10n Runtime Locale Bridge (G-35)",
		"domain": "core",
		"chapter": "almanac",
		"sim_class": "L10nRuntimeBridge",
		"command": "l10n status",
		"inspector": func(_id: String, a: Array[String], c: DevConsole) -> Dictionary: return _cmd_l10n(a, c),
	})


func _cmd_perf(args: Array[String], _c: DevConsole) -> Dictionary:
	if perf_telemetry_hud == null or not is_instance_valid(perf_telemetry_hud):
		return {"ok": false, "error": "PerfTelemetryHud not mounted"}
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	match sub:
		"on":
			set_perf_telemetry_visible(true)
		"off":
			set_perf_telemetry_visible(false)
		"toggle":
			toggle_perf_telemetry()
		"status":
			perf_telemetry_hud.refresh_hud()
		_:
			return {"ok": false, "error": "usage: perf [on|off|toggle|status]"}
	var sum := get_perf_telemetry_summary()
	var stats: Dictionary = sum.get("stats", {}) as Dictionary
	var mons: Dictionary = sum.get("monitors", {}) as Dictionary
	var rtags: Dictionary = sum.get("realm_tags", {}) as Dictionary
	var lines: Array[String] = [
		"PerfTelemetryHud [slot %d]: %s (enabled=%s, suppressed=%s) | Grade=%s | %.1f FPS" % [
			player_slot,
			"VISIBLE" if bool(sum["visible"]) else "HIDDEN",
			str(bool(sum["enabled"])),
			str(bool(sum["suppressed"])),
			String(stats.get("budget_grade", PerfTelemetryHud.GRADE_GOLD_60FPS)),
			float(stats.get("fps_avg", 0.0)),
		],
		"  Frame ms: p50=%.2f | p95=%.2f | p99=%.2f | avg=%.2f | max=%.2f (%d/%d samples)" % [
			float(stats.get("p50_ms", 0.0)),
			float(stats.get("p95_ms", 0.0)),
			float(stats.get("p99_ms", 0.0)),
			float(stats.get("avg_ms", 0.0)),
			float(stats.get("max_ms", 0.0)),
			int(stats.get("sample_count", 0)),
			int(stats.get("window_capacity", 0)),
		],
		"  Monitors: mem=%.1f MB | orphans=%d | obj=%d | draw=%d | realm=%s (chunks=%d, pillars=%d)" % [
			float(mons.get("static_mem_mb", 0.0)),
			int(mons.get("orphan_nodes", 0)),
			int(mons.get("object_count", 0)),
			int(mons.get("draw_calls", 0)),
			String(rtags.get("realm_id", "unknown")),
			int(rtags.get("chunk_count", 0)),
			int(rtags.get("active_sim_pillars", 0)),
		],
	]
	sum["state_hash"] = String(sum.get("state_digest", ""))
	return {
		"ok": true,
		"lines": lines,
		"data": sum,
	}


func _cmd_l10n(args: Array[String], _c: DevConsole) -> Dictionary:
	if l10n_bridge == null:
		return {"ok": false, "error": "L10nRuntimeBridge not mounted"}
	var sub := args[0].strip_edges().to_lower() if not args.is_empty() else "status"
	var switch_res: Dictionary = {}
	match sub:
		"status":
			pass
		"en":
			switch_res = set_active_locale(L10nRuntimeBridgeT.DEFAULT_LOCALE)
		"pseudo":
			switch_res = set_active_locale(L10nRuntimeBridgeT.PSEUDO_LOCALE)
		"toggle":
			switch_res = toggle_active_locale()
		_:
			return {"ok": false, "error": "usage: l10n [status|en|pseudo|toggle]"}
	if not switch_res.is_empty() and not bool(switch_res.get("ok", false)):
		return {"ok": false, "error": String(switch_res.get("error", "locale switch failed"))}
	var cur_loc := get_active_locale()
	var key_cnt := l10n_bridge.table.key_count(cur_loc) if l10n_bridge.table != null else 0
	var bound_cnt := l10n_bridge.get_slot_binding_count(player_slot)
	var sw_cnt := l10n_bridge.get_slot_switch_count(player_slot)
	var sample_txt := tr_l10n("menu.new_game")
	var dig := l10n_bridge.state_digest()
	var lines: Array[String] = [
		"L10nRuntimeBridge [slot %d]: locale='%s' | keys=%d | bound_controls=%d | switches=%d" % [
			player_slot, cur_loc, key_cnt, bound_cnt, sw_cnt,
		],
		"  Sample('menu.new_game')='%s' | digest=%s" % [sample_txt, dig.substr(0, 12)],
	]
	return {
		"ok": true,
		"lines": lines,
		"data": {
			"player_slot": player_slot,
			"locale": cur_loc,
			"key_count": key_cnt,
			"bound_count": bound_cnt,
			"switch_count": sw_cnt,
			"rebound_count": int(switch_res.get("rebound_count", bound_cnt)),
			"sample": sample_txt,
			"state_digest": dig,
			"state_hash": dig,
		},
	}
