extends SceneTree
## The business of the pages done with the mouse alone (docs/cloud/t/MOUSE_ONLY.md), in the real valley. The pointer goes
## from thing to thing as a hand moves it (MouseReachAudit.glide): what lies between is passed over, not jumped.
##
##   MB1  a shop: the ware pressed is the ware bought, also when the way to "Buy" leads over other wares; the same to sell
##   MB2  a chest: a thing laid in by a drag, taken out by a click
##   MB3  the pack: a thing pressed, put on or taken off by the tag's button
##   MB4  the market page: a good, one more of it, bought
##   MB5  the map: the wheel comes nearer, a drag moves the land, a click on a place chooses it
##   MB6  the journal: a line pressed is the line read
##   MB7  a talk: a question asked, then farewell
##   MB8  the notice board: a writ pressed is the writ read
##   MB9  the rest card: an hour waited
##   MB10 settings: a slider dragged, a box ticked, a list opened and an entry taken
##   MB11 the pause menu: saved, and back to play
##   MB12 the photo mode: a picture taken, and out of it
##   MB13 the forge page: a pattern chosen, the smith's button pressed
##   godot --headless --path game --script res://tests/ui/test_mouse_business.gd   (exit = failures)
##   DEED="shop" in the environment plays only the deeds whose name holds the word.

const Host := preload("res://tests/ui/text_fit_host.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")

var h: Host
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_mouse_business ===")
	Host.for_mouse = true
	h = Host.new(self)
	h.TEXT_MAX = 1.0
	h.CANVAS = Vector2i(1600, 900)
	h.vp.size = h.CANVAS
	h.vp.gui_embed_subwindows = true
	v = await h.open_valley("mouse_business")
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	await h.settle(20)
	v.session.surfaces.credit_coin(0, 5000)
	if v.session.purse != null:
		v.session.purse.reconcile(0)
	var only := OS.get_environment("DEED")
	var deeds := {"shop": _shop, "chest": _chest, "pack": _pack, "market": _market, "map": _map, "journal": _journal, "talk": _talk,
		"board": _board, "rest": _rest, "settings": _settings, "pause": _pause, "photo": _photo, "forge": _forge}
	for d: String in deeds:
		if only == "" or d.contains(only):
			print("--- " + d)
			await (deeds[d] as Callable).call()
			await _all_shut()
	quit(await h.finish("MOUSE_BUSINESS_SUMMARY"))


func _click(c: Control) -> String:
	var why := await Mouse.click(h.vp, c)
	await h.settle(2)
	return why


func _press(where: Node, what: String) -> String:
	return await _click(Mouse.find_button(where, what)) if where != null else "no page"


func _all_shut() -> void:
	if v.valley_gear.is_exchange_open():
		(v.valley_gear._exchange as ExchangeWindow).close()
	for s: String in v.overhaul_probe_screens():
		v.overhaul_probe_close(s)
	v.hud_orchestrator.close_screens()
	v.hud_orchestrator.close_interaction_card()
	if v.hud_orchestrator.is_photo_mode_open():
		v.hud_orchestrator.exit_photo_mode()
	if v.pause_menu.visible:
		v.pause_menu.close(true)
	paused = false
	v.sync_modal_input_state(true)
	await h.settle(4)


func _count(gear: PlayerGear) -> Dictionary:
	var out := {}
	for st: Dictionary in gear.stacks():
		var it: ItemModel = st["item"]
		out[it.display_name] = int(out.get(it.display_name, 0)) + int(st["count"])
	return out


func _sockets(g: GridContainer) -> Array[ItemSocket]:
	var out: Array[ItemSocket] = []
	for c: Node in g.get_children():
		if c is ItemSocket and (c as ItemSocket).item != null:
			out.append(c as ItemSocket)
	return out


## MB1. The first ware of the top row: every way to the button leads over others.
func _shop() -> void:
	var tried := 0
	for keeper: String in ItemSources.doc()["keepers"]:
		var w: ExchangeWindow = v.valley_gear.open_shop(keeper)
		await h.settle(4)
		var wares := _sockets(w._theirs)
		if wares.size() < 4:
			await _all_shut()
			continue
		tried += 1
		var want := wares[0].item.display_name
		var before := _count(w.gear)
		var purse := v.session.purse.coin(0)
		var why := await _click(wares[0])
		h.ok(why == "" and w._pick != null and w._pick.display_name == want, "MB1 %s: '%s' pressed is chosen %s" % [keeper, want, why])
		why = await _act(w)
		var after := _count(w.gear)
		var got: Array = after.keys().filter(func(k: String) -> bool: return int(after[k]) > int(before.get(k, 0)))
		h.ok(why == "" and got == [want] and v.session.purse.coin(0) < purse, "MB1 %s: 'Buy' buys what was pressed: wanted '%s', got %s for %d %s" % [keeper, want, str(got), purse - v.session.purse.coin(0), why])
		var mine := _sockets(w._mine).filter(func(k: ItemSocket) -> bool: return w.shop.refuses(k.item) == "")
		if mine.size() >= 2:
			var sold := (mine[0] as ItemSocket).item.display_name
			before = _count(w.gear)
			await _click(mine[0])
			why = await _act(w)
			after = _count(w.gear)
			var gone: Array = before.keys().filter(func(k: String) -> bool: return int(after.get(k, 0)) < int(before[k]))
			h.ok(why == "" and gone == [sold], "MB1 %s: 'Sell' sells what was pressed: wanted '%s', gone %s %s" % [keeper, sold, str(gone), why])
		why = await _press(w.win, "Close")
		h.ok(why == "" and not v.valley_gear.is_exchange_open(), "MB1 %s: a click closes the boards %s" % [keeper, why])
		await _all_shut()
	h.ok(tried >= 2, "MB1 %d shops had four wares to go over" % tried)


	await _shop_planted()


## The button under the wares, pressed as he finds it: written anew on the way there, it is looked for again.
func _act(w: ExchangeWindow) -> String:
	for _i in 3:
		var why := await _click(w._acts.get_node_or_null(^"ActButton") as Control)
		if not why.begins_with("went away"):
			return why
	return "it is written anew each time he comes near"


## Planted: the pointer chooses what it passes over, as it did. The ware bought is another one.
func _shop_planted() -> void:
	ExchangeWindow.planted_passing_chooses = true
	var w: ExchangeWindow = v.valley_gear.open_shop("market")
	await h.settle(4)
	var wares := _sockets(w._theirs)
	var want := wares[0].item.display_name
	var before := _count(w.gear)
	await _click(wares[0])
	await _act(w)
	var after := _count(w.gear)
	var got: Array = after.keys().filter(func(k: String) -> bool: return int(after[k]) > int(before.get(k, 0)))
	h.ok(got != [want], "MB1 planted: where passing over a ware chooses it, he pressed '%s' and bought %s" % [want, str(got)])
	ExchangeWindow.planted_passing_chooses = false


func _chest() -> void:
	var w: ExchangeWindow = v.valley_gear.open_chest(0)
	await h.settle(4)
	var loose := _sockets(w._mine).filter(func(k: ItemSocket) -> bool: return not k.worn)
	if not h.ok(loose.size() >= 2, "MB2 he has two things to lay in the chest (%d)" % loose.size()):
		return
	var n0 := w.their_things().size()
	if n0 == 0:                  # INTERFACE's window: an empty heap has no place that takes a drop (MOUSE_ONLY.md, row 7)
		await Mouse.drag(h.vp, (loose[0] as Control).get_global_rect().get_center(), (w._theirs.get_parent() as Control).get_global_rect().get_center())
		await h.settle(3)
		print("  KNOWN MB2 a thing dragged into the empty chest %s" % ("lies in it now: take this line out" if w.their_things().size() == 1 else "is not taken"))
		n0 = w.their_things().size()
		loose = _sockets(w._mine).filter(func(k: ItemSocket) -> bool: return not k.worn)
	var what := (loose[0] as ItemSocket).item.display_name
	var why := await _click(loose[0])
	h.ok(why == "" and w.their_things().size() == n0 + 1, "MB2 '%s' clicked goes into the chest %s" % [what, why])
	loose = _sockets(w._mine).filter(func(k: ItemSocket) -> bool: return not k.worn)
	if h.ok(not loose.is_empty(), "MB2 and there is another"):
		what = (loose[0] as ItemSocket).item.display_name
		await Mouse.drag(h.vp, (loose[0] as Control).get_global_rect().get_center(), (_sockets(w._theirs)[0] as Control).get_global_rect().get_center())
		await h.settle(3)
		h.ok(w.their_things().size() == n0 + 2, "MB2 '%s' dragged from the pack beside it lies there (%d)" % [what, w.their_things().size()])
	var n1 := w.their_things().size()
	why = await _click(_sockets(w._theirs)[0])
	h.ok(why == "" and w.their_things().size() == n1 - 1, "MB2 a click takes one out again %s" % why)


func _hub(sid: StringName) -> Control:
	v.action_open_realm_hub(sid)
	await h.settle(6)
	return v.hud_orchestrator.screens_host.active_screen()


func _pack() -> void:
	var s := await _hub(&"inventory")
	var gear: PlayerGear = s.get(&"gear")
	var done := false
	for st: Dictionary in gear.stacks():
		var it: ItemModel = st["item"]
		if GearCatalog.slots_for(it).is_empty():
			continue
		var k := s.find_child("Socket_pack_%d" % it.item_id, true, false) as Control
		if k == null:
			continue
		done = true
		var was := gear.slot_of(it.item_id)
		var why := await _click(k)
		var b := s.find_child("EquipActionButton", true, false) as Control
		var why2 := await _click(b)
		h.ok(why == "" and why2 == "" and gear.slot_of(it.item_id) != was, "MB3 '%s' pressed and put on or away by its button ('%s' -> '%s') %s %s" % [it.display_name, was, gear.slot_of(it.item_id), why, why2])
		break
	if not done:
		for d: Dictionary in [{"id": "weapon"}]:
			var worn: Array = s.find_children("Socket_slot_*", "Button", true, false).filter(func(n: Node) -> bool: return n.get(&"item") != null)
			if h.ok(not worn.is_empty(), "MB3 he has something to wear or to hold"):
				var it: ItemModel = (worn[0] as ItemSocket).item
				var why := await _click(worn[0] as Control)
				var why2 := await _click(s.find_child("EquipActionButton", true, false) as Control)
				h.ok(why == "" and why2 == "" and gear.slot_of(it.item_id) == "", "MB3 '%s' pressed and put away by its button %s %s" % [it.display_name, why, why2])


func _market() -> void:
	var s := await _hub(&"market")
	var st: Dictionary = s.get(&"_market_state")
	if bool(st.get("closed", false)):
		h.ok(false, "MB4 the market is open at ten in the morning")
		return
	var rows := s.find_children("GoodRow_*", "Button", true, false)
	if not h.ok(rows.size() >= 3, "MB4 the board has goods (%d)" % rows.size()):
		return
	var pick: Button = null
	for g: Dictionary in s.get(&"_goods_rows"):
		if int(g["stock"]) >= 3:
			pick = s.find_child("GoodRow_" + String(g["id"]), true, false) as Button
			if pick != rows[0]:
				break
	var nm := String(pick.name)
	var why := await _click(pick)
	h.ok(why == "" and "GoodRow_" + String(s.get(&"_selected_good_id")) == nm, "MB4 %s pressed is chosen %s" % [nm, why])
	var plus: Button = null
	for b: Node in s.find_children("*", "Button", true, false):
		if (b as Button).text == "+" and (b as Button).is_visible_in_tree():
			plus = b as Button
	why = await _click(plus)
	h.ok(why == "" and int(s.get(&"_qty")) == 2, "MB4 '+' makes it two %s" % why)
	var purse := v.session.purse.coin(0)
	why = await _click(s.find_child("ConfirmBuyButton", true, false) as Control)
	h.ok(why == "" and v.session.purse.coin(0) < purse and "GoodRow_" + String(s.get(&"_selected_good_id")) == nm, "MB4 bought, the purse %d -> %d, said: '%s' %s" % [purse, v.session.purse.coin(0), String(s.get(&"_error_message")), why])


## MB5: the hero's own marks. The name of a sign stands over the signs: they must not step away from under the pointer.
func _marks(s: Control) -> void:
	var bad: Array = []
	var n := 0
	for k: String in s.get(&"MARK_KINDS"):
		var b := s.find_child("Mark_" + k, true, false) as Button
		if b == null:
			continue
		n += 1
		var felt := [false]
		b.button_down.connect(func() -> void: felt[0] = true)
		await _click(b)
		if not felt[0]:
			bad.append(k)
	h.ok(n >= 3 and bad.is_empty(), "MB5 each of the %d signs for a mark takes a click%s" % [n, " but " + str(bad) if not bad.is_empty() else ""])
	var laid := s.find_children("MarkRow_*", "", true, false).size()
	h.ok(laid >= 1, "MB5 the marks laid stand in the list (%d)" % laid)
	(s.get_script() as GDScript).set(&"planted_no_room", true)
	v.hud_orchestrator.close_screens()
	s = await _hub(&"map")
	s.call(&"refresh")
	await h.settle(10)
	for r: Node in s.find_children("MarksHead", "Label", true, false):
		(r as Label).custom_minimum_size.y = 0.0
	await h.settle(3)
	var e := s.find_child("Mark_" + String((s.get(&"MARK_KINDS") as Array)[0]), true, false) as Control
	var ys := {}
	var at := e.get_global_rect().get_center()
	for _i in 8:
		Mouse.move(h.vp, at)
		await process_frame
		ys[e.get_global_rect().position.y] = true
	h.ok(ys.size() > 1, "MB5 planted: without the room kept the signs step under the pointer (%s)" % str(ys.keys()))
	(s.get_script() as GDScript).set(&"planted_no_room", false)


func _map() -> void:
	var s := await _hub(&"map")
	await h.settle(20)
	await _marks(s)
	s = v.hud_orchestrator.screens_host.active_screen()
	var c: Control = s.get(&"_map_canvas")
	var r := c.get_global_rect()
	var v0: Rect2 = c.call(&"view")
	await Mouse.glide(h.vp, r.get_center())
	for _i in 3:
		Mouse.button(h.vp, r.get_center(), true, MOUSE_BUTTON_WHEEL_UP)
		Mouse.button(h.vp, r.get_center(), false, MOUSE_BUTTON_WHEEL_UP)
		await h.settle(1)
	var v1: Rect2 = c.call(&"view")
	h.ok(v1.size.x < v0.size.x * 0.8, "MB5 the wheel brings the land nearer (%.0f m -> %.0f m wide)" % [v0.size.x, v1.size.x])
	await Mouse.drag(h.vp, r.get_center(), r.get_center() + Vector2(140, 60))
	var v2: Rect2 = c.call(&"view")
	h.ok(v2.position.distance_to(v1.position) > 1.0, "MB5 a drag moves the land (%s -> %s)" % [str(v1.position.round()), str(v2.position.round())])
	for _i in 5:
		Mouse.button(h.vp, r.get_center(), true, MOUSE_BUTTON_WHEEL_DOWN)
		Mouse.button(h.vp, r.get_center(), false, MOUSE_BUTTON_WHEEL_DOWN)
		await h.settle(1)
	var got := [0]
	c.connect(&"site_clicked", func(id: int) -> void: got[0] = id)
	for w: Dictionary in c.call(&"layout"):
		var at: Vector2 = (w["mark"] as Rect2).get_center()
		if int(w["id"]) != 0 and int(w.get("n", 1)) == 1 and Rect2(Vector2.ZERO, c.size).grow(-20.0).has_point(at):
			await Mouse.glide(h.vp, r.position + at)
			Mouse.button(h.vp, r.position + at, true)
			Mouse.button(h.vp, r.position + at, false)
			await h.settle(3)
			h.ok(int(got[0]) == int(w["id"]) and int(s.get(&"_selected_site_id")) == int(w["id"]), "MB5 a click on the place's sign chooses it (%d, %d)" % [int(w["id"]), int(s.get(&"_selected_site_id"))])
			return
	h.ok(false, "MB5 no single place stands on the chart to be pressed")


func _journal() -> void:
	var s := await _hub(&"journal")
	var tabs: Array = s.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).is_visible_in_tree() and not (b as Button).disabled)
	var tried := 0
	for i in tabs.size():
		if not is_instance_valid(tabs[i]):
			break                                        # the page wrote itself anew
		var why := await _click(tabs[i] as Control)
		tried += 1
		if why != "":
			h.ok(false, "MB6 the journal's button %d: %s" % [i, why])
	h.ok(tried >= 2 and v.hud_orchestrator.is_screens_open(), "MB6 %d of the journal's buttons pressed, the page still stands" % tried)
	var why := await _press(v.hud_orchestrator.screens_host, "Close")
	h.ok(why == "" and not v.hud_orchestrator.is_screens_open(), "MB6 a click on Close shuts the hub %s" % why)


func _talk() -> void:
	v.overhaul_probe_open("talk")
	await h.settle(6)
	var p: Object = ValleyTalk.of(v).get(&"panel")
	var btns: Array = p.call(&"choice_buttons")
	if not h.ok(btns.size() >= 2, "MB7 the talk has choices (%d)" % btns.size()):
		return
	var line := String((p.get(&"_text") as RichTextLabel).get_parsed_text()) if p.get(&"_text") is RichTextLabel else ""
	var why := await _click(btns[0] as Control)
	await h.settle(6)
	var now := String((p.get(&"_text") as RichTextLabel).get_parsed_text()) if p.get(&"_text") is RichTextLabel else "?"
	h.ok(why == "" and now != line, "MB7 the first question asked by a click is answered %s" % why)
	why = await _press(p.get(&"_root") as Node, "Farewell")
	await create_timer(2.5).timeout                  # his last word stands for two seconds
	h.ok(not ValleyTalk.of(v).is_open(), "MB7 farewell by a click ends the talk %s" % why)


func _board() -> void:
	v.action_open_notice_board()
	await h.settle(6)
	var nb: NoticeBoardView = null
	for n: Node in v.find_children("*", "NoticeBoardView", true, false):
		if (n as Control).is_visible_in_tree():
			nb = n as NoticeBoardView
	if not h.ok(nb != null, "MB8 the board stands"):
		return
	var writs: Array = nb._contract_list_box.find_children("*", "Button", true, false)
	if h.ok(not writs.is_empty(), "MB8 the board has writs (%d)" % writs.size()):
		var got := [0]
		nb.contract_selected.connect(func(id: int) -> void: got[0] = id)
		var why := await _click(writs.back() as Control)
		h.ok(why == "" and int(got[0]) != 0, "MB8 the last writ pressed is read %s" % why)
	var why2 := await _press(v.hud_orchestrator, "Close")
	h.ok(why2 == "" and not v.hud_orchestrator.is_notice_board_open(), "MB8 a click closes the board %s" % why2)


func _rest() -> void:
	ValleyRest.of(v).open_wait()
	await h.settle(4)
	var card: Control = v.hud_orchestrator.interaction_card
	var t0 := ValleyOrientation.visible_minute(v)
	var b := card.call(&"choice_button_at", 0) as Button
	var words := b.text if b != null else ""
	var why := await _click(b)
	await h.settle(30)
	h.ok(why == "" and ValleyOrientation.visible_minute(v) - t0 >= 20, "MB9 '%s' pressed: the clock went on by %d min %s" % [words, ValleyOrientation.visible_minute(v) - t0, why])


func _settings() -> void:
	v.pause_menu.open()
	await h.settle(3)
	var why := await _press(v.pause_menu, "SettingsMenuButton")
	var sw: Control = v.pause_menu.settings_window()
	if not h.ok(why == "" and v.pause_menu.is_settings_open(), "MB10 a click opens Settings %s" % why):
		return
	var did := {"slider": false, "box": false, "list": false}
	for tab: String in sw.call(&"tab_ids"):
		await _click(sw.find_child("Tab_" + tab, true, false) as Control)
		for c: Control in Mouse.workable_under(sw):
			if not is_instance_valid(c) or not c.is_visible_in_tree():
				continue
			if c is HSlider and not did["slider"] and (c as HSlider).max_value > (c as HSlider).min_value:
				did["slider"] = true
				var sl := c as HSlider
				await Mouse.wheel_to(sl, h.vp)
				var r := sl.get_global_rect()
				var was := sl.value
				var to := 0.2 if sl.ratio > 0.5 else 0.8
				await Mouse.drag(h.vp, r.position + Vector2(r.size.x * sl.ratio, r.size.y * 0.5), r.position + Vector2(r.size.x * to, r.size.y * 0.5))
				h.ok(is_instance_valid(sl) and not is_equal_approx(sl.value, was), "MB10 %s: the slider '%s' dragged from %.2f to %.2f" % [tab, sl.name, was, sl.value if is_instance_valid(sl) else -1.0])
			elif (c is CheckBox or c is CheckButton) and not did["box"]:
				did["box"] = true
				var on := (c as BaseButton).button_pressed
				why = await _click(c)
				h.ok(why == "" and is_instance_valid(c) and (c as BaseButton).button_pressed != on, "MB10 %s: the box '%s' ticked %s" % [tab, c.name, why])
			elif c is OptionButton and not did["list"] and (c as OptionButton).item_count > 1:
				did["list"] = true
				var ob := c as OptionButton
				var had := ob.selected
				why = await _click(ob)
				var pop := ob.get_popup()
				var want := (had + 1) % ob.item_count
				var at := Vector2(pop.position) + Vector2(pop.size.x * 0.5, pop.size.y * (want + 0.5) / ob.item_count)
				var up := pop.visible
				await h.settle(20)
				await Mouse.glide(h.vp, at)
				Mouse.button(h.vp, at, true)
				await h.settle(1)
				Mouse.button(h.vp, at, false)
				await h.settle(3)
				h.ok(why == "" and up and is_instance_valid(ob) and ob.selected == want, "MB10 %s: the list '%s' opens at a click and gives its entry %d (has %d) %s" % [tab, c.name, want, ob.selected if is_instance_valid(ob) else -1, why])
				if is_instance_valid(pop) and pop.visible:
					pop.hide()
	for k: String in did:
		if not did[k]:
			print("  INFO MB10 Settings has no %s" % k)
	why = await _click(Mouse.way_out(sw))
	h.ok(why == "" and not v.pause_menu.is_settings_open(), "MB10 a click leaves Settings %s" % why)
	v.pause_menu.close(true)
	# The largest text on its smallest canvas: the window goes over the pause column, not off the screen.
	await h.set_row(1.75, Vector2i(AccessibilityLive.smallest_canvas(1.75)))
	for planted: bool in [false, true]:
		(preload("res://ui/kit/ui_window.gd") as GDScript).set(&"planted_off_edge", planted)
		v.pause_menu.open()
		await h.settle(3)
		await _press(v.pause_menu, "SettingsMenuButton")
		sw = v.pause_menu.settings_window()
		(sw.get(&"_win") as Control).call(&"_layout")
		await h.settle(3)
		var b := Mouse.way_out(sw)
		var in_sight := b != null and Rect2(Vector2.ZERO, Vector2(h.CANVAS)).encloses(b.get_global_rect())
		if planted:
			h.ok(not in_sight, "MB10 planted: the window as it was runs off the screen (%s)" % str(b.get_global_rect()))
		else:
			why = await _click(b)
			h.ok(in_sight and why == "" and not v.pause_menu.is_settings_open(), "MB10 with the largest text Back is on the screen %s and a click takes it %s" % [str(b.get_global_rect()), why])
		if v.pause_menu.is_settings_open():
			sw.call(&"close")
		v.pause_menu.close(true)
		await h.settle(3)
	(preload("res://ui/kit/ui_window.gd") as GDScript).set(&"planted_off_edge", false)
	await h.set_row(1.0, Vector2i(1600, 900))


func _pause() -> void:
	v.pause_menu.open()
	await h.settle(3)
	var why := await _press(v.pause_menu, "QuickSaveMenuButton")
	var said := String((v.pause_menu.find_child("PauseFeedbackLabel", true, false) as Label).text)
	h.ok(why == "" and said != "", "MB11 Save pressed, it says '%s' %s" % [said, why])
	why = await _press(v.pause_menu, "ResumeButton")
	h.ok(why == "" and not v.pause_menu.visible and not paused, "MB11 Resume leads back to play %s" % why)


func _photo() -> void:
	v.action_toggle_photo_mode(true)
	await h.settle(4)
	var pm := v.hud_orchestrator.photo_mode
	var hud := pm.get(&"_hud_root") as Control
	h.ok(pm.active and hud != null, "MB12 the photo mode stands")
	var yaw := pm.yaw_deg
	await Mouse.drag(h.vp, Vector2(900, 500), Vector2(1100, 540))
	h.ok(not is_equal_approx(pm.yaw_deg, yaw), "MB12 a drag turns the camera (%.1f -> %.1f)" % [yaw, pm.yaw_deg])
	var f := pm.filter_preset
	var why := await _press(hud, "PhotoFilter")
	h.ok(why == "" and pm.filter_preset != f, "MB12 'Filter' changes it (%s -> %s) %s" % [f, pm.filter_preset, why])
	why = await _press(hud, "PhotoHide")
	var hid := pm.hud_hidden
	await Mouse.glide(h.vp, Vector2(1000, 500))
	Mouse.button(h.vp, Vector2(1000, 500), true)
	Mouse.button(h.vp, Vector2(1000, 500), false)
	await h.settle(2)
	h.ok(why == "" and hid and not pm.hud_hidden, "MB12 the card hidden by a click comes back with the next %s" % why)
	var shots := [0]
	# Without a window there is no picture to write: there the button's own call is counted.
	if DisplayServer.get_name() == "headless":
		(Mouse.find_button(hud, "PhotoTake") as Button).pressed.connect(func() -> void: shots[0] += 1)
	else:
		pm.photo_exported.connect(func(_s: int, _r: Dictionary) -> void: shots[0] += 1)
	why = await _press(hud, "PhotoTake")
	h.ok(why == "" and int(shots[0]) == 1, "MB12 a click takes the picture (%d) %s" % [int(shots[0]), why])
	why = await _press(hud, "PhotoLeave")
	h.ok(why == "" and not pm.active, "MB12 a click leaves the photo mode %s" % why)


func _forge() -> void:
	var s := await _hub(&"crafting")
	var want: Button = null
	for n: Node in s.find_children("*", "Button", true, false):
		var bt := n as Button
		if bt.is_visible_in_tree() and not bt.disabled and bt.pressed.get_connections().any(func(c: Dictionary) -> bool: return (c["callable"] as Callable).get_method() == &"select_blueprint"):
			want = bt
	var heard := {"pattern": "", "made": 0, "no": ""}
	s.connect(&"blueprint_selected", func(_slot: int, id: String) -> void: heard["pattern"] = id)
	s.connect(&"item_crafted", func(_slot: int, _it: Variant) -> void: heard["made"] = 1)
	s.connect(&"craft_failed", func(_slot: int, why0: String) -> void: heard["no"] = why0)
	if h.ok(want != null, "MB13 the page has patterns to choose"):
		var id := String((want.pressed.get_connections()[0]["callable"] as Callable).get_bound_arguments()[0])
		var why := await _click(want)
		h.ok(why == "" and String(heard["pattern"]) == id, "MB13 the last pattern (%s) pressed is chosen: '%s' %s" % [id, heard["pattern"], why])
	var why2 := await _click(s.find_child("ForgeExecuteButton", true, false) as Control)
	h.ok(why2 == "shut" or (why2 == "" and (int(heard["made"]) == 1 or String(heard["no"]) != "")), "MB13 the smith's button: %s, made %d, refused '%s'" % [why2, int(heard["made"]), heard["no"]])
