class_name LordTide
extends RefCounted
## Water that rises in one room of a mounted level (docs/cloud/db/LORDS_THREE.md, the queen). The level's own water field answers one
## question for swimmers, waders and wet feet (ValleyWorld.natural_water_y: query_world_y); this stands before it with a level of its own
## inside a box, and hands on whatever it has no part in. Nothing is built again when it moves: a number changes, and a sheet that
## is drawn goes up with it.

const S := 0.0625

var under: RefCounted = null             # the level's own pools, or null
var lo := Vector3.ZERO                   # the box, metres in the level's own frame (the slot's origin is its zero)
var hi := Vector3.ZERO
var y := 0.0                             # the water now, metres over the room's floor; 0 none
var to := 0.0                            # where it is going
var mps := 0.12
var sheet: Node3D = null


## `lo_c`, `hi_c`: the room in cells of its level, floor at lo_c.y; `off`: the level's local offset (cells).
static func make(own: Variant, lo_c: Vector3, hi_c: Vector3, off: Vector3) -> LordTide:
	var t := LordTide.new()
	t.under = own as RefCounted if own is RefCounted else null
	t.lo = (lo_c + off) * S
	t.hi = (hi_c + off) * S
	return t


func query_world_y(p: Vector3) -> float:
	var own := float(under.call(&"query_world_y", p)) if under != null else -INF
	if y <= 0.01 or p.x < lo.x or p.x > hi.x or p.z < lo.z or p.z > hi.z or p.y < lo.y - 1.0 or p.y > hi.y:
		return own
	return maxf(own, lo.y + y)


## One step of `dt` toward where it is going. True while it moves.
func tick(dt: float) -> bool:
	var was := y
	y = move_toward(y, to, mps * dt)
	if sheet != null and is_instance_valid(sheet):
		sheet.visible = y > 0.01
		sheet.position.y = lo.y + y
	return y != was


## The sheet that is drawn (`mat`: the level's water).
func draw(parent: Node3D, mat: Variant) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "LordTide"
	var pm := PlaneMesh.new()
	pm.size = Vector2(hi.x - lo.x, hi.z - lo.z)
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	mi.mesh = pm
	if mat is Material:
		mi.material_override = mat
	mi.position = Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	mi.visible = false
	parent.add_child(mi)
	sheet = mi
