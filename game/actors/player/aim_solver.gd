class_name AimSolver
extends RefCounted
## Where a shot goes (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 5.2). The crosshair is the screen centre in both
## views, so:
##   1. the aim point is the first thing the camera's centre ray meets on world collision (layer 1) and
##      combat hit bodies (layer 5), starting abreast of the shooter so a post between the camera and the
##      hero is never the target; with nothing in the way it is the point 120 m out;
##   2. the projectile leaves from the bow hand or the staff tip, not from the camera;
##   3. its launch velocity is the low ballistic arc from that muzzle through the aim point.
## With any shoulder offset, in either view, the arrow passes through the point under the crosshair.
## game/combat/tests/test_projectile_aim.gd measures it: under one voxel (1/16 m) at 10 m and 30 m.

const AIM_RANGE_M := 120.0
const AIM_MASK := 1 | (1 << 4)


## The point under the crosshair. `shooter_at` is the shooter's chest: the ray starts abreast of it.
## Returns {point, hit, collider, distance}.
static func aim_point(space: PhysicsDirectSpaceState3D, origin: Vector3, forward: Vector3,
		exclude: Array[RID], shooter_at: Variant = null, max_range := AIM_RANGE_M) -> Dictionary:
	var fwd := forward.normalized()
	var start := origin
	if shooter_at is Vector3:
		var along := ((shooter_at as Vector3) - origin).dot(fwd)
		if along > 0.0:
			start = origin + fwd * along
	var far := origin + fwd * max_range
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(start, far, AIM_MASK, exclude)
		q.collide_with_areas = true
		q.collide_with_bodies = true
		var hit := RangedArrowProjectile.shot_ray(space, q)
		if not hit.is_empty():
			var p: Vector3 = hit["position"]
			return {"point": p, "hit": true, "collider": hit.get("collider", null), "normal": hit.get("normal", Vector3.ZERO), "distance": origin.distance_to(p)}
	return {"point": far, "hit": false, "collider": null, "distance": max_range}


## Launch velocity from `muzzle` through `target` at `speed` under `gravity` (RangedArrowProjectile.solve_launch).
static func launch_velocity(muzzle: Vector3, target: Vector3, speed: float, gravity: float) -> Vector3:
	return RangedArrowProjectile.solve_launch(muzzle, target, speed, gravity)["velocity"] as Vector3


## A muzzle the shot can leave from: `wanted` (the bow hand, the staff tip) unless the world or a body stands
## between the shooter's chest and it, in which case the chest itself (a shot begun inside a body would miss it).
static func clear_muzzle(space: PhysicsDirectSpaceState3D, chest: Vector3, wanted: Vector3, exclude: Array[RID]) -> Vector3:
	if space == null:
		return wanted
	var q := PhysicsRayQueryParameters3D.create(chest, wanted, AIM_MASK, exclude)
	q.collide_with_areas = true
	return chest if not RangedArrowProjectile.shot_ray(space, q).is_empty() else wanted
