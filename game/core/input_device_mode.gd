class_name InputDeviceMode
extends RefCounted
## Which device a player slot is using right now: keyboard-and-mouse or a gamepad. Prompts, the controls help and
## every sentence that names an action ask this, so the glyphs change the moment the player touches the other device.
##
## Per slot (MULTIPLAYER_READY): state is keyed by player slot, never a single global player. The slot's last
## meaningful event decides; before any event, a connected pad means "pad".
##
## `revision` grows on every change, so a label can redraw when `revision` differs from the one it drew with.

const KEYS := "keys"
const PAD := "pad"
## A stick or trigger must move past this to count as using the pad (resting drift does not flip the prompts).
const AXIS_THRESHOLD := 0.5
## Mouse motion of fewer pixels than this does not flip a pad player back to keys (a bumped desk).
const MOUSE_MOTION_THRESHOLD := 6.0

static var _mode_by_slot: Dictionary = {}   # int slot -> KEYS | PAD
static var revision: int = 0


## Note one input event for a slot. Returns true when the slot's device changed.
static func note_event(ev: InputEvent, slot: int = 0) -> bool:
	var m := device_of(ev)
	if m == "":
		return false
	return set_mode(slot, m)


## The device an event belongs to ("" for an event that says nothing about it, such as a released key or drift).
static func device_of(ev: InputEvent) -> String:
	if ev == null:
		return ""
	if ev is InputEventJoypadButton:
		return PAD if (ev as InputEventJoypadButton).pressed else ""
	if ev is InputEventJoypadMotion:
		return PAD if absf((ev as InputEventJoypadMotion).axis_value) >= AXIS_THRESHOLD else ""
	if ev is InputEventKey:
		return KEYS if (ev as InputEventKey).pressed else ""
	if ev is InputEventMouseButton:
		return KEYS if (ev as InputEventMouseButton).pressed else ""
	if ev is InputEventMouseMotion:
		return KEYS if (ev as InputEventMouseMotion).relative.length() >= MOUSE_MOTION_THRESHOLD else ""
	return ""


static func set_mode(slot: int, mode: String) -> bool:
	if mode != KEYS and mode != PAD:
		return false
	if String(_mode_by_slot.get(slot, "")) == mode:
		return false
	_mode_by_slot[slot] = mode
	revision += 1
	return true


## The slot's present device: its last event, else PAD when a pad is connected, else KEYS.
static func mode(slot: int = 0) -> String:
	if _mode_by_slot.has(slot):
		return String(_mode_by_slot[slot])
	return PAD if not Input.get_connected_joypads().is_empty() else KEYS


static func is_pad(slot: int = 0) -> bool:
	return mode(slot) == PAD


## Forget a slot (player left, or a test starting clean).
static func clear(slot: int = -1) -> void:
	if slot < 0:
		_mode_by_slot.clear()
	else:
		_mode_by_slot.erase(slot)
	revision += 1
