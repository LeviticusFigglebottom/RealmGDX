class_name JournalScreen
extends Control
## G-31 Journal Screen — Open-Book Quest Log, Rumours, Notices & Chronicle Summary
## (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §3.2).
##
## Driven live by:
##   - PlayerQuestLog (active quests, completed/moot/failed quests, pins, rumours, chronicle bookmarks)
##   - NoticeFeed     (per-slot journal notices & settlement notice-board entries)
##   - Chronicle      (optional live Chronicle / ChronicleBook summary & causal Why? chains)
##   - ChronicleFormat (deterministic date, tick & event-line formatting)
##
## Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int` with ZERO player singletons.
## Culture-Skin Rule: layout skeleton, tab order, and hotkeys never change across cultures;
## only UiSkin theme (origin_culture or dark-place override) changes.

signal quest_pinned(player_slot: int, quest_id: String)
signal show_on_map_requested(player_slot: int, settlement_id: int, quest_id: String)
signal open_chronicle_requested(player_slot: int, settlement_id: int)
## A place in the country that is no town: where a thing worth having is to be got, or where somebody waits with a word.
signal show_land_requested(player_slot: int, pos: Vector3, label: String)
signal hint_level_changed(player_slot: int, hint_level: String)
## A quest's own action button was pressed (the ids come from `quest_actions_provider`).
signal quest_action_requested(player_slot: int, quest_id: String, action_id: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const FormatLib := preload("res://core/chronicle_format.gd")
const BookLib := preload("res://ui/chronicle_book.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")

const TAB_ORDER: Array[StringName] = [&"active", &"settled", &"rumours", &"places", &"chronicle"]
const HINT_LEVELS: PackedStringArray = ["full", "light", "none"]

var player_slot: int = 0
var origin_culture: String = "hearthfolk"
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0

var active_skin_id: String = "hearthfolk"
var active_rot_ground: bool = false
var active_theme: Theme = null
var active_spec: Dictionary = {}
## Set by the hub host: the realm material this page is drawn in ("" = standing alone in its culture skin),
## and whether the page wears its culture skin inside the hub.
var page_material: String = ""
var page_culture_skin: bool = false
var _page_theme: Theme = null

var _quest_log: PlayerQuestLog = null
var _notice_feed: NoticeFeed = null
var _chronicle: Object = null
var _settlement_id: int = 0

var _active_tab: StringName = &"active"
var _hint_level: String = "full"
var _selected_id: String = ""
var _error_message: String = ""

var _cached_active: Array[Dictionary] = []
var _cached_settled: Array[Dictionary] = []
var _cached_rumours: Array[Dictionary] = []
var _cached_wishes: Array[Dictionary] = []
var _cached_places: Array[Dictionary] = []
## (player_slot) -> [{site_id, title, texts: [{riddle, solved, text}]}]: what he has read below ground (SiteReadings.places).
var places_read: Callable = Callable()
var _cached_chronicle: Dictionary = {}
var _chronicle_read := true
var _book_key := []                  # what the book was put together from: [chronicle, place, slot, day, events]
var books_read := 0                  # times it was put together (tests)
var _selected_entry: Dictionary = {}

var _ui_built: bool = false
var _frame: MarginContainer
var _eyebrow_lbl: Label
var _title_lbl: Label
var _slot_badge_lbl: Label
var _hint_buttons: Dictionary = {}       # level: String -> Button
## Optional: Callable(player_slot: int, entry: Dictionary) -> Array of {id, label}: extra buttons on a quest's page
## (prod-quest: the orientation's "Set the guided road aside").
var quest_actions_provider: Callable = Callable()
## () -> {title, body, told_hint}: who you are and where to go first, shown while no quest is open ({}: nothing to say).
var opening_words: Callable = Callable()
## The goal line as it stands outside ("Find work in town ..."): with no quest under way it is what he has to do, and the page says the same.
var goal_words: Callable = Callable()
## WishesBook's, handed in by the window's host: what he was told is worth having, laying one aside, and the story behind a quest.
var wishes_of: Callable = Callable()
var wish_aside: Callable = Callable()
var story_of: Callable = Callable()
## (entry) -> bool: true for a closed entry that was never lived, so it is not listed as settled.
var unlived: Callable = Callable()
var _error_panel: PanelContainer
var _error_lbl: Label
var _tab_buttons: Dictionary = {}        # StringName -> Button
var _left_sec_lbl: Label
var _left_scroll: ScrollContainer
var _left_list: VBoxContainer
var _right_panel: PanelContainer
var _right_scroll: ScrollContainer
var _right_box: VBoxContainer


static func tr_key(key: String) -> String:
	var own := ThemeWording.ui(key)      # B5: a theme with a town of its own says this in its own words
	return own if own != "" else ScreenWords.w(key)


func _ready() -> void:
	name = "JournalScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(origin_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_quest_log: PlayerQuestLog,
	p_notice_feed: NoticeFeed = null,
	p_chronicle: Object = null,
	p_settlement_id: int = 0,
	p_origin_culture: String = "hearthfolk",
	p_dark_place: bool = false,
	p_rot_site: bool = false
) -> void:
	player_slot = p_player_slot
	_quest_log = p_quest_log
	_notice_feed = p_notice_feed
	_chronicle = p_chronicle
	_settlement_id = p_settlement_id
	origin_culture = p_origin_culture if p_origin_culture.strip_edges() != "" else "hearthfolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
	_selected_id = ""
	_error_message = ""
	_ensure_ui()
	apply_skin(origin_culture, is_dark_place, is_rot_site)
	refresh()


func set_player_slot(p_slot: int) -> void:
	player_slot = p_slot
	_selected_id = ""
	refresh()


func set_settlement(p_settlement_id: int) -> void:
	_settlement_id = p_settlement_id
	refresh()


func set_error(msg: String) -> void:
	_error_message = msg.strip_edges()
	_sync_error_banner()


func clear_error() -> void:
	_error_message = ""
	_sync_error_banner()


func get_error() -> String:
	return _error_message


func get_active_tab() -> StringName:
	return _active_tab


func get_hint_level() -> String:
	return _hint_level


func get_active_quests() -> Array[Dictionary]:
	return _cached_active.duplicate(true)


func get_settled_quests() -> Array[Dictionary]:
	return _cached_settled.duplicate(true)


func get_rumour_notice_items() -> Array[Dictionary]:
	return _cached_rumours.duplicate(true)


func get_chronicle_summary() -> Dictionary:
	_read_chronicle()
	return _cached_chronicle.duplicate(true)


func get_selected_entry() -> Dictionary:
	return _selected_entry.duplicate(true)


func get_tab_order() -> Array[StringName]:
	return TAB_ORDER.duplicate()


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	origin_culture = culture_id if culture_id.strip_edges() != "" else "hearthfolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site and p_dark_place
	if p_text_scale > 0.0:
		text_scale = p_text_scale
	if p_viewport_h > 0:
		viewport_h_override = p_viewport_h

	var ctx := {
		"origin_culture": origin_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_skin_id = SkinLib.resolve_skin_id("journal", ctx)
	active_rot_ground = active_skin_id == "dark" and SkinLib.is_rot_ground_context("journal", ctx)
	var vh: int = _effective_viewport_h()
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", active_rot_ground)
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)

	_page_theme = Page.resolve_theme(page_material, page_culture_skin or active_skin_id == "dark", active_theme, text_scale)
	theme = _page_theme
	_frame.rotation = 0.0
	_update_header_text()
	_render_current_view()
	return active_skin_id


func select_tab(tab_id: StringName) -> bool:
	if not (tab_id in TAB_ORDER) or not ThemeTown.offers("page:journal.%s" % String(tab_id)):
		set_error(ScreenWords.w("screen.journal.unknown_journal_section", {"tab_id": String(tab_id)}))
		return false
	_active_tab = tab_id
	_selected_id = ""
	clear_error()
	_render_current_view()
	return true


func set_hint_level(level: String) -> bool:
	var norm: String = level.strip_edges().to_lower()
	if not (norm in HINT_LEVELS):
		set_error(ScreenWords.w("screen.journal.unknown_hint_level", {"level": level}))
		return false
	_hint_level = norm
	clear_error()
	_sync_hint_buttons()
	_render_detail_pane()
	hint_level_changed.emit(player_slot, _hint_level)
	return true


func select_entry_by_id(entry_id: String) -> bool:
	_selected_id = entry_id
	_render_current_view()
	return not _selected_entry.is_empty()


func pin_selected_quest() -> bool:
	if _quest_log == null:
		set_error(ScreenWords.w("screen.journal.there_is_no_journal_to_pin_it"))
		return false
	if _selected_entry.is_empty() or String(_selected_entry.get("_row_kind", "")) != "quest":
		set_error(ScreenWords.w("screen.journal.select_an_active_quest_to_pin"))
		return false
	var qid: String = String(_selected_entry.get("quest_id", ""))
	var st: String = String(_selected_entry.get("status", ""))
	if st != "active":
		set_error(ScreenWords.w("screen.journal.only_active_quests_can_be"))
		return false
	var current_pin: String = _quest_log.get_pinned_quest_id(player_slot)
	var target_pin: String = "" if current_pin == qid else qid
	var ok_pin: bool = _quest_log.pin_quest(player_slot, target_pin)
	if not ok_pin:
		set_error(ScreenWords.w("screen.journal.could_not_update_pinned_quest", {"player_slot": player_slot}))
		return false
	clear_error()
	refresh()
	quest_pinned.emit(player_slot, target_pin)
	return true


func refresh() -> void:
	_ensure_ui()
	_cached_active.clear()
	_cached_settled.clear()
	_cached_rumours.clear()
	_cached_wishes.clear()
	_cached_places.clear()

	if player_slot < 0:
		set_error(ScreenWords.w("screen.journal.invalid_player_slot", {"player_slot": player_slot}))
		_render_current_view()
		return

	if wishes_of.is_valid():
		for w: Dictionary in wishes_of.call(player_slot):
			_cached_wishes.append(w.merged({"_row_kind": "wish", "_row_id": "wish:" + String(w["id"])}))
	if places_read.is_valid():
		for p: Dictionary in places_read.call(player_slot):
			_cached_places.append(p.merged({"_row_kind": "place", "_row_id": "place:" + String(p.site_id)}))

	# 1. Quests from PlayerQuestLog (strictly scoped to player_slot)
	if _quest_log != null:
		var pinned_id: String = _quest_log.get_pinned_quest_id(player_slot)
		var all_entries: Array[Dictionary] = _quest_log.get_entries(player_slot)
		for e: Dictionary in all_entries:
			var rec: Dictionary = e.duplicate(true)
			var qid: String = String(rec.get("quest_id", ""))
			rec["_row_kind"] = "quest"
			rec["_row_id"] = qid
			rec["is_pinned"] = (qid != "" and qid == pinned_id)
			if String(rec.get("status", "")) == "active":
				_cached_active.append(rec)
			elif not (unlived.is_valid() and bool(unlived.call(rec))):
				_cached_settled.append(rec)
		# Pinned active quest first, then fewest days remaining, then deterministic quest_id
		_cached_active.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var pa: int = 1 if bool(a.get("is_pinned", false)) else 0
			var pb: int = 1 if bool(b.get("is_pinned", false)) else 0
			if pa != pb:
				return pa > pb
			var da: int = int(a.get("days_remaining", 999))
			var db: int = int(b.get("days_remaining", 999))
			if da != db:
				return da < db
			return String(a.get("quest_id", "")) < String(b.get("quest_id", ""))
		)
		# Settled quests sorted by closed_tick descending, then quest_id
		_cached_settled.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ta: int = int(a.get("closed_tick", -1))
			var tb: int = int(b.get("closed_tick", -1))
			if ta != tb:
				return ta > tb
			return String(a.get("quest_id", "")) < String(b.get("quest_id", ""))
		)

		# Rumours from PlayerQuestLog
		for r: Dictionary in _quest_log.get_rumors(player_slot):
			var rid: String = String(r.get("rumor_id", ""))
			var tick_v: int = int(r.get("tick", 0))
			_cached_rumours.append({
				"_row_kind": "rumour",
				"_row_id": "rumor:%s:%d" % [rid, tick_v],
				"title": ScreenWords.w("screen.journal.overheard_rumour"),
				"tag": ScreenWords.w("screen.journal.rumour"),
				"badge": ScreenWords.w("screen.journal.rumour_2"),
				"tick": tick_v,
				"date": FormatLib.format_tick_short(tick_v),
				"settlement_id": int(r.get("settlement_id", _settlement_id)),
				"situation_id": int(r.get("situation_id", 0)),
				"text": String(r.get("text", "")),
				"source": ScreenWords.w("screen.journal.hearth_street"),
				"player_caused": false,
			})

	# 2. Notices from NoticeFeed (strictly scoped to player_slot: journal + notice_board)
	if _notice_feed != null and _notice_feed.has_slot(player_slot):
		var seen_keys: Dictionary = {}
		for j_v in _notice_feed.get_journal(player_slot):
			if not (j_v is Dictionary):
				continue
			var j: Dictionary = j_v
			var seq: int = int(j.get("seq", 0))
			var ekey: String = String(j.get("entry_key", ""))
			var tick_v: int = int(j.get("tick", 0))
			var txt: String = String(j.get("text", "")).strip_edges()
			var row_id: String = "notice:%d:%s" % [seq, ekey]
			seen_keys[row_id] = true
			var cnt: int = maxi(1, int(j.get("count", 1)))
			var is_pc: bool = bool(j.get("player_caused", false))
			var src: String = String(j.get("source", "now"))
			var tag_s: String = ScreenWords.w("screen.journal.your_deed") if is_pc else (ScreenWords.w("screen.journal.arrival_news") if src == "next_visit" else ScreenWords.w("screen.journal.notice"))
			_cached_rumours.append({
				"_row_kind": "notice",
				"_row_id": row_id,
				"title": _humanize_entry_key(ekey) + ((" ×%d" % cnt) if cnt > 1 else ""),
				"tag": tag_s,
				"badge": "✦ " + tag_s,
				"tick": tick_v,
				"date": FormatLib.format_tick_short(tick_v),
				"settlement_id": int(j.get("settlement_id", _settlement_id)),
				"event_id": int(j.get("event_id", 0)),
				"entry_key": ekey,
				"text": txt,
				"source": ScreenWords.w("screen.journal.arrival_digest") if src == "next_visit" else ScreenWords.w("screen.journal.immediate_notice"),
				"player_caused": is_pc,
			})

		if _settlement_id != 0:
			for b_v in _notice_feed.get_notice_board(player_slot, _settlement_id):
				if not (b_v is Dictionary):
					continue
				var b: Dictionary = b_v
				var bkey: String = String(b.get("entry_key", ""))
				var btick: int = int(b.get("tick", 0))
				var btxt: String = String(b.get("text", "")).strip_edges()
				var brow_id: String = "board:%d:%s:%d" % [_settlement_id, bkey, btick]
				if seen_keys.has(brow_id):
					continue
				seen_keys[brow_id] = true
				_cached_rumours.append({
					"_row_kind": "notice_board",
					"_row_id": brow_id,
					"title": _humanize_entry_key(bkey),
					"tag": ScreenWords.w("screen.journal.gate_board"),
					"badge": ScreenWords.w("screen.journal.board"),
					"tick": btick,
					"date": FormatLib.format_tick_short(btick),
					"settlement_id": int(b.get("settlement_id", _settlement_id)),
					"event_id": int(b.get("event_id", 0)),
					"entry_key": bkey,
					"text": btxt,
					"source": ScreenWords.w("screen.journal.settlement_notice_board"),
					"player_caused": false,
				})

	_cached_rumours.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: int = int(a.get("tick", 0))
		var tb: int = int(b.get("tick", 0))
		if ta != tb:
			return ta > tb
		return String(a.get("_row_id", "")) < String(b.get("_row_id", ""))
	)

	_chronicle_read = false              # the book is read when its own tab asks for it, not at every opening

	_update_header_text()
	_render_current_view()


## The chronicle book's summary (read-only, ChronicleBook.build_book_data). It takes some fifty milliseconds, so it is put
## together anew only when the book can have changed: another place, a new event or a new day. The window's host reads it
## ahead behind play (PlayerScreensHost.prebuild_step).
func _read_chronicle() -> void:
	if _chronicle_read:
		return
	_chronicle_read = true
	var has_book := _chronicle != null and _chronicle.has_method(&"view")
	var key := [_chronicle.get_instance_id(), _settlement_id, player_slot, int(_chronicle.call(&"get_tick")) / 1440, int(_chronicle.call(&"event_count"))] \
		if has_book and _chronicle.has_method(&"event_count") and _chronicle.has_method(&"get_tick") else []
	if not key.is_empty() and key == _book_key:
		var mark: Dictionary = _quest_log.get_chronicle_bookmark(player_slot, int(_cached_chronicle["settlement_id"])) if _quest_log != null else {}
		_cached_chronicle["bookmark_chapter"] = int(mark.get("chapter", 0))
		_cached_chronicle["bookmark_page"] = int(mark.get("page", 0))
		return
	_book_key = key
	_cached_chronicle = {}
	if has_book:
		books_read += 1
		var bdata: Dictionary = BookLib.build_book_data(_chronicle, _settlement_id, player_slot, _quest_log)
		var chapters: Dictionary = bdata.get("chapters", {})
		var annals: Array = chapters.get("annals", [])
		var wl_count: int = 0
		for a_v in annals:
			if a_v is Dictionary and bool((a_v as Dictionary).get("worldline", false)):
				wl_count += 1
		var bm: Dictionary = _quest_log.get_chronicle_bookmark(player_slot, int(bdata.get("settlement_id", _settlement_id))) if _quest_log != null else {"chapter": 0, "page": 0}
		_cached_chronicle = {
			"settlement_id": int(bdata.get("settlement_id", _settlement_id)),
			"settlement_name": String(bdata.get("settlement_name", ScreenWords.w("screen.journal.valley"))),
			"realm_name": String(bdata.get("realm_name", "")),
			"date": String(bdata.get("date", "")),
			"population": int(bdata.get("population", 0)),
			"famine": bool(bdata.get("famine", false)),
			"fire": bool(bdata.get("fire", false)),
			"annals_count": annals.size(),
			"worldline_count": wl_count,
			"recent_annals": annals.slice(0, mini(4, annals.size())),
			"bookmark_chapter": int(bm.get("chapter", 0)),
			"bookmark_page": int(bm.get("page", 0)),
		}


func get_visible_summary_text() -> String:
	var parts: Array[String] = []
	if _title_lbl != null:
		parts.append(_title_lbl.text)
	for q: Dictionary in _cached_active:
		parts.append(String(q.get("title", "")))
	for q: Dictionary in _cached_settled:
		parts.append(String(q.get("title", "")))
	for r: Dictionary in _cached_rumours:
		parts.append(String(r.get("text", "")))
	return "\n".join(parts)


# ------------------------------------------------------------------------------
# UI construction & rendering
# ------------------------------------------------------------------------------

func _effective_viewport_h() -> int:
	if viewport_h_override > 0:
		return viewport_h_override
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.y > 0.0:
			return int(round(sz.y))
	return 900


## The Theme this page is drawn with (the hub window's material, or the culture skin when it stands alone).
func page_theme() -> Theme:
	return _page_theme if _page_theme != null else active_theme


func page_title() -> String:
	return ScreenWords.w("screen.journal.tab_label")


func page_subtitle() -> String:
	return ScreenWords.w("screen.journal.open_settled", {"tr_key": tr_key("screen.journal.title"), "cached_active": _cached_active.size(), "cached_settled": _cached_settled.size()})


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	# The hub window is the frame and the title bar; this container only lays the page out.
	_frame = MarginContainer.new()
	_frame.name = "JournalFrame"
	_frame.anchor_right = 1.0
	_frame.anchor_bottom = 1.0
	Page.bare_frame(_frame)
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "JournalColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 8)
	_frame.add_child(root_v)

	# Kept for callers that read them; the window shows the title.
	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "JournalEyebrow"
	_eyebrow_lbl.visible = false
	root_v.add_child(_eyebrow_lbl)
	_slot_badge_lbl = Label.new()
	_slot_badge_lbl.name = "SlotBadge"
	_slot_badge_lbl.visible = false
	root_v.add_child(_slot_badge_lbl)
	_title_lbl = Label.new()
	_title_lbl.name = "JournalTitle"
	_title_lbl.text = tr_key("screen.journal.title")
	_title_lbl.visible = false
	root_v.add_child(_title_lbl)

	# One toolbar: the four sections, then how much the journal spells out.
	var tab_row := Page.WordRow.new()
	tab_row.name = "JournalTabRow"
	tab_row.separation = 6
	root_v.add_child(tab_row)

	for tid: StringName in TAB_ORDER:
		var tb := Button.new()
		tb.name = "Tab_%s" % String(tid)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.size_flags_stretch_ratio = 1.5 if tid == &"rumours" else 1.0
		tb.pressed.connect(select_tab.bind(tid))
		tab_row.add_child(tb)
		_tab_buttons[tid] = tb

	var hint_cap := Label.new()
	hint_cap.name = "HintCaption"
	hint_cap.theme_type_variation = "SectionLabel"
	hint_cap.text = ScreenWords.w("screen.journal.hints")
	hint_cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tab_row.add_child(hint_cap)

	var hint_row := Page.WordRow.new()
	hint_row.name = "HintLevelRow"
	hint_row.separation = 4
	hint_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_row.size_flags_stretch_ratio = 2.0
	tab_row.add_child(hint_row)

	for lvl: String in HINT_LEVELS:
		var hb := Button.new()
		hb.name = "Hint_%s" % lvl
		hb.text = tr_key("screen.journal.hint_" + lvl)
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.pressed.connect(set_hint_level.bind(lvl))
		hint_row.add_child(hb)
		_hint_buttons[lvl] = hb

	# Inline error banner (hidden unless non-empty)
	_error_panel = PanelContainer.new()
	_error_panel.name = "ErrorBanner"
	_error_panel.theme_type_variation = "InnerRecessPanel"
	_error_panel.visible = false
	root_v.add_child(_error_panel)

	_error_lbl = Label.new()
	_error_lbl.name = "ErrorText"
	_error_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_lbl.custom_minimum_size = Vector2(120, 0)
	_error_panel.add_child(_error_lbl)

	# Two pages: the list on the left, the chosen entry on the right.
	var spread := HBoxContainer.new()
	spread.name = "BookSpread"
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 14)
	root_v.add_child(spread)

	var left_col := VBoxContainer.new()
	left_col.name = "LeftPage"
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 0.95
	left_col.add_theme_constant_override("separation", 6)
	spread.add_child(left_col)

	_left_sec_lbl = Label.new()
	_left_sec_lbl.name = "LeftSectionHeader"
	_left_sec_lbl.theme_type_variation = "SectionLabel"
	_left_sec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_col.add_child(_left_sec_lbl)

	var left_well: Dictionary = Page.well("LeftWell", "InnerRecessPanel", 2)
	_left_scroll = left_well["scroll"]
	_left_scroll.name = "LeftScroll"
	_left_list = left_well["list"]
	_left_list.name = "LeftEntries"
	left_col.add_child(left_well["panel"] as Control)

	_right_panel = PanelContainer.new()
	_right_panel.name = "RightPage"
	_right_panel.theme_type_variation = "LeafPanel"
	_right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_stretch_ratio = 1.25
	_right_panel.clip_contents = true
	spread.add_child(_right_panel)

	_right_scroll = ScrollContainer.new()
	_right_scroll.name = "RightScroll"
	_right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right_panel.add_child(_right_scroll)

	_right_box = VBoxContainer.new()
	_right_box.name = "RightDetail"
	_right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_box.add_theme_constant_override("separation", 5)
	_right_scroll.add_child(_right_box)


func _update_header_text() -> void:
	if not _ui_built:
		return
	_eyebrow_lbl.text = String(active_spec.get("display_name", active_skin_id))
	_slot_badge_lbl.text = ScreenWords.w("screen.journal.hints_2", {"hint_level": _hint_level})
	_sync_hint_buttons()


func _apply_compact_btn(btn: Button, px_h: int = 10, px_v: int = 5) -> void:
	Page.compact(btn, page_theme(), px_h, px_v)


func _sync_hint_buttons() -> void:
	for lvl: String in HINT_LEVELS:
		if _hint_buttons.has(lvl):
			var b: Button = _hint_buttons[lvl]
			Page.toolbar_button(b, page_theme(), text_scale, lvl == _hint_level)
			b.tooltip_text = ScreenWords.w("screen.journal.how_much_the_journal_spells_out")


func _sync_error_banner() -> void:
	if not _ui_built:
		return
	_error_panel.visible = _error_message != ""
	_error_lbl.text = _error_message


func _clear_container(box: Node) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()


func _render_current_view() -> void:
	if not _ui_built:
		return
	_sync_error_banner()
	_sync_hint_buttons()

	# Update tab labels with live counts
	var counts := {
		&"active": _cached_active.size(),
		&"settled": _cached_settled.size(),
		&"rumours": _cached_rumours.size() + _cached_wishes.size(),
		&"places": _cached_places.size(),
	}
	for tid: StringName in TAB_ORDER:
		var tb: Button = _tab_buttons[tid]
		var base_lbl: String = tr_key("screen.journal.tab_" + String(tid))
		var cnt: int = int(counts.get(tid, 0)) + (1 if tid == &"active" and _aim() != "" else 0)
		tb.text = "%s (%d)" % [base_lbl, cnt] if tid != &"chronicle" else base_lbl
		tb.visible = ThemeTown.offers("page:journal.%s" % String(tid))      # B5: a section the theme's town has not
		Page.toolbar_button(tb, page_theme(), text_scale, tid == _active_tab)

	_clear_container(_left_list)
	var rows: Array[Dictionary] = []
	match _active_tab:
		&"active":
			_left_sec_lbl.text = tr_key("screen.journal.sec_active")
			rows = _cached_active
		&"settled":
			_left_sec_lbl.text = tr_key("screen.journal.sec_settled")
			rows = _cached_settled
		&"rumours":
			_left_sec_lbl.text = tr_key("screen.journal.sec_rumours" if _cached_wishes.is_empty() else "screen.journal.sec_wishes")
			rows = _cached_wishes + _cached_rumours
		&"places":
			_left_sec_lbl.text = tr_key("screen.journal.sec_places")
			rows = _cached_places
		&"chronicle":
			_left_sec_lbl.text = tr_key("screen.journal.sec_chronicle")
			_render_chronicle_tab()
			return

	# Resolve selection deterministically
	_selected_entry = {}
	if not rows.is_empty():
		for r: Dictionary in rows:
			if String(r.get("_row_id", "")) == _selected_id:
				_selected_entry = r
				break
		if _selected_entry.is_empty():
			_selected_entry = rows[0]
			_selected_id = String(_selected_entry.get("_row_id", ""))

	if _active_tab == &"active" and _aim() != "":
		var aim := Page.line(_aim())
		aim.name = "AimLine"
		_left_list.add_child(aim)
	elif rows.is_empty():
		var empty_key: String = "screen.journal.empty_" + String(_active_tab)
		var empty_lbl := Label.new()
		empty_lbl.name = "EmptyStateLabel"
		empty_lbl.theme_type_variation = "SubtitleLabel"
		empty_lbl.text = tr_key(empty_key)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.custom_minimum_size = Vector2(80, 0)
		_left_list.add_child(Page.empty_state(empty_lbl))
	else:
		for r: Dictionary in rows:
			var rid: String = String(r.get("_row_id", ""))
			var is_sel: bool = (rid == _selected_id)
			if not _cached_wishes.is_empty() and not _cached_rumours.is_empty() and rid == String(_cached_rumours[0]["_row_id"]):
				_left_list.add_child(Page.line(tr_key("screen.journal.sec_rumours"), "SectionLabel"))      # (the wishes stand first)
			var btn := Button.new()
			btn.name = "Row_%s" % rid.replace(":", "_")
			Page.list_row(btn, page_theme(), text_scale, is_sel)
			btn.text = _format_row_button_text(r)
			btn.pressed.connect(select_entry_by_id.bind(rid))
			_left_list.add_child(btn)

	_render_detail_pane()


## What he has to do though he owes nobody anything ("" with a quest under way, or no goal line outside).
func _aim() -> String:
	return String(goal_words.call()).strip_edges() if _cached_active.is_empty() and goal_words.is_valid() else ""


func _format_row_button_text(r: Dictionary) -> String:
	var rk: String = String(r.get("_row_kind", ""))
	if rk == "quest":
		var st: String = String(r.get("status", "active"))
		var title_s: String = String(r.get("title", ScreenWords.w("screen.journal.errand")))
		var prefix: String = ""
		if st == "active":
			var pin_tag: String = "★ " if bool(r.get("is_pinned", false)) else "◆ "
			var days_left: int = int(r.get("days_remaining", 0))
			var urg: String = String(r.get("urgency_tier", "calm")).to_upper()
			if String(r.get("clock_kind", "")) == "none":
				prefix = "%s%s" % [pin_tag, title_s]   # a quest with no clock (the orientation's steps)
			else:
				prefix = "%s%s · %dd (%s)" % [pin_tag, title_s, days_left, urg]
		elif st == "completed":
			prefix = ScreenWords.w("screen.journal.settled", {"title_s": title_s})
		elif st == "moot":
			prefix = ScreenWords.w("screen.journal.moot", {"title_s": title_s})
		else:
			prefix = ScreenWords.w("screen.journal.failed", {"title_s": title_s})
		var place_s: String = String(r.get("settlement_name", ""))
		if place_s != "" and not title_s.to_lower().contains(place_s.to_lower()):
			return "%s — %s" % [prefix, place_s]
		return prefix
	if rk == "place":
		return String(r.get("title", ""))
	if rk == "wish":
		return ScreenWords.w("screen.journal.wish_had", {"title": String(r["title"])}) if bool(r["had"]) \
			else (ScreenWords.w("screen.journal.wish_row", {"title": String(r["title"]), "price": VoiceWords.money(int(r["price"]))}) if int(r["price"]) > 0 else String(r["title"]))
	# Rumour or Notice
	var bdg: String = String(r.get("badge", ScreenWords.w("screen.journal.rumour_2")))
	var date_s: String = PlayerWords.dated(String(r.get("date", "")))
	var line_s: String = PlayerWords.our_names(String(r.get("text", ""))).strip_edges()
	if line_s.length() > 76:
		line_s = line_s.substr(0, 73) + "..."
	return "%s (%s) — %s" % [bdg, date_s, line_s]


func _render_detail_pane() -> void:
	if not _ui_built or _active_tab == &"chronicle":
		return
	_clear_container(_right_box)
	if _selected_entry.is_empty() and _active_tab == &"active" and opening_words.is_valid():
		var w: Dictionary = opening_words.call()
		if not w.is_empty():
			for part: Array in [["HeadingLabel", String(w.get("title", ""))], ["", String(w.get("body", ""))], ["SubtitleLabel", String(w.get("told_hint", ""))]]:
				if String(part[1]) != "":
					_right_box.add_child(Page.line(String(part[1]), String(part[0])))
			return
	if _selected_entry.is_empty():
		var rest_lbl := Label.new()
		rest_lbl.theme_type_variation = "SubtitleLabel"
		rest_lbl.text = tr_key("screen.journal.aim_hint" if _active_tab == &"active" and _aim() != "" else "screen.journal.empty_selection")
		rest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rest_lbl.custom_minimum_size = Vector2(80, 0)
		_right_box.add_child(Page.empty_state(rest_lbl))
		return

	var rk: String = String(_selected_entry.get("_row_kind", ""))
	if rk == "quest":
		_render_quest_detail(_selected_entry)
	elif rk == "place":
		_render_place_detail(_selected_entry)
	elif rk == "wish":
		_render_wish_detail(_selected_entry)
	else:
		_render_rumour_notice_detail(_selected_entry)


func _render_quest_detail(q: Dictionary) -> void:
	var st: String = String(q.get("status", "active"))
	var status_badge := Label.new()
	status_badge.theme_type_variation = "SectionLabel"
	var pin_txt: String = " · ★ pinned" if bool(q.get("is_pinned", false)) else ""
	if st == "active" and String(q.get("clock_kind", "")) == "none":
		status_badge.text = ScreenWords.w("screen.journal.in_hand", {"pin_txt": pin_txt})
	elif st == "active":
		status_badge.text = ScreenWords.w("screen.journal.in_hand_left", {"urgency_tier": String(q.get("urgency_tier", "calm")).replace("_", " ").to_lower(), "days_remaining": VoiceWords.count(int(q.get("days_remaining", 0)), "day"), "pin_txt": pin_txt})
	elif st == "completed":
		status_badge.text = ScreenWords.w("screen.journal.settled_2", {"closed_tick": PlayerWords.dated(FormatLib.format_tick_short(int(q.get("closed_tick", 0))))})
	elif st == "moot":
		status_badge.text = ScreenWords.w("screen.journal.settled_without_you")
	else:
		status_badge.text = ScreenWords.w("screen.journal.failed_too_late")
	_right_box.add_child(status_badge)

	var dtitle := Label.new()
	dtitle.name = "SelectedTitle"
	dtitle.theme_type_variation = "HeadingLabel"
	dtitle.text = String(q.get("title", ScreenWords.w("screen.journal.untitled")))
	dtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dtitle.custom_minimum_size = Vector2(80, 0)
	_right_box.add_child(dtitle)

	var giver: String = String(q.get("giver_name", "")).strip_edges()
	var place: String = String(q.get("settlement_name", ScreenWords.w("screen.journal.the_valley"))).strip_edges()
	var sub := Label.new()
	sub.theme_type_variation = "SubtitleLabel"
	sub.text = (ScreenWords.w("screen.journal.accepted", {"giver": giver if giver != "" else ScreenWords.w("screen.journal.local_word"), "place": place, "accepted_tick": PlayerWords.dated(FormatLib.format_tick_short(int(q.get("accepted_tick", 0))))}))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(80, 0)
	_right_box.add_child(sub)

	_right_box.add_child(HSeparator.new())

	var story: Dictionary = story_of.call(player_slot, String(q.get("quest_id", ""))) if story_of.is_valid() else {}
	if String(story.get("cause_text", "")) != "":           # why it began when it did
		var because := Page.line(String(story["cause_text"]))
		because.name = "CauseLine"
		_right_box.add_child(because)
	var word: Dictionary = story.get("word_from", {})
	if String(word.get("name", "")) != "":                  # it is over, and somebody has a word for him about it
		var waits := Page.line(ScreenWords.w("screen.journal.word_from", {"name": String(word["name"]), "where": String(word.get("where", ""))}))
		waits.name = "WordFrom"
		_right_box.add_child(waits)
		if word.get("pos") is Vector3 and (word["pos"] as Vector3).is_finite():
			_wish_button(_right_box, "WordOnMap", "screen.journal.btn_show_map", func() -> void: show_land_requested.emit(player_slot, word["pos"] as Vector3, String(word["name"])))

	# Hint-level filtered knowledge block (Full / Light / None per UI_SCREENS.md §3.2)
	var know_hdr := Label.new()
	know_hdr.theme_type_variation = "SectionLabel"
	know_hdr.text = tr_key("screen.journal.sec_what_you_know")
	_right_box.add_child(know_hdr)

	var notes: Array = q.get("notes", [])
	var plea_text: String = VoiceWords.say(String(notes[0]) if not notes.is_empty() else String(q.get("objective", "")))
	if _hint_level == "none":
		var minimal := Label.new()
		minimal.text = plea_text if plea_text != "" else (ScreenWords.w("screen.journal.heard_in", {"place": place}))
		minimal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		minimal.custom_minimum_size = Vector2(80, 0)
		_right_box.add_child(minimal)
	else:
		if _hint_level == "full":
			var obj_s: String = VoiceWords.say(String(q.get("objective", "")).strip_edges())
			if obj_s != "":
				var obj_lbl := Label.new()
				obj_lbl.text = ScreenWords.w("screen.journal.objective") + obj_s
				obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				obj_lbl.custom_minimum_size = Vector2(80, 0)
				_right_box.add_child(obj_lbl)
		for n_v in notes:
			var nt: String = VoiceWords.say(String(n_v).strip_edges())
			if nt == "":
				continue
			var nl := Label.new()
			nl.text = "• " + nt
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nl.custom_minimum_size = Vector2(80, 0)
			_right_box.add_child(nl)
		var comp_s: String = String(q.get("complication_note", "")).strip_edges()
		if _hint_level == "full" and comp_s != "":
			var cl := Label.new()
			cl.theme_type_variation = "SubtitleLabel"
			cl.text = ScreenWords.w("screen.journal.complication") + comp_s
			cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cl.custom_minimum_size = Vector2(80, 0)
			_right_box.add_child(cl)

	# Closure / outcome / moot line
	if st == "moot":
		var ml := Label.new()
		ml.theme_type_variation = "SubtitleLabel"
		var mc: String = String(q.get("moot_cause", ""))
		var mline: String = String(q.get("moot_line", ""))
		ml.text = "⊘ %s%s" % [mline if mline != "" else ScreenWords.w("screen.journal.resolved_by_other_hands"), (" — " + mc) if mc != "" else ""]
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.custom_minimum_size = Vector2(80, 0)
		_right_box.add_child(ml)
	elif st in ["completed", "failed"]:
		var out_s: String = String(q.get("outcome_note", "")).strip_edges()
		if out_s != "":
			var ol := Label.new()
			ol.theme_type_variation = "SubtitleLabel"
			ol.text = ("✓ " if st == "completed" else "✕ ") + out_s
			ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ol.custom_minimum_size = Vector2(80, 0)
			_right_box.add_child(ol)

	# Why? causal chain formatted cleanly via ChronicleFormat
	var why_arr: Array = q.get("why", [])
	if not why_arr.is_empty():
		var why_hdr := Label.new()
		why_hdr.theme_type_variation = "SectionLabel"
		why_hdr.text = tr_key("screen.journal.why_it_came_to_this")
		_right_box.add_child(why_hdr)
		for wi in mini(3, why_arr.size()):
			var wl := Label.new()
			wl.text = "↳ " + FormatLib.format_why_line(String(why_arr[wi]))
			wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			wl.custom_minimum_size = Vector2(80, 0)
			_right_box.add_child(wl)

	# Action buttons row
	var act_row := Page.WordRow.new()
	act_row.separation = 8
	_right_box.add_child(act_row)

	if st == "active":
		var pin_btn := Button.new()
		pin_btn.name = "PinQuestButton"
		pin_btn.theme_type_variation = "PrimaryButton"
		pin_btn.text = tr_key("screen.journal.btn_unpin") if bool(q.get("is_pinned", false)) else tr_key("screen.journal.pin")
		pin_btn.pressed.connect(pin_selected_quest)
		act_row.add_child(pin_btn)

	var map_btn := Button.new()
	map_btn.name = "ShowOnMapButton"
	map_btn.text = tr_key("screen.journal.btn_show_map")
	var q_sid: int = int(q.get("settlement_id", _settlement_id))
	var q_id: String = String(q.get("quest_id", ""))
	map_btn.pressed.connect(func() -> void: show_on_map_requested.emit(player_slot, q_sid, q_id))
	act_row.add_child(map_btn)

	if quest_actions_provider.is_valid():
		var acts: Variant = quest_actions_provider.call(player_slot, q)
		if acts is Array:
			for a_v: Variant in acts:
				if not (a_v is Dictionary):
					continue
				var a_id := String((a_v as Dictionary).get("id", ""))
				var a_btn := Button.new()
				a_btn.name = "QuestAction_" + a_id.replace(":", "_")
				a_btn.text = String((a_v as Dictionary).get("label", a_id))
				a_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # a long deed takes two lines, it does not widen the book
				a_btn.set_meta(&"wraps_in_row", true)
				Page.WholeWords.keep(a_btn)
				a_btn.pressed.connect(func() -> void:
					quest_action_requested.emit(player_slot, q_id, a_id)
					refresh())
				act_row.add_child(a_btn)


## A place below ground: riddle by riddle what he has read there, those still open first.
func _render_place_detail(place: Dictionary) -> void:
	_right_box.add_child(Page.line(String(place.get("title", "")), "HeadingLabel"))
	var texts: Array = place.get("texts", [])
	for part: String in ["open", "solved", "lore"]:
		var of: Array = texts.filter(func(t: Dictionary) -> bool: return (part == "lore") == (String(t.riddle) == "") and (part == "lore" or bool(t.solved) == (part == "solved")))
		if of.is_empty():
			continue
		_right_box.add_child(HSeparator.new())
		_right_box.add_child(Page.line(tr_key("screen.journal.read_" + part), "SectionLabel"))
		for t: Dictionary in of:
			_right_box.add_child(_reading(t))
	var lord: Dictionary = place.get("lord", {})
	if not lord.is_empty():
		_right_box.add_child(HSeparator.new())
		_right_box.add_child(Page.line(String(lord.name).left(1).to_upper() + String(lord.name).substr(1), "SectionLabel"))
		for p: Dictionary in lord.parts:
			_right_box.add_child(_reading({"solved": false, "parts": [p]}))


## A thing worth having: who said so, where it is, what it costs, what is still wanting.
func _render_wish_detail(w: Dictionary) -> void:
	_right_box.add_child(Page.line(String(w["title"]), "HeadingLabel"))
	if String(w["who"]) != "":
		_right_box.add_child(Page.line(ScreenWords.w("screen.journal.wish_told", {"who": String(w["who"]), "when": PlayerWords.dated(FormatLib.format_tick_short(int(w["told_tick"])))}), "SubtitleLabel"))
	_right_box.add_child(HSeparator.new())
	if String(w["where"]) != "":
		_right_box.add_child(Page.line(ScreenWords.w("screen.journal.wish_where", {"where": String(w["where"])})))
	if bool(w["had"]):
		_right_box.add_child(Page.line(tr_key("screen.journal.wish_yours")))
	else:
		if int(w["price"]) > 0:
			var line := ScreenWords.w("screen.journal.wish_price", {"price": VoiceWords.money(int(w["price"]))})
			if int(w["funds"]) >= 0:
				line += " " + (tr_key("screen.journal.wish_can") if int(w["funds"]) >= int(w["price"]) else ScreenWords.w("screen.journal.wish_short", {"short": VoiceWords.money(int(w["price"]) - int(w["funds"]))}))
			_right_box.add_child(Page.line(line))
		if String(w["lacks"]) != "":
			_right_box.add_child(Page.line(String(w["lacks"])))
	var row := Page.WordRow.new()
	row.name = "WishActions"
	row.separation = 6
	_right_box.add_child(row)
	if w["pos"] is Vector3 and not bool(w["had"]):
		_wish_button(row, "WishOnMap", "screen.journal.btn_show_map", func() -> void: show_land_requested.emit(player_slot, w["pos"] as Vector3, String(w["title"])))
	if wish_aside.is_valid():
		_wish_button(row, "WishAside", "screen.journal.wish_aside", func() -> void:
			if bool(wish_aside.call(player_slot, String(w["id"]))):
				refresh())


func _wish_button(row: Container, node_name: String, key: String, does: Callable) -> void:
	var b := Button.new()
	b.name = node_name
	b.text = tr_key(key)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Page.toolbar_button(b, page_theme(), text_scale, false)
	b.pressed.connect(does)
	row.add_child(b)


const READING_GAP := 12                  # between one riddle's texts and the next one's
const SOLVED_ALPHA := 0.68               # a solved riddle steps back and can still be read


## One riddle's texts (or one other text), each under the room it was read in.
func _reading(t: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.name = "Reading"
	if bool(t.solved):
		col.modulate.a = SOLVED_ALPHA
	for p: Dictionary in t.parts:
		if String(p.at) != "":
			col.add_child(Page.line(String(p.at), "SubtitleLabel"))
		col.add_child(Page.line(String(p.text), ""))
	var gap := MarginContainer.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.add_theme_constant_override(&"margin_bottom", READING_GAP)
	gap.add_child(col)
	return gap


func _render_rumour_notice_detail(item: Dictionary) -> void:
	var bdg := Label.new()
	bdg.theme_type_variation = "SectionLabel"
	bdg.text = "%s · %s · %s" % [
		String(item.get("badge", ScreenWords.w("screen.journal.rumour_2"))),
		PlayerWords.dated(String(item.get("date", ""))),
		String(item.get("source", "")).to_upper(),
	]
	_right_box.add_child(bdg)

	var dtitle := Label.new()
	dtitle.theme_type_variation = "HeadingLabel"
	dtitle.text = PlayerWords.our_names(String(item.get("title", ScreenWords.w("screen.journal.notice_2"))))
	dtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dtitle.custom_minimum_size = Vector2(80, 0)
	_right_box.add_child(dtitle)

	_right_box.add_child(HSeparator.new())

	var body := Label.new()
	body.text = PlayerWords.our_names(String(item.get("text", "")))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(80, 0)
	_right_box.add_child(body)

	var sid: int = int(item.get("settlement_id", 0))
	if sid != 0:
		var map_btn := Button.new()
		map_btn.text = tr_key("screen.journal.btn_show_map")
		map_btn.pressed.connect(func() -> void: show_on_map_requested.emit(player_slot, sid, ""))
		_right_box.add_child(map_btn)


func _render_chronicle_tab() -> void:
	_read_chronicle()
	_clear_container(_right_box)
	if _cached_chronicle.is_empty():
		var el := Label.new()
		el.theme_type_variation = "SubtitleLabel"
		el.text = tr_key("screen.journal.empty_chronicle")
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.custom_minimum_size = Vector2(80, 0)
		_left_list.add_child(Page.empty_state(el))
		var rl := Label.new()
		rl.theme_type_variation = "SubtitleLabel"
		rl.text = tr_key("screen.journal.why_root")
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.custom_minimum_size = Vector2(80, 0)
		_right_box.add_child(rl)
		return

	var sname: String = String(_cached_chronicle.get("settlement_name", ScreenWords.w("screen.journal.valley")))
	var rname: String = String(_cached_chronicle.get("realm_name", ""))
	var dt: String = PlayerWords.dated(String(_cached_chronicle.get("date", "")))
	var pop: int = int(_cached_chronicle.get("population", 0))
	var wl_cnt: int = int(_cached_chronicle.get("worldline_count", 0))
	var ann_cnt: int = int(_cached_chronicle.get("annals_count", 0))
	var bm_ch: int = int(_cached_chronicle.get("bookmark_chapter", 0))
	var bm_pg: int = int(_cached_chronicle.get("bookmark_page", 0))

	var sum_lbl := Label.new()
	sum_lbl.text = ScreenWords.w("screen.journal.souls_annals_deeds_that_turned", {"sname": sname, "rname": rname, "dt": dt, "formatlib": FormatLib.format_int_commas(pop), "ann_cnt": ann_cnt, "wl_cnt": wl_cnt, "bm_ch": bm_ch + 1, "bm_pg": bm_pg + 1})
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_lbl.custom_minimum_size = Vector2(80, 0)
	_left_list.add_child(sum_lbl)

	var open_btn := Button.new()
	open_btn.name = "OpenChronicleBookButton"
	open_btn.theme_type_variation = "PrimaryButton"
	open_btn.text = tr_key("screen.journal.open_the_chronicle")
	var c_sid: int = int(_cached_chronicle.get("settlement_id", _settlement_id))
	open_btn.pressed.connect(func() -> void: open_chronicle_requested.emit(player_slot, c_sid))
	_left_list.add_child(open_btn)

	var rhdr := Label.new()
	rhdr.theme_type_variation = "SectionLabel"
	rhdr.text = ScreenWords.w("screen.journal.lately_in_the_valley")
	_right_box.add_child(rhdr)

	var recent: Array = _cached_chronicle.get("recent_annals", [])
	if recent.is_empty():
		var none_lbl := Label.new()
		none_lbl.theme_type_variation = "SubtitleLabel"
		none_lbl.text = ScreenWords.w("screen.journal.no_annals_recorded_yet")
		_right_box.add_child(Page.empty_state(none_lbl))
	else:
		for e_v in recent:
			if not (e_v is Dictionary):
				continue
			var e: Dictionary = e_v
			var wl_pref: String = "◆ " if bool(e.get("worldline", false)) else "• "
			var eline := Label.new()
			eline.text = "%s%s — %s" % [wl_pref, PlayerWords.dated(String(e.get("date", ""))), PlayerWords.our_names(String(e.get("body", e.get("text", ""))))]
			eline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			eline.custom_minimum_size = Vector2(80, 0)
			_right_box.add_child(eline)


static func _humanize_entry_key(key: String) -> String:
	var s: String = key.strip_edges()
	if s.begins_with("deed."):
		s = s.substr(5)
	elif s.begins_with("event."):
		s = s.substr(6)
	elif s.begins_with("situation."):
		s = s.substr(10).replace(".", " · ")
	return FormatLib.capitalize_first(s.replace("_", " "))
