extends SceneTree
## The trade window and the talk's menu by the mouse alone where there is least room: the smallest window, with letters at 1.0 and at their
## largest (the lead, 1 January). In the real valley; the pointer goes to a thing as a hand moves it, and every step is a press on what he sees.
##   ST1  every keeper: a ware laid on the counter and bought, a thing of his own sold, the window shut, each by a press
##   ST2  every thing in the window that can be worked is got hold of, and no word is cut
##   ST3  three people: the talk opens by the key, every row of its menu is got hold of, a question is answered, farewell ends it
##   ST4  planted: a deal button under the window's edge is missed
##   godot --headless --path game --script res://tests/ui/test_trade_and_talk_small.gd   (exit = failures)

const Host := preload("res://tests/ui/text_fit_host.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")
const Trade := preload("res://ui/items/trade_window.gd")

var h: Host
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_trade_and_talk_small ===")
	Host.for_mouse = true
	h = Host.new(self)
	h.vp.gui_embed_subwindows = true
	v = await h.open_valley("small_trade")
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	v.session.surfaces.credit_coin(0, 5000)
	if v.session.purse != null:
		v.session.purse.reconcile(0)
	var first := true
	for r: Dictionary in AccessibilityLive.SMALLEST_CANVAS:
		if not float(r["text"]) in [1.0, AccessibilityLive.TEXT_LARGEST]:
			continue
		await h.set_row(float(r["text"]), Vector2i(r["canvas"]))
		h.row_tag = "%.2f " % float(r["text"])
		await h.settle(10)
		for keeper: String in ItemSources.doc()["keepers"]:
			await _shop(keeper)
		await _talks()
		if first:
			await _planted()
		first = false
	quit(await h.finish("SMALL_TRADE_SUMMARY"))


func _click(c: Control) -> String:
	var why := "not there"
	for _i in 3:
		if c == null or not is_instance_valid(c):
			return why
		why = await Mouse.click(h.vp, c)
		if not why.begins_with("went away"):
			break
	await h.settle(3)
	return why


func _mine(w: Trade) -> Dictionary:
	var out := {}
	for st: Dictionary in w.gear.stacks():
		out[(st["item"] as ItemModel).display_name] = int(out.get((st["item"] as ItemModel).display_name, 0)) + int(st["count"])
	return out


## The list he wants is in sight; where there is room for one only, the button beside the kinds turns to the other.
func _turn(w: Trade, mine: bool) -> String:
	var g: Control = w._mine if mine else w._theirs
	if g.is_visible_in_tree():
		return ""
	return await _click(w._side_btn) if w._side_btn.is_visible_in_tree() else "the list is not in sight, and no button turns to it"


func _shop(keeper: String) -> void:
	var tag := "%sST1 %s:" % [h.row_tag, keeper]
	v.valley_gear.open_shop(keeper)
	await h.settle(6)
	var w := v.valley_gear._exchange as Trade
	if not h.ok(w != null, "%s the window opens" % tag):
		return
	await h.fit("ST2 %s" % keeper, w.win)
	_flat(h.vp)
	var got: Dictionary = await Mouse.reach(w.win, h.vp)
	h.ok((got["missed"] as Array).is_empty(), "%s the pointer gets hold of all %d things %s" % [tag, int(got["all"]), Mouse.summary(got["missed"])])
	var deal := w._acts.get_node("ActButton") as Button
	if w._their_rows.is_empty():
		h.ok(true, "%s nothing for sale this morning" % tag)
	else:
		var why := await _turn(w, false)
		var p: Dictionary = w._their_rows[0]
		var what := (p["items"][0] as ItemModel).display_name
		var price := int(p["price"])
		var before := _mine(w)
		var purse := v.session.purse.coin(0)
		why += await _click(p["row"])
		why += await _click(deal)
		h.ok(why == "" and int(_mine(w).get(what, 0)) == int(before.get(what, 0)) + 1 and v.session.purse.coin(0) == purse - price, "%s '%s' is bought for %d %s" % [tag, what, price, why])
	var mine := w._my_rows.filter(func(p: Dictionary) -> bool: return String(p.get("no", "")) == "" and w.gear.slot_of((p["items"][0] as ItemModel).item_id) == "")
	if not mine.is_empty():
		var why := await _turn(w, true)
		mine = w._my_rows.filter(func(p: Dictionary) -> bool: return String(p.get("no", "")) == "" and w.gear.slot_of((p["items"][0] as ItemModel).item_id) == "")
		var what := (mine[0]["items"][0] as ItemModel).display_name
		var before := _mine(w)
		why += await _click(mine[0]["row"])
		var o: Dictionary = w.shop.offer(w.give, w.take)
		if why == "" and not bool(o["ok"]):            # he has paid out what he had for today (the round before this one sold to him too)
			h.ok(deal.disabled and w._line.is_visible_in_tree() and w._line.text == String(o["error"]) and w._line.text != "", "%s '%s' is not taken, and the window says why: '%s', in sight %s; the offer %s" % [tag, what, w._line.text, w._line.is_visible_in_tree(), o])
		else:
			why += await _click(deal)
			h.ok(why == "" and int(_mine(w).get(what, 0)) == int(before[what]) - 1, "%s '%s' is sold %s" % [tag, what, why])
	var why2 := await _click(Mouse.way_out(w.win))
	h.ok(why2 == "" and not v.valley_gear.is_exchange_open(), "%s a click shuts it %s" % [tag, why2])
	if v.valley_gear.is_exchange_open():
		v.valley_gear._exchange.close()
	await h.settle(3)


func _talks() -> void:
	var t := ValleyTalk.of(v)
	var met := 0
	for key: String in ["marta_quillfeather", "orin_forge", "rowan_ash", "odile_vane", "wendel_marsh"]:
		var who := v.session.deeds.person_by_key(key)
		if who == 0 or met >= 3:
			continue
		t.talk_to(who)
		await h.settle(10)
		if not t.is_open():
			continue
		met += 1
		var tag := "%sST3 %s:" % [h.row_tag, key]
		var btns: Array = t.panel.call(&"choice_buttons")
		var missed: Array = []
		for b: Button in btns:
			var hold: Dictionary = await Mouse.hold_of(b, h.vp)
			if String(hold.get("why", "")) != "":
				if missed.is_empty():
					for c: Node in t.panel.find_children("*", "ScrollContainer", true, false) + [b]:
						print("INFO %s at %s, turned %s" % [c.name, (c as Control).get_global_rect(), c.get(&"scroll_vertical")])
				missed.append("%s (%s)" % [b.text.left(40), hold["why"]])
		h.ok(btns.size() >= 2 and missed.is_empty(), "%s the pointer gets hold of all %d rows %s" % [tag, btns.size(), str(missed)])
		var ask: Array = btns.filter(func(b: Button) -> bool: return String(b.get_meta(&"choice_id", "")).begins_with("topic:") and not b.disabled)
		if not ask.is_empty():
			var had := str(t.last_response.get("lines", []))
			var why := await _click(ask[0])
			await h.settle(4)
			h.ok(why == "" and str(t.last_response.get("lines", [])) != had, "%s '%s' is answered %s" % [tag, (ask[0] as Button).text if is_instance_valid(ask[0]) else "a question", why])
		var bye: Array = (t.panel.call(&"choice_buttons") as Array).filter(func(b: Button) -> bool: return String(b.get_meta(&"choice_id", "")) == "farewell")
		var why2 := await _click(bye[0]) if not bye.is_empty() else "no farewell among the rows"
		for _i in 240:
			if not t.is_open():
				break
			await h.settle(1)
		h.ok(why2 == "" and not t.is_open(), "%s farewell by a press ends it %s" % [tag, why2])
		if t.is_open():
			t.close()
		await h.settle(4)
	h.ok(met >= 3, "%sST3 three people were spoken with (%d)" % [h.row_tag, met])


func _planted() -> void:
	v.valley_gear.open_shop("market")
	await h.settle(6)
	var w := v.valley_gear._exchange as Trade
	var deal := w._acts.get_node("ActButton") as Button
	deal.top_level = true
	deal.disabled = false
	deal.global_position = Vector2(40.0, h.CANVAS.y + 20.0)
	await h.settle(2)
	h.ok(await _click(deal) != "", "ST4 planted: a deal button below the window's edge is missed")
	w.close()
	await h.settle(4)


func _flat(n: Node) -> void:
	if n is CanvasItem and (n as CanvasItem).is_visible_in_tree() and absf((n as CanvasItem).get_global_transform().determinant()) < 0.0000001:
		print("INFO squeezed to nothing: %s, scale %s" % [n.get_path(), (n as Node2D).scale if n is Node2D else (n as Control).scale])
		return
	for c: Node in n.get_children(true):
		_flat(c)
