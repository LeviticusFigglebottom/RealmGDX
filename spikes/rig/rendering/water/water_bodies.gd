class_name WaterBodies
extends Node3D
## Standing water from a list of water voxels (the builder's `liquid` calls): meshed with the one
## Realm water shader. Voxels are grouped by height, then into connected bodies; small bodies are
## puddles (the puddle preset), large ones cave water (still, dark, a clear skin that takes the
## torchlight). The surface sits a little under the top of its voxel.

const SURFACE := 0.8                 # voxels above the water voxel's floor
const PUDDLE_MAX := 160              # cells: bigger than this is a pool or channel


func setup(columns: Array, voxel: float, offset: Vector3) -> void:
	var by_level := {}
	for c: Vector3i in columns:
		if not by_level.has(c.y):
			by_level[c.y] = {}
		(by_level[c.y] as Dictionary)[Vector2i(c.x, c.z)] = true
	var puddle := WaterStyle.material(&"puddle")
	var cave := WaterStyle.material(&"cave")
	for y: int in by_level:
		var cells: Dictionary = by_level[y]
		var small: Array[Vector2i] = []
		var big: Array[Vector2i] = []
		var seen := {}
		for start: Vector2i in cells:
			if seen.has(start):
				continue
			var body: Array[Vector2i] = [start]
			seen[start] = true
			var i := 0
			while i < body.size():
				var c := body[i]
				i += 1
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n := c + d
					if cells.has(n) and not seen.has(n):
						seen[n] = true
						body.append(n)
			if body.size() <= PUDDLE_MAX:
				small.append_array(body)
			else:
				big.append_array(body)
		_add(small, y, voxel, offset, puddle)
		_add(big, y, voxel, offset, cave)


func _add(cells: Array[Vector2i], y: int, voxel: float, offset: Vector3, mat: Material) -> void:
	if cells.is_empty():
		return
	var lo := cells[0]
	var hi := cells[0]
	for c in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var size := hi - lo + Vector2i.ONE
	var levels := PackedFloat32Array()
	levels.resize(size.x * size.y)
	levels.fill(-1.0)
	for c in cells:
		levels[(c.y - lo.y) * size.x + (c.x - lo.x)] = y + SURFACE
	var mesh := VoxelLiquid.build_mesh(levels, size, voxel, offset + Vector3(lo.x, 0, lo.y))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, mat)
	add_child(mi)
