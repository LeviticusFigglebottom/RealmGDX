class_name WorksDoor
extends DungeonDoor
## Lane DG build: the door in a player's door bay. It swings as every door in the game does (DungeonDoor: hinge, spring,
## a leaf that pushes the walker aside); its leaf was drawn on a worker (WorksCraft.leaf_mesh), so hanging it costs the
## main thread nothing. `open` is not saved with the journey: a door is found shut.

var piece_id := 0


## `at`: WorksCraft.hinge_of(record).
func hang(at: Dictionary, id: int) -> void:
	piece_id = id
	var along: Vector3i = at["along"]
	var out: Vector3i = at["out"]
	position = at["hinge"]
	rotation.y = atan2(-float(along.z), float(along.x))
	_sign = -1.0 if (Basis(Vector3.UP, rotation.y) * Vector3(0, 0, 1)).dot(Vector3(out)) > 0.0 else 1.0
	_leaf = AnimatableBody3D.new()
	_leaf.name = "Leaf"
	_leaf.sync_to_physics = false
	_leaf.add_to_group(DoorWay.LEAF)
	_leaf.collision_layer = 1
	_leaf.collision_mask = 0
	_leaf.set_meta(&"works_id", id)
	add_child(_leaf)
	var size := Vector3(float(WorksCraft.DOOR_W), float(WorksCraft.DOOR_H - 1), float(DoorBuilder.THICK)) * VOXEL
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = Vector3(size.x * 0.5, size.y * 0.5, 0.0)
	_leaf.add_child(cs)
	_centre = cs.position
	set_physics_process(false)
	_apply()


## Which of the two leaves it wants (the ringed face looks away from the side it swings to).
func flipped() -> bool:
	return _sign < 0.0


func dress(mesh: Mesh, mat: Material) -> void:
	if mesh == null or _leaf.has_node(^"Boards"):
		return
	var mi := MeshInstance3D.new()
	mi.name = "Boards"
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, mat)
	_leaf.add_child(mi)


func toggle() -> void:
	super()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	super(delta)
	var target := open_angle if is_open else 0.0
	if absf(_vel) < 0.002 and absf(_angle - target) < 0.002:
		_angle = target
		_vel = 0.0
		_apply()
		set_physics_process(false)          # at rest: a hamlet's doors cost nothing
