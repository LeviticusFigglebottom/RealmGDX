class_name RigActor
extends CharacterBody3D
## A rigged voxel character that moves on the voxel collision and fights through the shared ActionFSM.
## The player (PlayerController) and NPCs (NpcDummy) are both RigActors; only what sets the intents
## differs: move_dir / move_speed / want_jump / want_crouch / face_yaw, and the FSM calls.
##
## Scale: 1 voxel = 1/16 m; the villager figure is 26 voxels (1.625 m). Physics layers: 1 world,
## 2 actors, 5 hurtboxes (HitSweeper.HURT_LAYER).

signal hit_taken(info: Dictionary)
signal hit_dealt(info: Dictionary)
signal died
signal noise(kind: StringName, at: Vector3)

const S := 1.0 / 16.0
const ACTOR_LAYER := 1 << 1
const HEIGHT := 26.0 * S
const CROUCH_HEIGHT := 17.0 * S
const RADIUS := 4.5 * S
const GRAVITY := 9.8
const JUMP_V := 3.6           # m/s: about 0.65 m (10 voxels)
const MAX_STEP := 4           # voxels climbed without jumping (smoothly)
const AIR_STEP := 8           # voxels mantled when in the air against a ledge
const MAX_FALL := 15.0        # m/s terminal fall speed: 0.25 m a 60 Hz tick, under the capsule radius (fall-through fix)

var rig: VoxelRig
var anim: RigAnimator
var fsm: ActionFSM
var style: RigStyle
var sweeper := HitSweeper.new()
var family := &"blade"        # weapon family in hand (&"" unarmed)
var weapon: Node3D
var max_hp := 100.0
var hp := 100.0
var dead := false

# ---- intents ----
var move_dir := Vector3.ZERO  # world, horizontal, length <= 1
var move_speed := 0.0
var want_jump := false
var want_crouch := false
var face_yaw := 0.0           # the yaw the body turns toward (forward = +z rotated by yaw)
var turn_rate := 12.0         # rad/s
var aim_pitch := 0.0
var sitting := &""

# ---- state ----
var crouched := false
var step_smooth := 0.0        # visual offset (m) that eases the body over steps
var knock := Vector3.ZERO
var last_hit := {}            # the last hit this actor took
var hits_log: Array = []      # every hit this actor dealt [{target, zone, dir, heavy, result, damage}]
var ground_steps := 0         # how many times _step_up climbed from the floor (MAX_STEP branch)
var air_steps := 0            # how many times it mantled from the air (AIR_STEP branch)
var fall_guards := 0          # how many times _fall_guard put the feet back on a floor they passed
var _hurt_rids: Array[RID] = []
var _seg_prev := []           # [base, tip] last tick
var _hit_ids := {}            # swing_id -> {actor: true}
var _capsule: CapsuleShape3D
var _shape: CollisionShape3D
var _prev_yaw := 0.0
var _yaw_rate := 0.0
var _dodge_v := Vector3.ZERO
var _fx_mat: StandardMaterial3D
var _mat: Material
var _glow: Material
var _slid := false            # the last _step_over slid along a side wall or took a short step


func setup(rig_desc: Dictionary, s: RigStyle, mat: Material, glow: Material, weapon_family := &"blade") -> void:
	style = s
	_mat = mat
	_glow = glow
	collision_layer = ACTOR_LAYER
	collision_mask = 1 | ACTOR_LAYER
	floor_snap_length = 5.0 * S
	floor_max_angle = deg_to_rad(50.0)
	safe_margin = 0.01
	_capsule = CapsuleShape3D.new()
	_capsule.radius = RADIUS
	_capsule.height = HEIGHT
	_shape = CollisionShape3D.new()
	_shape.shape = _capsule
	_shape.position.y = HEIGHT * 0.5
	add_child(_shape)
	rig = VoxelRig.new()
	rig.name = "Rig"
	add_child(rig)
	rig.build(rig_desc, mat, glow)
	fsm = ActionFSM.new(s)
	anim = RigAnimator.new(s, fsm)
	_build_hurtboxes()
	set_family(weapon_family)
	face_yaw = rotation.y
	_prev_yaw = rotation.y


func set_family(f: StringName) -> void:
	family = f
	fsm.family = f if f != &"" else &"blade"
	anim.family = f
	if weapon:
		weapon.queue_free()
		weapon = null
	if f != &"":
		weapon = WeaponKit.make(f, _mat, _glow)
		rig.hold(&"weapon_r", weapon)
	_seg_prev = []


func _build_hurtboxes() -> void:
	var zones := {&"head": &"head", &"torso": &"torso", &"hips": &"torso",
		&"upper_arm_r": &"arm", &"lower_arm_r": &"arm", &"upper_arm_l": &"arm", &"lower_arm_l": &"arm",
		&"upper_leg_r": &"leg", &"lower_leg_r": &"leg", &"upper_leg_l": &"leg", &"lower_leg_l": &"leg"}
	for b: StringName in zones:
		var part: Dictionary = rig.desc.parts.get(b, {})
		if part.is_empty():
			continue
		var v: VoxelVolume = part.volume
		var off: Vector3 = part.offset
		var box := AABB((off + Vector3(0, 1, 0)) * S, (Vector3(v.get_size()) - Vector3(0, 1, 0)) * S)
		box = box.grow(0.01)
		var hb := Hurtbox.make(self, zones[b], box)
		(rig.bones[b] as Node3D).add_child(hb)
		_hurt_rids.append(hb.get_rid())


func _physics_process(delta: float) -> void:
	if fsm == null:
		return
	tick(delta)


## One simulation step (public so tests can step deterministically).
func tick(dt: float) -> void:
	fsm.tick(dt)
	_move(dt)
	_animate(dt)
	_combat(dt)


# ---------- movement ----------

func _move(dt: float) -> void:
	var on_floor := is_on_floor()
	_crouch(want_crouch and not dead)
	var busy_slow := 1.0
	if fsm.state in [ActionFSM.State.WINDUP, ActionFSM.State.ACTIVE]:
		busy_slow = 0.55 if fsm.heavy else 0.75
	elif fsm.state in [ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN, ActionFSM.State.DEAD]:
		busy_slow = 0.0
	elif fsm.state == ActionFSM.State.BLOCK:
		busy_slow = 0.6
	if sitting != &"":
		busy_slow = 0.0
	var want := move_dir * move_speed * busy_slow
	# Dodge: a quick hop along the chosen direction, decaying.
	if fsm.state == ActionFSM.State.DODGE:
		want = _dodge_v * (1.0 - clampf(fsm.state_t / 0.42, 0.0, 1.0)) * 1.6
	var accel := 14.0 if on_floor else 3.0
	velocity.x = lerpf(velocity.x, want.x, 1.0 - exp(-accel * dt)) + knock.x
	velocity.z = lerpf(velocity.z, want.z, 1.0 - exp(-accel * dt)) + knock.z
	knock *= exp(-8.0 * dt)
	if knock.length() < 0.02:
		knock = Vector3.ZERO
	if on_floor:
		if want_jump and not crouched and not dead and sitting == &"":
			velocity.y = JUMP_V
			noise.emit(&"jump", global_position)
	else:
		velocity.y = maxf(velocity.y - GRAVITY * dt, -MAX_FALL)
	want_jump = false
	var before := global_position
	var was_floor := on_floor
	var vy_before := velocity.y
	move_and_slide()
	_fall_guard(before)
	# Undo the knock we added so it doesn't accumulate into the smoothed velocity.
	velocity.x -= knock.x
	velocity.z -= knock.z
	_step_up(before, want, dt, was_floor)
	# Floor snapping down a step: ease the visible body instead of popping.
	var dy := global_position.y - before.y
	if was_floor and is_on_floor() and dy < -0.5 * S and dy > -(MAX_STEP + 1) * S:
		step_smooth -= dy
	step_smooth = clampf(step_smooth, -0.4, 0.4) * exp(-14.0 * dt)
	rig.position.y = step_smooth
	if is_on_floor() and not was_floor:
		noise.emit(&"land", global_position)
	# Turning.
	if not dead and sitting == &"":
		rotation.y = rotate_toward(rotation.y, face_yaw, turn_rate * dt)
	_yaw_rate = angle_difference(_prev_yaw, rotation.y) / maxf(dt, 0.0001)
	_prev_yaw = rotation.y
	anim.vy = vy_before if not is_on_floor() else velocity.y
	if is_on_floor() and not was_floor:
		anim.vy = vy_before


## Continuous-collision backstop for falls (fall-through fix): if this tick moved the feet down past a
## walkable world surface straight below the body (a vertical ray from last tick's waist height to the
## new feet hits an upward face above the feet), the capsule went through it: put the feet back on top.
func _fall_guard(before: Vector3) -> void:
	if is_on_floor() or global_position.y > before.y - 0.02:
		return
	var from := Vector3(global_position.x, before.y + HEIGHT * 0.5, global_position.z)
	var q := PhysicsRayQueryParameters3D.create(from, global_position, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.7 or (hit.position as Vector3).y <= global_position.y + 0.01:
		return
	global_position.y = (hit.position as Vector3).y + 0.01
	velocity.y = 0.0
	fall_guards += 1
	apply_floor_snap()


## Up a 1..MAX_STEP voxel ledge without jumping: if we were stopped by a wall while trying to move, try
## the same move from 1..MAX_STEP voxels higher; if that is clear, go there and settle onto the step.
## The jump in height is hidden by step_smooth (the rig and camera glide up over ~0.15 s).
func _step_up(before: Vector3, want: Vector3, dt: float, was_floor: bool) -> void:
	var flat := Vector3(want.x, 0, want.z)
	if flat.length() < 0.05 or not is_on_wall():
		return
	var moved := Vector3(global_position.x - before.x, 0, global_position.z - before.z)
	if moved.length() > flat.length() * dt * 0.8:
		return                                    # we got where we wanted; nothing to climb
	# Only a wall in the way is climbed: one behind the body (it was carried back into it, falling off a
	# stair's foot walking backwards) is not a ledge to step onto. Without this a body landing against a
	# wall behind it hopped 3 voxels toward where it wanted to go, counted as a mantle (test_houses, 2005).
	if get_wall_normal().dot(flat.normalized()) > 0.3:
		return
	var reach := MAX_STEP if was_floor else AIR_STEP
	var xf := Transform3D(global_transform.basis, before)
	for h in range(1, reach + 1):
		var up := Vector3(0, h * S, 0)
		if test_move(xf, up):
			return                                # head hits something: no room to step
		var step := _step_over(Transform3D(xf.basis, before + up), flat, dt, was_floor)
		if step == Vector3.INF:
			continue
		# Clear at this height: move there and settle down onto the tread.
		var slid := _slid                     # a slide along a wall or a short (narrow-tread) step
		var was := global_position
		global_position = before + up + step
		var kc := KinematicCollision3D.new()
		var landed := test_move(global_transform, Vector3(0, -h * S, 0), kc)
		if landed:
			global_position += kc.get_travel()
		var rise := global_position.y - before.y
		# A step must land: from the floor on something higher, from the air on anything. (proto-0.1 kept
		# a lift that landed on nothing: a player grazing a wall at a stair head walked on air, a voxel up
		# a frame.) A slide or a short step must also have floor under the body, or rubbing a wall (its
		# braces, sills, rails) would climb it.
		if not landed or (was_floor and rise < 0.25 * S) or (slid and not _floor_under_centre()):
			global_position = was
			continue
		if rise > 0.0:
			step_smooth -= rise
		if velocity.y < 0.0:
			velocity.y = 0.0
		apply_floor_snap()
		if was_floor:
			ground_steps += 1
		else:
			air_steps += 1
		return


## The horizontal move onto a step from a raised transform, or Vector3.INF if none is clear. Tries the
## usual reach (one tick's travel, at least 3 voxels) and then shorter ones, so a tread shallower than
## the capsule's radius past the nose still takes the foot (scale fix: 2-deep reference door steps and
## stair treads). Where the move grazes a side wall or balustrade (a hit whose normal is mostly across the
## move, not against it), the move slides along that wall instead: a player climbing a stair while
## rubbing its side wall used to stop dead on the flight. Slides only from the floor (slide_ok), and the
## caller keeps a slid or short step only if it lands on something higher with floor under the body (a
## short step that lands on nothing would let a body pressed to a wall levitate up it, a mantle a frame).
func _step_over(from: Transform3D, flat: Vector3, dt: float, slide_ok: bool) -> Vector3:
	var dir := flat.normalized()
	var kc := KinematicCollision3D.new()
	_slid = false
	var first := true
	for dist: float in [maxf(flat.length() * dt, 3.0 * S), 2.0 * S, 1.0 * S]:
		var step := dir * dist
		if not test_move(from, step, kc):
			_slid = not first                     # a short step: kept only if it lands (see _step_up)
			return step
		first = false
		var n := kc.get_normal()
		n.y = 0.0
		if not slide_ok or n.length() < 0.5:
			continue
		n = n.normalized()
		if absf(n.dot(dir)) > 0.5:
			continue                              # the riser itself (or a wall ahead): try shorter
		var slide := step - n * minf(step.dot(n), 0.0) + n * 0.15 * S
		if slide.length() > 0.5 * S and not test_move(from, slide):
			_slid = true
			return slide
	return Vector3.INF


## A walkable surface under the capsule's centre within a step and a bit below the feet (a stair tread
## or the tread just below it), not only under the rim (a wall's proud brace or a balustrade rail).
func _floor_under_centre() -> bool:
	var from := global_position + Vector3(0, S, 0)
	var to := global_position - Vector3(0, (MAX_STEP + 1.5) * S, 0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	return not hit.is_empty() and (hit.normal as Vector3).y > 0.7


func _crouch(want: bool) -> void:
	if want and not crouched:
		crouched = true
		_capsule.height = CROUCH_HEIGHT
		_shape.position.y = CROUCH_HEIGHT * 0.5
	elif not want and crouched:
		if test_move(global_transform, Vector3(0, HEIGHT - CROUCH_HEIGHT, 0)):
			return                                # no headroom to stand
		crouched = false
		_capsule.height = HEIGHT
		_shape.position.y = HEIGHT * 0.5


## Start a dodge toward a world direction (defaults to backwards).
func dodge(dir: Vector3) -> bool:
	if dead or not fsm.dodge():
		return false
	if dir.length() < 0.1:
		dir = -global_transform.basis.z
	_dodge_v = Vector3(dir.x, 0, dir.z).normalized() * 4.2
	var local := global_transform.basis.inverse() * dir
	anim.hit = Vector3.ZERO
	noise.emit(&"dodge", global_position)
	# Lean into the dodge: reuse the hit-react spring as a body sway the other way.
	anim.hit_react(-local, 0.5)
	return true


# ---------- animation ----------

func _animate(dt: float) -> void:
	var hv := Vector3(velocity.x, 0, velocity.z)
	anim.speed = hv.length() if is_on_floor() else 0.0
	anim.local_vel = global_transform.basis.inverse() * hv
	anim.on_floor = is_on_floor()
	anim.crouch = crouched
	anim.sit = sitting
	anim.yaw_rate = _yaw_rate if is_on_floor() else 0.0
	anim.aim_pitch = aim_pitch
	var pose := anim.evaluate(dt)
	rig.set_pose(pose)
	# Two-handed weapons: the left hand grips the haft.
	if family == &"heavy" and weapon and not dead and sitting == &"":
		var grip := weapon.get_node_or_null("GripL") as Node3D
		if grip:
			var torso: Node3D = rig.bones[&"torso"]
			var pole := torso.global_transform * Vector3(0.35, -0.3, -0.2)
			rig.reach(&"_l", grip.global_position, pole, 2.0 * S, 4.0 * S)


# ---------- combat ----------

func _segment() -> Array:
	if family == &"" or weapon == null:
		var h: Node3D = rig.bones[&"hand_r"]
		return [h.global_position, h.global_transform * Vector3(0, -0.12, 0.05)]
	return [(weapon.get_node("Base") as Node3D).global_position, (weapon.get_node("Tip") as Node3D).global_position]


func _combat(_dt: float) -> void:
	var seg := _segment()
	var space := get_world_3d().direct_space_state
	if fsm.state == ActionFSM.State.ACTIVE and not _seg_prev.is_empty():
		var fam: Dictionary = WeaponKit.FAMILY.get(family if family != &"" else &"fist")
		# Group the overlapped boxes by actor, then let the actual contact point pick the zone.
		var by_actor := {}
		var first := {}
		for r: Dictionary in sweeper.sweep(space, _seg_prev[0], _seg_prev[1], seg[0], seg[1], fam.radius, _hurt_rids):
			var hb: Hurtbox = r.hurtbox
			if not by_actor.has(hb.actor):
				by_actor[hb.actor] = []
				first[hb.actor] = r
			(by_actor[hb.actor] as Array).append(hb)
		for a in by_actor:
			var c := HitSweeper.contact(by_actor[a], _seg_prev[0], _seg_prev[1], seg[0], seg[1], fam.radius)
			_try_hit(c if not c.is_empty() else first[a], fam, seg, space)
	elif fsm.state == ActionFSM.State.SHOVE and fsm.is_active():
		var chest := global_transform * Vector3(0, 1.0, WeaponKit.SHOVE.reach)
		for r: Dictionary in sweeper.overlap_sphere(space, chest, WeaponKit.SHOVE.radius, _hurt_rids):
			_try_hit(r, {}, seg, space)
	_seg_prev = seg


func _try_hit(r: Dictionary, fam: Dictionary, seg: Array, space: PhysicsDirectSpaceState3D) -> void:
	var hb: Hurtbox = r.hurtbox
	var target := hb.actor as RigActor
	if target == null or target == self or target.dead:
		return
	var seen: Dictionary = _hit_ids.get(fsm.swing_id, {})
	if seen.has(target):
		return
	# A swing does not cut through walls between the shoulder and the hit.
	var shoulder := (rig.bones[&"upper_arm_r"] as Node3D).global_position
	if HitSweeper.world_blocks(space, shoulder, r.point):
		return
	seen[target] = true
	_hit_ids = {fsm.swing_id: seen}
	var shove := fsm.state == ActionFSM.State.SHOVE
	var travel: Vector3 = (seg[1] - _seg_prev[1]) if not _seg_prev.is_empty() else -global_transform.basis.z
	var info := {
		attacker = self, target = target, zone = hb.zone, point = r.point,
		local_point = target.global_transform.affine_inverse() * (r.point as Vector3),   # where on the body (target frame)
		zone_gap = hb.signed_distance(r.point),   # contact point to the zone's box at the moment of the hit
		from = global_position, dir = (travel if travel.length() > 0.001 else global_transform.basis.z).normalized(),
		push = (target.global_position - global_position) * Vector3(1, 0, 1),
		swing = fsm.dir, heavy = fsm.heavy, family = family, kind = &"shove" if shove else &"swing",
		damage = WeaponKit.SHOVE.damage if shove else float(fam.heavy if fsm.heavy else fam.light) * hb.multiplier(),
		knock = WeaponKit.SHOVE.knock if shove else float(fam.knock[1 if fsm.heavy else 0]),
		guard_break = fsm.heavy and fam.get("guard_break", false),
	}
	var result := target.receive_hit(info)
	info.result = result
	hits_log.append(info)
	fsm.hitstop = 0.07 if result == &"hit" else 0.12
	_puff(r.point, result)
	hit_dealt.emit(info)


## Resolves a blow against this actor. Returns &"hit", &"blocked", &"guard_break", &"dodged", &"dead".
func receive_hit(info: Dictionary) -> StringName:
	if dead:
		return &"dead"
	if fsm.invulnerable():
		return &"dodged"
	last_hit = info
	var push: Vector3 = info.push
	push = push.normalized() if push.length() > 0.001 else -global_transform.basis.z
	var to_attacker := -push
	var front := global_transform.basis.z.dot(to_attacker) > cos(deg_to_rad(65.0))
	if fsm.state == ActionFSM.State.BLOCK and front and info.kind != &"shove":
		if info.guard_break:
			fsm.stagger()
			knock += push * float(info.knock) * 0.8
			noise.emit(&"guard_break", global_position)
			hit_taken.emit(info)
			return &"guard_break"
		fsm.blocked_hit()
		knock += push * float(info.knock) * 0.35
		anim.hit_react(global_transform.basis.inverse() * push, 0.35)
		noise.emit(&"block", global_position)
		hit_taken.emit(info)
		return &"blocked"
	hp -= float(info.damage)
	var local := global_transform.basis.inverse() * (push + (info.dir as Vector3) * 0.5)
	anim.hit_react(local, 0.6 if not info.heavy else 1.2)
	knock += push * float(info.knock)
	noise.emit(&"hit_" + String(info.zone), global_position)
	if hp <= 0.0:
		die(push)
	elif info.heavy or info.kind == &"shove":
		fsm.stagger()
	else:
		fsm.hitstun()
	fsm.hitstop = 0.07
	hit_taken.emit(info)
	return &"hit"


func die(push := Vector3.ZERO) -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	fsm.die()
	var local := global_transform.basis.inverse() * push
	anim.topple_dir = Vector3(local.x, 0, local.z).normalized() if local.length() > 0.01 else Vector3(0, 0, -1)
	anim.topple_v = 1.6                         # the killing blow starts the fall
	collision_layer = 0                         # the body no longer blocks; the world still holds it up
	for hb in _hurt_areas():
		hb.monitorable = false
	died.emit()


func revive(at: Vector3, yaw: float) -> void:
	dead = false
	hp = max_hp
	global_position = at
	rotation.y = yaw
	face_yaw = yaw
	velocity = Vector3.ZERO
	knock = Vector3.ZERO
	collision_layer = ACTOR_LAYER
	for hb in _hurt_areas():
		hb.monitorable = true
	fsm.revive()
	anim.reset_death()


func _hurt_areas() -> Array:
	var out := []
	for b in rig.bones.values():
		for c in (b as Node3D).get_children():
			if c is Hurtbox:
				out.append(c)
	return out


## A small puff where a blow lands: a dark puff for flesh at gore=low (STYLE_RULES: nothing persists),
## pale sparks for a block.
func _puff(at: Vector3, result: StringName) -> void:
	if not is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 10
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -2.0, 0)
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * S * 0.9
	if _fx_mat == null:
		_fx_mat = StandardMaterial3D.new()
		_fx_mat.vertex_color_use_as_albedo = true
		_fx_mat.roughness = 1.0
	cube.material = _fx_mat
	p.mesh = cube
	p.color = Color("#efe2bc") if result != &"hit" else Color("#3a1a14")
	p.top_level = true
	add_child(p)
	p.global_position = at
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)
