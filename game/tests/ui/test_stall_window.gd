extends SceneTree
## A stall trades in the one trade window (stall_trade.gd, trade_window.gd): a real valley, a kept stall, the mouse and one key.
##   SW1  a press on a good of the card opens the window with that good framed; the card is gone while it stands
##   SW2  one key buys one measure: goods, coin and the stall's stock move by exactly that, at the market's own price
##   SW3  a click lays one on the counter, the line then says what the next one costs; the deal is the sum the market itself asks
##   SW4  his own goods sell the same way, and the button always says what it does
##   SW5  a button that stands still says why (no coin), and nothing moves
##   SW6  the window shut, the card stands there again
##   SW8  the way in of play (stall_straight; SW1-SW7 are the card's own): no card between; haggling, stealing and the other wares have their names on buttons
##   SW9  the map is a ware with a price: bought once, gone
##   SW10 his own word on top; no search over a short list
##   SW11 whole in the smallest window, with the largest letters too
##   SW12 a press on Steal takes nothing: it says who sees him and what it may cost, leaving is the first choice; the second press does it
##   SW13 what is sold out keeps its line and says so; it cannot be laid on the counter
##   SW15 his other wares lie on the same counter; a thing of his pays for grain in one deal, each out of its own purse; refused, nothing has moved
##   SW16 a struck price and a wanted man's hold in the window, also when it opens over itself, and end with it
##   SW17 one height for the whole visit: the deal's button stands in one place for every ware in both lists, and with things on the counter
##   SW18 of his coin the keeper speaks only when it does not reach for what lies there, in one sentence; over the list nothing
##   SW19 the steal card says who sees him, and the eye is silent while it stands
##   SW20 what is said while the window stands waits for its end, in both places where notices stand; planted: it is lost behind it
##   SW14 three stalls, three counters: every ware of the market at exactly one of them, each with its own memory and purse; an old journey's things are not lost
##   SW7  planted: a counter that forgets that each measure moves the price is seen
##   godot --headless --path game --script res://tests/ui/test_stall_window.gd

const Host := preload("res://tests/ui/text_fit_host.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")


class FlatStall extends "res://items/stall_trade.gd":
	func offer(_give: Array[int], take: Array[ItemModel], _beside := 0) -> Dictionary:
		return {"cost_cp": take.size() * ask(take[0])}


var h: Host
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _sf() -> ValleySurfaces:
	return v.session.surfaces


func _all(good: StringName) -> Array:
	return [_sf().coin_of(v.local_slot), _sf().goods_of(v.local_slot, good), int(_sf().market.stock.get(good, 0)), int(_sf().market.merchant_coin)]


func _act(w: ExchangeWindow) -> Button:
	return w._acts.get_node(^"ActButton") as Button


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		h.vp.push_input(e, true)
		await process_frame
	await h.settle(3)


func _go() -> void:
	ValleyDeedsPresenter.stall_straight = false
	Host.for_mouse = true
	h = Host.new(self)
	v = await h.open_valley("stallwin")
	await h.set_row(1.0, Vector2i(1600, 900))
	v.atmosphere_rig.set_hour(10.0, true)
	ValleyTalk.of(v).close()
	v.hud_orchestrator.close_screens()
	var dp := v.deeds_presenter
	var slot := v.local_slot
	_sf().credit_coin(slot, 400)
	v.session.purse.reconcile(slot)
	v.world.teleport_player(v.player_actor, dp.stall_front_at(0, v.player_actor.global_position.y + 0.1))
	await h.settle(6)
	dp.open_stall(v.session.deeds.store.person_by_key(&"wendel_marsh"))
	await h.settle(4)
	dp._on_choice("buy_grain")
	await h.settle(6)
	var w: ExchangeWindow = v.valley_gear._exchange
	if not h.ok(w != null and is_instance_valid(w) and w.shop.keeper == "stall", "SW1 the press opens the counter in the trade window"):
		quit(await h.finish("test_stall_window"))
		return
	h.ok(w._pick != null and w._pick.base_id == "good.grain" and not w._pick_mine and w._focus.begins_with("their") and dp._card_kind == "", "SW1 with the grain framed, the card put away")
	var b := _act(w)
	h.ok(b.has_focus() and not b.disabled and b.text == ScreenWords.w("items.stall.buy_one"), "SW1 the keys are on \"%s\" (%s)" % [b.text, w._balance.text])

	var a := _all(&"grain")
	var one := _sf().buy_price_for(slot, &"grain")
	await _key(KEY_ENTER)
	var z := _all(&"grain")
	h.ok(z[1] == a[1] + 1 and z[0] == a[0] - one and z[2] == a[2] - 1, "SW2 one key, one measure, %d coins: %s -> %s" % [one, a, z])
	h.ok(w._pick != null and w._pick.base_id == "good.grain" and _act(w).has_focus(), "SW2 and the next press buys the next")

	a = _all(&"grain")
	var sum := _sf().trade_total(slot, &"buy", &"grain", 3)
	var key := String(w._focus)
	var first := String((w._socks[key] as Control).get("price")) if w._socks.has(key) else ""
	for i in 3:
		var why: String = await Mouse.click(h.vp, w._socks[key], false)
		if why != "":
			h.ok(false, "SW3 the pointer gets hold of the line: " + why)
		await h.settle(2)
	var o: Dictionary = w.shop.offer(w.give, w.take)
	h.ok(w.take.size() == 3 and int(o["cost_cp"]) == sum, "SW3 three on the counter cost what the market asks for three: %d, the window %s" % [sum, o.get("cost_cp")])
	h.ok(String((w._socks[key] as Control).get("price")) == str(_sf().buy_price_for(slot, &"grain", &"", 3)), "SW3 the line says what the next one costs: %s, before %s" % [(w._socks[key] as Control).get("price"), first])
	var flat := FlatStall.new()                    # planted: a counter that asks three times the first price
	flat.session = v.session
	flat.slot = slot
	flat.lays = ["grain"]
	flat._lay_out()
	var three: Array[ItemModel] = []
	three.assign(flat.stock.slice(0, 3))
	var bare: Array[int] = []
	h.ok(int(flat.offer(bare, three)["cost_cp"]) != sum, "SW7 planted: a counter that lets the price stand still asks another sum (%s, the market %d)" % [flat.offer(bare, three)["cost_cp"], sum])
	await Mouse.click(h.vp, _act(w), false)
	await h.settle(4)
	z = _all(&"grain")
	h.ok(z[1] == a[1] + 3 and z[0] == a[0] - sum, "SW3 the deal by the mouse: %s -> %s" % [a, z])

	h.ok(bool(w.call(&"frame", "good.grain", true)), "SW4 his own grain lies on his side")
	await h.settle(3)
	a = _all(&"grain")
	one = _sf().sell_price_for(slot, &"grain")
	h.ok(_act(w).text == ScreenWords.w("items.stall.sell_one"), "SW4 the button says \"%s\"" % _act(w).text)
	await _key(KEY_ENTER)
	z = _all(&"grain")
	h.ok(z[1] == a[1] - 1 and z[0] == a[0] + one and z[3] == a[3] - one, "SW4 sold one for %d: %s -> %s" % [one, a, z])

	_sf().credit_coin(slot, -_sf().coin_of(slot))
	v.session.purse.reconcile(slot)
	w.refresh()
	w.call(&"frame", "good.grain", false)
	await h.settle(3)
	a = _all(&"grain")
	h.ok(_act(w).disabled and w._balance.text != "" and w._balance.is_visible_in_tree(), "SW5 no coin: the button stands still and says \"%s\"" % w._balance.text)
	await _key(KEY_ENTER)
	h.ok(_all(&"grain") == a, "SW5 and nothing moves")

	await _key(KEY_ESCAPE)
	await h.settle(4)
	h.ok(not v.valley_gear.is_exchange_open() and dp._card_kind == "stall", "SW6 the window shut, the card stands there again")
	dp.close_card()

	ValleyDeedsPresenter.stall_straight = true
	dp.open_stall(v.session.deeds.store.person_by_key(&"wendel_marsh"))
	await h.settle(5)
	var n: ExchangeWindow = v.valley_gear._exchange
	h.ok(v.valley_gear.is_exchange_open() and dp._card_kind == "", "SW8 E opens the window at once")
	_sf().credit_coin(slot, 100)
	v.session.purse.reconcile(slot)
	n.refresh()
	await h.settle(2)
	var ware: ItemModel = null
	for it: ItemModel in n.shop.stock:
		if it.base_id == "paper.rumours:map":
			ware = it
	h.ok(ware != null and n.shop.ask(ware) > 0 and bool(n.call(&"frame", "paper.rumours:map")), "SW9 the map lies with the goods and has its price")
	await h.settle(3)
	a = _all(&"grain")
	var cost := n.shop.ask(ware) if ware != null else 0
	await Mouse.click(h.vp, _act(n), false)
	await h.settle(4)
	z = _all(&"grain")
	h.ok(z[0] == a[0] - cost and not n.shop.stock.any(func(i: ItemModel) -> bool: return i.base_id == "paper.rumours:map"), "SW9 bought once for %d, and it is gone from the counter: %s -> %s" % [cost, a, z])
	for few: bool in [false, true]:       # over a long list the leaves, the search and the order, over a short one none of them, whatever the other carries
		n._lines = 5 if few else 20
		n.call(&"_draw_tabs", n.call(&"_their_piles"), n.call(&"_my_piles"))
		n.call(&"_furnish")
		h.ok(((n._tabs.get_meta(&"here") as Array) == ["all"]) == few, "SW10 %s over %d wares" % ["no leaves to turn" if few else "leaves to turn", n._lines])
		var long := not few
		h.ok(n._find.is_visible_in_tree() == long and n._sort_btn.is_visible_in_tree() == long, "SW10 %s over %d lines" % ["a search and an order" if long else "no search and no order", n._lines])
	n.refresh()
	h.ok(n.win.subtitle_label.text.length() > 4 and n.win.subtitle_label.is_visible_in_tree(), "SW10 his word on top: %s" % n.win.subtitle_label.text)
	var named: Array = ["haggle", "steal"].map(func(i: String) -> String: return (n.find_child("Also_" + i, true, false) as Button).text if n.find_child("Also_" + i, true, false) != null else "")
	h.ok(not "" in named, "SW8 what else can be done has its name on a button: %s" % [named])
	var why2: String = await Mouse.click(h.vp, n.find_child("Also_haggle", true, false) as Button, false)
	await h.settle(4)
	h.ok(why2 == "" and not v.valley_gear.is_exchange_open() and dp._card_kind == "haggle", "SW8 a press on Haggle begins the talk (%s %s)" % [why2, dp._card_kind])
	for row: Array in [[1.75, Vector2i(AccessibilityLive.smallest_canvas(1.75))], [1.0, Vector2i(AccessibilityLive.smallest_canvas(1.75))]]:
		dp.close_card()
		await h.set_row(row[0], row[1])
		dp.open_stall(v.session.deeds.store.person_by_key(&"wendel_marsh"))
		await h.settle(8)
		n = v.valley_gear._exchange
		var room := Rect2(Vector2.ZERO, Vector2(h.vp.size))
		h.ok(room.encloses(n.win.get_global_rect()) and room.encloses(_act(n).get_global_rect()) and (n._socks[n._focus] as Control).size.y > 20.0, "SW11 whole in the window of %s at %.2f: %s" % [row[1], row[0], n.win.get_global_rect()])
		var out: Array = []
		for bt: Button in n.find_children("*", "Button", true, false):
			if bt.is_visible_in_tree() and not bt in n._socks.values() and not n.win.get_global_rect().encloses(bt.get_global_rect()):
				out.append(bt.name)
		h.ok(out.is_empty(), "SW11 and every button in it %s" % [out])
		n.call(&"frame", String((n._their_rows[-1]["items"][0] as ItemModel).base_id))
		var turns: Array = []
		for _f in 40:
			await h.settle(1)
			var at: Node = (n._socks[n._focus] as Control).get_parent()
			while not at is ScrollContainer:
				at = at.get_parent()
			var bar := (at as ScrollContainer).get_v_scroll_bar()
			var now := [(at as ScrollContainer).scroll_vertical, bar.max_value, bar.page, (n._socks[n._focus] as Control).size.y]
			if turns.is_empty() or turns[-1] != now:
				turns.append(now)
		var last := n._socks[n._focus] as Control
		var well: Node = last.get_parent()
		while not well is ScrollContainer:
			well = well.get_parent()
		h.ok((well as Control).get_global_rect().grow(1.0).encloses(last.get_global_rect()), "SW11 the last line, framed, stands whole in the list: %s in %s, [turned, of, page, line] %s" % [last.get_global_rect(), (well as Control).get_global_rect(), turns.slice(-8)])
		n.close()
		await h.settle(3)
	dp.close_card()
	var keeper := int(v.session.deeds.store.person_by_key(&"wendel_marsh"))
	await _stands_still(dp, keeper)
	await _holds_in_the_window(dp, keeper)
	await _waits_behind(dp, keeper)
	await _goods_for_things(dp, keeper)
	var deeds0: int = v.session.deeds.log.size()
	var grain0 := int(_sf().market.stock[&"grain"])
	_sf().market.stock[&"grain"] = 0
	dp.open_stall(keeper)
	await h.settle(5)
	n = v.valley_gear._exchange
	var none: Array = n._their_rows.filter(func(p: Dictionary) -> bool: return String((p["items"][0] as ItemModel).base_id) == "good.grain")
	h.ok(none.size() == 1 and String(none[0]["no"]) != "" and n.lay(String(none[0]["key"])) == 0 and n.take.is_empty(), "SW13 sold out keeps its line and says so: %s" % [none.map(func(p: Dictionary) -> String: return String(p["no"]))])
	n.close()
	await h.settle(3)
	_sf().market.stock[&"grain"] = grain0
	dp.open_stall(keeper)
	await h.settle(5)
	n = v.valley_gear._exchange
	why2 = await Mouse.click(h.vp, n.find_child("Also_steal", true, false) as Button, false)
	await h.settle(6)
	var asks: Control = v.hud_orchestrator.interaction_card
	var said := String((asks.get(&"_spec") as Dictionary).get("body", ""))
	h.ok(why2 == "" and bool(asks.call(&"is_open")) and v.session.deeds.log.size() == deeds0, "SW12 one press on Steal takes nothing: \"%s\"" % said.replace("\n", " "))
	h.ok(not said.begins_with(".") and said.contains(VoiceWords.money(ValleyLaw.FINE_MIN_CP)), "SW12 who sees him, and what the law asks")
	h.ok(h.vp.gui_get_focus_owner() != asks.call(&"choice_button", "steal"), "SW12 the key does not stand on the theft")
	var eye := ValleyAwareness.of(v)
	var silent := eye.read().is_empty()
	(asks.get(&"_spec") as Dictionary).erase("tells_who_sees")
	h.ok(silent and not eye.read().is_empty(), "SW19 the eye leaves it to the card (planted: a card that does not say so, and the eye says it again)")
	var crowd := v.deeds_presenter.observers().map(func(o: Dictionary) -> int: return int(o["id"])).filter(func(i: int) -> bool: return i > 0)
	h.ok(crowd.size() >= 3 and Awareness.names(v.session.deeds.store, crowd.slice(0, 2)).ends_with(" and one other") and Awareness.names(v.session.deeds.store, crowd.slice(0, 3)).ends_with(" and two others"),
		"SW19 others are counted in words: \"%s\"" % (Awareness.names(v.session.deeds.store, crowd.slice(0, 2)) if crowd.size() >= 2 else "too few stand there"))
	(asks.call(&"choice_button", "let_be") as Button).pressed.emit()
	await h.settle(5)
	n = v.valley_gear._exchange
	h.ok(v.valley_gear.is_exchange_open() and v.session.deeds.log.size() == deeds0, "SW12 left alone, he stands at the counter again")
	(n.find_child("Also_steal", true, false) as Button).pressed.emit()
	await h.settle(4)
	(asks.call(&"choice_button", "steal") as Button).pressed.emit()
	await h.settle(4)
	h.ok(v.session.deeds.log.size() == deeds0 + 1, "SW12 the second press does it")
	dp.close_card()
	_three_stalls()
	quit(await h.finish("test_stall_window"))


func _stands_still(dp: ValleyDeedsPresenter, keeper: int) -> void:
	var little := Vector2i(AccessibilityLive.smallest_canvas(1.75))
	for row: Array in [[1.0, Vector2i(1600, 900)], [1.0, Vector2i(1280, 720)], [1.0, little], [1.75, little]]:
		await h.set_row(row[0], row[1])
		dp.open_stall(keeper)
		await h.settle(8)
		var n: ExchangeWindow = v.valley_gear._exchange
		var at := _act(n).get_global_rect()
		var tall := n.win.get_global_rect()
		var moved: Array = []
		var look := func(what: String) -> void:
			var now := _act(n).get_global_rect()
			if absf(now.position.y - at.position.y) > 0.6 or not now.has_point(at.get_center()) or not n.win.get_global_rect().is_equal_approx(tall):
				moved.append([what, now, n.win.get_global_rect()])
		for mine: bool in [false, true]:
			for p: Dictionary in n._my_rows if mine else n._their_rows:
				n.call(&"_choose", p["items"][0], mine)
				await h.settle(3)
				look.call(String(p["key"]))
		n.lay(String(n._their_rows[0]["key"]), 1)
		n.lay(String(n._my_rows[0]["key"]), 1)
		await h.settle(4)
		look.call("with both on the counter")
		h.ok(moved.is_empty(), "SW17 at %s, letters %.2f, %d wares: the button stays at %s in %s %s" % [row[1], row[0], n._their_rows.size() + n._my_rows.size(), at, tall, moved.slice(0, 4)])
		n.close()
		await h.settle(3)
	# SW18
	await h.set_row(1.0, Vector2i(1600, 900))
	var coin := int(_sf().market.merchant_coin)
	_sf().credit_goods(v.local_slot, &"grain", 6)
	dp.open_stall(keeper)
	await h.settle(6)
	var w: ExchangeWindow = v.valley_gear._exchange
	h.ok(w._purse_hdr.text == "" and not w._balance.text.contains("left for your"), "SW18 with enough in his purse he says nothing of it: '%s' '%s'" % [w._purse_hdr.text, w._balance.text])
	var grain: Array = w._my_rows.filter(func(p: Dictionary) -> bool: return String((p["items"][0] as ItemModel).base_id) == "good.grain")
	for left: int in [1, 0]:
		_sf().market["merchant_coin"] = left
		w.call(&"clear_counter")
		w.lay(String(grain[0]["key"]), 4)
		await h.settle(3)
		var want := "has only %s left for your goods." % VoiceWords.money(1) if left == 1 else "has no coin left for your goods today."
		h.ok(w._line.text.ends_with(want) and _act(w).disabled, "SW18 short, he says so in one sentence: '%s'" % w._line.text)
	_sf().market["merchant_coin"] = coin
	w.close()
	_sf().credit_goods(v.local_slot, &"grain", -6)
	await h.settle(3)


func _waits_behind(dp: ValleyDeedsPresenter, keeper: int) -> void:
	var bar: NoticeToastBar = v.hud_orchestrator.notice_toast_bar
	for planted: bool in [false, true]:
		ValleyHUD.planted_lost_behind = planted
		v.hud.toasts_anew()
		v.hud.set("_status_toast_timer", 0.0)
		dp.open_stall(keeper)
		await h.settle(4)
		v.hud.show_toast("A cart has come in from the hills.")
		for _i in 300:
			v.hud.tick_hud_effects(0.05)
		var hid := not (v.hud.get("_status_toast_panel") as Control).is_visible_in_tree() and bar.behind_window and not bar.visible
		v.valley_gear._exchange.close()
		await h.settle(4)
		v.hud.tick_hud_effects(0.05)
		var said: bool = float(v.hud.get("_status_toast_timer")) > 0.0 and (v.hud.get("_status_toast_lbl") as Label).text.contains("A cart has come in")
		h.ok(hid and said != planted and not bar.behind_window, "SW20 %s" % ("planted: its time runs out behind the window" if planted else "said while the window stood, it is read after it"))
	ValleyHUD.planted_lost_behind = false


## What stands at the counter when its window opens: what they struck, and what a wanted man pays more. Opened a second time over itself too.
func _holds_in_the_window(dp: ValleyDeedsPresenter, keeper: int) -> void:
	var sf := _sf()
	var slot: int = v.local_slot
	var plain := sf.buy_price_for(slot, &"iron")
	sf.strike_deal(slot, keeper, dp._haggle_day(), "buy", 8000)
	dp._ensure_card()
	for again: bool in [false, true]:
		sf.risk_bp[slot] = 20000
		dp.open_counter(keeper, &"grain")
		await h.settle(3)
		var got := sf.buy_price_for(slot, &"iron")
		h.ok(sf.deal_at_counter(slot, "buy") == 8000 and int(sf.risk_bp.get(slot, 0)) == 20000 and got > plain, "SW16 struck price and the wanted man's both hold%s: %d, plainly %d" % [", opened over itself" if again else "", got, plain])
	v.valley_gear._exchange.close()
	await h.settle(3)
	h.ok(sf.buy_price_for(slot, &"iron") == plain, "SW16 and neither goes with him from the stall: %d of %d" % [sf.buy_price_for(slot, &"iron"), plain])
	(sf._players[slot]["deals"] as Dictionary).erase(str(keeper))


func _loaf(t: ItemTrade) -> ItemModel:
	return _his_own("torch", t)


## A new thing that is honestly the player's (the maker's mark off it: else no keeper takes it).
func _his_own(base: String, t: ItemTrade) -> ItemModel:
	var it := ItemSources.make_all([{"base": base, "opts": {}, "salt": 0}], t.ledger().data, GearMaker.context(v.session, 7))[0] as ItemModel
	it.owner_of_record = 0
	return it


func _three_stalls() -> void:
	var s := v.session
	var slot := v.local_slot
	var lines: Array = ValleyDeedsPresenter.stall_cfg()["lines"]
	var names := func(t: ItemTrade) -> Array: return t.stock.map(func(i: ItemModel) -> String: return i.base_id)
	var rec := ItemTrade.open(s, slot, "market")._record()      # no stall of this market has been opened yet
	rec.erase("stalls")
	rec["bought"] = []
	var one := ItemTrade.open(s, slot, "market")
	var loaf := PlayerGear.of(s, slot).take_new(_loaf(one), false)
	var iid := int(loaf.get("item_id", 0))
	var gone := one.sell(iid)              # a journey from when the market was one shop
	var all: Array = names.call(one)
	all.erase("kit.torch")
	var stalls: Array = []
	for i in 3:
		stalls.append(ItemTrade.open(s, slot, "market", 0, "keeper%d" % i, ValleyDeedsPresenter.lies_at.bind(i, [0, 1, 2], lines), "K%d" % i))
	var shared: Array = []
	for t: ItemTrade in stalls:
		shared.append_array(names.call(t))
	shared.erase("kit.torch")
	all.sort()
	shared.sort()
	h.ok(iid != 0 and shared == all and stalls.all(func(t: ItemTrade) -> bool: return t.stock.size() > 0 and t.stock.size() < all.size()), "SW14 every ware lies at exactly one stall, and none is bare: %s of %d" % [stalls.map(func(t: ItemTrade) -> int: return t.stock.size()), all.size()])
	h.ok((stalls[0] as ItemTrade).paid_today() > 0 and (stalls[1] as ItemTrade).paid_today() == 0 and (stalls[0]._his()["bought"] as Array).size() == 1, "SW14 what an old journey sold here lies at the first stall he comes to: %s" % [gone])
	var b: ItemTrade = stalls[1]
	var again := int(PlayerGear.of(s, slot).take_new(_loaf(b), false).get("item_id", 0))
	var it := b.thing(again)
	var got := b.sell(again)
	h.ok(bool(got["ok"]) and b.bought_alike(it) == 1 and (stalls[2] as ItemTrade).bought_alike(it) == 0 and (stalls[2] as ItemTrade).paid_today() == 0, "SW14 what he sells to one, the next keeper knows nothing of: %s" % [got])


func _goods_for_things(dp: ValleyDeedsPresenter, keeper: int) -> void:
	var slot := v.local_slot
	dp.close_card()
	dp.open_stall(keeper)
	await h.settle(6)
	var n: ExchangeWindow = v.valley_gear._exchange
	var shop: ItemTrade = n.shop
	h.ok(shop.stock.any(func(i: ItemModel) -> bool: return i.base_id.begins_with("good.")) and shop.stock.any(func(i: ItemModel) -> bool: return not i.base_id.begins_with("good.") and not i.base_id.begins_with("paper.")), "SW15 raw goods and his other wares on one counter: %d lines" % n._lines)
	var knife := _his_own("wpn.short.dagger", shop)
	var iid := int(PlayerGear.of(v.session, slot).take_new(knife, false).get("item_id", 0))
	_sf().credit_coin(slot, -_sf().coin_of(slot))
	v.session.purse.reconcile(slot)
	n.refresh()
	await h.settle(3)
	var grain: Array = n._their_rows.filter(func(p: Dictionary) -> bool: return String((p["items"][0] as ItemModel).base_id) == "good.grain")
	var mine: Array = n._my_rows.filter(func(p: Dictionary) -> bool: return (p["items"][0] as ItemModel).item_id == iid)
	if grain.is_empty() or mine.is_empty():
		h.ok(false, "SW15 the grain and the dagger are both to be seen")
		return
	n.lay(String(grain[0]["key"]), 2)
	var a := _all(&"grain")
	var no := shop.offer(n.give, n.take)
	h.ok(not bool(no["ok"]) and not bool(shop.deal(n.give.duplicate(), n.take.duplicate())["ok"]) and _all(&"grain") == a, "SW15 no coin and nothing of his: refused, and nothing has moved (%s)" % no["error"])
	n.lay(String(mine[0]["key"]))
	await h.settle(3)
	var r := shop.offer(n.give, n.take)
	var purse0 := (shop.get(&"boards") as ItemTrade).left_today()
	var why: String = await Mouse.click(h.vp, _act(n), false)
	await h.settle(4)
	var z := _all(&"grain")
	h.ok(bool(r["ok"]) and why == "" and z[1] == a[1] + 2 and z[0] == a[0] + int(r["net_cp"]) and shop.ledger().get_item(slot, iid) == null, "SW15 a dagger for two measures of grain, and the rest in coin: %s -> %s (%s %s)" % [a, z, r, why])
	h.ok((shop.get(&"boards") as ItemTrade).left_today() < purse0, "SW15 the dagger came out of his own purse, not the market's")
	n.close()
	await h.settle(3)
