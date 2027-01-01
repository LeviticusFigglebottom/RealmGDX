class_name RackArms
extends RefCounted
## Arms that stand in a rack or hang on a wall, drawn with the building or the yard they are in (VoxelCraft), and the same
## things people carry (VoxelGear): a sword one voxel wide is a bar. A builder writes a row (`lean`, `hang`) in the voxels of
## its own volume (a voxel's middle is at a half), and whoever finishes the volume draws the rows whose `rest`, the voxel
## the thing leans on, is still there: a rack that was cleared away takes its arms with it. Rows are plain numbers, for the
## volume's JSON.

const S := 1.0 / 16.0


## `item` stands on `foot` and leans on what is at `over`, a point of its middle line; its flat looks to `face`. `point`:
## its point is down, else its butt.
static func lean(item: String, foot: Vector3, over: Vector3, face: Vector3, rest: Vector3i, point := true, tier := "iron") -> Array:
	return [item, tier, foot.x, foot.y, foot.z, over.x, over.y, over.z, face.x, face.y, face.z, 1 if point else 0, rest.x, rest.y, rest.z]


## A shield on the wall: the middle of its back at `at`, its face to `face`.
static func hang(shield: String, at: Vector3, face: Vector3, rest: Vector3i, tier := "iron") -> Array:
	return [shield, tier, at.x, at.y, at.z, 0.0, 0.0, 0.0, face.x, face.y, face.z, 2, rest.x, rest.y, rest.z]


static func stands(row: Array, vol: VoxelVolume) -> bool:
	return vol.get_voxel(int(row[12]), int(row[13]), int(row[14])) != 0


## Where the item's own faces (VoxelGear.arrays) lie, in metres of the volume.
static func place(row: Array) -> Transform3D:
	var it := VoxelGear.item(String(row[0]))
	var a := Vector3(float(row[2]), float(row[3]), float(row[4])) * S
	var b := Vector3(float(row[5]), float(row[6]), float(row[7])) * S
	var face := Vector3(float(row[8]), float(row[9]), float(row[10])).normalized()
	var how := int(row[11])
	if how == 2:
		return Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), a)
	var y := (a - b if how == 1 else b - a).normalized()
	var x := (face - y * face.dot(y)).normalized()
	var low: float = float((it["markers"]["Tip"] as Array)[2])
	if how == 0:
		low = INF
		for k: String in (it["meshes"] as Dictionary):
			low = minf(low, float((it["meshes"][k]["origin"] as Array)[2]))
	return Transform3D(Basis(x, y, x.cross(y)), a - y * low) * Transform3D(VoxelGear.FORM_TO_ITEM, Vector3.ZERO)
