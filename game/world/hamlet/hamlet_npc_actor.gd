class_name HamletNpcActor
extends RigActor
## Physical hamlet resident (CharacterBody3D RigActor on ACTOR_LAYER) driven by a HamletSchedule plan
## with age/wound posture, 7-vox bench seating, held items, and SCALE.md §10 N1 doorway/stair make-way.
## Multiplayer-ready: scans world.players (zero player singletons) and issues only GameCommands.

const MAKE_WAY_DIST := 1.25       # metres (~20 vox): start stepping aside when a player approaches
const MAKE_WAY_CLOSE := 0.85      # metres (~13.5 vox): always yield even if player is slow/stopped in narrow hall
const SCHEDULE_SNAP_M := 3.5      # metres: snap on large time-of-day jumps (e.g. demo T hotkey)

var world: HamletWorld
var resident: Dictionary = {}
var schedule_plan: Dictionary = {}
var look: NpcLook
var day_t := 0.22
var day_rate := 0.0               # day fraction per second (e.g. 1.0 / HamletSchedule.DAY_SECONDS when live)
var make_way_active := false
var make_way_ticks := 0
## talk-face: whoever is steering this resident for now (holder tag -> true; HamletTalk uses "talk:<slot>"). While
## it is not empty the schedule waits and the holder commands the body (move / look); the resident's own schedule
## clock lags by the time held (`hold_lag`, in day fractions) and catches up at HOLD_CATCHUP afterwards, so they
## carry on from where they stood along their own route instead of snapping to where the hour would have them.
var external_hold: Dictionary = {}
var hold_lag := 0.0
const HOLD_CATCHUP := 0.25        # the lag shrinks at a quarter of the day rate (a slightly brisker walk)
const HOLD_LAG_MAX := 0.5         # never more than half a day behind

var _seat_h := 7.0
var _seated_now := false
## Resident LOD (lane scenes, after ai/valley_residents.gd tiers): a full RigActor physics tick (move_and_slide over
## the hamlet's trimesh collision, ~0.6 ms) runs only for the few residents near a player (`full_sim`, set by
## HamletShadowCasters). Everyone else walks their schedule kinematically along the same nav polyline, and is posed
## every `pose_every` seconds (0 = every tick). Defaults keep a resident spawned without the LOD pass fully physical.
var full_sim := true
var pose_every := 0.0
## Metres to the nearest player, from the LOD pass (INF until it has run). Past VoxelRig.FAR_M a resident off the
## full tick poses only its trunk and legs (the people lane's `set_pose_at`; the arms and head keep their last pose).
var lod_dist := INF
const FAR_POSE_FULL_M := 25.0             # VoxelRig.FAR_M on the people lane's branch
var _pose_accum := 0.0
## Drawn between steps (lane prod-motion): the body is stepped on the physics tick, or a few times a second far off, but
## the figure on it is drawn every frame on the way from its last step to this one (`draw_between`, called by the LOD
## pass). It used to stand still between steps and jump at each.
var _seen_at := Vector3.INF       # where and which way the figure was drawn last
var _seen_yaw := 0.0
var _from_at := Vector3.ZERO
var _from_yaw := 0.0
var _between_t := 0.0
var _between_s := 0.0
var _frame_s := 0.0               # the last drawn frame's length
var _drawn_s := 0.0               # seconds drawn since the last pose
const DRAW_MPS := 2.2
const DRAW_TURN := 8.0            # rad/s
const LEGS_M := 60.0              # to here a walker's legs go on between poses (RigAnimator.legs_on)
const DRAW_JUMP_M := 1.5          # a step longer than this is a jump of the schedule, not a walk
var _want_was := Vector3.INF      # the schedule's place last tick, and how it moves
var _want_v := Vector3.ZERO
const KIN_EASE_MPS := 2.2         # a kinematic resident closes the gap to its schedule point at most this fast


func _init() -> void:
	between_ticks = false             # draw_between does it, for every step length


## Called when a step of `dt` has put the body somewhere: the figure sets out from where it was drawn.
func _stepped(dt: float) -> void:
	if _seen_at == Vector3.INF or _seen_at.distance_to(global_position) > DRAW_JUMP_M:
		_seen_at = global_position
		_seen_yaw = rotation.y
	_from_at = _seen_at
	_from_yaw = _seen_yaw
	_between_t = 0.0
	# a step the body made at once (up a stair, out of somebody's way) is drawn as fast as a person goes, no faster
	# (with frames shorter than a tick, now two and now three to a tick: a frame over, so none of them stands still)
	_between_s = maxf(dt + (_frame_s if _frame_s < 0.015 else 0.0), maxf(_from_at.distance_to(global_position) / DRAW_MPS, absf(angle_difference(_from_yaw, rotation.y)) / DRAW_TURN))


## One drawn frame. Costs a transform when the figure moves and nothing when it stands.
func draw_between(dt: float) -> void:
	if rig == null or _seen_at == Vector3.INF:
		return
	_between_t += dt
	_frame_s = dt
	_drawn_s += dt
	if (pose_every > 0.0 or dt < 0.015) and lod_dist < LEGS_M and anim.speed > 0.0:
		anim.legs_on(rig, dt)
	var k := clampf(_between_t / maxf(_between_s, 0.001), 0.0, 1.0)
	var at := _from_at.lerp(global_position, k)
	var yaw := lerp_angle(_from_yaw, rotation.y, k)
	if at == _seen_at and yaw == _seen_yaw and k >= 1.0:
		return
	_seen_at = at
	_seen_yaw = yaw
	rig.rotation.y = angle_difference(rotation.y, yaw)
	rig.position = global_transform.basis.inverse() * (at - global_position) + Vector3(0.0, step_smooth, 0.0)


func configure_resident(p_world: HamletWorld, p_resident: Dictionary, p_plan: Dictionary,
		p_style: RigStyle, p_mat: Material, p_glow: Material, p_day_t := 0.22, p_day_rate := 0.0) -> void:
	world = p_world
	resident = p_resident
	schedule_plan = p_plan
	look = p_resident.look
	day_t = fposmod(p_day_t, 1.0)
	day_rate = p_day_rate
	slot = -1
	step_over = true

	var rd := NpcAssembler.build_rig_desc(look)
	var eid := int(p_resident.get("chronicle_id", 0))
	if eid == 0:
		eid = int(p_resident.get("voxel_hash", 1))
	setup(rd, p_style, p_mat, p_glow, &"", eid)
	anim.walk = WalkStyle.of(look, eid)
	name = String(p_resident.get("resident_id", "Npc_%d" % eid))

	# Mount held item (book, tablet, bowl, basket, sickle) in right-hand socket if present.
	var held_d: Dictionary = rd.get("held", {})
	if not held_d.is_empty():
		var hv: VoxelVolume = held_d.volume
		var hs := hv.get_size()
		var mi := MeshInstance3D.new()
		mi.name = "HeldItem"
		mi.mesh = hv.build_mesh(Vector2i.ZERO, Vector2i(hs.x, hs.z), S, held_d.offset)
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, p_glow if mi.mesh.surface_get_name(i) == "glow" else p_mat)
		# WS9b: a hand-sized prop; its shadow is inside the hand's and was a draw call in every sun split.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.hold(&"weapon_r", mi)

	# Initial placement from schedule sample.
	var smp := HamletSchedule.sample_at(schedule_plan, day_t)
	var wp := world.world_pos(smp.pos as Vector3) if world != null else (smp.pos as Vector3) * S
	global_position = wp + Vector3(0.0, 0.01, 0.0)
	rotation.y = float(smp.yaw)
	face_yaw = float(smp.yaw)
	_prev_yaw = rotation.y
	if bool(smp.get("sitting", false)):
		_seated_now = true
		_seat_h = float(smp.get("seat_h", 7.0))
		command(&"sit", {pose = &"sit"})
	set_meta(&"resident_id", name)
	set_meta(&"look", look)


func set_day_time(t: float) -> void:
	day_t = fposmod(t, 1.0)
	if schedule_plan.is_empty() or world == null:
		return
	var smp := HamletSchedule.sample_at(schedule_plan, day_t)
	var wp := world.world_pos(smp.pos as Vector3)
	global_position = wp + Vector3(0.0, 0.01, 0.0)
	velocity = Vector3.ZERO
	rotation.y = float(smp.yaw)
	face_yaw = float(smp.yaw)
	_prev_yaw = rotation.y
	_seated_now = bool(smp.get("sitting", false))
	_seat_h = float(smp.get("seat_h", 7.0))
	command(&"sit", {pose = &"sit" if _seated_now else &""})
	command(&"move", {dir = Vector3.ZERO, sprint = false})
	hold_lag = 0.0


func tick(dt: float) -> void:
	make_way_active = false
	if day_rate != 0.0:
		day_t = fposmod(day_t + dt * day_rate, 1.0)
	if not full_sim and external_hold.is_empty() and not schedule_plan.is_empty() and world != null:
		_tick_kinematic(dt)
		return
	_walk_physical(dt)
	_stepped(dt)


func _walk_physical(dt: float) -> void:
	if not external_hold.is_empty():
		hold_lag = minf(HOLD_LAG_MAX, hold_lag + dt * absf(day_rate))
		super.tick(dt)
		return
	var catchup := 0.0
	if hold_lag > 0.0:
		catchup = HOLD_CATCHUP
		hold_lag = maxf(0.0, hold_lag - dt * absf(day_rate) * HOLD_CATCHUP)

	var yielded_dir := _compute_make_way_dir()
	if yielded_dir != Vector3.ZERO:
		make_way_active = true
		make_way_ticks += 1
		if _seated_now:
			_seated_now = false
			command(&"sit", {pose = &""})
		command(&"move", {dir = yielded_dir, sprint = false})
		command(&"look", {yaw = atan2(yielded_dir.x, yielded_dir.z), rate = 12.0})
	elif not schedule_plan.is_empty() and world != null:
		var smp := HamletSchedule.sample_at(schedule_plan, fposmod(day_t - hold_lag, 1.0))
		var want_w := world.world_pos(smp.pos as Vector3)
		var want_sit := bool(smp.get("sitting", false))
		var flat := Vector3(want_w.x - global_position.x, 0.0, want_w.z - global_position.z)
		var dist := flat.length()
		var dy := absf(want_w.y - global_position.y)
		if _want_was != Vector3.INF and dt > 0.0:
			_want_v = _want_v.lerp((Vector3(want_w.x - _want_was.x, 0.0, want_w.z - _want_was.z) / dt).limit_length(2.0), 1.0 - exp(-8.0 * dt))
		_want_was = want_w

		if dist > SCHEDULE_SNAP_M and dist < 15.0 and dy <= 2.2 and lod_dist < 40.0:
			_step_kinematic(dt)          # held up near somebody who sees it: walk back to the day, never a jump
			return
		if dist > SCHEDULE_SNAP_M or dy > 2.2:
			global_position = want_w + Vector3(0.0, 0.01, 0.0)
			velocity = Vector3.ZERO
			_seated_now = want_sit
			_seat_h = float(smp.get("seat_h", 7.0))
			command(&"sit", {pose = &"sit" if want_sit else &""})
			command(&"move", {dir = Vector3.ZERO, sprint = false})
			command(&"look", {yaw = float(smp.yaw), rate = 12.0})
		elif want_sit and dist < 0.45:
			_seated_now = true
			_seat_h = float(smp.get("seat_h", 7.0))
			command(&"sit", {pose = &"sit"})
			command(&"move", {dir = Vector3.ZERO, sprint = false})
			command(&"look", {yaw = float(smp.yaw), rate = 8.0})
			global_position.x = lerpf(global_position.x, want_w.x, minf(1.0, dt * 8.0))
			global_position.z = lerpf(global_position.z, want_w.z, minf(1.0, dt * 8.0))
		else:
			if _seated_now:
				_seated_now = false
				command(&"sit", {pose = &""})
			# Beside their place in the day, at its pace, and a little more for what they are short of it. (At one set
			# speed until within a hand of it and then none, they stopped and started all along the road.)
			var go := (_want_v + flat * 1.6).limit_length(2.1 * (1.0 + catchup))
			if go.length() > (0.12 if velocity.length() > 0.1 else 0.3):
				command(&"move", {dir = go / WALK, sprint = false})
				command(&"look", {yaw = atan2(go.x, go.z) if go.length() > 0.35 else float(smp.yaw), rate = 8.0})
			else:
				command(&"move", {dir = Vector3.ZERO, sprint = false})
				command(&"look", {yaw = float(smp.yaw), rate = 8.0})

	super.tick(dt)


## The far tier: follow the schedule's own floor polyline without the physics body moving through collision
## (its capsule stays where it is drawn, so a player still bumps into it), turn smoothly. Past POSE_FULL_M the whole
## step (schedule sample, move, pose) runs every `pose_every` seconds with the summed time, as the valley's tier B.
func _tick_kinematic(step_dt: float) -> void:
	_pose_accum += step_dt
	if _pose_accum < pose_every and (pose_every > 0.5 or not anim.setting_off(anim.speed)):
		return
	var dt := _pose_accum
	_pose_accum = 0.0
	_step_kinematic(dt)
	_stepped(dt)


func _step_kinematic(dt: float) -> void:
	_want_was = Vector3.INF
	var catchup := 0.0
	if hold_lag > 0.0:
		catchup = HOLD_CATCHUP
		hold_lag = maxf(0.0, hold_lag - dt * absf(day_rate) * HOLD_CATCHUP)
	var smp := HamletSchedule.sample_at(schedule_plan, fposmod(day_t - hold_lag, 1.0))
	var want_w := world.world_pos(smp.pos as Vector3) + Vector3(0.0, 0.01, 0.0)
	var want_sit := bool(smp.get("sitting", false))
	var here := global_position
	var flat := Vector3(want_w.x - here.x, 0.0, want_w.z - here.z)
	var dist := flat.length()
	if dist > SCHEDULE_SNAP_M or absf(want_w.y - here.y) > 2.2:
		global_position = want_w
		velocity = Vector3.ZERO
		rotation.y = float(smp.yaw)
		face_yaw = rotation.y
	else:
		var step := flat.limit_length(KIN_EASE_MPS * (1.0 + catchup) * dt)
		var ny := lerpf(here.y, want_w.y, 1.0 - exp(-14.0 * dt))
		global_position = Vector3(here.x + step.x, ny, here.z + step.z)
		velocity = Vector3(step.x, 0.0, step.z) / maxf(dt, 0.0001)
		if dist > 0.14:
			face_yaw = atan2(flat.x, flat.z)
			if step.length() < 0.3 * dt:
				face_yaw = float(smp.yaw)
		else:
			face_yaw = float(smp.yaw)
		rotation.y = lerp_angle(rotation.y, face_yaw, 1.0 - exp(-8.0 * dt))
	_prev_yaw = rotation.y
	if want_sit and dist < 0.45:
		if not _seated_now or sitting == &"":
			_seated_now = true
			_seat_h = float(smp.get("seat_h", 7.0))
			command(&"sit", {pose = &"sit"})
	elif _seated_now or sitting != &"":
		_seated_now = false
		command(&"sit", {pose = &""})
	move_dir = Vector3.ZERO
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	anim.speed = hv.length()
	anim.local_vel = global_transform.basis.inverse() * hv
	anim.on_floor = true
	anim.crouch = false
	anim.sit = sitting
	anim.yaw_rate = 0.0
	anim.heading = rotation.y
	anim.aim_pitch = 0.0
	anim.move_bank_rad = 0.0
	anim.torso_lead_rad = 0.0
	anim.sprint_blend = 0.0
	anim.landing_impact = 0.0
	# The limbs go on by the time they were drawn for, not by the time the body made up (unseen until now, or put on
	# another step length).
	_pose(anim.evaluate(dt if _seen_at == Vector3.INF or pose_every > 0.5 else clampf(_drawn_s, 0.001, 0.12)))
	_drawn_s = 0.0


## SCALE.md §10 N1 make-way: step laterally clear of any approaching player RigActor (never blocks doors/stairs!).
func _compute_make_way_dir() -> Vector3:
	if world == null or world.players.is_empty():
		return Vector3.ZERO
	var closest_p: RigActor = null
	var closest_d := MAKE_WAY_DIST
	for p: RigActor in world.players:
		if not is_instance_valid(p) or p == self:
			continue
		if absf(p.global_position.y - global_position.y) > 1.5:
			continue
		var d := Vector2(global_position.x - p.global_position.x, global_position.z - p.global_position.z).length()
		if d < closest_d:
			closest_d = d
			closest_p = p
	if closest_p == null:
		return Vector3.ZERO

	var away := Vector3(global_position.x - closest_p.global_position.x, 0.0, global_position.z - closest_p.global_position.z)
	if away.length_squared() < 1e-5:
		away = Vector3(1.0, 0.0, 0.0)
	var away_n := away.normalized()
	var pv := Vector3(closest_p.velocity.x, 0.0, closest_p.velocity.z)
	var p_moving_in := pv.length() > 0.15 and pv.normalized().dot(away_n) > 0.15
	if not p_moving_in and closest_d > MAKE_WAY_CLOSE:
		return Vector3.ZERO

	# Pick the lateral side (+right or -right relative to approach axis) with free walkable space.
	var axis := pv.normalized() if pv.length() > 0.2 else away_n
	var right := Vector3(-axis.z, 0.0, axis.x)
	var cand_a := (right * 0.85 + away_n * 0.45).normalized()
	var cand_b := (-right * 0.85 + away_n * 0.45).normalized()
	var probe := 0.45
	var ok_a := not test_move(global_transform, cand_a * probe)
	var ok_b := not test_move(global_transform, cand_b * probe)
	if ok_a and not ok_b:
		return cand_a * 0.75
	if ok_b and not ok_a:
		return cand_b * 0.75
	if ok_a and ok_b:
		return (cand_a if (actor_id & 1) == 0 else cand_b) * 0.75
	if not test_move(global_transform, away_n * probe):
		return away_n * 0.75
	return cand_a * 0.55


func _pose(pose: Dictionary) -> void:
	var p := pose
	if look != null:
		var is_sit := sitting != &"" or _seated_now
		p = NpcAssembler.apply_posture(pose, look, is_sit, _seat_h if is_sit else 7.0)
		if not is_sit and rig != null and external_hold.is_empty() and Vector2(velocity.x, velocity.z).length_squared() < 0.01:
			IdleManners.apply(p, look, Time.get_ticks_msec() * 0.001, rig.held(&"weapon_r") == null, rig.held(&"weapon_l") == null, rig)
	if not full_sim and external_hold.is_empty() and lod_dist > FAR_POSE_FULL_M and rig != null and rig.has_method(&"set_pose_at"):
		rig.call(&"set_pose_at", p, lod_dist)       # trunk and legs only (VoxelRig.FAR_M); no gear or edge follow-ups
		return
	super._pose(p)
