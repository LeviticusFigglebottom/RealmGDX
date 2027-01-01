extends "res://tests/w_travel/test_w_stall_day_live.gd"
## Cloud W (the lead, 31 December: a newcomer with a mouse): the day he stands behind his own stall, done with the pointer alone.
## New Journey, "A Merchant's Life", seed 11. Only the walk to the reeve's door and the key there are the keyboard's; from then on every row
## is brought into view by the wheel and pressed by real InputEventMouse through the window, never by its signal.
##   SM1  the place is let and he stands at his table
##   SM2  two goods are laid out, one of them dearer, and one is taken off again
##   SM3  every answer of the day is pressed; the purse and the pack move copper for copper
##   SM4  the count is read and put away, and nothing is left open
##   SM5  PLANTED: with something lying over the card the pointer finds no row
##   godot --headless --path game --script res://tests/w_travel/test_w_stall_mouse_live.gd

var missed: Array[String] = []


func _mouse(at: Vector2, which := 0, down := false) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if which == 0 else InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	if e is InputEventMouseButton:
		(e as InputEventMouseButton).button_index = which as MouseButton
		(e as InputEventMouseButton).pressed = down
		(e as InputEventMouseButton).factor = 1.0
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down and which == MOUSE_BUTTON_LEFT else 0
	root.push_input(e, true)


func _button(id: String) -> Button:
	var c := p.card() if p.card_open() else null
	for i in 32:
		var b: Button = c.call(&"choice_button_at", i) as Button if c != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


## Headless the window is 2 x 2 whatever it is told, and a mouse outside it is over nothing: the picture is stretched to the game's own
## size (the game sets its own scale when it begins, so it is asked for at each press).
func _window() -> void:
	if root.get_visible_rect().size.is_equal_approx(Vector2(1600, 900)):
		return
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	await p.frames(3)


## The pointer goes to the row `id` and presses it. "" when that is what was under it.
func _point(id: String) -> String:
	var b := _button(id)
	if b == null or b.disabled:
		return "no such row"
	await _window()
	var box := b.get_parent()
	while box != null and not (box is ScrollContainer):
		box = box.get_parent()
	if box != null:
		for _i in 60:
			var room := (box as ScrollContainer).get_global_rect()
			var r := b.get_global_rect()
			if room.grow(1.0).encloses(r):
				break
			var turn := MOUSE_BUTTON_WHEEL_UP if r.position.y < room.position.y else MOUSE_BUTTON_WHEEL_DOWN
			_mouse(room.get_center())
			_mouse(room.get_center(), turn, true)
			_mouse(room.get_center(), turn, false)
			await p.frames(1)
	var at := b.get_global_rect().get_center()
	root.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)          # headless the window never hears that the pointer is over it
	_mouse(at)
	await p.frames(2)
	var over := root.gui_get_hovered_control()
	if over != b and (over == null or not b.is_ancestor_of(over)):
		return "%s lies over it at %s (window %s, pointer mode %d)" % [str(over), str(at), str(root.get_visible_rect()), Input.mouse_mode]
	_mouse(at, MOUSE_BUTTON_LEFT, true)
	await p.frames(1)
	_mouse(at, MOUSE_BUTTON_LEFT, false)
	return ""


func _click(id: String) -> bool:
	var why := await _point(id)
	await p.frames(4)
	if why != "":
		missed.append("%s: %s" % [id, why])
	return why == ""


func _run() -> void:
	p = QP.new(self, "stall_mouse")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_ok("SM0", false, "A Merchant's Life begins", str(b))
		quit(1)
		return
	await p.frames(30)
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	await _morning()
	var host := _host("valley")
	await _till_open(host)
	if tl.hour_of(p.v) > 13.0:
		await _morning()
	var let := await _lay(host)
	_ok("SM1", let and missed.is_empty(), "the place is let by the pointer", str(missed) + str(_ids()))
	if not let:
		_end()
		return
	var laid := await _put_out()
	var rows: Array = _stand()["t"]["rows"]
	var good := String(rows[0]["good"]) if laid > 0 else ""
	var before := StallDay.ask_cp(rows[0]) if laid > 0 else 0
	await _click("stand:ask:" + good)
	var dearer := StallDay.ask_cp(StallDay.row(_stand()["t"], good)) if laid > 0 else 0
	var last := String(rows[-1]["good"]) if laid > 0 else ""
	await _click("stand:off:" + last)
	var off := StallDay.row(_stand()["t"], last).is_empty()
	await _click("stand:add:" + last)
	_ok("SM2", laid >= 2 and dearer > before and off and not StallDay.row(_stand()["t"], last).is_empty() and missed.is_empty(), "%d goods laid out, one dearer, one off and on again" % laid, str(missed))

	var c := p.card()                              # planted: a sheet of glass over the card
	var glass := Control.new()
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_STOP
	c.add_child(glass)
	glass.top_level = true
	glass.size = root.get_visible_rect().size
	await p.frames(2)
	var why := await _point("stand:begin")
	glass.queue_free()
	await p.frames(2)
	_ok("SM5", why.contains("lies over it") and _stand()["stage"] == "lay", "PLANTED: under a sheet of glass no row is found", why)

	await _click("stand:begin")
	var day := await _serve()
	_ok("SM3", int(day["n"]) >= 6 and (day["wrong"] as Array).is_empty() and missed.is_empty(), "%d answers by the pointer, copper for copper" % int(day["n"]), str(day["wrong"]) + str(missed))
	var count := String(p.read_card().get("body", ""))
	await _click("stand:close")
	_ok("SM4", count.length() > 40 and missed.is_empty() and not p.card_open() and not TownStand.busy(p.v.session, p.v.local_slot), "the count is read and put away", count + str(missed))
	_end()
