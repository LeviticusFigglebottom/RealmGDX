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

const CalendarHudT := preload("res://ui/calendar_hud.gd")
const NoticeToastBarT := preload("res://ui/notice_toast_bar.gd")
const OnboardingOverlayT := preload("res://ui/screens/onboarding_overlay.gd")
const PlayerScreensHostT := preload("res://ui/screens/player_screens_host.gd")
const DevConsoleT := preload("res://ui/dev_console.gd")

const DEV_CONSOLE_ACTION := &"dev_console"
const CLOSE_ACTIONS: Array[StringName] = [&"menu_back", &"ui_cancel"]

var player_slot: int = 0
var allow_dev_console: bool = true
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

var _built: bool = false
var _dialogue_open: bool = false
var _pause_open: bool = false
var _dev_console_open: bool = false
var _hud_suppressed: bool = false
var _syncing_modals: bool = false
var _prev_console_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE

var _input_binder: InputBinder = null
var _prefs_store: ClientPrefsStore = null
var _notice_feed: NoticeFeed = null
var _last_place_name: String = ""
var _last_calendar_extra: Dictionary = {}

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


# ------------------------------------------------------------------------------
# World Binding & Per-Slot Configuration (ZERO player singletons)
# ------------------------------------------------------------------------------

## Binds all 5 HUD layers for one `player_slot` from a unified scene context Dictionary.
func bind_world(ctx: Dictionary) -> void:
	_ensure_built()
	player_slot = int(ctx.get("player_slot", player_slot))
	if ctx.has("allow_dev_console"):
		allow_dev_console = bool(ctx["allow_dev_console"])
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

	_layout_hud()
	_sync_suppression()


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
	if exclusive_modals and (_dialogue_open or _pause_open):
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
	if open_now and exclusive_modals and (_dialogue_open or _pause_open):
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


func is_any_modal_open() -> bool:
	return _dialogue_open or _pause_open or is_screens_open() or _dev_console_open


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
	return out


func get_suppression_state() -> Dictionary:
	return {
		"player_slot": player_slot,
		"dialogue_open": _dialogue_open,
		"pause_open": _pause_open,
		"screens_open": is_screens_open(),
		"active_screen": screens_host.active_screen_id() if screens_host != null else &"",
		"dev_console_open": _dev_console_open,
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
	_syncing_modals = false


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
	_hud_suppressed = _dialogue_open or _pause_open or scr_open or _dev_console_open

	# 1. OnboardingOverlay suppression reasons
	if onboarding_overlay != null:
		onboarding_overlay.set_suppressed_reason(&"dialogue", _dialogue_open)
		onboarding_overlay.set_suppressed_reason(&"pause", _pause_open)
		onboarding_overlay.set_suppressed_reason(&"modal", scr_open)
		onboarding_overlay.set_suppressed_reason(&"dev_console", _dev_console_open)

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

	# 5. Disable PlayerScreensHost hotkeys while Dialogue, PauseMenu, or DevConsole owns input
	if screens_host != null:
		screens_host.input_enabled = (not _dialogue_open) and (not _pause_open) and (not _dev_console_open)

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
	if action_id == DEV_CONSOLE_ACTION:
		if allow_dev_console and not (exclusive_modals and (_dialogue_open or _pause_open)):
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
	if allow_dev_console and InputMap.has_action(DEV_CONSOLE_ACTION) and event.is_action_pressed(DEV_CONSOLE_ACTION):
		if not (exclusive_modals and (_dialogue_open or _pause_open)):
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
	if allow_dev_console and InputMap.has_action(DEV_CONSOLE_ACTION) and event.is_action_pressed(DEV_CONSOLE_ACTION):
		if not (exclusive_modals and (_dialogue_open or _pause_open)):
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
