class_name MainMenu
extends Control
## Playable RealmGDX Main Menu (Step 4a / docs/UI_SCREENS.md / docs/UI_STYLE.md §9 step d).
##
## Screens:
##   - Title Screen: Continue (latest valid .rlmsav), New Game, Load Game, Settings, Credits, Quit
##     + right-hand Hearthfolk vellum world preview card over a deterministic dusk voxel valley panorama.
##   - New Game Wizard (M6): Theme -> Preset (6 canonical presets + seed + forecast) -> Customise
##     (275 schema knobs + GameSession.validate_config_overrides) -> Watch & Jump (live Chronicle map +
##     event cards with why() & postcards) -> Spawn Picker (multiplayer-ready per-slot settlement &
##     deterministic backgrounds) -> emits `start_world(session_config)`.
##   - Load Game: discovers & inspects `.rlmsav` files via `SaveGame.validate_file`, quarantining corrupt
##     files cleanly and emitting `load_world(save_path, header)`.
##   - Settings: 100% data-driven from `ClientPrefsStore` (35 prefs: 29 per_player + 6 host) + `InputBinder`
##     keybind display/rebinding across Audio, Controls, Display, Accessibility, and Gameplay/Save tabs.
##   - Credits: reads and renders live `CREDITS.md`.
##
## Strictly MULTIPLAYER_READY: all player state is parameterized by `player_slot: int` (ZERO singletons).
## Strictly InputMap-driven: ZERO raw `KEY_*` checks; ZERO raw `randf()`/`randi()`.

signal start_world(session_config: Dictionary)
signal load_world(save_path: String, header: Dictionary)
signal prefs_changed(slot: int, key: String, value: Variant)
signal screen_changed(screen_name: String)
signal theme_selected(theme_id: String, pack: Dictionary)
signal coop_lobby_updated(telemetry: Dictionary)
signal locale_changed(slot: int, locale: String, rebound_count: int)
signal quit_requested()

const STEAMPUNK_PACK_PATH := "res://themes/steampunk/steampunk_pack.gd"
const GRAPHICS_QUALITY_SCRIPT_PATH := "res://polish/graphics_quality.gd"
const L10nRuntimeBridgeT := preload("res://ui/l10n_runtime_bridge.gd")
const _VistaPropMatsT := preload("res://world/foliage/organic_prop_materials.gd")
const _VistaFoliageT := preload("res://world/foliage/organic_foliage_scatter.gd")

const SCREEN_TITLE := "title"
const SCREEN_NEW_GAME := "new_game"
const SCREEN_LOAD_GAME := "load_game"
const SCREEN_COOP := "coop"
const SCREEN_CODEX := "codex"
const SCREEN_SETTINGS := "settings"
const SCREEN_CREDITS := "credits"

const WIZARD_STEPS: Array[String] = ["theme", "preset", "customise", "watch", "spawn"]
const WIZARD_LABELS: Dictionary = {
	"theme": "Theme",
	"preset": "World Preset",
	"customise": "World Rules",
	"watch": "Watch History",
	"spawn": "Choose Origin",
}

const SETTINGS_TABS: Array[Dictionary] = [
	{"id": "graphics", "label": "Graphics & Performance", "groups": ["display", "camera"]},
	{"id": "audio", "label": "Audio", "groups": ["audio"]},
	{"id": "controls", "label": "Controls", "groups": ["input"]},
	{"id": "gameplay", "label": "Gameplay & Accessibility", "groups": ["gameplay", "accessibility", "save"]},
]

const SETTINGS_TAB_ALIASES: Dictionary = {
	"display": "graphics",
	"video": "graphics",
	"accessibility": "gameplay",
	"save": "gameplay",
}

const SETTINGS_GROUP_HEADERS: Dictionary = {
	"display": "Display",
	"camera": "Camera",
	"audio": "Volume Mix",
	"input": "Mouse, Controller & Hold Toggles",
	"gameplay": "Combat & Presentation",
	"accessibility": "Readability & Accessibility",
	"save": "Autosave",
}

const PREF_HUMAN_LABELS: Dictionary = {
	"audio.master_volume": "Master Volume",
	"audio.music_volume": "Music Volume",
	"audio.sfx_volume": "Sound Effects Volume",
	"audio.voice_volume": "Voice & Dialogue Volume",
	"audio.ambience_volume": "World Ambience Volume",
	"input.mouse_sensitivity": "Mouse Sensitivity",
	"input.invert_y": "Invert Look Y-Axis",
	"input.gamepad_deadzone": "Controller Stick Deadzone",
	"input.toggle_sprint": "Toggle Sprint",
	"input.toggle_crouch": "Toggle Crouch",
	"input.toggle_attack": "Toggle Heavy Attack",
	"input.toggle_block": "Toggle Guard / Block",
	"input.toggle_yield": "Toggle Surrender",
	"input.toggle_spell_radial": "Toggle Spell Wheel",
	"camera.perspective": "Default Camera View",
	"camera.fov_deg": "Field of View",
	"camera.head_bob": "First-Person Walk Bob",
	"display.render_distance": "Draw Distance",
	"display.window_mode": "Window Mode",
	"display.vsync": "Vertical Sync (VSync)",
	"display.ui_scale": "Interface Scale",
	"accessibility.text_size": "Text Size",
	"accessibility.motion_reduction": "Reduce Camera Motion",
	"accessibility.subtitles": "Dialogue Subtitles",
	"accessibility.bark_captions": "Ambient Voice Captions",
	"accessibility.caption_speaker_names": "Show Speaker Names",
	"accessibility.colour_blind_cues": "Colour-Vision Cues",
	"gameplay.combat_style": "Melee Combat Style",
	"gameplay.gore": "Blood & Gore Level",
	"save.autosave_slots": "Autosave History Limit",
	"save.autosave_interval_min": "Timed Autosave Interval",
	"save.autosave_min_gap_s": "Minimum Autosave Cooldown",
	"save.autosave_on_travel": "Autosave After Travel",
	"save.autosave_on_sleep": "Autosave After Resting",
	"save.autosave_on_dungeon_entry": "Autosave Before Dungeons",
}

const PREF_HUMAN_DOCS: Dictionary = {
	"audio.master_volume": "Overall sound volume across the entire realm.",
	"audio.music_volume": "Tavern lutes, travelling airs, and battle themes.",
	"audio.sfx_volume": "Footsteps, steel clashes, hearths, and interface sounds.",
	"audio.voice_volume": "Spoken dialogue and ambient townsfolk voices.",
	"audio.ambience_volume": "Wind, rain, woodland birdsong, and room tone.",
	"input.mouse_sensitivity": "How quickly the camera turns when moving the mouse.",
	"input.invert_y": "Reverses up and down camera look for mouse and controller.",
	"input.gamepad_deadzone": "Ignores slight thumbstick drift near centre.",
	"input.toggle_sprint": "Press once to sprint instead of holding the key down.",
	"input.toggle_crouch": "Press once to crouch instead of holding the key down.",
	"input.toggle_attack": "Press once to charge a heavy strike instead of holding.",
	"input.toggle_block": "Press once to raise or lower your guard.",
	"input.toggle_yield": "Press once to offer surrender without holding the key.",
	"input.toggle_spell_radial": "Press once to open or close the spell wheel.",
	"camera.perspective": "Choose between first-person immersion or an over-the-shoulder view.",
	"camera.fov_deg": "Vertical camera field of view in degrees.",
	"camera.head_bob": "Subtle vertical step sway while walking in first person.",
	"display.render_distance": "How far terrain and landmarks render into the distance (metres).",
	"display.window_mode": "Switch between windowed, borderless fullscreen, or exclusive fullscreen.",
	"display.vsync": "Matches frame output to your monitor refresh rate to prevent tearing.",
	"display.ui_scale": "Overall scale of menus and in-world banners.",
	"accessibility.text_size": "Adjusts book, dialogue, and menu text independently of screen scale.",
	"accessibility.motion_reduction": "Softens camera shake, sprint zoom, and walking head bob.",
	"accessibility.subtitles": "Displays readable subtitles for dialogue and narration.",
	"accessibility.bark_captions": "Shows brief captions for nearby townsfolk remarks and alarms.",
	"accessibility.caption_speaker_names": "Labels captions with who is speaking.",
	"accessibility.colour_blind_cues": "Adds distinct shapes and symbols alongside colour indicators.",
	"gameplay.combat_style": "Simple uses light tap and heavy hold; Directional aims swings with the mouse.",
	"gameplay.gore": "Controls visible battle stains and grim set dressing.",
	"save.autosave_slots": "How many rotating autosaves are kept for each journey.",
	"save.autosave_interval_min": "Minutes between timed autosaves (set to 0 to disable).",
	"save.autosave_min_gap_s": "Minimum seconds between consecutive automatic saves.",
	"save.autosave_on_travel": "Automatically save when arriving in a new settlement.",
	"save.autosave_on_sleep": "Automatically save after resting at an inn or hearth.",
	"save.autosave_on_dungeon_entry": "Automatically save before descending into a crypt or barrow.",
}

const PREF_ENUM_HUMAN_LABELS: Dictionary = {
	"first_person": "First Person",
	"third_person": "Third Person",
	"windowed": "Windowed",
	"borderless": "Borderless Fullscreen",
	"fullscreen": "Fullscreen",
	"off": "Off",
	"deuteranopia": "Deuteranopia",
	"protanopia": "Protanopia",
	"tritanopia": "Tritanopia",
	"high_contrast_symbols": "High-Contrast Symbols",
	"simple": "Simple",
	"directional": "Directional",
	"low": "Low",
	"full": "Full",
}

const GRAPHICS_QUALITY_OPTIONS: Array[String] = ["Low", "Medium", "High", "Ultra"]
const SHADOW_QUALITY_OPTIONS: Array[String] = ["Off", "Low", "Medium", "High"]
const FOLIAGE_DENSITY_OPTIONS: Array[String] = ["Low", "Medium", "High", "Ultra"]
const FPS_CAP_VALUES: Array[int] = [0, 30, 60, 90, 120, 144]
const FPS_CAP_LABELS: Array[String] = ["Uncapped", "30 FPS", "60 FPS", "90 FPS", "120 FPS", "144 FPS"]

@export var player_slot: int = 0
@export var is_host_caller: bool = true
@export var saves_root: String = ""
@export var prefs_dir: String = ""
@export var auto_quit_on_exit: bool = true
@export var enable_backdrop: bool = true

var input_binder: InputBinder
var prefs_store: ClientPrefsStore
var schema_config: M6SchemaConfig
var watch_mode: M6WatchMode
var spawn_picker: M6SpawnPicker
var theme_registry: ThemeRegistry
var active_theme_id: String = "fantasy"
var sound_bank: SoundBank = null
var l10n_bridge: L10nRuntimeBridge = null
var _ui_foley_count: int = 0

var current_screen: String = SCREEN_TITLE
var current_wizard_step: int = 1
var current_settings_tab: String = "graphics"
var advanced_world_rules_open: bool = false
var realm_tools_open: bool = false

var discovered_saves: Array[Dictionary] = []
var latest_valid_save: Dictionary = {}
var credits_text_loaded: String = ""
var credits_source_path: String = ""

var settings_widget_registry: Dictionary = {}
var graphics_widget_registry: Dictionary = {}
var graphics_settings: Dictionary = {
	"quality": "High",
	"shadow_quality": "High",
	"foliage_density": "High",
	"fps_cap": 60,
}
var schema_ui_handle: Dictionary = {}
var watch_ui_handle: Dictionary = {}
var spawn_ui_handle: Dictionary = {}

var _neutral_theme: Theme = null
var _vellum_theme: Theme = null
var _active_theme_ui: Theme = null
var _seed_roll_counter: int = 0
var _initialized: bool = false
var _last_viewport_h: int = 900

# UI nodes
var _backdrop: Control = null
var _backdrop_3d: Control = null
var _title_vignette: TextureRect = null
var _root_margin: MarginContainer = null
var _screen_host: Control = null

var _title_view: Control = null
var _title_hbox: HBoxContainer = null
var _nav_wrap: VBoxContainer = null
var _nav_panel: PanelContainer = null
var _nav_vb: VBoxContainer = null
var _card_wrap: VBoxContainer = null
var _title_eyebrow_lbl: Label = null
var _wordmark_lbl: Label = null
var _title_subtitle_lbl: Label = null
var _title_rule: HSeparator = null
var _locale_toggle_btn: Button = null
var _locale_pill_sb_en: StyleBoxFlat = null
var _locale_pill_sb_pseudo: StyleBoxFlat = null
var _watch_quick_btn: Button = null
var _custom_quick_btn: Button = null
var _quick_valley_btn: Button = null
var _quick_hamlet_btn: Button = null
var _quick_inn_btn: Button = null
var _quick_dungeon_btn: Button = null
var _continue_btn: Button = null
var _continue_sub_lbl: Label = null
var _new_game_btn: Button = null
var _load_btn: Button = null
var _coop_btn: Button = null
var _codex_btn: Button = null
var _settings_btn: Button = null
var _credits_btn: Button = null
var _quit_btn: Button = null
var _realm_tools_btn: Button = null
var _realm_tools_backdrop: Control = null
var _realm_tools_panel: PanelContainer = null
var _title_card_eyebrow: Label = null
var _title_card_title: Label = null
var _title_card_pitch: Label = null
var _title_card_stats: Label = null
var _title_card_latest: Label = null
var _title_footer_lbl: Label = null

var _new_game_view: PanelContainer = null
var _wizard_simple_row: HBoxContainer = null
var _wizard_simple_step1_lbl: Label = null
var _wizard_simple_step2_lbl: Label = null
var _wizard_advanced_toggle_btn: Button = null
var _wizard_advanced_bar: PanelContainer = null
var _wizard_step_btns: Array[Button] = []
var _wizard_body: Control = null
var _wizard_back_btn: Button = null
var _wizard_next_btn: Button = null
var _wizard_quick_begin_btn: Button = null
var _wizard_status_lbl: Label = null
var _seed_spin: SpinBox = null
var _preset_forecast_lbl: Label = null
var _preset_cards_buttons: Dictionary = {}
var _theme_cards_buttons: Dictionary = {}
var _theme_preview_panel: PanelContainer = null
var _theme_preview_eyebrow: Label = null
var _theme_preview_title: Label = null
var _theme_preview_desc: Label = null
var _theme_preview_meta: Label = null
var _theme_preview_swatches: HBoxContainer = null

var _load_view: PanelContainer = null
var _load_list_vb: VBoxContainer = null
var _load_summary_lbl: Label = null

var _settings_view: PanelContainer = null
var _settings_tab_btns: Dictionary = {}
var _settings_content_vb: VBoxContainer = null
var _settings_status_lbl: Label = null
var _settings_preview_lbl: Label = null
var _settings_group_sections: Dictionary = {}

var _credits_view: PanelContainer = null
var _credits_list_vb: VBoxContainer = null
var _credits_path_lbl: Label = null

var _coop_view: PanelContainer = null
var _coop_status_lbl: Label = null
var _coop_tick_btn: Button = null
var _coop_back_btn: Button = null
var coop_lobby_hud: CoopLobbyHud = null
var coop_transport: LoopbackTransport = null
var coop_host: CoopSessionHost = null
var coop_peer: CoopSessionClient = null
var _coop_scratch_dir: String = ""

var _codex_view: PanelContainer = null
var _codex_status_lbl: Label = null
var _codex_back_btn: Button = null
var _codex_host: Control = null
var codex_model: WorldCodexModel = null
var codex_screen: WorldCodexScreen = null
var _codex_chronicle: Object = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	ensure_initialized()


func _exit_tree() -> void:
	_teardown_3d_backdrop()
	teardown_coop_lobby_session()
	teardown_codex_view()
	teardown_l10n_bridge()
	sound_bank = null


func _teardown_3d_backdrop() -> void:
	if _backdrop_3d != null and is_instance_valid(_backdrop_3d):
		if _backdrop_3d.has_method(&"teardown"):
			_backdrop_3d.call(&"teardown")
		if _backdrop_3d.get_parent() != null:
			_backdrop_3d.get_parent().remove_child(_backdrop_3d)
		_backdrop_3d.free()
	_backdrop_3d = null


## Attaches an optional live SoundBank for menu UI foley clicks (non-owning, zero-orphan teardown).
func attach_sound_bank(sb: SoundBank) -> void:
	sound_bank = sb


func _play_menu_foley(action: StringName = &"button_click") -> Dictionary:
	if sound_bank == null or not is_instance_valid(sound_bank):
		return {"ok": false, "source": "none"}
	var was_muted := AudioServer.is_bus_mute(0)
	var s_val := schema_config.active_seed if schema_config != null else 42
	var rec := sound_bank.play_ui(action, s_val, player_slot, SoundBank.BUS_SFX, 0.0, 1.0)
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	if bool(rec.get("ok", false)) or rec.has("resolved_name"):
		_ui_foley_count += 1
	return rec


func get_menu_foley_count() -> int:
	return _ui_foley_count


## Idempotent setup so tests and scenes can configure paths before calling `ensure_initialized()`.
func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true

	var vp := get_viewport()
	if vp != null:
		var vs := vp.get_visible_rect().size
		if vs.y > 0.0:
			_last_viewport_h = int(round(vs.y))

	# 1. Core subsystems (strictly parameterized by player_slot, zero singletons)
	if prefs_store == null:
		prefs_store = ClientPrefsStore.new(true, "", prefs_dir)
		prefs_store.load_slot(player_slot)
		if is_host_caller:
			prefs_store.load_host()

	if input_binder == null:
		input_binder = InputBinder.new(true, "", prefs_dir)
		input_binder.load_slot(player_slot)
		input_binder.sync_from_client_prefs(player_slot, prefs_store)
		input_binder.apply_slot_to_input_map(player_slot)

	if schema_config == null:
		schema_config = M6SchemaConfig.new()
		schema_config.load_all()

	if watch_mode == null:
		watch_mode = M6WatchMode.new()

	if spawn_picker == null:
		spawn_picker = M6SpawnPicker.new()

	if l10n_bridge == null:
		l10n_bridge = L10nRuntimeBridgeT.new(null, true)
	if not l10n_bridge.locale_changed.is_connected(_on_l10n_locale_changed):
		l10n_bridge.locale_changed.connect(_on_l10n_locale_changed)

	if theme_registry == null:
		theme_registry = build_default_theme_registry()
	if theme_registry != null:
		if not theme_registry.has_pack(active_theme_id):
			var ids := registered_theme_ids()
			active_theme_id = ids[0] if not ids.is_empty() else "fantasy"
		if theme_registry.has_pack(active_theme_id):
			theme_registry.switch_theme(active_theme_id)
	schema_config.theme_id = active_theme_id

	# 2. Build live UiSkin themes ("neutral" for menu chrome + active theme skin)
	_load_graphics_settings()
	_rebuild_themes()

	# 3. Build scene hierarchy
	_build_root_layout()
	_apply_responsive_title_sizing()
	refresh_save_discovery()
	_refresh_credits_view()
	show_screen(SCREEN_TITLE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _initialized:
		_apply_responsive_title_sizing()


func _apply_responsive_title_sizing() -> void:
	if _root_margin == null or _nav_wrap == null:
		return
	var w := size.x
	var h := size.y
	var compact := (w > 1.0 and w < 1060.0)
	var tight_y := (h > 1.0 and h <= 760.0)
	var is_pseudo := (get_active_locale() == L10nRuntimeBridgeT.PSEUDO_LOCALE)
	var mx := 20 if compact else 56
	var my := 18 if (compact or tight_y) else 42
	_root_margin.add_theme_constant_override(&"margin_left", mx)
	_root_margin.add_theme_constant_override(&"margin_right", mx)
	_root_margin.add_theme_constant_override(&"margin_top", my)
	_root_margin.add_theme_constant_override(&"margin_bottom", my)
	if _title_hbox != null:
		_title_hbox.add_theme_constant_override(&"separation", 14 if compact else 32)
	if _nav_vb != null:
		_nav_vb.add_theme_constant_override(&"separation", 8 if (compact or tight_y) else 12)
	var nav_w := 372 if compact else (480 if is_pseudo else 432)
	_nav_wrap.custom_minimum_size = Vector2(nav_w, 0)
	if _wordmark_lbl != null:
		var wm_sz := 38 if is_pseudo else (48 if (compact or tight_y) else 64)
		if compact and is_pseudo:
			wm_sz = 30
		_wordmark_lbl.add_theme_font_size_override(&"font_size", wm_sz)
	var primary_btn_h := 38 if tight_y else 44
	var secondary_btn_h := 34 if tight_y else 40
	var primary_font_sz := 16 if is_pseudo else (19 if (compact or tight_y) else 22)
	var secondary_font_sz := 15 if is_pseudo else (17 if (compact or tight_y) else 19)
	if _continue_btn != null:
		_continue_btn.custom_minimum_size = Vector2(0, primary_btn_h)
		_continue_btn.add_theme_font_size_override(&"font_size", primary_font_sz)
	if _new_game_btn != null:
		_new_game_btn.custom_minimum_size = Vector2(0, primary_btn_h)
		_new_game_btn.add_theme_font_size_override(&"font_size", primary_font_sz)
	for b_sec: Button in [_load_btn, _settings_btn, _quit_btn]:
		if b_sec != null:
			b_sec.custom_minimum_size = Vector2(0, secondary_btn_h)
			b_sec.add_theme_font_size_override(&"font_size", secondary_font_sz)
	_sync_calm_title_copy()


# ------------------------------------------------------------------------------
# Live L10nRuntimeBridge Locale Switcher API (EN <-> PSEUDO +35%, 0-Orphan Teardown)
# ------------------------------------------------------------------------------

func get_active_locale() -> String:
	if l10n_bridge == null:
		return L10nRuntimeBridgeT.DEFAULT_LOCALE
	return l10n_bridge.get_slot_locale(player_slot)


## Switches the MainMenu UI locale live (`en` | `pseudo`) via L10nRuntimeBridge with zero clipping.
func set_locale(locale_id: String) -> Dictionary:
	ensure_initialized()
	if l10n_bridge == null:
		return {"ok": false, "slot_id": player_slot, "locale": "", "error": "L10nRuntimeBridge unavailable"}
	var res := l10n_bridge.set_slot_locale(player_slot, locale_id)
	if bool(res.get("ok", false)):
		_refresh_locale_toggle_chrome()
		_apply_responsive_title_sizing()
	return res


## Toggles MainMenu UI locale between English (`en`) and +35% Pseudo-Stress (`pseudo`).
func toggle_locale() -> Dictionary:
	ensure_initialized()
	if l10n_bridge == null:
		return {"ok": false, "slot_id": player_slot, "locale": "", "error": "L10nRuntimeBridge unavailable"}
	var res := l10n_bridge.toggle_slot_locale(player_slot)
	if bool(res.get("ok", false)):
		_refresh_locale_toggle_chrome()
		_apply_responsive_title_sizing()
	return res


## Audits all live L10n-bound MainMenu controls for 0 clipping, 0 overflow, uprightness & WCAG AA.
func audit_l10n_layout(viewport_size: Vector2 = Vector2.ZERO) -> Dictionary:
	ensure_initialized()
	if l10n_bridge == null:
		return {"ok": false, "error": "L10nRuntimeBridge unavailable"}
	var vp_sz := viewport_size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		var vp := get_viewport()
		if vp != null:
			vp_sz = vp.get_visible_rect().size
	return l10n_bridge.audit_bound_controls(player_slot, vp_sz)


## Restores canonical `en`, unbinds all menu controls cleanly & releases L10nRuntimeBridge (0 orphans).
func teardown_l10n_bridge() -> void:
	if l10n_bridge != null:
		if l10n_bridge.locale_changed.is_connected(_on_l10n_locale_changed):
			l10n_bridge.locale_changed.disconnect(_on_l10n_locale_changed)
		l10n_bridge.set_slot_locale(player_slot, L10nRuntimeBridgeT.DEFAULT_LOCALE)
		l10n_bridge.unbind_subtree(self)
		l10n_bridge.unbind_slot(player_slot)
		l10n_bridge.prune_dead_bindings()
		l10n_bridge = null


func _on_l10n_locale_changed(slot_id: int, locale: String, rebound_count: int) -> void:
	if slot_id != player_slot:
		return
	_refresh_locale_toggle_chrome()
	_sync_calm_title_copy()
	locale_changed.emit(player_slot, locale, rebound_count)


func _sync_calm_title_copy() -> void:
	if get_active_locale() != L10nRuntimeBridgeT.DEFAULT_LOCALE:
		return
	if _wordmark_lbl != null:
		_wordmark_lbl.text = "REALM"
	if _title_subtitle_lbl != null:
		_title_subtitle_lbl.text = "A realm that remembers what happened in it."
	if _continue_btn != null:
		_continue_btn.text = "Continue"
	if _new_game_btn != null:
		_new_game_btn.text = "New Journey"
	if _load_btn != null:
		_load_btn.text = "Load Journey"
	if _settings_btn != null:
		_settings_btn.text = "Settings"
	if _quit_btn != null:
		_quit_btn.text = "Quit"


func _refresh_locale_toggle_chrome() -> void:
	if _locale_toggle_btn == null or not is_instance_valid(_locale_toggle_btn):
		return
	var is_pseudo := (get_active_locale() == L10nRuntimeBridgeT.PSEUDO_LOCALE)
	_locale_toggle_btn.text = "PSEUDO +35%" if is_pseudo else "EN"
	var sb := _locale_pill_sb_pseudo if is_pseudo else _locale_pill_sb_en
	if sb != null:
		_locale_toggle_btn.add_theme_stylebox_override(&"normal", sb)
		_locale_toggle_btn.add_theme_stylebox_override(&"focus", sb)
	_locale_toggle_btn.add_theme_color_override(
		&"font_color",
		Color.html("#f0ca70") if is_pseudo else Color.html("#ede6d6")
	)


## Builds the canonical multi-theme ThemeRegistry (Fantasy + Prehistoric + optional Steampunk auto-discovery).
static func build_default_theme_registry() -> ThemeRegistry:
	var reg := ThemeRegistry.new()
	var fantasy_pack := FantasyThemeAdapter.build_pack()
	if not fantasy_pack.is_empty():
		reg.register_pack(fantasy_pack)
	PrehistoricThemePack.register_into(reg)
	if ResourceLoader.exists(STEAMPUNK_PACK_PATH):
		var sp_res: Variant = ResourceLoader.load(STEAMPUNK_PACK_PATH)
		if sp_res is Script:
			var sp_scr := sp_res as Script
			if sp_scr.has_method(&"register_into"):
				sp_scr.call(&"register_into", reg)
			elif sp_scr.has_method(&"build_pack"):
				var sp_pack: Variant = sp_scr.call(&"build_pack")
				if sp_pack is Dictionary and not (sp_pack as Dictionary).is_empty():
					reg.register_pack(sp_pack as Dictionary)
	if reg.has_pack("fantasy"):
		reg.switch_theme("fantasy")
	return reg


## Returns registered theme IDs in canonical display order (`fantasy`, `prehistoric`, then sorted extras).
func registered_theme_ids() -> Array[String]:
	if theme_registry == null:
		return ["fantasy"]
	var raw := theme_registry.list_pack_ids()
	var out: Array[String] = []
	for preferred: String in ["fantasy", "prehistoric", "steampunk"]:
		if preferred in raw:
			out.append(preferred)
	for tid: String in raw:
		if not (tid in out):
			out.append(tid)
	return out


func _effective_text_scale() -> float:
	var tscale := 1.0
	if prefs_store != null:
		var ts_v: Variant = prefs_store.get_pref(player_slot, "accessibility.text_size")
		if (ts_v is float or ts_v is int) and not (ts_v is bool):
			tscale = clampf(float(ts_v), 0.75, 1.50)
	return tscale


func _build_theme_ui_for_pack(pack: Dictionary, tscale: float = -1.0) -> Theme:
	var eff_scale := tscale if tscale > 0.0 else _effective_text_scale()
	var pid := String(pack.get("id", "fantasy"))
	if pid == "fantasy":
		return UiSkin.build_theme("hearthfolk", eff_scale, _last_viewport_h)
	var skin_v: Variant = pack.get("ui_skin", {})
	if skin_v is Dictionary and not (skin_v as Dictionary).is_empty():
		return UiSkin.build_theme_from_spec(skin_v as Dictionary, eff_scale, _last_viewport_h)
	return UiSkin.build_theme("hearthfolk", eff_scale, _last_viewport_h)


func _rebuild_themes() -> void:
	var tscale := _effective_text_scale()
	_neutral_theme = UiSkin.build_theme("neutral", tscale, _last_viewport_h)
	_vellum_theme = UiSkin.build_theme("hearthfolk", tscale, _last_viewport_h)
	if theme_registry != null and theme_registry.has_pack(active_theme_id):
		_active_theme_ui = _build_theme_ui_for_pack(theme_registry.get_pack(active_theme_id), tscale)
	else:
		_active_theme_ui = _vellum_theme
	theme = _neutral_theme
	if _title_view != null:
		var nav_panel := _title_view.find_child("NavPanel", true, false)
		if nav_panel is Control:
			(nav_panel as Control).theme = _neutral_theme
		_apply_title_cinematic_styles()
	if _realm_tools_panel != null and is_instance_valid(_realm_tools_panel):
		_realm_tools_panel.theme = _neutral_theme
	for p: PanelContainer in [_new_game_view, _load_view, _coop_view, _codex_view, _settings_view, _credits_view]:
		if p != null:
			p.theme = _neutral_theme
	if coop_lobby_hud != null and is_instance_valid(coop_lobby_hud):
		coop_lobby_hud.apply_skin("neutral", _last_viewport_h, tscale)
	if codex_screen != null and is_instance_valid(codex_screen):
		codex_screen.apply_skin(codex_screen.get_active_skin_id(), clampf(tscale * 0.86, 0.75, 1.30), _last_viewport_h)
	if _theme_preview_panel != null and is_instance_valid(_theme_preview_panel):
		_theme_preview_panel.theme = _active_theme_ui if _active_theme_ui != null else _vellum_theme


## Switches the active world theme live (updating ThemeRegistry, SchemaConfig, preview UiSkin, and Title card).
func select_theme(theme_id: String) -> Dictionary:
	ensure_initialized()
	var norm := theme_id.strip_edges().to_lower()
	if theme_registry == null or not theme_registry.has_pack(norm):
		return {"ok": false, "error": "unknown_theme:%s" % norm, "active_theme_id": active_theme_id}
	var sw := theme_registry.switch_theme(norm)
	if not bool(sw.get("ok", false)):
		return sw
	active_theme_id = norm
	schema_config.theme_id = norm
	var pack := theme_registry.get_pack(norm)
	_active_theme_ui = _build_theme_ui_for_pack(pack)
	if _title_view != null:
		var card_panel := _title_view.find_child("WorldPreviewCard", true, false)
		if card_panel is Control:
			(card_panel as Control).theme = _active_theme_ui
	_refresh_title_card()
	for tid_k in _theme_cards_buttons.keys():
		var b: Button = _theme_cards_buttons[tid_k]
		if is_instance_valid(b):
			var is_sel := (String(tid_k) == norm)
			b.set_pressed_no_signal(is_sel)
			b.text = "Active Theme" if is_sel else ("Select %s" % String(tid_k).capitalize())
	_refresh_wizard_theme_preview()
	if _wizard_status_lbl != null and is_instance_valid(_wizard_status_lbl) and current_wizard_step == 0:
		_wizard_status_lbl.text = "Active Theme: %s (%s)" % [String(pack.get("name", norm.capitalize())), norm]
	theme_selected.emit(norm, pack)
	var ui_skin_d: Dictionary = pack.get("ui_skin", {}) as Dictionary
	return {
		"ok": true,
		"theme_id": norm,
		"name": String(pack.get("name", norm)),
		"ui_skin_id": String(ui_skin_d.get("id", "")),
		"registry_hash": String(pack.get("registry_hash", "")),
	}


func _unhandled_input(event: InputEvent) -> void:
	if event == null:
		return
	if InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back"):
		if current_screen == SCREEN_TITLE and realm_tools_open:
			set_realm_tools_open(false)
			get_viewport().set_input_as_handled()
		elif current_screen == SCREEN_NEW_GAME and current_wizard_step > 0:
			if not advanced_world_rules_open and current_wizard_step == 1:
				show_screen(SCREEN_TITLE)
			elif not advanced_world_rules_open and current_wizard_step == 4:
				set_wizard_step(1)
			else:
				set_wizard_step(current_wizard_step - 1)
			get_viewport().set_input_as_handled()
		elif current_screen != SCREEN_TITLE:
			show_screen(SCREEN_TITLE)
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------------------------
# Public Navigation & Flow API
# ------------------------------------------------------------------------------

func is_realm_tools_open() -> bool:
	return realm_tools_open and _realm_tools_backdrop != null and is_instance_valid(_realm_tools_backdrop) and _realm_tools_backdrop.visible


func set_realm_tools_open(open_now: bool) -> bool:
	ensure_initialized()
	realm_tools_open = open_now
	if _realm_tools_backdrop != null and is_instance_valid(_realm_tools_backdrop):
		_realm_tools_backdrop.visible = open_now
	return is_realm_tools_open()


func toggle_realm_tools() -> bool:
	return set_realm_tools_open(not is_realm_tools_open())


func show_screen(screen_name: String) -> void:
	ensure_initialized()
	var prev_screen := current_screen
	if prev_screen == SCREEN_COOP and screen_name != SCREEN_COOP:
		teardown_coop_lobby_session()
	if prev_screen == SCREEN_CODEX and screen_name != SCREEN_CODEX:
		teardown_codex_view()
	if screen_name != SCREEN_TITLE:
		realm_tools_open = false
		if _realm_tools_backdrop != null and is_instance_valid(_realm_tools_backdrop):
			_realm_tools_backdrop.visible = false
	current_screen = screen_name
	if _title_vignette != null and is_instance_valid(_title_vignette):
		_title_vignette.visible = (screen_name == SCREEN_TITLE)
	if _title_view != null:
		_title_view.visible = (screen_name == SCREEN_TITLE)
	if _new_game_view != null:
		_new_game_view.visible = (screen_name == SCREEN_NEW_GAME)
	if _load_view != null:
		_load_view.visible = (screen_name == SCREEN_LOAD_GAME)
	if _coop_view != null:
		_coop_view.visible = (screen_name == SCREEN_COOP)
	if _codex_view != null:
		_codex_view.visible = (screen_name == SCREEN_CODEX)
	if _settings_view != null:
		_settings_view.visible = (screen_name == SCREEN_SETTINGS)
	if _credits_view != null:
		_credits_view.visible = (screen_name == SCREEN_CREDITS)

	match screen_name:
		SCREEN_TITLE:
			refresh_save_discovery()
			_refresh_title_card()
		SCREEN_NEW_GAME:
			set_wizard_step(current_wizard_step)
		SCREEN_LOAD_GAME:
			refresh_save_discovery()
		SCREEN_COOP:
			ensure_coop_lobby_session()
		SCREEN_CODEX:
			ensure_codex_mounted()
		SCREEN_SETTINGS:
			_refresh_settings_widgets()
			select_settings_tab(current_settings_tab)
		SCREEN_CREDITS:
			_refresh_credits_view()

	screen_changed.emit(screen_name)


func _slot_already_joined_in_watch() -> bool:
	if watch_mode == null or not M6WatchMode._is_live_chronicle(watch_mode.ch):
		return false
	if spawn_picker != null:
		var st := spawn_picker.get_slot_state(player_slot)
		if not (st.get("joined", {}) as Dictionary).is_empty():
			return true
	for pl in watch_mode.ch.players():
		if pl is Dictionary and int((pl as Dictionary).get("slot", -1)) == player_slot and bool((pl as Dictionary).get("active", false)):
			return true
	return false


func start_new_game_flow(step_idx: int = 1) -> void:
	ensure_initialized()
	if _slot_already_joined_in_watch():
		spawn_picker.reset_slots()
		watch_mode.ch = null
	current_wizard_step = clampi(step_idx, 0, WIZARD_STEPS.size() - 1)
	if current_wizard_step in [0, 2, 3]:
		advanced_world_rules_open = true
	else:
		advanced_world_rules_open = false
	show_screen(SCREEN_NEW_GAME)


func set_advanced_world_rules_open(open_now: bool) -> void:
	advanced_world_rules_open = open_now
	if _wizard_advanced_toggle_btn != null and is_instance_valid(_wizard_advanced_toggle_btn):
		_wizard_advanced_toggle_btn.set_pressed_no_signal(open_now)
	if _wizard_advanced_bar != null and is_instance_valid(_wizard_advanced_bar):
		_wizard_advanced_bar.visible = open_now
	_sync_wizard_chrome()


## Direct quick-launch into any playable world scene (`valley`, `hamlet`, `inn`) from the Title Screen.
func launch_world_scene(scene_id: String, extra_cfg: Dictionary = {}) -> Dictionary:
	ensure_initialized()
	var norm := scene_id.strip_edges().to_lower()
	if norm.is_empty():
		norm = "valley"
	var active_pack := theme_registry.get_pack(active_theme_id) if (theme_registry != null and theme_registry.has_pack(active_theme_id)) else {}
	schema_config.theme_id = active_theme_id
	var session_config := {
		"ok": true,
		"mode": "quick_launch",
		"scene": norm,
		"theme_id": active_theme_id,
		"theme_name": String(active_pack.get("name", active_theme_id.capitalize())),
		"theme_registry_hash": String(active_pack.get("registry_hash", "")),
		"preset": schema_config.active_preset_id,
		"seed": schema_config.active_seed,
		"overrides": schema_config.get_user_overrides(),
		"slot": player_slot,
	}
	for k in extra_cfg.keys():
		session_config[k] = extra_cfg[k]
	start_world.emit(session_config)
	return session_config


func set_wizard_step(step_idx: int) -> void:
	ensure_initialized()
	current_wizard_step = clampi(step_idx, 0, WIZARD_STEPS.size() - 1)
	if current_wizard_step in [0, 2, 3]:
		advanced_world_rules_open = true
	_sync_wizard_chrome()
	_rebuild_wizard_step_body()


func _sync_wizard_chrome() -> void:
	if _wizard_advanced_toggle_btn != null and is_instance_valid(_wizard_advanced_toggle_btn):
		_wizard_advanced_toggle_btn.set_pressed_no_signal(advanced_world_rules_open)
	if _wizard_advanced_bar != null and is_instance_valid(_wizard_advanced_bar):
		_wizard_advanced_bar.visible = advanced_world_rules_open
	for i in range(_wizard_step_btns.size()):
		var b: Button = _wizard_step_btns[i]
		b.set_pressed_no_signal(i == current_wizard_step)
	if _wizard_simple_step1_lbl != null and _wizard_simple_step2_lbl != null:
		var on_step2 := (current_wizard_step == 4)
		_wizard_simple_step1_lbl.modulate = Color(0.95, 0.88, 0.68, 1.0 if not on_step2 else 0.55)
		_wizard_simple_step2_lbl.modulate = Color(0.95, 0.88, 0.68, 1.0 if on_step2 else 0.55)
	if _wizard_quick_begin_btn != null:
		_wizard_quick_begin_btn.visible = (current_wizard_step == 1)
	if _wizard_back_btn != null:
		if not advanced_world_rules_open:
			_wizard_back_btn.text = "Back to Title" if current_wizard_step <= 1 else "Back to Presets"
		else:
			_wizard_back_btn.text = "Back to Title" if current_wizard_step == 0 else "Previous"
	if _wizard_next_btn != null:
		if not advanced_world_rules_open and current_wizard_step == 1:
			_wizard_next_btn.text = "Choose Origin"
		else:
			match current_wizard_step:
				0: _wizard_next_btn.text = "Choose World Preset"
				1: _wizard_next_btn.text = "Customise Rules"
				2: _wizard_next_btn.text = "Watch History"
				3: _wizard_next_btn.text = "Choose Origin"
				4: _wizard_next_btn.text = "Begin Journey"


func select_preset(preset_id: String) -> Dictionary:
	ensure_initialized()
	var res := schema_config.apply_preset(preset_id)
	if bool(res.get("ok", false)):
		_refresh_title_card()
		for pid in _preset_cards_buttons.keys():
			var b: Button = _preset_cards_buttons[pid]
			if is_instance_valid(b):
				b.button_pressed = (String(pid) == preset_id)
		_update_preset_forecast_label()
	return res


func set_world_seed(seed_val: int) -> void:
	ensure_initialized()
	schema_config.active_seed = maxi(1, seed_val)
	if _seed_spin != null and is_instance_valid(_seed_spin):
		_seed_spin.value = float(schema_config.active_seed)
	_update_preset_forecast_label()


## Starts (or restarts) the live Chronicle Watch Mode world and advances `initial_years` so events populate.
func start_watch_world(initial_years: int = 5) -> Dictionary:
	ensure_initialized()
	var sets := schema_config.build_chronicle_sets()
	var res := watch_mode.start_world(
		schema_config.active_preset_id,
		schema_config.active_seed,
		sets,
		schema_config.schema_path,
		schema_config.get_preset_path()
	)
	if not bool(res.get("ok", false)):
		return res
	if initial_years > 0:
		watch_mode.step_years(initial_years)
	return {
		"ok": true,
		"error": "",
		"preset": schema_config.active_preset_id,
		"seed": schema_config.active_seed,
		"year": int(watch_mode.ch.get_year()),
		"state_hash": String(watch_mode.ch.state_hash()),
	}


## Prepares the Spawn Picker for `player_slot` from the active Watch Mode Chronicle (booting one if needed).
func prepare_spawn_picker() -> Dictionary:
	ensure_initialized()
	if not M6WatchMode._is_live_chronicle(watch_mode.ch) or _slot_already_joined_in_watch():
		spawn_picker.reset_slots()
		var booted := start_watch_world(5)
		if not bool(booted.get("ok", false)):
			return booted
	var roster := spawn_picker.inspect_settlements(watch_mode.ch)
	if roster.is_empty():
		return {"ok": false, "error": "no settlements available in Chronicle world"}
	var cur_state := spawn_picker.get_slot_state(player_slot)
	var sid := int(cur_state.get("settlement_id", 0))
	var found := false
	for r: Dictionary in roster:
		if int(r["id"]) == sid:
			found = true
			break
	if not found:
		sid = int((roster[0] as Dictionary)["id"])
	return spawn_picker.generate_backgrounds(watch_mode.ch, sid, player_slot)


## Finalizes New Game -> Spawn Picker -> `Chronicle.player_join` and emits `start_world(session_config)`.
func launch_new_world() -> Dictionary:
	ensure_initialized()
	if not M6WatchMode._is_live_chronicle(watch_mode.ch) or _slot_already_joined_in_watch():
		spawn_picker.reset_slots()
		var booted := start_watch_world(5)
		if not bool(booted.get("ok", false)):
			return booted

	var st := spawn_picker.get_slot_state(player_slot)
	var sid := int(st.get("settlement_id", 0))
	if sid <= 0:
		var prep := prepare_spawn_picker()
		if not bool(prep.get("ok", false)):
			return prep
		st = spawn_picker.get_slot_state(player_slot)
		sid = int(st.get("settlement_id", 0))
	var bg_id := String(st.get("selected_bg_id", ""))

	var val_sess := schema_config.validate_overrides_with_session()
	if not bool(val_sess.get("ok", false)):
		return {"ok": false, "error": "; ".join(val_sess.get("errors", []))}

	var join_res := spawn_picker.join_world(watch_mode.ch, player_slot, sid, bg_id, true)
	if not bool(join_res.get("ok", false)):
		return join_res

	var active_pack := theme_registry.get_pack(active_theme_id) if (theme_registry != null and theme_registry.has_pack(active_theme_id)) else {}
	schema_config.theme_id = active_theme_id
	var session_config := {
		"ok": true,
		"mode": "new_game",
		"scene": "valley",
		"theme_id": active_theme_id,
		"theme_name": String(active_pack.get("name", active_theme_id.capitalize())),
		"theme_registry_hash": String(active_pack.get("registry_hash", "")),
		"preset": schema_config.active_preset_id,
		"seed": schema_config.active_seed,
		"overrides": schema_config.get_user_overrides(),
		"chronicle_sets": schema_config.build_chronicle_sets(),
		"slot": player_slot,
		"settlement_id": sid,
		"settlement_name": String(join_res.get("settlement_name", "")),
		"background": (join_res.get("background", {}) as Dictionary).duplicate(true),
		"adopt_person": int(join_res.get("adopt_person", 0)),
		"person_id": int(join_res.get("person_id", 0)),
		"chronicle": watch_mode.ch,
		"state_hash": String(watch_mode.ch.state_hash()),
		"rule_report": String(watch_mode.ch.get_rule_report()),
		"join_receipt": join_res,
	}
	start_world.emit(session_config)
	return session_config


func trigger_continue() -> Dictionary:
	ensure_initialized()
	refresh_save_discovery()
	if latest_valid_save.is_empty():
		return {"ok": false, "error": "no valid save available"}
	var p := String(latest_valid_save.get("path", ""))
	var hdr: Dictionary = (latest_valid_save.get("header", {}) as Dictionary).duplicate(true)
	load_world.emit(p, hdr)
	return {"ok": true, "path": p, "header": hdr}


func trigger_load_save(save_path: String) -> Dictionary:
	ensure_initialized()
	var vr := SaveGame.validate_file(save_path)
	if not bool(vr.get("ok", false)):
		return {"ok": false, "error": String(vr.get("error", "corrupt save")), "code": String(vr.get("code", ""))}
	var env: Dictionary = vr.get("envelope", {})
	var hdr: Dictionary = (env.get("header", {}) as Dictionary).duplicate(true)
	load_world.emit(save_path, hdr)
	return {"ok": true, "path": save_path, "header": hdr}


func trigger_quit() -> void:
	quit_requested.emit()
	if auto_quit_on_exit and get_tree() != null:
		get_tree().quit(0)


# ------------------------------------------------------------------------------
# Save Discovery (SaveGame.validate_file across saves_root + world subdirs)
# ------------------------------------------------------------------------------

func _effective_saves_root() -> String:
	return saves_root if not saves_root.is_empty() else "user://saves"


func refresh_save_discovery() -> Array[Dictionary]:
	discovered_saves.clear()
	latest_valid_save = {}
	var root_dir := _effective_saves_root()
	var candidates := _collect_rlmsav_files(root_dir)
	var valid_list: Array[Dictionary] = []

	for path: String in candidates:
		var vr := SaveGame.validate_file(path)
		var ok := bool(vr.get("ok", false))
		var hdr: Dictionary = {}
		var player_count := 0
		if ok:
			var env: Dictionary = vr.get("envelope", {})
			hdr = (env.get("header", {}) as Dictionary).duplicate(true)
			player_count = int(hdr.get("player_slot_count", 0))
			var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
			if player_count <= 0 and chunks_by_tag.has("PSLT"):
				var pslt: Dictionary = chunks_by_tag["PSLT"]
				var decoded: Variant = pslt.get("decoded", {})
				if decoded is Dictionary and (decoded as Dictionary).get("slots") is Array:
					player_count = ((decoded as Dictionary)["slots"] as Array).size()
		var raw_kind: Variant = hdr.get("save_kind", 0)
		var kind_str := String(SaveGame.SAVE_KINDS.get(int(raw_kind), "manual")) if (raw_kind is int or raw_kind is float) else str(raw_kind)
		var entry := {
			"path": path,
			"filename": path.get_file(),
			"ok": ok,
			"code": str(vr.get("code", "")),
			"error": str(vr.get("error", "")),
			"mtime": int(vr.get("mtime", 0)),
			"serial": int(hdr.get("save_serial", vr.get("serial", 0))),
			"header": hdr,
			"label": str(hdr.get("label", path.get_file().get_basename())),
			"world_id": str(hdr.get("world_id", "")),
			"theme_id": str(hdr.get("theme_id", "fantasy")),
			"world_seed": int(hdr.get("world_seed", 0)),
			"tick": int(hdr.get("tick", 0)),
			"save_kind": kind_str,
			"ironman": int(hdr.get("ironman", 0)) != 0 if (hdr.get("ironman", false) is int) else bool(hdr.get("ironman", false)),
			"player_slot_count": player_count,
		}
		discovered_saves.append(entry)
		if ok:
			valid_list.append(entry)

	discovered_saves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["ok"]) != bool(b["ok"]):
			return bool(a["ok"])
		if int(a["mtime"]) != int(b["mtime"]):
			return int(a["mtime"]) > int(b["mtime"])
		if int(a["serial"]) != int(b["serial"]):
			return int(a["serial"]) > int(b["serial"])
		return String(a["path"]) < String(b["path"])
	)
	valid_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["mtime"]) != int(b["mtime"]):
			return int(a["mtime"]) > int(b["mtime"])
		if int(a["serial"]) != int(b["serial"]):
			return int(a["serial"]) > int(b["serial"])
		return String(a["path"]) < String(b["path"])
	)
	if not valid_list.is_empty():
		latest_valid_save = valid_list[0]

	_refresh_title_continue_state()
	_rebuild_load_list_ui()
	return discovered_saves


static func _collect_rlmsav_files(root_dir: String) -> Array[String]:
	var found: Array[String] = []
	if root_dir.is_empty():
		return found
	var d := DirAccess.open(root_dir)
	if d == null:
		return found
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item == "." or item == "..":
			item = d.get_next()
			continue
		var full := root_dir.path_join(item)
		if d.current_is_dir():
			var sub := DirAccess.open(full)
			if sub != null:
				sub.list_dir_begin()
				var sitem := sub.get_next()
				while sitem != "":
					if not sub.current_is_dir() and sitem.ends_with(".rlmsav"):
						found.append(full.path_join(sitem))
					sitem = sub.get_next()
				sub.list_dir_end()
		elif item.ends_with(".rlmsav"):
			found.append(full)
		item = d.get_next()
	d.list_dir_end()
	found.sort()
	return found


# ------------------------------------------------------------------------------
# Credits Loader (reads live CREDITS.md)
# ------------------------------------------------------------------------------

static func resolve_credits_path() -> String:
	var candidates: Array[String] = [
		DataRoot.dir().get_base_dir().path_join("CREDITS.md"),
		ProjectSettings.globalize_path("res://../CREDITS.md"),
		ProjectSettings.globalize_path("res://CREDITS.md"),
	]
	for p: String in candidates:
		if not p.is_empty() and FileAccess.file_exists(p):
			return p
	return ""


func load_credits_markdown() -> String:
	var path := resolve_credits_path()
	credits_source_path = path
	if path.is_empty():
		credits_text_loaded = "# Credits\n\nCREDITS.md not found."
		return credits_text_loaded
	credits_text_loaded = FileAccess.get_file_as_string(path)
	return credits_text_loaded


# ------------------------------------------------------------------------------
# Settings Tab & Persistence Helpers
# ------------------------------------------------------------------------------

func _load_graphics_settings() -> void:
	if prefs_store != null and prefs_store.has_pref("display.render_distance"):
		var rd := int(prefs_store.get_pref(player_slot, "display.render_distance"))
		if rd <= 128:
			graphics_settings["quality"] = "Low"
			graphics_settings["shadow_quality"] = "Low"
			graphics_settings["foliage_density"] = "Low"
		elif rd <= 192:
			graphics_settings["quality"] = "Medium"
			graphics_settings["shadow_quality"] = "Medium"
			graphics_settings["foliage_density"] = "Medium"
		elif rd <= 320:
			graphics_settings["quality"] = "High"
			graphics_settings["shadow_quality"] = "High"
			graphics_settings["foliage_density"] = "High"
		else:
			graphics_settings["quality"] = "Ultra"
			graphics_settings["shadow_quality"] = "High"
			graphics_settings["foliage_density"] = "Ultra"
	var cur_fps := Engine.max_fps
	if cur_fps in FPS_CAP_VALUES:
		graphics_settings["fps_cap"] = cur_fps


func _save_graphics_settings() -> void:
	# Graphics preferences persist cleanly through canonical ClientPrefsStore (zero unmapped files).
	pass


func _apply_graphics_settings() -> void:
	var fps_cap := int(graphics_settings.get("fps_cap", 60))
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = maxi(0, fps_cap)
		if prefs_store != null and prefs_store.has_pref("display.vsync"):
			var vs_on := bool(prefs_store.get_pref(player_slot, "display.vsync"))
			DisplayServer.window_set_vsync_mode(
				DisplayServer.VSYNC_ENABLED if vs_on else DisplayServer.VSYNC_DISABLED
			)
	# Optional dynamic bridge to Phase 2 GraphicsQuality singleton/helper if present.
	if ResourceLoader.exists(GRAPHICS_QUALITY_SCRIPT_PATH):
		var gq_res: Variant = ResourceLoader.load(GRAPHICS_QUALITY_SCRIPT_PATH)
		if gq_res is Script:
			var gq_scr := gq_res as Script
			var q_tier := String(graphics_settings.get("quality", "High")).to_lower()
			if gq_scr.has_method(&"apply_preset"):
				gq_scr.call(&"apply_preset", q_tier)
			elif gq_scr.has_method(&"set_quality_tier"):
				gq_scr.call(&"set_quality_tier", q_tier)


func set_graphics_quality_preset(preset_label: String) -> void:
	if not (preset_label in GRAPHICS_QUALITY_OPTIONS):
		return
	graphics_settings["quality"] = preset_label
	var rd_target := 256
	match preset_label:
		"Low":
			graphics_settings["shadow_quality"] = "Low"
			graphics_settings["foliage_density"] = "Low"
			rd_target = 128
		"Medium":
			graphics_settings["shadow_quality"] = "Medium"
			graphics_settings["foliage_density"] = "Medium"
			rd_target = 192
		"High":
			graphics_settings["shadow_quality"] = "High"
			graphics_settings["foliage_density"] = "High"
			rd_target = 256
		"Ultra":
			graphics_settings["shadow_quality"] = "High"
			graphics_settings["foliage_density"] = "Ultra"
			rd_target = 384
	if prefs_store != null and prefs_store.has_pref("display.render_distance"):
		prefs_store.set_pref(player_slot, "display.render_distance", rd_target, true, is_host_caller)
	_refresh_graphics_widgets()
	_refresh_settings_widgets()
	_apply_graphics_settings()


func select_settings_tab(tab_id: String) -> void:
	var norm := String(SETTINGS_TAB_ALIASES.get(tab_id, tab_id))
	if not _settings_tab_btns.has(norm) and not _settings_tab_btns.is_empty():
		norm = String(_settings_tab_btns.keys()[0])
	current_settings_tab = norm
	for tid in _settings_tab_btns.keys():
		(_settings_tab_btns[tid] as Button).set_pressed_no_signal(String(tid) == norm)
	for tid in _settings_group_sections.keys():
		(_settings_group_sections[tid] as Control).visible = (String(tid) == norm)


func apply_and_save_settings() -> Dictionary:
	ensure_initialized()
	var sres := prefs_store.save_slot(player_slot)
	var hres := {"ok": true}
	if is_host_caller:
		hres = prefs_store.save_host()
	_save_graphics_settings()
	_apply_graphics_settings()
	input_binder.sync_from_client_prefs(player_slot, prefs_store)
	input_binder.save_slot(player_slot)
	_rebuild_themes()
	_refresh_settings_preview()
	var ok := bool(sres.get("ok", false)) and bool(hres.get("ok", false))
	if _settings_status_lbl != null:
		_settings_status_lbl.text = "Settings saved." if ok else "Unable to save settings."
	return {"ok": ok, "slot_save": sres, "host_save": hres}


# ------------------------------------------------------------------------------
# Layout Construction
# ------------------------------------------------------------------------------

func _build_root_layout() -> void:
	_teardown_3d_backdrop()
	for child in get_children():
		child.queue_free()

	if enable_backdrop:
		if DisplayServer.get_name() != "headless":
			_backdrop_3d = _GoldenHourValleyVista3D.new()
			_backdrop_3d.name = "GoldenHourValleyVista3D"
			_backdrop_3d.set_anchors_preset(Control.PRESET_FULL_RECT)
			_backdrop_3d.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_backdrop_3d.rotation = 0.0
			add_child(_backdrop_3d)
			_backdrop = _backdrop_3d
		else:
			_backdrop = _DuskValleyBackdrop.new()
			_backdrop.name = "DuskValleyBackdrop"
			_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
			_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_backdrop)
	else:
		var bg := ColorRect.new()
		bg.color = Color.html("#100c09")
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)

	# Soft feathered left-edge cinematic vignette so borderless title typography floats
	# cleanly over the full-bleed animated golden-hour 3D valley vista.
	_title_vignette = _create_title_vignette()
	add_child(_title_vignette)

	_root_margin = MarginContainer.new()
	_root_margin.name = "RootMargin"
	_root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_margin.add_theme_constant_override(&"margin_left", 42)
	_root_margin.add_theme_constant_override(&"margin_right", 42)
	_root_margin.add_theme_constant_override(&"margin_top", 32)
	_root_margin.add_theme_constant_override(&"margin_bottom", 32)
	add_child(_root_margin)

	_screen_host = Control.new()
	_screen_host.name = "ScreenHost"
	_screen_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_margin.add_child(_screen_host)

	_build_title_view()
	_build_new_game_view()
	_build_load_view()
	_build_coop_view()
	_build_codex_view()
	_build_settings_view()
	_build_credits_view()


func _create_title_vignette() -> TextureRect:
	var grad := Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	grad.offsets = PackedFloat32Array([0.0, 0.28, 0.48, 1.0])
	grad.colors = PackedColorArray([
		Color(0.03, 0.025, 0.02, 0.74),
		Color(0.03, 0.025, 0.02, 0.36),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 8
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var tr := TextureRect.new()
	tr.name = "TitleCinematicVignette"
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.rotation = 0.0
	return tr


func _apply_title_cinematic_styles() -> void:
	if _nav_panel != null and is_instance_valid(_nav_panel):
		# Transparent borderless NavPanel (StyleBoxEmpty preserves >=26px content margin while
		# removing the dark-brown wallpaper box completely so the 3D vista fills the screen).
		var empty_panel := StyleBoxEmpty.new()
		empty_panel.content_margin_left = 28.0
		empty_panel.content_margin_right = 28.0
		empty_panel.content_margin_top = 28.0
		empty_panel.content_margin_bottom = 28.0
		_nav_panel.add_theme_stylebox_override(&"panel", empty_panel)

	if _wordmark_lbl != null and is_instance_valid(_wordmark_lbl):
		var wm_font := UiSkin.tracked_font(UiSkin.FONT_TITLE_CINZEL, 5)
		if wm_font != null:
			_wordmark_lbl.add_theme_font_override(&"font", wm_font)
		_wordmark_lbl.add_theme_color_override(&"font_color", Color.html("#f6ecd4"))
		_wordmark_lbl.add_theme_color_override(&"font_shadow_color", Color(0.02, 0.015, 0.01, 0.88))
		_wordmark_lbl.add_theme_constant_override(&"shadow_offset_x", 0)
		_wordmark_lbl.add_theme_constant_override(&"shadow_offset_y", 3)
		_wordmark_lbl.add_theme_constant_override(&"shadow_outline_size", 7)

	if _title_subtitle_lbl != null and is_instance_valid(_title_subtitle_lbl):
		var sub_font := UiSkin.load_font(UiSkin.FONT_BODY_ITALIC)
		if sub_font != null:
			_title_subtitle_lbl.add_theme_font_override(&"font", sub_font)
		_title_subtitle_lbl.add_theme_color_override(&"font_color", Color(0.91, 0.86, 0.75, 0.90))
		_title_subtitle_lbl.add_theme_color_override(&"font_shadow_color", Color(0.02, 0.015, 0.01, 0.78))
		_title_subtitle_lbl.add_theme_constant_override(&"shadow_offset_x", 0)
		_title_subtitle_lbl.add_theme_constant_override(&"shadow_offset_y", 2)
		_title_subtitle_lbl.add_theme_constant_override(&"shadow_outline_size", 4)

	if _title_rule != null and is_instance_valid(_title_rule):
		var hairline := StyleBoxFlat.new()
		hairline.bg_color = Color(0.86, 0.71, 0.41, 0.58)
		hairline.content_margin_top = 1.0
		hairline.content_margin_bottom = 0.0
		_title_rule.add_theme_stylebox_override(&"separator", hairline)

	if _continue_sub_lbl != null and is_instance_valid(_continue_sub_lbl):
		var csub_font := UiSkin.load_font(UiSkin.FONT_BODY_ITALIC)
		if csub_font != null:
			_continue_sub_lbl.add_theme_font_override(&"font", csub_font)
		_continue_sub_lbl.add_theme_color_override(&"font_color", Color(0.84, 0.77, 0.63, 0.86))
		_continue_sub_lbl.add_theme_color_override(&"font_shadow_color", Color(0.02, 0.015, 0.01, 0.75))
		_continue_sub_lbl.add_theme_constant_override(&"shadow_offset_x", 0)
		_continue_sub_lbl.add_theme_constant_override(&"shadow_offset_y", 1)

	var btn_font := UiSkin.tracked_font(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD, 2)
	var btn_normal := StyleBoxEmpty.new()
	btn_normal.content_margin_left = 14.0
	btn_normal.content_margin_right = 18.0
	btn_normal.content_margin_top = 6.0
	btn_normal.content_margin_bottom = 6.0

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color(0.88, 0.72, 0.38, 0.13)
	btn_hover.border_color = Color(0.94, 0.79, 0.46, 0.94)
	btn_hover.border_width_left = 3
	btn_hover.border_width_top = 0
	btn_hover.border_width_right = 0
	btn_hover.border_width_bottom = 0
	btn_hover.content_margin_left = 18.0
	btn_hover.content_margin_right = 18.0
	btn_hover.content_margin_top = 6.0
	btn_hover.content_margin_bottom = 6.0

	var btn_pressed := StyleBoxFlat.new()
	btn_pressed.bg_color = Color(0.88, 0.72, 0.38, 0.22)
	btn_pressed.border_color = Color(0.98, 0.86, 0.56, 1.0)
	btn_pressed.border_width_left = 3
	btn_pressed.border_width_top = 0
	btn_pressed.border_width_right = 0
	btn_pressed.border_width_bottom = 0
	btn_pressed.content_margin_left = 18.0
	btn_pressed.content_margin_right = 18.0
	btn_pressed.content_margin_top = 6.0
	btn_pressed.content_margin_bottom = 6.0

	var btn_focus := StyleBoxFlat.new()
	btn_focus.bg_color = Color(0.88, 0.72, 0.38, 0.08)
	btn_focus.border_color = Color(0.90, 0.75, 0.43, 0.76)
	btn_focus.border_width_left = 2
	btn_focus.border_width_top = 0
	btn_focus.border_width_right = 0
	btn_focus.border_width_bottom = 0
	btn_focus.content_margin_left = 16.0
	btn_focus.content_margin_right = 18.0
	btn_focus.content_margin_top = 6.0
	btn_focus.content_margin_bottom = 6.0

	for b: Button in [_continue_btn, _new_game_btn, _load_btn, _settings_btn, _quit_btn]:
		if b == null or not is_instance_valid(b):
			continue
		var is_primary := (b == _continue_btn or b == _new_game_btn)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.theme_type_variation = &""
		if btn_font != null:
			b.add_theme_font_override(&"font", btn_font)
		b.add_theme_stylebox_override(&"normal", btn_normal)
		b.add_theme_stylebox_override(&"disabled", btn_normal)
		b.add_theme_stylebox_override(&"hover", btn_hover)
		b.add_theme_stylebox_override(&"pressed", btn_pressed)
		b.add_theme_stylebox_override(&"focus", btn_focus)
		b.add_theme_color_override(&"font_color", Color.html("#f5ebd2") if is_primary else Color.html("#e1d8c5"))
		b.add_theme_color_override(&"font_hover_color", Color.html("#ffe8aa"))
		b.add_theme_color_override(&"font_pressed_color", Color.html("#fff3cf"))
		b.add_theme_color_override(&"font_focus_color", Color.html("#ffe8aa"))
		b.add_theme_color_override(&"font_disabled_color", Color(0.75, 0.70, 0.62, 0.45))
		b.add_theme_color_override(&"font_outline_color", Color(0.02, 0.015, 0.01, 0.74))
		b.add_theme_constant_override(&"outline_size", 2)


func _build_title_view() -> void:
	var root_ctl := Control.new()
	root_ctl.name = "TitleView"
	root_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctl.rotation = 0.0
	_screen_host.add_child(root_ctl)
	_title_view = root_ctl

	var hb := HBoxContainer.new()
	hb.name = "TitleColumns"
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override(&"separation", 36)
	hb.rotation = 0.0
	root_ctl.add_child(hb)
	_title_hbox = hb

	# Left column: Borderless floating cinematic serif title & actions over soft twilight vignette
	var nav_wrap := VBoxContainer.new()
	nav_wrap.name = "NavColumnWrap"
	nav_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav_wrap.custom_minimum_size = Vector2(432, 0)
	nav_wrap.rotation = 0.0
	hb.add_child(nav_wrap)
	_nav_wrap = nav_wrap

	var nav := PanelContainer.new()
	nav.name = "NavPanel"
	nav.theme = _neutral_theme
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.rotation = 0.0
	nav_wrap.add_child(nav)
	_nav_panel = nav

	var nav_vb := VBoxContainer.new()
	nav_vb.name = "NavButtonStack"
	nav_vb.add_theme_constant_override(&"separation", 10)
	nav_vb.rotation = 0.0
	nav.add_child(nav_vb)
	_nav_vb = nav_vb

	var eyebrow := Label.new()
	eyebrow.name = "TitleEyebrowLabel"
	eyebrow.text = ""
	eyebrow.theme_type_variation = &"SectionLabel"
	eyebrow.visible = false
	eyebrow.rotation = 0.0
	nav_vb.add_child(eyebrow)
	_title_eyebrow_lbl = eyebrow

	var title_lbl := Label.new()
	title_lbl.name = "WordmarkTitle"
	title_lbl.text = "REALM"
	title_lbl.theme_type_variation = &"TitleLabel"
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override(&"font_size", 64)
	title_lbl.rotation = 0.0
	nav_vb.add_child(title_lbl)
	_wordmark_lbl = title_lbl

	var rule_top := HSeparator.new()
	rule_top.name = "TitleGoldRule"
	rule_top.custom_minimum_size = Vector2(210, 2)
	rule_top.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule_top.rotation = 0.0
	nav_vb.add_child(rule_top)
	_title_rule = rule_top

	var sub_lbl := Label.new()
	sub_lbl.name = "TitleSubtitleLabel"
	sub_lbl.text = "A realm that remembers what happened in it."
	sub_lbl.theme_type_variation = &"SubtitleLabel"
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_lbl.add_theme_font_size_override(&"font_size", 17)
	sub_lbl.rotation = 0.0
	nav_vb.add_child(sub_lbl)
	_title_subtitle_lbl = sub_lbl

	var nav_gap := Control.new()
	nav_gap.custom_minimum_size = Vector2(0, 14)
	nav_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_gap.rotation = 0.0
	nav_vb.add_child(nav_gap)

	# 1. Continue (ONLY visible when a valid save exists)
	_continue_btn = Button.new()
	_continue_btn.name = "ContinueButton"
	_continue_btn.text = "Continue"
	_continue_btn.tooltip_text = "Resume your latest journey right where you left off."
	_continue_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_continue_btn.custom_minimum_size = Vector2(0, 44)
	_continue_btn.rotation = 0.0
	_continue_btn.visible = false
	_continue_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		trigger_continue())
	nav_vb.add_child(_continue_btn)

	_continue_sub_lbl = Label.new()
	_continue_sub_lbl.name = "ContinueSubLabel"
	_continue_sub_lbl.text = ""
	_continue_sub_lbl.theme_type_variation = &"SubtitleLabel"
	_continue_sub_lbl.add_theme_font_size_override(&"font_size", 14)
	_continue_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_continue_sub_lbl.rotation = 0.0
	_continue_sub_lbl.visible = false
	nav_vb.add_child(_continue_sub_lbl)

	# 2. New Journey
	_new_game_btn = Button.new()
	_new_game_btn.name = "NewGameButton"
	_new_game_btn.text = "New Journey"
	_new_game_btn.tooltip_text = "Begin a new journey in a living medieval valley."
	_new_game_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_new_game_btn.custom_minimum_size = Vector2(0, 44)
	_new_game_btn.rotation = 0.0
	_new_game_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		start_new_game_flow(1))
	nav_vb.add_child(_new_game_btn)

	# 3. Load Journey
	_load_btn = Button.new()
	_load_btn.name = "LoadGameButton"
	_load_btn.text = "Load Journey"
	_load_btn.tooltip_text = "Choose a previously saved journey."
	_load_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_load_btn.custom_minimum_size = Vector2(0, 40)
	_load_btn.rotation = 0.0
	_load_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		show_screen(SCREEN_LOAD_GAME))
	nav_vb.add_child(_load_btn)

	# 4. Settings
	_settings_btn = Button.new()
	_settings_btn.name = "SettingsButton"
	_settings_btn.text = "Settings"
	_settings_btn.tooltip_text = "Adjust graphics, audio, controls, and accessibility."
	_settings_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_btn.custom_minimum_size = Vector2(0, 40)
	_settings_btn.rotation = 0.0
	_settings_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		show_screen(SCREEN_SETTINGS))
	nav_vb.add_child(_settings_btn)

	# 5. Quit
	_quit_btn = Button.new()
	_quit_btn.name = "QuitButton"
	_quit_btn.text = "Quit"
	_quit_btn.tooltip_text = "Return to desktop."
	_quit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quit_btn.custom_minimum_size = Vector2(0, 40)
	_quit_btn.rotation = 0.0
	_quit_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		trigger_quit())
	nav_vb.add_child(_quit_btn)

	# Open atmospheric breathing space on the right (no mobile-ad promo card!)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.rotation = 0.0
	hb.add_child(spacer)

	# Hidden-by-default "Realm Tools" trigger (kept in scene tree for programmatic/test API,
	# never shown as test-build chrome on the live Title Screen!)
	var tools_corner := MarginContainer.new()
	tools_corner.name = "RealmToolsCorner"
	tools_corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tools_corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tools_corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tools_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools_corner.rotation = 0.0
	root_ctl.add_child(tools_corner)

	_realm_tools_btn = Button.new()
	_realm_tools_btn.name = "RealmToolsButton"
	_realm_tools_btn.text = "Realm Tools"
	_realm_tools_btn.tooltip_text = "Direct realm travel, World Codex, Co-op Lobby, Credits, and language tools."
	_realm_tools_btn.custom_minimum_size = Vector2(114, 28)
	_realm_tools_btn.visible = false
	_realm_tools_btn.rotation = 0.0
	_realm_tools_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		toggle_realm_tools())
	tools_corner.add_child(_realm_tools_btn)

	# Hidden-by-default Realm Tools modal/drawer holding direct realm entries, Codex, Co-op, Credits & L10n
	_build_realm_tools_modal(root_ctl)

	_apply_title_cinematic_styles()
	_bind_title_l10n_controls()
	_refresh_locale_toggle_chrome()
	_sync_calm_title_copy()
	_refresh_title_card()


func _build_realm_tools_modal(parent: Control) -> void:
	_realm_tools_backdrop = Control.new()
	_realm_tools_backdrop.name = "RealmToolsModal"
	_realm_tools_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_realm_tools_backdrop.visible = false
	_realm_tools_backdrop.rotation = 0.0
	parent.add_child(_realm_tools_backdrop)

	var dim := ColorRect.new()
	dim.name = "RealmToolsDim"
	dim.color = Color(0.04, 0.03, 0.02, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.rotation = 0.0
	_realm_tools_backdrop.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.rotation = 0.0
	_realm_tools_backdrop.add_child(center)

	_realm_tools_panel = PanelContainer.new()
	_realm_tools_panel.name = "RealmToolsPanel"
	_realm_tools_panel.theme = _neutral_theme
	_realm_tools_panel.custom_minimum_size = Vector2(540, 0)
	_realm_tools_panel.rotation = 0.0
	center.add_child(_realm_tools_panel)

	var vb := VBoxContainer.new()
	vb.name = "RealmToolsColumn"
	vb.add_theme_constant_override(&"separation", 10)
	vb.rotation = 0.0
	_realm_tools_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 10)
	hdr.rotation = 0.0
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "REALM TOOLS"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override(&"font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.rotation = 0.0
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.name = "CloseRealmToolsButton"
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(88, 30)
	close_btn.rotation = 0.0
	close_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		set_realm_tools_open(false))
	hdr.add_child(close_btn)

	var sep1 := HSeparator.new()
	sep1.rotation = 0.0
	vb.add_child(sep1)

	var realms_lbl := Label.new()
	realms_lbl.text = "DIRECT REALM ENTRY"
	realms_lbl.theme_type_variation = &"SectionLabel"
	realms_lbl.rotation = 0.0
	vb.add_child(realms_lbl)

	var realms_grid := GridContainer.new()
	realms_grid.columns = 2
	realms_grid.add_theme_constant_override(&"h_separation", 10)
	realms_grid.add_theme_constant_override(&"v_separation", 8)
	realms_grid.rotation = 0.0
	vb.add_child(realms_grid)

	_quick_valley_btn = Button.new()
	_quick_valley_btn.name = "QuickValleyButton"
	_quick_valley_btn.text = "The Living Valley"
	_quick_valley_btn.theme_type_variation = &"PrimaryButton"
	_quick_valley_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_valley_btn.custom_minimum_size = Vector2(0, 36)
	_quick_valley_btn.rotation = 0.0
	_quick_valley_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		set_realm_tools_open(false)
		launch_world_scene("valley"))
	realms_grid.add_child(_quick_valley_btn)

	_quick_hamlet_btn = Button.new()
	_quick_hamlet_btn.name = "QuickHamletButton"
	_quick_hamlet_btn.text = "Belorgard Hamlet"
	_quick_hamlet_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_hamlet_btn.custom_minimum_size = Vector2(0, 36)
	_quick_hamlet_btn.rotation = 0.0
	_quick_hamlet_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		set_realm_tools_open(false)
		launch_world_scene("hamlet"))
	realms_grid.add_child(_quick_hamlet_btn)

	_quick_inn_btn = Button.new()
	_quick_inn_btn.name = "QuickInnButton"
	_quick_inn_btn.text = "The Sunken Flagon"
	_quick_inn_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_inn_btn.custom_minimum_size = Vector2(0, 36)
	_quick_inn_btn.rotation = 0.0
	_quick_inn_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		set_realm_tools_open(false)
		launch_world_scene("inn"))
	realms_grid.add_child(_quick_inn_btn)

	_quick_dungeon_btn = Button.new()
	_quick_dungeon_btn.name = "QuickDungeonButton"
	_quick_dungeon_btn.text = "The Sunken Vault"
	_quick_dungeon_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_dungeon_btn.custom_minimum_size = Vector2(0, 36)
	_quick_dungeon_btn.rotation = 0.0
	_quick_dungeon_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		set_realm_tools_open(false)
		launch_world_scene("dungeon"))
	realms_grid.add_child(_quick_dungeon_btn)

	var sep2 := HSeparator.new()
	sep2.rotation = 0.0
	vb.add_child(sep2)

	var comp_lbl := Label.new()
	comp_lbl.text = "COMPENDIUM, CO-OP & CHRONICLE"
	comp_lbl.theme_type_variation = &"SectionLabel"
	comp_lbl.rotation = 0.0
	vb.add_child(comp_lbl)

	var extras_grid := GridContainer.new()
	extras_grid.columns = 2
	extras_grid.add_theme_constant_override(&"h_separation", 10)
	extras_grid.add_theme_constant_override(&"v_separation", 8)
	extras_grid.rotation = 0.0
	vb.add_child(extras_grid)

	_codex_btn = Button.new()
	_codex_btn.name = "CodexButton"
	_codex_btn.text = "World Codex"
	_codex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_btn.custom_minimum_size = Vector2(0, 34)
	_codex_btn.rotation = 0.0
	_codex_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"parchment_turn")
		set_realm_tools_open(false)
		show_screen(SCREEN_CODEX))
	extras_grid.add_child(_codex_btn)

	_coop_btn = Button.new()
	_coop_btn.name = "CoopButton"
	_coop_btn.text = "Co-op Lobby"
	_coop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coop_btn.custom_minimum_size = Vector2(0, 34)
	_coop_btn.rotation = 0.0
	_coop_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		set_realm_tools_open(false)
		show_screen(SCREEN_COOP))
	extras_grid.add_child(_coop_btn)

	_watch_quick_btn = Button.new()
	_watch_quick_btn.name = "WatchHistoryQuickButton"
	_watch_quick_btn.text = "Watch History First"
	_watch_quick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_watch_quick_btn.custom_minimum_size = Vector2(0, 34)
	_watch_quick_btn.rotation = 0.0
	_watch_quick_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		set_realm_tools_open(false)
		start_new_game_flow(3))
	extras_grid.add_child(_watch_quick_btn)

	_custom_quick_btn = Button.new()
	_custom_quick_btn.name = "CustomRulesQuickButton"
	_custom_quick_btn.text = "Customise World Rules"
	_custom_quick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_custom_quick_btn.custom_minimum_size = Vector2(0, 34)
	_custom_quick_btn.rotation = 0.0
	_custom_quick_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		set_realm_tools_open(false)
		start_new_game_flow(2))
	extras_grid.add_child(_custom_quick_btn)

	_credits_btn = Button.new()
	_credits_btn.name = "CreditsButton"
	_credits_btn.text = "Credits"
	_credits_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_btn.custom_minimum_size = Vector2(0, 34)
	_credits_btn.rotation = 0.0
	_credits_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"parchment_turn")
		set_realm_tools_open(false)
		show_screen(SCREEN_CREDITS))
	extras_grid.add_child(_credits_btn)

	_locale_pill_sb_en = StyleBoxFlat.new()
	_locale_pill_sb_en.bg_color = Color.html("#1b1510")
	_locale_pill_sb_en.border_color = Color.html("#9e7a47")
	_locale_pill_sb_en.set_border_width_all(1)
	_locale_pill_sb_en.set_corner_radius_all(3)
	_locale_pill_sb_en.content_margin_left = 10.0
	_locale_pill_sb_en.content_margin_right = 10.0
	_locale_pill_sb_en.content_margin_top = 4.0
	_locale_pill_sb_en.content_margin_bottom = 4.0

	_locale_pill_sb_pseudo = StyleBoxFlat.new()
	_locale_pill_sb_pseudo.bg_color = Color.html("#2a2011")
	_locale_pill_sb_pseudo.border_color = Color.html("#f0ca70")
	_locale_pill_sb_pseudo.set_border_width_all(1)
	_locale_pill_sb_pseudo.set_corner_radius_all(3)
	_locale_pill_sb_pseudo.content_margin_left = 10.0
	_locale_pill_sb_pseudo.content_margin_right = 10.0
	_locale_pill_sb_pseudo.content_margin_top = 4.0
	_locale_pill_sb_pseudo.content_margin_bottom = 4.0

	var locale_pill_hover := StyleBoxFlat.new()
	locale_pill_hover.bg_color = Color.html("#2d2318")
	locale_pill_hover.border_color = Color.html("#d4b06a")
	locale_pill_hover.set_border_width_all(1)
	locale_pill_hover.set_corner_radius_all(3)
	locale_pill_hover.content_margin_left = 10.0
	locale_pill_hover.content_margin_right = 10.0
	locale_pill_hover.content_margin_top = 4.0
	locale_pill_hover.content_margin_bottom = 4.0

	_locale_toggle_btn = Button.new()
	_locale_toggle_btn.name = "LocaleToggleButton"
	_locale_toggle_btn.text = "EN"
	_locale_toggle_btn.tooltip_text = "Toggle interface language between English and Pseudo-Localization layout preview."
	_locale_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_locale_toggle_btn.custom_minimum_size = Vector2(0, 34)
	_locale_toggle_btn.rotation = 0.0
	_locale_toggle_btn.add_theme_font_size_override(&"font_size", 13)
	_locale_toggle_btn.add_theme_color_override(&"font_color", Color.html("#ede6d6"))
	_locale_toggle_btn.add_theme_color_override(&"font_hover_color", Color.html("#f7e3a8"))
	_locale_toggle_btn.add_theme_stylebox_override(&"normal", _locale_pill_sb_en)
	_locale_toggle_btn.add_theme_stylebox_override(&"hover", locale_pill_hover)
	_locale_toggle_btn.add_theme_stylebox_override(&"pressed", _locale_pill_sb_pseudo)
	_locale_toggle_btn.add_theme_stylebox_override(&"focus", _locale_pill_sb_en)
	_locale_toggle_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		toggle_locale())
	extras_grid.add_child(_locale_toggle_btn)


func _bind_title_l10n_controls() -> void:
	if l10n_bridge == null:
		return
	if _wordmark_lbl != null:
		l10n_bridge.bind_control(player_slot, _wordmark_lbl, "menu.game_title")
	if _title_subtitle_lbl != null:
		l10n_bridge.bind_control(player_slot, _title_subtitle_lbl, "menu.subtitle")
	if _continue_btn != null:
		l10n_bridge.bind_control(player_slot, _continue_btn, "menu.continue")
	if _new_game_btn != null:
		l10n_bridge.bind_control(player_slot, _new_game_btn, "menu.new_game")
	if _load_btn != null:
		l10n_bridge.bind_control(player_slot, _load_btn, "menu.load_game")
	if _codex_btn != null:
		l10n_bridge.bind_control(player_slot, _codex_btn, "pause.world_codex")
	if _settings_btn != null:
		l10n_bridge.bind_control(player_slot, _settings_btn, "menu.settings")
	if _credits_btn != null:
		l10n_bridge.bind_control(player_slot, _credits_btn, "menu.credits")
	if _quit_btn != null:
		l10n_bridge.bind_control(player_slot, _quit_btn, "menu.quit")
	if _watch_quick_btn != null:
		l10n_bridge.bind_control(player_slot, _watch_quick_btn, "menu.new_game.watch_history")
	if _custom_quick_btn != null:
		l10n_bridge.bind_control(player_slot, _custom_quick_btn, "menu.new_game.customise_rules")


func _refresh_title_continue_state() -> void:
	if _continue_btn == null:
		return
	var has_valid := not latest_valid_save.is_empty()
	_continue_btn.disabled = not has_valid
	_continue_btn.visible = has_valid
	if _continue_sub_lbl != null:
		_continue_sub_lbl.visible = has_valid
	if has_valid:
		if l10n_bridge != null and _continue_sub_lbl != null:
			l10n_bridge.unbind_control(_continue_sub_lbl)
		var lbl := String(latest_valid_save.get("label", "Belorgard")).strip_edges()
		if lbl == "":
			lbl = "Belorgard"
		var tick_v := int(latest_valid_save.get("tick", 0))
		var day_num := maxi(1, (tick_v / 1440) + 1)
		if day_num <= 360:
			_continue_sub_lbl.text = "%s · Day %d" % [lbl, day_num]
		else:
			_continue_sub_lbl.text = "%s · %s" % [lbl, MenuFormat.format_calendar_tick(tick_v)]
	elif _continue_sub_lbl != null:
		if l10n_bridge != null:
			l10n_bridge.unbind_control(_continue_sub_lbl)
		_continue_sub_lbl.text = ""

	if _load_btn != null:
		if get_active_locale() == L10nRuntimeBridgeT.DEFAULT_LOCALE:
			_load_btn.text = "Load Journey"
		elif l10n_bridge != null:
			l10n_bridge.bind_control(player_slot, _load_btn, "menu.load_game")


func _refresh_title_card() -> void:
	# Kept as a compatibility no-op: the right-hand info-dump card has been removed
	# so the animated atmospheric dusk valley backdrop remains calm and uncluttered.
	pass


# ------------------------------------------------------------------------------
# New Game Wizard View (Theme -> Preset -> Customise -> Watch & Jump -> Spawn)
# ------------------------------------------------------------------------------

func _build_new_game_view() -> void:
	_new_game_view = PanelContainer.new()
	_new_game_view.name = "NewGameView"
	_new_game_view.theme = _neutral_theme
	_new_game_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_new_game_view.visible = false
	_new_game_view.rotation = 0.0
	_screen_host.add_child(_new_game_view)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 10)
	vb.rotation = 0.0
	_new_game_view.add_child(vb)

	# Streamlined 2-step header + optional Advanced World Rules drawer toggle
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 12)
	top.rotation = 0.0
	vb.add_child(top)

	var title := Label.new()
	title.text = "New Journey"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override(&"font_size", 26)
	title.rotation = 0.0
	top.add_child(title)

	_wizard_simple_row = HBoxContainer.new()
	_wizard_simple_row.name = "SimpleJourneySteps"
	_wizard_simple_row.add_theme_constant_override(&"separation", 10)
	_wizard_simple_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wizard_simple_row.rotation = 0.0
	top.add_child(_wizard_simple_row)

	_wizard_simple_step1_lbl = Label.new()
	_wizard_simple_step1_lbl.text = "1. Choose Your World"
	_wizard_simple_step1_lbl.theme_type_variation = &"SectionLabel"
	_wizard_simple_step1_lbl.rotation = 0.0
	_wizard_simple_row.add_child(_wizard_simple_step1_lbl)

	var step_arrow := Label.new()
	step_arrow.text = "·"
	step_arrow.theme_type_variation = &"SubtitleLabel"
	step_arrow.rotation = 0.0
	_wizard_simple_row.add_child(step_arrow)

	_wizard_simple_step2_lbl = Label.new()
	_wizard_simple_step2_lbl.text = "2. Choose Your Origin"
	_wizard_simple_step2_lbl.theme_type_variation = &"SectionLabel"
	_wizard_simple_step2_lbl.rotation = 0.0
	_wizard_simple_row.add_child(_wizard_simple_step2_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.rotation = 0.0
	top.add_child(sp)

	_wizard_advanced_toggle_btn = Button.new()
	_wizard_advanced_toggle_btn.name = "AdvancedWorldRulesButton"
	_wizard_advanced_toggle_btn.text = "Advanced World Rules"
	_wizard_advanced_toggle_btn.tooltip_text = "Optional: pick alternate world themes, fine-tune chronicle rules, or watch history unfold first."
	_wizard_advanced_toggle_btn.toggle_mode = true
	_wizard_advanced_toggle_btn.button_pressed = advanced_world_rules_open
	_wizard_advanced_toggle_btn.rotation = 0.0
	_wizard_advanced_toggle_btn.toggled.connect(func(on: bool) -> void:
		_play_menu_foley(&"button_click")
		set_advanced_world_rules_open(on))
	top.add_child(_wizard_advanced_toggle_btn)

	# Collapsible Advanced World Rules drawer (Theme · Preset · Customise · Watch History · Origin)
	_wizard_advanced_bar = PanelContainer.new()
	_wizard_advanced_bar.name = "AdvancedWorldRulesDrawer"
	_wizard_advanced_bar.theme_type_variation = &"InnerRecessPanel"
	_wizard_advanced_bar.visible = advanced_world_rules_open
	_wizard_advanced_bar.rotation = 0.0
	vb.add_child(_wizard_advanced_bar)

	var adv_row := HBoxContainer.new()
	adv_row.add_theme_constant_override(&"separation", 8)
	adv_row.rotation = 0.0
	_wizard_advanced_bar.add_child(adv_row)

	var adv_lbl := Label.new()
	adv_lbl.text = "ADVANCED:"
	adv_lbl.theme_type_variation = &"SectionLabel"
	adv_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	adv_lbl.rotation = 0.0
	adv_row.add_child(adv_lbl)

	_wizard_step_btns.clear()
	for i in range(WIZARD_STEPS.size()):
		var sk := WIZARD_STEPS[i]
		var sb := Button.new()
		sb.text = String(WIZARD_LABELS[sk])
		sb.toggle_mode = true
		sb.button_pressed = (i == current_wizard_step)
		sb.rotation = 0.0
		var idx := i
		sb.pressed.connect(func() -> void: set_wizard_step(idx))
		adv_row.add_child(sb)
		_wizard_step_btns.append(sb)

	var sep_top := HSeparator.new()
	sep_top.rotation = 0.0
	vb.add_child(sep_top)

	# Dynamic wizard body host
	_wizard_body = VBoxContainer.new()
	_wizard_body.name = "WizardBody"
	_wizard_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wizard_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wizard_body.rotation = 0.0
	vb.add_child(_wizard_body)

	var sep_bot := HSeparator.new()
	sep_bot.rotation = 0.0
	vb.add_child(sep_bot)

	# Footer action bar
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 10)
	foot.rotation = 0.0
	vb.add_child(foot)

	_wizard_back_btn = Button.new()
	_wizard_back_btn.text = "Back to Title"
	_wizard_back_btn.custom_minimum_size = Vector2(130, 36)
	_wizard_back_btn.rotation = 0.0
	_wizard_back_btn.pressed.connect(func() -> void:
		if not advanced_world_rules_open:
			if current_wizard_step <= 1:
				show_screen(SCREEN_TITLE)
			else:
				set_wizard_step(1)
		else:
			if current_wizard_step == 0:
				show_screen(SCREEN_TITLE)
			else:
				set_wizard_step(current_wizard_step - 1)
	)
	foot.add_child(_wizard_back_btn)

	_wizard_status_lbl = Label.new()
	_wizard_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wizard_status_lbl.theme_type_variation = &"SubtitleLabel"
	_wizard_status_lbl.rotation = 0.0
	foot.add_child(_wizard_status_lbl)

	_wizard_quick_begin_btn = Button.new()
	_wizard_quick_begin_btn.name = "WizardQuickBeginButton"
	_wizard_quick_begin_btn.text = "Begin Journey"
	_wizard_quick_begin_btn.theme_type_variation = &"PrimaryButton"
	_wizard_quick_begin_btn.custom_minimum_size = Vector2(150, 36)
	_wizard_quick_begin_btn.rotation = 0.0
	_wizard_quick_begin_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		var res := launch_new_world()
		if not bool(res.get("ok", false)):
			_wizard_status_lbl.text = "Could not begin journey: %s" % String(res.get("error", ""))
	)
	foot.add_child(_wizard_quick_begin_btn)

	_wizard_next_btn = Button.new()
	_wizard_next_btn.name = "WizardNextButton"
	_wizard_next_btn.text = "Choose Origin"
	_wizard_next_btn.theme_type_variation = &"PrimaryButton"
	_wizard_next_btn.custom_minimum_size = Vector2(160, 36)
	_wizard_next_btn.rotation = 0.0
	_wizard_next_btn.pressed.connect(func() -> void:
		if not advanced_world_rules_open and current_wizard_step == 1:
			set_wizard_step(4)
		elif current_wizard_step < WIZARD_STEPS.size() - 1:
			set_wizard_step(current_wizard_step + 1)
		else:
			var res := launch_new_world()
			if not bool(res.get("ok", false)):
				_wizard_status_lbl.text = "Could not begin journey: %s" % String(res.get("error", ""))
	)
	foot.add_child(_wizard_next_btn)


func _rebuild_wizard_step_body() -> void:
	if _wizard_body == null:
		return
	for c in _wizard_body.get_children():
		c.queue_free()
	schema_ui_handle.clear()
	watch_ui_handle.clear()
	spawn_ui_handle.clear()
	_preset_cards_buttons.clear()
	_theme_cards_buttons.clear()
	_theme_preview_panel = null
	_theme_preview_eyebrow = null
	_theme_preview_title = null
	_theme_preview_desc = null
	_theme_preview_meta = null
	_theme_preview_swatches = null

	match current_wizard_step:
		0:
			_build_wizard_theme_step()
		1:
			_build_wizard_preset_step()
		2:
			_build_wizard_customise_step()
		3:
			_build_wizard_watch_step()
		4:
			_build_wizard_spawn_step()


static func _extract_theme_swatch_hexes(pack: Dictionary) -> Array[String]:
	var ui_skin: Dictionary = pack.get("ui_skin", {}) as Dictionary
	var spec := UiSkin._resolve_spec_colors(ui_skin.duplicate(true)) if not ui_skin.is_empty() else UiSkin.get_skin_spec("hearthfolk")
	var out: Array[String] = []
	for k: String in ["ground_hex", "ink_hex", "accent_hex", "metal_hex"]:
		var hx := String(spec.get(k, "#888888"))
		if hx != "":
			out.append(hx)
	return out


static func _theme_tagline_for_pack(pack: Dictionary) -> String:
	var ui_skin: Dictionary = pack.get("ui_skin", {}) as Dictionary
	var motif := String(ui_skin.get("motif_note", "")).strip_edges()
	var pid := String(pack.get("id", "fantasy"))
	if pid == "fantasy":
		return "Low-fantasy medieval realms, eleven distinct cultures, coin markets, arcane & litany magic, and a living chronicle from foundation to ruin."
	if motif != "":
		return motif
	var wt: Dictionary = pack.get("world_terms", {}) as Dictionary
	var cur: Dictionary = pack.get("currency", {}) as Dictionary
	var mag: Dictionary = pack.get("magic", {}) as Dictionary
	return "%s governed by %s, %s exchange, and %s." % [
		String(wt.get("polity_plural", "realms")).capitalize(),
		String(wt.get("rule_system", "customs")),
		String(cur.get("mode", "barter")),
		String(mag.get("practice_name", "ritual traditions")),
	]


static func _add_swatch_strip(parent: Container, hexes: Array[String], compact_labels: bool = false) -> void:
	for c in parent.get_children():
		c.queue_free()
	var labels: Array[String] = ["Ground", "Ink", "Accent", "Metal"]
	for i in range(mini(hexes.size(), labels.size())):
		var sw_box := HBoxContainer.new()
		sw_box.add_theme_constant_override(&"separation", 5)
		sw_box.rotation = 0.0
		parent.add_child(sw_box)

		var chip := ColorRect.new()
		chip.color = Color.html(hexes[i])
		chip.custom_minimum_size = Vector2(16 if compact_labels else 18, 13 if compact_labels else 14)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.rotation = 0.0
		sw_box.add_child(chip)

		var lbl := Label.new()
		lbl.text = "%s %s" % [labels[i], hexes[i]]
		lbl.theme_type_variation = &"SubtitleLabel"
		lbl.add_theme_font_size_override(&"font_size", 12 if compact_labels else 13)
		lbl.rotation = 0.0
		sw_box.add_child(lbl)


func _build_wizard_theme_step() -> void:
	var theme_ids := registered_theme_ids()
	var cur_pack := theme_registry.get_pack(active_theme_id) if (theme_registry != null and theme_registry.has_pack(active_theme_id)) else {}
	_wizard_status_lbl.text = "Chosen Setting: %s" % String(cur_pack.get("name", active_theme_id.capitalize()))

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 12)
	vb.rotation = 0.0
	_wizard_body.add_child(vb)

	var intro := Label.new()
	intro.text = "Choose the world setting for your journey — each brings its own lands, trade, customs, and craft."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.rotation = 0.0
	vb.add_child(intro)

	var grid := HBoxContainer.new()
	grid.name = "ThemeCardGrid"
	var multi_three := theme_ids.size() >= 3
	grid.add_theme_constant_override(&"separation", 12 if multi_three else 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.rotation = 0.0
	vb.add_child(grid)

	_theme_cards_buttons.clear()
	for tid: String in theme_ids:
		var pack := theme_registry.get_pack(tid) if theme_registry != null else {}
		if pack.is_empty():
			continue
		var card_theme := _build_theme_ui_for_pack(pack)
		var card := PanelContainer.new()
		card.name = "ThemeCard_" + tid
		card.theme = card_theme
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.rotation = 0.0
		grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 6 if multi_three else 7)
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvb.rotation = 0.0
		card.add_child(cvb)

		var ui_skin_d: Dictionary = pack.get("ui_skin", {}) as Dictionary
		var cur_d: Dictionary = pack.get("currency", {}) as Dictionary
		var mag_d: Dictionary = pack.get("magic", {}) as Dictionary
		var wt_d: Dictionary = pack.get("world_terms", {}) as Dictionary
		var goods_items: Array = (pack.get("goods", {}) as Dictionary).get("items", []) as Array

		var tag_lbl := Label.new()
		var skin_disp := String(ui_skin_d.get("display_name", ui_skin_d.get("id", tid))).to_upper()
		tag_lbl.text = "%s · %s EXCHANGE" % [skin_disp, String(cur_d.get("mode", "coin")).to_upper()]
		tag_lbl.theme_type_variation = &"SectionLabel"
		tag_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tag_lbl.rotation = 0.0
		cvb.add_child(tag_lbl)

		var title_lbl := Label.new()
		title_lbl.text = String(pack.get("name", tid.capitalize()))
		title_lbl.theme_type_variation = &"TitleLabel"
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_font_size_override(&"font_size", 21 if multi_three else 24)
		title_lbl.rotation = 0.0
		cvb.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = _theme_tagline_for_pack(pack)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override(&"font_size", 14 if multi_three else 15)
		desc_lbl.rotation = 0.0
		cvb.add_child(desc_lbl)

		if multi_three:
			var sw_grid := GridContainer.new()
			sw_grid.columns = 2
			sw_grid.add_theme_constant_override(&"h_separation", 10)
			sw_grid.add_theme_constant_override(&"v_separation", 4)
			sw_grid.rotation = 0.0
			_add_swatch_strip(sw_grid, _extract_theme_swatch_hexes(pack), true)
			cvb.add_child(sw_grid)
		else:
			var sw_row := HBoxContainer.new()
			sw_row.add_theme_constant_override(&"separation", 10)
			sw_row.rotation = 0.0
			_add_swatch_strip(sw_row, _extract_theme_swatch_hexes(pack), false)
			cvb.add_child(sw_row)

		var meta_lbl := Label.new()
		meta_lbl.theme_type_variation = &"SubtitleLabel"
		meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		meta_lbl.add_theme_font_size_override(&"font_size", 13 if multi_three else 14)
		meta_lbl.text = "%d Goods · %s (%s) · Practice: %s · Shelter: %s / %s / %s" % [
			goods_items.size(),
			String(wt_d.get("polity_plural", "realms")).capitalize(),
			String(wt_d.get("leader", "leader")),
			String(mag_d.get("practice_name", "Arcane")),
			String(wt_d.get("shelter", "cottage")),
			String(wt_d.get("dwelling", "hall")),
			String(wt_d.get("shrine", "shrine")),
		]
		meta_lbl.rotation = 0.0
		cvb.add_child(meta_lbl)

		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		spacer.rotation = 0.0
		cvb.add_child(spacer)

		var btn := Button.new()
		btn.name = "ThemeSelectButton_" + tid
		btn.toggle_mode = true
		var is_sel := (tid == active_theme_id)
		btn.button_pressed = is_sel
		btn.text = "Active Theme" if is_sel else ("Select %s" % tid.capitalize())
		btn.theme_type_variation = &"PrimaryButton"
		btn.custom_minimum_size = Vector2(0, 38)
		btn.rotation = 0.0
		var target_tid := tid
		btn.pressed.connect(func() -> void: select_theme(target_tid))
		cvb.add_child(btn)
		_theme_cards_buttons[tid] = btn

	# Live Active Theme Preview Strip styled with the currently selected theme's UiSkin
	_theme_preview_panel = PanelContainer.new()
	_theme_preview_panel.name = "ActiveThemePreview"
	_theme_preview_panel.theme = _active_theme_ui if _active_theme_ui != null else _vellum_theme
	_theme_preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_theme_preview_panel.rotation = 0.0
	vb.add_child(_theme_preview_panel)

	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 5)
	pvb.rotation = 0.0
	_theme_preview_panel.add_child(pvb)

	_theme_preview_eyebrow = Label.new()
	_theme_preview_eyebrow.theme_type_variation = &"SectionLabel"
	_theme_preview_eyebrow.rotation = 0.0
	pvb.add_child(_theme_preview_eyebrow)

	_theme_preview_title = Label.new()
	_theme_preview_title.theme_type_variation = &"TitleLabel"
	_theme_preview_title.add_theme_font_size_override(&"font_size", 20)
	_theme_preview_title.rotation = 0.0
	pvb.add_child(_theme_preview_title)

	_theme_preview_desc = Label.new()
	_theme_preview_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_theme_preview_desc.add_theme_font_size_override(&"font_size", 15)
	_theme_preview_desc.rotation = 0.0
	pvb.add_child(_theme_preview_desc)

	_theme_preview_swatches = HBoxContainer.new()
	_theme_preview_swatches.add_theme_constant_override(&"separation", 12)
	_theme_preview_swatches.rotation = 0.0
	pvb.add_child(_theme_preview_swatches)

	_theme_preview_meta = Label.new()
	_theme_preview_meta.theme_type_variation = &"SubtitleLabel"
	_theme_preview_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_theme_preview_meta.add_theme_font_size_override(&"font_size", 14)
	_theme_preview_meta.rotation = 0.0
	pvb.add_child(_theme_preview_meta)

	_refresh_wizard_theme_preview()


func _refresh_wizard_theme_preview() -> void:
	if _theme_preview_panel == null or not is_instance_valid(_theme_preview_panel):
		return
	var pack := theme_registry.get_pack(active_theme_id) if (theme_registry != null and theme_registry.has_pack(active_theme_id)) else {}
	if pack.is_empty():
		return
	_theme_preview_panel.theme = _active_theme_ui if _active_theme_ui != null else _vellum_theme
	var ui_skin_d: Dictionary = pack.get("ui_skin", {}) as Dictionary
	var cur_d: Dictionary = pack.get("currency", {}) as Dictionary
	var goods_items: Array = (pack.get("goods", {}) as Dictionary).get("items", []) as Array
	var good_names: Array[String] = []
	for gi in range(mini(4, goods_items.size())):
		good_names.append(String((goods_items[gi] as Dictionary).get("name", "")))
	_theme_preview_eyebrow.text = "CHOSEN REALM · %s" % String(ui_skin_d.get("display_name", active_theme_id.capitalize())).to_upper()
	_theme_preview_title.text = String(pack.get("name", active_theme_id.capitalize()))
	_theme_preview_desc.text = _theme_tagline_for_pack(pack)
	_add_swatch_strip(_theme_preview_swatches, _extract_theme_swatch_hexes(pack))
	_theme_preview_meta.text = "Trade: %s (%s) · Staples: %s" % [
		String(cur_d.get("mode", "coin")).capitalize(),
		String(cur_d.get("unit_plural", "coins")),
		", ".join(good_names),
	]


func _build_wizard_preset_step() -> void:
	_wizard_status_lbl.text = "Choose an age and begin your journey."
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 10)
	_wizard_body.add_child(vb)

	var lead := Label.new()
	lead.text = "Choose the age your realm begins in, then step directly into Belorgard Valley."
	lead.theme_type_variation = &"SubtitleLabel"
	lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lead.rotation = 0.0
	vb.add_child(lead)

	# Quiet World Seed row (zero dev forecast buttons)
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override(&"separation", 10)
	vb.add_child(seed_row)

	var slbl := Label.new()
	slbl.text = "World Seed"
	slbl.theme_type_variation = &"SectionLabel"
	seed_row.add_child(slbl)

	_seed_spin = SpinBox.new()
	_seed_spin.min_value = 1
	_seed_spin.max_value = 999999999
	_seed_spin.value = float(schema_config.active_seed)
	_seed_spin.custom_minimum_size = Vector2(150, 32)
	_seed_spin.value_changed.connect(func(v: float) -> void:
		schema_config.active_seed = maxi(1, int(round(v)))
		_update_preset_forecast_label(true)
	)
	seed_row.add_child(_seed_spin)

	var roll_btn := Button.new()
	roll_btn.text = "Roll Seed"
	roll_btn.pressed.connect(func() -> void:
		_seed_roll_counter += 1
		var rolled := int(RealmRng.draw_u64(schema_config.active_seed, 0, RealmRng.STREAM_WG_BIOMES, _seed_roll_counter, 0) & 0x0FFFFFFF)
		if rolled <= 0:
			rolled = _seed_roll_counter + 7
		set_world_seed(rolled)
	)
	seed_row.add_child(roll_btn)

	# 6-Preset grid
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 10)
	vb.add_child(grid)

	for pid: String in schema_config.preset_order:
		var pd := schema_config.get_preset(pid)
		var card := PanelContainer.new()
		card.theme_type_variation = &"InnerRecessPanel"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 5)
		card.add_child(cvb)

		var btn := Button.new()
		btn.text = String(pd.get("label", pid))
		btn.toggle_mode = true
		btn.button_pressed = (pid == schema_config.active_preset_id)
		var target_pid := pid
		btn.pressed.connect(func() -> void: select_preset(target_pid))
		cvb.add_child(btn)
		_preset_cards_buttons[pid] = btn

		var pitch := Label.new()
		pitch.text = String(pd.get("pitch", ""))
		pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pitch.add_theme_font_size_override(&"font_size", 14)
		pitch.rotation = 0.0
		cvb.add_child(pitch)

	# Live realm forecast readout strip
	var fc_box := PanelContainer.new()
	fc_box.theme_type_variation = &"InnerRecessPanel"
	fc_box.rotation = 0.0
	vb.add_child(fc_box)
	_preset_forecast_lbl = Label.new()
	_preset_forecast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preset_forecast_lbl.rotation = 0.0
	fc_box.add_child(_preset_forecast_lbl)
	_update_preset_forecast_label(true)


func _update_preset_forecast_label(run_live := false) -> void:
	if _preset_forecast_lbl == null or not is_instance_valid(_preset_forecast_lbl):
		return
	var fc := schema_config.run_forecast(schema_config.active_seed, 0) if run_live else schema_config.get_last_forecast()
	if fc.is_empty():
		fc = schema_config.run_forecast(schema_config.active_seed, 0)
	var der: Dictionary = fc.get("derived", {})
	var pd := schema_config.get_preset(schema_config.active_preset_id)
	var preset_lbl := String(pd.get("label", schema_config.active_preset_id.replace("_", " ").capitalize()))
	var parts: Array[String] = [preset_lbl, "Seed %d" % schema_config.active_seed]
	if der.has("$settlements.expected"):
		parts.append("Est. %s settlements" % String(der["$settlements.expected"]))
	if der.has("$biomes.enabled_surface_count"):
		parts.append("%s regions" % String(der["$biomes.enabled_surface_count"]))
	_preset_forecast_lbl.text = "  ·  ".join(parts)
	if _wizard_status_lbl != null:
		_wizard_status_lbl.text = "%s · Seed %d" % [preset_lbl, schema_config.active_seed]


func _build_wizard_customise_step() -> void:
	_wizard_status_lbl.text = "Tailor world rules before founding the realm."
	schema_ui_handle = schema_config.build_ui(_wizard_body, {
		"default_tier": "basic",
		"compact": false,
		"hide_presets": true,
		"run_initial_forecast": true,
	})


func _build_wizard_watch_step() -> void:
	var needs_boot := (not M6WatchMode._is_live_chronicle(watch_mode.ch)
		or _slot_already_joined_in_watch()
		or watch_mode.active_preset_id != schema_config.active_preset_id
		or watch_mode.active_seed != schema_config.active_seed)
	if needs_boot:
		spawn_picker.reset_slots()
		var booted := start_watch_world(5)
		if not bool(booted.get("ok", false)):
			var err_lbl := Label.new()
			err_lbl.text = "World history could not be prepared: %s" % String(booted.get("error", ""))
			_wizard_body.add_child(err_lbl)
			return
	_wizard_status_lbl.text = "Watch history unfold, then step into the realm at any year."
	watch_ui_handle = watch_mode.build_watch_ui(_wizard_body, {}, {
		"map_size_px": 300,
		"max_cards": 4,
		"on_jump_in": func() -> void: set_wizard_step(4),
	})


func _build_wizard_spawn_step() -> void:
	var prep := prepare_spawn_picker()
	if not bool(prep.get("ok", false)):
		var err_lbl := Label.new()
		err_lbl.text = "Origin selection unavailable: %s" % String(prep.get("error", ""))
		_wizard_body.add_child(err_lbl)
		return
	var bg := spawn_picker.get_selected_background(player_slot)
	_wizard_status_lbl.text = "Beginning in %s — %s" % [
		String(bg.get("settlement_name", "Belorgard")),
		String(bg.get("title", "Wayfarer")),
	]
	spawn_ui_handle = spawn_picker.build_picker_ui(_wizard_body, watch_mode.ch, [player_slot], {
		"max_roster": 8,
		"max_bgs_per_slot": 5,
		"interactive_slot": player_slot,
		"on_select_settlement": func(sl: int, sid: int) -> void:
			spawn_picker.generate_backgrounds(watch_mode.ch, sid, sl)
			_rebuild_wizard_step_body(),
		"on_select_background": func(sl: int, bid: String) -> void:
			spawn_picker.select_background(sl, bid)
			_rebuild_wizard_step_body(),
	})


# ------------------------------------------------------------------------------
# Load Game View
# ------------------------------------------------------------------------------

func _build_load_view() -> void:
	_load_view = PanelContainer.new()
	_load_view.name = "LoadGameView"
	_load_view.theme = _neutral_theme
	_load_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_view.visible = false
	_screen_host.add_child(_load_view)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 10)
	_load_view.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 10)
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "LOAD JOURNEY"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.rotation = 0.0
	hdr.add_child(title)

	var ref_btn := Button.new()
	ref_btn.text = "Refresh"
	ref_btn.pressed.connect(func() -> void: refresh_save_discovery())
	hdr.add_child(ref_btn)

	var back_btn := Button.new()
	back_btn.text = "Back to Title"
	back_btn.pressed.connect(func() -> void: show_screen(SCREEN_TITLE))
	hdr.add_child(back_btn)

	_load_summary_lbl = Label.new()
	_load_summary_lbl.theme_type_variation = &"SubtitleLabel"
	vb.add_child(_load_summary_lbl)

	vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_load_list_vb = VBoxContainer.new()
	_load_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_load_list_vb.add_theme_constant_override(&"separation", 8)
	scroll.add_child(_load_list_vb)


func _rebuild_load_list_ui() -> void:
	if _load_list_vb == null:
		return
	for c in _load_list_vb.get_children():
		c.queue_free()

	var valid_count := 0
	var corrupt_count := 0
	for s: Dictionary in discovered_saves:
		if bool(s["ok"]):
			valid_count += 1
		else:
			corrupt_count += 1

	if _load_summary_lbl != null:
		if valid_count == 0 and corrupt_count == 0:
			_load_summary_lbl.text = "No saved journeys yet."
		elif corrupt_count > 0:
			_load_summary_lbl.text = "%d saved journey%s · %d unreadable file%s set aside" % [
				valid_count,
				"" if valid_count == 1 else "s",
				corrupt_count,
				"" if corrupt_count == 1 else "s",
			]
		else:
			_load_summary_lbl.text = "%d saved journey%s ready to resume." % [
				valid_count,
				"" if valid_count == 1 else "s",
			]

	if discovered_saves.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No saved journeys found yet. Begin a New Journey from the title screen."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.rotation = 0.0
		_load_list_vb.add_child(empty_lbl)
		return

	for entry: Dictionary in discovered_saves:
		var row_card := PanelContainer.new()
		row_card.theme_type_variation = &"InnerRecessPanel"
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_load_list_vb.add_child(row_card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override(&"separation", 12)
		row_card.add_child(hb)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override(&"separation", 3)
		hb.add_child(info_vb)

		var ok := bool(entry["ok"])
		var title_s := String(entry["label"])
		if bool(entry.get("ironman", false)):
			title_s += "  [IRONMAN]"
		if not ok:
			title_s += "  [CORRUPT]"
		var t_lbl := Label.new()
		t_lbl.text = title_s
		t_lbl.theme_type_variation = &"SectionLabel"
		info_vb.add_child(t_lbl)

		var meta_lbl := Label.new()
		meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if ok:
			meta_lbl.text = "%s · %s · Seed %d" % [
				MenuFormat.format_calendar_tick(int(entry["tick"])),
				String(entry["save_kind"]).capitalize(),
				int(entry["world_seed"]),
			]
		else:
			meta_lbl.text = "Unreadable save file (quarantined safely)."
		info_vb.add_child(meta_lbl)

		var load_b := Button.new()
		load_b.text = "Load" if ok else "Invalid"
		load_b.disabled = not ok
		if ok:
			load_b.theme_type_variation = &"PrimaryButton"
			var spath := String(entry["path"])
			load_b.pressed.connect(func() -> void: trigger_load_save(spath))
		hb.add_child(load_b)


# ------------------------------------------------------------------------------
# Live Co-op Lobby View (CoopLobbyHud + CoopSessionHost + LoopbackTransport)
# ------------------------------------------------------------------------------

func _build_coop_view() -> void:
	_coop_view = PanelContainer.new()
	_coop_view.name = "CoopLobbyView"
	_coop_view.theme = _neutral_theme
	_coop_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_coop_view.visible = false
	_coop_view.rotation = 0.0
	_screen_host.add_child(_coop_view)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 8)
	vb.rotation = 0.0
	_coop_view.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 10)
	hdr.rotation = 0.0
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "CO-OP LOBBY"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override(&"font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.rotation = 0.0
	hdr.add_child(title)

	_coop_tick_btn = Button.new()
	_coop_tick_btn.name = "CoopTickButton"
	_coop_tick_btn.text = "Advance Turn"
	_coop_tick_btn.theme_type_variation = &"PrimaryButton"
	_coop_tick_btn.rotation = 0.0
	_coop_tick_btn.pressed.connect(func() -> void: step_coop_lobby_tick(1))
	hdr.add_child(_coop_tick_btn)

	_coop_back_btn = Button.new()
	_coop_back_btn.name = "CoopBackButton"
	_coop_back_btn.text = "Back to Title"
	_coop_back_btn.rotation = 0.0
	_coop_back_btn.pressed.connect(func() -> void: show_screen(SCREEN_TITLE))
	hdr.add_child(_coop_back_btn)

	_coop_status_lbl = Label.new()
	_coop_status_lbl.name = "CoopStatusLabel"
	_coop_status_lbl.theme_type_variation = &"SubtitleLabel"
	_coop_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coop_status_lbl.text = "Ready to host or join a cooperative realm session."
	_coop_status_lbl.rotation = 0.0
	vb.add_child(_coop_status_lbl)

	vb.add_child(HSeparator.new())

	coop_lobby_hud = CoopLobbyHud.new("neutral", _last_viewport_h, _effective_text_scale(), player_slot)
	coop_lobby_hud.name = "CoopLobbyHud"
	coop_lobby_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coop_lobby_hud.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coop_lobby_hud.rotation = 0.0
	coop_lobby_hud.invite_requested.connect(func(code: String) -> void:
		if _coop_status_lbl != null:
			_coop_status_lbl.text = "Invite code ready: %s · Share this code with a fellow traveller to join." % code
	)
	coop_lobby_hud.ready_toggled.connect(func(_slot: int, is_ready: bool) -> void:
		if coop_host != null:
			coop_host.set_ready(is_ready)
			_refresh_coop_lobby_hud()
	)
	coop_lobby_hud.resync_requested.connect(func(_slot: int) -> void:
		verify_coop_lobby_sync(true)
	)
	vb.add_child(coop_lobby_hud)


static func _rm_coop_dir_recursive(path: String) -> void:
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
				_rm_coop_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _pump_coop_network(steps: int = 6) -> void:
	if coop_transport == null or coop_host == null or coop_peer == null:
		return
	for _i in maxi(1, steps):
		coop_transport.step_network()
		coop_host.poll_network()
		coop_peer.poll_network()


func _refresh_coop_lobby_hud() -> Dictionary:
	if coop_host == null:
		return {}
	var tel := coop_host.export_lobby_telemetry()
	if coop_lobby_hud != null and is_instance_valid(coop_lobby_hud):
		coop_lobby_hud.update_from_telemetry(tel)
	var h_dig := coop_host.state_digest()
	var p_dig := coop_peer.state_digest() if coop_peer != null else ""
	var parity := (h_dig != "" and h_dig == p_dig)
	var synced := coop_host.all_connected_peers_synced_at(coop_host.coop_tick()) and parity
	if _coop_status_lbl != null and is_instance_valid(_coop_status_lbl):
		_coop_status_lbl.text = "Live 2-Peer Lockstep: Tick %d · %s · Host==Peer SHA-256 %s · Invite %s" % [
			coop_host.coop_tick(),
			"IN SYNC" if synced else "SYNCING",
			h_dig.substr(0, 12) if parity else "MISMATCH",
			String(tel.get("invite_code", "")),
		]
	coop_lobby_updated.emit(tel)
	return tel


## Boots (idempotently) the embedded live 2-peer CoopSessionHost + CoopSessionClient + LoopbackTransport demo.
func ensure_coop_lobby_session() -> Dictionary:
	ensure_initialized()
	if coop_host != null and coop_peer != null and coop_transport != null:
		return verify_coop_lobby_sync(false)

	teardown_coop_lobby_session()
	var cseed := 1337 + (schema_config.active_seed if schema_config != null else 1)
	_coop_scratch_dir = OS.get_temp_dir().path_join("realm_menu_coop_%d_%d" % [OS.get_process_id(), get_instance_id()])
	DirAccess.make_dir_recursive_absolute(_coop_scratch_dir)

	coop_transport = LoopbackTransport.new(cseed)
	coop_transport.configure_all_links({
		"base_latency_ticks": 1,
		"jitter_ticks": 0,
		"drop_rate_bps": 0,
	})
	coop_host = CoopSessionHost.new(coop_transport, _coop_scratch_dir, cseed, "old_empire", {"world.size": "tiny"})
	var bres := coop_host.boot_world("Warden Aldric", "imperial", 1)
	if not bool(bres.get("ok", false)):
		if _coop_status_lbl != null:
			_coop_status_lbl.text = "Co-op demo unavailable: %s" % String(bres.get("error", "boot failed"))
		return {"ok": false, "error": String(bres.get("error", "boot failed"))}

	coop_peer = CoopSessionClient.new(1, coop_transport, _coop_scratch_dir, "Wayfarer Astrid", "hearthfolk", 1)
	coop_transport.configure_link(1, {
		"base_latency_ticks": 1,
		"jitter_ticks": 0,
		"drop_rate_bps": 0,
	})
	coop_peer.connect_to_host(1)
	_pump_coop_network(6)
	return step_coop_lobby_tick(2)


## Advances live 2-peer lockstep simulation ticks across Host (slot 0) and Peer (slot 1) and refreshes CoopLobbyHud.
func step_coop_lobby_tick(ticks: int = 1) -> Dictionary:
	if coop_host == null or coop_peer == null or coop_transport == null:
		return ensure_coop_lobby_session()
	for _t in maxi(1, ticks):
		if coop_host.coop_tick() >= 1:
			coop_host.submit_local_command(&"coop_move_mm", {"dx_mm": 250, "dz_mm": 125})
			coop_peer.submit_command(&"coop_move_mm", {"dx_mm": -125, "dz_mm": 250})
			_pump_coop_network(4)
		var ares := coop_host.advance_tick()
		if not bool(ares.get("ok", false)):
			return {"ok": false, "error": String(ares.get("error", "advance_tick failed"))}
		_pump_coop_network(8)
	return verify_coop_lobby_sync(false)


## Verifies bit-identical SHA-256 parity across Host (slot 0) and Peer (slot 1) and updates CoopLobbyHud.
func verify_coop_lobby_sync(advance_one: bool = true) -> Dictionary:
	if coop_host == null or coop_peer == null:
		return ensure_coop_lobby_session()
	if advance_one:
		return step_coop_lobby_tick(1)
	_pump_coop_network(4)
	var tel := _refresh_coop_lobby_hud()
	var h_dig := coop_host.state_digest()
	var p_dig := coop_peer.state_digest()
	var cur_t := coop_host.coop_tick()
	var synced := coop_host.all_connected_peers_synced_at(cur_t) and h_dig != "" and h_dig == p_dig
	return {
		"ok": true,
		"synced": synced,
		"coop_tick": cur_t,
		"host_digest": h_dig,
		"peer_digest": p_dig,
		"digest_match": h_dig != "" and h_dig == p_dig,
		"invite_code": String(tel.get("invite_code", "")),
		"sync_badge": coop_lobby_hud.current_sync_badge_text() if coop_lobby_hud != null else "",
		"telemetry": tel,
	}


## Releases the embedded loopback Co-op demo session and removes its temp scratch dir (0 orphans, 0 stray files).
func teardown_coop_lobby_session() -> void:
	coop_peer = null
	coop_host = null
	coop_transport = null
	if _coop_scratch_dir != "":
		_rm_coop_dir_recursive(_coop_scratch_dir)
		_coop_scratch_dir = ""


# ------------------------------------------------------------------------------
# Live Illustrated World Codex View (WorldCodexModel + WorldCodexScreen, 507 Entries)
# ------------------------------------------------------------------------------

func _build_codex_view() -> void:
	_codex_view = PanelContainer.new()
	_codex_view.name = "WorldCodexView"
	_codex_view.theme = _neutral_theme
	_codex_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_codex_view.visible = false
	_codex_view.rotation = 0.0
	_screen_host.add_child(_codex_view)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 8)
	vb.rotation = 0.0
	_codex_view.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 10)
	hdr.rotation = 0.0
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "ILLUSTRATED WORLD CODEX · LIVING COMPENDIUM"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override(&"font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.rotation = 0.0
	hdr.add_child(title)

	_codex_status_lbl = Label.new()
	_codex_status_lbl.name = "CodexStatusLabel"
	_codex_status_lbl.theme_type_variation = &"SubtitleLabel"
	_codex_status_lbl.text = "Ready to index live Realm world systems."
	_codex_status_lbl.rotation = 0.0
	hdr.add_child(_codex_status_lbl)

	_codex_back_btn = Button.new()
	_codex_back_btn.name = "CodexBackButton"
	_codex_back_btn.text = "Back to Title"
	_codex_back_btn.rotation = 0.0
	_codex_back_btn.pressed.connect(func() -> void: show_screen(SCREEN_TITLE))
	hdr.add_child(_codex_back_btn)

	vb.add_child(HSeparator.new())

	_codex_host = Control.new()
	_codex_host.name = "WorldCodexHost"
	_codex_host.clip_contents = true
	_codex_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_codex_host.rotation = 0.0
	vb.add_child(_codex_host)


## Lazily mounts the live 6-chapter WorldCodexScreen backed by real canonical registries & Chronicle.
func ensure_codex_mounted() -> Dictionary:
	ensure_initialized()
	if codex_model != null and codex_screen != null and is_instance_valid(codex_screen):
		codex_screen.set_viewer_slot(player_slot)
		codex_screen.refresh_all()
		return {
			"ok": true,
			"total_entries": codex_model.total_entry_count(),
			"chapter_counts": codex_model.chapter_counts(),
			"chronicle_meta": codex_model.get_chronicle_meta(),
		}

	teardown_codex_view()
	var use_ch: Object = null
	if watch_mode != null and M6WatchMode._is_live_chronicle(watch_mode.ch):
		use_ch = watch_mode.ch
	elif ClassDB.class_exists(&"Chronicle") and DataRoot.missing_error() == "":
		var ch: Object = ClassDB.instantiate(&"Chronicle")
		if ch != null:
			if ch.has_method(&"set_threads"):
				ch.call(&"set_threads", 2)
			var ok_ch := bool(ch.call(&"create_with", DataRoot.preset_path("shattered_provinces"), 77, DataRoot.schema_path(), {
				"world.size": "small",
				"politics.war_frequency": "high",
				"sim.dynamism": "high",
			}))
			if ok_ch:
				ch.call(&"advance_days", 10)
				_codex_chronicle = ch
				use_ch = ch
			elif not (ch is RefCounted):
				ch.free()

	codex_model = WorldCodexModel.new(424242, use_ch, true)
	codex_model.register_slot(player_slot)
	# Unlock one exemplar entry per chapter for immediate field-note inspection while leaving the rest uncharted.
	for cid: String in WorldCodexModel.CHAPTER_ORDER:
		var cids := codex_model.get_chapter_entry_ids(cid)
		if not cids.is_empty():
			codex_model.discover_entry(player_slot, cids[0], "compendium_preface")

	var eff_scale := clampf(_effective_text_scale() * 0.86, 0.75, 1.25)
	codex_screen = WorldCodexScreen.new(codex_model, player_slot, "hearthfolk", false)
	codex_screen.name = "WorldCodexScreen"
	codex_screen.active_text_scale = eff_scale
	codex_screen.active_viewport_h = _last_viewport_h
	codex_screen.rotation = 0.0
	if _codex_host != null:
		_codex_host.add_child(codex_screen)
		codex_screen.apply_skin("hearthfolk", eff_scale, _last_viewport_h)
		codex_screen.refresh_all()

	var counts := codex_model.chapter_counts()
	var tot := codex_model.total_entry_count()
	if _codex_status_lbl != null:
		_codex_status_lbl.text = "%d Live Entries · 6 Chapters (%d Arch · %d Biomes · %d Bestiary · %d Realms · %d Arcana · %d POIs)" % [
			tot,
			int(counts.get(WorldCodexModel.CHAPTER_ARCHITECTURE, 0)),
			int(counts.get(WorldCodexModel.CHAPTER_BIOMES, 0)),
			int(counts.get(WorldCodexModel.CHAPTER_WILDLIFE, 0)),
			int(counts.get(WorldCodexModel.CHAPTER_HERALDRY, 0)),
			int(counts.get(WorldCodexModel.CHAPTER_ARCANA, 0)),
			int(counts.get(WorldCodexModel.CHAPTER_LANDMARKS, 0)),
		]
	return {
		"ok": true,
		"total_entries": tot,
		"chapter_counts": counts,
		"chronicle_meta": codex_model.get_chronicle_meta(),
	}


## Tears down the embedded WorldCodexScreen cleanly with 0 orphan nodes and releases its Chronicle handle.
func teardown_codex_view() -> void:
	if codex_screen != null and is_instance_valid(codex_screen):
		codex_screen.teardown()
		if codex_screen.get_parent() != null:
			codex_screen.get_parent().remove_child(codex_screen)
		codex_screen.free()
	codex_screen = null
	codex_model = null
	if _codex_chronicle != null and not (_codex_chronicle is RefCounted):
		_codex_chronicle.free()
	_codex_chronicle = null


# ------------------------------------------------------------------------------
# Settings View (100% Data-Driven from ClientPrefsStore + InputBinder)
# ------------------------------------------------------------------------------

func _build_settings_view() -> void:
	_settings_view = PanelContainer.new()
	_settings_view.name = "SettingsView"
	_settings_view.theme = _neutral_theme
	_settings_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_view.visible = false
	_settings_view.rotation = 0.0
	_screen_host.add_child(_settings_view)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 10)
	vb.rotation = 0.0
	_settings_view.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 10)
	hdr.rotation = 0.0
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "SETTINGS"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.rotation = 0.0
	hdr.add_child(title)

	var reset_btn := Button.new()
	reset_btn.name = "ResetSettingsButton"
	reset_btn.text = "Restore Defaults"
	reset_btn.rotation = 0.0
	reset_btn.pressed.connect(func() -> void:
		prefs_store.reset_slot(player_slot)
		input_binder.reset_slot(player_slot)
		input_binder.sync_from_client_prefs(player_slot, prefs_store)
		graphics_settings = {
			"quality": "High",
			"shadow_quality": "High",
			"foliage_density": "High",
			"fps_cap": 60,
		}
		_apply_graphics_settings()
		_refresh_settings_widgets()
		_rebuild_themes()
		_settings_status_lbl.text = "Restored default settings."
	)
	hdr.add_child(reset_btn)

	var apply_btn := Button.new()
	apply_btn.name = "ApplySettingsButton"
	apply_btn.text = "Apply & Save"
	apply_btn.theme_type_variation = &"PrimaryButton"
	apply_btn.rotation = 0.0
	apply_btn.pressed.connect(func() -> void: apply_and_save_settings())
	hdr.add_child(apply_btn)

	var back_btn := Button.new()
	back_btn.name = "SettingsBackButton"
	back_btn.text = "Back to Title"
	back_btn.rotation = 0.0
	back_btn.pressed.connect(func() -> void: show_screen(SCREEN_TITLE))
	hdr.add_child(back_btn)

	# 4 Clean Category Tabs: Graphics & Performance | Audio | Controls | Gameplay & Accessibility
	var tab_row := HBoxContainer.new()
	tab_row.name = "SettingsTabBar"
	tab_row.add_theme_constant_override(&"separation", 8)
	tab_row.rotation = 0.0
	vb.add_child(tab_row)
	_settings_tab_btns.clear()
	for tdef: Dictionary in SETTINGS_TABS:
		var tid := String(tdef["id"])
		var tb := Button.new()
		tb.name = "SettingsTab_" + tid
		tb.text = String(tdef["label"])
		tb.toggle_mode = true
		tb.button_pressed = (tid == current_settings_tab)
		tb.rotation = 0.0
		tb.pressed.connect(func() -> void: select_settings_tab(tid))
		tab_row.add_child(tb)
		_settings_tab_btns[tid] = tb

	var sep_s := HSeparator.new()
	sep_s.rotation = 0.0
	vb.add_child(sep_s)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.rotation = 0.0
	vb.add_child(scroll)

	_settings_content_vb = VBoxContainer.new()
	_settings_content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_content_vb.add_theme_constant_override(&"separation", 10)
	_settings_content_vb.rotation = 0.0
	scroll.add_child(_settings_content_vb)

	settings_widget_registry.clear()
	graphics_widget_registry.clear()
	_settings_group_sections.clear()
	for tdef: Dictionary in SETTINGS_TABS:
		var tid := String(tdef["id"])
		var sec := VBoxContainer.new()
		sec.name = "SettingsSection_" + tid
		sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sec.add_theme_constant_override(&"separation", 8)
		sec.visible = (tid == current_settings_tab)
		sec.rotation = 0.0
		_settings_content_vb.add_child(sec)
		_settings_group_sections[tid] = sec

		if tid == "graphics":
			_append_graphics_quality_section(sec)

		for grp: String in (tdef["groups"] as Array):
			var pdefs := prefs_store.prefs_in_group(grp)
			if pdefs.is_empty():
				continue
			var g_hdr := Label.new()
			g_hdr.text = String(SETTINGS_GROUP_HEADERS.get(grp, grp.capitalize())).to_upper()
			g_hdr.theme_type_variation = &"SectionLabel"
			g_hdr.rotation = 0.0
			sec.add_child(g_hdr)

			for pdef: Dictionary in pdefs:
				var key := String(pdef["key"])
				var row_entry := _create_pref_row(pdef)
				sec.add_child(row_entry["row"])
				settings_widget_registry[key] = row_entry

		if tid == "controls":
			_append_keybinds_summary_section(sec)
		elif tid == "gameplay":
			var prev_box := PanelContainer.new()
			prev_box.theme_type_variation = &"InnerRecessPanel"
			prev_box.rotation = 0.0
			sec.add_child(prev_box)
			_settings_preview_lbl = Label.new()
			_settings_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_settings_preview_lbl.rotation = 0.0
			prev_box.add_child(_settings_preview_lbl)

	_settings_status_lbl = Label.new()
	_settings_status_lbl.theme_type_variation = &"SubtitleLabel"
	_settings_status_lbl.text = "Changes take effect immediately. Click Apply & Save to keep them across sessions."
	_settings_status_lbl.rotation = 0.0
	vb.add_child(_settings_status_lbl)

	_refresh_settings_widgets()


func _append_graphics_quality_section(sec: VBoxContainer) -> void:
	var g_hdr := Label.new()
	g_hdr.text = "GRAPHICS QUALITY"
	g_hdr.theme_type_variation = &"SectionLabel"
	g_hdr.rotation = 0.0
	sec.add_child(g_hdr)

	var quality_specs: Array[Dictionary] = [
		{
			"id": "quality",
			"label": "Graphics Quality",
			"doc": "Overall visual detail preset adjusting shadows, foliage, and terrain richness.",
			"options": GRAPHICS_QUALITY_OPTIONS,
		},
		{
			"id": "shadow_quality",
			"label": "Shadow Quality",
			"doc": "Controls crispness and reach of sunlight and lantern shadows.",
			"options": SHADOW_QUALITY_OPTIONS,
		},
		{
			"id": "foliage_density",
			"label": "Foliage Density",
			"doc": "Controls meadow grass, wildflowers, and woodland canopy thickness.",
			"options": FOLIAGE_DENSITY_OPTIONS,
		},
		{
			"id": "fps_cap",
			"label": "Frame Rate Limit",
			"doc": "Caps maximum frames per second to keep frametimes smooth and quiet.",
			"options": FPS_CAP_LABELS,
		},
	]

	for spec: Dictionary in quality_specs:
		var gid := String(spec["id"])
		var panel := PanelContainer.new()
		panel.name = "GraphicsRow_" + gid
		panel.theme_type_variation = &"InnerRecessPanel"
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.rotation = 0.0
		sec.add_child(panel)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override(&"separation", 12)
		hb.rotation = 0.0
		panel.add_child(hb)

		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_theme_constant_override(&"separation", 2)
		left.rotation = 0.0
		hb.add_child(left)

		var k_lbl := Label.new()
		k_lbl.text = String(spec["label"])
		k_lbl.theme_type_variation = &"SectionLabel"
		k_lbl.rotation = 0.0
		left.add_child(k_lbl)

		var doc_lbl := Label.new()
		doc_lbl.text = String(spec["doc"])
		doc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		doc_lbl.add_theme_font_size_override(&"font_size", 14)
		doc_lbl.rotation = 0.0
		left.add_child(doc_lbl)

		var ob := OptionButton.new()
		ob.name = "GraphicsOption_" + gid
		ob.custom_minimum_size = Vector2(180, 28)
		ob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ob.rotation = 0.0
		var opts: Array = spec["options"] as Array
		for o: Variant in opts:
			ob.add_item(String(o))
		var cap_gid := gid
		ob.item_selected.connect(func(idx: int) -> void:
			if cap_gid == "quality":
				set_graphics_quality_preset(ob.get_item_text(idx))
			elif cap_gid == "fps_cap":
				if idx >= 0 and idx < FPS_CAP_VALUES.size():
					graphics_settings["fps_cap"] = FPS_CAP_VALUES[idx]
					_apply_graphics_settings()
			else:
				graphics_settings[cap_gid] = ob.get_item_text(idx)
				_apply_graphics_settings()
		)
		hb.add_child(ob)
		graphics_widget_registry[gid] = {"row": panel, "option": ob, "options": opts}


static func _humanize_pref_label(key: String) -> String:
	if PREF_HUMAN_LABELS.has(key):
		return String(PREF_HUMAN_LABELS[key])
	var leaf := key.get_slice(".", 1) if key.find(".") >= 0 else key
	return leaf.replace("_", " ").capitalize()


static func _humanize_pref_doc(key: String, raw_doc: String) -> String:
	if PREF_HUMAN_DOCS.has(key):
		return String(PREF_HUMAN_DOCS[key])
	var clean := raw_doc.strip_edges()
	var cut := clean.find("(GAPS")
	if cut > 0:
		clean = clean.substr(0, cut).strip_edges()
	return clean


static func _humanize_enum_option(opt: String) -> String:
	if PREF_ENUM_HUMAN_LABELS.has(opt):
		return String(PREF_ENUM_HUMAN_LABELS[opt])
	return opt.replace("_", " ").capitalize()


static func _format_float_pref(key: String, v: float) -> String:
	if key.begins_with("audio."):
		return "%d%%" % int(round(v * 100.0))
	if key == "camera.fov_deg":
		return "%d°" % int(round(v))
	if key == "accessibility.text_size" or key == "display.ui_scale" or key == "input.mouse_sensitivity":
		return "%.2fx" % v
	return "%.2f" % v


func _create_pref_row(pdef: Dictionary) -> Dictionary:
	var key := String(pdef["key"])
	var ptype := String(pdef["type"])
	var scope := String(pdef.get("scope", "per_player"))
	var doc := _humanize_pref_doc(key, String(pdef.get("doc", "")))
	var is_host_pref := (scope == "host")
	var editable := (not is_host_pref) or is_host_caller

	var panel := PanelContainer.new()
	panel.name = "PrefRow_" + key.replace(".", "_")
	panel.theme_type_variation = &"InnerRecessPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.rotation = 0.0

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 12)
	hb.rotation = 0.0
	panel.add_child(hb)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override(&"separation", 2)
	left.rotation = 0.0
	hb.add_child(left)

	var k_lbl := Label.new()
	k_lbl.text = _humanize_pref_label(key)
	k_lbl.theme_type_variation = &"SectionLabel"
	k_lbl.rotation = 0.0
	left.add_child(k_lbl)

	var doc_lbl := Label.new()
	doc_lbl.text = doc
	doc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	doc_lbl.add_theme_font_size_override(&"font_size", 14)
	doc_lbl.rotation = 0.0
	left.add_child(doc_lbl)

	var ctrl_box := HBoxContainer.new()
	ctrl_box.add_theme_constant_override(&"separation", 8)
	ctrl_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ctrl_box.rotation = 0.0
	hb.add_child(ctrl_box)

	var controls := {}
	match ptype:
		"bool":
			var cb := CheckBox.new()
			cb.text = "Enabled"
			cb.disabled = not editable
			cb.rotation = 0.0
			cb.toggled.connect(func(on: bool) -> void:
				var res := prefs_store.set_pref(player_slot, key, on, true, is_host_caller)
				if bool(res.get("ok", false)):
					prefs_changed.emit(player_slot, key, res["value"])
					if key == "display.vsync":
						_apply_graphics_settings()
					_refresh_settings_preview()
			)
			ctrl_box.add_child(cb)
			controls["checkbox"] = cb

		"float":
			var rng: Array = pdef.get("range", [0.0, 1.0])
			var lo := float(rng[0])
			var hi := float(rng[1])
			var sl := HSlider.new()
			sl.min_value = lo
			sl.max_value = hi
			sl.step = float(pdef.get("step", 0.05 if (hi - lo) <= 5.0 else 1.0))
			sl.custom_minimum_size = Vector2(150, 24)
			sl.editable = editable
			sl.rotation = 0.0
			var val_lbl := Label.new()
			val_lbl.custom_minimum_size = Vector2(60, 0)
			val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			val_lbl.rotation = 0.0
			sl.value_changed.connect(func(v: float) -> void:
				var res := prefs_store.set_pref(player_slot, key, v, true, is_host_caller)
				if bool(res.get("ok", false)):
					val_lbl.text = _format_float_pref(key, float(res["value"]))
					prefs_changed.emit(player_slot, key, res["value"])
					if key == "accessibility.text_size":
						_rebuild_themes()
					_refresh_settings_preview()
			)
			ctrl_box.add_child(sl)
			ctrl_box.add_child(val_lbl)
			controls["slider"] = sl
			controls["value_label"] = val_lbl

		"int":
			var rng: Array = pdef.get("range", [0, 100])
			var sb := SpinBox.new()
			sb.min_value = int(rng[0])
			sb.max_value = int(rng[1])
			sb.step = int(pdef.get("step", 1))
			sb.editable = editable
			sb.custom_minimum_size = Vector2(110, 28)
			sb.rotation = 0.0
			sb.value_changed.connect(func(v: float) -> void:
				var res := prefs_store.set_pref(player_slot, key, int(round(v)), true, is_host_caller)
				if bool(res.get("ok", false)):
					prefs_changed.emit(player_slot, key, res["value"])
			)
			ctrl_box.add_child(sb)
			controls["spin"] = sb

		"enum":
			var ob := OptionButton.new()
			ob.disabled = not editable
			ob.custom_minimum_size = Vector2(180, 28)
			ob.rotation = 0.0
			var opts: Array = pdef.get("values", pdef.get("options", []))
			for o in opts:
				ob.add_item(_humanize_enum_option(String(o)))
			ob.item_selected.connect(func(idx: int) -> void:
				if idx < 0 or idx >= opts.size():
					return
				var chosen := String(opts[idx])
				var res := prefs_store.set_pref(player_slot, key, chosen, true, is_host_caller)
				if bool(res.get("ok", false)):
					prefs_changed.emit(player_slot, key, res["value"])
					_refresh_settings_preview()
			)
			ctrl_box.add_child(ob)
			controls["option"] = ob
			controls["options"] = opts

	return {"key": key, "type": ptype, "row": panel, "controls": controls}


func _append_keybinds_summary_section(sec: VBoxContainer) -> void:
	var hdr := Label.new()
	hdr.text = "KEYBINDINGS"
	hdr.theme_type_variation = &"SectionLabel"
	hdr.rotation = 0.0
	sec.add_child(hdr)

	var box := PanelContainer.new()
	box.theme_type_variation = &"InnerRecessPanel"
	box.rotation = 0.0
	sec.add_child(box)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 4)
	grid.rotation = 0.0
	box.add_child(grid)

	var sample_actions: Array[String] = [
		"move_forward", "sprint", "crouch", "interact", "attack", "block",
		"yield", "spell_radial", "camera_toggle", "inventory", "journal", "map",
	]
	for act: String in sample_actions:
		if not input_binder.has_action(act):
			continue
		var a_lbl := Label.new()
		a_lbl.text = act.replace("_", " ").capitalize()
		a_lbl.add_theme_font_size_override(&"font_size", 14)
		a_lbl.rotation = 0.0
		grid.add_child(a_lbl)

		var k_lbl := Label.new()
		k_lbl.text = input_binder.get_binding_display(player_slot, act)
		k_lbl.add_theme_font_size_override(&"font_size", 14)
		k_lbl.rotation = 0.0
		grid.add_child(k_lbl)

		var mode_s := "Toggle" if input_binder.is_toggle_mode(player_slot, act) else ("Hold" if (act in input_binder.toggleable_hold_actions) else "Press")
		var m_lbl := Label.new()
		m_lbl.text = mode_s
		m_lbl.theme_type_variation = &"SubtitleLabel"
		m_lbl.add_theme_font_size_override(&"font_size", 14)
		m_lbl.rotation = 0.0
		grid.add_child(m_lbl)


func _refresh_graphics_widgets() -> void:
	for gid: String in graphics_widget_registry.keys():
		var entry: Dictionary = graphics_widget_registry[gid] as Dictionary
		var ob: OptionButton = entry["option"] as OptionButton
		if ob == null or not is_instance_valid(ob):
			continue
		if gid == "fps_cap":
			var cap := int(graphics_settings.get("fps_cap", 60))
			var idx := FPS_CAP_VALUES.find(cap)
			if idx >= 0:
				ob.select(idx)
		else:
			var val := String(graphics_settings.get(gid, "High"))
			var opts: Array = entry["options"] as Array
			var idx := opts.find(val)
			if idx >= 0:
				ob.select(idx)


func _refresh_settings_widgets() -> void:
	_refresh_graphics_widgets()
	for key in settings_widget_registry.keys():
		var ks := String(key)
		var entry: Dictionary = settings_widget_registry[key]
		var val: Variant = prefs_store.get_pref(player_slot, ks)
		var ctrls: Dictionary = entry["controls"]
		match String(entry["type"]):
			"bool":
				(ctrls["checkbox"] as CheckBox).set_pressed_no_signal(bool(val))
			"float":
				(ctrls["slider"] as HSlider).set_value_no_signal(float(val))
				(ctrls["value_label"] as Label).text = _format_float_pref(ks, float(val))
			"int":
				(ctrls["spin"] as SpinBox).set_value_no_signal(float(int(val)))
			"enum":
				var ob: OptionButton = ctrls["option"]
				var opts: Array = ctrls["options"]
				var idx := opts.find(String(val))
				if idx >= 0:
					ob.select(idx)
	_refresh_settings_preview()


func _refresh_settings_preview() -> void:
	if _settings_preview_lbl == null or prefs_store == null:
		return
	var ts_v: Variant = prefs_store.get_pref(player_slot, "accessibility.text_size")
	var ts := float(ts_v) if ((ts_v is float or ts_v is int) and not (ts_v is bool)) else 1.0
	var cb_v: Variant = prefs_store.get_pref(player_slot, "accessibility.colour_blind_cues")
	var cb := _humanize_enum_option(String(cb_v)) if cb_v != null else "Off"
	var mr_v: Variant = prefs_store.get_pref(player_slot, "accessibility.motion_reduction")
	var mr := bool(mr_v) if mr_v != null else false
	_settings_preview_lbl.text = "Readability Preview (Text %.2fx · Colour Cues: %s · Reduced Motion: %s): \"The hearth burns steady while the chronicle keeps count.\"" % [
		ts,
		cb,
		"On" if mr else "Off",
	]


# ------------------------------------------------------------------------------
# Credits View (renders live CREDITS.md)
# ------------------------------------------------------------------------------

func _build_credits_view() -> void:
	_credits_view = PanelContainer.new()
	_credits_view.name = "CreditsView"
	_credits_view.theme = _neutral_theme
	_credits_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_view.visible = false
	_screen_host.add_child(_credits_view)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 10)
	_credits_view.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 10)
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "CREDITS & LICENCES"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var back_btn := Button.new()
	back_btn.text = "Back to Title"
	back_btn.pressed.connect(func() -> void: show_screen(SCREEN_TITLE))
	hdr.add_child(back_btn)

	_credits_path_lbl = Label.new()
	_credits_path_lbl.theme_type_variation = &"SubtitleLabel"
	vb.add_child(_credits_path_lbl)

	vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_credits_list_vb = VBoxContainer.new()
	_credits_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_list_vb.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_credits_list_vb)


func _refresh_credits_view() -> void:
	var md := load_credits_markdown()
	if _credits_path_lbl != null:
		_credits_path_lbl.text = "Loaded live from CREDITS.md" if not credits_source_path.is_empty() else "CREDITS.md unavailable"
	if _credits_list_vb == null:
		return
	for c in _credits_list_vb.get_children():
		c.queue_free()

	for raw_line: String in md.split("\n"):
		var line := raw_line.strip_edges()
		if line.is_empty():
			continue
		if line.begins_with("# "):
			var h1 := Label.new()
			h1.text = line.substr(2).strip_edges()
			h1.theme_type_variation = &"TitleLabel"
			h1.add_theme_font_size_override(&"font_size", 24)
			_credits_list_vb.add_child(h1)
		elif line.begins_with("## "):
			var h2 := Label.new()
			h2.text = line.substr(3).strip_edges().to_upper()
			h2.theme_type_variation = &"SectionLabel"
			_credits_list_vb.add_child(h2)
		elif line.begins_with("### "):
			var h3 := Label.new()
			h3.text = line.substr(4).strip_edges()
			h3.theme_type_variation = &"SubtitleLabel"
			_credits_list_vb.add_child(h3)
		elif line == "---":
			_credits_list_vb.add_child(HSeparator.new())
		else:
			var clean := line.replace("**", "").replace("`", "")
			var p := Label.new()
			p.text = clean
			p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_credits_list_vb.add_child(p)


# ------------------------------------------------------------------------------
# Deterministic Dusk Voxel Valley Backdrop (zero external images, zero raw RNG)
# ------------------------------------------------------------------------------

class _DuskValleyBackdrop extends Control:
	var _anim_t: float = 0.0

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		_anim_t += clampf(dt, 0.0, 0.1)
		if DisplayServer.get_name() != "headless":
			queue_redraw()

	func _draw() -> void:
		var sz := size
		if sz.x <= 1.0 or sz.y <= 1.0:
			return
		var w := sz.x
		var h := sz.y

		# 1. Atmospheric twilight sky gradient (calm, serene dusk horizon)
		var sky_bands: Array[Color] = [
			Color("#0b101b"),
			Color("#101726"),
			Color("#162033"),
			Color("#1e273c"),
			Color("#2a2f43"),
			Color("#3c3544"),
			Color("#513d3f"),
			Color("#694a3c"),
			Color("#7c573f"),
		]
		var horizon_y := h * 0.64
		var band_h := horizon_y / float(sky_bands.size())
		for i in range(sky_bands.size()):
			draw_rect(Rect2(0.0, float(i) * band_h, w, band_h + 2.0), sky_bands[i])

		# Soft amber dusk glow behind the valley pass
		var glow_cx := w * 0.68
		var glow_cy := horizon_y - 6.0
		for gi in range(4):
			var gr := (150.0 + float(gi) * 78.0) * clampf(w / 1280.0, 0.75, 1.4)
			draw_circle(Vector2(glow_cx, glow_cy), gr, Color(0.88, 0.56, 0.30, 0.045 - float(gi) * 0.008))

		# 2. Deterministic softly twinkling stars in upper twilight sky
		for si in range(56):
			var sx := float(MenuFormat.pick_index("menu:star:x:%d" % si, 1000)) / 1000.0 * w
			var sy := float(MenuFormat.pick_index("menu:star:y:%d" % si, 1000)) / 1000.0 * (horizon_y * 0.66)
			var s_sz := 2.0 if (si % 4 == 0) else 1.5
			var phase := float(si) * 0.73
			var twinkle := 0.72 + 0.28 * sin(_anim_t * 1.15 + phase)
			var alpha := (0.58 if (si % 3 == 0) else 0.34) * twinkle
			draw_rect(Rect2(sx, sy, s_sz, s_sz), Color(0.96, 0.92, 0.82, alpha))

		# 3. Pale crescent moon with gentle halo over open valley sky
		var moon_pos := Vector2(w * 0.72, h * 0.18)
		draw_circle(moon_pos, 42.0, Color(0.92, 0.86, 0.70, 0.06))
		draw_circle(moon_pos, 23.0, Color("#f2e5c2"))
		draw_circle(moon_pos + Vector2(8.5, -4.0), 19.5, Color("#151e30"))

		# 4. Distant mountain ridge silhouette
		var step_w := 24.0
		var cols := int(ceil(w / step_w)) + 1
		var far_col := Color("#1c2231")
		for ci in range(cols):
			var hh := 46.0 + float(MenuFormat.pick_index("menu:far:%d" % ci, 74))
			var x0 := float(ci) * step_w
			var y0 := horizon_y - hh
			draw_rect(Rect2(x0, y0, step_w + 1.0, h - y0), far_col)

		# 5. Subtle drifting valley mist ribbon
		var mist_drift := sin(_anim_t * 0.28) * 18.0
		draw_rect(Rect2(0.0, horizon_y - 16.0, w, 46.0), Color(0.72, 0.62, 0.52, 0.055))
		for mi in range(5):
			var mx := fposmod(float(mi) * (w * 0.24) + mist_drift * (1.0 + float(mi) * 0.15), w + 260.0) - 130.0
			draw_rect(Rect2(mx, horizon_y + 4.0 + float(mi % 2) * 10.0, 220.0, 14.0), Color(0.76, 0.68, 0.58, 0.045))

		# 6. Midground forested valley hills
		var mid_col := Color("#16201e")
		for ci in range(cols):
			var valley_dip := 42.0 * (1.0 - absf((float(ci) / float(maxi(1, cols - 1))) * 2.0 - 1.35))
			var hh := 60.0 - valley_dip + float(MenuFormat.pick_index("menu:mid:%d" % ci, 34))
			var x0 := float(ci) * step_w
			var y0 := horizon_y + 20.0 - hh
			draw_rect(Rect2(x0, y0, step_w + 1.0, h - y0), mid_col)

		# 7. Warm hamlet & inn silhouette nestled in the open right-center valley floor
		var inn_x := w * 0.66
		var inn_y := horizon_y + 20.0
		var flicker := 0.92 + 0.08 * sin(_anim_t * 3.2)
		# Soft hearthlight halo
		draw_circle(Vector2(inn_x, inn_y - 8.0), 54.0, Color(0.95, 0.68, 0.28, 0.075 * flicker))
		draw_rect(Rect2(inn_x - 36.0, inn_y - 24.0, 72.0, 34.0), Color("#14100d"))
		for r in range(6):
			var rw := 80.0 - float(r) * 10.0
			draw_rect(Rect2(inn_x - rw * 0.5, inn_y - 28.0 - float(r) * 4.0, rw, 5.0), Color("#241812"))
		draw_rect(Rect2(inn_x + 15.0, inn_y - 54.0, 8.0, 22.0), Color("#191411"))
		draw_rect(Rect2(inn_x - 21.0, inn_y - 14.0, 9.0, 10.0), Color(0.95 * flicker, 0.71 * flicker, 0.32 * flicker, 1.0))
		draw_rect(Rect2(inn_x - 4.0, inn_y - 14.0, 9.0, 10.0), Color(0.97 * flicker, 0.79 * flicker, 0.43 * flicker, 1.0))
		draw_rect(Rect2(inn_x + 13.0, inn_y - 14.0, 9.0, 10.0), Color(0.90 * flicker, 0.61 * flicker, 0.24 * flicker, 1.0))
		# Distant companion cottage lantern
		var cot_x := w * 0.54
		var cot_y := horizon_y + 24.0
		draw_rect(Rect2(cot_x - 16.0, cot_y - 14.0, 32.0, 18.0), Color("#14110e"))
		draw_rect(Rect2(cot_x - 20.0, cot_y - 20.0, 40.0, 7.0), Color("#211712"))
		draw_rect(Rect2(cot_x - 4.0, cot_y - 8.0, 6.0, 6.0), Color(0.92 * flicker, 0.67 * flicker, 0.30 * flicker, 0.92))
		# Gently drifting chimney smoke wisps
		for sm in range(5):
			var cycle := fposmod(_anim_t * 0.35 + float(sm) * 0.22, 1.0)
			var smx := inn_x + 17.0 + cycle * 26.0 + sin(_anim_t + float(sm)) * 3.0
			var smy := inn_y - 58.0 - cycle * 48.0
			var a_sm := (1.0 - cycle) * 0.22
			draw_rect(Rect2(smx, smy, 7.0 + cycle * 11.0, 6.0 + cycle * 4.0), Color(0.76, 0.73, 0.68, a_sm))

		# 8. Foreground dark pasture terrace
		draw_rect(Rect2(0.0, horizon_y + 38.0, w, h - (horizon_y + 38.0)), Color("#101511"))
		draw_rect(Rect2(0.0, horizon_y + 84.0, w, h - (horizon_y + 84.0)), Color("#0b0f0c"))

		# 9. Soft vignette for serene depth & contrast behind the left title column
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.04, 0.03, 0.02, 0.20))


# ------------------------------------------------------------------------------
# Live Animated 3D Golden-Hour Belorgard Valley Vista Backdrop (non-headless only)
# ------------------------------------------------------------------------------

class _GoldenHourValleyVista3D extends Control:
	var _svc: SubViewportContainer = null
	var _svp: SubViewport = null
	var _world_root: Node3D = null
	var _cam: Camera3D = null
	var _window_mat: StandardMaterial3D = null
	var _anim_t: float = 0.0
	var _torn_down: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotation = 0.0
		_build_diorama()

	func _exit_tree() -> void:
		teardown()

	func teardown() -> void:
		if _torn_down:
			return
		_torn_down = true
		if _world_root != null and is_instance_valid(_world_root):
			if _world_root.get_parent() != null:
				_world_root.get_parent().remove_child(_world_root)
			_world_root.free()
		_world_root = null
		_cam = null
		_window_mat = null
		if _svp != null and is_instance_valid(_svp):
			if _svp.get_parent() != null:
				_svp.get_parent().remove_child(_svp)
			_svp.free()
		_svp = null
		if _svc != null and is_instance_valid(_svc):
			if _svc.get_parent() != null:
				_svc.get_parent().remove_child(_svc)
			_svc.free()
		_svc = null

	func _build_diorama() -> void:
		_svc = SubViewportContainer.new()
		_svc.name = "VistaViewportContainer"
		_svc.set_anchors_preset(Control.PRESET_FULL_RECT)
		_svc.stretch = true
		_svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_svc.rotation = 0.0
		add_child(_svc)

		_svp = SubViewport.new()
		_svp.name = "VistaSubViewport"
		_svp.own_world_3d = true
		_svp.transparent_bg = false
		_svp.msaa_3d = Viewport.MSAA_2X
		_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_svc.add_child(_svp)

		_world_root = Node3D.new()
		_world_root.name = "GoldenHourValleyRoot"
		_svp.add_child(_world_root)

		# 1. Warm golden-hour Belorgard sky, volumetric-style horizon mist & low sun
		var env_n := WorldEnvironment.new()
		var env := Environment.new()
		var sky := Sky.new()
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.18, 0.36, 0.64)
		sky_mat.sky_horizon_color = Color(0.95, 0.72, 0.44)
		sky_mat.ground_bottom_color = Color(0.14, 0.20, 0.14)
		sky_mat.ground_horizon_color = Color(0.76, 0.60, 0.40)
		sky_mat.sun_angle_max = 22.0
		sky_mat.sun_curve = 0.08
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.80
		env.ambient_light_energy = 0.72
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = 1.05
		env.fog_enabled = true
		env.fog_light_color = Color(0.92, 0.78, 0.58)
		env.fog_sun_scatter = 0.36
		env.fog_density = 0.0016
		env.fog_height = 2.0
		env.fog_height_density = 0.04
		env.fog_sky_affect = 0.25
		env_n.environment = env
		_world_root.add_child(env_n)

		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-16.0, -48.0, 0.0)
		sun.light_color = Color(1.0, 0.84, 0.58)
		sun.light_energy = 1.65
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 140.0
		_world_root.add_child(sun)

		# 2. Rolling verdant green valley hills & shimmering creek
		var terr_mi := MeshInstance3D.new()
		terr_mi.name = "VistaHills"
		terr_mi.mesh = _build_vista_terrain_mesh()
		terr_mi.material_override = _VistaPropMatsT.create_terrain_material(-1.6)
		_world_root.add_child(terr_mi)

		var water_mi := MeshInstance3D.new()
		water_mi.name = "VistaRiver"
		var wplane := PlaneMesh.new()
		wplane.size = Vector2(22.0, 140.0)
		wplane.subdivide_width = 8
		wplane.subdivide_depth = 24
		water_mi.mesh = wplane
		water_mi.position = Vector3(-12.0, -1.6, -24.0)
		water_mi.material_override = _VistaPropMatsT.get_material("river_water")
		water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_root.add_child(water_mi)

		# 3. Distant lantern-lit Belorgard tavern, cottage & stone bridge silhouettes
		_build_vista_hamlet_silhouettes()

		# 4. Layered oak & pine silhouettes via OrganicFoliageScatter mesh library
		_build_vista_tree_groves()

		# 5. Gentle scenic overlook camera
		_cam = Camera3D.new()
		_cam.name = "VistaCamera"
		_cam.fov = 52.0
		_cam.near = 0.2
		_cam.far = 280.0
		_cam.current = true
		_world_root.add_child(_cam)
		_update_camera_glide(0.0)

		# Gentle atmospheric contrast wash (main left vignette handles title legibility cleanly)
		var wash := ColorRect.new()
		wash.name = "VistaContrastWash"
		wash.set_anchors_preset(Control.PRESET_FULL_RECT)
		wash.color = Color(0.04, 0.03, 0.025, 0.06)
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wash.rotation = 0.0
		add_child(wash)

	static func _vista_height(x: float, z: float) -> float:
		var valley_river := -12.0 + sin(z * 0.045) * 6.0
		var rdist := absf(x - valley_river)
		var riverbed := -2.8 * exp(-(rdist * rdist) / 68.0)
		var gentle_hills := sin(x * 0.042 + 0.6) * 2.8 + cos(z * 0.038 - 0.4) * 2.4 + sin((x + z) * 0.022) * 3.2
		var ridge_back := clampf((-z - 38.0) / 52.0, 0.0, 1.0)
		var peaks := ridge_back * ridge_back * (16.0 + 9.0 * absf(sin(x * 0.055 + 1.1)))
		var sides := clampf((absf(x) - 36.0) / 48.0, 0.0, 1.0)
		return riverbed + gentle_hills * clampf(rdist / 12.0, 0.15, 1.0) + peaks + sides * sides * 14.0

	static func _build_vista_terrain_mesh() -> ArrayMesh:
		const GRID := 48
		const SPAN := 180.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var step := SPAN / float(GRID)
		var h_pts := PackedVector3Array()
		h_pts.resize((GRID + 1) * (GRID + 1))
		for iz in range(GRID + 1):
			var z := 40.0 - float(iz) * step
			for ix in range(GRID + 1):
				var x := -SPAN * 0.5 + float(ix) * step
				h_pts[iz * (GRID + 1) + ix] = Vector3(x, _vista_height(x, z), z)
		for iz in GRID:
			for ix in GRID:
				var i00 := iz * (GRID + 1) + ix
				var i10 := i00 + 1
				var i01 := i00 + (GRID + 1)
				var i11 := i01 + 1
				var c := Color(0.0, 0.06, 0.04, 0.12)
				st.set_color(c); st.set_uv(Vector2(float(ix) / GRID, float(iz) / GRID)); st.add_vertex(h_pts[i00])
				st.set_color(c); st.set_uv(Vector2(float(ix + 1) / GRID, float(iz) / GRID)); st.add_vertex(h_pts[i10])
				st.set_color(c); st.set_uv(Vector2(float(ix + 1) / GRID, float(iz + 1) / GRID)); st.add_vertex(h_pts[i11])
				st.set_color(c); st.set_uv(Vector2(float(ix) / GRID, float(iz) / GRID)); st.add_vertex(h_pts[i00])
				st.set_color(c); st.set_uv(Vector2(float(ix + 1) / GRID, float(iz + 1) / GRID)); st.add_vertex(h_pts[i11])
				st.set_color(c); st.set_uv(Vector2(float(ix) / GRID, float(iz + 1) / GRID)); st.add_vertex(h_pts[i01])
		st.generate_normals()
		st.index()
		return st.commit()

	func _build_vista_hamlet_silhouettes() -> void:
		_window_mat = StandardMaterial3D.new()
		_window_mat.albedo_color = Color(1.0, 0.78, 0.36)
		_window_mat.emission_enabled = true
		_window_mat.emission = Color(1.0, 0.72, 0.28)
		_window_mat.emission_energy_multiplier = 3.2

		# Cozy Golden-Hour Belorgard Tavern on the right meadow terrace
		var tx := 14.0
		var tz := -18.0
		var ty := _vista_height(tx, tz)
		_add_cottage(Vector3(tx, ty, tz), Vector3(7.6, 4.4, 5.4), -0.32, true)
		_add_cottage(Vector3(24.0, _vista_height(24.0, -25.0), -25.0), Vector3(5.4, 3.3, 4.2), -0.58, false)

		# Stone Bridge spanning the golden-hour valley creek
		var br_pos := Vector3(-10.5, -0.4, -14.0)
		var br_mi := MeshInstance3D.new()
		var br_box := BoxMesh.new()
		br_box.size = Vector3(13.5, 1.4, 3.2)
		br_mi.mesh = br_box
		br_mi.position = br_pos
		br_mi.rotation.y = 0.14
		br_mi.material_override = _VistaPropMatsT.get_material("cobble_stone")
		_world_root.add_child(br_mi)

	func _add_cottage(pos: Vector3, sz: Vector3, yaw: float, is_tavern: bool) -> void:
		var root_c := Node3D.new()
		root_c.position = pos
		root_c.rotation.y = yaw
		_world_root.add_child(root_c)

		var wall := MeshInstance3D.new()
		var wbox := BoxMesh.new()
		wbox.size = sz
		wall.mesh = wbox
		wall.position = Vector3(0.0, sz.y * 0.5 - 0.6, 0.0)
		wall.material_override = _VistaPropMatsT.get_material("plaster_cream")
		root_c.add_child(wall)

		var roof := MeshInstance3D.new()
		var rprism := PrismMesh.new()
		rprism.size = Vector3(sz.x + 1.2, sz.y * 0.68, sz.z + 1.0)
		roof.mesh = rprism
		roof.position = Vector3(0.0, sz.y + sz.y * 0.34 - 0.6, 0.0)
		roof.material_override = _VistaPropMatsT.get_material("roof_thatch")
		root_c.add_child(roof)

		var win_count := 3 if is_tavern else 1
		for wi in win_count:
			var win := MeshInstance3D.new()
			var wq := BoxMesh.new()
			wq.size = Vector3(0.85, 0.95, 0.18)
			win.mesh = wq
			var wx := (float(wi) - float(win_count - 1) * 0.5) * 1.9
			win.position = Vector3(wx, sz.y * 0.42 - 0.4, sz.z * 0.5 + 0.06)
			win.material_override = _window_mat
			win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_c.add_child(win)

	func _build_vista_tree_groves() -> void:
		var oak_pair := _VistaFoliageT.build_tree_meshes("oak")
		var pine_pair := _VistaFoliageT.build_tree_meshes("pine")

		var oak_spots: Array[Vector3] = []
		var pine_spots: Array[Vector3] = []
		for i in 26:
			var fx := (float(MenuFormat.pick_index("vista:oak:x:%d" % i, 1000)) / 1000.0 - 0.5) * 105.0
			var fz := -8.0 - (float(MenuFormat.pick_index("vista:oak:z:%d" % i, 1000)) / 1000.0) * 62.0
			if absf(fx - 15.0) < 9.5 and absf(fz - (-19.0)) < 8.5:
				continue
			if absf(fx - (-12.0)) < 9.0:
				continue
			var fy := _vista_height(fx, fz)
			if fy > -0.6:
				oak_spots.append(Vector3(fx, fy - 0.25, fz))
		for i in 32:
			var px := (float(MenuFormat.pick_index("vista:pine:x:%d" % i, 1000)) / 1000.0 - 0.5) * 130.0
			var pz := -34.0 - (float(MenuFormat.pick_index("vista:pine:z:%d" % i, 1000)) / 1000.0) * 68.0
			var py := _vista_height(px, pz)
			if py > 0.2:
				pine_spots.append(Vector3(px, py - 0.3, pz))

		_spawn_tree_batch("VistaOaks", oak_pair, "canopy_oak", oak_spots)
		_spawn_tree_batch("VistaPines", pine_pair, "canopy_pine", pine_spots)

	func _spawn_tree_batch(prefix: String, pair: Dictionary, canopy_preset: String, spots: Array[Vector3]) -> void:
		if spots.is_empty():
			return
		var trunk_m: ArrayMesh = pair.get("trunk", null) as ArrayMesh
		var canopy_m: ArrayMesh = pair.get("canopy", null) as ArrayMesh
		if trunk_m == null or canopy_m == null:
			return
		var t_mm := MultiMesh.new()
		t_mm.transform_format = MultiMesh.TRANSFORM_3D
		t_mm.mesh = trunk_m
		t_mm.instance_count = spots.size()

		var c_mm := MultiMesh.new()
		c_mm.transform_format = MultiMesh.TRANSFORM_3D
		c_mm.mesh = canopy_m
		c_mm.instance_count = spots.size()

		for i in spots.size():
			var sc := 0.85 + float(i % 5) * 0.12
			var yaw := float(i) * 1.618
			var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), spots[i])
			t_mm.set_instance_transform(i, xf)
			c_mm.set_instance_transform(i, xf)

		var t_mmi := MultiMeshInstance3D.new()
		t_mmi.name = prefix + "_Trunks"
		t_mmi.multimesh = t_mm
		t_mmi.material_override = _VistaPropMatsT.get_material("dark_beam")
		_world_root.add_child(t_mmi)

		var c_mmi := MultiMeshInstance3D.new()
		c_mmi.name = prefix + "_Canopies"
		c_mmi.multimesh = c_mm
		c_mmi.material_override = _VistaPropMatsT.get_foliage_material(canopy_preset)
		_world_root.add_child(c_mmi)

	func _update_camera_glide(t: float) -> void:
		if _cam == null or not is_instance_valid(_cam):
			return
		var gx := -4.0 + sin(t * 0.085) * 9.5
		var gz := 16.0 + cos(t * 0.065) * 3.5
		var gy := maxf(5.8, _vista_height(gx, gz) + 4.4)
		_cam.position = Vector3(gx, gy, gz)
		_cam.look_at(Vector3(6.5, 1.6, -24.0), Vector3.UP)

	func _process(dt: float) -> void:
		if _torn_down or not is_visible_in_tree():
			return
		_anim_t += clampf(dt, 0.0, 0.1)
		_update_camera_glide(_anim_t)
		if _window_mat != null:
			_window_mat.emission_energy_multiplier = 3.0 + 0.35 * sin(_anim_t * 2.8)
