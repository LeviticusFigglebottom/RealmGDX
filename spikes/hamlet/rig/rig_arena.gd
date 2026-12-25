class_name RigArena
extends Node3D
## A small voxel test yard for the rig and the player controller: a flat floor (top at world y = 0),
## a 40-voxel tower, four lanes with a 1, 2, 3 and 4 voxel ledge, a 4-voxel staircase, and an 8-voxel wall that cannot
## be stepped, and a 13-voxel wall that a jump alone cannot reach (only the air mantle gets on it). Meshes and collision come from VoxelVolume.build_chunks(collision = true), as in the game.
## Used by the rig/combat/player tests and the capture tool (rig/tools/rig_capture.gd).

const S := 1.0 / 16.0
const N := Vector3i(192, 48, 192)
const FLOOR := 8
const OFF := Vector3(-96.0, -8.0, -96.0)
const LEDGE_X := 120          # lanes: ledge starts at this x (voxels)
const LANE_Z := [24, 56, 88, 120]    # lane centre z for ledge height 1, 2, 3, 4
const STAIR_Z := 152
const WALL_Z := 176
const TOWER := Rect2i(8, 8, 20, 20)   # a 40-voxel block (camera-collision tests)
const HIGH_WALL := Rect2i(150, 0, 42, 11)   # x, z, w, d: a 13-voxel wall, higher than a jump's apex (~10.6)
const HIGH_WALL_H := 13

var empty := false            # an empty yard: just the floor (pose and contact captures, BACKLOG)
var volume: VoxelVolume
var pal: VoxelPalette
var mat: ShaderMaterial
var glow: ShaderMaterial


func _ready() -> void:
	if volume == null:
		build()


func build() -> void:
	pal = VoxelPalette.new(&"people")
	volume = VoxelVolume.new()
	volume.create(N)
	pal.apply_to(volume)
	var stone: Array = pal.groups[&"stone"]
	var dirt: Array = pal.groups[&"dirt"]
	for z in N.z:
		for x in N.x:
			volume.fill_column(x, z, 0, FLOOR - 2, dirt[(x * 7 + z * 3) % dirt.size()])
			volume.set_voxel(x, FLOOR - 1, z, stone[(x / 4 + z / 4) % stone.size()])
	for i in (0 if empty else 4):
		var h := i + 1
		var zc: int = LANE_Z[i]
		volume.fill_box(Vector3i(LEDGE_X, FLOOR, zc - 10), Vector3i(N.x - 1, FLOOR + h - 1, zc + 10), pal.groups[&"plank"][i % 3])
	for k in (0 if empty else 6):   # stairs: 4-voxel risers, 10-voxel treads
		volume.fill_box(Vector3i(LEDGE_X + k * 10, FLOOR, STAIR_Z - 10), Vector3i(N.x - 1, FLOOR + 4 * (k + 1) - 1, STAIR_Z + 10), stone[k % stone.size()])
	if not empty:
		volume.fill_box(Vector3i(LEDGE_X, FLOOR, WALL_Z - 8), Vector3i(N.x - 1, FLOOR + 7, WALL_Z + 8), pal.groups[&"dstone"][0])
		volume.fill_box(Vector3i(HIGH_WALL.position.x, FLOOR, HIGH_WALL.position.y), Vector3i(HIGH_WALL.end.x - 1, FLOOR + HIGH_WALL_H - 1, HIGH_WALL.end.y - 1), pal.groups[&"dstone"][0])
		volume.fill_box(Vector3i(TOWER.position.x, FLOOR, TOWER.position.y), Vector3i(TOWER.end.x - 1, FLOOR + 39, TOWER.end.y - 1), pal.groups[&"dstone"][1])
	volume.bake_sky()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/voxel.gdshader")
	mat.set_shader_parameter(&"conditions", 0.0)
	glow = ShaderMaterial.new()
	glow.shader = load("res://shaders/voxel_glow.gdshader")
	var root := Node3D.new()
	root.name = "Voxels"
	add_child(root)
	for c: Dictionary in volume.build_chunks(64, S, OFF, true):
		var mi := MeshInstance3D.new()
		mi.mesh = c.mesh
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, glow if mi.mesh.surface_get_name(i) == "glow" else mat)
		root.add_child(mi)
		RigWorld.add_collision(mi, c.faces)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9cc4e0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b8c8d8")
	env.ambient_light_energy = 0.6
	we.environment = env
	add_child(we)


## World position of a voxel column's top surface (+up voxels).
func ground(x: float, z: float, up := 0.0) -> Vector3:
	return (Vector3(x, FLOOR + up, z) + OFF) * S
