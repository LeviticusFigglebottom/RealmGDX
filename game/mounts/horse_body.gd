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
static var all_under := true         # tests: false = as it was, the ground under her middle alone
const FOLK_PACE := 3.9               # m/s, a short trot: past people on foot, whatever her rider asks ...
const FOLK_WALK := 1.7               # ... and a walk behind those who are right before her: she never stands still for them
const FOLK_BRAKE := 5.0              # ... and she takes that long a way to come down to it, m/s per second
const FOLK_NEAR := 3.0               # m before them she is down to it
static var gathers := true           # tests: false = as it was, she slows for a bend only past 74 degrees
static var water_between := true     # tests: false = as it was, one cell before her never asked about
static var scramble := true          # tests: false = as it was, no way out of a river over its bank
const ANKLE := 0.08                 # m his ankle is over his sole
const STRAP := Vector3(0.265, -0.13, 0.11)      # m from the seat: the bar the strap hangs on
const BALL := 1.15                  # how far before his ankle the ball of the rider's foot is (voxels, his size 1)
const FIST := Vector3(0.0, -RigPhysique.FIST, 0.0)    # the middle of his fist from the hand bone, where his hand has no socket
const STIRRUP_REACH := 13.0          # voxels the irons and reins may be drawn from where they hang
const REIN_REACH := 9.0
const CALF := 2.4                    # voxels from the middle of his shin to where the leather lies on it
const BACK_AT := Vector3(0.0, 25.3, -5.5)          # ... and her back behind the saddle, where the foot of a board comes
const CROUP_NEAR := Vector3(0.0, 26.3, -8.8)     # ... and where that of a small rider does: she is highest there
const CROUP_AT := Vector3(0.0, 25.8, -11.2)      # voxels, on her hind part: the top of her croup, where the hem of a cloak lies
const SEAT_FALLBACK := 0.36          # m from the rider's origin to his seated hips, until it is measured
## mount-b: when in the stride (phase 0..1, one `_a`/`_b` frame pair) each hoof lands. Beat 0 is on the swap to the
## `_a` frame. Walk: four even beats; trot: two diagonal pairs, one on each frame; canter: three beats close
## together, then the moment of suspension; gallop: four beats in a quick roll, then suspension.
const BEATS := {&"walk": [0.0, 0.25, 0.5, 0.75], &"trot": [0.0, 0.5], &"canter": [0.0, 0.14, 0.28],
	&"gallop": [0.0, 0.1, 0.21, 0.31]}
const BEATS_BY_IDX: Array = [[], [0.0, 0.25, 0.5, 0.75], [0.0, 0.5], [0.0, 0.14, 0.28], [0.0, 0.1, 0.21, 0.31]]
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
var led := Vector3.ZERO              # he wants to get off and there is no room beside her: the few steps she takes that way by herself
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
var gait := &"halt":
	set(v):
		gait = v
		_gait_i = int(MountData._gait_idx.get(v, 0))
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
var _solid_shapes: Array[CollisionShape3D] = []
var _solid_wait := 0.0
var _frame := ""
var _phase := 0.0
var _seat := Vector3(0.5, 28.0, -0.5) * S
var _hip_h := SEAT_FALLBACK
var _seat_calm := NAN               # m: the saddle's height over her feet without the bounce of her stride
var _friend: Node3D = null
var _met := {"l": 0.0, "r": 0.0, "rein": 0.0}      # 0 an iron hangs .. 1 it is at his foot; the reins and his hands
var let_off := Callable()           # ends his way into the saddle while a foot is on the ground (ValleyMounts.break_off)
var lets_off := false               # at his next step (in the middle of a frame his old pose would be seen at the new place)
var _weighs := false                 # she has felt his weight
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
var _clear_ray_ok := false         # true when _clear_ahead just cast a clear ray from pos along fwd this tick
var _clear_ray_dx := 0.0
var _clear_ray_dz := 0.0
var _clear_ray_from_y := 0.0
var _clear_ray_slope := 0.0
var _clear_ray_reach := 0.0
var along_ground := true            # test_horse_ride plants false: she looks level
var sees_walls := true              # test_horse_ride plants false: she looks no farther than her chest
var _detour_clear := 0.0
var _here_at := Vector2.INF        # where _ask_here asked last (INF: ask anew)
var _here_g := 0.0
var _here_w := -INF
var _in_step := false               # outside a step she asks anew each time
var _gait_i := 0
var _ray: PhysicsRayQueryParameters3D = null
var _ray_spares: Array[RID] = []
var _in_tree := false
var _cached_space: PhysicsDirectSpaceState3D = null
var _step_space: PhysicsDirectSpaceState3D = null
var _step_vf: VoxelTerrainField = null
var _last_dt := -1.0
var _last_slide := -1.0
var _k_slide := 0.0
var _k_y := 0.0
var _k_pitch := 0.0
var _last_ny_vf: VoxelTerrainField = null
var _last_ny_x := INF
var _last_ny_z := INF
var _last_ny_g := 0.0
var _last_road_vf: VoxelTerrainField = null
var _last_road_x := INF
var _last_road_z := INF
var _last_road_d := 0.0
var _last_road_on := false


func _init() -> void:
	add_to_group(&"horses")              # YardAnimals keeps the dogs out from under her
	process_physics_priority = 20        # after the actors (RigActor ticks at 0): the rider is placed last


func setup(p_id: String, p_terrain: HorseTerrain, p_visuals: bool) -> void:
	MountData.fresh()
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
	rig.long_tail = true
	rig.name = "Horse"
	rig.setup(species, tack, String(hd.get("coat", "")), absi(p_id.hash()) % 9973 + 1, visuals)
	add_child(rig)
	_seat = rig.point("seat")
	stamina = MountData.stamina_max
	_set_frame("stand")


func forward() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))


## Puts her at `p` (on the ground there) facing `yaw`, standing still.
func place(p: Vector3, yaw: float) -> void:
	MountData.fresh()
	heading = wrapf(yaw, -PI, PI)
	speed = 0.0
	yaw_rate = 0.0
	_gait_i = 0
	gait = &"halt"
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
	return global_transform * (rig.point("seat") if rig != null else _seat)


## How far (m) the stride of `clip` has her back over its own middle height at `phase`: for a horse that is drawn in a crowd, without bones
## to ask (data/creatures/horse.json, the clip's `osc` of the body's y).
static var _bobs := {}


static func back_bob(clip: String, phase_: float) -> float:
	if not _bobs.has(clip):
		var row: Array = []
		var c: Dictionary = (CreatureLibrary.spec_of("horse").get("clips", {}) as Dictionary).get(clip, {})
		for o: Dictionary in (c.get("osc", []) as Array):
			if String(o.get("bone", "")) == "body" and String(o.get("ch", "")) == "y":
				row = [float(o["amp"]) * S, float(o.get("k", 1.0)), float(o.get("at", 0.0))]
		_bobs[clip] = row
	var r: Array = _bobs[clip]
	return 0.0 if r.is_empty() else float(r[0]) * cos(TAU * (float(r[1]) * phase_ - float(r[2])))


func velocity() -> Vector3:
	return travel * speed


## What a rider's cloak lies on: her croup, her back and the cantle, in the world as she is posed now, each a capsule {a, b, r} (m).
## [bone, from, to (voxels: her left, up, forward), radius]: along the top of her trunk's rings (data/creatures/horse.json `torso`;
## its sides fall straight from there), and across the hind edge of the saddle (outfits/riding_tack.json `seat`).
const CLOTH_LIES: Array[Array] = [["hind", Vector3(0.0, 22.1, -5.5), Vector3(0.0, 21.9, -11.2), 3.9], ["body", Vector3(0.0, 21.7, -5.5), Vector3(0.0, 21.6, 1.0), 3.75],
	["body", Vector3(-1.3, 27.1, -4.4), Vector3(1.3, 27.1, -4.4), 1.4]]


func cloth_bodies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if rig == null or rig.motion == null:
		return out
	var m := rig.voxel_m()
	for i in CLOTH_LIES.size() if not tack.is_empty() else CLOTH_LIES.size() - 1:
		var c: Array = CLOTH_LIES[i]
		out.append({a = rig.on_bone(String(c[0]), c[1] as Vector3), b = rig.on_bone(String(c[0]), c[2] as Vector3), r = float(c[3]) * m})
	return out


# ------------------------------------------------------------------ ticking

func _enter_tree() -> void:
	_in_tree = true
	_cached_space = get_world_3d().direct_space_state if get_world_3d() != null else null
	TickSmooth.ask(self)


func _exit_tree() -> void:
	_in_tree = false
	_cached_space = null


func _physics_process(dt: float) -> void:
	if rider != null and is_instance_valid(rider) and rider.saddle != null and rider.fsm.hitstop > 0.0:
		_place_rider()                 # the blow's held frame holds them both
		return
	tick(dt)
	animate(dt)


func tick(dt: float) -> void:
	if dt <= 0.0:
		return
	var t0 := Time.get_ticks_usec()
	MountData.fresh()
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
				var stands := rider.anim != null and rider.anim.getting_on != null      # she stands while he gets on
				if led != Vector3.ZERO and not stands:
					var that_way := led
					led = Vector3.ZERO        # said anew at every step: nothing of it is left when he is down, thrown or rides on
					_step(that_way, false, true, dt, true)
				else:
					_step(Vector3.ZERO if rein_in or stands else rider.move_dir, rider.sprint and not stands, rider.want_crouch, dt, true, rider.ahead)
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
				_gait_i = 0
				gait = &"halt"
				if stamina < MountData.stamina_max or winded or blown or water_depth > MountData.deep_m:
					_stamina(dt)
				idle_t += dt
				if rig != null:
					rig.stretch = 1.0
				_frame = "graze" if _idle_clip == "graze" else "stand"
			else:
				_step(Vector3.ZERO, false, false, dt, false)
	if mode == &"ridden" and rider != null:
		_place_rider()
	if not (solid and rider == null and (mode == &"idle" or mode == &"stabled") and absf(speed) < 0.05):
		_update_solid(dt)
	elif _solid_body.global_transform != global_transform:
		_solid_body.global_transform = global_transform      # (it does not hang on her: a start turns her where she stands)
	tick_usec += Time.get_ticks_usec() - t0


func _rest(dt: float) -> void:
	speed = 0.0
	yaw_rate = 0.0
	_gait_i = 0
	gait = &"halt"
	_stamina(dt)
	_set_frame("stand")


## Sets her off toward `target`, on her own legs over the ground; to `caller` when he is given, wherever he goes meanwhile (HorseComes).
func call_to(target: Vector3, caller: Node3D = null) -> void:
	call_target = target
	comes = HorseComes.new(self, target, caller)
	call_t = 0.0
	_fan_t = 0.0
	_settled = false
	mode = &"called"


func _call_intent(dt: float) -> Vector3:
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
	_fan_t -= dt
	if _fan_t > 0.0 and _fan_dir != Vector3.ZERO:
		return _fan_dir
	_fan_t = 0.1
	_fan_dir = _fan(dir, dt)
	return _fan_dir


## Whether she could not stand at `p` turned `yaw`, or (unless it is her journey's end) not go on from there.
func refuses_at(p: Vector3, yaw: float, end := false) -> bool:
	var d := Vector3(sin(yaw), 0.0, cos(yaw))
	var f := p + d * BODY_HALF
	var r := p - d * BODY_HALF
	var gy := terrain.ground_y(p.x, p.z)
	var fy := terrain.ground_y(f.x, f.z)
	var ry := terrain.ground_y(r.x, r.z)
	if not end and _blocked_along(d, 1.0, Vector3(p.x, gy, p.z)) != &"":
		return true
	if not terrain.inside(f.x, f.z) or absf(fy - ry) > 2.0 * BODY_HALF * MountData.max_climb_tan:
		return true
	var wy := terrain.water_y(Vector3(p.x, gy, p.z))
	if is_finite(wy) and wy - gy > MountData.deep_m:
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
	var sh := sin(heading)
	var ch := cos(heading)
	var fwd := Vector3(sh, 0.0, ch)
	var dir := Vector3(dir_in.x, 0.0, dir_in.z)
	var want := 0.0
	var want_rate := 0.0
	var reining := false
	var bending := false
	if MountData._of != AiData.version:
		MountData._take()
	if dt != _last_dt or MountData.slide != _last_slide:
		_last_dt = dt
		_last_slide = MountData.slide
		_k_slide = 1.0 - exp(-MountData.slide * dt)
		_k_y = 1.0 - exp(-(20.0 if all_under else 16.0) * dt)
		_k_pitch = 1.0 - exp(-10.0 * dt)
	var v_abs := absf(speed)
	var max_turn_base: float
	if v_abs >= MountData._speed[4]:
		max_turn_base = MountData._turn[4]
	elif v_abs <= 0.0001:
		max_turn_base = MountData._turn[0]
	else:
		max_turn_base = MountData._turn[0]
		var prev_s := 0.0
		for ti in 5:
			var ts := MountData._speed[ti]
			var tt := MountData._turn[ti]
			if v_abs <= ts:
				max_turn_base = tt if ts <= prev_s + 0.0001 else lerpf(max_turn_base, tt, (v_abs - prev_s) / (ts - prev_s))
				break
			prev_s = ts
			max_turn_base = tt
	var max_turn := max_turn_base * gear_turn * breed_turn
	var pos := global_position
	_here_at = Vector2.INF
	_clear_ray_ok = false
	_in_step = true
	var inside_tree := _in_tree
	if inside_tree and _cached_space == null:
		_cached_space = get_world_3d().direct_space_state if get_world_3d() != null else null
	_step_space = _cached_space if inside_tree else null
	if terrain != null:
		terrain.prepare_step(pos.x, pos.z, 18.0)
		_step_vf = terrain._step_clear_vf
	else:
		_step_vf = null
	if _ray == null:
		_ray = PhysicsRayQueryParameters3D.new()      # (it sees back faces, as it must: the walls of houses are wound that way, RigWorld.add_collision)
		_ray.collision_mask = 1
	var ex_n := exclude.size()
	if ex_n != _ray_spares.size() or (ex_n > 0 and _ray_spares != exclude):
		_ray_spares = exclude.duplicate()
		_ray.exclude = _ray_spares
	var d_len_sq := dir.x * dir.x + dir.z * dir.z
	if d_len_sq > 0.01:
		if absf(d_len_sq - 1.0) > 1e-4:
			var inv_d := 1.0 / sqrt(d_len_sq)
			dir = Vector3(dir.x * inv_d, 0.0, dir.z * inv_d)
		_bank_t = maxf(0.0, _bank_t - dt)
		if ridden and (_bank_t > 0.0 or water_depth > MountData.deep_m) and (ahead or dir.x * sh + dir.z * ch > -0.7):
			dir = _around(dir, dt)           # coming out of the river she finds herself the place where the bank lets her up
		var along := dir.x * sh + dir.z * ch
		# Back, or the view turned round and forward pressed? The direction is the same; for forward she comes about (she
		# crept backwards at 0.8 m/s for as long as it was held).
		if ridden and along < -0.7 and not ahead:
			reining = true
			want = 0.0 if speed > 0.3 else -MountData.rein_back
			sprint_t = 0.0
		else:
			# In a brook under a bank she cannot climb she looks for the gap beside it herself, as near his way as there is one. (Deep
			# water she refuses, and he is told.)
			if scramble and ridden and not collect and _wet_at.x < 1e20:
				var wdx := pos.x - _wet_at.x
				var wdz := pos.z - _wet_at.y
				if wdx * wdx + wdz * wdz < SCRAMBLE_M * SCRAMBLE_M:
					var why_not := _blocked_along(dir, 2.5)
					if why_not == &"water":
						_detour_t = 0.0
					elif _detour_t > 0.0 or why_not == &"slope" or why_not == &"wall":
						dir = _fan(dir, dt)
			if ridden and comes == null:
				_look_n += 1
				_turns = along < TURNS_COS
				if _passing or _turns or not spares_looks or _look_n % LOOKS_EVERY == 0 or (dir.x * _looked.x + dir.z * _looked.z) < LOOKED_COS:
					_looked = dir
					dir = _past(pos, dir)
			var err := atan2(dir.x * ch - dir.z * sh, dir.x * sh + dir.z * ch)
			var gi := 2 # trot
			if collect:
				gi = 1 # walk
				sprint_t = 0.0
			elif sprint and not blown:
				sprint_t += dt
				if winded and not _asked and gait == &"canter" and stamina > 0.0:
					spurred = true
				gi = 4 if (spurred or (not winded and sprint_t >= MountData.gallop_after_s)) else 3
			else:
				sprint_t = 0.0
			want = MountData._speed[gi] * gear_speed * rider_speed * breed_speed * keep_speed
			if gathers and ridden and comes == null and absf(err) > BEND_FROM:
				# The tighter the bend asked of her, the more she gathers herself: at full speed her circle is wider than a road's bends,
				# and at the trot wider than a lane.
				want = lerpf(want, minf(want, BEND_PACE), smoothstep(BEND_FROM, BEND_FULL, absf(err)))
				bending = true
				_about = absf(err) > ABOUT_FROM and speed > BEND_PACE or _about and absf(err) > ABOUT_DONE
				if _about:
					want = minf(want, MountData._speed[1])
			elif absf(err) > 1.3:
				_about = false
				want = minf(want, MountData._speed[2])     # a hard turn is taken gathered, not flat out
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
				want = minf(comes.speed, MountData._speed[2]) if blown or absf(err) > 1.3 else comes.speed
				if is_finite(comes.rate):
					want_rate = clampf(comes.rate, -max_turn, max_turn)
	else:
		sprint_t = 0.0
		reining = rein_in and ridden
	if _shy_t > 0.0:
		_shy_t = maxf(0.0, _shy_t - dt)
		want_rate = clampf(want_rate + _shy_yaw * _shy_t / FLINCH_S, -max_turn, max_turn)
	# The ground and water where she is.
	if _step_vf != null:
		_here_at = Vector2(pos.x, pos.z)
		if _step_vf == _last_ny_vf and pos.x == _last_ny_x and pos.z == _last_ny_z:
			_here_g = _last_ny_g
		else:
			_here_g = _step_vf.surface_at(pos.x, pos.z)
		_here_w = -INF
		water_depth = 0.0
		var r_hit := false
		if _step_vf == _last_road_vf:
			var r_mar := absf(_last_road_d) - 1.0
			if r_mar > 0.0:
				var rdx := pos.x - _last_road_x
				var rdz := pos.z - _last_road_z
				if rdx * rdx + rdz * rdz < r_mar * r_mar:
					on_road = _last_road_on
					r_hit = true
		if not r_hit:
			var rd_val := _step_vf.road_edge_at(pos.x, pos.z)
			_last_road_vf = _step_vf
			_last_road_x = pos.x
			_last_road_z = pos.z
			_last_road_d = rd_val
			_last_road_on = rd_val <= 0.0
			on_road = _last_road_on
	else:
		_ask_here(pos)
		var gy := _here_g
		var wy := _here_w
		water_depth = maxf(0.0, wy - gy) if is_finite(wy) else 0.0
		on_road = terrain.on_road(pos.x, pos.z)
	if comes == null:
		pace = move_toward(pace, gear_speed * rider_speed * breed_speed * (MountData.road_bonus if on_road else 1.0), dt * 0.4)
	else:
		pace = 1.0
	if want > 0.0 and on_road and comes == null:
		want *= MountData.road_bonus
	if want > 0.0 and comes == null:
		want *= ground_pace
	if water_depth > MountData.deep_m:
		want = clampf(want, -MountData.rein_back, MountData.swim_speed)
	elif water_depth > MountData.wade_m:
		want = clampf(want, -MountData.wade_speed, MountData.wade_speed)
	# What lies ahead in the direction of travel: refuse it, or climb it slower.
	var s := 1.0 if (want > 0.01 or (absf(want) <= 0.01 and speed >= 0.0)) else -1.0
	if absf(want) > 0.01 or absf(speed) > 0.05:
		var why := _blocked_along(fwd * s, 1.0)
		if why != &"":
			refusal = why
			refusals[why] = int(refusals.get(why, 0)) + 1
			refused.emit(why)
			if why in [&"slope", &"wall"] and _wet_at.x < 1e20:
				var wdx2 := pos.x - _wet_at.x
				var wdz2 := pos.z - _wet_at.y
				if wdx2 * wdx2 + wdz2 * wdz2 < SCRAMBLE_M * SCRAMBLE_M and terrain.swims(pos) != &"deep":
					_bank_t = 1.5                 # a steep bank of the open country's river
			want = 0.0
			if signf(speed) == s:
				speed = 0.0                 # she balks at the edge
		else:
			var grade := _last_grade
			if grade > 0.0:
				want *= 1.0 - 0.45 * clampf(grade / MountData.max_climb_tan, 0.0, 1.0)
	# Speed with momentum.
	if want > speed:
		speed = minf(want, speed + MountData.accel * dt)
	else:
		var dec := MountData.brake if reining else comes.brake if comes != null else (ABOUT_BRAKE if _about else BEND_BRAKE) if bending else MountData.coast
		speed = maxf(want, speed - dec * dt)
	# Weighty turning: the turn rate itself eases toward what is asked, inside what this speed allows.
	var ta := MountData.turn_accel * dt
	yaw_rate = clampf(move_toward(yaw_rate, want_rate, ta), -max_turn, max_turn)
	heading = wrapf(heading + yaw_rate * dt, -PI, PI)
	sh = sin(heading)
	ch = cos(heading)
	fwd = Vector3(sh, 0.0, ch)
	var tx := travel.x + (sh - travel.x) * _k_slide
	var tz := travel.z + (ch - travel.z) * _k_slide
	var t_sq := tx * tx + tz * tz
	if t_sq > 1e-6:
		var inv_t := 1.0 / sqrt(t_sq)
		tx *= inv_t
		tz *= inv_t
		travel = Vector3(tx, 0.0, tz)
	else:
		tx = sh
		tz = ch
		travel = fwd
	var step_d := speed * dt
	var np := Vector3(pos.x + tx * step_d, pos.y, pos.z + tz * step_d)
	if water_depth > MountData.wade_m:
		np = _carried(np, dt)
	var ny: float
	if _step_vf != null:
		ny = _step_vf.surface_at(np.x, np.z)
		_last_ny_vf = _step_vf
		_last_ny_x = np.x
		_last_ny_z = np.z
		_last_ny_g = ny
	else:
		if not terrain.inside(np.x, np.z):
			np = pos
			speed = 0.0
		ny = terrain.foot_y(np.x, np.z, MountData.swim_draft_m)
		_last_ny_vf = null
	var y := pos.y
	var by := _eased_y if absf(_eased_y - pos.y) < 1.0 and all_under else pos.y
	# With the slope she is on, then eased onto what is left of the way: eased alone she ran into a hill to her hocks at speed.
	if hill:
		var climbs := tan(clampf(_pitch, -0.7, 0.7)) * step_d * (tx * sh + tz * ch)
		y += climbs
		by += climbs
	_lie = _stands_at(np.x, np.z, sh, ch, ny)
	ny = _lie.x
	# (eased twice: once, she and he on her were set off in a single tick at every ledge)
	by = ny if absf(ny - y) > 1.5 or not all_under else lerpf(by, ny, _k_y)
	y = by if absf(ny - y) > 1.5 else lerpf(y, by, _k_y)
	_eased_y = by
	var new_pos := Vector3(np.x, y, np.z)
	_settled = absf(speed) < 0.001 and absf(y - ny) < 0.002 and absf(yaw_rate) < 0.001
	if not bending:
		_about = false
	_asked = sprint
	if not sprint:
		spurred = false
	var v_g := absf(speed / maxf(pace, 0.1))
	var next_gi := 0
	for k in range(1, 5):
		var fm := MountData._from[k]
		if v_g >= (fm - 0.25 if _gait_i >= k else fm):
			next_gi = k
	if next_gi != _gait_i:
		gait = MountData.GAITS[next_gi]
	_stamina(dt)
	idle_t = idle_t + dt if (absf(speed) < 0.05 and mode == &"idle") else 0.0
	_apply_visual_step(dt, inside_tree, new_pos, sh, ch)
	_in_step = false
	_step_space = null
	_step_vf = null
	if terrain != null:
		terrain.finish_step()


var _lie := Vector2.ZERO
var _eased_y := INF


## HorseTerrain.stance, for her: (height, pitch) of the ground all along under her at (x, z); `mid`: under her middle.
func _stands_at(x: float, z: float, sh: float, ch: float, mid: float) -> Vector2:
	var sum := 0.0
	var turn := 0.0
	var long := 0.0
	var draft := MountData.swim_draft_m
	var half := HorseTerrain.under(BODY_HALF, speed) if all_under else BODY_HALF
	for i in HorseTerrain.UNDER:
		if i * 2 == HorseTerrain.UNDER - 1:
			sum += mid
			continue
		if not all_under and i > 0 and i < HorseTerrain.UNDER - 1:      # (as it was: her two ends told her pitch)
			continue
		var s := half * (2.0 * float(i) / float(HorseTerrain.UNDER - 1) - 1.0)
		var g := _step_vf.surface_at(x + sh * s, z + ch * s) if _step_vf != null else terrain.foot_y(x + sh * s, z + ch * s, draft)
		if all_under:
			var most := maxf(HorseTerrain.UNDER_MOST, absf(s) * HorseTerrain.UNDER_STEEP)
			g = clampf(g, mid - most, mid + most)
		sum += g
		turn += g * s
		long += s * s
	return Vector2(sum / float(HorseTerrain.UNDER) if all_under else mid, atan(turn / long))


## The ground and the water where she stands, asked once a step: her stance, the way before her and the ways round all begin there.
func _ask_here(p: Vector3) -> void:
	if p.x != _here_at.x or p.z != _here_at.y:
		_here_at = Vector2(p.x, p.z)
		_here_g = terrain.ground_y(p.x, p.z)
		_here_w = terrain.water_y_xyz(p.x, _here_g, p.z)


## Out of her depth: she swims.
func afloat() -> bool:
	return water_depth > MountData.deep_m


## Where her hooves are at (x, z): on the ground, or under her as she swims.
func foot_y(x: float, z: float) -> float:
	return terrain.foot_y(x, z, MountData.swim_draft_m)


## `np` with what the running water adds to her step: all of it where she swims, less the shallower she stands. It lays her
## against a bank, never up on one.
func _carried(np: Vector3, dt: float) -> Vector3:
	var lo := MountData.wade_m
	if water_depth <= lo:
		return np
	var fl := terrain.current(np) * clampf((water_depth - lo) / (MountData.deep_m - lo), 0.0, 1.0)
	if fl.length_squared() < 0.0001:
		return np
	var to := np + fl * dt
	var ahead := to + fl.normalized() * BODY_HALF
	if foot_y(ahead.x, ahead.z) > foot_y(np.x, np.z) + 0.6 or _wall_along(np, fl.normalized(), 0.0):
		return np
	return to


## The way to the nearest ground she can stand on, if she is out of her depth; ZERO: she is not.
func _ashore() -> Vector3:
	var p := global_position
	var g := terrain.ground_y(p.x, p.z)
	var w := terrain.water_y(Vector3(p.x, g, p.z))
	if not is_finite(w) or w - g <= MountData.deep_m:
		return Vector3.ZERO
	for r in range(2, 26, 2):
		for k in 16:
			var d := Vector3(sin(TAU * float(k) / 16.0), 0.0, cos(TAU * float(k) / 16.0))
			var q := p + d * float(r)
			var qg := terrain.ground_y(q.x, q.z)
			var qw := terrain.water_y(Vector3(q.x, qg, q.z))
			if terrain.inside(q.x, q.z) and qg < w + MountData.max_drop_m and (not is_finite(qw) or qw - qg < 0.1):
				return d
	return forward()


## The most she goes with somebody on foot `along` m before her middle and `side` m off her line (INF: he is not in her way).
static func pace_for(along: float, side: float, half: float) -> float:
	if along <= 0.0 or absf(side) >= half:
		return INF
	var low := FOLK_WALK if absf(side) < 0.8 else FOLK_PACE
	return sqrt(low * low + 2.0 * FOLK_BRAKE * maxf(0.0, along - FOLK_NEAR))


func _stamina(dt: float) -> void:
	var drain := MountData.swim_drain if (water_depth > MountData.deep_m and mode == &"ridden") else MountData._drain[_gait_i]
	if drain > 0.0:
		drain *= gear_drain * rider_drain * keep_drain * air_drain
		if breed_drain != 1.0 or laden > 0.0:
			drain *= breed_drain * (1.0 + HorseStock.rule("bags", "laden_drain", 0.25) * laden)
	stamina = clampf(stamina - drain * dt, 0.0, MountData.stamina_max)
	if stamina <= MountData.winded_at:
		winded = true
	elif winded and stamina >= MountData.fresh_at:
		winded = false
	if stamina <= 0.0:
		blown = true
		spurred = false
	elif blown and stamina >= MountData.blown_until:
		blown = false


## The rise per metre of the ground ahead along `d` (unit, flat), measured between two points by the chest.
func _grade(d: Vector3) -> float:
	var p := global_position
	var a := p + d * (BODY_HALF * 0.5 + PROBE_NEAR)
	var b := p + d * (BODY_HALF * 0.5 + PROBE_FAR)
	return (terrain.ground_y(b.x, b.z) - terrain.ground_y(a.x, a.z)) / (PROBE_FAR - PROBE_NEAR)


## Why she would not go along `d` (unit, flat) from here: &"slope", &"drop", &"water", &"edge", &"wall" or &"".
## In water, and until she is SCRAMBLE_M clear of it (a ledge under the bank is as good a trap), she scrambles: a ledge no higher than she steps down (`max_drop_m`) lets her up again, and
## water no deeper than where she stands is no reason to stay. Without it the river was a trap: in over a bank of up to 1.1 m,
## out only up a slope of 36 degrees (QA audit 4, (-58, 20)).
func _blocked_along(d: Vector3, reach: float, from_p := Vector3.INF) -> StringName:
	var p := from_p if from_p.is_finite() else global_position
	var near := BODY_HALF * 0.5 + PROBE_NEAR
	var far_d := BODY_HALF * 0.5 + PROBE_FAR * maxf(reach, 1.0)
	var ax := p.x + d.x * near
	var az := p.z + d.z * near
	var bx := p.x + d.x * far_d
	var bz := p.z + d.z * far_d
	if _step_vf != null and not from_p.is_finite() and far_d <= 18.0:
		var g0_f := _here_g
		var ga_f := _step_vf.surface_at(ax, az)
		var gb_f := _step_vf.surface_at(bx, bz)
		_last_grade = (gb_f - ga_f) / (far_d - near)
		_last_front = ga_f
		var in_w := false
		if scramble and _wet_at.x < 1e20:
			var wdx_f := p.x - _wet_at.x
			var wdz_f := p.z - _wet_at.y
			in_w = wdx_f * wdx_f + wdz_f * wdz_f < SCRAMBLE_M * SCRAMBLE_M
		if _last_grade > MountData.max_climb_tan or (ga_f - g0_f) / near > MountData.max_climb_tan:
			if not in_w or ga_f - g0_f > MountData.max_drop_m:
				return &"slope"
		if ga_f - gb_f > MountData.max_drop_m or g0_f - ga_f > MountData.max_drop_m:
			return &"drop"
		var up_f := maxf(0.0, ga_f - g0_f) if in_w else 0.0
		var w_reach := BODY_HALF + 0.6
		if _clear_ray_ok and up_f == 0.0 and w_reach <= _clear_ray_reach and absf(d.x - _clear_ray_dx) < 1e-4 and absf(d.z - _clear_ray_dz) < 1e-4:
			var wy_here := _step_vf.surface_at(p.x + d.x * w_reach, p.z + d.z * w_reach) + WALL_RAY_Y
			if absf((_clear_ray_from_y + _clear_ray_slope * w_reach) - wy_here) < 0.02:
				return &""
		return &"wall" if is_finite(_wall_at(p, d, up_f, w_reach)) else &""
	if not terrain.inside(bx, bz):
		return &"edge"
	# Rock on the way to there. Whom it stands at already may go wherever the way ends free of it.
	# (The short way above is Belorgard's own ground, which has no such rock.)
	var by := terrain.rock(bx, bz)
	if not by and not terrain.rock(p.x, p.z):
		for k in 4:
			var t := 0.35 + 0.18 * float(k)
			by = by or terrain.rock(lerpf(p.x, bx, t), lerpf(p.z, bz, t))
	if by:
		return &"wall"
	if not _in_step:
		_here_at = Vector2.INF
	_ask_here(p)
	var g0 := _here_g
	var ga := terrain.ground_y(ax, az)
	var gb := terrain.ground_y(bx, bz)
	# Water she cannot stand in: she swims it if she is swimming already, or if her rider asks it of her and it is such a river.
	var bed := gb
	var wy0 := _here_w
	var wb := NAN                        # the water at `b`, once it is asked
	var swims := is_finite(wy0) and wy0 - g0 > MountData.deep_m
	if not swims and mode == &"ridden":
		# The ground lies in cells of half a metre, and between her chest and a stride on there is room for one: a single deep cell
		# there took her in, and once afloat nobody asked her about the flood any more (119, -747 on seed 11). Asked where there is water.
		var near_water := is_finite(wy0)
		for n in 3:
			var qx: float
			var qy: float
			var qz: float
			if n == 0:
				qx = bx
				qy = gb
				qz = bz
			elif n == 1:
				qx = ax
				qy = ga
				qz = az
			else:
				if not near_water or not water_between:
					break
				qx = (ax + bx) * 0.5
				qz = (az + bz) * 0.5
				qy = terrain.ground_y(qx, qz)
			var wq := terrain.water_y_xyz(qx, qy, qz)
			if n == 0:
				wb = wq
			near_water = near_water or is_finite(wq)
			if is_finite(wq) and wq - qy > MountData.deep_m:
				balked = terrain.swims(Vector3(qx, qy, qz))
				swims = balked == &""
				if balked in [&"wide", &"flood"] or n == 2 and not swims:
					return &"water"           # (a hole just before her too: once in it she would be swimming)
				break
	if swims:
		g0 = foot_y(p.x, p.z)
		ga = foot_y(ax, az)
		gb = foot_y(bx, bz)
	var limit := MountData.max_climb_tan
	# Here to the chest, and the chest to a stride beyond it: either rise refuses, either fall too deep refuses.
	_last_grade = (gb - ga) / (far_d - near)
	_last_front = ga
	var in_water := scramble and ((is_finite(wy0) and wy0 - g0 > 0.1) or terrain.dug(p.x, p.z))      # lane DG: a pit somebody dug is as good a trap
	if in_water:
		_wet_at = Vector2(p.x, p.z)
	elif scramble and _wet_at.x < 1e20:
		var wdx := p.x - _wet_at.x
		var wdz := p.z - _wet_at.y
		in_water = wdx * wdx + wdz * wdz < SCRAMBLE_M * SCRAMBLE_M
	if _last_grade > limit or (ga - g0) / near > limit:
		if not in_water or ga - g0 > MountData.max_drop_m:      # only the ledge before her: a wall beyond it stops her there
			return &"slope"
	var drop := MountData.max_drop_m + (MountData.plunge_m if swims else 0.0)      # the water takes her fall
	if ga - gb > drop or g0 - ga > drop:
		return &"drop"
	var wy := -INF if swims else wb if not is_nan(wb) else terrain.water_y_xyz(bx, gb, bz)
	if not swims and is_finite(wy) and wy - bed > MountData.deep_m and not (in_water and is_finite(wy0) and wy - gb <= wy0 - g0 + 0.02):
		return &"water"
	return &"wall" if is_finite(_wall_at(p, d, maxf(0.0, ga - g0) if in_water else 0.0, BODY_HALF + 0.6)) else &""      # over the bank she climbs


## A wall before her chest from `p` along `d`, looked for `up` higher than on the level.
func _wall_along(p: Vector3, d: Vector3, up: float) -> bool:
	return is_finite(_wall_at(p, d, up, BODY_HALF + 0.6))


## How far along `d` a wall stands, looking `reach` metres (INF: none). She looks along the ground, and the ground itself is none (what
## of it she cannot climb is &"slope"): it climbs in steps of half a metre, and looked at level a hill was a wall to brake and turn
## aside for, and a steep one she can climb a wall to stand before.
func _wall_at(p: Vector3, d: Vector3, up: float, reach: float) -> float:
	var space := _step_space
	if space == null:
		if not is_inside_tree():
			return INF
		space = get_world_3d().direct_space_state
		if space == null:
			return INF
	var from := Vector3(p.x, p.y + WALL_RAY_Y + up, p.z)
	var tx := from.x + d.x * reach
	var tz := from.z + d.z * reach
	var ty := from.y + d.y * reach
	if along_ground:
		var there := (_step_vf.surface_at(tx, tz) if (_step_vf != null and reach <= 18.0) else terrain.ground_y(tx, tz)) + WALL_RAY_Y
		ty = maxf(from.y, there) if up > 0.0 else there      # (over a bank she looks from its top)
	if not _in_step:
		if _ray == null:
			_ray = PhysicsRayQueryParameters3D.new()
			_ray.collision_mask = 1
		if not (exclude.is_empty() and _ray_spares.is_empty()) and _ray_spares != exclude:
			_ray_spares = exclude.duplicate()
			_ray.exclude = _ray_spares
	_ray.from = from
	_ray.to = Vector3(tx, ty, tz)
	var hit := space.intersect_ray(_ray)
	if hit.is_empty() or (hit["normal"] as Vector3).y >= 0.6:
		return INF
	var at := hit["position"] as Vector3
	if along_ground and maxf(terrain.ground_y(at.x + d.x * 0.3, at.z + d.z * 0.3), terrain.ground_y(at.x, at.z)) > at.y - 0.15:
		return INF
	var hdx := at.x - from.x
	var hdz := at.z - from.z
	return sqrt(hdx * hdx + hdz * hdz)


## The way she takes when `dir` is asked of her and something no wider than herself stands in it: past it, on the side she began, and
## so far to the side that all of her clears it. (She stood before a post for as long as the key was held.) What is wider is a wall: she
## keeps to his line, and stops at it. No way is a gap narrower than she is. With a lance down or a blow in hand she goes where he steers.
func _past(p: Vector3, dir: Vector3) -> Vector3:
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
	var stop := BODY_HALF + 0.6
	var ahead := speed * float(LOOKS_EVERY - 1) / 60.0            # (as far as she comes before the next look)
	var reach := stop + ahead + speed * speed / (2.0 * WALL_BRAKE)
	var at := _wall_at(p, fwd, 0.0, reach)
	if not is_finite(at) and _ray != null and reach > 0.1:
		_clear_ray_ok = true
		_clear_ray_dx = fwd.x
		_clear_ray_dz = fwd.z
		_clear_ray_from_y = _ray.from.y
		_clear_ray_slope = (_ray.to.y - _ray.from.y) / reach
		_clear_ray_reach = reach
	else:
		_clear_ray_ok = false
	return INF if not is_finite(at) else sqrt(WALL_PACE * WALL_PACE + 2.0 * WALL_BRAKE * maxf(0.0, at - stop))


# ------------------------------------------------------------------ drawing

func _apply_frame(dt: float) -> void:
	var was := _phase
	# Along the ground, which on a slope is more than on the map: or her hooves slide there.
	var over := absf(speed) / maxf(cos(_pitch), 0.6)
	var gi := _gait_i
	var base_stride := MountData._stride_m[gi]
	var at := MountData._stride_at[gi]
	var stride := base_stride * (pow(clampf(over / at, 0.4, 3.0), 0.85) if at > 0.0 else 1.0)
	_phase += over * dt / stride
	if rig != null:
		var st := stride / base_stride
		if absf(rig.stretch - st) > 0.0005:
			rig.stretch = st
	if gi == 0:
		_frame = "graze" if _idle_clip == "graze" else "stand"
	else:
		_frame = MountData._frames_a[gi] if (_phase - floorf(_phase)) < 0.5 else MountData._frames_b[gi]
	_beats(was, _phase)                  # mount-b: after the swap, so a hoof lands on the frame it is drawn in


func _apply_visual_step(dt: float, inside: bool, p: Vector3, sh: float, ch: float) -> void:
	_pitch = _lie.y if dt <= 0.0 else lerpf(_pitch, _lie.y, _k_pitch)
	var sp := sin(_pitch)
	var cp := cos(_pitch)
	var b := Basis(Vector3(ch, 0.0, -sh), Vector3(-sh * sp, cp, -ch * sp), Vector3(sh * cp, sp, ch * cp))
	if inside:
		global_transform = Transform3D(b, p)
	else:
		transform = Transform3D(b, p)
	_apply_frame(dt)


func _apply_visual(dt := 0.0) -> void:
	var inside := is_inside_tree()
	var p := global_position if inside else position
	if terrain != null:
		var fx := sin(heading) * BODY_HALF
		var fz := cos(heading) * BODY_HALF
		var draft := MountData.swim_draft_m
		var want_pitch := atan2(terrain.foot_y(p.x + fx, p.z + fz, draft) - terrain.foot_y(p.x - fx, p.z - fz, draft), BODY_HALF * 2.0)
		_pitch = want_pitch if dt <= 0.0 else lerpf(_pitch, want_pitch, 1.0 - exp(-10.0 * dt))
	var b := Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -_pitch)
	if inside:
		global_basis = b
	else:
		basis = b
	_apply_frame(dt)


func _set_frame(f: String) -> void:
	_frame = f


## Where in her stride she is, in words: "stand", "graze", or a gait's first or second half ("walk_a", "run_b").
func frame() -> String:
	return _frame


func draw_meshes() -> int:
	return 1 if (rig != null and rig.skin != null and rig.skin.visible and visible) else 0


## Moves her body: the gait on its beats, or what a horse does with her time when nothing is asked of her.
func animate(dt: float) -> void:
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
			_weighs = false
		else:
			rig.let_go()
			_met = {"l": 0.0, "r": 0.0, "rein": 0.0}
			rig.jolt(Vector3(5.0, 3.0, -16.0))
		_idle_left = 2.5
	if rider != null and not _weighs and (rider.anim == null or rider.anim.mount_u() >= GettingOn.OFF_FLOOR):
		_weighs = true
		var from_right := rider.anim != null and rider.anim.getting_on != null and rider.anim.getting_on.near < 0.0
		rig.jolt(Vector3(-11.0, -5.0 if from_right else 5.0, 30.0 if from_right else -30.0))     # he swings up: she gives to his side, and steadies
	rig.speed = speed
	rig.turn_rate = yaw_rate
	var spent := clampf(1.0 - stamina / maxf(1.0, MountData.fresh_at), 0.0, 1.0)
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
	if rider == null:
		_irons_hang()
	rig.advance(dt, moving)
	var sat := rig.point("seat").y
	_seat_calm = sat if is_nan(_seat_calm) or rider == null else lerpf(_seat_calm, sat, 1.0 - exp(-1.5 * dt))
	if rider != null and is_instance_valid(rider) and mode == &"ridden":
		_place_rider()
		_meet_rider(dt)


## Standing: she looks about, rests a hind leg, crops the grass when she is loose, shakes herself, and puts her nose
## out to somebody she knows who stands by her head.
func _idle(dt: float, cam: Camera3D) -> void:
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
	if _idle_clip in ["shake", "paw", "nuzzle", "neigh", "hurt"]:
		if not rig.done():
			return
		_idle_clip = "stand"
	rig.play(_idle_clip, 0.9 if _idle_clip in ["graze", "rest"] or rig.clip() in ["graze", "rest"] else 0.4)
	_set_frame("graze" if _idle_clip == "graze" else "stand")


## Something she does once, in time with her voice: "neigh", "shake". Only while she stands.
func express(what: String) -> void:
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
	speed *= left
	sprint_t = 0.0
	if rig != null:
		rig.jolt(Vector3(-20.0, 0.0, 9.0))


## A blow on her rider or on her: she sinks away from it, swings off a little from the side it came from, and loses a
## stride. `push`: the way the blow went (world).
func struck(push: Vector3, hard: bool) -> void:
	var local := Basis(Vector3.UP, heading).inverse() * Vector3(push.x, 0.0, push.z)
	var way := signf(local.x) if absf(local.x) > 0.05 else (1.0 if owner_slot % 2 == 0 else -1.0)
	_shy_t = FLINCH_S
	_shy_yaw = way * (0.75 if hard else 0.4)
	speed *= 0.72 if hard else 0.88
	if rig != null:
		rig.jolt(Vector3(-22.0 if hard else -12.0, way * (16.0 if hard else 8.0), -way * (70.0 if hard else 38.0)))
	express("hurt")                    # standing; on the move the jolt and the lost stride are all of it
	flinched.emit(hard)


## Cloud WE: she shies at the sky (thunder, the air humming before a bolt): ears back, a short swerve to `way` (-1, 1), a
## little way lost, no jolt that could cost a rider his seat.
func shy(way: float) -> void:
	_shy_t = FLINCH_S
	_shy_yaw = signf(way) * 0.3
	speed *= 0.92
	_settled = false


## Whoever rode her last, or owns her: she watches for him.
func befriend(a: Node3D) -> void:
	_friend = a


## Where the iron's tread hangs with nobody in it (m, her drawn frame): the strap is as long as a rider's leg asks for (RigAnimator.IRON).
func iron_hangs(sd: String) -> Vector3:
	var out := 1.0 if sd == "l" else -1.0
	return rig.point("seat") + Vector3(RigAnimator.IRON.x * out, RigAnimator.IRON.y - ANKLE, RigAnimator.IRON.z + BALL * S)


## ... and the middle of its strap.
func _strap_hangs(sd: String) -> Vector3:
	var out := 1.0 if sd == "l" else -1.0
	return iron_hangs(sd).lerp(rig.point("seat") + Vector3(STRAP.x * out, STRAP.y, STRAP.z), 0.5) + Vector3(0.0, 0.08, 0.0)


func _irons_hang() -> void:
	for sd: String in ["l", "r"]:
		rig.pull("stirrup_" + sd, iron_hangs(sd), STIRRUP_REACH)
		rig.pull("leather_" + sd, _strap_hangs(sd), STIRRUP_REACH)


## The irons come to the rider's feet and the reins to his hands, whatever the length of his legs.
func _meet_rider(dt: float) -> void:
	if rider.rig == null:
		return
	# They come to him, not in one frame, and none before he is there: an iron when his foot is by it, the reins when he sits.
	var inv := rig.global_transform.affine_inverse()
	var gets_on := rider.anim != null and rider.anim.mount_active()
	if not gets_on:
		_met["rein"] = minf(1.0, float(_met["rein"]) + dt / 0.35)
	for sd: String in ["l", "r"]:
		var f: Variant = rider.rig.bones.get(StringName("foot_" + sd))
		if f is Node3D:
			var ball := inv * ((f as Node3D).global_transform * _ball_of(sd))
			if not gets_on or float(_met[sd]) > 0.0 or ball.distance_to(rig.point("stirrup_" + sd)) < 0.16:
				_met[sd] = minf(1.0, float(_met[sd]) + dt / 0.2)
			var comes := smoothstep(0.0, 1.0, float(_met[sd]))
			rig.pull("stirrup_" + sd, iron_hangs(sd).lerp(ball, comes), STIRRUP_REACH)
			# The leather runs from the saddle's bar over the outside of his knee and down his calf to the iron's eye, so it is seen.
			var shin: Variant = rider.rig.bones.get(StringName("lower_leg_" + sd))
			if shin is Node3D:
				var calf := inv * (shin as Node3D).global_position.lerp((f as Node3D).global_position, 0.1)
				calf.x += CALF * S * (1.0 if sd == "l" else -1.0)
				rig.pull("leather_" + sd, _strap_hangs(sd).lerp(calf, comes), STIRRUP_REACH)
		var h: Variant = rider.rig.bones.get(StringName("hand_" + sd))
		if h is Node3D:
			var grip := rider.rig.sockets.get(StringName("weapon_" + sd)) as Node3D
			rig.pull("rein_" + sd, inv * (grip.global_position if grip != null else (h as Node3D).global_transform * (FIST * S)), REIN_REACH, smoothstep(0.0, 1.0, float(_met["rein"])))
	rig.meet()


## The ball of the rider's foot on its sole, from his foot bone (metres). The sole is as far under the ankle as his own
## rest pose stands the ankle above the ground, so it is right for every height and for children.
func _ball_of(sd: String) -> Vector3:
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
	if now <= was or _gait_i == 0:
		return
	var pat: Array = BEATS_BY_IDX[_gait_i]
	var b0 := floori(was)
	var b1 := floori(now)
	if b0 == b1 and (was - float(b0)) >= float(pat[pat.size() - 1]):
		return
	for cyc in range(b0, b1 + 1):
		var fcyc := float(cyc)
		for i in pat.size():
			var at := fcyc + float(pat[i])
			if at > was and at <= now:
				footfalls += 1
				footfall.emit(i, gait)


## The stride phase (frame pairs travelled); its fraction picks the `_a` / `_b` frame.
func stride_phase() -> float:
	return _phase


## Her body blocks walkers only while she stands: not ridden, not walking or called, and never switched on around
## someone already inside her (no shove, no trap: she waits until they have stepped clear).
func _update_solid(dt: float) -> void:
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
	if _solid_body != null:
		return
	_solid_body = StaticBody3D.new()
	_solid_body.name = "SolidBody"
	_solid_body.top_level = true
	_solid_body.collision_layer = 0
	_solid_body.collision_mask = 0
	_solid_shapes.clear()
	for box: AABB in [SOLID_BODY, SOLID_HEAD]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = box.size
		cs.shape = sh
		cs.position = box.get_center()
		cs.disabled = true
		_solid_body.add_child(cs)
		_solid_shapes.append(cs)
	add_child(_solid_body)


func _set_solid(on: bool) -> void:
	solid = on
	if _solid_body != null:
		if on and is_inside_tree():
			_solid_body.global_transform = global_transform
		for cs: CollisionShape3D in _solid_shapes:
			cs.disabled = not on
		_solid_body.collision_layer = RigActor.ACTOR_LAYER if on else 0


## Whether an actor's body (a walker on ACTOR_LAYER) overlaps where her solid boxes would be.
func _someone_inside() -> bool:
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
	if lets_off and actor.fsm.hitstop <= 0.0:      # (struck, his body is held for a moment, and is drawn as it was)
		lets_off = false
		if actor == rider and let_off.is_valid() and bool(let_off.call()):
			return
	if actor == rider:
		_place_rider()


## The rider's pose is the animator's ride layer (combat-anim round two: RigAnimator._ride_pose, fed by
## _place_rider: her gait, stride and turn). Kept as the RigActor hook; nothing to add on top.
func rider_pose(_pose: Dictionary) -> void:
	pass


func _place_rider() -> void:
	if rider == null or not is_instance_valid(rider) or not rider.is_inside_tree():
		return
	# Where the rider's hips rest above his feet, from the rig's rest pose (not the posed hips: the rise of the
	# posting trot, the forward seat and the climb into the saddle are the animator's, and must not be undone).
	# Asked at every step: kept from the first one it held whatever he was doing as he took hold of her (a stair's edge, a roll).
	var hips := rider.rig.bones.get(&"hips") as Node3D if rider.rig != null else null
	if hips != null and rider.rig.rest.has(&"hips"):
		var h := ((hips.get_parent() as Node3D).global_transform * (rider.rig.rest[&"hips"] as Vector3)).y - rider.global_position.y
		if h > 0.1 and h < 1.2:
			_hip_h = h
	var seat := seat_world()                 # her back carries the seat: it rises and pitches with the gait
	var bob := rig.point("seat").y - _seat_calm if rig != null and not is_nan(_seat_calm) else 0.0
	var quiet := rider.anim.ride_quiet() if rider.anim != null else 0.0
	rider.global_transform = Transform3D(Basis(Vector3.UP, heading), seat - Vector3(0.0, _hip_h + bob * quiet, 0.0))
	if rider.rig != null and rig != null:
		rider.rig.croup_y = rig.on_bone("hind", CROUP_AT.lerp(CROUP_NEAR, clampf((1.0 - rider.rig._cloak_size().y) / 0.1, 0.0, 1.0))).y
		rider.rig.back_y = rig.on_bone("body", BACK_AT).y
	rider.borne_bob = bob * (1.0 - quiet)
	rider.velocity = velocity()
	rider.face_yaw = heading
	if rider.anim != null:
		# What the rider's seat follows (RigAnimator ride inputs): her gait, her stride and her turn.
		rider.anim.ride_gait = &"walk" if gait == &"back" else gait
		rider.anim.ride_phase = fposmod(_phase, 1.0)
		rider.anim.ride_turn = yaw_rate if absf(speed) > 0.3 else 0.0
		rider.anim.ride_lift = -bob * quiet
