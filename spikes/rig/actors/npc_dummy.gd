class_name NpcDummy
extends RigActor
## A practice NPC on the shared rig and FSM: walks a patrol (waypoints, a pause and a look around at
## each), reacts when struck (flinch, stagger on heavies, turns to face the attacker, stays alert),
## can block (block_mode) and answer back (retaliate), dies with a topple and gets back up after a while.
## Randomness comes from its own seeded RNG (a look/plan seed), never the global stream.

var patrol: Array[Vector3] = []
var walk_speed := 1.3
var pause_time := Vector2(1.0, 2.5)
var block_mode := &"never"    # &"never" | &"always" | &"react" (raise the guard after being hit)
var retaliate := false
var respawn_time := 5.0
var rng := RandomNumberGenerator.new()
var alert := 0.0              # seconds left of facing whoever hit it
var foe: RigActor
var _wp := 0
var _wait := 0.0
var _home := Vector3.ZERO
var _home_yaw := 0.0
var _dead_t := 0.0
var _think := 0.0


func begin(seed_value: int) -> void:
	rng.seed = seed_value
	_home = global_position
	_home_yaw = rotation.y
	face_yaw = rotation.y
	anim.ready = false
	hit_taken.connect(_on_hit)


func _on_hit(info: Dictionary) -> void:
	foe = info.attacker
	alert = 6.0
	_wait = 0.0


func tick(dt: float) -> void:
	_brain(dt)
	super(dt)


func _brain(dt: float) -> void:
	move_dir = Vector3.ZERO
	if dead:
		_dead_t += dt
		if _dead_t >= respawn_time:
			_dead_t = 0.0
			revive(_home, _home_yaw)
			_wp = 0
		return
	alert = maxf(0.0, alert - dt)
	anim.ready = alert > 0.0 or block_mode == &"always"
	# Guard.
	var guard := block_mode == &"always" or (block_mode == &"react" and alert > 0.0)
	if fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]:
		fsm.set_block(guard and not _wants_swing())
	if alert > 0.0 and foe and is_instance_valid(foe):
		var to := foe.global_position - global_position
		face_yaw = atan2(to.x, to.z)
		_think -= dt
		if retaliate and _think <= 0.0 and to.length() < 1.7 and not foe.dead:
			_think = rng.randf_range(0.7, 1.4)
			if fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]:
				fsm.set_block(false)
				fsm.begin_attack([&"right", &"left", &"overhead"][rng.randi() % 3], false, rng.randf() < 0.25)
		return
	if patrol.is_empty() or sitting != &"":
		return
	if _wait > 0.0:
		_wait -= dt
		return
	var target := patrol[_wp]
	var to := Vector3(target.x - global_position.x, 0, target.z - global_position.z)
	if to.length() < 0.25:
		_wp = (_wp + 1) % patrol.size()
		_wait = rng.randf_range(pause_time.x, pause_time.y)
		var nxt := patrol[_wp] - global_position
		face_yaw = atan2(nxt.x, nxt.z)              # turn on the spot toward the next leg
		return
	move_dir = to.normalized()
	move_speed = walk_speed
	face_yaw = atan2(to.x, to.z)


func _wants_swing() -> bool:
	return false
