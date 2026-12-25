class_name HitSweeper
extends RefCounted
## Swept hit detection: the weapon's hitting segment (Base..Tip) at the previous physics tick and now span
## a convex volume (thickened by a radius); every hurtbox Area3D it overlaps is hit, once per swing per
## actor. A fast swing therefore cannot pass through a target between two ticks.

const HURT_LAYER := 1 << 4      # physics layer 5: hurtboxes
const WORLD_LAYER := 1          # physics layer 1: the voxel world

var _shape := ConvexPolygonShape3D.new()
var _params := PhysicsShapeQueryParameters3D.new()


func _init() -> void:
	_params.shape = _shape
	_params.collide_with_areas = true
	_params.collide_with_bodies = false
	_params.collision_mask = HURT_LAYER


## Hurtboxes overlapped by the segment sweeping from (a0, b0) to (a1, b1). Returns [{hurtbox, point}],
## nearest first (point = the closest point of the swept segment to the hurtbox's centre).
func sweep(space: PhysicsDirectSpaceState3D, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, radius: float, exclude: Array[RID]) -> Array:
	var pts := PackedVector3Array()
	var seg := b1 - a1
	var motion := (a1 + b1) * 0.5 - (a0 + b0) * 0.5
	var n := seg.cross(motion)
	if n.length_squared() < 1e-8:
		n = seg.cross(Vector3.UP)
		if n.length_squared() < 1e-8:
			n = Vector3.RIGHT
	n = n.normalized()
	var m := seg.cross(n).normalized()
	for p: Vector3 in [a0, b0, a1, b1]:
		for o: Vector3 in [n * radius, -n * radius, m * radius, -m * radius]:
			pts.append(p + o)
	_shape.points = pts
	_params.transform = Transform3D.IDENTITY
	_params.exclude = exclude
	var out := []
	for r: Dictionary in space.intersect_shape(_params, 32):
		var hb := r.collider as Hurtbox
		if hb == null:
			continue
		var c := hb.centre()
		var q := Geometry3D.get_closest_point_to_segment(c, a1, b1)
		out.append({hurtbox = hb, point = q, d = q.distance_to(c)})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.d) < float(y.d))
	return out


## Where a swept segment first meets one actor's hurtboxes: the swept surface (segment (a0, b0) at the last
## tick to (a1, b1) now) is sampled along the blade and through the tick; the earliest sample that comes
## within `radius` of a box is the contact, and the zone is the box the blade is deepest in at that moment.
## So the zone is where the edge actually lands, not whichever box's centre happens to be nearest.
## Returns {hurtbox, point, t} (t = the fraction of the sweep, 0 = (a0, b0), 1 = (a1, b1), where the edge
## first touches; empty if no sample touches, which the caller treats as "nearest box").
static func contact(boxes: Array, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, radius: float) -> Dictionary:
	const STEPS_T := 16
	const STEPS_S := 12
	for it in STEPS_T + 1:
		var t := float(it) / STEPS_T
		var a := a0.lerp(a1, t)
		var b := b0.lerp(b1, t)
		var best: Hurtbox = null
		var best_d := radius
		var best_p := Vector3.ZERO
		for is_ in STEPS_S + 1:
			var p := a.lerp(b, float(is_) / STEPS_S)
			for hb: Hurtbox in boxes:
				var d := hb.signed_distance(p)
				if d < best_d:
					best_d = d
					best = hb
					best_p = p
		if best:
			return {hurtbox = best, point = best_p, t = t}
	return {}


## Sphere overlap (shoves, fists).
func overlap_sphere(space: PhysicsDirectSpaceState3D, at: Vector3, radius: float, exclude: Array[RID]) -> Array:
	var sp := SphereShape3D.new()
	sp.radius = radius
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sp
	q.transform = Transform3D(Basis(), at)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = HURT_LAYER
	q.exclude = exclude
	var out := []
	for r: Dictionary in space.intersect_shape(q, 16):
		var hb := r.collider as Hurtbox
		if hb:
			out.append({hurtbox = hb, point = hb.centre(), d = hb.centre().distance_to(at)})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.d) < float(y.d))
	return out


## True if the world blocks the straight line between two points (a swing does not cut through walls).
## `own_radius` > 0: `to` is the middle of a body that is itself drawn and collided as world (a straw man in a yard
## prefab): a world surface within that horizontal distance of `to` is the target's own body, not a wall in front.
static func world_blocks(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID] = [], own_radius := 0.0) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER, exclude)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return false
	if own_radius > 0.0:
		var p: Vector3 = hit.position
		return Vector2(p.x - to.x, p.z - to.z).length() > own_radius
	return true
