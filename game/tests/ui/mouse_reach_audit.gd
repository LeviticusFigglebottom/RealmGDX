extends RefCounted
## What of an open page can be done with the mouse alone (docs/cloud/t/MOUSE_ONLY.md). The twin of polish/pad_reach_audit.gd (it stands with the tests: the mouse has no action names of its own, input_lint).
## Real InputEventMouse events pushed through the viewport the page stands on; no function of the page is called.
##
## reach(root, vp) goes to every control under `root` that can be worked (PadReachAudit.is_interactive, and controls
## that take a click of their own in _gui_input) as a hand would:
##   - out of view in a scroll box: the wheel turns over that box until it is in view ("wheel" when it does not come);
##   - the pointer moves to its middle: the engine must say that THIS control is under it ("covered by X" when
##     something else is: a scrim, a HUD layer, another window; "off screen"; "takes no mouse");
##   - a button is pressed and let go beside it: it must have felt the press ("deaf"), and nothing is done by it.
## `key_only` lists the key caps drawn on the page that stand in nothing one can click: each is a deed the page offers
## to the keyboard; whether a button does the same is for the reader.
##
## click(vp, control) is a whole click, wheel and all, for tests that do business.

const Pad := preload("res://polish/pad_reach_audit.gd")
const KeycapT := preload("res://ui/kit/ui_keycap.gd")
const WHEEL_MOST := 600           # the smith's list at the largest text wants some 430 turns
const CLIP_LEAST := 6.0           # this much of a control must be in view to be hit


static func _frames(vp: Viewport, n := 1) -> void:
	for _i in n:
		await vp.get_tree().process_frame


static func move(vp: Viewport, at: Vector2, mask := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.button_mask = mask
	e.relative = at - (_last.get(vp.get_instance_id(), at) as Vector2)
	_last[vp.get_instance_id()] = at
	vp.push_input(e, true)


static var _last := {}            # the last place the engine was told, by viewport


static func button(vp: Viewport, at: Vector2, down: bool, which := MOUSE_BUTTON_LEFT, shift := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.position = at
	e.global_position = at
	e.pressed = down
	e.shift_pressed = shift
	e.factor = 1.0
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down and which == MOUSE_BUTTON_LEFT else 0
	vp.push_input(e, true)


## The part of `c` one can see: its rect cut by every clipping box above it and by the screen.
static func seen_part(c: Control, vp: Viewport) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null and p != vp:
		if p is Control and (p as Control).clip_contents:
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r.intersection(Rect2(Vector2.ZERO, vp.get_visible_rect().size))


static func _in_view(c: Control, vp: Viewport) -> bool:
	var s := seen_part(c, vp)
	var want := c.get_global_rect().size
	return s.size.x >= minf(CLIP_LEAST, want.x) and s.size.y >= minf(want.y * 0.6, 40.0) and s.has_area()


## Turns the wheel over the scroll boxes round `c`, the outermost first, until `c` shows. A place of the box is taken
## where no slider or list would take the wheel for itself. "" when it shows, else why not.
static func wheel_to(c: Control, vp: Viewport) -> String:
	var boxes: Array[ScrollContainer] = []
	var p := c.get_parent()
	while p != null and p != vp:
		if p is ScrollContainer:
			boxes.insert(0, p as ScrollContainer)
		p = p.get_parent()
	# First each box is brought into view in the one round it, then the thing itself, from the outermost inward again: a
	# thing far down an inner box stands far below everything until that box has been turned.
	for pass_n in 2:
		for i in boxes.size():
			if not is_instance_valid(c) or not boxes.all(func(b: Variant) -> bool: return is_instance_valid(b)):
				return "went away under the wheel"
			var goal: Control = c if pass_n == 1 or i == boxes.size() - 1 else boxes[i + 1]
			var why := await _bring(goal, boxes[i], vp)
			if why != "":
				return why
	if not is_instance_valid(c):
		return "went away under the wheel"
	return "" if _in_view(c, vp) else ("the wheel does not bring it into view" if not boxes.is_empty() else "off screen, at %s" % str(c.get_global_rect()))


## Turns the wheel over `box` until `c` stands in it, or as much of it as goes.
static func _bring(c: Control, box: ScrollContainer, vp: Viewport) -> String:
	for _i in WHEEL_MOST:
		if not is_instance_valid(c) or not is_instance_valid(box):
			return "went away under the wheel"
		var room := box.get_global_rect()
		var r := c.get_global_rect()
		if room.grow(1.0).encloses(r) or (r.position.y <= room.position.y + 1.0 and r.end.y >= room.end.y - 1.0):
			return ""
		var part := seen_part(box, vp)
		if not part.has_area():
			return ""                      # the box round it has to move first: the second pass
		var at := _wheel_spot(box, part, vp)
		var side := r.end.x > room.end.x + 1.0 and r.position.x > room.position.x
		var up := r.position.y < room.position.y
		var before := _stand(at, vp)
		var which := MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		if r.position.y >= room.position.y - 1.0 and r.end.y <= room.end.y + 1.0:      # beside, not above or below
			which = MOUSE_BUTTON_WHEEL_DOWN if side else MOUSE_BUTTON_WHEEL_UP
		var gap := absf((r.position.y - room.position.y) if up else (r.end.y - room.end.y))
		button(vp, at, true, which)
		button(vp, at, false, which)
		await _frames(vp)
		if _stand(at, vp) == before or not is_instance_valid(c):
			return ""                      # neither this box nor one inside it under the pointer goes on
		var now := c.get_global_rect()
		if (now.position.y > room.end.y and up) or (now.end.y < room.position.y and not up and gap > 0.0):
			return ""                      # past it: the step is longer than the box is high
	return ""


## How far every scroll box under the pointer has been turned: a box inside another takes the wheel first, up to its end.
static func _stand(at: Vector2, vp: Viewport) -> Array:
	move(vp, at)
	var out: Array = []
	var n: Node = vp.gui_get_hovered_control()
	while n != null and n != vp:
		if n is ScrollContainer:
			out.append([n.get_instance_id(), (n as ScrollContainer).scroll_horizontal, (n as ScrollContainer).scroll_vertical])
		n = n.get_parent()
	return out


static func _wheel_spot(box: ScrollContainer, part: Rect2, vp: Viewport) -> Vector2:
	for f: Vector2 in [Vector2(0.5, 0.5), Vector2(0.03, 0.5), Vector2(0.5, 0.06), Vector2(0.5, 0.94), Vector2(0.25, 0.3), Vector2(0.75, 0.7)]:
		var at := part.position + part.size * f
		move(vp, at)
		var h := vp.gui_get_hovered_control()
		if h == null or not (h == box or box.is_ancestor_of(h)):
			continue
		if h is Range or h is ItemList or h is TextEdit or h is SpinBox or h.get_parent() is SpinBox:
			continue
		return at
	return part.get_center()


## A place on `c` where the pointer finds it, or Vector2.INF. Its middle first; a long button half behind a rim still counts.
static func _spot(c: Control, vp: Viewport) -> Array:
	var part := seen_part(c, vp)
	var over: Control = null
	for f: Vector2 in [Vector2(0.5, 0.5), Vector2(0.2, 0.5), Vector2(0.8, 0.5)]:
		var at := part.position + part.size * f
		move(vp, at)
		await _frames(vp)
		if not is_instance_valid(c):
			return [Vector2.INF, null]
		over = vp.gui_get_hovered_control()
		if over != null and (over == c or c.is_ancestor_of(over)):
			return [at, over]
	return [Vector2.INF, over]


## "" when the pointer gets hold of `c`, else why not. `at` of the result is where.
static func hold_of(c: Control, vp: Viewport) -> Dictionary:
	var why := await wheel_to(c, vp)
	if why != "":
		return {"why": why, "at": Vector2.INF}
	if not is_instance_valid(c):
		return {"why": "went away under the wheel", "at": Vector2.INF}
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return {"why": "takes no mouse", "at": Vector2.INF}
	var s := await _spot(c, vp)
	if (s[0] as Vector2) == Vector2.INF:
		var o: Control = s[1]
		return {"why": "covered by %s" % (_where(o) if o != null else "nothing the pointer finds"), "at": Vector2.INF}
	return {"why": "", "at": s[0]}


static func _where(c: Control) -> String:
	var parts: PackedStringArray = []
	var n: Node = c
	while n != null and parts.size() < 4 and not (n is Viewport):
		parts.insert(0, String(n.name))
		n = n.get_parent()
	return "/".join(parts)


## Presses `c` and lets go beside it: true when it felt the press. Nothing is done by it.
static func _feels(c: BaseButton, at: Vector2, vp: Viewport) -> bool:
	var felt := [false]
	var on := func() -> void: felt[0] = true
	c.button_down.connect(on)
	button(vp, at, true)
	var away := Vector2(-40, -40)
	move(vp, away, MOUSE_BUTTON_MASK_LEFT)
	button(vp, away, false)
	await _frames(vp)
	if is_instance_valid(c) and c.button_down.is_connected(on):
		c.button_down.disconnect(on)
	return felt[0]


## Controls with a hand of their own for the mouse (chart, item sockets, drawn plaques).
static func takes_clicks(c: Control) -> bool:
	return c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.is_visible_in_tree() and c.get_script() != null \
		and (c.get_script() as Script).get_script_method_list().any(func(m: Dictionary) -> bool: return String(m["name"]) == "_gui_input")


static func workable_under(root: Control) -> Array[Control]:
	var out := Pad.interactive_under(root)
	for n: Node in root.find_children("*", "Control", true, false):
		if not out.has(n) and takes_clicks(n as Control) and not (n is ScrollContainer):
			out.append(n as Control)
	return out


static func reach(root: Control, vp: Viewport) -> Dictionary:
	vp.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	var all := workable_under(root)
	var missed: Array = []
	var held := 0
	var gone := 0                 # written away while the pointer was at them: neither held nor missed, but said
	for c: Control in all:
		if not is_instance_valid(c):
			gone += 1
			continue
		if not c.is_visible_in_tree() or c.get_parent() is SpinBox:
			continue
		var h := await hold_of(c, vp)
		if not is_instance_valid(c):
			continue
		var why := String(h["why"])
		if why == "" and c is BaseButton and not (c is OptionButton or c is MenuButton) and (c as BaseButton).action_mode == BaseButton.ACTION_MODE_BUTTON_RELEASE:
			if not await _feels(c as BaseButton, h["at"], vp):
				# A page may shift once as the pointer comes (a line of words goes from row to row): he aims again, once.
				var again := await hold_of(c, vp) if is_instance_valid(c) else {"why": "went away", "at": Vector2.INF}
				if not is_instance_valid(c):
					continue
				if String(again["why"]) != "" or not await _feels(c as BaseButton, again["at"], vp):
					why = "deaf"
		if not is_instance_valid(c):
			continue
		if why == "":
			held += 1
		else:
			missed.append({"name": Pad.names([c], root), "why": why})
	if gone > 0:
		print("  INFO %d things were written away while the pointer was on the page" % gone)
	return {"all": all.size(), "held": held, "missed": missed, "key_only": key_only(root)}


static func summary(missed: Array, most := 5) -> String:
	var parts: PackedStringArray = []
	for m: Dictionary in missed.slice(0, most):
		parts.append("%s (%s)" % [m["name"], m["why"]])
	return "; ".join(parts) + (" (+%d)" % (missed.size() - most) if missed.size() > most else "")


## Key caps shown on the page outside anything that can be clicked, with the words beside them.
static func key_only(root: Control) -> Array[String]:
	var out: Array[String] = []
	for n: Node in root.find_children("*", "Control", true, false):
		if n.get_script() != KeycapT or not (n as Control).is_visible_in_tree() or String(n.get(&"key")).begins_with("@"):
			continue
		var p := n.get_parent()
		var inside := false
		while p != null and p != root.get_parent():
			inside = inside or p is BaseButton
			p = p.get_parent()
		if inside:
			continue
		var beside := ""
		for s: Node in n.get_parent().get_children():
			if s is Label:
				beside += (s as Label).text + " "
		var row := "%s: %s" % [String(n.get(&"key")), beside.strip_edges().left(70)]
		if not out.has(row):
			out.append(row)
	return out


## One whole click on `c`, the wheel turned to it first. "" when it was made, else why it could not be.
static func click(vp: Viewport, c: Control, shift := false) -> String:
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return "not there"
	if c is BaseButton and (c as BaseButton).disabled:
		return "shut"
	vp.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	var why := await wheel_to(c, vp)
	if why != "":
		return why
	var to := seen_part(c, vp).get_center()
	await glide(vp, to)
	if not is_instance_valid(c) or not c.is_visible_in_tree():
		return "went away while the pointer was on its way"
	var h := await hold_of(c, vp)
	if String(h["why"]) != "":
		return String(h["why"])
	button(vp, h["at"], true, MOUSE_BUTTON_LEFT, shift)
	await _frames(vp)
	button(vp, h["at"], false, MOUSE_BUTTON_LEFT, shift)
	_at[vp.get_instance_id()] = h["at"]
	await _frames(vp, 2)
	return ""


## Where the pointer was left, by viewport.
static var _at := {}


## The pointer goes from where it was to `to` as a hand moves it: over everything between, not by a jump. What a page
## does when the pointer merely passes over something is part of using it (a shop that chose whatever was passed).
static func glide(vp: Viewport, to: Vector2) -> void:
	var from: Vector2 = _at.get(vp.get_instance_id(), vp.get_visible_rect().size * 0.5)
	var steps := clampi(int(from.distance_to(to) / 24.0), 1, 60)
	for i in steps:
		move(vp, from.lerp(to, float(i + 1) / steps))
		await _frames(vp)
	_at[vp.get_instance_id()] = to


## Takes hold of `a` and lets go over `b`.
static func drag(vp: Viewport, a: Vector2, b: Vector2) -> void:
	await glide(vp, a)
	button(vp, a, true)
	await _frames(vp)
	for i in 12:
		move(vp, a.lerp(b, float(i + 1) / 12.0), MOUSE_BUTTON_MASK_LEFT)
		await _frames(vp)
	button(vp, b, false)
	_at[vp.get_instance_id()] = b
	await _frames(vp, 2)


## The first shown, open button under `root` whose name or words hold `what`.
static func find_button(root: Node, what: String) -> BaseButton:
	for n: Node in root.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if not b.is_visible_in_tree() or b.disabled:
			continue
		if String(b.name).containsn(what) or (b is Button and (b as Button).text.containsn(what)):
			return b
	return null


## The page's own way out for the hand: a button that says so. Null when it has none.
## A talk is left by its farewell row, and that is known by what it does: since the talk's menu it is worded by the talk ("Goodbye.",
## "I'll go."), and the search for the word "Farewell" found nothing.
static func way_out(root: Node) -> BaseButton:
	for n: Node in root.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if String(b.get_meta(&"choice_id", "")) == "farewell" and b.is_visible_in_tree() and not b.disabled:
			return b
	for word: String in ["Close", "Leave", "Farewell", "Resume", "Back", "Done", "Later"]:
		var b := find_button(root, word)
		if b != null:
			return b
	return null
