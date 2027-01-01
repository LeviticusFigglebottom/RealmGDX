extends SceneTree
## The trade window (ui/items/trade_window.gd) and the counter behind it (ItemTrade.offer / deal), on a real session and
## ledger with no scene; everything on the window by real mouse and key events sent through the root viewport.
##   TC1  goods against goods and coin: the balance is what each thing costs one by one, the purse moves by it, once
##   TC2  a thing sold is had back for the same coin until he leaves, and leaves no trace in the keeper's purse
##   TC3  neither side pays what it has not: his day's purse, my purse; a refused deal moves nothing
##   TC4  no round of selling and having back ends with more coin or goods than it began
##   TC5  three stalls of one market: each pays out of a purse of his own, and a day of finds brings at all of them together no more than
##        the one shop laid out; the one great find of a day is sold once. Planted: each with the whole purse, and it brings more
##   TW1  one click lays one down, a click on the counter takes it back, and looking about moves nothing
##   TW2  Shift and a click ask how many, and that many go down
##   TW3  kinds, search and order; every row says its price
##   TW4  the deal by its button; "clear" clears; Esc closes
##   TW5  the spare gear is laid down, never what he wears, has on the bar or is better than what he wears
##   TW28 a still button says why where he looks, in the smallest window too; a keeper whose purse no longer reaches says so before
##   TW11 the list does not move under the pointer because the card beside it is wider for one thing than for another
##   PLANT (TRADE_PLANT=1) the old window's fault, looking is choosing: TW1 must go red
##   godot --headless --path game --script res://items/tests/test_trade_window.gd

const U := preload("res://people/tests/t_util.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")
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
	_stalls_purse()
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


func _click(c: Control, shift := false) -> void:
	var why: String = await Mouse.click(root, c, shift)
	if why != "":
		u.check(false, "the pointer gets hold of it: " + why, c)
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
	await Mouse.glide(root, Mouse.seen_part(second, root).get_center())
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
	await _one_choice()
	await _keys_only()
	await _refusals()
	await _small_glass()


func _open(keeper: String) -> Trade:
	var w: ExchangeWindow = Trade.new()
	w.shop = ItemTrade.open(s, 0, keeper)
	w._start(root, s, 0, 1.0)
	await _frames(8)
	return w as Trade


func _framed(tw: Trade) -> Array:
	return (tw._their_rows + tw._my_rows).filter(func(p: Dictionary) -> bool: return p["row"].chosen)


## TW6: one frame, on what the card shows, whichever of hand and keys spoke last.
func _one_choice() -> void:
	var tw := await _open("market")
	(tw._their_rows[0]["row"] as Control).grab_focus()
	await _frames()
	await Mouse.glide(root, Mouse.seen_part(tw._their_rows[2]["row"], root).get_center())
	await _frames()
	var f := _framed(tw)
	u.check(f.size() == 1 and f[0]["items"][0] == tw._pick and tw._pick == tw._their_rows[2]["items"][0] and (tw._their_rows[2]["row"] as Control).has_focus(), "TW6 the pointer's choice is framed, shown and has the keys", f.size())
	await _key(KEY_DOWN)
	f = _framed(tw)
	u.check(f.size() == 1 and f[0]["items"][0] == tw._pick and tw._pick == tw._their_rows[3]["items"][0], "TW6 the keys go on from there, and theirs is then the only frame", f.size())
	tw.close()
	await _frames()


## TW7: buying and selling with the keys alone.
func _keys_only() -> void:
	var it := _make("wpn.short.knife", 81)
	var tw := await _open("smith")
	var c0 := _coin()
	await _key(KEY_DOWN)
	var want := tw._pick
	await _key(KEY_ENTER)
	u.check(want != null and tw.take == _things([want]), "TW7 a key lays what is framed on the counter", tw.take.size())
	var cost := tw.shop.ask(want)
	await _walk_to(tw, tw._acts.get_node("ActButton") as Control)
	await _key(KEY_ENTER)
	u.check(_coin() == c0 - cost and tw.take.is_empty(), "TW7 and the deal is made by keys alone", [c0, _coin(), cost])
	c0 = _coin()
	var mine := tw._my_rows.filter(func(p: Dictionary) -> bool: return it in p["items"])
	if u.check(mine.size() == 1, "TW7 his own knife has its line", mine.size()):
		await _walk_to(tw, mine[0]["row"] as Control)
		await _key(KEY_ENTER)
		var pay := tw.shop.pays(it)
		await _walk_to(tw, tw._acts.get_node("ActButton") as Control)
		await _key(KEY_ENTER)
		u.check(_coin() == c0 + pay and g.item(it.item_id) == null, "TW7 a thing is sold by keys alone", [c0, _coin(), pay])
	tw.close()
	await _frames()


## Presses the arrow that leads nearer, as a hand would, until `to` has the keys.
func _walk_to(_tw: Trade, to: Control) -> void:
	var way := PackedStringArray()
	for _i in 40:
		var at := root.gui_get_focus_owner()
		way.append(str(at.name) if at != null else "nothing")
		if at == to or at == null:
			return
		var d := to.get_global_rect().get_center() - at.get_global_rect().get_center()
		var side := absf(d.x) > maxf(at.size.x, to.size.x) * 0.5
		await _key((KEY_RIGHT if d.x > 0 else KEY_LEFT) if side else (KEY_DOWN if d.y > 0 else KEY_UP))
		if root.gui_get_focus_owner() == at:
			await _key((KEY_DOWN if d.y > 0 else KEY_UP) if side else (KEY_RIGHT if d.x > 0 else KEY_LEFT))
	u.check(false, "the keys reach %s" % to.name, way)


## TW8: a refusal says why in the line; a deal he cannot pay, or the keeper cannot, stands there with its reason and does nothing.
func _refusals() -> void:
	var hot := _make("wpn.short.knife", 90)
	hot.owner_of_record = 77
	hot.holder_id = int(g.ledger.slot_state(0)["person_id"])
	var tw := await _open("smith")
	for p: Dictionary in tw._my_rows:
		if String(p["no"]) != "":
			u.check(String(p["row"].instead[1]) != "" and String(p["row"].instead[1]) == tw.shop.refuses_short(p["items"][0], true), "TW8 the line says why he will not have it", GearCatalog.title(p["items"][0]))
	var stolen := tw._my_rows.filter(func(p: Dictionary) -> bool: return hot in p["items"])
	u.check(stolen.size() == 1 and String(stolen[0]["row"].instead[1]) == "stolen", "TW8 another man's knife is called stolen", hot.is_stolen())
	var dear: Dictionary = tw._their_rows[0]
	for p: Dictionary in tw._their_rows:
		if int(p["price"]) > int(dear["price"]):
			dear = p
	var c0 := _coin()
	s.surfaces.credit_coin(0, -(c0 - 1))
	_coin()
	await _click(dear["row"])
	var deal := tw._acts.get_node("ActButton") as Button
	u.check(deal.disabled and tw._line.text.contains("short") and tw._line.is_visible_in_tree() and _coin() == 1, "TW8 what he cannot pay he is told, and the button is still", tw._line.text)
	s.surfaces.credit_coin(0, c0 - 1)
	_coin()
	tw.close()
	await _frames()
	for i in 14:
		_make("wpn.heavy.great_axe", 120 + i)
	tw = await _open("smith")
	for p: Dictionary in tw._my_rows:
		if (p["items"][0] as ItemModel).base_id == "wpn.heavy.great_axe":
			tw.lay(String(p["key"]), 1)
	await _frames()
	deal = tw._acts.get_node("ActButton") as Button
	u.check(tw.give.size() == 14 and deal.disabled and tw._line.text.contains("lay out"), "TW8 more than his purse he says so", [tw.give.size(), tw._line.text])
	tw.close()
	await _frames()


## TW28: a button that stands still says why where he looks, and a keeper whose purse no longer reaches says so before the thing is laid down.
func _spent(vp: SubViewport, tw: Trade, glass: Rect2, ts: float) -> void:
	var axe := _make("wpn.heavy.great_axe", 180 + int(ts * 10.0))
	var rec := tw.shop._record()
	var was: Variant = rec.get("paid", [])
	tw.clear_counter()
	rec["paid"] = []
	tw._relist()
	var row := func() -> Control:
		for p: Dictionary in tw._my_rows:
			if axe in p["items"]:
				return p["row"]
		return null
	if not tw.showing_mine:
		await Mouse.click(vp, tw._side_btn, false)
	await _frames(4)
	var deal := tw._acts.get_node("ActButton") as Button
	u.check(String(row.call().get(&"hint")) == "" and not tw.shop.past_purse(axe), "TW28 the first thing of a day he takes whatever it costs (%.2f)" % ts)
	rec["paid"] = [tw.shop._day(), tw.shop.day_purse() - 3]
	tw._relist()
	await _frames(4)
	var r: Control = row.call()
	u.check(String(r.get(&"hint")) != "" and String(r.get(&"price")) != "", "TW28 the line says he has not that much left, beside its price (%.2f)" % ts, r.get(&"hint"))
	u.check(deal.disabled and tw._balance.is_visible_in_tree() and glass.encloses(tw._balance.get_global_rect()) and tw._balance.text.contains("bare") and tw._balance.text.contains(VoiceWords.money(3)), "TW28 nothing laid down: the still button is explained, and what he has left is said (%.2f)" % ts, tw._balance.text)
	tw._point_at(r, axe, true)
	await _frames(4)
	var said := tw._card.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("left for today") and l.is_visible_in_tree())
	u.check(said and tw.give.is_empty(), "TW28 the sheet says it before the thing is laid down (%.2f)" % ts)
	tw.lay(String(r.get(&"place")), 1)
	await _frames(4)
	u.check(axe.item_id in tw.give and deal.disabled and tw._line.is_visible_in_tree() and glass.encloses(tw._line.get_global_rect()) and tw._line.text.contains("lay out"), "TW28 laid down: the still button says why (%.2f)" % ts, tw._line.text)
	rec["paid"] = [tw.shop._day(), tw.shop.day_purse() + 16]
	tw._touch()
	u.check(deal.disabled and tw._line.text.contains("laid out all"), "TW28 and with nothing left at all he says it in plain words (%.2f)" % ts, tw._line.text)
	tw.clear_counter()
	rec["paid"] = was
	if tw.showing_mine:
		await Mouse.click(vp, tw._side_btn, false)
	tw._relist()
	await _frames(4)


## TW9: the smallest glass, at ordinary and at the largest letters: the way out, the balance and the deal stand on it, and a deal is made there.
func _small_glass() -> void:
	for ts: float in [1.0, 1.75]:
		var vp := SubViewport.new()
		vp.size = Vector2i(914, 514)
		vp.handle_input_locally = true
		root.add_child(vp)
		var w: ExchangeWindow = Trade.new()
		w.shop = ItemTrade.open(s, 0, "market")
		w._start(vp, s, 0, ts)
		await _frames(12)
		var tw := w as Trade
		var glass := Rect2(Vector2.ZERO, vp.size)
		var press := func(c: Control) -> void:
			var nm := String(c.name)              # (Close is gone once it is pressed)
			var why: String = await Mouse.click(vp, c, false)
			u.check(why == "", "TW9 the pointer gets hold of %s at %.2f" % [nm, ts], why)
			await _frames()
		for planted: bool in ([false, true] if ts > 1.0 else [false]):
			ItemCard.planted_wide = planted
			var widths := {}
			for r: Dictionary in tw._their_rows:
				tw._point_at(r["row"], r["items"][0], false)
				await _frames(3)
				widths[roundi((tw._theirs.get_parent_control() as Control).size.x)] = true
			u.check((widths.size() == 1) != planted, "TW11 %s at %.2f" % ["planted: the card pushes the list about" if planted else "the list keeps its width whatever the pointer is on", ts], widths.keys())
		ItemCard.planted_wide = false
		await press.call(tw._their_rows[0]["row"])
		await _frames(4)
		for c: Control in [tw.win.close_button, tw._acts.get_node("ActButton"), tw._acts.get_node("ClearButton"), tw._balance, tw._side_btn, tw.win.panel]:
			u.check(c.is_visible_in_tree() and glass.encloses(c.get_global_rect()), "TW9 %s stands on the glass at %.2f" % [c.name, ts], c.get_global_rect())
		for r: Dictionary in tw._their_rows:
			if (r["items"] as Array).size() > 1:
				tw.ask_how_many(String(r["key"]))
				break
		await _frames(4)
		u.check(tw._ask.visible, "TW9 a heap to ask 'how many' of at %.2f" % ts)
		for c: Control in tw._ask.get_children() + [tw.win.panel, tw.win.close_button]:
			u.check(glass.encloses(c.get_global_rect()), "TW9 %s stands on the glass while it asks how many at %.2f" % [c.name, ts], c.get_global_rect())
		tw._shut_ask()
		await _frames(4)
		var c0 := _coin()
		var cost := tw.shop.ask(tw.take[0]) if not tw.take.is_empty() else -1
		await press.call(tw._acts.get_node("ActButton") as Control)
		u.check(_coin() == c0 - cost, "TW9 a deal is made there at %.2f" % ts, [c0, _coin(), cost])
		await _spent(vp, tw, glass, ts)
		var gone := [false]
		w.closed.connect(func() -> void: gone[0] = true)
		await press.call(tw.win.close_button)
		u.check(gone[0], "TW9 Close closes at %.2f" % ts)
		vp.queue_free()
		await _frames()


## Great axes carried from stall to stall until nobody takes one more today.
func _stalls_purse() -> void:
	var sum := {}
	var over := {}
	for planted: bool in [false, true]:
		ItemTrade.planted_full_purse = planted
		s.journey.erase("shops")
		var got := 0
		var great := 0
		for name: String in ["vela", "dain", "maelis"]:
			for i in 12:
				var it := _make("wpn.heavy.great_axe", 400 + i)
				var t := ItemTrade.open(s, 0, "market", 0, name)
				var worth := t.pays(it)
				great += int(worth > t.left_today() and t.refuses(it) == "")
				var r := t.sell(it.item_id)
				if not bool(r["ok"]):
					g.ledger.remove_item(0, it.item_id)
					break
				got += int(r["got_cp"])
		sum[planted] = got
		over[planted] = great
	ItemTrade.planted_full_purse = false
	s.journey.erase("shops")
	var one := ItemTrade.open(s, 0, "market")
	var axe := _make("wpn.heavy.great_axe", 500)
	var first := one.pays(axe)
	g.ledger.remove_item(0, axe.item_id)
	u.check(int(sum[false]) > 0 and int(sum[false]) <= maxi(one.day_purse(), first) and int(over[false]) <= 1, "TC5 three stalls pay no more for finds in a day than the one shop did", [sum, over, one.day_purse(), first])
	u.check(int(sum[true]) > int(sum[false]), "TC5 planted: each with the whole purse they pay more", sum)
