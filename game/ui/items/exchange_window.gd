class_name ExchangeWindow
extends CanvasLayer
## Items lane: two heaps of things and what passes between them: the fallen and your pack, a chest and your pack, a smith's
## rack and your pack with prices. Their side on the left, yours in the middle, the maker's tag of the chosen thing on the
## right set against what you wear. One press takes, gives, buys or sells; `Take all` empties a body. Mouse, keys and pad
## (PadNav). One per scene, for one player slot; it holds no state of the world, only what is chosen.

signal closed
signal changed

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const UiWindow := preload("res://ui/kit/ui_window.gd")
const PadNav := preload("res://ui/kit/pad_nav.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const MATERIAL := "forge_iron"  # theme-lint: ok (ui art material id)
const TradeRow := preload("res://ui/items/trade_row.gd")
const COLS_THEIRS := 5
const COLS_MINE := 5

var session: ValleySession
var slot := 0
var body: LootBody                    # a body or a chest...
var shop: ItemTrade                   # ...or a keeper's boards
var gear: PlayerGear
var win: UiWindow
var _theirs: GridContainer
var _mine: GridContainer
var _card: VBoxContainer
var _line: Label
var _acts: Page.WordRow
var _their_hdr: Label
var _pick: ItemModel
var _pick_mine := false
## A ware he pressed in a shop stays the chosen one until it is dealt or he presses another. The pointer looks at what it
## passes over only while nothing is pressed: on its way to "Buy" it chose every ware between, and bought the last.
var _pressed := false
## Tests only (test_mouse_business.gd): passing over a ware chooses it, as it did.
static var planted_passing_chooses := false
var _focus := ""
var _socks := {}
var text_scale := 1.0
## How a body's things are named: &"list" (a line for each, as in the trade window) | &"under" (the name below the picture).
static var names := &"list"


static func open_body(parent: Node, p_session: ValleySession, p_slot: int, b: LootBody, scale := 1.0) -> ExchangeWindow:
	var w := ExchangeWindow.new()
	w.body = b
	return w._start(parent, p_session, p_slot, scale)


static func open_shop(parent: Node, p_session: ValleySession, p_slot: int, t: ItemTrade, scale := 1.0) -> ExchangeWindow:
	var w := ExchangeWindow.new()
	w.shop = t
	return w._start(parent, p_session, p_slot, scale)


func _start(parent: Node, p_session: ValleySession, p_slot: int, scale: float) -> ExchangeWindow:
	name = "ExchangeWindow"
	layer = Metrics.LAYER_WINDOW
	session = p_session
	slot = p_slot
	text_scale = scale
	gear = PlayerGear.of(session, slot)
	parent.add_child(self)
	_build()
	refresh()
	return self


func _build() -> void:
	win = UiWindow.new()
	win.name = "Window"
	win.configure({realm_material = MATERIAL, max_size = Vector2(1120, 660), dock = UiWindow.DOCK_CENTER, scrim_alpha = 0.35, text_scale = text_scale, reserve_subtitle = true})
	add_child(win)
	win.close_requested.connect(close)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 16)
	win.content().add_child(row)
	_theirs = _side(row, ScreenWords.w("items.exchange_window.theirs"), COLS_THEIRS)
	_their_hdr = (_theirs.get_meta(&"hdr") as Label)
	_mine = _side(row, ScreenWords.w("items.exchange_window.mine"), COLS_MINE)
	(_mine.get_meta(&"hdr") as Label).text = ScreenWords.w("items.exchange_window.your_pack")
	var leaf := PanelContainer.new()
	leaf.name = "Tag"
	leaf.theme_type_variation = &"LeafPanel"
	leaf.custom_minimum_size = Vector2(310, 0)
	leaf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leaf.theme = Page.tag_theme(MATERIAL, false, null, text_scale)
	leaf.clip_contents = true
	row.add_child(leaf)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	leaf.add_child(sc)
	_card = VBoxContainer.new()
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.add_theme_constant_override(&"separation", 4)
	sc.add_child(_card)
	# What was said and what can be done: beside each other while they fit, else the buttons under the words.
	var foot := Page.WordRow.new()
	foot.name = "Foot"
	foot.separation = 12
	win.content().add_child(foot)
	_line = Label.new()
	_line.name = "Says"
	_line.theme_type_variation = &"SubtitleLabel"
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(_line)
	_acts = Page.WordRow.new()
	_acts.separation = 10
	foot.add_child(_acts)
	PadNav.attach(win, {on_close = close, preferred = _first})


func _side(row: Control, p_name: String, cols: int) -> GridContainer:
	var v := VBoxContainer.new()
	v.name = p_name
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override(&"separation", 6)
	row.add_child(v)
	var h := Label.new()
	h.theme_type_variation = &"SectionLabel"
	v.add_child(h)
	var well: Dictionary = Page.well(p_name + ScreenWords.w("items.exchange_window.well"), "InnerRecessPanel", 2)
	(well["panel"] as Control).custom_minimum_size = Vector2(cols * 64.0 + 34.0, 0)
	v.add_child(well["panel"])
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override(&"h_separation", 6)
	g.add_theme_constant_override(&"v_separation", 6)
	(well["list"] as VBoxContainer).add_child(g)
	# The whole heap takes what is let go over it: an empty chest has no thing on which one could.
	var mine := p_name == ScreenWords.w("items.exchange_window.mine")
	for box: Control in [well["panel"], well["scroll"]]:
		box.set_drag_forwarding(Callable(), _heap_takes.bind(mine), _heap_given)
	g.set_meta(&"hdr", h)
	return g


var _cols := COLS_THEIRS


## Both heaps stand in as many columns as leave the maker's tag its words: five, fewer on a small canvas.
func _fit_cols() -> void:
	if win == null or win.panel == null or not is_inside_tree():
		return
	if shop == null:
		_fit_lists()
		return
	var wells: Array = [_theirs, _mine].map(func(g: GridContainer) -> Control: return g.find_parent("*Well") as Control)
	# (Five columns ask a little more than the window's width and always did; it may grow by that where the screen has it.)
	var room := Metrics.window_size(Metrics.canvas_size(get_viewport()), Vector2(1170, 660)).x
	for c in range(_cols, 1, -1):           # only ever fewer: the heaps do not jump as things are looked at
		_cols = c
		for w: Control in wells:
			w.custom_minimum_size.x = c * 64.0 + 34.0
		for g: GridContainer in [_theirs, _mine]:
			if g.columns != 1 or g == _mine:
				g.columns = c
		if win.panel.get_combined_minimum_size().x <= room + 0.5:
			break


## A body's page: two lists and the sheet. Where the canvas has no room for three, his pack stands aside: from a body he only takes, and at
## a chest one button turns from the one list to the other.
var _mine_up := false
func _fit_lists() -> void:
	var room := Metrics.window_size(Metrics.canvas_size(get_viewport()), Vector2(1120, 660)).x - 60.0
	var few := room < 980.0 * lerpf(1.0, text_scale, 0.5)
	var wells: Array = [_theirs, _mine].map(func(g: GridContainer) -> Control: return g.find_parent("*Well") as Control)
	var tag := win.content().find_child("Tag", true, false) as Control
	tag.custom_minimum_size.x = minf(310.0, room * 0.42)
	for i in 2:
		var g: GridContainer = [_theirs, _mine][i]
		var side := wells[i].get_parent() as Control
		side.visible = not few or (i == 1) == _mine_up
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wells[i].custom_minimum_size.x = room * 0.5 if few else 330.0
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.columns = 1 if _listed() or their_things().is_empty() and i == 0 else maxi(1, int((wells[i].custom_minimum_size.x - 30.0) / 106.0))
	if few and body.away_id != "" and _acts.get_node_or_null(^"OtherList") == null:
		var b := Button.new()
		b.name = "OtherList"
		b.text = ScreenWords.w("items.exchange_window.your_pack") if not _mine_up else _their_hdr.text
		b.pressed.connect(func() -> void:
			_mine_up = not _mine_up
			_pick = null
			_focus = ""
			refresh()
			_frame_it(""))
		_acts.add_child(b)


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


func _first() -> Control:
	for k: String in _socks:
		if is_instance_valid(_socks[k]) and (_socks[k] as Control).is_visible_in_tree():
			return _socks[k]
	return win.close_button


## The things on their side now.
func their_things() -> Array[ItemModel]:
	return shop.stock if shop != null else body.items


func refresh() -> void:
	if body != null:
		body.refresh(slot)
	var keep := _focus
	_socks.clear()
	for g: GridContainer in [_theirs, _mine]:
		for c in g.get_children():
			g.remove_child(c)
			c.queue_free()
	var purse := session.purse.coin(slot)
	if shop != null:
		var k: Dictionary = ItemSources.doc()["keepers"][shop.keeper]
		win.set_title(String(k["title"]).substr(0, 1).to_upper() + String(k["title"]).substr(1), GearCatalog.word("have") % [session.settlement_name(shop.place), VoiceWords.money(purse)])
		_their_hdr.text = ScreenWords.w("items.exchange_window.for_sale")
		if _line.text == "":
			_line.text = String(k["says"])
	else:
		win.set_title(body.title, body.subtitle)
		_their_hdr.text = ScreenWords.w("items.exchange_window.in_the_chest") if body.in_chest or body.away_id != "" else ScreenWords.w("items.exchange_window.on_the_body")
	if body != null and (body.coin_cp > 0 or not body.goods.is_empty()):
		var c := _add(_theirs, "money", null)
		c.icon_key = GearIcon.MONEY
		c.count = body.coin_cp
		c.tooltip_text = GearCatalog.word("money" if body.goods.is_empty() else "money_and_spoil") % VoiceWords.money(body.coin_cp)
		_name_it(c, c.tooltip_text if c.tooltip_text != "" else VoiceWords.money(body.coin_cp), "")
		c.pressed.connect(_take_purse)
	var alike := {}                       # eight loaves are one loaf and an 8
	for i in their_things().size():
		var it: ItemModel = their_things()[i]
		var key := PlayerGear.stack_key(it)
		if key != "" and shop != null:
			key += "|%d" % shop.ask(it)
		if key != "" and alike.has(key):
			var k0: ItemSocket = alike[key]
			k0.count += 1
			if k0 is TradeRow:
				k0.left = k0.count
			continue
		var k := _add(_theirs, "their:%d" % i, it)
		k.count = 1
		_name_it(k, GearCatalog.title(it), _weight(it))
		if key != "":
			alike[key] = k
		if shop != null:
			k.tag = str(shop.ask(it))
			k.disabled = false
			k._fit()
		k.pressed.connect(func() -> void: _act_or_pick(it, false))
	for st: Dictionary in gear.stacks():
		var it: ItemModel = st["item"]
		var k := _add(_mine, "mine:%d" % it.item_id, it)
		k.count = int(st["count"])
		k.worn = gear.slot_of(it.item_id) != ""
		_name_it(k, GearCatalog.title(it), _weight(it))
		if shop != null and shop.refuses(it) == "":
			k.tag = str(shop.pays(it))
			k._fit()
		k.pressed.connect(func() -> void: _act_or_pick(it, true))
	if their_things().is_empty() and _theirs.get_child_count() == 0:
		_theirs.columns = 1
		_theirs.add_child(Page.empty_state(Page.line(ScreenWords.w("items.exchange_window.nothing_more"), "SubtitleLabel")))
	else:
		_theirs.columns = _cols
	if _pick != null and not (_pick in their_things()) and gear.item(_pick.item_id) == null:
		_pick = null
	if _pick == null:
		_pressed = false
		if body != null and not _at_purse():           # the sheet tells of what is framed, from the first moment
			var at: ItemSocket = _socks.get(keep) if _socks.has(keep) else _first() as ItemSocket
			if at != null and at.item != null:
				_pick = at.item
				_pick_mine = at.place.begins_with("mine")
				at.chosen = true
	if _at_purse():
		(_socks["money"] as ItemSocket).chosen = true
	_draw_card()
	_draw_acts()
	_fit_cols()
	if keep != "" and _socks.has(keep):
		_frame_it.call_deferred(keep)
	elif keep != "":
		_frame_it.call_deferred("")


func _frame_it(key: String) -> void:
	var c: Control = _socks[key] if _socks.has(key) else _first()
	if is_instance_valid(c) and c.is_inside_tree():
		c.grab_focus()


func _weight(it: ItemModel) -> String:
	return ScreenWords.w("items.trade_window.kilos", {"n": "%.1f" % it.effective_weight_kg()})


## The coin is what is framed: nothing else is chosen.
func _at_purse() -> bool:
	return body != null and _pick == null and _socks.has("money") and (_focus == "money" or _focus == "")


func _take_purse() -> void:
	var got := body.take_purse(slot)
	_say(GearCatalog.word("take_money") % VoiceWords.money(got))


func _listed() -> bool:
	return shop == null and names == &"list"


func _name_it(k: ItemSocket, words: String, weight: String) -> void:
	if k is TradeRow:
		k.words = words
		k.weight = weight
		k.left = 1 if k.place == "money" else k.count
		k.tooltip_text = ""
	elif shop == null:
		var l := (k.get_parent() as Control).get_node(^"Name") as Label
		l.text = words


func _add(g: GridContainer, key: String, it: ItemModel) -> ItemSocket:
	var k: ItemSocket = TradeRow.new(key, text_scale) if _listed() else ItemSocket.new(key, 58.0)
	if it != null:
		k.show_item(it)
		k.chosen = it == _pick
	_socks[key] = k
	k.focus_entered.connect(func() -> void:
		_focus = key
		if it != null or body != null:
			_choose(it, key.begins_with("mine")))
	k.mouse_entered.connect(func() -> void:
		if it != null and (not _pressed or planted_passing_chooses):
			_choose(it, key.begins_with("mine")))
	k.asked.connect(func(_what: StringName, _s: ItemSocket) -> void:
		if it != null:
			_choose(it, key.begins_with("mine"))
			act())
	k.accepts = func(data: Dictionary) -> bool: return String(data["from"]).begins_with("mine") != key.begins_with("mine")
	k.given.connect(func(data: Dictionary, _s: ItemSocket) -> void: _heap_given(Vector2.ZERO, data))
	if shop != null or _listed():
		g.add_child(k)
		return k
	var v := VBoxContainer.new()
	v.add_child(k)
	var l := Label.new()
	l.name = "Name"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 100.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	g.add_child(v)
	return k


func _heap_takes(_at: Vector2, data: Variant, mine: bool) -> bool:
	return data is Dictionary and (data as Dictionary).get("socket") is ItemSocket and ((data as Dictionary)["socket"] as ItemSocket).item != null \
		and String((data as Dictionary).get("from", "")).begins_with("mine") != mine


func _heap_given(_at: Vector2, data: Variant) -> void:
	var src: ItemSocket = (data as Dictionary)["socket"]
	_choose(src.item, String((data as Dictionary)["from"]).begins_with("mine"))
	act()


func _choose(it: ItemModel, mine: bool) -> void:
	if it == _pick:
		return
	_pick = it
	_pick_mine = mine
	for key: String in _socks:
		var s: ItemSocket = _socks[key]
		var on := s.item == it if it != null else key == _focus
		if is_instance_valid(s) and s.chosen != on:
			s.chosen = on
			s.queue_redraw()
	_draw_card()
	_draw_acts()
	_fit_cols()


## A press on a thing already looked at does what the button says; from a body, one press takes.
func _act_or_pick(it: ItemModel, mine: bool) -> void:
	_choose(it, mine)
	_pressed = shop != null
	if shop == null:
		act()


func verb() -> String:
	if _pick == null:
		return ScreenWords.w("items.exchange_window.take") if _at_purse() else ""
	if shop != null:
		return ScreenWords.w("items.exchange_window.sell") if _pick_mine else ScreenWords.w("items.exchange_window.buy")
	if _pick_mine:
		return ScreenWords.w("items.exchange_window.put_in") if body.away_id != "" else ""
	return ScreenWords.w("items.exchange_window.take")


## Does what the button says with the chosen thing.
func act() -> Dictionary:
	if _at_purse():
		_take_purse()
		return {"ok": true}
	if _pick == null or verb() == "":
		return {"ok": false}
	var it := _pick
	var r := {}
	if shop != null:
		r = shop.sell(it.item_id) if _pick_mine else shop.buy(it)
		if bool(r.get("ok", false)):
			_say(GearCatalog.word("sold") % VoiceWords.money(int(r["got_cp"])) if _pick_mine else GearCatalog.word("bought") % VoiceWords.money(int(r["paid_cp"])))
	elif _pick_mine:
		r = body.put(it.item_id, slot)
	else:
		r = body.take(it, slot)
		if bool(r.get("ok", false)):
			_say(ScreenWords.w("items.exchange_window.you_take_the", {"display_name": it.display_name}))
	if not bool(r.get("ok", false)):
		_say(String(r.get("error", "")))
	else:
		_pick = null
		changed.emit()
		refresh()
	return r


func take_all() -> void:
	if body == null:
		return
	var r := body.take_all(slot)
	changed.emit()
	if (body.away_id == "" or body.found) and body.empty():
		_say(ScreenWords.w("items.exchange_window.you_take_everything"))
		close()
		return
	_say(ScreenWords.w("items.exchange_window.you_take", {"count": VoiceWords.count(int(r["count"]), "thing")}))
	refresh()


func _say(line: String) -> void:
	if line != "":
		_line.text = line
	if body != null:
		refresh.call_deferred()


func _draw_card() -> void:
	for c in _card.get_children():
		_card.remove_child(c)
		c.queue_free()
	if _at_purse():
		_card.add_child(Page.line((_socks["money"] as Control).tooltip_text if not _listed() else String(_socks["money"].words), "TitleLabel"))
		return
	if _pick == null:
		_card.add_child(Page.empty_state(Page.line(ScreenWords.w("items.exchange_window.look_at_a_thing_to_read_its"), "SubtitleLabel")))
		return
	var price := ""
	var note := ""
	if shop != null:
		if _pick_mine:
			note = shop.refuses(_pick)
			price = GearCatalog.word("gives") % VoiceWords.money(shop.pays(_pick)) if note == "" else ""
		else:
			price = GearCatalog.word("money") % VoiceWords.money(shop.ask(_pick))
			if session.purse.coin(slot) < shop.ask(_pick):
				note = ScreenWords.w("items.exchange_window.more_than_you_have")
	ItemCard.fill(_card, _pick, {"rival": gear.rival_of(_pick), "slot": slot, "price": price, "note": note, "ledger": gear.ledger})


func _draw_acts() -> void:
	for c in _acts.get_children():
		_acts.remove_child(c)
		c.queue_free()
	if verb() != "":
		var b := Button.new()
		b.name = "ActButton"
		b.text = verb()
		b.theme_type_variation = &"PrimaryButton"
		b.pressed.connect(func() -> void: act())
		_acts.add_child(b)
	if body != null and not body.empty():
		var a := Button.new()
		a.name = "TakeAllButton"
		a.text = ScreenWords.w("items.exchange_window.take_all")
		a.pressed.connect(take_all)
		_acts.add_child(a)
