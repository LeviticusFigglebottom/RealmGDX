extends Node
## WS9b: only the residents nearest a player cast a sun shadow, as in the valley (ai/valley_residents.gd
## SHADOW_CASTERS): a person's skin is one draw call in every one of the sun's four splits, and the hamlet has about
## fifty, so their shadows alone were ~200 draw calls. The nearest NEAREST residents within RADIUS of any player
## (no player singleton: every slot in world.players counts) keep their shadow; one that already casts keeps it to
## RADIUS + HYST and while it is still among the nearest NEAREST + 2, so a shadow does not flicker at the edge.
## Re-evaluated EVERY_S.
##
## The same nearest-first pass sets each resident's simulation tier (lane scenes; the valley's TIER_A/B/C idea in
## ai/valley_residents.gd): only the SIM_CAP nearest within SIM_RADIUS run the full RigActor physics tick (collision,
## make-way); everyone else walks the schedule kinematically, stepped every tick within POSE_FULL_M, at POSE_NEAR_HZ
## to POSE_NEAR_M, at POSE_MID_HZ to POSE_FAR_M and at POSE_FAR_HZ beyond (staggered, so no tick takes them all). One resident's full tick costs about 0.6 ms (move_and_slide over trimesh
## collision); fifty of them were 25-30 ms a physics tick, and the engine's catch-up steps made that 5 FPS.

const NEAREST := 5                 # as the valley (ai/valley_residents.gd SHADOW_CASTERS)
const RADIUS := 32.0
const HYST := 6.0
const EVERY_S := 0.25
const SIM_CAP := 2
const SIM_RADIUS := 7.0
const SIM_HYST := 2.0
const POSE_FULL_M := 10.0
const POSE_NEAR_M := 24.0
const POSE_NEAR_HZ := 20.0         # was 30: the 10-24 m band was the residents' largest share (physics probe, round seven)
const POSE_FAR_M := 40.0
const POSE_MID_HZ := 15.0
const POSE_FAR_HZ := 10.0          # was 5: a walker's legs were seen to jump from pose to pose at 40 m and more
## Past this a kinematic resident leaves the physics world (collision layer and mask 0): no player can bump it from
## there, and 50 bodies moved every pose kept ~110 broadphase pairs alive (physics probe: 114 pairs, 1 with them still).
const COLLIDE_M := 12.0
const COLLIDE_HYST := 2.0
## Past this a resident's eleven bone hurtboxes give way to one body capsule on the resident itself (zone torso): an
## arrow still hits it, but a pose no longer moves eleven areas through the broadphase (the Lead's ruling, round
## eight). The full set is back inside HURT_FULL_M.
const HURT_FULL_M := 15.0
const HURT_HYST := 1.5
const CAPSULE_R := 0.3
const CAPSULE_H := 1.75
## Past this a resident no player is looking toward is stepped once a second (the step sums the time, so its
## schedule keeps its place); one in view keeps its band's rate.
const UNSEEN_M := 25.0
const UNSEEN_EVERY_S := 1.0
const SEEN_HALF_DEG := 70.0        # wider than half the view, so one at the edge of the screen is in view

var world: HamletWorld
var actors: Array = []          # HamletNpcActor
var casting := 0                # residents casting after the last pass (tests, census)
var full_sim := 0               # residents on the full physics tick after the last pass (tests, perf gate)
var _t := 0.0
var _on := {}                   # actor instance id -> true while it casts


func setup(p_world: HamletWorld, p_actors: Array) -> Node:
	world = p_world
	actors = p_actors
	name = "HamletShadowCasters"
	return self


func _ready() -> void:
	refresh()


func _process(delta: float) -> void:
	_t += delta
	if _t >= EVERY_S:
		_t = 0.0
		refresh()
	# Every figure in view is drawn between its body's steps (HamletNpcActor.draw_between).
	for a in actors:
		if is_instance_valid(a) and float(a.pose_every) < UNSEEN_EVERY_S:
			a.draw_between(delta)


func refresh() -> void:
	var eyes: Array[Vector3] = []
	var looks: Array[Vector3] = []     # each player's view direction (flat)
	if world != null:
		for p: RigActor in world.players:
			if is_instance_valid(p):
				eyes.append(p.global_position)
				looks.append(_look_of(p))
	var order: Array = []
	for k in actors.size():
		var a = actors[k]
		if not is_instance_valid(a):
			continue
		var d := INF
		for e in eyes:
			d = minf(d, (a as Node3D).global_position.distance_to(e))
		order.append([d, a, k])
	order.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var on := {}
	var n := 0
	var n_sim := 0
	for i in order.size():
		var a: Node3D = order[i][1]
		var d_i := float(order[i][0])
		if "full_sim" in a:
			var was_sim := bool(a.get("full_sim"))
			var held := not (a.get("external_hold") as Dictionary).is_empty()
			var sim := held or (n_sim < SIM_CAP and d_i <= SIM_RADIUS + (SIM_HYST if was_sim else 0.0))
			if sim:
				n_sim += 1
			a.set("full_sim", sim)
			var every := 0.0 if (sim or d_i <= POSE_FULL_M) else (1.0 / POSE_NEAR_HZ if d_i <= POSE_NEAR_M \
				else (1.0 / POSE_MID_HZ if d_i <= POSE_FAR_M else 1.0 / POSE_FAR_HZ))
			if not sim and d_i > UNSEEN_M and not _seen(a.global_position, eyes, looks):
				every = UNSEEN_EVERY_S
			if every != float(a.get("pose_every")) and every > 0.0:
				# Staggered: residents on one rate pose on different ticks (all on one tick was a 3 ms spike
				# every fourth tick); the phase comes from the resident's place in the list (golden-ratio spread).
				a.set("_pose_accum", fposmod(float(order[i][2]) * 0.618034, 1.0) * every)
			a.set("pose_every", every)
			a.set("lod_dist", d_i)
			_collide(a, sim or d_i <= COLLIDE_M + (COLLIDE_HYST if bool(a.get_meta(&"lod_collides", true)) else 0.0))
			_hurt_full(a, sim or d_i <= HURT_FULL_M + (HURT_HYST if bool(a.get_meta(&"lod_hurt_full", true)) else 0.0))
		var was := _on.has(a.get_instance_id())
		var lim := RADIUS + (HYST if was else 0.0)
		var rank_ok := n < NEAREST or (was and i < NEAREST + 2)
		var casts := float(order[i][0]) <= lim and rank_ok
		if casts:
			n += 1
			on[a.get_instance_id()] = true
		_apply(a, casts)
	_on = on
	casting = n
	full_sim = n_sim


## Where a player looks: the camera's flat forward when this player's view is the one drawn, else the way it faces.
func _look_of(p: RigActor) -> Vector3:
	var cam := p.get_viewport().get_camera_3d() if p.is_inside_tree() else null
	var f := Vector3(sin(p.face_yaw), 0.0, cos(p.face_yaw))
	if cam != null and world != null and world.players.size() == 1:
		f = -cam.global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


## True when some player looks toward `at` (within SEEN_HALF_DEG of its view).
static func _seen(at: Vector3, eyes: Array[Vector3], looks: Array[Vector3]) -> bool:
	for i in eyes.size():
		var d := Vector3(at.x - eyes[i].x, 0.0, at.z - eyes[i].z)
		if d.length() < 0.01 or rad_to_deg(looks[i].angle_to(d)) <= SEEN_HALF_DEG:
			return true
	return false


## The resident's hurtboxes: the full set on the bones, or (far) one body capsule on the resident, the bones' boxes'
## shapes disabled so a pose moves nothing through the broadphase. The capsule is made once and kept.
static func _hurt_full(a: Node3D, full: bool) -> void:
	if bool(a.get_meta(&"lod_hurt_full", true)) == full:
		return
	var cap: Hurtbox = a.get_meta(&"lod_hurt_capsule") if a.has_meta(&"lod_hurt_capsule") else null
	if cap == null and not full:
		cap = Hurtbox.make(a, &"torso", AABB(Vector3(-CAPSULE_R, 0.0, -CAPSULE_R), Vector3(CAPSULE_R * 2.0, CAPSULE_H, CAPSULE_R * 2.0)))
		cap.name = "Hurt_body_far"
		var cs := cap.get_child(0) as CollisionShape3D
		var c := CapsuleShape3D.new()
		c.radius = CAPSULE_R
		c.height = CAPSULE_H
		cs.shape = c
		a.add_child(cap)
		a.set_meta(&"lod_hurt_capsule", cap)
		var rids: Variant = a.get(&"_hurt_rids")
		if rids is Array:
			(rids as Array).append(cap.get_rid())     # (its own swings pass through it, as through the bone boxes)
	for n: Node in a.find_children("Hurt_*", "", true, false):
		if not (n is Hurtbox):
			continue
		var cs2 := n.get_child(0) as CollisionShape3D if n.get_child_count() > 0 else null
		if cs2 != null:
			cs2.set_deferred(&"disabled", full if n == cap else not full)
	a.set_meta(&"lod_hurt_full", full)


## The resident's body in or out of the physics world (its own layer and mask kept in metas while out).
## Somebody takes hold of a resident who walked the day without a body (a talk opens): its body is there from this moment,
## not from the next look round, or it brakes as one in the air does and slides on for a quarter of a second.
static func wake(a: Node3D) -> void:
	a.set("full_sim", true)
	_collide(a, true)
	var body := a as CharacterBody3D
	if body != null:
		# who walks without a body walks through people: while he is held he makes room for none of them, or the first who
		# stands in him throws him a foot and more aside
		if not body.has_meta(&"held_mask"):
			body.set_meta(&"held_mask", body.collision_mask)
			body.collision_mask &= ~RigActor.ACTOR_LAYER
		body.apply_floor_snap()


## Let go again (every hold is over).
static func let_go(a: Node3D) -> void:
	if a is CollisionObject3D and a.has_meta(&"held_mask"):
		(a as CollisionObject3D).collision_mask = int(a.get_meta(&"held_mask"))
		a.remove_meta(&"held_mask")


static func _collide(a: Node3D, on: bool) -> void:
	if not (a is CollisionObject3D) or bool(a.get_meta(&"lod_collides", true)) == on:
		return
	var co := a as CollisionObject3D
	if on:
		co.collision_layer = int(co.get_meta(&"lod_layer", co.collision_layer))
		co.collision_mask = int(co.get_meta(&"lod_mask", co.collision_mask))
	else:
		co.set_meta(&"lod_layer", co.collision_layer)
		co.set_meta(&"lod_mask", co.collision_mask)
		co.collision_layer = 0
		co.collision_mask = 0
	co.set_meta(&"lod_collides", on)


static func _apply(a: Node3D, casts: bool) -> void:
	var rig: VoxelRig = a.get("rig")
	if rig == null:
		return
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sk: MeshInstance3D in rig.skins:
		if is_instance_valid(sk) and sk.cast_shadow != mode:
			sk.cast_shadow = mode
