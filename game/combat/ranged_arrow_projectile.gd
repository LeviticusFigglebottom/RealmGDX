class_name RangedArrowProjectile
extends Node3D
## Physical Ballistic Arrow & Elemental Spell Bolt Projectile for RealmGDX (Phase 6A).
##
## Features:
##   - High-detail feathered steel-broadhead arrow mesh ("arrow", "bodkin", "fire_arrow") and
##     luminous faceted elemental spell-bolt variant ("spell_bolt" for "spell_staff").
##   - True ballistic physics (`gravity = 9.8 m/s^2`, tangent-aligned velocity orientation, and
##     per-tick `PhysicsRayQueryParameters3D` swept collision so fast arrows never tunnel).
##   - Drag-free flight is integrated in closed form, p(t) = p0 + v0 t + g t^2 / 2, so the path does not
##     depend on the tick rate (semi-implicit Euler was 0.087 m low at 30 m and 28 m/s). `solve_launch()`
##     gives the low-arc launch velocity that passes through an aim point, which is how the bow and the
##     staff land a shot under the crosshair (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 5.2).
##   - Wind (cloud WE): `wind` is a sideways acceleration in the same closed form, taking hold LEE_M out, so a shot across
##     a yard goes true and one across a field drifts by the same amount at any tick rate (`wind_drift`). Spell bolts
##     take none. The shooter's host sets it (WeatherActs.arrow_push x wind_take of the thing flying).
##   - Physical surface lodging on impact for `LODGE_DURATION_SEC` (18 s) governed by a bounded
##     deterministic ring pool (`MAX_LODGED_POOL = 24`) with zero orphan node leaks.
##   - Emits `impacted(hit_info: Dictionary)` carrying:
##       {position, normal, collider, damage, armor_pierce, impact_material, is_headshot}

signal impacted(hit_info: Dictionary)
## A thrown weapon has come to rest (Throwing): `at` where its middle lies, `turn` how it stands or lies there.
signal rested(at: Vector3, turn: Basis, stuck: bool)

enum State {
	READY = 0,
	FLYING = 1,
	LODGED = 2,
	EXPIRED = 3,
}

const GRAVITY := 9.8
const ARROW_LEN := 0.63                # m, nock to point of the arrow (voxel_gear_forms.json: 56.25 cm x its scale)
const VOXEL := 1.0 / 16.0             # the gear grid; half of it is the trim grid
const LODGE_DURATION_SEC := 18.0
const MAX_LODGED_POOL := 24
const MAX_FLIGHT_SEC := 10.0
const LEE_M := 4.0                     # the wind has no hold on a shot over its first metres
## How much of the wind each thing takes, against an arrow's 1.0; whatever is thrown by hand is heavier (WIND_THROWN).
const WIND_TAKE := {"bolt": 0.7, "sling_stone": 0.4, "spell_bolt": 0.0}
const WIND_THROWN := 0.4
const DEFAULT_COLLISION_MASK := 1 | (1 << 4)  # world voxels (layer 1) + combat hurtboxes (layer 5)
## WS8b: nodes in this group are bodies without colliders (the barrow's MultiMesh occupants, DungeonBestiary). Each
## step asks them `projectile_sweep(from, to, self) -> {t, position, normal, target_id, impact_material, is_headshot}`,
## and every impact is passed to their `register_projectile_hit(hit_info)`, which keeps only its own.
const TARGET_GROUP := &"projectile_targets"
const BODY_LODGE_SEC := 0.25          # an arrow in a collider-less body vanishes into it at once

const SPELL_COLORS := {
	"arcane": Color(1.0, 0.76, 0.28),
	"fire": Color(1.0, 0.42, 0.12),
	"frost": Color(0.42, 0.84, 1.0),
	"sanctity": Color(1.0, 0.94, 0.62),
	"water": Color(0.35, 0.65, 1.0),      # Tide (the inn's SPELLS colours; scenes/valley/valley_spell_caster.gd)
	"charge": Color(0.75, 0.8, 1.0),      # Storm
}

static var _lodged_pool: Array[RangedArrowProjectile] = []
static var _next_projectile_id: int = 1

var projectile_id: int = 0
var variant: String = "arrow"          # "arrow" | "bodkin" | "fire_arrow" | "spell_bolt"
var material_tier: String = "steel"
var keeps := false                    # a thrown weapon somebody will want back: it says where it lies (rested) and goes
var spell_element: String = "arcane"   # "arcane" | "fire" | "frost" | "sanctity" | "water" | "charge"

var state: int = State.READY
var velocity: Vector3 = Vector3.ZERO
var gravity: float = GRAVITY
var air_drag: float = 0.0
var wind: Vector3 = Vector3.ZERO       # m/s2, set by the shooter's host before or after launch
var base_damage: float = 22.0
var armor_pierce: float = 0.10
var poise := -1.0                      # what it takes from the footing of whom it strikes; -1: the host's own number
var headshot_mult: float = 1.5         # cloud SK: a head shot's bonus (the shooter's ranged.headshot_mult raises it)
var shooter_id: int = 0
var collision_mask: int = DEFAULT_COLLISION_MASK
var exclude_rids: Array[RID] = []
var parent_to_collider: bool = false

var flight_time: float = 0.0
var lodge_timer: float = 0.0
var last_hit_info: Dictionary = {}

var _visual_root: Node3D = null
var _built: bool = false
var _p0: Vector3 = Vector3.ZERO        # closed-form flight: launch point,
var _v0: Vector3 = Vector3.ZERO        # launch velocity,
var _t: float = 0.0                    # and seconds since launch
var _lee_t: float = 0.0                # seconds after launch before the wind has hold
var _expect_pos: Vector3 = Vector3.ZERO
var _expect_vel: Vector3 = Vector3.ZERO
var _shown_off: Vector3 = Vector3.ZERO  # where the drawn arrow started, beside the true path (show_from)
var _shown_p0: Vector3 = Vector3.ZERO


func _init(p_variant: String = "arrow", p_tier: String = "steel", p_element: String = "arcane") -> void:
	projectile_id = _next_projectile_id
	_next_projectile_id += 1
	variant = p_variant.strip_edges().to_lower()
	if variant.is_empty():
		variant = "arrow"
	material_tier = WeaponMeshFactory.normalize_material_tier(p_tier)
	spell_element = p_element.strip_edges().to_lower()
	name = "Projectile_%s_%d" % [variant, projectile_id]
	if variant == "bodkin":
		armor_pierce = 0.35
		base_damage = 20.0
	elif variant == "fire_arrow":
		armor_pierce = 0.05
		base_damage = 18.0
	elif variant == "bolt":
		armor_pierce = 0.35
	elif variant == "spell_bolt":
		gravity = 1.2
		armor_pierce = 0.25
		base_damage = 24.0
	_ensure_visual()


func _ready() -> void:
	_ensure_visual()


func _exit_tree() -> void:
	_remove_from_pool(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_remove_from_pool(self)


## Static factory helper that spawns & launches a projectile in one call.
static func create_launched(
	origin: Vector3,
	initial_velocity: Vector3,
	p_variant: String = "arrow",
	p_tier: String = "steel",
	p_damage: float = 22.0,
	p_armor_pierce: float = -1.0,
	p_shooter_id: int = 0,
	p_element: String = "arcane"
) -> RangedArrowProjectile:
	var proj := RangedArrowProjectile.new(p_variant, p_tier, p_element)
	proj.base_damage = p_damage
	if p_armor_pierce >= 0.0:
		proj.armor_pierce = p_armor_pierce
	proj.shooter_id = p_shooter_id
	proj.launch(origin, initial_velocity)
	return proj


## Launches the projectile from `origin` with world velocity `initial_velocity`.
func launch(origin: Vector3, initial_velocity: Vector3) -> void:
	_ensure_visual()
	_set_visual_layers(self, 1)          # a relaunched arrow is back on the world layer (see lodge_at)
	_remove_from_pool(self)
	position = origin
	velocity = initial_velocity
	flight_time = 0.0
	lodge_timer = 0.0
	last_hit_info.clear()
	state = State.FLYING
	_rebase(origin, initial_velocity)
	_lee_t = lee_seconds(initial_velocity)
	_align_to_velocity()


## Only what is drawn: the arrow is seen to leave from `world` (the bow) and joins its true path within JOIN_M. The
## path, the sweep and the hit are untouched.
const JOIN_M := 6.0
var _join_m := JOIN_M
func show_from(world: Vector3, join_m := JOIN_M) -> void:
	_join_m = join_m
	_shown_p0 = global_position if is_inside_tree() else position
	_shown_off = world - _shown_p0
	_place_shown()


func _place_shown() -> void:
	if _visual_root == null or _shown_off == Vector3.ZERO:
		return
	var here := global_position if is_inside_tree() else position
	var left := 1.0 - smoothstep(0.0, _join_m, here.distance_to(_shown_p0)) if state == State.FLYING else 0.0
	if left <= 0.0:
		_shown_off = Vector3.ZERO
		_visual_root.position = Vector3.ZERO
		return
	_visual_root.position = (global_basis if is_inside_tree() else basis).inverse() * (_shown_off * left)


func _rebase(at: Vector3, vel: Vector3) -> void:
	_p0 = at
	_v0 = vel
	_t = 0.0
	_expect_pos = at
	_expect_vel = vel


## How much of WeatherActs.arrow_push a flying `p_variant` takes.
static func wind_take(p_variant: String) -> float:
	return float(WIND_TAKE.get(p_variant, WIND_THROWN if Throwing.ROWS.has(p_variant) else 1.0))


static func lee_seconds(launch_velocity: Vector3) -> float:
	return LEE_M / maxf(Vector2(launch_velocity.x, launch_velocity.z).length(), 1.0)


## How far the wind (`accel`, m/s2) has carried a shot `t` seconds after it left with `launch_velocity`: what the
## flight below adds, and what the mark at the crosshair shows beforehand.
static func wind_drift(accel: Vector3, launch_velocity: Vector3, t: float) -> Vector3:
	var held := maxf(0.0, t - lee_seconds(launch_velocity))
	return accel * (0.5 * held * held)


## Low-arc launch velocity from `from` that passes through `to` at `speed` under `p_gravity` (drag-free).
## Returns {ok, velocity, flight_time}. Out of range: ok false and a 45 degree shot toward the target.
static func solve_launch(from: Vector3, to: Vector3, speed: float, p_gravity: float = GRAVITY) -> Dictionary:
	var d := to - from
	var flat := Vector3(d.x, 0.0, d.z)
	var dx := flat.length()
	var v := maxf(speed, 0.01)
	if dx < 0.0001:
		var up := Vector3.UP if d.y >= 0.0 else Vector3.DOWN
		return {"ok": true, "velocity": up * v, "flight_time": absf(d.y) / v}
	var dir := flat / dx
	if p_gravity <= 0.00001:
		var straight := d.normalized() * v
		return {"ok": true, "velocity": straight, "flight_time": d.length() / v}
	var v2 := v * v
	var disc := v2 * v2 - p_gravity * (p_gravity * dx * dx + 2.0 * d.y * v2)
	if disc < 0.0:
		var lob := (dir + Vector3.UP).normalized() * v
		return {"ok": false, "velocity": lob, "flight_time": dx / maxf(lob.dot(dir), 0.01)}
	var tan_theta := (v2 - sqrt(disc)) / (p_gravity * dx)
	var cos_theta := 1.0 / sqrt(1.0 + tan_theta * tan_theta)
	var vel := dir * (v * cos_theta) + Vector3.UP * (v * cos_theta * tan_theta)
	return {"ok": true, "velocity": vel, "flight_time": dx / maxf(v * cos_theta, 0.01)}


func _physics_process(delta: float) -> void:
	var space: PhysicsDirectSpaceState3D = null
	if is_inside_tree() and get_world_3d() != null:
		space = get_world_3d().direct_space_state
	step_ballistic(delta, space)


## Deterministic ballistic step callable both by `_physics_process` and headless unit tests.
## Returns true if the projectile impacted on this step.
func step_ballistic(dt: float, space: PhysicsDirectSpaceState3D = null) -> bool:
	var safe_dt := maxf(dt, 0.0)
	if state == State.LODGED:
		lodge_timer -= safe_dt
		if lodge_timer <= 0.0:
			_expire_and_release()
		return false

	if state != State.FLYING:
		return false

	flight_time += safe_dt
	var pos_from := global_position if is_inside_tree() else position

	var pos_to: Vector3
	if air_drag > 0.0:
		# Dragged flight has no closed form here: semi-implicit Euler, as before.
		velocity.y -= gravity * safe_dt
		velocity += wind * safe_dt
		velocity *= maxf(0.0, 1.0 - air_drag * safe_dt)
		pos_to = pos_from + velocity * safe_dt
	else:
		# Something outside moved or redirected the projectile since the last step: restart the arc there.
		if not pos_from.is_equal_approx(_expect_pos) or not velocity.is_equal_approx(_expect_vel):
			_lee_t = maxf(0.0, _lee_t - _t)
			_rebase(pos_from, velocity)
		_t += safe_dt
		var held := maxf(0.0, _t - _lee_t)
		pos_to = _p0 + _v0 * _t + Vector3(0.0, -0.5 * gravity * _t * _t, 0.0) + wind * (0.5 * held * held)
		velocity = _v0 + Vector3(0.0, -gravity * _t, 0.0) + wind * held
		_expect_pos = pos_to
		_expect_vel = velocity

	if _spent:
		return _fall(pos_from, pos_to, space)
	var sweep := _sweep_targets(pos_from, pos_to)    # WS8b: collider-less bodies on the path
	# Swept anti-tunneling raycast from pos_from -> pos_to
	if space != null and pos_from.distance_squared_to(pos_to) > 1e-10:
		var q := PhysicsRayQueryParameters3D.create(pos_from, pos_to, collision_mask, exclude_rids)
		q.collide_with_areas = true
		q.collide_with_bodies = true
		var hit := shot_ray(space, q)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit.get("position", pos_to)
			var hit_norm: Vector3 = hit.get("normal", Vector3.UP)
			var hit_col: Object = hit.get("collider", null)
			if not sweep.is_empty() and pos_from.distance_squared_to(sweep["position"] as Vector3) < pos_from.distance_squared_to(hit_pos):
				return _lodge_on_target(sweep)
			var hit_mat := _resolve_impact_material(hit_col)
			var headshot := _detect_headshot(hit_col)
			lodge_at(hit_pos, hit_norm, hit_col, hit_mat, headshot)
			_notify_targets()
			return true
	if not sweep.is_empty():
		return _lodge_on_target(sweep)

	if is_inside_tree():
		global_position = pos_to
	else:
		position = pos_to
	_align_to_velocity()
	_place_shown()
	_turn_over(pos_from.distance_to(pos_to))

	if flight_time >= MAX_FLIGHT_SEC:
		_expire_and_release()
	return false


const FALL_SEC := 6.0
const MET_BODY_SEC := 1.6             # an arrow in somebody's body goes with him for so long
const MET_SHIELD_N := 3               # and as many stand in one shield
const MET_IN_M := 0.05                # as deep as its point is in
const TIP_Z := 0.04                   # its point, before its origin
var _in_body := false
var _flew_in: Node = null             # where it hung while it flew


## The host has found that it met `who` at the breast and how he took it (RigActor.receive_hit). The blow is the host's;
## this is what becomes of the arrow, which never stays where it was in the air: it stands in his shield and goes with
## it, stands in the part of the body its way leads into, or glances off and falls.
func met(who: RigActor, result: StringName) -> void:
	var way := velocity.normalized() if velocity.length_squared() > 1e-6 else get_forward_direction()
	if who == null or not is_instance_valid(who) or who.rig == null or not is_inside_tree():
		glance(way)
		return
	match result:
		&"blocked":
			var board := who.rig.held(&"weapon_l") if not who.arm_shield().is_empty() else null
			if board == null or not _stand_in_board(board, way):
				glance(way)
		&"parried", &"guard_break":
			glance(way)
		_:
			_stand_in_body(who, way)


## Thrown off: it turns over and drops, and lies on the ground.
func glance(way: Vector3) -> void:
	var side := way.cross(Vector3.UP) * (0.9 if projectile_id % 2 == 0 else -0.9)
	_spent = true
	_remove_from_pool(self)
	_bounces = 0
	wind = Vector3.ZERO
	state = State.FLYING
	flight_time = 0.0
	velocity = -Vector3(way.x, 0.0, way.z) * 1.1 + side + Vector3.UP * 1.5
	_rebase(global_position if is_inside_tree() else position, velocity)


## It has worked loose of the body it stood in: it drops and lies there.
func _falls_out() -> void:
	_in_body = false
	var way := get_forward_direction()
	reparent(_flew_in, true)
	glance(way)
	velocity = Vector3(-way.x, 0.0, -way.z) * 0.5          # (on the lens's hidden layer until it lies: _rest)
	_rebase(global_position, velocity)


func is_spent() -> bool:
	return _spent


## It had stopped at a body that lets it by (one who rolls, one just up again): it goes on as it came.
func fly_on(past: Array[RID]) -> void:
	for r: RID in past:
		if not r in exclude_rids:
			exclude_rids.append(r)
	if state != State.LODGED or last_hit_info.is_empty():
		return
	_remove_from_pool(self)
	var at: Vector3 = last_hit_info["position"]
	velocity = (last_hit_info["dir"] as Vector3) * float(last_hit_info["speed_mps"])
	state = State.FLYING
	if is_inside_tree():
		global_position = at
	else:
		position = at
	_rebase(at, velocity)
	last_hit_info = {}


func _stand_in_body(who: RigActor, way: Vector3) -> void:
	var from := global_position - way * 1.4
	var best: Hurtbox = null
	var tip := Vector3.ZERO
	var near := INF
	var s := 0.0
	while s < 3.2 and near > 0.0:
		var p := from + way * s
		for h_v: Variant in who._hurt_areas():
			var d := (h_v as Hurtbox).signed_distance(p)
			if d < near - 0.001:
				near = maxf(d, 0.0)
				best = h_v
				tip = p
		s += 0.03
	if best == null:
		glance(way)
		return
	if near > 0.0:                            # its way leads just past him: into what was nearest
		tip += (best.centre() - tip).limit_length(near)
	_stand_in(best.get_parent() as Node3D, tip, way, best, MET_BODY_SEC)


## Into the board where its way leads through it, or near the rim's inside; false where it only grazes it.
func _stand_in_board(board: Node3D, way: Vector3) -> bool:
	var box := local_box(board)
	if box.size.length() < 0.1:
		return false
	var x := board.global_transform
	var thin := box.size.min_axis_index()
	var n := x.basis[thin].normalized()
	if absf(n.dot(way)) < 0.35:
		return false
	var c := x * box.get_center()
	var at := global_position
	at += way * ((c - at).dot(n) / way.dot(n))
	var l := x.affine_inverse() * at
	for i: int in 3:
		if i != thin:
			var half := box.size[i] * 0.5 * 0.55
			l[i] = clampf(l[i], box.get_center()[i] - half, box.get_center()[i] + half)
	var stand: Array[RangedArrowProjectile] = []
	for k: Node in board.get_children():
		if k is RangedArrowProjectile and not k.is_queued_for_deletion():
			stand.append(k)
	while stand.size() >= MET_SHIELD_N:
		(stand.pop_front() as RangedArrowProjectile)._expire_and_release()
	_stand_in(board, x * l - way * box.size[thin] * 0.25 * x.basis[thin].length(), way, null, LODGE_DURATION_SEC)
	var layers := 1
	for m: Node in board.find_children("*", "MeshInstance3D", true, false):
		if not is_ancestor_of(m):
			layers = (m as MeshInstance3D).layers       # his own lens leaves it out where it leaves out the shield
			break
	_set_visual_layers(self, layers)
	return true


func _stand_in(on: Node3D, tip: Vector3, way: Vector3, flesh: Hurtbox, secs: float) -> void:
	velocity = way * maxf(velocity.length(), 1.0)
	if on != get_parent():
		_flew_in = get_parent()
		reparent(on, true)
	_in_body = flesh != null
	lodge_at(tip + way * (MET_IN_M - TIP_Z + 0.09), -way, flesh, "flesh" if flesh != null else "wood", false)
	lodge_timer = secs


## The box round everything drawn under `n`, in its own space (arrows standing in it left out).
static func local_box(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m_v: Node in n.find_children("*", "MeshInstance3D", true, false):
		var m := m_v as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var x := Transform3D.IDENTITY
		var up: Node = m
		var skip := false
		while up != n and up != null:
			if up is RangedArrowProjectile or String(up.name) == "Scabbard":
				skip = true
			x = (up as Node3D).transform * x if up is Node3D else x
			up = up.get_parent()
		if skip:
			continue
		var b := x * m.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


var _spent := false            # it has struck: it only falls now
var _bounces := 0
var _flown := 0.0


## A thrown thing turns in the air by the metres it goes, so it is the same throw at any frame rate.
func _turn_over(metres: float) -> void:
	var r := Throwing.row(variant)
	if r.is_empty() or r.get("turn") == &"none" or _visual_root == null:
		return
	_flown += metres
	var a := _flown / float(r.get("turn_m", 3.0)) * TAU
	_visual_root.basis = Basis(Vector3.RIGHT, a) if r.turn == &"over" else Basis(Vector3(0.6, 0.35, 0.72).normalized(), a)


## What it struck has it, or throws it off: a javelin stands in the turf, an axe in a post, the rest drops where it is.
func _after_blow(info: Dictionary) -> void:
	var dir: Vector3 = info["dir"]
	var n: Vector3 = info["normal"]
	var met: Variant = info.get("collider")
	var body := met is Hurtbox or info.has("target_id") or String(info["impact_material"]) == "flesh" or (met is Node and (met as Node).has_meta(&"combat_target_id") and not String(info["impact_material"]) in ["wood", "timber"])
	if not body and Throwing.stays(variant, String(info["impact_material"]), n, dir, float(info["speed_mps"])):
		if _visual_root != null:
			_visual_root.basis = Basis.IDENTITY          # point or edge first, whatever turn it was in
		_rest(info["position"], global_basis if is_inside_tree() else basis, true)
		return
	_spent = true
	wind = Vector3.ZERO                       # it only drops now
	state = State.FLYING
	velocity = (dir.bounce(n) if not body else -dir + Vector3.UP * 0.6) * minf(float(info["speed_mps"]) * Throwing.BOUNCE, 3.2)
	if body:
		velocity.x *= 0.4
		velocity.z *= 0.4
	var at := (info["position"] as Vector3) + n * 0.08
	if is_inside_tree():
		global_position = at
	else:
		position = at
	flight_time = 0.0
	_rebase(at, velocity)


func _fall(from: Vector3, to: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
	if space != null and from.distance_squared_to(to) > 1e-10:
		var q := PhysicsRayQueryParameters3D.create(from, to, 1, exclude_rids)      # the world only
		var hit := shot_ray(space, q)
		if not hit.is_empty():
			var n: Vector3 = hit.normal
			_bounces += 1
			if (n.y > 0.5 and (velocity.length() < 3.4 or _bounces > 2)) or _bounces > 5:
				_rest((hit.position as Vector3) + n * 0.02, Basis(Vector3.UP, float(projectile_id % 7) * 0.9) if Throwing.ROWS.has(variant) else _flat_on(n), false)
				return false
			velocity = velocity.bounce(n) * 0.35
			if is_inside_tree():
				global_position = (hit.position as Vector3) + n * 0.03
			else:
				position = (hit.position as Vector3) + n * 0.03
			return false
	if is_inside_tree():
		global_position = to
	else:
		position = to
	_turn_over(from.distance_to(to) * 0.8)
	if not Throwing.ROWS.has(variant):
		var spin := Basis(Vector3.UP.rotated(Vector3.RIGHT, 1.1), from.distance_to(to) * 2.6)
		if is_inside_tree():
			global_basis = spin * global_basis
		else:
			basis = spin * basis
	if flight_time > FALL_SEC:
		_rest(to, Basis.IDENTITY, false)
	return false


## Lying on ground of this slope, the way it came down.
func _flat_on(n: Vector3) -> Basis:
	var z := global_basis.z if is_inside_tree() else basis.z
	z -= n * z.dot(n)
	if z.length() < 0.1:
		z = n.cross(Vector3.RIGHT)
	z = z.normalized()
	return Basis(n.cross(z).normalized(), n, z)


func _rest(at: Vector3, turn: Basis, stuck: bool) -> void:
	velocity = Vector3.ZERO
	if not Throwing.ROWS.has(variant):
		if stuck or flight_time > FALL_SEC:
			_expire_and_release()             # it found no ground: gone, not hung up in the air
			return
		if is_inside_tree():
			global_transform = Transform3D(turn, at)
		else:
			transform = Transform3D(turn, at)
		_set_visual_layers(self, 1)
	state = State.LODGED
	lodge_timer = LODGE_DURATION_SEC * 0.3
	rested.emit(at, turn, stuck)
	if keeps:
		state = State.EXPIRED                 # whoever keeps it draws it where it lies
		_remove_from_pool(self)
		if is_inside_tree():
			queue_free()


## Physically lodges the projectile at `hit_pos` / `hit_normal`, registers it into the bounded
## 24-arrow deterministic ring pool, and emits `impacted(hit_info)`.
func lodge_at(
	hit_pos: Vector3,
	hit_normal: Vector3,
	collider: Object = null,
	impact_material: String = "",
	is_headshot: bool = false,
	target_id: String = ""
) -> Dictionary:
	var flight_dir := velocity.normalized() if velocity.length_squared() > 1e-8 else (global_basis.z if is_inside_tree() else basis.z)
	var impact_speed := velocity.length()
	var eff_mat := impact_material if not impact_material.is_empty() else _resolve_impact_material(collider)
	var eff_headshot := is_headshot or _detect_headshot(collider)
	var eff_damage := base_damage * (headshot_mult if eff_headshot else 1.0)

	# Embed tip slightly into impacted surface along flight direction while keeping tangent angle
	var embed_depth := 0.09 if variant != "spell_bolt" else 0.0
	var seated_pos := hit_pos - flight_dir * embed_depth
	if is_inside_tree():
		global_position = seated_pos
	else:
		position = seated_pos
	_align_to_direction(flight_dir)

	velocity = Vector3.ZERO
	state = State.LODGED
	_place_shown()
	lodge_timer = LODGE_DURATION_SEC if variant != "spell_bolt" else 0.20

	if parent_to_collider and variant != "spell_bolt" and collider is Node3D and is_inside_tree():
		var col_node := collider as Node3D
		if col_node.is_inside_tree() and col_node != get_parent():
			reparent(col_node, true)
	if _is_players_body(collider):
		# An arrow standing in the player's own chest is a few centimetres from his first-person lens and
		# fills a tenth of the screen. It goes on the layer his own head, chest and weapon are on, which the
		# first-person camera does not draw; third person and every other viewer still see it.
		_set_visual_layers(self, PlayerController.FP_HIDE_LAYER)

	_register_in_pool(self)

	last_hit_info = {
		"position": hit_pos,
		"normal": hit_normal.normalized() if hit_normal.length_squared() > 1e-8 else Vector3.UP,
		"collider": collider,
		"damage": eff_damage,
		"armor_pierce": armor_pierce,
		"impact_material": eff_mat,
		"is_headshot": eff_headshot,
		"variant": variant,
		"speed_mps": impact_speed,
		"shooter_id": shooter_id,
		"element": spell_element,
		"dir": flight_dir,
	}
	if poise >= 0.0:
		last_hit_info["poise"] = poise
	if target_id != "":
		last_hit_info["target_id"] = target_id
	impacted.emit(last_hit_info)
	if Throwing.ROWS.has(variant):
		_after_blow(last_hit_info)
	return last_hit_info


## What a shot meets on its way: the first thing that is not a shrub. A shrub's collision box is a wide block of mostly
## air (measure_flora_shots.gd: 51 to 84 % of the shots it stopped met nothing drawn), so the bodies that hold only
## shrubs carry SHOTS_PASS and a missile, the crosshair and the aim assist go through them. Walking and the lens do not.
const SHOTS_PASS := &"shots_pass"
static func shot_ray(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D) -> Dictionary:
	var hit := space.intersect_ray(q)
	while not hit.is_empty() and hit["collider"] is Object and (hit["collider"] as Object).has_meta(SHOTS_PASS):
		var past := q.exclude
		past.append(hit["rid"] as RID)
		q.exclude = past
		hit = space.intersect_ray(q)
	return hit


## WS8b: the nearest TARGET_GROUP body the segment passes through (with "node" added), or {}.
func _sweep_targets(from: Vector3, to: Vector3) -> Dictionary:
	if not is_inside_tree() or from.distance_squared_to(to) <= 1e-10:
		return {}
	var best: Dictionary = {}
	for n: Node in get_tree().get_nodes_in_group(TARGET_GROUP):
		if not n.has_method(&"projectile_sweep"):
			continue
		var r: Variant = n.call(&"projectile_sweep", from, to, self)
		if r is Dictionary and not (r as Dictionary).is_empty() and (best.is_empty() or float((r as Dictionary).get("t", 1.0)) < float(best.get("t", 1.0))):
			best = (r as Dictionary).duplicate()
			best["node"] = n
	return best


func _lodge_on_target(sw: Dictionary) -> bool:
	lodge_at(sw["position"] as Vector3, sw.get("normal", Vector3.UP) as Vector3, sw.get("node") as Object,
		String(sw.get("impact_material", "flesh")), bool(sw.get("is_headshot", false)), String(sw.get("target_id", "")))
	if not Throwing.ROWS.has(variant):
		lodge_timer = BODY_LODGE_SEC
	_notify_targets()
	return true


## WS8b: every impact goes to the TARGET_GROUP bodies too (each keeps only those in its own space); the result of
## the one that took the hit is kept in last_hit_info["target_result"].
func _notify_targets() -> void:
	if not is_inside_tree():
		return
	for n: Node in get_tree().get_nodes_in_group(TARGET_GROUP):
		if not n.has_method(&"register_projectile_hit"):
			continue
		var r: Variant = n.call(&"register_projectile_hit", last_hit_info)
		if r is Dictionary and bool((r as Dictionary).get("hit", false)):
			last_hit_info["target_result"] = r


static func _is_players_body(collider: Object) -> bool:
	var n := collider as Node
	while n != null:
		if n.has_method(&"is_player"):
			return bool(n.call(&"is_player"))
		n = n.get_parent()
	return false


static func _set_visual_layers(n: Node, layers: int) -> void:
	for c: Node in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).layers = layers
		_set_visual_layers(c, layers)


func get_forward_direction() -> Vector3:
	return (global_basis.z if is_inside_tree() else basis.z).normalized()


func is_flying() -> bool:
	return state == State.FLYING


func is_lodged() -> bool:
	return state == State.LODGED


# ==============================================================================
# Bounded 24-Arrow Deterministic Ring Pool Management
# ==============================================================================

static func get_lodged_pool_size() -> int:
	_prune_pool()
	return _lodged_pool.size()


static func get_lodged_pool_ids() -> Array[int]:
	_prune_pool()
	var ids: Array[int] = []
	for p: RangedArrowProjectile in _lodged_pool:
		ids.append(p.projectile_id)
	return ids


## Releases all pooled lodged arrows cleanly (0 orphan nodes for scene changes & tests).
static func clear_lodged_pool(immediate: bool = false) -> void:
	var copy := _lodged_pool.duplicate()
	_lodged_pool.clear()
	for p: RangedArrowProjectile in copy:
		if p != null and is_instance_valid(p):
			p.state = State.EXPIRED
			if immediate or not p.is_inside_tree():
				if p.get_parent() != null:
					p.get_parent().remove_child(p)
				p.free()
			else:
				p.queue_free()


static func _prune_pool() -> void:
	var live: Array[RangedArrowProjectile] = []
	for p: RangedArrowProjectile in _lodged_pool:
		if p != null and is_instance_valid(p) and not p.is_queued_for_deletion():
			live.append(p)
	_lodged_pool = live


static func _remove_from_pool(proj: RangedArrowProjectile) -> void:
	var idx := _lodged_pool.find(proj)
	if idx >= 0:
		_lodged_pool.remove_at(idx)


static func _register_in_pool(proj: RangedArrowProjectile) -> void:
	_prune_pool()
	_remove_from_pool(proj)
	_lodged_pool.append(proj)
	while _lodged_pool.size() > MAX_LODGED_POOL:
		var oldest := _lodged_pool.pop_front() as RangedArrowProjectile
		if oldest != null and is_instance_valid(oldest) and oldest != proj:
			oldest.state = State.EXPIRED
			if oldest.is_inside_tree():
				oldest.queue_free()
			else:
				if oldest.get_parent() != null:
					oldest.get_parent().remove_child(oldest)
				oldest.free()


func _expire_and_release() -> void:
	state = State.EXPIRED
	_remove_from_pool(self)
	if is_inside_tree():
		queue_free()


# ==============================================================================
# Orientation, Collision Classification & Procedural Mesh Visuals
# ==============================================================================

func _align_to_velocity() -> void:
	if velocity.length_squared() < 1e-8:
		return
	_align_to_direction(velocity.normalized())


func _align_to_direction(fwd: Vector3) -> void:
	var z_ax := fwd.normalized()
	if z_ax.length_squared() < 1e-8:
		return
	var ref_up := Vector3.UP if absf(z_ax.y) < 0.96 else Vector3.RIGHT
	var x_ax := ref_up.cross(z_ax).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	var bas := Basis(x_ax, y_ax, z_ax)
	if is_inside_tree():
		global_basis = bas
	else:
		basis = bas


static func _detect_headshot(collider: Object) -> bool:
	if collider == null:
		return false
	if collider is Hurtbox:
		return (collider as Hurtbox).zone == &"head"
	if collider is Node:
		var n := collider as Node
		if String(n.get_meta(&"hit_zone", "")).to_lower() == "head":
			return true
		if String(n.get_meta(&"zone", "")).to_lower() == "head":
			return true
	return false


static func _resolve_impact_material(collider: Object) -> String:
	if collider == null:
		return "stone"
	if collider is Hurtbox:
		return "flesh"
	if collider is Node:
		var n := collider as Node
		for key: StringName in [&"impact_material", &"armour_material", &"surface_material"]:
			if n.has_meta(key):
				var v := String(n.get_meta(key)).strip_edges().to_lower()
				if not v.is_empty():
					return v
		var nm := String(n.name).to_lower()
		if nm.contains("shield") or nm.contains("wood") or nm.contains("timber") or nm.contains("dummy") or nm.contains("post"):
			return "wood"
		if nm.contains("plate") or nm.contains("iron") or nm.contains("steel") or nm.contains("metal"):
			return "metal"
	return "stone"


## Axis-aligned cubes as one unlit-looking glowing mesh: [[centre, edge length, colour], ...].
static func _cube_mesh(cubes: Array, glow: Color, energy: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Array in cubes:
		var o: Vector3 = c[0]
		var h := float(c[1]) * 0.5
		st.set_color(c[2])
		for face: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
				[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
				[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
			var n: Vector3 = face[0]
			var u: Vector3 = face[1]
			var v: Vector3 = n.cross(u)
			var quad := [o + (n - u - v) * h, o + (n + u - v) * h, o + (n + u + v) * h, o + (n - u + v) * h]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.add_vertex(quad[k])
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.12
	mat.emission_enabled = true
	mat.emission = glow
	mat.emission_energy_multiplier = energy
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_name(0, "glow")
	mesh.surface_set_material(0, mat)
	return mesh


func _ensure_visual() -> void:
	if _built:
		return
	_built = true

	if variant == "spell_bolt":
		_visual_root = _build_spell_bolt_visual()
	elif Throwing.ROWS.has(variant):
		_visual_root = Throwing.flying(variant, material_tier)
	else:
		_visual_root = _build_arrow_visual()
	_visual_root.name = "MeshRoot"
	add_child(_visual_root)

	var tip_m := Marker3D.new()
	tip_m.name = "TipSocket"
	tip_m.position = Vector3(0.0, 0.0, 0.10 if variant == "spell_bolt" else 0.04)
	add_child(tip_m)


func _build_arrow_visual() -> Node3D:
	# VoxelGear's arrow (the same one the bow nocks), shifted so its tip is near z = +0.04.
	var arrow := WeaponMeshFactory._build_nocked_arrow_node(material_tier) if variant != "bolt" else ItemModels.build_bolt(material_tier)
	arrow.position = Vector3(0.0, 0.0, -ARROW_LEN + 0.04)
	if variant == "fire_arrow":
		# The ember: pitch burning round the head, and a spark behind it.
		var ember := MeshInstance3D.new()
		ember.name = "FireTip"
		ember.mesh = _cube_mesh([
			[Vector3(0.0, 0.0, ARROW_LEN - 0.06), VOXEL * 0.6, Color(1.0, 0.56, 0.16)],
			[Vector3(0.0, VOXEL * 0.35, ARROW_LEN - 0.10), VOXEL * 0.35, Color(1.0, 0.82, 0.40)],
		], Color(1.0, 0.56, 0.16), 3.0)
		ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow.add_child(ember)
	return arrow


## The spell bolt's tracer: a white-hot voxel, one voxel of the element's colour behind it and three
## half-voxel embers trailing off. Cubes on the gear's 1/16 m and 1/32 m grids, one mesh, one draw.
func _build_spell_bolt_visual() -> Node3D:
	var root := Node3D.new()
	var col: Color = SPELL_COLORS.get(spell_element, SPELL_COLORS["arcane"]) as Color
	var mesh := _cube_mesh([
		[Vector3(0, 0, 0.04), VOXEL, Color.WHITE],
		[Vector3(0, 0, 0.04 - VOXEL), VOXEL, col],
		[Vector3(0, 0, 0.04 - VOXEL * 1.75), VOXEL * 0.5, col * 0.9],
		[Vector3(0, VOXEL * 0.25, 0.04 - VOXEL * 2.75), VOXEL * 0.5, col * 0.75],
		[Vector3(0, -VOXEL * 0.25, 0.04 - VOXEL * 4.0), VOXEL * 0.5, col * 0.6],
	], col, 4.2)

	var mi := MeshInstance3D.new()
	mi.name = "BoltMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return root
