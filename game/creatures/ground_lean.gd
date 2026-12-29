extends RefCounted
## How a body lies on the ground it is on: along its length as steep as the ground is; to its side too when it lies down or is
## low, while the long legs of the others take most of that up. Without it a sleeping marten hung in the air over its slope.

const STEEP_MAX := 0.6                 # radians: steeper than this nothing leans
const LOW_M := 0.55                    # a body as low as this lies on the ground like a stone
const AGAIN_M2 := 0.8                  # the ground is asked again when it has gone this far (squared)


## The lean to put behind its heading, kept in `kept` (its own dictionary) and turned to softly. `height`: (x, z) -> metres.
static func follow(kept: Dictionary, p: Vector2, yaw: float, high: float, lies: bool, dt: float, height: Callable) -> Basis:
	if not kept.has("slope_at") or (kept["slope_at"] as Vector2).distance_squared_to(p) > AGAIN_M2:
		kept["slope_at"] = p
		kept["slope"] = Vector2(float(height.call(p.x + 0.5, p.y)) - float(height.call(p.x - 0.5, p.y)), float(height.call(p.x, p.y + 0.5)) - float(height.call(p.x, p.y - 0.5)))
	var want := lean(kept["slope"] as Vector2, yaw, high, lies)
	var now := (kept.get("lean", want) as Vector2).lerp(want, 1.0 - exp(-dt * 6.0))
	kept["lean"] = now
	return turned(now)


static func turned(by: Vector2) -> Basis:
	return Basis(Vector3.RIGHT, -by.x) * Basis(Vector3.BACK, by.y)


## [up at its head, up at its left], radians. `slope`: the rise of the ground a metre east and a metre south.
static func lean(slope: Vector2, yaw: float, high: float, lies: bool) -> Vector2:
	var side := 1.0 if lies or high < LOW_M else 0.25
	return Vector2(clampf(atan(slope.dot(Vector2(sin(yaw), cos(yaw)))), -STEEP_MAX, STEEP_MAX), clampf(atan(slope.dot(Vector2(cos(yaw), -sin(yaw)))) * side, -STEEP_MAX, STEEP_MAX))
