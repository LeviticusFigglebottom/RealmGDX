class_name PlayerScreensHost
extends Control
## The hub window: one framed window per `player_slot` that holds the ten player screens as pages
## (docs/UI_GODOT_AUDIT_SPEC.md S10-S19, 3.4, 3.7; docs/UI_STYLE.md).
##
##   journal, inventory, map, crafting | character, companions | market, council, crime | books: chronicle and what lies outside the hub
##
## The window (res://ui/kit/ui_window.gd) is at most 1180 x 780 du (the map 1480 x 850), centred in the safe frame over a 45% scrim,
## so the world stays visible around it. Its head is one row: seven sections and Close. A section of several pages names them over
## the page (Character: Character, Companions); "Books" is a shelf with one line for each. In a window too small for the seven names
## the head is Q, the page's name, E, Close, and the name opens the list of all pages. The window wears the page's realm
## material (forge_iron or manuscript), or the page's culture skin where the page belongs to a place.
##
## Guarantees:
##   - Tab order and hotkeys never change with the skin.
##   - InputMap / InputBinder actions only (no raw key checks); the cursor goes through MouseCaptureOwner, never Input.mouse_mode.
##   - No player singletons: slot 0 and slot 1 can each own a host with no shared state.

signal screen_opened(player_slot: int, screen_id: StringName)
signal screen_closed(player_slot: int, prev_screen_id: StringName)
signal skin_updated(player_slot: int, screen_id: StringName, skin_id: String)
## The hub's way to the Chronicle Book and the Worldline (lane b-pad): the header buttons, menu_secondary (X / R)
## and menu_tertiary (Y / F). The buttons show only while a scene listens (the valley does).
signal chronicle_book_requested(player_slot: int)
signal worldline_requested(player_slot: int)
## The hub's way to the Realm Ledger (game/ui/ledger/): the header button, shown only while a scene listens.
signal ledger_requested(player_slot: int)
## The hub's way to the World Codex (G-47, release-reachable): the header button, shown only while a scene listens.
signal codex_requested(player_slot: int)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const UiWindow := preload("res://ui/kit/ui_window.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const PadNav := preload("res://ui/kit/pad_nav.gd")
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
	&"journal", &"inventory", &"map", &"crafting", &"character", &"companions", &"market", &"council", &"crime", &"chronicle",
]
## The head's words, and the pages under each. The first page is the one its word opens.
const SECTIONS: Array[Dictionary] = [
	{"id": "journal", "label": "screen.hub.journal", "pages": [&"journal"]},
	{"id": "inventory", "label": "screen.hub.pack", "pages": [&"inventory"]},
	{"id": "map", "label": "screen.hub.map", "pages": [&"map"]},
	{"id": "crafting", "label": "screen.hub.crafting", "pages": [&"crafting"]},
	{"id": "character", "label": "screen.hub.character", "pages": [&"character", &"companions"]},
	{"id": "realm", "label": "screen.hub.realm", "pages": [&"market", &"council", &"crime"]},
	{"id": "books", "label": "screen.hub.books", "pages": [&"books", &"chronicle"]},  # theme-lint: ok (page ids and skin sheets, not words)
]
## Where a section's leaves are more than its pages: one row in the head, and the pages keep none of their own. [id, page, tab, label];
## the last two stand there only when he has somebody, or a house, to show (_leaf_there).
const LEAVES := {"character": [["you", &"character", &"overview", "screen.character.tab_overview"], ["skills", &"character", &"skills", "screen.character.tab_skills"],
	["standing", &"character", &"standing", "screen.character.tab_standing"], ["companions", &"companions", &"companions", "screen.hub.companions"],
	["houses", &"companions", &"properties", "sheet.page.group.houses"]]}
## Two leaves that are lists of doors and no pages of their own: the shelf of books, and every page there is.
const SHELVES: Array[StringName] = [&"books", &"contents"]  # theme-lint: ok (page ids and skin sheets, not words)

## Largest window (spec 3.7); it shrinks to the safe canvas on smaller canvases and the pages scroll.
const SCREEN_TYPES := {
	&"journal": JournalScreenT, &"inventory": InventoryScreenT, &"map": MapScreenT, &"market": MarketScreenT,
	&"crafting": CraftingScreenT, &"chronicle": ChronicleViewerScreenT, &"character": CharacterScreenT,
	&"companions": CompanionsPropertyScreenT, &"council": BankingCouncilScreenT, &"crime": CrimeStatusScreenT,
}
const ShelfT := preload("res://ui/screens/books_shelf.gd")
const BIND_BEFORE_TREE: Array[StringName] = [&"crafting"]
## Pages whose _ensure_ui needs no tree (prebuild_step makes their controls a step before adding them).
const UI_BEFORE_TREE: Array[StringName] = [&"crafting"]
const WINDOW_MAX_SIZE := Vector2(1180, 780)
## The map alone may be larger: the other pages are read, and longer lines would not help them; the map is looked at, and
## its chart shall have three quarters of the page beside its column of words.
const MAP_MAX_SIZE := Vector2(1480, 850)
const SCRIM_ALPHA := 0.45
## The one frame every page is shown in. The window, its header and its tab row are this material on all ten
## tabs and never move or change size between them; only the page area inside follows the page.
const WINDOW_MATERIAL := "forge_iron"  # theme-lint: ok (page ids and skin sheets, not words)
## Realm material per page: worked goods on forged iron, written things on the manuscript page.
const SCREEN_MATERIALS := {
	&"journal": "manuscript", &"inventory": "forge_iron", &"map": "manuscript", &"market": "forge_iron",  # theme-lint: ok (page ids and skin sheets, not words)
	&"crafting": "forge_iron", &"chronicle": "manuscript", &"character": "forge_iron",  # theme-lint: ok (page ids and skin sheets, not words)
	&"companions": "forge_iron", &"council": "manuscript", &"crime": "manuscript",  # theme-lint: ok (page ids and skin sheets, not words)
	&"books": "manuscript", &"contents": "manuscript",  # theme-lint: ok (page ids and skin sheets, not words)
}

const TAB_SPECS: Array[Dictionary] = [
	{"id": &"journal", "tier": 1, "label": "screen.hub.journal", "action": &"open_journal", "aliases": [&"ui_journal"]},
	{"id": &"inventory", "tier": 1, "label": "screen.hub.inventory", "action": &"open_inventory", "aliases": [&"ui_inventory"]},
	{"id": &"map", "tier": 1, "label": "screen.hub.map", "action": &"open_map", "aliases": [&"ui_map"]},
	{"id": &"market", "tier": 1, "label": "screen.hub.market", "action": &"open_market", "aliases": [&"ui_market"]},
	{"id": &"crafting", "tier": 1, "label": "screen.hub.crafting", "action": &"open_crafting", "aliases": [&"ui_crafting"]},
	{"id": &"chronicle", "tier": 1, "label": "screen.hub.chronicle", "action": &"open_chronicle", "aliases": [&"ui_chronicle"]},
	{"id": &"character", "tier": 2, "label": "screen.hub.character", "action": &"open_character", "aliases": [&"ui_character"]},
	{"id": &"companions", "tier": 2, "label": "screen.hub.companions", "action": &"open_companions", "aliases": [&"ui_companions"]},
	{"id": &"council", "tier": 2, "label": "screen.hub.council", "action": &"open_council", "aliases": [&"ui_council"]},
	{"id": &"crime", "tier": 2, "label": "screen.hub.crime", "action": &"open_crime", "aliases": [&"ui_crime"]},
]

const CLOSE_ACTIONS: Array[StringName] = [&"menu_back", &"ui_cancel"]
const PREV_TAB_ACTIONS: Array[StringName] = [&"menu_tab_prev", &"ui_tab_prev"]
const NEXT_TAB_ACTIONS: Array[StringName] = [&"menu_tab_next", &"ui_tab_next"]
const BOOK_ACTIONS: Array[StringName] = [&"menu_secondary"]
const WORLDLINE_ACTIONS: Array[StringName] = [&"menu_tertiary"]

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
## When true the host holds a MouseCaptureOwner reason while a screen is open (never writes Input.mouse_mode).
var manage_mouse_mode: bool = true
var input_enabled: bool = true
## Embedded in another layout (contact sheets): no scrim, the window fills the host's own rect.
var embed_mode: bool = false
## Pages that wear their culture skin instead of the realm material (they belong to a place, not to the
## player). A dark place puts every page in the dark skin.
var culture_skinned_screens: Array[StringName] = []

## Culture skin of the open page (UiSkin resolution; unchanged by the window's material).
var active_skin_id: String = "hearthfolk"
var active_rot_ground: bool = false
var active_theme: Theme = null
## The Theme the window and the open page are drawn with.
var window_theme: Theme = null

## P1 perf: the ten pages are built on first use (first open, or first access from code), not with the host: they
## were about a third of a second of every HUD's build (the valley's load and the inn's door). Calls made to a page
## before it exists (bind, set_player_slot) are kept and replayed in order when it is built (_defer).
var journal_screen: JournalScreen:
	get:
		return _scr(&"journal") as JournalScreen
var inventory_screen: InventoryScreen:
	get:
		return _scr(&"inventory") as InventoryScreen
var map_screen: MapScreen:
	get:
		return _scr(&"map") as MapScreen
var market_screen: MarketScreen:
	get:
		return _scr(&"market") as MarketScreen
var crafting_screen: CraftingScreen:
	get:
		return _scr(&"crafting") as CraftingScreen
var chronicle_screen: ChronicleViewerScreen:
	get:
		return _scr(&"chronicle") as ChronicleViewerScreen
var character_screen: CharacterScreen:
	get:
		return _scr(&"character") as CharacterScreen
var companions_screen: CompanionsPropertyScreen:
	get:
		return _scr(&"companions") as CompanionsPropertyScreen
var council_screen: BankingCouncilScreen:
	get:
		return _scr(&"council") as BankingCouncilScreen
var crime_screen: CrimeStatusScreen:
	get:
		return _scr(&"crime") as CrimeStatusScreen

var _open: bool = false
var _active_screen_id: StringName = &""
var _ui_built: bool = false
var _m7_tabs_active: bool = true
var _m7_bound: bool = false
var _m7_tabs_explicit: bool = false

var _input_binder: InputBinder = null
var _command_bus: CommandBus = null
var _actor_id: int = 0
var _seq_provider: Callable = Callable()

var _win: UiWindow
var _prev_btn: Button
var _next_btn: Button
var _name_btn: Button
var _words: HBoxContainer                # the pages of the open section
var _words_row: HBoxContainer
var _word_buttons: Dictionary = {}       # StringName -> Button
var _leaf_buttons: Dictionary = {}       # a leaf of LEAVES -> Button
var _prog_now: ProgressionWorld = null
var _sub_lbl: Label                      # what the page says of itself in one line, at the end of that row
var _tab_glyphs: int = -1
const UiKeyCapGlyphs := preload("res://ui/kit/ui_keycap.gd")
var _content_stack: Control
var _page_scroll: ScrollContainer
var _page_ground: PanelContainer
var _tab_buttons: Dictionary = {}        # section id -> Button (the head's words)
var _screens: Dictionary = {}            # StringName -> Control (built pages only)
var _pending: Dictionary = {}            # StringName -> {key: Callable(page)} in order, for pages not built yet
var _culture: Dictionary = {}            # StringName -> {skin: String, rot: bool, theme: Theme}
var _page_themes: Dictionary = {}        # StringName -> Theme
var _shown_title: String = ""
var _shown_subtitle: String = ""
var _floor_dirty: bool = false


func _ready() -> void:
	name = "PlayerScreensHost"
	rotation = 0.0
	_ensure_ui()
	_apply_embed_layout()
	_sync_visibility()
	if not resized.is_connected(_apply_embed_layout):
		resized.connect(_apply_embed_layout)


func _enter_tree() -> void:
	var tree := get_tree()
	if tree != null and not tree.node_added.is_connected(_on_tree_node_added):
		tree.node_added.connect(_on_tree_node_added)


func _exit_tree() -> void:
	var tree := get_tree()
	if tree != null and tree.node_added.is_connected(_on_tree_node_added):
		tree.node_added.disconnect(_on_tree_node_added)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n: Variant in _pre_made.values():     # prebuilt pages never added: freed with us (0 orphans)
			if is_instance_valid(n):
				(n as Node).free()
		_pre_made.clear()


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotation = 0.0

	_win = UiWindow.new()
	_win.name = "HubWindow"
	_win.configure({
		extra_below = true, scroll_when_low = true,
		realm_material = WINDOW_MATERIAL, max_size = WINDOW_MAX_SIZE, tabs_as = WINDOW_MAX_SIZE, dock = UiWindow.DOCK_CENTER,
		scrim_alpha = 0.0 if embed_mode else SCRIM_ALPHA, text_scale = text_scale, show_close = true, close_text = ScreenWords.w("screen.hub.close"),
		reserve_subtitle = true, title_lines = 2,
	})
	add_child(_win)
	_win.content()
	_win.close_requested.connect(close)
	_win.tab_selected.connect(_on_window_tab_selected)

	var tabs: Array = []
	for sec: Dictionary in SECTIONS:
		tabs.append({"id": String(sec["id"]), "text": ScreenWords.w(String(sec["label"]))})
	_win.set_tabs(tabs, "journal")
	for ch in _win.tab_row.get_children():
		var tb := ch as Button
		if tb != null and not tb.is_queued_for_deletion():
			var tid := String(tb.get_meta(&"tab_id", ""))
			tb.name = "HostTab_%s" % tid
			tb.autowrap_mode = TextServer.AUTOWRAP_OFF
			_tab_buttons[tid] = tb
	_prev_btn = _head_key("TabPrevKey", -1)
	_next_btn = _head_key("TabNextKey", 1)
	_name_btn = Button.new()
	_name_btn.name = "PageName"
	_name_btn.focus_mode = Control.FOCUS_ALL
	_name_btn.pressed.connect(func() -> void: open_screen(&"contents"))
	_win.head_in_one_row(_prev_btn, _next_btn, _name_btn)

	# Page stack: a plain Control, so a page's minimum size can never push the window past its maximum.
	_content_stack = Control.new()
	_content_stack.name = "ScreenStack"
	_content_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_stack.clip_contents = true
	_content_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The page area: one rectangle for every page, wearing the ground of the page that is shown.
	_page_ground = PanelContainer.new()
	_page_ground.name = "PageGround"
	_page_ground.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_ground.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_ground.clip_contents = true
	_win.content().add_child(_page_ground)
	# Larger text: a page taller than the window scrolls in it (focus and the right stick move it) instead of losing its
	# foot. While the page fits, the scroll does nothing and shows no bar.
	_page_scroll = (load("res://ui/kit/outer_scroll.gd") as GDScript).new() as ScrollContainer
	_page_scroll.name = "PageScroll"
	_page_scroll.custom_minimum_size.y = PAGE_KEEP_H
	_page_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var page_col := VBoxContainer.new()
	page_col.name = "PageColumn"
	page_col.add_theme_constant_override(&"separation", 4)
	_page_ground.add_child(page_col)
	_words_row = HBoxContainer.new()
	_words_row.name = "SectionRow"
	_words_row.add_theme_constant_override(&"separation", 14)
	_words_row.visible = false
	page_col.add_child(_words_row)
	_words = HBoxContainer.new()
	_words.name = "SectionWords"
	_words.add_theme_constant_override(&"separation", 14)
	_words_row.add_child(_words)
	for sec: Dictionary in SECTIONS:
		for leaf: Array in LEAVES.get(String(sec["id"]), []):
			var lb := Button.new()
			lb.name = "Leaf_%s" % leaf[0]
			lb.text = ScreenWords.w(String(leaf[3]))
			lb.pressed.connect(open_leaf.bind(leaf[1], leaf[2]))
			_words.add_child(lb)
			_leaf_buttons[leaf[0]] = lb
		if (sec["pages"] as Array).size() < 2 or LEAVES.has(sec["id"]):
			continue
		for sid: StringName in sec["pages"]:
			var wb := Button.new()
			wb.name = "Word_%s" % sid
			wb.text = _tab_label(sid)
			wb.pressed.connect(open_screen.bind(sid))
			_words.add_child(wb)
			_word_buttons[sid] = wb
	_sub_lbl = Label.new()
	_sub_lbl.name = "PageSubtitle"
	_sub_lbl.theme_type_variation = &"SubtitleLabel"
	_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words_row.add_child(_sub_lbl)
	page_col.add_child(_page_scroll)
	_page_scroll.add_child(_content_stack)

	_screens = {}

	_apply_embed_layout()
	_apply_all_skins()


## Q and E in the head: the keys that turn the page, and the mouse's way to do it.
func _head_key(node_name: String, step: int) -> Button:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_ALL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: cycle_tab(step))
	return b


## A page the theme's town has; the shelves are lists of what there is and always there.
static func _offers(sid: StringName) -> bool:
	return sid in SHELVES or ThemeTown.offers("page:" + String(sid))


static func section_of(sid: StringName) -> String:
	for sec: Dictionary in SECTIONS:
		if sid in (sec["pages"] as Array):
			return String(sec["id"])
	return ""


## The pages behind one word of the head that are there now. A shelf with one book on it is that book.
func _pages_of(section: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for sec: Dictionary in SECTIONS:
		if String(sec["id"]) == section:
			var order := get_tab_order()
			for sid: StringName in sec["pages"]:
				if sid == &"books" and shelf_lines().size() > 1 or sid in order:  # theme-lint: ok (page ids and skin sheets, not words)
					out.append(sid)
	return out


## What stands on the shelf: one line for each book that answers.
func shelf_lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if &"chronicle" in get_tab_order():
		out.append({"id": "chronicle", "node": "HubChronicleButton", "title": _tab_label(&"chronicle"), "says": ScreenWords.w("screen.hub.shelf_chronicle"), "press": open_screen.bind(&"chronicle")})
	for l: Array in [["book", "HubBookButton", "screen.hub.chronicle_book", "screen.hub.shelf_book", chronicle_book_requested, request_chronicle_book, &"menu_secondary"],  # theme-lint: ok (page ids and skin sheets, not words)
			["worldline", "HubWorldlineButton", "screen.hub.worldline", "screen.hub.shelf_worldline", worldline_requested, request_worldline, &"menu_tertiary"],
			["ledger", "HubLedgerButton", "ledger.hub_button", "ledger.hub_button_hint", ledger_requested, request_ledger, &""],
			["codex", "HubCodexButton", "hub.codex_button", "screen.hub.shelf_codex", codex_requested, request_codex, &""]]:
		if (l[4] as Signal).get_connections().is_empty():
			continue
		out.append({"id": l[0], "node": l[1], "title": UiPanelModel.shared_strings().tr_key(l[2]), "says": UiPanelModel.shared_strings().tr_key(l[3]), "press": l[5],
			"key": _device_action_label(l[6], "") if l[6] != &"" else ""})
	return out


## Every page of the whole book, one line each.
func contents_lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sec: Dictionary in SECTIONS:
		for sid: StringName in _pages_of(String(sec["id"])):
			if sid != &"books" and sid != &"chronicle":  # theme-lint: ok (page ids and skin sheets, not words)
				out.append({"id": String(sid), "node": "Contents_%s" % sid, "title": _tab_label(sid), "press": open_screen.bind(sid)})
	out.append_array(shelf_lines())
	return out


## The page `sid`, built now if it is not yet (null for an unknown id).
func _scr(sid: StringName, opening := false) -> Control:
	if _screens.has(sid):
		if _undressed.erase(sid):
			_apply_skin_one(sid)
			_floor_dirty = true
		_fill_held(sid, opening)
		return _screens[sid] as Control
	if not SCREEN_TYPES.has(sid) and not sid in SHELVES:
		return null
	var t0 := Time.get_ticks_usec()
	_ensure_ui()
	var scr: Control = _pre_made.get(sid, null) as Control
	_pre_made.erase(sid)
	if scr == null:
		scr = ShelfT.new() if sid in SHELVES else (SCREEN_TYPES[sid] as Script).new()
	if sid in SHELVES:
		scr.name = "Shelf_%s" % sid
		scr.set("title", _tab_label(sid))
		scr.set("lines", shelf_lines if sid == &"books" else contents_lines)  # theme-lint: ok (page ids and skin sheets, not words)
	_screens[sid] = scr
	if "page_material" in scr:
		scr.set("page_material", String(SCREEN_MATERIALS[sid]))
	scr.anchor_right = 1.0
	scr.anchor_bottom = 1.0
	scr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scr.visible = false
	scr.rotation = 0.0
	var calls: Array = (_pending.get(sid, {}) as Dictionary).values()
	_pending.erase(sid)
	if sid in BIND_BEFORE_TREE:
		# The Crafting page's _ready loads a CraftingData of its own when it has none yet (about 0.1 s): bound
		# first, it uses the ledger's.
		for c: Callable in calls:
			c.call(scr)
		calls = []
	var tp := Time.get_ticks_usec()
	page_build_ms[String(sid) + ".pre"] = (tp - t0) / 1000.0
	_content_stack.add_child(scr)
	var at := 0
	for o: StringName in SCREEN_ORDER:
		if o == sid:
			break
		if _screens.has(o):
			at += 1
	_content_stack.move_child(scr, at)
	_adopt_page(sid)
	_wire_page(sid, scr)
	scr.set("viewport_h_override", viewport_h_override)
	page_build_ms[String(sid) + ".tree"] = (Time.get_ticks_usec() - tp) / 1000.0
	tp = Time.get_ticks_usec()
	for c: Callable in calls:
		c.call(scr)
	page_build_ms[String(sid) + ".calls"] = (Time.get_ticks_usec() - tp) / 1000.0
	_apply_skin_one(sid)
	_sync_host_skin_to_active()
	_sync_tab_bar()
	_floor_dirty = true
	page_build_ms[sid] = (Time.get_ticks_usec() - t0) / 1000.0
	return scr


## The pages a player opens first, built while the loading card is still up (living_valley.gd, the end of its HUD).
func build_first() -> void:
	if planted_asleep:
		return
	for sid: StringName in PREBUILD_FIRST:
		var t := Time.get_ticks_usec()
		_scr(sid)
		LoadTrace.add("hud.page_" + String(sid), t)


## P1 perf: the other pages are built behind play, a half page a step (the node, then the page in the tree, bound and
## skinned), one step every PREBUILD_EVERY_S once he has stood in the world for PREBUILD_AFTER_S, so that no first
## opening builds one. True when every page is built.
func prebuild_step() -> bool:
	for sid: StringName in PREBUILD_ORDER:
		if _screens.has(sid) or not ThemeTown.offers("page:" + String(sid)):      # B5: a page the theme's town has not is never opened
			continue
		if not _pre_made.has(sid):
			var t := Time.get_ticks_usec()
			var scr: Control = (SCREEN_TYPES[sid] as Script).new()
			if sid in UI_BEFORE_TREE:
				scr.call(&"_ensure_ui")
			_pre_made[sid] = scr
			page_build_ms[String(sid) + ".node"] = (Time.get_ticks_usec() - t) / 1000.0
		else:
			_scr(sid)
		return false
	if not _book_ahead and _screens.has(&"journal") and ThemeTown.offers("page:journal.chronicle"):
		_book_ahead = true
		journal_screen.get_chronicle_summary()          # the last piece: the book behind the journal's chronicle tab
		return false
	return true


## The next piece now, whatever the clock says (RealmLauncher, in the frames the loading card waits for the ground).
func build_one_more() -> void:
	if prebuild_idle and not _pb_done and not planted_asleep:
		_pb_left = PREBUILD_AFTER_S        # what is left when the card lifts waits as before, and never two in one frame
		_pb_done = prebuild_step()


const PREBUILD_AFTER_S := 30.0
const PREBUILD_EVERY_S := 2.0
const PREBUILD_FIRST: Array[StringName] = [&"journal", &"inventory", &"map"]
## Tests only (test_pages_ahead --planted): the builder sleeps, as it did while the window was closed.
static var planted_asleep := false
const PREBUILD_ORDER: Array[StringName] = [&"journal", &"inventory", &"map", &"character", &"market", &"chronicle",
	&"companions", &"council", &"crime", &"crafting"]
var prebuild_idle := true          # false: pages are built only when first used
var page_build_ms := {}            # page -> ms its build took (and "<page>.node" for the prebuilt node)
var _pre_made := {}                # page -> its node, made by prebuild_step and not in the tree yet
var _pb_left := PREBUILD_AFTER_S   # seconds to the next step
var _pb_done := false
var _book_ahead := false


## Runs `call` on the page now if it is built, else when it is.
## A page not opened yet keeps one waiting call per `key`, the newest: a bind replaces the bind before it. (They all
## waited, and each held the world it was made for: every loaded save left the whole old Chronicle behind.)
func _defer(sid: StringName, call: Callable, key: String = "") -> void:
	if _screens.has(sid):
		call.call(_screens[sid])
		return
	if not _pending.has(sid):
		_pending[sid] = {}
	var waiting: Dictionary = _pending[sid]
	if key == "":
		_unkeyed += 1
		key = "#%d" % _unkeyed
	waiting.erase(key)                      # and goes to the end: later calls run later
	waiting[key] = call


var _unkeyed := 0


## Public _defer: runs `call` (taking the page) now if the page is built, else when it is built. Give a `key` to a call that
## is made again and again: only its newest waits.
func with_screen(sid: StringName, call: Callable, key: String = "") -> void:
	_defer(sid, call, key)


## Fills a page the player may not be looking at: now if he is, else when somebody next asks for the page (open_screen, or a
## `*_screen` getter); only the newest call of a `key` waits. On a new day the map, the chronicle and the market were made again
## behind his back, 0.7 s in one frame, and opening one makes it again in any case.
func fill_screen(sid: StringName, call: Callable, key: String) -> void:
	if not _screens.has(sid) or (_open and _active_screen_id == sid) or planted_fill_at_once:
		_defer(sid, call, key)
		return
	if not _held.has(sid):
		_held[sid] = {}
	var waiting: Dictionary = _held[sid]
	waiting.erase(key)
	waiting[key] = call


## `opening`: open_screen makes the page itself, once, when all of it lies there.
func _fill_held(sid: StringName, opening := false) -> void:
	if not _held.has(sid):
		return
	var calls: Array = (_held[sid] as Dictionary).values()
	_held.erase(sid)
	var page: Control = _screens[sid]
	page.set(&"held", true)
	for c: Callable in calls:
		c.call(page)
	page.set(&"held", false)
	if not opening or not ThemeTown.offers("page:" + String(sid)):
		page.call(&"refresh")


var _undressed := {}               # pages built and closed whose dress is of the place he was in before
## Tests only: closed pages are dressed on the spot, as before.
static var planted_dress_at_once := false
var _held := {}                    # page -> key -> what fills it when it is next asked for
## Tests only: closed pages are filled on the spot, as before.
static var planted_fill_at_once := false


## True when the page has been built (tests, the perf probe).
func is_screen_built(sid: StringName) -> bool:
	return _screens.has(sid)


## Cross-page navigation and live sync: each page's own signals (the page they name is built when they fire).
func _wire_page(sid: StringName, scr: Control) -> void:
	match sid:
		&"journal":
			var js := scr as JournalScreen
			js.show_on_map_requested.connect(func(_slot: int, site: int, _qid: String) -> void:
				open_screen(&"map")
				if site != 0:
					map_screen.select_site(site)
			)
			js.open_chronicle_requested.connect(func(_slot: int, site: int) -> void:
				if site != 0:
					chronicle_screen.set_settlement(site)
				open_screen(&"chronicle")
			)
		&"map":
			(scr as MapScreen).close_asked.connect(close)
			(scr as MapScreen).places_read = func(slot: int) -> Array:
				var by: Callable = journal_screen.places_read
				return by.call(slot) if by.is_valid() else []
		&"crafting":
			(scr as CraftingScreen).item_crafted.connect(func(_slot: int, _item: ItemModel) -> void:
				if _screens.has(&"inventory"):
					inventory_screen.refresh()
			)
		&"character":
			(scr as CharacterScreen).promotion_requested.connect(func(_slot: int, _fid: String, _res: Dictionary) -> void:
				if _screens.has(&"council"):
					council_screen.refresh()
			)
			(scr as CharacterScreen).place_asked.connect(func(_slot: int, site: int) -> void:
				open_screen(&"map")
				map_screen.select_site(site)
			)
			(scr as CharacterScreen).leaf_turned.connect(_sync_leaves)
		&"council":
			(scr as BankingCouncilScreen).council_vote_cast.connect(func(_slot: int, _fid: String, _mid: String, _v: String, _res: Dictionary) -> void:
				if _screens.has(&"character"):
					character_screen.refresh()
			)
		&"crime":
			(scr as CrimeStatusScreen).fine_paid.connect(func(_slot: int, _jur: String, _amt: int, _res: Dictionary) -> void:
				if _screens.has(&"market"):
					market_screen.refresh()
			)


func set_embed_mode(enabled: bool) -> void:
	embed_mode = enabled
	_ensure_ui()
	_apply_embed_layout()


func _apply_embed_layout() -> void:
	if not _ui_built or _win == null:
		return
	_win.set_scrim_alpha(0.0 if embed_mode else SCRIM_ALPHA)
	if embed_mode and _win.panel != null:
		_win.panel.position = Vector2.ZERO
		_win.panel.size = size


var _wide_seen := 0.0
## What the page keeps under the header and the tabs; on a canvas with less than that the window scrolls.
const PAGE_KEEP_H := 200.0

## Room, in lines of text, that a page's list or pane keeps when the page is too tall for the window.
const PANE_KEEP_LINES := 5.0


## The page area is as tall as the shown page needs, never less than the window gives it: past that it scrolls. A list
## with its own scroll asks for no height, so in a crowded page it would be squeezed to nothing; it keeps some lines.
func _fit_page_height(rows_changed := true) -> void:
	if _content_stack == null or not _open:
		return
	var scr: Control = _screens.get(_active_screen_id, null) as Control
	if scr == null:
		return
	var keep := PANE_KEEP_LINES * 1.4 * float(Page.body_px(text_scale))
	var stack: Array[Node] = []
	if rows_changed:
		stack.append(scr)
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is ScrollContainer:
			var pane := n as ScrollContainer
			if not pane.has_meta(&"pane_min_h"):
				pane.set_meta(&"pane_min_h", pane.custom_minimum_size.y)
			pane.custom_minimum_size.y = maxf(float(pane.get_meta(&"pane_min_h")), keep)     # and back, when the text is made smaller
			continue
		for ch in n.get_children():
			if ch is Control:
				stack.append(ch)
	var most := scr.get_combined_minimum_size()
	for ch in scr.get_children():
		if ch is Control and (ch as Control).visible:
			most = most.max((ch as Control).get_combined_minimum_size())
	if _content_stack.size.x > 1.0 and most.x > _content_stack.size.x + 0.5 and (rows_changed or not is_equal_approx(most.x, _wide_seen)):
		_wide_seen = most.x
		Page.wrap_lines(scr)
	var need := most.y
	if not is_equal_approx(_content_stack.custom_minimum_size.y, need):
		_content_stack.custom_minimum_size.y = need


func set_input_binder(binder: InputBinder) -> void:
	_input_binder = binder
	_ensure_ui()
	_sync_tab_bar()


func set_m7_tabs_enabled(enabled: bool) -> void:
	_m7_tabs_explicit = true
	_m7_tabs_active = enabled
	_ensure_ui()
	_sync_tab_bar()


func are_m7_tabs_enabled() -> bool:
	return _m7_tabs_active


func get_screen(screen_id: StringName) -> Control:
	_ensure_ui()
	return _scr(screen_id)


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

	var ps := player_slot
	var oc := origin_culture
	var sc := settlement_culture
	var dk := is_dark_place
	var rs := is_rot_site
	var bus := _command_bus
	var aid := _actor_id
	var seqp := _seq_provider
	_defer(&"journal", func(s: Control) -> void: (s as JournalScreen).bind(ps, quest_log, notice_feed, chronicle, setl_id, oc, dk, rs), "bind")
	var gear_host: Object = ctx.get("gear_host", null)
	_defer(&"inventory", func(s: Control) -> void:
		(s as InventoryScreen).gear_host = gear_host
		(s as InventoryScreen).bind(ps, ledger, bus, aid, oc, dk, rs, seqp), "bind")
	_defer(&"map", func(s: Control) -> void: (s as MapScreen).bind(ps, notice_feed, chronicle, sites, oc, dk, rs, travel_cb, bus, aid, seqp), "bind")
	_defer(&"market", func(s: Control) -> void: (s as MarketScreen).bind(ps, ledger, market_st, chronicle, notice_feed, bus, aid, sc, dk, rs, seqp), "bind")
	_defer(&"crafting", func(s: Control) -> void:
		if chronicle != null and chronicle.has_method(&"get_year"):
			(s as CraftingScreen).bench_year = int(chronicle.call(&"get_year"))
			for st_v: Variant in chronicle.call(&"get_settlements"):
				if int((st_v as Dictionary).get("id", 0)) == setl_id:
					(s as CraftingScreen).bench_place = String((st_v as Dictionary).get("name", ""))
		(s as CraftingScreen).bind(ps, ledger, cdata, bus, aid, eff_craft_cult, dk, rs, craft_station, seqp, req_mats), "bind")
	_defer(&"chronicle", func(s: Control) -> void: (s as ChronicleViewerScreen).bind(ps, chronicle, setl_id, quest_log, eff_writer_cult, dk, rs), "bind")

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

	_prog_now = progression_world
	var ps := player_slot
	var oc := origin_culture
	var dk := is_dark_place
	var rs := is_rot_site
	var bus := _command_bus
	var aid := _actor_id
	var seqp := _seq_provider
	var trees_fn: Callable = extra_ctx.get("skill_trees", Callable()) if extra_ctx.get("skill_trees") is Callable else Callable()
	var sheet_fn: Callable = extra_ctx.get("character_sheet", Callable()) if extra_ctx.get("character_sheet") is Callable else Callable()
	_defer(&"character", func(s: Control) -> void:
		(s as CharacterScreen).sheet_fn = sheet_fn            # cloud SK: who he is and how he is, in words
		(s as CharacterScreen).skill_trees_fn = trees_fn      # cloud SK: attribute points and perk choices
		(s as CharacterScreen).bind(ps, progression_world, oc, dk, rs, bus, aid, extra_honours, promote_cb, seqp), "bind")
	_defer(&"companions", func(s: Control) -> void: (s as CompanionsPropertyScreen).bind(
		ps, progression_world, oc, dk, rs, bus, aid, stewardship, cbs, seqp), "bind")
	var realm_fn: Callable = extra_ctx.get("realm_treasury", Callable()) if extra_ctx.get("realm_treasury") is Callable else Callable()
	_defer(&"council", func(s: Control) -> void:
		(s as BankingCouncilScreen).realm_treasury_fn = realm_fn
		(s as BankingCouncilScreen).bind(ps, econ, progression_world, pol, eff_setl, dk, rs, travel, bus, aid, cbs, seqp), "bind")
	_defer(&"crime", func(s: Control) -> void: (s as CrimeStatusScreen).bind(
		ps, cc_session, eff_jur, dk, rs, bus, aid, cbs, seqp), "bind")

	_apply_all_skins()


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	_ensure_ui()
	player_slot = p_slot
	if p_actor_id >= 0:
		_actor_id = p_actor_id
	_defer(&"journal", func(s: Control) -> void: s.call(&"set_player_slot", p_slot), "slot")
	_defer(&"map", func(s: Control) -> void: s.call(&"set_player_slot", p_slot), "slot")
	_defer(&"chronicle", func(s: Control) -> void: s.call(&"set_player_slot", p_slot), "slot")
	for sid: StringName in [&"inventory", &"market", &"crafting", &"character", &"companions", &"council", &"crime"]:
		_defer(sid, func(s: Control) -> void: s.call(&"set_player_slot", p_slot, p_actor_id), "slot")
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
	_apply_all_skins(true)


func open_screen(screen_id: StringName) -> bool:
	_ensure_ui()
	if _scr(screen_id, true) == null or not _offers(screen_id):   # B5: a page the theme's town has not
		return false
	var was_open: bool = _open
	_open = true
	_active_screen_id = screen_id

	for sid: StringName in _screens:
		(_screens[sid] as Control).visible = (sid == screen_id)

	_win.resize_to(MAP_MAX_SIZE if screen_id == &"map" else WINDOW_MAX_SIZE)
	_restore_page_theme(screen_id)
	if not was_open and _screens[screen_id].has_method(&"open_anew"):
		_screens[screen_id].call(&"open_anew")
	(_screens[screen_id] as Control).call("refresh")
	_adopt_page(screen_id)
	_give_room()

	_sync_host_skin_to_active()
	_sync_tab_bar()
	_sync_visibility()
	_apply_embed_layout()
	_fit_page_height()
	_page_scroll.scroll_vertical = 0
	_floor_dirty = true

	if not was_open and manage_mouse_mode and not DisplayServer.get_name().to_lower().contains("headless"):
		MouseCaptureOwner.hold(self, &"screen", true, player_slot)

	focus_active_page.call_deferred()
	screen_opened.emit(player_slot, screen_id)
	return true


## A leaf of the head's row: its page, turned to its tab.
func open_leaf(sid: StringName, tab: StringName) -> void:
	open_screen(sid)
	(_screens[sid] as Control).call(&"select_tab", tab)
	_sync_leaves()


func _leaf_there(id: String) -> bool:
	if not id in ["companions", "houses"]:
		return true
	if _active_screen_id == &"companions" and id == _leaf_now():
		return true                      # he asked for it by its key: the row says where he is
	if _prog_now == null or not &"companions" in get_tab_order():
		return false
	return not _prog_now.companion_party.get_party(player_slot).is_empty() if id == "companions" else not _prog_now.property_deeds.get_slot_deeds(player_slot).is_empty()


func _leaf_now() -> String:
	var scr := _screens.get(_active_screen_id, null) as Control
	for leaf: Array in LEAVES.get(section_of(_active_screen_id), []):
		if leaf[1] == _active_screen_id and scr != null and scr.call(&"get_active_tab") == leaf[2]:
			return String(leaf[0])
	return "companions" if _active_screen_id == &"companions" else ""


func _sync_leaves() -> void:
	var rows: Array = LEAVES.get(section_of(_active_screen_id), [])
	var now := _leaf_now()
	for id: String in _leaf_buttons:
		var b: Button = _leaf_buttons[id]
		var mine := rows.filter(func(l: Array) -> bool: return l[0] == id)
		b.visible = not mine.is_empty() and _leaf_there(id)
		if b.visible:
			b.text = ScreenWords.w(String((mine[0] as Array)[3]))
			Page.word_tab(b, window_theme, text_scale, id == now)


## Puts keyboard / gamepad focus on the open page: its first enabled control (never a text field), else the page's
## own tab. Returns the control that took focus.
func focus_active_page() -> Control:
	if not _open or not is_inside_tree() or not is_visible_in_tree():
		return null
	var scr: Control = _screens.get(_active_screen_id, null) as Control
	PadNav.follow_focus_in(scr)          # B9: rows below the fold stay in the d-pad's reach
	var target := scr.call(&"first_keys") as Control if scr != null and scr.has_method(&"first_keys") else null
	if target == null and scr != null:
		target = PadNav.first_focusable(scr)
	if target == null:
		target = get_tab_button(_active_screen_id)
		if target != null and not target.is_visible_in_tree():
			target = null
	if target != null:
		target.grab_focus()
	return target


func has_focus_inside() -> bool:
	if not _open or not is_inside_tree():
		return false
	var fo := get_viewport().gui_get_focus_owner()
	return fo != null and _win != null and _win.is_ancestor_of(fo)


func request_chronicle_book() -> bool:
	if chronicle_book_requested.get_connections().is_empty():
		return false
	chronicle_book_requested.emit(player_slot)
	return true


func request_worldline() -> bool:
	if worldline_requested.get_connections().is_empty():
		return false
	worldline_requested.emit(player_slot)
	return true


func request_codex() -> bool:
	if codex_requested.get_connections().is_empty():
		return false
	codex_requested.emit(player_slot)
	return true


func request_ledger() -> bool:
	if ledger_requested.get_connections().is_empty():
		return false
	ledger_requested.emit(player_slot)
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
	for sid: StringName in _screens:
		(_screens[sid] as Control).visible = false
	var vp := get_viewport() if is_inside_tree() else null
	if vp != null:
		var fo := vp.gui_get_focus_owner()
		if fo != null and (fo == self or is_ancestor_of(fo)):
			fo.release_focus()
	_sync_visibility()

	MouseCaptureOwner.hold(self, &"screen", false, player_slot)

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
	var order: Array[StringName] = []
	for sec: Dictionary in SECTIONS:
		for sid: StringName in _pages_of(String(sec["id"])):
			if sid == &"companions" and sid != _active_screen_id and not _leaf_there("companions") and not _leaf_there("houses"):
				continue                                          # (he has nobody, and no house: no page to turn to)
			if sid != &"chronicle" or not &"books" in order:      # (the shelf stands for its books)
				order.append(sid)
	if order.is_empty():
		return &""
	if not _open:
		open_screen(order[0])
		return _active_screen_id
	var idx: int = order.find(_active_screen_id if _active_screen_id != &"chronicle" or not &"books" in order else &"books")
	if idx < 0:
		idx = 0 if delta > 0 else 1
		idx -= delta if _active_screen_id == &"contents" else 0
	var next_idx: int = posmod(idx + delta, order.size())
	open_screen(order[next_idx])
	return _active_screen_id


func get_tab_order() -> Array[StringName]:
	var order: Array[StringName] = SCREEN_ORDER.duplicate() if _m7_tabs_active else CORE_SCREEN_ORDER.duplicate()
	if ThemeTown.on():
		order.assign(order.filter(func(s: StringName) -> bool: return ThemeTown.offers("page:" + String(s))))
	return order


func get_all_screen_order() -> Array[StringName]:
	return SCREEN_ORDER.duplicate()


func get_hotkey_map() -> Dictionary:
	var out: Dictionary = {}
	var active_ids: Array[StringName] = get_tab_order()
	for spec: Dictionary in ScreenWords.said(TAB_SPECS):
		var sid: StringName = spec["id"]
		if sid in active_ids:
			out[sid] = _resolved_hotkey_label(spec)
	out[&"close"] = _resolved_action_label(&"menu_back", "")
	out[&"prev_tab"] = _resolved_action_label(&"menu_tab_prev", "")
	out[&"next_tab"] = _resolved_action_label(&"menu_tab_next", "")
	return out


func get_tab_button_texts() -> Array[String]:
	_ensure_ui()
	var out: Array[String] = []
	for sid: StringName in get_tab_order():
		out.append(get_tab_button(sid).text)
	return out


func get_tab_button(screen_id: StringName) -> Button:
	_ensure_ui()
	if screen_id == &"companions":
		return _leaf_buttons.get("companions", null) as Button
	return (_word_buttons.get(screen_id, null) if _word_buttons.has(screen_id) else _tab_buttons.get(String(screen_id), null)) as Button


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
		if _any_action_pressed(event, BOOK_ACTIONS) and request_chronicle_book():
			return true
		if _any_action_pressed(event, WORLDLINE_ACTIONS) and request_worldline():
			return true
		if _any_action_pressed(event, PadNav.SCROLL_UP_ACTIONS) or _any_action_pressed(event, PadNav.SCROLL_DOWN_ACTIONS):
			var dir := -1 if _any_action_pressed(event, PadNav.SCROLL_UP_ACTIONS) else 1
			if not PadNav.scroll_by(PadNav.find_scroll(_screens.get(_active_screen_id, null) as Control), dir):
				if not PadNav.scroll_by(_page_scroll, dir):      # the list is at its end: the page itself moves on, then the window
					PadNav.scroll_by(_win.column_scroll, dir)
			return true
		# A page rebuilt its rows under the focus: the next direction or accept puts focus back on the page.
		if not has_focus_inside() and _any_action_pressed(event, PadNav.NAV_ACTIONS):
			return focus_active_page() != null
		# B9: a direction Godot's focus search found nothing for: the nearest control of the window that way.
		var side := PadNav._side_of(event)
		if side >= 0 and has_focus_inside() and _win != null:
			PadNav.follow_focus_in(_screens.get(_active_screen_id, null) as Control)
			var nxt: Control = PadNav.nearest_toward(vp.gui_get_focus_owner(), PadNav.focusables(_win), side)
			if nxt != null:
				nxt.grab_focus()
				return true

	for spec: Dictionary in ScreenWords.said(TAB_SPECS):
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
	for scr: Control in _screens.values():   # pages built later take it in _scr()
		scr.set("viewport_h_override", viewport_h_override)


func _any_action_pressed(event: InputEvent, actions: Array[StringName]) -> bool:
	for act: StringName in actions:
		if InputMap.has_action(act) and event.is_action_pressed(act):
			return true
	return false


func _resolved_action_label(action_id: StringName, fallback: String) -> String:
	# The key or pad button the player has now (InputPrompt: InputMap + this slot's device); "(unbound: ...)" if none.
	if InputMap.has_action(action_id):
		return InputPrompt.key_for(action_id, player_slot)
	if _input_binder != null and _input_binder.has_action(String(action_id)):
		var eff: Dictionary = _input_binder.get_effective_binding(player_slot, String(action_id))
		var keys: Array = eff.get("keys", [])
		if not keys.is_empty():
			var lbl: String = InputBinder.human_label(String(keys[0])).to_upper()
			if lbl != "":
				return lbl
	return fallback if fallback != "" else InputPrompt.cap_text(action_id, false)


## The tab hint names the device in use: the pad's buttons (LB / RB) on a pad, else the bound keys.
func _device_action_label(action_id: StringName, fallback: String) -> String:
	if UiKeyCapGlyphs.pad_connected(player_slot):
		var t: String = UiKeyCapGlyphs.action_text(action_id, true)
		if t != "":
			return t
	return _resolved_action_label(action_id, fallback)


## The key itself on the head's two buttons; without one an arrow, for "(unbound: previous page)" would push the words off the row.
func _head_cap(action_id: StringName, arrow: String) -> String:
	var t := _device_action_label(action_id, "")
	return arrow if t == "" or t.begins_with("(") or t.length() > 9 else t


func _resolved_hotkey_label(spec: Dictionary) -> String:
	return _resolved_action_label(spec["action"] as StringName, "")


func _format_tab_text(spec: Dictionary) -> String:
	return "%s [%s]" % [String(spec["label"]), _resolved_hotkey_label(spec)]


## `closed_wait`: a page nobody looks at is dressed when it is next asked for (_scr). At each door and each wake all ten were
## dressed again in one frame. The journal is not left out: the closed window wears its skin (_sync_host_skin_to_active).
func _apply_all_skins(closed_wait := false) -> void:
	if not _ui_built:
		return
	for sid: StringName in _screens.keys():
		if closed_wait and not planted_dress_at_once and sid != &"journal" and not (_open and _active_screen_id == sid):
			_undressed[sid] = true
			continue
		_undressed.erase(sid)
		_apply_skin_one(sid)

	_sync_host_skin_to_active()
	_sync_tab_bar()
	_floor_dirty = true


## One page's culture skin (what _apply_all_skins does for each built page).
func _apply_skin_one(sid: StringName) -> void:
	var m_cult: String = settlement_culture if settlement_culture.strip_edges() != "" else origin_culture
	var c_cult: String = crafting_culture if crafting_culture.strip_edges() != "" else m_cult
	var w_cult: String = writer_culture if writer_culture.strip_edges() != "" else m_cult
	var j_cult: String = jurisdiction_culture if jurisdiction_culture.strip_edges() != "" else m_cult
	var cultures := {
		&"journal": origin_culture, &"inventory": origin_culture, &"map": origin_culture, &"market": m_cult,
		&"crafting": c_cult, &"chronicle": w_cult, &"character": origin_culture, &"companions": origin_culture,
		&"council": m_cult, &"crime": j_cult, &"books": w_cult, &"contents": origin_culture,
	}
	var scr: Control = _screens[sid]
	if "page_culture_skin" in scr:
		scr.set("page_culture_skin", sid in culture_skinned_screens)
	scr.call("apply_skin", String(cultures[sid]), is_dark_place, is_rot_site, text_scale, viewport_h_override)
	_capture_page_skin(sid)


## Reads the culture skin a page just resolved, then settles the Theme it is drawn with.
func _capture_page_skin(sid: StringName) -> void:
	var scr: Control = _screens[sid]
	var culture_theme: Theme = scr.get("active_theme") as Theme
	_culture[sid] = {
		"skin": String(scr.get("active_skin_id")),
		"rot": bool(scr.get("active_rot_ground")),
		"theme": culture_theme,
	}
	var page_theme: Theme = null
	if scr.has_method("page_theme"):
		page_theme = scr.call("page_theme") as Theme
	else:
		# A page that does not know the hub yet: hand it the page Theme where its own code looks for one.
		var use_culture: bool = (sid in culture_skinned_screens) or String(scr.get("active_skin_id")) == "dark"
		page_theme = Page.resolve_theme(String(SCREEN_MATERIALS[sid]), use_culture, culture_theme, text_scale)
		if page_theme != null:
			scr.set("active_theme", page_theme)
			scr.theme = page_theme
			var fr: Control = scr.get("_frame") as Control
			if fr != null:
				fr.theme = page_theme
	_page_themes[sid] = page_theme
	Page.cull_all(scr)
	_adopt_page(sid)


## A page may re-resolve its own skin between host calls (a new jurisdiction, a re-bind). Catch up before it
## is shown again.
func _restore_page_theme(sid: StringName) -> void:
	var scr: Control = _screens[sid]
	if scr.has_method("page_theme"):
		_page_themes[sid] = scr.call("page_theme") as Theme
		var own: Dictionary = _culture.get(sid, {})
		own["skin"] = String(scr.get("active_skin_id"))
		own["rot"] = bool(scr.get("active_rot_ground"))
		own["theme"] = scr.get("active_theme") as Theme
		_culture[sid] = own
		return
	var cur: Theme = scr.get("active_theme") as Theme
	if cur != null and cur != _page_themes.get(sid, null):
		_capture_page_skin(sid)


## The window is the frame and the title bar: a page keeps neither.
func _adopt_page(sid: StringName) -> void:
	var scr: Control = _screens.get(sid, null) as Control
	if scr == null or scr.has_method("page_theme"):
		return
	var fr: Control = scr.get("_frame") as Control
	if fr != null:
		Page.bare_frame(fr)
	for prop: String in ["_eyebrow_lbl", "_slot_badge_lbl", "_title_lbl", "_tab_row"]:
		var lbl: Control = scr.get(prop) as Control
		if lbl != null and (prop != "_tab_row" or LEAVES.has(section_of(sid))):
			lbl.visible = false


func _page_title(sid: StringName) -> String:
	var scr: Control = _screens.get(sid, null) as Control
	var fallback: String = _tab_label(sid)
	if scr == null:
		return fallback
	var t: String = ""
	if scr.has_method("page_title"):
		t = String(scr.call("page_title"))
	else:
		var lbl: Label = scr.get("_title_lbl") as Label
		t = lbl.text if lbl != null else ""
	t = t.strip_edges()
	if t == "" or t.to_lower().begins_with("slot "):
		return fallback
	return t


func _page_subtitle(sid: StringName) -> String:
	var scr: Control = _screens.get(sid, null) as Control
	if scr == null:
		return ""
	if scr.has_method("page_subtitle"):
		return String(scr.call("page_subtitle")).strip_edges()
	var lbl: Label = scr.get("_slot_badge_lbl") as Label
	return _plain_badge(lbl.text) if lbl != null else ""


## "SLOT 0 · PARTY 2/3 · 140 CP" -> "Party 2/3 · 140 cp" (no slot numbers on the player path).
static func _plain_badge(raw: String) -> String:
	var parts: PackedStringArray = []
	for seg: String in raw.split("·"):
		var p := seg.strip_edges()
		if p == "" or p.to_upper().begins_with("SLOT"):
			continue
		p = p.to_lower()
		parts.append(p.substr(0, 1).to_upper() + p.substr(1))
	return " · ".join(parts)


func _tab_label(sid: StringName) -> String:
	if sid in SHELVES:
		return ScreenWords.w("screen.hub.books" if sid == &"books" else "screen.hub.contents")
	for spec: Dictionary in ScreenWords.said(TAB_SPECS):
		if spec["id"] == sid:
			return String(spec["label"])
	return String(sid).capitalize()


func _sync_host_skin_to_active() -> void:
	if not _ui_built:
		return
	var sid: StringName = _active_screen_id if _active_screen_id != &"" else &"journal"
	var own: Dictionary = _culture.get(sid, {})
	active_skin_id = String(own.get("skin", active_skin_id))
	active_rot_ground = bool(own.get("rot", false))
	if own.get("theme", null) is Theme:
		active_theme = own["theme"] as Theme
	window_theme = _page_themes.get(sid, null) as Theme

	# The window keeps its one frame; the page area takes the page's ground.
	var material: String = String(SCREEN_MATERIALS.get(sid, "manuscript"))
	var use_culture: bool = (sid in culture_skinned_screens) or active_skin_id == "dark"
	if _win.realm_material != WINDOW_MATERIAL or _win.theme_override != null or not is_equal_approx(_win.text_scale, text_scale):
		_win.configure({realm_material = WINDOW_MATERIAL, theme_override = null, text_scale = text_scale})
		_apply_embed_layout()
	if _page_ground != null:
		_page_ground.add_theme_stylebox_override(&"panel", Page.page_ground(material, use_culture, window_theme))
		_page_ground.set_meta(&"page_material", "culture:" + active_skin_id if use_culture else material)
	_sync_window_titles()
	skin_updated.emit(player_slot, sid, active_skin_id)


## The whole country on the map has the window to itself (map_screen.gd wants_window); every other page keeps title and tabs.
func _give_room() -> void:
	var scr := _screens.get(_active_screen_id, null) as Control
	_win.give_page_all(scr != null and scr.has_method(&"wants_window") and bool(scr.call(&"wants_window")))


func _sync_window_titles() -> void:
	if _win == null:
		return
	var sid: StringName = _active_screen_id if _active_screen_id != &"" else &"journal"
	var t: String = _page_title(sid)
	var st: String = _page_subtitle(sid)
	if t != _shown_title or st != _shown_subtitle:
		_shown_title = t
		_shown_subtitle = st
		_win.set_title(t, st)
		_name_btn.text = t if _active_screen_id == &"contents" else _tab_label(sid)
		_say_subtitle()


## The page's own line beside the section's words. The journal's list and the map's column say theirs themselves.
func _say_subtitle() -> void:
	var sid := _active_screen_id
	_sub_lbl.text = "" if sid in [&"", &"journal", &"map"] or sid in SHELVES else _shown_subtitle
	_sub_lbl.visible = _sub_lbl.text != ""
	_words_row.visible = _words.visible or _sub_lbl.visible


func _sync_tab_bar() -> void:
	if not _ui_built:
		return
	var shown: StringName = _active_screen_id if _active_screen_id != &"" else SCREEN_ORDER[0]
	var section := section_of(shown)
	var tab_px: int = Metrics.font(14, minf(text_scale, 1.25), 13)
	for sec: Dictionary in SECTIONS:
		var id := String(sec["id"])
		var tb: Button = _tab_buttons[id]
		tb.text = ScreenWords.w(String(sec["label"]))
		tb.visible = not _pages_of(id).is_empty()
		tb.add_theme_font_size_override(&"font_size", tab_px)
	_win.select_tab(section, false)
	for id: String in _tab_buttons:
		var tb: Button = _tab_buttons[id]
		if id == section:
			tb.remove_theme_stylebox_override(&"normal")
		else:
			var bare := StyleBoxEmpty.new()
			var as_drawn := tb.get_theme_stylebox(&"hover")
			for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				bare.set_content_margin(side, as_drawn.get_margin(side))
			tb.add_theme_stylebox_override(&"normal", bare)
	var here := _pages_of(section)
	_words.visible = here.size() > 1 or LEAVES.has(section)
	_sync_leaves()
	for spec: Dictionary in ScreenWords.said(TAB_SPECS):
		var sid: StringName = spec["id"]
		var b := get_tab_button(sid)
		if b != null:
			b.tooltip_text = _format_tab_text(spec)
	for sid: StringName in _word_buttons:
		var wb: Button = _word_buttons[sid]
		wb.text = _tab_label(sid)
		wb.visible = sid in here
		Page.word_tab(wb, window_theme, text_scale, sid == shown)
	_say_subtitle()
	for kb: Button in [_prev_btn, _next_btn]:
		kb.custom_minimum_size.x = 52.0 * clampf(text_scale, 1.0, 1.25)      # whichever key it is, the words beside it stay where they are
	_prev_btn.text = _head_cap(&"menu_tab_prev", "‹")
	_next_btn.text = _head_cap(&"menu_tab_next", "›")
	_prev_btn.tooltip_text = ScreenWords.w("screen.hub.previous_page")
	_next_btn.tooltip_text = ScreenWords.w("screen.hub.next_page")
	_name_btn.tooltip_text = ScreenWords.w("screen.hub.contents")
	_win.close_button.tooltip_text = ScreenWords.w("screen.hub.close_2", {"resolved_action_labe": _resolved_action_label(&"menu_back", "")})
	_tab_glyphs = UiKeyCapGlyphs.glyph_stamp()


func _on_window_tab_selected(id: String) -> void:
	var pages := _pages_of(id)
	if not pages.is_empty():
		open_screen(pages[0])


func _sync_visibility() -> void:
	visible = _open
	if _win != null:
		_win.visible = _open
	set_process(_open or (prebuild_idle and not _pb_done and not planted_asleep))      # closed, it still builds ahead


func _process(dt: float) -> void:
	if prebuild_idle and not _pb_done and not planted_asleep:
		_pb_left -= minf(dt, 0.1)          # the long frame of a load is not time in the world
		if _pb_left <= 0.0:
			_pb_left = PREBUILD_EVERY_S
			_pb_done = prebuild_step()
	if not _open:
		if _pb_done or not prebuild_idle:
			set_process(false)
		return
	if _tab_glyphs != UiKeyCapGlyphs.glyph_stamp():
		_sync_tab_bar()   # pad <-> keys: the tab hint names the device in use
	_sync_window_titles()
	if _win.fit_head(_name_btn):
		_floor_dirty = true
	if _active_screen_id == &"journal":
		journal_screen.one_leaf = _win.head_is_short()
	_give_room()
	_fit_page_height(_floor_dirty)
	if _floor_dirty:
		_floor_dirty = false
		for sid: StringName in M7_SCREEN_ORDER:
			var scr: Control = _screens.get(sid, null) as Control
			if scr != null and scr.visible and not scr.has_method("page_theme"):
				Page.enforce_text_floor(scr)
				_adopt_page(sid)


## Pages rebuild their rows as the player clicks; re-check the text floor after any rebuild.
func _on_tree_node_added(n: Node) -> void:
	if _open and not _floor_dirty and _content_stack != null and n is Control and _content_stack.is_ancestor_of(n):
		_floor_dirty = true
