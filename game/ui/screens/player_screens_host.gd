class_name PlayerScreensHost
extends Control
## Unified Per-Slot Modal Player Screens Host (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md).
##
## Manages the 6 primary & extended player screens for one `player_slot: int`:
##   - &"journal"   -> JournalScreen         (G-31)
##   - &"inventory" -> InventoryScreen       (G-30)
##   - &"map"       -> MapScreen             (G-10 & G-29)
##   - &"market"    -> MarketScreen          (G-55)
##   - &"crafting"  -> CraftingScreen        (Forge & Anvil)
##   - &"chronicle" -> ChronicleViewerScreen (Chronicle Book & Why? Inspector)
##
## Guarantees:
##   - Culture-Skin Rule: identical tab bar order, layout geometry, and hotkeys across ALL 13
##     cultures — ONLY the UiSkin Theme changes!
##   - Automatic culture skinning + dark-place / rot-site override:
##       journal / inventory / map -> origin_culture (or "dark" in dark places)
##       market / crafting         -> settlement_culture / crafting_culture (or "dark" in dark places)
##       chronicle                 -> writer_culture / settlement_culture (or "dark" in dark places)
##   - Strictly MULTIPLAYER_READY: zero player singletons; Slot 0 and Slot 1 can instantiate
##     independent PlayerScreensHost trees simultaneously with zero cross-slot bleed.

signal screen_opened(player_slot: int, screen_id: StringName)
signal screen_closed(player_slot: int, prev_screen_id: StringName)
signal skin_updated(player_slot: int, screen_id: StringName, skin_id: String)

const SkinLib := preload("res://ui/ui_skin.gd")
const JournalScreenT := preload("res://ui/screens/journal_screen.gd")
const InventoryScreenT := preload("res://ui/screens/inventory_screen.gd")
const MapScreenT := preload("res://ui/screens/map_screen.gd")
const MarketScreenT := preload("res://ui/screens/market_screen.gd")
const CraftingScreenT := preload("res://ui/screens/crafting_screen.gd")
const ChronicleViewerScreenT := preload("res://ui/screens/chronicle_viewer_screen.gd")

const SCREEN_ORDER: Array[StringName] = [&"journal", &"inventory", &"map", &"market", &"crafting", &"chronicle"]

const TAB_SPECS: Array[Dictionary] = [
	{"id": &"journal", "label": "JOURNAL", "hotkey": "J", "action": &"ui_journal", "keycode": KEY_J},
	{"id": &"inventory", "label": "INVENTORY", "hotkey": "I", "action": &"ui_inventory", "keycode": KEY_I},
	{"id": &"map", "label": "MAP", "hotkey": "M", "action": &"ui_map", "keycode": KEY_M},
	{"id": &"market", "label": "MARKET", "hotkey": "B", "action": &"ui_market", "keycode": KEY_B},
	{"id": &"crafting", "label": "CRAFTING", "hotkey": "C", "action": &"ui_crafting", "keycode": KEY_C},
	{"id": &"chronicle", "label": "CHRONICLE", "hotkey": "L", "action": &"ui_chronicle", "keycode": KEY_L},
]

var player_slot: int = 0
var origin_culture: String = "hearthfolk"
var settlement_culture: String = "imperial"
var crafting_culture: String = ""
var writer_culture: String = ""
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0
var manage_mouse_mode: bool = true

var active_skin_id: String = "hearthfolk"
var active_theme: Theme = null

var journal_screen: JournalScreen
var inventory_screen: InventoryScreen
var map_screen: MapScreen
var market_screen: MarketScreen
var crafting_screen: CraftingScreen
var chronicle_screen: ChronicleViewerScreen

var _open: bool = false
var _active_screen_id: StringName = &""
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _ui_built: bool = false

var _scrim: ColorRect
var _shell_margin: MarginContainer
var _shell_col: VBoxContainer
var _tab_bar_panel: PanelContainer
var _tab_buttons: Dictionary = {}        # StringName -> Button
var _close_btn: Button
var _slot_tag_lbl: Label
var _content_stack: Control
var _screens: Dictionary = {}            # StringName -> Control


func _ready() -> void:
	name = "PlayerScreensHost"
	rotation = 0.0
	_ensure_ui()
	_sync_visibility()


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	rotation = 0.0

	_scrim = ColorRect.new()
	_scrim.name = "ModalScrim"
	_scrim.color = Color(0.05, 0.04, 0.03, 0.72)
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scrim)

	_shell_margin = MarginContainer.new()
	_shell_margin.name = "ModalMargin"
	_shell_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shell_margin.add_theme_constant_override("margin_left", 42)
	_shell_margin.add_theme_constant_override("margin_right", 42)
	_shell_margin.add_theme_constant_override("margin_top", 26)
	_shell_margin.add_theme_constant_override("margin_bottom", 26)
	add_child(_shell_margin)

	_shell_col = VBoxContainer.new()
	_shell_col.name = "ModalColumn"
	_shell_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shell_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shell_col.add_theme_constant_override("separation", 10)
	_shell_margin.add_child(_shell_col)

	# Unified Top Tab Bar (layout, order & hotkeys NEVER change across cultures!)
	_tab_bar_panel = PanelContainer.new()
	_tab_bar_panel.name = "UnifiedTabBar"
	_tab_bar_panel.theme_type_variation = "InnerRecessPanel"
	_tab_bar_panel.rotation = 0.0
	_shell_col.add_child(_tab_bar_panel)

	var tab_row := HBoxContainer.new()
	tab_row.name = "TabButtonRow"
	tab_row.add_theme_constant_override("separation", 8)
	_tab_bar_panel.add_child(tab_row)

	for spec: Dictionary in TAB_SPECS:
		var sid: StringName = spec["id"]
		var tb := Button.new()
		tb.name = "HostTab_%s" % String(sid)
		tb.text = "%s [%s]" % [String(spec["label"]), String(spec["hotkey"])]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(open_screen.bind(sid))
		tab_row.add_child(tb)
		_tab_buttons[sid] = tb

	_slot_tag_lbl = Label.new()
	_slot_tag_lbl.name = "HostSlotTag"
	_slot_tag_lbl.theme_type_variation = "SectionLabel"
	_slot_tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tab_row.add_child(_slot_tag_lbl)

	_close_btn = Button.new()
	_close_btn.name = "HostCloseButton"
	_close_btn.text = "CLOSE [ESC]"
	_close_btn.pressed.connect(close)
	tab_row.add_child(_close_btn)

	# Screen content stack
	_content_stack = Control.new()
	_content_stack.name = "ScreenStack"
	_content_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_stack.rotation = 0.0
	_shell_col.add_child(_content_stack)

	journal_screen = JournalScreenT.new()
	inventory_screen = InventoryScreenT.new()
	map_screen = MapScreenT.new()
	market_screen = MarketScreenT.new()
	crafting_screen = CraftingScreenT.new()
	chronicle_screen = ChronicleViewerScreenT.new()

	_screens = {
		&"journal": journal_screen,
		&"inventory": inventory_screen,
		&"map": map_screen,
		&"market": market_screen,
		&"crafting": crafting_screen,
		&"chronicle": chronicle_screen,
	}
	for sid: StringName in SCREEN_ORDER:
		var scr: Control = _screens[sid]
		scr.set_anchors_preset(Control.PRESET_FULL_RECT)
		scr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scr.visible = false
		scr.rotation = 0.0
		_content_stack.add_child(scr)

	# Cross-screen navigation: Journal "Show on Map" switches host to Map & selects settlement
	journal_screen.show_on_map_requested.connect(func(_slot: int, sid: int, _qid: String) -> void:
		open_screen(&"map")
		if sid != 0:
			map_screen.select_site(sid)
	)
	# Cross-screen navigation: Journal "Open Chronicle Book" switches host to Chronicle viewer
	journal_screen.open_chronicle_requested.connect(func(_slot: int, sid: int) -> void:
		if sid != 0:
			chronicle_screen.set_settlement(sid)
		open_screen(&"chronicle")
	)
	# Cross-screen sync: Crafting refreshes Inventory live whenever a new item is forged
	crafting_screen.item_crafted.connect(func(_slot: int, _item: ItemModel) -> void:
		inventory_screen.refresh()
	)

	_apply_all_skins()


## Convenience binder wiring all 6 screens for one `player_slot` from a single context Dictionary.
func bind_all(ctx: Dictionary) -> void:
	_ensure_ui()
	player_slot = int(ctx.get("player_slot", player_slot))
	origin_culture = String(ctx.get("origin_culture", origin_culture))
	settlement_culture = String(ctx.get("settlement_culture", ctx.get("merchant_culture", settlement_culture)))
	crafting_culture = String(ctx.get("crafting_culture", ""))
	writer_culture = String(ctx.get("writer_culture", ""))
	is_dark_place = bool(ctx.get("is_dark_place", is_dark_place))
	is_rot_site = bool(ctx.get("is_rot_site", is_rot_site))
	if ctx.has("text_scale"):
		text_scale = float(ctx["text_scale"])
	if ctx.has("viewport_h"):
		viewport_h_override = int(ctx["viewport_h"])

	var actor_id: int = int(ctx.get("actor_id", 0))
	var quest_log: PlayerQuestLog = ctx.get("quest_log", null) as PlayerQuestLog
	var ledger: ItemLedger = ctx.get("ledger", null) as ItemLedger
	var cdata: CraftingData = ctx.get("crafting_data", null) as CraftingData
	var notice_feed: NoticeFeed = ctx.get("notice_feed", null) as NoticeFeed
	var chronicle: Object = ctx.get("chronicle", null)
	var bus: CommandBus = ctx.get("command_bus", null) as CommandBus
	var setl_id: int = int(ctx.get("settlement_id", 0))
	var sites: Array = ctx.get("sites", []) if ctx.get("sites") is Array else []
	var market_st: Dictionary = ctx.get("market_state", {}) if ctx.get("market_state") is Dictionary else {}
	var travel_cb: Callable = ctx.get("travel_callback", Callable())
	var seq_cb: Callable = ctx.get("seq_provider", Callable())
	var craft_station: String = String(ctx.get("craft_station", "st.guild_forge"))
	var req_mats: bool = bool(ctx.get("require_materials", true))

	journal_screen.viewport_h_override = viewport_h_override
	inventory_screen.viewport_h_override = viewport_h_override
	map_screen.viewport_h_override = viewport_h_override
	market_screen.viewport_h_override = viewport_h_override
	crafting_screen.viewport_h_override = viewport_h_override
	chronicle_screen.viewport_h_override = viewport_h_override

	var eff_craft_cult: String = crafting_culture if crafting_culture.strip_edges() != "" else (settlement_culture if settlement_culture.strip_edges() != "" else origin_culture)
	var eff_writer_cult: String = writer_culture if writer_culture.strip_edges() != "" else (settlement_culture if settlement_culture.strip_edges() != "" else origin_culture)

	journal_screen.bind(player_slot, quest_log, notice_feed, chronicle, setl_id, origin_culture, is_dark_place, is_rot_site)
	inventory_screen.bind(player_slot, ledger, bus, actor_id, origin_culture, is_dark_place, is_rot_site, seq_cb)
	map_screen.bind(player_slot, notice_feed, chronicle, sites, origin_culture, is_dark_place, is_rot_site, travel_cb, bus, actor_id, seq_cb)
	market_screen.bind(player_slot, ledger, market_st, chronicle, notice_feed, bus, actor_id, settlement_culture, is_dark_place, is_rot_site, seq_cb)
	crafting_screen.bind(player_slot, ledger, cdata, bus, actor_id, eff_craft_cult, is_dark_place, is_rot_site, craft_station, seq_cb, req_mats)
	chronicle_screen.bind(player_slot, chronicle, setl_id, quest_log, eff_writer_cult, is_dark_place, is_rot_site)

	_apply_all_skins()


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	_ensure_ui()
	player_slot = p_slot
	journal_screen.set_player_slot(p_slot)
	inventory_screen.set_player_slot(p_slot, p_actor_id)
	map_screen.set_player_slot(p_slot)
	market_screen.set_player_slot(p_slot, p_actor_id)
	crafting_screen.set_player_slot(p_slot, p_actor_id)
	chronicle_screen.set_player_slot(p_slot)
	_sync_tab_bar()


func set_culture_context(
	p_origin_culture: String,
	p_settlement_culture: String = "",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0
) -> void:
	_ensure_ui()
	if p_origin_culture.strip_edges() != "":
		origin_culture = p_origin_culture
	if p_settlement_culture.strip_edges() != "":
		settlement_culture = p_settlement_culture
		crafting_culture = p_settlement_culture
		writer_culture = p_settlement_culture
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site and p_dark_place
	if p_text_scale > 0.0:
		text_scale = p_text_scale
	_apply_all_skins()


func open_screen(screen_id: StringName) -> bool:
	_ensure_ui()
	if not _screens.has(screen_id):
		return false
	var was_open: bool = _open
	_open = true
	_active_screen_id = screen_id

	for sid: StringName in SCREEN_ORDER:
		(_screens[sid] as Control).visible = (sid == screen_id)

	match screen_id:
		&"journal":
			journal_screen.refresh()
		&"inventory":
			inventory_screen.refresh()
		&"map":
			map_screen.refresh()
		&"market":
			market_screen.refresh()
		&"crafting":
			crafting_screen.refresh()
		&"chronicle":
			chronicle_screen.refresh()

	_sync_host_skin_to_active()
	_sync_tab_bar()
	_sync_visibility()

	if not was_open and manage_mouse_mode and not DisplayServer.get_name().to_lower().contains("headless"):
		_prev_mouse_mode = Input.mouse_mode
		if _prev_mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	screen_opened.emit(player_slot, screen_id)
	return true


func toggle_screen(screen_id: StringName) -> bool:
	if _open and _active_screen_id == screen_id:
		close()
		return false
	return open_screen(screen_id)


func close() -> void:
	_ensure_ui()
	if not _open:
		return
	var prev: StringName = _active_screen_id
	_open = false
	_active_screen_id = &""
	for sid: StringName in SCREEN_ORDER:
		(_screens[sid] as Control).visible = false
	_sync_visibility()

	if manage_mouse_mode and not DisplayServer.get_name().to_lower().contains("headless"):
		if _prev_mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = _prev_mouse_mode

	screen_closed.emit(player_slot, prev)


func is_open() -> bool:
	return _open


func active_screen_id() -> StringName:
	return _active_screen_id


func active_screen() -> Control:
	if not _open or not _screens.has(_active_screen_id):
		return null
	return _screens[_active_screen_id] as Control


func cycle_tab(delta: int) -> StringName:
	if not _open:
		open_screen(SCREEN_ORDER[0])
		return _active_screen_id
	var idx: int = SCREEN_ORDER.find(_active_screen_id)
	if idx < 0:
		idx = 0
	var next_idx: int = posmod(idx + delta, SCREEN_ORDER.size())
	open_screen(SCREEN_ORDER[next_idx])
	return _active_screen_id


func get_tab_order() -> Array[StringName]:
	return SCREEN_ORDER.duplicate()


func get_hotkey_map() -> Dictionary:
	var out: Dictionary = {}
	for spec: Dictionary in TAB_SPECS:
		out[spec["id"]] = String(spec["hotkey"])
	out[&"close"] = "ESC"
	out[&"prev_tab"] = "["
	out[&"next_tab"] = "]"
	return out


func get_tab_button_texts() -> Array[String]:
	_ensure_ui()
	var out: Array[String] = []
	for sid: StringName in SCREEN_ORDER:
		out.append((_tab_buttons[sid] as Button).text)
	return out


## Handles InputMap actions OR canonical hotkey strings ("J", "I", "M", "B", "C", "L", "ESC", "[", "]").
func handle_hotkey(token: StringName) -> bool:
	match token:
		&"ui_journal", &"open_journal", &"J", &"j":
			toggle_screen(&"journal")
			return true
		&"ui_inventory", &"open_inventory", &"I", &"i":
			toggle_screen(&"inventory")
			return true
		&"ui_map", &"open_map", &"M", &"m":
			toggle_screen(&"map")
			return true
		&"ui_market", &"B", &"b":
			toggle_screen(&"market")
			return true
		&"ui_crafting", &"open_crafting", &"C", &"c":
			toggle_screen(&"crafting")
			return true
		&"ui_chronicle", &"open_chronicle", &"L", &"l":
			toggle_screen(&"chronicle")
			return true
		&"ui_cancel", &"ESC", &"esc":
			if _open:
				close()
				return true
			return false
		&"ui_tab_prev", &"[":
			if _open:
				cycle_tab(-1)
				return true
			return false
		&"ui_tab_next", &"]":
			if _open:
				cycle_tab(1)
				return true
			return false
		_:
			return false


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() and not (event is InputEventKey):
		return
	for spec: Dictionary in TAB_SPECS:
		var act: StringName = spec["action"]
		if InputMap.has_action(act) and event.is_action_pressed(act):
			handle_hotkey(act)
			get_viewport().set_input_as_handled()
			return
	if InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel") and _open:
		close()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_ESCAPE and _open:
				close()
				get_viewport().set_input_as_handled()
				return
			if _open and kev.keycode == KEY_BRACKETLEFT:
				cycle_tab(-1)
				get_viewport().set_input_as_handled()
				return
			if _open and kev.keycode == KEY_BRACKETRIGHT:
				cycle_tab(1)
				get_viewport().set_input_as_handled()
				return


# ------------------------------------------------------------------------------
# Internal skin & visibility sync
# ------------------------------------------------------------------------------

func _apply_all_skins() -> void:
	if not _ui_built:
		return
	journal_screen.apply_skin(origin_culture, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	inventory_screen.apply_skin(origin_culture, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	map_screen.apply_skin(origin_culture, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	var m_cult: String = settlement_culture if settlement_culture.strip_edges() != "" else origin_culture
	market_screen.apply_skin(m_cult, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	var c_cult: String = crafting_culture if crafting_culture.strip_edges() != "" else m_cult
	crafting_screen.apply_skin(c_cult, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	var w_cult: String = writer_culture if writer_culture.strip_edges() != "" else m_cult
	chronicle_screen.apply_skin(w_cult, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	_sync_host_skin_to_active()
	_sync_tab_bar()


func _sync_host_skin_to_active() -> void:
	if not _ui_built:
		return
	var sid: StringName = _active_screen_id if _active_screen_id != &"" else &"journal"
	match sid:
		&"journal":
			active_skin_id = journal_screen.active_skin_id
			active_theme = journal_screen.active_theme
		&"inventory":
			active_skin_id = inventory_screen.active_skin_id
			active_theme = inventory_screen.active_theme
		&"map":
			active_skin_id = map_screen.active_skin_id
			active_theme = map_screen.active_theme
		&"market":
			active_skin_id = market_screen.active_skin_id
			active_theme = market_screen.active_theme
		&"crafting":
			active_skin_id = crafting_screen.active_skin_id
			active_theme = crafting_screen.active_theme
		&"chronicle":
			active_skin_id = chronicle_screen.active_skin_id
			active_theme = chronicle_screen.active_theme
	if active_theme != null:
		theme = active_theme
		_tab_bar_panel.theme = active_theme
		_tab_bar_panel.rotation = 0.0
	skin_updated.emit(player_slot, sid, active_skin_id)


func _sync_tab_bar() -> void:
	if not _ui_built:
		return
	for sid: StringName in SCREEN_ORDER:
		var tb: Button = _tab_buttons[sid]
		tb.theme_type_variation = "PrimaryButton" if (_open and sid == _active_screen_id) else ""
	var dark_tag: String = " · DARK" if is_dark_place else ""
	_slot_tag_lbl.text = "SLOT %d · %s%s" % [player_slot, active_skin_id.to_upper(), dark_tag]


func _sync_visibility() -> void:
	visible = _open
	if _scrim != null:
		_scrim.visible = _open
	if _shell_margin != null:
		_shell_margin.visible = _open
