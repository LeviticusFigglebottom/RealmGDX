class_name CombatInput
extends RefCounted
## The combat input layer behind `combat.style` (GAME_PLAN §8 #6). Both styles drive the same ActionFSM
## attacks; only the mapping differs.
##   simple:      click = light attack (alternating right / left cuts, a thrust every third), hold = heavy
##                (the held swing turns into an overhead), RMB = block.
##   directional: the mouse's movement in the moment before the click picks the swing (Mount & Blade):
##                right -> from the right, left -> from the left, up -> overhead, down -> thrust.
##                Hold = heavy in the same direction. RMB = block.
## Feed mouse motion with mouse(); call tick() once per physics frame with the button states.

const WINDOW := 0.15          # seconds of mouse history that choose a direction
const DEADZONE := 4.0         # pixels of movement below which the last direction is kept
const CHAIN_RESET := 1.2      # simple: idle this long and the cut chain starts over

var style := &"simple"
var last_dir := &"right"
var _hist: Array = []          # [time, Vector2]
var _time := 0.0
var _was_down := false
var _chain := 0
var _last_attack_t := -10.0


func mouse(rel: Vector2) -> void:
	_hist.append([_time, rel])


## The direction the recent mouse movement asks for (directional style).
func pick_dir() -> StringName:
	var sum := Vector2.ZERO
	for h: Array in _hist:
		if _time - float(h[0]) <= WINDOW:
			sum += h[1] as Vector2
	if sum.length() < DEADZONE:
		return last_dir
	if absf(sum.x) >= absf(sum.y):
		return &"right" if sum.x > 0.0 else &"left"
	return &"overhead" if sum.y < 0.0 else &"thrust"


func tick(dt: float, attack_down: bool, block_down: bool, fsm: ActionFSM) -> void:
	_time += dt
	while not _hist.is_empty() and _time - float(_hist[0][0]) > 0.5:
		_hist.pop_front()
	if attack_down and not _was_down:
		var d: StringName
		if style == &"directional":
			d = pick_dir()
		else:
			if _time - _last_attack_t > CHAIN_RESET:
				_chain = 0
			d = [&"right", &"left", &"right", &"thrust"][_chain % 4]
			_chain += 1
		if fsm.begin_attack(d, true):
			last_dir = d
			_last_attack_t = _time
	elif not attack_down and _was_down:
		fsm.release_attack()
	if attack_down and style == &"simple" and fsm.state == ActionFSM.State.WINDUP and fsm.hold >= ActionFSM.HOLD_T:
		fsm.retarget(&"overhead")
	fsm.set_block(block_down and not attack_down)
	_was_down = attack_down
