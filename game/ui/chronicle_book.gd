class_name ChronicleBook
extends Control
## In-Inn Chronicle Book Reader (Step 2b integrated from M4 "The Living Valley").
## - Reads live Chronicle state strictly via `chronicle.view()` (ChronicleView) and read-only getters.
## - Four chapters: Valley Annals, Local Ledger, Deeds & Rumors, Notable Fates.
## - Per-slot bookmarking via `PlayerQuestLog` keyed by `player_slot: int` / `PlayerSlots` (zero player singletons!).
## - Parchment-styled Godot UI Control + deterministic plain-text export for headless verification.

const _PlayerQuestLog = preload("res://quests/player_quest_log.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _PlayerSlots = preload("res://core/commands/player_slots.gd")

const CHAPTER_KEYS: Array[String] = ["annals", "ledger", "deeds_rumors", "notables"]
const CHAPTER_TITLES: Array[String] = [
	"I. Valley Annals",
	"II. Local Ledger",
	"III. Deeds & Rumors",
	"IV. Notable Fates",
]

const TRAIT_POS: Array[String] = ["Bold", "Kind", "Honest", "Greedy", "Pious", "Ambitious", "Loyal", "Hot"]
const TRAIT_NEG: Array[String] = ["Timid", "Cruel", "Deceitful", "Generous", "Profane", "Content", "Fickle", "Calm"]

const GOOD_LABELS := {
	"grain": "Grain",
	"meat_fish": "Meat & Fish",
	"timber": "Timber",
	"stone": "Stone",
	"iron": "Iron",
	"tools_weapons": "Tools & Arms",
	"cloth": "Cloth",
	"luxury": "Luxury",
}

const ITEMS_PER_PAGE := {
	"annals": 6,
	"ledger": 8,
	"deeds_rumors": 6,
	"notables": 9,
}

var book_data: Dictionary = {}
var current_chapter: int = 0
var current_page: int = 0
var active_slot: int = 0
var _quest_log: _PlayerQuestLog = null

var _ui_built := false
var _title_label: Label
var _subtitle_label: Label
var _tab_buttons: Array[Button] = []
var _body_box: VBoxContainer
var _page_label: Label
var _prev_btn: Button
var _next_btn: Button
var _slot_label: Label


func _ready() -> void:
	_ensure_ui()
	if not book_data.is_empty():
		_render_ui()


## Builds a deterministic read-only Chronicle Book data model for `settlement_id` and `player_slot`.
static func build_book_data(chronicle: Object, settlement_id: int, player_slot: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var view: Object = chronicle.view()
	var setls: Array = chronicle.get_settlements()
	var setl_names := {}
	var focus_setl := {}
	for s in setls:
		if s is Dictionary:
			var sid := int(s["id"])
			setl_names[sid] = String(s.get("name", "Settlement"))
			if sid == settlement_id:
				focus_setl = s
	if focus_setl.is_empty() and not setls.is_empty():
		focus_setl = setls[0]
		settlement_id = int(focus_setl["id"])

	var setl_name := String(focus_setl.get("name", "Valley"))
	var realms: Array = chronicle.get_realms()
	var owner_id := int(focus_setl.get("owner", 0))
	var realm_name := "Independent"
	var ruler_name := ""
	for r in realms:
		if r is Dictionary and int(r.get("id", 0)) == owner_id:
			realm_name = _ChronicleFormat.capitalize_first(String(r.get("name", "Realm")))
			ruler_name = String(r.get("leader_name", ""))
			break
	# P5/P3: the realm's treasury, tax rate, host and decree in force (Chronicle get_realm_policy).
	var realm_policy: Dictionary = chronicle.call(&"get_realm_policy", owner_id) if owner_id != 0 and chronicle.has_method(&"get_realm_policy") else {}

	# Chapter 1: Valley Annals (local events + valley-wide worldline deeds + major valley events, deduplicated)
	var all_events: Array = chronicle.events_since(0, 0.0, false)
	var local_annals: Array[Dictionary] = []
	var wl_valley_annals: Array[Dictionary] = []
	var valley_annals: Array[Dictionary] = []
	var seen_dedup := {}
	var resolved_threat_ticks := {}

	# Pre-index resolved/moot threat ticks so standalone intermediate CLEARED glue isn't duplicated next to it.
	for ev_v in all_events:
		if ev_v is Dictionary:
			var t_raw := String(ev_v.get("text", "")).strip_edges()
			if t_raw.begins_with("SITUATION threat resolved ") or t_raw.begins_with("SITUATION threat moot "):
				resolved_threat_ticks["%d|%d" % [int(ev_v.get("place", 0)), int(ev_v.get("tick", 0))]] = true

	for idx in range(all_events.size() - 1, -1, -1):
		var ev: Dictionary = all_events[idx]
		var eid := int(ev.get("id", 0))
		var place := int(ev.get("place", 0))
		var ev_tick := int(ev.get("tick", 0))
		var imp := float(ev.get("importance", 0.0))
		var txt := String(ev.get("text", "")).strip_edges()
		var is_wl: bool = bool(view.worldline(eid))
		var is_arrival := txt.begins_with("PLAYER ")
		if is_arrival or bool(ev.get("secret", false)):
			continue  # lane M: a secret plot (EF_SECRET) is no annal
		var is_deed_ev := txt.begins_with("DEED ")
		var is_cleared_glue := txt.begins_with("CLEARED ") and resolved_threat_ticks.has("%d|%d" % [place, ev_tick])
		if is_cleared_glue:
			continue

		# Deduplicate repeated identical-month non-worldline situation bursts (e.g. 8x shortage opens/failed in one month).
		@warning_ignore("integer_division")
		var month_bucket := ev_tick / _ChronicleFormat.TICKS_PER_MONTH
		var dedup_key := "%d|%d|%s" % [month_bucket, place, _ChronicleFormat.collapse_spaces(txt)]
		if not is_wl and seen_dedup.has(dedup_key):
			continue
		seen_dedup[dedup_key] = true

		if place == settlement_id:
			if local_annals.size() < 20:
				local_annals.append(_decorate_event(ev, view, setl_names, is_wl))
		elif is_wl and (is_deed_ev or imp >= 0.30):
			if wl_valley_annals.size() < 10:
				wl_valley_annals.append(_decorate_event(ev, view, setl_names, is_wl))
		elif imp >= 0.45 and valley_annals.size() < 18:
			valley_annals.append(_decorate_event(ev, view, setl_names, is_wl))
	var annals: Array[Dictionary] = []
	for e in local_annals:
		annals.append(e)
	for e in wl_valley_annals:
		if annals.size() >= 30:
			break
		annals.append(e)
	for e in valley_annals:
		if annals.size() >= 30:
			break
		annals.append(e)

	# Chapter 2: Local Ledger (8-good live prices, supply/famine indicators, active caravans)
	var price_board: Dictionary = view.prices(settlement_id)
	var goods_rows: Array[Dictionary] = []
	for g in price_board.get("goods", []):
		if g is Dictionary:
			var tid := String(g.get("theme_id", g.get("core_token", "good")))
			goods_rows.append({
				"index": int(g.get("index", 0)),
				"theme_id": tid,
				"label": String(GOOD_LABELS.get(tid, tid.capitalize())),
				"core_token": String(g.get("core_token", "")),
				"base": float(g.get("base", 1.0)),
				"price": float(g.get("price", 1.0)),
				"price_smoothed": float(g.get("price_smoothed", 1.0)),
				"index_ratio": float(g.get("index_ratio", 1.0)),
				"trend": float(g.get("trend", 0.0)),
				"band": String(g.get("band", "fair")),
				"stock": float(g.get("stock", 0.0)),
				"demand": float(g.get("demand", 0.0)),
				"last_shock_event": int(g.get("last_shock_event", 0)),
			})

	var all_caravans: Array = view.get_active_caravans()
	var now_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else 0
	var local_caravans: Array[Dictionary] = []
	var valley_caravans: Array[Dictionary] = []
	for c in all_caravans:
		if not (c is Dictionary):
			continue
		var row := {
			"id": int(c.get("id", 0)),
			"origin": int(c.get("origin", 0)),
			"origin_name": String(setl_names.get(int(c.get("origin", 0)), "Road")),
			"destination": int(c.get("destination", 0)),
			"dest_name": String(setl_names.get(int(c.get("destination", 0)), "Home")),
			"status": String(c.get("status", "idle")),
			"progress": int(c.get("progress", 0)),
			"troops": int(c.get("troops", 0)),
			"guard_strength": float(c.get("guard_strength", 0.0)),
			# Lane M: ETA = arrive - now ("due in 1 day 4 hours" / "overdue by 5 hours"), from the Party itself.
			"arrive": int(c.get("arrive", 0)),
			"eta": String(_ChronicleFormat.caravan_eta(int(c.get("arrive", 0)), now_tick, String(c.get("status", "idle"))).get("text", "")),
		}
		if row["origin"] == settlement_id or row["destination"] == settlement_id:
			local_caravans.append(row)
		elif row["status"] != "idle" and valley_caravans.size() < 6:
			valley_caravans.append(row)
	var ledger_caravans: Array[Dictionary] = local_caravans if not local_caravans.is_empty() else valley_caravans

	# Chapter 3: Deeds & Rumors (local + valley situations, worldline deeds highlighted, per-slot rumors)
	var deeds_rumors: Array[Dictionary] = []
	var seen_sits := {}
	var local_sits: Array = view.get_all_situations(settlement_id)
	var valley_sits: Array = view.get_all_situations(0)
	for s_list in [local_sits, valley_sits]:
		for s_idx in range(s_list.size() - 1, -1, -1):
			var s: Dictionary = s_list[s_idx]
			var sid := int(s.get("id", 0))
			if seen_sits.has(sid):
				continue
			if deeds_rumors.size() >= 18 and not bool(s.get("player_linked", false)):
				continue
			seen_sits[sid] = true
			var head_ev := int(s.get("close_event", 0))
			if head_ev == 0:
				head_ev = int(s.get("event", 0))
			var why_list: Array = view.why(head_ev) if head_ev != 0 else s.get("why", [])
			var wl: bool = bool(view.worldline(head_ev)) if head_ev != 0 else bool(s.get("player_linked", false))
			var s_state := String(s.get("state_token", ""))
			var s_days := maxi(0, int(s.get("days_remaining", 0))) if s_state == "open" else 0
			deeds_rumors.append({
				"entry_kind": "situation",
				"situation_id": sid,
				"kind": String(s.get("kind_token", "")),
				"state": s_state,
				"place": int(s.get("place", 0)),
				"place_name": String(setl_names.get(int(s.get("place", 0)), "Valley")),
				"days_remaining": s_days,
				"clock_stage": String(s.get("clock_stage_token", "")),
				"ladder": String(s.get("ladder_token", "standard")),
				"player_linked": wl,
				"why": _formatted_why_array(why_list),
			})
	# Order Chapter III cleanly: Worldline deeds -> fresh Slot rumors -> open situations -> recent closed situations!
	var wl_sits: Array[Dictionary] = []
	var other_sits: Array[Dictionary] = []
	for dr: Dictionary in deeds_rumors:
		if bool(dr["player_linked"]):
			wl_sits.append(dr)
		else:
			other_sits.append(dr)
	var sit_sorter := func(a: Dictionary, b: Dictionary) -> bool:
		var ao := 1 if String(a["state"]) == "open" else 0
		var bo := 1 if String(b["state"]) == "open" else 0
		if ao != bo:
			return ao > bo
		var al := 1 if int(a["place"]) == settlement_id else 0
		var bl := 1 if int(b["place"]) == settlement_id else 0
		if al != bl:
			return al > bl
		return int(a["situation_id"]) > int(b["situation_id"])
	wl_sits.sort_custom(sit_sorter)
	other_sits.sort_custom(sit_sorter)

	var rumor_entries: Array[Dictionary] = []
	if quest_log != null:
		for r: Dictionary in quest_log.get_rumors(player_slot):
			rumor_entries.append({
				"entry_kind": "rumor",
				"situation_id": int(r.get("situation_id", 0)),
				"kind": "rumor",
				"state": "heard",
				"tick": int(r.get("tick", 0)),
				"place": int(r.get("settlement_id", settlement_id)),
				"place_name": String(setl_names.get(int(r.get("settlement_id", settlement_id)), setl_name)),
				"days_remaining": 0,
				"clock_stage": "",
				"ladder": "",
				"player_linked": false,
				"text": String(r.get("text", "")),
				"why": [],
			})
	rumor_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("tick", 0)) > int(b.get("tick", 0)))

	deeds_rumors.clear()
	for dr in wl_sits:
		deeds_rumors.append(dr)
	for r in rumor_entries:
		deeds_rumors.append(r)
	for dr in other_sits:
		deeds_rumors.append(dr)

	# Chapter 4: Notable Fates
	var all_notables: Array = chronicle.get_notables(250)
	var notables: Array[Dictionary] = []
	for n in all_notables:
		if not (n is Dictionary):
			continue
		var res := int(n.get("residence", 0))
		if res == settlement_id or String(n.get("role", "")) == "ruler" or notables.size() < 16:
			var traits_arr: PackedInt32Array = n.get("traits", PackedInt32Array())
			notables.append({
				"id": int(n.get("id", 0)),
				"name": String(n.get("name", "Notable")),
				"role": String(n.get("role", "commoner")),
				"age": int(n.get("age", 25)),
				"residence": res,
				"residence_name": String(setl_names.get(res, "Valley")),
				"is_local": res == settlement_id,
				"promoted": bool(n.get("promoted", false)),
				"trait_summary": _format_top_traits(traits_arr),
			})
	notables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var al := 1 if bool(a["is_local"]) else 0
		var bl := 1 if bool(b["is_local"]) else 0
		if al != bl:
			return al > bl
		return int(a["id"]) < int(b["id"])
	)
	if notables.size() > 27:
		notables = notables.slice(0, 27)

	return {
		"settlement_id": settlement_id,
		"settlement_name": setl_name,
		"realm_name": realm_name,
		"ruler_name": ruler_name,
		"realm_policy": realm_policy,
		"population": int(focus_setl.get("population", 0)),
		"tier": int(focus_setl.get("tier", 0)),
		"famine": bool(focus_setl.get("famine", false)),
		"fire": bool(focus_setl.get("fire", false)),
		"ruined": int(focus_setl.get("ruined", 0)),
		"food_security": float(focus_setl.get("food_security", 1.0)),
		"prosperity": float(focus_setl.get("prosperity", 0.5)),
		"unrest": float(focus_setl.get("unrest", 0.0)),
		"tick": int(chronicle.get_tick()),
		"year": int(chronicle.get_year()),
		"date": _ChronicleFormat.format_date_short(String(chronicle.get_date()), int(chronicle.get_tick())),
		"state_hash": String(chronicle.state_hash()),
		"player_slot": player_slot,
		"chapters": {
			"annals": annals,
			"ledger": {
				"goods": goods_rows,
				"caravans": ledger_caravans,
			},
			"deeds_rumors": deeds_rumors,
			"notables": notables,
		},
	}


func open_for_settlement(chronicle: Object, settlement_id: int, player_slot: int = 0, quest_log: _PlayerQuestLog = null) -> void:
	active_slot = player_slot
	_quest_log = quest_log
	book_data = build_book_data(chronicle, settlement_id, player_slot, quest_log)
	if _quest_log != null:
		var bm := _quest_log.get_chronicle_bookmark(player_slot, int(book_data.get("settlement_id", settlement_id)))
		current_chapter = clampi(int(bm.get("chapter", 0)), 0, CHAPTER_KEYS.size() - 1)
		current_page = maxi(0, int(bm.get("page", 0)))
	else:
		current_chapter = 0
		current_page = 0
	current_page = clampi(current_page, 0, maxi(0, get_page_count() - 1))
	if is_inside_tree():
		_ensure_ui()
		_render_ui()


## Multiplayer-ready entry point using `PlayerSlots` (no player singleton).
func open_for_player_slots(
	chronicle: Object,
	settlement_id: int,
	slots: _PlayerSlots,
	player_slot: int = -1,
	quest_log: _PlayerQuestLog = null
) -> void:
	var resolved_slot := player_slot
	if resolved_slot < 0:
		resolved_slot = slots.local if slots != null else 0
	open_for_settlement(chronicle, settlement_id, resolved_slot, quest_log)


func set_chapter(chapter_idx: int, player_slot: int = -1) -> void:
	var slot := active_slot if player_slot < 0 else player_slot
	active_slot = slot
	current_chapter = clampi(chapter_idx, 0, CHAPTER_KEYS.size() - 1)
	current_page = 0
	_save_bookmark(slot)
	if _ui_built:
		_render_ui()


func set_page(page_idx: int, player_slot: int = -1) -> void:
	var slot := active_slot if player_slot < 0 else player_slot
	active_slot = slot
	current_page = clampi(page_idx, 0, maxi(0, get_page_count() - 1))
	_save_bookmark(slot)
	if _ui_built:
		_render_ui()


## Lane b-pad: the shoulder buttons (menu_tab_prev / menu_tab_next) step the chapter ribbons, wrapping.
func step_chapter(delta: int, player_slot: int = -1) -> void:
	set_chapter(posmod(current_chapter + delta, CHAPTER_KEYS.size()), player_slot)


## Lane b-pad: the right stick / Page Up and Page Down (menu_scroll_up / menu_scroll_down) turn a folio.
func step_page(delta: int, player_slot: int = -1) -> void:
	set_page(current_page + delta, player_slot)


## The control that takes keyboard / gamepad focus when the book opens: the open chapter's ribbon.
func focus_target() -> Control:
	if current_chapter >= 0 and current_chapter < _tab_buttons.size():
		return _tab_buttons[current_chapter]
	return null


func next_page(player_slot: int = -1) -> void:
	set_page(current_page + 1, player_slot)


func prev_page(player_slot: int = -1) -> void:
	set_page(current_page - 1, player_slot)


func get_page_count() -> int:
	if book_data.is_empty():
		return 1
	var key := CHAPTER_KEYS[current_chapter]
	if key == "ledger":
		return 1
	var ch_map: Dictionary = book_data.get("chapters", {})
	var items: Array = ch_map.get(key, [])
	var per := int(ITEMS_PER_PAGE.get(key, 5))
	return maxi(1, int(ceil(float(items.size()) / float(per))))


func _save_bookmark(slot: int) -> void:
	if _quest_log != null and not book_data.is_empty():
		_quest_log.set_chronicle_bookmark(slot, int(book_data.get("settlement_id", 0)), current_chapter, current_page)


## The realm line: treasury, tax rate, host, walls of the capital and the decree in force (P5 directives).
static func realm_line(pol: Dictionary) -> String:
	var dec := "no decree"
	if pol.get("directive") is Dictionary:
		var d: Dictionary = pol["directive"]
		dec = "decree: %s by %s, %d days left" % [String(d.get("kind_token", "")).replace("_", " "), String(d.get("issuer_name", "")), int(d.get("days_left", 0))]
	return "Treasury %d | Tax %.1f%% | Host %d | Wars %d | Capital walls %d | %s" % [int(float(pol.get("treasury", 0.0))),
		float(pol.get("tax_rate", 0.0)) * 100.0, int(pol.get("army_troops", 0)), int(pol.get("wars", 0)), int(pol.get("capital_walls", 0)), dec]


## Deterministic plain-text export of the full Chronicle Book (for headless verification & Worldline book diffs).
func export_plain_text() -> String:
	return export_plain_text_from_data(book_data)


static func export_plain_text_from_data(data: Dictionary) -> String:
	if data.is_empty():
		return ""
	var lines: Array[String] = []
	lines.append("=== CHRONICLE OF %s (%s) — %s ===" % [
		String(data["settlement_name"]).to_upper(),
		String(data["realm_name"]),
		String(data["date"]),
	])
	lines.append("Pop %d | FoodSec %.2f | Prosperity %.2f | Unrest %.2f | Ruined %d | Famine=%s" % [
		int(data["population"]),
		float(data["food_security"]),
		float(data["prosperity"]),
		float(data["unrest"]),
		int(data["ruined"]),
		str(data["famine"]),
	])

	if not (data.get("realm_policy", {}) as Dictionary).is_empty():
		lines.append("Realm: %s" % realm_line(data["realm_policy"]))
	var chapters: Dictionary = data.get("chapters", {})
	lines.append("-- I. VALLEY ANNALS --")
	for e in chapters.get("annals", []):
		var tag := "[WORLDLINE] " if bool(e["worldline"]) else ""
		var body := String(e.get("body", e.get("text", "")))
		var tlbl := String(e.get("tag_label", ""))
		var tpref := "[%s] " % tlbl if (not tlbl.is_empty() and String(e.get("tag", "")) != "SITUATION") else ""
		lines.append("  %s %s%s%s" % [String(e["date"]), tag, tpref, body])
		var why_arr: Array = e.get("why", [])
		for wi in range(1, mini(3, why_arr.size())):
			lines.append("    <- %s" % String(why_arr[wi]))

	lines.append("-- II. LOCAL LEDGER (8 GOODS) --")
	var ledger: Dictionary = chapters.get("ledger", {})
	for g in ledger.get("goods", []):
		lines.append("  %-14s price=%.2f (base=%.2f, ratio=%.2fx, %s) stock=%.1f demand=%.1f" % [
			String(g["theme_id"]),
			float(g["price"]),
			float(g["base"]),
			float(g["index_ratio"]),
			String(g["band"]),
			float(g["stock"]),
			float(g["demand"]),
		])

	lines.append("-- III. DEEDS & RUMORS --")
	for dr in chapters.get("deeds_rumors", []):
		if String(dr.get("entry_kind", "")) == "rumor":
			lines.append("  [RUMOR %s] %s" % [String(dr["place_name"]), String(dr.get("text", ""))])
		else:
			var wl_tag := "[WORLDLINE] " if bool(dr["player_linked"]) else ""
			var why_arr: Array = dr.get("why", [])
			var cause := String(why_arr[0]) if not why_arr.is_empty() else ""
			var st_s := String(dr["state"])
			var clk_suffix := " (%dd left)" % int(dr["days_remaining"]) if st_s == "open" else ""
			lines.append("  %s[%s/%s] %s in %s%s — %s" % [
				wl_tag,
				st_s.to_upper(),
				String(dr["ladder"]),
				String(dr["kind"]),
				String(dr["place_name"]),
				clk_suffix,
				cause,
			])

	lines.append("-- IV. NOTABLE FATES --")
	for n in chapters.get("notables", []):
		lines.append("  %s (%s, age %d, %s) — %s" % [
			String(n["name"]),
			String(n["role"]),
			int(n["age"]),
			String(n["residence_name"]),
			String(n["trait_summary"]),
		])
	return "\n".join(lines)


# ------------------------------------------------------------------ Parchment UI
func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	var leather := PanelContainer.new()
	leather.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: fills its own control, which sits inside the centred ChronicleBookModal window
	var sb_leather := StyleBoxFlat.new()
	sb_leather.bg_color = Color("#3b2314")
	sb_leather.border_color = Color("#8f6b3a")
	sb_leather.set_border_width_all(3)
	sb_leather.set_corner_radius_all(8)
	sb_leather.set_content_margin_all(12)
	leather.add_theme_stylebox_override(&"panel", sb_leather)
	add_child(leather)

	var parchment := PanelContainer.new()
	parchment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parchment.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb_paper := StyleBoxFlat.new()
	sb_paper.bg_color = Color("#f3e6c8")
	sb_paper.border_color = Color("#bfa475")
	sb_paper.set_border_width_all(2)
	sb_paper.set_corner_radius_all(4)
	sb_paper.set_content_margin_all(16)
	parchment.add_theme_stylebox_override(&"panel", sb_paper)
	leather.add_child(parchment)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override(&"separation", 8)
	parchment.add_child(vbox)

	# Header
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override(&"separation", 10)
	vbox.add_child(hdr_row)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override(&"separation", 2)
	hdr_row.add_child(title_col)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override(&"font_size", 22)
	_title_label.add_theme_color_override(&"font_color", Color("#2a190d"))
	title_col.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.add_theme_font_size_override(&"font_size", 13)
	_subtitle_label.add_theme_color_override(&"font_color", Color("#644a32"))
	title_col.add_child(_subtitle_label)

	_slot_label = Label.new()
	_slot_label.add_theme_font_size_override(&"font_size", 12)
	_slot_label.add_theme_color_override(&"font_color", Color("#7c3424"))
	hdr_row.add_child(_slot_label)

	# Chapter ribbon tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override(&"separation", 6)
	vbox.add_child(tab_row)
	_tab_buttons.clear()
	for ci in CHAPTER_TITLES.size():
		var btn := Button.new()
		btn.text = CHAPTER_TITLES[ci]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override(&"font_size", 13)
		btn.pressed.connect(set_chapter.bind(ci))
		tab_row.add_child(btn)
		_tab_buttons.append(btn)

	var rule := ColorRect.new()
	rule.color = Color("#b39362")
	rule.custom_minimum_size = Vector2(0, 2)
	vbox.add_child(rule)

	# Content area
	_body_box = VBoxContainer.new()
	_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_box.add_theme_constant_override(&"separation", 7)
	_body_box.clip_contents = true
	vbox.add_child(_body_box)

	# Footer / Pagination
	var foot_rule := ColorRect.new()
	foot_rule.color = Color("#c8ad7d")
	foot_rule.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(foot_rule)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 10)
	vbox.add_child(foot)

	_prev_btn = Button.new()
	_prev_btn.text = "< Prev Page"
	_prev_btn.add_theme_font_size_override(&"font_size", 12)
	_style_parchment_button(_prev_btn)
	_prev_btn.pressed.connect(prev_page)
	foot.add_child(_prev_btn)

	_page_label = Label.new()
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.add_theme_font_size_override(&"font_size", 13)
	_page_label.add_theme_color_override(&"font_color", Color("#4e3822"))
	foot.add_child(_page_label)

	_next_btn = Button.new()
	_next_btn.text = "Next Page >"
	_next_btn.add_theme_font_size_override(&"font_size", 12)
	_style_parchment_button(_next_btn)
	_next_btn.pressed.connect(next_page)
	foot.add_child(_next_btn)


func _render_ui() -> void:
	if not _ui_built or book_data.is_empty():
		return
	var sname := String(book_data.get("settlement_name", "Valley"))
	var rname := String(book_data.get("realm_name", ""))
	_title_label.text = "CHRONICLE OF %s — INN LEDGER" % sname.to_upper()
	var famine_flag := "  |  [FAMINE ALERT]" if bool(book_data.get("famine", false)) else ""
	_subtitle_label.text = "%s  |  %s  |  Pop %d  |  FoodSec %.0f%%  |  Unrest %.0f%%%s" % [
		rname,
		String(book_data.get("date", "")),
		int(book_data.get("population", 0)),
		float(book_data.get("food_security", 1.0)) * 100.0,
		float(book_data.get("unrest", 0.0)) * 100.0,
		famine_flag,
	]
	if not (book_data.get("realm_policy", {}) as Dictionary).is_empty():
		_subtitle_label.text += "\n" + realm_line(book_data["realm_policy"])
	# Player-facing page: no slot numbers (developer detail stays on the dev console).
	_slot_label.text = ""
	_slot_label.visible = false

	for ci in _tab_buttons.size():
		var b: Button = _tab_buttons[ci]
		var active := (ci == current_chapter)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#7d271c") if active else Color("#dcc9a2")
		sb.border_color = Color("#541911") if active else Color("#b69b6c")
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		sb.set_content_margin_all(5)
		b.add_theme_stylebox_override(&"normal", sb)
		b.add_theme_stylebox_override(&"hover", sb)
		b.add_theme_color_override(&"font_color", Color("#fdf5e2") if active else Color("#3c2716"))

	for child in _body_box.get_children():
		child.queue_free()

	var key := CHAPTER_KEYS[current_chapter]
	var chapters: Dictionary = book_data.get("chapters", {})
	match key:
		"annals":
			_render_annals(chapters.get("annals", []))
		"ledger":
			_render_ledger(chapters.get("ledger", {}))
		"deeds_rumors":
			_render_deeds_rumors(chapters.get("deeds_rumors", []))
		"notables":
			_render_notables(chapters.get("notables", []))

	var total_pages := get_page_count()
	_page_label.text = "%s  —  Folio %d of %d" % [CHAPTER_TITLES[current_chapter], current_page + 1, total_pages]
	_prev_btn.disabled = (current_page <= 0)
	_next_btn.disabled = (current_page >= total_pages - 1)


func _render_annals(items: Array) -> void:
	var per := int(ITEMS_PER_PAGE["annals"])
	var start := current_page * per
	var end := mini(items.size(), start + per)
	if items.is_empty():
		_body_box.add_child(_ink_label("No recorded annals yet for this settlement.", 14, Color("#6b5239")))
		return
	for i in range(start, end):
		var e: Dictionary = items[i]
		var is_wl := bool(e.get("worldline", false))
		var card := _parchment_card(Color("#f8edd2") if not is_wl else Color("#fbf0cb"), Color("#b86b1a") if is_wl else Color("#cfb78b"))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override(&"separation", 2)
		card.add_child(vb)

		var top := HBoxContainer.new()
		top.add_theme_constant_override(&"separation", 7)
		vb.add_child(top)
		top.add_child(_ink_label(String(e.get("date", "")), 12, Color("#735334")))
		var tlbl := String(e.get("tag_label", ""))
		if not tlbl.is_empty():
			var ev_tag := String(e.get("tag", ""))
			var tbg := Color("#5c3d22") if ev_tag in ["DEED", "CLEARED", "RECONCILE"] else (Color("#7f2a1f") if ev_tag in ["BURNED", "FAMINE", "WAR", "RAID", "FIRE"] else Color("#6e5b43"))
			top.add_child(_pill_badge(tlbl.to_upper(), tbg, Color("#fff7e8")))
		if is_wl:
			top.add_child(_pill_badge("WORLDLINE DEED", Color("#8c2318"), Color("#fff4dc")))
		var place_nm := String(e.get("place_name", ""))
		if not place_nm.is_empty():
			top.add_child(_ink_label("• " + place_nm, 12, Color("#6e563d")))

		var body_txt := String(e.get("body", e.get("text", "")))
		vb.add_child(_ink_label(body_txt, 14, Color("#24150a"), true))
		var why_arr: Array = e.get("why", [])
		for wi in range(1, mini(3, why_arr.size())):
			vb.add_child(_ink_label("   Because: " + _ChronicleFormat.format_why_prose(String(why_arr[wi])), 12, Color("#6b4c2e"), true))
		_body_box.add_child(card)


func _render_ledger(ledger: Dictionary) -> void:
	var goods: Array = ledger.get("goods", [])
	var tbl := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#eadab6")
	sb.border_color = Color("#bda172")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(10)
	tbl.add_theme_stylebox_override(&"panel", sb)
	_body_box.add_child(tbl)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 6)
	tbl.add_child(grid)

	for h: String in ["Good", "Base", "Live Price", "Ratio", "Band", "Stock / Demand"]:
		var hl := _ink_label(h, 13, Color("#4c2e16"))
		grid.add_child(hl)

	for g in goods:
		var band := String(g.get("band", "fair"))
		var band_col := _band_color(band)
		grid.add_child(_ink_label(String(g.get("label", g.get("theme_id", ""))), 13, Color("#26170c")))
		grid.add_child(_ink_label("%.2f" % float(g.get("base", 1.0)), 13, Color("#5c442c")))
		grid.add_child(_ink_label("%.2f" % float(g.get("price", 1.0)), 13, band_col))
		grid.add_child(_ink_label("%.2fx" % float(g.get("index_ratio", 1.0)), 13, band_col))
		grid.add_child(_pill_badge(band.to_upper(), band_col, Color("#fff8ea")))
		grid.add_child(_ink_label("%s / %s" % [
			_ChronicleFormat.format_int_commas(int(round(float(g.get("stock", 0.0))))),
			_ChronicleFormat.format_int_commas(int(round(float(g.get("demand", 0.0))))),
		], 12, Color("#4b3826")))

	_body_box.add_child(_ink_label("Active Valley Caravans", 15, Color("#3a2210")))
	var caravans: Array = ledger.get("caravans", [])
	if caravans.is_empty():
		_body_box.add_child(_ink_label("No caravans currently listed on local roads.", 13, Color("#6b5239")))
	else:
		for ci in mini(4, caravans.size()):
			var c: Dictionary = caravans[ci]
			var card := _parchment_card(Color("#f7ebd0"), Color("#cbb284"))
			@warning_ignore("integer_division")
			var pct_progress := int(c["progress"]) / 10
			var txt := "Caravan  |  %s → %s  |  Status: %s  |  Progress: %d%%  |  Guards: %d (str %.1f)" % [
				String(c["origin_name"]),
				String(c["dest_name"]),
				String(c["status"]).to_upper(),
				pct_progress,
				int(c["troops"]),
				float(c["guard_strength"]),
			]
			if String(c.get("eta", "")) != "":
				txt += "  |  %s" % _ChronicleFormat.capitalize_first(String(c["eta"]))
			card.add_child(_ink_label(txt, 13, Color("#2b1b0e"), true))
			_body_box.add_child(card)


func _render_deeds_rumors(items: Array) -> void:
	var per := int(ITEMS_PER_PAGE["deeds_rumors"])
	var start := current_page * per
	var end := mini(items.size(), start + per)
	if items.is_empty():
		_body_box.add_child(_ink_label("Quiet times in the valley; no recorded deeds or situations.", 14, Color("#6b5239")))
		return
	for i in range(start, end):
		var dr: Dictionary = items[i]
		var is_wl := bool(dr.get("player_linked", false))
		var st := String(dr.get("state", ""))
		var bg := Color("#fcf0cb") if is_wl else Color("#f8edd2")
		var bdr := Color("#9c2d1e") if is_wl else (Color("#7e6d55") if st == "moot" else Color("#cbb284"))
		var card := _parchment_card(bg, bdr)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override(&"separation", 3)
		card.add_child(vb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		vb.add_child(row)
		if is_wl:
			row.add_child(_pill_badge("WORLDLINE", Color("#8c2318"), Color("#fff4dc")))
		var st_col := Color("#236636") if st == "resolved" else (Color("#695b49") if st == "moot" else (Color("#9b391a") if st == "open" else Color("#5e4835")))
		row.add_child(_pill_badge(st.to_upper(), st_col, Color("#fff8ea")))
		row.add_child(_ink_label("%s — %s" % [String(dr.get("kind", "")).replace("_", " ").capitalize(), String(dr.get("place_name", ""))], 14, Color("#25160a")))

		if String(dr.get("entry_kind", "")) == "rumor":
			vb.add_child(_ink_label("\"%s\"" % String(dr.get("text", "")), 13, Color("#493420"), true))
		else:
			var why_arr: Array = dr.get("why", [])
			if not why_arr.is_empty():
				vb.add_child(_ink_label(String(why_arr[0]), 13, Color("#362415"), true))
				if why_arr.size() >= 2:
					vb.add_child(_ink_label("   ↳ " + String(why_arr[1]), 12, Color("#6a4c30"), true))
		_body_box.add_child(card)


func _render_notables(items: Array) -> void:
	var per := int(ITEMS_PER_PAGE["notables"])
	var start := current_page * per
	var end := mini(items.size(), start + per)
	for i in range(start, end):
		var n: Dictionary = items[i]
		var card := _parchment_card(Color("#f8edd2"), Color("#cbb284"))
		var txt := "%s  —  %s of %s (Age %d)  |  Temperament: %s" % [
			String(n["name"]),
			String(n["role"]).capitalize(),
			String(n["residence_name"]),
			int(n["age"]),
			String(n["trait_summary"]),
		]
		card.add_child(_ink_label(txt, 13, Color("#2a190d"), true))
		_body_box.add_child(card)


static func _decorate_event(ev: Dictionary, view: Object, setl_names: Dictionary, is_wl: bool) -> Dictionary:
	var eid := int(ev.get("id", 0))
	var place := int(ev.get("place", 0))
	var ev_tick := int(ev.get("tick", -1))
	var raw_text := String(ev.get("text", "")).strip_edges()
	var parsed := _ChronicleFormat.parse_event_line(raw_text, ev_tick)
	return {
		"id": eid,
		"tick": ev_tick,
		"date": _ChronicleFormat.format_date_short(String(ev.get("date", "")), ev_tick),
		"tag": String(parsed["tag"]),
		"tag_label": String(parsed["tag_label"]),
		"body": String(parsed["body"]),
		"text": String(parsed["body"]),
		"prose": _ChronicleFormat.prose(String(parsed["tag"]), String(parsed["body"])),
		"importance": float(ev.get("importance", 0.0)),
		"place": place,
		"place_name": String(setl_names.get(place, "")),
		"worldline": is_wl,
		"why": _formatted_why_array(view.why(eid)),
	}


static func _style_parchment_button(btn: Button) -> void:
	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = Color("#dcc9a2")
	sb_norm.border_color = Color("#8f6f42")
	sb_norm.set_border_width_all(1)
	sb_norm.set_corner_radius_all(4)
	sb_norm.content_margin_left = 10
	sb_norm.content_margin_right = 10
	sb_norm.content_margin_top = 4
	sb_norm.content_margin_bottom = 4

	var sb_hover := sb_norm.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color("#e8d8b6")
	sb_hover.border_color = Color("#7d271c")

	var sb_press := sb_norm.duplicate() as StyleBoxFlat
	sb_press.bg_color = Color("#ccb384")
	sb_press.border_color = Color("#541911")

	var sb_dis := sb_norm.duplicate() as StyleBoxFlat
	sb_dis.bg_color = Color("#eadec0")
	sb_dis.border_color = Color("#bfa882")

	btn.add_theme_stylebox_override(&"normal", sb_norm)
	btn.add_theme_stylebox_override(&"hover", sb_hover)
	btn.add_theme_stylebox_override(&"pressed", sb_press)
	btn.add_theme_stylebox_override(&"disabled", sb_dis)
	btn.add_theme_color_override(&"font_color", Color("#2a190d"))
	btn.add_theme_color_override(&"font_hover_color", Color("#2a190d"))
	btn.add_theme_color_override(&"font_pressed_color", Color("#2a190d"))
	btn.add_theme_color_override(&"font_disabled_color", Color("#6b553b"))


static func _formatted_why_array(arr: Variant) -> Array[String]:
	var out: Array[String] = []
	if arr is Array:
		for x in arr:
			out.append(_ChronicleFormat.format_why_prose(String(x)))
	return out


static func _format_top_traits(traits: PackedInt32Array) -> String:
	var pairs: Array[Dictionary] = []
	for i in mini(traits.size(), TRAIT_POS.size()):
		var v := int(traits[i])
		pairs.append({
			"abs": absi(v),
			"label": "%s (%+d)" % [TRAIT_POS[i] if v >= 0 else TRAIT_NEG[i], v],
		})
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["abs"]) > int(b["abs"]))
	var out: Array[String] = []
	for i in mini(3, pairs.size()):
		out.append(String(pairs[i]["label"]))
	return ", ".join(out) if not out.is_empty() else "Balanced"


static func _band_color(band: String) -> Color:
	match band:
		"scarce": return Color("#9b1c1c")
		"dear": return Color("#b45309")
		"fair": return Color("#4b3c25")
		"cheap": return Color("#1f6b47")
		"glut": return Color("#24527a")
		_: return Color("#3a2a1a")


static func _parchment_card(bg: Color, bdr: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bdr
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override(&"panel", sb)
	return p


static func _pill_badge(txt: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override(&"panel", sb)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", 12)
	l.add_theme_color_override(&"font_color", fg)
	p.add_child(l)
	return p


static func _ink_label(txt: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func _to_str_array(arr: Variant) -> Array[String]:
	var out: Array[String] = []
	if arr is Array:
		for x in arr:
			out.append(String(x).strip_edges())
	return out
