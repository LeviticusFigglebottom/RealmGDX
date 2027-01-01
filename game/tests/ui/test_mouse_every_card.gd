extends "res://tests/ui/test_every_card.gd"
## The cards of test_every_card.gd by the mouse alone (docs/cloud/t/MOUSE_ONLY.md): nothing but InputEventMouse goes in.
##
##   cursor   the pointer is free while the card stands (MouseCaptureOwner)
##   reach    the pointer gets hold of every button that can be taken, the wheel turned to it (MouseReachAudit)
##   out      a click puts the card away and the hero walks again
##   PF       planted: a button under a clear sheet, one that takes no mouse, one off the screen and one that steps away are caught
##   godot --headless --path game --script res://tests/ui/test_mouse_every_card.gd   (exit = failures)

const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")
const TWO_SCREENS := [{"text": 1.0, "canvas": Vector2i(1600, 900)}, {"text": 1.75, "canvas": Vector2i.ZERO}]


func _run() -> void:
	print("=== test_mouse_every_card ===")
	only = OS.get_environment("CARD_ONLY")
	pad_too = false                      # the longest stage of each story stands for the rest
	Host.for_mouse = true
	h = Host.new(self)
	v = await h.open_valley("mouse_every_card")
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	await h.settle(20)
	_ready_the_world()
	for row: Dictionary in TWO_SCREENS:
		var canvas: Vector2i = row["canvas"]
		if canvas == Vector2i.ZERO:
			canvas = Vector2i(AccessibilityLive.smallest_canvas(float(row["text"])))
		await h.set_row(float(row["text"]), canvas)
		h.row_tag = "%.2f %dx%d " % [h.TEXT_MAX, h.CANVAS.x, h.CANVAS.y]
		for c: Array in _cards():
			if only == "" or String(c[0]).contains(only):
				await _walk(String(c[0]), c[1])
	if only in ["", "planted"]:
		MouseCaptureOwner.planted_deaf = true
		ValleyRest.of(v).open_wait()
		await h.settle(3)
		h.ok(_card() != null and MouseCaptureOwner.of(v, 0).desired_mode() == Input.MOUSE_MODE_CAPTURED, "PF0 planted: a card that does not ask for the pointer is caught")
		MouseCaptureOwner.planted_deaf = false
		await _put_away()
		await planted(h)
		h.ok(only != "" or walked.size() >= 60, "ALL %d different cards were opened and tried" % walked.size())
	quit(await h.finish("MOUSE_EVERY_CARD_SUMMARY"))


func _walk(tag: String, opener: Callable) -> void:
	await _put_away()
	opener.call()
	await h.settle(3)
	var c := _card()
	if c == null and nobody.has(tag.get_slice(" / ", 1)):
		return
	if not h.ok(c != null, h.row_tag + tag + ": the card opens"):
		return
	walked[tag] = true
	var own := MouseCaptureOwner.of(v, 0)
	h.ok(own.desired_mode() == Input.MOUSE_MODE_VISIBLE, h.row_tag + tag + ": the pointer is free")
	var win := c.get(&"window") as Control
	var r: Dictionary = await Mouse.reach(win, h.vp)
	h.ok((r["missed"] as Array).is_empty() and int(r["held"]) > 0, "%s%s: the pointer gets hold of all %d things%s" % [h.row_tag, tag, int(r["held"]),
		": MISSED " + Mouse.summary(r["missed"]) if not (r["missed"] as Array).is_empty() else ""])
	for k: String in r["key_only"]:
		print("  KEYCAP %s | %s" % [tag, k])
	if _card() == null:
		h.ok(false, h.row_tag + tag + ": the card stands while it is only looked at")
		return
	var out := Mouse.way_out(win)
	var why := await Mouse.click(h.vp, out)
	await h.settle(3)
	h.ok(why == "" and _card() == null and v.player_ctrl.input_enabled, "%s%s: a click on '%s' puts it away and he walks again%s" % [h.row_tag, tag,
		String((out as Button).text) if out is Button else "nothing", " (%s; card %s, walks %s)" % [why, "gone" if _card() == null else "stands", str(v.player_ctrl.input_enabled)] ])


## Faults set on purpose: each must be caught, and a sound button beside them must not.
static func planted(host: Host) -> void:
	await host.set_row(1.0, Vector2i(1600, 900))
	var page := Control.new()
	page.size = Vector2(600, 400)
	page.position = Vector2(100, 100)
	host.vp.add_child(page)
	var made: Array[Button] = []
	for i in 4:
		var b := Button.new()
		b.name = ["Sound", "Covered", "NoMouse", "Outside"][i]
		b.text = String(b.name)
		b.size = Vector2(140, 44)
		b.position = Vector2(10, 10 + 60 * i) if i < 3 else Vector2(1700, 10)
		page.add_child(b)
		made.append(b)
	made[2].mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := ColorRect.new()
	sheet.name = "Sheet"
	sheet.color = Color(0, 0, 0, 0)
	sheet.position = made[1].position
	sheet.size = made[1].size
	page.add_child(sheet)
	var box := ScrollContainer.new()
	box.size = Vector2(200, 120)
	box.position = Vector2(300, 10)
	page.add_child(box)
	var col := VBoxContainer.new()
	box.add_child(col)
	for i in 12:
		var b := Button.new()
		b.name = "Row%d" % i
		b.text = "Row %d" % i
		col.add_child(b)
	await host.settle(3)
	var pressed := [0]
	for b: Node in page.find_children("*", "Button", true, false):
		(b as Button).pressed.connect(func() -> void: pressed[0] += 1)
	var r: Dictionary = await Mouse.reach(page, host.vp)
	var names: Array = (r["missed"] as Array).map(func(m: Dictionary) -> String: return String(m["name"]).get_slice(" ", 0))
	names.sort()
	host.ok(names == ["Covered", "NoMouse", "Outside"], "PF1 planted: a covered button, a mouse-blind one and one off the screen are caught, 13 sound ones are not (%s)" % Mouse.summary(r["missed"]))
	host.ok(pressed[0] == 0, "PF2 looking does nothing: %d buttons fired" % int(pressed[0]))
	var last := col.get_child(11) as Button
	var why := await Mouse.click(host.vp, last)
	host.ok(why == "" and pressed[0] == 1 and box.scroll_vertical > 0, "PF3 a whole click fires once, the wheel turned to it (%s, %d)" % [why, int(pressed[0])])
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b: Node in col.get_children():
		(b as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.scroll_vertical = 0
	await host.settle(2)
	host.ok(await Mouse.wheel_to(last, host.vp) != "", "PF4 planted: a list the wheel cannot turn is caught")
	# A button that steps from under the pointer each time it comes is not saved by aiming twice.
	var shy := made[0]
	var home := shy.position
	shy.mouse_entered.connect(func() -> void: shy.position = home + Vector2(0, 160))
	shy.mouse_exited.connect(func() -> void: shy.position = home)
	page.size = Vector2(600, 60)
	var r2: Dictionary = await Mouse.reach(page, host.vp)
	host.ok((r2["missed"] as Array).any(func(m: Dictionary) -> bool: return String(m["name"]).begins_with("Sound")), "PF5 planted: a button that steps away from the pointer is caught (%s)" % Mouse.summary(r2["missed"], 2))
	page.queue_free()
	await host.settle(2)
