class_name NpcDummy
extends RigActor
## A practice NPC on the shared rig and FSM: walks a patrol (waypoints, a pause and a look around at
## each), reacts when struck (turns to face the attacker, stays alert), can block (block_mode) and answer
## back (retaliate), goes down with a topple and gets back up after a while.
## Its brain does not touch the actor's state: it issues the same GameCommands a player's input does
## (through the bus when one is bound, slot -1; directly otherwise). Randomness comes from its own seeded
## RNG, never the global stream.

var patrol: Array[Vector3] = []
var walk_speed := 1.3                 # kept for the spike's API; patrols walk at the actor's walk pace
var pause_time := Vector2(1.0, 2.5)
var block_mode := &"never"            # &"never" | &"always" | &"react" (after being hit) | &"manual" (commands only)
var retaliate := false
var respawn_time := 5.0
var skill := 0.5                      # 0..1: block reading speed (CombatRules.read_delay)
var brain_rng := RandomNumberGenerator.new()
var alert := 0.0                      # seconds left of facing whoever hit it
var foe: RigActor
var source: CommandSource             # set by the host (bus) - else commands execute directly
var _wp := 0
var _wait := 0.0
var _home := Vector3.ZERO
var _home_yaw := 0.0
var _dead_t := 0.0
var _think := 0.0
var _sent := {}                       # last value sent per state op (move/look/block), to send changes only


func begin(seed_value: int) -> void:
	brain_rng.seed = seed_value
	_home = global_position
	_home_yaw = rotation.y
	face_yaw = rotation.y
	anim.ready = false
	victor_kind = &"brawl" if family == &"" else &"bandit"
	hit_taken.connect(_on_hit)


func _on_hit(info: Dictionary) -> void:
	foe = info.attacker
	alert = 6.0
	_wait = 0.0


func send(op: StringName, args := {}) -> void:
	if source != null:
		source.send(op, args)
	else:
		command(op, args)


## Sends a state op only when its value changes (move / look / block are states, not events).
func _state(op: StringName, args: Dictionary) -> void:
	if _sent.get(op, null) == args:
		return
	_sent[op] = args
	send(op, args)


func tick(dt: float) -> void:
	_brain(dt)
	super(dt)


func _brain(dt: float) -> void:
	if is_down():
		_dead_t += dt
		if _dead_t >= respawn_time:
			_dead_t = 0.0
			revive(_home, _home_yaw)
			_sent.clear()
			_wp = 0
		return
	alert = maxf(0.0, alert - dt)
	anim.ready = alert > 0.0 or block_mode == &"always"
	# Guard: in directional fights the NPC reads the incoming swing after its read delay (else it guesses).
	var guard := block_mode == &"always" or (block_mode == &"react" and alert > 0.0)
	if block_mode != &"manual" and fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]:
		var bdir := &""
		var f := _nearest_threat()
		if f and f.input_style == &"directional":
			bdir = block_dir if block_dir != &"" else &"right"
			if f.fsm.state == ActionFSM.State.WINDUP and f.fsm.state_t >= CombatRules.read_delay(skill, float(traits.get("calm", 0.0)), float(traits.get("hot", 0.0))):
				bdir = f.fsm.dir
		_state(&"block", {"on": guard and not _wants_swing(), "dir": bdir})
	if alert > 0.0 and foe and is_instance_valid(foe):
		var to := foe.global_position - global_position
		_state(&"move", {"dir": Vector3.ZERO})
		_state(&"look", {"yaw": snappedf(atan2(to.x, to.z), 0.001), "pitch": 0.0})
		_think -= dt
		if retaliate and _think <= 0.0 and to.length() < 1.7 and not foe.is_down():
			_think = brain_rng.randf_range(0.7, 1.4)
			if fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]:
				_state(&"block", {"on": false, "dir": &""})
				var d: StringName = [&"right", &"left", &"overhead"][brain_rng.randi() % 3]
				send(&"attack_press", {"dir": d})
				if brain_rng.randf() >= 0.25:
					send(&"attack_release")
		elif fsm.state == ActionFSM.State.WINDUP and fsm.charging and fsm.hold >= ActionFSM.HOLD_T:
			send(&"attack_release")
		return
	if patrol.is_empty() or sitting != &"":
		_state(&"move", {"dir": Vector3.ZERO})
		return
	if _wait > 0.0:
		_wait -= dt
		_state(&"move", {"dir": Vector3.ZERO})
		return
	var target := patrol[_wp]
	var to := Vector3(target.x - global_position.x, 0, target.z - global_position.z)
	if to.length() < 0.25:
		_wp = (_wp + 1) % patrol.size()
		_wait = brain_rng.randf_range(pause_time.x, pause_time.y)
		var nxt := patrol[_wp] - global_position
		_state(&"move", {"dir": Vector3.ZERO})
		_state(&"look", {"yaw": snappedf(atan2(nxt.x, nxt.z), 0.001), "pitch": 0.0})   # turn on the spot toward the next leg
		return
	# Walk at the patrol pace: the move intent scales the actor's walk speed.
	var pace := clampf(walk_speed / RigActor.WALK, 0.1, 1.0)
	_state(&"move", {"dir": (to.normalized() * pace).snapped(Vector3.ONE * 0.001)})
	_state(&"look", {"yaw": snappedf(atan2(to.x, to.z), 0.001), "pitch": 0.0})


func _nearest_threat() -> RigActor:
	if foe and is_instance_valid(foe) and not foe.is_down():
		return foe
	return null


func _wants_swing() -> bool:
	return false
