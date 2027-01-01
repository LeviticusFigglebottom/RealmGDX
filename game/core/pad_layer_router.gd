extends Node
## The one place every local input event passes first (Title, menus, world): it tells InputDeviceMode which device
## the player is using (so prompts flip between key and pad names at once) and drives PadLayers (a held modifier
## turns buttons into its second set; a tap of the modifier fires its own action). Added under the tree root by
## PadLayers.ensure_router; it keeps itself the root's last child, so its _input runs before any scene's.

const _HintScript := "res://ui/hud/pad_layer_hint.gd"
## How long a modifier is held before its layer card shows (a quick chord needs no card).
const HINT_DELAY_MSEC := 250
## How long a tapped action stays down: frames drawn, and ticks of the physics, whichever is the longer (the player
## controller polls it in the physics: at 240 frames a second three frames alone could pass between two ticks).
const TAP_HOLD_FRAMES := 3
const TAP_HOLD_TICKS := 2

var _mod: int = -1
var _mod_t: int = 0
var _used: bool = false
var _axes := {}             # axis -> where it is
var _pulled := {}           # axis -> sign: moved for a chord of the held layer, and still out
var _pending: Array = []    # [[action, frames_left, let go from this physics tick], ...] tapped actions to let go
var _hint: CanvasLayer = null
## Tapped actions fired so far (tests and the controls check read it).
var taps_fired: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	PadLayers._router_added()


func _input(ev: InputEvent) -> void:
	InputDeviceMode.note_event(ev, PadLayers.slot)
	if ev is InputEventJoypadButton:
		var jb := ev as InputEventJoypadButton
		var b := int(jb.button_index)
		if jb.pressed:
			if _mod < 0 and PadLayers.is_modifier(b):
				if PadLayers.begin_layer(b):
					_mod = b
					_mod_t = Time.get_ticks_msec()
					_used = false
					_pulled.clear()
			elif _mod >= 0 and b != _mod:
				_used = true
		elif b == _mod:
			_end(true)
	elif ev is InputEventJoypadMotion:
		var jm := ev as InputEventJoypadMotion
		var axis := int(jm.axis)
		var was := absf(float(_axes.get(axis, 0.0)))
		_axes[axis] = jm.axis_value
		PadLayers.axis_back(axis, jm.axis_value)
		if _mod < 0:
			return
		if absf(jm.axis_value) < InputBinder.DEFAULT_DEADZONE:
			_pulled.erase(axis)
		elif was < InputBinder.DEFAULT_DEADZONE and PadLayers.is_base_of_active(ev):
			_pulled[axis] = signf(jm.axis_value)      # (a stick that was out before the modifier goes on with what it did)
		if absf(jm.axis_value) >= InputDeviceMode.AXIS_THRESHOLD and PadLayers.is_base_of_active(ev):
			_used = true


func _end(allow_tap: bool) -> void:
	var mod := _mod
	_mod = -1
	PadLayers.end_layer(_pulled)
	_show_hint(-1)
	if not allow_tap or _used or Time.get_ticks_msec() - _mod_t > PadLayers.TAP_MAX_MSEC:
		return
	for aid: String in PadLayers.taps_of(mod):
		_fire(StringName(aid))


func _fire(action: StringName) -> void:
	if not InputMap.has_action(action):
		return
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	e.strength = 1.0
	Input.parse_input_event(e)
	_pending.append([action, TAP_HOLD_FRAMES, Engine.get_physics_frames() + TAP_HOLD_TICKS])
	taps_fired.append(String(action))


func _process(_delta: float) -> void:
	var p := get_parent()
	if p != null and p.get_child(p.get_child_count() - 1) != self:
		p.move_child.call_deferred(self, -1)
	for i in range(_pending.size() - 1, -1, -1):
		var pe: Array = _pending[i]
		pe[1] = int(pe[1]) - 1
		if int(pe[1]) <= 0 and Engine.get_physics_frames() >= int(pe[2]):
			var e := InputEventAction.new()
			e.action = pe[0]
			e.pressed = false
			Input.parse_input_event(e)
			_pending.remove_at(i)
	if _mod >= 0 and PadLayers.active_modifier() != _mod:
		# The binder rewrote the map meanwhile (a rebind, a scene change): that layer is gone.
		_mod = -1
		_show_hint(-1)
	elif _mod >= 0 and Time.get_ticks_msec() - _mod_t >= HINT_DELAY_MSEC and get_viewport().gui_get_focus_owner() == null:
		_show_hint(_mod)   # in the world only: in a menu (a control has focus) LB / RB turn pages and need no card


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _mod >= 0:
		_end(false)


## The held modifier (-1 none).
func held_modifier() -> int:
	return _mod


func _show_hint(mod: int) -> void:
	if mod < 0:
		if _hint != null:
			_hint.visible = false
		return
	if _hint == null:
		var scr := load(_HintScript) as GDScript
		if scr == null:
			return
		_hint = scr.new()
		add_child(_hint)
	if not _hint.visible or int(_hint.get("modifier")) != mod:
		_hint.call(&"show_layer", mod)
