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
const L10nRuntimeBridgeT := preload("res://ui/l10n_runtime_bridge.gd")

const SCREEN_TITLE := "title"
const SCREEN_NEW_GAME := "new_game"
const SCREEN_LOAD_GAME := "load_game"
const SCREEN_COOP := "coop"
const SCREEN_CODEX := "codex"
const SCREEN_SETTINGS := "settings"
const SCREEN_CREDITS := "credits"

const WIZARD_STEPS: Array[String] = ["theme", "preset", "customise", "watch", "spawn"]
const WIZARD_LABELS: Dictionary = {
	"theme": "1. Theme",
	"preset": "2. Preset",
	"customise": "3. Customise",
	"watch": "4. Watch & Jump",
	"spawn": "5. Spawn Picker",
}

const SETTINGS_TABS: Array[Dictionary] = [
	{"id": "audio", "label": "Audio", "groups": ["audio"]},
	{"id": "controls", "label": "Controls", "groups": ["input", "camera"]},
	{"id": "display", "label": "Display", "groups": ["display"]},
	{"id": "accessibility", "label": "Accessibility", "groups": ["accessibility"]},
	{"id": "gameplay", "label": "Gameplay", "groups": ["gameplay", "save"]},
]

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
var current_wizard_step: int = 0
var current_settings_tab: String = "audio"

var discovered_saves: Array[Dictionary] = []
var latest_valid_save: Dictionary = {}
var credits_text_loaded: String = ""
var credits_source_path: String = ""

var settings_widget_registry: Dictionary = {}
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
var _root_margin: MarginContainer = null
var _screen_host: Control = null

var _title_view: Control = null
var _title_hbox: HBoxContainer = null
var _nav_wrap: VBoxContainer = null
var _nav_vb: VBoxContainer = null
var _card_wrap: VBoxContainer = null
var _wordmark_lbl: Label = null
var _title_subtitle_lbl: Label = null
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
var _title_card_eyebrow: Label = null
var _title_card_title: Label = null
var _title_card_pitch: Label = null
var _title_card_stats: Label = null
var _title_card_latest: Label = null
var _title_footer_lbl: Label = null

var _new_game_view: PanelContainer = null
var _wizard_step_btns: Array[Button] = []
var _wizard_body: Control = null
var _wizard_back_btn: Button = null
var _wizard_next_btn: Button = null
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
	teardown_coop_lobby_session()
	teardown_codex_view()
	teardown_l10n_bridge()
	sound_bank = null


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

	# 2. Build live UiSkin themes ("neutral" for menu chrome + active theme skin for world preview card)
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
	if _root_margin == null or _nav_wrap == null or _card_wrap == null:
		return
	var w := size.x
	var h := size.y
	var compact := (w > 1.0 and w < 1060.0)
	var tight_y := (h > 1.0 and h <= 760.0)
	var is_pseudo := (get_active_locale() == L10nRuntimeBridgeT.PSEUDO_LOCALE)
	var mx := 16 if compact else 42
	var my := 14 if (compact or tight_y) else 32
	_root_margin.add_theme_constant_override(&"margin_left", mx)
	_root_margin.add_theme_constant_override(&"margin_right", mx)
	_root_margin.add_theme_constant_override(&"margin_top", my)
	_root_margin.add_theme_constant_override(&"margin_bottom", my)
	if _title_hbox != null:
		_title_hbox.add_theme_constant_override(&"separation", 14 if compact else 32)
	if _nav_vb != null:
		_nav_vb.add_theme_constant_override(&"separation", 5 if (compact or tight_y) else 8)
	var nav_w := 356 if compact else (468 if is_pseudo else 440)
	var card_w := 368 if compact else (476 if is_pseudo else 440)
	_nav_wrap.custom_minimum_size = Vector2(nav_w, 0)
	_card_wrap.custom_minimum_size = Vector2(card_w, 0)
	if _wordmark_lbl != null:
		var wm_sz := 30 if is_pseudo else (36 if (compact or tight_y) else 46)
		if compact and is_pseudo:
			wm_sz = 26
		_wordmark_lbl.add_theme_font_size_override(&"font_size", wm_sz)
	var primary_btn_h := 34 if tight_y else 42
	var secondary_btn_h := 30 if tight_y else 36
	if _continue_btn != null:
		_continue_btn.custom_minimum_size = Vector2(0, primary_btn_h)
	if _new_game_btn != null:
		_new_game_btn.custom_minimum_size = Vector2(0, primary_btn_h)
	if _load_btn != null:
		_load_btn.custom_minimum_size = Vector2(0, 32 if tight_y else 38)
	for b_sec: Button in [_coop_btn, _codex_btn, _settings_btn, _credits_btn, _quit_btn]:
		if b_sec != null:
			b_sec.custom_minimum_size = Vector2(0, secondary_btn_h)
	if not is_pseudo and l10n_bridge == null:
		if _watch_quick_btn != null:
			_watch_quick_btn.text = "Watch History" if compact else "Watch History First"
		if _custom_quick_btn != null:
			_custom_quick_btn.text = "275 Rules" if compact else "275 World Rules"
	if _quick_valley_btn != null:
		_quick_valley_btn.text = "The Living Valley" if compact else "Enter The Living Valley"
	if _quick_hamlet_btn != null:
		_quick_hamlet_btn.text = "Belorgard" if compact else "Belorgard Hamlet"
	if _quick_inn_btn != null:
		_quick_inn_btn.text = "Sunken Flagon" if compact else "The Sunken Flagon"
	if _quick_dungeon_btn != null:
		_quick_dungeon_btn.text = "Sunken Vault" if compact else "Sunken Vault (Dungeon)"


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
	locale_changed.emit(player_slot, locale, rebound_count)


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
		var nav_panel := _title_view.get_node_or_null("NavPanel")
		if nav_panel is Control:
			(nav_panel as Control).theme = _neutral_theme
		var card_panel := _title_view.get_node_or_null("WorldPreviewCard")
		if card_panel is Control:
			(card_panel as Control).theme = _active_theme_ui if _active_theme_ui != null else _vellum_theme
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
		if current_screen == SCREEN_NEW_GAME and current_wizard_step > 0:
			set_wizard_step(current_wizard_step - 1)
			get_viewport().set_input_as_handled()
		elif current_screen != SCREEN_TITLE:
			show_screen(SCREEN_TITLE)
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------------------------
# Public Navigation & Flow API
# ------------------------------------------------------------------------------

func show_screen(screen_name: String) -> void:
	ensure_initialized()
	var prev_screen := current_screen
	if prev_screen == SCREEN_COOP and screen_name != SCREEN_COOP:
		teardown_coop_lobby_session()
	if prev_screen == SCREEN_CODEX and screen_name != SCREEN_CODEX:
		teardown_codex_view()
	current_screen = screen_name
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


func start_new_game_flow(step_idx: int = 0) -> void:
	ensure_initialized()
	if _slot_already_joined_in_watch():
		spawn_picker.reset_slots()
		watch_mode.ch = null
	current_wizard_step = clampi(step_idx, 0, WIZARD_STEPS.size() - 1)
	show_screen(SCREEN_NEW_GAME)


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
	for i in range(_wizard_step_btns.size()):
		var b: Button = _wizard_step_btns[i]
		b.button_pressed = (i == current_wizard_step)
	_wizard_back_btn.text = "Title" if current_wizard_step == 0 else "Previous"
	match current_wizard_step:
		0: _wizard_next_btn.text = "Choose Preset"
		1: _wizard_next_btn.text = "Customise Rules"
		2: _wizard_next_btn.text = "Watch & Jump"
		3: _wizard_next_btn.text = "Pick Spawn"
		4: _wizard_next_btn.text = "Enter World"
	_rebuild_wizard_step_body()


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

func select_settings_tab(tab_id: String) -> void:
	current_settings_tab = tab_id
	for tid in _settings_tab_btns.keys():
		(_settings_tab_btns[tid] as Button).button_pressed = (String(tid) == tab_id)
	for tid in _settings_group_sections.keys():
		(_settings_group_sections[tid] as Control).visible = (String(tid) == tab_id)


func apply_and_save_settings() -> Dictionary:
	ensure_initialized()
	var sres := prefs_store.save_slot(player_slot)
	var hres := {"ok": true}
	if is_host_caller:
		hres = prefs_store.save_host()
	input_binder.sync_from_client_prefs(player_slot, prefs_store)
	input_binder.save_slot(player_slot)
	_rebuild_themes()
	_refresh_settings_preview()
	var ok := bool(sres.get("ok", false)) and bool(hres.get("ok", false))
	if _settings_status_lbl != null:
		_settings_status_lbl.text = "Saved preferences for Slot %d (outside world saves)." % player_slot if ok else "Error saving preferences."
	return {"ok": ok, "slot_save": sres, "host_save": hres}


# ------------------------------------------------------------------------------
# Layout Construction
# ------------------------------------------------------------------------------

func _build_root_layout() -> void:
	for child in get_children():
		child.queue_free()

	if enable_backdrop:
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


func _build_title_view() -> void:
	var hb := HBoxContainer.new()
	hb.name = "TitleView"
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override(&"separation", 36)
	_screen_host.add_child(hb)
	_title_view = hb
	_title_hbox = hb

	# Left column: Neutral Realm Leather Navigation Panel
	var nav_wrap := VBoxContainer.new()
	nav_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav_wrap.custom_minimum_size = Vector2(440, 0)
	hb.add_child(nav_wrap)
	_nav_wrap = nav_wrap

	var nav := PanelContainer.new()
	nav.name = "NavPanel"
	nav.theme = _neutral_theme
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_wrap.add_child(nav)

	var nav_vb := VBoxContainer.new()
	nav_vb.add_theme_constant_override(&"separation", 8)
	nav_vb.rotation = 0.0
	nav.add_child(nav_vb)
	_nav_vb = nav_vb

	var eyebrow_row := HBoxContainer.new()
	eyebrow_row.name = "NavEyebrowRow"
	eyebrow_row.add_theme_constant_override(&"separation", 8)
	eyebrow_row.rotation = 0.0
	nav_vb.add_child(eyebrow_row)

	var eyebrow := Label.new()
	eyebrow.text = "REALMGDX · LIVING CHRONICLE"
	eyebrow.theme_type_variation = &"SectionLabel"
	eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	eyebrow.rotation = 0.0
	eyebrow_row.add_child(eyebrow)

	_locale_pill_sb_en = StyleBoxFlat.new()
	_locale_pill_sb_en.bg_color = Color.html("#1b1510")
	_locale_pill_sb_en.border_color = Color.html("#9e7a47")
	_locale_pill_sb_en.set_border_width_all(1)
	_locale_pill_sb_en.set_corner_radius_all(3)
	_locale_pill_sb_en.content_margin_left = 10.0
	_locale_pill_sb_en.content_margin_right = 10.0
	_locale_pill_sb_en.content_margin_top = 2.0
	_locale_pill_sb_en.content_margin_bottom = 2.0

	_locale_pill_sb_pseudo = StyleBoxFlat.new()
	_locale_pill_sb_pseudo.bg_color = Color.html("#2a2011")
	_locale_pill_sb_pseudo.border_color = Color.html("#f0ca70")
	_locale_pill_sb_pseudo.set_border_width_all(1)
	_locale_pill_sb_pseudo.set_corner_radius_all(3)
	_locale_pill_sb_pseudo.content_margin_left = 10.0
	_locale_pill_sb_pseudo.content_margin_right = 10.0
	_locale_pill_sb_pseudo.content_margin_top = 2.0
	_locale_pill_sb_pseudo.content_margin_bottom = 2.0

	var locale_pill_hover := StyleBoxFlat.new()
	locale_pill_hover.bg_color = Color.html("#2d2318")
	locale_pill_hover.border_color = Color.html("#d4b06a")
	locale_pill_hover.set_border_width_all(1)
	locale_pill_hover.set_corner_radius_all(3)
	locale_pill_hover.content_margin_left = 10.0
	locale_pill_hover.content_margin_right = 10.0
	locale_pill_hover.content_margin_top = 2.0
	locale_pill_hover.content_margin_bottom = 2.0

	_locale_toggle_btn = Button.new()
	_locale_toggle_btn.name = "LocaleToggleButton"
	_locale_toggle_btn.text = "EN"
	_locale_toggle_btn.tooltip_text = "Live-switch Main Menu UI language between English (EN) and +35% Pseudo-Stress (PSEUDO +35%) via L10nRuntimeBridge."
	_locale_toggle_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_locale_toggle_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_locale_toggle_btn.custom_minimum_size = Vector2(46, 24)
	_locale_toggle_btn.rotation = 0.0
	_locale_toggle_btn.add_theme_font_size_override(&"font_size", 12)
	_locale_toggle_btn.add_theme_color_override(&"font_color", Color.html("#ede6d6"))
	_locale_toggle_btn.add_theme_color_override(&"font_hover_color", Color.html("#f7e3a8"))
	_locale_toggle_btn.add_theme_stylebox_override(&"normal", _locale_pill_sb_en)
	_locale_toggle_btn.add_theme_stylebox_override(&"hover", locale_pill_hover)
	_locale_toggle_btn.add_theme_stylebox_override(&"pressed", _locale_pill_sb_pseudo)
	_locale_toggle_btn.add_theme_stylebox_override(&"focus", _locale_pill_sb_en)
	_locale_toggle_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		toggle_locale())
	eyebrow_row.add_child(_locale_toggle_btn)

	var title_lbl := Label.new()
	title_lbl.name = "WordmarkTitle"
	title_lbl.text = "REALM"
	title_lbl.theme_type_variation = &"TitleLabel"
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override(&"font_size", 46)
	title_lbl.rotation = 0.0
	nav_vb.add_child(title_lbl)
	_wordmark_lbl = title_lbl

	var sub_lbl := Label.new()
	sub_lbl.name = "TitleSubtitleLabel"
	sub_lbl.text = "A realm that remembers what happened in it."
	sub_lbl.theme_type_variation = &"SubtitleLabel"
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_lbl.add_theme_font_size_override(&"font_size", 15)
	sub_lbl.rotation = 0.0
	nav_vb.add_child(sub_lbl)
	_title_subtitle_lbl = sub_lbl

	nav_vb.add_child(HSeparator.new())

	_continue_btn = Button.new()
	_continue_btn.name = "ContinueButton"
	_continue_btn.text = "Continue"
	_continue_btn.tooltip_text = "Resume your latest validated .rlmsav chronicle save right where you left off."
	_continue_btn.theme_type_variation = &"PrimaryButton"
	_continue_btn.custom_minimum_size = Vector2(0, 42)
	_continue_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		trigger_continue())
	nav_vb.add_child(_continue_btn)

	_continue_sub_lbl = Label.new()
	_continue_sub_lbl.name = "ContinueSubLabel"
	_continue_sub_lbl.text = "No chronicle saved yet"
	_continue_sub_lbl.theme_type_variation = &"SubtitleLabel"
	_continue_sub_lbl.add_theme_font_size_override(&"font_size", 15)
	_continue_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nav_vb.add_child(_continue_sub_lbl)

	_new_game_btn = Button.new()
	_new_game_btn.name = "NewGameButton"
	_new_game_btn.text = "New Game"
	_new_game_btn.tooltip_text = "Forge a fresh living chronicle: choose Theme, World Preset, 275 Rules, Watch History & Spawn Origin."
	_new_game_btn.theme_type_variation = &"PrimaryButton"
	_new_game_btn.custom_minimum_size = Vector2(0, 42)
	_new_game_btn.rotation = 0.0
	_new_game_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		start_new_game_flow(0))
	nav_vb.add_child(_new_game_btn)

	_load_btn = Button.new()
	_load_btn.name = "LoadGameButton"
	_load_btn.text = "Load Game"
	_load_btn.tooltip_text = "Inspect and load any validated .rlmsav chronicle save (corrupt files are quarantined safely)."
	_load_btn.custom_minimum_size = Vector2(0, 38)
	_load_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		show_screen(SCREEN_LOAD_GAME))
	nav_vb.add_child(_load_btn)

	_coop_btn = Button.new()
	_coop_btn.name = "CoopButton"
	_coop_btn.text = "Co-op Lobby"
	_coop_btn.tooltip_text = "Open the deterministic 2-peer lockstep Co-op Lobby with live invite codes and SHA-256 parity sync."
	_coop_btn.custom_minimum_size = Vector2(0, 36)
	_coop_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		show_screen(SCREEN_COOP))
	nav_vb.add_child(_coop_btn)

	_codex_btn = Button.new()
	_codex_btn.name = "CodexButton"
	_codex_btn.text = "World Codex"
	_codex_btn.tooltip_text = "Browse the Illustrated World Codex: 132 structures, 37 biomes, wildlife & bestiary, heraldry shields, arcana & POIs."
	_codex_btn.custom_minimum_size = Vector2(0, 36)
	_codex_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"parchment_turn")
		show_screen(SCREEN_CODEX))
	nav_vb.add_child(_codex_btn)

	_settings_btn = Button.new()
	_settings_btn.name = "SettingsButton"
	_settings_btn.text = "Settings"
	_settings_btn.tooltip_text = "Configure 35 audio, display, accessibility (G-33) & gameplay prefs plus 79 remappable InputMap bindings."
	_settings_btn.custom_minimum_size = Vector2(0, 36)
	_settings_btn.rotation = 0.0
	_settings_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		show_screen(SCREEN_SETTINGS))
	nav_vb.add_child(_settings_btn)

	_credits_btn = Button.new()
	_credits_btn.name = "CreditsButton"
	_credits_btn.text = "Credits"
	_credits_btn.tooltip_text = "Read live RealmGDX credits, craft acknowledgements, and open licences."
	_credits_btn.custom_minimum_size = Vector2(0, 36)
	_credits_btn.rotation = 0.0
	_credits_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"parchment_turn")
		show_screen(SCREEN_CREDITS))
	nav_vb.add_child(_credits_btn)

	_quit_btn = Button.new()
	_quit_btn.name = "QuitButton"
	_quit_btn.text = "Quit"
	_quit_btn.tooltip_text = "Exit RealmGDX cleanly to desktop."
	_quit_btn.custom_minimum_size = Vector2(0, 36)
	_quit_btn.rotation = 0.0
	_quit_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_close")
		trigger_quit())
	nav_vb.add_child(_quit_btn)

	nav_vb.add_child(HSeparator.new())

	_title_footer_lbl = Label.new()
	_title_footer_lbl.theme_type_variation = &"SectionLabel"
	_title_footer_lbl.text = "SLOT %d · %d ACTIONS · %d PREFS" % [
		player_slot,
		input_binder.action_count(),
		prefs_store.pref_count(),
	]
	nav_vb.add_child(_title_footer_lbl)

	# Middle open breathing space to reveal the dusk voxel valley panorama
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(spacer)

	# Right column: Hearthfolk Vellum World Preview Card (matching docs/ui-mockups/mainmenu.html)
	var card_wrap := VBoxContainer.new()
	card_wrap.size_flags_vertical = Control.SIZE_SHRINK_END
	card_wrap.custom_minimum_size = Vector2(440, 0)
	hb.add_child(card_wrap)
	_card_wrap = card_wrap

	var card := PanelContainer.new()
	card.name = "WorldPreviewCard"
	card.theme = _active_theme_ui if _active_theme_ui != null else _vellum_theme
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_wrap.add_child(card)

	var card_vb := VBoxContainer.new()
	card_vb.add_theme_constant_override(&"separation", 10)
	card.add_child(card_vb)

	var c_eye := Label.new()
	c_eye.text = "BEGIN HERE · FEATURED WORLD PRESET"
	c_eye.theme_type_variation = &"SectionLabel"
	card_vb.add_child(c_eye)
	_title_card_eyebrow = c_eye

	_title_card_title = Label.new()
	_title_card_title.theme_type_variation = &"TitleLabel"
	_title_card_title.text = "Old Empire"
	card_vb.add_child(_title_card_title)

	_title_card_pitch = Label.new()
	_title_card_pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_vb.add_child(_title_card_pitch)

	card_vb.add_child(HSeparator.new())

	var recess := PanelContainer.new()
	recess.theme_type_variation = &"InnerRecessPanel"
	card_vb.add_child(recess)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 6)
	recess.add_child(r_vb)

	_title_card_stats = Label.new()
	_title_card_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_vb.add_child(_title_card_stats)

	_title_card_latest = Label.new()
	_title_card_latest.theme_type_variation = &"SubtitleLabel"
	_title_card_latest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_vb.add_child(_title_card_latest)

	var quick_row := HFlowContainer.new()
	quick_row.name = "QuickActionsRow"
	quick_row.add_theme_constant_override(&"h_separation", 8)
	quick_row.add_theme_constant_override(&"v_separation", 6)
	quick_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick_row.rotation = 0.0
	card_vb.add_child(quick_row)

	var watch_quick := Button.new()
	watch_quick.name = "WatchHistoryQuickButton"
	watch_quick.text = "Watch History First"
	watch_quick.tooltip_text = "Simulate years of living Chronicle history and jump into any settlement at the moment that sparks your curiosity."
	watch_quick.theme_type_variation = &"PrimaryButton"
	watch_quick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	watch_quick.add_theme_font_size_override(&"font_size", 14)
	watch_quick.rotation = 0.0
	watch_quick.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		start_new_game_flow(3))
	quick_row.add_child(watch_quick)
	_watch_quick_btn = watch_quick

	var custom_quick := Button.new()
	custom_quick.name = "CustomRulesQuickButton"
	custom_quick.text = "275 World Rules"
	custom_quick.tooltip_text = "Customise all 275 deterministic Chronicle schema knobs before founding your world."
	custom_quick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_quick.add_theme_font_size_override(&"font_size", 14)
	custom_quick.rotation = 0.0
	custom_quick.pressed.connect(func() -> void:
		_play_menu_foley(&"panel_open")
		start_new_game_flow(2))
	quick_row.add_child(custom_quick)
	_custom_quick_btn = custom_quick

	card_vb.add_child(HSeparator.new())

	var realms_eye := Label.new()
	realms_eye.text = "PLAYABLE REALMS · DIRECT ENTRY"
	realms_eye.theme_type_variation = &"SectionLabel"
	card_vb.add_child(realms_eye)

	_quick_valley_btn = Button.new()
	_quick_valley_btn.name = "QuickValleyButton"
	_quick_valley_btn.text = "Enter The Living Valley"
	_quick_valley_btn.tooltip_text = "Open-world playable valley: 4-season weather & almanac, 5 guild waystones, 10-screen hub, 850+ Codex, Chronicle & quick-save."
	_quick_valley_btn.theme_type_variation = &"PrimaryButton"
	_quick_valley_btn.custom_minimum_size = Vector2(0, 36)
	_quick_valley_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		launch_world_scene("valley"))
	card_vb.add_child(_quick_valley_btn)

	var realms_row := HBoxContainer.new()
	realms_row.add_theme_constant_override(&"separation", 8)
	card_vb.add_child(realms_row)

	_quick_hamlet_btn = Button.new()
	_quick_hamlet_btn.name = "QuickHamletButton"
	_quick_hamlet_btn.text = "Belorgard Hamlet"
	_quick_hamlet_btn.tooltip_text = "Explore a Chronicle-driven hillside hamlet with daily-routine villagers, hearths, market trade, and local rumours."
	_quick_hamlet_btn.custom_minimum_size = Vector2(0, 34)
	_quick_hamlet_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_hamlet_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		launch_world_scene("hamlet"))
	realms_row.add_child(_quick_hamlet_btn)

	_quick_inn_btn = Button.new()
	_quick_inn_btn.name = "QuickInnButton"
	_quick_inn_btn.text = "The Sunken Flagon"
	_quick_inn_btn.tooltip_text = "Hearthside opening slice: meet Marta Quillfeather over warm ale, learn village gossip, and experience the G-32 arrival."
	_quick_inn_btn.custom_minimum_size = Vector2(0, 34)
	_quick_inn_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_inn_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		launch_world_scene("inn"))
	realms_row.add_child(_quick_inn_btn)

	_quick_dungeon_btn = Button.new()
	_quick_dungeon_btn.name = "QuickDungeonButton"
	_quick_dungeon_btn.text = "Sunken Vault (Dungeon)"
	_quick_dungeon_btn.tooltip_text = "Torchlit subterranean voxel dungeon with hinged doors, vaulted crypt acoustics, and one-click Walk/Fly exploration."
	_quick_dungeon_btn.custom_minimum_size = Vector2(0, 34)
	_quick_dungeon_btn.pressed.connect(func() -> void:
		_play_menu_foley(&"button_click")
		launch_world_scene("dungeon"))
	card_vb.add_child(_quick_dungeon_btn)

	_bind_title_l10n_controls()
	_refresh_locale_toggle_chrome()
	_refresh_title_card()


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
	if has_valid:
		if l10n_bridge != null and _continue_sub_lbl != null:
			l10n_bridge.unbind_control(_continue_sub_lbl)
		var lbl := String(latest_valid_save.get("label", "Chronicle"))
		var date_s := MenuFormat.format_calendar_tick(int(latest_valid_save.get("tick", 0)))
		var kind_s := String(latest_valid_save.get("save_kind", "manual")).capitalize()
		_continue_sub_lbl.text = "%s · %s (%s)" % [lbl, date_s, kind_s]
	else:
		if l10n_bridge != null and _continue_sub_lbl != null:
			l10n_bridge.bind_plural(player_slot, _continue_sub_lbl, "menu.slot.count", 0)
		else:
			_continue_sub_lbl.text = "No saved chronicle found yet."

	if _load_btn != null:
		var n_all := discovered_saves.size()
		var suffix_s := (" (%d)" % n_all) if n_all > 0 else ""
		if l10n_bridge != null:
			l10n_bridge.bind_control(player_slot, _load_btn, "menu.load_game", {}, {"suffix": suffix_s})
		else:
			_load_btn.text = "Load Game (%d)" % n_all if n_all > 0 else "Load Game"


func _refresh_title_card() -> void:
	if _title_card_title == null:
		return
	var pd := schema_config.get_preset(schema_config.active_preset_id)
	var pack := theme_registry.get_pack(active_theme_id) if (theme_registry != null and theme_registry.has_pack(active_theme_id)) else {}
	var t_name := String(pack.get("name", active_theme_id.capitalize()))
	if _title_card_eyebrow != null:
		_title_card_eyebrow.text = "BEGIN HERE · FEATURED WORLD PRESET" if active_theme_id == "fantasy" else ("THEME: %s · FEATURED PRESET" % active_theme_id.to_upper())
	_title_card_title.text = String(pd.get("label", "Old Empire"))
	_title_card_pitch.text = String(pd.get("pitch", "Watch kingdoms rise and fall, then jump into any town and live inside the chronicle."))
	_title_card_stats.text = "%s · %d Presets · %d Schema Rules · Seed %d" % [
		t_name,
		schema_config.preset_order.size(),
		schema_config.knobs_ordered.size(),
		schema_config.active_seed,
	]
	if not latest_valid_save.is_empty():
		_title_card_latest.text = "Latest Chronicle: %s (Seed %d)" % [
			String(latest_valid_save.get("label", "")),
			int(latest_valid_save.get("world_seed", 0)),
		]
	else:
		_title_card_latest.text = "Watch decades unfold before choosing a settlement and origin."


# ------------------------------------------------------------------------------
# New Game Wizard View (Theme -> Preset -> Customise -> Watch & Jump -> Spawn)
# ------------------------------------------------------------------------------

func _build_new_game_view() -> void:
	_new_game_view = PanelContainer.new()
	_new_game_view.name = "NewGameView"
	_new_game_view.theme = _neutral_theme
	_new_game_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_new_game_view.visible = false
	_screen_host.add_child(_new_game_view)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 10)
	_new_game_view.add_child(vb)

	# Wizard header + step indicator bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 10)
	vb.add_child(top)

	var title := Label.new()
	title.text = "NEW CHRONICLE"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override(&"font_size", 24)
	top.add_child(title)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)

	_wizard_step_btns.clear()
	for i in range(WIZARD_STEPS.size()):
		var sk := WIZARD_STEPS[i]
		var sb := Button.new()
		sb.text = String(WIZARD_LABELS[sk])
		sb.toggle_mode = true
		sb.button_pressed = (i == 0)
		var idx := i
		sb.pressed.connect(func() -> void: set_wizard_step(idx))
		top.add_child(sb)
		_wizard_step_btns.append(sb)

	vb.add_child(HSeparator.new())

	# Dynamic wizard body host
	_wizard_body = VBoxContainer.new()
	_wizard_body.name = "WizardBody"
	_wizard_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wizard_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_wizard_body)

	vb.add_child(HSeparator.new())

	# Footer action bar
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 10)
	vb.add_child(foot)

	_wizard_back_btn = Button.new()
	_wizard_back_btn.text = "Title"
	_wizard_back_btn.custom_minimum_size = Vector2(120, 36)
	_wizard_back_btn.pressed.connect(func() -> void:
		if current_wizard_step == 0:
			show_screen(SCREEN_TITLE)
		else:
			set_wizard_step(current_wizard_step - 1)
	)
	foot.add_child(_wizard_back_btn)

	_wizard_status_lbl = Label.new()
	_wizard_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wizard_status_lbl.theme_type_variation = &"SubtitleLabel"
	foot.add_child(_wizard_status_lbl)

	var title_ret := Button.new()
	title_ret.text = "Main Menu"
	title_ret.custom_minimum_size = Vector2(110, 36)
	title_ret.pressed.connect(func() -> void: show_screen(SCREEN_TITLE))
	foot.add_child(title_ret)

	_wizard_next_btn = Button.new()
	_wizard_next_btn.name = "WizardNextButton"
	_wizard_next_btn.text = "Choose Preset"
	_wizard_next_btn.theme_type_variation = &"PrimaryButton"
	_wizard_next_btn.custom_minimum_size = Vector2(160, 36)
	_wizard_next_btn.pressed.connect(func() -> void:
		if current_wizard_step < WIZARD_STEPS.size() - 1:
			set_wizard_step(current_wizard_step + 1)
		else:
			var res := launch_new_world()
			if not bool(res.get("ok", false)):
				_wizard_status_lbl.text = "Could not enter world: %s" % String(res.get("error", ""))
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
	_wizard_status_lbl.text = "Active Theme: %s (%s) · %d themes registered" % [
		String(cur_pack.get("name", active_theme_id.capitalize())),
		active_theme_id,
		theme_ids.size(),
	]

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 12)
	vb.rotation = 0.0
	_wizard_body.add_child(vb)

	var intro := Label.new()
	intro.text = "Select a world theme. Every theme supplies its own live UiSkin, currency/exchange model, goods, polities, structures, and rituals on the unchanged core engine."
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
	_theme_preview_eyebrow.text = "LIVE THEME PREVIEW · SKIN '%s' · HASH %s" % [
		String(ui_skin_d.get("id", active_theme_id)),
		String(pack.get("registry_hash", "")).substr(0, 12),
	]
	_theme_preview_title.text = "%s (%s)" % [
		String(pack.get("name", active_theme_id.capitalize())),
		String(ui_skin_d.get("display_name", "Realm Skin")),
	]
	_theme_preview_desc.text = _theme_tagline_for_pack(pack)
	_add_swatch_strip(_theme_preview_swatches, _extract_theme_swatch_hexes(pack))
	_theme_preview_meta.text = "Exchange: %s (%s) · Staples: %s · Schema v%d (%d knobs, %d presets)" % [
		String(cur_d.get("mode", "coin")).capitalize(),
		String(cur_d.get("unit_plural", "coins")),
		", ".join(good_names),
		schema_config.schema_version,
		schema_config.knobs_ordered.size(),
		schema_config.preset_order.size(),
	]


func _build_wizard_preset_step() -> void:
	_wizard_status_lbl.text = "Preset: %s · Seed %d" % [schema_config.active_preset_id, schema_config.active_seed]
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 10)
	_wizard_body.add_child(vb)

	# Seed + Forecast toolbar
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override(&"separation", 10)
	vb.add_child(seed_row)

	var slbl := Label.new()
	slbl.text = "WORLD SEED"
	slbl.theme_type_variation = &"SectionLabel"
	seed_row.add_child(slbl)

	_seed_spin = SpinBox.new()
	_seed_spin.min_value = 1
	_seed_spin.max_value = 999999999
	_seed_spin.value = float(schema_config.active_seed)
	_seed_spin.custom_minimum_size = Vector2(150, 32)
	_seed_spin.value_changed.connect(func(v: float) -> void:
		schema_config.active_seed = maxi(1, int(round(v)))
		_update_preset_forecast_label()
	)
	seed_row.add_child(_seed_spin)

	var roll_btn := Button.new()
	roll_btn.text = "Next Seed"
	roll_btn.pressed.connect(func() -> void:
		_seed_roll_counter += 1
		var rolled := int(RealmRng.draw_u64(schema_config.active_seed, 0, RealmRng.STREAM_WG_BIOMES, _seed_roll_counter, 0) & 0x0FFFFFFF)
		if rolled <= 0:
			rolled = _seed_roll_counter + 7
		set_world_seed(rolled)
	)
	seed_row.add_child(roll_btn)

	var fc_btn := Button.new()
	fc_btn.text = "Check Forecast"
	fc_btn.pressed.connect(func() -> void: _update_preset_forecast_label(true))
	seed_row.add_child(fc_btn)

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
		cvb.add_child(pitch)

		var ovs: Dictionary = pd.get("overrides", {})
		var meta := Label.new()
		meta.theme_type_variation = &"SubtitleLabel"
		meta.add_theme_font_size_override(&"font_size", 13)
		meta.text = "%d preset overrides" % ovs.size()
		cvb.add_child(meta)

	# Live forecast readout strip
	var fc_box := PanelContainer.new()
	fc_box.theme_type_variation = &"InnerRecessPanel"
	vb.add_child(fc_box)
	_preset_forecast_lbl = Label.new()
	_preset_forecast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fc_box.add_child(_preset_forecast_lbl)
	_update_preset_forecast_label(true)


func _update_preset_forecast_label(run_live := false) -> void:
	if _preset_forecast_lbl == null or not is_instance_valid(_preset_forecast_lbl):
		return
	var fc := schema_config.run_forecast(schema_config.active_seed, 0) if run_live else schema_config.get_last_forecast()
	if fc.is_empty():
		fc = schema_config.run_forecast(schema_config.active_seed, 0)
	var st := String(fc.get("status", "pending")).to_upper()
	var der: Dictionary = fc.get("derived", {})
	var parts: Array[String] = ["Forecast: %s" % st]
	if der.has("$world.edge_km"):
		parts.append("Edge %s km" % String(der["$world.edge_km"]))
	if der.has("$settlements.expected"):
		parts.append("Est. %s settlements" % String(der["$settlements.expected"]))
	if der.has("$biomes.enabled_surface_count"):
		parts.append("%s biomes" % String(der["$biomes.enabled_surface_count"]))
	_preset_forecast_lbl.text = "  ·  ".join(parts)
	if _wizard_status_lbl != null:
		_wizard_status_lbl.text = "Preset: %s · Seed %d · %s" % [schema_config.active_preset_id, schema_config.active_seed, st]


func _build_wizard_customise_step() -> void:
	_wizard_status_lbl.text = "Customise %d knobs across %d groups (validated by GameSession + Chronicle)" % [
		schema_config.knobs_ordered.size(),
		schema_config.groups_ordered.size(),
	]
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
			err_lbl.text = "Chronicle world generation failed: %s" % String(booted.get("error", ""))
			_wizard_body.add_child(err_lbl)
			return
	_wizard_status_lbl.text = "Watch history unfold, switch map views, then Jump In at any year."
	watch_ui_handle = watch_mode.build_watch_ui(_wizard_body, {}, {
		"map_size_px": 300,
		"max_cards": 4,
		"on_jump_in": func() -> void: set_wizard_step(4),
	})


func _build_wizard_spawn_step() -> void:
	var prep := prepare_spawn_picker()
	if not bool(prep.get("ok", false)):
		var err_lbl := Label.new()
		err_lbl.text = "Spawn picker unavailable: %s" % String(prep.get("error", ""))
		_wizard_body.add_child(err_lbl)
		return
	var st := spawn_picker.get_slot_state(player_slot)
	var bg := spawn_picker.get_selected_background(player_slot)
	_wizard_status_lbl.text = "Slot %d @ %s — %s" % [
		player_slot,
		String(bg.get("settlement_name", "")),
		String(bg.get("title", "")),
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
	title.text = "LOAD CHRONICLE"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		_load_summary_lbl.text = "%d valid chronicle%s, %d quarantined · Directory: %s" % [
			valid_count,
			"" if valid_count == 1 else "s",
			corrupt_count,
			_effective_saves_root(),
		]

	if discovered_saves.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No .rlmsav chronicles found yet. Start a New Game to begin a chronicle."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
			meta_lbl.text = "%s · Theme %s · Seed %d · %s · %s · %d player slot%s" % [
				String(entry["world_id"]),
				String(entry.get("theme_id", "fantasy")).capitalize(),
				int(entry["world_seed"]),
				MenuFormat.format_calendar_tick(int(entry["tick"])),
				String(entry["save_kind"]).capitalize(),
				int(entry["player_slot_count"]),
				"" if int(entry["player_slot_count"]) == 1 else "s",
			]
		else:
			meta_lbl.text = "Quarantined (%s): %s" % [String(entry["code"]), String(entry["error"])]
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
	title.text = "CO-OP LOBBY · LIVE LOOPBACK LOCKSTEP"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override(&"font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.rotation = 0.0
	hdr.add_child(title)

	_coop_tick_btn = Button.new()
	_coop_tick_btn.name = "CoopTickButton"
	_coop_tick_btn.text = "Advance Lockstep Tick"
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
	_coop_status_lbl.text = "Ready to initialize live RLMNET/1 2-peer lockstep session."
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
			_coop_status_lbl.text = "Invite code ready: %s · RLMNET/1 Lockstep Host (Slot 0) + Peer (Slot 1)" % code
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
	_screen_host.add_child(_settings_view)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 10)
	_settings_view.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 10)
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "SETTINGS"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Slot Defaults"
	reset_btn.pressed.connect(func() -> void:
		prefs_store.reset_slot(player_slot)
		input_binder.reset_slot(player_slot)
		input_binder.sync_from_client_prefs(player_slot, prefs_store)
		_refresh_settings_widgets()
		_rebuild_themes()
		_settings_status_lbl.text = "Slot %d reset to defaults." % player_slot
	)
	hdr.add_child(reset_btn)

	var apply_btn := Button.new()
	apply_btn.name = "ApplySettingsButton"
	apply_btn.text = "Apply & Save"
	apply_btn.theme_type_variation = &"PrimaryButton"
	apply_btn.pressed.connect(func() -> void: apply_and_save_settings())
	hdr.add_child(apply_btn)

	var back_btn := Button.new()
	back_btn.text = "Back to Title"
	back_btn.pressed.connect(func() -> void: show_screen(SCREEN_TITLE))
	hdr.add_child(back_btn)

	# Category tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override(&"separation", 8)
	vb.add_child(tab_row)
	_settings_tab_btns.clear()
	for tdef: Dictionary in SETTINGS_TABS:
		var tid := String(tdef["id"])
		var tb := Button.new()
		tb.name = "SettingsTab_" + tid
		tb.text = String(tdef["label"])
		tb.toggle_mode = true
		tb.button_pressed = (tid == current_settings_tab)
		tb.pressed.connect(func() -> void: select_settings_tab(tid))
		tab_row.add_child(tb)
		_settings_tab_btns[tid] = tb

	vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_settings_content_vb = VBoxContainer.new()
	_settings_content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_content_vb.add_theme_constant_override(&"separation", 10)
	scroll.add_child(_settings_content_vb)

	settings_widget_registry.clear()
	_settings_group_sections.clear()
	for tdef: Dictionary in SETTINGS_TABS:
		var tid := String(tdef["id"])
		var sec := VBoxContainer.new()
		sec.name = "SettingsSection_" + tid
		sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sec.add_theme_constant_override(&"separation", 8)
		sec.visible = (tid == current_settings_tab)
		_settings_content_vb.add_child(sec)
		_settings_group_sections[tid] = sec

		for grp: String in (tdef["groups"] as Array):
			var pdefs := prefs_store.prefs_in_group(grp)
			if pdefs.is_empty():
				continue
			var g_hdr := Label.new()
			g_hdr.text = grp.to_upper()
			g_hdr.theme_type_variation = &"SectionLabel"
			sec.add_child(g_hdr)

			for pdef: Dictionary in pdefs:
				var key := String(pdef["key"])
				var row_entry := _create_pref_row(pdef)
				sec.add_child(row_entry["row"])
				settings_widget_registry[key] = row_entry

		if tid == "controls":
			_append_keybinds_summary_section(sec)
		elif tid == "accessibility":
			var prev_box := PanelContainer.new()
			prev_box.theme_type_variation = &"InnerRecessPanel"
			sec.add_child(prev_box)
			_settings_preview_lbl = Label.new()
			_settings_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			prev_box.add_child(_settings_preview_lbl)

	_settings_status_lbl = Label.new()
	_settings_status_lbl.theme_type_variation = &"SubtitleLabel"
	_settings_status_lbl.text = "Player Slot %d · %d preferences (%d per-player, %d host) · Saved outside world saves." % [
		player_slot,
		prefs_store.pref_count(),
		prefs_store.per_player_count(),
		prefs_store.host_count(),
	]
	vb.add_child(_settings_status_lbl)

	_refresh_settings_widgets()


func _create_pref_row(pdef: Dictionary) -> Dictionary:
	var key := String(pdef["key"])
	var ptype := String(pdef["type"])
	var scope := String(pdef.get("scope", "per_player"))
	var doc := String(pdef.get("doc", ""))
	var is_host_pref := (scope == "host")
	var editable := (not is_host_pref) or is_host_caller

	var panel := PanelContainer.new()
	panel.name = "PrefRow_" + key.replace(".", "_")
	panel.theme_type_variation = &"InnerRecessPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 12)
	panel.add_child(hb)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override(&"separation", 2)
	hb.add_child(left)

	var label_txt := key.replace(".", " · ").replace("_", " ").capitalize()
	if is_host_pref:
		label_txt += "  [HOST]"
	var k_lbl := Label.new()
	k_lbl.text = label_txt
	k_lbl.theme_type_variation = &"SectionLabel"
	left.add_child(k_lbl)

	var doc_lbl := Label.new()
	doc_lbl.text = doc
	doc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	doc_lbl.add_theme_font_size_override(&"font_size", 14)
	left.add_child(doc_lbl)

	var ctrl_box := HBoxContainer.new()
	ctrl_box.add_theme_constant_override(&"separation", 8)
	ctrl_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(ctrl_box)

	var controls := {}
	match ptype:
		"bool":
			var cb := CheckBox.new()
			cb.text = "Enabled"
			cb.disabled = not editable
			cb.toggled.connect(func(on: bool) -> void:
				var res := prefs_store.set_pref(player_slot, key, on, true, is_host_caller)
				if bool(res.get("ok", false)):
					prefs_changed.emit(player_slot, key, res["value"])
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
			var val_lbl := Label.new()
			val_lbl.custom_minimum_size = Vector2(56, 0)
			val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			sl.value_changed.connect(func(v: float) -> void:
				var res := prefs_store.set_pref(player_slot, key, v, true, is_host_caller)
				if bool(res.get("ok", false)):
					val_lbl.text = "%.2f" % float(res["value"])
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
			ob.custom_minimum_size = Vector2(170, 28)
			var opts: Array = pdef.get("values", pdef.get("options", []))
			for o in opts:
				ob.add_item(String(o))
			ob.item_selected.connect(func(idx: int) -> void:
				var chosen := ob.get_item_text(idx)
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
	hdr.text = "KEYBINDINGS (%d REGISTERED ACTIONS · 6 HOLD/TOGGLE)" % input_binder.action_count()
	hdr.theme_type_variation = &"SectionLabel"
	sec.add_child(hdr)

	var box := PanelContainer.new()
	box.theme_type_variation = &"InnerRecessPanel"
	sec.add_child(box)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 4)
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
		grid.add_child(a_lbl)

		var k_lbl := Label.new()
		k_lbl.text = input_binder.get_binding_display(player_slot, act)
		k_lbl.add_theme_font_size_override(&"font_size", 14)
		grid.add_child(k_lbl)

		var mode_s := "Toggle" if input_binder.is_toggle_mode(player_slot, act) else ("Hold" if (act in input_binder.toggleable_hold_actions) else "Press")
		var m_lbl := Label.new()
		m_lbl.text = mode_s
		m_lbl.theme_type_variation = &"SubtitleLabel"
		m_lbl.add_theme_font_size_override(&"font_size", 14)
		grid.add_child(m_lbl)


func _refresh_settings_widgets() -> void:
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
				(ctrls["value_label"] as Label).text = "%.2f" % float(val)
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
	var cb := String(cb_v) if cb_v != null else "off"
	var mr_v: Variant = prefs_store.get_pref(player_slot, "accessibility.motion_reduction")
	var mr := bool(mr_v) if mr_v != null else false
	var hb := prefs_store.effective_head_bob(player_slot) if prefs_store.has_pref("camera.head_bob") else 0.0
	_settings_preview_lbl.text = "Readability Preview (Text Scale %.2fx · Colour-Blind Cues: %s · Motion Reduction: %s · Effective Head Bob: %.2f): \"The hearth burns steady while the chronicle keeps count.\"" % [
		ts,
		cb.capitalize(),
		"On" if mr else "Off",
		hb,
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
	func _draw() -> void:
		var sz := size
		if sz.x <= 1.0 or sz.y <= 1.0:
			return
		var w := sz.x
		var h := sz.y

		# 1. Stepped twilight sky bands (voxel-friendly twilight palette matching mainmenu.html)
		var sky_bands: Array[Color] = [
			Color("#0d121d"),
			Color("#131a2a"),
			Color("#1b2336"),
			Color("#272b3e"),
			Color("#3a3240"),
			Color("#513b3c"),
			Color("#69493b"),
		]
		var horizon_y := h * 0.62
		var band_h := horizon_y / float(sky_bands.size())
		for i in range(sky_bands.size()):
			draw_rect(Rect2(0.0, float(i) * band_h, w, band_h + 2.0), sky_bands[i])

		# 2. Deterministic stars in upper twilight sky
		for si in range(44):
			var sx := float(MenuFormat.pick_index("menu:star:x:%d" % si, 1000)) / 1000.0 * w
			var sy := float(MenuFormat.pick_index("menu:star:y:%d" % si, 1000)) / 1000.0 * (horizon_y * 0.68)
			var s_sz := 2.0 if (si % 4 == 0) else 1.5
			var alpha := 0.55 if (si % 3 == 0) else 0.35
			draw_rect(Rect2(sx, sy, s_sz, s_sz), Color(0.95, 0.91, 0.80, alpha))

		# 3. Pale crescent moon (centered-high over valley)
		var moon_pos := Vector2(w * 0.64, h * 0.19)
		draw_circle(moon_pos, 22.0, Color("#efe2be"))
		draw_circle(moon_pos + Vector2(8.0, -4.0), 19.0, Color("#172031"))

		# 4. Stepped distant voxel mountain ridge
		var step_w := 28.0
		var cols := int(ceil(w / step_w)) + 1
		var far_col := Color("#1e2330")
		for ci in range(cols):
			var hh := 42.0 + float(MenuFormat.pick_index("menu:far:%d" % ci, 70))
			var x0 := float(ci) * step_w
			var y0 := horizon_y - hh
			draw_rect(Rect2(x0, y0, step_w + 1.0, h - y0), far_col)

		# 5. Midground forested valley hills
		var mid_col := Color("#18211f")
		for ci in range(cols):
			var valley_dip := 36.0 * (1.0 - absf((float(ci) / float(maxi(1, cols - 1))) * 2.0 - 1.0))
			var hh := 58.0 - valley_dip + float(MenuFormat.pick_index("menu:mid:%d" % ci, 34))
			var x0 := float(ci) * step_w
			var y0 := horizon_y + 22.0 - hh
			draw_rect(Rect2(x0, y0, step_w + 1.0, h - y0), mid_col)

		# 6. Warm voxel village & inn silhouette in valley floor (centered between nav and vellum card)
		var inn_x := w * 0.48
		var inn_y := horizon_y + 18.0
		draw_rect(Rect2(inn_x - 34.0, inn_y - 24.0, 68.0, 32.0), Color("#15110e"))
		# Pitched stepped voxel roof
		for r in range(6):
			var rw := 76.0 - float(r) * 10.0
			draw_rect(Rect2(inn_x - rw * 0.5, inn_y - 28.0 - float(r) * 4.0, rw, 5.0), Color("#261a14"))
		# Chimney + warm lit hearth windows
		draw_rect(Rect2(inn_x + 14.0, inn_y - 54.0, 8.0, 22.0), Color("#1a1512"))
		draw_rect(Rect2(inn_x - 20.0, inn_y - 14.0, 9.0, 10.0), Color("#f2b652"))
		draw_rect(Rect2(inn_x - 4.0, inn_y - 14.0, 9.0, 10.0), Color("#f7ca6e"))
		draw_rect(Rect2(inn_x + 12.0, inn_y - 14.0, 9.0, 10.0), Color("#e59d3c"))
		# Gentle chimney smoke voxels
		for sm in range(4):
			var smx := inn_x + 16.0 + float(sm) * 5.0
			var smy := inn_y - 62.0 - float(sm) * 10.0
			draw_rect(Rect2(smx, smy, 7.0 + float(sm) * 2.0, 6.0), Color(0.75, 0.72, 0.68, 0.22 - float(sm) * 0.04))

		# 7. Foreground dark pasture terrace
		draw_rect(Rect2(0.0, horizon_y + 38.0, w, h - (horizon_y + 38.0)), Color("#111612"))
		draw_rect(Rect2(0.0, horizon_y + 84.0, w, h - (horizon_y + 84.0)), Color("#0c100d"))

		# 8. Soft edge vignette for crisp card contrast
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.05, 0.04, 0.03, 0.22))
