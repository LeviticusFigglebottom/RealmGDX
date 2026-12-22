class_name RealmLedgerHost
extends Control
## The Realm Ledger: one framed window per `player_slot` that holds the pages bound to the headless panel models
## (game/ui/models/, docs/CLAUDE_VISUAL_HOOKUP_MAP.md §1) as an open ledger. docs/UI_STYLE.md: a ledger is an object
## someone in the realm made, so the window is the gilded menu case (menu_gilt) and each page lies on its own
## realm material: written records on the manuscript leaf, worked goods and arms on forged iron, courts and houses
## on gilt.
##
##   Window tabs:  the chapters (Journey, Livelihood, Pursuits, Arms, Law and court, Realm houses), in a fixed order.
##   Left leaf:    the chapter's index: one plaque per page, the open one marked by a word and a mark, not colour.
##   Right leaf:   the open page (LedgerPage), scrolled inside its own recess.
##
## The window is at most 1180 x 780 du, centred in the safe frame over a scrim, so the world stays visible round it,
## and its frame, header and tab row keep one rectangle on every chapter and page (the hub window rule). Pages are
## built on first open and keep their model, so a page's choices (a spell school, a reagent) survive a close.
##
## Guarantees: InputMap actions only (PadNav: ui_* to move and press, menu_back / ui_cancel to close, menu_tab_prev /
## menu_tab_next to turn chapters, menu_scroll_* to scroll); the cursor through MouseCaptureOwner, never
## Input.mouse_mode; no player singletons (each slot's host holds its own models over the same ValleySession, and
## every verb goes over the CommandBus with that slot).

signal opened(player_slot: int, page_id: StringName)
signal closed(player_slot: int)
signal page_acted(player_slot: int, page_id: StringName, verb_id: String, result: Dictionary)

const Specs := preload("res://ui/ledger/ledger_specs.gd")
const UiWindowT := preload("res://ui/kit/ui_window.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const PadNav := preload("res://ui/kit/pad_nav.gd")
const Card := preload("res://ui/ledger/ledger_card.gd")
const WhoMay := preload("res://ui/ledger/who_may.gd")

const WINDOW_MATERIAL := "menu_gilt"
const WINDOW_MAX_SIZE := Vector2(1180, 780)
const ONE_PAGE_SIZE := Vector2(920, 720)
const INDEX_WIDTH := 250.0
const SCRIM_ALPHA := 0.45

var player_slot := 0
var text_scale := 1.0
var manage_mouse_mode := true
var input_enabled := true
## Embedded (contact sheets, tests of several slots side by side): no scrim.
var embed_mode := false
## When set, the ledger shows only these pages (and the chapters that hold them): the title's Mod Manager is the
## ledger with only its mods page. Set before the first open.
var only_pages: Array[StringName] = []

## The index holds the pages this person has met (who_may.gd); true shows every page.
var show_all := false
## Tests of the out-of-play pages' own models and verbs (data/ui/out_of_play.json): true binds those pages too. The
## game never sets it.
var include_out_of_play := false

var _met: Dictionary = {}         # StringName -> true: pages met, worked out when the ledger opens and after a verb
var _now: Dictionary = {}         # StringName -> true: pages that will not wait
var _turned_to: Dictionary = {}   # StringName -> true: pages opened by name stay in the index
var _ctx: Dictionary = {}
var _strings: UiStrings = null
var _win: UiWindowT
var _index_list: VBoxContainer
var _page_slot: PanelContainer
var _models: Dictionary = {}      # StringName -> Object
var _pages: Dictionary = {}       # StringName -> LedgerPage
var _chapter: StringName = Specs.CHAPTERS[0]
var _page_id: StringName = &""
var _open := false
var _nav: Node = null
var _built := false


func _ready() -> void:
	name = "RealmLedgerHost"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	visible = _open


func _exit_tree() -> void:
	if manage_mouse_mode and _open:
		MouseCaptureOwner.hold(self, &"ledger", false, player_slot)


## ctx: {session: ValleySession, strings?: UiStrings, theme_registry?, key_words?}. Rebinding drops built pages.
func bind(ctx: Dictionary) -> void:
	_ctx = ctx.duplicate()
	_ctx["slot"] = player_slot
	_strings = ctx.get("strings") if ctx.get("strings") is UiStrings else UiPanelModel.shared_strings()
	_ctx["strings"] = _strings
	for pid: StringName in _pages.keys():
		var p: Control = _pages[pid]
		if is_instance_valid(p):
			p.queue_free()
	_pages.clear()
	_models.clear()
	_met.clear()
	_turned_to.clear()
	if _open:
		_show_page(_page_id if _page_id != &"" else _first_page(_chapter))


func set_player_slot(p_slot: int) -> void:
	player_slot = clampi(p_slot, 0, UiPanelModel.MAX_SLOT)
	if not _ctx.is_empty():
		bind(_ctx)


func is_open() -> bool:
	return _open


func active_page_id() -> StringName:
	return _page_id


func active_chapter() -> StringName:
	return _chapter


func window() -> UiWindowT:
	return _win


## The page for `page_id`, built and bound on first use (null when the page has no model to bind).
func get_page(page_id: StringName) -> LedgerPage:
	if _pages.has(page_id):
		return _pages[page_id]
	if not _allowed(page_id):
		return null
	_build()
	var m: Object = model_of(page_id)
	var sp := Specs.spec(page_id)
	var p := LedgerPage.new()
	p.visible = false
	_page_slot.add_child(p)
	p.setup(sp, m, _strings if _strings != null else UiPanelModel.shared_strings(), text_scale)
	p.acted.connect(func(pid: StringName, vid: String, res: Dictionary) -> void:
		page_acted.emit(player_slot, pid, vid, res)
		_sync_met()
		_sync_index())
	_pages[page_id] = p
	return p


func model_of(page_id: StringName) -> Object:
	if not _models.has(page_id):
		_models[page_id] = Specs.make_model(page_id, _ctx)
	return _models[page_id]


## Opens the ledger at `page_id` (or the last open page, or the first page of the first chapter).
func open(page_id: StringName = &"") -> bool:
	_build()
	if not only_pages.is_empty() and not (_chapter in _chapters()):
		_chapter = _chapters()[0] if not _chapters().is_empty() else _chapter
	var pid := page_id if page_id != &"" else (_page_id if _page_id != &"" else _first_page(_chapter))
	if not _allowed(pid):
		return false
	var was := _open
	_open = true
	visible = true
	if manage_mouse_mode and not was:
		MouseCaptureOwner.hold(self, &"ledger", true, player_slot)
	if not was or _met.is_empty():
		_sync_met()
	_turned_to[pid] = true
	_show_page(pid)
	opened.emit(player_slot, pid)
	return true


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	if manage_mouse_mode:
		MouseCaptureOwner.hold(self, &"ledger", false, player_slot)
	closed.emit(player_slot)


func toggle(page_id: StringName = &"") -> bool:
	if _open and (page_id == &"" or page_id == _page_id):
		close()
		return false
	return open(page_id)


## Turns to the next (+1) or previous (-1) chapter, wrapping, and opens its first page.
func cycle_chapter(delta: int) -> StringName:
	var chs := _chapters()
	var i := chs.find(_chapter)
	var n := chs.size()
	var ch: StringName = chs[posmod(i + delta, n)]
	_show_page(_first_page(ch))
	return ch


func index_buttons() -> Array[Button]:
	var out: Array[Button] = []
	if _index_list == null:
		return out
	for ch in _index_list.get_children():
		if ch is Button and ch.has_meta(&"page_id"):
			out.append(ch)
	return out


# ------------------------------------------------------------------ building

func _build() -> void:
	if _built:
		return
	_built = true
	_win = UiWindowT.new()
	_win.name = "LedgerWindow"
	_win.configure({"scroll_when_low": true, "realm_material": WINDOW_MATERIAL, "max_size": ONE_PAGE_SIZE if only_pages.size() == 1 else WINDOW_MAX_SIZE,
		"scrim_alpha": 0.0 if embed_mode else SCRIM_ALPHA, "reserve_subtitle": true, "text_scale": text_scale,
		"close_text": _t("ledger.close")})
	add_child(_win)
	_win.close_requested.connect(close)
	_win.tab_selected.connect(func(id: String) -> void: _show_page(_first_page(StringName(id))))
	var row := Page.WordRow.new()          # the index beside the leaf; over it where both do not fit
	row.name = "Leaves"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.separation = 14
	_win.content().add_child(row)
	var w := Page.well("Index", "InnerRecessPanel", 6)
	var idx_panel: PanelContainer = w["panel"]
	# Larger text: the index widens, words stay whole; on a narrow canvas it leaves the page its share.
	idx_panel.custom_minimum_size = Vector2(minf(INDEX_WIDTH * maxf(1.0, text_scale * 0.8), maxf(180.0, Page.Metrics.canvas_size(get_viewport()).x * (0.275 if text_scale < 1.6 else 0.3))), 0)
	idx_panel.visible = only_pages.size() != 1       # one page needs no index
	idx_panel.size_flags_horizontal = Control.SIZE_FILL
	idx_panel.size_flags_stretch_ratio = 0.0
	row.add_child(idx_panel)
	_index_list = w["list"]
	(w["scroll"] as ScrollContainer).custom_minimum_size.y = 150.0
	_page_slot = PanelContainer.new()
	_page_slot.name = "PageArea"
	_page_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_page_slot)
	_nav = PadNav.attach(_win, {"focus_root": _win, "preferred": _preferred_focus, "on_close": close,
		"on_tab": func(d: int) -> void: cycle_chapter(d)})
	_nav.set_process_unhandled_input(input_enabled)
	_sync_tabs()


func _first_page(ch: StringName) -> StringName:
	var pages := _pages_of(ch)
	return pages[0] if not pages.is_empty() else &""


func _allowed(page_id: StringName) -> bool:
	var ids := Specs.all_page_ids() if include_out_of_play else Specs.page_ids()
	return page_id in ids and (only_pages.is_empty() or page_id in only_pages)


## The chapters shown: every chapter, or (only_pages) those holding a page shown.
func _chapters() -> Array[StringName]:
	var out: Array[StringName] = []
	for ch: StringName in Specs.CHAPTERS:
		if not _pages_of(ch).is_empty():
			out.append(ch)
	return out


func _pages_of(ch: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var in_chapter: Array = Specs.CHAPTER_PAGES.get(ch, []) if include_out_of_play else Specs.pages_of_chapter(ch)
	for pid_v: Variant in in_chapter:
		var pid := StringName(pid_v)
		if not _allowed(pid):
			continue
		if pid in Specs.BEFORE_THE_JOURNEY and _ctx.get("session") != null and only_pages.is_empty() and pid != _page_id:
			continue
		if not show_all and not _met.is_empty() and not _met.has(pid) and not _turned_to.has(pid) and pid != _page_id:
			continue
		out.append(pid)
	return out


## Works out which pages this person has met and which will not wait.
func _sync_met() -> void:
	_met.clear()
	_now.clear()
	var s: Object = _ctx.get("session") as Object
	if s == null or not only_pages.is_empty():
		return
	var holds := WhoMay.standing(s, player_slot)
	for pid: StringName in Specs.page_ids():
		if pid in Specs.BEFORE_THE_JOURNEY:
			continue
		if WhoMay.met(pid, holds, model_of):
			_met[pid] = true
			if WhoMay.pressing(pid, model_of):
				_now[pid] = true


## Every page of the ledger in the index, or only those met.
func set_show_all(on: bool) -> void:
	show_all = on
	if not (_chapter in _chapters()):
		_show_page(_first_page(_chapters()[0]))
	_sync_index()


func _t(key: String) -> String:
	return (_strings if _strings != null else UiPanelModel.shared_strings()).tr_key(key)


func _sync_tabs() -> void:
	var tabs: Array = []
	for ch: StringName in _chapters():
		tabs.append({"id": String(ch), "text": _t("ledger.chapter.%s" % ch)})
	_win.set_tabs(tabs if tabs.size() > 1 else [], String(_chapter))   # one chapter needs no row of tabs


func _show_page(page_id: StringName) -> void:
	if page_id == &"":
		return
	var ch := Specs.chapter_of(page_id)
	var chapter_changed := ch != _chapter
	_chapter = ch
	_page_id = page_id
	var p := get_page(page_id)
	for pid: StringName in _pages.keys():
		var other: Control = _pages[pid]
		other.visible = pid == page_id
	if p != null:
		var mat := String(p.spec.get("material", "manuscript"))
		var th := Art.theme(mat, text_scale)
		_page_slot.theme = th
		_page_slot.add_theme_stylebox_override(&"panel", Page.page_ground(mat, false, th))
		p.refresh()
		_win.set_title(p.title_text(), p.subtitle_text())
	if _win.tab_ids() != PackedStringArray(_chapters()) and _chapters().size() > 1:
		_sync_tabs()
	if chapter_changed or _win.active_tab() != String(_chapter):
		_win.select_tab(String(_chapter), false)
	_sync_index()
	if _open:
		_focus_page.call_deferred()


## The left leaf: one plaque per page of the open chapter; the open page carries the chosen mark and word.
func _sync_index() -> void:
	if _index_list == null:
		return
	for ch in _index_list.get_children():
		_index_list.remove_child(ch)
		ch.queue_free()
	var mark: String = UiPanelModel.STATUS["active"]["mark"]
	for pid: StringName in _pages_of(_chapter):
		var b := Button.new()
		b.name = "Index_%s" % pid
		var title := _t("ledger.page.%s.title" % pid)
		var chosen := pid == _page_id
		b.text = ("%s  %s" % [mark, title]) if chosen else title
		b.tooltip_text = _t("ledger.status.chosen") if chosen else ""
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_ALL
		b.toggle_mode = true
		b.button_pressed = chosen
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override(&"font_size", Page.button_px(text_scale) + 1)
		b.set_meta(&"page_id", pid)
		b.pressed.connect(func() -> void: _show_page(pid))
		if _now.has(pid):
			b.add_child(_now_word())
		_index_list.add_child(b)
	if _met.is_empty():
		return
	var all := Button.new()
	all.name = "ShowEveryPage"
	all.theme_type_variation = &"TextLinkButton"
	all.text = _t("ledger.index.show_met" if show_all else "ledger.index.show_all")
	all.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	all.pressed.connect(func() -> void:
		set_show_all.call_deferred(not show_all))
	_index_list.add_child(all)


## The word on a plaque whose page will not wait.
func _now_word() -> Label:
	var l := Label.new()
	l.name = "Now"
	l.theme_type_variation = &"SubtitleLabel"
	l.text = _t("ledger.index.now")
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	l.offset_left = -58.0
	l.offset_right = -16.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override(&"font_color", Art.accent(WINDOW_MATERIAL))
	return l


func _preferred_focus() -> Control:
	var p: LedgerPage = _pages.get(_page_id)
	if p != null:
		var f := p.first_focus()
		if f != null:
			return f
	for b: Button in index_buttons():
		if b.button_pressed:
			return b
	return null


func _focus_page() -> void:
	if not is_inside_tree() or not _open:
		return
	var vp := get_viewport()
	var f := vp.gui_get_focus_owner() if vp != null else null
	if f != null and _win.is_ancestor_of(f) and f.is_visible_in_tree():
		return
	var c := _preferred_focus()
	if c != null:
		c.grab_focus()

