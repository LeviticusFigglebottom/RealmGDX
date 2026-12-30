extends SceneTree
## The pages of the Flagon's hall (kettle, dice, notices, peddler, songs, guest-book) by keys and by pad, on the card a player
## sees: without a window the game shows the old numbered panels instead, which no player meets (ModalCard.active; QA audit 13
## row 3 was played on those). The real InnEvening, real presses.
##   HP1  each page opens with the focus on a choice, and every open row shows its number (InteractionCard)
##   HP6  the number takes its row
##   HP2  the arrow goes to the next choice and Enter takes it; the page is still there with the focus in it
##   HP3  the same with the pad: its cross, its lower button
##   HP4  Esc shuts the page, the pad's right button too, and no menu opens behind it
##   HP5  PLANTED FAULT: a card with the focus taken off is seen by HP1's own look
##   HP6  the bounty post has the bills of the town's own board, so a journey stands behind the room here as in play. Each is taken by keys
##        until none hangs: the row is shut then and says so, the page keeps the focus, and the next arrow leads on to a row that is open
##   godot --headless --path game --script res://scenes/inn/tests/test_hall_pages_by_keys.gd   (exit = failures)
## In a window nothing is forced: the card is the game's own choice there. `-- one` one page, by keys alone; `out=<dir>` its picture.

const ModalCard := preload("res://ui/kit/modal_card.gd")

var _p := 0
var _f := 0
var sc: Node = null
var _took: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		root.push_input(ev)
		await _frames(2)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		ev.pressed = down
		root.push_input(ev)
		await _frames(2)


func _picture(name_: String) -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out=") and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a.trim_prefix("out=").path_join("hall_%s.png" % name_))


func _is_open() -> bool:
	return sc.is_inn_activity_open() or sc.is_inn_tales_gear_open()


func _open(host: Node, sid: String) -> Control:
	_took.clear()
	if host == sc.hearth_activities:
		sc.action_open_inn_activity(sid, 0)
	else:
		sc.action_open_inn_tales_gear(sid, 0)
	await _frames(4)
	for c: Node in host.find_children(ModalCard.NODE_NAME, "Control", true, false):
		if (c as Control).is_visible_in_tree():
			if not c.has_meta(&"hp"):
				c.set_meta(&"hp", true)
				c.connect(&"choice_selected", func(id: String) -> void: _took.append(id))
			return c
	return null


## The row that has the focus, "" for none.
func _focus(card: Control) -> String:
	var fo := root.gui_get_focus_owner()
	for id: String in card.call(&"choice_ids"):
		if card.call(&"choice_button", id) == fo:
			return id
	return ""


func _last_bill() -> void:
	var acts: Object = sc.hearth_activities
	var card := await _open(acts, "inn_bounty_post")
	var taken := 0
	while not (acts.call(&"bills", 0) as Array).is_empty() and taken < 40:
		var before := (acts.call(&"bills", 0) as Array).size()
		for _i in 6:
			if _focus(card) == "1":
				break
			await _key(KEY_DOWN)
		await _key(KEY_ENTER)
		await _frames(4)
		var now: Array = acts.call(&"bills", 0)
		if now.size() == before and String((acts.call(&"get_last_receipt") as Dictionary).get("error", "")) != "":
			break
		taken += 1
	var row := card.call(&"choice_button", "1") as Button
	var shut := row != null and row.disabled and (acts.call(&"bills", 0) as Array).is_empty()
	var inside := bool(card.call(&"has_focus_inside"))
	_took.clear()
	var open_at := ""
	for _i in 4:
		await _key(KEY_DOWN)
		var id := _focus(card)
		if id != "" and not (card.call(&"choice_button", id) as Button).disabled:
			open_at = id
			break
	await _key(KEY_ENTER)
	await _frames(4)
	_ok("HP6", taken > 0 and shut and inside and open_at != "" and _took == [open_at], "the last bill taken by keys: its row is shut, the page keeps the focus and goes on",
		"%d taken, row '%s', focus inside %s, then %s took %s" % [taken, row.text if row != null else "", inside, open_at, _took])
	await _key(KEY_ESCAPE)
	await _frames(4)


func _run() -> void:
	root.size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	ModalCard.force = DisplayServer.get_name() == "headless"
	var one := OS.get_cmdline_user_args().has("one")
	sc = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.local_preset = "sellsword"
	root.add_child(sc)
	await _frames(16)
	while not sc.mview.stream.complete():
		await _frames(5)
	var s := ValleySession.new()
	_ok("HP6", bool(s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 2, "player_slots": [0]}).get("ok", false)), "a journey stands behind the room")
	s.deeds.join_slot(0)
	var own := {"s": s}
	sc.hearth_activities.set(&"_journey", func() -> ValleySession: return own["s"])
	var pages := 0
	var shut := 0
	for host: Node in [sc.hearth_activities, sc.patron_tales_gear]:
		for sid: String in host.call(&"get_station_positions"):
			if one and pages > 0:
				continue
			pages += 1
			for pad: bool in ([false] if one else [false, true]):
				var how := "%s, %s" % [sid, "pad" if pad else "keys"]
				var card := await _open(host, sid)
				if card == null:
					_ok("HP1", false, how + ": the card is up")
					continue
				var open_rows := 0
				var numbered := 0
				for id: String in card.call(&"choice_ids"):
					var b := card.call(&"choice_button", id) as Button
					open_rows += int(not b.disabled)
					numbered += int(b.text.strip_edges().left(1).is_valid_int())
				var first := _focus(card)
				await _picture(sid)
				if not pad:
					_ok("HP1", first != "" and numbered == open_rows, how + ": it opens with the focus on a choice, every open row bears its number", "focus '%s', %d open, %d numbered" % [first, open_rows, numbered])
				if pad:
					await _pad(JOY_BUTTON_DPAD_DOWN)
				else:
					await _key(KEY_DOWN)
				var second := _focus(card)
				if pad:
					await _pad(JOY_BUTTON_A)
				else:
					await _key(KEY_ENTER)
				await _frames(4)
				_ok("HP3" if pad else "HP2", second != "" and (second != first or open_rows < 2) and _took == [second] and _is_open() and bool(card.call(&"has_focus_inside")),
					how + ": down one, taken, and the page keeps the focus", "%s -> %s, took %s, open %s" % [first, second, _took, _is_open()])
				if not pad:
					var ids: PackedStringArray = card.call(&"choice_ids")
					for i in mini(ids.size(), 9):
						if not (card.call(&"choice_button_at", i) as Button).disabled:
							_took.clear()
							await _key((KEY_1 + i) as Key)
							await _frames(4)
							_ok("HP6", _took == [ids[i]], how + ": the number %d takes its row" % (i + 1), str(_took))
							break
				if pad:
					await _pad(JOY_BUTTON_B)
				else:
					await _key(KEY_ESCAPE)
				await _frames(4)
				var gone := not _is_open() and not bool(sc.menu.visible)
				shut += int(gone)
				_ok("HP4", gone, how + ": shut, and no menu behind it", "open %s, menu %s" % [_is_open(), sc.menu.visible])
				if bool(sc.menu.visible):
					sc.menu.close()
				if _is_open():
					sc.action_close_inn_activity()
					sc.action_close_inn_tales_gear()
				await _frames(3)
	_ok("HP4", (pages == 1 and shut == 1 if one else pages >= 5 and shut == pages * 2), "all pages of the hall were gone through", "%d pages" % pages)
	if not one:
		await _last_bill()
	var last := await _open(sc.hearth_activities, String((sc.hearth_activities.call(&"get_station_positions") as Dictionary).keys()[0]))
	root.gui_release_focus()
	_ok("HP5", last != null and _focus(last) == "", "PLANTED FAULT: a page without the focus is seen")
	ModalCard.force = false
	own["s"] = null
	sc.queue_free()
	await _frames(4)
	print("HALL PAGES BY KEYS: %d passed, %d failed" % [_p, _f])
	quit(_f)
