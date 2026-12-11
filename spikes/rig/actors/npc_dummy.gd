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
## Make way (scale/walkability fix): a villager the player walks into steps aside (or, in a doorway or a
## passage too narrow to pass, walks on ahead out of it, then aside). Two capsules need 18 voxels; doors
## are 12-14, so without this a villager standing in a doorway blocks it for good.
var make_way := true
var _way_t := 0.0
var _way_dir := Vector3.ZERO
const WAY_NEAR := 1.15        # m: the player this close (centre to centre) and walking at us
const WAY_TIME := 1.0         # s per step aside (about a capsule width and a half at walking pace)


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
	if make_way and alert <= 0.0 and sitting == &"" and _making_way(dt):
		return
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


## True while stepping out of the player's way (move_dir is set). See make_way.
func _making_way(dt: float) -> bool:
	if _way_t > 0.0:
		_way_t -= dt
		move_dir = _way_dir
		move_speed = walk_speed
		face_yaw = atan2(_way_dir.x, _way_dir.z)
		return true
	var pl := get_tree().get_first_node_in_group(&"player") as RigActor
	if pl == null or pl.dead or fsm.state != ActionFSM.State.IDLE:
		return false
	var to := global_position - pl.global_position
	to.y = 0.0
	if to.length() > WAY_NEAR or absf(global_position.y - pl.global_position.y) > 0.8:
		return false
	var heading := Vector3(pl.move_dir.x, 0, pl.move_dir.z)
	if heading.length() < 0.3 or heading.normalized().dot(to.normalized()) < 0.05:
		return false
	heading = heading.normalized()
	# Aside first (the side the villager already leans to), then on ahead along the player's way.
	var side := Vector3(-heading.z, 0, heading.x)
	if side.dot(to) < 0.0:
		side = -side
	# A full step clear first; in a tight doorway (a piece of furniture just inside) a half step will do,
	# and the villager takes the next step on the following check.
	for reach: float in [0.6, 0.3]:
		for d: Vector3 in [side, -side, heading, (heading + side).normalized(), (heading - side).normalized()]:
			if not test_move(global_transform, d * reach):
				_way_dir = d
				_way_t = WAY_TIME * reach / 0.6
				_wait = 0.0
				return true
	return false
