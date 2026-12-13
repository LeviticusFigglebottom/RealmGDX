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
var weather_sim: WeatherClimateSim = null
var atmosphere_rig: AtmosphereRig = null
var post_m14: PostM14Session = null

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
var _on_weather_changed_cb: Callable = Callable()
var _valley_session_ref: ValleySession = null
var _chronicle_ref: Object = null
var _settlement_id_ref: int = 1
var _post_m14_seeded: bool = false
var _post_m14_epoch_captured: bool = false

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
	if post_m14 != null and not (p_slot in post_m14.active_slots()):
		post_m14.join_player(p_slot, "Slot_%d" % p_slot, {"person_id": p_actor_id if p_actor_id > 0 else ((0x14 << 56) | (p_slot + 1))})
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
	dev_console.register_command(
		"weather",
		"weather [status|clear|overcast|fog|rain|storm|snow|blizzard|sandstorm|heatwave|auto]",
		"Query or switch live 3D WeatherClimateSim + AtmosphereRig + CalendarHud weather.",
		_cmd_weather
	)
	dev_console.register_command(
		"atlas",
		"atlas [status]",
		"Inspect unified Post-M14 Chronicle Atlas (Religion, Mind Magic, 300y Epoch, 3-Tier Vassalage).",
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
		var sname := _last_place_name if _last_place_name != "" else "Draidor"
		var scult := screens_host.settlement_culture if (screens_host != null and screens_host.settlement_culture != "") else "hearthfolk"
		if _chronicle_ref != null:
			post_m14.religion.seed_from_chronicle(_chronicle_ref)
		if post_m14.religion.faiths.is_empty():
			var f1 := post_m14.religion.found_faith("Vigil of the Hearth-Flame", scult, {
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
				post_m14.religion.enshrine_relic(lead_fid, sid, "Lantern of %s" % sname, 0, 0, 2, -1)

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
			var r_c := post_m14.culture_feudal.create_feudal_node("High Crown of the Realm", CultureDriftVassalage.TIER_CROWN, 2000, 800, {"title": "Crown"})
			var r_d := post_m14.culture_feudal.create_feudal_node("Duchy of the Old Marches", CultureDriftVassalage.TIER_DUKE, 1200, 500, {"title": "Duke"})
			var r_b := post_m14.culture_feudal.create_feudal_node("Barony of %s" % sname, CultureDriftVassalage.TIER_BARON, 600, 260, {"title": "Baron", "settlement_ids": [sid]})
			var r_r := post_m14.culture_feudal.create_feudal_node("Reeve of %s Square" % sname, CultureDriftVassalage.TIER_REEVE, 320, 120, {"title": "Reeve", "settlement_ids": [sid]})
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


func _cmd_atlas(_args: Array[String], _c: DevConsole) -> Dictionary:
	var pm := _ensure_post_m14_for_console(true)
	var rel := pm.religion
	var mm := pm.mind_magic
	var ep := pm.epoch
	var cf := pm.culture_feudal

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
	return {
		"ok": true,
		"lines": [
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
