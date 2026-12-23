class_name LedgerPage
extends VBoxContainer
## One page of the Realm Ledger: a panel model (game/ui/models/, one per player_slot) drawn as recessed cards under
## section headings, with the page's verbs on the cards they act on. The page reads the model's plain card
## dictionaries and calls the model's own verbs, which go over the CommandBus (ValleySession.submit_sim_command);
## it never reads or writes a simulation itself.
##
## A page is described by a spec (LedgerSpecs): {id, title, subtitle, material, sections: [{heading, cards, verbs,
## empty}]}, where `cards` is Callable(model) -> Array | Dictionary and each verb is {id, text, call:
## Callable(model, card) -> Variant, when?: Callable(card) -> bool, always?: bool}. Every word comes from the G-35
## string table by key.
##
## MULTIPLAYER_READY: one page per slot, holding that slot's model; nothing is shared between pages.

signal acted(page_id: StringName, verb_id: String, result: Dictionary)

const Page := preload("res://ui/screens/hub_page.gd")
const Card := preload("res://ui/ledger/ledger_card.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const MoreBelow := preload("res://ui/kit/more_below.gd")

## Cards of a section lie two to a row (a page of full-width slips read as a table of records); a single card, and any
## section that asks for it with cols = 1, takes the whole leaf.
const COLS := 2
## From this text size the cards stand one a row (two columns break long names at 1.75x on a 1280-wide canvas).
const LARGE_TEXT := 1.5
## The same on a canvas narrower than that (a large interface scale): text this large for each 1280 of width.
const LARGE_TEXT_PER_1280 := 1.27

var spec: Dictionary = {}
var model: Object = null
var strings: UiStrings = null
var page_material: String = "manuscript"
var text_scale: float = 1.0

var _notice: HBoxContainer
var _notice_mark: Label
var _notice_text: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _last_result: Dictionary = {}
var _built := false


## Binds the page to its spec and model. Safe to call again (re-binds and redraws).
func setup(p_spec: Dictionary, p_model: Object, p_strings: UiStrings, p_text_scale: float = 1.0) -> void:
	spec = p_spec
	model = p_model
	strings = p_strings if p_strings != null else UiPanelModel.shared_strings()
	page_material = String(spec.get("material", "manuscript"))
	text_scale = Metrics.text_scale(p_text_scale)
	name = "Page_%s" % String(spec.get("id", "page"))
	_build()
	refresh()


func page_id() -> StringName:
	return StringName(String(spec.get("id", "")))


func title_text() -> String:
	return _t(String(spec.get("title", "")))


func subtitle_text() -> String:
	return _t(String(spec.get("subtitle", ""))) if String(spec.get("subtitle", "")) != "" else ""


func scroll() -> ScrollContainer:
	return _scroll


func last_result() -> Dictionary:
	return _last_result


func _t(key: String, params: Dictionary = {}) -> String:
	if key == "":
		return ""
	return strings.tr_key(key, params)


func _build() -> void:
	if _built:
		return
	_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 8)

	_notice = HBoxContainer.new()
	_notice.name = "Notice"
	_notice.add_theme_constant_override(&"separation", 8)
	_notice.visible = false
	add_child(_notice)
	_notice_mark = Label.new()
	_notice_mark.name = "Mark"
	_notice.add_child(_notice_mark)
	_notice_text = Page.line("")
	_notice_text.name = "Text"
	_notice.add_child(_notice_text)

	# Written records lie on the vellum leaf; worked goods and courts in the material's own recess, so the page's
	# inks (light on iron and gilt, dark on vellum) keep their ground.
	var w := Page.well("Leaf", "LeafPanel" if page_material == "manuscript" else "InnerRecessPanel", 10)
	add_child(w["panel"])
	_scroll = w["scroll"]
	_scroll.custom_minimum_size.y = 170.0      # some lines stay in view; on a lower canvas the window scrolls
	_list = w["list"]
	_list.add_theme_constant_override(&"separation", 10)
	MoreBelow.attach(_scroll, Card.card_ground(null, page_material), "%s  ▾" % _t("screen.words.more_below"))


## Redraws every section from the model. Focus stays on the same verb of the same card when it still exists.
func refresh() -> void:
	if not _built:
		return
	var keep := _focused_key()
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()
	var th := _theme_now()
	var sections: Array = spec.get("sections", [])
	var si := 0
	for sec_v: Variant in sections:
		var sec: Dictionary = sec_v
		var cards := _cards_of(sec)
		if cards.is_empty() and bool(sec.get("hide_empty", false)):
			continue
		var heading_key := String(sec.get("heading", ""))
		# A lone card that bears its section's own name does not need the name twice.
		if heading_key != "" and not (cards.size() == 1 and String(cards[0].get("title", "")).to_lower() == _t(heading_key).to_lower()):
			_list.add_child(_heading("Section%d" % si, _t(heading_key), si > 0))
		if cards.is_empty():
			var e := Label.new()
			e.name = "Empty%d" % si
			e.theme_type_variation = &"SubtitleLabel"
			e.text = _t(String(sec.get("empty", "ledger.empty.generic")))
			e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_list.add_child(e)
		else:
			# One reason that shuts every card of the section is said once, under its heading, not on each card.
			var shared := _shared_reason(cards)
			if shared != "":
				var rl := Label.new()
				rl.name = "Shut%d" % si
				rl.theme_type_variation = &"SubtitleLabel"
				rl.text = shared
				rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_list.add_child(rl)
			if bool(sec.get("choices", false)):
				var flow := HFlowContainer.new()
				flow.name = "Cards%d" % si
				flow.add_theme_constant_override(&"h_separation", 8)
				flow.add_theme_constant_override(&"v_separation", 8)
				_list.add_child(flow)
				for c: Dictionary in cards:
					flow.add_child(Card.build_choice(c, text_scale, _verbs_for(sec, c), _on_verb))
			else:
				var grid := GridContainer.new()
				grid.name = "Cards%d" % si
				grid.columns = 1 if cards.size() == 1 else clampi(int(sec.get("cols", COLS)), 1, COLS)
				if _one_card_a_row():
					grid.columns = 1   # larger text: one card a row, so a name is never broken in two (CONTROLS_WORDS.md)
				grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_theme_constant_override(&"h_separation", 10)
				grid.add_theme_constant_override(&"v_separation", 8)
				_list.add_child(grid)
				for c: Dictionary in cards:
					var shown := c.duplicate()
					shown["lines"] = spoken(c.get("lines", []))
					if shared != "":
						shown["reason"] = ""
						shown["status"] = {}
					grid.add_child(Card.build(shown, th, page_material, text_scale, [] if shared != "" else _verbs_for(sec, c), _on_verb))
		si += 1
	_restore_focus.call_deferred(keep)


func _one_card_a_row() -> bool:
	var w := Page.Metrics.canvas_size(get_viewport() if is_inside_tree() else null).x
	return text_scale >= LARGE_TEXT or text_scale * 1280.0 / w >= LARGE_TEXT_PER_1280


## A section heading: the words, and a hairline from them to the edge of the leaf.
func _heading(node_name: String, words: String, air_above: bool) -> Control:
	var m := MarginContainer.new()
	m.add_theme_constant_override(&"margin_top", 10 if air_above else 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	m.add_child(row)
	var h := Label.new()
	h.name = node_name
	h.theme_type_variation = &"SectionLabel"
	h.text = words
	row.add_child(h)
	var rule := HSeparator.new()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rule)
	return m


## The reason every card of a section (two or more) gives for being shut, "" when they differ or one is open.
static func _shared_reason(cards: Array[Dictionary]) -> String:
	if cards.size() < 2:
		return ""
	var why := String(cards[0].get("reason", "")).strip_edges()
	for c: Dictionary in cards:
		if bool(c.get("enabled", true)) or String(c.get("reason", "")).strip_edges() != why:
			return ""
	return why


static var _nought_re: RegEx = null


## A part that only counts to nought: "You carry 0 loads of goods", "Bounty owed: 0", "You have dealings with 0 of 12".
static func _nought() -> RegEx:
	if _nought_re == null:
		_nought_re = RegEx.create_from_string("^(?!.*[1-9]).*(?:^|\\s)0(?:\\s|$)|\\bwith 0 of \\d")
	return _nought_re


## A card's lines as someone would write them down: what there is none of is left out ("0 pets", "Bounty owed: 0"),
## part by part where a line lists several things. A line that says nothing else goes.
static func spoken(lines: Variant) -> Array:
	var out: Array = []
	if not (lines is Array):
		return out
	for ln: Variant in lines:
		var kept := PackedStringArray()
		for part: String in String(ln).split(" · ", false):
			var p := part.strip_edges()
			if p == "" or p.begins_with("0 ") or _nought().search(p) != null:
				continue
			kept.append(p)
		if not kept.is_empty():
			out.append(" · ".join(kept))
	return out


func _theme_now() -> Theme:
	var n: Control = self
	while n != null:
		if n.theme != null:
			return n.theme
		n = n.get_parent() as Control
	return null


## The cards of a section as an Array of card dictionaries (a single card or {} is folded in).
func _cards_of(sec: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var getter: Variant = sec.get("cards")
	if model == null or not (getter is Callable) or not (getter as Callable).is_valid():
		return out
	var raw: Variant = (getter as Callable).call(model)
	if raw is Dictionary:
		if not (raw as Dictionary).is_empty() and (raw as Dictionary).has("title"):
			out.append(raw)
	elif raw is Array:
		for c_v: Variant in raw:
			if c_v is Dictionary and (c_v as Dictionary).has("title"):
				out.append(c_v)
	var cap := int(sec.get("limit", 0))
	if cap > 0 and out.size() > cap:
		out.resize(cap)
	return out


func _verbs_for(sec: Dictionary, card: Dictionary) -> Array:
	var out: Array = []
	for v_v: Variant in sec.get("verbs", []):
		var v: Dictionary = v_v
		var when: Variant = v.get("when")
		if when is Callable and (when as Callable).is_valid() and not bool((when as Callable).call(card)):
			continue
		var enabled := bool(v.get("always", false)) or bool(card.get("enabled", true))
		var en_fn: Variant = v.get("enabled_when")
		if en_fn is Callable and (en_fn as Callable).is_valid():
			enabled = bool((en_fn as Callable).call(card))
		out.append({"id": String(v.get("id", "")), "text": _t(String(v.get("text", ""))), "enabled": enabled})
	for v: Dictionary in _dyn_verbs(sec, card):
		out.append({"id": String(v.get("id", "")), "text": String(v.get("label", "")),
			"enabled": bool(v.get("enabled", card.get("enabled", true)))})
	return out


## Verbs a card brings itself (a hub card's action_details): sec.dyn_verbs is Callable(model, card) ->
## [{id, label (already in the player's words), call: Callable(model, card), enabled?}].
func _dyn_verbs(sec: Dictionary, card: Dictionary) -> Array:
	var fn: Variant = sec.get("dyn_verbs")
	if model == null or not (fn is Callable) or not (fn as Callable).is_valid():
		return []
	var raw: Variant = (fn as Callable).call(model, card)
	return raw if raw is Array else []


func _verb_spec(verb_id: String, card: Dictionary) -> Dictionary:
	for sec_v: Variant in spec.get("sections", []):
		var sec: Dictionary = sec_v
		var cid := String(card.get("id", ""))
		var in_sec := false
		for c: Dictionary in _cards_of(sec):
			if String(c.get("id", "")) == cid:
				in_sec = true
				break
		if not in_sec:
			continue
		for v_v: Variant in sec.get("verbs", []):
			if String((v_v as Dictionary).get("id", "")) == verb_id:
				return v_v
		for v: Dictionary in _dyn_verbs(sec, card):
			if String(v.get("id", "")) == verb_id:
				return v
	return {}


func _on_verb(card: Dictionary, verb_id: String) -> void:
	invoke(String(card.get("id", "")), verb_id)


## Runs one verb on the card with id `card_id` (the same path a press takes). Returns the normalised result
## {ok, message, ...}; the page shows the message and redraws.
func invoke(card_id: String, verb_id: String) -> Dictionary:
	var card := find_card(card_id)
	if card.is_empty():
		return _show({"ok": false, "message": _t("ledger.notice.gone")}, verb_id)
	var v := _verb_spec(verb_id, card)
	var call_v: Variant = v.get("call")
	if not (call_v is Callable) or not (call_v as Callable).is_valid():
		return _show({"ok": false, "message": _t("ledger.notice.gone")}, verb_id)
	var raw: Variant = (call_v as Callable).call(model, card)
	return _show(normalise(raw), verb_id)


## The first card in the page whose id is `card_id` ({} if none).
func find_card(card_id: String) -> Dictionary:
	for sec_v: Variant in spec.get("sections", []):
		for c: Dictionary in _cards_of(sec_v as Dictionary):
			if String(c.get("id", "")) == card_id:
				return c
	return {}


## Every card the page draws now, in order.
func all_cards() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sec_v: Variant in spec.get("sections", []):
		out.append_array(_cards_of(sec_v as Dictionary))
	return out


## A verb's return value as {ok, message}: model results pass through, a bool becomes done / not done.
func normalise(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		var d: Dictionary = (raw as Dictionary).duplicate()
		if not d.has("ok"):
			d["ok"] = true
		if String(d.get("message", "")) == "":
			d["message"] = _t("ledger.notice.done") if bool(d["ok"]) else _t("ledger.notice.not_done")
		return d
	if raw is bool:
		return {"ok": raw, "message": _t("ledger.notice.done") if raw else _t("ledger.notice.not_done")}
	return {"ok": true, "message": _t("ledger.notice.done")}


func _show(res: Dictionary, verb_id: String) -> Dictionary:
	_last_result = res
	var ok := bool(res.get("ok", false))
	var ground := Card.card_ground(_theme_now(), page_material)
	var ink := Card.tone_ink("good" if ok else "danger", ground)
	_notice_mark.text = UiPanelModel.STATUS["ready"]["mark"] if ok else UiPanelModel.STATUS["blocked"]["mark"]
	_notice_text.text = String(res.get("message", ""))
	_notice_mark.add_theme_color_override(&"font_color", ink)
	_notice_text.add_theme_color_override(&"font_color", ink)
	_notice.visible = _notice_text.text != ""
	refresh()
	acted.emit(page_id(), verb_id, res)
	return res


func _focused_key() -> Array:
	var vp := get_viewport()
	if vp == null:
		return []
	var f := vp.gui_get_focus_owner()
	if f == null or not is_ancestor_of(f) or not f.has_meta(&"verb_id"):
		return []
	var n: Node = f
	while n != null and not n.has_meta(&"card_id"):
		n = n.get_parent()
	if n == null:
		return []
	return [String(n.get_meta(&"card_id")), String(f.get_meta(&"verb_id"))]


func _restore_focus(keep: Array) -> void:
	if keep.size() != 2 or not is_inside_tree():
		return
	for b: Button in verb_buttons():
		if not b.disabled and String(b.get_meta(&"verb_id", "")) == String(keep[1]):
			var n: Node = b
			while n != null and not n.has_meta(&"card_id"):
				n = n.get_parent()
			if n != null and String(n.get_meta(&"card_id")) == String(keep[0]):
				b.grab_focus()
				return
	var first := first_focus()
	if first != null:
		first.grab_focus()


## Every verb button on the page, in reading order.
func verb_buttons() -> Array[Button]:
	var out: Array[Button] = []
	_collect_verbs(_list, out)
	return out


func _collect_verbs(n: Node, out: Array[Button]) -> void:
	if n is Button and n.has_meta(&"verb_id"):
		out.append(n)
	for ch in n.get_children():
		_collect_verbs(ch, out)


## The first enabled verb (pad focus lands here when the page opens), else null.
func first_focus() -> Control:
	for b: Button in verb_buttons():
		if not b.disabled and b.is_visible_in_tree():
			return b
	return null
