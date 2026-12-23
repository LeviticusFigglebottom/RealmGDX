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

var _wet_at := Vector2.INF           # where she last stood in water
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
const WAY_ROUND := 0.7                # rad: as far as she turns off by herself
const HELD_S := 0.12                 # refusing this long while asked on, she looks for a way round
## A sill, a bridge's end, a terrace: a rise no higher than this is stepped over whatever its face; with way on, higher.
const STEP_UP := 0.62
const JUMP_UP := 1.0
const JUMP_FROM := 4.2               # m/s
const HOP_S := 0.4
const CELL := 0.25                   # the ground is made of cells this high: a slope is not measured finer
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
var speed := 0.0                     # m/s along the heading (negative backs her)
var yaw_rate := 0.0
var travel := Vector3(0.0, 0.0, 1.0)
var stamina := 100.0
var blown := false
var gear_speed := 1.0                # lane N water: the fitted gear's speed multiplier (MountGear.apply_to)
var gear_drain := 1.0                # lane N water: the gear's multiplier on the stamina a gait costs
var gear_turn := 1.0                 # lane N water: the gear's multiplier on how fast she turns
var rider_speed := 1.0               # cloud SK: the rider's riding.speed_mult (ValleyMounts sets it while ridden)
var rider_drain := 1.0               # cloud SK: the rider's riding.drain_mult on what a gait costs her
var gait := &"halt"
var sprint_t := 0.0
var on_road := false
var water_depth := 0.0
var refusal := &""                   # what she refused this tick (&"" none)
var refusals := {}                   # reason -> count
var rider: RigActor = null
var call_target := Vector3.INF
var call_t := 0.0
var wounds: HorseWounds = null       # what beasts have done to her
var comes: HorseComes = null          # on her way to whoever called her
var _room: PhysicsShapeQueryParameters3D = null
var exclude: Array[RID] = []:        # set it whole: the rays take it over then
	set(v):
		exclude = v
		_ray.exclude = v
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.DOWN, 1)      # one question, asked again and again
var _near: PhysicsShapeQueryParameters3D = null
var _built := true                   # something laid or built stands so near that a hoof may come upon it
var _built_at := Vector3.INF
var _built_t := 0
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
var _detour_clear := 0.0
# ridden: finding a way on (lane prod-motion)
var _held_t := 0.0                   # s she has been refusing while asked on
var _out_dir := Vector3.ZERO         # the way she takes round it, for _out_t s
var _out_t := 0.0
var _out_left := 0.0
var _back_t := 0.0                   # backing out of a corner
var _wedged := false                 # she has backed for this asking already
var refusal_was := &""               # why she refused last
var _out_for := Vector3.ZERO         # what the rider asked when she chose it: ask otherwise and it is his way at once
const REINS := 0.35                  # rad
var _wall_m := INF                   # to what stands before her with no way beside it, seen coming (m)
var _hit_m := 0.0                    # how far off the last thing _stands found is
var _tossed := false                 # she has thrown her head up at this one
static var gathers := true           # (a variable for the plant in test_ride_roads only)
var _hop_t := -1.0                   # over a bank at speed
var _hop_from := 0.0


func _init() -> void:
	add_to_group(&"horses")              # YardAnimals keeps the dogs out from under her
	wounds = HorseWounds.new(self)
	process_physics_priority = 20        # after the actors (RigActor ticks at 0): the rider is placed last


func setup(p_id: String, p_terrain: HorseTerrain, p_visuals: bool) -> void:
	horse_id = p_id
	horse_name = String(MountData.horse(p_id).get("name", p_id.capitalize()))
	terrain = p_terrain
	visuals = p_visuals
	var hd := MountData.horse(p_id)
	species = String(hd.get("species", "horse"))
	tack = hd.get("tack", []) as Array
	rig = CreatureRig.new()
	rig.name = "Horse"
	rig.setup(species, tack, String(hd.get("coat", "")), absi(p_id.hash()) % 9973 + 1, visuals)
	add_child(rig)
	_seat = rig.point("seat")
	stamina = MountData.rf("stamina_max", 100.0)
	_set_frame("stand")


func forward() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))


## Puts her at `p` (on the ground there) facing `yaw`, standing still.
func place(p: Vector3, yaw: float) -> void:
	heading = wrapf(yaw, -PI, PI)
	speed = 0.0
	yaw_rate = 0.0
	_held_t = 0.0
	_out_t = 0.0
	_back_t = 0.0
	_hop_t = -1.0
	_built_at = Vector3.INF
	_settled = true
	_set_solid(false)                    # mount-b: re-checked where she now stands before she blocks anyone
	_solid_wait = SOLID_RECHECK_S
	travel = forward()
	var y := _stand_y(p) if terrain != null else p.y
	global_position = Vector3(p.x, y, p.z) if is_inside_tree() else Vector3.ZERO
	if not is_inside_tree():
		position = Vector3(p.x, y, p.z)
	_apply_visual()


## The saddle's seat in the world (where the rider's hips sit).
func seat_world() -> Vector3:
	return global_transform * (rig.point("seat") if rig != null else _seat)


func velocity() -> Vector3:
	return travel * speed


# ------------------------------------------------------------------ ticking

func _enter_tree() -> void:
	TickSmooth.ask(self)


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
				_step(rider.move_dir, rider.sprint, rider.want_crouch, dt, true, rider.ahead)
		&"called":
			var on := _call_intent(dt)
			_step(on, false, false, dt, false)
		_:
			if absf(speed) < 0.001 and absf(yaw_rate) < 0.001 and _settled:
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
	speed = 0.0
	yaw_rate = 0.0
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


## Frightened off: she whips round and is at her full pace in a second, whatever hurts her.
const BOLT_S := 4.0
const BOLT_TURN := 4.2               # rad/s, and how fast she gets to it (rad/s per s) ...
const BOLT_TURN_A := 26.0
const BOLT_A := 9.0                  # m/s per s
var _bolt_t := 0.0

func bolt_to(target: Vector3) -> void:
	call_to(target)
	_bolt_t = BOLT_S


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


## How far she could run from `from_p` along `dir` before something stops her (m, to `most`).
func clear_run(from_p: Vector3, dir: Vector3, most: float) -> float:
	var gone := 0.0
	while gone < most:
		var p := from_p + dir * gone
		p.y = terrain.ground_y(p.x, p.z)
		if _blocked_along(dir, 1.0, p) != &"":
			return gone
		gone += 1.5
	if is_inside_tree():                               # (and at her own width: a post beside the line stops a shoulder)
		var side := Vector3(dir.z, 0.0, -dir.x)
		for k: float in [-0.42, 0.42]:
			if _stands(from_p + side * k, dir, most):
				most = minf(most, maxf(0.0, _hit_m - BODY_HALF))
	return most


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


## Ridden, asked forward toward `dir`, and something stands in the way (a post, a gate's edge, a cart): she takes the
## nearest heading beside it, no more than WAY_ROUND off, and holds it until she is past. Nothing wider: before a long wall,
## and at water, a drop or a face, she stands as he holds her; where to go then is his to say. Wedged with no room to
## turn she backs a length, once for each time she is asked. Vector3.ZERO: back.
func _way_on(dir: Vector3, dt: float) -> Vector3:
	if _back_t > 0.0:
		_back_t -= dt
		if _blocked_along(-forward(), 1.0) == &"":
			return Vector3.ZERO
		_back_t = 0.0
	if _out_t > 0.0 and dir.angle_to(_out_for) > REINS:
		_out_t = 0.0                                 # the reins win
	if _out_t > 0.0:
		_out_left -= dt
		if _held_t < HELD_S and _out_left > 0.0:
			if forward().dot(_out_dir) > 0.94:          # the turn is not the way: only what she walks along it counts
				_out_t -= dt
			if _out_t > 0.0:
				return _out_dir
			if _open_along(dir):
				_wedged = false
				return dir
		_out_t = 0.0                                 # not past it yet: look again from here
	elif _held_t < HELD_S:
		if speed > 1.0 and Engine.get_physics_frames() % 4 == 0 or speed > 1.0 and not is_physics_processing():
			_look_ahead(dir)                         # with way on she sees it coming and does not stop first
			if _out_t > 0.0:
				return _out_dir
		return dir
	if refusal_was != &"wall":
		return dir
	for off: float in [0.3, -0.3, 0.5, -0.5, WAY_ROUND, -WAY_ROUND]:
		var cand := dir.rotated(Vector3.UP, off * _detour_side)
		if _open_along(cand):
			if off < 0.0:
				_detour_side = -_detour_side
			_out_dir = cand
			_out_for = dir
			_out_t = 0.5
			_out_left = 3.0
			_held_t = 0.0
			return cand
	if not _wedged and _held_t > 0.6 and _tight():
		_wedged = true
		_held_t = 0.0
		_back_t = 1.2
	return dir


## A post before her while she moves: beside it in good time, if a small turn is enough. If none is, she sees the wall coming
## and gathers for it (_wall_m). As far as she needs to stop from the way she has on.
func _look_ahead(dir: Vector3) -> void:
	if not is_inside_tree():
		return
	var reach := BODY_HALF + 0.8 + maxf(speed * 0.6, speed * 0.07 + speed * speed / (2.0 * MountData.rf("brake", 5.5)))
	_wall_m = INF
	if _clear_for(dir, reach):
		_wedged = false
		return
	for off: float in [0.2, -0.2, 0.35, -0.35, 0.5, -0.5]:
		var cand := dir.rotated(Vector3.UP, off * _detour_side)
		if _clear_for(cand, reach / cos(off) + 0.6) and _blocked_along(cand, 1.7) == &"":
			if off < 0.0:
				_detour_side = -_detour_side
			_out_dir = cand
			_out_for = dir
			_out_t = 0.25
			_out_left = 2.0
			return
	if gathers and _stands(global_position, dir, reach):
		_wall_m = _hit_m


## Nothing standing in a lane of her own width along `d`.
func _clear_for(d: Vector3, reach: float) -> bool:
	var side := Vector3(d.z, 0.0, -d.x)
	for k: float in [0.0, -0.42, 0.42]:
		if _stands(global_position + side * k, d, reach):
			return false
	return true


## Whether something stands on the ground between `p` and `reach` metres along `d`: looked for at the height of her chest
## over the ground there, stretch by stretch, so a rising lane's own steps are not taken for walls.
func _stands(p: Vector3, d: Vector3, reach: float) -> bool:
	var space := get_world_3d().direct_space_state
	var a := Vector3(p.x, maxf(p.y, terrain.ground_y(p.x, p.z)) + WALL_RAY_Y, p.z)
	var n := ceili(reach / 1.8)
	for k in range(1, n + 1):
		var q := p + d * reach * float(k) / n
		var b := Vector3(q.x, terrain.ground_y(q.x, q.z) + WALL_RAY_Y, q.z)
		var hit := _cast(space, a, b)
		if not hit.is_empty() and (hit["normal"] as Vector3).y < 0.6:
			var at: Vector3 = hit["position"]
			_hit_m = Vector2(at.x - p.x, at.z - p.z).length()
			return true
		a = b
	return false


## No room to turn where she stands: something close on one side as well as before her.
func _tight() -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	var side := Vector3(forward().z, 0.0, -forward().x)
	var from := global_position + Vector3(0.0, WALL_RAY_Y, 0.0)
	for k: float in [-1.0, 1.0]:
		var hit := _cast(space, from, from + side * k * 1.5)
		if not hit.is_empty() and (hit["normal"] as Vector3).y < 0.6:
			return true
	return false


func _step(dir_in: Vector3, sprint: bool, collect: bool, dt: float, ridden: bool, ahead := false) -> void:
	var fwd := forward()
	var dir := Vector3(dir_in.x, 0.0, dir_in.z)
	var want := 0.0
	var want_rate := 0.0
	var reining := false
	var backing := false
	var gathered := false
	var max_turn := MountData.turn_rate_at(speed) * gear_turn
	var pos := global_position
	_bolt_t = maxf(0.0, _bolt_t - dt) if comes != null else 0.0
	if _bolt_t > 0.0:
		max_turn = lerpf(BOLT_TURN, maxf(max_turn, 1.6), clampf(speed / 7.0, 0.0, 1.0))
	if dir.length_squared() > 0.01:
		dir = dir.normalized()
		var along := dir.dot(fwd)
		# Back, or the view turned round and forward pressed? The direction is the same; for forward she comes about (she
		# crept backwards at 0.8 m/s for as long as it was held).
		if ridden and along < -0.7 and not ahead:
			reining = true
			_held_t = 0.0
			_out_t = 0.0
			_back_t = 0.0
			want = 0.0 if speed > 0.3 else -MountData.rf("rein_back", 0.8)
			sprint_t = 0.0
		else:
			if ridden and ahead:
				var on := _way_on(dir, dt)
				if on == Vector3.ZERO:
					backing = true
				else:
					dir = on
			var err := wrapf(atan2(dir.x, dir.z) - heading, -PI, PI)
			var g := &"trot"
			if collect:
				g = &"walk"
				sprint_t = 0.0
			elif sprint and not blown:
				sprint_t += dt
				g = &"gallop" if sprint_t >= MountData.rf("gallop_after_s", 1.2) else &"canter"
			else:
				sprint_t = 0.0
			want = MountData.gait_speed(g) * gear_speed * rider_speed * wounds.pace()
			if absf(err) > 1.3:
				want = minf(want, MountData.gait_speed(&"trot"))     # a hard turn is taken gathered, not flat out
			want_rate = clampf(err * (6.0 if _bolt_t > 0.0 else 2.5), -max_turn, max_turn)
			if comes != null:
				want = minf(comes.speed, MountData.gait_speed(&"trot")) if blown or absf(err) > 1.3 else comes.speed
				if is_finite(comes.rate):
					want_rate = clampf(comes.rate, -max_turn, max_turn)
			if ridden and _out_t > 0.0:
				want = minf(want, MountData.gait_speed(&"trot"))
				gathered = gathers
			elif ridden and ahead and _wall_m < INF and speed > 1.0:      # up to it with her quarters under her, not into it
				_wall_m -= speed * dt
				want = minf(want, sqrt(2.0 * MountData.rf("brake", 5.5) * maxf(0.0, _wall_m - BODY_HALF - 0.45)))
				gathered = true
			else:
				_wall_m = INF
			if backing:
				want = 0.0 if speed > 0.3 else -MountData.rf("rein_back", 0.8)
	else:
		sprint_t = 0.0
		_held_t = 0.0
		_out_t = 0.0
		_back_t = 0.0
		_wedged = false
		_tossed = false
		_wall_m = INF
	if _shy_t > 0.0:
		_shy_t = maxf(0.0, _shy_t - dt)
		want_rate = clampf(want_rate + _shy_yaw * _shy_t / FLINCH_S, -max_turn, max_turn)
	# The ground and water where she is.
	var gy := terrain.ground_y(pos.x, pos.z)
	var wy := terrain.water_y(Vector3(pos.x, gy, pos.z))
	water_depth = maxf(0.0, wy - gy) if is_finite(wy) else 0.0
	on_road = terrain.on_road(pos.x, pos.z)
	if want > 0.0 and on_road and comes == null:
		want *= MountData.rf("road_bonus", 1.15)
	if water_depth > MountData.rf("wade_m", 0.35):
		want = clampf(want, -MountData.rf("wade_speed", 1.6), MountData.rf("wade_speed", 1.6))
	# What lies ahead in the direction of travel: refuse it, or climb it slower.
	var s := 1.0 if (want > 0.01 or (absf(want) <= 0.01 and speed >= 0.0)) else -1.0
	if absf(want) > 0.01 or absf(speed) > 0.05:
		var why := _blocked_along(fwd * s, 1.0)
		if why != &"":
			refusal = why
			refusal_was = why
			_held_t += dt
			refusals[why] = int(refusals.get(why, 0)) + 1
			refused.emit(why)
			want = 0.0
			if signf(speed) == s:
				speed = 0.0                 # she balks at the edge
			if why == &"wall" and ridden and ahead and not _tossed:
				_tossed = true
				if rig != null:
					rig.jolt(Vector3(-18.0, 0.0, 7.0))
				express("shake")
		else:
			var grade := _last_grade
			if grade > 0.0:
				want *= 1.0 - 0.45 * clampf(grade / tan(deg_to_rad(MountData.rf("max_climb_deg", 36.0))), 0.0, 1.0)
	# Speed with momentum.
	if want > speed:
		speed = minf(want, speed + (BOLT_A if _bolt_t > 0.0 else MountData.rf("accel", 2.6)) * dt)
	else:
		var dec := MountData.rf("brake", 5.5) if reining or gathered else comes.brake if comes != null else MountData.rf("coast", 2.4)
		speed = maxf(want, speed - dec * dt)
	# Weighty turning: the turn rate itself eases toward what is asked, inside what this speed allows.
	var ta := (BOLT_TURN_A if _bolt_t > 0.0 else MountData.rf("turn_accel", 4.0)) * dt
	yaw_rate = clampf(move_toward(yaw_rate, want_rate, ta), -max_turn, max_turn)
	heading = wrapf(heading + yaw_rate * dt, -PI, PI)
	fwd = forward()
	travel = travel.lerp(fwd, 1.0 - exp(-MountData.rf("slide", 5.0) * dt))
	travel.y = 0.0
	travel = travel.normalized() if travel.length_squared() > 1e-6 else fwd
	var np := pos + travel * speed * dt
	if not terrain.inside(np.x, np.z):
		np = pos
		speed = 0.0
	var ny := _stand_y(np)
	var y := pos.y
	if _hop_t < 0.0 and ny - y > 0.45 and speed > JUMP_FROM * 0.8:
		_hop_t = 0.0                         # up a bank with way on: a small jump
		_hop_from = y
	if _hop_t >= 0.0:
		_hop_t += dt
		var u := clampf(_hop_t / HOP_S, 0.0, 1.0)
		y = lerpf(_hop_from, ny, smoothstep(0.0, 0.8, u)) + 0.28 * 4.0 * u * (1.0 - u)
		if u >= 1.0:
			_hop_t = -1.0
	elif absf(ny - y) > 1.5:
		y = ny
	else:
		# a sill is stepped up over a stride, a slope is followed as it is
		y = move_toward(y, lerpf(y, ny, 1.0 - exp(-16.0 * dt)), (1.6 + absf(speed) * 0.9) * dt)
	global_position = Vector3(np.x, y, np.z)
	_settled = absf(speed) < 0.001 and absf(y - ny) < 0.002 and absf(yaw_rate) < 0.001
	gait = MountData.band_of(speed)
	_stamina(dt)
	idle_t = idle_t + dt if (absf(speed) < 0.05 and mode == &"idle") else 0.0
	_apply_visual(dt)


func _stamina(dt: float) -> void:
	var g := MountData.gait(gait)
	var drain := float(g.get("drain", 0.0))
	drain *= gear_drain * rider_drain if drain > 0.0 else 1.0
	stamina = clampf(stamina - drain * dt, 0.0, MountData.rf("stamina_max", 100.0))
	if stamina <= 0.0:
		blown = true
	elif blown and stamina >= MountData.rf("blown_until", 35.0):
		blown = false


## The height of what she treads on at (x, z): the ground, or what is built on it no higher than she steps (a gate's boards,
## a threshold, a low bridge's planks). She went through them with her legs in the wood.
const FLOOR_UP := 0.8
func _floor_y(x: float, z: float) -> float:
	var y := terrain.ground_y(x, z)
	if _boards == null:
		return y
	var hit := _cast(_boards, Vector3(x, y + FLOOR_UP, z), Vector3(x, y + 0.05, z))
	if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.7:
		return float((hit["position"] as Vector3).y)
	return y


## Asked once for all her feet, with her middle at `p`: _floor_y feels for boards only where there may be any.
var _boards: PhysicsDirectSpaceState3D = null
func _feel(p: Vector3) -> void:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	_boards = space if space != null and _near_built(space, Vector3(p.x, terrain.ground_y(p.x, p.z), p.z)) else null


func _cast(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	_ray.from = a
	_ray.to = b
	return space.intersect_ray(_ray)


## Whether anything but the bare ground lies within reach of `p`: only then is it worth feeling for boards under a hoof. Asked
## again after BUILT_MOVE metres, so however fast she comes the answer reaches past her feet; and after half a second,
## for what is laid or let down where she stands.
const BUILT_BOX := Vector3(5.6, 7.0, 5.6)
const BUILT_MOVE := 1.6
const BUILT_AGAIN := 30              # physics frames
func _near_built(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var now := Engine.get_physics_frames()
	if now - _built_t < BUILT_AGAIN and _built_at.is_finite() and maxf(absf(p.x - _built_at.x), absf(p.z - _built_at.z)) < BUILT_MOVE:
		return _built
	if _near == null:
		_near = PhysicsShapeQueryParameters3D.new()
		var bx := BoxShape3D.new()
		bx.size = BUILT_BOX
		_near.shape = bx
		_near.collision_mask = 1
	_near.exclude = exclude
	_near.transform = Transform3D(Basis.IDENTITY, p)
	_built_t = now
	_built_at = p
	_built = false
	var found := space.intersect_shape(_near, 8)
	for h: Dictionary in found:
		var c := h["collider"] as CollisionObject3D
		if c == null or not c.shape_owner_get_shape(c.shape_find_owner(int(h["shape"])), 0) is HeightMapShape3D:
			_built = true
			break
	_built = _built or found.size() >= 8
	return _built


## She stands on her fore and her hind feet: her height and her pitch are the line between what is under them.
const FORE := 0.5                    # m from her middle to her fore hooves, and to her hind ones
const HIND := 0.55
var _fore_y := 0.0
var _hind_y := 0.0


func _stand_y(p: Vector3) -> float:
	_feel(p)
	var f := forward()
	_fore_y = _pair_y(p + f * FORE, f)
	_hind_y = _pair_y(p - f * HIND, f)
	return lerpf(_hind_y, _fore_y, HIND / (FORE + HIND))


## What a pair of feet stands on, `at` between them: near the lower of the two, for a leg folds and does not stretch.
const HOOF_SIDE := 0.17
func _pair_y(at: Vector3, f: Vector3) -> float:
	var a := _floor_y(at.x + f.z * HOOF_SIDE, at.z - f.x * HOOF_SIDE)
	var b := _floor_y(at.x - f.z * HOOF_SIDE, at.z + f.x * HOOF_SIDE)
	return minf(a, b) + absf(a - b) * 0.25


## Each hoof on what is under it: a step, a sill, a ramp's edge are met by the leg that comes to them, not by the body.
const HOOF_NEAR_M := 45.0
const HOOF_MOST := 0.45
func _hooves(dt: float, cam: Camera3D) -> void:
	var m := rig.motion
	if m == null or terrain == null:
		return
	if rig.under.size() != m.legs.size():
		rig.under.resize(m.legs.size())
	if cam != null and cam.global_position.distance_squared_to(global_position) > HOOF_NEAR_M * HOOF_NEAR_M:
		rig.under.fill(0.0)
		return
	_feel(global_position)
	var k := S * m.size
	for i in m.legs.size():
		var at: Vector3 = m.legs[i].rest + m.foot[i]        # where the foot was in the last pose
		var w := global_transform * (Vector3(at.x, 0.0, at.z) * k)
		var want := clampf(_floor_y(w.x, w.z) - w.y, -HOOF_MOST, HOOF_MOST) / k
		rig.under[i] = want if dt <= 0.0 else move_toward(rig.under[i], want, 3.6 / k * dt)


## The rise per metre of the ground ahead along `d` (unit, flat), measured between two points by the chest.
func _grade(d: Vector3) -> float:
	var p := global_position
	var a := p + d * (BODY_HALF * 0.5 + PROBE_NEAR)
	var b := p + d * (BODY_HALF * 0.5 + PROBE_FAR)
	return (terrain.ground_y(b.x, b.z) - terrain.ground_y(a.x, a.z)) / (PROBE_FAR - PROBE_NEAR)


## A flight of low steps (a terraced lane): no single one higher than a step of hers, and on the whole no steeper than a
## slope she climbs.
func _stair(p: Vector3, d: Vector3, run: float, rise: float, limit: float) -> bool:
	if rise > limit * run:
		return false
	var was := terrain.ground_y(p.x, p.z)
	for k in range(1, int(run / 0.35) + 1):
		var y := terrain.ground_y(p.x + d.x * 0.35 * k, p.z + d.z * 0.35 * k)
		if y - was > STEP_UP + CELL * 0.6:
			return false
		was = y
	return true


## Why she would not go along `d` (unit, flat) from here: &"slope", &"drop", &"water", &"edge", &"wall" or &"".
## In water, and until she is SCRAMBLE_M clear of it (a ledge under the bank is as good a trap), she scrambles: a ledge no higher than she steps down (`max_drop_m`) lets her up again, and
## water no deeper than where she stands is no reason to stay. Without it the river was a trap: in over a bank of up to 1.1 m,
## out only up a slope of 36 degrees (QA audit 4, (-58, 20)).
func _blocked_along(d: Vector3, reach: float, from_p := Vector3.INF) -> StringName:
	var p := from_p if from_p.is_finite() else global_position
	var a := p + d * (BODY_HALF * 0.5 + PROBE_NEAR)
	var b := p + d * (BODY_HALF * 0.5 + PROBE_FAR * maxf(reach, 1.0))
	if not terrain.inside(b.x, b.z):
		return &"edge"
	var g0 := terrain.ground_y(p.x, p.z)
	var ga := terrain.ground_y(a.x, a.z)
	var gb := terrain.ground_y(b.x, b.z)
	var near := BODY_HALF * 0.5 + PROBE_NEAR
	var limit := tan(deg_to_rad(MountData.rf("max_climb_deg", 36.0)))
	# Here to the chest, and the chest to a stride beyond it: either rise refuses, either fall too deep refuses.
	var far := BODY_HALF * 0.5 + PROBE_FAR * maxf(reach, 1.0) - near
	_last_grade = (gb - ga) / far
	_last_front = ga
	var wy0 := terrain.water_y(Vector3(p.x, g0, p.z))
	var in_water := scramble and is_finite(wy0) and wy0 - g0 > 0.1
	if in_water:
		if not from_p.is_finite():              # her own feet, not a place she only thinks of going through
			_wet_at = Vector2(p.x, p.z)
	else:
		in_water = scramble and _wet_at.distance_squared_to(Vector2(p.x, p.z)) < SCRAMBLE_M * SCRAMBLE_M
	var ledge := in_water and ga - g0 <= MountData.rf("max_drop_m", 1.1)      # only the ledge before her: a wall beyond it stops her there
	if gb - ga > limit * far + CELL * 0.6 or ga - g0 > limit * near + CELL * 0.6 or gb - g0 > limit * (near + far) + CELL * 0.6:
		# Too steep for a slope: a step or a bank she takes if it is no higher than she can and there is ground to land on.
		var step := JUMP_UP if speed > JUMP_FROM or _hop_t >= 0.0 else STEP_UP
		var c := b + d * 1.1
		var gc := terrain.ground_y(c.x, c.z)
		if not ledge and (maxf(gb, ga) - g0 > step or gc - gb > limit * 0.55) and not _stair(p, d, near + far + 1.1, gc - g0, limit):
			return &"slope"
	if ga - gb > MountData.rf("max_drop_m", 1.1) or g0 - ga > MountData.rf("max_drop_m", 1.1):
		# deep for one stride, but down a flight of steps she goes as she goes up it
		var c := b + d * 1.1
		if not _stair(c, -d, near + far + 1.1, g0 - terrain.ground_y(c.x, c.z), limit):
			return &"drop"
	var wy := terrain.water_y(Vector3(b.x, gb, b.z))
	if is_finite(wy) and wy - gb > MountData.rf("deep_m", 1.1) and not (in_water and is_finite(wy0) and wy - gb <= wy0 - g0 + 0.02):
		return &"water"
	if is_inside_tree():
		var lift := maxf(0.0, ga - g0) if in_water else 0.0      # over the bank she climbs
		if _stands(p + Vector3.UP * lift, d, BODY_HALF + 0.6):
			return &"wall"
	return &""


## Whether a way round is one: nothing before her at her own width, and no face she would have to climb on the slant.
func _open_along(d: Vector3) -> bool:
	if _blocked_along(d, 1.7) != &"":
		return false
	var p := global_position
	var side := Vector3(d.z, 0.0, -d.x)
	var far := p + d * 1.6
	var across := absf(terrain.ground_y(far.x + side.x * 0.9, far.z + side.z * 0.9) - terrain.ground_y(far.x - side.x * 0.9, far.z - side.z * 0.9))
	if across > tan(deg_to_rad(MountData.rf("max_climb_deg", 36.0))) * 1.8 * 0.6 + CELL * 0.6:
		return false
	if not is_inside_tree():
		return true
	for k: float in [-0.4, 0.4]:
		if _stands(p + side * k, d, BODY_HALF + 0.9):
			return false
	return true


# ------------------------------------------------------------------ drawing

func _apply_frame(dt: float) -> void:
	var gd := MountData.gait(gait)
	var was := _phase
	_phase += absf(speed) * dt / maxf(float(gd.get("stride_m", 1.5)), 0.1)
	var fr := String(gd.get("frame", "stand"))
	if fr == "stand":
		_set_frame("graze" if _idle_clip == "graze" else "stand")
	else:
		_set_frame(fr + ("_a" if fposmod(_phase, 1.0) < 0.5 else "_b"))
	_beats(was, _phase)                  # mount-b: after the swap, so a hoof lands on the frame it is drawn in


func _apply_visual(dt := 0.0) -> void:
	var p := global_position if is_inside_tree() else position
	if terrain != null:
		var want_pitch := atan2(_fore_y - _hind_y, FORE + HIND)
		_pitch = want_pitch if dt <= 0.0 else lerpf(_pitch, want_pitch, 1.0 - exp(-10.0 * dt))
	var b := Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -_pitch)
	if is_inside_tree():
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
			rig.jolt(Vector3(-11.0, 5.0, -30.0))     # he swings up from her left: she gives, and steadies
		else:
			rig.let_go()
			_met = 0.0
			rig.jolt(Vector3(5.0, 3.0, -16.0))
		_idle_left = 2.5
	rig.speed = speed
	rig.turn_rate = yaw_rate
	var winded := clampf(1.0 - stamina / maxf(1.0, MountData.rf("blown_until", 35.0)), 0.0, 1.0)
	rig.droop = winded if gait in [&"halt", &"walk"] else 0.0
	rig.ears_back = 1.0 if _shy_t > 0.0 else 0.55 if gait == &"gallop" else (0.8 if refusal != &"" else winded * 0.4)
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
	_hooves(dt, cam)
	rig.advance(dt, moving)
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
	flinched.emit(hard)


## Whoever rode her last, or owns her: she watches for him.
func befriend(a: Node3D) -> void:
	_friend = a


## The irons come to the rider's feet and the reins to his hands, whatever the length of his legs.
func _meet_rider(dt: float) -> void:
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
	solid = on
	if _solid_body != null:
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
