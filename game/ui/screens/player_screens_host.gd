class_name PlayerScreensHost
extends Control
## Unified Per-Slot 10-Screen Modal Player Screens Host (docs/UI_STYLE.md §1–§4 & §9, docs/UI_SCREENS.md).
##
## Manages all 10 RealmGDX player screens for one `player_slot: int`:
##   Tier 1 (Core):
##     1. &"journal"    -> JournalScreen            (G-31)
##     2. &"inventory"  -> InventoryScreen          (G-30)
##     3. &"map"        -> MapScreen                (G-10 & G-29)
##     4. &"market"     -> MarketScreen             (G-55)
##     5. &"crafting"   -> CraftingScreen           (Forge & Anvil)
##     6. &"chronicle"  -> ChronicleViewerScreen    (Chronicle Book & Why? Inspector)
##   Tier 2 (Realm & M7/M8):
##     7. &"character"  -> CharacterScreen          (Weapon Mastery, Faction Ranks & Honours)
##     8. &"companions" -> CompanionsPropertyScreen (Companions & Property Deeds)
##     9. &"council"    -> BankingCouncilScreen     (Counting House, Council & Succession)
##    10. &"crime"      -> CrimeStatusScreen        (Bounties, Disguise, Fences & Trial Docket)
##
## Guarantees:
##   - Culture-Skin Rule: identical tab bar order, layout geometry, and hotkeys across ALL 13
##     live JOB-036 skins + dark_rot — ONLY the UiSkin Theme changes!
##   - Responsive 2-tier Cinzel tab bar fits inside 1280x720 and 1600x900 with ZERO clipping.
##   - Strictly InputMap / InputBinder action routing (ZERO raw KEY_* / MOUSE_BUTTON_* checks).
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
const CharacterScreenT := preload("res://ui/screens_m7/character_screen.gd")
const CompanionsPropertyScreenT := preload("res://ui/screens_m7/companions_property_screen.gd")
const BankingCouncilScreenT := preload("res://ui/screens_m7/banking_council_screen.gd")
const CrimeStatusScreenT := preload("res://ui/screens_m7/crime_status_screen.gd")

const CORE_SCREEN_ORDER: Array[StringName] = [
	&"journal", &"inventory", &"map", &"market", &"crafting", &"chronicle",
]
const M7_SCREEN_ORDER: Array[StringName] = [
	&"character", &"companions", &"council", &"crime",
]
const SCREEN_ORDER: Array[StringName] = [
	&"journal", &"inventory", &"map", &"market", &"crafting", &"chronicle",
	&"character", &"companions", &"council", &"crime",
]

const TAB_SPECS: Array[Dictionary] = [
	{"id": &"journal", "tier": 1, "label": "JOURNAL", "hotkey": "J", "action": &"open_journal", "aliases": [&"ui_journal"]},
	{"id": &"inventory", "tier": 1, "label": "INVENTORY", "hotkey": "I", "action": &"open_inventory", "aliases": [&"ui_inventory"]},
	{"id": &"map", "tier": 1, "label": "MAP", "hotkey": "M", "action": &"open_map", "aliases": [&"ui_map"]},
	{"id": &"market", "tier": 1, "label": "MARKET", "hotkey": "B", "action": &"open_market", "aliases": [&"ui_market"]},
	{"id": &"crafting", "tier": 1, "label": "CRAFTING", "hotkey": "C", "action": &"open_crafting", "aliases": [&"ui_crafting"]},
	{"id": &"chronicle", "tier": 1, "label": "CHRONICLE", "hotkey": "L", "action": &"open_chronicle", "aliases": [&"ui_chronicle"]},
	{"id": &"character", "tier": 2, "label": "CHARACTER", "hotkey": "K", "action": &"open_character", "aliases": [&"ui_character"]},
	{"id": &"companions", "tier": 2, "label": "COMPANIONS", "hotkey": "P", "action": &"open_companions", "aliases": [&"ui_companions"]},
	{"id": &"council", "tier": 2, "label": "COUNCIL", "hotkey": "O", "action": &"open_council", "aliases": [&"ui_council"]},
	{"id": &"crime", "tier": 2, "label": "CRIME", "hotkey": "U", "action": &"open_crime", "aliases": [&"ui_crime"]},
]

const CLOSE_ACTIONS: Array[StringName] = [&"menu_back", &"ui_cancel"]
const PREV_TAB_ACTIONS: Array[StringName] = [&"menu_tab_prev", &"ui_tab_prev"]
const NEXT_TAB_ACTIONS: Array[StringName] = [&"menu_tab_next", &"ui_tab_next"]

const _M7_CTX_KEYS: PackedStringArray = [
	"progression_world",
	"progression",
	"cc_session",
	"m8_econ",
	"m8_session",
	"political_actions",
	"notables_sim",
	"stewardship",
	"extra_honours",
	"m7_callbacks",
]

var player_slot: int = 0
var origin_culture: String = "hearthfolk"
var settlement_culture: String = "imperial"
var crafting_culture: String = ""
var writer_culture: String = ""
var jurisdiction_culture: String = ""
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0
var manage_mouse_mode: bool = true
var input_enabled: bool = true
var embed_mode: bool = false

var active_skin_id: String = "hearthfolk"
var active_rot_ground: bool = false
var active_theme: Theme = null

var journal_screen: JournalScreen
var inventory_screen: InventoryScreen
var map_screen: MapScreen
var market_screen: MarketScreen
var crafting_screen: CraftingScreen
var chronicle_screen: ChronicleViewerScreen
var character_screen: CharacterScreen
var companions_screen: CompanionsPropertyScreen
var council_screen: BankingCouncilScreen
var crime_screen: CrimeStatusScreen

var _open: bool = false
var _active_screen_id: StringName = &""
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _ui_built: bool = false
var _m7_tabs_active: bool = true
var _m7_bound: bool = false
var _m7_tabs_explicit: bool = false

var _input_binder: InputBinder = null
var _command_bus: CommandBus = null
var _actor_id: int = 0
var _seq_provider: Callable = Callable()

var _scrim: ColorRect
var _shell_margin: MarginContainer
var _shell_col: VBoxContainer
var _tab_bar_panel: PanelContainer
var _tab_bar_col: VBoxContainer
var _core_tab_row: HBoxContainer
var _m7_tab_row: HBoxContainer
var _m7_tier_lbl: Label
var _cycle_hint_lbl: Label
var _tab_buttons: Dictionary = {}        # StringName -> Button
var _close_btn: Button
var _slot_tag_lbl: Label
var _content_stack: Control
var _screens: Dictionary = {}            # StringName -> Control


func _ready() -> void:
	name = "PlayerScreensHost"
	rotation = 0.0
	_ensure_ui()
	_apply_embed_layout()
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
	_shell_margin.add_theme_constant_override("margin_left", 32)
	_shell_margin.add_theme_constant_override("margin_right", 32)
	_shell_margin.add_theme_constant_override("margin_top", 18)
	_shell_margin.add_theme_constant_override("margin_bottom", 18)
	add_child(_shell_margin)

	_shell_col = VBoxContainer.new()
	_shell_col.name = "ModalColumn"
	_shell_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shell_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shell_col.add_theme_constant_override("separation", 8)
	_shell_margin.add_child(_shell_col)

	# Unified 2-Tier Top Tab Bar (layout, order & hotkeys NEVER change across cultures!)
	_tab_bar_panel = PanelContainer.new()
	_tab_bar_panel.name = "UnifiedTabBar"
	_tab_bar_panel.theme_type_variation = "InnerRecessPanel"
	_tab_bar_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_bar_panel.rotation = 0.0
	_shell_col.add_child(_tab_bar_panel)

	_tab_bar_col = VBoxContainer.new()
	_tab_bar_col.name = "TabBarTiers"
	_tab_bar_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_bar_col.add_theme_constant_override("separation", 6)
	_tab_bar_panel.add_child(_tab_bar_col)

	# Tier 1: Core 6 screens + slot badge + close button
	_core_tab_row = HBoxContainer.new()
	_core_tab_row.name = "TabButtonRow"
	_core_tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_core_tab_row.add_theme_constant_override("separation", 6)
	_tab_bar_col.add_child(_core_tab_row)

	# Tier 2: Realm & M7/M8 4 screens (Character, Companions, Council, Crime)
	_m7_tab_row = HBoxContainer.new()
	_m7_tab_row.name = "RealmTabButtonRow"
	_m7_tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_m7_tab_row.add_theme_constant_override("separation", 6)
	_m7_tab_row.visible = _m7_tabs_active
	_tab_bar_col.add_child(_m7_tab_row)

	_m7_tier_lbl = Label.new()
	_m7_tier_lbl.name = "RealmTierTag"
	_m7_tier_lbl.theme_type_variation = "SectionLabel"
	_m7_tier_lbl.text = "REALM ·"
	_m7_tier_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_m7_tier_lbl.rotation = 0.0
	_m7_tab_row.add_child(_m7_tier_lbl)

	for spec: Dictionary in TAB_SPECS:
		var sid: StringName = spec["id"]
		var tier: int = int(spec["tier"])
		var tb := Button.new()
		tb.name = "HostTab_%s" % String(sid)
		tb.text = _format_tab_text(spec)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.rotation = 0.0
		tb.pressed.connect(open_screen.bind(sid))
		if tier == 1:
			_core_tab_row.add_child(tb)
		else:
			_m7_tab_row.add_child(tb)
		_tab_buttons[sid] = tb

	_slot_tag_lbl = Label.new()
	_slot_tag_lbl.name = "HostSlotTag"
	_slot_tag_lbl.theme_type_variation = "SectionLabel"
	_slot_tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_slot_tag_lbl.rotation = 0.0
	_core_tab_row.add_child(_slot_tag_lbl)

	_close_btn = Button.new()
	_close_btn.name = "HostCloseButton"
	_close_btn.text = "CLOSE [ESC]"
	_close_btn.rotation = 0.0
	_close_btn.pressed.connect(close)
	_core_tab_row.add_child(_close_btn)

	_cycle_hint_lbl = Label.new()
	_cycle_hint_lbl.name = "CycleHintTag"
	_cycle_hint_lbl.theme_type_variation = "SectionLabel"
	_cycle_hint_lbl.text = "[ / ] TABS"
	_cycle_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cycle_hint_lbl.rotation = 0.0
	_m7_tab_row.add_child(_cycle_hint_lbl)

	# Screen content stack (all 10 screens)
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
	character_screen = CharacterScreenT.new()
	companions_screen = CompanionsPropertyScreenT.new()
	council_screen = BankingCouncilScreenT.new()
	crime_screen = CrimeStatusScreenT.new()

	_screens = {
		&"journal": journal_screen,
		&"inventory": inventory_screen,
		&"map": map_screen,
		&"market": market_screen,
		&"crafting": crafting_screen,
		&"chronicle": chronicle_screen,
		&"character": character_screen,
		&"companions": companions_screen,
		&"council": council_screen,
		&"crime": crime_screen,
	}
	for sid: StringName in SCREEN_ORDER:
		var scr: Control = _screens[sid]
		scr.set_anchors_preset(Control.PRESET_FULL_RECT)
		scr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scr.visible = false
		scr.rotation = 0.0
		_content_stack.add_child(scr)

	# Cross-screen navigation & live sync
	journal_screen.show_on_map_requested.connect(func(_slot: int, sid: int, _qid: String) -> void:
		open_screen(&"map")
		if sid != 0:
			map_screen.select_site(sid)
	)
	journal_screen.open_chronicle_requested.connect(func(_slot: int, sid: int) -> void:
		if sid != 0:
			chronicle_screen.set_settlement(sid)
		open_screen(&"chronicle")
	)
	crafting_screen.item_crafted.connect(func(_slot: int, _item: ItemModel) -> void:
		inventory_screen.refresh()
	)
	character_screen.promotion_requested.connect(func(_slot: int, _fid: String, _res: Dictionary) -> void:
		council_screen.refresh()
	)
	council_screen.council_vote_cast.connect(func(_slot: int, _fid: String, _mid: String, _v: String, _res: Dictionary) -> void:
		character_screen.refresh()
	)
	crime_screen.fine_paid.connect(func(_slot: int, _jur: String, _amt: int, _res: Dictionary) -> void:
		market_screen.refresh()
	)

	_apply_embed_layout()
	_apply_all_skins()


func set_embed_mode(enabled: bool) -> void:
	embed_mode = enabled
	_ensure_ui()
	_apply_embed_layout()


func _apply_embed_layout() -> void:
	if not _ui_built:
		return
	if _scrim != null:
		_scrim.visible = _open and not embed_mode
	if _shell_margin != null:
		var mh: int = 0 if embed_mode else 32
		var mv: int = 0 if embed_mode else 18
		_shell_margin.add_theme_constant_override("margin_left", mh)
		_shell_margin.add_theme_constant_override("margin_right", mh)
		_shell_margin.add_theme_constant_override("margin_top", mv)
		_shell_margin.add_theme_constant_override("margin_bottom", mv)


func set_input_binder(binder: InputBinder) -> void:
	_input_binder = binder
	_ensure_ui()
	_sync_tab_bar()


func set_m7_tabs_enabled(enabled: bool) -> void:
	_m7_tabs_explicit = true
	_m7_tabs_active = enabled
	_ensure_ui()
	if _m7_tab_row != null:
		_m7_tab_row.visible = _m7_tabs_active
	_sync_tab_bar()


func are_m7_tabs_enabled() -> bool:
	return _m7_tabs_active


func get_screen(screen_id: StringName) -> Control:
	_ensure_ui()
	return _screens.get(screen_id, null) as Control


## Convenience binder wiring core screens (and optional M7/M8 systems when provided) for one `player_slot`.
func bind_all(ctx: Dictionary) -> void:
	_ensure_ui()
	player_slot = int(ctx.get("player_slot", player_slot))
	origin_culture = String(ctx.get("origin_culture", origin_culture))
	settlement_culture = String(ctx.get("settlement_culture", ctx.get("merchant_culture", settlement_culture)))
	crafting_culture = String(ctx.get("crafting_culture", ""))
	writer_culture = String(ctx.get("writer_culture", ""))
	jurisdiction_culture = String(ctx.get("jurisdiction_culture", ""))
	is_dark_place = bool(ctx.get("is_dark_place", is_dark_place))
	is_rot_site = bool(ctx.get("is_rot_site", is_rot_site))
	if ctx.has("text_scale"):
		text_scale = float(ctx["text_scale"])
	if ctx.has("viewport_h"):
		viewport_h_override = int(ctx["viewport_h"])
	if ctx.get("input_binder") is InputBinder:
		_input_binder = ctx["input_binder"] as InputBinder

	_actor_id = int(ctx.get("actor_id", _actor_id))
	var quest_log: PlayerQuestLog = ctx.get("quest_log", null) as PlayerQuestLog
	var ledger: ItemLedger = ctx.get("ledger", null) as ItemLedger
	var cdata: CraftingData = ctx.get("crafting_data", null) as CraftingData
	var notice_feed: NoticeFeed = ctx.get("notice_feed", null) as NoticeFeed
	var chronicle: Object = ctx.get("chronicle", null)
	_command_bus = ctx.get("command_bus", null) as CommandBus
	var setl_id: int = int(ctx.get("settlement_id", 0))
	var sites: Array = ctx.get("sites", []) if ctx.get("sites") is Array else []
	var market_st: Dictionary = ctx.get("market_state", {}) if ctx.get("market_state") is Dictionary else {}
	var travel_cb: Callable = ctx.get("travel_callback", Callable())
	_seq_provider = ctx.get("seq_provider", Callable()) if (ctx.get("seq_provider") is Callable) else Callable()
	var craft_station: String = String(ctx.get("craft_station", "st.guild_forge"))
	var req_mats: bool = bool(ctx.get("require_materials", true))

	_propagate_viewport_overrides()

	var eff_craft_cult: String = crafting_culture if crafting_culture.strip_edges() != "" else (settlement_culture if settlement_culture.strip_edges() != "" else origin_culture)
	var eff_writer_cult: String = writer_culture if writer_culture.strip_edges() != "" else (settlement_culture if settlement_culture.strip_edges() != "" else origin_culture)

	journal_screen.bind(player_slot, quest_log, notice_feed, chronicle, setl_id, origin_culture, is_dark_place, is_rot_site)
	inventory_screen.bind(player_slot, ledger, _command_bus, _actor_id, origin_culture, is_dark_place, is_rot_site, _seq_provider)
	map_screen.bind(player_slot, notice_feed, chronicle, sites, origin_culture, is_dark_place, is_rot_site, travel_cb, _command_bus, _actor_id, _seq_provider)
	market_screen.bind(player_slot, ledger, market_st, chronicle, notice_feed, _command_bus, _actor_id, settlement_culture, is_dark_place, is_rot_site, _seq_provider)
	crafting_screen.bind(player_slot, ledger, cdata, _command_bus, _actor_id, eff_craft_cult, is_dark_place, is_rot_site, craft_station, _seq_provider, req_mats)
	chronicle_screen.bind(player_slot, chronicle, setl_id, quest_log, eff_writer_cult, is_dark_place, is_rot_site)

	var has_m7_keys := _ctx_has_m7_keys(ctx)
	if has_m7_keys:
		var prog_w: ProgressionWorld = ctx.get("progression_world", ctx.get("progression", null)) as ProgressionWorld
		var cc_s: CcSession = ctx.get("cc_session", null) as CcSession
		var m8_e: Variant = ctx.get("m8_econ", ctx.get("m8_session", null))
		var pol_a: PoliticalActions = ctx.get("political_actions", null) as PoliticalActions
		var not_s: NotablesV2Sim = ctx.get("notables_sim", null) as NotablesV2Sim
		bind_m7_m8(prog_w, cc_s, m8_e, pol_a, not_s, ctx)
		return

	if ctx.has("enable_m7_tabs"):
		_m7_tabs_explicit = true
		_m7_tabs_active = bool(ctx["enable_m7_tabs"])
	elif not _m7_bound and not _m7_tabs_explicit:
		# Preserve legacy 6-tab surface when a caller binds only core Step 4b/4d systems.
		_m7_tabs_active = false

	if _m7_tab_row != null:
		_m7_tab_row.visible = _m7_tabs_active

	_apply_all_skins()


## Clean M7/M8 binder wiring Character, Companions & Property, Banking & Council, and Crime screens.
## Accepts either an M8EconomySiege or an M8Session for `m8_econ`, and auto-wraps `notables_sim`
## into PoliticalActions if `political_actions` is null.
func bind_m7_m8(
	progression_world: ProgressionWorld = null,
	cc_session: CcSession = null,
	m8_econ: Variant = null,
	political_actions: PoliticalActions = null,
	notables_sim: NotablesV2Sim = null,
	extra_ctx: Dictionary = {}
) -> void:
	_ensure_ui()
	_m7_bound = true
	_m7_tabs_active = true
	if _m7_tab_row != null:
		_m7_tab_row.visible = true

	if extra_ctx.has("player_slot"):
		player_slot = int(extra_ctx["player_slot"])
	if extra_ctx.has("actor_id"):
		_actor_id = int(extra_ctx["actor_id"])
	if extra_ctx.get("command_bus") is CommandBus:
		_command_bus = extra_ctx["command_bus"] as CommandBus
	if extra_ctx.get("seq_provider") is Callable:
		_seq_provider = extra_ctx["seq_provider"]
	if extra_ctx.has("origin_culture") and String(extra_ctx["origin_culture"]).strip_edges() != "":
		origin_culture = String(extra_ctx["origin_culture"])
	if extra_ctx.has("settlement_culture") and String(extra_ctx["settlement_culture"]).strip_edges() != "":
		settlement_culture = String(extra_ctx["settlement_culture"])
	if extra_ctx.has("jurisdiction_culture") and String(extra_ctx["jurisdiction_culture"]).strip_edges() != "":
		jurisdiction_culture = String(extra_ctx["jurisdiction_culture"])
	if extra_ctx.has("is_dark_place"):
		is_dark_place = bool(extra_ctx["is_dark_place"])
	if extra_ctx.has("is_rot_site"):
		is_rot_site = bool(extra_ctx["is_rot_site"])
	if extra_ctx.has("text_scale"):
		text_scale = float(extra_ctx["text_scale"])
	if extra_ctx.has("viewport_h"):
		viewport_h_override = int(extra_ctx["viewport_h"])

	_propagate_viewport_overrides()

	var econ: M8EconomySiege = null
	var travel: TravelSim = extra_ctx.get("travel_sim", null) as TravelSim
	if m8_econ is M8Session:
		var m8s: M8Session = m8_econ as M8Session
		econ = m8s.civic
		if travel == null:
			travel = m8s.travel
	elif m8_econ is M8EconomySiege:
		econ = m8_econ as M8EconomySiege
		if travel == null:
			travel = econ.travel_ref

	var pol: PoliticalActions = political_actions
	if pol == null and notables_sim != null:
		pol = PoliticalActions.new(notables_sim)
	elif pol != null and notables_sim != null and pol.sim == null:
		pol.sim = notables_sim

	var extra_honours: Array = extra_ctx.get("extra_honours", []) if (extra_ctx.get("extra_honours") is Array) else []
	var stewardship: Dictionary = extra_ctx.get("stewardship", {}) if (extra_ctx.get("stewardship") is Dictionary) else {}
	var cbs: Dictionary = extra_ctx.get("m7_callbacks", extra_ctx.get("callbacks", {})) if (extra_ctx.get("m7_callbacks", extra_ctx.get("callbacks", {})) is Dictionary) else {}
	var promote_cb: Callable = cbs.get("promote", Callable()) if (cbs.get("promote") is Callable) else Callable()

	var eff_setl: String = settlement_culture if settlement_culture.strip_edges() != "" else origin_culture
	var eff_jur: String = jurisdiction_culture if jurisdiction_culture.strip_edges() != "" else eff_setl

	character_screen.bind(
		player_slot, progression_world, origin_culture, is_dark_place, is_rot_site,
		_command_bus, _actor_id, extra_honours, promote_cb, _seq_provider
	)
	companions_screen.bind(
		player_slot, progression_world, origin_culture, is_dark_place, is_rot_site,
		_command_bus, _actor_id, stewardship, cbs, _seq_provider
	)
	council_screen.bind(
		player_slot, econ, progression_world, pol, eff_setl, is_dark_place, is_rot_site,
		travel, _command_bus, _actor_id, cbs, _seq_provider
	)
	crime_screen.bind(
		player_slot, cc_session, eff_jur, is_dark_place, is_rot_site,
		_command_bus, _actor_id, cbs, _seq_provider
	)

	_apply_all_skins()


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	_ensure_ui()
	player_slot = p_slot
	if p_actor_id >= 0:
		_actor_id = p_actor_id
	journal_screen.set_player_slot(p_slot)
	inventory_screen.set_player_slot(p_slot, p_actor_id)
	map_screen.set_player_slot(p_slot)
	market_screen.set_player_slot(p_slot, p_actor_id)
	crafting_screen.set_player_slot(p_slot, p_actor_id)
	chronicle_screen.set_player_slot(p_slot)
	character_screen.set_player_slot(p_slot, p_actor_id)
	companions_screen.set_player_slot(p_slot, p_actor_id)
	council_screen.set_player_slot(p_slot, p_actor_id)
	crime_screen.set_player_slot(p_slot, p_actor_id)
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
		jurisdiction_culture = p_settlement_culture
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
		&"character":
			character_screen.refresh()
		&"companions":
			companions_screen.refresh()
		&"council":
			council_screen.refresh()
		&"crime":
			crime_screen.refresh()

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
	var order: Array[StringName] = get_tab_order()
	if order.is_empty():
		return &""
	if not _open:
		open_screen(order[0])
		return _active_screen_id
	var idx: int = order.find(_active_screen_id)
	if idx < 0:
		idx = 0
	var next_idx: int = posmod(idx + delta, order.size())
	open_screen(order[next_idx])
	return _active_screen_id


func get_tab_order() -> Array[StringName]:
	return SCREEN_ORDER.duplicate() if _m7_tabs_active else CORE_SCREEN_ORDER.duplicate()


func get_all_screen_order() -> Array[StringName]:
	return SCREEN_ORDER.duplicate()


func get_hotkey_map() -> Dictionary:
	var out: Dictionary = {}
	var active_ids: Array[StringName] = get_tab_order()
	for spec: Dictionary in TAB_SPECS:
		var sid: StringName = spec["id"]
		if sid in active_ids:
			out[sid] = _resolved_hotkey_label(spec)
	out[&"close"] = _resolved_action_label(&"menu_back", "ESC")
	out[&"prev_tab"] = _resolved_action_label(&"menu_tab_prev", "[")
	out[&"next_tab"] = _resolved_action_label(&"menu_tab_next", "]")
	return out


func get_tab_button_texts() -> Array[String]:
	_ensure_ui()
	var out: Array[String] = []
	for sid: StringName in get_tab_order():
		out.append((_tab_buttons[sid] as Button).text)
	return out


func get_tab_button(screen_id: StringName) -> Button:
	_ensure_ui()
	return _tab_buttons.get(screen_id, null) as Button


## Handles canonical InputMap / InputBinder action IDs OR hotkey tokens for all 10 screens.
func handle_hotkey(token: StringName) -> bool:
	match token:
		&"open_journal", &"ui_journal", &"J", &"j":
			toggle_screen(&"journal")
			return true
		&"open_inventory", &"ui_inventory", &"I", &"i":
			toggle_screen(&"inventory")
			return true
		&"open_map", &"ui_map", &"M", &"m":
			toggle_screen(&"map")
			return true
		&"open_market", &"ui_market", &"B", &"b":
			toggle_screen(&"market")
			return true
		&"open_crafting", &"ui_crafting", &"C", &"c":
			toggle_screen(&"crafting")
			return true
		&"open_chronicle", &"ui_chronicle", &"L", &"l":
			toggle_screen(&"chronicle")
			return true
		&"open_character", &"ui_character", &"K", &"k":
			toggle_screen(&"character")
			return true
		&"open_companions", &"ui_companions", &"P", &"p":
			toggle_screen(&"companions")
			return true
		&"open_council", &"ui_council", &"O", &"o":
			toggle_screen(&"council")
			return true
		&"open_crime", &"ui_crime", &"U", &"u":
			toggle_screen(&"crime")
			return true
		&"menu_back", &"ui_cancel", &"ESC", &"esc":
			if _open:
				close()
				return true
			return false
		&"menu_tab_prev", &"ui_tab_prev", &"[":
			if _open:
				cycle_tab(-1)
				return true
			return false
		&"menu_tab_next", &"ui_tab_next", &"]":
			if _open:
				cycle_tab(1)
				return true
			return false
		_:
			return false


## Dispatches an InputEvent purely through registered InputMap actions (ZERO raw key checks).
func dispatch_input_event(event: InputEvent) -> bool:
	if event == null or not input_enabled:
		return false

	# If a text field inside an open screen has keyboard focus, let it keep typing; only close action escapes.
	var vp := get_viewport() if is_inside_tree() else null
	if vp != null:
		var focus_owner := vp.gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			if _open and _any_action_pressed(event, CLOSE_ACTIONS):
				focus_owner.release_focus()
				close()
				return true
			return false

	if _open:
		if _any_action_pressed(event, CLOSE_ACTIONS):
			close()
			return true
		if _any_action_pressed(event, PREV_TAB_ACTIONS):
			cycle_tab(-1)
			return true
		if _any_action_pressed(event, NEXT_TAB_ACTIONS):
			cycle_tab(1)
			return true

	for spec: Dictionary in TAB_SPECS:
		var act: StringName = spec["action"]
		if InputMap.has_action(act) and event.is_action_pressed(act):
			return handle_hotkey(act)
		var aliases: Array = spec.get("aliases", [])
		for alias_v in aliases:
			var a_sn: StringName = alias_v as StringName
			if InputMap.has_action(a_sn) and event.is_action_pressed(a_sn):
				return handle_hotkey(a_sn)
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or not is_inside_tree():
		return
	var par := get_parent()
	if par is Control and not (par as Control).is_visible_in_tree():
		return
	if par is CanvasLayer and not (par as CanvasLayer).visible:
		return
	if dispatch_input_event(event):
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


# ------------------------------------------------------------------------------
# Internal helpers: skinning, tab styling, action labels & visibility
# ------------------------------------------------------------------------------

func _ctx_has_m7_keys(ctx: Dictionary) -> bool:
	for k: String in _M7_CTX_KEYS:
		if ctx.has(k):
			return true
	return false


func _propagate_viewport_overrides() -> void:
	journal_screen.viewport_h_override = viewport_h_override
	inventory_screen.viewport_h_override = viewport_h_override
	map_screen.viewport_h_override = viewport_h_override
	market_screen.viewport_h_override = viewport_h_override
	crafting_screen.viewport_h_override = viewport_h_override
	chronicle_screen.viewport_h_override = viewport_h_override
	character_screen.viewport_h_override = viewport_h_override
	companions_screen.viewport_h_override = viewport_h_override
	council_screen.viewport_h_override = viewport_h_override
	crime_screen.viewport_h_override = viewport_h_override


func _any_action_pressed(event: InputEvent, actions: Array[StringName]) -> bool:
	for act: StringName in actions:
		if InputMap.has_action(act) and event.is_action_pressed(act):
			return true
	return false


func _resolved_action_label(action_id: StringName, fallback: String) -> String:
	if _input_binder != null and _input_binder.has_action(String(action_id)):
		var eff: Dictionary = _input_binder.get_effective_binding(player_slot, String(action_id))
		var keys: Array = eff.get("keys", [])
		if not keys.is_empty():
			var lbl: String = InputBinder.human_label(String(keys[0])).to_upper()
			if lbl != "":
				return lbl
	return fallback


func _resolved_hotkey_label(spec: Dictionary) -> String:
	var fallback: String = String(spec["hotkey"])
	return _resolved_action_label(spec["action"] as StringName, fallback)


func _format_tab_text(spec: Dictionary) -> String:
	return "%s [%s]" % [String(spec["label"]), _resolved_hotkey_label(spec)]


func _apply_all_skins() -> void:
	if not _ui_built:
		return
	var m_cult: String = settlement_culture if settlement_culture.strip_edges() != "" else origin_culture
	var c_cult: String = crafting_culture if crafting_culture.strip_edges() != "" else m_cult
	var w_cult: String = writer_culture if writer_culture.strip_edges() != "" else m_cult
	var j_cult: String = jurisdiction_culture if jurisdiction_culture.strip_edges() != "" else m_cult

	journal_screen.apply_skin(origin_culture, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	inventory_screen.apply_skin(origin_culture, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	map_screen.apply_skin(origin_culture, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	market_screen.apply_skin(m_cult, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	crafting_screen.apply_skin(c_cult, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	chronicle_screen.apply_skin(w_cult, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	character_screen.apply_skin(origin_culture, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	companions_screen.apply_skin(origin_culture, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	council_screen.apply_skin(m_cult, is_dark_place, is_rot_site, text_scale, viewport_h_override)
	crime_screen.apply_skin(j_cult, is_dark_place, is_rot_site, text_scale, viewport_h_override)

	_sync_host_skin_to_active()
	_sync_tab_bar()


func _sync_host_skin_to_active() -> void:
	if not _ui_built:
		return
	var sid: StringName = _active_screen_id if _active_screen_id != &"" else &"journal"
	match sid:
		&"journal":
			active_skin_id = journal_screen.active_skin_id
			active_rot_ground = journal_screen.active_rot_ground
			active_theme = journal_screen.active_theme
		&"inventory":
			active_skin_id = inventory_screen.active_skin_id
			active_rot_ground = inventory_screen.active_rot_ground
			active_theme = inventory_screen.active_theme
		&"map":
			active_skin_id = map_screen.active_skin_id
			active_rot_ground = map_screen.active_rot_ground
			active_theme = map_screen.active_theme
		&"market":
			active_skin_id = market_screen.active_skin_id
			active_rot_ground = market_screen.active_rot_ground
			active_theme = market_screen.active_theme
		&"crafting":
			active_skin_id = crafting_screen.active_skin_id
			active_rot_ground = crafting_screen.active_rot_ground
			active_theme = crafting_screen.active_theme
		&"chronicle":
			active_skin_id = chronicle_screen.active_skin_id
			active_rot_ground = chronicle_screen.active_rot_ground
			active_theme = chronicle_screen.active_theme
		&"character":
			active_skin_id = character_screen.active_skin_id
			active_rot_ground = character_screen.active_rot_ground
			active_theme = character_screen.active_theme
		&"companions":
			active_skin_id = companions_screen.active_skin_id
			active_rot_ground = companions_screen.active_rot_ground
			active_theme = companions_screen.active_theme
		&"council":
			active_skin_id = council_screen.active_skin_id
			active_rot_ground = council_screen.active_rot_ground
			active_theme = council_screen.active_theme
		&"crime":
			active_skin_id = crime_screen.active_skin_id
			active_rot_ground = crime_screen.active_rot_ground
			active_theme = crime_screen.active_theme
	if active_theme != null:
		theme = active_theme
		_tab_bar_panel.theme = active_theme
		_tab_bar_panel.rotation = 0.0
	skin_updated.emit(player_slot, sid, active_skin_id)


func _style_tab_button(btn: Button, is_primary: bool) -> void:
	btn.theme_type_variation = "PrimaryButton" if is_primary else ""
	btn.rotation = 0.0
	if active_theme == null:
		return
	var type_name: String = "PrimaryButton" if is_primary else "Button"
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBox = active_theme.get_stylebox(st, type_name)
		if sb != null:
			var dup: StyleBox = sb.duplicate()
			dup.content_margin_left = 10
			dup.content_margin_right = 10
			dup.content_margin_top = 5
			dup.content_margin_bottom = 5
			btn.add_theme_stylebox_override(st, dup)


func _sync_tab_bar() -> void:
	if not _ui_built:
		return
	if _m7_tab_row != null:
		_m7_tab_row.visible = _m7_tabs_active
	for spec: Dictionary in TAB_SPECS:
		var sid: StringName = spec["id"]
		var tb: Button = _tab_buttons[sid]
		tb.text = _format_tab_text(spec)
		_style_tab_button(tb, _open and sid == _active_screen_id)
	if _close_btn != null:
		_close_btn.text = "CLOSE [%s]" % _resolved_action_label(&"menu_back", "ESC")
		_style_tab_button(_close_btn, false)
	var dark_tag: String = " · ROT" if (is_dark_place and active_rot_ground) else (" · DARK" if is_dark_place else "")
	_slot_tag_lbl.text = "SLOT %d · %s%s" % [player_slot, active_skin_id.to_upper(), dark_tag]


func _sync_visibility() -> void:
	visible = _open
	if _scrim != null:
		_scrim.visible = _open and not embed_mode
	if _shell_margin != null:
		_shell_margin.visible = _open
