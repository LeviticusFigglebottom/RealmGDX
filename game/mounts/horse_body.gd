class_name HorseBody
extends Node3D
## A rideable horse (lane prod-mount, docs/slice/prod-mount/README.md), moved over the valley's ground by its own
## little simulation and drawn as a living animal (CreatureRig, data/creatures/horse.json; docs/prod/creatures/):
## jointed legs that keep their hooves where they land, a mane and tail that swing, ears and eyes of her own.
##
## Riding: the rider's commands (RigActor.move_dir / sprint / want_crouch, which the PlayerController sends as it
## always does) are the reins. Forward asks for a trot, sprint for a canter that breaks into a gallop when held,
## crouch collects her to a walk, back reins her in and then backs her. The heading turns toward the asked
## direction no faster than the gait allows (MountData.turn_rate_at: the faster, the wider the turn), the turn
## itself has weight (turn_accel), and the travel direction catches up the heading a little late (slide), so she
## carries her momentum through a bend. Stamina drains at the canter and gallop and comes back at the walk and at
## rest; at 0 she is blown and keeps to a trot until it is back to `blown_until`.
## Ground: she follows the terrain (bridge decks included), refuses ground steeper than `max_climb_deg`, drops
## deeper than `max_drop_m`, water deeper than `deep_m` and walls (a ray on world collision when it is there),
## wades slowly through shallow water and goes a little faster on a road bed.
## A river of the open country she swims under her rider where it is narrow and not in flood (HorseTerrain.swims), her back at
## the water, carried down it as she goes. Wherever she is out of her depth she swims, and with nobody on her for the nearest bank.
## A called horse steers herself toward the caller the same way (around what she refuses). Per player slot: the
## owner slot is a field; there is no singleton. The rider is carried through RigActor.carrier (one hook in
## RigActor._move) and posed seated astride (RigActor._animate -> rider_pose).

signal refused(reason: StringName)
signal arrived
## mount-b: a hoof meets the ground. `beat` is the footfall's place in the gait's pattern (0 = the stride's first
## beat, on the swap to the `_a` frame); HorseVoice plays the hoof, the breath and the dust from it.
signal footfall(beat: int, gait: StringName)
## Her rider was struck, or she was (SaddleFight): she flinches from it. `hard`: a heavy blow.
signal flinched(hard: bool)

const S := 1.0 / 16.0
const BODY_HALF := 1.1               # m from the middle of the body to the chest
const PROBE_NEAR := 0.6
const PROBE_FAR := 1.5
const WALL_RAY_Y := 0.9

const SCRAMBLE_M := 8.0

var balked := &""                    # why she would not swim the water that stopped her last: &"wide", &"flood", &"deep"
var _ashore_dir := Vector3.ZERO
var _ashore_t := 0.0
var _bank_t := 0.0                   # so long yet she looks along the bank for a way up
var _wet_at := Vector2.INF           # where she last stood in water
const BEND_FROM := 0.30              # rad between her way and the way asked: from here she gathers herself for the bend ...
const BEND_FULL := 0.90              # ... and here she is down to BEND_PACE
const BEND_PACE := 3.9               # m/s, a short trot: her circle is two and a half metres then, and she can turn in a yard
const BEND_BRAKE := 6.0              # m/s per second while she does: a turn of 120 degrees where two roads meet, at the full gallop
const ABOUT_FROM := 1.9              # rad: at more than a short trot asked to go back the way she came (at the end of a lane, or the view turned round) she is pulled up first ...
const WALL_BRAKE := 5.0              # m/s2 of the pace she keeps before a wall (she brakes with BEND_BRAKE), down to a walk at it
const WALL_PACE := 1.7
const PAST_M := 0.7                  # she goes past a post with her middle line so far from it ...
const PAST_S := 0.7                  # ... and sees it so long before she is there
const HALF_WIDE := 0.45              # m from her middle line to her side, with his knee
const ABOUT_DONE := 0.6              # ... comes round at a walk, and strides out again when she looks that way
const ABOUT_BRAKE := 8.0             # m/s per second; and she hardly turns before she is down to it: at a trot her half turn was five and a half metres wide
static var hill := true              # tests: false = her height eased onto the ground alone
const FOLK_PACE := 3.9               # m/s, a short trot: past people on foot, whatever her rider asks ...
const FOLK_WALK := 1.7               # ... and a walk behind those who are right before her: she never stands still for them
const FOLK_BRAKE := 5.0              # ... and she takes that long a way to come down to it, m/s per second
const FOLK_NEAR := 3.0               # m before them she is down to it
static var gathers := true           # tests: false = as it was, she slows for a bend only past 74 degrees
static var water_between := true     # tests: false = as it was, one cell before her never asked about
static var scramble := true          # tests: false = as it was, no way out of a river over its bank
const BALL := 1.15                  # how far before his ankle the ball of the rider's foot is (voxels, his size 1)
const FIST := Vector3(0.0, -RigPhysique.FIST, 0.0)    # the middle of his fist from the hand bone, where his hand has no socket
const STIRRUP_REACH := 13.0          # voxels the irons and reins may be drawn from where they hang
const REIN_REACH := 9.0
const CALF := 2.4                    # voxels from the middle of his shin to where the leather lies on it
const SEAT_FALLBACK := 0.36          # m from the rider's origin to his seated hips, until it is measured
## mount-b: when in the stride (phase 0..1, one `_a`/`_b` frame pair) each hoof lands. Beat 0 is on the swap to the
## `_a` frame. Walk: four even beats; trot: two diagonal pairs, one on each frame; canter: three beats close
## together, then the moment of suspension; gallop: four beats in a quick roll, then suspension.
const BEATS := {&"walk": [0.0, 0.25, 0.5, 0.75], &"trot": [0.0, 0.5], &"canter": [0.0, 0.14, 0.28],
	&"gallop": [0.0, 0.1, 0.21, 0.31]}
## mount-b: a standing horse is solid to people walking (RigActor.ACTOR_LAYER: actors collide with it, the camera's
## world probe and the horse's own wall ray do not). Her barrel and legs, and her neck and head, in her frame (m).
const SOLID_BODY := AABB(Vector3(-0.3, 0.25, -1.05), Vector3(0.6, 1.4, 2.0))
const SOLID_HEAD := AABB(Vector3(-0.2, 1.2, 0.9), Vector3(0.4, 1.0, 0.55))
const SOLID_RECHECK_S := 0.25
const FAR_M := 90.0                  # beyond this nobody sees her breathe
const CLIP_OF := {&"walk": "walk", &"trot": "trot", &"canter": "canter", &"gallop": "gallop"}

var horse_id := "bramble"
var horse_name := "Bramble"
var species := "horse"
var tack: Array = []
var owner_slot := -1
var terrain: HorseTerrain = null
var visuals := true
var mode := &"idle"                  # idle | ridden | called | stabled
var heading := 0.0                   # yaw: forward = (sin, 0, cos)
var rein_in := false                 # cloud Y (QA AUDIT_8): the rider's key said "whoa": she slows to a halt; his next step undoes it
var _rein_dir := Vector3.ZERO        # what he held when he said so (holding on is not a new wish)
var speed := 0.0                     # m/s along the heading (negative backs her)
var yaw_rate := 0.0
var travel := Vector3(0.0, 0.0, 1.0)
var stamina := 100.0
var blown := false
var gear_speed := 1.0                # lane N water: the fitted gear's speed multiplier (MountGear.apply_to)
var gear_drain := 1.0                # lane N water: the gear's multiplier on the stamina a gait costs
var gear_turn := 1.0                 # lane N water: the gear's multiplier on how fast she turns
var rider_speed := 1.0               # cloud SK: the rider's riding.speed_mult (ValleyMounts sets it while ridden)
var ground_pace := 1.0               # cloud WE: the share of her pace mud or lying snow leaves her (ValleyWeRoads sets it)
var air_drain := 1.0                 # cloud WE: what a gait costs her more in the heat (ValleyOpenSky sets it)
var rider_drain := 1.0               # cloud SK: the rider's riding.drain_mult on what a gait costs her
var keep_speed := 1.0                # lane N: hungry or badly shod she is slower (ValleyHorseKeep.effect)
var keep_drain := 1.0
var uneasy := false                  # lane N: hungry: she paws more than she rests
var breed_speed := 1.0               # cloud WE: her breed (HorseStock.breed; 1.0 for the plain riding horse)
var breed_drain := 1.0
var breed_turn := 1.0
var folk_pace := INF                 # m/s, the most the people in her way let her go (pace_for; ValleyMounts sets it while she is ridden)
var winded := false                  # the gallop is out of her until she has her wind back: sprint is a canter, and that she holds
var spurred := false                 # sprint pressed afresh at that canter: the last of her wind, and only this can leave her blown
var _about := false                  # she is coming right about
var _asked := false                  # sprint, as it was held last tick
var pace := 1.0                      # what road, gear, breed and rider make of her gaits' speeds, eased (her gait is judged without it)
var laden := 0.0                     # cloud WE: how full her saddlebags are, 0..1 (ValleyHorseDealings)
var gait := &"halt"
var sprint_t := 0.0
var on_road := false
var water_depth := 0.0
var refusal := &""                   # what she refused this tick (&"" none)
var refusals := {}                   # reason -> count
var rider: RigActor = null
var call_target := Vector3.INF
var call_t := 0.0
var comes: HorseComes = null          # on her way to whoever called her
var _room: PhysicsShapeQueryParameters3D = null
var exclude: Array[RID] = []
var ticks := 0
var tick_usec := 0                   # total, for the perf gate
var idle_t := 0.0
## mount-b: true while her body blocks walkers (standing still, nobody in the saddle, nobody inside her).
var solid := false
var footfalls := 0

var rig: CreatureRig = null          # her body (posed without visuals too: the seat moves with her back)
var _dressed := true                 # wearing her tack
var _idle_clip := "stand"
var _idle_left := 4.0
var _idle_n := 0
var _turning := false
var _solid_body: StaticBody3D = null
var _solid_wait := 0.0
var _frame := ""
var _phase := 0.0
var _seat := Vector3(0.5, 28.0, -0.5) * S
var _hip_h := SEAT_FALLBACK
var _friend: Node3D = null
var _met := 0.0                     # 0 the irons hang .. 1 they are at his feet
var _had_rider: RigActor = null
var _pitch := 0.0
var _detour_side := 1.0
var _last_grade := 0.0
var _last_front := 0.0
var _fan_t := 0.0
var _settled := false
var _fan_dir := Vector3.ZERO
var _detour_t := 0.0
var _past_side := 1.0
var _passing := false
## Straight on with nothing before her she looks ahead at every third tick. While she turns, at every one: only a turn brings a wall
## before her that was not in her line already. And at every one once there is something.
const LOOKS_EVERY := 3
const LOOKED_COS := 0.9985
const TURNS_COS := 0.9998            # a degree
var spares_looks := true             # a test plant: false looks at every tick
var _look_n := 0
var _turns := false
var _looked := Vector3.ZERO
var _looked_on := Vector3.ZERO
var _clear := INF
var along_ground := true            # test_horse_ride plants false: she looks level
var sees_walls := true              # test_horse_ride plants false: she looks no farther than her chest
var _detour_clear := 0.0


func _init() -> void:
	add_to_group(&"horses")              # YardAnimals keeps the dogs out from under her
	process_physics_priority = 20        # after the actors (RigActor ticks at 0): the rider is placed last


func setup(p_id: String, p_terrain: HorseTerrain, p_visuals: bool) -> void:
	var _qt := ValleyLife.QB()
	setup_q40(p_id, p_terrain, p_visuals)
	ValleyLife.QE("horse_body.setup", _qt)


func setup_q40(p_id: String, p_terrain: HorseTerrain, p_visuals: bool) -> void:
	horse_id = p_id
	horse_name = String(MountData.horse(p_id).get("name", p_id.capitalize()))
	terrain = p_terrain
	visuals = p_visuals
	var hd := MountData.horse(p_id)
	species = String(hd.get("species", "horse"))
	if hd.has("breed"):
		var br := HorseStock.breed(p_id)
		breed_speed = float(br.get("speed", 1.0))
		breed_drain = float(br.get("drain", 1.0))
		breed_turn = float(br.get("turn", 1.0))
	tack = hd.get("tack", []) as Array
	rig = CreatureRig.new()
	rig.name = "Horse"
	rig.setup(species, tack, String(hd.get("coat", "")), absi(p_id.hash()) % 9973 + 1, visuals)
	add_child(rig)
	_seat = rig.point("seat")
	stamina = MountData.rf("stamina_max", 100.0)
	_set_frame("stand")


func forward() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = forward_q40()
	ValleyLife.QE("horse_body.forward", _qt)
	return _qr


func forward_q40() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))


## Puts her at `p` (on the ground there) facing `yaw`, standing still.
func place(p: Vector3, yaw: float) -> void:
	var _qt := ValleyLife.QB()
	place_q40(p, yaw)
	ValleyLife.QE("horse_body.place", _qt)


func place_q40(p: Vector3, yaw: float) -> void:
	heading = wrapf(yaw, -PI, PI)
	speed = 0.0
	yaw_rate = 0.0
	_settled = true
	_set_solid(false)                    # mount-b: re-checked where she now stands before she blocks anyone
	_solid_wait = SOLID_RECHECK_S
	travel = forward()
	var y := foot_y(p.x, p.z) if terrain != null else p.y
	global_position = Vector3(p.x, y, p.z) if is_inside_tree() else Vector3.ZERO
	if not is_inside_tree():
		position = Vector3(p.x, y, p.z)
	_apply_visual()


## The saddle's seat in the world (where the rider's hips sit).
func seat_world() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = seat_world_q40()
	ValleyLife.QE("horse_body.seat_world", _qt)
	return _qr


func seat_world_q40() -> Vector3:
	return global_transform * (rig.point("seat") if rig != null else _seat)


func velocity() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = velocity_q40()
	ValleyLife.QE("horse_body.velocity", _qt)
	return _qr


func velocity_q40() -> Vector3:
	return travel * speed


# ------------------------------------------------------------------ ticking

func _enter_tree() -> void:
	var _qt := ValleyLife.QB()
	_enter_tree_q40()
	ValleyLife.QE("horse_body._enter_tree", _qt)


func _enter_tree_q40() -> void:
	TickSmooth.ask(self)


func _physics_process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_physics_process_q40(dt)
	ValleyLife.QE("horse_body._physics_process", _qt)


func _physics_process_q40(dt: float) -> void:
	if rider != null and is_instance_valid(rider) and rider.saddle != null and rider.fsm.hitstop > 0.0:
		_place_rider()                 # the blow's held frame holds them both
		return
	tick(dt)
	animate(dt)


func tick(dt: float) -> void:
	var _qt := ValleyLife.QB()
	tick_q40(dt)
	ValleyLife.QE("horse_body.tick", _qt)


func tick_q40(dt: float) -> void:
	if dt <= 0.0:
		return
	var t0 := Time.get_ticks_usec()
	ticks += 1
	refusal = &""
	if mode != &"called":
		comes = null
	match mode:
		&"stabled":
			_rest(dt)
		&"ridden":
			if rider == null or not is_instance_valid(rider):
				mode = &"idle"
				rider = null
			else:
				if rein_in and (absf(speed) < 0.05 or (rider.move_dir.length_squared() > 0.01 and _rein_dir.length_squared() < 0.01)):
					rein_in = false
				_rein_dir = rider.move_dir
				_step(Vector3.ZERO if rein_in else rider.move_dir, rider.sprint, rider.want_crouch, dt, true, rider.ahead)
		&"called":
			var on := _call_intent(dt)
			_step(on, false, false, dt, false)
		_:
			_ashore_t -= dt
			if _ashore_t <= 0.0:
				_ashore_t = 0.5
				_ashore_dir = _ashore()
			if _ashore_dir != Vector3.ZERO:      # left in deep water, or it rose round her
				_settled = false
				_step(_ashore_dir, false, false, dt, false)
			elif absf(speed) < 0.001 and absf(yaw_rate) < 0.001 and _settled:
				gait = &"halt"
				_stamina(dt)
				idle_t += dt
				_apply_frame(dt)
			else:
				_step(Vector3.ZERO, false, false, dt, false)
	if mode == &"ridden" and rider != null:
		_place_rider()
	_update_solid(dt)
	tick_usec += Time.get_ticks_usec() - t0


func _rest(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_rest_q40(dt)
	ValleyLife.QE("horse_body._rest", _qt)


func _rest_q40(dt: float) -> void:
	speed = 0.0
	yaw_rate = 0.0
	gait = &"halt"
	_stamina(dt)
	_set_frame("stand")


## Sets her off toward `target`, on her own legs over the ground; to `caller` when he is given, wherever he goes meanwhile (HorseComes).
func call_to(target: Vector3, caller: Node3D = null) -> void:
	var _qt := ValleyLife.QB()
	call_to_q40(target, caller)
	ValleyLife.QE("horse_body.call_to", _qt)


func call_to_q40(target: Vector3, caller: Node3D = null) -> void:
	call_target = target
	comes = HorseComes.new(self, target, caller)
	call_t = 0.0
	_fan_t = 0.0
	_settled = false
	mode = &"called"


func _call_intent(dt: float) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _call_intent_q40(dt)
	ValleyLife.QE("horse_body._call_intent", _qt)
	return _qr


func _call_intent_q40(dt: float) -> Vector3:
	call_t += dt
	comes.step(dt)
	call_target = comes.him()
	if comes.done:
		mode = &"idle"
		comes = null
		arrived.emit()
		return Vector3.ZERO
	return comes.dir if comes.dir != Vector3.ZERO else forward()


## Toward `dir` round what she refuses, thought over ten times a second.
func _around(dir: Vector3, dt: float) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _around_q40(dir, dt)
	ValleyLife.QE("horse_body._around", _qt)
	return _qr


func _around_q40(dir: Vector3, dt: float) -> Vector3:
	_fan_t -= dt
	if _fan_t > 0.0 and _fan_dir != Vector3.ZERO:
		return _fan_dir
	_fan_t = 0.1
	_fan_dir = _fan(dir, dt)
	return _fan_dir


## Whether she could not stand at `p` turned `yaw`, or (unless it is her journey's end) not go on from there.
func refuses_at(p: Vector3, yaw: float, end := false) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = refuses_at_q40(p, yaw, end)
	ValleyLife.QE("horse_body.refuses_at", _qt)
	return _qr


func refuses_at_q40(p: Vector3, yaw: float, end := false) -> bool:
	var d := Vector3(sin(yaw), 0.0, cos(yaw))
	var f := p + d * BODY_HALF
	var r := p - d * BODY_HALF
	var gy := terrain.ground_y(p.x, p.z)
	var fy := terrain.ground_y(f.x, f.z)
	var ry := terrain.ground_y(r.x, r.z)
	if not end and _blocked_along(d, 1.0, Vector3(p.x, gy, p.z)) != &"":
		return true
	if not terrain.inside(f.x, f.z) or absf(fy - ry) > 2.0 * BODY_HALF * tan(deg_to_rad(MountData.rf("max_climb_deg", 36.0))):
		return true
	var wy := terrain.water_y(Vector3(p.x, gy, p.z))
	if is_finite(wy) and wy - gy > MountData.rf("deep_m", 1.1):
		return true
	if not is_inside_tree():
		return false
	if _room == null:
		_room = PhysicsShapeQueryParameters3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.7, 0.8, 2.4)
		_room.shape = bx
		_room.collision_mask = 1
	_room.exclude = exclude
	var tilt := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(fy - ry, BODY_HALF * 2.0))
	_room.transform = Transform3D(tilt, Vector3(p.x, maxf(gy, (fy + ry) * 0.5) + 1.0, p.z) + d * 0.2)
	return not get_world_3d().direct_space_state.intersect_shape(_room, 1).is_empty()


func _fan(dir: Vector3, dt: float) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _fan_q40(dir, dt)
	ValleyLife.QE("horse_body._fan", _qt)
	return _qr


func _fan_q40(dir: Vector3, dt: float) -> Vector3:
	# Around what she refuses: the first of a fan of headings whose ground she would take, keeping to the side she
	# chose until the way to the caller has been clear for a moment (so she rounds a corner instead of dithering).
	if _blocked_along(dir, 2.5) == &"":
		_detour_clear += maxf(dt, 0.1)
		if _detour_clear > 0.8:
			_detour_t = 0.0
		if _detour_t <= 0.0:
			return dir
	else:
		_detour_clear = 0.0
		_detour_t = 1.0
	var s := _detour_side
	for off: float in [0.5 * s, 1.0 * s, 1.6 * s, 2.2 * s, -0.5 * s, -1.0 * s, -1.6 * s, -2.2 * s]:
		var cand := dir.rotated(Vector3.UP, off)
		if _blocked_along(cand, 2.5) == &"":
			_detour_side = signf(off)
			return cand
	return dir


func _step(dir_in: Vector3, sprint: bool, collect: bool, dt: float, ridden: bool, ahead := false) -> void:
	var _qt := ValleyLife.QB()
	_step_q40(dir_in, sprint, collect, dt, ridden, ahead)
	ValleyLife.QE("horse_body._step", _qt)


func _step_q40(dir_in: Vector3, sprint: bool, collect: bool, dt: float, ridden: bool, ahead := false) -> void:
	var fwd := forward()
	var dir := Vector3(dir_in.x, 0.0, dir_in.z)
	var want := 0.0
	var want_rate := 0.0
	var reining := false
	var bending := false
	var max_turn := MountData.turn_rate_at(speed) * gear_turn * breed_turn
	var pos := global_position
	if dir.length_squared() > 0.01:
		dir = dir.normalized()
		_bank_t = maxf(0.0, _bank_t - dt)
		if ridden and (_bank_t > 0.0 or afloat()) and (ahead or dir.dot(fwd) > -0.7):
			dir = _around(dir, dt)           # coming out of the river she finds herself the place where the bank lets her up
		var along := dir.dot(fwd)
		# Back, or the view turned round and forward pressed? The direction is the same; for forward she comes about (she
		# crept backwards at 0.8 m/s for as long as it was held).
		if ridden and along < -0.7 and not ahead:
			reining = true
			want = 0.0 if speed > 0.3 else -MountData.rf("rein_back", 0.8)
			sprint_t = 0.0
		else:
			# In a brook under a bank she cannot climb she looks for the gap beside it herself, as near his way as there is one. (Deep
			# water she refuses, and he is told.)
			if scramble and ridden and not collect and _wet_at.distance_squared_to(Vector2(pos.x, pos.z)) < SCRAMBLE_M * SCRAMBLE_M:
				var why_not := _blocked_along(dir, 2.5)
				if why_not == &"water":
					_detour_t = 0.0
				elif _detour_t > 0.0 or why_not == &"slope" or why_not == &"wall":
					dir = _fan(dir, dt)
			if ridden and comes == null:
				_look_n += 1
				_turns = dir.dot(fwd) < TURNS_COS
				if _passing or _turns or not spares_looks or _look_n % LOOKS_EVERY == 0 or dir.dot(_looked) < LOOKED_COS:
					_looked = dir
					dir = _past(pos, dir)
			var err := wrapf(atan2(dir.x, dir.z) - heading, -PI, PI)
			var g := &"trot"
			if collect:
				g = &"walk"
				sprint_t = 0.0
			elif sprint and not blown:
				sprint_t += dt
				if winded and not _asked and gait == &"canter" and stamina > 0.0:
					spurred = true
				g = &"gallop" if spurred or not winded and sprint_t >= MountData.rf("gallop_after_s", 1.2) else &"canter"
			else:
				sprint_t = 0.0
			want = MountData.gait_speed(g) * gear_speed * rider_speed * breed_speed * keep_speed
			if gathers and ridden and comes == null and absf(err) > BEND_FROM:
				# The tighter the bend asked of her, the more she gathers herself: at full speed her circle is wider than a road's bends,
				# and at the trot wider than a lane.
				want = lerpf(want, minf(want, BEND_PACE), smoothstep(BEND_FROM, BEND_FULL, absf(err)))
				bending = true
				_about = absf(err) > ABOUT_FROM and speed > BEND_PACE or _about and absf(err) > ABOUT_DONE
				if _about:
					want = minf(want, MountData.gait_speed(&"walk"))
			elif absf(err) > 1.3:
				_about = false
				want = minf(want, MountData.gait_speed(&"trot"))     # a hard turn is taken gathered, not flat out
			if ridden and comes == null and folk_pace < want:
				want = folk_pace
				bending = true
			if ridden and comes == null and sees_walls and want > WALL_PACE and speed > WALL_PACE and absf(err) < BEND_FROM:
				if not spares_looks or _turns or is_finite(_clear) or _look_n % LOOKS_EVERY == 1 or fwd.dot(_looked_on) < LOOKED_COS:
					_looked_on = fwd
					_clear = _clear_ahead(pos, fwd)
				var clear := _clear
				if clear < want:
					want = clear
					bending = true
			want_rate = clampf(err * 2.5, -max_turn, max_turn) * (1.0 - 0.8 * smoothstep(2.0, 4.0, speed) if _about else 1.0)
			if comes != null:
				want = minf(comes.speed, MountData.gait_speed(&"trot")) if blown or absf(err) > 1.3 else comes.speed
				if is_finite(comes.rate):
					want_rate = clampf(comes.rate, -max_turn, max_turn)
	else:
		sprint_t = 0.0
		reining = rein_in and ridden
	if _shy_t > 0.0:
		_shy_t = maxf(0.0, _shy_t - dt)
		want_rate = clampf(want_rate + _shy_yaw * _shy_t / FLINCH_S, -max_turn, max_turn)
	# The ground and water where she is.
	var gy := terrain.ground_y(pos.x, pos.z)
	var wy := terrain.water_y(Vector3(pos.x, gy, pos.z))
	water_depth = maxf(0.0, wy - gy) if is_finite(wy) else 0.0
	on_road = terrain.on_road(pos.x, pos.z)
	if comes == null:
		pace = move_toward(pace, gear_speed * rider_speed * breed_speed * (MountData.rf("road_bonus", 1.15) if on_road else 1.0), dt * 0.4)
	else:
		pace = 1.0
	if want > 0.0 and on_road and comes == null:
		want *= MountData.rf("road_bonus", 1.15)
	if want > 0.0 and comes == null:
		want *= ground_pace
	if afloat():
		want = clampf(want, -MountData.rf("rein_back", 0.8), MountData.rf("swim_speed", 1.4))
	elif water_depth > MountData.rf("wade_m", 0.35):
		want = clampf(want, -MountData.rf("wade_speed", 1.6), MountData.rf("wade_speed", 1.6))
	# What lies ahead in the direction of travel: refuse it, or climb it slower.
	var s := 1.0 if (want > 0.01 or (absf(want) <= 0.01 and speed >= 0.0)) else -1.0
	if absf(want) > 0.01 or absf(speed) > 0.05:
		var why := _blocked_along(fwd * s, 1.0)
		if why != &"":
			refusal = why
			refusals[why] = int(refusals.get(why, 0)) + 1
			refused.emit(why)
			if why in [&"slope", &"wall"] and _wet_at.distance_squared_to(Vector2(pos.x, pos.z)) < SCRAMBLE_M * SCRAMBLE_M and terrain.swims(pos) != &"deep":
				_bank_t = 1.5                 # a steep bank of the open country's river
			want = 0.0
			if signf(speed) == s:
				speed = 0.0                 # she balks at the edge
		else:
			var grade := _last_grade
			if grade > 0.0:
				want *= 1.0 - 0.45 * clampf(grade / tan(deg_to_rad(MountData.rf("max_climb_deg", 36.0))), 0.0, 1.0)
	# Speed with momentum.
	if want > speed:
		speed = minf(want, speed + MountData.rf("accel", 2.6) * dt)
	else:
		var dec := MountData.rf("brake", 5.5) if reining else comes.brake if comes != null else (ABOUT_BRAKE if _about else BEND_BRAKE) if bending else MountData.rf("coast", 2.4)
		speed = maxf(want, speed - dec * dt)
	# Weighty turning: the turn rate itself eases toward what is asked, inside what this speed allows.
	var ta := MountData.rf("turn_accel", 4.0) * dt
	yaw_rate = clampf(move_toward(yaw_rate, want_rate, ta), -max_turn, max_turn)
	heading = wrapf(heading + yaw_rate * dt, -PI, PI)
	fwd = forward()
	travel = travel.lerp(fwd, 1.0 - exp(-MountData.rf("slide", 5.0) * dt))
	travel.y = 0.0
	travel = travel.normalized() if travel.length_squared() > 1e-6 else fwd
	var np := pos + travel * speed * dt
	np = _carried(np, dt)
	if not terrain.inside(np.x, np.z):
		np = pos
		speed = 0.0
	var ny := foot_y(np.x, np.z)
	var y := pos.y
	# With the slope she is on, then eased onto what is left of the way: eased alone she ran into a hill to her hocks at speed.
	if hill:
		y += tan(clampf(_pitch, -0.7, 0.7)) * speed * travel.dot(fwd) * dt
	y = ny if absf(ny - y) > 1.5 else lerpf(y, ny, 1.0 - exp(-16.0 * dt))
	global_position = Vector3(np.x, y, np.z)
	_settled = absf(speed) < 0.001 and absf(y - ny) < 0.002 and absf(yaw_rate) < 0.001
	if not bending:
		_about = false
	_asked = sprint
	if not sprint:
		spurred = false
	gait = MountData.band_of(speed / maxf(pace, 0.1), gait)
	_stamina(dt)
	idle_t = idle_t + dt if (absf(speed) < 0.05 and mode == &"idle") else 0.0
	_apply_visual(dt)


## Out of her depth: she swims.
func afloat() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = afloat_q40()
	ValleyLife.QE("horse_body.afloat", _qt)
	return _qr


func afloat_q40() -> bool:
	return water_depth > MountData.rf("deep_m", 1.1)


## Where her hooves are at (x, z): on the ground, or under her as she swims.
func foot_y(x: float, z: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = foot_y_q40(x, z)
	ValleyLife.QE("horse_body.foot_y", _qt)
	return _qr


func foot_y_q40(x: float, z: float) -> float:
	var g := terrain.ground_y(x, z)
	var w := terrain.water_y(Vector3(x, g, z))
	return maxf(g, w - MountData.rf("swim_draft_m", 1.15)) if is_finite(w) else g


## `np` with what the running water adds to her step: all of it where she swims, less the shallower she stands. It lays her
## against a bank, never up on one.
func _carried(np: Vector3, dt: float) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _carried_q40(np, dt)
	ValleyLife.QE("horse_body._carried", _qt)
	return _qr


func _carried_q40(np: Vector3, dt: float) -> Vector3:
	var lo := MountData.rf("wade_m", 0.35)
	if water_depth <= lo:
		return np
	var fl := terrain.current(np) * clampf((water_depth - lo) / (MountData.rf("deep_m", 1.1) - lo), 0.0, 1.0)
	if fl.length_squared() < 0.0001:
		return np
	var to := np + fl * dt
	var ahead := to + fl.normalized() * BODY_HALF
	if foot_y(ahead.x, ahead.z) > foot_y(np.x, np.z) + 0.6 or _wall_along(np, fl.normalized(), 0.0):
		return np
	return to


## The way to the nearest ground she can stand on, if she is out of her depth; ZERO: she is not.
func _ashore() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _ashore_q40()
	ValleyLife.QE("horse_body._ashore", _qt)
	return _qr


func _ashore_q40() -> Vector3:
	var p := global_position
	var g := terrain.ground_y(p.x, p.z)
	var w := terrain.water_y(Vector3(p.x, g, p.z))
	if not is_finite(w) or w - g <= MountData.rf("deep_m", 1.1):
		return Vector3.ZERO
	for r in range(2, 26, 2):
		for k in 16:
			var d := Vector3(sin(TAU * float(k) / 16.0), 0.0, cos(TAU * float(k) / 16.0))
			var q := p + d * float(r)
			var qg := terrain.ground_y(q.x, q.z)
			var qw := terrain.water_y(Vector3(q.x, qg, q.z))
			if terrain.inside(q.x, q.z) and qg < w + MountData.rf("max_drop_m", 1.1) and (not is_finite(qw) or qw - qg < 0.1):
				return d
	return forward()


## The most she goes with somebody on foot `along` m before her middle and `side` m off her line (INF: he is not in her way).
static func pace_for(along: float, side: float, half: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = pace_for_q40(along, side, half)
	ValleyLife.QE("horse_body.pace_for", _qt)
	return _qr


static func pace_for_q40(along: float, side: float, half: float) -> float:
	if along <= 0.0 or absf(side) >= half:
		return INF
	var low := FOLK_WALK if absf(side) < 0.8 else FOLK_PACE
	return sqrt(low * low + 2.0 * FOLK_BRAKE * maxf(0.0, along - FOLK_NEAR))


func _stamina(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_stamina_q40(dt)
	ValleyLife.QE("horse_body._stamina", _qt)


func _stamina_q40(dt: float) -> void:
	var g := MountData.gait(gait)
	var drain := float(g.get("drain", 0.0))
	if afloat() and mode == &"ridden":
		drain = MountData.rf("swim_drain", 4.0)
	if drain > 0.0:
		drain *= gear_drain * rider_drain * keep_drain * air_drain
		if breed_drain != 1.0 or laden > 0.0:
			drain *= breed_drain * (1.0 + HorseStock.rule("bags", "laden_drain", 0.25) * laden)
	stamina = clampf(stamina - drain * dt, 0.0, MountData.rf("stamina_max", 100.0))
	if stamina <= MountData.rf("winded_at", 30.0):
		winded = true
	elif winded and stamina >= MountData.rf("fresh_at", 50.0):
		winded = false
	if stamina <= 0.0:
		blown = true
		spurred = false
	elif blown and stamina >= MountData.rf("blown_until", 35.0):
		blown = false


## The rise per metre of the ground ahead along `d` (unit, flat), measured between two points by the chest.
func _grade(d: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _grade_q40(d)
	ValleyLife.QE("horse_body._grade", _qt)
	return _qr


func _grade_q40(d: Vector3) -> float:
	var p := global_position
	var a := p + d * (BODY_HALF * 0.5 + PROBE_NEAR)
	var b := p + d * (BODY_HALF * 0.5 + PROBE_FAR)
	return (terrain.ground_y(b.x, b.z) - terrain.ground_y(a.x, a.z)) / (PROBE_FAR - PROBE_NEAR)


## Why she would not go along `d` (unit, flat) from here: &"slope", &"drop", &"water", &"edge", &"wall" or &"".
## In water, and until she is SCRAMBLE_M clear of it (a ledge under the bank is as good a trap), she scrambles: a ledge no higher than she steps down (`max_drop_m`) lets her up again, and
## water no deeper than where she stands is no reason to stay. Without it the river was a trap: in over a bank of up to 1.1 m,
## out only up a slope of 36 degrees (QA audit 4, (-58, 20)).
func _blocked_along(d: Vector3, reach: float, from_p := Vector3.INF) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = _blocked_along_q40(d, reach, from_p)
	ValleyLife.QE("horse_body._blocked_along", _qt)
	return _qr


func _blocked_along_q40(d: Vector3, reach: float, from_p := Vector3.INF) -> StringName:
	var p := from_p if from_p.is_finite() else global_position
	var a := p + d * (BODY_HALF * 0.5 + PROBE_NEAR)
	var b := p + d * (BODY_HALF * 0.5 + PROBE_FAR * maxf(reach, 1.0))
	if not terrain.inside(b.x, b.z):
		return &"edge"
	var g0 := terrain.ground_y(p.x, p.z)
	var ga := terrain.ground_y(a.x, a.z)
	var gb := terrain.ground_y(b.x, b.z)
	# Water she cannot stand in: she swims it if she is swimming already, or if her rider asks it of her and it is such a river.
	var bed := gb
	var wy0 := terrain.water_y(Vector3(p.x, g0, p.z))
	var swims := is_finite(wy0) and wy0 - g0 > MountData.rf("deep_m", 1.1)
	if not swims and mode == &"ridden":
		# The ground lies in cells of half a metre, and between her chest and a stride on there is room for one: a single deep cell
		# there took her in, and once afloat nobody asked her about the flood any more (119, -747 on seed 11). Asked where there is water.
		var near_water := is_finite(wy0)
		for n in 3:
			var q := Vector3(b.x, gb, b.z) if n == 0 else Vector3(a.x, ga, a.z)
			if n == 2:
				if not near_water or not water_between:
					break
				q = (a + b) * 0.5
				q.y = terrain.ground_y(q.x, q.z)
			var wq := terrain.water_y(q)
			near_water = near_water or is_finite(wq)
			if is_finite(wq) and wq - q.y > MountData.rf("deep_m", 1.1):
				balked = terrain.swims(q)
				swims = balked == &""
				if balked in [&"wide", &"flood"] or n == 2 and not swims:
					return &"water"           # (a hole just before her too: once in it she would be swimming)
				break
	if swims:
		g0 = foot_y(p.x, p.z)
		ga = foot_y(a.x, a.z)
		gb = foot_y(b.x, b.z)
	var near := BODY_HALF * 0.5 + PROBE_NEAR
	var limit := tan(deg_to_rad(MountData.rf("max_climb_deg", 36.0)))
	# Here to the chest, and the chest to a stride beyond it: either rise refuses, either fall too deep refuses.
	var far := BODY_HALF * 0.5 + PROBE_FAR * maxf(reach, 1.0) - near
	_last_grade = (gb - ga) / far
	_last_front = ga
	var in_water := scramble and (is_finite(wy0) and wy0 - g0 > 0.1 or terrain.dug(p.x, p.z))      # lane DG: a pit somebody dug is as good a trap
	if in_water:
		_wet_at = Vector2(p.x, p.z)
	else:
		in_water = scramble and _wet_at.distance_squared_to(Vector2(p.x, p.z)) < SCRAMBLE_M * SCRAMBLE_M
	if _last_grade > limit or (ga - g0) / near > limit:
		if not in_water or ga - g0 > MountData.rf("max_drop_m", 1.1):      # only the ledge before her: a wall beyond it stops her there
			return &"slope"
	var drop := MountData.rf("max_drop_m", 1.1) + (MountData.rf("plunge_m", 0.7) if swims else 0.0)      # the water takes her fall
	if ga - gb > drop or g0 - ga > drop:
		return &"drop"
	var wy := terrain.water_y(Vector3(b.x, gb, b.z))
	if not swims and is_finite(wy) and wy - bed > MountData.rf("deep_m", 1.1) and not (in_water and is_finite(wy0) and wy - gb <= wy0 - g0 + 0.02):
		return &"water"
	return &"wall" if _wall_along(p, d, maxf(0.0, ga - g0) if in_water else 0.0) else &""      # over the bank she climbs


## A wall before her chest from `p` along `d`, looked for `up` higher than on the level.
func _wall_along(p: Vector3, d: Vector3, up: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _wall_along_q40(p, d, up)
	ValleyLife.QE("horse_body._wall_along", _qt)
	return _qr


func _wall_along_q40(p: Vector3, d: Vector3, up: float) -> bool:
	return is_finite(_wall_at(p, d, up, BODY_HALF + 0.6))


## How far along `d` a wall stands, looking `reach` metres (INF: none). She looks along the ground, and the ground itself is none (what
## of it she cannot climb is &"slope"): it climbs in steps of half a metre, and looked at level a hill was a wall to brake and turn
## aside for, and a steep one she can climb a wall to stand before.
func _wall_at(p: Vector3, d: Vector3, up: float, reach: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _wall_at_q40(p, d, up, reach)
	ValleyLife.QE("horse_body._wall_at", _qt)
	return _qr


func _wall_at_q40(p: Vector3, d: Vector3, up: float, reach: float) -> float:
	if not is_inside_tree():
		return INF
	var space := get_world_3d().direct_space_state
	if space == null:
		return INF
	var from := p + Vector3(0.0, WALL_RAY_Y + up, 0.0)
	var to := from + d * reach
	if along_ground:
		var there := terrain.ground_y(to.x, to.z) + WALL_RAY_Y
		to.y = maxf(from.y, there) if up > 0.0 else there      # (over a bank she looks from its top)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, exclude))
	if hit.is_empty() or (hit["normal"] as Vector3).y >= 0.6:
		return INF
	var at := hit["position"] as Vector3
	if along_ground and maxf(terrain.ground_y(at.x + d.x * 0.3, at.z + d.z * 0.3), terrain.ground_y(at.x, at.z)) > at.y - 0.15:
		return INF
	return Vector2(at.x - from.x, at.z - from.z).length()


## The way she takes when `dir` is asked of her and something no wider than herself stands in it: past it, on the side she began, and
## so far to the side that all of her clears it. (She stood before a post for as long as the key was held.) What is wider is a wall: she
## keeps to his line, and stops at it. No way is a gap narrower than she is. With a lance down or a blow in hand she goes where he steers.
func _past(p: Vector3, dir: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _past_q40(p, dir)
	ValleyLife.QE("horse_body._past", _qt)
	return _qr


func _past_q40(p: Vector3, dir: Vector3) -> Vector3:
	var near := BODY_HALF + 0.6
	var reach := near + maxf(speed, 0.0) * PAST_S
	var across := Vector3(dir.z, 0.0, -dir.x)
	var at := _wall_at(p, dir, 0.0, reach)
	if _passing:
		at = minf(at, minf(_wall_at(p + across * HALF_WIDE, dir, 0.0, reach), _wall_at(p - across * HALF_WIDE, dir, 0.0, reach)))
	_passing = is_finite(at)
	if not _passing:
		return dir
	var s: SaddleFight = rider.saddle if rider != null and is_instance_valid(rider) else null
	if s != null and (s.lance_down > 0.05 or s.hands_busy()):
		return dir
	for side: float in [_past_side, -_past_side]:
		var free := true
		for off: float in [PAST_M - HALF_WIDE, PAST_M, PAST_M + HALF_WIDE]:
			if is_finite(_wall_at(p + across * side * off, dir, 0.0, at + 1.0)):
				free = false
				break
		if free:
			var c := dir.rotated(Vector3.UP, side * clampf(atan2(PAST_M, maxf(at - BODY_HALF, 0.1)), 0.15, 0.8))
			if at > near or _blocked_along(c, 1.0) == &"":
				_past_side = side
				return c
	return dir


## The most she goes with a wall before her: she sees it and gathers herself, instead of stopping dead at it from the gallop.
func _clear_ahead(p: Vector3, fwd: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _clear_ahead_q40(p, fwd)
	ValleyLife.QE("horse_body._clear_ahead", _qt)
	return _qr


func _clear_ahead_q40(p: Vector3, fwd: Vector3) -> float:
	var stop := BODY_HALF + 0.6
	var ahead := speed * float(LOOKS_EVERY - 1) / 60.0            # (as far as she comes before the next look)
	var at := _wall_at(p, fwd, 0.0, stop + ahead + speed * speed / (2.0 * WALL_BRAKE))
	return INF if not is_finite(at) else sqrt(WALL_PACE * WALL_PACE + 2.0 * WALL_BRAKE * maxf(0.0, at - stop))


# ------------------------------------------------------------------ drawing

func _apply_frame(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_apply_frame_q40(dt)
	ValleyLife.QE("horse_body._apply_frame", _qt)


func _apply_frame_q40(dt: float) -> void:
	var gd := MountData.gait(gait)
	var was := _phase
	# Along the ground, which on a slope is more than on the map: or her hooves slide there.
	var over := absf(speed) / maxf(cos(_pitch), 0.6)
	var stride := MountData.stride_of(gait, over)
	_phase += over * dt / stride
	if rig != null:
		rig.stretch = stride / maxf(float(gd.get("stride_m", 1.5)), 0.1)
	var fr := String(gd.get("frame", "stand"))
	if fr == "stand":
		_set_frame("graze" if _idle_clip == "graze" else "stand")
	else:
		_set_frame(fr + ("_a" if fposmod(_phase, 1.0) < 0.5 else "_b"))
	_beats(was, _phase)                  # mount-b: after the swap, so a hoof lands on the frame it is drawn in


func _apply_visual(dt := 0.0) -> void:
	var _qt := ValleyLife.QB()
	_apply_visual_q40(dt)
	ValleyLife.QE("horse_body._apply_visual", _qt)


func _apply_visual_q40(dt := 0.0) -> void:
	var p := global_position if is_inside_tree() else position
	if terrain != null:
		var f := p + forward() * BODY_HALF
		var r := p - forward() * BODY_HALF
		var want_pitch := atan2(foot_y(f.x, f.z) - foot_y(r.x, r.z), BODY_HALF * 2.0)
		_pitch = want_pitch if dt <= 0.0 else lerpf(_pitch, want_pitch, 1.0 - exp(-10.0 * dt))
	var b := Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -_pitch)
	if is_inside_tree():
		global_basis = b
	else:
		basis = b
	_apply_frame(dt)


func _set_frame(f: String) -> void:
	var _qt := ValleyLife.QB()
	_set_frame_q40(f)
	ValleyLife.QE("horse_body._set_frame", _qt)


func _set_frame_q40(f: String) -> void:
	_frame = f


## Where in her stride she is, in words: "stand", "graze", or a gait's first or second half ("walk_a", "run_b").
func frame() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = frame_q40()
	ValleyLife.QE("horse_body.frame", _qt)
	return _qr


func frame_q40() -> String:
	return _frame


func draw_meshes() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = draw_meshes_q40()
	ValleyLife.QE("horse_body.draw_meshes", _qt)
	return _qr


func draw_meshes_q40() -> int:
	return 1 if (rig != null and rig.skin != null and rig.skin.visible and visible) else 0


## Moves her body: the gait on its beats, or what a horse does with her time when nothing is asked of her.
func animate(dt: float) -> void:
	var _qt := ValleyLife.QB()
	animate_q40(dt)
	ValleyLife.QE("horse_body.animate", _qt)


func animate_q40(dt: float) -> void:
	if rig == null:
		return
	if not visuals and rider == null:
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if rider == null and cam != null and cam.global_position.distance_squared_to(global_position) > FAR_M * FAR_M:
		return
	if visuals and _dressed != (mode != &"stabled"):
		_dressed = mode != &"stabled"
		rig.dress(species, tack if _dressed else [])
	if rider != _had_rider:
		_had_rider = rider
		if rider != null:
			befriend(rider)
			rig.jolt(Vector3(-11.0, 5.0, -30.0))     # he swings up from her left: she gives, and steadies
		else:
			rig.let_go()
			_met = 0.0
			rig.jolt(Vector3(5.0, 3.0, -16.0))
		_idle_left = 2.5
	rig.speed = speed
	rig.turn_rate = yaw_rate
	var spent := clampf(1.0 - stamina / maxf(1.0, MountData.rf("fresh_at", 50.0)), 0.0, 1.0)
	rig.droop = spent * (1.0 if gait in [&"halt", &"walk"] else 0.4 if gait != &"gallop" else 0.0)      # out of wind she carries her head low
	rig.ears_back = 1.0 if _shy_t > 0.0 else 0.55 if gait == &"gallop" else (0.8 if refusal != &"" else spent * 0.4)
	rig.rein = Vector3(-0.12 if speed < -0.05 else 0.0, yaw_rate * 0.28, 0.0)
	var moving := CLIP_OF.has(gait) and speed > 0.0
	_turning = not moving and (absf(yaw_rate) > 0.12 or absf(speed) > 0.1)
	if moving:
		rig.play(String(CLIP_OF[gait]), 0.3, _phase)
		rig.set_phase(_phase)
		_idle_clip = "stand"
		_idle_left = 3.0
	elif _turning:
		rig.play("walk", 0.25)
	else:
		_idle(dt, cam)
	rig.advance(dt, moving)
	if rider != null and is_instance_valid(rider) and mode == &"ridden":
		_place_rider()
		_meet_rider(dt)


## Standing: she looks about, rests a hind leg, crops the grass when she is loose, shakes herself, and puts her nose
## out to somebody she knows who stands by her head.
func _idle(dt: float, cam: Camera3D) -> void:
	var _qt := ValleyLife.QB()
	_idle_q40(dt, cam)
	ValleyLife.QE("horse_body._idle", _qt)


func _idle_q40(dt: float, cam: Camera3D) -> void:
	rig.look_at_point = Vector3.INF
	var near := 1e9
	if cam != null and rider == null:
		var who := _friend if _friend != null and is_instance_valid(_friend) else null
		if who != null:
			near = who.global_position.distance_to(global_position + forward() * 1.5)
			if near < 7.0 and _idle_clip != "graze":
				rig.look_at_point = who.global_position + Vector3(0.0, 1.35, 0.0)
	_idle_left -= dt
	if _idle_left <= 0.0:
		_idle_n += 1
		var r := CreaturePainter.hash01(owner_slot + 7, _idle_n, 517)
		var next := "stand"
		_idle_left = 4.0 + r * 4.0
		if rider != null:
			next = "shake" if r > 0.82 else ("paw" if r < 0.12 else "stand")
		elif near < 1.5 and _idle_clip != "nuzzle":
			next = "nuzzle"
		elif mode == &"idle" and idle_t > 6.0 and near > 2.5 and r < 0.5:
			next = "graze"
			_idle_left = 7.0 + r * 10.0
		elif uneasy and near < 14.0 and r > 0.55:
			next = "paw"
		elif r > 0.9:
			next = "shake"
		elif r > 0.6:
			next = "rest"
			_idle_left = 9.0
		_idle_clip = next
		if next in ["shake", "paw", "nuzzle"]:
			rig.play(next, 0.2, -1.0, true)
			return
	if _idle_clip in ["shake", "paw", "nuzzle", "neigh"]:
		if not rig.done():
			return
		_idle_clip = "stand"
	rig.play(_idle_clip, 0.9 if _idle_clip in ["graze", "rest"] or rig.clip() in ["graze", "rest"] else 0.4)
	_set_frame("graze" if _idle_clip == "graze" else "stand")


## Something she does once, in time with her voice: "neigh", "shake". Only while she stands.
func express(what: String) -> void:
	var _qt := ValleyLife.QB()
	express_q40(what)
	ValleyLife.QE("horse_body.express", _qt)


func express_q40(what: String) -> void:
	if rig == null or absf(speed) > 0.1 or not rig.motion.clips.has(what):
		return
	_idle_clip = what
	_idle_left = 4.0
	rig.play(what, 0.15, -1.0, true)


const FLINCH_S := 0.45
var _shy_t := 0.0                    # she is shying from a blow for this long yet ...
var _shy_yaw := 0.0                  # ... that way (rad/s)


## A lance went home: the shock takes the way off her, her head comes up and her quarters under her.
func checked(left: float) -> void:
	var _qt := ValleyLife.QB()
	checked_q40(left)
	ValleyLife.QE("horse_body.checked", _qt)


func checked_q40(left: float) -> void:
	speed *= left
	sprint_t = 0.0
	if rig != null:
		rig.jolt(Vector3(-20.0, 0.0, 9.0))


## A blow on her rider or on her: she sinks away from it, swings off a little from the side it came from, and loses a
## stride. `push`: the way the blow went (world).
func struck(push: Vector3, hard: bool) -> void:
	var _qt := ValleyLife.QB()
	struck_q40(push, hard)
	ValleyLife.QE("horse_body.struck", _qt)


func struck_q40(push: Vector3, hard: bool) -> void:
	var local := Basis(Vector3.UP, heading).inverse() * Vector3(push.x, 0.0, push.z)
	var way := signf(local.x) if absf(local.x) > 0.05 else (1.0 if owner_slot % 2 == 0 else -1.0)
	_shy_t = FLINCH_S
	_shy_yaw = way * (0.75 if hard else 0.4)
	speed *= 0.72 if hard else 0.88
	if rig != null:
		rig.jolt(Vector3(-22.0 if hard else -12.0, way * (16.0 if hard else 8.0), -way * (70.0 if hard else 38.0)))
	flinched.emit(hard)


## Cloud WE: she shies at the sky (thunder, the air humming before a bolt): ears back, a short swerve to `way` (-1, 1), a
## little way lost, no jolt that could cost a rider his seat.
func shy(way: float) -> void:
	var _qt := ValleyLife.QB()
	shy_q40(way)
	ValleyLife.QE("horse_body.shy", _qt)


func shy_q40(way: float) -> void:
	_shy_t = FLINCH_S
	_shy_yaw = signf(way) * 0.3
	speed *= 0.92
	_settled = false


## Whoever rode her last, or owns her: she watches for him.
func befriend(a: Node3D) -> void:
	var _qt := ValleyLife.QB()
	befriend_q40(a)
	ValleyLife.QE("horse_body.befriend", _qt)


func befriend_q40(a: Node3D) -> void:
	_friend = a


## The irons come to the rider's feet and the reins to his hands, whatever the length of his legs.
func _meet_rider(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_meet_rider_q40(dt)
	ValleyLife.QE("horse_body._meet_rider", _qt)


func _meet_rider_q40(dt: float) -> void:
	if rider.rig == null:
		return
	_met = minf(1.0, _met + dt / 0.35)           # as he swings up they come to him, not in one frame
	var inv := rig.global_transform.affine_inverse()
	for sd: String in ["l", "r"]:
		var f: Variant = rider.rig.bones.get(StringName("foot_" + sd))
		if f is Node3D:
			rig.pull("stirrup_" + sd, inv * ((f as Node3D).global_transform * _ball_of(sd)), STIRRUP_REACH)
			# The leather runs from the saddle's bar over the outside of his knee and down his calf to the iron's eye, so it is seen.
			var shin: Variant = rider.rig.bones.get(StringName("lower_leg_" + sd))
			if shin is Node3D:
				var calf := inv * (shin as Node3D).global_position.lerp((f as Node3D).global_position, 0.1)
				calf.x += CALF * S * (1.0 if sd == "l" else -1.0)
				rig.pull("leather_" + sd, calf, STIRRUP_REACH)
		var h: Variant = rider.rig.bones.get(StringName("hand_" + sd))
		if h is Node3D:
			var grip := rider.rig.sockets.get(StringName("weapon_" + sd)) as Node3D
			rig.pull("rein_" + sd, inv * (grip.global_position if grip != null else (h as Node3D).global_transform * (FIST * S)), REIN_REACH)
	rig.meet(smoothstep(0.0, 1.0, _met))


## The ball of the rider's foot on its sole, from his foot bone (metres). The sole is as far under the ankle as his own
## rest pose stands the ankle above the ground, so it is right for every height and for children.
func _ball_of(sd: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _ball_of_q40(sd)
	ValleyLife.QE("horse_body._ball_of", _qt)
	return _qr


func _ball_of_q40(sd: String) -> Vector3:
	var ankle := 0.0
	for b: StringName in [&"hips", StringName("upper_leg_" + sd), StringName("lower_leg_" + sd), StringName("foot_" + sd)]:
		ankle += (rider.rig.rest.get(b, Vector3.ZERO) as Vector3).y
	var ph: Dictionary = rider.rig.desc.get("physique", {}) as Dictionary
	var k: Vector3 = ph.get("foot", Vector3.ONE)
	var local := Vector3(0.12 * k.x * (1.0 if sd == "l" else -1.0) * S, -ankle, BALL * k.z * S)
	# The sole is straight under the ankle as she stands, not down the foot's own axis: a foot the seat rolls (sole
	# toward her flank) would otherwise put the iron beside the boot, not under it. Forward stays the foot's own.
	var f: Variant = rider.rig.bones.get(StringName("foot_" + sd))
	if not (f is Node3D) or rig == null:
		return local
	var b := (f as Node3D).global_transform.basis
	var sc := b.get_scale().y
	var down := -rig.global_transform.basis.y.normalized()
	var fwd := b * Vector3(0.0, 0.0, 1.0)
	fwd = (fwd - down * fwd.dot(down)).normalized()
	var side := b * Vector3(1.0, 0.0, 0.0)
	side = (side - down * side.dot(down) - fwd * side.dot(fwd)).normalized()
	return b.inverse() * ((down * ankle + fwd * local.z + side * local.x) * sc)


# ------------------------------------------------------------------ mount-b: footfalls, a solid body

## Emits `footfall` for every beat of the current gait the stride phase crossed between `was` and `now`.
func _beats(was: float, now: float) -> void:
	var _qt := ValleyLife.QB()
	_beats_q40(was, now)
	ValleyLife.QE("horse_body._beats", _qt)


func _beats_q40(was: float, now: float) -> void:
	if now <= was:
		return
	var pat: Variant = BEATS.get(gait)
	if not (pat is Array):
		return
	var b0 := floori(was)
	for cyc in range(b0, floori(now) + 1):
		for i in (pat as Array).size():
			var at := float(cyc) + float((pat as Array)[i])
			if at > was and at <= now:
				footfalls += 1
				footfall.emit(i, gait)


## The stride phase (frame pairs travelled); its fraction picks the `_a` / `_b` frame.
func stride_phase() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = stride_phase_q40()
	ValleyLife.QE("horse_body.stride_phase", _qt)
	return _qr


func stride_phase_q40() -> float:
	return _phase


## Her body blocks walkers only while she stands: not ridden, not walking or called, and never switched on around
## someone already inside her (no shove, no trap: she waits until they have stepped clear).
func _update_solid(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_update_solid_q40(dt)
	ValleyLife.QE("horse_body._update_solid", _qt)


func _update_solid_q40(dt: float) -> void:
	var want := rider == null and (mode == &"idle" or mode == &"stabled") and absf(speed) < 0.05 and is_inside_tree()
	if not want:
		_solid_wait = SOLID_RECHECK_S
		if solid:
			_set_solid(false)
		return
	if solid:
		return
	_solid_wait -= dt
	if _solid_wait > 0.0:
		return
	_solid_wait = SOLID_RECHECK_S
	_ensure_solid_body()
	if not _someone_inside():
		_set_solid(true)


func _ensure_solid_body() -> void:
	var _qt := ValleyLife.QB()
	_ensure_solid_body_q40()
	ValleyLife.QE("horse_body._ensure_solid_body", _qt)


func _ensure_solid_body_q40() -> void:
	if _solid_body != null:
		return
	_solid_body = StaticBody3D.new()
	_solid_body.name = "SolidBody"
	_solid_body.collision_layer = 0
	_solid_body.collision_mask = 0
	for box: AABB in [SOLID_BODY, SOLID_HEAD]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = box.size
		cs.shape = sh
		cs.position = box.get_center()
		_solid_body.add_child(cs)
	add_child(_solid_body)


func _set_solid(on: bool) -> void:
	var _qt := ValleyLife.QB()
	_set_solid_q40(on)
	ValleyLife.QE("horse_body._set_solid", _qt)


func _set_solid_q40(on: bool) -> void:
	solid = on
	if _solid_body != null:
		_solid_body.collision_layer = RigActor.ACTOR_LAYER if on else 0


## Whether an actor's body (a walker on ACTOR_LAYER) overlaps where her solid boxes would be.
func _someone_inside() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _someone_inside_q40()
	ValleyLife.QE("horse_body._someone_inside", _qt)
	return _qr


func _someone_inside_q40() -> bool:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space == null:
		return false
	for box: AABB in [SOLID_BODY, SOLID_HEAD]:
		var sh := BoxShape3D.new()
		sh.size = box.size + Vector3(0.04, 0.0, 0.04)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = sh
		q.collision_mask = RigActor.ACTOR_LAYER
		q.transform = global_transform * Transform3D(Basis.IDENTITY, box.get_center())
		if _solid_body != null:
			q.exclude = [_solid_body.get_rid()]
		for hit: Dictionary in space.intersect_shape(q, 4):
			if hit.get("collider") is CharacterBody3D:
				return true
	return false


# ------------------------------------------------------------------ the rider

## RigActor._move hands the carried body here instead of walking it (the RigActor.carrier hook).
func carry(actor: RigActor, _dt: float) -> void:
	var _qt := ValleyLife.QB()
	carry_q40(actor, _dt)
	ValleyLife.QE("horse_body.carry", _qt)


func carry_q40(actor: RigActor, _dt: float) -> void:
	if actor == rider:
		_place_rider()


## The rider's pose is the animator's ride layer (combat-anim round two: RigAnimator._ride_pose, fed by
## _place_rider: her gait, stride and turn). Kept as the RigActor hook; nothing to add on top.
func rider_pose(_pose: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	rider_pose_q40(_pose)
	ValleyLife.QE("horse_body.rider_pose", _qt)


func rider_pose_q40(_pose: Dictionary) -> void:
	pass


func _place_rider() -> void:
	var _qt := ValleyLife.QB()
	_place_rider_q40()
	ValleyLife.QE("horse_body._place_rider", _qt)


func _place_rider_q40() -> void:
	if rider == null or not is_instance_valid(rider) or not rider.is_inside_tree():
		return
	# Where the rider's hips rest above his feet, from the rig's rest pose (not the posed hips: the rise of the
	# posting trot, the forward seat and the climb into the saddle are the animator's, and must not be undone).
	var hips: Variant = rider.rig.bones.get(&"hips") if rider.rig != null else null
	if hips is Node3D and rider.rig.rest.has(&"hips"):
		var par := (hips as Node3D).get_parent() as Node3D
		var h := (par.global_transform * (rider.rig.rest[&"hips"] as Vector3)).y - rider.global_position.y
		if h > 0.1 and h < 1.2:
			_hip_h = h
	var seat := seat_world()                 # her back carries the seat: it rises and pitches with the gait
	rider.global_transform = Transform3D(Basis(Vector3.UP, heading), seat - Vector3(0.0, _hip_h, 0.0))
	rider.velocity = velocity()
	rider.face_yaw = heading
	if rider.anim != null:
		# What the rider's seat follows (RigAnimator ride inputs): her gait, her stride and her turn.
		rider.anim.ride_gait = &"walk" if gait == &"back" else gait
		rider.anim.ride_phase = fposmod(_phase, 1.0)
		rider.anim.ride_turn = yaw_rate if absf(speed) > 0.3 else 0.0
