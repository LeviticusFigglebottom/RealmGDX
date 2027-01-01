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
signal hint_level_changed(player_slot: int, hint_level: String)
## A quest's own action button was pressed (the ids come from `quest_actions_provider`).
signal quest_action_requested(player_slot: int, quest_id: String, action_id: String)

const QuestGoal := preload("res://quests/quest_goal.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const TaskWords := preload("res://ui/kit/task_words.gd")
const ScaleMark := preload("res://ui/kit/scale_mark.gd")
const HeardMark := preload("res://ui/kit/heard_mark.gd")
const HeardWords := preload("res://ui/kit/heard_words.gd")
const FormatLib := preload("res://core/chronicle_format.gd")
const BookLib := preload("res://ui/chronicle_book.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")

const TAB_ORDER: Array[StringName] = [&"active", &"settled", &"rumours", &"places", &"chronicle"]
## The two words over the page. What is done or lost is the last line of the task list, what he has read below ground stands on the map,
## the chronicle on the shelf of books.
const WORDS: Array[StringName] = [&"active", &"rumours"]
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
var _tasks: Dictionary = {}          # quest id -> what the log says of the open task (PlayerQuestLog.tasks)
var _today := -1
var _cached_settled: Array[Dictionary] = []
var _cached_rumours: Array[Dictionary] = []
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
## Optional: Callable(player_slot: int, entry: Dictionary) -> Array of {id, label}: extra buttons on a quest's page
## (prod-quest: the orientation's "Set the guided road aside").
var quest_actions_provider: Callable = Callable()
## () -> {title, body, told_hint}: who you are and where to go first, shown while no quest is open ({}: nothing to say).
var opening_words: Callable = Callable()
## The goal line as it stands outside ("Find work in town ..."): with no quest under way it is what he has to do, and the page says the same.
var goal_words: Callable = Callable()
## (entry) -> bool: true for a closed entry that was never lived, so it is not listed as settled.
var unlived: Callable = Callable()
## () -> int: the day he came to this country, -1 unknown. (settlement id) -> bool: a place he knows. Unset: everything is near.
var came_on: Callable = Callable()
var place_known: Callable = Callable()
var _older_open := false
var _letters_shown := 0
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
	_on_leaf = false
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
	_render_detail_pane()
	hint_level_changed.emit(player_slot, _hint_level)
	return true


func select_entry_by_id(entry_id: String) -> bool:
	_selected_id = entry_id
	_on_leaf = true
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
	if target_pin != "":
		_quest_log.mark_entry(player_slot, target_pin, QuestGoal.BY_HAND, 1)      # his own choice: nothing but a meeting that is due goes before it
	clear_error()
	refresh()
	quest_pinned.emit(player_slot, target_pin)
	return true


func refresh() -> void:
	_ensure_ui()
	_cached_active.clear()
	_cached_settled.clear()
	_cached_rumours.clear()
	_cached_places.clear()

	if player_slot < 0:
		set_error(ScreenWords.w("screen.journal.invalid_player_slot", {"player_slot": player_slot}))
		_render_current_view()
		return

	if places_read.is_valid():
		for p: Dictionary in places_read.call(player_slot):
			_cached_places.append(p.merged({"_row_kind": "place", "_row_id": "place:" + String(p.site_id)}))

	# 1. Quests from PlayerQuestLog (strictly scoped to player_slot)
	_tasks.clear()
	_today = int(_chronicle.call(&"get_tick")) / 1440 if _chronicle != null and _chronicle.has_method(&"get_tick") else -1
	if _quest_log != null:
		for t: Dictionary in _quest_log.tasks(player_slot, _today):
			_tasks[String(t["quest_id"])] = t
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
				"short": String(r.get("short", "")),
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
				"short": String(j.get("short", "")),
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
					"short": String(b.get("short", b.get("title", ""))),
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
	_cached_rumours = _once(_cached_rumours)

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

	var tab_row := Page.WordRow.new()
	tab_row.name = "JournalTabRow"
	tab_row.separation = 22
	root_v.add_child(tab_row)
	_word_row = tab_row

	for tid: StringName in WORDS:
		var tb := Button.new()
		tb.name = "Tab_%s" % String(tid)
		tb.pressed.connect(select_tab.bind(tid))
		tab_row.add_child(tb)
		_tab_buttons[tid] = tb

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
	_left_scroll.resized.connect(_on_list_width, CONNECT_DEFERRED)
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


func _apply_compact_btn(btn: Button, px_h: int = 10, px_v: int = 5) -> void:
	Page.compact(btn, page_theme(), px_h, px_v)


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

	if _active_tab == &"rumours":
		_heard_all()
	for tid: StringName in WORDS:
		var tb: Button = _tab_buttons[tid]
		var fresh := unseen() if tid == &"rumours" else 0
		tb.text = tr_key("screen.journal.tab_" + String(tid)) + (" (%d)" % fresh if fresh > 0 else "")
		tb.visible = ThemeTown.offers("page:journal.%s" % String(tid))      # B5: a section the theme's town has not
		Page.word_tab(tb, page_theme(), text_scale, tid == _active_tab or (tid == &"active" and _active_tab == &"settled"))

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
			_left_sec_lbl.text = tr_key("screen.journal.sec_rumours")
			rows = _by_day()
		&"places":
			_left_sec_lbl.text = tr_key("screen.journal.sec_places")
			rows = _cached_places
		&"chronicle":
			_left_sec_lbl.text = tr_key("screen.journal.sec_chronicle")
			_left_sec_lbl.visible = true
			_render_chronicle_tab()
			_show_leaf()
			return
	_left_sec_lbl.visible = not _active_tab in WORDS       # the word over the page has said it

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
		if _active_tab == &"active":
			for step: int in [2, 1, 0]:
				var of := rows.filter(func(r: Dictionary) -> bool: return TaskWords.step(_task(r)) == step)
				if not of.is_empty():
					_left_list.add_child(_scale_line(step, TaskWords.GROUPS[step], "Group_%d" % step))
				for r: Dictionary in of:
					_left_list.add_child(_row_button(r))
		elif _active_tab == &"rumours":
			_list_by_day(rows)
		else:
			for r: Dictionary in rows:
				_left_list.add_child(_row_button(r))
	if _active_tab == &"active" and not _cached_settled.is_empty():
		_left_list.add_child(_over_button())

	_render_detail_pane()
	_show_leaf()


## What he has not looked at yet of the news and the talk of the road.
func unseen() -> int:
	if _quest_log == null:
		return 0
	var until := _quest_log.heard_until(player_slot)
	return _cached_rumours.filter(func(r: Dictionary) -> bool: return int(r["tick"]) > until).size()


func _heard_all() -> void:
	if _quest_log != null and is_visible_in_tree():
		for r: Dictionary in _cached_rumours:
			_quest_log.note_heard(player_slot, int(r["tick"]))


## What stands on the board, came as a notice and is told in the street is one thing to read, not three: the same words of one day are
## listed once, where they were last told.
static func _once(rows: Array[Dictionary]) -> Array[Dictionary]:
	var said := {}
	return rows.filter(func(r: Dictionary) -> bool:
		var key := "%d:%s" % [int(r["tick"]) / 1440, String(r["text"]).strip_edges()]
		if said.has(key) and String(r["text"]).strip_edges() != "":
			return false
		said[key] = true
		return true)


## In a window too small for two leaves beside each other one is open at a time: first what he has chosen, and "All tasks" leads to the list.
var one_leaf := false:
	set(v):
		if v != one_leaf:
			one_leaf = v
			_on_leaf = true
			if _ui_built:
				_render_current_view()
var _on_leaf := true
var _word_row: Container


func _show_leaf() -> void:
	var leaf := one_leaf and _on_leaf and not _selected_entry.is_empty() and _active_tab != &"chronicle"
	(_left_sec_lbl.get_parent() as Control).visible = not leaf
	_right_panel.visible = leaf or not one_leaf or _active_tab == &"chronicle" or (_selected_entry.is_empty() and _active_tab == &"active" and opening_words.is_valid())
	_word_row.visible = not leaf
	if not leaf:
		return
	var back := Button.new()
	back.name = "BackToList"
	back.text = ScreenWords.w("screen.journal.all_tasks" if _active_tab in [&"active", &"settled"] else "screen.journal.all_heard")
	Page.word_tab(back, page_theme(), text_scale, false)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void:
		_on_leaf = false
		_render_current_view()
		var first := _left_list.find_child("Row*", true, false) as Button
		if first != null:
			first.grab_focus())
	_right_box.add_child(back)
	_right_box.move_child(back, 0)
	_right_scroll.scroll_vertical = 0


func _task(r: Dictionary) -> Dictionary:
	return _tasks.get(String(r.get("quest_id", "")), {})


## How big it is: the mark and the word.
func _scale_line(step: int, key: String, node_name: StringName) -> Control:
	var row := HBoxContainer.new()
	row.name = node_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	var words := Page.line(tr_key(key), "SectionLabel")
	var ink := page_theme().get_color("font_color", "SectionLabel") if page_theme() != null else Color(0.55, 0.12, 0.12)
	row.add_child(ScaleMark.new(step, Page.body_px(text_scale), ink))
	row.add_child(words)
	return row


func _row_button(r: Dictionary) -> Button:
	var rid: String = String(r.get("_row_id", ""))
	var btn := Button.new()
	btn.name = "Row_%s" % rid.replace(":", "_")
	Page.list_row(btn, page_theme(), text_scale, rid == _selected_id)
	btn.text = _format_row_button_text(r)
	btn.pressed.connect(select_entry_by_id.bind(rid))
	var due := TaskWords.due_short(_task(r), _today) if _active_tab == &"active" else ""
	if due != "":
		_put_right(btn, due)
	if r.has("_group"):
		_put_sign(btn, HeardWords.sign_of(r))
	return btn


## What he has heard, the newest day first; each row knows its part of the list (`_group`).
func _by_day() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var came := int(came_on.call()) if came_on.is_valid() else -1
	for g: StringName in HeardWords.GROUPS:
		for r: Dictionary in _cached_rumours:
			var sid := int(r.get("settlement_id", 0))
			var near: bool = sid == 0 or not place_known.is_valid() or bool(place_known.call(sid))
			if HeardWords.group_of(int(r["tick"]) / 1440, _today, came, near) == g:
				r["_group"] = g
				out.append(r)
	return out


func _list_by_day(rows: Array[Dictionary]) -> void:
	var older := rows.filter(func(r: Dictionary) -> bool: return r["_group"] == &"older")
	var open: bool = _older_open or older.size() == rows.size() or _selected_entry.get("_group", &"") == &"older"
	var last := &""
	_letters_shown = _letters()
	for r: Dictionary in rows:
		if r["_group"] == &"older":
			break
		if r["_group"] != last:
			if last != &"":
				var air := Control.new()       # the next day stands apart from the one before
				air.custom_minimum_size.y = 8.0
				air.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_left_list.add_child(air)
			last = r["_group"]
			var head := Page.line(tr_key("screen.journal.heard_" + String(last)), "SectionLabel")
			head.name = "Day_%s" % last
			_left_list.add_child(head)
		_left_list.add_child(_row_button(r))
	if older.is_empty():
		return
	var fold := Button.new()
	fold.name = "OlderButton"
	Page.list_row(fold, page_theme(), text_scale, false)
	fold.text = ScreenWords.w("screen.journal.heard_older_open" if open else "screen.journal.heard_older", {"n": older.size()})
	fold.pressed.connect(func() -> void:
		_older_open = not open
		if not _older_open and _selected_entry.get("_group", &"") == &"older":
			_selected_id = ""
		_render_current_view()
		var again := _left_list.get_node_or_null(^"OlderButton") as Button
		if again != null:
			again.grab_focus())
	_left_list.add_child(fold)
	if open:
		for r: Dictionary in older:
			_left_list.add_child(_row_button(r))


## Where he has it from, as a small sign before the words.
func _put_sign(btn: Button, kind: StringName) -> void:
	var px := float(Page.body_px(text_scale))
	var ink := btn.get_theme_color(&"font_color") if btn.has_theme_color_override(&"font_color") or String(btn.theme_type_variation) == "PrimaryButton" else page_theme().get_color("font_color", "SectionLabel")
	var mark := HeardMark.new(kind, px, ink)
	btn.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	mark.position = Vector2(10.0, -px * 0.5)
	mark.offset_left = 10.0
	mark.offset_right = 10.0 + px
	mark.offset_top = -px * 0.5
	mark.offset_bottom = px * 0.5
	for st: String in Page.BUTTON_STATES:
		if btn.has_theme_stylebox_override(st):
			var sb := btn.get_theme_stylebox(st).duplicate() as StyleBox
			sb.content_margin_left = 20.0 + px
			btn.add_theme_stylebox_override(st, sb)


## The time a task has left, at the row's right end; the title keeps clear of it.
func _put_right(btn: Button, words: String) -> void:
	var l := Label.new()
	l.name = "Due"
	l.theme_type_variation = "SubtitleLabel"
	l.text = words
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_size_override(&"font_size", Page.body_px(text_scale))
	if btn.has_theme_color("font_color") and String(btn.theme_type_variation) == "PrimaryButton":
		l.add_theme_color_override(&"font_color", btn.get_theme_color("font_color"))
	btn.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.offset_right = -12.0
	var own := {}                        # the row's own margins, before the time took its room
	for st: String in Page.BUTTON_STATES:
		if btn.has_theme_stylebox_override(st):
			own[st] = btn.get_theme_stylebox(st)
	var make_room := func() -> void:     # again when the letters get their size: that comes after the row is in the page
		for st: String in own:
			var sb := (own[st] as StyleBox).duplicate() as StyleBox
			sb.content_margin_right += l.get_combined_minimum_size().x + 24.0
			btn.add_theme_stylebox_override(st, sb)
	make_room.call()
	l.minimum_size_changed.connect(make_room)


## "Done: 14   Lost: 2" under the open ones: the way to how each of them ended.
func _over_button() -> Button:
	var done := _cached_settled.filter(func(q: Dictionary) -> bool: return String(q.get("status", "")) == "completed").size()
	var btn := Button.new()
	btn.name = "OverButton"
	Page.list_row(btn, page_theme(), text_scale, false)
	btn.text = ScreenWords.w("screen.journal.done_and_lost", {"done": done, "lost": _cached_settled.size() - done})
	btn.pressed.connect(select_tab.bind(&"settled"))
	return btn


## What he has to do though he owes nobody anything ("" with a quest under way, or no goal line outside).
func _aim() -> String:
	return String(goal_words.call()).strip_edges() if _cached_active.is_empty() and goal_words.is_valid() else ""


func _format_row_button_text(r: Dictionary) -> String:
	var rk: String = String(r.get("_row_kind", ""))
	if rk == "quest":
		var st: String = String(r.get("status", "active"))
		var title_s: String = String(r.get("title", ScreenWords.w("screen.journal.errand")))
		if st == "active":
			return ScreenWords.w("screen.journal.followed", {"title_s": title_s}) if bool(r.get("is_pinned", false)) and _cached_active.size() > 1 else title_s
		var key := "screen.journal.settled" if st == "completed" else ("screen.journal.moot" if st == "moot" else "screen.journal.failed")
		return ScreenWords.w(key, {"title_s": title_s, "outcome": _outcome(r)}).strip_edges()
	if rk == "place":
		return String(r.get("title", ""))
	return _said_short(r)


## A piece of news in one breath.
func _said_short(r: Dictionary) -> String:
	return HeardWords.short_of({"short": PlayerWords.our_names(String(r.get("short", ""))), "text": PlayerWords.our_names(String(r.get("text", "")))}, _letters())


## How many letters a line of the list has room for, as wide as the list is now.
func _letters() -> int:
	var px := float(Page.body_px(text_scale))
	return clampi(int((_left_scroll.size.x - px - 62.0) / (px * 0.45)), 30, 90) if _left_scroll.size.x > 120.0 else HeardWords.MOST


func _on_list_width() -> void:
	if _active_tab == &"rumours" and is_visible_in_tree() and _letters() != _letters_shown:
		_render_current_view()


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
	else:
		_render_rumour_notice_detail(_selected_entry)


## How it ended and what came of it, one line.
func _outcome(q: Dictionary) -> String:
	var line := String(q.get("moot_line" if String(q.get("status", "")) == "moot" else "outcome_note", "")).strip_edges()
	return PlayerWords.our_names(VoiceWords.say(line))


## An open task: how big, what now, for whom and why, by when and what if not, what it may bring, and what has happened so far.
func _render_open_task(q: Dictionary) -> void:
	var t := _task(q)
	_right_box.add_child(_scale_line(TaskWords.step(t), TaskWords.SCALES[TaskWords.step(t)], &"Scale"))
	var title := Page.line(String(q.get("title", ScreenWords.w("screen.journal.untitled"))), "TitleLabel")
	title.name = "SelectedTitle"
	_right_box.add_child(title)
	if _hint_level == "full":
		_say_line(String(t.get("aim", "")), "HeadingLabel", &"Aim")
	var why := String(t.get("why", "")).strip_edges()
	var who := String(t.get("who", "")).strip_edges()
	if who != "" and not (who.to_lower() in why.to_lower()):
		_say_line(ScreenWords.w("screen.journal.for_whom", {"who": who, "why": why}), "", "ForWhom")
	else:
		_say_line(why, "", "ForWhom")
	var due := _say_line(TaskWords.due_line(t, _today), "SubtitleLabel", &"Due")
	if due != null and page_theme() != null:
		due.add_theme_color_override("font_color", page_theme().get_color("font_color", "SectionLabel"))
	if _hint_level != "none":
		_say_line(String(t.get("if_late", "")), "SubtitleLabel", "IfLate")
		_say_line(String(t.get("gain", "")), "", &"Gain")
		_say_line(String(t.get("loss", "")), "", &"Loss")
	var past: Array[String] = []
	for n: Variant in q.get("notes", []):
		var line := String(n).trim_prefix("[Complication] ").strip_edges()
		if line != "" and line != why and not (line in past):
			past.append(line)
	if past.is_empty() or _hint_level == "none":
		return
	_right_box.add_child(HSeparator.new())
	_right_box.add_child(Page.line(tr_key("screen.journal.what_has_happened"), "SectionLabel"))
	for line: String in past:
		_say_line(line, "", &"Past")


func _say_line(words: String, kind: String, node_name: StringName) -> Label:
	if words.strip_edges() == "":
		return null
	var l := Page.line(VoiceWords.say(words.strip_edges()), kind)
	l.name = node_name
	_right_box.add_child(l, true)
	return l


## A task that is over: its name, how it ended, and what is written of it.
func _render_closed_task(q: Dictionary) -> void:
	var st := String(q.get("status", ""))
	var over := ScreenWords.w("screen.journal.settled_without_you")
	if st == "completed":
		over = ScreenWords.w("screen.journal.settled_2", {"closed_tick": PlayerWords.dated(FormatLib.format_tick_short(int(q.get("closed_tick", 0))))})
	elif st == "failed":
		over = ScreenWords.w("screen.journal.failed_too_late")
	_right_box.add_child(Page.line(over, "SectionLabel"))
	var title := Page.line(String(q.get("title", ScreenWords.w("screen.journal.untitled"))), "TitleLabel")
	title.name = "SelectedTitle"
	_right_box.add_child(title)
	_say_line(_outcome(q), "HeadingLabel", &"Outcome")
	var cause := String(q.get("moot_cause", "")).strip_edges()
	if st == "moot":
		_say_line(cause, "SubtitleLabel", &"Cause")
	var past: Array = (q.get("notes", []) as Array).map(func(n: Variant) -> String: return String(n).trim_prefix("[Complication] ")).filter(func(n: Variant) -> bool: return not String(n).begins_with("[") and String(n).strip_edges() != "")      # "[Resolved] ..." is the outcome again
	if past.is_empty() or _hint_level == "none":
		return
	_right_box.add_child(HSeparator.new())
	for n: Variant in past:
		_say_line(String(n), "", &"Past")


func _render_quest_detail(q: Dictionary) -> void:
	var st: String = String(q.get("status", "active"))
	if st == "active":
		_render_open_task(q)
	else:
		_render_closed_task(q)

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
		pin_btn.text = tr_key("screen.journal.following" if bool(q.get("is_pinned", false)) else "screen.journal.follow")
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
	write_place(_right_box, place)


## (the map's column says it with the same words)
static func write_place(box: Container, place: Dictionary) -> void:
	box.add_child(Page.line(String(place.get("title", "")), "HeadingLabel"))
	var texts: Array = place.get("texts", [])
	for part: String in ["open", "solved", "lore"]:
		var of: Array = texts.filter(func(t: Dictionary) -> bool: return (part == "lore") == (String(t.riddle) == "") and (part == "lore" or bool(t.solved) == (part == "solved")))
		if of.is_empty():
			continue
		box.add_child(HSeparator.new())
		box.add_child(Page.line(tr_key("screen.journal.read_" + part), "SectionLabel"))
		for t: Dictionary in of:
			box.add_child(_reading(t))
	var lord: Dictionary = place.get("lord", {})
	if not lord.is_empty():
		box.add_child(HSeparator.new())
		box.add_child(Page.line(String(lord.name).left(1).to_upper() + String(lord.name).substr(1), "SectionLabel"))
		for p: Dictionary in lord.parts:
			box.add_child(_reading({"solved": false, "parts": [p]}))


const READING_GAP := 12                  # between one riddle's texts and the next one's
const SOLVED_ALPHA := 0.68               # a solved riddle steps back and can still be read


## One riddle's texts (or one other text), each under the room it was read in.
static func _reading(t: Dictionary) -> Control:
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
	var from := HBoxContainer.new()
	from.name = "From"
	from.mouse_filter = Control.MOUSE_FILTER_IGNORE
	from.add_theme_constant_override("separation", 8)
	var kind := HeardWords.sign_of(item)
	from.add_child(HeardMark.new(kind, Page.body_px(text_scale), page_theme().get_color("font_color", "SectionLabel")))
	var ago := _today - int(item.get("tick", 0)) / 1440 if _today >= 0 else -1
	var when := tr_key("screen.journal.on_this_day") if ago == 0 else (tr_key("screen.journal.on_the_day_before") if ago == 1 else PlayerWords.dated(String(item.get("date", ""))))
	from.add_child(Page.line(ScreenWords.w("screen.journal.from_" + String(kind), {"when": when}), "SectionLabel"))
	_right_box.add_child(from)

	var dtitle := Label.new()
	dtitle.theme_type_variation = "HeadingLabel"
	var whole := HeardWords.told(PlayerWords.our_names(String(item.get("text", ""))))
	dtitle.name = "NewsTitle"
	dtitle.text = HeardWords.told(PlayerWords.our_names(String(item.get("short", ""))))      # a teller's own line heads the page; a whole sentence does not
	dtitle.visible = dtitle.text != "" and dtitle.text != whole
	dtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dtitle.custom_minimum_size = Vector2(80, 0)
	_right_box.add_child(dtitle)

	_right_box.add_child(HSeparator.new())

	var body := Label.new()
	body.name = "Whole"
	body.text = whole
	body.visible = body.text != ""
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
