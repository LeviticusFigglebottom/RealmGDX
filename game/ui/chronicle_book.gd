class_name ChronicleBook
extends Control
## In-Inn Chronicle Book Reader (Step 2b integrated from M4 "The Living Valley").
## - Reads live Chronicle state strictly via `chronicle.view()` (ChronicleView) and read-only getters.
## - Five chapters: Valley Annals, Local Ledger, Deeds & Rumors, Notable Fates, and the rules the journey was begun with
##   (JourneyRules, made from the schema; what the player changed comes first).
## - Per-slot bookmarking via `PlayerQuestLog` keyed by `player_slot: int` / `PlayerSlots` (zero player singletons!).
## - Parchment-styled Godot UI Control + deterministic plain-text export for headless verification.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _PlayerQuestLog = preload("res://quests/player_quest_log.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _PlayerSlots = preload("res://core/commands/player_slots.gd")
const _Art = preload("res://ui/kit/ui_art.gd")
const _Hub = preload("res://ui/screens/hub_page.gd")
const _WordRow = preload("res://ui/kit/word_row.gd")
const _Words = preload("res://ui/kit/player_words.gd")
const _ScreenWords = preload("res://ui/kit/screen_words.gd")

const CHAPTER_KEYS: Array[String] = ["annals", "ledger", "deeds_rumors", "notables", "rules"]
const CHAPTER_TITLES: Array[String] = [
	"book.i_valley_annals",
	"book.ii_local_ledger",
	"book.iii_deeds_rumors",
	"book.iv_notable_fates",
	"book.v_the_rules_you_began_with",
]

const TRAIT_POS: Array[String] = ["book.bold", "book.kind", "book.honest", "book.greedy", "book.pious", "book.ambitious", "book.loyal", "book.hot"]
const TRAIT_NEG: Array[String] = ["book.timid", "book.cruel", "book.deceitful", "book.generous", "book.profane", "book.content", "book.fickle", "book.calm"]

const GOOD_LABELS := {
	"grain": "book.grain",
	"meat_fish": "book.meat_fish",
	"timber": "book.timber",
	"stone": "book.stone",
	"iron": "book.iron",
	"tools_weapons": "book.tools_arms",
	"cloth": "book.cloth",
	"luxury": "book.luxury",
}

const ITEMS_PER_PAGE := {
	"annals": 5,
	"ledger": 8,
	"deeds_rumors": 5,
	"notables": 7,
	"rules": 9,
}

var book_data: Dictionary = {}
var current_chapter: int = 0
var current_page: int = 0
var active_slot: int = 0
var _quest_log: _PlayerQuestLog = null
## (book_data, player_slot) -> Array: whose hands the open book is told in (ChroniclerShelf.hands_for bound to a session):
## the town's own chronicler first, then the books of the same years this reader owns. Unset or [] = the plain voice.
var hands_source := Callable()
var hands: Array = []
var hand := 0                      # which of `hands` lies open
var asking_why := false            # the plain record of the open hand's matters, with their causes (what the rolls hold)

var _ui_built := false
var _title_label: Label
var _subtitle_label: Label
var _tab_buttons: Array[Button] = []
var _body_box: VBoxContainer
var _leaf: PanelContainer
var _leaf_scroll: ScrollContainer
var _page_scroll: ScrollContainer
var _page_label: Label
var _prev_btn: Button
var _next_btn: Button
var _slot_label: Label
var _hand_row: HBoxContainer
var _hand_label: Label
var _why_btn: Button
var _other_btn: Button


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
			setl_names[sid] = _ChronicleFormat.tell_twin(String(s.get("name", ScreenWords.w("book.settlement"))))
			if sid == settlement_id:
				focus_setl = s
	if focus_setl.is_empty() and not setls.is_empty():
		focus_setl = setls[0]
		settlement_id = int(focus_setl["id"])

	var setl_name := String(focus_setl.get("name", ScreenWords.w("book.valley")))
	var realms: Array = chronicle.get_realms()
	var owner_id := int(focus_setl.get("owner", 0))
	var realm_name := ScreenWords.w("book.independent")
	var ruler_name := ""
	for r in realms:
		if r is Dictionary and int(r.get("id", 0)) == owner_id:
			realm_name = _ChronicleFormat.capitalize_first(String(r.get("name", ScreenWords.w("book.realm"))))
			ruler_name = String(r.get("leader_name", ""))
			break
	# P5/P3: the realm's treasury, tax rate, host and decree in force (Chronicle get_realm_policy).
	var realm_policy: Dictionary = chronicle.call(&"get_realm_policy", owner_id) if owner_id != 0 and chronicle.has_method(&"get_realm_policy") else {}

	# Chapter 1: Valley Annals (local events + valley-wide worldline deeds + major valley events, deduplicated)
	var all_events: Array = chronicle.events_since(0, 0.0, false)
	var local_annals: Array[Dictionary] = []
	var old_deeds: Array[Dictionary] = []
	var wl_valley_annals: Array[Dictionary] = []
	var valley_annals: Array[Dictionary] = []
	var resolved_threat_ticks := {}

	# Pre-index resolved/moot threat ticks so standalone intermediate CLEARED glue isn't duplicated next to it.
	for ev_v in all_events:
		if ev_v is Dictionary:
			var t_raw := String(ev_v.get("text", ""))
			if t_raw.begins_with("SITUATION threat resolved ") or t_raw.begins_with("SITUATION threat moot "):
				resolved_threat_ticks["%d|%d" % [int(ev_v.get("place", 0)), int(ev_v.get("tick", 0))]] = true

	# Newest first. The cheap questions come first (which list, is there room), so that a history of 300 years asks the
	# Chronicle for causes only where an entry can still go in (order G025: the page's build time).
	for idx in range(all_events.size() - 1, -1, -1):
		var ev: Dictionary = all_events[idx]
		var place := int(ev.get("place", 0))
		var imp := float(ev.get("importance", 0.0))
		var txt := String(ev.get("text", ""))
		var is_deed_ev := txt.begins_with("DEED ")
		var here := place == settlement_id
		var wl_room := not here and wl_valley_annals.size() < 10 and (is_deed_ev or imp >= 0.30)
		var valley_room := not here and imp >= 0.45 and valley_annals.size() < 18
		if not (wl_room or valley_room or (here and (local_annals.size() < 20 or (is_deed_ev and old_deeds.size() < 8)))):
			continue
		if not _is_annal(ev, resolved_threat_ticks):
			continue
		var is_wl: bool = bool(view.worldline(int(ev.get("id", 0))))
		if not here and not (is_wl and (is_deed_ev or imp >= 0.30)) and not valley_room:
			continue
		# Deduplicate repeated identical-month non-worldline situation bursts (e.g. 8x shortage opens/failed in one month).
		if not is_wl and _told_later_that_month(all_events, idx, resolved_threat_ticks):
			continue

		if here:
			if local_annals.size() < 20:
				local_annals.append(_decorate_event(ev, view, setl_names, is_wl))
			elif is_deed_ev and old_deeds.size() < 8:      # cloud PR: a player's deed stays in the town's annals for good
				old_deeds.append(_decorate_event(ev, view, setl_names, is_wl))
		elif is_wl and (is_deed_ev or imp >= 0.30):
			if wl_room:
				wl_valley_annals.append(_decorate_event(ev, view, setl_names, is_wl))
		else:
			valley_annals.append(_decorate_event(ev, view, setl_names, is_wl))
	var annals: Array[Dictionary] = []
	for e in local_annals:
		annals.append(e)
	for e in old_deeds:
		annals.append(e)
	for e in wl_valley_annals:
		if annals.size() >= 30:
			break
		annals.append(e)
	for e in valley_annals:
		if annals.size() >= 30:
			break
		annals.append(e)

	# What the land itself still tells of (a stone, a field: ValleyMemory sets it on the Chronicle) stands in the book whatever its age.
	for kv: Variant in chronicle.get_meta(&"kept_events", []):
		var ki := int((kv as Array)[0])
		if ki < 0 or ki >= all_events.size():
			continue
		var kept_ev: Dictionary = all_events[ki]
		var row_k := {}
		for e in annals:
			if int(e["id"]) == int(kept_ev.get("id", -1)):
				row_k = e
		if row_k.is_empty():
			row_k = _decorate_event(kept_ev, view, setl_names, bool(view.worldline(int(kept_ev.get("id", 0)))))
			annals.append(row_k)
		row_k["kept"] = String((kv as Array)[1])
		row_k["index"] = ki

	# Chapter 2: Local Ledger (8-good live prices, supply/famine indicators, active caravans)
	var price_board: Dictionary = view.prices(settlement_id)
	var goods_rows: Array[Dictionary] = []
	for g in price_board.get("goods", []):
		if g is Dictionary:
			var tid := String(g.get("theme_id", g.get("core_token", "good")))
			goods_rows.append({
				"index": int(g.get("index", 0)),
				"theme_id": tid,
				"label": ScreenWords.w(GOOD_LABELS.get(tid, tid.capitalize())),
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
			"origin_name": String(setl_names.get(int(c.get("origin", 0)), ScreenWords.w("book.road"))),
			"destination": int(c.get("destination", 0)),
			"dest_name": String(setl_names.get(int(c.get("destination", 0)), ScreenWords.w("book.home"))),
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
				"place_name": String(setl_names.get(int(s.get("place", 0)), ScreenWords.w("book.valley"))),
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
				"name": String(n.get("name", ScreenWords.w("book.notable"))),
				"role": String(n.get("role", "commoner")),
				"age": int(n.get("age", 25)),
				"residence": res,
				"residence_name": String(setl_names.get(res, ScreenWords.w("book.valley"))),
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


## An event the annals may tell: no arrival, no secret plot (lane M: EF_SECRET), and not the bare CLEARED line that
## stands beside a threat resolved at the same tick.
static func _is_annal(ev: Dictionary, resolved_threat_ticks: Dictionary) -> bool:
	var txt := String(ev.get("text", ""))
	if txt.begins_with("PLAYER ") or bool(ev.get("secret", false)):
		return false
	return not (txt.begins_with("CLEARED ") and resolved_threat_ticks.has("%d|%d" % [int(ev.get("place", 0)), int(ev.get("tick", 0))]))


## True when the same line stands later in the same month for the same place (that one is told instead).
static func _told_later_that_month(all_events: Array, idx: int, resolved_threat_ticks: Dictionary) -> bool:
	var ev: Dictionary = all_events[idx]
	@warning_ignore("integer_division")
	var month := int(ev.get("tick", 0)) / _ChronicleFormat.TICKS_PER_MONTH
	var txt := _ChronicleFormat.collapse_spaces(String(ev.get("text", "")))
	for j in range(idx + 1, all_events.size()):
		var other: Dictionary = all_events[j]
		@warning_ignore("integer_division")
		if int(other.get("tick", 0)) / _ChronicleFormat.TICKS_PER_MONTH != month:
			return false
		if int(other.get("place", 0)) == int(ev.get("place", 0)) and _ChronicleFormat.collapse_spaces(String(other.get("text", ""))) == txt and _is_annal(other, resolved_threat_ticks):
			return true
	return false


## `rules`: JourneyRules.of_session, for the last chapter (empty where no journey's rules are known).
func open_for_settlement(chronicle: Object, settlement_id: int, player_slot: int = 0, quest_log: _PlayerQuestLog = null, rules: Array[Dictionary] = []) -> void:
	active_slot = player_slot
	_quest_log = quest_log
	book_data = build_book_data(chronicle, settlement_id, player_slot, quest_log)
	(book_data["chapters"] as Dictionary)["rules"] = rules
	hands = hands_source.call(book_data, player_slot) if hands_source.is_valid() else []
	hand = 0
	asking_why = false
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


## Turns to the leaf of the annals on which a kept event stands (its index in the Chronicle's log). False when it is not in the book.
## It is the plain record that opens ("what the rolls hold"): there the event stands in the words he has just read. A writer puts
## the matters in an order of their own and passes some over, so a leaf counted in the record is another leaf in their telling.
func show_event(index: int) -> bool:
	var annals: Array = (book_data.get("chapters", {}) as Dictionary).get("annals", [])
	for i in annals.size():
		if int((annals[i] as Dictionary).get("index", -1)) == index:
			hand = 0
			asking_why = not hands.is_empty()
			set_chapter(0)
			set_page(int(float(i) / float(ITEMS_PER_PAGE["annals"])))
			return true
	return false


## Lane b-pad: the shoulder buttons (menu_tab_prev / menu_tab_next) step the chapter ribbons, wrapping.
func step_chapter(delta: int, player_slot: int = -1) -> void:
	var to := posmod(current_chapter + delta, CHAPTER_KEYS.size())
	while not _has_chapter(to):
		to = posmod(to + (1 if delta >= 0 else -1), CHAPTER_KEYS.size())
	set_chapter(to, player_slot)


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
	var items := chapter_items(key)
	var per := int(ITEMS_PER_PAGE.get(key, 5))
	return maxi(1, int(ceil(float(items.size()) / float(per))))


## The open hand ({} = the plain voice).
func open_hand() -> Dictionary:
	return hands[hand] if hand >= 0 and hand < hands.size() else {}


## A bought book tells the annals and the people; stores, roads and matters stand only in the town's own.
func _has_chapter(ci: int) -> bool:
	return String(open_hand().get("id", "home")) == "home" or CHAPTER_KEYS[ci] in ["annals", "notables"]


## What stands in a chapter as the page now reads: the plain record (no hand, or while asking why), or the open hand's.
func chapter_items(key: String) -> Array:
	var plain: Array = (book_data.get("chapters", {}) as Dictionary).get(key, [])
	var h := open_hand()
	if h.is_empty():
		return plain
	match key:
		"annals":
			if not asking_why:
				return (h["rows"] as Array).filter(func(e: Dictionary) -> bool: return not bool(e["omitted"]))
			if String(h["id"]) == "home":
				return plain
			var by_time: Array = (h["rows"] as Array).duplicate()
			by_time.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return int(a["tick"]) > int(b["tick"]) if int(a["tick"]) != int(b["tick"]) else int(a["id"]) > int(b["id"]))
			return by_time
		"notables":
			return plain if asking_why and String(h["id"]) == "home" else h["people"]
	return plain


## Turns between the writer's words and the plain record, or to another hand, and keeps the matter on the open leaf open.
func set_reading(p_hand: int, p_why: bool) -> void:
	var key := CHAPTER_KEYS[current_chapter]
	var per := int(ITEMS_PER_PAGE.get(key, 5))
	var before := chapter_items(key)
	var at := current_page * per
	var eid := int((before[at] as Dictionary).get("id", 0)) if key == "annals" and at < before.size() else 0
	hand = posmod(p_hand, maxi(1, hands.size()))
	asking_why = p_why and not hands.is_empty()
	if not _has_chapter(current_chapter):
		current_chapter = 0
		current_page = 0
	elif eid != 0:
		var now := chapter_items("annals")
		for i in now.size():
			if int((now[i] as Dictionary).get("id", 0)) == eid:
				@warning_ignore("integer_division")
				current_page = i / per
	current_page = clampi(current_page, 0, maxi(0, get_page_count() - 1))
	if _ui_built:
		_render_ui()


func toggle_why() -> void:
	set_reading(hand, not asking_why)


func next_hand() -> void:
	set_reading(hand + 1, false)


func _save_bookmark(slot: int) -> void:
	if _quest_log != null and not book_data.is_empty() and hand == 0:
		_quest_log.set_chronicle_bookmark(slot, int(book_data.get("settlement_id", 0)), current_chapter, current_page)


## The realm line: treasury, tax rate, host, walls of the capital and the decree in force (P5 directives).
static func realm_line(pol: Dictionary) -> String:
	var dec := ScreenWords.w("book.no_decree")
	if pol.get("directive") is Dictionary:
		var d: Dictionary = pol["directive"]
		dec = ScreenWords.w("book.decree_by_days_left", {"kind_token": String(d.get("kind_token", "")).replace("_", " "), "issuer_name": String(d.get("issuer_name", "")), "days_left": int(d.get("days_left", 0))})
	return ScreenWords.w("book.treasury_tax_host_wars_capital", {"treasury": int(float(pol.get("treasury", 0.0))), "tax_rate": "%.1f" % [float(pol.get("tax_rate", 0.0)) * 100.0], "army_troops": int(pol.get("army_troops", 0)), "wars": int(pol.get("wars", 0)), "capital_walls": int(pol.get("capital_walls", 0)), "dec": dec})


## The same line as a clerk would put it to a reader.
static func realm_words(pol: Dictionary) -> String:
	var out := PackedStringArray([ScreenWords.w("book.the_treasury_holds", {"treasury": _ChronicleFormat.format_int_commas(int(float(pol.get("treasury", 0.0))))}),
		ScreenWords.w("book.taxes_at_in_the_hundred", {"tax_rate": "%.0f" % [(float(pol.get("tax_rate", 0.0)) * 100.0)]})])
	var host := int(pol.get("army_troops", 0))
	var wars := int(pol.get("wars", 0))
	out.append(ScreenWords.w("book.no_host_in_the_field") if host <= 0 else ScreenWords.w("book.under_arms", {"chronicleformat": _ChronicleFormat.format_int_commas(host)}))
	out.append(ScreenWords.w("book.at_peace") if wars <= 0 else (ScreenWords.w("book.at_war") if wars == 1 else ScreenWords.w("book.at_war_on_fronts", {"wars": wars})))
	if pol.get("directive") is Dictionary:
		var d: Dictionary = pol["directive"]
		out.append(ScreenWords.w("book.has_decreed", {"issuer_name": String(d.get("issuer_name", ScreenWords.w("book.the_ruler"))), "kind_token": String(d.get("kind_token", "")).replace("_", " ")}))
	return " · ".join(out)


## Deterministic plain-text export of the full Chronicle Book (for headless verification & Worldline book diffs).
func export_plain_text() -> String:
	return export_plain_text_from_data(book_data)


static func export_plain_text_from_data(data: Dictionary) -> String:
	if data.is_empty():
		return ""
	var lines: Array[String] = []
	lines.append(ScreenWords.w("book.chronicle_of", {"settlement_name": String(data["settlement_name"]).to_upper(), "realm_name": String(data["realm_name"]), "date": String(data["date"])}))
	lines.append(ScreenWords.w("book.pop_foodsec_prosperity_unrest", {"population": int(data["population"]), "food_security": "%.2f" % [float(data["food_security"])], "prosperity": "%.2f" % [float(data["prosperity"])], "unrest": "%.2f" % [float(data["unrest"])], "ruined": int(data["ruined"]), "famine": str(data["famine"])}))

	if not (data.get("realm_policy", {}) as Dictionary).is_empty():
		lines.append(ScreenWords.w("book.realm_2", {"realm_policy": realm_line(data["realm_policy"])}))
	var chapters: Dictionary = data.get("chapters", {})
	lines.append(ScreenWords.w("book.i_valley_annals_2"))
	for e in chapters.get("annals", []):
		var tag := ScreenWords.w("book.worldline") if bool(e["worldline"]) else ""
		var body := String(e.get("body", e.get("text", "")))
		var tlbl := String(e.get("tag_label", ""))
		var tpref := "[%s] " % tlbl if (not tlbl.is_empty() and String(e.get("tag", "")) != "SITUATION") else ""
		lines.append("  %s %s%s%s" % [String(e["date"]), tag, tpref, body])
		var why_arr: Array = e.get("why", [])
		for wi in range(1, mini(3, why_arr.size())):
			lines.append("    <- %s" % String(why_arr[wi]))

	lines.append(ScreenWords.w("book.ii_local_ledger_8_goods"))
	var ledger: Dictionary = chapters.get("ledger", {})
	for g in ledger.get("goods", []):
		lines.append(ScreenWords.w("book.price_base_ratio_x_stock_demand", {"theme_id": "%-14s" % [String(g["theme_id"])], "price": "%.2f" % [float(g["price"])], "base": "%.2f" % [float(g["base"])], "index_ratio": "%.2f" % [float(g["index_ratio"])], "band": String(g["band"]), "stock": "%.1f" % [float(g["stock"])], "demand": "%.1f" % [float(g["demand"])]}))

	lines.append(ScreenWords.w("book.iii_deeds_rumors_2"))
	for dr in chapters.get("deeds_rumors", []):
		if String(dr.get("entry_kind", "")) == "rumor":
			lines.append(ScreenWords.w("book.rumor", {"place_name": String(dr["place_name"]), "text": String(dr.get("text", ""))}))
		else:
			var wl_tag := ScreenWords.w("book.worldline") if bool(dr["player_linked"]) else ""
			var why_arr: Array = dr.get("why", [])
			var cause := String(why_arr[0]) if not why_arr.is_empty() else ""
			var st_s := String(dr["state"])
			var clk_suffix := ScreenWords.w("book.d_left", {"days_remaining": int(dr["days_remaining"])}) if st_s == "open" else ""
			lines.append("  %s[%s/%s] %s in %s%s — %s" % [
				wl_tag,
				st_s.to_upper(),
				String(dr["ladder"]),
				String(dr["kind"]),
				String(dr["place_name"]),
				clk_suffix,
				cause,
			])

	lines.append(ScreenWords.w("book.iv_notable_fates_2"))
	for n in chapters.get("notables", []):
		lines.append(ScreenWords.w("book.age", {"name": String(n["name"]), "role": String(n["role"]), "age": int(n["age"]), "residence_name": String(n["residence_name"]), "trait_summary": String(n["trait_summary"])}))
	return "\n".join(lines)


## The player's text size (accessibility.text_size). The leaf is set in it; a leaf longer than the window scrolls.
var text_scale := 1.0


func set_text_scale(v: float) -> void:
	if is_equal_approx(v, text_scale):
		return
	text_scale = v
	if _leaf != null:
		_leaf.theme = _Art.theme("manuscript", text_scale)


## Reads on down (or up) the open leaf while there is more of it than the window shows, else turns to the next.
func read_on(delta: int, player_slot: int = -1) -> void:
	if _leaf_scroll != null:
		var bar := _leaf_scroll.get_v_scroll_bar()
		var at := _leaf_scroll.scroll_vertical
		_leaf_scroll.scroll_vertical = int(at + delta * maxf(96.0, bar.page * 0.7))
		if _leaf_scroll.scroll_vertical != at:
			return
		var page_at := _page_scroll.scroll_vertical
		_page_scroll.scroll_vertical = int(page_at + delta * maxf(96.0, _page_scroll.size.y * 0.6))
		if _page_scroll.scroll_vertical != page_at:
			return
	step_page(delta, player_slot)


# ------------------------------------------------------------------ Parchment UI
func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	# One vellum leaf, in the window's own manuscript art (the book's cover is the window's frame).
	var parchment := PanelContainer.new()
	parchment.name = "BookLeaf"
	parchment.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: fills its own control, which sits inside the centred ChronicleBookModal window
	parchment.theme = _Art.theme("manuscript", text_scale)
	_leaf = parchment
	parchment.add_theme_stylebox_override(&"panel", _Art.slice("manuscript/leaf"))
	add_child(parchment)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override(&"separation", 8)
	# On a low screen the whole leaf scrolls round its own text (which keeps some lines); else this does nothing.
	_page_scroll = (load("res://ui/kit/outer_scroll.gd") as GDScript).new() as ScrollContainer
	_page_scroll.name = "PageScroll"
	parchment.add_child(_page_scroll)
	_page_scroll.add_child(vbox)

	# Header
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override(&"separation", 10)
	vbox.add_child(hdr_row)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override(&"separation", 2)
	hdr_row.add_child(title_col)

	_title_label = Label.new()
	_title_label.theme_type_variation = &"TitleLabel"
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_col.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.theme_type_variation = &"SubtitleLabel"
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_col.add_child(_subtitle_label)

	_slot_label = Label.new()
	_slot_label.add_theme_font_size_override(&"font_size", 12)
	_slot_label.add_theme_color_override(&"font_color", Color("#7c3424"))
	hdr_row.add_child(_slot_label)

	# Whose hand it is, the other hand and the plain record (hidden while the book speaks in the plain voice)
	_hand_row = HBoxContainer.new()
	_hand_row.name = "HandRow"
	_hand_row.add_theme_constant_override(&"separation", 10)
	vbox.add_child(_hand_row)
	_hand_label = Label.new()
	_hand_label.name = "HandLabel"
	_hand_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hand_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_row.add_child(_hand_label)
	_why_btn = Button.new()
	_why_btn.name = "AskWhyButton"
	_why_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_why_btn.pressed.connect(toggle_why)
	_hand_row.add_child(_why_btn)
	_other_btn = Button.new()
	_other_btn.name = "OtherHandButton"
	_other_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_other_btn.pressed.connect(next_hand)
	_hand_row.add_child(_other_btn)

	# Chapter ribbon tabs
	var tab_row := _WordRow.new()      # one line while the names fit, two when the text is large
	tab_row.name = "ChapterRibbons"
	tab_row.separation = 6
	vbox.add_child(tab_row)
	_tab_buttons.clear()
	for ci in CHAPTER_TITLES.size():
		var btn := Button.new()
		btn.text = ScreenWords.w(CHAPTER_TITLES[ci])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_leaf_scroll = ScrollContainer.new()
	_leaf_scroll.name = "LeafScroll"
	_leaf_scroll.custom_minimum_size.y = 200.0
	_leaf_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_leaf_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_leaf_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_leaf_scroll)
	_leaf_scroll.add_child(_body_box)

	# Footer / Pagination
	var foot_rule := ColorRect.new()
	foot_rule.color = Color("#c8ad7d")
	foot_rule.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(foot_rule)

	var foot := _WordRow.new()
	foot.separation = 10
	vbox.add_child(foot)

	_prev_btn = Button.new()
	_prev_btn.text = ScreenWords.w("book.turn_back")
	_prev_btn.pressed.connect(prev_page)
	foot.add_child(_prev_btn)

	_page_label = Label.new()
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.theme_type_variation = &"SubtitleLabel"
	foot.add_child(_page_label)

	_next_btn = Button.new()
	_next_btn.text = ScreenWords.w("book.turn_the_leaf")
	_next_btn.pressed.connect(next_page)
	foot.add_child(_next_btn)

	# The window's own head is put away for the book's boards: the button that shuts it lies at its foot.
	_close_btn = Button.new()
	_close_btn.name = "Close"
	_close_btn.text = ScreenWords.w("settings.close")
	_close_btn.pressed.connect(func() -> void: shut.emit())
	foot.add_child(_close_btn)


var _close_btn: Button
signal shut                         ## the book is to be put away (whoever holds it does it; nobody listening, no button)


func _render_ui() -> void:
	if not _ui_built or book_data.is_empty():
		return
	_close_btn.visible = not shut.get_connections().is_empty()
	var sname := String(book_data.get("settlement_name", ScreenWords.w("book.valley")))
	var rname := String(book_data.get("realm_name", ""))
	_title_label.text = ScreenWords.w("book.the_chronicle_of", {"sname": sname})
	var state := PackedStringArray([rname, _Words.date_words(String(book_data.get("date", ""))),
		ScreenWords.w("book.souls", {"population": _ChronicleFormat.format_int_commas(int(book_data.get("population", 0)))})])
	if bool(book_data.get("famine", false)):
		state.append(ScreenWords.w("book.famine_in_the_streets"))
	elif float(book_data.get("food_security", 1.0)) < 0.35:
		state.append(ScreenWords.w("book.the_granary_is_low"))
	var unrest := float(book_data.get("unrest", 0.0))
	if unrest >= 0.6:
		state.append(ScreenWords.w("book.the_people_are_close_to_rising"))
	elif unrest >= 0.3:
		state.append(ScreenWords.w("book.there_is_grumbling_in_the"))
	_subtitle_label.text = " · ".join(state)
	if not (book_data.get("realm_policy", {}) as Dictionary).is_empty():
		_subtitle_label.text += "\n" + realm_words(book_data["realm_policy"])
	# Player-facing page: no slot numbers (developer detail stays on the dev console).
	_slot_label.text = ""
	_slot_label.visible = false

	for ci in _tab_buttons.size():
		var b: Button = _tab_buttons[ci]
		var active := (ci == current_chapter)
		b.theme_type_variation = &"TabButtonActive" if active else &"TabButton"
		b.visible = _has_chapter(ci)
	_render_hand()

	_leaf_scroll.scroll_vertical = 0
	for child in _body_box.get_children():
		child.queue_free()

	var key := CHAPTER_KEYS[current_chapter]
	var chapters: Dictionary = book_data.get("chapters", {})
	match key:
		"annals":
			_render_annals(chapter_items("annals"))
		"ledger":
			_render_ledger(chapters.get("ledger", {}))
		"deeds_rumors":
			_render_deeds_rumors(chapters.get("deeds_rumors", []))
		"notables":
			_render_notables(chapter_items("notables"))
		"rules":
			_render_rules(chapters.get("rules", []))

	var total_pages := get_page_count()
	_page_label.text = ScreenWords.w("book.leaf_of", {"current_page": current_page + 1, "total_pages": int(total_pages)})
	_prev_btn.disabled = (current_page <= 0)
	_next_btn.disabled = (current_page >= total_pages - 1)


## The line that says who writes, for whom and in what temper; the buttons to ask what the rolls hold and to turn to the
## other book. In the plain voice the row is not there.
func _render_hand() -> void:
	var h := open_hand()
	_hand_row.visible = not h.is_empty()
	if h.is_empty():
		return
	if String(h["title"]) != "":
		_title_label.text = String(h["title"])
	var words := PackedStringArray([_Words.dated(String(h["byline"])), String(h["stands"])])
	if asking_why:
		words = PackedStringArray([_ScreenWords.w("screen.annals.rolls_say")])
	elif current_chapter == 0 and current_page == 0 and String(h["preface"]) != "":
		words.append("“%s”" % String(h["preface"]))
	_hand_label.text = " ".join(words)
	_why_btn.text = _ScreenWords.w("screen.annals.back_to_writer" if asking_why else "screen.annals.ask_why", {"name": String((h["writer"] as Dictionary)["name"])})
	_other_btn.visible = hands.size() > 1
	if hands.size() > 1:
		var nh: Dictionary = hands[(hand + 1) % hands.size()]
		_other_btn.text = String(nh["title"]) if String(nh["title"]) != "" else _ScreenWords.w("screen.annals.towns_own")


## One entry of the book: a red heading line, the sentence, and quieter lines under it, with a hairline after.
func _entry(head: String, body: String, under: Array = [], mark := "") -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 1)
	_body_box.add_child(vb)
	if head != "" or mark != "":
		var h := Label.new()
		h.theme_type_variation = &"SectionLabel"
		h.text = " · ".join([mark, head].filter(func(t: String) -> bool: return t != ""))
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(h)
	var b := Label.new()
	b.text = VoiceWords.say(_ChronicleFormat.capitalize_first(body))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(b)
	for u: Variant in under:
		if String(u).strip_edges() == "":
			continue
		var l := Label.new()
		l.theme_type_variation = &"SubtitleLabel"
		l.text = VoiceWords.say(String(u))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(l)
	_body_box.add_child(HSeparator.new())


func _quiet(words: String) -> void:
	var l := Label.new()
	l.theme_type_variation = &"SubtitleLabel"
	l.text = words
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_box.add_child(l)


func _render_annals(items: Array) -> void:
	var per := int(ITEMS_PER_PAGE["annals"])
	var start := current_page * per
	if items.is_empty():
		_quiet(ScreenWords.w("book.the_chronicler_has_written"))
		return
	var here := String(book_data.get("settlement_name", ""))
	var h := open_hand()
	var passed: Dictionary = {}                      # the matters the open hand leaves out
	for e: Dictionary in h.get("rows", []):
		if bool(e["omitted"]):
			passed[int(e["id"])] = true
	for i in range(start, mini(items.size(), start + per)):
		var e: Dictionary = items[i]
		var head := _Words.date_words(String(e.get("date", "")))
		var place_nm := String(e.get("place_name", ""))
		if place_nm != "" and place_nm != here:
			head += " · " + place_nm
		var mark := _ScreenWords.w("screen.annals.your_doing") if bool(e.get("worldline", false)) else String(e.get("kept", ""))
		if not h.is_empty() and not asking_why:
			_entry(head, String(e["told"]), [_Words.dated(String(e["under"]))], mark)
			continue
		if passed.has(int(e.get("id", 0))):
			head += " · " + _ScreenWords.w("screen.annals.not_in", {"name": String((h["writer"] as Dictionary)["name"])})
		var why: Array = []
		var why_arr: Array = e.get("why", [])
		for wi in range(1, mini(3, why_arr.size())):
			why.append(ScreenWords.w("book.because_of_this", {"words": _Words.dated(_ChronicleFormat.format_why_prose(String(why_arr[wi])))}))
		_entry(head, String(e.get("prose", e.get("body", ""))), why, mark)
	if not h.is_empty() and not asking_why and not passed.is_empty() and start + per >= items.size():
		_quiet(_ScreenWords.wp("screen.annals.passed_over", passed.size()))


func _render_ledger(ledger: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.name = "PriceTable"
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 44 if size.x / text_scale > 640.0 else 12)
	grid.add_theme_constant_override(&"v_separation", 4)
	_body_box.add_child(grid)
	for h: String in [ScreenWords.w("book.goods"), ScreenWords.w("book.price_today"), ScreenWords.w("book.against_the_usual"), ScreenWords.w("book.in_the_stores")]:
		var hl := Label.new()
		hl.theme_type_variation = &"SectionLabel"
		hl.text = h
		grid.add_child(hl)
	for g: Dictionary in ledger.get("goods", []):
		var band := String(g.get("band", "fair"))
		for cell: String in [String(g.get("label", g.get("theme_id", ""))), _ScreenWords.w("screen.annals.price", {"n": VoiceWords.money(maxi(1, roundi(float(g.get("price", 1.0)))))}),
				{"scarce": ScreenWords.w("book.scarce_very_dear"), "dear": ScreenWords.w("book.dear"), "fair": ScreenWords.w("book.fair"), "cheap": ScreenWords.w("book.cheap"), "glut": ScreenWords.w("book.a_glut_very_cheap")}.get(band, band.capitalize()),
				_ChronicleFormat.format_int_commas(int(round(float(g.get("stock", 0.0)))))]:
			var l := Label.new()
			l.text = cell
			grid.add_child(l)
	if size.x / text_scale <= 640.0:           # little room for large words: the cells wrap
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_Hub.wrap_lines(grid)
	_body_box.add_child(HSeparator.new())
	var road := Label.new()
	road.theme_type_variation = &"HeadingLabel"
	road.text = _ScreenWords.w("screen.annals.on_the_road")
	_body_box.add_child(road)
	var caravans: Array = ledger.get("caravans", [])
	if caravans.is_empty():
		_quiet(_ScreenWords.w("screen.annals.road_empty"))
	for ci in mini(4, caravans.size()):
		var c: Dictionary = caravans[ci]
		var eta := String(c.get("eta", ""))
		_entry("", ScreenWords.w("book.from_to_with", {"origin_name": String(c["origin_name"]), "dest_name": String(c["dest_name"]), "troops": ScreenWords.w("book.guards", {"troops": int(c["troops"])}) if int(c["troops"]) > 0 else ScreenWords.w("book.no_guard"), "eta": (", " + eta) if eta != "" else ""}))


func _render_deeds_rumors(items: Array) -> void:
	var per := int(ITEMS_PER_PAGE["deeds_rumors"])
	var start := current_page * per
	if items.is_empty():
		_quiet(ScreenWords.w("book.quiet_times_no_deeds_no"))
		return
	for i in range(start, mini(items.size(), start + per)):
		var dr: Dictionary = items[i]
		var st := String(dr.get("state", ""))
		var place := String(dr.get("place_name", ""))
		var mark := ScreenWords.w("book.your_doing") if bool(dr.get("player_linked", false)) else ""
		if String(dr.get("entry_kind", "")) == "rumor":
			_entry(ScreenWords.w("book.heard_in", {"place": place}), "“%s”" % String(dr.get("text", "")), [], mark)
			continue
		var state_words: String = {"open": ScreenWords.w("book.still_going_on"), "resolved": ScreenWords.w("book.put_right"), "moot": ScreenWords.w("book.came_to_nothing"), "failed": ScreenWords.w("book.ended_badly")}.get(st, st)
		var why_arr: Array = dr.get("why", [])
		var kind := String(dr.get("kind", "")).replace("_", " ").capitalize()
		_entry("%s in %s, %s" % [kind, place, state_words], _Words.dated(String(why_arr[0])) if not why_arr.is_empty() else "%s in %s." % [kind, place],
			[_Words.dated(String(why_arr[1]))] if why_arr.size() >= 2 else [], mark)


func _render_notables(items: Array) -> void:
	var per := int(ITEMS_PER_PAGE["notables"])
	var start := current_page * per
	for i in range(start, mini(items.size(), start + per)):
		var n: Dictionary = items[i]
		var nature := String(n["nature"]) if n.has("nature") else RegEx.create_from_string("\\s*\\([+-]?\\d+\\)").sub(String(n["trait_summary"]), "", true).to_lower()
		_entry("", ScreenWords.w("book.of_aged", {"name": String(n["name"]), "role": String(n["role"]).replace("_", " "), "residence_name": String(n["residence_name"]), "age": int(n["age"])}),
			[ScreenWords.w("book.known_as", {"nature": nature})] if nature != "" else [])


func _render_rules(items: Array) -> void:
	var per := int(ITEMS_PER_PAGE["rules"])
	var start := current_page * per
	if items.is_empty():
		_quiet(_ScreenWords.w("screen.rules.unknown"))
		return
	if start == 0 and not items.any(func(r: Dictionary) -> bool: return String(r["kind"]) == "changed"):
		_quiet(_ScreenWords.w("screen.rules.none_changed"))
	for i in range(start, mini(items.size(), start + per)):
		var r: Dictionary = items[i]
		match String(r["kind"]):
			"start":
				_entry(_ScreenWords.w("screen.rules.start_head"), _ScreenWords.w("screen.rules.start", {"realm": r["name"], "seed": r["value"]}))
			"changed":
				_entry(String(r["name"]), _ScreenWords.w("screen.rules.changed", {"value": r["value"], "was": r["was"]}), [String(r["doc"])],
					_ScreenWords.w("screen.rules.mark_way" if bool(r.get("by_way", false)) else "screen.rules.mark"))
			"head":
				var h := Label.new()
				h.theme_type_variation = &"HeadingLabel"
				h.text = String(r["name"])
				h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_body_box.add_child(h)
			_:
				_entry("", _ScreenWords.w("screen.rules.rule", {"name": r["name"], "value": r["value"]}), [String(r["doc"])])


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
		"realms": Array(ev.get("realms", PackedInt64Array())),
		"why": _formatted_why_array(view.why(eid)),
	}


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
			"label": "%s (%+d)" % [ScreenWords.w(TRAIT_POS[i] if v >= 0 else TRAIT_NEG[i]), v],
		})
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["abs"]) > int(b["abs"]))
	var out: Array[String] = []
	for i in mini(3, pairs.size()):
		out.append(String(pairs[i]["label"]))
	return ", ".join(out) if not out.is_empty() else ScreenWords.w("book.balanced")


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
