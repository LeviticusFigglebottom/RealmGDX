extends "res://tests/ui/test_keys_come_back.gd"
## A9, the search: a player who opens and shuts whatever comes to hand, in no order, STEPS times from a fixed seed, in the inn late in
## the evening (23:30, the owner's hour). After every step after which nothing stands open he must walk. Real events only: page keys,
## Esc, the pad's B, E, clicks, two keys in one frame, a page opened with W, Shift or the mouse button still down.
## Rest (N), surrender (Y held) and sitting (X) are test_keys_come_back's: each is known to hold him, so here they are left alone.
## Each loss is told with WHO holds the keys and the last twelve steps.
##   godot --headless --path game --script res://tests/ui/test_keys_random_walk.gd -- seed=1 steps=500

const LATE_MIN := 330
var seed_ := 1
var steps := 500
var _last: Array[String] = []


## Who has the keys, by name.
func _holders() -> Array[String]:
	var h := _hud()
	var out: Array[String] = []
	var on := {"pause": _menu().visible, "screens": h.is_screens_open(), "console": h.is_dev_console_open(), "photo": h.is_photo_mode_open(),
		"codex": h.is_codex_open(), "notices": h.is_notice_board_open(), "atlas": h.is_atlas_open(), "card": h.is_interaction_card_open(),
		"signpost": la.realm_travel_signpost.is_overlay_open(), "the bus refuses him": _refusals() != ""}
	if where == "flagon":
		on.merge({"talk": w.panel.visible, "activity": w.is_inn_activity_open(), "tales": w.is_inn_tales_gear_open(), "rest": w.bubble.resting})
	for k: String in on:
		if on[k]:
			out.append(k)
	var a := _pc().actor
	for k: String in ["yielded", "sitting", "bench", "dead"]:
		var v: Variant = a.get(k)
		if v != null and v and String(str(v)) != "":
			out.append("body:" + k)
	for m: Variant in _pc().muted_actions:
		out.append("muted:%s" % m)
	if not _pc().input_enabled:
		out.append("input off")
	if paused:
		out.append("tree paused")
	return out


func _step(r: RandomNumberGenerator) -> String:
	var names := PAGES.keys()
	var a: String = names[r.randi_range(0, names.size() - 1)]
	var b: String = names[r.randi_range(0, names.size() - 1)]
	match r.randi_range(0, 13):
		0, 1, 2:
			await _key(PAGES[a])
			return a
		3, 4:
			await _key(KEY_ESCAPE)
			return "Esc"
		5:
			await _pad(JOY_BUTTON_B)
			return "pad B"
		6:
			_put(PAGES[a], true)
			_put(PAGES[b], true)
			await _frames(2)
			_put(PAGES[a], false)
			_put(PAGES[b], false)
			await _frames(4)
			return "%s+%s at once" % [a, b]
		7:
			await _key(PAGES[a])
			_put(KEY_ESCAPE, true)
			_put(PAGES[b], true)
			await _frames(1)
			_put(KEY_ESCAPE, false)
			_put(PAGES[b], false)
			await _frames(4)
			return "%s, then Esc and %s in one frame" % [a, b]
		8:
			var held: Key = [KEY_W, KEY_SHIFT, KEY_CTRL][r.randi_range(0, 2)]
			_put(held, true)
			await _frames(3)
			await _key(PAGES[a])
			_put(held, false)
			await _frames(3)
			return "%s with %s down" % [a, OS.get_keycode_string(held)]
		9:
			var at := Vector2(r.randf() * root.size.x, r.randf() * root.size.y)
			var btn: Array = root.find_children("*", "BaseButton", true, false).filter(func(n: Node) -> bool:
				return (n as BaseButton).is_visible_in_tree() and not _leaves(n as BaseButton))
			var what := "nothing"
			if not btn.is_empty():
				var x := btn[r.randi_range(0, btn.size() - 1)] as BaseButton
				at = x.get_global_rect().get_center()
				what = String(x.name)
			else:
				return "no button"
			await _press_at(at)
			return "click on %s" % what
		10:
			await _key(KEY_E)
			return "E"
		11:                                              # pressed and let go inside one frame
			_put(PAGES[a], true)
			_put(PAGES[a], false)
			await _frames(4)
			return "%s tapped" % a
		12:                                              # he puts something on, takes it off, eats it
			return await _use_a_thing(r)
		_:
			await _key(KEY_TAB)
			return "Tab"


## The pack, a thing in it, and the first button of its tag: real clicks.
func _use_a_thing(r: RandomNumberGenerator) -> String:
	if _open():
		return "nothing"
	await _key(KEY_I)
	await _frames(4)
	var inv: InventoryScreen = _hud().screens_host.inventory_screen
	if not _hud().is_screens_open() or inv == null or not inv.is_visible_in_tree():
		return "I, no pack"
	var things: Array = (inv.get(&"_bag_list") as Node).get_children().filter(func(n: Node) -> bool: return n is BaseButton and not n.is_queued_for_deletion())
	if things.is_empty():
		return "I, the pack is empty"
	await _press_at((things[r.randi_range(0, things.size() - 1)] as Control).get_global_rect().get_center())
	var act := inv.find_child("EquipActionButton", true, false) as BaseButton
	if act == null or act.disabled:
		return "I and a thing without a use"
	var what := String((act as Button).text)
	act.pressed.emit()
	await _frames(4)
	return "I and \"%s\"" % what


## Buttons that end the game or the journey, save, load, or take a rest.
func _leaves(b: BaseButton) -> bool:
	var t := (String(b.name) + " " + (String((b as Button).text) if b is Button else "")).to_lower()
	for no: String in ["quit", "leave", "exit", "title", "load", "save", "travel", "rest", "sleep", "delete", "journey", "desktop", "bind", "reset"]:
		if t.contains(no):
			return true
	return false


func _press_at(at: Vector2) -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
		await _frames(2)
	await _frames(3)


func _alone() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("seed="):
			seed_ = int(s.trim_prefix("seed="))
		if s.begins_with("steps="):
			steps = int(s.trim_prefix("steps="))
	if where == "flagon":
		w.bubble.advance_minutes(LATE_MIN)
	await _ticks(30)
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var walked := 0
	var lost := {}
	var stuck := 0
	for i in steps:
		if not is_instance_valid(w) or la.active_world != w:
			print("  step %d: he is elsewhere now (%s); the walk ends" % [i, str(_last.slice(-3))])
			break
		_last.append(await _step(r))
		_last = _last.slice(-12)
		if _open():
			stuck += 1
			if stuck < 12:
				continue
			if await _shut() >= 6 and _open():       # six Esc do not shut it
				lost["will not shut: " + str(_holders())] = int(lost.get("will not shut: " + str(_holders()), 0)) + 1
				print("  LOST step %d, will not shut: %s after %s" % [i, str(_holders()), str(_last)])
				_right()
		stuck = 0
		await _on_his_feet()
		var who := _holders()
		var why := await _walks()
		walked += 1
		if why == "":
			continue
		await _ticks(30)
		await _on_his_feet()
		if await _walks() == "":                      # he was only slow: a page's last frame, a stumble
			continue
		var k := str(who)
		lost[k] = int(lost.get(k, 0)) + 1
		print("  LOST step %d, held by %s: %s after %s" % [i, k, why, str(_last)])
		_right()
		await _frames(6)
	_row += walked
	_ok("KR1", walked > steps / 5, "he was free to walk often enough for the search to mean something", "%d of %d steps" % [walked, steps])
	_ok("KR2", lost.is_empty(), "seed %d, %d steps: whenever nothing stands open he walks" % [seed_, steps], str(lost))

