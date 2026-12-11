class_name RigWorld
extends RefCounted
## Spawning helpers shared by the test yard, the village scene, the tests and the capture tool.

const S := 1.0 / 16.0
const STYLE_DIR := "res://rig/styles/"


## A style from res://rig/styles/<name>.tres (written by tools/make_styles.gd); falls back to the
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


static func spawn_player(parent: Node, at: Vector3, yaw: float, mat: Material, glow: Material, look := {}) -> PlayerController:
	var p := PlayerController.new()
	p.name = "Player"
	p.add_to_group(&"player")                 # NpcDummy.make_way finds the player by this group
	p.rotation.y = yaw
	parent.add_child(p)
	p.global_position = at
	p.setup_player(RigParts.villager(look), style(&"default"), mat, glow)
	return p


static func spawn_dummy(parent: Node, at: Vector3, yaw: float, mat: Material, glow: Material, look := {}, seed_value := 1, family := &"", style_name := &"default") -> NpcDummy:
	var d := NpcDummy.new()
	d.name = "Dummy%d" % seed_value
	d.rotation.y = yaw
	parent.add_child(d)
	d.global_position = at
	d.setup(RigParts.villager(look), style(style_name), mat, glow, family)
	d.begin(seed_value)
	return d


## A few villager looks (an NpcLook stand-in: palette-group swaps from curated ramps, never random RGB).
const LOOKS := [
	{},
	{tunic = &"wool", hair = &"blond", trous = &"grey"},
	{tunic = &"mustard", hair = &"black", trous = &"leather", skin = 1},
	{tunic = &"plum", hair = &"ginger", trous = &"trous"},
	{tunic = &"coat", hair = &"grey", trous = &"black", skin = 2},
]
