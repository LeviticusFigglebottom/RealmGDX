class_name MainMenu
extends Control
## The RealmGDX title screen and its windows (docs/UI_GODOT_AUDIT_SPEC.md S01-S04, S30).
##
##   - Title: the live Belorgard green behind a soft vignette (`title_backdrop.gd`), the wordmark and at most five
##     gilt plaques on the left (Continue when a valid save exists, New Journey, Load Journey, Settings, Quit),
##     Co-op and Credits as small text links in the corner.
##   - New Journey: one centred window, two steps ("Your realm", "Where you begin"), then Begin. The schema knobs
##     and the watch-history view sit behind one "Advanced" door (a second, tabbed window).
##   - Load Journey: saves as cards, newest first, one Load button.
##   - Settings: the shared `res://ui/settings_window.gd`.
##   - Credits: CREDITS.md typeset. Co-op: who is here and who is ready.
##   - Developer surfaces (Realm Tools, scene jumps, World Codex, co-op sync details) are built but never shown on
##     the player path; `set_realm_tools_open()` / `toggle_realm_tools()` open them.
##
## Every window is a `UiWindow` over the backdrop; none is full screen. All player state is per `player_slot`
## (no singletons); input is InputMap actions only; no raw RNG.

signal start_world(session_config: Dictionary)
signal load_world(save_path: String, header: Dictionary)
signal prefs_changed(slot: int, key: String, value: Variant)
signal screen_changed(screen_name: String)
signal theme_selected(theme_id: String, pack: Dictionary)
signal coop_lobby_updated(telemetry: Dictionary)
signal locale_changed(slot: int, locale: String, rebound_count: int)
signal quit_requested()

const GRAPHICS_QUALITY_SCRIPT_PATH := "res://polish/graphics_quality.gd"
const SETTINGS_WINDOW_PATH := "res://ui/settings_window.gd"
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const L10nRuntimeBridgeT := preload("res://ui/l10n_runtime_bridge.gd")
const TitleBackdropT := preload("res://scenes/menu/title_backdrop.gd")
const TownNameT := preload("res://scenes/valley/town_name.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const UiWindowT := preload("res://ui/kit/ui_window.gd")
const CardButton := preload("res://ui/kit/card_button.gd")
const MoreBelow := preload("res://ui/kit/more_below.gd")
const DevGateT := preload("res://core/dev_gate.gd")
const JourneyStartT := preload("res://scenes/valley/journey_start.gd")
const JourneyKnobsT := preload("res://core/journey_knobs.gd")   # c-config: history years, watch first, stale watch world

const SCREEN_TITLE := "title"
const SCREEN_NEW_GAME := "new_game"
const SCREEN_LOAD_GAME := "load_game"
const SCREEN_COOP := "coop"
const SCREEN_CODEX := "codex"
const SCREEN_SETTINGS := "settings"
const SCREEN_CREDITS := "credits"
## P5 creator: New Journey's third step, who you are (scenes/menu/creator/character_creator.gd).
const SCREEN_CREATOR := "creator"

## The flow's step ids, kept at their old indices so callers of `set_wizard_step(i)` still land somewhere sane:
## 0 and 1 are the first page ("Your realm"), 4 is the second ("Where you begin"); 2 and 3 open the Advanced
## window on its World Rules and History tabs.
const WIZARD_STEPS: Array[String] = ["theme", "preset", "customise", "watch", "spawn"]
const WIZARD_LABELS: Dictionary = {
	"theme": "menu.your_realm",
	"preset": "menu.your_realm",
	"customise": "menu.world_rules",
	"watch": "menu.history",
	"spawn": "menu.where_you_begin",
}
const STEP_REALM := 1
const STEP_RULES := 2
const STEP_HISTORY := 3
const STEP_ORIGIN := 4

const SETTINGS_TAB_IDS: Array[String] = ["display", "audio", "controls", "accessibility", "gameplay"]
const SETTINGS_TAB_ALIASES: Dictionary = {
	"graphics": "display",
	"video": "display",
	"input": "controls",
	"save": "gameplay",
}

const GRAPHICS_QUALITY_OPTIONS: Array[String] = ["Low", "Medium", "High", "Ultra"]  # l10n: ok (the values the settings file keeps)
const SHADOW_QUALITY_OPTIONS: Array[String] = ["Off", "Low", "Medium", "High"]  # l10n: ok (the values the settings file keeps)
const FOLIAGE_DENSITY_OPTIONS: Array[String] = ["Low", "Medium", "High", "Ultra"]  # l10n: ok (the values the settings file keeps)
const FPS_CAP_VALUES: Array[int] = [0, 30, 60, 90, 120, 144]
const FPS_CAP_LABELS: Array[String] = ["Uncapped", "30 FPS", "60 FPS", "90 FPS", "120 FPS", "144 FPS"]

## Title column: 420 du wide, 48 du inside the safe frame (docs/UI_GODOT_AUDIT_SPEC.md S01).
const NAV_WIDTH := 420.0
const NAV_INSET := 48.0
const WINDOW_JOURNEY := Vector2(1180, 800)
const WINDOW_LOAD := Vector2(920, 720)
const WINDOW_CREDITS := Vector2(860, 760)
const WINDOW_COOP := Vector2(760, 640)
const WINDOW_CODEX := Vector2(1360, 836)
const WINDOW_TOOLS := Vector2(640, 620)
const WINDOW_SCRIM := 0.46

## The picture on each world card: biome words, banner colour, mood tag, settlement tier, burning.
const PRESET_ART: Dictionary = {  # l10n: ok (names of the art, never shown)
	"old_empire": ["temperate plain", "#c9a24a", "CROWN", 4, false],
	"shattered_provinces": ["forest wood", "#a8402e", "WAR", 2, false],
	"free_cities": ["river lake", "#3f78b0", "CHARTER", 4, false],
	"frontier_colonies": ["pine upland", "#5a8a4a", "GROWTH", 1, false],
	"daggerfall_classic": ["arid steppe", "#b0803a", "PEACE", 3, false],
	"dark_age": ["dark ash", "#5a5560", "PLAGUE", 1, true],
}
## One sentence per world card, said to a player (the preset files carry designer shorthand).
const PRESET_SENTENCES: Dictionary = {
	"old_empire": "menu.one_vast_realm_rules_from_sea",
	"shattered_provinces": "menu.a_dozen_feuding_lords_shifting",
	"free_cities": "menu.rich_trading_cities_proud",
	"frontier_colonies": "menu.young_settlements_cut_from_the",
	"daggerfall_classic": "menu.a_wide_land_thick_with_dungeons",
	"dark_age": "menu.few_hearths_are_left_alight_and",
}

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
var active_theme_id: String = ThemeData.DEFAULT_ID
var sound_bank: SoundBank = null
var l10n_bridge: L10nRuntimeBridge = null
var _ui_foley_count: int = 0

var current_screen: String = SCREEN_TITLE
var current_wizard_step: int = 1
var current_settings_tab: String = "display"
var advanced_world_rules_open: bool = false
var realm_tools_open: bool = false
## Developer view of the co-op lobby (lockstep tick, state hashes, the raw CoopLobbyHud). Off on the player path.
var coop_dev_details_open: bool = false

var discovered_saves: Array[Dictionary] = []
var latest_valid_save: Dictionary = {}
## Said under Continue when the newest save was damaged (a power cut, a full disk) and an earlier one is used; "" otherwise.
var save_notice := ""
## The launcher's word under Continue: the last journey asked for could not be opened ("" when it could).
var load_notice := ""
const SAVE_FELL_BACK := "menu.your_last_save_was_damaged_this"
var credits_text_loaded: String = ""
var credits_source_path: String = ""

## One entry per client pref ({key, type, tab}); the widgets themselves live in the shared settings window.
var settings_widget_registry: Dictionary = {}
## The four graphics choices ({options}); their widgets live in the shared settings window.
var graphics_widget_registry: Dictionary = {}
var graphics_settings: Dictionary = {
	"quality": "High",  # l10n: ok (a value the settings file keeps)
	"shadow_quality": "High",  # l10n: ok (a value the settings file keeps)
	"foliage_density": "High",  # l10n: ok (a value the settings file keeps)
	"fps_cap": 60,
}
var schema_ui_handle: Dictionary = {}
var watch_ui_handle: Dictionary = {}
var spawn_ui_handle: Dictionary = {}

var _gilt_theme: Theme = null
var _neutral_theme: Theme = null
var _vellum_theme: Theme = null
var _active_theme_ui: Theme = null
var _seed_roll_counter: int = 0
var _seed_is_his := false             # typed, rolled or set: no world's own first seed (FirstSeeds) comes over it any more
var _initialized: bool = false
var _last_viewport_h: int = 900

# UI nodes
var _backdrop: Control = null
var _backdrop_3d: Control = null
var _backdrop_rests := false
var _title_vignette: TextureRect = null
var _title_edge_vignette: TextureRect = null
var _root_margin: MarginContainer = null
var _screen_host: Control = null
var _window_root: Control = null

var _title_view: Control = null
var _title_column: VBoxContainer = null
var _nav_wrap: VBoxContainer = null
var _nav_scroll: ScrollContainer = null
var _nav_panel: PanelContainer = null
var _nav_vb: VBoxContainer = null
var _title_eyebrow_lbl: Label = null
var _wordmark_lbl: Label = null
var _title_subtitle_lbl: Label = null
var _title_rule: Control = null
var _locale_toggle_btn: Button = null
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
var _coop_lobby_parts: Control = null
var _codex_btn: Button = null
var _codex_link_btn: Button = null
## Stage 3 C5: the Mod Manager (the Realm Ledger with only its mods page), from the title's Mods link.
var _mods_link_btn: Button = null
var mod_manager: RealmLedgerHost = null
var _settings_btn: Button = null
var _credits_btn: Button = null
var _quit_btn: Button = null
var _coop_link_btn: Button = null
var _credits_link_btn: Button = null
var _realm_tools_btn: Button = null
var _realm_tools_backdrop: Control = null
var _realm_tools_panel: PanelContainer = null

var _new_game_view: Control = null
## P5 creator: the character creator (its window) and the chunk it last made (kept while the menu lives, so Back
## and forth through New Journey keeps the character). `creator_enabled` false restores the old two-step wizard.
var creator_enabled: bool = true
## VISION P2: the way this journey begins (data/config/experiences.json, JourneyExperiences): the opening's road,
## optionally the world preset and whose life to take over. Applied to the place once per choice (`_experience_applied`).
var experience_id: String = JourneyExperiences.default_id()
var _experience_rules: Dictionary = {}      # rule -> {before, set}: the realm rules the chosen way to begin has set
var _experience_applied := ""
## "Rule a Realm": the realm chosen of the three this world offers (CrownPicker; docs/cloud/u/CROWNS.md), counted once
## per grown world (`_crowns_key`) and never per frame.
var crown_id := CrownPicker.GREAT
var _crowns: Dictionary = {}
var _crowns_key := ""
var _crowns_asked := 0            # the newest request to count them; an older one that wakes later does nothing
var _grown_for_war := false       # the grown world's history ran on until there was a war (WarStart)
var _war_town := 0                # and the town whose serjeant has a company to call out (0: none)
var _crown_home := 0              # the capital the slot was placed in by its realm (0: the first place on offer)
var _crown_box: VBoxContainer = null
## Where this slot's journey begins (the value `start.place` takes; JourneyPlaces).
var journey_places := JourneyPlaces.new():
	set(v):
		journey_places = v
		if not v.arrived.is_connected(_on_places_arrived):
			v.arrived.connect(_on_places_arrived)
var _start_place: Dictionary = {}
var _land_world := 0                   # the world `_home_id` was found for
var _home_id := 0                      # the settlement the journey begins in (_find_home)
var _creator_view: CharacterCreator = null
var journey_creator: Dictionary = {}
var _advanced_view: Control = null
var _advanced_body: VBoxContainer = null
var _wizard_advanced_toggle_btn: Button = null
var _wizard_body: VBoxContainer = null
var _wizard_scroll: ScrollContainer = null
var _wizard_back_btn: Button = null
var _wizard_next_btn: Button = null
var _wizard_quick_begin_btn: Button = null
var _wizard_status_lbl: Label = null
var _seed_spin: SpinBox = null
var _preset_forecast_lbl: Label = null
var _preset_cards_buttons: Dictionary = {}
var _preset_card_panels: Dictionary = {}
var _theme_cards_buttons: Dictionary = {}

var _load_view: Control = null
var _load_list_vb: VBoxContainer = null
var _load_btn_go: Button = null
var _load_selected_path: String = ""
var _load_card_buttons: Dictionary = {}

var _settings_view: Control = null
var _settings_notice: Control = null

var _credits_view: Control = null
var _credits_list_vb: VBoxContainer = null

var _coop_view: Control = null
var _coop_status_lbl: Label = null
var _coop_roster_vb: VBoxContainer = null
var _coop_invite_lbl: Label = null
var _coop_ready_btn: Button = null
var _coop_dev_box: VBoxContainer = null
var _coop_dev_lbl: Label = null
var _coop_tick_btn: Button = null
var _coop_back_btn: Button = null
var coop_lobby_hud: CoopLobbyHud = null
var coop_transport: LoopbackTransport = null
var coop_host: CoopSessionHost = null
var coop_peer: CoopSessionClient = null
var _coop_scratch_dir: String = ""

var _codex_view: Control = null
var _codex_status_lbl: Label = null
var _codex_back_btn: Button = null
var _codex_host: Control = null
var codex_model: WorldCodexModel = null
var codex_screen: WorldCodexScreen = null
var _codex_chronicle: Object = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preload("res://ui/kit/our_world_names.gd").ensure()   # names of our own world, put right on every page (first-look)
	ensure_initialized()
	_own_sound.call_deferred()


## first-look, round seven: the title stood silent for the whole New Journey (nobody attached a SoundBank to the menu):
## with a window and none given, the menu keeps its own, for the buttons' clicks and the town's tune under the title,
## which the valley's own music takes over from when the journey begins.
func _own_sound() -> void:
	if DisplayServer.get_name() == "headless" or (sound_bank != null and is_instance_valid(sound_bank)) or not is_inside_tree():
		return
	var sb := SoundBank.new()
	sb.name = "MenuSound"
	add_child(sb)
	attach_sound_bank(sb)
	sb.set_music(&"shop_theme", 3.0, 0, -14.0)
	visibility_changed.connect(_own_sound_follows)


## The launcher only hides the menu under a journey (and stops its processing, so no fade): the tune stops at once
## and starts again when the menu comes back.
func _own_sound_follows() -> void:
	var sb := get_node_or_null(^"MenuSound") as SoundBank
	if sb != null:
		sb.set_music(&"shop_theme" if is_visible_in_tree() else &"", 3.0 if is_visible_in_tree() else 0.0, 0, -14.0)


func _exit_tree() -> void:
	_town_name = TownNameT.swap(_town_name, "")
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
	var rec := sound_bank.play_ui(WorldAudioBridge.UI_FOLEY_CUES.get(action, action), s_val, player_slot, SoundBank.BUS_SFX, 0.0, 1.0)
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
	AccessibilityLive.apply_ui_scale(self, prefs_store, player_slot)   # B9: display.ui_scale on the Title too

	if input_binder == null:
		input_binder = InputBinder.new(true, "", prefs_dir)
		input_binder.load_slot(player_slot)
		input_binder.sync_from_client_prefs(player_slot, prefs_store)
		input_binder.apply_slot_to_input_map(player_slot)

	if schema_config == null:
		schema_config = M6SchemaConfig.new()
		schema_config.load_all()
		schema_config.note_gore(String(prefs_store.get_pref(player_slot, "gameplay.gore")))
		_offer_first_seed()

	if watch_mode == null:
		watch_mode = M6WatchMode.new()
		watch_mode.land_of = _land_of

	if spawn_picker == null:
		spawn_picker = M6SpawnPicker.new()
		spawn_picker.land_of = _land_of
		journey_places = journey_places    # its `arrived` is heard from here on

	if l10n_bridge == null:
		l10n_bridge = L10nRuntimeBridgeT.new(null, true)
	if not l10n_bridge.locale_changed.is_connected(_on_l10n_locale_changed):
		l10n_bridge.locale_changed.connect(_on_l10n_locale_changed)

	if theme_registry == null:
		theme_registry = build_default_theme_registry()
	if theme_registry != null:
		if not theme_registry.has_pack(active_theme_id):
			var ids := registered_theme_ids()
			active_theme_id = ids[0] if not ids.is_empty() else ThemeData.DEFAULT_ID
		if theme_registry.has_pack(active_theme_id):
			theme_registry.switch_theme(active_theme_id)
	schema_config.theme_id = active_theme_id

	# 2. Build live UiSkin themes ("neutral" for menu chrome + active theme skin)
	_load_graphics_settings()
	GraphicsQuality.apply_preset(GraphicsQuality.chosen(prefs_store, player_slot))      # the title is drawn as he chose, like the valley
	_rebuild_themes()

	# 3. Build scene hierarchy
	_build_root_layout()
	_apply_responsive_title_sizing()
	refresh_save_discovery()
	_refresh_credits_view()
	show_screen(SCREEN_TITLE)

var _town_name: Translation = null   # the first town on offer under the name players know (town_name.gd)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _initialized:
		_apply_responsive_title_sizing()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_town_name = TownNameT.swap(_town_name, "")   # the valley tells its own


## Text size helper: `base` du at the player's text scale, never under `floor_du`.
func _fs(base: float, floor_du: int = Metrics.FLOOR_LABEL) -> int:
	return Metrics.font(base, _effective_text_scale(), floor_du)


var _realm_cards: GridContainer = null


## Three realms a row, two where a name would not fit beside its picture (docs/cloud/t/UI_SCALE.md).
func _fit_realm_cards() -> void:
	if _realm_cards == null or not is_instance_valid(_realm_cards) or not is_inside_tree():
		return
	var w := Metrics.canvas_size(get_viewport()).x
	_realm_cards.columns = 2 if w < 1000.0 or w / _effective_text_scale() < 712.0 else 3


func _fit_nav_scroll() -> void:
	if _title_column != null and _nav_scroll != null and _title_column.size.y > 1.0:
		_nav_scroll.custom_minimum_size.y = minf(_nav_wrap.get_combined_minimum_size().y, _title_column.get_parent_area_size().y)


func _apply_responsive_title_sizing() -> void:
	if _title_column == null or _nav_wrap == null:
		return
	var is_pseudo := (get_active_locale() == L10nRuntimeBridgeT.PSEUDO_LOCALE)
	var host_w := _screen_host.size.x if (_screen_host != null and _screen_host.size.x > 1.0) else (Metrics.CANVAS_W_16_9 - 2.0 * Metrics.SAFE)
	var nav_w := clampf(NAV_WIDTH * (1.2 if is_pseudo else 1.0), 300.0, maxf(300.0, host_w - NAV_INSET))
	_title_column.offset_left = NAV_INSET
	_title_column.offset_right = NAV_INSET + nav_w
	_nav_wrap.custom_minimum_size = Vector2(nav_w, 0)
	# Larger text: the wordmark (a logo, not words to read) and the air between plaques give way, so the five plaques
	# still stand on a 720-high canvas at text 1.75 (CONTROLS_WORDS.md).
	var host_h := _screen_host.size.y if (_screen_host != null and _screen_host.size.y > 1.0) else Metrics.CANVAS_H
	var big_text := _effective_text_scale() >= 1.5 or host_h < 640.0
	if _nav_vb != null:
		_nav_vb.add_theme_constant_override(&"separation", 6 if big_text else 10)
	if _wordmark_lbl != null:
		_wordmark_lbl.add_theme_font_size_override(&"font_size", 40 if is_pseudo else (60 if big_text else 72))
	if _title_subtitle_lbl != null:
		_title_subtitle_lbl.add_theme_font_size_override(&"font_size", _fs(16 if is_pseudo else 19, Metrics.FLOOR_BODY))
	if _continue_sub_lbl != null:
		_continue_sub_lbl.add_theme_font_size_override(&"font_size", _fs(16, Metrics.FLOOR_BODY))
	# Plaque text never under 18 du; the pseudo locale's +35% strings take the floor so they stay on the plaque.
	var btn_font := 18 if is_pseudo else maxi(18, _fs(21))
	for b: Button in [_continue_btn, _new_game_btn, _load_btn, _settings_btn, _quit_btn]:
		if b != null:
			b.custom_minimum_size = Vector2(0, 54)
			b.add_theme_font_size_override(&"font_size", btn_font)
	for b: Button in [_coop_link_btn, _credits_link_btn]:
		if b != null:
			b.add_theme_font_size_override(&"font_size", _fs(17, Metrics.FLOOR_BODY))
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

## The title's own wording (the catalog rows for these keys still carry the earlier wording, which other screens
## and tests read). English shows it as written; the pseudo locale shows the same strings pseudo-localised, so the
## stress pass measures the words the player will see.
const CALM_TITLE_COPY: Dictionary = {
	"wordmark": "menu.realm",
	"subtitle": "menu.a_realm_that_remembers_what",
	"continue": "menu.continue",
	"new": "menu.new_journey",
	"load": "menu.load_journey",
	"settings": "menu.settings",
	"quit": "menu.quit_2",
}


func _sync_calm_title_copy() -> void:
	var pseudo := get_active_locale() == L10nRuntimeBridgeT.PSEUDO_LOCALE
	var targets: Dictionary = {
		"wordmark": _wordmark_lbl, "subtitle": _title_subtitle_lbl, "continue": _continue_btn, "new": _new_game_btn,
		"load": _load_btn, "settings": _settings_btn, "quit": _quit_btn,
	}
	for k: String in targets.keys():
		var c: Control = targets[k]
		if c == null or not is_instance_valid(c):
			continue
		var text := ScreenWords.w(CALM_TITLE_COPY[k])
		if pseudo:
			text = L10nRuntimeBridgeT.L10nT.generate_pseudo_string(text)
		c.set(&"text", text)


func _refresh_locale_toggle_chrome() -> void:
	if _locale_toggle_btn == null or not is_instance_valid(_locale_toggle_btn):
		return
	var is_pseudo := (get_active_locale() == L10nRuntimeBridgeT.PSEUDO_LOCALE)
	_locale_toggle_btn.text = ScreenWords.w("menu.pseudo_35") if is_pseudo else "EN"
	_locale_toggle_btn.theme_type_variation = &"PrimaryButton" if is_pseudo else &""


## Builds the game's ThemeRegistry: the default theme, every data theme (`data/themes/<id>/theme.json`) and every
## script pack (ThemeRegistry.build_default; no theme but the default is named here).
static func build_default_theme_registry() -> ThemeRegistry:
	return ThemeRegistry.build_default()

## Returns registered theme IDs in display order: the default theme first, then the others by id.
func registered_theme_ids() -> Array[String]:
	if theme_registry == null:
		return [ThemeData.DEFAULT_ID]
	return theme_registry.ordered_ids()


## The settings New Journey offers: those with a world of their own (ThemeRegistry.has_world).
func offered_theme_ids() -> Array[String]:
	return theme_registry.offered_ids() if theme_registry != null else ([ThemeData.DEFAULT_ID] as Array[String])

func _effective_text_scale() -> float:
	var tscale := 1.0
	if prefs_store != null:
		var ts_v: Variant = prefs_store.get_pref(player_slot, "accessibility.text_size")
		if (ts_v is float or ts_v is int) and not (ts_v is bool):
			tscale = clampf(float(ts_v), 0.75, 1.75)   # the largest text size Settings offers (client_prefs 0.85..1.75)
	return tscale

func _build_theme_ui_for_pack(pack: Dictionary, tscale: float = -1.0) -> Theme:
	var eff_scale := tscale if tscale > 0.0 else _effective_text_scale()
	# A pack whose skin is one of the named skins gets that skin; any other pack's own skin spec is built (data, not
	# a theme branch: the default theme's pack carries the named hearthfolk skin).
	var skin_v: Variant = pack.get("ui_skin", {})
	var named := String((skin_v as Dictionary).get("id", "")) if skin_v is Dictionary else ""
	if named != "" and UiSkin.known_skin_ids().has(named):
		return UiSkin.build_theme(named, eff_scale, _last_viewport_h)
	if skin_v is Dictionary and not (skin_v as Dictionary).is_empty():
		return UiSkin.build_theme_from_spec(skin_v as Dictionary, eff_scale, _last_viewport_h)
	return UiSkin.build_theme("hearthfolk", eff_scale, _last_viewport_h)

func _all_windows() -> Array[Control]:
	var out: Array[Control] = []
	for w: Control in [_new_game_view, _advanced_view, _load_view, _credits_view, _coop_view, _codex_view, _realm_tools_backdrop, _settings_notice]:
		if w != null and is_instance_valid(w):
			out.append(w)
	return out


func _rebuild_themes() -> void:
	var tscale := _effective_text_scale()
	_gilt_theme = Art.theme("menu_gilt", tscale)
	# `_neutral_theme` is the menu's chrome theme (older callers read it by this name).
	_neutral_theme = _gilt_theme
	_vellum_theme = UiSkin.build_theme("hearthfolk", tscale, _last_viewport_h)
	if theme_registry != null and theme_registry.has_pack(active_theme_id):
		_active_theme_ui = _build_theme_ui_for_pack(theme_registry.get_pack(active_theme_id), tscale)
	else:
		_active_theme_ui = _vellum_theme
	theme = _gilt_theme
	for w: Control in _all_windows():
		w.call(&"configure", {"text_scale": tscale})
	if _settings_view != null and is_instance_valid(_settings_view) and _settings_view.has_method(&"set_text_scale"):
		_settings_view.call(&"set_text_scale", tscale)
	if coop_lobby_hud != null and is_instance_valid(coop_lobby_hud):
		coop_lobby_hud.apply_skin("neutral", _last_viewport_h, tscale)
	if codex_screen != null and is_instance_valid(codex_screen):
		codex_screen.apply_skin(codex_screen.get_active_skin_id(), clampf(tscale, 0.9, 1.30), _last_viewport_h)
	if _title_view != null:
		_apply_title_cinematic_styles()
		_apply_responsive_title_sizing()


## Switches the active world setting live (ThemeRegistry, SchemaConfig and the setting row on "Your realm").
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
	if not PackPresets.fits(schema_config.active_preset_id, norm):
		select_preset(schema_config.preset_order[0])
	_setting_pages_changed()
	var pack := theme_registry.get_pack(norm)
	_active_theme_ui = _build_theme_ui_for_pack(pack)
	for tid_k in _theme_cards_buttons.keys():
		var b: Button = _theme_cards_buttons[tid_k]
		if is_instance_valid(b):
			var is_sel := (String(tid_k) == norm)
			b.set_pressed_no_signal(is_sel)
			b.theme_type_variation = &"PrimaryButton" if is_sel else &""
	if _wizard_status_lbl != null and is_instance_valid(_wizard_status_lbl) and current_screen == SCREEN_NEW_GAME:
		_wizard_status_lbl.text = ScreenWords.w("menu.setting", {"name": String(pack.get("name", norm.capitalize()))})
	theme_selected.emit(norm, pack)
	var ui_skin_d: Dictionary = pack.get("ui_skin", {}) as Dictionary
	return {
		"ok": true,
		"theme_id": norm,
		"name": String(pack.get("name", norm)),
		"ui_skin_id": String(ui_skin_d.get("id", "")),
		"registry_hash": String(pack.get("registry_hash", "")),
	}


## Whether New Journey has the page part `id` ("experience", "origin", "world": the game's worlds and what becomes of them) under the chosen setting: a setting with a town of
## its own lists what it has ("new_journey:<id>" in its structures/town.json `offers`).
func _setting_has(id: String) -> bool:
	return ThemeTown.offers_in(active_theme_id, "new_journey:" + id)


## Another setting was chosen: what was picked on a page it does not have is set aside, and the page is drawn anew.
func _setting_pages_changed() -> void:
	if experience_id != "" and not _setting_has("experience"):
		select_experience("")
	if _taking_over() and not _setting_has("origin"):
		choose_takeover(0)
	if current_screen == SCREEN_NEW_GAME:
		_sync_wizard_chrome()
		_rebuild_wizard_step_body.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event == null:
		return
	if InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back"):
		if current_screen == SCREEN_TITLE and realm_tools_open:
			set_realm_tools_open(false)
			get_viewport().set_input_as_handled()
		elif current_screen == SCREEN_NEW_GAME:
			if advanced_world_rules_open:
				set_advanced_world_rules_open(false)
			elif current_wizard_step == STEP_ORIGIN:
				set_wizard_step(STEP_REALM)
			else:
				show_screen(SCREEN_TITLE)
			get_viewport().set_input_as_handled()
		elif current_screen == SCREEN_CREATOR and _creator_view != null:
			_creator_view.call(&"_go", -1)          # one page back; from the first page, back to Where you begin
			get_viewport().set_input_as_handled()
		elif current_screen != SCREEN_TITLE:
			show_screen(SCREEN_TITLE)
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------------------------
# Public Navigation & Flow API
# ------------------------------------------------------------------------------

func is_realm_tools_open() -> bool:
	return realm_tools_open and _realm_tools_backdrop != null and is_instance_valid(_realm_tools_backdrop) and _realm_tools_backdrop.visible


## Developer surface (scene jumps, World Codex, co-op sync details, pseudo-locale). Never on the player path.
func set_realm_tools_open(open_now: bool) -> bool:
	ensure_initialized()
	realm_tools_open = open_now and DevGateT.dev_tools_enabled()
	if _realm_tools_backdrop != null and is_instance_valid(_realm_tools_backdrop):
		_realm_tools_backdrop.visible = open_now
	return is_realm_tools_open()


func toggle_realm_tools() -> bool:
	return set_realm_tools_open(not is_realm_tools_open())


## Opens the Mod Manager over the title: the installed data packs (valid, staged for the next start, clashing) and
## the saves on disk, through SettingsModsSaveModel; the host (slot 0) turns packs on or off and keeps the list.
## `mods_dir` "" = the game's own mods folder. Returns the window's host.
func open_mod_manager(mods_dir := "") -> RealmLedgerHost:
	if mod_manager == null or not is_instance_valid(mod_manager):
		mod_manager = RealmLedgerHost.new()
		mod_manager.only_pages = [&"mods"]
		mod_manager.text_scale = _effective_text_scale()
		mod_manager.manage_mouse_mode = false        # the title already shows the cursor
		add_child(mod_manager)
		mod_manager.bind({"session": null, "mods_dir": mods_dir})
		mod_manager.closed.connect(func(_slot: int) -> void:
			if _mods_link_btn != null and is_instance_valid(_mods_link_btn) and _mods_link_btn.is_visible_in_tree():
				_mods_link_btn.grab_focus())
	mod_manager.open(&"mods")
	return mod_manager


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
	if screen_name != SCREEN_NEW_GAME and advanced_world_rules_open:
		_set_advanced_visible(false)
	current_screen = screen_name
	if _title_vignette != null and is_instance_valid(_title_vignette):
		_title_vignette.visible = (screen_name == SCREEN_TITLE)
	if _title_view != null:
		_title_view.visible = (screen_name == SCREEN_TITLE)
	if _new_game_view != null:
		_new_game_view.visible = (screen_name == SCREEN_NEW_GAME)
	if _creator_view != null:
		_creator_view.visible = (screen_name == SCREEN_CREATOR)
	if _load_view != null:
		_load_view.visible = (screen_name == SCREEN_LOAD_GAME)
	if _coop_view != null:
		_coop_view.visible = (screen_name == SCREEN_COOP)
	if _codex_view != null:
		_codex_view.visible = (screen_name == SCREEN_CODEX)
	if _credits_view != null:
		_credits_view.visible = (screen_name == SCREEN_CREDITS)
	_sync_settings_window(screen_name == SCREEN_SETTINGS)

	match screen_name:
		SCREEN_TITLE:
			refresh_save_discovery()
		SCREEN_NEW_GAME:
			set_wizard_step(current_wizard_step)
		SCREEN_LOAD_GAME:
			refresh_save_discovery()
		SCREEN_COOP:
			ensure_coop_lobby_session()
		SCREEN_CODEX:
			ensure_codex_mounted()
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

## Opens New Journey. `step_idx` uses the old indices: 0/1 "Your realm", 4 "Where you begin", 2/3 the Advanced
## window's World Rules / History tab over "Your realm".
func start_new_game_flow(step_idx: int = 1) -> void:
	ensure_initialized()
	schema_config.note_gore(String(prefs_store.get_pref(player_slot, "gameplay.gore")))
	if _slot_already_joined_in_watch():
		spawn_picker.reset_slots()
		watch_mode.ch = null
	_folk_group = "all"
	_folk_page = 0
	current_wizard_step = clampi(step_idx, 0, WIZARD_STEPS.size() - 1)
	show_screen(SCREEN_NEW_GAME)


## Opens or closes the one Advanced door (world rules, history) over the New Journey window.
func set_advanced_world_rules_open(open_now: bool) -> void:
	ensure_initialized()
	if open_now:
		_open_advanced("history" if current_wizard_step == STEP_HISTORY else "rules")
	else:
		_set_advanced_visible(false)
		if current_wizard_step in [STEP_RULES, STEP_HISTORY]:
			current_wizard_step = STEP_REALM
		if current_screen == SCREEN_NEW_GAME:
			_sync_wizard_chrome()
			_rebuild_wizard_step_body()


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
	if _wizard_scroll != null and step_idx != current_wizard_step:
		_wizard_scroll.scroll_vertical = 0        # a new step is read from its top
	current_wizard_step = clampi(step_idx, 0, WIZARD_STEPS.size() - 1)
	_sync_wizard_chrome()
	_rebuild_wizard_step_body()
	if current_wizard_step == STEP_RULES:
		_open_advanced("rules")
	elif current_wizard_step == STEP_HISTORY:
		_open_advanced("history")
	elif advanced_world_rules_open:
		_set_advanced_visible(false)


func _on_origin_page() -> bool:
	return current_wizard_step == STEP_ORIGIN


func _sync_wizard_chrome() -> void:
	if _new_game_view == null:
		return
	var origin := _on_origin_page()
	var of_n := 3 if creator_enabled else 2
	_new_game_view.call(&"set_title", ScreenWords.w("menu.new_journey"), (ScreenWords.w("menu.step_2_of_where_you_begin", {"of_n": int(of_n)})) if origin else (ScreenWords.w("menu.step_1_of_your_realm", {"of_n": int(of_n)})))
	if _wizard_advanced_toggle_btn != null and is_instance_valid(_wizard_advanced_toggle_btn):
		_wizard_advanced_toggle_btn.visible = not origin
	if _wizard_quick_begin_btn != null:
		_wizard_quick_begin_btn.visible = not origin
	if _wizard_back_btn != null:
		_wizard_back_btn.text = ScreenWords.w("menu.back")
	if _wizard_next_btn != null:
		_wizard_next_btn.text = (ScreenWords.w("menu.next_who_you_are") if creator_enabled and not _taking_over() else ScreenWords.w("menu.begin_journey")) if origin else ScreenWords.w("menu.choose_where_you_begin")
		_wizard_next_btn.theme_type_variation = &"PrimaryButton" if origin else &""
		_wizard_next_btn.visible = origin or _setting_has("origin")


func select_preset(preset_id: String) -> Dictionary:
	ensure_initialized()
	var chosen := _first_rules_chosen()
	var res := schema_config.apply_preset(preset_id)
	if bool(res.get("ok", false)):
		_keep_first_rules(chosen)
		_offer_first_seed()
		_experience_rules = {}          # a preset puts every rule back to its own
		_sync_experience_rules()
		_sync_preset_cards()
		_update_preset_forecast_label()
	return res


func set_world_seed(seed_val: int) -> void:
	ensure_initialized()
	_seed_is_his = true
	_show_seed(seed_val)
	_update_preset_forecast_label()


func _show_seed(seed_val: int) -> void:
	schema_config.active_seed = maxi(1, seed_val)
	if _seed_spin != null and is_instance_valid(_seed_spin):
		_seed_spin.set_value_no_signal(float(schema_config.active_seed))


## While he has named no seed, each world is offered on the one where it is what its card says.
func _offer_first_seed() -> void:
	var first := FirstSeeds.seed_for(schema_config.active_preset_id)
	if not _seed_is_his and first > 0:
		_show_seed(first)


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
	_grown_for_war = false
	_war_town = 0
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

## True when the grown world is not the one now asked for (none yet, already joined, or another seed, realm or rules).
func _world_is_another() -> bool:
	return (not M6WatchMode._is_live_chronicle(watch_mode.ch) or _slot_already_joined_in_watch()
		or watch_mode.active_preset_id != schema_config.active_preset_id or watch_mode.active_seed != schema_config.active_seed
		or _grown_for_war != _wants_war() or JourneyKnobsT.watch_world_stale(watch_mode, schema_config))


## Grows the world New Journey asks for, once: the same world is kept until the seed, realm or rules change.
func _grow_world_if_needed() -> Dictionary:
	if not _world_is_another():
		return {"ok": true, "error": ""}
	spawn_picker.reset_slots()
	_experience_applied = ""
	return _grow_prologue()


## The history before the player, then, in a world of frequent wars, on until one has begun (JourneyKnobs.wait_for_war).
var _war_home := 0                     # the first place on offer when it is not the largest town: in a land at war that town keeps out of; in a dark age
var _opening_near := -1                 # days before a holiday this world's journey begins (-1: as the rule says)


func _grow_prologue() -> Dictionary:
	_opening_near = -1
	_war_home = 0
	var years := JourneyKnobsT.prologue_years(schema_config)
	var res := start_watch_world(years)
	if not bool(res.get("ok", false)):
		return res
	if _wants_war():          # "A Land at War", in any realm: history runs on until there is a war to join, in the town that calls for men
		_war_town = int(WarStart.seek(watch_mode)["town"])
		_grown_for_war = true
		_opening_near = 0
		return res
	var war := JourneyKnobsT.wait_for_war(watch_mode.ch, schema_config)
	_opening_near = int(war["near"]) if int(war["tick"]) > 0 else -1
	_war_home = int(war["home"]) if not bool(war["own"]) else 0
	if _war_home == 0 and int(war["tick"]) == 0 and not bool(war["own"]):
		_war_home = JourneyKnobsT.hard_home(watch_mode.ch, schema_config)
	if int(war["tick"]) > 0 and int(war["tick"]) < int(watch_mode.ch.get_tick()):
		res = start_watch_world(years)                      # his own realm never was: the same world again, up to a day others were
		if not bool(res.get("ok", false)):
			return res
		watch_mode.ch.run_to_tick(int(war["tick"]))
	res["year"] = int(watch_mode.ch.get_year())
	res["state_hash"] = String(watch_mode.ch.state_hash())
	return res


## The way to begin promises a war (experiences.json `begins`: "at_war").
func _wants_war() -> bool:
	return String(JourneyExperiences.find(experience_id).get("begins", "")) == "at_war"


# --- "Rule a Realm": three realms of this world (CrownPicker) ---------------------

func _ruling() -> bool:
	return String(JourneyExperiences.find(experience_id).get("takeover", "")) == "rule"


func _crowns_known() -> bool:
	return not _crowns.is_empty() and not _world_is_another() and _crowns_key == _crowns_world()


func _crowns_world() -> String:
	return "%d|%d|%s" % [watch_mode.ch.get_instance_id(), int(watch_mode.ch.get_tick()), get_active_locale()]


## The realms on offer now (CrownPicker rows), growing the world first when it must.
func crowns() -> Array:
	if not bool(_grow_world_if_needed().get("ok", false)):
		return []
	if not _crowns_known():
		_crowns = CrownPicker.pick(watch_mode.ch, player_slot, _crown_words)
		_crowns_key = _crowns_world()
	return _crowns["rows"]


## The realm this journey will rule: the one chosen, or the first on offer when this world lacks it. {} when the way to
## begin is another, or no ruler can be taken over (then Rule a Realm picks the largest town's highest-born, as before).
func chosen_crown() -> Dictionary:
	if not _ruling():
		return {}
	var rows := crowns()
	for r: Dictionary in rows:
		if String(r["id"]) == crown_id:
			return r
	return rows[0] if not rows.is_empty() else {}


func choose_crown(id: String) -> void:
	if id in CrownPicker.IDS:
		crown_id = id


func _crown_words(key: String, params: Dictionary = {}) -> String:
	return UiPanelModel.shared_strings().tr_key(key, params)


## Where the slot begins when it now stands in `sid`: its realm's capital; 0 (the first place on offer) once no realm
## holds it there any more.
func _begin_in(sid: int, crown: Dictionary) -> int:
	if not crown.is_empty():
		return int(crown["seat"])
	return 0 if sid == _crown_home else sid


## The settlement the journey is about to begin in: the ruled realm's capital, the one chosen, else the largest.
func _find_home() -> void:
	journey_places.about(schema_config.active_preset_id, schema_config.get_user_overrides(), schema_config.active_seed)
	_home_id = _crown_home if _crown_home != 0 else int(spawn_picker.get_slot_state(player_slot).get("settlement_id", 0))
	if _home_id == 0 and M6WatchMode._is_live_chronicle(watch_mode.ch):
		var most := -1
		for s: Dictionary in watch_mode.ch.call(&"get_settlements"):
			if int(s["population"]) > most or (int(s["population"]) == most and int(s["id"]) < _home_id):
				most = int(s["population"])
				_home_id = int(s["id"])


## The places on offer, the ruled realm's capital first (JourneyPlaces makes the first the walked town).
func _start_roster() -> Array[Dictionary]:
	_find_home()
	var roster := spawn_picker.inspect_settlements(watch_mode.ch)
	for i in roster.size():
		if int(roster[i]["id"]) == (_crown_home if _crown_home != 0 else (_war_town if _war_town != 0 else _war_home)):
			roster.push_front(roster.pop_at(i))
			break
	return roster


## Prepares the Spawn Picker for `player_slot` from the active Watch Mode Chronicle (booting one if needed).
func prepare_spawn_picker() -> Dictionary:
	ensure_initialized()
	var grown := _grow_world_if_needed()
	if not bool(grown.get("ok", false)):
		return grown
	var crown := chosen_crown()
	var cur_state := spawn_picker.get_slot_state(player_slot)
	var sid := _begin_in(int(cur_state.get("settlement_id", 0)), crown)
	_crown_home = int(crown.get("seat", 0))
	var roster := _start_roster()
	if roster.is_empty():
		return {"ok": false, "error": "no settlements available in Chronicle world"}
	var found := false
	for r: Dictionary in roster:
		if int(r["id"]) == sid:
			found = true
			break
	if not found:
		sid = int((roster[0] as Dictionary)["id"])
	var gen := spawn_picker.generate_backgrounds(watch_mode.ch, sid, player_slot)
	if bool(gen.get("ok", false)):
		_apply_experience(sid)
	return gen


## VISION P2: the chosen way to begin takes over its person in `sid` once per (experience, place); the player may set
## it aside on the origin page and it stays aside.
func _apply_experience(sid: int) -> void:
	var crown := chosen_crown()
	var key := "%s:%s:%d:%d" % [experience_id, String(crown.get("id", "")), sid, watch_mode.watched_days]   # who has watched on finds others there
	if _experience_applied == key:
		return
	_experience_applied = key
	if experience_id == "":
		return                  # no way chosen: the place's lives stay as the player leaves them
	var exp := JourneyExperiences.find(experience_id)
	var pid := int(crown["ruler"]) if not crown.is_empty() else JourneyExperiences.takeover_pick(exp, spawn_picker.takeover_everyone(watch_mode.ch, sid, player_slot))
	if pid > 0:
		spawn_picker.choose_takeover(watch_mode.ch, sid, player_slot, pid)
	elif _taking_over():
		choose_takeover(0)


## Picks the way to begin (an id of data/config/experiences.json); an experience with a preset sets it.
func select_experience(id: String) -> Dictionary:
	ensure_initialized()
	if id == "":
		experience_id = ""
		_experience_applied = ""
		_sync_experience_rules()
		return {"ok": true, "error": "", "experience": {}}
	var exp := JourneyExperiences.find(id)
	if exp.is_empty():
		return {"ok": false, "error": "unknown experience '%s'" % id}
	experience_id = id
	_experience_applied = ""
	if String(exp.get("preset", "")) != "":
		select_preset(String(exp["preset"]))
	_sync_experience_rules()
	return {"ok": true, "error": "", "experience": exp}


## The realm rules a way to begin brings (experiences.json `rules`) are set while it is chosen and put back when it no
## longer is. A rule the player changed stays as the player set it.
func _sync_experience_rules() -> void:
	for key: String in _experience_rules.keys():
		var row: Dictionary = _experience_rules[key]
		if is_equal_approx(float(schema_config.get_value(key)), float(row["set"])):
			schema_config.set_knob(key, row["before"])
	_experience_rules = {}
	var mine := schema_config.get_user_overrides()
	var rules: Dictionary = JourneyExperiences.find(experience_id).get("rules", {})
	for key: String in rules:
		if mine.has(key):
			continue
		var before: Variant = schema_config.get_value(key)
		if bool(schema_config.set_knob(key, rules[key], true).get("ok", false)):
			_experience_rules[key] = {"before": before, "set": rules[key]}

## Finalizes New Game -> Spawn Picker -> `Chronicle.player_join` and emits `start_world(session_config)`.
func launch_new_world() -> Dictionary:
	ensure_initialized()
	var grown := _grow_world_if_needed()
	if not bool(grown.get("ok", false)):
		return grown

	var st := spawn_picker.get_slot_state(player_slot)
	var sid := int(st.get("settlement_id", 0))
	var crown := chosen_crown()
	_crowns_asked += 1              # a count still waiting must not grow a world behind the journey
	if sid <= 0 or sid != _begin_in(sid, crown):
		var prep := prepare_spawn_picker()
		if not bool(prep.get("ok", false)):
			return prep
		st = spawn_picker.get_slot_state(player_slot)
		sid = int(st.get("settlement_id", 0))
	_apply_experience(sid)          # VISION P2: Quick Begin skips the origin page, so the way to begin applies here too
	st = spawn_picker.get_slot_state(player_slot)
	# P5 creator: the drive picks the background family (and so the OPENING tie); the creator's name replaces the
	# generated one. Without a made character (tests, quick launches) the journey still gets a valid default one.
	var creator := current_journey_creator()
	# A take-over keeps the person chosen (VISION P4(d)); the creator's drive only picks among the made-up lives.
	var want_bg := "" if _taking_over() else CreatorJourney.pick_background(st.get("backgrounds", []) if st.get("backgrounds") is Array else [], creator, String(st.get("selected_bg_id", "")))
	if want_bg != "" and want_bg != String(st.get("selected_bg_id", "")):
		spawn_picker.select_background(player_slot, want_bg)
		st = spawn_picker.get_slot_state(player_slot)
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
		# Lead decision Q4: the journey opens at JourneyStart.START_HOUR on the OPENING date (valley_session / WS4 living clock read it).
		"start_hour": ValleyOwnLife.wake_hour(join_res.get("background", {}) as Dictionary, float(JourneyStartT.START_HOUR)),      # cloud X: a life taken over wakes at first light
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
		"background": CreatorJourney.background_with_creator(join_res.get("background", {}) as Dictionary, creator),
		"creator": creator.duplicate(true),
		"adopt_person": int(join_res.get("adopt_person", 0)),
		"person_id": int(join_res.get("person_id", 0)),
		"chronicle": watch_mode.ch,
		"state_hash": String(watch_mode.ch.state_hash()),
		"rule_report": String(watch_mode.ch.get_rule_report()),
		"join_receipt": join_res,
		"experience": {"id": experience_id, "road": String(JourneyExperiences.find(experience_id).get("road", ""))} if experience_id != "" else {},
	}
	var laid_from := journey_places.rows_for(schema_config.active_seed, sid)
	if not laid_from.is_empty():
		session_config["country_rows"] = laid_from
	if not crown.is_empty() and int(session_config["adopt_person"]) == int(crown["ruler"]):
		session_config["experience"]["crown"] = String(crown["id"])   # theme-lint: ok (the journey's key, not shown)
	# Asked again here: the realm may have been changed since the place was chosen (Quick Begin skips the page).
	if start_place() != JourneyPlaces.HUB and open_start_places(_start_roster()).any(func(p: Dictionary) -> bool: return String(p["place"]) == start_place()):
		(session_config["overrides"] as Dictionary)["start.place"] = start_place()
	if watch_mode.watched_days > 0:                         # who has watched the years go by begins on the day he stopped them
		(session_config["overrides"] as Dictionary)[JourneyStartT.NEAR_HOLIDAY_KNOB] = 0
	elif _opening_near >= 0:                                # a land at war begins on the day the war is on, holiday or not
		(session_config["overrides"] as Dictionary)[JourneyStartT.NEAR_HOLIDAY_KNOB] = _opening_near
	elif not JourneyKnobsT.holds_until_opening(watch_mode.ch, sid, int(session_config["adopt_person"]),      # he would lose his crown or his life first
			int((session_config["overrides"] as Dictionary).get(JourneyStartT.NEAR_HOLIDAY_KNOB, JourneyStartT.DEFAULT_NEAR_HOLIDAY_DAYS)), schema_config.schema_path):
		(session_config["overrides"] as Dictionary)[JourneyStartT.NEAR_HOLIDAY_KNOB] = 0
	HeroLook.set_creator_for_slot(player_slot, creator)
	start_world.emit(session_config)
	return session_config

func trigger_continue() -> Dictionary:
	ensure_initialized()
	# P1 perf: the list the title already found is used when no save file changed since (a fresh discovery reads and
	# checks every save, about a second each for a 6 MB save, while the title is frozen before the loading card).
	if latest_valid_save.is_empty() or _saves_stamp() != _discovery_stamp:
		refresh_save_discovery()
	if latest_valid_save.is_empty():
		return {"ok": false, "error": "no valid save available"}
	var p := String(latest_valid_save.get("path", ""))
	var hdr: Dictionary = (latest_valid_save.get("header", {}) as Dictionary).duplicate(true)
	load_world.emit(p, hdr)
	return {"ok": true, "path": p, "header": hdr}

func trigger_load_save(save_path: String) -> Dictionary:
	ensure_initialized()
	var vr := SaveGame.validate_or_backup(save_path)
	if not bool(vr.get("ok", false)):
		return {"ok": false, "error": String(vr.get("error", ScreenWords.w("menu.corrupt_save"))), "code": String(vr.get("code", ""))}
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
		var vr := SaveGame.validate_or_backup(path)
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
			"recovered": bool(vr.get("recovered", false)),
			"code": str(vr.get("code", "")),
			"error": str(vr.get("error", "")),
			"mtime": int(vr.get("mtime", 0)),
			"serial": int(hdr.get("save_serial", vr.get("serial", 0))),
			"header": hdr,
			"label": str(hdr.get("label", path.get_file().get_basename())),
			"world_id": str(hdr.get("world_id", "")),
			"theme_id": str(hdr.get("theme_id", ThemeData.DEFAULT_ID)),
			"world_seed": int(hdr.get("world_seed", 0)),
			"tick": int(hdr.get("tick", 0)),
			"save_kind": kind_str,
			"ironman": int(hdr.get("ironman", 0)) != 0 if (hdr.get("ironman", false) is int) else bool(hdr.get("ironman", false)),
			"player_slot_count": player_count,
		}
		if ok:
			entry["label"] = home_named(String(entry["label"]), vr.get("envelope", {}))
		discovered_saves.append(entry)
		if ok:
			valid_list.append(entry)

	# A .bak's date is the day it became one: where the same journey has a later save, it goes behind that.
	for r: Dictionary in valid_list:
		if bool(r["recovered"]):
			for v: Dictionary in valid_list:
				if String(v["world_id"]) == String(r["world_id"]) and int(v["serial"]) > int(r["serial"]):
					r["mtime"] = mini(int(r["mtime"]), int(v["mtime"]) - 1)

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
	save_notice = ""
	if not latest_valid_save.is_empty():
		var fell_back := bool(latest_valid_save["recovered"])
		for e: Dictionary in discovered_saves:           # a later save of the same journey's folder that cannot be read
			fell_back = fell_back or (String(e["path"]) != String(latest_valid_save["path"]) and (not bool(e["ok"]) or bool(e["recovered"])) \
				and not String(e["code"]) in SaveGame.NOT_DAMAGE and String(e["path"]).get_base_dir() == String(latest_valid_save["path"]).get_base_dir() \
				and FileAccess.get_modified_time(String(e["path"])) >= int(latest_valid_save["mtime"]))
		if fell_back:
			save_notice = ScreenWords.w(SAVE_FELL_BACK)
	_discovery_stamp = _saves_stamp(candidates)

	_refresh_title_continue_state()
	_rebuild_load_list_ui()
	return discovered_saves


## P1 perf: what the saves folder holds, as the save list saw it: every save's path, time and MD5.
var _discovery_stamp := ""


func _saves_stamp(candidates: Variant = null) -> String:
	var files: Array = candidates if candidates is Array else _collect_rlmsav_files(_effective_saves_root())
	var parts: PackedStringArray = []
	for path: String in files:
		parts.append("%s|%d|%s" % [path, FileAccess.get_modified_time(path), FileAccess.get_md5(path)])
	return "\n".join(parts)

static func _collect_rlmsav_files(root_dir: String) -> Array[String]:
	var found: Array[String] = []
	if root_dir.is_empty():
		return found
	var d := DirAccess.open(root_dir)
	if d == null:
		return found
	SaveGame.heal(root_dir)
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item == "." or item == "..":
			item = d.get_next()
			continue
		var full := root_dir.path_join(item)
		if d.current_is_dir() and item.begins_with("."):
			# Hidden folders (`.travel` holds the realm-travel snapshot) are not saves the player made.
			item = d.get_next()
			continue
		if d.current_is_dir():
			SaveGame.heal(full)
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
		credits_text_loaded = ScreenWords.w("menu.credits_credits_md_not_found")
		return credits_text_loaded
	credits_text_loaded = FileAccess.get_file_as_string(path)
	return credits_text_loaded

# ------------------------------------------------------------------------------
# Settings: the shared window (res://ui/settings_window.gd) and the calls older code still makes here
# ------------------------------------------------------------------------------

func _load_graphics_settings() -> void:
	if prefs_store != null:
		_say_quality(GraphicsQuality.preset_name(GraphicsQuality.chosen(prefs_store, player_slot)))
	var cur_fps := Engine.max_fps
	if cur_fps in FPS_CAP_VALUES:
		graphics_settings["fps_cap"] = cur_fps  # l10n: ok (a value the settings file keeps)

func _save_graphics_settings() -> void:
	# Graphics preferences persist cleanly through canonical ClientPrefsStore (zero unmapped files).
	pass

func _apply_graphics_settings() -> void:
	var fps_cap := int(graphics_settings.get("fps_cap", 60))  # l10n: ok (a value the settings file keeps)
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
			var q_tier := String(graphics_settings.get("quality", "High")).to_lower()  # l10n: ok (a value the settings file keeps)
			if gq_scr.has_method(&"apply_preset"):
				gq_scr.call(&"apply_preset", q_tier)
			elif gq_scr.has_method(&"set_quality_tier"):
				gq_scr.call(&"set_quality_tier", q_tier)

func _say_quality(label: String) -> void:
	graphics_settings["quality"] = label  # l10n: ok (a value the settings file keeps)
	graphics_settings["shadow_quality"] = "High" if label == "Ultra" else label  # l10n: ok (a value the settings file keeps)
	graphics_settings["foliage_density"] = label  # l10n: ok (a value the settings file keeps)


func set_graphics_quality_preset(preset_label: String) -> void:
	if not (preset_label in GRAPHICS_QUALITY_OPTIONS):
		return
	_say_quality(preset_label)
	if prefs_store != null and prefs_store.has_pref(GraphicsQuality.KEY):
		prefs_store.set_pref(player_slot, GraphicsQuality.KEY, preset_label.to_lower(), true, is_host_caller)
	_apply_graphics_settings()


## The shared settings window, or null when `res://ui/settings_window.gd` is not in this build.
func settings_window() -> Control:
	return _settings_view if (_settings_view != null and is_instance_valid(_settings_view)) else null


func settings_tab_ids() -> PackedStringArray:
	var w := settings_window()
	if w != null and w.has_method(&"tab_ids"):
		return w.call(&"tab_ids")
	return PackedStringArray(SETTINGS_TAB_IDS)


func select_settings_tab(tab_id: String) -> void:
	var norm := String(SETTINGS_TAB_ALIASES.get(tab_id, tab_id))
	if not (norm in settings_tab_ids()):
		norm = "display"
	current_settings_tab = norm
	var w := settings_window()
	if w != null and w.has_method(&"select_tab"):
		w.call(&"select_tab", norm)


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
	var ok := bool(sres.get("ok", false)) and bool(hres.get("ok", false))
	return {"ok": ok, "slot_save": sres, "host_save": hres}


func _rebuild_settings_registry() -> void:
	settings_widget_registry.clear()
	graphics_widget_registry.clear()
	var w := settings_window()
	if prefs_store != null:
		for pd: Dictionary in prefs_store.prefs_ordered:
			var key := String(pd.get("key", ""))
			if key == "":
				continue
			var tab := String(w.call(&"tab_for_pref", key)) if (w != null and w.has_method(&"tab_for_pref")) else ""
			settings_widget_registry[key] = {"key": key, "type": String(pd.get("type", "")), "tab": tab, "row": null, "controls": {}}
	graphics_widget_registry = {
		"quality": {"options": GRAPHICS_QUALITY_OPTIONS, "row": null, "option": null},
		"shadow_quality": {"options": SHADOW_QUALITY_OPTIONS, "row": null, "option": null},
		"foliage_density": {"options": FOLIAGE_DENSITY_OPTIONS, "row": null, "option": null},
		"fps_cap": {"options": FPS_CAP_LABELS, "row": null, "option": null},
	}


func _build_settings_view() -> void:
	_settings_view = null
	if ResourceLoader.exists(SETTINGS_WINDOW_PATH):
		var scr := ResourceLoader.load(SETTINGS_WINDOW_PATH) as GDScript
		if scr != null and scr.can_instantiate():
			var w := scr.new() as Control
			if w != null and w.has_method(&"setup") and w.has_method(&"open"):
				_window_root.add_child(w)
				w.call(&"setup", prefs_store, player_slot, {
					"dock": UiWindowT.DOCK_CENTER,
					"dock_reserve": 0.0,
					"scrim_alpha": WINDOW_SCRIM,
					"scene": null,
					"input_binder": input_binder,
					"text_scale": _effective_text_scale(),
					"is_host": is_host_caller,
					"close_text": ScreenWords.w("menu.back"),
					"saves_root": _effective_saves_root(),
				})
				if w.has_signal(&"closed"):
					w.connect(&"closed", _on_settings_window_closed)
				if w.has_signal(&"pref_changed"):
					w.connect(&"pref_changed", _on_settings_pref_changed)
				_settings_view = w
			elif w != null:
				w.free()
	if _settings_view == null:
		# The shared window is not in this build: a one-line notice instead of a second settings form.
		_settings_notice = _make_window("SettingsNoticeWindow", "SettingsView", ScreenWords.w("menu.settings"), "", Vector2(560, 260))
		var note := _label(ScreenWords.w("menu.settings_are_not_available_in"), &"", true)
		(_settings_notice.call(&"content") as VBoxContainer).add_child(note)
	_rebuild_settings_registry()


func _sync_settings_window(open_now: bool) -> void:
	var w := settings_window()
	if w == null:
		if _settings_notice != null and is_instance_valid(_settings_notice):
			_settings_notice.visible = open_now
		return
	if open_now:
		w.call(&"open", current_settings_tab)
	elif bool(w.call(&"is_open")):
		w.call(&"close")


func _on_settings_window_closed() -> void:
	var w := settings_window()
	if w != null and w.has_method(&"active_tab"):
		var t := String(w.call(&"active_tab"))
		if t != "":
			current_settings_tab = t
	if current_screen == SCREEN_SETTINGS:
		_play_menu_foley(&"panel_close")
		show_screen(SCREEN_TITLE)


func _on_settings_pref_changed(key: String, value: Variant) -> void:
	prefs_changed.emit(player_slot, key, value)
	if key == "accessibility.text_size":
		_rebuild_themes()
	elif key == GraphicsQuality.KEY:
		_load_graphics_settings()
	elif key == "accessibility.motion_reduction" and _backdrop != null and is_instance_valid(_backdrop):
		_backdrop.set("motion_scale", 0.0 if bool(value) else 1.0)


# ------------------------------------------------------------------------------
# UI Construction
# ------------------------------------------------------------------------------

func _raise_backdrop() -> void:
	var backdrop: Control = TitleBackdropT.new()
	backdrop.name = "TitleBackdrop"
	backdrop.set("want_live", enable_backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	_backdrop = backdrop
	_backdrop_3d = backdrop
	if prefs_store != null and prefs_store.has_pref("accessibility.motion_reduction"):
		backdrop.set("motion_scale", 0.0 if bool(prefs_store.get_pref(player_slot, "accessibility.motion_reduction")) else 1.0)


## While a world is played the title's 3D green is let go (some 220 MB of video memory, which a 4 GB card needs for the country);
## it is built again when the menu comes back.
func rest_backdrop(resting: bool) -> void:
	if resting:
		if _backdrop_3d != null and is_instance_valid(_backdrop_3d) and bool(_backdrop_3d.get("live")):
			_backdrop_3d.call(&"teardown")
			_backdrop_rests = true
	elif _backdrop_rests:
		_backdrop_rests = false
		_teardown_3d_backdrop()
		_raise_backdrop()
		move_child(_backdrop, 0)


func _build_root_layout() -> void:
	_teardown_3d_backdrop()
	for child in get_children():
		child.queue_free()

	# The backdrop: the live Belorgard green (title_backdrop.gd checks its own camera pose and falls back to its
	# painted still, which is also what headless runs and `enable_backdrop = false` show).
	_raise_backdrop()

	# Soft corner falloff on every screen, and a left-hand shade behind the title column on the title only.
	_title_edge_vignette = _create_edge_vignette()
	add_child(_title_edge_vignette)
	_title_vignette = _create_title_vignette()
	add_child(_title_vignette)

	_root_margin = MarginContainer.new()
	_root_margin.name = "RootMargin"
	_root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		_root_margin.add_theme_constant_override(side, int(Metrics.SAFE))
	add_child(_root_margin)

	_screen_host = Control.new()
	_screen_host.name = "ScreenHost"
	_screen_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_margin.add_child(_screen_host)

	# Windows lay themselves out from the canvas, so their host is un-margined.
	_window_root = Control.new()
	_window_root.name = "WindowHost"
	_window_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_window_root)

	_build_title_view()
	_build_new_game_view()
	_build_creator_view()
	_build_advanced_view()
	_build_load_view()
	_build_coop_view()
	_build_codex_view()
	_build_settings_view()
	_build_credits_view()
	_attach_pad_navs()
	# Realm Tools is a developer window: a release build never makes it (DevGate; UI spec S01, slice plan Q8).
	if DevGateT.dev_tools_enabled():
		_build_realm_tools_modal(_window_root)
	_bind_title_l10n_controls()
	_refresh_locale_toggle_chrome()


## B9 pad reach (cloud T): each Title window takes focus when it opens, and takes it back on the first d-pad press
## when nothing holds it, so a pad alone works the Title (PadNav). menu_back stays with _unhandled_input above.
func _attach_pad_navs() -> void:
	var pad_nav: GDScript = load("res://ui/kit/pad_nav.gd")
	var title_first := func() -> Control:
		return _continue_btn if (_continue_btn != null and _continue_btn.is_visible_in_tree()) else _new_game_btn
	for v: Control in [_title_view, _new_game_view, _advanced_view, _load_view, _coop_view, _codex_view, _credits_view]:
		if v != null and is_instance_valid(v) and v.get_node_or_null(^"PadNav") == null:
			pad_nav.call(&"attach", v, {"preferred": title_first} if v == _title_view else {})
	# New Journey's footer is one row: left and right stay on it (the geometric search jumped from Advanced up into
	# the realm cards, so Begin Journey and Next were out of reach). Hidden buttons are stepped over by Godot.
	var foot: Array[Control] = [_wizard_back_btn, _wizard_advanced_toggle_btn, _wizard_quick_begin_btn, _wizard_next_btn]
	for i in foot.size():
		if foot[i] == null:
			continue
		foot[i].focus_neighbor_left = foot[i].get_path_to(foot[i - 1]) if i > 0 and foot[i - 1] != null else NodePath(".")
		foot[i].focus_neighbor_right = foot[i].get_path_to(foot[i + 1]) if i + 1 < foot.size() and foot[i + 1] != null else NodePath(".")


func _create_title_vignette() -> TextureRect:
	var grad := Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	grad.offsets = PackedFloat32Array([0.0, 0.26, 0.5, 1.0])
	grad.colors = PackedColorArray([
		Color(0.03, 0.025, 0.02, 0.72),
		Color(0.03, 0.025, 0.02, 0.4),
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
	return tr


func _create_edge_vignette() -> TextureRect:
	var grad := Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.02, 0.015, 0.012, 0.5),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 1.0)
	var tr := TextureRect.new()
	tr.name = "TitleEdgeVignette"
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## A Label in the menu's type; `wrap` labels fill their row and never ask for more than 120 du of width.
func _label(text: String, variation: StringName = &"", wrap: bool = false, font_du: int = 0) -> Label:
	var lbl := Label.new()
	lbl.text = text
	if variation != &"":
		lbl.theme_type_variation = variation
	if font_du > 0:
		lbl.add_theme_font_size_override(&"font_size", font_du)
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.custom_minimum_size = Vector2(120, 0)
	return lbl


## One centred window over the backdrop. `panel_name` names the framed panel (older callers look screens up by it).
func _make_window(node_name: String, panel_name: String, title: String, subtitle: String, max_sz: Vector2, opts: Dictionary = {}) -> UiWindowT:
	var w: UiWindowT = UiWindowT.new()
	w.name = node_name
	w.configure({
		"realm_material": "menu_gilt",
		"max_size": max_sz,
		"dock": UiWindowT.DOCK_CENTER,
		"scrim_alpha": float(opts.get("scrim_alpha", WINDOW_SCRIM)),
		"text_scale": _effective_text_scale(),
		"show_close": bool(opts.get("show_close", true)),
		"close_text": String(opts.get("close_text", ScreenWords.w("menu.back"))),
	})
	w.visible = false
	_window_root.add_child(w)
	w.set_title(title, subtitle)
	w.panel.name = panel_name
	return w


func _scroll_column(parent: Control, sep: int = 10) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override(&"margin_right", 12)
	scroll.add_child(pad)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", sep)
	pad.add_child(vb)
	return vb


## A transparent toggle laid over a card so the whole card is the click target. It draws nothing itself except
## the kit's glow line when it holds keyboard or gamepad focus; `_mark_card` shows which card is chosen.
func _card_toggle(selected: bool, tip: String = "") -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.set_pressed_no_signal(selected)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var none := StyleBoxEmpty.new()
	for st: StringName in [&"normal", &"pressed", &"hover", &"hover_pressed", &"disabled"]:
		b.add_theme_stylebox_override(st, none)
	b.add_theme_stylebox_override(&"focus", Art.slice("menu_gilt/line_glow", {"modulate": Color(1, 1, 1, 0.3)}))
	return b


## Shows a card as chosen (the kit's lit card art, full strength, a wax seal on its corner) or not (plain card, dimmed).
func _mark_card(card: Control, selected: bool) -> void:
	if card == null or not is_instance_valid(card):
		return
	card.modulate = Color.WHITE if selected else CardButton.DIM
	if card is PanelContainer:
		card.theme_type_variation = &"SelectedCardPanel" if selected else &"CardPanel"
	var holder := card.get_node_or_null(^"Chosen") as Control
	if holder == null:
		holder = Control.new()
		holder.name = "Chosen"
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(holder)
		var seal := Art.image("menu_gilt/wax_seal", 0.8)
		var sz := seal.custom_minimum_size
		seal.anchor_left = 1.0
		seal.anchor_right = 1.0
		seal.offset_left = -sz.x + 6.0
		seal.offset_right = 6.0
		seal.offset_top = -8.0
		seal.offset_bottom = sz.y - 8.0
		holder.add_child(seal)
	holder.visible = selected


func _apply_title_cinematic_styles() -> void:
	if _nav_panel != null and is_instance_valid(_nav_panel):
		var sb := StyleBoxEmpty.new()
		sb.set_content_margin_all(28.0)
		_nav_panel.add_theme_stylebox_override(&"panel", sb)
	if _wordmark_lbl != null and is_instance_valid(_wordmark_lbl):
		_wordmark_lbl.add_theme_color_override(&"font_color", Color(0.98, 0.93, 0.80))
		Art.outline_label(_wordmark_lbl, 8)
	if _title_subtitle_lbl != null and is_instance_valid(_title_subtitle_lbl):
		_title_subtitle_lbl.add_theme_color_override(&"font_color", Color(0.95, 0.90, 0.80))
		Art.outline_label(_title_subtitle_lbl, 5)
	if _continue_sub_lbl != null and is_instance_valid(_continue_sub_lbl):
		_continue_sub_lbl.add_theme_color_override(&"font_color", Color(0.95, 0.90, 0.80))
		Art.outline_label(_continue_sub_lbl, 5)
	for b: Button in [_coop_link_btn, _credits_link_btn]:
		if b != null and is_instance_valid(b):
			b.add_theme_color_override(&"font_color", Color(0.95, 0.90, 0.80))
			b.add_theme_color_override(&"font_hover_color", Color(1.0, 0.96, 0.84))
			Art.outline_label(b, 5)


func _title_plaque(node_name: String, text: String, tip: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(0, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(on_press)
	_nav_vb.add_child(b)
	return b


func _build_title_view() -> void:
	_title_view = Control.new()
	_title_view.name = "TitleView"
	_title_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_host.add_child(_title_view)

	# Left column: wordmark and the plaques, 48 du inside the safe frame, centred top to bottom.
	_title_column = VBoxContainer.new()
	_title_column.name = "TitleColumn"
	_title_column.anchor_left = 0.0
	_title_column.anchor_right = 0.0
	_title_column.anchor_top = 0.0
	_title_column.anchor_bottom = 1.0
	_title_column.offset_left = NAV_INSET
	_title_column.offset_right = NAV_INSET + NAV_WIDTH
	_title_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_view.add_child(_title_column)

	_nav_wrap = VBoxContainer.new()
	_nav_wrap.name = "NavWrap"
	_nav_wrap.custom_minimum_size = Vector2(NAV_WIDTH, 0)
	_nav_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# On a canvas too low for the five plaques they scroll (focus moves them); else this holds them and does nothing.
	_nav_scroll = ScrollContainer.new()
	_nav_scroll.name = "NavScroll"
	_nav_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_nav_scroll.follow_focus = true
	_nav_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_column.add_child(_nav_scroll)
	_nav_scroll.add_child(_nav_wrap)
	_nav_wrap.minimum_size_changed.connect(_fit_nav_scroll)
	_title_column.resized.connect(_fit_nav_scroll)

	_nav_panel = PanelContainer.new()
	_nav_panel.name = "NavPanel"
	_nav_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_wrap.add_child(_nav_panel)

	_nav_vb = VBoxContainer.new()
	_nav_vb.name = "NavButtonStack"
	_nav_vb.add_theme_constant_override(&"separation", 10)
	_nav_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_panel.add_child(_nav_vb)

	_title_eyebrow_lbl = _label("", &"SectionLabel")
	_title_eyebrow_lbl.name = "TitleEyebrowLabel"
	_title_eyebrow_lbl.visible = false
	_nav_vb.add_child(_title_eyebrow_lbl)

	_wordmark_lbl = _label(ScreenWords.w("menu.realm"), &"TitleLabel", false, 72)
	_wordmark_lbl.name = "WordmarkTitle"
	_nav_vb.add_child(_wordmark_lbl)

	_title_rule = Panel.new()
	_title_rule.name = "TitleGoldRule"
	_title_rule.custom_minimum_size = Vector2(0, 14)
	_title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_rule.add_theme_stylebox_override(&"panel", Art.slice("menu_gilt/rod"))
	_nav_vb.add_child(_title_rule)

	_title_subtitle_lbl = _label(ScreenWords.w("menu.a_realm_that_remembers_what"), &"SubtitleLabel", true)
	_title_subtitle_lbl.name = "TitleSubtitleLabel"
	_nav_vb.add_child(_title_subtitle_lbl)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_vb.add_child(gap)

	_continue_btn = _title_plaque("ContinueButton", ScreenWords.w("menu.continue"), ScreenWords.w("menu.resume_your_latest_journey"), func() -> void:
		_play_menu_foley(&"button_click")
		trigger_continue())
	_continue_btn.visible = false

	_continue_sub_lbl = _label("", &"SubtitleLabel", true)
	_continue_sub_lbl.name = "ContinueSubLabel"
	_continue_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_sub_lbl.visible = false
	_nav_vb.add_child(_continue_sub_lbl)

	_new_game_btn = _title_plaque("NewGameButton", ScreenWords.w("menu.new_journey"), ScreenWords.w("menu.begin_a_new_journey_in_a_living"), func() -> void:
		_play_menu_foley(&"panel_open")
		start_new_game_flow(1))
	_load_btn = _title_plaque("LoadGameButton", ScreenWords.w("menu.load_journey"), ScreenWords.w("menu.choose_a_previously_saved"), func() -> void:
		_play_menu_foley(&"panel_open")
		show_screen(SCREEN_LOAD_GAME))
	_settings_btn = _title_plaque("SettingsButton", ScreenWords.w("menu.settings"), ScreenWords.w("menu.adjust_display_sound_controls"), func() -> void:
		_play_menu_foley(&"panel_open")
		show_screen(SCREEN_SETTINGS))
	_quit_btn = _title_plaque("QuitButton", ScreenWords.w("menu.quit_2"), ScreenWords.w("menu.return_to_desktop"), func() -> void:
		_play_menu_foley(&"panel_close")
		trigger_quit())

	# Small text links in the bottom-right corner (not plaques, not part of the five).
	var links := HBoxContainer.new()
	links.name = "TitleCornerLinks"
	links.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	links.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	links.grow_vertical = Control.GROW_DIRECTION_BEGIN
	links.add_theme_constant_override(&"separation", 18)
	links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_view.add_child(links)

	_coop_link_btn = Button.new()
	_coop_link_btn.name = "CoopLinkButton"
	_coop_link_btn.text = ScreenWords.w("menu.co_op")
	_coop_link_btn.tooltip_text = ScreenWords.w("menu.sharing_a_journey_with_a_friend")
	_coop_link_btn.theme_type_variation = &"TextLinkButton"
	_coop_link_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		coop_dev_details_open = false
		show_screen(SCREEN_COOP))
	links.add_child(_coop_link_btn)

	# G-47: the World Codex is a player surface, so the title reaches it in release builds too (Realm Tools keeps
	# its own developer entry).
	_codex_link_btn = Button.new()
	_codex_link_btn.name = "CodexLinkButton"
	_codex_link_btn.text = UiPanelModel.shared_strings().tr_key("title.codex_link")
	_codex_link_btn.tooltip_text = UiPanelModel.shared_strings().tr_key("title.codex_link_hint")
	_codex_link_btn.theme_type_variation = &"TextLinkButton"
	_codex_link_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"parchment_turn")
		show_screen(SCREEN_CODEX))
	links.add_child(_codex_link_btn)

	# Stage 3 C5: data packs are chosen before a world loads, so the title reaches the Mod Manager in release builds.
	_mods_link_btn = Button.new()
	_mods_link_btn.name = "ModsLinkButton"
	_mods_link_btn.text = UiPanelModel.shared_strings().tr_key("title.mods_link")
	_mods_link_btn.tooltip_text = UiPanelModel.shared_strings().tr_key("title.mods_link_hint")
	_mods_link_btn.theme_type_variation = &"TextLinkButton"
	_mods_link_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"parchment_turn")
		open_mod_manager())
	links.add_child(_mods_link_btn)

	_credits_link_btn = Button.new()
	_credits_link_btn.name = "CreditsLinkButton"
	_credits_link_btn.text = ScreenWords.w("menu.credits")
	_credits_link_btn.tooltip_text = ScreenWords.w("menu.the_people_and_works_behind")
	_credits_link_btn.theme_type_variation = &"TextLinkButton"
	_credits_link_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"parchment_turn")
		show_screen(SCREEN_CREDITS))
	links.add_child(_credits_link_btn)
	_build_mods_notice()

	# The developer entry stays out of sight on the player path (set_realm_tools_open / toggle_realm_tools),
	# and a release build does not make it at all.
	if DevGateT.dev_tools_enabled():
		var tools_corner := Control.new()
		tools_corner.name = "RealmToolsCorner"
		tools_corner.visible = false
		tools_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title_view.add_child(tools_corner)
		_realm_tools_btn = Button.new()
		_realm_tools_btn.name = "RealmToolsButton"
		_realm_tools_btn.text = ScreenWords.w("menu.realm_tools")
		_realm_tools_btn.visible = false
		_realm_tools_btn.pressed.connect(func() -> void: toggle_realm_tools())
		tools_corner.add_child(_realm_tools_btn)

	_apply_title_cinematic_styles()


## One line over the corner links when a mod that is turned on could not be used at this start (DataPacks.refused).
func _build_mods_notice() -> void:
	var names := DataPacks.refused()
	if names.is_empty():
		return
	var l := _label(UiPanelModel.shared_strings().tr_plural("title.mods_refused", names.size(), {"name": names[0], "count": names.size()}), &"SubtitleLabel", true)
	l.name = "ModsRefusedLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.offset_left = -640.0
	l.offset_bottom = -52.0
	_title_view.add_child(l)


func _tools_button(parent: Container, node_name: String, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 44)
	# A label that outgrows its column (the +35% pseudo locale) wraps to a second line instead of being cut.
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## Developer window: scene jumps, the World Codex, co-op sync details, the pseudo-locale switch.
func _build_realm_tools_modal(_parent: Control) -> void:
	var w := _make_window("RealmToolsModal", "RealmToolsPanel", ScreenWords.w("menu.realm_tools"), ScreenWords.w("menu.developer_shortcuts_not_part_of"), WINDOW_TOOLS, {"close_text": ScreenWords.w("menu.close")})
	_realm_tools_backdrop = w
	_realm_tools_panel = w.panel
	w.close_requested.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		set_realm_tools_open(false))
	# No scroll here: the l10n audit measures these (hidden) buttons against their parents.
	var vb := w.content()

	vb.add_child(_label(ScreenWords.w("menu.jump_to_a_scene"), &"SectionLabel"))
	var realms_grid := GridContainer.new()
	realms_grid.columns = 2
	realms_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	realms_grid.add_theme_constant_override(&"h_separation", 10)
	realms_grid.add_theme_constant_override(&"v_separation", 8)
	vb.add_child(realms_grid)
	_quick_valley_btn = _tools_button(realms_grid, "QuickValleyButton", ScreenWords.w("menu.the_living_valley"), func() -> void:
		_play_menu_foley(&"button_click")
		set_realm_tools_open(false)
		launch_world_scene("valley"))
	_quick_hamlet_btn = _tools_button(realms_grid, "QuickHamletButton", RealmTravelSignpost.HAMLET_TITLE, func() -> void:
		_play_menu_foley(&"button_click")
		set_realm_tools_open(false)
		launch_world_scene("hamlet"))
	_quick_inn_btn = _tools_button(realms_grid, "QuickInnButton", ScreenWords.w("menu.the_sunken_flagon"), func() -> void:
		_play_menu_foley(&"button_click")
		set_realm_tools_open(false)
		launch_world_scene("inn"))
	_quick_dungeon_btn = _tools_button(realms_grid, "QuickDungeonButton", ScreenWords.w("menu.the_sunken_vault"), func() -> void:
		_play_menu_foley(&"button_click")
		set_realm_tools_open(false)
		launch_world_scene("dungeon"))
	_quick_valley_btn.tooltip_text = ScreenWords.w("menu.walk_straight_into_the_living")
	_quick_hamlet_btn.tooltip_text = ScreenWords.w("menu.step_into_among_its_villagers", {"hamlet_title": RealmTravelSignpost.HAMLET_TITLE})
	_quick_inn_btn.tooltip_text = ScreenWords.w("menu.open_the_door_of_the_sunken")
	_quick_dungeon_btn.tooltip_text = ScreenWords.w("menu.descend_into_the_sunken_vault")

	vb.add_child(_label(ScreenWords.w("menu.other_surfaces"), &"SectionLabel"))
	var extras_grid := GridContainer.new()
	extras_grid.columns = 2
	extras_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	extras_grid.add_theme_constant_override(&"h_separation", 10)
	extras_grid.add_theme_constant_override(&"v_separation", 8)
	vb.add_child(extras_grid)
	_codex_btn = _tools_button(extras_grid, "CodexButton", ScreenWords.w("menu.world_codex"), func() -> void:
		_play_menu_foley(&"parchment_turn")
		set_realm_tools_open(false)
		show_screen(SCREEN_CODEX))
	_codex_btn.tooltip_text = ScreenWords.w("menu.browse_the_illustrated")
	_coop_btn = _tools_button(extras_grid, "CoopButton", ScreenWords.w("menu.co_op_sync_details"), func() -> void:
		_play_menu_foley(&"panel_open")
		set_realm_tools_open(false)
		coop_dev_details_open = true
		show_screen(SCREEN_COOP))
	_coop_btn.tooltip_text = ScreenWords.w("menu.open_the_co_op_lobby_with_its")
	_watch_quick_btn = _tools_button(extras_grid, "WatchHistoryQuickButton", ScreenWords.w("menu.watch_history_quick"), func() -> void:
		_play_menu_foley(&"panel_open")
		set_realm_tools_open(false)
		start_new_game_flow(STEP_HISTORY))
	_custom_quick_btn = _tools_button(extras_grid, "CustomRulesQuickButton", ScreenWords.w("menu.customise_world_rules"), func() -> void:
		_play_menu_foley(&"panel_open")
		set_realm_tools_open(false)
		start_new_game_flow(STEP_RULES))
	_credits_btn = _tools_button(extras_grid, "CreditsButton", ScreenWords.w("menu.credits"), func() -> void:
		_play_menu_foley(&"parchment_turn")
		set_realm_tools_open(false)
		show_screen(SCREEN_CREDITS))
	_locale_toggle_btn = _tools_button(extras_grid, "LocaleToggleButton", "EN", func() -> void:
		_play_menu_foley(&"button_click")
		toggle_locale())
	_locale_toggle_btn.tooltip_text = ScreenWords.w("menu.switch_the_menu_between_english")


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
	# One primary plaque: Continue when there is a journey to continue, otherwise New Journey.
	_continue_btn.theme_type_variation = &"PrimaryButton"
	if _new_game_btn != null:
		_new_game_btn.theme_type_variation = &"" if has_valid else &"PrimaryButton"
	if _continue_sub_lbl != null:
		_continue_sub_lbl.visible = has_valid
		if l10n_bridge != null:
			l10n_bridge.unbind_control(_continue_sub_lbl)
		if has_valid:
			var lbl := place_line(String(latest_valid_save.get("label", ScreenWords.w("menu.belorgard"))))
			if lbl == "":
				lbl = ScreenWords.w("menu.belorgard")
			var tick_v := int(latest_valid_save.get("tick", 0))
			var day_num := maxi(1, (tick_v / 1440) + 1)
			if day_num <= 360:
				_continue_sub_lbl.text = ScreenWords.w("menu.day", {"lbl": lbl, "day_num": day_num})
			else:
				_continue_sub_lbl.text = "%s · %s" % [lbl, MenuFormat.format_calendar_tick(tick_v)]
			if save_notice != "":
				_continue_sub_lbl.text += "\n" + save_notice
			if load_notice != "":
				_continue_sub_lbl.text += "\n" + load_notice
		else:
			_continue_sub_lbl.text = ""
	if _load_btn != null:
		if get_active_locale() == L10nRuntimeBridgeT.DEFAULT_LOCALE:
			_load_btn.text = ScreenWords.w("menu.load_journey")
		elif l10n_bridge != null:
			l10n_bridge.bind_control(player_slot, _load_btn, "menu.load_game")


## A journey saved before the village had its own name was labelled with the Chronicle's. The save says which name that
## was (the valley map's first hamlet), so the title can show the village's; the file is not touched.
static func home_named(label: String, envelope: Dictionary) -> String:
	for c: Variant in (envelope.get("chunks_by_tag", {}) as Dictionary).values():
		var map := _valley_map_in({"json": (c as Dictionary).get("json"), "parts": (c as Dictionary).get("decoded_sections")}, 4)
		if map.is_empty():
			continue
		var hs: Array = map.get("hamlets", [])
		var was := String((hs[0] as Dictionary).get("name", "")).strip_edges() if not hs.is_empty() and hs[0] is Dictionary else ""
		return ValleyMap.HOME_NAME + label.substr(was.length()) if was != "" and (label == was or label.begins_with(was + " (")) else label
	return label


static func _valley_map_in(v: Variant, depth: int) -> Dictionary:
	if not (v is Dictionary) or depth < 0:
		return {}
	var d: Dictionary = v
	if d.get("valley_map") is Dictionary:
		return d["valley_map"]
	for k: Variant in d:
		var m := _valley_map_in(d[k], depth - 1)
		if not m.is_empty():
			return m
	return {}


## A save's label as a player reads it: the place, without the preset or trigger id an autosave files it under
## ("Galormar (old_empire)" is Galormar).
static func place_line(label: String) -> String:
	var re := RegEx.new()
	re.compile("\\s*\\((?:[a-z0-9_]+|Autosave)\\)\\s*$")
	return re.sub(label.strip_edges(), "")


func _refresh_title_card() -> void:
	# Kept for older callers: the title carries no info card.
	pass


# ------------------------------------------------------------------------------
# New Journey: one window, two steps, one Advanced door
# ------------------------------------------------------------------------------

func _build_new_game_view() -> void:
	var w := _make_window("NewGameWindow", "NewGameView", ScreenWords.w("menu.new_journey"), ScreenWords.w("menu.step_1_of_2_your_realm"), WINDOW_JOURNEY, {"show_close": false})
	_new_game_view = w
	_wizard_body = _scroll_column(w.content(), 12)
	_wizard_body.name = "WizardBody"
	_wizard_scroll = _wizard_body.get_parent().get_parent() as ScrollContainer
	MoreBelow.attach(_wizard_scroll, Art.palette("menu_gilt")["ground"] as Color)

	var foot := w.footer_row
	foot.visible = true

	_wizard_back_btn = Button.new()
	_wizard_back_btn.name = "WizardBackButton"
	_wizard_back_btn.text = ScreenWords.w("menu.back")
	_wizard_back_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		if _on_origin_page():
			set_wizard_step(STEP_REALM)
		else:
			show_screen(SCREEN_TITLE))
	foot.add_child(_wizard_back_btn)

	_wizard_status_lbl = _label("", &"SubtitleLabel")
	_wizard_status_lbl.name = "WizardStatusLabel"
	_wizard_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wizard_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # wraps at large text, never cut short with "..."
	_wizard_status_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_wizard_status_lbl)
	preload("res://ui/kit/whole_words.gd").keep(_wizard_status_lbl)

	_wizard_advanced_toggle_btn = Button.new()
	_wizard_advanced_toggle_btn.name = "AdvancedWorldRulesButton"
	_wizard_advanced_toggle_btn.text = ScreenWords.w("menu.advanced")
	_wizard_advanced_toggle_btn.tooltip_text = ScreenWords.w("menu.world_rules_and_the_realms")
	_wizard_advanced_toggle_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		set_advanced_world_rules_open(true))
	foot.add_child(_wizard_advanced_toggle_btn)

	_wizard_next_btn = Button.new()
	_wizard_next_btn.name = "WizardNextButton"
	_wizard_next_btn.text = ScreenWords.w("menu.where_you_begin")
	_wizard_next_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		if _on_origin_page():
			if creator_enabled and not _taking_over():
				start_character_creator()
			else:
				_begin_journey()
		else:
			set_wizard_step(STEP_HISTORY if JourneyKnobsT.watches_history(schema_config) and current_wizard_step != STEP_HISTORY else STEP_ORIGIN))
	foot.add_child(_wizard_next_btn)

	_wizard_quick_begin_btn = Button.new()
	_wizard_quick_begin_btn.name = "WizardQuickBeginButton"
	_wizard_quick_begin_btn.text = ScreenWords.w("menu.begin_journey")
	_wizard_quick_begin_btn.tooltip_text = ScreenWords.w("menu.begin_now_in_the_first_place")
	_wizard_quick_begin_btn.theme_type_variation = &"PrimaryButton"
	_wizard_quick_begin_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		_begin_journey())
	foot.add_child(_wizard_quick_begin_btn)


func _begin_journey() -> void:
	var res := launch_new_world()
	if not bool(res.get("ok", false)) and _wizard_status_lbl != null and is_instance_valid(_wizard_status_lbl):
		_wizard_status_lbl.text = ScreenWords.w("menu.could_not_begin_the_journey", {"error": String(res.get("error", ""))})


# --- P5 creator: New Journey step 3, who you are ---------------------------------

func _build_creator_view() -> void:
	_creator_view = CharacterCreator.new()
	_creator_view.name = "CharacterCreatorView"
	_creator_view.player_slot = player_slot
	_creator_view.text_scale = _effective_text_scale()
	_creator_view.visible = false
	_window_root.add_child(_creator_view)
	_creator_view.back_requested.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		journey_creator = _creator_view.result()
		current_wizard_step = STEP_ORIGIN
		show_screen(SCREEN_NEW_GAME))
	_creator_view.begin_requested.connect(func(c: Dictionary) -> void:
		_play_menu_foley(&"button_click")
		journey_creator = c
		_begin_journey())


## Opens the character creator over the chosen realm and settlement. The character made so far is kept.
func start_character_creator() -> void:
	ensure_initialized()
	var names: Array = []
	var st := spawn_picker.get_slot_state(player_slot)
	for bg_v: Variant in st.get("backgrounds", []):
		if bg_v is Dictionary:
			names.append(String((bg_v as Dictionary).get("character_name", "")))
	_creator_view.open(schema_config.active_seed * 977 + int(st.get("settlement_id", 0)) % 9973, names, journey_creator)
	show_screen(SCREEN_CREATOR)


## The character this journey begins with: the one the creator made, else a default (finalized) one whose face is
## drawn from the world seed, so every journey has a creator chunk.
func current_journey_creator() -> Dictionary:
	if _creator_view != null and is_instance_valid(_creator_view) and current_screen == SCREEN_CREATOR:
		journey_creator = _creator_view.result()
	if journey_creator.get("appearance") is Dictionary and not _taking_over():
		return CreatorRules.finalize(journey_creator)
	var c := CreatorRules.default_creator()
	c.appearance = CharacterCreator.young_adult(HeroLook.random_appearance(int(schema_config.active_seed) * 977 + 5), int(schema_config.active_seed) * 977 + 5)
	var bg := spawn_picker.get_selected_background(player_slot)
	var nm := String(bg.get("character_name", "")).strip_edges()
	if nm != "":
		c.name = nm
		c.appearance = _look_for(nm, int(bg.get("adopt_person", 0)) if _taking_over() else int(schema_config.active_seed) * 977 + 5,
			int(bg.get("age", 30)) if _taking_over() else 30, String(bg.get("sex", "")))       # the face fits the name: a man for Wulfric, a woman for Ingrid
	# Nobody made a character: the road that brought them follows the background the wizard picked.
	var drive := CreatorJourney.drive_for_archetype(String(bg.get("archetype", "")))
	if drive != "":
		(c.lifepath as Dictionary)["drive"] = drive
	if _taking_over():
		c["taken_over"] = {"role": String(bg.get("role", "")), "coin_cp": int(bg.get("starting_coin", 0)) * CreatorJourney.CP_PER_CROWN, "skills": bg.get("skill_ids", {})}
	return CreatorRules.finalize(c)


## The body of a resident taken over: a man or a woman as their name says, grey when they are old, and always the
## same for the same person (a 57-year-old noblewoman arrived as a young man-at-arms).
func _look_for(nm: String, person_id: int, age: int, sex := "") -> Dictionary:
	var want := "fem" if (sex if sex != "" else String(HamletResidents._guess_sex(nm, person_id))) == "f" else "masc"
	var seed_val := absi(person_id * 31 + 7) % 1000003
	var a := HeroLook.random_appearance(seed_val)
	for i in 40:
		if String(a.get("body", "")) == want:
			break
		a = HeroLook.random_appearance(seed_val + 1 + i)
	if age < 50:
		return CharacterCreator.young_adult(a, seed_val)
	var hair: Dictionary = a.get("hair", {}) as Dictionary
	hair["colour"] = "white" if age >= 65 else "grey"
	a["hair"] = hair
	return HeroLook.normalize(a)


func _rebuild_wizard_step_body() -> void:
	if _wizard_body == null:
		return
	# Choosing a card builds the page anew: a pad or keyboard player stays on the card just pressed.
	var fo := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if fo != null and _wizard_body.is_ancestor_of(fo):
		_restore_wizard_focus.call_deferred(_wizard_body.get_path_to(fo), current_wizard_step)
	for c in _wizard_body.get_children():
		_wizard_body.remove_child(c)
		c.queue_free()
	spawn_ui_handle.clear()
	_preset_cards_buttons.clear()
	_preset_card_panels.clear()
	_theme_cards_buttons.clear()
	_seed_spin = null
	_preset_forecast_lbl = null
	if _on_origin_page():
		_build_origin_page()
	else:
		_build_realm_page()


func _restore_wizard_focus(path: NodePath, step: int) -> void:
	if step != current_wizard_step or not is_inside_tree() or get_viewport().gui_get_focus_owner() != null:
		return
	var c := _wizard_body.get_node_or_null(path) as Control
	var called := String(path.get_name(path.get_name_count() - 1)) if path.get_name_count() > 0 else ""
	if c == null and called != "" and not called.begins_with("@"):      # a box above it was built without a name and has another now (the list's pager lost the keys after its first turn)
		c = _wizard_body.find_child(called, true, false) as Control
	if c != null and c.is_visible_in_tree():
		c.grab_focus()


func _preset_label(pid: String) -> String:
	var pd := schema_config.get_preset(pid)
	return String(pd.get("label", pid.replace("_", " ").capitalize()))


func _preset_picture(pid: String) -> Texture2D:
	var a: Array = PRESET_ART.get(pid, ["temperate plain", "#c9a24a", "PEACE", 2, false])  # l10n: ok (names of the art, never shown)
	var img := M6WatchMode.render_voxel_postcard(String(a[0]), Color.html(String(a[1])), String(a[2]), int(a[3]), bool(a[4]), "title_card_%s" % pid)  # l10n: ok (names of the art, never shown)
	return ImageTexture.create_from_image(img) if img != null else null


## Step 1, "Your realm": how you want to begin (six ways), the world it happens in (six illustrated worlds), then the
## seed and, when more than one is installed, the setting.
func _build_realm_page() -> void:
	_build_experience_row()

	var worlds: Array = schema_config.preset_order.filter(func(p: String) -> bool:      # a pack for another setting; the game's own worlds, where the setting has them
		return PackPresets.fits(p, active_theme_id) and (_setting_has("world") or schema_config.pack_presets.has(p)))
	if not worlds.is_empty():
		_wizard_body.add_child(_label(ScreenWords.w("menu.the_world_it_happens_in"), &"SectionLabel"))
	var grid := GridContainer.new()
	grid.name = "RealmCards"
	grid.columns = 3
	_realm_cards = grid
	_fit_realm_cards()
	var cards_vp := get_viewport()      # null when the page is built before the menu is in the tree
	if cards_vp != null and not cards_vp.size_changed.is_connected(_fit_realm_cards):
		cards_vp.size_changed.connect(_fit_realm_cards)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	_wizard_body.add_child(grid)

	grid.visible = not worlds.is_empty()
	for pid: String in worlds:
		var card := PanelContainer.new()
		card.name = "RealmCard_%s" % pid
		card.theme_type_variation = &"CardPanel"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(240, 0)
		grid.add_child(card)
		_preset_card_panels[pid] = card

		var split := HBoxContainer.new()
		split.add_theme_constant_override(&"separation", 12)
		split.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(split)
		var pic := TextureRect.new()
		pic.name = "Picture"
		pic.texture = _preset_picture(pid)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.custom_minimum_size = Vector2(120, 80)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		split.add_child(pic)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_theme_constant_override(&"separation", 2)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		split.add_child(cvb)
		var name_lbl := _label(_preset_label(pid), &"HeadingLabel", true, _fs(20, Metrics.FLOOR_BODY))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(name_lbl)
		var pitch := _label(ScreenWords.w(PRESET_SENTENCES.get(pid, String(schema_config.get_preset(pid).get("pitch", "")))), &"", true, _fs(16, Metrics.FLOOR_BODY))
		pitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(pitch)

		var target_pid := pid
		var btn := _card_toggle(pid == schema_config.active_preset_id, _preset_label(pid))
		btn.name = "Choose"
		btn.pressed.connect(func() -> void:
			_play_menu_foley(&"button_click")
			select_preset(target_pid))
		card.add_child(btn)
		_preset_cards_buttons[pid] = btn

	for bad: Dictionary in schema_config.refused_presets:      # V173: a pack's broken preset is named, not hidden
		var no := _label(ScreenWords.w("menu.the_world_of_the_mod_cannot_be", {"id": String(bad["id"]), "pack": String(bad["pack"]), "why": String(bad["why"])}), &"SubtitleLabel", true)
		no.name = "RefusedPreset_%s" % String(bad["id"])
		_wizard_body.add_child(no)

	_build_first_rules()

	var seed_row := (load("res://ui/kit/word_row.gd") as GDScript).new() as Container   # its words wrap onto a second line
	seed_row.name = "SeedRow"
	seed_row.set(&"separation", 10)
	_wizard_body.add_child(seed_row)

	var slbl := _label(ScreenWords.w("new_game.world_seed"), &"SectionLabel")
	slbl.tooltip_text = ScreenWords.w("menu.the_same_seed_and_realm_always")
	seed_row.add_child(slbl)

	_seed_spin = SpinBox.new()
	_seed_spin.name = "SeedSpin"
	_seed_spin.min_value = 1
	_seed_spin.max_value = 999999999
	_seed_spin.value = float(schema_config.active_seed)
	_seed_spin.custom_minimum_size = Vector2(170, 40)
	_seed_spin.value_changed.connect(func(v: float) -> void:
		_seed_is_his = true
		schema_config.active_seed = maxi(1, int(round(v)))
		_update_preset_forecast_label(true)
	)
	seed_row.add_child(_seed_spin)

	var roll_btn := Button.new()
	roll_btn.name = "RerollSeedButton"
	roll_btn.text = ScreenWords.w("menu.reroll")
	roll_btn.tooltip_text = ScreenWords.w("menu.pick_another_world_of_the_same")
	roll_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		_seed_roll_counter += 1
		var rolled := int(RealmRng.draw_u64(schema_config.active_seed, 0, RealmRng.STREAM_WG_BIOMES, _seed_roll_counter, 0) & 0x0FFFFFFF)
		if rolled <= 0:
			rolled = _seed_roll_counter + 7
		set_world_seed(rolled)
	)
	seed_row.add_child(roll_btn)

	_preset_forecast_lbl = _label("", &"SubtitleLabel")
	_preset_forecast_lbl.name = "RealmForecastLabel"
	_preset_forecast_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preset_forecast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_preset_forecast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	seed_row.add_child(_preset_forecast_lbl)
	_wizard_body.add_child(_custom_line())
	if _setting_has("world"):
		_wizard_body.add_child(_forecast_line())

	_build_setting_row()
	_sync_preset_cards()
	_update_preset_forecast_label(true)


var _first_rules: FirstRules = null


## P88: the eight settings that change a player's life most stand on this page (FirstRules), above Advanced's whole list.
func _build_first_rules() -> void:
	_first_rules = FirstRules.make(schema_config, _effective_text_scale())
	_first_rules.changed.connect(func(_key: String) -> void:
		_play_menu_foley(&"button_click")
		_update_preset_forecast_label())
	_wizard_body.add_child(_first_rules)


## The settings the player chose on the first page stay his when he then picks another world: {rule: value}.
func _first_rules_chosen() -> Dictionary:
	var out := {}
	var mine := schema_config.get_user_overrides()
	for key: String in JourneyWords.first_keys():
		if mine.has(key):
			out[key] = mine[key]
	return out


func _keep_first_rules(chosen: Dictionary) -> void:
	for key: String in chosen:
		schema_config.set_knob(key, chosen[key], true)
	if _first_rules != null and is_instance_valid(_first_rules):
		_first_rules.sync()


## Cloud T (GAME_PLAN 5.4): twenty years of the realm under the rules as they stand, told on both pages that set them.
func _forecast_line() -> Control:
	var f := JourneyForecast.make(schema_config, func() -> int: return JourneyKnobsT.prologue_years(schema_config))
	f.advice_taken.connect(func() -> void: _update_preset_forecast_label(true))
	return f


## Cloud T (P103): the realm's name on this page: custom once the player changed one of its rules, by the same reading as
## the Chronicle's book (JourneyRules). What the way to begin sets by itself is no change of the player's.
func realm_name() -> String:
	return JourneyRules.realm_name(_preset_label(schema_config.active_preset_id), schema_config.get_user_overrides(), _way_rules())


func _way_rules() -> Dictionary:
	return JourneyExperiences.find(experience_id).get("rules", {})


func _custom_line() -> Control:
	var l := _label("", &"", true)
	l.name = "CustomRealmLine"
	l.visible = false
	return l


func _sync_custom_line() -> void:
	var l := _wizard_body.get_node_or_null(^"CustomRealmLine") as Label if _wizard_body != null else null
	if l == null:
		return
	var n := JourneyRules.changed_count(schema_config.get_user_overrides(), _way_rules())
	l.visible = n > 0
	if n > 0:
		l.text = UiPanelModel.shared_strings().tr_plural("menu.realm.custom_line", n, {"realm": _preset_label(schema_config.active_preset_id), "count": n})


## The setting, only when more than one has a world to begin in.
func _build_setting_row() -> void:
	var theme_ids := offered_theme_ids()
	if theme_ids.size() < 2:
		return
	var trow := HBoxContainer.new()
	trow.name = "SettingRow"
	trow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_theme_constant_override(&"separation", 10)
	_wizard_body.add_child(trow)
	var tl := _label(ScreenWords.w("menu.setting_2"), &"SectionLabel")
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(tl)
	for tid: String in theme_ids:
		var pack := theme_registry.get_pack(tid)
		var tb := Button.new()
		tb.name = "ThemeSelectButton_%s" % tid
		var full_name := String(pack.get("name", tid.capitalize()))
		# "Steampunk: Age of Brass & Steam" is a button too wide for the row; the button carries the setting's
		# short name and the rest is in its tooltip.
		tb.text = full_name.get_slice(":", 0).strip_edges()
		tb.tooltip_text = ("%s. %s" % [full_name, _theme_tagline_for_pack(pack)]).strip_edges()
		tb.toggle_mode = true
		tb.set_pressed_no_signal(tid == active_theme_id)
		tb.theme_type_variation = &"PrimaryButton" if tid == active_theme_id else &""
		if tid == active_theme_id:                 # the kit's sunk plaque is dark; the chosen setting keeps the lit one
			tb.add_theme_stylebox_override(&"pressed", _new_game_view.theme.get_stylebox(&"normal", &"PrimaryButton"))
		var target_tid := tid
		tb.pressed.connect(func() -> void:
			_play_menu_foley(&"button_click")
			select_theme(target_tid))
		trow.add_child(tb)
		_theme_cards_buttons[tid] = tb


func _sync_preset_cards() -> void:
	for pid_k in _preset_cards_buttons.keys():
		var b: Button = _preset_cards_buttons[pid_k]
		var sel := (String(pid_k) == schema_config.active_preset_id)
		if is_instance_valid(b):
			b.set_pressed_no_signal(sel)
		_mark_card(_preset_card_panels.get(pid_k, null) as Control, sel)


static func _theme_tagline_for_pack(pack: Dictionary) -> String:
	# The tagline is the pack's own `description` (theme data); a pack without one shows its name only.
	return String(pack.get("description", "")).strip_edges()


func _update_preset_forecast_label(run_live := false) -> void:
	_crowns_may_have_changed()
	var preset_lbl := realm_name()
	_sync_custom_line()
	if _wizard_status_lbl != null and is_instance_valid(_wizard_status_lbl) and not _on_origin_page():
		_wizard_status_lbl.text = ScreenWords.w("menu.seed", {"preset_lbl": preset_lbl if _setting_has("world") else String(theme_registry.get_pack(active_theme_id).get("name", active_theme_id)), "active_seed": int(schema_config.active_seed)})
	if _preset_forecast_lbl == null or not is_instance_valid(_preset_forecast_lbl) or not _setting_has("world"):
		return
	var fc := schema_config.run_forecast(schema_config.active_seed, 0) if run_live else schema_config.get_last_forecast()
	if fc.is_empty():
		fc = schema_config.run_forecast(schema_config.active_seed, 0)
	var der: Dictionary = fc.get("derived", {})
	var parts: Array[String] = []
	if der.has("$settlements.expected"):
		parts.append(ScreenWords.w("menu.about_settlements", {"round": int(round(float(der["$settlements.expected"])))}))
	if der.has("$biomes.enabled_surface_count"):
		parts.append(ScreenWords.w("menu.kinds_of_country", {"round": int(round(float(der["$biomes.enabled_surface_count"])))}))
	_preset_forecast_lbl.text = "  ·  ".join(parts)


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _world_rules() -> Dictionary:
	return JourneyKnobsT.world_rules(schema_config.active_preset_id, schema_config.get_user_overrides())


## The country's plan is made: the page says now what it could not say before.
func _on_places_arrived() -> void:
	if _on_origin_page():
		_rebuild_wizard_step_body()


## The land a settlement of the chosen world stands in (JourneyPlaces.land_of), "" while that is not known.
func _land_of(settlement_id: int, word: String) -> String:
	var world := [schema_config.active_preset_id, schema_config.active_seed, schema_config.get_user_overrides()].hash()
	if world != _land_world:
		_find_home()
		_land_world = world
	return journey_places.land_of(settlement_id, _home_id, word)


## The places this journey may begin in (JourneyPlaces), the hub first.
func open_start_places(roster: Array) -> Array[Dictionary]:
	var ch: Object = watch_mode.ch
	var open := journey_places.open(roster, ch.call(&"get_settlements") if ch != null else [], schema_config.active_seed, _world_rules(), schema_config.knobs_by_key, not _on_origin_page())
	return open if _crown_home == 0 else open.slice(0, 1)     # a ruler begins in the capital


func start_place() -> String:
	return String(_start_place.get(player_slot, JourneyPlaces.HUB))


func choose_start_place(place: String) -> void:
	var was := start_place()
	_start_place[player_slot] = place
	if place != was and _taking_over():
		choose_takeover(0)                 # the life chosen is one of the other place's
	if _on_origin_page():
		_rebuild_wizard_step_body()


func _build_place_list(row: Control, places: Array[Dictionary], chosen: String) -> void:
	var list := VBoxContainer.new()
	list.name = "SettlementList"
	list.custom_minimum_size = Vector2(300, 0)
	list.add_theme_constant_override(&"separation", 6)
	row.add_child(list)
	for p: Dictionary in places:
		var id := String(p["place"])
		var card := PanelContainer.new()
		card.name = "Place_%s" % id
		card.theme_type_variation = &"InnerRecessPanel"
		list.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 0)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cvb)
		var nm := _label(String(p["name"]), &"", false, _fs(18, Metrics.FLOOR_BODY))
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cvb.add_child(nm)
		cvb.add_child(_label(String(p["kind"]), &"SubtitleLabel"))
		var pick := _card_toggle(id == chosen, String(p["name"]))
		pick.name = "Choose"
		pick.pressed.connect(func() -> void:
			_play_menu_foley(&"button_click")
			choose_start_place(id))
		card.add_child(pick)
		_mark_card(card, id == chosen)


## What the player will see there: a picture of the place, what it is, and what stands in it.
func _build_place_page(detail: Control, at: Dictionary, dossier: Dictionary, alone: bool) -> void:
	var pic := TextureRect.new()
	pic.name = "Picture"
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(0, 250 if alone else 190)
	pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := String(at.get("picture", ""))
	if path != "" and ResourceLoader.exists(path):
		pic.texture = load(path)
	else:
		var img := M6WatchMode.render_voxel_postcard(String(at.get("biome", "plain")).replace("_", " "), Color.html("#c9a24a"), "PEACE", 1, false, "origin_%s" % String(at["place"]))  # l10n: ok (names of the art, never shown)
		pic.texture = ImageTexture.create_from_image(img) if img != null else null
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frame := PanelContainer.new()
	frame.name = "PictureFrame"
	frame.theme_type_variation = &"InnerRecessPanel"
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_child(pic)
	detail.add_child(frame)
	detail.add_child(_label(String(at["name"]), &"HeadingLabel"))
	detail.add_child(_label(("%s %s" % [String(at.get("line", "")), String(at.get("arrive", ""))]).strip_edges(), &"", true, _fs(18, Metrics.FLOOR_BODY)))
	var realm_name := String(dossier.get("realm_name", "")).strip_edges()
	var ruler := String(dossier.get("ruler_name", "")).strip_edges()
	if realm_name != "":
		detail.add_child(_label((ScreenWords.w("menu.it_answers_to_under", {"realm_name": realm_name, "ruler": ruler})) if ruler != "" else ScreenWords.w("menu.it_answers_to", {"realm_name": realm_name}), &"SubtitleLabel", true))
	var sights: Array = at.get("sights", [])
	if sights.is_empty():
		return
	var cols: BoxContainer = HBoxContainer.new() if detail.get_parent().name != &"PlaceAndPeople" else VBoxContainer.new()
	cols.name = "Sights"
	cols.add_theme_constant_override(&"separation", 12)
	detail.add_child(cols)
	for s: Dictionary in sights:
		var card := PanelContainer.new()
		card.theme_type_variation = &"CardPanel"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override(&"separation", 2)
		card.add_child(vb)
		vb.add_child(_label(String(s["title"]), &"SectionLabel"))
		vb.add_child(_label(String(s["text"]), &"", true, _fs(16, Metrics.FLOOR_BODY)))


## Step 2, "Where you begin": the place the journey starts in (a choice only when there is more than one).
func _build_origin_page() -> void:
	var prep := prepare_spawn_picker()
	if not bool(prep.get("ok", false)):
		_wizard_body.add_child(_label(ScreenWords.w("menu.this_realm_could_not_be", {"error": String(prep.get("error", ""))}), &"", true))
		return
	var roster := _start_roster()
	_town_name = TownNameT.swap(_town_name, String(roster[0].get("name", "")) if not roster.is_empty() else "")
	var st := spawn_picker.get_slot_state(player_slot)
	var sel_sid := int(st.get("settlement_id", 0))
	var sel_bg := String(st.get("selected_bg_id", ""))
	var dossier: Dictionary = {}
	for r: Dictionary in roster:
		if int(r.get("id", 0)) == sel_sid:
			dossier = r
			break
	spawn_ui_handle = {"roster": roster, "settlement_id": sel_sid, "selected_bg_id": sel_bg}

	# Only places the player really arrives in (JourneyPlaces). One is a page about that place; more are a choice.
	var places := open_start_places(roster)
	var at: Dictionary = places[0] if not places.is_empty() else {}
	for p: Dictionary in places:
		if String(p["place"]) == start_place():
			at = p
	_start_place[player_slot] = String(at.get("place", JourneyPlaces.HUB))
	spawn_ui_handle["places"] = places

	var row := HBoxContainer.new()
	row.name = "OriginColumns"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 16)
	_wizard_body.add_child(row)
	if places.size() > 1:
		_build_place_list(row, places, String(at["place"]))

	var detail := VBoxContainer.new()
	detail.name = "OriginDetail"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override(&"separation", 8)
	row.add_child(detail)
	# One place: the place on the left, who you are in it on the right, both seen at once. More places: the list
	# holds the left, so the place and its people follow each other.
	var place_col := detail
	var who_col := detail
	if places.size() == 1 and creator_enabled:
		var split := (load("res://ui/kit/word_row.gd") as GDScript).new() as Container    # one under the other where both do not fit
		split.name = "PlaceAndPeople"
		split.set(&"separation", 24)
		detail.add_child(split)
		place_col = VBoxContainer.new()
		who_col = VBoxContainer.new()
		place_col.name = "PlaceColumn"          # named, so the focus finds its way back when the page is built anew
		who_col.name = "WhoColumn"
		for col: VBoxContainer in [place_col, who_col]:
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override(&"separation", 8)
			split.add_child(col)
		place_col.size_flags_stretch_ratio = 0.72
	if not at.is_empty():
		_build_place_page(place_col, at, dossier, places.size() == 1 and not creator_enabled)

	if creator_enabled:
		_build_who_you_are(who_col, String(at.get("name", ScreenWords.w("menu.this_place"))))
		_build_takeover_list(who_col, sel_sid, String(at.get("name", ScreenWords.w("menu.this_place"))))
		if _wizard_status_lbl != null and is_instance_valid(_wizard_status_lbl):
			var tk := spawn_picker.get_selected_background(player_slot) if _taking_over() else {}
			_wizard_status_lbl.text = (ScreenWords.w("menu.beginning_in_as", {"name": String(at.get("name", ValleyMap.HOME_NAME)), "character_name": String(tk.get("character_name", ""))})) if not tk.is_empty() \
				else ScreenWords.w("menu.beginning_in_as_a_newcomer", {"name": String(at.get("name", ValleyMap.HOME_NAME))})
		_sync_wizard_chrome()
		return
	detail.add_child(_label(ScreenWords.w("menu.who_you_are"), &"SectionLabel"))
	var bgs: Array = st.get("backgrounds", [])
	var n_bg := 0
	for bg_v in bgs:
		if not (bg_v is Dictionary) or n_bg >= 5:
			continue
		n_bg += 1
		var bg: Dictionary = bg_v
		var bid := String(bg.get("id", ""))
		var is_sel := (bid == sel_bg)
		var card := PanelContainer.new()
		card.name = "Background_%d" % n_bg
		card.theme_type_variation = &"CardPanel"
		detail.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 2)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cvb)
		var who := String(bg.get("character_name", "")).strip_edges()
		var title_s := String(bg.get("title", ScreenWords.w("menu.wayfarer")))
		cvb.add_child(_label(("%s, %s" % [who, title_s]) if who != "" else title_s, &"", true, _fs(18, Metrics.FLOOR_BODY)))
		var summary := String(bg.get("summary", "")).strip_edges()
		if summary != "":
			cvb.add_child(_label(summary, &"", true, _fs(16, Metrics.FLOOR_BODY)))
		if is_sel:
			var hook := String(bg.get("history_hook", "")).strip_edges()
			if hook != "":
				cvb.add_child(_label(hook, &"SubtitleLabel", true))
			var gear: Array = bg.get("starting_gear", [])
			var gear_names: Array[String] = []
			for g in gear:
				gear_names.append(String(g).replace("_", " "))
			var carry := ScreenWords.w("menu.you_carry", {"starting_coin": VoiceWords.money(int(bg.get("starting_coin", 0)) * CreatorJourney.CP_PER_CROWN)})
			if not gear_names.is_empty():
				carry += ", " + ", ".join(gear_names)
			cvb.add_child(_label(carry + ".", &"SubtitleLabel", true))
		var pick := _card_toggle(is_sel, title_s)
		pick.name = "Choose"
		pick.pressed.connect(func() -> void:
			_play_menu_foley(&"button_click")
			spawn_picker.select_background(player_slot, bid)
			_rebuild_wizard_step_body())
		card.add_child(pick)
		_mark_card(card, is_sel)

	_build_takeover_list(detail, sel_sid, String(at.get("name", ScreenWords.w("menu.this_place"))))
	var chosen := spawn_picker.get_selected_background(player_slot)
	if _wizard_status_lbl != null and is_instance_valid(_wizard_status_lbl):
		_wizard_status_lbl.text = ScreenWords.w("menu.beginning_in_as_2", {"name": String(chosen.get("settlement_name", String(dossier.get("name", ScreenWords.w("menu.belorgard"))))), "title": String(chosen.get("title", "a wayfarer"))})


## VISION P2: "How you want to begin": one toggle per way to begin (data/config/experiences.json), its pitch under the
## row. Choosing one may set the world preset (A Land at War) and whose life you take over where you begin.
func _build_experience_row() -> void:
	var exps := JourneyExperiences.offered(JourneyPlaces.region_on())
	if exps.is_empty() or not _setting_has("experience"):
		return
	_wizard_body.add_child(_label(ScreenWords.w("menu.how_you_want_to_begin"), &"SectionLabel"))
	var row := GridContainer.new()
	row.name = "ExperienceRow"
	row.columns = 3
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"h_separation", 12)
	row.add_theme_constant_override(&"v_separation", 10)
	var hint := _label("", &"SubtitleLabel", true)
	hint.name = "ExperiencePitch"
	hint.text = ScreenWords.w("menu.choose_one_or_leave_it_you") if experience_id == "" \
		else ScreenWords.w("menu.press_it_again_to_decide_when", {"label": ScreenWords.row("new_game.way.%s.name" % experience_id, String(JourneyExperiences.find(experience_id).get("label", "")))})
	_wizard_body.add_child(hint)
	_wizard_body.add_child(row)
	for e: Dictionary in exps:
		var eid := String(e["id"])
		row.add_child(CardButton.build("Experience_%s" % eid, ScreenWords.row("new_game.way.%s.name" % eid, String(e.get("label", eid))), [ScreenWords.row("new_game.way.%s.line" % eid, String(e.get("pitch", "")))], {
			"selected": eid == experience_id, "text_scale": _effective_text_scale(),
			"on_press": func() -> void:
				_play_menu_foley(&"button_click")
				select_experience("" if eid == experience_id else eid)   # pressing the chosen one again leaves it open
				_rebuild_wizard_step_body()}))
	_build_crown_row()


## Under "Rule a Realm": the realms this world offers a ruler, each with what one takes on. Counting them grows the
## world (seconds), so the page shows a line first and the cards when they are known; a new seed counts them again.
func _build_crown_row() -> void:
	_crown_box = null
	if _wizard_quick_begin_btn != null:
		_wizard_quick_begin_btn.tooltip_text = _crown_words("new_game.reign.begin_tip") if _ruling() else ScreenWords.w("menu.begin_now_in_the_first_place")
	if not _ruling():
		return
	_crown_box = VBoxContainer.new()
	_crown_box.name = "CrownBox"
	_crown_box.add_theme_constant_override(&"separation", 8)
	_wizard_body.add_child(_crown_box)
	_fill_crown_row()           # the page's own forecast update, last in _build_realm_page, starts the count


func _fill_crown_row() -> void:
	var fo := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var keep := String(fo.name) if fo != null and _crown_box.is_ancestor_of(fo) else ""
	for c in _crown_box.get_children():
		_crown_box.remove_child(c)
		c.queue_free()
	_crown_box.add_child(_label(_crown_words("new_game.reign.heading"), &"SectionLabel"))
	var line := _label(_crown_words("new_game.reign.counting"), &"SubtitleLabel", true)
	line.name = "CrownStatus"
	_crown_box.add_child(line)
	if not _crowns_known():
		return
	var chosen := chosen_crown()
	var missing: Dictionary = _crowns["missing"]
	line.text = String(missing[CrownPicker.GREAT]) if chosen.is_empty() else " ".join([_crown_words("new_game.reign.hint")] + missing.values())
	if chosen.is_empty():
		return
	var row := GridContainer.new()
	row.name = "CrownRow"
	row.columns = 3
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"h_separation", 12)
	_crown_box.add_child(row)
	for r: Dictionary in _crowns["rows"]:
		var cid := String(r["id"])
		var w: Dictionary = r["words"]
		var card := CardButton.build("Crown_%s" % cid, String(w["title"]), w["lines"], {  # theme-lint: ok (a node name)
			"selected": cid == String(chosen.get("id", "")), "subtitle": String(w["subtitle"]), "text_scale": _effective_text_scale(),
			"on_press": func() -> void:
				_play_menu_foley(&"button_click")
				choose_crown(cid)
				_fill_crown_row()})
		row.add_child(card)
		if keep == String(card.name):
			card.grab_focus.call_deferred()


## The seed, the realm or its rules changed under the row: say so now, count again once the player's hand rests.
func _crowns_may_have_changed() -> void:
	if _crown_box != null and is_instance_valid(_crown_box) and _crown_box.is_inside_tree() and not _crowns_known():
		_fill_crown_row()
		_count_crowns(0.3)


func _count_crowns(wait_s: float) -> void:
	_crowns_asked += 1
	var asked := _crowns_asked
	if not is_inside_tree():
		return
	await get_tree().create_timer(wait_s).timeout
	if asked != _crowns_asked or not is_inside_tree() or not _ruling() or current_screen != SCREEN_NEW_GAME \
			or _crown_box == null or not is_instance_valid(_crown_box) or not _crown_box.is_inside_tree():
		return
	crowns()
	if _crowns_known():
		_fill_crown_row()
	else:
		(_crown_box.get_node(^"CrownStatus") as Label).text = _crown_words("new_game.reign.failed")


## VISION P4(d): live as someone who already lives in the place you begin, from its ruler to its beggars. Each is a
## card (name, standing, age, leanings); choosing one makes the journey adopt them (SpawnPicker.choose_takeover), and
## Next then begins the journey in their life with no new character to make. Choosing again sets it aside.
## Cloud PR (V15): the whole town, page by page (TownFolk, towns/anyone.json), or one kind of folk at a time.
var _folk_group := "all"
var _folk_page := 0

## Who the journey is lived as now: a newcomer still to be made, or the resident chosen below, in full.
func _build_who_you_are(detail: Control, place_name: String) -> void:
	detail.add_child(_label(ScreenWords.w("menu.who_you_are"), &"SectionLabel"))
	var taking := _taking_over()
	detail.add_child(CardButton.build(ScreenWords.w("menu.newcomer"), ScreenWords.w("menu.a_newcomer_to", {"place_name": place_name}),
		[ScreenWords.w("menu.next_you_make_your_character_a")], {
		"selected": not taking, "text_scale": _effective_text_scale(),
		"on_press": func() -> void:
			_play_menu_foley(&"button_click")
			choose_takeover(0)
			_rebuild_wizard_step_body()}))
	if not taking:
		return
	var bg := spawn_picker.get_selected_background(player_slot)
	var card := PanelContainer.new()
	card.name = "ChosenLife"
	card.theme_type_variation = &"SelectedCardPanel"
	detail.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	card.add_child(vb)
	vb.add_child(_label(String(bg.get("character_name", "")), &"HeadingLabel", true))
	vb.add_child(_label(String(bg.get("summary", "")), &"", true, _fs(17, Metrics.FLOOR_BODY)))
	var gear: Array[String] = []
	for g: Variant in bg.get("starting_gear", []):
		gear.append(String(g).to_lower())
	vb.add_child(_label(ScreenWords.w("menu.you_have", {"starting_coin": VoiceWords.money(int(bg.get("starting_coin", 0)) * CreatorJourney.CP_PER_CROWN), "join": (", " + ", ".join(gear)) if not gear.is_empty() else ""}), &"SubtitleLabel", true))


func _build_takeover_list(detail: Control, sid: int, place_name: String) -> void:
	# The roster's town is Belorgard, whatever place is chosen: its people under another town's name would be a false page, and their trade,
	# house and master lie there (docs/cloud/z/REACH.md). Another place shows its own people, those whose life can begin there
	# (ValleyOwnLife.may_begin, docs/cloud/x/LIVES_ANYWHERE.md); where there is nobody, the page says so.
	sid = _lives_sid(sid)
	var town := spawn_picker.takeover_everyone(watch_mode.ch, sid, player_slot).filter(func(c: Dictionary) -> bool: return ValleyOwnLife.may_begin(String(c["role"]), start_place() == JourneyPlaces.HUB, _place_tier()))
	if start_place() != JourneyPlaces.HUB and town.is_empty():
		var only := _label(ScreenWords.w("menu.lives_only_in", {"place_name": ValleyMap.HOME_NAME}), &"SubtitleLabel", true)
		only.name = "LivesOnlyAtHome"
		detail.add_child(only)
		return
	if town.is_empty():
		return
	var people := TownFolk.in_group(town, _folk_group)
	if people.is_empty():                       # another town, or another day: nobody of that kind here
		_folk_group = "all"
		people = town
	var per := TownFolk.page_size()
	var pages := ceili(float(people.size()) / per)
	_folk_page = posmod(_folk_page, pages)
	var from := _folk_page * per
	detail.add_child(_label(TownFolk.word("heading"), &"SectionLabel"))
	detail.add_child(_label(TownFolk.word("lead", {"town": place_name}), &"SubtitleLabel", true))
	detail.add_child(_folk_group_row(town))
	var count := _label(TownFolk.word("count" if _folk_group == "all" else "count_group", {"n": people.size(), "from": from + 1, "to": mini(from + per, people.size())}), &"SubtitleLabel", true)
	count.name = "TakeoverCount"
	detail.add_child(count)
	var sel := spawn_picker.get_selected_background(player_slot)
	var sel_person := int(sel.get("adopt_person", 0)) if bool(sel.get("takeover", false)) else 0
	var list := GridContainer.new()
	list.name = "TakeoverList"
	list.columns = 2
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"h_separation", 10)
	list.add_theme_constant_override(&"v_separation", 8)
	detail.add_child(list)
	for who: Dictionary in people.slice(from, from + per):
		var pid := int(who["id"])
		var is_sel := pid == sel_person
		var card := PanelContainer.new()
		card.name = "Takeover_%d" % pid
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 0)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cvb)
		cvb.add_child(_label(String(who["name"]), &"HeadingLabel", true, _fs(18, Metrics.FLOOR_BODY)))
		var lean := String(who["leanings"])
		var standing := String(who["role_word"])
		cvb.add_child(_label(ScreenWords.w("menu.aged", {"role_word": standing.left(1).to_upper() + standing.substr(1), "age": int(who["age"]), "lean": (". " + lean.left(1).to_upper() + lean.substr(1)) if lean != "" else ""}),
			&"SubtitleLabel", true))
		var pick := _card_toggle(is_sel, ScreenWords.w("menu.live_as", {"name": String(who["name"])}))
		pick.name = "Choose"
		pick.pressed.connect(func() -> void:
			_play_menu_foley(&"button_click")
			choose_takeover(pid if not is_sel else 0)
			_rebuild_wizard_step_body())
		card.add_child(pick)
		_mark_card(card, is_sel)
	if pages > 1:
		detail.add_child(_folk_pager(pages))


## Which folk the list shows: one toggle per kind that lives here, so the poor of a great town are one press away.
func _folk_group_row(town: Array) -> Control:
	var row := HFlowContainer.new()
	row.name = "TakeoverGroups"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"h_separation", 8)
	row.add_theme_constant_override(&"v_separation", 6)
	for g: Dictionary in TownFolk.doc().get("groups", []):
		var gid := String(g["id"])
		if TownFolk.in_group(town, gid).is_empty():
			continue
		var b := Button.new()
		b.name = "Folk_%s" % gid
		b.text = ScreenWords.row("new_game.folk." + gid, String(g["label"]))
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		b.set_pressed_no_signal(gid == _folk_group)
		b.pressed.connect(func() -> void:
			_play_menu_foley(&"button_click")
			_folk_group = gid
			_folk_page = 0
			_rebuild_wizard_step_body())
		row.add_child(b)
	var n := row.get_child_count()             # left and right walk the kinds in order, over the end of a line too
	for i in n:
		(row.get_child(i) as Control).focus_neighbor_left = NodePath("../%s" % row.get_child(posmod(i - 1, n)).name)
		(row.get_child(i) as Control).focus_neighbor_right = NodePath("../%s" % row.get_child((i + 1) % n).name)
	return row


## Earlier page, which page, next page. The pages go round, so neither button is ever dead under a pad's thumb.
func _folk_pager(pages: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "TakeoverPager"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 16)
	for step: int in [-1, 1]:
		var b := Button.new()
		b.name = "Next" if step > 0 else "Previous"  # l10n: ok (a node's name)
		b.text = TownFolk.word("next" if step > 0 else "previous")
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(func() -> void:
			_play_menu_foley(&"button_click")
			turn_folk_page(step))
		row.add_child(b)
	var at := _label(TownFolk.word("page", {"page": _folk_page + 1, "pages": pages}), &"SubtitleLabel")
	at.name = "PageNumber"
	row.add_child(at)
	row.move_child(at, 1)
	for side: String in ["left", "right"]:      # one row: left and right stay on it (the search went up into the cards)
		(row.get_node("Next") as Control).set("focus_neighbor_" + side, NodePath("../Previous"))
		(row.get_node("Previous") as Control).set("focus_neighbor_" + side, NodePath("../Next"))
	return row


func turn_folk_page(step: int) -> void:
	_folk_page += step                     # _build_takeover_list wraps it
	_rebuild_wizard_step_body()


func _taking_over() -> bool:
	return spawn_picker != null and spawn_picker.is_takeover(player_slot)


## The settlement whose people the page shows: the chosen place's, `hub` where that is Belorgard.
func _lives_sid(hub: int) -> int:
	return int(_place_row().get("settlement_id", hub)) if start_place() != JourneyPlaces.HUB else hub


func _place_row() -> Dictionary:
	for p: Dictionary in open_start_places(_start_roster()):
		if String(p["place"]) == start_place():
			return p
	return {}


func _place_tier() -> int:
	return int(_place_row().get("tier", 0))


## Takes over `person_id` in the chosen place (0 sets a take-over aside: back to a character of your own).
func choose_takeover(person_id: int) -> Dictionary:
	var st := spawn_picker.get_slot_state(player_slot)
	var sid := int(st.get("settlement_id", 0))
	if person_id <= 0:
		for bg_v: Variant in st.get("backgrounds", []):
			if bg_v is Dictionary and not bool((bg_v as Dictionary).get("takeover", false)):
				spawn_picker.select_background(player_slot, String((bg_v as Dictionary).get("id", "")))
				break
		_sync_wizard_chrome()
		return {"ok": true, "error": ""}
	var res := spawn_picker.choose_takeover(watch_mode.ch, _lives_sid(sid), player_slot, person_id, sid)
	_sync_wizard_chrome()
	return res


# --- The Advanced door ---------------------------------------------------------

func _build_advanced_view() -> void:
	var w := _make_window("AdvancedWorldRulesDrawer", "AdvancedWorldRulesPanel", ScreenWords.w("menu.advanced"), ScreenWords.w("menu.for_players_who_want_to_set_the"), WINDOW_JOURNEY, {"close_text": ScreenWords.w("menu.done")})
	_advanced_view = w
	w.set_tabs([
		{"id": "rules", "text": ScreenWords.w("menu.world_rules"), "tooltip": ScreenWords.w("menu.every_rule_the_realm_is_grown")},
		{"id": "history", "text": ScreenWords.w("menu.history"), "tooltip": ScreenWords.w("menu.watch_the_realms_years_pass")},
	], "rules")
	w.tab_selected.connect(func(id: String) -> void:
		_play_menu_foley(&"button_click")
		current_wizard_step = STEP_HISTORY if id == "history" else STEP_RULES
		_rebuild_advanced_body(id))
	w.close_requested.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		set_advanced_world_rules_open(false))
	# The rule and history panels bring their own minimum sizes; the scroll keeps the window at its size.
	var scroll := ScrollContainer.new()
	scroll.name = "AdvancedScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	w.content().add_child(scroll)
	_advanced_body = VBoxContainer.new()
	_advanced_body.name = "AdvancedBody"
	_advanced_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_advanced_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_advanced_body)


func _set_advanced_visible(open_now: bool) -> void:
	advanced_world_rules_open = open_now
	if _advanced_view != null and is_instance_valid(_advanced_view):
		_advanced_view.visible = open_now
	# One window at a time: the Advanced window stands in for the New Journey window while it is open.
	if _new_game_view != null and is_instance_valid(_new_game_view):
		_new_game_view.visible = (current_screen == SCREEN_NEW_GAME) and not open_now
	if not open_now:
		_clear_advanced_body()


func _clear_advanced_body() -> void:
	if _advanced_body != null and is_instance_valid(_advanced_body):
		for c in _advanced_body.get_children():
			_advanced_body.remove_child(c)
			c.queue_free()
	schema_ui_handle.clear()
	watch_ui_handle.clear()


func _open_advanced(tab_id: String) -> void:
	if _advanced_view == null:
		return
	if current_screen != SCREEN_NEW_GAME:
		if not (current_wizard_step in [STEP_RULES, STEP_HISTORY]):
			current_wizard_step = STEP_HISTORY if tab_id == "history" else STEP_RULES
		show_screen(SCREEN_NEW_GAME)
		return
	_set_advanced_visible(true)
	(_advanced_view as UiWindowT).select_tab(tab_id, false)
	_rebuild_advanced_body(tab_id)


func _rebuild_advanced_body(tab_id: String) -> void:
	_clear_advanced_body()
	if tab_id == "history":
		var needs_boot := (not M6WatchMode._is_live_chronicle(watch_mode.ch)
			or _slot_already_joined_in_watch()
			or watch_mode.active_preset_id != schema_config.active_preset_id
			or watch_mode.active_seed != schema_config.active_seed
			or _grown_for_war != _wants_war() or JourneyKnobsT.watch_world_stale(watch_mode, schema_config))
		if needs_boot:
			spawn_picker.reset_slots()
			var booted := _grow_prologue()
			if not bool(booted.get("ok", false)):
				_advanced_body.add_child(_label(ScreenWords.w("menu.the_realms_history_could_not_be", {"error": String(booted.get("error", ""))}), &"", true))
				return
		watch_ui_handle = watch_mode.build_watch_ui(_advanced_body, {}, {
			"map_size_px": 300,
			"max_cards": 4,
			"on_jump_in": func() -> void: set_wizard_step(STEP_ORIGIN),
		})
	else:
		_advanced_body.add_child(_forecast_line())
		var ahead := _advanced_body.get_child(0) as JourneyForecast
		ahead.advice = false                    # this page's own panel tells the clashes, each time the rules are weighed anew
		ahead.reckoned.connect(func(ok: bool, report: String) -> void:
			if schema_ui_handle.has("forecast_hits_vb"):
				schema_config.display_forecast_in_ui(schema_ui_handle, schema_config.weighed(ok, report)))
		schema_ui_handle = schema_config.build_ui(_advanced_body, {
			"default_tier": "basic",
			"compact": false,
			"hide_presets": true,
			"text_scale": _effective_text_scale(),
			"run_initial_forecast": true,
		})


# ------------------------------------------------------------------------------
# Load Journey
# ------------------------------------------------------------------------------

func _build_load_view() -> void:
	var w := _make_window("LoadGameWindow", "LoadGameView", ScreenWords.w("menu.load_journey"), "", WINDOW_LOAD)
	_load_view = w
	w.close_requested.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		show_screen(SCREEN_TITLE))
	_load_list_vb = _scroll_column(w.content(), 8)
	_load_list_vb.name = "SaveCards"

	var foot := w.footer_row
	foot.visible = true
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(spacer)
	_load_btn_go = Button.new()
	_load_btn_go.name = "LoadSelectedButton"
	_load_btn_go.text = ScreenWords.w("menu.load")
	_load_btn_go.theme_type_variation = &"PrimaryButton"
	_load_btn_go.custom_minimum_size = Vector2(180, 0)
	_load_btn_go.pressed.connect(func() -> void:
		if _load_selected_path != "":
			_play_menu_foley(&"button_click")
			trigger_load_save(_load_selected_path))
	foot.add_child(_load_btn_go)


static func _format_saved_when(mtime: int) -> String:
	if mtime <= 0:
		return ""
	const MONTHS: Array[String] = ["menu.jan", "menu.feb", "menu.mar", "menu.apr", "menu.may", "menu.jun", "menu.jul", "menu.aug", "menu.sep", "menu.oct", "menu.nov", "menu.dec"]
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	var d := Time.get_datetime_dict_from_unix_time(mtime + bias * 60)
	return "%d %s %d, %02d:%02d" % [int(d["day"]), ScreenWords.w(MONTHS[clampi(int(d["month"]) - 1, 0, 11)]), int(d["year"]), int(d["hour"]), int(d["minute"])]


static func _save_kind_words(kind: String) -> String:
	match kind.to_lower():
		"auto", "autosave":
			return ScreenWords.w("settings.autosave")
		"quick", "quicksave":
			return ScreenWords.w("menu.quicksave")
		"manual":
			return ScreenWords.w("menu.saved_by_hand")
	return kind.replace("_", " ").capitalize()


func _rebuild_load_list_ui() -> void:
	if _load_list_vb == null or not is_instance_valid(_load_list_vb):
		return
	for c in _load_list_vb.get_children():
		_load_list_vb.remove_child(c)
		c.queue_free()
	_load_card_buttons.clear()

	var valid_n := 0
	for e: Dictionary in discovered_saves:
		if bool(e.get("ok", false)):
			valid_n += 1
	var bad_n := discovered_saves.size() - valid_n
	var sub := ScreenWords.w("menu.no_saved_journeys_yet")
	if valid_n > 0:
		sub = ScreenWords.w("menu.saved_journey_newest_first", {"valid_n": int(valid_n), "valid_n2": "" if valid_n == 1 else "s"})
	if bad_n > 0:
		sub += ScreenWords.w("menu.could_not_be_read", {"voicewords": VoiceWords.count(bad_n, "file")})
	if _load_view != null:
		(_load_view as UiWindowT).set_title(ScreenWords.w("menu.load_journey"), sub)

	var still_there := false
	var first_valid := ""
	for e: Dictionary in discovered_saves:
		if bool(e.get("ok", false)):
			if first_valid == "":
				first_valid = String(e.get("path", ""))
			if String(e.get("path", "")) == _load_selected_path:
				still_there = true
	if not still_there:
		_load_selected_path = first_valid

	if _load_btn_go != null and is_instance_valid(_load_btn_go):
		_load_btn_go.visible = valid_n > 0
	if discovered_saves.is_empty():
		# An empty shelf is a page of its own: a few words and the way forward, not a blank window and a dead button.
		var empty := VBoxContainer.new()
		empty.name = "LoadEmptyState"
		empty.alignment = BoxContainer.ALIGNMENT_CENTER
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.custom_minimum_size = Vector2(0, 420)
		empty.add_theme_constant_override(&"separation", 14)
		_load_list_vb.add_child(empty)
		var head := _label(ScreenWords.w("menu.no_journeys_on_the_shelf_yet"), &"SectionLabel")
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(head)
		var qs: PackedStringArray = (load("res://ui/kit/ui_keycap.gd") as GDScript).action_caps(&"quick_save")
		var qs_words := (ScreenWords.w("menu.and_keeps_a_quick_save_whenever", {"qs": qs[0]})) if not qs.is_empty() and not qs[0].begins_with("@") else ScreenWords.w("menu.and_a_quick_save_keeps_your")
		var body := _label(ScreenWords.w("menu.every_journey_you_begin_is_kept", {"qs_words": qs_words}), &"", true)
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.custom_minimum_size = Vector2(520, 0)
		body.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		empty.add_child(body)
		var begin := Button.new()
		begin.name = "LoadEmptyBeginButton"
		begin.text = ScreenWords.w("menu.begin_a_new_journey")
		begin.theme_type_variation = &"PrimaryButton"
		begin.custom_minimum_size = Vector2(300, 0)
		begin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		begin.pressed.connect(func() -> void:
			_play_menu_foley(&"button_click")
			start_new_game_flow(1))
		empty.add_child(begin)

	for e: Dictionary in discovered_saves:
		var ok := bool(e.get("ok", false))
		var path := String(e.get("path", ""))
		var card := PanelContainer.new()
		card.name = "SaveCard"
		card.theme_type_variation = &"CardPanel"
		_load_list_vb.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 2)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cvb)
		var title_s := place_line(String(e.get("label", "")))
		if title_s == "":
			title_s = String(e.get("filename", ScreenWords.w("menu.journey"))).get_basename()
		if not ok:
			title_s = ScreenWords.w("menu.unreadable_file", {"filename": String(e.get("filename", "")).get_basename()})
		var t_lbl := _label(title_s, &"HeadingLabel")
		t_lbl.clip_text = true
		t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cvb.add_child(t_lbl)
		if ok:
			var bits: Array[String] = [MenuFormat.format_calendar_tick(int(e.get("tick", 0))), _save_kind_words(String(e.get("save_kind", "manual")))]
			var players := int(e.get("player_slot_count", 0))
			if players > 1:
				bits.append(ScreenWords.w("menu.players", {"players": players}))
			if bool(e.get("ironman", false)):
				bits.append(ScreenWords.w("menu.ironman"))
			cvb.add_child(_label(" · ".join(bits), &"", true, _fs(16, Metrics.FLOOR_BODY)))
			var when := _format_saved_when(int(e.get("mtime", 0)))
			if when != "":
				cvb.add_child(_label(ScreenWords.w("menu.saved", {"when": when}), &"SubtitleLabel"))
			if bool(e.get("recovered", false)):
				cvb.add_child(_label(ScreenWords.w(SAVE_FELL_BACK), &"", true, _fs(16, Metrics.FLOOR_BODY)))
			var pick := _card_toggle(path == _load_selected_path, title_s)
			pick.name = "Choose"
			pick.pressed.connect(func() -> void:
				_play_menu_foley(&"button_click")
				_select_load_card(path))
			card.add_child(pick)
			_load_card_buttons[path] = {"button": pick, "card": card}
		else:
			card.modulate = Color(0.66, 0.64, 0.62, 1)
			cvb.add_child(_label(ScreenWords.w("menu.this_file_could_not_be_read_and"), &"", true, _fs(16, Metrics.FLOOR_BODY)))
	_select_load_card(_load_selected_path)


func _select_load_card(path: String) -> void:
	_load_selected_path = path
	for p_k in _load_card_buttons.keys():
		var rec: Dictionary = _load_card_buttons[p_k]
		var b: Button = rec.get("button", null)
		var card: Control = rec.get("card", null)
		var sel := (String(p_k) == path)
		if b != null and is_instance_valid(b):
			b.set_pressed_no_signal(sel)
		_mark_card(card, sel)
	if _load_btn_go != null and is_instance_valid(_load_btn_go):
		_load_btn_go.disabled = (path == "")


# ------------------------------------------------------------------------------
# Co-op lobby (who is here, who is ready; lockstep and hashes are developer details)
# ------------------------------------------------------------------------------

func _build_coop_view() -> void:
	var w := _make_window("CoopLobbyWindow", "CoopLobbyView", ScreenWords.w("menu.co_op"), ScreenWords.w("menu.share_a_journey_with_a_friend"), WINDOW_COOP)
	_coop_view = w
	_coop_back_btn = w.close_button
	_coop_back_btn.name = "CoopBackButton"
	w.close_requested.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		show_screen(SCREEN_TITLE))
	var vb := _scroll_column(w.content(), 10)

	_coop_status_lbl = _label(ScreenWords.w("menu.setting_up_the_lobby"), &"", true)
	_coop_status_lbl.name = "CoopStatusLabel"
	vb.add_child(_coop_status_lbl)

	# There is no road between two machines yet (net/ has a loopback transport only), so the player's page says that and
	# nothing else; the invite, the roster and the second traveller belong to the developer's lockstep check below.
	var lobby := VBoxContainer.new()
	lobby.name = "CoopLobbyParts"
	lobby.add_theme_constant_override(&"separation", 10)
	vb.add_child(lobby)
	_coop_lobby_parts = lobby
	vb = lobby

	var invite_row := HBoxContainer.new()
	invite_row.add_theme_constant_override(&"separation", 12)
	vb.add_child(invite_row)
	invite_row.add_child(_label(ScreenWords.w("menu.invite_code"), &"SectionLabel"))
	var code_panel := PanelContainer.new()
	code_panel.theme_type_variation = &"InnerRecessPanel"
	invite_row.add_child(code_panel)
	_coop_invite_lbl = _label("", &"HeadingLabel")
	_coop_invite_lbl.name = "CoopInviteCode"
	code_panel.add_child(_coop_invite_lbl)
	var invite_hint := _label(ScreenWords.w("menu.give_this_code_to_a_friend_so"), &"SubtitleLabel", true)
	invite_row.add_child(invite_hint)

	vb.add_child(_label(ScreenWords.w("menu.travellers"), &"SectionLabel"))
	_coop_roster_vb = VBoxContainer.new()
	_coop_roster_vb.name = "CoopRoster"
	_coop_roster_vb.add_theme_constant_override(&"separation", 8)
	vb.add_child(_coop_roster_vb)

	_coop_ready_btn = Button.new()
	_coop_ready_btn.name = "CoopReadyButton"
	_coop_ready_btn.text = ScreenWords.w("menu.im_ready")
	_coop_ready_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_coop_ready_btn.custom_minimum_size = Vector2(220, 0)
	_coop_ready_btn.pressed.connect(func() -> void:
		if coop_host != null:
			_play_menu_foley(&"button_click")
			coop_host.set_ready(not bool(_coop_ready_btn.get_meta(&"ready", false)))
			_refresh_coop_lobby_hud())
	vb.add_child(_coop_ready_btn)

	# Developer details: only shown when the lobby is opened from Realm Tools.
	_coop_dev_box = VBoxContainer.new()
	_coop_dev_box.name = "CoopDevDetails"
	_coop_dev_box.visible = false
	_coop_dev_box.add_theme_constant_override(&"separation", 8)
	vb.add_child(_coop_dev_box)
	_coop_dev_box.add_child(HSeparator.new())
	_coop_dev_box.add_child(_label(ScreenWords.w("menu.developer_details"), &"SectionLabel"))
	_coop_dev_lbl = _label("", &"SubtitleLabel", true)
	_coop_dev_lbl.name = "CoopDevLabel"
	_coop_dev_box.add_child(_coop_dev_lbl)
	_coop_tick_btn = Button.new()
	_coop_tick_btn.name = "CoopTickButton"
	_coop_tick_btn.text = ScreenWords.w("menu.advance_one_tick")
	_coop_tick_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_coop_tick_btn.pressed.connect(func() -> void: step_coop_lobby_tick(1))
	_coop_dev_box.add_child(_coop_tick_btn)

	coop_lobby_hud = CoopLobbyHud.new("neutral", _last_viewport_h, _effective_text_scale(), player_slot)
	coop_lobby_hud.name = "CoopLobbyHud"
	coop_lobby_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coop_lobby_hud.invite_requested.connect(func(code: String) -> void:
		if _coop_invite_lbl != null:
			_coop_invite_lbl.text = code
	)
	coop_lobby_hud.ready_toggled.connect(func(_slot: int, is_ready: bool) -> void:
		if coop_host != null:
			coop_host.set_ready(is_ready)
			_refresh_coop_lobby_hud()
	)
	coop_lobby_hud.resync_requested.connect(func(_slot: int) -> void:
		verify_coop_lobby_sync(true)
	)
	_coop_dev_box.add_child(coop_lobby_hud)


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

	var here := 0
	var ready_n := 0
	var my_ready := false
	if _coop_roster_vb != null and is_instance_valid(_coop_roster_vb):
		for c in _coop_roster_vb.get_children():
			_coop_roster_vb.remove_child(c)
			c.queue_free()
	for card_v in (tel.get("slots", []) as Array):
		if not (card_v is Dictionary):
			continue
		var sc: Dictionary = card_v
		if not bool(sc.get("occupied", sc.get("connected", false))):
			continue
		here += 1
		var is_ready := bool(sc.get("ready", false))
		if is_ready:
			ready_n += 1
		var is_host := bool(sc.get("is_host", false))
		if is_host:
			my_ready = is_ready
		if _coop_roster_vb == null or not is_instance_valid(_coop_roster_vb):
			continue
		var card := PanelContainer.new()
		card.name = "Traveller_%d" % here
		card.theme_type_variation = &"CardPanel"
		_coop_roster_vb.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		card.add_child(row)
		var who := VBoxContainer.new()
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.add_theme_constant_override(&"separation", 0)
		row.add_child(who)
		var nm := _label(String(sc.get("display_name", ScreenWords.w("new_game.traveller"))), &"", false, _fs(18, Metrics.FLOOR_BODY))
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		who.add_child(nm)
		var role: Array[String] = [ScreenWords.w("menu.host") if is_host else ScreenWords.w("menu.guest")]
		var culture := String(sc.get("culture", "")).strip_edges()
		if culture != "":
			role.append(culture.replace("_", " ").capitalize())
		if not bool(sc.get("connected", true)):
			role.append(ScreenWords.w("menu.connecting"))
		who.add_child(_label(" · ".join(role), &"SubtitleLabel"))
		var state := _label(ScreenWords.w("menu.ready") if is_ready else ScreenWords.w("menu.not_ready"), &"SectionLabel")
		state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		state.modulate = Color(1, 1, 1, 1) if is_ready else Color(1, 1, 1, 0.6)
		row.add_child(state)

	if _coop_status_lbl != null and is_instance_valid(_coop_status_lbl):
		var head := ScreenWords.w("menu.here_ready", {"voicewords": VoiceWords.count(here, "traveller"), "ready_n": int(ready_n)})
		_coop_status_lbl.text = "%s %s" % [head, ScreenWords.w("menu.everyone_is_in_step") if synced else ScreenWords.w("menu.catching_up_with_the_host")] if coop_dev_details_open \
			else UiPanelModel.shared_strings().tr_key("title.coop_not_yet")
	if _coop_lobby_parts != null and is_instance_valid(_coop_lobby_parts):
		_coop_lobby_parts.visible = coop_dev_details_open
	if _coop_invite_lbl != null and is_instance_valid(_coop_invite_lbl):
		_coop_invite_lbl.text = String(tel.get("invite_code", ""))
	if _coop_ready_btn != null and is_instance_valid(_coop_ready_btn):
		_coop_ready_btn.set_meta(&"ready", my_ready)
		_coop_ready_btn.text = ScreenWords.w("menu.not_ready_yet") if my_ready else ScreenWords.w("menu.im_ready")
		_coop_ready_btn.theme_type_variation = &"" if my_ready else &"PrimaryButton"
	if _coop_dev_box != null and is_instance_valid(_coop_dev_box):
		_coop_dev_box.visible = coop_dev_details_open
	if _coop_dev_lbl != null and is_instance_valid(_coop_dev_lbl):
		_coop_dev_lbl.text = ScreenWords.w("menu.lockstep_tick_host_and_peer", {"coop_host": int(coop_host.coop_tick()), "synced": ScreenWords.w("menu.in_sync") if synced else ScreenWords.w("menu.syncing"), "h_dig": h_dig.substr(0, 12) if parity else ScreenWords.w("menu.mismatch")})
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
	var bres := coop_host.boot_world(ScreenWords.w("menu.warden_aldric"), "imperial", 1)
	if not bool(bres.get("ok", false)):
		if _coop_status_lbl != null:
			_coop_status_lbl.text = ScreenWords.w("menu.co_op_demo_unavailable", {"error": String(bres.get("error", ScreenWords.w("menu.boot_failed")))})
		return {"ok": false, "error": String(bres.get("error", ScreenWords.w("menu.boot_failed")))}

	coop_peer = CoopSessionClient.new(1, coop_transport, _coop_scratch_dir, ScreenWords.w("menu.wayfarer_astrid"), "hearthfolk", 1)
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
# World Codex (developer surface, reached from Realm Tools)
# ------------------------------------------------------------------------------

func _build_codex_view() -> void:
	var w := _make_window("WorldCodexWindow", "WorldCodexView", ScreenWords.w("menu.world_codex"), "", WINDOW_CODEX)
	_codex_view = w
	_codex_back_btn = w.close_button
	_codex_back_btn.name = "CodexBackButton"
	w.close_requested.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		show_screen(SCREEN_TITLE))

	_codex_status_lbl = _label("", &"SubtitleLabel")
	_codex_status_lbl.name = "CodexStatusLabel"
	_codex_status_lbl.clip_text = true
	_codex_status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	w.content().add_child(_codex_status_lbl)

	_codex_host = Control.new()
	_codex_host.name = "WorldCodexHost"
	_codex_host.clip_contents = true
	_codex_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	w.content().add_child(_codex_host)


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

	var eff_scale := clampf(_effective_text_scale(), 0.9, 1.30)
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
		_codex_status_lbl.text = codex_screen.pages_line()
		_codex_status_lbl.visible = false          # said beside the title; the book gets the room
		_codex_view.call(&"set_title", ScreenWords.w("menu.world_codex"), codex_screen.pages_line())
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
# Credits (CREDITS.md, typeset)
# ------------------------------------------------------------------------------

func _build_credits_view() -> void:
	var w := _make_window("CreditsWindow", "CreditsView", ScreenWords.w("menu.credits"), ScreenWords.w("menu.the_people_and_works_behind_2"), WINDOW_CREDITS)
	_credits_view = w
	w.close_requested.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		show_screen(SCREEN_TITLE))
	_credits_list_vb = _scroll_column(w.content(), 8)
	_credits_list_vb.name = "CreditsColumn"


## Markdown inline marks to plain words: bold/italic/code marks dropped, links keep their text, bare URLs go.
static func _credits_plain(s: String) -> String:
	var out := s
	var link := RegEx.new()
	link.compile("\\[([^\\]]*)\\]\\([^)]*\\)")
	out = link.sub(out, "$1", true)
	var url := RegEx.new()
	url.compile("<?https?://[^\\s>)]+>?")
	out = url.sub(out, "", true)
	out = out.replace("**", "").replace("__", "").replace("`", "")
	# Repository references are for the people who keep the game, not the people who play it:
	# "(game/shaders/)", "(docs/GAME_PLAN.md §8 row 1)", "(reference/game/)" go; the words around them stay.
	var repo := RegEx.new()
	repo.compile("\\s*\\((?:[^()]*?(?:[A-Za-z_]+/|\\.md\\b|\\.gd\\b))[^()]*\\)")
	out = repo.sub(out, "", true)
	var repo_in := RegEx.new()
	repo_in.compile("\\s+in\\s+[A-Za-z_]+/(?=\\s*:)")
	out = repo_in.sub(out, "", true)
	var em := RegEx.new()
	em.compile("(^|[\\s(])[*_]([^*_]+)[*_]")
	out = em.sub(out, "$1$2", true)
	var sp := RegEx.new()
	sp.compile("\\s{2,}")
	out = sp.sub(out, " ", true)
	out = out.replace("( )", "").replace("()", "")
	return out.strip_edges()


## CREDITS.md as blocks: {kind: h1|h2|h3|rule|para|bullet|row, text, depth, cells}.
static func parse_credits_markdown(md: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var para := ""
	var table_head: PackedStringArray = PackedStringArray()
	var in_table := false
	for raw_line: String in md.replace("\r", "").split("\n"):
		var line := raw_line.strip_edges()
		var is_table := line.begins_with("|")
		if not is_table:
			in_table = false
		if (line == "" or line.begins_with("#") or line == "---" or is_table or line.begins_with("- ") or line.begins_with("* ")) and para != "":
			out.append({"kind": "para", "text": _credits_plain(para)})
			para = ""
		if line == "":
			continue
		if line.begins_with("### "):
			out.append({"kind": "h3", "text": _credits_plain(line.substr(4))})
		elif line.begins_with("## "):
			out.append({"kind": "h2", "text": _credits_plain(line.substr(3))})
		elif line.begins_with("# "):
			out.append({"kind": "h1", "text": _credits_plain(line.substr(2))})
		elif line == "---" or line == "***":
			out.append({"kind": "rule"})
		elif is_table:
			var cells := PackedStringArray()
			for cell: String in line.trim_prefix("|").trim_suffix("|").split("|"):
				cells.append(_credits_plain(cell))
			var is_rule := true
			for cell: String in cells:
				if cell.replace("-", "").replace(":", "").strip_edges() != "":
					is_rule = false
			if is_rule:
				continue
			if not in_table:
				in_table = true
				table_head = cells
				continue
			out.append({"kind": "row", "cells": cells, "head": table_head})
		elif line.begins_with("- ") or line.begins_with("* "):
			var indent := raw_line.length() - raw_line.lstrip(" \t").length()
			out.append({"kind": "bullet", "text": _credits_plain(line.substr(2)), "depth": 1 if indent >= 2 else 0})
		else:
			para = line if para == "" else para + " " + line
	if para != "":
		out.append({"kind": "para", "text": _credits_plain(para)})
	return out


## "1. Original REALM Author (First Credit — Owner Decision 1)" -> "Original REALM Author".
static func _credits_heading(text: String) -> String:
	var t := text.strip_edges()
	var dot := t.find(". ")
	if dot > 0 and dot <= 3 and t.substr(0, dot).is_valid_int():
		t = t.substr(dot + 2)
	var paren := t.rfind(" (")
	if paren > 0 and t.ends_with(")") and (t.find("Decision", paren) >= 0 or t.find("docs/", paren) >= 0):
		t = t.substr(0, paren)
	return t.strip_edges()


func _refresh_credits_view() -> void:
	var md := load_credits_markdown()
	if _credits_list_vb == null or not is_instance_valid(_credits_list_vb):
		return
	for c in _credits_list_vb.get_children():
		_credits_list_vb.remove_child(c)
		c.queue_free()
	if md.strip_edges() == "":
		_credits_list_vb.add_child(_label(ScreenWords.w("menu.the_credits_file_is_missing"), &"", true))
		return
	var body_px := _fs(17, Metrics.FLOOR_BODY)
	var first_h1 := true
	var seen_h2 := false
	for blk: Dictionary in parse_credits_markdown(md):
		var kind := String(blk.get("kind", ""))
		# The ledger opens with a note to its maintainers (which plan rows it satisfies); the player's credits
		# start at the first heading.
		if not seen_h2 and kind in ["para", "rule", "bullet"]:
			continue
		if String(blk.get("text", "")).begins_with("Status:"):     # a note to the maintainers, not a credit
			continue
		match kind:
			"h1":
				if first_h1:
					# The document's own title is the window's title already.
					first_h1 = false
				else:
					_credits_list_vb.add_child(_label(String(blk.get("text", "")), &"TitleLabel", true))
			"h2":
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(0, 8)
				_credits_list_vb.add_child(gap)
				seen_h2 = true
				_credits_list_vb.add_child(_label(_credits_heading(String(blk.get("text", ""))), &"HeadingLabel", true))
				var rule := Panel.new()
				rule.custom_minimum_size = Vector2(0, 14)
				rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
				rule.add_theme_stylebox_override(&"panel", Art.slice("menu_gilt/rod"))
				_credits_list_vb.add_child(rule)
			"h3":
				_credits_list_vb.add_child(_label(String(blk.get("text", "")), &"SectionLabel", true))
			"rule":
				_credits_list_vb.add_child(HSeparator.new())
			"para":
				_credits_list_vb.add_child(_label(String(blk.get("text", "")), &"", true, body_px))
			"bullet":
				var row := HBoxContainer.new()
				row.add_theme_constant_override(&"separation", 8)
				_credits_list_vb.add_child(row)
				var dot := _label("•", &"", false, body_px)
				dot.custom_minimum_size = Vector2(22 + 22 * int(blk.get("depth", 0)), 0)
				dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				row.add_child(dot)
				row.add_child(_label(String(blk.get("text", "")), &"", true, body_px))
			"row":
				var cells: PackedStringArray = blk.get("cells", PackedStringArray())
				var head: PackedStringArray = blk.get("head", PackedStringArray())
				if cells.is_empty():
					continue
				var card := PanelContainer.new()
				card.theme_type_variation = &"InnerRecessPanel"
				_credits_list_vb.add_child(card)
				var cvb := VBoxContainer.new()
				cvb.add_theme_constant_override(&"separation", 0)
				card.add_child(cvb)
				cvb.add_child(_label(cells[0], &"", true, _fs(18, Metrics.FLOOR_BODY)))
				var rest: Array[String] = []
				for i in range(1, cells.size()):
					var cell := cells[i].strip_edges()
					if cell == "":
						continue
					var hname := head[i].strip_edges() if i < head.size() else ""
					rest.append(("%s: %s" % [hname, cell]) if hname != "" else cell)
				if not rest.is_empty():
					cvb.add_child(_label(" · ".join(rest), &"SubtitleLabel", true))
