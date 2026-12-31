extends RefCounted
## Every open page by the mouse alone: the pointer is free, what can be pressed is what lies under it, it lights up, the
## wheel brings hidden rows up, the close button closes. Real InputEventMouse through the root viewport, as the window
## sends them; no page function is called and no signal is sent by hand. The pad's twin is pad_reach_audit.gd.
##
##   var r := await MouseReach.walk(root_viewport, page_viewport, page_root, slot_owner)
##   r = {captured, controls, blocked: [String], dark: [String], unseen: [String]}
##
## `blocked`: another thing eats the press. `dark`: hovering changes nothing one can see. `unseen`: no wheel brings it up.

const Pad := preload("res://polish/pad_reach_audit.gd")
const WHEEL_TURNS := 80


static func send(root: Viewport, e: InputEvent) -> void:
	root.push_input(e, true)


static func motion(root: Viewport, at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = Vector2(1, 0)
	root.push_input(e, true)


static func button(root: Viewport, at: Vector2, which: MouseButton, down: bool, shift := false, twice := false) -> void:
	var e := InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	e.button_index = which
	e.pressed = down
	e.shift_pressed = shift
	e.double_click = twice
	e.button_mask = (MOUSE_BUTTON_MASK_LEFT if which == MOUSE_BUTTON_LEFT else (MOUSE_BUTTON_MASK_RIGHT if which == MOUSE_BUTTON_RIGHT else 0)) if down else 0
	root.push_input(e, true)


static func click(root: Viewport, at: Vector2, which := MOUSE_BUTTON_LEFT, shift := false) -> void:
	motion(root, at)
	await root.get_tree().process_frame
	button(root, at, which, true, shift)
	await root.get_tree().process_frame
	button(root, at, which, false, shift)
	await root.get_tree().process_frame


## The part of `c` that can be seen: its rect cut by every box round it that clips, and by the screen.
static func seen_rect(c: Control) -> Rect2:
	var r := c.get_global_rect().intersection(Rect2(Vector2.ZERO, c.get_viewport().get_visible_rect().size))
	var p := c.get_parent()
	while p is Control:
		if (p as Control).clip_contents or p is ScrollContainer:
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r


static func _box_of(c: Control) -> ScrollContainer:
	var p := c.get_parent()
	while p is Control:
		if p is ScrollContainer and (p as ScrollContainer).get_v_scroll_bar().max_value > (p as ScrollContainer).get_v_scroll_bar().page + 1.0:
			return p as ScrollContainer
		p = p.get_parent()
	return null


## Wheels over the box `c` lies in until enough of it can be seen. False when the wheel does not bring it.
static func bring(root: Viewport, c: Control) -> bool:
	for _i in WHEEL_TURNS:
		var r := seen_rect(c)
		if r.size.x >= minf(10.0, c.size.x) and r.size.y >= minf(14.0, c.size.y * 0.5) and r.has_area():
			return true
		var box := _box_of(c)
		if box == null:
			return false
		var b := seen_rect(box)
		if not b.has_area():
			return false
		var at := b.get_center()
		var was := box.scroll_vertical
		var which := MOUSE_BUTTON_WHEEL_DOWN if c.get_global_rect().get_center().y > at.y else MOUSE_BUTTON_WHEEL_UP
		motion(root, at)
		button(root, at, which, true)
		button(root, at, which, false)
		await root.get_tree().process_frame
		await root.get_tree().process_frame
		if box.scroll_vertical == was:
			return false
	return false


static func says(c: Control) -> String:
	var t := String(c.get("text")) if c is Button else ""
	if t.strip_edges() == "":
		for l: Node in c.find_children("*", "Label", true, false):
			t += String(l.get("text")) + " "
	if t.strip_edges() == "":
		t = c.tooltip_text
	return "%s '%s'" % [c.name, t.strip_edges().replace("\n", " ").left(40)]


static func hit(c: Control, over: Control) -> bool:
	if over == c:
		return true
	return over != null and c.is_ancestor_of(over) and over.mouse_filter != Control.MOUSE_FILTER_STOP


## A button that has the same face under the pointer as without it shows nothing. One that draws itself is believed.
static func lights(c: Control) -> bool:
	if not c is Button or c.has_method(&"_draw"):
		return true
	if c.get_theme_stylebox(&"hover") != c.get_theme_stylebox(&"normal"):
		return true
	return c.get_theme_color(&"font_hover_color") != c.get_theme_color(&"font_color") or c.mouse_entered.get_connections().size() > 0


static func walk(root: Viewport, page: Control, most := 60) -> Dictionary:
	var out := {"controls": 0, "blocked": [], "dark": [], "unseen": []}
	var all: Array[Control] = Pad.interactive_under(page)
	out["controls"] = all.size()
	for c: Control in all.slice(0, most):
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		if not await bring(root, c):
			(out["unseen"] as Array).append(says(c))
			continue
		var at := seen_rect(c).get_center()
		motion(root, at)
		await root.get_tree().process_frame
		if not is_instance_valid(c):
			continue
		var over := c.get_viewport().gui_get_hovered_control()
		if not hit(c, over):
			(out["blocked"] as Array).append("%s under %s" % [says(c), String(over.name) if over != null else "nothing"])
		elif not lights(c):
			(out["dark"] as Array).append(says(c))
	return out
