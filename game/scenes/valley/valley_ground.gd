class_name ValleyGround
extends RefCounted
## Ground heights for the valley's legacy placement code (waystones, activity stations, road encounters,
## wilderness sites). docs/cloud/triage/GROUNDING.md.
##
## These four used to read `ValleyWorld.ground`, the legacy 768 x 768 voxel table. That table covers only
## [-24 m, +24 m] in x and z, so any position farther out read the table's edge column and was grounded at the
## edge's height (27.5 m wrong at the valley's corners). Inside it heights were quantized to 0.5 m blocks and
## floored at GROUND_Y. Here every height is `ValleyWorld.ground_y_at`, the one authoritative answer (bridge decks
## and jetties included; on the paged region it also answers outside Belorgard).


## Ground height (m) at world (x, z).
static func height_at(world: ValleyWorld, x: float, z: float) -> float:
	if world == null:
		return 0.0
	return world.ground_y_at(x, z)


## Grounds the legacy voxel `vox` (x and z used, y ignored) at the centre of its column.
## Returns {voxel: Vector3i (y = first air voxel above ground, as before), world_pos: Vector3 (y = exact ground),
## ground_y_vox: int (top solid voxel, as before)}.
static func grounded_voxel(world: ValleyWorld, vox: Vector3i) -> Dictionary:
	if world == null:
		return {"voxel": Vector3i(vox.x, ValleyWorld.GROUND_Y + 1, vox.z), "world_pos": Vector3.ZERO, "ground_y_vox": ValleyWorld.GROUND_Y}
	var centre := world.world_pos(Vector3(float(vox.x) + 0.5, 0.0, float(vox.z) + 0.5))
	var h := world.ground_y_at(centre.x, centre.z)
	var gy := roundi(h / ValleyWorld.S) - 1
	return {
		"voxel": Vector3i(vox.x, gy + 1, vox.z),
		"world_pos": Vector3(centre.x, h, centre.z),
		"ground_y_vox": gy,
	}
