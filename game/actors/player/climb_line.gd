class_name ClimbLine
extends Node3D
## A ladder or a hanging rope a body can climb (lane prod-motion; GAPS A27). Whoever builds one puts this node at its foot:
## +Y runs up along it, +Z points out of the wall to the side it is climbed from. The body on it is RigActor's (LineClimb);
## a host that owns the thing's state (DungeonMechanics, a siege tower) listens to `taken`, `left` and `parted`.
##   A rope can be cut (`cut`) or burned (`burn`): it parts at that height, what hangs below falls with whoever is on it, and
##   what is left can be climbed no higher and no lower than it reaches. `state` and `put_state` are for the owner's save.

signal taken(actor: RigActor)
signal left(actor: RigActor, how: StringName)      # &"top", &"foot", &"let_go", &"fell"
signal parted(at: float)

const GROUP := &"climb_lines"
const BURN_S := 4.0               # a flame needs so long to eat through a rope

var kind := &"ladder"             # or &"rope"
var stuff := &"wood"              # what a hold on it is heard as: &"wood", &"iron", &"rope" (data/audio/deeds.json `climb.*`), &"" nothing
var high := 3.0                   # m along it from the foot
var wide := 0.6                   # m a ladder's rungs are
var rung := 0.25                  # m from one rung to the next, the first at `rung`
var top_out := true               # at its top there is a floor to get onto
var hangs_from := 0.0             # m over the foot where it now begins (a rope cut through: the piece above the cut)
var _burning := -1.0
var _burn_at := 0.0


static func put(parent: Node, foot: Vector3, top: Vector3, out: Vector3, p_kind := &"ladder", p_wide := 0.6, p_rung := 0.25) -> ClimbLine:
	var c := ClimbLine.new()
	c.kind = p_kind
	c.stuff = &"rope" if p_kind == &"rope" else &"wood"
	c.high = foot.distance_to(top)
	c.wide = p_wide
	c.rung = maxf(p_rung, 0.05)
	var y := (top - foot).normalized()
	var z := (out - y * out.dot(y)).normalized()
	c.transform = Transform3D(Basis(y.cross(z), y, z), foot)
	parent.add_child(c)
	return c


func _enter_tree() -> void:
	add_to_group(GROUP)


func _process(dt: float) -> void:
	if _burning >= 0.0:
		_burning += dt
		if _burning >= BURN_S:
			_burning = -1.0
			cut(_burn_at)


## The place on it `s` metres up, `out` metres off it toward the climber.
func at(s: float, out := 0.0, aside := 0.0) -> Vector3:
	return global_transform * Vector3(aside, s, out)


## How far up it a point is, and how far off it to the side (x) and outward (y).
func of(p: Vector3) -> Vector3:
	var l := global_transform.affine_inverse() * p
	return Vector3(l.y, l.x, l.z)


func cut(s: float) -> bool:
	if kind != &"rope" or s <= hangs_from or s >= high:
		return false
	hangs_from = s
	parted.emit(s)
	return true


func burn(s: float) -> bool:
	if kind != &"rope" or _burning >= 0.0 or s <= hangs_from or s >= high:
		return false
	_burning = 0.0
	_burn_at = s
	return true


## Where on it (m up) something that swept from segment `a` to segment `b` this tick went through it within `near`; -1 for not.
func crossed(a: Array, b: Array, near: float) -> float:
	var foot := at(hangs_from)
	var top := at(high)
	for k in 5:
		var from := (a[0] as Vector3).lerp(b[0], k * 0.25)
		var to := (a[1] as Vector3).lerp(b[1], k * 0.25)
		var p := Geometry3D.get_closest_points_between_segments(from, to, foot, top)
		if p[0].distance_to(p[1]) < near:
			return of(p[1]).x
	return -1.0


## Fire at a place (a spell that lands, a brand): every rope within `r` of it takes light there.
static func fire_at(tree: SceneTree, p: Vector3, r: float) -> int:
	var n := 0
	for node in tree.get_nodes_in_group(GROUP):
		var c := node as ClimbLine
		if c == null or c.kind != &"rope":
			continue
		var l := c.of(p)
		if l.x > c.hangs_from - r and l.x < c.high + r and Vector2(l.y, l.z).length() < r:
			n += int(c.burn(clampf(l.x, c.hangs_from + 0.05, c.high - 0.05)))
	return n


func burns() -> bool:
	return _burning >= 0.0


func state() -> Dictionary:
	return {"from_mm": roundi(hangs_from * 1000.0), "burn_mm": roundi(_burn_at * 1000.0) if _burning >= 0.0 else -1, "burn_ms": roundi(maxf(_burning, 0.0) * 1000.0)}


func put_state(d: Dictionary) -> void:
	hangs_from = clampf(float(d.get("from_mm", 0)) / 1000.0, 0.0, high)
	_burn_at = float(d.get("burn_mm", -1)) / 1000.0
	_burning = float(d.get("burn_ms", 0)) / 1000.0 if _burn_at >= 0.0 else -1.0
