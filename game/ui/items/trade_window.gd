extends ExchangeWindow
## The one window every seller trades in. What they have stands on the left, what I have on the right, by kind, by name and
## in the order I ask for; the thing looked at turns in the middle, set against what I wear, with its price and why it is
## that. A press lays one on the counter and a press on the counter takes it back; the counter says who owes whom, and one
## button makes the deal. What was sold can be had back for the same coin until I leave. Looking never moves anything.

const UiArtT := preload("res://ui/kit/ui_art.gd")
const Row := preload("res://ui/items/trade_row.gd")
const Stage := preload("res://ui/items/thing_stage.gd")

signal asked_else(id: String)      # what can be done here besides trade (ItemTrade.also)

const LONG_LIST := 12                  # lines from which on a search and an order help; with three wares they are furniture
const KINDS := {
	"all": [], "weapons": [&"weapon"], "armour": [&"shield", &"armour"], "clothes": [&"clothing"],  # theme-lint: ok (item kind token)
	"goods": [&"good", &"paper"], "food": [&"food", &"potion"], "other": [&"tool", &"curio"],  # theme-lint: ok (item kind token)
}
const SORTS: Array[String] = ["kind", "name", "price", "weight"]
const LOW := 640.0                    # a canvas lower or narrower than this (at the letters' size) shows one list at a time
const NARROW := 1000.0
const STALL_H := 704.0                # a stall's window, the same height for the whole visit: the button he is about to press stays where it is
const STALL_LEAVES_H := 58.0          # and the second row over it, where there are leaves to turn
const STALL_CARD_H := 236.0           # the card takes this much whatever it has to say; what is longer is turned in it

var tab := "all"
var sort := "kind"
var find := ""
var give: Array[int] = []             # ledger ids on the counter
var take: Array[ItemModel] = []       # things of theirs on the counter
var _their_rows: Array[Dictionary] = []      # {key, items, price, row}
var _my_rows: Array[Dictionary] = []
var _tabs: Page.WordRow
var _find: LineEdit
var _sort_btn: Button
var _stage: Control
var _picture: TextureRect
var _stage_box: Control
var _tray_give: HFlowContainer
var _tray_take: HFlowContainer
var _balance: Label
var _purse_hdr: Label
var _pack_hdr: Label
var _leaf: PanelContainer
var _card_turn: ScrollContainer       # at a stall
var _tall := 0.0                      # the height of this visit
var _lines := 0                        # how many lines there are to look through, before any search
var _kind_btn: Button                 # small screens: the kinds on one button, and the two lists behind another
var _side_btn: Button
var _bar: Page.WordRow
var _tools: HBoxContainer
var _tools_up := false
var _piles: Control
var _head: VBoxContainer
var _foot: HBoxContainer
var _tray: Control
var _mid: Control
var small := false
var showing_mine := false
var _ask: HBoxContainer               # "how many?", in the place of the balance while it is asked
var _ask_n: LineEdit                   # a number to type; the signs beside it and the wheel over it count
var _ask_most := 1
var _ask_of := {}


func _build() -> void:
	win = UiWindow.new()
	win.name = "Window"
	win.configure({realm_material = MATERIAL, max_size = Vector2(1180, 600) if shop.one_at_a_time() else Vector2(1480, 800), dock = UiWindow.DOCK_CENTER, scrim_alpha = 0.45, text_scale = text_scale, reserve_subtitle = true})
	add_child(win)
	win.resized.connect(_fit_cols)
	win.close_requested.connect(close)
	var body_box := win.content()
	var bar := Page.WordRow.new()
	bar.name = "Bar"
	bar.separation = 12
	body_box.add_child(bar)
	_tabs = Page.WordRow.new()
	_tabs.name = "Kinds"
	_tabs.separation = 6
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_tabs)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override(&"separation", 8)
	bar.add_child(tools)
	_bar = bar
	_tools = tools
	_side_btn = Button.new()
	_side_btn.name = "OtherList"
	_side_btn.pressed.connect(func() -> void:
		showing_mine = not showing_mine
		_focus = ""
		_relist()
		_first().grab_focus())
	tools.add_child(_side_btn)
	_kind_btn = Button.new()
	_kind_btn.name = "NextKind"
	_kind_btn.pressed.connect(func() -> void:
		var here: Array = _tabs.get_meta(&"here", ["all"])
		_to_tab(here[wrapi(here.find(tab) + 1, 0, here.size())]))
	tools.add_child(_kind_btn)
	for c: Dictionary in shop.also():
		if not bool(c.get("deal", false)):
			tools.add_child(_else_button(c))
	_find = LineEdit.new()
	_find.name = "Find"
	_find.placeholder_text = ScreenWords.w("items.trade_window.find")
	_find.custom_minimum_size = Vector2(150, 0)
	_find.clear_button_enabled = true
	_find.text_changed.connect(func(t: String) -> void:
		find = t.strip_edges().to_lower()
		_relist())
	_find.text_submitted.connect(func(_t: String) -> void: _first().grab_focus())
	tools.add_child(_find)
	_sort_btn = Button.new()
	_sort_btn.name = "Sort"
	_sort_btn.pressed.connect(func() -> void:
		sort = SORTS[(SORTS.find(sort) + 1) % SORTS.size()]
		_relist())
	tools.add_child(_sort_btn)

	var row := HBoxContainer.new()
	row.name = "Columns"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 14)
	body_box.add_child(row)
	_theirs = _side(row, &"Theirs", 1)
	_their_hdr = _theirs.get_meta(&"hdr")
	_purse_hdr = _theirs.get_meta(&"sub")
	row.add_child(_middle())
	_mine = _side(row, &"Mine", 1)
	(_mine.get_meta(&"hdr") as Label).text = ScreenWords.w("items.exchange_window.your_pack")
	_foot = HBoxContainer.new()               # small screens: the balance and the deal stand here, whatever scrolls above
	_foot.name = "Foot"
	_foot.add_theme_constant_override(&"separation", 10)
	_foot.visible = false
	body_box.add_child(_foot)
	_pack_hdr = _mine.get_meta(&"sub")
	PadNav.attach(win, {on_close = _back, preferred = _first, on_tab = _step_tab})


func _side(row: Control, p_name: String, _c: int) -> GridContainer:
	var v := VBoxContainer.new()
	v.name = p_name
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.1
	v.add_theme_constant_override(&"separation", 3)
	row.add_child(v)
	var h := Label.new()
	h.theme_type_variation = &"SectionLabel"
	v.add_child(h)
	var sub := Label.new()
	sub.theme_type_variation = &"SubtitleLabel"
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(sub)
	var well: Dictionary = Page.well(p_name + String(&"Well"), "InnerRecessPanel", 2)
	(well["panel"] as Control).custom_minimum_size = Vector2(230, 0)
	v.add_child(well["panel"])
	var g := GridContainer.new()
	g.columns = 1
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override(&"v_separation", 2)
	(well["list"] as VBoxContainer).add_child(g)
	g.set_meta(&"hdr", h)
	g.set_meta(&"side", v)
	g.set_meta(&"sub", sub)
	# A thing carried across lands on the counter, as a press on it does.
	(well["panel"] as Control).set_drag_forwarding(Callable(), _can_drop, _dropped)
	return g


func _else_button(c: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Also_" + String(c["id"])
	b.text = String(c["text"])
	b.pressed.connect(func() -> void: asked_else.emit(String(c["id"])))
	return b


func _middle() -> Control:
	var v := VBoxContainer.new()
	v.name = "Middle"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override(&"separation", 8)
	var leaf := PanelContainer.new()
	leaf.name = "Tag"
	leaf.theme_type_variation = &"LeafPanel"
	leaf.custom_minimum_size = Vector2(290, 0)
	leaf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leaf.theme = Page.tag_theme(MATERIAL, false, null, text_scale)
	leaf.clip_contents = true
	_leaf = leaf
	v.add_child(leaf)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override(&"separation", 4)
	if shop.one_at_a_time():              # the whole card turns as one, and never pushes what stands under it
		var turn := ScrollContainer.new()
		turn.name = "CardTurn"
		turn.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		turn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		leaf.add_child(turn)
		turn.add_child(inner)
		inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_card_turn = turn
	else:
		leaf.add_child(inner)
	var top := HBoxContainer.new()
	top.name = "Head"
	top.add_theme_constant_override(&"separation", 12)
	inner.add_child(top)
	_stage_box = PanelContainer.new()
	_stage_box.name = "Picture"
	(_stage_box as PanelContainer).add_theme_stylebox_override(&"panel", _ground())
	_stage_box.custom_minimum_size = Vector2(132, 132)
	_stage_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(_stage_box)
	_head = VBoxContainer.new()
	_head.name = "Words"
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_theme_constant_override(&"separation", 2)
	top.add_child(_head)
	_stage = Stage.new()
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_box.add_child(_stage)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_box.add_child(_picture)
	var sc := ScrollContainer.new()
	sc.name = "TagScroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if shop.one_at_a_time():
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(sc)
	_card = VBoxContainer.new()
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.add_theme_constant_override(&"separation", 3)
	sc.add_child(_card)

	var tray := PanelContainer.new()
	tray.name = "Counter"
	tray.theme_type_variation = &"InnerRecessPanel"
	tray.set_drag_forwarding(Callable(), _can_drop, _dropped)
	v.add_child(tray)
	_tray = tray
	_mid = v
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override(&"separation", 4)
	tray.add_child(tv)
	var piles := HBoxContainer.new()
	piles.add_theme_constant_override(&"separation", 12)
	tv.add_child(piles)
	_piles = piles
	_tray_take = _pile(piles, ScreenWords.w("items.trade_window.you_take"))
	_tray_give = _pile(piles, ScreenWords.w("items.trade_window.you_give"))
	_balance = Label.new()
	_balance.name = "Balance"
	_balance.theme_type_variation = &"HeadingLabel"
	_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_balance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_balance)
	_ask = HBoxContainer.new()
	_ask.name = "HowMany"
	_ask.alignment = BoxContainer.ALIGNMENT_CENTER
	_ask.add_theme_constant_override(&"separation", 8)
	_ask.visible = false
	tv.add_child(_ask)
	_line = Label.new()
	_line.name = "Says"
	_line.theme_type_variation = &"SubtitleLabel"
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_line)
	_acts = Page.WordRow.new()
	_acts.name = "Acts"
	_acts.separation = 8
	v.add_child(_acts)
	return v


static func _ground() -> StyleBox:
	var b := StyleBoxFlat.new()
	b.bg_color = (UiArtT.palette(MATERIAL)["ground"] as Color).darkened(0.35)
	b.set_border_width_all(1)
	b.border_color = Color(UiArtT.accent(MATERIAL), 0.5)
	b.set_content_margin_all(4)
	return b


func _pile(row: Control, title: String) -> HFlowContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override(&"separation", 2)
	row.add_child(v)
	var h := Label.new()
	h.theme_type_variation = &"SectionLabel"
	h.text = title
	v.add_child(h)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 64)
	v.add_child(sc)
	var f := HFlowContainer.new()
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_theme_constant_override(&"h_separation", 4)
	f.add_theme_constant_override(&"v_separation", 4)
	sc.add_child(f)
	return f


## The deal's buttons keep their width beside the balance on a small screen.
func _acts_wide() -> void:
	_acts.custom_minimum_size.x = 0.0
	if small:
		for b: Control in _acts.get_children():
			if b.visible and String(b.name) != "SpareButton":
				_acts.custom_minimum_size.x += b.get_combined_minimum_size().x + 8.0


## A search and an order only over a long list.
func _furnish() -> void:
	for c: Control in [_find, _sort_btn]:
		c.visible = not _tools_up and (_lines >= LONG_LIST or find != "")


## A small screen, or large letters on it: one list at a time beside the card, the kinds on one button, no picture and no
## piles; the row itself says that a thing lies on the counter, and a press on it takes it back.
func _fit_cols() -> void:
	if _stage_box == null or not is_inside_tree():
		return
	var room := Metrics.canvas_size(get_viewport()) / maxf(1.0, Metrics.text_scale(text_scale))
	var was_small := small
	small = room.y <= LOW or room.x < NARROW
	if small != was_small:
		_draw_balance()                   # it says more where the purses over the lists are not in sight
		if _acts.get_child_count() > 0:
			_draw_acts()
	var tight := room.x < 700.0           # and the largest letters on it: no search, no purses over the lists
	var home: Control = _foot if small else _mid
	if _tray.get_parent() != home:
		_tray.reparent(home, false)
		_acts.reparent(home, false)
		_tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_acts.size_flags_horizontal = Control.SIZE_FILL
		_acts.size_flags_vertical = Control.SIZE_SHRINK_END if small else Control.SIZE_FILL      # the foot grows upwards, away from the button
	_foot.visible = small
	_acts.visible = not small or not _ask.visible
	_acts_wide()
	for c: Control in [_purse_hdr, _pack_hdr]:
		c.visible = not tight
	_leaf.size_flags_vertical = Control.SIZE_EXPAND_FILL if small or not shop.one_at_a_time() else Control.SIZE_FILL      # a good has little to say: the counter takes the room
	_leaf.custom_minimum_size.y = 0.0 if small or not shop.one_at_a_time() else STALL_CARD_H * maxf(1.0, Metrics.text_scale(text_scale))
	_tray.size_flags_vertical = Control.SIZE_FILL if small or not shop.one_at_a_time() else Control.SIZE_EXPAND_FILL
	win.title_label.visible = not tight
	if tight != _tools_up:                # the tools stand in the title's place
		_tools_up = tight
		_tools.reparent(win.header_extra if tight else _bar, false)
		win.title_label.get_parent().visible = not tight
		win.header_extra.size_flags_horizontal = Control.SIZE_EXPAND_FILL if tight else Control.SIZE_FILL
	_bar.visible = not tight
	if shop.one_at_a_time() and _tall <= 0.0 and _lines > 0:      # (read once, when he comes to the stall)
		_tall = (STALL_H + (STALL_LEAVES_H if (_tabs.get_meta(&"here", ["all"]) as Array).size() > 1 else 0.0)) * maxf(1.0, Metrics.text_scale(text_scale))
		win.max_size.y = _tall
		win._queue_layout()
	_furnish()
	for c: Control in [_tabs, _stage_box, _piles, _their_hdr, _mine.get_meta(&"hdr")]:
		c.visible = not small
	for c: Control in [_kind_btn, _side_btn]:
		c.visible = small
	if (_tabs.get_meta(&"here", ["all"]) as Array).size() < 2:
		_kind_btn.visible = false
	(_theirs.get_meta(&"side") as Control).visible = not small or not showing_mine
	(_mine.get_meta(&"side") as Control).visible = not small or showing_mine
	for l: Label in [_purse_hdr, _pack_hdr]:
		l.clip_text = not small
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if small else TextServer.AUTOWRAP_OFF
		l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if small else TextServer.OVERRUN_TRIM_ELLIPSIS   # a wrapped line with the dots asks for no height of its own, and stood there as nothing
	if win.subtitle_label != null:
		win.subtitle_label.visible = not small or (shop.one_at_a_time() and not tight)
	_side_btn.text = ScreenWords.w("items.exchange_window.for_sale" if showing_mine else "items.exchange_window.your_pack")
	var j := _acts.get_node_or_null(^"SpareButton") as Button
	if j != null:
		j.visible = not small and not shop.one_at_a_time()
	_line.visible = not _ask.visible and (not small or _line.has_meta(&"complaint"))
	_balance.visible = not _ask.visible and (not small or not _line.has_meta(&"complaint"))


func _first() -> Control:
	if shop.one_at_a_time() and _focus != "" and _pick != null:      # a line is framed: the keys begin on the deal's button
		var b := _acts.get_node_or_null(^"ActButton") as Button
		if b != null and b.is_visible_in_tree():
			return b
	for r: Dictionary in _their_rows + _my_rows:
		if is_instance_valid(r["row"]) and (r["row"] as Control).is_visible_in_tree():
			return r["row"]
	return win.close_button


## The back key takes the question away first, then what is typed, then the window.
func _back() -> void:
	if _ask.visible:
		_shut_ask()
	else:
		close()


# ------------------------------------------------------------------------------------------- the two lists

func refresh() -> void:
	var k := shop.heading()
	win.set_title(String(k["title"]).substr(0, 1).to_upper() + String(k["title"]).substr(1), String(k["says"]) if shop.one_at_a_time() else session.settlement_name(shop.place))      # the keeper's first word on top
	_their_hdr.text = ScreenWords.w("items.exchange_window.for_sale")
	if _line.text == "" and not shop.one_at_a_time():
		_line.text = String(k["says"])
	give = give.filter(func(i: int) -> bool: return shop.thing(i) != null)
	take = take.filter(func(it: ItemModel) -> bool: return it in shop.stock)
	if _pick != null and not (_pick in shop.stock) and shop.thing(_pick.item_id) == null:
		_pick = null
	_relist()


func _relist() -> void:
	var keep := _focus if _find == null or not _find.has_focus() else ""
	_socks.clear()
	for g: GridContainer in [_theirs, _mine]:
		for c in g.get_children():
			g.remove_child(c)
			c.queue_free()
	var all_theirs := _their_piles()
	var all_mine := _my_piles()
	_lines = all_theirs.size() + (0 if shop.one_at_a_time() else all_mine.size())      # at a stall his wares alone count: one sack of grain needs no leaves, however much the other carries
	_draw_tabs(all_theirs, all_mine)
	_their_rows = _show(_theirs, all_theirs, ScreenWords.w("items.exchange_window.nothing_more"))
	_my_rows = _show(_mine, all_mine, ScreenWords.w("items.trade_window.nothing_of_that_kind"))
	_sort_btn.text = ScreenWords.w({"kind": "items.trade_window.by_kind", "name": "items.trade_window.by_name", "price": "items.trade_window.by_price", "weight": "items.trade_window.by_weight"}[sort])
	if keep != "":
		var to: Control = _socks[keep] if _socks.has(keep) else _first()
		if to.is_inside_tree():
			to.grab_focus()
	_furnish()
	_touch()


## Alike things at one price are one line. The key names the first of them by its place on the boards.
func _their_piles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at := {}
	for i in shop.stock.size():
		var it := shop.stock[i]
		var key := shop.pile_key(it)
		var cost := shop.ask(it)
		if key != "":
			key += "|%d|%s" % [cost, shop.was_mine(it)]
			if at.has(key):
				((out[int(at[key])])["items"] as Array).append(it)
				continue
			at[key] = out.size()
		out.append({"key": "their:%d" % i, "items": [it], "price": cost, "no": shop.withheld(it)})
	return out


func _my_piles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for its: Array in shop.my_piles():
		var no := shop.refuses(its[0], true)
		var pay := shop.pays(its[0]) if no == "" else 0
		var twin := out.filter(func(p: Dictionary) -> bool:       # loaves of one name and one price are one line, whatever the baker's hand
			return GearCatalog.kind(its[0]) == &"food" and GearCatalog.title(p["items"][0]) == GearCatalog.title(its[0]) and int(p["price"]) == pay and String(p["no"]) == no)
		if not twin.is_empty():
			(twin[0]["items"] as Array).append_array(its)
			continue
		out.append({"key": "mine:%d" % (its[0] as ItemModel).item_id, "items": its, "price": pay, "no": no})
	return out


func _in_tab(it: ItemModel, id: String) -> bool:
	if id == "back":
		return shop.was_mine(it)
	return id == "all" or GearCatalog.kind(it) in (KINDS[id] as Array)


func _draw_tabs(a: Array[Dictionary], b: Array[Dictionary]) -> void:
	var here: Array[String] = ["all"]
	for id: String in KINDS.keys() + ["back"]:
		if id != "all" and (a + b).any(func(p: Dictionary) -> bool: return _in_tab(p["items"][0], id)):
			here.append(id)
	if shop.one_at_a_time() and (here.size() == 2 or _lines < LONG_LIST):      # nothing but goods, or few of them: no leaves to turn
		here = ["all"]
	if not tab in here:
		tab = "all"
	if _tabs.get_meta(&"here", []) != here:
		_tabs.set_meta(&"here", here)
		for c in _tabs.get_children():
			_tabs.remove_child(c)
			c.queue_free()
		for id: String in here:
			var t := Button.new()
			t.name = "Kind_" + id
			t.text = ScreenWords.w({"all": "items.trade_window.all", "weapons": "items.trade_window.weapons", "armour": "items.trade_window.armour", "clothes": "items.trade_window.clothes",  # theme-lint: ok (key of a word)
				"goods": "items.trade_window.goods", "food": "items.trade_window.food", "other": "items.trade_window.other", "back": "items.trade_window.sold_to_him"}[id])
			t.pressed.connect(func() -> void: _to_tab(id))
			_tabs.add_child(t)
	for c in _tabs.get_children():
		if String(c.name) == "Kind_" + tab:
			_kind_btn.text = (c as Button).text
		(c as Button).theme_type_variation = &"PrimaryButton" if String(c.name) == "Kind_" + tab else &""
		(c as Button).disabled = here.size() < 2
	_tabs.modulate.a = 1.0 if here.size() > 1 else 0.0      # one leaf: nothing to turn, and the tools keep their place
	_kind_btn.visible = small and here.size() > 1


func _to_tab(id: String) -> void:
	tab = id
	_focus = ""
	_relist()


func _step_tab(d: int) -> void:
	var here: Array = _tabs.get_meta(&"here", ["all"])
	_to_tab(here[wrapi(here.find(tab) + d, 0, here.size())])
	_first().grab_focus()


func _show(g: GridContainer, piles: Array[Dictionary], bare: String) -> Array[Dictionary]:
	var out := piles.filter(func(p: Dictionary) -> bool:
		return _in_tab(p["items"][0], tab) and (find == "" or GearCatalog.title(p["items"][0]).to_lower().contains(find)))
	var kinds: Array = GearCatalog.doc()["words"]["kinds"].keys()
	var rank := func(p: Dictionary) -> Array:
		var it: ItemModel = p["items"][0]
		var nm := GearCatalog.title(it).to_lower()
		match sort:
			"name": return [nm, 0]
			"price": return [-int(p["price"]), nm]
			"weight": return [-shop.kilos(it), nm]
		return [kinds.find(String(GearCatalog.kind(it))), nm]
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var a: Array = rank.call(x)
		var b: Array = rank.call(y)
		return a[0] < b[0] if a[0] != b[0] else (a[1] < b[1] if a[1] != b[1] else String(x["key"]) < String(y["key"])))
	for p: Dictionary in out:
		var it: ItemModel = p["items"][0]
		var key := String(p["key"])
		var mine := key.begins_with("mine")
		var r := Row.new(key, text_scale)
		r.show_item(it)
		r.tooltip_text = ""
		r.words = GearCatalog.title(it)
		if GearCatalog.kind(it) in [&"weapon", &"shield", &"armour"] and out.any(func(o: Dictionary) -> bool: return o != p and GearCatalog.title(o["items"][0]) == r.words and GearCatalog.band(o["items"][0]) != GearCatalog.band(it)):  # theme-lint: ok (item kind token)
			r.words += ", " + ScreenWords.w(ItemCard.BAND_WORDS[GearCatalog.band(it)])      # two lines of one name: what tells them apart
		r.price = str(p["price"]) if String(p["no"]) == "" else ""
		r.weight = ScreenWords.w("items.trade_window.kilos", {"n": _kg(shop.kilos(it))}) if shop.kilos(it) >= 0.05 else ""
		r.worn = mine and gear.slot_of(it.item_id) != ""
		r.quiet = String(p["no"]) != ""
		r.chosen = it == _pick
		r.hint = ScreenWords.w("items.trade_window.past_purse") if mine and shop.past_purse(it) else ""
		r.instead = [ScreenWords.w("items.trade_window.on_counter"), shop.refuses_short(it, true) if r.quiet else ""]
		p["row"] = r
		_socks[key] = r
		r.focus_entered.connect(func() -> void:
			_focus = key
			_choose(it, mine))
		r.mouse_entered.connect(func() -> void:
			_point_at(r, it, mine)
			if planted_passing_chooses and not (give.is_empty() and take.is_empty()):      # tests only
				give.assign([it.item_id] if mine else [])
				take.assign([] if mine else [it]))
		r.pressed.connect(func() -> void: lay(key, 1))
		r.asked.connect(func(what: StringName, _s: ItemSocket) -> void:
			if what == &"drop":
				strike()
			else:
				ask_how_many(key))
		g.add_child(r)
	if out.is_empty():
		g.add_child(Page.empty_state(Page.line(bare, "SubtitleLabel")))
	return out


static func _kg(v: float) -> String:
	return "%.1f" % v if v < 10.0 and absf(v - roundf(v)) > 0.05 else "%.0f" % v


func _pile_of(key: String) -> Dictionary:
	for p: Dictionary in _my_rows if key.begins_with("mine") else _their_rows:
		if String(p["key"]) == key:
			return p
	return {}


func _on_counter(it: ItemModel) -> bool:
	return it in take or it.item_id in give and shop.thing(it.item_id) == it


func _loose(p: Dictionary) -> Array:
	return (p["items"] as Array).filter(func(it: ItemModel) -> bool: return not _on_counter(it))


# ------------------------------------------------------------------------------------------- the counter

## Lays `n` of a line on the counter. A thing he will not have stays where it is, and he says why.
func lay(key: String, n := 1) -> int:
	var p := _pile_of(key)
	if p.is_empty():
		return 0
	_choose(p["items"][0], key.begins_with("mine"))
	if String(p["no"]) != "":
		_say(String(p["no"]))
		return 0
	var loose := _loose(p)
	if loose.is_empty():                 # all of them lie there: a press on the line takes them back
		for it: ItemModel in p["items"]:
			if _on_counter(it):
				lift(it, true)
		return 0
	for i in mini(n, loose.size()):
		if key.begins_with("mine"):
			give.append((loose[i] as ItemModel).item_id)
		else:
			take.append(loose[i])
	_touch()
	return mini(n, loose.size())


func lift(it: ItemModel, all := false) -> void:
	var alike := func(o: ItemModel) -> bool: return o == it or (all and shop.pile_key(o) != "" and shop.pile_key(o) == shop.pile_key(it))
	if it in take:
		take = take.filter(func(o: ItemModel) -> bool: return not alike.call(o))
	else:
		give = give.filter(func(i: int) -> bool: return not alike.call(shop.thing(i)))
	_touch()


func clear_counter() -> void:
	give.clear()
	take.clear()
	_touch()


## What a man would call the lumber in his pack: arms and armour he neither wears nor has to hand, worth no more than what
## he wears in their place. It is only laid on the counter; the deal is his to make.
func spare_things() -> Array[int]:
	var out: Array[int] = []
	for p: Dictionary in _my_piles():
		for it: ItemModel in p["items"]:
			if String(p["no"]) != "" or not GearCatalog.kind(it) in [&"weapon", &"shield", &"armour"] or it.promoted or it.custom_name != "":  # theme-lint: ok (item kind token)
				continue
			if gear.slot_of(it.item_id) != "" or gear.quick_cell_of(it.item_id) != 0 or it.item_id in give:
				continue
			var worn := gear.rival_of(it)
			if worn != null and worn != it and GearCatalog.price_cp(it) <= GearCatalog.price_cp(worn):
				out.append(it.item_id)
	return out


## The one thing he looks at, as the two sides of a deal.
func _one(_mine_side: bool) -> Array[int]:
	var out: Array[int] = []
	if _pick != null and _pick_mine:
		out.append(_pick.item_id)
	return out


func _one_of_his() -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	if _pick != null and not _pick_mine:
		out.append(_pick)
	return out


## Frames the line whose goods these are (ItemModel.base_id), and lets the deal's button have the keys: one press buys one.
func frame(base_id: String, mine := false) -> bool:
	for p: Dictionary in _my_rows if mine else _their_rows:
		if (p["items"][0] as ItemModel).base_id == base_id:
			showing_mine = mine
			_focus = String(p["key"])
			_choose(p["items"][0], mine)
			_fit_cols()
			(_acts.get_node(^"ActButton") as Button).grab_focus.call_deferred()
			_bring_up.call_deferred(_focus)
			return true
	return false


## A framed line stands whole in its list.
func _bring_up(key: String) -> void:
	var stands := 0
	for _i in 40:                    # (the list has its height only when the columns are fitted, and a line with a long name grows when it is drawn)
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not is_inside_tree() or _focus != key or not is_instance_valid(_socks.get(key)):
			return
		var at: Node = (_socks[key] as Control).get_parent()
		while at != null and not at is ScrollContainer:
			at = at.get_parent()
		if at != null:
			stands = stands + 1 if (at as Control).get_global_rect().grow(0.5).encloses((_socks[key] as Control).get_global_rect()) else 0
			if stands > 3:              # it has stood whole for some frames: the list is his again
				return
			(at as ScrollContainer).ensure_control_visible(_socks[key])


func strike() -> Dictionary:
	if give.is_empty() and take.is_empty():
		if not shop.one_at_a_time() or _pick == null:
			return {"ok": false}
		give = _one(true)
		take = _one_of_his()
	var of := _pick.base_id if _pick != null else ""
	var of_mine := _pick_mine
	var r := shop.deal(give.duplicate(), take.duplicate())
	if not bool(r["ok"]):
		_say(String(r["error"]))
		_draw_balance()
		return r
	give.clear()
	take.clear()
	var net := int(r["net_cp"])
	_line.text = GearCatalog.word("sold") % VoiceWords.money(net) if net > 0 and int(r["cost_cp"]) == 0 else (GearCatalog.word("bought") % VoiceWords.money(-net) if net < 0 and int(r["get_cp"]) == 0 else ScreenWords.w("items.trade_window.done"))
	if String(r.get("said", "")) != "":
		_line.text = String(r["said"])
	changed.emit()
	refresh()
	if shop.one_at_a_time() and of != "":      # he goes on from the same line: another press, another measure
		frame(of, of_mine)
	return r


## (The one thing looked at, bought or sold by itself: what the old window's button did.)
func act() -> Dictionary:
	if _pick == null:
		return {"ok": false}
	give.assign([_pick.item_id] if _pick_mine else [])
	take.assign([] if _pick_mine else [_pick])
	return strike()


func verb() -> String:
	return ScreenWords.w("items.trade_window.deal")


func ask_how_many(key: String) -> void:
	var p := _pile_of(key)
	var n := _loose(p).size() if not p.is_empty() else 0
	if n < 2 or String(p["no"]) != "":
		lay(key, 1)
		return
	_ask_of = {"key": key}
	for c in _ask.get_children():
		_ask.remove_child(c)
		c.queue_free()
	var l := Label.new()
	l.text = ScreenWords.w("items.trade_window.how_many", {"n": n})
	_ask.add_child(l)
	for step: Array in [[&"Fewer", "-", -1], [&"More", "+", 1]]:
		var b := Button.new()
		b.name = step[0]
		b.text = step[1]
		b.custom_minimum_size = Vector2(40, 0)
		b.pressed.connect(func() -> void: _ask_count(_asked() + int(step[2])))
		_ask.add_child(b)
		if step[0] == &"Fewer":
			_ask_most = n
			_ask_n = LineEdit.new()
			_ask_n.name = "Count"
			_ask_n.text = "1"
			_ask_n.max_length = str(n).length()
			_ask_n.alignment = HORIZONTAL_ALIGNMENT_CENTER
			_ask_n.add_theme_constant_override(&"minimum_character_width", 3)
			_ask_n.text_submitted.connect(func(_t: String) -> void: _asked_done.call_deferred())
			_ask_n.gui_input.connect(func(e: InputEvent) -> void:
				var turned := InputBinder.pointer_press(e)
				if turned in [&"wheel_up", &"wheel_down"]:
					_ask_count(_asked() + (1 if turned == &"wheel_up" else -1))
					_ask_n.accept_event())
			_ask.add_child(_ask_n)
	var every := Button.new()
	every.name = "All"
	every.text = ScreenWords.w("items.trade_window.all_of_them")
	every.pressed.connect(func() -> void:
		_ask_count(n)
		_asked_done())
	_ask.add_child(every)
	var ok := Button.new()
	ok.name = "LayDown"
	ok.text = ScreenWords.w("items.trade_window.lay_down")
	ok.theme_type_variation = &"PrimaryButton"
	ok.pressed.connect(_asked_done)
	_ask.add_child(ok)
	_ask.visible = true
	_balance.visible = false
	_line.visible = false
	_fit_cols()
	(_ask.get_node("More") as Button).grab_focus.call_deferred()


func _asked() -> int:
	return clampi(_ask_n.text.to_int(), 1, _ask_most)


func _ask_count(n: int) -> void:
	_ask_n.text = str(clampi(n, 1, _ask_most))


func _asked_done() -> void:
	if not _ask.visible:
		return
	var n := _asked()
	_shut_ask()
	lay(String(_ask_of["key"]), n)


func _shut_ask() -> void:
	_ask.visible = false
	_balance.visible = true
	_fit_cols()
	var key := String(_ask_of.get("key", ""))
	if _socks.has(key):
		(_socks[key] as Control).grab_focus()


## Everything the counter changes, with the lists left standing where they were scrolled.
func _touch() -> void:
	for p: Dictionary in _their_rows + _my_rows:
		var r: Row = p["row"]
		var n := _loose(p).size()
		if r.left != n:
			r.left = n
			if shop.one_at_a_time() and String(p["no"]) == "" and n > 0:      # each measure moves the price a little: the line says what the next one costs
				var laid := (p["items"] as Array).size() - n
				r.price = str(shop.pays(p["items"][0], laid) if String(p["key"]).begins_with("mine") else shop.ask_next(p["items"][0], laid))
			r.queue_redraw()
	for f: HFlowContainer in [_tray_give, _tray_take]:
		for c in f.get_children():
			f.remove_child(c)
			c.queue_free()
	var mine: Array[ItemModel] = []
	for i in give:
		mine.append(shop.thing(i))
	_fill_pile(_tray_give, mine, true)
	_fill_pile(_tray_take, take, false)
	_draw_card()
	_draw_acts()
	_draw_balance()
	_fit_cols()
	_lead_to_the_deal()


## With something on the counter the arrows go from either list straight to the deal; with nothing there, across to the other list.
func _lead_to_the_deal() -> void:
	var b := _acts.get_node(^"ActButton") as Button
	var to := NodePath() if b.disabled else b.get_path()
	for p: Dictionary in _their_rows:
		(p["row"] as Control).focus_neighbor_right = to
	for p: Dictionary in _my_rows:
		(p["row"] as Control).focus_neighbor_left = to


func _fill_pile(f: HFlowContainer, things: Array[ItemModel], mine: bool) -> void:
	var at := {}
	for it: ItemModel in things:
		var key := shop.pile_key(it)
		if key != "" and at.has(key):
			(at[key] as ItemSocket).count += 1
			continue
		var s := ItemSocket.new("tray:%d" % f.get_child_count(), 56.0)
		s.show_item(it)
		s.name = "Laid%d" % f.get_child_count()
		if key != "":
			at[key] = s
		s.pressed.connect(func() -> void: lift(it))
		s.asked.connect(func(_w: StringName, _s: ItemSocket) -> void: lift(it, true))
		s.mouse_entered.connect(func() -> void: _point_at(s, it, mine))
		s.focus_entered.connect(func() -> void: _choose(it, mine))
		f.add_child(s)


func _draw_balance() -> void:
	var purse := session.purse.coin(slot)
	var led := gear.ledger
	var kg := float(led.slot_state(slot).get("encumbrance_kg", 0.0))
	var after := kg
	for it: ItemModel in take:
		after += shop.kilos(it)
	for i in give:
		after -= shop.kilos(shop.thing(i))
	_purse_hdr.text = shop.purses()
	_pack_hdr.text = ScreenWords.w("items.trade_window.my_purse", {"money": VoiceWords.money(purse), "kg": _kg(maxf(0.0, after)), "most": _kg(ItemLedger.CARRY_CAPACITY_KG)})
	var b := _acts.get_node_or_null("ActButton") as Button
	if give.is_empty() and take.is_empty():
		_balance.text = ScreenWords.w("items.trade_window.bare_counter")
		if small:                         # why the button stands still, and whose purse the list in sight is bought from
			_balance.text += " " + ScreenWords.w("items.trade_window.he_has" if showing_mine else "items.trade_window.you_have", {"money": VoiceWords.money(shop.left_for(_pick) if showing_mine else purse)})
		if b != null:
			b.disabled = true
			b.text = verb()
			if shop.one_at_a_time() and _pick != null:
				var one := shop.offer(_one(true), _one_of_his())
				b.disabled = not bool(one["ok"])
				b.text = ScreenWords.w("items.stall.sell_one" if _pick_mine else "items.stall.buy_one")
				_balance.text = String(one["error"]) if b.disabled else ScreenWords.w("items.trade_window.he_pays" if _pick_mine else "items.trade_window.you_pay", {"money": VoiceWords.money(absi(int(one["net_cp"])))})
		return
	var o := shop.offer(give, take)
	var net := int(o["net_cp"]) if o.has("net_cp") else 0
	if net > 0:
		_balance.text = ScreenWords.w("items.trade_window.he_pays", {"money": VoiceWords.money(net)})
	elif net < 0:
		_balance.text = ScreenWords.w("items.trade_window.you_pay", {"money": VoiceWords.money(-net)})
	else:
		_balance.text = ScreenWords.w("items.trade_window.even")
	if b != null:
		b.text = verb()
		b.disabled = not bool(o["ok"])
	if String(o.get("error", "")) != "":
		_line.text = String(o["error"])
		_line.set_meta(&"complaint", true)
	elif _line.has_meta(&"complaint"):
		_line.remove_meta(&"complaint")
		_line.text = ScreenWords.w("items.trade_window.fair")


func _draw_acts() -> void:
	if _acts.get_child_count() == 0:
		var b := Button.new()
		b.name = "ActButton"
		b.theme_type_variation = &"PrimaryButton"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = verb()
		b.pressed.connect(func() -> void: strike())
		_acts.add_child(b)
		var c := Button.new()
		c.name = "ClearButton"
		c.text = ScreenWords.w("items.trade_window.take_back")
		c.pressed.connect(clear_counter)
		_acts.add_child(c)
		for e: Dictionary in shop.also():
			if bool(e.get("deal", false)):
				_acts.add_child(_else_button(e))
		var j := Button.new()
		j.name = "SpareButton"
		j.text = ScreenWords.w("items.trade_window.spare")
		j.pressed.connect(func() -> void:
			give.append_array(spare_things())
			_line.text = ScreenWords.w("items.trade_window.spare_said")
			_touch())
		_acts.add_child(j)
		for on: Signal in [j.mouse_entered, j.focus_entered]:      # what he means by spare, before he presses it
			on.connect(func() -> void:
				if not _line.has_meta(&"complaint"):
					_line.text = ScreenWords.w("items.trade_window.spare_none" if spare_things().is_empty() else "items.trade_window.spare_tip"))
	(_acts.get_node("ClearButton") as Button).disabled = give.is_empty() and take.is_empty()
	(_acts.get_node("SpareButton") as Button).disabled = spare_things().is_empty()
	(_acts.get_node("SpareButton") as Button).visible = not small and not shop.one_at_a_time()
	var hag := _acts.get_node_or_null(^"Also_haggle") as Button
	if hag != null:              # one of the two has something to do: talk of the price before, clear the counter after
		var bare := give.is_empty() and take.is_empty()
		var clear := _acts.get_node("ClearButton") as Button
		if (hag if not bare else clear).has_focus():
			(_acts.get_node("ActButton") as Button).grab_focus()
		hag.visible = bare
		clear.visible = not bare
	_acts_wide()


## The pointer over a thing does what the keys do on it: the keys go on from there. (Not while he types a name, and not for a
## line half out of sight, which the list would jump to.)
func _point_at(s: Control, it: ItemModel, mine: bool) -> void:
	_choose(it, mine)
	var well := s.get_parent()
	while well != null and not well is ScrollContainer:
		well = well.get_parent()
	if not _find.has_focus() and not _ask.visible and (well == null or (well as Control).get_global_rect().encloses(s.get_global_rect())):
		s.grab_focus()


func _choose(it: ItemModel, mine: bool) -> void:
	if it == _pick:
		return
	_pick = it
	_pick_mine = mine
	for key: String in _socks:
		var s: ItemSocket = _socks[key]
		if is_instance_valid(s) and s.chosen != (s.item == it):
			s.chosen = s.item == it
			s.queue_redraw()
	_draw_card()
	if shop.one_at_a_time() and give.is_empty() and take.is_empty() and _acts.get_child_count() > 0:
		_draw_balance()


func _say(line: String) -> void:
	if line != "":
		_line.text = line
		_line.set_meta(&"complaint", true)
		_fit_cols()


func _draw_card() -> void:
	if _card_turn != null:
		_card_turn.scroll_vertical = 0
	for box: Control in [_card, _head]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var modelled: bool = _stage.call(&"shows", _pick)
	_stage.visible = modelled
	_picture.visible = not modelled
	_picture.texture = GearIcon.tex(GearIcon.key_of(_pick)) if _pick != null else null
	_stage.call(&"show_thing", _pick)
	if _pick == null:
		_card.add_child(Page.empty_state(Page.line(ScreenWords.w("items.trade_window.look"), "SubtitleLabel")))
		return
	var note := ""
	var price := ""
	if _pick_mine:
		var no := shop.refuses(_pick, true)
		price = GearCatalog.word("gives") % VoiceWords.money(shop.pays(_pick)) if no == "" else ""
		note = no if no != "" else shop.why(_pick, true)
		if no == "" and shop.past_purse(_pick) and not shop.one_at_a_time():      # (at a stall it stands by the button)
			note = ScreenWords.w("items.trade_window.past_purse_why", {"money": VoiceWords.money(shop.left_for(_pick))})
	else:
		var laid := take.filter(func(i: ItemModel) -> bool: return shop.pile_key(i) != "" and shop.pile_key(i) == shop.pile_key(_pick)).size() if shop.one_at_a_time() else 0
		price = ScreenWords.w("items.trade_window.he_asks", {"money": VoiceWords.money(shop.ask_next(_pick, laid))})
		note = shop.why(_pick, false)
		if shop.withheld(_pick) != "":
			price = ""
			note = shop.withheld(_pick)
	if shop.one_at_a_time() and small:      # the foot says it
		price = ""
	ItemCard.fill(_card, _pick, {"rival": gear.rival_of(_pick), "slot": slot, "price": price, "why": note, "ledger": gear.ledger, "head": _card if small else _head, "tight": small})


func _can_drop(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and String((data as Dictionary).get("kind", "")) == "thing" and String((data as Dictionary)["from"]).contains(":")


func _dropped(_at: Vector2, data: Variant) -> void:
	var from := String((data as Dictionary)["from"])
	if from.begins_with("tray"):
		lift(((data as Dictionary)["socket"] as ItemSocket).item)
	else:
		lay(from, 1)
