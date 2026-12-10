class_name RigWorld
extends RefCounted
## Spawning helpers shared by the test yard, the tests and the capture tool.

const S := 1.0 / 16.0
const STYLE_DIR := "res://rig/styles/"

static var _next_id := 1_000_000


## A style from res://rig/styles/<name>.tres (written by rig/tools/make_styles.gd); falls back to the
## built-in defaults if the file is missing.
static func style(name := &"default") -> RigStyle:
	var path := STYLE_DIR + String(name) + ".tres"
	if ResourceLoader.exists(path):
		var r := load(path) as RigStyle
		if r:
			return r
	return RigStyleDefaults.make(name)


## Static collision from a chunk's greedy faces (VoxelVolume.build_chunks / build_collision).
static func add_collision(parent: Node3D, faces: PackedVector3Array) -> void:
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true   # the greedy faces' winding is the reference's, not Godot's front side
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)


## A local-only actor id for tools and tests (real ones are Chronicle EntityIds).
static func next_id() -> int:
	_next_id += 1
	return _next_id


## A rigged actor (no brain, no input): the body commands are sent to.
static func spawn_actor(parent: Node, at: Vector3, yaw: float, mat: Material, glow: Material, desc := {}, family := &"blade", id := 0) -> RigActor:
	var a := RigActor.new()
	a.actor_id = id if id != 0 else next_id()
	a.name = "Actor%d" % a.actor_id
	a.rotation.y = yaw
	a.position = (parent as Node3D).to_local(at) if parent is Node3D and (parent as Node3D).is_inside_tree() else at
	parent.add_child(a)                 # placed before entering the tree: the body never exists at the origin
	a.global_position = at
	a.setup(desc if not desc.is_empty() else RigParts.villager(), style(&"default"), mat, glow, family)
	return a


## A player: a RigActor plus a PlayerController driving it (commands executed directly; hosts use
## ActorHost.join_player + add_controller instead). Returns the controller; its `actor` is the body.
static func spawn_player(parent: Node, at: Vector3, yaw: float, mat: Material, glow: Material, look: Variant = null) -> PlayerController:
	var a := spawn_actor(parent, at, yaw, mat, glow, RigParts.villager(look), &"blade")
	a.name = "Player"
	a.slot = 0
	var pc := PlayerController.new()
	a.add_child(pc)
	pc.attach(a)
	return pc


static func spawn_dummy(parent: Node, at: Vector3, yaw: float, mat: Material, glow: Material, look: Variant = null, seed_value := 1, family := &"", style_name := &"default", desc := {}, id := 0) -> NpcDummy:
	var d := NpcDummy.new()
	d.actor_id = id if id != 0 else next_id()
	d.name = "Dummy%d" % seed_value
	d.rotation.y = yaw
	d.position = (parent as Node3D).to_local(at) if parent is Node3D and (parent as Node3D).is_inside_tree() else at
	parent.add_child(d)
	d.global_position = at
	d.setup(desc if not desc.is_empty() else RigParts.villager(look), style(style_name), mat, glow, family)
	d.begin(seed_value)
	return d


## A few villager looks (NpcLook.generate on curated ramps, never random RGB).
static func look(i: int) -> NpcLook:
	return NpcLook.from_reference_villager() if i == 0 else NpcLook.generate(1000 + i, VoxelPalette.new(&"people"))
