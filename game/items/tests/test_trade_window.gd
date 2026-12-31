extends SceneTree
## The trade window (ui/items/trade_window.gd) and the counter behind it (ItemTrade.offer / deal), on a real session and
## ledger with no scene; everything on the window by real mouse and key events sent through the root viewport.
##   TC1  goods against goods and coin: the balance is what each thing costs one by one, the purse moves by it, once
##   TC2  a thing sold is had back for the same coin until he leaves, and leaves no trace in the keeper's purse
##   TC3  neither side pays what it has not: his day's purse, my purse; a refused deal moves nothing
##   TC4  no round of selling and having back ends with more coin or goods than it began
##   TW1  one click lays one down, a click on the counter takes it back, and looking about moves nothing
##   TW2  Shift and a click ask how many, and that many go down
##   TW3  kinds, search and order; every row says its price
##   TW4  the deal by its button; "clear" clears; Esc closes
##   TW5  the spare gear is laid down, never what he wears, has on the bar or is better than what he wears
##   PLANT (TRADE_PLANT=1) the old window's fault, looking is choosing: TW1 must go red
##   godot --headless --path game --script res://items/tests/test_trade_window.gd

const U := preload("res://people/tests/t_util.gd")
const Mouse := preload("res://polish/mouse_reach_audit.gd")
const Trade := preload("res://ui/items/trade_window.gd")

var u: RefCounted
var s: ValleySession
var g: PlayerGear


func _initialize() -> void:
	_go.call_deferred()


func _frames(n := 3) -> void:
	for _i in n:
		await process_frame


func _make(base: String, salt := 0) -> ItemModel:
	var led := g.ledger
	var it := GearMaker.make(led.data, base, GearMaker.context(s, int(led.slot_state(0)["person_id"]), "middling", salt))
	it.display_name = it.display_name if base != "bread" else "Heel of bread"
	g.take_new(it, false)
	return it


func _coin() -> int:
	return s.purse.reconcile(0)


func _ids(a: Array) -> Array[int]:
	var o: Array[int] = []
	o.assign(a)
	return o


func _things(a: Array) -> Array[ItemModel]:
	var o: Array[ItemModel] = []
	o.assign(a)
	return o


func _go() -> void:
	PlayerController._ensure_actions()
	u = U.new("trade_window")
	var c := CreatorRules.default_creator()
	c["discipline"] = "blade"
	s = ValleySession.new()
	var bo := s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 2, "creator": CreatorRules.finalize(c), "player_slots": [0]})
	u.check(bool(bo.get("ok", false)), "boot", bo.get("error", ""))
	g = PlayerGear.of(s, 0)
	s.surfaces.credit_coin(0, 400)
	_coin()
	_counter()
	await _window()
	quit(u.finish())


func _counter() -> void:
	var t := ItemTrade.open(s, 0, "smith")
	var a := _make("wpn.short.dagger", 1)
	var b := _make("wpn.short.dagger", 2)
	var want: ItemModel = t.stock[0]
	var cost := t.ask(want)
	var alone := t.pays(a)
	var o := t.offer(_ids([a.item_id, b.item_id]), _things([want]))
	u.check(int(o["cost_cp"]) == cost and int(o["get_cp"]) == alone + t.pays(b, 1) and t.pays(b, 1) <= alone, "TC1 the second of a make fetches no more than the first", o)
	var c0 := _coin()
	var n0 := t.stock.size()
	var r := t.deal(_ids([a.item_id, b.item_id]), _things([want]))
	u.check(bool(r["ok"]) and _coin() == c0 + int(o["net_cp"]) and t.stock.size() == n0 + 1 and g.item(a.item_id) == null and want in g.ledger.list_items(0),
		"TC1 the purse moves by the balance, and each thing lies on the other side", [c0, _coin(), o["net_cp"]])
	var again := t.deal(_ids([a.item_id]), _things([]))
	u.check(not bool(again["ok"]) and _coin() == c0 + int(o["net_cp"]), "TC1 what is gone cannot be sold twice")

	t = ItemTrade.open(s, 0, "smith")
	var d := _make("wpn.short.dagger", 3)
	var paid0 := t.paid_today()
	c0 = _coin()
	var got := int(t.deal(_ids([d.item_id]), _things([]))["net_cp"])
	var back: Array = t.stock.filter(func(i: ItemModel) -> bool: return t.was_mine(i) and i.item_id == d.item_id)
	u.check(back.size() == 1 and t.ask(back[0]) == got, "TC2 he asks for it what he gave", [got, t.ask(back[0]) if not back.is_empty() else -1])
	t.deal(_ids([]), _things(back))
	u.check(_coin() == c0 and t.paid_today() == paid0, "TC2 and his purse for the day is as it was", [paid0, t.paid_today()])
	var left := ItemTrade.open(s, 0, "smith")
	var mine: Array = left.stock.filter(func(i: ItemModel) -> bool: return left.was_mine(i))
	u.check(mine.is_empty() or left.ask(mine[0]) > left.pays(mine[0]), "TC2 when he comes in again it is stock like any other")

	t = ItemTrade.open(s, 0, "smith")
	var dear: ItemModel = t.stock[0]
	for it: ItemModel in t.stock:
		if t.ask(it) > t.ask(dear):
			dear = it
	c0 = _coin()
	s.surfaces.credit_coin(0, -(c0 - 1))
	_coin()
	var no := t.deal(_ids([]), _things([dear]))
	u.check(not bool(no["ok"]) and String(no["error"]) != "" and _coin() == 1 and dear in t.stock, "TC3 no coin, no goods, and he says what is short", no.get("error"))
	s.surfaces.credit_coin(0, c0 - 1)
	_coin()
	var heap: Array = []
	for i in 14:
		heap.append(_make("wpn.heavy.great_axe", 20 + i).item_id)
	var much := t.offer(_ids(heap), _things([]))
	c0 = _coin()
	var refused := t.deal(_ids(heap), _things([]))
	u.check(int(much["out_cp"]) > t.day_purse() and not bool(refused["ok"]) and _coin() == c0 and g.item(int(heap[0])) != null, "TC3 more than his day's purse he does not pay, and nothing has moved", much)

	t = ItemTrade.open(s, 0, "smith")
	var whole := func() -> Array:
		return [_coin(), g.ledger.list_items(0).size(), t.paid_today()]
	var before: Array = whole.call()
	for _k in 5:
		t.deal(_ids([heap[0]]), _things([]))
		var b2 := t.stock.filter(func(i: ItemModel) -> bool: return t.was_mine(i) and i.base_id == "wpn.heavy.great_axe")
		if b2.is_empty():
			break
		t.deal(_ids([]), _things([b2[0]]))
		heap[0] = (b2[0] as ItemModel).item_id
	u.check(whole.call() == before, "TC4 sold and had back five times: he stands where he stood", [before, whole.call()])
	for i: int in heap:
		g.ledger.remove_item(0, i)


func _at(c: Control) -> Vector2:
	return Mouse.seen_rect(c).get_center()


func _click(c: Control, shift := false) -> void:
	if not await Mouse.bring(root, c):
		u.check(false, "the wheel brings it up", c)
	await Mouse.click(root, _at(c), MOUSE_BUTTON_LEFT, shift)
	await _frames()


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e, true)
		await process_frame


func _window() -> void:
	for i in 5:
		_make("bread", 40 + i)
	var w: ExchangeWindow = Trade.new()
	w.shop = ItemTrade.open(s, 0, "market")
	w._start(root, s, 0, 1.0)
	await _frames(6)
	var tw := w as Trade
	var planted := OS.get_environment("TRADE_PLANT") == "1"
	var their: Array[Dictionary] = tw._their_rows
	u.check(their.size() >= 3 and tw._my_rows.size() >= 2, "TW1 both sides have their lists", [their.size(), tw._my_rows.size()])
	var first: Control = their[0]["row"]
	var second: Control = their[1]["row"]
	var thing: ItemModel = their[0]["items"][0]
	await _click(first)
	u.check(tw.take == _things([thing]), "TW1 one click lays one on the counter", tw.take.size())
	Mouse.motion(root, _at(second))
	await _frames()
	if planted:
		tw.take.assign([tw._pick])
	var deal := tw._acts.get_node("ActButton") as Button
	u.check(tw.take == _things([thing]) and tw._pick == their[1]["items"][0] and not deal.disabled, "TW1 to look at another moves nothing on the counter")
	await _click(tw._tray_take.get_child(0))
	u.check(tw.take.is_empty() and deal.disabled, "TW1 a click on the counter takes it back")

	var bread := tw._my_rows.filter(func(p: Dictionary) -> bool: return (p["items"] as Array).size() >= 5)
	if u.check(bread.size() == 1, "TW2 five loaves are one line", tw._my_rows.map(func(p: Dictionary) -> int: return (p["items"] as Array).size())):
		var row: Control = bread[0]["row"]
		await _click(row, true)
		u.check(tw._ask.visible and tw.give.is_empty(), "TW2 Shift and a click ask how many")
		await _click(tw._ask.get_node("More"))
		await _click(tw._ask.get_node("More"))
		await _click(tw._ask.get_node("LayDown"))
		u.check(tw.give.size() == 3 and not tw._ask.visible and int(row.get(&"left")) == (bread[0]["items"] as Array).size() - 3, "TW2 three go down, and the line says how many are left", tw.give.size())

	var said := true
	for p: Dictionary in tw._their_rows:
		said = said and String((p["row"] as Control).get(&"price")) == str(tw.shop.ask(p["items"][0]))
	u.check(said, "TW3 every thing of theirs says its price")
	var food := tw._tabs.get_node_or_null("Kind_food") as Control
	if u.check(food != null, "TW3 food has a leaf of its own"):
		await _click(food)
		u.check(not tw._their_rows.is_empty() and tw._their_rows.all(func(p: Dictionary) -> bool: return GearCatalog.kind(p["items"][0]) in [&"food", &"potion"]), "TW3 and there is only food on it")
		await _click(tw._tabs.get_node("Kind_all") as Control)
	await _click(tw._find)
	var nm := GearCatalog.title(tw._their_rows[0]["items"][0]).to_lower()
	for i in mini(4, nm.length()):
		var e := InputEventKey.new()
		e.unicode = nm.unicode_at(i)
		e.keycode = (nm.unicode_at(i) - 32) as Key if nm[i] >= "a" and nm[i] <= "z" else KEY_SPACE
		e.pressed = true
		root.push_input(e, true)
	await _frames()
	u.check(not tw._their_rows.is_empty() and tw._their_rows.all(func(p: Dictionary) -> bool: return GearCatalog.title(p["items"][0]).to_lower().contains(nm.left(4))), "TW3 four letters and only their names are left", tw.find)
	tw._find.clear()
	tw._find.text_changed.emit("")
	await _frames()
	await _click(tw._sort_btn)
	await _click(tw._sort_btn)
	var costs := tw._their_rows.map(func(p: Dictionary) -> int: return int(p["price"]))
	var down := costs.duplicate()
	down.sort()
	down.reverse()
	u.check(tw.sort == "price" and costs == down, "TW3 dearest first", costs)

	await _click(tw._acts.get_node("ClearButton") as Control)
	u.check(tw.give.is_empty() and tw.take.is_empty(), "TW4 clear clears")
	await _click(tw._sort_btn)
	await _click(tw._sort_btn)
	var cheap: Dictionary = tw._their_rows[0]
	for p: Dictionary in tw._their_rows:
		if int(p["price"]) < int(cheap["price"]):
			cheap = p
	var c0 := _coin()
	await _click(cheap["row"])
	await _click(deal)
	u.check(_coin() == c0 - int(cheap["price"]) and tw.take.is_empty() and w.is_inside_tree(), "TW4 the deal is made by its button, and the window stays", [c0, _coin(), cheap["price"]])

	var was := g.in_hand()
	var poor := _make("wpn.short.knife", 70)
	for cell in range(1, ItemLedger.QUICK_CELLS + 1):
		if int(g.quick(cell).get("item_id", 0)) == poor.item_id:
			g.set_quick(cell, {})
	w.close()
	await _frames()
	w = Trade.new()
	w.shop = ItemTrade.open(s, 0, "smith")
	w._start(root, s, 0, 1.0)
	tw = w as Trade
	await _frames(6)
	await _click(tw._acts.get_node("SpareButton") as Control)
	u.check(poor.item_id in tw.give and not was.item_id in tw.give and tw.give.all(func(i: int) -> bool: return g.slot_of(i) == "" and g.quick_cell_of(i) == 0), "TW5 the spare knife goes down, the sword in his hand does not", tw.give.size())
	var gone := [false]
	w.closed.connect(func() -> void: gone[0] = true)
	await _key(KEY_ESCAPE)
	await _frames()
	u.check(gone[0], "TW4 Esc closes")
