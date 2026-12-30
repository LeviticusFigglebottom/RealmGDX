class_name AimHudAdapter
extends Node
## Forwards the camera and combat code's crosshair and lock-on calls to the HUD of one player slot
## (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 5.1 and 2.5). It draws nothing: the crosshair, the lock marker and the
## target bar are drawn once, by ValleyHUD, in the HUD's art.
##
## The camera and combat code calls `set_crosshair`, `set_lock_marker`, `set_lock_target` and `set_suppressed`.
## The HUD offers `set_crosshair(&"none" | &"dot" | &"aim")`, `set_crosshair_spread(0..1)`,
## `set_lock_on_world(Vector3)`, `clear_lock_on()` and `set_lock_target(locked, name, hp, poise, subtitle)`.
## Hand it to `bind_widget()`. With no HUD bound every call is a no-op.

var player_slot := 0
var _widget: Object = null
var _cross_on := false
var _lock_on := false
var _suppressed := false
var _last_style: StringName = &"none"


func _init(p_slot := 0) -> void:
	player_slot = p_slot
	name = "AimHudAdapter%d" % p_slot


## True when `widget` has the crosshair and lock-on calls and was taken.
func bind_widget(widget: Object) -> bool:
	if widget != null and widget.has_method(&"set_crosshair") and widget.has_method(&"set_lock_on_world") and widget.has_method(&"clear_lock_on"):
		_widget = widget
		return true
	return false


func is_forwarding() -> bool:
	return _widget != null and is_instance_valid(_widget)


## The locked target's name plate. True when the HUD took it; false when the caller should show its own.
## A negative `poise_ratio` hides the poise line (pass it until enemies report poise).
func set_lock_target(locked: bool, target_name := "", hp_ratio := 1.0, poise_ratio := -1.0, subtitle := "") -> bool:
	if is_forwarding() and _widget.has_method(&"set_lock_target"):
		_widget.call(&"set_lock_target", locked, target_name, hp_ratio, poise_ratio, subtitle)
		return true
	return false


func is_crosshair_visible() -> bool:
	return _cross_on and not _suppressed


func is_lock_marker_visible() -> bool:
	return _lock_on and not _suppressed


## `close` 0..1 closes the gap (bow draw, staff charge). First person and any draw use the four-tick mark;
## third person at rest uses the dot.
## `full`: a bow at full draw in a steady arm.
func set_crosshair(shown: bool, close := 0.0, third_person := true, full := false) -> void:
	_cross_on = shown
	_last_style = &"none" if not shown else (&"aim" if (close > 0.0 or not third_person) else &"dot")
	if not is_forwarding():
		return
	_widget.call(&"set_crosshair", &"none" if _suppressed else _last_style)
	if _widget.has_method(&"set_crosshair_spread"):
		_widget.call(&"set_crosshair_spread", 1.0 - clampf(close, 0.0, 1.0))
	if _widget.has_method(&"set_crosshair_full"):
		_widget.call(&"set_crosshair_full", full and shown and not _suppressed)


## combat.style = directional: the side of the hero's blow or guard, and the side a winding foe's blow comes from
## (ValleyHUD.set_combat_sides).
func set_combat_sides(on: bool, mine: StringName = &"", guarding := false, theirs: StringName = &"") -> void:
	if is_forwarding() and _widget.has_method(&"set_combat_sides"):
		_widget.call(&"set_combat_sides", on and not _suppressed, mine, guarding, theirs)


## The feather that shows where the wind will put the shot in hand (cloud WE; ValleyHUD.set_wind_mark).
func set_wind_mark(shown: bool, world_point := Vector3.ZERO) -> void:
	if is_forwarding() and _widget.has_method(&"set_wind_mark"):
		_widget.call(&"set_wind_mark", shown and not _suppressed, world_point)


## Marks `world_point` (the locked target's lock point). The HUD projects it and hides it behind the lens.
func set_lock_marker(shown: bool, world_point := Vector3.ZERO, _cam: Camera3D = null) -> void:
	var was := _lock_on
	_lock_on = shown
	if not is_forwarding():
		return
	if shown and not _suppressed:
		_widget.call(&"set_lock_on_world", world_point)
	elif was or _suppressed:
		_widget.call(&"clear_lock_on")


## A modal is open: the HUD drops the crosshair and the lock marker until it closes.
func set_suppressed(on: bool) -> void:
	if on == _suppressed:
		return
	_suppressed = on
	if not is_forwarding():
		return
	if on:
		_widget.call(&"set_crosshair", &"none")
		_widget.call(&"clear_lock_on")
		set_wind_mark(false)
	else:
		_widget.call(&"set_crosshair", _last_style)
