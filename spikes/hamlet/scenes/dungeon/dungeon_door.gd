class_name DungeonDoor
extends Node3D
## A door that swings on its hinge. The node sits at the hinge (bottom corner of the opening); the
## leaf is an AnimatableBody3D so it pushes the walker aside instead of passing through. toggle()
## opens or closes it with an eased swing that settles with a small bounce; a locked door only
## rattles in its frame.

const VOXEL := 1.0 / 16.0
const OPEN_ANGLE := deg_to_rad(92.0)

## Opened, shut, or tried while locked.
signal swung(open: bool, locked: bool)

var locked := false
var is_open := false
var _leaf: AnimatableBody3D
var _sign := 1.0
var _angle := 0.0
var _vel := 0.0
var _rattle := 0.0
var _centre := Vector3.ZERO


## spot: hinge (voxel Vector3, mid-thickness of the leaf), along (Vector3i across the opening), out (Vector3i the side it swings
## to), w, h, number, style, locked, open.
func setup(spot: Dictionary, doors: DoorBuilder, mat: Material, world_pos: Vector3) -> void:
	var along: Vector3i = spot.along
	var out: Vector3i = spot.out
	var w: int = spot.w
	var h: int = spot.h - 1                  # a finger's gap under the door
	position = world_pos + Vector3(0.0, VOXEL, 0.0)
	rotation.y = atan2(-float(along.z), float(along.x))       # local +x -> along
	var local_z := Basis(Vector3.UP, rotation.y) * Vector3(0, 0, 1)
	_sign = -1.0 if local_z.dot(Vector3(out)) > 0.0 else 1.0
	_leaf = AnimatableBody3D.new()
	_leaf.sync_to_physics = false
	add_child(_leaf)
	# The decorated face looks toward whoever approaches: away from the side it swings to.
	var flip := _sign < 0.0
	var leaf := doors.build(w, h, spot.get("number", 0), spot.get("style", &"plain"), flip)
	var off := Vector3(0.0, 0.0, -DoorBuilder.THICK * 0.5 - (1.0 if flip else 0.0))
	var mi := MeshInstance3D.new()
	mi.mesh = leaf.build_mesh(Vector2i.ZERO, Vector2i(w, DoorBuilder.THICK + 1), VOXEL, off)
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, mat)
	_leaf.add_child(mi)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, h, DoorBuilder.THICK) * VOXEL
	cs.shape = box
	cs.position = Vector3(w * 0.5, h * 0.5, 0.0) * VOXEL
	_leaf.add_child(cs)
	_centre = Vector3(w * 0.5, h * 0.5, 0.0) * VOXEL
	locked = spot.get("locked", false)
	is_open = spot.get("open", false)
	_angle = OPEN_ANGLE if is_open else 0.0
	_apply()


## Where a visitor would reach for it (world space), for picking the door to use.
func handle_position() -> Vector3:
	return to_global(Basis(Vector3.UP, _angle * _sign) * _centre)


func toggle() -> void:
	if locked:
		_rattle = 1.0
		swung.emit(false, true)
		return
	is_open = not is_open
	swung.emit(is_open, false)


func _physics_process(delta: float) -> void:
	var target := OPEN_ANGLE if is_open else 0.0
	# Critically-damped-ish spring with a little give, so it swings and settles.
	_vel += ((target - _angle) * 38.0 - _vel * 9.0) * delta
	_angle += _vel * delta
	if not is_open and _angle < 0.0:
		_angle = 0.0
		_vel = -_vel * 0.25           # knocks against the frame
	_rattle = maxf(0.0, _rattle - delta * 2.5)
	var shake := sin(Time.get_ticks_msec() * 0.06) * 0.025 * _rattle
	_apply(shake)


func _apply(extra := 0.0) -> void:
	_leaf.transform = Transform3D(Basis(Vector3.UP, (_angle + extra) * _sign), Vector3.ZERO)
