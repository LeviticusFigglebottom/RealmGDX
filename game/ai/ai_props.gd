class_name AiProps
extends RefCounted
## Held tools and seat furniture for the valley's people. Every prop is a voxel model from
## data/ai/voxel_props.json (AiVoxelModels): one mesh, the rig material, so twelve tankards are one draw call
## and the lantern's flame is glow voxels in the same surface. Benches, stools and tables for the whole town
## are merged into one mesh.

const S := 1.0 / 16.0
## Schedule prop ids (data/ai/belorgard_schedules.json) -> model names, where they differ.
const ALIAS := {&"lantern_glow": &"lantern"}


static func material() -> Material:
	return RigBake.material()


## Drop the shared resources (scene teardown, so nothing outlives the run).
static func clear_cache() -> void:
	AiVoxelModels.clear_cache()


static func mesh_for(kind: StringName) -> ArrayMesh:
	return AiVoxelModels.mesh(String(ALIAS.get(kind, kind)))


## A node to hang on a hand socket (origin = the fist, +z out of the fist). Props cast no shadow: at this size
## the shadow is noise and each would cost up to four more draw calls.
static func make_prop(kind: StringName) -> Node3D:
	var mi := AiVoxelModels.make(String(ALIAS.get(kind, kind)))
	if mi == null:
		return null
	mi.name = "Prop_" + String(kind)
	return mi


## One merged mesh for every seat and table the AI places. `seats`: [{pos: Vector3, yaw, kind}], `tables`:
## [{pos: Vector3, yaw, size: Vector2}]. Seat tops are 7 voxels high (SCALE.md bench, NpcAssembler.apply_posture).
static func build_furniture(seats: Array, tables: Array) -> ArrayMesh:
	var placements: Array = []
	for s_v: Variant in seats:
		var s := s_v as Dictionary
		# The sitter's hips rest 3 voxels behind where they stand (the rig's sit pose), so the plank sits there.
		var xf := Transform3D(Basis(Vector3.UP, float(s["yaw"])), s["pos"] as Vector3) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -3.0 * S))
		placements.append({"model": "stool" if String(s.get("kind", "bench")) == "stool" else "bench", "xf": xf})
	for t_v: Variant in tables:
		var t := t_v as Dictionary
		var sz := t["size"] as Vector2
		var base := AiVoxelModels.size_m("table")
		var sc := Vector3(clampf(sz.x / maxf(base.x, 0.01), 0.6, 1.6), 1.0, clampf(sz.y / maxf(base.z, 0.01), 0.6, 1.6))
		placements.append({"model": "table", "xf": Transform3D(Basis(Vector3.UP, float(t["yaw"])).scaled_local(sc), t["pos"] as Vector3)})
	return AiVoxelModels.merged(placements)
