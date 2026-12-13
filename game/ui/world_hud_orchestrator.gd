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

const CalendarHudT := preload("res://ui/calendar_hud.gd")
const NoticeToastBarT := preload("res://ui/notice_toast_bar.gd")
const OnboardingOverlayT := preload("res://ui/screens/onboarding_overlay.gd")
const PlayerScreensHostT := preload("res://ui/screens/player_screens_host.gd")
const DevConsoleT := preload("res://ui/dev_console.gd")
const AdaptiveMusicT := preload("res://polish/adaptive_music.gd")
const PhotoModeT := preload("res://polish/photo_mode.gd")
const AccessibilityVerifierT := preload("res://polish/accessibility_verifier.gd")
const MinSpecSignoffT := preload("res://polish/min_spec_signoff.gd")
const STEAMPUNK_PACK_PATH := "res://themes/steampunk/steampunk_pack.gd"

const DEV_CONSOLE_ACTION := &"dev_console"
const PHOTO_MODE_ACTION := &"debug_freecam_toggle"
const CLOSE_ACTIONS: Array[StringName] = [&"menu_back", &"ui_cancel"]

var player_slot: int = 0
var allow_dev_console: bool = true
var allow_photo_mode: bool = true
var exclusive_modals: bool = true
var manage_mouse_mode: bool = true
var hide_calendar_in_modals: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0

var hud_root: Control
var calendar_hud: CalendarHud
var notice_toast_bar: NoticeToastBar
var onboarding_overlay: OnboardingOverlay
var screens_host: PlayerScreensHost
var dev_console: DevConsole
var music_director: AdaptiveMusicDirector
var photo_mode: PhotoModeController

var theme_registry: ThemeRegistry = null
var active_theme_id: String = "fantasy"
var m9_world: M9WorldState = null
var livelihoods: LivelihoodsSession = null
var m13_session: M13Session = null

var _built: bool = false
var _dialogue_open: bool = false
var _pause_open: bool = false
var _dev_console_open: bool = false
var _photo_mode_open: bool = false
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
var _last_place_name: String = ""
var _last_calendar_extra: Dictionary = {}
var _last_music_context: Dictionary = {}
var _music_manual_override: bool = false
var _photo_anchor_provider: Callable = Callable()
var _on_theme_changed_cb: Callable = Callable()
var _on_needs_mode_cb: Callable = Callable()

var _prompt_nodes: Array[Control] = []
var _prompt_saved_visible: Dictionary = {}    # instance_id (int) -> bool
var _connected_dialogue: Node = null
var _connected_pause: Node = null


func _init() -> void:
	layer = 20


func _ready() -> void:
	name = "WorldHudOrchestrator"
	_ensure_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	_layout_hud()
	_sync_suppression()


func _exit_tree() -> void:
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
	if music_director != null and is_instance_valid(music_director):
		music_director.teardown(false)
	_sound_bank = null
	_connected_dialogue = null
	_connected_pause = null
	_photo_anchor_provider = Callable()
	_on_theme_changed_cb = Callable()
	_on_needs_mode_cb = Callable()
	m9_world = null
	livelihoods = null
	m13_session = null


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	hud_root = Control.new()
	hud_root.name = "HudRoot"
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.focus_mode = Control.FOCUS_NONE
	hud_root.rotation = 0.0
	add_child(hud_root)

	# 1. Non-blocking OnboardingOverlay (bottom-left)
	onboarding_overlay = OnboardingOverlayT.new()
	onboarding_overlay.name = "OnboardingOverlay"
	onboarding_overlay.player_slot = player_slot
	onboarding_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	onboarding_overlay.rotation = 0.0
	hud_root.add_child(onboarding_overlay)

	# 2. Ambient CalendarHud (top-right)
	calendar_hud = CalendarHudT.new()
	calendar_hud.name = "CalendarHud"
	calendar_hud.player_slot = player_slot
	calendar_hud.rotation = 0.0
	hud_root.add_child(calendar_hud)

	# 3. NoticeToastBar (positioned cleanly underneath CalendarHud)
	notice_toast_bar = NoticeToastBarT.new()
	notice_toast_bar.name = "NoticeToastBar"
	notice_toast_bar.player_slot = player_slot
	notice_toast_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	notice_toast_bar.rotation = 0.0
	hud_root.add_child(notice_toast_bar)

	# 4. Unified 10-Screen PlayerScreensHost (modal center)
	screens_host = PlayerScreensHostT.new()
	screens_host.name = "PlayerScreensHost"
	screens_host.player_slot = player_slot
	screens_host.manage_mouse_mode = manage_mouse_mode
	screens_host.set_m7_tabs_enabled(true)
	screens_host.rotation = 0.0
	hud_root.add_child(screens_host)

	# 5. Drop-down DevConsole (top-center, hidden by default)
	dev_console = DevConsoleT.new()
	dev_console.name = "DevConsole"
	dev_console.player_slot = player_slot
	dev_console.visible = false
	dev_console.rotation = 0.0
	hud_root.add_child(dev_console)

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

	# 7. Live M14 PhotoModeController (UiSkin neutral HUD + bounded free-orbit camera)
	photo_mode = PhotoModeT.new()
	photo_mode.name = "PhotoModeController"
	photo_mode.player_slot = player_slot
	add_child(photo_mode)
	photo_mode.mode_toggled.connect(_on_photo_mode_toggled)

	# 8. Register interactive M9-M14 DevConsole commands
	_register_m9_m14_console_commands()


# ------------------------------------------------------------------------------
# World Binding & Per-Slot Configuration (ZERO player singletons)
# ------------------------------------------------------------------------------

## Binds all 5 HUD layers for one `player_slot` from a unified scene context Dictionary.
func bind_world(ctx: Dictionary) -> void:
	_ensure_built()
	player_slot = int(ctx.get("player_slot", player_slot))
	if ctx.has("allow_dev_console"):
		allow_dev_console = bool(ctx["allow_dev_console"])
	if ctx.has("allow_photo_mode"):
		allow_photo_mode = bool(ctx["allow_photo_mode"])
	if ctx.has("manage_mouse_mode"):
		manage_mouse_mode = bool(ctx["manage_mouse_mode"])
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
	screens_host.bind_all(host_ctx)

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
	var cal_extra: Dictionary = {}
	if ctx.has("festival"):
		cal_extra["festival"] = String(ctx["festival"])
	if ctx.has("weather"):
		cal_extra["weather"] = String(ctx["weather"])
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
	onboarding_overlay.bind_slot(player_slot, _prefs_store, _input_binder, hook, storage_dir)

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
		req_theme = "fantasy"
	bind_theme_registry(theme_registry, req_theme)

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

	# 9. M14 PhotoModeController binding
	if photo_mode != null and is_instance_valid(photo_mode):
		photo_mode.player_slot = player_slot
		if _input_binder != null:
			photo_mode.bind_input_binder(_input_binder, player_slot)

	_layout_hud()
	_sync_suppression()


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


func _ensure_theme_registry() -> ThemeRegistry:
	if theme_registry != null:
		return theme_registry
	var reg := ThemeRegistry.new()
	var fpack := FantasyThemeAdapter.build_pack()
	if not fpack.is_empty():
		reg.register_pack(fpack)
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
	theme_registry = reg
	return theme_registry


func bind_theme_registry(p_reg: ThemeRegistry, p_theme_id: String = "") -> Dictionary:
	_ensure_built()
	if p_reg != null:
		theme_registry = p_reg
	else:
		_ensure_theme_registry()
	var tid := p_theme_id.strip_edges().to_lower()
	if tid == "":
		tid = active_theme_id if active_theme_id != "" else "fantasy"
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
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)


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
	if photo_mode != null and is_instance_valid(photo_mode):
		photo_mode.player_slot = p_slot
		if _input_binder != null:
			photo_mode.bind_input_binder(_input_binder, p_slot)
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
	var rot_eff: bool = p_dark_place and p_rot_site
	screens_host.set_culture_context(p_origin_culture, p_settlement_culture, p_dark_place, rot_eff, text_scale)
	calendar_hud.set_text_scale(text_scale)
	calendar_hud.set_dark_override(p_dark_place, rot_eff)
	notice_toast_bar.text_scale = text_scale
	notice_toast_bar.set_dark_override(p_dark_place, rot_eff)
	onboarding_overlay.text_scale = text_scale
	onboarding_overlay.set_dark_override(p_dark_place, rot_eff)
	_layout_hud()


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
			_layout_hud()
	if _built and music_director != null and is_instance_valid(music_director):
		var was_muted := AudioServer.is_bus_mute(0)
		music_director.bind_prefs(prefs_store, player_slot)
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)


func update_calendar_from_tick(tick: int, place_name: String = "", extra: Dictionary = {}) -> Dictionary:
	_ensure_built()
	_last_place_name = place_name
	_last_calendar_extra = extra.duplicate(true)
	var snap: Dictionary = calendar_hud.update_from_tick(tick, place_name, extra)
	_layout_hud()
	return snap


func update_calendar_from_chronicle(chronicle: Object, place_name: String = "", extra: Dictionary = {}) -> Dictionary:
	_ensure_built()
	_last_place_name = place_name
	_last_calendar_extra = extra.duplicate(true)
	var snap: Dictionary = calendar_hud.update_from_chronicle(chronicle, place_name, extra)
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
	if panel == null or _connected_dialogue == panel:
		return
	_connected_dialogue = panel
	if panel.has_signal(&"visibility_changed"):
		panel.connect(&"visibility_changed", func() -> void:
			if is_instance_valid(panel) and panel.get("visible") is bool:
				set_dialogue_open(bool(panel.get("visible")))
		)
	if panel.get("visible") is bool:
		set_dialogue_open(bool(panel.get("visible")))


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
	if exclusive_modals and _dev_console_open:
		set_dev_console_open(false)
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
	if open_now and not allow_dev_console:
		return false
	if open_now and exclusive_modals and (_dialogue_open or _pause_open or _photo_mode_open):
		return false
	if _dev_console_open == open_now and dev_console.visible == open_now:
		return _dev_console_open
	if open_now and exclusive_modals and screens_host.is_open():
		_syncing_modals = true
		screens_host.close()
		_syncing_modals = false
	_dev_console_open = open_now
	dev_console.set_open(open_now)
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


func is_any_modal_open() -> bool:
	return _dialogue_open or _pause_open or is_screens_open() or _dev_console_open or _photo_mode_open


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
		"hud_suppressed": _hud_suppressed,
		"reasons": get_active_suppression_reasons(),
		"onboarding_visible": onboarding_overlay.is_effectively_visible(player_slot) if onboarding_overlay != null else false,
		"toasts_suppressed": notice_toast_bar.suppressed if notice_toast_bar != null else false,
	}


func _close_screens_and_console() -> void:
	_syncing_modals = true
	if screens_host != null and screens_host.is_open():
		screens_host.close()
	if _dev_console_open:
		_dev_console_open = false
		if dev_console != null:
			dev_console.set_open(false)
	if _photo_mode_open and photo_mode != null and is_instance_valid(photo_mode) and photo_mode.active:
		photo_mode.deactivate()
	_syncing_modals = false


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
		_photo_prev_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_hide_photo_parent_huds()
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
				pctrl.set("input_enabled", _photo_prev_ctrl_enabled)
			_photo_ctrl_touched = false
		if not DisplayServer.get_name().to_lower().contains("headless") and not is_any_modal_open():
			if _photo_prev_mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_sync_suppression()
	photo_mode_toggled.emit(player_slot, active_now)


func _on_screens_host_opened(sl: int, sid: StringName) -> void:
	if sl != player_slot:
		return
	if exclusive_modals and _dev_console_open and not _syncing_modals:
		_dev_console_open = false
		if dev_console != null:
			dev_console.set_open(false)
	_sync_suppression()
	screen_opened.emit(sl, sid)


func _on_screens_host_closed(sl: int, prev: StringName) -> void:
	if sl != player_slot:
		return
	_sync_suppression()
	screen_closed.emit(sl, prev)


func _on_dev_console_toggled(open_now: bool) -> void:
	if _dev_console_open != open_now:
		_dev_console_open = open_now
		if open_now and exclusive_modals and screens_host != null and screens_host.is_open() and not _syncing_modals:
			_syncing_modals = true
			screens_host.close()
			_syncing_modals = false
		_sync_suppression()
	dev_console_toggled.emit(player_slot, open_now)


func _sync_console_mouse_mode(open_now: bool) -> void:
	if not manage_mouse_mode or DisplayServer.get_name().to_lower().contains("headless"):
		return
	if open_now:
		_prev_console_mouse_mode = Input.mouse_mode
		if _prev_console_mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not is_any_modal_open() and _prev_console_mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = _prev_console_mouse_mode


func _sync_suppression() -> void:
	if not _built:
		return
	var scr_open: bool = screens_host != null and screens_host.is_open()
	var prev_suppressed: bool = _hud_suppressed
	_hud_suppressed = _dialogue_open or _pause_open or scr_open or _dev_console_open or _photo_mode_open

	# 1. OnboardingOverlay suppression reasons
	if onboarding_overlay != null:
		onboarding_overlay.set_suppressed_reason(&"dialogue", _dialogue_open)
		onboarding_overlay.set_suppressed_reason(&"pause", _pause_open)
		onboarding_overlay.set_suppressed_reason(&"modal", scr_open)
		onboarding_overlay.set_suppressed_reason(&"dev_console", _dev_console_open)
		onboarding_overlay.set_suppressed_reason(&"photo_mode", _photo_mode_open)

	# 2. NoticeToastBar suppression
	if notice_toast_bar != null:
		notice_toast_bar.set_suppressed(_hud_suppressed)

	# 3. Optional CalendarHud hide during modals
	if calendar_hud != null and hide_calendar_in_modals:
		calendar_hud.visible = not _hud_suppressed

	# 4. Registered world HUD prompts
	if _hud_suppressed != prev_suppressed:
		_apply_prompts_suppression(_hud_suppressed)
	elif _hud_suppressed:
		for p: Control in _prompt_nodes:
			if is_instance_valid(p):
				p.visible = false

	# 5. Disable PlayerScreensHost hotkeys while Dialogue, PauseMenu, DevConsole, or Photo Mode owns input
	if screens_host != null:
		screens_host.input_enabled = (not _dialogue_open) and (not _pause_open) and (not _dev_console_open) and (not _photo_mode_open)

	var reasons: Array[StringName] = get_active_suppression_reasons()
	if _hud_suppressed != prev_suppressed:
		suppression_changed.emit(player_slot, _hud_suppressed, reasons)
	modal_state_changed.emit(player_slot, get_suppression_state())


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
	if _dialogue_open or _pause_open:
		return false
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
	if _dialogue_open or _pause_open:
		return false
	return screens_host.dispatch_input_event(event)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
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


# ------------------------------------------------------------------------------
# Viewport Layout (Calendar top-right, Toasts strictly under Calendar, Console top-center)
# ------------------------------------------------------------------------------

func _effective_viewport_size() -> Vector2:
	if viewport_h_override > 0:
		return Vector2(float(viewport_h_override) * (16.0 / 9.0), float(viewport_h_override))
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1600.0, 900.0)


func _on_viewport_resized() -> void:
	_layout_hud()


func _layout_hud() -> void:
	if not _built:
		return
	var vs: Vector2 = _effective_viewport_size()

	# 1. CalendarHud top-right (20 px from right edge, 16 px from top edge)
	var cal_bottom: float = 16.0
	if calendar_hud != null:
		var cal_min: Vector2 = calendar_hud.get_combined_minimum_size()
		var cal_w: float = maxf(cal_min.x, clampf(vs.x * 0.21, 260.0, 380.0))
		var cal_h: float = maxf(cal_min.y, 120.0)
		calendar_hud.position = Vector2(vs.x - cal_w - 20.0, 16.0)
		calendar_hud.size = Vector2(cal_w, cal_h)
		calendar_hud.rotation = 0.0
		cal_bottom = calendar_hud.position.y + cal_h

	# 2. NoticeToastBar tucked cleanly underneath CalendarHud (ZERO overlap!)
	if notice_toast_bar != null:
		var default_toast_top: float = clampf(vs.y * 0.11, 78.0, 128.0)
		var desired_top: float = cal_bottom + 12.0
		var y_offset: float = maxf(0.0, desired_top - default_toast_top)
		notice_toast_bar.position = Vector2(0.0, y_offset)
		notice_toast_bar.rotation = 0.0

	# 3. DevConsole top-center drop-down
	if dev_console != null:
		var con_w: float = clampf(vs.x * 0.56, 560.0, 960.0)
		var con_h: float = clampf(vs.y * 0.44, 340.0, 520.0)
		dev_console.position = Vector2((vs.x - con_w) * 0.5, 16.0)
		dev_console.size = Vector2(con_w, con_h)
		dev_console.rotation = 0.0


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
