extends ScrollContainer
## The scroll around a page that has scrolling lists of its own (docs/cloud/t/CONTROLS_WORDS.md section 3): it moves
## only when the page is taller than its window, which larger text makes it. ScrollContainer.follow_focus cannot do
## this: for a row scrolled out of an inner list the engine refuses ("obscured by the inner ScrollContainer"). Here the
## inner list follows the focus itself, and this scroll brings that list, or the focused control, into view.

const MARK := &"outer_scroll"


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	set_meta(MARK, true)              # PadNav.follow_focus_in leaves it as it is


func _enter_tree() -> void:
	if not get_viewport().gui_focus_changed.is_connected(_on_focus):
		get_viewport().gui_focus_changed.connect(_on_focus)


func _exit_tree() -> void:
	if get_viewport().gui_focus_changed.is_connected(_on_focus):
		get_viewport().gui_focus_changed.disconnect(_on_focus)


func _on_focus(c: Control) -> void:
	if c != null and is_ancestor_of(c):
		_after_inner.call_deferred(c)


## The inner list is told of the focus after this scroll (a child enters the tree later) and moves its rows at the end of
## the frame: asked before that, this one brought the row's old place into view, and the row stood out of sight.
func _after_inner(c_v: Variant) -> void:
	show_control.call_deferred(c_v)


## Scrolls so that `c` is in view: the whole list it stands in when that fits, else `c` itself.
func show_control(c_v: Variant) -> void:
	if not is_instance_valid(c_v) or not is_inside_tree():
		return
	var c := c_v as Control
	if c == null or not is_ancestor_of(c) or get_child_count() == 0:
		return
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null and p != self:
		if p is ScrollContainer:
			var box := (p as Control).get_global_rect()
			r = box if box.size.y <= size.y else r.intersection(box)
		p = p.get_parent()
	var top := r.position.y - global_position.y
	var end := r.end.y - global_position.y
	if end > size.y:
		scroll_vertical += ceili(minf(end - size.y, top))
	elif top < 0.0:
		scroll_vertical += floori(top)
