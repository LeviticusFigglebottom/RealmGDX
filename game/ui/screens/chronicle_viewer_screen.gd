class_name ChronicleViewerScreen
extends Control
## Extended Chronicle Book & Worldline Viewer Screen (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §4.5).
##
## Wraps live ChronicleBook + Chronicle + ChronicleFormat cleanly inside UiSkin:
##   - 4 chapters:
##       0: &"annals"        — I. Annals of the Realm
##       1: &"houses_folk"   — II. Houses & Folk
##       2: &"places_prices" — III. Places & Prices
##       3: &"your_deeds"    — IV. Your Deeds
##   - Per-slot bookmarks via PlayerQuestLog (`get_chronicle_bookmark` / `set_chronicle_bookmark`)
##     with isolated local per-slot fallback when no quest log is bound
##   - Live `why()` causal chain inspection panel (formatted via ChronicleFormat)
##   - Live search query + filter mode (&"all" | &"worldline" | &"local")
##   - Writer-culture UiSkin + automatic dark-place / rot-site override
##
## Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int`, ZERO player singletons.

signal chapter_changed(player_slot: int, chapter_idx: int, chapter_id: StringName)
signal bookmark_saved(player_slot: int, settlement_id: int, chapter_idx: int, page_idx: int)
signal entry_selected(player_slot: int, entry: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const FormatLib := preload("res://core/chronicle_format.gd")
const BookLib := preload("res://ui/chronicle_book.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")

const CHAPTER_ORDER: Array[StringName] = [
	&"annals",
	&"houses_folk",
	&"places_prices",
	&"your_deeds",
]

const CHAPTER_LABELS: Array[String] = [
	"screen.chronicle.ch_annals",
	"screen.chronicle.ch_houses",
	"screen.chronicle.ch_places",
	"screen.chronicle.ch_deeds",
]

const CHAPTER_SHORT_LABELS: Array[String] = [
	"screen.chronicle.i_annals",
	"screen.chronicle.ch_houses",
	"screen.chronicle.ch_places",
	"screen.chronicle.ch_deeds",
]

const FILTER_ORDER: Array[StringName] = [&"all", &"worldline", &"local"]
const FILTER_LABELS: Dictionary = {
	&"all": "screen.chronicle.filter_all",
	&"worldline": "screen.chronicle.world_events",
	&"local": "screen.chronicle.local_tales",
}
const ITEMS_PER_PAGE := 6

var player_slot: int = 0
var writer_culture: String = "hearthfolk"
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

var _chronicle: Object = null
var _quest_log: PlayerQuestLog = null
var _settlement_id: int = 0
var _book_data: Dictionary = {}
var _realms_summary: Array[Dictionary] = []

var _chapter_idx: int = 0
var _page_idx: int = 0
var _search_query: String = ""
var _filter_mode: StringName = &"all"
var _selected_row_id: String = ""
var _selected_entry: Dictionary = {}
var _error_message: String = ""

var _chapter_rows: Dictionary = {}          # StringName -> Array[Dictionary]
var _filtered_rows: Array[Dictionary] = []
var _local_bookmarks: Dictionary = {}       # player_slot: int -> { settlement_id: int -> {chapter, page} }

var _ui_built: bool = false
var _syncing_search: bool = false
var _frame: MarginContainer
var _eyebrow_lbl: Label
var _bookmark_lbl: Label
var _title_lbl: Label
var _vitals_lbl: Label
var _error_panel: PanelContainer
var _error_lbl: Label
var _chapter_buttons: Array[Button] = []
var _search_edit: LineEdit
var _filter_btn: Button
var _clear_btn: Button
var _left_sec_lbl: Label
var _left_scroll: ScrollContainer
var _left_list: VBoxContainer
var _prev_btn: Button
var _folio_lbl: Label
var _next_btn: Button
var _right_panel: PanelContainer
var _right_scroll: ScrollContainer
var _right_box: VBoxContainer


static func tr_key(key: String) -> String:
	return ScreenWords.w(key)


func _ready() -> void:
	name = "ChronicleViewerScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(writer_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_chronicle: Object,
	p_settlement_id: int = 0,
	p_quest_log: PlayerQuestLog = null,
	p_writer_culture: String = "hearthfolk",
	p_dark_place: bool = false,
	p_rot_site: bool = false
) -> void:
	player_slot = p_player_slot
	_chronicle = p_chronicle
	_settlement_id = p_settlement_id
	_quest_log = p_quest_log
	writer_culture = p_writer_culture if p_writer_culture.strip_edges() != "" else "hearthfolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
	_search_query = ""
	_filter_mode = &"all"
	_selected_row_id = ""
	_error_message = ""
	_ensure_ui()
	_restore_slot_bookmark()
	apply_skin(writer_culture, is_dark_place, is_rot_site)
	refresh()


func set_player_slot(p_slot: int) -> void:
	player_slot = p_slot
	_selected_row_id = ""
	_restore_slot_bookmark()
	refresh()


func set_settlement(p_settlement_id: int) -> void:
	_settlement_id = p_settlement_id
	_selected_row_id = ""
	_restore_slot_bookmark()
	refresh()


func set_error(msg: String) -> void:
	_error_message = msg.strip_edges()
	_sync_error_banner()


func clear_error() -> void:
	_error_message = ""
	_sync_error_banner()


func get_error() -> String:
	return _error_message


func get_chapter_order() -> Array[StringName]:
	return CHAPTER_ORDER.duplicate()


func get_chapter_index() -> int:
	return _chapter_idx


func get_chapter_id() -> StringName:
	return CHAPTER_ORDER[clampi(_chapter_idx, 0, CHAPTER_ORDER.size() - 1)]


func get_page_index() -> int:
	return _page_idx


func get_page_count() -> int:
	return maxi(1, int(ceil(float(_filtered_rows.size()) / float(ITEMS_PER_PAGE))))


func get_search_query() -> String:
	return _search_query


func get_filter_mode() -> StringName:
	return _filter_mode


func get_book_data() -> Dictionary:
	return _book_data.duplicate(true)


func get_chapter_entries(chapter_id: StringName = &"") -> Array[Dictionary]:
	var cid := chapter_id if chapter_id != &"" else get_chapter_id()
	var arr: Array = _chapter_rows.get(cid, [])
	var out: Array[Dictionary] = []
	for d in arr:
		if d is Dictionary:
			out.append((d as Dictionary).duplicate(true))
	return out


func get_filtered_entries() -> Array[Dictionary]:
	return _filtered_rows.duplicate(true)


func get_selected_entry() -> Dictionary:
	return _selected_entry.duplicate(true)


func get_selected_why_chain() -> Array[String]:
	var out: Array[String] = []
	var why_v: Variant = _selected_entry.get("why", [])
	if why_v is Array:
		for w in (why_v as Array):
			out.append(String(w))
	if out.is_empty():
		var eid: int = int(_selected_entry.get("event_id", 0))
		if eid != 0:
			out = inspect_why(eid)
	return out


## Live `why()` causal chain query against the bound Chronicle view (formatted via ChronicleFormat).
func inspect_why(event_id: int) -> Array[String]:
	var out: Array[String] = []
	if event_id == 0 or _chronicle == null or not _chronicle.has_method(&"view"):
		return out
	var view: Object = _chronicle.view()
	if view == null or not view.has_method(&"why"):
		return out
	var raw_why: Variant = view.why(event_id)
	if raw_why is Array:
		for line in (raw_why as Array):
			var formatted := FormatLib.format_why_prose(String(line))
			if formatted != "":
				out.append(formatted)
	return out


func get_bookmark() -> Dictionary:
	var sid := _resolved_settlement_id()
	if _quest_log != null:
		return _quest_log.get_chronicle_bookmark(player_slot, sid)
	var smap: Dictionary = _local_bookmarks.get(player_slot, {})
	if smap.has(sid):
		return (smap[sid] as Dictionary).duplicate(true)
	return {"settlement_id": sid, "chapter": 0, "page": 0}


func export_plain_text() -> String:
	return BookLib.export_plain_text_from_data(_book_data)


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	writer_culture = culture_id if culture_id.strip_edges() != "" else "hearthfolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site and p_dark_place
	if p_text_scale > 0.0:
		text_scale = p_text_scale
	if p_viewport_h > 0:
		viewport_h_override = p_viewport_h

	var ctx := {
		"writer_culture": writer_culture,
		"settlement_culture": writer_culture,
		"culture": writer_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_skin_id = SkinLib.resolve_skin_id("chronicle", ctx)
	active_rot_ground = active_skin_id == "dark" and SkinLib.is_rot_ground_context("chronicle", ctx)
	var vh: int = _effective_viewport_h()
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", active_rot_ground)
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)

	_page_theme = Page.resolve_theme(page_material, page_culture_skin or active_skin_id == "dark", active_theme, text_scale)
	theme = _page_theme
	_frame.rotation = 0.0
	_render_all()
	return active_skin_id


# ------------------------------------------------------------------------------
# Navigation, bookmarking, search & filtering
# ------------------------------------------------------------------------------

func set_chapter(chapter_idx: int) -> bool:
	if chapter_idx < 0 or chapter_idx >= CHAPTER_ORDER.size():
		set_error(ScreenWords.w("screen.chronicle.unknown_chronicle_chapter_index", {"chapter_idx": chapter_idx}))
		return false
	_chapter_idx = chapter_idx
	_page_idx = 0
	_selected_row_id = ""
	clear_error()
	_rebuild_filtered_rows()
	_save_slot_bookmark()
	_render_all()
	chapter_changed.emit(player_slot, _chapter_idx, get_chapter_id())
	return true


func select_chapter(chapter_id: StringName) -> bool:
	var idx := CHAPTER_ORDER.find(chapter_id)
	if idx < 0:
		set_error(ScreenWords.w("screen.chronicle.unknown_chronicle_chapter", {"chapter_id": String(chapter_id)}))
		return false
	return set_chapter(idx)


func set_page(page_idx: int) -> void:
	_page_idx = clampi(page_idx, 0, maxi(0, get_page_count() - 1))
	_save_slot_bookmark()
	_render_all()


func next_page() -> void:
	set_page(_page_idx + 1)


func prev_page() -> void:
	set_page(_page_idx - 1)


func set_search_query(query: String) -> void:
	_search_query = query.strip_edges()
	_page_idx = 0
	if _search_edit != null and _search_edit.text != _search_query:
		_syncing_search = true
		_search_edit.text = _search_query
		_syncing_search = false
	_rebuild_filtered_rows()
	_render_all()


func set_filter_mode(mode: StringName) -> bool:
	if not (mode in FILTER_ORDER):
		set_error(ScreenWords.w("screen.chronicle.unknown_chronicle_filter", {"mode": String(mode)}))
		return false
	_filter_mode = mode
	_page_idx = 0
	clear_error()
	_rebuild_filtered_rows()
	_render_all()
	return true


func cycle_filter_mode() -> StringName:
	var idx := FILTER_ORDER.find(_filter_mode)
	var next_mode: StringName = FILTER_ORDER[posmod(idx + 1, FILTER_ORDER.size())]
	set_filter_mode(next_mode)
	return next_mode


func select_entry_by_id(row_id: String) -> bool:
	_selected_row_id = row_id
	_resolve_selected_entry()
	_render_entry_list()
	_render_inspector()
	if not _selected_entry.is_empty():
		entry_selected.emit(player_slot, _selected_entry.duplicate(true))
		return true
	return false


var refreshed := 0      # how often the book was made (test_pages_new_day)


var held := false        # the host lays several things before it: it is made once, when all of them lie there (PlayerScreensHost._fill_held)


func refresh() -> void:
	if held:
		return
	refreshed += 1
	_ensure_ui()
	_book_data.clear()
	_realms_summary.clear()
	for cid: StringName in CHAPTER_ORDER:
		_chapter_rows[cid] = []

	if _chronicle != null and _chronicle.has_method(&"view"):
		# Build live read-only ChronicleBook model via Step 2b API (static — zero orphan Control allocations)
		_book_data = BookLib.build_book_data(_chronicle, _settlement_id, player_slot, _quest_log)
		_populate_chapters_from_book_data()

	_rebuild_filtered_rows()
	_page_idx = clampi(_page_idx, 0, maxi(0, get_page_count() - 1))
	_render_all()


# ------------------------------------------------------------------------------
# Internal data extraction & bookmark helpers
# ------------------------------------------------------------------------------

func _resolved_settlement_id() -> int:
	if not _book_data.is_empty():
		return int(_book_data.get("settlement_id", _settlement_id))
	return _settlement_id


func _restore_slot_bookmark() -> void:
	var bm := get_bookmark()
	_chapter_idx = clampi(int(bm.get("chapter", 0)), 0, CHAPTER_ORDER.size() - 1)
	_page_idx = maxi(0, int(bm.get("page", 0)))


func _save_slot_bookmark() -> void:
	var sid := _resolved_settlement_id()
	if _quest_log != null:
		_quest_log.set_chronicle_bookmark(player_slot, sid, _chapter_idx, _page_idx)
	if not _local_bookmarks.has(player_slot):
		_local_bookmarks[player_slot] = {}
	(_local_bookmarks[player_slot] as Dictionary)[sid] = {
		"settlement_id": sid,
		"chapter": _chapter_idx,
		"page": _page_idx,
	}
	bookmark_saved.emit(player_slot, sid, _chapter_idx, _page_idx)


func _populate_chapters_from_book_data() -> void:
	var chapters: Dictionary = _book_data.get("chapters", {})
	var focus_sid: int = int(_book_data.get("settlement_id", _settlement_id))
	var focus_name: String = String(_book_data.get("settlement_name", ScreenWords.w("screen.chronicle.valley")))

	# Chapter I: Annals of the Realm
	var annals_rows: Array[Dictionary] = []
	for idx in (chapters.get("annals", []) as Array).size():
		var e_v: Variant = (chapters["annals"] as Array)[idx]
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var eid := int(e.get("id", 0))
		var tlbl := String(e.get("tag_label", ScreenWords.w("screen.chronicle.annals")))
		var body_s := String(e.get("prose", e.get("body", e.get("text", ""))))
		var date_s := String(e.get("date", ""))
		var pname := String(e.get("place_name", focus_name))
		var is_wl := bool(e.get("worldline", false))
		var why_arr: Array[String] = []
		for w_v in e.get("why", []):
			why_arr.append(String(w_v))
		annals_rows.append({
			"_row_id": "annal:%d:%d" % [eid, idx],
			"_chapter": &"annals",
			"event_id": eid,
			"title": body_s,
			"subtitle": "%s · %s" % [PlayerWords.dated(date_s), pname if pname != "" else ScreenWords.w("screen.chronicle.realm")],
			"date": date_s,
			"tag": ScreenWords.noun(tlbl).to_upper() if tlbl != "" else ScreenWords.w("screen.chronicle.annal"),
			"place_id": int(e.get("place", 0)),
			"place_name": pname,
			"is_local": int(e.get("place", 0)) == focus_sid,
			"worldline": is_wl,
			"body": body_s,
			"why": why_arr,
			"search_blob": ("%s %s %s %s %s" % [date_s, tlbl, pname, body_s, " ".join(why_arr)]).to_lower(),
		})
	_chapter_rows[&"annals"] = annals_rows

	# Chapter II: Houses & Folk (Realms/Houses + Notable Fates)
	var hf_rows: Array[Dictionary] = []
	if _chronicle != null and _chronicle.has_method(&"get_realms"):
		var realms: Array = _chronicle.get_realms()
		for r_v in realms:
			if not (r_v is Dictionary):
				continue
			var r: Dictionary = r_v
			var rid := int(r.get("id", 0))
			var rname := FormatLib.capitalize_first(String(r.get("name", ScreenWords.w("screen.chronicle.realm"))))
			var leader := String(r.get("leader_name", ScreenWords.w("screen.chronicle.council")))
			var gov := String(r.get("government", r.get("gov", "lordship"))).replace("_", " ").capitalize()
			var summary := ScreenWords.w("screen.chronicle.ruled_by", {"rname": rname, "leader": leader if leader != "" else ScreenWords.w("screen.chronicle.local_council"), "gov": gov})
			_realms_summary.append({"id": rid, "name": rname, "leader": leader, "government": gov})
			hf_rows.append({
				"_row_id": "house:%d" % rid,
				"_chapter": &"houses_folk",
				"event_id": 0,
				"title": rname,
				"subtitle": ScreenWords.w("screen.chronicle.house_realm", {"leader": (leader if leader != "" else ScreenWords.w("screen.chronicle.council"))}),
				"date": String(_book_data.get("date", "")),
				"tag": ScreenWords.w("screen.chronicle.house"),
				"place_id": focus_sid,
				"place_name": rname,
				"is_local": rname.to_lower() == String(_book_data.get("realm_name", "")).to_lower(),
				"worldline": false,
				"body": summary,
				"details": [
					ScreenWords.w("screen.chronicle.realm_2", {"rname": rname}),
					ScreenWords.w("screen.chronicle.ruler", {"leader": (leader if leader != "" else ScreenWords.w("screen.chronicle.unclaimed"))}),
					ScreenWords.w("screen.chronicle.governance", {"gov": gov}),
				],
				"why": [],
				"search_blob": (ScreenWords.w("screen.chronicle.house_realm_2", {"rname": rname, "leader": leader, "gov": gov})).to_lower(),
			})

	for n_v in chapters.get("notables", []):
		if not (n_v is Dictionary):
			continue
		var n: Dictionary = n_v
		var nid := int(n.get("id", 0))
		var nm := String(n.get("name", ScreenWords.w("screen.chronicle.notable")))
		var role := String(n.get("role", "commoner")).replace("_", " ").capitalize()
		var age := int(n.get("age", 25))
		var res_nm := String(n.get("residence_name", focus_name))
		var traits := String(n.get("trait_summary", ScreenWords.w("screen.chronicle.balanced")))
		var is_loc := bool(n.get("is_local", false))
		hf_rows.append({
			"_row_id": "notable:%d" % nid,
			"_chapter": &"houses_folk",
			"event_id": 0,
			"title": nm,
			"subtitle": ScreenWords.w("screen.chronicle.of_age", {"role": role, "res_nm": res_nm, "age": age}),
			"date": ScreenWords.w("screen.chronicle.age", {"age": age}),
			"tag": role.to_upper(),
			"place_id": int(n.get("residence", 0)),
			"place_name": res_nm,
			"is_local": is_loc,
			"worldline": bool(n.get("promoted", false)),
			"body": ScreenWords.w("screen.chronicle.serves_as_in_temperament", {"nm": nm, "role": role.to_lower(), "res_nm": res_nm, "traits": traits}),
			"details": [
				ScreenWords.w("screen.chronicle.role_age", {"role": role, "age": age}),
				ScreenWords.w("screen.chronicle.residence", {"res_nm": res_nm, "is_loc": ScreenWords.w("screen.chronicle.local") if is_loc else ""}),
				ScreenWords.w("screen.chronicle.temperament", {"traits": traits}),
			],
			"why": [],
			"search_blob": ("%s %s %s %s" % [nm, role, res_nm, traits]).to_lower(),
		})
	_chapter_rows[&"houses_folk"] = hf_rows

	# Chapter III: Places & Prices (8 goods + active caravans)
	var pp_rows: Array[Dictionary] = []
	var ledger_d: Dictionary = chapters.get("ledger", {})
	for g_v in ledger_d.get("goods", []):
		if not (g_v is Dictionary):
			continue
		var g: Dictionary = g_v
		var tid := String(g.get("theme_id", "good"))
		var glbl := String(g.get("label", tid.capitalize()))
		var ratio := float(g.get("index_ratio", 1.0))
		var band := String(g.get("band", "fair"))
		var sym := "◆" if band == "scarce" else ("▲" if band == "dear" else ("▼" if band in ["cheap", "glut"] else "●"))
		var shock_ev := int(g.get("last_shock_event", 0))
		var why_lines: Array[String] = []
		if shock_ev != 0:
			why_lines = inspect_why(shock_ev)
		pp_rows.append({
			"_row_id": "good:%s" % tid,
			"_chapter": &"places_prices",
			"event_id": shock_ev,
			"title": VoiceWords.say("%s — %.2f cp (%s %s)" % [glbl, float(g.get("price", 1.0)), sym, band.to_upper()]),
			"subtitle": ScreenWords.w("screen.chronicle.x_usual_stock", {"focus_name": focus_name, "ratio": "%.2f" % [ratio], "stock": FormatLib.format_int_commas(int(round(float(g.get("stock", 0.0)))))}),
			"date": String(_book_data.get("date", "")),
			"tag": "%s %s" % [sym, band.to_upper()],
			"place_id": focus_sid,
			"place_name": focus_name,
			"is_local": true,
			"worldline": false,
			"body": ScreenWords.w("screen.chronicle.trades_at_in_base_ratio_x_band", {"glbl": glbl, "price": "%.2f" % [float(g.get("price", 1.0))], "focus_name": focus_name, "base": "%.2f" % [float(g.get("base", 1.0))], "ratio": "%.2f" % [ratio], "band": band.to_upper(), "money": Page.money()}),
			"details": [
				ScreenWords.w("screen.chronicle.storehouse_stock_monthly_demand", {"stock": FormatLib.format_int_commas(int(round(float(g.get("stock", 0.0))))), "demand": FormatLib.format_int_commas(int(round(float(g.get("demand", 0.0)))))}),
				ScreenWords.w("screen.chronicle.price_index_x_base", {"ratio": "%.2f" % [ratio], "sym": sym, "band": band.to_upper()}),
			],
			"why": why_lines,
			"search_blob": ("%s %s %s %s %s" % [glbl, tid, band, focus_name, " ".join(why_lines)]).to_lower(),
		})
	for c_v in ledger_d.get("caravans", []):
		if not (c_v is Dictionary):
			continue
		var c: Dictionary = c_v
		var cid := int(c.get("id", 0))
		var orig := String(c.get("origin_name", ScreenWords.w("screen.chronicle.road")))
		var dest := String(c.get("dest_name", ScreenWords.w("screen.chronicle.town")))
		var st_s := String(c.get("status", "idle")).to_upper()
		@warning_ignore("integer_division")
		var pct := int(c.get("progress", 0)) / 10
		pp_rows.append({
			"_row_id": "caravan:%d" % (cid & 0xFFFFFFFF),
			"_chapter": &"places_prices",
			"event_id": 0,
			"title": ScreenWords.w("screen.chronicle.caravan", {"orig": orig, "dest": dest}),
			"subtitle": ScreenWords.w("screen.chronicle.guards", {"st_s": st_s, "pct": pct, "troops": int(c.get("troops", 0))}),
			"date": st_s,
			"tag": ScreenWords.w("screen.chronicle.caravan_2"),
			"place_id": int(c.get("origin", 0)),
			"place_name": orig,
			"is_local": int(c.get("origin", 0)) == focus_sid or int(c.get("destination", 0)) == focus_sid,
			"worldline": false,
			"body": ScreenWords.w("screen.chronicle.caravan_travelling_from_to", {"orig": orig, "dest": dest, "st_s": st_s.to_lower(), "pct": pct, "troops": int(c.get("troops", 0)), "guard_strength": "%.1f" % [float(c.get("guard_strength", 0.0))]}),
			"why": [],
			"search_blob": (ScreenWords.w("screen.chronicle.caravan_3", {"orig": orig, "dest": dest, "st_s": st_s})).to_lower(),
		})
	_chapter_rows[&"places_prices"] = pp_rows

	# Chapter IV: Your Deeds (Worldline deeds, Situations, per-slot Rumours)
	var deed_rows: Array[Dictionary] = []
	for di in (chapters.get("deeds_rumors", []) as Array).size():
		var dr_v: Variant = (chapters["deeds_rumors"] as Array)[di]
		if not (dr_v is Dictionary):
			continue
		var dr: Dictionary = dr_v
		var ekind := String(dr.get("entry_kind", "situation"))
		var is_wl := bool(dr.get("player_linked", false))
		var pname := String(dr.get("place_name", focus_name))
		var why_arr: Array[String] = []
		for w_v in dr.get("why", []):
			why_arr.append(String(w_v))
		if ekind == "rumor":
			var rtxt := String(dr.get("text", ""))
			var rtick := int(dr.get("tick", 0))
			deed_rows.append({
				"_row_id": "rumor:%d:%d" % [rtick, di],
				"_chapter": &"your_deeds",
				"event_id": 0,
				"title": ScreenWords.w("screen.chronicle.overheard_in", {"pname": pname}),
				"subtitle": ScreenWords.w("screen.chronicle.a_rumour_you_heard", {"playerwords": PlayerWords.dated(FormatLib.format_tick_short(rtick))}),
				"date": FormatLib.format_tick_short(rtick),
				"tag": ScreenWords.w("screen.chronicle.rumour"),
				"place_id": int(dr.get("place", focus_sid)),
				"place_name": pname,
				"is_local": int(dr.get("place", focus_sid)) == focus_sid,
				"worldline": false,
				"body": VoiceWords.say("\"%s\"" % rtxt),
				"why": why_arr,
				"search_blob": (ScreenWords.w("screen.chronicle.rumour_2", {"pname": pname, "rtxt": rtxt})).to_lower(),
			})
		else:
			var st_s := String(dr.get("state", "open"))
			var skind := String(dr.get("kind", "situation")).replace("_", " ").capitalize()
			var days := int(dr.get("days_remaining", 0))
			var clock_s := ScreenWords.w("screen.chronicle.d_left", {"days": days}) if st_s == "open" and days > 0 else ""
			var lead := why_arr[0] if not why_arr.is_empty() else ("%s in %s (%s)." % [skind, pname, st_s])
			deed_rows.append({
				"_row_id": "deed:%d:%d" % [int(dr.get("situation_id", 0)), di],
				"_chapter": &"your_deeds",
				"event_id": int(dr.get("situation_id", 0)),
				"title": "%s — %s" % [skind, pname],
				"subtitle": "%s%s · %s" % [st_s.to_upper(), clock_s, String(dr.get("ladder", "standard")).capitalize()],
				"date": String(_book_data.get("date", "")),
				"tag": ScreenWords.w("screen.chronicle.worldline") if is_wl else st_s.to_upper(),
				"place_id": int(dr.get("place", 0)),
				"place_name": pname,
				"is_local": int(dr.get("place", 0)) == focus_sid,
				"worldline": is_wl,
				"body": lead,
				"why": why_arr,
				"search_blob": ("%s %s %s %s %s" % [skind, st_s, pname, lead, " ".join(why_arr)]).to_lower(),
			})
	_chapter_rows[&"your_deeds"] = deed_rows


func _rebuild_filtered_rows() -> void:
	_filtered_rows.clear()
	var cid := get_chapter_id()
	var all_r: Array = _chapter_rows.get(cid, [])
	var q_low := _search_query.to_lower()
	for r_v in all_r:
		if not (r_v is Dictionary):
			continue
		var r: Dictionary = r_v
		if _filter_mode == &"worldline" and not bool(r.get("worldline", false)):
			continue
		if _filter_mode == &"local" and not bool(r.get("is_local", false)):
			continue
		if q_low != "" and not String(r.get("search_blob", "")).contains(q_low):
			continue
		_filtered_rows.append(r)
	_page_idx = clampi(_page_idx, 0, maxi(0, get_page_count() - 1))
	_resolve_selected_entry()


func _resolve_selected_entry() -> void:
	_selected_entry = {}
	if _filtered_rows.is_empty():
		_selected_row_id = ""
		return
	for r: Dictionary in _filtered_rows:
		if String(r.get("_row_id", "")) == _selected_row_id:
			_selected_entry = r
			return
	var start := _page_idx * ITEMS_PER_PAGE
	var pick := clampi(start, 0, _filtered_rows.size() - 1)
	_selected_entry = _filtered_rows[pick]
	_selected_row_id = String(_selected_entry.get("_row_id", ""))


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
	if _book_data.is_empty():
		return tr_key("screen.chronicle.title_fallback")
	return ScreenWords.w("screen.chronicle.chronicle_of", {"settlement_name": String(_book_data.get("settlement_name", ScreenWords.w("screen.chronicle.the_realm")))})


func page_subtitle() -> String:
	return _vitals_lbl.text if (_vitals_lbl != null and not _book_data.is_empty()) else ""


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	# The hub window is the frame and the title bar; this container only lays the page out.
	_frame = MarginContainer.new()
	_frame.name = "ChronicleFrame"
	_frame.anchor_right = 1.0
	_frame.anchor_bottom = 1.0
	Page.bare_frame(_frame)
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "ChronicleColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 8)
	_frame.add_child(root_v)

	# Kept for callers that read them; the window shows the title and the settlement's state.
	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "ChronicleEyebrow"
	_eyebrow_lbl.visible = false
	root_v.add_child(_eyebrow_lbl)
	_bookmark_lbl = Label.new()
	_bookmark_lbl.name = "BookmarkBadge"
	_bookmark_lbl.visible = false
	root_v.add_child(_bookmark_lbl)
	_title_lbl = Label.new()
	_title_lbl.name = "ChronicleTitle"
	_title_lbl.text = tr_key("screen.chronicle.title_fallback")
	_title_lbl.visible = false
	root_v.add_child(_title_lbl)
	_vitals_lbl = Label.new()
	_vitals_lbl.name = "SettlementVitals"
	_vitals_lbl.visible = false
	root_v.add_child(_vitals_lbl)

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

	# 4 Chapter tabs
	var tab_row := Page.WordRow.new()
	tab_row.name = "ChapterTabs"
	tab_row.separation = 5
	root_v.add_child(tab_row)

	_chapter_buttons.clear()
	for ci in CHAPTER_ORDER.size():
		var cb := Button.new()
		cb.name = "ChapterTab_%s" % String(CHAPTER_ORDER[ci])
		cb.text = ScreenWords.w(CHAPTER_SHORT_LABELS[ci])
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.clip_text = true
		cb.pressed.connect(set_chapter.bind(ci))
		tab_row.add_child(cb)
		_chapter_buttons.append(cb)

	# Search & Filter toolbar
	var search_row := Page.WordRow.new()
	search_row.name = "SearchFilterBar"
	search_row.separation = 6
	root_v.add_child(search_row)

	_search_edit = LineEdit.new()
	_search_edit.name = "ChronicleSearchInput"
	_search_edit.placeholder_text = tr_key("screen.chronicle.search_placeholder")
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.text_changed.connect(func(nt: String) -> void:
		if not _syncing_search:
			set_search_query(nt)
	)
	search_row.add_child(_search_edit)

	_filter_btn = Button.new()
	_filter_btn.name = "FilterCycleBtn"
	_filter_btn.text = ScreenWords.w(FILTER_LABELS[&"all"])
	_filter_btn.custom_minimum_size = Vector2(170, 0)
	_filter_btn.pressed.connect(cycle_filter_mode)
	search_row.add_child(_filter_btn)
	_filter_btn.focus_neighbor_left = _filter_btn.get_path_to(_search_edit)       # also when the field has a line of its own
	_search_edit.focus_neighbor_bottom = _search_edit.get_path_to(_filter_btn)

	_clear_btn = Button.new()
	_clear_btn.name = "ClearSearchBtn"
	_clear_btn.text = ScreenWords.w("screen.chronicle.clear")
	_clear_btn.custom_minimum_size = Vector2(96, 0)
	_clear_btn.pressed.connect(func() -> void:
		_filter_mode = &"all"
		set_search_query("")
	)
	search_row.add_child(_clear_btn)

	# Two-folio spread: Left Chapter Entries + Pagination | Right Inspector & Why? Causal Chain
	var spread := HBoxContainer.new()
	spread.name = "ChronicleSpread"
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 14)
	root_v.add_child(spread)

	var left_v := VBoxContainer.new()
	left_v.name = "LeftFolio"
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.size_flags_stretch_ratio = 1.0
	left_v.add_theme_constant_override("separation", 4)
	spread.add_child(left_v)

	_left_sec_lbl = Label.new()
	_left_sec_lbl.name = "ChapterHeading"
	_left_sec_lbl.theme_type_variation = "SectionLabel"
	_left_sec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_v.add_child(_left_sec_lbl)

	var folio_well: Dictionary = Page.well("FolioWell", "InnerRecessPanel", 2)
	_left_scroll = folio_well["scroll"]
	_left_scroll.name = "FolioListScroll"
	_left_list = folio_well["list"]
	_left_list.name = "FolioEntries"
	left_v.add_child(folio_well["panel"] as Control)

	# Pagination footer
	var pag := Page.WordRow.new()
	pag.name = "PaginationRow"
	pag.separation = 6
	left_v.add_child(pag)

	_prev_btn = Button.new()
	_prev_btn.name = "PrevFolioBtn"
	_prev_btn.text = tr_key("screen.chronicle.back")
	_prev_btn.custom_minimum_size = Vector2(110, 0)
	_prev_btn.pressed.connect(prev_page)
	pag.add_child(_prev_btn)

	_folio_lbl = Label.new()
	_folio_lbl.name = "FolioCounter"
	_folio_lbl.theme_type_variation = "SectionLabel"
	_folio_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_folio_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_folio_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_folio_lbl.clip_text = true
	pag.add_child(_folio_lbl)

	_next_btn = Button.new()
	_next_btn.name = "NextFolioBtn"
	_next_btn.text = tr_key("screen.chronicle.on")
	_next_btn.custom_minimum_size = Vector2(110, 0)
	_next_btn.pressed.connect(next_page)
	pag.add_child(_next_btn)

	# Right pane: Entry & Causal Chain (WHY?) Inspector
	_right_panel = PanelContainer.new()
	_right_panel.name = "WhyInspectorPanel"
	_right_panel.theme_type_variation = "LeafPanel"
	_right_panel.clip_contents = true
	_right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_stretch_ratio = 1.08
	_right_panel.rotation = 0.0
	spread.add_child(_right_panel)

	_right_scroll = ScrollContainer.new()
	_right_scroll.name = "WhyInspectorScroll"
	_right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right_panel.add_child(_right_scroll)

	_right_box = VBoxContainer.new()
	_right_box.name = "WhyInspectorBody"
	_right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_box.add_theme_constant_override("separation", 5)
	_right_scroll.add_child(_right_box)


func _apply_compact_btn(btn: Button, px_h: int = 8, px_v: int = 4) -> void:
	Page.compact(btn, page_theme(), px_h, px_v)


func _clear_box(box: Node) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()


func _sync_error_banner() -> void:
	if not _ui_built:
		return
	_error_panel.visible = _error_message != ""
	_error_lbl.text = _error_message


func _render_all() -> void:
	if not _ui_built:
		return
	_sync_error_banner()

	_eyebrow_lbl.text = String(active_spec.get("display_name", active_skin_id))
	_bookmark_lbl.text = ScreenWords.w("screen.chronicle.bookmark_chapter_folio", {"chapter_idx": _chapter_idx + 1, "page_idx": _page_idx + 1})

	if _book_data.is_empty():
		_title_lbl.text = tr_key("screen.chronicle.title_fallback")
		_vitals_lbl.text = tr_key("screen.chronicle.this_realms_chronicle_has_not")
	else:
		var sname := String(_book_data.get("settlement_name", ScreenWords.w("screen.chronicle.realm")))
		var rname := String(_book_data.get("realm_name", ScreenWords.w("screen.chronicle.independent")))
		_title_lbl.text = ScreenWords.w("screen.chronicle.chronicle_of_2", {"sname": sname})
		var flags: Array[String] = []
		if bool(_book_data.get("famine", false)):
			flags.append("famine")
		if bool(_book_data.get("fire", false)):
			flags.append("fire")
		var flag_s := (" · " + " and ".join(flags)) if not flags.is_empty() else ""
		_vitals_lbl.text = ScreenWords.w("screen.chronicle.souls_granaries_unrest", {"rname": rname, "date": PlayerWords.dated(String(_book_data.get("date", ""))), "population": FormatLib.format_int_commas(int(_book_data.get("population", 0))), "food_security": "%.0f" % [float(_book_data.get("food_security", 1.0)) * 100.0], "unrest": "%.0f" % [float(_book_data.get("unrest", 0.0)) * 100.0], "flag_s": flag_s})

	for ci in _chapter_buttons.size():
		var cb: Button = _chapter_buttons[ci]
		Page.toolbar_button(cb, page_theme(), text_scale, ci == _chapter_idx)

	_filter_btn.text = ScreenWords.w(FILTER_LABELS.get(_filter_mode, ScreenWords.w("screen.chronicle.filter_all")))
	Page.toolbar_button(_filter_btn, page_theme(), text_scale, _filter_mode != &"all")
	Page.toolbar_button(_clear_btn, page_theme(), text_scale, false)
	Page.toolbar_button(_prev_btn, page_theme(), text_scale, false)
	Page.toolbar_button(_next_btn, page_theme(), text_scale, false)

	_render_entry_list()
	_render_inspector()


func _render_entry_list() -> void:
	_clear_box(_left_list)
	_left_sec_lbl.text = "%s (%d)" % [ScreenWords.w(CHAPTER_LABELS[_chapter_idx]).to_upper(), _filtered_rows.size()]

	var total_pages := get_page_count()
	_folio_lbl.text = ScreenWords.w("screen.chronicle.page_of", {"page_idx": _page_idx + 1, "total_pages": int(total_pages)})
	_prev_btn.disabled = (_page_idx <= 0)
	_next_btn.disabled = (_page_idx >= total_pages - 1)

	if _book_data.is_empty():
		var el := Label.new()
		el.name = "EmptyChronicleLabel"
		el.theme_type_variation = "SubtitleLabel"
		el.text = tr_key("screen.chronicle.this_realms_chronicle_has_not")
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.custom_minimum_size = Vector2(80, 0)
		_left_list.add_child(Page.empty_state(el))
		return

	if _filtered_rows.is_empty():
		var ef := Label.new()
		ef.name = "EmptyFilterLabel"
		ef.theme_type_variation = "SubtitleLabel"
		ef.text = tr_key("empty.chronicle_search") if (_search_query != "" or _filter_mode != &"all") else tr_key("empty.chronicle_chapter")
		ef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ef.custom_minimum_size = Vector2(80, 0)
		_left_list.add_child(Page.empty_state(ef))
		return

	var start := _page_idx * ITEMS_PER_PAGE
	var end := mini(_filtered_rows.size(), start + ITEMS_PER_PAGE)
	for i in range(start, end):
		var r: Dictionary = _filtered_rows[i]
		var rid := String(r.get("_row_id", ""))
		var is_sel := (rid == _selected_row_id)
		var wl_mark := "★ " if bool(r.get("worldline", false)) else ""
		var tag_s := String(r.get("tag", ""))
		var title_s := String(r.get("title", ""))
		if title_s.length() > 74:
			title_s = title_s.substr(0, 71) + "..."
		var btn := Button.new()
		btn.name = "ChronRow_%d" % i
		Page.list_row(btn, page_theme(), text_scale, is_sel)
		# The title reads as the chronicler's line; the kind of entry is named in the inspector, not as a prefix.
		btn.text = "%s%s" % [wl_mark, VoiceWords.say(title_s) if title_s != "" else Page.plain_name(tag_s)]
		btn.pressed.connect(select_entry_by_id.bind(rid))
		_left_list.add_child(btn)
		if i == end - 1:
			_link_page_turners(btn)


## By pad: down from the last entry to the page turners and up again, also when they stand below what is in view (large
## text), where the engine's own search passes over them.
func _link_page_turners(last: Button) -> void:
	if not last.is_inside_tree() or not _next_btn.is_inside_tree():
		return
	var above: Control = last
	for turn: Button in [_prev_btn, _next_btn]:
		turn.focus_neighbor_top = NodePath()
		turn.focus_neighbor_bottom = NodePath()
		if turn.disabled:
			continue
		above.focus_neighbor_bottom = above.get_path_to(turn)
		turn.focus_neighbor_top = turn.get_path_to(above)
		above = turn


func _render_inspector() -> void:
	_clear_box(_right_box)
	if _selected_entry.is_empty():
		var el := Label.new()
		el.theme_type_variation = "SubtitleLabel"
		el.text = tr_key("screen.chronicle.choose_an_entry_on_the_left_to")
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.custom_minimum_size = Vector2(80, 0)
		_right_box.add_child(Page.empty_state(el))
		return

	var is_wl := bool(_selected_entry.get("worldline", false))
	var tag_s := String(_selected_entry.get("tag", ScreenWords.w("screen.chronicle.record")))
	var wl_badge := ScreenWords.w("screen.chronicle.a_deed_that_turned_the_valley") if is_wl else ""
	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = "%s%s" % [tag_s, wl_badge]
	_right_box.add_child(hdr)

	var t_lbl := Label.new()
	t_lbl.name = "InspectorTitle"
	t_lbl.theme_type_variation = "HeadingLabel"
	t_lbl.text = VoiceWords.say(String(_selected_entry.get("title", "")))
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_lbl.custom_minimum_size = Vector2(80, 0)
	_right_box.add_child(t_lbl)

	var sub_lbl := Label.new()
	sub_lbl.theme_type_variation = "SubtitleLabel"
	sub_lbl.text = String(_selected_entry.get("subtitle", ""))
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.custom_minimum_size = Vector2(80, 0)
	_right_box.add_child(sub_lbl)

	_right_box.add_child(HSeparator.new())

	var title_txt := String(_selected_entry.get("title", ""))
	var body_txt := String(_selected_entry.get("body", ""))
	if body_txt != "" and body_txt != title_txt:
		var body_lbl := Label.new()
		body_lbl.text = VoiceWords.say(body_txt)
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_lbl.custom_minimum_size = Vector2(80, 0)
		_right_box.add_child(body_lbl)
	elif body_txt != "":
		var ctx_lbl := Label.new()
		var place_nm := String(_selected_entry.get("place_name", ScreenWords.w("screen.chronicle.the_realm")))
		var date_s := String(_selected_entry.get("date", ""))
		ctx_lbl.text = ScreenWords.w("screen.chronicle.inked_in_the_annals_of_what_led", {"place_nm": place_nm if place_nm != "" else ScreenWords.w("screen.chronicle.the_realm"), "playerwords": PlayerWords.dated(date_s) if date_s != "" else ScreenWords.w("screen.chronicle.this_year")})
		ctx_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ctx_lbl.custom_minimum_size = Vector2(80, 0)
		_right_box.add_child(ctx_lbl)

	var details: Array = _selected_entry.get("details", []) if _selected_entry.get("details") is Array else []
	for d_v in details:
		var dl := Label.new()
		dl.text = "• " + VoiceWords.say(String(d_v))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(80, 0)
		_right_box.add_child(dl)

	# Causal Chain (WHY?) section
	_right_box.add_child(HSeparator.new())
	var why_hdr := Label.new()
	why_hdr.name = "WhyHeader"
	why_hdr.theme_type_variation = "SectionLabel"
	why_hdr.text = tr_key("screen.chronicle.why_it_came_to_this")
	_right_box.add_child(why_hdr)

	var why_chain: Array[String] = get_selected_why_chain()
	if why_chain.is_empty():
		var root_l := Label.new()
		root_l.theme_type_variation = "SubtitleLabel"
		root_l.text = tr_key("screen.chronicle.nothing_earlier_is_recorded_it")
		root_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		root_l.custom_minimum_size = Vector2(80, 0)
		_right_box.add_child(root_l)
	else:
		for wi in mini(6, why_chain.size()):
			var prefix := "◆ " if wi == 0 else "  ↳ "
			var wl := Label.new()
			wl.name = "WhyStep_%d" % wi
			wl.theme_type_variation = "" if wi == 0 else "SubtitleLabel"
			wl.text = prefix + PlayerWords.dated(why_chain[wi])
			wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			wl.custom_minimum_size = Vector2(80, 0)
			_right_box.add_child(wl)
