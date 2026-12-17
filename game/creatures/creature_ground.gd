class_name CreatureGround
extends RefCounted
## Level footing. The valley's ground goes in 0.25 m steps, and an animal that stops across one stands with its feet
## in the bank or in the air. `settle` finds the nearest place and heading where all four feet and the belly between
## them are on one level.

const LEVEL_M := 0.06
const TURNS: Array[float] = [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, PI * 0.5, PI, PI + 0.6, PI - 0.6]

static var _feet: Dictionary = {}       # species -> Vector3(half width, reach before, reach behind), metres
static var _lock := Mutex.new()


## How far a species' feet stand from its middle, from its own legs.
static func feet(species: String) -> Vector3:
	_lock.lock()
	var out: Vector3 = _feet.get(species, Vector3.ZERO)
	if out == Vector3.ZERO:
		out = Vector3(0.05, 0.05, 0.05)
		var spec := CreatureLibrary.spec_of(species, [])
		var k := float(spec.get("size", 1.0)) / 16.0
		for l: Dictionary in (spec.get("legs", []) as Array):
			var sole: Array = (l["joints"] as Array).back() as Array
			out.x = maxf(out.x, (absf(float(sole[0])) + 0.8) * k)
			out.y = maxf(out.y, (float(sole[2]) + 1.2) * k)
			out.z = maxf(out.z, (-float(sole[2]) + 1.2) * k)
		_feet[species] = out
	_lock.unlock()
	return out


static func level(ground: Callable, p: Vector2, yaw: float, f: Vector3) -> bool:
	var fwd := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(fwd.y, -fwd.x) * f.x
	var h := float(ground.call(p.x, p.y))
	for q: Vector2 in [p + fwd * f.y + side, p + fwd * f.y - side, p - fwd * f.z + side, p - fwd * f.z - side, p + fwd * f.y * 0.5, p - fwd * f.z * 0.5]:
		if absf(float(ground.call(q.x, q.y)) - h) > LEVEL_M:
			return false
	return true


## [place, heading] near `p` for a `species` to stand, as near as may be to heading `yaw`; empty when the ground is all steps.
## `allowed` (Vector2) -> bool may refuse a place.
static func settle(species: String, ground: Callable, p: Vector2, yaw: float, allowed := Callable(), reach := 1.0) -> Array:
	var f := feet(species)
	var r := 0.0
	while r <= reach + 0.001:
		for k in (1 if r == 0.0 else 8):
			var q := p + Vector2.RIGHT.rotated(TAU * float(k) / 8.0) * r
			if r > 0.0 and allowed.is_valid() and not bool(allowed.call(q)):
				continue
			for t in TURNS:
				if level(ground, q, yaw + t, f):
					return [q, wrapf(yaw + t, -PI, PI)]
		r += 0.25
	return []
