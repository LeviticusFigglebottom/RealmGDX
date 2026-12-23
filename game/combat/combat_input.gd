class_name CombatInput
extends RefCounted
## The input layer behind `combat.style` (owner decision 6, COMBAT §4, data/combat/input_modes.json). It turns
## button and mouse states into COMMANDS ([op, args] pairs for CommandSource.send); it never touches the
## FSM. Both styles drive the same actor ops; only the mapping differs:
##   simple:      click = attack_press {dir: auto} (the actor picks the family's chain: right, left, right,
##                thrust for blades); hold = heavy (the actor turns a held simple swing into the family's
##                heavy direction); RMB = block {on, dir: ""} (omnidirectional).
##   directional: the mouse's movement in the 0.15 s before the click picks the swing (Mount & Blade):
##                right / left / up = overhead / down = thrust. Hold = heavy in that direction. RMB blocks in
##                the current mouse direction, the side guarded (CombatRules.guard_side: blocks must meet the
##                incoming swing); a raised guard changes side only on a clear flick (GUARD_TURN).
## Feed mouse motion with mouse(); call poll() once per physics frame with the button states.

const GUARD_TURN := 14.0      # pixels within the window that turn a guard already up: aiming does not shake it
const DEADZONE := 4.0         # pixels of movement below which the last direction is kept

var style := &"simple"
var window := 0.15            # seconds of mouse history that choose a direction (input_modes)
var last_dir := &"right"
var _hist: Array = []          # [time, Vector2]
var _time := 0.0
var _was_down := false
var _press_t := -1.0e9
var _was_block := false
var _block_dir := &""


func _init(p_style := &"simple") -> void:
	style = p_style
	window = float(CombatData.input_mode(&"directional").get("direction_sample_window", 0.15))


func mouse(rel: Vector2) -> void:
	_hist.append([_time, rel])


## The direction the recent mouse movement asks for (directional style).
func pick_dir(least := DEADZONE) -> StringName:
	var sum := Vector2.ZERO
	for h: Array in _hist:
		if _time - float(h[0]) <= window:
			sum += h[1] as Vector2
	if sum.length() < least:
		return last_dir
	if absf(sum.x) >= absf(sum.y):
		return &"right" if sum.x > 0.0 else &"left"
	return &"overhead" if sum.y < 0.0 else &"thrust"


## The side now guarded ("" in the simple style).
func guard_dir() -> StringName:
	return _block_dir


## Returns the commands this frame's input asks for: Array of [op: StringName, args: Dictionary].
func poll(dt: float, attack_down: bool, block_down: bool) -> Array:
	_time += dt
	while not _hist.is_empty() and _time - float(_hist[0][0]) > 0.5:
		_hist.pop_front()
	var out: Array = []
	if attack_down and not _was_down:
		if style == &"directional":
			var d := pick_dir()
			last_dir = d
			out.append([&"attack_press", {"dir": d}])
			_press_t = _time
		else:
			out.append([&"attack_press", {"dir": &"auto"}])
	elif attack_down and style == &"directional" and _time - _press_t <= ActionFSM.HOLD_T:
		# Held, the blow can still be turned to another side until it is a heavy one (input_modes: change direction in the wind-up).
		var d := pick_dir(GUARD_TURN)
		if d != last_dir:
			last_dir = d
			out.append([&"attack_retarget", {"dir": d}])
	elif not attack_down and _was_down:
		out.append([&"attack_release", {}])
	var blk := block_down and not attack_down if style == &"simple" else block_down
	var bdir := &""
	if blk and style == &"directional":
		bdir = pick_dir(GUARD_TURN if _was_block else DEADZONE)
		last_dir = bdir
	if blk != _was_block or (blk and bdir != _block_dir):
		out.append([&"block", {"on": blk, "dir": bdir}])
	_was_block = blk
	_block_dir = bdir
	_was_down = attack_down
	return out
