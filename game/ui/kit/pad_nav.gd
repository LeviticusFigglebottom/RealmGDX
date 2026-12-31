extends Node
## Gamepad and keyboard reach for one window or page (lane b-pad; docs/slice/b-pad/README.md).
##
## Add it as a child of the page (or anywhere under it) with `PadNav.attach(page, opts)`. While the page is shown:
##   - focus lands on the page when it opens (`preferred` first, else the first enabled focusable control that is not
##     a text field, else a scroll container made focusable, else the window's close button);
##   - ui_up / ui_down / ui_left / ui_right move focus (Godot's own focus navigation) and ui_accept presses;
##   - menu_back / ui_cancel close it (`on_close`), menu_tab_prev / menu_tab_next step its tabs (`on_tab`),
##     menu_scroll_up / menu_scroll_down scroll it (`on_scroll`, else the page's scroll container);
##   - a direction or accept with nothing focused on the page puts focus back on it (pages that rebuild their rows).
##
## InputMap actions only, never raw keys. One per page instance, so each player_slot's page has its own; nothing here
## is shared between slots.

const CLOSE_ACTIONS: Array[StringName] = [&"menu_back", &"ui_cancel"]
const TAB_PREV_ACTIONS: Array[StringName] = [&"menu_tab_prev"]
const TAB_NEXT_ACTIONS: Array[StringName] = [&"menu_tab_next"]
const SCROLL_UP_ACTIONS: Array[StringName] = [&"menu_scroll_up"]
const SCROLL_DOWN_ACTIONS: Array[StringName] = [&"menu_scroll_down"]
const NAV_ACTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept"]
## How far one scroll step moves a page, in canvas units.
const SCROLL_STEP := 96.0
## A held stick repeats a page turn no faster than this.
const STEP_REPEAT_MS := 220
const GROUP := &"pad_nav"
## A page of two columns puts the one that is read in this group: the scroll keys move it, the arrows walk the other.
const TEXT_SCROLL := &"pad_text_scroll"

## The control that shows and hides (the window); focus and input only count while it is visible in the tree.
var page: Control = null
## Where focus is looked for (defaults to `page`).
var focus_root: Control = null
## Scrolled by the scroll actions, and by ui_up / ui_down while it holds focus itself.
var scroll: ScrollContainer = null
## () -> Control: the control to focus on open (the active tab, the selected row). Optional.
var preferred: Callable = Callable()
## () -> void. Optional: without it the close actions are left to whoever owns the page.
var on_close: Callable = Callable()
## (delta: int) -> void. Optional.
var on_tab: Callable = Callable()
## (delta: int) -> void. Optional: replaces scrolling (the Chronicle Book turns a folio).
var on_scroll: Callable = Callable()

var _last_step_ms := -100000


## Builds a PadNav under `page`. opts: focus_root, scroll, preferred, on_close, on_tab, on_scroll.
static func attach(p_page: Control, opts: Dictionary = {}) -> Node:
	var nav: Node = load("res://ui/kit/pad_nav.gd").new()
	nav.name = "PadNav"
	nav.set(&"page", p_page)
	for k: String in opts.keys():
		nav.set(StringName(k), opts[k])
	p_page.add_child(nav)
	return nav


func _ready() -> void:
	add_to_group(GROUP)
	if page == null:
		page = get_parent() as Control
	if page != null:
		page.add_to_group(MouseCaptureOwner.PAGES)      # what a pad can walk a mouse can press
	if focus_root == null:
		focus_root = page
	if page != null and not page.visibility_changed.is_connected(_on_visibility_changed):
		page.visibility_changed.connect(_on_visibility_changed)
	if scroll != null and not scroll.gui_input.is_connected(_on_scroll_gui_input):
		scroll.gui_input.connect(_on_scroll_gui_input)
	if is_shown():
		focus_page.call_deferred()


func _exit_tree() -> void:
	if page != null and is_instance_valid(page) and page.visibility_changed.is_connected(_on_visibility_changed):
		page.visibility_changed.disconnect(_on_visibility_changed)
	if scroll != null and is_instance_valid(scroll) and scroll.gui_input.is_connected(_on_scroll_gui_input):
		scroll.gui_input.disconnect(_on_scroll_gui_input)


func is_shown() -> bool:
	return page != null and is_instance_valid(page) and page.is_inside_tree() and page.is_visible_in_tree()


func _on_visibility_changed() -> void:
	if is_shown():
		focus_page.call_deferred()


## True when the viewport's focus owner is inside the page.
func has_focus_inside() -> bool:
	if not is_shown():
		return false
	var fo := page.get_viewport().gui_get_focus_owner()
	return fo != null and (fo == focus_root or focus_root.is_ancestor_of(fo))


## True when a shown page drawn over this one holds the focus. A button's press comes through _unhandled_input too
## (Godot takes only its release): the page behind must not pull the focus away then, or the press never lands (the
## Mods page over the title: Enter on "Turn on" went to New Journey).
func _a_page_above_has_focus() -> bool:
	for n: Node in get_tree().get_nodes_in_group(GROUP) if is_inside_tree() else []:
		if n == self or not bool(n.call(&"has_focus_inside")):
			continue
		var other: Control = n.get(&"page")
		if page.is_ancestor_of(other):
			return true
		if other.is_ancestor_of(page):
			continue
		var la := _layer_of(other)
		var lb := _layer_of(page)
		if la > lb or (la == lb and other.is_greater_than(page)):
			return true
	return false


static func _layer_of(c: Control) -> int:
	var l := c.get_canvas_layer_node()
	return l.layer if l != null else 0


## Puts focus on the page. Returns the control that took it (null when the page is hidden).
func focus_page() -> Control:
	if not is_shown():
		return null
	follow_focus_in(focus_root)
	var target: Control = null
	if preferred.is_valid():
		var p: Variant = preferred.call()
		if p is Control and is_instance_valid(p) and _can_take_focus(p as Control):
			target = p as Control
	if target == null:
		target = first_focusable(focus_root)
	if target == null and scroll != null and is_instance_valid(scroll) and scroll.is_visible_in_tree():
		scroll.focus_mode = Control.FOCUS_ALL
		target = scroll
	if target == null:
		var cb: Variant = page.get(&"close_button")
		if cb is Control and _can_take_focus(cb as Control):
			target = cb as Control
	if target != null:
		target.grab_focus()
	return target


## B9 pad reach (cloud T): Godot's d-pad focus search does not pick a control clipped out of view inside a
## ScrollContainer, so without follow_focus every row below the fold of a long page was out of the pad's reach.
## Every ScrollContainer under the page follows focus (the page scrolls to the focused row).
static func follow_focus_in(root: Control) -> void:
	if root == null or not is_instance_valid(root):
		return
	for sc: Node in root.find_children("*", "ScrollContainer", true, false):
		if not sc.has_meta(&"outer_scroll"):       # OuterScroll follows the focus in its own way
			(sc as ScrollContainer).follow_focus = true
	if root is ScrollContainer:
		(root as ScrollContainer).follow_focus = true


static func _can_take_focus(c: Control) -> bool:
	if c == null or not is_instance_valid(c) or not c.is_inside_tree() or not c.is_visible_in_tree():
		return false
	if c.focus_mode == Control.FOCUS_NONE:
		return false
	if c is BaseButton and (c as BaseButton).disabled:
		return false
	return true


## Every control under `root` that can take focus now, in tree order.
static func focusables(root: Control, skip_text_fields := true) -> Array[Control]:
	var out: Array[Control] = []
	if root == null or not is_instance_valid(root):
		return out
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var c := n as Control
		if c != null:
			if not c.visible:
				continue
			if _can_take_focus(c) and not (skip_text_fields and (c is LineEdit or c is TextEdit)) and c != root:
				out.append(c)
		var kids := n.get_children()
		for i in range(kids.size() - 1, -1, -1):
			stack.append(kids[i])
	return out


static func _side_of(event: InputEvent) -> int:
	if pressed(event, [&"ui_down"] as Array[StringName]):
		return SIDE_BOTTOM
	if pressed(event, [&"ui_up"] as Array[StringName]):
		return SIDE_TOP
	if pressed(event, [&"ui_right"] as Array[StringName]):
		return SIDE_RIGHT
	if pressed(event, [&"ui_left"] as Array[StringName]):
		return SIDE_LEFT
	return -1


## The control in `cands` nearest to `from` on `side`: its centre at least a few units that way, the distance along
## the side plus twice the distance across it. Null when nothing lies that way.
static func nearest_toward(from: Control, cands: Array[Control], side: int) -> Control:
	if from == null or not is_instance_valid(from):
		return null
	var c0 := from.get_global_rect().get_center()
	var best: Control = null
	var best_score := INF
	for c: Control in cands:
		if c == from or c.is_ancestor_of(from) or from.is_ancestor_of(c):
			continue
		var d := c.get_global_rect().get_center() - c0
		var along := 0.0
		var across := 0.0
		match side:
			SIDE_BOTTOM:
				along = d.y
				across = d.x
			SIDE_TOP:
				along = -d.y
				across = d.x
			SIDE_RIGHT:
				along = d.x
				across = d.y
			SIDE_LEFT:
				along = -d.x
				across = d.y
		if along < 4.0:
			continue
		var score := along + 2.0 * absf(across)
		if score < best_score:
			best_score = score
			best = c
	return best


## Left and right step along `row` in reading order, over the line breaks of a flow row. Godot picks the neighbour by
## the shortest gap between edges, so in a wrapped row of short words on tight lines the line above or below wins over
## the next word, and some words are never reached. Call it after the row is filled. The two ends stay Godot's.
static func chain_row(row: Control) -> void:
	var prev: Control = null
	for n: Node in row.get_children():
		var c := n as Control
		if c == null or c.is_queued_for_deletion() or not c.visible or c.focus_mode == Control.FOCUS_NONE:
			continue
		if prev != null:
			prev.focus_neighbor_right = prev.get_path_to(c)
			c.focus_neighbor_left = c.get_path_to(prev)
		prev = c


static func first_focusable(root: Control) -> Control:
	var all := focusables(root)
	return all[0] if not all.is_empty() else null


## The first ScrollContainer under `root` that is shown and has room to move.
static func find_scroll(root: Control) -> ScrollContainer:
	if root == null:
		return null
	for n: Node in root.get_tree().get_nodes_in_group(TEXT_SCROLL) if root.is_inside_tree() else []:
		if n is ScrollContainer and root.is_ancestor_of(n) and (n as ScrollContainer).is_visible_in_tree():
			return n
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_front()
		if n is ScrollContainer and (n as ScrollContainer).is_visible_in_tree():
			var vb := (n as ScrollContainer).get_v_scroll_bar()
			if vb != null and vb.max_value - vb.page > 0.5:
				return n as ScrollContainer
		for ch in n.get_children():
			stack.append(ch)
	return null


static func scroll_by(sc: ScrollContainer, delta: int) -> bool:
	if sc == null or not is_instance_valid(sc):
		return false
	var before := sc.scroll_vertical
	sc.scroll_vertical = int(before + delta * SCROLL_STEP)
	return sc.scroll_vertical != before


static func pressed(event: InputEvent, actions: Array[StringName]) -> bool:
	for a: StringName in actions:
		if InputMap.has_action(a) and event.is_action_pressed(a, false):
			return true
	return false


func _step_ok() -> bool:
	var now := Time.get_ticks_msec()
	if now - _last_step_ms < STEP_REPEAT_MS:
		return false
	_last_step_ms = now
	return true


func _do_scroll(delta: int, event: InputEvent = null) -> void:
	if on_scroll.is_valid():
		# A held stick sends a stream of motion events: one step per STEP_REPEAT_MS. Keys and buttons step each press.
		if not (event is InputEventJoypadMotion) or _step_ok():
			on_scroll.call(delta)
			if not has_focus_inside():
				focus_page()
		return
	var sc := scroll if (scroll != null and is_instance_valid(scroll)) else find_scroll(focus_root)
	scroll_by(sc, delta)


## Handles one event for the page. True when it was used.
func handle_event(event: InputEvent) -> bool:
	if event == null or not is_shown():
		return false
	if on_close.is_valid() and pressed(event, CLOSE_ACTIONS):
		on_close.call()
		return true
	if on_tab.is_valid():
		if pressed(event, TAB_PREV_ACTIONS):
			on_tab.call(-1)
			focus_page.call_deferred()
			return true
		if pressed(event, TAB_NEXT_ACTIONS):
			on_tab.call(1)
			focus_page.call_deferred()
			return true
	if pressed(event, SCROLL_UP_ACTIONS):
		_do_scroll(-1, event)
		return true
	if pressed(event, SCROLL_DOWN_ACTIONS):
		_do_scroll(1, event)
		return true
	if pressed(event, NAV_ACTIONS):
		follow_focus_in(focus_root)       # rows rebuilt since the page opened
	if not has_focus_inside() and pressed(event, NAV_ACTIONS):
		if _a_page_above_has_focus():
			return false
		return focus_page() != null
	# B9: a direction Godot's focus search found nothing for (it reached _unhandled_input): the nearest control of
	# the page that way, so a column or panel beside the focused one is never a dead end for the pad.
	var side := _side_of(event)
	if side >= 0 and has_focus_inside():
		var nxt := nearest_toward(page.get_viewport().gui_get_focus_owner(), focusables(focus_root), side)
		if nxt != null:
			nxt.grab_focus()
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if handle_event(event):
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


## The scroll container itself holds focus (a page of text): up and down read on.
func _on_scroll_gui_input(event: InputEvent) -> void:
	if scroll == null or not scroll.has_focus():
		return
	if pressed(event, [&"ui_up"] as Array[StringName]):
		scroll_by(scroll, -1)
		scroll.accept_event()
	elif pressed(event, [&"ui_down"] as Array[StringName]):
		scroll_by(scroll, 1)
		scroll.accept_event()
