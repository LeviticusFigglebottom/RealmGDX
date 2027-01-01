extends NpcDummy
## A living inn regular (M2 "One Evening at the Inn"): a RigActor whose brain issues the same GameCommands a
## player's input does (slot -1 through the host's bus). The PersonStore (stand-in Chronicle) decides WHERE
## they are and WHAT they do (schedule -> InnPresenter action); this brain only turns that into the body:
##   away      not at the inn (patrol / home): hidden, not ticked, no collision
##   seat      on their bench doing the scheduled hand action (drink, talk, dice, strum, sleep)
##   stand     at a standing post (the innkeeper behind the bar, the watch by the door), authored pose
##   walk      to a target (arriving through the door, going back to the seat after a fight)
##   talk      facing the player they are in conversation with
##   fight     a foe: close in and swing (Bold / Hot people and the watch), else...
##   flee      ...back off from the threat (Timid people), or kneel and yield when cornered
##   fire      fetch water and throw it, or flee (FireResponse intents; owner decision 8)
## Down: knocked out people come to after DOWN_S and go back to their seat; the dead stay dead.
## Nothing here writes sim state: deeds come from the actor (CombatDeeds) and the matter layer.

const DOWN_S := 40.0
const STUCK_S := 4.0
const ARRIVE_M := 0.35

var person := 0                       # Person id (== actor_id)
var key := &""                        # cast key (marta, rusk, ...)
var mode := &"away"
var seat_pos := Vector3.ZERO          # world metres, floor level
var seat_yaw := 0.0
var seat_action := &""                # scheduled hand action (drink / talk / dice / strum / sleep / wipe / watch)
var standing_post := false            # stands at its spot instead of sitting
var talk_to: RigActor = null          # conversation partner (faces them)
var walk_to := Vector3.ZERO
var walk_then := &"seat"
var move_ms := 0.0                    # last _move cost (diagnostics)
const WEDGE_MS := 12.0
static var wedge_looks := true         # a planted fault (test_tpose_detector JAMMED): only the clock is asked
static var all_wedged := false         # (test_tpose_detector JAMMED: as on a slow machine, every step takes too long)
const WEDGE_FRAMES := 8
const SETTLE_MPS := 1.0          # the last step onto the bench, and the turn on it
const SETTLE_TURN := 7.0
var _settling := false
var safe_pos := Vector3.INF           # open floor to step out to when wedged (the bubble sets the inn door)
var wedge_resets := 0
var _wedged := 0
var fire_intent := {}                 # FireResponse.intents[person] (set by the bubble each tick)
var bold := 0                         # trait poles, -100..100
var hot := 0
var needed := ""                      # the matter of the journey's that still needs them alive ("" for none; InnJourneyPurse)
var young := false                     # a child or a youth (InnBubble.spawn_npc, by the age they have): never dies of a blow
var guard := false
var fight_t := 0.0
var _down_t := 0.0
var _stuck_t := 0.0
var _last_pos := Vector3.ZERO
var _hidden := false
var _provoke_in := -1.0               # seconds until a delayed reaction (a shock convulses first)
var _provoke_by: RigActor = null
var _pose_goes := false
var ways: RoomWay = null               # how the floor lies (the bubble's)
var mourns := false                    # somebody lies dead in the room: no seat, no drink (InnBubble._room_mourns)
var door_at := Vector3.INF
var body_at := Vector3.INF             # by whom they kneel
var _knee_m := 0.4                     # how far the hips sink when they kneel (his shin)
var no_way := false                    # nothing leads to his foe,
var _no_way_s := 0.0                   # for so long now
var left_room := false                 # out by the door: the bubble takes the body away
var _path := PackedVector3Array()
var _path_i := 0
var _path_to := Vector3.INF
var _path_s := 0.0
const WAY_S := 0.7                     # a way is asked again so often at most
const REACH_M := 1.45
const AT_DOOR_M := 0.7
const HOLD_IN_M := 1.9                 # who comes so near a guard at the door is fought (a warrant has its word before, InnBubble._guard_duty)
static var gets_up := true             # a planted fault (test_tpose_detector): let go in the bench, as until 25 December


func configure(p_person: int, p_key: StringName, trait_row: Array, is_guard: bool) -> void:
	person = p_person
	key = p_key
	if is_inside_tree() and rig != null and rig.bones.has(&"lower_leg_l"):
		_knee_m = clampf((rig.bones[&"lower_leg_l"] as Node3D).global_position.y - global_position.y - S, 0.2, 0.5)
	bold = int(trait_row[0]) if trait_row.size() > 0 else 0
	hot = int(trait_row[7]) if trait_row.size() > 7 else 0
	guard = is_guard
	var names := ["bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"]
	for i in mini(names.size(), trait_row.size()):
		traits[names[i]] = float(trait_row[i]) / 100.0
	traits["calm"] = -float(traits.get("hot", 0.0))
	victor_kind = &"law" if guard else &"brawl"
	respawn_time = 1e9                # the bubble decides when people come to (DOWN_S)
	retaliate = bold >= 30 or hot >= 50 or guard
	block_mode = &"react"
	skill = clampf(0.35 + bold / 300.0 + (0.3 if guard else 0.0), 0.1, 0.9)


func _on_hit(info: Dictionary) -> void:
	super._on_hit(info)
	var a: RigActor = info.get("attacker")
	if a == null or a == self:
		return
	provoked(a)


## As provoked(), after `delay` seconds (a lightning strike locks the body up while the charge runs through it).
func provoked_after(a: RigActor, delay: float) -> void:
	if delay <= 0.0:
		provoked(a)
		return
	_provoke_by = a
	_provoke_in = delay


## Up from the bench to where there is room, as anybody gets up in a hurry (BenchSeat): his body is where the bench is, and let go
## there it jams on the bench or the table.
func _stand_off_bench() -> void:
	if sitting == &"":
		if gets_up and bench == null and standing_post and held_still and BenchSeat.jammed(self):
			bench = BenchSeat.aside(self)      # (a post by a counter or a post of the house)
		return
	anim.action = &""
	_pose_goes = true
	if gets_up and is_inside_tree():
		bench = BenchSeat.seated(self, seat_pos, seat_yaw)
		bench.rise(self, true)
	sitting = &""


## Someone attacked this person (a blow, or a spell that landed on them): the Bold / Hot and the watch turn on
## them, the rest back away.
func provoked(a: RigActor) -> void:
	_provoke_in = -1.0
	_provoke_by = null
	foe = a
	_stand_off_bench()
	anim.action = &""
	_pose_goes = true
	talk_to = null
	if retaliate:
		mode = &"fight"
		fight_t = 25.0
	else:
		mode = &"flee"
		fight_t = 12.0


## The watch (or anyone) takes on a foe (arrest resisted, a brawl joined).
func engage(target: RigActor, seconds := 40.0) -> void:
	foe = target
	alert = seconds
	fight_t = seconds
	_stand_off_bench()
	anim.action = &""
	_pose_goes = true
	talk_to = null
	retaliate = true
	mode = &"fight"
	if guard and family == &"":
		send(&"equip", {"family": &"blade"})


## By the ways of the room as near to `to` as they lead; true when there (or at their end).
func _go(to: Vector3, dt: float, sprinting: bool, near := ARRIVE_M) -> bool:
	if Vector2(to.x - global_position.x, to.z - global_position.z).length() <= near:
		_state(&"move", {"dir": Vector3.ZERO})
		return true
	if ways == null or not ways.ready():
		return _walk_step(to, dt, 1.0, sprinting, false)
	_path_s -= dt
	if _path_s <= 0.0 and (_path_to.distance_to(to) > 0.4 or _stuck_t > 0.5 or _path.is_empty()):
		_path = ways.way(global_position, to)
		_path_to = to
		_path_i = 0
		_path_s = WAY_S
		_stuck_t = 0.0
	while _path_i < _path.size():
		var wp := _path[_path_i]
		if Vector2(wp.x - global_position.x, wp.z - global_position.z).length() >= ARRIVE_M:
			_walk_step(wp, dt, 1.0, sprinting, false)
			return false
		_path_i += 1
	_state(&"move", {"dir": Vector3.ZERO})
	return true


## The room has a dead man in it (or the fight is over and it has): nobody goes back to a cup. A guard bars the door, the rest leave.
func leave_or_hold() -> void:
	_stand_off_bench()
	anim.action = &""
	_pose_goes = true
	talk_to = null
	_stuck_t = 0.0
	_path = PackedVector3Array()
	mode = &"hold" if guard else &"out"


func kneel_by(at: Vector3) -> void:
	leave_or_hold()
	body_at = at
	mode = &"kneel"


## Behind her bar, turned to him, and calling: she is no fencer (InnBubble._on_inn_murder).
func call_out(at: RigActor) -> void:
	foe = at
	_stand_off_bench()
	anim.action = &""
	_pose_goes = true
	talk_to = null
	mode = &"calls"


## Placed by the schedule: on its seat (or standing post) doing `action`.
## `on_foot`: they have just walked up to it: the last step and the turn are theirs (_move), they are not set down on it.
func place_at_seat(pos: Vector3, yaw: float, action: StringName, standing: bool, on_foot := false) -> void:
	seat_pos = pos
	seat_yaw = yaw
	seat_action = action
	standing_post = standing
	_show(true)
	_settling = on_foot and global_position.distance_to(pos) < 0.6
	if not _settling:
		global_position = pos
		rotation.y = yaw
	face_yaw = yaw
	velocity = Vector3.ZERO
	if not _settling:
		reset_physics_interpolation()
	_sit_down()


func _sit_down() -> void:
	_pose_goes = false
	mode = &"stand" if standing_post else &"seat"
	sitting = &"" if standing_post else &"sit"
	anim.action = &"" if seat_action in [&"watch", &""] else seat_action
	anim.authored_w = 1.0 if standing_post and not anim.authored.is_empty() else 0.0
	_sent.clear()


## Arrives from somewhere (the inn door) and walks to its seat.
func arrive(from: Vector3, pos: Vector3, yaw: float, action: StringName, standing: bool) -> void:
	seat_pos = pos
	seat_yaw = yaw
	seat_action = action
	standing_post = standing
	_show(true)
	global_position = from
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	sitting = &""
	anim.action = &""
	anim.authored_w = 0.0
	walk_to = pos
	walk_then = &"seat"
	mode = &"walk"
	_stuck_t = 0.0


func go_away() -> void:
	mode = &"away"
	_show(false)


func _show(on: bool) -> void:
	_hidden = not on
	visible = on
	collision_layer = ACTOR_LAYER if on and not is_down() else 0
	for hb in _hurt_areas():
		hb.monitorable = on and not dead
		hb.collision_layer = HitSweeper.HURT_LAYER if on else 0      # a sweep asks the space, which does not mind `monitorable`: who has left took blows


func may_die() -> bool:
	return needed == "" and not young


func is_present() -> bool:
	return mode != &"away"


## What a sentence about them, or their line, says they do goes over the bench's pose; not over a walk, a fight or a fire.
func _pose(pose: Dictionary) -> void:
	if mode in [&"seat", &"stand", &"talk"] and not is_down():
		IdleManners.gesture(pose, null, rig)
	if mode == &"kneel" and not is_down() and Vector2(body_at.x - global_position.x, body_at.z - global_position.z).length() < 1.3 and velocity.length() < 0.1:
		ResidentPoses.apply(pose, &"kneel", 0.0, _knee_m)
	super._pose(pose)


func tick(dt: float) -> void:
	if mode == &"away":
		return
	if _pose_goes:                     # out of the pose of his work over a moment, not in one frame
		anim.authored_w = move_toward(anim.authored_w, 0.0, dt / 0.2)
		_pose_goes = anim.authored_w > 0.0
	super.tick(dt)


## Seated or standing at a post: the body is held exactly on its spot (benches overlap the capsule).
func _move(dt: float) -> void:
	if is_down():
		_stand_off_bench()                 # struck down on the bench: he falls beside it
	# (Burnt or shocked by nobody he jerks where he sits: the bench holds him, he is not let go in it.)
	if mode in [&"seat", &"stand", &"talk"] and not is_down() and bench == null \
			and (fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK] or gets_up and (sitting != &"" or standing_post)):
		if _settling and mode != &"talk":
			global_position = global_position.move_toward(seat_pos, SETTLE_MPS * dt)
			rotation.y = rotate_toward(rotation.y, seat_yaw, SETTLE_TURN * dt)
			_settling = global_position.distance_to(seat_pos) > 0.001 or absf(angle_difference(rotation.y, seat_yaw)) > 0.01
		else:
			_settling = false
			global_position = seat_pos if mode != &"talk" or sitting != &"" else global_position
		velocity = Vector3.ZERO
		held_still = true                  # people lane: on its feet (or its bench), not falling: no arms thrown out
		if sitting == &"" :
			rotation.y = rotate_toward(rotation.y, face_yaw, turn_rate * dt)
		_yaw_rate = 0.0
		_prev_yaw = rotation.y
		return
	held_still = false
	var t0 := Time.get_ticks_usec()
	super._move(dt)
	move_ms = (Time.get_ticks_usec() - t0) / 1000.0
	# A capsule wedged into rough voxel geometry (a bench, a door stub, rock) makes every move_and_slide resolve
	# hundreds of tiny triangles. When that persists, step out to known open floor.
	# (The clock alone does not tell it: on a slow machine every step takes so long. Somebody who touches nothing is not wedged, and
	# who is on his way off a bench goes on: begun again in the middle, his hips leapt 0.4 m.)
	_wedged = _wedged + 1 if (move_ms > WEDGE_MS or all_wedged) and (bench == null or not wedge_looks) else 0
	if _wedged >= WEDGE_FRAMES and safe_pos != Vector3.INF:
		if wedge_looks and not BenchSeat.jammed(self, 0.04):
			_wedged = 0
			return
		_wedged = 0
		wedge_resets += 1
		bench = BenchSeat.aside(self) if gets_up and (wedge_resets % 10 != 0 or wedge_looks and not BenchSeat.jammed(self)) else null
		if bench != null or wedge_looks and not BenchSeat.jammed(self):
			return                        # he steps free, seen by everybody; only who jams again and again is set down elsewhere
		global_position = safe_pos
		velocity = Vector3.ZERO
		reset_physics_interpolation()


static var planted_walks_on := false                 # planted fault: a talk stops nobody who is on his way


## In a talk with somebody who still stands before him.
func spoken_to() -> bool:
	return not planted_walks_on and talk_to != null and is_instance_valid(talk_to) and talk_to.global_position.distance_to(global_position) < HEAR_M


func _brain(dt: float) -> void:
	if is_down():
		if dead:
			return
		_down_t += dt
		if _down_t >= DOWN_S:
			_down_t = 0.0
			get_up(0.4)
			foe = null
			_sent.clear()
			_walk_home()
		return
	_down_t = 0.0
	if _provoke_in >= 0.0:
		_provoke_in -= dt
		if _provoke_in < 0.0 and _provoke_by != null and is_instance_valid(_provoke_by):
			provoked(_provoke_by)
	match mode:
		&"seat", &"stand":
			_state(&"move", {"dir": Vector3.ZERO})
			_state(&"block", {"on": false, "dir": &""})
			if talk_to != null and is_instance_valid(talk_to):
				var to := talk_to.global_position - global_position
				if standing_post:
					_state(&"look", {"yaw": snappedf(atan2(to.x, to.z), 0.001), "pitch": 0.0})
			else:
				_state(&"look", {"yaw": snappedf(seat_yaw, 0.001), "pitch": 0.0})
			if not fire_intent.is_empty() and StringName(fire_intent.get("kind", &"idle")) != &"idle":
				_stand_off_bench()
				anim.action = &""
				_pose_goes = true
				mode = &"fire"
		&"talk":
			_state(&"move", {"dir": Vector3.ZERO})
		&"walk":
			if spoken_to() and walk_then != &"talk":      # stopped on his way: he hears it out and then goes on
				var to := talk_to.global_position - global_position
				_state(&"move", {"dir": Vector3.ZERO})
				_state(&"look", {"yaw": snappedf(atan2(to.x, to.z), 0.001), "pitch": 0.0})
				_stuck_t = 0.0
			elif _walk_step(walk_to, dt, 1.0):
				if walk_then == &"seat":
					place_at_seat(seat_pos, seat_yaw, seat_action, standing_post, true)
				else:
					mode = walk_then
		&"fight":
			fight_t -= dt
			_fight(dt)
			if fight_t <= 0.0 or foe == null or not is_instance_valid(foe) or foe.is_down() or (foe.yielded and not guard):
				foe = null
				alert = 0.0
				_state(&"block", {"on": false, "dir": &""})
				_walk_home()
			elif no_way and _no_way_s > 2.0:    # nothing leads to him: the watch waits where the man must come out
				leave_or_hold()
		&"hold":
			if _go(door_at, dt, true, AT_DOOR_M) and foe != null and is_instance_valid(foe):
				var to := foe.global_position - global_position
				_state(&"look", {"yaw": snappedf(atan2(to.x, to.z), 0.001), "pitch": 0.0})
				if not foe.is_down() and not foe.yielded and to.length() < HOLD_IN_M:
					engage(foe, 30.0)
			if not mourns and (foe == null or not is_instance_valid(foe) or foe.is_down() or foe.yielded):
				_walk_home()
		&"out":
			if _go(door_at, dt, true, AT_DOOR_M):
				left_room = true
			elif not mourns:
				_walk_home()
		&"kneel":
			if _go(body_at, dt, false, 0.9):
				var to := body_at - global_position
				_state(&"look", {"yaw": snappedf(atan2(to.x, to.z), 0.001), "pitch": 0.0})
			if not mourns:
				_walk_home()
		&"calls":
			_state(&"move", {"dir": Vector3.ZERO})
			if foe != null and is_instance_valid(foe):
				var to := foe.global_position - global_position
				_state(&"look", {"yaw": snappedf(atan2(to.x, to.z), 0.001), "pitch": 0.0})
			if not mourns:
				_walk_home()
		&"flee":
			fight_t -= dt
			if foe != null and is_instance_valid(foe) and not foe.is_down():
				var away := global_position - foe.global_position
				away.y = 0.0
				if away.length() < 6.0:
					_walk_step(global_position + away.normalized() * 3.0, dt, 1.0, true, false)
				else:
					_state(&"move", {"dir": Vector3.ZERO})
				if fight_t < 8.0 and away.length() < 1.6 and not yielded and bold < -30:
					send(&"yield", {"to": foe.actor_id})
			if fight_t <= 0.0:
				foe = null
				_walk_home()
		&"fire":
			var k := StringName(fire_intent.get("kind", &"idle"))
			if fire_intent.is_empty() or k == &"idle":
				_walk_home()
			else:
				var tgt: Vector3 = fire_intent.get("target", global_position)
				var via := bool(fire_intent.get("via", false))     # a stair waypoint, not the fire or the butt
				var flat := Vector2(tgt.x - global_position.x, tgt.z - global_position.z).length()
				var there := false
				if not via:
					if k == &"throw":
						there = flat <= 2.0 and absf(tgt.y - global_position.y) <= 2.0
					elif k == &"fetch":
						there = flat <= 0.45
				if there:
					_state(&"move", {"dir": Vector3.ZERO})
					var to := tgt - global_position
					_state(&"look", {"yaw": snappedf(atan2(to.x, to.z), 0.001), "pitch": 0.0})
				else:
					# never teleport onto a fire (or into what is burning); a stuck walk to the butt's stand point
					# or to a stair waypoint (open floor) may step there, like any other stuck walk
					_walk_step(tgt, dt, 1.0, true, via or k == &"fetch")


func _walk_home() -> void:
	if mourns:
		leave_or_hold()
		return
	_stand_off_bench()
	anim.action = &""
	_pose_goes = true
	walk_to = seat_pos
	walk_then = &"seat"
	mode = &"walk"
	_stuck_t = 0.0


## One step toward `to`; true when there. Teleports when stuck and `may_teleport` (benches, tables: there is no
## navmesh yet); a flight from a foe or a walk onto a fire never does.
const HEAR_M := 5.0


func _walk_step(to: Vector3, dt: float, pace: float, sprinting := false, may_teleport := true) -> bool:
	var d := Vector3(to.x - global_position.x, 0, to.z - global_position.z)
	if d.length() < ARRIVE_M:
		_state(&"move", {"dir": Vector3.ZERO})
		return true
	var moved := global_position.distance_to(_last_pos)
	_last_pos = global_position
	if moved < 0.4 * dt:
		_stuck_t += dt
	else:
		_stuck_t = maxf(0.0, _stuck_t - dt)
	if _stuck_t > STUCK_S and may_teleport:
		_stuck_t = 0.0
		global_position = to
		velocity = Vector3.ZERO
		reset_physics_interpolation()
		return true
	_state(&"move", {"dir": (d.normalized() * pace).snapped(Vector3.ONE * 0.001), "sprint": sprinting})
	_state(&"look", {"yaw": snappedf(atan2(d.x, d.z), 0.001), "pitch": 0.0})
	return false


func _fight(dt: float) -> void:
	if foe == null or not is_instance_valid(foe):
		return
	alert = maxf(alert, 1.0)
	anim.ready = true
	var to := foe.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	_state(&"look", {"yaw": snappedf(atan2(to.x, to.z), 0.001), "pitch": 0.0})
	no_way = false
	if dist > REACH_M:
		_state(&"block", {"on": false, "dir": &""})
		no_way = _go(foe.global_position, dt, dist > 4.0, REACH_M) and ways != null and ways.ready()
		_no_way_s = _no_way_s + dt if no_way else 0.0
		return
	_state(&"move", {"dir": Vector3.ZERO})
	# Guard reads directional swings after the data-driven read delay (NpcDummy's rule), else guesses.
	var bdir := &""
	if foe.input_style == &"directional" and foe.fsm.state == ActionFSM.State.WINDUP and foe.fsm.state_t >= CombatRules.read_delay(skill, float(traits.get("calm", 0.0)), float(traits.get("hot", 0.0))):
		bdir = foe.fsm.dir
	var threatened := foe.fsm.state in [ActionFSM.State.WINDUP, ActionFSM.State.ACTIVE]
	_think -= dt
	if fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]:
		if threatened and brain_rng.randf() < 0.5 + skill * 0.4:
			_state(&"block", {"on": true, "dir": bdir})
		elif _think <= 0.0 and not vitals.is_winded():
			_think = brain_rng.randf_range(0.6, 1.3) * (0.8 if hot >= 50 else 1.0)
			_state(&"block", {"on": false, "dir": &""})
			var d: StringName = [&"right", &"left", &"overhead"][brain_rng.randi() % 3]
			send(&"attack_press", {"dir": d})
			if brain_rng.randf() >= 0.3:
				send(&"attack_release")
		elif not threatened and fsm.state == ActionFSM.State.BLOCK:
			_state(&"block", {"on": false, "dir": &""})
	elif fsm.state == ActionFSM.State.WINDUP and fsm.charging and fsm.hold >= ActionFSM.HOLD_T:
		send(&"attack_release")
