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
const POSE_FAR_HZ := 5.0
## Past this a kinematic resident leaves the physics world (collision layer and mask 0): no player can bump it from
## there, and 50 bodies moved every pose kept ~110 broadphase pairs alive (physics probe: 114 pairs, 1 with them still).
const COLLIDE_M := 12.0
const COLLIDE_HYST := 2.0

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


func refresh() -> void:
	var eyes: Array[Vector3] = []
	if world != null:
		for p: RigActor in world.players:
			if is_instance_valid(p):
				eyes.append(p.global_position)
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
			if every != float(a.get("pose_every")) and every > 0.0:
				# Staggered: residents on one rate pose on different ticks (all on one tick was a 3 ms spike
				# every fourth tick); the phase comes from the resident's place in the list (golden-ratio spread).
				a.set("_pose_accum", fposmod(float(order[i][2]) * 0.618034, 1.0) * every)
			a.set("pose_every", every)
			_collide(a, sim or d_i <= COLLIDE_M + (COLLIDE_HYST if bool(a.get_meta(&"lod_collides", true)) else 0.0))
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


## The resident's body in or out of the physics world (its own layer and mask kept in metas while out).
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
