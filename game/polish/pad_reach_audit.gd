extends RefCounted
## B9 full gamepad reach (docs/cloud/t/REACH_B9.md): on an open screen, every control a player can work with the mouse
## must also be reachable with the d-pad from where focus lands, and pressable with A; and the screen must close with
## B. Driven by real InputEventJoypadButton events pushed through the viewport (Godot's own focus navigation, the
## InputMap's ui_* joypad bindings). grab_focus is only used to return to a control the pad already reached.
##
## reach(root, vp) walks the focus graph: from the control that holds focus, press each d-pad direction and record
## where focus goes; repeat from every control reached. It then lists the interactive controls under `root` that the
## walk never reached ("unreachable"), including mouse-only ones (focus_mode NONE). Interactive = visible, enabled
## BaseButton (Button, CheckBox, CheckButton, OptionButton, MenuButton, TextureButton), Slider, SpinBox, editable
## LineEdit / TextEdit, ItemList, Tree, TabBar (not ScrollBar or ProgressBar: they only show a value).
##
## `exempt` names controls a pad player never needs, each with its reason (a window's X when B closes it).

const DIRS: Array[JoyButton] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
const MAX_NODES := 600


static func is_interactive(c: Control) -> bool:
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return false
	if c is ScrollBar:
		return false
	if c is BaseButton:
		return not (c as BaseButton).disabled
	if c is LineEdit:
		return (c as LineEdit).editable
	if c is TextEdit:
		return (c as TextEdit).editable
	# ProgressBar and the like are Range too, but only show a value.
	return c is Slider or c is SpinBox or c is ItemList or c is Tree or c is TabBar


static func interactive_under(root: Control) -> Array[Control]:
	var out: Array[Control] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue
		if n is Control and n != root and is_interactive(n as Control):
			# Controls inside a popup or a hidden subtree are not on the page.
			out.append(n as Control)
		for ch in n.get_children(true):
			if ch is Window:
				continue
			stack.append(ch)
	return out


## The right stick (menu_scroll_up / menu_scroll_down): PadNav scrolls the page under focus.
static func push_stick(vp: Viewport, down: bool) -> void:
	for v: float in [1.0 if down else -1.0, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.device = 0
		e.axis = JOY_AXIS_RIGHT_Y
		e.axis_value = v
		vp.push_input(e)


static func push_pad(vp: Viewport, btn: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = btn
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		vp.push_input(e)


## Walks the d-pad focus graph from the current focus owner (or, when nothing on `root` has focus, from where one
## d-pad press puts it). Returns {start (the name of the control it began on, "" for
## none: the page may write that control again while it is walked), reached: Array[Control], edges, interactive, unreachable, exempted}.
## The walk restores nothing: call it on an open screen whose controls do not act on focus alone. A coroutine: one
## frame passes after each return to a reached control, so scroll-follow and layout settle as they do for a player.
## `walk_root` (default `root`): where the walk may go on its way, when a screen sits in a window whose frame (tabs,
## header buttons) leads between its parts; only the controls under `root` must be reached.
static func reach(root: Control, vp: Viewport, exempt: Dictionary = {}, walk_root: Control = null) -> Dictionary:
	var wr: Control = walk_root if walk_root != null else root
	var start := vp.gui_get_focus_owner()
	if start == null or not (start == root or root.is_ancestor_of(start)):
		push_pad(vp, JOY_BUTTON_DPAD_DOWN)
		await vp.get_tree().process_frame
		start = vp.gui_get_focus_owner()
	var start_name := String(start.name) if start != null else ""
	var reached: Dictionary = {}
	var edges := 0
	# Where each reached control stands. A page writes some buttons again as the walk goes (an option stepped, a thing
	# looked at): the button now at the same place under the same name is the one the pad reached, not a missed one.
	var places: Dictionary = {}
	var queue: Array = []                    # [control, its path under wr]
	if start != null and (start == wr or wr.is_ancestor_of(start)):
		queue.append([start, wr.get_path_to(start)])
		reached[start] = true
		places[String(wr.get_path_to(start))] = true
	# Moves: the four d-pad directions, and "right stick down/up, then d-pad down/up" (a long page whose next control
	# lies more than a screen below, past rows of text, is reached by scrolling to it first, as a player would).
	var moves: Array = []
	for d: JoyButton in DIRS:
		moves.append([0, d])
	moves.append([1, JOY_BUTTON_DPAD_DOWN])
	moves.append([-1, JOY_BUTTON_DPAD_UP])
	while not queue.is_empty() and reached.size() < MAX_NODES:
		var item: Array = queue.pop_front()
		var cv: Variant = item[0]
		if not is_instance_valid(cv) and not String(item[1]).get_file().begins_with("@"):
			cv = wr.get_node_or_null(item[1] as NodePath)      # written again since: go on from the one that stands there now
		if not is_instance_valid(cv) or not (cv is Control):
			continue      # the page rebuilt its rows under the walk
		var c := cv as Control
		for mv: Array in moves:
			if not is_instance_valid(c) or not c.is_visible_in_tree():
				break
			if vp.gui_get_focus_owner() != c:
				c.grab_focus()
				await vp.get_tree().process_frame
			if int(mv[0]) != 0:
				for _i in 3:
					push_stick(vp, int(mv[0]) > 0)
				await vp.get_tree().process_frame
			push_pad(vp, mv[1] as JoyButton)
			var nf := vp.gui_get_focus_owner()
			if nf != null and nf != c and (nf == wr or wr.is_ancestor_of(nf)):
				edges += 1
				if not reached.has(nf):
					reached[nf] = true
					places[String(wr.get_path_to(nf))] = true
					queue.append([nf, wr.get_path_to(nf)])
	var interactive := interactive_under(root)
	var unreachable: Array[Control] = []
	var exempted: Array[String] = []
	for c: Control in interactive:
		if reached.has(c) or (places.has(String(wr.get_path_to(c))) and not String(c.name).begins_with("@")):
			continue
		# A control inside a reached ScrollContainer-like focus holder that is itself the reach (OptionButton popup
		# items, SpinBox's inner LineEdit) counts through its owner.
		var owner_hit := c is SpinBox and reached.has((c as SpinBox).get_line_edit())
		var p := c.get_parent()
		while p != null and p != root:
			if p is Control and reached.has(p) and (p is SpinBox or p is OptionButton):
				owner_hit = true
				break
			p = p.get_parent()
		if owner_hit:
			continue
		if exempt.has(String(c.name)):
			exempted.append("%s (%s)" % [c.name, String(exempt[String(c.name)])])
			continue
		unreachable.append(c)
	var missed := names(unreachable, root)           # now: a page may rebuild its rows while the option lists are tried below
	var reached_list: Array[Control] = []
	for k: Variant in reached.keys():
		if is_instance_valid(k):
			reached_list.append(k as Control)
	# Activatable: a reached slider or option list must step on d-pad right / left (then it is put back).
	var stuck: Array[Control] = []
	for cv2: Variant in reached_list:
		if not is_instance_valid(cv2):
			continue
		var c := cv2 as Control
		if c is OptionButton and not (c as OptionButton).disabled and (c as OptionButton).item_count > 1 and c.is_visible_in_tree():
			var ob := c as OptionButton
			c.grab_focus()
			await vp.get_tree().process_frame
			var s0 := ob.selected
			var odir := JOY_BUTTON_DPAD_RIGHT if s0 < ob.item_count - 1 else JOY_BUTTON_DPAD_LEFT
			push_pad(vp, odir)
			var omoved := ob.selected != s0 and vp.gui_get_focus_owner() == c
			push_pad(vp, JOY_BUTTON_DPAD_LEFT if odir == JOY_BUTTON_DPAD_RIGHT else JOY_BUTTON_DPAD_RIGHT)
			if not omoved:
				stuck.append(c)
			continue
		if not (c is Slider) or not (c as Slider).editable or not c.is_visible_in_tree():
			continue
		var sl := c as Slider
		c.grab_focus()
		await vp.get_tree().process_frame
		var v0 := sl.value
		var dir := JOY_BUTTON_DPAD_RIGHT if v0 < sl.max_value else JOY_BUTTON_DPAD_LEFT
		push_pad(vp, dir)
		var moved := not is_equal_approx(sl.value, v0) and vp.gui_get_focus_owner() == c
		push_pad(vp, JOY_BUTTON_DPAD_LEFT if dir == JOY_BUTTON_DPAD_RIGHT else JOY_BUTTON_DPAD_RIGHT)
		if not moved:
			stuck.append(c)
	return {"start": start_name, "reached": reached_list, "edges": edges, "interactive": interactive,
		"unreachable": unreachable, "unreachable_names": missed, "exempted": exempted, "stuck": stuck}


static func names(controls: Array, root: Node, limit := 8) -> String:
	var parts: Array[String] = []
	for i in mini(controls.size(), limit):
		var c: Node = controls[i]
		var label := ""
		if c is Button:
			label = " '%s'" % (c as Button).text.substr(0, 24)
		if c is Control and (c as Control).focus_mode != Control.FOCUS_ALL:
			label += " [focus_mode %d]" % (c as Control).focus_mode
		parts.append("%s%s" % [String(root.get_path_to(c)) if root.is_ancestor_of(c) else String(c.name), label])
	return ", ".join(parts) + (" (+%d)" % (controls.size() - limit) if controls.size() > limit else "")
