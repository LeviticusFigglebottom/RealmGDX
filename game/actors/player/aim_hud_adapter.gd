class_name AimHudAdapter
extends CanvasLayer
## ADAPTER, a minimal crosshair and lock-on marker for one player slot, used until the UI track's HUD widget
## exists (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 5.1 and 2.5; request in requests/camera.md).
##
## The camera and combat code calls only four things: `set_crosshair`, `set_lock_marker`, `set_lock_target`
## and `set_suppressed`. The UI track's ValleyHUD offers (requests/ui.md item 5) `set_crosshair(&"none" |
## &"dot" | &"aim")`, `set_crosshair_spread(0..1)`, `set_lock_on_world(Vector3)`, `clear_lock_on()` and
## `set_lock_target(locked, name, hp, poise, subtitle)`. Hand that HUD to `bind_widget()`: when it has those
## methods this layer stops drawing and forwards every call, so nothing else changes at the merge.
##
## Crosshair: four ivory bars 6 x 2 units with a 3 unit gap on a dark backing, exactly at the screen centre
## (the shot goes there); third person adds a 2 unit centre dot; the gap closes to 1 unit as the bow draws.
## Lock marker: a brass-ringed diamond at the target's lock point, projected from 3D.

const INK := Color(0.96, 0.93, 0.84, 0.90)
const BACKING := Color(0.05, 0.04, 0.03, 0.72)
const BRASS := Color(0.86, 0.68, 0.30, 0.95)
const BAR_LEN := 6.0
const BAR_W := 2.0
const GAP_OPEN := 3.0
const GAP_CLOSED := 1.0

var player_slot := 0
var _canvas: Control
var _widget: Object = null
var _cross_on := false
var _cross_tp := true
var _cross_close := 0.0
var _lock_on := false
var _lock_pos := Vector2.ZERO
var _suppressed := false


func _init(p_slot := 0) -> void:
	player_slot = p_slot
	name = "AimHudAdapter%d" % p_slot
	layer = 3
	_canvas = Control.new()
	_canvas.name = "AimCanvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)


## Hands the job to the UI track's HUD when it has the crosshair and lock-on calls. False = keep drawing here.
func bind_widget(widget: Object) -> bool:
	if widget != null and widget.has_method(&"set_crosshair") and widget.has_method(&"set_lock_on_world") and widget.has_method(&"clear_lock_on"):
		_widget = widget
		_canvas.visible = false
		return true
	return false


func is_forwarding() -> bool:
	return _widget != null and is_instance_valid(_widget)


## The locked target's name plate. True when the HUD took it; false when the caller should show its own.
func set_lock_target(locked: bool, target_name := "", hp_ratio := 1.0, poise_ratio := 1.0, subtitle := "") -> bool:
	if is_forwarding() and _widget.has_method(&"set_lock_target"):
		_widget.call(&"set_lock_target", locked, target_name, hp_ratio, poise_ratio, subtitle)
		return true
	return false


func is_crosshair_visible() -> bool:
	return _cross_on and not _suppressed


func is_lock_marker_visible() -> bool:
	return _lock_on and not _suppressed


func lock_marker_position() -> Vector2:
	return _lock_pos


## `close` 0..1 closes the gap (bow draw, staff charge). `third_person` adds the centre dot.
func set_crosshair(shown: bool, close := 0.0, third_person := true) -> void:
	if is_forwarding():
		_widget.call(&"set_crosshair", &"none" if not shown else (&"aim" if (close > 0.0 or not third_person) else &"dot"))
		if _widget.has_method(&"set_crosshair_spread"):
			_widget.call(&"set_crosshair_spread", 1.0 - clampf(close, 0.0, 1.0))
		_cross_on = shown
		return
	if shown == _cross_on and is_equal_approx(close, _cross_close) and third_person == _cross_tp:
		return
	_cross_on = shown
	_cross_close = clampf(close, 0.0, 1.0)
	_cross_tp = third_person
	_canvas.queue_redraw()


## Marks `world_point` (the locked target's lock point) through `cam`. Hidden when it is behind the lens.
func set_lock_marker(shown: bool, world_point := Vector3.ZERO, cam: Camera3D = null) -> void:
	var on := shown and cam != null and is_instance_valid(cam) and cam.is_inside_tree() and not cam.is_position_behind(world_point)
	var at := cam.unproject_position(world_point) if on else Vector2.ZERO
	if is_forwarding():
		if shown:
			_widget.call(&"set_lock_on_world", world_point)
		elif _lock_on:
			_widget.call(&"clear_lock_on")
		_lock_on = shown
		return
	if on == _lock_on and at.distance_squared_to(_lock_pos) < 0.04:
		return
	_lock_on = on
	_lock_pos = at
	_canvas.queue_redraw()


func set_suppressed(on: bool) -> void:
	if on == _suppressed:
		return
	_suppressed = on
	_canvas.queue_redraw()


static func _bar(c: Control, r: Rect2) -> void:
	c.draw_rect(r.grow(1.0), BACKING)
	c.draw_rect(r, INK)


func _draw_canvas() -> void:
	if _suppressed:
		return
	var c := _canvas
	# Sizes are in units of a 540-line screen, in whole steps, so the marks stay crisp and readable at 1080 and up.
	var u := maxf(1.0, roundf(c.size.y / 540.0))
	if _cross_on:
		var mid := (c.size * 0.5).floor()
		var gap := lerpf(GAP_OPEN, GAP_CLOSED, _cross_close) * u
		var bl := BAR_LEN * u
		var bw := BAR_W * u
		_bar(c, Rect2(mid.x - gap - bl, mid.y - bw * 0.5, bl, bw))
		_bar(c, Rect2(mid.x + gap, mid.y - bw * 0.5, bl, bw))
		_bar(c, Rect2(mid.x - bw * 0.5, mid.y - gap - bl, bw, bl))
		_bar(c, Rect2(mid.x - bw * 0.5, mid.y + gap, bw, bl))
		if _cross_tp:
			_bar(c, Rect2(mid.x - u, mid.y - u, 2.0 * u, 2.0 * u))
	if _lock_on:
		var p := _lock_pos.round()
		var outer := PackedVector2Array([p + Vector2(0, -9) * u, p + Vector2(9, 0) * u, p + Vector2(0, 9) * u, p + Vector2(-9, 0) * u])
		var mid_d := PackedVector2Array([p + Vector2(0, -7) * u, p + Vector2(7, 0) * u, p + Vector2(0, 7) * u, p + Vector2(-7, 0) * u])
		var inner := PackedVector2Array([p + Vector2(0, -4) * u, p + Vector2(4, 0) * u, p + Vector2(0, 4) * u, p + Vector2(-4, 0) * u])
		c.draw_colored_polygon(outer, BACKING)
		c.draw_colored_polygon(mid_d, BRASS)
		c.draw_colored_polygon(inner, BACKING)
		c.draw_rect(Rect2(p - Vector2(u, u), Vector2(2, 2) * u), INK)
