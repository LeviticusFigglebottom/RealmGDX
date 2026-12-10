class_name CritterWorld
extends RefCounted
## What a critter knows of the world: the voxel volume (solid or air, in world voxels), how to turn
## voxel positions into scene positions and back, where the player is, and the shared material.

var volume: VoxelVolume
var voxel := 1.0 / 16.0
var offset := Vector3.ZERO          # scene position = (voxel position + offset) * voxel
var material: Material
var player: Callable                # () -> Vector3, the player's scene position


func _init(vol: VoxelVolume, vox: float, off: Vector3, mat: Material, player_pos: Callable) -> void:
	volume = vol
	voxel = vox
	offset = off
	material = mat
	player = player_pos


func solid(x: int, y: int, z: int) -> bool:
	return volume.get_voxel(x, y, z) != 0


func solid_at(p: Vector3) -> bool:
	return volume.get_voxel(floori(p.x), floori(p.y), floori(p.z)) != 0


func to_scene(v: Vector3) -> Vector3:
	return (v + offset) * voxel


func to_voxel(p: Vector3) -> Vector3:
	return p / voxel - offset


## The player's position in world voxels.
func player_voxel() -> Vector3:
	return to_voxel(player.call())


## The floor under (x, z) near height y: the first air voxel standing on solid, searching from
## y + up down to y - down, with `clear` voxels of air above it. -1000 if none.
func floor_near(x: float, z: float, y: float, up := 2, down := 3, clear := 2) -> int:
	var ix := floori(x)
	var iz := floori(z)
	var y0 := floori(y)
	for yy in range(y0 + up, y0 - down - 1, -1):
		if solid(ix, yy - 1, iz) and not solid(ix, yy, iz):
			var ok := true
			for c in range(1, clear):
				if solid(ix, yy + c, iz):
					ok = false
					break
			if ok:
				return yy
	return -1000


## A MultiMeshInstance3D for one mesh, room for `count` instances, none shown yet.
func multimesh(mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


## A flipbook frame's mesh, centred on the model origin.
static func frame_mesh(v: VoxelVolume, vox: float, origin: Vector3i) -> ArrayMesh:
	var s := v.get_size()
	return v.build_mesh(Vector2i.ZERO, Vector2i(s.x, s.z), vox, Vector3(origin))
